-- RoadFixKit: tidies the small-road estates after they were built (developer tool used by Claude).
-- * K.layBy: real-size parallel-parking lay-bys (22-stud bays, 10 deep, tapered ends)
-- * K.mouthFills: closes the little grass wedges where a street meets another road at an angle
-- * K.cutPavementOnRoads: removes pavement that pokes out over another road (the "A" shapes at forks)
-- * K.fillHoles: fills small grass holes that are boxed in by road / pavement at junctions
-- * K.bridgePavementGaps: closes short gaps in pavements (e.g. left over from old turning circles)
local K = {}
local DT = game.ServerStorage.DevTools
local V = Vector3.new
local SW = require(DT.StreetWorks:Clone())
local B, F = SW.B, SW.F
local E = require(DT.EstateKit:Clone())
K.SW, K.B, K.F, K.E = SW, B, F, E
K.log = {}
local function say(s) table.insert(K.log, s) end
K.say = say
local INC = Enum.RaycastFilterType.Include

K.ESTATES = { "NorthWestEstate", "MeadowEstate", "HawthornEstate", "WillowbrookEstate", "SwallowEstate" }
local SKIP = { Highway = true, DrivingCentre = true, Signs = true, TrafficSignals = true, Crossings = true }

local function isPave(n) return (n:match("^Pavement") or n:match("^Kerb") or n:match("^Island") or n:match("^BayEnd")) ~= nil end
local function isRoad(p)
	local n = p.Name
	if isPave(n) then return false end
	if p:GetAttribute("RoadSurface") then return true end
	return (n:match("^Seg") or n:match("^Surface") or n:match("^GoreFill") or n:match("^Ring") or n:match("^JoinFill")
		or n:match("^LayBy") or n:match("^JunctionFill") or n:match("^MouthFill") or n:match("^Driveway")) ~= nil
end
K.isRoad, K.isPave = isRoad, isPave

-- the street model a part belongs to (top-most Model below a Folder), or the part itself
local function owner(p)
	local o, cur = p, p.Parent
	while cur and cur:IsA("Model") do o = cur; cur = cur.Parent end
	return o
end
K.owner = owner
local function topFolder(p)
	local cur = p
	while cur.Parent and cur.Parent ~= workspace.Roads do cur = cur.Parent end
	return cur.Name
end
K.topFolder = topFolder

function K.collect()
	local roads, paves, all = {}, {}, {}
	for _, f in workspace.Roads:GetChildren() do
		if not SKIP[f.Name] then
			for _, p in f:GetDescendants() do
				if p:IsA("BasePart") and p.Position.Y < 1.5 then
					table.insert(all, p)
					if isRoad(p) then table.insert(roads, p) elseif isPave(p.Name) then table.insert(paves, p) end
				end
			end
		end
	end
	return roads, paves, all
end

-- keep only the parts of a straight piece outside the given intervals (measured along its LookVector)
local function cutIntervals(part, ivs)
	local L = part.Size.Z
	local keep, from = {}, -L / 2
	table.sort(ivs, function(a, b) return a[1] < b[1] end)
	for _, iv in ivs do
		if iv[1] > from then table.insert(keep, { from, math.min(iv[1], L / 2) }) end
		from = math.max(from, iv[2])
	end
	if from < L / 2 then table.insert(keep, { from, L / 2 }) end
	for k, pc in keep do
		local len = pc[2] - pc[1]
		if len > 0.4 then
			local c = part:Clone()
			c.Size = V(part.Size.X, part.Size.Y, len)
			c.CFrame = part.CFrame * CFrame.new(0, 0, -(pc[1] + pc[2]) / 2)
			c.Name = part.Name .. "c" .. k
			c.Parent = part.Parent
		end
	end
	part:Destroy()
end
K.cutIntervals = cutIntervals

---------------------------------------------------------------- street centre lines from the area builders
function K.specFor(moduleName, street)
	local src = DT[moduleName].Source
	local i = src:find('name = "' .. street .. '"', 1, true)
	assert(i, "no street " .. street)
	local c = src:find("ctrl = {", i, true)
	local e = src:find("}", c + 8, true)
	local head = src:sub(i, c)
	local ctrl = {}
	for x, z in src:sub(c, e):gmatch("P%(([%-%d%.]+),%s*([%-%d%.]+)%)") do table.insert(ctrl, V(tonumber(x), 0, tonumber(z))) end
	local samples, total = B.pathSamples(ctrl, 8)
	return { samples = samples, total = total, ctrl = ctrl, W = tonumber(head:match("W = (%d+)")) or 24, sw = tonumber(head:match("sw = (%d+)")) or 5 }
end

