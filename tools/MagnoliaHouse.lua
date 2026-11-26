-- Magnolia House (Highcrest medium house 12): a colonial-style house at the west end of the Riad lane. White
-- clapboard, black shutters, a columned wraparound porch, two brick chimneys, a big lawn with a white gazebo,
-- magnolia trees, box hedges and a white picket fence. Round 41.
local MG = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, KH, P
function MG.init(hk, hl, pb, vs, kh, hh) HK = hk; HL = hl; PB = pb; VS = vs; KH = kh; MG.HH = hh; P = hk.P end

MG.G = 3.4
MG.F = 4.6
MG.F2 = 15.0
MG.WT = 25.0
MG.PLOT = { x0 = 1048, x1 = 1106, z0 = 150, z1 = 216 }
MG.H = { x0 = 1060, x1 = 1092, z0 = 176, z1 = 196 }
MG.HOLE = { 1077, 1079.7, 180.9, 191.7 }
MG.LANE = { x0 = 1072, x1 = 1176, z0 = 140.6, z1 = 147.4 }

local WHITE = Color3.fromRGB(244, 242, 236)
local CLAP = Color3.fromRGB(236, 234, 226)
local BLACK = Color3.fromRGB(34, 36, 40)
local BRICK = Color3.fromRGB(150, 74, 56)
local ROOF = Color3.fromRGB(70, 74, 80)
local OAK = Color3.fromRGB(150, 104, 66)
local CHERRY = Color3.fromRGB(110, 54, 40)
local NAVY = Color3.fromRGB(40, 56, 96)
local SAGE = Color3.fromRGB(150, 168, 140)
local CREAM = Color3.fromRGB(238, 228, 206)
local ROSE = Color3.fromRGB(214, 150, 160)
local HEDGE = Color3.fromRGB(56, 96, 50)

local function box(...) return VS.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end

function MG.terrain()
	local T = workspace.Terrain
	local p, L = MG.PLOT, MG.LANE
	local reg = Region3.new(V(1044, -8, 136), V(1180, 20, 220))
	local mats, occ = T:ReadVoxels(reg, 4)
	local sx, sy, sz = mats.Size.X, mats.Size.Y, mats.Size.Z
	for i = 1, sx do
		local x = 1044 + (i - 0.5) * 4
		for k = 1, sz do
			local z = 136 + (k - 0.5) * 4
			local inPlot = x > p.x0 and x < p.x1 and z > p.z0 and z < p.z1
			local lane = x > L.x0 - 2 and x < L.x1 and z > L.z0 - 1 and z < L.z1 + 2.6
			if inPlot or lane then
				local bare = lane or (z < 172 and x > 1062 and x < 1090) or (x > 1056 and x < 1100 and z > 166 and z < 200)
				for j = 1, sy do
					local yb = -8 + (j - 1) * 4
					local o = math.clamp((MG.G - 2.3 - yb) / 4, 0, 1)
					mats[i][j][k] = o > 0 and (bare and M.Ground or M.Grass) or M.Air
					occ[i][j][k] = o
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
end

function MG.magnolia(parent, p, rng)
	local m = HK.model(parent, "Magnolia")
	HL.vcyl(m, "MagnoliaTrunk", 5, 0.7, CFrame.new(p - V(0, 0.5, 0)), Color3.fromRGB(110, 96, 86), M.Wood)
	for k = 1, 8 do
		local q = p + V(rng:NextNumber(-1.3, 1.3), 4.2 + rng:NextNumber(0, 1.6) + k * 0.04, rng:NextNumber(-1.3, 1.3))
		HL.ball(m, k % 3 == 0 and "MagnoliaLeaves" or "MagnoliaBlossom", rng:NextNumber(2.0, 2.8), CFrame.new(q), k % 3 == 0 and Color3.fromRGB(80, 120, 60) or ROSE:Lerp(WHITE, rng:NextNumber(0, 0.5)), M.Grass, { nc = true })
	end
	return m
end

