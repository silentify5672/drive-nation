-- Nordhus v2 (round 43): a black Scandinavian house on the slope west of the main road, LOCAL coordinates (plot centre =
-- origin, pad level 0, local +x = the gate and the road). Charred-black boards, a steep black metal roof, a fully glazed
-- west gable over the view, a vaulted pine-lined great room (living, dining, kitchen) with a wood-burning fireplace, a
-- corridor to two big bedrooms and two bathrooms. Outside: a deck, a sauna hut with a plunge pool, a woodshed, birches.
-- Rooms laid out for a 3.5-stud walker: furniture flush to walls or 4+ studs from anything.
local NH = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, HS, P
NH.NAME = "Nordhus"
NH.SPOT = { x = 1350, y = 20.3, z = -44, rot = 0 }
NH.DRIVE = { road = "Rich_MainRoad", pts = { V(1418, 0, -44), V(1406, 0, -44), V(1394.6, 0, -44) }, w = 8 }
local G, F = 0, 0.8
local WT = 11.2
local RY = WT + 14
local EAVE = 16.4
local K = (RY - (WT - 0.8)) / EAVE -- roof rise per stud
local COS = math.cos(math.atan(K))

local BLACK = Color3.fromRGB(30, 30, 32)
local BLACK2 = Color3.fromRGB(46, 46, 48)
local PINE = Color3.fromRGB(222, 196, 156)
local WHITE = Color3.fromRGB(242, 242, 238)
local GREY = Color3.fromRGB(150, 150, 150)
local WOOL = Color3.fromRGB(226, 220, 206)
local MOSS = Color3.fromRGB(110, 120, 80)
local RUST = Color3.fromRGB(176, 90, 50)
local BLUE = Color3.fromRGB(70, 96, 120)
local GLASS = Color3.fromRGB(176, 204, 214)
local STONE = Color3.fromRGB(120, 118, 112)
local GRAVEL = Color3.fromRGB(160, 156, 148)

local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function W(f, sp, color, mat) sp.color = color or BLACK; sp.mat = mat or M.Wood; return VS.wall(f, sp) end
local function plank(parent, name, a, b, w, th, color, mat, o) return P(parent, name, V(w, th, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), color, mat, o) end
-- z (distance from the ridge line) where the underside of the roof lining is at height y
local function roofZ(y, under) return (RY - y - (under or 0) / COS) / K end
-- vertical boards on an outer wall face
local function boards(parent, axis, line, out, a, b, y0, y1)
	for u = a + 1.2, b - 0.6, 1.6 do
		if axis == "x" then box(parent, "BoardLine", u - 0.06, y0, line + out * 0.5, u + 0.06, y1, line + out * 0.56, BLACK2, M.Wood, { nc = true })
		else box(parent, "BoardLine", line + out * 0.5, y0, u - 0.06, line + out * 0.56, y1, u + 0.06, BLACK2, M.Wood, { nc = true }) end
	end
end
-- white frame round a window opening on a wall's outer face (wn = { centre, width, sill, height })
local function frame(parent, axis, line, out, wn)
	local u0, u1, y0, y1 = wn[1] - wn[2] / 2, wn[1] + wn[2] / 2, F + wn[3], F + wn[3] + wn[4]
	local o0, o1 = line + out * 0.5, line + out * 0.62
	local function b(ua, ub, ya, yb)
		if axis == "x" then box(parent, "WinFrame", ua, ya, math.min(o0, o1), ub, yb, math.max(o0, o1), WHITE, M.Wood, { nc = true })
		else box(parent, "WinFrame", math.min(o0, o1), ya, ua, math.max(o0, o1), yb, ub, WHITE, M.Wood, { nc = true }) end
	end
	b(u0 - 0.3, u0, y0 - 0.3, y1 + 0.3); b(u1, u1 + 0.3, y0 - 0.3, y1 + 0.3)
	b(u0, u1, y0 - 0.3, y0); b(u0, u1, y1, y1 + 0.3)
end

