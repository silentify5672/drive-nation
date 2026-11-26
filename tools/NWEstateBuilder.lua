-- NWEstateBuilder: the new estate in the north-west corner of town (between the highway, Country Road West,
-- the industrial Mill Lane and the town road). Curvy streets, Y junction, turning circles, mixed homes,
-- shops, a church, Mill Green park (playground + duck pond), allotments, bus shelter, phone box, trees,
-- street lights and parked cars. Developer tool used by Claude.
-- Full rebuild, in one go (NW.infos only lives for one run):  NW.roads()  NW.fill()  NW.more()  NW.finish()  NW.maps()

local NW = {}
local DT = game.ServerStorage.DevTools
local V = Vector3.new
local function Pt(x, z) return V(x, 0, z) end

NW.SPECS = {
	-- through the north part, from Country Road West to a close by the highway
	{ name = "KestrelRoad", tag = "Kestrel", W = 24, startMouth = true, circle = true, homes = "estate", label = "Kestrel Road",
		ctrl = { Pt(-846, -545), Pt(-830, -545), Pt(-814, -545), Pt(-775, -560), Pt(-728, -585), Pt(-676, -598), Pt(-624, -600), Pt(-582, -592), Pt(-552, -580) },
		branches = { { name = "KestrelClose", tag = "KestrelClose", fork = 110, circle = true, homes = "village", label = "Kestrel Close",
			ctrl = { Pt(-700, -570), Pt(-672, -540), Pt(-648, -502), Pt(-628, -472), Pt(-612, -458) } } } },
	-- winding lane from Country Road West down to the town road
	{ name = "HeronLane", tag = "Heron", W = 24, startMouth = true, endMouth = true, homes = "town", label = "Heron Lane",
		ctrl = { Pt(-846, -420), Pt(-830, -420), Pt(-814, -420), Pt(-788, -410), Pt(-764, -390), Pt(-748, -358), Pt(-742, -322), Pt(-752, -288), Pt(-770, -262), Pt(-775, -246), Pt(-775, -230), Pt(-775, -214) } },
}
NW.BOUNDS = { x0 = -850, x1 = -500, z0 = -665, z1 = -212 }

local SW, E, B, F
local function load()
	SW = require(DT.StreetWorks:Clone())
	E = require(DT.EstateKit:Clone())
	B, F = SW.B, SW.F
	-- this estate's mouths are on the town's main roads (Roads.Streets), not the South District ones
	local orig = SW.cutMouth
	SW.cutMouth = function(p, a, b, roots) return orig(p, a, b, roots or { workspace.Roads.Streets }) end
end

local function folders()
	local roads = workspace.Roads:FindFirstChild("NorthWestEstate")
	local town = workspace.Town:FindFirstChild("NorthWestEstate")
	if not town then town = Instance.new("Folder"); town.Name = "NorthWestEstate"; town.Parent = workspace.Town end
	for _, n in { "Homes", "Extras" } do
		if not town:FindFirstChild(n) then local f = Instance.new("Folder"); f.Name = n; f.Parent = town end
	end
	return roads, town
end

-- all street infos (main streets + branches) from the last NW.roads() run
NW.infos = {}

function NW.roads()
	load()
	local old = workspace.Roads:FindFirstChild("NorthWestEstate")
	if old then old:Destroy() end
	local roads = Instance.new("Folder"); roads.Name = "NorthWestEstate"; roads.Parent = workspace.Roads
	NW.infos = {}
	for _, spec in NW.SPECS do
		local info = SW.buildStreet(spec, roads)
		info.homes, info.label = spec.homes, spec.label
		table.insert(NW.infos, info)
		for _, br in spec.branches or {} do
			local bi = SW.built[br.name]
			bi.homes, bi.label = br.homes, br.label
			table.insert(NW.infos, bi)
		end
	end
	-- no give-way dashes where a small road forks off another small road (creator: they look odd there);
	-- the ones where the estate meets the big roads stay (AI traffic uses them)
	for _, d in roads:GetDescendants() do
		if d:IsA("BasePart") and d.Name:match("^GiveWay_.*_Fork_") then d:Destroy() end
	end
	return #NW.infos .. " streets built"
end

