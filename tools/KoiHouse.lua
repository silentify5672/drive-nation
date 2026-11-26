-- Koi House (Highcrest medium house 3): a Japanese modern house on the ridge, east of the main road.
-- Gate + car court (carport), charred-timber house on a stone plinth (genkan, kitchen, living / dining, tatami
-- bedroom, bedroom, bath with a wooden tub), engawa deck, koi pond with a red bridge to a tea house over the water,
-- raked zen garden, bamboo, maples, pines, stone lanterns. Round 41.
local KH = {}
local V = Vector3.new
local M = Enum.Material
local CS = game:GetService("CollectionService")
local HK, HL, PB, VS, P
function KH.init(hk, hl, pb, vs, hh) HK = hk; HL = hl; PB = pb; VS = vs; KH.HH = hh; P = hk.P end

KH.G = 23.0 -- garden / court surface
KH.PL = 24.3 -- plinth top = genkan floor = engawa deck
KH.F = 24.9 -- house floor top
KH.Y0 = 34.9 -- roof underside at the wall lines
KH.CE = 34.2 -- ceilings
KH.PLOT = { x0 = 1444, x1 = 1508, z0 = 4, z1 = 72 }
KH.HOUSE = { x0 = 1472, x1 = 1502, z0 = 30, z1 = 56 }
KH.POND = { x0 = 1476, x1 = 1504, z0 = 8, z1 = 24, bottom = 20, water = 22.6 }
KH.TEA = { x0 = 1493, x1 = 1501, z0 = 12, z1 = 20 } -- tea room walls (platform 1 wider all round)

local CHAR = Color3.fromRGB(46, 42, 40)
local CEDAR = Color3.fromRGB(198, 160, 114)
local OAK = Color3.fromRGB(182, 146, 104)
local PAPER = Color3.fromRGB(246, 240, 226)
local PLASTER = Color3.fromRGB(238, 232, 218)
local ROOF = Color3.fromRGB(62, 64, 68)
local STONE = Color3.fromRGB(132, 130, 124)
local STONE2 = Color3.fromRGB(100, 98, 94)
local SAND = Color3.fromRGB(226, 222, 210)
local PEBBLE = Color3.fromRGB(176, 172, 164)
local RED = Color3.fromRGB(182, 42, 34)
local TATAMI = Color3.fromRGB(200, 192, 142)
local INDIGO = Color3.fromRGB(44, 58, 98)
local LINEN = Color3.fromRGB(236, 228, 212)
local MOSS = Color3.fromRGB(84, 112, 56)
local GOLD = Color3.fromRGB(201, 164, 92)
local INK = Color3.fromRGB(30, 30, 32)
local LEAF = Color3.fromRGB(64, 104, 52)

local function box(...) return VS.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function rp() local r = RaycastParams.new(); r.FilterType = Enum.RaycastFilterType.Include; r.FilterDescendantsInstances = { workspace.Terrain }; return r end
local function ground(x, z) local h = workspace:Raycast(V(x, 200, z), V(0, -300, 0), rp()); return h and h.Position.Y or 0 end
KH.ground = ground
local function inPlot(x, z) local p = KH.PLOT; return x > p.x0 and x < p.x1 and z > p.z0 and z < p.z1 end
local function mesh(part, kind, scale) local sm = Instance.new("SpecialMesh"); sm.MeshType = kind or Enum.MeshType.Sphere; if scale then sm.Scale = scale end; sm.Parent = part; return sm end
local function rod(parent, name, a, b, d, color, mat, o)
	local oo = { shape = Enum.PartType.Cylinder } -- (a copy: callers pass shared option tables)
	for k, v in pairs(o or {}) do if k ~= "shape" then oo[k] = v end end
	o = oo
	return P(parent, name, V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), color, mat, o)
end
-- a thin board between two points (local X along a -> b), w wide (horizontal), t thick
local function plank(parent, name, a, b, w, t, color, mat, o)
	local d = b - a
	local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0)
	return P(parent, name, V(d.Magnitude, t, w), cf, color, mat, o)
end

---------------------------------------------------------------------------------------------- terrain
function KH.target(x, z)
	local G = KH.G
	if inPlot(x, z) then return G - 2.3, (x > 1470 and z >= 58) and M.Grass or M.Ground end
	if x > 1430 and x < 1446 and z > 36 and z < 52 then return G - 2.3, M.Ground end -- the drive's mouth
	return nil
end
function KH.terrain()
	local T = workspace.Terrain
	local reg = Region3.new(V(1428, 8, 0), V(1512, 44, 76))
	local mats, occ = T:ReadVoxels(reg, 4)
	local sx, sy, sz = mats.Size.X, mats.Size.Y, mats.Size.Z
	for i = 1, sx do
		local x = 1428 + (i - 0.5) * 4
		for k = 1, sz do
			local z = (k - 0.5) * 4
			local t, mt = KH.target(x, z)
			if t then
				for j = 1, sy do
					local yb = 8 + (j - 1) * 4
					local o = math.clamp((t - yb) / 4, 0, 1)
					mats[i][j][k] = o > 0 and mt or M.Air
					occ[i][j][k] = o
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
end
-- ground height just outside the plot (inside it is G)
local function natAt(x, z) if inPlot(x, z) then return KH.G end return ground(x, z) end

---------------------------------------------------------------------------------------------- walls round the plot
-- thick garden wall (tsuiji): stone base up to the higher ground, white plaster above, dark tile cap
function KH.bwall(parent, axis, line, a, b, t, gaps)
	local G = KH.G
	local ranges = { { a, b } }
	for _, g in ipairs(gaps or {}) do
		local nr = {}
		for _, r in ipairs(ranges) do
			if g[2] <= r[1] or g[1] >= r[2] then table.insert(nr, r)
			else
				if g[1] > r[1] then table.insert(nr, { r[1], g[1] }) end
				if g[2] < r[2] then table.insert(nr, { g[2], r[2] }) end
			end
		end
		ranges = nr
	end
	for _, r in ipairs(ranges) do
		local u = r[1]
		while u < r[2] - 0.01 do
			local u1 = math.min(u + 4, r[2])
			if r[2] - u1 < 1 then u1 = r[2] end
			local hi, lo = G, G
			for _, s in ipairs({ u, (u + u1) / 2, u1 }) do
				for _, side in ipairs({ -1, 1 }) do
					local d = t / 2 + 1.5
					local h = axis == "x" and natAt(s, line + side * d) or natAt(line + side * d, s)
					hi = math.max(hi, h); lo = math.min(lo, h)
				end
			end
			local st = hi + 0.6
			local top = st + 3.4
			local l0, l1 = line - t / 2, line + t / 2
			local function bx(name, y0, y1, grow, color, mat)
				if axis == "x" then return box(parent, name, u - (grow and 0 or 0), y0, l0 - grow, u1, y1, l1 + grow, color, mat) end
				return box(parent, name, l0 - grow, y0, u, l1 + grow, y1, u1, color, mat)
			end
			bx("BoundaryWall", lo - 2.5, st, 0, STONE2, M.Slate)
			bx("WallCoping", st, st + 0.25, 0.12, STONE, M.Slate)
			local th = -(t / 2 - 0.6) -- (above the ground the wall is a slim 1.2)
			bx("WallPlaster", st + 0.25, top, th, PLASTER, M.Plaster)
			bx("WallCap", top, top + 0.4, th + 0.5, ROOF, M.ClayRoofTiles)
			bx("WallCapRidge", top + 0.4, top + 0.7, th - 0.25, ROOF, M.Slate)
			u = u1
		end
	end
end

