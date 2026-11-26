-- BuildingKit: detailed, varied buildings for the town (developer tool used by Claude).
-- Every builder takes: parent, name, frontPos (ground point in the middle of the front wall),
-- facing (direction the front faces), sizes, and a Random object so each building looks different.

local K = {}
local SM = Enum.Material.SmoothPlastic
local GLASS = Color3.fromRGB(140, 185, 215)
local WHITE = Color3.fromRGB(240, 240, 235)
local DARK = Color3.fromRGB(45, 45, 50)

K.Palette = {
	Brick = { Color3.fromRGB(165, 85, 65), Color3.fromRGB(185, 110, 80), Color3.fromRGB(140, 75, 60), Color3.fromRGB(200, 140, 100) },
	Render = { Color3.fromRGB(235, 228, 210), Color3.fromRGB(220, 210, 190), Color3.fromRGB(200, 215, 220), Color3.fromRGB(230, 215, 180), Color3.fromRGB(210, 225, 200), Color3.fromRGB(240, 220, 210) },
	Roof = { Color3.fromRGB(70, 60, 60), Color3.fromRGB(120, 60, 45), Color3.fromRGB(60, 70, 90), Color3.fromRGB(90, 90, 95), Color3.fromRGB(105, 75, 55) },
	Trim = { WHITE, Color3.fromRGB(230, 225, 210), Color3.fromRGB(60, 60, 65), Color3.fromRGB(35, 70, 60) },
	Door = { Color3.fromRGB(150, 30, 35), Color3.fromRGB(30, 60, 120), Color3.fromRGB(30, 90, 60), Color3.fromRGB(40, 40, 45), Color3.fromRGB(120, 80, 45), Color3.fromRGB(230, 200, 60) },
	Awning = { Color3.fromRGB(200, 40, 40), Color3.fromRGB(30, 110, 60), Color3.fromRGB(30, 80, 160), Color3.fromRGB(230, 160, 30), Color3.fromRGB(120, 60, 140), Color3.fromRGB(20, 120, 130) },
	Shop = { Color3.fromRGB(230, 220, 200), Color3.fromRGB(200, 120, 90), Color3.fromRGB(150, 180, 200), Color3.fromRGB(240, 235, 225), Color3.fromRGB(190, 170, 140), Color3.fromRGB(170, 200, 160), Color3.fromRGB(220, 190, 120), Color3.fromRGB(180, 150, 170), Color3.fromRGB(120, 140, 160) },
}
local Pal = K.Palette

local function pick(rng, t) return t[rng:NextInteger(1, #t)] end
local function shade(c, f) return Color3.new(math.clamp(c.R * f, 0, 1), math.clamp(c.G * f, 0, 1), math.clamp(c.B * f, 0, 1)) end
K.pick, K.shade = pick, shade

local function P(name, size, cf, color, mat, parent, o)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = mat or SM
	p.Anchored = true; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if o then
		if o.t then p.Transparency = o.t end
		if o.shape then p.Shape = o.shape end
		if o.ghost then p.CanCollide = false; p.CanTouch = false; p.CanQuery = false end
		if o.noShadow then p.CastShadow = false end
	end
	p.Parent = parent
	return p
end
local function Wd(name, size, cf, color, mat, parent, class)
	local p = Instance.new(class or "WedgePart")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = mat or SM; p.Anchored = true
	p.Parent = parent
	return p
end
K.P, K.Wd = P, Wd

local function label(part, face, text, fg, bg, font, ppS)
	local g = Instance.new("SurfaceGui"); g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = ppS or 40; g.LightInfluence = 0.2; g.Parent = part
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = bg and 0 or 1
	if bg then t.BackgroundColor3 = bg end
	t.Text = text; t.TextScaled = true; t.Font = font or Enum.Font.GothamBold; t.TextColor3 = fg; t.Parent = g
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0.04, 0); pad.PaddingRight = UDim.new(0.04, 0); pad.PaddingTop = UDim.new(0.1, 0); pad.PaddingBottom = UDim.new(0.1, 0); pad.Parent = t
	return t
end
K.label = label

-- CFrame at the centre of the footprint on the ground; -Z faces the front
local function frame(front, facing, d, y)
	return CFrame.lookAt(Vector3.new(front.X, y or 0, front.Z), Vector3.new(front.X + facing.X, y or 0, front.Z + facing.Z)) * CFrame.new(0, 0, d / 2)
end
K.frame = frame

local function model(name, parent) local m = Instance.new("Model"); m.Name = name; m.Parent = parent; return m end

-- a window (frame + glass) on a wall whose front face is at local z = zFace
local function window(m, base, x, y, zFace, ww, wh, frameC)
	P("WindowFrame", Vector3.new(ww + 0.7, wh + 1, 0.25), base * CFrame.new(x, y - 0.15, zFace - 0.12), frameC or WHITE, SM, m)
	P("Glass", Vector3.new(ww, wh, 0.25), base * CFrame.new(x, y, zFace - 0.2), GLASS, Enum.Material.Glass, m, { t = 0.1 })
end
K.window = window

local function pitchedRoof(m, base, w, d, yTop, roofH, color, overhang)
	overhang = overhang or 1
	for _, s in { -1, 1 } do
		Wd("Roof", Vector3.new(w + overhang, roofH, d / 2 + overhang / 2), base * CFrame.new(0, yTop + roofH / 2, s * (d / 4 + overhang / 4)) * CFrame.Angles(0, s > 0 and math.pi or 0, 0), color, Enum.Material.Slate, m)
	end
	P("Ridge", Vector3.new(w + overhang + 0.2, 0.45, 0.7), base * CFrame.new(0, yTop + roofH, 0), shade(color, 0.75), SM, m)
end

-- pyramid roof from 4 corner wedges
local function pyramid(m, cf, w, h, color, mat)
	for i = 0, 3 do
		local rot = CFrame.Angles(0, math.rad(90 * i), 0)
		Wd("Spire", Vector3.new(w / 2, h, w / 2), cf * rot * CFrame.new(w / 4, h / 2, -w / 4) * CFrame.Angles(0, math.pi, 0), color, mat or Enum.Material.Slate, m, "CornerWedgePart")
	end
end
K.pyramid = pyramid

---------------------------------------------------------------- HOUSES
-- detached two-storey house with chimney, porch, garden hedge/fence and optional garage
function K.house(parent, name, front, facing, w, d, rng, o)
	o = o or {}
	local m = model(name, parent)
	local base = frame(front, facing, d)
	local useBrick = rng:NextNumber() < 0.55
	local wallC = useBrick and pick(rng, Pal.Brick) or pick(rng, Pal.Render)
	local roofC, trimC, doorC = pick(rng, Pal.Roof), pick(rng, { WHITE, WHITE, Color3.fromRGB(230, 225, 210) }), pick(rng, Pal.Door)
	local h = 13
	m.PrimaryPart = P("Walls", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), wallC, useBrick and Enum.Material.Brick or Enum.Material.Plaster, m)
	P("Plinth", Vector3.new(w + 0.3, 1, d + 0.3), base * CFrame.new(0, 0.5, 0), shade(wallC, 0.6), Enum.Material.Concrete, m)
	pitchedRoof(m, base, w, d, h, 6, roofC, 1.2)
	local cx = (rng:NextNumber() < 0.5 and -1 or 1) * (w / 2 - 3)
	P("Chimney", Vector3.new(2.2, 6, 2.2), base * CFrame.new(cx, h + 4.5, 1.5), shade(wallC, 0.9), Enum.Material.Brick, m)
	P("ChimneyPot", Vector3.new(0.8, 1.2, 0.8), base * CFrame.new(cx, h + 8, 1.5), Color3.fromRGB(150, 80, 60), SM, m)
	local fz = -d / 2
	local side = rng:NextNumber() < 0.5 and -1 or 1
	local doorX = side * w / 4
	P("DoorFrame", Vector3.new(4.4, 8, 0.3), base * CFrame.new(doorX, 4, fz - 0.1), trimC, SM, m)
	P("Door", Vector3.new(3.4, 7.2, 0.3), base * CFrame.new(doorX, 3.7, fz - 0.22), doorC, Enum.Material.Wood, m)
	P("Step", Vector3.new(5, 0.5, 2), base * CFrame.new(doorX, 0.25, fz - 1), Color3.fromRGB(170, 170, 165), Enum.Material.Concrete, m)
	if rng:NextNumber() < 0.5 then
		P("PorchRoof", Vector3.new(6.5, 0.4, 3.2), base * CFrame.new(doorX, 8.7, fz - 1.6), trimC, SM, m)
		for _, px in { -2.9, 2.9 } do P("PorchPost", Vector3.new(0.4, 8.5, 0.4), base * CFrame.new(doorX + px, 4.25, fz - 3), trimC, SM, m) end
	end
	window(m, base, -doorX, 4.3, fz, 6, 4, trimC)
	local ups = w >= 22 and { -w / 3, 0, w / 3 } or { -w / 4, w / 4 }
	for _, x in ups do window(m, base, x, 10, fz, 3.6, 3.6, trimC) end
	if o.garage ~= false and rng:NextNumber() < 0.45 then
		local gx = -side * (w / 2 + 5)
		P("Garage", Vector3.new(10, 9, d - 4), base * CFrame.new(gx, 4.5, 2), shade(wallC, 0.95), useBrick and Enum.Material.Brick or Enum.Material.Plaster, m)
		P("GarageRoof", Vector3.new(10.6, 0.5, d - 3.4), base * CFrame.new(gx, 9.2, 2), shade(roofC, 0.9), SM, m)
		P("GarageDoor", Vector3.new(8, 7, 0.3), base * CFrame.new(gx, 3.5, fz + 2 - 0.15), Color3.fromRGB(225, 225, 220), Enum.Material.DiamondPlate, m)
		P("Driveway", Vector3.new(9, 0.15, 6), base * CFrame.new(gx, 0.08, fz - 1), Color3.fromRGB(120, 120, 125), Enum.Material.Concrete, m)
	end
	if o.garden ~= false then
		P("Path", Vector3.new(3, 0.15, 5), base * CFrame.new(doorX, 0.08, fz - 3.5), Color3.fromRGB(175, 170, 160), Enum.Material.Concrete, m)
		local hedge = rng:NextNumber() < 0.55
		local segW = (w / 2 + doorX * (side > 0 and 1 or -1)) - 2
		for _, s in { -1, 1 } do
			-- two pieces either side of the path
			local len = (s == side) and (w / 2 - math.abs(doorX) - 2) or (w / 2 + math.abs(doorX) - 2)
			if len > 1 then
				local x = doorX + s * (2 + len / 2)
				if hedge then
					P("Hedge", Vector3.new(len, 2.4, 1.6), base * CFrame.new(x, 1.2, fz - 6), Color3.fromRGB(45, 100, 45), Enum.Material.LeafyGrass, m)
				else
					P("Fence", Vector3.new(len, 1.8, 0.3), base * CFrame.new(x, 0.9, fz - 6), WHITE, Enum.Material.Wood, m)
				end
			end
		end
	end
	return m
