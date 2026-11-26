-- TownLifeBuilder: builds the small interactive bits around town and marks the things you can use.
-- Developer tool used by Claude. Run: require(game.ServerStorage.DevTools.TownLifeBuilder:Clone()).build()
-- Safe to run again (it removes what it built before).
--   * Central Park: a fountain where the two paths cross, and ducks on the pond (plus a feeding spot)
--   * Vending machines: spawn plaza and the parcel depot
--   * FuelUp petrol station: 6 pump bays (full service) and the attendant's spot
--   * Marks (tag "Interact" + attribute Interact = kind) on: ATM, ice freezer, air post, both fountains,
--     shop doors (ShopName = the sign), house front doors. ServerScriptService.TownLife adds the prompts.

local CollectionService = game:GetService("CollectionService")
local B = {}
local V = Vector3.new
local rgb = Color3.fromRGB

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
local UP = CFrame.Angles(0, 0, math.rad(90)) -- turns a cylinder upright
local function disc(parent, name, d, h, pos, colour, mat)
	return part(parent, name, V(h, d, d), CFrame.new(pos) * UP, colour, mat, Enum.PartType.Cylinder)
end
local function mark(p, kind, attrs)
	p:SetAttribute("Interact", kind)
	for k, v in attrs or {} do p:SetAttribute(k, v) end
	CollectionService:AddTag(p, "Interact")
end
local function sound(parent, id, vol, looped, maxDist)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. id
	s.Volume = vol
	s.Looped = looped or false
	s.RollOffMaxDistance = maxDist or 60
	s.RollOffMinDistance = 6
	s.Parent = parent
	if looped then s.Playing = true end
	return s
end

---------------------------------------------------------------- park fountain
local function buildFountain(park)
	local old = park:FindFirstChild("Fountain") if old then old:Destroy() end
	local m = Instance.new("Model"); m.Name = "Fountain"; m.Parent = park
	local c = V(240, 0.395, -352)
	local stone = rgb(214, 208, 196)
	disc(m, "Plaza", 30, 0.12, c + V(0, 0.06, 0), rgb(196, 188, 172), Enum.Material.Slate)
	disc(m, "PlazaEdge", 31, 0.08, c + V(0, 0.02, 0), rgb(150, 140, 125), Enum.Material.Slate)
	local basin = disc(m, "Basin", 16, 1.8, c + V(0, 0.9, 0), stone, Enum.Material.Marble)
	local water = disc(m, "Water", 14.4, 0.12, c + V(0, 1.86, 0), rgb(85, 170, 225), Enum.Material.SmoothPlastic)
	water.Transparency = 0.15; water.Reflectance = 0.15
	water.CanCollide = false
	disc(m, "Column", 2.2, 3.2, c + V(0, 3.3, 0), stone, Enum.Material.Marble)
	disc(m, "Bowl", 7, 0.7, c + V(0, 5.2, 0), stone, Enum.Material.Marble)
	local bw = disc(m, "BowlWater", 6.2, 0.1, c + V(0, 5.58, 0), rgb(85, 170, 225), Enum.Material.SmoothPlastic)
	bw.Transparency = 0.15; bw.Reflectance = 0.15; bw.CanCollide = false
	disc(m, "Stem", 0.9, 1.6, c + V(0, 6.4, 0), stone, Enum.Material.Marble)
	local top = part(m, "SpoutTop", V(1.2, 1.2, 1.2), CFrame.new(c + V(0, 7.4, 0)), rgb(170, 160, 120), Enum.Material.Metal, Enum.PartType.Ball)
	-- water: a jet out of the top, and a curtain dripping off the bowl
	local jet = Instance.new("ParticleEmitter")
	jet.Name = "Jet"
	jet.Color = ColorSequence.new(rgb(200, 230, 255))
	jet.LightEmission = 0.3
	jet.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0.3) })
	jet.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.9) })
	jet.Lifetime = NumberRange.new(0.9, 1.1)
	jet.Speed = NumberRange.new(9, 11)
	jet.SpreadAngle = Vector2.new(10, 10)
	jet.Acceleration = V(0, -28, 0)
	jet.Rate = 120
	jet.EmissionDirection = Enum.NormalId.Top
	jet.Parent = top
	local bowl = m.Bowl
	local drip = Instance.new("ParticleEmitter")
	drip.Name = "Curtain"
	drip.Color = ColorSequence.new(rgb(200, 230, 255))
	drip.LightEmission = 0.2
	drip.Size = NumberSequence.new(0.25)
	drip.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.9) })
	drip.Lifetime = NumberRange.new(0.45, 0.6)
	drip.Speed = NumberRange.new(0.5, 1)
	drip.Acceleration = V(0, -25, 0)
	drip.Rate = 80
	drip.Shape = Enum.ParticleEmitterShape.Cylinder
	drip.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	drip.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	drip.Parent = bowl
	sound(top, 9120552550, 0.35, true, 70)
	-- small plaque
	local plaque = part(m, "Plaque", V(3.2, 1.4, 0.3), CFrame.new(c + V(0, 1.1, 8.25)), rgb(120, 95, 60), Enum.Material.Wood)
	local sg = Instance.new("SurfaceGui"); sg.Face = Enum.NormalId.Back; sg.CanvasSize = Vector2.new(320, 140); sg.LightInfluence = 0.5; sg.Parent = plaque
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextScaled = true
	t.Font = Enum.Font.GothamBold; t.TextColor3 = rgb(255, 235, 190); t.Text = "WISHING FOUNTAIN\nToss a coin, make a wish"; t.Parent = sg
	mark(basin, "Fountain")
	return m
