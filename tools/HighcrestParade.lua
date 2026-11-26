-- Highcrest Parade (round 45, stage 5): a deli, a florist and a gym in one stone building on the high hill's east side,
-- beside the main road, with a parking forecourt in front (the drive comes in off the main road at the north end).
-- LOCAL coordinates (plot centre = origin, pad level 0, rot 0); the shopfronts face -x (the road).
local PR = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, KH, HS, P
PR.NAME = "HighcrestParade"
PR.SPOT = { x = 1805, y = 14.5, z = 600, rot = 0 }
local G, F = 0, 0.8
local WT = 13

local STONEW = Color3.fromRGB(232, 226, 212)
local STONE = Color3.fromRGB(200, 190, 172)
local PAVE = Color3.fromRGB(222, 214, 198)
local CREAM = Color3.fromRGB(246, 240, 228)
local BRONZE = Color3.fromRGB(120, 92, 58)
local GOLD = Color3.fromRGB(200, 164, 90)
local NAVY = Color3.fromRGB(28, 40, 66)
local BLACK = Color3.fromRGB(24, 24, 26)
local FOREST = Color3.fromRGB(34, 74, 52)
local BLUSH = Color3.fromRGB(214, 176, 164)
local WALNUT = Color3.fromRGB(96, 64, 42)
local OAK = Color3.fromRGB(176, 136, 92)
local MARBLE = Color3.fromRGB(240, 238, 234)
local WHITE = Color3.fromRGB(248, 248, 244)
local ASPH = Color3.fromRGB(58, 58, 62)
local GLASSC = Color3.fromRGB(190, 215, 225)
local STEELC = Color3.fromRGB(196, 198, 202)
local RUBBER = Color3.fromRGB(40, 40, 44)

local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function W(f, sp, color, mat) sp.color = color or STONEW; sp.mat = mat or M.Limestone; return VS.wall(f, sp) end
local function label(part, face, text, color, font)
	local sg = Instance.new("SurfaceGui"); sg.Face = face; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 40; sg.Parent = part
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1
	t.TextColor3 = color; t.Font = font or Enum.Font.Garamond; t.TextScaled = true; t.Text = text; t.Parent = sg
end

function PR.init(L) HK, HL, PB, VS, KH = L.HK, L.HL, L.PB, L.VS, L.KH; P = HK.P; HS = PR.HS end

-- units (z ranges, inside faces)
PR.UNITS = {
	{ name = "Deli", sign = "HIGHCREST DELI", z0 = -39.5, z1 = -14.5, awning = FOREST },
	{ name = "Florist", sign = "PETAL & STEM", z0 = -13.5, z1 = 11.5, awning = BLUSH },
	{ name = "Gym", sign = "HIGHCREST FITNESS", z0 = 12.5, z1 = 39.5, awning = BLACK },
}

---------------------------------------------------------------------------------------------- site
-- plot x -34..30, z -42..42; forecourt x -34..-14 (aisle -34..-24, bays -24..-14); walk -14..-12; building x -12..28
function PR.site(house)
	local f = HK.model(house, "Site")
	box(f, "Forecourt", -34.4, G - 0.3, -42.4, -14.6, G + 0.02, 42.4, ASPH, M.Asphalt)
	for z = -40, 40, 8 do box(f, "BayLine", -24, G + 0.02, z - 0.15, -14.6, G + 0.05, z + 0.15, WHITE, M.SmoothPlastic, { nc = true }) end
	for _, q in ipairs({ { -36, "Highland" }, { -20, "Okami" }, { 4, "Solace" }, { 28, "NimbusExecutive" } }) do
		HK.displayCar(f, CFrame.new(-19.4, G + 0.02, q[1]) * CFrame.Angles(0, math.rad(-90), 0), q[2])
	end
	box(f, "ShopWalk", -14.6, G - 0.3, -42.4, -12.6, G + 0.04, 42.4, PAVE, M.Limestone)
	-- planters at the forecourt's road side with clipped trees
	for _, z in ipairs({ -10, 14 }) do PB.cypress(f, V(-36.5, G, z), 11) end
	-- clipped hedge along the forecourt's open edges (not across the entrance ramp at the north-west corner)
	box(f, "Hedge", -34.4, G + 0.02, -26, -33, G + 2.4, 42.4, Color3.fromRGB(58, 104, 52), M.Grass)
	box(f, "Hedge", -34.4, G + 0.02, -42.4, -14.6, G + 2.4, -41, Color3.fromRGB(58, 104, 52), M.Grass)
	box(f, "Hedge", -33, G + 0.02, 41, -14.6, G + 2.4, 42.4, Color3.fromRGB(58, 104, 52), M.Grass)
	return f
