-- Highcrest private lake + boathouse (round 44, stage 4): a lake on the west flat (where the round-41 plots were) with
-- a timber boathouse half over the water (a boat slip with a speedboat inside, a lounge on the land side), a jetty with
-- a second boat, a gravel court, a little beach with a fire pit, willows and reeds. LOCAL coordinates (plot centre =
-- origin, pad level 0, rot 0; the gate is on the +x side, the drive comes from the back road). Built for a 3.5-stud walker.
local PL = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, KH, HS, P
PL.NAME = "PrivateLake"
PL.SPOT = { x = 1140, y = 3.2, z = 135, rot = 0 }
local G, F = 0, 1.2
local WT = F + 10

local TIMBER = Color3.fromRGB(120, 84, 56)
local TIMBER2 = Color3.fromRGB(150, 108, 72)
local DECK = Color3.fromRGB(160, 120, 80)
local WHITE = Color3.fromRGB(240, 238, 230)
local ROOF = Color3.fromRGB(60, 74, 70)
local STONE = Color3.fromRGB(150, 146, 136)
local GRAVEL = Color3.fromRGB(176, 170, 156)
local SAND = Color3.fromRGB(230, 214, 172)
local NAVY = Color3.fromRGB(30, 50, 80)
local RED = Color3.fromRGB(180, 40, 40)
local LIGHT = Color3.fromRGB(255, 220, 170)
local LEAF = Color3.fromRGB(90, 140, 70)

local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function W(f, sp, color, mat) sp.color = color or TIMBER; sp.mat = mat or M.WoodPlanks; return VS.wall(f, sp) end
local function ball(parent, name, d, cf, color, mat, o)
	local p = P(parent, name, V(d, d, d), cf, color, mat, o)
	p.Shape = Enum.PartType.Ball
	return p
end

function PL.init(L) HK, HL, PB, VS, KH = L.HK, L.HL, L.PB, L.VS, L.KH; P = HK.P; HS = PL.HS end

-- lake (terrain water) in local rects
PL.LAKE = { { -80, 18, -80, 85 }, { -90, -80, -50, 60 }, { 18, 42, -50, 50 }, { -60, 18, -95, -80 }, { -55, 10, 85, 98 } }

-- a speedboat: hull along local -z (nose), sits with its waterline at y
function PL.boat(parent, cf, color, short)
	local m = HK.model(parent, "Speedboat")
	local function bx(name, size, off, col, mat, o) return P(m, name, size, cf * CFrame.new(off), col, mat, o) end
	local k = short and 0.7 or 1
	bx("Hull", V(5.6, 1.6, 12 * k), V(0, 0.2, 1 * k), WHITE, M.SmoothPlastic)
	local nose = Instance.new("WedgePart"); nose.Anchored = true; nose.Name = "HullNose"; nose.Size = V(5.6, 1.6, 5 * k); nose.CFrame = cf * CFrame.new(0, 0.2, -7.5 * k) * CFrame.Angles(0, math.rad(180), 0); nose.Color = WHITE; nose.Material = M.SmoothPlastic; nose.Parent = m
	bx("HullStripe", V(5.7, 0.3, 12 * k), V(0, 0.4, 1 * k), color, M.SmoothPlastic, { nc = true })
	bx("Deck", V(5.2, 0.2, 9 * k), V(0, 1.05, 2 * k), Color3.fromRGB(176, 140, 100), M.WoodPlanks)
	bx("Windshield", V(5, 1.2, 0.15), V(0, 1.8, -2.2 * k), Color3.fromRGB(150, 190, 210), M.Glass, { t = 0.4 })
	bx("Seat", V(4.4, 0.8, 1.6), V(0, 1.55, 0.6 * k), Color3.fromRGB(230, 226, 214), M.Fabric)
	bx("Seat", V(4.4, 0.8, 1.6), V(0, 1.55, 4.6 * k), Color3.fromRGB(230, 226, 214), M.Fabric)
	bx("Engine", V(1.4, 1.6, 1.2), V(0, 1.2, 7.4 * k), Color3.fromRGB(30, 30, 34), M.SmoothPlastic)
	return m
end

local function willow(parent, p, h, rng)
	local m = HK.model(parent, "Willow")
	HL.vcyl(m, "TreeTrunk", h * 0.5, 1.2, CFrame.new(p.X, G - 0.3, p.Z), Color3.fromRGB(100, 84, 64), M.Wood)
	for i, o in ipairs({ { 0, 0, 0, 8 }, { 2.4, -1.4, 1, 6 }, { -2.2, -1.2, -1.4, 6 }, { 0.6, -2.4, -2.6, 5 } }) do
		ball(m, "TreeCrown", o[4], CFrame.new(p.X + o[1], G + h * 0.5 + 2 + o[2] + i * 0.03, p.Z + o[3]), LEAF:Lerp(Color3.fromRGB(130, 160, 80), rng:NextNumber()), M.Grass, { nc = true })
	end
	return m
