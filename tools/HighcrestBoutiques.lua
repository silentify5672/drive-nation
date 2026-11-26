-- Highcrest boutiques (round 45, stage 5): a row of three boutiques and a cafe on the main road's north side below the
-- low hill: Elan (fashion), Aurum (jewellers), Essence (perfume) and Cafe Highcrest, behind a stone colonnade, with a
-- parking forecourt that meets the road in one wide ramp. LOCAL coordinates (plot centre = origin, pad level 0, rot 0;
-- the road is on the +z side).
local BQ = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, KH, HS, P
BQ.NAME = "HighcrestBoutiques"
BQ.SPOT = { x = 1325, y = 14, z = -561, rot = 0 }
local G, F = 0, 0.8
local WT = 14

local STONEW = Color3.fromRGB(236, 229, 214)
local STONE = Color3.fromRGB(206, 196, 178)
local PAVE = Color3.fromRGB(222, 214, 198)
local CREAM = Color3.fromRGB(246, 240, 228)
local BRONZE = Color3.fromRGB(120, 92, 58)
local GOLD = Color3.fromRGB(200, 164, 90)
local NAVY = Color3.fromRGB(28, 40, 66)
local BLACK = Color3.fromRGB(24, 24, 26)
local BLUSH = Color3.fromRGB(214, 176, 164)
local SAGE = Color3.fromRGB(150, 170, 140)
local WALNUT = Color3.fromRGB(96, 64, 42)
local OAK = Color3.fromRGB(176, 136, 92)
local MARBLE = Color3.fromRGB(240, 238, 234)
local WHITE = Color3.fromRGB(248, 248, 244)
local ASPH = Color3.fromRGB(58, 58, 62)
local GLASSC = Color3.fromRGB(190, 215, 225)

local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function W(f, sp, color, mat) sp.color = color or STONEW; sp.mat = mat or M.Limestone; return VS.wall(f, sp) end
local function label(part, face, text, color, font)
	local sg = Instance.new("SurfaceGui"); sg.Face = face; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 40; sg.Parent = part
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1
	t.TextColor3 = color; t.Font = font or Enum.Font.Garamond; t.TextScaled = true; t.Text = text; t.Parent = sg
end

function BQ.init(L) HK, HL, PB, VS, KH = L.HK, L.HL, L.PB, L.VS, L.KH; P = HK.P; HS = BQ.HS end

-- the four units (x ranges, inside faces), names, colours
BQ.UNITS = {
	{ name = "Elan", sign = "ELAN", x0 = -41.5, x1 = -21.5, awning = BLACK, accent = BLUSH },
	{ name = "Aurum", sign = "AURUM JEWELLERS", x0 = -20.5, x1 = -0.5, awning = NAVY, accent = GOLD },
	{ name = "Essence", sign = "ESSENCE", x0 = 0.5, x1 = 20.5, awning = SAGE, accent = WHITE },
	{ name = "Cafe", sign = "CAFE HIGHCREST", x0 = 21.5, x1 = 41.5, awning = Color3.fromRGB(110, 28, 38), accent = WHITE },
}

---------------------------------------------------------------------------------------------- site
-- plot x -46..46, z -36..26; building x -42..42, z -32..2; colonnade z 2..8; forecourt z 8..26
function BQ.site(house)
	local f = HK.model(house, "Site")
	local rng = Random.new(4848)
	box(f, "Colonnade", -42.6, G - 0.3, 2.6, 42.6, G + 0.04, 8.6, PAVE, M.Limestone)
	box(f, "Forecourt", -46.4, G - 0.3, 8.6, 46.4, G + 0.02, 26.4, ASPH, M.Asphalt)
	for x = -40, 40, 8 do box(f, "BayLine", x - 0.15, G + 0.02, 8.6, x + 0.15, G + 0.05, 18.6, WHITE, M.SmoothPlastic, { nc = true }) end
	for i, q in ipairs({ { -36, "Okami" }, { -12, "Highland" }, { 4, "Solace" }, { 28, "NimbusExecutive" } }) do
		HK.displayCar(f, CFrame.new(q[1], G + 0.02, 13.4) * CFrame.Angles(0, math.rad(180), 0), q[2])
	end
	-- planters with box trees at the ends of the colonnade, lamp posts along the forecourt edge
	for _, x in ipairs({ -44.2, 44.2 }) do
		PB.cypress(f, V(x, G, 0), 12)
		PB.cypress(f, V(x, G, -16), 12)
	end
	-- a low clipped hedge along the forecourt's road side, open at the entrance (x -35 .. -15)
	for _, r in ipairs({ { -46.4, -36.6 }, { -11.4, 46.4 } }) do
		box(f, "Hedge", r[1], G + 0.02, 24.8, r[2], G + 2.2, 26.4, Color3.fromRGB(58, 104, 52), M.Grass)
	end
	return f
