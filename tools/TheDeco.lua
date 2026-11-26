-- The Deco (round 43c): a white art deco villa at the end of the main road (the cul-de-sac), LOCAL coordinates (plot
-- centre = origin, pad level 0, local +x = the gate and the road; local -x = the view east over the valley). Rounded
-- corner drums, navy speed lines, porthole windows, a stepped entrance tower with fins, a flat roof with a parapet.
-- Inside: an open living / dining / kitchen space, a master suite, a shared bathroom and a second bedroom. Outside:
-- a forecourt with palms and a lit pool on a travertine terrace over the view. Rooms laid out for a 3.5-stud walker.
local DC = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, KH, HS, P
DC.NAME = "TheDeco"
DC.SPOT = { x = 1834, y = 16.5, z = 494, rot = 180 }
local G, F = 0, 0.8
local WT = 11

local WHITE = Color3.fromRGB(246, 244, 238)
local CREAM = Color3.fromRGB(236, 228, 210)
local NAVY = Color3.fromRGB(32, 48, 86)
local GOLD = Color3.fromRGB(206, 168, 80)
local BLACK = Color3.fromRGB(26, 26, 30)
local MARBLE = Color3.fromRGB(236, 234, 228)
local TRAV = Color3.fromRGB(226, 214, 190)
local TEAL = Color3.fromRGB(40, 150, 150)
local ROSE = Color3.fromRGB(214, 150, 150)
local WALNUT = Color3.fromRGB(96, 62, 40)
local GLASS = Color3.fromRGB(150, 196, 214)
local LIGHT = Color3.fromRGB(255, 226, 180)
local HEDGE = Color3.fromRGB(60, 112, 60)
local LEAF = Color3.fromRGB(70, 130, 64)

local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function W(f, sp, color, mat) sp.color = color or WHITE; sp.mat = mat or M.SmoothPlastic; return VS.wall(f, sp) end
local function cyl(parent, name, a, b, d, color, mat, o)
	local p = P(parent, name, V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), color, mat, o)
	p.Shape = Enum.PartType.Cylinder
	return p
end
local function ball(parent, name, d, cf, color, mat, o)
	local p = P(parent, name, V(d, d, d), cf, color, mat, o)
	p.Shape = Enum.PartType.Ball
	return p
end

function DC.init(L) HK, HL, PB, VS, KH = L.HK, L.HL, L.PB, L.VS, L.KH; P = HK.P; HS = DC.HS end

function DC.palm(parent, p, h, rng)
	local m = HK.model(parent, "Palm")
	local lean = V(rng:NextNumber(-0.8, 0.8), 0, rng:NextNumber(-0.8, 0.8))
	local top = p + V(0, h, 0) + lean
	cyl(m, "PalmTrunk", p + V(0, -0.3, 0), top, 0.8, Color3.fromRGB(160, 136, 108), M.Wood)
	for k = 0, 9 do
		local a = k * 2 * math.pi / 10 + rng:NextNumber(-0.15, 0.15)
		local tip = top + V(math.cos(a), 0, math.sin(a)) * 4.2 - V(0, 1.5 + rng:NextNumber(0, 0.7), 0)
		P(m, "PalmFrond", V(1.4, 0.08, (tip - top).Magnitude), CFrame.lookAt((top + tip) / 2, tip), LEAF:Lerp(Color3.fromRGB(116, 156, 70), rng:NextNumber(0, 1)), M.Grass, { nc = true })
	end
	ball(m, "PalmHeart", 1.0, CFrame.new(top), Color3.fromRGB(96, 110, 60), M.Grass, { nc = true })
	return m
end
-- a round porthole on a wall face (decor only): out = +1/-1 along the wall's normal axis
local function porthole(parent, axis, line, out, u, y)
	local c = axis == "x" and V(u, y, line + out * 0.56) or V(line + out * 0.56, y, u)
	local n = axis == "x" and V(0, 0, out) or V(out, 0, 0)
	cyl(parent, "PortholeRing", c - n * 0.06, c + n * 0.1, 2.9, GOLD, M.Metal, { nc = true })
	cyl(parent, "PortholeGlass", c + n * 0.1, c + n * 0.16, 2.3, Color3.fromRGB(60, 90, 110), M.Glass, { nc = true })