-- footpath from the church door to the nearest pavement it can reach without crossing a home or anything else
function NW.churchPath(extras, rng)
	load()
	local church = extras:FindFirstChild("StMarysChurch")
	if not church then return "no church" end
	for _, c in extras:GetChildren() do if c.Name == "ChurchPath" or c.Name == "ChurchTree" then c:Destroy() end end
	local door = V(-530, 0, -472)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { church, workspace.Baseplate, workspace.Roads }
	for _, n in { "Nature" } do if workspace.Town:FindFirstChild(n) then table.insert(ignore, workspace.Town[n]) end end
	params.FilterDescendantsInstances = ignore
	local probe = Instance.new("Part"); probe.Anchored = true; probe.CanCollide = false; probe.Transparency = 1
	local homesFolder = extras.Parent:FindFirstChild("Homes")
	local function blockers(t, len)
		-- a corridor 7 wide (path + trees) must be clear of homes, shops, fences, lamps...
		probe.Size = V(7, 8, len - 4)
		probe.CFrame = CFrame.lookAt(V((door.X + t.X) / 2, 4.3, (door.Z + t.Z) / 2), V(t.X, 4.3, t.Z))
		probe.Parent = workspace
		local hits = workspace:GetPartsInPart(probe, params)
		probe.Parent = nil
		return hits
	end
	local cands = {}
	for _, p in workspace.Roads.NorthWestEstate:GetDescendants() do
		if p:IsA("BasePart") and p.Name:match("^Pavement") then
			local t = V(p.Position.X, 0, p.Position.Z)
			local len = (t - door).Magnitude
			if len > 6 and len < 140 then table.insert(cands, { t = t, len = len }) end
		end
	end
	table.sort(cands, function(a, b) return a.len < b.len end)
	local best, bestLen
	for _, c in cands do
		if #blockers(c.t, c.len) == 0 then best, bestLen = c.t, c.len; break end
	end
	-- no clear way: if one home blocks the shortest way, take that home out and make it the church lane
	local note = ""
	if not best and cands[1] and homesFolder then
		local only
		for _, h in blockers(cands[1].t, cands[1].len) do
			local top = h
			while top.Parent and top.Parent ~= homesFolder do top = top.Parent end
			if top.Parent ~= homesFolder or (only and only ~= top) then only = false; break end
			only = top
		end
		if only then
			note = " (removed " .. only.Name .. " to make the church lane)"
			only:Destroy()
			if #blockers(cands[1].t, cands[1].len) == 0 then best, bestLen = cands[1].t, cands[1].len end
		end
	end
	probe:Destroy()
	if not best then return "church path: no clear route" end
	local mid = (door + best) / 2
	E.P("ChurchPath", V(4, 0.3, bestLen), CFrame.lookAt(V(mid.X, 0.15, mid.Z), V(best.X, 0.15, best.Z)), Color3.fromRGB(190, 182, 168), Enum.Material.Pavement, extras)
	local dir = (best - door).Unit
	local n = math.max(1, math.floor(bestLen / 14))
	for _, s in { -1, 1 } do
		local side = Vector3.yAxis:Cross(dir) * s * 5
		for k = 1, n do
			local p = door + dir * (bestLen * k / (n + 1)) + side
			if F.free(CFrame.new(p.X, 6, p.Z), V(5, 10, 5)) then E.niceTree(extras, "ChurchTree", p, 0.8, rng) end
		end
	end
	return ("church path to (%d, %d), %d studs"):format(best.X, best.Z, bestLen) .. note
end

---------------------------------------------------------------- helpers
local function spot(info, d, s, setback)
	local pos, tan = F.at(info.samples, d)
	local normal = Vector3.yAxis:Cross(tan) * s
	local front = pos + normal * (info.W / 2 + info.sw + setback)
	return V(front.X, 0, front.Z), -normal, tan, pos
end

-- build something into a loose model, then keep it only if its box is free in the world
local function tryPlace(parent, build)
	local holder = Instance.new("Model")
	build(holder)
	local cf, size = holder:GetBoundingBox()
	local ok = F.free(cf, size - V(0.6, 0, 0.6))
	if ok then
		for _, c in holder:GetChildren() do c.Parent = parent end
	end
	holder:Destroy()
	return ok
end

local function inSkips(info, d)
	for _, r in info.skips do if d > r[1] and d < r[2] then return true end end
	return false
end

