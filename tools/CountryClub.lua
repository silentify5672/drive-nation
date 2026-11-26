-- Highcrest Country Club (round 44, stage 4): a 9-hole golf course round a lake on the north-east flat, a clubhouse
-- (lobby, lounge + bar, pro shop, two changing rooms, terrace over the course), a car park with golf carts and two
-- tennis courts. LOCAL coordinates (plot centre = origin, pad level 0, rot 0: local axes = world axes; the gate is on
-- the +z side, where the drive comes up from the golf road). Rooms laid out for a 3.5-stud walker.
local CC = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, KH, HS, P
CC.NAME = "CountryClub"
CC.SPOT = { x = 1672.5, y = 3.2, z = -432.5, rot = 0 }
local G, F = 0, 0.8
local WT = 12

local WHITE = Color3.fromRGB(244, 242, 236)
local STONE = Color3.fromRGB(200, 192, 176)
local SLATE = Color3.fromRGB(64, 70, 76)
local OAK = Color3.fromRGB(176, 136, 92)
local WALNUT = Color3.fromRGB(96, 64, 42)
local GREEN1 = Color3.fromRGB(96, 168, 70)
local GREEN2 = Color3.fromRGB(110, 182, 80)
local PUTT = Color3.fromRGB(120, 196, 90)
local FRINGE = Color3.fromRGB(88, 156, 64)
local SAND = Color3.fromRGB(232, 216, 170)
local TEE = Color3.fromRGB(102, 176, 76)
local CART = Color3.fromRGB(196, 186, 160)
local NAVY = Color3.fromRGB(30, 50, 80)
local BURGUNDY = Color3.fromRGB(120, 30, 40)
local GLASS = Color3.fromRGB(176, 210, 222)
local ASPH = Color3.fromRGB(58, 58, 62)
local LIGHT = Color3.fromRGB(255, 226, 180)
local LEAF = Color3.fromRGB(70, 128, 60)

local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function W(f, sp, color, mat) sp.color = color or WHITE; sp.mat = mat or M.SmoothPlastic; return VS.wall(f, sp) end
local function disc(parent, name, cx, cz, d, top, th, color, mat, o)
	local p = P(parent, name, V(th, d, d), CFrame.new(cx, top - th / 2, cz) * CFrame.Angles(0, 0, math.rad(90)), color, mat, o)
	p.Shape = Enum.PartType.Cylinder
	return p
end
local function ball(parent, name, d, cf, color, mat, o)
	local p = P(parent, name, V(d, d, d), cf, color, mat, o)
	p.Shape = Enum.PartType.Ball
	return p
end
-- a flat strip from a to b (top at height top)
local function strip(parent, name, a, b, w, top, th, color, mat, o)
	local d = V(b.X - a.X, 0, b.Z - a.Z)
	local c = V((a.X + b.X) / 2, top - th / 2, (a.Z + b.Z) / 2)
	return P(parent, name, V(w, th, d.Magnitude), CFrame.lookAt(c, c + d), color, mat, o)
end
local function label(part, face, text, color, bg)
	local sg = Instance.new("SurfaceGui"); sg.Face = face; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 40; sg.Parent = part
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = bg and 0 or 1; t.BackgroundColor3 = bg or Color3.new(1, 1, 1)
	t.TextColor3 = color; t.Font = Enum.Font.GothamBold; t.TextScaled = true; t.Text = text; t.Parent = sg
end

function CC.init(L) HK, HL, PB, VS, KH = L.HK, L.HL, L.PB, L.VS, L.KH; P = HK.P; HS = CC.HS end