function MG.site(house)
	local G, F = MG.G, MG.F
	local f = HK.model(house, "Site")
	local rng = Random.new(1212)
	local p, L = MG.PLOT, MG.LANE
	------------------------------------------------ white picket fence + gate posts with lamps
	local fe = HK.model(f, "Fence")
	local function fence(x0, z0, x1, z1)
		local d = V(x1 - x0, 0, z1 - z0)
		local n = math.max(1, math.floor(d.Magnitude / 0.9))
		for k = 0, n do
			local c = V(x0, 0, z0) + d * (k / n)
			box(fe, "Picket", c.X - 0.12, G, c.Z - 0.12, c.X + 0.12, G + 3.0, c.Z + 0.12, WHITE, M.Wood)
		end
		box(fe, "FenceRail", math.min(x0, x1) - 0.1, G + 2.2, math.min(z0, z1) - 0.1, math.max(x0, x1) + 0.1, G + 2.4, math.max(z0, z1) + 0.1, WHITE, M.Wood)
	end
	fence(p.x0, p.z0, 1071, p.z0); fence(1083, p.z0, p.x1, p.z0)
	fence(p.x0, p.z1, p.x1, p.z1); fence(p.x0, p.z0, p.x0, p.z1); fence(p.x1, p.z0, p.x1, p.z1)
	for _, x in ipairs({ 1070.4, 1083.6 }) do
		box(fe, "GatePost", x - 0.6, G, p.z0 - 0.6, x + 0.6, G + 4.6, p.z0 + 0.6, WHITE, M.Wood)
		HL.lantern(fe, CFrame.new(x, G + 4.6, p.z0), 0.4)
	end
	PB.doorA(fe, "MagnoliaGate", "x", p.z0, 1071, 1083, G, 3.4, 1, { double = true, color = WHITE, frame = WHITE, mode = "Auto", t = 0.3 })
	for _, d in ipairs(fe:GetChildren()) do if d:IsA("Model") and d.Name:find("MagnoliaGate") then d:SetAttribute("Range", 16) end end
	box(f, "LanePaving", L.x0, G - 0.25, L.z0, L.x1, G, L.z1, Color3.fromRGB(196, 168, 130), M.Cobblestone)
	box(f, "GatePaving", 1071, G - 0.25, L.z1, 1083, G, p.z0 + 0.3, Color3.fromRGB(196, 168, 130), M.Cobblestone)
	------------------------------------------------ the drive: a gravel turning circle with a magnolia in the middle
	box(f, "DriveGravel", 1064, G - 0.25, p.z0 + 0.3, 1090, G, 166.5, Color3.fromRGB(214, 200, 176), M.Pebble)
	HL.vcyl(f, "CircleKerb", 0.4, 7, CFrame.new(1077, G, 160.2), WHITE, M.Slate)
	HL.vcyl(f, "CircleLawn", 0.06, 6.4, CFrame.new(1077, G + 0.4, 160.2), Color3.fromRGB(80, 130, 60), M.Grass, { nc = true })
	MG.magnolia(f, V(1077, G + 0.96, 160.2), rng)
	box(f, "WalkPaving", 1073, G - 0.25, 166.5, 1081, G, 167.5, Color3.fromRGB(196, 168, 130), M.Brick)
	HK.displayCar(f, CFrame.new(1086.6, G, 160) * CFrame.Angles(0, math.rad(180), 0), "Arlo")
	------------------------------------------------ box hedges along the porch, magnolias, the lawn + gazebo
	for _, h in ipairs({ { 1056, 1070, 166.8, 168.4 }, { 1084, 1100, 166.8, 168.4 }, { 1099.6, 1101.2, 168.4, 200 } }) do box(f, "BoxHedge", h[1], G - 0.6, h[3], h[2], G + 2.4, h[4], HEDGE, M.Grass) end
	for _, q in ipairs({ { 1053, 156 }, { 1100, 156 }, { 1053, 190 } }) do MG.magnolia(f, V(q[1], G, q[2]), rng) end
	local gz = HK.model(f, "Gazebo")
	local c = V(1077, G, 206)
	HL.vcyl(gz, "GazeboFloor", 0.8, 10, CFrame.new(c), WHITE, M.WoodPlanks)
	local GT = G + 0.8
	for k = 0, 7 do
		local a = k * math.pi / 4 + math.pi / 8
		local q = c + V(math.cos(a) * 4.4, 0, math.sin(a) * 4.4)
		if k ~= 6 then
			HL.vcyl(gz, "GazeboPost", 7.2, 0.5, CFrame.new(q.X, GT, q.Z), WHITE, M.Wood)
			local a2 = (k + 1) * math.pi / 4 + math.pi / 8
			local q2 = c + V(math.cos(a2) * 4.4, 0, math.sin(a2) * 4.4)
			local mid = (q + q2) / 2
			if k ~= 5 then P(gz, "GazeboRail", V(0.2, 0.25, (q2 - q).Magnitude), CFrame.lookAt(V(mid.X, GT + 2.6, mid.Z), V(q2.X, GT + 2.6, q2.Z)), WHITE, M.Wood) end
			P(gz, "GazeboBeam", V(0.4, 0.5, (q2 - q).Magnitude), CFrame.lookAt(V(mid.X, GT + 7.45, mid.Z), V(q2.X, GT + 7.45, q2.Z)), WHITE, M.Wood)
		else
			HL.vcyl(gz, "GazeboPost", 7.2, 0.5, CFrame.new(q.X, GT, q.Z), WHITE, M.Wood)
			local a2 = (k + 1) * math.pi / 4 + math.pi / 8
			local q2 = c + V(math.cos(a2) * 4.4, 0, math.sin(a2) * 4.4)
			local mid = (q + q2) / 2
			P(gz, "GazeboBeam", V(0.4, 0.5, (q2 - q).Magnitude), CFrame.lookAt(V(mid.X, GT + 7.45, mid.Z), V(q2.X, GT + 7.45, q2.Z)), WHITE, M.Wood)
		end
	end
	local roof = P(gz, "GazeboRoof", V(11, 4, 11), CFrame.new(c + V(0, 0.8 + 7.7 + 2, 0)), ROOF, M.Slate)
	local sm = Instance.new("SpecialMesh"); sm.MeshType = Enum.MeshType.FileMesh; sm.MeshId = "rbxassetid://1033714"; sm.Scale = V(5.6, 4.2, 5.6); sm.Parent = roof
	HL.ball(gz, "GazeboFinial", 0.6, CFrame.new(c + V(0, 0.8 + 7.7 + 4.3, 0)), WHITE, M.Wood)
	HL.bench(gz, at(1077, GT, 209.2, "-z"), 3.4, WHITE)
	HL.bench(gz, at(1080.2, GT, 206, "-x"), 3, WHITE)
	box(f, "GazeboPath", 1076, G - 0.25, 198, 1078, G + 0.02, 201.4, Color3.fromRGB(196, 168, 130), M.Brick)
	for _, q in ipairs({ { 1070, 206 }, { 1084, 206 } }) do HL.lantern(f, CFrame.new(q[1], G, q[2]), 2.6) end
	return f