-- homes along both sides of a street, each different from the one before
local function homesAlong(info, kind, homes, rng)
	local made, last = 0, nil
	local ignore = F.ignoreList()
	local setback, garden, wC, dC, spacing = 8, 8, 34, 16, 36
	local from = 30
	for _, s in info.skips do if s[1] <= from then from = math.max(from, s[2]) end end
	local to = info.total - (info.circle and 26 or 30)
	for _, s in { 1, -1 } do
		local d = from
		while d <= to do
			if inSkips(info, d) then d += 4; continue end
			local front, facing = spot(info, d, s, setback)
			local base = CFrame.lookAt(front, front + facing)
			if F.free(base * CFrame.new(0, 7.5, (dC - garden) / 2), V(wC, 13, dC + garden), ignore)
				and F.free(base * CFrame.new(0, 0.15, dC / 2), V(wC, 0.7, dC), ignore) then
				made += 1
				last = E.buildHome(kind, homes, info.name .. "_Home_" .. made, front, facing, rng, last)
				d += spacing + rng:NextNumber(-3, 4)
			else
				d += 4
			end
		end
	end
	return made
end

-- homes round a turning circle, facing its centre
local function circleHomes(info, homes, rng)
	if not info.circle then return 0 end
	local c = info.circle
	local entry = SW.entryDirection(info.samples, info.total, c)
	local rFront = SW.R_OUT + 8
	local ignore = F.ignoreList()
	local made, last, a = 0, nil, math.rad(48)
	while a < math.rad(312) do
		local radial = CFrame.Angles(0, a, 0):VectorToWorldSpace(entry)
		local front = c + radial * rFront
		local facing = -radial
		local base = CFrame.lookAt(front, front + facing)
		if F.free(base * CFrame.new(0, 7.5, 4), V(32, 13, 24), ignore) and F.free(base * CFrame.new(0, 0.15, 8), V(32, 0.7, 16), ignore) then
			made += 1
			last = E.buildHome("village", homes, info.name .. "_CircleHome_" .. made, V(front.X, 0, front.Z), facing, rng, last)
			a += 33 / rFront
		else
			a += math.rad(5)
		end
	end
	return made
end

local function infoNamed(n) for _, i in NW.infos do if i.name == n then return i end end end

---------------------------------------------------------------- shops, church, park, allotments, homes
function NW.fill()
	load()
	if #NW.infos == 0 then error("run NW.roads() first in this session") end
	local _, town = folders()
	local homes, extras = town.Homes, town.Extras
	homes:ClearAllChildren(); extras:ClearAllChildren()
	local rng = Random.new(1717)
	local log = {}
	local kestrel, heron = infoNamed("KestrelRoad"), infoNamed("HeronLane")

	-- corner shop and café facing each other near the start of Kestrel Road, with a phone box and post box
	for _, sh in { { s = 1, d = 62, text = "KESTREL STORES" }, { s = -1, d = 70, text = "THE KETTLE CAFÉ" } } do
		local front, facing, tan = spot(kestrel, sh.d, sh.s, 1.5)
		local ok = tryPlace(extras, function(h) E.K.shop(h, "Shop_" .. sh.text:gsub("[^%w]", ""), front, facing, 24, 16, 14, rng, sh.text, 0) end)
		if ok then
			local side = Vector3.yAxis:Cross(facing) -- along the street
			local p = front + side * 15 + facing * 0.5
			if sh.s == 1 then
				E.phoneBox(extras, CFrame.lookAt(p, p + facing))
				local q = front - side * 15 + facing * 0.5
				E.postBox(extras, CFrame.lookAt(q, q + facing))
			else
				E.bench(extras, CFrame.lookAt(p, p + facing))
			end
		end
		table.insert(log, sh.text .. (ok and " placed" or " NO ROOM"))
	end

	-- bus shelter on Kestrel Road
	do
		local front, facing = spot(kestrel, 165, 1, 2)
		local ok = tryPlace(extras, function(h) E.busShelter(h, CFrame.lookAt(front, front + facing)) end)
		table.insert(log, "bus shelter " .. tostring(ok))
	end

	-- church on Heron Lane (try a few spots on both sides)
	local churchOk = false
	for _, d in { 70, 95, 120, 150 } do
		for _, s in { 1, -1 } do
			if not churchOk then
				local front, facing = spot(heron, d, s, 6)
				churchOk = tryPlace(extras, function(h) E.K.church(h, "StMarysChurch", front, facing, rng, 0) end)
				if churchOk then table.insert(log, "church at d=" .. d .. " side " .. s) end
			end
		end
	end
	if not churchOk then table.insert(log, "church NO ROOM") end

	-- Mill Green: playground and duck pond on the strip by the town road
	local greenOk1 = tryPlace(extras, function(h) E.playground(h, CFrame.new(-650, 0, -239), rng) end)
	local greenOk2 = tryPlace(extras, function(h) E.pond(h, CFrame.new(-585, 0, -239), rng) end)
	table.insert(log, "Mill Green playground " .. tostring(greenOk1) .. ", pond " .. tostring(greenOk2))
	if greenOk2 then
		E.bench(extras, CFrame.lookAt(V(-585, 0, -224), V(-585, 0, -239)))
		E.bench(extras, CFrame.lookAt(V(-560, 0, -239), V(-585, 0, -239)))
	end

	-- allotments in the corner by the highway roundabout
	local allotOk = tryPlace(extras, function(h) E.allotments(h, CFrame.new(-822, 0, -611), 34, 38, rng) end)
	table.insert(log, "allotments " .. tostring(allotOk))

	-- homes
	for _, info in NW.infos do
		local n = homesAlong(info, info.homes or "estate", homes, rng)
		local c = circleHomes(info, homes, rng)
		table.insert(log, info.name .. ": " .. n .. " homes + " .. c .. " round the circle")
	end
	return table.concat(log, "\n")
