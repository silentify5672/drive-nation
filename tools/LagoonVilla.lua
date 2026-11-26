-- Lagoon Villa (round 43c): a tropical villa north of Magnolia, LOCAL coordinates (plot centre = origin, pad level 0,
-- local +x = the gate and the main road). Three white-walled pavilions under steep thatched hip roofs - a great house
-- (living, dining, kitchen) and two bedroom pavilions with their own bathrooms - joined by a teak deck and a boardwalk
-- round a lagoon pool with a rock waterfall, a sandy beach with loungers, and palms. Rooms laid out for a 3.5-stud walker.
local LG = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, KH, HS, P
LG.NAME = "LagoonVilla"
LG.SPOT = { x = 1358, y = 11, z = 655, rot = 0 }
local G, F = 0, 0.8
local WT = 11 -- great house wall top
local WP = 10.4 -- pavilion wall top

local PLASTER = Color3.fromRGB(244, 238, 226)
local TEAK = Color3.fromRGB(146, 96, 58)
local DARK = Color3.fromRGB(78, 56, 40)
local THATCH = Color3.fromRGB(190, 156, 98)
local THATCH2 = Color3.fromRGB(160, 128, 78)
local CORAL = Color3.fromRGB(226, 216, 192)
local SAND = Color3.fromRGB(232, 214, 172)
local LINEN = Color3.fromRGB(238, 232, 218)
local TURQ = Color3.fromRGB(46, 160, 160)
local LEAF = Color3.fromRGB(70, 130, 64)
local BAMBOO = Color3.fromRGB(196, 168, 108)
local ROCK = Color3.fromRGB(116, 112, 104)
local TOP = Color3.fromRGB(236, 232, 222)
local LIGHT = Color3.fromRGB(255, 214, 160)
local GLASS = Color3.fromRGB(176, 214, 226)

local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function W(f, sp, color, mat) sp.color = color or PLASTER; sp.mat = mat or M.Plaster; return VS.wall(f, sp) end
local function rod(parent, name, a, b, d, color, mat, o)
	local p = P(parent, name, V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), color, mat, o)
	p.Shape = Enum.PartType.Cylinder
	return p
end
local function ball(parent, name, d, cf, color, mat, o)
	local p = P(parent, name, V(d, d, d), cf, color, mat, o)
	p.Shape = Enum.PartType.Ball
	return p
end

function LG.init(L) HK, HL, PB, VS, KH = L.HK, L.HL, L.PB, L.VS, L.KH; P = HK.P; HS = LG.HS end

-- thatched hip roof over the eave rectangle, ridge along the longer side
local function hip(parent, x0, x1, z0, z1, ye, ry)
	local tri = function(a, b, c) HS.tri3(parent, a, b, c, 0.9, THATCH, M.Grass, "Thatch") end
	local hx, hz = (x1 - x0) / 2, (z1 - z0) / 2
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local A, B, C, D = V(x0, ye, z0), V(x1, ye, z0), V(x1, ye, z1), V(x0, ye, z1)
	if hx >= hz then
		local r1, r2 = V(x0 + hz, ry, cz), V(x1 - hz, ry, cz)
		tri(A, B, r2); tri(D, C, r2); tri(A, D, r1); tri(B, C, r2)
		if hx - hz > 0.05 then tri(A, r2, r1); tri(D, r2, r1) end
		if hx - hz > 0.05 then box(parent, "RidgeCap", r1.X - 0.4, ry - 0.3, cz - 0.5, r2.X + 0.4, ry + 0.4, cz + 0.5, THATCH2, M.Grass) end
	else
		local r1, r2 = V(cx, ry, z0 + hx), V(cx, ry, z1 - hx)
		tri(A, D, r2); tri(B, C, r2); tri(A, B, r1); tri(D, C, r2)
		if hz - hx > 0.05 then tri(A, r2, r1); tri(B, r2, r1) end
		if hz - hx > 0.05 then box(parent, "RidgeCap", cx - 0.5, ry - 0.3, r1.Z - 0.4, cx + 0.5, ry + 0.4, r2.Z + 0.4, THATCH2, M.Grass) end
	end
	-- a finial on top
	ball(parent, "Finial", 1.1, CFrame.new(cx, ry + 0.5, cz), DARK, M.Wood)