end

---------------------------------------------------------------------------------------------- building
function PR.shell(house)
	local f = HK.model(house, "House")
	local y0 = F - 0.4
	local H1 = WT - y0
	box(f, "Plinth", -12.6, G - 2, -40.6, 28.6, F - 0.4, 40.6, STONE, M.Limestone)
	box(f, "Floor", -12, F - 0.4, -40, 28, F, 40, Color3.fromRGB(214, 210, 200), M.Slate)
	local doors, wins = {}, {}
	for _, u in ipairs(PR.UNITS) do
		local c = (u.z0 + u.z1) / 2
		table.insert(doors, { c - 2.4, c + 2.4, 8.6, 1, { double = true, glass = true, mode = "Auto", color = BRONZE } })
		table.insert(wins, { c - 7.6, 6, 1.4, 8.4 })
		table.insert(wins, { c + 7.6, 6, 1.4, 8.4 })
	end
	W(f, { name = "Shopfront", axis = "z", line = -12, a = -40.5, b = 40.5, y0 = y0, h = H1, floor = F, out = -1, wins = wins, doors = doors, doorName = "ShopDoor" })
	W(f, { name = "OuterWall", axis = "z", line = 28, a = -40.5, b = 40.5, y0 = y0, h = H1, floor = F, out = 1 })
	W(f, { name = "OuterWall", axis = "x", line = -40, a = -11.5, b = 27.5, y0 = y0, h = H1, floor = F, out = -1, wins = { { 8, 6, 3, 6 } } })
	W(f, { name = "OuterWall", axis = "x", line = 40, a = -11.5, b = 27.5, y0 = y0, h = H1, floor = F, out = 1, wins = { { 0, 6, 3, 6 }, { 16, 6, 3, 6 } } })
	local hI = WT - 0.4 - y0
	for _, z in ipairs({ -14, 12 }) do W(f, { name = "PartyWall", axis = "x", line = z, a = -11.5, b = 27.5, y0 = y0, h = hI, floor = F }, CREAM, M.Plaster) end
	box(f, "Ceiling", -11.5, WT - 0.4, -39.5, 27.5, WT, 39.5, CREAM, M.Plaster)
	-- roof with a canopy over the shop walk, cornice, signs on the canopy fascia
	box(f, "Roof", -15, WT, -41, 29, WT + 0.8, 41, Color3.fromRGB(190, 184, 172), M.Concrete)
	for _, r in ipairs({ { -15, 29, -41, -40.4 }, { -15, 29, 40.4, 41 }, { -15, -14.4, -40.4, 40.4 }, { 28.4, 29, -40.4, 40.4 } }) do
		box(f, "RoofUpstand", r[1], WT + 0.8, r[3], r[2], WT + 1.4, r[4], STONEW, M.Limestone)
	end
	box(f, "Cornice", -15.3, WT - 1.2, -41.3, -15, WT + 0.8, 41.3, STONEW, M.Limestone)
	for _, z in ipairs({ -40, -14, 12, 40 }) do
		box(f, "PierBase", -14.6, G + 0.04, z - 0.9, -12.8, G + 0.8, z + 0.9, STONE, M.Limestone)
		box(f, "Pier", -14.4, G + 0.8, z - 0.6, -13, WT - 1.2, z + 0.6, STONEW, M.Limestone)
	end
	for _, u in ipairs(PR.UNITS) do
		local c = (u.z0 + u.z1) / 2
		local sg = box(f, "ShopSign", -15.5, WT - 1.1, c - 8, -15.3, WT + 0.7, c + 8, u.awning, M.SmoothPlastic, { nc = true })
		label(sg, Enum.NormalId.Left, u.sign, GOLD)
		for _, s in ipairs({ -1, 1 }) do
			P(f, "Awning", V(2.4, 0.15, 6.4), CFrame.new(-13.2, F + 10.2, c + s * 7.6) * CFrame.Angles(0, 0, math.rad(-20)), u.awning, M.Fabric)
		end
	end
	return f