---------------------------------------------------------------------------------------------- site
-- plot x -44..44 (+x = gate), z -36..36; house x -32..20, z -15..15
function NH.site(house)
	local f = HK.model(house, "Site")
	-- low black fence, gate posts
	local fc = HK.model(f, "Fence")
	local function fence(a, b)
		local d = b - a
		local n = math.max(1, math.floor(d.Magnitude / 5))
		for k = 0, n do local p = a + d * (k / n); box(fc, "FencePost", p.X - 0.25, G - 1, p.Z - 0.25, p.X + 0.25, G + 3.2, p.Z + 0.25, BLACK, M.Wood) end
		for _, y in ipairs({ 1.2, 2.6 }) do plank(fc, "FenceRail", V(a.X, G + y, a.Z), V(b.X, G + y, b.Z), 0.2, 0.3, BLACK2, M.Wood) end
	end
	fence(V(44, 0, -36), V(44, 0, -7.2)); fence(V(44, 0, 7.2), V(44, 0, 36))
	fence(V(-44, 0, -36), V(44, 0, -36)); fence(V(-44, 0, 36), V(44, 0, 36)); fence(V(-44, 0, -36), V(-44, 0, 36))
	local gt = HK.model(f, "Gate")
	for _, z in ipairs({ -6, 6 }) do
		box(gt, "GatePost", 43.4, G - 1, z - 0.6, 44.6, G + 6, z + 0.6, BLACK, M.Wood)
		box(gt, "GateCap", 43.2, G + 6, z - 0.8, 44.8, G + 6.3, z + 0.8, WHITE, M.Wood)
	end
	box(gt, "GateSign", 44.6, G + 3.6, 6.6, 44.8, G + 5.2, 9.8, WHITE, M.Wood)
	-- gravel court with two cars, a woodshed
	box(f, "Court", 20.6, G - 0.25, -16, 43.4, G, 16, GRAVEL, M.Pebble)
	HK.displayCar(f, CFrame.new(29, G, 9), "Highland")
	HK.displayCar(f, CFrame.new(38, G, 9), "Solace")
	local ws = HK.model(f, "Woodshed")
	box(ws, "ShedBack", 30, G, -15.6, 42, G + 7, -15.2, BLACK, M.Wood)
	for _, x in ipairs({ 30.3, 41.7 }) do box(ws, "ShedSide", x - 0.3, G, -15.2, x + 0.3, G + 7, -11, BLACK, M.Wood) end
	plank(ws, "ShedRoof", V(36, G + 7.6, -11.6), V(36, G + 6.8, -15.8), 12.6, 0.4, BLACK2, M.Metal)
	for row = 0, 5 do
		for k = 0, 13 do
			local log = HL.vcyl(ws, "Log", 4.2, 0.75, CFrame.new(31.0 + k * 0.8, G + 0.38 + row * 0.75, -13.2) * CFrame.Angles(math.rad(90), 0, 0) * CFrame.new(0, -2.1, 0), Color3.fromRGB(150 + (k * 7 + row * 11) % 30, 110, 70), M.Wood)
		end
	end
	-- deck on the view side, two loungers
	local dk = HK.model(f, "Deck")
	box(dk, "DeckFloor", -42, G - 0.4, -14, -32.6, F, 14, PINE, M.WoodPlanks)
	for _, z in ipairs({ 7, 11 }) do HL.lounger(dk, at(-37.2, F, z, "-x"), WOOL) end
	HL.plant(dk, at(-41, F, -12.6, "+x"), 3.5)
	-- sauna hut + plunge pool (south-west)
	local sa = HK.model(f, "Sauna")
	box(sa, "SaunaFloor", -30, G - 0.2, -34, -20, G + 0.4, -24, PINE, M.WoodPlanks)
	box(sa, "SaunaWall", -30, G + 0.4, -34, -20, G + 8, -33.4, BLACK, M.Wood)
	box(sa, "SaunaWall", -30, G + 0.4, -33.4, -29.4, G + 8, -24, BLACK, M.Wood)
	box(sa, "SaunaWall", -20.6, G + 0.4, -33.4, -20, G + 8, -24, BLACK, M.Wood)
	box(sa, "SaunaWall", -29.4, G + 0.4, -24.6, -26.6, G + 8, -24, BLACK, M.Wood)
	box(sa, "SaunaWall", -23.4, G + 0.4, -24.6, -20.6, G + 8, -24, BLACK, M.Wood)
	box(sa, "SaunaWall", -26.6, G + 7.4, -24.6, -23.4, G + 8, -24, BLACK, M.Wood)
	box(sa, "SaunaRoof", -30.6, G + 8, -34.6, -19.4, G + 8.5, -23.4, BLACK2, M.Metal)
	box(sa, "SaunaBench", -29.4, G + 0.4, -33.4, -20.6, G + 2.4, -30.6, PINE, M.Wood)
	box(sa, "SaunaBench", -29.4, G + 0.4, -30.6, -20.6, G + 1.4, -29.2, PINE, M.Wood)
	box(sa, "SaunaStove", -22.6, G + 0.4, -28.2, -20.6, G + 3.4, -26.2, BLACK2, M.Metal)
	HL.vcyl(sa, "SaunaFlue", 3.6, 0.6, CFrame.new(-21.6, G + 8.5, -27.2), BLACK2, M.Metal)
	box(sa, "SaunaWindow", -20.05, G + 3.6, -31, -19.95, G + 5.4, -28, GLASS, M.Glass, { t = 0.3 })
	HK.ceilingLight(sa, "NH_Sauna", -25, G + 8, -29, 10, Color3.fromRGB(255, 190, 120))
	local pc = HK.model(f, "PlungePool")
	for _, r in ipairs({ { -40.6, -32.4, -31.6, -31 }, { -40.6, -32.4, -23, -22.4 }, { -40.6, -40, -31, -23 }, { -33, -32.4, -31, -23 } }) do
		box(pc, "PoolEdge", r[1], G - 0.4, r[3], r[2], G + 0.35, r[4], STONE, M.Slate)
	end
	box(pc, "PoolBasin", -40, G - 0.4, -31, -33, G - 0.05, -23, Color3.fromRGB(40, 92, 110), M.Granite)
	box(pc, "PoolWater", -40, G - 0.05, -31, -33, G + 0.2, -23, Color3.fromRGB(110, 190, 215), M.Glass, { t = 0.35 })
	-- stepping stones from the deck to the sauna
	for k, q in ipairs({ { -34, -17 }, { -32, -20 }, { -29.5, -22 } }) do box(f, "SteppingStone", q[1] - 1.2, G - 0.2, q[2] - 1, q[1] + 1.2, G + 0.1, q[2] + 1, STONE, M.Slate) end
	-- birches
	local rng = Random.new(13)
	for _, q in ipairs({ { -42, -18 }, { -16, -32 }, { 2, -30 }, { 14, -32 }, { -40, 30 }, { -22, 32 }, { -4, 30 }, { 14, 31 }, { 40, -32 }, { 40, 30 } }) do
		local m = HK.model(f, "Birch")
		local h = 10 + rng:NextNumber() * 3
		HL.vcyl(m, "BirchTrunk", h, 0.7, CFrame.new(q[1], G - 0.2, q[2]), Color3.fromRGB(236, 232, 224), M.Wood)
		for k = 0, 2 do box(m, "BirchMark", q[1] - 0.36, G + 2 + k * 2.6, q[2] - 0.2, q[1] + 0.36, G + 2.3 + k * 2.6, q[2] + 0.2, BLACK, M.Wood, { nc = true }) end
		for k, o in ipairs({ { 0, 0, 0, 5.2 }, { 1.2, -1.4, 0.6, 3.8 }, { -1.1, -0.8, -0.8, 3.6 } }) do
			local leaf = P(m, "BirchLeaves", V(o[4], o[4] * 1.15, o[4]), CFrame.new(q[1] + o[1], G + h - 0.4 + o[2], q[2] + o[3]), Color3.fromRGB(150, 186, 84), M.Grass, { nc = true })
			local sm = Instance.new("SpecialMesh"); sm.MeshType = Enum.MeshType.Sphere; sm.Parent = leaf
		end
	end
	return f