end

-- narrow terraced house (sits right behind the pavement)
function K.terrace(parent, name, front, facing, w, d, rng)
	local m = model(name, parent)
	local base = frame(front, facing, d)
	local useBrick = rng:NextNumber() < 0.7
	local wallC = useBrick and pick(rng, Pal.Brick) or pick(rng, Pal.Render)
	local roofC, doorC = pick(rng, Pal.Roof), pick(rng, Pal.Door)
	local h = 13
	m.PrimaryPart = P("Walls", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), wallC, useBrick and Enum.Material.Brick or Enum.Material.Plaster, m)
	pitchedRoof(m, base, w, d, h, 5.5, roofC, 0.6)
	P("Chimney", Vector3.new(1.8, 5, 1.8), base * CFrame.new(w / 2 - 1.2, h + 4, 1), shade(wallC, 0.9), Enum.Material.Brick, m)
	local fz = -d / 2
	local doorX = (rng:NextNumber() < 0.5 and -1 or 1) * (w / 2 - 3.5)
	P("DoorFrame", Vector3.new(4.2, 8, 0.3), base * CFrame.new(doorX, 4, fz - 0.1), WHITE, SM, m)
	P("Door", Vector3.new(3.2, 7.2, 0.3), base * CFrame.new(doorX, 3.7, fz - 0.22), doorC, Enum.Material.Wood, m)
	P("Step", Vector3.new(4.6, 0.5, 1.4), base * CFrame.new(doorX, 0.45, fz - 0.7), Color3.fromRGB(170, 170, 165), Enum.Material.Concrete, m)
	if rng:NextNumber() < 0.5 then
		-- bay window
		local bx = -doorX * 0.45
		P("BayWindow", Vector3.new(7, 6, 2), base * CFrame.new(bx, 4, fz - 1), WHITE, SM, m)
		P("BayGlass", Vector3.new(6, 4.2, 0.3), base * CFrame.new(bx, 4.4, fz - 2.05), GLASS, Enum.Material.Glass, m)
		P("BayRoof", Vector3.new(7.4, 0.5, 2.4), base * CFrame.new(bx, 7.2, fz - 1), shade(roofC, 1.1), SM, m)
	else
		window(m, base, -doorX * 0.45, 4.3, fz, 5, 4, WHITE)
	end
	window(m, base, -w / 4, 10, fz, 3.4, 3.6, WHITE)
	window(m, base, w / 4, 10, fz, 3.4, 3.6, WHITE)
	return m
end

-- low bungalow with big window and attached garage
function K.bungalow(parent, name, front, facing, w, d, rng)
	local m = model(name, parent)
	local base = frame(front, facing, d)
	local wallC = pick(rng, Pal.Render)
	local roofC, doorC = pick(rng, Pal.Roof), pick(rng, Pal.Door)
	local h = 9
	m.PrimaryPart = P("Walls", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), wallC, Enum.Material.Plaster, m)
	P("Plinth", Vector3.new(w + 0.3, 1, d + 0.3), base * CFrame.new(0, 0.5, 0), shade(wallC, 0.6), Enum.Material.Concrete, m)
	pitchedRoof(m, base, w, d, h, 5, roofC, 2)
	local fz = -d / 2
	P("Door", Vector3.new(3.4, 7.2, 0.3), base * CFrame.new(0, 3.7, fz - 0.2), doorC, Enum.Material.Wood, m)
	P("DoorFrame", Vector3.new(4.4, 8, 0.3), base * CFrame.new(0, 4, fz - 0.1), WHITE, SM, m)
	window(m, base, -w / 4 - 1, 4.5, fz, 8, 4, WHITE)
	window(m, base, w / 4 + 1, 4.5, fz, 5, 4, WHITE)
	P("Path", Vector3.new(3, 0.15, 5), base * CFrame.new(0, 0.08, fz - 3.5), Color3.fromRGB(175, 170, 160), Enum.Material.Concrete, m)
	for _, s in { -1, 1 } do
		P("Hedge", Vector3.new(w / 2 - 2, 2.2, 1.5), base * CFrame.new(s * (w / 4 + 1), 1.1, fz - 6), Color3.fromRGB(50, 105, 45), Enum.Material.LeafyGrass, m)
	end
	return m
