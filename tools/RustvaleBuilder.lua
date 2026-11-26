-- RustvaleBuilder (RV): the run-down stunt district north-east of the spawn (creator 25 Nov 2026, plan
-- claude/yards-district-plan.md v3). Two areas the creator marked with red lines: A inside the North Loop (east side)
-- and B outside it, between the highway and the eastern edge mountains. 5 hills (two pairs joined by ridges), an
-- old quarry, rough bumpy ground between, all terrain on top of the flat ground plates (like Highcrest / RichHills).
-- Terrain is only ever ADDED where there was original terrain (Highcrest's hills, the edge mountains): those columns
-- are merged voxel by voxel, so they are never lowered. Elsewhere a rebuild replaces our own terrain.
-- Use: RV = require(clone); RV.buildMasks(); RV.roads(); RV.writeAll(); RV.finish() ...
local RV = {}
local V = Vector3.new
local M = Enum.Material
local T = workspace.Terrain

local function ss(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
RV.ss = ss

-- the creator's red lines (projected from their Studio camera, 25 Nov)
RV.POLY = {
	A = { {2490,-3692},{2531,-4025},{2399,-4401},{2045,-4563},{1546,-4374},{1188,-4101},{938,-3762},{800,-3415},{784,-2987},{861,-2666},{934,-2356},{939,-2035},{914,-1793},{940,-1570},{1012,-1317},{1145,-1038},{1348,-1014},{1573,-1026},{1784,-901},{1959,-670},{2121,-354},{2259,-32},{2380,153},{2580,163},{2743,37},{2837,-156},{2755,-545},{2643,-942},{2553,-1365},{2485,-1823},{2361,-2272},{2206,-2715},{2177,-2989},{2325,-3322} },
	B = { {3139,-3997},{3408,-3540},{3616,-3248},{3653,-2854},{3614,-2318},{3676,-1641},{3793,-1159},{3755,-644},{3712,-166},{3739,270},{3715,645},{3754,916},{3746,1108},{3532,1121},{3098,983},{2882,849},{2714,656},{2599,431},{2724,349},{2865,223},{3036,5},{3081,-208},{2971,-610},{2855,-1026},{2769,-1472},{2647,-1923},{2521,-2391},{2468,-2882},{2614,-3268} },
}
-- mask grid (8 studs) over both areas
RV.X0, RV.Z0, RV.X1, RV.Z1 = 640, -4736, 3968, 1280
RV.G = 8

-- hills: x, z, height, radii; lump = how wobbly the outline is
RV.HILLS = {
	{ name = "Hill1", x = 1450, z = -3650, H = 78, rx = 350, rz = 380, seed = 2.1, lump = 0.12, plateau = 0.28 }, -- flat top: the road + mega ramp start
	{ name = "Hill2", x = 1950, z = -3050, H = 55, rx = 240, rz = 250, seed = 5.3, lump = 0.16 },
	{ name = "Hill3", x = 1250, z = -2350, H = 30, rx = 200, rz = 190, seed = 8.7, lump = 0.3 },
	{ name = "Hill4", x = 2150, z = -2580, H = 40, rx = 190, rz = 200, seed = 3.9, lump = 0.16 },
	{ name = "Hill5", x = 2660, z = -2640, H = 50, rx = 210, rz = 240, seed = 6.6, lump = 0.18 },
}
-- ridges joining hills (a saddle you can drive along); the second climbs into the edge mountains
RV.RIDGES = {
	{ ax = 1450, az = -3650, bx = 1950, bz = -3050, H = 36, w = 95, cut = true },
	{ ax = 2660, az = -2640, bx = 3440, bz = -2520, H = 46, w = 110, keepEnd = true },
}
-- the old quarry cut into Hill 3's south-east flank (flat floor, steep walls, a way in from the east)
RV.QUARRY = { x = 1330, z = -2470, r = 72, floor = 3.5, wall = 1.7, inX = 1, inZ = 0.15, inW = 18 }
RV.PLINTH = 1.2 -- terrain draws ~2 above the given height: the district ground sits ~3 above the plate

---------------------------------------------------------------- masks
local function insideDist(poly, x, z)
	local c = false
	local j = #poly
	local best = 1e9
	for i = 1, #poly do
		local xi, zi, xj, zj = poly[i][1], poly[i][2], poly[j][1], poly[j][2]
		if ((zi > z) ~= (zj > z)) and (x < (xj - xi) * (z - zi) / (zj - zi) + xi) then c = not c end
		local vx, vz = xi - xj, zi - zj
		local L = vx * vx + vz * vz
		local t = L > 0 and math.clamp(((x - xj) * vx + (z - zj) * vz) / L, 0, 1) or 0
		local dx, dz = x - (xj + vx * t), z - (zj + vz * t)
		local d = dx * dx + dz * dz
		if d < best then best = d end
		j = i
	end
	return c and math.sqrt(best) or -math.sqrt(best)
end
RV.insideDist = insideDist

function RV.buildMasks()
	local G = RV.G
	local nx, nz = math.floor((RV.X1 - RV.X0) / G) + 1, math.floor((RV.Z1 - RV.Z0) / G) + 1
	RV.nx, RV.nz = nx, nz
	-- 1) distance inside the marked areas (<= 0 outside)
	local pin = table.create(nx * nz, -1)
	for k = 0, nz - 1 do
		local z = RV.Z0 + k * G
		for i = 0, nx - 1 do
			local x = RV.X0 + i * G
			local a = insideDist(RV.POLY.A, x, z)
			local b = insideDist(RV.POLY.B, x, z)
			pin[k * nx + i + 1] = math.max(a, b)
		end
		if k % 8 == 0 then task.wait() end
	end
	RV.pin = pin
	-- 2) distance to the highway (deck pieces), up to 220
	local hw = table.create(nx * nz, 999)
	local pts = {}
	for _, p in ipairs(workspace.Roads.Highway:GetDescendants()) do
		if p:IsA("BasePart") and (p.Size.X >= 8 or p.Size.Z >= 8) and p.Size.Y <= 4 then
			local pos = p.Position
			if pos.X > RV.X0 - 300 and pos.X < RV.X1 + 300 and pos.Z > RV.Z0 - 300 and pos.Z < RV.Z1 + 300 and pos.Y < 60 then
				local sx, sz = p.Size.X, p.Size.Z
				for lx = -sx / 2, sx / 2 + 0.01, math.max(4, sx / math.ceil(sx / 8)) do
					for lz = -sz / 2, sz / 2 + 0.01, math.max(4, sz / math.ceil(sz / 8)) do
						pts[#pts + 1] = p.CFrame:PointToWorldSpace(V(lx, 0, lz))
					end
				end
			end
		end
	end
	local R = 220
	local rc = math.ceil(R / G)
	for n, w in ipairs(pts) do
		local ci, ck = math.floor((w.X - RV.X0) / G + 0.5), math.floor((w.Z - RV.Z0) / G + 0.5)
		for i = math.max(0, ci - rc), math.min(nx - 1, ci + rc) do
			local gx = RV.X0 + i * G
			for k = math.max(0, ck - rc), math.min(nz - 1, ck + rc) do
				local gz = RV.Z0 + k * G
				local d = math.sqrt((gx - w.X) ^ 2 + (gz - w.Z) ^ 2)
				local idx = k * nx + i + 1
				if d < hw[idx] then hw[idx] = d end
			end
		end
		if n % 300 == 0 then task.wait() end
	end
	RV.hw = hw
	-- 3) where there was terrain before Rustvale (Highcrest, edge mountains): kept in ServerStorage so a later
	--    rebuild still knows which columns were there first (16-stud grid, only the columns that had terrain)
	RV.loadOrig()
	return #pts
end
local function grid(t, x, z, def)
	local i = math.floor((x - RV.X0) / RV.G + 0.5)
	local k = math.floor((z - RV.Z0) / RV.G + 0.5)
	if i < 0 or k < 0 or i >= RV.nx or k >= RV.nz then return def end
	return t[k * RV.nx + i + 1]
