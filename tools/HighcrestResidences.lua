-- Highcrest Residences + The Auto Vault (round 46, prepared 2026-11-15 morning; replaces the low hotel building when the
-- creator says go). A 20-floor apartment tower (lobby double height, residents' club floors, apartments, pool club on
-- floor 11, grand apartments, sky lounge, two-floor penthouse, sky garden + helipad on the roof) and a glass car
-- vending tower beside it (2 columns of 15 glass bays, a lift in the middle, collection hall below, an infinity pool on
-- its roof reached by a glass sky bridge from floor 11). LOCAL coordinates: the old hotel's plot centre = origin
-- (world (1820, 3.2, -75)), pad level 0, rot 0 (local axes = world axes). -x = the drive / forecourt, -z = the golf
-- course side, +z = the hill (funicular), +x = the highway side.
local RS = {}
local V = Vector3.new
local M = Enum.Material
local CS = game:GetService("CollectionService")
local HK, HL, PB, VS, KH, HS, P
RS.NAME = "HighcrestResidences"
RS.SPOT = { x = 1820, y = 3.2, z = -75, rot = 0 }
local G, F = 0, 0.8

------------------------------------------------------------------ the plan
local TX0, TX1, TZ0, TZ1 = -36, 28, 6, 86 -- tower outer faces
local IX0, IX1, IZ0, IZ1 = -35, 27, 7, 85 -- inner faces (glass line)
RS.T = { TX0, TX1, TZ0, TZ1 }
local LV = {}
LV[1] = F; LV[2] = 16.8
for n = 3, 20 do LV[n] = 32.8 + 16 * (n - 3) end
LV[21] = 32.8 + 16 * 18 -- the roof (320.8)
RS.LV = LV
local ZS, ZN = 36, 56 -- the lift lobby band runs between these (south block z 7..36, north block z 56..85)
local LX0, LX1 = 11, 19 -- lift shafts (A: z 40..48, B: z 48..56), doors on the x = 11 face
local SX0, SX1 = 19, 27 -- the fire stair (landing z 36..40, flights z 40..51.2, mid landing z 51.2..56)
RS.LIFTS = { A = { 41, 48.5 }, B = { 48.5, 56 } } -- (the vestibule in front of the stair door is z 36.4..40.6)
local LDOOR = { A = { 42.4, 47.1 }, B = { 49.9, 54.6 } }
RS.STOPS = { 1, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21 }
RS.FLOORNAMES = { [1] = "Lobby", [3] = "Gym + library", [4] = "Cinema + games", [11] = "Pool club", [18] = "Sky lounge", [19] = "Penthouse", [20] = "Penthouse upper", [21] = "Sky garden" }
-- the vault
local VX0, VX1, VZ0, VZ1 = -36, -12, -48, -14
local VC1, VC2 = { -48, -37 }, { -25, -14 } -- bay columns (z), the lift shaft between them (z -37..-25)
local BY = {}
for k = 1, 15 do BY[k] = 18 + (k - 1) * 9.2 end
RS.BY = BY
local DECK = { -46, 2, -56, -12 } -- pool deck on the vault's roof (top = floor 11 = 160.8)
local POOL = { -40, -4, -53, -41 } -- terrain water (world 4-grid: x multiple of 4, z = 3 mod 4), water world 160..163.6
RS.POOL, RS.DECK = POOL, DECK
local BRIDGE = { -20, -12 } -- x span of the sky bridge (z -12..6)

------------------------------------------------------------------ colours
local STONEW = Color3.fromRGB(238, 233, 222)
local STONE = Color3.fromRGB(210, 202, 188)
local PAVE = Color3.fromRGB(224, 216, 200)
local CONC = Color3.fromRGB(196, 192, 186)
local DARK = Color3.fromRGB(46, 46, 50)
local STEEL = Color3.fromRGB(58, 60, 66)
local CREAM = Color3.fromRGB(246, 241, 230)
local BRONZE = Color3.fromRGB(126, 96, 60)
local GOLD = Color3.fromRGB(204, 168, 96)
local NAVY = Color3.fromRGB(26, 38, 64)
local EMERALD = Color3.fromRGB(24, 84, 64)
local BLUSH = Color3.fromRGB(214, 178, 166)
local WALNUT = Color3.fromRGB(92, 62, 40)
local OAK = Color3.fromRGB(178, 140, 98)
local MARBLE = Color3.fromRGB(242, 240, 236)
local MARBLED = Color3.fromRGB(40, 40, 44)
local WHITE = Color3.fromRGB(248, 248, 244)
local GLASS = Color3.fromRGB(150, 196, 214)
local GLASSV = Color3.fromRGB(176, 214, 226)
local LEAF = Color3.fromRGB(70, 130, 60)
local HEDGE = Color3.fromRGB(58, 104, 52)
local TILE = Color3.fromRGB(226, 228, 228)
local POOLT = Color3.fromRGB(70, 150, 176)
RS.C = { STONEW = STONEW, STONE = STONE, PAVE = PAVE, CONC = CONC, DARK = DARK, STEEL = STEEL, CREAM = CREAM, BRONZE = BRONZE, GOLD = GOLD, NAVY = NAVY, EMERALD = EMERALD,
	BLUSH = BLUSH, WALNUT = WALNUT, OAK = OAK, MARBLE = MARBLE, MARBLED = MARBLED, WHITE = WHITE, GLASS = GLASS, LEAF = LEAF, HEDGE = HEDGE, TILE = TILE, POOLT = POOLT }

local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function label(part, face, text, color, font)
	local sg = Instance.new("SurfaceGui"); sg.Face = face; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 20; sg.Parent = part
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1
	t.TextColor3 = color; t.Font = font or Enum.Font.Garamond; t.TextScaled = true; t.Text = text; t.Parent = sg
	return t
end
RS.label = label
-- a plain wall slab between (a..b) along an axis at `line`, thickness 0.8 centred on the line, with rectangular holes
-- holes = { {u0, u1, y0, y1} } (absolute)
local function wallA(f, name, axis, line, a, b, y0, y1, color, mat, holes, th)
	th = th or 0.8
	local segs = { { a, b, y0, y1 } }
	for _, h in ipairs(holes or {}) do
		local nw = {}
		for _, s in ipairs(segs) do
			if h[2] <= s[1] or h[1] >= s[2] or h[4] <= s[3] or h[3] >= s[4] then
				table.insert(nw, s)
			else
				if h[1] > s[1] then table.insert(nw, { s[1], h[1], s[3], s[4] }) end
				if h[2] < s[2] then table.insert(nw, { h[2], s[2], s[3], s[4] }) end
				local u0, u1 = math.max(s[1], h[1]), math.min(s[2], h[2])
				if h[3] > s[3] then table.insert(nw, { u0, u1, s[3], h[3] }) end
				if h[4] < s[4] then table.insert(nw, { u0, u1, h[4], s[4] }) end
			end
		end
		segs = nw
	end
	local out = {}
	for _, s in ipairs(segs) do
		if s[2] - s[1] > 0.05 and s[4] - s[3] > 0.05 then
			if axis == "x" then table.insert(out, box(f, name, s[1], s[3], line - th / 2, s[2], s[4], line + th / 2, color, mat))
			else table.insert(out, box(f, name, line - th / 2, s[3], s[1], line + th / 2, s[4], s[2], color, mat)) end
		end
	end
	return out
end
RS.wallA = wallA
function RS.init(L) HK, HL, PB, VS, KH = L.HK, L.HL, L.PB, L.VS, L.KH; P = HK.P; HS = RS.HS end