end
-- dark timber posts at a pavilion's corners
local function posts(parent, x0, x1, z0, z1, top, deckZ, deckX)
	for _, x in ipairs({ x0, x1 }) do for _, z in ipairs({ z0, z1 }) do box(parent, "CornerPost", x - 0.75, ((deckZ and z == deckZ) or (deckX and x == deckX)) and F or G - 0.4, z - 0.75, x + 0.75, top, z + 0.75, DARK, M.Wood) end end
end
-- a timber ring on top of the walls
local function plate(parent, x0, x1, z0, z1, y)
	box(parent, "WallPlate", x0, y, z0, x1, y + 0.4, z0 + 1, DARK, M.Wood); box(parent, "WallPlate", x0, y, z1 - 1, x1, y + 0.4, z1, DARK, M.Wood)
	box(parent, "WallPlate", x0, y, z0 + 1, x0 + 1, y + 0.4, z1 - 1, DARK, M.Wood); box(parent, "WallPlate", x1 - 1, y, z0 + 1, x1, y + 0.4, z1 - 1, DARK, M.Wood)
end
function LG.palm(parent, p, h, rng)
	local m = HK.model(parent, "Palm")
	local lean = V(rng:NextNumber(-1.4, 1.4), 0, rng:NextNumber(-1.4, 1.4))
	local mid = p + V(0, h * 0.5, 0) + lean * 0.35
	local top = p + V(0, h, 0) + lean
	rod(m, "PalmTrunk", p + V(0, -0.3, 0), mid, 0.9, Color3.fromRGB(150, 124, 96), M.Wood)
	rod(m, "PalmTrunk", mid, top, 0.7, Color3.fromRGB(150, 124, 96), M.Wood)
	for k = 0, 9 do
		local a = k * 2 * math.pi / 10 + rng:NextNumber(-0.15, 0.15)
		local dir = V(math.cos(a), 0, math.sin(a))
		local tip = top + dir * 4.4 - V(0, 1.4 + rng:NextNumber(0, 0.8), 0)
		P(m, "PalmFrond", V(1.5, 0.08, (tip - top).Magnitude), CFrame.lookAt((top + tip) / 2, tip), LEAF:Lerp(Color3.fromRGB(116, 156, 70), rng:NextNumber(0, 1)), M.Grass, { nc = true })
	end
	ball(m, "PalmHeart", 1.0, CFrame.new(top), Color3.fromRGB(96, 110, 60), M.Grass, { nc = true })
	return m
end
local function shrub(parent, x, z, d, rng)
	local c = Color3.fromRGB(58, 118, 58):Lerp(Color3.fromRGB(96, 150, 70), rng:NextNumber(0, 1))
	ball(parent, "Shrub", d, CFrame.new(x, G + d * 0.32, z), c, M.Grass)
	if rng:NextNumber() < 0.5 then ball(parent, "Flower", 0.7, CFrame.new(x + d * 0.25, G + d * 0.62, z - d * 0.2), Color3.fromRGB(230, 90, 120), M.SmoothPlastic, { nc = true }) end
end