end

---------------------------------------------------------------------------------------------- building
function BQ.shell(house)
	local f = HK.model(house, "House")
	local y0 = F - 0.4
	local H1 = WT - y0
	box(f, "Plinth", -42.6, G - 2, -32.6, 42.6, F - 0.4, 2.6, STONE, M.Limestone)
	box(f, "Floor", -42, F - 0.4, -32, 42, F, 2, Color3.fromRGB(226, 222, 214), M.Marble)
	-- shopfronts: each unit a glass door in the middle and display windows either side
	local doors, wins = {}, {}
	for _, u in ipairs(BQ.UNITS) do
		local c = (u.x0 + u.x1) / 2
		table.insert(doors, { c - 2.4, c + 2.4, 8.6, -1, { double = true, glass = true, mode = "Auto", color = BRONZE } })
		table.insert(wins, { c - 6.6, 6, 1.4, 8.6 })
		table.insert(wins, { c + 6.6, 6, 1.4, 8.6 })
	end
	W(f, { name = "Shopfront", axis = "x", line = 2, a = -42.5, b = 42.5, y0 = y0, h = H1, floor = F, out = 1, wins = wins, doors = doors, doorName = "ShopDoor" })
	W(f, { name = "OuterWall", axis = "x", line = -32, a = -42.5, b = 42.5, y0 = y0, h = H1, floor = F, out = -1 })
	W(f, { name = "OuterWall", axis = "z", line = -42, a = -31.5, b = 1.5, y0 = y0, h = H1, floor = F, out = -1 })
	W(f, { name = "OuterWall", axis = "z", line = 42, a = -31.5, b = 1.5, y0 = y0, h = H1, floor = F, out = 1 })
	local hI = WT - 0.4 - y0
	for _, x in ipairs({ -21, 0, 21 }) do W(f, { name = "PartyWall", axis = "z", line = x, a = -31.5, b = 1.5, y0 = y0, h = hI, floor = F }, CREAM, M.Plaster) end
	box(f, "Ceiling", -41.5, WT - 0.4, -31.5, 41.5, WT, 1.5, CREAM, M.Plaster)
	-- colonnade: roof over the walk in front, stone columns, the shop signs on the fascia
	box(f, "Roof", -43, WT, -33, 43, WT + 0.8, 9, Color3.fromRGB(190, 184, 172), M.Concrete)
	for _, r in ipairs({ { -43, 43, -33, -32.4 }, { -43, 43, 8.4, 9 }, { -43, -42.4, -32.4, 8.4 }, { 42.4, 43, -32.4, 8.4 } }) do
		box(f, "RoofUpstand", r[1], WT + 0.8, r[3], r[2], WT + 1.4, r[4], STONEW, M.Limestone)
	end
	box(f, "Cornice", -43.3, WT - 1.2, 9, 43.3, WT + 0.8, 9.3, STONEW, M.Limestone)
	for _, x in ipairs({ -42, -31.5, -21, -10.5, 0, 10.5, 21, 31.5, 42 }) do
		box(f, "ColumnBase", x - 1, G + 0.04, 6.8, x + 1, G + 0.8, 8.8, STONE, M.Limestone)
		HL.vcyl(f, "Column", WT - 1.2 - (G + 0.8), 1.3, CFrame.new(x, G + 0.8, 7.8), STONEW, M.Limestone)
	end
	for _, u in ipairs(BQ.UNITS) do
		local c = (u.x0 + u.x1) / 2
		local sg = box(f, "ShopSign", c - 8, WT - 1.1, 9.3, c + 8, WT + 0.7, 9.5, u.awning, M.SmoothPlastic, { nc = true })
		label(sg, Enum.NormalId.Back, u.sign, GOLD)
		-- awnings over the display windows
		for _, s in ipairs({ -1, 1 }) do
			local ax = c + s * 6.6
			local aw = P(f, "Awning", V(6.6, 0.15, 2.6), CFrame.new(ax, F + 10.4, 3.2) * CFrame.Angles(math.rad(20), 0, 0), u.awning, M.Fabric)
		end
	end
	box(f, "DoorStep", -42, G + 0.04, 2.6, 42, F - 0.44, 2.9, STONE, M.Limestone, { nc = true })
	return f
end