---------------------------------------------------------------------------------------------- the course
-- plot x -117.5..117.5, z -207.5..207.5; lake round (0, -62); club zone z 80..207
CC.HOLES = {
	{ V(-95, 0, 62), V(-95, 0, -50), 4 },
	{ V(-80, 0, -78), V(-62, 0, -182), 4 },
	{ V(-34, 0, -190), V(44, 0, -190), 3 },
	{ V(70, 0, -182), V(96, 0, -102), 3 },
	{ V(96, 0, -76), V(96, 0, 30), 4 },
	{ V(76, 0, 58), V(24, 0, 62), 3 },
	{ V(8, 0, 40), V(60, 0, -6), 3 },
	{ V(36, 0, -22), V(-30, 0, -10), 3 },
	{ V(-50, 0, 8), V(-50, 0, 62), 3 },
}
CC.LAKE = { { -35, 35, -98, -28 }, { -50, -35, -84, -44 }, { 35, 50, -88, -40 }, { -24, 24, -108, -98 } }

function CC.hole(parent, n, tee, green, par)
	local m = HK.model(parent, "Hole" .. n)
	local dir = (green - tee).Unit
	local right = dir:Cross(V(0, 1, 0))
	local L = (green - tee).Magnitude
	-- tee box with two markers and the hole board
	strip(m, "TeeBox", tee - dir * 3.5, tee + dir * 3.5, 9, G + 0.14, 1, TEE, M.Grass)
	for _, s in ipairs({ -1, 1 }) do ball(m, "TeeMarker", 0.6, CFrame.new(tee + right * s * 3 + dir * 2 + V(0, G + 0.4, 0)), n % 2 == 0 and Color3.fromRGB(240, 240, 240) or Color3.fromRGB(200, 40, 40), M.SmoothPlastic) end
	local bp = tee - dir * 6 - right * 6
	box(m, "HoleBoardPost", bp.X - 0.15, G - 0.5, bp.Z - 0.15, bp.X + 0.15, G + 3, bp.Z + 0.15, WALNUT, M.Wood)
	local board = P(m, "HoleBoard", V(2.2, 1.6, 0.2), CFrame.lookAt(bp + V(0, G + 3.6, 0), bp + V(0, G + 3.6, 0) + dir), NAVY, M.SmoothPlastic)
	label(board, Enum.NormalId.Back, "HOLE " .. n .. "\nPAR " .. par, Color3.new(1, 1, 1))
	label(board, Enum.NormalId.Front, "HOLE " .. n .. "\nPAR " .. par, Color3.new(1, 1, 1))
	-- fairway in mowing stripes
	local a, b = 8, L - 13
	local k = 0
	local s0 = a
	while s0 < b - 0.5 do
		local s1 = math.min(b, s0 + 8)
		strip(m, "Fairway", tee + dir * s0, tee + dir * s1, 18, (k % 2 == 0) and G + 0.06 or G + 0.04, 1, (k % 2 == 0) and GREEN1 or GREEN2, M.Grass)
		s0 = s1; k += 1
	end
	-- green, fringe, cup and flag
	disc(m, "Fringe", green.X, green.Z, 27, G + 0.09, 1, FRINGE, M.Grass)
	disc(m, "Green", green.X, green.Z, 22, G + 0.12, 1, PUTT, M.Fabric)
	local cup = green + dir * 3 + right * 2
	disc(m, "Cup", cup.X, cup.Z, 0.9, G + 0.125, 0.05, Color3.fromRGB(20, 20, 20), M.SmoothPlastic, { nc = true })
	local pole = P(m, "FlagPole", V(0.18, 8, 0.18), CFrame.new(cup + V(0, G + 4.1, 0)), Color3.fromRGB(245, 245, 245), M.SmoothPlastic, { nc = true })
	local flag = P(m, "Flag", V(0.06, 1.4, 2.2), CFrame.new(cup + V(0, G + 7.3, 0)) * CFrame.Angles(0, math.atan2(right.X, right.Z), 0) * CFrame.new(0, 0, -1.15), Color3.fromRGB(210, 30, 30), M.Fabric, { nc = true })
	label(flag, Enum.NormalId.Left, tostring(n), Color3.new(1, 1, 1))
	label(flag, Enum.NormalId.Right, tostring(n), Color3.new(1, 1, 1))
	-- two bunkers beside the green
	for i, s in ipairs({ -1, 1 }) do
		local c = green + right * s * (i == 1 and 16 or 15.5) + dir * (i == 1 and -4 or 3)
		disc(m, "Bunker", c.X, c.Z, i == 1 and 9 or 7, G + 0.05, 1, SAND, M.Sand)
	end
	return m
