-- MountainTerrain: builds the Ashfell range (Part A) and later the Southern range (Part B) with Roblox Terrain.
-- Use: clone DevTools to ServerStorage.TmpTools, MT = require(clone.MountainTerrain), MT.buildMask(), then MT.chunks("A") / MT.writeChunk(...).
local MT = {}
local T = workspace.Terrain
local noise = math.noise
local M = Enum.Material
local function ss(a, b, x) local t = math.clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
MT.ss = ss

MT.G = 16
MT.bounds = { x0 = -3456, x1 = 4608, z0 = 896, z1 = 9472 }

-- Part A peaks (world x, z, height H, radius R)
MT.peaksA = {
	{ x = -500, z = 3385, H = 300, R = 650, name = "SouthWest" },
	{ x = 1300, z = 2924, H = 230, R = 520, name = "Middle" },
	{ x = -996, z = 2342, H = 200, R = 480, name = "West" },
	{ x = 1900, z = 2542, H = 220, R = 460, name = "East" },
}
MT.ashfell = { x = 396, z = 2003, r0 = 170, r1 = 380, h = 24 }
MT.snowline = 330

function MT.buildMask()
	local b, G = MT.bounds, MT.G
	local nx = math.floor((b.x1 - b.x0) / G) + 1
	local nz = math.floor((b.z1 - b.z0) / G) + 1
	local hw = table.create(nx * nz, false)
	local function mark(x, z)
		local i = math.floor((x - b.x0) / G)
		local k = math.floor((z - b.z0) / G)
		if i >= 0 and i < nx and k >= 0 and k < nz then hw[k * nx + i + 1] = true end
	end
	local cnt = 0
	for _, d in ipairs(workspace.Roads.Highway:GetDescendants()) do
		cnt += 1
		if cnt % 3000 == 0 then task.wait() end
		if d:IsA("BasePart") and d.Transparency < 1 then
			local p = d.Position
			if p.X > b.x0 - 300 and p.X < b.x1 + 300 and p.Z > b.z0 - 300 and p.Z < b.z1 + 300 then
				local s, cf = d.Size, d.CFrame
				local stx = math.max(1, math.ceil(s.X / 8))
				local stz = math.max(1, math.ceil(s.Z / 8))
				for a = 0, stx do
					for c = 0, stz do
						local w = cf * Vector3.new((a / stx - 0.5) * s.X, 0, (c / stz - 0.5) * s.Z)
						mark(w.X, w.Z)
					end
				end
			end
		end
	end
	local INF = 1e9
	local dist = table.create(nx * nz, INF)
	for id = 1, nx * nz do if hw[id] then dist[id] = 0 end end
	local a, d2 = G, G * 1.41421
	for k = 0, nz - 1 do
		for i = 0, nx - 1 do
			local id = k * nx + i + 1
			local v = dist[id]
			if i > 0 then v = math.min(v, dist[id - 1] + a) end
			if k > 0 then
				v = math.min(v, dist[id - nx] + a)
				if i > 0 then v = math.min(v, dist[id - nx - 1] + d2) end
				if i < nx - 1 then v = math.min(v, dist[id - nx + 1] + d2) end
			end
			dist[id] = v
		end
	end
	for k = nz - 1, 0, -1 do
		for i = nx - 1, 0, -1 do
			local id = k * nx + i + 1
			local v = dist[id]
			if i < nx - 1 then v = math.min(v, dist[id + 1] + a) end
			if k < nz - 1 then
				v = math.min(v, dist[id + nx] + a)
				if i < nx - 1 then v = math.min(v, dist[id + nx + 1] + d2) end
				if i > 0 then v = math.min(v, dist[id + nx - 1] + d2) end
			end
			dist[id] = v
		end
	end
	-- inside the South Ring: flood fill from the middle of the range without crossing the highway
	local inside = table.create(nx * nz, false)
	local si = math.floor((400 - b.x0) / G)
	local sk = math.floor((2500 - b.z0) / G)
	local q = { sk * nx + si + 1 }
	inside[q[1]] = true
	local h = 1
	local offs = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
	while h <= #q do
		local id = q[h]
		h += 1
		local i = (id - 1) % nx
		local k = (id - 1) // nx
		for _, o in ipairs(offs) do
			local ii, kk = i + o[1], k + o[2]
			if ii >= 0 and ii < nx and kk >= 0 and kk < nz then
				local j = kk * nx + ii + 1
				if not inside[j] and not hw[j] then
					inside[j] = true
					q[#q + 1] = j
				end
			end
		end
	end
	MT.mask = { nx = nx, nz = nz, dist = dist, inside = inside, hw = hw }
	local nIn = 0
	for id = 1, nx * nz do if inside[id] then nIn += 1 end end
	return nx, nz, nIn
end

function MT.sampleDist(x, z)
	local m, b, G = MT.mask, MT.bounds, MT.G
	local fx = (x - b.x0) / G
	local fz = (z - b.z0) / G
	local i = math.clamp(math.floor(fx), 0, m.nx - 2)
	local k = math.clamp(math.floor(fz), 0, m.nz - 2)
	local tx = math.clamp(fx - i, 0, 1)
	local tz = math.clamp(fz - k, 0, 1)
	local id = k * m.nx + i + 1
	local d00, d10, d01, d11 = m.dist[id], m.dist[id + 1], m.dist[id + m.nx], m.dist[id + m.nx + 1]
	return (d00 * (1 - tx) + d10 * tx) * (1 - tz) + (d01 * (1 - tx) + d11 * tx) * tz
end

function MT.isInside(x, z)
	local m, b, G = MT.mask, MT.bounds, MT.G
	local i = math.floor((x - b.x0) / G)
	local k = math.floor((z - b.z0) / G)
	if i < 0 or i >= m.nx or k < 0 or k >= m.nz then return false end
	return m.inside[k * m.nx + i + 1]
end

-- raised parts of the villages (creator 2026-11-13: "some part of the villages slightly higher"):
-- smooth plateaus { x, z, r0 = flat top radius, r1 = edge of the blend, dh = how much higher }
MT.villageTerr = {
	{ x = 520, z = 1655, r0 = 70, r1 = 230, dh = 18, name = "Upper Ashfell" },
	{ x = 705, z = 1925, r0 = 40, r1 = 120, dh = 14, name = "Ashfell church knoll" },
	{ x = 115, z = 1760, r0 = 60, r1 = 180, dh = 16, name = "Mill Hill" },
	-- Gorsedale, up at the high pass (creator 05:11: "on the mountains")
	{ x = -760, z = 7020, r0 = 60, r1 = 180, dh = 20, name = "Gorsedale Fellside" },
	{ x = -420, z = 7385, r0 = 50, r1 = 150, dh = 16, name = "Gorsedale Knoll" },
}
function MT.villageRaise(x, z)
	local add = 0
	for _, t in ipairs(MT.villageTerr) do
		local d = math.sqrt((x - t.x) ^ 2 + (z - t.z) ^ 2)
		if d < t.r1 then add += t.dh * (1 - ss(t.r0, t.r1, d)) end
	end
	return add
end

-- Part A height (studs above ground)
function MT.hA(x, z)
	if not MT.isInside(x, z) then return 0 end
	local hm = ss(40, 280, MT.sampleDist(x, z))
	if hm <= 0 then return 0 end
	local foot = ss(1040, 1500, z) * (16 + 12 * noise(x / 260, z / 260, 1.3))
	local rng = ss(1650, 2550, z)
	local base = rng * (70 + 40 * noise(x / 520, z / 520, 7.1))
	local r = 1 - math.abs(noise(x / 340, z / 340, 3.7))
	local ridged = rng * 90 * r * r
	local pk = 0
	for _, p in ipairs(MT.peaksA) do
		local dx, dz = x - p.x, z - p.z
		local t = (dx * dx + dz * dz) / (p.R * p.R)
		if t < 1 then
			local u = 1 - t
			pk += p.H * u * u
		end
	end
	local det = 9 * noise(x / 75, z / 75, 11.1) * (0.3 + rng) + 3 * noise(x / 23, z / 23, 5.5)
	local h = foot + base + ridged + pk + det
	local a = MT.ashfell
	local da = math.sqrt((x - a.x) ^ 2 + (z - a.z) ^ 2)
	local w = 1 - ss(a.r0, a.r1, da)
	if w > 0 then h = h * (1 - w) + (a.h + 2 * noise(x / 60, z / 60, 2.2)) * w end
	h += MT.villageRaise(x, z)
	h *= hm * ss(1030, 1090, z)
	-- thin cover so the old flat ground never shows through in patches (ramps in gently from the river bank)
	local cover = ss(1030, 1110, z) * ss(26, 40, MT.sampleDist(x, z))
	if cover > 0 then h = math.max(h, 1.6 * cover) end
	if z < 1030 then return 0 end
	return math.max(h, 0)
end

-- ===== Part B: Southern range (outside the South Ring, z > 3000) =====
MT.peaksB = {
	{ x = -600, z = 5800, H = 520, R = 900, name = "Gorse Fell" },
	{ x = 3500, z = 6900, H = 450, R = 700, name = "East Crag" },
	{ x = 3840, z = 5040, H = 400, R = 600, name = "North-east" },
	{ x = 1200, z = 8100, H = 560, R = 900, name = "South Pike" },
	{ x = -1900, z = 8400, H = 500, R = 800, name = "West Pike" },
	{ x = 3000, z = 8440, H = 450, R = 700, name = "Far South-east" },
	{ x = -300, z = 8650, H = 600, R = 650, name = "Summit" },
}
MT.snowlineB = 430
MT.gorsedale = { x = 700, z = 5800, r0 = 220, r1 = 460, h = 30 }
MT.lake = { x = 2100, z = 6200, rx = 500, rz = 220, bed = 4 }
-- (round 33: the lake was dug deeper afterwards, to about -34 in the middle, water still up to 12; rebuilding
--  this part of the terrain would make it shallow again - see claude/next-steps.md round 33)
-- valleys the roads will follow: points {x, z, floor height}
MT.valleysB = {
	{ halfW = 230, blend = 320, pts = { { 1120, 3650, 6 }, { 950, 4400, 18 }, { 760, 5200, 26 }, { 700, 5800, 30 }, { 1450, 6050, 22 }, { 2100, 6200, 18 }, { 2750, 6280, 40 } } },
	{ halfW = 170, blend = 300, pts = { { 700, 5800, 30 }, { 150, 6450, 140 }, { -350, 6950, 225 }, { -640, 7300, 252 } } },
	{ halfW = 170, blend = 300, pts = { { -640, 7300, 252 }, { -1450, 6850, 210 }, { -2150, 6050, 110 }, { -1950, 5100, 40 }, { -1160, 4520, 8 } } },
}

local function segDist(px, pz, ax, az, bx, bz)
	local vx, vz = bx - ax, bz - az
	local wx, wz = px - ax, pz - az
	local L = vx * vx + vz * vz
	local t = L > 0 and math.clamp((wx * vx + wz * vz) / L, 0, 1) or 0
	local dx, dz = px - (ax + vx * t), pz - (az + vz * t)
	return math.sqrt(dx * dx + dz * dz), t
end

function MT.hB(x, z)
	if z < 3000 or MT.isInside(x, z) then return 0 end
	local d = MT.sampleDist(x, z)
	local hm = ss(40, 300, d)
	local rng = ss(3000, 3700, z)
	local base = rng * (80 + 50 * noise(x / 600, z / 600, 21.3))
	local r = 1 - math.abs(noise(x / 420, z / 420, 8.8))
	local ridged = rng * 90 * r * r
	local pk = 0
	for _, p in ipairs(MT.peaksB) do
		local dx, dz = x - p.x, z - p.z
		local t = (dx * dx + dz * dz) / (p.R * p.R)
		if t < 1 then
			-- pointy, steep peaks (creator 2026-11-13: "steeper mountains"); was p.H * (1 - t)^2
			local u = 1 - math.sqrt(t)
			pk += p.H * (MT.peakScaleB or 1.35) * u ^ (MT.peakExpB or 1.35)
		end
	end
	local det = 9 * noise(x / 90, z / 90, 13.3) * rng + 3 * noise(x / 27, z / 27, 6.6)
	local b = MT.bounds
	local edge = math.min(x - b.x0, b.x1 - x, b.z1 - z)
	local rim = (1 - ss(0, 800, edge)) * 420 * ss(3000, 3900, z)
	local h = base + ridged + pk + det + rim
	-- valleys (where the roads will go)
	for _, v in ipairs(MT.valleysB) do
		local best, fl = 1e9, 0
		for i = 1, #v.pts - 1 do
			local a, c = v.pts[i], v.pts[i + 1]
			local dd, t = segDist(x, z, a[1], a[2], c[1], c[2])
			if dd < best then best = dd; fl = a[3] + (c[3] - a[3]) * t end
		end
		local w = 1 - ss(v.halfW, v.halfW + v.blend, best)
		if w > 0 then h = h * (1 - w) + (fl + 5 * noise(x / 70, z / 70, 3.1)) * w end
	end
	-- Gorsedale shelf
	local g = MT.gorsedale
	local dg = math.sqrt((x - g.x) ^ 2 + (z - g.z) ^ 2)
	local wg = 1 - ss(g.r0, g.r1, dg)
	if wg > 0 then h = h * (1 - wg) + (g.h + 2 * noise(x / 60, z / 60, 4.2)) * wg end
	-- lake basin
	local L = MT.lake
	local e = math.sqrt(((x - L.x) / L.rx) ^ 2 + ((z - L.z) / L.rz) ^ 2)
	if e < 1.7 then
		local wl = 1 - ss(0.85, 1.7, e)
		local bed = L.bed + (e < 1 and (1 - e) * -10 or 0)
		h = h * (1 - wl) + math.max(bed, 0.5) * wl
	end
	h += MT.villageRaise(x, z)
	h *= hm
	local cover = ss(26, 40, d) * ss(3000, 3040, z)
	if cover > 0 then h = math.max(h, 2.5 * cover) end
	return math.max(h, 0)
end

-- ===== Edge mountains around the rest of the map (look only, outside the ground plates) =====
MT.ground = { x0 = -2560, x1 = 3584, z0 = -5632 }
function MT.hEdge(x, z)
	local g = MT.ground
	local out = math.max(g.x0 - x, x - g.x1, g.z0 - z)
	if out < -160 then return 0 end
	local w = ss(-160, 650, out)
	local r = 1 - math.abs(noise(x / 380, z / 380, 31.7))
	local h = w * (260 + 120 * noise(x / 700, z / 700, 17.7) + 110 * r * r) + 8 * noise(x / 90, z / 90, 2.9) * w
	if x < g.x0 or x > g.x1 then h *= 1 - ss(2800, 3600, z) end
	if out > -6 then h = math.max(h, 2.5) end
	return math.max(h, 0)
end

function MT.hAll(x, z)
	local e = MT.hEdge(x, z)
	if MT.isInside(x, z) then return math.max(MT.hA(x, z), e) end
	return math.max(MT.hB(x, z), e)
end

function MT.edgeChunks()
	local list = {}
	for z = -6528, 3583, 256 do
		for _, x in ipairs({ -3456, -3200, -2944, -2688, -2432, 3328, 3584, 3840, 4096, 4352 }) do list[#list + 1] = { x, z } end
	end
	for z = -6528, -5377, 256 do
		for x = -2176, 3200, 256 do list[#list + 1] = { x, z } end
	end
	return list
end

function MT.surfMat(x, z, h, s)
	local n = noise(x / 90, z / 90, 9.9)
	local snow = (MT.snowNow or MT.snowline) + 30 * n
	if h > snow then return s < 1.5 and M.Snow or M.Rock end
	if h > snow - 25 and s < 0.9 and n > 0.1 then return M.Snow end
	local rockS = h > 250 and 0.95 or 1.25
	if s > rockS then return M.Rock end
	if s > rockS - 0.25 then return (n > 0.1) and M.Rock or M.Ground end
	if h > 260 and n > 0.25 then return M.Ground end
	if s > 0.6 and n > 0.3 then return M.Ground end
	if h > 60 and s > 0.35 and noise(x / 140, z / 140, 4.4) > 0.45 then return M.LeafyGrass end
	return M.Grass
end

-- Write one square chunk (size in studs, multiple of 4). hfun(x,z) gives height. Returns voxel rows written.
function MT.writeChunk(cx0, cz0, size, hfun)
	local N = size // 4
	local H = {}
	local maxh = 0
	for i = 0, N + 1 do
		local row = {}
		H[i] = row
		for k = 0, N + 1 do
			local h = hfun(cx0 + (i - 0.5) * 4, cz0 + (k - 0.5) * 4)
			row[k] = h
			if i >= 1 and i <= N and k >= 1 and k <= N and h > maxh then maxh = h end
		end
	end
	if maxh < 0.4 then
		-- nothing here: clear any old terrain in this chunk
		T:FillBlock(CFrame.new(cx0 + size / 2, 700, cz0 + size / 2), Vector3.new(size, 1408, size), M.Air)
		return 0, 0
	end
	local NY = math.ceil(maxh / 4) + 1 -- row 1 is y -4..0 (inside the ground plate)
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
				MT.snowNow = MT.isInside(wx, wz) and MT.snowline or MT.snowlineB
				local sm = MT.surfMat(wx, wz, h, s)
				if MT.matHook then sm = MT.matHook(wx, wz) or sm end
				local under = h > 40 and M.Rock or M.Ground
				local top = math.min(NY, math.ceil(h / 4) + 1)
				for j = 1, top do
					oi[j][k] = math.clamp((h - (j - 2) * 4) / 4, 0, 1)
					mi[j][k] = (j >= top - 1) and sm or under
				end
			end
		end
	end
	local reg = Region3.new(Vector3.new(cx0, -4, cz0), Vector3.new(cx0 + size, NY * 4 - 4, cz0 + size))
	T:WriteVoxels(reg, 4, mats, occs)
	-- clear anything left above (older, taller versions of this chunk)
	local top = NY * 4 - 4
	if top < 1400 then
		T:FillBlock(CFrame.new(cx0 + size / 2, (top + 1404) / 2, cz0 + size / 2), Vector3.new(size, 1404 - top, size), M.Air)
	end
	return NY, maxh
end

-- List of chunk origins for a part ("A" uses the inside-the-ring bounds)
function MT.chunkList(size)
	local b = MT.bounds
	local list = {}
	for z = b.z0, b.z1 - 1, size do
		for x = b.x0, b.x1 - 1, size do
			list[#list + 1] = { x, z }
		end
	end
	return list
end

-- Clear terrain in a box (for redoing). y from 0 to top.
function MT.clear(x0, z0, x1, z1, top)
	T:FillBlock(CFrame.new((x0 + x1) / 2, top / 2, (z0 + z1) / 2), Vector3.new(x1 - x0, top, z1 - z0), M.Air)
end

return MT