end

---------------------------------------------------------------- SHOPS & OFFICES
-- shop with shopfront, fascia sign, striped awning, upper-floor windows and roof details. y0 = ground level (pavement 0.7)
function K.shop(parent, name, front, facing, w, d, h, rng, signText, y0)
	y0 = y0 or 0.7
	local m = model(name, parent)
	local base = frame(front, facing, d, y0)
	local wallC = pick(rng, Pal.Shop)
	local trimC = pick(rng, Pal.Trim)
	local brick = rng:NextNumber() < 0.4
	m.PrimaryPart = P("Body", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), wallC, brick and Enum.Material.Brick or Enum.Material.Plaster, m)
	local fz = -d / 2
	for _, s in { -1, 1 } do P("Pilaster", Vector3.new(1.2, 10.6, 0.8), base * CFrame.new(s * (w / 2 - 0.6), 5.3, fz - 0.3), trimC, SM, m) end
	P("StallRiser", Vector3.new(w - 2.4, 1.6, 0.5), base * CFrame.new(0, 0.8, fz - 0.2), shade(trimC, 0.7), SM, m)
	local winW = w - 9
	P("DisplayWindow", Vector3.new(winW, 6.2, 0.3), base * CFrame.new(-2.6, 4.8, fz - 0.15), GLASS, Enum.Material.Glass, m, { t = 0.2 })
	P("Mullion", Vector3.new(0.4, 6.2, 0.45), base * CFrame.new(-2.6, 4.8, fz - 0.2), trimC, SM, m)
	P("DoorSurround", Vector3.new(4.6, 8.2, 0.35), base * CFrame.new(w / 2 - 4.4, 4.1, fz - 0.15), trimC, SM, m)
	P("Door", Vector3.new(3.4, 7.4, 0.4), base * CFrame.new(w / 2 - 4.4, 3.7, fz - 0.22), GLASS, Enum.Material.Glass, m, { t = 0.3 })
	local fasciaC = pick(rng, { DARK, Color3.fromRGB(25, 50, 90), Color3.fromRGB(90, 25, 30), Color3.fromRGB(20, 70, 50), WHITE })
	local fascia = P("Fascia", Vector3.new(w - 1, 2.6, 0.6), base * CFrame.new(0, 9.4, fz - 0.35), fasciaC, SM, m)
	local fonts = { Enum.Font.GothamBold, Enum.Font.Bodoni, Enum.Font.Fondamento, Enum.Font.FredokaOne, Enum.Font.Oswald, Enum.Font.Merriweather }
	label(fascia, Enum.NormalId.Front, signText, fasciaC == WHITE and DARK or WHITE, nil, pick(rng, fonts))
	if rng:NextNumber() < 0.65 then
		local awC = pick(rng, Pal.Awning)
		local stripes = math.max(3, math.floor((w - 2) / 3))
		local sw = (w - 2) / stripes
		for i = 1, stripes do
			local c = (i % 2 == 0) and WHITE or awC
			P("Awning", Vector3.new(sw, 0.3, 4.2), base * CFrame.new(-w / 2 + 1 + sw * (i - 0.5), 7.9, fz - 2.1) * CFrame.Angles(math.rad(-18), 0, 0), c, Enum.Material.Fabric, m, { ghost = true })
		end
		P("Valance", Vector3.new(w - 2, 0.8, 0.15), base * CFrame.new(0, 6.95, fz - 4.05), awC, Enum.Material.Fabric, m, { ghost = true })
	end
	local floors = math.floor((h - 11) / 7)
	local cols = math.max(1, math.floor((w - 2) / 8))
	local sp = w / cols
	for f = 1, floors do
		for i = 1, cols do
			window(m, base, -w / 2 + sp * (i - 0.5), 11 + (f - 0.5) * 7 + 0.5, fz, 3.4, 4.2, trimC)
		end
	end
	P("Cornice", Vector3.new(w + 0.6, 0.9, d + 0.6), base * CFrame.new(0, h - 0.45, 0), trimC, SM, m)
	if rng:NextNumber() < 0.5 then
		P("ACUnit", Vector3.new(4, 2, 3), base * CFrame.new(rng:NextNumber(-w / 4, w / 4), h + 1, d / 4), Color3.fromRGB(180, 180, 185), Enum.Material.Metal, m)
	end
	return m
end

-- glass office tower with stone podium, entrance canopy, vertical fins and a rooftop crown
function K.office(parent, name, front, facing, w, d, h, rng, sign, y0)
	y0 = y0 or 0.7
	local m = model(name, parent)
	local base = frame(front, facing, d, y0)
	local glassC = pick(rng, { Color3.fromRGB(110, 150, 185), Color3.fromRGB(90, 130, 150), Color3.fromRGB(130, 160, 170), Color3.fromRGB(80, 100, 130) })
	local finC = pick(rng, { Color3.fromRGB(200, 200, 205), Color3.fromRGB(60, 60, 65), Color3.fromRGB(170, 150, 120) })
	local stoneC = pick(rng, { Color3.fromRGB(205, 200, 190), Color3.fromRGB(150, 150, 150), Color3.fromRGB(180, 165, 140) })
	local fz = -d / 2
	m.PrimaryPart = P("Podium", Vector3.new(w, 10, d), base * CFrame.new(0, 5, 0), stoneC, Enum.Material.Limestone, m)
	P("Lobby", Vector3.new(w - 8, 7.5, 0.4), base * CFrame.new(0, 4, fz - 0.15), GLASS, Enum.Material.Glass, m, { t = 0.2 })
	P("Canopy", Vector3.new(16, 0.6, 6), base * CFrame.new(0, 8.6, fz - 3), DARK, Enum.Material.Metal, m)
	if sign then
		local band = P("SignBand", Vector3.new(math.min(w - 4, 30), 1.8, 0.4), base * CFrame.new(0, 9.4, fz - 0.4), DARK, SM, m)
		label(band, Enum.NormalId.Front, sign, WHITE)
	end
	local th = h - 10
	P("Tower", Vector3.new(w - 2, th, d - 2), base * CFrame.new(0, 10 + th / 2, 0), glassC, Enum.Material.Glass, m)
	local n = math.max(2, math.floor((w - 2) / 7))
	for i = 0, n do
		local x = -(w - 2) / 2 + i * (w - 2) / n
		P("Fin", Vector3.new(0.6, th, 0.8), base * CFrame.new(x, 10 + th / 2, fz + 1 - 0.35), finC, Enum.Material.Metal, m)
	end
	for f = 1, math.floor(th / 16) do
		P("Band", Vector3.new(w - 1.4, 0.9, d - 1.4), base * CFrame.new(0, 10 + f * 16, 0), finC, Enum.Material.Metal, m)
	end
	P("Crown", Vector3.new(w - 8, 5, d - 8), base * CFrame.new(0, h + 2.5, 0), finC, Enum.Material.Metal, m)
	P("Plant", Vector3.new(6, 3, 5), base * CFrame.new(w / 6, h + 6.5, d / 6), Color3.fromRGB(150, 150, 155), Enum.Material.Metal, m)
	if rng:NextNumber() < 0.5 then
		P("Antenna", Vector3.new(0.5, 14, 0.5), base * CFrame.new(-w / 6, h + 12, 0), Color3.fromRGB(200, 60, 60), Enum.Material.Metal, m)
	end
	return m