---------------------------------------------------------------------------------------------- doors
-- sliding leaf on one face of a wall (side +1/-1 along the wall's normal, off = distance of its centre from the
-- line), sliding `slide` studs along +u. kind: "shoji" (paper + lattice), "glass", "lattice" (front door)
function KH.slider(parent, name, axis, line, u0, u1, y, h, side, off, slide, mode, kind)
	local w = u1 - u0
	local uc = (u0 + u1) / 2
	local c = axis == "x" and V(uc, y + h / 2, line + side * off) or V(line + side * off, y + h / 2, uc)
	local cf = axis == "x" and CFrame.new(c) or CFrame.new(c) * CFrame.Angles(0, -math.pi / 2, 0) -- local X along +u
	local m = HK.model(parent, name)
	local leaf
	local NC = { nc = true }
	if kind == "glass" then
		leaf = P(m, "Leaf", V(w - 0.4, h - 0.4, 0.16), cf, HK.C.Glass, M.Glass, { t = 0.5, refl = 0.1 })
		P(m, "Stile", V(0.3, h, 0.3), cf * CFrame.new(-w / 2 + 0.15, 0, 0), CHAR, M.Metal)
		P(m, "Stile", V(0.3, h, 0.3), cf * CFrame.new(w / 2 - 0.15, 0, 0), CHAR, M.Metal)
		P(m, "Rail", V(w - 0.6, 0.3, 0.28), cf * CFrame.new(0, h / 2 - 0.15, 0), CHAR, M.Metal)
		P(m, "Rail", V(w - 0.6, 0.3, 0.28), cf * CFrame.new(0, -h / 2 + 0.15, 0), CHAR, M.Metal)
		P(m, "Pull", V(0.12, 2.2, 0.42), cf * CFrame.new((slide > 0 and -1 or 1) * (w / 2 - 0.6), 0, 0), GOLD, M.Metal, NC)
	else
		local face = kind == "lattice" and Color3.fromRGB(226, 222, 210) or PAPER
		leaf = P(m, "Leaf", V(w - 0.3, h - 0.5, 0.12), cf * CFrame.new(0, 0.1, 0), face, kind == "lattice" and M.Glass or M.SmoothPlastic, { t = kind == "lattice" and 0.25 or 0.06 })
		local fr = kind == "lattice" and CHAR or CEDAR
		P(m, "Stile", V(0.2, h, 0.26), cf * CFrame.new(-w / 2 + 0.1, 0, 0), fr, M.Wood)
		P(m, "Stile", V(0.2, h, 0.26), cf * CFrame.new(w / 2 - 0.1, 0, 0), fr, M.Wood)
		P(m, "Rail", V(w - 0.4, 0.2, 0.24), cf * CFrame.new(0, h / 2 - 0.1, 0), fr, M.Wood)
		P(m, "Rail", V(w - 0.4, 0.5, 0.24), cf * CFrame.new(0, -h / 2 + 0.25, 0), fr, M.Wood)
		if kind == "lattice" then
			local n = math.floor((w - 0.4) / 0.35)
			for k = 1, n - 1 do P(m, "Slat", V(0.1, h - 0.7, 0.2), cf * CFrame.new(-w / 2 + 0.2 + k * (w - 0.4) / n, 0.05, 0), fr, M.Wood, NC) end
		else
			for k = 1, 3 do P(m, "Kumiko", V(0.07, h - 0.7, 0.2), cf * CFrame.new(-w / 2 + k * w / 4, 0.15, 0), fr, M.Wood, NC) end
			for k = 1, 5 do P(m, "Kumiko", V(w - 0.4, 0.07, 0.18), cf * CFrame.new(0, -h / 2 + 0.5 + k * (h - 0.7) / 6, 0), fr, M.Wood, NC) end
		end
		P(m, "Pull", V(0.1, 0.8, 0.3), cf * CFrame.new((slide > 0 and -1 or 1) * (w / 2 - 0.45), 0, 0), CHAR, M.Metal, NC)
	end
	m.PrimaryPart = leaf
	m:SetAttribute("Mode", mode or "Prompt")
	if mode == "Auto" then m:SetAttribute("Range", 9) end
	local along = axis == "x" and V(1, 0, 0) or V(0, 0, 1)
	m:SetAttribute("OpenCF", leaf.CFrame + along * slide)
	CS:AddTag(m, "HC_Door")
	-- head track over the whole run (fixed)
	local tl = w + math.abs(slide)
	local tc = uc + slide / 2
	local tp = axis == "x" and V(tc, y + h + 0.12, line + side * off) or V(line + side * off, y + h + 0.12, tc)
	P(parent, name .. "Track", axis == "x" and V(tl, 0.24, 0.34) or V(0.34, 0.24, tl), CFrame.new(tp), CHAR, M.Wood)
	return m
end
-- a timber frame round a wall opening (proud of both faces)
local function frame(parent, axis, line, u0, u1, y0, y1, t, color, sill)
	local d = t -- (flush with the wall faces: round 43c)
	local function bx(ua, ub, ya, yb)
		if axis == "x" then return box(parent, "OpeningFrame", ua, ya, line - d / 2, ub, yb, line + d / 2, color, M.Wood) end
		return box(parent, "OpeningFrame", line - d / 2, ya, ua, line + d / 2, yb, ub, color, M.Wood)
	end
	bx(u0 - 0.25, u0, y0, y1 + 0.25)
	bx(u1, u1 + 0.25, y0, y1 + 0.25)
	bx(u0, u1, y1, y1 + 0.25)
	if sill then bx(u0, u1, y0 - 0.25, y0 + 0.04) end
end
-- glass in a window opening with a frame and a mullion
local function win(parent, axis, line, u0, u1, y0, y1, t)
	local c = axis == "x" and V((u0 + u1) / 2, (y0 + y1) / 2, line) or V(line, (y0 + y1) / 2, (u0 + u1) / 2)
	c = c + V(0, 0.02, 0)
	P(parent, "WinGlass", axis == "x" and V(u1 - u0, y1 - y0 - 0.04, 0.12) or V(0.12, y1 - y0 - 0.04, u1 - u0), CFrame.new(c), HK.C.Glass, M.Glass, { t = 0.5 })
	frame(parent, axis, line, u0, u1, y0, y1, t, CHAR, true)
	if u1 - u0 > 3.5 then
		local n = math.floor((u1 - u0) / 2.5)
		for k = 1, n do
			local u = u0 + k * (u1 - u0) / (n + 1)
			if axis == "x" then box(parent, "Mullion", u - 0.08, y0, line - 0.2, u + 0.08, y1, line + 0.2, CHAR, M.Wood, { nc = true })
			else box(parent, "Mullion", line - 0.2, y0, u - 0.08, line + 0.2, y1, u + 0.08, CHAR, M.Wood, { nc = true }) end
		end
	end
end
KH.frame, KH.win = frame, win

---------------------------------------------------------------------------------------------- gable roof
-- slabs rising from the wall lines wz0 / wz1 (underside y0 there) to a ridge along x; eaves ez0 / ez1 past the
-- walls, ex past x0 / x1; gable wedges on the x0 / x1 wall lines (wedge thickness gt, base yb)
function KH.roof(parent, name, x0, x1, wz0, wz1, y0, s, ez0, ez1, ex, th, gt, yb, gableColor)
	local zr = (wz0 + wz1) / 2
	local th0 = math.atan(s)
	local xc, xl = (x0 + x1) / 2, (x1 - x0) + 2 * ex
	local function slab(za, zb, sgn) -- underside from (za) to (zb); sgn +1 rises to +z
		local ya = y0 + s * (sgn > 0 and (za - wz0) or (wz1 - za))
		local yb2 = y0 + s * (sgn > 0 and (zb - wz0) or (wz1 - zb))
		local zm, ym = (za + zb) / 2, (ya + yb2) / 2
		local ang = -sgn * th0
		local cf = CFrame.new(xc, ym, zm) * CFrame.Angles(ang, 0, 0) * CFrame.new(0, th / 2, 0)
		return P(parent, name .. "Slab", V(xl, th, math.abs(zb - za) / math.cos(th0)), cf, ROOF, M.ClayRoofTiles)
	end
	slab(wz0 - ez0, zr, 1)
	slab(zr, wz1 + ez1, -1)
	local yr = y0 + s * (zr - wz0)
	P(parent, name .. "Ridge", V(xl + 0.4, 0.7, 1.3), CFrame.new(xc, yr + th / math.cos(th0) + 0.2, zr), ROOF, M.Slate)
	for _, x in ipairs({ xc - xl / 2 - 0.1, xc + xl / 2 + 0.1 }) do
		P(parent, name .. "RidgeEnd", V(0.6, 1.3, 1.5), CFrame.new(x, yr + th / math.cos(th0) + 0.5, zr), ROOF, M.Slate)
	end
	-- fascia boards under the eave edges
	for _, e in ipairs({ { wz0 - ez0, 1 }, { wz1 + ez1, -1 } }) do
		local yE = y0 - s * (e[2] > 0 and ez0 or ez1)
		box(parent, name .. "Fascia", xc - xl / 2, yE - 0.45, e[1] - 0.12 * e[2], xc + xl / 2, yE + 0.05, e[1] + 0.12 * e[2], CHAR, M.Wood)
	end
	-- gables
	local h = yr - yb
	for _, x in ipairs({ x0, x1 }) do
		local w1 = Instance.new("WedgePart")
		w1.Name = name .. "Gable"; w1.Anchored = true; w1.Size = V(gt, h, zr - wz0); w1.CFrame = CFrame.new(x, yb + h / 2, (wz0 + zr) / 2)
		w1.Color = gableColor; w1.Material = M.WoodPlanks; w1.TopSurface = Enum.SurfaceType.Smooth; w1.BottomSurface = Enum.SurfaceType.Smooth; w1.Parent = parent
		local w2 = w1:Clone(); w2.Size = V(gt, h, wz1 - zr); w2.CFrame = CFrame.new(x, yb + h / 2, (zr + wz1) / 2) * CFrame.Angles(0, math.pi, 0); w2.Parent = parent
	end
	return yr
end

---------------------------------------------------------------------------------------------- garden pieces
function KH.maple(parent, p, h, rng)
	local m = HK.model(parent, "Maple")
	local top = p + V(rng:NextNumber(-0.8, 0.8), h * 0.55, rng:NextNumber(-0.8, 0.8))
	rod(m, "MapleTrunk", p + V(0, 0.3, 0), top, 0.5, Color3.fromRGB(84, 64, 54), M.Wood)
	for k = 1, 9 do
		local d = rng:NextNumber(2.0, 3.2)
		local q = top + V(rng:NextNumber(-2.4, 2.4), rng:NextNumber(0, h * 0.4) + k * 0.113, rng:NextNumber(-2.4, 2.4))
		local c = Color3.fromRGB(196, 58, 38):Lerp(Color3.fromRGB(226, 120, 40), rng:NextNumber(0, 0.6))
		HL.ball(m, "MapleLeaves", d, CFrame.new(q), c, M.Grass, { nc = true })
	end
	return m
