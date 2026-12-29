-- NewTowns (28 Nov, creator approved the layout plan): 4 new town areas in the main-town style.
--   A Raceway Row (by the raceway / dealership, hilly), B Linkside (between the highway and the Forest Link),
--   C West End (west of town, hilly, bigger), D Plaza Parade (by the spawn plaza).
-- Every street is a T off an existing road or an earlier new street (startMouth), ending in a turning circle or
-- another T (endMouth). Uses StreetWorks / TownBuilder / StreetFill / EstateKit like the other estates.
-- Run in order (one session): NT.roads()  NT.hills()  NT.fill()  NT.finish()  NT.maps()
local NT = {}
local DT = game.ServerStorage.DevTools
local V = Vector3.new
local function P2(x, z) return V(x, 0, z) end

-- parent = nil: an existing road (edge point given); parent = name: an earlier new street (edge found on it)
-- near = point near the parent where the street leaves it; pts = the rest of the centre line
NT.SPECS = {
	-- A Raceway Row
	{ id = "A1", name = "RacewayRow", label = "Raceway Row", area = "A", W = 24, homes = "town",
		edge = P2(720, -2462), out = P2(0, 1),
		pts = { P2(718, -2430), P2(700, -2380), P2(660, -2320), P2(612, -2250), P2(590, -2165), P2(612, -2080), P2(680, -2015), P2(742, -1965),
			P2(735, -1890), P2(702, -1830), P2(738, -1765), P2(815, -1718), P2(866, -1680), P2(880, -1610), P2(878, -1540), P2(876, -1492) },
		endEdge = P2(875.5, -1476.5) },
	{ id = "A2", name = "PaddockLane", label = "Paddock Lane", area = "A", W = 22, homes = "estate",
		edge = P2(560, -2462), out = P2(0, 1),
		pts = { P2(557, -2420), P2(542, -2350), P2(533, -2285), P2(545, -2225) }, endOn = "A1", endNear = P2(588, -2195) },
	{ id = "A3", name = "GrandstandClose", label = "Grandstand Close", area = "A", W = 22, homes = "village",
		parent = "A1", near = P2(695, -2005), pts = { P2(770, -2028), P2(830, -2042) }, circle = P2(872, -2068) },
	{ id = "A4", name = "ChequerClose", label = "Chequer Close", area = "A", W = 22, homes = "village",
		parent = "A1", near = P2(738, -1768), pts = { P2(662, -1752), P2(595, -1728) }, circle = P2(550, -1705) },
	{ id = "A5", name = "PitCrescent", label = "Pit Crescent", area = "A", W = 22, homes = "estate",
		parent = "A1", near = P2(686, -2350), pts = { P2(760, -2345), P2(828, -2318), P2(866, -2282) }, circle = P2(880, -2240) },
	-- B Linkside
	{ id = "B1", name = "LinksideAvenue", label = "Linkside Avenue", area = "B", W = 24, homes = "estate",
		edge = P2(-520, -1392), out = P2(0, 1),
		pts = { P2(-524, -1360), P2(-545, -1318), P2(-600, -1255), P2(-690, -1175), P2(-790, -1102), P2(-910, -1052), P2(-1040, -1013), P2(-1150, -980) },
		circle = P2(-1208, -958) },
	{ id = "B2", name = "HedgerowLane", label = "Hedgerow Lane", area = "B", W = 22, homes = "town",
		edge = P2(-260, -1392), out = P2(0, 1),
		pts = { P2(-266, -1360), P2(-300, -1326), P2(-380, -1306), P2(-460, -1300) }, endOn = "B1", endNear = P2(-528, -1305) },
	{ id = "B3", name = "WillowClose", label = "Willow Close", area = "B", W = 22, homes = "village",
		parent = "B1", near = P2(-705, -1165), pts = { P2(-742, -1228), P2(-785, -1272) }, circle = P2(-815, -1298) },
	{ id = "B4", name = "LarchClose", label = "Larch Close", area = "B", W = 22, homes = "village",
		parent = "B1", near = P2(-612, -1243), pts = { P2(-566, -1192), P2(-532, -1158) }, circle = P2(-505, -1132) },
	-- C West End
	{ id = "C1", name = "WestEndWay", label = "West End Way", area = "C", W = 24, homes = "town",
		edge = P2(-754, -63), out = P2(-0.964, -0.266),
		pts = { P2(-790, -56), P2(-850, -44), P2(-975, 15), P2(-1100, 115), P2(-1250, 175), P2(-1400, 150), P2(-1525, 60), P2(-1605, -60),
			P2(-1585, -200), P2(-1485, -305), P2(-1335, -345), P2(-1185, -330), P2(-1045, -385), P2(-940, -408), P2(-892, -405) },
		endEdge = P2(-873, -405) },
	{ id = "C2", name = "HillcrestRoad", label = "Hillcrest Road", area = "C", W = 22, homes = "estate",
		parent = "C1", near = P2(-1100, 115), pts = { P2(-1135, 40), P2(-1160, -60), P2(-1238, -160), P2(-1300, -280) }, endOn = "C1", endNear = P2(-1335, -330) },
	{ id = "C3", name = "BeaconClose", label = "Beacon Close", area = "C", W = 22, homes = "village",
		parent = "C1", near = P2(-1250, 180), pts = { P2(-1242, 248) }, circle = P2(-1226, 318) },
	{ id = "C4", name = "SummitClose", label = "Summit Close", area = "C", W = 22, homes = "village",
		parent = "C1", near = P2(-1525, 62), pts = { P2(-1592, 138) }, circle = P2(-1660, 200) },
	{ id = "C5", name = "OrchardClose", label = "Orchard Close", area = "C", W = 22, homes = "village",
		parent = "C1", near = P2(-1190, -330), pts = { P2(-1145, -255) }, circle = P2(-1085, -205) },
	{ id = "C6", name = "MeadowRise", label = "Meadow Rise", area = "C", W = 22, homes = "estate",
		parent = "C1", near = P2(-975, 15), pts = { P2(-986, 105), P2(-1002, 200) }, circle = P2(-992, 290) },
	-- D Plaza Parade
	{ id = "D1", name = "PlazaParade", label = "Plaza Parade", area = "D", W = 22, homes = "town",
		edge = P2(440, -1392), out = P2(0, 1),
		pts = { P2(437, -1360), P2(420, -1300), P2(386, -1250), P2(342, -1196) }, circle = P2(306, -1150) },
}
NT.AREAS = {
	A = { x0 = 480, x1 = 960, z0 = -2465, z1 = -1470 },
	B = { x0 = -1260, x1 = -230, z0 = -1395, z1 = -900 },
	C = { x0 = -1720, x1 = -740, z0 = -430, z1 = 360 },
	D = { x0 = 240, x1 = 575, z0 = -1395, z1 = -1080 },
}