end

-- apartment block with balconies
function K.apartments(parent, name, front, facing, w, d, h, rng, y0)
	y0 = y0 or 0
	local m = model(name, parent)
	local base = frame(front, facing, d, y0)
	local wallC = rng:NextNumber() < 0.5 and pick(rng, Pal.Brick) or pick(rng, Pal.Render)
	local trimC = pick(rng, { WHITE, Color3.fromRGB(70, 70, 75), Color3.fromRGB(190, 190, 185) })
	local fz = -d / 2
	m.PrimaryPart = P("Body", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), wallC, Enum.Material.Brick, m)
	P("GroundFloor", Vector3.new(w + 0.4, 8, d + 0.4), base * CFrame.new(0, 4, 0), shade(wallC, 0.8), Enum.Material.Concrete, m)
	P("Entrance", Vector3.new(7, 7, 0.4), base * CFrame.new(0, 3.5, fz - 0.3), GLASS, Enum.Material.Glass, m, { t = 0.2 })
	P("EntranceCanopy", Vector3.new(10, 0.5, 4), base * CFrame.new(0, 7.6, fz - 2), trimC, SM, m)
	local bays = math.max(2, math.floor(w / 14))
	local sp = w / bays
	for f = 1, math.floor(h / 8) - 1 do
		local y = f * 8
		for b = 1, bays do
			local x = -w / 2 + sp * (b - 0.5)
			P("BalconyDoor", Vector3.new(5, 5.6, 0.25), base * CFrame.new(x, y + 3, fz - 0.15), GLASS, Enum.Material.Glass, m)
			P("Balcony", Vector3.new(8, 0.5, 3), base * CFrame.new(x, y + 0.25, fz - 1.5), Color3.fromRGB(190, 190, 185), Enum.Material.Concrete, m)
			P("Railing", Vector3.new(8, 2.2, 0.2), base * CFrame.new(x, y + 1.6, fz - 2.9), Color3.fromRGB(170, 200, 190), Enum.Material.Glass, m, { t = 0.35 })
		end
	end
	P("Parapet", Vector3.new(w + 0.6, 1.2, d + 0.6), base * CFrame.new(0, h + 0.6, 0), trimC, SM, m)
	P("WaterTank", Vector3.new(5, 4, 5), base * CFrame.new(w / 4, h + 2, d / 5), Color3.fromRGB(120, 120, 125), Enum.Material.Metal, m)
	return m
end

---------------------------------------------------------------- BIG / SPECIAL BUILDINGS
local function columns(m, base, w, fz, h, n, color)
	for i = 0, n - 1 do
		local x = -w / 2 + w * (i + 0.5) / n
		P("Column", Vector3.new(h, 1.8, 1.8), base * CFrame.new(x, h / 2 + 1.5, fz - 3) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.Marble, m, { shape = Enum.PartType.Cylinder })
	end
end

-- classic civic building: steps, columns, pediment, optional clock tower
function K.civic(parent, name, front, facing, w, d, h, rng, sign, withTower, y0)
	y0 = y0 or 0.7
	local m = model(name, parent)
	local base = frame(front, facing, d, y0)
	local stone = pick(rng, { Color3.fromRGB(225, 218, 200), Color3.fromRGB(210, 205, 195), Color3.fromRGB(200, 180, 150) })
	local fz = -d / 2
	m.PrimaryPart = P("Body", Vector3.new(w, h, d - 6), base * CFrame.new(0, h / 2, 3), stone, Enum.Material.Limestone, m)
	for i = 1, 3 do
		P("Step_" .. i, Vector3.new(w * 0.6 + (4 - i) * 2, 0.5, 6 - i), base * CFrame.new(0, 0.25 + (i - 1) * 0.5, fz + 3 - (6 - i) / 2), Color3.fromRGB(190, 190, 185), Enum.Material.Concrete, m)
	end
	P("PorticoFloor", Vector3.new(w * 0.6, 1.5, 6), base * CFrame.new(0, 0.75, fz + 3), stone, Enum.Material.Limestone, m)
	columns(m, base, w * 0.55, fz + 3.5, h - 4, 6, WHITE)
	P("Entablature", Vector3.new(w * 0.62, 2, 7), base * CFrame.new(0, h - 1.5, fz + 3), stone, Enum.Material.Limestone, m)
	for _, s in { -1, 1 } do
		Wd("Pediment", Vector3.new(7, 5, w * 0.31), base * CFrame.new(s * w * 0.155, h + 2, fz + 3) * CFrame.Angles(0, math.rad(s > 0 and -90 or 90), 0), stone, Enum.Material.Limestone, m)
	end
	local board = P("NameBoard", Vector3.new(w * 0.45, 1.6, 0.3), base * CFrame.new(0, h - 1.5, fz - 0.55), stone, SM, m)
	label(board, Enum.NormalId.Front, sign, Color3.fromRGB(60, 50, 40), nil, Enum.Font.Bodoni)
	for i = 1, 4 do
		local x = (i <= 2 and -1 or 1) * (w * 0.31 + (i % 2) * 5 + 2)
		if math.abs(x) < w / 2 - 2 then window(m, base, x, h * 0.5, fz + 6, 3, 7, stone) end
	end
	if withTower then
		P("ClockTower", Vector3.new(8, 14, 8), base * CFrame.new(0, h + 7, 6), stone, Enum.Material.Limestone, m)
		local face = P("ClockFace", Vector3.new(0.3, 5, 5), base * CFrame.new(0, h + 9, 1.9) * CFrame.Angles(0, math.rad(90), 0), WHITE, SM, m, { shape = Enum.PartType.Cylinder })
		P("ClockHands", Vector3.new(0.4, 2, 0.3), base * CFrame.new(0, h + 9.6, 1.65), DARK, SM, m)
		pyramid(m, base * CFrame.new(0, h + 14, 6), 9, 6, Color3.fromRGB(60, 90, 80), Enum.Material.Metal)
	end
	return m
end

function K.school(parent, name, front, facing, rng, y0)
	y0 = y0 or 0
	local m = model(name, parent)
	local w, d = 90, 30
	local base = frame(front, facing, d, y0)
	local brickC = Color3.fromRGB(170, 95, 70)
	m.PrimaryPart = P("MainBlock", Vector3.new(w, 16, d), base * CFrame.new(0, 8, 0), brickC, Enum.Material.Brick, m)
	P("Wing", Vector3.new(26, 16, 50), base * CFrame.new(w / 2 - 13, 8, d / 2 + 25), brickC, Enum.Material.Brick, m)
	P("RoofTrim", Vector3.new(w + 0.6, 1, d + 0.6), base * CFrame.new(0, 16.5, 0), WHITE, SM, m)
	P("Entrance", Vector3.new(12, 8, 0.4), base * CFrame.new(0, 4, -d / 2 - 0.2), GLASS, Enum.Material.Glass, m, { t = 0.2 })
	P("EntranceCanopy", Vector3.new(16, 0.6, 5), base * CFrame.new(0, 8.6, -d / 2 - 2.5), Color3.fromRGB(30, 80, 140), SM, m)
	local sign = P("Sign", Vector3.new(30, 3, 0.4), base * CFrame.new(0, 13, -d / 2 - 0.25), Color3.fromRGB(30, 80, 140), SM, m)
	label(sign, Enum.NormalId.Front, "GREENFIELD SCHOOL", WHITE)
	for _, y in { 4.5, 11.5 } do
		for i = 1, 8 do
			local x = -w / 2 + 6 + (i - 1) * 11
			if math.abs(x) > 9 then window(m, base, x, y, -d / 2, 6, 4, WHITE) end
		end
	end
	-- playing field with lines
	local field = base * CFrame.new(-15, 0, d / 2 + 40)
	P("PlayingField", Vector3.new(60, 0.3, 60), field * CFrame.new(0, 0.15, 0), Color3.fromRGB(90, 160, 70), Enum.Material.Grass, m)
	for _, z in { -27, 27 } do P("FieldLine", Vector3.new(54, 0.05, 0.4), field * CFrame.new(0, 0.32, z), WHITE, SM, m, { ghost = true }) end
	for _, x in { -27, 27 } do P("FieldLine", Vector3.new(0.4, 0.05, 54), field * CFrame.new(x, 0.32, 0), WHITE, SM, m, { ghost = true }) end
	P("CentreLine", Vector3.new(54, 0.05, 0.4), field * CFrame.new(0, 0.32, 0), WHITE, SM, m, { ghost = true })
	for _, z in { -27, 27 } do
		P("Goal", Vector3.new(8, 4, 0.4), field * CFrame.new(0, 2, z), WHITE, Enum.Material.Metal, m, { t = 0.3 })
	end
	P("FlagPole", Vector3.new(0.4, 18, 0.4), base * CFrame.new(-w / 2 + 4, 9, -d / 2 - 6), Color3.fromRGB(200, 200, 200), Enum.Material.Metal, m)
	P("Flag", Vector3.new(0.1, 3, 5), base * CFrame.new(-w / 2 + 4, 16.5, -d / 2 - 3.5), Color3.fromRGB(30, 80, 140), Enum.Material.Fabric, m)
	return m
