-- The Perch (Highcrest medium house 2): a glass box on steel legs over the low hill's east slope, by the main road.
-- Parking pad at road level, a bridge to the door, open-plan living / kitchen / dining, two bedrooms, a bathroom core,
-- a cantilevered deck with a hot tub and a glass balustrade. Round 41.
local PR = {}
local V = Vector3.new
local M = Enum.Material
local CS = game:GetService("CollectionService")
local HK, HL, PB, VS, KH, P
function PR.init(hk, hl, pb, vs, kh, hh) HK = hk; HL = hl; PB = pb; VS = vs; KH = kh; PR.HH = hh; P = hk.P end

PR.G = 13.7 -- parking pad (road level)
PR.F = 14.2 -- house floor
PR.CE = 14.2 + 9.4
PR.H = { x0 = 1482, x1 = 1514, z0 = -362, z1 = -330 }
PR.PAD = { x0 = 1467.2, x1 = 1478, z0 = -372, z1 = -320 }

local STEEL = Color3.fromRGB(52, 54, 58)
local WHITE = Color3.fromRGB(240, 240, 236)
local CONC = Color3.fromRGB(196, 194, 188)
local OAK = Color3.fromRGB(186, 150, 108)
local LINEN = Color3.fromRGB(236, 230, 218)
local SLATEC = Color3.fromRGB(70, 76, 84)
local TEAL = Color3.fromRGB(46, 112, 118)
local MUSTARD = Color3.fromRGB(214, 160, 56)
local GREY = Color3.fromRGB(140, 142, 146)
local GLASS = Color3.fromRGB(170, 205, 220)

local function box(...) return VS.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function rp() local r = RaycastParams.new(); r.FilterType = Enum.RaycastFilterType.Include; r.FilterDescendantsInstances = { workspace.Terrain }; return r end
local function ground(x, z) local h = workspace:Raycast(V(x, 200, z), V(0, -300, 0), rp()); return h and h.Position.Y or 0 end
local function rod(parent, name, a, b, d, color, mat, o)
	local oo = { shape = Enum.PartType.Cylinder }
	for k, v in pairs(o or {}) do if k ~= "shape" then oo[k] = v end end
	return P(parent, name, V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), color, mat, oo)
end
local function bar(parent, name, a, b, w, color, mat, o) -- square steel member between two points
	return P(parent, name, V(w, w, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), color, mat, o)
end

---------------------------------------------------------------------------------------------- terrain: the pad
function PR.terrain()
	local T = workspace.Terrain
	local P0 = PR.PAD
	local reg = Region3.new(V(1464, -4, -376), V(1484, 32, -316))
	local mats, occ = T:ReadVoxels(reg, 4)
	local sx, sy, sz = mats.Size.X, mats.Size.Y, mats.Size.Z
	for i = 1, sx do
		local x = 1464 + (i - 0.5) * 4
		for k = 1, sz do
			local z = -376 + (k - 0.5) * 4
			if x > 1466 and x < 1480 and z > -374 and z < -318 then
				local t = PR.G - 2.3
				for j = 1, sy do
					local yb = -4 + (j - 1) * 4
					local o = math.clamp((t - yb) / 4, 0, 1)
					mats[i][j][k] = o > 0 and M.Ground or M.Air
					occ[i][j][k] = o
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
end
function PR.clearKerbs()
	local bk = game.ServerStorage:FindFirstChild("HighcrestBackup")
	local keep = bk:FindFirstChild("PerchKerbs") or Instance.new("Folder")
	keep.Name = "PerchKerbs"; keep.Parent = bk
	for _, d in ipairs(workspace:GetPartBoundsInBox(CFrame.new(1468, 13, -346), V(6, 8, 56))) do
		if d:GetFullName():find("Rich_MainRoad") and d.Name == "Kerb" then d:SetAttribute("From", d.Parent:GetFullName()); d.Parent = keep end
	end
end