end

---------------------------------------------------------------------------------------------- site
-- plot x -95..75, z -120..120; lake as PL.LAKE; boathouse x 18..48, z -12..16 (x < 42 over the water); court x 52..74
function PL.site(house)
	local f = HK.model(house, "Site")
	local rng = Random.new(919)
	-- gravel court with a car, gate posts
	box(f, "Court", 50, G - 0.25, -24, 74.6, G, 30, GRAVEL, M.Pebble)
	HK.displayCar(f, CFrame.new(62, G, 20) * CFrame.Angles(0, math.rad(90), 0), "Highland")
	for _, z in ipairs({ -1.5, 11.5 }) do box(f, "GatePost", 74.2, G - 1, z - 0.6, 75.4, G + 4.5, z + 0.6, TIMBER, M.Wood) end
	local sign = box(f, "LakeSign", 74.8, G + 1, 13, 75.2, G + 3.4, 19, NAVY, M.Wood)
	local sg = Instance.new("SurfaceGui"); sg.Face = Enum.NormalId.Right; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 40; sg.Parent = sign
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextColor3 = Color3.fromRGB(230, 210, 150); t.Font = Enum.Font.GothamBold; t.TextScaled = true; t.Text = "HIGHCREST\nLAKE"; t.Parent = sg
	for _, z in ipairs({ 13.6, 18.4 }) do box(f, "SignPost", 74.85, G - 0.5, z - 0.15, 75.15, G + 1, z + 0.15, TIMBER, M.Wood) end
	-- path from the court to the boathouse door and along the shore
	-- jetty out into the lake beside the boathouse, with a moored boat
	local j = HK.model(f, "Jetty")
	box(j, "JettyDeck", -24, F - 0.4, 16.6, 26, F, 24, DECK, M.WoodPlanks)
	for x = -22, 24, 6 do for _, z in ipairs({ 17.0, 23.7 }) do HL.vcyl(j, "JettyPile", 7, 0.6, CFrame.new(x, -6, z), TIMBER, M.Wood) end end
	for _, x in ipairs({ -18, -6 }) do HL.vcyl(j, "Bollard", 0.9, 0.5, CFrame.new(x, F, 23.4), Color3.fromRGB(40, 40, 44), M.Metal) end
	PL.boat(j, CFrame.new(-12, -0.6, 30) * CFrame.Angles(0, math.rad(90), 0), RED)
	-- beach + fire pit on the north-east shore
	local bc = HK.model(f, "Beach")
	box(bc, "BeachSand", 20, G - 0.25, 52, 46, G + 0.05, 78, SAND, M.Sand)
	local fp = HK.model(bc, "FirePit")
	HL.vcyl(fp, "FirePitRing", 1, 4, CFrame.new(34, G, 66), STONE, M.Slate)
	HL.vcyl(fp, "FirePitAsh", 1.05, 3, CFrame.new(34, G, 66), Color3.fromRGB(40, 36, 34), M.Slate, { nc = true })
	for k = 0, 2 do
		local a = k * math.pi * 2 / 3
		local p = V(34 + math.cos(a) * 6.5, 0, 66 + math.sin(a) * 6.5)
		local log = P(fp, "LogSeat", V(4, 1.2, 1.2), CFrame.lookAt(V(p.X, G + 0.6, p.Z), V(34, G + 0.6, 66)) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(110, 80, 56), M.Wood)
	end
	P(fp, "FireGlow", V(1.4, 1.2, 1.4), CFrame.new(34, G + 1.5, 66), Color3.fromRGB(255, 150, 60), M.Neon, { nc = true, t = 0.2 })
	-- willows round the lake, reeds at the water's edge
	local tr = HK.model(f, "Trees")
	for _, q in ipairs({ { -92, -100 }, { -88, 80 }, { -70, 110 }, { 30, 105 }, { 55, 70 }, { 62, -60 }, { 30, -100 }, { -30, -112 }, { -94, 10 }, { 60, -105 } }) do willow(tr, V(q[1], 0, q[2]), 9 + rng:NextNumber() * 3, rng) end
	local tp = RaycastParams.new(); tp.FilterType = Enum.RaycastFilterType.Include; tp.FilterDescendantsInstances = { workspace.Terrain }; tp.IgnoreWater = false
	local rd = HK.model(f, "Reeds")
	for k = 1, 60 do
		local a = k / 60 * math.pi * 2
		local x, z = -30 + math.cos(a) * 30, 2 + math.sin(a) * 50
		for step = 0, 60 do
			local r = workspace:Raycast(V(PL.SPOT.x + x, PL.SPOT.y + 20, PL.SPOT.z + z), V(0, -40, 0), tp)
			if r and r.Material ~= Enum.Material.Water then break end
			x, z = x + math.cos(a), z + math.sin(a)
		end
		local cx, cz = x + math.cos(a) * 1.2, z + math.sin(a) * 1.2
		local near = (cx > 14 and cx < 52 and cz > -16 and cz < 28)
		if not near and rng:NextNumber() < 0.6 then
			for r = 0, 3 do P(rd, "Reed", V(0.12, 2.4 + rng:NextNumber(), 0.12), CFrame.new(cx + rng:NextNumber(-0.8, 0.8), G + 1.1, cz + rng:NextNumber(-0.8, 0.8)) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), 0, rng:NextNumber(-0.2, 0.2)), Color3.fromRGB(110, 140, 70), M.Grass, { nc = true }) end
		end
	end
	-- two benches looking over the water
	for _, q in ipairs({ { 52, 44, "-x" }, { -60, -104, "+z" } }) do HL.bench(f, at(q[1], G, q[2], q[3]), 5, TIMBER2) end
	return f
