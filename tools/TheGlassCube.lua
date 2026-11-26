-- The Glass Cube (round 43c): a glass box on white pillars, cantilevered off the high hill's north slope below the suites
-- road, LOCAL coordinates (pad level 0, local +x = the gate and the road, uphill; local -x = the open side over the
-- valley). A flat court at road level, the cube's floor level with it, and the rest of the cube flying over the
-- slope on nine columns. Inside: one open living / kitchen space, a bedroom and a bathroom in a walnut core.
-- Rooms laid out for a 3.5-stud walker.
local GC = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, KH, HS, P
GC.NAME = "TheGlassCube"
GC.SPOT = { x = 1568, y = 44.5, z = 130, rot = -90 }
local G, F = 0, 0.8
local WT = 12

local WHITE = Color3.fromRGB(244, 244, 242)
local BLACK = Color3.fromRGB(28, 28, 30)
local STEEL = Color3.fromRGB(60, 62, 66)
local WALNUT = Color3.fromRGB(96, 64, 42)
local OAK = Color3.fromRGB(196, 160, 112)
local CONC = Color3.fromRGB(176, 174, 168)
local GLASS = Color3.fromRGB(170, 206, 220)
local GREY = Color3.fromRGB(120, 122, 126)
local WOOL = Color3.fromRGB(230, 226, 216)
local OCHRE = Color3.fromRGB(200, 150, 60)
local LIGHT = Color3.fromRGB(255, 230, 190)

local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function W(f, sp, color, mat) sp.color = color or WHITE; sp.mat = mat or M.SmoothPlastic; return VS.wall(f, sp) end

function GC.init(L) HK, HL, PB, VS, KH = L.HK, L.HL, L.PB, L.VS, L.KH; P = HK.P; HS = GC.HS end

-- black mullions on a glazed wall: posts at the given u positions, a head and a sill rail
local function mullions(parent, axis, line, us, a, b)
	for _, u in ipairs(us) do
		if axis == "x" then box(parent, "Mullion", u - 0.15, F, line - 0.5, u + 0.15, WT - 0.04, line + 0.5, BLACK, M.Metal)
		else box(parent, "Mullion", line - 0.5, F, u - 0.15, line + 0.5, WT - 0.04, u + 0.15, BLACK, M.Metal) end
	end
	if axis == "x" then
		box(parent, "Transom", a, WT - 0.6, line - 0.55, b, WT - 0.4, line + 0.55, BLACK, M.Metal, { nc = true })
	else
		box(parent, "Transom", line - 0.55, WT - 0.6, a, line + 0.55, WT - 0.4, b, BLACK, M.Metal, { nc = true })
	end
end