end

---------------------------------------------------------------- ducks
local function buildDucks(park)
	local old = park:FindFirstChild("Ducks") if old then old:Destroy() end
	local pond = park:FindFirstChild("Pond")
	if not pond then return end
	local m = Instance.new("Model"); m.Name = "Ducks"; m.Parent = park
	local c = pond.Position
	local r = math.min(pond.Size.Y, pond.Size.Z) / 2
	local waterY = c.Y + pond.Size.X / 2
	m:SetAttribute("Centre", V(c.X, waterY, c.Z))
	m:SetAttribute("Radius", r)
	local looks = {
		{ body = rgb(140, 110, 80), head = rgb(30, 90, 45), ring = true }, -- mallard
		{ body = rgb(150, 120, 90), head = rgb(140, 110, 80) }, -- female mallard
		{ body = rgb(245, 245, 240), head = rgb(245, 245, 240) }, -- white duck
		{ body = rgb(140, 110, 80), head = rgb(30, 90, 45), ring = true },
		{ body = rgb(250, 220, 90), head = rgb(250, 220, 90), small = true }, -- duckling
	}
	for i, lk in looks do
		local d = Instance.new("Model"); d.Name = "Duck" .. i
		local s = lk.small and 0.6 or 1
		local a = (i / #looks) * math.pi * 2
		local p = V(c.X + math.cos(a) * r * 0.5, waterY + 0.35 * s, c.Z + math.sin(a) * r * 0.5)
		local cf = CFrame.lookAt(p, p + V(-math.sin(a), 0, math.cos(a)))
		local body = part(d, "Body", V(1.5, 1, 2.3) * s, cf, lk.body)
		local bm = Instance.new("SpecialMesh"); bm.MeshType = Enum.MeshType.Sphere; bm.Parent = body
		local tail = part(d, "Tail", V(0.9, 0.5, 0.7) * s, cf * CFrame.new(0, 0.3 * s, 1.1 * s) * CFrame.Angles(math.rad(25), 0, 0), lk.body)
		local tm = Instance.new("SpecialMesh"); tm.MeshType = Enum.MeshType.Sphere; tm.Parent = tail
		part(d, "Neck", V(0.5, 0.7, 0.5) * s, cf * CFrame.new(0, 0.55 * s, -0.75 * s), lk.head)
		part(d, "Head", V(0.85, 0.85, 0.85) * s, cf * CFrame.new(0, 1.0 * s, -0.9 * s), lk.head, nil, Enum.PartType.Ball)
		part(d, "Beak", V(0.35, 0.18, 0.55) * s, cf * CFrame.new(0, 0.92 * s, -1.45 * s), rgb(245, 160, 40))
		for _, x in { -1, 1 } do part(d, "Eye", V(0.12, 0.12, 0.12) * s, cf * CFrame.new(x * 0.36 * s, 1.1 * s, -1.15 * s), rgb(15, 15, 15)) end
		if lk.ring then part(d, "Ring", V(0.55, 0.12, 0.55) * s, cf * CFrame.new(0, 0.62 * s, -0.78 * s), rgb(240, 240, 240)) end
		for _, x in d:GetChildren() do x.CanCollide = false; x.CanQuery = false; x.CastShadow = false end
		d.PrimaryPart = body
		d:SetAttribute("Offset", 0.35 * s)
		d.Parent = m
	end
	-- feeding spot on the west bank (next to the path)
	local spot = part(m, "FeedSpot", V(2, 1, 2), CFrame.new(c.X - r - 1.5, 2, c.Z), rgb(255, 255, 255))
	spot.Transparency = 1; spot.CanCollide = false; spot.CanQuery = false
	mark(spot, "Ducks")
	-- a little sign
	local post = part(m, "SignPost", V(0.3, 3, 0.3), CFrame.new(c.X - r - 3, 1.9, c.Z + 2.5), rgb(110, 80, 50), Enum.Material.Wood)
	local board = part(m, "SignBoard", V(0.2, 1.4, 2.6), CFrame.new(c.X - r - 3, 3.6, c.Z + 2.5), rgb(240, 235, 220), Enum.Material.Wood)
	local sg = Instance.new("SurfaceGui"); sg.Face = Enum.NormalId.Left; sg.CanvasSize = Vector2.new(260, 140); sg.LightInfluence = 0.5; sg.Parent = board
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextScaled = true
	t.Font = Enum.Font.GothamBold; t.TextColor3 = rgb(40, 70, 40); t.Text = "🦆 DUCK POND\nPlease feed us!"; t.Parent = sg
end

---------------------------------------------------------------- vending machines
local BRANDS = {
	FIZZ = { body = rgb(200, 35, 40), trim = rgb(250, 250, 250), cans = { rgb(220, 40, 40), rgb(250, 200, 30), rgb(60, 160, 70), rgb(240, 120, 30) } },
	AQUA = { body = rgb(30, 110, 200), trim = rgb(230, 245, 255), cans = { rgb(120, 200, 255), rgb(250, 250, 250), rgb(90, 220, 200), rgb(160, 120, 230) } },
}
local function vending(parent, name, cf, brandName)
	local br = BRANDS[brandName]
	local m = Instance.new("Model"); m.Name = name; m.Parent = parent
	-- cf: position on the ground, looking out of the front. Seen from the front: window on the left,
	-- buttons on the right (the machine's own -X side is the viewer's right).
	local base = cf * CFrame.new(0, 3.5, 0)
	local WX = 0.55 -- window centre (viewer's left)
	local PX = -1.45 -- button column (viewer's right)
	local body = part(m, "Body", V(4.2, 7, 2), base * CFrame.new(0, 0, 0.4), br.body)
	part(m, "PanelBlock", V(1.3, 7, 0.8), base * CFrame.new(PX, 0, -1.0), br.body)
	part(m, "BottomBlock", V(2.9, 1.4, 0.8), base * CFrame.new(WX - 0.05, -2.8, -1.0), br.body)
	part(m, "TopBlock", V(2.9, 1.1, 0.8), base * CFrame.new(WX - 0.05, 2.95, -1.0), br.body)
	part(m, "SideStrip", V(0.12, 7, 0.8), base * CFrame.new(2.04, 0, -1.0), br.body)
	part(m, "Top", V(4.3, 0.3, 2.9), base * CFrame.new(0, 3.6, -0.05), br.trim)
	local sign = part(m, "Sign", V(2.7, 0.9, 0.1), base * CFrame.new(WX - 0.05, 2.95, -1.42), br.trim)
	local sg = Instance.new("SurfaceGui"); sg.Face = Enum.NormalId.Front; sg.CanvasSize = Vector2.new(300, 100); sg.LightInfluence = 0; sg.Brightness = 1.5; sg.Parent = sign
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextScaled = true
	t.Font = Enum.Font.GothamBlack; t.TextColor3 = br.body; t.Text = brandName == "FIZZ" and "FIZZ!" or "AquaPure"; t.Parent = sg
	-- window with rows of cans behind it
	part(m, "Back", V(2.8, 4.5, 0.1), base * CFrame.new(WX, 0.15, -0.65), rgb(30, 30, 35))
	for row = 0, 3 do
		part(m, "Shelf", V(2.7, 0.08, 0.7), base * CFrame.new(WX, -1.75 + row * 1.1, -1.0), rgb(180, 180, 185), Enum.Material.Metal)
		for col = 0, 3 do
			local can = part(m, "Can", V(0.75, 0.42, 0.42), base * CFrame.new(WX - 1.0 + col * 0.66, -1.35 + row * 1.1, -1.0) * UP, br.cans[(row + col) % 4 + 1], Enum.Material.Metal, Enum.PartType.Cylinder)
			can.CanCollide = false
		end
	end
	local glass = part(m, "Glass", V(2.8, 4.5, 0.08), base * CFrame.new(WX, 0.15, -1.38), rgb(200, 225, 240), Enum.Material.Glass)
	glass.Transparency = 0.7
	-- buttons, coin slot, tray
	part(m, "Panel", V(0.9, 3, 0.1), base * CFrame.new(PX, 0.6, -1.41), rgb(35, 35, 40))
	for k = 0, 3 do part(m, "Button", V(0.45, 0.3, 0.08), base * CFrame.new(PX, 1.6 - k * 0.5, -1.46), br.cans[k + 1], Enum.Material.Neon) end
	part(m, "CoinSlot", V(0.15, 0.4, 0.06), base * CFrame.new(PX, -0.6, -1.46), rgb(200, 200, 205), Enum.Material.Metal)
	local tray = part(m, "Tray", V(2.4, 0.8, 0.12), base * CFrame.new(WX - 0.05, -2.75, -1.42), rgb(20, 20, 22))
	tray:SetAttribute("Drop", true)
	local light = Instance.new("PointLight"); light.Range = 8; light.Brightness = 0.8; light.Color = rgb(230, 240, 255); light.Parent = glass
	sound(body, 171186876, 0.12, true, 18) -- quiet hum
	mark(body, "Vend", { Brand = brandName })
	return m
end

local function freeAt(cf, size)
	local op = OverlapParams.new()
	for _, h in workspace:GetPartBoundsInBox(cf, size, op) do
		if h.CanCollide and h.Size.Y > 0.6 then return false end
	end
	return true
end

local function buildVending()
	local folder = workspace.Town:FindFirstChild("VendingMachines")
	if folder then folder:Destroy() end
	folder = Instance.new("Folder"); folder.Name = "VendingMachines"; folder.Parent = workspace.Town
	local placed = {}
	-- spawn plaza: look along the west edge (inside the hedge) for a free spot, facing into the plaza
	for _, x in { -127, -125, -123 } do
		if #placed > 0 then break end
		for z = -975, -905, 3 do
			local a = CFrame.lookAt(V(x, 0.3, z), V(x + 1, 0.3, z))
			local b = a * CFrame.new(-4.6, 0, 0)
			if freeAt(a * CFrame.new(0, 3.6, 0), V(4.6, 6.8, 3.2)) and freeAt(b * CFrame.new(0, 3.6, 0), V(4.6, 6.8, 3.2)) then
				vending(folder, "Vending_Plaza1", a, "FIZZ")
				vending(folder, "Vending_Plaza2", b, "AQUA")
				table.insert(placed, string.format("plaza (%d,%d)", x, z))
				break
			end
		end
	end
	-- parcel depot: against the warehouse wall
	local d = CFrame.lookAt(V(172, 0.2, -557.6), V(172, 0.2, -550))
	vending(folder, "Vending_Depot", d, "FIZZ")
	table.insert(placed, "depot")
	return placed
end

---------------------------------------------------------------- petrol station
local function buildFuel()
	local st = workspace.Town.OtherBuildings.PetrolStation
	for _, c in st:GetChildren() do if c.Name == "FuelBay" or c.Name == "AttendantSpot" then c:Destroy() end end
	local bays = {
		{ x = 41.5, island = 49, side = -1 }, { x = 56, island = 49, side = 1 }, { x = 70, island = 63, side = 1 },
	}
	for _, b in bays do
		for _, pz in { -578, -592 } do
			local p = part(st, "FuelBay", V(6, 1, 12), CFrame.new(b.x, 3, pz), rgb(255, 255, 255))
			p.Transparency = 1; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
			mark(p, "FuelBay", { IslandX = b.island, Side = b.side, PumpZ = pz })
		end
	end
	local spot = part(st, "AttendantSpot", V(1, 1, 1), CFrame.lookAt(V(49, 3.2, -569.2), V(49, 3.2, -560)), rgb(255, 255, 255))
	spot.Transparency = 1; spot.CanCollide = false; spot.CanQuery = false
	for _, c in st:GetChildren() do
		if c.Name == "ATM" then mark(c, "ATM") end
		if c.Name == "IceFreezer" then mark(c, "IceLolly") end
		if c.Name == "AirPost" then mark(c, "Tyres") end
	end
end

---------------------------------------------------------------- shops and houses
local function markShops()
	local n = 0
	for _, s in workspace.Town.Shops:GetChildren() do
		local name
		for _, d in s:GetDescendants() do if d:IsA("TextLabel") and d.Text ~= "" then name = d.Text break end end
		local door = s:FindFirstChild("Door") or s:FindFirstChild("DoorSurround")
		if name and door and door:IsA("BasePart") then
			mark(door, name == "Bank" and "ATM" or "Shop", { ShopName = name })
			n += 1
		end
	end
	return n
end
local function markHouses()
	-- the same homes the delivery jobs use: Town.Houses and every area's Homes folder (some have two front doors)
	local n = 0
	local homes = {}
	for _, h in (workspace.Town:FindFirstChild("Houses") and workspace.Town.Houses:GetChildren() or {}) do table.insert(homes, h) end
	for _, area in workspace.Town:GetChildren() do
		if area:FindFirstChild("Homes") then for _, h in area.Homes:GetChildren() do table.insert(homes, h) end end
	end
	for _, h in homes do
		for _, d in h:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "Door" then mark(d, "Doorbell"); n += 1 end
		end
	end
	return n
end

---------------------------------------------------------------- High Street pocket square (where the barber was)
-- paving, planters, a tree, two benches you can sit on, a busker with a guitar case (tip them) and a bin
local function buildSquare()
	local old = workspace.Town.Shops:FindFirstChild("Shop_11")
	if old then old:Destroy() end -- the barber shop (creator didn't want it)
	local prev = workspace.Town:FindFirstChild("PocketSquare") if prev then prev:Destroy() end
	local m = Instance.new("Model"); m.Name = "PocketSquare"; m.Parent = workspace.Town
	local cx, z0, z1 = 130, -266, -228.5
	local cz = (z0 + z1) / 2
	local W, D = 36, z1 - z0
	part(m, "Paving", V(W, 0.7, D), CFrame.new(cx, 0.35, cz), rgb(186, 176, 160), Enum.Material.Slate)
	part(m, "Edge", V(W, 0.72, 0.6), CFrame.new(cx, 0.36, z0 + 0.3), rgb(120, 114, 106), Enum.Material.Concrete)
	-- back wall with ivy so the gap doesn't look like a hole
	part(m, "BackWall", V(W, 7, 1), CFrame.new(cx, 3.5, z0 - 0.5), rgb(150, 92, 72), Enum.Material.Brick)
	part(m, "WallCap", V(W + 0.4, 0.4, 1.4), CFrame.new(cx, 7.2, z0 - 0.5), rgb(200, 195, 185), Enum.Material.Concrete)
	for k = -2, 2 do
		local ivy = part(m, "Ivy", V(4 + (k % 2) * 2, 4.5, 0.6), CFrame.new(cx + k * 7, 4.2 - (k % 2), z0 + 0.15), rgb(60, 110, 50), Enum.Material.Grass)
		ivy.CanCollide = false
	end
	-- planters + tree
	for _, px in { cx - 13, cx + 13 } do
		part(m, "Planter", V(6, 2, 6), CFrame.new(px, 1.7, z0 + 6), rgb(110, 105, 100), Enum.Material.Concrete)
		local soil = part(m, "Soil", V(5.4, 0.2, 5.4), CFrame.new(px, 2.75, z0 + 6), rgb(70, 50, 35), Enum.Material.Ground)
		soil.CanCollide = false
		for k = 1, 4 do
			local f = part(m, "Flower", V(0.8, 0.8, 0.8), CFrame.new(px + math.cos(k * 1.6) * 1.6, 3.2, z0 + 6 + math.sin(k * 1.6) * 1.6), ({ rgb(240, 80, 110), rgb(250, 210, 60), rgb(160, 100, 220), rgb(250, 250, 250) })[k], Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			f.CanCollide = false
		end
	end
	local trunk = part(m, "Trunk", V(1, 9, 1), CFrame.new(cx, 5.2, z0 + 8), rgb(100, 72, 50), Enum.Material.Wood)
	disc(m, "TreeGrate", 4, 0.1, V(cx, 0.75, z0 + 8), rgb(60, 60, 64), Enum.Material.DiamondPlate)
	for _, o in { V(0, 11, 0), V(1.8, 10, 1), V(-1.8, 10.3, -0.6), V(0.4, 12.2, -1.2) } do
		local leaf = part(m, "Leaves", V(5.5, 5.5, 5.5), CFrame.new(V(cx, 0, z0 + 8) + o), rgb(70, 130, 60), Enum.Material.Grass, Enum.PartType.Ball)
		leaf.CanCollide = false
	end
	-- benches (sit on them)
	local function bench(pos, facing)
		local bm = Instance.new("Model"); bm.Name = "Bench"; bm.Parent = m
		local cf = CFrame.lookAt(pos, pos + facing)
		part(bm, "Slats", V(5, 0.3, 1.6), cf * CFrame.new(0, 1.7, 0), rgb(150, 105, 60), Enum.Material.Wood)
		part(bm, "Back", V(5, 1.4, 0.25), cf * CFrame.new(0, 2.7, 0.75) * CFrame.Angles(math.rad(-10), 0, 0), rgb(150, 105, 60), Enum.Material.Wood)
		for _, x in { -2.1, 2.1 } do part(bm, "Leg", V(0.25, 1.6, 1.5), cf * CFrame.new(x, 0.95, 0.05), rgb(40, 40, 44), Enum.Material.Metal) end
		local seat = Instance.new("Seat")
		seat.Name = "BenchSeat"; seat.Anchored = true; seat.Transparency = 1; seat.CanCollide = false
		seat.Size = V(2, 0.4, 1.4); seat.CFrame = cf * CFrame.new(0, 1.85, 0)
		seat.Parent = bm
		local seat2 = seat:Clone(); seat2.CFrame = cf * CFrame.new(1.4, 1.85, 0); seat2.Parent = bm
		seat.CFrame = cf * CFrame.new(-1.4, 1.85, 0)
	end
	bench(V(cx - 7, 0.7, z0 + 14), V(0, 0, 1))
	bench(V(cx + 7, 0.7, z0 + 14), V(0, 0, 1))
	part(m, "Bin", V(1.4, 2.6, 1.4), CFrame.new(cx + 15, 2, z1 - 3), rgb(30, 70, 40), Enum.Material.Metal, Enum.PartType.Cylinder).CFrame = CFrame.new(cx + 15, 2, z1 - 3) * UP
	-- busker spot: a guitar case on the ground, the busker stands behind it (TownLife spawns them)
	local case = part(m, "GuitarCase", V(1.4, 0.35, 3.4), CFrame.new(cx, 0.88, z0 + 21) * CFrame.Angles(0, math.rad(80), 0), rgb(40, 30, 30))
	local lining = part(m, "CaseLining", V(1.2, 0.05, 3.1), case.CFrame * CFrame.new(0, 0.2, 0), rgb(140, 30, 40), Enum.Material.Fabric)
	lining.CanCollide = false
	local spot = part(m, "BuskerSpot", V(1, 1, 1), CFrame.lookAt(V(cx, 3.7, z0 + 18.5), V(cx, 3.7, z1 + 5)), rgb(255, 255, 255))
	spot.Transparency = 1; spot.CanCollide = false; spot.CanQuery = false
	mark(case, "Busker")
	-- a small sign on the wall
	local sign = part(m, "Sign", V(10, 1.6, 0.25), CFrame.new(cx + 9, 8.3, z0 - 0.4), rgb(30, 60, 45))
	part(m, "SignPost", V(0.3, 1.2, 0.3), CFrame.new(cx + 5, 7.6, z0 - 0.5), rgb(40, 40, 44), Enum.Material.Metal)
	part(m, "SignPost", V(0.3, 1.2, 0.3), CFrame.new(cx + 13, 7.6, z0 - 0.5), rgb(40, 40, 44), Enum.Material.Metal)
	local sg = Instance.new("SurfaceGui"); sg.Face = Enum.NormalId.Front; sg.CanvasSize = Vector2.new(560, 100); sg.LightInfluence = 0.5; sg.Parent = sign
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextScaled = true
	t.Font = Enum.Font.GothamBold; t.TextColor3 = rgb(240, 225, 170); t.Text = "HIGH STREET SQUARE"; t.Parent = sg
	-- turn the sign to face the street (+Z)
	sign.CFrame = CFrame.lookAt(sign.Position, sign.Position + V(0, 0, 1))
	sg.Face = Enum.NormalId.Front
	return m
end

---------------------------------------------------------------- Central Park: ice cream van and a basketball half-court
local function buildPark(park)
	for _, n in { "IceCreamVan", "Court" } do local o = park:FindFirstChild(n) if o then o:Destroy() end end
	-- ice cream van, parked on the lawn by the main path, hatch facing the path
	local van = Instance.new("Model"); van.Name = "IceCreamVan"; van.Parent = park
	local base = CFrame.lookAt(V(176, 0.35, -343), V(160, 0.35, -343)) -- front points west, hatch (right side) faces the path (south)
	local white, pink, mint = rgb(245, 245, 240), rgb(240, 130, 170), rgb(150, 220, 200)
	part(van, "Body", V(6.4, 6, 14), base * CFrame.new(0, 4.3, 1), white)
	part(van, "Cab", V(6.4, 4, 4), base * CFrame.new(0, 3.3, -8), white)
	local ws = part(van, "Windscreen", V(5.8, 2, 0.2), base * CFrame.new(0, 4.4, -10.05) * CFrame.Angles(math.rad(-12), 0, 0), rgb(60, 80, 100), Enum.Material.Glass)
	ws.Transparency = 0.3
	part(van, "StripeLow", V(6.5, 1, 14.1), base * CFrame.new(0, 2.1, 1), pink)
	part(van, "StripeMid", V(6.5, 0.4, 14.1), base * CFrame.new(0, 5.3, 1), mint)
	part(van, "Roof", V(6.2, 0.4, 13.6), base * CFrame.new(0, 7.5, 1), white)
	-- a giant cone on the roof
	disc(van, "ConeScoop", 2.2, 2.2, (base * CFrame.new(0, 9.3, 3)).Position, pink).Shape = Enum.PartType.Ball
	local cone = part(van, "Cone", V(1.6, 2.6, 1.6), base * CFrame.new(0, 8, 3), rgb(220, 170, 100), Enum.Material.Wood)
	local cm = Instance.new("SpecialMesh"); cm.MeshType = Enum.MeshType.FileMesh; cm.MeshId = "rbxassetid://1033714"; cm.Scale = V(0.8, -1.3, 0.8); cm.Parent = cone
	-- serving hatch on the right side (+X of base = south)
	local hatch = part(van, "Hatch", V(0.2, 2.4, 5), base * CFrame.new(3.25, 4.9, 1), rgb(40, 40, 46))
	part(van, "HatchAwning", V(1.6, 0.15, 5.6), base * CFrame.new(4, 6.4, 1) * CFrame.Angles(0, 0, math.rad(-15)), pink)
	part(van, "Counter", V(1, 0.2, 5), base * CFrame.new(3.7, 3.7, 1), rgb(200, 200, 205), Enum.Material.Metal)
	local mp = (base * CFrame.new(3.33, 2.6, 1)).Position
	local menu = part(van, "Menu", V(3.6, 1.6, 0.1), CFrame.lookAt(mp, mp + base.RightVector), rgb(255, 250, 230))
	local sg = Instance.new("SurfaceGui"); sg.Face = Enum.NormalId.Front; sg.CanvasSize = Vector2.new(360, 160); sg.LightInfluence = 0.5; sg.Parent = menu
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextScaled = true; t.Font = Enum.Font.GothamBold
	t.TextColor3 = rgb(200, 60, 110); t.Text = "ICE CREAM $3\nSLUSHIES $2"; t.Parent = sg
	for _, z in { -7.5, 5.5 } do
		for _, x in { -3.3, 3.3 } do
			local w = part(van, "Wheel", V(0.8, 2.4, 2.4), base * CFrame.new(x, 1.2, z), rgb(25, 25, 28), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
			w.CFrame = base * CFrame.new(x, 1.55, z) * CFrame.Angles(0, 0, 0)
		end
	end
	local spot = part(van, "VendorSpot", V(1, 1, 1), base * CFrame.new(2.2, 3.9, 1) * CFrame.Angles(0, math.rad(-90), 0), white)
	spot.Transparency = 1; spot.CanCollide = false; spot.CanQuery = false
	sound(hatch, 5371948450, 0.25, false, 60).Name = "Chime"
	mark(hatch, "IceCreamVan")

	-- basketball half-court
	local court = Instance.new("Model"); court.Name = "Court"; court.Parent = park
	local c = V(130, 0.36, -415)
	part(court, "Surface", V(26, 0.2, 20), CFrame.new(c + V(0, 0.1, 0)), rgb(70, 110, 160), Enum.Material.Concrete)
	local white2 = rgb(240, 240, 240)
	local function line(sz, cf) local l = part(court, "Line", sz, cf, white2); l.CanCollide = false; return l end
	line(V(26, 0.05, 0.2), CFrame.new(c + V(0, 0.22, 9.9)))
	line(V(26, 0.05, 0.2), CFrame.new(c + V(0, 0.22, -9.9)))
	line(V(0.2, 0.05, 20), CFrame.new(c + V(12.9, 0.22, 0)))
	line(V(0.2, 0.05, 20), CFrame.new(c + V(-12.9, 0.22, 0)))
	line(V(5, 0.05, 0.2), CFrame.new(c + V(-6, 0.22, -2.5)))
	line(V(5, 0.05, 0.2), CFrame.new(c + V(-6, 0.22, 2.5)))
	line(V(0.2, 0.05, 5), CFrame.new(c + V(-3.5, 0.22, 0)))
	-- hoop at the west end
	local pole = part(court, "Pole", V(0.5, 10, 0.5), CFrame.new(c + V(-12.2, 5.2, 0)), rgb(60, 60, 66), Enum.Material.Metal)
	part(court, "Arm", V(1.6, 0.4, 0.4), CFrame.new(c + V(-11.4, 9.6, 0)), rgb(60, 60, 66), Enum.Material.Metal)
	local board = part(court, "Backboard", V(0.2, 3.2, 5), CFrame.new(c + V(-10.5, 10, 0)), rgb(250, 250, 250))
	part(court, "BoardSquare", V(0.05, 1.2, 1.6), CFrame.new(c + V(-10.38, 9.4, 0)), rgb(220, 60, 40))
	local rim = Instance.new("Part"); rim.Name = "Rim"; rim.Anchored = true; rim.Shape = Enum.PartType.Cylinder
	rim.Size = V(0.15, 1.8, 1.8); rim.CFrame = CFrame.new(c + V(-9.4, 8.9, 0)) * UP; rim.Color = rgb(235, 90, 30); rim.Material = Enum.Material.Metal
	rim.CanCollide = false; rim.Parent = court
	local net = part(court, "Net", V(1.5, 1.2, 1.5), CFrame.new(c + V(-9.4, 8.25, 0)), rgb(250, 250, 250), Enum.Material.Fabric)
	net.Transparency = 0.5; net.CanCollide = false
	local nm = Instance.new("SpecialMesh"); nm.MeshType = Enum.MeshType.Cylinder; nm.Parent = net
	net.CFrame = net.CFrame * UP
	-- ball rack + throw spot
	local rack = part(court, "BallRack", V(1.6, 1.4, 3), CFrame.new(c + V(4, 1, 8.5)), rgb(60, 60, 66), Enum.Material.Metal)
	for k = -1, 1 do part(court, "Ball", V(0.95, 0.95, 0.95), CFrame.new(c + V(4, 2.15, 8.5 + k * 0.95)), rgb(230, 110, 40), Enum.Material.SmoothPlastic, Enum.PartType.Ball) end
	local spot2 = part(court, "ThrowSpot", V(4, 1, 4), CFrame.new(c + V(-2, 3, 0)), white2)
	spot2.Transparency = 1; spot2.CanCollide = false; spot2.CanQuery = false
	court:SetAttribute("RimPos", rim.Position)
	mark(spot2, "Hoops")
end

---------------------------------------------------------------- Corner Cafe: walk in, sit down
-- The solid shop body is swapped for walls (same brick outside), the door is left open, and inside there's a
-- counter with a coffee machine and cakes, a barista spot, 4 tables with chairs you can sit on, lights.
local function buildCafe()
	local shop
	for _, s in workspace.Town.Shops:GetChildren() do
		for _, d in s:GetDescendants() do if d:IsA("TextLabel") and d.Text == "Corner Cafe" then shop = s end end
	end
	if not shop then return end
	local old = shop:FindFirstChild("Inside") if old then old:Destroy() end
	local body = shop:FindFirstChild("Body")
	local brick, brickMat = rgb(180, 150, 170), Enum.Material.Brick
	if body then brick, brickMat = body.Color, body.Material; body:Destroy() end
	local m = Instance.new("Model"); m.Name = "Inside"; m.Parent = shop
	local X0, X1, Z0, Z1, Y0, Y1 = 252, 288, -168, -134, 0.7, 15.7
	local function box(name, x0, x1, y0, y1, z0, z1, c, mat)
		return part(m, name, V(x1 - x0, y1 - y0, z1 - z0), CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), c, mat)
	end
	-- shell
	box("Floor", X0, X1, Y0 - 0.5, Y0, Z0, Z1, rgb(150, 110, 75), Enum.Material.WoodPlanks)
	box("WallBack", X0, X1, Y0, Y1, Z1 - 1, Z1, brick, brickMat)
	box("WallSide", X0, X0 + 1, Y0, Y1, Z0, Z1, brick, brickMat)
	box("WallSide", X1 - 1, X1, Y0, Y1, Z0, Z1, brick, brickMat)
	box("Ceiling", X0, X1, 10.5, 11, Z0, Z1, rgb(240, 232, 220))
	box("Upstairs", X0, X1, 11, Y1, Z0, Z0 + 1, brick, brickMat) -- front above the shop window
	box("Roof", X0, X1, Y1 - 0.6, Y1, Z0, Z1, brick, brickMat)
	-- front wall pieces round the display window (x 253.9..280.9, y 2.4..8.6) and the door (x 281.9..285.3)
	box("Front", X0, 253.9, Y0, 11, Z0, Z0 + 1, brick, brickMat)
	box("Front", 280.9, 281.9, Y0, 11, Z0, Z0 + 1, brick, brickMat)
	box("Front", 285.3, X1, Y0, 11, Z0, Z0 + 1, brick, brickMat)
	box("Front", 253.9, 280.9, 8.6, 11, Z0, Z0 + 1, brick, brickMat)
	box("Front", 253.9, 280.9, Y0, 2.4, Z0, Z0 + 1, brick, brickMat)
	box("Front", 281.9, 285.3, 8.1, 11, Z0, Z0 + 1, brick, brickMat)
	local door = shop:FindFirstChild("Door")
	if door then
		door.CanCollide = false
		door.Transparency = 0.75
		-- the coffee prompt moves to the counter
		door:SetAttribute("Interact", nil); door:SetAttribute("ShopName", nil)
		CollectionService:RemoveTag(door, "Interact")
		local pr = door:FindFirstChild("TownPrompt") if pr then pr:Destroy() end
	end
	-- wall panelling + pictures
	box("Panelling", X0 + 1, X1 - 1, Y0, 4, Z1 - 1.2, Z1 - 1, rgb(60, 90, 70), Enum.Material.Wood)
	for k, c in { rgb(220, 150, 80), rgb(110, 160, 200), rgb(200, 90, 100) } do
		box("Picture", 252 + k * 5, 255.5 + k * 5, 5.5, 8.5, Z1 - 1.25, Z1 - 1.05, c)
	end
	-- counter along the back-right
	local cx0, cx1 = 270, 286
	box("Counter", cx0, cx1, Y0, Y0 + 3.4, -146, -143, rgb(70, 50, 40), Enum.Material.Wood)
	local top = box("CounterTop", cx0 - 0.2, cx1 + 0.2, Y0 + 3.4, Y0 + 3.7, -146.2, -142.8, rgb(230, 225, 215), Enum.Material.Marble)
	top:SetAttribute("Interact", "Shop"); top:SetAttribute("ShopName", "Corner Cafe")
	CollectionService:AddTag(top, "Interact")
	box("CoffeeMachine", 282, 285, Y0 + 3.7, Y0 + 6, -145.5, -143.5, rgb(170, 170, 176), Enum.Material.Metal)
	box("Grinder", 279.5, 280.8, Y0 + 3.7, Y0 + 5.6, -145, -143.8, rgb(30, 30, 34), Enum.Material.Metal)
	local cake = box("CakeCase", 272, 277, Y0 + 3.7, Y0 + 5.4, -145.6, -143.4, rgb(200, 225, 240), Enum.Material.Glass)
	cake.Transparency = 0.5
	for k = 0, 2 do
		local c = part(m, "Cake", V(0.6, 1.3, 1.3), CFrame.new(273 + k * 1.6, Y0 + 4.3, -144.5) * CFrame.Angles(0, 0, math.rad(90)), ({ rgb(120, 70, 40), rgb(250, 220, 230), rgb(250, 240, 200) })[k + 1])
		c.Shape = Enum.PartType.Cylinder
	end
	-- back bar shelf + menu board
	box("BackShelf", cx0, cx1, 6, 6.3, Z1 - 2.2, Z1 - 1, rgb(110, 80, 55), Enum.Material.Wood)
	for k = 0, 6 do
		local mug = part(m, "Mug", V(0.6, 0.7, 0.6), V(cx0 + 1.5 + k * 2, 6.65, Z1 - 1.6), ({ rgb(250, 250, 250), rgb(60, 120, 90), rgb(220, 160, 60) })[k % 3 + 1])
	end
	local menu = box("MenuBoard", 271, 285, 7, 10, Z1 - 1.15, Z1 - 1, rgb(30, 32, 30))
	local sg = Instance.new("SurfaceGui"); sg.Face = Enum.NormalId.Front; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 40; sg.LightInfluence = 0.2; sg.Parent = menu
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextScaled = true; t.Font = Enum.Font.GothamBold
	t.TextColor3 = rgb(245, 240, 225); t.Text = "COFFEE $4 · TEA $3 · CAKE $3\nCoffee gives +25% XP for 5 minutes!"; t.Parent = sg
	local bar = part(m, "BaristaSpot", V(1, 1, 1), CFrame.lookAt(V(278, Y0 + 3, -140.5), V(278, Y0 + 3, -150)), rgb(255, 255, 255))
	bar.Transparency = 1; bar.CanCollide = false; bar.CanQuery = false
	-- tables with chairs (sit on them)
	local function bistro(x, z)
		local tm = Instance.new("Model"); tm.Name = "CafeTable"; tm.Parent = m
		local tt = part(tm, "Top", V(0.2, 3, 3), CFrame.new(x, Y0 + 2.8, z) * CFrame.Angles(0, 0, math.rad(90)), rgb(235, 230, 220), Enum.Material.Marble)
		tt.Shape = Enum.PartType.Cylinder
		part(tm, "Stem", V(0.3, 2.6, 0.3), V(x, Y0 + 1.4, z), rgb(40, 40, 44), Enum.Material.Metal)
		local cup = part(tm, "Cup", V(0.5, 0.5, 0.5), V(x + 0.5, Y0 + 3.15, z), rgb(250, 250, 250))
		for _, s in { -1, 1 } do
			local cpos = V(x + s * 2.4, Y0, z)
			part(tm, "ChairSeat", V(1.6, 0.25, 1.6), cpos + V(0, 1.8, 0), rgb(60, 90, 70), Enum.Material.Wood)
			part(tm, "ChairBack", V(0.25, 2, 1.6), cpos + V(s * 0.7, 2.9, 0), rgb(60, 90, 70), Enum.Material.Wood)
			for _, lx in { -0.6, 0.6 } do for _, lz in { -0.6, 0.6 } do
				part(tm, "ChairLeg", V(0.15, 1.7, 0.15), cpos + V(lx, 0.85, lz), rgb(40, 40, 44), Enum.Material.Metal)
			end end
			local seat = Instance.new("Seat")
			seat.Name = "CafeSeat"; seat.Anchored = true; seat.Transparency = 1; seat.CanCollide = false
			seat.Size = V(1.6, 0.3, 1.6)
			seat.CFrame = CFrame.lookAt(cpos + V(0, 1.95, 0), V(x, Y0 + 1.95, z))
			seat.Parent = tm
		end
	end
	bistro(258, -160); bistro(266, -160); bistro(258, -150); bistro(264, -142)
	-- pendant lights
	for _, p in { V(258, 0, -160), V(266, 0, -160), V(258, 0, -150), V(264, 0, -142), V(278, 0, -150) } do
		part(m, "Cord", V(0.1, 2.3, 0.1), V(p.X, 9.35, p.Z), rgb(30, 30, 30)).CanCollide = false
		local shade = part(m, "Lamp", V(1, 0.6, 1), V(p.X, 7.8, p.Z), rgb(230, 170, 90), Enum.Material.Neon)
		shade.CanCollide = false
		local pl = Instance.new("PointLight"); pl.Range = 12; pl.Brightness = 0.9; pl.Color = rgb(255, 220, 170); pl.Parent = shade
	end
	-- plants
	for _, p in { V(254, 0, -136.5), V(286, 0, -166) } do
		part(m, "Pot", V(1.6, 1.6, 1.6), V(p.X, Y0 + 0.8, p.Z), rgb(160, 90, 60), Enum.Material.Concrete)
		part(m, "Plant", V(2.4, 2.4, 2.4), V(p.X, Y0 + 2.6, p.Z), rgb(70, 130, 60), Enum.Material.Grass, Enum.PartType.Ball).CanCollide = false
	end
	return m
end

function B.build()
	local park = workspace.Town.Nature.CentralPark
	buildFountain(park)
	buildDucks(park)
	local placed = buildVending()
	buildFuel()
	buildSquare()
	buildPark(park)
	-- the spawn plaza fountain takes coins too
	local pf = workspace.Town.DrivingCentre.SpawnPlaza:FindFirstChild("Fountain")
	if pf and pf:FindFirstChild("Basin") then mark(pf.Basin, "Fountain") end
	local shops = markShops()
	buildCafe()
	local houses = markHouses()
	return string.format("vending: %s; shops %d; doorbells %d", table.concat(placed, ", "), shops, houses)
end

return B