end

function CC.course(site)
	local f = HK.model(site, "Course")
	for n, h in ipairs(CC.HOLES) do CC.hole(f, n, h[1], h[2], h[3]) end
	-- cart path from each green to the next tee
	local cp = HK.model(f, "CartPath")
	local function path(a, b)
		strip(cp, "CartPath", a, b, 3, G + 0.04, 1, CART, M.Pebble)
		disc(cp, "CartPathJoin", b.X, b.Z, 3, G + 0.035, 1, CART, M.Pebble)
	end
	local start = V(-82, 0, 78)
	path(start, CC.HOLES[1][1] + V(8, 0, 0))
	for n = 1, #CC.HOLES - 1 do
		local g, t = CC.HOLES[n][2], CC.HOLES[n + 1][1]
		local d = (t - g)
		local off = d.Unit:Cross(V(0, 1, 0)) * 0
		path(g + d.Unit * 16 + off, t - d.Unit * 6 + off)
	end
	-- lake: stones and reeds round the edge, a fountain jet in the middle
	local lk = HK.model(f, "LakeEdge")
	local rng = Random.new(77)
	for k = 1, 46 do
		local a = k / 46 * math.pi * 2
		local x, z = math.cos(a) * 40, -66 + math.sin(a) * 32
		-- walk out from the middle until the ground there is dry land (the lake is terrain water)
		local tp = RaycastParams.new(); tp.FilterType = Enum.RaycastFilterType.Include; tp.FilterDescendantsInstances = { workspace.Terrain }; tp.IgnoreWater = false
		for step = 0, 30 do
			local wx, wz = CC.SPOT.x + x, CC.SPOT.z + z
			local r = workspace:Raycast(V(wx, CC.SPOT.y + 20, wz), V(0, -40, 0), tp)
			if r and r.Material ~= Enum.Material.Water then break end
			x, z = x + math.cos(a) * 1, z + math.sin(a) * 1
		end
		x, z = x + math.cos(a) * 1.2, z + math.sin(a) * 1.2
		if rng:NextNumber() < 0.5 then
			local p = P(lk, "LakeStone", V(1.6 + rng:NextNumber() * 1.6, 1.0, 1.4 + rng:NextNumber() * 1.4), CFrame.new(x, G - 0.15, z) * CFrame.Angles(0, rng:NextNumber() * 6, 0.2), Color3.fromRGB(130, 126, 118), M.Slate)
		else
			for r = 0, 4 do P(lk, "Reed", V(0.12, 2.4 + rng:NextNumber(), 0.12), CFrame.new(x + rng:NextNumber(-1, 1), G + 1.1, z + rng:NextNumber(-1, 1)) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), 0, rng:NextNumber(-0.2, 0.2)), Color3.fromRGB(110, 140, 70), M.Grass, { nc = true }) end
		end
	end
	local jet = P(lk, "FountainJet", V(1.2, 6, 1.2), CFrame.new(0, G + 2, -62), Color3.fromRGB(220, 240, 250), M.Glass, { t = 0.3, nc = true })
	jet.Shape = Enum.PartType.Cylinder; jet.CFrame = jet.CFrame * CFrame.Angles(0, 0, math.rad(90))
	ball(lk, "FountainSpray", 4, CFrame.new(0, G + 5.2, -62), Color3.fromRGB(230, 245, 252), M.Glass, { t = 0.5, nc = true })
	-- trees in the rough, away from fairways, greens and tees
	local tr = HK.model(f, "Trees")
	local function clearOf(p)
		if p.X > -36 and p.X < 36 and p.Z > -112 and p.Z < -12 then return false end -- lake
		if p.Z > 74 then return false end
		for _, h in ipairs(CC.HOLES) do
			local a, b = h[1], h[2]
			local ab = b - a
			local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
			if (p - (a + ab * t)).Magnitude < 19 then return false end
			if (p - b).Magnitude < 24 then return false end
		end
		return true
	end
	local placed = {}
	local tries = 0
	while #placed < 48 and tries < 2000 do
		tries += 1
		local p = V(rng:NextNumber(-110, 110), 0, rng:NextNumber(-200, 72))
		local ok = clearOf(p)
		for _, q in ipairs(placed) do if (q - p).Magnitude < 11 then ok = false break end end
		if ok then
			table.insert(placed, p)
			local m = HK.model(tr, "Tree")
			local h = 9 + rng:NextNumber() * 5
			if rng:NextNumber() < 0.3 then
				HL.vcyl(m, "TreeTrunk", 3, 0.7, CFrame.new(p.X, G - 0.3, p.Z), Color3.fromRGB(100, 80, 60), M.Wood)
				local c = P(m, "Cypress", V(3.2, h, 3.2), CFrame.new(p.X, G + 2 + h / 2, p.Z), Color3.fromRGB(50, 92, 50), M.Grass, { nc = true })
				local sm = Instance.new("SpecialMesh"); sm.MeshType = Enum.MeshType.Sphere; sm.Parent = c
			else
				HL.vcyl(m, "TreeTrunk", h * 0.55, 1.0, CFrame.new(p.X, G - 0.3, p.Z), Color3.fromRGB(110, 86, 62), M.Wood)
				for i, o in ipairs({ { 0, 0, 0, 6.5 }, { 1.8, -1, 0.8, 4.6 }, { -1.6, -0.8, -1, 4.4 } }) do
					ball(tr:FindFirstChild("Tree") and m or m, "TreeCrown", o[4], CFrame.new(p.X + o[1], G + h * 0.55 + 1.6 + o[2] + i * 0.03, p.Z + o[3]), LEAF:Lerp(Color3.fromRGB(110, 150, 70), rng:NextNumber()), M.Grass, { nc = true })
				end
			end
		end
	end
	return f