end

function PR.rooms(house)
	local R = HK.model(house, "Rooms")
	local CU = WT - 0.4
	local rng = Random.new(49)
	------------------------------------------------ deli z -39.5..-14.5
	do
		local u = PR.UNITS[1]
		local m, g = HK.model(R, "Deli"), "PR_Deli"
		-- chilled counter across the back, shelves of jars down both sides
		box(m, "DeliCounter", 23.5, F, u.z0, 27.5, F + 3.6, u.z1, WHITE, M.SmoothPlastic)
		box(m, "DeliGlass", 23.6, F + 3.6, u.z0 + 0.5, 24.4, F + 5, u.z1 - 0.5, GLASSC, M.Glass, { t = 0.5 })
		for z = u.z0 + 1.5, u.z1 - 1.5, 2.2 do
			box(m, "Cheese", 25, F + 3.6, z - 0.7, 26.4, F + 4.4, z + 0.7, Color3.fromRGB(235, 200, 110), M.SmoothPlastic, { nc = true })
		end
		for _, s in ipairs({ { u.z0, u.z0 + 2 }, { u.z1 - 2, u.z1 } }) do
			box(m, "Shelves", -11.5, F, s[1], 23.5, F + 7, s[2], OAK, M.Wood)
			local zf = (s[1] < -27) and (s[2]) or (s[1] - 0.5)
			for x = -9, 21, 2 do for y = F + 1.5, F + 6, 1.5 do
				box(m, "Jar", x - 0.4, y, zf, x + 0.4, y + 0.9, zf + 0.5, Color3.fromHSV(rng:NextNumber(0, 0.15), 0.6, 0.8), M.Glass, { nc = true, t = 0.15 })
			end end
		end
		-- a table of hampers in the middle
		box(m, "HamperTable", 2, F, -30, 12, F + 3, -24, WALNUT, M.Wood)
		for x = 3, 11, 2.6 do box(m, "Hamper", x - 1, F + 3, -28.6, x + 1, F + 4.4, -25.4, Color3.fromRGB(176, 140, 90), M.Fabric) end
		HK.pendant(m, g, 7, CU, -27, 3)
		HK.ceilingLight(m, g, -4, CU, -27, 12)
		sw(m, g, -11.44, F + 4.5, -21.5, "+x", "Lights")
	end
	------------------------------------------------ florist z -13.5..11.5
	do
		local u = PR.UNITS[2]
		local m, g = HK.model(R, "Florist"), "PR_Florist"
		box(m, "Counter", 23.5, F, u.z0, 27.5, F + 3.6, u.z1, WALNUT, M.Wood)
		box(m, "CounterTop", 23.3, F + 3.6, u.z0, 27.5, F + 3.85, u.z1, MARBLE, M.Marble)
		for _, s in ipairs({ { u.z0, u.z0 + 2.4 }, { u.z1 - 2.4, u.z1 } }) do
			box(m, "FlowerStand", -11.5, F, s[1], 23.5, F + 2.4, s[2], Color3.fromRGB(70, 70, 74), M.Metal)
			for x = -10, 22, 1.6 do
				local zc = (s[1] + s[2]) / 2
				HL.vcyl(m, "Bucket", 1.2, 1.2, CFrame.new(x, F + 2.4, zc), Color3.fromRGB(180, 182, 186), M.Metal, { nc = true })
				local col = ({ Color3.fromRGB(230, 80, 110), Color3.fromRGB(250, 230, 120), Color3.fromRGB(250, 250, 250), Color3.fromRGB(170, 110, 200), Color3.fromRGB(250, 150, 80) })[rng:NextInteger(1, 5)]
				local fl = P(m, "Flowers", V(1.4, 1.4, 1.4), CFrame.new(x, F + 4.3, zc), col, M.SmoothPlastic, { nc = true })
				fl.Shape = Enum.PartType.Ball
			end
		end
		box(m, "DisplayTable", 2, F, -4, 10, F + 3, 2, OAK, M.Wood)
		for k = 0, 2 do
			HL.vcyl(m, "Vase", 1.4, 1, CFrame.new(3.5 + k * 2.5, F + 3, -1), GLASSC, M.Glass, { nc = true, t = 0.3 })
			local b = P(m, "Bouquet", V(1.8, 1.8, 1.8), CFrame.new(3.5 + k * 2.5, F + 5.2, -1), Color3.fromRGB(230, 120, 150), M.SmoothPlastic, { nc = true })
			b.Shape = Enum.PartType.Ball
		end
		HK.pendant(m, g, 6, CU, -1, 3)
		HK.ceilingLight(m, g, -4, CU, -1, 12)
		sw(m, g, -11.44, F + 4.5, 4.5, "+x", "Lights")
	end
	------------------------------------------------ gym z 12.5..39.5
	do
		local u = PR.UNITS[3]
		local m, g = HK.model(R, "Gym"), "PR_Gym"
		box(m, "GymFloor", -11.5, F, u.z0, 27.5, F + 0.1, u.z1, Color3.fromRGB(46, 46, 50), M.Rubber, { nc = true })
		-- treadmills in a row along the back wall (touching), weights rack + mirror along the south wall
		for k = 0, 3 do
			local z = u.z0 + k * 6.75
			local t = HK.model(m, "Treadmill")
			box(t, "TreadBase", 20.5, F, z, 27.5, F + 1.2, z + 6.75, RUBBER, M.Metal)
			box(t, "TreadBelt", 20.8, F + 1.2, z + 1.2, 27.2, F + 1.3, z + 5.55, Color3.fromRGB(20, 20, 22), M.Rubber, { nc = true })
			box(t, "TreadConsole", 26.4, F + 1.2, z + 1.6, 27.2, F + 5.4, z + 5.15, STEELC, M.Metal)
			box(t, "TreadScreen", 26.2, F + 4.4, z + 2.4, 26.4, F + 5.2, z + 4.35, Color3.fromRGB(60, 160, 220), M.Neon, { nc = true })
		end
		box(m, "WeightRack", -11.5, F, u.z1 - 2.2, 20.5, F + 4, u.z1, RUBBER, M.Metal)
		for x = -10, 19, 2.4 do
			local d = P(m, "Dumbbell", V(1.6, 0.8, 0.8), CFrame.new(x, F + 4.4, u.z1 - 1.1), Color3.fromRGB(60, 60, 64), M.Metal, { nc = true })
		end
		PB.mirror(m, at(4, F + 7.4, u.z1 - 0.02, "-z"), 28, 4)
		-- mats in the middle (flat)
		for k = 0, 2 do box(m, "YogaMat", -4 + k * 6, F + 0.1, 20, 0 + k * 6, F + 0.2, 30, ({ Color3.fromRGB(120, 160, 200), Color3.fromRGB(200, 120, 140), Color3.fromRGB(140, 190, 140) })[k + 1], M.Fabric, { nc = true }) end
		HK.ceilingLight(m, g, 0, CU, 26, 16)
		HK.ceilingLight(m, g, 16, CU, 26, 16)
		sw(m, g, -11.44, F + 4.5, 32.5, "+x", "Lights")
	end
	return R
end

---------------------------------------------------------------------------------------------- build
function PR.buildV2(hs)
	PR.HS = hs
	return hs.moveOld(PR, {
		name = "HighcrestParade", oldC = V(0, 0, 0), spot = PR.SPOT,
		pads = { { -34.4, 30.4, -42.4, 42.4 } },
		drive = { road = "Rich_MainRoad", pts = { V(1752, 0, 561), V(1770.6, 0, 561) }, w = 14, apronAll = true, flare = 1.5 },
		style = { color = ASPH, mat = M.Asphalt, kerb = STONE, kerbMat = M.Limestone, noKerbEnd = 0 },
		fix = function(house) for _, p in ipairs(house:GetDescendants()) do if p:IsA("BasePart") and p.Name == "WinSill" then p.CFrame = p.CFrame + V(0, 0.03, 0) end end end,
		init = function(L) PR.init(L) end,
	})
end

return PR