---------------------------------------------------------------------------------------------- site: pad, retaining wall, cars, bridge, garden
function PR.site(house)
	local G, F = PR.G, PR.F
	local f = HK.model(house, "Site")
	local rng = Random.new(202)
	local P0 = PR.PAD
	box(f, "PadPaving", P0.x0, G - 0.3, P0.z0, P0.x1, G, P0.z1, Color3.fromRGB(150, 150, 152), M.Concrete)
	-- retaining wall on the pad's downhill side (to the natural slope)
	for z = P0.z0, P0.z1 - 0.01, 4 do
		local lo = math.min(ground(1482, z + 2), ground(1482, z), ground(1482, z + 4))
		box(f, "PadWall", 1478, lo - 2, z, 1480.4, G, math.min(z + 4, P0.z1), CONC, M.Concrete)
	end
	for _, zz in ipairs({ { P0.z0 - 2.4, P0.z0 }, { P0.z1, P0.z1 + 2.4 } }) do box(f, "PadWall", 1467.2, G - 3, zz[1], 1480.4, G + 0.6, zz[2], CONC, M.Concrete) end
	box(f, "PadEdgeRail", 1479.0, G, P0.z0, 1479.4, G + 3.4, -350.5, STEEL, M.Metal)
	box(f, "PadEdgeRail", 1479.0, G, -341.5, 1479.4, G + 3.4, P0.z1, STEEL, M.Metal)
	for _, z in ipairs({ -371.5, -366, -360, -354, -338, -332, -326, -320.5 }) do end
	HK.displayCar(f, CFrame.new(1472.6, G, -362.5), "TaurexSpectre")
	HK.displayCar(f, CFrame.new(1472.6, G, -329.5) * CFrame.Angles(0, math.pi, 0), "Vantor")
	for _, z in ipairs({ -354.5, -337.5 }) do box(f, "BayLine", 1468, G, z - 0.1, 1478, G + 0.03, z + 0.1, WHITE, M.SmoothPlastic, { nc = true }) end
	HL.lantern(f, CFrame.new(1477.4, G, -349.4), 3)
	HL.lantern(f, CFrame.new(1477.4, G, -342.6), 3)
	-- the bridge to the door (steel frame, oak boards, glass sides)
	local br = HK.model(f, "Bridge")
	box(f, "BridgeRamp", 1478, G, -350.5, 1480.4, F, -341.5, CONC, M.Concrete)
	box(br, "BridgeDeck", 1480.4, F - 0.5, -350, PR.H.x0 - 0.5, F, -342, OAK, M.WoodPlanks)
	box(br, "BridgeBeam", 1480.4, F - 1.3, -350, PR.H.x0 - 0.5, F - 0.5, -349.4, STEEL, M.Metal)
	box(br, "BridgeBeam", 1480.4, F - 1.3, -342.6, PR.H.x0 - 0.5, F - 0.5, -342, STEEL, M.Metal)
	-- the slope under the house: scrub, boulders, a few pines
	for _, q in ipairs({ { 1484, -372 }, { 1500, -370 }, { 1516, -373 }, { 1522, -350 }, { 1524, -326 }, { 1498, -322 }, { 1486, -320 } }) do
		local y = ground(q[1], q[2])
		local m = HK.model(f, "Pine")
		HL.vcyl(m, "PineTrunk", 4, 0.5, CFrame.new(q[1], y - 0.3, q[2]), Color3.fromRGB(96, 74, 56), M.Wood)
		for k = 0, 2 do HL.ball(m, "PineCrown", 3.4 - k * 0.8, CFrame.new(q[1], y + 4 + k * 1.6 + k * 0.03, q[2]), Color3.fromRGB(56, 90, 56), M.Grass, { nc = true }) end
	end
	for k = 1, 8 do
		local x, z = rng:NextNumber(1487, 1512), rng:NextNumber(-360, -332)
		local y = ground(x, z)
		local s = rng:NextNumber(1.2, 2.2)
		local r = P(f, "Boulder", V(s * 1.3, s, s), CFrame.new(x, y + s * 0.25, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), Color3.fromRGB(150, 140, 126), M.Slate)
		local sm = Instance.new("SpecialMesh"); sm.MeshType = Enum.MeshType.Sphere; sm.Parent = r
	end
	return f
end

