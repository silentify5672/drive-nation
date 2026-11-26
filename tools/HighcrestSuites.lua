-- The Highcrest suites (round 45, stage 5): a suites pavilion on the high hill's north-east slope above the hotel, reached
-- by a funicular from the hotel garden (no road: guests park at the hotel). Lounge with reception, a corridor and two
-- suites (bedroom, sitting area, marble bathroom, terrace with a hot tub). The funicular (track on piers, two stations,
-- one car) runs from the hotel's south-west corner up to the top station beside the lounge. LOCAL coordinates (plot
-- centre = origin, pad level 0, rot 0).
local SU = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, KH, HS, P
SU.NAME = "HighcrestSuites"
SU.SPOT = { x = 1746, y = 18, z = 190, rot = 0 } -- (6 east of first try: the suites road's bank reached the west wall)
local G, F = 0, 0.8
local WT = 12

local STONEW = Color3.fromRGB(236, 229, 214)
local STONE = Color3.fromRGB(206, 196, 178)
local PAVE = Color3.fromRGB(222, 214, 198)
local CREAM = Color3.fromRGB(246, 240, 228)
local BRONZE = Color3.fromRGB(120, 92, 58)
local GOLD = Color3.fromRGB(200, 164, 90)
local NAVY = Color3.fromRGB(28, 40, 66)
local EMERALD = Color3.fromRGB(26, 88, 66)
local BLUSH = Color3.fromRGB(214, 176, 164)
local WALNUT = Color3.fromRGB(96, 64, 42)
local OAK = Color3.fromRGB(176, 136, 92)
local MARBLE = Color3.fromRGB(240, 238, 234)
local TEAK = Color3.fromRGB(150, 105, 65)
local WHITE = Color3.fromRGB(248, 248, 244)
local HEDGE = Color3.fromRGB(58, 104, 52)
local CONC = Color3.fromRGB(196, 192, 184)
local STEEL = Color3.fromRGB(150, 154, 160)
local CARRED = Color3.fromRGB(150, 30, 40)

local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function W(f, sp, color, mat) sp.color = color or STONEW; sp.mat = mat or M.Limestone; return VS.wall(f, sp) end
local function label(part, face, text, color)
	local sg = Instance.new("SurfaceGui"); sg.Face = face; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 40; sg.Parent = part
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1
	t.TextColor3 = color; t.Font = Enum.Font.Garamond; t.TextScaled = true; t.Text = text; t.Parent = sg
end

local function FSmod() local c = game.ServerStorage.DevTools.FunicularStations:Clone(); c.Parent = game.ServerStorage; local m = require(c); c:Destroy(); return m end
function SU.init(L) HK, HL, PB, VS, KH = L.HK, L.HL, L.PB, L.VS, L.KH; P = HK.P; HS = SU.HS end

-- funicular ends (car floor centres, local): A at the hotel (world 1796, 3.55, 42), B at the top station
SU.A = V(1796 - 1746, 3.66 - 18, 42 - 190) -- (car floor 0.42 over the hotel's path paving)
SU.B = V(1761 - 1746, 0.35, 153 - 190)
local function downDir() local d = SU.A - SU.B; return V(d.X, 0, d.Z).Unit end
-- ground height (local) under a local point, from the terrain
local function groundAt(x, z)
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { workspace.Terrain }
	local S = SU.SPOT
	local h = workspace:Raycast(V(S.x + x, 300, S.z + z), V(0, -400, 0), rp)
	return h and (h.Position.Y - S.y) or -15
end

---------------------------------------------------------------------------------------------- funicular
-- the car: level floor 8 x 12 (pivot = floor part, 0.2 under the floor top), glass sides, open ends, roof
function SU.car(parent, cf)
	local m = HK.model(parent, "FunicularCar")
	local floor = P(m, "CarFloor", V(8, 0.4, 12), cf * CFrame.new(0, -0.2, 0), Color3.fromRGB(120, 96, 70), M.WoodPlanks)
	m.PrimaryPart = floor
	local function bx(name, size, off, color, mat, o) return P(m, name, size, cf * CFrame.new(off), color, mat, o) end
	bx("CarChassis", V(7, 1.4, 11), V(0, -1.1, 0), Color3.fromRGB(40, 40, 44), M.Metal)
	for _, s in ipairs({ -1, 1 }) do
		bx("CarSide", V(0.3, 2.6, 12), V(s * 3.85, 1.3, 0), CARRED, M.SmoothPlastic)
		bx("CarGlass", V(0.15, 3.4, 11.6), V(s * 3.85, 4.3, 0), Color3.fromRGB(170, 205, 220), M.Glass, { t = 0.5 })
		for _, z in ipairs({ -5.85, 5.85 }) do bx("CarPost", V(0.4, 7.2, 0.3), V(s * 3.85, 3.6, z), CARRED, M.SmoothPlastic) end
		bx("CarRail", V(0.15, 0.15, 11), V(s * 3.7, 3.4, 0), GOLD, M.Metal, { nc = true })
		local lw = bx("CarLabel", V(0.05, 0.8, 6), V(s * 4.03, 1.6, 0), CARRED, M.SmoothPlastic, { nc = true })
		label(lw, s > 0 and Enum.NormalId.Right or Enum.NormalId.Left, "HIGHCREST FUNICULAR", GOLD)
	end
	bx("CarRoof", V(8.6, 0.5, 12.6), V(0, 7.6, 0), CARRED, M.SmoothPlastic)
	bx("CarRoofTrim", V(8.8, 0.2, 12.8), V(0, 7.3, 0), GOLD, M.Metal)
	bx("CarLamp", V(1.2, 0.2, 1.2), V(0, 7.25, 0), Color3.fromRGB(255, 236, 200), M.Neon, { nc = true })
	return m
end
function SU.funicular(f)
	local m = HK.model(f, "Funicular")
	local dd = downDir()
	local A, B = SU.A, SU.B
	local cfA = CFrame.lookAt(A, A + dd)
	local cfB = CFrame.lookAt(B, B + dd)
	SU.car(m, cfA)
	m:SetAttribute("Bottom", cfA * CFrame.new(0, -0.2, 0))
	m:SetAttribute("Top", cfB * CFrame.new(0, -0.2, 0))
	game:GetService("CollectionService"):AddTag(m, "HC_Funicular")
	-- track: a concrete beam 1.6 under the car floor line, two steel rails, sleepers; piers down to the ground
	local tr = HK.model(m, "Track")
	local a0 = A - V(0, 1.8, 0) + dd * 6.5 -- (downhill end, under the car at the hotel)
	local b0 = B - V(0, 1.8, 0) - dd * 7 -- (uphill end, under the top platform)
	local L = (b0 - a0).Magnitude
	local n = math.ceil(L / 12)
	for i = 0, n - 1 do
		local p, q = a0:Lerp(b0, i / n), a0:Lerp(b0, (i + 1) / n)
		local c = (p + q) / 2
		local cf = CFrame.lookAt(c, q)
		P(tr, "TrackBeam", V(6, 1.6, (q - p).Magnitude + 0.05), cf * CFrame.new(0, -0.8, 0), CONC, M.Concrete)
		for _, x in ipairs({ -2.2, 2.2 }) do P(tr, "TrackRail", V(0.4, 0.4, (q - p).Magnitude + 0.05), cf * CFrame.new(x, 0.2, 0), STEEL, M.Metal) end
		for k = 0, 3 do
			local s = p:Lerp(q, (k + 0.5) / 4)
			P(tr, "Sleeper", V(5.6, 0.2, 0.8), CFrame.lookAt(s, s + (q - p)) * CFrame.new(0, -0.05, 0), Color3.fromRGB(90, 70, 50), M.Wood, { nc = true })
		end
	end
	-- piers every 12 studs where the beam is above the ground
	for i = 1, n - 1 do
		local p = a0:Lerp(b0, i / n)
		local gy = groundAt(p.X, p.Z)
		local top = p.Y - 1.6
		if top - gy > 0.6 then
			box(tr, "TrackPier", p.X - 0.9, gy - 1.5, p.Z - 0.9, p.X + 0.9, top, p.Z + 0.9, CONC, M.Concrete)
		end
	end
	-- stations (round 46b): canopies squared to the buildings, posts clear of the car's path
	local FS = FSmod()
	local L = { HK = HK, HL = HL, PB = PB }
	FS.canopy(L, m, A, { name = "LowerStation", sign = "FUNICULAR TO THE HILLSIDE VILLAS", signSide = -1 })
	FS.canopy(L, m, B, { name = "UpperStation", sign = "FUNICULAR TO THE RESIDENCES", signSide = 1 })
	return m
end

---------------------------------------------------------------------------------------------- site
-- plot x -26..40, z -46..30; building x -24..30, z -24..26; top station platform north of it; terraces east
function SU.site(house)
	local f = HK.model(house, "Site")
	local rng = Random.new(4646)
	-- top platform at the car's floor height, squared to the building, cut out round the car (round 46b)
	FSmod().platform({ HK = HK, HL = HL, PB = PB }, f, SU.B, downDir(), { 4, 36, -46, -26.6 }, { name = "StationPlatform", extra = { { 4, 15, -26.6, -24.6 }, { 25, 36, -26.6, -24.6 } } })
	box(f, "GardenWalk", -26, G - 0.3, -30, 6, G + 0.04, -24.6, PAVE, M.Limestone)
	-- terraces with hot tubs
	for i, zr in ipairs({ { -5.4, 9.6 }, { 10.4, 25.4 } }) do
		local t = HK.model(f, "Terrace")
		box(t, "TerraceDeck", 30.6, G - 0.3, zr[1], 39.6, F - 0.4, zr[2], TEAK, M.WoodPlanks)
		local cz = zr[1] + 4
		box(t, "HotTubShell", 33, F - 0.4, cz - 2.6, 38.6, F + 1.6, cz + 2.6, WHITE, M.Marble)
		box(t, "HotTubWater", 33.4, F + 1.2, cz - 2.2, 38.2, F + 1.45, cz + 2.2, Color3.fromRGB(90, 180, 200), M.Glass, { t = 0.3, nc = true })
		HL.lounger(t, at(35.6, F - 0.4, zr[2] - 4.2, "-x"), WHITE)
	end
	PB.balustrade(f, V(39.6, F - 0.4, -5.4), V(39.6, F - 0.4, 25.4))
	-- box hedge between the two terraces
	box(f, "TerraceHedge", 30.6, F - 0.4, 9.4, 38.4, F + 2.6, 10.6, HEDGE, M.Grass)
	-- hedges and topiary, palms
	local hg = HK.model(f, "Hedges")
	for _, r in ipairs({ { -31.6, -30, -24, 30 }, { -30, 30, 28.4, 30 } }) do box(hg, "Hedge", r[1], G, r[3], r[2], G + 2.6, r[4], HEDGE, M.Grass) end
	for _, q in ipairs({ { -22, -37 }, { 0, -37 } }) do PB.cypress(f, V(q[1], G, q[2]), 12) end
	SU.funicular(f)
	return f
end

---------------------------------------------------------------------------------------------- pavilion
function SU.shell(house)
	local f = HK.model(house, "House")
	local y0 = F - 0.4
	local H1 = WT - y0
	box(f, "Plinth", -24.6, G - 2, -24.6, 30.6, F - 0.4, 26.6, STONE, M.Limestone)
	box(f, "Floor", -24, F - 0.4, -24, 30, F, 26, Color3.fromRGB(200, 170, 130), M.WoodPlanks)
	-- outer walls
	W(f, { name = "OuterWall", axis = "x", line = -24, a = -24.5, b = 30.5, y0 = y0, h = H1, floor = F, out = -1,
		wins = { { -14, 6, 2, 7 }, { 4, 6, 2, 7 } },
		doors = { { 17, 23, 8.6, 1, { double = true, glass = true, mode = "Auto", color = BRONZE } } }, doorName = "LoungeDoor" })
	W(f, { name = "OuterWall", axis = "x", line = 26, a = -24.5, b = 30.5, y0 = y0, h = H1, floor = F, out = 1,
		wins = { { -20, 3, 4, 5 }, { 4, 6, 2, 7 }, { 20, 6, 2, 7 } } })
	W(f, { name = "OuterWall", axis = "z", line = -24, a = -23.5, b = 25.5, y0 = y0, h = H1, floor = F, out = -1,
		wins = { { -15, 6, 2, 7 } } })
	W(f, { name = "OuterWall", axis = "z", line = 30, a = -23.5, b = 25.5, y0 = y0, h = H1, floor = F, out = 1,
		wins = { { -15, 8, 1.5, 8 }, { 7, 4, 1.5, 8 }, { 23, 4, 1.5, 8 } },
		doors = { { 0, 4, 8.6, -1, { glass = true, mode = "Auto", color = BRONZE } }, { 16, 20, 8.6, -1, { glass = true, mode = "Auto", color = BRONZE } } }, doorName = "TerraceDoor" })
	-- inner walls: lounge / suites (z -6), corridor (x -16), suite 1 / suite 2 (z 10), bathrooms
	local hI = WT - 0.4 - y0
	W(f, { name = "Partition", axis = "x", line = -6, a = -15.5, b = 29.5, y0 = y0, h = hI, floor = F }, CREAM, M.Plaster)
	box(f, "CorridorHeader", -23.5, F + 9, -6.5, -16.5, WT - 0.4, -5.5, CREAM, M.Plaster)
	W(f, { name = "Partition", axis = "z", line = -16, a = -6.5, b = 25.5, y0 = y0, h = hI, floor = F,
		doors = { { 4, 8.5, 8.2, 1, { color = WALNUT } }, { 20, 24.5, 8.2, 1, { color = WALNUT } } }, doorName = "SuiteDoor" }, CREAM, M.Plaster)
	W(f, { name = "Partition", axis = "x", line = 10, a = -15.5, b = 29.5, y0 = y0, h = hI, floor = F }, CREAM, M.Plaster)
	for i, z0 in ipairs({ -6, 10 }) do
		-- bathroom x -16..-2, z z0..z0+8.4, door on its z wall
		W(f, { name = "BathWall", axis = "z", line = -2, a = z0 + 0.5, b = z0 + 8.9, y0 = y0, h = hI, floor = F }, CREAM, M.Plaster)
		W(f, { name = "BathWall", axis = "x", line = z0 + 8.4, a = -15.5, b = -2.5, y0 = y0, h = hI, floor = F,
			doors = { { -11, -7, 8.2, -1, { color = WALNUT } } }, doorName = "BathDoor" .. i }, CREAM, M.Plaster)
	end
	box(f, "Ceiling", -23.5, WT - 0.4, -23.5, 29.5, WT, 25.5, CREAM, M.Plaster)
	-- flat roof with a deep overhang to the east (shade over the terraces)
	box(f, "Roof", -26, WT, -26, 40, WT + 0.8, 28, WHITE, M.SmoothPlastic)
	for _, r in ipairs({ { -26.2, 40.2, -26.2, -26 }, { -26.2, 40.2, 28, 28.2 }, { -26.2, -26, -26, 28 }, { 40, 40.2, -26, 28 } }) do
		box(f, "RoofFascia", r[1], WT - 0.2, r[3], r[2], WT + 1.4, r[4], BRONZE, M.Metal)
	end
	for _, r in ipairs({ { -26, 40, -26, -25.4 }, { -26, 40, 27.4, 28 }, { -26, -25.4, -25.4, 27.4 }, { 39.4, 40, -25.4, 27.4 } }) do
		box(f, "RoofUpstand", r[1], WT + 0.8, r[3], r[2], WT + 1.3, r[4], BRONZE, M.Metal)
	end
	local sg = box(f, "SuitesSign", 8, WT - 2.6, -24.7, 26, WT - 0.8, -24.5, NAVY, M.SmoothPlastic, { nc = true })
	label(sg, Enum.NormalId.Front, "HIGHCREST HILLSIDE VILLAS", GOLD)
	box(f, "DoorStep", 15, G + 0.04, -26.6, 25, F - 0.44, -24.6, STONE, M.Limestone)
	return f
end

function SU.rooms(house)
	local R = HK.model(house, "Rooms")
	local CU = WT - 0.4
	------------------------------------------------ lounge x -23.5..29.5, z -23.5..-6.5
	do
		local m, g = HK.model(R, "Lounge"), "SU_Lounge"
		box(m, "ReceptionDesk", -23.5, F, -23.5, -20, F + 3.6, -12, WALNUT, M.Wood)
		box(m, "ReceptionTop", -23.5, F + 3.6, -23.5, -19.8, F + 3.85, -11.8, MARBLE, M.Marble)
		HL.sofa(m, at(4, F, -8.4, "-z"), 9, EMERALD, GOLD)
		HL.rug(m, at(4, F, -14, "-z"), 12, 7, Color3.fromRGB(196, 184, 160), NAVY)
		HL.coffeeTable(m, at(4, F, -15.5, "-z"), 5, 2.6)
		HL.armchair(m, at(27.6, F, -15, "-x"), BLUSH, GOLD)
		HL.plant(m, at(28.3, F, -22.3, "-x"), 5)
		HL.chandelier(m, g, 4, CU, -15, 2.6, 2)
		HL.art(m, at(-8, F + 6, -23.38, "+z"), 4, 3, 4601)
		sw(m, g, 14, F + 4.5, -23.44, "+z", "Lights")
	end
	------------------------------------------------ corridor x -23.5..-16.5, z -5.5..25.5
	do
		local m, g = HK.model(R, "Corridor"), "SU_Corridor"
		HL.rug(m, at(-20, F, 10, "+z"), 3.6, 26, Color3.fromRGB(150, 40, 50), GOLD)
		HL.art(m, at(-23.38, F + 6, 10, "+x"), 3, 4, 4602)
		HK.ceilingLight(m, g, -20, CU, 4, 10)
		HK.ceilingLight(m, g, -20, CU, 18, 10)
		sw(m, g, -23.44, F + 4.5, -3.5, "+x", "Lights")
	end
	------------------------------------------------ the two suites
	for i, z0 in ipairs({ -6, 10 }) do
		local m, g = HK.model(R, "Suite" .. i), "SU_Suite" .. i
		local z1 = z0 + 16
		-- bedroom: king bed against the east end of the bathroom wall line, facing the view
		HL.bed(m, at(11, F, z0 + 5.2, "+z"), 7, 8, WALNUT, WHITE, i == 1 and NAVY or EMERALD, false)
		HL.nightstand(m, at(6.4, F, z0 + 1.4, "+z"), WALNUT, g, 2)
		HL.nightstand(m, at(15.6, F, z0 + 1.4, "+z"), WALNUT, g, 2)
		-- sitting area by the terrace door
		HL.armchair(m, at(27.4, F, z0 + 13.8, "-x"), BLUSH, GOLD)
		HL.plant(m, at(28.3, F, z0 + 1.7, "-x"), 4)
		HL.art(m, at(11, F + 7.6, z0 + 0.62, "+z"), 5, 2.6, 4610 + i)
		HL.chandelier(m, g, 14, CU, z0 + 9, 2.2, 1.8)
		sw(m, g, -15.44, F + 4.5, z0 + 14.6, "+x", "Lights")
		-- bathroom x -15.5..-2.5, z z0+0.5..z0+7.9
		local b, gb = HK.model(R, "Bath" .. i), "SU_Bath" .. i
		HL.bathtub(b, at(-13.9, F, z0 + 4.2, "+z"), 7.4, 3.2, gb)
		-- (the tub's own tap is taken off in fix(): it would stand in the wall; a wall tap instead)
		box(b, "WallTap", -14.3, F + 3.2, z0 + 7.6, -13.5, F + 3.5, z0 + 7.9, GOLD, M.Metal, { nc = true })
		HL.vanity(b, at(-3.6, F, z0 + 4.2, "-x"), 7.4, gb, false, WALNUT)
		PB.wallToilet(b, at(-11.4, F, z0 + 0.9, "+z"))
		HK.ceilingLight(b, gb, -9, CU, z0 + 4.2, 10)
		sw(b, gb, -6, F + 4.5, z0 + 7.84, "-z", "Lights")
	end
	return R
end

---------------------------------------------------------------------------------------------- build
function SU.buildV2(hs)
	SU.HS = hs
	return hs.moveOld(SU, {
		name = "HighcrestSuites", oldC = V(0, 0, 0), spot = SU.SPOT,
		pads = { { -31.4, 40.4, -46.4, 30.4 } },
		fix = function(house)
			for _, p in ipairs(house:GetDescendants()) do if p:IsA("BasePart") and p.Name == "WinSill" then p.CFrame = p.CFrame + V(0, 0.03, 0) end end
			for _, t in ipairs(house:GetDescendants()) do
				if t:IsA("Model") and t.Name == "Bathtub" then for _, c in ipairs(t:GetDescendants()) do if c:IsA("BasePart") and c.Name == "Tap" then c:Destroy() end end end
			end
		end,
		init = function(L) SU.init(L) end,
	})
end

-- run after a rebuild on the map (terrain cut + concrete bed under the beam)
function SU.afterPlace(house)
	local FS = FSmod()
	local S = SU.SPOT
	local A, B = V(S.x, S.y, S.z) + SU.A, V(S.x, S.y, S.z) + SU.B
	FS.trench(A, B, 10, 5.6)
	local tr = house.Site.Funicular.Track
	for _, x in ipairs(tr:GetChildren()) do if x.Name == "TrackBed" then x:Destroy() end end
	return FS.bed(tr, A, B, 2)
end

return SU