end

---------------------------------------------------------------------------------------------- site
-- plot x -36..36 (+x = gate), z -30..30; house x -16..16, z -20..20; pool terrace x -37..-16.5
function DC.site(house)
	local f = HK.model(house, "Site")
	local rng = Random.new(1931)
	------------------------------------------------ low white wall round the plot, gate piers
	local pw = HK.model(f, "PlotWall")
	box(pw, "PlotWall", 35.6, G - 1, -30, 36.2, G + 2.6, -6.2, WHITE, M.SmoothPlastic)
	box(pw, "PlotWall", 35.6, G - 1, 6.2, 36.2, G + 2.6, 30, WHITE, M.SmoothPlastic)
	box(pw, "PlotWall", -36, G - 1, 29.6, 35.6, G + 2.6, 30.2, WHITE, M.SmoothPlastic)
	box(pw, "PlotWall", -36, G - 1, -30.2, 35.6, G + 2.6, -29.6, WHITE, M.SmoothPlastic)
	for _, z in ipairs({ -29.9, 29.9 }) do box(pw, "PlotWallBand", -36, G + 2.0, z - 0.36, 36.2, G + 2.2, z + 0.36, NAVY, M.SmoothPlastic, { nc = true }) end
	for _, z in ipairs({ -6.6, 6.6 }) do
		box(pw, "GatePier", 35.2, G - 1, z - 0.9, 37, G + 6, z + 0.9, WHITE, M.SmoothPlastic)
		for k = 0, 2 do box(pw, "PierBand", 34.9, G + 3.6 + k * 0.6, z - 0.95, 37.1, G + 3.8 + k * 0.6, z + 0.95, NAVY, M.SmoothPlastic, { nc = true }) end
		ball(pw, "PierGlobe", 1.4, CFrame.new(36.1, G + 6.7, z), Color3.fromRGB(255, 240, 210), M.Neon, { nc = true })
	end
	------------------------------------------------ forecourt, cars, hedges, palms
	box(f, "Forecourt", 16.6, G - 0.25, -18, 35.2, G, 18, Color3.fromRGB(214, 210, 200), M.Concrete)
	box(f, "FrontStep", 16.7, G - 0.3, -4, 18.4, F - 0.43, 4, MARBLE, M.Marble)
	HK.displayCar(f, CFrame.new(28, G, -13) * CFrame.Angles(0, math.rad(90), 0), "Solace")
	HK.displayCar(f, CFrame.new(28, G, 13) * CFrame.Angles(0, math.rad(90), 0), "Highland")
	for _, z in ipairs({ -22, 22 }) do box(f, "Hedge", -14, G, z - 1, 14, G + 2.4, z + 1, HEDGE, M.Grass) end
	for _, q in ipairs({ { 31, -23, 12 }, { 31, 23, 12 }, { 20, -24, 11 }, { 20, 24, 11 }, { -10, -26, 13 }, { 10, -26, 12 }, { -10, 26, 12 }, { 10, 26, 13 } }) do DC.palm(f, V(q[1], G, q[2]), q[3], rng) end
	------------------------------------------------ the terrace and the lit pool over the view
	local tr = HK.model(f, "Terrace")
	box(tr, "TerraceFloor", -36, G - 0.4, -18.6, -16.6, F - 0.4, -14, TRAV, M.Limestone)
	box(tr, "TerraceFloor", -36, G - 0.4, 14, -16.6, F - 0.4, 18.6, TRAV, M.Limestone)
	box(tr, "TerraceFloor", -23, G - 0.4, -14, -16.6, F - 0.4, 14, TRAV, M.Limestone)
	box(tr, "TerraceFloor", -36, G - 0.4, -14, -33, F - 0.4, 14, TRAV, M.Limestone)
	box(tr, "PoolFloor", -33, -4.7, -14, -23, -4.4, 14, Color3.fromRGB(30, 120, 140), M.Slate)
	for _, q in ipairs({ { -33.4, -33, -14.4, 14.4 }, { -23, -22.6, -14.4, 14.4 }, { -33, -23, -14.4, -14 }, { -33, -23, 14, 14.4 } }) do
		box(tr, "PoolWall", q[1], -4.7, q[3], q[2], G - 0.4, q[4], Color3.fromRGB(40, 140, 160), M.Slate)
	end
	box(tr, "PoolWater", -33, -4.4, -14, -23, -0.5, 14, Color3.fromRGB(70, 170, 200), M.Glass, { t = 0.35, nc = true })
	for _, q in ipairs({ { -33, -23, -14.3, -13.7 }, { -33, -23, 13.7, 14.3 } }) do
		local s = box(tr, "PoolLight", q[1], -1.9, q[3], q[2], -1.7, q[4], Color3.fromRGB(110, 230, 230), M.Neon, { nc = true })
		local pl = Instance.new("PointLight"); pl.Color = Color3.fromRGB(110, 230, 230); pl.Range = 12; pl.Brightness = 1.4; pl.Parent = s
	end
	for _, q in ipairs({ { -33.3, -32.7, -14, 14 }, { -23.3, -22.7, -14, 14 } }) do
		box(tr, "PoolLight", q[1], -1.9, q[3], q[2], -1.7, q[4], Color3.fromRGB(110, 230, 230), M.Neon, { nc = true })
	end
	box(tr, "TerraceRail", -36.4, G - 1, -29.6, -35.8, G + 0.8, 29.6, WHITE, M.SmoothPlastic)
	box(tr, "TerraceRailGlass", -36.2, G + 0.8, -29.6, -36.0, G + 3.0, 29.6, GLASS, M.Glass, { t = 0.5 })
	box(tr, "TerraceRailTop", -36.4, G + 3.0, -29.6, -35.8, G + 3.2, 29.6, WHITE, M.SmoothPlastic)
	HL.lounger(tr, at(-28.5, F - 0.4, 16.4, "-x"), WHITE)
	HL.lounger(tr, at(-28.5, F - 0.4, -16.4, "-x"), WHITE)
	HL.parasol(tr, at(-34.4, F - 0.4, 16.5, "+x"), NAVY)
	HL.parasol(tr, at(-34.4, F - 0.4, -16.5, "+x"), NAVY)
	for _, z in ipairs({ -16.4, 16.4 }) do HL.urn(tr, at(-18, F - 0.4, z, "-x")) end
	return f