---------------------------------------------------------------- real-size lay-by
-- o = { area = "MeadowEstate", module = "Area_OldSpawn", street = "MeadowLane", d0, d1, s = 1, fill = 0.4, seed, oldD0 }
K.BAY, K.DEPTH = 22, 10
function K.layBy(o)
	local sp = K.specFor(o.module, o.street)
	local samples, W, sw, s = sp.samples, sp.W, sp.sw, o.s or 1
	local model = workspace.Roads[o.area][o.street]
	local rng = Random.new(o.seed or 5)
	local BAY, DEPTH = K.BAY, K.DEPTH
	local function at(d) local p, t = F.at(samples, d); return p, t, Vector3.yAxis:Cross(t) * s end
	local function pt(d, lat) local p, t, n = at(d); return p + n * lat end
	local d0, d1 = o.d0, o.d1
	-- 0) remove the old lay-by and its cars
	local oldName = "LayBy_" .. math.floor(o.oldD0 or d0)
	local old = model:FindFirstChild(oldName)
	if old then old:Destroy() end
	for _, c in workspace.Town.ParkedVehicles:GetChildren() do
		if c.Name:match("^" .. o.area .. "Car_Bay" .. math.floor(o.oldD0 or d0) .. "_") then c:Destroy() end
	end
	-- 1) cut this side's pavement between d0 and d1 (harmless where it is already cut)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and (part.Name:match("^Pavement") or part.Name:match("^Kerb")) then
			local cf = part.CFrame
			local best, bd = 1e9, 0
			for _, smp in samples do
				local dd = (V(cf.X, 0, cf.Z) - smp.pos).Magnitude
				if dd < best then best = dd; bd = smp.dist end
			end
			local cp, ct, cn = at(bd)
			local onSide = (V(cf.X, 0, cf.Z) - cp):Dot(cn) > 0
			if onSide and bd > d0 - 14 and bd < d1 + 14 then
				-- exact cut points: where this piece's centre line crosses the normals at d0 and d1
				local function cross(d)
					local p, t = F.at(samples, d)
					-- solve along-coordinate u of the piece where (point - p) . t = 0
					local look = cf.LookVector * V(1, 0, 1)
					local denom = look:Dot(t)
					if math.abs(denom) < 0.05 then return nil end
					return (p - V(cf.X, 0, cf.Z)):Dot(t) / denom
				end
				local a, b = cross(d0), cross(d1)
				if a and b then
					if a > b then a, b = b, a end
					if b > -part.Size.Z / 2 and a < part.Size.Z / 2 then cutIntervals(part, { { a, b } }) end
				end
			end
		end
	end
	-- 2) bays
	local len = d1 - d0
	local nb = math.floor((len - 12) / BAY)
	assert(nb >= 1, "lay-by too short")
	local T = (len - nb * BAY) / 2
	local a0, a1 = d0 + T, d1 - T
	local m = Instance.new("Model"); m.Name = "LayBy_" .. math.floor(d0); m.Parent = model
	local TOP = 0.184
	local function strip(name, latA, latB, da, db, top, color, mat, isRoadPart)
		local lat = (latA + latB) / 2
		local A, Bp = pt(da, lat), pt(db, lat)
		local mid = (A + Bp) / 2
		local p = B.part(name, V(math.abs(latB - latA), 1, (Bp - A).Magnitude + 0.3), CFrame.lookAt(V(mid.X, top - 0.5, mid.Z), V(Bp.X, top - 0.5, Bp.Z)), color, mat, m)
		if isRoadPart then p:SetAttribute("RoadSurface", true) end
		p.CastShadow = false
		return p
	end
	local steps = math.max(1, math.ceil((a1 - a0) / 4))
	for i = 0, steps - 1 do
		local da, db = a0 + (a1 - a0) * i / steps, a0 + (a1 - a0) * (i + 1) / steps
		strip("LayBy_Seg", W / 2 - 0.3, W / 2 + DEPTH + 0.3, da, db, TOP, B.C.Asphalt, Enum.Material.Asphalt, true)
		local pv = strip("Pavement_LayBy", W / 2 + DEPTH, W / 2 + DEPTH + sw, da, db, 0.7, B.C.Walk, Enum.Material.Concrete, false)
		pv.CastShadow = true
	end
	-- tapered ends: asphalt triangle + sloping kerb so cars can pull in and out
	for _, pair in { { d0, a0 }, { d1, a1 } } do
		local dE, dF = pair[1], pair[2]
		local tri = SW.triangle(m, "LayBy_Taper", pt(dE, W / 2 - 0.3), pt(dF, W / 2 - 0.3), pt(dF, W / 2 + DEPTH + 0.3), TOP, 1, B.C.Asphalt, Enum.Material.Asphalt)
		for _, w in tri or {} do w:SetAttribute("RoadSurface", true); w.CastShadow = false end
		-- sloping kerb: quad from the old pavement end out to the bay pavement
		local A, A2, B2, Bp = pt(dE, W / 2), pt(dE, W / 2 + sw + 0.1), pt(dF, W / 2 + DEPTH + sw), pt(dF, W / 2 + DEPTH)
		for _, t3 in { { A, A2, B2 }, { A, B2, Bp } } do
			local ws = SW.triangle(m, "Kerb_LayByTaper", t3[1], t3[2], t3[3], 0.7, 1, B.C.Walk, Enum.Material.Concrete)
			for _, w in ws or {} do w.CastShadow = false end
		end
	end
	-- 3) white bay markings: line along the road edge + dividers
	local function mark(name, cf, size)
		local p = B.part(name, size, cf, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, m)
		p.CanCollide = false; p.CastShadow = false
		return p
	end
	for k = 0, nb do
		local d = a0 + k * BAY
		local A, Bq = pt(d, W / 2 + 0.3), pt(d, W / 2 + DEPTH - 0.4)
		local mid = (A + Bq) / 2
		mark("BayLine", CFrame.lookAt(V(mid.X, 0.2, mid.Z), V(Bq.X, 0.2, Bq.Z)), V(0.35, 0.05, (Bq - A).Magnitude))
	end
	local ls = math.ceil((a1 - a0) / 4)
	for i = 0, ls - 1 do
		local da, db = a0 + (a1 - a0) * i / ls, a0 + (a1 - a0) * (i + 1) / ls
		local A, Bq = pt(da, W / 2 + 0.3), pt(db, W / 2 + 0.3)
		local mid = (A + Bq) / 2
		mark("BayLine", CFrame.lookAt(V(mid.X, 0.2, mid.Z), V(Bq.X, 0.2, Bq.Z)), V(0.35, 0.05, (Bq - A).Magnitude + 0.1))
	end
	-- 4) parked cars (always at least one free bay to practise in) + P sign
	local filled = {}
	for k = 0, nb - 1 do filled[k] = rng:NextNumber() < (o.fill or 0.4) and not (o.keepFree and o.keepFree[k]) end
	local free = 0
	for k = 0, nb - 1 do if not filled[k] then free += 1 end end
	if free == 0 then filled[rng:NextInteger(0, nb - 1)] = false end
	local cars = 0
	for k = 0, nb - 1 do
		if filled[k] then
			local dc = a0 + (k + 0.5) * BAY
			local _, tq = at(dc)
			local cp = pt(dc, W / 2 + DEPTH / 2 + 0.2)
			cars += 1
			B.parkedCar(workspace.Town.ParkedVehicles, o.area .. "Car_Bay" .. math.floor(d0) .. "_" .. k, CFrame.lookAt(cp, cp + tq * s), SW.carColours[rng:NextInteger(1, #SW.carColours)])
		end
	end
	local _, _, pn = at(a0 + 2)
	local sgn = pt(a0 + 2, W / 2 + DEPTH + sw - 0.8)
	E.parkingSign(m, CFrame.lookAt(V(sgn.X, 0.7, sgn.Z), V(sgn.X - pn.X, 0.7, sgn.Z - pn.Z)))
	-- 5) clear small things now standing on the bigger lay-by (lights, trees, benches...); report homes
	local ov = OverlapParams.new(); ov.FilterType = INC; ov.FilterDescendantsInstances = { workspace.Town }
	local gone, homes = {}, {}
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "BayLine" then
			for _, h in workspace:GetPartsInPart(p, ov) do
				local top = h
				while top.Parent and not top.Parent:IsA("Folder") do top = top.Parent end
				if top.Parent and not top.Name:match("Car_Bay") and top ~= workspace.Town.Nature.Countryside then
					local small = top.Name:match("^Tree") or top.Name:match("Light") or top.Name:match("Bench") or top.Name:match("Flower") or top.Name:match("Sign") or top.Name:match("Car_") or top.Name:match("Bin") or top.Name:match("Lamp")
					if small then gone[top] = true else homes[top.Name] = true end
				end
			end
		end
	end
	local gn = {}
	for g in gone do table.insert(gn, g.Name); g:Destroy() end
	local hn = {}
	for h in homes do table.insert(hn, h) end
	say(("lay-by %s %d-%d: %d bays of %d, tapers %.1f, %d cars; cleared [%s]; blocked by [%s]"):format(o.street, d0, d1, nb, BAY, T, cars, table.concat(gn, ","), table.concat(hn, ",")))
	return { a0 = a0, a1 = a1, nb = nb, pt = pt, at = at, W = W, sw = sw, model = m }
end

-- put a stretch of pavement back (when a lay-by moves)
function K.restorePavement(o)
	local sp = K.specFor(o.module, o.street)
	local samples, W, sw, s = sp.samples, sp.W, sp.sw, o.s or 1
	local model = workspace.Roads[o.area][o.street]
	local old = model:FindFirstChild("LayBy_" .. math.floor(o.d0))
	if old then old:Destroy() end
	for _, c in workspace.Town.ParkedVehicles:GetChildren() do
		if c.Name:match("^" .. o.area .. "Car_Bay" .. math.floor(o.d0) .. "_") then c:Destroy() end
	end
	local n = math.ceil((o.d1 - o.d0) / 4)
	for i = 0, n - 1 do
		local da, db = o.d0 + (o.d1 - o.d0) * i / n, o.d0 + (o.d1 - o.d0) * (i + 1) / n
		local pa, ta = F.at(samples, da)
		local pb, tb = F.at(samples, db)
		local A = pa + Vector3.yAxis:Cross(ta) * s * (W / 2 + sw / 2)
		local Bq = pb + Vector3.yAxis:Cross(tb) * s * (W / 2 + sw / 2)
		local mid = (A + Bq) / 2
		local p = B.part("Pavement_" .. (s > 0 and "L" or "R") .. "Restored" .. i, V(sw, 1, (Bq - A).Magnitude + 0.3), CFrame.lookAt(V(mid.X, 0.2, mid.Z), V(Bq.X, 0.2, Bq.Z)), B.C.Walk, Enum.Material.Concrete, model)
		p:SetAttribute("PathPavement", true)
	end
	say(("pavement put back on %s %d-%d"):format(o.street, o.d0, o.d1))
end

---------------------------------------------------------------- junction clean-up
function K.streetModels(folders)
	local list = {}
	for _, fname in folders do
		local f = workspace.Roads:FindFirstChild(fname)
		if f then
			for _, m in f:GetDescendants() do
				if m:IsA("Model") and m:FindFirstChild("Seg_1") then table.insert(list, m) end
			end
		end
	end
	return list
end

function K.segEnds(m)
	local lo, hi, a, b = 1e9, -1e9, nil, nil
	for _, c in m:GetChildren() do
		local i = tonumber(c.Name:match("^Seg_(%d+)$"))
		if i and c:IsA("BasePart") then
			if i < lo then lo, a = i, c end
			if i > hi then hi, b = i, c end
		end
	end
	local ends = {}
	local function flat(v) return V(v.X, 0, v.Z) end
	if a then local lk = flat(a.CFrame.LookVector).Unit; table.insert(ends, { seg = a, pos = flat(a.Position - lk * a.Size.Z / 2), out = -lk, W = a.Size.X, which = "start", model = m }) end
	if b then local lk = flat(b.CFrame.LookVector).Unit; table.insert(ends, { seg = b, pos = flat(b.Position + lk * b.Size.Z / 2), out = lk, W = b.Size.X, which = "end", model = m }) end
	return ends
end

-- grass wedges where a street's square end meets another road at an angle: continue the street under that road
function K.mouthFills(folders, dry)
	local roads = K.collect()
	local ov = OverlapParams.new(); ov.FilterType = INC; ov.FilterDescendantsInstances = roads
	local rp = RaycastParams.new(); rp.FilterType = INC
	local made, zones = 0, {}
	for _, m in K.streetModels(folders) do
		local own = owner(m)
		for _, e in K.segEnds(m) do
			local cands = {}
			for _, r in workspace:GetPartBoundsInRadius(e.pos, 45, ov) do if owner(r) ~= own then table.insert(cands, r) end end
			if #cands > 0 then
				rp.FilterDescendantsInstances = cands
				local function hit(p) return workspace:Raycast(V(p.X, 3, p.Z), V(0, -6, 0), rp) ~= nil end
				local right = Vector3.yAxis:Cross(e.out)
				if hit(e.pos + e.out * 1.5) then
					table.insert(zones, { c = e.pos, r = 36, why = m.Name .. " " .. e.which })
					local L
					for t = 0, 18, 0.5 do
						if hit(e.pos + e.out * t + right * (e.W / 2 - 0.3)) and hit(e.pos + e.out * t - right * (e.W / 2 - 0.3)) then L = t; break end
					end
					if L and L > 0.6 then
						made += 1
						say(("mouth fill %s.%s %s: %.1f studs"):format(m.Parent.Name, m.Name, e.which, L))
						if not dry then
							local Lf = L + 1.5
							local c = e.pos + e.out * (Lf / 2 - 0.3)
							local p = B.part("MouthFill_" .. e.which, V(e.W, 1, Lf + 0.6), CFrame.lookAt(V(c.X, 0.178 - 0.5, c.Z), V(c.X + e.out.X, 0.178 - 0.5, c.Z + e.out.Z)), B.C.Asphalt, Enum.Material.Asphalt, m)
							p:SetAttribute("RoadSurface", true); p.CastShadow = false
						end
					elseif not L then
						say(("mouth %s.%s %s: other road never covers both corners"):format(m.Parent.Name, m.Name, e.which))
					end
				end
			end
		end
	end
	return made, zones
end

-- zones round every Y fork (where a branch leaves its main street)
function K.forkZones(folders)
	local zones = {}
	for _, m in K.streetModels(folders) do
		local s1 = m:FindFirstChild("Seg_1")
		if s1 then
			local e = K.segEnds(m)[1]
			-- a branch starts on another street's centre line
			local rp = RaycastParams.new(); rp.FilterType = INC
			local cands = {}
			for _, sib in m.Parent:GetChildren() do if sib ~= m and sib:IsA("Model") then table.insert(cands, sib) end end
			rp.FilterDescendantsInstances = cands
			if #cands > 0 and workspace:Raycast(V(e.pos.X, 3, e.pos.Z) - e.out * 2, V(0, -6, 0), rp) and workspace:Raycast(V(e.pos.X, 3, e.pos.Z) + e.out * 3, V(0, -6, 0), rp) then
				table.insert(zones, { c = e.pos - e.out * 30, r = 48, why = m.Name .. " fork" })
			end
		end
	end
	return zones
end

-- pavement (and kerb) that lies over ANOTHER street's road surface is cut away
function K.cutPavementOnRoads(dry, folderSet)
	local roads, paves = K.collect()
	local ov = OverlapParams.new(); ov.FilterType = INC; ov.FilterDescendantsInstances = roads
	local rp = RaycastParams.new(); rp.FilterType = INC
	local stats, cuts = {}, 0
	for i, pv in paves do
		if pv.Parent and pv:IsA("Part") and pv.Shape == Enum.PartType.Block and pv.Size.Z > 0.3 and (not folderSet or folderSet[topFolder(pv)]) then
			local own = owner(pv)
			local cands = {}
			if own.Name:match("^Roundabout") then cands = nil end
			for _, r in (cands and workspace:GetPartBoundsInBox(pv.CFrame, pv.Size + V(0, 3, 0), ov) or {}) do
				if owner(r) ~= own then table.insert(cands, r) end
			end
			if cands and #cands > 0 then
				rp.FilterDescendantsInstances = cands
				local L, X, cf = pv.Size.Z, pv.Size.X, pv.CFrame
				local look = V(cf.LookVector.X, 0, cf.LookVector.Z).Unit
				local right = Vector3.yAxis:Cross(look)
				local n = math.max(2, math.ceil((L - 0.3) / 0.5))
				local step = (L - 0.3) / n
				local lat = math.max(0, X / 2 - 0.5)
				local ivs = {}
				for k = 0, n do
					local u = -L / 2 + 0.15 + step * k
					local c = 0
					for _, l in { -lat, 0, lat } do
						local p = cf.Position + look * u + right * l
						if workspace:Raycast(V(p.X, 3, p.Z), V(0, -6, 0), rp) then c += 1 end
					end
					if c >= 2 then
						local lo, hi = u - step / 2 - 0.05, u + step / 2 + 0.05
						if #ivs > 0 and lo <= ivs[#ivs][2] + 0.01 then ivs[#ivs][2] = hi else table.insert(ivs, { lo, hi }) end
					end
				end
				if #ivs > 0 then
					if ivs[1][1] < -L / 2 + 0.6 then ivs[1][1] = -L / 2 - 1 end
					if ivs[#ivs][2] > L / 2 - 0.6 then ivs[#ivs][2] = L / 2 + 1 end
					local cutLen = 0
					for _, iv in ivs do cutLen += math.max(0, math.min(iv[2], L / 2) - math.max(iv[1], -L / 2)) end
					local key = topFolder(pv) .. "/" .. own.Name
					stats[key] = (stats[key] or 0) + cutLen
					cuts += 1
					if not dry then cutIntervals(pv, ivs) end
				end
			end
		end
		if i % 250 == 0 then task.wait() end
	end
	return cuts, stats
end

-- small grass holes boxed in by road / pavement inside the zones get filled (road or pavement, by what surrounds them)
function K.fillHoles(zones, dry, res)
	res = res or 0.5
	local _, _, all = K.collect()
	local rp = RaycastParams.new(); rp.FilterType = INC; rp.FilterDescendantsInstances = all
	local holder = workspace.Roads:FindFirstChild("JunctionFixes")
	if not holder and not dry then holder = Instance.new("Folder"); holder.Name = "JunctionFixes"; holder.Parent = workspace.Roads end
	local found = {}
	local done = {} -- cells already handled by an earlier zone (world key)
	for zi, z in zones do
		local n = math.ceil(z.r / res)
		local ox, oz = math.floor(z.c.X / res + 0.5), math.floor(z.c.Z / res + 0.5) -- snap to a world grid
		local grid = {}
		for ix = -n, n do
			grid[ix] = {}
			for iz = -n, n do
				if ix * ix + iz * iz <= n * n then
					local x, zz = (ox + ix) * res, (oz + iz) * res
					local h = workspace:Raycast(V(x, 3, zz), V(0, -6, 0), rp)
					grid[ix][iz] = (not h) and 0 or (isPave(h.Instance.Name) and 2 or 1)
				end
			end
			if ix % 16 == 0 then task.wait() end
		end
		local seen = {}
		for ix = -n, n do for iz = -n, n do
			local key = ix * 100000 + iz
			if grid[ix][iz] == 0 and not seen[key] then
				seen[key] = true
				local stack, comp, open, nR, nP = { { ix, iz } }, {}, false, 0, 0
				while #stack > 0 do
					local c = table.remove(stack)
					table.insert(comp, c)
					for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
						local a, b = c[1] + d[1], c[2] + d[2]
						local g = grid[a] and grid[a][b]
						if g == nil then open = true
						elseif g == 0 then
							local k2 = a * 100000 + b
							if not seen[k2] then seen[k2] = true; table.insert(stack, { a, b }) end
						elseif g == 1 then nR += 1 else nP += 1 end
					end
				end
				local area = #comp * res * res
				if not open and area <= 160 then
					local kind = (nR >= nP * 0.6) and "road" or (area <= 60 and "pave" or nil)
					local cx, cz = 0, 0
					for _, c in comp do cx += c[1]; cz += c[2] end
					cx, cz = (ox + cx / #comp) * res, (oz + cz / #comp) * res
					local wkey = math.floor(cx) .. "," .. math.floor(cz)
					if kind and not done[wkey] then
						done[wkey] = true
						table.insert(found, (("%s hole %.0f st2 at (%.0f, %.0f) [%s] R%d P%d"):format(kind, area, cx, cz, z.why, nR, nP)))
						if not dry then
							-- rows along X
							local rows = {}
							for _, c in comp do rows[c[2]] = rows[c[2]] or {}; table.insert(rows[c[2]], c[1]) end
							for iz2, xs in rows do
								table.sort(xs)
								local s0 = xs[1]
								for j = 1, #xs do
									if j == #xs or xs[j + 1] ~= xs[j] + 1 then
										local x0, x1 = (ox + s0) * res - res / 2 - 0.3, (ox + xs[j]) * res + res / 2 + 0.3
										local zc = (oz + iz2) * res
										local top = kind == "road" and 0.176 or 0.69
										local p = B.part(kind == "road" and "JunctionFill" or "KerbFill", V(x1 - x0, 1, res + 0.3), CFrame.new((x0 + x1) / 2, top - 0.5, zc),
											kind == "road" and B.C.Asphalt or B.C.Walk, kind == "road" and Enum.Material.Asphalt or Enum.Material.Concrete, holder)
										p.CastShadow = false
										if kind == "road" then p:SetAttribute("RoadSurface", true) end
										if j < #xs then s0 = xs[j + 1] end
									end
								end
							end
						end
					end
				end
			end
		end end
		task.wait()
	end
	return found
end

-- short gaps between two pavement ends that face each other get a straight piece
function K.bridgePavementGaps(folderSet, dry, maxGap)
	maxGap = maxGap or 26
	local roads, paves, all = K.collect()
	local rp = RaycastParams.new(); rp.FilterType = INC; rp.FilterDescendantsInstances = all
	local function classAt(p, ignore)
		local h = workspace:Raycast(V(p.X, 3, p.Z), V(0, -6, 0), rp)
		if not h then return 0 end
		if h.Instance == ignore then return -1 end
		return isPave(h.Instance.Name) and 2 or 1
	end
	local ends = {}
	for _, pv in paves do
		if pv:IsA("Part") and pv.Name:match("^Pavement") and pv.Shape == Enum.PartType.Block and folderSet[topFolder(pv)] and pv.Size.Z > 1 then
			local cf = pv.CFrame
			local look = V(cf.LookVector.X, 0, cf.LookVector.Z).Unit
			local right = Vector3.yAxis:Cross(look)
			for _, sgn in { 1, -1 } do
				local e = V(cf.X, 0, cf.Z) + look * sgn * pv.Size.Z / 2
				local o = look * sgn
				local lat = pv.Size.X / 2 - 0.6
				local g = 0
				for _, l in { -lat, 0, lat } do if classAt(e + o * 0.8 + right * l) == 0 then g += 1 end end
				if g == 3 then table.insert(ends, { part = pv, e = e, o = o, right = right, X = pv.Size.X }) end
			end
		end
	end
	local used, out = {}, {}
	for i, a in ends do
		if not used[a] then
			local best, bd
			for j, b in ends do
				if b ~= a and not used[b] and b.part ~= a.part then
					local v = b.e - a.e
					local d = v.Magnitude
					if d > 0.3 and d < maxGap and v:Dot(a.o) > 0.9 * d and (-v):Dot(b.o) > 0.9 * d and a.o:Dot(b.o) < -0.85 and math.abs(a.X - b.X) < 1 then
						if not bd or d < bd then best, bd = b, d end
					end
				end
			end
			if best then
				-- nothing but grass in between?
				local ok = true
				local dir = (best.e - a.e).Unit
				local right = Vector3.yAxis:Cross(dir)
				for t = 0.8, bd - 0.8, 0.5 do
					for _, l in { -(a.X / 2 - 0.5), 0, a.X / 2 - 0.5 } do
						if classAt(a.e + dir * t + right * l) == 1 then ok = false end
					end
				end
				local mid = (a.e + best.e) / 2
				table.insert(out, ("%s gap %.1f at (%.0f, %.0f) %s"):format(ok and "bridge" or "skip(road)", bd, mid.X, mid.Z, a.part.Parent.Name))
				if ok then
					used[a] = true; used[best] = true
					if not dry then
						local p = a.part:Clone()
						p.Name = a.part.Name .. "_Gap"
						p.Size = V(a.X, a.part.Size.Y, bd + 0.4)
						p.CFrame = CFrame.lookAt(V(mid.X, a.part.Position.Y, mid.Z), V(best.e.X, a.part.Position.Y, best.e.Z))
						p.Parent = a.part.Parent
					end
				end
			end
		end
	end
	return out
end

-- road pieces whose square corners stick out over grass past their own street's edge (sharp turns at junctions):
-- shorten that end of the piece
function K.trimOverhangs(folders, dry)
	local rp = RaycastParams.new(); rp.FilterType = INC; rp.FilterDescendantsInstances = { workspace.Roads }
	local out, nTrim = {}, 0
	for _, m in K.streetModels(folders) do
		local segs = {}
		for _, c in m:GetChildren() do
			local i = tonumber(c.Name:match("^Seg_(%d+)$"))
			if i and c:IsA("BasePart") then table.insert(segs, { i = i, p = c }) end
		end
		table.sort(segs, function(a, b) return a.i < b.i end)
		if #segs >= 2 then
			local pts = {}
			local function flat(v) return V(v.X, 0, v.Z) end
			local f1 = segs[1].p
			table.insert(pts, flat(f1.Position - f1.CFrame.LookVector * f1.Size.Z / 2))
			for _, sg in segs do table.insert(pts, flat(sg.p.Position)) end
			local fl = segs[#segs].p
			table.insert(pts, flat(fl.Position + fl.CFrame.LookVector * fl.Size.Z / 2))
			local function distPoly(p)
				local best = 1e9
				for k = 1, #pts - 1 do
					local a, b = pts[k], pts[k + 1]
					local ab = b - a
					local t = math.clamp((p - a):Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
					best = math.min(best, (a + ab * t - p).Magnitude)
				end
				return best
			end
			local own = {}
			for _, sg in segs do own[sg.p] = true end
			for _, sg in segs do
				local p = sg.p
				local W, L = p.Size.X, p.Size.Z
				local cf = p.CFrame
				local zsFront, zsBack = {}, {}
				for lx = -W / 2 + 0.3, W / 2 - 0.29, 0.75 do
					for lz = -L / 2 + 0.3, L / 2 - 0.29, 0.75 do
						local w = cf:PointToWorldSpace(V(lx, 0, lz))
						if distPoly(flat(w)) > W / 2 + 0.6 then
							-- anything else here once this piece is ignored?
							local h = workspace:Raycast(V(w.X, 3, w.Z), V(0, -6, 0), rp)
							local covered = false
							while h do
								if own[h.Instance] or h.Instance.Name:match("^Seg_") and h.Instance.Parent == m then
									h = workspace:Raycast(V(w.X, h.Position.Y - 0.02, w.Z), V(0, -3, 0), rp)
								else covered = true; break end
							end
							if not covered then
								-- local z: negative = front (LookVector side)
								if lz < 0 then table.insert(zsFront, lz) else table.insert(zsBack, lz) end
							end
						end
					end
				end
				if #zsFront + #zsBack > 0 then
					-- cut each end back past its overhang points, only inside the outer 12 studs
					local front, back = -L / 2, L / 2
					for _, z in zsFront do front = math.max(front, z + 0.6) end
					for _, z in zsBack do back = math.min(back, z - 0.6) end
					local okF = front <= -L / 2 + 12
					local okB = back >= L / 2 - 12
					local newF = okF and front or -L / 2
					local newB = okB and back or L / 2
					local len = newB - newF
					local fine = len >= 0.35 * L and (okF or #zsFront == 0) and (okB or #zsBack == 0)
					table.insert(out, ("%s %s.%s: %d/%d pts, cut front %.1f back %.1f %s"):format(fine and "trim" or "SKIP", m.Parent.Name, p.Name, #zsFront, #zsBack, newF + L / 2, L / 2 - newB, fine and "" or "(too much)"))
					if fine and not dry then
						nTrim += 1
						p.Size = V(W, p.Size.Y, len)
						p.CFrame = cf * CFrame.new(0, 0, (newF + newB) / 2)
					end
				end
			end
		end
		task.wait()
	end
	return out, nTrim
end

-- kerbside parked cars right beside a lay-by (they block pulling in/out)
function K.clearCarsNear(o, pad)
	local sp = K.specFor(o.module, o.street)
	local n = 0
	for _, c in workspace.Town.ParkedVehicles:GetChildren() do
		if c.Name:match("^" .. o.area .. "Car_%d") then
			local p = c:GetPivot().Position
			local fp = V(p.X, 0, p.Z)
			local best, bd, bs = 1e9, 0, nil
			for _, smp in sp.samples do
				local dd = (fp - smp.pos).Magnitude
				if dd < best then best = dd; bd = smp.dist; bs = smp end
			end
			if best < sp.W / 2 + 1 and bd > o.d0 - (pad or 18) and bd < o.d1 + (pad or 18) then
				local side = (fp - bs.pos):Dot(Vector3.yAxis:Cross(bs.tan)) > 0 and 1 or -1
				if side == (o.s or 1) then c:Destroy(); n += 1 end
			end
		end
	end
	say(("cars removed beside lay-by on %s: %d"):format(o.street, n))
end

-- streets that stop SHORT of the road they join (a strip of grass between): carry road + pavements across the gap
function K.closeGaps(folders, dry)
	local roads = K.collect()
	local ov = OverlapParams.new(); ov.FilterType = INC; ov.FilterDescendantsInstances = roads
	local rp = RaycastParams.new(); rp.FilterType = INC
	local out = {}
	for _, m in K.streetModels(folders) do
		local own = owner(m)
		for _, e in K.segEnds(m) do
			if not m:FindFirstChild("MouthFill_" .. e.which) then
				local cands = {}
				for _, r in workspace:GetPartBoundsInRadius(e.pos, 45, ov) do if owner(r) ~= own then table.insert(cands, r) end end
				rp.FilterDescendantsInstances = cands
				local function hit(p) return #cands > 0 and workspace:Raycast(V(p.X, 3, p.Z), V(0, -6, 0), rp) ~= nil end
				local right = Vector3.yAxis:Cross(e.out)
				local t0
				for t = 1, 14, 0.5 do if hit(e.pos + e.out * t) then t0 = t; break end end
				if t0 then
					local L
					for t = t0, t0 + 18, 0.5 do
						if hit(e.pos + e.out * t + right * (e.W / 2 - 0.3)) and hit(e.pos + e.out * t - right * (e.W / 2 - 0.3)) then L = t; break end
					end
					L = L or (t0 + 6)
					if L > 1.6 then
					table.insert(out, ("gap %s.%s %s: road %.1f away, fill %.1f"):format(m.Parent.Name, m.Name, e.which, t0, L))
					if not dry then
						local Lf = L + 1.5
						local c = e.pos + e.out * (Lf / 2 - 0.3)
						local p = B.part("MouthFill_" .. e.which, V(e.W, 1, Lf + 0.6), CFrame.lookAt(V(c.X, 0.178 - 0.5, c.Z), V(c.X + e.out.X, 0.178 - 0.5, c.Z + e.out.Z)), B.C.Asphalt, Enum.Material.Asphalt, m)
						p:SetAttribute("RoadSurface", true); p.CastShadow = false
						-- pavements: find this street's pavement width, carry each side on until it meets the other road
						local sw = 5
						for _, c2 in m:GetChildren() do if c2.Name:match("^Pavement") and c2:IsA("Part") then sw = c2.Size.X break end end
						for _, side in { 1, -1 } do
							local pe = e.pos + right * side * (e.W / 2 + sw / 2)
							local Lp
							for t = 0, L + 12, 0.5 do if hit(pe + e.out * t) then Lp = t; break end end
							if Lp and Lp > 0.3 then
								local cc = pe + e.out * (Lp / 2 - 0.25)
								local pv = B.part("Pavement_GapFill", V(sw, 1, Lp + 0.5 + 0.3), CFrame.lookAt(V(cc.X, 0.2, cc.Z), V(cc.X + e.out.X, 0.2, cc.Z + e.out.Z)), B.C.Walk, Enum.Material.Concrete, m)
								pv:SetAttribute("PathPavement", true)
							end
						end
					end
					end
				end
			end
		end
	end
	return out
end

-- notches at junction corners: two pavement ends close together at an angle get joined by a flat corner piece
function K.cornerFills(folderSet, dry, maxD)
	maxD = maxD or 9
	local _, paves, all = K.collect()
	local rp = RaycastParams.new(); rp.FilterType = INC; rp.FilterDescendantsInstances = all
	local function classAt(p)
		local h = workspace:Raycast(V(p.X, 3, p.Z), V(0, -6, 0), rp)
		if not h then return 0 end
		return isPave(h.Instance.Name) and 2 or 1
	end
	local ends = {}
	for _, pv in paves do
		if pv:IsA("Part") and pv.Name:match("^Pavement") and pv.Shape == Enum.PartType.Block and folderSet[topFolder(pv)] and pv.Size.Z > 0.6 then
			local cf = pv.CFrame
			local look = V(cf.LookVector.X, 0, cf.LookVector.Z).Unit
			local right = Vector3.yAxis:Cross(look)
			for _, sgn in { 1, -1 } do
				local e = V(cf.X, 0, cf.Z) + look * sgn * pv.Size.Z / 2
				local o = look * sgn
				local lat = pv.Size.X / 2 - 0.4
				local g = 0
				for _, l in { -lat, 0, lat } do if classAt(e + o * 0.6 + right * l) == 0 then g += 1 end end
				if g >= 2 then table.insert(ends, { part = pv, e = e, o = o, right = right, X = pv.Size.X }) end
			end
		end
	end
	local used, out = {}, {}
	local holder = workspace.Roads:FindFirstChild("JunctionFixes")
	if not holder and not dry then holder = Instance.new("Folder"); holder.Name = "JunctionFixes"; holder.Parent = workspace.Roads end
	for _, a in ends do
		if not used[a] then
			local best, bd
			for _, b in ends do
				if b ~= a and not used[b] and owner(b.part) ~= owner(a.part) then
					local d = (b.e - a.e).Magnitude
					if d < maxD and math.abs(a.o:Dot(b.o)) < 0.82 and (not bd or d < bd) then best, bd = b, d end
				end
			end
			if best then
				used[a] = true; used[best] = true
				local pts = {
					a.e + a.right * a.X / 2, a.e - a.right * a.X / 2,
					best.e + best.right * best.X / 2, best.e - best.right * best.X / 2,
				}
				-- convex hull (monotone chain in XZ)
				table.sort(pts, function(p, q) return p.X < q.X or (p.X == q.X and p.Z < q.Z) end)
				local function cross(o, p, q) return (p.X - o.X) * (q.Z - o.Z) - (p.Z - o.Z) * (q.X - o.X) end
				local lower, upper = {}, {}
				for _, p in pts do
					while #lower >= 2 and cross(lower[#lower - 1], lower[#lower], p) <= 0 do table.remove(lower) end
					table.insert(lower, p)
				end
				for i = #pts, 1, -1 do
					local p = pts[i]
					while #upper >= 2 and cross(upper[#upper - 1], upper[#upper], p) <= 0 do table.remove(upper) end
					table.insert(upper, p)
				end
				table.remove(lower); table.remove(upper)
				local hull = lower
				for _, p in upper do table.insert(hull, p) end
				local cen = V(0, 0, 0)
				for _, p in hull do cen += p end
				cen /= #hull
				local roadUnder = classAt(cen) == 1
				table.insert(out, ("%s corner at (%.0f, %.0f) gap %.1f %s/%s"):format(roadUnder and "skip(road)" or "fill", cen.X, cen.Z, bd, a.part.Parent.Name, best.part.Parent.Name))
				if not dry and not roadUnder then
					for i = 2, #hull - 1 do
						local ws = SW.triangle(holder, "Kerb_CornerFill", hull[1], hull[i], hull[i + 1], 0.69, 1, B.C.Walk, Enum.Material.Concrete)
						for _, w in ws or {} do w.CastShadow = false end
					end
				end
			end
		end
	end
	return out
end

-- rebuild every pavement inside a disc so it follows the outline of the roads exactly (clean corners and noses)
-- c = centre (Vector3), R = radius. Skips discs that contain a big road's kerb line.
function K.regenPavement(c, R, opts)
	opts = opts or {}
	do -- an earlier rebuild of this same disc goes first (its fills must not count as road)
		local par = opts.parent or workspace.Roads:FindFirstChild("JunctionFixes")
		local nm = opts.name or ("JunctionPavement_" .. math.floor(c.X) .. "_" .. math.floor(c.Z))
		local old = par and par:FindFirstChild(nm)
		if old and not opts.dry then old:Destroy() end
	end
	local h = 0.5
	local roads, paves = K.collect()
	local rp = RaycastParams.new(); rp.FilterType = INC; rp.FilterDescendantsInstances = roads
	-- big-road kerb inside? leave this junction alone
	for _, p in paves do
		if (p.Name:match("^Kerb_[LR]") and p.Size.X < 1) or p.Name:match("^Island") then
			local lp = p.CFrame:PointToObjectSpace(V(c.X, p.Position.Y, c.Z))
			local dz = math.max(0, math.abs(lp.Z) - p.Size.Z / 2)
			if math.sqrt(lp.X * lp.X + dz * dz) < R then return false, "big-road kerb in disc" end
		end
	end
	-- pavement width: most common among pieces in the disc
	local widths = {}
	local inDisc = {}
	for _, p in paves do
		if p.Parent then
			local lp = p.CFrame:PointToObjectSpace(V(c.X, p.Position.Y, c.Z))
			local dz = math.max(0, math.abs(lp.Z) - p.Size.Z / 2)
			local dx = math.max(0, math.abs(lp.X) - p.Size.X / 2)
			if math.sqrt(dx * dx + dz * dz) < R then
				table.insert(inDisc, p)
				if p:IsA("Part") and p.Name:match("^Pavement") and p.Size.Z > 3 then
					local w = math.floor(p.Size.X + 0.5)
					widths[w] = (widths[w] or 0) + p.Size.Z
				end
			end
		end
	end
	local sw, bw = opts.sw, 0
	if not sw then for w, l in widths do if l > bw then sw, bw = w, l end end end
	sw = sw or 5
	-- width references: the street pavements around the disc (not earlier rebuilt pieces)
	local refs = {}
	for _, p in paves do
		if p.Parent and p:IsA("Part") and p.Shape == Enum.PartType.Block and p.Name:match("^Pavement") and not p.Name:match("^Pavement_J") and p.Size.Z > 1 then
			local q = V(p.Position.X, 0, p.Position.Z)
			if (q - V(c.X, 0, c.Z)).Magnitude < R + 30 + p.Size.Z / 2 then
				local lk = V(p.CFrame.LookVector.X, 0, p.CFrame.LookVector.Z).Unit
				table.insert(refs, { a = q - lk * p.Size.Z / 2, b = q + lk * p.Size.Z / 2, w = p.Size.X })
			end
		end
	end
	local function widthAt(pt)
		local best, bw2 = 1e9, sw
		for _, r in refs do
			local ab = r.b - r.a
			local t = math.clamp((pt - r.a):Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
			local d = (r.a + ab * t - pt).Magnitude
			if d < best then best = d; bw2 = r.w end
		end
		return bw2
	end
	-- 1) road mask
	local n = math.ceil((R + sw + 4) / h)
	local ox, oz = c.X, c.Z
	local mask = {}
	for i = -n, n do
		mask[i] = {}
		for j = -n, n do
			mask[i][j] = workspace:Raycast(V(ox + i * h, 3, oz + j * h), V(0, -6, 0), rp) and 1 or 0
		end
		if i % 20 == 0 then task.wait() end
	end
	-- smooth the road shape: closing (fills notches / wedges) then opening (drops thin bumps)
	local raw = mask
	local function morph(src, rad, wantAll)
		local k = math.ceil(rad / h)
		local offs = {}
		for di = -k, k do for dj = -k, k do if di * di + dj * dj <= k * k then table.insert(offs, { di, dj }) end end end
		local dst = {}
		for ii = -n, n do
			dst[ii] = {}
			for jj = -n, n do
				local v
				if wantAll then
					v = 1
					for _, o in offs do local r2 = src[ii + o[1] ]; local q = r2 and r2[jj + o[2] ] or 0; if q == 0 then v = 0 break end end
				else
					v = 0
					for _, o in offs do local r2 = src[ii + o[1] ]; local q = r2 and r2[jj + o[2] ] or 0; if q == 1 then v = 1 break end end
				end
				dst[ii][jj] = v
			end
			if ii % 24 == 0 then task.wait() end
		end
		return dst
	end
	local rc, ro = opts.close or 2.5, opts.open or 1.5
	if rc > 0 then mask = morph(morph(mask, rc, false), rc, true) end
	if ro > 0 then mask = morph(morph(mask, ro, true), ro, false) end
	-- the grid edge stays as it was (morphology is unreliable there)
	local edge = math.ceil((rc + ro) / h) + 1
	-- soften the outline: gaussian blur of the mask, outline = where it crosses one half
	local sig = (opts.blur or 1.5) / h
	local kr = math.ceil(sig * 3)
	local kern, ks = {}, 0
	for t = -kr, kr do kern[t] = math.exp(-(t * t) / (2 * sig * sig)); ks += kern[t] end
	for t = -kr, kr do kern[t] /= ks end
	local tmp, fld = {}, {}
	for ii = -n, n do
		tmp[ii] = {}
		for jj = -n, n do
			local v = 0
			for t = -kr, kr do local q = mask[ii][math.clamp(jj + t, -n, n)]; v += q * kern[t] end
			tmp[ii][jj] = v
		end
	end
	task.wait()
	for ii = -n, n do
		fld[ii] = {}
		for jj = -n, n do
			local v = 0
			for t = -kr, kr do v += tmp[math.clamp(ii + t, -n, n)][jj] * kern[t] end
			fld[ii][jj] = v
		end
		if ii % 30 == 0 then task.wait() end
	end
	for ii = -n, n do for jj = -n, n do mask[ii][jj] = fld[ii][jj] >= 0.5 and 1 or 0 end end
	for ii = -n, n do for jj = -n, n do if math.abs(ii) > n - edge or math.abs(jj) > n - edge then mask[ii][jj] = raw[ii][jj] end end end
	local function isRoadAt(p)
		local i, j = math.floor((p.X - ox) / h + 0.5), math.floor((p.Z - oz) / h + 0.5)
		return mask[i] and mask[i][j] == 1
	end
	-- 2) marching squares -> segments between edge midpoints
	local pos, adj = {}, {}
	local function ek(kind, i, j)
		local k = kind .. i .. ":" .. j
		if not pos[k] then
			if kind == "h" then
				local va, vb = fld[i][j], fld[i + 1] and fld[i + 1][j] or fld[i][j]
				local t = (vb ~= va) and math.clamp((0.5 - va) / (vb - va), 0, 1) or 0.5
				pos[k] = V(ox + (i + t) * h, 0, oz + j * h)
			else
				local va, vb = fld[i][j], fld[i][j + 1] or fld[i][j]
				local t = (vb ~= va) and math.clamp((0.5 - va) / (vb - va), 0, 1) or 0.5
				pos[k] = V(ox + i * h, 0, oz + (j + t) * h)
			end
			adj[k] = {}
		end
		return k
	end
	local function link(a, b) table.insert(adj[a], b); table.insert(adj[b], a) end
	for i = -n, n - 1 do
		for j = -n, n - 1 do
			local a, b, cc, d = mask[i][j], mask[i + 1][j], mask[i + 1][j + 1], mask[i][j + 1]
			local idx = a + b * 2 + cc * 4 + d * 8
			if idx ~= 0 and idx ~= 15 then
				local B_ = ek("h", i, j)      -- edge a-b
				local R_ = ek("v", i + 1, j)  -- edge b-c
				local T_ = ek("h", i, j + 1)  -- edge d-c
				local L_ = ek("v", i, j)      -- edge a-d
				local e = {}
				if a ~= b then table.insert(e, B_) end
				if b ~= cc then table.insert(e, R_) end
				if cc ~= d then table.insert(e, T_) end
				if d ~= a then table.insert(e, L_) end
				if #e == 2 then link(e[1], e[2])
				elseif #e == 4 then
					if a == 1 then link(B_, L_); link(R_, T_) else link(B_, R_); link(T_, L_) end
				end
			end
		end
	end
	-- 3) trace polylines
	local seen, lines = {}, {}
	local function trace(start)
		local line = { start }
		seen[start] = true
		local cur = start
		while true do
			local nxt
			for _, q in adj[cur] do if not seen[q] then nxt = q break end end
			if not nxt then break end
			seen[nxt] = true; table.insert(line, nxt); cur = nxt
		end
		return line
	end
	for k, a in adj do if #a == 1 and not seen[k] then table.insert(lines, { pts = trace(k), closed = false }) end end
	for k in adj do if not seen[k] then table.insert(lines, { pts = trace(k), closed = true }) end end
	-- 4) smooth, resample, build strips
	local holder = Instance.new("Model"); holder.Name = "JunctionPavement"
	local made = 0
	local strips = {}
	for _, ln in lines do
		local P = {}
		for _, k in ln.pts do table.insert(P, pos[k]) end
		local len = 0
		for i = 2, #P do len += (P[i] - P[i - 1]).Magnitude end
		if len >= (ln.closed and 20 or 4) then
			for _ = 1, (opts.smooth or 3) do
				local Q = {}
				for i = 1, #P do
					if not ln.closed and (i == 1 or i == #P) then Q[i] = P[i]
					else
						local a = P[(i - 2) % #P + 1]
						local b = P[i % #P + 1]
						Q[i] = (a + P[i] * 2 + b) / 4
					end
				end
				P = Q
			end
			if ln.closed then table.insert(P, P[1]) end
			-- resample every ~1.5 studs
			local S = { P[1] }
			local acc = 0
			for i = 2, #P do
				local seg = (P[i] - P[i - 1]).Magnitude
				acc += seg
				if acc >= 1.5 or i == #P then table.insert(S, P[i]); acc = 0 end
			end
			-- outward normals
			local N = {}
			for i = 1, #S do
				local a, b = S[math.max(1, i - 1)], S[math.min(#S, i + 1)]
				local t = (b - a)
				if t.Magnitude < 1e-3 then t = V(1, 0, 0) end
				t = t.Unit
				local nrm = Vector3.yAxis:Cross(t)
				if isRoadAt(S[i] + nrm * 1.0) and not isRoadAt(S[i] - nrm * 1.0) then nrm = -nrm end
				N[i] = nrm
			end
			local Wd = {}
			for i = 1, #S do Wd[i] = widthAt(S[i] + N[i] * 2.5) end
			for _ = 1, 3 do
				local Q = {}
				for i = 1, #S do
					local sum, cnt = 0, 0
					for k2 = math.max(1, i - 3), math.min(#S, i + 3) do sum += Wd[k2]; cnt += 1 end
					Q[i] = sum / cnt
				end
				Wd = Q
			end
			for i = 1, #S - 1 do
				local a, b = S[i], S[i + 1]
				local da, db = V(a.X - c.X, 0, a.Z - c.Z).Magnitude, V(b.X - c.X, 0, b.Z - c.Z).Magnitude
				if da <= R + 0.6 and db <= R + 0.6 then
					local wA, wB = Wd[i], Wd[i + 1]
					local sw = (wA + wB) / 2
					local A = a + N[i] * (wA / 2)
					local Bq = b + N[i + 1] * (wB / 2)
					local L = (Bq - A).Magnitude
					if L > 0.05 then
						local dir = (Bq - A).Unit
						local function ang(j)
							if j < 1 or j + 1 > #S - 0 then return 0 end
							local u = S[j] - S[j - 1 >= 1 and j - 1 or j]
							local v = S[j + 1] - S[j]
							if u.Magnitude < 1e-3 or v.Magnitude < 1e-3 then return 0 end
							return math.acos(math.clamp(u.Unit:Dot(v.Unit), -1, 1))
						end
						local exA = 0.15 + (sw / 2) * math.tan(math.min(ang(i), 1.2) / 2)
						local exB = 0.15 + (sw / 2) * math.tan(math.min(ang(i + 1), 1.2) / 2)
						local P0, P1 = A - dir * exA, Bq + dir * exB
						local mid = (P0 + P1) / 2
						table.insert(strips, { size = V(sw, 1, (P1 - P0).Magnitude), cf = CFrame.lookAt(V(mid.X, 0.2, mid.Z), V(P1.X, 0.2, P1.Z)) })
					end
				end
			end
		end
	end
	if opts.dry then return true, ("%d lines, %d strips, sw %d, %d old pieces in disc"):format(#lines, #strips, sw, #inDisc) end
	-- 5) remove the old pavement inside the disc
	for _, p in inDisc do
		if p.Parent then
			if p:IsA("Part") and p.Shape == Enum.PartType.Block and p.Size.Z > 1.5 then
				local cf = p.CFrame
				local look = V(cf.LookVector.X, 0, cf.LookVector.Z).Unit
				local o = V(cf.X - c.X, 0, cf.Z - c.Z)
				-- |o + look*u| = R - 0.2  ->  u^2 + 2(o.look)u + |o|^2 - r^2 = 0
				local r = R - 0.2
				local bq, cq = o:Dot(look), o:Dot(o) - r * r
				local disc = bq * bq - cq
				if disc > 0 then
					local u1, u2 = -bq - math.sqrt(disc), -bq + math.sqrt(disc)
					if u2 > -p.Size.Z / 2 and u1 < p.Size.Z / 2 then K.cutIntervals(p, { { u1, u2 } }) end
				end
			else
				local q = p.Position
				if V(q.X - c.X, 0, q.Z - c.Z).Magnitude < R then p:Destroy() end
			end
		end
	end
	-- 5b) asphalt where the smoothed road is wider than the real one (corners, wedges)
	local fills = 0
	for jj = -n, n do
		local run
		for ii = -n, n + 1 do
			local inside = ii <= n and mask[ii][jj] == 1 and raw[ii][jj] == 0 and (ii * ii + jj * jj) * h * h <= R * R
			if inside and not run then run = ii end
			if not inside and run then
				local x0, x1 = ox + (run - 0.5) * h - 0.25, ox + (ii - 1 + 0.5) * h + 0.25
				local p = B.part("JunctionFill", V(x1 - x0, 1, h + 0.25), CFrame.new((x0 + x1) / 2, 0.176 - 0.5, oz + jj * h), B.C.Asphalt, Enum.Material.Asphalt, holder)
				p:SetAttribute("RoadSurface", true); p.CastShadow = false
				fills += 1
				run = nil
			end
		end
	end
	-- 6) new pieces
	local parent = opts.parent or workspace.Roads:FindFirstChild("JunctionFixes")
	if not parent then parent = Instance.new("Folder"); parent.Name = "JunctionFixes"; parent.Parent = workspace.Roads end
	holder.Name = opts.name or ("JunctionPavement_" .. math.floor(c.X) .. "_" .. math.floor(c.Z))
	local old = parent:FindFirstChild(holder.Name)
	if old then old:Destroy() end
	for k, st in strips do
		local p = B.part("Pavement_J" .. k, st.size, st.cf, B.C.Walk, Enum.Material.Concrete, holder)
		p:SetAttribute("PathPavement", true)
		made += 1
	end
	holder.Parent = parent
	return true, ("rebuilt with %d pieces (sw %d), %d asphalt fills"):format(made, sw, fills)
end

-- turn a Y-fork whose branch bends sharply right after leaving into a plain T junction
-- o = { area = "HawthornEstate", module = "Area_West", main = "HawthornWay", branch = "HazelClose", along = 12 }
function K.forkToT(o)
	local src = DT[o.module].Source
	local i = src:find('name = "' .. o.branch .. '"', 1, true)
	local head = src:sub(i, src:find("ctrl = {", i, true))
	local fork = tonumber(head:match("fork = ([%d%.]+)"))
	local circle = head:find("circle = true", 1, true) ~= nil
	local endMouth = head:find("endMouth = true", 1, true) ~= nil
	local bs = K.specFor(o.module, o.branch)
	local ms = K.specFor(o.module, o.main)
	local samples, W, sw = ms.samples, ms.W, ms.sw
	local folder = workspace.Roads[o.area]
	local main = folder[o.main]
	local br = folder:FindFirstChild(o.branch)
	-- which side the branch went
	local Fp, Ft = F.at(samples, fork)
	local side = (bs.ctrl[1] - Fp):Dot(Ft:Cross(Vector3.yAxis)) > 0 and 1 or -1 -- 1 = right of travel
	if br then br:Destroy() end
	local ce = folder:FindFirstChild(o.branch .. "_End")
	if ce then ce:Destroy() end
	-- main: drop the gore fill on that side and give it back a full pavement there
	local dm = fork + (o.along or 12)
	local r0, r1 = fork - 6, fork + (o.restore or 70)
	for _, c in main:GetChildren() do
		if c.Name:match("^GoreFill") then
			local q = V(c.Position.X, 0, c.Position.Z)
			local best, bd, bsm = 1e9, 0, nil
			for _, smp in samples do local dd = (q - smp.pos).Magnitude; if dd < best then best = dd; bd = smp.dist; bsm = smp end end
			local sd = (q - bsm.pos):Dot(bsm.tan:Cross(Vector3.yAxis)) > 0 and 1 or -1
			if sd == side and bd > r0 - 10 and bd < r1 + 10 then c:Destroy() end
		end
	end
	for _, part in main:GetChildren() do
		if part:IsA("BasePart") and part.Name:match("^Pavement") then
			local cf = part.CFrame
			local q = V(cf.X, 0, cf.Z)
			local best, bd, bsm = 1e9, 0, nil
			for _, smp in samples do local dd = (q - smp.pos).Magnitude; if dd < best then best = dd; bd = smp.dist; bsm = smp end end
			local sd = (q - bsm.pos):Dot(bsm.tan:Cross(Vector3.yAxis)) > 0 and 1 or -1
			if sd == side and bd > r0 - 14 and bd < r1 + 14 then
				local look = cf.LookVector * V(1, 0, 1)
				local function cross(d)
					local p, t = F.at(samples, d)
					local den = look:Dot(t)
					if math.abs(den) < 0.05 then return nil end
					return (p - q):Dot(t) / den
				end
				local a, b = cross(r0), cross(r1)
				if a and b then
					if a > b then a, b = b, a end
					if b > -part.Size.Z / 2 and a < part.Size.Z / 2 then K.cutIntervals(part, { { a, b } }) end
				end
			end
		end
	end
	local n = math.ceil((r1 - r0) / 4)
	for k = 0, n - 1 do
		local da, db = r0 + (r1 - r0) * k / n, r0 + (r1 - r0) * (k + 1) / n
		local pa, ta = F.at(samples, da); local pb, tb = F.at(samples, db)
		local A = pa + ta:Cross(Vector3.yAxis) * side * (W / 2 + sw / 2)
		local Bq = pb + tb:Cross(Vector3.yAxis) * side * (W / 2 + sw / 2)
		local mid = (A + Bq) / 2
		local p = B.part("Pavement_Redo" .. k, V(sw, 1, (Bq - A).Magnitude + 0.3), CFrame.lookAt(V(mid.X, 0.2, mid.Z), V(Bq.X, 0.2, Bq.Z)), B.C.Walk, Enum.Material.Concrete, main)
		p:SetAttribute("PathPavement", true)
	end
	-- the branch again, as its own street with a mouth on the main street
	local c0, t0 = F.at(samples, dm)
	local nrm = t0:Cross(Vector3.yAxis) * side
	local m0 = c0 + nrm * (W / 2)
	local ctrl = { m0, m0 + nrm * 8 }
	for _, p in bs.ctrl do table.insert(ctrl, p) end
	local roots = {}
	for _, f in workspace.Roads:GetChildren() do if f:IsA("Folder") and f.Name ~= "DrivingCentre" and f.Name ~= "Highway" then table.insert(roots, f) end end
	local orig = SW.cutMouth
	SW.cutMouth = function(p, a, b, r) return orig(p, a, b, r or roots) end
	local info = SW.buildStreet({ name = o.branch, tag = o.branch, W = bs.W, sw = bs.sw, startMouth = true, endMouth = endMouth, circle = circle, ctrl = ctrl }, folder)
	SW.cutMouth = orig
	for _, d in folder:GetDescendants() do if d:IsA("BasePart") and d.Name:match("^GiveWay_" .. o.branch) then d:Destroy() end end
	say(("%s is now a T off %s at d=%.0f (side %d), length %.0f"):format(o.branch, o.main, dm, side, info.total))
	return info, m0
end

return K