end
function RV.hwDist(x, z) return RV.hw and grid(RV.hw, x, z, 999) or 999 end
function RV.inDist(x, z) return RV.pin and grid(RV.pin, x, z, -1) or -1 end

-- original terrain (before Rustvale): 16-stud cells that had terrain, kept as a string in ServerStorage
RV.OG = 16
function RV.loadOrig()
	local sv = game.ServerStorage:FindFirstChild("RustvaleOrigTerrain")
	local set = {}
	if sv then
		for key in string.gmatch(sv.Value, "[^;]+") do set[key] = true end
		RV.orig = set
		return "loaded"
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { T }
	local keys = {}
	local n = 0
	for x = RV.X0, RV.X1, RV.OG do
		for z = RV.Z0, RV.Z1, RV.OG do
			-- any terrain in the 16x16 cell (corners + centre)
			for _, o in ipairs({ { 2, 2 }, { 14, 2 }, { 2, 14 }, { 14, 14 }, { 8, 8 } }) do
				local h = workspace:Raycast(V(x + o[1], 1200, z + o[2]), V(0, -1300, 0), rp)
				if h then
					local key = math.floor(x / RV.OG) .. "," .. math.floor(z / RV.OG)
					set[key] = true
					keys[#keys + 1] = key
					break
				end
			end
		end
		n += 1
		if n % 4 == 0 then task.wait() end
	end
	sv = Instance.new("StringValue")
	sv.Name = "RustvaleOrigTerrain"
	sv.Value = table.concat(keys, ";")
	sv.Parent = game.ServerStorage
	RV.orig = set
	return "scanned " .. #keys
end
function RV.hadTerrain(x, z)
	if not RV.orig then return false end
	-- this cell or a neighbour (so the edges of old terrain are merged too)
	local cx, cz = math.floor(x / RV.OG), math.floor(z / RV.OG)
	for a = -1, 1 do for b = -1, 1 do if RV.orig[(cx + a) .. "," .. (cz + b)] then return true end end end
	return false
end

---------------------------------------------------------------- the land
local function prof(d)
	if d >= 1 then return 0 end
	return (1 - d ^ 1.6) ^ 2.2
end
local function hillD(H, x, z)
	local dx, dz = (x - H.x) / H.rx, (z - H.z) / H.rz
	local a = math.atan2(dz, dx)
	local r = 1 + H.lump * math.noise(math.cos(a) * 1.4 + H.seed, math.sin(a) * 1.4, H.seed * 2)
		+ H.lump * 0.45 * math.noise(math.cos(a) * 4 + H.seed, math.sin(a) * 4, 3.3)
	return math.sqrt(dx * dx + dz * dz) / r
end
local function ridge(R, x, z)
	local dx, dz = R.bx - R.ax, R.bz - R.az
	local t = math.clamp(((x - R.ax) * dx + (z - R.az) * dz) / (dx * dx + dz * dz), 0, 1)
	local pd = math.sqrt((x - (R.ax + dx * t)) ^ 2 + (z - (R.az + dz * t)) ^ 2)
	-- a slightly wandering crest
	local wob = 1 + 0.25 * math.noise(t * 3, R.ax / 500, 4.4)
	-- (the ends fade inside the hills; keepEnd: the far end runs on into the edge mountains)
	return R.H * wob * math.exp(-(pd / R.w) ^ 2) * ss(0.02, 0.25, t) * (R.keepEnd and 1 or (1 - ss(0.75, 0.98, t)))
end

function RV.fade(x, z)
	local n1 = math.noise(x / 60, z / 60, 7.7) * 25
	local n2 = math.noise(x / 45, z / 45, 3.1) * 22
	return ss(40 + n2, 150 + n2, RV.hwDist(x, z)) * ss(0, 140 + n1, RV.inDist(x, z))
end

-- (creator 25 Nov 20:56: the edge of the terrain was a little step up from the flat ground.) Terrain draws its surface
-- ~2 above the height it's given, so at the edges the height now goes on down to -2.3: the surface slides smoothly
-- under the ground plate (top 0) instead of stopping 2 studs up.
RV.SINK = -2.3
function RV.hNat(x, z)
	local f = RV.fade(x, z)
	if f <= 0 then return RV.SINK end
	local hill = 0
	for _, H in ipairs(RV.HILLS) do
		local d = hillD(H, x, z)
		if H.plateau then d = math.max(0, (d - H.plateau) / (1 - H.plateau)) end
		local h = H.H * prof(d)
		if h > hill then hill = h end
	end
	for _, R in ipairs(RV.RIDGES) do
		local h = ridge(R, x, z)
		if h > hill then hill = h end
	end
	-- rough, gently bumpy ground between the hills
	local rough = 2.5 + 3.2 * math.noise(x / 130, z / 130, 1.3) + 1.6 * math.noise(x / 52, z / 52, 7.1) + 0.6 * math.noise(x / 17, z / 17, 2.9)
	rough = math.max(rough, 0)
	local w = math.clamp(hill / 25, 0, 1)
	-- (no bumps on Hill 1's flat top)
	local H1 = RV.HILLS[1]
	local d1 = math.sqrt(((x - H1.x) / H1.rx) ^ 2 + ((z - H1.z) / H1.rz) ^ 2)
	w *= ss(H1.plateau * 0.8, H1.plateau * 1.4, d1)
	local bump = 5 * math.noise(x / 95, z / 95, 8.1) + 2.5 * math.noise(x / 38, z / 38, 2.2)
	local h = math.max(hill + bump * w, rough)
	-- the quarry
	local Q = RV.QUARRY
	local qd = math.sqrt((x - Q.x) ^ 2 + (z - Q.z) ^ 2)
	if qd < Q.r + 60 then
		local cut = Q.floor + math.max(0, qd - Q.r) * Q.wall
		-- the way in: a gentle ramp out to the east
		local ix, iz = Q.inX / math.sqrt(Q.inX ^ 2 + Q.inZ ^ 2), Q.inZ / math.sqrt(Q.inX ^ 2 + Q.inZ ^ 2)
		local along = (x - Q.x) * ix + (z - Q.z) * iz
		local across = math.abs(-(x - Q.x) * iz + (z - Q.z) * ix)
		if along > 0 and across < Q.inW then cut = math.min(cut, Q.floor + math.max(0, along - Q.r + 10) * 0.12) end
		h = math.min(h, cut)
	end
	return (RV.PLINTH + h) * f + RV.SINK * (1 - f)
end

-- flat pads: x0..x1, z0..z1, surface y. Outside, the ground drops away (or climbs) to the land within 60 studs.
RV.SITES = {
	-- (drop = how fast the ground falls away: 0.5 = long grassy embankments down to the highway, not rock cliffs)
	{ name = "BridgeWest", x0 = 2203, x1 = 2258, z0 = -2664, z1 = -2616, y = 27, drop = 0.5, reach = 70 },
	{ name = "BridgeEast", x0 = 2482, x1 = 2537, z0 = -2664, z1 = -2616, y = 27, drop = 0.5, reach = 70 },
	{ name = "Scrapyard", x0 = 2860, x1 = 3100, z0 = -3690, z1 = -3510, y = 5, soft = true },
	{ name = "TrailerPark", x0 = 2930, x1 = 3130, z0 = -2150, z1 = -1950, y = 5.5, soft = true },
	{ name = "DirtTrack", x0 = 3010, x1 = 3290, z0 = -1490, z1 = -1310, y = 4.5, soft = true },
}
function RV.hBase(x, z)
	local h = RV.hNat(x, z)
	for _, s in ipairs(RV.SITES) do
		local dx = math.max(s.x0 - x, 0, x - s.x1)
		local dz = math.max(s.z0 - z, 0, z - s.z1)
		local dd = math.sqrt(dx * dx + dz * dz)
		local reach = s.reach or 60
		if dd < reach then
			local t = s.y - 2
			if dd == 0 then
				h = t
			else
				local k1, k2 = s.drop or (s.soft and 0.5 or 1.2), s.soft and 0.3 or 0.6
				local hc = math.clamp(h, t - dd * k1, t + dd * k2)
				h = hc + (h - hc) * ss(reach * 0.5, reach, dd)
			end
		end
	end
	return h
end

-- turning circles at road ends (filled by RV.roads)
RV.PADS = {}
function RV.hGraded(x, z)
	local h = RV.MR and RV.MR.hGraded(x, z) or RV.hBase(x, z)
	for _, p in ipairs(RV.PADS) do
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

-- run-down land: patchy dry grass, lots of bare dirt, mud in the dips, rock on steep faces, slate in the quarry
function RV.mat(x, z, h, s)
	local n = math.noise(x / 70, z / 70, 5.5)
	local n2 = math.noise(x / 26, z / 26, 9.1)
	local Q = RV.QUARRY
	local qd = math.sqrt((x - Q.x) ^ 2 + (z - Q.z) ^ 2)
	if qd < Q.r + 4 and h < Q.floor + 3 then return (n2 > 0.1) and M.Slate or M.Ground end
	if s > 1.0 then return (n > 0) and M.Rock or M.Slate end
	if s > 0.7 then return (n > -0.15) and M.Rock or M.Ground end
	if s > 0.42 and n > 0.05 then return M.Ground end
	if h < 4.5 and n2 < -0.38 then return M.Mud end
	if n2 > 0.32 or (n > 0.3 and n2 > 0) then return M.Ground end
	if n < -0.3 then return M.LeafyGrass end
	return M.Grass
end
function RV.matHook(x, z)
	for _, p in ipairs(RV.PADS) do
		local d = math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)
		if d < p.r then return p.surface or M.Asphalt end
		if d < p.r + 3 then return M.Ground end
	end
	return RV.MR and RV.MR.matHook(x, z) or nil
end

-- write one chunk. Columns that had terrain before Rustvale are merged (never lowered); the rest are replaced
-- up to at least 128 studs, so a rebuild with lower hills clears the old ones.
function RV.writeChunk(cx0, cz0, size)
	local N = size // 4
	local H = {}
	local maxh = -10
	for i = 0, N + 1 do
		local row = {}
		H[i] = row
		for k = 0, N + 1 do
			local h = RV.hGraded(cx0 + (i - 0.5) * 4, cz0 + (k - 0.5) * 4)
			row[k] = h
			if i >= 1 and i <= N and k >= 1 and k <= N and h > maxh then maxh = h end
		end
		if i % 16 == 0 then task.wait() end
	end
	local anyOrig = false
	local origCol = {}
	for i = 1, N do
		origCol[i] = {}
		for k = 1, N do
			local o = RV.hadTerrain(cx0 + (i - 0.5) * 4, cz0 + (k - 0.5) * 4)
			origCol[i][k] = o
			if o then anyOrig = true end
		end
	end
	if maxh < -2.2 and not anyOrig then
		-- nothing of ours here: clear what an earlier build may have left (only our own height range)
		T:FillBlock(CFrame.new(cx0 + size / 2, 62, cz0 + size / 2), V(size, 132, size), M.Air)
		return 0, 0
	end
	local NY = math.max(math.ceil(math.max(maxh, 0) / 4) + 1, 33)
	local reg = Region3.new(V(cx0, -4, cz0), V(cx0 + size, NY * 4 - 4, cz0 + size))
	local exM, exO
	if anyOrig then exM, exO = T:ReadVoxels(reg, 4) end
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
			local top = 0
			local sm
			if h > -2.2 then
				local gx = (H[i + 1][k] - H[i - 1][k]) / 8
				local gz = (H[i][k + 1] - H[i][k - 1]) / 8
				local s = math.sqrt(gx * gx + gz * gz)
				local wx, wz = cx0 + (i - 0.5) * 4, cz0 + (k - 0.5) * 4
				sm = RV.matHook(wx, wz) or RV.mat(wx, wz, h, s)
				top = math.min(NY, math.ceil(h / 4) + 1)
			end
			local keep = origCol[i][k]
			for j = 1, NY do
				local myO = 0
				if j <= top then myO = math.clamp((h - (j - 2) * 4) / 4, 0, 1) end
				if keep then
					local eo = exO[i][j][k]
					if myO > eo then
						oi[j][k] = myO
						mi[j][k] = (j >= top - 1) and sm or M.Ground
					else
						oi[j][k] = eo
						mi[j][k] = exM[i][j][k]
					end
				elseif myO > 0 then
					oi[j][k] = myO
					mi[j][k] = (j >= top - 1) and sm or M.Ground
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occs)
	return NY, maxh