end

---------------------------------------------------------------------------------------------- club zone: car park, tennis
-- clubhouse x -112..-52, z 95..148; car park x -104..-20, z 154..206; tennis x 0..72, z 118..202
function CC.site(house)
	local f = HK.model(house, "Site")
	CC.course(f)
	-- low hedge along the club zone's course side and the plot's road side
	local hg = HK.model(f, "Hedges")
	for _, r in ipairs({ { -117, -71.3, 205, 207.5 }, { -53.7, 117, 205, 207.5 }, { -20, -4, 112, 116 } }) do box(hg, "Hedge", r[1], G, r[3], r[2], G + 2.4, r[4], Color3.fromRGB(56, 104, 56), M.Grass) end
	-- gate: stone piers with lanterns and the club sign
	local gt = HK.model(f, "Gate")
	for _, x in ipairs({ -70, -55 }) do
		box(gt, "GatePier", x - 1, G - 1, 204.5, x + 1, G + 5.5, 208.5, STONE, M.Limestone)
		box(gt, "GateCap", x - 1.2, G + 5.5, 204.3, x + 1.2, G + 5.9, 208.7, WALNUT, M.Wood)
		HL.lantern(gt, at(x, G + 5.9, 206.5, "+z"), 1.6)
	end
	local sign = box(gt, "ClubSign", -84, G + 1, 207.6, -72, G + 4, 208.2, NAVY, M.SmoothPlastic)
	label(sign, Enum.NormalId.Back, "HIGHCREST\nCOUNTRY CLUB", Color3.fromRGB(230, 200, 120))
	box(gt, "SignPost", -83, G - 0.5, 207.7, -82.4, G + 1, 208.1, STONE, M.Limestone)
	box(gt, "SignPost", -73.6, G - 0.5, 207.7, -73, G + 1, 208.1, STONE, M.Limestone)
	------------------------------------------------ car park
	local cp = HK.model(f, "CarPark")
	box(cp, "CarParkPaving", -104, G - 0.3, 154, -20, G + 0.02, 204.5, ASPH, M.Asphalt)
	for k = 0, 7 do
		local x = -100 + k * 10
		box(cp, "BayLine", x - 0.15, G + 0.02, 154.5, x + 0.15, G + 0.05, 168, Color3.fromRGB(240, 240, 240), M.SmoothPlastic, { nc = true })
		if x < -72 or x > -52 then box(cp, "BayLine", x - 0.15, G + 0.02, 190, x + 0.15, G + 0.05, 204, Color3.fromRGB(240, 240, 240), M.SmoothPlastic, { nc = true }) end
	end
	HK.displayCar(cp, CFrame.new(-85, G, 196) * CFrame.Angles(0, math.rad(180), 0), "Solace")
	HK.displayCar(cp, CFrame.new(-35, G, 196) * CFrame.Angles(0, math.rad(180), 0), "Highland")
	HK.displayCar(cp, CFrame.new(-45, G, 162), "Okami")
	-- golf carts by the clubhouse
	for i = 0, 3 do CC.cart(cp, nil, i) end
	-- walkway from the car park to the front door, and round to the terrace
	box(f, "Walkway", -76, G - 0.3, 148.5, -66, G + 0.04, 154, STONE, M.Limestone)
	box(f, "Walkway", -51, G - 0.3, 82, -45, G + 0.04, 154, STONE, M.Limestone)
	------------------------------------------------ terrace over the course (north side of the clubhouse)
	local te = HK.model(f, "Terrace")
	box(te, "TerraceFloor", -112.6, G - 0.4, 80, -51.4, F - 0.4, 94.6, STONE, M.Limestone)
	for i, x in ipairs({ -104, -90, -60 }) do
		local tb = HK.model(te, "TerraceTable")
		HL.vcyl(tb, "TableLeg", 2.6, 0.3, CFrame.new(x, F - 0.4, 87), Color3.fromRGB(40, 40, 44), M.Metal)
		disc(tb, "TableTop", x, 87, 3.2, F + 2.2, 0.15, WHITE, M.SmoothPlastic)
		for _, s in ipairs({ -1, 1 }) do HK.chair(te, at(x + s * 2.6, F - 0.4, 87, s > 0 and "-x" or "+x"), WALNUT, NAVY) end
	end
	------------------------------------------------ tennis courts
	local tn = HK.model(f, "Tennis")
	box(tn, "CourtBase", 0, G - 0.3, 118, 72, G + 0.06, 202, Color3.fromRGB(60, 120, 80), M.SmoothPlastic)
	for _, cx in ipairs({ 18, 54 }) do
		box(tn, "CourtPlay", cx - 11, G + 0.06, 130, cx + 11, G + 0.09, 190, Color3.fromRGB(46, 90, 150), M.SmoothPlastic)
		local function line(x0, z0, x1, z1) box(tn, "CourtLine", x0, G + 0.09, z0, x1, G + 0.11, z1, Color3.fromRGB(245, 245, 245), M.SmoothPlastic, { nc = true }) end
		line(cx - 11, 130, cx - 10.7, 190); line(cx + 10.7, 130, cx + 11, 190)
		line(cx - 8.3, 130, cx - 8, 190); line(cx + 8, 130, cx + 8.3, 190)
		line(cx - 11, 130, cx + 11, 130.3); line(cx - 11, 189.7, cx + 11, 190)
		line(cx - 8, 145.85, cx + 8, 146.15); line(cx - 8, 173.85, cx + 8, 174.15)
		line(cx - 0.15, 146, cx + 0.15, 174)
		-- net
		for _, x in ipairs({ cx - 12, cx + 12 }) do box(tn, "NetPost", x - 0.2, G, 159.8, x + 0.2, G + 3.6, 160.2, Color3.fromRGB(30, 30, 30), M.Metal) end
		box(tn, "Net", cx - 11.8, G + 0.3, 159.95, cx + 11.8, G + 3.2, 160.05, Color3.fromRGB(20, 20, 20), M.Fabric, { t = 0.45 })
		box(tn, "NetBand", cx - 11.8, G + 3.1, 159.9, cx + 11.8, G + 3.4, 160.1, Color3.fromRGB(245, 245, 245), M.Fabric)
	end
	-- fence with a gate gap on the west side
	local fh = 10
	local function fence(x0, z0, x1, z1)
		box(tn, "FenceMesh", x0, G + 0.2, z0, x1, G + fh, z1, Color3.fromRGB(30, 40, 34), M.Fabric, { t = 0.6 })
	end
	fence(0, 117.8, 72, 118.2); fence(0, 201.8, 72, 202.2); fence(71.8, 118.2, 72.2, 201.8)
	fence(-0.2, 118.2, 0.2, 152); fence(-0.2, 158, 0.2, 201.8)
	for _, q in ipairs({ { 0, 118 }, { 24, 118 }, { 48, 118 }, { 72, 118 }, { 0, 202 }, { 24, 202 }, { 48, 202 }, { 72, 202 }, { 72, 146 }, { 72, 174 }, { 0, 152 }, { 0, 158 }, { 0, 132 }, { 0, 182 } }) do
		box(tn, "FencePost", q[1] - 0.2, G - 0.5, q[2] - 0.2, q[1] + 0.2, G + fh + 0.2, q[2] + 0.2, Color3.fromRGB(30, 40, 34), M.Metal)
	end
	for _, z in ipairs({ 140, 180 }) do HL.bench(tn, at(36, G + 0.06, z, "+x"), 6, WALNUT) end
	return f