end

---------------------------------------------------------------------------------------------- the house
function DC.shell(house)
	local f = HK.model(house, "House")
	local y0 = F - 0.4
	local H1 = WT - y0
	box(f, "Plinth", -16.6, G - 1.5, -20.6, 16.6, F - 0.4, 20.6, Color3.fromRGB(200, 196, 188), M.Concrete)
	box(f, "Floor", -16, F - 0.4, -20, 16, F, 20, MARBLE, M.Marble)
	------------------------------------------------ outer walls
	W(f, { name = "OuterWall", axis = "z", line = 16, a = -20.5, b = 20.5, y0 = y0, h = H1, floor = F, out = 1,
		wins = { { -13, 3, 3, 5 }, { 12, 3, 3.2, 4.8 } }, doors = { { -2.4, 2.4, 8.4, -1, { double = true, color = NAVY } } }, doorName = "FrontDoor" })
	W(f, { name = "OuterWall", axis = "z", line = -16, a = -20.5, b = 20.5, y0 = y0, h = H1, floor = F, out = -1,
		wins = { { -12, 6, 2.4, 6 }, { 11, 6, 1.4, 7.6 }, { 17.4, 2.4, 1.4, 7.6 } }, doors = { { 2.4, 7.2, 8.4, 1, { double = true, glass = true, color = WHITE } } }, doorName = "TerraceDoor" })
	W(f, { name = "OuterWall", axis = "x", line = 20, a = -16.5, b = 16.5, y0 = y0, h = H1, floor = F, out = 1,
		wins = { { -9, 4, 2, 6 }, { 10, 4, 4.2, 3.4 } } })
	W(f, { name = "OuterWall", axis = "x", line = -20, a = -16.5, b = 16.5, y0 = y0, h = H1, floor = F, out = -1,
		wins = { { -8.2, 4, 4.6, 3.4 }, { 2.7, 2.6, 5.4, 2.2 }, { 12.8, 3, 4.6, 3.4 } } })
	------------------------------------------------ inner walls
	local hI = WT - y0
	W(f, { name = "Partition", axis = "x", line = -6, a = -15.5, b = 15.5, y0 = y0, h = hI, floor = F,
		doors = { { -10, -6, 8.2, -1, { color = WALNUT } }, { 6.8, 11.0, 8.2, -1, { color = WALNUT } } }, doorName = "BedDoor" }, CREAM)
	W(f, { name = "Partition", axis = "z", line = -0.6, a = -19.5, b = -6.5, y0 = y0, h = hI, floor = F,
		doors = { { -15.8, -12.2, 8.2, 1, { color = WALNUT } } }, doorName = "BathDoorM" }, CREAM)
	W(f, { name = "Partition", axis = "z", line = 6, a = -19.5, b = -6.5, y0 = y0, h = hI, floor = F,
		doors = { { -15.8, -12.2, 8.2, -1, { color = WALNUT } } }, doorName = "BathDoorB" }, CREAM)
	------------------------------------------------ flat roof, parapet, speed lines, corner drums, the entrance tower
	box(f, "RoofSlab", -16.5, WT, -20.5, 16.5, WT + 0.6, 20.5, WHITE, M.SmoothPlastic)
	for _, r in ipairs({ { -16.5, 16.5, -20.5, -19.9 }, { -16.5, 16.5, 19.9, 20.5 }, { -16.5, -15.9, -19.9, 19.9 }, { 15.9, 16.5, -19.9, -4.5 }, { 15.9, 16.5, 4.5, 19.9 } }) do
		box(f, "Parapet", r[1], WT + 0.6, r[3], r[2], WT + 2.2, r[4], WHITE, M.SmoothPlastic)
	end
	for _, yy in ipairs({ F + 8.9, F + 9.5 }) do
		box(f, "SpeedLine", 16.5, yy, -20.5, 16.62, yy + 0.22, 20.5, NAVY, M.SmoothPlastic, { nc = true })
		box(f, "SpeedLine", -16.62, yy, -20.5, -16.5, yy + 0.22, 20.5, NAVY, M.SmoothPlastic, { nc = true })
		box(f, "SpeedLine", -16.5, yy, 20.5, 16.5, yy + 0.22, 20.62, NAVY, M.SmoothPlastic, { nc = true })
		box(f, "SpeedLine", -16.5, yy, -20.62, 16.5, yy + 0.22, -20.5, NAVY, M.SmoothPlastic, { nc = true })
	end
	for _, q in ipairs({ { 17.2, 21.2 }, { 17.2, -21.2 }, { -17.2, 21.2 }, { -17.2, -21.2 } }) do
		HL.vcyl(f, "CornerDrum", WT + 2.2 - (G - 1.5), 4.8, CFrame.new(q[1], G - 1.5, q[2]), WHITE, M.SmoothPlastic)
		for _, yy in ipairs({ F + 8.9, F + 9.5 }) do HL.vcyl(f, "DrumBand", 0.22, 4.96, CFrame.new(q[1], yy, q[2]), NAVY, M.SmoothPlastic, { nc = true }) end
	end
	-- entrance tower over the front door: stepped, three fins, a gold top
	local tw = HK.model(f, "Tower")
	box(tw, "TowerBody", 11, WT + 0.6, -4.5, 16.5, WT + 6, 4.5, WHITE, M.SmoothPlastic)
	box(tw, "TowerStep", 12.5, WT + 6, -3, 16.5, WT + 8, 3, WHITE, M.SmoothPlastic)
	box(tw, "TowerStep", 13.5, WT + 8, -1.6, 16.5, WT + 9.6, 1.6, WHITE, M.SmoothPlastic)
	for _, z in ipairs({ -2, 0, 2 }) do box(tw, "TowerFin", 16.5, WT + 0.6, z - 0.3, 17.3, WT + 8.6 - math.abs(z) * 0.8, z + 0.3, WHITE, M.SmoothPlastic) end
	box(tw, "TowerCap", 13.3, WT + 9.6, -1.8, 16.7, WT + 9.9, 1.8, GOLD, M.Metal)
	box(tw, "TowerBand", 16.5, WT + 4.6, -4.5, 16.62, WT + 4.82, 4.5, NAVY, M.SmoothPlastic, { nc = true })
	-- door canopy (a curved-ended slab)
	box(f, "Canopy", 16.5, F + 9.0, -3.6, 19.6, F + 9.4, 3.6, WHITE, M.SmoothPlastic)
	for _, z in ipairs({ -3.6, 3.6 }) do HL.vcyl(f, "CanopyEnd", 0.4, 3.1 * 2 / 2, CFrame.new(18.05, F + 9.0, z), WHITE, M.SmoothPlastic) end
	local cl = box(f, "CanopyLight", 17.6, F + 8.9, -1.2, 18.6, F + 9.0, 1.2, Color3.fromRGB(255, 240, 210), M.Neon, { nc = true })
	-- portholes: the bedroom side walls, the kitchen end, the tower
	porthole(f, "z", 16, 1, -8.6, F + 5.2)
	porthole(f, "z", 16, 1, 7.6, F + 5.2)
	porthole(f, "x", 20, 1, 1, F + 5.2)
	porthole(f, "x", -20, -1, -2.5, F + 5.2)
	porthole(f, "x", -20, -1, 8.2, F + 5.2)
	return f
