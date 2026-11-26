-- The Overlook (round 45, stage 5): Highcrest's restaurant on the low hill's west slope, looking out over town. Dining
-- room with two rows of tables, a bar corner, glass doors to a view terrace, kitchen, two restrooms; a car park in
-- front. LOCAL coordinates (plot centre = origin, pad level 0, rot 0); the drive comes up from the back road.
local RS = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, KH, HS, P
RS.NAME = "HighcrestRestaurant"
RS.SPOT = { x = 1142, y = 16, z = -340, rot = 0 }
local G, F = 0, 0.8
local WT = 13

local STONEW = Color3.fromRGB(232, 224, 208)
local STONE = Color3.fromRGB(200, 190, 172)
local PAVE = Color3.fromRGB(214, 206, 190)
local CREAM = Color3.fromRGB(244, 238, 226)
local BRONZE = Color3.fromRGB(120, 92, 58)
local GOLD = Color3.fromRGB(200, 164, 90)
local NAVY = Color3.fromRGB(28, 40, 66)
local BURGUNDY = Color3.fromRGB(110, 28, 38)
local WALNUT = Color3.fromRGB(96, 64, 42)
local OAK = Color3.fromRGB(176, 136, 92)
local MARBLE = Color3.fromRGB(240, 238, 234)
local TEAK = Color3.fromRGB(150, 105, 65)
local WHITE = Color3.fromRGB(248, 248, 244)
local HEDGE = Color3.fromRGB(58, 104, 52)
local ASPH = Color3.fromRGB(58, 58, 62)
local STEELC = Color3.fromRGB(200, 202, 206)

local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function W(f, sp, color, mat) sp.color = color or STONEW; sp.mat = mat or M.Limestone; return VS.wall(f, sp) end
local function label(part, face, text, color)
	local sg = Instance.new("SurfaceGui"); sg.Face = face; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 40; sg.Parent = part
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1
	t.TextColor3 = color; t.Font = Enum.Font.Garamond; t.TextScaled = true; t.Text = text; t.Parent = sg
end

function RS.init(L) HK, HL, PB, VS, KH = L.HK, L.HL, L.PB, L.VS, L.KH; P = HK.P; HS = RS.HS end

-- a leather booth against a wall: wall face at x = xw, the booth runs 4.6 out from it (dir +1 / -1 along x) and from
-- z0 to z0 + 7.4: two benches with tall backs and a table with a floor-length cloth between them (solid, so the
-- booths stand in a row without any gaps)
function RS.booth(parent, xw, z0, dir, leather, rng)
	local m = HK.model(parent, "Booth")
	local xa, xb = xw, xw + dir * 4.6
	local x0, x1 = math.min(xa, xb), math.max(xa, xb)
	for _, s in ipairs({ { z0, z0 + 2 }, { z0 + 5.4, z0 + 7.4 } }) do
		box(m, "BoothSeat", x0, F, s[1], x1, F + 1.8, s[2], leather, M.Leather)
		local back = (s[1] == z0) and { z0, z0 + 0.6 } or { z0 + 6.8, z0 + 7.4 }
		box(m, "BoothBack", x0, F + 1.8, back[1], x1, F + 4.6, back[2], leather, M.Leather)
		box(m, "BoothBackCap", x0, F + 4.6, back[1], x1, F + 4.8, back[2], WALNUT, M.Wood)
	end
	box(m, "TableCloth", x0, F, z0 + 2, x1, F + 2.9, z0 + 5.4, WHITE, M.Fabric)
	box(m, "TableTop", x0, F + 2.9, z0 + 2, x1, F + 3.05, z0 + 5.4, WALNUT, M.Wood)
	local cx = (x0 + x1) / 2 + dir * 0.6
	HL.vcyl(m, "Candle", 0.6, 0.35, CFrame.new(cx, F + 3.05, z0 + 3.7), Color3.fromRGB(250, 244, 230), M.SmoothPlastic, { nc = true })
	for _, dz in ipairs({ 2.6, 4.8 }) do
		box(m, "Plate", cx - 0.6, F + 3.05, z0 + dz - 0.6, cx + 0.6, F + 3.1, z0 + dz + 0.6, Color3.fromRGB(250, 250, 250), M.SmoothPlastic, { nc = true })
	end
	-- a pendant over the table, hanging from the ceiling
	P(m, "BoothLampCord", V(0.1, WT - 0.35 - (F + 7.6), 0.1), CFrame.new(cx, (WT - 0.35 + F + 7.6) / 2, z0 + 3.7), Color3.fromRGB(30, 30, 30), M.Metal, { nc = true })
	P(m, "BoothLamp", V(1.2, 1, 1.2), CFrame.new(cx, F + 7.1, z0 + 3.7), Color3.fromRGB(255, 226, 170), M.Neon, { nc = true })
	return m