end

function MG.shell(house)
	local G, F, F2, WT = MG.G, MG.F, MG.F2, MG.WT
	local H, HO = MG.H, MG.HOLE
	local f = HK.model(house, "House")
	box(f, "Plinth", H.x0 - 0.5, G - 0.3, H.z0 - 0.5, H.x1 + 0.5, F - 0.4, H.z1 + 0.5, BRICK, M.Brick)
	box(f, "FloorG", H.x0 + 0.5, F - 0.4, H.z0 + 0.5, H.x1 - 0.5, F, H.z1 - 0.5, OAK, M.WoodPlanks)
	local function op(base, u0, u1, y0, y1) return { u0, u1, y0 - base, y1 - base } end
	local function shutters(axis, line, out, u0, u1, y0, y1)
		for _, u in ipairs({ u0 - 0.8, u1 + 0.8 }) do
			if axis == "x" then box(f, "Shutter", u - 0.6, y0, line + out * 0.5, u + 0.6, y1, line + out * 0.62, BLACK, M.Wood)
			else box(f, "Shutter", line + out * 0.5, y0, u - 0.6, line + out * 0.62, y1, u + 0.6, BLACK, M.Wood) end
		end
	end
	local g0 = F - 0.4
	local LH = F2 - 0.6 - g0
	local gS = { { 1063, 1067 }, { 1084, 1088 } }
	local gN = { { 1063, 1067 }, { 1085, 1089 } }
	PB.wallA(f, "Clapboard", "x", H.z0, H.x0 - 0.5, H.x1 + 0.5, g0, LH, CLAP, M.WoodPlanks, { op(g0, 1063, 1067, F + 2, F + 8), op(g0, 1084, 1088, F + 2, F + 8), op(g0, 1072.8, 1076.8, F, F + 8.4) }, 1)
	PB.wallA(f, "Clapboard", "x", H.z1, H.x0 - 0.5, H.x1 + 0.5, g0, LH, CLAP, M.WoodPlanks, { op(g0, 1063, 1067, F + 2, F + 8), op(g0, 1085, 1089, F + 4.2, F + 7.6) }, 1)
	PB.wallA(f, "Clapboard", "z", H.x0, H.z0 + 0.5, H.z1 - 0.5, g0, LH, CLAP, M.WoodPlanks, { op(g0, 180, 184, F + 2, F + 8) }, 1)
	PB.wallA(f, "Clapboard", "z", H.x1, H.z0 + 0.5, H.z1 - 0.5, g0, LH, CLAP, M.WoodPlanks, { op(g0, 180, 184, F + 2, F + 8), op(g0, 189.4, 193.3, F, F + 8.2) }, 1)
	for _, w in ipairs(gS) do KH.win(f, "x", H.z0, w[1], w[2], F + 2, F + 8, 1); shutters("x", H.z0, -1, w[1], w[2], F + 2, F + 8) end
	KH.win(f, "x", H.z1, 1063, 1067, F + 2, F + 8, 1); shutters("x", H.z1, 1, 1063, 1067, F + 2, F + 8)
	KH.win(f, "x", H.z1, 1085, 1089, F + 4.2, F + 7.6, 1)
	KH.win(f, "z", H.x0, 180, 184, F + 2, F + 8, 1); shutters("z", H.x0, -1, 180, 184, F + 2, F + 8)
	KH.win(f, "z", H.x1, 180, 184, F + 2, F + 8, 1)
	PB.doorA(f, "FrontDoor", "x", H.z0, 1072.8, 1076.8, F, 8.4, 1, { color = NAVY, frame = WHITE, mode = "Auto", flush = true })
	box(f, "Fanlight", 1072.8, F + 8.6, H.z0 - 0.06, 1076.8, F + 9.4, H.z0 + 0.06, HK.C.Glass, M.Glass, { t = 0.4 })
	PB.doorA(f, "SideDoor", "z", H.x1, 189.4, 193.3, F, 8.2, 1, { color = WHITE, frame = WHITE, flush = true })
	------------------------------------------------ upper floor
	for _, b in ipairs(PB.rectMinus(H.x0 - 0.5, H.x1 + 0.5, H.z0 - 0.5, H.z1 + 0.5, { HO })) do
		box(f, "UpperSlab", b[1], F2 - 0.6, b[3], b[2], F2 - 0.3, b[4], WHITE, M.Plaster)
		box(f, "FloorU", b[1], F2 - 0.3, b[3], b[2], F2, b[4], OAK, M.WoodPlanks)
	end
	for _, b in ipairs(PB.rectMinus(H.x0 + 0.5, H.x1 - 0.5, H.z0 + 0.5, H.z1 - 0.5, { HO })) do box(f, "CeilingG", b[1], F2 - 0.66, b[3], b[2], F2 - 0.6, b[4], WHITE, M.Plaster) end
	local UH = WT - F2
	local uS = { { 1063, 1067 }, { 1073.6, 1075.6 }, { 1084, 1088 } }
	local uN = { { 1064, 1067 }, { 1084, 1088 } }
	PB.wallA(f, "Clapboard", "x", H.z0, H.x0 - 0.5, H.x1 + 0.5, F2, UH, CLAP, M.WoodPlanks, { op(F2, 1063, 1067, F2 + 2.4, F2 + 7.6), op(F2, 1073.6, 1075.6, F2 + 3.4, F2 + 7.6), op(F2, 1084, 1088, F2 + 2.4, F2 + 7.6) }, 1)
	PB.wallA(f, "Clapboard", "x", H.z1, H.x0 - 0.5, H.x1 + 0.5, F2, UH, CLAP, M.WoodPlanks, { op(F2, 1064, 1067, F2 + 4.4, F2 + 7.4), op(F2, 1084, 1088, F2 + 2.4, F2 + 7.6) }, 1)
	PB.wallA(f, "Clapboard", "z", H.x0, H.z0 + 0.5, H.z1 - 0.5, F2, UH, CLAP, M.WoodPlanks, { op(F2, 178.6, 181.6, F2 + 2.4, F2 + 7.6) }, 1)
	PB.wallA(f, "Clapboard", "z", H.x1, H.z0 + 0.5, H.z1 - 0.5, F2, UH, CLAP, M.WoodPlanks, { op(F2, 182, 185, F2 + 2.4, F2 + 7.6) }, 1)
	KH.win(f, "x", H.z0, 1063, 1067, F2 + 2.4, F2 + 7.6, 1); shutters("x", H.z0, -1, 1063, 1067, F2 + 2.4, F2 + 7.6)
	KH.win(f, "x", H.z0, 1073.6, 1075.6, F2 + 3.4, F2 + 7.6, 1)
	KH.win(f, "x", H.z0, 1084, 1088, F2 + 2.4, F2 + 7.6, 1); shutters("x", H.z0, -1, 1084, 1088, F2 + 2.4, F2 + 7.6)
	KH.win(f, "x", H.z1, 1064, 1067, F2 + 4.4, F2 + 7.4, 1)
	KH.win(f, "x", H.z1, 1084, 1088, F2 + 2.4, F2 + 7.6, 1); shutters("x", H.z1, 1, 1084, 1088, F2 + 2.4, F2 + 7.6)
	KH.win(f, "z", H.x0, 178.6, 181.6, F2 + 2.4, F2 + 7.6, 1); shutters("z", H.x0, -1, 178.6, 181.6, F2 + 2.4, F2 + 7.6)
	KH.win(f, "z", H.x1, 182, 185, F2 + 2.4, F2 + 7.6, 1); shutters("z", H.x1, 1, 182, 185, F2 + 2.4, F2 + 7.6)
	box(f, "CeilingU", H.x0 + 0.5, WT - 0.06, H.z0 + 0.5, H.x1 - 0.5, WT, H.z1 - 0.5, WHITE, M.Plaster)
	------------------------------------------------ partitions
	local function iop(u0, u1, h) return { u0, u1, 0, h } end
	local PG = F2 - 0.66 - F
	-- round 43c: the ground floor is one open plan (a wide arch to the living room, the hall open to the
	-- dining room and kitchen), so every room has space to walk round its furniture
	PB.wallA(f, "Partition", "z", 1072, H.z0 + 0.5, H.z1 - 0.5, F, PG, WHITE, M.Plaster, { iop(179, 193, 9.0) }, 0.6)
	KH.frame(f, "z", 1072, 179, 193, F, F + 9.0, 0.6, WHITE)
	PB.wallA(f, "Partition", "z", 1080, 180.9, H.z1 - 0.5, F, PG, WHITE, M.Plaster, {}, 0.6)
	local PU = WT - 0.06 - F2
	PB.wallA(f, "Partition", "z", 1072, H.z0 + 0.5, H.z1 - 0.5, F2, PU, WHITE, M.Plaster, { iop(181.6, 185.2, 8), iop(188.6, 192.2, 8) }, 0.6)
	PB.wallA(f, "Partition", "x", 188, H.x0 + 0.5, 1071.7, F2, PU, WHITE, M.Plaster, {}, 0.6)
	PB.wallA(f, "Partition", "z", 1080, H.z0 + 0.5, H.z1 - 0.5, F2, PU, WHITE, M.Plaster, { iop(176.8, 180.4, 8), iop(191.6, 195.2, 8) }, 0.6)
	box(f, "DoorJambFill", 1079.7, F2, 176.5, 1080.3, F2 + 8, 176.8, WHITE, M.Plaster)
	box(f, "DoorJambFill", 1079.7, F2, 195.2, 1080.3, F2 + 8, 195.5, WHITE, M.Plaster)
	PB.wallA(f, "Partition", "x", 186, 1080.3, H.x1 - 0.5, F2, PU, WHITE, M.Plaster, {}, 0.6)
	local DO = { color = WHITE, frame = WHITE, t = 0.6, flush = true }
	PB.doorA(f, "MasterDoor", "z", 1072, 181.6, 185.2, F2, 8, -1, DO)
	PB.doorA(f, "BathDoor", "z", 1072, 188.6, 192.2, F2, 8, -1, DO)
	PB.doorA(f, "Bedroom2Door", "z", 1080, 176.8, 180.4, F2, 8, 1, DO)
	PB.doorA(f, "Bedroom3Door", "z", 1080, 191.6, 195.2, F2, 8, 1, DO)
	------------------------------------------------ the stair (white risers, oak treads) + landing rails
	local st = HK.model(f, "Stair")
	local n = 12
	local rise = (F2 - F) / n
	local tread = (HO[4] - HO[3]) / (n - 1)
	for k = 1, n - 1 do box(st, "StairStep", HO[1], F, HO[3] + (k - 1) * tread, HO[2], F + k * rise, HO[3] + k * tread, OAK, M.Wood) end
	box(st, "StairSkirt", HO[1] - 0.3, F, HO[3], HO[1], F + 1.0, HO[4], WHITE, M.Wood)
	box(st, "Newel", HO[1] - 0.55, F, HO[3], HO[1] - 0.05, F + 3.6, HO[3] + 0.5, CHERRY, M.Wood)
	do
		local a = V(HO[1] + 0.15, F + rise + 3.0, HO[3] + 0.4)
		local b = V(HO[1] + 0.15, F2 + 2.6, HO[4] - 1.4)
		P(st, "Handrail", V(0.25, 0.2, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), CHERRY, M.Wood)
	end
	for k = 2, n - 1, 2 do
		local z = HO[3] + (k - 0.5) * tread
		box(st, "Baluster", HO[1] + 0.08, F + k * rise, z - 0.07, HO[1] + 0.22, F + k * rise + 2.75, z + 0.07, WHITE, M.Wood, { nc = true })
	end
	box(f, "LandingRail", HO[1] - 0.25, F2, HO[3] - 0.25, HO[2], F2 + 3.2, HO[3], WHITE, M.Wood)
	box(f, "LandingRail", HO[1] - 0.25, F2, HO[3], HO[1], F2 + 3.2, HO[4], WHITE, M.Wood)
	------------------------------------------------ roof, chimneys
	KH.roof(f, "Roof", H.x0, H.x1, H.z0, H.z1, WT, 0.6, 1.4, 1.4, 1.2, 0.6, 1.0, WT - 0.0, CLAP)
	for _, d in ipairs(f:GetChildren()) do if d.Name == "RoofSlab" then d.Color = ROOF; d.Material = M.Slate end end
	local yr = WT + 0.6 * 10
	for _, x in ipairs({ H.x0 - 2.6 }) do
		box(f, "Chimney", x, G - 0.3, 188.4, x + 2.6, yr + 2.6, 192.4, BRICK, M.Brick)
		box(f, "ChimneyCap", x, yr + 2.6, 188.4, x + 2.6, yr + 3.0, 192.4, Color3.fromRGB(110, 106, 100), M.Slate)
	end
	box(f, "Chimney", 1084, yr - 4, 186, 1087, yr + 2.6, 188.6, BRICK, M.Brick)
	box(f, "ChimneyCap", 1084, yr + 2.6, 186, 1087, yr + 3.0, 188.6, Color3.fromRGB(110, 106, 100), M.Slate)
	------------------------------------------------ the wraparound porch (south + east)
	local po = HK.model(f, "Porch")
	local PT = F + 9.2
	box(po, "PorchFloor", 1057.5, G, 169.8, 1098.6, F, H.z0 - 0.5, WHITE, M.WoodPlanks)
	box(po, "PorchFloor", H.x1 + 0.5, G, H.z0 - 0.5, 1098.6, F, 197, WHITE, M.WoodPlanks)
	for k = 0, 2 do box(po, "PorchStep", 1072.5, G, 169.8 - (k + 1) * 0.9, 1077.5, F - (k + 1) * 0.3 - 0.0, 169.8 - k * 0.9, WHITE, M.WoodPlanks) end
	local cols = {}
	for _, x in ipairs({ 1058.2, 1064, 1070.2, 1079.8, 1086, 1092, 1097.9 }) do table.insert(cols, V(x, 0, 170.5)) end
	for _, z in ipairs({ 178, 184, 190, 196.3 }) do table.insert(cols, V(1097.9, 0, z)) end
	for _, c in ipairs(cols) do
		HL.vcyl(po, "PorchColumn", PT - F, 0.8, CFrame.new(c.X, F, c.Z), WHITE, M.Wood)
		box(po, "ColumnCap", c.X - 0.6, PT - 0.3, c.Z - 0.6, c.X + 0.6, PT, c.Z + 0.6, WHITE, M.Wood)
	end
	-- railings between the columns (not across the steps)
	local function rail(a, b)
		local d = b - a
		local len = d.Magnitude
		local mid = (a + b) / 2
		P(po, "PorchRail", V(0.3, 0.2, len - 0.8), CFrame.lookAt(V(mid.X, F + 2.8, mid.Z), V(b.X, F + 2.8, b.Z)), WHITE, M.Wood)
		P(po, "PorchRail", V(0.3, 0.2, len - 0.8), CFrame.lookAt(V(mid.X, F + 0.4, mid.Z), V(b.X, F + 0.4, b.Z)), WHITE, M.Wood)
		local nb = math.floor(len / 0.7)
		for k = 1, nb - 1 do
			local q = a + d * (k / nb)
			box(po, "PorchBaluster", q.X - 0.07, F + 0.5, q.Z - 0.07, q.X + 0.07, F + 2.7, q.Z + 0.07, WHITE, M.Wood, { nc = true })
		end
	end
	for i = 1, #cols - 1 do
		local a, b = cols[i], cols[i + 1]
		if not (a.X == 1070.2 and b.X == 1079.8) then rail(a, b) end
	end
	-- porch roof: a low-pitched lean-to against the house
	local s = 0.25
	local function slab(a, b, w)
		local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0) * CFrame.new(0, 0.2, 0)
		P(po, "PorchRoof", V((b - a).Magnitude, 0.4, w), cf, ROOF, M.Slate)
	end
	slab(V(1078, PT + 6 * s, H.z0 - 0.5), V(1078, PT - 0.6 * s, 169.6), 42.2)
	slab(V(H.x1 + 0.5, PT + 6 * s, 186.9), V(1099.1, PT - 0.6 * s, 186.9), 20.6)
	box(po, "PorchBeam", 1057.6, PT, 170.1, 1098.6, PT + 0.5, 170.9, WHITE, M.Wood)
	box(po, "PorchBeam", 1097.5, PT, 170.9, 1098.3, PT + 0.5, 196.9, WHITE, M.Wood)
	box(po, "PorchCeiling", 1057.6, PT + 0.3, 170.9, 1097.5, PT + 0.36, H.z0 - 0.5, Color3.fromRGB(170, 200, 210), M.SmoothPlastic, { nc = true })
	box(po, "PorchCeiling", H.x1 + 0.5, PT + 0.3, H.z0 - 0.5, 1097.5, PT + 0.36, 196.9, Color3.fromRGB(170, 200, 210), M.SmoothPlastic, { nc = true })
	-- rocking chairs + a porch swing
	for _, x in ipairs({ 1062, 1066 }) do
		local m = HK.model(po, "RockingChair")
		box(m, "RockerSeat", x - 0.9, F + 1.4, 172.2, x + 0.9, F + 1.7, 174.0, WHITE, M.Wood)
		box(m, "RockerBack", x - 0.9, F + 1.7, 174.0, x + 0.9, F + 4.6, 174.3, WHITE, M.Wood)
		for _, dx in ipairs({ -0.85, 0.85 }) do box(m, "Rocker", x + dx - 0.08, F, 171.6, x + dx + 0.08, F + 1.4, 174.4, WHITE, M.Wood) end
	end
	local sg = HK.model(po, "PorchSwing")
	box(sg, "SwingSeat", 1094.6, F + 1.6, 179.4, 1096.6, F + 1.9, 184.4, WHITE, M.Wood)
	box(sg, "SwingBack", 1096.6, F + 1.9, 179.4, 1096.9, F + 4.2, 184.4, WHITE, M.Wood)
	box(sg, "SwingCushion", 1094.7, F + 1.9, 179.6, 1096.5, F + 2.2, 184.2, NAVY, M.Fabric)
	for _, z in ipairs({ 179.6, 184.2 }) do box(sg, "SwingChain", 1095.55, F + 1.9, z - 0.05, 1095.65, PT - 0.06, z + 0.05, Color3.fromRGB(120, 120, 124), M.Metal, { nc = true }) end
	for _, q in ipairs({ { 1071.2, 174.5 }, { 1078.6, 174.5 } }) do VS.potTree(po, V(q[1], F, q[2]), "lemon") end
	return f