end

function CC.cart(parent, cf, i)
	local m = HK.model(parent, "GolfCart")
	local c = CFrame.new(-38 + i * 6, G, 90)
	local col = Color3.fromRGB(240, 240, 236)
	local function bx(name, sz, off, color, mat) return P(m, name, sz, c * CFrame.new(off), color, mat) end
	bx("CartBody", V(4, 1.6, 7.5), V(0, 1.5, 0), col, M.SmoothPlastic)
	bx("CartSeat", V(3.6, 0.6, 2.2), V(0, 2.6, 0.6), Color3.fromRGB(30, 30, 34), M.Fabric)
	bx("CartBack", V(3.6, 1.6, 0.4), V(0, 3.4, 1.8), Color3.fromRGB(30, 30, 34), M.Fabric)
	for _, x in ipairs({ -1.75, 1.75 }) do for _, z in ipairs({ -2.2, 2.6 }) do
		bx("CartPost", V(0.2, 4.4, 0.2), V(x, 4.6, z), Color3.fromRGB(40, 40, 44), M.Metal)
	end end
	bx("CartRoof", V(4.2, 0.25, 6.2), V(0, 6.9, 0.2), col, M.SmoothPlastic)
	bx("CartBag", V(1.2, 3, 1.2), V(0, 3, 3.3), NAVY, M.Fabric)
	for _, x in ipairs({ -1.9, 1.9 }) do for _, z in ipairs({ -2.4, 2.4 }) do
		local w = P(m, "CartWheel", V(0.6, 1.4, 1.4), c * CFrame.new(x, 0.7, z) * CFrame.Angles(0, 0, 0), Color3.fromRGB(26, 26, 26), M.Rubber)
		w.Shape = Enum.PartType.Cylinder
	end end
	return m
