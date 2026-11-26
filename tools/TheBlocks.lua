-- The Blocks v2 (round 43): a modern house of two concrete boxes stepping up the low hill's west slope. LOCAL
-- coordinates (plot centre = origin, lower pad level 0, local +x = the gate / the back road), moved into place by
-- HouseSites. Box A (living, kitchen, media room) on the lower terrace, dug into the slope at the back; box B
-- (bedrooms) on the upper terrace, its front over A; A's roof is a terrace that joins the upper lawns. Pool on the
-- lower terrace. Rooms laid out for a 3.5-stud walker: furniture flush to walls or 4.6+ studs from anything.
local BL = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, HS, P
BL.NAME = "TheBlocks"
BL.SPOT = { x = 1140, y = 4.0, z = -250, rot = 180 } -- local +x -> world -x (the back road is west)
BL.DRIVE = { road = "Rich_BackRoad", pts = { V(1082, 0, -221.5), V(1088, 0, -225.4), V(1099.4, 0, -226) }, w = 8 }
local G, F = 0, 0.6
local G2 = 10.6 -- upper terrace
local F2 = 11.2 -- box B floor (and box A's roof terrace)
local CA = 10.6 -- box A ceiling
local CB = F2 + 10 -- box B ceiling

local CONC = Color3.fromRGB(206, 204, 198)
local CONC2 = Color3.fromRGB(176, 174, 168)
local CEDAR = Color3.fromRGB(92, 64, 44)
local DARK = Color3.fromRGB(40, 42, 46)
local OAKF = Color3.fromRGB(170, 132, 92)
local WHITE = Color3.fromRGB(240, 240, 236)
local TEAL = Color3.fromRGB(46, 112, 118)
local OCHRE = Color3.fromRGB(204, 150, 60)
local GREEN = Color3.fromRGB(70, 110, 64)
local LINEN = Color3.fromRGB(236, 230, 216)
local STONE = Color3.fromRGB(200, 196, 186)

local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function W(f, sp, color, mat) sp.color = color or CONC; sp.mat = mat or M.Concrete; return VS.wall(f, sp) end
local function glassRail(parent, a, b, y)
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt(V(a.X, y, a.Z), V(b.X, y, b.Z))
	P(parent, "GlassRail", V(0.12, 3.4, len), cf * CFrame.new(0, 1.7, -len / 2), Color3.fromRGB(200, 225, 235), M.Glass, { t = 0.6 })
	P(parent, "RailCap", V(0.3, 0.2, len + 0.2), cf * CFrame.new(0, 3.5, -len / 2), DARK, M.Metal)
end

---------------------------------------------------------------------------------------------- site
-- plot x -40..40 (+x = gate side), z -36..36. Lower terrace x -12..40 at 0; upper terrace x -40..-12 at 10.6
function BL.site(house)
	local f = HK.model(house, "Site")
	local rng = Random.new(77)
	local wl = HK.model(f, "Walls")
	local function wall(x0, z0, x1, z1, h) box(wl, "PlotWall", x0, G - 1.5, z0, x1, G + (h or 3.2), z1, CONC, M.Concrete) end
	wall(39, -36, 40, -30); wall(39, -18, 40, 36)
	wall(-12, -36, 39, -35); wall(-12, 35, 39, 36)
	local gt = HK.model(f, "Gate")
	for _, zz in ipairs({ { -30, -29 }, { -19, -18 } }) do box(gt, "GatePost", 38.8, G - 1.5, zz[1], 40.2, G + 5.3, zz[2], DARK, M.Metal) end
	PB.doorA(gt, "BlocksGate", "z", 39.5, -29, -19, G, 4.6, -1, { double = true, color = DARK, frame = DARK, mode = "Auto", t = 1, flush = true })
	for _, d in ipairs(gt:GetChildren()) do if d:IsA("Model") and d.Name:find("BlocksGate") then d:SetAttribute("Range", 16) end end
	box(f, "Court", 28.4, G - 0.25, -35, 38.8, G, -23, CONC2, M.Concrete)
	box(f, "Court", 1, G - 0.25, -35, 28.4, G, -23.5, CONC2, M.Concrete)
	box(f, "PathToDoor", 28.4, G - 0.25, -23, 33, G + 0.05, -14, CONC2, M.Concrete)
	local cp = HK.model(f, "Carport")
	box(cp, "CarportRoof", 4, G + 8.6, -35.4, 27, G + 9.4, -23.5, CONC, M.Concrete)
	for _, x in ipairs({ 4.6, 26.4 }) do box(cp, "CarportColumn", x - 0.35, G, -35.1, x + 0.35, G + 8.6, -34.4, DARK, M.Metal) end
	HK.ceilingLight(cp, "BL_Carport", 10, G + 8.6, -29.3, 16)
	HK.ceilingLight(cp, "BL_Carport", 21, G + 8.6, -29.3, 16)
	sw(cp, "BL_Carport", 15.5, G + 4.5, -23.56, "-z", "Carport lights")
	HK.displayCar(cp, CFrame.new(10, G, -29.3) * CFrame.Angles(0, math.rad(90), 0), "Jaeger")
	HK.displayCar(cp, CFrame.new(21, G, -29.3) * CFrame.Angles(0, math.rad(90), 0), "Vireo")
	for _, b in ipairs(PB.rectMinus(1, 39, 23.5, 35, { { 3, 27, 25, 34 } })) do box(f, "PoolDeck", b[1], G - 0.25, b[3], b[2], G, b[4], OAKF, M.WoodPlanks) end
	box(f, "PoolCoping", 3, G, 25, 27, G + 0.08, 25.6, STONE, M.Limestone)
	box(f, "PoolCoping", 3, G, 33.4, 27, G + 0.08, 34, STONE, M.Limestone)
	box(f, "PoolCoping", 3, G, 25.6, 3.6, G + 0.08, 33.4, STONE, M.Limestone)
	box(f, "PoolCoping", 26.4, G, 25.6, 27, G + 0.08, 33.4, STONE, M.Limestone)
	for _, z in ipairs({ 26.6, 29.5, 32.4 }) do HL.lounger(f, at(32, G, z, "-x"), WHITE) end
	HL.parasol(f, at(36.5, G, 31, "-x"), OCHRE)
	-- one retaining wall the whole length (round 43c: inside box A the hillside showed through)
	-- (4 thick: terrain is drawn up to ~2 studs past its 4-stud cells, so the cells behind the wall are cut away)
	box(f, "RetainingWall", -16.0, G - 1.5, -18, -12.0, G2 - 0.75, 18, CONC, M.Concrete)
	for _, zz in ipairs({ { -23, -18 }, { 18, 23 } }) do box(f, "RetainingWall", -16.0, G - 1.5, zz[1], -12.0, G2, zz[2], CONC, M.Concrete) end
	for _, zz in ipairs({ { -36.9, -23 }, { 23, 36.9 } }) do
		box(f, "RetainingWall", -12.6, G - 1.5, zz[1], -11.4, G2, zz[2], CONC, M.Concrete)
		glassRail(f, V(-12, 0, zz[1] + 0.2), V(-12, 0, zz[2] - 0.2), G2)
	end
	for _, q in ipairs({ { -34, -30 }, { -22, -30 }, { -34, 30 }, { -22, 30 } }) do
		local m = HK.model(f, "Tree")
		HL.vcyl(m, "Trunk", 6.8, 0.7, CFrame.new(q[1], G2 - 0.2, q[2]), Color3.fromRGB(110, 96, 84), M.Wood)
		for k = 1, 5 do HL.ball(m, "Leaves", rng:NextNumber(2.6, 3.4), CFrame.new(q[1] + rng:NextNumber(-1.5, 1.5), G2 + 6.4 + rng:NextNumber(0, 1.6), q[2] + rng:NextNumber(-1.5, 1.5)), Color3.fromRGB(86, 120, 70), M.Grass, { nc = true }) end
	end
	for _, q in ipairs({ { 36, -12 }, { 36, -4 }, { 36, 4 }, { 36, 12 } }) do HL.ball(f, "Shrub", 1.8, CFrame.new(q[1], G + 0.6, q[2]), GREEN, M.SmoothPlastic, { nc = true }) end
	return f
end

---------------------------------------------------------------------------------------------- the house
function BL.shell(house)
	local f = HK.model(house, "House")
	box(f, "Plinth", -12.5, G - 1, -23.5, 28.5, F - 0.4, 23.5, CONC2, M.Concrete)
	box(f, "Floor", -12, F - 0.4, -23, 28, F, 23, OAKF, M.WoodPlanks)
	local y0 = F - 0.4
	W(f, { name = "WallA", axis = "z", line = 28, a = -23.5, b = 23.5, y0 = y0, h = F2 - 0.1 - y0, floor = F,
		wins = { { -16, 7, 0.3, 9 }, { -6, 7, 0.3, 9 }, { 4, 7, 0.3, 9 }, { 14, 7, 0.3, 9 } } }, CONC)
	W(f, { name = "WallA", axis = "z", line = -12, a = -23.5, b = 23.5, y0 = y0, h = F2 - 0.1 - y0, floor = F }, CONC)
	W(f, { name = "WallA", axis = "x", line = -23, a = -11.5, b = 27.5, y0 = y0, h = F2 - 0.1 - y0, floor = F,
		wins = { { 10, 4, 3, 5 } },
		doors = { { 20, 24.5, 8.6, 1, { double = true, glass = true, color = DARK } } }, doorName = "SideDoor" }, CONC)
	W(f, { name = "WallA", axis = "x", line = 23, a = -11.5, b = 27.5, y0 = y0, h = F2 - 0.1 - y0, floor = F,
		wins = { { 6.5, 4, 3, 5 } },
		doors = { { 20, 24.5, 8.6, 1, { double = true, glass = true, color = DARK } } }, doorName = "PoolDoor" }, CONC)
	local hI = CA - y0
	W(f, { name = "InnerA", axis = "z", line = 0, a = -22.5, b = 22.5, y0 = y0, h = hI, floor = F,
		openings = { { -22, -17.5, 8.6 } },
		doors = { { 16, 20.5, 8.4, -1, { color = DARK } } }, doorName = "MediaDoor" }, WHITE, M.Plaster)
	W(f, { name = "InnerA", axis = "x", line = -4, a = -11.5, b = -0.5, y0 = y0, h = hI, floor = F }, WHITE, M.Plaster)
	W(f, { name = "InnerA", axis = "z", line = -5.5, a = -15.5, b = -4.5, y0 = y0, h = hI, floor = F }, WHITE, M.Plaster)
	W(f, { name = "InnerA", axis = "x", line = -15, a = -11.5, b = -6.0, y0 = y0, h = hI, floor = F,
		doors = { { -11.0, -7.0, 8.2, -1, { color = DARK } } }, doorName = "PowderDoor" }, WHITE, M.Plaster)
	for _, b in ipairs(PB.rectMinus(-12.5, 28.5, -23.5, 23.5, { { -5, 0.5, -17.5, -4.5 } })) do box(f, "RoofA", b[1], CA, b[3], b[2], F2 - 0.1, b[4], CONC, M.Concrete) end
	for _, b in ipairs(PB.rectMinus(-12.5, 28.5, -23.5, 23.5, { { -38, 1, -18, 18 } })) do
		box(f, "TerraceDeck", b[1], F2 - 0.1, b[3], b[2], F2, b[4], OAKF, M.WoodPlanks)
	end
	glassRail(f, V(27.9, 0, -23.2), V(27.9, 0, 23.2), F2)
	glassRail(f, V(-12.2, 0, -23.1), V(27.7, 0, -23.1), F2)
	glassRail(f, V(-12.2, 0, 23.1), V(27.7, 0, 23.1), F2)
	local st = HK.model(f, "Stair")
	local n = 13
	local rise = (F2 - F) / n
	local SF, SE = -17.5, -4.5
	local tr = (SE - SF) / n
	for i = 1, n do
		local z0 = SF + (i - 1) * tr
		box(st, "StairStep", -5, F, z0, -0.5, F + rise * i, z0 + tr, CONC, M.Concrete)
	end
	box(f, "FloorBBase", -38, G2 - 0.8, -18, -12, F2 - 0.3, 18, CONC2, M.Concrete)
	for _, b in ipairs(PB.rectMinus(-38, 1, -18, 18, { { -5, 0.5, -17.5, -4.5 } })) do
		box(f, "FloorB", b[1], F2 - 0.3, b[3], b[2], F2, b[4], OAKF, M.WoodPlanks)
	end
	local hB = CB + 2.2 - F2
	W(f, { name = "WallB", axis = "z", line = -38, a = -18.5, b = 18.5, y0 = F2, h = hB, floor = F2,
		wins = { { -10, 4, 3, 5 }, { 10, 4, 3, 5 } } }, CEDAR, M.WoodPlanks)
	W(f, { name = "WallB", axis = "z", line = 1, a = -18.5, b = 18.5, y0 = F2, h = hB, floor = F2,
		wins = { { -11, 6, 0.3, 9 }, { 10, 6, 3, 5 } },
		doors = { { -2, 2.5, 8.6, 1, { double = true, glass = true, color = DARK } } }, doorName = "TerraceDoor" }, CEDAR, M.WoodPlanks)
	W(f, { name = "WallB", axis = "x", line = -18, a = -37.5, b = 0.5, y0 = F2, h = hB, floor = F2,
		wins = { { -31, 4, 3, 5 }, { -18, 4, 3, 5 } } }, CEDAR, M.WoodPlanks)
	W(f, { name = "WallB", axis = "x", line = 18, a = -37.5, b = 0.5, y0 = F2, h = hB, floor = F2,
		wins = { { -32, 3, 5, 3 }, { -19, 5, 3, 5 }, { -6, 3, 5, 3 } } }, CEDAR, M.WoodPlanks)
	local hBI = CB - F2
	W(f, { name = "InnerB", axis = "z", line = -12, a = -17.5, b = -3.5, y0 = F2, h = hBI, floor = F2 }, WHITE, M.Plaster)
	W(f, { name = "InnerB", axis = "z", line = -24, a = -17.5, b = -3.5, y0 = F2, h = hBI, floor = F2 }, WHITE, M.Plaster)
	W(f, { name = "InnerB", axis = "x", line = -3, a = -37.5, b = -12.5, y0 = F2, h = hBI, floor = F2,
		doors = { { -30, -25.5, 8.2, -1, { color = DARK } }, { -19.5, -15, 8.2, -1, { color = DARK } } }, doorName = "BedDoor" }, WHITE, M.Plaster)
	W(f, { name = "InnerB", axis = "x", line = 3, a = -37.5, b = 0.5, y0 = F2, h = hBI, floor = F2,
		doors = { { -18, -13.5, 8.2, 1, { color = DARK } }, { -7, -2.5, 8.2, 1, { color = DARK } } }, doorName = "SuiteDoor" }, WHITE, M.Plaster)
	W(f, { name = "InnerB", axis = "z", line = -26, a = 3.5, b = 17.5, y0 = F2, h = hBI, floor = F2,
		doors = { { 12.5, 17.0, 8.2, -1, { color = DARK } } }, doorName = "EnsuiteDoor" }, WHITE, M.Plaster)
	W(f, { name = "InnerB", axis = "z", line = -12, a = 3.5, b = 17.5, y0 = F2, h = hBI, floor = F2 }, WHITE, M.Plaster)
	box(f, "RoofB", -37.5, CB, -17.5, 0.5, CB + 0.9, 17.5, CONC, M.Concrete)
	for _, c in ipairs({ { -38.6, -18.6, 1.6, -17.4 }, { -38.6, 17.4, 1.6, 18.6 }, { -38.6, -17.4, -37.4, 17.4 }, { 0.4, -17.4, 1.6, 17.4 } }) do box(f, "Coping", c[1], CB + 2.2, c[2], c[3], CB + 2.45, c[4], DARK, M.Metal) end
	PB.stairRail(st, V(-4.65, F2, -17.15), V(-4.65, F2, -4.85))
	box(f, "Canopy", 28.5, CA - 0.2, -23.5, 31, CA + 0.4, 23.5, CONC, M.Concrete)
	for _, z in ipairs({ -23.2, 23.2 }) do box(f, "Fin", 28.5, G, z - 0.3, 31, CA - 0.2, z + 0.3, CONC, M.Concrete) end
	return f
end

---------------------------------------------------------------------------------------------- rooms
function BL.rooms(house)
	local R = HK.model(house, "Rooms")
	do
		local m, g = HK.model(R, "Living"), "BL_Living"
		HL.kitchen(m, at(1.75, F, -8.05, "+x"), 17.9, DARK, WHITE, g)
		HK.fridge(m, at(1.9, F, 2.6, "+x"))
		box(m, "Pantry", 0.5, F, 4.2, 2.5, F + 8.4, 15.6, DARK, M.SmoothPlastic)
		for _, z in ipairs({ 7.0, 9.9, 12.8 }) do box(m, "PantrySeam", 2.5, F + 0.2, z - 0.03, 2.56, F + 8.2, z + 0.03, Color3.fromRGB(70, 72, 76), M.SmoothPlastic, { nc = true }) end
		local isl = HL.island(m, CFrame.new(10.6, F, -2.0) * CFrame.Angles(0, math.rad(90), 0), 8, 3, WHITE, DARK, DARK)
		for _, c in ipairs(isl:GetChildren()) do if c:IsA("Model") then c:Destroy() end end
		for _, z in ipairs({ -5, 1 }) do HK.pendant(m, g, 10.3, CA, z, 3.6, Color3.fromRGB(255, 220, 160)) end
		local dt = HL.diningTable(m, CFrame.new(18, F, -14.4), 9, 3.4, 3, OAKF, LINEN)
		for _, c in ipairs(dt:GetChildren()) do if c:IsA("Model") and c.Name:match("Chair") then c:Destroy() end end
		for _, p in ipairs(dt:GetDescendants()) do if p.Name == "Runner" then p:Destroy() elseif p.Name == "PedestalCap" then p.CFrame = p.CFrame * CFrame.new(0, -0.04, 0) end end
		HL.bench(m, at(18, F, -17.0, "+z"), 9, TEAL)
		HL.bench(m, at(18, F, -11.8, "-z"), 9, TEAL)
		HK.pendant(m, g, 15.5, CA, -14.4, 3.4, Color3.fromRGB(255, 220, 160))
		HK.pendant(m, g, 20.5, CA, -14.4, 3.4, Color3.fromRGB(255, 220, 160))
		HL.sofa(m, at(18.9, F, 11.2, "+x"), 6.4, LINEN, OCHRE)
		HK.fireplace(m, at(15.0, F, 22.5, "-z"), 4, g)
		HL.rug(m, at(22.5, F, 11.2, "-x"), 7, 8, LINEN, TEAL)
		HL.art(m, at(15.0, F + 7.0, 22.38, "-z"), 4, 2, 701)
		for _, x in ipairs({ 8, 22 }) do HK.ceilingLight(m, g, x, CA, 8, 16) end
		HK.ceilingLight(m, g, 22, CA, -4, 16)
		sw(m, g, 27.44, F + 4.5, -21.0, "-x", "Living lights")
	end
	do
		local m, g = HK.model(R, "StairHall"), "BL_StairHall"
		HL.art(m, at(-11.38, F + 6.4, -19, "+x"), 3, 2, 702)
		HK.ceilingLight(m, g, -6, CA, -19.5, 12)
		sw(m, g, -0.56, F + 4.5, -16.8, "-x", "Hall lights")
		local b, gb = HK.model(R, "Powder"), "BL_Powder"
		PB.wallToilet(b, at(-10.75, F, -4.5, "-z"))
		HL.vanity(b, at(-8.0, F, -5.6, "-z"), 3.8, gb)
		HK.ceilingLight(b, gb, -8.5, CA, -9.5, 10)
		sw(b, gb, -6.56, F + 4.5, -12.5, "-x", "Lights")
	end
	do
		local m, g = HK.model(R, "Media"), "BL_Media"
		HL.sofa(m, at(-9.6, F, 9.5, "+x"), 9, DARK, OCHRE)
		HK.tv(m, at(-0.65, F + 5, 9.5, "-x"), 8, g)
		HL.rug(m, at(-5, F, 9.5, "-x"), 7, 10, LINEN, DARK)
		HK.ceilingLight(m, g, -6, CA, 3, 12)
		HK.ceilingLight(m, g, -6, CA, 16, 12)
		sw(m, g, -0.56, F + 4.5, 15.2, "-x", "Media room lights")
	end
	do
		local m, g = HK.model(R, "Landing"), "BL_Landing"
		HK.bookshelf(m, at(-8.425, F2, -16.8, "+z"), 6.1, 8, OAKF)
		HL.rug(m, at(-18, F2, 0, "-z"), 30, 3.6, LINEN, TEAL)
		HL.art(m, at(-37.38, F2 + 6.6, 0, "+x"), 2.6, 2.4, 703)
		for _, x in ipairs({ -30, -18, -6 }) do HK.ceilingLight(m, g, x, CB, 0, 12) end
		sw(m, g, 0.44, F2 + 4.5, -2.6, "-x", "Hall lights")
	end
	do
		local m, g = HK.model(R, "Bedroom2"), "BL_Bed2"
		HL.bed(m, at(-34.7, F2, -14.1, "+z"), 5, 5.4, OAKF, LINEN, TEAL)
		HL.nightstand(m, at(-30.95, F2, -16.65, "+z"), OAKF, g)
		HL.wardrobe(m, at(-33.95, F2, -4.6, "-z"), 7.0, 8, OAKF)
		HK.ceilingLight(m, g, -30, CB, -10, 12)
		sw(m, g, -24.56, F2 + 4.5, -5.2, "-x", "Lights")
	end
	do
		local m, g = HK.model(R, "Bedroom3"), "BL_Bed3"
		HL.bed(m, at(-20.7, F2, -14.1, "+z"), 5, 5.4, OAKF, LINEN, OCHRE)
		HL.wardrobe(m, at(-21.75, F2, -4.6, "-z"), 3.5, 8, OAKF)
		HK.ceilingLight(m, g, -18, CB, -10, 12)
		sw(m, g, -12.56, F2 + 4.5, -5.2, "-x", "Lights")
	end
	do
		local m, g = HK.model(R, "Master"), "BL_Master"
		HL.bed(m, at(-15.5, F2, 14.1, "-z"), 5.4, 5.4, DARK, LINEN, OCHRE)
		HL.nightstand(m, at(-19.45, F2, 16.65, "-z"), DARK, g)
		HL.sofa(m, at(-21.95, F2, 5.4, "+z"), 6.94, TEAL, OCHRE)
		HL.art(m, at(-15.5, F2 + 7.0, 17.38, "-z"), 3.4, 1.6, 704)
		HK.ceilingLight(m, g, -19, CB, 10, 14)
		sw(m, g, -13.06, F2 + 4.5, 3.56, "+z", "Bedroom lights")
	end
	do
		local m, g = HK.model(R, "Ensuite"), "BL_Ensuite"
		local tub = HL.bathtub(m, CFrame.new(-36.1, F2, 8.475), 5.95, 2.8, g)
		VS.tubDeck(m, tub, -37.5, 3.5, -34.7, 5.5, F2)
		HL.shower(m, at(-34.475, F2, 14.475, "+x"), 6.05, g)
		HL.vanity(m, at(-30.6, F2, 4.6, "+z"), 7.9, g, true)
		PB.wallToilet(m, at(-26.5, F2, 6.45, "-x"))
		HK.ceilingLight(m, g, -31, CB, 10, 12)
		sw(m, g, -26.56, F2 + 4.5, 11.0, "-x", "Lights")
	end
	do
		local m, g = HK.model(R, "Bath"), "BL_Bath"
		local tub = HL.bathtub(m, CFrame.new(-7.275, F2, 16.1) * CFrame.Angles(0, math.rad(90), 0), 5.95, 2.8, g)
		VS.tubDeck(m, tub, -11.5, 14.7, -10.25, 17.5, F2)
		HL.shower(m, at(-1.9, F2, 15.1, "-z"), 4.8, g)
		HL.vanity(m, at(-10.4, F2, 4.8, "+x"), 2.4, g)
		PB.wallToilet(m, at(-11.5, F2, 6.85, "+x"))
		box(m, "Cupboard", -11.5, F2, 7.6, -9.35, F2 + 7.4, 14.7, WHITE, M.Wood)
		HK.ceilingLight(m, g, -5, CB, 9, 12)
		sw(m, g, -7.6, F2 + 4.5, 3.56, "+z", "Lights")
	end
	return R
end

---------------------------------------------------------------------------------------------- build
function BL.build(hs)
	HS = hs
	local L = HS.L
	HK, HL, PB, VS = L.HK, L.HL, L.PB, L.VS
	P = HK.P
	local S = BL.SPOT
	local T = HS.frame(V(0, 0, 0), V(S.x, S.y, S.z), S.rot)
	BL.T = T
	local a0, a1, c0, c1 = HS.rect(T, -12, 40.4, -36.4, 36.4)
	HS.addShape({ kind = "pad", name = "BlocksLower", x0 = a0, x1 = a1, z0 = c0, z1 = c1, y = S.y })
	local u0, u1, v0, v1 = HS.rect(T, -40.4, -12, -36.4, 36.4)
	HS.addShape({ kind = "pad", name = "BlocksUpper", x0 = u0, x1 = u1, z0 = v0, z1 = v1, y = S.y + G2 })
	local d = HS.prepDrive({ name = "Blocks", road = BL.DRIVE.road, pts = BL.DRIVE.pts, yEnd = S.y, w = BL.DRIVE.w })
	HS.driveShape(d)
	BL.drive = d
	local bx0, bx1 = math.min(a0, u0) - 44, math.max(a1, u1) + 44
	local bz0, bz1 = math.min(c0, v0) - 44, math.max(c1, v1) + 44
	for _, p in ipairs(d.dense) do bx0 = math.min(bx0, p.X - 30); bx1 = math.max(bx1, p.X + 30); bz0 = math.min(bz0, p.Z - 30); bz1 = math.max(bz1, p.Z + 30) end
	HS.writeTerrain(bx0, bz0, bx1, bz1)
	HS.pressRoads(bx0, bz0, bx1, bz1)
	local p0, p1, q0, q1 = HS.rect(T, 3.6, 26.4, 25.6, 33.4)
	HS.pool(p0, p1, q0, q1, S.y - 5, S.y - 0.3)
	local house = L.HH.root("TheBlocks")
	for _, step in ipairs({ "site", "shell", "rooms" }) do BL[step](house); task.wait() end
	HS.flatDecor(house)
	HS.place(house, T)
	-- box A stands against the upper pad: no terrain inside it (round 43c)
	HS.carve("BlocksBoxA", T * CFrame.new(6, (0.5 + G2 - 0.75) / 2, 0), V(44, G2 - 1.25, 46.2))
	HS.clearMouth(d)
	HS.buildDrive(house:FindFirstChild("Site"), d, { color = CONC2, mat = M.Concrete, kerb = CONC, kerbMat = M.Concrete, noKerbEnd = 0 })
	return house
end

return BL