end

---------------------------------------------------------------------------------------------- rooms
function DC.rooms(house)
	local R = HK.model(house, "Rooms")
	local CU = WT
	------------------------------------------------ the big room: living (view side), dining, kitchen (north), hall (gate side)
	do
		local m, g = HK.model(R, "Living"), "DC_Living"
		HL.sofa(m, at(-9, F, 2.0, "-x"), 7, CREAM, NAVY)
		HL.rug(m, at(-12.4, F, 2.0, "-x"), 5, 7, CREAM, NAVY)
		HL.floorLamp(m, at(-14.9, F, -5.1, "+x"), g)
		HL.art(m, at(-5.94, F + 5.6, -5.94, "+z"), 3.4, 2.4, 1401)
		HL.chandelier(m, g, -10, CU, 2.0, 2.6, 2.2)
		sw(m, g, -6.0, F + 4.5, -5.64, "+z", "Living lights")
	end
	do
		local m, g = HK.model(R, "Dining"), "DC_Dining"
		local dt = HL.diningTable(m, CFrame.new(-2, F, 12), 7, 3.4, 3, WALNUT, CREAM)
		for _, c in ipairs(dt:GetChildren()) do if c:IsA("Model") and c.Name:match("Chair") then c:Destroy() end end
		for _, p in ipairs(dt:GetDescendants()) do if p.Name == "Runner" then p:Destroy() elseif p.Name == "PedestalCap" then p.CFrame = p.CFrame * CFrame.new(0, -0.04, 0) end end
		HL.bench(m, at(-2, F, 9.4, "+z"), 7, NAVY)
		HL.bench(m, at(-2, F, 14.6, "-z"), 7, NAVY)
		HL.chandelier(m, g, -2, CU, 12, 2.4, 2.4)
		sw(m, g, -15.44, F + 4.5, 15.1, "+x", "Dining lights")
	end
	do
		local m, g = HK.model(R, "Kitchen"), "DC_Kitchen"
		HL.kitchen(m, at(8.55, F, 18.25, "-z"), 9.1, Color3.fromRGB(32, 40, 60), MARBLE, g)
		box(m, "Fridge", 13.1, F, 17.0, 15.5, F + 7.2, 19.5, Color3.fromRGB(200, 200, 204), M.Metal)
		local isl = HL.island(m, at(8.5, F, 10.5, "+z"), 5, 2.6, NAVY, MARBLE)
		for _, c in ipairs(isl:GetDescendants()) do if c.Name == "Stool" then c:Destroy() end end
		for _, x in ipairs({ 7, 10 }) do HK.pendant(m, g, x, CU, 10.5, 3.6, LIGHT) end
		sw(m, g, 15.44, F + 4.5, 15.6, "-x", "Kitchen lights")
	end
	do
		local m, g = HK.model(R, "Hall"), "DC_Hall"
		HL.rug(m, at(10.5, F, 0, "+x"), 6, 4, NAVY, GOLD)
		HL.chandelier(m, g, 10.5, CU, 0, 2.2, 2.4)
		HL.plant(m, at(14.3, F, -4.5, "-x"), 5)
		sw(m, g, 15.44, F + 4.5, 3.4, "-x", "Hall lights")
	end
	------------------------------------------------ master suite (x -15.5..-0.9, z -19.5..-6.3)
	do
		local m, g = HK.model(R, "Master"), "DC_Master"
		HL.bed(m, at(-8.2, F, -16.1, "+z"), 5.4, 5.4, WALNUT, CREAM, ROSE)
		HL.wardrobe(m, at(-13.2, F, -7.6, "-z"), 4.4, 8, WALNUT)
		HL.rug(m, at(-8.2, F, -11.4, "+z"), 6, 3.4, CREAM, ROSE)
		HL.art(m, at(-8.2, F + 6.6, -19.38, "+z"), 3.4, 1.6, 1403)
		HL.chandelier(m, g, -8.2, CU, -12.5, 2, 1.6)
		sw(m, g, -5.6, F + 4.5, -6.36, "-z", "Bedroom lights")
	end
	------------------------------------------------ bathroom (x -0.3..5.7), doors from both bedrooms
	do
		local b, gb = HK.model(R, "Bath"), "DC_Bath"
		local tub = HL.bathtub(b, CFrame.new(3.1, F, -7.85) * CFrame.Angles(0, math.rad(90), 0), 5.0, 2.6, gb)
		VS.tubDeck(b, tub, -0.1, -9.4, 5.5, -6.5, F)
		PB.wallToilet(b, at(-0.3, F, -18.3, "+x"))
		HL.vanity(b, at(3.6, F, -18.4, "+z"), 3.6, gb)
		HK.ceilingLight(b, gb, 2.7, CU, -14, 10)
		sw(b, gb, 2.0, F + 4.5, -9.46, "-z", "Lights")
	end
	------------------------------------------------ second bedroom (x 6.3..15.5)
	do
		local m, g = HK.model(R, "Bedroom2"), "DC_Bedroom2"
		HL.bed(m, at(12.8, F, -16.1, "+z"), 4.4, 5.4, Color3.fromRGB(220, 220, 224), CREAM, TEAL)
		HL.art(m, at(12.8, F + 6.6, -19.38, "+z"), 2.6, 1.6, 1404)
		HK.ceilingLight(m, g, 10.5, CU, -12.5, 12)
		sw(m, g, 11.6, F + 4.5, -6.36, "-z", "Bedroom lights")
	end
	return R
end

---------------------------------------------------------------------------------------------- build
function DC.buildV2(hs)
	DC.HS = hs
	return hs.moveOld(DC, {
		name = "TheDeco", oldC = V(0, 0, 0), spot = DC.SPOT,
		pads = { { -36.4, 36.4, -30.4, 30.4 } },
		drive = { road = "Rich_MainRoad", pts = { V(1772, 0, 494), V(1786, 0, 494), V(1797.4, 0, 494) }, w = 10, freeStart = true }, -- round 44b: off the cul-de-sac
		style = { color = Color3.fromRGB(214, 210, 200), mat = M.Concrete, kerb = WHITE, kerbMat = M.SmoothPlastic, noKerbEnd = 0 },
		carves = { { "DecoPool", CFrame.new(-28, -2.0, 0), V(10.8, 5.6, 28.8) } },
		fix = function(house) for _, p in ipairs(house:GetDescendants()) do if p:IsA("BasePart") and p.Name == "WinSill" then p.CFrame = p.CFrame + V(0, 0.03, 0) end end end,
		init = function(L) DC.init(L) end,
	})
end

return DC
