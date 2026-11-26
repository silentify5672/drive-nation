-- EstateBuilder: shared tools for building the new small-road estates (developer tool used by Claude).
-- One "area" = one call of EB.new(name, bounds). Streets go in Workspace.Roads.<name>, homes and extras in
-- Workspace.Town.<name>.Homes / .Extras, lights in Town.StreetLights (<name>Light_*), parked cars in
-- Town.ParkedVehicles (<name>Car_*). After all areas: EB.maps({ names }) rebuilds the AI road map and minimap.
-- Rules from the creator: small roads connect to each other, curvy and random-feeling, no give-way dashes
-- where a small road meets another small road (kept only where a small road meets a big road), varied homes,
-- creative extras, roadside parallel-parking lay-bys on some stretches.

local EB = {}
local DT = game.ServerStorage.DevTools
local V = Vector3.new
EB.P = function(x, z) return V(x, 0, z) end

local Area = {}
Area.__index = Area

function EB.new(name, bounds, seed)
	local self = setmetatable({}, Area)
	self.name, self.bounds = name, bounds
	self.SW = require(DT.StreetWorks:Clone())
	self.E = require(DT.EstateKit:Clone())
	self.B, self.F = self.SW.B, self.SW.F
	self.rng = Random.new(seed or 1)
	self.infos, self.byName, self.noPark, self.log = {}, {}, {}, {}
	local old = workspace.Roads:FindFirstChild(name)
	if old then old:Destroy() end
	self.roads = Instance.new("Folder"); self.roads.Name = name; self.roads.Parent = workspace.Roads
	local t = workspace.Town:FindFirstChild(name)
	if t then t:Destroy() end
	self.town = Instance.new("Folder"); self.town.Name = name; self.town.Parent = workspace.Town
	for _, n in { "Homes", "Extras" } do local f = Instance.new("Folder"); f.Name = n; f.Parent = self.town end
	self.homes, self.extras = self.town.Homes, self.town.Extras
	for _, c in workspace.Town.StreetLights:GetChildren() do if c.Name:match("^" .. name .. "Light_") then c:Destroy() end end
	for _, c in workspace.Town.ParkedVehicles:GetChildren() do if c.Name:match("^" .. name .. "Car_") then c:Destroy() end end
	-- side-street mouths can be cut into any road folder (main roads, South District roads, other estates)
	local roots = {}
	for _, f in workspace.Roads:GetChildren() do if f:IsA("Folder") and f.Name ~= "DrivingCentre" and f.Name ~= "Highway" then table.insert(roots, f) end end
	local orig = self.SW.cutMouth
	self.SW.cutMouth = function(p, a, b, r) return orig(p, a, b, r or roots) end
	return self
end

function Area:say(s) table.insert(self.log, s) end

-- remove things in the way (instances or full paths); only things under Town or Roads
function Area:remove(list)
	for _, item in list do
		local inst = item
		if type(item) == "string" then
			inst = game
			for seg in item:gmatch("[^%.]+") do inst = inst and inst:FindFirstChild(seg) end
		end
		if inst and (inst:IsDescendantOf(workspace.Town) or inst:IsDescendantOf(workspace.Roads)) and inst ~= workspace.Town.Nature and not inst:IsA("Folder") then
			inst:Destroy()
		else
			self:say("remove: not found / not allowed: " .. tostring(item))
		end
	end
end

-- spec: name, label, ctrl, W (24), sw (5), startMouth/endMouth, startBig/endBig (true = meets a big road: keep give-way
-- dashes), circle, homes (mix), low (true = lay this street a little lower, for streets that overlap an old one),
-- branches = { { name, label, fork, ctrl, endMouth, endBig, circle, homes } }
function Area:street(spec)
	local info = self.SW.buildStreet(spec, self.roads)
	if spec.low then self.SW.layer(info.model, 0.186, 0.186) end
	info.homes, info.label, info.spec = spec.homes, spec.label, spec
	table.insert(self.infos, info); self.byName[spec.name] = info
	local function dashes(model, tag, keep)
		if keep then return end
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Name:match("^GiveWay_") and d.Name:find(tag, 1, true) then d:Destroy() end
		end
	end
	dashes(info.model, "_Start", spec.startBig)
	dashes(info.model, "_End", spec.endBig)
	for _, br in spec.branches or {} do
		local bi = self.SW.built[br.name]
		bi.homes, bi.label, bi.spec = br.homes, br.label, br
		table.insert(self.infos, bi); self.byName[br.name] = bi
		dashes(bi.model, "_Fork", false)
		dashes(bi.model, "_End", br.endBig)
	end
	return info