end

---------------------------------------------------------------------------------------------- boathouse
-- deck floor at F over the water; slip x 18..34, z -4..10 has no floor (water below) with the speedboat in it
function PL.shell(house)
	local f = HK.model(house, "House")
	local y0 = F - 0.4
	local H1 = WT - y0
	-- floor round the slip (land side x 34..48 full, walkways north + south of the slip)
	box(f, "Floor", 34, F - 0.4, -12, 48, F, 16, DECK, M.WoodPlanks)
	box(f, "Floor", 18, F - 0.4, -12, 34, F, -4, DECK, M.WoodPlanks)
	box(f, "Floor", 18, F - 0.4, 10, 34, F, 16, DECK, M.WoodPlanks)
	box(f, "SlipEdge", 18, F - 0.4, -4.3, 34, F + 0.05, -4, TIMBER, M.Wood)
	box(f, "SlipEdge", 18, F - 0.4, 10, 34, F + 0.05, 10.3, TIMBER, M.Wood)
	box(f, "SlipEdge", 33.7, F - 0.4, -4, 34, F + 0.05, 10, TIMBER, M.Wood)
	-- piles under the water half, a stone base on land
	for x = 18.6, 34, 5 do for _, z in ipairs({ -11.4, -4.6, 10.6, 15.4 }) do HL.vcyl(f, "Pile", 7, 0.7, CFrame.new(x, -6, z), TIMBER, M.Wood) end end
	box(f, "Plinth", 42, G - 1.5, -12.6, 48.6, F - 0.4, 16.6, STONE, M.Slate)
	-- walls: land side (x 48) with the door, the long sides, the lake side open over the slip
	W(f, { name = "OuterWall", axis = "z", line = 48, a = -12.5, b = 16.5, y0 = y0, h = H1, floor = F, out = 1,
		wins = { { -7, 3, 3, 4 }, { 11, 3, 3, 4 } }, doors = { { -2.4, 2.4, 8.2, -1, { double = true, color = TIMBER2 } } }, doorName = "BoathouseDoor" })
	W(f, { name = "OuterWall", axis = "x", line = -12, a = 17.5, b = 48.5, y0 = y0, h = H1, floor = F, out = -1,
		wins = { { 26, 6, 3, 4 }, { 41, 3, 3, 4 } } })
	W(f, { name = "OuterWall", axis = "x", line = 16, a = 17.5, b = 48.5, y0 = y0, h = H1, floor = F, out = 1,
		wins = { { 32, 4, 3, 4 }, { 41, 3, 3, 4 } }, doors = { { 20, 24.4, 8.2, -1, { glass = true, color = TIMBER2 } } }, doorName = "JettyDoor" })
	-- lake side: wall over the slip opening, a boat door (rolled up) shape
	box(f, "LakeWall", 17.5, y0, -12.5, 18.5, WT, -4, TIMBER, M.WoodPlanks)
	box(f, "LakeWall", 17.5, y0, 10, 18.5, WT, 16.5, TIMBER, M.WoodPlanks)
	box(f, "LakeWall", 17.5, F + 7.6, -4, 18.5, WT, 10, TIMBER, M.WoodPlanks)
	-- the boat door (a roller door, shut): slats down to the water
	box(f, "BoatDoor", 17.6, -1.6, -4, 18.4, F + 7.6, 10, Color3.fromRGB(90, 96, 100), M.Metal)
	for y = -1, F + 7, 1.2 do box(f, "BoatDoorSlat", 17.45, y, -4, 17.6, y + 0.15, 10, Color3.fromRGB(70, 74, 78), M.Metal, { nc = true }) end
	-- lounge partition between the slip hall and the lounge (x 38) with a wide opening
	box(f, "Ceiling", 18.5, WT - 0.4, -11.5, 47.5, WT, 15.5, WHITE, M.Plaster)
	-- gable roof (ridge along x)
	local rf = HK.model(f, "Roof")
	for _, s in ipairs({ -1, 1 }) do
		local a, b = V(33, WT - 0.3, 2 + s * 17), V(33, WT + 7, 2)
		local c = (a + b) / 2
		P(rf, "RoofPanel", V(33, 0.6, (b - a).Magnitude), CFrame.lookAt(c, b), ROOF, M.Metal)
	end
	box(rf, "Ridge", 16.2, WT + 6.7, 1.4, 49.8, WT + 7.3, 2.6, Color3.fromRGB(40, 50, 48), M.Metal)
	HS.tri3(rf, V(17.6, WT, -12.5), V(17.6, WT, 16.5), V(17.6, WT + 6.8, 2), 1, TIMBER2, M.WoodPlanks, "Gable")
	HS.tri3(rf, V(48.4, WT, -12.5), V(48.4, WT, 16.5), V(48.4, WT + 6.8, 2), 1, TIMBER2, M.WoodPlanks, "Gable")
	box(f, "FrontStep", 48.6, G - 0.3, -3.4, 50, F - 0.44, 3.4, STONE, M.Slate)
	return f