---------------------------------------------------------------------------------------------- site
-- court x 8..28 (+x = gate), z -28..28 at road level; the cube x -24..8, z -16..16 flies over the slope (local -x)
function GC.site(house)
	local f = HK.model(house, "Site")
	box(f, "Court", 8.5, G - 0.25, -18, 27.6, G, 18, CONC, M.Concrete)
	box(f, "CourtEdge", 8.5, G - 0.25, -28, 27.6, G - 0.05, -18, Color3.fromRGB(150, 150, 146), M.Slate)
	box(f, "CourtEdge", 8.5, G - 0.25, 18, 27.6, G - 0.05, 28, Color3.fromRGB(150, 150, 146), M.Slate)
	HK.displayCar(f, CFrame.new(19, G, -11), "Solace")
	HK.displayCar(f, CFrame.new(19, G, 11), "Highland")
	-- glass balustrades where the court drops away
	local function rail(a, b)
		local d = b - a
		local c = (a + b) / 2
		P(f, "RailGlass", V(0.2, 2.6, d.Magnitude), CFrame.lookAt(V(c.X, G + 1.6, c.Z), V(b.X, G + 1.6, b.Z)), GLASS, M.Glass, { t = 0.5 })
		P(f, "RailTop", V(0.3, 0.2, d.Magnitude), CFrame.lookAt(V(c.X, G + 3.0, c.Z), V(b.X, G + 3.0, b.Z)), STEEL, M.Metal)
		P(f, "RailFoot", V(0.4, 0.5, d.Magnitude), CFrame.lookAt(V(c.X, G + 0.05, c.Z), V(b.X, G + 0.05, b.Z)), STEEL, M.Metal)
	end
	rail(V(8.2, 0, -28.2), V(27.4, 0, -28.2)); rail(V(8.2, 0, 28.2), V(27.4, 0, 28.2))
	rail(V(8.2, 0, -28.2), V(8.2, 0, -16.8)); rail(V(8.2, 0, 16.8), V(8.2, 0, 28.2))
	-- planters with small trees at the court corners
	for _, q in ipairs({ { 12, -24 }, { 12, 24 }, { 24, -24 }, { 24, 24 } }) do
		local m = HK.model(f, "Planter")
		box(m, "PlanterBox", q[1] - 1.6, G, q[2] - 1.6, q[1] + 1.6, G + 1.6, q[2] + 1.6, CONC, M.Concrete)
		box(m, "PlanterSoil", q[1] - 1.4, G + 1.6, q[2] - 1.4, q[1] + 1.4, G + 1.65, q[2] + 1.4, Color3.fromRGB(70, 52, 40), M.Ground, { nc = true })
		HL.vcyl(m, "TreeTrunk", 5, 0.4, CFrame.new(q[1], G + 1.6, q[2]), Color3.fromRGB(110, 90, 70), M.Wood)
		local c = P(m, "TreeCrown", V(3.4, 3.0, 3.4), CFrame.new(q[1], G + 7.4, q[2]), Color3.fromRGB(96, 140, 70), M.Grass, { nc = true })
		local sm = Instance.new("SpecialMesh"); sm.MeshType = Enum.MeshType.Sphere; sm.Parent = c
	end
	-- gate: two slim steel posts with lights
	for _, z in ipairs({ -6.4, 6.4 }) do
		box(f, "GatePost", 27.6, G - 1, z - 0.4, 28.4, G + 4.6, z + 0.4, STEEL, M.Metal)
		box(f, "GateLight", 27.5, G + 4.0, z - 0.3, 28.5, G + 4.4, z + 0.3, Color3.fromRGB(255, 240, 210), M.Neon, { nc = true })
	end
	return f
end