local SW, E, B, F
local function load()
	SW = require(DT.StreetWorks:Clone())
	E = require(DT.EstateKit:Clone())
	B, F = SW.B, SW.F
	local orig = SW.cutMouth
	SW.cutMouth = function(p, a, b, roots)
		return orig(p, a, b, roots or { workspace.Roads.Streets, workspace.Roads.SouthDistrict, workspace.Roads.CircuitRoad, workspace.Roads.ForestLink, workspace.Roads:FindFirstChild("NewTowns") })
	end
	NT.SW, NT.E, NT.B, NT.F = SW, E, B, F
end
NT.load = load

-- nearest point on a built street's centre line (samples), and the edge point on the side facing 'toward'
local function edgeOn(info, near, toward)
	local best, bd
	for _, s in info.samples do
		local d = (s.pos - near).Magnitude
		if not bd or d < bd then best, bd = s, d end
	end
	local n = Vector3.yAxis:Cross(best.tan)
	if n:Dot(toward - best.pos) < 0 then n = -n end
	return best.pos + n * (info.W / 2 - 1), n, best.dist
end
NT.edgeOn = edgeOn

NT.infos = {}
function NT.roads()
	load()
	local old = workspace.Roads:FindFirstChild("NewTowns")
	if old then old:Destroy() end
	local root = Instance.new("Folder"); root.Name = "NewTowns"; root.Parent = workspace.Roads
	NT.infos = {}
	local log = {}
	for _, spec in NT.SPECS do
		local areaF = root:FindFirstChild(spec.area) or Instance.new("Folder")
		areaF.Name = spec.area; areaF.Parent = root
		local start, out
		if spec.parent then
			local pinfo = NT.infos[spec.parent]
			start, out = edgeOn(pinfo, spec.near, spec.pts[1])
		else
			start, out = spec.edge, spec.out.Unit
		end
		local ctrl = { start, start + out * 6, start + out * 14 }
		for _, p in spec.pts do table.insert(ctrl, p) end
		local endMouth = false
		if spec.endOn then
			local e, n = edgeOn(NT.infos[spec.endOn], spec.endNear, spec.pts[#spec.pts])
			table.insert(ctrl, e + n * 14)
			table.insert(ctrl, e + n * 6)
			table.insert(ctrl, e)
			endMouth = true
		elseif spec.endEdge then
			table.insert(ctrl, spec.endEdge)
			endMouth = true
		elseif spec.circle then
			table.insert(ctrl, spec.circle)
		end
		local st = { name = spec.name, tag = spec.id, W = spec.W, startMouth = true, endMouth = endMouth, circle = spec.circle ~= nil, ctrl = ctrl }
		local ok, info = pcall(SW.buildStreet, st, areaF)
		if not ok then table.insert(log, spec.id .. " FAILED: " .. tostring(info)) continue end
		info.id, info.homes, info.label, info.area, info.specT = spec.id, spec.homes, spec.label, spec.area, spec
		NT.infos[spec.id] = info
		table.insert(log, string.format("%s %s: %.0f studs", spec.id, spec.label, info.total))
		task.wait()
	end
	return table.concat(log, "\n")
end

---------------------------------------------------------------- the land in A and C (creator 22:32: gradual hills,
-- and streets that go up and down them). One smooth height field H(x, z): gentle bumps, the streets at most about
-- 9% steep and the ground at most about 12%. 0 at the area edges and where the streets meet the existing flat roads;
-- level at every junction and turning circle. A street is level across its width (it takes the height of its centre
-- line); the ground blends from the street height into H over 40 studs. Everything is built flat first, then lifted.
NT.BUMPS = {
	A = { { 760, -1900, 230, 9.75 }, { 650, -2230, 160, 5.25 }, { 830, -2140, 160, 6 }, { 660, -1760, 140, 4.5 } },
	C = { { -1420, -140, 250, 9 }, { -1540, 160, 220, 8.5 }, { -1080, 220, 170, 5.25 }, { -1330, 280, 160, 4.5 }, { -1490, -170, 170, 4.5 } },
}
NT.EDGE, NT.MOUTHW = 180, 170
-- flat ground where streets join existing roads
NT.MOUTHS = { P2(720, -2462), P2(560, -2462), P2(876, -1476), P2(-754, -63), P2(-873, -405) }
local function smooth(t) t = math.clamp(t, 0, 1) return t * t * (3 - 2 * t) end
local function inArea(a, x, z, pad)
	local b = NT.AREAS[a]
	return x > b.x0 - pad and x < b.x1 + pad and z > b.z0 - pad and z < b.z1 + pad
end
local function areaOf(x, z) return (inArea("A", x, z, 0) and "A") or (inArea("C", x, z, 0) and "C") end
function NT.rawH(x, z)
	local a = areaOf(x, z)
	if not a then return 0 end
	local h = 0
	for _, b in NT.BUMPS[a] do
		h += b[4] * math.exp(-((x - b[1]) ^ 2 + (z - b[2]) ^ 2) / (b[3] * b[3]))
	end
	local bx = NT.AREAS[a]
	h *= smooth(math.min(x - bx.x0, bx.x1 - x, z - bx.z0, bx.z1 - z) / NT.EDGE)
	for _, m in NT.MOUTHS do
		local d = math.sqrt((x - m.X) ^ 2 + (z - m.Z) ^ 2)
		if d < NT.MOUTHW then h *= smooth(d / NT.MOUTHW) end
	end
	return h
end
function NT.H(x, z) return NT.rawH(x, z) end
-- each A/C street gets a height profile along its centre line: H, but level with the street it leaves or joins
-- (blended over 50 studs) and level over its turning circle (blended over 60 studs before it)
function NT.makeGrid()
	local prof = {}
	for id, info in NT.infos do
		if info.area == "A" or info.area == "C" then
			local hs = {}
			for i, sm in info.samples do hs[i] = NT.H(sm.pos.X, sm.pos.Z) end
			prof[id] = hs
		end
	end
	local base = table.clone(prof)
	for id, hs in base do base[id] = table.clone(hs) end
	local function parentAt(p, self)
		local bd, bh = 20, nil
		for id, info in NT.infos do
			if id ~= self and base[id] then
				for i, sm in info.samples do
					local d = (sm.pos - p).Magnitude
					if d < bd then bd, bh = d, base[id][i] end
				end
			end
		end
		return bh
	end
	for id, hs in prof do
		local info = NT.infos[id]
		local smp = info.samples
		local n = #smp
		local total = smp[n].dist - smp[1].dist
		local ph0 = parentAt(smp[1].pos, id)
		local ph1 = (not info.circle) and parentAt(smp[n].pos, id) or nil
		local hc = info.circle and NT.H(info.circle.X, info.circle.Z)
		for i, sm in smp do
			local s0 = sm.dist - smp[1].dist
			local s1 = total - s0
			local h = hs[i]
			if ph0 then h += (ph0 - base[id][1]) * (1 - smooth(s0 / 50)) end
			if ph1 then h += (ph1 - base[id][n]) * (1 - smooth(s1 / 50)) end
						hs[i] = h
		end
		if hc then -- the last Lb studs: a smooth curve from the height at Lb back to the circle level
			local Lb = math.min(150, total * 0.7)
			local iB, hB = n, hs[n]
			for i = n, 1, -1 do if total - (smp[i].dist - smp[1].dist) >= Lb then iB, hB = i, hs[i] break end end
			local sB = smp[iB].dist - smp[1].dist
			for i = iB + 1, n do
				local t = (smp[i].dist - smp[1].dist - sB) / math.max(total - sB, 1)
				hs[i] = hB + (hc - hB) * smooth(t)
			end
		end
	end
	NT.PROF = prof
	NT.GRID = {}
	local function put(p, h)
		local k = math.floor(p.X / 32) .. "," .. math.floor(p.Z / 32)
		NT.GRID[k] = NT.GRID[k] or {}
		table.insert(NT.GRID[k], { p = p, h = h })
	end
	for id, hs in prof do
		local info = NT.infos[id]
		for i, sm in info.samples do put(sm.pos, hs[i]) end
		if info.circle then -- the circle: its centre plus two rings, all level
			local hc = NT.H(info.circle.X, info.circle.Z)
			put(info.circle, hc)
			for k = 0, 15 do local a = k * math.pi / 8
				put(info.circle + V(math.cos(a), 0, math.sin(a)) * 12, hc)
				put(info.circle + V(math.cos(a), 0, math.sin(a)) * 22, hc)
			end
		end
	end
end
-- the street level near (x, z): distance to the nearest street point, and the height there (weighted over the
-- street points within 30 studs, so it changes smoothly between streets and around circles)
function NT.nearStreet(x, z)
	local gx, gz = math.floor(x / 32), math.floor(z / 32)
	local bd, sw, sh = math.huge, 0, 0
	for i = -2, 2 do for j = -2, 2 do
		for _, e in NT.GRID[(gx + i) .. "," .. (gz + j)] or {} do
			local d2 = (e.p.X - x) ^ 2 + (e.p.Z - z) ^ 2
			if d2 < bd then bd = d2 end
			if d2 < 3600 then
				local w = (1 - d2 / 3600) ^ 2 / (d2 + 4)
				sw += w sh += w * e.h
			end
		end
	end end
	local d = math.sqrt(bd)
	if sw == 0 then return d, nil end
	return d, sh / sw
end
function NT.roadH(x, z)
	local d, h = NT.nearStreet(x, z)
	return h or NT.H(x, z)
end
-- the ground height: street level near streets, blending into H over 16..40 studs
function NT.groundH(x, z)
	local d, h = NT.nearStreet(x, z)
	local g = NT.H(x, z)
	if not h then return g end
	if d <= 12 then return h end
	local w = math.clamp(math.abs(g - h) * 12.5, 28, 48) -- wider bank where the street is cut in or built up
	return h + (g - h) * smooth((d - 12) / w)
end

-- lift every road piece of A and C onto the street level: each flat piece is tilted to fit the street height at the
-- middles of its four sides (so it follows the slope whichever way it lies); round pieces are just lifted
function NT.tiltOnto(p, hf)
	local cf = p.CFrame
	local c = cf.Position
	if (p:IsA("Part") and p.Shape == Enum.PartType.Cylinder) or cf.UpVector.Y < 0.99 then
		p.CFrame = cf + V(0, hf(c.X, c.Z), 0)
		return
	end
	local R, F = cf.RightVector, cf.LookVector
	local X, Z = p.Size.X, p.Size.Z
	local r1, r2 = c - R * (X / 2), c + R * (X / 2)
	local f1, f2 = c - F * (Z / 2), c + F * (Z / 2)
	local hr1, hr2, hf1, hf2 = hf(r1.X, r1.Z), hf(r2.X, r2.Z), hf(f1.X, f1.Z), hf(f2.X, f2.Z)
	local R2 = (R * X + V(0, hr2 - hr1, 0)).Unit
	local F2 = (F * Z + V(0, hf2 - hf1, 0)).Unit
	local up = R2:Cross(F2).Unit
	p.CFrame = CFrame.fromMatrix(c + V(0, (hr1 + hr2 + hf1 + hf2) / 4, 0), R2, up)
end
function NT.liftRoads()
	NT.makeGrid()
	local n = 0
	for _, a in { "A", "C" } do
		local f = workspace.Roads.NewTowns:FindFirstChild(a)
		for _, p in f and f:GetDescendants() or {} do
			if p:IsA("BasePart") and not p:GetAttribute("Lifted") then
				NT.tiltOnto(p, NT.roadH)
				p:SetAttribute("Lifted", true)
				n += 1
			end
		end
	end
	return "road parts lifted: " .. n
end

-- the ground: terrain shaped to groundH over A and C (lower under the streets), cleared where it is almost 0.
-- (creator 23:11: no grass growing through driveways, paths or houses, or in odd places) The tall-grass
-- decoration only grows on Grass, so the house plots, everything under homes / shops / parks and the strips
-- under the streets are LeafyGrass (short, tidy lawn), and the ground under each low part is kept below it.
function NT.makeMask()
	NT.MASK = {}
	local function add(p)
		local cf, size = p.CFrame, p.Size
		local bottom = cf.Position.Y - (math.abs(cf.UpVector.Y) * size.Y + math.abs(cf.RightVector.Y) * size.X + math.abs(cf.LookVector.Y) * size.Z) / 2
		local R = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
		if R.Magnitude < 0.2 then R = Vector3.new(cf.UpVector.X, 0, cf.UpVector.Z) end
		R = R.Unit
		local flat = CFrame.fromMatrix(Vector3.new(cf.X, 0, cf.Z), R, Vector3.yAxis)
		-- half sizes on the ground (whatever way the part lies)
		local ext = cf:VectorToWorldSpace(size / 2)
		local hx = math.abs(cf.RightVector:Dot(R)) * size.X / 2 + math.abs(cf.UpVector:Dot(R)) * size.Y / 2 + math.abs(cf.LookVector:Dot(R)) * size.Z / 2
		local Fw = Vector3.yAxis:Cross(R)
		local hz = math.abs(cf.RightVector:Dot(Fw)) * size.X / 2 + math.abs(cf.UpVector:Dot(Fw)) * size.Y / 2 + math.abs(cf.LookVector:Dot(Fw)) * size.Z / 2
		local e = { cf = flat, hx = hx, hz = hz, bottom = bottom }
		local r = math.sqrt(hx * hx + hz * hz) + 4
		for x = math.floor((cf.X - r) / 32), math.floor((cf.X + r) / 32) do
			for z = math.floor((cf.Z - r) / 32), math.floor((cf.Z + r) / 32) do
				local k = x .. "," .. z
				NT.MASK[k] = NT.MASK[k] or {}
				table.insert(NT.MASK[k], e)
			end
		end
	end
	local n = 0
	for _, a in { "A", "C" } do
		local homes, extras = NT.folders(a)
		for _, f in { homes, extras } do
			for _, m in f:GetDescendants() do
				if m:IsA("BasePart") and m.Name ~= "Leaves" and m.Name ~= "LeafBall" and m.Transparency < 1 then
					local g = NT.groundH(m.Position.X, m.Position.Z)
					local bottom = m.Position.Y - m.Size.Magnitude -- rough test first
					if m.Position.Y - g < 6 then add(m) n += 1 end
				end
			end
		end
	end
	return n
end
-- lowest part bottom over (x, z) (within 1.5 studs of a part's footprint), or nil
function NT.maskAt(x, z)
	if not NT.MASK then return nil end
	local list = NT.MASK[math.floor(x / 32) .. "," .. math.floor(z / 32)]
	if not list then return nil end
	local low
	for _, e in list do
		local q = e.cf:PointToObjectSpace(Vector3.new(x, 0, z))
		if math.abs(q.X) < e.hx + 2.5 and math.abs(q.Z) < e.hz + 2.5 then
			if not low or e.bottom < low then low = e.bottom end
		end
	end
	return low
end
function NT.land()
	if not NT.GRID then NT.makeGrid() end
	local L = _G.FL
	assert(L, "needs _G.FL (DevTools.ForestLink)")
	local oy0, oy1 = L.Y0, L.Y1
	L.Y0, L.Y1 = -8, 40
	local LAWN = Enum.Material.LeafyGrass
	local total = 0
	for _, a in { "A", "C" } do
		local b = NT.AREAS[a]
		total += L.editBox(b.x0 - 8, b.x1 + 8, b.z0 - 8, b.z1 + 8, function(x, z, h, mat)
			local d = NT.nearStreet(x, z)
			local gh, padW = NT.groundH(x, z)
			local inPad = padW and padW > 0.5
			local onPad = padW and padW > 0.99
			local under = d <= 18 and not onPad -- (round turning circles the ring points reach past the kerb: plots win)
			local want = gh - (under and 1.2 or (onPad and 0.12 or 0.5))
			local low = NT.maskAt(x, z)
			-- (on a house plot the ground stays right under the house: no gap below the walls)
			if low and not onPad then want = math.min(want, low - 0.35) end
			local tidy = under or inPad or low ~= nil
			local m2 = tidy and LAWN or Enum.Material.Grass
			if want < 0.45 then
				if h > 0.45 then return 0, Enum.Material.Grass end
				return nil
			end
			if math.abs(want - h) < 0.1 and mat == m2 then return nil end
			return want, m2
		end)
		task.wait()
	end
	L.Y0, L.Y1 = oy0, oy1
	return "land cells written: " .. total
end

---------------------------------------------------------------- put the A and C road pieces back flat (to build beside them)
function NT.flatRoads()
	if not NT.GRID then NT.makeGrid() end
	local n = 0
	for _, a in { "A", "C" } do
		for _, p in workspace.Roads.NewTowns[a]:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("Lifted") then
				local cf = p.CFrame
				local c = cf.Position
				if p:IsA("Part") and p.Shape == Enum.PartType.Cylinder then
					p.CFrame = cf - V(0, NT.roadH(c.X, c.Z), 0)
				else
					local R = V(cf.RightVector.X, 0, cf.RightVector.Z).Unit
					local Fw = Vector3.yAxis:Cross(R)
					local X, Z = p.Size.X, p.Size.Z
					local r1, r2 = c - R * (X / 2), c + R * (X / 2)
					local f1, f2 = c - Fw * (Z / 2), c + Fw * (Z / 2)
					local avg = (NT.roadH(r1.X, r1.Z) + NT.roadH(r2.X, r2.Z) + NT.roadH(f1.X, f1.Z) + NT.roadH(f2.X, f2.Z)) / 4
					p.CFrame = CFrame.fromMatrix(c - V(0, avg, 0), R, Vector3.yAxis)
				end
				p:SetAttribute("Lifted", nil)
				n += 1
			end
		end
	end
	return "road parts flat again: " .. n
end

---------------------------------------------------------------- homes, shops, parks, trees, lights, parked cars
local CS = game:GetService("CollectionService")
local WHITE = Color3.fromRGB(245, 245, 240)
local function P(name, size, cf, color, mat, parent, o)
	local p = Instance.new("Part")
	p.Name = name p.Size = size p.CFrame = cf p.Color = color p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	if o and o.t then p.Transparency = o.t end
	p.Parent = parent
	return p
end
-- each area is its own Town folder with Homes + Extras (the delivery jobs find homes in Town.<area>.Homes)
NT.TOWN = { A = "RacewayRow", B = "Linkside", C = "WestEnd", D = "PlazaParade" }
local function folders(a)
	local town = workspace.Town
	local af = town:FindFirstChild(NT.TOWN[a])
	if not af then af = Instance.new("Folder") af.Name = NT.TOWN[a] af.Parent = town end
	for _, n in { "Homes", "Extras" } do
		if not af:FindFirstChild(n) then local f = Instance.new("Folder") f.Name = n f.Parent = af end
	end
	return af.Homes, af.Extras
end
NT.folders = folders

local function spot(info, d, s, setback)
	local pos, tan = F.at(info.samples, d)
	local normal = Vector3.yAxis:Cross(tan) * s
	local front = pos + normal * (info.W / 2 + info.sw + setback)
	return V(front.X, 0, front.Z), -normal, tan, pos
end
local function tryPlace(parent, build)
	local holder = Instance.new("Model")
	build(holder)
	local cf, size = holder:GetBoundingBox()
	local ok = F.free(cf, size - V(0.6, 0, 0.6))
	if ok then for _, c in holder:GetChildren() do c.Parent = parent end end
	holder:Destroy()
	return ok
end
-- distance along a street of its sample nearest to p
local function nearestD(info, p)
	local bd, bdist, bs = math.huge, 0, 1
	for _, sm in info.samples do
		local d = (sm.pos - V(p.X, 0, p.Z)).Magnitude
		if d < bd then
			bd, bdist = d, sm.dist
			local side = sm.tan:Cross(V(p.X, 0, p.Z) - sm.pos).Y
			bs = side < 0 and 1 or -1
		end
	end
	return bdist - info.samples[1].dist, bd, bs
end

-- fancier detached house: the main-town house with a bay window, a porch and a glass conservatory at the back
function NT.fancyHome(parent, name, front, facing, rng)
	local m = E.K.house(parent, name, front, facing, 22, 16, rng, { garage = false })
	local base = E.frame(front, facing, 16)
	local door = m:FindFirstChild("Door")
	local doorX = door and base:PointToObjectSpace(door.Position).X or 5.5
	local fz = -8
	local bx = -doorX
	P("BayWindow", V(8, 6.5, 2.4), base * CFrame.new(bx, 3.25, fz - 1.2), WHITE, Enum.Material.SmoothPlastic, m)
	P("BayGlass", V(6.4, 3.8, 0.2), base * CFrame.new(bx, 3.9, fz - 2.45), Color3.fromRGB(120, 160, 190), Enum.Material.Glass, m, { t = 0.2 })
	P("BayRoof", V(8.8, 0.6, 3), base * CFrame.new(bx, 6.8, fz - 1.3), Color3.fromRGB(70, 72, 80), Enum.Material.Slate, m)
	if not m:FindFirstChild("PorchRoof") then
		local trim = (m:FindFirstChild("DoorFrame") and m.DoorFrame.Color) or WHITE
		P("PorchRoof", V(6.5, 0.4, 3.2), base * CFrame.new(doorX, 8.7, fz - 1.6), trim, Enum.Material.SmoothPlastic, m)
		for _, px in { -2.9, 2.9 } do P("PorchPost", V(0.4, 8.5, 0.4), base * CFrame.new(doorX + px, 4.25, fz - 3), trim, Enum.Material.SmoothPlastic, m) end
	end
	local cx = (rng:NextNumber() < 0.5 and -1 or 1) * 4
	local cz = 8 + 4.6
	P("ConservatoryBase", V(10.4, 1.2, 9.2), base * CFrame.new(cx, 0.6, cz), Color3.fromRGB(150, 90, 70), Enum.Material.Brick, m)
	P("ConservatoryGlass", V(10, 6, 8.8), base * CFrame.new(cx, 4.2, cz), Color3.fromRGB(190, 220, 235), Enum.Material.Glass, m, { t = 0.45 })
	P("ConservatoryRoof", V(10.6, 0.5, 9.4), base * CFrame.new(cx, 7.45, cz) * CFrame.Angles(math.rad(-6), 0, 0), WHITE, Enum.Material.SmoothPlastic, m)
	for _, sx in { -1, 1 } do
		P("ConservatoryPost", V(0.5, 6, 0.5), base * CFrame.new(cx + sx * 4.95, 4.2, cz + 4.35), WHITE, Enum.Material.SmoothPlastic, m)
	end
	return m
end

local function homesAlong(info, kind, homes, rng, fancyRate)
	local made, last = 0, nil
	local ignore = F.ignoreList()
	local setback, garden, wC, dC, spacing = 8, 8, 34, 16, 36
	local from, to = 30, info.total - (info.circle and 26 or 30)
	for _, s in { 1, -1 } do
		local d = from
		while d <= to do
			local front, facing = spot(info, d, s, setback)
			local base = CFrame.lookAt(front, front + facing)
			local fancy = fancyRate and rng:NextNumber() < fancyRate
			local depth = fancy and 26 or dC
			if F.free(base * CFrame.new(0, 7.5, (depth - garden) / 2), V(wC, 13, depth + garden), ignore)
				and F.free(base * CFrame.new(0, 0.15, depth / 2), V(wC, 0.7, depth), ignore) then
				made += 1
				local name = info.name .. "_Home_" .. made
				if fancy then NT.fancyHome(homes, name, front, facing, rng) last = "fancy"
				else last = E.buildHome(kind, homes, name, front, facing, rng, last) end
				d += spacing + rng:NextNumber(-3, 4)
			else
				d += 4
			end
		end
	end
	return made
end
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
			last = E.buildHome("village", homes, info.name .. "_Home_" .. ((info.homeCount or 0) + made), V(front.X, 0, front.Z), facing, rng, last)
			a += 33 / rFront
		else
			a += math.rad(5)
		end
	end
	return made
end

-- shops by the plan (text short and plain)
NT.SHOPS = {
	{ area = "A", st = "A1", at = P2(795, -2425), text = "MOTEL", w = 36, d = 16, h = 14 },
	{ area = "A", st = "A2", at = P2(660, -2430), text = "GRID CAFE" },
	{ area = "A", st = "A1", at = P2(658, -2395), text = "RACE STORES" },
	{ area = "A", st = "A1", at = P2(768, -2380), text = "CAR PARTS", w = 28 },
	{ area = "B", st = "B1", at = P2(-575, -1355), text = "LINKSIDE STORES", phone = true },
	{ area = "C", st = "C1", at = P2(-835, 10), text = "WEST END STORES", phone = true },
	{ area = "C", st = "C1", at = P2(-880, -95), text = "THE OAK INN", w = 30, d = 18, h = 15 },
	{ area = "C", st = "C1", at = P2(-925, 40), text = "WEST END CAFE" },
	{ area = "D", st = "D1", at = P2(490, -1350), text = "PLAZA CAFE" },
	{ area = "D", st = "D1", at = P2(492, -1318), text = "PLAZA STORES", phone = true },
	{ area = "D", st = "D1", at = P2(478, -1286), text = "FLOWERS" },
}
local function placeShop(sh, extras, rng, log)
	local info = NT.infos[sh.st]
	local d0, _, s0 = nearestD(info, sh.at)
	for _, off in { 0, 8, -8, 16, -16, 26, -26, 38, -38 } do
		for _, s in { s0, -s0 } do
			local d = d0 + off
			if d > 24 and d < info.total - 30 then
				local front, facing = spot(info, d, s, 1.5)
				local nm = "Shop_" .. sh.text:gsub("[^%w]", "")
				local ok = tryPlace(extras, function(h) E.K.shop(h, nm, front, facing, sh.w or 24, sh.d or 16, sh.h or 14, rng, sh.text, 0) end)
				if ok then
					table.insert(log, sh.text .. " on " .. info.name .. " d=" .. math.floor(d))
					local along = Vector3.yAxis:Cross(facing)
					local hw = (sh.w or 24) / 2 + 3
					local p = front + along * hw + facing * 0.5
					local cf = CFrame.lookAt(p, p + facing)
					if F.free(cf * CFrame.new(0, 4, 0), V(3.6, 8, 3.6)) then
						if sh.phone then E.phoneBox(extras, cf) else E.bench(extras, cf) end
					end
					if sh.phone then
						local q = front - along * hw + facing * 0.5
						local cq = CFrame.lookAt(q, q + facing)
						if F.free(cq * CFrame.new(0, 3, 0), V(3, 6, 3)) then E.postBox(extras, cq) end
					end
					return true
				end
			end
		end
	end
	table.insert(log, sh.text .. " NO ROOM")
	return false
end

-- try each spot in turn until one is free
local function firstFree(extras, list, build)
	for _, p in list do
		if tryPlace(extras, function(h) build(h, p) end) then return p end
	end
end

function NT.fill()
	if not NT.infos.A1 then error("NT.infos missing: run NT.roads() (or copy _G.NT.infos)") end
	local log = {}
	for _, a in { "A", "B", "C", "D" } do
		local homes, extras = folders(a)
		homes:ClearAllChildren() extras:ClearAllChildren()
	end
	local rng = Random.new(2811)
	-- shops first
	for _, sh in NT.SHOPS do local _, ex = folders(sh.area) placeShop(sh, ex, rng, log) end
	-- D: small car park by the shops
	do
		local _, ex = folders("D")
		local p = firstFree(ex, { P2(385, -1360), P2(380, -1330), P2(395, -1300) }, function(h, c)
			local m = Instance.new("Model") m.Name = "PlazaCarPark" m.Parent = h
			local cf = CFrame.new(c.X, 0, c.Z)
			P("Tarmac", V(34, 0.3, 26), cf * CFrame.new(0, 0.15, 0), Color3.fromRGB(70, 70, 76), Enum.Material.Asphalt, m)
			for k = 0, 5 do
				P("BayLine", V(0.3, 0.05, 9), cf * CFrame.new(-15 + k * 6, 0.32, -8), WHITE, Enum.Material.SmoothPlastic, m)
				P("BayLine", V(0.3, 0.05, 9), cf * CFrame.new(-15 + k * 6, 0.32, 8), WHITE, Enum.Material.SmoothPlastic, m)
			end
			E.parkingSign(m, cf * CFrame.new(16, 0, -12))
		end)
		table.insert(log, "D car park " .. tostring(p))
	end
	-- parks
	do
		local _, ex = folders("C") -- West End park on the hill
		local pg = firstFree(ex, { P2(-1430, -150), P2(-1450, -120), P2(-1400, -185) }, function(h, c) E.playground(h, CFrame.new(c), rng) end)
		local bs = firstFree(ex, { P2(-1385, -140), P2(-1395, -100), P2(-1470, -190) }, function(h, c) E.bandstand(h, CFrame.new(c), rng) end)
		local np = 0
		for _, c in { P2(-1405, -175), P2(-1455, -175), P2(-1410, -118), P2(-1460, -125) } do
			local cf = CFrame.new(c) * CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), 0)
			if F.free(cf * CFrame.new(0, 2, 0), V(7, 4, 7)) then E.picnic(ex, cf) np += 1 end
		end
		for _, c in { P2(-1430, -95), P2(-1360, -160) } do tryPlace(ex, function(h) E.flowerBed(h, CFrame.new(c), 10, 5, rng) end) end
		table.insert(log, "C park: playground " .. tostring(pg) .. ", bandstand " .. tostring(bs) .. ", picnic " .. np)
	end
	do
		local _, ex = folders("B")
		local pg = firstFree(ex, { P2(-930, -1150), P2(-1000, -1110), P2(-880, -1180), P2(-1100, -1080) }, function(h, c) E.playground(h, CFrame.new(c), rng) end)
		local pd = firstFree(ex, { P2(-985, -1160), P2(-1050, -1120), P2(-860, -1220) }, function(h, c) E.pond(h, CFrame.new(c), rng) end)
		table.insert(log, "B park: playground " .. tostring(pg) .. ", pond " .. tostring(pd))
	end
	do
		local _, ex = folders("A")
		local pg = firstFree(ex, { P2(770, -2190), P2(760, -2120), P2(700, -2200), P2(820, -1820) }, function(h, c) E.playground(h, CFrame.new(c), rng) end)
		table.insert(log, "A green: playground " .. tostring(pg))
	end
	-- bus shelters on the main streets
	for _, b in { { "A1", 300 }, { "B1", 260 }, { "C1", 420 }, { "C1", 900 } } do
		local info = NT.infos[b[1]]
		local _, ex = folders(info.area)
		local ok
		for _, off in { 0, 15, -15, 30, -30 } do
			for _, s in { 1, -1 } do
				if not ok then
					local front, facing = spot(info, b[2] + off, s, 2)
					ok = tryPlace(ex, function(h) E.busShelter(h, CFrame.lookAt(front, front + facing)) end)
				end
			end
		end
		table.insert(log, "bus shelter " .. b[1] .. " " .. tostring(ok))
	end
	-- homes
	local ids = {} for id in NT.infos do table.insert(ids, id) end table.sort(ids)
	local total = 0
	for _, id in ids do
		local info = NT.infos[id]
		local homes = folders(info.area)
		local fancy = (id == "A1" or id == "C1") and 0.3 or nil
		local n = homesAlong(info, info.homes or "estate", homes, rng, fancy)
		info.homeCount = n
		local c = circleHomes(info, homes, rng)
		total += n + c
		table.insert(log, id .. ": " .. n .. " homes + " .. c .. " round the circle")
	end
	table.insert(log, "homes in all: " .. total)
	return table.concat(log, "\n")
end

-- trees, street lights, parked cars, name signs
function NT.finish()
	local log = {}
	local rng = Random.new(5150)
	local lights = workspace.Town:FindFirstChild("StreetLights")
	for _, l in lights:GetChildren() do if l.Name:match("^NTLight_") then l:Destroy() end end
	local pv = workspace.Town.ParkedVehicles
	for _, c in pv:GetChildren() do if c.Name:match("^NTParked_") then c:Destroy() end end
	local ids = {} for id in NT.infos do table.insert(ids, id) end table.sort(ids)
	local nl, nt, nc, ns = 0, 0, 0, 0
	for _, id in ids do
		local info = NT.infos[id]
		local _, extras = folders(info.area)
		-- lights, alternating sides
		local s = 1
		for d = 20, info.total - (info.circle and 30 or 15), 48 do
			local pos, tan = F.at(info.samples, d)
			local normal = Vector3.yAxis:Cross(tan) * s
			local p = pos + normal * (info.W / 2 + info.sw - 0.8)
			if F.free(CFrame.new(p.X, 6, p.Z), V(1.2, 10, 1.2)) then
				nl += 1
				B.streetLight(lights, "NTLight_" .. nl, p, -normal)
			end
			s = -s
		end
		-- trees on the verges between homes
		for d = 40, info.total - 40, 26 do
			if rng:NextNumber() < 0.55 then
				local sd = rng:NextNumber() < 0.5 and 1 or -1
				local front = spot(info, d, sd, 3.5)
				local sc = rng:NextNumber(0.8, 1.15)
				if F.free(CFrame.new(front.X, 8, front.Z), V(7 * sc, 14, 7 * sc)) then
					nt += 1
					E.niceTree(extras, "Tree_" .. nt, front, sc, rng)
				end
			end
		end
		-- parked cars
		nc = SW.parkFor(info, 0.3, rng, pv, "NTParked_", nc)
		-- name signs at the start, and at the end when it is a junction
		local ends = { 14 }
		if not info.circle then table.insert(ends, info.total - 14) end
		for _, d in ends do
			local pos, tan = F.at(info.samples, d)
			local normal = Vector3.yAxis:Cross(tan)
			for _, sd in { -1, 1 } do
				local p = pos + normal * sd * (info.W / 2 + info.sw + 2)
				local cf = CFrame.lookAt(p, p + tan)
				if F.free(cf * CFrame.new(0, 2.4, 0), V(7.6, 2.8, 0.6)) then E.nameSign(extras, cf, info.label or info.name) ns += 1 break end
			end
		end
	end
	-- a few big trees in the parks and open ground
	for _, a in { "A", "B", "C", "D" } do
		local _, extras = folders(a)
		local b = NT.AREAS[a]
		local tries = (b.x1 - b.x0) * (b.z1 - b.z0) / 9000
		for _ = 1, tries do
			local p = V(rng:NextNumber(b.x0 + 20, b.x1 - 20), 0, rng:NextNumber(b.z0 + 20, b.z1 - 20))
			local sc = rng:NextNumber(0.9, 1.3)
			-- open ground only: nothing within 14 studs
			if F.free(CFrame.new(p.X, 7, p.Z), V(28, 14, 28)) then nt += 1 E.niceTree(extras, "Tree_" .. nt, p, sc, rng) end
		end
	end
	table.insert(log, ("lights %d, trees %d, parked cars %d, name signs %d"):format(nl, nt, nc, ns))
	-- FarCull on homes and shops
	local nf = 0
	for _, a in { "A", "B", "C", "D" } do
		local homes, extras = folders(a)
		for _, f in { homes, extras } do
			for _, m in f:GetChildren() do
				if m:IsA("Model") and (f == homes or m.Name:match("^Shop_")) then
					local cf, size = m:GetBoundingBox()
					m:SetAttribute("CullPos", cf.Position)
					m:SetAttribute("CullRadius", math.ceil(math.sqrt(size.X ^ 2 + size.Z ^ 2) / 2))
					CS:AddTag(m, "FarCull")
					nf += 1
				end
			end
		end
	end
	table.insert(log, "FarCull models: " .. nf)
	return table.concat(log, "\n")
end

---------------------------------------------------------------- lift everything in A and C onto the land
-- big things (homes, shops, parks, shelters) sit on level pads at the height of the street in front of them;
-- small things (trees, benches, signs, lights) stand on the ground; parked cars tilt with the road
NT.PADS = {}
local function padGridKey(x, z) return math.floor(x / 64) .. "," .. math.floor(z / 64) end
local function inAC(p) return areaOf(p.X, p.Z) and true or false end
NT.groundH0 = NT.groundH
function NT.groundH(x, z)
	local g = NT.groundH0(x, z)
	if not NT.PADGRID then return g end
	local list = NT.PADGRID[padGridKey(x, z)]
	if not list then return g end
	local best, sw, sh = 0, 0, 0
	for _, pd in list do
		local q = pd.cf:PointToObjectSpace(V(x, 0, z))
		local dx, dz = math.max(math.abs(q.X) - pd.hx, 0), math.max(math.abs(q.Z) - pd.hz, 0)
		local d = math.sqrt(dx * dx + dz * dz)
		if d < 12 then
			local w = 1 - smooth(d / 12)
			if w > best then best = w end
			sw += w sh += w * pd.h
		end
	end
	if best == 0 then return g end
	return g + (sh / sw - g) * best, best
end
local SMALL = { Bench = true, PhoneBox = true, PostBox = true, NameSign = true, Picnic = true, PicnicTable = true, FlowerBed = true }
local function isTree(m) return m:FindFirstChild("Trunk") ~= nil end
function NT.liftAll()
	if not NT.GRID then NT.makeGrid() end
	local log = {}
	NT.liftRoads()
	-- 1) pads for the big things
	NT.PADS, NT.PADGRID = {}, {}
	local bigs, smalls = {}, {}
	for _, a in { "A", "C" } do
		local homes, extras = folders(a)
		for _, f in { homes, extras } do
			for _, m in f:GetChildren() do
				if not m:GetAttribute("Lifted") then
					if m:IsA("Model") and not isTree(m) and not SMALL[m.Name] then table.insert(bigs, m) else table.insert(smalls, m) end
				end
			end
		end
	end
	for _, m in bigs do
		local cf, size = m:GetBoundingBox()
		local look = V(cf.LookVector.X, 0, cf.LookVector.Z)
		if look.Magnitude < 0.1 then look = V(0, 0, -1) end
		local flat = CFrame.lookAt(V(cf.X, 0, cf.Z), V(cf.X, 0, cf.Z) + look.Unit)
		local hx, hz = size.X / 2 + 0.5, size.Z / 2 + 0.5
		-- the edge middle nearest a street sets the height (the front of a home meets the pavement there)
		local bestD, h = math.huge, nil
		for _, o in { V(hx, 0, 0), V(-hx, 0, 0), V(0, 0, hz), V(0, 0, -hz) } do
			local p = flat * o
			local d = NT.nearStreet(p.X, p.Z)
			if d < bestD then bestD, h = d, NT.roadH(p.X, p.Z) end
		end
		if bestD > 30 then h = NT.groundH0(cf.X, cf.Z) end
		if h < 0.6 then h = 0 end
		local pd = { cf = flat, hx = hx, hz = hz, h = h, m = m }
		table.insert(NT.PADS, pd)
		local r = math.sqrt(hx * hx + hz * hz) + 12
		for x = cf.X - r, cf.X + r + 63, 64 do for z = cf.Z - r, cf.Z + r + 63, 64 do
			local k = padGridKey(math.min(x, cf.X + r), math.min(z, cf.Z + r))
			NT.PADGRID[k] = NT.PADGRID[k] or {}
			if not table.find(NT.PADGRID[k], pd) then table.insert(NT.PADGRID[k], pd) end
		end end
	end
	for _, pd in NT.PADS do
		if pd.h ~= 0 then pd.m:PivotTo(pd.m:GetPivot() + V(0, pd.h, 0)) end
		pd.m:SetAttribute("Lifted", true)
	end
	table.insert(log, "pads " .. #NT.PADS)
	-- 2) small things
	local function ground(x, z) local g = NT.groundH(x, z) return g < 0.45 and 0 or g end
	for _, m in smalls do
		local p = m:IsA("Model") and m:GetPivot().Position or m.Position
		local h
		if m:IsA("Model") and isTree(m) then
			h = math.huge
			for _, o in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1) } do h = math.min(h, ground(p.X + o.X, p.Z + o.Z)) end
			h = h > 0 and h - 0.3 or 0
		else
			h = ground(p.X, p.Z)
		end
		if m:IsA("Model") then m:PivotTo(m:GetPivot() + V(0, h, 0)) else m.CFrame += V(0, h, 0) end
		m:SetAttribute("Lifted", true)
	end
	table.insert(log, "small things " .. #smalls)
	-- 3) street lights (upright on the pavement) and parked cars (tilted with the road)
	local nl, nc = 0, 0
	for _, l in workspace.Town.StreetLights:GetChildren() do
		if l.Name:match("^NTLight_") and not l:GetAttribute("Lifted") then
			local p = l:IsA("Model") and l:GetPivot().Position or l.Position
			if inAC(p) then
				local h = NT.roadH(p.X, p.Z)
				if l:IsA("Model") then l:PivotTo(l:GetPivot() + V(0, h, 0)) else l.CFrame += V(0, h, 0) end
				l:SetAttribute("Lifted", true) nl += 1
			end
		end
	end
	for _, c in workspace.Town.ParkedVehicles:GetChildren() do
		if c.Name:match("^NTParked_") and not c:GetAttribute("Lifted") and c:IsA("Model") then
			local box, size = c:GetBoundingBox()
			if inAC(box.Position) then
				local R = V(box.RightVector.X, 0, box.RightVector.Z).Unit
				local Fw = Vector3.yAxis:Cross(R)
				local X, Z = size.X, size.Z
				local cc = box.Position
				local r1, r2, f1, f2 = cc - R * X / 2, cc + R * X / 2, cc - Fw * Z / 2, cc + Fw * Z / 2
				local hr1, hr2, hf1, hf2 = NT.roadH(r1.X, r1.Z), NT.roadH(r2.X, r2.Z), NT.roadH(f1.X, f1.Z), NT.roadH(f2.X, f2.Z)
				local R2 = (R * X + V(0, hr2 - hr1, 0)).Unit
				local F2 = (Fw * Z + V(0, hf2 - hf1, 0)).Unit
				local up = R2:Cross(F2).Unit
				local flatBox = CFrame.fromMatrix(cc, R, Vector3.yAxis)
				local newBox = CFrame.fromMatrix(cc + V(0, (hr1 + hr2 + hf1 + hf2) / 4, 0), R2, up)
				c:PivotTo(newBox * flatBox:ToObjectSpace(c:GetPivot()))
				c:SetAttribute("Lifted", true) nc += 1
			end
		end
	end
	table.insert(log, ("lights %d, parked cars %d lifted"):format(nl, nc))
	-- 4) the ground again, with the pads
	table.insert(log, NT.land())
	return table.concat(log, "\n")
end

return NT
