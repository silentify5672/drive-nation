-- The Highcrest hotel (round 45, stage 5): lobby building (grand lobby with reception, bar lounge with a piano, pool
-- lounge, powder room), a spa (reception, relaxation lounge, two treatment rooms, sauna, changing room), a long pool
-- deck with cabanas and a pool bar, a porte-cochere over the front doors and a fountain forecourt. The funicular up to
-- the suites starts in the south-west corner (built by HighcrestSuites). LOCAL coordinates (plot centre = origin, pad
-- level 0, rot 0: local axes = world axes); the drive comes in from the golf road on the -x side.
local HT = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, KH, HS, P
HT.NAME = "HighcrestHotel"
HT.SPOT = { x = 1820, y = 3.2, z = -75, rot = 0 }
local G, F = 0, 0.8
local WT, WS = 16, 12

local STONEW = Color3.fromRGB(236, 229, 214)
local STONE = Color3.fromRGB(206, 196, 178)
local PAVE = Color3.fromRGB(222, 214, 198)
local DARK = Color3.fromRGB(70, 66, 62)
local CREAM = Color3.fromRGB(246, 240, 228)
local BRONZE = Color3.fromRGB(120, 92, 58)
local GOLD = Color3.fromRGB(200, 164, 90)
local NAVY = Color3.fromRGB(28, 40, 66)
local EMERALD = Color3.fromRGB(26, 88, 66)
local BLUSH = Color3.fromRGB(214, 176, 164)
local WALNUT = Color3.fromRGB(96, 64, 42)
local OAK = Color3.fromRGB(176, 136, 92)
local MARBLE = Color3.fromRGB(240, 238, 234)
local TEAK = Color3.fromRGB(150, 105, 65)
local WHITE = Color3.fromRGB(248, 248, 244)
local LEAF = Color3.fromRGB(70, 130, 60)
local HEDGE = Color3.fromRGB(58, 104, 52)

local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function W(f, sp, color, mat) sp.color = color or STONEW; sp.mat = mat or M.Limestone; return VS.wall(f, sp) end
local function ball(parent, name, d, cf, color, mat, o)
	local p = P(parent, name, V(d, d, d), cf, color, mat, o)
	p.Shape = Enum.PartType.Ball
	return p
end
local function label(part, face, text, color, font)
	local sg = Instance.new("SurfaceGui"); sg.Face = face; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 40; sg.Parent = part
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1
	t.TextColor3 = color; t.Font = font or Enum.Font.Garamond; t.TextScaled = true; t.Text = text; t.Parent = sg
end
HT.label = label
-- a palm: slightly leaning trunk in segments, fronds as long flat leaves drooping out, a crown
function HT.palm(parent, p, h, rng)
	local m = HK.model(parent, "Palm")
	local lean = V(rng:NextNumber(-0.12, 0.12), 1, rng:NextNumber(-0.12, 0.12)).Unit
	local base = V(p.X, (p.Y or 0) - 0.4, p.Z)
	local n = 5
	for i = 0, n - 1 do
		local a, b = base + lean * (h * i / n), base + lean * (h * (i + 1) / n)
		local c = (a + b) / 2
		P(m, "PalmTrunk", V(1.1 - i * 0.08, 1.1 - i * 0.08, (b - a).Magnitude + 0.1), CFrame.lookAt(c, b), Color3.fromRGB(128, 104, 76), M.Wood)
	end
	local top = base + lean * h
	ball(m, "PalmCrown", 1.6, CFrame.new(top), Color3.fromRGB(90, 110, 50), M.Grass)
	for k = 0, 7 do
		local a = k * math.pi / 4 + rng:NextNumber(-0.2, 0.2)
		local dir = V(math.cos(a), 0, math.sin(a))
		local tip = top + dir * 5.5 + V(0, -2.2, 0)
		local mid = top + dir * 2.8 + V(0, 0.6, 0)
		for _, seg in ipairs({ { top, mid }, { mid, tip } }) do
			local c = (seg[1] + seg[2]) / 2
			P(m, "PalmFrond", V(1.6, 0.12, (seg[2] - seg[1]).Magnitude + 0.2), CFrame.lookAt(c, seg[2]), LEAF, M.Grass, { nc = true })
		end
	end
	return m
end
-- a clipped ball tree in a stone planter
function HT.topiary(parent, x, z, rng, y)
	y = y or G
	local m = HK.model(parent, "Topiary")
	box(m, "Planter", x - 1.4, y, z - 1.4, x + 1.4, y + 2, z + 1.4, STONE, M.Limestone)
	box(m, "PlanterSoil", x - 1.1, y + 2, z - 1.1, x + 1.1, y + 2.05, z + 1.1, Color3.fromRGB(70, 50, 36), M.Ground, { nc = true })
	HL.vcyl(m, "TopiaryStem", 2.4, 0.3, CFrame.new(x, y + 2, z), Color3.fromRGB(100, 80, 60), M.Wood)
	ball(m, "TopiaryBall", 2.8 + rng:NextNumber() * 0.4, CFrame.new(x, y + 5.2, z), HEDGE, M.Grass)
	return m