---------------------------------------------------------------------------------------------- the cube
function GC.shell(house)
	local f = HK.model(house, "House")
	local y0 = F - 0.4
	local H1 = WT - y0
	box(f, "Floor", -24, F - 0.4, -16, 8, F, 16, OAK, M.WoodPlanks)
	-- steel frame under the floor, nine white columns down the slope
	local fr = HK.model(f, "Frame")
	for _, z in ipairs({ -15.4, 0, 15.4 }) do box(fr, "FloorBeam", -24, F - 1.6, z - 0.4, 8, F - 0.4, z + 0.4, BLACK, M.Metal) end
	for _, x in ipairs({ -23.6, -12, -2, 7.6 }) do box(fr, "FloorBeam", x - 0.4, F - 1.6, -16, x + 0.4, F - 0.4, 16, BLACK, M.Metal) end
	-- (each row of columns goes about 3 studs into the slope)
	for _, c in ipairs({ { -23, -27 }, { -12, -23 }, { -2, -14 } }) do
		for _, z in ipairs({ -14, 0, 14 }) do
			HL.vcyl(fr, "Column", F - 1.6 - c[2], 1.8, CFrame.new(c[1], c[2], z), WHITE, M.SmoothPlastic)
		end
	end
	------------------------------------------------ glazed outer walls (solid behind the kitchen and the bathroom)
	local gh = WT - F - 0.65
	W(f, { name = "OuterWall", axis = "z", line = 8, a = -16.5, b = 16.5, y0 = y0, h = H1, floor = F,
		wins = { { -8.6, 10.8, 0.05, gh }, { 8.6, 10.8, 0.05, gh } }, doors = { { -2.4, 2.4, 8.4, -1, { double = true, glass = true, color = BLACK } } }, doorName = "FrontDoor" })
	mullions(f, "z", 8, { -14.2, -8.6, -3.0, 3.0, 8.6, 14.2 }, -16, 16)
	W(f, { name = "OuterWall", axis = "z", line = -24, a = -16.5, b = 16.5, y0 = y0, h = H1, floor = F,
		wins = { { -10.2, 9.6, 0.05, gh }, { 0, 9.6, 0.05, gh }, { 10.2, 9.6, 0.05, gh } } })
	mullions(f, "z", -24, { -15.2, -5.1, 5.1, 15.2 }, -16, 16)
	W(f, { name = "OuterWall", axis = "x", line = -16, a = -23.5, b = 7.5, y0 = y0, h = H1, floor = F,
		wins = { { -18.2, 10.4, 0.05, gh }, { -7.8, 9.6, 0.05, gh } } }, WALNUT, M.Wood)
	mullions(f, "x", -16, { -23.6, -13, -2.6 }, -24, -2)
	W(f, { name = "OuterWall", axis = "x", line = 16, a = -23.5, b = 7.5, y0 = y0, h = H1, floor = F,
		wins = { { -16.6, 13.4, 0.05, gh }, { 3, 8.6, 0.05, gh } } }, WALNUT, M.Wood)
	mullions(f, "x", 16, { -23.6, -9.6, -1.4, 7.6 }, -24, 8)
	------------------------------------------------ the walnut core: bedroom + bathroom
	local hI = WT - y0
	W(f, { name = "Partition", axis = "x", line = 2.3, a = -23.5, b = -0.7, y0 = y0, h = hI, floor = F,
		doors = { { -16, -12, 8.2, 1, { color = WALNUT } } }, doorName = "BedroomDoor" }, WALNUT, M.Wood)
	W(f, { name = "Partition", axis = "z", line = -1, a = 2.6, b = 15.5, y0 = y0, h = hI, floor = F,
		doors = { { 2.9, 6.9, 8.2, 1, { color = WALNUT } } }, doorName = "BathDoorA" }, WALNUT, M.Wood)
	W(f, { name = "Partition", axis = "z", line = -10, a = 2.6, b = 15.5, y0 = y0, h = hI, floor = F,
		doors = { { 2.9, 6.9, 8.2, 1, { color = WALNUT } } }, doorName = "BathDoorB" }, WALNUT, M.Wood)
	------------------------------------------------ roof slab with a black fascia
	box(f, "Roof", -25, WT, -17, 9, WT + 0.8, 17, WHITE, M.SmoothPlastic)
	for _, r in ipairs({ { -25.1, 9.1, -17.1, -16.9 }, { -25.1, 9.1, 16.9, 17.1 }, { -25.1, -24.9, -16.9, 16.9 }, { 8.9, 9.1, -16.9, 16.9 } }) do
		box(f, "Fascia", r[1], WT - 0.1, r[3], r[2], WT + 0.7, r[4], BLACK, M.Metal)
	end
	for _, r in ipairs({ { -25, 9, -17, -16.6 }, { -25, 9, 16.6, 17 }, { -25, -24.6, -16.6, 16.6 }, { 8.6, 9, -16.6, 16.6 } }) do
		box(f, "RoofUpstand", r[1], WT + 0.8, r[3], r[2], WT + 1.3, r[4], BLACK, M.Metal)
	end
	box(f, "FrontStep", 8.6, G - 0.3, -3.4, 10, F - 0.44, 3.4, CONC, M.Concrete)
	return f
end

