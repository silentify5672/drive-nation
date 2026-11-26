-- Casa del Sol v2 (round 43): a Spanish hacienda round a patio, built in LOCAL coordinates (plot centre = origin,
-- pad level = 0, local +x = the gate side) and moved into place by HouseSites (HS.place). Every room is laid out so a
-- 3.5-stud walker reaches every bit of floor: furniture stands flush against walls (or touches the next piece), and
-- every gap left is 4.6+ studs wide.
local CD = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, HS, P, KH
CD.NAME = "CasaDelSol"
CD.SPOT = { x = 1220, y = 7.4, z = -618, rot = -90 } -- world centre of the plot, pad level, turn (local +x -> world +z)
CD.DRIVE = { road = "Rich_MainRoad", pts = { V(1220, 0, -521), V(1220, 0, -573.4) }, w = 8 }
local G, F = 0, 0.8
local CE = F + 10 -- ceiling
local RT = CE + 0.9 -- roof slab top
local PT = RT + 1.3 -- parapet top

local STUCCO = Color3.fromRGB(240, 228, 206)
local ADOBE = Color3.fromRGB(222, 196, 158)
local COTTO = Color3.fromRGB(184, 104, 66)
local TILE = Color3.fromRGB(176, 88, 52)
local BEAM = Color3.fromRGB(102, 70, 44)
local DOOR = Color3.fromRGB(110, 70, 40)
local IRON = Color3.fromRGB(30, 30, 32)
local GRAVEL = Color3.fromRGB(214, 192, 158)
local CACTUS = Color3.fromRGB(86, 122, 70)
local LINEN = Color3.fromRGB(238, 228, 208)
local RUST = Color3.fromRGB(176, 80, 46)
local TEAL = Color3.fromRGB(46, 112, 118)
local MUSTARD = Color3.fromRGB(214, 160, 56)
local WAL = Color3.fromRGB(104, 70, 44)
local GOLD = Color3.fromRGB(201, 164, 92)
local SAGE = Color3.fromRGB(122, 140, 104)

local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function rod(parent, name, a, b, d, color, mat, o)
	local oo = { shape = Enum.PartType.Cylinder }
	for k, v in pairs(o or {}) do if k ~= "shape" then oo[k] = v end end
	return P(parent, name, V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), color, mat, oo)
end
-- a part from a to b (its long axis), w wide (horizontal, across), th thick
local function plank(parent, name, a, b, w, th, color, mat, o)
	local len = (b - a).Magnitude
	return P(parent, name, V(w, th, len), CFrame.lookAt((a + b) / 2, b), color, mat, o)
end

---------------------------------------------------------------------------------------------- garden pieces
function CD.saguaro(parent, p, h, rng)
	local m = HK.model(parent, "Saguaro")
	HL.vcyl(m, "CactusTrunk", h, 1.1, CFrame.new(p), CACTUS, M.Grass)
	HL.ball(m, "CactusTop", 1.1, CFrame.new(p + V(0, h, 0)), CACTUS, M.Grass, { nc = true })
	for k = 1, rng:NextInteger(1, 3) do
		local a = rng:NextNumber(0, 6.28)
		local y = p.Y + h * rng:NextNumber(0.35, 0.6)
		local d = V(math.cos(a), 0, math.sin(a))
		local elbow = V(p.X, y, p.Z) + d * 1.6
		rod(m, "CactusArm", V(p.X, y, p.Z) + d * 0.4, elbow, 0.7, CACTUS, M.Grass, { nc = true })
		local up = rng:NextNumber(1.6, 2.8)
		HL.vcyl(m, "CactusArm", up, 0.7, CFrame.new(elbow - V(0, 0.35, 0)), CACTUS, M.Grass, { nc = true })
		HL.ball(m, "CactusTop", 0.7, CFrame.new(elbow + V(0, up - 0.35, 0)), CACTUS, M.Grass, { nc = true })
	end
	return m
end
function CD.barrel(parent, p, d)
	local m = HK.model(parent, "BarrelCactus")
	HL.ball(m, "Barrel", d, CFrame.new(p + V(0, d * 0.42, 0)), Color3.fromRGB(96, 132, 72), M.Grass)
	HL.ball(m, "BarrelFlower", d * 0.3, CFrame.new(p + V(0, d * 0.88, 0)), Color3.fromRGB(240, 180, 60), M.SmoothPlastic, { nc = true })
	return m
end
function CD.agave(parent, p, s, rng)
	local m = HK.model(parent, "Agave")
	for k = 0, 9 do
		local a = k * 2 * math.pi / 10 + rng:NextNumber(-0.2, 0.2)
		local tilt = math.rad(k % 2 == 0 and 35 or 55)
		local len = s * (k % 2 == 0 and 1.0 or 0.8)
		P(m, "AgaveLeaf", V(0.35 * s, len, 0.12 * s), CFrame.new(p) * CFrame.Angles(0, a, 0) * CFrame.Angles(tilt, 0, 0) * CFrame.new(0, len / 2, 0), Color3.fromRGB(110, 150, 120), M.SmoothPlastic, { nc = true })
	end
	return m