end

-- 256-stud chunks that touch either area
function RV.chunkList()
	local list = {}
	for cx = RV.X0, RV.X1 - 1, 256 do
		for cz = RV.Z0, RV.Z1 - 1, 256 do
			local best = -1e9
			for _, o in ipairs({ { 0, 0 }, { 256, 0 }, { 0, 256 }, { 256, 256 }, { 128, 128 }, { 128, 0 }, { 0, 128 }, { 256, 128 }, { 128, 256 } }) do
				best = math.max(best, insideDist(RV.POLY.A, cx + o[1], cz + o[2]), insideDist(RV.POLY.B, cx + o[1], cz + o[2]))
			end
			if best > -200 then list[#list + 1] = { cx, cz } end
		end
	end
	return list
end
function RV.writeAll()
	local list = RV.chunkList()
	for n, c in ipairs(list) do
		RV.writeChunk(c[1], c[2], 256)
		_G.RVStatus = "terrain " .. n .. "/" .. #list
		task.wait()
	end
	return #list
end

---------------------------------------------------------------- roads
-- pts are world (x, z). joinStart/joinEnd = { road, x, z } snap to that road. ramp: starts on the dealership
-- forecourt (top 0.2), flat, then rising. dirt = terrain Ground surface + NoAI (no AI cars). bridge = pinned at 27
-- between x0 and x1 (the steel bridge over the highway).
RV.ROADS = {
	{ name = "Rust_MainRoad", width = 22, maxGrade = 0.13, through = true, ramp = { flat = 26, len = 70 }, pts = {
		{ 884, -1465 }, { 940, -1468 }, { 1000, -1478 }, { 1050, -1510 }, { 1095, -1580 }, { 1150, -1680 }, { 1215, -1770 }, { 1290, -1860 },
		{ 1340, -1960 }, { 1395, -2060 }, { 1470, -2150 }, { 1550, -2230 }, { 1600, -2330 }, { 1640, -2440 }, { 1700, -2540 }, { 1770, -2640 },
		{ 1800, -2760 }, { 1790, -2880 }, { 1745, -2990 }, { 1700, -3110 }, { 1680, -3230 }, { 1640, -3360 }, { 1600, -3430 }, { 1540, -3480 },
		-- round Hill 1 to its top (a straight climb was too steep and dug a trench into the summit)
		{ 1450, -3500 }, { 1370, -3540 }, { 1320, -3620 }, { 1320, -3710 }, { 1370, -3790 }, { 1450, -3820 }, { 1520, -3790 }, { 1540, -3720 }, { 1505, -3668 },
	}, padEnd = 22 },
	{ name = "Rust_BridgeRoad", width = 20, maxGrade = 0.13, through = true, joinStart = { "Rust_MainRoad", 1700, -2540 },
		bridge = { x0 = 2200, x1 = 2540, y = 27 }, pts = {
		{ 1700, -2540 }, { 1790, -2560 }, { 1880, -2600 }, { 1980, -2625 }, { 2080, -2638 }, { 2160, -2641 }, { 2230, -2640 }, { 2370, -2640 },
		{ 2510, -2640 }, { 2580, -2650 }, { 2630, -2700 }, { 2650, -2790 }, { 2680, -2900 }, { 2730, -3050 }, { 2780, -3200 }, { 2830, -3350 },
		{ 2880, -3480 }, { 2940, -3580 }, { 2990, -3700 }, { 3030, -3830 },
	}, padEnd = 20 },
	{ name = "Rust_BackRoad", width = 18, maxGrade = 0.13, joinStart = { "Rust_BridgeRoad", 2680, -2900 }, pts = {
		{ 2680, -2900 }, { 2760, -2850 }, { 2850, -2760 }, { 2930, -2620 }, { 2980, -2450 }, { 3010, -2300 }, { 3030, -2150 }, { 3040, -2000 },
		{ 3060, -1850 }, { 3080, -1700 }, { 3110, -1580 }, { 3130, -1500 },
	}, padEnd = 18 },
	{ name = "Rust_LaneWest", width = 14, maxGrade = 0.15, joinStart = { "Rust_MainRoad", 1095, -1580 }, pts = {
		{ 1095, -1580 }, { 1040, -1650 }, { 990, -1760 }, { 975, -1880 }, { 1000, -1990 }, { 1050, -2080 },
	}, padEnd = 15 },
	{ name = "Rust_LaneSouth", width = 14, maxGrade = 0.15, joinStart = { "Rust_MainRoad", 1050, -1510 }, pts = {
		{ 1050, -1510 }, { 1150, -1450 }, { 1260, -1400 }, { 1380, -1340 }, { 1500, -1290 }, { 1620, -1250 }, { 1720, -1220 },
	}, padEnd = 15 },
	{ name = "Rust_LaneEast", width = 14, maxGrade = 0.15, joinStart = { "Rust_MainRoad", 1470, -2150 }, pts = {
		{ 1470, -2150 }, { 1560, -2100 }, { 1660, -2060 }, { 1770, -2050 }, { 1870, -2090 }, { 1950, -2160 },
	}, padEnd = 15 },
	{ name = "Rust_HillLane", width = 14, maxGrade = 0.16, joinStart = { "Rust_MainRoad", 1790, -2880 }, pts = {
		{ 1790, -2880 }, { 1870, -2850 }, { 1950, -2860 }, { 2030, -2920 }, { 2070, -3000 },
	}, padEnd = 15 },
	{ name = "Rust_QuarryLane", width = 14, maxGrade = 0.15, dirt = true, joinStart = { "Rust_MainRoad", 1600, -2330 }, pts = {
		{ 1600, -2330 }, { 1540, -2400 }, { 1470, -2450 }, { 1400, -2468 },
	}, padEnd = 30, padSurface = "Ground" },
	{ name = "Rust_DirtHill4", width = 12, maxGrade = 0.2, dirt = true, joinStart = { "Rust_LaneEast", 1950, -2160 }, joinEnd = { "Rust_BridgeRoad", 2085, -2638 }, pts = {
		{ 1950, -2160 }, { 2010, -2250 }, { 2070, -2360 }, { 2120, -2470 }, { 2110, -2560 }, { 2085, -2638 },
	} },
	{ name = "Rust_MountainTrail", width = 12, maxGrade = 0.2, dirt = true, joinStart = { "Rust_BridgeRoad", 2630, -2700 }, pts = {
		{ 2630, -2700 }, { 2700, -2640 }, { 2800, -2600 }, { 2920, -2580 }, { 3050, -2565 }, { 3180, -2545 }, { 3300, -2525 }, { 3410, -2505 },
		{ 3500, -2485 }, { 3570, -2455 }, { 3620, -2420 },
	}, padEnd = 16, padSurface = "Ground" },
}

local function nearestSample(def, x, z)
	local best, bs = 1e9, nil
	for _, s in ipairs(def.S) do
		local d = (s.pos - V(x, 0, z)).Magnitude
		if d < best then best = d; bs = s end
	end
	return bs, best
end
-- the land the roads follow: our ground, or the old terrain where it's higher (the edge mountains)
local landRP = RaycastParams.new()
landRP.FilterType = Enum.RaycastFilterType.Include
landRP.FilterDescendantsInstances = { T }
function RV.landAt(x, z)
	local h = RV.hBase(x, z)
	if RV.hadTerrain(x, z) then
		local r = workspace:Raycast(V(x, 1200, z), V(0, -1300, 0), landRP)
		if r and r.Position.Y - 2 > h then h = r.Position.Y - 2 end
	end
	return h
end
function RV.roads()
	local mrMod = game.ServerStorage.DevTools.MountainRoads:Clone()
	mrMod.Parent = game.ServerStorage
	local MR = require(mrMod)
	mrMod:Destroy()
	MR.init({ hAll = RV.landAt, ss = ss, sampleDist = RV.hwDist })
	RV.MR = nil -- (the land function must not see the roads while they are being worked out)
	RV.PADS = {}
	for _, src in ipairs(RV.ROADS) do
		local d = table.clone(src)
		d.pts = table.clone(src.pts)
		d.kind = "Mountain"
		d.tunnels = false
		d.smooth = src.smooth or 120
		if src.dirt then d.surface = M.Ground; d.noWalls = true end
		if src.joinStart then
			local s = nearestSample(MR.roads[src.joinStart[1]], src.joinStart[2], src.joinStart[3])
			d.pts[1] = { s.pos.X, s.pos.Z }
			d.startY = s.y
		end
		if src.joinEnd then
			local s = nearestSample(MR.roads[src.joinEnd[1]], src.joinEnd[2], src.joinEnd[3])
			d.pts[#d.pts] = { s.pos.X, s.pos.Z }
			d.endY = s.y
		end
		if src.ramp then
			local F, L = src.ramp.flat, src.ramp.len
			d.startY = 0.2
			d.pin = function(s)
				if s.dist <= F then return 0.2, true end
				if s.dist <= F + L + 14 then return 0.2 + 2.8 * ss(F, F + L, s.dist), true end
				return nil, false
			end
		end
		if src.bridge then
			local B = src.bridge
			d.viaducts = true
			d.partDeck = true
			d.overHighway = true
			d.pin = function(s)
				if s.pos.X >= B.x0 and s.pos.X <= B.x1 and math.abs(s.pos.Z + 2640) < 40 then return B.y, true end
				return nil, false
			end
		end
		MR.add(d)
		MR.prepare(MR.roads[d.name])
		local def = MR.roads[d.name]
		def.dirt = src.dirt
		if src.padEnd then
			local e = def.S[#def.S]
			table.insert(RV.PADS, { x = e.pos.X + e.tan.X * 6, z = e.pos.Z + e.tan.Z * 6, y = e.y, r = src.padEnd, road = d.name,
				surface = src.padSurface and M[src.padSurface] or nil })
		end
		task.wait()
	end
	MR.index()
	RV.MR = MR
	return MR
end

local function mk(name, size, cf, color, mat, parent, collide)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = mat
	p.Anchored = true; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if not collide then p.CanCollide = false; p.CanTouch = false; p.CanQuery = false end
	p.CastShadow = collide and true or false
	p.Parent = parent
	return p
end
RV.mk = mk

-- road pieces, press, turning circles, the forecourt join, old concrete walls (with gaps: it's run down)
function RV.finish()
	local MR = RV.MR
	for _, name in ipairs(MR.order) do
		local m = MR.buildDeck(name)
		m:SetAttribute("Rustvale", true)
		if MR.roads[name].dirt then
			for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") then p:SetAttribute("NoAI", true) end end
			m:SetAttribute("NoAI", true)
		end
		task.wait()
	end
	for _, name in ipairs(MR.order) do if not MR.roads[name].through then MR.pressRoad(name); task.wait() end end
	for _, name in ipairs(MR.order) do if MR.roads[name].through then MR.pressRoad(name); task.wait() end end
	for _, p in ipairs(RV.PADS) do
		T:FillCylinder(CFrame.new(p.x, p.y + 4.5, p.z), 9, p.r, M.Air)
		T:FillCylinder(CFrame.new(p.x, p.y - 5, p.z), 6, p.r, p.surface or M.Asphalt)
	end
	-- the start on the forecourt: real pieces at 0.2 meet the terrain road; asphalt just under the last ones (no lip)
	for _, src in ipairs(RV.ROADS) do
		if src.ramp then
			local def = MR.roads[src.name]
			local F, L = src.ramp.flat, src.ramp.len
			for _, s in ipairs(def.S) do
				if s.dist >= F + L - 12 and s.dist <= F + L + 16 then
					local p = V(s.pos.X, s.y, s.pos.Z)
					T:FillBlock(CFrame.lookAt(p, p + s.tan) * CFrame.new(0, -5.1, 0), V(def.width + 2, 6, 6), M.Asphalt)
				end
			end
			-- ramp pieces reach down to the plate so nothing floats
			for _, p in ipairs(def.model:GetChildren()) do
				if p:IsA("BasePart") and p.Name:match("^Seg_") and p.Transparency == 0 then
					local top = p.Position.Y + p.Size.Y / 2
					if top > 0.5 and not MR.roads[src.name].S[1].bridge then
						local extra = top - 0.2
						p.Size = p.Size + V(0, extra, 0)
						p.CFrame = p.CFrame * CFrame.new(0, -extra / 2, 0)
					end
				end
			end
		end
	end
	local rng = Random.new(2511)
	local wc = 0
	for _, name in ipairs(MR.order) do
		wc += MR.buildWalls(name)
		local w = MR.roads[name].model:FindFirstChild("Walls")
		if w then
			local kids = w:GetChildren()
			for i, p in ipairs(kids) do
				if p.Name == "Wall" then
					local g = rng:NextNumber(0.85, 1.05)
					p.Color = Color3.fromRGB(128 * g, 122 * g, 112 * g); p.Material = M.Concrete
				elseif p.Name == "WallTop" then
					p.Color = Color3.fromRGB(110, 104, 96); p.Material = M.Concrete
				end
			end
			-- a few broken-off bits (never the long drops at the bridge ends)
			for i = 1, #kids - 1, 2 do
				local a, b = kids[i], kids[i + 1]
				if a.Name == "Wall" and b and b.Name == "WallTop" and rng:NextNumber() < 0.07 and a.Position.Y < 20 then
					b:Destroy()
					a.Size = a.Size - V(0, 2.2, 0); a.CFrame = a.CFrame * CFrame.new(0, -1.1, 0)
				end
			end
		end
		task.wait()
	end
	return wc
end

-- the rusty steel truss bridge over the highway (Rust_BridgeRoad's bridge samples carry a real road deck)
function RV.buildBridge()
	local def = RV.MR.roads.Rust_BridgeRoad
	local S, W = def.S, def.width
	local i0, i1
	for i, s in ipairs(S) do if s.bridge then i0 = i0 or i; i1 = i end end
	local old = def.model:FindFirstChild("Bridge")
	if old then old:Destroy() end
	local bm = Instance.new("Model"); bm.Name = "Bridge"; bm.Parent = def.model
	local a, b = S[i0], S[i1]
	local A = V(a.pos.X, a.y, a.pos.Z)
	local B = V(b.pos.X, b.y, b.pos.Z)
	local L = (B - A).Magnitude
	local cf0 = CFrame.lookAt(A, B) -- -Z runs along the bridge
	local RUST = Color3.fromRGB(122, 72, 44)
	local RUST2 = Color3.fromRGB(98, 58, 38)
	local RUST3 = Color3.fromRGB(150, 92, 58)
	local GREY = Color3.fromRGB(118, 114, 106)
	local rng = Random.new(77)
	local HT = 13 -- truss height
	local half = W / 2 + 1.2
	local panels = math.max(6, math.floor(L / 12 + 0.5))
	local pl = L / panels
	local function at(z, x, y) return cf0 * CFrame.new(x, y, -z) end
	local function beam(nm, p1, p2, w, h, col, collide)
		local len = (p2 - p1).Magnitude
		return mk(nm, V(w, h, len), CFrame.lookAt(p1, p2) * CFrame.new(0, 0, -len / 2), col, M.CorrodedMetal, bm, collide)
	end
	local function rc() local r = rng:NextNumber() return r < 0.55 and RUST or (r < 0.85 and RUST2 or RUST3) end
	for _, sx in ipairs({ -half, half }) do
		-- bottom chord (also the kerb beam beside the deck) and top chord
		beam("BottomChord", at(0, sx, 0.4).Position, at(L, sx, 0.4).Position, 1.4, 2.2, RUST, true)
		beam("TopChord", at(pl, sx, HT).Position, at(L - pl, sx, HT).Position, 1.4, 1.6, RUST, true)
		-- end posts slope down to the deck
		beam("EndPost", at(0, sx, 0.4).Position, at(pl, sx, HT).Position, 1.4, 1.4, RUST2, true)
		beam("EndPost", at(L, sx, 0.4).Position, at(L - pl, sx, HT).Position, 1.4, 1.4, RUST2, true)
		for k = 1, panels - 1 do
			local z = k * pl
			beam("Vertical", at(z, sx, 0.4).Position, at(z, sx, HT).Position, 0.9, 0.9, rc(), true)
			-- Pratt diagonals lean towards the middle
			if k < panels / 2 then
				beam("Diagonal", at(z, sx, HT).Position, at(z + pl, sx, 0.4).Position, 0.6, 0.7, rc(), true)
			elseif k > panels / 2 then
				beam("Diagonal", at(z, sx, HT).Position, at(z - pl, sx, 0.4).Position, 0.6, 0.7, rc(), true)
			end
			-- gusset plates and a rivet row
			mk("Gusset", V(0.3, 2.2, 2.4), at(z, sx + (sx > 0 and 0.75 or -0.75), 1.2), RUST2, M.CorrodedMetal, bm, false)
			mk("Gusset", V(0.3, 2, 2.2), at(z, sx + (sx > 0 and 0.75 or -0.75), HT - 0.6), RUST2, M.CorrodedMetal, bm, false)
		end
		-- guard rail inside the truss (old W-beam on short posts)
		local gx = sx > 0 and sx - 1.4 or sx + 1.4
		beam("GuardRail", at(0, gx, 2.3).Position, at(L, gx, 2.3).Position, 0.25, 0.9, GREY, true)
		for z = 4, L - 2, 8 do mk("RailPost", V(0.35, 2.2, 0.35), at(z, gx + (sx > 0 and 0.25 or -0.25), 1.2), GREY, M.Metal, bm, false) end
		-- rust streaks / flaking paint on the outside faces
		for k = 1, panels do
			if rng:NextNumber() < 0.45 then
				local z = (k - 0.5) * pl
				mk("RustStreak", V(0.12, rng:NextNumber(1.5, 4), rng:NextNumber(0.6, 1.6)), at(z, sx + (sx > 0 and 0.72 or -0.72), rng:NextNumber(1, 3)), Color3.fromRGB(140, 70, 30), M.CorrodedMetal, bm, false)
			end
		end
	end
	-- overhead bracing (high enough for any car: 12+) and the portal frames at each end
	for k = 1, panels - 1 do
		local z = k * pl
		beam("TopStrut", at(z, -half, HT).Position, at(z, half, HT).Position, 0.7, 0.9, RUST, true)
		if k % 2 == 1 and k < panels - 1 then
			beam("TopBrace", at(z, -half, HT + 0.2).Position, at(z + pl, half, HT + 0.2).Position, 0.35, 0.35, RUST2, false)
			beam("TopBrace", at(z, half, HT + 0.2).Position, at(z + pl, -half, HT + 0.2).Position, 0.35, 0.35, RUST2, false)
		end
	end
	for _, z in ipairs({ pl, L - pl }) do
		beam("PortalBeam", at(z, -half, HT - 1.6).Position, at(z, half, HT - 1.6).Position, 0.8, 1.6, RUST2, true)
		local plate = mk("NamePlate", V(10, 1.6, 0.25), at(z, 0, HT - 1.6) * CFrame.new(0, 0, z < L / 2 and 0.6 or -0.6), Color3.fromRGB(46, 40, 34), M.Metal, bm, false)
		local sg = Instance.new("SurfaceGui"); sg.Face = z < L / 2 and Enum.NormalId.Back or Enum.NormalId.Front; sg.PixelsPerStud = 30; sg.Parent = plate
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = "RUSTVALE"; t.Font = Enum.Font.GothamBlack
		t.TextScaled = true; t.TextColor3 = Color3.fromRGB(205, 170, 120); t.Parent = sg
	end
	-- under the deck: cross girders and two deep side girders
	for z = 0, L, 6 do
		mk("CrossGirder", V(W + 3, 1.4, 0.9), at(z, 0, -1.9), RUST2, M.CorrodedMetal, bm, false)
	end
	for _, sx in ipairs({ -W / 2 + 2, W / 2 - 2 }) do
		beam("Girder", at(0, sx, -2.6).Position, at(L, sx, -2.6).Position, 1.2, 2.4, RUST, false)
	end
	-- piers: concrete columns with steel caps, never on a carriageway (between them, and beside the outer edges)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Roads.Highway, T, workspace:FindFirstChild("Baseplate") }
	local onRoad = {}
	for z = 0, L, 2 do
		local p = at(z, 0, -4).Position
		local h = workspace:Raycast(p, V(0, -60, 0), rp)
		onRoad[#onRoad + 1] = { z = z, road = h and h.Instance:IsDescendantOf(workspace.Roads.Highway) and h.Instance.Size.Y <= 4 and (h.Instance.Size.X >= 6 or h.Instance.Size.Z >= 6), y = h and h.Position.Y or 0 }
	end
	local runs, cur = {}, nil
	for _, o in ipairs(onRoad) do
		if o.road then
			if not cur then cur = { a = o.z, b = o.z } else cur.b = o.z end
		elseif cur then runs[#runs + 1] = cur; cur = nil end
	end
	if cur then runs[#runs + 1] = cur end
	local pierZ = {}
	if #runs > 0 then
		pierZ[#pierZ + 1] = runs[1].a - 8
		for k = 1, #runs - 1 do
			local gap = runs[k + 1].a - runs[k].b
			if gap >= 4 then pierZ[#pierZ + 1] = (runs[k].b + runs[k + 1].a) / 2 end
		end
		pierZ[#pierZ + 1] = runs[#runs].b + 8
	end
	for _, z in ipairs(pierZ) do
		if z > 6 and z < L - 6 then
			local top = at(z, 0, -3.8).Position
			local g = workspace:Raycast(top, V(0, -80, 0), rp)
			local gy = (g and g.Position.Y or 0) - 1
			local h = top.Y - gy
			for _, sx in ipairs({ -W / 2 + 3, W / 2 - 3 }) do
				local c = at(z, sx, 0)
				mk("Pier", V(3.2, h, 3.2), CFrame.new(V(c.X, gy + h / 2, c.Z)) * (cf0 - cf0.Position), Color3.fromRGB(150, 146, 138), M.Concrete, bm, true)
			end
			mk("PierCap", V(W + 2, 1.6, 4), at(z, 0, -4.3), RUST2, M.CorrodedMetal, bm, true)
		end
	end
	-- abutments: old concrete walls under each end, down into the ground
	for _, e in ipairs({ { 0, 1 }, { L, -1 } }) do
		local c = at(e[1], 0, -6)
		mk("Abutment", V(W + 6, 14, 5), c * CFrame.new(0, -1, 0), Color3.fromRGB(132, 126, 116), M.Concrete, bm, true)
	end
	return #pierZ, panels, L
end

-- (creator 25 Nov 21:00) the bridge: solid deck pieces over the span (top 27, flat), and the approaches laid as
-- asphalt level with the road (the embankment grass had covered them). Run after buildBridge().
function RV.fixBridgeRoad()
	local rb = workspace.Roads.Mountains.Rust_BridgeRoad
	local refColor = Color3.fromRGB(70, 72, 76)
	local vw = workspace.Roads.Mountains:FindFirstChild("HighwayViaduct_W")
	if vw and vw:FindFirstChild("Seg_17") then refColor = vw.Seg_17.Color end
	local guides = {}
	for _, s in ipairs(rb:GetChildren()) do
		if s:IsA("BasePart") and s.Name:match("^Seg_") then
			local x = s.Position.X
			if x > 2255 and x < 2468 and math.abs(s.Position.Z + 2640) < 6 then
				local lv = s.CFrame.LookVector
				local fl = V(lv.X, 0, lv.Z).Unit
				local p = V(x, 26.4, s.Position.Z)
				s.Size = V(s.Size.X, 1.2, s.Size.Z + 0.4)
				s.CFrame = CFrame.lookAt(p, p + fl)
				s.Transparency = 0; s.CanCollide = true; s.CanQuery = true; s.CanTouch = true
				s.Color = refColor; s.Material = M.Asphalt
				s:SetAttribute("Guide", nil); s:SetAttribute("Deck", true)
			elseif (x > 2140 and x < 2262) or (x > 2466 and x < 2600) then
				guides[#guides + 1] = s
			end
		end
	end
	local function target(x, z)
		local best, bd, lat
		for _, s in ipairs(guides) do
			local rel = s.CFrame:PointToObjectSpace(V(x, s.Position.Y, z))
			local d = math.max(0, math.abs(rel.Z) - s.Size.Z / 2)
			if not bd or d < bd or (d == bd and math.abs(rel.X) < lat) then bd, best, lat = d, s, math.abs(rel.X) end
		end
		if not best or bd > 2 or lat > best.Size.X / 2 + 1 then return nil end
		local rel = best.CFrame:PointToObjectSpace(V(x, 0, z))
		return (best.CFrame * V(rel.X, best.Size.Y / 2, rel.Z)).Y
	end
	for _, r in ipairs({ { 2140, 2264 }, { 2456, 2600 } }) do
		local reg = Region3.new(V(r[1], 4, -2672), V(r[2], 44, -2612)):ExpandToGrid(4)
		local mats, occ = T:ReadVoxels(reg, 4)
		local x0 = reg.CFrame.Position.X - reg.Size.X / 2
		local y0 = reg.CFrame.Position.Y - reg.Size.Y / 2
		local z0 = reg.CFrame.Position.Z - reg.Size.Z / 2
		for i = 1, mats.Size.X do
			for k = 1, mats.Size.Z do
				local t = target(x0 + (i - 0.5) * 4, z0 + (k - 0.5) * 4)
				if t then
					for j = 1, mats.Size.Y do
						local o = math.clamp((t - 2 - (y0 + (j - 1) * 4)) / 4, 0, 1)
						occ[i][j][k] = o
						mats[i][j][k] = o > 0 and M.Asphalt or M.Air
					end
				end
			end
		end
		T:WriteVoxels(reg, 4, mats, occ)
	end
end

-- (creator 25 Nov 22:53: a lump of hill on Back Lane) clear a stretch of road: the road strip is set exactly to the
-- road surface (asphalt, or ground on dirt roads), and the banks beside it are cut back to a 45-degree slope.
-- Only lowers the banks; never builds anything up beside the road.
local paintCut
function RV.clearRoad(name, i0, i1, bank, slope)
	bank = bank or 12
	slope = slope or 1
	local def = RV.MR.roads[name]
	local S = def.S
	i0, i1 = math.max(1, i0 - 3), math.min(#S, i1 + 3)
	local w = def.width
	local mat = def.dirt and M.Ground or M.Asphalt
	local x0, x1, z0, z1, y0, y1 = 1e9, -1e9, 1e9, -1e9, 1e9, -1e9
	for i = i0, i1 do
		local s = S[i]
		x0 = math.min(x0, s.pos.X); x1 = math.max(x1, s.pos.X)
		z0 = math.min(z0, s.pos.Z); z1 = math.max(z1, s.pos.Z)
		y0 = math.min(y0, s.y); y1 = math.max(y1, s.y)
	end
	local pad = w / 2 + bank + 4
	local reg = Region3.new(V(x0 - pad, y0 - 12, z0 - pad), V(x1 + pad, y1 + 64, z1 + pad)):ExpandToGrid(4)
	local mats, occ = T:ReadVoxels(reg, 4)
	local rx = reg.CFrame.Position.X - reg.Size.X / 2
	local ry = reg.CFrame.Position.Y - reg.Size.Y / 2
	local rz = reg.CFrame.Position.Z - reg.Size.Z / 2
	local changed = 0
	for i = 1, mats.Size.X do
		for k = 1, mats.Size.Z do
			local px, pz = rx + (i - 0.5) * 4, rz + (k - 0.5) * 4
			-- nearest point on the road centre line (segments between samples)
			local bd, by = 1e9, nil
			for j = i0, i1 - 1 do
				local a, b = S[j], S[j + 1]
				local ax, az, bx, bz = a.pos.X, a.pos.Z, b.pos.X, b.pos.Z
				local dx, dz = bx - ax, bz - az
				local L2 = dx * dx + dz * dz
				local t = L2 > 0 and math.clamp(((px - ax) * dx + (pz - az) * dz) / L2, 0, 1) or 0
				local qx, qz = ax + dx * t, az + dz * t
				local d = math.sqrt((px - qx) ^ 2 + (pz - qz) ^ 2)
				if d < bd then bd, by = d, a.y + (b.y - a.y) * t end
			end
			if by then
				local top = by + 0.5 -- drawn road surface
				if bd <= w / 2 + 1 then
					for j = 1, mats.Size.Y do
						local o = math.clamp((top - 2 - (ry + (j - 1) * 4)) / 4, 0, 1)
						if o ~= occ[i][j][k] then changed += 1 end
						occ[i][j][k] = o
						mats[i][j][k] = o > 0 and mat or M.Air
					end
				elseif bd <= w / 2 + 1 + bank then
					local cap = top + (bd - w / 2 - 1) * slope
					local cut = false
					for j = 1, mats.Size.Y do
						local mx = math.clamp((cap - 2 - (ry + (j - 1) * 4)) / 4, 0, 1)
						if occ[i][j][k] > mx then
							occ[i][j][k] = mx
							if mx <= 0 then mats[i][j][k] = M.Air end
							changed += 1
							cut = true
						end
					end
					if cut and slope < 0.8 then paintCut(mats, occ, i, k, false) end
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
	return changed
end

-- grassy surface on a cut: the top solid cell of each column gets grass (ground where it is steep)
function paintCut(mats, occ, i, k, steep)
	for j = #occ[i], 1, -1 do
		if occ[i][j][k] > 0.05 then
			mats[i][j][k] = steep and M.Ground or M.Grass
			if j > 1 then mats[i][j - 1][k] = steep and M.Ground or M.Grass end
			return
		end
	end
end

-- same for a turning circle (pad): flat disc at the pad's height, banks cut back as a gentle grassy bowl
-- (slope = rise per stud; 0.6 is about 31 degrees)
function RV.clearPad(p, bank, slope)
	bank = bank or 14
	slope = slope or 1
	local R = p.r + bank + 4
	local reg = Region3.new(V(p.x - R, p.y - 12, p.z - R), V(p.x + R, p.y + bank * slope + 16, p.z + R)):ExpandToGrid(4)
	local mats, occ = T:ReadVoxels(reg, 4)
	local rx = reg.CFrame.Position.X - reg.Size.X / 2
	local ry = reg.CFrame.Position.Y - reg.Size.Y / 2
	local rz = reg.CFrame.Position.Z - reg.Size.Z / 2
	local top = p.y + 0.5
	local mat = p.surface or M.Asphalt
	for i = 1, mats.Size.X do
		for k = 1, mats.Size.Z do
			local d = math.sqrt((rx + (i - 0.5) * 4 - p.x) ^ 2 + (rz + (k - 0.5) * 4 - p.z) ^ 2)
			if d <= p.r then
				for j = 1, mats.Size.Y do
					local o = math.clamp((top - 2 - (ry + (j - 1) * 4)) / 4, 0, 1)
					occ[i][j][k] = o
					mats[i][j][k] = o > 0 and mat or M.Air
				end
			elseif d <= p.r + bank then
				local cap = top + (d - p.r) * slope
				local cut = false
				for j = 1, mats.Size.Y do
					local mx = math.clamp((cap - 2 - (ry + (j - 1) * 4)) / 4, 0, 1)
					if occ[i][j][k] > mx then
						occ[i][j][k] = mx
						if mx <= 0 then mats[i][j][k] = M.Air end
						cut = true
					end
				end
				if cut then paintCut(mats, occ, i, k, slope > 0.8) end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
end

-- a turning circle cut into a steep hillside, done nicely: the hillside is fitted as a plane from the untouched
-- ground round the outside, and every column between the pad and that ring is set to
--   min(hillside, pad top + a slope that steepens with distance)
-- so the cut bank curves smoothly back into the hill with no cliff. Fills back any earlier over-cut.
-- keep(x, z) -> true for columns to leave alone (the road coming in).
function RV.bowlPad(p, bank, keep)
	bank = bank or 100
	local R = p.r + bank + 20
	local reg = Region3.new(V(p.x - R, p.y - 12, p.z - R), V(p.x + R, p.y + 220, p.z + R)):ExpandToGrid(4)
	local mats, occ = T:ReadVoxels(reg, 4)
	local NX, NY, NZ = mats.Size.X, mats.Size.Y, mats.Size.Z
	local rx = reg.CFrame.Position.X - reg.Size.X / 2
	local ry = reg.CFrame.Position.Y - reg.Size.Y / 2
	local rz = reg.CFrame.Position.Z - reg.Size.Z / 2
	local function colH(i, k)
		local s = 0
		for j = 1, NY do if mats[i][j][k] ~= M.Air and mats[i][j][k] ~= M.Water then s += occ[i][j][k] end end
		return ry + s * 4
	end
	-- least squares plane h = a*dx + b*dz + c from the ring just outside the bank
	local Sxx, Sxz, Szz, Sx, Sz, Sh, Sxh, Szh, N = 0, 0, 0, 0, 0, 0, 0, 0, 0
	for i = 1, NX do
		for k = 1, NZ do
			local dx, dz = rx + (i - 0.5) * 4 - p.x, rz + (k - 0.5) * 4 - p.z
			local d = math.sqrt(dx * dx + dz * dz)
			if d > p.r + bank + 4 and d < p.r + bank + 18 then
				local h = colH(i, k)
				Sxx += dx * dx; Sxz += dx * dz; Szz += dz * dz; Sx += dx; Sz += dz; Sh += h; Sxh += dx * h; Szh += dz * h; N += 1
			end
		end
	end
	-- solve the 3x3 normal equations
	local A = { { Sxx, Sxz, Sx }, { Sxz, Szz, Sz }, { Sx, Sz, N } }
	local B = { Sxh, Szh, Sh }
	local function det3(m) return m[1][1] * (m[2][2] * m[3][3] - m[2][3] * m[3][2]) - m[1][2] * (m[2][1] * m[3][3] - m[2][3] * m[3][1]) + m[1][3] * (m[2][1] * m[3][2] - m[2][2] * m[3][1]) end
	local D = det3(A)
	local sol = {}
	for c = 1, 3 do
		local Mc = { { A[1][1], A[1][2], A[1][3] }, { A[2][1], A[2][2], A[2][3] }, { A[3][1], A[3][2], A[3][3] } }
		for r = 1, 3 do Mc[r][c] = B[r] end
		sol[c] = det3(Mc) / D
	end
	local a, b, c0 = sol[1], sol[2], sol[3]
	local top = p.y + 0.5
	local mat = p.surface or M.Asphalt
	local changed = 0
	for i = 1, NX do
		for k = 1, NZ do
			local wx, wz = rx + (i - 0.5) * 4, rz + (k - 0.5) * 4
			local dx, dz = wx - p.x, wz - p.z
			local d = math.sqrt(dx * dx + dz * dz)
			if d <= p.r + bank and not (keep and keep(wx, wz)) then
				local tgt, m2
				if d <= p.r then
					tgt, m2 = top, mat
				else
					local e = d - p.r
					local cap = top + 0.45 * e + 0.014 * e * e
					local hill = a * dx + b * dz + c0
					-- out at the rim the cap is far above the hill, so this is the fitted hillside (which matches the
					-- untouched ground beyond the rim)
					tgt = math.min(cap, hill)
					m2 = M.Grass
				end
				for j = 1, NY do
					local o = math.clamp((tgt - (ry + (j - 1) * 4)) / 4, 0, 1)
					if o > 0 then
						if mats[i][j][k] == M.Air or o < 1 or (tgt - (ry + j * 4)) < 4 then mats[i][j][k] = m2 end
					else
						mats[i][j][k] = M.Air
					end
					occ[i][j][k] = o
				end
				changed += 1
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
	return changed, a, b
end

-- soften the ground in a box: blur column heights (radius rad cells), skipping columns where skip(x, z) is true.
-- Only plain ground columns are changed (grass / ground / leafy grass / mud surfaces), by at most maxD studs.
function RV.smoothBox(x0, z0, x1, z1, rad, skip, maxD)
	rad = rad or 2
	maxD = maxD or 4
	local reg = Region3.new(V(x0, -4, z0), V(x1, 60, z1)):ExpandToGrid(4)
	local mats, occ = T:ReadVoxels(reg, 4)
	local NX, NY, NZ = mats.Size.X, mats.Size.Y, mats.Size.Z
	local rx = reg.CFrame.Position.X - reg.Size.X / 2
	local rz = reg.CFrame.Position.Z - reg.Size.Z / 2
	local Hc = {}
	for i = 1, NX do
		Hc[i] = {}
		for k = 1, NZ do
			local s = 0
			for j = 1, NY do if mats[i][j][k] ~= M.Air and mats[i][j][k] ~= M.Water then s += occ[i][j][k] end end
			Hc[i][k] = s * 4 - 4
		end
	end
	local soft = { [M.Grass] = true, [M.Ground] = true, [M.LeafyGrass] = true, [M.Mud] = true }
	local n = 0
	for i = 1, NX do
		for k = 1, NZ do
			local wx, wz = rx + (i - 0.5) * 4, rz + (k - 0.5) * 4
			if not (skip and skip(wx, wz)) then
				local sum, cnt = 0, 0
				for a = -rad, rad do
					for b = -rad, rad do
						local ii, kk = i + a, k + b
						if ii >= 1 and ii <= NX and kk >= 1 and kk <= NZ then sum += Hc[ii][kk]; cnt += 1 end
					end
				end
				local h = sum / cnt
				local top
				for j = NY, 1, -1 do if occ[i][j][k] > 0.05 then top = mats[i][j][k]; break end end
				if top and soft[top] and math.abs(h - Hc[i][k]) <= maxD and math.abs(h - Hc[i][k]) > 0.15 then
					for j = 1, NY do
						local o = math.clamp((h - (j - 2) * 4) / 4, 0, 1)
						if o > 0 and mats[i][j][k] == M.Air then mats[i][j][k] = top end
						occ[i][j][k] = o
						if o <= 0 then mats[i][j][k] = M.Air end
					end
					n += 1
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
	return n
end

-- (creator 25 Nov 20:56, also for the rich district) smooth the low edges of EXISTING terrain into the flat ground:
-- only empty columns next to a low edge get a thin slope (from the edge down under the plate within ~16 studs).
-- Nothing already there is changed; columns with a part at ground level (roads, paths, buildings, trees) are skipped.
function RV.skirt(cx0, cz0, size, R)
	R = R or 5 -- cells (4 studs each): the slope reaches ~20 studs out
	local N = size // 4
	local reg = Region3.new(V(cx0 - R * 4, -4, cz0 - R * 4), V(cx0 + size + R * 4, 28, cz0 + size + R * 4))
	local mats, occs = T:ReadVoxels(reg, 4)
	local NX, NY, NZ = #occs, #occs[1], #occs[1][1]
	-- given height of each column (solid only, from -4), and whether it is empty
	local S = table.create(NX)
	for i = 1, NX do
		local row = table.create(NZ, -99)
		S[i] = row
		for k = 1, NZ do
			local sum, water = 0, false
			for j = 1, NY do
				local m = mats[i][j][k]
				if m == M.Water then water = true end
				if m ~= M.Air and m ~= M.Water then sum += occs[i][j][k] end
			end
			row[k] = (sum > 0.02) and (sum * 4 - 4) or (water and 99 or -99)
		end
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { T }
	local SLOPE = 0.24
	local changed = 0
	local wm, wo = T:ReadVoxels(Region3.new(V(cx0, -4, cz0), V(cx0 + size, 4, cz0 + size)), 4)
	local any = false
	for i = 1, N do
		for k = 1, N do
			local gi, gk = i + R, k + R
			if S[gi][gk] == -99 then
				local best = -99
				for a = -R, R do
					for b = -R, R do
						local s = S[gi + a][gk + b]
						if s > -50 and s < 5 then -- only low edges (the fade lips), never next to water
							-- straight down from the edge's height to just under the plate (-2.6) at R cells out
							local t = s - (s + 2.6) * math.sqrt(a * a + b * b) / (R + 0.5)
							if t > best then best = t end
						elseif s == 99 then best = -1e9; break
						end
					end
					if best == -1e9 then break end
				end
				if best > -2.6 then
					local wx, wz = cx0 + (i - 0.5) * 4, cz0 + (k - 0.5) * 4
					local hit = workspace:Raycast(V(wx, 30, wz), V(0, -32, 0), rp)
					local bp = workspace:FindFirstChild("Baseplate")
					local clear = (not hit) or hit.Position.Y < -0.5 or hit.Instance.Name:match("^GroundTile") ~= nil
						or hit.Instance.Name == "Baseplate" or (bp ~= nil and hit.Instance:IsDescendantOf(bp))
					if clear then
						local h = math.min(best, 3)
						for j = 1, 2 do
							local o = math.clamp((h - (j - 2) * 4) / 4, 0, 1)
							if o > wo[i][j][k] then wo[i][j][k] = o; wm[i][j][k] = (j == 1 and h > 0.5) and M.Ground or M.Grass end
						end
						changed += 1
						any = true
					end
				end
			end
		end
	end
	if any then T:WriteVoxels(Region3.new(V(cx0, -4, cz0), V(cx0 + size, 4, cz0 + size)), 4, wm, wo) end
	return changed
end

function RV.report()
	local out = {}
	for _, name in ipairs(RV.MR.order) do
		local def = RV.MR.roads[name]
		local S = def.S
		local mg, mc, mf, y0, y1, nb = 0, 0, 0, 1e9, -1e9, 0
		for i, s in ipairs(S) do
			if i > 1 then
				local ds = S[i].dist - S[i - 1].dist
				if ds > 0.5 then mg = math.max(mg, math.abs(S[i].y - S[i - 1].y) / ds) end
			end
			local g = RV.landAt(s.pos.X, s.pos.Z) + 2
			if not s.bridge then mc = math.max(mc, g - s.y); mf = math.max(mf, s.y - g) end
			y0 = math.min(y0, s.y); y1 = math.max(y1, s.y)
			if s.bridge then nb += 1 end
		end
		out[#out + 1] = string.format("%s len %d y %.1f..%.1f maxGrade %.0f%% cut %.0f fill %.0f bridgeSamples %d", name, def.length, y0, y1, mg * 100, mc, mf, nb)
	end
	return table.concat(out, "\n")
end

return RV
