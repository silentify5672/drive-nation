-- StreetWorks: builds the South District side streets (curvy streets, Y junctions, turning circles)
-- with clean joins. Developer tool used by Claude; nothing in the running game uses it.
local SW = {}
local DT = game.ServerStorage.DevTools
local B = require(DT.TownBuilder:Clone())
local F = require(DT.StreetFill:Clone())
local K = require(DT.BuildingKit:Clone())
SW.B, SW.F, SW.K = B, F, K
local V = Vector3.new
SW.R_IN, SW.R_OUT = 22, 27
SW.built = {}

local function SDR() return workspace.Roads.SouthDistrict end

---------------------------------------------------------------- cutting / clipping straight pieces
-- remove the interval [lo, hi] (measured along the part's LookVector, 0 = part centre)
local function splitPart(part, lo, hi)
	local L = part.Size.Z
	local pieces = {}
	if lo > -L / 2 then table.insert(pieces, { -L / 2, math.min(lo, L / 2) }) end
	if hi < L / 2 then table.insert(pieces, { math.max(hi, -L / 2), L / 2 }) end
	for k, pc in pieces do
		local len = pc[2] - pc[1]
		if len > 0.25 then
			local c = part:Clone()
			c.Size = V(part.Size.X, part.Size.Y, len)
			c.CFrame = part.CFrame * CFrame.new(0, 0, -(pc[1] + pc[2]) / 2)
			c.Name = part.Name .. (k == 1 and "a" or "b")
			c.Parent = part.Parent
		end
	end
	part:Destroy()
end
SW.splitPart = splitPart

-- open a side-street mouth in the main roads: cut pavement + kerb (halfPave) and edge/parking lines (halfLine)
-- p = point on the main road's edge where the side street's centre line starts
function SW.cutMouth(p, halfPave, halfLine, roots)
	roots = roots or { SDR().Roads }
	local n = 0
	for _, root in roots do
		for _, part in root:GetDescendants() do
			if part:IsA("BasePart") and part.Parent then
				local nm = part.Name
				local isPave = nm:match("^Pavement") or nm:match("^Kerb")
				local isLine = nm:match("^EdgeLine") or nm:match("^ParkingLine")
				if isPave or isLine then
					local h = isPave and halfPave or halfLine
					local cf = part.CFrame
					local v = V(p.X - cf.X, 0, p.Z - cf.Z)
					local along, lat = v:Dot(cf.LookVector), v:Dot(cf.RightVector)
					local L = part.Size.Z
					if math.abs(lat) < 11 and along + h > -L / 2 and along - h < L / 2 then
						splitPart(part, along - h, along + h); n += 1
					end
				end
			end
		end
	end
	return n
end

-- trim pavements / kerbs / lines of a street so nothing pokes inside a turning circle of radius R
function SW.clipCircle(model, c, R)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Parent then
			local nm = part.Name
			if nm:match("^Pavement") or nm:match("^Kerb") or nm:match("^Edge") or nm:match("^Dash") or nm:match("^Centre") then
				local cf = part.CFrame
				local v = V(c.X - cf.X, 0, c.Z - cf.Z)
				local along, lat = v:Dot(cf.LookVector), v:Dot(cf.RightVector)
				local lmin = math.max(0, math.abs(lat) - part.Size.X / 2)
				if lmin < R then
					local hw = math.sqrt(R * R - lmin * lmin)
					local L = part.Size.Z
					if along + hw > -L / 2 and along - hw < L / 2 then splitPart(part, along - hw, along + hw) end
				end
			end
		end
	end
end

---------------------------------------------------------------- turning circle with a pavement ring whose opening faces the street
function SW.circle(parent, name, c, entryDir, W)
	local m = B.model(name, parent)
	local Rin, Rout = SW.R_IN, SW.R_OUT
	local up = CFrame.Angles(0, 0, math.rad(90))
	local s = B.part("Surface", V(B.T, Rin * 2, Rin * 2), CFrame.new(c.X, 0.182 - B.T / 2, c.Z) * up, B.C.Asphalt, Enum.Material.Asphalt, m, { shape = Enum.PartType.Cylinder })
	s:SetAttribute("RoadSurface", true)
	s.CastShadow = false
	m.PrimaryPart = s
	entryDir = V(entryDir.X, 0, entryDir.Z).Unit
	local th0 = math.asin(math.min(1, (W / 2 + 0.5) / Rin))
	local span = 2 * math.pi - 2 * th0
	local n = math.ceil(span / math.rad(6))
	local dA = span / n
	local rRing = Rin - 0.3 -- ring tucks 0.3 studs over the road disc so there is no hairline gap
	local rMid = (rRing + Rout) / 2
	for k = 0, n - 1 do
		local a = th0 + (k + 0.5) * dA
		local radial = CFrame.Angles(0, a, 0):VectorToWorldSpace(entryDir)
		local tangent = CFrame.Angles(0, a + math.pi / 2, 0):VectorToWorldSpace(entryDir)
		local mid = c + radial * rMid
		local len = 2 * Rout * math.tan(dA / 2) + 0.05
		B.part("Pavement_" .. (k + 1), V(Rout - rRing, 1, len), CFrame.lookAt(V(mid.X, 0.2, mid.Z), V(mid.X + tangent.X, 0.2, mid.Z + tangent.Z)), B.C.Walk, Enum.Material.Concrete, m)
	end
	return m
end

---------------------------------------------------------------- road layering
-- Overlapping road pieces at exactly the same height flicker (thin lines / slivers). Give each layer its own height:
-- main roads 0.20, side-street pieces 0.19, branch pieces 0.186, fills and circles 0.182.
-- (one height per street: alternating heights inside one street shows dark seams; bigger steps show as hairlines)
-- Ground-level road surfaces also don't cast shadows, so their edges never draw dotted lines.
function SW.layer(model, topOdd, topEven, pattern)
	pattern = pattern or "^Seg_(%d+)$"
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			local i = tonumber(p.Name:match(pattern))
			if i then
				local top = (i % 2 == 1) and topOdd or topEven
				local pos = p.Position
				p.CFrame = p.CFrame + Vector3.new(0, (top - p.Size.Y / 2) - pos.Y, 0)
				p.CastShadow = false
			end
		end
	end
end

---------------------------------------------------------------- geometry helpers
local function sepInfo(mainS, pt)
	local best, bestD = 1e9, 0
	for i = 1, #mainS - 1 do
		local a, b = mainS[i].pos, mainS[i + 1].pos
		local ab = b - a
		local L2 = ab:Dot(ab)
		local t = L2 > 0 and math.clamp((pt - a):Dot(ab) / L2, 0, 1) or 0
		local d = (pt - (a + ab * t)).Magnitude
		if d < best then best = d; bestD = mainS[i].dist + t * (mainS[i + 1].dist - mainS[i].dist) end
	end
	return best, bestD
end
SW.sepInfo = sepInfo

-- flat triangle (two wedges) between three points in the XZ plane; top at yTop
function SW.triangle(parent, name, a, b, c, yTop, thick, color, material)
	local y = yTop - thick / 2
	a, b, c = V(a.X, y, a.Z), V(b.X, y, b.Z), V(c.X, y, c.Z)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then c, a = a, c
	elseif acd > bcd and acd > abd then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab)
	if right.Magnitude < 1e-4 then return end
	right = right.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	if height < 0.05 then return end
	local parts = {}
	for k, spec in { { a + b, right, ab }, { a + c, -right, ac } } do
		local w = Instance.new("WedgePart")
		w.Name = name .. "_" .. k
		w.Anchored = true
		w.Color = color; w.Material = material
		w.Size = V(thick, height, math.abs(spec[3]:Dot(back)))
		w.CFrame = CFrame.fromMatrix(spec[1] / 2, spec[2], up, k == 1 and back or -back)
		w.Parent = parent
		table.insert(parts, w)
	end
	return parts