---------------------------------------------------------------------------------------------- site
-- plot x -40..40 (+x = gate), z -36..36
-- great house x -16..16, z -18..2; master pavilion x -37..-24, z -22..2; guest pavilion x 20..34, z 14..32
-- deck x -37..20, z 2..10; boardwalk x 14..20, z 10..24.5; lagoon x -24..14, z 10..30 (+ x -32..-24, z 16..30)
function LG.site(house)
	local f = HK.model(house, "Site")
	local rng = Random.new(707)
	------------------------------------------------ bamboo fence, stone gate pillars with lanterns
	local fc = HK.model(f, "Fence")
	local function fence(a, b)
		local d = b - a
		local n = math.max(1, math.floor(d.Magnitude / 4))
		for k = 0, n do local p = a + d * (k / n); HL.vcyl(fc, "FencePost", 4.2, 0.5, CFrame.new(p.X, G - 1, p.Z), BAMBOO, M.Wood) end
		for _, y in ipairs({ 1.0, 2.2 }) do rod(fc, "FenceRail", V(a.X, G + y, a.Z), V(b.X, G + y, b.Z), 0.3, BAMBOO, M.Wood) end
	end
	fence(V(40, 0, -36), V(40, 0, -8.4)); fence(V(40, 0, 8.4), V(40, 0, 36))
	fence(V(-40, 0, -36), V(40, 0, -36)); fence(V(-40, 0, 36), V(40, 0, 36)); fence(V(-40, 0, -36), V(-40, 0, 36))
	local gt = HK.model(f, "Gate")
	for _, z in ipairs({ -7.4, 7.4 }) do
		box(gt, "GatePillar", 39.2, G - 1, z - 0.9, 40.8, G + 5.4, z + 0.9, CORAL, M.Limestone)
		box(gt, "GateCap", 39.0, G + 5.4, z - 1.1, 41.0, G + 5.8, z + 1.1, DARK, M.Wood)
		HL.lantern(gt, at(40, G + 5.8, z, "+x"), 1.6)
	end
	------------------------------------------------ the court, a path to the front door, two cars
	box(f, "Court", 20.6, G - 0.25, -18, 39.2, G, 10, SAND, M.Pebble)
	box(f, "EntryPath", 16.5, G - 0.25, -11, 20.6, G, -5, CORAL, M.Limestone)
	box(f, "FrontStep", 16.5, G - 0.3, -10.6, 18.2, F - 0.4, -5.4, CORAL, M.Limestone)
	HK.displayCar(f, CFrame.new(28, G, -12) * CFrame.Angles(0, math.rad(90), 0), "Solace")
	HK.displayCar(f, CFrame.new(35, G, -12) * CFrame.Angles(0, math.rad(90), 0), "Highland")
	------------------------------------------------ teak deck along the lagoon, the boardwalk to the guest pavilion
	local dk = HK.model(f, "Deck")
	box(dk, "DeckFloor", -37.6, G - 0.4, 2.6, 19.4, F, 10, TEAK, M.WoodPlanks)
	box(dk, "DeckFloor", 14, G - 0.4, 10, 19.4, F, 24.5, TEAK, M.WoodPlanks)
	for _, q in ipairs({ { -37.3, 9.7 }, { 19.1, 9.7 }, { 19.1, 24.2 }, { 14.3, 24.2 } }) do box(dk, "DeckPost", q[1] - 0.3, G - 1, q[2] - 0.3, q[1] + 0.3, F + 0.6, q[2] + 0.3, DARK, M.Wood) end
	------------------------------------------------ the lagoon: tiled floor, sandstone edges
	local lg = HK.model(f, "Lagoon")
	box(lg, "PoolFloor", -24, -4.7, 10, 14, -4.4, 30, TURQ, M.Slate)
	box(lg, "PoolFloor", -32, -4.7, 16, -24, -4.4, 30, TURQ, M.Slate)
	box(lg, "PoolEdge", -32, G - 0.4, 30, 14, G + 0.35, 31.2, SAND, M.Sandstone)
	box(lg, "PoolEdge", -24.6, G - 0.4, 10, -24, G + 0.35, 16, SAND, M.Sandstone)
	box(lg, "PoolEdge", -32, G - 0.4, 15, -24.6, G + 0.35, 16, SAND, M.Sandstone)
	box(lg, "PoolEdge", 14, G - 0.4, 24.5, 14.6, G + 0.35, 30, SAND, M.Sandstone)
	------------------------------------------------ rock waterfall at the west end
	local wf = HK.model(f, "Waterfall")
	local rocks = {
		{ -35.4, 0.6, 18.4, 4.2 }, { -35.6, 0.8, 22, 4.6 }, { -35.4, 0.8, 27, 4.6 }, { -36.4, 3.6, 20, 4 }, { -36.2, 3.8, 26.4, 4 },
		{ -36.4, 6.2, 23.6, 3.6 }, { -34.4, 0.2, 17.4, 2.4 }, { -34.4, 0.2, 28.8, 2.4 }, { -36.6, 1.2, 24, 3.6 },
	}
	for _, r in ipairs(rocks) do
		local p = P(wf, "WaterfallRock", V(r[4], r[4] * 0.8, r[4] * 1.1), CFrame.new(r[1], G + r[2], r[3]) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6.28), rng:NextNumber(-0.3, 0.3)), ROCK:Lerp(Color3.fromRGB(90, 88, 84), rng:NextNumber(0, 1)), M.Slate)
	end
	box(wf, "FallWater", -33.6, -0.5, 21.6, -33.2, G + 7.6, 25.4, Color3.fromRGB(176, 222, 236), M.Glass, { t = 0.35, nc = true })
	box(wf, "FallChannel", -36.6, G + 7.4, 21.6, -33.2, G + 7.8, 25.4, Color3.fromRGB(120, 196, 214), M.Glass, { t = 0.2, nc = true })
	box(wf, "FallFoam", -33.2, -0.62, 21, -30.4, -0.42, 26, Color3.fromRGB(240, 248, 250), M.SmoothPlastic, { t = 0.25, nc = true })
	------------------------------------------------ the beach: sand, loungers, a parasol
	local bc = HK.model(f, "Beach")
	box(bc, "BeachSand", -22, G - 0.25, 31.2, 8, G + 0.05, 35.2, SAND, M.Sand)
	for _, x in ipairs({ -15, -5 }) do HL.lounger(bc, at(x, G + 0.05, 33.3, "+x"), LINEN) end
	HL.parasol(bc, at(-10, G + 0.05, 33.3, "-z"), Color3.fromRGB(236, 226, 200))
	------------------------------------------------ palms, shrubs, lanterns
	for _, q in ipairs({ { -30, -30, 13 }, { -8, -29, 12 }, { 8, -30, 14 }, { 28, -27, 12 }, { -27, 33.4, 12 }, { 11, 33.4, 11 } }) do LG.palm(f, V(q[1], G, q[2]), q[3], rng) end
	for _, q in ipairs({ { -20, -28 }, { 0, -32 }, { 16, -28 }, { -34, -29 }, { 36, 30 }, { 24, 34 } }) do shrub(f, q[1], q[2], 2.6 + rng:NextNumber(0, 1.2), rng) end
	for _, q in ipairs({ { 20.4, 2 }, { 20.4, -15.6 }, { -20, -2 } }) do HL.lantern(f, at(q[1], G, q[2], "+x"), 3.2) end
	return f