end

function HT.init(L) HK, HL, PB, VS, KH = L.HK, L.HL, L.PB, L.VS, L.KH; P = HK.P; HS = HT.HS end

-- the pool (terrain water) in local coords
HT.POOL = { 36, 60, -40, 60 }

---------------------------------------------------------------------------------------------- site
function HT.site(house)
	local f = HK.model(house, "Site")
	local rng = Random.new(4545)
	------------------------------------------------ forecourt with a fountain, gate, name wall
	local fc = HK.model(f, "Forecourt")
	box(fc, "ForecourtPaving", -75.6, G - 0.3, 22, -40.6, G + 0.04, 108, PAVE, M.Limestone)
	for _, r in ipairs({ { -75.6, -40.6, 22, 23 }, { -75.6, -40.6, 107, 108 }, { -41.6, -40.6, 23, 107 } }) do
		box(fc, "ForecourtBand", r[1], G + 0.04, r[3], r[2], G + 0.07, r[4], DARK, M.Slate, { nc = true })
	end
	HL.fountain(fc, CFrame.new(-60, G + 0.04, 65), 5, "HT_Fountain")
	for _, z in ipairs({ 56.4, 73.6 }) do
		box(fc, "GatePier", -77.2, G - 1, z - 1.1, -75, G + 6.5, z + 1.1, STONEW, M.Limestone)
		box(fc, "GatePierCap", -77.5, G + 6.5, z - 1.4, -74.7, G + 7, z + 1.4, STONE, M.Limestone)
		HL.lantern(fc, CFrame.new(-76.1, G + 7, z), 2)
	end
	box(fc, "NameWall", -77.4, G - 0.5, 76, -76.2, G + 3.4, 94, STONEW, M.Limestone)
	box(fc, "NameWallCap", -77.6, G + 3.4, 75.8, -76, G + 3.7, 94.2, STONE, M.Limestone)
	local plate = box(fc, "NamePlate", -77.6, G + 0.6, 77, -77.4, G + 3, 93, NAVY, M.SmoothPlastic)
	label(plate, Enum.NormalId.Left, "THE HIGHCREST", GOLD)
	-- porte-cochere over the front doors
	local pc = HK.model(fc, "PorteCochere")
	for _, z in ipairs({ 56.5, 73.5 }) do
		box(pc, "CanopyColumnBase", -54.4, G + 0.04, z - 1.4, -51.6, G + 1, z + 1.4, STONE, M.Limestone)
		HL.vcyl(pc, "CanopyColumn", 11, 1.8, CFrame.new(-53, G + 1, z), STONEW, M.Limestone)
	end
	box(pc, "Canopy", -55.5, 12, 54, -40.5, 13, 76, STONEW, M.Limestone)
	box(pc, "CanopyFascia", -55.7, 12.6, 53.8, -40.5, 13.4, 76.2, BRONZE, M.Metal)
	for _, z in ipairs({ 59, 65, 71 }) do
		box(pc, "CanopyLight", -49, 11.85, z - 0.5, -48, 12, z + 0.5, Color3.fromRGB(255, 236, 200), M.Neon, { nc = true })
	end
	local cs = box(pc, "CanopySign", -55.8, 12.2, 58, -55.7, 13.2, 72, NAVY, M.SmoothPlastic, { nc = true })
	label(cs, Enum.NormalId.Left, "THE HIGHCREST HOTEL", GOLD)
	-- guests' cars on the west side of the forecourt, clear of the loop round the fountain
	for _, q in ipairs({ { 30, "Okami" }, { 39, "Solace" }, { 91, "Highland" }, { 100, "NimbusExecutive" } }) do
		HK.displayCar(fc, CFrame.new(-69, G + 0.04, q[1]) * CFrame.Angles(0, math.rad(90), 0), q[2])
	end
	------------------------------------------------ paths: between the lobby and the spa, to the funicular, to the spa
	box(f, "GardenPath", -40.6, G - 0.3, 10.6, 24.4, G + 0.04, 25.4, PAVE, M.Limestone)
	box(f, "FunicularPath", -40.6, G - 0.3, 104.6, -4, G + 0.04, 126.6, PAVE, M.Limestone)
	for _, x in ipairs({ -30, -10, 10 }) do HT.topiary(f, x, 18, rng) end
	------------------------------------------------ pool deck, pool, cabanas, pool bar
	local pd = HK.model(f, "PoolDeck")
	local P0 = HT.POOL
	for _, r in ipairs({ { 24.6, P0[1] - 1, -100, 112 }, { P0[2] + 1, 69.4, -100, 112 }, { P0[1] - 1, P0[2] + 1, -100, P0[3] - 1 }, { P0[1] - 1, P0[2] + 1, P0[4] + 1, 112 } }) do
		box(pd, "PoolDeckStone", r[1], G - 0.3, r[3], r[2], G + 0.04, r[4], PAVE, M.Limestone)
	end
	for _, r in ipairs({ { P0[1] - 1, P0[1], P0[3] - 1, P0[4] + 1 }, { P0[2], P0[2] + 1, P0[3] - 1, P0[4] + 1 }, { P0[1], P0[2], P0[3] - 1, P0[3] }, { P0[1], P0[2], P0[4], P0[4] + 1 } }) do
		box(pd, "PoolCoping", r[1], G - 0.3, r[3], r[2], G + 0.1, r[4], WHITE, M.Marble)
	end
	box(pd, "PoolTileWall", P0[1], -5.2, P0[3], P0[1] + 0.3, G - 0.3, P0[4], Color3.fromRGB(70, 150, 170), M.Glass, { nc = true })
	box(pd, "PoolTileWall", P0[2] - 0.3, -5.2, P0[3], P0[2], G - 0.3, P0[4], Color3.fromRGB(70, 150, 170), M.Glass, { nc = true })
	for i = 0, 3 do
		box(pd, "PoolStep", P0[1] + 4, -5.2, P0[3] + i * 2.4, P0[2] - 4, -1.4 - i * 1.2, P0[3] + (i + 1) * 2.4, WHITE, M.Marble)
	end
	for _, x in ipairs({ 46.6, 49.4 }) do box(pd, "LadderRail", x - 0.1, -3, P0[4] - 0.6, x + 0.1, G + 2.6, P0[4] - 0.4, Color3.fromRGB(200, 200, 205), M.Metal, { nc = true }) end
	for y = -2.4, -0.4, 1 do box(pd, "LadderRung", 46.6, y, P0[4] - 0.6, 49.4, y + 0.15, P0[4] - 0.4, Color3.fromRGB(200, 200, 205), M.Metal, { nc = true }) end
	for z = -34, 52, 9 do
		HL.lounger(pd, at(29.6, G + 0.04, z, "+x"), WHITE)
		HL.lounger(pd, at(65.4, G + 0.04, z, "-x"), WHITE)
	end
	for z = -29.5, 48, 18 do
		HL.parasol(pd, CFrame.new(29.6, G + 0.04, z), NAVY)
		HL.parasol(pd, CFrame.new(65.4, G + 0.04, z), NAVY)
	end
	for i, cx in ipairs({ 34, 48, 62 }) do
		local cb = HK.model(pd, "Cabana")
		for _, q in ipairs({ { -4, -96 }, { 4, -96 }, { -4, -86 }, { 4, -86 } }) do HL.vcyl(cb, "CabanaPost", 9, 0.5, CFrame.new(cx + q[1], G + 0.04, q[2]), WHITE, M.Wood) end
		box(cb, "CabanaRoof", cx - 4.6, G + 9, -96.6, cx + 4.6, G + 9.4, -85.4, WHITE, M.Fabric)
		box(cb, "CabanaValance", cx - 4.7, G + 8.2, -85.6, cx + 4.7, G + 9, -85.4, NAVY, M.Fabric, { nc = true })
		box(cb, "CabanaCurtain", cx - 4.4, G + 1, -96.4, cx + 4.4, G + 8.9, -96.2, WHITE, M.Fabric, { t = 0.15 })
		box(cb, "DaybedBase", cx - 3.4, G + 0.04, -95.6, cx + 3.4, G + 1.4, -89.6, TEAK, M.Wood)
		box(cb, "DaybedCushion", cx - 3.2, G + 1.4, -95.4, cx + 3.2, G + 2, -89.8, WHITE, M.Fabric)
		for _, x in ipairs({ -2, 0, 2 }) do box(cb, "DaybedPillow", cx + x - 0.8, G + 2, -95.3, cx + x + 0.8, G + 3, -94.7, i == 2 and BLUSH or NAVY, M.Fabric, { nc = true }) end
	end
	local pb = HK.model(pd, "PoolBar")
	box(pb, "PoolBarCounter", 40, G + 0.04, 80, 56, G + 3.6, 83, TEAK, M.Wood)
	box(pb, "PoolBarTop", 39.8, G + 3.6, 79.8, 56.2, G + 3.85, 83.2, MARBLE, M.Marble)
	box(pb, "PoolBarBack", 40, G + 0.04, 92, 56, G + 5, 94, TEAK, M.Wood)
	for x = 41, 55, 2 do
		HL.vcyl(pb, "Bottle", 1, 0.35, CFrame.new(x, G + 5, 93), Color3.fromRGB(rng:NextInteger(60, 200), rng:NextInteger(60, 160), rng:NextInteger(40, 120)), M.Glass, { nc = true })
	end
	for _, q in ipairs({ { 39.6, 79.6 }, { 56.4, 79.6 }, { 39.6, 94.4 }, { 56.4, 94.4 } }) do HL.vcyl(pb, "PoolBarPost", 9.5, 0.6, CFrame.new(q[1], G + 0.04, q[2]), TEAK, M.Wood) end
	box(pb, "PoolBarRoof", 38, G + 9.5, 78, 58, G + 10.2, 96, Color3.fromRGB(196, 170, 120), M.Fabric)
	for x = 42, 54, 4 do HL.barStool(pb, at(x, G + 0.04, 77.6, "+z"), NAVY) end
	------------------------------------------------ hedges round the plot, palms
	local hg = HK.model(f, "Hedges")
	for _, r in ipairs({ { -76.4, -74.8, -128, 55 }, { -76.4, -74.8, 94.6, 128 }, { -76.4, 71, -128.4, -126.8 }, { -4, 71, 126.8, 128.4 }, { 69.4, 71, -126.8, 126.8 } }) do
		box(hg, "Hedge", r[1], G, r[3], r[2], G + 2.6, r[4], HEDGE, M.Grass)
	end
	local tr = HK.model(f, "Palms")
	for _, q in ipairs({ { -70, 10 }, { -70, 118 }, { -46, 118 }, { -46, 10 }, { -66, -40 }, { -66, -90 }, { -50, -118 } }) do
		HT.palm(tr, V(q[1], 0, q[2]), 16 + rng:NextNumber() * 5, rng)
	end
	-- palms on the deck stand in round stone planters
	for _, q in ipairs({ { 28, -110 }, { 66, -110 }, { 28, 104 }, { 66, 104 }, { 66, 72 }, { 66, -54 } }) do
		HL.vcyl(tr, "PalmPlanter", 1.6, 3.4, CFrame.new(q[1], G + 0.04, q[2]), STONE, M.Limestone)
		HT.palm(tr, V(q[1], 2.04, q[2]), 15 + rng:NextNumber() * 4, rng)
	end
	return f