end

function K.hospital(parent, name, front, facing, rng, y0)
	y0 = y0 or 0
	local m = model(name, parent)
	local w, d, h = 80, 40, 40
	local base = frame(front, facing, d, y0)
	m.PrimaryPart = P("Body", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), Color3.fromRGB(240, 240, 238), Enum.Material.SmoothPlastic, m)
	for f = 1, 4 do
		P("WindowBand", Vector3.new(w - 4, 3.5, 0.3), base * CFrame.new(0, f * 8 + 1, -d / 2 - 0.1), GLASS, Enum.Material.Glass, m)
	end
	P("Canopy", Vector3.new(24, 0.8, 10), base * CFrame.new(-w / 4, 8.5, -d / 2 - 5), Color3.fromRGB(30, 100, 160), SM, m)
	for _, x in { -11, 11 } do P("CanopyPost", Vector3.new(0.8, 8.5, 0.8), base * CFrame.new(-w / 4 + x, 4.25, -d / 2 - 9.5), WHITE, Enum.Material.Metal, m) end
	local sign = P("Sign", Vector3.new(26, 4, 0.4), base * CFrame.new(w / 5, h - 3, -d / 2 - 0.25), Color3.fromRGB(30, 100, 160), SM, m)
	label(sign, Enum.NormalId.Front, "HOSPITAL", WHITE)
	P("CrossV", Vector3.new(2.4, 7, 0.4), base * CFrame.new(-w / 4, h - 4, -d / 2 - 0.3), Color3.fromRGB(210, 30, 30), SM, m)
	P("CrossH", Vector3.new(7, 2.4, 0.4), base * CFrame.new(-w / 4, h - 4, -d / 2 - 0.3), Color3.fromRGB(210, 30, 30), SM, m)
	local pad = P("Helipad", Vector3.new(0.4, 22, 22), base * CFrame.new(0, h + 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(70, 70, 75), Enum.Material.Concrete, m, { shape = Enum.PartType.Cylinder })
	local hp = P("HelipadH", Vector3.new(8, 0.05, 8), base * CFrame.new(0, h + 0.45, 0), WHITE, SM, m, { t = 1, ghost = true })
	label(hp, Enum.NormalId.Top, "H", WHITE, nil, Enum.Font.GothamBlack)
	P("AmbulanceBayLine", Vector3.new(20, 0.05, 0.4), base * CFrame.new(-w / 4, 0.25, -d / 2 - 12), Color3.fromRGB(240, 200, 40), SM, m, { ghost = true })
	return m
end

function K.policeStation(parent, name, front, facing, rng, y0)
	y0 = y0 or 0
	local m = model(name, parent)
	local w, d, h = 50, 30, 18
	local base = frame(front, facing, d, y0)
	m.PrimaryPart = P("Body", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), Color3.fromRGB(200, 195, 185), Enum.Material.Brick, m)
	P("BlueBand", Vector3.new(w + 0.4, 2.5, d + 0.4), base * CFrame.new(0, h - 1.5, 0), Color3.fromRGB(25, 50, 120), SM, m)
	local sign = P("Sign", Vector3.new(22, 2.4, 0.3), base * CFrame.new(0, h - 1.5, -d / 2 - 0.4), Color3.fromRGB(25, 50, 120), SM, m)
	label(sign, Enum.NormalId.Front, "POLICE", WHITE, nil, Enum.Font.GothamBlack)
	P("Entrance", Vector3.new(8, 8, 0.4), base * CFrame.new(0, 4, -d / 2 - 0.2), GLASS, Enum.Material.Glass, m, { t = 0.2 })
	P("LampPost", Vector3.new(0.5, 10, 0.5), base * CFrame.new(-6, 5, -d / 2 - 3), DARK, Enum.Material.Metal, m)
	P("BlueLamp", Vector3.new(1.6, 1.8, 1.6), base * CFrame.new(-6, 10.6, -d / 2 - 3), Color3.fromRGB(40, 90, 230), Enum.Material.Neon, m, { noShadow = true })
	for _, x in { -18, -10, 10, 18 } do
		window(m, base, x, 5, -d / 2, 5, 4, WHITE)
		window(m, base, x, 11.5, -d / 2, 5, 4, WHITE)
	end
	return m
end

function K.fireStation(parent, name, front, facing, rng, y0)
	y0 = y0 or 0
	local m = model(name, parent)
	local w, d, h = 56, 34, 20
	local base = frame(front, facing, d, y0)
	m.PrimaryPart = P("Body", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), Color3.fromRGB(160, 70, 55), Enum.Material.Brick, m)
	for i, x in { -16, 0, 16 } do
		P("BayDoor_" .. i, Vector3.new(12, 13, 0.4), base * CFrame.new(x, 6.5, -d / 2 - 0.2), Color3.fromRGB(200, 30, 30), Enum.Material.DiamondPlate, m)
		P("Apron_" .. i, Vector3.new(12, 0.1, 12), base * CFrame.new(x, 0.1, -d / 2 - 6), Color3.fromRGB(150, 150, 150), Enum.Material.Concrete, m)
	end
	local sign = P("Sign", Vector3.new(30, 2.6, 0.3), base * CFrame.new(0, 16.5, -d / 2 - 0.2), WHITE, SM, m)
	label(sign, Enum.NormalId.Front, "FIRE STATION", Color3.fromRGB(190, 20, 20), nil, Enum.Font.GothamBlack)
	P("HoseTower", Vector3.new(10, 34, 10), base * CFrame.new(w / 2 - 5, 17, d / 2 - 5), Color3.fromRGB(150, 65, 50), Enum.Material.Brick, m)
	P("TowerCap", Vector3.new(11, 1, 11), base * CFrame.new(w / 2 - 5, 34.5, d / 2 - 5), WHITE, SM, m)
	return m
end

