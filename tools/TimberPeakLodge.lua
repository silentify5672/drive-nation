-- Timber Peak Lodge v2 (round 43): a mountain lodge on the high hill's west slope, LOCAL coordinates (plot centre =
-- origin, pad level 0, local +x = the gate, south towards the back road), moved into place by HouseSites. Log walls,
-- a stone chimney, a steep shingle roof, a double-height great room with a glazed gable over the view (local -z), an
-- open stair up to a gallery that looks down into it, a wraparound deck with a hot tub. Rooms laid out for a 3.5-stud
-- walker: furniture flush to walls or 4.6+ studs from anything.
local TP = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, HS, P
TP.NAME = "TimberPeakLodge"
TP.SPOT = { x = 1322, y = 14, z = 332, rot = 90 } -- local +x -> world -z
TP.DRIVE = { road = "Rich_BackRoad", pts = { V(1349, 0, 259), V(1334, 0, 270), V(1323.5, 0, 279), V(1322, 0, 285), V(1322, 0, 291.4) }, w = 8 }
local G, F = 0, 0.8
local F2 = 11.2
local CG = F2 - 0.6
local WT = 20.4 -- top of the walls (eaves)
local CU = WT - 0.2
local RX, RY = -9, WT + 18 -- ridge line (along z) and its height

local LOG = Color3.fromRGB(150, 98, 58)
local LOG2 = Color3.fromRGB(124, 80, 46)
local STONE = Color3.fromRGB(128, 124, 116)
local SHINGLE = Color3.fromRGB(70, 78, 70)
local PINE = Color3.fromRGB(196, 150, 100)
local DARK = Color3.fromRGB(44, 38, 34)
local RED = Color3.fromRGB(150, 50, 40)
local CREAM = Color3.fromRGB(232, 220, 196)
local MOSS = Color3.fromRGB(84, 104, 66)
local GRAVEL = Color3.fromRGB(150, 144, 132)

local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function W(f, sp, color, mat) sp.color = color or LOG; sp.mat = mat or M.Wood; return VS.wall(f, sp) end
local function plank(parent, name, a, b, w, th, color, mat, o) return P(parent, name, V(w, th, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), color, mat, o) end
local function rail(parent, a, b, y) PB.stairRail(parent, V(a.X, y, a.Z), V(b.X, y, b.Z), { name = "Rail" }) end
-- log-cabin texture: dark lines every 1.1 studs on a wall's outer face
local function logLines(parent, axis, line, out, a, b, y0, y1)
	for y = y0 + 1.1, y1 - 0.3, 1.1 do
		if axis == "x" then box(parent, "LogLine", a, y - 0.06, line + out * 0.5, b, y + 0.06, line + out * 0.56, LOG2, M.Wood, { nc = true })
		else box(parent, "LogLine", line + out * 0.5, y - 0.06, a, line + out * 0.56, y + 0.06, b, LOG2, M.Wood, { nc = true }) end
	end
end

