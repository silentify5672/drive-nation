-- Highcrest Residences: every floor's rooms (called by HighcrestResidences.rooms). LOCAL coordinates as the tower.
local RR = {}
local V = Vector3.new
local M = Enum.Material
local CS = game:GetService("CollectionService")
local RS, HK, HL, PB, VS, P, C, LV
local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
function RR.init(rs, L) RS = rs; HK, HL, PB, VS = L.HK, L.HL, L.PB, L.VS; P = HK.P; C = rs.C; LV = rs.LV end

local IX0, IX1, IZ0, IZ1 = -35, 27, 7, 85
local function ceilY(n) return (n == 1 and LV[3] or LV[n + 1]) - 1.06 end
local function W(f, sp)
	sp.color = sp.color or C.CREAM; sp.mat = sp.mat or M.Plaster
	return VS.wall(f, sp)
end
-- a unit's frame: canonical u (0..W) along x, v (0..D) with v = D the lobby wall side; mirrored to fit any corner
local function U(x0, x1, z0, z1, flipU, lobbyAtZ0, y)
	local o = { y = y }
	function o.x(u) return flipU and (x1 - u) or (x0 + u) end
	function o.z(v) return lobbyAtZ0 and (z1 - v) or (z0 + v) end
	function o.dir(d)
		if d == "+u" then return flipU and "-x" or "+x" elseif d == "-u" then return flipU and "+x" or "-x"
		elseif d == "+v" then return lobbyAtZ0 and "-z" or "+z" else return lobbyAtZ0 and "+z" or "-z" end
	end
	function o.box(parent, name, u0, y0, v0, u1, y1, v1, c, m, op)
		local a, b, p, q = o.x(u0), o.x(u1), o.z(v0), o.z(v1)
		return box(parent, name, math.min(a, b), y0, math.min(p, q), math.max(a, b), y1, math.max(p, q), c, m, op)
	end
	function o.at(u, yy, v, d) return at(o.x(u), yy, o.z(v), o.dir(d)) end
	function o.wall(f, sp)
		local w = { name = sp.name or "Partition", y0 = y, h = sp.h, floor = y, doorName = sp.doorName, color = sp.color, mat = sp.mat }
		local function mapU(a, b) local p, q = o.x(a), o.x(b); return math.min(p, q), math.max(p, q) end
		local function mapV(a, b) local p, q = o.z(a), o.z(b); return math.min(p, q), math.max(p, q) end
		local mp = sp.along == "u" and mapU or mapV
		if sp.along == "u" then w.axis = "x"; w.line = o.z(sp.line) else w.axis = "z"; w.line = o.x(sp.line) end
		w.a, w.b = mp(sp.a, sp.b)
		local flip = (sp.along == "u" and lobbyAtZ0) or (sp.along == "v" and flipU)
		w.doors, w.openings = {}, {}
		for _, d in ipairs(sp.doors or {}) do local a, b = mp(d[1], d[2]); table.insert(w.doors, { a, b, d[3], flip and -d[4] or d[4], d[5] }) end
		for _, d in ipairs(sp.openings or {}) do local a, b = mp(d[1], d[2]); table.insert(w.openings, { a, b, d[3] }) end
		return W(f, w)
	end
	function o.light(parent, g, u, v, n) HK.ceilingLight(parent, g, o.x(u), ceilY(n), o.z(v), 16) end
	return o
end
RR.U = U

