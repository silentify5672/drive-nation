-- Raceway (28 Nov): Drive Nation Raceway + Circuit Road. Studio build tool (DevTools). Rebuild any part by calling its function.
-- Track centreline = closed polyline V with filleted corners (anticlockwise seen from above, north = -Z).
-- Heights: baseplate top 0. Track asphalt top 0.24/0.26 (pieces alternate so overlaps never flicker). Lines/kerbs flush.
local R = {}
local V3, V2, CF = Vector3.new, Vector2.new, CFrame.new
local M = Enum.Material
local CS = game:GetService("CollectionService")

R.W = 40            -- track width
R.TOP = 0.24        -- track top
R.PITW = 20         -- pit lane width
R.ROADW = 28        -- Circuit Road width (same as the Forest Link)

R.V = {
	{-600, -2760, 110}, { 690, -2760,  85}, { 690, -3150, 170}, { 520, -3420, 170},
	{ 560, -4420, 110}, { 200, -4440, 220}, { -60, -4700, 220}, {-580, -4720, 120},
	{-600, -3900,  70}, {-160, -3900,  60}, {-160, -3420,  70}, {-600, -3420,  80},
}
R.CORNER_NAMES = {"T12", "T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8", "T9", "T10", "T11"}

R.COL = {
	asphalt = Color3.fromRGB(58, 58, 62), pitAsphalt = Color3.fromRGB(70, 70, 74), line = Color3.fromRGB(240, 240, 240),
	kerbRed = Color3.fromRGB(200, 40, 40), kerbWhite = Color3.fromRGB(240, 240, 240), gravel = Color3.fromRGB(200, 178, 128),
	armco = Color3.fromRGB(190, 196, 202), post = Color3.fromRGB(110, 112, 118), tyre = Color3.fromRGB(30, 30, 32),
	concrete = Color3.fromRGB(196, 196, 192), roadAsphalt = Color3.fromRGB(55, 55, 60), paddock = Color3.fromRGB(150, 150, 150),
}
local COL = R.COL

---------------------------------------------------------------- helpers
local function part(parent, name, size, cf, mat, col, opt)
	local p = Instance.new("Part")
	p.Name = name p.Size = size p.CFrame = cf p.Anchored = true
	p.Material = mat or M.SmoothPlastic p.Color = col or COL.concrete
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	if opt == "deco" then p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	elseif opt == "flat" then p.CanTouch = false p.CastShadow = false end
	p.Parent = parent
	return p
end
R.part = part

function R.folder(parent, name)
	local f = parent:FindFirstChild(name)
	if not f then f = Instance.new("Folder") f.Name = name f.Parent = parent end
	return f
end
function R.root()
	local f = workspace:FindFirstChild("Raceway")
	if not f then f = Instance.new("Folder") f.Name = "Raceway" f.Parent = workspace end
	return f
end
function R.cull(m, pos, radius, view, perf)
	m:SetAttribute("CullPos", V3(pos.X, 0, pos.Z))
	m:SetAttribute("CullRadius", radius)
	m:SetAttribute("CullView", view or 1600)
	m:SetAttribute("PerfView", perf or 900)
	CS:AddTag(m, "FarCull")
end

-- flat ribbon piece between two ground points a, b (Vector2 x,z) with width w, top height y, thickness t
local function ribbon(parent, name, a, b, w, top, mat, col, t, opt, extra)
	t = t or 1
	local d = b - a
	local L = d.Magnitude + (extra or 0)
	if L < 0.05 then return end
	local mid = (a + b) / 2
	local cf = CFrame.lookAt(V3(mid.X, top - t / 2, mid.Y), V3(b.X, top - t / 2, b.Y))
	return part(parent, name, V3(w, t, L), cf, mat, col, opt)
end
R.ribbon = ribbon