end

function MG.rooms(house)
	local F, F2, WT = MG.F, MG.F2, MG.WT
	local CG, CU = F2 - 0.66, WT - 0.06
	local R = HK.model(house, "Rooms")
	local NC = { nc = true }
	-- round 43c: every room re-laid for a 3.5-stud walker (furniture flush to walls, open floor everywhere else)
	------------------------------------------------ living room: fireplace on the west chimney, sofa facing it
	do
		local m, g = HK.model(R, "Living"), "MG_Living"
		HK.fireplace(m, at(1060.5, F, 192.0, "+x"), 4, g)
		HL.art(m, at(1060.62, F + 7.2, 192.0, "+x"), 3, 2, 1201)
		HL.rug(m, at(1065.4, F, 188.6, "+x"), 6, 7, CREAM, NAVY)
		HL.sofa(m, at(1069.8, F, 192.42, "-x"), 6, SAGE, CREAM)
		for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") and d.Name == "Welt" then d.CFrame = d.CFrame + V(0, 0.04, 0) end end
		HK.bookshelf(m, at(1061.2, F, 178.21, "+x"), 3.4, 8, WHITE)
		HL.chandelier(m, g, 1066, CG, 186, 2.4, 2)
		sw(m, g, 1071.64, F + 4.5, 178.2, "-x", "Living room lights")
	end
	------------------------------------------------ hall
	do
		local m, g = HK.model(R, "Hall"), "MG_Hall"
		HL.rug(m, at(1074.6, F, 178.6, "-z"), 4, 3, NAVY, CREAM)
		HL.chandelier(m, g, 1075.4, CG, 178.6, 1.8, 1.6)
		sw(m, g, 1078.4, F + 4.5, 176.56, "+z", "Hall lights")
	end
	------------------------------------------------ dining: long table under the east window, one bench
	do
		local m, g = HK.model(R, "Dining"), "MG_Dining"
		local dt = HL.diningTable(m, CFrame.new(1090.1, F, 179.4) * CFrame.Angles(0, math.rad(90), 0), 5, 2.8, 2, CHERRY, CREAM)
		for _, c in ipairs(dt:GetChildren()) do if c:IsA("Model") and c.Name:match("Chair") then c:Destroy() end end
		for _, p in ipairs(dt:GetDescendants()) do
			if p.Name == "PedestalCap" then p.CFrame = p.CFrame * CFrame.new(0, -0.04, 0) end
			if p.Name == "Runner" then p:Destroy() end
		end
		HL.bench(m, at(1087.8, F, 179.4, "+x"), 5, CHERRY)
		HL.chandelier(m, g, 1089.4, CG, 179, 2.2, 1.8)
		sw(m, g, 1083.4, F + 4.5, 176.56, "+z", "Dining lights")
	end
	------------------------------------------------ kitchen: farmhouse run along the north wall
	do
		local m, g = HK.model(R, "Kitchen"), "MG_Kitchen"
		HL.kitchen(m, at(1084.8, F, 194.3, "-z"), 8.8, SAGE, Color3.fromRGB(236, 232, 222), g)
		box(m, "Fridge", 1089.3, F, 192.9, 1091.5, F + 7.2, 195.5, Color3.fromRGB(226, 224, 216), M.SmoothPlastic)
		for _, x in ipairs({ 1083.4, 1087.0 }) do HK.pendant(m, g, x, CG, 190.4, 3.4, Color3.fromRGB(255, 220, 170)) end
		sw(m, g, 1091.44, F + 4.5, 187.4, "-x", "Kitchen lights")
	end
	------------------------------------------------ master + bath
	do
		local m, g = HK.model(R, "Master"), "MG_Master"
		HL.bed(m, at(1064.15, F2, 179.3, "+x"), 5.0, 6, CHERRY, CREAM, NAVY)
		HL.rug(m, at(1066, F2, 184.2, "+x"), 6, 5, CREAM, ROSE)
		HL.chandelier(m, g, 1066, CU, 183, 2, 1.6)
		sw(m, g, 1071.64, F2 + 4.5, 186.4, "-x", "Bedroom lights")
		local b, gb = HK.model(R, "Bath"), "MG_Bath"
		local tub = HL.bathtub(b, CFrame.new(1064.1, F2, 194.1) * CFrame.Angles(0, math.rad(90), 0), 5.95, 2.8, gb)
		VS.tubDeck(b, tub, 1060.5, 192.7, 1067.1, 195.5, F2)
		PB.wallToilet(b, at(1067.85, F2, 195.5, "-z"))
		HL.vanity(b, at(1070.2, F2, 194.4, "-z"), 2.8, gb)
		HK.ceilingLight(b, gb, 1066, CU, 190.5, 10)
		sw(b, gb, 1071.64, F2 + 4.5, 192.6, "-x", "Lights")
	end
	------------------------------------------------ bedrooms 2 + 3
	do
		local m, g = HK.model(R, "Bedroom2"), "MG_Bedroom2"
		HL.bed(m, at(1087.85, F2, 183.2, "-x"), 4.4, 6, WHITE, CREAM, ROSE)
		HK.ceilingLight(m, g, 1086, CU, 181, 12)
		sw(m, g, 1080.36, F2 + 4.5, 182.4, "+x", "Lights")
	end
	do
		local m, g = HK.model(R, "Bedroom3"), "MG_Bedroom3"
		HL.bed(m, at(1087.85, F2, 188.6, "-x"), 4.0, 6, OAK, CREAM, SAGE)
		HK.ceilingLight(m, g, 1086, CU, 191, 12)
		sw(m, g, 1080.36, F2 + 4.5, 189.4, "+x", "Lights")
	end
	------------------------------------------------ landing
	do
		local m, g = HK.model(R, "Landing"), "MG_Landing"
		HL.rug(m, at(1074.6, F2, 186, "+z"), 3, 10, NAVY, CREAM)
		HL.art(m, at(1072.36, F2 + 6, 178.4, "+x"), 2, 2.6, 1202)
		HK.ceilingLight(m, g, 1076, CU, 186, 12)
		sw(m, g, 1076.6, F2 + 4.5, 176.56, "+z", "Landing lights")
	end
	return R