end

---------------------------------------------------------------------------------------------- the house
function NH.shell(house)
	local f = HK.model(house, "House")
	box(f, "Plinth", -32.6, G - 1.5, -15.6, 20.6, F - 0.4, 15.6, STONE, M.Slate)
	box(f, "Floor", -32, F - 0.4, -15, 20, F, 15, PINE, M.WoodPlanks)
	local y0 = F - 0.4
	local H1 = WT - y0
	------------------------------------------------ outer walls
	local wN = { { -28.5, 4, 3, 5 }, { -2, 2.5, 5.5, 2.5 }, { 4.5, 3, 3, 5 }, { 16, 3, 3, 5 } }
	local wS = { { -29, 3, 3, 5 }, { -11.5, 4, 3, 5 }, { -2, 2.5, 5.5, 2.5 }, { 4.5, 3, 3, 5 }, { 16, 3, 3, 5 } }
	local wE = { { -10, 3, 3, 5 }, { 10, 3, 3, 5 } }
	W(f, { name = "OuterWall", axis = "x", line = 15, a = -31.5, b = 19.5, y0 = y0, h = H1, floor = F, wins = wN })
	W(f, { name = "OuterWall", axis = "x", line = -15, a = -31.5, b = 19.5, y0 = y0, h = H1, floor = F, wins = wS })
	W(f, { name = "OuterWall", axis = "z", line = 20, a = -15.5, b = 15.5, y0 = y0, h = H1, floor = F, wins = wE,
		doors = { { -2.25, 2.25, 8.4, -1, { double = true, color = RUST } } }, doorName = "FrontDoor" })
	W(f, { name = "GlassGable", axis = "z", line = -32, a = -15.5, b = 15.5, y0 = y0, h = H1, floor = F,
		wins = { { -11.75, 6.5, 0.3, 9.8 }, { -5.5, 4, 0.3, 9.8 }, { 5.5, 4, 0.3, 9.8 }, { 11.75, 6.5, 0.3, 9.8 } },
		doors = { { -2.25, 2.25, 8.4, 1, { double = true, glass = true, color = BLACK } } }, doorName = "DeckDoor" })
	boards(f, "x", 15, 1, -32, 20, y0 - 0.4, WT); boards(f, "x", -15, -1, -32, 20, y0 - 0.4, WT)
	boards(f, "z", 20, 1, -15, 15, y0 - 0.4, WT)
	for _, wn in ipairs(wN) do frame(f, "x", 15, 1, wn) end
	for _, wn in ipairs(wS) do frame(f, "x", -15, -1, wn) end
	for _, wn in ipairs(wE) do frame(f, "z", 20, 1, wn) end
	------------------------------------------------ inner walls
	local hI = WT - 0.4 - y0
	W(f, { name = "GableWall", axis = "z", line = -6, a = -14.5, b = 14.5, y0 = y0, h = H1, floor = F, openings = { { -2.5, 2.5, 8.6 } } }, WHITE, M.Plaster)
	W(f, { name = "InnerWall", axis = "x", line = 3, a = -5.5, b = 19.5, y0 = y0, h = hI, floor = F,
		doors = { { -4.5, 0, 8.2, 1, { color = PINE } }, { 3, 7.5, 8.2, 1, { color = PINE } } }, doorName = "NorthDoor" }, WHITE, M.Plaster)
	W(f, { name = "InnerWall", axis = "x", line = -3, a = -5.5, b = 19.5, y0 = y0, h = hI, floor = F,
		doors = { { -4.5, 0, 8.2, -1, { color = PINE } }, { 3, 7.5, 8.2, -1, { color = PINE } } }, doorName = "SouthDoor" }, WHITE, M.Plaster)
	W(f, { name = "InnerWall", axis = "z", line = 2, a = 3.5, b = 14.5, y0 = y0, h = hI, floor = F }, WHITE, M.Plaster)
	W(f, { name = "InnerWall", axis = "z", line = 2, a = -14.5, b = -3.5, y0 = y0, h = hI, floor = F }, WHITE, M.Plaster)
	box(f, "Ceiling", -5.5, WT - 0.4, -14.5, 19.5, WT, 14.5, WHITE, M.Plaster)
	------------------------------------------------ roof: black metal outside, pine lining over the great room
	local rf = HK.model(f, "Roof")
	for _, s in ipairs({ -1, 1 }) do
		plank(rf, "RoofMetal", V(-6, WT - 0.8, s * EAVE), V(-6, RY, 0), 54.4, 0.7, BLACK, M.Metal)
		local a, b = V(-19, WT - 0.8 - 0.5 / COS, s * EAVE), V(-19, RY - 0.5 / COS, 0)
		local zEnd = roofZ(WT, 0.5) -- the lining stops at the wall tops
		local pa = V(-19, RY - 0.5 / COS - K * zEnd, s * zEnd)
		plank(rf, "RoofLining", pa, b, 25, 0.2, PINE, M.WoodPlanks)
	end
	box(rf, "Ridge", -33.2, RY - 0.1, -0.6, 21.2, RY + 0.5, 0.6, BLACK2, M.Metal)
	HS.tri3(rf, V(20, WT, 15.5), V(20, WT, -15.5), V(20, RY - 0.7, 0), 1, BLACK, M.Wood, "Gable")
	HS.tri3(rf, V(-6, WT, 14.5), V(-6, WT, -14.5), V(-6, RY - 0.9, 0), 1, WHITE, M.Plaster, "Gable")
	HS.tri3(rf, V(-32.05, WT, 15.4), V(-32.05, WT, -15.4), V(-32.05, RY - 1.0, 0), 0.12, GLASS, M.Glass, "GableGlass")
	for _, p in ipairs(rf:GetDescendants()) do if p:IsA("BasePart") and p.Name == "GableGlass" then p.Transparency = 0.45 end end
	box(rf, "GableBeam", -32.4, WT - 0.4, -15.5, -31.6, WT + 0.12, 15.5, BLACK, M.Wood)
	for _, z in ipairs({ -5.5, 5.5 }) do
		local top = RY - math.abs(z) * K - 1.2
		box(rf, "GableMullion", -32.4, WT, z - 0.25, -31.6, top, z + 0.25, BLACK, M.Wood)
	end
	box(rf, "GableMullion", -32.4, WT, -0.25, -31.6, RY - 1.1, 0.25, BLACK, M.Wood)
	-- tie beams across the great room (the lights hang from them)
	local zt = roofZ(WT + 2.3, 0.72) - 0.05
	for _, x in ipairs({ -26, -18.5, -11.5 }) do box(f, "TieBeam", x - 0.3, WT + 1.7, -zt, x + 0.3, WT + 2.3, zt, BLACK2, M.Wood) end
	-- fireplace chimney (stone, outside the south wall)
	box(rf, "Chimney", -24, G - 1, -18.6, -20, RY - 4, -15.6, STONE, M.Slate)
	box(rf, "ChimneyCap", -24.4, RY - 4, -19, -19.6, RY - 3.5, -15.2, BLACK, M.Metal)
	-- front step and a canopy over the door
	box(f, "FrontStep", 20.6, G - 0.3, -3.5, 22.4, F - 0.4, 3.5, STONE, M.Slate)
	box(f, "Canopy", 20.5, F + 9.2, -3.6, 23.2, F + 9.6, 3.6, BLACK2, M.Metal)
	return f
