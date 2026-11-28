-- Timberline Forest Park terrain generator.
-- Plain Lua that runs in both Lua 5.3 (preview) and Luau (Studio).
-- No +=, no continue, no //, no bit32, no math.clamp/noise.
local G = {}
local floor, sqrt, abs, min, max, exp = math.floor, math.sqrt, math.abs, math.min, math.max, math.exp

local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function lerp(a, b, t) return a + (b - a) * t end
local function smooth(t) t = clamp(t, 0, 1) return t * t * (3 - 2 * t) end
G.clamp, G.lerp, G.smooth = clamp, lerp, smooth

------------------------------------------------------------------ RNG
local function newRng(seed)
	local s = seed % 2147483647
	if s <= 0 then s = s + 2147483646 end
	local r = {}
	function r.next() s = (s * 16807) % 2147483647 return s end
	function r.float() return (r.next() - 1) / 2147483646 end
	function r.range(a, b) return a + (b - a) * r.float() end
	return r
end
G.newRng = newRng

------------------------------------------------------------------ Perlin
local perm = {}
local function buildPerm(seed)
	local r = newRng(seed)
	local p = {}
	for i = 0, 255 do p[i] = i end
	for i = 255, 1, -1 do
		local j = r.next() % (i + 1)
		p[i], p[j] = p[j], p[i]
	end
	for i = 0, 511 do perm[i] = p[i % 256] end
end
local function grad(h, x, y)
	local hh = h % 8
	if hh == 0 then return x + y elseif hh == 1 then return -x + y
	elseif hh == 2 then return x - y elseif hh == 3 then return -x - y
	elseif hh == 4 then return x elseif hh == 5 then return -x
	elseif hh == 6 then return y else return -y end
end
local function noise(x, y)
	local xi = floor(x) local yi = floor(y)
	local xf = x - xi local yf = y - yi
	xi = xi % 256 yi = yi % 256
	local u = xf * xf * xf * (xf * (xf * 6 - 15) + 10)
	local v = yf * yf * yf * (yf * (yf * 6 - 15) + 10)
	local pa = perm[xi] local pb = perm[xi + 1]
	local aa = perm[pa + yi] local ab = perm[pa + yi + 1]
	local ba = perm[pb + yi] local bb = perm[pb + yi + 1]
	local g1 = grad(aa, xf, yf)
	local x1 = g1 + u * (grad(ba, xf - 1, yf) - g1)
	local g2 = grad(ab, xf, yf - 1)
	local x2 = g2 + u * (grad(bb, xf - 1, yf - 1) - g2)
	return x1 + v * (x2 - x1)
end
local function fbm(x, y, oct)
	local s, a, f, n = 0, 1, 1, 0
	for i = 1, oct do
		s = s + a * noise(x * f, y * f)
		n = n + a
		a = a * 0.5
		f = f * 2.03
	end
	return s / n
end
local function ridged(x, y, oct)
	local s, a, f, n = 0, 1, 1, 0
	for i = 1, oct do
		s = s + a * (1 - abs(noise(x * f, y * f)))
		n = n + a
		a = a * 0.5
		f = f * 2.11
	end
	return s / n
end
G.noise, G.fbm, G.ridged = noise, fbm, ridged

------------------------------------------------------------------ Layout
-- Usable new land (outer border mountains go around it).
G.WALL_X = -3456   -- outer face of the old west mountains
G.WALL_Z = -6528   -- outer face of the old north mountains
G.U_XMIN, G.U_ZMIN = -7800, -9200
G.U_ZMAX_W = -1000 -- south edge of the west block
G.U_XMAX_N = 1000  -- east edge of the north block
G.D_XMIN, G.D_ZMIN = -8600, -10000 -- outer limits of the new edge mountains
G.D_ZMAX_W = -200
G.D_XMAX_N = 1800
-- the old edge mountains between the new land and the old map are removed; the land meets the old map here
G.GATE_X = -2440   -- west edge of the old map (gateway)
G.GATE_Z = -5440   -- north edge of the old map (gateway)

-- Outer-face heights of the old walls (measured in Studio, 32-stud steps).
G.W_EDGE_Z0 = -6528
G.W_EDGE = {328,336,329,307,286,270,265,270,281,297,313,321,304,298,300,300,295,291,290,289,288,292,298,301,311,324,335,348,356,337,320,306,297,296,298,305,319,335,348,349,342,346,356,342,331,324,321,320,324,339,358,376,396,378,364,354,350,357,368,382,393,400,405,403,392,383,373,363,354,344,333,320,304,288,277,266,256,244,233,227,230,236,240,249,260,268,277,292,310,333,324,317,313,315,320,328,340,357,374,390,381,370,362,357,359,370,387,379,355,338,321,313,314,320,327,339,356,370,378,380,373,361,347,336,328,326,327,327,331,337,340,340,341,343,339,334,330,324,323,323,320,323,330,337,345,351,356,361,368,374,376,364,349,338,327,315,305,294,283,277,276,276,278,287,302,322,349,330,311,295,280,271,268,276,289,301,317,329,333,333,326,318,316,318,326,343,363,371,345,321,306,301,296,288,285,287,293,311,337,318,292,277,271,275,278}
G.N_EDGE_X0 = -3456
G.N_EDGE = {324,335,333,321,309,299,296,302,315,331,355,369,361,358,352,348,352,358,364,373,382,385,378,364,349,333,314,292,275,263,255,249,251,261,279,302,292,279,272,273,282,297,325,332,317,309,308,313,327,345,359,359,356,343,324,303,286,271,260,251,248,253,266,284,307,287,267,254,247,249,260,275,292,310,331,356,356,352,353,359,366,375,384,391,397,403,405,407,408,405,399,390,380,375,372,370,369,367,363,365,365,363,367,369,369,369,367,360,354,353,356,358,363,374,378,365,354,349,348,348,350,353,359,366,376,384,363,346,332,323,314,306,302,302,305,316,332,352,374,381,371,366,372,386,392,381,366,353,344,339,336,338,345,353,365,381,392,401,383,364,352,346,343,344,352,349,324,303,285,268,254}