---------------------------------------------------------------------------------------------- site
-- plot x -40..40 (+x = gate), z -40..40; house x -26..8, z -24..24; the deck over the view at z -24..-34
function TP.site(house)
	local f = HK.model(house, "Site")
	local rng = Random.new(91)
	-- split-rail fence round the plot, a timber gate frame at x 40
	local fc = HK.model(f, "Fence")
	local function fence(a, b)
		local d = (b - a)
		local n = math.max(1, math.floor(d.Magnitude / 6))
		for k = 0, n do local p = a + d * (k / n); box(fc, "FencePost", p.X - 0.3, G - 1, p.Z - 0.3, p.X + 0.3, G + 4, p.Z + 0.3, LOG2, M.Wood) end
		for _, y in ipairs({ 1.6, 3.2 }) do plank(fc, "FenceRail", V(a.X, G + y, a.Z), V(b.X, G + y, b.Z), 0.25, 0.35, LOG, M.Wood) end
	end
	fence(V(40, 0, -40), V(40, 0, -7.2)); fence(V(40, 0, 7.2), V(40, 0, 40))
	fence(V(-40, 0, -40), V(40, 0, -40)); fence(V(-40, 0, 40), V(40, 0, 40)); fence(V(-40, 0, -40), V(-40, 0, 40))
	local gt = HK.model(f, "Gate")
	for _, z in ipairs({ -6, 6 }) do box(gt, "GatePost", 39.4, G - 1, z - 0.6, 40.6, G + 9.6, z + 0.6, LOG2, M.Wood) end
	box(gt, "GateBeam", 39.2, G + 9.6, -7, 40.8, G + 10.6, 7, LOG2, M.Wood)
	box(gt, "GateSign", 40.6, G + 7.6, -3.4, 40.8, G + 9.6, 3.4, PINE, M.Wood)
	-- gravel court and a timber carport (open sides) with two cars
	box(f, "Court", 9, G - 0.25, -6, 39.4, G, 39.6, GRAVEL, M.Pebble)
	box(f, "Path", 8, G - 0.25, -6, 9, G + 0.05, 24, GRAVEL, M.Pebble)
	local cp = HK.model(f, "Carport")
	for _, x in ipairs({ 18.5, 37.5 }) do for _, z in ipairs({ 18.5, 37.5 }) do box(cp, "CarportPost", x - 0.4, G, z - 0.4, x + 0.4, G + 9, z + 0.4, LOG2, M.Wood) end end
	plank(cp, "CarportRoof", V(28, G + 9.8, 17.2), V(28, G + 11.4, 28), 21, 0.5, SHINGLE, M.Slate)
	plank(cp, "CarportRoof", V(28, G + 9.8, 38.8), V(28, G + 11.4, 28), 21, 0.5, SHINGLE, M.Slate)
	for _, z in ipairs({ 18.5, 37.5 }) do box(cp, "CarportBeam", 17.8, G + 9, z - 0.35, 38.2, G + 9.7, z + 0.35, LOG2, M.Wood) end
	box(cp, "CarportRidge", 17.8, G + 10.4, 27.7, 38.2, G + 11.2, 28.3, LOG2, M.Wood)
	HK.ceilingLight(cp, "TP_Carport", 23, G + 10.4, 28, 16)
	HK.ceilingLight(cp, "TP_Carport", 33, G + 10.4, 28, 16)
	sw(cp, "TP_Carport", 18.5, G + 4.5, 18.06, "-z", "Carport lights")
	HK.displayCar(cp, CFrame.new(23, G, 28), "Highland")
	HK.displayCar(cp, CFrame.new(33, G, 28), "Dune")
	-- the deck over the view (z -24..-35), steps down to the garden, a hot tub, chairs
	local dk = HK.model(f, "Deck")
	box(dk, "DeckFloor", -26, G - 0.4, -35, 8, F, -24.6, PINE, M.WoodPlanks)
	box(dk, "DeckFloor", 8.6, G - 0.4, -35, 14, F, -6, PINE, M.WoodPlanks)
	rail(dk, V(-25.6, 0, -34.6), V(13.6, 0, -34.6), F)
	rail(dk, V(-25.6, 0, -34.6), V(-25.6, 0, -25.0), F)
	rail(dk, V(13.6, 0, -34.6), V(13.6, 0, -12), F)
	box(dk, "TubSurround", 6, F, -33.8, 13, F + 2.6, -26.8, LOG2, M.Wood)
	box(dk, "TubWater", 6.6, F + 2.1, -33.2, 12.4, F + 2.45, -27.4, Color3.fromRGB(90, 200, 235), M.Glass, { t = 0.3 })
	for _, x in ipairs({ -4, 1 }) do HL.lounger(dk, at(x, F, -30.3, "-z"), CREAM) end
	-- pines round the edges
	for _, q in ipairs({ { -36, -36 }, { -36, -12 }, { -36, 12 }, { -36, 34 }, { -14, 36 }, { 2, 36 }, { 26, -36 }, { 36, -22 } }) do
		local m = HK.model(f, "Pine")
		HL.vcyl(m, "PineTrunk", 6, 0.9, CFrame.new(q[1], G - 0.2, q[2]), Color3.fromRGB(96, 70, 50), M.Wood)
		for k = 0, 3 do
			local cone = P(m, "PineNeedles", V(5 - k, 3.4, 5 - k), CFrame.new(q[1], G + 4.6 + k * 2.4, q[2]), Color3.fromRGB(40, 78, 48), M.Grass, { nc = true })
			local sm = Instance.new("SpecialMesh"); sm.MeshType = Enum.MeshType.Sphere; sm.Parent = cone
		end
	end
	return f