end

---------------------------------------------------------------------------------------------- rooms
function NH.rooms(house)
	local R = HK.model(house, "Rooms")
	local LIGHT = Color3.fromRGB(255, 220, 170)
	------------------------------------------------ great room (x -31.5..-6.5, z -14.5..14.5): living, dining, kitchen
	do
		local m, g = HK.model(R, "Living"), "NH_Living"
		HK.fireplace(m, at(-22, F, -14.5, "+z"), 4, g)
		HL.sofa(m, at(-22, F, -5.6, "-z"), 9, WOOL, BLUE)
		HL.rug(m, at(-22, F, -9.3, "-z"), 8, 3.2, WOOL, GREY)
		HL.art(m, at(-16.2, F + 5.6, -14.38, "+z"), 3.6, 2.6, 901)
		HL.plant(m, at(-30.4, F, 13.4, "-z"), 5)
		HK.pendant(m, g, -26, WT + 1.7, -6, 6, LIGHT)
		HK.pendant(m, g, -26, WT + 1.7, 6, 6, LIGHT)
		sw(m, g, -6.56, F + 4.5, -4.2, "-x", "Living lights")
	end
	do
		local m, g = HK.model(R, "Kitchen"), "NH_Kitchen"
		HL.kitchen(m, at(-13.25, F, 13.25, "-z"), 13.3, WHITE, Color3.fromRGB(60, 60, 62), g)
		HK.fridge(m, at(-21.6, F, 13.1, "-z"))
		local dt = HL.diningTable(m, CFrame.new(-15.1, F, 3.8), 8, 3.4, 3, PINE, WOOL)
		for _, c in ipairs(dt:GetChildren()) do if c:IsA("Model") and c.Name:match("Chair") then c:Destroy() end end
		for _, p in ipairs(dt:GetDescendants()) do if p.Name == "Runner" then p:Destroy() elseif p.Name == "PedestalCap" then p.CFrame = p.CFrame * CFrame.new(0, -0.04, 0) end end
		HL.bench(m, at(-15.1, F, 1.2, "+z"), 8, PINE)
		HL.bench(m, at(-15.1, F, 6.4, "-z"), 8, PINE)
		HK.pendant(m, g, -18.5, WT + 1.7, 3.8, 7, LIGHT)
		HK.pendant(m, g, -11.5, WT + 1.7, 3.8, 7, LIGHT)
		HK.pendant(m, g, -18.5, WT + 1.7, 10.5, 5, LIGHT)
		HK.pendant(m, g, -11.5, WT + 1.7, 10.5, 5, LIGHT)
		sw(m, g, -6.56, F + 4.5, 4.2, "-x", "Kitchen lights")
	end
	------------------------------------------------ corridor (x -5.5..19.5, z -2.5..2.5)
	do
		local m, g = HK.model(R, "Corridor"), "NH_Hall"
		for k = 0, 3 do box(m, "CoatHook", 18.4 - k * 1.4, F + 6.2, 2.3, 18.6 - k * 1.4, F + 6.4, 2.48, BLACK, M.Metal, { nc = true }) end
		HL.art(m, at(11, F + 5.6, 2.38, "-z"), 4, 2.4, 902)
		HL.art(m, at(13, F + 5.6, -2.38, "+z"), 4, 2.4, 903)
		HL.rug(m, at(8, F, 0, "+z"), 14, 3, GREY, WOOL)
		for _, x in ipairs({ -2, 8, 16 }) do HK.ceilingLight(m, g, x, WT - 0.4, 0, 12) end
		sw(m, g, 19.44, F + 4.5, -2.0, "-x", "Hall lights")
	end
	------------------------------------------------ bathroom 1 (x -5.5..1.5, z 3.5..14.5)
	do
		local m, g = HK.model(R, "Bath1"), "NH_Bath1"
		HL.shower(m, at(-0.9, F, 12.1, "-z"), 4.8, g)
		HL.vanity(m, at(-4.4, F, 12.81, "+x"), 3.15, g)
		PB.wallToilet(m, at(-5.5, F, 10.37, "+x"))
		HK.ceilingLight(m, g, -2, WT - 0.4, 7, 10)
		sw(m, g, 1.44, F + 4.5, 4.6, "-x", "Lights")
	end
	------------------------------------------------ main bedroom (x 2.5..19.5, z 3.5..14.5)
	do
		local m, g = HK.model(R, "Bedroom1"), "NH_Bed1"
		HL.bed(m, at(9.5, F, 11.1, "-z"), 5.4, 5.4, PINE, WHITE, BLUE)
		HL.wardrobe(m, at(18.4, F, 9.0, "-x"), 10.9, 8, WHITE)
		HL.art(m, at(9.5, F + 7.2, 14.38, "-z"), 4, 1.8, 904)
		HL.rug(m, at(9.5, F, 6.2, "-z"), 7, 3.6, WOOL, BLUE)
		HK.ceilingLight(m, g, 10, WT - 0.4, 8, 14)
		sw(m, g, 8.1, F + 4.5, 3.56, "+z", "Bedroom lights")
	end
	------------------------------------------------ bathroom 2 (x -5.5..1.5, z -14.5..-3.5)
	do
		local m, g = HK.model(R, "Bath2"), "NH_Bath2"
		HL.shower(m, at(-0.9, F, -12.1, "+z"), 4.8, g)
		HL.vanity(m, at(-4.4, F, -12.81, "+x"), 3.15, g)
		PB.wallToilet(m, at(-5.5, F, -10.37, "+x"))
		HK.ceilingLight(m, g, -2, WT - 0.4, -7, 10)
		sw(m, g, 1.44, F + 4.5, -4.6, "-x", "Lights")
	end
	------------------------------------------------ bedroom 2 (x 2.5..19.5, z -14.5..-3.5)
	do
		local m, g = HK.model(R, "Bedroom2"), "NH_Bed2"
		HL.bed(m, at(9.5, F, -11.1, "+z"), 5.4, 5.4, PINE, WOOL, MOSS)
		HL.wardrobe(m, at(18.4, F, -9.0, "-x"), 10.9, 8, PINE)
		HL.art(m, at(9.5, F + 7.2, -14.38, "+z"), 4, 1.8, 905)
		HL.rug(m, at(9.5, F, -6.2, "+z"), 7, 3.6, WOOL, MOSS)
		HK.ceilingLight(m, g, 10, WT - 0.4, -8, 14)
		sw(m, g, 8.1, F + 4.5, -3.56, "-z", "Bedroom lights")
	end
	return R