end

---------------------------------------------------------------------------------------------- buildings
function HT.shell(house)
	local f = HK.model(house, "House")
	local y0 = F - 0.4
	------------------------------------------------ lobby building x -40..24, z 26..104
	local H1 = WT - y0
	box(f, "Plinth", -40.6, G - 1.5, 25.4, 24.6, F - 0.4, 104.6, STONE, M.Limestone)
	box(f, "Floor", -40, F - 0.4, 26, 24, F, 104, MARBLE, M.Marble)
	W(f, { name = "OuterWall", axis = "z", line = -40, a = 25.5, b = 104.5, y0 = y0, h = H1, floor = F, out = -1,
		wins = { { 36, 6, 1.5, 11 }, { 48, 6, 1.5, 11 }, { 82, 6, 1.5, 11 }, { 94, 6, 1.5, 11 } },
		doors = { { 61, 69, 9.6, 1, { double = true, glass = true, mode = "Auto", color = BRONZE } } }, doorName = "LobbyDoor" })
	W(f, { name = "OuterWall", axis = "x", line = 26, a = -40.5, b = 24.5, y0 = y0, h = H1, floor = F, out = -1,
		wins = { { -6, 6, 1.5, 11 }, { 14, 3, 7, 3 } } })
	W(f, { name = "OuterWall", axis = "x", line = 104, a = -40.5, b = 24.5, y0 = y0, h = H1, floor = F, out = 1,
		wins = { { -30, 6, 4, 8.5 }, { -14, 6, 4, 8.5 }, { -2, 4, 4, 8.5 }, { 14, 6, 5, 7.5 } } })
	W(f, { name = "OuterWall", axis = "z", line = 24, a = 25.5, b = 104.5, y0 = y0, h = H1, floor = F, out = 1,
		wins = { { 33, 3, 7, 3 }, { 98, 4, 4, 8 } },
		doors = { { 49, 57, 9.6, -1, { double = true, glass = true, mode = "Auto", color = BRONZE } }, { 81, 89, 9.6, -1, { double = true, glass = true, mode = "Auto", color = BRONZE } } }, doorName = "PoolDoor" })
	local hI = WT - 0.4 - y0
	W(f, { name = "Partition", axis = "z", line = 4, a = 26.5, b = 103.5, y0 = y0, h = hI, floor = F,
		doors = { { 30.5, 35, 8.2, 1, { color = WALNUT } } }, doorName = "PowderDoor",
		openings = { { 46, 58, 10 }, { 74, 94, 10 } } }, CREAM, M.Plaster)
	W(f, { name = "Partition", axis = "x", line = 40, a = 4.5, b = 23.5, y0 = y0, h = hI, floor = F }, CREAM, M.Plaster)
	W(f, { name = "Partition", axis = "x", line = 64, a = 4.5, b = 23.5, y0 = y0, h = hI, floor = F }, CREAM, M.Plaster)
	box(f, "Ceiling", -39.5, WT - 0.4, 26.5, 23.5, WT, 103.5, CREAM, M.Plaster)
	for x = -34, 0, 8.5 do box(f, "CeilingCoffer", x - 0.3, WT - 1.0, 27, x + 0.3, WT - 0.4, 103, GOLD, M.Metal, { nc = true }) end
	box(f, "Roof", -42, WT, 24, 26, WT + 1, 106, Color3.fromRGB(190, 184, 172), M.Concrete)
	for _, r in ipairs({ { -42, 26, 24, 25 }, { -42, 26, 105, 106 }, { -42, -41, 25, 105 }, { 25, 26, 25, 105 } }) do
		box(f, "Parapet", r[1], WT + 1, r[3], r[2], WT + 2.6, r[4], STONEW, M.Limestone)
	end
	for _, r in ipairs({ { -42.3, 26.3, 23.7, 24 }, { -42.3, 26.3, 106, 106.3 }, { -42.3, -42, 24, 106 }, { 26, 26.3, 24, 106 } }) do
		box(f, "CorniceBand", r[1], WT - 0.6, r[3], r[2], WT + 0.2, r[4], BRONZE, M.Metal)
	end
	local ps = box(f, "ParapetSign", -42.2, WT + 1.1, 50, -42, WT + 2.5, 80, NAVY, M.SmoothPlastic, { nc = true })
	label(ps, Enum.NormalId.Left, "THE HIGHCREST", GOLD)
	box(f, "FrontStep", -42.6, G + 0.04, 58, -40.6, F - 0.44, 72, STONE, M.Limestone)
	box(f, "DoorStep", 24.6, G + 0.04, 46, 26.6, F - 0.44, 92, STONE, M.Limestone)
	------------------------------------------------ spa x -40..24, z -100..10
	local H2 = WS - y0
	box(f, "Plinth", -40.6, G - 1.5, -100.6, 24.6, F - 0.4, 10.6, STONE, M.Limestone)
	box(f, "Floor", -40, F - 0.4, -100, 24, F, 10, Color3.fromRGB(226, 220, 208), M.Limestone)
	W(f, { name = "SpaWall", axis = "x", line = 10, a = -40.5, b = 24.5, y0 = y0, h = H2, floor = F, out = 1,
		wins = { { -18, 6, 3, 6 }, { 6, 4, 3, 6 }, { 18, 4, 3, 6 } },
		doors = { { -32, -25, 8.6, -1, { double = true, glass = true, mode = "Auto", color = BRONZE } } }, doorName = "SpaDoor" })
	W(f, { name = "SpaWall", axis = "x", line = -100, a = -40.5, b = 24.5, y0 = y0, h = H2, floor = F, out = -1,
		wins = { { -30, 6, 3, 6 }, { -18, 6, 3, 6 }, { 6, 4, 6, 3 } } })
	W(f, { name = "SpaWall", axis = "z", line = -40, a = -99.5, b = 9.5, y0 = y0, h = H2, floor = F, out = -1,
		wins = { { -88, 6, 3, 6 }, { -64, 6, 3, 6 }, { -22, 4, 3, 6 } } })
	W(f, { name = "SpaWall", axis = "z", line = 24, a = -99.5, b = 9.5, y0 = y0, h = H2, floor = F, out = 1,
		wins = { { -5, 6, 3, 6 }, { -35, 6, 3, 6 }, { -88, 4, 6, 3 } } })
	local hS = WS - 0.4 - y0
	W(f, { name = "Partition", axis = "z", line = -10, a = -99.5, b = 9.5, y0 = y0, h = hS, floor = F,
		doors = { { -6.5, -2, 8.2, 1, { color = WALNUT } }, { -32.5, -28, 8.2, 1, { color = WALNUT } }, { -64.5, -60, 8.2, 1, { color = WALNUT, glass = true } }, { -91.5, -87, 8.2, 1, { color = WALNUT } } }, doorName = "SpaRoomDoor" }, CREAM, M.Plaster)
	W(f, { name = "Partition", axis = "x", line = -40, a = -39.5, b = -10.5, y0 = y0, h = hS, floor = F, openings = { { -34, -16, 9 } } }, CREAM, M.Plaster)
	for _, z in ipairs({ -20, -50, -75 }) do W(f, { name = "Partition", axis = "x", line = z, a = -9.5, b = 23.5, y0 = y0, h = hS, floor = F }, CREAM, M.Plaster) end
	box(f, "Ceiling", -39.5, WS - 0.4, -99.5, 23.5, WS, 9.5, CREAM, M.Plaster)
	box(f, "Roof", -42, WS, -102, 26, WS + 1, 12, Color3.fromRGB(190, 184, 172), M.Concrete)
	for _, r in ipairs({ { -42, 26, -102, -101 }, { -42, 26, 11, 12 }, { -42, -41, -101, 11 }, { 25, 26, -101, 11 } }) do
		box(f, "Parapet", r[1], WS + 1, r[3], r[2], WS + 2.4, r[4], STONEW, M.Limestone)
	end
	for _, r in ipairs({ { -42.3, 26.3, -102.3, -102 }, { -42.3, 26.3, 12, 12.3 }, { -42.3, -42, -102, 12 }, { 26, 26.3, -102, 12 } }) do
		box(f, "CorniceBand", r[1], WS - 0.6, r[3], r[2], WS + 0.2, r[4], BRONZE, M.Metal)
	end
	local ss = box(f, "SpaSign", -20, WS - 3, 10.6, 0, WS - 1, 10.8, NAVY, M.SmoothPlastic, { nc = true })
	label(ss, Enum.NormalId.Back, "THE SPA", GOLD)
	box(f, "SpaStep", -34, G + 0.04, 10.6, -23, F - 0.44, 12.4, STONE, M.Limestone)
	return f