end

---------------------------------------------------------------------------------------------- site
-- plot x -28..28, z -40..40; building x -8..26, z -30..22; car park x -28..-8.6, z -40..-12; terrace x -28..-8.6, z -10..22
function RS.site(house)
	local f = HK.model(house, "Site")
	local rng = Random.new(4747)
	-- car park
	local cp = HK.model(f, "CarPark")
	box(cp, "CarParkPaving", -28.4, G - 0.3, -40.4, -8.6, G + 0.02, -11.6, ASPH, M.Asphalt)
	for _, x in ipairs({ -28.0, -19.0, -9.6 }) do box(cp, "BayLine", x - 0.15, G + 0.02, -40.2, x + 0.15, G + 0.05, -21.5, WHITE, M.SmoothPlastic, { nc = true }) end
	for i, q in ipairs({ { -23.5, "Okami" }, { -14.3, "Highland" } }) do
		HK.displayCar(cp, CFrame.new(q[1], G + 0.02, -31.0) * CFrame.Angles(0, 0, 0), q[2])
	end
	-- walk from the car park to the front door
	box(f, "FrontWalk", -8.6, G - 0.3, -40.4, 8, G + 0.04, -30.6, PAVE, M.Limestone)
	-- view terrace with tables and parasols, glass balustrade along the edge
	local te = HK.model(f, "Terrace")
	box(te, "TerraceDeck", -28.4, G - 0.3, -11.6, -8.6, F - 0.4, 22.6, PAVE, M.Limestone)
	for _, z in ipairs({ -4, 6, 16 }) do
		local tb = HK.model(te, "TerraceTable")
		HL.vcyl(tb, "TableLeg", 2.6, 0.3, CFrame.new(-19, F - 0.4, z), Color3.fromRGB(40, 40, 44), M.Metal)
		local top = P(tb, "TableTop", V(0.15, 3.4, 3.4), CFrame.new(-19, F + 2.15, z) * CFrame.Angles(0, 0, math.rad(90)), WHITE, M.Marble)
		top.Shape = Enum.PartType.Cylinder
		for _, s in ipairs({ -1, 1 }) do HK.chair(te, at(-19 + s * 2.8, F - 0.4, z, s > 0 and "-x" or "+x"), WALNUT, BURGUNDY) end
		HL.parasol(te, CFrame.new(-25.5, F - 0.4, z), BURGUNDY)
	end
	local gr = HK.model(te, "GlassRail")
	box(gr, "RailGlass", -28.3, F - 0.4, -11.4, -28.1, F + 3.2, 22.4, Color3.fromRGB(180, 210, 220), M.Glass, { t = 0.5 })
	box(gr, "RailTop", -28.4, F + 3.2, -11.5, -28, F + 3.45, 22.5, BRONZE, M.Metal)
	box(gr, "RailGlass", -28.1, F - 0.4, 22.2, -8.6, F + 3.2, 22.4, Color3.fromRGB(180, 210, 220), M.Glass, { t = 0.5 })
	box(gr, "RailTop", -28, F + 3.2, 22.1, -8.6, F + 3.45, 22.5, BRONZE, M.Metal)
	-- planters + cypresses, a sign at the drive
	for _, q in ipairs({ { -24, 30 }, { -14, 30 }, { 0, 32 }, { 14, 32 } }) do PB.cypress(f, V(q[1], G, q[2]), 12) end
	local sg = box(f, "RestaurantSign", -27.6, F + 0.6, -10.6, -27.2, F + 3.2, -4.4, NAVY, M.SmoothPlastic)
	label(sg, Enum.NormalId.Left, "THE OVERLOOK", GOLD)
	for _, z in ipairs({ -10.2, -4.8 }) do box(f, "SignPost", -27.6, F - 0.4, z - 0.2, -27.2, F + 0.6, z + 0.2, BRONZE, M.Metal) end
	return f
end