end
function CD.pot(parent, p, d, plant, rng)
	local m = HK.model(parent, "Pot")
	HL.vcyl(m, "Pot", d * 0.9, d, CFrame.new(p), COTTO, M.Slate)
	HL.vcyl(m, "PotRim", d * 0.15, d * 1.12, CFrame.new(p + V(0, d * 0.9, 0)), HL.tint(COTTO, 0.1), M.Slate, { nc = true })
	if plant == "geranium" then
		for k = 1, 4 do HL.ball(m, "Geranium", d * 0.45, CFrame.new(p + V(rng:NextNumber(-0.25, 0.25) * d, d * 1.05 + k * 0.05, rng:NextNumber(-0.25, 0.25) * d)), k % 2 == 0 and Color3.fromRGB(70, 120, 60) or Color3.fromRGB(214, 52, 60), M.Grass, { nc = true }) end
	elseif plant == "agave" then CD.agave(m, p + V(0, d * 0.95, 0), d * 0.7, rng) end
	return m
end
-- iron grille (reja) on the outer face of a window opening
function CD.reja(parent, axis, line, out, uc, w, y0, y1)
	local u0, u1 = uc - w / 2, uc + w / 2
	local o = out * 0.68
	local n = math.max(2, math.floor((u1 - u0) / 0.5))
	for k = 1, n - 1 do
		local u = u0 + k * (u1 - u0) / n
		local a = axis == "x" and V(u, y0 - 0.1, line + o) or V(line + o, y0 - 0.1, u)
		local b = axis == "x" and V(u, y1 + 0.1, line + o) or V(line + o, y1 + 0.1, u)
		rod(parent, "RejaBar", a, b, 0.1, IRON, M.Metal, { nc = true })
	end
	for _, y in ipairs({ y0 - 0.1, y1 + 0.1 }) do
		local a = axis == "x" and V(u0 - 0.15, y, line + o) or V(line + o, y, u0 - 0.15)
		local b = axis == "x" and V(u1 + 0.15, y, line + o) or V(line + o, y, u1 + 0.15)
		rod(parent, "RejaRail", a, b, 0.14, IRON, M.Metal, { nc = true })
	end
	-- a tiled sill and a small window box of geraniums under it
	local sc = axis == "x" and CFrame.new(uc, y0 - 0.15, line + out * 0.86) or CFrame.new(line + out * 0.86, y0 - 0.15, uc)
	P(parent, "WinSill", axis == "x" and V(w + 0.6, 0.3, 0.7) or V(0.7, 0.3, w + 0.6), sc, TILE, M.Slate)
end