---------------------------------------------------------------- geometry: closed fillet path
local function unit(v) return v.Magnitude > 0 and v.Unit or v end
function R.buildPath(V, closed)
	local n = #V
	local corners = {}
	local function P(i) return V2(V[i][1], V[i][2]) end
	for i = 1, n do
		if closed or (i > 1 and i < n) then
			local pPrev = P(((i - 2) % n) + 1)
			local p = P(i)
			local pNext = P((i % n) + 1)
			local d0, d1 = unit(p - pPrev), unit(pNext - p)
			local cross = d0.X * d1.Y - d0.Y * d1.X
			local dot = math.clamp(d0:Dot(d1), -1, 1)
			local th = math.acos(dot)
			local r = V[i][3] or 0
			local t = r * math.tan(th / 2)
			local a, b = p - d0 * t, p + d1 * t
			local side = cross > 0 and 1 or -1
			local nrm = V2(-d0.Y * side, d0.X * side)
			local c = a + nrm * r
			corners[i] = {a = a, b = b, c = c, r = r, th = th, side = side, sweep = th * side,
				a0 = math.atan2(a.Y - c.Y, a.X - c.X), idx = i, name = R.CORNER_NAMES[i]}
		else
			local p = P(i)
			corners[i] = {a = p, b = p, c = p, r = 0, th = 0, side = 1, sweep = 0, a0 = 0, idx = i}
		end
	end
	local segs = {}
	for i = 1, n do
		local k = corners[i]
		if k.r > 0 and k.th > 1e-4 then
			table.insert(segs, {kind = "A", c = k.c, r = k.r, a0 = k.a0, sweep = k.sweep, corner = k,
				len = math.abs(k.sweep) * k.r})
		end
		if closed or i < n then
			local k2 = corners[(i % n) + 1]
			local L = (k2.a - k.b).Magnitude
			if L > 0.01 then table.insert(segs, {kind = "L", p0 = k.b, p1 = k2.a, len = L, dir = (k2.a - k.b).Unit}) end
		end
	end
	local s = 0
	for _, g in ipairs(segs) do g.s0 = s s += g.len end
	return segs, corners, s
end

-- position + direction at distance u along a segment, offset sideways (positive = left of travel)
function R.at(g, u, off)
	off = off or 0
	if g.kind == "L" then
		local p = g.p0 + g.dir * u
		local left = V2(g.dir.Y, -g.dir.X)
		return p + left * off, g.dir
	else
		local ang = g.a0 + (u / g.r) * (g.sweep > 0 and 1 or -1)
		local radial = V2(math.cos(ang), math.sin(ang))
		local p = g.c + radial * g.r
		local sgn = g.sweep > 0 and 1 or -1
		local dir = V2(-radial.Y, radial.X) * sgn
		local left = V2(dir.Y, -dir.X)
		return p + left * off, dir
	end
end