end

function Area:spot(info, d, s, setback)
	local pos, tan = self.F.at(info.samples, d)
	local normal = Vector3.yAxis:Cross(tan) * s
	local extra = (info.layby and info.layby[s] and d >= info.layby[s][1] - 4 and d <= info.layby[s][2] + 4) and 7 or 0
	local front = pos + normal * (info.W / 2 + info.sw + setback + extra)
	return V(front.X, 0, front.Z), -normal, tan, pos
end

-- build into a loose model; keep it only if its box is free in the world
function Area:place(build, shrink)
	local holder = Instance.new("Model")
	build(holder)
	local cf, size = holder:GetBoundingBox()
	local ok = self.F.free(cf, size - V(shrink or 0.6, 0, shrink or 0.6))
	if ok then for _, c in holder:GetChildren() do c.Parent = self.extras end end
	holder:Destroy()
	return ok
end

-- try a building along the given streets (both sides, every 6 studs) until it fits; build(holder, front, facing)
function Area:placeAlong(names, setback, build, label)
	for _, n in names do
		local info = self.byName[n]
		if info then
			for d = 34, info.total - 34, 6 do
				local skip = false
				for _, r in info.skips do if d > r[1] and d < r[2] then skip = true end end
				if not skip then
					for _, s in { 1, -1 } do
						local front, facing = self:spot(info, d, s, setback)
						if self:place(function(h) build(h, front, facing) end) then
							self:say((label or "building") .. " on " .. n .. " at d=" .. d)
							return true, front, facing
						end
					end
				end
			end
		end
	end
	self:say((label or "building") .. ": NO ROOM")
	return false
end

-- try an open-space feature at each of the given centres (with a turn), first that fits
function Area:placeAt(spots, build, label)
	for _, s in spots do
		local cf = CFrame.new(s[1], 0, s[2]) * CFrame.Angles(0, math.rad(s[3] or 0), 0)
		if self:place(function(h) build(h, cf) end) then self:say((label or "feature") .. (" at (%d, %d)"):format(s[1], s[2])); return true, cf end
	end
	self:say((label or "feature") .. ": NO ROOM")
	return false
end

local function inRanges(list, d) for _, r in list or {} do if d > r[1] and d < r[2] then return true end end return false end