end

---------------------------------------------------------------------------------------------- the pavilions
function LG.shell(house)
	local f = HK.model(house, "House")
	local y0 = F - 0.4
	------------------------------------------------ great house (x -16..16, z -18..2)
	do
		local H1 = WT - y0
		box(f, "Plinth", -16.6, G - 1.5, -18.6, 16.6, F - 0.4, 2.6, CORAL, M.Limestone)
		box(f, "Floor", -16, F - 0.4, -18, 16, F, 2, TEAK, M.WoodPlanks)
		W(f, { name = "OuterWall", axis = "x", line = 2, a = -16.5, b = 16.5, y0 = y0, h = H1, floor = F, out = 1,
			wins = { { 11, 5, 2.6, 5.4 } }, doors = { { -12.4, -7.6, 8.4, -1, { double = true, glass = true, color = TEAK } }, { -1.4, 3.4, 8.4, -1, { double = true, glass = true, color = TEAK } } }, doorName = "DeckDoor" })
		W(f, { name = "OuterWall", axis = "x", line = -18, a = -16.5, b = 16.5, y0 = y0, h = H1, floor = F, out = -1,
			wins = { { -12, 4, 3.4, 4.6 }, { -3, 4, 3, 5 }, { 6, 3.4, 4.4, 3.4 }, { 11.5, 3.4, 4.4, 3.4 } } })
		W(f, { name = "OuterWall", axis = "z", line = 16, a = -18.5, b = 2.5, y0 = y0, h = H1, floor = F, out = 1,
			wins = { { -1.5, 4, 3, 5 } }, doors = { { -10.2, -5.8, 8.4, -1, { double = true, color = TEAK } } }, doorName = "FrontDoor" })
		W(f, { name = "OuterWall", axis = "z", line = -16, a = -18.5, b = 2.5, y0 = y0, h = H1, floor = F, out = -1,
			wins = { { -8, 6, 3.8, 4.2 }, { -14.6, 3, 3, 5 } } })
		posts(f, -16.4, 16.4, -18.4, 2.4, WT + 0.4, 2.4)
		for _, x in ipairs({ -8, 0, 8 }) do box(f, "TieBeam", x - 0.3, WT - 0.6, -17.5, x + 0.3, WT, 1.5, DARK, M.Wood) end
		plate(f, -16.5, 16.5, -18.5, 2.5, WT)
		local rf = HK.model(f, "Roof")
		hip(rf, -19.5, 19.5, -21.5, 5.5, WT + 0.3, WT + 9.8)
	end
	------------------------------------------------ master pavilion (x -37..-24, z -22..2)
	do
		local H1 = WP - y0
		box(f, "Plinth", -37.6, G - 1.5, -22.6, -23.4, F - 0.4, 2.6, CORAL, M.Limestone)
		box(f, "Floor", -37, F - 0.4, -22, -24, F, 2, TEAK, M.WoodPlanks)
		W(f, { name = "OuterWall", axis = "x", line = 2, a = -37.5, b = -23.5, y0 = y0, h = H1, floor = F, out = 1,
			wins = { { -33.5, 4, 3, 5 } }, doors = { { -29.2, -24.8, 8.2, -1, { color = TEAK } } }, doorName = "MasterDoor" })
		W(f, { name = "OuterWall", axis = "x", line = -22, a = -37.5, b = -23.5, y0 = y0, h = H1, floor = F, out = -1,
			wins = { { -32.6, 3, 5.4, 2.2 } } })
		W(f, { name = "OuterWall", axis = "z", line = -37, a = -22.5, b = 2.5, y0 = y0, h = H1, floor = F, out = -1,
			wins = { { -2.6, 4, 3, 5 }, { -16, 3, 5.4, 2.2 } } })
		W(f, { name = "OuterWall", axis = "z", line = -24, a = -22.5, b = 2.5, y0 = y0, h = H1, floor = F, out = 1,
			wins = { { -3.4, 4, 3, 5 }, { -19, 3, 5.4, 2.2 } } })
		W(f, { name = "Partition", axis = "x", line = -9, a = -36.5, b = -24.5, y0 = y0, h = WP - 0.4 - y0, floor = F,
			doors = { { -29.6, -25.6, 8.2, -1, { color = TEAK } } }, doorName = "MasterBathDoor" })
		box(f, "Ceiling", -36.5, WP - 0.4, -21.5, -24.5, WP, 1.5, PLASTER, M.Plaster)
		posts(f, -37.4, -23.6, -22.4, 2.4, WP + 0.4, 2.4)
		plate(f, -37.5, -23.5, -22.5, 2.5, WP)
		local rf = HK.model(f, "Roof")
		hip(rf, -40, -21, -25, 5, WP + 0.3, WP + 9.1)
	end
	------------------------------------------------ guest pavilion (x 20..34, z 14..32)
	do
		local H1 = WP - y0
		box(f, "Plinth", 19.4, G - 1.5, 13.4, 34.6, F - 0.4, 32.6, CORAL, M.Limestone)
		box(f, "Floor", 20, F - 0.4, 14, 34, F, 32, TEAK, M.WoodPlanks)
		W(f, { name = "OuterWall", axis = "z", line = 20, a = 13.5, b = 32.5, y0 = y0, h = H1, floor = F, out = -1,
			wins = { { 28.5, 3, 5.4, 2.2 } }, doors = { { 15.8, 20.2, 8.2, 1, { color = TEAK } } }, doorName = "GuestDoor" })
		W(f, { name = "OuterWall", axis = "z", line = 34, a = 13.5, b = 32.5, y0 = y0, h = H1, floor = F, out = 1,
			wins = { { 30, 3, 5.4, 2.2 } } })
		W(f, { name = "OuterWall", axis = "x", line = 14, a = 19.5, b = 34.5, y0 = y0, h = H1, floor = F, out = -1,
			wins = { { 24.5, 4, 3, 5 } } })
		W(f, { name = "OuterWall", axis = "x", line = 32, a = 19.5, b = 34.5, y0 = y0, h = H1, floor = F, out = 1,
			wins = { { 23.5, 3, 5.4, 2.2 } } })
		W(f, { name = "Partition", axis = "x", line = 24.0, a = 20.5, b = 33.5, y0 = y0, h = WP - 0.4 - y0, floor = F,
			doors = { { 24.2, 28.0, 8.2, 1, { color = TEAK } } }, doorName = "GuestBathDoor" })
		box(f, "Ceiling", 20.5, WP - 0.4, 14.5, 33.5, WP, 31.5, PLASTER, M.Plaster)
		posts(f, 19.6, 34.4, 13.6, 32.4, WP + 0.4, nil, 19.6)
		plate(f, 19.5, 34.5, 13.5, 32.5, WP)
		local rf = HK.model(f, "Roof")
		hip(rf, 17, 37, 11, 35, WP + 0.3, WP + 9.1)
	end
	return f
