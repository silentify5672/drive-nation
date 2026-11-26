-- SpawnPlazaBuilder: builds the spawn plaza at the driving centre (Workspace.Town.DrivingCentre.SpawnPlaza).
-- Plaza = the grass block west of the entrance road, south of the visitor car park (x -134..-16, z -986..-892).
-- Rebuild:  require(game.ServerStorage.DevTools.SpawnPlazaBuilder).build()
-- The leaderboard screens are empty parts here (tag "LeaderboardScreen", attribute LeaderboardKey);
-- StarterPlayerScripts.LeaderboardClient draws on them, using the lists LeaderboardServer shares.

local P = {}

local T = 0.3 -- top of the paving
local CX = -79 -- middle line of the layout
local FOUNTAIN = Vector3.new(CX, 0, -945)
local SPAWN = Vector3.new(CX, 0, -906)
local FACE_TARGET = Vector3.new(CX, 0, -915) -- the boards turn towards this point
local X0, X1, Z0, Z1 = -134, -16, -986, -892

local Pave, Metal, Wood, Grass = Enum.Material.Pavement, Enum.Material.Metal, Enum.Material.Wood, Enum.Material.Grass
local root, rng

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local METAL = rgb(45, 48, 55)
local GREENS = { rgb(58, 125, 58), rgb(72, 140, 62), rgb(50, 110, 52), rgb(86, 150, 70), rgb(64, 132, 74) }
local FLOWERS = { rgb(230, 60, 70), rgb(255, 200, 50), rgb(240, 120, 190), rgb(160, 90, 220), rgb(255, 255, 255), rgb(255, 140, 40) }