end

function PL.rooms(house)
	local R = HK.model(house, "Rooms")
	local CU = WT - 0.4
	do
		local m, g = HK.model(R, "SlipHall"), "PL_Hall"
		PL.boat(m, CFrame.new(26.2, -1.4, 3) * CFrame.Angles(0, math.rad(90), 0), NAVY, true)
		-- life rings and paddles on the south wall
		for i, x in ipairs({ 22, 28 }) do
			local ring = P(m, "LifeRing", V(0.4, 2.4, 2.4), CFrame.new(x, F + 6, -11.3) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(230, 90, 40), M.SmoothPlastic, { nc = true })
			ring.Shape = Enum.PartType.Cylinder
		end
		HK.ceilingLight(m, g, 26, CU, 3, 16)
		sw(m, g, 47.44, F + 4.5, 5, "-x", "Lights")
	end
	do
		local m, g = HK.model(R, "Lounge"), "PL_Lounge"
		HL.sofa(m, at(45.6, F, 11.85, "-x"), 7, Color3.fromRGB(200, 190, 170), NAVY)
		HL.rug(m, at(41, F, 11, "-x"), 5, 7, Color3.fromRGB(190, 170, 140), NAVY)
		HL.plant(m, at(46.5, F, -10.5, "-x"), 4)
		HK.ceilingLight(m, g, 42, CU, 6, 12)
	end
	return R
end

---------------------------------------------------------------------------------------------- build
function PL.buildV2(hs)
	PL.HS = hs
	local pools = {}
	for _, r in ipairs(PL.LAKE) do table.insert(pools, { r[1], r[2], r[3], r[4], -8, -0.6 }) end
	return hs.moveOld(PL, {
		name = "PrivateLake", oldC = V(0, 0, 0), spot = PL.SPOT,
		pads = { { -95.4, 75.4, -120.4, 120.4 } },
		drive = { road = "Rich_BackRoad", pts = { V(1286, 0, 140), V(1268, 0, 141), V(1248, 0, 141), V(1230, 0, 140.5), V(1215.6, 0, 140) }, w = 10, depth = 2.3 },
		style = { color = GRAVEL, mat = M.Pebble, kerb = STONE, kerbMat = M.Slate, noKerbEnd = 0 },
		pools = pools,
		fix = function(house) for _, p in ipairs(house:GetDescendants()) do if p:IsA("BasePart") and p.Name == "WinSill" then p.CFrame = p.CFrame + V(0, 0.03, 0) end end end,
		init = function(L) PL.init(L) end,
	})
end

return PL