end

-- direction from a circle centre towards where the street crosses the middle of the pavement ring
local function entryDirection(samples, total, c)
	local rMid = (SW.R_IN + SW.R_OUT) / 2
	local d = total
	while d > 0 do
		local p = F.at(samples, d)
		if V(p.X - c.X, 0, p.Z - c.Z).Magnitude >= rMid then return V(p.X - c.X, 0, p.Z - c.Z).Unit end
		d -= 0.5
	end
	return V(0, 0, 1)
end
SW.entryDirection = entryDirection

local function giveWay(parent, tag, centre, dAway, dist, W)
	B.entryLine(parent, tag, centre, dAway, dist, "giveway", W / 4, W / 2)
end

---------------------------------------------------------------- one street (with optional Y-branches)
-- spec: name, tag, ctrl, W, sw, startMouth (bool), endMouth (bool), circle (bool), branches = { {name, tag, fork, ctrl (after the fork), endMouth, circle} }
function SW.buildStreet(spec, parent)
	local W, sw = spec.W or 24, spec.sw or 5
	local NOSE = W + sw + 0.5
	local mainS, mainTotal = B.pathSamples(spec.ctrl, 8)
	local mainGaps, brs = {}, {}
	for _, br in spec.branches or {} do
		local Fp, Ft = F.at(mainS, br.fork)
		local ctrl = { Fp, Fp + Ft * 10, Fp + Ft * 20 }
		for _, p in br.ctrl do table.insert(ctrl, p) end
		local bS, bTotal = B.pathSamples(ctrl, 8)
		local left = Vector3.yAxis:Cross(Ft)
		local probe = F.at(bS, math.min(40, bTotal))
		local side = (probe - Fp):Dot(left) > 0 and "L" or "R"
		local nose, noseMain, start4, gw
		for _, s in bS do
			local sep, md = sepInfo(mainS, s.pos)
			if not start4 and sep >= 4 then start4 = md end
			if not gw and sep >= W then gw = s.dist end
			if sep >= NOSE then nose = s.dist; noseMain = md; break end
		end
		assert(nose, br.name .. ": branch never separates from main road")
		-- exact pavement gaps: a pavement is left out only where the OTHER road actually covers it
		local Y = Vector3.yAxis
		local mainSign = side == "L" and -1 or 1 -- main's pavement on the branch side (in right-vector terms)
		local innerSign = -mainSign -- branch's pavement facing the main road
		local bandLats = { W / 2 + 0.3, W / 2 + sw / 2, W / 2 + sw - 0.3 }
		local mFrom, mTo, bTo
		for d = math.max(0, br.fork - 10), math.min(mainTotal, br.fork + 220), 0.5 do
			local pos, tan = F.at(mainS, d)
			local r = tan:Cross(Y) * mainSign
			for _, lat in bandLats do
				if sepInfo(bS, pos + r * lat) < W / 2 then mFrom = mFrom or d; mTo = d; break end
			end
		end
		for d = 0, math.min(bTotal, 220), 0.5 do
			local pos, tan = F.at(bS, d)
			local r = tan:Cross(Y) * innerSign
			for _, lat in bandLats do
				if sepInfo(mainS, pos + r * lat) < W / 2 then bTo = d; break end
			end
		end
		mFrom, mTo, bTo = mFrom or br.fork, mTo or noseMain, bTo or nose
		noseMain, nose = mTo + 0.5, bTo + 0.5
		-- start the gap just after the fork so the main pavement slightly overlaps the branch's outer pavement (no notch)
		table.insert(mainGaps, { from = math.min(mFrom, br.fork) + 0.8, to = noseMain, side = side })
		table.insert(brs, { spec = br, ctrl = ctrl, samples = bS, total = bTotal, side = side, nose = nose, noseMain = noseMain, start4 = start4 or br.fork, gw = gw or nose })
	end
	local m = B.path(parent, spec.name, spec.ctrl, {
		width = W, sidewalk = sw, centre = "none", edges = false, step = 8, walkGaps = mainGaps,
		pavFrom = spec.startMouth and 0.01 or nil, pavTo = spec.endMouth and (mainTotal - 0.01) or nil,
	})
	SW.layer(m, 0.19, 0.19)
	local info = { name = spec.name, model = m, samples = mainS, total = mainTotal, W = W, sw = sw, skips = {}, spec = spec }
	SW.built[spec.name] = info
	-- mouths onto main roads
	if spec.startMouth then
		local p, d = spec.ctrl[1], mainS[1].tan
		SW.cutMouth(p, W / 2 + sw, W / 2 + sw)
		giveWay(m, spec.tag .. "_Start", p, d, 1.5, W)
	end
	if spec.endMouth then
		local p, d = spec.ctrl[#spec.ctrl], -mainS[#mainS].tan
		SW.cutMouth(p, W / 2 + sw, W / 2 + sw)
		giveWay(m, spec.tag .. "_End", p, d, 1.5, W)
	end
	if spec.circle then
		local c = spec.ctrl[#spec.ctrl]
		SW.circle(parent, spec.name .. "_End", c, entryDirection(mainS, mainTotal, c), W)
		SW.clipCircle(m, c, SW.R_IN)
		info.circle = c
	end
	-- branches (Y junctions)
	for bi, b in brs do
		local br = b.spec
		local inner = b.side == "L" and "R" or "L"
		local bm = B.path(parent, br.name, b.ctrl, {
			width = W, sidewalk = sw, centre = "none", edges = false, step = 8,
			walkGaps = { { from = -1, to = b.nose, side = inner } }, pavFrom = 0.01,
			pavTo = br.endMouth and (b.total - 0.01) or nil,
		})
		SW.layer(bm, 0.186, 0.186)
		-- asphalt fill in the narrow wedge between the two roads before the kerbed nose
		local sgn = b.side == "L" and -1 or 1
		for i = 1, #mainS - 1 do
			local d0, d1 = mainS[i].dist, mainS[i + 1].dist
			if d1 > b.start4 and d0 < b.noseMain + 1 then
				local a, c2 = mainS[i].pos, mainS[i + 1].pos
				local mid = (a + c2) / 2
				local cfTop = CFrame.lookAt(B.atY(mid, B.TOP), B.atY(c2, B.TOP))
				local g = B.part("GoreFill_" .. i, V(5, B.T, (c2 - a).Magnitude + 0.6), cfTop * CFrame.new(sgn * (W / 2 + 2.5), -B.T / 2 - 0.018, 0), B.C.Asphalt, Enum.Material.Asphalt, m)
				g:SetAttribute("RoadSurface", true)
			end
		end
		-- give-way lines on the branch where it leaves the main road
		local gp, gt = F.at(b.samples, b.gw)
		giveWay(bm, br.tag .. "_Fork", gp, gt, 0, W)
		local binfo = { name = br.name, model = bm, samples = b.samples, total = b.total, W = W, sw = sw, skips = { { 0, b.nose + 20 } }, spec = br, isBranch = true }
		table.insert(info.skips, { br.fork - 30, b.noseMain + 20 })
		if br.endMouth then
			local p, d = b.ctrl[#b.ctrl], -b.samples[#b.samples].tan
			SW.cutMouth(p, W / 2 + sw, W / 2 + sw)
			giveWay(bm, br.tag .. "_End", p, d, 1.5, W)
		end
		if br.circle then
			local c = b.ctrl[#b.ctrl]
			SW.circle(parent, br.name .. "_End", c, entryDirection(b.samples, b.total, c), W)
			SW.clipCircle(bm, c, SW.R_IN)
			binfo.circle = c
		end
		SW.built[br.name] = binfo
	end
	return info
end

---------------------------------------------------------------- remove anything standing on the given road models
function SW.clearOn(models)
	local T, SDT = workspace.Town, workspace.Town.SouthDistrict
	local inc = {}
	for _, f in { SDT.Homes, SDT.Buildings, SDT.Extras, SDT.Greens, SDT.MarketSquare, SDT.Industry, T.ParkedVehicles, T.StreetLights, T.Houses, T.Nature, T.Shops, T.OtherBuildings } do
		if f then table.insert(inc, f) end
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = inc
	local victims, names = {}, {}
	for _, m in models do
		for _, part in m:GetDescendants() do
			if part:IsA("BasePart") and part.CanQuery then
				for _, hit in workspace:GetPartsInPart(part, params) do
					local top = hit
					while top.Parent and not top.Parent:IsA("Folder") do top = top.Parent end
					if not victims[top] then victims[top] = true; table.insert(names, top:GetFullName()) end
				end
			end
		end
	end
	for v in victims do v:Destroy() end
	return names
end

---------------------------------------------------------------- houses
SW.kinds = {
	terrace = { w = 18, d = 14, cw = 18, setback = 2.5, garden = 0, spacing = 19.5, label = "Terrace",
		build = function(p, n, f, fac, rng) return K.terrace(p, n, f, fac, 18, 14, rng) end },
	house = { w = 20, d = 16, cw = 40, setback = 8, garden = 8, spacing = 34, label = "House",
		build = function(p, n, f, fac, rng) return K.house(p, n, f, fac, 20, 16, rng) end },
	bungalow = { w = 22, d = 15, cw = 24, setback = 8, garden = 8, spacing = 30, label = "Bungalow",
		build = function(p, n, f, fac, rng) return K.bungalow(p, n, f, fac, 22, 15, rng) end },
	mixed = { w = 22, d = 16, cw = 40, setback = 8, garden = 8, spacing = 33, label = "Home",
		build = function(p, n, f, fac, rng)
			if rng:NextNumber() < 0.6 then return K.house(p, n, f, fac, 20, 16, rng) end
			return K.bungalow(p, n, f, fac, 22, 15, rng)
		end },
}

function SW.housesFor(info, kind, rng, parent)
	local k = SW.kinds[kind]
	local from = 30
	for _, s in info.skips do if s[1] <= from then from = math.max(from, s[2]) end end
	local to = info.total - (info.circle and 24 or 30)
	return F.housesAlong(parent, info.samples, info.total, {
		W = info.W, sw = info.sw, setback = k.setback, garden = k.garden, spacing = k.spacing,
		w = k.cw, d = k.d, build = k.build, prefix = info.name .. "_" .. k.label .. "_", from = from, to = to,
	}, rng)
end

-- homes around a turning circle, facing its centre
function SW.circleHouses(info, kind, rng, parent)
	if not info.circle then return 0 end
	local k = SW.kinds[kind]
	local c = info.circle
	local entry = entryDirection(info.samples, info.total, c)
	local rFront = SW.R_OUT + k.setback
	local ignore = F.ignoreList()
	local made = 0
	local a = math.rad(48)
	while a < math.rad(312) do
		local radial = CFrame.Angles(0, a, 0):VectorToWorldSpace(entry)
		local front = c + radial * rFront
		local facing = -radial
		local base = CFrame.lookAt(front, front + facing)
		local objectsBox = base * CFrame.new(0, 7.5, (k.d - k.garden) / 2)
		local groundBox = base * CFrame.new(0, 0.15, k.d / 2)
		if F.free(objectsBox, V(k.cw, 13, k.d + k.garden), ignore) and F.free(groundBox, V(k.cw, 0.7, k.d), ignore) then
			made += 1
			k.build(parent, info.name .. "_Circle" .. k.label .. "_" .. made, V(front.X, 0, front.Z), facing, rng)
			a += (k.w + 4) / rFront
		else
			a += math.rad(5)
		end
	end
	return made
end

---------------------------------------------------------------- parked cars (both kerbs, sparse, every spot checked)
SW.carColours = {
	Color3.fromRGB(200, 40, 40), Color3.fromRGB(30, 80, 170), Color3.fromRGB(235, 235, 235), Color3.fromRGB(25, 25, 28),
	Color3.fromRGB(150, 150, 155), Color3.fromRGB(40, 110, 60), Color3.fromRGB(220, 170, 40), Color3.fromRGB(110, 60, 140),
	Color3.fromRGB(80, 160, 200), Color3.fromRGB(170, 90, 40),
}
function SW.parkFor(info, fill, rng, parent, prefix, counter)
	local n = counter or 0
	local ignore = F.ignoreList()
	local endGap = info.circle and 34 or 26
	for _, s in { 1, -1 } do
		for d = 26, info.total - endGap, 15 do
			local skip = false
			for _, r in info.skips do if d > r[1] and d < r[2] then skip = true end end
			if not skip and rng:NextNumber() < fill then
				local pos, tan = F.at(info.samples, d)
				local normal = Vector3.yAxis:Cross(tan) * s
				local p = pos + normal * (info.W / 2 - 3.7)
				local cf = CFrame.lookAt(p, p + tan * s)
				if F.free(cf * CFrame.new(0, 3, 0), V(6.6, 3.5, 13.5), ignore) then
					n += 1
					B.parkedCar(parent, (prefix or "CurveParked_") .. n, cf, SW.carColours[rng:NextInteger(1, #SW.carColours)])
				end
			end
		end
	end
	return n
end

---------------------------------------------------------------- trees: precise check
-- removes a tree when its trunk is within 3 studs of a road or pavement, when the trunk or most of the
-- leaves are inside a building, or when its leaves hang over a road surface
function SW.treeIsBad(t)
	local T, SDT = workspace.Town, workspace.Town.SouthDistrict
	local blds = {}
	for _, f in { T.Houses, T.Shops, T.OtherBuildings, SDT.Homes, SDT.Buildings, SDT.Industry } do if f then table.insert(blds, f) end end
	local pB = OverlapParams.new(); pB.FilterType = Enum.RaycastFilterType.Include; pB.FilterDescendantsInstances = blds
	local pRoad = OverlapParams.new(); pRoad.FilterType = Enum.RaycastFilterType.Include; pRoad.FilterDescendantsInstances = { workspace.Roads }
	local probe = Instance.new("Part"); probe.Anchored = true; probe.CanCollide = false; probe.Transparency = 1; probe.Parent = workspace
	local trunk, leaves = t.Trunk, t:FindFirstChild("Leaves")
	local function hit(size, cf, params)
		probe.Size = size; probe.CFrame = cf
		for _, h in workspace:GetPartsInPart(probe, params) do if not h:IsDescendantOf(t) then return h end end
		return nil
	end
	local bad = false
	local tp = trunk.Position
	-- 1) trunk near any road / pavement
	if hit(V(trunk.Size.X + 6, trunk.Size.Y + 2, trunk.Size.Z + 6), CFrame.new(tp), pRoad) then bad = true end
	-- 2) trunk inside a building
	if not bad and hit(trunk.Size, trunk.CFrame, pB) then bad = true end
	-- 3) leaves inside a building (core of the canopy)
	if not bad and leaves and hit(leaves.Size * 0.6, leaves.CFrame, pB) then bad = true end
	-- 4) leaves over a road surface
	if not bad and leaves then
		local r = math.max(leaves.Size.X, leaves.Size.Z) * 0.45
		probe.Size = V(r * 2, 3, r * 2)
		probe.CFrame = CFrame.new(leaves.Position.X, 0, leaves.Position.Z)
		for _, h in workspace:GetPartsInPart(probe, pRoad) do
			if h:GetAttribute("RoadSurface") or h.Name:match("^Seg") or h.Name:match("^Surface") or h.Name:match("^Segment") or h.Name:match("^Ring") or h.Name:match("Deck") then bad = true break end
		end
	end
	probe:Destroy()
	return bad
end

function SW.clearTrees(list)
	local SDT = workspace.Town.SouthDistrict
	local removed = {}
	local trees = list or {}
	if not list then
		for _, d in workspace.Town:GetDescendants() do
			if d:IsA("Model") and d:FindFirstChild("Trunk") and not d:IsDescendantOf(SDT.MarketSquare) then table.insert(trees, d) end
		end
	end
	for _, t in trees do
		if SW.treeIsBad(t) then table.insert(removed, t:GetFullName()); t:Destroy() end
	end
	return removed
end

function SW._oldClearTrees()
	local T, SDT = workspace.Town, workspace.Town.SouthDistrict
	local solid = { workspace.Roads }
	for _, f in { T.Houses, T.Shops, T.OtherBuildings, SDT.Homes, SDT.Buildings, SDT.Industry } do if f then table.insert(solid, f) end end
	local pSolid = OverlapParams.new(); pSolid.FilterType = Enum.RaycastFilterType.Include; pSolid.FilterDescendantsInstances = solid
	local pRoad = OverlapParams.new(); pRoad.FilterType = Enum.RaycastFilterType.Include; pRoad.FilterDescendantsInstances = { workspace.Roads }
	local probe = Instance.new("Part"); probe.Anchored = true; probe.CanCollide = false; probe.Transparency = 1; probe.Parent = workspace
	local removed = {}
	local trees = {}
	for _, d in workspace.Town:GetDescendants() do
		if d:IsA("Model") and d:FindFirstChild("Trunk") and not d:IsDescendantOf(SDT.MarketSquare) then table.insert(trees, d) end
	end
	for _, t in trees do
		local trunk, leaves = t.Trunk, t:FindFirstChild("Leaves")
		local bad = false
		probe.Size = V(trunk.Size.X + 6, trunk.Size.Y + 2, trunk.Size.Z + 6)
		probe.CFrame = CFrame.new(trunk.Position.X, trunk.Position.Y, trunk.Position.Z)
		local hits = workspace:GetPartsInPart(probe, pSolid)
		for _, h in hits do if not h:IsDescendantOf(t) then bad = true break end end
		if not bad and leaves then
			local r = math.max(leaves.Size.X, leaves.Size.Z) * 0.45
			probe.Size = V(r * 2, 3, r * 2)
			probe.CFrame = CFrame.new(leaves.Position.X, 0, leaves.Position.Z)
			for _, h in workspace:GetPartsInPart(probe, pRoad) do
				if h:GetAttribute("RoadSurface") or h.Name:match("^Seg") or h.Name:match("^Surface") or h.Name:match("^Segment") or h.Name:match("^Ring") or h.Name:match("Deck") then bad = true break end
			end
		end
		if bad then table.insert(removed, t:GetFullName()); t:Destroy() end
	end
	probe:Destroy()
	return removed
end

return SW