-- Passes through the old walls (the parkway climbs through these).
G.PASS_W_Z = -3360   -- Ridge Pass (through the west wall)
G.PASS_N_X = -2050   -- North Pass (through the north wall)
G.PASS_H = 12        -- ground height the outer slope dips to at a pass

-- Highway loop centreline (for keeping the gateway clear).
G.HWY = {{-1794,-1006},{-1870,-1537},{-1854,-2066},{-1726,-2549},{-1524,-3083},{-1413,-3515},{-1406,-3928},{-1366,-4312},{-1226,-4626},{-1023,-4880},{-788,-5029},{-479,-5106},{-159,-5105},{238,-4991},{686,-4788}}

-- Biomes: 1 highlands, 2 canyon, 3 logging, 4 mine, 5 oak, 6 lake, 7 birch, 8 wetlands, 9 hollow, 10 gateway, 11 border
G.BIOME_NAMES = {"Pine highlands","Canyon gorge","Logging hills","Old mine","Old oak woods","Great lake","Birch valley","Wetlands","Hollow village","Gateway","Edge mountains"}
G.SEEDS = {
	{-6900,-8400,1},{-7400,-7300,1},{-5900,-8900,1},
	{-4700,-8100,2},{-3900,-8700,2},
	{-2600,-7700,3},{-1400,-8400,3},{-1600,-7000,3},
	{200,-7900,4},{-200,-8800,4},
	{-7300,-5600,5},{-7200,-4000,5},{-7400,-2700,5},{-6600,-6600,5},
	{-5500,-5400,6},{-5000,-6100,6},
	{-4000,-4500,7},{-4100,-2300,7},{-4000,-5900,7},{-3900,-3400,7},
	{-5800,-3300,8},{-5100,-2700,8},
	{-6400,-1700,9},{-5500,-1500,9},
}
-- base height, noise amplitude, ridge amount, hill density (per 1000x1000), hill hmin, hmax, tall chance
G.BP = {
	{12, 10, 1.0, 9.0, 70, 230, 0.22},
	{8, 6, 0.4, 4.5, 40, 140, 0.12},
	{2.5, 2.5, 0.2, 8.0, 40, 170, 0.20},
	{3, 2.5, 0.2, 6.0, 40, 140, 0.15},
	{2, 2, 0.15, 8.0, 30, 150, 0.20},
	{1.2, 1, 0.0, 2.0, 18, 60, 0.06},
	{1.2, 1, 0.0, 4.0, 15, 60, 0.10},
	{1, 0.6, 0.0, 1.5, 5, 14, 0.0},
	{1.5, 1.5, 0.05, 5.0, 30, 110, 0.14},
}

-- Lakes: x, z, rx, rz, water level, depth, beach(1/0), raise(1/0: built on the flat gateway)
G.LAKES = {
	{-5500,-5400,900,700,1.5,26,1,0},  -- Great Lake (water just below the ground)
	{-7250,-8750,280,180,-1,14,0,0},   -- highland lake (auto level)
	{-2500,-8200,200,140,-1,10,0,0},   -- sawmill pond
	{-3950,-1350,220,140,-1,9,0,0},    -- mill pond
	{-5600,-3000,180,120,-1,6,0,0},    -- beaver pond
	{250,-8050,260,200,-1,26,0,0},     -- flooded quarry
	{-2250,-4900,180,130,2,3,1,1},     -- gateway lake
}
-- Islands in the Great Lake: x, z, radius, height above water
G.ISLANDS = {{-5700,-5600,150,26},{-5150,-5150,95,18},{-5900,-5150,75,14}}

-- Rivers: list of points {x, z, level}; the level holds until the next point (drops = waterfalls/rapids).
-- width, depth, bank slope (higher = steeper)
G.RIVERS = {
	{w=26, d=7, bank=0.6, src=2, dst=1, pts={{-7120,-8640},{-6500,-8200},{-6000,-7950},{-5600,-7720},{-5300,-7600},{-4800,-7350},{-4300,-6900},{-4450,-6500},{-4600,-6200},{-4800,-6020},{-4950,-5950}}},
	{w=22, d=5, bank=0.45, src=1, dst=4, pts={{-6080,-4900},{-6050,-4700},{-5900,-4100},{-5750,-3500},{-5620,-3100},{-5450,-2800},{-5100,-2300},{-4800,-2050},{-4500,-1800},{-4150,-1480}}},
	{w=16, d=4, bank=0.55, dst=3, pts={{-1500,-9000},{-1700,-8750},{-1900,-8500},{-2200,-8330},{-2330,-8250}}},
}
-- the gorge: river 1 between these chain points gets steep cliff banks
G.GORGE = {x1=-5600, x2=-4300, z1=-7900, z2=-6400, bank=2.4}