function K.hotel(parent, name, front, facing, rng, y0)
	y0 = y0 or 0.7
	local m = model(name, parent)
	local w, d, h = 46, 32, 64
	local base = frame(front, facing, d, y0)
	m.PrimaryPart = P("Body", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), Color3.fromRGB(225, 215, 195), Enum.Material.Limestone, m)
	for f = 1, 7 do
		for i = 1, 5 do window(m, base, -w / 2 + (i - 0.5) * w / 5, 8 + f * 7.5, -d / 2, 4, 4.5, Color3.fromRGB(150, 120, 80)) end
	end
	P("Canopy", Vector3.new(20, 0.8, 9), base * CFrame.new(0, 8.5, -d / 2 - 4.5), Color3.fromRGB(110, 20, 30), Enum.Material.Fabric, m)
	for _, x in { -9, 9 } do P("CanopyPost", Vector3.new(0.6, 8.5, 0.6), base * CFrame.new(x, 4.25, -d / 2 - 8.6), Color3.fromRGB(200, 170, 80), Enum.Material.Metal, m) end
	P("Doors", Vector3.new(8, 7.5, 0.4), base * CFrame.new(0, 3.75, -d / 2 - 0.2), Color3.fromRGB(200, 170, 80), Enum.Material.Glass, m, { t = 0.2 })
	local sign = P("Sign", Vector3.new(30, 5, 0.6), base * CFrame.new(0, h + 3, -d / 2 + 1), Color3.fromRGB(110, 20, 30), SM, m)
	label(sign, Enum.NormalId.Front, "GRAND HOTEL", Color3.fromRGB(240, 210, 120), nil, Enum.Font.Bodoni)
	for _, x in { -12, 12 } do
		P("FlagPole", Vector3.new(0.3, 10, 0.3), base * CFrame.new(x, 13, -d / 2 - 1) * CFrame.Angles(math.rad(-35), 0, 0), Color3.fromRGB(200, 200, 200), Enum.Material.Metal, m)
	end
	return m
end

function K.cinema(parent, name, front, facing, rng, y0)
	y0 = y0 or 0.7
	local m = model(name, parent)
	local w, d, h = 50, 50, 24
	local base = frame(front, facing, d, y0)
	m.PrimaryPart = P("Body", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), Color3.fromRGB(60, 50, 70), Enum.Material.SmoothPlastic, m)
	P("Foyer", Vector3.new(w - 6, 8, 0.4), base * CFrame.new(0, 4, -d / 2 - 0.2), GLASS, Enum.Material.Glass, m, { t = 0.2 })
	local marquee = P("Marquee", Vector3.new(w - 4, 5, 5), base * CFrame.new(0, 11, -d / 2 - 2.5), Color3.fromRGB(30, 25, 35), SM, m)
	label(marquee, Enum.NormalId.Front, "NOW SHOWING:  ROAD TRIP 3", Color3.fromRGB(255, 220, 90))
	P("MarqueeLights", Vector3.new(w - 3.6, 0.4, 5.4), base * CFrame.new(0, 13.7, -d / 2 - 2.5), Color3.fromRGB(255, 230, 150), Enum.Material.Neon, m, { noShadow = true })
	local sign = P("BigSign", Vector3.new(8, 16, 1), base * CFrame.new(w / 2 - 6, h + 2, -d / 2 - 1), Color3.fromRGB(200, 30, 40), SM, m)
	label(sign, Enum.NormalId.Front, "C\nI\nN\nE\nM\nA", WHITE, nil, Enum.Font.GothamBlack)
	for _, x in { -18, 18 } do
		P("PosterFrame", Vector3.new(6, 8, 0.4), base * CFrame.new(x, 4.5, -d / 2 - 0.3), Color3.fromRGB(240, 200, 80), SM, m)
	end
	return m
end

function K.church(parent, name, front, facing, rng, y0)
	y0 = y0 or 0
	local m = model(name, parent)
	local w, d, h = 26, 50, 16
	local base = frame(front, facing, d, y0)
	local stone = Color3.fromRGB(190, 185, 170)
	m.PrimaryPart = P("Nave", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), stone, Enum.Material.Cobblestone, m)
	for _, s in { -1, 1 } do
		Wd("Roof", Vector3.new(d + 1, 10, w / 2 + 1), base * CFrame.new(s * (w / 4 + 0.25), h + 5, 0) * CFrame.Angles(0, math.rad(s > 0 and -90 or 90), 0), Color3.fromRGB(70, 70, 80), Enum.Material.Slate, m)
	end
	P("Tower", Vector3.new(12, 30, 12), base * CFrame.new(0, 15, -d / 2 - 5), stone, Enum.Material.Cobblestone, m)
	pyramid(m, base * CFrame.new(0, 30, -d / 2 - 5), 12, 20, Color3.fromRGB(70, 70, 80), Enum.Material.Slate)
	P("Door", Vector3.new(5, 9, 0.4), base * CFrame.new(0, 4.5, -d / 2 - 11.2), Color3.fromRGB(100, 60, 35), Enum.Material.Wood, m)
	for i = 1, 4 do
		for _, s in { -1, 1 } do
			P("StainedGlass", Vector3.new(0.3, 8, 3), base * CFrame.new(s * (w / 2 + 0.1), 8, -d / 2 + i * 10), Color3.fromRGB(80 + i * 30, 60, 160 - i * 20), Enum.Material.Glass, m)
		end
	end
	return m
end

function K.clockTower(parent, name, pos, rng)
	local m = model(name, parent)
	local base = CFrame.new(pos.X, 0.7, pos.Z)
	local stone = Color3.fromRGB(200, 190, 170)
	m.PrimaryPart = P("Base", Vector3.new(10, 3, 10), base * CFrame.new(0, 1.5, 0), stone, Enum.Material.Limestone, m)
	P("Shaft", Vector3.new(6, 26, 6), base * CFrame.new(0, 16, 0), stone, Enum.Material.Brick, m)
	P("ClockBox", Vector3.new(8, 8, 8), base * CFrame.new(0, 32, 0), stone, Enum.Material.Limestone, m)
	for i = 0, 3 do
		local rot = CFrame.Angles(0, math.rad(90 * i), 0)
		P("Face", Vector3.new(0.3, 6, 6), base * rot * CFrame.new(0, 32, -4.1) * CFrame.Angles(0, math.rad(90), 0), WHITE, SM, m, { shape = Enum.PartType.Cylinder })
		P("Hand", Vector3.new(0.4, 2.6, 0.2), base * rot * CFrame.new(0, 32.8, -4.3), DARK, SM, m)
	end
	pyramid(m, base * CFrame.new(0, 36, 0), 9, 7, Color3.fromRGB(60, 90, 80), Enum.Material.Metal)
	return m
end