-- a booth for the cafe (as the Overlook's): wall face x = xw, 4.6 out (dir), z0..z0+7.4
local function booth(parent, xw, z0, dir, leather)
	local m = HK.model(parent, "Booth")
	local xa, xb = xw, xw + dir * 4.6
	local x0, x1 = math.min(xa, xb), math.max(xa, xb)
	for _, s in ipairs({ { z0, z0 + 2 }, { z0 + 5.4, z0 + 7.4 } }) do
		box(m, "BoothSeat", x0, F, s[1], x1, F + 1.8, s[2], leather, M.Leather)
		local back = (s[1] == z0) and { z0, z0 + 0.6 } or { z0 + 6.8, z0 + 7.4 }
		box(m, "BoothBack", x0, F + 1.8, back[1], x1, F + 4.6, back[2], leather, M.Leather)
	end
	box(m, "TableBase", x0, F, z0 + 2, x1, F + 2.9, z0 + 5.4, WALNUT, M.Wood)
	box(m, "TableTop", x0, F + 2.9, z0 + 2, x1, F + 3.1, z0 + 5.4, MARBLE, M.Marble)
	local cx = (x0 + x1) / 2 + dir * 0.6
	for _, dz in ipairs({ 2.8, 4.6 }) do HL.vcyl(m, "Cup", 0.5, 0.5, CFrame.new(cx, F + 3.1, z0 + dz), WHITE, M.SmoothPlastic, { nc = true }) end
	return m
end

function BQ.rooms(house)
	local R = HK.model(house, "Rooms")
	local CU = WT - 0.4
	local rng = Random.new(48)
	for i, u in ipairs(BQ.UNITS) do
		local m, g = HK.model(R, u.name), "BQ_" .. u.name
		local c = (u.x0 + u.x1) / 2
		if u.name ~= "Cafe" then
			-- counter across the back, wall displays down both sides (touching it), a display table in the middle
			box(m, "Counter", u.x0, F, -31.5, u.x1, F + 3.6, -28.5, WALNUT, M.Wood)
			box(m, "CounterTop", u.x0, F + 3.6, -31.5, u.x1, F + 3.85, -28.3, MARBLE, M.Marble)
			box(m, "Till", c - 0.8, F + 3.85, -30.6, c + 0.8, F + 4.9, -29.6, BLACK, M.SmoothPlastic)
			for _, s in ipairs({ { u.x0, u.x0 + 2.2 }, { u.x1 - 2.2, u.x1 } }) do
				if u.name == "Elan" then
					-- clothes rails: a wooden back with a rail and folded stacks
					box(m, "WallUnit", s[1], F, -28.5, s[2], F + 1.4, -5, OAK, M.Wood)
					local xr = (s[1] + s[2]) / 2
					box(m, "Rail", xr - 0.1, F + 6.8, -28, xr + 0.1, F + 7, -5.5, GOLD, M.Metal, { nc = true })
					box(m, "RailPost", xr - 0.15, F + 1.4, -28.3, xr + 0.15, F + 7, -28, GOLD, M.Metal)
					box(m, "RailPost", xr - 0.15, F + 1.4, -5.5, xr + 0.15, F + 7, -5.2, GOLD, M.Metal)
					for z = -27, -6.5, 1.5 do
						local col = ({ BLUSH, BLACK, CREAM, NAVY, Color3.fromRGB(120, 140, 160) })[rng:NextInteger(1, 5)]
						box(m, "Garment", xr - 0.9, F + 2.6, z - 0.5, xr + 0.9, F + 6.8, z + 0.5, col, M.Fabric, { nc = true })
					end
				elseif u.name == "Aurum" then
					-- glass jewellery cases
					box(m, "CaseBase", s[1], F, -28.5, s[2], F + 3, -5, BLACK, M.SmoothPlastic)
					box(m, "CaseGlass", s[1] + 0.1, F + 3, -28.4, s[2] - 0.1, F + 4.4, -5.1, GLASSC, M.Glass, { t = 0.6 })
					for z = -27, -6.5, 2 do box(m, "Jewel", (s[1] + s[2]) / 2 - 0.3, F + 3, z - 0.3, (s[1] + s[2]) / 2 + 0.3, F + 3.2, z + 0.3, GOLD, M.Neon, { nc = true }) end
				else
					-- perfume shelves: tall white unit with bottles
					box(m, "ShelfUnit", s[1], F, -28.5, s[2], F + 8, -5, WHITE, M.SmoothPlastic)
					local xf = (s[1] < c) and (s[2] + 0.01) or (s[1] - 0.01)
					for y = F + 2, F + 7, 1.6 do
						for z = -27, -6.5, 1.4 do
							local bxw = (s[1] < c) and { s[2], s[2] + 0.5 } or { s[1] - 0.5, s[1] }
							box(m, "Bottle", bxw[1], y, z - 0.25, bxw[2], y + 0.9, z + 0.25, Color3.fromHSV(rng:NextNumber(), 0.35, 0.95), M.Glass, { nc = true, t = 0.2 })
						end
					end
				end
			end
			-- the display table
			box(m, "DisplayTable", c - 2.5, F, -20, c + 2.5, F + 3, -12, u.accent == WHITE and Color3.fromRGB(230, 230, 230) or WALNUT, M.Wood)
			box(m, "DisplayTop", c - 2.6, F + 3, -20.1, c + 2.6, F + 3.2, -11.9, MARBLE, M.Marble)
			if u.name == "Elan" then
				for _, z in ipairs({ -18, -14 }) do
					HL.vcyl(m, "MannequinStand", 0.6, 0.6, CFrame.new(c, F + 3.2, z), GOLD, M.Metal)
					box(m, "Mannequin", c - 0.8, F + 3.8, z - 0.5, c + 0.8, F + 7.4, z + 0.5, u.accent, M.Fabric)
				end
			elseif u.name == "Aurum" then
				box(m, "CenterCase", c - 2.3, F + 3.2, -19.8, c + 2.3, F + 4.6, -12.2, GLASSC, M.Glass, { t = 0.6 })
			else
				for k = 0, 5 do HL.vcyl(m, "Bottle", 1, 0.5, CFrame.new(c - 1.5 + (k % 3) * 1.5, F + 3.2, -17.5 + math.floor(k / 3) * 3), Color3.fromHSV(k / 6, 0.4, 0.95), M.Glass, { nc = true }) end
			end
			HL.chandelier(m, g, c, CU, -16, 2.6, 2)
			HK.ceilingLight(m, g, c, CU, -4, 10)
		else
			-- cafe: counter with a coffee machine and a pastry case at the back, booths along both side walls
			box(m, "Counter", u.x0, F, -31.5, u.x1, F + 3.6, -28.5, WALNUT, M.Wood)
			box(m, "CounterTop", u.x0, F + 3.6, -31.5, u.x1, F + 3.85, -28.3, MARBLE, M.Marble)
			box(m, "CoffeeMachine", c + 2, F + 3.85, -31.3, c + 5, F + 6.2, -29.4, Color3.fromRGB(190, 190, 196), M.Metal)
			box(m, "PastryCase", c - 6, F + 3.85, -30.6, c - 1, F + 5.4, -28.6, GLASSC, M.Glass, { t = 0.5 })
			for k = 0, 3 do box(m, "Pastry", c - 5.5 + k * 1.2, F + 3.9, -29.9, c - 4.7 + k * 1.2, F + 4.3, -29.1, Color3.fromRGB(210, 160, 90), M.SmoothPlastic, { nc = true }) end
			local menu = box(m, "MenuBoard", c - 5, F + 6.5, -31.5, c + 5, F + 10, -31.4, BLACK, M.Slate, { nc = true })
			label(menu, Enum.NormalId.Front, "ESPRESSO  CAPPUCCINO  FLAT WHITE  CROISSANT", WHITE, Enum.Font.Gotham)
			for k = 0, 2 do booth(m, u.x0, -28.5 + k * 7.4, 1, Color3.fromRGB(110, 28, 38)) end
			for k = 0, 2 do booth(m, u.x1, -28.5 + k * 7.4, -1, Color3.fromRGB(110, 28, 38)) end
			for _, z in ipairs({ -22, -10 }) do HK.pendant(m, g, c, CU, z, 3) end
		end
		sw(m, g, u.x1 - 1.6, F + 4.5, 1.44, "-z", "Lights")
	end
	return R
end

---------------------------------------------------------------------------------------------- build
function BQ.buildV2(hs)
	BQ.HS = hs
	return hs.moveOld(BQ, {
		name = "HighcrestBoutiques", oldC = V(0, 0, 0), spot = BQ.SPOT,
		pads = { { -46.4, 46.4, -36.4, 26.4 } },
		drive = { road = "Rich_MainRoad", pts = { V(1300, 0, -522), V(1300, 0, -534.6) }, w = 20, apronAll = true, flare = 1.5 },
		style = { color = ASPH, mat = M.Asphalt, kerb = STONE, kerbMat = M.Limestone, noKerbEnd = 0 },
		fix = function(house) for _, p in ipairs(house:GetDescendants()) do if p:IsA("BasePart") and p.Name == "WinSill" then p.CFrame = p.CFrame + V(0, 0.03, 0) end end end,
		init = function(L) BQ.init(L) end,
	})
end

return BQ