-- Parkway (asphalt, players only). Closed loop + west loop. First point of loop 1 is at the gateway (fixed height).
G.ROADS = {
	{kind="park", hw=13, sh=4, grade=0.07, fixStart=0.8, fixEnd=0.8, pts={
		{-1700,-3300},{-2100,-3320},{-2440,-3335},{-2950,-3350},{-3456,-3362},{-3800,-3420},{-4050,-3700},{-4100,-4300},{-4250,-4900},{-4300,-5500},{-4250,-6150},{-4120,-6700},{-4150,-7200},{-4300,-7700},{-3600,-7800},{-2900,-7600},{-2400,-7200},{-2150,-6900},{-2060,-6528},{-2050,-6000},{-2030,-5500},{-1980,-5200},{-1950,-4700},{-1950,-4100},{-1900,-3600},{-1800,-3380},{-1700,-3300}}},
	{kind="park", hw=13, sh=4, grade=0.07, pts={
		{-4100,-4300},{-4800,-4360},{-5500,-4420},{-6200,-4300},{-6500,-3500},{-6800,-2600},{-6700,-1700},{-6000,-1450},{-5200,-1600},{-4700,-2000},{-4300,-2600},{-4100,-3200},{-4050,-3700}}},
	{kind="gravel", hw=9, sh=2, grade=0.10, pts={
		{-4300,-7700},{-5200,-8150},{-6000,-8420},{-6550,-8650},{-6860,-8770}}},
	{kind="gravel", hw=9, sh=2, grade=0.10, pts={
		{-2900,-7600},{-2600,-7850},{-2300,-7980},{-1500,-8200},{-600,-8300},{-60,-8020}}},
}
-- Trails (dirt, follow the ground). Closed loops.
G.TRAILS = {
	{name="Birch meadow (green)", grade=0.16, avoid=true, pts={{-3950,-1950},{-4350,-1700},{-4800,-2350},{-4550,-2950},{-4050,-2850},{-3920,-2350}}},
	{name="Gateway woods (green)", grade=0.16, avoid=true, pts={{-2000,-1700},{-2330,-2200},{-2330,-2900},{-2100,-3150},{-1950,-2600}}},
	{name="Wetland mud (blue)", grade=0.26, avoid=true, pts={{-5150,-3750},{-5900,-3650},{-6250,-2950},{-5750,-2400},{-5150,-2850}}},
	{name="Lakeshore oaks (blue)", grade=0.26, avoid=true, pts={{-6450,-5850},{-7200,-6050},{-7450,-5000},{-6850,-4650},{-6350,-5150}}},
	{name="Logging rocks (red)", grade=0.38, pts={{-1800,-7400},{-1200,-7700},{-600,-7300},{-1000,-6850},{-1650,-6900}}},
	{name="Oak hills (red)", grade=0.38, pts={{-7000,-3850},{-7500,-3300},{-7450,-2400},{-6950,-2650},{-6950,-3300}}},
	{name="Highland ridge (black)", grade=0.5, pts={{-6200,-8700},{-6800,-9000},{-7450,-8150},{-6950,-7600},{-6350,-7850}}},
}
-- Flat pads for landmarks: x, z, radius
G.PADS = {
	{-6750,-1800,230},  -- Hollow village
	{-4700,-4650,200},  -- Lakeside cabin village + campsite
	{-2650,-7650,220},  -- Logging camp + sawmill
	{-150,-7700,150},   -- Old mine yard
	{-6930,-8800,110},  -- Highland camp
	{-5300,-3350,150},  -- Mud bog park
	{-3700,-1700,90},   -- Mill
}

------------------------------------------------------------------ helpers
local function segDist(px, pz, ax, az, bx, bz)
	local dx, dz = bx - ax, bz - az
	local L2 = dx * dx + dz * dz
	local t = 0
	if L2 > 0 then t = clamp(((px - ax) * dx + (pz - az) * dz) / L2, 0, 1) end
	local cx, cz = ax + dx * t, az + dz * t
	local ex, ez = px - cx, pz - cz
	return sqrt(ex * ex + ez * ez), t
end
G.segDist = segDist

