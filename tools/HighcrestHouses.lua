-- HighcrestHouses (HH): builds the Highcrest houses with DevTools.HighcrestKit (HK) + DevTools.HighcrestLux (HL).
-- Each house goes in workspace.Highcrest.Houses.<Name>. Rebuild one: HH.init(HK, HL); HH.build("GlassCrown").
-- v2 (2026-11-14, creator 08:38): grand detailed furniture, lots of room round the stairs, the estate gate at the
-- bottom of the hill (the crest road above the hotel-suites turn is the private drive), a motor court (kept clear
-- for cars), a 12-wide staircase up to a bigger front door under a canopy.
local HH = {}
local V = Vector3.new
local M = Enum.Material
local CS = game:GetService("CollectionService")
local HK, HL
function HH.init(hk, hl) HK = hk; HL = hl; HL.init(HK) end

local function root(name)
	local hc = workspace:FindFirstChild("Highcrest") or Instance.new("Folder")
	hc.Name = "Highcrest"; hc.Parent = workspace
	local hs = hc:FindFirstChild("Houses") or Instance.new("Folder")
	hs.Name = "Houses"; hs.Parent = hc
	local old = hs:FindFirstChild(name)
	if old then old:Destroy() end
	local m = Instance.new("Model"); m.Name = name
	m.Parent = hs
	return m
end
-- slab with rectangular holes ({x0,x1,z0,z1}): cut into strips
local function slab(parent, name, x0, x1, z0, z1, y0, y1, holes, color, mat)
	local xs = { x0, x1 }
	for _, h in ipairs(holes or {}) do table.insert(xs, math.clamp(h[1], x0, x1)); table.insert(xs, math.clamp(h[2], x0, x1)) end
	table.sort(xs)
	for i = 1, #xs - 1 do
		local a, b = xs[i], xs[i + 1]
		if b - a > 0.01 then
			local mid = (a + b) / 2
			local zs = {}
			for _, h in ipairs(holes or {}) do if h[1] < mid and h[2] > mid then table.insert(zs, { h[3], h[4] }) end end
			table.sort(zs, function(p, q) return p[1] < q[1] end)
			local cur = z0
			for _, iv in ipairs(zs) do
				if iv[1] > cur + 0.01 then HK.box(parent, name, a, y0, cur, b, y1, math.min(iv[1], z1), color, mat) end
				cur = math.max(cur, iv[2])
			end
			if z1 > cur + 0.01 then HK.box(parent, name, a, y0, cur, b, y1, z1, color, mat) end
		end
	end
end
-- glass balustrade from (x0,z0) to (x1,z1) standing on y
local function rail(parent, x0, z0, x1, z1, y)
	local a, b = V(x0, y, z0), V(x1, y, z1)
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt(a, b)
	HK.P(parent, "RailGlass", V(0.2, 3.4, len), cf * CFrame.new(0, 1.8, -len / 2), HK.C.Glass, M.Glass, { t = 0.6 })
	HK.P(parent, "RailTop", V(0.35, 0.25, len + 0.2), cf * CFrame.new(0, 3.6, -len / 2), HK.C.Dark, M.Metal)
end
-- ceiling lights in a grid; 'avoid' = holes in the ceiling / chandelier spots ({x0,x1,z0,z1}): no light there
local function lightGrid(parent, group, x0, x1, z0, z1, yCeil, step, avoid)
	step = step or 12
	local nx, nz = math.max(1, math.floor((x1 - x0) / step + 0.5)), math.max(1, math.floor((z1 - z0) / step + 0.5))
	for i = 1, nx do for k = 1, nz do
		local x, z = x0 + (i - 0.5) * (x1 - x0) / nx, z0 + (k - 0.5) * (z1 - z0) / nz
		local skip = false
		for _, a in ipairs(avoid or {}) do
			if x > a[1] - 1.4 and x < a[2] + 1.4 and z > a[3] - 1.4 and z < a[4] + 1.4 then skip = true end
		end
		if not skip then HK.ceilingLight(parent, group, x, yCeil, z, 20) end
	end end
end
HH.slab, HH.rail, HH.lightGrid = slab, rail, lightGrid
local function at(x, y, z, dx, dz) return CFrame.lookAt(V(x, y, z), V(x + dx, y, z + dz)) end
HH.at = at
local function handrail(parent, x0, y0, z0, x1, y1, z1, wallSide)
	local a, b = V(x0, y0, z0), V(x1, y1, z1)
	local len = (b - a).Magnitude
	HK.P(parent, "Handrail", V(0.25, 0.25, len), CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2), HK.C.Dark, M.Metal)
	for t = 0.1, 0.95, 0.28 do
		local p = a:Lerp(b, t)
		HK.P(parent, "HandrailBracket", V(0.35, 0.15, 0.15), CFrame.new(p.X + wallSide * 0.2, p.Y - 0.12, p.Z), HK.C.Dark, M.Metal)
	end
end