-- sample a path at distance s (wraps)
function R.sample(segs, total, s, off)
	s = s % total
	for _, g in ipairs(segs) do
		if s <= g.s0 + g.len + 1e-6 then return R.at(g, s - g.s0, off) end
	end
	local g = segs[#segs]
	return R.at(g, g.len, off)
end

-- lay a strip along a range [s0, s1] of the path at lateral offset off (left +), width w.
-- Straights become one part; arcs become pieces whose outer corners meet exactly. Pieces alternate +level.
function R.strip(parent, name, segs, total, s0, s1, off, w, top, mat, col, opt, maxPiece, levelStep, thick)
	maxPiece = maxPiece or 7
	levelStep = levelStep or 0.02
	local made = 0
	local function pieceOnArc(g, ua, ub, lvl)
		local ma = ua + (ub - ua) / 2
		local pm, dir = R.at(g, ma, off)
		local radial = (pm - g.c)
		local rr = radial.Magnitude
		local dth = (ub - ua) / g.r
		local outer = rr + w / 2
		local L = 2 * outer * math.tan(dth / 2) + 0.04
		local cf = CFrame.lookAt(V3(pm.X, top + lvl - (thick or 1) / 2, pm.Y), V3(pm.X + dir.X, top + lvl - (thick or 1) / 2, pm.Y + dir.Y))
		part(parent, name, V3(w, thick or 1, L), cf, mat, col, opt)
		made += 1
	end
	for _, g in ipairs(segs) do
		local a, b = math.max(s0, g.s0), math.min(s1, g.s0 + g.len)
		if b > a + 0.01 then
			local ua, ub = a - g.s0, b - g.s0
			if g.kind == "L" then
				local pa = R.at(g, ua, off)
				local pb = R.at(g, ub, off)
				ribbon(parent, name, pa, pb, w, top, mat, col, thick or 1, opt)
				made += 1
			else
				local rr = math.abs(g.r - off * (g.sweep < 0 and 1 or -1))
				local arcLen = (ub - ua) * (rr + w / 2) / g.r
				local n = math.max(1, math.ceil(arcLen / maxPiece))
				if levelStep > 0 and n % 2 == 0 then n += 1 end
				for k = 0, n - 1 do
					local lvl = (levelStep > 0 and k % 2 == 0) and levelStep or 0
					pieceOnArc(g, ua + (ub - ua) * k / n, ua + (ub - ua) * (k + 1) / n, lvl)
				end
			end
		end
	end
	return made
end

-- alternate-coloured blocks (kerbs) along [s0, s1] at offset off
function R.blocks(parent, name, segs, total, s0, s1, off, w, top, cols, blockLen, mat)
	local n = math.max(2, math.floor((s1 - s0) / blockLen + 0.5))
	local made = 0
	for k = 0, n - 1 do
		local a, b = s0 + (s1 - s0) * k / n, s0 + (s1 - s0) * (k + 1) / n
		local pa = R.sample(segs, total, a, off)
		local pb = R.sample(segs, total, b, off)
		local pm, dir = R.sample(segs, total, (a + b) / 2, off)
		local L = (pb - pa).Magnitude + 0.06
		local cf = CFrame.lookAt(V3(pm.X, top - 0.5, pm.Y), V3(pm.X + dir.X, top - 0.5, pm.Y + dir.Y))
		part(parent, name, V3(w, 1, L), cf, mat or M.SmoothPlastic, cols[(k % #cols) + 1], "flat")
		made += 1
	end
	return made
end

function R.geo()
	local segs, corners, total = R.buildPath(R.V, true)
	R.segs, R.corners, R.total = segs, corners, total
	return segs, corners, total
end

-- find the s value on the path closest to a point
function R.nearestS(p, step)
	step = step or 2
	local best, bs = math.huge, 0
	for s = 0, R.total, step do
		local q = R.sample(R.segs, R.total, s, 0)
		local d = (q - p).Magnitude
		if d < best then best, bs = d, s end
	end
	return bs, best
end

---------------------------------------------------------------- Circuit Road
R.ROAD = {
	x0 = -736, z = -2475,     -- starts at the Forest Link's east edge
	flatEnd = 880,            -- baseplate ends about here (Rustvale ground starts)
	rampEnd = 1060,           -- road reaches the lane height by here
	laneEnd = V2(1399.4, -2468.8), laneDir = V2(0.96, 0.28).Unit, laneTop = 3.6, laneW = 14, -- the lane is a dirt road at about 3.6
}
local function smooth(t) t = math.clamp(t, 0, 1) return t * t * (3 - 2 * t) end
function R.roadPoint(t) -- t 0..1 along the whole road; returns Vector2 point, Vector2 dir, top height, width
	local D = R.ROAD
	local L1 = D.flatEnd - D.x0
	local p0, p3 = V2(D.flatEnd, D.z), D.laneEnd
	local d0, d3 = V2(1, 0), D.laneDir
	local k = (p3 - p0).Magnitude * 0.45
	local p1, p2 = p0 + d0 * k, p3 - d3 * k
	local bezLen = 0
	do local prev = p0 for i = 1, 40 do local u = i / 40 local q = (1 - u) ^ 3 * p0 + 3 * (1 - u) ^ 2 * u * p1 + 3 * (1 - u) * u ^ 2 * p2 + u ^ 3 * p3 bezLen += (q - prev).Magnitude prev = q end end
	local total = L1 + bezLen
	local s = t * total
	local p, dir
	if s <= L1 then p, dir = V2(D.x0 + s, D.z), V2(1, 0)
	else
		local u = (s - L1) / bezLen
		p = (1 - u) ^ 3 * p0 + 3 * (1 - u) ^ 2 * u * p1 + 3 * (1 - u) * u ^ 2 * p2 + u ^ 3 * p3
		dir = (3 * (1 - u) ^ 2 * (p1 - p0) + 6 * (1 - u) * u * (p2 - p1) + 3 * u ^ 2 * (p3 - p2)).Unit
	end
	local top = 0.22 + (D.laneTop - 0.22) * smooth((p.X - D.flatEnd) / (D.rampEnd - D.flatEnd))
	local w = R.ROADW - (R.ROADW - D.laneW) * smooth((s - (total - 90)) / 80)
	return p, dir, top, w, s, total
end

function R.circuitRoad()
	local roads = workspace.Roads
	local old = roads:FindFirstChild("CircuitRoad")
	if old then old:Destroy() end
	local m = Instance.new("Model") m.Name = "CircuitRoad"
	m:SetAttribute("NoAI", true)
	local surf = Instance.new("Model") surf.Name = "Road" surf.Parent = m
	local lines = Instance.new("Model") lines.Name = "Lines" lines.Parent = m
	local _, _, _, _, _, total = R.roadPoint(0)
	local D = R.ROAD
	-- straight flat part: one surface piece
	local flatLen = D.flatEnd - D.x0
	part(surf, "Surface", V3(flatLen, 1, R.ROADW), CF(D.x0 + flatLen / 2, 0.22 - 0.5, D.z), M.Asphalt, COL.roadAsphalt, "flat")
	-- curved / rising part: short pieces, alternating level
	local s = flatLen
	local i = 0
	local step = 6
	while s < total - 0.01 do
		local s2 = math.min(total, s + step)
		local pa, _, ta, wa = R.roadPoint(s / total)
		local pb, _, tb, wb = R.roadPoint(s2 / total)
		local w = math.max(wa, wb)
		local mid = (pa + pb) / 2
		local lvl = (i % 2 == 0) and 0.02 or 0
		local a3 = V3(pa.X, ta + lvl - 0.5, pa.Y)
		local b3 = V3(pb.X, tb + lvl - 0.5, pb.Y)
		local L = (b3 - a3).Magnitude + 0.6
		part(surf, "Surface", V3(w, 1, L), CFrame.lookAt((a3 + b3) / 2, b3), M.Asphalt, COL.roadAsphalt, "flat")
		-- edge lines + centre dashes
		local dir = (pb - pa).Unit
		local left = V2(dir.Y, -dir.X)
		for _, sgn in ipairs({1, -1}) do
			local o = (w / 2 - 1.2) * sgn
			local la = V3(pa.X + left.X * o, ta + lvl + 0.03, pa.Y + left.Y * o)
			local lb = V3(pb.X + left.X * o, tb + lvl + 0.03, pb.Y + left.Y * o)
			part(lines, "EdgeLine", V3(0.4, 0.05, (lb - la).Magnitude + 0.3), CFrame.lookAt((la + lb) / 2, lb), M.SmoothPlastic, COL.line, "deco")
		end
		if i % 2 == 0 and s2 < total - 90 then
			local ca = V3(pa.X, ta + lvl + 0.03, pa.Y)
			local cb = V3(pb.X, tb + lvl + 0.03, pb.Y)
			part(lines, "CentreDash", V3(0.5, 0.05, (cb - ca).Magnitude), CFrame.lookAt((ca + cb) / 2, cb), M.SmoothPlastic, COL.line, "deco")
		end
		s = s2 i += 1
	end
	-- straight part lines (edge lines + centre dashes like the Forest Link)
	for _, o in ipairs({R.ROADW / 2 - 1.2, -(R.ROADW / 2 - 1.2)}) do
		part(lines, "EdgeLine", V3(flatLen - 30, 0.05, 0.4), CF(D.x0 + 30 + (flatLen - 30) / 2, 0.275, D.z + o), M.SmoothPlastic, COL.line, "deco")
	end
	for x = D.x0 + 24, D.flatEnd - 6, 12 do
		part(lines, "CentreDash", V3(6, 0.05, 0.5), CF(x, 0.275, D.z), M.SmoothPlastic, COL.line, "deco")
	end
	-- give-way at the Forest Link
	for k = -5, 5 do
		part(lines, "GiveWay_Circuit", V3(0.6, 0.05, 1.4), CF(D.x0 + 3, 0.275, D.z + k * 2.4), M.SmoothPlastic, COL.line, "deco")
	end
	-- remove the Forest Link's east edge line across the junction mouth
	for _, d in ipairs(workspace.Roads.ForestLink:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "EdgeLine" and d.Position.X > -742 and d.Position.X < -730 and math.abs(d.Position.Z - D.z) < R.ROADW / 2 + 4 then d:Destroy() end
	end
	m.Parent = roads
	return m
end

-- cut/fill the Rustvale ground under the rising part of the road
function R.roadTerrain()
	local L = _G.FL
	local _, _, _, _, _, total = R.roadPoint(0)
	local pts = {}
	for i = 0, 200 do
		local p, _, top, w, s = R.roadPoint(i / 200)
		if p.X > R.ROAD.flatEnd - 40 then table.insert(pts, {p = p, top = top, w = w}) end
	end
	local function near(x, z)
		local best, bt, bw = math.huge, 0, 0
		local q = V2(x, z)
		for _, e in ipairs(pts) do
			local d = (e.p - q).Magnitude
			if d < best then best, bt, bw = d, e.top, e.w end
		end
		return best, bt, bw
	end
	L.Y1 = 60
	local n = L.editBox(R.ROAD.flatEnd - 40, R.ROAD.laneEnd.X + 30, R.ROAD.z - 70, R.ROAD.z + 60, function(x, z, h, mat)
		local d, top, w = near(x, z)
		local core = w / 2 + 3
		if d < core then
			local want = top - 0.7
			if math.abs(h - want) > 0.2 then return want, M.Ground end
		elseif d < core + 24 then
			local t = (d - core) / 24
			local want = (top - 0.7) + (h - (top - 0.7)) * smooth(t)
			if math.abs(h - want) > 0.3 then return want end
		end
	end)
	L.Y1 = 40
	return n
end

---------------------------------------------------------------- the track
function R.track()
	local segs, corners, total = R.geo()
	local root = R.root()
	local old = root:FindFirstChild("Track") if old then old:Destroy() end
	local T = Instance.new("Folder") T.Name = "Track"
	local surf = R.folder(T, "Surface")
	local lines = R.folder(T, "Lines")
	local kerbs = R.folder(T, "Kerbs")
	local W = R.W
	local stats = {}
	stats.surface = R.strip(surf, "Asphalt", segs, total, 0, total, 0, W, R.TOP, M.Asphalt, COL.asphalt, "flat", 7, 0.02)
	for _, sgn in ipairs({1, -1}) do
		stats.lines = (stats.lines or 0) + R.strip(lines, "EdgeLine", segs, total, 0, total, sgn * (W / 2 - 1.2), 0.8, R.TOP + 0.075, M.SmoothPlastic, COL.line, "deco", 6, 0, 0.05)
	end
	-- kerbs: inside of every corner (+12 either side), outside on the exit half (+30 after)
	local nk = 0
	for _, g in ipairs(segs) do
		if g.kind == "A" then
			local inSgn = g.sweep < 0 and 1 or -1  -- sweep < 0: centre on the left (+)
			-- inside kerb
			nk += R.blocks(kerbs, "Kerb", segs, total, g.s0 - 12, g.s0 + g.len + 12, inSgn * (W / 2 + 1.5), 3, R.TOP + 0.02, {COL.kerbRed, COL.kerbWhite}, 4)
			-- outside kerb on exit
			nk += R.blocks(kerbs, "Kerb", segs, total, g.s0 + g.len * 0.45, g.s0 + g.len + 30, -inSgn * (W / 2 + 1.5), 3, R.TOP + 0.02, {COL.kerbRed, COL.kerbWhite}, 4)
		end
	end
	stats.kerbs = nk
	T.Parent = root
	return stats
end


---------------------------------------------------------------- (28 Nov, creator) Circuit Road east end, version 2
-- On the Rustvale ground the lined road slowly turns into a plain lane with no lines: the centre dashes and edge lines
-- get shorter and shorter between x 640 and 940, and the road narrows from 28 to 14 between x 700 and 1040.
-- Then the plain lane carries on along Quarry Lane to Rustvale's Main Road (it used to be a dirt track you couldn't see).
R.ROAD2 = { fadeStart = 600, fadeEnd = 870, narrowStart = 700, narrowEnd = 1040, terrainFrom = 962 }
-- (28 Nov, creator: "built in the ground just like the rest of Rustvale") from terrainFrom on, the plain lane is a terrain
-- road (Asphalt, like Rustvale's Main Road) made by R.laneTerrain(), not parts. (962: the Rustvale ground starts at about x 950;
-- before that there is only the flat ground tile, too thin for terrain, so the part road goes on a little past it.)
function R.width2(x) return R.ROADW - (R.ROADW - R.ROAD.laneW) * smooth((x - R.ROAD2.narrowStart) / (R.ROAD2.narrowEnd - R.ROAD2.narrowStart)) end
-- the Quarry Lane centre line (from the minimap road), from the Circuit Road end to Main Road, smoothed, with ground heights
function R.quarryLane()
	local M2 = game.ReplicatedStorage.MiniMapRoads.Mountains
	local q = {}
	for _, p in ipairs(M2.Rust_QuarryLane:GetDescendants()) do if p:IsA("BasePart") and p.Size.X > 2 then table.insert(q, V2(p.Position.X, p.Position.Z)) end end
	-- order from the Circuit Road end
	if (q[1] - R.ROAD.laneEnd).Magnitude < (q[#q] - R.ROAD.laneEnd).Magnitude then
		local r = {} for i = #q, 1, -1 do table.insert(r, q[i]) end q = r
	end
	table.insert(q, 1, R.ROAD.laneEnd)
	local main = {}
	for _, p in ipairs(M2.Rust_MainRoad:GetDescendants()) do if p:IsA("BasePart") then table.insert(main, V2(p.Position.X, p.Position.Z)) end end
	-- Catmull-Rom through the points, every 2 studs; stop at Main Road's edge (11 from its centre) + 1
	local pts = {}
	local function cr(a, b, c, d, t)
		return 0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t * t * t)
	end
	for i = 1, #q - 1 do
		local a, b, c, d = q[math.max(1, i - 1)], q[i], q[i + 1], q[math.min(#q, i + 2)]
		if i == 1 then a = b - R.ROAD.laneDir * (c - b).Magnitude end
		local n = math.max(1, math.floor((c - b).Magnitude / 2))
		for k = 0, n - 1 do table.insert(pts, cr(a, b, c, d, k / n)) end
	end
	table.insert(pts, q[#q])
	local out = {}
	for _, p in ipairs(pts) do
		local dm = math.huge
		for _, m in ipairs(main) do dm = math.min(dm, (m - p).Magnitude) end
		table.insert(out, p)
		if dm < 12 then break end
	end
	-- ground heights (terrain only), smoothed; the start matches the Circuit Road end (3.6)
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Include rp.FilterDescendantsInstances = { workspace.Terrain }
	local h = {}
	for i, p in ipairs(out) do
		local r = workspace:Raycast(V3(p.X, 200, p.Y), V3(0, -400, 0), rp)
		h[i] = r and r.Position.Y or R.ROAD.laneTop
	end
	local hs = {}
	for i = 1, #out do
		local sum, n = 0, 0
		for k = math.max(1, i - 6), math.min(#out, i + 6) do sum += h[k] n += 1 end
		hs[i] = sum / n + 0.1
	end
	-- ease from 3.6 at the start into the ground line over the first 30 studs
	for i = 1, #out do
		local t = smooth((i - 1) * 2 / 30)
		hs[i] = R.ROAD.laneTop + (hs[i] - R.ROAD.laneTop) * t
	end
	-- and ease the last 14 studs down onto Main Road's own height, so there is no lip at the junction
	for i = math.max(1, #out - 6), #out do
		local t = smooth((i - (#out - 7)) / 7)
		hs[i] = hs[i] + ((h[#out] + 0.08) - hs[i]) * t
	end
	return out, hs
end
function R.circuitRoad2()
	local roads = workspace.Roads
	local old = roads:FindFirstChild("CircuitRoad")
	if old then old:Destroy() end
	local m = Instance.new("Model") m.Name = "CircuitRoad"
	m:SetAttribute("NoAI", true)
	local surf = Instance.new("Model") surf.Name = "Road" surf.Parent = m
	local lines = Instance.new("Model") lines.Name = "Lines" lines.Parent = m
	local D, D2 = R.ROAD, R.ROAD2
	local _, _, _, _, _, total = R.roadPoint(0)
	local L1 = D.flatEnd - D.x0
	local function sOfX(x) return x - D.x0 end -- (on the straight part)
	local function at(s) -- point, dir, top, width at distance s along the road
		local p, dir, top = R.roadPoint(math.clamp(s / total, 0, 1))
		return p, dir, top, R.width2(p.X)
	end
	-- 1) one flat piece up to where the road starts to narrow
	local flatLen = D2.narrowStart - D.x0
	part(surf, "Surface", V3(flatLen, 1, R.ROADW), CF(D.x0 + flatLen / 2, 0.22 - 0.5, D.z), M.Asphalt, COL.roadAsphalt, "flat")
	-- 2) short pieces from there to the end of the Circuit Road (narrowing, rising, curving)
	local s, i, step = flatLen, 0, 6
	while s < total - 0.01 do
		local s2 = math.min(total, s + step)
		local pa, _, ta, wa = at(s)
		local pb, _, tb, wb = at(s2)
		local lvl = (i % 2 == 0) and 0.02 or 0
		local a3, b3 = V3(pa.X, ta + lvl - 0.5, pa.Y), V3(pb.X, tb + lvl - 0.5, pb.Y)
		if (a3.X + b3.X) / 2 < D2.terrainFrom then
			part(surf, "Surface", V3(math.max(wa, wb), 1, (b3 - a3).Magnitude + 0.6), CFrame.lookAt((a3 + b3) / 2, b3), M.Asphalt, COL.roadAsphalt, "flat")
		end
		s = s2 i += 1
	end
	-- 3) lines: full on the straight part, fading out between fadeStart and fadeEnd
	local fs, fe = sOfX(D2.fadeStart), sOfX(D2.fadeEnd)
	for _, o in ipairs({R.ROADW / 2 - 1.2, -(R.ROADW / 2 - 1.2)}) do
		part(lines, "EdgeLine", V3(fs - 30, 0.05, 0.4), CF(D.x0 + 30 + (fs - 30) / 2, 0.275, D.z + o), M.SmoothPlastic, COL.line, "deco")
	end
	for x = D.x0 + 24, D2.fadeStart - 6, 12 do
		part(lines, "CentreDash", V3(6, 0.05, 0.5), CF(x, 0.275, D.z), M.SmoothPlastic, COL.line, "deco")
	end
	local function seg(name, s0, len, off, width)
		if len < 0.4 then return end
		local pa, dir, ta, wa = at(s0)
		local pb, _, tb = at(s0 + len)
		local left = V2(dir.Y, -dir.X)
		local o = off == "L" and (wa / 2 - 1.2) or off == "R" and -(wa / 2 - 1.2) or 0
		local a3 = V3(pa.X + left.X * o, ta + 0.055, pa.Y + left.Y * o)
		local b3 = V3(pb.X + left.X * o, tb + 0.055, pb.Y + left.Y * o)
		part(lines, name, V3(width, 0.05, (b3 - a3).Magnitude), CFrame.lookAt((a3 + b3) / 2, b3), M.SmoothPlastic, COL.line, "deco")
	end
	-- centre dashes: every 12 studs, getting shorter (6 -> 0)
	for s0 = fs + 6, fe, 12 do
		local f = smooth((s0 - fs) / (fe - fs))
		local len = 6 * (1 - f)
		seg("CentreDash", s0 + (6 - len) / 2, len, "C", 0.5)
	end
	-- edge lines: every 6 studs, a solid line that breaks up into shorter and shorter dashes
	for s0 = fs, fe, 6 do
		local f = smooth((s0 - fs) / (fe - fs))
		local len = 6 * (1 - f) ^ 1.3
		seg("EdgeLine", s0, len, "L", 0.4)
		seg("EdgeLine", s0, len, "R", 0.4)
	end
	-- give-way at the Forest Link + remove the Forest Link's east edge line across the junction mouth (as before)
	for k = -5, 5 do
		part(lines, "GiveWay_Circuit", V3(0.6, 0.05, 1.4), CF(D.x0 + 3, 0.275, D.z + k * 2.4), M.SmoothPlastic, COL.line, "deco")
	end
	-- 4) the rest (rising part on the Rustvale ground + Quarry Lane to Main Road) is terrain: R.laneTerrain()
	m.Parent = roads
	return m
end
-- ground under the Quarry Lane part: cut/fill a 3-stud margin to just under the road, then blend over 12 studs
function R.quarryTerrain()
	local L = _G.FL
	local q, hs = R.quarryLane()
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, p in ipairs(q) do x0 = math.min(x0, p.X) x1 = math.max(x1, p.X) z0 = math.min(z0, p.Y) z1 = math.max(z1, p.Y) end
	local function near(x, z)
		local best, bh = math.huge, 0
		local pq = V2(x, z)
		for i = 1, #q - 1 do
			local a, b = q[i], q[i + 1]
			local ab = b - a
			local t = math.clamp((pq - a):Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
			local d = (pq - (a + ab * t)).Magnitude
			if d < best then best, bh = d, hs[i] + (hs[i + 1] - hs[i]) * t end
		end
		return best, bh
	end
	-- never touch Main Road itself (22 wide)
	local main = {}
	for _, p in ipairs(game.ReplicatedStorage.MiniMapRoads.Mountains.Rust_MainRoad:GetDescendants()) do if p:IsA("BasePart") then table.insert(main, V2(p.Position.X, p.Position.Z)) end end
	local function onMain(x, z)
		local pq = V2(x, z)
		for i = 1, #main - 1 do
			local a, b = main[i], main[i + 1]
			if (a - pq).Magnitude < 60 then
				local ab = b - a
				local t = math.clamp((pq - a):Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
				if (pq - (a + ab * t)).Magnitude < 13 then return true end
			end
		end
		return false
	end
	local oy0, oy1 = L.Y0, L.Y1
	L.Y0, L.Y1 = -8, 40
	local core = R.ROAD.laneW / 2 + 3
	local n = L.editBox(x0 - 20, x1 + 20, z0 - 20, z1 + 20, function(x, z, h, mat)
		if onMain(x, z) then return nil end
		local d, top = near(x, z)
		if d < core then
			local want = top - 0.7
			if math.abs(h - want) > 0.2 then return want, M.Ground end
		elseif d < core + 12 then
			local t = (d - core) / 12
			local want = (top - 0.7) + (h - (top - 0.7)) * smooth(t)
			if math.abs(h - want) > 0.3 then return want end
		end
	end)
	L.Y0, L.Y1 = oy0, oy1
	return n
end

-- the terrain road: from terrainFrom along the Circuit Road's rising part, then Quarry Lane to Main Road.
-- Asphalt at road height across the width, a 2.5-stud Ground shoulder, then the ground blends back over 14 studs.
function R.laneTerrain()
	local L = _G.FL
	local D, D2 = R.ROAD, R.ROAD2
	local samples = {} -- { p = V2, top, w }
	local _, _, _, _, _, total = R.roadPoint(0)
	local s0 = D2.terrainFrom - 8 - D.x0
	for s = s0, total, 2 do
		local p, _, top = R.roadPoint(s / total)
		local under = p.X < D2.terrainFrom + 2 -- (under the last part piece: keep the terrain just below it)
		table.insert(samples, { p = p, top = top - (under and 0.12 or 0), w = R.width2(p.X) })
	end
	local q, hs = R.quarryLane()
	for i, p in ipairs(q) do table.insert(samples, { p = p, top = hs[i], w = D.laneW }) end
	local G = 24
	local grid = {}
	for idx, e in ipairs(samples) do
		local k = math.floor(e.p.X / G) .. ":" .. math.floor(e.p.Y / G)
		grid[k] = grid[k] or {} table.insert(grid[k], idx)
	end
	local function near(x, z)
		local gx, gz = math.floor(x / G), math.floor(z / G)
		local best, be = math.huge, nil
		for dx = -1, 1 do for dz = -1, 1 do
			local t = grid[(gx + dx) .. ":" .. (gz + dz)]
			if t then for _, idx in ipairs(t) do
				local e = samples[idx]
				local d = (e.p - V2(x, z)).Magnitude
				if d < best then best, be = d, e end
			end end
		end end
		return best, be
	end
	local main = {}
	for _, p in ipairs(game.ReplicatedStorage.MiniMapRoads.Mountains.Rust_MainRoad:GetDescendants()) do if p:IsA("BasePart") then table.insert(main, V2(p.Position.X, p.Position.Z)) end end
	local function onMain(x, z)
		local pq = V2(x, z)
		for i = 1, #main - 1 do
			local a, b = main[i], main[i + 1]
			if (a - pq).Magnitude < 60 then
				local ab = b - a
				local t = math.clamp((pq - a):Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
				if (pq - (a + ab * t)).Magnitude < 12.5 then return true end
			end
		end
		return false
	end
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, e in ipairs(samples) do x0 = math.min(x0, e.p.X) x1 = math.max(x1, e.p.X) z0 = math.min(z0, e.p.Y) z1 = math.max(z1, e.p.Y) end
	local oy0, oy1 = L.Y0, L.Y1
	L.Y0, L.Y1 = -8, 40
	local n = L.editBox(x0 - 32, x1 + 32, z0 - 32, z1 + 32, function(x, z, h, mat)
		if onMain(x, z) then return nil end
		local d, e = near(x, z)
		if not e or d > 40 then return nil end
		local half = e.w / 2
		if d <= half + 0.5 then
			return e.top, M.Asphalt
		elseif d <= half + 3 then
			return e.top - 0.15 * (d - half) / 3, M.Ground
		elseif d <= half + 17 then
			local t = smooth((d - half - 3) / 14)
			local want = (e.top - 0.15) + (h - (e.top - 0.15)) * t
			if math.abs(h - want) > 0.15 then return want end
		end
	end)
	L.Y0, L.Y1 = oy0, oy1
	return n
end

return R
