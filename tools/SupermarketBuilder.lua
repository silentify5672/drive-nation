-- SupermarketBuilder: makes Big Basket walk-in (developer tool used by Claude).
-- Run: require(game.ServerStorage.DevTools.SupermarketBuilder:Clone()).build()   (safe to run again)
-- The old solid Body part is swapped for walls + roof (same look outside); the glass atrium gets automatic
-- sliding doors (ServerScriptService.TownLife opens them when someone walks up). Inside: tiled floor,
-- ceiling lights, 14 shelf units in 7 aisles, fridges along the back, fruit & veg tables, a bakery corner,
-- 4 checkouts (the cashiers are added by TownLife; prompt Interact = "Groceries").
local CollectionService = game:GetService("CollectionService")
local B = {}
local V = Vector3.new
local rgb = Color3.fromRGB

local X0, X1, Z0, Z1, H = -352, -202, -75, 15, 20 -- the building
local FLOOR = 0.5

local function part(parent, name, size, cf, colour, mat, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
	p.Color = colour
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end
local function box(parent, name, x0, x1, y0, y1, z0, z1, colour, mat)
	return part(parent, name, V(x1 - x0, y1 - y0, z1 - z0), V((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), colour, mat)
end
local function sign(p, face, text, colour, font)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0.2
	sg.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Font = font or Enum.Font.GothamBlack
	t.TextColor3 = colour
	t.Text = text
	t.Parent = sg
end

local PRODUCT = {
	{ rgb(220, 60, 50), rgb(250, 200, 50), rgb(60, 140, 220) },  -- cereal boxes
	{ rgb(240, 240, 235), rgb(90, 170, 80), rgb(230, 120, 40) }, -- tins
	{ rgb(150, 80, 170), rgb(240, 150, 180), rgb(250, 250, 250) }, -- snacks
	{ rgb(60, 110, 60), rgb(200, 40, 40), rgb(240, 210, 120) },  -- bottles
	{ rgb(100, 70, 50), rgb(230, 230, 220), rgb(70, 140, 200) }, -- household
}
local AISLES = { "Bakery & Cereal", "Tins & Pasta", "Snacks & Sweets", "Drinks", "Household", "Health & Beauty", "Pet & Baby" }

-- a double-sided shelf unit along X (length L) at (cx, cz)
local function shelf(parent, cx, cz, L, set)
	local m = Instance.new("Model"); m.Name = "Shelf"; m.Parent = parent
	local grey = rgb(205, 208, 212)
	part(m, "Base", V(L, 0.6, 3.4), V(cx, FLOOR + 0.3, cz), rgb(90, 92, 98))
	part(m, "Back", V(L, 6.4, 0.3), V(cx, FLOOR + 3.6, cz), grey, Enum.Material.Metal)
	part(m, "Top", V(L, 0.3, 3.4), V(cx, FLOOR + 6.95, cz), grey, Enum.Material.Metal)
	for _, e in { -1, 1 } do part(m, "End", V(0.3, 6.8, 3.4), V(cx + e * L / 2, FLOOR + 3.4, cz), grey, Enum.Material.Metal) end
	local cols = PRODUCT[set]
	for lvl = 0, 2 do
		local y = FLOOR + 1.0 + lvl * 2
		for _, s in { -1, 1 } do
			part(m, "Board", V(L - 0.4, 0.15, 1.4), V(cx, y - 0.1, cz + s * 0.85), grey, Enum.Material.Metal).CanCollide = false
			-- two blocks of products per level and side, different colours
			for k = 0, 1 do
				local c = cols[(lvl + k + (s > 0 and 1 or 0)) % #cols + 1]
				local w = L / 2 - 0.6
				local p = part(m, "Goods", V(w, 1.5 - (k * 0.3), 1.1), V(cx - L / 4 + k * L / 2, y + 0.7 - k * 0.15, cz + s * 0.85), c)
				p.CanCollide = false
			end
		end
	end
	return m
end

function B.build()
	local sm = workspace.Town.OtherBuildings.Supermarket
	local old = sm:FindFirstChild("Body")
	local wallColour = old and old.Color or rgb(235, 235, 230)
	if old then old:Destroy() end
	for _, n in { "Shell", "Inside" } do local o = sm:FindFirstChild(n) if o then o:Destroy() end end
	local shell = Instance.new("Model"); shell.Name = "Shell"; shell.Parent = sm
	local inside = Instance.new("Model"); inside.Name = "Inside"; inside.Parent = sm
	---------------- shell
	box(shell, "Floor", X0, X1, 0, FLOOR, Z0, Z1, rgb(232, 230, 224), Enum.Material.Marble)
	box(shell, "Roof", X0, X1, H - 0.8, H, Z0, Z1, wallColour)
	box(shell, "Ceiling", X0 + 1, X1 - 1, H - 1.1, H - 0.8, Z0 + 1, Z1 - 1, rgb(245, 245, 242))
	box(shell, "WallBack", X0, X0 + 1, 0, H, Z0, Z1, wallColour)
	box(shell, "WallNorth", X0, X1, 0, H, Z0, Z0 + 1, wallColour)
	box(shell, "WallSouth", X0, X1, 0, H, Z1 - 1, Z1, wallColour)
	-- front (east) wall with the opening behind the glass atrium (z -45..-15, up to y 12)
	box(shell, "WallFront", X1 - 1, X1, 0, H, Z0, -45, wallColour)
	box(shell, "WallFront", X1 - 1, X1, 0, H, -15, Z1, wallColour)
	box(shell, "WallFront", X1 - 1, X1, 12, H, -45, -15, wallColour)
	-- inside wall colour band
	box(shell, "Band", X0 + 1, X0 + 1.2, 8, 10, Z0 + 1, Z1 - 1, rgb(60, 150, 80))
	box(shell, "Band", X0 + 1, X1 - 1, 8, 10, Z0 + 1, Z0 + 1.2, rgb(60, 150, 80))
	box(shell, "Band", X0 + 1, X1 - 1, 8, 10, Z1 - 1.2, Z1 - 1, rgb(60, 150, 80))
	-- atrium: glass sides and front with a door opening (z -34..-26)
	local atr = sm:FindFirstChild("Atrium")
	if atr then atr:Destroy() end
	local glassC = rgb(140, 185, 215)
	local function glass(name, x0, x1, y0, y1, z0, z1)
		local g = box(shell, name, x0, x1, y0, y1, z0, z1, glassC, Enum.Material.Glass)
		g.Transparency = 0.55
		return g
	end
	glass("AtriumSide", X1, X1 + 6, FLOOR, 12, -45.3, -45)
	glass("AtriumSide", X1, X1 + 6, FLOOR, 12, -15, -14.7)
	glass("AtriumFront", X1 + 5.7, X1 + 6, FLOOR, 12, -45, -34)
	glass("AtriumFront", X1 + 5.7, X1 + 6, FLOOR, 12, -26, -15)
	glass("AtriumFront", X1 + 5.7, X1 + 6, 9, 12, -34, -26)
	box(shell, "AtriumFloor", X1, X1 + 6, 0, FLOOR, -45, -15, rgb(200, 200, 196), Enum.Material.Slate)
	box(shell, "Mat", X1 - 4, X1 + 5, FLOOR, FLOOR + 0.05, -33, -27, rgb(60, 60, 64), Enum.Material.Fabric).CanCollide = false
	-- sliding doors (TownLife slides them open: attribute OpenOffset)
	for _, s in { -1, 1 } do
		local d = glass("SlidingDoor", X1 + 5.75, X1 + 5.95, FLOOR, 9, -30 + s * 4 - 2, -30 + s * 4 + 2)
		d.Transparency = 0.35
		d:SetAttribute("ClosedCF", d.CFrame)
		d:SetAttribute("OpenOffset", V(0, 0, s * 3.8))
		CollectionService:AddTag(d, "AutoDoor")
	end
	local sensor = part(shell, "DoorSensor", V(1, 1, 1), V(X1 + 3, 3, -30), glassC)
	sensor.Transparency = 1; sensor.CanCollide = false; sensor.CanQuery = false
	-- the old window strip on the front stuck out past the corner of the building
	local ws = sm:FindFirstChild("WindowStrip")
	if ws then ws.Size = V(26, ws.Size.Y, ws.Size.Z); ws.Position = V(ws.Position.X, ws.Position.Y, -60) end
	---------------- ceiling lights
	for x = X0 + 15, X1 - 10, 22 do
		for z = Z0 + 12, Z1 - 8, 20 do
			local l = box(inside, "CeilingLight", x - 4, x + 4, H - 1.3, H - 1.1, z - 1, z + 1, rgb(255, 255, 250), Enum.Material.Neon)
			l.CanCollide = false
			local sl = Instance.new("SurfaceLight"); sl.Face = Enum.NormalId.Bottom; sl.Range = 24; sl.Brightness = 1.4; sl.Angle = 140; sl.Color = rgb(255, 250, 240); sl.Parent = l
		end
	end
	---------------- aisles: 7 rows x 2 units
	local rows = { -63, -51, -39, -27, -15, -3, 9 }
	for i, z in rows do
		shelf(inside, -288, z, 24, (i - 1) % #PRODUCT + 1)
		shelf(inside, -256, z, 24, i % #PRODUCT + 1)
		-- hanging aisle sign
		local sgp = box(inside, "AisleSign", -273, -270, 11, 13, z - 0.1, z + 0.1, rgb(60, 150, 80))
		sgp.CanCollide = false
		sign(sgp, Enum.NormalId.Front, AISLES[i] or "", rgb(255, 255, 255), Enum.Font.GothamBold)
		sign(sgp, Enum.NormalId.Back, AISLES[i] or "", rgb(255, 255, 255), Enum.Font.GothamBold)
		sgp.Size = V(10, 1.6, 0.2); sgp.Position = V(-272, 12, z + 6)
		box(inside, "SignWire", -272.05, -271.95, 12.8, H - 1.1, z + 5.95, z + 6.05, rgb(60, 60, 64)).CanCollide = false
	end
	---------------- fridges along the back wall
	for z = Z0 + 4, Z1 - 8, 10 do
		local f = box(inside, "Fridge", X0 + 1, X0 + 4, FLOOR, 8, z, z + 9.6, rgb(220, 222, 226), Enum.Material.Metal)
		local g = box(inside, "FridgeGlass", X0 + 4, X0 + 4.2, FLOOR + 0.6, 7.6, z + 0.3, z + 9.3, rgb(190, 225, 245), Enum.Material.Glass)
		g.Transparency = 0.5
		for lvl = 0, 3 do
			local c = ({ rgb(250, 250, 245), rgb(240, 200, 60), rgb(220, 60, 60), rgb(80, 160, 220) })[lvl + 1]
			box(inside, "Chilled", X0 + 2, X0 + 3.6, FLOOR + 0.8 + lvl * 1.7, FLOOR + 2 + lvl * 1.7, z + 0.6, z + 9, c).CanCollide = false
		end
		local lt = Instance.new("SurfaceLight"); lt.Face = Enum.NormalId.Right; lt.Range = 8; lt.Brightness = 0.6; lt.Color = rgb(210, 235, 255); lt.Parent = g
	end
	local fs = box(inside, "FridgeSign", X0 + 1, X0 + 1.2, 9, 11, -40, -20, rgb(40, 110, 190))
	sign(fs, Enum.NormalId.Right, "DAIRY · CHILLED · FROZEN", rgb(255, 255, 255))
	---------------- fruit & veg tables
	local fruit = { rgb(220, 40, 40), rgb(250, 160, 30), rgb(250, 220, 60), rgb(90, 170, 60), rgb(130, 60, 140), rgb(200, 120, 70) }
	for i, z in { -60, -40, -20, 0 } do
		local cx = -326
		box(inside, "Stand", cx - 6, cx + 6, FLOOR, FLOOR + 2.6, z - 3, z + 3, rgb(140, 100, 60), Enum.Material.Wood)
		for k = 0, 3 do
			local c = fruit[(i + k) % #fruit + 1]
			local crate = box(inside, "Crate", cx - 6 + k * 3 + 0.2, cx - 3 + k * 3 - 0.2, FLOOR + 2.6, FLOOR + 3.4, z - 2.6, z + 2.6, rgb(170, 125, 75), Enum.Material.Wood)
			-- a heap of fruit
			for n = 0, 2 do
				local f = part(inside, "Fruit", V(1, 1, 1), V(cx - 4.5 + k * 3, FLOOR + 3.6 + (n == 1 and 0.4 or 0), z - 1.4 + n * 1.4), c, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
				f.CanCollide = false
			end
		end
	end
	local fv = box(inside, "ProduceSign", -330, -322, 11, 13, -71, -70.8, rgb(60, 150, 80))
	sign(fv, Enum.NormalId.Back, "FRESH FRUIT & VEG", rgb(255, 255, 255))
	---------------- bakery corner (north-east)
	box(inside, "BakeryCounter", -244, -228, FLOOR, FLOOR + 3.6, -73, -68, rgb(150, 100, 60), Enum.Material.Wood)
	local bg = box(inside, "BakeryGlass", -244, -228, FLOOR + 3.6, FLOOR + 5, -68.3, -68, rgb(200, 225, 240), Enum.Material.Glass)
	bg.Transparency = 0.5
	for k = 0, 7 do
		local loaf = part(inside, "Bread", V(1.6, 0.8, 1), V(-243 + k * 2, FLOOR + 4.1, -70.5), rgb(200, 150, 80), Enum.Material.SmoothPlastic)
		loaf.CanCollide = false
	end
	local bks = box(inside, "BakerySign", -244, -228, 9, 11, -73.9, -73.7, rgb(150, 90, 50))
	sign(bks, Enum.NormalId.Back, "IN-STORE BAKERY", rgb(255, 240, 200))
	---------------- checkouts by the door (2 each side of the entrance lobby)
	for _, z in { -62, -53, -7, 2 } do
		local c = Instance.new("Model"); c.Name = "Checkout"; c.Parent = inside
		box(c, "Desk", -226, -214, FLOOR, FLOOR + 3, z, z + 2.6, rgb(70, 72, 80))
		local belt = box(c, "Belt", -225.5, -217, FLOOR + 3, FLOOR + 3.1, z + 0.4, z + 2.2, rgb(30, 30, 32), Enum.Material.Fabric)
		box(c, "Till", -216.5, -214.5, FLOOR + 3, FLOOR + 4.4, z + 0.4, z + 2.2, rgb(40, 40, 46), Enum.Material.Metal)
		local num = box(c, "LaneLight", -215.6, -215.4, FLOOR + 3, FLOOR + 8, z + 1.2, z + 1.4, rgb(60, 60, 64), Enum.Material.Metal)
		local lamp = part(c, "LaneNumber", V(1.2, 1.2, 0.3), V(-215.5, FLOOR + 8.4, z + 1.3), rgb(60, 150, 80), Enum.Material.Neon)
		local spot = part(c, "CashierSpot", V(1, 1, 1), CFrame.lookAt(V(-220, FLOOR + 3.2, z + 4), V(-220, FLOOR + 3.2, z)), rgb(255, 255, 255))
		spot.Transparency = 1; spot.CanCollide = false; spot.CanQuery = false
		belt:SetAttribute("Interact", "Groceries")
		CollectionService:AddTag(belt, "Interact")
	end
	-- baskets + trolleys by the door
	for k = 0, 2 do
		local t = box(inside, "Trolley", -212, -208, FLOOR + 0.5, FLOOR + 3.5, -72 + k * 1.2, -71 + k * 1.2, rgb(180, 185, 190), Enum.Material.DiamondPlate)
		t.Transparency = 0.2
	end
	box(inside, "Baskets", -211, -209, FLOOR, FLOOR + 2.5, 10, 12, rgb(220, 50, 50))
	local wel = box(inside, "Welcome", -203, -202.8, 12.5, 15, -42, -18, rgb(60, 150, 80))
	sign(wel, Enum.NormalId.Left, "WELCOME TO BIG BASKET", rgb(255, 255, 255))
	return "ok"
end

return B