---------------------------------------------------------------------------------------------- THE GLASS CROWN
-- top of the high hill. Levels: garage 85.8 (the crest road's turning circle = the motor court), main 98.8,
-- top 111.8, roof 123.8.
local GC = { Yg = 85.8, Ym = 98.8, Yt = 111.8, Yr = 123.8 }
HH.GC = GC
local CREAM = Color3.fromRGB(236, 228, 212)
local TAUPE = Color3.fromRGB(150, 132, 112)
local DARKWOOD = Color3.fromRGB(86, 60, 42)
local VELVET = Color3.fromRGB(120, 24, 36)

function GC.garage(house)
	local Yg, Ym = GC.Yg, GC.Ym
	local f = HK.model(house, "GarageLevel")
	local C = HK.C
	local dark = Color3.fromRGB(52, 52, 56)
	local fl = HK.box(f, "Floor", 1522, Yg - 1, 356, 1612, Yg, 452, dark, M.SmoothPlastic); fl.Reflectance = 0.12
	local H = Ym - 1 - Yg
	HK.wall(f, "Wall", 1522, 356, 1522, 452, Yg, H, 1, C.Concrete, M.Concrete)
	HK.wall(f, "Wall", 1522, 356, 1612, 356, Yg, H, 1, C.Concrete, M.Concrete)
	HK.wall(f, "Wall", 1522, 452, 1612, 452, Yg, H, 1, C.Concrete, M.Concrete)
	HK.wall(f, "Wall", 1612, 356, 1612, 452, Yg, H, 1, C.Concrete, M.Concrete, { { 35, 53, 0, 9 }, { 54.5, 58.5, 0, 8 } })
	-- inner walls: wine cellar (north-east), gym, cinema (south-east)
	HK.wall(f, "Wall", 1580, 389, 1612, 389, Yg, H, 0.8, C.White, M.SmoothPlastic, { { 8, 13, 0, 8 } })
	HK.wall(f, "Wall", 1580, 356, 1580, 389, Yg, H, 0.8, C.White, M.SmoothPlastic)
	HK.wall(f, "Wall", 1580, 416, 1612, 416, Yg, H, 0.8, C.White, M.SmoothPlastic, { { 6, 11, 0, 8 } })
	HK.wall(f, "Wall", 1580, 416, 1580, 432, Yg, H, 0.8, C.White, M.SmoothPlastic)
	HK.wall(f, "Wall", 1580, 432, 1612, 432, Yg, H, 0.8, C.White, M.SmoothPlastic)
	HK.wall(f, "Wall", 1580, 432, 1580, 452, Yg, H, 0.8, Color3.fromRGB(40, 36, 44), M.Fabric, { { 6, 11, 0, 8 } })
	-- doors (each swing door opens into its room: side door into the garage, cellar north, gym south, cinema east)
	HK.rollDoor(f, "GarageDoor", CFrame.new(1612, Yg + 4.5, 400) * CFrame.Angles(0, math.rad(90), 0), 18, 9)
	HK.swingDoor(f, "SideDoor", V(1612, Yg, 414.5), V(0, 0, -1), 4, 8, C.Dark, M.Metal, 95, "Auto", nil, 1.3)
	HK.swingDoor(f, "CellarDoor", V(1588, Yg, 389), V(1, 0, 0), 5, 8, C.DarkWood, M.Wood, 95, "Prompt", nil, 1.1)
	HK.swingDoor(f, "GymDoor", V(1591, Yg, 416), V(-1, 0, 0), 5, 8, C.White, M.SmoothPlastic, 95, "Prompt", nil, 1.1)
	HK.swingDoor(f, "CinemaDoor", V(1580, Yg, 438), V(0, 0, 1), 5, 8, Color3.fromRGB(40, 36, 44), M.Fabric, 95, "Prompt", nil, 1.1)
	-- supercar gallery: two rows + a turntable in the middle + the car lift (north-west)
	local cars = { { 1547, 366, 0, 1, "TaurexGale" }, { 1558, 366, 0, 1, "TaurexRoadster" }, { 1569, 366, 0, 1, "Vireo" },
		{ 1528, 441, 0, -1, "Jaeger" }, { 1539, 441, 0, -1, "Stallion" }, { 1550, 441, 0, -1, "Sora" } }
	for _, c in ipairs(cars) do
		HK.displayCar(f, at(c[1], Yg, c[2], c[3], c[4]), c[5])
		HK.P(f, "BayLight", V(9, 0.12, 0.4), CFrame.new(c[1], Yg + 0.06, c[2] - c[4] * 8.8), Color3.fromRGB(255, 240, 210), M.Neon, { nc = true })
	end
	local tt = HK.model(f, "Turntable")
	local disc = HK.P(tt, "Disc", V(0.6, 22, 22), CFrame.new(1553, Yg + 0.3, 404) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(30, 30, 34), M.Metal, { shape = Enum.PartType.Cylinder, refl = 0.2 })
	HK.P(tt, "Ring", V(0.62, 22.4, 22.4), disc.CFrame * CFrame.new(-0.02, 0, 0), Color3.fromRGB(255, 240, 210), M.Neon, { shape = Enum.PartType.Cylinder, nc = true })
	HK.displayCar(tt, at(1553, Yg + 0.6, 404, 1, 0.3), "TaurexSpectre")
	tt.PrimaryPart = disc
	CS:AddTag(tt, "HC_Turntable")
	local lift = HK.model(f, "CarLift")
	-- (platform 0.03 proud of the garage floor, so the two surfaces don't flicker)
	local plat = HK.box(lift, "Platform", 1524, Yg - 0.97, 358, 1538, Yg + 0.03, 380, Color3.fromRGB(60, 60, 64), M.DiamondPlate)
	for _, x in ipairs({ 1524.3, 1537.7 }) do HK.box(lift, "Stripe", x - 0.25, Yg + 0.03, 358, x + 0.25, Yg + 0.08, 380, Color3.fromRGB(240, 190, 40), M.SmoothPlastic, { nc = true }) end
	HK.displayCar(lift, at(1531, Yg, 369, 0, 1), "Dune")
	lift.PrimaryPart = plat
	lift:SetAttribute("Rise", Ym - Yg)
	CS:AddTag(lift, "HC_Lift")
	for _, p in ipairs({ { 1523.3, 357 }, { 1538.7, 357 }, { 1523.3, 381 }, { 1538.7, 381 } }) do
		HK.box(f, "LiftPost", p[1] - 0.35, Yg, p[2] - 0.35, p[1] + 0.35, Ym - 1, p[2] + 0.35, Color3.fromRGB(240, 190, 40), M.Metal)
	end
	-- stairs up to the main floor: 10 wide, 12 clear at the bottom (south) and an open hall at the top
	HK.stairs(f, "Stairs", V(1565, Yg, 440), V(0, 0, -1), 10, Ym - Yg, C.White, M.Marble, true)
	local holes = { { 1524, 1538, 358, 380 }, { 1560, 1570, 419.2, 440 } }
	slab(f, "Ceiling", 1522, 1612, 356, 452, Ym - 1.15, Ym - 1, holes, Color3.fromRGB(236, 236, 232), M.SmoothPlastic)
	lightGrid(f, "GC_Gallery", 1524, 1578, 358, 450, Ym - 1.15, 13, holes)
	HK.switch(f, "GC_Gallery", at(1579.5, Yg + 4.5, 446, -1, 0), "Gallery")
	HL.art(f, at(1522.6, Yg + 6.5, 404, 1, 0), 10, 5, 11)
	-- car-viewing lounge by the west wall, facing the turntable
	local lg = HK.model(f, "Lounge")
	HL.rug(lg, CFrame.new(1531, Yg, 404), 10, 14, Color3.fromRGB(44, 44, 48), Color3.fromRGB(150, 120, 70))
	HL.sofa(lg, at(1527.4, Yg, 404, 1, 0), 10, Color3.fromRGB(32, 32, 36), Color3.fromRGB(170, 130, 70))
	HL.coffeeTable(lg, at(1533, Yg, 404, 1, 0), 5, 3)
	-- wine cellar
	local wine = HK.model(f, "WineCellar")
	for _, run in ipairs({ { 1582, 357.5, 1611, 357.5, 0, 1 }, { 1610.5, 358, 1610.5, 387, -1, 0 } }) do
		local a, b = V(run[1], 0, run[2]), V(run[3], 0, run[4])
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt(a, b)
		for s = 0, len - 3, 3.2 do
			local base = cf * CFrame.new(0, Yg, -s - 1.6)
			local face = CFrame.lookAt(base.Position, base.Position + V(run[5], 0, run[6]))
			HK.P(wine, "Rack", V(3, 8, 1.6), face * CFrame.new(0, 4, 0.2), C.DarkWood, M.Wood)
			for r = 0, 4 do for k = -1, 1 do
				HK.P(wine, "Bottle", V(0.45, 0.45, 1.3), face * CFrame.new(k * 0.85, 0.9 + r * 1.55, -0.55), (r + k) % 2 == 0 and Color3.fromRGB(40, 70, 40) or Color3.fromRGB(80, 20, 30), M.Glass, { nc = true })
			end end
		end
	end
	HK.table(wine, CFrame.new(1594, Yg, 374), 3.4, 3.4, 3.6, C.DarkWood, M.Wood)
	HL.barStool(wine, at(1591, Yg, 374, 1, 0), Color3.fromRGB(90, 30, 30), 2.9)
	HL.barStool(wine, at(1597, Yg, 374, -1, 0), Color3.fromRGB(90, 30, 30), 2.9)
	HK.pendant(wine, "GC_Wine", 1594, Ym - 1, 374, 3.5)
	HK.pendant(wine, "GC_Wine", 1594, Ym - 1, 364, 4)
	HK.switch(wine, "GC_Wine", at(1586, Yg + 4.5, 388.4, 0, -1), "Wine cellar")
	-- gym
	local gym = HK.model(f, "Gym")
	for _, x in ipairs({ 1586, 1592 }) do
		HK.P(gym, "TreadmillBase", V(3, 0.8, 7), CFrame.new(x, Yg + 0.4, 427), C.Dark, M.Metal)
		HK.P(gym, "TreadmillBelt", V(2.4, 0.1, 6), CFrame.new(x, Yg + 0.85, 427), Color3.fromRGB(25, 25, 25), M.Rubber, { nc = true })
		HK.P(gym, "TreadmillPanel", V(3, 1.6, 0.4), CFrame.new(x, Yg + 4.4, 423.7) * CFrame.Angles(math.rad(-25), 0, 0), C.Dark, M.Metal)
		HK.P(gym, "TreadmillPost", V(0.3, 3.8, 0.3), CFrame.new(x, Yg + 2.2, 423.9), C.Dark, M.Metal)
	end
	HK.P(gym, "Bench", V(1.6, 1.6, 5), CFrame.new(1602, Yg + 0.8, 425), C.Dark, M.Fabric)
	HK.P(gym, "BarRack", V(5, 5.5, 0.4), CFrame.new(1602, Yg + 2.75, 421.6), C.Dark, M.Metal)
	HK.P(gym, "Bar", V(8, 0.25, 0.25), CFrame.new(1602, Yg + 4.6, 422), Color3.fromRGB(200, 200, 205), M.Metal, { nc = true })
	for _, s in ipairs({ -1, 1 }) do HK.P(gym, "Plate", V(0.4, 2.2, 2.2), CFrame.new(1602 + s * 3.4, Yg + 4.6, 422) * CFrame.Angles(0, 0, math.rad(90)), C.Black, M.Metal, { shape = Enum.PartType.Cylinder, nc = true }) end
	HK.P(gym, "Mirror", V(0.15, 7, 14), CFrame.new(1611.3, Yg + 4.5, 424), Color3.fromRGB(210, 225, 232), M.Glass, { refl = 0.6 })
	HK.P(gym, "Mat", V(10, 0.1, 6), CFrame.new(1600, Yg + 0.05, 428.5), Color3.fromRGB(40, 40, 44), M.Rubber, { nc = true })
	HK.P(gym, "PunchBag", V(4, 2.4, 2.4), CFrame.new(1583, Yg + 6, 420) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(170, 30, 30), M.Leather, { shape = Enum.PartType.Cylinder })
	HK.P(gym, "BagChain", V(0.15, 3, 0.15), CFrame.new(1583, Yg + 9.5, 420), C.Dark, M.Metal, { nc = true })
	HK.tv(gym, at(1580.55, Yg + 7, 426, 1, 0), 5, "GC_GymTV")
	lightGrid(gym, "GC_Gym", 1580, 1612, 416, 432, Ym - 1.15, 12)
	HK.switch(gym, "GC_Gym", at(1584.6, Yg + 4.5, 416.47, 0, 1), "Gym")
	-- cinema: dark room, framed screen on the east wall with velvet curtains, two rows of 3 leather recliners with
	-- consoles (aisles both sides), starry ceiling
	local cin = HK.model(f, "Cinema")
	HK.box(cin, "Carpet", 1580.5, Yg, 432.5, 1611.5, Yg + 0.08, 451.5, Color3.fromRGB(70, 20, 30), M.Carpet, { nc = true })
	HK.box(cin, "CinemaCeiling", 1580.5, Ym - 1.3, 432.5, 1611.5, Ym - 1.1, 451.5, Color3.fromRGB(14, 14, 20), M.Fabric)
	for i = 1, 26 do
		local r = Random.new(i * 31)
		HK.P(cin, "Star", V(0.18, 0.05, 0.18), CFrame.new(r:NextNumber(1582, 1610), Ym - 1.33, r:NextNumber(434, 450)), Color3.fromRGB(255, 250, 230), M.Neon, { nc = true, noShadow = true })
	end
	for _, z in ipairs({ 432.6, 451.4 }) do HK.box(cin, "Panel", 1580.5, Yg, z - 0.2, 1611.5, Ym - 1.1, z + 0.2, Color3.fromRGB(40, 36, 44), M.Fabric) end
	HK.box(cin, "Panel", 1611.2, Yg, 432.5, 1611.6, Ym - 1.1, 451.5, Color3.fromRGB(40, 36, 44), M.Fabric)
	local rot = CFrame.Angles(0, math.rad(-90), 0)
	HK.P(cin, "ScreenFrame", V(17.2, 9.2, 0.2), CFrame.new(1611.1, Yg + 6.2, 442) * rot, HL.INK, M.SmoothPlastic)
	local scr = HK.P(cin, "Screen", V(16, 8, 0.1), CFrame.new(1610.95, Yg + 6.2, 442) * rot, Color3.fromRGB(12, 12, 14), M.SmoothPlastic, { nc = true })
	scr:SetAttribute("Group", "GC_Film"); CS:AddTag(scr, "HC_Screen")
	for _, z in ipairs({ 433.6, 450.4 }) do HL.curtain(cin, CFrame.new(1610.3, Yg, z) * rot, 1.6, 10.4, VELVET) end
	HK.P(cin, "Speaker", V(0.8, 1.0, 5), CFrame.new(1610.5, Yg + 1.3, 442), HL.INK, M.Fabric)
	local btn = HK.P(cin, "FilmButton", V(0.6, 0.6, 0.15), CFrame.new(1581.2, Yg + 4.5, 447.5) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(200, 40, 40), M.Neon, { nc = true })
	btn:SetAttribute("Group", "GC_Film"); btn:SetAttribute("Action", "Cinema"); CS:AddTag(btn, "HC_Toggle")
	HK.box(cin, "Riser", 1585.5, Yg, 435.5, 1591.5, Yg + 1.2, 448.5, Color3.fromRGB(60, 18, 26), M.Carpet)
	local leather = Color3.fromRGB(64, 20, 26)
	for row, rx in ipairs({ 1588, 1597 }) do
		local ry = Yg + (row == 1 and 1.2 or 0)
		for k = 0, 2 do HL.recliner(cin, at(rx, ry, 438.4 + k * 3.6, 1, 0), leather) end
		for k = 0, 3 do HL.seatConsole(cin, at(rx, ry, 436.6 + k * 3.6, 1, 0)) end
	end
	for _, z in ipairs({ 434, 450 }) do for _, x in ipairs({ 1586, 1604 }) do
		local s = HK.model(cin, "Sconce")
		local b = HK.P(s, "Bulb", V(0.8, 1.2, 0.3), CFrame.new(x, Yg + 7, z + (z < 440 and -0.6 or 0.6)), Color3.fromRGB(255, 190, 120), M.Neon, { nc = true })
		local L = Instance.new("PointLight"); L.Range = 10; L.Brightness = 0.7; L.Color = Color3.fromRGB(255, 180, 110); L.Parent = b
		s:SetAttribute("Group", "GC_Cinema"); CS:AddTag(s, "HC_Light")
	end end
	HK.switch(cin, "GC_Cinema", at(1581.2, Yg + 4.5, 445, 1, 0), "Cinema")
	-- the lane from the garage door
	HK.box(f, "LaneLine", 1580, Yg, 399.8, 1611, Yg + 0.04, 400.2, Color3.fromRGB(240, 190, 40), M.SmoothPlastic, { nc = true })
	lightGrid(f, "GC_Gallery", 1581, 1611, 390, 415, Ym - 1.15, 12)
	return f
end

function GC.main(house)
	local Yg, Ym, Yt = GC.Yg, GC.Ym, GC.Yt
	local C = HK.C
	local f = HK.model(house, "MainFloor")
	local H = Yt - 1 - Ym
	slab(f, "Floor", 1518, 1612, 356, 452, Ym - 1, Ym, { { 1524, 1538, 358, 380 }, { 1560, 1570, 419.2, 440 } }, C.Marble, M.Marble)
	-- walls: glass all round except the kitchen and the powder room (east); sliding doors to the pool deck (west) and
	-- the 8-wide front door (east, onto the entrance terrace). Sliding doors hang 0.5 inside and slide behind the glass.
	HK.wall(f, "Glass", 1518, 356, 1612, 356, Ym, H, 1, nil, nil, {}, { glass = true, mull = 10 })
	HK.wall(f, "Glass", 1518, 452, 1612, 452, Ym, H, 1, nil, nil, {}, { glass = true, mull = 10 })
	HK.wall(f, "Glass", 1518, 356, 1518, 452, Ym, H, 1, nil, nil, { { 40, 48, 0, 9 } }, { glass = true, mull = 10 })
	HK.wall(f, "Wall", 1612, 356, 1612, 392, Ym, H, 1, C.White, M.SmoothPlastic)
	HK.wall(f, "Glass", 1612, 392, 1612, 412, Ym, H, 1, nil, nil, {}, { glass = true, mull = 10 })
	HK.wall(f, "Wall", 1612, 412, 1612, 422, Ym, H, 1, C.White, M.SmoothPlastic)
	HK.wall(f, "Glass", 1612, 422, 1612, 452, Ym, H, 1, nil, nil, { { 16, 24, 0, 9 } }, { glass = true, mull = 10 })
	HK.slideDoor(f, "PoolDoor", CFrame.new(1518, Ym + 4.5, 400) * CFrame.Angles(0, math.rad(90), 0), 8, 9, 8.2, "Auto", nil, 0.5)
	HK.slideDoor(f, "FrontDoor", CFrame.new(1612, Ym + 4.5, 442) * CFrame.Angles(0, math.rad(90), 0), 8, 9, 8.2, "Auto", nil, -0.5)
	-- stone wall between the living room and the dining room, fireplace on the living side
	HK.wall(f, "StoneWall", 1556, 362, 1556, 404, Ym, H, 1.5, C.Stone, M.Slate)
	HK.fireplace(f, at(1555.1, Ym, 374, -1, 0), 6, "GC_Fire")
	HL.art(f, at(1555.1, Ym + 8.7, 374, -1, 0), 9, 4.5, 21) -- clear of the mantel candles
	HL.art(f, at(1556.9, Ym + 6.5, 383, 1, 0), 10, 5, 22)
	-- living room: a lounge round the fireplace (east of the car lift) under a chandelier, a grand piano by the west
	-- glass, a clear way in from the pool door
	local lv = HK.model(f, "Living")
	HL.rug(lv, CFrame.new(1547.5, Ym, 374), 14, 20, CREAM, TAUPE)
	HL.sofa(lv, at(1541.5, Ym, 374, 1, 0), 13, Color3.fromRGB(122, 122, 128), Color3.fromRGB(176, 140, 84))
	HL.armchair(lv, at(1549.5, Ym, 362.6, 0, 1), Color3.fromRGB(150, 104, 70), CREAM)
	HL.armchair(lv, at(1549.5, Ym, 385.4, 0, -1), Color3.fromRGB(150, 104, 70), CREAM)
	HL.coffeeTable(lv, at(1548, Ym, 374, 1, 0), 6, 3.6)
	HL.sideTable(lv, at(1541.5, Ym, 365.6, 1, 0), "GC_Living")
	HL.sideTable(lv, at(1541.5, Ym, 382.4, 1, 0), "GC_Living")
	HL.chandelier(lv, "GC_Living", 1548, Yt - 1, 374, 2.8, 2.2)
	HL.piano(lv, at(1529.5, Ym, 389, 1, 0))
	HL.floorLamp(lv, CFrame.new(1523.5, Ym, 394), "GC_Living")
	HL.plant(lv, CFrame.new(1521, Ym, 409), 6); HL.plant(lv, CFrame.new(1552, Ym, 409), 5); HL.plant(lv, CFrame.new(1552, Ym, 359), 5)
	rail(lv, 1538.4, 357.6, 1538.4, 380.4, Ym); rail(lv, 1523.6, 380.4, 1538.4, 380.4, Ym)
	rail(lv, 1523.6, 357.6, 1523.6, 380.4, Ym); rail(lv, 1523.6, 357.6, 1538.4, 357.6, Ym)
	lightGrid(lv, "GC_Living", 1518, 1556, 356, 412, Yt - 1, 13, { { 1544.5, 1551.5, 370.5, 377.5 } })
	HK.switch(lv, "GC_Living", at(1555.15, Ym + 4.5, 386, -1, 0), "Living room")
	-- dining: marble table for 12 under two chandeliers
	local dn = HK.model(f, "Dining")
	HL.diningTable(dn, at(1570, Ym, 374, 0, 1), 14, 4.8, 5, DARKWOOD, CREAM)
	HL.chandelier(dn, "GC_Dining", 1566.5, Yt - 1, 374, 2.2, 2.2)
	HL.chandelier(dn, "GC_Dining", 1573.5, Yt - 1, 374, 2.2, 2.2)
	HK.switch(dn, "GC_Dining", at(1556.85, Ym + 4.5, 366, 1, 0), "Dining")
	HL.plant(dn, CFrame.new(1559, Ym, 359), 6)
	-- kitchen
	local kt = HK.model(f, "Kitchen")
	HL.kitchen(kt, at(1610.3, Ym, 374, -1, 0), 28, Color3.fromRGB(245, 245, 242), Color3.fromRGB(60, 60, 64), "GC_Kitchen")
	HK.fridge(kt, at(1610.1, Ym, 390.4, -1, 0))
	HL.island(kt, at(1594, Ym, 374, -1, 0), 14, 4, Color3.fromRGB(60, 60, 64), Color3.fromRGB(240, 240, 236), HL.INK)
	for _, z in ipairs({ 368.5, 374, 379.5 }) do HK.pendant(kt, "GC_Kitchen", 1594, Yt - 1, z, 4.5) end
	lightGrid(kt, "GC_Kitchen", 1584, 1612, 356, 392, Yt - 1, 12)
	HK.switch(kt, "GC_Kitchen", at(1611.35, Ym + 4.5, 358.4, -1, 0), "Kitchen")
	-- bar (south-west): panelled counter with a brass foot rail, mirrored back bar with lit shelves
	local br = HK.model(f, "Bar")
	local barWood = Color3.fromRGB(70, 46, 32)
	HK.box(br, "Counter", 1528, Ym, 441, 1546, Ym + 3.6, 444, barWood, M.Wood)
	HK.box(br, "CounterTop", 1527.6, Ym + 3.6, 440.6, 1546.4, Ym + 3.9, 444.4, Color3.fromRGB(30, 30, 32), M.Marble)
	for i = 0, 11 do HK.box(br, "CounterPanel", 1528.4 + i * 1.5, Ym + 0.4, 440.9, 1529.6 + i * 1.5, Ym + 3.3, 441, HL.shade(barWood, 0.2), M.Wood, { nc = true }) end
	HL.hcyl(br, "FootRail", 18, 0.25, CFrame.new(1537, Ym + 0.8, 440.4), HL.GOLD, M.Metal)
	HK.box(br, "BackBar", 1528, Ym, 448.5, 1546, Ym + 8, 450.8, Color3.fromRGB(50, 34, 24), M.Wood)
	HK.box(br, "BarMirror", 1528.6, Ym + 3, 448.42, 1545.4, Ym + 7.6, 448.5, Color3.fromRGB(200, 214, 222), M.Glass, { refl = 0.5, nc = true })
	for r = 0, 2 do
		HK.box(br, "Shelf", 1528.4, Ym + 3 + r * 1.8, 447.6, 1545.6, Ym + 3.15 + r * 1.8, 448.42, C.Glass, M.Glass, { t = 0.3 })
		HK.box(br, "ShelfLight", 1528.6, Ym + 2.95 + r * 1.8, 448.0, 1545.4, Ym + 3.0 + r * 1.8, 448.3, Color3.fromRGB(255, 205, 140), M.Neon, { nc = true, noShadow = true })
		for k = 0, 10 do
			HK.P(br, "Bottle", V(0.5, 1.3, 0.5), CFrame.new(1529.5 + k * 1.5, Ym + 3.8 + r * 1.8, 448), Color3.fromHSV((k * 0.13 + r * 0.3) % 1, 0.6, 0.7), M.Glass, { nc = true })
		end
	end
	for k = 0, 4 do HL.barStool(br, at(1530 + k * 3.8, Ym, 438.6, 0, 1), Color3.fromRGB(110, 26, 34), 2.9) end
	for _, x in ipairs({ 1531, 1537, 1543 }) do HK.pendant(br, "GC_Bar", x, Yt - 1, 442.5, 5, Color3.fromRGB(255, 190, 120)) end
	HL.armchair(br, at(1523, Ym, 420, 1, 0), Color3.fromRGB(56, 56, 62), Color3.fromRGB(176, 140, 84))
	HL.armchair(br, at(1531, Ym, 420, -1, 0), Color3.fromRGB(56, 56, 62), Color3.fromRGB(176, 140, 84))
	HL.sideTable(br, CFrame.new(1527, Ym, 420))
	HK.switch(br, "GC_Bar", at(1546.07, Ym + 2.5, 442.5, 1, 0), "Bar")
	lightGrid(br, "GC_Bar", 1518, 1556, 412, 452, Yt - 1, 14)
	-- hall + foyer: the garage stairs arrive in an open hall, the main stairs (10 wide) go up from the foyer by the
	-- front door; powder room; chandelier over the foyer
	local hl = HK.model(f, "Hall")
	rail(hl, 1559.8, 419.2, 1559.8, 440.2, Ym); rail(hl, 1570.2, 419.2, 1570.2, 440.2, Ym); rail(hl, 1559.8, 440.2, 1570.2, 440.2, Ym)
	HK.stairs(hl, "Stairs", V(1600, Ym, 430), V(-1, 0, 0), 10, Yt - Ym, C.White, M.Marble, true)
	HK.wall(hl, "Wall", 1600, 412, 1600, 422, Ym, H, 0.8, C.White, M.SmoothPlastic, { { 3, 7, 0, 8 } })
	-- stop at the east wall's inner face so the wall ends don't show through the glass next to it
	HK.wall(hl, "Wall", 1600, 422, 1611.75, 422, Ym, H, 0.8, C.White, M.SmoothPlastic)
	HK.wall(hl, "Wall", 1600, 412, 1611.75, 412, Ym, H, 0.8, C.White, M.SmoothPlastic)
	HK.swingDoor(hl, "PowderDoor", V(1600, Ym, 415), V(0, 0, 1), 4, 8, C.White, M.SmoothPlastic, 95, "Prompt", nil, 1.1)
	HL.toilet(hl, at(1609.75, Ym, 419.5, -1, 0), "GC_PowderFlush", 1)
	HL.vanity(hl, at(1606.5, Ym, 413.55, 0, 1), 4, "GC_PowderTap") -- (clear of the door when it's open)
	HL.towelRail(hl, at(1605, Ym, 421.6, 0, -1))
	HK.ceilingLight(hl, "GC_Powder", 1606, Yt - 1, 417, 12)
	HK.switch(hl, "GC_Powder", at(1600.5, Ym + 4.5, 420.5, 1, 0), "Powder room")
	HL.art(hl, at(1606.5, Ym + 5.5, 422.55, 0, 1), 6, 4.5, 33)
	HL.chandelier(hl, "GC_Hall", 1595, Yt - 1, 444, 3.2, 2.4)
	HL.console(hl, at(1588, Ym, 450.5, 0, -1), 8, DARKWOOD)
	HL.tableLamp(hl, at(1585.5, Ym + 2.47, 450.6, 0, -1), "GC_Hall", 2.2)
	HL.tableLamp(hl, at(1590.5, Ym + 2.47, 450.6, 0, -1), "GC_Hall", 2.2)
	HL.plant(hl, CFrame.new(1609.5, Ym, 435.5), 6); HL.plant(hl, CFrame.new(1609.5, Ym, 449.8), 6); HL.plant(hl, CFrame.new(1557, Ym, 449), 6)
	lightGrid(hl, "GC_Hall", 1556, 1612, 392, 452, Yt - 1, 14, { { 1579.2, 1596, 425, 435 }, { 1592, 1598, 441, 447 } })
	HK.switch(hl, "GC_Hall", at(1601.4, Ym + 4.5, 422.47, 0, 1), "Hall")
	return f
end

function GC.deck(house)
	local Ym = GC.Ym
	local C = HK.C
	local f = HK.model(house, "PoolDeck")
	slab(f, "Deck", 1486, 1518, 368, 440, Ym - 1, Ym, { { 1491, 1505, 379, 429 } }, Color3.fromRGB(176, 136, 96), M.WoodPlanks)
	-- pool basin (water inside x 1492-1504, z 380-428, bottom at 92), infinity edge on the west
	local tile = Color3.fromRGB(235, 245, 250)
	local pf = HK.box(f, "PoolFloor", 1491, 91, 379, 1505, 92, 429, Color3.fromRGB(130, 215, 240), M.SmoothPlastic)
	local ul = Instance.new("SurfaceLight"); ul.Face = Enum.NormalId.Top; ul.Range = 10; ul.Brightness = 2; ul.Color = Color3.fromRGB(150, 220, 255); ul.Parent = pf
	HK.box(f, "PoolWall", 1504, 91, 379, 1505, Ym, 429, tile, M.SmoothPlastic)
	HK.box(f, "PoolWall", 1491, 91, 379, 1505, Ym, 380, tile, M.SmoothPlastic)
	HK.box(f, "PoolWall", 1491, 91, 428, 1505, Ym, 429, tile, M.SmoothPlastic)
	HK.box(f, "InfinityEdge", 1491, 91, 380, 1492, Ym - 0.5, 428, C.Glass, M.Glass, { t = 0.4 })
	HK.box(f, "Gutter", 1486, Ym - 1.5, 379, 1491, Ym - 1, 429, Color3.fromRGB(60, 140, 190), M.SmoothPlastic)
	-- steps down into the pool: the highest one by the edge, each one lower going in
	for i = 1, 5 do HK.box(f, "PoolStep", 1500, 92, 428 - i * 1.4, 1504, 98.6 - i * 1.2, 428 - (i - 1) * 1.4, tile, M.SmoothPlastic) end
	-- loungers + parasols on the deck north and south of the pool; the strip along the house stays clear
	for _, s in ipairs({ { 373.4, 1 }, { 434.6, -1 } }) do
		HL.lounger(f, at(1491, Ym, s[1], 0, s[2]), WHITE or Color3.fromRGB(245, 242, 235))
		HL.lounger(f, at(1497.5, Ym, s[1], 0, s[2]), Color3.fromRGB(245, 242, 235))
		HL.parasol(f, CFrame.new(1503.3, Ym, s[1]), Color3.fromRGB(240, 236, 226))
	end
	rail(f, 1486, 368, 1518, 368, Ym); rail(f, 1486, 440, 1518, 440, Ym)
	-- glass rail along the WHOLE west edge (creator 09:35: the strip beside the infinity edge had none, a drop onto the road)
	rail(f, 1486, 368, 1486, 440, Ym)
	-- columns down to the slope, but never on or beside a road (the crest road runs under the deck; creator 09:09:
	-- a column stood in the road)
	local segs = {}
	local mt = workspace:FindFirstChild("Roads") and workspace.Roads:FindFirstChild("Mountains")
	if mt then for _, d in ipairs(mt:GetDescendants()) do if d:IsA("BasePart") and d.Name:match("^Seg_") then table.insert(segs, d) end end end
	local function nearRoad(x, z)
		for _, s in ipairs(segs) do
			local lp = s.CFrame:PointToObjectSpace(V(x, s.Position.Y, z))
			if math.abs(lp.X) < s.Size.X / 2 + 4 and math.abs(lp.Z) < s.Size.Z / 2 + 4 then return true end
		end
		return false
	end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { workspace.Terrain }
	for _, x in ipairs({ 1488, 1502, 1516 }) do for _, z in ipairs({ 370, 404, 438 }) do
		if not nearRoad(x, z) then
			local hit = workspace:Raycast(V(x, Ym - 1.2, z), V(0, -80, 0), rp)
			local bot = hit and hit.Position.Y - 2 or Ym - 30
			if x ~= 1502 or not (z > 378 and z < 430) then HK.box(f, "Column", x - 1, bot, z - 1, x + 1, Ym - 1, z + 1, C.White, M.Concrete) end
		end
	end end
	workspace.Terrain:FillBlock(CFrame.new(1498, 95.2, 404), V(12, 6.4, 48), Enum.Material.Water)
	HK.box(f, "WaterSurface", 1492, 98.05, 380, 1504, 98.15, 428, Color3.fromRGB(80, 185, 235), M.Glass, { t = 0.35, nc = true, nq = true, noShadow = true })
	return f
end

function GC.outside(house)
	local Yg, Ym, Yt = GC.Yg, GC.Ym, GC.Yt
	local C = HK.C
	local f = house:FindFirstChild("Outside") or HK.model(house, "Outside")
	-- drive from the garage door to the motor court (the crest road's turning circle, now private)
	HK.box(f, "Drive", 1612, Yg - 1, 388.5, 1621, Yg, 416.5, Color3.fromRGB(46, 46, 50), M.Asphalt)
	-- retaining wall north of the drive + a solid skin round the garage's north-east side (the hill's terrain
	-- poked through the 1-stud garage wall there)
	HK.box(f, "RetainingWall", 1612, Yg - 2, 387, 1622, Ym, 388.5, C.White, M.Concrete)
	HK.box(f, "RetainingCap", 1611.8, Ym, 386.8, 1622.2, Ym + 0.3, 388.7, C.Concrete, M.Concrete)
	HK.box(f, "OuterWall", 1612.5, Yg - 2, 355.5, 1616, Ym, 387, C.White, M.Concrete)
	-- entrance terrace: a solid plinth at main-floor level, a 12-wide staircase cut into it from the motor court up
	-- to the front door
	local SX0, SX1, SL = 1617, 1629, 20.8
	HK.box(f, "Plinth", 1612.5, Yg - 2, 416.5, SX0, Ym, 416.5 + SL, C.White, M.Concrete)
	HK.box(f, "Plinth", SX1, Yg - 2, 416.5, 1634, Ym, 416.5 + SL, C.White, M.Concrete)
	HK.box(f, "Plinth", 1612.5, Yg - 2, 416.5 + SL, 1634, Ym, 452, C.White, M.Concrete)
	HK.box(f, "TerraceTop", 1612.5, Ym - 0.05, 416.5, SX0, Ym + 0.05, 416.5 + SL, C.Marble, M.Marble)
	HK.box(f, "TerraceTop", SX1, Ym - 0.05, 416.5, 1634, Ym + 0.05, 416.5 + SL, C.Marble, M.Marble)
	HK.box(f, "TerraceTop", 1612.5, Ym - 0.05, 416.5 + SL, 1634, Ym + 0.05, 452, C.Marble, M.Marble)
	HK.stairs(f, "FrontSteps", V((SX0 + SX1) / 2, Yg, 416.5), V(0, 0, 1), SX1 - SX0, Ym - Yg, C.Marble, M.Marble, false, true)
	handrail(f, SX0 + 0.35, Yg + 3.4, 417, SX0 + 0.35, Ym + 3.4, 416.5 + SL, -1)
	handrail(f, SX1 - 0.35, Yg + 3.4, 417, SX1 - 0.35, Ym + 3.4, 416.5 + SL, 1)
	rail(f, SX0 - 0.15, 416.5, SX0 - 0.15, 416.5 + SL, Ym); rail(f, SX1 + 0.15, 416.5, SX1 + 0.15, 416.5 + SL, Ym)
	rail(f, 1612.5, 416.65, SX0, 416.65, Ym); rail(f, SX1, 416.65, 1634, 416.65, Ym)
	rail(f, 1633.85, 416.5, 1633.85, 452, Ym); rail(f, 1612.5, 451.85, 1634, 451.85, Ym)
	HL.urn(f, CFrame.new(1614.75, Ym, 418.6)); HL.urn(f, CFrame.new(1631.5, Ym, 418.6))
	HL.lantern(f, CFrame.new(1616.3, Yg, 415.6), 5); HL.lantern(f, CFrame.new(1629.7, Yg, 415.6), 5)
	-- no fountain (creator 09:32: remove it); table + chairs back on the terrace east of the stairs top
	HK.table(f, CFrame.new(1631, Ym, 444.5), 3, 3, 2.9, C.Dark, M.Metal)
	HL.diningChair(f, at(1631, Ym, 441.9, 0, 1), C.Dark, CREAM)
	HL.diningChair(f, at(1631, Ym, 447.1, 0, -1), C.Dark, CREAM)
	HL.plant(f, CFrame.new(1631.5, Ym, 450), 6); HL.plant(f, CFrame.new(1615, Ym, 450), 5)
	-- canopy over the front door (lights underneath)
	HK.box(f, "Canopy", 1612.5, Yt - 1.6, 435, 1624, Yt - 0.9, 451, C.White, M.Concrete)
	HK.box(f, "CanopyTrim", 1623.9, Yt - 1.7, 435, 1624.1, Yt - 0.8, 451, HL.GOLD, M.Metal)
	for _, x in ipairs({ 1616, 1620.5 }) do for _, z in ipairs({ 439, 443, 447 }) do
		HK.P(f, "CanopyLight", V(1.2, 0.1, 1.2), CFrame.new(x, Yt - 1.65, z), Color3.fromRGB(255, 240, 215), M.Neon, { nc = true, noShadow = true })
	end end
	-- name plaque on the steps' east side wall, facing the motor court
	local plaque = HK.P(f, "NamePlaque", V(4.4, 1.2, 0.3), CFrame.new(1631.5, Yg + 5, 416.33), C.Dark, M.Metal)
	local sg = Instance.new("SurfaceGui"); sg.Face = Enum.NormalId.Front; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 40; sg.Parent = plaque
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = "THE GLASS CROWN"; t.Font = Enum.Font.GothamMedium
	t.TextColor3 = C.Gold; t.TextScaled = true; t.Parent = sg
	return f
end

function GC.top(house)
	local Ym, Yt, Yr = GC.Ym, GC.Yt, GC.Yr
	local C = HK.C
	local f = HK.model(house, "TopFloor")
	local H = Yr - 1 - Yt
	local wood = Color3.fromRGB(198, 166, 124)
	local stairHole = { 1579.2, 1596, 425, 435 } -- the main stairs' last step ends at x 1579.2
	slab(f, "Slab", 1518, 1612, 356, 452, Yt - 1, Yt, { stairHole }, C.White, M.Concrete)
	HK.box(f, "Slab", 1470, Yt - 1, 372, 1518, Yt, 436, C.White, M.Concrete)
	HK.box(f, "Slab", 1462, Yt - 1, 380, 1470, Yt, 428, C.White, M.Concrete)
	slab(f, "WoodFloor", 1470, 1600, 372, 436, Yt, Yt + 0.06, { stairHole }, wood, M.WoodPlanks)
	-- roof terraces round it (on the main floor's roof): glass rails at the edges
	rail(f, 1518, 356, 1612, 356, Yt); rail(f, 1518, 452, 1612, 452, Yt); rail(f, 1612, 356, 1612, 452, Yt)
	rail(f, 1518, 356, 1518, 372, Yt); rail(f, 1518, 436, 1518, 452, Yt)
	rail(f, 1462, 380, 1462, 428, Yt); rail(f, 1462, 380, 1470, 380, Yt); rail(f, 1462, 428, 1470, 428, Yt)
	-- outer glass walls; doors to the balcony (west) and the roof terrace (east)
	HK.wall(f, "Glass", 1470, 372, 1600, 372, Yt, H, 1, nil, nil, {}, { glass = true, mull = 10 })
	HK.wall(f, "Glass", 1470, 436, 1600, 436, Yt, H, 1, nil, nil, {}, { glass = true, mull = 10 })
	HK.wall(f, "Glass", 1470, 372, 1470, 436, Yt, H, 1, nil, nil, { { 28, 36, 0, 9 } }, { glass = true, mull = 8 })
	HK.wall(f, "Glass", 1600, 372, 1600, 436, Yt, H, 1, nil, nil, { { 40, 46, 0, 9 } }, { glass = true, mull = 8 })
	HK.slideDoor(f, "BalconyDoor", CFrame.new(1470, Yt + 4.5, 404) * CFrame.Angles(0, math.rad(90), 0), 8, 9, 8.2, "Auto", nil, 0.5)
	HK.slideDoor(f, "TerraceDoor", CFrame.new(1600, Yt + 4.5, 415) * CFrame.Angles(0, math.rad(90), 0), 6, 9, -6.2, "Auto", nil, -0.5)
	-- inner walls
	local W, wm = C.White, M.SmoothPlastic
	HK.wall(f, "Wall", 1512, 372, 1512, 436, Yt, H, 0.6, W, wm, { { 18, 23, 0, 8 }, { 38, 43, 0, 8 } })
	HK.wall(f, "Wall", 1512, 404, 1532, 404, Yt, H, 0.6, W, wm)
	HK.wall(f, "Wall", 1532, 372, 1532, 436, Yt, H, 0.6, W, wm, { { 52, 56, 0, 8 } })
	HK.wall(f, "Wall", 1555, 372, 1555, 410, Yt, H, 0.6, W, wm)
	HK.wall(f, "Wall", 1578, 372, 1578, 410, Yt, H, 0.6, W, wm)
	HK.wall(f, "Wall", 1532, 410, 1600, 410, Yt, H, 0.6, W, wm, { { 14, 18, 0, 8 }, { 37, 41, 0, 8 }, { 60, 64, 0, 8 } })
	HK.swingDoor(f, "MBathDoor", V(1512, Yt, 390), V(0, 0, 1), 5, 8, W, wm, 95, "Prompt", nil, 0.9)
	HK.swingDoor(f, "WardrobeDoor", V(1512, Yt, 410), V(0, 0, 1), 5, 8, W, wm, 95, "Prompt", nil, 0.9)
	HK.swingDoor(f, "SuiteDoor", V(1532, Yt, 424), V(0, 0, 1), 4, 8, W, wm, -95, "Prompt", nil, 0.9)
	HK.swingDoor(f, "Guest1Door", V(1546, Yt, 410), V(1, 0, 0), 4, 8, W, wm, 95, "Prompt", nil, 0.9)
	HK.swingDoor(f, "Guest2Door", V(1569, Yt, 410), V(1, 0, 0), 4, 8, W, wm, 95, "Prompt", nil, 0.9)
	HK.swingDoor(f, "Guest3Door", V(1592, Yt, 410), V(1, 0, 0), 4, 8, W, wm, 95, "Prompt", nil, 0.9)
	local y0 = Yt + 0.06
	-- master bedroom (hangs out over the cliff): canopy bed between the bathroom and wardrobe doors, bench, TV on a
	-- console facing the bed, sofa looking out west, reading chairs, chandelier
	local mb = HK.model(f, "MasterBedroom")
	HL.rug(mb, CFrame.new(1499, y0, 402.5), 20, 24, CREAM, TAUPE)
	HL.bed(mb, at(1505.4, y0, 402.5, -1, 0), 9, 11, Color3.fromRGB(96, 84, 76), Color3.fromRGB(240, 236, 228), Color3.fromRGB(176, 140, 84), true)
	HL.nightstand(mb, at(1509.6, y0, 396.25, -1, 0), DARKWOOD, "GC_Master")
	HL.nightstand(mb, at(1509.6, y0, 408.75, -1, 0), DARKWOOD, "GC_Master")
	HL.bench(mb, at(1497.3, y0, 402.5, -1, 0), 8, Color3.fromRGB(176, 150, 120))
	HL.console(mb, at(1490, y0, 402.5, 1, 0), 8, DARKWOOD)
	HK.box(mb, "TVStand", 1489.8, y0 + 2.47, 402.1, 1490.2, y0 + 3.3, 402.9, C.Dark, M.Metal)
	HK.tv(mb, at(1490.25, y0 + 5.05, 402.5, 1, 0), 6.5, "GC_MasterTV")
	HL.sofa(mb, at(1478, y0, 424, -1, 0), 11, Color3.fromRGB(200, 190, 174), Color3.fromRGB(120, 130, 150))
	HL.armchair(mb, at(1478, y0, 380, 0.5, 1), Color3.fromRGB(90, 96, 110), CREAM)
	HL.armchair(mb, at(1488, y0, 380, -0.5, 1), Color3.fromRGB(90, 96, 110), CREAM)
	HL.sideTable(mb, CFrame.new(1483, y0, 378.5), "GC_Master")
	HK.bookshelf(mb, at(1510.6, y0, 380, -1, 0), 6, 8, C.DarkWood)
	HL.art(mb, at(1511.6, Yt + 6, 426, -1, 0), 6, 4, 44)
	HL.plant(mb, CFrame.new(1473.5, y0, 375.5), 6); HL.plant(mb, CFrame.new(1473.5, y0, 432.5), 6)
	HL.floorLamp(mb, CFrame.new(1475, y0, 416), "GC_Master")
	HL.chandelier(mb, "GC_Master", 1493.5, Yr - 1, 402.5, 2.6, 1.8)
	lightGrid(mb, "GC_Master", 1470, 1512, 372, 436, Yr - 1, 14, { { 1490.5, 1496.5, 399.5, 405.5 } })
	HK.switch(mb, "GC_Master", at(1511.6, Yt + 4.5, 388.5, -1, 0), "Master bedroom")
	-- master bathroom: freestanding bath, double vanity, walk-in shower, toilet
	local ba = HK.model(f, "MasterBath")
	HK.box(ba, "Tiles", 1512.3, Yt + 0.06, 372.5, 1531.7, Yt + 0.12, 403.7, Color3.fromRGB(230, 232, 234), M.Marble, { nc = true })
	local yb = Yt + 0.12
	HL.bathtub(ba, at(1521, yb, 379.2, 1, 0), 9, 4.6, "GC_MBathTub")
	HL.vanity(ba, at(1530.55, yb, 388, -1, 0), 9, "GC_MBathTap", true)
	HL.shower(ba, at(1528.5, yb, 399.5, 0, -1), 5.5, "GC_MShower")
	HL.toilet(ba, at(1515.5, yb, 401.95, 0, -1), "GC_MBathFlush", 1)
	HL.towelRail(ba, at(1512.35, yb, 397.5, 1, 0))
	HL.plant(ba, CFrame.new(1514.2, yb, 374.8), 4)
	lightGrid(ba, "GC_MBath", 1512, 1532, 372, 404, Yr - 1, 12)
	HK.switch(ba, "GC_MBath", at(1512.4, Yt + 4.5, 396.5, 1, 0), "Bathroom")
	-- walk-in wardrobe
	local wr = HK.model(f, "Wardrobe")
	HL.wardrobe(wr, at(1513.5, y0, 425, 1, 0), 14, 9, Color3.fromRGB(245, 240, 232))
	HL.wardrobe(wr, at(1530.5, y0, 413, -1, 0), 14, 9, Color3.fromRGB(245, 240, 232))
	HL.dressingIsland(wr, at(1522, y0, 420, 1, 0), 7, 4, Color3.fromRGB(245, 240, 232))
	HK.P(wr, "MirrorFrame", V(5.6, 8.6, 0.1), CFrame.new(1522, Yt + 4.5, 404.35), HL.GOLD, M.Metal)
	HK.P(wr, "Mirror", V(5, 8, 0.15), CFrame.new(1522, Yt + 4.5, 404.45), Color3.fromRGB(210, 225, 232), M.Glass, { refl = 0.6 })
	lightGrid(wr, "GC_Wardrobe", 1512, 1532, 404, 436, Yr - 1, 12)
	HK.switch(wr, "GC_Wardrobe", at(1531.6, Yt + 4.5, 431, -1, 0), "Wardrobe")
	-- three guest rooms, each with a shower room (south-west corner)
	local sheets = { Color3.fromRGB(240, 196, 208), Color3.fromRGB(178, 220, 204), Color3.fromRGB(244, 210, 140) }
	for i, a in ipairs({ 1532, 1555, 1578 }) do
		local g = HK.model(f, "Guest" .. i)
		local grp = "GC_Guest" .. i
		local cx = a + 13
		HL.rug(g, CFrame.new(cx, y0, 388), 9, 8, CREAM, TAUPE)
		HL.bed(g, at(cx, y0, 378.4, 0, 1), 7.5, 9.5, Color3.fromRGB(120, 100, 82), sheets[i], HL.shade(sheets[i], 0.25), false)
		HL.nightstand(g, at(cx - 5.15, y0, 374.2, 0, 1), C.DarkWood, grp)
		HL.nightstand(g, at(cx + 5.15, y0, 374.2, 0, 1), C.DarkWood, grp)
		HL.bench(g, at(cx, y0, 385, 0, 1), 6, Color3.fromRGB(176, 150, 120))
		HL.armchair(g, at(a + 18.5, y0, 400, -1, -0.4), Color3.fromRGB(120, 120, 130), sheets[i])
		HL.floorLamp(g, CFrame.new(a + 20.8, y0, 403.6), grp)
		HL.art(g, at(a + 0.45, Yt + 6, 388, 1, 0), 4, 5, 50 + i)
		HK.wall(g, "Wall", a + 10, 398, a + 10, 410, Yt, H, 0.5, W, wm, { { 2, 6, 0, 8 } })
		HK.wall(g, "Wall", a, 398, a + 10, 398, Yt, H, 0.5, W, wm)
		HK.swingDoor(g, "ShowerDoor", V(a + 10, Yt, 400), V(0, 0, 1), 4, 8, W, wm, -95, "Prompt", nil, 0.8)
		HL.shower(g, at(a + 2.6, y0, 401.2, 1, 0), 4.6, grp .. "Shower")
		HL.toilet(g, at(a + 7.5, y0, 408.0, 0, -1), grp .. "Flush", 1)
		HL.vanity(g, at(a + 3, y0, 408.55, 0, -1), 3.2, grp .. "Tap", false)
		HK.ceilingLight(g, grp, a + 5, Yr - 1, 404, 10)
		lightGrid(g, grp, a, a + 23, 372, 398, Yr - 1, 13)
		HK.switch(g, grp, at(a + 18.5, Yt + 4.5, 409.6, 0, -1), "Guest room " .. i)
	end
	-- landing: rails round the stair well, roof stairs (8 wide) along the south glass, the rest left open
	local co = HK.model(f, "Corridor")
	rail(co, stairHole[1], stairHole[3] - 0.2, stairHole[2], stairHole[3] - 0.2, Yt); rail(co, stairHole[1], stairHole[4] + 0.2, stairHole[2], stairHole[4] + 0.2, Yt)
	rail(co, stairHole[2] + 0.2, stairHole[3] - 0.2, stairHole[2] + 0.2, stairHole[4] + 0.2, Yt)
	HK.stairs(co, "RoofStairs", V(1540, Yt, 431.5), V(1, 0, 0), 8, Yr - Yt, C.White, M.Marble, true)
	HK.bookshelf(co, at(1556, y0, 434.75, 0, -1), 5, 5, C.DarkWood)
	HL.art(co, at(1559.5, Yt + 5.5, 410.45, 0, 1), 6, 4, 61)
	HL.art(co, at(1582.5, Yt + 5.5, 410.45, 0, 1), 6, 4, 62)
	HL.plant(co, CFrame.new(1534.5, y0, 412.5), 5); HL.plant(co, CFrame.new(1598, y0, 431), 5)
	local roofHole = { 1543, 1559.2, 427.3, 435.6 }
	lightGrid(co, "GC_Corridor", 1532, 1600, 410, 436, Yr - 1, 14, { roofHole })
	HK.switch(co, "GC_Corridor", at(1598, Yt + 4.5, 410.37, 0, 1), "Landing")
	-- roof with the helipad and a sun deck
	local rf = HK.model(f, "Roof")
	slab(rf, "Roof", 1470, 1600, 372, 436, Yr - 1, Yr, { roofHole }, C.White, M.Concrete)
	rail(rf, 1470, 372, 1600, 372, Yr); rail(rf, 1470, 436, 1600, 436, Yr); rail(rf, 1470, 372, 1470, 436, Yr); rail(rf, 1600, 372, 1600, 436, Yr)
	rail(rf, roofHole[1], roofHole[3] - 0.2, roofHole[2], roofHole[3] - 0.2, Yr); rail(rf, roofHole[1] - 0.2, roofHole[3] - 0.2, roofHole[1] - 0.2, roofHole[4] + 0.2, Yr)
	local pad = HK.P(rf, "Helipad", V(0.2, 27, 27), CFrame.new(1505, Yr + 0.1, 404) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(60, 60, 64), M.Concrete, { shape = Enum.PartType.Cylinder })
	HK.P(rf, "HeliRing", V(0.22, 25, 25), pad.CFrame, Color3.fromRGB(240, 240, 240), M.SmoothPlastic, { shape = Enum.PartType.Cylinder, nc = true })
	HK.P(rf, "HeliInner", V(0.24, 23.4, 23.4), pad.CFrame, Color3.fromRGB(60, 60, 64), M.Concrete, { shape = Enum.PartType.Cylinder, nc = true })
	for _, s in ipairs({ -1, 1 }) do HK.box(rf, "H", 1505 + s * 3.5 - 0.7, Yr + 0.2, 398, 1505 + s * 3.5 + 0.7, Yr + 0.27, 410, Color3.fromRGB(240, 200, 40), M.SmoothPlastic, { nc = true }) end
	HK.box(rf, "H", 1502.8, Yr + 0.2, 403.3, 1507.2, Yr + 0.27, 404.7, Color3.fromRGB(240, 200, 40), M.SmoothPlastic, { nc = true })
	for i = 0, 11 do
		local ang = math.rad(i * 30)
		HK.P(rf, "PadLight", V(0.6, 0.4, 0.6), CFrame.new(1505 + math.cos(ang) * 13, Yr + 0.3, 404 + math.sin(ang) * 13), Color3.fromRGB(90, 230, 120), M.Neon, { nc = true, noShadow = true })
	end
	HL.lounger(rf, at(1580, Yr, 386, 0, -1), Color3.fromRGB(245, 242, 235))
	HL.lounger(rf, at(1586.5, Yr, 386, 0, -1), Color3.fromRGB(245, 242, 235))
	HL.parasol(rf, CFrame.new(1592.8, Yr, 386), Color3.fromRGB(240, 236, 226))
	return f
end

-- the estate gate at the bottom of the private drive: on the crest road just above the hotel-suites turn (Seg_10).
-- Stone pillars with lanterns, low stone walls, two gold-topped gates that swing open (uphill) as you come near.
function GC.gate(house)
	local mt = workspace:FindFirstChild("Roads") and workspace.Roads:FindFirstChild("Mountains")
	local road = mt and mt:FindFirstChild("Rich_CrestRoad")
	local seg = road and road:FindFirstChild("Seg_10")
	if not seg then return end
	local C = HK.C
	local f = HK.model(house, "EstateGate")
	local dir = V(seg.CFrame.LookVector.X, 0, seg.CFrame.LookVector.Z).Unit
	local side = V(-dir.Z, 0, dir.X)
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { workspace.Terrain }
	local function gy(p) local h = workspace:Raycast(V(p.X, p.Y + 60, p.Z), V(0, -140, 0), rp); return h and h.Position.Y or p.Y end
	local c0 = seg.Position
	local yR = gy(c0)
	local c = V(c0.X, yR, c0.Z)
	local half, po = 11.6, 13.2
	local ironColor = Color3.fromRGB(24, 24, 26)
	local static = {}
	local function S(p) table.insert(static, p); return p end
	for _, s in ipairs({ -1, 1 }) do
		local p = c + side * (s * po)
		local g = math.min(gy(p), yR)
		local base = CFrame.fromMatrix(V(p.X, 0, p.Z), side, V(0, 1, 0))
		local h = (yR + 10.5) - (g - 3)
		S(HK.P(f, "GatePillar", V(2.8, h, 2.8), base + V(0, (g - 3) + h / 2, 0), HL.STONE, M.Limestone))
		S(HK.P(f, "PillarBand", V(3.1, 0.5, 3.1), base + V(0, yR + 8.6, 0), HL.tint(HL.STONE, 0.15), M.Limestone))
		S(HK.P(f, "PillarCap", V(3.4, 0.6, 3.4), base + V(0, yR + 10.8, 0), HL.STONE, M.Limestone))
		local ln = HL.lantern(f, base + V(0, yR + 11.1, 0), 0.4)
		for _, d in ipairs(ln:GetDescendants()) do if d:IsA("BasePart") then table.insert(static, d) end end
		local wEnd = c + side * (s * (po + 14))
		if gy(wEnd) > yR - 4 and gy(c + side * (s * (po + 7))) > yR - 4 then
			local mid = c + side * (s * (po + 7.9))
			local gw = math.min(gy(mid), gy(wEnd), g)
			local wh = (yR + 4.2) - (gw - 2)
			S(HK.P(f, "GateWall", V(10.8, wh, 1.4), CFrame.fromMatrix(V(mid.X, (gw - 2) + wh / 2, mid.Z), side, V(0, 1, 0)), HL.STONE, M.Limestone))
			S(HK.P(f, "GateWallCap", V(11.0, 0.35, 1.8), CFrame.fromMatrix(V(mid.X, yR + 4.35, mid.Z), side, V(0, 1, 0)), HL.tint(HL.STONE, 0.15), M.Limestone))
		end
		-- the gate leaf: from the pillar to the middle, hinged at the pillar
		local hingePos = c + side * (s * half) + V(0, 0.5, 0)
		local along = -side * s
		local L = half - 0.05
		local m = HK.model(f, s < 0 and "GateLeft" or "GateRight")
		local hcf = CFrame.lookAt(hingePos, hingePos + along)
		local hinge = HK.P(m, "Hinge", V(0.3, 8, 0.3), hcf * CFrame.new(0, 4, 0), ironColor, M.Metal, { t = 1, nc = true })
		for _, y in ipairs({ 0.35, 1.7, 7.4 }) do HK.P(m, "Rail", V(0.3, 0.3, L), hcf * CFrame.new(0, y, -L / 2), ironColor, M.Metal) end
		HK.P(m, "Stile", V(0.4, 7.6, 0.4), hcf * CFrame.new(0, 3.9, -0.2), ironColor, M.Metal)
		HK.P(m, "Stile", V(0.4, 7.6, 0.4), hcf * CFrame.new(0, 3.9, -L + 0.2), ironColor, M.Metal)
		for t = 1.1, L - 0.6, 0.9 do
			HK.P(m, "Bar", V(0.16, 7.2, 0.16), hcf * CFrame.new(0, 3.95, -t), ironColor, M.Metal)
			HL.ball(m, "Finial", 0.32, hcf * CFrame.new(0, 7.75, -t), HL.GOLD, M.Metal, { nc = true })
		end
		HL.ball(m, "Crest", 1.4, hcf * CFrame.new(0, 4.6, -L * 0.55), HL.GOLD, M.Metal, { nc = true })
		m.PrimaryPart = hinge
		local ang = (-hcf.RightVector):Dot(dir) > 0 and 90 or -90
		m:SetAttribute("OpenCF", hinge.CFrame * CFrame.Angles(0, math.rad(ang), 0))
		m:SetAttribute("Mode", "Auto"); m:SetAttribute("Range", 22)
		CS:AddTag(m, "HC_Door")
	end
	-- name plaque on the left pillar, facing down the hill (the way you arrive)
	local pp = c + side * (-po) - dir * 1.45
	local plaque = HK.P(f, "NamePlaque", V(2.4, 1.0, 0.15), CFrame.lookAt(V(pp.X, yR + 6, pp.Z), V(pp.X, yR + 6, pp.Z) - dir), C.Dark, M.Metal)
	local sg = Instance.new("SurfaceGui"); sg.Face = Enum.NormalId.Front; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 60; sg.Parent = plaque
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = "THE GLASS CROWN"; t.Font = Enum.Font.GothamMedium
	t.TextColor3 = C.Gold; t.TextScaled = true; t.Parent = sg
	table.insert(static, plaque)
	-- road decoration (kerbs, lamps, walls) in the way of the pillars or walls goes to a backup
	local bk = game.ServerStorage:FindFirstChild("HighcrestBackup") or Instance.new("Folder")
	bk.Name = "HighcrestBackup"; bk.Parent = game.ServerStorage
	local op = OverlapParams.new(); op.FilterType = Enum.RaycastFilterType.Include; op.FilterDescendantsInstances = { road }
	for _, p in ipairs(static) do
		for _, q in ipairs(workspace:GetPartsInPart(p, op)) do
			if not q.Name:match("^Seg_") and q.Transparency < 1 then
				local holder = q.Parent:IsA("Model") and q.Parent ~= road and q.Parent.Parent ~= road and q.Parent or q
				holder:SetAttribute("FromPath", holder:GetFullName())
				holder.Parent = bk
			end
		end
	end
	return f
end

function HH.build(name)
	if name == "GlassCrown" then
		local house = root("GlassCrown")
		GC.garage(house); GC.main(house); GC.deck(house); GC.outside(house); GC.top(house); GC.gate(house)
		return house
	end
end
HH.root = root
return HH