---------------------------------------------------------------- roadside parking lay-by
-- side s = 1 (left of travel) or -1; bays of 13 studs between distances d0 and d1; fill = chance a bay has a car
function Area:layBy(info, d0, d1, s, fill)
	local SW, F, B, E = self.SW, self.F, self.B, self.E
	local W, sw, DEPTH = info.W, info.sw, 7
	local function at(d) local p, t = F.at(info.samples, d); return p, t, Vector3.yAxis:Cross(t) * s end
	-- 1) cut this side's pavement and kerb out between d0 and d1
	local p0, p1 = at(d0), at(d1)
	for _, part in info.model:GetDescendants() do
		if part:IsA("BasePart") and (part.Name:match("^Pavement") or part.Name:match("^Kerb")) then
			local cf = part.CFrame
			local sp, st, sn = at(0)
			-- which side is this piece on? (closest centre-line point)
			local best, bd = 1e9, 0
			for _, smp in info.samples do
				local dd = (V(cf.X, 0, cf.Z) - smp.pos).Magnitude
				if dd < best then best = dd; bd = smp.dist end
			end
			local cp, ct, cn = at(bd)
			local onSide = (V(cf.X, 0, cf.Z) - cp):Dot(cn) > 0
			if onSide and bd > d0 - 12 and bd < d1 + 12 then
				local lo = (p0 - cf.Position) * V(1, 0, 1)
				local hi = (p1 - cf.Position) * V(1, 0, 1)
				local a, b = lo:Dot(cf.LookVector), hi:Dot(cf.LookVector)
				if a > b then a, b = b, a end
				if b > -part.Size.Z / 2 and a < part.Size.Z / 2 then SW.splitPart(part, a, b) end
			end
		end
	end
	-- 2) bay surface + outer pavement following the curve
	local m = B.model("LayBy_" .. math.floor(d0), info.model)
	local steps = math.max(1, math.ceil((d1 - d0) / 6))
	for i = 0, steps - 1 do
		local da, db = d0 + (d1 - d0) * i / steps, d0 + (d1 - d0) * (i + 1) / steps
		local pa, ta, na = at(da)
		local pb = at(db)
		local mid, len = (pa + pb) / 2, (pb - pa).Magnitude
		local look = CFrame.lookAt(mid, pb)
		local off = na:Dot(look.RightVector) > 0 and 1 or -1
		local seg = B.part("LayBy_Seg", V(DEPTH + 0.4, 1, len + 0.3), look * CFrame.new(off * (W / 2 + DEPTH / 2 - 0.2), 0.186 - 0.5, 0), B.C.Asphalt, Enum.Material.Asphalt, m)
		seg:SetAttribute("RoadSurface", true); seg.CastShadow = false
		B.part("Pavement_LayBy", V(sw, 1, len + 0.3), look * CFrame.new(off * (W / 2 + DEPTH + sw / 2), 0.2, 0), B.C.Walk, Enum.Material.Concrete, m)
	end
	-- 3) square build-outs closing both ends
	for _, d in { d0, d1 } do
		local p, t, n = at(d)
		local c = p + n * (W / 2 + (DEPTH + sw) / 2)
		B.part("Pavement_LayByEnd", V(DEPTH + sw, 1, 2.4), CFrame.lookAt(V(c.X, 0.2, c.Z), V(c.X + t.X, 0.2, c.Z + t.Z)), B.C.Walk, Enum.Material.Concrete, m)
	end
	-- 4) white bay lines, a P sign and some parked cars
	local nb = math.floor((d1 - d0 - 3) / 13)
	local start = d0 + 1.5 + ((d1 - d0 - 3) - nb * 13) / 2
	local cars = 0
	for k = 0, nb do
		local p, t, n = at(start + k * 13)
		local c = p + n * (W / 2 + DEPTH / 2)
		B.part("BayLine", V(0.35, 0.05, DEPTH - 0.6), CFrame.lookAt(V(c.X, 0.21, c.Z), V(c.X + n.X, 0.21, c.Z + n.Z)), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, m, { mark = true })
		if k < nb and self.rng:NextNumber() < (fill or 0.5) then
			local q, tq, nq = at(start + k * 13 + 6.5)
			local cp = q + nq * (W / 2 + DEPTH / 2 - 0.2)
			cars += 1
			B.parkedCar(workspace.Town.ParkedVehicles, self.name .. "Car_Bay" .. math.floor(d0) .. "_" .. k, CFrame.lookAt(cp, cp + tq * s), SW.carColours[self.rng:NextInteger(1, #SW.carColours)])
		end
	end
	local ps, pt, pn = at(d0 + 3)
	local sp = ps + pn * (W / 2 + DEPTH + sw - 0.8)
	E.parkingSign(m, CFrame.lookAt(V(sp.X, 0.7, sp.Z), V(sp.X - pn.X, 0.7, sp.Z - pn.Z)))
	info.layby = info.layby or {}
	info.layby[s] = { d0, d1 }
	table.insert(self.noPark, { info = info, from = d0 - 14, to = d1 + 14, s = s })
	self:say(("lay-by on %s: %d bays, %d cars"):format(info.name, nb, cars))
end

---------------------------------------------------------------- homes
function Area:homesAlong(info, kind)
	local F, E = self.F, self.E
	local made, last = 0, nil
	local ignore = F.ignoreList()
	local setback, garden, wC, dC, spacing = 8, 8, 34, 16, 36
	local from = 30
	for _, s in info.skips do if s[1] <= from then from = math.max(from, s[2]) end end
	local to = info.total - (info.circle and 26 or 30)
	for _, s in { 1, -1 } do
		local d = from
		while d <= to do
			if inRanges(info.skips, d) then d += 4; continue end
			local front, facing = self:spot(info, d, s, setback)
			local base = CFrame.lookAt(front, front + facing)
			if F.free(base * CFrame.new(0, 7.5, (dC - garden) / 2), V(wC, 13, dC + garden), ignore)
				and F.free(base * CFrame.new(0, 0.15, dC / 2), V(wC, 0.7, dC), ignore) then
				made += 1
				last = E.buildHome(kind or info.homes or "estate", self.homes, info.name .. "_Home_" .. made, front, facing, self.rng, last)
				d += spacing + self.rng:NextNumber(-3, 4)
			else
				d += 4
			end
		end
	end
	return made
end

function Area:circleHomes(info)
	if not info.circle then return 0 end
	local SW, F, E = self.SW, self.F, self.E
	local c = info.circle
	local entry = SW.entryDirection(info.samples, info.total, c)
	local rFront = SW.R_OUT + 8
	local ignore = F.ignoreList()
	local made, last, a = 0, nil, math.rad(48)
	while a < math.rad(312) do
		local radial = CFrame.Angles(0, a, 0):VectorToWorldSpace(entry)
		local front = c + radial * rFront
		local base = CFrame.lookAt(front, front - radial)
		if F.free(base * CFrame.new(0, 7.5, 4), V(32, 13, 24), ignore) and F.free(base * CFrame.new(0, 0.15, 8), V(32, 0.7, 16), ignore) then
			made += 1
			last = E.buildHome("village", self.homes, info.name .. "_CircleHome_" .. made, V(front.X, 0, front.Z), -radial, self.rng, last)
			a += 33 / rFront
		else
			a += math.rad(5)
		end
	end
	return made
end

function Area:allHomes()
	for _, info in self.infos do
		local n = self:homesAlong(info)
		local c = self:circleHomes(info)
		self:say(info.name .. ": " .. n .. " homes" .. (c > 0 and (" + " .. c .. " round the circle") or ""))
	end
end

-- homes of OTHER districts whose front no longer faces a road (e.g. round a turning circle that was removed)
function Area:removeOrphans(folder, pattern)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Roads }
	local n = 0
	for _, h in folder:GetChildren() do
		if h:IsA("Model") and h.Name:match(pattern) then
			local pp = h.PrimaryPart or h:FindFirstChildWhichIsA("BasePart")
			if pp then
				local look = pp.CFrame.LookVector * V(1, 0, 1)
				-- (the walls' LookVector points out of the front of the home)
				local front = pp.Position + look.Unit * (pp.Size.Z / 2)
				local near = workspace:GetPartBoundsInRadius(V(front.X, 0, front.Z) + look.Unit * 12, 10, params)
				local road = false
				for _, r in near do if r.Name:match("^Pavement") or r:GetAttribute("RoadSurface") then road = true break end end
				if not road then h:Destroy(); n += 1 end
			end
		end
	end
	return n
end

-- remove old homes / trees / parked cars that now sit on this area's new roads
function Area:clearOnRoads(folders)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = folders
	local victims = {}
	for _, part in self.roads:GetDescendants() do
		if part:IsA("BasePart") and part.CanQuery then
			for _, hit in workspace:GetPartsInPart(part, params) do
				-- climb to the model that sits directly in a folder (a home, a tree, a car), never higher
				local top = hit
				while top.Parent and not top.Parent:IsA("Folder") and top.Parent ~= workspace.Town.Nature.Countryside do top = top.Parent end
				if top ~= workspace.Town.Nature.Countryside then victims[top] = true end
			end
		end
	end
	local names = {}
	for v in victims do table.insert(names, v.Name); v:Destroy() end
	if #names > 0 then self:say("cleared off the new roads: " .. table.concat(names, ", ")) end
end

---------------------------------------------------------------- trees, lights, parked cars, name signs
function Area:finish(opts)
	opts = opts or {}
	local SW, F, B, E = self.SW, self.F, self.B, self.E
	local b = self.bounds
	local function inB(p) return p.X > b.x0 - 20 and p.X < b.x1 + 20 and p.Z > b.z0 - 20 and p.Z < b.z1 + 20 end
	-- old trees on the new roads / homes / extras
	local params = OverlapParams.new(); params.FilterType = Enum.RaycastFilterType.Include; params.FilterDescendantsInstances = { self.town }
	local removed = 0
	for _, t in workspace.Town:GetDescendants() do
		if t:IsA("Model") and t.Parent and t:FindFirstChild("Trunk") and not t:IsDescendantOf(self.town) and inB(t:GetPivot().Position) then
			local bad = SW.treeIsBad(t)
			if not bad then local cf, size = t:GetBoundingBox(); bad = #workspace:GetPartBoundsInBox(cf, size * 0.8, params) > 0 end
			if bad then t:Destroy(); removed += 1 end
		end
	end
	-- street lights, alternating sides
	local nl = 0
	for _, info in self.infos do
		local s = 1
		for d = 20, info.total - (info.circle and 30 or 15), 48 do
			if not inRanges(info.skips, d) then
				local front, facing = self:spot(info, d, s, -0.8)
				if F.free(CFrame.new(front.X, 8, front.Z), V(1, 12, 1)) then
					nl += 1
					B.streetLight(workspace.Town.StreetLights, self.name .. "Light_" .. nl, front, facing)
				end
				s = -s
			end
		end
	end
	-- new trees on the verges
	local nt = 0
	for _, info in self.infos do
		for d = 40, info.total - 40, 24 do
			if not inRanges(info.skips, d) and self.rng:NextNumber() < 0.6 then
				local s = self.rng:NextNumber() < 0.5 and 1 or -1
				local front = self:spot(info, d, s, 3.5)
				local sc = self.rng:NextNumber(0.8, 1.15)
				if F.free(CFrame.new(front.X, 8, front.Z), V(7 * sc, 14, 7 * sc)) then
					nt += 1; E.niceTree(self.extras, "Tree_" .. nt, front, sc, self.rng)
				end
			end
		end
	end
	for _, p in opts.trees or {} do
		if F.free(CFrame.new(p.X, 8, p.Z), V(8, 14, 8)) then nt += 1; E.niceTree(self.extras, "Tree_" .. nt, p, self.rng:NextNumber(1, 1.3), self.rng) end
	end
	-- parked cars along the kerbs (not beside lay-bys)
	local ignore = F.ignoreList()
	local nc = 0
	for _, info in self.infos do
		local endGap = info.circle and 34 or 26
		for _, s in { 1, -1 } do
			for d = 26, info.total - endGap, 15 do
				local skip = inRanges(info.skips, d)
				for _, np in self.noPark do if np.info == info and d > np.from and d < np.to then skip = true end end
				if not skip and self.rng:NextNumber() < (opts.carFill or 0.28) then
					local pos, tan = F.at(info.samples, d)
					local normal = Vector3.yAxis:Cross(tan) * s
					local p = pos + normal * (info.W / 2 - 3.7)
					local cf = CFrame.lookAt(p, p + tan * s)
					if F.free(cf * CFrame.new(0, 3, 0), V(6.6, 3.5, 13.5), ignore) then
						nc += 1
						B.parkedCar(workspace.Town.ParkedVehicles, self.name .. "Car_" .. nc, cf, SW.carColours[self.rng:NextInteger(1, #SW.carColours)])
					end
				end
			end
		end
	end
	-- street name plates at the ends
	for _, info in self.infos do
		local ends = { 14 }
		if info.spec and info.spec.endMouth then table.insert(ends, info.total - 14) end
		for _, d in ends do
			local pos, tan = F.at(info.samples, d)
			local normal = Vector3.yAxis:Cross(tan)
			for _, s in { -1, 1 } do
				local p = pos + normal * s * (info.W / 2 + info.sw + 2)
				local cf = CFrame.lookAt(p, p + tan)
				if F.free(cf * CFrame.new(0, 2, 0), V(7.6, 3.6, 0.6)) then E.nameSign(self.extras, cf, info.label or info.name); break end
			end
		end
	end
	self:say(("old trees removed %d, lights %d, new trees %d, parked cars %d"):format(removed, nl, nt, nc))
end

---------------------------------------------------------------- AI road map + minimap (run once after all areas)
function EB.maps(names)
	local RG = require(DT.RoadGraphBuilder:Clone())
	RG.build()
	RG.save()
	local mm = game.ReplicatedStorage:FindFirstChild("MiniMapRoads")
	local added, removed = 0, 0
	if not mm then return "road map rebuilt (no minimap folder)" end
	local sample
	for _, c in mm:GetChildren() do if not c:GetAttribute("Estate") and not c:GetAttribute("NWEstate") then sample = c break end end
	for _, n in names do
		for _, c in mm:GetChildren() do if c:GetAttribute("Estate") == n then c:Destroy() end end
		local folder = workspace.Roads:FindFirstChild(n)
		if folder then
			for _, p in folder:GetDescendants() do
				if p:IsA("BasePart") and (p:GetAttribute("RoadSurface") or p.Name:match("^Surface") or p.Name:match("^GoreFill")) then
					local c = p:Clone(); c:ClearAllChildren()
					for k in c:GetAttributes() do c:SetAttribute(k, nil) end
					c:SetAttribute("Estate", n); c.Name = "Part"; c.Material = Enum.Material.SmoothPlastic
					if sample then c.Color = sample.Color end
					c.Anchored = true; c.CanCollide = false; c.CanQuery = false; c.CanTouch = false
					c.Parent = mm; added += 1
				end
			end
		end
	end
	-- minimap pieces of roads that no longer exist (old car park etc.) are removed by the caller
	return "road map rebuilt; minimap pieces added: " .. added
end

return EB