end

---------------------------------------------------------------------------------------------- the house
function TP.shell(house)
	local f = HK.model(house, "House")
	box(f, "Plinth", -26.6, G - 1.5, -24.6, 8.6, F - 0.4, 24.6, STONE, M.Slate)
	box(f, "Floor", -26, F - 0.4, -24, 8, F, 24, PINE, M.WoodPlanks)
	local y0 = F - 0.4
	local H1 = WT - y0
	------------------------------------------------ outer walls (logs), the glazed gable over the great room
	W(f, { name = "LogWall", axis = "z", line = 8, a = -24.5, b = 24.5, y0 = y0, h = H1, floor = F,
		wins = { { -18, 4, 3, 5 }, { -10, 4, 3, 5 }, { 3, 3, 3.5, 4.5 }, { -18, 3, F2 - F + 3, 4.5 }, { 7, 3, F2 - F + 3, 4.5 }, { 19, 3, F2 - F + 3, 4.5 } },
		doors = { { 13, 17.5, 8.6, -1, { double = true, color = RED } } }, doorName = "FrontDoor" })
	W(f, { name = "LogWall", axis = "z", line = -26, a = -24.5, b = 24.5, y0 = y0, h = H1, floor = F,
		wins = { { -21, 3, 3, 5 }, { -7, 3, 3, 5 }, { 16, 3, 3, 5 }, { -14, 3, F2 - F + 3, 4.5 }, { 18, 3, F2 - F + 3, 4.5 } } })
	W(f, { name = "LogWall", axis = "x", line = 24, a = -25.5, b = 7.5, y0 = y0, h = H1, floor = F,
		wins = { { -18, 3, 3, 4.5 }, { 2, 3, 3, 4.5 }, { -20, 3, F2 - F + 3, 4.5 }, { 2, 3, F2 - F + 3, 4.5 } } })
	-- the view gable: posts and big glass panes floor to ceiling, a door to the deck
	W(f, { name = "GlassGable", axis = "x", line = -24, a = -25.5, b = 7.5, y0 = y0, h = H1, floor = F,
		wins = { { -21.5, 5, 0.3, 18 }, { -9, 5, 0.3, 18 }, { -3.2, 5, 0.3, 18 }, { 2.7, 5, 0.3, 18 } },
		doors = { { -17.5, -13, 8.6, -1, { double = true, glass = true, color = DARK } } }, doorName = "DeckDoor" }, LOG2)
	logLines(f, "z", 8, 1, -24.5, 24.5, y0, WT)
	logLines(f, "z", -26, -1, -24.5, 24.5, y0, WT)
	logLines(f, "x", 24, 1, -25.5, 7.5, y0, WT)
	------------------------------------------------ ground-floor inner walls
	local hI = CG - y0
	W(f, { name = "InnerWall", axis = "x", line = 10, a = -25.5, b = 7.5, y0 = y0, h = hI, floor = F,
		doors = { { -9.6, -5.1, 8.2, 1, { color = LOG2 } }, { -21.5, -17, 8.2, -1, { color = LOG2 } }, { 1, 5.5, 8.2, -1, { color = LOG2 } } }, doorName = "HallDoor" }, PINE)
	W(f, { name = "InnerWall", axis = "z", line = -12, a = 10.5, b = 23.5, y0 = y0, h = hI, floor = F }, PINE)
	W(f, { name = "InnerWall", axis = "z", line = -2, a = 10.5, b = 23.5, y0 = y0, h = hI, floor = F }, PINE)
	------------------------------------------------ upper floor (over z -4..24; the great room is open to the roof)
	box(f, "UpperSlab", -26, CG, -4, 8, F2 - 0.3, 24, LOG2, M.Wood)
	box(f, "FloorU", -26, F2 - 0.3, -4, 8, F2, 24, PINE, M.WoodPlanks)
	for x = -22.5, 4.5, 3 do box(f, "CeilingBeam", x - 0.3, CG - 0.6, -3.9, x + 0.3, CG - 0.02, 9.4, LOG2, M.Wood, { nc = true }) end
	-- gallery rail along the edge over the great room (the stair arrives at x 3..7.5)
	rail(f, V(-25.0, 0, -4.35), V(2.6, 0, -4.35), F2)
	-- tie beams across the roof (the gallery lights hang from the first)
	for _, z in ipairs({ -1.5, -12.5, -21.5 }) do box(f, "TieBeam", -23.38, WT + 1.7, z - 0.3, 5.38, WT + 2.3, z + 0.3, LOG2, M.Wood) end
	local hU = CU - F2 - 0.06
	W(f, { name = "InnerWallU", axis = "x", line = 1, a = -25.5, b = 7.5, y0 = F2, h = hU, floor = F2,
		doors = { { -17, -12.5, 8, 1, { color = LOG2 } }, { -2, 2.5, 8, 1, { color = LOG2 } } }, doorName = "BedDoor" }, PINE)
	W(f, { name = "InnerWallU", axis = "z", line = -5.5, a = 1.5, b = 23.5, y0 = F2, h = hU, floor = F2 }, PINE)
	W(f, { name = "InnerWallU", axis = "x", line = 13.5, a = -25.5, b = -6, y0 = F2, h = hU, floor = F2,
		doors = { { -12.5, -8, 8, 1, { color = LOG2 } }, { -20, -15.5, 8, -1, { color = LOG2 } } }, doorName = "SuiteDoor" }, PINE)
	W(f, { name = "InnerWallU", axis = "z", line = -14, a = 14, b = 23.5, y0 = F2, h = hU, floor = F2 }, PINE)
	W(f, { name = "InnerWallU", axis = "x", line = 13.5, a = -5, b = 7.5, y0 = F2, h = hU, floor = F2,
		doors = { { -4.5, 0, 8, 1, { color = LOG2 } } }, doorName = "Bed2BathDoor" }, PINE)
	box(f, "UpperCeiling", -25.5, CU - 0.06, 1.5, 7.5, CU, 23.5, CREAM, M.Plaster, { nc = true })
	------------------------------------------------ open stair in the great room (x 3..7.5, rising +z from -17 to -4)
	local st = HK.model(f, "Stair")
	local n = 13
	local rise = (F2 - F) / n
	local SF, SE = -17, -4
	local tr = (SE - SF) / n
	for i = 1, n do
		local z0 = SF + (i - 1) * tr
		box(st, "StairTread", 3, F + rise * i - 0.5, z0, 7.5, F + rise * i, z0 + tr, PINE, M.Wood)
		box(st, "StairRiser", 3, F + rise * (i - 1), z0, 7.5, F + rise * i - 0.5, z0 + 0.25, LOG2, M.Wood)
	end
	box(st, "Stringer", 7.5, F, SF, 7.6, F2, SE, LOG2, M.Wood, { nc = true })
	PB.stairRail(st, V(2.7, F, SF + 0.6), V(2.7, F2 - rise, SE - 1.0), { skipNewel = { false, true } })
	-- (the space under the stair is closed with log panelling)
	plank(st, "UnderStair", V(3.0, F, SF + 0.3), V(3.0, F2 - 0.8, SE), 0.2, 0.2, LOG2, M.Wood, { nc = true })
	box(st, "UnderStairWall", 3, F, SF + 3 * tr, 3.2, F + 3 * rise - 0.6, SE, LOG2, M.Wood)
	------------------------------------------------ roof: steep shingle planes, gables, ridge, stone chimney
	local rf = HK.model(f, "Roof")
	local run = 8 - RX + 1.4
	plank(rf, "RoofShingles", V(9.4, WT - 1.4, 0), V(RX, RY, 0), 51, 0.7, SHINGLE, M.Slate)
	plank(rf, "RoofShingles", V(-27.4, WT - 1.4, 0), V(RX, RY, 0), 51, 0.7, SHINGLE, M.Slate)
	box(rf, "Ridge", RX - 0.6, RY - 0.2, -25.5, RX + 0.6, RY + 0.5, 25.5, DARK, M.Wood)
	HS.tri3(rf, V(8, WT, 23.5), V(-26, WT, 23.5), V(RX, RY - 0.8, 23.5), 1, LOG, M.Wood, "Gable")
	-- the glazed gable's triangle: timber frame and glass
	HS.tri3(rf, V(7.6, WT, -24.05), V(-25.6, WT, -24.05), V(RX, RY - 1.2, -24.05), 0.12, Color3.fromRGB(170, 200, 214), M.Glass, "GableGlass")
	for _, p in ipairs(rf:GetDescendants()) do if p:IsA("BasePart") and p.Name == "GableGlass" then p.Transparency = 0.45 end end
	for _, c in ipairs({ { -18, 0.42 }, { 0, 0.42 } }) do
		box(rf, "GablePost", c[1] - 0.3, WT, -24.4, c[1] + 0.3, WT + (RY - WT) * (1 - math.abs(c[1] - RX) / 17) - 0.5, -23.6, LOG2, M.Wood)
	end
	box(rf, "GablePost", RX - 0.3, WT, -24.4, RX + 0.3, RY - 0.9, -23.6, LOG2, M.Wood)
	box(rf, "GableBeam", -25.5, WT - 0.4, -24.4, 7.5, WT + 0.12, -23.6, LOG2, M.Wood)
	for _, s in ipairs({ -1, 1 }) do plank(rf, "Bargeboard", V(RX + s * 18.4, WT - 1.2, -24.9), V(RX, RY + 0.3, -24.9), 0.5, 0.9, LOG2, M.Wood) end
	box(rf, "Chimney", -30.2, G - 1, -17.5, -26.6, RY + 2.5, -10.5, STONE, M.Slate)
	box(rf, "ChimneyCap", -30.6, RY + 2.5, -18, -26.2, RY + 3.1, -10, DARK, M.Slate)
	return f