------------------------------------------------------------------ the tower shell
function RS.shell(house)
	local f = HK.model(house, "House")
	local fac = HK.model(f, "Facade")
	------------------------------------------------ base plinth and ground floor slab
	box(f, "Plinth", TX0 - 1, G - 1.5, TZ0 - 1, TX1 + 1, F - 0.4, TZ1 + 1, STONE, M.Limestone)
	for _, b in ipairs(PB.rectMinus(IX0, IX1, IZ0, IZ1, { { LX0, LX1, 41, 56 } })) do box(f, "GroundSlab", b[1], F - 0.4, b[3], b[2], F, b[4], CONC, M.Concrete) end
	box(f, "LiftPit", LX0, G - 1.5, 41, LX1, F - 0.7, 56, DARK, M.Concrete)
	------------------------------------------------ floor slabs (floors 3..20 and the roof), with the core holes
	for n = 3, 21 do
		local y = LV[n]
		local holes = { { LX0, LX1, 41, 56 }, { SX0, SX1, 40, 56 } }
		if n == 20 then table.insert(holes, { IX0, -12, IZ0, ZS }) end -- penthouse living room: double height (except the gallery landing x -12..27)
		for _, b in ipairs(PB.rectMinus(IX0, IX1, IZ0, IZ1, holes)) do
			box(f, "Slab", b[1], y - 1, b[3], b[2], y, b[4], CONC, M.Concrete)
			box(f, "Ceiling", b[1], y - 1.06, b[3], b[2], y - 1, b[4], CREAM, M.Plaster, { nc = true })
		end
		-- slab edge: white stone band all round (sticks out past the glass)
		local y0, y1 = y - 1.4, y + 0.5
		if n == 3 then y0 = y - 2.6 end
		box(fac, "Band", TX0 - 0.6, y0, TZ0 - 0.6, TX1 + 0.6, y1, TZ0 + 0.4, STONEW, M.Limestone)
		box(fac, "Band", TX0 - 0.6, y0, TZ1 - 0.4, TX1 + 0.6, y1, TZ1 + 0.6, STONEW, M.Limestone)
		box(fac, "Band", TX0 - 0.6, y0, TZ0 + 0.4, TX0 + 0.4, y1, TZ1 - 0.4, STONEW, M.Limestone)
		box(fac, "Band", TX1 - 0.4, y0, TZ0 + 0.4, TX1 + 0.6, y1, TZ1 - 0.4, STONEW, M.Limestone)
	end
	-- the mezzanine (floor 2) over the north end of the lobby
	box(f, "MezzSlab", IX0, LV[2] - 1, 70, IX1, LV[2], IZ1, CONC, M.Concrete)
	box(f, "MezzCeiling", IX0, LV[2] - 1.06, 70, IX1, LV[2] - 1, IZ1, CREAM, M.Plaster, { nc = true })
	box(f, "MezzFascia", IX0, LV[2] - 1.6, 69.6, -10, LV[2] - 0.6, 70.2, BRONZE, M.Metal)
	box(f, "MezzFascia", -2, LV[2] - 1.6, 69.6, IX1, LV[2] - 0.6, 70.2, BRONZE, M.Metal)
	------------------------------------------------ glass curtain walls (one pane per face per storey) + bronze fins
	local function glassStorey(y0, y1, skip)
		local function pane(name, x0, z0, x1, z1)
			box(fac, name, x0, y0, z0, x1, y1, z1, GLASS, M.Glass, { t = 0.45, refl = 0.15 })
		end
		pane("Glass", IX0 - 0.6, IZ0 - 0.6, IX1 + 0.6, IZ0) -- south
		pane("Glass", IX0 - 0.6, IZ1, IX1 + 0.6, IZ1 + 0.6) -- north
		if not skip then pane("Glass", IX0 - 0.6, IZ0, IX0, IZ1) end -- west
		pane("Glass", IX1, IZ0, IX1 + 0.6, IZ1) -- east
	end
	for n = 3, 20 do glassStorey(LV[n] + 0.5, LV[n + 1] - 1.4) end
	-- floor 11: the door out to the sky bridge (x -19..-13) cuts the south pane, the band and the fin in front of it
	do
		local y11 = LV[11]
		for _, p in ipairs(fac:GetChildren()) do
			if p:IsA("BasePart") and p.Name == "Glass" and math.abs(p.Position.Z - (IZ0 - 0.3)) < 0.01 and math.abs(p.Position.Y - (y11 + 0.5 + LV[12] - 1.4) / 2) < 0.1 then p:Destroy() end
			if p:IsA("BasePart") and p.Name == "Band" and math.abs(p.Position.Z - (TZ0 - 0.1)) < 0.01 and math.abs(p.Position.Y - (y11 - 0.45)) < 0.1 then p:Destroy() end
		end
		wallA(fac, "Glass", "x", IZ0 - 0.3, IX0 - 0.6, IX1 + 0.6, y11 + 0.5, LV[12] - 1.4, GLASS, M.Glass, { { -19.7, -12.3, y11 + 0.5, y11 + 9.9 } }, 0.6)
		for _, p in ipairs(fac:GetChildren()) do if p.Name == "Glass" and math.abs(p.Position.Y - (y11 + 0.5 + LV[12] - 1.4) / 2) < 6 and p.Transparency == 0 then p.Transparency = 0.45; p.Reflectance = 0.15 end end
		local bands = wallA(fac, "Band", "x", TZ0 - 0.1, TX0 - 0.6, TX1 + 0.6, y11 - 1.4, y11 + 0.5, STONEW, M.Limestone, { { -20, -12, y11 - 0.2, y11 + 0.5 } }, 1.0)
		for _, b in ipairs(bands) do b.Material = M.Limestone end
		box(fac, "BridgeSill", -20, y11 - 0.6, TZ0 - 0.6, -12, y11, TZ0 + 0.4, STONEW, M.Limestone)
	end
	-- the double-height lobby (floors 1-2): tall glass between stone piers, the entrance in the west face
	do
		local y0, y1 = F, LV[3] - 2.6
		wallA(fac, "Glass", "z", IX1 + 0.3, IZ0, IZ1, y0, y1, GLASS, M.Glass, { { 79.1, 85, y0, y0 + 9.9 } }, 0.6) -- (door to the pool garden)
		wallA(fac, "Glass", "x", IZ1 + 0.3, IX0 - 0.6, IX1 + 0.6, y0, y1, GLASS, M.Glass, { { -28.7, -21.3, y0, y0 + 9.9 } }, 0.6)
		wallA(fac, "Glass", "z", IX0 - 0.3, IZ0, IZ1, y0, y1, GLASS, M.Glass, { { 38, 54, y0, y0 + 12.4 } }, 0.6)
		wallA(fac, "Glass", "x", IZ0 - 0.3, IX0 - 0.6, IX1 + 0.6, y0, y1, GLASS, M.Glass, { { -20.7, -13.3, y0, y0 + 9.9 } }, 0.6)
		for _, p in ipairs(fac:GetChildren()) do if p.Name == "Glass" and p.Position.Y < 30 then p.Transparency = 0.45; p.Reflectance = 0.15 end end
		-- (piers: 1.1 out past the face, 0.9 in, so their inner face sits just outside the glass's inner face)
		for x = TX0 + 8, TX1 - 8, 8 do
			if not (x > -21 and x < -13) then box(fac, "LobbyPier", x - 1, G, TZ0 - 1.1, x + 1, LV[3] - 2.0, TZ0 + 0.9, STONEW, M.Limestone) end
			if not (x > -29 and x < -21) then box(fac, "LobbyPier", x - 1, G, TZ1 - 0.9, x + 1, LV[3] - 2.0, TZ1 + 1.1, STONEW, M.Limestone) end
		end
		for z = TZ0 + 8, TZ1 - 8, 8 do
			if not (z > 36 and z < 56) then box(fac, "LobbyPier", TX0 - 1.1, G, z - 1, TX0 + 0.9, LV[3] - 2.0, z + 1, STONEW, M.Limestone) end
			box(fac, "LobbyPier", TX1 - 0.9, G, z - 1, TX1 + 1.1, LV[3] - 2.0, z + 1, STONEW, M.Limestone)
		end
	end
	-- bronze fins: every 4 studs on every face, from the top of the lobby band to the crown
	local yF0, yF1 = LV[3] - 2.6, LV[21] + 16
	for x = TX0 + 4, TX1 - 4, 4 do
		if x == -16 then -- (in front of the sky bridge door: gap at floor 11)
			box(fac, "Fin", x - 0.2, yF0, TZ0 - 1.4, x + 0.2, LV[11] - 1.8, TZ0 - 0.6, BRONZE, M.Metal)
			box(fac, "Fin", x - 0.2, LV[11] + 10, TZ0 - 1.4, x + 0.2, yF1, TZ0 - 0.6, BRONZE, M.Metal)
		else
			box(fac, "Fin", x - 0.2, yF0, TZ0 - 1.4, x + 0.2, yF1, TZ0 - 0.6, BRONZE, M.Metal)
		end
		box(fac, "Fin", x - 0.2, yF0, TZ1 + 0.6, x + 0.2, yF1, TZ1 + 1.4, BRONZE, M.Metal)
	end
	for z = TZ0 + 4, TZ1 - 4, 4 do
		box(fac, "Fin", TX0 - 1.4, yF0, z - 0.2, TX0 - 0.6, yF1, z + 0.2, BRONZE, M.Metal)
		box(fac, "Fin", TX1 + 0.6, yF0, z - 0.2, TX1 + 1.4, yF1, z + 0.2, BRONZE, M.Metal)
	end
	for _, c in ipairs({ { TX0, TZ0, 1, 1 }, { TX1, TZ0, -1, 1 }, { TX0, TZ1, 1, -1 }, { TX1, TZ1, -1, -1 } }) do
		-- (outside the glass line only: inward the pier stops at the inner face)
		local xa, xb = c[1] - 1.6 * c[3], c[1] + 1.0 * c[3]
		local za, zb = c[2] - 1.6 * c[4], c[2] + 1.0 * c[4]
		box(fac, "CornerPier", math.min(xa, xb), G, math.min(za, zb), math.max(xa, xb), yF1 + 1.6, math.max(za, zb), STONEW, M.Limestone)
	end
	------------------------------------------------ the crown: glass parapet on the roof, a bronze ring on the fins, the name
	box(fac, "CrownRing", TX0 - 1.5, yF1, TZ0 - 1.5, TX1 + 1.5, yF1 + 1, TZ0 - 0.4, BRONZE, M.Metal)
	box(fac, "CrownRing", TX0 - 1.5, yF1, TZ1 + 0.4, TX1 + 1.5, yF1 + 1, TZ1 + 1.5, BRONZE, M.Metal)
	box(fac, "CrownRing", TX0 - 1.5, yF1, TZ0 - 0.4, TX0 - 0.4, yF1 + 1, TZ1 + 0.4, BRONZE, M.Metal)
	box(fac, "CrownRing", TX1 + 0.4, yF1, TZ0 - 0.4, TX1 + 1.5, yF1 + 1, TZ1 + 0.4, BRONZE, M.Metal)
	box(fac, "RoofRailGlass", IX0 - 0.6, LV[21], IZ0 - 0.45, IX1 + 0.6, LV[21] + 4, IZ0 - 0.15, GLASS, M.Glass, { t = 0.5 })
	box(fac, "RoofRailGlass", IX0 - 0.6, LV[21], IZ1 + 0.15, IX1 + 0.6, LV[21] + 4, IZ1 + 0.45, GLASS, M.Glass, { t = 0.5 })
	box(fac, "RoofRailGlass", IX0 - 0.45, LV[21], IZ0, IX0 - 0.15, LV[21] + 4, IZ1, GLASS, M.Glass, { t = 0.5 })
	box(fac, "RoofRailGlass", IX1 + 0.15, LV[21], IZ0, IX1 + 0.45, LV[21] + 4, IZ1, GLASS, M.Glass, { t = 0.5 })
	for _, side in ipairs({ -1, 1 }) do
		local x = side < 0 and TX0 - 1.5 or TX1 + 1.5
		local nb = box(fac, "NameBand", x - 0.3, LV[21] + 6, 22, x + 0.3, LV[21] + 12, 70, NAVY, M.SmoothPlastic)
		label(nb, side < 0 and Enum.NormalId.Left or Enum.NormalId.Right, "HIGHCREST RESIDENCES", GOLD)
	end
	------------------------------------------------ the core: lift shafts and the fire stair, all floors
	local core = HK.model(f, "Core")
	local LS = { LV[1], LV[2] }
	for n = 3, 21 do table.insert(LS, LV[n]) end
	local yTop = LV[21] + 14
	box(core, "ShaftWall", LX1 - 0.4, F, 40.6, LX1 + 0.4, yTop, 56, CONC, M.Concrete)
	box(core, "ShaftWall", LX0, F, 40.6, LX1 - 0.4, yTop, 41.4, CONC, M.Concrete)
	box(core, "ShaftWall", LX0, F, 48.3, LX1 - 0.4, yTop, 48.7, CONC, M.Concrete)
	box(core, "ShaftWall", LX0, F, 55.6, IX1, yTop, 56.5, CONC, M.Concrete)
	box(core, "ShaftWall", LX0, F, 35.5, IX1, yTop, 36.4, CONC, M.Concrete)
	box(core, "StairDivide", 22.8, F, 41.6, 23.2, yTop, 51.2, CONC, M.Concrete)
	local liftHoles, stairHoles = {}, {}
	for _, n in ipairs(RS.STOPS) do
		local y = LV[n]
		table.insert(liftHoles, { LDOOR.A[1], LDOOR.A[2], y, y + 9 })
		table.insert(liftHoles, { LDOOR.B[1], LDOOR.B[2], y, y + 9 })
	end
	for i = 1, #LS do if LS[i] ~= LV[2] then table.insert(stairHoles, { 36.4, 40.6, LS[i], LS[i] + 9 }) end end
	wallA(core, "LiftFront", "z", LX0 + 0.4, 40.6, 55.6, F, yTop + 0.5, STONEW, M.Limestone, liftHoles)
	wallA(core, "StairDoorWall", "z", LX1, 36.4, 40.6, F, yTop, CONC, M.Concrete, stairHoles)
	for _, n in ipairs(RS.STOPS) do
		local y = LV[n]
		for _, zz in ipairs({ { LDOOR.A[1], LDOOR.A[2], "A" }, { LDOOR.B[1], LDOOR.B[2], "B" } }) do
			box(core, "LiftFrame", LX0 - 0.3, y, zz[1] - 0.6, LX0 - 0.1, y + 9.6, zz[1], BRONZE, M.Metal)
			box(core, "LiftFrame", LX0 - 0.3, y, zz[2], LX0 - 0.1, y + 9.6, zz[2] + 0.6, BRONZE, M.Metal)
			box(core, "LiftFrame", LX0 - 0.3, y + 9, zz[1] - 0.6, LX0 - 0.1, y + 9.6, zz[2] + 0.6, BRONZE, M.Metal)
			local lab = box(core, "FloorLabel", LX0 - 0.15, y + 9.8, zz[1] + 1, LX0 - 0.05, y + 11, zz[2] - 1, NAVY, M.SmoothPlastic, { nc = true })
			label(lab, Enum.NormalId.Left, (n == 21 and "ROOF" or tostring(n)) .. "  " .. zz[3], GOLD, Enum.Font.GothamMedium)
			for k, half in ipairs({ { zz[1], (zz[1] + zz[2]) / 2 }, { (zz[1] + zz[2]) / 2, zz[2] } }) do
				local leaf = box(core, "LandingDoor", LX0 + 0.05, y, half[1], LX0 + 0.25, y + 9, half[2], Color3.fromRGB(180, 170, 150), M.Metal)
				leaf:SetAttribute("Lift", zz[3]); leaf:SetAttribute("Stop", n); leaf:SetAttribute("Side", k == 1 and -1 or 1)
				CS:AddTag(leaf, "HC_LandingDoor")
			end
			local btn = box(core, "CallButton", LX0 - 0.15, y + 4, zz[1] - 1.6, LX0 - 0.05, y + 4.8, zz[1] - 1, GOLD, M.Neon)
			btn:SetAttribute("Lift", zz[3]); btn:SetAttribute("Stop", n)
			CS:AddTag(btn, "HC_LiftCall")
		end
	end
	local stair = HK.model(core, "FireStair")
	local rs = 8 / 7
	for i = 1, #LS - 1 do
		local y0 = LS[i]
		for j = 1, 7 do
			box(stair, "Step", SX0 + 0.4, y0 + (j - 1) * rs, 40 + (j - 1) * 1.6, 22.8, y0 + j * rs, 40 + j * 1.6, CONC, M.Concrete)
			box(stair, "Step", 23.2, y0 + 8 + (j - 1) * rs, 51.2 - j * 1.6, SX1, y0 + 8 + j * rs, 51.2 - (j - 1) * 1.6, CONC, M.Concrete)
		end
		box(stair, "MidLanding", SX0 + 0.4, y0 + 7, 51.2, SX1, y0 + 8, 55.6, CONC, M.Concrete)
		if LS[i + 1] == LV[2] then box(stair, "Landing", SX0 + 0.4, LV[2] - 1, 36.4, SX1, LV[2], 40, CONC, M.Concrete) end
		box(stair, "Handrail", SX0 + 0.45, y0 + 3.4, 40, SX0 + 0.65, y0 + 3.6, 51.2, STEEL, M.Metal, { nc = true })
		HK.ceilingLight(stair, "RS_Stair", 23, LS[i + 1] - 1.06, 38, 14)
	end
	local rh = HK.model(core, "RoofHouse")
	box(rh, "RoofHouseRoof", LX0 - 0.6, yTop, 35.4, IX1 + 0.6, yTop + 1, 56.6, STONEW, M.Limestone)
	wallA(rh, "RoofHouseWall", "x", 36, SX0, SX1, LV[21], yTop + 0.5, STONEW, M.Limestone, { { 20, 26, LV[21], LV[21] + 9.4 } }, 0.8)
	for name, zr in pairs(RS.LIFTS) do RS.liftCar(core, name, zr) end
	return f
end
function RS.liftCar(parent, name, zr)
	local m = HK.model(parent, "LiftCar" .. name)
	local z0, z1 = zr[1] + 0.5, zr[2] - 0.5
	local x0, x1 = LX0 + 0.6, LX1 - 0.6
	local y = LV[1]
	local fl = box(m, "CarFloor", x0, y - 0.6, z0, x1, y, z1, MARBLE, M.Marble)
	box(m, "CarWall", x1 - 0.3, y, z0, x1, y + 9.6, z1, WALNUT, M.Wood)
	box(m, "CarWall", x0, y, z0, x1 - 0.3, y + 9.6, z0 + 0.3, WALNUT, M.Wood)
	box(m, "CarWall", x0, y, z1 - 0.3, x1 - 0.3, y + 9.6, z1, WALNUT, M.Wood)
	box(m, "CarMirror", x1 - 0.35, y + 3, z0 + 1.2, x1 - 0.3, y + 8, z1 - 1.2, Color3.fromRGB(200, 210, 214), M.Glass, { nc = true, refl = 0.4 })
	box(m, "CarRail", x1 - 0.6, y + 3, z0 + 0.5, x1 - 0.3, y + 3.3, z1 - 0.5, GOLD, M.Metal, { nc = true })
	box(m, "CarCeiling", x0, y + 9.6, z0, x1, y + 10.2, z1, CREAM, M.Plaster)
	local lamp = box(m, "CarLight", (x0 + x1) / 2 - 1.5, y + 9.5, (z0 + z1) / 2 - 1.5, (x0 + x1) / 2 + 1.5, y + 9.6, (z0 + z1) / 2 + 1.5, Color3.fromRGB(255, 244, 222), M.Neon, { nc = true })
	local pl = Instance.new("PointLight"); pl.Range = 10; pl.Brightness = 0.5; pl.Shadows = false; pl.Parent = lamp
	local pan = box(m, "CarPanel", x0 + 0.4, y + 3.5, z0 + 0.32, x0 + 2.2, y + 7.5, z0 + 0.4, MARBLED, M.SmoothPlastic, { nc = true })
	label(pan, Enum.NormalId.Back, "CHOOSE A FLOOR", GOLD, Enum.Font.GothamMedium)
	local dz = LDOOR[name]
	for k, half in ipairs({ { dz[1], (dz[1] + dz[2]) / 2 }, { (dz[1] + dz[2]) / 2, dz[2] } }) do
		local leaf = box(m, "CarDoor", x0 + 0.35, y, half[1], x0 + 0.55, y + 9, half[2], Color3.fromRGB(190, 180, 160), M.Metal)
		leaf:SetAttribute("Side", k == 1 and -1 or 1)
	end
	box(m, "CarFront", x0, y, z0, x0 + 0.3, y + 9.6, dz[1], WALNUT, M.Wood)
	box(m, "CarFront", x0, y, dz[2], x0 + 0.3, y + 9.6, z1, WALNUT, M.Wood)
	m.PrimaryPart = fl
	m:SetAttribute("Lift", name)
	m:SetAttribute("Stop", 1)
	local hs = {}
	for _, n in ipairs(RS.STOPS) do table.insert(hs, string.format("%d:%.2f", n, LV[n])) end
	m:SetAttribute("Stops", table.concat(hs, ","))
	CS:AddTag(m, "HC_Elevator")
	return m
end

------------------------------------------------------------------ the Auto Vault
local VAULT_IDS = {}
function RS.vault(house)
	local f = HK.model(house, "AutoVault")
	local yTopBay = BY[15] + 8.8
	local yDeck = LV[11]
	box(f, "VaultPlinth", VX0 - 1, G - 1.5, VZ0 - 1, VX1 + 1, F - 0.4, VZ1 + 1, STONE, M.Limestone)
	for _, b in ipairs(PB.rectMinus(VX0 + 0.6, VX1 - 0.6, VZ0 + 0.6, VZ1 - 0.6, { { VX0 + 0.6, VX1 - 0.6, -37, -25 } })) do
		box(f, "HallFloor", b[1], F - 0.4, b[3], b[2], F, b[4], Color3.fromRGB(60, 60, 64), M.Concrete)
	end
	box(f, "LiftPit", VX0 + 1, F - 1.2, -37, VX1 - 1, F - 0.6, -25, DARK, M.Metal)
	local fr = HK.model(f, "Frame")
	for _, c in ipairs({ { VX0, VZ0 }, { VX1, VZ0 }, { VX0, VZ1 }, { VX1, VZ1 } }) do
		box(fr, "Column", c[1] - 0.7, G, c[2] - 0.7, c[1] + 0.7, yDeck - 4.7, c[2] + 0.7, STEEL, M.Metal)
	end
	for _, x in ipairs({ VX0, VX1 }) do
		for _, z in ipairs({ -37, -25 }) do box(fr, "Mullion", x - 0.5, G, z - 0.5, x + 0.5, yDeck - 4.7, z + 0.5, STEEL, M.Metal) end
	end
	local function glassBox(name, x0, y0, z0, x1, y1, z1) return box(f, name, x0, y0, z0, x1, y1, z1, GLASSV, M.Glass, { t = 0.55, refl = 0.1 }) end
	local yb0 = BY[1] - 0.4
	glassBox("VaultGlass", VX0 - 0.15, yb0, VZ0, VX0 + 0.15, yTopBay, VZ1)
	glassBox("VaultGlass", VX1 - 0.15, yb0, VZ0, VX1 + 0.15, yTopBay, VZ1)
	glassBox("VaultGlass", VX0, yb0, VZ0 - 0.15, VX1, yTopBay, VZ0 + 0.15)
	glassBox("VaultGlass", VX0, yb0, VZ1 - 0.15, VX1, yTopBay, VZ1 + 0.15)
	local hy = yb0
	for _, p in ipairs(wallA(f, "VaultGlass", "z", VX0, VZ0, VZ1, F, hy, GLASSV, M.Glass, { { -36.6, -25.4, F, F + 11 } }, 0.3)) do p.Transparency = 0.55 end
	glassBox("VaultGlass", VX1 - 0.15, F, VZ0, VX1 + 0.15, hy, VZ1)
	glassBox("VaultGlass", VX0, F, VZ0 - 0.15, VX1, hy, VZ0 + 0.15)
	for _, p in ipairs(wallA(f, "VaultGlass", "x", VZ1, VX0, VX1, F, hy, GLASSV, M.Glass, { { -20, -14, F, F + 9.4 } }, 0.3)) do p.Transparency = 0.55 end
	VAULT_IDS = {}
	local cpv = game.ServerStorage:FindFirstChild("CarPreviewModels") -- (25 Nov: moved out of ReplicatedStorage)
	if cpv then for _, c in ipairs(cpv:GetChildren()) do table.insert(VAULT_IDS, c.Name) end; table.sort(VAULT_IDS) end
	local bays = HK.model(f, "Bays")
	for k = 1, 15 do
		local y = BY[k]
		for ci, zr in ipairs({ VC1, VC2 }) do
			local b = HK.model(bays, string.format("Bay_%d_%d", k, ci))
			box(b, "BayFloor", VX0 + 0.6, y - 0.5, zr[1] + 0.2, VX1 - 0.6, y, zr[2] - 0.2, STEEL, M.DiamondPlate)
			box(b, "BayLight", VX0 + 0.7, y, zr[1] + 0.3, VX0 + 1.0, y + 0.12, zr[2] - 0.3, Color3.fromRGB(255, 240, 210), M.Neon, { nc = true })
			box(b, "BayLightBack", VX1 - 1.0, y, zr[1] + 0.3, VX1 - 0.7, y + 0.12, zr[2] - 0.3, Color3.fromRGB(255, 240, 210), M.Neon, { nc = true })
			box(b, "BayCeilingLight", VX0 + 4, y + 8.6, (zr[1] + zr[2]) / 2 - 0.15, VX1 - 4, y + 8.7, (zr[1] + zr[2]) / 2 + 0.15, Color3.fromRGB(255, 248, 236), M.Neon, { nc = true })
			b:SetAttribute("Level", k); b:SetAttribute("Col", ci)
			local slotCF = CFrame.new((VX0 + VX1) / 2, y, (zr[1] + zr[2]) / 2) * CFrame.Angles(0, math.rad(90), 0)
			b:SetAttribute("Slot", slotCF)
			CS:AddTag(b, "HC_VaultBay")
			-- display cars: 26 of the 30 bays are full (a few empty bays look real); cars face the exit door (-x)
			local idx = (k - 1) * 2 + ci
			if idx % 8 ~= 5 and #VAULT_IDS > 0 then HK.displayCar(b, slotCF, VAULT_IDS[((idx - 1) * 5) % #VAULT_IDS + 1]) end
		end
		for _, x in ipairs({ VX0 + 0.9, VX1 - 0.9 }) do box(bays, "RailBracket", x - 0.3, y - 0.55, -37.4, x + 0.3, y - 0.1, -24.6, STEEL, M.Metal) end
	end
	for _, x in ipairs({ VX0 + 0.9, VX1 - 0.9 }) do
		for _, z in ipairs({ -36.6, -25.4 }) do box(f, "GuideRail", x - 0.25, F - 0.6, z - 0.25, x + 0.25, yTopBay, z + 0.25, Color3.fromRGB(150, 150, 156), M.Metal) end
	end
	local lp = HK.model(f, "VaultLift")
	local plat = box(lp, "Platform", VX0 + 1.4, F - 0.6, -36.4, VX1 - 1.4, F, -25.6, Color3.fromRGB(90, 92, 98), M.DiamondPlate)
	for _, z in ipairs({ -36.3, -25.7 }) do box(lp, "PlatformEdge", VX0 + 1.4, F, z - 0.1, VX1 - 1.4, F + 0.1, z + 0.1, Color3.fromRGB(240, 200, 40), M.SmoothPlastic, { nc = true }) end
	for _, x in ipairs({ VX0 + 0.9, VX1 - 0.9 }) do box(lp, "Carriage", x - 0.5, F - 1.2, -37, x + 0.5, F, -25, STEEL, M.Metal) end -- (carriage flush with the platform: cars drive out over it)
	lp.PrimaryPart = plat
	lp:SetAttribute("Home", plat.CFrame)
	CS:AddTag(lp, "HC_VaultLift")
	local cd = HK.model(f, "CarDoor")
	for i = 0, 3 do
		local pn = box(cd, "CarDoorPanel", VX0 - 0.4, F + i * 2.75, -36.6, VX0 - 0.1, F + (i + 1) * 2.75, -25.4, GLASSV, M.Glass, { t = 0.35 })
		pn:SetAttribute("Closed", pn.CFrame)
	end
	box(cd, "CarDoorHead", VX0 - 0.6, F + 11, -37, VX0 + 0.2, F + 12, -25, STEEL, M.Metal)
	CS:AddTag(cd, "HC_VaultDoor")
	local hall = HK.model(f, "Hall")
	local kiosk = HK.model(hall, "Kiosk")
	box(kiosk, "KioskBase", VX1 - 3.6, F, -45.4, VX1 - 1.0, F + 3.2, -40.6, MARBLED, M.Marble)
	local scr = box(kiosk, "KioskScreen", VX1 - 1.0, F + 3.2, -46, VX1 - 0.6, F + 8.2, -40, Color3.fromRGB(20, 22, 28), M.SmoothPlastic)
	label(scr, Enum.NormalId.Left, "THE AUTO VAULT\nChoose a car", Color3.fromRGB(240, 210, 140), Enum.Font.GothamMedium)
	local pp = Instance.new("ProximityPrompt"); pp.ActionText = "Choose a car"; pp.ObjectText = "The Auto Vault"; pp.HoldDuration = 0; pp.MaxActivationDistance = 10; pp.RequiresLineOfSight = false; pp.Parent = scr
	CS:AddTag(kiosk, "HC_VaultKiosk")
	-- where a fetched car appears: on the lift platform (top at the hall floor), facing the glass car door (-x)
	local spot = Instance.new("Part"); spot.Name = "VaultSpot"; spot.Anchored = true; spot.CanCollide = false; spot.CanTouch = false; spot.CanQuery = false
	spot.Transparency = 1; spot.Size = V(9, 0.2, 18)
	local sp = V((VX0 + VX1) / 2, F - 0.1, -31)
	spot.CFrame = CFrame.lookAt(sp, sp + V(-1, 0, 0)); spot.Parent = f
	CS:AddTag(spot, "HC_VaultSpot")
	HL.bench(hall, at(VX1 - 2.2, F, -19, "-x"), 8, WALNUT)
	HL.plant(hall, at(VX0 + 2.2, F, -46.2, "+x"), 6)
	HL.plant(hall, at(VX1 - 2.2, F, -15.8, "-x"), 6)
	local sg = box(hall, "HallSign", VX1 - 0.7, F + 10, -24, VX1 - 0.5, F + 13, -15, NAVY, M.SmoothPlastic, { nc = true })
	label(sg, Enum.NormalId.Left, "THE AUTO VAULT", GOLD)
	for _, z in ipairs({ -43, -19 }) do HK.ceilingLight(hall, "RS_VaultHall", -24, hy - 0.5, z, 16) end
	box(hall, "HallCeiling", VX0 + 0.6, hy - 0.5, VZ0 + 0.6, VX1 - 0.6, hy - 0.4, -37, CREAM, M.Plaster, { nc = true })
	box(hall, "HallCeiling", VX0 + 0.6, hy - 0.5, -25, VX1 - 0.6, hy - 0.4, VZ1 - 0.6, CREAM, M.Plaster, { nc = true })
	local dk = HK.model(f, "PoolDeck")
	local yb = 156.2
	local basin = { POOL[1] - 0.4, POOL[2] + 0.4, POOL[3] - 0.4, POOL[4] + 0.4 }
	for _, b in ipairs(PB.rectMinus(DECK[1], DECK[2], DECK[3], DECK[4], { basin })) do
		box(dk, "DeckSlab", b[1], yb, b[3], b[2], yDeck - 0.3, b[4], CONC, M.Concrete)
		box(dk, "DeckStone", b[1], yDeck - 0.3, b[3], b[2], yDeck, b[4], PAVE, M.Limestone)
	end
	box(dk, "DeckCeiling", DECK[1], yb - 0.06, DECK[3], DECK[2], yb, DECK[4], WHITE, M.SmoothPlastic, { nc = true })
	box(dk, "PoolFloorGlass", POOL[1] - 0.4, yb, POOL[3] - 0.4, POOL[2] + 0.4, yb + 0.6, POOL[4] + 0.4, Color3.fromRGB(150, 210, 226), M.Glass, { t = 0.3 })
	box(dk, "PoolWall", POOL[1] - 0.4, yb + 0.6, POOL[3], POOL[1], yDeck, POOL[4], POOLT, M.Glass)
	box(dk, "PoolWall", POOL[2], yb + 0.6, POOL[3], POOL[2] + 0.4, yDeck, POOL[4], POOLT, M.Glass)
	box(dk, "PoolWall", POOL[1] - 0.4, yb + 0.6, POOL[4], POOL[2] + 0.4, yDeck, POOL[4] + 0.4, POOLT, M.Glass)
	box(dk, "PoolEdge", POOL[1] - 0.4, yb + 0.6, POOL[3] - 0.4, POOL[2] + 0.4, yDeck - 0.5, POOL[3], POOLT, M.Glass)
	for i = 0, 3 do box(dk, "PoolStep", POOL[2] - 6, yb + 0.6, POOL[4] - (i + 1) * 1.6, POOL[2], yDeck - 1 - i * 0.9, POOL[4] - i * 1.6, WHITE, M.Marble) end
	local function rail(x0, z0, x1, z1)
		box(dk, "DeckRailGlass", x0, yDeck, z0, x1, yDeck + 4, z1, GLASS, M.Glass, { t = 0.5 })
		box(dk, "DeckRailTop", x0, yDeck + 4, z0, x1, yDeck + 4.25, z1, BRONZE, M.Metal)
	end
	rail(DECK[1], DECK[3], DECK[1] + 0.3, DECK[4])
	rail(DECK[2] - 0.3, DECK[3], DECK[2], DECK[4])
	rail(DECK[1] + 0.3, DECK[3], DECK[2] - 0.3, DECK[3] + 0.3)
	rail(DECK[1] + 0.3, DECK[4] - 0.3, BRIDGE[1], DECK[4])
	rail(BRIDGE[2], DECK[4] - 0.3, DECK[2] - 0.3, DECK[4])
	local fas = box(dk, "DeckFascia", DECK[1] - 0.3, yb - 0.2, DECK[3] - 0.3, DECK[1], yDeck, DECK[4] + 0.3, BRONZE, M.Metal)
	label(fas, Enum.NormalId.Left, "THE AUTO VAULT", WHITE, Enum.Font.GothamMedium)
	box(dk, "DeckFascia", DECK[2], yb - 0.2, DECK[3] - 0.3, DECK[2] + 0.3, yDeck, DECK[4] + 0.3, BRONZE, M.Metal)
	box(dk, "DeckFascia", DECK[1], yb - 0.2, DECK[3] - 0.3, DECK[2], yDeck, DECK[3], BRONZE, M.Metal)
	box(dk, "DeckFascia", DECK[1], yb - 0.2, DECK[4], DECK[2], yDeck, DECK[4] + 0.3, BRONZE, M.Metal)
	for x = -39, -11, 7 do HL.lounger(dk, at(x, yDeck, -36, "-z"), WHITE) end
	for _, x in ipairs({ -42.5, -21.5, -0.5 }) do HL.parasol(dk, CFrame.new(x, yDeck, -36), NAVY) end
	local bar = HK.model(dk, "PoolBar")
	box(bar, "PoolBarCounter", -2, yDeck, -30, 1.4, yDeck + 3.6, -16, WALNUT, M.Wood)
	box(bar, "PoolBarTop", -2.2, yDeck + 3.6, -30.2, 1.6, yDeck + 3.85, -15.8, MARBLE, M.Marble)
	for _, z in ipairs({ -27, -23, -19 }) do HL.barStool(bar, at(-3.2, yDeck, z, "+x"), NAVY) end
	for _, x in ipairs({ -42, -30 }) do
		local cb = HK.model(dk, "Cabana")
		for _, q in ipairs({ { -3, -26 }, { 3, -26 }, { -3, -17 }, { 3, -17 } }) do HL.vcyl(cb, "CabanaPost", 8, 0.4, CFrame.new(x + q[1], yDeck, q[2]), WHITE, M.Wood) end
		box(cb, "CabanaRoof", x - 3.5, yDeck + 8, -26.5, x + 3.5, yDeck + 8.4, -16.5, WHITE, M.Fabric)
		box(cb, "DaybedBase", x - 2.5, yDeck, -25, x + 2.5, yDeck + 1.3, -19, OAK, M.Wood)
		box(cb, "DaybedCushion", x - 2.3, yDeck + 1.3, -24.8, x + 2.3, yDeck + 1.9, -19.2, WHITE, M.Fabric)
	end
	local br = HK.model(f, "SkyBridge")
	box(br, "BridgeFloor", BRIDGE[1] + 0.2, yDeck - 0.5, DECK[4] + 0.3, BRIDGE[2] - 0.2, yDeck, TZ0 - 0.6, Color3.fromRGB(170, 214, 228), M.Glass, { t = 0.25 })
	for _, x in ipairs({ BRIDGE[1], BRIDGE[2] }) do
		box(br, "BridgeBeam", x - 0.4, yDeck - 1.8, DECK[4] + 0.3, x + 0.4, yDeck - 0.5, TZ0 - 1.4, STEEL, M.Metal)
		box(br, "BridgeRailGlass", x - 0.15, yDeck, DECK[4], x + 0.15, yDeck + 4, TZ0 - 1.4, GLASS, M.Glass, { t = 0.5 })
		box(br, "BridgeRailTop", x - 0.25, yDeck + 4, DECK[4], x + 0.25, yDeck + 4.25, TZ0 - 1.4, BRONZE, M.Metal)
	end
	return f
end

------------------------------------------------------------------ the site (round 46): forecourt loop round a fountain,
-- porte-cochere + porch with a red carpet, vault exit apron, covered walkways to the vault and to the funicular,
-- residents' pool garden on the highway side (the old hotel pool, same terrain water), hedges, palms, flags.
local function wedge(parent, name, x0, x1, z0, z1, yLow, yHigh, dir, color, mat)
	-- a ramp over the rectangle, low at one end, rising towards `dir` ("+x", "-x", "+z", "-z")
	local w = Instance.new("WedgePart")
	w.Name = name; w.Anchored = true; w.Material = mat; w.Color = color
	w.TopSurface = Enum.SurfaceType.Smooth; w.BottomSurface = Enum.SurfaceType.Smooth
	local cx, cz, h = (x0 + x1) / 2, (z0 + z1) / 2, yHigh - yLow
	local ang = ({ ["+z"] = 0, ["+x"] = 90, ["-z"] = 180, ["-x"] = -90 })[dir]
	local along = (dir == "+x" or dir == "-x") and (x1 - x0) or (z1 - z0)
	local across = (dir == "+x" or dir == "-x") and (z1 - z0) or (x1 - x0)
	w.Size = V(across, h, along)
	w.CFrame = CFrame.new(cx, yLow + h / 2, cz) * CFrame.Angles(0, math.rad(ang), 0)
	w.Parent = parent
	return w
end
RS.wedge = wedge
local function reqDev(name)
	local c = game.ServerStorage.DevTools[name]:Clone(); c.Parent = game.ServerStorage
	local ok, m = pcall(require, c); c:Destroy()
	assert(ok, tostring(m))
	return m
end
RS.HOTELPOOL = { 36, 60, -40, 60 } -- the old hotel's terrain pool, kept as the residents' pool
function RS.site(house)
	local f = HK.model(house, "Site")
	local rng = Random.new(4646)
	local HT = reqDev("HighcrestHotel")
	HT.HS = HS; HT.init({ HK = HK, HL = HL, PB = PB, VS = VS, KH = KH })
	local RED = Color3.fromRGB(150, 22, 34)
	------------------------------------------------ forecourt
	local fc = HK.model(f, "Forecourt")
	box(fc, "ForecourtPaving", -75.6, G - 0.3, -56, -37.2, G + 0.04, 104.6, Color3.fromRGB(196, 184, 164), M.Cobblestone) -- (same as the drive)
	for _, r in ipairs({ { -75.6, -37.2, -56, -54.8 }, { -75.6, -41, 103.4, 104.6 }, { -38.4, -37.2, -54.8, -37 }, { -38.4, -37.2, -25, 35.8 }, { -38.4, -37.2, 62.2, 102 } }) do
		box(fc, "ForecourtBand", r[1], G + 0.04, r[3], r[2], G + 0.1, r[4], STONEW, M.Limestone, { nc = true })
	end
	-- the loop island: grass ring, stone kerb, a big two-tier fountain
	local FC = V(-57, G + 0.04, 8)
	HL.vcyl(fc, "IslandRing", 0.06, 21.4, CFrame.new(FC), STONEW, M.Limestone, { nc = true })
	HL.vcyl(fc, "IslandKerb", 0.5, 19, CFrame.new(FC), STONE, M.Limestone)
	HL.vcyl(fc, "IslandGrass", 0.56, 18, CFrame.new(FC), Color3.fromRGB(86, 140, 70), M.Grass)
	HL.fountain(fc, CFrame.new(FC + V(0, 0.56, 0)), 6.6, "RS_Fountain")
	HL.vcyl(fc, "FountainPedestal", 3.2, 1.6, CFrame.new(FC + V(0, 1.56, 0)), STONEW, M.Limestone)
	HL.vcyl(fc, "FountainBowl", 0.7, 6, CFrame.new(FC + V(0, 4.76, 0)), STONEW, M.Limestone)
	HL.vcyl(fc, "FountainBowlWater", 0.1, 5.2, CFrame.new(FC + V(0, 5.42, 0)), Color3.fromRGB(110, 170, 200), M.Glass, { t = 0.3, nc = true })
	HL.vcyl(fc, "FountainFinial", 2.2, 0.7, CFrame.new(FC + V(0, 5.46, 0)), GOLD, M.Metal)
	for i = 1, 8 do
		local a = i * math.pi / 4
		HT.topiary(fc, FC.X + math.cos(a) * 8.1, FC.Z + math.sin(a) * 8.1, rng, G + 0.6)
	end
	-- gate piers, lanterns and the name wall at the drive
	for _, z in ipairs({ 56.4, 73.6 }) do
		box(fc, "GatePier", -77.2, G - 1, z - 1.1, -75, G + 6.5, z + 1.1, STONEW, M.Limestone)
		box(fc, "GatePierCap", -77.5, G + 6.5, z - 1.4, -74.7, G + 7, z + 1.4, STONE, M.Limestone)
		HL.lantern(fc, CFrame.new(-76.1, G + 7, z), 2)
	end
	box(fc, "NameWall", -77.4, G - 0.5, 76, -76.2, G + 3.4, 94, STONEW, M.Limestone)
	box(fc, "NameWallCap", -77.6, G + 3.4, 75.8, -76, G + 3.7, 94.2, STONE, M.Limestone)
	local plate = box(fc, "NamePlate", -77.6, G + 0.6, 77, -77.4, G + 3, 93, NAVY, M.SmoothPlastic)
	label(plate, Enum.NormalId.Left, "HIGHCREST RESIDENCES", GOLD)
	-- flags on the north edge of the forecourt
	for i, x in ipairs({ -70, -62, -54 }) do
		box(fc, "FlagBase", x - 1, G + 0.04, 99.6, x + 1, G + 0.6, 101.6, STONE, M.Limestone)
		HL.vcyl(fc, "FlagPole", 22, 0.35, CFrame.new(x, G + 0.6, 100.6), Color3.fromRGB(220, 220, 224), M.Metal)
		HL.vcyl(fc, "FlagTop", 0.5, 0.7, CFrame.new(x, G + 22.6, 100.6), GOLD, M.Metal)
		local fl = box(fc, "Flag", x + 0.2, G + 16.4, 100.55, x + 6.6, G + 21.6, 100.65, i == 2 and EMERALD or NAVY, M.Fabric, { nc = true })
		label(fl, Enum.NormalId.Front, "H", GOLD); label(fl, Enum.NormalId.Back, "H", GOLD)
	end
	------------------------------------------------ porch, steps, red carpet, porte-cochere
	local pc = HK.model(fc, "PorteCochere")
	box(pc, "Porch", -43.4, G - 0.3, 36, -35.6, F, 56, MARBLE, M.Marble)
	box(pc, "PorchStep", -44.8, G - 0.3, 36, -43.4, G + 0.55, 56, MARBLE, M.Marble)
	box(pc, "PorchStep", -46.2, G - 0.3, 36, -44.8, G + 0.3, 56, MARBLE, M.Marble)
	wedge(pc, "PorchRamp", -43.4, -37.6, 56, 62, G + 0.04, F, "-z", MARBLE, M.Marble)
	box(pc, "RedCarpet", -46.2, G + 0.3, 44, -44.8, G + 0.36, 48, RED, M.Fabric, { nc = true })
	box(pc, "RedCarpet", -44.8, G + 0.55, 44, -43.4, G + 0.61, 48, RED, M.Fabric, { nc = true })
	box(pc, "RedCarpet", -43.4, F, 44, -38.05, F + 0.06, 48, RED, M.Fabric, { nc = true })
	for _, z in ipairs({ 43.6, 48.4 }) do
		for _, x in ipairs({ -42.2, -39.4 }) do
			HL.vcyl(pc, "Stanchion", 3, 0.25, CFrame.new(x, F, z + (z < 46 and -0.6 or 0.6)), GOLD, M.Metal, { nc = true })
		end
		box(pc, "VelvetRope", -42.2, F + 2.5, z + (z < 46 and -0.65 or 0.55), -39.4, F + 2.62, z + (z < 46 and -0.55 or 0.65), RED, M.Fabric, { nc = true })
	end
	HL.urn(pc, at(-42.3, F, 37.4, "-x"))
	HL.urn(pc, at(-42.3, F, 54.6, "-x"))
	for _, z in ipairs({ 35, 57 }) do
		box(pc, "CanopyColumnBase", -58.4, G + 0.04, z - 1.4, -55.6, G + 1, z + 1.4, STONE, M.Limestone)
		HL.vcyl(pc, "CanopyColumn", 12, 2, CFrame.new(-57, G + 1, z), STONEW, M.Limestone)
		box(pc, "CanopyColumnCap", -58.3, G + 13, z - 1.3, -55.7, G + 13.4, z + 1.3, GOLD, M.Metal)
	end
	box(pc, "Canopy", -59, 13.4, 33, -36.2, 14.6, 59, STONEW, M.Limestone)
	box(pc, "CanopyFascia", -59.2, 13.6, 32.8, -36.2, 14.8, 33, BRONZE, M.Metal)
	box(pc, "CanopyFascia", -59.2, 13.6, 59, -36.2, 14.8, 59.2, BRONZE, M.Metal)
	box(pc, "CanopyFascia", -59.4, 13.6, 32.8, -59.2, 14.8, 59.2, BRONZE, M.Metal)
	for x = -54.5, -38, 4.1 do box(pc, "CofferBeam", x - 0.3, 12.9, 33.4, x + 0.3, 13.4, 58.6, CREAM, M.Plaster) end
	for _, z in ipairs({ 40, 46, 52 }) do box(pc, "CofferBeam", -58.6, 12.9, z - 0.3, -36.4, 13.4, z + 0.3, CREAM, M.Plaster) end
	for x = -52.45, -40.1, 4.1 do
		for _, z in ipairs({ 37, 43, 49, 55 }) do
			box(pc, "CanopyLight", x - 0.5, 13.28, z - 0.5, x + 0.5, 13.4, z + 0.5, Color3.fromRGB(255, 230, 190), M.Neon, { nc = true })
		end
	end
	local cs = box(pc, "CanopySign", -59.45, 13.7, 37, -59.4, 14.7, 55, NAVY, M.SmoothPlastic, { nc = true })
	label(cs, Enum.NormalId.Left, "HIGHCREST RESIDENCES", GOLD)
	-- valet stand by the ramp
	local vs = HK.model(pc, "ValetStand")
	box(vs, "ValetPodium", -45.8, G + 0.04, 58.6, -44.4, G + 3.6, 60, WALNUT, M.Wood)
	box(vs, "ValetTop", -46, G + 3.6, 58.4, -44.2, G + 3.8, 60.2, GOLD, M.Metal)
	local vl = box(vs, "ValetSign", -45.82, G + 1.4, 58.8, -45.8, G + 3.2, 59.8, NAVY, M.SmoothPlastic, { nc = true })
	label(vl, Enum.NormalId.Left, "VALET", GOLD, Enum.Font.GothamMedium)
	------------------------------------------------ The Auto Vault: car exit apron + covered walk to the tower
	local va = HK.model(f, "VaultApron")
	box(va, "VaultThreshold", -38, G - 0.3, -36.6, -35.6, F, -25.4, CONC, M.Concrete)
	wedge(va, "VaultRamp", -46, -38, -36.6, -25.4, G + 0.04, F, "+x", CONC, M.Concrete)
	for _, z in ipairs({ -36.8, -25.2 }) do box(va, "ApronLine", -46, G + 0.04, z - 0.2, -38, G + 0.1, z + 0.2, Color3.fromRGB(230, 190, 60), M.SmoothPlastic, { nc = true }) end
	local sg = box(va, "ExitSign", -37.4, F + 11.2, -33, -37.2, F + 12.6, -29, NAVY, M.SmoothPlastic, { nc = true })
	label(sg, Enum.NormalId.Left, "VAULT EXIT", GOLD, Enum.Font.GothamMedium)
	local cw = HK.model(f, "VaultWalk")
	box(cw, "WalkFloor", -20, G - 0.3, -14.6, -14, F, -13.85, PAVE, M.Limestone)
	box(cw, "WalkFloor", -21, G - 0.3, -13.85, -13, F, 6.4, PAVE, M.Limestone)
	box(cw, "WalkInlay", -18.2, F, -13.6, -15.8, F + 0.06, 6.2, MARBLED, M.Marble, { nc = true })
	for _, x in ipairs({ -20.6, -13.4 }) do
		for _, z in ipairs({ -10, -2 }) do HL.vcyl(cw, "WalkPost", 10.2, 0.5, CFrame.new(x, F, z), BRONZE, M.Metal) end
		box(cw, "WalkBeam", x - 0.3, F + 10.2, -13.4, x + 0.3, F + 10.8, 5.6, BRONZE, M.Metal)
	end
	box(cw, "WalkRoof", -21.2, F + 10.8, -13.4, -12.8, F + 11, 5.6, GLASS, M.Glass, { t = 0.5 })
	for _, z in ipairs({ -8, 0 }) do box(cw, "WalkLight", -17.5, F + 10.6, z - 0.4, -16.5, F + 10.8, z + 0.4, Color3.fromRGB(255, 236, 200), M.Neon, { nc = true }) end
	-- garden path from the vault walk round to the pool garden
	box(f, "GardenPath", -9, G - 0.3, -8, 29.2, G + 0.04, -2, PAVE, M.Limestone)
	wedge(f, "GardenPathRamp", -13, -9, -8, -2, G + 0.04, F, "-x", PAVE, M.Limestone)
	for _, x in ipairs({ -4, 6, 16 }) do HT.topiary(f, x, -12, rng) end
	------------------------------------------------ covered walk + platform at the funicular's lower station
	local fw = HK.model(f, "FunicularWalk")
	box(fw, "WalkFloor", -30.5, G - 0.3, 85.6, -21.2, F, 96, PAVE, M.Limestone)
	wedge(fw, "WalkRamp", -30.5, -21.2, 96, 102, 0.46, F, "-z", PAVE, M.Limestone)
	-- the platform at the car's floor height, cut out round the car (round 46b, FunicularStations); the car's rest spot
	-- comes from the funicular's Bottom attribute when it is on the map
	do
		local C, away = V(-24, 0.46, 117), V(0.3007, 0, -0.9537) * -1
		local fun = CS:GetTagged("HC_Funicular")[1]
		if fun and typeof(fun:GetAttribute("Bottom")) == "CFrame" and RS.FRAME then
			local b = RS.FRAME:Inverse() * fun:GetAttribute("Bottom")
			C = b.Position + V(0, 0.2, 0); away = -b.LookVector
		end
		reqDev("FunicularStations").platform({ HK = HK, HL = HL, PB = PB }, fw, C, away, { -40.6, -8, 102, 126.6 }, { name = "StationPlatform" })
	end
	for _, x in ipairs({ -30.2, -21.5 }) do
		for _, z in ipairs({ 90, 100 }) do HL.vcyl(fw, "WalkPost", 10.2, 0.5, CFrame.new(x, z < 96 and F or 0.46 + (F - 0.46) * (102 - z) / 6, z), BRONZE, M.Metal) end
		box(fw, "WalkBeam", x - 0.3, F + 10.2, 86, x + 0.3, F + 10.8, 105, BRONZE, M.Metal)
	end
	box(fw, "WalkRoof", -31, F + 10.8, 85.8, -20.7, F + 11, 105, GLASS, M.Glass, { t = 0.5 })
	for _, z in ipairs({ 91, 99 }) do box(fw, "WalkLight", -26.3, F + 10.6, z - 0.4, -25.3, F + 10.8, z + 0.4, Color3.fromRGB(255, 236, 200), M.Neon, { nc = true }) end
	------------------------------------------------ residents' pool garden (east): the old hotel pool and deck
	local pd = HK.model(f, "PoolGarden")
	local P0 = RS.HOTELPOOL
	for _, r in ipairs({ { 29.2, P0[1] - 1, -100, 112 }, { P0[2] + 1, 69.4, -100, 112 }, { P0[1] - 1, P0[2] + 1, -100, P0[3] - 1 }, { P0[1] - 1, P0[2] + 1, P0[4] + 1, 112 } }) do
		box(pd, "PoolDeckStone", r[1], G - 0.3, r[3], r[2], G + 0.04, r[4], PAVE, M.Limestone)
	end
	for _, r in ipairs({ { P0[1] - 1, P0[1], P0[3] - 1, P0[4] + 1 }, { P0[2], P0[2] + 1, P0[3] - 1, P0[4] + 1 }, { P0[1], P0[2], P0[3] - 1, P0[3] }, { P0[1], P0[2], P0[4], P0[4] + 1 } }) do
		box(pd, "PoolCoping", r[1], G - 0.3, r[3], r[2], G + 0.1, r[4], WHITE, M.Marble)
	end
	box(pd, "PoolTileWall", P0[1], -5.2, P0[3], P0[1] + 0.3, G - 0.3, P0[4], POOLT, M.Glass, { nc = true })
	box(pd, "PoolTileWall", P0[2] - 0.3, -5.2, P0[3], P0[2], G - 0.3, P0[4], POOLT, M.Glass, { nc = true })
	for i = 0, 3 do
		box(pd, "PoolStep", P0[1] + 4, -5.2, P0[3] + i * 2.4, P0[2] - 4, -1.4 - i * 1.2, P0[3] + (i + 1) * 2.4, WHITE, M.Marble)
	end
	for _, x in ipairs({ 46.6, 49.4 }) do box(pd, "LadderRail", x - 0.1, -3, P0[4] - 0.6, x + 0.1, G + 2.6, P0[4] - 0.4, Color3.fromRGB(200, 200, 205), M.Metal, { nc = true }) end
	for y = -2.4, -0.4, 1 do box(pd, "LadderRung", 46.6, y, P0[4] - 0.6, 49.4, y + 0.15, P0[4] - 0.4, Color3.fromRGB(200, 200, 205), M.Metal, { nc = true }) end
	for z = -34, 52, 9 do
		HL.lounger(pd, at(32.4, G + 0.04, z, "+x"), WHITE)
		HL.lounger(pd, at(65.4, G + 0.04, z, "-x"), WHITE)
	end
	for z = -29.5, 48, 18 do HL.parasol(pd, CFrame.new(65.4, G + 0.04, z), NAVY) end
	for i, cx in ipairs({ 34, 48, 62 }) do
		local cb = HK.model(pd, "Cabana")
		for _, q in ipairs({ { -4, -96 }, { 4, -96 }, { -4, -86 }, { 4, -86 } }) do HL.vcyl(cb, "CabanaPost", 9, 0.5, CFrame.new(cx + q[1], G + 0.04, q[2]), WHITE, M.Wood) end
		box(cb, "CabanaRoof", cx - 4.6, G + 9, -96.6, cx + 4.6, G + 9.4, -85.4, WHITE, M.Fabric)
		box(cb, "CabanaValance", cx - 4.7, G + 8.2, -85.6, cx + 4.7, G + 9, -85.4, NAVY, M.Fabric, { nc = true })
		box(cb, "CabanaCurtain", cx - 4.4, G + 1, -96.4, cx + 4.4, G + 8.9, -96.2, WHITE, M.Fabric, { t = 0.15 })
		box(cb, "DaybedBase", cx - 3.4, G + 0.04, -95.6, cx + 3.4, G + 1.4, -89.6, Color3.fromRGB(150, 105, 65), M.Wood)
		box(cb, "DaybedCushion", cx - 3.2, G + 1.4, -95.4, cx + 3.2, G + 2, -89.8, WHITE, M.Fabric)
		for _, x in ipairs({ -2, 0, 2 }) do box(cb, "DaybedPillow", cx + x - 0.8, G + 2, -95.3, cx + x + 0.8, G + 3, -94.7, i == 2 and BLUSH or NAVY, M.Fabric, { nc = true }) end
	end
	local pb = HK.model(pd, "PoolBar")
	local TEAK = Color3.fromRGB(150, 105, 65)
	box(pb, "PoolBarCounter", 40, G + 0.04, 80, 56, G + 3.6, 83, TEAK, M.Wood)
	box(pb, "PoolBarTop", 39.8, G + 3.6, 79.8, 56.2, G + 3.85, 83.2, MARBLE, M.Marble)
	box(pb, "PoolBarBack", 40, G + 0.04, 92, 56, G + 5, 94, TEAK, M.Wood)
	for x = 41, 55, 2 do
		HL.vcyl(pb, "Bottle", 1, 0.35, CFrame.new(x, G + 5, 93), Color3.fromRGB(rng:NextInteger(60, 200), rng:NextInteger(60, 160), rng:NextInteger(40, 120)), M.Glass, { nc = true })
	end
	for _, q in ipairs({ { 39.6, 79.6 }, { 56.4, 79.6 }, { 39.6, 94.4 }, { 56.4, 94.4 } }) do HL.vcyl(pb, "PoolBarPost", 9.5, 0.6, CFrame.new(q[1], G + 0.04, q[2]), TEAK, M.Wood) end
	box(pb, "PoolBarRoof", 38, G + 9.5, 78, 58, G + 10.2, 96, Color3.fromRGB(196, 170, 120), M.Fabric)
	for x = 42, 54, 4 do HL.barStool(pb, at(x, G + 0.04, 77.6, "+z"), NAVY) end
	-- landing + step at the lobby's garden door
	box(pd, "GardenDoorLanding", 27.6, G - 0.3, 79, 32, F, 84.8, MARBLE, M.Marble)
	box(pd, "GardenDoorStep", 32, G - 0.3, 79, 33.4, G + 0.42, 84.8, MARBLE, M.Marble)
	local gs = box(pd, "PoolGardenSign", 29.4, G + 0.04, 88, 29.6, G + 3, 96, NAVY, M.SmoothPlastic)
	label(gs, Enum.NormalId.Right, "RESIDENTS' POOL GARDEN", GOLD)
	------------------------------------------------ hedges round the plot, palms
	local hg = HK.model(f, "Hedges")
	for _, r in ipairs({ { -76.4, -74.8, -128, 55 }, { -76.4, -74.8, 94.6, 128 }, { -76.4, 71, -128.4, -126.8 }, { -4, 71, 126.8, 128.4 }, { 69.4, 71, -126.8, 126.8 } }) do
		box(hg, "Hedge", r[1], G, r[3], r[2], G + 2.6, r[4], HEDGE, M.Grass)
	end
	local tr = HK.model(f, "Palms")
	for _, q in ipairs({ { -68, 116 }, { -52, 118 }, { -66, -72 }, { -50, -96 }, { -66, -112 }, { -24, -72 }, { -4, -100 }, { 14, -64 } }) do
		HT.palm(tr, V(q[1], 0, q[2]), 16 + rng:NextNumber() * 5, rng)
	end
	for _, q in ipairs({ { 30.6, -110 }, { 66, -110 }, { 30.6, 104 }, { 66, 104 }, { 66, 72 }, { 66, -54 } }) do
		HL.vcyl(tr, "PalmPlanter", 1.6, 3.4, CFrame.new(q[1], G + 0.04, q[2]), STONE, M.Limestone)
		HT.palm(tr, V(q[1], 2.04, q[2]), 15 + rng:NextNumber() * 4, rng)
	end
	return f
end

function RS.rooms(house)
	local RR = RS.HS.req("HighcrestResidencesRooms")
	RR.init(RS, RS.HS.L)
	return RR.rooms(house)
end

------------------------------------------------------------------ staging (checks away from the live map)
RS.STAGE = CFrame.new(5200, 900, -5200)
-- the real build on the map (round 46, creator 23:11 "go"): on the old hotel's plot (same pad, same drive line off the
-- golf road, the hotel's terrain pool kept as the residents' pool). No terrain rewrite: the plot is already flat from the
-- hotel; only the vault's roof pool water is written. Remove the old HighcrestHotel model first.
RS.DRIVE = { road = "Rich_GolfRoad", pts = { V(1668, 0, -10), V(1700, 0, -10), V(1730, 0, -10), V(1744.4, 0, -10) }, w = 12, depth = 2.3 }
RS.PAD = { -76.4, 71.4, -128.4, 128.4 }
function RS.place()
	HS = RS.HS
	local L = HS.L or HS.libs()
	RS.init(L)
	local S = RS.SPOT
	local T = HS.frame(V(0, 0, 0), V(S.x, S.y, S.z), S.rot)
	RS.FRAME = T
	local x0, x1, z0, z1 = HS.rect(T, RS.PAD[1], RS.PAD[2], RS.PAD[3], RS.PAD[4])
	HS.addShape({ kind = "pad", name = RS.NAME .. "Pad1", x0 = x0, x1 = x1, z0 = z0, z1 = z1, y = S.y })
	local d = HS.prepDrive({ name = RS.NAME, road = RS.DRIVE.road, pts = RS.DRIVE.pts, yEnd = S.y, w = RS.DRIVE.w, depth = RS.DRIVE.depth,
		endAxes = { T.LookVector, -T.LookVector, T.RightVector, -T.RightVector } })
	HS.driveShape(d)
	local px0, px1, pz0, pz1 = HS.rect(T, POOL[1], POOL[2], POOL[3], POOL[4])
	HS.pool(px0, px1, pz0, pz1, S.y + 156.8, S.y + 160.4)
	local house = L.HH.root(RS.NAME)
	for _, step in ipairs({ "site", "shell", "vault", "rooms" }) do RS[step](house); task.wait() end
	HS.flatDecor(house)
	HS.place(house, T)
	HS.clearMouth(d)
	HS.buildDrive(house:FindFirstChild("Site") or house, d, { color = Color3.fromRGB(196, 184, 164), mat = M.Cobblestone, kerb = STONE, kerbMat = M.Limestone, noKerbEnd = 0 })
	HS.dropLooseHandles(house)
	HS.autoNoGrass(house, S.y)
	RS.drive = d
	return house
end
function RS.stage()
	HS = RS.HS
	local L = HS.L
	RS.init(L)
	local house = L.HH.root(RS.NAME)
	for _, step in ipairs({ "site", "shell", "vault", "rooms" }) do if RS[step] then RS[step](house); task.wait() end end
	HS.flatDecor(house)
	house:PivotTo(RS.STAGE * house:GetPivot())
	for _, d in ipairs(house:GetDescendants()) do
		for k, v in pairs(d:GetAttributes()) do if typeof(v) == "CFrame" then d:SetAttribute(k, RS.STAGE * v) end end
	end
	house:SetAttribute("PadY", RS.STAGE.Position.Y)
	local g = box(house, "StageGround", -150, -2, -150, 150, 0, 150, Color3.fromRGB(90, 140, 70), M.Grass)
	g.CFrame = RS.STAGE * g.CFrame
	return house
end
return RS
