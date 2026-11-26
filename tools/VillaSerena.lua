-- VillaSerena (VS): Highcrest giant house G3, a Mediterranean villa stepped down the high hill's south slope.
-- Levels: motor court 20 (drive from Rich_MainRoad), house ground floor + front terrace 31, upper floor + back
-- terrace (pool, tower, pergola) 42; vineyard on the slope above. Uses HighcrestKit (HK), HighcrestLux (HL),
-- HighcrestHouses (HH), PalazzoBianco helpers (PB). Rebuild: VS.init(HK, HL, HH, PB); VS.build().
local VS = {}
local V = Vector3.new
local M = Enum.Material
local CS = game:GetService("CollectionService")
local HK, HL, HH, PB, P
function VS.init(hk, hl, hh, pb) HK = hk; HL = hl; HH = hh; PB = pb; P = hk.P end

VS.C1, VS.C2, VS.C3 = 20, 31, 42 -- court, ground floor, upper floor / back terrace (floor tops)
VS.HOUSE = { x0 = 1552, x1 = 1608, z0 = 620, z1 = 636 } -- wall centre lines
VS.TOWER = { x0 = 1590, x1 = 1605, z0 = 599, z1 = 614 } -- (round 42: was 12 x 12, now 15 x 15)
VS.POOL2 = { x0 = 1556, x1 = 1580, z0 = 644, z1 = 648, bottom = 25, water = 30.6 }
VS.POOL3 = { x0 = 1556, x1 = 1580, z0 = 600, z1 = 608, bottom = 36, water = 41.6 } -- (round 42: ends at 1580 so the vineyard stair lands on paving)
VS.STAIR_X = 1584 -- centre of the vineyard stair (round 42: was 1576, in front of the pool)
VS.DRIVE = { a = V(1653, 0, 675), b = V(1612, 0, 662), w = 10 }

local STUCCO = Color3.fromRGB(242, 228, 204)
local OCHRE = Color3.fromRGB(224, 190, 142)
local TERRA = Color3.fromRGB(184, 92, 56)
local SHUTTER = Color3.fromRGB(64, 106, 78)
local BEAM = Color3.fromRGB(96, 64, 40)
local STONE = Color3.fromRGB(214, 196, 164)
local STONE2 = Color3.fromRGB(190, 172, 140)
local COTTO = Color3.fromRGB(190, 116, 78)
local IRON = Color3.fromRGB(28, 28, 30)
local GOLD = Color3.fromRGB(201, 164, 92)
local BOUG = Color3.fromRGB(206, 52, 132)
local LEAF = Color3.fromRGB(58, 100, 52)
VS.COL = { STUCCO = STUCCO, OCHRE = OCHRE, TERRA = TERRA, SHUTTER = SHUTTER, BEAM = BEAM, STONE = STONE, COTTO = COTTO }
local ROOFMAT = M.ClayRoofTiles

local function rp() local r = RaycastParams.new(); r.FilterType = Enum.RaycastFilterType.Include; r.FilterDescendantsInstances = { workspace.Terrain }; return r end
local function ground(x, z) local h = workspace:Raycast(V(x, 160, z), V(0, -220, 0), rp()); return h and h.Position.Y or 0 end
VS.ground = ground

---------------------------------------------------------------------------------------------- terrain
-- target ground height (just under the paving) for a column, or nil = keep the natural ground
local function driveAt(x, z)
	local D = VS.DRIVE
	local ab = D.b - D.a
	local L = ab.Magnitude
	local u = ab.Unit
	local p = V(x, 0, z) - D.a
	local s = p:Dot(u)
	local perp = (p - u * s).Magnitude
	return s, perp, L
end
function VS.driveY(s)
	local D = VS.DRIVE
	local L = (D.b - D.a).Magnitude
	local t = math.clamp((s - 3) / (L - 3), 0, 1)
	return D.y0 + (VS.C1 - D.y0) * t
end
local function target(x, z)
	local C1, C2, C3 = VS.C1, VS.C2, VS.C3
	-- (smooth terrain draws its surface ~2 above the height its voxels give, so everything here is 2.3 lower)
	if x >= 1556 and x <= 1612 and z >= 652 and z <= 672 then return C1 - 2.3 end
	if x >= 1584 and x <= 1612 and z >= 632 and z < 652 then return C1 - 2.3 end -- garage
	if x >= 1548 and x <= 1612 and z >= 620 and z < 652 then return C2 - 2.3 end
	if x >= 1552 and x <= 1608 and z >= 596 and z < 616 then return C3 - 2.3 end
	if x >= 1552 and x <= 1608 and z >= 616 and z < 620 then return C2 - 2.3 end
	local s, perp, L = driveAt(x, z)
	-- (cut wide: the side walls are 5 thick; round 42: near the main road there are no side walls, so only the paving's
	-- width is cut there and the road itself is never cut)
	local lim = 10
	if VS.nearRoad and VS.nearRoad(x, z, 0.5) then return nil end -- (the road itself is never cut)
	-- (round 42) the drive's bell-mouth (out to the road's kerb ends) is cut down to the road's height
	if VS.mouth and VS.DRIVE.y0 then
		local g, D = VS.mouth, VS.DRIVE
		local function inTri(p, a, b, c)
			local function sgn(p1, p2, p3) return (p1.X - p3.X) * (p2.Z - p3.Z) - (p2.X - p3.X) * (p1.Z - p3.Z) end
			local d1, d2, d3 = sgn(p, a, b), sgn(p, b, c), sgn(p, c, a)
			return not (((d1 < 0) or (d2 < 0) or (d3 < 0)) and ((d1 > 0) or (d2 > 0) or (d3 > 0)))
		end
		local p = V(x, 0, z)
		for _, sd in ipairs(g.sides) do
			local q8 = D.a + g.u * 9 + g.n * sd.side * (D.w / 2 + 6)
			local i8 = D.a + g.u * 9 + g.n * sd.side * (D.w / 2)
			for _, t in ipairs({ { sd.e, sd.o, q8 }, { sd.e, q8, i8 } }) do
				-- (grow the triangle a little so the cells along its edges are cut too)
				local cen = (t[1] + t[2] + t[3]) / 3
				local function gr(v) return cen + (v - cen) * 1.35 end
				if inTri(p, gr(t[1]), gr(t[2]), gr(t[3])) then return D.y0 - 2.4 end
			end
		end
	end
	if s >= -2 and s <= L + 1 and perp <= lim then return VS.driveY(s) - 2.4 end
	return nil
end
VS.target = target
-- (round 42) is (x, z) on the main road (within pad of its road pieces)?
function VS.nearRoad(x, z, pad)
	if not VS._roadSegs then
		VS._roadSegs = {}
		local road = workspace.Roads.Mountains:FindFirstChild("Rich_MainRoad")
		local D = VS.DRIVE
		if road then for _, sp in ipairs(road:GetDescendants()) do if sp:IsA("BasePart") and sp.Name:match("^Seg_") and (V(sp.Position.X, 0, sp.Position.Z) - V(D.a.X, 0, D.a.Z)).Magnitude < 80 then table.insert(VS._roadSegs, sp) end end end
	end
	for _, sp in ipairs(VS._roadSegs) do
		local l = sp.CFrame:PointToObjectSpace(V(x, sp.Position.Y, z))
		if math.abs(l.X) < sp.Size.X / 2 + pad and math.abs(l.Z) < sp.Size.Z / 2 + pad then return true end
	end
	return false
end
function VS.terrain()
	local T = workspace.Terrain
	local D = VS.DRIVE
	-- the road's surface at the drive's mouth (round 42: from the road's own pieces; reading the ground there sank the
	-- drive a little lower on every rebuild, because the mouth had been cut the time before)
	D.y0 = nil
	VS.nearRoad(0, 0, 0)
	local best
	for _, sp in ipairs(VS._roadSegs or {}) do
		local d = (V(sp.Position.X, 0, sp.Position.Z) - V(D.a.X, 0, D.a.Z)).Magnitude
		if not best or d < best then best = d; D.y0 = sp.Position.Y + sp.Size.Y / 2 + 0.04 end
	end
	D.y0 = D.y0 or ground(D.a.X, D.a.Z)
	-- natural heights along the edges (for the retaining walls), sampled before the ground is cut
	VS.nat = {}
	local reg = Region3.new(V(1536, 8, 588), V(1672, 76, 688))
	local mats, occ = T:ReadVoxels(reg, 4)
	local sx, sy, sz = mats.Size.X, mats.Size.Y, mats.Size.Z
	for i = 1, sx do
		local x = 1536 + (i - 0.5) * 4
		for k = 1, sz do
			local z = 588 + (k - 0.5) * 4
			local t = target(x, z)
			if t then
				for j = 1, sy do
					local yb = 8 + (j - 1) * 4
					local o = math.clamp((t - yb) / 4, 0, 1)
					mats[i][j][k] = o > 0 and M.Ground or M.Air
					occ[i][j][k] = o
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
end

-- swimmable terrain water in a basin (x0..x1, z0..z1 inside faces on the 4-grid, bottom, water surface): the water
-- box runs one cell under the surrounding paving so its surface is flat; ground below the basin floor
function VS.water(q)
	local T = workspace.Terrain
	local X0, X1, Z0, Z1 = q.x0 - 4, q.x1 + 4, q.z0 - 4, q.z1 + 4
	local nx, nz = (X1 - X0) / 4, (Z1 - Z0) / 4
	local y0 = q.bottom - 4
	local ny = math.ceil((q.water - y0) / 4)
	local function grid(fn)
		local mats, occ = {}, {}
		for i = 1, nx do mats[i], occ[i] = {}, {}
			for j = 1, ny do mats[i][j], occ[i][j] = {}, {}
				for k = 1, nz do mats[i][j][k], occ[i][j][k] = fn(j) end
			end
		end
		return mats, occ
	end
	local reg = Region3.new(V(X0, y0, Z0), V(X1, y0 + ny * 4, Z1))
	T:WriteVoxels(reg, 4, grid(function(j) if j == 1 then return M.Ground, 0.5 end return M.Air, 0 end))
	T:WriteVoxels(reg, 4, grid(function(j)
		if j == 1 then return M.Ground, 0.5 end
		local yb = y0 + (j - 1) * 4
		return M.Water, math.clamp((q.water - yb) / 4, 0, 1)
	end))
end

---------------------------------------------------------------------------------------------- small pieces
local function box(parent, name, x0, y0, z0, x1, y1, z1, color, mat, o) return HK.box(parent, name, math.min(x0, x1), math.min(y0, y1), math.min(z0, z1), math.max(x0, x1), math.max(y0, y1), math.max(z0, z1), color, mat, o) end
VS.box = box
-- retaining wall along a line (axis "x": along x at z = line, from a to b; axis "z": along z at x = line), t thick
-- (centred on the line), from y0 up to the natural ground + 0.4 (sampled every 4 on the outer side 'out'), at least
-- to yMin; a stone coping on top
function VS.retain(parent, axis, line, a, b, y0, yMin, out, t, noInner)
	t = t or 1.2
	local thick = noInner and 0 or 2.4 -- inner facing
	local step = 4
	local u = math.min(a, b)
	local last = math.max(a, b)
	while u < last - 0.01 do
		local u1 = math.min(u + step, last)
		local top = yMin
		for _, s in ipairs({ u, (u + u1) / 2, u1 }) do
			local x, z
			if axis == "x" then x, z = s, line + out * (t / 2 + 1.5) else x, z = line + out * (t / 2 + 1.5), s end
			top = math.max(top, ground(x, z) + 0.4)
		end
		local l0 = line + out * t / 2
		local l1 = line - out * (t / 2 + thick)
		if axis == "x" then
			box(parent, "RetainingWall", u, y0, l0, u1, top, l1, STONE2, M.Limestone)
			box(parent, "WallCoping", u - 0.02, top, math.min(l0, l1) - 0.15, u1 + 0.02, top + 0.3, math.max(l0, l1) + 0.15, STONE, M.Limestone)
		else
			box(parent, "RetainingWall", l0, y0, u, l1, top, u1, STONE2, M.Limestone)
			box(parent, "WallCoping", math.min(l0, l1) - 0.15, top, u - 0.02, math.max(l0, l1) + 0.15, top + 0.3, u1 + 0.02, STONE, M.Limestone)
		end
		u = u1
	end
end
-- bougainvillea: a magenta flowering clump with leaves at p (grows over walls)
function VS.boug(parent, p, n, rng)
	local m = HK.model(parent, "Bougainvillea")
	for k = 1, n do
		local d = rng:NextNumber(1.0, 1.8)
		HL.ball(m, k % 3 == 0 and "BougLeaf" or "BougFlower", d, CFrame.new(p + V(rng:NextNumber(-1.6, 1.6), rng:NextNumber(-0.8, 0.8), rng:NextNumber(-0.5, 0.5))), k % 3 == 0 and LEAF or HL.tint(BOUG, rng:NextNumber(-0.08, 0.1)), M.Grass, { nc = true })
	end
	return m