---------------------------------------------------------------------------------------------- site (local coordinates)
-- plot x -44..44, z -44..44; house x -40..16, z -30..30; motor court x 16..44 with the gate at x 44
function CD.site(house)
	local f = HK.model(house, "Site")
	local rng = Random.new(101)
	-- adobe plot walls with a tiled cap; the gate opening at x 44, z -5..5
	local wl = HK.model(f, "Walls")
	local WT = G + 5.6
	local function wall(x0, z0, x1, z1)
		box(wl, "AdobeWall", x0, G - 1.5, z0, x1, WT, z1, ADOBE, M.Plaster)
		local gx, gz = (x1 - x0) > (z1 - z0) and 0 or 0.45, (x1 - x0) > (z1 - z0) and 0.45 or 0
		box(wl, "WallCap", x0 - gx, WT, z0 - gz, x1 + gx, WT + 0.35, z1 + gz, TILE, M.ClayRoofTiles)
	end
	wall(-44, -44, 44, -42.8)
	wall(-44, 42.8, 44, 44)
	wall(-44, -42.8, -42.8, 42.8)
	wall(42.8, -42.8, 44, -7)
	wall(42.8, 7, 44, 42.8)
	local gt = HK.model(f, "Gate")
	for _, zz in ipairs({ { -7, -5 }, { 5, 7 } }) do
		box(gt, "GatePier", 42.4, G - 1.5, zz[1], 44.4, G + 8.6, zz[2], ADOBE, M.Plaster)
		box(gt, "GatePierCap", 42.2, G + 8.6, zz[1] - 0.2, 44.6, G + 8.9, zz[2] + 0.2, TILE, M.Slate)
		HL.lantern(gt, CFrame.new(43.4, G + 8.9, (zz[1] + zz[2]) / 2), 0.4)
	end
	box(gt, "GateBeam", 42.7, G + 8.0, -5, 44.1, G + 8.6, 5, BEAM, M.Wood)
	box(gt, "GateSign", 44.15, G + 8.65, -2.6, 44.3, G + 9.8, 2.6, Color3.fromRGB(236, 224, 200), M.Slate)
	PB.doorA(gt, "CasaGate", "z", 43.4, -5, 5, G, 7.6, -1, { double = true, color = DOOR, frame = BEAM, mode = "Auto", t = 1.2, flush = true })
	for _, d in ipairs(gt:GetChildren()) do if d:IsA("Model") and d.Name:find("CasaGate") then d:SetAttribute("Range", 16) end end
	------------------------------------------------ motor court (gravel), carport, olive island, cactus beds
	box(f, "CourtPaving", 16, G - 0.25, -42.8, 42.8, G, 42.8, GRAVEL, M.Pebble)
	box(f, "GatePaving", 42.8, G - 0.25, -5, 44.4, G, 5, COTTO, M.Slate)
	-- the front porch: a tiled step up to the front door
	box(f, "Porch", 16, G - 0.25, -6, 20, F, 6, COTTO, M.Slate)
	box(f, "PorchEdge", 20, G - 0.25, -6, 20.4, F - 0.1, 6, ADOBE, M.Slate)
	HL.urn(f, CFrame.new(18.6, F, -5))
	HL.urn(f, CFrame.new(18.6, F, 5))
	-- olive tree on a round island in the court
	local cx, cz = 30, -22
	HL.vcyl(f, "IslandKerb", 0.5, 9, CFrame.new(cx, G, cz), ADOBE, M.Slate)
	HL.vcyl(f, "IslandSoil", 0.08, 8.2, CFrame.new(cx, G + 0.5, cz), Color3.fromRGB(150, 110, 80), M.Ground, { nc = true })
	do
		local m = HK.model(f, "OliveTree")
		rod(m, "OliveTrunk", V(cx, G + 0.55, cz), V(cx + 0.6, G + 4.8, cz - 0.3), 0.9, Color3.fromRGB(110, 96, 80), M.Wood)
		for k = 1, 8 do HL.ball(m, "OliveLeaves", rng:NextNumber(2.3, 3.2), CFrame.new(cx + rng:NextNumber(-2.2, 2.2), G + 5.3 + rng:NextNumber(0, 2) + k * 0.07, cz + rng:NextNumber(-2.2, 2.2)), Color3.fromRGB(128, 142, 102):Lerp(Color3.fromRGB(150, 160, 130), rng:NextNumber(0, 1)), M.Grass, { nc = true }) end
		for k = 0, 3 do local an = k * math.pi / 2 + 0.4; CD.agave(f, V(cx + math.cos(an) * 2.8, G + 0.58, cz + math.sin(an) * 2.8), 1.3, rng) end
	end
	-- cactus beds along the court's north wall and east wall
	box(f, "CactusBed", 17, G, -42.8, 42.8, G + 0.12, -36, Color3.fromRGB(196, 160, 120), M.Sand)
	box(f, "CactusBed", 37, G, -36, 42.8, G + 0.12, -9, Color3.fromRGB(196, 160, 120), M.Sand)
	for _, s in ipairs({ { 19, -39.5, 8 }, { 26, -40, 10 }, { 33.5, -39, 7 }, { 40, -40.5, 9 }, { 40, -28, 8 }, { 39.5, -15, 10 } }) do CD.saguaro(f, V(s[1], G + 0.12, s[2]), s[3], rng) end
	for _, s in ipairs({ { 22, -38.5, 1.6 }, { 29.5, -38, 1.2 }, { 37, -38.4, 1.4 }, { 40.6, -34, 1.3 }, { 39.6, -22, 1.5 }, { 40.5, -11, 1.2 } }) do CD.barrel(f, V(s[1], G + 0.12, s[2]), s[3]) end
	for _, s in ipairs({ { 18.6, -37.5 }, { 23.5, -41.5 }, { 30.5, -41.5 }, { 36.6, -41.2 }, { 39, -31.5 }, { 41.2, -18.5 } }) do CD.agave(f, V(s[1], G + 0.12, s[2]), 1.5, rng) end
	for _, s in ipairs({ { 28, -37.6, 1.2 }, { 35, -37.4, 0.9 }, { 41, -25, 1.0 } }) do
		local r = P(f, "DesertRock", V(s[3] * 1.4, s[3] * 0.9, s[3]), CFrame.new(s[1], G + 0.12 + s[3] * 0.4, s[2]) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), Color3.fromRGB(176, 146, 112), M.Sandstone)
		local sm = Instance.new("SpecialMesh"); sm.MeshType = Enum.MeshType.Sphere; sm.Scale = V(1.1, 1.15, 1.1); sm.Parent = r
	end
	-- carport: a timber pergola covered in bougainvillea over two bays (south part of the court)
	local cp = HK.model(f, "Carport")
	for _, x in ipairs({ 19.5, 30.5, 41.5 }) do for _, z in ipairs({ 21.5, 41.3 }) do box(cp, "PergolaPost", x - 0.35, G, z - 0.35, x + 0.35, G + 8.4, z + 0.35, BEAM, M.Wood) end end
	for _, z in ipairs({ 21.5, 41.3 }) do box(cp, "PergolaBeam", 18.8, G + 8.4, z - 0.3, 42.2, G + 9.1, z + 0.3, BEAM, M.Wood) end
	for x = 19.5, 41.6, 1.6 do box(cp, "PergolaSlat", x - 0.15, G + 9.1, 20.9, x + 0.15, G + 9.6, 41.9, HL.tint(BEAM, 0.1), M.Wood, { nc = true }) end
	for k = 1, 11 do VS.boug(cp, V(19 + k * 2.0, G + 9.7 + (k % 3) * 0.05, rng:NextNumber(22, 41)), 3, rng) end
	HK.ceilingLight(cp, "CD_Carport", 25, G + 9.1, 31.4, 18)
	HK.ceilingLight(cp, "CD_Carport", 36, G + 9.1, 31.4, 18)
	sw(cp, "CD_Carport", 19.91, G + 4.5, 21.5, "+x", "Carport lights")
	HK.displayCar(cp, CFrame.new(25, G, 31.4), "Stallion")
	HK.displayCar(cp, CFrame.new(36, G, 31.4), "Dune")
	------------------------------------------------ gardens round the house: lavender, olives, a bench, lanterns
	box(f, "GardenPath", -42.8, G - 0.25, 30.6, 16, G + 0.05, 33.4, COTTO, M.Slate)
	box(f, "GardenPath", -42.8, G - 0.25, -33.4, 16, G + 0.05, -30.6, COTTO, M.Slate)
	local function lavender(x0, x1, z)
		for x = x0, x1, 1.1 do HL.ball(f, "Lavender", 0.9, CFrame.new(x, G + 0.3, z), Color3.fromRGB(140, 110, 190):Lerp(Color3.fromRGB(110, 140, 90), (x * 7 % 3) / 6), M.Grass, { nc = true }) end
	end
	lavender(-41, 14, 35.2); lavender(-41, 14, -35.2)
	lavender(-41, 14, 41.2); lavender(-41, 14, -41.2)
	for _, t in ipairs({ { -36, 38.2 }, { -20, 38.2 }, { -4, 38.2 }, { 10, 38.2 }, { -36, -38.2 }, { -20, -38.2 }, { -4, -38.2 }, { 10, -38.2 } }) do
		local m = HK.model(f, "OliveTree")
		rod(m, "OliveTrunk", V(t[1], G - 0.1, t[2]), V(t[1] + 0.4, G + 3.6, t[2]), 0.6, Color3.fromRGB(110, 96, 80), M.Wood)
		for k = 1, 5 do HL.ball(m, "OliveLeaves", rng:NextNumber(1.8, 2.4), CFrame.new(t[1] + rng:NextNumber(-1.4, 1.4), G + 4 + rng:NextNumber(0, 1.4) + k * 0.07, t[2] + rng:NextNumber(-1.2, 1.2)), Color3.fromRGB(128, 142, 102), M.Grass, { nc = true }) end
	end
	HL.bench(f, at(-28, G + 0.05, 33.2, "-z"), 4, WAL)
	HL.bench(f, at(-12, G + 0.05, -33.2, "+z"), 4, WAL)
	for _, q in ipairs({ { 17.5, -12 }, { 17.5, 12 }, { 17.5, -28 }, { 17.5, 28 } }) do HL.lantern(f, CFrame.new(q[1], G, q[2]), 3) end
	return f