end

---------------------------------------------------------------- church, football pitch, corner shop, picnic tables (in the space left over)
function NW.more()
	load()
	local _, town = folders()
	local extras = town.Extras
	local rng = Random.new(2468)
	local log = {}
	-- St Mary's church on the open land in the east, facing Kestrel Road's turning circle, with a path to it
	local chOk = tryPlace(extras, function(h) E.K.church(h, "StMarysChurch", V(-530, 0, -470), V(0, 0, -1), rng, 0) end)
	table.insert(log, "church " .. tostring(chOk))
	if chOk then
		E.bench(extras, CFrame.lookAt(V(-512, 0, -482), V(-530, 0, -482)))
	end
	-- kickabout football pitch in the middle gap
	local pOk = tryPlace(extras, function(h) E.pitch(h, CFrame.new(-675, 0, -405), rng) end)
	table.insert(log, "football pitch " .. tostring(pOk))
	if pOk then
		E.bench(extras, CFrame.lookAt(V(-675, 0, -423), V(-675, 0, -405)))
	end
	-- corner shop: first free spot along Kestrel Road, then Heron Lane
	local shopOk = false
	for _, nm in { "KestrelRoad", "HeronLane", "KestrelClose" } do
		local info = infoNamed(nm)
		for d = 34, info.total - 40, 6 do
			for _, s in { 1, -1 } do
				if not shopOk and not inSkips(info, d) then
					local front, facing = spot(info, d, s, 3)
					shopOk = tryPlace(extras, function(h) E.K.shop(h, "Shop_KestrelStores", front, facing, 24, 16, 14, rng, "KESTREL STORES", 0) end)
					if shopOk then
						table.insert(log, "Kestrel Stores on " .. nm .. " at d=" .. d)
						local along = Vector3.yAxis:Cross(facing)
						for k, off in { 15, -15 } do
							local p = front + along * off + facing * 0.5
							local cf = CFrame.lookAt(p, p + facing)
							if F.free(cf * CFrame.new(0, 4, 0), V(3.6, 8, 3.6)) then
								if k == 1 then E.phoneBox(extras, cf) else E.postBox(extras, cf) end
							end
						end
					end
				end
			end
		end
		if shopOk then break end
	end
	if not shopOk then table.insert(log, "corner shop NO ROOM") end
	-- picnic tables by the duck pond and playground
	local np = 0
	for _, p in { V(-612, 0, -230), V(-622, 0, -250), V(-552, 0, -246) } do
		local cf = CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0)
		if F.free(cf * CFrame.new(0, 2, 0), V(7, 4, 7)) then E.picnic(extras, cf); np += 1 end
	end
	table.insert(log, "picnic tables " .. np)
	if chOk then table.insert(log, NW.churchPath(extras, rng)) end
	return table.concat(log, "\n")
end

---------------------------------------------------------------- trees, lights, parked cars, name signs
local function inBounds(p)
	local b = NW.BOUNDS
	return p.X > b.x0 - 20 and p.X < b.x1 + 20 and p.Z > b.z0 - 20 and p.Z < b.z1 + 20
end