end
-- potted lemon tree / olive
function VS.potTree(parent, p, kind)
	local m = HK.model(parent, kind == "olive" and "OliveTree" or "LemonTree")
	HL.vcyl(m, "Pot", 1.6, 2.2, CFrame.new(p), COTTO, M.Slate)
	HL.vcyl(m, "PotRim", 0.25, 2.5, CFrame.new(p + V(0, 1.6, 0)), HL.tint(COTTO, 0.1), M.Slate, { nc = true })
	HL.vcyl(m, "TreeTrunk", 2.6, 0.35, CFrame.new(p + V(0, 1.6, 0)), Color3.fromRGB(110, 88, 64), M.Wood)
	local leaf = kind == "olive" and Color3.fromRGB(122, 138, 96) or Color3.fromRGB(52, 104, 50)
	HL.ball(m, "TreeCrown", 3.0, CFrame.new(p + V(0, 5.0, 0)), leaf, M.Grass, { nc = true })
	HL.ball(m, "TreeCrown", 2.2, CFrame.new(p + V(0.8, 5.6, 0.4)), HL.tint(leaf, 0.06), M.Grass, { nc = true })
	if kind ~= "olive" then
		local rng = Random.new(math.floor(p.X * 7 + p.Z * 3))
		for k = 1, 7 do HL.ball(m, "Lemon", 0.35, CFrame.new(p + V(rng:NextNumber(-1.3, 1.3), 4.4 + rng:NextNumber(0, 1.8), rng:NextNumber(-1.3, 1.3))), Color3.fromRGB(246, 214, 60), M.SmoothPlastic, { nc = true }) end
	end
	return m
end
-- window with green shutters folded open, a stone sill and a terracotta lintel (cf = the window centre on the
-- outer wall face, facing out)
function VS.window(parent, cf, w, h, o)
	o = o or {}
	local m = HK.model(parent, "Window")
	P(m, "WinGlass", V(w, h, 0.12), cf * CFrame.new(0, 0, 0.45), HK.C.Glass, M.Glass, { t = 0.5, refl = 0.08 })
	P(m, "WinFrame", V(0.2, h, 0.25), cf * CFrame.new(0, 0, 0.38), Color3.fromRGB(240, 236, 226), M.Wood, { nc = true })
	P(m, "WinFrame", V(w, 0.2, 0.25), cf * CFrame.new(0, h * 0.15, 0.38), Color3.fromRGB(240, 236, 226), M.Wood, { nc = true })
	if not o.noShutters then
		for _, s in ipairs({ -1, 1 }) do
			local sc = cf * CFrame.new(s * (w / 2 + w / 4 + 0.1), 0, -0.08)
			P(m, "Shutter", V(w / 2, h, 0.15), sc, SHUTTER, M.Wood, { nc = true })
			for k = 1, math.floor(h / 0.5) - 1 do P(m, "ShutterSlat", V(w / 2 - 0.2, 0.06, 0.06), sc * CFrame.new(0, -h / 2 + k * 0.5, -0.09), HL.shade(SHUTTER, 0.15), M.Wood, { nc = true }) end
		end
	end
	P(m, "WinSill", V(w + 0.9, 0.3, 0.7), cf * CFrame.new(0, -h / 2 - 0.15, -0.3), STONE, M.Limestone, { nc = true })
	P(m, "WinLintel", V(w + 0.9, 0.45, 0.25), cf * CFrame.new(0, h / 2 + 0.25, -0.1), COTTO, M.Brick, { nc = true })
	if o.box then -- flower box with geraniums
		P(m, "FlowerBox", V(w, 0.6, 0.7), cf * CFrame.new(0, -h / 2 - 0.6, -0.7), BEAM, M.Wood, { nc = true })
		for k = 0, math.floor(w / 0.7) - 1 do HL.ball(m, "Geranium", 0.55, cf * CFrame.new(-w / 2 + 0.4 + k * 0.7, -h / 2 - 0.15, -0.7), k % 2 == 0 and Color3.fromRGB(214, 40, 48) or LEAF, M.Grass, { nc = true }) end
	end
	return m
end
-- arched opening head: a box minus a half cylinder (GeometryService), w wide, the spring line at y (cf = centre of
-- the opening at the spring line, local X along the wall, local Z across), h of solid above the crown, d deep
function VS.archHead(parent, cf, w, h, d, color, mat)
	local r = w / 2
	local blk = Instance.new("Part"); blk.Anchored = true; blk.Size = V(w, r + h, d); blk.CFrame = cf * CFrame.new(0, (r + h) / 2, 0)
	local cyl = Instance.new("Part"); cyl.Anchored = true; cyl.Shape = Enum.PartType.Cylinder; cyl.Size = V(d + 1, w, w); cyl.CFrame = cf * CFrame.Angles(0, math.rad(90), 0)
	local ok, res = pcall(function() return game:GetService("GeometryService"):SubtractAsync(blk, { cyl }, { CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false }) end)
	blk:Destroy(); cyl:Destroy()
	if ok and res and res[1] then
		local a = res[1]; a.Name = "ArchHead"; a.UsePartColor = true; a.Color = color; a.Material = mat; a.Anchored = true; a.Parent = parent
		return a
	end
	warn("VS arch: " .. tostring(res))
end

---------------------------------------------------------------------------------------------- site: drive, court, garage, terraces
local function basin(parent, q, deck, color)
	local TILE = color or Color3.fromRGB(96, 168, 182)
	local TILE2 = Color3.fromRGB(236, 244, 244)
	local G0 = deck - 0.25
	box(parent, "PoolBasin", q.x0 - 0.5, q.bottom - 1, q.z0 - 0.5, q.x1 + 0.5, q.bottom, q.z1 + 0.5, TILE, M.Marble)
	box(parent, "PoolBasin", q.x0 - 0.5, q.bottom, q.z0 - 0.5, q.x0, G0, q.z1 + 0.5, TILE, M.Marble)
	box(parent, "PoolBasin", q.x1, q.bottom, q.z0 - 0.5, q.x1 + 0.5, G0, q.z1 + 0.5, TILE, M.Marble)
	box(parent, "PoolBasin", q.x0, q.bottom, q.z0 - 0.5, q.x1, G0, q.z0, TILE, M.Marble)
	box(parent, "PoolBasin", q.x0, q.bottom, q.z1, q.x1, G0, q.z1 + 0.5, TILE, M.Marble)
	for _, b in ipairs({ { q.x0, q.x0 + 0.05, q.z0, q.z1 }, { q.x1 - 0.05, q.x1, q.z0, q.z1 }, { q.x0, q.x1, q.z0, q.z0 + 0.05 }, { q.x0, q.x1, q.z1 - 0.05, q.z1 } }) do
		box(parent, "PoolBand", b[1], q.water - 0.4, b[3], b[2], q.water + 0.35, b[4], Color3.fromRGB(40, 92, 132), M.Glass, { nc = true })
	end
	local CO = Color3.fromRGB(232, 220, 196)
	box(parent, "PoolCoping", q.x0 - 1, G0, q.z0 - 1, q.x1 + 1, deck + 0.1, q.z0, CO, M.Limestone)
	box(parent, "PoolCoping", q.x0 - 1, G0, q.z1, q.x1 + 1, deck + 0.1, q.z1 + 1, CO, M.Limestone)
	box(parent, "PoolCoping", q.x0 - 1, G0, q.z0, q.x0, deck + 0.1, q.z1, CO, M.Limestone)
	box(parent, "PoolCoping", q.x1, G0, q.z0, q.x1 + 1, deck + 0.1, q.z1, CO, M.Limestone)
	-- entry steps at the west end (one-stud rises), full of the basin's first 4 studs of width
	local depth = deck - q.bottom
	local n = math.floor(depth - 0.5)
	for k = 1, n do
		box(parent, "PoolStep", q.x0, q.bottom, q.z0, q.x0 + k, deck - k, q.z0 + 4, TILE, M.Marble)
		box(parent, "PoolStepNose", q.x0 + k - 0.2, deck - k, q.z0, q.x0 + k, deck - k + 0.04, q.z0 + 4, TILE2, M.Marble, { nc = true })
	end
	for z = q.z0 + 6, q.z1 - 1, 5 do
		for _, x in ipairs({ q.x0 + 0.06, q.x1 - 0.06 }) do
			local l = P(parent, "PoolLight", V(0.12, 0.6, 1.0), CFrame.new(x, q.bottom + 2.2, z), Color3.fromRGB(190, 240, 255), M.Neon, { nc = true, noShadow = true })
			local pl = Instance.new("PointLight"); pl.Color = Color3.fromRGB(120, 210, 255); pl.Range = 9; pl.Brightness = 1.1; pl.Parent = l
		end
	end
	-- a ladder at the east end
	local lx = q.x1 - 0.45
	local lz = (q.z0 + q.z1) / 2
	for _, dz in ipairs({ -0.8, 0.8 }) do
		P(parent, "PoolLadder", V(0.2, deck + 2.4 - (q.bottom + 1), 0.2), CFrame.new(lx, (deck + 2.4 + q.bottom + 1) / 2, lz + dz), Color3.fromRGB(205, 210, 215), M.Metal, { nc = true })
		P(parent, "PoolLadder", V(1.1, 0.2, 0.2), CFrame.new(lx + 0.55, deck + 2.4, lz + dz), Color3.fromRGB(205, 210, 215), M.Metal, { nc = true })
	end
	for y = q.bottom + 1.4, deck - 0.6, 1.2 do P(parent, "PoolLadderRung", V(0.35, 0.15, 1.6), CFrame.new(lx, y, lz), Color3.fromRGB(205, 210, 215), M.Metal) end
end
VS.basin = basin