end

---------------------------------------------------------------------------------------------- clubhouse
function CC.shell(house)
	local f = HK.model(house, "House")
	local y0 = F - 0.4
	local H1 = WT - y0
	box(f, "Plinth", -112.6, G - 1.5, 94.4, -51.4, F - 0.4, 148.6, STONE, M.Limestone)
	box(f, "Floor", -112, F - 0.4, 95, -52, F, 148, OAK, M.WoodPlanks)
	-- outer walls: course side (z 95) mostly glass, entrance side (z 148)
	W(f, { name = "OuterWall", axis = "x", line = 95, a = -112.5, b = -51.5, y0 = y0, h = H1, floor = F, out = -1,
		wins = { { -106, 3, 5, 2.4 }, { -94, 3, 5, 2.4 }, { -84, 4, 1.5, 8 }, { -57, 6, 1.5, 8 } },
		doors = { { -79.4, -74.6, 8.4, 1, { double = true, glass = true, color = WALNUT } }, { -70.4, -65.6, 8.4, 1, { double = true, glass = true, color = WALNUT } } }, doorName = "TerraceDoor" })
	W(f, { name = "OuterWall", axis = "x", line = 148, a = -112.5, b = -51.5, y0 = y0, h = H1, floor = F, out = 1,
		wins = { { -108, 3, 3, 5 }, { -60, 5, 3, 5 } },
		doors = { { -73.4, -68.6, 8.4, -1, { double = true, glass = true, color = WALNUT } } }, doorName = "FrontDoor" })
	W(f, { name = "OuterWall", axis = "z", line = -112, a = 95.5, b = 147.5, y0 = y0, h = H1, floor = F, out = -1,
		wins = { { 117.5, 3, 5, 2.4 } } })
	W(f, { name = "OuterWall", axis = "z", line = -52, a = 95.5, b = 147.5, y0 = y0, h = H1, floor = F, out = 1,
		wins = { { 104, 4, 3, 5 }, { 128, 4, 3, 5 } } })
	-- inner walls: west wing (changing rooms + pro shop)
	local hI = WT - 0.4 - y0
	W(f, { name = "Partition", axis = "z", line = -88, a = 95.5, b = 147.5, y0 = y0, h = hI, floor = F,
		doors = { { 99.6, 103.6, 8.2, 1, { color = WALNUT } }, { 114.6, 118.6, 8.2, 1, { color = WALNUT } } }, doorName = "ChangingDoor",
		openings = { { 130, 138, 8.6 } } }, STONE, M.Plaster)
	W(f, { name = "Partition", axis = "x", line = 110, a = -111.5, b = -88.3, y0 = y0, h = hI, floor = F }, STONE, M.Plaster)
	W(f, { name = "Partition", axis = "x", line = 125, a = -111.5, b = -88.3, y0 = y0, h = hI, floor = F }, STONE, M.Plaster)
	box(f, "Ceiling", -111.5, WT - 0.4, 95.5, -52.5, WT, 147.5, WHITE, M.Plaster)
	-- roof with a deep overhang over the terrace
	box(f, "Roof", -115, WT, 78, -49, WT + 1, 151, SLATE, M.Slate)
	box(f, "RoofFascia", -115.2, WT - 0.4, 77.8, -48.8, WT + 0.9, 78.2, WALNUT, M.Wood)
	box(f, "RoofFascia", -115.2, WT - 0.4, 150.8, -48.8, WT + 0.9, 151.2, WALNUT, M.Wood)
	for _, x in ipairs({ -112.2, -97, -82, -60, -51.8 }) do box(f, "TerraceColumn", x - 0.4, F - 0.4, 79.2, x + 0.4, WT, 80, WALNUT, M.Wood) end
	for _, r in ipairs({ { -115, -49, 78, 78.6 }, { -115, -49, 150.4, 151 }, { -115, -114.4, 78.6, 150.4 }, { -49.6, -49, 78.6, 150.4 } }) do
		box(f, "RoofUpstand", r[1], WT + 1, r[3], r[2], WT + 1.5, r[4], WALNUT, M.Wood)
	end
	box(f, "FrontStep", -74, G - 0.3, 148.6, -68, F - 0.44, 150.4, STONE, M.Limestone)
	return f