local function part(o)
	local p = Instance.new(o.Class or "Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = o.Material or Enum.Material.SmoothPlastic
	p.Color = o.Color or Color3.new(1, 1, 1)
	if o.Shape then p.Shape = o.Shape end
	p.Size = o.Size
	p.CFrame = o.CFrame
	p.CanCollide = o.CanCollide ~= false
	p.CastShadow = o.CastShadow ~= false
	p.Transparency = o.Transparency or 0
	p.Reflectance = o.Reflectance or 0
	p.Name = o.Name or "Part"
	p.Parent = o.Parent or root
	return p
end
local UP = CFrame.Angles(0, 0, math.rad(90)) -- stands a cylinder upright
local function cyl(name, center, height, diameter, color, material, parent, extra)
	local o = extra or {}
	o.Name = name; o.Shape = Enum.PartType.Cylinder
	o.Size = Vector3.new(height, diameter, diameter)
	o.CFrame = CFrame.new(center) * UP
	o.Color = color; o.Material = material; o.Parent = parent
	return part(o)
end
local function ball(name, center, d, color, material, parent, collide)
	return part({ Name = name, Shape = Enum.PartType.Ball, Size = Vector3.new(d, d, d), CFrame = CFrame.new(center), Color = color, Material = material, Parent = parent, CanCollide = collide == true })
end
local function model(name, parent)
	local m = Instance.new("Model"); m.Name = name; m.Parent = parent or root; return m
end
local function gui(p, face, ppu)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = ppu or 40
	g.LightInfluence = 0
	g.MaxDistance = 300
	g.Parent = p
	return g
end
local function label(parent, text, pos, size, textSize, color, font, align)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = pos; l.Size = size
	l.Text = text
	l.TextSize = textSize
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.Font = font or Enum.Font.GothamBold
	l.TextXAlignment = align or Enum.TextXAlignment.Center
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.TextWrapped = true
	l.Parent = parent
	return l
end
local function ground(x, z) return CFrame.new(x, T, z) end
local function facing(x, z, tx, tz) return CFrame.lookAt(Vector3.new(x, T, z), Vector3.new(tx, T, tz)) end

---------------------------------------------------------------- small props
local function planter(cf, w, d, parent)
	local m = model("Planter", parent)
	part({ Name = "Box", Size = Vector3.new(w, 1.4, d), CFrame = cf * CFrame.new(0, 0.7, 0), Material = Enum.Material.Brick, Color = rgb(150, 84, 62), Parent = m })
	part({ Name = "Soil", Size = Vector3.new(w - 0.6, 0.15, d - 0.6), CFrame = cf * CFrame.new(0, 1.42, 0), Material = Enum.Material.Ground, Color = rgb(85, 58, 38), Parent = m })
	local n = math.max(4, math.floor(w * d / 2.4))
	for i = 1, n do
		local x = rng:NextNumber(-(w / 2 - 0.7), w / 2 - 0.7)
		local z = rng:NextNumber(-(d / 2 - 0.7), d / 2 - 0.7)
		local leaf = i % 3 == 0
		ball(leaf and "Leaf" or "Flower", (cf * CFrame.new(x, leaf and 1.7 or 1.85, z)).Position, leaf and 1.4 or rng:NextNumber(0.7, 1.05),
			leaf and GREENS[rng:NextInteger(1, #GREENS)] or FLOWERS[rng:NextInteger(1, #FLOWERS)], leaf and Grass or Enum.Material.SmoothPlastic, m)
	end
	return m
end

local function tree(x, z, scale, parent)
	scale = scale or 1
	local m = model("Tree", parent)
	local h = 7.5 * scale
	local base = Vector3.new(x, T, z)
	cyl("Pit", base + Vector3.new(0, 0.06, 0), 0.14, 4.4 * scale, rgb(92, 64, 42), Enum.Material.Ground, m, { CanCollide = false })
	cyl("Trunk", base + Vector3.new(0, h / 2, 0), h, 1.15 * scale, rgb(105, 74, 48), Wood, m)
	-- two short branches
	for i = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		part({ Name = "Branch", Size = Vector3.new(0.5 * scale, 3 * scale, 0.5 * scale), Color = rgb(105, 74, 48), Material = Wood, Parent = m,
			CFrame = CFrame.new(base + Vector3.new(math.cos(a) * 0.9 * scale, h * 0.8, math.sin(a) * 0.9 * scale)) * CFrame.Angles(0, -a, math.rad(35)) })
	end
	local top = base + Vector3.new(0, h, 0)
	local g = GREENS[rng:NextInteger(1, #GREENS)]
	ball("Leaves", top + Vector3.new(0, 1.2 * scale, 0), 8.5 * scale, g, Grass, m)
	for i = 1, 5 do
		local a = (i / 5) * 2 * math.pi + rng:NextNumber() * 0.7
		local r = rng:NextNumber(2.6, 3.4) * scale
		ball("Leaves", top + Vector3.new(math.cos(a) * r, rng:NextNumber(-0.6, 1.4) * scale, math.sin(a) * r), rng:NextNumber(4.8, 6.4) * scale,
			GREENS[rng:NextInteger(1, #GREENS)], Grass, m)
	end
	ball("Leaves", top + Vector3.new(rng:NextNumber(-0.8, 0.8), 4.4 * scale, rng:NextNumber(-0.8, 0.8)), 5.6 * scale, g, Grass, m)
	return m
end

local function bench(x, z, tx, tz, parent)
	local m = model("Bench", parent)
	local cf = facing(x, z, tx, tz) -- the sitter looks towards (tx, tz)
	local wood = rgb(150, 100, 62)
	part({ Class = "Seat", Name = "Seat", Size = Vector3.new(5, 0.35, 1.7), CFrame = cf * CFrame.new(0, 1.55, 0), Material = Wood, Color = wood, Parent = m })
	part({ Name = "Backrest", Size = Vector3.new(5, 1.5, 0.3), CFrame = cf * CFrame.new(0, 2.6, 0.9) * CFrame.Angles(math.rad(10), 0, 0), Material = Wood, Color = wood, Parent = m })
	for _, sx in { -2.1, 2.1 } do
		part({ Name = "Leg", Size = Vector3.new(0.3, 1.4, 1.5), CFrame = cf * CFrame.new(sx, 0.7, 0), Material = Metal, Color = METAL, Parent = m })
		part({ Name = "Arm", Size = Vector3.new(0.3, 1.5, 0.3), CFrame = cf * CFrame.new(sx, 2.3, 0.85), Material = Metal, Color = METAL, Parent = m })
	end
	return m
end

local function lamp(x, z, parent)
	local m = model("Lamp", parent)
	local b = Vector3.new(x, T, z)
	cyl("Base", b + Vector3.new(0, 0.5, 0), 1, 1.6, METAL, Metal, m)
	cyl("Pole", b + Vector3.new(0, 6.3, 0), 11, 0.55, METAL, Metal, m)
	part({ Name = "LanternBase", Size = Vector3.new(1.5, 0.3, 1.5), CFrame = CFrame.new(b + Vector3.new(0, 11.9, 0)), Color = METAL, Material = Metal, Parent = m })
	local glow = part({ Name = "Lantern", Size = Vector3.new(1.2, 1.6, 1.2), CFrame = CFrame.new(b + Vector3.new(0, 12.85, 0)), Color = rgb(255, 226, 170), Material = Enum.Material.Neon, Parent = m })
	part({ Name = "Cap", Size = Vector3.new(1.9, 0.35, 1.9), CFrame = CFrame.new(b + Vector3.new(0, 13.8, 0)), Color = METAL, Material = Metal, Parent = m })
	local l = Instance.new("PointLight"); l.Range = 20; l.Brightness = 1; l.Color = rgb(255, 220, 170); l.Shadows = false; l.Parent = glow
	return m
end

local function bin(x, z, parent)
	local m = model("Bin", parent)
	cyl("Body", Vector3.new(x, T + 1.3, z), 2.6, 1.7, rgb(40, 90, 60), Metal, m)
	cyl("Lid", Vector3.new(x, T + 2.7, z), 0.25, 1.9, METAL, Metal, m)
	return m
end

local function flag(x, z, colour, parent)
	local m = model("Flag", parent)
	cyl("Base", Vector3.new(x, T + 0.4, z), 0.8, 1.4, METAL, Metal, m)
	cyl("Pole", Vector3.new(x, T + 8, z), 16, 0.35, rgb(235, 235, 235), Metal, m)
	ball("Top", Vector3.new(x, T + 16.2, z), 0.6, rgb(255, 200, 40), Metal, m)
	local cloth = part({ Name = "Cloth", Size = Vector3.new(0.12, 3.2, 5), CFrame = CFrame.new(x, T + 14.2, z - 2.6), Color = colour, Parent = m, CanCollide = false })
	part({ Name = "Stripe", Size = Vector3.new(0.14, 0.7, 5), CFrame = CFrame.new(x, T + 14.2, z - 2.6), Color = rgb(255, 255, 255), Parent = m, CanCollide = false })
	return m
end

local function hedge(x0, z0, x1, z1, parent)
	local alongX = math.abs(x1 - x0) > math.abs(z1 - z0)
	local len = alongX and math.abs(x1 - x0) or math.abs(z1 - z0)
	local size = alongX and Vector3.new(len, 2.6, 2.2) or Vector3.new(2.2, 2.6, len)
	return part({ Name = "Hedge", Size = size, CFrame = CFrame.new((x0 + x1) / 2, T + 1.3, (z0 + z1) / 2), Material = Grass, Color = rgb(52, 105, 48), Parent = parent })
end

-- a sign board on two posts, facing the way cf looks
local function signBoard(name, cf, w, h, bottom, parent)
	local m = model(name, parent)
	for _, sx in { -(w / 2 - 0.3), w / 2 - 0.3 } do
		part({ Name = "Post", Size = Vector3.new(0.4, bottom + h, 0.4), CFrame = cf * CFrame.new(sx, (bottom + h) / 2, 0.3), Color = METAL, Material = Metal, Parent = m })
	end
	local board = part({ Name = "Board", Size = Vector3.new(w, h, 0.3), CFrame = cf * CFrame.new(0, bottom + h / 2, 0), Color = rgb(20, 40, 90), Parent = m })
	return m, board
end

---------------------------------------------------------------- parts of the plaza
local function buildPaving()
	local f = model("Paving")
	local cx, cz = (X0 + X1) / 2, (Z0 + Z1) / 2
	part({ Name = "Slab", Size = Vector3.new(X1 - X0, T, Z1 - Z0), CFrame = CFrame.new(cx, T / 2, cz), Material = Pave, Color = rgb(196, 190, 178), Parent = f })
	local bc, bw, bt = rgb(128, 120, 110), 2, T + 0.02
	part({ Name = "Border", Size = Vector3.new(X1 - X0, bt, bw), CFrame = CFrame.new(cx, bt / 2, Z0 + bw / 2), Material = Pave, Color = bc, Parent = f })
	part({ Name = "Border", Size = Vector3.new(X1 - X0, bt, bw), CFrame = CFrame.new(cx, bt / 2, Z1 - bw / 2), Material = Pave, Color = bc, Parent = f })
	part({ Name = "Border", Size = Vector3.new(bw, bt, Z1 - Z0), CFrame = CFrame.new(X0 + bw / 2, bt / 2, cz), Material = Pave, Color = bc, Parent = f })
	part({ Name = "Border", Size = Vector3.new(bw, bt, Z1 - Z0), CFrame = CFrame.new(X1 - bw / 2, bt / 2, cz), Material = Pave, Color = bc, Parent = f })
	-- lighter walkways: spawn -> fountain -> boards, and fountain -> arch
	local wc, wt = rgb(216, 208, 192), T + 0.01
	part({ Name = "Walkway", Size = Vector3.new(8, wt, 74), CFrame = CFrame.new(CX, wt / 2, -935), Material = Pave, Color = wc, Parent = f })
	part({ Name = "Walkway", Size = Vector3.new(X1 - CX, wt, 8), CFrame = CFrame.new((CX + X1) / 2, wt / 2, FOUNTAIN.Z), Material = Pave, Color = wc, Parent = f })
	-- rings round the fountain
	cyl("Ring", FOUNTAIN + Vector3.new(0, 0.28, 0), 0.1, 36, rgb(232, 224, 206), Pave, f)
	cyl("Ring", FOUNTAIN + Vector3.new(0, 0.30, 0), 0.1, 33, rgb(168, 92, 72), Pave, f)
	-- spawn badge
	cyl("SpawnRing", SPAWN + Vector3.new(0, 0.29, 0), 0.1, 12, rgb(255, 200, 40), Pave, f)
	cyl("SpawnDisc", SPAWN + Vector3.new(0, 0.31, 0), 0.1, 10.6, rgb(28, 48, 110), Pave, f)
	local txt = part({ Name = "SpawnText", Size = Vector3.new(9, 0.05, 9), CFrame = CFrame.new(SPAWN + Vector3.new(0, 0.39, 0)) * CFrame.Angles(0, math.rad(-90), 0), Transparency = 1, CanCollide = false, CastShadow = false, Parent = f })
	local g = gui(txt, Enum.NormalId.Top, 40)
	label(g, "DRIVE NATION", UDim2.fromScale(0.05, 0.22), UDim2.fromScale(0.9, 0.22), 46, Color3.new(1, 1, 1), Enum.Font.GothamBlack)
	label(g, "START", UDim2.fromScale(0.05, 0.5), UDim2.fromScale(0.9, 0.25), 60, rgb(255, 200, 40), Enum.Font.GothamBlack)
end

local function buildFountain()
	local m = model("Fountain")
	local F = FOUNTAIN
	cyl("Basin", F + Vector3.new(0, T + 0.9, 0), 1.8, 18, rgb(225, 220, 210), Enum.Material.Marble, m)
	cyl("Water", F + Vector3.new(0, T + 1.86, 0), 0.12, 16.2, rgb(70, 150, 210), Enum.Material.Glass, m, { Transparency = 0.15, Reflectance = 0.25, CanCollide = false })
	-- raised rim made of short stones round the edge
	local n = 18
	for i = 1, n do
		local a = (i / n) * math.pi * 2
		local pos = F + Vector3.new(math.cos(a) * 8.55, T + 2.0, math.sin(a) * 8.55)
		part({ Name = "Rim", Size = Vector3.new(1.1, 0.5, 3.1), Color = rgb(205, 198, 186), Material = Enum.Material.Marble, Parent = m,
			CFrame = CFrame.lookAt(pos, Vector3.new(F.X, pos.Y, F.Z)) * CFrame.Angles(0, math.rad(90), 0) })
	end
	cyl("Column", F + Vector3.new(0, T + 4.1, 0), 4.6, 2.2, rgb(225, 220, 210), Enum.Material.Marble, m)
	cyl("Bowl", F + Vector3.new(0, T + 6.6, 0), 0.7, 7, rgb(225, 220, 210), Enum.Material.Marble, m)
	cyl("BowlWater", F + Vector3.new(0, T + 6.98, 0), 0.1, 6.2, rgb(70, 150, 210), Enum.Material.Glass, m, { Transparency = 0.15, Reflectance = 0.25, CanCollide = false })
	cyl("Spout", F + Vector3.new(0, T + 7.7, 0), 1.6, 0.9, rgb(205, 198, 186), Enum.Material.Marble, m)
	local top = ball("SpoutTop", F + Vector3.new(0, T + 8.6, 0), 1.3, rgb(255, 200, 40), Metal, m, true)
	local a = Instance.new("Attachment"); a.Parent = top
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(rgb(205, 232, 255))
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.15) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(0.8, 1.1)
	pe.Rate = 60
	pe.Speed = NumberRange.new(9, 12)
	pe.SpreadAngle = Vector2.new(20, 20)
	pe.Acceleration = Vector3.new(0, -35, 0)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.LightEmission = 0.3
	pe.Parent = a
end

local BOARDS = {
	{ key = "Distance", x = -121, z = -973 },
	{ key = "PlayTime", x = -101, z = -977 },
	{ key = "Cash", x = -57, z = -977 },
	{ key = "YourStats", x = -37, z = -973 }, -- each player sees their own numbers here
}

local function buildBoards()
	local folder = model("Leaderboards")
	local w, h, bottom = 16, 9.5, 3.2
	for _, b in BOARDS do
		local m = model("Board_" .. b.key, folder)
		local base = facing(b.x, b.z, FACE_TARGET.X, FACE_TARGET.Z)
		for _, sx in { -(w / 2 + 0.2), w / 2 + 0.2 } do
			part({ Name = "Post", Size = Vector3.new(0.9, bottom + h + 1.2, 0.9), CFrame = base * CFrame.new(sx, (bottom + h + 1.2) / 2, 0.5), Color = METAL, Material = Metal, Parent = m })
		end
		part({ Name = "Back", Size = Vector3.new(w + 0.8, h + 0.8, 0.6), CFrame = base * CFrame.new(0, bottom + h / 2, 0.45), Color = rgb(32, 36, 46), Material = Metal, Parent = m })
		part({ Name = "Cap", Size = Vector3.new(w + 2, 0.5, 1.6), CFrame = base * CFrame.new(0, bottom + h + 0.95, 0.4), Color = rgb(255, 196, 40), Parent = m })
		local screen = part({ Name = "Screen", Size = Vector3.new(w, h, 0.2), CFrame = base * CFrame.new(0, bottom + h / 2, 0.05), Color = rgb(12, 14, 22), Parent = m })
		screen:SetAttribute("LeaderboardKey", b.key)
		game:GetService("CollectionService"):AddTag(screen, "LeaderboardScreen") -- LeaderboardClient finds screens by this tag
		planter(base * CFrame.new(0, 0, -1.7), w, 2.4, m)
	end
	-- title monolith in the middle
	local m = model("Title", folder)
	local base = facing(CX, -980, CX, -900)
	part({ Name = "Plinth", Size = Vector3.new(13, 1, 4), CFrame = base * CFrame.new(0, 0.5, 0), Color = rgb(205, 198, 186), Material = Enum.Material.Marble, Parent = m })
	local body = part({ Name = "Body", Size = Vector3.new(11, 17, 2.2), CFrame = base * CFrame.new(0, 9.5, 0), Color = rgb(25, 40, 95), Parent = m })
	for _, sx in { -5.6, 5.6 } do
		part({ Name = "Trim", Size = Vector3.new(0.3, 17, 2.4), CFrame = base * CFrame.new(sx, 9.5, 0), Color = rgb(255, 200, 40), Material = Enum.Material.Neon, Parent = m })
	end
	part({ Name = "TopTrim", Size = Vector3.new(11.6, 0.4, 2.4), CFrame = base * CFrame.new(0, 18.1, 0), Color = rgb(255, 200, 40), Material = Enum.Material.Neon, Parent = m })
	local g = gui(body, Enum.NormalId.Front, 40)
	label(g, "🏆", UDim2.fromScale(0, 0.1), UDim2.fromScale(1, 0.22), 120)
	label(g, "TOP\nDRIVERS", UDim2.fromScale(0.04, 0.34), UDim2.fromScale(0.92, 0.3), 70, Color3.new(1, 1, 1), Enum.Font.GothamBlack)
	label(g, "Can you make the list?", UDim2.fromScale(0.06, 0.68), UDim2.fromScale(0.88, 0.14), 32, rgb(255, 200, 40), Enum.Font.GothamBold)
	-- back side of the monolith
	local g2 = gui(body, Enum.NormalId.Back, 40)
	label(g2, "DRIVE\nNATION", UDim2.fromScale(0.04, 0.3), UDim2.fromScale(0.92, 0.35), 70, Color3.new(1, 1, 1), Enum.Font.GothamBlack)
end

local function buildArch()
	local m = model("WelcomeArch")
	local x, zc = -19, FOUNTAIN.Z
	local stone = rgb(230, 225, 214)
	for _, z in { zc - 14.5, zc + 14.5 } do
		part({ Name = "Plinth", Size = Vector3.new(3.6, 1.2, 3.6), CFrame = CFrame.new(x, T + 0.6, z), Color = rgb(205, 198, 186), Material = Enum.Material.Marble, Parent = m })
		part({ Name = "Pillar", Size = Vector3.new(2.4, 14, 2.4), CFrame = CFrame.new(x, T + 7, z), Color = stone, Material = Enum.Material.Marble, Parent = m })
	end
	local beam = part({ Name = "Beam", Size = Vector3.new(2.4, 3.8, 32), CFrame = CFrame.new(x, T + 15.7, zc), Color = rgb(25, 40, 95), Parent = m })
	for _, dy in { -2, 2 } do
		part({ Name = "Glow", Size = Vector3.new(2.6, 0.25, 32.2), CFrame = CFrame.new(x, T + 15.7 + dy, zc), Color = rgb(255, 200, 40), Material = Enum.Material.Neon, Parent = m })
	end
	for _, face in { Enum.NormalId.Right, Enum.NormalId.Left } do
		local g = gui(beam, face, 40)
		label(g, "DRIVE NATION", UDim2.fromScale(0, 0.04), UDim2.fromScale(1, 0.62), 92, rgb(255, 200, 40), Enum.Font.GothamBlack)
		label(g, "DRIVING CENTRE", UDim2.fromScale(0, 0.64), UDim2.fromScale(1, 0.3), 40, Color3.new(1, 1, 1), Enum.Font.GothamBold)
	end
end

local function buildNoticeBoards()
	local folder = model("InfoBoards")
	local boards = {
		{ name = "WhatsNew", x = -110, z = -913, title = "WHAT'S NEW", lines = {
			"New spawn plaza!", "Leaderboards are live.", "Easier phone steering.", "", "COMING SOON", "Better cars", "Jobs and cash", "Daily rewards" } },
		{ name = "HowToPlay", x = -48, z = -913, title = "HOW TO PLAY", lines = {
			"1. Walk to a practice car.", "2. Get in and drive.", "3. Go to the office.", "4. Pass your tests.", "5. Get your licences!", "", "Have fun and drive safe!" } },
	}
	for _, b in boards do
		local cf = facing(b.x, b.z, SPAWN.X, SPAWN.Z + 4)
		local m, board = signBoard(b.name, cf, 9, 7.5, 2, folder)
		part({ Name = "Roof", Size = Vector3.new(10, 0.4, 1.6), CFrame = cf * CFrame.new(0, 9.75, 0.1), Color = rgb(255, 196, 40), Parent = m })
		local g = gui(board, Enum.NormalId.Front, 40)
		label(g, b.title, UDim2.fromOffset(0, 10), UDim2.new(1, 0, 0, 52), 44, rgb(255, 200, 40), Enum.Font.GothamBlack)
		for i, line in b.lines do
			local head = line == "COMING SOON"
			label(g, line, UDim2.fromOffset(24, 62 + i * 27), UDim2.new(1, -48, 0, 27), head and 26 or 25,
				head and rgb(255, 200, 40) or Color3.new(1, 1, 1), head and Enum.Font.GothamBlack or Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		end
	end
	-- direction sign at the north-east way out
	local cf = facing(-21, -981, CX, -915)
	local m, board = signBoard("DirectionSign", cf, 7, 3.2, 3.5, folder)
	local g = gui(board, Enum.NormalId.Front, 40)
	label(g, "Office & tests  ↑", UDim2.fromScale(0.05, 0.05), UDim2.fromScale(0.9, 0.45), 34, Color3.new(1, 1, 1), Enum.Font.GothamBold)
	label(g, "Practice cars  ↑", UDim2.fromScale(0.05, 0.5), UDim2.fromScale(0.9, 0.45), 34, rgb(255, 200, 40), Enum.Font.GothamBold)
	-- practice cars sign at the car park edge
	local cf2 = facing(-34, -989.5, -34, -950)
	local m2, board2 = signBoard("PracticeCarsSign", cf2, 9, 2.6, 2, folder)
	local g2 = gui(board2, Enum.NormalId.Front, 40)
	label(g2, "PRACTICE CARS", UDim2.fromScale(0, 0.05), UDim2.fromScale(1, 0.55), 46, rgb(255, 200, 40), Enum.Font.GothamBlack)
	label(g2, "Hop in and drive!", UDim2.fromScale(0, 0.58), UDim2.fromScale(1, 0.38), 30, Color3.new(1, 1, 1), Enum.Font.GothamBold)
end

local function buildGreenery()
	local g = model("Greenery")
	-- hedges round the edge (gaps hold trees)
	hedge(-132, -893.5, -96, -893.5, g)
	hedge(-90, -893.5, -60, -893.5, g)
	hedge(-54, -893.5, -38, -893.5, g)
	hedge(-132.6, -984, -132.6, -951, g)
	hedge(-132.6, -943, -132.6, -913, g)
	hedge(-132.6, -905, -132.6, -896, g)
	hedge(-17.4, -929, -17.4, -896, g)
	hedge(-17.4, -961, -17.4, -974, g)
	-- trees
	for _, t in { { -93, -894, 1.05 }, { -57, -894, 0.95 }, { -133, -947, 1.1 }, { -133, -909, 0.95 }, { -122, -925, 1.25 }, { -36, -925, 1.15 },
		{ -125, -982, 0.9 } } do
		tree(t[1], t[2], t[3], g)
	end
	-- planters beside the spawn and the arch
	planter(ground(-94, -900), 6, 3, g)
	planter(ground(-64, -900), 6, 3, g)
	planter(ground(-24, -955), 3, 6, g)
	planter(ground(-24, -935), 3, 6, g)
end

local function buildFurniture()
	local f = model("Furniture")
	local F = FOUNTAIN
	for _, deg in { 45, 135, 225, 315 } do
		local a = math.rad(deg)
		local x, z = F.X + math.cos(a) * 14, F.Z + math.sin(a) * 14
		bench(x, z, F.X, F.Z, f)
	end
	bench(-101, -963, -101, -990, f) -- watching the boards
	bench(-57, -963, -57, -990, f)
	bench(-115, -900, -115, -940, f)
	bench(-43, -900, -43, -940, f)
	bin(-110, -963, f); bin(-48, -963, f); bin(-104, -900, f)
	for _, l in { { -127, -955 }, { -127, -900 }, { -25, -900 }, { -25, -972 }, { -100, -925 }, { -58, -925 } } do
		lamp(l[1], l[2], f)
	end
	flag(-24, -964, rgb(30, 80, 200), f)
	flag(-24, -926, rgb(255, 196, 40), f)
end

-- footpath from the plaza to the zebra crossing in front of the office
local function buildPath()
	local m = model("FootpathToOffice")
	local c = rgb(196, 190, 178)
	part({ Name = "Path", Size = Vector3.new(5, 0.35, 24), CFrame = CFrame.new(-19.5, 0.175, -998), Material = Pave, Color = c, Parent = m })
	part({ Name = "Path", Size = Vector3.new(5, 0.35, 18), CFrame = CFrame.new(-19.5, 0.175, -1039), Material = Pave, Color = c, Parent = m })
	for i = 0, 4 do
		part({ Name = "WalkStripe", Size = Vector3.new(5, 0.05, 1.4), CFrame = CFrame.new(-19.5, 0.225, -1013 - i * 3.5), Color = Color3.new(1, 1, 1), Parent = m, CanCollide = false })
	end
end

local function placeSpawn()
	local sp = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	if not sp then sp = Instance.new("SpawnLocation") end
	sp.Name = "SpawnLocation"
	sp.Anchored = true
	sp.Size = Vector3.new(8, 0.2, 8)
	sp.CFrame = CFrame.new(SPAWN.X, 0.4, SPAWN.Z) -- faces north (towards the fountain and boards)
	sp.Transparency = 1
	sp.CanCollide = false
	sp.Neutral = true
	sp.Duration = 0
	for _, d in sp:GetChildren() do if d:IsA("Decal") then d:Destroy() end end
	sp.Parent = root
end

local function placePracticeCars()
	local cars = workspace:FindFirstChild("Cars")
	if not cars then return end
	local spots = { Car_C1_Auto = Vector3.new(-29, 2.01, -1002), Car_C1_Manual = Vector3.new(-39, 2.01, -1002) }
	for name, pos in spots do
		local car = cars:FindFirstChild(name)
		if car then
			car:PivotTo(CFrame.new(pos)) -- facing north, nose to the car park aisle
			car:SetAttribute("HomeCFrame", nil)
		end
	end
	-- the old visitor parking sign stood where the practice cars sign goes
	local vs = workspace.Town.DrivingCentre.Site:FindFirstChild("Sign_VisitorParking")
	if vs and vs:GetPivot().Position.X > -60 then vs:PivotTo(vs:GetPivot() + Vector3.new(-80, 0, 0)) end
	-- old trees standing in the middle of the plaza
	local trees = workspace.Town.DrivingCentre.Site:FindFirstChild("Trees")
	if trees then
		for _, t in trees:GetChildren() do
			local p = t:GetPivot().Position
			if p.X > X0 and p.X < X1 and p.Z > Z0 and p.Z < Z1 then t:Destroy() end
		end
	end
end

function P.build()
	rng = Random.new(2026)
	local parent = workspace.Town.DrivingCentre
	local old = parent:FindFirstChild("SpawnPlaza")
	if old then
		local sp = old:FindFirstChildWhichIsA("SpawnLocation", true)
		if sp then sp.Parent = workspace end
		old:Destroy()
	end
	root = Instance.new("Model")
	root.Name = "SpawnPlaza"
	buildPaving()
	buildFountain()
	buildBoards()
	buildArch()
	buildNoticeBoards()
	buildGreenery()
	buildFurniture()
	buildPath()
	root.Parent = parent
	placeSpawn()
	placePracticeCars()
	local n = 0
	for _, d in root:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
	return "SpawnPlaza built: " .. n .. " parts"
end

return P