---------------------------------------------------------------------------------------------- the house on legs
function PR.shell(house)
	local G, F, CE = PR.G, PR.F, PR.CE
	local H = PR.H
	local f = HK.model(house, "House")
	local TOPY = F + 10
	------------------------------------------------ steel frame: columns, beams, braces
	local fr = HK.model(f, "Frame")
	local cols = {}
	for _, x in ipairs({ 1484, 1494, 1504, 1512, 1520 }) do for _, z in ipairs({ -360, -346, -332 }) do table.insert(cols, V(x, 0, z)) end end
	for _, c in ipairs(cols) do
		local g = ground(c.X, c.Z)
		HL.vcyl(fr, "Footing", 0.8, 1.6, CFrame.new(c.X, g - 0.5, c.Z), CONC, M.Concrete)
		box(fr, "Column", c.X - 0.4, g + 0.3, c.Z - 0.4, c.X + 0.4, F - 1.4, c.Z + 0.4, STEEL, M.Metal)
	end
	for _, z in ipairs({ -360, -346, -332 }) do box(fr, "Girder", H.x0 - 0.5, F - 1.4, z - 0.5, 1522, F - 0.8, z + 0.5, STEEL, M.Metal) end
	-- X-braces on the downhill rows
	for _, z in ipairs({ -360, -332 }) do
		for _, xs in ipairs({ { 1504, 1512 }, { 1512, 1520 } }) do
			local ga, gb = ground(xs[1], z), ground(xs[2], z)
			bar(fr, "Brace", V(xs[1] + 0.4, ga + 1.2, z), V(xs[2] - 0.4, F - 1.8, z), 0.25, STEEL, M.Metal, { nc = true })
			bar(fr, "Brace", V(xs[1] + 0.4, F - 1.8, z), V(xs[2] - 0.4, gb + 1.2, z), 0.25, STEEL, M.Metal, { nc = true })
		end
	end
	------------------------------------------------ floor + deck
	box(f, "FloorSlab", H.x0 - 0.5, F - 0.8, H.z0 - 0.5, H.x1 + 0.5, F - 0.3, H.z1 + 0.5, CONC, M.Concrete)
	box(f, "Floor", H.x0 + 0.3, F - 0.3, H.z0 + 0.3, H.x1 - 0.3, F, H.z1 - 0.3, OAK, M.WoodPlanks)
	box(f, "DeckSlab", H.x1 + 0.5, F - 0.8, H.z0 - 0.5, 1522.5, F - 0.4, H.z1 + 0.5, CONC, M.Concrete)
	box(f, "DeckBoards", H.x1 + 0.5, F - 0.4, H.z0 - 0.5, 1522.5, F - 0.1, H.z1 + 0.5, Color3.fromRGB(150, 110, 80), M.WoodPlanks)
	box(f, "Threshold", H.x0 - 0.5, F - 0.3, H.z0 - 0.5, H.x0 + 0.3, F, H.z1 + 0.5, CONC, M.Concrete)
	box(f, "Threshold", H.x1 - 0.3, F - 0.3, H.z0 - 0.5, H.x1 + 0.5, F - 0.1, H.z1 + 0.5, CONC, M.Concrete)
	box(f, "Threshold", H.x0 + 0.3, F - 0.3, H.z0 - 0.5, H.x1 - 0.3, F, H.z0 + 0.3, CONC, M.Concrete)
	box(f, "Threshold", H.x0 + 0.3, F - 0.3, H.z1 - 0.3, H.x1 - 0.3, F, H.z1 + 0.5, CONC, M.Concrete)
	-- glass balustrade round the deck
	for _, r in ipairs({ { "z", 1522.2, H.z0 - 0.5, H.z1 + 0.5 }, { "x", H.z0 - 0.2, H.x1 + 0.5, 1522.5 }, { "x", H.z1 + 0.2, H.x1 + 0.5, 1522.5 } }) do
		if r[1] == "z" then
			box(f, "DeckGlass", r[2] - 0.06, F - 0.1, r[3], r[2] + 0.06, F + 3.4, r[4], GLASS, M.Glass, { t = 0.6 })
			box(f, "DeckRail", r[2] - 0.15, F + 3.4, r[3], r[2] + 0.15, F + 3.6, r[4], STEEL, M.Metal)
		else
			box(f, "DeckGlass", r[3], F - 0.1, r[2] - 0.06, r[4] - 0.3, F + 3.4, r[2] + 0.06, GLASS, M.Glass, { t = 0.6 })
			box(f, "DeckRail", r[3], F + 3.4, r[2] - 0.15, r[4] - 0.3, F + 3.6, r[2] + 0.15, STEEL, M.Metal)
		end
	end
	------------------------------------------------ curtain walls (glass + black mullions); door gaps
	local function curtain(axis, line, a, b, gaps)
		local ranges = { { a, b } }
		for _, g in ipairs(gaps or {}) do
			local nr = {}
			for _, r in ipairs(ranges) do
				if g[2] <= r[1] or g[1] >= r[2] then table.insert(nr, r) else
					if g[1] > r[1] then table.insert(nr, { r[1], g[1] }) end
					if g[2] < r[2] then table.insert(nr, { g[2], r[2] }) end
				end
			end
			ranges = nr
		end
		for _, r in ipairs(ranges) do
			local c = axis == "x" and V((r[1] + r[2]) / 2, (F + CE) / 2, line) or V(line, (F + CE) / 2, (r[1] + r[2]) / 2)
			P(f, "GlassWall", axis == "x" and V(r[2] - r[1], CE - F, 0.3) or V(0.3, CE - F, r[2] - r[1]), CFrame.new(c), GLASS, M.Glass, { t = 0.55, refl = 0.15 })
			local n = math.max(1, math.floor((r[2] - r[1]) / 4 + 0.5))
			for k = 0, n do
				local u = r[1] + k * (r[2] - r[1]) / n
				if axis == "x" then box(f, "Mullion", u - 0.15, F, line - 0.3, u + 0.15, CE, line + 0.3, STEEL, M.Metal)
				else box(f, "Mullion", line - 0.3, F, u - 0.15, line + 0.3, CE, u + 0.15, STEEL, M.Metal) end
			end
		end
	end
	curtain("x", H.z0, H.x0 + 0.3, H.x1 - 0.3)
	curtain("x", H.z1, H.x0 + 0.3, H.x1 - 0.3)
	curtain("z", H.x0, H.z0 - 0.3, H.z1 + 0.3, { { -348.3, -343.7 } })
	curtain("z", H.x1, H.z0 - 0.3, H.z1 + 0.3, { { -344.3, -335.7 }, { -358.3, -353.7 } })
	box(f, "DoorHead", H.x0 - 0.3, F + 8.4, -348.3, H.x0 + 0.3, CE, -343.7, STEEL, M.Metal)
	box(f, "DoorHead", H.x1 - 0.3, F + 8.4, -344.3, H.x1 + 0.3, CE, -335.7, STEEL, M.Metal)
	box(f, "DoorHead", H.x1 - 0.3, F + 8.4, -358.3, H.x1 + 0.3, CE, -353.7, STEEL, M.Metal)
	KH.slider(f, "FrontDoor", "z", H.x0, -348, -344, F, 8.4, -1, 0.6, 4, "Auto", "glass")
	KH.slider(f, "DeckDoorL", "z", H.x1, -344, -340, F, 8.4, 1, 0.6, -4, "Auto", "glass")
	KH.slider(f, "DeckDoorR", "z", H.x1, -340, -336, F, 8.4, 1, 0.6, 4, "Auto", "glass")
	KH.slider(f, "MasterDeckDoor", "z", H.x1, -358, -354, F, 8.4, 1, 0.6, 4, "Prompt", "glass")
	------------------------------------------------ the core (bathroom) + partitions
	local IH = CE - F
	local function iop(u0, u1, h) return { u0, u1, 0, h } end
	PB.wallA(f, "Core", "x", -352, 1496, 1502, F, IH, WHITE, M.Plaster, {}, 0.6)
	PB.wallA(f, "Core", "x", -340, 1496, 1502, F, IH, WHITE, M.Plaster, {}, 0.6)
	PB.wallA(f, "Core", "z", 1496, -351.7, -340.3, F, IH, WHITE, M.Plaster, { iop(-347.0, -344.0, 8.2) }, 0.6)
	PB.wallA(f, "Core", "z", 1502, -351.7, -340.3, F, IH, WHITE, M.Plaster, {}, 0.6)
	PB.wallA(f, "Partition", "x", -352, H.x0 + 0.3, 1495.7, F, IH, WHITE, M.Plaster, { iop(1492, 1495, 8.2) }, 0.6)
	PB.wallA(f, "Partition", "z", 1502, H.z0 + 0.3, -352.3, F, IH, WHITE, M.Plaster, {}, 0.6)
	PB.wallA(f, "Partition", "x", -346, 1502.3, H.x1 - 0.3, F, IH, WHITE, M.Plaster, { iop(1505, 1508, 8.2) }, 0.6)
	PB.doorA(f, "BathDoor", "z", 1496, -347.0, -344.0, F, 8.2, 1, { color = OAK, frame = WHITE, t = 0.6 })
	PB.doorA(f, "Bedroom2Door", "x", -352, 1492, 1495, F, 8.2, -1, { color = OAK, frame = WHITE, t = 0.6 })
	PB.doorA(f, "MasterDoor", "x", -346, 1505, 1508, F, 8.2, -1, { color = OAK, frame = WHITE, t = 0.6 })
	------------------------------------------------ ceiling + roof (thin slab with a deep overhang)
	box(f, "Ceiling", H.x0 + 0.3, CE, H.z0 + 0.3, H.x1 - 0.3, CE + 0.06, H.z1 - 0.3, WHITE, M.Plaster)
	box(f, "RoofSlab", H.x0 - 1.5, F + 10, H.z0 - 1.5, H.x1 + 4.5, F + 10.7, H.z1 + 1.5, WHITE, M.Concrete)
	local rx0, rx1, rz0, rz1 = H.x0 - 1.5, H.x1 + 4.5, H.z0 - 1.5, H.z1 + 1.5
	box(f, "RoofUpstand", rx0, F + 10.7, rz0, rx1, F + 11.3, rz0 + 0.4, STEEL, M.Metal)
	box(f, "RoofUpstand", rx0, F + 10.7, rz1 - 0.4, rx1, F + 11.3, rz1, STEEL, M.Metal)
	box(f, "RoofUpstand", rx0, F + 10.7, rz0 + 0.4, rx0 + 0.4, F + 11.3, rz1 - 0.4, STEEL, M.Metal)
	box(f, "RoofUpstand", rx1 - 0.4, F + 10.7, rz0 + 0.4, rx1, F + 11.3, rz1 - 0.4, STEEL, M.Metal)
	box(f, "CeilingBand", H.x0 - 0.3, CE, H.z0 - 0.3, H.x1 + 0.3, F + 10, H.z0 + 0.3, STEEL, M.Metal)
	box(f, "CeilingBand", H.x0 - 0.3, CE, H.z1 - 0.3, H.x1 + 0.3, F + 10, H.z1 + 0.3, STEEL, M.Metal)
	box(f, "CeilingBand", H.x0 - 0.3, CE, H.z0 + 0.3, H.x0 + 0.3, F + 10, H.z1 - 0.3, STEEL, M.Metal)
	box(f, "CeilingBand", H.x1 - 0.3, CE, H.z0 + 0.3, H.x1 + 0.3, F + 10, H.z1 - 0.3, STEEL, M.Metal)
	return f