end

function MG.build()
	local house = MG.HH.root("MagnoliaHouse")
	MG.terrain()
	for _, step in ipairs({ "site", "shell", "rooms" }) do
		if MG[step] then MG[step](house) end
		task.wait()
	end
	return house
end

-- round 43c: map v2 spot on the flat south-west of the high hill, gate facing east, drive down from the main road
MG.SPOT = { x = 1290, y = 10, z = 575, rot = -90 }
function MG.buildV2(HS)
	local V = Vector3.new
	return HS.moveOld(MG, {
		name = "MagnoliaHouse", oldC = V(1077, MG.G, 183), spot = MG.SPOT,
		pads = { { 1047.6, 1106.4, 146.6, 216.4 } },
		drive = { road = "Rich_MainRoad", pts = { V(1408, 0, 548), V(1380, 0, 556), V(1352, 0, 568), V(1336, 0, 575), V(1325.6, 0, 575) }, w = 10 },
		style = { color = Color3.fromRGB(196, 168, 130), mat = Enum.Material.Cobblestone, kerb = Color3.fromRGB(240, 240, 236), kerbMat = Enum.Material.Limestone, noKerbEnd = 0 },
		remove = { "LanePaving" },
		init = function(L) MG.init(L.HK, L.HL, L.PB, L.VS, L.KH, L.HH) end,
	})
end
return MG