function VS.site(house)
	local f = HK.model(house, "Site")
	local C1, C2, C3 = VS.C1, VS.C2, VS.C3
	local rng = Random.new(3)
	------------------------------------------------ drive (cobbled, between stone walls) and the court gate
	local dr = HK.model(f, "Drive")
	local D = VS.DRIVE
	local u = (D.b - D.a).Unit
	local L = (D.b - D.a).Magnitude
	local n = V(-u.Z, 0, u.X)
	-- (round 42) nothing of the drive's walls or kerbs may stand on the main road: test against its road pieces
	local segs = {}
	local road = workspace.Roads.Mountains:FindFirstChild("Rich_MainRoad")
	if road then for _, sp in ipairs(road:GetDescendants()) do if sp:IsA("BasePart") and sp.Name:match("^Seg_") and (V(sp.Position.X, 0, sp.Position.Z) - V(D.a.X, 0, D.a.Z)).Magnitude < 70 then table.insert(segs, sp) end end end
	local function onRoad(cf, sx, sz, pad)
		for _, ox in ipairs({ -sx / 2, 0, sx / 2 }) do for _, oz in ipairs({ -sz / 2, 0, sz / 2 }) do
			local w = cf * V(ox, 0, oz)
			for _, sp in ipairs(segs) do
				local l = sp.CFrame:PointToObjectSpace(V(w.X, sp.Position.Y, w.Z))
				if math.abs(l.X) < sp.Size.X / 2 + pad and math.abs(l.Z) < sp.Size.Z / 2 + pad then return true end
			end
		end end
		return false
	end
	local firstWall = {}
	local s = 0
	while s < L - 0.01 do
		local s1 = math.min(s + 4, L)
		local pa = D.a + u * s; pa = V(pa.X, VS.driveY(s), pa.Z)
		local pb = D.a + u * s1; pb = V(pb.X, VS.driveY(s1), pb.Z)
		local mid = (pa + pb) / 2
		local len = (pb - pa).Magnitude + 0.02
		local cf = CFrame.lookAt(mid, pb)
		P(dr, "DrivePaving", V(D.w, 0.6, len), cf * CFrame.new(0, -0.3, 0), Color3.fromRGB(176, 160, 136), M.Cobblestone)
		for _, side in ipairs({ -1, 1 }) do
			local kcf = cf * CFrame.new(side * (D.w / 2 - 0.3), 0.05, 0)
			if not onRoad(kcf, 0.6, len, 0.5) then P(dr, "DriveKerb", V(0.6, 0.35, len), kcf, STONE, M.Limestone, { nc = true }) end
			if s1 > L - 2.3 then continue end -- (the walls stop short of the gate piers: the gates open past their ends)
			-- side wall up to the ground it holds back (sampled before the cut), at least a low parapet
			local nat = 0
			for _, ss in ipairs({ s, s1 }) do local q = D.a + u * ss + n * side * 8; nat = math.max(nat, VS.natDrive[math.floor(ss)] and VS.natDrive[math.floor(ss)][side] or 0) end
			local top = math.max(mid.Y + 1.4, nat + 0.3)
			-- a 5-thick stone bank (the cut ground beside the drive steps down a whole terrain cell; smooth terrain bulges
			-- about 2 studs past it)
			local wc = CFrame.lookAt(V(mid.X, 0, mid.Z), V(pb.X, 0, pb.Z)) * CFrame.new(side * (D.w / 2 + 2.5), 0, 0)
			local yb = math.min(pa.Y, pb.Y) - 6
			if onRoad(wc, 5, len + 0.4, 1.5) then continue end
			P(dr, "DriveWall", V(5, top - yb, len + 0.4), wc * CFrame.new(0, (top + yb) / 2, 0), STONE2, M.Limestone)
			P(dr, "DriveWallCap", V(1.5, 0.3, len), wc * CFrame.new(-side * 1.85, top + 0.19, 0), STONE, M.Limestone)
			if not firstWall[side] then firstWall[side] = { cf = wc, len = len, top = top, yb = yb } end
		end
		s = s1
	end
	-- (round 42) a stone pier with an urn where each side wall ends at the mouth
	for side, fw in pairs(firstWall) do
		local ptop = fw.top + 1.2
		local pc = fw.cf * CFrame.new(0, 0, fw.len / 2 + 0.2 - 1.6)
		P(dr, "MouthPier", V(5.0, ptop - fw.yb, 3.2), pc * CFrame.new(0, (ptop + fw.yb) / 2, 0), STONE, M.Limestone)
		P(dr, "MouthPierCap", V(5.6, 0.4, 3.8), pc * CFrame.new(0, ptop + 0.2, 0), HL.tint(STONE, 0.1), M.Limestone)
		HL.urn(dr, pc * CFrame.new(0, ptop + 0.4, 0))
		-- where the pier's road-facing face is (along the drive), for the mouth's paving
		local front = (fw.cf * CFrame.new(0, 0, fw.len / 2 + 0.2)).Position
		fw.sFront = (front - V(D.a.X, 0, D.a.Z)):Dot(u)
	end
	VS.apron(dr, firstWall)
	------------------------------------------------ court
	local ct = HK.model(f, "Court")
	box(ct, "CourtPaving", 1558.4, C1 - 0.25, 652.5, 1612, C1, 672, Color3.fromRGB(196, 178, 150), M.Cobblestone)
	-- a ring of darker setts round the fountain, laid in the paving (raised 0.03)
	for i = 0, 15 do
		local a = i * math.pi / 8
		P(ct, "CourtSett", V(0.6, 0.03, 1.4), CFrame.new(1572 + math.cos(a) * 5.2, C1 + 0.015, 662 + math.sin(a) * 5.2) * CFrame.Angles(0, -a, 0), Color3.fromRGB(140, 120, 96), M.Cobblestone, { nc = true })
	end
	HL.fountain(ct, CFrame.new(1572, C1, 662), 3.4, "VS_Court")
	-- north wall (holds up the front terrace): two garage doors
	PB.wallA(ct, "CourtWall", "x", 652, 1556, 1612, C1 - 0.25, C2 - C1 + 0.25, STONE2, M.Limestone, { { 1586, 1595, 0, 8.75 }, { 1599, 1608, 0, 8.75 } }, 1)
	box(ct, "WallFacing", 1565, C1, 652.5, 1584, C2, 654.6, STONE2, M.Limestone) -- (thick: the pool's water above draws ~2 past its box)
	for _, b in ipairs({ { C1 + 3, C1 + 3.3 }, { C1 + 6.5, C1 + 6.8 } }) do
		box(ct, "WallBand", 1584, b[1], 652.5, 1612, b[2], 652.62, STONE, M.Limestone, { nc = true })
		box(ct, "WallBand", 1565, b[1], 654.6, 1584, b[2], 654.72, STONE, M.Limestone, { nc = true })
	end
	for i, x in ipairs({ 1590.5, 1603.5 }) do
		HK.rollDoor(ct, "GarageDoor" .. i, CFrame.new(x, C1 + 4.25, 652.1), 9, 8.5)
		box(ct, "GarageDoorFrame", x - 4.9, C1, 652.5, x - 4.5, C1 + 9.1, 653.1, STONE, M.Limestone)
		box(ct, "GarageDoorFrame", x + 4.5, C1, 652.5, x + 4.9, C1 + 9.1, 653.1, STONE, M.Limestone)
		box(ct, "GarageDoorFrame", x - 4.9, C1 + 8.75, 652.5, x + 4.9, C1 + 9.4, 653.1, COTTO, M.Brick)
		PB.wallLantern(ct, V(x, C1 + 10.0, 652.55), V(0, 0, 1))
	end
	-- west: retaining wall and the stair up to the front terrace (side entry at the bottom)
	VS.retain(ct, "z", 1555.4, 652, 672, C1 - 2, C1 + 6, -1, 1.2)
	-- (round 42) 16 steps (rise 0.69, tread 0.95) so a 4.3-stud landing is left in front of the bottom step; the rail
	-- starts at the bottom step and the way onto the stair is kept clear
	local NCS = 16
	for i = 1, NCS do
		local z0 = 652.5 + (NCS - i) * 0.95
		box(ct, "CourtStair", 1558.4, C1, z0, 1564.6, C1 + (C2 - C1) * i / NCS, z0 + 0.95, STONE, M.Limestone)
	end
	VS.COURT_STAIR_FOOT = 652.5 + NCS * 0.95
	PB.stairRail(ct, V(1564.9, C1 + (C2 - C1) / NCS, VS.COURT_STAIR_FOOT - 0.3), V(1564.9, C2, 652.8))
	-- east: walls either side of the gate, gate piers, iron gates that open as you drive up
	VS.retain(ct, "z", 1612.6, 652, 656.2, C1 - 2, C1 + 4, 1, 1.2)
	VS.retain(ct, "z", 1612.6, 667.8, 672, C1 - 2, C1 + 4, 1, 1.2)
	for _, z in ipairs({ 655.4, 668.6 }) do
		box(ct, "GatePier", 1611.2, C1 - 0.5, z - 1.2, 1614, C1 + 8, z + 1.2, STONE, M.Limestone)
		box(ct, "GatePierCap", 1610.9, C1 + 8, z - 1.5, 1614.3, C1 + 8.5, z + 1.5, HL.tint(STONE, 0.1), M.Limestone)
		HL.urn(ct, CFrame.new(1612.6, C1 + 8.5, z))
	end
	for i, g in ipairs({ { 656.6, 1, -86 }, { 667.4, -1, 86 } }) do -- (open into the court)
		local m = HK.swingDoor(ct, "CourtGate" .. i, V(1612.6, C1 + 0.06, g[1]), V(0, 0, g[2]), 5.4, 6.4, IRON, M.Metal, g[3], "Auto")
		m:SetAttribute("Range", 18)
		local leaf = m:FindFirstChild("Leaf"); leaf.Transparency = 1
		local cf = leaf.CFrame
		for k = 0, 10 do P(m, "GateBar", V(0.14, 6.2, 0.14), cf * CFrame.new(-2.5 + k * 0.5, 0, 0), IRON, M.Metal, { nc = true }) end
		for _, y in ipairs({ -2.9, 0.4, 2.9 }) do P(m, "GateRail", V(5.4, 0.2, 0.2), cf * CFrame.new(0, y, 0), IRON, M.Metal, { nc = true }) end
		for k = 0, 10, 2 do HL.ball(m, "GateFinial", 0.3, cf * CFrame.new(-2.5 + k * 0.5, 3.25, 0), GOLD, M.Metal, { nc = true }) end
		HL.ball(m, "GateRosette", 1.0, cf * CFrame.new(0, 1.6, 0), GOLD, M.Metal, { nc = true })
	end
	box(ct, "GateSill", 1611.6, C1 - 0.25, 656.6, 1613.6, C1 + 0.02, 667.4, STONE, M.Limestone)
	-- south: a low wall with a balustrade over the drop to the main road
	box(ct, "CourtKerb", 1558.4, C1 - 3, 672, 1611.2, C1 - 0.25, 672.6, STONE2, M.Limestone)
	PB.balustrade(ct, V(1558.4, C1, 672.05), V(1610.6, C1, 672.05), { name = "CourtBalustrade" })
	-- planting: lemon trees in pots, bougainvillea over the walls
	for _, p in ipairs({ { 1569, 656.2 }, { 1580, 656.2 }, { 1597, 655.9 } }) do VS.potTree(ct, V(p[1], C1, p[2]), "lemon") end
	for _, x in ipairs({ 1568, 1576 }) do VS.boug(ct, V(x, C2 - 0.6, 654.2), 9, rng) end
	for _, x in ipairs({ 1586, 1598, 1610 }) do VS.boug(ct, V(x, C2 - 0.6, 653.1), 7, rng) end
	------------------------------------------------ garage (under the front terrace's east part)
	local gg = HK.model(f, "Garage")
	box(gg, "GarageFloor", 1585.6, C1 - 0.25, 632.5, 1611.4, C1, 651.5, Color3.fromRGB(150, 146, 140), M.Concrete)
	box(gg, "GarageWall", 1583.5, C1 - 0.25, 631.5, 1585.6, C2 - 0.6, 651.5, STONE2, M.Limestone)
	box(gg, "GarageWall", 1611.4, C1 - 0.25, 631.5, 1612.6, C2 - 0.6, 651.5, STONE2, M.Limestone)
	box(gg, "GarageWall", 1585.6, C1 - 0.25, 631.5, 1611.4, C2 - 0.6, 632.5, STONE2, M.Limestone)
	box(gg, "GarageSlab", 1583.5, C2 - 0.6, 636.5, 1612.6, C2, 651.5, Color3.fromRGB(226, 210, 182), M.Limestone)
	box(gg, "GarageSlab", 1583.5, C2 - 0.6, 631.5, 1612.6, C2 - 0.25, 635.5, STONE2, M.Limestone) -- (under the house floor)
	box(gg, "GarageLintel", 1583.5, C2 - 1.0, 635.5, 1612.6, C2 - 0.25, 636.5, STONE2, M.Limestone) -- (under the house's front wall)
	box(gg, "GarageCeiling", 1585.6, C2 - 0.66, 632.5, 1611.4, C2 - 0.6, 635.5, Color3.fromRGB(236, 232, 224), M.Plaster, { nc = true })
	box(gg, "GarageCeiling", 1585.6, C2 - 0.66, 636.5, 1611.4, C2 - 0.6, 651.5, Color3.fromRGB(236, 232, 224), M.Plaster, { nc = true })
	for _, x in ipairs({ 1590.5, 1603.5 }) do
		HK.displayCar(gg, CFrame.new(x, C1, 641.5) * CFrame.Angles(0, math.rad(180), 0), x < 1600 and "Solace" or "Highland")
		box(gg, "BayLine", x - 4.7, C1, 633.5, x - 4.5, C1 + 0.03, 651, Color3.fromRGB(236, 232, 210), M.SmoothPlastic, { nc = true })
		box(gg, "BayLine", x + 4.5, C1, 633.5, x + 4.7, C1 + 0.03, 651, Color3.fromRGB(236, 232, 210), M.SmoothPlastic, { nc = true })
		HK.ceilingLight(gg, "VS_Garage", x, C2 - 0.66, 644, 14)
		HK.ceilingLight(gg, "VS_Garage", x, C2 - 0.66, 634.5, 12)
	end
	box(gg, "ToolBench", 1597, C1, 632.5, 1601, C1 + 3, 634.2, BEAM, M.Wood)
	box(gg, "PegBoard", 1596.5, C1 + 3.5, 632.5, 1601.5, C1 + 7, 632.6, Color3.fromRGB(176, 150, 112), M.Wood)
	HK.switch(gg, "VS_Garage", CFrame.lookAt(V(1585.66, C1 + 4.5, 650.6), V(1586.66, C1 + 4.5, 650.6)), "Garage lights")
	------------------------------------------------ front terrace (31)
	local t2 = HK.model(f, "FrontTerrace")
	local q2 = VS.POOL2
	local holes = { { q2.x0 - 1, q2.x1 + 1, q2.z0 - 1, q2.z1 + 1 }, { 1583.5, 1612.6, 636.5, 651.5 } }
	for _, b in ipairs(PB.rectMinus(1550.4, 1609.6, 636.5, 651.5, holes)) do box(t2, "TerracePaving", b[1], C2 - 0.25, b[3], b[2], C2, b[4], Color3.fromRGB(198, 128, 88), M.Slate) end
	for _, b in ipairs({ { 1550.4, 1551.5 }, { 1608.5, 1609.6 } }) do box(t2, "TerracePaving", b[1], C2 - 0.25, 620, b[2], C2, 636.5, Color3.fromRGB(198, 128, 88), M.Slate) end
	basin(t2, q2, C2)
	VS.retain(t2, "z", 1547.4, 620, 652, C2 - 2, C2 + 3, -1, 1.2)
	VS.retain(t2, "z", 1612.6, 620, 652, C2 - 2, C2 + 3, 1, 1.2)
	PB.balustrade(t2, V(1566.8, C2, 652.0), V(1608.4, C2, 652.0), { name = "TerraceBalustrade" })
	-- loungers by the pool, an olive tree at each end, a pergola with vines and a table at the west end
	VS.potTree(t2, V(1552.8, C2, 649.6), "olive")
	VS.potTree(t2, V(1582, C2, 649.8), "lemon")
	------------------------------------------------ back terrace (42): pool, pergola; the tower is part of the house
	local t3 = HK.model(f, "BackTerrace")
	local q3 = VS.POOL3
	local T3 = VS.TOWER
	local holes3 = { { q3.x0 - 1, q3.x1 + 1, q3.z0 - 1, q3.z1 + 1 }, { T3.x0 - 0.5, T3.x1 + 0.5, T3.z0 - 0.5, T3.z1 + 0.5 } }
	for _, b in ipairs(PB.rectMinus(1554.4, 1605.6, 598.4, 619.5, holes3)) do box(t3, "TerracePaving", b[1], C3 - 0.25, b[3], b[2], C3, b[4], Color3.fromRGB(198, 128, 88), M.Slate) end
	basin(t3, q3, C3)
	VS.retain(t3, "x", 595.4, 1552, VS.STAIR_X - 2, C3 - 2, C3 + 4, -1, 1.2)
	VS.retain(t3, "x", 595.4, VS.STAIR_X + 2, 1608, C3 - 2, C3 + 4, -1, 1.2)
	VS.retain(t3, "z", 1551.4, 596, 616, C3 - 2, C3 + 4, -1, 1.2)
	VS.retain(t3, "z", 1608.6, 596, 616, C3 - 2, C3 + 4, 1, 1.2)
	VS.retain(t3, "z", 1551.4, 616, 620, C2 - 2, C3 + 4, -1, 1.2, true) -- (the strip by the house: ground floor level below)
	VS.retain(t3, "z", 1608.6, 616, 620, C2 - 2, C3 + 4, 1, 1.2, true)
	box(t3, "TerracePaving", 1552, C3 - 0.25, 616, 1554.4, C3, 619.5, Color3.fromRGB(198, 128, 88), M.Slate)
	box(t3, "TerracePaving", 1605.6, C3 - 0.25, 616, 1608, C3, 619.5, Color3.fromRGB(198, 128, 88), M.Slate)
	-- (the steps up through the back wall into the vineyard: VS.vineyard)
	-- (round 42) loungers side by side on the strip between the pool and the house, facing the pool, in two pairs with a
	-- parasol between each pair; a 3.5-wide walkway behind them and a clear way from the vineyard stair to the house
	VS.LOUNGER_Z = 612.6
	for _, x in ipairs({ 1561.5, 1566.5, 1572.5, 1577.5 }) do HL.lounger(t3, CFrame.new(x, C3, VS.LOUNGER_Z) * CFrame.Angles(0, VS.LOUNGER_ROT or 0, 0), Color3.fromRGB(240, 232, 214)) end
	for _, x in ipairs({ 1564, 1575 }) do HL.parasol(t3, CFrame.new(x, C3, VS.LOUNGER_Z), Color3.fromRGB(196, 92, 60)) end
	-- an arbour over the landing at the foot of the vineyard stair (posts either side of the way up)
	local pg = HK.model(t3, "Pergola")
	local PX = { 1581.8, 1588.6 }
	for _, x in ipairs(PX) do for _, z in ipairs({ 599.6, 604.6 }) do HL.vcyl(pg, "PergolaPost", 8.5, 0.6, CFrame.new(x, C3, z), STONE, M.Limestone) end end
	for _, x in ipairs(PX) do box(pg, "PergolaBeam", x - 0.3, C3 + 8.5, 599.1, x + 0.3, C3 + 9.1, 605.1, BEAM, M.Wood) end
	for z = 599.4, 605, 1.4 do box(pg, "PergolaRafter", 1581.3, C3 + 9.1, z - 0.15, 1589.1, C3 + 9.4, z + 0.15, BEAM, M.Wood) end
	for k2 = 1, 18 do HL.ball(pg, "Vine", rng:NextNumber(1.2, 2.0), CFrame.new(rng:NextNumber(1582, 1588.4), C3 + 9.5 + rng:NextNumber(0, 0.5), rng:NextNumber(599.6, 604.8)), HL.tint(LEAF, rng:NextNumber(-0.06, 0.08)), M.Grass, { nc = true }) end
	for k2 = 1, 8 do HL.ball(pg, "Grapes", 0.5, CFrame.new(rng:NextNumber(1582.4, 1588.0), C3 + 8.86, 599.4 + 1.4 * rng:NextInteger(0, 4)), Color3.fromRGB(92, 40, 92), M.SmoothPlastic, { nc = true }) end
	return f
end

---------------------------------------------------------------------------------------------- build
-- the main road's kerb pieces and lamp in the drive's mouth go to a backup (once; kept with their path)
-- (round 42) the drive's mouth: where the paving's side lines meet the road's edge, and points 5 further out along
-- the edge (the flares). The road's pieces are boxes 24 wide (local X): the edge is where |local X| = 12.
function VS.mouthGeom()
	local D = VS.DRIVE
	VS.nearRoad(0, 0, 0)
	local segs = VS._roadSegs or {}
	local u = (D.b - D.a).Unit
	local n = V(-u.Z, 0, u.X)
	local function lat(p)
		local best, bl, bs
		for _, sp in ipairs(segs) do
			local l = sp.CFrame:PointToObjectSpace(V(p.X, sp.Position.Y, p.Z))
			local over = math.max(0, math.abs(l.Z) - sp.Size.Z / 2)
			if not best or over < best then best = over; bl = l; bs = sp end
		end
		return bl, bs
	end
	local g = { u = u, n = n, sides = {} }
	for _, side in ipairs({ -1, 1 }) do
		local c0 = D.a + n * side * (D.w / 2)
		-- march along the drive's side line (back towards the road) until it reaches the road's edge
		local e, bestErr
		for t = -8, 8, 0.05 do
			local p = c0 - u * t
			local l = lat(p)
			local err = math.abs(math.abs(l.X) - 12)
			if not bestErr or err < bestErr then bestErr = err; e = p end
		end
		local l, sp = lat(e)
		local along = sp.CFrame.LookVector * V(1, 0, 1)
		along = along.Unit
		if along:Dot(n * side) < 0 then along = -along end -- (outwards, away from the drive)
		-- the flare runs out to the end of the road's kerb on this side (so the paving meets the kerb); else 5 along
		local o
		local road = workspace.Roads.Mountains:FindFirstChild("Rich_MainRoad")
		local kb = road and road:FindFirstChild("Kerbs")
		local bestD
		if kb then
			for _, k in ipairs(kb:GetChildren()) do
				if k:IsA("BasePart") and (V(k.Position.X, 0, k.Position.Z) - V(D.a.X, 0, D.a.Z)).Magnitude < 26 then
					for _, sg in ipairs({ -1, 1 }) do
						local pe = (k.CFrame * V(0, 0, sg * k.Size.Z / 2)) * V(1, 0, 1)
						if (pe - D.a * V(1, 0, 1)):Dot(n * side) > D.w / 2 + 1 then
							local d = (pe - e * V(1, 0, 1)).Magnitude
							if d < 14 and (not bestD or d < bestD) then bestD = d; o = pe end
						end
					end
				end
			end
		end
		if not o then
			o = e + along * 5
			local lo, so = lat(o)
			local sx = (lo.X >= 0 and 1 or -1) * 12
			o = so.CFrame:PointToWorldSpace(V(sx, 0, lo.Z)) * V(1, 0, 1)
		end
		table.insert(g.sides, { side = side, c0 = c0, c5 = D.a + u * 5 + n * side * (D.w / 2), e = e * V(1, 0, 1), o = o, y = sp.Position.Y + sp.Size.Y / 2 })
	end
	VS.mouth = g
	return g
end
-- a flat triangle (two wedges), top face at height y
function VS.tri(parent, a, b, c, y, th, color, mat, name)
	a, b, c = V(a.X, y - th / 2, a.Z), V(b.X, y - th / 2, b.Z), V(c.X, y - th / 2, c.Z)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then c, a = a, c elseif acd > bcd and acd > abd then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	for k = 1, 2 do
		local w = Instance.new("WedgePart")
		w.Anchored = true; w.Name = name or "Apron"; w.Color = color; w.Material = mat; w.TopSurface = 0; w.BottomSurface = 0
		if k == 1 then
			w.Size = V(th, height, math.abs(ab:Dot(back))); w.CFrame = CFrame.fromMatrix((a + b) / 2, right, up, back)
		else
			w.Size = V(th, height, math.abs(ac:Dot(back))); w.CFrame = CFrame.fromMatrix((a + c) / 2, -right, up, -back)
		end
		w.Parent = parent
	end
end
-- the mouth's paving: from the drive's end out to the road's curved edge, flared 5 studs either side
-- a triangle given by its top-face corners (any heights), th thick, made of two wedges
function VS.tri3(parent, a, b, c, th, color, mat, name)
	local nrm = (b - a):Cross(c - a).Unit
	if nrm.Y < 0 then nrm = -nrm end
	a, b, c = a - nrm * th / 2, b - nrm * th / 2, c - nrm * th / 2
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then c, a = a, c elseif acd > bcd and acd > abd then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	for k = 1, 2 do
		local w = Instance.new("WedgePart")
		w.Anchored = true; w.Name = name or "Apron"; w.Color = color; w.Material = mat; w.TopSurface = 0; w.BottomSurface = 0
		if k == 1 then
			w.Size = V(th, height, math.abs(ab:Dot(back))); w.CFrame = CFrame.fromMatrix((a + b) / 2, right, up, back)
		else
			w.Size = V(th, height, math.abs(ac:Dot(back))); w.CFrame = CFrame.fromMatrix((a + c) / 2, -right, up, -back)
		end
		w.Parent = parent
	end
end
-- the mouth: paving from the drive's end out to the road's curved edge, and on each side a bell-mouth from the pier's
-- face out to the end of the road's kerb (so the road, the paving and the walls all meet)
function VS.apron(dr, firstWall)
	local g = VS.mouth or VS.mouthGeom()
	local D = VS.DRIVE
	local L, R = g.sides[1], g.sides[2]
	local yr = math.max(L.y, R.y) + 0.02 -- (just under the drive's paving: no flicker where they meet)
	local COB = Color3.fromRGB(176, 160, 136)
	local m = HK.model(dr, "Mouth")
	local function P3(p, y) return V(p.X, y, p.Z) end
	VS.tri3(m, P3(L.c0, yr), P3(R.c0, yr), P3(R.e, yr), 0.4, COB, M.Cobblestone, "MouthPaving")
	VS.tri3(m, P3(L.c0, yr), P3(R.e, yr), P3(L.e, yr), 0.4, COB, M.Cobblestone, "MouthPaving")
	for _, sd in ipairs({ L, R }) do
		local fw = firstWall and firstWall[sd.side]
		local sF = fw and fw.sFront or 5
		local yF = VS.driveY(sF) - 0.02
		local qi = D.a + g.u * sF + g.n * sd.side * (D.w / 2)
		local qo = D.a + g.u * sF + g.n * sd.side * (D.w / 2 + 5)
		local c0, e, o = P3(sd.c0, yr), P3(sd.e, yr), P3(sd.o, yr)
		qi, qo = P3(qi, yF), P3(qo, yF)
		VS.tri3(m, qo, qi, c0, 0.4, COB, M.Cobblestone, "MouthFlare")
		VS.tri3(m, qo, c0, e, 0.4, COB, M.Cobblestone, "MouthFlare")
		VS.tri3(m, qo, e, o, 0.4, COB, M.Cobblestone, "MouthFlare")
		-- a low stone kerb along the bell-mouth's outer edge, from the pier to the road's kerb
		local a, b = qo + V(0, 0.17, 0), o + V(0, 0.17, 0)
		local mid = (a + b) / 2
		P(m, "MouthKerb", V(0.6, 0.35, (b - a).Magnitude), CFrame.lookAt(mid, b), STONE, M.Limestone, { nc = true })
	end
end
function VS.clearMouth()
	local road = workspace.Roads.Mountains:FindFirstChild("Rich_MainRoad")
	if not road then return 0 end
	local bk = game.ServerStorage:FindFirstChild("HighcrestBackup")
	local keep = bk:FindFirstChild("VillaSerenaMouth") or Instance.new("Folder")
	keep.Name = "VillaSerenaMouth"; keep.Parent = bk
	local D = VS.DRIVE
	local n = 0
	for _, grp in ipairs({ "Kerbs", "Lamps" }) do
		local g = road:FindFirstChild(grp)
		if g then
			for _, c in ipairs(g:GetChildren()) do
				local p = c:IsA("Model") and c:GetPivot().Position or (c:IsA("BasePart") and c.Position)
				if p and (V(p.X, 0, p.Z) - V(D.a.X, 0, D.a.Z)).Magnitude < (grp == "Lamps" and 10 or 7.5) then
					c:SetAttribute("FromPath", c:GetFullName())
					c.Parent = keep
					n += 1
				end
			end
		end
	end
	-- (round 42) the road's edge line stops either side of the mouth (between the flares' outer points)
	local g = VS.mouthGeom()
	local A, B = g.sides[1].o, g.sides[2].o
	local dir = (B - A).Unit
	local mid = (A + B) / 2
	local half = (B - A).Magnitude / 2
	local mk = road:FindFirstChild("Markings")
	if mk then
		for _, c in ipairs(mk:GetChildren()) do
			if c:IsA("BasePart") and c.Name:find("EdgeLine") and (V(c.Position.X, 0, c.Position.Z) - mid).Magnitude < 30 then
				local pa = c.CFrame * V(0, 0, -c.Size.Z / 2)
				local pb = c.CFrame * V(0, 0, c.Size.Z / 2)
				local ta, tb = (pa * V(1, 0, 1) - mid):Dot(dir), (pb * V(1, 0, 1) - mid):Dot(dir)
				local latd = math.abs(((c.Position * V(1, 0, 1)) - mid):Cross(dir).Y)
				if latd < 4 and math.max(ta, tb) > -half and math.min(ta, tb) < half then
					-- keep the parts outside the span as new, shorter pieces
					for _, rng in ipairs({ { -1e9, -half }, { half, 1e9 } }) do
						local t0, t1 = math.max(math.min(ta, tb), rng[1]), math.min(math.max(ta, tb), rng[2])
						if t1 - t0 > 0.3 then
							local function at_t(t) local f = (t - ta) / (tb - ta); return pa:Lerp(pb, f) end
							local q0, q1 = at_t(t0), at_t(t1)
							local nc = c:Clone()
							nc.Size = V(c.Size.X, c.Size.Y, (q1 - q0).Magnitude)
							nc.CFrame = CFrame.lookAt((q0 + q1) / 2, q1) * (c.CFrame - c.CFrame.Position):Inverse() * (c.CFrame - c.CFrame.Position)
							nc.Name = c.Name
							nc:SetAttribute("MouthTrim", "VillaSerena")
							nc.Parent = mk
						end
					end
					c:SetAttribute("FromPath", c:GetFullName())
					c.Parent = keep
					n += 1
				end
			end
		end
	end
	return n
end

function VS.build()
	local house = HH.root("VillaSerena")
	VS.clearMouth()
	-- the ground the drive's side walls hold back (sampled before the cut)
	local D = VS.DRIVE
	local u = (D.b - D.a).Unit
	local n = V(-u.Z, 0, u.X)
	local L = (D.b - D.a).Magnitude
	VS.natDrive = {}
	for s = 0, math.ceil(L) do
		VS.natDrive[s] = {}
		for _, side in ipairs({ -1, 1 }) do
			local q = D.a + u * s + n * side * 10.5
			VS.natDrive[s][side] = ground(q.X, q.Z)
		end
	end
	VS.terrain()
	VS.water(VS.POOL2)
	VS.water(VS.POOL3)
	for _, step in ipairs({ "site", "shell", "rooms", "vineyard" }) do
		if VS[step] then VS[step](house) end
	end
	return house
end

---------------------------------------------------------------------------------------------- the house shell
-- wall with openings (absolute along-wall), windows with shutters on the outer face, framed doors
-- sp = { name, axis, line, a, b, y0, h, out, floor, wins = { {uc, w, sill, h, box} }, doors = { {u0, u1, h, into, opts} } }
function VS.wall(f, sp)
	local ops = {}
	local fl = sp.floor
	for _, wn in ipairs(sp.wins or {}) do table.insert(ops, { wn[1] - wn[2] / 2, wn[1] + wn[2] / 2, fl + wn[3] - sp.y0, fl + wn[3] + wn[4] - sp.y0 }) end
	for _, d in ipairs(sp.doors or {}) do table.insert(ops, { d[1], d[2], 0, fl + d[3] + 0.4 - sp.y0 }) end
	for _, o in ipairs(sp.openings or {}) do table.insert(ops, { o[1], o[2], 0, fl + o[3] - sp.y0 }) end
	PB.wallA(f, sp.name, sp.axis, sp.line, sp.a, sp.b, sp.y0, sp.h, sp.color or STUCCO, sp.mat or M.Plaster, ops, 1)
	if sp.out then
		for _, wn in ipairs(sp.wins or {}) do
			local yc = fl + wn[3] + wn[4] / 2
			local p, look
			if sp.axis == "x" then p = V(wn[1], yc, sp.line + sp.out * 0.5); look = V(0, 0, sp.out)
			else p = V(sp.line + sp.out * 0.5, yc, wn[1]); look = V(sp.out, 0, 0) end
			VS.window(f, CFrame.lookAt(p, p + look), wn[2], wn[4], { box = wn[5] })
		end
	else -- inside walls: plain glass in the openings
		for _, wn in ipairs(sp.wins or {}) do
			local yc = fl + wn[3] + wn[4] / 2
			local c = sp.axis == "x" and V(wn[1], yc, sp.line) or V(sp.line, yc, wn[1])
			P(f, "WinGlass", sp.axis == "x" and V(wn[2], wn[4], 0.12) or V(0.12, wn[4], wn[2]), CFrame.new(c), HK.C.Glass, M.Glass, { t = 0.5 })
		end
	end
	for i, d in ipairs(sp.doors or {}) do
		local o = d[5] or {}
		o.frame = o.frame or STONE
		o.flush = true
		PB.doorA(f, (sp.doorName or "Door") .. i, sp.axis, sp.line, d[1], d[2], fl, d[3], d[4], o)
	end
	for _, o in ipairs(sp.openings or {}) do -- open archway: a stone surround
		local u0, u1 = o[1], o[2]
		local function bx(u, uw, yy, hh)
			if sp.axis == "x" then return P(f, "ArchwayFrame", V(uw, hh, 1.0), CFrame.new(u, yy, sp.line), STONE, M.Limestone) end
			return P(f, "ArchwayFrame", V(1.0, hh, uw), CFrame.new(sp.line, yy, u), STONE, M.Limestone)
		end
		bx(u0 - 0.2, 0.4, fl + o[3] / 2, o[3])
		bx(u1 + 0.2, 0.4, fl + o[3] / 2, o[3])
		bx((u0 + u1) / 2, (u1 - u0) + 0.8, fl + o[3] + 0.2, 0.4)
	end
	return ops
end

function VS.shell(house)
	local f = HK.model(house, "House")
	local H = VS.HOUSE
	local C2, C3 = VS.C2, VS.C3
	local G0 = C2 - 0.25
	local TOP = 52 -- upper walls' top (roof plate)
	------------------------------------------------ floors
	box(f, "GroundFloor", H.x0 + 0.5, G0, H.z0 + 0.5, H.x1 - 0.5, C2, H.z1 - 0.5, COTTO, M.Slate)
	-- (round 43) the stair hole starts over the 4th step (6 studs of headroom there): the floor in front of the
	-- foot of the stair keeps its ceiling
	local hole = { 1574.8, 1583.4, H.z0 + 0.5, 624.5 }
	for _, b in ipairs(PB.rectMinus(H.x0 + 0.5, H.x1 - 0.5, H.z0 + 0.5, H.z1 - 0.5, { hole })) do
		box(f, "UpperSlab", b[1], C3 - 1, b[3], b[2], C3 - 0.25, b[4], STONE2, M.Limestone)
		box(f, "UpperFloor", b[1], C3 - 0.25, b[3], b[2], C3, b[4], Color3.fromRGB(156, 112, 76), M.WoodPlanks)
		box(f, "Ceiling", b[1], C3 - 1.06, b[3], b[2], C3 - 1, b[4], Color3.fromRGB(244, 238, 226), M.Plaster, { nc = true })
	end
	-- dark timber beams under the ground-floor ceiling (along z, every 2.5), stopping at the stair hole
	for x = H.x0 + 2, H.x1 - 1.5, 2.5 do
		if math.abs(x - 1566) < 0.9 or math.abs(x - 1584) < 0.9 or math.abs(x - 1596) < 0.9 then continue end
		local z0 = (x > hole[1] - 0.3 and x < hole[2] + 0.3) and 624.6 or H.z0 + 0.5
		box(f, "CeilingBeam", x - 0.25, C3 - 1.66, z0, x + 0.25, C3 - 1.06, H.z1 - 0.5, BEAM, M.Wood, { nc = true })
	end
	------------------------------------------------ ground floor walls
	VS.wall(f, { name = "FrontWall", axis = "x", line = H.z1, a = H.x0, b = H.x1, y0 = G0, h = C3 - G0, out = 1, floor = C2,
		wins = { { 1556, 2.6, 4.5, 3.5, true }, { 1602, 4, 3.5, 4.5, true } },
		doors = { { 1560, 1564, 8.5, -1, { double = true, glass = true } },
			{ 1572, 1578, 9, -1, { double = true, color = Color3.fromRGB(110, 70, 42) } }, { 1588, 1592, 8.5, -1, { double = true, glass = true } } }, doorName = "FrontDoor" })
	VS.wall(f, { name = "BackWall", axis = "x", line = H.z0, a = H.x0, b = H.x1, y0 = G0, h = C3 - G0, floor = C2 })
	VS.wall(f, { name = "SideWall", axis = "z", line = H.x0, a = H.z0, b = H.z1, y0 = G0, h = C3 - G0, out = -1, floor = C2, wins = { { 628, 3, 3.5, 4.5 } } })
	VS.wall(f, { name = "SideWall", axis = "z", line = H.x1, a = H.z0, b = H.z1, y0 = G0, h = C3 - G0, out = 1, floor = C2, wins = { { 629, 3, 3.5, 4.5 } } })
	VS.wall(f, { name = "InnerWall", axis = "z", line = 1566, a = H.z0, b = H.z1, y0 = G0, h = C3 - 1.06 - G0, floor = C2, openings = { { 628, 632, 8.5 } } })
	VS.wall(f, { name = "InnerWall", axis = "z", line = 1584, a = H.z0, b = H.z1, y0 = G0, h = C3 - 1.06 - G0, floor = C2, openings = { { 628, 632, 8.5 } } })
	VS.wall(f, { name = "InnerWall", axis = "z", line = 1596, a = H.z0, b = H.z1, y0 = G0, h = C3 - 1.06 - G0, floor = C2, openings = { { 626.5, 632.5, 8.5 } } })
	------------------------------------------------ upper floor walls
	VS.wall(f, { name = "FrontWallUp", axis = "x", line = H.z1, a = H.x0, b = H.x1, y0 = C3 - 1, h = TOP - (C3 - 1), out = 1, floor = C3,
		wins = { { 1556, 2.6, 3, 4.5, true }, { 1576, 3, 3, 4.5, true }, { 1587.5, 2.6, 3, 4.5, true }, { 1598.0, 2, 4.5, 3 }, { 1604, 2.6, 3.5, 4 } },
		doors = { { 1561, 1565, 8, -1, { double = true, glass = true } }, { 1591.0, 1595.5, 8, -1, { double = true, glass = true } } }, doorName = "BalconyDoor" })
	VS.wall(f, { name = "BackWallUp", axis = "x", line = H.z0, a = H.x0, b = H.x1, y0 = C3 - 1, h = TOP - (C3 - 1), out = -1, floor = C3,
		wins = { { 1561.8, 3, 4, 3.5 }, { 1576, 3, 3, 4.5 } },
		doors = { { 1591, 1597, 8, 1, { double = true, glass = true } } }, doorName = "TerraceDoor" })
	VS.wall(f, { name = "SideWallUp", axis = "z", line = H.x0, a = H.z0, b = H.z1, y0 = C3 - 1, h = TOP - (C3 - 1), out = -1, floor = C3, wins = { { 631, 3, 3, 4.5, true } } })
	VS.wall(f, { name = "SideWallUp", axis = "z", line = H.x1, a = H.z0, b = H.z1, y0 = C3 - 1, h = TOP - (C3 - 1), out = 1, floor = C3, wins = { { 630, 3, 3, 4.5, true } } })
	VS.wall(f, { name = "InnerWallUp", axis = "z", line = 1568, a = H.z0, b = H.z1, y0 = C3, h = TOP - 0.06 - C3, floor = C3, doors = { { 630, 634, 8, -1 } }, doorName = "MasterDoor" })
	VS.wall(f, { name = "InnerWallUp", axis = "x", line = 628, a = H.x0, b = 1568, y0 = C3, h = TOP - 0.06 - C3, floor = C3, doors = { { 1560.5, 1564.5, 8, -1 } }, doorName = "MasterBathDoor" })
	-- (round 43) the guest room's west wall moved to x1588: open floor past the top of the stair
	VS.wall(f, { name = "InnerWallUp", axis = "z", line = 1588, a = H.z0, b = 630, y0 = C3, h = TOP - 0.06 - C3, floor = C3 })
	-- (round 42b) a 5-wide corridor along the front (the landing opens straight into it); the guest room (with the
	-- door out to the back terrace) and a bigger bathroom behind it (the old study is gone)
	VS.wall(f, { name = "InnerWallUp", axis = "x", line = 630, a = 1588, b = H.x1, y0 = C3, h = TOP - 0.06 - C3, floor = C3,
		doors = { { 1595, 1599, 8, -1 }, { 1601, 1605, 8, -1 } }, doorName = "GuestDoor" })
	VS.wall(f, { name = "InnerWallUp", axis = "z", line = 1600, a = H.z0, b = 630, y0 = C3, h = TOP - 0.06 - C3, floor = C3 })
	box(f, "UpperCeiling", H.x0 + 0.5, TOP - 0.06, H.z0 + 0.5, H.x1 - 0.5, TOP, H.z1 - 0.5, Color3.fromRGB(244, 238, 226), M.Plaster)
	------------------------------------------------ the stair (ground floor hall, along the back wall, rising east)
	local st = HK.model(f, "Stair")
	local n = 11
	local rise = (C3 - C2) / n
	-- (round 43) the foot moved east: 4.5 studs of open floor in front of the bottom step (walk straight on), and
	-- upstairs the floor runs on past the top step to the guest room wall at x1588
	local SF, SE = 1571.6, 1583.4
	local str = (SE - SF) / n
	for i = 1, n do
		local x0 = SF + (i - 1) * str
		box(st, "StairStep", x0, C2, H.z0 + 0.5, x0 + str, C2 + rise * i, 624.5, Color3.fromRGB(226, 210, 182), M.Limestone)
		box(st, "StairNose", x0, C2 + rise * i - 0.12, 624.4, x0 + str, C2 + rise * i + 0.02, 624.5, COTTO, M.Slate, { nc = true })
	end
	PB.stairRail(st, V(SF + 0.6, C2, 624.4), V(SE - 1.5, C3 - rise, 624.4), { skipNewel = { false, true } })
	-- rail round the hole upstairs (its open long side; the top of the flight stays open)
	PB.stairRail(st, V(1574.5, C3, 624.9), V(SE - 1.5, C3, 624.9))
	PB.stairRail(st, V(1574.5, C3, 620.9), V(1574.5, C3, 624.9), { skipNewel = { false, true } })
	------------------------------------------------ loggia (arcade on the front, a balcony on top)
	local lg = HK.model(f, "Loggia")
	local zc = 641
	for i = 0, 7 do
		local x = H.x0 + i * 8
		box(lg, "LoggiaPier", x - 0.6, C2, zc - 0.6, x + 0.6, C3 - 1, zc + 0.6, STUCCO, M.Plaster)
		box(lg, "LoggiaPierBase", x - 0.8, C2, zc - 0.8, x + 0.8, C2 + 0.6, zc + 0.8, STONE, M.Limestone)
		box(lg, "LoggiaImpost", x - 0.8, C2 + 6.4, zc - 0.8, x + 0.8, C2 + 6.8, zc + 0.8, STONE, M.Limestone)
		if i < 7 then VS.archHead(lg, CFrame.new(x + 4, C2 + 6.8, zc), 6.8, (C3 - 1) - (C2 + 6.8 + 3.4), 1.2, STUCCO, M.Plaster) end
	end
	box(lg, "BalconySlab", H.x0 - 0.6, C3 - 1, H.z1 + 0.5, H.x1 + 0.6, C3, zc + 1.25, STONE2, M.Limestone)
	box(lg, "BalconyFloor", H.x0 - 0.6, C3, H.z1 + 0.5, H.x1 + 0.6, C3 + 0.05, zc + 1.25, COTTO, M.Slate)
	box(lg, "LoggiaCeiling", H.x0, C3 - 1.06, H.z1 + 0.5, H.x1, C3 - 1, zc - 0.6, Color3.fromRGB(244, 238, 226), M.Plaster, { nc = true })
	for x = H.x0 + 4, H.x1 - 4, 8 do HK.pendant(lg, "VS_Loggia", x, C3 - 1.06, (H.z1 + zc) / 2, 2.2, Color3.fromRGB(255, 220, 160)) end
	PB.balustrade(lg, V(H.x0 - 0.1, C3 + 0.05, zc + 0.4), V(H.x1 + 0.1, C3 + 0.05, zc + 0.4), { name = "BalconyBalustrade" }) -- (round 43: 0.35 further out, a clear 4-stud walk along the house)
	PB.balustrade(lg, V(H.x0 - 0.1, C3 + 0.05, H.z1 + 0.6), V(H.x0 - 0.1, C3 + 0.05, zc - 0.15), { name = "BalconyBalustrade", noEndPeds = true })
	PB.balustrade(lg, V(H.x1 + 0.1, C3 + 0.05, H.z1 + 0.6), V(H.x1 + 0.1, C3 + 0.05, zc - 0.15), { name = "BalconyBalustrade", noEndPeds = true })
	HK.switch(lg, "VS_Loggia", CFrame.lookAt(V(1579.4, C2 + 4.5, H.z1 + 0.56), V(1579.4, C2 + 4.5, H.z1 + 1.56)), "Loggia lights")
	------------------------------------------------ roof: two clay-tile planes, gable ends, ridge, eaves; a chimney
	local rf = HK.model(f, "Roof")
	local ov = 1.4
	local ridgeY, eave = TOP + 6.5, TOP
	local zR = (H.z0 + H.z1) / 2
	for _, sd in ipairs({ -1, 1 }) do
		local ze = sd < 0 and H.z0 - 0.5 - ov or H.z1 + 0.5 + ov
		local e = V(0, eave - ov * 6.5 / ((H.z1 - H.z0) / 2 + 0.5), ze)
		local r = V(0, ridgeY, zR)
		local mid = (e + r) / 2
		local len = (r - e).Magnitude
		local cf = CFrame.lookAt(V((H.x0 + H.x1) / 2, mid.Y, mid.Z), V((H.x0 + H.x1) / 2, r.Y, r.Z))
		P(rf, "RoofTiles", V(H.x1 - H.x0 + 1 + 2 * ov, 0.6, len), cf * CFrame.new(0, 0.3, 0), TERRA, ROOFMAT)
		P(rf, "RoofUnder", V(H.x1 - H.x0 + 1 + 2 * ov, 0.12, len), cf * CFrame.new(0, -0.06, 0), Color3.fromRGB(230, 218, 196), M.Plaster, { nc = true })
		P(rf, "Fascia", V(H.x1 - H.x0 + 1 + 2 * ov, 0.6, 0.25), CFrame.new((H.x0 + H.x1) / 2, e.Y - 0.1, ze + sd * 0.1), COTTO, M.Wood)
		-- gutter-line row of round tile ends
		for x = H.x0 - ov + 0.5, H.x1 + ov - 0.4, 0.9 do HL.ball(rf, "TileEnd", 0.45, CFrame.new(x, e.Y + 0.25, ze + sd * 0.05), HL.shade(TERRA, 0.1), ROOFMAT, { nc = true }) end
	end
	P(rf, "RidgeTile", V(H.x1 - H.x0 + 1 + 2 * ov, 0.7, 0.7), CFrame.new((H.x0 + H.x1) / 2, ridgeY + 0.45, zR) * CFrame.Angles(0, 0, 0), HL.shade(TERRA, 0.08), ROOFMAT, { shape = Enum.PartType.Cylinder })
	-- gable ends (stucco triangles: two wedges each)
	for _, x in ipairs({ H.x0, H.x1 }) do
		local hz = (H.z1 - H.z0) / 2 + 0.5
		local w1 = Instance.new("WedgePart"); w1.Anchored = true; w1.Size = V(1, ridgeY - TOP, hz); w1.CFrame = CFrame.new(x, (TOP + ridgeY) / 2, H.z0 - 0.5 + hz / 2); w1.Color = STUCCO; w1.Material = M.Plaster; w1.Name = "Gable"; w1.Parent = rf
		local w2 = w1:Clone(); w2.CFrame = CFrame.new(x, (TOP + ridgeY) / 2, H.z1 + 0.5 - hz / 2) * CFrame.Angles(0, math.rad(180), 0); w2.Parent = rf
		-- a little round vent in each gable
		P(rf, "GableVent", V(0.2, 1.4, 1.4), CFrame.new(x + (x < 1580 and -0.55 or 0.55), TOP + 2.6, zR), BEAM, M.Wood, { nc = true, shape = Enum.PartType.Cylinder })
	end
	box(rf, "Chimney", 1556, TOP - 0.1, 622.5, 1559, ridgeY + 3, 625.5, STUCCO, M.Plaster)
	box(rf, "ChimneyCap", 1555.6, ridgeY + 3, 622.1, 1559.4, ridgeY + 3.4, 625.9, STONE, M.Limestone)
	box(rf, "ChimneyHood", 1556.3, ridgeY + 3.4, 622.8, 1558.7, ridgeY + 4.4, 625.2, TERRA, ROOFMAT)
	------------------------------------------------ the tower on the back terrace (3 storeys, a belvedere at the top)
	local T = VS.TOWER
	local tw = HK.model(f, "Tower")
	local L1, L2, L3, TT = C3, C3 + 9.5, C3 + 19, C3 + 28
	local ty0 = C3 - 0.25
	-- walls: level 1 + 2 solid with arched windows; level 3 open arches (belvedere)
	local function tWall(axis, line, a, b, out, doors, noWin)
		VS.wall(tw, { name = "TowerWall", axis = axis, line = line, a = a, b = b, y0 = ty0, h = L3 - ty0, out = out, floor = L1,
			wins = noWin and {} or { { (a + b) / 2 + 2.5, 2.2, 13.5, 4 } }, doors = doors, doorName = "TowerDoor" })
		-- belvedere: corner piers + a parapet; open between
		local ax = axis == "x"
		for _, u in ipairs({ a, b }) do
			if ax then box(tw, "BelvederePier", u - 0.75, L3, line - 0.75, u + 0.75, TT, line + 0.75, STUCCO, M.Plaster)
			else box(tw, "BelvederePier", line - 0.75, L3, u - 0.75, line + 0.75, TT, u + 0.75, STUCCO, M.Plaster) end
		end
		local mid = (a + b) / 2
		if ax then box(tw, "BelvederePier", mid - 0.5, L3, line - 0.6, mid + 0.5, TT, line + 0.6, STUCCO, M.Plaster)
		else box(tw, "BelvederePier", line - 0.6, L3, mid - 0.5, line + 0.6, TT, mid + 0.5, STUCCO, M.Plaster) end
		for _, seg in ipairs({ { a + 0.75, mid - 0.5 }, { mid + 0.5, b - 0.75 } }) do
			local w = seg[2] - seg[1]
			local cu = (seg[1] + seg[2]) / 2
			local cf = ax and CFrame.new(cu, L3 + 5.5, line) or CFrame.new(line, L3 + 5.5, cu) * CFrame.Angles(0, math.rad(90), 0)
			VS.archHead(tw, cf, w, (TT - 0.2) - (L3 + 5.5 + w / 2), 1.2, STUCCO, M.Plaster)
			if ax then box(tw, "BelvedereParapet", seg[1], L3, line - 0.5, seg[2], L3 + 3.2, line + 0.5, STUCCO, M.Plaster)
			else box(tw, "BelvedereParapet", line - 0.5, L3, seg[1], line + 0.5, L3 + 3.2, seg[2], STUCCO, M.Plaster) end
		end
		if ax then box(tw, "TowerBand", a - 0.6, L3 - 0.5, line - 0.6, b + 0.6, L3 - 0.1, line + 0.6, STONE, M.Limestone)
		else box(tw, "TowerBand", line - 0.6, L3 - 0.5, a - 0.6, line + 0.6, L3 - 0.1, b + 0.6, STONE, M.Limestone) end
	end
	tWall("x", T.z1, T.x0, T.x1, 1, { { 1595.5, 1599.5, 8, -1, { double = true, color = Color3.fromRGB(110, 70, 42) } } })
	tWall("x", T.z0, T.x0, T.x1, -1, nil, true) -- (round 42: no window: it faces the back terrace's retaining wall)
	tWall("z", T.x0, T.z0, T.z1, -1)
	tWall("z", T.x1, T.z0, T.z1, 1)
	box(tw, "TowerTop", T.x0 - 0.9, TT - 0.2, T.z0 - 0.9, T.x1 + 0.9, TT + 0.6, T.z1 + 0.9, STONE, M.Limestone)
	box(tw, "TowerCeiling", T.x0 + 0.5, TT - 0.26, T.z0 + 0.5, T.x1 - 0.5, TT - 0.2, T.z1 - 0.5, Color3.fromRGB(244, 238, 226), M.Plaster, { nc = true })
	-- floors + stairs (round 42b): two L-shaped stairs, each with a corner landing; 3.5 wide, treads 1.0, 13 risers per
	-- storey. Every flight has open floor in front of its bottom step (you walk straight onto it) and at its top.
	box(tw, "TowerFloor", T.x0 + 0.5, ty0, T.z0 + 0.5, T.x1 - 0.5, L1, T.z1 - 0.5, COTTO, M.Slate)
	local ix0, ix1, iz0, iz1 = T.x0 + 0.5, T.x1 - 0.5, T.z0 + 0.5, T.z1 - 0.5
	local W, tr, NR = 3.5, 1.0, 13
	local r = (L2 - L1) / NR
	-- stair 1 (L1 -> L2): flight A up along the east wall (rising south), landing in the SE corner, flight B along the
	-- south wall (rising west); stair 2 (L2 -> L3): flight C along the west wall (rising north), landing in the NW
	-- corner, flight D along the north wall (rising east)
	local A0 = iz0 + W
	local B1 = ix1 - W
	local C0 = iz0 + 5.5
	local Cw1 = ix0 + W
	local D0 = iz1 - W
	local holes2 = { { B1 - 5 * tr, ix1, iz0, A0 }, { B1, ix1, A0, A0 + 6 * tr } }
	local holes3 = { { ix0, Cw1, C0, iz1 }, { Cw1, Cw1 + 6 * tr, D0, iz1 } }
	for _, lv in ipairs({ { L2, holes2 }, { L3, holes3 } }) do
		for _, b in ipairs(PB.rectMinus(ix0, ix1, iz0, iz1, lv[2])) do
			box(tw, "TowerFloor", b[1], lv[1] - 0.75, b[3], b[2], lv[1], b[4], COTTO, M.Slate)
		end
	end
	for k = 1, 6 do -- A (6 steps)
		local z1 = A0 + (7 - k) * tr
		box(tw, "TowerStep", B1, L1, z1 - tr, ix1, L1 + r * k, z1, STONE, M.Limestone)
	end
	for k = 1, 5 do -- C (5 steps)
		local zc0 = C0 + (k - 1) * tr
		box(tw, "TowerStep", ix0, L2, zc0, Cw1, L2 + r * k, zc0 + tr, STONE, M.Limestone)
	end
	box(tw, "TowerLanding", B1, L1, iz0, ix1, L1 + r * 7, A0, STONE, M.Limestone)
	box(tw, "TowerLanding", ix0, L2, C0 + 5 * tr, Cw1, L2 + r * 6, iz1, STONE, M.Limestone)
	for j = 1, 5 do -- B (5 steps)
		box(tw, "TowerStep", B1 - j * tr, L1, iz0, B1 - (j - 1) * tr, L1 + r * (7 + j), A0, STONE, M.Limestone)
	end
	for j = 1, 6 do -- D (6 steps)
		box(tw, "TowerStep", Cw1 + (j - 1) * tr, L2, D0, Cw1 + j * tr, L2 + r * (6 + j), iz1, STONE, M.Limestone)
	end
	-- rails: on the open side of every flight, on the landing's open bit, and round the floor holes above (open where
	-- a flight arrives)
	PB.stairRail(tw, V(B1 + 0.25, L1 + r, A0 + 6 * tr - 0.4), V(B1 + 0.25, L1 + 6 * r, A0 + 0.4))
	PB.stairRail(tw, V(B1 - 0.4, L1 + 8 * r, A0 - 0.25), V(B1 - 5 * tr + 0.55, L1 + 12 * r, A0 - 0.25))
	PB.stairRail(tw, V(Cw1 - 0.25, L2 + r, C0 + 0.4), V(Cw1 - 0.25, L2 + 5 * r, C0 + 5 * tr - 0.4))
	PB.stairRail(tw, V(Cw1 + 0.4, L2 + 7 * r, D0 + 0.25), V(Cw1 + 6 * tr - 0.4, L2 + 12 * r, D0 + 0.25))
	PB.stairRail(tw, V(B1 - 0.15, L2, A0 + 0.2), V(B1 - 0.15, L2, A0 + 6 * tr - 0.2))
	PB.stairRail(tw, V(B1 + 0.2, L2, A0 + 6 * tr + 0.15), V(ix1 - 0.2, L2, A0 + 6 * tr + 0.15))
	PB.stairRail(tw, V(B1 - 5 * tr + 0.55, L2, A0 + 0.1), V(B1 - 0.5, L2, A0 + 0.1), { skipNewel = { true, false } })
	PB.stairRail(tw, V(Cw1 + 0.15, L3, C0 + 0.2), V(Cw1 + 0.15, L3, D0 - 0.4))
	PB.stairRail(tw, V(ix0 + 0.2, L3, C0 - 0.15), V(Cw1 - 0.1, L3, C0 - 0.15))
	PB.stairRail(tw, V(Cw1 + 0.5, L3, D0 - 0.15), V(Cw1 + 6 * tr - 0.4, L3, D0 - 0.15))
	-- the corner past the top of flight A on the middle floor is a dead end: a tall cupboard fills it
	box(tw, "TowerCupboard", Cw1 + 6 * tr + 0.2, L2, A0 + 6 * tr + 0.5, ix1, L2 + 7.4, iz1, BEAM, M.Wood)
	-- pyramid roof (4 corner wedges) with a finial
	local rx0, rx1, rz0, rz1 = T.x0 - 1.2, T.x1 + 1.2, T.z0 - 1.2, T.z1 + 1.2
	local hw, hd = (rx1 - rx0) / 2, (rz1 - rz0) / 2
	local rh = 7
	local cx, cz = (rx0 + rx1) / 2, (rz0 + rz1) / 2
	for k = 0, 3 do
		local cw = Instance.new("CornerWedgePart"); cw.Anchored = true; cw.Size = V(hw, rh, hd); cw.Color = TERRA; cw.Material = ROOFMAT; cw.Name = "TowerRoof"
		cw.CFrame = CFrame.new(cx, TT + 0.6 + rh / 2, cz) * CFrame.Angles(0, math.rad(90 * k), 0) * CFrame.new(-hw / 2, 0, -hd / 2) * CFrame.Angles(0, math.rad(-90), 0) -- (a corner wedge's peak is at its +X -Z corner: turned to the tower's middle)
		cw.Parent = tw
	end
	HL.ball(tw, "TowerFinial", 0.9, CFrame.new(cx, TT + 0.6 + rh + 0.4, cz), GOLD, M.Metal)
	HK.ceilingLight(tw, "VS_Tower", cx, L2 - 0.75, cz + 3, 14)
	HK.ceilingLight(tw, "VS_Tower", cx, L3 - 0.75, cz - 3, 14)
	HK.ceilingLight(tw, "VS_Tower", cx, TT - 0.26, cz, 16)
	HK.switch(tw, "VS_Tower", CFrame.lookAt(V(1594.4, L1 + 4.5, T.z1 - 0.56), V(1594.4, L1 + 4.5, T.z1 - 1.56)), "Tower lights")
	return f
end

---------------------------------------------------------------------------------------------- rooms
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
-- (round 43) fill the space behind a bath's taps with a tiled ledge (no narrow gap left there); the tap pole
-- now stands on the ledge
function VS.tubDeck(parent, tub, x0, z0, x1, z1, y)
	local tb = tub:FindFirstChild("TapBase"); if tb then tb:Destroy() end
	local top = y + 0.9
	box(parent, "TubDeck", x0, y, z0, x1, top, z1, Color3.fromRGB(226, 210, 182), M.Limestone)
	-- square ends (a round end leaves little gaps in the corners) and a tray that sits inside the rim
	for _, p in ipairs(tub:GetChildren()) do
		if p:IsA("BasePart") and (p.Name == "TubEnd" or p.Name == "WaterEnd") then p.Shape = Enum.PartType.Block end
		if p.Name == "Tray" then p.Size = V(p.Size.X - 0.6, p.Size.Y, p.Size.Z) end
	end
	local tap = tub:FindFirstChild("Tap")
	if tap then
		local sz = tap.Size
		local len = math.max(sz.X, sz.Y, sz.Z)
		local yTop = tap.Position.Y + len / 2
		local nl = yTop - top
		if nl > 0.3 then
			if sz.X == len then tap.Size = V(nl, sz.Y, sz.Z) elseif sz.Y == len then tap.Size = V(sz.X, nl, sz.Z) else tap.Size = V(sz.X, sz.Y, nl) end
			tap.CFrame = tap.CFrame + V(0, (top + yTop) / 2 - tap.Position.Y, 0)
		end
	end
end

function VS.rooms(house)
	local R = HK.model(house, "Rooms")
	local C2, C3 = VS.C2, VS.C3
	local CG = C3 - 1.06 -- ground-floor ceiling
	local CU = 51.94 -- upper ceiling
	local LINEN = Color3.fromRGB(236, 228, 210)
	local OLIVE = Color3.fromRGB(122, 132, 92)
	local TEAL = Color3.fromRGB(52, 108, 116)
	local RUST = Color3.fromRGB(170, 84, 52)
	local WAL = Color3.fromRGB(110, 76, 50)
	------------------------------------------------ living room (fireplace under the chimney). Round 42b: the furniture
	-- stands against the walls so the middle of the room is open (no narrow gaps between pieces)
	do
		local m, g = HK.model(R, "Living"), "VS_Living"
		HK.fireplace(m, at(1557.5, C2, 620.5, "+z"), 4, g)
		HL.art(m, at(1557.5, C2 + 7.6, 620.62, "+z"), 4, 2.6, 301)
		HL.rug(m, at(1559, C2, 627, "-z"), 10, 7, LINEN, RUST)
		-- (round 43) the sofa against the front wall (its ends touch the side wall and the door frame), a cabinet
		-- in the corner beside the fireplace: every gap is either closed or 4.5+ studs wide
		HL.sofa(m, at(1555.95, C2, 633.5, "-z"), 6.5, LINEN, RUST)
		HK.bookshelf(m, at(1562.2, C2, 621.25, "+z"), 5.4, 8, WAL)
		box(m, "SideCabinet", 1552.5, C2, 620.5, 1554.0, C2 + 2.8, 623.1, WAL, M.Wood)
		box(m, "SideCabinetTop", 1552.5, C2 + 2.8, 620.5, 1554.0, C2 + 3.0, 623.1, Color3.fromRGB(226, 210, 182), M.Limestone)
		HL.plant(m, at(1553.3, C2 + 3.0, 621.8, "+x"), 0.95, COTTO)
		HL.chandelier(m, g, 1558.5, CG, 627.5, 2.8, 2.2)
		sw(m, g, 1565.44, C2 + 4.5, 633.2, "-x", "Living room lights")
	end
	------------------------------------------------ hall (front door, the stair along the back)
	do
		local m, g = HK.model(R, "Hall"), "VS_Hall"
		-- (round 43) open floor in front of the foot of the stair (the cupboard that stood there is gone)
		for _, x in ipairs({ 1568.0, 1582.0 }) do
			HL.console(m, at(x, C2, 634.6, "-z"), 3, WAL)
			PB.mirror(m, at(x, C2 + 6.5, 635.38, "-z"), 2.2, 3)
			HL.plant(m, at(x, C2 + 2.35, 634.6, "-z"), 1.4, COTTO)
		end
		HL.rug(m, at(1575, C2, 630, "-z"), 6, 5, LINEN, TEAL)
		HK.pendant(m, g, 1575, CG, 629.5, 2.5, Color3.fromRGB(255, 214, 150))
		sw(m, g, 1571.0, C2 + 4.5, 635.44, "-z", "Hall lights")
	end
	------------------------------------------------ dining room: the table along the back wall (chairs on the room side)
	do
		local m, g = HK.model(R, "Dining"), "VS_Dining"
		HL.rug(m, at(1590, C2, 627, "-z"), 9, 8, LINEN, OLIVE)
		local dt = HL.diningTable(m, CFrame.new(1590, C2, 622.3), 10.6, 3.2, 4, WAL, LINEN)
		for _, p in ipairs(dt:GetDescendants()) do
			if p.Name == "PedestalCap" then p.CFrame = p.CFrame * CFrame.new(0, -0.04, 0) end
			if p.Name == "Runner" then p:Destroy() end
		end
		for _, c in ipairs(dt:GetChildren()) do if c:IsA("Model") and (c:GetPivot().Position.Z < 622.3 or math.abs(c:GetPivot().Position.X - 1590) > 5.0) then c:Destroy() end end
		-- (round 43) one long bench instead of chairs (no narrow gaps between chairs)
		for _, c in ipairs(dt:GetChildren()) do if c:IsA("Model") and c.Name:match("Chair") then c:Destroy() end end
		HL.bench(m, at(1590, C2, 624.85, "-z"), 10.9, OLIVE)
		HL.art(m, at(1590, C2 + 7.2, 620.62, "+z"), 4, 2.4, 302)
		HL.chandelier(m, g, 1590, CG, 625, 2.6, 2.4)
		sw(m, g, 1584.56, C2 + 4.5, 633.4, "+x", "Dining room lights")
	end
	------------------------------------------------ kitchen: the run along the back wall, a pantry wall along the side
	do
		local m, g = HK.model(R, "Kitchen"), "VS_Kitchen"
		HL.kitchen(m, at(1600.4, C2, 621.8, "+z"), 7.8, Color3.fromRGB(110, 132, 108), Color3.fromRGB(236, 230, 218), g)
		HK.fridge(m, at(1605.9, C2, 621.9, "+z"))
		box(m, "Pantry", 1605.6, C2, 628.2, 1607.5, C2 + 7.6, 635.5, Color3.fromRGB(110, 132, 108), M.Wood)
		for z = 628.2, 635.5 - 2.2, 2.4 do box(m, "PantrySeam", 1605.54, C2 + 0.2, z + 2.1, 1605.6, C2 + 7.4, z + 2.16, Color3.fromRGB(80, 98, 78), M.Wood, { nc = true }) end
		for _, x in ipairs({ 1600.25, 1602.75 }) do HK.pendant(m, g, x, CG, 628, 4, Color3.fromRGB(255, 220, 160)) end
		P(m, "PanRail", V(6, 0.15, 0.15), CFrame.new(1602, C2 + 7.4, 620.75), Color3.fromRGB(184, 115, 51), M.Metal, { nc = true })
		for k = 0, 4 do HL.vcyl(m, "Pan", 0.25, 1.0, CFrame.new(1599.6 + k * 1.2, C2 + 6.3, 620.9), Color3.fromRGB(190, 110, 60), M.Metal, { nc = true }) end
		sw(m, g, 1596.56, C2 + 4.5, 633.6, "+x", "Kitchen lights")
	end
	------------------------------------------------ master bedroom + bath
	do
		local m, g = HK.model(R, "Master"), "VS_Master"
		HL.rug(m, at(1561, C3, 632, "-z"), 9, 6, LINEN, TEAL)
		HL.bed(m, at(1555.5, C3, 632.05, "+x"), 5.4, 5.0, WAL, LINEN, TEAL, true)
		HL.art(m, at(1566.2, C3 + 6.8, 628.62, "+z"), 1.6, 2.2, 303)
		for _, x in ipairs({ 1559.2, 1566.95 }) do
			local c = HL.curtain(m, at(x, C3, 635.15, "-z"), 0.9, 8.4, LINEN)
			local k = 0
			for _, p in ipairs(c:GetChildren()) do if p.Name == "Pleat" then k += 1; if k % 2 == 0 then p.Size = p.Size - V(0, 0.05, 0); p.CFrame = p.CFrame * CFrame.new(0, -0.025, 0) end end end
		end
		HL.chandelier(m, g, 1559, CU, 630.8, 2.4, 2)
		sw(m, g, 1567.44, C3 + 4.5, 635.0, "-x", "Bedroom lights")
		local b, gb = HK.model(R, "MasterBath"), "VS_MasterBath"
		-- (round 43) the bath along the side wall (a tiled ledge behind the taps), basin and toilet against the
		-- back wall: a 4.7-stud clear strip along the front with nothing sticking out into it
		local tub = HL.bathtub(b, CFrame.new(1553.95, C3, 624.475), 5.95, 2.8, gb)
		VS.tubDeck(b, tub, 1552.5, 620.5, 1555.35, 621.5, C3)
		HL.vanity(b, at(1556.7, C3, 621.4, "+z"), 2.4, gb)
		PB.wallToilet(b, at(1566.7, C3, 620.6, "+z"))
		HL.towelRail(b, at(1556.6, C3, 627.45, "-z"))
		HK.ceilingLight(b, gb, 1560, CU, 624, 12)
		sw(b, gb, 1559.3, C3 + 4.5, 627.44, "-z", "Lights")
	end
	------------------------------------------------ landing: kept open; a bench against the front wall under a painting
	do
		local m, g = HK.model(R, "Landing"), "VS_Landing"
		HL.bench(m, at(1576, C3, 634.6, "-z"), 4, TEAL)
		HL.rug(m, at(1576, C3, 630.6, "-z"), 9, 6, LINEN, RUST)
		HL.art(m, at(1576, C3 + 6.2, 635.38, "-z"), 2.6, 2.2, 304)
		HL.chandelier(m, g, 1576, CU, 629.5, 2.4, 2)
		sw(m, g, 1587.44, C3 + 4.5, 626.0, "-x", "Landing lights")
	end
	------------------------------------------------ corridor (5.5 wide), guest room, bathroom
	do
		local m, g = HK.model(R, "Corridor"), "VS_Corridor"
		HL.rug(m, at(1596, C3, 633.0, "-z"), 14, 3.0, LINEN, TEAL)
		HL.art(m, at(1591.5, C3 + 6.6, 630.56, "+z"), 2.6, 2, 305)
		for _, x in ipairs({ 1589, 1601 }) do HK.ceilingLight(m, g, x, CU, 633.0, 12) end
		sw(m, g, 1587.44, C3 + 4.5, 629.0, "-x", "Corridor lights")
	end
	do
		local m, g = HK.model(R, "Guest"), "VS_Guest"
		-- (round 43) the bed along the front wall, head to the west wall: 4.7 studs clear in front of it
		HL.bed(m, at(1591.6, C3, 627.35, "+x"), 3.6, 4.8, WAL, LINEN, RUST)
		HL.art(m, at(1588.62, C3 + 7.5, 627.35, "+x"), 3, 1.8, 306)
		HK.ceilingLight(m, g, 1593, CU, 624.5, 14)
		sw(m, g, 1599.44, C3 + 4.5, 627.0, "-x", "Lights")
	end
	do
		local m, g = HK.model(R, "Bath"), "VS_Bath"
		-- (round 43) basin, toilet and a linen cupboard in one flush run along the east wall
		local tub = HL.bathtub(m, CFrame.new(1604.475, C3, 621.95) * CFrame.Angles(0, math.rad(90), 0), 5.95, 2.8, g)
		VS.tubDeck(m, tub, 1600.5, 620.5, 1601.5, 623.35, C3)
		HL.vanity(m, at(1606.35, C3, 624.5, "-x"), 2.0, g)
		PB.wallToilet(m, at(1607.45, C3, 626.35, "-x"))
		box(m, "LinenCupboard", 1605.35, C3, 627.1, 1607.5, C3 + 7.6, 629.5, Color3.fromRGB(236, 230, 218), M.Wood)
		HK.ceilingLight(m, g, 1604, CU, 625, 10)
		sw(m, g, 1600.56, C3 + 4.5, 628.6, "+x", "Lights")
	end
	------------------------------------------------ tower rooms
	do
		local T = VS.TOWER
		local m = HK.model(R, "TowerRooms")
		local L1, L2, L3 = C3, C3 + 9.5, C3 + 19
		-- (round 42b, 15 x 15 tower) ground floor: an open garden room: a console flush against the west wall with a
		-- mirror and a lamp, a rug, a plant in the corner by the door (the way to the stair kept wide open)
		HL.rug(m, at(1596.5, L1, 608.5, "-z"), 7, 5, LINEN, OLIVE)
		box(m, "Console", 1590.5, L1, 606.5, 1591.9, L1 + 2.8, 611.5, WAL, M.Wood)
		HL.tableLamp(m, at(1591.2, L1 + 2.8, 607.6, "+x"), "VS_Tower", 1.4)
		PB.mirror(m, at(1590.56, L1 + 5.6, 609.0, "+x"), 2.6, 3.2)
		HL.plant(m, at(1591.4, L1, 612.6, "+x"), 4, COTTO)
		-- middle floor: a stair hall, kept open; two paintings
		HL.art(m, at(1597.5, L2 + 6.6, 599.56, "+z"), 2.6, 1.8, 405)
		HL.art(m, at(1593.2, L2 + 6.5, 599.56, "+z"), 2.0, 1.6, 406)
		-- the belvedere: one bench and a telescope on a tripod, lots of room to walk round
		HL.bench(m, at(1603.55, L3, 601.55, "-x"), 4, TEAL)
		local TX, TZ = 1603.3, 604.75
		for k = 0, 2 do
			local a = k * 2 * math.pi / 3
			P(m, "TripodLeg", V(0.12, 3.4, 0.12), CFrame.new(TX + math.cos(a) * 0.6, L3 + 1.6, TZ + math.sin(a) * 0.6) * CFrame.Angles(math.sin(a) * 0.25, 0, -math.cos(a) * 0.25), Color3.fromRGB(60, 60, 64), M.Metal, { nc = true })
		end
		P(m, "TripodHead", V(0.4, 0.4, 0.4), CFrame.new(TX, L3 + 3.2, TZ), Color3.fromRGB(60, 60, 64), M.Metal, { nc = true })
		P(m, "Telescope", V(0.5, 0.5, 2.6), CFrame.new(TX, L3 + 3.45, TZ) * CFrame.Angles(math.rad(20), math.rad(30), 0), GOLD, M.Metal, { nc = true, shape = Enum.PartType.Cylinder })
	end
	return R
end

---------------------------------------------------------------------------------------------- the vineyard on the slope behind
VS.VINE_ROWS = { 590, 582, 574, 566, 558, 550 } -- row centres (middle of a 4-stud terrain cell: dirt strip under each row)
VS.VINE_X = { { 1544, 1576 }, { 1592, 1624 } } -- (gap for the stair, round 42: stair centre VS.STAIR_X = 1584)
local function rod(parent, name, a, b, d, color, mat, o)
	local len = (b - a).Magnitude
	o = o or {}; o.shape = Enum.PartType.Cylinder
	return P(parent, name, V(len, d, d), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), color, mat, o)
end
local function cypress(parent, p, h, rng)
	local m = HK.model(parent, "Cypress")
	HL.vcyl(m, "CypressTrunk", 1.6, 0.5, CFrame.new(p - V(0, 0.4, 0)), Color3.fromRGB(96, 78, 60), M.Wood)
	local c = P(m, "CypressCrown", V(2.6, h, 2.6), CFrame.new(p + V(0, 1 + h / 2, 0)), HL.tint(Color3.fromRGB(46, 78, 48), rng:NextNumber(-0.06, 0.06)), M.Grass, { nc = true })
	local sm = Instance.new("SpecialMesh"); sm.MeshType = Enum.MeshType.Sphere; sm.Parent = c
	return m
end
function VS.vineyard(house)
	local C3 = VS.C3
	local T = workspace.Terrain
	local f = HK.model(house.Site, "Vineyard")
	local rng = Random.new(31)
	-- 1. the stair: 0.8 rise / 1 stud tread from the back terrace until it meets the slope
	local SX = VS.STAIR_X
	local steps = {}
	local zz, yy = 598.4, C3
	for k = 1, 45 do
		local g = (ground(SX - 5.5, zz - 1.5) + ground(SX + 5.5, zz - 1.5)) / 2 -- (the sides: the middle is cut on a rebuild)
		if yy >= g - 0.3 then break end
		yy += 0.8
		table.insert(steps, { z0 = zz - 1, z1 = zz, y = yy, nw = ground(SX - 5, zz - 0.5), ne = ground(SX + 5, zz - 0.5) })
		zz -= 1
	end
	VS.stairTop = { z = zz, y = yy }
	-- natural ground under every vine post (sampled before the stair corridor is cut)
	local rows = {}
	for _, z in ipairs(VS.VINE_ROWS) do
		local r = { z = z, segs = {} }
		for _, span in ipairs(VS.VINE_X) do
			local pts = {}
			local nseg = math.ceil((span[2] - span[1]) / 6.5)
			for q = 0, nseg do local x = span[1] + (span[2] - span[1]) * q / nseg; table.insert(pts, V(x, ground(x, z), z)) end
			table.insert(r.segs, pts)
		end
		table.insert(rows, r)
	end
	-- 2. terrain: cut the stair corridor (x1572..1580) under the steps; dirt strips under the rows, the rest grass
	local reg = Region3.new(V(1536, 36, 544), V(1632, 92, 600))
	local mats, occ = T:ReadVoxels(reg, 4)
	local sx, sy, sz = mats.Size.X, mats.Size.Y, mats.Size.Z
	for i = 1, sx do
		local x = 1536 + (i - 0.5) * 4
		for k = 1, sz do
			local z = 544 + (k - 0.5) * 4
			local cut
			if x > SX - 4 and x < SX + 4 then
				for _, st in ipairs(steps) do
					if st.z1 > z - 2 and st.z0 < z + 2 then cut = math.min(cut or 1e9, st.y - 2.6) end
				end
				if z < zz + 2 and z > zz - 2 then cut = math.min(cut or 1e9, yy - 2.3) end
			end
			local dirt = false
			for _, rz in ipairs(VS.VINE_ROWS) do
				if math.abs(z - rz) < 1 then
					for _, span in ipairs(VS.VINE_X) do if x > span[1] - 2 and x < span[2] + 2 then dirt = true end end
				end
			end
			for j = 1, sy do
				local yb = 36 + (j - 1) * 4
				if cut then
					local o = math.clamp((cut - yb) / 4, 0, 1)
					mats[i][j][k] = o > 0 and M.Ground or M.Air
					occ[i][j][k] = o
				elseif occ[i][j][k] > 0 and mats[i][j][k] ~= M.Water and not VS.target(x, z) then -- (round 42: not under the terrace: grass blades came up through the tower floor)
					if dirt then mats[i][j][k] = M.Ground
					elseif mats[i][j][k] == M.Ground or mats[i][j][k] == M.Mud or mats[i][j][k] == M.Rock or mats[i][j][k] == M.Sandstone then mats[i][j][k] = M.Grass end
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
	-- 3. steps + cheek walls that follow the slope (they hold the ground back on both sides)
	local st = HK.model(f, "VineyardStair")
	for _, q in ipairs(steps) do
		box(st, "VineyardStep", SX - 2, C3 - 0.25, q.z0, SX + 2, q.y, q.z1, STONE, M.Limestone)
		local cz1 = math.min(q.z1, 594.8) -- (inside the back wall the wall itself is the cheek)
		if cz1 > q.z0 + 0.05 then
			box(st, "VineyardStepCheek", SX - 4, C3 - 0.25, q.z0, SX - 2, math.max(q.y + 1.0, q.nw + 0.6), cz1, STONE2, M.Limestone)
			box(st, "VineyardStepCheek", SX + 2, C3 - 0.25, q.z0, SX + 4, math.max(q.y + 1.0, q.ne + 0.6), cz1, STONE2, M.Limestone)
		end
	end
	-- landing at the top, flanked by urns
	box(st, "VineyardLanding", SX - 4, yy - 3, zz - 3, SX + 4, yy, zz, STONE, M.Limestone)
	for _, x in ipairs({ SX - 4.8, SX + 4.8 }) do
		HL.vcyl(st, "UrnBase", 1.2, 1.4, CFrame.new(x, ground(x, zz - 1.5) - 0.2, zz - 1.5), STONE2, M.Limestone)
		HL.ball(st, "UrnBowl", 1.6, CFrame.new(x, ground(x, zz - 1.5) + 1.6, zz - 1.5), COTTO, M.Slate)
		HL.ball(st, "UrnPlant", 1.3, CFrame.new(x, ground(x, zz - 1.5) + 2.5, zz - 1.5), LEAF, M.Grass, { nc = true })
	end
	-- 4. the vines: posts, two wires, a leafy canopy, trunks and bunches of grapes
	local WOOD = Color3.fromRGB(122, 96, 68)
	local WIRE = Color3.fromRGB(150, 150, 154)
	local GRAPE = Color3.fromRGB(78, 38, 82)
	local n = 0
	for _, r in ipairs(rows) do
		local rm = HK.model(f, "VineRow")
		for _, pts in ipairs(r.segs) do
			for i, p in ipairs(pts) do
				local endPost = i == 1 or i == #pts
				P(rm, "VinePost", V(endPost and 0.4 or 0.28, 4.6, endPost and 0.4 or 0.28), CFrame.new(p + V(0, 1.7, 0)), WOOD, M.Wood)
				local nxt = pts[i + 1]
				if nxt then
					for _, h in ipairs({ 2.0, 3.4 }) do rod(rm, "VineWire", p + V(0, h, 0), nxt + V(0, h, 0), 0.06, WIRE, M.Metal, { nc = true, noShadow = true }) end
					local a, b = p + V(0, 3.0, 0), nxt + V(0, 3.0, 0)
					local len = (b - a).Magnitude
					P(rm, "VineCanopy", V(len - 0.4, 1.5, 1.1), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), HL.tint(Color3.fromRGB(78, 116, 48), rng:NextNumber(-0.06, 0.06)), M.Grass, { nc = true })
					for t = 0.2, 0.85, 0.3 do
						local c = a:Lerp(b, t)
						HL.ball(rm, "VineLeaves", rng:NextNumber(1.3, 1.8), CFrame.new(c + V(0, rng:NextNumber(0.2, 0.6), rng:NextNumber(-0.25, 0.25))), HL.tint(Color3.fromRGB(88, 128, 54), rng:NextNumber(-0.08, 0.06)), M.Grass, { nc = true })
						local gnd = p:Lerp(nxt, t)
						rod(rm, "VineTrunk", gnd + V(0, -0.3, 0), c + V(0, -0.9, 0), 0.22, Color3.fromRGB(96, 72, 52), M.Wood, { nc = true })
						for _, side in ipairs({ -1, 1 }) do
							if rng:NextNumber() < 0.7 then
								local gp = c + V(rng:NextNumber(-0.6, 0.6), -1.05, side * 0.5)
								HL.ball(rm, "Grapes", 0.5, CFrame.new(gp), GRAPE, M.SmoothPlastic, { nc = true, noShadow = true })
								HL.ball(rm, "Grapes", 0.34, CFrame.new(gp + V(0, -0.32, 0)), HL.tint(GRAPE, -0.05), M.SmoothPlastic, { nc = true, noShadow = true })
							end
						end
					end
				end
				n += 1
			end
		end
	end
	-- 5. cypresses along both sides of the vineyard, a bench under them at the top of the stair
	for z = 552, 590, 9.5 do
		cypress(f, V(1539, ground(1539, z), z), rng:NextNumber(8, 11), rng)
		cypress(f, V(1629, ground(1629, z), z), rng:NextNumber(8, 11), rng)
	end
	VS.grassUp()
	return f
end
-- bare banks round the villa (cut faces, old dirt) back to grass; under the paving / drive stays Ground
function VS.grassUp()
	local T = workspace.Terrain
	local reg = Region3.new(V(1528, 8, 588), V(1680, 84, 704))
	local mats, occ = T:ReadVoxels(reg, 4)
	local sx, sy, sz = mats.Size.X, mats.Size.Y, mats.Size.Z
	local bare = { [M.Ground] = true, [M.Mud] = true, [M.Rock] = true, [M.Sandstone] = true, [M.Sand] = true }
	local n = 0
	for i = 1, sx do
		local x = 1528 + (i - 0.5) * 4
		for k = 1, sz do
			local z = 588 + (k - 0.5) * 4
			local keep = VS.target(x, z) ~= nil or (x > VS.STAIR_X - 4 and x < VS.STAIR_X + 4 and z < 600)
			-- (cells right next to paving stay as they are too: grass blades poke through the edges)
			for _, d in ipairs({ { 4, 0 }, { -4, 0 }, { 0, 4 }, { 0, -4 } }) do if VS.target(x + d[1], z + d[2]) then keep = true end end
			if not keep then
				for j = 1, sy do
					if occ[i][j][k] > 0 and bare[mats[i][j][k] ] then mats[i][j][k] = M.Grass; n += 1 end
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
	return n
end

return VS