end

---------------------------------------------------------------------------------------------- build
function NH.build(hs)
	HS = hs
	local L = HS.L
	HK, HL, PB, VS = L.HK, L.HL, L.PB, L.VS
	P = HK.P
	local S = NH.SPOT
	local T = HS.frame(V(0, 0, 0), V(S.x, S.y, S.z), S.rot)
	NH.T = T
	local x0, x1, z0, z1 = HS.rect(T, -44.4, 44.4, -36.4, 36.4)
	HS.addShape({ kind = "pad", name = "NordhusPad", x0 = x0, x1 = x1, z0 = z0, z1 = z1, y = S.y })
	local d = HS.prepDrive({ name = "Nordhus", road = NH.DRIVE.road, pts = NH.DRIVE.pts, yEnd = S.y, w = NH.DRIVE.w })
	HS.driveShape(d)
	NH.drive = d
	local bx0, bx1, bz0, bz1 = x0 - 44, x1 + 44, z0 - 44, z1 + 44
	for _, p in ipairs(d.dense) do bx0 = math.min(bx0, p.X - 30); bx1 = math.max(bx1, p.X + 30); bz0 = math.min(bz0, p.Z - 30); bz1 = math.max(bz1, p.Z + 30) end
	HS.writeTerrain(bx0, bz0, bx1, bz1)
	HS.pressRoads(bx0, bz0, bx1, bz1)
	local house = L.HH.root("Nordhus")
	for _, step in ipairs({ "site", "shell", "rooms" }) do NH[step](house); task.wait() end
	HS.flatDecor(house)
	HS.place(house, T)
	for _, r in ipairs({ { -34.5, 23.5, -18.5, 17.5 }, { -43, -32, -15, 15 }, { 20, 43.4, -16, 16 }, { -31, -19, -35, -23 }, { -41.5, -31.5, -32.5, -21.5 } }) do HS.noGrass(T, r[1], r[2], r[3], r[4]) end
	HS.clearMouth(d)
	HS.buildDrive(house:FindFirstChild("Site"), d, { color = GRAVEL, mat = M.Pebble, kerb = STONE, kerbMat = M.Slate, noKerbEnd = 0 })
	return house
end

return NH