end

function CC.rooms(house)
	local R = HK.model(house, "Rooms")
	local CU = WT - 0.4
	------------------------------------------------ lobby + lounge + bar (x -87.7..-52.5, z 95.5..147.5)
	do
		local m, g = HK.model(R, "Lounge"), "CC_Lounge"
		-- reception desk against the south wall, west of the front door
		box(m, "ReceptionDesk", -87.5, F, 144.6, -79, F + 3.6, 147.5, WALNUT, M.Wood)
		box(m, "ReceptionTop", -87.5, F + 3.6, 144.4, -79, F + 3.8, 147.5, Color3.fromRGB(230, 226, 216), M.Marble)
		-- bar along the east wall
		box(m, "BarCounter", -56.3, F, 106.4, -52.5, F + 3.6, 125.6, WALNUT, M.Wood)
		box(m, "BarTop", -56.5, F + 3.6, 106.4, -52.5, F + 3.8, 125.6, Color3.fromRGB(40, 40, 44), M.Marble)
		-- lounge: two sofas facing the course across a rug, armchairs by the window
		HL.sofa(m, at(-70, F, 116.9, "-z"), 8, NAVY, WHITE)
		HL.rug(m, at(-70, F, 110, "-z"), 10, 6, Color3.fromRGB(200, 190, 170), NAVY)
		HL.chandelier(m, g, -70, CU, 112, 2.6, 2)
		HL.chandelier(m, g, -70, CU, 132, 2.6, 2)
		HL.plant(m, at(-86.3, F, 96.9, "+x"), 5)
		HL.art(m, at(-87.38, F + 5.5, 109, "+x"), 3, 2.4, 1501)
		sw(m, g, -63, F + 4.5, 147.44, "-z", "Lounge lights")
	end
	------------------------------------------------ pro shop (x -111.5..-88.3, z 125.3..147.5)
	do
		local m, g = HK.model(R, "ProShop"), "CC_Shop"
		HK.bookshelf(m, at(-99, F, 146.4, "-z"), 10, 7, OAK)
		box(m, "ShopCounter", -111.5, F, 125.5, -100, F + 3.6, 128.3, WALNUT, M.Wood)
		box(m, "ClubRack", -111.5, F, 128.3, -110.8, F + 4, 147.5, Color3.fromRGB(60, 60, 64), M.Metal)
		HK.ceilingLight(m, g, -100, CU, 136, 14)
		sw(m, g, -88.56, F + 4.5, 140, "-x", "Shop lights")
	end
	------------------------------------------------ changing rooms (men z 95.5..109.7, women z 110.3..124.7)
	for i, zr in ipairs({ { 95.5, 109.5 }, { 110.5, 124.5 } }) do
		local m, g = HK.model(R, i == 1 and "ChangingMen" or "ChangingWomen"), "CC_Changing" .. i
		PB.lockers(m, at(-104, F, zr[1] + 0.7, "+z"), 14, i == 1 and NAVY or BURGUNDY)
		HL.bench(m, at(-106.5, F, zr[2] - 0.8, "-z"), 10, OAK)
		HK.ceilingLight(m, g, -100, CU, (zr[1] + zr[2]) / 2, 12)
		sw(m, g, -88.56, F + 4.5, i == 1 and 106 or 121, "-x", "Lights")
	end
	return R
end

---------------------------------------------------------------------------------------------- build
function CC.buildV2(hs)
	CC.HS = hs
	local pools = {}
	for _, r in ipairs(CC.LAKE) do table.insert(pools, { r[1], r[2], r[3], r[4], -5, -0.6 }) end
	return hs.moveOld(CC, {
		name = "CountryClub", oldC = V(0, 0, 0), spot = CC.SPOT,
		pads = { { -117.9, 117.9, -207.9, 207.9 } },
		drive = { road = "Rich_GolfRoad", pts = { V(1562, 0, -160), V(1572, 0, -178), V(1590, 0, -198), V(1604, 0, -208), V(1610, 0, -216), V(1610, 0, -228) }, w = 12, depth = 2.3 }, -- round 44b: straight in through the gate
		style = { color = ASPH, mat = M.Asphalt, kerb = STONE, kerbMat = M.Limestone, noKerbEnd = 0 },
		pools = pools,
		fix = function(house) for _, p in ipairs(house:GetDescendants()) do if p:IsA("BasePart") and p.Name == "WinSill" then p.CFrame = p.CFrame + V(0, 0.03, 0) end end end,
		init = function(L) CC.init(L) end,
	})
end

return CC