function K.supermarket(parent, name, front, facing, w, d, h, rng, sign)
	local m = model(name, parent)
	local base = frame(front, facing, d)
	m.PrimaryPart = P("Body", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), Color3.fromRGB(235, 235, 230), Enum.Material.SmoothPlastic, m)
	P("Atrium", Vector3.new(30, 12, 6), base * CFrame.new(0, 6, -d / 2 - 3), GLASS, Enum.Material.Glass, m, { t = 0.25 })
	P("AtriumRoof", Vector3.new(32, 0.8, 8), base * CFrame.new(0, 12.4, -d / 2 - 3), Color3.fromRGB(30, 130, 70), SM, m)
	local fascia = P("Fascia", Vector3.new(w - 10, 4.5, 0.6), base * CFrame.new(0, h - 2.8, -d / 2 - 0.35), Color3.fromRGB(30, 130, 70), SM, m)
	label(fascia, Enum.NormalId.Front, sign, WHITE, nil, Enum.Font.FredokaOne)
	P("WindowStrip", Vector3.new(w - 40, 6, 0.3), base * CFrame.new(-w / 4 - 8, 5, -d / 2 - 0.15), GLASS, Enum.Material.Glass, m, { t = 0.2 })
	P("TrolleyShelter", Vector3.new(12, 0.5, 5), base * CFrame.new(w / 2 - 12, 7, -d / 2 - 10), Color3.fromRGB(30, 130, 70), SM, m)
	for _, x in { -5, 5 } do P("ShelterPost", Vector3.new(0.5, 7, 0.5), base * CFrame.new(w / 2 - 12 + x, 3.5, -d / 2 - 12), Color3.fromRGB(150, 150, 155), Enum.Material.Metal, m) end
	for i = 1, 3 do P("ACUnit", Vector3.new(6, 3, 5), base * CFrame.new(-w / 3 + i * w / 4, h + 1.5, d / 4), Color3.fromRGB(170, 170, 175), Enum.Material.Metal, m) end
	P("LoadingDock", Vector3.new(30, 4, 8), base * CFrame.new(w / 4, 2, d / 2 + 4), Color3.fromRGB(150, 150, 150), Enum.Material.Concrete, m)
	return m
end

function K.warehouse(parent, name, front, facing, w, d, h, rng, sign)
	local m = model(name, parent)
	local base = frame(front, facing, d)
	local col = pick(rng, { Color3.fromRGB(150, 160, 170), Color3.fromRGB(170, 150, 120), Color3.fromRGB(130, 140, 135), Color3.fromRGB(140, 100, 70) })
	m.PrimaryPart = P("Body", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), col, Enum.Material.CorrodedMetal, m)
	for _, s in { -1, 1 } do
		Wd("Roof", Vector3.new(w + 1, 5, d / 2 + 0.5), base * CFrame.new(0, h + 2.5, s * (d / 4 + 0.25)) * CFrame.Angles(0, s > 0 and math.pi or 0, 0), shade(col, 0.8), Enum.Material.Metal, m)
	end
	local doors = math.max(2, math.floor(w / 30))
	for i = 1, doors do
		local x = -w / 2 + w * (i - 0.5) / doors
		P("RollerDoor", Vector3.new(12, 12, 0.4), base * CFrame.new(x, 6, -d / 2 - 0.2), Color3.fromRGB(200, 200, 200), Enum.Material.DiamondPlate, m)
		P("DoorStripe", Vector3.new(12.4, 0.8, 0.5), base * CFrame.new(x, 12.4, -d / 2 - 0.25), Color3.fromRGB(240, 200, 40), SM, m)
	end
	P("Office", Vector3.new(16, 10, 10), base * CFrame.new(w / 2 + 8, 5, -d / 2 + 5), Color3.fromRGB(220, 220, 215), SM, m)
	window(m, base * CFrame.new(w / 2 + 8, 0, -d / 2 + 5), 0, 5.5, -5, 10, 3.5, WHITE)
	if sign then
		local s = P("Sign", Vector3.new(math.min(w * 0.6, 40), 4, 0.4), base * CFrame.new(0, h - 2.5, -d / 2 - 0.25), WHITE, SM, m)
		label(s, Enum.NormalId.Front, sign, Color3.fromRGB(30, 30, 40))
	end
	return m
end