end

---------------------------------------------------------------------------------------------- rooms
function TP.rooms(house)
	local R = HK.model(house, "Rooms")
	------------------------------------------------ great room (x -25.5..7.5, z -23.5..-4), open to the roof
	do
		local m, g = HK.model(R, "GreatRoom"), "TP_Great"
		HK.fireplace(m, at(-25.5, F, -14, "+x"), 4, g)
		box(m, "Hearth", -25.5, F - 0.02, -18, -22.6, F + 0.18, -10, STONE, M.Slate)
		HL.sofa(m, at(-14.8, F, -14, "-x"), 9, Color3.fromRGB(150, 60, 46), CREAM)
		HL.rug(m, at(-18.6, F, -14, "-x"), 6, 9, CREAM, RED)
		HL.art(m, at(-25.38, F + 9.4, -14, "+x"), 4, 2.6, 801)
		HL.rug(m, at(-4, F, -14, "-z"), 10, 8, CREAM, MOSS)
		for _, q in ipairs({ { -12, -9 }, { -12, -19 }, { -1, -9 }, { -1, -19 } }) do HK.pendant(m, g, q[1], WT + 4, q[2], 7, Color3.fromRGB(255, 214, 150)) end
		sw(m, g, 7.44, F + 4.5, -20.4, "-x", "Great room lights")
	end
	------------------------------------------------ kitchen + dining (x -25.5..7.5, z -4..9.5), open to the great room
	do
		local m, g = HK.model(R, "Kitchen"), "TP_Kitchen"
		HL.kitchen(m, at(-24.25, F, 3.8, "+x"), 11.2, MOSS, CREAM, g)
		HK.fridge(m, at(-24.1, F, -3.5, "+x"))
		local dt = HL.diningTable(m, CFrame.new(-9.5, F, 1.4), 9, 3.4, 3, LOG2, CREAM)
		for _, c in ipairs(dt:GetChildren()) do if c:IsA("Model") and c.Name:match("Chair") then c:Destroy() end end
		for _, p in ipairs(dt:GetDescendants()) do if p.Name == "Runner" then p:Destroy() elseif p.Name == "PedestalCap" then p.CFrame = p.CFrame * CFrame.new(0, -0.04, 0) end end
		HL.bench(m, at(-9.5, F, -1.2, "+z"), 9, LOG)
		HL.bench(m, at(-9.5, F, 4.0, "-z"), 9, LOG)
		for _, x in ipairs({ -12, -7 }) do HK.pendant(m, g, x, CG, 1.4, 3.4, Color3.fromRGB(255, 214, 150)) end
		HK.pendant(m, g, -20, CG, 1.4, 3.4, Color3.fromRGB(255, 214, 150))
		sw(m, g, -25.44, F + 4.5, 9.0 - 0.3, "+x", "Kitchen lights")
	end
	------------------------------------------------ entry hall (x -1.5..7.5, z 10.5..23.5)
	do
		local m, g = HK.model(R, "Entry"), "TP_Entry"
		HL.bench(m, at(-0.6, F, 20.0, "+x"), 7, RED)
		for k = 0, 3 do box(m, "CoatHook", -1.48, F + 6.2, 17.6 + k * 1.6, -1.3, F + 6.4, 14.8 + k * 1.6, DARK, M.Metal, { nc = true }) end
		HL.rug(m, at(3, F, 17, "-x"), 4.5, 8, RED, CREAM)
		HK.ceilingLight(m, g, 3, CG, 17, 12)
		sw(m, g, 7.44, F + 4.5, 11.6, "-x", "Hall lights")
	end
	------------------------------------------------ guest bedroom (x -25.5..-12.5, z 10.5..23.5)
	do
		local m, g = HK.model(R, "Guest"), "TP_Guest"
		HL.bed(m, at(-22.88, F, 20.1, "-z"), 5, 5.4, LOG2, CREAM, MOSS)
		HL.nightstand(m, at(-19.13, F, 22.65, "-z"), LOG2, g)
		HL.wardrobe(m, at(-13.6, F, 13.6, "-x"), 6, 8, LOG2)
		HK.ceilingLight(m, g, -19, CG, 16, 12)
		sw(m, g, -21.0, F + 4.5, 10.56, "+z", "Lights")
	end
	------------------------------------------------ guest bathroom (x -11.5..-2.5, z 10.5..23.5)
	do
		local m, g = HK.model(R, "GuestBath"), "TP_GuestBath"
		HL.shower(m, at(-9.0, F, 21.0, "-z"), 5, g)
		PB.wallToilet(m, at(-5.75, F, 23.5, "-z"))
		HL.vanity(m, at(-3.75, F, 22.4, "-z"), 2.3, g)
		HL.plant(m, at(-3.6, F, 11.6, "+z"), 4.5)
		HK.ceilingLight(m, g, -7, CG, 16, 10)
		sw(m, g, -11.44, F + 4.5, 17.2, "+x", "Lights")
	end
	------------------------------------------------ gallery (upstairs, z -4..1)
	do
		local m, g = HK.model(R, "Gallery"), "TP_Gallery"
		HL.art(m, at(-8, F2 + 5.6, 0.88, "-z"), 5, 2.8, 803)
		HL.art(m, at(-20, F2 + 5.6, 0.88, "-z"), 3.4, 2.4, 804)
		for _, x in ipairs({ -20, -8, 3 }) do HK.ceilingLight(m, g, x, WT + 1.7, -1.5, 14) end
		sw(m, g, 7.44, F2 + 4.5, -0.5, "-x", "Gallery lights")
	end
	------------------------------------------------ master bedroom (x -25.5..-6, z 1.5..13)
	do
		local m, g = HK.model(R, "Master"), "TP_Master"
		HL.bed(m, at(-22.12, F2, 4.5, "+x"), 5.4, 5.4, LOG2, CREAM, RED)
		HL.console(m, at(-6.9, F2, 10.45, "-x"), 5, LOG2)
		PB.mirror(m, at(-6.12, F2 + 5.8, 10.45, "-x"), 2.6, 3)
		HL.art(m, at(-25.38, F2 + 7.0, 4.5, "+x"), 3, 1.6, 802)
		HL.rug(m, at(-14, F2, 7.25, "+x"), 6, 8, CREAM, RED)
		HK.ceilingLight(m, g, -15, CU - 0.06, 7, 14)
		sw(m, g, -11.6, F2 + 4.5, 1.56, "+z", "Bedroom lights")
	end
	------------------------------------------------ master bath (x -25.5..-14.5, z 14..23.5)
	do
		local m, g = HK.model(R, "MasterBath"), "TP_MasterBath"
		local tub = HL.bathtub(m, CFrame.new(-19.875, F2, 22.1) * CFrame.Angles(0, math.rad(90), 0), 5.95, 2.8, g)
		VS.tubDeck(m, tub, -25.5, 20.7, -22.85, 23.5, F2)
		HL.vanity(m, at(-24.4, F2, 17.35, "+x"), 6.2, g, true)
		PB.wallToilet(m, at(-14.5, F2, 19.95, "-x"))
		box(m, "Cupboard", -16.65, F2, 20.7, -14.5, F2 + 7.4, 23.5, CREAM, M.Wood)
		HK.ceilingLight(m, g, -20, CU - 0.06, 18, 10)
		sw(m, g, -19.4, F2 + 4.5, 14.06, "+z", "Lights")
	end
	------------------------------------------------ closet (x -13.5..-6, z 14..23.5)
	do
		local m, g = HK.model(R, "Closet"), "TP_Closet"
		HL.wardrobe(m, at(-9.75, F2, 22.4, "-z"), 7.4, 8, LOG2)
		HK.ceilingLight(m, g, -10, CU - 0.06, 18, 10)
		sw(m, g, -6.56, F2 + 4.5, 15.4, "-x", "Lights")
	end
	------------------------------------------------ bedroom 2 (x -5..7.5, z 1.5..13)
	do
		local m, g = HK.model(R, "Bedroom2"), "TP_Bed2"
		HL.bed(m, at(4.1, F2, 10.2, "-x"), 5, 5.4, LOG2, CREAM, MOSS)
		HL.console(m, at(-4.1, F2, 3.55, "+x"), 4, LOG2)
		HL.art(m, at(-4.38, F2 + 5.8, 3.55, "+x"), 3, 2, 805)
		HL.rug(m, at(-0.6, F2, 8.5, "+x"), 5, 6, CREAM, MOSS)
		HK.ceilingLight(m, g, 0, CU - 0.06, 7, 12)
		sw(m, g, 2.9, F2 + 4.5, 1.56, "+z", "Lights")
	end
	------------------------------------------------ bath 2 (x -5..7.5, z 14..23.5)
	do
		local m, g = HK.model(R, "Bath2"), "TP_Bath2"
		HL.shower(m, at(5.0, F2, 21.0, "-z"), 5, g)
		HL.vanity(m, at(-3.75, F2, 22.4, "-z"), 2.3, g)
		PB.wallToilet(m, at(-1.75, F2, 23.5, "-z"))
		box(m, "Cupboard", -1.0, F2, 21.35, 2.5, F2 + 7.4, 23.5, CREAM, M.Wood)
		HK.ceilingLight(m, g, 1, CU - 0.06, 18, 10)
		sw(m, g, -4.94, F2 + 4.5, 16.0, "+x", "Lights")
	end
	return R
