-- RichHills: the rich district east of town (creator 2026-11-14, plan claude/rich-district-plan.md v3).
-- Two hills (low NW ~55, high SE ~110) that nearly join in a low ridge, on top of the flat ground plate,
-- fading out before the town (x ~1000), the highway and the river. Roads use a private MountainRoads instance
-- (terrain asphalt + invisible Seg_ guides under Roads.Mountains, so the AI lane map treats them as mountain roads).
-- Rebuild: RH = require(clone); RH.buildAll() (status in _G.RHStatus).
local RH = {}
local V = Vector3.new
local M = Enum.Material
local T = workspace.Terrain

local function ss(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
RH.ss = ss

RH.CHUNKS_X = { 864, 1120, 1376, 1632, 1888 }
RH.CHUNKS_Z = { -896, -640, -384, -128, 128, 384, 640 } -- (z 896+ holds the Ashfell foothills: never written here)
RH.LOW = { x = 1300, z = -300, H = 55, rx = 260, rz = 380, seed = 1.7 }
RH.HIGH = { x = 1575, z = 400, H = 110, rx = 285, rz = 420, seed = 4.3 }
RH.RIDGE = { ax = 1300, az = -300, bx = 1575, bz = 400, H = 22, w = 100 }
RH.PLINTH = 1.2 -- terrain draws its surface ~2 above the given height: the district ground sits ~3 above the plate

-- distance to the highway (deck pieces), on an 8-stud grid, up to 220
RH.HG = 8
RH.HX0, RH.HZ0, RH.HX1, RH.HZ1 = 880, -1040, 2240, 960
function RH.buildHwGrid()
	local G = RH.HG
	local nx, nz = math.floor((RH.HX1 - RH.HX0) / G) + 1, math.floor((RH.HZ1 - RH.HZ0) / G) + 1
	local grid = table.create(nx * nz, 999)
	local pts = {}
	local ext = workspace.Roads.Highway:FindFirstChild("Extension") or workspace.Roads.Highway
	for _, p in ipairs(ext:GetDescendants()) do
		if p:IsA("BasePart") and (p.Size.X >= 8 or p.Size.Z >= 8) and p.Size.Y <= 4 then
			local pos = p.Position
			if pos.X > RH.HX0 - 300 and pos.X < RH.HX1 + 300 and pos.Z > RH.HZ0 - 300 and pos.Z < RH.HZ1 + 300 and pos.Y < 60 then
				local sx, sz = p.Size.X, p.Size.Z
				for lx = -sx / 2, sx / 2 + 0.01, math.max(4, sx / math.ceil(sx / 8)) do
					for lz = -sz / 2, sz / 2 + 0.01, math.max(4, sz / math.ceil(sz / 8)) do
						local w = p.CFrame:PointToWorldSpace(V(lx, 0, lz))
						pts[#pts + 1] = w
					end
				end
			end
		end
	end
	local R = 220
	local rc = math.ceil(R / G)
	for n, w in ipairs(pts) do
		local ci, ck = math.floor((w.X - RH.HX0) / G + 0.5), math.floor((w.Z - RH.HZ0) / G + 0.5)
		for i = math.max(0, ci - rc), math.min(nx - 1, ci + rc) do
			local gx = RH.HX0 + i * G
			for k = math.max(0, ck - rc), math.min(nz - 1, ck + rc) do
				local gz = RH.HZ0 + k * G
				local d = math.sqrt((gx - w.X) ^ 2 + (gz - w.Z) ^ 2)
				local idx = k * nx + i + 1
				if d < grid[idx] then grid[idx] = d end
			end
		end
		if n % 400 == 0 then task.wait() end
	end
	RH.hw = grid; RH.hwNX = nx; RH.hwNZ = nz
	return #pts
end
function RH.hwDist(x, z)
	if not RH.hw then return 999 end
	local i = math.floor((x - RH.HX0) / RH.HG + 0.5)
	local k = math.floor((z - RH.HZ0) / RH.HG + 0.5)
	if i < 0 or k < 0 or i >= RH.hwNX or k >= RH.hwNZ then return 999 end
	return RH.hw[k * RH.hwNX + i + 1]
end

local function prof(d)
	if d >= 1 then return 0 end
	return (1 - d ^ 1.6) ^ 2.2
end
local function hillD(H, x, z)
	local dx, dz = (x - H.x) / H.rx, (z - H.z) / H.rz
	local a = math.atan2(dz, dx)
	local r = 1 + 0.16 * math.noise(math.cos(a) * 1.4 + H.seed, math.sin(a) * 1.4, H.seed * 2)
		+ 0.07 * math.noise(math.cos(a) * 4 + H.seed, math.sin(a) * 4, 3.3)
	return math.sqrt(dx * dx + dz * dz) / r
end

function RH.fade(x, z)
	-- wobbly edges (no straight banks): the district ground fades out at the town, the highway and the river
	local n1 = math.noise(x / 60, z / 60, 7.7) * 30
	local n2 = math.noise(x / 45, z / 45, 3.1) * 25
	local f = ss(40 + n2, 150 + n2, RH.hwDist(x, z)) * ss(1005 + math.abs(n1), 1080 + n1, x) * (1 - ss(780 + n1, 860 + n1, z))
	f *= 1 - (1 - ss(1030, 1120, x)) * ss(690, 790, z) -- river corner (the town river ends at x 1024, z 828-916)
	return f
end

function RH.hNat(x, z)
	local f = RH.fade(x, z)
	if f <= 0 then return 0 end
	local lo = RH.LOW.H * prof(hillD(RH.LOW, x, z))
	local hi = RH.HIGH.H * prof(hillD(RH.HIGH, x, z))
	local R = RH.RIDGE
	local dx, dz = R.bx - R.ax, R.bz - R.az
	local t = math.clamp(((x - R.ax) * dx + (z - R.az) * dz) / (dx * dx + dz * dz), 0, 1)
	local pd = math.sqrt((x - (R.ax + dx * t)) ^ 2 + (z - (R.az + dz * t)) ^ 2)
	local rg = R.H * math.exp(-(pd / R.w) ^ 2) * ss(0.05, 0.35, t) * (1 - ss(0.65, 0.95, t))
	local hill = math.max(lo, hi, rg)
	local w = math.clamp(hill / 25, 0, 1)
	local bump = 5 * math.noise(x / 95, z / 95, 8.1) + 2.5 * math.noise(x / 38, z / 38, 2.2)
	return (RH.PLINTH + hill + bump * w) * f
end

-- GTA-hills look: dry grass, dirt on slopes, sandstone rock faces, scrubby patches
function RH.mat(x, z, h, s)
	local n = math.noise(x / 70, z / 70, 5.5)
	local n2 = math.noise(x / 30, z / 30, 9.1)
	if s > 1.05 then return M.Sandstone end
	if s > 0.75 then return (n > -0.1) and M.Sandstone or M.Ground end
	if s > 0.45 and n > 0.15 then return M.Ground end
	if h > 12 and n2 > 0.35 then return M.Ground end
	if h > 8 and n < -0.25 then return M.LeafyGrass end
	return M.Grass
end

-- house sites (Highcrest houses): flat rectangles at a set surface height; outside, the ground drops away like a mesa
-- (cut / fill between 0.6 and 1.2 per stud) and blends back to the land 30-60 studs out. Later sites win.
-- Applied to the land BEFORE the roads, so the roads and their turning circles still win next to them.
RH.SITES = {
	-- The Glass Crown (top of the high hill): main floor at 98.8, garage floor at the crest road's turning circle (85.8)
	{ name = "GlassCrown", x0 = 1518, x1 = 1612, z0 = 356, z1 = 452, y = 98.8 },
	{ name = "GlassCrownDrive", x0 = 1610, x1 = 1628, z0 = 388, z1 = 417, y = 85.8, flat = true }, -- (flat: only inside, retaining walls at its sides)
	-- Palazzo Bianco (top of the low hill, round 38): palace + forecourt platform, coach house, lower garden terrace.
	-- noRoads: added after the roads were built, so road profiles ignore them (the drive's end is pinned instead, below)
	-- (rects with the same `group` drop away round their union; inside any rect the ground is exactly its level)
	{ name = "PalazzoGarden", x0 = 1240, x1 = 1320, z0 = -444, z1 = -406, y = 41, noRoads = true },
	{ name = "Palazzo", group = "Palazzo", x0 = 1220, x1 = 1348, z0 = -398, z1 = -264, y = 49.5, noRoads = true },
	{ name = "PalazzoCoach", group = "Palazzo", x0 = 1340, x1 = 1380, z0 = -324, z1 = -256, y = 49.5, noRoads = true },
}
local function siteGroups()
	local list, byKey = {}, {}
	for _, s in ipairs(RH.SITES) do
		local k = s.group or s.name
		if not byKey[k] then byKey[k] = { rects = {}, y = s.y, flat = s.flat, noRoads = s.noRoads }; table.insert(list, byKey[k]) end
		table.insert(byKey[k].rects, s)
	end
	return list
end
function RH.hBase(x, z, forRoads)
	local h = RH.hNat(x, z)
	RH._groups = RH._groups or siteGroups()
	for _, g in ipairs(RH._groups) do
		if forRoads and g.noRoads then continue end
		local dd = 1e9
		for _, s in ipairs(g.rects) do
			local dx = math.max(s.x0 - x, 0, x - s.x1)
			local dz = math.max(s.z0 - z, 0, z - s.z1)
			dd = math.min(dd, math.sqrt(dx * dx + dz * dz))
		end
		if g.flat then
			if dd == 0 then h = g.y - 2 end
		elseif dd < 60 then
			local t = g.y - 2
			local hc = math.clamp(h, t - dd * 1.2, t - dd * 0.6)
			if dd == 0 then hc = t end
			h = hc + (h - hc) * ss(30, 60, dd)
		end
	end
	-- inside a site the ground is exactly its level (a later site's drop-away must not dig into an earlier one)
	for _, s in ipairs(RH.SITES) do
		if forRoads and s.noRoads then continue end
		if x >= s.x0 and x <= s.x1 and z >= s.z0 and z <= s.z1 then h = s.y - 2 end
	end
	return h
end
-- turning circles at road ends (filled in by RH.roads): { x, z, y, r }
RH.PADS = {}
function RH.hGraded(x, z)
	local h = RH.MR and RH.MR.hGraded(x, z) or RH.hBase(x, z)
	for _, p in ipairs(RH.PADS) do
		local d = math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)
		if d < p.r + 60 then
			local t = p.y - 2
			local dd = math.max(0, d - p.r - 3)
			local hc = math.clamp(h, t - dd * 1.0, t + dd * 0.9)
			h = hc + (h - hc) * ss(p.r + 40, p.r + 60, d)
		end
	end
	return h
end
function RH.matHook(x, z)
	for _, p in ipairs(RH.PADS) do
		local d = math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)
		if d < p.r then return M.Asphalt end
		if d < p.r + 3 then return M.Grass end
	end
	return RH.MR and RH.MR.matHook(x, z) or nil
end

function RH.writeChunk(cx0, cz0, size)
	local N = size // 4
	local H = {}
	local maxh = 0
	for i = 0, N + 1 do
		local row = {}
		H[i] = row
		for k = 0, N + 1 do
			local h = RH.hGraded(cx0 + (i - 0.5) * 4, cz0 + (k - 0.5) * 4)
			row[k] = h
			if i >= 1 and i <= N and k >= 1 and k <= N and h > maxh then maxh = h end
		end
		if i % 16 == 0 then task.wait() end
	end
	if maxh < 0.4 then
		T:FillBlock(CFrame.new(cx0 + size / 2, 100, cz0 + size / 2), V(size, 208, size), M.Air)
		return 0, 0
	end
	local NY = math.ceil(maxh / 4) + 1
	local mats, occs = table.create(N), table.create(N)
	for i = 1, N do
		local mi, oi = table.create(NY), table.create(NY)
		mats[i], occs[i] = mi, oi
		for j = 1, NY do
			mi[j] = table.create(N, M.Air)
			oi[j] = table.create(N, 0)
		end
		for k = 1, N do
			local h = H[i][k]
			if h > 0.4 then
				local gx = (H[i + 1][k] - H[i - 1][k]) / 8
				local gz = (H[i][k + 1] - H[i][k - 1]) / 8
				local s = math.sqrt(gx * gx + gz * gz)
				local wx, wz = cx0 + (i - 0.5) * 4, cz0 + (k - 0.5) * 4
				local sm = RH.matHook(wx, wz) or RH.mat(wx, wz, h, s)
				local top = math.min(NY, math.ceil(h / 4) + 1)
				for j = 1, top do
					oi[j][k] = math.clamp((h - (j - 2) * 4) / 4, 0, 1)
					mi[j][k] = (j >= top - 1) and sm or M.Ground
				end
			end
		end
	end
	local reg = Region3.new(V(cx0, -4, cz0), V(cx0 + size, NY * 4 - 4, cz0 + size))
	T:WriteVoxels(reg, 4, mats, occs)
	local top = NY * 4 - 4
	if top < 200 then
		T:FillBlock(CFrame.new(cx0 + size / 2, (top + 204) / 2, cz0 + size / 2), V(size, 204 - top, size), M.Air)
	end
	return NY, maxh
end

-- the roads (world x, z). B = junction on the low hill (~30% up), A = junction on the high hill's west shoulder (~30% up)
RH.B = { 1450, -270 }
RH.A = { 1400, 320 }
RH.ROADS = {
	{ name = "Rich_MainRoad", width = 24, kind = "Mountain", maxGrade = 0.14, through = true, ramp = { flat = 50, len = 75 }, pts = {
		{ 874, -470 }, { 930, -470 }, { 990, -472 }, { 1060, -480 }, { 1180, -505 }, { 1290, -525 }, { 1395, -495 }, { 1460, -410 },
		{ 1450, -270 }, { 1440, -150 }, { 1430, -20 }, { 1405, 120 }, { 1395, 230 }, { 1400, 320 },
		{ 1395, 430 }, { 1410, 540 }, { 1460, 640 }, { 1540, 700 }, { 1640, 700 }, { 1720, 640 }, { 1760, 560 }, { 1770, 500 },
	}, padEnd = 17 },
	{ name = "Rich_BackRoad", width = 24, kind = "Mountain", maxGrade = 0.14, ramp = { flat = 50, len = 75 }, joinEnd = { "Rich_MainRoad", 1400, 320 }, pts = {
		{ 874, -300 }, { 930, -300 }, { 1000, -292 }, { 1060, -245 }, { 1110, -135 }, { 1180, -15 }, { 1260, 100 }, { 1330, 205 }, { 1400, 320 },
	}},
	{ name = "Rich_LowHillDrive", width = 20, kind = "Mountain", maxGrade = 0.16, joinStart = { "Rich_MainRoad", 1450, -270 }, pts = {
		{ 1450, -270 }, { 1400, -200 }, { 1320, -170 }, { 1250, -200 }, { 1235, -270 }, { 1280, -305 },
	}, padEnd = 17, pinEnd = { from = 190, to = 300, y = 49.5, ease = 20 },
		pinStart = { hold = 24, ease = 14, to = 300, y = 49.5 } }, -- Palazzo Bianco's private drive (round 38; gentler start round 39)
	{ name = "Rich_GolfRoad", width = 22, kind = "Mountain", maxGrade = 0.14, joinStart = { "Rich_MainRoad", 1450, -270 }, pts = {
		{ 1450, -270 }, { 1520, -210 }, { 1590, -120 }, { 1650, -30 }, { 1700, 40 }, { 1720, 60 },
	}, padEnd = 19, pinStart = { hold = 18, ease = 16, grade = 0.13 } },
	{ name = "Rich_CrestRoad", width = 22, kind = "Mountain", maxGrade = 0.16, joinStart = { "Rich_MainRoad", 1399, 345 }, pinOld = { hold = 10 }, pts = {
		-- round 43b (creator: the junction was very steep): the crest road now leaves the main road square-on at z 345,
		-- where the main road is gentle, and curves round to its old line by (1450, 250); past there it keeps its old
		-- heights exactly (RH.CREST_OLD), so the suites junction and the Glass Crown gate are unchanged
		{ 1399, 345 }, { 1428, 333 }, { 1442, 298 }, { 1450, 250 }, { 1530, 215 }, { arc = { 1600, 240, 30, -90, 90, 10 } }, { 1540, 272 },
		{ 1490, 300 }, { 1470, 370 }, { 1480, 440 }, { 1530, 500 }, { 1600, 512 }, { 1650, 472 }, { 1658, 425 }, { 1640, 405 },
	}, padEnd = 17,
		-- round 44b (creator: "the road literally goes up almost vertically" into the Glass Crown garage): the last 150
		-- studs climb gently (eased) so the turning circle sits level with the garage floor and front steps (85.8)
		liftEnd = { len = 150, y = 84.1 } },
	{ name = "Rich_SuitesRoad", width = 20, kind = "Mountain", maxGrade = 0.15, joinStart = { "Rich_CrestRoad", 1495, 232 }, pts = {
		{ 1495, 232 }, { 1550, 180 }, { 1620, 160 }, { 1690, 195 }, { 1700, 235 },
	}, padEnd = 17 },
}

local function nearestSample(def, x, z)
	local best, bs = 1e9, nil
	for _, s in ipairs(def.S) do
		local d = (s.pos - V(x, 0, z)).Magnitude
		if d < best then best = d; bs = s end
	end
	return bs, best
end

-- prepare every district road in a private MountainRoads instance
-- the crest road's old line past its first bend (x, z, y), kept when its start moved (round 43b)
RH.CREST_OLD = "1459.9,247.0,39.67;1464.9,244.1,40.19;1470.2,241.5,40.72;1475.5,238.9,41.67;1480.9,236.5,42.62;1486.4,234.1,43.57;1491.8,231.7,44.52;1497.3,229.3,45.47;1502.7,227.0,46.42;1508.2,224.7,47.37;1513.7,222.5,48.32;1519.2,220.4,49.26;1524.8,218.6,50.19;1530.4,217.0,50.72;1536.1,215.8,51.24;1541.8,214.8,51.76;1547.6,214.1,52.70;1553.4,213.5,53.63;1559.2,213.0,54.56;1565.0,212.5,54.98;1570.8,212.1,54.53;1576.6,211.8,54.14;1582.4,211.5,53.81;1588.2,211.4,53.55;1593.8,211.6,53.41;1599.3,212.2,53.77;1604.6,213.3,54.10;1609.6,215.1,54.41;1614.1,217.5,54.72;1618.1,220.7,55.02;1621.4,224.4,55.32;1623.9,228.7,55.62;1625.6,233.4,55.92;1626.4,238.3,56.22;1626.2,243.3,56.52;1625.1,248.2,56.82;1623.2,252.8,57.12;1620.4,256.9,57.42;1616.8,260.5,57.72;1612.7,263.5,58.03;1608.0,265.8,58.34;1602.9,267.6,58.66;1597.6,268.8,58.99;1592.0,269.6,59.50;1586.3,270.1,60.01;1580.6,270.5,60.93;1574.8,270.8,61.86;1569.0,271.1,62.78;1563.3,271.4,63.71;1557.5,271.8,64.63;1551.8,272.5,65.55;1546.2,273.4,66.06;1540.7,274.8,66.57;1535.2,276.5,67.09;1529.9,278.7,67.61;1524.6,281.1,68.13;1519.4,283.8,68.66;1514.3,286.7,69.34;1509.3,289.7,69.87;1504.5,292.8,70.38;1500.1,296.3,70.89;1496.0,300.1,71.22;1492.6,304.3,71.55;1489.6,308.9,71.88;1487.1,314.0,72.22;1485.0,319.2,72.73;1483.1,324.7,73.25;1481.4,330.3,72.82;1479.8,336.0,72.44;1478.2,341.6,72.11;1476.7,347.3,71.85;1475.2,353.0,71.64;1474.0,358.7,71.47;1473.1,364.4,71.35;1472.5,370.2,71.31;1472.3,375.9,71.34;1472.5,381.7,71.43;1472.9,387.5,71.56;1473.5,393.3,71.71;1474.2,399.2,71.88;1475.0,405.0,72.09;1475.9,410.8,72.34;1476.9,416.6,72.64;1478.0,422.3,73.02;1479.3,427.9,73.44;1480.9,433.4,73.85;1483.0,438.6,74.17;1485.5,443.7,74.40;1488.4,448.6,74.60;1491.7,453.3,74.81;1495.2,457.9,75.07;1498.8,462.5,75.40;1502.5,467.0,75.79;1506.3,471.5,76.26;1510.0,475.9,76.80;1513.9,480.3,77.33;1517.7,484.6,77.83;1521.8,488.6,78.31;1526.0,492.3,78.81;1530.6,495.5,79.14;1535.4,498.1,79.48;1540.6,500.3,79.81;1546.0,502.0,80.15;1551.6,503.4,80.58;1557.3,504.5,80.60;1563.1,505.6,80.50;1568.9,506.6,80.34;1574.7,507.4,80.26;1580.4,508.1,80.25;1586.1,508.5,80.27;1591.6,508.4,80.25;1596.9,507.6,80.15;1602.1,506.2,79.98;1607.1,504.1,79.70;1611.9,501.4,79.37;1616.5,498.2,78.94;1621.1,494.9,78.51;1625.7,491.3,78.09;1630.1,487.6,77.70;1634.4,483.8,77.28;1638.5,479.9,76.88;1642.2,475.7,76.54;1645.4,471.3,76.21;1648.1,466.5,75.92;1650.2,461.3,75.78;1651.9,455.9,75.84;1653.1,450.3,75.78;1654.0,444.7,75.77;1654.4,439.1,75.78;1654.2,433.6,75.81;1653.4,428.3,75.84;1651.9,423.3,75.89;1649.6,418.5,75.96;1646.8,413.9,76.05;1643.5,409.4,76.15;1640.0,405.0,76.28"
function RH.roads()
	local mrMod = game.ServerStorage.DevTools.MountainRoads:Clone()
	mrMod.Parent = game.ServerStorage
	local MR = require(mrMod)
	mrMod:Destroy()
	local fakeMT = setmetatable({ hAll = function(x, z) return RH.hBase(x, z, RH._prep) end, ss = ss, sampleDist = function() return 999 end }, {})
	RH._prep = true
	MR.init(fakeMT)
	RH.MR = MR
	RH.PADS = {}
	for _, src in ipairs(RH.ROADS) do
		local d = table.clone(src)
		d.pts = table.clone(src.pts)
		d.tunnels = false
		d.smooth = src.smooth or 120
		if d.joinStart then
			local s = nearestSample(MR.roads[d.joinStart[1]], d.joinStart[2], d.joinStart[3])
			d.pts[1] = { s.pos.X, s.pos.Z }
			d.startY = s.y
		end
		if d.joinEnd then
			local s = nearestSample(MR.roads[d.joinEnd[1]], d.joinEnd[2], d.joinEnd[3])
			d.pts[#d.pts] = { s.pos.X, s.pos.Z }
			d.endY = s.y
		end
		if d.ramp then
			-- starts at a town road on the ground plate (top 0.2): real asphalt pieces, flat, then rising to 3.0
			local F, L = d.ramp.flat, d.ramp.len
			d.startY = 0.2
			d.pin = function(s)
				if s.dist <= F then return 0.2, true end
				if s.dist <= F + L + 14 then return 0.2 + 2.8 * ss(F, F + L, s.dist), true end
				return nil, false
			end
		end
		MR.add(d)
		MR.prepare(MR.roads[d.name])
		if src.pinEnd then
			-- keep the road exactly as built up to `from`, then climb smoothly (eased ends) to `y` at `to`, flat after
			local base = MR.roads[d.name].S
			local bd, by = {}, {}
			for i, s in ipairs(base) do bd[i] = s.dist; by[i] = s.y end
			local function baseAt(dist)
				for i = 2, #bd do if bd[i] >= dist then local t = (dist - bd[i - 1]) / math.max(bd[i] - bd[i - 1], 1e-6); return by[i - 1] + (by[i] - by[i - 1]) * t end end
				return by[#by]
			end
			local P = src.pinEnd
			local y0 = baseAt(P.from)
			local L = P.to - P.from
			local a = math.clamp(P.ease / L, 0.01, 0.45)
			d.pin = function(s)
				if s.dist <= P.from then return baseAt(s.dist), false end
				if s.dist >= P.to then return P.y, false end
				local t = (s.dist - P.from) / L
				local f
				if t < a then f = t * t / (2 * a * (1 - a))
				elseif t < 1 - a then f = (t - a / 2) / (1 - a)
				else f = 1 - (1 - t) * (1 - t) / (2 * a * (1 - a)) end
				return y0 + (P.y - y0) * f, false
			end
			for k = #MR.order, 1, -1 do if MR.order[k] == d.name then table.remove(MR.order, k) end end
			MR.add(d)
			MR.prepare(MR.roads[d.name])
		end
		if src.pinStart then
			-- round 39 (creator: the junction was too steep): level with the road it leaves for `hold` studs (so the
			-- wedge between the two roads is flat), then ease into a climb (or drop) of at most `grade`, meeting the
			-- profile from above as soon as it can; smoothed over +-10 studs so there is no kink where they meet
			local base = MR.roads[d.name].S
			local bd, by = {}, {}
			for i, q in ipairs(base) do bd[i] = q.dist; by[i] = q.y end
			local function baseAt(dist)
				if dist <= bd[1] then return by[1] end
				for i = 2, #bd do if bd[i] >= dist then local t = (dist - bd[i - 1]) / math.max(bd[i] - bd[i - 1], 1e-6); return by[i - 1] + (by[i] - by[i - 1]) * t end end
				return by[#by]
			end
			local P = src.pinStart
			local y0 = d.startY or by[1]
			local sgn = (baseAt(P.hold + 60) >= y0) and 1 or -1
			local function ramp(x)
				if x <= P.hold then return y0 end
				local e = x - P.hold
				local run = (e < P.ease) and (e * e / (2 * P.ease)) or (e - P.ease / 2)
				return y0 + sgn * P.grade * run
			end
			local function target(x)
				if P.to then
					-- one even climb from the junction to (to, y), eased at both ends; the built profile after `to`
					if x >= P.to then return baseAt(x) end
					local L = P.to - P.hold
					local a = math.clamp(P.ease / L, 0.01, 0.45)
					local t = math.max(0, (x - P.hold) / L)
					local f
					if t < a then f = t * t / (2 * a * (1 - a))
					elseif t < 1 - a then f = (t - a / 2) / (1 - a)
					else f = 1 - (1 - t) * (1 - t) / (2 * a * (1 - a)) end
					return y0 + (P.y - y0) * f
				end
				local b, r = baseAt(x), ramp(x)
				if sgn > 0 then return math.min(b, r) else return math.max(b, r) end
			end
			local W = P.to and 0 or (P.smooth or 10)
			local cache = {}
			d.pin = function(q)
				if q.dist <= P.hold then return y0, false end
				local key = math.floor(q.dist * 10 + 0.5)
				if cache[key] then return cache[key], false end
				local sum, n = 0, 0
				for k = -W, W do sum += target(math.max(0, q.dist + k)); n += 1 end
				cache[key] = sum / n
				return cache[key], false
			end
			for k = #MR.order, 1, -1 do if MR.order[k] == d.name then table.remove(MR.order, k) end end
			MR.add(d)
			MR.prepare(MR.roads[d.name])
		end
		if src.pinOld then
			-- level for `hold` studs from the junction, then one eased climb to where the road meets its old line; from
			-- there on the old heights (by position)
			local old = {}
			for _, t in ipairs(string.split(RH.CREST_OLD, ";")) do
				local a = string.split(t, ",")
				table.insert(old, { x = tonumber(a[1]), z = tonumber(a[2]), y = tonumber(a[3]) })
			end
			local function oldAt(x, z)
				local best, bi = 1e9, nil
				for i, o in ipairs(old) do local dd = (o.x - x) ^ 2 + (o.z - z) ^ 2; if dd < best then best = dd; bi = i end end
				if not bi or best > 9 then return nil end
				-- interpolate between the two nearest old samples
				local o = old[bi]
				local nb = old[bi + 1] or old[bi - 1]
				if nb then
					local ax, az = nb.x - o.x, nb.z - o.z
					local L2 = ax * ax + az * az
					if L2 > 1e-6 then
						local t = math.clamp(((x - o.x) * ax + (z - o.z) * az) / L2, 0, 1)
						return o.y + (nb.y - o.y) * t
					end
				end
				return o.y
			end
			local base = MR.roads[d.name].S
			local y0 = d.startY or base[1].y
			local dK, yK
			for _, q in ipairs(base) do
				if q.dist > 40 then
					local y = oldAt(q.pos.X, q.pos.Z)
					if y then dK = q.dist; yK = y; break end
				end
			end
			local P = src.pinOld
			RH.crestJoin = { dK = dK, yK = yK, y0 = y0 }
			if dK then
				local L = dK - P.hold
				local a = math.clamp((P.ease or 14) / L, 0.01, 0.45)
				local LE = src.liftEnd
				local Ltot = base[#base].dist
				local yEndBase = oldAt(base[#base].pos.X, base[#base].pos.Z) or base[#base].y
				local function lift(dist, y)
					if not LE then return y end
					local s0 = Ltot - LE.len
					if dist <= s0 then return y end
					local t = math.clamp((dist - s0) / LE.len, 0, 1)
					return y + (LE.y - yEndBase) * t * t * (3 - 2 * t)
				end
				d.pin = function(q)
					if q.dist <= P.hold then return y0, false end
					if q.dist >= dK then return lift(q.dist, oldAt(q.pos.X, q.pos.Z) or yK), false end
					local t = (q.dist - P.hold) / L
					local f
					if t < a then f = t * t / (2 * a * (1 - a))
					elseif t < 1 - a then f = (t - a / 2) / (1 - a)
					else f = 1 - (1 - t) * (1 - t) / (2 * a * (1 - a)) end
					return y0 + (yK - y0) * f, false
				end
				for k = #MR.order, 1, -1 do if MR.order[k] == d.name then table.remove(MR.order, k) end end
				MR.add(d)
				MR.prepare(MR.roads[d.name])
			end
		end
		local def = MR.roads[d.name]
		if src.padEnd then
			local e = def.S[#def.S]
			table.insert(RH.PADS, { x = e.pos.X + e.tan.X * 6, z = e.pos.Z + e.tan.Z * 6, y = e.y, r = src.padEnd, road = d.name })
		end
	end
	MR.index()
	RH._prep = false
	return MR
end

-- report per road: length, height range, max grade, deepest cut / highest fill (against the natural land)
function RH.report()
	local out = {}
	for _, name in ipairs(RH.MR.order) do
		local def = RH.MR.roads[name]
		local S = def.S
		local mg, mc, mf, y0, y1 = 0, 0, 0, 1e9, -1e9
		for i, s in ipairs(S) do
			if i > 1 then
				local ds = S[i].dist - S[i - 1].dist
				if ds > 0.5 then mg = math.max(mg, math.abs(S[i].y - S[i - 1].y) / ds) end
			end
			local g = RH.hNat(s.pos.X, s.pos.Z) + 2 -- terrain surface
			mc = math.max(mc, g - s.y); mf = math.max(mf, s.y - g)
			y0 = math.min(y0, s.y); y1 = math.max(y1, s.y)
		end
		out[#out + 1] = string.format("%s len %d y %.1f..%.1f maxGrade %.0f%% cut %.0f fill %.0f", name, def.length, y0, y1, mg * 100, mc, mf)
	end
	return table.concat(out, "\n")
end

-- markings (same as the city roads: white centre dashes 0.5 x 6 every 12, white edge lines 0.4 wide 1 stud in from the
-- edge, give-way dashes 2.4 x 0.6) + the posh finish: light stone kerbs and black lamp posts with warm lanterns
RH.WHITE = Color3.fromRGB(240, 240, 240)
RH.KERB = Color3.fromRGB(222, 216, 202)
RH.LAMP = Color3.fromRGB(28, 28, 30)
local function mk(name, size, cf, color, mat, parent, collide)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = mat
	p.Anchored = true; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if not collide then p.CanCollide = false; p.CanTouch = false; p.CanQuery = false end
	p.CastShadow = collide and true or false
	p.Parent = parent
	return p
end
RH.mk = mk

function RH.decorate(only) -- only: optional { [roadName] = true } to redo just those roads
	local MR = RH.MR
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	local inc = { workspace.Terrain }
	for _, name in ipairs(MR.order) do inc[#inc + 1] = MR.roads[name].model end
	rp.FilterDescendantsInstances = inc
	local function surf(p, fallback)
		local r = workspace:Raycast(V(p.X, fallback + 12, p.Z), V(0, -30, 0), rp)
		return r and r.Position.Y or fallback
	end
	local counts = { lines = 0, kerbs = 0, lamps = 0, giveway = 0 }
	for _, name in ipairs(MR.order) do
		if only and not only[name] then continue end
		local def = MR.roads[name]
		local S, mdl = def.S, def.model
		for _, f in ipairs({ "Markings", "Kerbs", "Lamps" }) do local o = mdl:FindFirstChild(f); if o then o:Destroy() end end
		local fM = Instance.new("Model"); fM.Name = "Markings"; fM.Parent = mdl
		local fK = Instance.new("Model"); fK.Name = "Kerbs"; fK.Parent = mdl
		local fL = Instance.new("Model"); fL.Name = "Lamps"; fL.Parent = mdl
		local n = #S
		-- junction zones: samples where another road's surface is close (no lines / kerbs there)
		local zone = table.create(n, false)
		for i, s in ipairs(S) do
			for _, r in ipairs(MR.near(s.pos.X, s.pos.Z)) do
				if r.def ~= def and r.d < r.hw + def.width / 2 + 4 then zone[i] = true end
			end
			for _, p in ipairs(RH.PADS) do
				if math.sqrt((s.pos.X - p.x) ^ 2 + (s.pos.Z - p.z) ^ 2) < p.r - 2 and p.road == name and s.dist > def.length - 30 then zone[i] = true end
			end
		end
		-- the first studs of a road that starts at a town road (the town road's own lines run across there)
		local nrm = function(s) return s.tan:Cross(Vector3.yAxis) * -1 end -- (points to the left of the direction of travel... sign checked below)
		local function edgeRun(off, nameP, width, color, mat, height, parent, collide, extraDown)
			local i = 1
			while i < n do
				if zone[i] or zone[i + 1] then i += 1; continue end
				local step = (S[i].radius > 150 and i + 2 <= n and not zone[i + 2]) and 2 or 1
				local j = math.min(n, i + step)
				local a, b = S[i], S[j]
				local pa = a.pos + nrm(a) * off * ((a.w or def.width) / def.width)
				local pb = b.pos + nrm(b) * off * ((b.w or def.width) / def.width)
				local ya = surf(pa, a.y); local yb = surf(pb, b.y)
				local ym = surf((pa + pb) / 2, (a.y + b.y) / 2)
				local A = V(pa.X, ya, pa.Z); local B = V(pb.X, yb, pb.Z)
				local mid = (A + B) / 2
				if ym > mid.Y then A += V(0, ym - mid.Y, 0); B += V(0, ym - mid.Y, 0) end
				local len = (B - A).Magnitude
				if len > 0.2 then
					local cf = CFrame.lookAt(A, B) * CFrame.new(0, height / 2 - (extraDown or 0) / 2, -len / 2)
					mk(nameP, V(width, height + (extraDown or 0), len + (collide and 0.3 or 0.12)), cf, color, mat, parent, collide)
				end
				i = j
			end
		end
		local hw = def.width / 2
		-- edge lines (1 in from each edge), like the city
		for _, sgn in ipairs({ -1, 1 }) do
			edgeRun(sgn * (hw - 1), sgn < 0 and "EdgeLine_L" or "EdgeLine_R", 0.4, RH.WHITE, M.SmoothPlastic, 0.06, fM, false, 0)
		end
		-- kerbs just outside the edge: light stone, 0.45 above the road, reaching into the ground
		for _, sgn in ipairs({ -1, 1 }) do
			edgeRun(sgn * (hw + 0.45), "Kerb", 0.9, RH.KERB, M.Limestone, 0.45, fK, true, 1.6)
		end
		counts.kerbs += #fK:GetChildren()
		-- centre dashes every 12 (6 long)
		local d = 9
		local k = 1
		while d < def.length - 3 do
			while k < n - 1 and S[k + 1].dist < d do k += 1 end
			local a, b = S[k], S[k + 1]
			local t = (b.dist > a.dist) and math.clamp((d - a.dist) / (b.dist - a.dist), 0, 1) or 0
			if not zone[k] and not zone[k + 1] then
				local p = a.pos:Lerp(b.pos, t)
				local tan = a.tan:Lerp(b.tan, t).Unit
				local y0 = surf(p - tan * 3, a.y); local y1 = surf(p + tan * 3, b.y); local yc = surf(p, (a.y + b.y) / 2)
				local A = V(p.X, y0, p.Z) - tan * 3; local B = V(p.X, y1, p.Z) + tan * 3
				local lift = math.max(0, yc - (y0 + y1) / 2)
				mk("CentreDash", V(0.5, 0.06, 6), CFrame.lookAt(A, B) * CFrame.new(0, 0.03 + lift, -3), RH.WHITE, M.SmoothPlastic, fM, false)
			end
			d += 12
		end
		counts.lines += #fM:GetChildren()
		-- lamp posts every ~46 studs, alternating sides, only where the ground beside the road is near road height
		local side = 1
		local lastD = -1e9
		for i, s in ipairs(S) do
			if not zone[i] and s.dist - lastD >= 46 and s.dist > 20 and s.dist < def.length - 15 then
				for _, sgn in ipairs({ side, -side }) do
					local p = s.pos + nrm(s) * sgn * (hw + 2.6)
					local g = workspace:Raycast(V(p.X, s.y + 15, p.Z), V(0, -40, 0), rp)
					if g and math.abs(g.Position.Y - s.y) < 2.5 and g.Instance == workspace.Terrain then
						local base = V(p.X, g.Position.Y, p.Z)
						local lm = Instance.new("Model"); lm.Name = "LampPost"
						local face = CFrame.lookAt(base, base - nrm(s) * sgn) -- faces the road
						mk("Base", V(1.3, 1.6, 1.3), face * CFrame.new(0, 0.5, 0), RH.LAMP, M.Metal, lm, true)
						mk("BaseRing", V(1.0, 0.3, 1.0), face * CFrame.new(0, 1.45, 0), RH.LAMP, M.Metal, lm, true)
						mk("Pole", V(0.45, 12, 0.45), face * CFrame.new(0, 7.4, 0), RH.LAMP, M.Metal, lm, true)
						mk("Collar", V(0.7, 0.3, 0.7), face * CFrame.new(0, 13.3, 0), RH.LAMP, M.Metal, lm, false)
						mk("Arm", V(0.25, 0.25, 2.6), face * CFrame.new(0, 13.9, -1.2), RH.LAMP, M.Metal, lm, false)
						mk("ArmScroll", V(0.2, 1.2, 0.2), face * CFrame.new(0, 13.4, -0.5) * CFrame.Angles(math.rad(35), 0, 0), RH.LAMP, M.Metal, lm, false)
						local lan = face * CFrame.new(0, 12.9, -2.4)
						mk("LanternTop", V(1.5, 0.3, 1.5), lan * CFrame.new(0, 1.0, 0), RH.LAMP, M.Metal, lm, false)
						mk("LanternCap", V(0.9, 0.35, 0.9), lan * CFrame.new(0, 1.3, 0), RH.LAMP, M.Metal, lm, false)
						mk("Finial", V(0.2, 0.5, 0.2), lan * CFrame.new(0, 1.7, 0), RH.LAMP, M.Metal, lm, false)
						local glass = mk("Lantern", V(1.1, 1.6, 1.1), lan, Color3.fromRGB(255, 226, 170), M.Neon, lm, false)
						mk("LanternBase", V(1.3, 0.25, 1.3), lan * CFrame.new(0, -0.9, 0), RH.LAMP, M.Metal, lm, false)
						for _, c in ipairs({ { 0.6, 0.6 }, { -0.6, 0.6 }, { 0.6, -0.6 }, { -0.6, -0.6 } }) do
							mk("LanternFrame", V(0.12, 1.7, 0.12), lan * CFrame.new(c[1], 0, c[2]), RH.LAMP, M.Metal, lm, false)
						end
						-- (no PointLight: the game has no night, and in daylight the light showed as bright patches on the grass)
						lm.Parent = fL
						counts.lamps += 1
						lastD = s.dist
						side = -sgn
						break
					end
				end
			end
		end
		-- give-way lines where this road joins another (city style), across the lane that leads into the junction
		local function giveWay(i, outward)
			local s = S[i]
			local dir = outward and s.tan or -s.tan -- direction of the cars that must give way
			local left = Vector3.yAxis:Cross(dir) -- (keep left)
			for _, row in ipairs({ 0, 1.6 }) do
				for q = 0, 3 do
					local p = s.pos + dir * row + left * (1.5 + q * 3 * (hw - 1) / 9)
					local y = surf(p, s.y)
					mk("GiveWay", V(2.4, 0.06, 0.6), CFrame.lookAt(V(p.X, y + 0.03, p.Z), V(p.X, y + 0.03, p.Z) + left), RH.WHITE, M.SmoothPlastic, fM, false)
					counts.giveway += 1
				end
			end
		end
		local src0
		for _, r in ipairs(RH.ROADS) do if r.name == name then src0 = r end end
		if src0.joinStart then
			local i = 1
			while i < n and zone[i] do i += 1 end
			giveWay(i, false)
		end
		if src0.joinEnd then
			local i = n
			while i > 1 and zone[i] do i -= 1 end
			giveWay(i, true)
		end
		task.wait()
	end
	return counts
end
-- after RH.roads() and the terrain: decks, press (branches first, through roads last), pads, ramp joins, walls
function RH.finish()
	local MR = RH.MR
	local T = workspace.Terrain
	for _, name in ipairs(MR.order) do
		local m = MR.buildDeck(name)
		m:SetAttribute("RichDistrict", true)
		task.wait()
	end
	for _, name in ipairs(MR.order) do if not MR.roads[name].through then MR.pressRoad(name); task.wait() end end
	MR.pressRoad("Rich_CrestRoad") -- the suites road joins it
	for _, name in ipairs(MR.order) do if MR.roads[name].through then MR.pressRoad(name); task.wait() end end
	for _, p in ipairs(RH.PADS) do
		T:FillCylinder(CFrame.new(p.x, p.y + 4.5, p.z), 9, p.r, Enum.Material.Air)
		T:FillCylinder(CFrame.new(p.x, p.y - 5, p.z), 6, p.r, Enum.Material.Asphalt)
	end
	-- where the real ramp pieces meet the terrain road: terrain asphalt just under the last pieces (no lip)
	for _, src in ipairs(RH.ROADS) do
		if src.ramp then
			local def = MR.roads[src.name]
			local F, L = src.ramp.flat, src.ramp.len
			for _, s in ipairs(def.S) do
				if s.dist >= F + L - 12 and s.dist <= F + L + 16 then
					local p = V(s.pos.X, s.y, s.pos.Z)
					T:FillBlock(CFrame.lookAt(p, p + s.tan) * CFrame.new(0, -5.1, 0), V(def.width + 2, 6, 6), M.Asphalt)
				end
			end
		end
	end
	local wc = 0
	for _, name in ipairs(MR.order) do
		wc += MR.buildWalls(name)
		local w = MR.roads[name].model:FindFirstChild("Walls")
		if w then for _, p in ipairs(w:GetChildren()) do
			if p.Name == "Wall" then p.Color = Color3.fromRGB(196, 178, 146); p.Material = M.Sandstone
			elseif p.Name == "WallTop" then p.Color = Color3.fromRGB(226, 216, 196); p.Material = M.Limestone end
		end end
		task.wait()
	end
	-- ramp pieces (real asphalt near the ground plate): reach down to the plate so nothing floats
	for _, name in ipairs(MR.order) do
		for _, p in ipairs(MR.roads[name].model:GetChildren()) do
			if p:IsA("BasePart") and p.Name:match("^Seg_") and p.Transparency == 0 then
				local top = p.Position.Y + p.Size.Y / 2
				if top > 0.5 then
					local extra = top - 0.2
					p.Size = p.Size + V(0, extra, 0)
					p.CFrame = p.CFrame * CFrame.new(0, -extra / 2, 0)
				end
			end
		end
	end
	return wc
end

function RH.writeAll()
	for _, cz in ipairs(RH.CHUNKS_Z) do
		for _, cx in ipairs(RH.CHUNKS_X) do RH.writeChunk(cx, cz, 256); task.wait() end
	end
end

-- city-style give-way lines where the district roads meet Country Road East (run after RH.decorate)
-- (one-off, already done 2026-11-14: Country Road East's east edge line was cut at the two mouths; old line in
--  ServerStorage.RichDistrictBackup)
function RH.townMouths()
	local MR = RH.MR
	for _, src in ipairs(RH.ROADS) do
		if src.ramp then
			local def = MR.roads[src.name]
			local s = def.S[1]
			local dir = -s.tan
			local left = Vector3.yAxis:Cross(dir)
			local hw = def.width / 2
			local base = V(876.5, 0, s.pos.Z)
			for _, row in ipairs({ 0, 1.6 }) do
				for q = 0, 3 do
					local p = base - dir * row + left * (1.5 + q * 3 * (hw - 1) / 9)
					RH.mk("GiveWay", V(2.4, 0.06, 0.6), CFrame.lookAt(V(p.X, 0.23, p.Z), V(p.X, 0.23, p.Z) + left), RH.WHITE, M.SmoothPlastic, def.model.Markings, false)
				end
			end
		end
	end
end

-- minimap / GPS pieces (ReplicatedStorage.MiniMapRoads.Mountains.<road>), flat copies of the guides + the turning circles
function RH.minimap()
	local MR = RH.MR
	local mt = game.ReplicatedStorage.MiniMapRoads.Mountains
	local ref = mt.J3Road_Ashfell:FindFirstChildWhichIsA("BasePart")
	for _, name in ipairs(MR.order) do
		local old = mt:FindFirstChild(name); if old then old:Destroy() end
		local f = Instance.new("Folder"); f.Name = name
		for _, seg in ipairs(MR.roads[name].model:GetChildren()) do
			if seg:IsA("BasePart") and seg.Name:match("^Seg_") then
				local a = seg.CFrame * CFrame.new(0, 0, seg.Size.Z / 2)
				local b = seg.CFrame * CFrame.new(0, 0, -seg.Size.Z / 2)
				local A, B = V(a.X, 0.18, a.Z), V(b.X, 0.18, b.Z)
				local len = (B - A).Magnitude
				if len > 0.1 then
					local p = ref:Clone()
					p.Size = V(seg.Size.X, 1, len)
					p.CFrame = CFrame.lookAt(A, B) * CFrame.new(0, 0, -len / 2)
					p.Parent = f
				end
			end
		end
		for _, pad in ipairs(RH.PADS) do
			if pad.road == name then
				local p = ref:Clone()
				p.Shape = Enum.PartType.Cylinder
				p.Size = V(1, pad.r * 2, pad.r * 2)
				p.CFrame = CFrame.new(pad.x, 0.18, pad.z) * CFrame.Angles(0, 0, math.rad(90))
				p.Parent = f
			end
		end
		f.Parent = mt
	end
end
-- round 38: redo only the Palazzo Bianco area (its 3 sites + the drive's new climbing end) without touching anything
-- else: the 4 terrain chunks round the low hill top, the drive rebuilt (deck, press, walls, markings, lamps, minimap
-- piece), roads crossing those chunks re-pressed, the drive's turning circle re-cut. Needs RH.buildHwGrid() first.
function RH.rebuildPalazzoArea()
	local MR = RH.roads()
	local T = workspace.Terrain
	local NAME = "Rich_LowHillDrive"
	_G.RHStatus = "palazzo terrain"
	for _, c in ipairs({ { 1120, -640 }, { 1376, -640 }, { 1120, -384 }, { 1376, -384 } }) do RH.writeChunk(c[1], c[2], 256); task.wait() end
	_G.RHStatus = "palazzo drive"
	local m = MR.buildDeck(NAME)
	m:SetAttribute("RichDistrict", true)
	-- round 39: the golf road's start was eased too (gentler junction), so its pieces are rebuilt as well
	local GOLF = "Rich_GolfRoad"
	local gm = MR.buildDeck(GOLF)
	gm:SetAttribute("RichDistrict", true)
	-- the other built roads keep their models; MR needs them for presses / decorate
	for _, name in ipairs(MR.order) do
		if name ~= NAME and name ~= GOLF then MR.roads[name].model = workspace.Roads.Mountains:FindFirstChild(name) end
	end
	MR.pressRoad(NAME); task.wait()
	MR.pressRoad("Rich_GolfRoad"); task.wait()
	MR.pressRoad("Rich_MainRoad"); task.wait()
	for _, p in ipairs(RH.PADS) do
		if p.road == NAME then
			T:FillCylinder(CFrame.new(p.x, p.y + 4.5, p.z), 9, p.r, Enum.Material.Air)
			T:FillCylinder(CFrame.new(p.x, p.y - 5, p.z), 6, p.r, Enum.Material.Asphalt)
		end
	end
	for _, nm in ipairs({ NAME, GOLF }) do
		MR.buildWalls(nm)
		local w = MR.roads[nm].model:FindFirstChild("Walls")
		if w then for _, p in ipairs(w:GetChildren()) do
			if p.Name == "Wall" then p.Color = Color3.fromRGB(196, 178, 146); p.Material = M.Sandstone
			elseif p.Name == "WallTop" then p.Color = Color3.fromRGB(226, 216, 196); p.Material = M.Limestone end
		end end
	end
	_G.RHStatus = "palazzo markings"
	RH.decorate({ [NAME] = true, [GOLF] = true })
	-- minimap piece for the drive only
	local mt = game.ReplicatedStorage.MiniMapRoads.Mountains
	local ref = mt.J3Road_Ashfell:FindFirstChildWhichIsA("BasePart")
	local old = mt:FindFirstChild(NAME); if old then old:Destroy() end
	local f = Instance.new("Folder"); f.Name = NAME
	for _, seg in ipairs(m:GetChildren()) do
		if seg:IsA("BasePart") and seg.Name:match("^Seg_") then
			local a = seg.CFrame * CFrame.new(0, 0, seg.Size.Z / 2)
			local b = seg.CFrame * CFrame.new(0, 0, -seg.Size.Z / 2)
			local A, B = V(a.X, 0.18, a.Z), V(b.X, 0.18, b.Z)
			local len = (B - A).Magnitude
			if len > 0.1 then
				local p = ref:Clone(); p.Size = V(seg.Size.X, 1, len); p.CFrame = CFrame.lookAt(A, B) * CFrame.new(0, 0, -len / 2); p.Parent = f
			end
		end
	end
	for _, pad in ipairs(RH.PADS) do
		if pad.road == NAME then
			local p = ref:Clone(); p.Shape = Enum.PartType.Cylinder; p.Size = V(1, pad.r * 2, pad.r * 2)
			p.CFrame = CFrame.new(pad.x, 0.18, pad.z) * CFrame.Angles(0, 0, math.rad(90)); p.Parent = f
		end
	end
	f.Parent = mt
	_G.RHStatus = "palazzo done"
	return m
end

-- everything from scratch
function RH.buildAll()
	_G.RHStatus = "highway grid"
	RH.buildHwGrid()
	_G.RHStatus = "roads"
	RH.roads()
	_G.RHStatus = "terrain"
	RH.writeAll()
	_G.RHStatus = "finish"
	local wc = RH.finish()
	_G.RHStatus = "markings"
	RH.decorate()
	RH.townMouths()
	RH.minimap()
	_G.RHStatus = "done (walls " .. wc .. ") - then rebuild the lane map (RoadGraphBuilder)"
end

return RH