---------------------------------------------------------------------------------------------- building
function RS.shell(house)
	local f = HK.model(house, "House")
	local y0 = F - 0.4
	local H1 = WT - y0
	box(f, "Plinth", -8.6, G - 2, -30.6, 26.6, F - 0.4, 22.6, STONE, M.Limestone)
	box(f, "Floor", -8, F - 0.4, -30, 14, F, 22, Color3.fromRGB(150, 108, 72), M.WoodPlanks)
	box(f, "Floor", 14, F - 0.4, -30, 26, F, 22, Color3.fromRGB(220, 220, 216), M.Slate)
	-- west wall: tall glass over the town, doors to the terrace in the bar corner
	W(f, { name = "OuterWall", axis = "z", line = -8, a = -30.5, b = 22.5, y0 = y0, h = H1, floor = F, out = -1,
		wins = { { -25.8, 6, 1.5, 9.5 }, { -14.8, 6, 1.5, 9.5 }, { -3.8, 6, 1.5, 9.5 }, { 7.2, 6, 1.5, 9.5 }, { 20, 2.4, 1.5, 9.5 } },
		doors = { { 12.5, 17.3, 8.6, 1, { double = true, glass = true, mode = "Auto", color = BRONZE } } }, doorName = "TerraceDoor" })
	W(f, { name = "OuterWall", axis = "x", line = -30, a = -8.5, b = 26.5, y0 = y0, h = H1, floor = F, out = -1,
		wins = { { -4, 4, 2, 7.5 }, { 20, 3, 6, 3 } },
		doors = { { 0.8, 5.6, 8.6, 1, { double = true, glass = true, mode = "Auto", color = BRONZE } } }, doorName = "FrontDoor" })
	W(f, { name = "OuterWall", axis = "x", line = 22, a = -8.5, b = 26.5, y0 = y0, h = H1, floor = F, out = 1,
		wins = { { -2, 6, 1.5, 9.5 }, { 6, 6, 1.5, 9.5 }, { 20, 3, 6, 3 } } })
	W(f, { name = "OuterWall", axis = "z", line = 26, a = -29.5, b = 21.5, y0 = y0, h = H1, floor = F, out = 1 })
	-- inner walls: dining / back of house (x 14), restrooms (z -16, -2)
	local hI = WT - 0.4 - y0
	W(f, { name = "Partition", axis = "z", line = 14, a = -29.5, b = 21.5, y0 = y0, h = hI, floor = F,
		doors = { { -27.2, -22.8, 8.2, 1, { color = WALNUT } }, { -13.2, -8.8, 8.2, 1, { color = WALNUT } }, { 13.6, 18.4, 8.2, 1, { color = WALNUT } } }, doorName = "BackDoor" }, CREAM, M.Plaster)
	W(f, { name = "Partition", axis = "x", line = -16, a = 14.5, b = 25.5, y0 = y0, h = hI, floor = F }, CREAM, M.Plaster)
	W(f, { name = "Partition", axis = "x", line = -2, a = 14.5, b = 25.5, y0 = y0, h = hI, floor = F }, CREAM, M.Plaster)
	box(f, "Ceiling", -7.5, WT - 0.4, -29.5, 25.5, WT, 21.5, CREAM, M.Plaster)
	for z = -24, 18, 7 do box(f, "CeilingBeam", -7.5, WT - 1.2, z - 0.3, 13.5, WT - 0.4, z + 0.3, WALNUT, M.Wood, { nc = true }) end
	-- pitched copper roof over the dining room, flat roof over the back
	local rf = HK.model(f, "Roof")
	box(rf, "RoofPlate", -10, WT, -32, 28, WT + 0.6, 24, Color3.fromRGB(190, 184, 172), M.Concrete)
	for _, r in ipairs({ { -10, 28, -32, -31.4 }, { -10, 28, 23.4, 24 }, { -10, -9.4, -31.4, 23.4 }, { 27.4, 28, -31.4, 23.4 } }) do
		box(rf, "RoofUpstand", r[1], WT + 0.6, r[3], r[2], WT + 1.2, r[4], BRONZE, M.Metal)
	end
	for _, r in ipairs({ { -10.2, 28.2, -32.2, -32 }, { -10.2, 28.2, 24, 24.2 }, { -10.2, -10, -32, 24 }, { 28, 28.2, -32, 24 } }) do
		box(rf, "RoofFascia", r[1], WT - 0.2, r[3], r[2], WT + 0.8, r[4], BRONZE, M.Metal)
	end
	local ns = box(f, "FrontSign", -6, WT - 2.6, -30.7, 12, WT - 0.8, -30.5, NAVY, M.SmoothPlastic, { nc = true })
	label(ns, Enum.NormalId.Front, "THE OVERLOOK", GOLD)
	box(f, "DoorStep", -0.4, G + 0.04, -32.6, 6.8, F - 0.44, -30.6, STONE, M.Limestone)
	return f
end