end

---------------------------------------------------------------------------------------------- build
function TP.build(hs)
	HS = hs
	local L = HS.L
	HK, HL, PB, VS = L.HK, L.HL, L.PB, L.VS
	P = HK.P
	local S = TP.SPOT
	local T = HS.frame(V(0, 0, 0), V(S.x, S.y, S.z), S.rot)
	TP.T = T
	local x0, x1, z0, z1 = HS.rect(T, -40.4, 40.4, -40.4, 40.4)
	HS.addShape({ kind = "pad", name = "TimberPad", x0 = x0, x1 = x1, z0 = z0, z1 = z1, y = S.y })
	local d = HS.prepDrive({ name = "Timber", road = TP.DRIVE.road, pts = TP.DRIVE.pts, yEnd = S.y, w = TP.DRIVE.w })
	HS.driveShape(d)
	TP.drive = d
	local bx0, bx1, bz0, bz1 = x0 - 44, x1 + 44, z0 - 44, z1 + 44
	for _, p in ipairs(d.dense) do bx0 = math.min(bx0, p.X - 30); bx1 = math.max(bx1, p.X + 30); bz0 = math.min(bz0, p.Z - 30); bz1 = math.max(bz1, p.Z + 30) end
	HS.writeTerrain(bx0, bz0, bx1, bz1)
	HS.pressRoads(bx0, bz0, bx1, bz1)
	local house = L.HH.root("TimberPeakLodge")
	for _, step in ipairs({ "site", "shell", "rooms" }) do TP[step](house); task.wait() end
	HS.flatDecor(house)
	HS.place(house, T)
	for _, r in ipairs({ { -29.5, 11.5, -27.5, 27.5 }, { -27.5, 15.5, -36.5, -23 }, { 8, 39.6, -6, 39.6 } }) do HS.noGrass(T, r[1], r[2], r[3], r[4]) end
	HS.clearMouth(d)
	HS.buildDrive(house:FindFirstChild("Site"), d, { color = GRAVEL, mat = M.Pebble, kerb = STONE, kerbMat = M.Slate, noKerbEnd = 0 })
	return house
end

return TP