---------------------------------------------------------------------------------------------- rooms
function GC.rooms(house)
	local R = HK.model(house, "Rooms")
	local CU = WT
	------------------------------------------------ living (over the valley)
	do
		local m, g = HK.model(R, "Living"), "GC_Living"
		HL.sofa(m, at(-14, F, -6.5, "-x"), 8, GREY, OCHRE)
		HL.rug(m, at(-18, F, -6.5, "-x"), 5, 8, WOOL, GREY)
		HL.floorLamp(m, at(-23.2, F, -15.3, "+x"), g)
		HL.plant(m, at(-23.0, F, 0.8, "+x"), 5)
		for _, z in ipairs({ -10, -3 }) do HK.pendant(m, g, -18, CU, z, 3.6, LIGHT) end
		sw(m, g, -9.6, F + 4.5, 1.94, "-z", "Living lights")
	end
	------------------------------------------------ kitchen
	do
		local m, g = HK.model(R, "Kitchen"), "GC_Kitchen"
		HL.kitchen(m, at(3.25, F, -14.25, "+z"), 8.5, WHITE, Color3.fromRGB(40, 40, 42), g)
		box(m, "Fridge", -3.4, F, -15.5, -1, F + 7.4, -13.0, Color3.fromRGB(200, 200, 204), M.Metal)
		HL.island(m, at(1.3, F, -6.6, "+z"), 4, 2.6, WALNUT, WHITE, BLACK)
		for _, x in ipairs({ 0, 2.6 }) do HK.pendant(m, g, x, CU, -6.6, 3.6, LIGHT) end
		sw(m, g, 7.44, F + 4.5, -4.2, "-x", "Kitchen lights")
	end
	------------------------------------------------ entry lounge
	do
		local m, g = HK.model(R, "Entry"), "GC_Entry"
		HL.armchair(m, at(5.63, F, 13.65, "-z"), OCHRE)
		HL.rug(m, at(3.8, F, 9.5, "+x"), 5, 4, WOOL, OCHRE)
		HK.ceilingLight(m, g, 3.4, CU, 6, 12)
		sw(m, g, 7.44, F + 4.5, 4.2, "-x", "Hall lights")
	end
	------------------------------------------------ bedroom
	do
		local m, g = HK.model(R, "Bedroom"), "GC_Bedroom"
		HL.bed(m, at(-16.9, F, 12.12, "-z"), 4.5, 5.4, WALNUT, WOOL, OCHRE)
		HL.rug(m, at(-16.9, F, 6.4, "-z"), 6, 3.4, GREY, WOOL)
		HK.ceilingLight(m, g, -16, CU, 8, 14)
		sw(m, g, -11.6, F + 4.5, 2.66, "+z", "Bedroom lights")
	end
	------------------------------------------------ bathroom (x -8.7..-2.3)
	do
		local b, gb = HK.model(R, "Bath"), "GC_Bath"
		local tub = HL.bathtub(b, CFrame.new(-5.5, F, 14.1) * CFrame.Angles(0, math.rad(90), 0), 6, 2.8, gb)
		VS.tubDeck(b, tub, -9.7, 12.6, -1.3, 15.5, F)
		PB.wallToilet(b, at(-9.7, F, 11.8, "+x"))
		HL.vanity(b, at(-2.4, F, 11.35, "-x"), 2.5, gb)
		HK.ceilingLight(b, gb, -6, CU, 7, 10)
		sw(b, gb, -6, F + 4.5, 2.66, "+z", "Lights")
	end
	return R
end

---------------------------------------------------------------------------------------------- build
function GC.buildV2(hs)
	GC.HS = hs
	return hs.moveOld(GC, {
		name = "TheGlassCube", oldC = V(0, 0, 0), spot = GC.SPOT,
		pads = { { 7.6, 28.4, -28.4, 28.4 } },
		drive = { road = "Rich_SuitesRoad", pts = { V(1569, 0, 176), V(1568.5, 0, 167), V(1568, 0, 157.6) }, w = 24, apronAll = true, flare = 1.5 }, -- round 44b: one wide ramp from the road to the court
		style = { color = CONC, mat = M.Concrete, kerb = WHITE, kerbMat = M.SmoothPlastic, noKerbEnd = 0 },
		fix = function(house)
			for _, p in ipairs(house:GetDescendants()) do
				if p:IsA("BasePart") and p.Name == "WinGlass" then
					local q = p.Position
					if math.abs(q.X - 8) < 0.2 then p.CFrame = p.CFrame + V(-0.44, 0, 0)
					elseif math.abs(q.X + 24) < 0.2 then p.CFrame = p.CFrame + V(0.44, 0, 0)
					elseif math.abs(q.Z + 16) < 0.2 then p.CFrame = p.CFrame + V(0, 0, 0.44)
					elseif math.abs(q.Z - 16) < 0.2 then p.CFrame = p.CFrame + V(0, 0, -0.44) end
				end
			end
		end,
		init = function(L) GC.init(L) end,
	})
end

return GC