function RS.rooms(house)
	local R = HK.model(house, "Rooms")
	local CU = WT - 0.4
	local rng = Random.new(91)
	------------------------------------------------ dining room x -7.5..13.5, z -29.5..21.5
	do
		local m, g = HK.model(R, "Dining"), "RS_Dining"
		-- west row against the glass (footprint 8.41 x 7.41 each), east row of two
		-- burgundy leather booths along both long walls (solid units, no gaps), the aisle down the middle
		for k = 0, 4 do RS.booth(m, -7.5, -29.5 + k * 7.4, 1, BURGUNDY, rng) end
		RS.booth(m, 13.5, -22.4, -1, BURGUNDY, rng)
		for k = 0, 1 do RS.booth(m, 13.5, -8.4 + k * 7.4, -1, BURGUNDY, rng) end
		-- bar corner (south): counter along the south wall with shelves of bottles
		box(m, "BarCounter", -7.5, F, 18, 4, F + 3.8, 21.5, WALNUT, M.Wood)
		box(m, "BarTop", -7.5, F + 3.8, 17.8, 4.2, F + 4.05, 21.5, Color3.fromRGB(40, 40, 44), M.Marble)
		for x = -6.5, 3, 1.5 do
			HL.vcyl(m, "Bottle", 1.1, 0.35, CFrame.new(x, F + 4.05, 20.6), Color3.fromRGB(rng:NextInteger(60, 200), rng:NextInteger(60, 160), rng:NextInteger(40, 120)), M.Glass, { nc = true })
		end
		for _, z in ipairs({ -20, -5, 10 }) do HL.chandelier(m, g, 3, CU, z, 2.4, 2) end
		HL.art(m, at(13.38, F + 6.5, -20, "-x"), 4, 3, 4701)
		HL.art(m, at(13.38, F + 6.5, 2, "-x"), 3, 4, 4702)
		sw(m, g, 6.6, F + 4.5, -29.44, "+z", "Lights")
	end
	------------------------------------------------ restrooms x 14.5..25.5
	for i, zr in ipairs({ { -29.5, -16.5 }, { -15.5, -2.5 } }) do
		local m, g = HK.model(R, "Restroom" .. i), "RS_WC" .. i
		HL.vanity(m, at(22.4, F, zr[1] + 1.1, "+z"), 6.2, g, false, WALNUT)
		PB.mirror(m, at(22.4, F + 6, zr[1] + 0.12, "+z"), 4, 3)
		PB.wallToilet(m, at(25.1, F, zr[2] - 0.9, "-x"))
		HK.ceilingLight(m, g, 20, CU, (zr[1] + zr[2]) / 2, 10)
		sw(m, g, 14.56, F + 4.5, zr[2] - 1.5, "+x", "Lights")
	end
	------------------------------------------------ kitchen x 14.5..25.5, z -1.5..21.5
	do
		local m, g = HK.model(R, "Kitchen"), "RS_Kitchen"
		HL.kitchen(m, at(24.2, F, 10, "-x"), 22.8, STEELC, Color3.fromRGB(60, 60, 64), g)
		box(m, "PrepTable", 14.5, F, -1.5, 17.5, F + 3.6, 11, STEELC, M.Metal)
		box(m, "Hood", 22, WT - 3, -1, 25.5, WT - 0.4, 18, STEELC, M.Metal)
		HK.ceilingLight(m, g, 19, CU, 4, 14)
		HK.ceilingLight(m, g, 19, CU, 15, 14)
		sw(m, g, 14.56, F + 4.5, 12, "+x", "Lights")
	end
	return R
end

---------------------------------------------------------------------------------------------- build
function RS.buildV2(hs)
	RS.HS = hs
	return hs.moveOld(RS, {
		name = "HighcrestRestaurant", oldC = V(0, 0, 0), spot = RS.SPOT,
		pads = { { -28.4, 28.4, -40.4, 40.4 } },
		drive = { road = "Rich_BackRoad", pts = { V(1036, 0, -266), V(1060, 0, -300), V(1080, 0, -335), V(1098, 0, -362), V(1113.6, 0, -366) }, w = 10, depth = 2.3 },
		style = { color = ASPH, mat = M.Asphalt, kerb = STONE, kerbMat = M.Limestone, noKerbEnd = 0 },
		fix = function(house) for _, p in ipairs(house:GetDescendants()) do if p:IsA("BasePart") and p.Name == "WinSill" then p.CFrame = p.CFrame + V(0, 0.03, 0) end end end,
		init = function(L) RS.init(L) end,
	})
end

return RS