------------------------------------------------------------------ typical apartment (floors 5-10, 4 per floor)
-- canonical 30.5 x 28.5 (inner faces): living + kitchen at the window (v 0..15), bedroom (u 0..14), shower room
-- (u 14..21) and hall (u 21..30.5, entry from the lobby at u 25..29) at the back
function RR.aptTypical(R, n, key, x0, x1, z0, z1, flipU, lobbyAtZ0, accent)
	local y = LV[n]
	local o = U(x0, x1, z0, z1, flipU, lobbyAtZ0, y)
	local m = HK.model(R, "Apartment_" .. n .. key)
	local g = "RS_" .. n .. key
	local h = ceilY(n) - y
	o.box(m, "FloorOak", 0, y, 0, 30.5, y + 0.05, 28.5, C.OAK, M.WoodPlanks)
	o.box(m, "FloorTile", 14.5, y + 0.04, 15.5, 20.5, y + 0.12, 28.5, C.TILE, M.Marble)
	o.wall(m, { along = "u", line = 15, a = 0, b = 21, h = h, doors = { { 9, 13, 8.2, 1, { color = C.WALNUT } } }, doorName = "BedDoor" })
	o.wall(m, { along = "v", line = 14, a = 15, b = 28.5, h = h })
	o.wall(m, { along = "v", line = 21, a = 15, b = 28.5, h = h, doors = { { 16.5, 20.5, 8.2, 1, { color = C.WALNUT } } }, doorName = "BathDoor" })
	HL.rug(m, o.at(20, y + 0.05, 8.5, "-v"), 12, 8, Color3.fromRGB(214, 204, 186), accent)
	HL.sofa(m, o.at(20, y + 0.05, 12.6, "-v"), 8, accent, C.GOLD)
	HL.coffeeTable(m, o.at(20, y + 0.05, 5.35, "-v"), 5, 2)
	HL.kitchen(m, o.at(29.2, y + 0.05, 5.3, "-u"), 10, C.WHITE, C.MARBLED, g)
	HL.art(m, o.at(20, y + 7, 14.42, "-v"), 4, 3, n * 10 + #key)
	HL.bed(m, o.at(3.35, y + 0.05, 23.8, "-v"), 6, 8, C.WALNUT, C.WHITE, accent)
	HL.wardrobe(m, o.at(12.4, y + 0.05, 25.2, "-u"), 6.5, 9, C.WALNUT)
	HL.art(m, o.at(3.35, y + 7.5, 28.42, "-v"), 4, 2.5, n * 10 + #key + 5)
	HL.shower(m, o.at(17.5, y + 0.08, 25.5, "-v"), 6, g)
	HL.vanity(m, o.at(15.6, y + 0.08, 18.25, "+u"), 5.3, g, false, C.WALNUT)
	PB.wallToilet(m, o.at(14.5, y + 0.08, 21.75, "+u"))
	HL.towelRail(m, o.at(20.42, y + 4, 21.5, "-u"))
	HL.console(m, o.at(29.5, y + 0.05, 20, "-u"), 5, C.WALNUT)
	PB.mirror(m, o.at(30.42, y + 6.5, 20, "-u"), 4, 3)
	o.light(m, g, 9, 7.5, n); o.light(m, g, 23, 7.5, n); o.light(m, g, 7, 21.5, n); o.light(m, g, 17.5, 19.5, n); o.light(m, g, 25.5, 21.5, n)
	HK.switch(m, g, o.at(29.6, y + 4.5, 28.44, "-v"), "Lights")
	return m
end

------------------------------------------------------------------ grand apartment (floors 12-17, 2 per floor)
function RR.aptGrand(R, n, key, x0, x1, z0, z1, flipU, lobbyAtZ0, accent)
	local y = LV[n]
	local o = U(x0, x1, z0, z1, flipU, lobbyAtZ0, y)
	local m = HK.model(R, "Apartment_" .. n .. key)
	local g = "RS_" .. n .. key
	local h = ceilY(n) - y
	o.box(m, "FloorOak", 0, y, 0, 62, y + 0.05, 28.5, Color3.fromRGB(150, 110, 76), M.WoodPlanks)
	o.box(m, "FloorTile", 14.5, y + 0.04, 16.5, 20.5, y + 0.12, 28.5, C.TILE, M.Marble)
	o.box(m, "FloorTile", 50.5, y + 0.04, 16.5, 62, y + 0.12, 28.5, C.MARBLE, M.Marble)
	o.wall(m, { along = "u", line = 16, a = 0, b = 21, h = h, doors = { { 9, 13, 8.2, 1, { color = C.WALNUT } } }, doorName = "BedDoor" })
	o.wall(m, { along = "v", line = 14, a = 16, b = 28.5, h = h })
	o.wall(m, { along = "v", line = 21, a = 16, b = 28.5, h = h, doors = { { 17, 21, 8.2, 1, { color = C.WALNUT } } }, doorName = "BathDoor" })
	o.wall(m, { along = "v", line = 37, a = 16, b = 28.5, h = h, doors = { { 18, 22, 8.2, 1, { color = C.WALNUT } } }, doorName = "Bed3Door" })
	o.wall(m, { along = "u", line = 16, a = 37, b = 62, h = h, doors = { { 54, 58, 8.2, 1, { color = C.WALNUT } } }, doorName = "EnsuiteDoor" })
	o.wall(m, { along = "v", line = 50, a = 16, b = 28.5, h = h })
	o.wall(m, { along = "v", line = 44, a = 0, b = 16, h = h, doors = { { 11, 15, 8.2, 1, { double = false, color = C.WALNUT } } }, doorName = "MasterDoor" })
	HL.rug(m, o.at(9.2, y + 0.05, 6.5, "+v"), 14, 10, Color3.fromRGB(206, 196, 178), accent)
	HL.sofa(m, o.at(9.2, y + 0.05, 1.9, "+v"), 10, accent, C.GOLD)
	HL.coffeeTable(m, o.at(9.2, y + 0.05, 9.5, "+v"), 5, 3)
	HL.chandelier(m, g, o.x(9), ceilY(n), o.z(8), 2.6, 2.2)
	HL.art(m, o.at(4, y + 7.5, 15.42, "-v"), 5, 3.5, n * 7 + #key)
	HL.kitchen(m, o.at(42.3, y + 0.05, 5.1, "-u"), 9, C.WHITE, C.MARBLED, g)
	HL.bed(m, o.at(4.7, y + 0.05, 25.2, "+u"), 6, 8, C.WALNUT, C.WHITE, accent)
	HL.shower(m, o.at(17.5, y + 0.08, 25.5, "-v"), 6, g)
	HL.vanity(m, o.at(15.6, y + 0.08, 18.6, "+u"), 4, g, false, C.WALNUT)
	PB.wallToilet(m, o.at(14.5, y + 0.08, 21.5, "+u"))
	HL.console(m, o.at(22.5, y + 0.05, 26, "+u"), 4, C.WALNUT)
	HL.chandelier(m, g, o.x(29), ceilY(n), o.z(22), 2.2, 2)
	HL.bed(m, o.at(46.2, y + 0.05, 24.25, "-v"), 6, 7, C.WALNUT, C.WHITE, accent)
	HL.bathtub(m, o.at(57.4, y + 0.08, 26.5, "+u"), 8, 3.4, g)
	HL.vanity(m, o.at(51.6, y + 0.08, 25.35, "+u"), 6, g, true, C.WALNUT)
	PB.wallToilet(m, o.at(61.2, y + 0.08, 16.5, "+v"))
	HL.bed(m, o.at(57.3, y + 0.05, 7.8, "-u"), 6, 8, C.WALNUT, C.WHITE, accent)
	for _, q in ipairs({ { 30, 8 }, { 40, 8 }, { 7, 22 }, { 17.5, 20 }, { 43.5, 22 }, { 56, 22 }, { 52, 8 } }) do o.light(m, g, q[1], q[2], n) end
	HK.switch(m, g, o.at(32.6, y + 4.5, 28.44, "-v"), "Lights")
	return m
end

------------------------------------------------------------------ the lift lobby on each floor (x -35..11, z 36..56)
function RR.liftLobby(R, n, doorsS, doorsN, opts)
	opts = opts or {}
	local y = LV[n]
	local m = HK.model(R, "LiftLobby_" .. n)
	local g = "RS_Lobby" .. n
	local h = ceilY(n) - y
	box(m, "LobbyFloor", IX0, y, 36.5, 11, y + 0.05, 55.5, C.MARBLE, M.Marble)
	box(m, "LobbyInlay", -30, y + 0.04, 45.3, 6, y + 0.12, 46.7, C.GOLD, M.Metal)
	box(m, "VestibuleFloor", 11, y, 36.4, 19, y + 0.05, 40.6, C.MARBLE, M.Marble)
	if not opts.noSouth then W(m, { name = "LobbyWall", axis = "x", line = 36, a = IX0, b = 11, y0 = y, h = h, floor = y, doors = doorsS, openings = opts.openS, doorName = "FlatDoorS" }) end
	if not opts.noNorth then W(m, { name = "LobbyWall", axis = "x", line = 56, a = IX0, b = 11, y0 = y, h = h, floor = y, doors = doorsN, openings = opts.openN, doorName = "FlatDoorN" }) end
	HL.chandelier(m, g, -12, ceilY(n), 46, 3, 2.4)
	HL.chandelier(m, g, -28, ceilY(n), 46, 2.2, 2.2)
	if not opts.bare then
		HL.bench(m, at(-34, y + 0.05, 46, "+x"), 6, C.WALNUT)
	end
	HK.switch(m, g, at(10.56, y + 4.5, 38, "-x"), "Lights")
	return m
end

------------------------------------------------------------------ the lobby (floor 1) + the mezzanine bar (floor 2)
function RR.lobby(R)
	local y = LV[1]
	local m = HK.model(R, "GrandLobby")
	local g = "RS_GrandLobby"
	local top = LV[3] - 1.06
	local h = top - y
	box(m, "LobbyFloor", IX0, y, 36.5, IX1, y + 0.05, IZ1, C.MARBLE, M.Marble)
	box(m, "LobbyFloorBand", IX0, y + 0.04, 45.4, -10, y + 0.12, 46.6, C.MARBLED, M.Marble)
	box(m, "LobbyFloorBand", -2, y + 0.04, 45.4, 11, y + 0.12, 46.6, C.MARBLED, M.Marble)
	box(m, "LoungeFloor", IX0, y, IZ0, IX1, y + 0.05, 35.5, Color3.fromRGB(150, 110, 76), M.WoodPlanks)
	box(m, "VestibuleFloor", 11, y, 36.4, 19, y + 0.05, 40.6, C.MARBLE, M.Marble)
	W(m, { name = "LoungeWall", axis = "x", line = 36, a = IX0, b = 11, y0 = y, h = h, floor = y, openings = { { -10, 4, 14 } } })
	local ent = HK.model(m, "Entrance")
	PB.doorA(ent, "EntranceDoorS", "z", IX0 - 0.3, 38.6, 43, y, 9.6, 1, { double = true, glass = true, mode = "Auto", color = C.BRONZE, flush = true, frame = C.BRONZE })
	PB.doorA(ent, "EntranceDoorN", "z", IX0 - 0.3, 49, 53.4, y, 9.6, 1, { double = true, glass = true, mode = "Auto", color = C.BRONZE, flush = true, frame = C.BRONZE })
	box(ent, "DrumCanopy", IX0 - 3, y + 9.6, 43, IX0 + 3, y + 10.4, 49, C.BRONZE, M.Metal)
	box(ent, "DrumBase", IX0 - 3, y, 43, IX0 + 3, y + 0.1, 49, C.MARBLED, M.Marble, { nc = true })
	for _, z in ipairs({ 43.2, 48.8 }) do box(ent, "DrumGlass", IX0 - 2.8, y + 0.1, z - 0.1, IX0 + 2.8, y + 9.6, z + 0.1, C.GLASS, M.Glass, { t = 0.5 }) end
	for k = 0, 3 do
		local a = math.rad(45 + k * 90)
		P(ent, "DrumWing", V(0.12, 9.2, 2.6), CFrame.new(IX0, y + 4.9, 46) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 1.3), C.GLASS, M.Glass, { t = 0.6, nc = true })
	end
	box(ent, "DrumPost", IX0 - 0.15, y, 45.85, IX0 + 0.15, y + 9.6, 46.15, C.BRONZE, M.Metal, { nc = true })
	box(ent, "Transom", IX0 - 0.45, y + 9.6, 38, IX0 - 0.15, y + 12.4, 54, C.GLASS, M.Glass, { t = 0.45 })
	box(ent, "DoorDivider", IX0 - 0.6, y, 43, IX0, y + 9.6, 43.6, C.BRONZE, M.Metal)
	box(ent, "DoorDivider", IX0 - 0.6, y, 48.4, IX0, y + 9.6, 49, C.BRONZE, M.Metal)
	box(ent, "DoorDivider", IX0 - 0.6, y, 38, IX0, y + 12.5, 38.6, C.BRONZE, M.Metal)
	box(ent, "DoorDivider", IX0 - 0.6, y, 53.4, IX0, y + 12.5, 54, C.BRONZE, M.Metal)
	box(m, "ConciergeDesk", -31, y, 36.5, -19, y + 3.8, 39.5, C.WALNUT, M.Wood)
	box(m, "ConciergeTop", -31.2, y + 3.8, 36.5, -18.8, y + 4.05, 39.7, C.MARBLE, M.Marble)
	box(m, "ConciergeInlay", -31.05, y + 0.6, 39.5, -18.95, y + 0.9, 39.55, C.GOLD, M.Metal, { nc = true })
	local lg = box(m, "LogoPanel", -30, y + 7, 36.5, -20, y + 11, 36.7, C.NAVY, M.SmoothPlastic)
	RS.label(lg, Enum.NormalId.Back, "HIGHCREST RESIDENCES", C.GOLD)
	HL.tableLamp(m, at(-29, y + 4.05, 37.6, "+z"), g, 1.6)
	HL.tableLamp(m, at(-21, y + 4.05, 37.6, "+z"), g, 1.6)
	local st = HK.model(m, "GrandStair")
	local rise = (LV[2] - y) / 14
	for j = 1, 14 do box(st, "Step", -10, y, 47.6 + (j - 1) * 1.6, -2, y + j * rise, 47.6 + j * 1.6, C.MARBLE, M.Marble) end
	for _, x in ipairs({ -10.15, -1.85 }) do
		local a0, a1 = V(x, y + 3.6, 47.6), V(x, LV[2] + 3.6, 70)
		local len = (a1 - a0).Magnitude
		P(st, "StairRailTop", V(0.3, 0.3, len), CFrame.lookAt((a0 + a1) / 2, a1), C.BRONZE, M.Metal)
		P(st, "StairRailGlass", V(0.15, 3.2, len), CFrame.lookAt((a0 + a1) / 2 - V(0, 1.7, 0), a1 - V(0, 1.7, 0)), C.GLASS, M.Glass, { t = 0.5 })
	end
	local mz = HK.model(m, "Mezzanine")
	local my = LV[2]
	box(mz, "MezzFloor", IX0, my, 70, IX1, my + 0.05, IZ1, Color3.fromRGB(150, 110, 76), M.WoodPlanks)
	for _, r in ipairs({ { IX0, -10 }, { -2, IX1 } }) do
		box(mz, "MezzRailGlass", r[1], my, 69.85, r[2], my + 4, 70.15, C.GLASS, M.Glass, { t = 0.5 })
		box(mz, "MezzRailTop", r[1], my + 4, 69.75, r[2], my + 4.25, 70.25, C.BRONZE, M.Metal)
	end
	box(mz, "BarCounter", -10, my, 77, 6, my + 3.8, 80, C.WALNUT, M.Wood)
	box(mz, "BarTop", -10.2, my + 3.8, 76.8, 6.2, my + 4.05, 80.2, C.MARBLED, M.Marble)
	box(mz, "BarFootRail", -10, my + 0.6, 76.7, 6, my + 0.85, 76.95, C.GOLD, M.Metal, { nc = true })
	for _, x in ipairs({ -7, -1.5, 4 }) do HL.barStool(mz, at(x, my + 0.05, 76, "+z"), C.EMERALD) end
	for x = -9, 5, 1.6 do HL.vcyl(mz, "Bottle", 1.1, 0.35, CFrame.new(x, my + 4.05, 79.3), Color3.fromRGB(80 + (x * 37) % 140, 70 + (x * 23) % 100, 50 + (x * 13) % 80), M.Glass, { nc = true }) end
	HL.sofa(mz, at(18.3, my + 0.05, 83.1, "-z"), 9, C.NAVY, C.GOLD)
	HL.coffeeTable(mz, at(18.3, my + 0.05, 75.5, "-z"), 5, 3)
	HL.rug(mz, at(18.3, my + 0.05, 78.5, "-z"), 13, 9, Color3.fromRGB(206, 196, 178), C.NAVY)
	for _, x in ipairs({ -16, 0, 16 }) do HK.ceilingLight(mz, g, x, top, 78, 16) end
	HL.chandelier(m, g, -12, top, 54, 5, 4)
	HL.chandelier(m, g, 4, top, 64, 3.2, 3)
	HL.rug(m, at(-23, y + 0.07, 63, "+z"), 16, 10, Color3.fromRGB(196, 184, 160), C.NAVY)
	HL.sofa(m, at(-23, y + 0.07, 66.6, "-z"), 10, C.EMERALD, C.GOLD)
	HL.coffeeTable(m, at(-23, y + 0.07, 59.0, "-z"), 6, 3)
	HL.console(m, at(25.9, y + 0.05, 72, "-x"), 6, C.WALNUT)
	PB.mirror(m, at(26.92, y + 7.5, 72, "-x"), 5, 4)
	HL.art(m, at(26.92, y + 9, 62, "-x"), 6, 8, 4601)
	PB.doorA(m, "FunicularDoor", "x", IZ1 + 0.3, -28, -22, y, 9, 1, { double = true, glass = true, mode = "Auto", color = C.BRONZE, flush = true, frame = C.BRONZE })
	local fs = box(m, "FunicularSign", -29, y + 10, IZ1 - 0.1, -21, y + 11.5, IZ1 - 0.05, C.NAVY, M.SmoothPlastic, { nc = true })
	RS.label(fs, Enum.NormalId.Front, "FUNICULAR  TO THE HILLSIDE VILLAS", C.GOLD, Enum.Font.GothamMedium)
	PB.doorA(m, "VaultDoor", "x", IZ0 - 0.3, -20, -14, y, 9, -1, { double = true, glass = true, mode = "Auto", color = C.BRONZE, flush = true, frame = C.BRONZE })
	local vs = box(m, "VaultSign", -21, y + 10, IZ0 + 0.05, -13, y + 11.5, IZ0 + 0.1, C.NAVY, M.SmoothPlastic, { nc = true })
	RS.label(vs, Enum.NormalId.Back, "THE AUTO VAULT", C.GOLD, Enum.Font.GothamMedium)
	PB.doorA(m, "PoolGardenDoor", "z", IX1 + 0.3, 79.8, 84.4, y, 9, 1, { double = true, glass = true, mode = "Auto", color = C.BRONZE, flush = true, frame = C.BRONZE })
	local pgs = box(m, "PoolGardenSign", IX1 - 0.1, y + 10, 78.6, IX1 - 0.05, y + 11.5, 85.6, C.NAVY, M.SmoothPlastic, { nc = true })
	RS.label(pgs, Enum.NormalId.Left, "POOL GARDEN", C.GOLD, Enum.Font.GothamMedium)
	local lo = HK.model(m, "Lounge")
	HL.rug(lo, at(-26.4, y + 0.05, 20, "+z"), 14, 10, Color3.fromRGB(206, 196, 178), C.EMERALD)
	HL.sofa(lo, at(-26.4, y + 0.05, 25.4, "-z"), 10, C.EMERALD, C.GOLD)
	HL.coffeeTable(lo, at(-26.4, y + 0.05, 17.8, "-z"), 6, 3)
	HL.rug(lo, at(12, y + 0.05, 20, "+z"), 14, 10, Color3.fromRGB(206, 196, 178), C.NAVY)
	HL.sofa(lo, at(12, y + 0.05, 25.4, "-z"), 10, C.NAVY, C.GOLD)
	HL.coffeeTable(lo, at(12, y + 0.05, 17.8, "-z"), 6, 3)
	for x = 14, 24, 5 do HK.bookshelf(lo, at(x, y + 0.05, 34.8, "-z"), 5, 10, C.WALNUT) end
	HL.piano(lo, at(-4, y + 0.05, 20, "+z"))
	HL.chandelier(lo, g, -24, top, 21, 3.4, 4)
	HL.chandelier(lo, g, 12, top, 21, 3.4, 4)
	HK.switch(m, g, at(-18.6, y + 4.5, 40.24, "+z"), "Lobby lights")
	return m
end

------------------------------------------------------------------ floor 3: gym + library; floor 4: cinema + games
function RR.floor3(R)
	local n, y = 3, LV[3]
	local h = ceilY(n) - y
	RR.liftLobby(R, n, { { -6, -2, 8.2, -1, { double = true, glass = true, color = C.BRONZE } } }, { { -6, -2, 8.2, 1, { double = true, color = C.WALNUT } } })
	local gm = HK.model(R, "Gym")
	local g = "RS_Gym"
	box(gm, "GymFloor", IX0, y, IZ0, IX1, y + 0.05, 35.5, Color3.fromRGB(54, 54, 58), M.Rubber)
	for i, x in ipairs({ -33.6, -26.8, -20.0, -13.2 }) do
		local t = HK.model(gm, "Treadmill")
		box(t, "TreadBase", x - 1.4, y + 0.05, 7, x + 1.4, y + 1, 14, C.DARK, M.Metal)
		box(t, "TreadBelt", x - 1.1, y + 1, 7.5, x + 1.1, y + 1.1, 13.5, Color3.fromRGB(30, 30, 32), M.Rubber, { nc = true })
		box(t, "TreadPost", x - 1.4, y + 1, 13.3, x - 1.1, y + 5.2, 13.7, Color3.fromRGB(180, 180, 186), M.Metal)
		box(t, "TreadPost", x + 1.1, y + 1, 13.3, x + 1.4, y + 5.2, 13.7, Color3.fromRGB(180, 180, 186), M.Metal)
		box(t, "TreadConsole", x - 1.4, y + 5.2, 12.9, x + 1.4, y + 6, 13.9, Color3.fromRGB(30, 30, 34), M.SmoothPlastic)
	end
	PB.mirror(gm, at(18, y + 6, 35.48, "-z"), 14, 6)
	local rack = HK.model(gm, "DumbbellRack")
	box(rack, "Rack", 10, y + 0.05, 33, IX1, y + 2.6, 35.5, C.DARK, M.Metal)
	for x = 10.8, 25.2, 1.6 do HL.vcyl(rack, "Dumbbell", 0.6, 0.5, CFrame.new(x, y + 2.6, 34.2), Color3.fromRGB(80, 80, 86), M.Metal, { nc = true }) end
	for _, x in ipairs({ 6, 14, 22 }) do box(gm, "YogaMat", x - 1.5, y + 0.05, 14, x + 1.5, y + 0.12, 20, Color3.fromRGB(70, 140, 150), M.Fabric, { nc = true }) end
	HL.bench(gm, at(-8, y + 0.05, 24, "+x"), 6, C.DARK)
	for _, q in ipairs({ { -24, 14 }, { 0, 14 }, { 16, 24 }, { -24, 28 } }) do HK.ceilingLight(gm, g, q[1], ceilY(n), q[2], 16) end
	HK.switch(gm, g, at(-7, y + 4.5, 35.44, "-z"), "Gym lights")
	local lb = HK.model(R, "Library")
	g = "RS_Library"
	box(lb, "LibFloor", IX0, y, 56.5, IX1, y + 0.05, IZ1, Color3.fromRGB(120, 84, 56), M.WoodPlanks)
	for x = -32.5, -12.5, 5 do HK.bookshelf(lb, at(x, y + 0.05, 57.2, "+z"), 5, 10, C.WALNUT) end
	for x = 2, 7, 5 do HK.bookshelf(lb, at(x, y + 0.05, 57.2, "+z"), 5, 10, C.WALNUT) end
	HK.fireplace(lb, at(21.5, y + 0.05, 56.6, "+z"), 8, g)
	HL.rug(lb, at(19, y + 0.05, 66, "+z"), 14, 10, Color3.fromRGB(150, 40, 46), C.GOLD)
	HL.armchair(lb, at(12.9, y + 0.05, 66, "+x"), Color3.fromRGB(110, 60, 40), C.GOLD)
	HL.armchair(lb, at(25.1, y + 0.05, 66, "-x"), Color3.fromRGB(110, 60, 40), C.GOLD)
	HL.sofa(lb, at(-20, y + 0.05, 78, "-z"), 10, Color3.fromRGB(110, 60, 40), C.GOLD)
	HL.coffeeTable(lb, at(-20, y + 0.05, 70.4, "-z"), 6, 3)
	HK.desk(lb, at(-4, y + 0.05, 83.7, "-z"), 6, C.WALNUT)
	for _, q in ipairs({ { -20, 72 }, { 0, 72 }, { 19, 74 } }) do HL.chandelier(lb, g, q[1], ceilY(n), q[2], 2.6, 2.4) end
	HK.switch(lb, g, at(-7, y + 4.5, 56.56, "+z"), "Library lights")
end
function RR.floor4(R)
	local n, y = 4, LV[4]
	RR.liftLobby(R, n, { { -6, -2, 8.2, -1, { double = true, color = C.WALNUT } } }, { { -6, -2, 8.2, 1, { double = true, color = C.WALNUT } } })
	local cn = HK.model(R, "Cinema")
	local g = "RS_Cinema"
	box(cn, "CinemaCarpet", IX0, y, IZ0, IX1, y + 0.05, 35.5, Color3.fromRGB(70, 24, 34), M.Fabric)
	local scr = box(cn, "CinemaScreen", -30, y + 2.5, 35.3, 6, y + 12, 35.45, Color3.fromRGB(16, 16, 20), M.SmoothPlastic)
	scr:SetAttribute("Group", g)
	box(cn, "ScreenFrame", -30.4, y + 2.1, 35.2, 6.4, y + 12.4, 35.3, Color3.fromRGB(20, 20, 22), M.Fabric)
	for _, z in ipairs({ 14, 23.4 }) do
		for x = -20.6, -6.6, 2.8 do HL.recliner(cn, at(x, y + 0.05, z, "+z"), Color3.fromRGB(120, 30, 40)) end
	end
	for x = -34.4, 26.4, 6 do HL.curtain(cn, at(x + 3, y + 0.05, 7.12, "+z"), 6, 14, Color3.fromRGB(90, 30, 40)) end
	for _, q in ipairs({ { -24, 20 }, { -8, 20 }, { 16, 20 } }) do HK.ceilingLight(cn, g, q[1], ceilY(n), q[2], 14, Color3.fromRGB(255, 190, 150)) end
	HK.switch(cn, g, at(-1, y + 4.5, 35.44, "-z"), "Cinema lights")
	local gr = HK.model(R, "GamesRoom")
	g = "RS_Games"
	box(gr, "GamesFloor", IX0, y, 56.5, IX1, y + 0.05, IZ1, Color3.fromRGB(46, 60, 84), M.Fabric)
	PB.billiards(gr, at(-20, y + 0.05, 72, "+z"))
	for i, x in ipairs({ 8, 11.2, 14.4, 17.6 }) do
		local a = HK.model(gr, "Arcade")
		box(a, "ArcadeBody", x - 1.6, y + 0.05, 56.5, x + 1.6, y + 7, 59, Color3.fromRGB(30, 30, 40), M.SmoothPlastic)
		box(a, "ArcadeScreen", x - 1.2, y + 4, 59, x + 1.2, y + 6, 59.05, Color3.fromRGB(80 + i * 30, 120, 255 - i * 30), M.Neon)
		box(a, "ArcadeControls", x - 1.4, y + 3, 59, x + 1.4, y + 3.6, 60.2, Color3.fromRGB(200, 40, 40), M.SmoothPlastic)
	end
	HL.sofa(gr, at(16, y + 0.05, 83.1, "-z"), 10, C.NAVY, C.GOLD)
	HL.coffeeTable(gr, at(16, y + 0.05, 75.5, "-z"), 6, 3)
	for _, q in ipairs({ { -20, 72 }, { 0, 72 }, { 16, 72 } }) do HK.ceilingLight(gr, g, q[1], ceilY(n), q[2], 16) end
	HK.switch(gr, g, at(-7, y + 4.5, 56.56, "+z"), "Lights")
end

------------------------------------------------------------------ floor 11: the pool club + changing rooms
function RR.floor11(R)
	local n, y = 11, LV[11]
	local h = ceilY(n) - y
	RR.liftLobby(R, n, { { -6, -2, 8.2, -1, { double = true, glass = true, color = C.BRONZE } } }, { { -10, -6, 8.2, 1, { color = C.WALNUT } }, { 2, 6, 8.2, 1, { color = C.WALNUT } } })
	local pc = HK.model(R, "PoolClub")
	local g = "RS_PoolClub"
	box(pc, "ClubFloor", IX0, y, IZ0, IX1, y + 0.05, 35.5, Color3.fromRGB(226, 222, 212), M.Limestone)
	PB.doorA(pc, "BridgeDoor", "x", IZ0 - 0.3, -19, -13, y, 9, -1, { double = true, glass = true, mode = "Auto", color = C.BRONZE, flush = true, frame = C.BRONZE })
	local bs = box(pc, "BridgeSign", -20, y + 9.6, IZ0 + 0.05, -12, y + 11, IZ0 + 0.1, C.NAVY, M.SmoothPlastic, { nc = true })
	RS.label(bs, Enum.NormalId.Back, "SKY POOL", C.GOLD, Enum.Font.GothamMedium)
	box(pc, "ClubBar", 11.5, y, 31.5, 26.5, y + 3.8, 35.5, C.WALNUT, M.Wood)
	box(pc, "ClubBarTop", 11.3, y + 3.8, 31.3, 26.7, y + 4.05, 35.5, C.MARBLE, M.Marble)
	for _, x in ipairs({ 13.5, 19.7, 25.9 }) do HL.barStool(pc, at(x, y, 30.5, "+z"), C.NAVY) end
	box(pc, "TowelDesk", IX0, y, 31.5, -27, y + 3.6, 35.5, C.OAK, M.Wood)
	for x = -34.4, -27.6, 1.4 do box(pc, "Towel", x - 0.6, y + 3.6, 32.4, x + 0.6, y + 4.2, 34.6, C.WHITE, M.Fabric, { nc = true }) end
	for _, x in ipairs({ 1, 7.8, 14.6, 21.4 }) do HL.lounger(pc, at(x, y + 0.05, 10.2, "+z"), C.WHITE) end
	HL.rug(pc, at(-26, y + 0.05, 18, "+z"), 12, 9, Color3.fromRGB(214, 204, 186), C.NAVY)
	HL.sofa(pc, at(-26, y + 0.05, 23.4, "-z"), 9, C.WHITE, C.NAVY)
	HL.coffeeTable(pc, at(-26, y + 0.05, 15.8, "-z"), 5, 3)
	for _, q in ipairs({ { -24, 18 }, { -6, 22 }, { 12, 18 }, { 20, 26 } }) do HK.ceilingLight(pc, g, q[1], ceilY(n), q[2], 16) end
	HK.switch(pc, g, at(-7, y + 4.5, 35.44, "-z"), "Lights")
	local ch = HK.model(R, "ChangingRooms")
	box(ch, "ChangingFloor", IX0, y, 56.5, IX1, y + 0.05, IZ1, C.TILE, M.Marble)
	W(ch, { name = "Partition", axis = "z", line = -4, a = 56.5, b = IZ1, y0 = y, h = h, floor = y })
	for i, r in ipairs({ { IX0, -4.5, "Men" }, { -3.5, IX1, "Women" } }) do
		local g2 = "RS_Changing" .. r[3]
		local cx = (r[1] + r[2]) / 2
		if i == 1 then PB.lockers(ch, at(-28, y + 0.05, 57.3, "+z"), 14, C.NAVY) else PB.lockers(ch, at(19.5, y + 0.05, 57.2, "+z"), 14, C.BLUSH) end
		HL.bench(ch, at(i == 1 and r[1] + 9 or 17.9, y + 0.05, 64, "+z"), 10, C.OAK)
		for k = 0, 2 do HL.shower(ch, at(r[2] - 2.5 - k * 5.1, y + 0.05, 82.5, "-z"), 5, g2) end
		if i == 1 then HL.vanity(ch, at(-5.6, y + 0.05, 75, "-x"), 6, g2, true, C.WALNUT) else HL.vanity(ch, at(-2.4, y + 0.05, 75, "+x"), 6, g2, true, C.WALNUT) end
		box(ch, "RoomSign", r[1] + 2, y + 9, 56.44, r[1] + 8, y + 10.4, 56.5, C.NAVY, M.SmoothPlastic, { nc = true })
		HK.ceilingLight(ch, g2, cx, ceilY(n), 66, 16)
		HK.ceilingLight(ch, g2, cx, ceilY(n), 78, 16)
		HK.switch(ch, g2, at(r[1] + 0.56, y + 4.5, 60, "+x"), "Lights")
	end
end

------------------------------------------------------------------ floor 18: the sky lounge
function RR.floor18(R)
	local n, y = 18, LV[18]
	RR.liftLobby(R, n, nil, nil, { openS = { { -12, 4, 10 } }, openN = { { -12, 4, 10 } } })
	local sl = HK.model(R, "SkyLounge")
	local g = "RS_SkyLounge"
	box(sl, "LoungeFloor", IX0, y, IZ0, IX1, y + 0.05, 35.5, Color3.fromRGB(60, 46, 38), M.WoodPlanks)
	box(sl, "LoungeFloor", IX0, y, 56.5, IX1, y + 0.05, IZ1, Color3.fromRGB(60, 46, 38), M.WoodPlanks)
	for _, x in ipairs({ -24, 12 }) do
		HL.rug(sl, at(x, y + 0.05, 17, "+z"), 14, 10, Color3.fromRGB(196, 184, 160), C.NAVY)
		HL.sofa(sl, at(x, y + 0.05, 23, "-z"), 10, C.NAVY, C.GOLD)
		HL.coffeeTable(sl, at(x, y + 0.05, 15.4, "-z"), 6, 3)
		HL.chandelier(sl, g, x, ceilY(n), 18, 3.2, 3)
	end
	HL.piano(sl, at(-4, y + 0.05, 18.1, "+z"))
	box(sl, "SkyBar", -10, y, 77, 8, y + 3.8, 80, C.WALNUT, M.Wood)
	box(sl, "SkyBarTop", -10.2, y + 3.8, 76.8, 8.2, y + 4.05, 80.2, C.MARBLED, M.Marble)
	for _, x in ipairs({ -7.5, -2, 3.5 }) do HL.barStool(sl, at(x, y, 76, "+z"), C.EMERALD) end
	for _, x in ipairs({ -26, 18 }) do
		HL.sofa(sl, at(x, y + 0.05, 83.1, "-z"), 9, C.EMERALD, C.GOLD)
		HL.coffeeTable(sl, at(x, y + 0.05, 75.5, "-z"), 5, 3)
	end
	for _, q in ipairs({ { -1, 70 }, { -24, 72 }, { 18, 72 } }) do HL.chandelier(sl, g, q[1], ceilY(n), q[2], 2.6, 2.4) end
	HK.switch(sl, g, at(-13, y + 4.5, 35.44, "-z"), "Lights")
end

------------------------------------------------------------------ floors 19-20: the penthouse
function RR.penthouse(R)
	local y, y2 = LV[19], LV[20]
	local m = HK.model(R, "Penthouse")
	local g = "RS_Penthouse"
	local h19 = ceilY(19) - y
	RR.liftLobby(R, 19, nil, { { -6, -2, 8.2, 1, { double = true, color = C.WALNUT } } }, { openS = { { -10, 6, 12 } } })
	box(m, "PHFloor", IX0, y, IZ0, IX1, y + 0.05, 35.5, Color3.fromRGB(236, 232, 224), M.Marble)
	HL.rug(m, at(-24, y + 0.05, 17, "+z"), 16, 11, Color3.fromRGB(196, 184, 160), C.NAVY)
	HL.sofa(m, at(-24, y + 0.05, 24.1, "-z"), 12, C.WHITE, C.NAVY)
	HL.coffeeTable(m, at(-24, y + 0.05, 16, "-z"), 6, 3)
	HL.armchair(m, at(-14.3, y + 0.05, 16, "-x"), C.BLUSH, C.GOLD)
	HL.chandelier(m, g, -24, LV[21] - 1.06, 18, 4.6, 6)
	local st = HK.model(m, "PHStair")
	local rise = (y2 - y) / 14
	for j = 1, 14 do box(st, "Step", -34.4 + (j - 1) * 1.6, y + (j - 1) * rise, 30.5, -34.4 + j * 1.6, y + j * rise, 35.5, C.MARBLE, M.Marble) end
	do
		local a0, a1 = V(-34.4, y + 3.6, 30.4), V(-12, y2 + 3.6, 30.4)
		local len = (a1 - a0).Magnitude
		P(st, "PHStairRail", V(0.3, 0.3, len), CFrame.lookAt((a0 + a1) / 2, a1), C.BRONZE, M.Metal)
		P(st, "PHStairGlass", V(0.15, 3.2, len), CFrame.lookAt((a0 + a1) / 2 - V(0, 1.7, 0), a1 - V(0, 1.7, 0)), C.GLASS, M.Glass, { t = 0.5 })
	end
	HL.kitchen(m, at(21.8, y + 0.05, 34.3, "-z"), 10, C.WHITE, C.MARBLED, g)
	local isl = HL.island(m, at(18.3, y + 0.05, 22, "+z"), 8, 3, C.WALNUT, C.MARBLE)
	for _, c in ipairs(m:GetDescendants()) do if c.Name:find("Stool") and c:IsDescendantOf(m) and c.Parent and c.Parent.Name ~= "Penthouse" then end end
	for _, c in ipairs(m:GetChildren()) do if c:IsA("Model") and c.Name == "Island" then for _, d in ipairs(c:GetChildren()) do if d.Name:find("Stool") then d:Destroy() end end end end
	HL.piano(m, at(2, y + 0.05, 18.1, "+z"))
	for _, q in ipairs({ { 0, 14 }, { 12, 26 }, { 20, 26 } }) do HK.ceilingLight(m, g, q[1], ceilY(19), q[2], 16) end
	local ms = HK.model(m, "MasterSuite")
	box(ms, "MSFloor", IX0, y, 56.5, IX1, y + 0.05, IZ1, Color3.fromRGB(150, 110, 76), M.WoodPlanks)
	W(ms, { name = "Partition", axis = "z", line = 8, a = 56.5, b = IZ1, y0 = y, h = h19, floor = y, doors = { { 64, 68, 8.2, 1, { color = C.WALNUT } } }, doorName = "MSBathDoor" })
	HL.bed(ms, at(-22, y + 0.05, 79.7, "-z"), 7, 9, C.WALNUT, C.WHITE, C.NAVY, true)
	HL.nightstand(ms, at(-26.7, y + 0.05, 84.1, "-z"), C.WALNUT, g)
	HL.nightstand(ms, at(-17.3, y + 0.05, 84.1, "-z"), C.WALNUT, g)
	HL.wardrobe(ms, at(-31, y + 0.05, 57.6, "+z"), 8, 9, C.WALNUT)
	HL.sofa(ms, at(-18, y + 0.05, 58.4, "+z"), 8, C.BLUSH, C.GOLD)
	HL.bathtub(ms, at(21.9, y + 0.05, 82.9, "+x"), 9, 3.6, g)
	HL.vanity(ms, at(25.9, y + 0.05, 64, "-x"), 7, g, true, C.WALNUT)
	HL.shower(ms, at(11, y + 0.05, 59, "+z"), 5, g)
	PB.wallToilet(ms, at(IX1, y + 0.05, 68.3, "-x"))
	for _, q in ipairs({ { -22, 70 }, { -6, 70 }, { 18, 70 } }) do HK.ceilingLight(ms, g, q[1], ceilY(19), q[2], 16) end
	RR.liftLobby(R, 20, nil, { { -6, -2, 8.2, 1, { double = true, color = C.WALNUT } } }, { openS = { { -10, 6, 12 } } })
	local gal = HK.model(m, "Gallery")
	box(gal, "GalleryFloor", -12, y2, IZ0, IX1, y2 + 0.05, 35.5, Color3.fromRGB(120, 84, 56), M.WoodPlanks)
	box(gal, "GalleryRailGlass", -12.15, y2, IZ0, -11.85, y2 + 4, 30.4, C.GLASS, M.Glass, { t = 0.5 })
	box(gal, "GalleryRailTop", -12.25, y2 + 4, IZ0, -11.75, y2 + 4.25, 30.4, C.BRONZE, M.Metal)
	for x = 11, 21, 5 do HK.bookshelf(gal, at(x, y2 + 0.05, 34.9, "-z"), 5, 10, C.WALNUT) end
	HK.desk(gal, at(14, y2 + 0.05, 8.3, "+z"), 7, C.WALNUT)
	HL.armchair(gal, at(-5, y2 + 0.05, 14, "+z"), C.NAVY, C.GOLD)
	HL.armchair(gal, at(3, y2 + 0.05, 14, "+z"), C.NAVY, C.GOLD)
	for _, q in ipairs({ { 0, 20 }, { 14, 20 } }) do HK.ceilingLight(gal, g, q[1], ceilY(20), q[2], 16) end
	local bd = HK.model(m, "Bedrooms")
	box(bd, "BRFloor", IX0, y2, 56.5, IX1, y2 + 0.05, IZ1, Color3.fromRGB(150, 110, 76), M.WoodPlanks)
	local h20 = ceilY(20) - y2
	W(bd, { name = "Partition", axis = "z", line = -12, a = 66, b = IZ1, y0 = y2, h = h20, floor = y2 })
	W(bd, { name = "Partition", axis = "z", line = 8, a = 66, b = IZ1, y0 = y2, h = h20, floor = y2 })
	W(bd, { name = "Partition", axis = "x", line = 66, a = -12, b = 8, y0 = y2, h = h20, floor = y2, doors = { { -4, 0, 8.2, 1, { color = C.WALNUT } } }, doorName = "BathDoor" })
	W(bd, { name = "Partition", axis = "z", line = -12, a = 56.5, b = 66, y0 = y2, h = h20, floor = y2, doors = { { 58.5, 62.5, 8.2, -1, { color = C.WALNUT } } }, doorName = "Bed1Door" })
	W(bd, { name = "Partition", axis = "z", line = 8, a = 56.5, b = 66, y0 = y2, h = h20, floor = y2, doors = { { 58.5, 62.5, 8.2, 1, { color = C.WALNUT } } }, doorName = "Bed2Door" })
	HL.bed(bd, at(-31.7, y2 + 0.05, 80.25, "-z"), 6, 8, C.WALNUT, C.WHITE, C.EMERALD)
	HL.wardrobe(bd, at(-13.6, y2 + 0.05, 81.5, "-x"), 7, 9, C.WALNUT)
	HL.bed(bd, at(23.7, y2 + 0.05, 80.25, "-z"), 6, 8, C.WALNUT, C.WHITE, C.BLUSH)
	HL.wardrobe(bd, at(9.6, y2 + 0.05, 81.5, "+x"), 7, 9, C.WALNUT)
	HL.bathtub(bd, at(-2, y2 + 0.05, 83, "+x"), 8, 3.4, g)
	HL.vanity(bd, at(-10.9, y2 + 0.05, 74, "+x"), 6, g, true, C.WALNUT)
	PB.wallToilet(bd, at(7.5, y2 + 0.05, 74, "-x"))
	for _, q in ipairs({ { -24, 72 }, { -2, 75 }, { 18, 72 } }) do HK.ceilingLight(bd, g, q[1], ceilY(20), q[2], 16) end
	HK.switch(m, g, at(10.56, y + 4.5, 42, "-x"), "Lights")
	return m
end

------------------------------------------------------------------ the roof: sky garden + helipad
function RR.roof(R)
	local y = LV[21]
	local m = HK.model(R, "SkyGarden")
	box(m, "RoofDeck", IX0, y, IZ0, IX1, y + 0.05, IZ1, Color3.fromRGB(200, 190, 172), M.Limestone)
	local hp = HK.model(m, "Helipad")
	box(hp, "PadDeck", -30, y + 0.05, 9, 6, y + 0.4, 33, Color3.fromRGB(70, 74, 80), M.Concrete)
	P(hp, "PadRing", V(0.1, 22, 22), CFrame.new(-12, y + 0.42, 21) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(240, 200, 40), M.SmoothPlastic, { nc = true, shape = Enum.PartType.Cylinder })
	P(hp, "PadInner", V(0.12, 20, 20), CFrame.new(-12, y + 0.43, 21) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(70, 74, 80), M.Concrete, { nc = true, shape = Enum.PartType.Cylinder })
	box(hp, "PadH", -16, y + 0.4, 19.5, -8, y + 0.47, 22.5, C.WHITE, M.SmoothPlastic, { nc = true })
	box(hp, "PadH", -16, y + 0.4, 15, -14, y + 0.47, 27, C.WHITE, M.SmoothPlastic, { nc = true })
	box(hp, "PadH", -10, y + 0.4, 15, -8, y + 0.47, 27, C.WHITE, M.SmoothPlastic, { nc = true })
	for _, q in ipairs({ { -30, 9 }, { 6, 9 }, { -30, 33 }, { 6, 33 } }) do box(hp, "PadLight", q[1] - 0.4, y + 0.4, q[2] - 0.4, q[1] + 0.4, y + 0.8, q[2] + 0.4, Color3.fromRGB(80, 200, 120), M.Neon) end
	local gd = HK.model(m, "Garden")
	local rng = Random.new(4646)
	for _, q in ipairs({ { -32, 62.6 }, { -32, 82 }, { -14, 82 }, { 2, 82 }, { 24, 82 }, { 24, 63 } }) do
		box(gd, "Planter", q[1] - 3, y + 0.05, q[2] - 3, q[1] + 3, y + 2.5, q[2] + 3, C.STONE, M.Limestone)
		box(gd, "PlanterSoil", q[1] - 2.7, y + 2.5, q[2] - 2.7, q[1] + 2.7, y + 2.6, q[2] + 2.7, Color3.fromRGB(70, 50, 36), M.Ground, { nc = true })
		HL.vcyl(gd, "TreeTrunk", 6, 0.8, CFrame.new(q[1], y + 2.6, q[2]), Color3.fromRGB(110, 86, 60), M.Wood)
		P(gd, "TreeCrown", V(7, 7, 7), CFrame.new(q[1], y + 10.6 + rng:NextNumber(), q[2]), C.HEDGE, M.Grass, { shape = Enum.PartType.Ball })
	end
	box(gd, "Hedge", IX0, y + 0.05, 40, -33, y + 3, 56, C.HEDGE, M.Grass)
	local pg = HK.model(gd, "Pergola")
	for _, q in ipairs({ { -24, 60 }, { -6, 60 }, { -24, 72 }, { -6, 72 } }) do box(pg, "PergolaPost", q[1] - 0.4, y + 0.05, q[2] - 0.4, q[1] + 0.4, y + 9, q[2] + 0.4, C.WHITE, M.Wood) end
	for x = -24, -6, 3 do box(pg, "PergolaSlat", x - 0.2, y + 9, 59.4, x + 0.2, y + 9.6, 72.6, C.WHITE, M.Wood) end
	HL.sofa(pg, at(-15, y + 0.05, 71, "-z"), 10, C.WHITE, C.NAVY)
	HL.coffeeTable(pg, at(-15, y + 0.05, 63.4, "-z"), 6, 3)
	for _, x in ipairs({ 0, 8 }) do HL.lounger(gd, at(x, y + 0.05, 66, "-z"), C.WHITE) end
	return m
end

------------------------------------------------------------------ all floors
RR.ACCENTS = { Color3.fromRGB(26, 38, 64), Color3.fromRGB(24, 84, 64), Color3.fromRGB(120, 60, 50), Color3.fromRGB(90, 96, 104) }
function RR.rooms(house)
	local R = HK.model(house, "Rooms")
	RR.lobby(R); task.wait()
	RR.floor3(R); task.wait()
	RR.floor4(R); task.wait()
	for n = 5, 10 do
		local doorS = { { -10, -6, 8.2, -1, { color = C.WALNUT } }, { -2, 2, 8.2, -1, { color = C.WALNUT } } }
		local doorN = { { -10, -6, 8.2, 1, { color = C.WALNUT } }, { -2, 2, 8.2, 1, { color = C.WALNUT } } }
		RR.liftLobby(R, n, doorS, doorN)
		local y, h = LV[n], ceilY(n) - LV[n]
		local pm = HK.model(R, "PartyWalls_" .. n)
		W(pm, { name = "PartyWall", axis = "z", line = -4, a = IZ0, b = 35.5, y0 = y, h = h, floor = y })
		W(pm, { name = "PartyWall", axis = "z", line = -4, a = 56.5, b = IZ1, y0 = y, h = h, floor = y })
		local A = RR.ACCENTS
		RR.aptTypical(R, n, "SW", IX0, -4, IZ0, 35.5, false, false, A[(n % 4) + 1])
		RR.aptTypical(R, n, "SE", -4, IX1, IZ0, 35.5, true, false, A[((n + 1) % 4) + 1])
		RR.aptTypical(R, n, "NW", IX0, -4, 56.5, IZ1, false, true, A[((n + 2) % 4) + 1])
		RR.aptTypical(R, n, "NE", -4, IX1, 56.5, IZ1, true, true, A[((n + 3) % 4) + 1])
		task.wait()
	end
	RR.floor11(R); task.wait()
	for n = 12, 17 do
		RR.liftLobby(R, n, { { -6, -2, 8.2, -1, { double = true, color = C.WALNUT } } }, { { -6, -2, 8.2, 1, { double = true, color = C.WALNUT } } })
		local A = RR.ACCENTS
		RR.aptGrand(R, n, "S", IX0, IX1, IZ0, 35.5, false, false, A[(n % 4) + 1])
		RR.aptGrand(R, n, "N", IX0, IX1, 56.5, IZ1, false, true, A[((n + 2) % 4) + 1])
		task.wait()
	end
	RR.floor18(R); task.wait()
	RR.penthouse(R); task.wait()
	RR.roof(R)
	for _, tb in ipairs(R:GetDescendants()) do
		if tb:IsA("Model") and tb.Name == "Bathtub" then
			local cf, sz = tb:GetBoundingBox()
			local low = cf.Position.Y - sz.Y / 2
			local wv = P(tb, "BathWater", V(math.max(sz.X - 1.4, 0.5), 2.2, math.max(sz.Z - 1.4, 0.5)), cf * CFrame.new(0, 0, 0) - V(0, cf.Position.Y - (low + 1.7), 0), Color3.fromRGB(150, 205, 225), M.Glass, { t = 0.35 })
		end
	end
	return R
end
return RR