function NW.finish()
	load()
	if #NW.infos == 0 then error("run NW.roads() first in this session") end
	local _, town = folders()
	local extras = town.Extras
	local rng = Random.new(99)
	local log = {}
	-- 1) old trees now standing on the new roads, homes or extras
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { town }
	local removed = 0
	for _, t in workspace.Town:GetDescendants() do
		if t:IsA("Model") and t:FindFirstChild("Trunk") and not t:IsDescendantOf(town) and t.Parent and inBounds(t:GetPivot().Position) then
			local bad = SW.treeIsBad(t)
			if not bad then
				local cf, size = t:GetBoundingBox()
				bad = #workspace:GetPartBoundsInBox(cf, size * 0.8, params) > 0
			end
			if bad then t:Destroy(); removed += 1 end
		end
	end
	table.insert(log, "old trees removed: " .. removed)
	-- 2) street lights on the pavement, alternating sides
	local lights = workspace.Town:FindFirstChild("StreetLights")
	for _, l in lights:GetChildren() do if l.Name:match("^NWLight_") then l:Destroy() end end
	local nl = 0
	for _, info in NW.infos do
		local s = 1
		for d = 20, info.total - (info.circle and 30 or 15), 48 do
			if not inSkips(info, d) then
				local pos, tan = F.at(info.samples, d)
				local normal = Vector3.yAxis:Cross(tan) * s
				local p = pos + normal * (info.W / 2 + info.sw - 0.8)
				nl += 1
				B.streetLight(lights, "NWLight_" .. nl, p, -normal)
				s = -s
			end
		end
	end
	table.insert(log, "street lights: " .. nl)
	-- 3) new trees on the verges between homes
	local nt = 0
	for _, info in NW.infos do
		for d = 40, info.total - 40, 26 do
			if not inSkips(info, d) and rng:NextNumber() < 0.55 then
				local s = rng:NextNumber() < 0.5 and 1 or -1
				local front = spot(info, d, s, 3.5)
				local sc = rng:NextNumber(0.8, 1.15)
				if F.free(CFrame.new(front.X, 8, front.Z), V(7 * sc, 14, 7 * sc)) then
					nt += 1
					E.niceTree(extras, "Tree_" .. nt, front, sc, rng)
				end
			end
		end
	end
	-- a few big trees round Mill Green
	for _, p in { V(-675, 0, -232), V(-612, 0, -248), V(-545, 0, -232), V(-560, 0, -255) } do
		if F.free(CFrame.new(p.X, 8, p.Z), V(8, 14, 8)) then nt += 1; E.niceTree(extras, "Tree_" .. nt, p, 1.2, rng) end
	end
	table.insert(log, "new trees: " .. nt)
	-- 4) parked cars (into Town.ParkedVehicles so the AI traffic steers round them)
	local pv = workspace.Town.ParkedVehicles
	for _, c in pv:GetChildren() do if c.Name:match("^NWParked_") then c:Destroy() end end
	local nc = 0
	for _, info in NW.infos do nc = SW.parkFor(info, 0.3, rng, pv, "NWParked_", nc) end
	table.insert(log, "parked cars: " .. nc)
	-- 5) street name signs at each mouth / fork
	for _, info in NW.infos do
		local ends = { 14 }
		if info.spec and info.spec.endMouth then table.insert(ends, info.total - 14) end
		for _, d in ends do
			local pos, tan = F.at(info.samples, d)
			local normal = Vector3.yAxis:Cross(tan)
			for _, s in { -1, 1 } do
				local p = pos + normal * s * (info.W / 2 + info.sw + 2)
				local cf = CFrame.lookAt(p, p + tan)
				if F.free(cf * CFrame.new(0, 2, 0), V(7.6, 3.6, 0.6)) then E.nameSign(extras, cf, info.label or info.name); break end
			end
		end
	end
	return table.concat(log, "\n")
end

---------------------------------------------------------------- AI road map + minimap
function NW.maps()
	local RG = require(DT.RoadGraphBuilder:Clone())
	RG.build()
	RG.save()
	local mm = game.ReplicatedStorage:FindFirstChild("MiniMapRoads")
	local added = 0
	if mm then
		for _, c in mm:GetChildren() do if c:GetAttribute("NWEstate") then c:Destroy() end end
		local sample = mm:FindFirstChildWhichIsA("BasePart")
		for _, p in workspace.Roads.NorthWestEstate:GetDescendants() do
			if p:IsA("BasePart") and (p:GetAttribute("RoadSurface") or p.Name:match("^Surface") or p.Name:match("^GoreFill")) then
				local c = p:Clone()
				c:ClearAllChildren()
				for k in c:GetAttributes() do c:SetAttribute(k, nil) end
				c:SetAttribute("NWEstate", true)
				c.Name = "Part"
				c.Material = Enum.Material.SmoothPlastic
				if sample then c.Color = sample.Color end
				c.Anchored = true; c.CanCollide = false; c.CanQuery = false; c.CanTouch = false
				c.Parent = mm
				added += 1
			end
		end
	end
	return "road map rebuilt; minimap pieces added: " .. added
end

return NW