end

---------------------------------------------------------------------------------------------- rooms
function PR.rooms(house)
	local F, CE = PR.F, PR.CE
	local R = HK.model(house, "Rooms")
	local NC = { nc = true }
	local WARM = Color3.fromRGB(255, 222, 170)
	------------------------------------------------ living (north-east, the view over the valley) — round 43c layout
	do
		local m, g = HK.model(R, "Living"), "PR_Living"
		HL.rug(m, at(1508.4, F, -338.4, "+x"), 7, 8, LINEN, SLATEC)
		HL.sofa(m, at(1508.92, F, -332.2, "-z"), 9.4, GREY, MUSTARD)
		HL.console(m, at(1503.2, F, -343.15, "+x"), 5, OAK)
		HL.art(m, at(1502.32, F + 6.2, -343.15, "+x"), 4, 2.4, 211)
		for _, x in ipairs({ 1506, 1510 }) do HK.ceilingLight(m, g, x, CE, -338.4, 14) end
		sw(m, g, 1502.36, F + 4.5, -340.9, "+x", "Living room lights")
	end
	------------------------------------------------ kitchen (north-west) + dining
	do
		local m, g = HK.model(R, "Kitchen"), "PR_Kitchen"
		HL.kitchen(m, at(1490.6, F, -331.6, "-z"), 10, WHITE, Color3.fromRGB(60, 62, 66), g)
		HK.fridge(m, at(1483.9, F, -331.7, "-z"))
		for _, x in ipairs({ 1488, 1493 }) do HK.ceilingLight(m, g, x, CE, -334.6, 12) end
		sw(m, g, 1495.64, F + 4.5, -341.6, "-x", "Kitchen lights")
		local d, gd = HK.model(R, "Dining"), "PR_Dining"
		local dt = HL.diningTable(d, CFrame.new(1491.7, F, -340.9), 8, 3, 3, OAK, LINEN)
		for _, c in ipairs(dt:GetChildren()) do if c:IsA("Model") and c.Name:match("Chair") then c:Destroy() end end
		for _, p in ipairs(dt:GetDescendants()) do
			if p.Name == "PedestalCap" then p.CFrame = p.CFrame * CFrame.new(0, -0.04, 0) end
			if p.Name == "Runner" then p:Destroy() end
		end
		HL.bench(d, at(1491.7, F, -343.3, "+z"), 8, OAK)
		HL.bench(d, at(1491.7, F, -338.5, "-z"), 8, OAK)
		for _, x in ipairs({ 1489.7, 1493.7 }) do HK.pendant(d, gd, x, CE, -340.9, 3.2, WARM) end
		sw(d, gd, 1495.64, F + 4.5, -349.6, "-x", "Dining lights")
	end
	------------------------------------------------ bedroom 2 (south-west)
	do
		local m, g = HK.model(R, "Bedroom2"), "PR_Bedroom2"
		HL.bed(m, at(1485.67, F, -358.9, "+x"), 5, 5.4, OAK, LINEN, TEAL)
		HL.console(m, at(1492.15, F, -360.8, "+z"), 7, OAK)
		HL.rug(m, at(1491, F, -355, "+x"), 5, 4, LINEN, TEAL)
		HK.ceilingLight(m, g, 1489, CE, -357, 14)
		sw(m, g, 1490.4, F + 4.5, -352.36, "-z", "Lights")
	end
	------------------------------------------------ master (south-east): bed facing the view
	do
		local m, g = HK.model(R, "Master"), "PR_Master"
		HL.rug(m, at(1510, F, -352, "+x"), 6, 7, LINEN, SLATEC)
		HL.bed(m, at(1505.97, F, -358.6, "+x"), 5.6, 6, STEEL, LINEN, SLATEC)
		HL.nightstand(m, at(1503.25, F, -354.65, "+x"), STEEL, g, 1.4)
		HL.art(m, at(1502.32, F + 6.4, -357.6, "+x"), 3.6, 1.8, 212)
		HK.ceilingLight(m, g, 1508, CE, -353, 14)
		sw(m, g, 1510.4, F + 4.5, -346.36, "-z", "Lights")
	end
	------------------------------------------------ bathroom (core)
	do
		local m, g = HK.model(R, "Bath"), "PR_Bath"
		HL.shower(m, at(1498.4, F, -349.6, "+z"), 4.2, g)
		box(m, "Cupboard", 1500.5, F, -351.7, 1501.7, F + 7.4, -347.4, WHITE, M.Wood)
		PB.wallToilet(m, at(1500.95, F, -340.3, "-z"))
		HL.vanity(m, at(1498.25, F, -341.4, "-z"), 3.7, g)
		HK.ceilingLight(m, g, 1499, CE, -345, 10)
		sw(m, g, 1496.36, F + 4.5, -348.6, "+x", "Lights")
	end
	------------------------------------------------ deck: hot tub, loungers, outdoor sofa
	do
		local m, g = HK.model(R, "Deck"), "PR_Deck"
		local tc = V(1518.4, F - 0.1, -332.9)
		HL.vcyl(m, "HotTub", 2.6, 5.4, CFrame.new(tc), Color3.fromRGB(110, 84, 62), M.WoodPlanks)
		HL.vcyl(m, "HotTubWater", 0.1, 4.6, CFrame.new(tc + V(0, 2.2, 0)), Color3.fromRGB(80, 170, 200), M.Glass, { nc = true, t = 0.3 })
		HL.vcyl(m, "HotTubGlow", 0.06, 4.7, CFrame.new(tc + V(0, 1.6, 0)), Color3.fromRGB(120, 220, 255), M.Neon, { nc = true, t = 0.4 })
		box(m, "HotTubStep", tc.X - 3.6, F - 0.1, tc.Z - 1.0, tc.X - 2.7, F + 1.0, tc.Z + 1.0, Color3.fromRGB(110, 84, 62), M.WoodPlanks)
		for _, z in ipairs({ -356.5, -351.0 }) do HL.lounger(m, CFrame.new(1518.4, F - 0.1, z) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(236, 232, 220)) end
		HL.sofa(m, at(1519.8, F - 0.1, -344.2, "-x"), 5, GREY, TEAL)
		HL.parasol(m, CFrame.new(1515.6, F - 0.1, -360.4), Color3.fromRGB(60, 62, 66))
		HK.ceilingLight(m, g, 1518, F + 10, -346, 18)
		sw(m, g, 1514.36, F + 4.5, -348.8, "+x", "Deck lights")
	end
	return R
end

function PR.build()
	local house = PR.HH.root("ThePerch")
	PR.clearKerbs()
	PR.terrain()
	for _, step in ipairs({ "site", "shell", "rooms" }) do
		if PR[step] then PR[step](house) end
		task.wait()
	end
	return house
end

return PR