end

---------------------------------------------------------------------------------------------- the house
local function W(f, sp)
	sp.color = sp.color or STUCCO
	return VS.wall(f, sp)
end
function CD.shell(house)
	local f = HK.model(house, "House")
	local y0 = F - 0.6
	-- floor (terracotta, also the patio), a plinth under it, the flat roof over the rooms
	box(f, "Plinth", -40.6, G - 1.5, -30.6, 16.6, y0, 30.6, ADOBE, M.Plaster)
	box(f, "Floor", -40, y0, -30, 16, F, 30, COTTO, M.Slate)
	for _, b in ipairs(PB.rectMinus(-40, 16, -30, 30, { { -26, 2, -16, 16 } })) do
		box(f, "Roof", b[1], CE, b[3], b[2], RT, b[4], Color3.fromRGB(240, 230, 212), M.Plaster)
	end
	------------------------------------------------ outer walls (windows with iron grilles outside)
	local ew = { -- uc, w, sill, h
		east = {}, -- (kitchen and dining walls have counters / the table: no windows there; the front door)
		west = { { -23, 3, 3.5, 4.5 }, { -11, 3, 3.5, 4.5 }, { 8, 3, 3.5, 4.5 }, { 23, 2.4, 5.5, 2.5 } },
		north = { { -33, 3, 3.5, 4.5 }, { -20, 3, 3.5, 4.5 }, { -4, 3, 3.5, 4.5 } },
		south = { { -33, 2.4, 5.5, 2.5 }, { -21, 3, 3.5, 4.5 }, { -13, 3, 3.5, 4.5 }, { -3, 2.4, 5.5, 2.5 }, { 9, 3, 3.5, 4.5 } },
	}
	local H = PT - y0
	W(f, { name = "OuterWall", axis = "z", line = 16, a = -30.5, b = 30.5, y0 = y0, h = H, floor = F,
		doors = { { -2.5, 2.5, 8.6, -1, { double = true, color = DOOR } } }, doorName = "FrontDoor" })
	W(f, { name = "OuterWall", axis = "z", line = -40, a = -30.5, b = 30.5, y0 = y0, h = H, floor = F, wins = ew.west })
	W(f, { name = "OuterWall", axis = "x", line = -30, a = -39.5, b = 15.5, y0 = y0, h = H, floor = F, wins = ew.north })
	W(f, { name = "OuterWall", axis = "x", line = 30, a = -39.5, b = 15.5, y0 = y0, h = H, floor = F, wins = ew.south })
	local rj = HK.model(f, "Rejas")
	for _, wn in ipairs(ew.west) do CD.reja(rj, "z", -40, -1, wn[1], wn[2], F + wn[3], F + wn[3] + wn[4]) end
	for _, wn in ipairs(ew.north) do CD.reja(rj, "x", -30, -1, wn[1], wn[2], F + wn[3], F + wn[3] + wn[4]) end
	for _, wn in ipairs(ew.south) do CD.reja(rj, "x", 30, 1, wn[1], wn[2], F + wn[3], F + wn[3] + wn[4]) end
	-- tiled coping on the parapets, timber roof beams (vigas) poking out under it
	for _, c in ipairs({ { -40.6, -30.6, 16.6, -29.4 }, { -40.6, 29.4, 16.6, 30.6 }, { -40.6, -29.4, -39.4, 29.4 }, { 15.4, -29.4, 16.6, 29.4 } }) do
		box(f, "Coping", c[1], PT, c[2], c[3], PT + 0.35, c[4], TILE, M.ClayRoofTiles)
	end
	for z = -27, 27, 3 do
		if math.abs(z) > 4.5 then box(f, "Viga", 16.5, CE - 0.7, z - 0.3, 17.4, CE - 0.1, z + 0.3, BEAM, M.Wood) end
		box(f, "Viga", -41.4, CE - 0.7, z - 0.3, -40.5, CE - 0.1, z + 0.3, BEAM, M.Wood)
	end
	for x = -37, 13, 3 do for _, zz in ipairs({ { -31.4, -30.5 }, { 30.5, 31.4 } }) do box(f, "Viga", x - 0.3, CE - 0.7, zz[1], x + 0.3, CE - 0.1, zz[2], BEAM, M.Wood) end end
	-- a tiled canopy over the front door
	plank(f, "DoorCanopy", V(16.6, CE - 0.2, 0), V(19.4, CE - 1.3, 0), 8.4, 0.4, TILE, M.ClayRoofTiles)
	for _, z in ipairs({ -3.9, 3.9 }) do box(f, "CanopyBracket", 16.5, CE - 2.4, z - 0.2, 18.8, CE - 1.9, z + 0.2, BEAM, M.Wood) end
	------------------------------------------------ inner walls (4.5-wide doors, archways to the portico)
	local h = CE - y0
	W(f, { name = "InnerWall", axis = "z", line = 2, a = -29.5, b = 29.5, y0 = y0, h = h, floor = F,
		openings = { { -25, -20.5, 8.6 }, { -2.25, 2.25, 8.6 } },
		doors = { { -13, -8.5, 8.4, 1, { color = DOOR } }, { 8.5, 13, 8.4, 1, { double = true, glass = true, color = DOOR } } }, doorName = "EastDoor" })
	W(f, { name = "InnerWall", axis = "z", line = -26, a = -29.5, b = 29.5, y0 = y0, h = h, floor = F,
		doors = { { -21.4, -16.9, 8.4, -1, { color = DOOR } }, { -12, -7.5, 8.4, -1, { color = DOOR } } }, doorName = "WestDoor" })
	W(f, { name = "InnerWall", axis = "x", line = -16, a = -39.5, b = -26.5, y0 = y0, h = h, floor = F })
	W(f, { name = "InnerWall", axis = "x", line = -16, a = -25.5, b = 1.5, y0 = y0, h = h, floor = F,
		openings = { { -3.4, 1.1, 8.6 } } })
	W(f, { name = "InnerWall", axis = "x", line = 16, a = -39.5, b = -26.5, y0 = y0, h = h, floor = F,
		doors = { { -39.1, -34.6, 8.4, 1, { color = DOOR } } }, doorName = "MasterBathDoor" })
	W(f, { name = "InnerWall", axis = "x", line = 16, a = -25.5, b = 1.5, y0 = y0, h = h, floor = F,
		doors = { { -21, -16.5, 8.4, 1, { color = DOOR } }, { -6.5, -2, 8.4, 1, { color = DOOR } } }, doorName = "SouthDoor" })
	W(f, { name = "InnerWall", axis = "x", line = -6, a = 2.5, b = 15.5, y0 = y0, h = h, floor = F })
	W(f, { name = "InnerWall", axis = "x", line = 6, a = 2.5, b = 15.5, y0 = y0, h = h, floor = F })
	W(f, { name = "InnerWall", axis = "z", line = -8, a = 16.5, b = 29.5, y0 = y0, h = h, floor = F })
	-- the patio walls above the portico roof (parapet round the patio)
	for _, c in ipairs({ { -26.5, -16.5, 2.5, -15.5 }, { -26.5, 15.5, 2.5, 16.5 }, { -26.5, -15.5, -25.5, 15.5 }, { 1.5, -15.5, 2.5, 15.5 } }) do
		box(f, "PatioParapet", c[1], CE, c[2], c[3], PT, c[4], STUCCO, M.Plaster)
		box(f, "Coping", c[1] - 0.1, PT, c[2] - 0.1, c[3] + 0.1, PT + 0.35, c[4] + 0.1, TILE, M.ClayRoofTiles)
	end
	------------------------------------------------ the portico round the patio: slim columns, beams, a tiled lean-to roof
	local po = HK.model(f, "Portico")
	local cols = {}
	for _, z in ipairs({ -9.5, -3.17, 3.17, 9.5 }) do cols[#cols + 1] = { -19.5, z }; cols[#cols + 1] = { -4.5, z } end
	for _, x in ipairs({ -12 }) do cols[#cols + 1] = { x, -9.5 }; cols[#cols + 1] = { x, 9.5 } end
	for _, c in ipairs(cols) do
		box(po, "Column", c[1] - 0.45, F, c[2] - 0.45, c[1] + 0.45, CE - 1.3, c[2] + 0.45, STUCCO, M.Plaster)
		box(po, "ColumnBase", c[1] - 0.6, F, c[2] - 0.6, c[1] + 0.6, F + 0.5, c[2] + 0.6, ADOBE, M.Slate)
		box(po, "ColumnCap", c[1] - 0.65, CE - 1.3, c[2] - 0.65, c[1] + 0.65, CE - 0.9, c[2] + 0.65, BEAM, M.Wood)
	end
	box(po, "PorticoBeam", -25.5, CE - 0.9, -9.8, 1.5, CE - 0.4, -9.2, BEAM, M.Wood)
	box(po, "PorticoBeam", -25.5, CE - 0.9, 9.2, 1.5, CE - 0.4, 9.8, BEAM, M.Wood)
	box(po, "PorticoBeam", -19.8, CE - 0.9, -9.2, -19.2, CE - 0.4, 9.2, BEAM, M.Wood)
	box(po, "PorticoBeam", -4.8, CE - 0.9, -9.2, -4.2, CE - 0.4, 9.2, BEAM, M.Wood)
	local lo, hi = CE - 0.56, CE + 0.9
	plank(po, "PorticoRoof", V(-12, hi, -15.5), V(-12, lo, -8.9), 27, 0.45, TILE, M.ClayRoofTiles)
	plank(po, "PorticoRoof", V(-12, hi, 15.5), V(-12, lo, 8.9), 27, 0.45, TILE, M.ClayRoofTiles)
	plank(po, "PorticoRoof", V(-25.5, hi, 0), V(-18.9, lo, 0), 17.8, 0.45, TILE, M.ClayRoofTiles)
	plank(po, "PorticoRoof", V(1.5, hi, 0), V(-5.1, lo, 0), 17.8, 0.45, TILE, M.ClayRoofTiles)
	for _, x in ipairs({ -12 }) do for _, z in ipairs({ -12.5, 12.5 }) do HK.pendant(po, "CD_Portico", x, CE - 0.1, z, 2.6, Color3.fromRGB(255, 214, 150)) end end
	for _, z in ipairs({ -6, 6 }) do for _, x in ipairs({ -22.5, -1.5 }) do HK.pendant(po, "CD_Portico", x, CE - 0.1, z, 2.6, Color3.fromRGB(255, 214, 150)) end end
	sw(po, "CD_Portico", 1.44, F + 4.5, -4, "-x", "Portico lights")
	-- the patio: a tiled fountain and four lemon trees in pots (all under the open sky)
	HL.fountain(po, CFrame.new(-12, F, 0), 2.6, "CD_Fountain")
	for _, q in ipairs({ { -16, -6 }, { -8, -6 }, { -16, 6 }, { -8, 6 } }) do VS.potTree(po, V(q[1], F, q[2]), "lemon") end
	return f
end

---------------------------------------------------------------------------------------------- rooms
-- interior faces: outer walls at x -39.5 / 15.5, z -29.5 / 29.5; inner lines +-0.5
function CD.rooms(house)
	local R = HK.model(house, "Rooms")
	------------------------------------------------ living room (x -25.5..1.5, z -29.5..-16.5)
	do
		local m, g = HK.model(R, "Living"), "CD_Living"
		HK.fireplace(m, at(-12, F, -29.5, "+z"), 4, g)
		HL.art(m, at(-12, F + 7.6, -29.38, "+z"), 4, 2.2, 501)
		HL.rug(m, at(-12, F, -21.5, "-z"), 10, 6, LINEN, RUST)
		HL.sofa(m, at(-12.5, F, -18.45, "-z"), 7, LINEN, TEAL)
		-- a pair of armchairs either side of the fire, a bookcase on the west wall, a sideboard in the east corner
		HL.armchair(m, at(-17.37, F, -27.6, "+z"), RUST, MUSTARD)
		HL.armchair(m, at(-6.63, F, -27.6, "+z"), RUST, MUSTARD)
		HK.bookshelf(m, at(-24.8, F, -25.65, "+x"), 7.6, 8, WAL)
		HL.console(m, at(-1.63, F, -28.6, "+z"), 6.15, WAL)
		HL.tableLamp(m, at(-0.2, F + 2.47, -28.6, "+z"), g, 1.4)
		HL.art(m, at(-1.63, F + 6.8, -29.38, "+z"), 3.2, 2.2, 502)
		HL.chandelier(m, g, -12, CE, -23, 2.6, 2.2)
		sw(m, g, -4.6, F + 4.5, -16.56, "-z", "Living room lights")
	end
	------------------------------------------------ study (x -39.5..-26.5, z -29.5..-16.5)
	do
		local m, g = HK.model(R, "Study"), "CD_Study"
		-- the desk (its chair taken away: a wingback reading chair instead) with the bookcase running on from its side
		local dk = HK.desk(m, at(-37.5, F, -28.2, "+z"), 4, WAL)
		for _, c in ipairs(dk:GetDescendants()) do if c.Name:match("Chair") and c.Parent then c:Destroy() end end
		HK.bookshelf(m, at(-31.0, F, -28.8, "+z"), 8.96, 8, WAL)
		HL.sofa(m, at(-37.3, F, -18.45, "-z"), 4.2, TEAL, MUSTARD)
		HL.rug(m, at(-33, F, -22.5, "-z"), 6, 5, LINEN, TEAL)
		HK.ceilingLight(m, g, -33, CE, -23, 14)
		sw(m, g, -26.56, F + 4.5, -22.6, "-x", "Study lights")
	end
	------------------------------------------------ kitchen (x 2.5..15.5, z -29.5..-6.5)
	do
		local m, g = HK.model(R, "Kitchen"), "CD_Kitchen"
		HL.kitchen(m, at(9.0, F, -28.25, "+z"), 12.8, SAGE, Color3.fromRGB(236, 230, 218), g)
		HL.kitchen(m, at(14.25, F, -18.3, "-x"), 17.0, SAGE, Color3.fromRGB(236, 230, 218), g)
		HK.fridge(m, at(14.05, F, -8.1, "-x"))
		box(m, "Pantry", 2.5, F, -20.1, 4.5, F + 8.2, -13.4, SAGE, M.Wood)
		for _, z in ipairs({ -17.5, -15.5 }) do box(m, "PantrySeam", 4.5, F + 0.2, z - 0.03, 4.56, F + 8.0, z + 0.03, HL.tint(SAGE, -0.2), M.Wood, { nc = true }) end
		for _, x in ipairs({ 6.5, 10.5 }) do HK.pendant(m, g, x, CE, -18, 3.6, Color3.fromRGB(255, 220, 160)) end
		sw(m, g, 2.56, F + 4.5, -7.6, "+x", "Kitchen lights")
	end
	------------------------------------------------ entrance hall (x 2.5..15.5, z -5.5..5.5)
	do
		local m, g = HK.model(R, "Hall"), "CD_Hall"
		HL.console(m, at(9, F, -4.6, "+z"), 3, WAL)
		PB.mirror(m, at(9, F + 6.2, -5.38, "+z"), 2.2, 2.8)
		HL.plant(m, at(9, F + 2.47, -4.6, "+z"), 1.2, COTTO)
		HL.bench(m, at(9, F, 4.6, "-z"), 3, TEAL)
		HL.art(m, at(9, F + 6.6, 5.38, "-z"), 3, 2, 503)
		HL.rug(m, at(9, F, 0, "-z"), 7, 4.4, LINEN, TEAL)
		HL.chandelier(m, g, 9, CE, 0, 2.2, 2)
		sw(m, g, 15.44, F + 4.5, 3.6, "-x", "Hall lights")
	end
	------------------------------------------------ dining room (x 2.5..15.5, z 6.5..29.5): a long table against the east
	-- wall with a bench on the room side; a sideboard on the west wall
	do
		local m, g = HK.model(R, "Dining"), "CD_Dining"
		local dt = HL.diningTable(m, CFrame.new(13.75, F, 18) * CFrame.Angles(0, math.rad(90), 0), 9, 3.4, 3, WAL, LINEN)
		for _, c in ipairs(dt:GetChildren()) do if c:IsA("Model") and c.Name:match("Chair") then c:Destroy() end end
		for _, p in ipairs(dt:GetDescendants()) do if p.Name == "Runner" then p:Destroy() elseif p.Name == "PedestalCap" then p.CFrame = p.CFrame * CFrame.new(0, -0.04, 0) end end
		HL.bench(m, at(11.15, F, 18, "-x"), 9, RUST)
		HL.console(m, at(3.4, F, 16.4, "+x"), 6, WAL)
		for _, z in ipairs({ 14.4, 18.4 }) do HL.tableLamp(m, at(3.4, F + 2.47, z, "+x"), g, 1.3) end
		HL.art(m, at(2.62, F + 6.6, 16.4, "+x"), 4, 2.4, 504)
		HL.chandelier(m, g, 13.5, CE, 18, 2.6, 2.4)
		sw(m, g, 2.56, F + 4.5, 7.6, "+x", "Dining room lights")
	end
	------------------------------------------------ master bedroom (x -39.5..-26.5, z -15.5..15.5)
	do
		local m, g = HK.model(R, "Master"), "CD_Master"
		HL.bed(m, at(-36.07, F, -2, "+x"), 5.4, 5.4, WAL, LINEN, RUST)
		for _, z in ipairs({ -5.97, 1.97 }) do HL.nightstand(m, at(-38.65, F, z, "+x"), WAL, g) end
		HL.bench(m, at(-32.27, F, -2, "+x"), 4, MUSTARD)
		HL.wardrobe(m, at(-36.4, F, -14.4, "+z"), 6, 8, WAL)
		HL.console(m, at(-30.35, F, 14.6, "-z"), 7.6, WAL)
		PB.mirror(m, at(-30.35, F + 5.8, 15.38, "-z"), 3, 3.4)
		HL.art(m, at(-39.38, F + 8.2, -2, "+x"), 3.4, 1.6, 505)
		HL.rug(m, at(-31, F, -2, "-x"), 9, 6, LINEN, TEAL)
		HL.chandelier(m, g, -33, CE, -2, 2.4, 2)
		sw(m, g, -26.56, F + 4.5, -6.6, "-x", "Bedroom lights")
	end
	------------------------------------------------ master bath (x -39.5..-26.5, z 16.5..29.5)
	do
		local m, g = HK.model(R, "MasterBath"), "CD_MasterBath"
		-- shower in the north-east corner (its way in faces the room), the double basin along the east wall, the bath
		-- along the south wall with a tiled ledge behind the taps
		local tub = HL.bathtub(m, CFrame.new(-31.675, F, 27.95) * CFrame.Angles(0, math.rad(90), 0), 5.95, 2.8, g)
		VS.tubDeck(m, tub, -39.5, 26.5, -34.65, 29.5, F)
		HL.shower(m, at(-28.9, F, 18.9, "-x"), 4.8, g)
		HL.vanity(m, at(-27.6, F, 25.5, "-x"), 7.8, g, true)
		PB.wallToilet(m, at(-39.5, F, 25.75, "+x"))
		HK.ceilingLight(m, g, -33, CE, 22, 14)
		sw(m, g, -33.4, F + 4.5, 16.56, "+z", "Lights")
	end
	------------------------------------------------ guest bedroom (x -25.5..-8.5, z 16.5..29.5)
	do
		local m, g = HK.model(R, "Guest"), "CD_Guest"
		HL.bed(m, at(-11.3, F, 26.12, "-z"), 5, 5.4, WAL, LINEN, TEAL)
		HL.nightstand(m, at(-15.05, F, 28.65, "-z"), WAL, g)
		HL.wardrobe(m, at(-24.4, F, 19.6, "+x"), 6, 8, WAL)
		HL.plant(m, at(-24.5, F, 28.5, "+x"), 4, COTTO)
		HL.art(m, at(-11.3, F + 8.0, 29.38, "-z"), 3, 1.6, 506)
		HK.ceilingLight(m, g, -16, CE, 22, 16)
		sw(m, g, -22.4, F + 4.5, 16.56, "+z", "Lights")
	end
	------------------------------------------------ bathroom 2 (x -7.5..1.5, z 16.5..29.5)
	do
		local m, g = HK.model(R, "Bath"), "CD_Bath"
		HL.shower(m, at(-0.9, F, 27.1, "-x"), 4.8, g)
		HL.vanity(m, at(0.4, F, 23.2, "-x"), 2.4, g)
		PB.wallToilet(m, at(-4.25, F, 29.5, "-z"))
		box(m, "LinenCupboard", -7.5, F, 27.35, -5.0, F + 7.4, 29.5, Color3.fromRGB(226, 206, 170), M.Wood)
		HK.ceilingLight(m, g, -3, CE, 22, 12)
		sw(m, g, -7.44, F + 4.5, 18.0, "+x", "Lights")
	end
	return R
end

---------------------------------------------------------------------------------------------- build
function CD.build(hs)
	HS = hs
	local L = HS.L
	HK, HL, PB, VS, KH = L.HK, L.HL, L.PB, L.VS, L.KH
	P = HK.P
	local S = CD.SPOT
	local T = HS.frame(V(0, 0, 0), V(S.x, S.y, S.z), S.rot)
	CD.T = T
	-- terrain: the plot pad and the drive
	local x0, x1, z0, z1 = HS.rect(T, -44.4, 44.4, -44.4, 44.4)
	HS.addShape({ kind = "pad", name = "CasaDelSolPad", x0 = x0, x1 = x1, z0 = z0, z1 = z1, y = S.y })
	local d = HS.prepDrive({ name = "CasaDelSol", road = CD.DRIVE.road, pts = CD.DRIVE.pts, yEnd = S.y, w = CD.DRIVE.w })
	HS.driveShape(d)
	CD.drive = d
	local bx0, bx1, bz0, bz1 = x0 - 44, x1 + 44, z0 - 44, z1 + 44
	for _, p in ipairs(d.dense) do bx0 = math.min(bx0, p.X - 30); bx1 = math.max(bx1, p.X + 30); bz0 = math.min(bz0, p.Z - 30); bz1 = math.max(bz1, p.Z + 30) end
	HS.writeTerrain(bx0, bz0, bx1, bz1)
	HS.pressRoads(bx0, bz0, bx1, bz1)
	-- the house, built in local coordinates, then moved into place
	local house = L.HH.root("CasaDelSol")
	for _, step in ipairs({ "site", "shell", "rooms" }) do CD[step](house); task.wait() end
	HS.flatDecor(house)
	HS.place(house, T)
	HS.clearMouth(d)
	HS.buildDrive(house:FindFirstChild("Site"), d, { color = Color3.fromRGB(170, 120, 88), mat = M.Cobblestone, kerb = ADOBE, kerbMat = M.Slate, noKerbEnd = 0 })
	return house
end

return CD