-- spatial buckets for segments
local BK = 256
local function bkey(ix, iz) return ix * 100000 + iz end
local function addSegToBuckets(b, seg, pad)
	local x1 = min(seg.ax, seg.bx) - pad local x2 = max(seg.ax, seg.bx) + pad
	local z1 = min(seg.az, seg.bz) - pad local z2 = max(seg.az, seg.bz) + pad
	for ix = floor(x1 / BK), floor(x2 / BK) do
		for iz = floor(z1 / BK), floor(z2 / BK) do
			local k = bkey(ix, iz)
			local l = b[k]
			if not l then l = {} b[k] = l end
			l[#l + 1] = seg
		end
	end
end
local function nearestSeg(b, x, z, maxd)
	local l = b[bkey(floor(x / BK), floor(z / BK))]
	if not l then return nil end
	local best, bd, bt = nil, maxd, 0
	for i = 1, #l do
		local s = l[i]
		local d, t = segDist(x, z, s.ax, s.az, s.bx, s.bz)
		if d < bd then best, bd, bt = s, d, t end
	end
	return best, bd, bt
end

------------------------------------------------------------------ land
local function edgeLookup(arr, v0, v)
	local f = (v - v0) / 32
	local i = floor(f)
	local t = f - i
	local a = arr[clamp(i + 1, 1, #arr)]
	local b = arr[clamp(i + 2, 1, #arr)]
	return a + (b - a) * t
end

function G.inU(x, z)
	if x >= G.U_XMIN and x <= G.WALL_X and z >= G.U_ZMIN and z <= G.U_ZMAX_W then return true end
	if x >= G.WALL_X and x <= G.U_XMAX_N and z >= G.U_ZMIN and z <= G.WALL_Z then return true end
	return false
end
-- distance outside the usable land (0 inside); only towards the outer border
local function outDist(x, z)
	local d = 1e9
	-- west block rect
	local dx = max(G.U_XMIN - x, 0, x - G.GATE_X)
	local dz = max(G.U_ZMIN - z, 0, z - G.U_ZMAX_W)
	d = min(d, sqrt(dx * dx + dz * dz))
	dx = max(G.WALL_X - x, 0, x - G.U_XMAX_N)
	dz = max(G.U_ZMIN - z, 0, z - G.GATE_Z)
	d = min(d, sqrt(dx * dx + dz * dz))
	return d
end
-- distance inside the usable land to an outer border edge
local function inDist(x, z)
	local d = min(x - G.U_XMIN, z - G.U_ZMIN)
	if x < G.GATE_X then d = min(d, G.U_ZMAX_W - z) end
	if z < G.GATE_Z then d = min(d, G.U_XMAX_N - x) end
	return max(d, 0)
end
function G.inDomain(x, z)
	if x >= G.D_XMIN and x < G.WALL_X and z >= G.D_ZMIN and z < G.D_ZMAX_W then return true end
	if x >= G.WALL_X and x < G.D_XMAX_N and z >= G.D_ZMIN and z < G.WALL_Z then return true end
	-- the old wall footprints (now forest)
	if x >= G.WALL_X and x < G.GATE_X and z >= G.WALL_Z and z < G.U_ZMAX_W then return true end
	if x >= G.WALL_X and x < G.U_XMAX_N and z >= G.WALL_Z and z < G.GATE_Z then return true end
	return false
end
-- inside one of the removed wall footprints
function G.inWallFootprint(x, z)
	if x >= G.WALL_X and x < G.GATE_X and z >= G.WALL_Z and z < G.U_ZMAX_W then return true end
	if x >= G.WALL_X and x < G.U_XMAX_N and z >= G.WALL_Z and z < G.GATE_Z then return true end
	return false
end

local biomeW = {}
local function biomeWeights(x, z)
	local wx = x + 380 * noise(x / 1700 + 11.3, z / 1700 + 7.1)
	local wz = z + 380 * noise(x / 1700 + 51.7, z / 1700 + 23.9)
	local dmin, bmin = 1e9, 1
	local ds = {}
	for i = 1, #G.SEEDS do
		local s = G.SEEDS[i]
		local dx, dz = wx - s[1], wz - s[2]
		local d = sqrt(dx * dx + dz * dz)
		ds[i] = d
		if d < dmin then dmin, bmin = d, s[3] end
	end
	for b = 1, 9 do biomeW[b] = 0 end
	local tot = 0
	for i = 1, #G.SEEDS do
		local e = ds[i] - dmin
		if e < 1600 then
			local w = exp(-e / 260)
			local b = G.SEEDS[i][3]
			biomeW[b] = biomeW[b] + w
			tot = tot + w
		end
	end
	for b = 1, 9 do biomeW[b] = biomeW[b] / tot end
	return bmin
end

-- hills
G.hills = {}
local hillB = {}
local HB = 512
local function hillsAt(x, z)
	local l = hillB[bkey(floor(x / HB), floor(z / HB))]
	if not l then return 0 end
	local hmax, hsum = 0, 0
	for i = 1, #l do
		local h = l[i]
		local dx, dz = x - h.x, z - h.z
		local d2 = dx * dx + dz * dz
		if d2 < h.r2max then
			local d = sqrt(d2) * (1 + 0.22 * noise(x / 210 + h.nx, z / 210 + h.nz))
			local s = d / h.r
			if s < 1 then
				local q = 1 - s * s
				local v = h.h * q * q
				hsum = hsum + v
				if v > hmax then hmax = v end
			end
		end
	end
	return hmax + 0.4 * (hsum - hmax)
end

-- raw land (before water, roads)
function G.land(x, z)
	local biome = biomeWeights(x, z)
	local base, amp, rid = 0, 0, 0
	for b = 1, 9 do
		local w = biomeW[b]
		if w > 0.001 then
			local p = G.BP[b]
			base = base + w * p[1]
			amp = amp + w * p[2]
			rid = rid + w * p[3]
		end
	end
	local h = base + amp * fbm(x / 950 + 3.7, z / 950 + 9.2, 4)
	if rid > 0.01 then
		local r = ridged(x / 760 + 31.1, z / 760 + 17.3, 3)
		h = h + rid * r * r * 110
	end
	h = h + hillsAt(x, z)
	h = h + 1.2 * fbm(x / 140 + 71.3, z / 140 + 5.9, 3)
	-- outer border mountains
	local dout = outDist(x, z)
	if dout > 0 then
		local t = smooth(dout / 760)
		local rr = ridged(x / 520 + 91.7, z / 520 + 61.3, 4)
		h = h + 70 + 40 * ridged(x / 400 + 5.5, z / 400 + 8.8, 2)
		h = h + t * (400 + 230 * rr * rr + 60 * fbm(x / 300, z / 300, 3))
		biome = 11
	else
		local din = inDist(x, z)
		if din < 450 then
			local t = 1 - din / 450
			h = h + t * t * (70 + 40 * ridged(x / 400 + 5.5, z / 400 + 8.8, 2))
		end
	end
	-- blend down to the old map's ground near where they meet
	local bx, bz = G.GATE_X, clamp(z, G.GATE_Z, G.U_ZMAX_W)
	local d1 = sqrt((x - bx) ^ 2 + (z - bz) ^ 2)
	local cx, cz = clamp(x, G.GATE_X, G.U_XMAX_N), G.GATE_Z
	local d2 = sqrt((x - cx) ^ 2 + (z - cz) ^ 2)
	local dg, px, pz = d1, bx, bz
	if d2 < d1 then dg, px, pz = d2, cx, cz end
	if dg < 700 then
		local gl = G.gatewayHeight(px, pz)
		h = lerp(gl, h, smooth(dg / 700))
	end
	return h, biome
end

------------------------------------------------------------------ water
local riverB = {}
local lakeList = {}
local function lakeS(L, x, z)
	local dx, dz = (x - L.x) / L.rx, (z - L.z) / L.rz
	local s = sqrt(dx * dx + dz * dz)
	return s * (1 + 0.12 * noise(x / 260 + L.nx, z / 260 + L.nz))
end

-- returns capped height, water level (or nil), flags
local function waterCap(x, z, h, inTrail, inRoad)
	local wl = nil
	local flag = 0 -- 1 lake/pond water, 2 beach, 3 river water, 4 river bank, 5 gorge wall
	for i = 1, #lakeList do
		local L = lakeList[i]
		local dx, dz = x - L.x, z - L.z
		if abs(dx) < L.rx * 2.6 and abs(dz) < L.rz * 2.6 then
			local s = lakeS(L, x, z)
			local cap
			if s < 1 then
				cap = L.w - L.d * (1 - s * s) - 0.6
				if L.raise == 1 then cap = max(cap, 0.5) end
				wl = L.w
				flag = 1
			else
				local R = (L.rx + L.rz) * 0.5
				local e = (s - 1) / 1.5
				cap = L.w + 0.8 + (s - 1) * R * 0.16 + e * e * e * 900
				if s < 1.12 then
					if L.beach == 1 then flag = 2 end
				end
			end
			if L.raise == 1 then
				-- gateway lake: build up a low bank on the flat ground
				if s >= 1 and s < 1.6 then
					h = max(h, L.w + 2.5 - (s - 1) * 4)
				end
			end
			if cap < h then h = cap end
			if s >= 1 and s < 1.1 and h < L.w + 0.8 then h = L.w + 0.8 end
		end
	end
	for i = 1, #G.ISLANDS do
		local I = G.ISLANDS[i]
		local dx, dz = x - I[1], z - I[2]
		local d = sqrt(dx * dx + dz * dz) * (1 + 0.2 * noise(x / 90 + i, z / 90))
		if d < I[3] then
			local q = 1 - (d / I[3]) * (d / I[3])
			local LW = lakeList[1].w
			local ih = LW - 12 + (I[4] + 12) * q
			if ih > h then h = ih end
			if ih > LW + 0.5 then wl = nil flag = 0 end
		end
	end
	local seg, d, t = nearestSeg(riverB, x, z, 400)
	if seg then
		local R = seg.river
		local lev = seg.level
		local w = R.w * (1 + 0.18 * noise(x / 150 + 9.1, z / 150 + 3.3))
		local depth = R.d
		local bank = R.bank
		if seg.gorge then bank = G.GORGE.bank end
		if inRoad then bank = max(bank, 1.5) end
		if inTrail then depth = 2.2 bank = min(bank, 0.3) end
		local cap
		if d < w then
			local q = d / w
			cap = lev - depth * (1 - q * q) - 0.6
			if wl == nil or lev > wl then wl = lev end
			flag = 3
		else
			local e = (d - w) / (380 - w)
			cap = lev + 0.8 + (d - w) * bank + e * e * e * 900
			if d < w + 10 and flag == 0 then flag = 4 end
			if seg.gorge and d < w + 140 and flag == 0 then flag = 5 end
		end
		if cap < h then h = cap end
		if d >= w and d < w + 14 and h < lev + 0.8 and wl == nil then h = lev + 0.8 end
	end
	return h, wl, flag
end

------------------------------------------------------------------ roads and trails
local roadB, trailB = {}, {}
local function buildPath(path, isTrail, segBuckets, pad)
	local pts = path.pts
	-- sample along polyline every 8 studs
	local S = {}
	for i = 1, #pts - 1 do
		local ax, az, bx, bz = pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2]
		local L = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
		local n = max(1, floor(L / 8))
		for k = 0, n - 1 do
			local t = k / n
			S[#S + 1] = {x = ax + (bx - ax) * t, z = az + (bz - az) * t}
		end
	end
	S[#S + 1] = {x = pts[#pts][1], z = pts[#pts][2]}
	-- raw heights: land + water caps; inside the old walls the height is free
	for i = 1, #S do
		local p = S[i]
		if G.inDomain(p.x, p.z) then
			local h = G.land(p.x, p.z)
			local wl
			h, wl = waterCap(p.x, p.z, h, false, false)
			p.raw = h
			if wl then
				if isTrail then p.raw = wl + 1 else p.raw = wl + 12 p.cross = wl + 12 end
			end
		else
			p.raw = G.gatewayHeight(p.x, p.z)
		end
	end
	if path.fixStart then S[1].raw = path.fixStart end
	if path.fixEnd then S[#S].raw = path.fixEnd end
	-- fill free spans by straight lines
	local i = 1
	while i <= #S do
		if S[i].raw == nil then
			local j = i
			while j <= #S and S[j].raw == nil do j = j + 1 end
			local a = S[i - 1] and S[i - 1].raw or (S[j] and S[j].raw) or 0
			local b = S[j] and S[j].raw or a
			for k = i, j - 1 do S[k].raw = lerp(a, b, (k - i + 1) / (j - i + 1)) end
			i = j
		else
			i = i + 1
		end
	end
	-- smooth
	local win = isTrail and 4 or 14
	local P = {}
	for k = 1, #S do
		local s, n = 0, 0
		for m = max(1, k - win), min(#S, k + win) do s = s + S[m].raw n = n + 1 end
		P[k] = s / n
	end
	local n = #S
	local g = path.grade * 8
	local Lb, Ub = {}, {}
	for k = 1, n do
		Lb[k] = -1e9 Ub[k] = 1e9
		if S[k].cross then Lb[k] = S[k].cross end
	end
	if path.fixStart then Lb[1] = path.fixStart Ub[1] = path.fixStart end
	if path.fixEnd then Lb[n] = path.fixEnd Ub[n] = path.fixEnd end
	for k = 2, n do Lb[k] = max(Lb[k], Lb[k - 1] - g) Ub[k] = min(Ub[k], Ub[k - 1] + g) end
	for k = n - 1, 1, -1 do Lb[k] = max(Lb[k], Lb[k + 1] - g) Ub[k] = min(Ub[k], Ub[k + 1] + g) end
	for k = 1, n do P[k] = clamp(P[k], Lb[k], max(Lb[k], Ub[k])) end
	for it = 1, 4 do
		for k = 2, n do P[k] = clamp(P[k], P[k - 1] - g, P[k - 1] + g) end
		for k = n - 1, 1, -1 do P[k] = clamp(P[k], P[k + 1] - g, P[k + 1] + g) end
	end
	path.samples = S
	path.prof = P
	for k = 1, #S - 1 do
		local seg = {ax = S[k].x, az = S[k].z, bx = S[k + 1].x, bz = S[k + 1].z, ya = P[k], yb = P[k + 1], path = path}
		addSegToBuckets(segBuckets, seg, pad)
	end
end

local function pathApply(b, x, z, h, maxd)
	local seg, d, t = nearestSeg(b, x, z, maxd)
	if not seg then return h, nil, 1e9 end
	local P = seg.path
	local y = seg.ya + (seg.yb - seg.ya) * t
	local flat = P.hw + P.sh
	if d <= flat then
		return y - 0.15, P, d
	end
	local bw = min(8 + abs(h - y) * 1.1, maxd - flat - 6)
	local u = (d - flat) / bw
	if u < 1 then return lerp(y - 0.15, h, smooth(u)), P, d end
	return h, P, d
end

------------------------------------------------------------------ gateway (inside the old walls)
local function hwyDist(x, z)
	local d = 1e9
	for i = 1, #G.HWY - 1 do
		local a, b = G.HWY[i], G.HWY[i + 1]
		local dd = segDist(x, z, a[1], a[2], b[1], b[2])
		if dd < d then d = dd end
	end
	return d
end
function G.gatewayHeight(x, z)
	if x > -780 then return 0 end
	local dh = hwyDist(x, z)
	local c = smooth((dh - 110) / 170)
	if c <= 0 then return 0 end
	-- stays at the old map's level: a gentle 0-2.5 stud roll, fading out at the edges
	c = c * smooth((-1000 - z) / 350) * smooth((-780 - x) / 250)
	local h = 1.2 + 2.5 * fbm(x / 420 + 13.1, z / 420 + 2.7, 3) + 0.6 * fbm(x / 90, z / 90, 2)
	return max(0, h) * c
end
function G.inGateway(x, z)
	return x > -2480 and x < -700 and z > -5640 and z < -1000
end

------------------------------------------------------------------ init
function G.init(seed)
	seed = seed or 4217
	buildPerm(seed)
	local rng = newRng(seed * 7 + 1)
	-- lakes
	lakeList = {}
	for i = 1, #G.LAKES do
		local L = G.LAKES[i]
		lakeList[#lakeList + 1] = {x = L[1], z = L[2], rx = L[3], rz = L[4], w = L[5], d = L[6], beach = L[7], raise = L[8], nx = i * 3.1, nz = i * 7.3}
	end
	riverB = {}
	-- hills
	G.hills = {}
	hillB = {}
	local area = (G.WALL_X - G.U_XMIN) * (G.U_ZMAX_W - G.U_ZMIN) + (G.U_XMAX_N - G.WALL_X) * (G.WALL_Z - G.U_ZMIN)
	local tries = floor(area / 1e6 * 60)
	local bigLeft = 11
	for k = 1, tries + 400 do
		local x, z
		local big = false
		if k <= 400 then
			big = bigLeft > 0
		end
		if k > 400 or big then
		if rng.float() < 0.75 then
			x = rng.range(G.U_XMIN, G.WALL_X) z = rng.range(G.U_ZMIN, G.U_ZMAX_W)
		else
			x = rng.range(G.WALL_X, G.U_XMAX_N) z = rng.range(G.U_ZMIN, G.WALL_Z)
		end
		local b = biomeWeights(x, z)
		local p = G.BP[b]
		local accept = rng.float() < p[4] / 30
		local hh = p[5] + (p[6] - p[5]) * (rng.float() ^ 1.6)
		local tall = rng.float() < p[7]
		if tall then hh = hh * rng.range(1.7, 2.6) end
		local r = max(110, hh * rng.range(2.6, 4.2))
		if tall then r = r * 0.85 end
		if big then
			accept = (b == 1 or b == 3 or b == 5 or b == 9 or b == 4)
			hh = rng.range(220, 390)
			r = hh * rng.range(2.5, 3.1)
			tall = true
		end
		local nx, nz = rng.range(0, 200), rng.range(0, 200)
		if accept then
			-- keep off lakes, rivers, roads, pads
			local ok = true
			for i = 1, #lakeList do
				local L = lakeList[i]
				if lakeS(L, x, z) < 1.25 + r / ((L.rx + L.rz) * 0.5) then ok = false end
			end
			if ok then
				for ri = 1, #G.RIVERS do
					local R = G.RIVERS[ri]
					for i = 1, #R.pts - 1 do
						local a, c = R.pts[i], R.pts[i + 1]
						if segDist(x, z, a[1], a[2], c[1], c[2]) < r * 0.75 + 60 then ok = false end
					end
				end
			end
			if ok then
				for pi = 1, #G.ROADS do
					local P = G.ROADS[pi].pts
					for i = 1, #P - 1 do
						if segDist(x, z, P[i][1], P[i][2], P[i + 1][1], P[i + 1][2]) < r * 0.8 + 40 then ok = false end
					end
				end
			end
			if ok then
				for i = 1, #G.PADS do
					local q = G.PADS[i]
					local dx, dz = x - q[1], z - q[2]
					if sqrt(dx * dx + dz * dz) < q[3] + r * 0.8 then ok = false end
				end
			end
			if ok then
				for ti = 1, #G.TRAILS do
					local T = G.TRAILS[ti]
					if T.avoid then
						local P = T.pts
						for i = 1, #P do
							local Q = P[i % #P + 1]
							if segDist(x, z, P[i][1], P[i][2], Q[1], Q[2]) < r * 0.85 + 30 then ok = false end
						end
					end
				end
			end
			if ok then
				for i = 1, #G.hills do
					local o = G.hills[i]
					local dx, dz = x - o.x, z - o.z
					if sqrt(dx * dx + dz * dz) < (o.r + r) * 0.36 then ok = false end
				end
			end
			if ok then
				if big then bigLeft = bigLeft - 1 end
				local h = {x = x, z = z, h = hh, r = r, r2max = (r * 1.3) ^ 2, nx = nx, nz = nz, tall = tall}
				G.hills[#G.hills + 1] = h
				local R = r * 1.3
				for ix = floor((x - R) / HB), floor((x + R) / HB) do
					for iz = floor((z - R) / HB), floor((z + R) / HB) do
						local kk = bkey(ix, iz)
						if not hillB[kk] then hillB[kk] = {} end
						local l = hillB[kk]
						l[#l + 1] = h
					end
				end
			end
		end
		end
	end
	-- lake levels from the ground around them (auto lakes)
	for i = 1, #lakeList do
		local L = lakeList[i]
		if L.w < 0 then
			local lo = 1e9
			for a = 0, 15 do
				local ang = a * 0.392699
				local hh = G.land(L.x + math.cos(ang) * L.rx * 1.15, L.z + math.sin(ang) * L.rz * 1.15)
				if hh < lo then lo = hh end
			end
			L.w = floor((lo - 2) * 2) / 2
			if i == 6 then L.w = floor((lo - 9) * 2) / 2 end -- the quarry sits lower in its pit
		end
	end
	-- river levels: flat stretches stepping down, always below the ground beside them
	for ri = 1, #G.RIVERS do
		local R = G.RIVERS[ri]
		local lev = {}
		local cur = 1e9
		if R.src then cur = lakeList[R.src].w end
		for i = 1, #R.pts - 1 do
			local a, b = R.pts[i], R.pts[i + 1]
			local L = sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
			local n = max(1, floor(L / 16))
			local lo = 1e9
			for k = 0, n do
				local t = k / n
				local hh = G.land(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)
				if hh < lo then lo = hh end
			end
			cur = min(cur, floor((lo - 3) / 2) * 2)
			lev[i] = cur
		end
		if R.dst then
			local D = lakeList[R.dst]
			if D.w > lev[#lev] then D.w = lev[#lev] end
			for i = 1, #lev do if lev[i] < D.w then lev[i] = D.w end end
		end
		R.levels = lev
		for i = 1, #R.pts - 1 do
			local a, b = R.pts[i], R.pts[i + 1]
			local mx, mz = (a[1] + b[1]) / 2, (a[2] + b[2]) / 2
			local gz = (ri == 1 and mx > G.GORGE.x1 and mx < G.GORGE.x2 and mz > G.GORGE.z1 and mz < G.GORGE.z2)
			addSegToBuckets(riverB, {ax = a[1], az = a[2], bx = b[1], bz = b[2], level = lev[i], river = R, gorge = gz}, 400)
		end
	end
	-- the beaver pond sits on the lower river: same water level
	do
		local B = lakeList[5]
		local seg = nearestSeg(riverB, B.x, B.z, 400)
		if seg then B.w = seg.level end
	end
	-- pads: flat height from raw land at the centre
	G.padList = {}
	for i = 1, #G.PADS do
		local q = G.PADS[i]
		local h = G.land(q[1], q[2])
		G.padList[i] = {x = q[1], z = q[2], r = q[3], h = h}
	end
	-- ponds (random)
	G.ponds = {}
	local prng = newRng(seed * 13 + 5)
	local att = 0
	while #G.ponds < 26 and att < 4000 do
		att = att + 1
		local x, z
		if prng.float() < 0.8 then
			x = prng.range(G.U_XMIN + 500, G.WALL_X - 300) z = prng.range(G.U_ZMIN + 500, G.U_ZMAX_W - 400)
		else
			x = prng.range(G.WALL_X + 200, G.U_XMAX_N - 500) z = prng.range(G.U_ZMIN + 500, G.WALL_Z - 300)
		end
		local r = prng.range(28, 85)
		local h0 = G.land(x, z)
		local lo, hi = h0, h0
		for a = 0, 7 do
			local ang = a * 0.785398
			local hh = G.land(x + math.cos(ang) * r * 1.4, z + math.sin(ang) * r * 1.4)
			lo = min(lo, hh) hi = max(hi, hh)
		end
		local ok = (hi - lo) < r * 0.18
		if ok then
			for i = 1, #lakeList do if lakeS(lakeList[i], x, z) < 1.6 then ok = false end end
		end
		if ok then
			for i = 1, #G.ponds do
				local o = G.ponds[i]
				if (x - o.x) ^ 2 + (z - o.z) ^ 2 < 600 * 600 then ok = false end
			end
		end
		if ok then
			for pi = 1, #G.ROADS do
				local P = G.ROADS[pi].pts
				for i = 1, #P - 1 do
					if segDist(x, z, P[i][1], P[i][2], P[i + 1][1], P[i + 1][2]) < r + 110 then ok = false end
				end
			end
			for ri = 1, #G.RIVERS do
				local R = G.RIVERS[ri]
				for i = 1, #R.pts - 1 do
					local a, c = R.pts[i], R.pts[i + 1]
					if segDist(x, z, a[1], a[2], c[1], c[2]) < r + 120 then ok = false end
				end
			end
			for i = 1, #G.PADS do
				local q = G.PADS[i]
				if sqrt((x - q[1]) ^ 2 + (z - q[2]) ^ 2) < q[3] + r + 60 then ok = false end
			end
		end
		if ok then
			G.ponds[#G.ponds + 1] = {x = x, z = z, r = r, w = lo - 1.2}
		end
	end
	for i = 1, #G.ponds do
		local o = G.ponds[i]
		lakeList[#lakeList + 1] = {x = o.x, z = o.z, rx = o.r, rz = o.r * prng.range(0.65, 1.0), w = o.w, d = prng.range(5, 9), beach = 0, raise = 0, nx = i * 5.7, nz = i * 2.9, pond = true}
	end
	-- roads and trails (profiles need the land + water)
	roadB, trailB = {}, {}
	for i = 1, #G.ROADS do
		local Rd = G.ROADS[i]
		if i > 1 then
			-- a road that starts or ends on an earlier road takes that road's height there (no step at junctions)
			local function snap(px, pz)
				for j = 1, i - 1 do
					local Q = G.ROADS[j]
					for k = 1, #Q.samples do
						local sm = Q.samples[k]
						if (sm.x - px) ^ 2 + (sm.z - pz) ^ 2 < 64 then return Q.prof[k] end
					end
				end
				return nil
			end
			Rd.fixStart = Rd.fixStart or snap(Rd.pts[1][1], Rd.pts[1][2])
			Rd.fixEnd = Rd.fixEnd or snap(Rd.pts[#Rd.pts][1], Rd.pts[#Rd.pts][2])
		end
		buildPath(Rd, false, roadB, 205)
	end
	for i = 1, #G.TRAILS do
		local T = G.TRAILS[i]
		T.hw = 5 T.sh = 1
		local pts = {}
		for k = 1, #T.pts do pts[k] = T.pts[k] end
		pts[#pts + 1] = T.pts[1]
		T.pts = pts
		buildPath(T, true, trailB, 75)
	end
end

------------------------------------------------------------------ main sample
-- Materials: 1 Grass, 2 LeafyGrass, 3 Ground, 4 Mud, 5 Rock, 6 Slate, 7 Sand, 8 Pebble, 9 Snow, 10 Asphalt, 11 Limestone, 12 Basalt
-- returns height, waterLevel or nil, material (before slope rules), biome, flags table-free: kind (0 land, 1 road, 2 gravel, 3 trail)
function G.sample(x, z)
	local h, biome, wl, flag
	local gate = false
	if G.inDomain(x, z) then
		h, biome = G.land(x, z)
		-- pads
		for i = 1, #G.padList do
			local q = G.padList[i]
			local dx, dz = x - q.x, z - q.z
			local d = sqrt(dx * dx + dz * dz)
			if d < q.r * 1.9 then
				local t = smooth((d - q.r) / (q.r * 0.9))
				h = lerp(q.h, h, t)
			end
		end
	else
		biome = 10
		gate = true
		h = G.gatewayHeight(x, z)
	end
	-- water first (shape the valleys), then roads/trails, then water again so bridges/fords stay open
	h, wl, flag = waterCap(x, z, h, false, false)
	local kind = 0
	local th, TP, tdist = pathApply(trailB, x, z, h, 70)
	if TP and tdist <= TP.hw then kind = 3 end
	h = th
	local rh, RP, rdist = pathApply(roadB, x, z, h, 200)
	if RP and rdist <= RP.hw + RP.sh then
		kind = (RP.kind == "park") and 1 or 2
		if rdist > RP.hw then kind = kind + 10 end -- shoulder
	end
	h = rh
	h, wl, flag = waterCap(x, z, h, kind == 3, kind == 1 or kind == 2 or kind == 11 or kind == 12)
	if gate and h < 0.5 and wl == nil then h = 0 end
	-- material
	local m
	if kind == 1 then m = 10
	elseif kind == 2 then m = 8
	elseif kind == 11 or kind == 12 then m = 8
	elseif kind == 3 then m = 3
	elseif flag == 1 then m = 3
	elseif flag == 2 then m = 7
	elseif flag == 3 then m = 8
	elseif flag == 4 then m = 8
	else
		local v = noise(x / 160 + 41.1, z / 160 + 13.7)
		local v2 = noise(x / 55 + 7.7, z / 55 + 3.1)
		if biome == 1 then m = (v > 0.35) and 5 or 1
		elseif biome == 2 then m = (v > 0.25) and 11 or 1
		elseif biome == 3 then m = (v > 0.3 and v2 > 0) and 3 or 1
		elseif biome == 4 then m = (v > 0.1) and 3 or ((v2 > 0.3) and 8 or 1)
		elseif biome == 5 then m = (v > 0.38) and 3 or 2
		elseif biome == 6 then m = (v > 0.4) and 2 or 1
		elseif biome == 7 then m = (v2 > 0.45) and 3 or 1
		elseif biome == 8 then m = (v > 0.3) and 4 or ((v2 > 0.25) and 3 or 2)
		elseif biome == 9 then m = (v > 0.3) and 3 or 1
		elseif biome == 10 then m = (v > 0.3) and 2 or 1
		else m = (h > 470) and 9 or ((v > 0) and 5 or 1) end
		if flag == 5 then m = 5 end
		-- mud bog park
		local q = G.PADS[6]
		if (x - q[1]) ^ 2 + (z - q[2]) ^ 2 < q[3] * q[3] then m = 4 end
	end
	return h, wl, m, biome, kind
end

-- road under a point (for cutting the passes): y, distance, half width, shoulder
function G.roadInfo(x, z)
	local seg, d, t = nearestSeg(roadB, x, z, 200)
	if not seg then return nil end
	local P = seg.path
	return seg.ya + (seg.yb - seg.ya) * t, d, P.hw, P.sh
end

-- distance past the edge of the nearest road (flat part incl. shoulder) and trail; big number when far
function G.pathClear(x, z)
	local dr, dt = 1e9, 1e9
	local seg, d = nearestSeg(roadB, x, z, 200)
	if seg then dr = d - (seg.path.hw + seg.path.sh) end
	local seg2, d2 = nearestSeg(trailB, x, z, 70)
	if seg2 then dt = d2 - seg2.path.hw end
	return dr, dt
end
G.hwyDist = function(x, z) return hwyDist(x, z) end

return G