end
function KH.pine(parent, p, h, rng)
	local m = HK.model(parent, "Pine")
	local mid = p + V(rng:NextNumber(-1.2, 1.2), h * 0.45, rng:NextNumber(-1.2, 1.2))
	local top = mid + V(rng:NextNumber(-1, 1), h * 0.45, rng:NextNumber(-1, 1))
	rod(m, "PineTrunk", p + V(0, 0.35, 0), mid, 0.6, Color3.fromRGB(92, 72, 58), M.Wood)
	rod(m, "PineTrunk", mid, top, 0.45, Color3.fromRGB(92, 72, 58), M.Wood)
	for _, q in ipairs({ top + V(0, 0.4, 0), mid + V(1.8, 0.6, 0.4), mid + V(-1.6, 1.4, -0.6), mid:Lerp(top, 0.5) + V(0.4, 0.4, 1.8) }) do
		local d = rng:NextNumber(3.2, 4.4)
		local b = P(m, "PinePad", V(d, 1.2, d), CFrame.new(q), HL.shade(LEAF, rng:NextNumber(0.1, 0.25)), M.Grass, { nc = true })
		mesh(b)
	end
	return m
end
function KH.bamboo(parent, x0, x1, z0, z1, n, rng)
	local m = HK.model(parent, "Bamboo")
	for k = 1, n do
		local x, z = rng:NextNumber(x0, x1), rng:NextNumber(z0, z1)
		local h = rng:NextNumber(11, 15)
		local b = KH.G - 0.3
		local lean = V(rng:NextNumber(-0.6, 0.6), 0, rng:NextNumber(-0.6, 0.6))
		rod(m, "BambooCane", V(x, b, z), V(x, b + h, z) + lean, 0.38, Color3.fromRGB(116, 150, 70), M.SmoothPlastic, { nc = k % 2 == 0 })
		for j = 1, 3 do
			local q = V(x, b + h * (0.7 + j * 0.1) + k * 0.0173 + j * 0.131, z) + lean * (0.7 + j * 0.1) + V(rng:NextNumber(-0.8, 0.8), 0, rng:NextNumber(-0.8, 0.8))
			local d = rng:NextNumber(1.6, 2.4)
			HL.ball(m, "BambooLeaves", d, CFrame.new(q), Color3.fromRGB(124, 168, 70):Lerp(LEAF, rng:NextNumber(0, 0.5)), M.Grass, { nc = true })
		end
	end
	return m
end
-- stone lantern (toro)
function KH.toro(parent, p, s)
	s = s or 1
	local m = HK.model(parent, "StoneLantern")
	HL.vcyl(m, "ToroBase", 0.5 * s, 1.6 * s, CFrame.new(p), STONE, M.Slate)
	HL.vcyl(m, "ToroPost", 2.0 * s, 0.7 * s, CFrame.new(p + V(0, 0.5 * s, 0)), STONE, M.Slate)
	P(m, "ToroSeat", V(1.6 * s, 0.4 * s, 1.6 * s), CFrame.new(p + V(0, 2.7 * s, 0)), STONE, M.Slate)
	P(m, "ToroLightBox", V(1.1 * s, 1.1 * s, 1.1 * s), CFrame.new(p + V(0, 3.45 * s, 0)), STONE, M.Slate)
	P(m, "ToroGlow", V(0.7 * s, 0.6 * s, 1.16 * s), CFrame.new(p + V(0, 3.45 * s, 0)), Color3.fromRGB(255, 214, 150), M.Neon, { nc = true })
	P(m, "ToroGlow", V(1.16 * s, 0.6 * s, 0.7 * s), CFrame.new(p + V(0, 3.45 * s, 0)), Color3.fromRGB(255, 214, 150), M.Neon, { nc = true })
	P(m, "ToroRoof", V(2.2 * s, 0.35 * s, 2.2 * s), CFrame.new(p + V(0, 4.17 * s, 0)), STONE2, M.Slate)
	P(m, "ToroRoofTop", V(1.3 * s, 0.35 * s, 1.3 * s), CFrame.new(p + V(0, 4.52 * s, 0)), STONE2, M.Slate)
	HL.ball(m, "ToroJewel", 0.5 * s, CFrame.new(p + V(0, 4.9 * s, 0)), STONE2, M.Slate)
	return m
end
function KH.shrub(parent, p, d, color, rng)
	local m = HK.model(parent, "Shrub")
	for k = 1, 3 do
		local q = p + V(rng:NextNumber(-d / 4, d / 4), d * 0.25 + rng:NextNumber(0, 0.3) + k * 0.097, rng:NextNumber(-d / 4, d / 4))
		HL.ball(m, "ShrubLeaves", d * rng:NextNumber(0.55, 0.8), CFrame.new(q), HL.tint(color, rng:NextNumber(-0.05, 0.1)), M.Grass, { nc = true })
	end
	return m
end
function KH.rock(parent, p, s, rng, name)
	local r = P(parent, name or "GardenRock", s, CFrame.new(p) * CFrame.Angles(rng:NextNumber(-0.25, 0.25), rng:NextNumber(0, 6.28), rng:NextNumber(-0.25, 0.25)), HL.shade(STONE, rng:NextNumber(0, 0.2)), M.Slate)
	mesh(r, Enum.MeshType.Sphere, V(1.15, 1.25, 1.15)) -- (a rounded boulder; slightly larger than its box so it sits into the ground)
	return r
end