end

function HT.rooms(house)
	local R = HK.model(house, "Rooms")
	local CU, CS = WT - 0.4, WS - 0.4
	local rng = Random.new(77)
	------------------------------------------------ grand lobby x -39.5..3.5, z 26.5..103.5
	do
		local m, g = HK.model(R, "Lobby"), "HT_Lobby"
		box(m, "ReceptionDesk", -32, F, 26.5, -12, F + 3.8, 30, WALNUT, M.Wood)
		box(m, "ReceptionTop", -32.2, F + 3.8, 26.5, -11.8, F + 4.05, 30.2, MARBLE, M.Marble)
		box(m, "ReceptionInlay", -32.05, F + 0.6, 30, -11.95, F + 0.9, 30.05, GOLD, M.Metal, { nc = true })
		local lg = box(m, "LogoPanel", -28, F + 6, 26.5, -16, F + 10, 26.7, NAVY, M.SmoothPlastic)
		label(lg, Enum.NormalId.Back, "THE HIGHCREST", GOLD)
		HL.tableLamp(m, at(-30, F + 4.05, 28.2, "+z"), g, 1.6)
		HL.tableLamp(m, at(-14, F + 4.05, 28.2, "+z"), g, 1.6)
		HL.rug(m, at(-28, F, 94, "-z"), 15, 10, Color3.fromRGB(196, 184, 160), NAVY)
		HL.sofa(m, at(-28, F, 101.6, "-z"), 9, EMERALD, GOLD)
		HL.armchair(m, at(-19.4, F, 93, "-x"), BLUSH, GOLD)
		HL.coffeeTable(m, at(-28, F, 94, "-z"), 5, 3)
		HL.rug(m, at(-5, F, 94, "-z"), 12, 10, Color3.fromRGB(196, 184, 160), NAVY)
		HL.sofa(m, at(-5, F, 101.6, "-z"), 8, NAVY, GOLD)
		HL.coffeeTable(m, at(-5, F, 94, "-z"), 4, 3)
		for _, z in ipairs({ 42, 65, 88 }) do HL.chandelier(m, g, -18, CU, z, z == 65 and 4.2 or 3, 3) end
		HL.plant(m, at(2.3, F, 27.7, "-x"), 6)
		HL.plant(m, at(-38.3, F, 27.7, "+x"), 6)
		HL.plant(m, at(-38.3, F, 74, "+x"), 5)
		HL.console(m, at(2.6, F, 66, "-x"), 6, WALNUT)
		PB.mirror(m, at(3.38, F + 7.5, 66, "-x"), 5, 4)
		HL.art(m, at(-39.38, F + 7, 41, "+x"), 4, 5, 4501)
		HL.art(m, at(-39.38, F + 7, 88, "+x"), 4, 5, 4502)
		local tl = HK.model(m, "LuggageTrolley")
		box(tl, "TrolleyBase", -39.5, F + 0.4, 46.5, -36.5, F + 0.7, 51.5, GOLD, M.Metal)
		for _, z in ipairs({ 46.7, 51.3 }) do box(tl, "TrolleyPost", -38.2, F + 0.7, z - 0.1, -37.8, F + 6, z + 0.1, GOLD, M.Metal) end
		box(tl, "TrolleyBar", -38.2, F + 5.8, 46.6, -37.8, F + 6.2, 51.4, GOLD, M.Metal)
		box(tl, "Suitcase", -39.3, F + 0.7, 47, -36.9, F + 3, 49, NAVY, M.Leather)
		box(tl, "Suitcase", -39.1, F + 0.7, 49.4, -37.1, F + 2.2, 51, Color3.fromRGB(150, 110, 70), M.Leather)
		for _, z in ipairs({ 47, 51 }) do
			local wh = P(tl, "TrolleyWheel", V(0.3, 0.6, 0.6), CFrame.new(-38, F + 0.3, z), DARK, M.Rubber)
			wh.Shape = Enum.PartType.Cylinder
		end
		sw(m, g, -39.44, F + 4.5, 58.5, "+x", "Lobby lights")
	end
	------------------------------------------------ bar lounge x 4.5..23.5, z 64.5..103.5
	do
		local m, g = HK.model(R, "Bar"), "HT_Bar"
		box(m, "BarCounter", 4.5, F, 99.6, 23.5, F + 3.8, 103.5, WALNUT, M.Wood)
		box(m, "BarTop", 4.5, F + 3.8, 99.4, 23.5, F + 4.05, 103.5, Color3.fromRGB(40, 40, 44), M.Marble)
		box(m, "BarFootRail", 4.5, F + 0.6, 99.3, 23.5, F + 0.85, 99.55, GOLD, M.Metal, { nc = true })
		for x = 7.5, 19.5, 1.5 do
			HL.vcyl(m, "Bottle", 1.1, 0.35, CFrame.new(x, F + 4.05, 102.6), Color3.fromRGB(rng:NextInteger(60, 200), rng:NextInteger(60, 160), rng:NextInteger(40, 120)), M.Glass, { nc = true })
		end
		for _, x in ipairs({ 10, 18 }) do HL.barStool(m, at(x, F, 98.6, "+z"), EMERALD) end
		HL.piano(m, at(17, F, 72, "-z"))
		HL.chandelier(m, g, 14, CU, 84, 2.6, 2.4)
		HL.art(m, at(23.38, F + 7, 72, "-x"), 3, 4, 4503)
		sw(m, g, 4.56, F + 4.5, 95.5, "+x", "Bar lights")
	end
	------------------------------------------------ pool lounge x 4.5..23.5, z 40.5..63.5
	do
		local m, g = HK.model(R, "PoolLounge"), "HT_PoolLounge"
		HL.sofa(m, at(14, F, 42.4, "+z"), 8, WHITE, NAVY)
		HL.armchair(m, at(14, F, 61.6, "-z"), BLUSH, NAVY)
		HK.ceilingLight(m, g, 14, CU, 52, 16)
		sw(m, g, 4.56, F + 4.5, 61, "+x", "Lights")
	end
	------------------------------------------------ powder room x 4.5..23.5, z 26.5..39.5
	do
		local m, g = HK.model(R, "Powder"), "HT_Powder"
		HL.vanity(m, at(16, F, 27.6, "+z"), 7, g, true, WALNUT)
		PB.mirror(m, at(16, F + 6.2, 26.62, "+z"), 6, 3)
		PB.wallToilet(m, at(23.1, F, 38.4, "-x"))
		HL.towelRail(m, at(23.38, F + 4, 30.5, "-x"))
		HK.ceilingLight(m, g, 14, CU, 33, 12)
		sw(m, g, 4.56, F + 4.5, 37.5, "+x", "Lights")
	end
	------------------------------------------------ spa reception x -39.5..-10.5, z -39.5..9.5
	do
		local m, g = HK.model(R, "SpaReception"), "HT_SpaRec"
		box(m, "SpaDesk", -39.5, F, -22, -36, F + 3.6, -8, OAK, M.Wood)
		box(m, "SpaDeskTop", -39.5, F + 3.6, -22.2, -35.8, F + 3.85, -7.8, MARBLE, M.Marble)
		HL.sofa(m, at(-12.4, F, -17, "-x"), 8, Color3.fromRGB(226, 216, 200), EMERALD)
		HL.rug(m, at(-18, F, -17, "-x"), 8, 6, Color3.fromRGB(214, 204, 186), EMERALD)
		HL.plant(m, at(-38, F, 8, "+x"), 6)
		HL.plant(m, at(-12, F, 8, "-x"), 6)
		HL.art(m, at(-39.38, F + 6.5, 2, "+x"), 4, 3, 4504)
		HK.ceilingLight(m, g, -25, CS, -15, 18)
		sw(m, g, -22.5, F + 4.5, 9.44, "-z", "Lights")
	end
	------------------------------------------------ relaxation lounge x -39.5..-10.5, z -99.5..-40.5
	do
		local m, g = HK.model(R, "RelaxLounge"), "HT_Relax"
		for _, z in ipairs({ -94, -86, -78, -70, -62, -54 }) do HL.lounger(m, at(-36.3, F, z, "+x"), Color3.fromRGB(226, 216, 200)) end
		HL.plant(m, at(-12, F, -98, "-x"), 5)
		HL.plant(m, at(-12, F, -42.2, "-x"), 5)
		HK.ceilingLight(m, g, -25, CS, -70, 18)
		sw(m, g, -10.56, F + 4.5, -45, "-x", "Lights")
	end
	------------------------------------------------ treatment rooms
	for i, zr in ipairs({ { -19.5, 9.5 }, { -49.5, -20.5 } }) do
		local m, g = HK.model(R, "Treatment" .. i), "HT_Treat" .. i
		local zc = (zr[1] + zr[2]) / 2
		local tb = HK.model(m, "MassageTable")
		for _, q in ipairs({ { 4.5, zc - 1.2 }, { 4.5, zc + 1.2 }, { 10.5, zc - 1.2 }, { 10.5, zc + 1.2 } }) do box(tb, "TableLeg", q[1] - 0.2, F, q[2] - 0.2, q[1] + 0.2, F + 2.4, q[2] + 0.2, OAK, M.Wood) end
		box(tb, "TableTop", 4, F + 2.4, zc - 1.6, 11, F + 3, zc + 1.6, WHITE, M.Fabric)
		box(tb, "Towel", 9, F + 3, zc - 1.4, 10.6, F + 3.25, zc + 1.4, BLUSH, M.Fabric, { nc = true })
		box(m, "Cabinet", 20.5, F, zc - 4, 23.5, F + 3.2, zc + 4, OAK, M.Wood)
		for k = 0, 2 do HL.vcyl(m, "Candle", 0.6, 0.4, CFrame.new(22, F + 3.2, zc - 2 + k * 2), Color3.fromRGB(250, 244, 230), M.SmoothPlastic, { nc = true }) end
		HL.plant(m, at(22.3, F, zr[1] + 1.2, "-x"), 4)
		HK.ceilingLight(m, g, 8, CS, zc, 12)
		sw(m, g, -9.44, F + 4.5, i == 1 and -8 or -34, "+x", "Lights")
	end
	------------------------------------------------ sauna x -9.5..23.5, z -74.5..-50.5
	do
		local m, g = HK.model(R, "Sauna"), "HT_Sauna"
		local pine = Color3.fromRGB(206, 164, 112)
		box(m, "SaunaBench", 16, F, -74.5, 23.5, F + 1.6, -50.5, pine, M.WoodPlanks)
		box(m, "SaunaBenchHigh", 20, F + 1.6, -74.5, 23.5, F + 3.2, -50.5, pine, M.WoodPlanks)
		box(m, "SaunaStove", 0, F, -74.5, 3.5, F + 3, -71, Color3.fromRGB(40, 40, 44), M.Metal)
		box(m, "SaunaStones", 0.3, F + 3, -74.2, 3.2, F + 3.6, -71.3, Color3.fromRGB(110, 104, 98), M.Slate)
		box(m, "SaunaBucket", 14.4, F, -52.4, 15.6, F + 1, -51.2, OAK, M.Wood)
		HK.ceilingLight(m, g, 10, CS, -62, 12, Color3.fromRGB(255, 190, 120))
		sw(m, g, -9.44, F + 4.5, -58, "+x", "Lights")
	end
	------------------------------------------------ changing room x -9.5..23.5, z -99.5..-75.5
	do
		local m, g = HK.model(R, "Changing"), "HT_Changing"
		PB.lockers(m, at(7, F, -98.8, "+z"), 16, NAVY)
		HL.bench(m, at(22.4, F, -88, "-x"), 10, OAK)
		PB.mirror(m, at(7, F + 6, -75.62, "-z"), 6, 3)
		HK.ceilingLight(m, g, 7, CS, -88, 14)
		sw(m, g, -9.44, F + 4.5, -85, "+x", "Lights")
	end
	return R