---------------------------------------------------------------- PETROL STATION
-- front = middle of the forecourt edge next to the road; facing = towards the road; W along the road, D into the site
function K.petrolStation(parent, name, front, facing, W, D)
	local m = model(name, parent)
	local base = frame(front, facing, D, 0)
	local GREEN, LIME = Color3.fromRGB(0, 120, 70), Color3.fromRGB(140, 200, 40)
	local fz = -D / 2
	m.PrimaryPart = P("Forecourt", Vector3.new(W, 1, D), base * CFrame.new(0, -0.29, 0), Color3.fromRGB(170, 170, 165), Enum.Material.Concrete, m)
	-- canopy
	local cz = fz + 42
	local cW, cD, cH = 60, 32, 14
	P("CanopyRoof", Vector3.new(cW, 1.2, cD), base * CFrame.new(0, cH + 1.6, cz), WHITE, SM, m)
	for _, s in { -1, 1 } do
		local f = P("Fascia", Vector3.new(cW + 0.4, 2.6, 0.4), base * CFrame.new(0, cH + 1.2, cz + s * (cD / 2 + 0.2)), GREEN, SM, m)
		label(f, s < 0 and Enum.NormalId.Front or Enum.NormalId.Back, "FUELUP", WHITE, nil, Enum.Font.GothamBlack)
		P("FasciaSide", Vector3.new(0.4, 2.6, cD + 0.8), base * CFrame.new(s * (cW / 2 + 0.2), cH + 1.2, cz), GREEN, SM, m)
		P("FasciaStripe", Vector3.new(cW + 0.6, 0.5, 0.45), base * CFrame.new(0, cH - 0.1, cz + s * (cD / 2 + 0.2)), LIME, SM, m)
	end
	for i = -2, 2 do
		P("CanopyLight", Vector3.new(4, 0.2, 2), base * CFrame.new(i * 11, cH + 0.9, cz - 7), Color3.fromRGB(255, 255, 240), Enum.Material.Neon, m, { noShadow = true, ghost = true })
		P("CanopyLight", Vector3.new(4, 0.2, 2), base * CFrame.new(i * 11, cH + 0.9, cz + 7), Color3.fromRGB(255, 255, 240), Enum.Material.Neon, m, { noShadow = true, ghost = true })
	end
	-- two pump islands (parallel to the road), each with 2 pumps and a canopy column
	for _, iz in { cz - 7, cz + 7 } do
		P("Island", Vector3.new(26, 0.6, 4), base * CFrame.new(0, 0.5, iz), Color3.fromRGB(200, 200, 195), Enum.Material.Concrete, m)
		for _, ex in { -13.5, 13.5 } do
			P("Bollard", Vector3.new(3, 0.9, 0.9), base * CFrame.new(ex, 1.7, iz) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(240, 200, 30), Enum.Material.Metal, m, { shape = Enum.PartType.Cylinder })
		end
		P("Column", Vector3.new(1.4, cH, 1.4), base * CFrame.new(0, cH / 2 + 0.8, iz), Color3.fromRGB(220, 220, 220), Enum.Material.Metal, m)
		for pi, px in { -7, 7 } do
			local pc = base * CFrame.new(px, 0.8, iz)
			P("PumpBody", Vector3.new(3, 6.4, 1.6), pc * CFrame.new(0, 3.2, 0), WHITE, SM, m)
			P("PumpTop", Vector3.new(3.2, 1.2, 1.8), pc * CFrame.new(0, 6.7, 0), GREEN, SM, m)
			for _, sz in { -1, 1 } do
				local scr = P("Screen", Vector3.new(2, 1.2, 0.1), pc * CFrame.new(0, 5, sz * 0.85), Color3.fromRGB(20, 25, 30), SM, m)
				label(scr, sz < 0 and Enum.NormalId.Front or Enum.NormalId.Back, "00.00", Color3.fromRGB(120, 255, 140), nil, Enum.Font.Code)
				P("Nozzle", Vector3.new(0.5, 1.4, 0.5), pc * CFrame.new(sz * 1.2, 3.6, sz * 0.95), DARK, SM, m)
				P("Hose", Vector3.new(0.25, 3.4, 0.25), pc * CFrame.new(sz * 1.6, 2.2, sz * 1.1) * CFrame.Angles(0, 0, math.rad(sz * 12)), Color3.fromRGB(20, 20, 20), SM, m, { ghost = true })
			end
		end
	end
	-- shop at the back
	local kz = fz + D - 16
	local kW, kD, kH = 54, 22, 13
	P("ShopBody", Vector3.new(kW, kH, kD), base * CFrame.new(-W / 2 + kW / 2 + 6, kH / 2, kz), Color3.fromRGB(240, 240, 235), SM, m)
	local kfront = kz - kD / 2
	local kx = -W / 2 + kW / 2 + 6
	P("ShopGlass", Vector3.new(kW - 14, 7.5, 0.3), base * CFrame.new(kx - 4, 4.3, kfront - 0.15), GLASS, Enum.Material.Glass, m, { t = 0.2 })
	P("ShopDoor", Vector3.new(6, 7.5, 0.35), base * CFrame.new(kx + kW / 2 - 8, 3.75, kfront - 0.2), Color3.fromRGB(120, 170, 200), Enum.Material.Glass, m, { t = 0.3 })
	local ks = P("ShopSign", Vector3.new(kW - 2, 2.8, 0.5), base * CFrame.new(kx, kH - 1.8, kfront - 0.3), GREEN, SM, m)
	label(ks, Enum.NormalId.Front, "FUELUP SHOP  •  OPEN 24/7", WHITE)
	P("ShopStripe", Vector3.new(kW + 0.2, 0.6, kD + 0.2), base * CFrame.new(kx, kH - 0.1, kz), LIME, SM, m)
	local atm = P("ATM", Vector3.new(2.5, 4, 0.6), base * CFrame.new(kx - kW / 2 + 4, 3, kfront - 0.35), Color3.fromRGB(60, 60, 70), Enum.Material.Metal, m)
	label(atm, Enum.NormalId.Front, "ATM", Color3.fromRGB(255, 220, 60))
	local ice = P("IceFreezer", Vector3.new(5, 4, 2.5), base * CFrame.new(kx - kW / 2 + 10, 2, kfront - 1.6), WHITE, SM, m)
	label(ice, Enum.NormalId.Front, "ICE", Color3.fromRGB(40, 120, 200))
	P("GasCage", Vector3.new(4, 5, 2.5), base * CFrame.new(kx + 6, 2.5, kfront - 1.6), Color3.fromRGB(200, 200, 205), Enum.Material.DiamondPlate, m, { t = 0.2 })
	for i = 1, 2 do P("Bin", Vector3.new(1.6, 2.6, 1.6), base * CFrame.new(kx - 2 + i * 2.2, 1.3, kfront - 1.4), Color3.fromRGB(40, 90, 50), SM, m) end
	P("RoofAC", Vector3.new(6, 2.5, 5), base * CFrame.new(kx + 10, kH + 1.25, kz), Color3.fromRGB(170, 170, 175), Enum.Material.Metal, m)
	-- parking bays in front of the shop
	for i = 0, 4 do
		P("BayLine", Vector3.new(0.35, 0.05, 12), base * CFrame.new(kx - 20 + i * 10, 0.24, kfront - 8), WHITE, SM, m, { ghost = true })
	end
	-- air & water
	local ax = W / 2 - 8
	P("AirPost", Vector3.new(1.6, 5, 1.2), base * CFrame.new(ax, 2.5, kz - 4), Color3.fromRGB(30, 90, 170), SM, m)
	local airSign = P("AirSign", Vector3.new(3, 1.4, 0.2), base * CFrame.new(ax, 5.8, kz - 4), WHITE, SM, m)
	label(airSign, Enum.NormalId.Front, "AIR & WATER", Color3.fromRGB(30, 90, 170))
	-- car wash
	local wx, wz = W / 2 - 16, kz + 2
	P("WashRoof", Vector3.new(14, 1, 20), base * CFrame.new(wx, 12.5, wz), Color3.fromRGB(30, 90, 170), SM, m)
	for _, s in { -1, 1 } do P("WashWall", Vector3.new(1, 12, 20), base * CFrame.new(wx + s * 6.5, 6, wz), Color3.fromRGB(220, 220, 225), SM, m) end
	for _, s in { -1, 1 } do P("Brush", Vector3.new(9, 2.2, 2.2), base * CFrame.new(wx + s * 4, 5, wz) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(40, 130, 230), Enum.Material.Fabric, m, { shape = Enum.PartType.Cylinder }) end
	local ws = P("WashSign", Vector3.new(12, 2.2, 0.3), base * CFrame.new(wx, 10.6, wz - 10.2), WHITE, SM, m)
	label(ws, Enum.NormalId.Front, "CAR WASH", Color3.fromRGB(30, 90, 170))
	-- price sign by the road
	local px, pz = W / 2 - 5, fz + 4
	for _, s in { -1, 1 } do P("PylonLeg", Vector3.new(0.8, 18, 0.8), base * CFrame.new(px + s * 3, 9, pz), Color3.fromRGB(80, 80, 85), Enum.Material.Metal, m) end
	local brand = P("PylonBrand", Vector3.new(8, 4, 1), base * CFrame.new(px, 19, pz), GREEN, SM, m)
	label(brand, Enum.NormalId.Front, "FUELUP", WHITE, nil, Enum.Font.GothamBlack)
	local prices = P("PylonPrices", Vector3.new(8, 7, 1), base * CFrame.new(px, 13.4, pz), Color3.fromRGB(20, 20, 25), SM, m)
	local pg = Instance.new("SurfaceGui"); pg.Face = Enum.NormalId.Front; pg.LightInfluence = 0; pg.CanvasSize = Vector2.new(320, 280); pg.Parent = prices
	for i, row in { { "UNLEADED", "1.99" }, { "PREMIUM", "2.29" }, { "DIESEL", "2.09" } } do
		for j, txt in row do
			local t = Instance.new("TextLabel"); t.BackgroundTransparency = 1; t.TextScaled = true; t.Font = Enum.Font.Code
			t.TextColor3 = j == 1 and Color3.fromRGB(240, 240, 240) or Color3.fromRGB(255, 200, 60)
			t.Size = UDim2.new(j == 1 and 0.6 or 0.35, 0, 0.28, 0); t.Position = UDim2.new(j == 1 and 0.04 or 0.62, 0, 0.05 + (i - 1) * 0.31, 0)
			t.TextXAlignment = j == 1 and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right; t.Text = txt; t.Parent = pg
		end
	end
	P("PylonGlow", Vector3.new(8.2, 0.3, 1.1), base * CFrame.new(px, 16.95, pz), LIME, Enum.Material.Neon, m, { noShadow = true })
	-- entry / exit words
	for _, e in { { -W / 2 + 12, "IN" }, { W / 2 - 18, "OUT" } } do
		local t = P("GroundText", Vector3.new(8, 0.05, 4), base * CFrame.new(e[1], 0.24, fz + 6) * CFrame.Angles(0, math.pi, 0), WHITE, SM, m, { t = 1, ghost = true })
		label(t, Enum.NormalId.Top, e[2], WHITE)
	end
	-- low hedge along the back and sides
	P("Hedge_Back", Vector3.new(W, 2.4, 1.6), base * CFrame.new(0, 1.2, D / 2 - 0.8), Color3.fromRGB(45, 100, 45), Enum.Material.LeafyGrass, m)
	for _, s in { -1, 1 } do
		P("Hedge_Side", Vector3.new(1.6, 2.4, D - 30), base * CFrame.new(s * (W / 2 - 0.8), 1.2, 15), Color3.fromRGB(45, 100, 45), Enum.Material.LeafyGrass, m)
	end
	return m
end

return K