end

---------------------------------------------------------------------------------------------- rooms
function LG.rooms(house)
	local R = HK.model(house, "Rooms")
	------------------------------------------------ great house: living (west), dining (middle), kitchen (east)
	do
		local m, g = HK.model(R, "Living"), "LG_Living"
		HL.sofa(m, at(-13.6, F, -8, "+x"), 8, LINEN, TURQ)
		HL.rug(m, at(-8.6, F, -8, "+x"), 6, 7, SAND, TEAK)
		HK.bookshelf(m, at(-13.5, F, -16.9, "+z"), 4, 7, TEAK)
		HL.plant(m, at(14.3, F, 0.3, "-x"), 5)
		HL.art(m, at(15.88, F + 5.4, -14.6, "-x"), 3, 2.4, 1301)
		HK.pendant(m, g, -8, WT - 0.6, -8, 3.4, LIGHT)
		sw(m, g, -15.44, F + 4.5, -2.5, "+x", "Living lights")
	end
	do
		local m, g = HK.model(R, "Kitchen"), "LG_Kitchen"
		HL.kitchen(m, at(7.8, F, -16.25, "+z"), 10.6, PLASTER, TOP, g)
		box(m, "Fridge", 13.1, F, -17.5, 15.5, F + 7.2, -15.0, Color3.fromRGB(226, 224, 216), M.SmoothPlastic)
		HL.island(m, at(9, F, -8.5, "+z"), 5, 2.6, TEAK, TOP)
		local dt = HL.diningTable(m, CFrame.new(-2, F, -7), 7, 3.4, 3, TEAK, LINEN)
		for _, c in ipairs(dt:GetChildren()) do if c:IsA("Model") and c.Name:match("Chair") then c:Destroy() end end
		for _, p in ipairs(dt:GetDescendants()) do if p.Name == "Runner" then p:Destroy() elseif p.Name == "PedestalCap" then p.CFrame = p.CFrame * CFrame.new(0, -0.04, 0) end end
		HL.bench(m, at(-2, F, -9.6, "+z"), 7, TEAK)
		HL.bench(m, at(-2, F, -4.4, "-z"), 7, TEAK)
		for _, x in ipairs({ -4, 0 }) do HK.pendant(m, g, x, WT - 0.6, -7, 3.4, LIGHT) end
		for _, x in ipairs({ 7.5, 10.5 }) do HK.pendant(m, g, x, WT - 0.6, -8.5, 3.6, LIGHT) end
		sw(m, g, 15.44, F + 4.5, -11.4, "-x", "Kitchen lights")
	end
	------------------------------------------------ master bedroom + bath
	do
		local m, g = HK.model(R, "Master"), "LG_Master"
		HL.bed(m, at(-33.3, F, -5.4, "+z"), 5.0, 5.0, TEAK, LINEN, TURQ, true)
		HL.art(m, at(-30.2, F + 6.4, -8.64, "+z"), 2.4, 2.4, 1302)
		HL.rug(m, at(-27.6, F, -3.6, "+z"), 4, 5, SAND, TEAK)
		HK.ceilingLight(m, g, -30.5, WP - 0.4, -3.5, 14)
		sw(m, g, -24.56, F + 4.5, 0.6, "-x", "Bedroom lights")
		local b, gb = HK.model(R, "MasterBath"), "LG_MasterBath"
		local tub = HL.bathtub(b, CFrame.new(-32.6, F, -19.9) * CFrame.Angles(0, math.rad(90), 0), 6, 2.8, gb)
		VS.tubDeck(b, tub, -36.5, -21.5, -28.9, -18.2, F)
		HL.shower(b, at(-26.7, F, -19.3, "+z"), 4.4, gb)
		PB.wallToilet(b, at(-24.5, F, -16.3, "-x"))
		HL.vanity(b, at(-35.4, F, -11.25, "+x"), 3.4, gb)
		HK.ceilingLight(b, gb, -30.5, WP - 0.4, -14, 12)
		sw(b, gb, -30.4, F + 4.5, -9.36, "-z", "Lights")
	end
	------------------------------------------------ guest bedroom + bath
	do
		local m, g = HK.model(R, "Guest"), "LG_Guest"
		HL.bed(m, at(30.15, F, 17.3, "-x"), 4.4, 5.4, BAMBOO, LINEN, Color3.fromRGB(226, 120, 90))
		HL.art(m, at(33.38, F + 6.4, 17.3, "-x"), 2.4, 2, 1303)
		HK.ceilingLight(m, g, 26, WP - 0.4, 18.5, 14)
		sw(m, g, 20.56, F + 4.5, 21.4, "+x", "Bedroom lights")
		local b, gb = HK.model(R, "GuestBath"), "LG_GuestBath"
		local tub = HL.bathtub(b, CFrame.new(29.6, F, 30.1) * CFrame.Angles(0, math.rad(90), 0), 6, 2.8, gb)
		VS.tubDeck(b, tub, 25.0, 28.4, 33.5, 31.5, F)
		PB.wallToilet(b, at(20.5, F, 25.1, "+x"))
		HL.vanity(b, at(32.4, F, 26.4, "-x"), 3.8, gb)
		HK.ceilingLight(b, gb, 26, WP - 0.4, 27, 12)
		sw(b, gb, 29.4, F + 4.5, 24.36, "+z", "Lights")
	end
	return R
end

---------------------------------------------------------------------------------------------- build
function LG.buildV2(hs)
	LG.HS = hs
	return hs.moveOld(LG, {
		name = "LagoonVilla", oldC = V(0, 0, 0), spot = LG.SPOT,
		pads = { { -40.4, 40.4, -36.4, 36.4 } },
		drive = { road = "Rich_MainRoad", pts = { V(1443, 0, 596), V(1426, 0, 610), V(1416, 0, 628), V(1411, 0, 646), V(1406, 0, 655), V(1398.6, 0, 655) }, w = 10 },
		style = { color = SAND, mat = M.Pebble, kerb = CORAL, kerbMat = M.Limestone, noKerbEnd = 0 },
		pools = { { -24, 14, 10, 30, -4.4, -0.5 }, { -32, -24, 16, 30, -4.4, -0.5 } },
		fix = function(house) for _, p in ipairs(house:GetDescendants()) do if p:IsA("BasePart") and p.Name == "WinSill" then p.CFrame = p.CFrame + V(0, 0.03, 0) end end end,
		init = function(L) LG.init(L) end,
	})
end

return LG