end

---------------------------------------------------------------------------------------------- build
function HT.buildV2(hs)
	HT.HS = hs
	local P0 = HT.POOL
	return hs.moveOld(HT, {
		name = "HighcrestHotel", oldC = V(0, 0, 0), spot = HT.SPOT,
		pads = { { -76.4, 71.4, -128.4, 128.4 } },
		drive = { road = "Rich_GolfRoad", pts = { V(1668, 0, -10), V(1700, 0, -10), V(1730, 0, -10), V(1744.4, 0, -10) }, w = 12, depth = 2.3 },
		style = { color = Color3.fromRGB(196, 184, 164), mat = M.Cobblestone, kerb = STONE, kerbMat = M.Limestone, noKerbEnd = 0 },
		pools = { { P0[1], P0[2], P0[3], P0[4], -5, -0.6 } },
		fix = function(house)
			for _, p in ipairs(house:GetDescendants()) do if p:IsA("BasePart") and p.Name == "WinSill" then p.CFrame = p.CFrame + V(0, 0.03, 0) end end
			-- the bar's piano is played standing (no bench: it left a sliver of floor nobody could reach)
			for _, pn in ipairs(house:GetDescendants()) do
				if pn:IsA("Model") and pn.Name == "Piano" then for _, c in ipairs(pn:GetDescendants()) do if c.Name == "Bench" or c.Name == "BenchPad" or c.Name == "BenchLeg" or c.Name == "Seat" then c:Destroy() end end end
			end
		end,
		init = function(L) HT.init(L) end,
	})
end

return HT