---------------------------------------------------------------------------------------------- site
function KH.site(house)
	local G, F = KH.G, KH.F
	local f = HK.model(house, "Site")
	local rng = Random.new(303)
	------------------------------------------------ walls round the plot + the gate
	local bw = HK.model(f, "Walls")
	KH.bwall(bw, "x", 4, 1444, 1510.4, 4.8)
	KH.bwall(bw, "x", 72, 1444, 1510.4, 4.8)
	KH.bwall(bw, "z", 1445.2, 6.4, 69.6, 2.4, { { 36, 52 } })
	KH.bwall(bw, "z", 1508, 6.4, 69.6, 4.8)
	-- the drive's mouth: flank walls hold the ground back, paved apron to the road
	for _, zz in ipairs({ { 35.6, 38 }, { 50, 52.4 } }) do
		for x = 1431, 1443, 4 do
			local top = G + 0.6
			for _, s in ipairs({ x, x + 2, x + 4 }) do top = math.max(top, ground(s, zz[1] < 40 and 33.8 or 54.6) + 0.4) end
			box(f, "MouthWall", x, G - 2.5, zz[1], math.min(x + 4, 1444), top, zz[2], STONE2, M.Slate)
			box(f, "MouthWallCap", x, top, zz[1] - 0.15, math.min(x + 4, 1444), top + 0.3, zz[2] + 0.15, STONE, M.Slate)
		end
	end
	box(f, "MouthPaving", 1431, G - 0.25, 38, 1444, G, 50, STONE, M.Slate)
	box(f, "GatePaving", 1444, G - 0.25, 38, 1446.4, G, 50, STONE2, M.Slate)
	local gt = HK.model(f, "Gate")
	PB.doorA(gt, "KoiGate", "z", 1445.2, 38, 50, G, 7.6, 1, { double = true, color = CHAR, frame = CHAR, mode = "Auto", t = 2.4 })
	for _, d in ipairs(gt:GetChildren()) do if d:IsA("Model") and d.Name:find("KoiGate") then d:SetAttribute("Range", 16) end end
	for _, zz in ipairs({ { 36, 37.8 }, { 50.2, 52 } }) do box(gt, "GatePost", 1444.2, G, zz[1], 1446.2, G + 9.6, zz[2], CHAR, M.Wood) end
	box(gt, "GateBeam", 1444.5, G + 9.6, 35.4, 1445.9, G + 10.3, 52.6, CHAR, M.Wood)
	do
		local s = 0.5
		local th = math.atan(s)
		for _, sgn in ipairs({ -1, 1 }) do
			local cf = CFrame.new(1445.2 + sgn * 1.45, G + 11.2 - s * 1.45, 44) * CFrame.Angles(0, 0, -sgn * th) * CFrame.new(0, 0.2, 0)
			P(gt, "GateRoof", V(2.9 / math.cos(th) + 0.1, 0.4, 19), cf, ROOF, M.ClayRoofTiles)
		end
		box(gt, "GateRidge", 1444.6, G + 11.25, 34.4, 1445.8, G + 11.85, 53.6, ROOF, M.Slate)
	end
	------------------------------------------------ car court + carport
	box(f, "CourtPaving", 1446.4, G - 0.25, 28, 1471, G, 69.6, PEBBLE, M.Pebble)
	box(f, "GardenCurb", 1471, G - 0.25, 57, 1472, G + 0.3, 69.6, STONE, M.Slate)
	-- stepping stones from the gate to the door
	for k = 0, 9 do
		local x = 1448.4 + k * 2.2
		local z = 44 - k * 0.18 + (k % 2 == 0 and 0.35 or -0.35)
		local w = rng:NextNumber(1.3, 1.7)
		P(f, "SteppingStone", V(w, 0.14, w * rng:NextNumber(0.8, 1.0)), CFrame.new(x, G + 0.07, z) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0), HL.shade(STONE, rng:NextNumber(0, 0.15)), M.Slate)
	end
	box(f, "DoorStep", 1469.4, G, 40.4, 1471, KH.PL - 0.4, 43.6, STONE, M.Slate)
	local cp = HK.model(f, "Carport")
	for _, p in ipairs({ { 1449.6, 59.4 }, { 1468.4, 59.4 }, { 1449.6, 68.9 }, { 1468.4, 68.9 } }) do box(cp, "CarportPost", p[1] - 0.3, G, p[2] - 0.3, p[1] + 0.3, G + 8, p[2] + 0.3, CHAR, M.Wood) end
	box(cp, "CarportRoof", 1448.6, G + 8, 58.4, 1469.4, G + 8.6, 69.4, CHAR, M.Wood)
	box(cp, "CarportRoofEdge", 1448.4, G + 8.6, 58.2, 1469.6, G + 8.8, 69.5, ROOF, M.Slate)
	HK.ceilingLight(cp, "KH_Carport", 1459, G + 8, 64, 18)
	sw(cp, "KH_Carport", 1449.96, G + 4.5, 59.4, "+x", "Carport lights")
	HK.displayCar(cp, CFrame.new(1459, G, 64.2) * CFrame.Angles(0, math.rad(90), 0), "Sora")
	HK.displayCar(f, CFrame.new(1461, G, 54) * CFrame.Angles(0, math.rad(90), 0), "Vireo")
	-- water basin with a bamboo spout by the door, a lantern
	do
		local m = HK.model(f, "Tsukubai")
		HL.vcyl(m, "BasinStone", 1.1, 1.8, CFrame.new(1466.6, G, 47.2), STONE, M.Slate)
		HL.vcyl(m, "BasinWater", 0.05, 1.2, CFrame.new(1466.6, G + 1.0, 47.2), Color3.fromRGB(70, 120, 140), M.Glass, { nc = true, t = 0.3 })
		box(m, "SpoutPost", 1468.1, G, 47.0, 1468.5, G + 2.2, 47.4, Color3.fromRGB(120, 150, 70), M.SmoothPlastic)
		rod(m, "BambooSpout", V(1468.3, G + 1.9, 47.2), V(1467.1, G + 1.6, 47.2), 0.22, Color3.fromRGB(130, 160, 80), M.SmoothPlastic, { nc = true })
		for _, d in ipairs({ { 1465.2, 46.2, 0.9 }, { 1465.6, 48.6, 0.7 }, { 1467.8, 48.9, 0.8 } }) do KH.rock(m, V(d[1], G + d[3] / 2, d[2]), V(d[3] * 1.3, d[3], d[3]), rng, "BasinRock") end
	end
	KH.toro(f, V(1468.6, G, 37.0), 0.8)
	KH.toro(f, V(1448.6, G, 30.4), 0.9)
	KH.pine(f, V(1449.6, G, 34.6), 7.5, rng)
	KH.shrub(f, V(1469.4, G, 31.4), 2.4, Color3.fromRGB(214, 96, 132), rng)
	KH.shrub(f, V(1469.6, G, 50.6), 2.2, MOSS, rng)
	------------------------------------------------ zen garden (raked gravel, three rock islands)
	local zg = HK.model(f, "ZenGarden")
	box(zg, "ZenPaving", 1446.4, G - 0.25, 6.4, 1469.8, G, 28, SAND, M.Sand)
	local islands = { { 1453.5, 13.5, 2.4 }, { 1463.5, 21.0, 2.0 }, { 1451.5, 23.6, 1.4 } }
	local LINE = HL.tint(SAND, 0.2)
	for z = 7.4, 27.2, 0.9 do
		local segs = { { 1447.2, 1469.2 } }
		for _, isl in ipairs(islands) do
			local R = isl[3] + 1.5
			local dz = math.abs(z - isl[2])
			if dz < R then
				local hw = math.sqrt(R * R - dz * dz)
				local nsg = {}
				for _, s in ipairs(segs) do
					if isl[1] + hw <= s[1] or isl[1] - hw >= s[2] then table.insert(nsg, s)
					else
						if isl[1] - hw > s[1] then table.insert(nsg, { s[1], isl[1] - hw }) end
						if isl[1] + hw < s[2] then table.insert(nsg, { isl[1] + hw, s[2] }) end
					end
				end
				segs = nsg
			end
		end
		for _, s in ipairs(segs) do if s[2] - s[1] > 0.5 then box(zg, "RakeLine", s[1], G, z - 0.13, s[2], G + 0.1, z + 0.13, LINE, M.Sand, { nc = true }) end end
	end
	for _, isl in ipairs(islands) do
		for _, rr in ipairs({ isl[3] + 0.5, isl[3] + 1.1 }) do
			local n = math.max(14, math.floor(rr * 6))
			for k = 0, n - 1 do
				local a = (k + 0.5) * 2 * math.pi / n
				P(zg, "RakeRing", V(2 * math.pi * rr / n, 0.1, 0.26), CFrame.new(isl[1] + math.cos(a) * rr, G + 0.05, isl[2] + math.sin(a) * rr) * CFrame.Angles(0, -a - math.pi / 2, 0), LINE, M.Sand, { nc = true })
			end
		end
		local mo = P(zg, "Moss", V(isl[3] * 2, 0.5, isl[3] * 2), CFrame.new(isl[1], G + 0.1, isl[2]), MOSS, M.Grass, { nc = true })
		mesh(mo)
		local big = isl[3] * 0.9
		KH.rock(zg, V(isl[1] - 0.2, G + big * 0.6, isl[2]), V(big * 1.3, big * 1.2, big), rng, "ZenRock").CFrame = CFrame.new(isl[1] - 0.2, G + big * 0.6, isl[2]) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
		local sm = big * 0.55
		KH.rock(zg, V(isl[1] + big * 0.9, G + sm * 0.5, isl[2] + 0.4), V(sm * 1.4, sm, sm), rng, "ZenRock").CFrame = CFrame.new(isl[1] + big * 0.95, G + sm * 0.5, isl[2] + 0.5) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	end
	KH.maple(f, V(1449.8, G, 9.6), 8, rng)
	KH.pine(f, V(1466.4, G, 9.4), 8, rng)
	KH.toro(f, V(1468.4, G, 26.2), 0.85)
	-- the path along the zen garden to the bridge
	box(f, "PathPaving", 1469.8, G - 0.25, 6.4, 1472, G, 28, Color3.fromRGB(96, 96, 92), M.Pebble)
	for z = 27, 18.6, -2.1 do P(f, "SteppingStone", V(1.5, 0.14, 1.3), CFrame.new(1470.9, G + 0.07, z) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0), HL.shade(STONE, rng:NextNumber(0, 0.15)), M.Slate) end
	------------------------------------------------ the koi pond
	local pd = HK.model(f, "Pond")
	local q = KH.POND
	local b0 = q.bottom - 0.4
	box(pd, "PondFloor", q.x0, b0, q.z0, q.x1, q.bottom, q.z1, Color3.fromRGB(66, 70, 62), M.Pebble)
	box(pd, "PondWall", q.x0 - 1, b0, 6.4, q.x0, G - 0.25, q.z1 + 1, STONE2, M.Slate)
	box(pd, "PondWall", q.x0, b0, q.z1, 1505.6, G - 0.25, q.z1 + 1, STONE2, M.Slate)
	box(pd, "PondWall", q.x1, b0, 6.4, 1505.6, G - 0.25, q.z1, STONE2, M.Slate)
	box(pd, "PondWall", q.x0, b0, 6.4, q.x1, G - 0.25, q.z0, STONE2, M.Slate)
	box(pd, "RingPaving", 1472, G - 0.25, 6.4, 1476, G, 29, STONE, M.Slate)
	box(pd, "RingPaving", 1476, G - 0.25, 24, 1505.6, G, 29, STONE, M.Slate)
	box(pd, "EdgePaving", 1504, G - 0.25, 6.4, 1505.6, G, 24, STONE, M.Slate)
	box(pd, "EdgePaving", 1476, G - 0.25, 6.4, 1504, G, 8, STONE, M.Slate)
	-- rocks along the edge and standing in the water
	for _, d in ipairs({ { 1474.4, 9.8, 1.5 }, { 1474.2, 21.6, 1.8 }, { 1478.6, 25.0, 1.0 }, { 1504.4, 25.1, 1.0 } }) do
		KH.rock(pd, V(d[1], G + d[3] * 0.45, d[2]), V(d[3] * 1.4, d[3] * 0.9, d[3]), rng, "PondRock").CFrame = CFrame.new(d[1], G + d[3] * 0.45, d[2]) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	end
	for _, d in ipairs({ { 1478.2, 22.0, 1.8 }, { 1477.6, 10.0, 1.5 }, { 1489.5, 9.6, 1.4 } }) do
		local h = G + 0.5 - q.bottom
		local pr = P(pd, "PondRock", V(d[3] * 1.3, h, d[3]), CFrame.new(d[1], q.bottom + h / 2, d[2]) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), HL.shade(STONE, 0.15), M.Slate)
		mesh(pr, Enum.MeshType.Sphere, V(1.1, 1.08, 1.1))
	end
	-- koi + lily pads
	local KOI = { Color3.fromRGB(236, 112, 38), Color3.fromRGB(244, 242, 234), Color3.fromRGB(222, 70, 40), Color3.fromRGB(250, 206, 76) }
	local placed = 0
	while placed < 11 do
		local x, z = rng:NextNumber(1478.5, 1502.5), rng:NextNumber(9.5, 22.5)
		if (x > 1491 and x < 1503 and z > 10 and z < 22) or (z > 13.5 and z < 18.5 and x < 1492) then continue end
		placed += 1
		local col = KOI[rng:NextInteger(1, #KOI)]
		local cf = CFrame.new(x, rng:NextNumber(21.2, 22.1), z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
		mesh(P(pd, "Koi", V(0.55, 0.34, 1.6), cf, col, M.SmoothPlastic, { nc = true, noShadow = true }))
		P(pd, "KoiTail", V(0.04, 0.42, 0.55), cf * CFrame.new(0, 0, 0.95), col, M.SmoothPlastic, { nc = true, noShadow = true })
		if rng:NextNumber() < 0.5 then mesh(P(pd, "KoiSpot", V(0.4, 0.2, 0.5), cf * CFrame.new(0, 0.1, -0.2), col == KOI[2] and KOI[3] or KOI[2], M.SmoothPlastic, { nc = true, noShadow = true })) end
	end
	for _, d in ipairs({ { 1480, 12.5, 1.6 }, { 1482, 11.4, 1.2 }, { 1486.5, 21.6, 1.5 }, { 1488.5, 22.4, 1.1 }, { 1503, 22.6, 1.3 }, { 1479.5, 19.6, 1.3 } }) do
		P(pd, "LilyPad", V(0.05, d[3], d[3]), CFrame.new(d[1], q.water + 0.05, d[2]) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(70, 128, 58), M.SmoothPlastic, { nc = true, noShadow = true, shape = Enum.PartType.Cylinder })
		if d[3] > 1.4 then HL.ball(pd, "Lotus", 0.45, CFrame.new(d[1] + 0.2, q.water + 0.25, d[2]), Color3.fromRGB(240, 160, 190), M.SmoothPlastic, { nc = true }) end
	end
	------------------------------------------------ red bridge to the tea house
	local br = HK.model(f, "RedBridge")
	local xa, xb = 1473, 1492
	local ya, yb, hump = G + 0.4, F, 1.8
	local N = 19
	local pts = {}
	for i = 0, N do local t = i / N; table.insert(pts, V(xa + (xb - xa) * t, ya + (yb - ya) * t + hump * math.sin(math.pi * t), 16)) end
	for i = 1, N do
		local a, b = pts[i], pts[i + 1]
		local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0) * CFrame.new(0, -0.18, 0)
		P(br, "BridgeDeck", V((b - a).Magnitude, 0.36, 3), cf, Color3.fromRGB(122, 80, 54), M.WoodPlanks)
	end
	local tops = { [1] = {}, [2] = {} }
	for i = 1, N - 2, 2 do -- (none at the tea house end: the doorway)
		local p = pts[i]
		for s, z in ipairs({ 14.68, 17.32 }) do
			local base = p.Y + 0.06
			P(br, "BridgePost", V(0.3, 2.6, 0.3), CFrame.new(p.X, base + 1.3, z), RED, M.Wood)
			HL.ball(br, "Giboshi", 0.4, CFrame.new(p.X, base + 2.78, z), GOLD, M.Metal, { nc = true })
			table.insert(tops[s], V(p.X, base + 2.45, z))
		end
	end
	for s = 1, 2 do
		for i = 1, #tops[s] - 1 do
			rod(br, "BridgeRail", tops[s][i], tops[s][i + 1], 0.2, RED, M.Wood, { nc = true })
			rod(br, "BridgeRail", tops[s][i] - V(0, 1.2, 0), tops[s][i + 1] - V(0, 1.2, 0), 0.14, RED, M.Wood, { nc = true })
		end
	end
	for _, t in ipairs({ 0.33, 0.66 }) do
		local i = math.floor(t * N + 0.5) + 1
		local p = pts[i]
		for _, z in ipairs({ 14.9, 17.1 }) do HL.vcyl(br, "BridgePier", p.Y - 0.42 - q.bottom, 0.4, CFrame.new(p.X, q.bottom, z), RED, M.Wood) end
		box(br, "BridgeCrossbeam", p.X - 0.25, p.Y - 0.8, 14.5, p.X + 0.25, p.Y - 0.42, 17.5, RED, M.Wood)
	end
	------------------------------------------------ tea house over the water
	local th = HK.model(f, "TeaHouse")
	local T = KH.TEA
	box(th, "TeaPlatform", T.x0 - 1, F - 0.4, T.z0 - 1, T.x1 + 1, F, T.z1 + 1, CEDAR, M.WoodPlanks)
	for _, p in ipairs({ { 1492.4, 11.4 }, { 1497, 11.4 }, { 1501.6, 11.4 }, { 1492.4, 20.6 }, { 1497, 20.6 }, { 1501.6, 20.6 } }) do
		HL.vcyl(th, "TeaPost", F - 0.4 - q.bottom, 0.55, CFrame.new(p[1], q.bottom, p[2]), CHAR, M.Wood)
	end
	local TW = F + 7
	for _, p in ipairs({ { T.x0, T.z0 }, { T.x1, T.z0 }, { T.x0, T.z1 }, { T.x1, T.z1 } }) do box(th, "TeaCornerPost", p[1] - 0.25, F, p[2] - 0.25, p[1] + 0.25, TW, p[2] + 0.25, CHAR, M.Wood) end
	local function teaWall(axis, line, a, b, out)
		if axis == "x" then
			box(th, "TeaSill", a, F, line - 0.15, b, F + 0.4, line + 0.15, CEDAR, M.Wood)
			box(th, "TeaWall", a, F + 0.4, line - 0.1, b, F + 6.6, line + 0.1, PAPER, M.SmoothPlastic)
			box(th, "TeaHead", a, F + 6.6, line - 0.15, b, TW, line + 0.15, CHAR, M.Wood)
			for u = a + 0.9, b - 0.5, 0.95 do box(th, "TeaKumiko", u - 0.04, F + 0.4, line + out * 0.1, u + 0.04, F + 6.6, line + out * 0.16, CEDAR, M.Wood, { nc = true }) end
			for y = F + 1.9, F + 6.2, 1.5 do box(th, "TeaKumiko", a, y - 0.04, line + out * 0.16, b, y + 0.04, line + out * 0.2, CEDAR, M.Wood, { nc = true }) end
		else
			box(th, "TeaSill", line - 0.15, F, a, line + 0.15, F + 0.4, b, CEDAR, M.Wood)
			box(th, "TeaWall", line - 0.1, F + 0.4, a, line + 0.1, F + 6.6, b, PAPER, M.SmoothPlastic)
			box(th, "TeaHead", line - 0.15, F + 6.6, a, line + 0.15, TW, b, CHAR, M.Wood)
			for u = a + 0.9, b - 0.5, 0.95 do box(th, "TeaKumiko", line + out * 0.1, F + 0.4, u - 0.04, line + out * 0.16, F + 6.6, u + 0.04, CEDAR, M.Wood, { nc = true }) end
			for y = F + 1.9, F + 6.2, 1.5 do box(th, "TeaKumiko", line + out * 0.16, y - 0.04, a, line + out * 0.2, y + 0.04, b, CEDAR, M.Wood, { nc = true }) end
		end
	end
	teaWall("x", T.z0, T.x0 + 0.25, T.x1 - 0.25, -1)
	teaWall("x", T.z1, T.x0 + 0.25, T.x1 - 0.25, 1)
	teaWall("z", T.x1, T.z0 + 0.25, T.z1 - 0.25, 1)
	teaWall("z", T.x0, T.z0 + 0.25, 14.4, -1)
	teaWall("z", T.x0, 17.6, T.z1 - 0.25, -1)
	box(th, "TeaHead", T.x0 - 0.15, F + 6.6, 14.4, T.x0 + 0.15, TW, 17.6, CHAR, M.Wood)
	box(th, "TeaSill", T.x0 - 0.15, F, 14.4, T.x0 + 0.15, F + 0.12, 17.6, CEDAR, M.Wood)
	KH.slider(th, "TeaDoorL", "z", T.x0, 14.4, 16, F + 0.12, 6.48, -1, 0.42, -1.6, "Prompt", "shoji")
	KH.slider(th, "TeaDoorR", "z", T.x0, 16, 17.6, F + 0.12, 6.48, -1, 0.42, 1.6, "Prompt", "shoji")
	box(th, "TeaCeiling", T.x0 + 0.1, F + 6.54, T.z0 + 0.1, T.x1 - 0.1, F + 6.6, T.z1 - 0.1, CEDAR, M.Wood)
	KH.roof(th, "TeaRoof", T.x0, T.x1, T.z0, T.z1, F + 7.06, 0.5, 2, 2, 1.6, 0.5, 0.3, TW, CHAR)
	-- low rail round the platform (open where the bridge lands)
	for _, r in ipairs({ { "x", 11.15, 1492.1, 1501.9 }, { "x", 20.85, 1492.1, 1501.9 }, { "z", 1501.85, 11.15, 20.85 }, { "z", 1492.15, 11.15, 13.6 }, { "z", 1492.15, 18.4, 20.85 } }) do
		local a, b = r[3], r[4]
		for u = a, b + 0.01, (b - a) / math.max(1, math.floor((b - a) / 2.5)) do
			local p = r[1] == "x" and V(u, F, r[2]) or V(r[2], F, u)
			box(th, "TeaRailPost", p.X - 0.12, F, p.Z - 0.12, p.X + 0.12, F + 2.0, p.Z + 0.12, CHAR, M.Wood)
		end
		if r[1] == "x" then box(th, "TeaRail", a - 0.12, F + 2.0, r[2] - 0.14, b + 0.12, F + 2.24, r[2] + 0.14, CHAR, M.Wood)
		else box(th, "TeaRail", r[2] - 0.14, F + 2.0, a - 0.12, r[2] + 0.14, F + 2.24, b + 0.12, CHAR, M.Wood) end
	end
	------------------------------------------------ north garden: bamboo, maples, a lantern, stepping stones; shrubs
	KH.bamboo(f, 1487, 1504.5, 64.2, 68.8, 24, rng)
	KH.maple(f, V(1478, G, 64.5), 8.5, rng)
	KH.maple(f, V(1503.4, G, 59.8), 7, rng)
	KH.toro(f, V(1484.4, G, 61.0), 0.9)
	for k = 0, 6 do P(f, "SteppingStone", V(1.5, 0.3, 1.3), CFrame.new(1474 + k * 2.3, G - 0.05, 60.2 + (k % 2) * 0.6) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0), HL.shade(STONE, rng:NextNumber(0, 0.15)), M.Slate) end
	box(f, "EastPaving", 1503, G - 0.25, 29, 1505.6, G, 57, PEBBLE, M.Pebble)
	for _, d in ipairs({ { 1474, 58.4, MOSS }, { 1490, 58.3, Color3.fromRGB(214, 96, 132) }, { 1497, 58.5, MOSS }, { 1504.2, 33, Color3.fromRGB(214, 96, 132) }, { 1504.3, 44, MOSS } }) do
		KH.shrub(f, V(d[1], G, d[2]), 2.2, d[3], rng)
	end
	return f
end

---------------------------------------------------------------------------------------------- the house
-- outer wall: plaster inside, charred timber cladding outside (same openings)
local function outerWall(f, name, axis, line, a, b, out, ops)
	local PL, Y0 = KH.PL, KH.Y0
	local h = Y0 - 0.2 - PL
	PB.wallA(f, name, axis, line - out * 0.075, a, b, PL, h, PLASTER, M.Plaster, ops, 0.85)
	PB.wallA(f, name .. "Cladding", axis, line + out * 0.425, a, b, PL, h, CHAR, M.WoodPlanks, ops, 0.15)
end
function KH.shell(house)
	local G, PL, F, Y0, CE = KH.G, KH.PL, KH.F, KH.Y0, KH.CE
	local H = KH.HOUSE
	local f = HK.model(house, "House")
	------------------------------------------------ plinth, engawa
	box(f, "Plinth", H.x0 - 1, G - 0.5, H.z0 - 1, H.x1 + 1, PL, H.z1 + 1, STONE2, M.Slate)
	box(f, "EngawaDeck", H.x0 - 1, PL - 0.35, 26, H.x1 + 1, PL, H.z0 - 1, CEDAR, M.WoodPlanks)
	for x = H.x0 - 0.6, H.x1 + 0.7, 4 do box(f, "DeckPost", x - 0.2, G, 26.1, x + 0.2, PL - 0.35, 26.5, CHAR, M.Wood) end
	box(f, "DeckStep", H.x0 - 3, G, 26.4, H.x0 - 1, PL - 0.6, 28.6, STONE, M.Slate)
	local s = 0.35
	local function under(z) return Y0 + s * (z - H.z0) end
	for _, x in ipairs({ 1474, 1482.6, 1500.5 }) do box(f, "EavePost", x - 0.25, PL, 26.15, x + 0.25, under(26.4) - 0.16, 26.65, CHAR, M.Wood) end
	plank(f, "Soffit", V((H.x0 + H.x1) / 2, under(25) - 0.1, 25), V((H.x0 + H.x1) / 2, under(29.5) - 0.1, 29.5), H.x1 - H.x0 + 5, 0.12, CEDAR, M.Wood)
	------------------------------------------------ floors
	local genkan = { 1472.5, 1476, 40.3, 43.7 }
	local bath = { 1472.5, 1481.7, 44.3, 55.5 }
	for _, b in ipairs(PB.rectMinus(H.x0 + 0.5, H.x1 - 0.5, H.z0 + 0.5, H.z1 - 0.5, { genkan, bath })) do
		box(f, "Floor", b[1], F - 0.6, b[3], b[2], F, b[4], OAK, M.WoodPlanks)
	end
	box(f, "BathFloor", bath[1], F - 0.6, bath[3], bath[2], F, bath[4], Color3.fromRGB(96, 98, 100), M.Slate)
	box(f, "GenkanFloor", genkan[1], PL, genkan[3], genkan[2], PL + 0.12, genkan[4], STONE, M.Slate)
	box(f, "GenkanRiser", 1475.9, PL + 0.12, 40.3, 1476, F, 43.7, CHAR, M.Wood, { nc = true })
	------------------------------------------------ outer walls
	local function op(u0, u1, y0, y1) return { u0, u1, y0 - PL, y1 - PL } end
	outerWall(f, "SouthWall", "x", H.z0, H.x0 - 0.5, H.x1 + 0.5, -1, { op(1474.5, 1478.5, F + 3.6, F + 7.0), op(1485.4, 1496.6, F, F + 8.5) })
	outerWall(f, "NorthWall", "x", H.z1, H.x0 - 0.5, H.x1 + 0.5, 1, { op(1474, 1478, F + 5.2, F + 7.6), op(1484, 1490, F + 2.4, F + 7.4), op(1494, 1500, F + 5.2, F + 7.4) })
	outerWall(f, "WestWall", "z", H.x0, H.z0 + 0.5, H.z1 - 0.5, -1, { op(40.5, 43.5, PL + 0.12, F + 8) })
	outerWall(f, "EastWall", "z", H.x1, H.z0 + 0.5, H.z1 - 0.5, 1, { op(33, 41, F + 1.5, F + 8), op(47, 51, F + 3, F + 7.5) })
	win(f, "x", H.z0, 1474.5, 1478.5, F + 3.6, F + 7.0, 1)
	win(f, "x", H.z1, 1474, 1478, F + 5.2, F + 7.6, 1)
	win(f, "x", H.z1, 1484, 1490, F + 2.4, F + 7.4, 1)
	win(f, "x", H.z1, 1494, 1500, F + 5.2, F + 7.4, 1)
	win(f, "z", H.x1, 33, 41, F + 1.5, F + 8, 1)
	win(f, "z", H.x1, 47, 51, F + 3, F + 7.5, 1)
	frame(f, "x", H.z0, 1485.4, 1496.6, F, F + 8.5, 1, CHAR)
	frame(f, "z", H.x0, 40.5, 43.5, PL + 0.12, F + 8, 1, CHAR)
	KH.slider(f, "GardenDoorL", "x", H.z0, 1485.4, 1491, F, 8.5, -1, 0.78, -5.6, "Auto", "glass")
	KH.slider(f, "GardenDoorR", "x", H.z0, 1491, 1496.6, F, 8.5, -1, 0.78, 5.6, "Auto", "glass")
	KH.slider(f, "FrontDoor", "z", H.x0, 40.5, 43.5, PL + 0.12, F + 8 - PL - 0.12, -1, 0.78, -3, "Auto", "lattice")
	------------------------------------------------ inner walls (to the ceiling)
	local function iop(u0, u1, h) return { u0, u1, 0, h } end
	local IH = CE - F
	-- round 43c: kitchen, dining, genkan and living are one open room (room to walk round everything)
	PB.wallA(f, "InnerWall", "z", 1482, 44.3, H.z1 - 0.5, F, IH, PLASTER, M.Plaster, { iop(49.2, 53.3, 8.2) }, 0.6)
	PB.wallA(f, "InnerWall", "x", 44, H.x0 + 0.5, 1481.7, F, IH, PLASTER, M.Plaster, { iop(1477.4, 1481.4, 8.2) }, 0.6)
	PB.wallA(f, "InnerWall", "x", 44, 1482.3, H.x1 - 0.5, F, IH, PLASTER, M.Plaster, { iop(1484, 1487.5, 8.2), iop(1497, 1501, 8.2) }, 0.6)
	PB.wallA(f, "InnerWall", "z", 1492, 44.3, H.z1 - 0.5, F, IH, PLASTER, M.Plaster, {}, 0.6)
	frame(f, "z", 1482, 49.2, 53.3, F, F + 8.2, 0.6, CEDAR)
	frame(f, "x", 44, 1477.4, 1481.4, F, F + 8.2, 0.6, CEDAR)
	frame(f, "x", 44, 1484, 1487.5, F, F + 8.2, 0.6, CEDAR)
	frame(f, "x", 44, 1497, 1501, F, F + 8.2, 0.6, CEDAR)
	KH.slider(f, "BathDoor", "z", 1482, 49.2, 53.3, F, 8.2, 1, 0.3, -4.1, "Prompt", "shoji") -- (a pocket door: it slides into the wall)
	KH.slider(f, "GenkanBathDoor", "x", 44, 1477.4, 1481.4, F, 8.2, -1, 0.55, -4, "Prompt", "shoji")
	KH.slider(f, "Bedroom1Door", "x", 44, 1484, 1487.5, F, 8.2, -1, 0.55, 3.5, "Prompt", "shoji")
	KH.slider(f, "Bedroom2Door", "x", 44, 1497, 1501, F, 8.2, -1, 0.55, -4, "Prompt", "shoji")
	-- frames are trim: walk-through (the walls still stop you)
	for _, p in ipairs(f:GetDescendants()) do if p:IsA("BasePart") and (p.Name == "OpeningFrame" or p.Name:match("Sill")) then p.CanCollide = false end end	for _, p in ipairs(f:GetDescendants()) do if p:IsA("BasePart") and p.Name == "BathDoorTrack" then p.CFrame = p.CFrame + V(0, 0.03, 0) end end
	-- noren curtain in the genkan doorway
	------------------------------------------------ ceiling + roof
	box(f, "Ceiling", H.x0 + 0.5, CE, H.z0 + 0.5, H.x1 - 0.5, CE + 0.06, H.z1 - 0.5, CEDAR, M.Wood)
	for x = 1483.5, 1501, 1.0 do box(f, "CeilingBatten", x - 0.06, CE - 0.12, H.z0 + 0.6, x + 0.06, CE, 43.6, HL.shade(CEDAR, 0.25), M.Wood, { nc = true }) end
	KH.roof(f, "Roof", H.x0, H.x1, H.z0, H.z1, Y0, s, 5, 2.5, 2.5, 0.7, 1.0, Y0 - 0.2, CHAR)
	return f
end

---------------------------------------------------------------------------------------------- rooms
function KH.rooms(house)
	local F, CE = KH.F, KH.CE
	local R = HK.model(house, "Rooms")
	local NC = { nc = true }
	------------------------------------------------ living / dining
	do
		local m, g = HK.model(R, "Living"), "KH_Living"
		HL.rug(m, at(1492.75, F, 37.0, "-z"), 8, 6, LINEN, INDIGO)
		HL.sofa(m, at(1492.2, F, 41.4, "-z"), 9, LINEN, INDIGO)
		-- bonsai on a stand by the picture window, a tall plant, art over the sofa
		box(m, "BonsaiStand", 1499.6, F, 31.2, 1501.2, F + 2.2, 32.6, CHAR, M.Wood)
		HL.vcyl(m, "BonsaiPot", 0.4, 1.2, CFrame.new(1500.4, F + 2.2, 31.9), Color3.fromRGB(70, 90, 110), M.Slate)
		rod(m, "BonsaiTrunk", V(1500.4, F + 2.5, 31.9), V(1500.0, F + 3.4, 32.1), 0.18, Color3.fromRGB(90, 70, 56), M.Wood, NC)
		for _, q in ipairs({ V(1499.6, F + 3.5, 32.2), V(1500.6, F + 3.3, 31.7), V(1500.1, F + 3.8, 31.9) }) do mesh(P(m, "BonsaiLeaves", V(0.9, 0.4, 0.9), CFrame.new(q), LEAF, M.Grass, NC)) end
		HL.art(m, at(1492.2, F + 6.2, 43.68, "-z"), 5, 2.2, 341)
		-- dining by the kitchen: long table against the garden wall, a bench each side
		local dt = HL.diningTable(m, CFrame.new(1483.0, F, 34.0) * CFrame.Angles(0, math.rad(90), 0), 7, 3, 3, OAK, LINEN)
		for _, c in ipairs(dt:GetChildren()) do if c:IsA("Model") and c.Name:match("Chair") then c:Destroy() end end
		for _, p in ipairs(dt:GetDescendants()) do
			if p.Name == "PedestalCap" then p.CFrame = p.CFrame * CFrame.new(0, -0.04, 0) end
			if p.Name == "Runner" then p:Destroy() end
		end
		HL.bench(m, at(1480.6, F, 34.0, "+x"), 7, CHAR)
		HL.bench(m, at(1485.4, F, 34.0, "-x"), 7, CHAR)
		for _, z in ipairs({ 32.4, 35.6 }) do HK.pendant(m, g, 1483.0, CE, z, 3.4, Color3.fromRGB(255, 226, 170)) end
		HK.pendant(m, g, 1492.75, CE, 37.0, 2.6, Color3.fromRGB(255, 226, 170))
		sw(m, g, 1501.44, F + 4.5, 42.4, "-x", "Living room lights")
	end
	------------------------------------------------ kitchen
	do
		local m, g = HK.model(R, "Kitchen"), "KH_Kitchen"
		local CAB = Color3.fromRGB(66, 62, 58)
		HL.kitchen(m, at(1473.8, F, 33.45, "+x"), 5.7, CAB, Color3.fromRGB(226, 222, 214), g)
		box(m, "Fridge", 1472.5, F, 36.5, 1474.9, F + 7.4, 40.25, Color3.fromRGB(196, 198, 200), M.Metal)
		for _, z in ipairs({ 37.8, 38.4 }) do box(m, "FridgeHandle", 1474.9, F + 2.6, z - 0.06, 1475.05, F + 5.6, z + 0.06, Color3.fromRGB(150, 150, 154), M.Metal, NC) end
		box(m, "FridgeSeam", 1474.9, F + 0.2, 38.07, 1474.93, F + 7.2, 38.13, Color3.fromRGB(120, 120, 124), M.Metal, NC)
		HK.ceilingLight(m, g, 1476.5, CE, 35, 12)
		sw(m, g, 1477.6, F + 4.5, 30.56, "+z", "Kitchen lights")
	end
	------------------------------------------------ genkan (entrance): shoe cabinet, slippers
	do
		local m, g = HK.model(R, "Genkan"), "KH_Genkan"
		for k = 0, 1 do
			for _, dz in ipairs({ -0.25, 0.25 }) do box(m, "Slipper", 1478.2 + k * 1.2, F, 42.9 + dz - 0.18, 1479.0 + k * 1.2, F + 0.06, 42.9 + dz + 0.18, k == 0 and INDIGO or Color3.fromRGB(150, 60, 50), M.Fabric) end
		end
		for _, sp in ipairs(m:GetChildren()) do if sp.Name == "Slipper" then sp.CanCollide = false; sp.CanQuery = false end end
		HK.ceilingLight(m, g, 1478.5, CE, 42, 10)
		sw(m, g, 1475.4, F + 4.5, 43.64, "-z", "Hall lights")
	end
	------------------------------------------------ bath: deep wooden tub, washing corner, vanity, toilet
	do
		local m, g = HK.model(R, "Bath"), "KH_Bath"
		local HINOKI = Color3.fromRGB(214, 184, 136)
		local x0, x1, z0, z1 = 1472.5, 1477.5, 50.5, 55.5
		box(m, "TubWall", x0, F, z0, x1, F + 2.4, z0 + 0.4, HINOKI, M.Wood)
		box(m, "TubWall", x0, F, z1 - 0.4, x1, F + 2.4, z1, HINOKI, M.Wood)
		box(m, "TubWall", x0, F, z0 + 0.4, x0 + 0.4, F + 2.4, z1 - 0.4, HINOKI, M.Wood)
		box(m, "TubWall", x1 - 0.4, F, z0 + 0.4, x1, F + 2.4, z1 - 0.4, HINOKI, M.Wood)
		box(m, "TubFloor", x0 + 0.4, F, z0 + 0.4, x1 - 0.4, F + 0.3, z1 - 0.4, HINOKI, M.Wood)
		box(m, "TubWater", x0 + 0.4, F + 0.3, z0 + 0.4, x1 - 0.4, F + 1.9, z1 - 0.4, Color3.fromRGB(120, 180, 200), M.Glass, { nc = true, t = 0.45 })
		-- washing corner: stool, bucket, hand shower, mirror
		box(m, "ShowerRiser", 1472.5, F + 3, 46.9, 1472.7, F + 6.5, 47.1, Color3.fromRGB(190, 190, 194), M.Metal, NC)
		box(m, "ShowerHead", 1472.5, F + 6.3, 46.7, 1472.9, F + 6.6, 47.3, Color3.fromRGB(190, 190, 194), M.Metal, NC)
		PB.mirror(m, at(1472.56, F + 5.6, 45.4, "+x"), 1.6, 2.2)
		HL.vanity(m, at(1473.65, F, 45.4, "+x"), 2.0, g)
		PB.wallToilet(m, at(1480.7, F, 55.5, "-z"))
		box(m, "Cupboard", 1477.5, F, 53.4, 1479.95, F + 7.4, 55.5, OAK, M.Wood)
		HL.towelRail(m, at(1474.2, F, 44.36, "+z"))
		HK.ceilingLight(m, g, 1477, CE, 49, 12)
		sw(m, g, 1476.2, F + 4.5, 44.36, "+z", "Lights")
	end
	------------------------------------------------ bedroom 1: tatami room, futon, tokonoma
	do
		local m, g = HK.model(R, "Bedroom1"), "KH_Bedroom1"
		local x0, x1, z0, z1 = 1482.3, 1491.7, 44.3, 55.5
		local mw, mz = (x1 - x0) / 2, (z1 - z0) / 5
		for i = 0, 1 do for j = 0, 4 do
			local a, b = x0 + i * mw, z0 + j * mz
			box(m, "Tatami", a, F, b, a + mw, F + 0.14, b + mz, TATAMI, M.Fabric)
			box(m, "TatamiBorder", a + 0.02, F + 0.145, b + 0.02, a + mw - 0.02, F + 0.16, b + 0.16, Color3.fromRGB(40, 50, 40), M.Fabric, NC)
			box(m, "TatamiBorder", a + 0.02, F + 0.145, b + mz - 0.16, a + mw - 0.02, F + 0.16, b + mz - 0.02, Color3.fromRGB(40, 50, 40), M.Fabric, NC)
		end end
		box(m, "Futon", 1486.7, F + 0.14, 49.1, 1490.2, F + 0.66, 55.5, LINEN, M.Fabric)
		box(m, "Duvet", 1486.6, F + 0.66, 49.0, 1490.2, F + 0.9, 53.0, INDIGO, M.Fabric)
		box(m, "Pillow", 1487.0, F + 0.66, 53.4, 1489.8, F + 1.1, 54.6, Color3.fromRGB(246, 242, 232), M.Fabric)
		-- tokonoma: raised alcove with a hanging scroll and flowers
		box(m, "Tokonoma", 1490.2, F + 0.14, 48.6, 1491.7, F + 0.7, 55.5, CHAR, M.Wood)
		box(m, "ScrollMount", 1491.67, F + 2.1, 51.1, 1491.7, F + 6.7, 52.9, Color3.fromRGB(120, 60, 50), M.Fabric, NC)
		box(m, "Scroll", 1491.64, F + 2.5, 51.35, 1491.67, F + 6.2, 52.65, Color3.fromRGB(226, 214, 180), M.Fabric, NC)
		for k = 0, 2 do box(m, "ScrollInk", 1491.61, F + 3.2 + k * 0.9, 51.8 + (k % 2) * 0.2, 1491.64, F + 3.8 + k * 0.9, 52.0 + (k % 2) * 0.2, INK, M.SmoothPlastic, NC) end
		HL.vcyl(m, "Ikebana", 1.0, 0.5, CFrame.new(1490.95, F + 0.7, 50.4), Color3.fromRGB(150, 70, 50), M.Slate, NC)
		rod(m, "IkebanaBranch", V(1490.95, F + 1.6, 50.4), V(1490.7, F + 3.4, 50.0), 0.08, Color3.fromRGB(90, 70, 56), M.Wood, NC)
		HL.ball(m, "Blossom", 0.4, CFrame.new(1490.7, F + 3.4, 50.0), Color3.fromRGB(240, 180, 200), M.SmoothPlastic, NC)
		HL.ball(m, "Blossom", 0.35, CFrame.new(1490.85, F + 2.7, 50.25), Color3.fromRGB(240, 200, 214), M.SmoothPlastic, NC)
		box(m, "Closet", 1489.9, F + 0.14, 44.3, 1491.7, F + 7.8, 48.6, OAK, M.Wood)
		box(m, "ClosetSeam", 1489.86, F + 0.3, 46.42, 1489.9, F + 7.6, 46.48, CHAR, M.Wood, NC)
		for _, z in ipairs({ 46.0, 46.9 }) do box(m, "ClosetPull", 1489.84, F + 3.6, z - 0.15, 1489.9, F + 4.0, z + 0.15, CHAR, M.Metal, NC) end
		HL.tableLamp(m, at(1490.95, F + 0.7, 54.6, "-x"), g, 1.2)
		HK.ceilingLight(m, g, 1487, CE, 50, 14)
		sw(m, g, 1489.2, F + 4.5, 44.66, "+z", "Lights")
	end
	------------------------------------------------ bedroom 2
	do
		local m, g = HK.model(R, "Bedroom2"), "KH_Bedroom2"
		HL.rug(m, at(1497.5, F, 46.8, "-z"), 7, 4, LINEN, INDIGO)
		HL.bed(m, at(1494.9, F, 52.13, "-z"), 4.6, 5.4, OAK, LINEN, INDIGO)
		HL.art(m, at(1492.32, F + 5.4, 49.5, "+x"), 2.6, 3, 342)
		HK.ceilingLight(m, g, 1497, CE, 49.5, 14)
		sw(m, g, 1495.4, F + 4.5, 44.36, "+z", "Lights")
	end
	------------------------------------------------ tea room (in the tea house)
	do
		local T = KH.TEA
		local m, g = HK.model(R, "TeaRoom"), "KH_Tea"
		local x0, x1, z0, z1 = T.x0 + 0.1, T.x1 - 0.1, T.z0 + 0.1, T.z1 - 0.1
		local mw, mz = (x1 - x0) / 2, (z1 - z0) / 4
		for i = 0, 1 do for j = 0, 3 do
			local a, b = x0 + i * mw, z0 + j * mz
			box(m, "Tatami", a + 0.02, F, b + 0.16, a + mw - 0.02, F + 0.14, b + mz - 0.16, TATAMI, M.Fabric)
			box(m, "TatamiBorder", a + 0.02, F, b + 0.02, a + mw - 0.02, F + 0.15, b + 0.16, Color3.fromRGB(40, 50, 40), M.Fabric)
			box(m, "TatamiBorder", a + 0.02, F, b + mz - 0.16, a + mw - 0.02, F + 0.15, b + mz - 0.02, Color3.fromRGB(40, 50, 40), M.Fabric)
		end end
		box(m, "Tokonoma", 1495, F + 0.15, 18.9, 1499, F + 0.6, 19.9, CHAR, M.Wood)
		box(m, "ScrollMount", 1496.1, F + 1.7, 19.87, 1497.9, F + 5.9, 19.9, Color3.fromRGB(70, 90, 70), M.Fabric, NC)
		box(m, "Scroll", 1496.35, F + 2.1, 19.84, 1497.65, F + 5.4, 19.87, Color3.fromRGB(226, 214, 180), M.Fabric, NC)
		for _, y in ipairs({ F + 1.7, F + 5.9 }) do HL.hcyl(m, "ScrollRod", 2.1, 0.14, CFrame.new(1497, y, 19.8), CHAR, M.Wood, NC) end
		for k = 0, 2 do box(m, "ScrollInk", 1496.8 + (k % 2) * 0.2, F + 2.8 + k * 0.8, 19.81, 1497.0 + (k % 2) * 0.2, F + 3.4 + k * 0.8, 19.84, CHAR, M.SmoothPlastic, NC) end
		HL.vcyl(m, "Ikebana", 0.9, 0.45, CFrame.new(1498.2, F + 0.6, 19.4), Color3.fromRGB(70, 80, 70), M.Slate, NC)
		rod(m, "IkebanaStem", V(1498.2, F + 1.4, 19.4), V(1498.1, F + 2.0, 19.35), 0.06, Color3.fromRGB(70, 100, 50), M.SmoothPlastic, NC)
		HL.ball(m, "Blossom", 0.4, CFrame.new(1498.1, F + 2.0, 19.35), Color3.fromRGB(230, 90, 80), M.SmoothPlastic, NC)
		-- brazier + kettle, tea bowls on a tray, two cushions
		HL.vcyl(m, "Brazier", 0.9, 1.1, CFrame.new(1497, F + 0.15, 15.6), Color3.fromRGB(40, 38, 36), M.Metal)
		HL.ball(m, "Kettle", 0.9, CFrame.new(1497, F + 1.4, 15.6), Color3.fromRGB(56, 50, 46), M.Metal)
		box(m, "TeaTray", 1496.2, F + 0.15, 16.9, 1497.8, F + 0.24, 17.9, CHAR, M.Wood)
		for _, x in ipairs({ 1496.6, 1497.4 }) do HL.vcyl(m, "TeaBowl", 0.3, 0.45, CFrame.new(x, F + 0.24, 17.4), Color3.fromRGB(80, 110, 90), M.Slate, NC) end
		box(m, "Zabuton", 1494.4, F + 0.15, 14.8, 1495.8, F + 0.4, 16.4, RED, M.Fabric)
		box(m, "Zabuton", 1498.2, F + 0.15, 14.8, 1499.6, F + 0.4, 16.4, RED, M.Fabric)
		HK.ceilingLight(m, g, 1497, F + 6.54, 16, 12)
		sw(m, g, 1493.16, F + 4, 18.6, "+x", "Lights")
	end
	return R
end

function KH.build()
	local house = KH.HH.root("KoiHouse")
	KH.terrain()
	VS.water(KH.POND)
	for _, step in ipairs({ "site", "shell", "rooms" }) do
		if KH[step] then KH[step](house) end
		task.wait()
	end
	return house
end

return KH
