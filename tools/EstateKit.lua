-- EstateKit: extra home types and street extras for the new estates (developer tool used by Claude).
-- Builders take (parent, name, front, facing, rng): front = ground point in the middle of the front edge,
-- facing = the way the front looks (towards the street). Same convention as BuildingKit.

local E = {}
local V = Vector3.new
local SM = Enum.Material.SmoothPlastic
local CS = game:GetService("CollectionService")
local K = require(game.ServerStorage.DevTools.BuildingKit:Clone())
local Pal, pick, shade = K.Palette, K.pick, K.shade
E.K = K

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local WHITE = rgb(240, 240, 235)
local GLASS = rgb(140, 185, 215)
local DARK = rgb(48, 50, 56)
local FLOWERS = { rgb(230, 60, 70), rgb(255, 200, 50), rgb(240, 120, 190), rgb(160, 90, 220), rgb(255, 255, 255), rgb(255, 140, 40) }
local PASTEL = { rgb(245, 205, 205), rgb(205, 225, 245), rgb(250, 235, 180), rgb(205, 235, 210), rgb(230, 210, 240), rgb(250, 220, 190), rgb(235, 235, 225) }

local function P(name, size, cf, color, mat, parent, o)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = mat or SM
	p.Anchored = true; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if o then
		if o.t then p.Transparency = o.t end
		if o.shape then p.Shape = o.shape end
		if o.ghost then p.CanCollide = false end
	end
	p.Parent = parent
	return p
end
local UP = CFrame.Angles(0, 0, math.rad(90))
local function ball(name, pos, d, color, parent, mat)
	return P(name, V(d, d, d), CFrame.new(pos), color, mat or SM, parent, { shape = Enum.PartType.Ball, ghost = true })
end
local function cyl(name, cf, h, dia, color, mat, parent)
	return P(name, V(h, dia, dia), cf * UP, color, mat, parent, { shape = Enum.PartType.Cylinder })
end
local function model(name, parent) local m = Instance.new("Model"); m.Name = name; m.Parent = parent; return m end
local function frame(front, facing, d)
	return CFrame.lookAt(V(front.X, 0, front.Z), V(front.X + facing.X, 0, front.Z + facing.Z)) * CFrame.new(0, 0, d / 2)
end
E.frame = frame
local function window(m, base, x, y, zFace, ww, wh, frameC)
	P("WindowFrame", V(ww + 0.6, wh + 0.6, 0.25), base * CFrame.new(x, y, zFace - 0.1), frameC or WHITE, SM, m)
	P("Window", V(ww, wh, 0.3), base * CFrame.new(x, y, zFace - 0.16), GLASS, Enum.Material.Glass, m, { t = 0.15 })
end
-- gable roof with the ridge along the width (wedge slopes face front and back)
local function gable(m, base, w, d, yTop, roofH, color, over, mat)
	over = over or 1
	for _, s in { -1, 1 } do
		local wd = Instance.new("WedgePart")
		wd.Name = "Roof"; wd.Anchored = true; wd.Color = color; wd.Material = mat or SM
		wd.TopSurface = Enum.SurfaceType.Smooth; wd.BottomSurface = Enum.SurfaceType.Smooth
		wd.Size = V(w + over * 2, roofH, d / 2 + over)
		wd.CFrame = base * CFrame.new(0, yTop + roofH / 2, s * (d / 4 + over / 2)) * (s > 0 and CFrame.Angles(0, math.pi, 0) or CFrame.new())
		wd.Parent = m
	end
end
E.gable, E.window, E.P, E.ball, E.cyl = gable, window, P, ball, cyl

local function frontGarden(m, base, w, fz, doorX, rng, style)
	P("Path", V(3, 0.15, 6), base * CFrame.new(doorX, 0.08, fz - 3.2), rgb(185, 178, 165), Enum.Material.Concrete, m)
	local kind = style or pick(rng, { "hedge", "fence", "wall", "picket" })
	for _, s in { -1, 1 } do
		local edge = s * w / 2
		local a, b = math.min(edge, doorX + s * 2), math.max(edge, doorX + s * 2)
		local len = b - a
		if len > 1 then
			local cf = base * CFrame.new((a + b) / 2, 0, fz - 6.2)
			if kind == "hedge" then P("Hedge", V(len, 2.4, 1.6), cf * CFrame.new(0, 1.2, 0), rgb(45, 100, 45), Enum.Material.LeafyGrass, m)
			elseif kind == "wall" then P("GardenWall", V(len, 1.6, 1), cf * CFrame.new(0, 0.8, 0), rgb(160, 90, 70), Enum.Material.Brick, m)
			elseif kind == "picket" then P("Picket", V(len, 1.8, 0.25), cf * CFrame.new(0, 0.9, 0), WHITE, Enum.Material.Wood, m)
			else P("Fence", V(len, 2.2, 0.3), cf * CFrame.new(0, 1.1, 0), rgb(110, 80, 55), Enum.Material.WoodPlanks, m) end
		end
	end
	-- a few flowers or a little tree in the garden
	local gx = doorX > 0 and -w / 4 or w / 4
	if rng:NextNumber() < 0.5 then
		for i = 1, 4 do ball("Flower", (base * CFrame.new(gx + rng:NextNumber(-3, 3), 0.6, fz - rng:NextNumber(1.5, 4.5))).Position, rng:NextNumber(0.7, 1.1), pick(rng, FLOWERS), m) end
	else
		cyl("ShrubTrunk", base * CFrame.new(gx, 1.2, fz - 3), 2.4, 0.5, rgb(105, 75, 50), Enum.Material.Wood, m)
		ball("Shrub", (base * CFrame.new(gx, 3.2, fz - 3)).Position, 3.4, pick(rng, { rgb(60, 130, 60), rgb(80, 145, 70), rgb(150, 70, 110) }), m, Enum.Material.Grass)
	end
end

---------------------------------------------------------------- homes
-- country cottage: low walls, steep thatch or tile roof, flower boxes, picket fence and roses
function E.cottage(parent, name, front, facing, rng)
	local w, d, h = 18, 14, 9
	local m = model(name, parent)
	local base = frame(front, facing, d)
	local wallC = pick(rng, { rgb(245, 238, 220), rgb(240, 225, 200), rgb(225, 235, 240), rgb(245, 225, 225), rgb(230, 240, 220) })
	m.PrimaryPart = P("Walls", V(w, h, d), base * CFrame.new(0, h / 2, 0), wallC, Enum.Material.Plaster, m)
	local thatch = rng:NextNumber() < 0.6
	gable(m, base, w, d, h, 7, thatch and rgb(186, 152, 92) or pick(rng, Pal.Roof), 1.4, thatch and Enum.Material.Grass or SM)
	P("Chimney", V(2, 5, 2), base * CFrame.new(w / 2 - 2.5, h + 5, 2), rgb(150, 85, 65), Enum.Material.Brick, m)
	local fz = -d / 2
	P("Door", V(3.2, 6.6, 0.3), base * CFrame.new(0, 3.3, fz - 0.2), pick(rng, Pal.Door), Enum.Material.Wood, m)
	P("DoorCanopy", V(5, 0.4, 2), base * CFrame.new(0, 7.2, fz - 1), rgb(120, 80, 50), Enum.Material.Wood, m)
	for _, x in { -5.5, 5.5 } do
		window(m, base, x, 4.6, fz, 3.4, 3, WHITE)
		P("FlowerBox", V(4, 0.8, 1), base * CFrame.new(x, 2.6, fz - 0.6), rgb(120, 80, 50), Enum.Material.Wood, m)
		for k = -1, 1 do ball("Flower", (base * CFrame.new(x + k * 1.2, 3.2, fz - 0.6)).Position, 0.8, pick(rng, FLOWERS), m) end
	end
	frontGarden(m, base, w, fz, 0, rng, "picket")
	for i = 1, 3 do ball("Rose", (base * CFrame.new(rng:NextNumber(-w / 2 + 1.5, -2.5), 0.9, fz - rng:NextNumber(2, 5))).Position, 1.2, pick(rng, { rgb(220, 40, 60), rgb(255, 150, 180), rgb(255, 240, 120) }), m) end
	return m
end

-- modern home: white or dark render below, timber-clad top floor, big glass, flat roofs, solar panels, car port
function E.modern(parent, name, front, facing, rng)
	local w, d = 22, 16
	local m = model(name, parent)
	local base = frame(front, facing, d)
	local render = pick(rng, { rgb(242, 242, 238), rgb(228, 228, 224), rgb(70, 72, 78), rgb(215, 205, 190) })
	local wood = pick(rng, { rgb(150, 105, 70), rgb(120, 85, 55), rgb(175, 130, 90), rgb(90, 90, 92) })
	local side = rng:NextNumber() < 0.5 and -1 or 1
	m.PrimaryPart = P("Lower", V(w, 8, d), base * CFrame.new(0, 4, 0), render, Enum.Material.Plaster, m)
	P("LowerRoof", V(w + 0.4, 0.5, d + 0.4), base * CFrame.new(0, 8.25, 0), DARK, SM, m)
	local sx = side * 2
	P("Upper", V(w - 6, 7, d - 2), base * CFrame.new(sx, 11.9, 1), wood, Enum.Material.WoodPlanks, m)
	P("UpperRoof", V(w - 5.4, 0.6, d - 1.4), base * CFrame.new(sx, 15.7, 1), DARK, SM, m)
	local fz = -d / 2
	P("GlassFrame", V(9.6, 6.6, 0.3), base * CFrame.new(-side * 4.5, 3.6, fz - 0.1), DARK, SM, m)
	P("GlassWall", V(9, 6, 0.35), base * CFrame.new(-side * 4.5, 3.6, fz - 0.15), GLASS, Enum.Material.Glass, m, { t = 0.1 })
	P("Door", V(3.2, 7, 0.3), base * CFrame.new(side * 5.5, 3.5, fz - 0.2), DARK, SM, m)
	P("DoorGlass", V(1.2, 7, 0.3), base * CFrame.new(side * 7.6, 3.5, fz - 0.2), GLASS, Enum.Material.Glass, m, { t = 0.15 })
	P("UpperWindow", V(w - 10, 2.8, 0.3), base * CFrame.new(sx, 12, fz + 1.85), GLASS, Enum.Material.Glass, m, { t = 0.1 })
	for i = -1, 1 do
		P("SolarPanel", V(3.2, 0.2, 4.4), base * CFrame.new(sx + i * 3.8, 16.4, 2) * CFrame.Angles(math.rad(-18), 0, 0), rgb(30, 45, 90), Enum.Material.Glass, m)
	end
	-- car port with a slab drive
	local cx = -side * (w / 2 + 5.5)
	P("CarportRoof", V(10, 0.5, d), base * CFrame.new(cx, 8, 0), DARK, SM, m)
	for _, z in { -d / 2 + 0.6, d / 2 - 0.6 } do P("CarportPost", V(0.5, 8, 0.5), base * CFrame.new(cx - side * 4.5, 4, z), DARK, SM, m) end
	P("Driveway", V(9.5, 0.15, d + 6), base * CFrame.new(cx, 0.08, -3), rgb(120, 120, 125), Enum.Material.Concrete, m)
	P("SlatFence", V(w - 6, 2.2, 0.3), base * CFrame.new(side * 3, 1.1, fz - 6.2), DARK, Enum.Material.WoodPlanks, m)
	P("Path", V(3, 0.15, 6), base * CFrame.new(side * 5.5, 0.08, fz - 3.2), rgb(205, 205, 200), Enum.Material.Concrete, m)
	for i = 1, 3 do
		local x = -side * (2 + i * 2.6)
		P("Planter", V(1.6, 1.6, 1.6), base * CFrame.new(x, 0.8, fz - 1.3), rgb(70, 72, 78), SM, m)
		ball("Grass", (base * CFrame.new(x, 2, fz - 1.3)).Position, 1.6, rgb(110, 150, 70), m, Enum.Material.Grass)
	end
	return m
end

-- pair of semi-detached houses, each half its own colour and door
function E.semi(parent, name, front, facing, rng)
	local w, d, h = 30, 16, 13
	local m = model(name, parent)
	local base = frame(front, facing, d)
	local roofC = pick(rng, Pal.Roof)
	local fz = -d / 2
	for _, s in { -1, 1 } do
		local brick = rng:NextNumber() < 0.5
		local c = brick and pick(rng, Pal.Brick) or pick(rng, Pal.Render)
		local walls = P("Walls", V(w / 2, h, d), base * CFrame.new(s * w / 4, h / 2, 0), c, brick and Enum.Material.Brick or Enum.Material.Plaster, m)
		if s < 0 then m.PrimaryPart = walls end
		local doorX = s * (w / 2 - 3.5)
		P("Door", V(3.2, 7.2, 0.3), base * CFrame.new(doorX, 3.7, fz - 0.22), pick(rng, Pal.Door), Enum.Material.Wood, m)
		P("DoorFrame", V(4.2, 8, 0.3), base * CFrame.new(doorX, 4, fz - 0.1), WHITE, SM, m)
		P("Porch", V(5.5, 0.4, 2.6), base * CFrame.new(doorX, 8.6, fz - 1.3), WHITE, SM, m)
		if rng:NextNumber() < 0.5 then
			P("Bay", V(7, 6, 2), base * CFrame.new(s * 4, 3.4, fz - 1), WHITE, SM, m)
			P("BayGlass", V(6, 4.2, 0.3), base * CFrame.new(s * 4, 3.8, fz - 2.05), GLASS, Enum.Material.Glass, m, { t = 0.15 })
			P("BayRoof", V(7.4, 0.5, 2.4), base * CFrame.new(s * 4, 6.6, fz - 1), roofC, SM, m)
		else
			window(m, base, s * 4, 4.2, fz, 5, 4, WHITE)
		end
		window(m, base, s * 4, 10, fz, 3.6, 3.6, WHITE)
		window(m, base, doorX, 10.4, fz, 2.4, 2.4, WHITE)
		frontGarden(m, base * CFrame.new(s * w / 4, 0, 0), w / 2, fz, doorX - s * w / 4, rng)
	end
	gable(m, base, w, d, h, 6.5, roofC, 1.2)
	P("Chimney", V(3, 6, 2.4), base * CFrame.new(0, h + 6, 0), rgb(150, 85, 65), Enum.Material.Brick, m)
	P("PartyLine", V(0.4, h, d + 0.2), base * CFrame.new(0, h / 2, 0), rgb(200, 195, 185), SM, m)
	return m
end

-- two tall, narrow, colourful town houses side by side with railings
function E.townhouses(parent, name, front, facing, rng)
	local each, d, h = 15, 14, 19
	local w = each * 2
	local m = model(name, parent)
	local base = frame(front, facing, d)
	local fz = -d / 2
	local roofC = pick(rng, { rgb(60, 62, 70), rgb(90, 90, 95), rgb(70, 60, 60) })
	local first = pick(rng, PASTEL)
	for i, s in { -1, 1 } do
		local c = first
		if i == 2 then repeat c = pick(rng, PASTEL) until c ~= first end
		local cx = s * each / 2
		local walls = P("Walls", V(each, h, d), base * CFrame.new(cx, h / 2, 0), c, Enum.Material.Plaster, m)
		if i == 1 then m.PrimaryPart = walls end
		local doorX = cx + s * 3.5
		P("Door", V(3, 7.6, 0.3), base * CFrame.new(doorX, 4.6, fz - 0.22), pick(rng, Pal.Door), Enum.Material.Wood, m)
		P("Fanlight", V(3, 1, 0.3), base * CFrame.new(doorX, 8.9, fz - 0.22), GLASS, Enum.Material.Glass, m)
		P("Steps", V(4, 1, 2.4), base * CFrame.new(doorX, 0.5, fz - 1.2), rgb(200, 200, 195), Enum.Material.Concrete, m)
		window(m, base, cx - s * 2.5, 5, fz, 4, 4.6, WHITE)
		for _, y in { 11, 16 } do
			window(m, base, cx - s * 2.5, y, fz, 3.4, 3.6, WHITE)
			window(m, base, cx + s * 3.5, y, fz, 2.6, 3.6, WHITE)
		end
		P("Balcony", V(6, 0.4, 1.6), base * CFrame.new(cx - s * 2.5, 13.2, fz - 0.8), WHITE, SM, m)
		P("Railing", V(6, 1.6, 0.2), base * CFrame.new(cx - s * 2.5, 14.2, fz - 1.55), DARK, Enum.Material.Metal, m)
		-- dormer in the roof
		P("Dormer", V(4, 3.4, 3), base * CFrame.new(cx, h + 2.2, fz + 2.6), c, Enum.Material.Plaster, m)
		P("DormerWindow", V(2.6, 2.2, 0.3), base * CFrame.new(cx, h + 2.2, fz + 1.05), GLASS, Enum.Material.Glass, m)
		P("DormerRoof", V(4.6, 0.4, 3.4), base * CFrame.new(cx, h + 4.1, fz + 2.6), roofC, SM, m)
	end
	gable(m, base, w, d, h, 6, roofC, 0.8)
	P("Railings", V(w, 2.4, 0.2), base * CFrame.new(0, 1.2, fz - 3.2), DARK, Enum.Material.Metal, m)
	return m
end

-- Scandinavian-style chalet: low walls, steep roof with the gable facing the street, big glass gable
function E.chalet(parent, name, front, facing, rng)
	local w, d, h = 20, 18, 6
	local m = model(name, parent)
	local base = frame(front, facing, d)
	local wallC = pick(rng, { rgb(150, 40, 40), rgb(40, 60, 90), rgb(60, 60, 64), rgb(230, 225, 210), rgb(90, 120, 90), rgb(200, 160, 60) })
	local roofC = pick(rng, { rgb(45, 45, 50), rgb(70, 72, 78), rgb(110, 60, 45) })
	m.PrimaryPart = P("Walls", V(w, h, d), base * CFrame.new(0, h / 2, 0), wallC, Enum.Material.WoodPlanks, m)
	local roofH = 11
	-- roof ridge runs front-to-back, so the triangle (gable) faces the street
	gable(m, base * CFrame.Angles(0, math.pi / 2, 0), d, w, h, roofH, roofC, 1.2)
	-- glass gable: two wedges make the triangle above the walls
	local fz = -d / 2
	for _, s in { -1, 1 } do
		local wd = Instance.new("WedgePart")
		wd.Name = "GableGlass"; wd.Anchored = true; wd.Material = Enum.Material.Glass; wd.Color = GLASS; wd.Transparency = 0.15
		wd.Size = V(0.3, roofH - 0.6, w / 2 - 0.6)
		wd.CFrame = base * CFrame.new(s * (w / 4 - 0.3), h + (roofH - 0.6) / 2, fz - 0.05) * CFrame.Angles(0, s < 0 and math.pi / 2 or -math.pi / 2, 0)
		wd.Parent = m
	end
	P("GableBeam", V(w, 0.5, 0.5), base * CFrame.new(0, h + 0.1, fz - 0.2), roofC, SM, m)
	P("Door", V(3.4, 5.4, 0.3), base * CFrame.new(-w / 4, 2.7, fz - 0.2), pick(rng, { rgb(240, 240, 235), rgb(40, 40, 45), rgb(200, 150, 60) }), Enum.Material.Wood, m)
	window(m, base, w / 4, 3.2, fz, 6, 3.4, WHITE)
	P("Deck", V(w + 2, 0.5, 5), base * CFrame.new(0, 0.25, fz - 2.5), rgb(150, 110, 75), Enum.Material.WoodPlanks, m)
	for i = 1, 3 do ball("Flower", (base * CFrame.new(rng:NextNumber(-w / 2, w / 2), 0.7, fz - 6)).Position, 1, pick(rng, FLOWERS), m) end
	return m
end

-- pick a home type, never the same twice in a row on one street
E.types = {
	estate = { { "house", 3 }, { "bungalow", 2 }, { "modern", 2 }, { "semi", 2 }, { "cottage", 1 }, { "townhouses", 1 }, { "chalet", 1 } },
	village = { { "cottage", 4 }, { "bungalow", 3 }, { "house", 2 }, { "semi", 1 }, { "chalet", 1 } },
	town = { { "townhouses", 3 }, { "semi", 3 }, { "house", 2 }, { "modern", 2 } },
	modern = { { "modern", 3 }, { "chalet", 3 }, { "semi", 1 }, { "house", 1 } },
}
function E.buildHome(kind, parent, name, front, facing, rng, last)
	local list = E.types[kind] or E.types.estate
	local total = 0
	for _, t in list do total += t[2] end
	local choice
	for _ = 1, 6 do
		local r = rng:NextNumber() * total
		for _, t in list do r -= t[2]; if r <= 0 then choice = t[1]; break end end
		if choice ~= last then break end
	end
	choice = choice or list[1][1]
	if choice == "house" then K.house(parent, name, front, facing, 20, 16, rng)
	elseif choice == "bungalow" then K.bungalow(parent, name, front, facing, 22, 15, rng)
	else E[choice](parent, name, front, facing, rng) end
	return choice
end

---------------------------------------------------------------- street extras
function E.niceTree(parent, name, pos, scale, rng)
	scale = scale or 1
	local m = model(name, parent)
	local h = 7.5 * scale
	local greens = { rgb(58, 125, 58), rgb(72, 140, 62), rgb(50, 110, 52), rgb(86, 150, 70), rgb(64, 132, 74) }
	m.PrimaryPart = cyl("Trunk", CFrame.new(pos.X, h / 2, pos.Z), h, 1.15 * scale, rgb(105, 74, 48), Enum.Material.Wood, m)
	local top = V(pos.X, h, pos.Z)
	local leaves = ball("Leaves", top + V(0, 1.2 * scale, 0), 8.5 * scale, pick(rng, greens), m, Enum.Material.Grass)
	for i = 1, 4 do
		local a = (i / 4) * 2 * math.pi + rng:NextNumber() * 0.7
		local r = rng:NextNumber(2.6, 3.4) * scale
		ball("LeafBall", top + V(math.cos(a) * r, rng:NextNumber(-0.6, 1.4) * scale, math.sin(a) * r), rng:NextNumber(4.8, 6.4) * scale, pick(rng, greens), m, Enum.Material.Grass)
	end
	return m
end

function E.bench(parent, cf)
	local m = model("Bench", parent)
	local wood = rgb(150, 100, 62)
	local s = P("Seat", V(5, 0.35, 1.7), cf * CFrame.new(0, 1.55, 0), wood, Enum.Material.Wood, m)
	s:Destroy()
	local seat = Instance.new("Seat"); seat.Name = "Seat"; seat.Anchored = true; seat.Size = V(5, 0.35, 1.7); seat.CFrame = cf * CFrame.new(0, 1.55, 0)
	seat.Color = wood; seat.Material = Enum.Material.Wood; seat.TopSurface = Enum.SurfaceType.Smooth; seat.Parent = m
	P("Backrest", V(5, 1.5, 0.3), cf * CFrame.new(0, 2.6, 0.9) * CFrame.Angles(math.rad(10), 0, 0), wood, Enum.Material.Wood, m)
	for _, sx in { -2.1, 2.1 } do P("Leg", V(0.3, 1.4, 1.5), cf * CFrame.new(sx, 0.7, 0), DARK, Enum.Material.Metal, m) end
	return m
end

-- classic red telephone box
function E.phoneBox(parent, cf)
	local m = model("PhoneBox", parent)
	local red = rgb(200, 25, 30)
	m.PrimaryPart = P("Box", V(3.2, 7.4, 3.2), cf * CFrame.new(0, 3.9, 0), red, SM, m)
	P("Base", V(3.6, 0.4, 3.6), cf * CFrame.new(0, 0.2, 0), red, SM, m)
	P("Top", V(3.6, 0.6, 3.6), cf * CFrame.new(0, 7.9, 0), red, SM, m)
	P("Crown", V(2.8, 0.6, 2.8), cf * CFrame.new(0, 8.5, 0), red, SM, m)
	for _, f in { CFrame.new(0, 0, -1.62), CFrame.new(0, 0, 1.62), CFrame.new(-1.62, 0, 0) * CFrame.Angles(0, math.rad(90), 0), CFrame.new(1.62, 0, 0) * CFrame.Angles(0, math.rad(90), 0) } do
		P("Glass", V(2.2, 4.8, 0.1), cf * f * CFrame.new(0, 4.2, 0), rgb(200, 225, 235), Enum.Material.Glass, m, { t = 0.35 })
		local sign = P("Sign", V(2.4, 0.5, 0.1), cf * f * CFrame.new(0, 7.2, 0), rgb(245, 245, 240), Enum.Material.Neon, m)
		local g = Instance.new("SurfaceGui"); g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 50; g.Parent = sign
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = "TELEPHONE"; t.TextScaled = true; t.Font = Enum.Font.GothamBold; t.TextColor3 = rgb(20, 20, 20); t.Parent = g
		local g2 = g:Clone(); g2.Face = Enum.NormalId.Back; g2.Parent = sign
	end
	return m
end

function E.postBox(parent, cf)
	local m = model("PostBox", parent)
	local red = rgb(200, 25, 30)
	m.PrimaryPart = cyl("Body", cf * CFrame.new(0, 1.8, 0), 3.6, 1.6, red, SM, m)
	ball("Dome", (cf * CFrame.new(0, 3.6, 0)).Position, 1.6, red, m)
	P("Slot", V(0.9, 0.15, 0.2), cf * CFrame.new(0, 2.9, -0.78), rgb(20, 20, 20), SM, m)
	return m
end

-- bus shelter (ready for the bus update)
function E.busShelter(parent, cf)
	local m = model("BusShelter", parent)
	P("Roof", V(9, 0.4, 3.6), cf * CFrame.new(0, 8, 0.3), DARK, Enum.Material.Metal, m)
	P("Back", V(8.6, 6.4, 0.2), cf * CFrame.new(0, 4.4, 1.9), rgb(200, 225, 235), Enum.Material.Glass, m, { t = 0.4 })
	for _, x in { -4.3, 4.3 } do
		P("Post", V(0.3, 8, 0.3), cf * CFrame.new(x, 4, 1.9), DARK, Enum.Material.Metal, m)
		P("Side", V(0.2, 6.4, 3), cf * CFrame.new(x, 4.4, 0.5), rgb(200, 225, 235), Enum.Material.Glass, m, { t = 0.4 })
	end
	local seat = Instance.new("Seat"); seat.Name = "Bench"; seat.Anchored = true; seat.Size = V(6, 0.35, 1.2); seat.CFrame = cf * CFrame.new(0, 1.7, 1.2)
	seat.Color = rgb(150, 100, 62); seat.Material = Enum.Material.Wood; seat.Parent = m
	local pole = P("SignPole", V(0.3, 9, 0.3), cf * CFrame.new(-5.4, 4.5, -0.8), DARK, Enum.Material.Metal, m)
	local sign = P("BusSign", V(2, 2, 0.2), cf * CFrame.new(-5.4, 8.4, -0.8), rgb(220, 30, 40), SM, m)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui"); g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 50; g.Parent = sign
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = "BUS"; t.TextScaled = true; t.Font = Enum.Font.GothamBlack; t.TextColor3 = WHITE; t.Parent = g
	end
	return m
end

-- white street name plate on two posts
function E.nameSign(parent, cf, text)
	local m = model("StreetName_" .. text:gsub("%s", ""), parent)
	for _, x in { -3, 3 } do P("Post", V(0.25, 3.4, 0.25), cf * CFrame.new(x, 1.7, 0), DARK, Enum.Material.Metal, m) end
	local plate = P("Plate", V(7.4, 1.6, 0.2), cf * CFrame.new(0, 2.8, 0), WHITE, SM, m)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui"); g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 40; g.Parent = plate
		local f = Instance.new("Frame"); f.Size = UDim2.fromScale(1, 1); f.BackgroundTransparency = 1; f.Parent = g
		local st = Instance.new("UIStroke"); st.Thickness = 3; st.Color = rgb(20, 20, 20); st.Parent = f
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = text:upper(); t.TextScaled = true; t.Font = Enum.Font.GothamBlack; t.TextColor3 = rgb(20, 20, 20); t.Parent = g
		local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0.04, 0); pad.PaddingRight = UDim.new(0.04, 0); pad.PaddingTop = UDim.new(0.15, 0); pad.PaddingBottom = UDim.new(0.15, 0); pad.Parent = t
	end
	return m
end

-- playground (about 30 x 24): swings you can sit on, slide, roundabout, climbing frame, benches
function E.playground(parent, cf, rng)
	local m = model("Playground", parent)
	m.PrimaryPart = P("SoftFloor", V(30, 0.3, 24), cf * CFrame.new(0, 0.15, 0), rgb(60, 140, 90), Enum.Material.Rubber, m)
	P("Edge", V(30.6, 0.5, 0.6), cf * CFrame.new(0, 0.25, -12.3), rgb(200, 195, 185), Enum.Material.Concrete, m)
	P("Edge", V(30.6, 0.5, 0.6), cf * CFrame.new(0, 0.25, 12.3), rgb(200, 195, 185), Enum.Material.Concrete, m)
	for _, x in { -15.3, 15.3 } do P("Edge", V(0.6, 0.5, 24), cf * CFrame.new(x, 0.25, 0), rgb(200, 195, 185), Enum.Material.Concrete, m) end
	-- swings
	local sw = cf * CFrame.new(-8, 0, -4)
	local frameC = rgb(30, 90, 170)
	for _, x in { -5, 5 } do
		for _, z in { -1.6, 1.6 } do P("SwingLeg", V(0.4, 9.4, 0.4), sw * CFrame.new(x, 4.5, z) * CFrame.Angles(z > 0 and math.rad(-10) or math.rad(10), 0, 0), frameC, Enum.Material.Metal, m) end
	end
	P("SwingBar", V(10.6, 0.5, 0.5), sw * CFrame.new(0, 9, 0), frameC, Enum.Material.Metal, m)
	for _, x in { -2.4, 2.4 } do
		for _, rx in { -0.7, 0.7 } do P("Chain", V(0.12, 6.4, 0.12), sw * CFrame.new(x + rx, 5.7, 0), rgb(150, 150, 155), Enum.Material.Metal, m) end
		local seat = Instance.new("Seat"); seat.Name = "SwingSeat"; seat.Anchored = true; seat.Size = V(2, 0.3, 1.2)
		seat.CFrame = sw * CFrame.new(x, 2.4, 0); seat.Color = rgb(30, 30, 35); seat.Material = Enum.Material.Rubber; seat.Parent = m
	end
	-- slide
	local sl = cf * CFrame.new(8, 0, -4)
	local slideC = pick(rng, { rgb(230, 60, 50), rgb(250, 190, 40), rgb(60, 170, 220) })
	P("Platform", V(4, 0.4, 4), sl * CFrame.new(0, 5.5, 2), rgb(120, 85, 55), Enum.Material.WoodPlanks, m)
	for _, x in { -1.8, 1.8 } do for _, z in { 0.2, 3.8 } do P("PlatformPost", V(0.4, 5.6, 0.4), sl * CFrame.new(x, 2.8, z), rgb(120, 85, 55), Enum.Material.Wood, m) end end
	P("Roof", V(4.6, 0.4, 4.6), sl * CFrame.new(0, 9.4, 2), slideC, SM, m)
	for _, x in { -1.8, 1.8 } do P("RoofPost", V(0.3, 3.6, 0.3), sl * CFrame.new(x, 7.5, 0.2), rgb(120, 85, 55), Enum.Material.Wood, m) end
	local ladder = sl * CFrame.new(0, 2.8, 5.2) * CFrame.Angles(math.rad(-15), 0, 0)
	for _, x in { -1, 1 } do P("LadderSide", V(0.25, 6.2, 0.25), ladder * CFrame.new(x, 0, 0), rgb(120, 85, 55), Enum.Material.Wood, m) end
	for k = -2, 2 do P("Rung", V(2.2, 0.25, 0.25), ladder * CFrame.new(0, k * 1.2, 0), rgb(120, 85, 55), Enum.Material.Wood, m) end
	local slide = P("Slide", V(2.4, 0.3, 9), sl * CFrame.new(0, 3, -4.2) * CFrame.Angles(math.rad(-32), 0, 0), slideC, SM, m)
	for _, x in { -1.25, 1.25 } do P("SlideRail", V(0.2, 0.7, 9), slide.CFrame * CFrame.new(x, 0.4, 0), slideC, SM, m) end
	-- roundabout (spinner)
	local rb = cf * CFrame.new(-6, 0, 6)
	cyl("Spinner", rb * CFrame.new(0, 0.9, 0), 0.5, 7, pick(rng, { rgb(250, 190, 40), rgb(230, 60, 50), rgb(140, 80, 200) }), SM, m)
	cyl("SpinnerPole", rb * CFrame.new(0, 2.2, 0), 2.6, 0.5, rgb(200, 200, 205), Enum.Material.Metal, m)
	for i = 0, 3 do
		local a = i * math.pi / 2
		P("SpinnerBar", V(0.25, 1.6, 2.8), rb * CFrame.Angles(0, a, 0) * CFrame.new(0, 2, -1.6), rgb(200, 200, 205), Enum.Material.Metal, m)
	end
	-- climbing frame (dome-ish cage of bars)
	local cl = cf * CFrame.new(7, 0, 7)
	for _, x in { -3, 0, 3 } do
		for _, z in { -2.5, 2.5 } do P("ClimbPost", V(0.3, 5, 0.3), cl * CFrame.new(x, 2.5, z), rgb(60, 170, 90), Enum.Material.Metal, m) end
	end
	for _, y in { 1.6, 3.2, 4.9 } do
		for _, z in { -2.5, 2.5 } do P("ClimbBar", V(6.3, 0.25, 0.25), cl * CFrame.new(0, y, z), rgb(250, 190, 40), Enum.Material.Metal, m) end
		for _, x in { -3, 0, 3 } do P("ClimbBar", V(0.25, 0.25, 5.3), cl * CFrame.new(x, y, 0), rgb(250, 190, 40), Enum.Material.Metal, m) end
	end
	-- benches facing in
	E.bench(m, cf * CFrame.new(-17.5, 0, 0) * CFrame.Angles(0, math.rad(-90), 0))
	E.bench(m, cf * CFrame.new(17.5, 0, 0) * CFrame.Angles(0, math.rad(90), 0))
	return m
end

-- duck pond with reeds, stones and a few ducks
function E.pond(parent, cf, rng)
	local m = model("Pond", parent)
	m.PrimaryPart = cyl("Bank", cf * CFrame.new(0, 0.1, 0), 0.25, 22, rgb(110, 90, 60), Enum.Material.Ground, m)
	cyl("Water", cf * CFrame.new(0, 0.2, 0), 0.2, 19, rgb(70, 140, 190), Enum.Material.Glass, m).Transparency = 0.1
	for i = 1, 14 do
		local a = rng:NextNumber(0, math.pi * 2)
		local p = (cf * CFrame.new(math.cos(a) * 10.4, 0.5, math.sin(a) * 10.4)).Position
		if i % 3 == 0 then
			P("Reed", V(0.25, rng:NextNumber(2, 3.5), 0.25), CFrame.new(p + V(0, 1, 0)), rgb(90, 130, 60), Enum.Material.Grass, m, { ghost = true })
		else
			ball("Stone", p, rng:NextNumber(0.9, 1.6), rgb(150, 148, 140), m, Enum.Material.Slate)
		end
	end
	for i = 1, 3 do
		local dp = cf * CFrame.new(rng:NextNumber(-5, 5), 0.6, rng:NextNumber(-5, 5)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
		local duck = model("Duck", m)
		P("Body", V(1, 0.7, 1.6), dp, i == 1 and rgb(240, 240, 235) or rgb(140, 110, 70), SM, duck)
		ball("Head", (dp * CFrame.new(0, 0.6, -0.7)).Position, 0.6, i == 1 and rgb(240, 240, 235) or rgb(40, 110, 60), duck)
		P("Beak", V(0.25, 0.15, 0.4), dp * CFrame.new(0, 0.55, -1.1), rgb(255, 170, 40), SM, duck, { ghost = true })
	end
	return m
end

-- allotments: rows of vegetable beds, a shed and a water butt
function E.allotments(parent, cf, w, d, rng)
	local m = model("Allotments", parent)
	m.PrimaryPart = P("Ground", V(w, 0.2, d), cf * CFrame.new(0, 0.1, 0), rgb(120, 150, 80), Enum.Material.Grass, m)
	local beds = math.floor((w - 10) / 6)
	for i = 0, beds - 1 do
		local x = -w / 2 + 3 + i * 6
		P("Bed", V(4, 0.6, d - 8), cf * CFrame.new(x, 0.3, 1), rgb(95, 65, 42), Enum.Material.Ground, m)
		local veg = pick(rng, { rgb(70, 150, 60), rgb(110, 170, 70), rgb(200, 120, 40), rgb(170, 40, 60), rgb(90, 140, 50) })
		for z = -(d - 10) / 2, (d - 10) / 2, 2.2 do ball("Veg", (cf * CFrame.new(x, 1, 1 + z)).Position, 1.1, veg, m, Enum.Material.Grass) end
	end
	local shed = cf * CFrame.new(w / 2 - 4, 0, -d / 2 + 4)
	P("Shed", V(5, 5, 4), shed * CFrame.new(0, 2.5, 0), rgb(110, 80, 55), Enum.Material.WoodPlanks, m)
	gable(m, shed * CFrame.new(0, 0, 0), 5, 4, 5, 1.8, rgb(60, 62, 66), 0.4)
	cyl("WaterButt", shed * CFrame.new(-3.4, 1.4, 0), 2.8, 1.8, rgb(40, 90, 60), SM, m)
	-- low fence round the edge, gap at the front
	for _, z in { -d / 2, d / 2 } do P("Fence", V(w, 1.6, 0.25), cf * CFrame.new(0, 0.8, z), rgb(110, 80, 55), Enum.Material.WoodPlanks, m) end
	for _, x in { -w / 2, w / 2 } do P("Fence", V(0.25, 1.6, d), cf * CFrame.new(x, 0.8, 0), rgb(110, 80, 55), Enum.Material.WoodPlanks, m) end
	CS:AddTag(m, "Allotments")
	return m
end

-- small football pitch (46 x 28) with striped grass, lines, goals with nets and corner flags
function E.pitch(parent, cf, rng)
	local m = model("FootballPitch", parent)
	local L, Wd = 46, 28
	for i = 0, 7 do
		local x = -L / 2 + (i + 0.5) * L / 8
		local p = P("Grass", V(L / 8, 0.2, Wd), cf * CFrame.new(x, 0.1, 0), i % 2 == 0 and rgb(70, 145, 70) or rgb(82, 158, 78), Enum.Material.Grass, m)
		if i == 0 then m.PrimaryPart = p end
	end
	local white = rgb(245, 245, 245)
	local function line(size, off) P("Line", size, cf * CFrame.new(off.X, 0.22, off.Z), white, SM, m, { ghost = true }) end
	line(V(L, 0.05, 0.4), V(0, 0, -Wd / 2)); line(V(L, 0.05, 0.4), V(0, 0, Wd / 2))
	line(V(0.4, 0.05, Wd), V(-L / 2, 0, 0)); line(V(0.4, 0.05, Wd), V(L / 2, 0, 0)); line(V(0.4, 0.05, Wd), V(0, 0, 0))
	for k = 0, 15 do
		local a = k / 16 * math.pi * 2
		local p = cf * CFrame.new(math.cos(a) * 4.5, 0.22, math.sin(a) * 4.5) * CFrame.Angles(0, -a, 0)
		P("Line", V(0.4, 0.05, 1.9), p, white, SM, m, { ghost = true })
	end
	for _, s in { -1, 1 } do
		line(V(0.4, 0.05, 12), V(s * (L / 2 - 6), 0, 0))
		line(V(6, 0.05, 0.4), V(s * (L / 2 - 3), 0, -6)); line(V(6, 0.05, 0.4), V(s * (L / 2 - 3), 0, 6))
		-- goal
		local g = cf * CFrame.new(s * (L / 2 + 0.2), 0, 0)
		for _, z in { -3.5, 3.5 } do cyl("Post", g * CFrame.new(0, 2.2, z), 4.4, 0.35, white, SM, m) end
		P("Crossbar", V(0.35, 0.35, 7.3), g * CFrame.new(0, 4.4, 0), white, SM, m)
		P("Net", V(0.1, 4.4, 7), g * CFrame.new(s * 2.2, 2.2, 0), white, Enum.Material.Fabric, m, { t = 0.6, ghost = true })
		P("NetTop", V(2.2, 0.1, 7), g * CFrame.new(s * 1.1, 4.4, 0), white, Enum.Material.Fabric, m, { t = 0.6, ghost = true })
		-- corner flags
		for _, z in { -Wd / 2, Wd / 2 } do
			P("FlagPole", V(0.15, 3, 0.15), cf * CFrame.new(s * L / 2, 1.5, z), white, SM, m, { ghost = true })
			P("Flag", V(0.05, 0.8, 1), cf * CFrame.new(s * L / 2, 2.6, z + 0.5), rgb(250, 190, 40), SM, m, { ghost = true })
		end
	end
	local ball = P("Football", V(1.2, 1.2, 1.2), cf * CFrame.new(rng:NextNumber(-6, 6), 0.8, rng:NextNumber(-4, 4)), white, SM, m, { shape = Enum.PartType.Ball })
	ball.Anchored = false -- players can kick it about
	return m
end

-- wooden picnic table with two benches you can sit on
function E.picnic(parent, cf)
	local m = model("PicnicTable", parent)
	local wood = rgb(140, 95, 60)
	m.PrimaryPart = P("Top", V(6, 0.4, 3), cf * CFrame.new(0, 3, 0), wood, Enum.Material.WoodPlanks, m)
	for _, x in { -2.4, 2.4 } do P("Leg", V(0.4, 3, 5.6), cf * CFrame.new(x, 1.5, 0), wood, Enum.Material.Wood, m) end
	for _, z in { -2.6, 2.6 } do
		local s = Instance.new("Seat"); s.Name = "Seat"; s.Anchored = true; s.Size = V(6, 0.35, 1.1)
		s.CFrame = cf * CFrame.new(0, 1.7, z) * (z < 0 and CFrame.Angles(0, math.pi, 0) or CFrame.new()) -- both benches face the table
		s.Color = wood; s.Material = Enum.Material.WoodPlanks; s.Parent = m
	end
	return m
end

-- bandstand: round stone base, eight posts, layered roof, rails, steps
function E.bandstand(parent, cf, rng)
	local m = model("Bandstand", parent)
	local roofC = pick(rng, { rgb(40, 110, 70), rgb(160, 40, 45), rgb(40, 70, 140) })
	m.PrimaryPart = cyl("Base", cf * CFrame.new(0, 0.7, 0), 1.4, 17, rgb(215, 208, 192), Enum.Material.Marble, m)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local p = cf * CFrame.new(math.cos(a) * 7.4, 0, math.sin(a) * 7.4)
		cyl("Post", p * CFrame.new(0, 5, 0), 7.2, 0.5, WHITE, SM, m)
		if i ~= 6 then -- leave a gap for the steps
			local a2 = (i + 1) / 8 * math.pi * 2
			local q = cf * CFrame.new(math.cos(a2) * 7.4, 0, math.sin(a2) * 7.4)
			local mid = (p.Position + q.Position) / 2
			P("Rail", V(0.3, 0.3, (q.Position - p.Position).Magnitude), CFrame.lookAt(mid + V(0, 3.4, 0), q.Position + V(0, 3.4, 0)), WHITE, SM, m)
		end
	end
	cyl("Roof1", cf * CFrame.new(0, 8.9, 0), 0.6, 18, roofC, SM, m)
	cyl("Roof2", cf * CFrame.new(0, 9.6, 0), 0.9, 13, roofC, SM, m)
	cyl("Roof3", cf * CFrame.new(0, 10.5, 0), 0.9, 8, roofC, SM, m)
	cyl("Roof4", cf * CFrame.new(0, 11.3, 0), 0.8, 3.5, roofC, SM, m)
	ball("Finial", (cf * CFrame.new(0, 12.2, 0)).Position, 1, rgb(255, 200, 40), m, Enum.Material.Metal)
	local sa = 6.5 / 8 * math.pi * 2
	P("Steps", V(4, 0.7, 3), CFrame.lookAt((cf * CFrame.new(math.cos(sa) * 9.3, 0.35, math.sin(sa) * 9.3)).Position, cf.Position + V(0, 0.35, 0)), rgb(215, 208, 192), Enum.Material.Marble, m)
	return m
end

-- basketball court with two hoops and a ball
function E.basketball(parent, cf, rng)
	local m = model("BasketballCourt", parent)
	local L, Wd = 30, 17
	m.PrimaryPart = P("Court", V(L + 4, 0.3, Wd + 4), cf * CFrame.new(0, 0.15, 0), rgb(60, 110, 160), Enum.Material.Concrete, m)
	P("Inner", V(L, 0.32, Wd), cf * CFrame.new(0, 0.16, 0), rgb(200, 110, 60), Enum.Material.Concrete, m)
	local white = rgb(245, 245, 245)
	local function line(size, x, z) P("Line", size, cf * CFrame.new(x, 0.34, z), white, SM, m, { ghost = true }) end
	line(V(L, 0.05, 0.3), 0, -Wd / 2); line(V(L, 0.05, 0.3), 0, Wd / 2); line(V(0.3, 0.05, Wd), -L / 2, 0); line(V(0.3, 0.05, Wd), L / 2, 0); line(V(0.3, 0.05, Wd), 0, 0)
	for _, s in { -1, 1 } do
		line(V(0.3, 0.05, 5), s * (L / 2 - 6), 0); line(V(6, 0.05, 0.3), s * (L / 2 - 3), -2.5); line(V(6, 0.05, 0.3), s * (L / 2 - 3), 2.5)
		local hoop = cf * CFrame.new(s * (L / 2 + 1), 0, 0)
		cyl("Pole", hoop * CFrame.new(0, 5, 0), 10, 0.5, rgb(60, 62, 70), Enum.Material.Metal, m)
		P("Arm", V(2.4, 0.4, 0.4), hoop * CFrame.new(-s * 1.1, 9.6, 0), rgb(60, 62, 70), Enum.Material.Metal, m)
		P("Backboard", V(0.2, 2.6, 4), hoop * CFrame.new(-s * 2.2, 9.6, 0), white, SM, m)
		P("Square", V(0.22, 1, 1.4), hoop * CFrame.new(-s * 2.2, 9.1, 0), rgb(220, 60, 50), SM, m, { ghost = true })
		local rc = hoop * CFrame.new(-s * 3.1, 8.6, 0)
		for k = 0, 9 do
			local a = k / 10 * math.pi * 2
			P("Rim", V(0.2, 0.2, 0.55), rc * CFrame.new(math.cos(a) * 0.85, 0, math.sin(a) * 0.85) * CFrame.Angles(0, -a, 0), rgb(240, 110, 30), Enum.Material.Metal, m, { ghost = true })
		end
		P("Net", V(1.4, 1.2, 1.4), rc * CFrame.new(0, -0.7, 0), white, Enum.Material.Fabric, m, { t = 0.6, ghost = true })
	end
	local b = P("Basketball", V(1.3, 1.3, 1.3), cf * CFrame.new(rng:NextNumber(-5, 5), 1, rng:NextNumber(-3, 3)), rgb(220, 110, 40), SM, m, { shape = Enum.PartType.Ball })
	b.Anchored = false
	return m
end

-- skate park: concrete pad, quarter pipes, a fun box with a grind rail, a kicker and colourful edges
function E.skatepark(parent, cf, rng)
	local m = model("SkatePark", parent)
	local conc = rgb(185, 185, 182)
	m.PrimaryPart = P("Pad", V(34, 0.4, 24), cf * CFrame.new(0, 0.2, 0), conc, Enum.Material.Concrete, m)
	local function wedge(name, size, c, color)
		local w = Instance.new("WedgePart"); w.Name = name; w.Anchored = true; w.Size = size; w.CFrame = c; w.Color = color or conc
		w.Material = Enum.Material.Concrete; w.TopSurface = Enum.SurfaceType.Smooth; w.BottomSurface = Enum.SurfaceType.Smooth; w.Parent = m
		return w
	end
	-- quarter pipes at both ends (two wedges each make a curve-ish ramp)
	for _, s in { -1, 1 } do
		local e = cf * CFrame.new(s * 14, 0.4, 0) * CFrame.Angles(0, s > 0 and -math.pi / 2 or math.pi / 2, 0)
		wedge("QuarterLow", V(20, 2.2, 5), e * CFrame.new(0, 1.1, -1.5))
		wedge("QuarterHigh", V(20, 3.2, 2.2), e * CFrame.new(0, 3.8, 0.9))
		P("Deck", V(20, 5.4, 2), e * CFrame.new(0, 2.7, 3), conc, Enum.Material.Concrete, m)
		P("Coping", V(20, 0.4, 0.4), e * CFrame.new(0, 5.6, 2), rgb(80, 80, 85), Enum.Material.Metal, m)
		P("Railing", V(20, 2.4, 0.2), e * CFrame.new(0, 6.6, 3.9), rgb(60, 62, 70), Enum.Material.Metal, m)
	end
	-- fun box in the middle with a rail on top
	local fb = cf * CFrame.new(0, 0.4, 0)
	P("FunBox", V(8, 1.6, 5), fb * CFrame.new(0, 0.8, 0), conc, Enum.Material.Concrete, m)
	wedge("FunRampA", V(5, 1.6, 4), fb * CFrame.new(-6, 0.8, 0) * CFrame.Angles(0, -math.pi / 2, 0))
	wedge("FunRampB", V(5, 1.6, 4), fb * CFrame.new(6, 0.8, 0) * CFrame.Angles(0, math.pi / 2, 0))
	P("GrindRail", V(8, 0.3, 0.3), fb * CFrame.new(0, 2.3, 0), rgb(240, 200, 40), Enum.Material.Metal, m)
	for _, x in { -3.5, 3.5 } do P("RailLeg", V(0.25, 0.7, 0.25), fb * CFrame.new(x, 1.95, 0), rgb(240, 200, 40), Enum.Material.Metal, m) end
	-- kicker ramp
	wedge("Kicker", V(4, 1.4, 4), cf * CFrame.new(0, 1.1, 8) * CFrame.Angles(0, math.pi, 0))
	-- colourful painted edges
	local cols = { rgb(240, 80, 120), rgb(80, 200, 220), rgb(250, 200, 50), rgb(140, 90, 220) }
	for i, z in { -11.8, 11.8 } do
		for k = 0, 3 do P("Paint", V(8, 0.42, 0.4), cf * CFrame.new(-12 + k * 8, 0.21, z), cols[(k + i) % 4 + 1], SM, m, { ghost = true }) end
	end
	return m
end

-- parked ice cream van
function E.iceCreamVan(parent, cf)
	local m = model("IceCreamVan", parent)
	local pink, white = rgb(250, 180, 205), rgb(250, 250, 245)
	m.PrimaryPart = P("Body", V(6.4, 6.4, 11), cf * CFrame.new(0, 4.1, 1), white, SM, m)
	P("Cab", V(6.4, 4.4, 3.6), cf * CFrame.new(0, 3.1, -6.2), white, SM, m)
	P("Windscreen", V(5.8, 2, 0.2), cf * CFrame.new(0, 4.3, -8), GLASS, Enum.Material.Glass, m, { t = 0.2 })
	P("Stripe", V(6.5, 1.2, 14.6), cf * CFrame.new(0, 2.4, -0.8), pink, SM, m)
	P("ServingHatch", V(0.2, 2.6, 5), cf * CFrame.new(3.25, 4.8, 1.5), rgb(40, 40, 45), SM, m)
	P("Awning", V(1.6, 0.25, 5.4), cf * CFrame.new(3.9, 6.3, 1.5) * CFrame.Angles(0, 0, math.rad(-15)), pink, SM, m)
	for _, x in { -2.8, 2.8 } do for _, z in { -5.5, 4.5 } do
		cyl("Wheel", cf * CFrame.new(x, 1.4, z) * CFrame.Angles(0, 0, math.rad(90)), 1.2, 2.8, rgb(25, 25, 28), SM, m)
	end end
	-- giant cone on the roof
	local top = cf * CFrame.new(0, 7.3, 1)
	local cone = Instance.new("WedgePart"); cone.Name = "Cone"; cone.Anchored = true; cone.Size = V(1.6, 3, 1.6); cone.Color = rgb(215, 160, 80); cone.Material = Enum.Material.WoodPlanks
	cone.CFrame = top * CFrame.new(0, 1.5, 0) * CFrame.Angles(math.pi, 0, 0); cone.Parent = m
	ball("Scoop", (top * CFrame.new(0, 3.6, 0)).Position, 2.4, pink, m)
	ball("Cherry", (top * CFrame.new(0, 4.9, 0)).Position, 0.6, rgb(200, 30, 40), m)
	local sign = P("Sign", V(0.2, 1.2, 8), cf * CFrame.new(3.26, 6.9, 1), pink, SM, m)
	local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Right; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 40; g.Parent = sign
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = "ICE CREAM"; t.TextScaled = true; t.Font = Enum.Font.GothamBlack; t.TextColor3 = white; t.Parent = g
	return m
end

function E.flowerBed(parent, cf, w, d, rng)
	local m = model("FlowerBed", parent)
	m.PrimaryPart = P("Edge", V(w, 0.6, d), cf * CFrame.new(0, 0.3, 0), rgb(200, 195, 185), Enum.Material.Concrete, m)
	P("Soil", V(w - 0.8, 0.65, d - 0.8), cf * CFrame.new(0, 0.33, 0), rgb(85, 58, 38), Enum.Material.Ground, m)
	for i = 1, math.floor(w * d / 2.5) do
		ball("Flower", (cf * CFrame.new(rng:NextNumber(-w / 2 + 0.8, w / 2 - 0.8), 0.9, rng:NextNumber(-d / 2 + 0.8, d / 2 - 0.8))).Position, rng:NextNumber(0.7, 1.1), pick(rng, FLOWERS), m)
	end
	return m
end

-- tennis court with a net and a wire fence
function E.tennis(parent, cf)
	local m = model("TennisCourt", parent)
	local L, Wd = 36, 18
	m.PrimaryPart = P("Surround", V(L + 8, 0.3, Wd + 8), cf * CFrame.new(0, 0.15, 0), rgb(150, 70, 60), Enum.Material.Concrete, m)
	P("Court", V(L, 0.32, Wd), cf * CFrame.new(0, 0.16, 0), rgb(60, 130, 90), Enum.Material.Concrete, m)
	local white = rgb(245, 245, 245)
	local function line(size, x, z) P("Line", size, cf * CFrame.new(x, 0.34, z), white, SM, m, { ghost = true }) end
	line(V(L, 0.05, 0.3), 0, -Wd / 2); line(V(L, 0.05, 0.3), 0, Wd / 2); line(V(0.3, 0.05, Wd), -L / 2, 0); line(V(0.3, 0.05, Wd), L / 2, 0)
	line(V(L, 0.05, 0.3), 0, -Wd / 2 + 2.2); line(V(L, 0.05, 0.3), 0, Wd / 2 - 2.2)
	for _, s in { -1, 1 } do line(V(0.3, 0.05, Wd - 4.4), s * 10, 0) end
	line(V(20, 0.05, 0.3), 0, 0)
	P("Net", V(0.15, 1.8, Wd + 1), cf * CFrame.new(0, 1.2, 0), white, Enum.Material.Fabric, m, { t = 0.4 })
	for _, z in { -Wd / 2 - 0.6, Wd / 2 + 0.6 } do cyl("NetPost", cf * CFrame.new(0, 1.2, z), 2.4, 0.3, DARK, Enum.Material.Metal, m) end
	-- see-through wire fence round the edge
	for _, z in { -(Wd / 2 + 4), Wd / 2 + 4 } do P("Fence", V(L + 8, 6, 0.15), cf * CFrame.new(0, 3, z), rgb(60, 70, 60), Enum.Material.Metal, m, { t = 0.75 }) end
	for _, x in { -(L / 2 + 4), L / 2 + 4 } do P("Fence", V(0.15, 6, Wd + 8), cf * CFrame.new(x, 3, 0), rgb(60, 70, 60), Enum.Material.Metal, m, { t = 0.75 }) end
	local b = P("TennisBall", V(0.6, 0.6, 0.6), cf * CFrame.new(4, 0.7, 3), rgb(210, 240, 60), SM, m, { shape = Enum.PartType.Ball })
	b.Anchored = false
	return m
end

-- garden centre: greenhouse, rows of plant tables, a shop sign and flowers out front
function E.gardenCentre(parent, cf, rng)
	local m = model("GardenCentre", parent)
	m.PrimaryPart = P("Yard", V(40, 0.3, 30), cf * CFrame.new(0, 0.15, 0), rgb(185, 175, 155), Enum.Material.Pavement, m)
	-- greenhouse at the back
	local gh = cf * CFrame.new(0, 0, 7)
	P("GlassWalls", V(26, 7, 12), gh * CFrame.new(0, 3.8, 0), rgb(200, 230, 225), Enum.Material.Glass, m, { t = 0.45 })
	gable(m, gh * CFrame.new(0, 0, 0), 26, 12, 7.3, 3.5, rgb(210, 235, 230), 0.3, Enum.Material.Glass)
	for _, d in m:GetChildren() do if d:IsA("WedgePart") then d.Transparency = 0.45 end end
	for x = -12, 12, 4 do P("Frame", V(0.3, 7.6, 12.2), gh * CFrame.new(x, 3.9, 0), WHITE, SM, m) end
	for x = -9, 9, 6 do ball("Plant", (gh * CFrame.new(x, 2, 0)).Position, 2.4, pick(rng, { rgb(70, 150, 60), rgb(90, 170, 70), rgb(200, 80, 120) }), m, Enum.Material.Grass) end
	-- plant tables in front
	for i = -1, 1 do
		local t = cf * CFrame.new(i * 11, 0, -6)
		P("Table", V(8, 0.4, 3), t * CFrame.new(0, 2.4, 0), rgb(130, 95, 60), Enum.Material.WoodPlanks, m)
		for _, x in { -3.6, 3.6 } do P("TableLeg", V(0.3, 2.4, 2.6), t * CFrame.new(x, 1.2, 0), rgb(110, 80, 50), Enum.Material.Wood, m) end
		for k = -3, 3 do
			P("Pot", V(0.9, 0.8, 0.9), t * CFrame.new(k * 1.1, 3, rng:NextNumber(-0.6, 0.6)), rgb(180, 90, 60), Enum.Material.Slate, m)
			ball("Bloom", (t * CFrame.new(k * 1.1, 3.8, 0)).Position, 1, pick(rng, FLOWERS), m)
		end
	end
	-- sign over the gate
	for _, x in { -8, 8 } do P("GatePost", V(0.6, 8, 0.6), cf * CFrame.new(x, 4, -14.5), rgb(110, 80, 50), Enum.Material.Wood, m) end
	local sign = P("Sign", V(17, 2.4, 0.4), cf * CFrame.new(0, 8, -14.5), rgb(40, 110, 60), SM, m)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui"); g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 40; g.Parent = sign
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = "GREEN THUMB GARDEN CENTRE"; t.TextScaled = true; t.Font = Enum.Font.GothamBlack; t.TextColor3 = WHITE; t.Parent = g
	end
	for _, x in { -16, -12, 12, 16 } do
		cyl("Tub", cf * CFrame.new(x, 0.9, -13), 1.2, 2.4, rgb(150, 150, 150), Enum.Material.Concrete, m)
		ball("TubShrub", (cf * CFrame.new(x, 2.6, -13)).Position, 2.6, pick(rng, { rgb(60, 130, 60), rgb(180, 60, 110), rgb(240, 200, 60) }), m, Enum.Material.Grass)
	end
	return m
end

-- traditional windmill: tapering tower, cap, four sails, door and a little fence
function E.windmill(parent, cf, rng)
	local m = model("Windmill", parent)
	local wall = rgb(235, 228, 210)
	m.PrimaryPart = cyl("Tower1", cf * CFrame.new(0, 5, 0), 10, 14, wall, Enum.Material.Plaster, m)
	cyl("Tower2", cf * CFrame.new(0, 14, 0), 8, 12, wall, Enum.Material.Plaster, m)
	cyl("Tower3", cf * CFrame.new(0, 21.5, 0), 7, 10, wall, Enum.Material.Plaster, m)
	cyl("Cap", cf * CFrame.new(0, 26, 0), 2, 11, rgb(70, 60, 55), SM, m)
	ball("Dome", (cf * CFrame.new(0, 27, 0)).Position, 9, rgb(70, 60, 55), m).CanCollide = true
	local hub = cf * CFrame.new(0, 25, -6.2)
	cyl("Axle", hub * CFrame.Angles(0, math.rad(90), 0), 2.4, 1, rgb(60, 50, 45), Enum.Material.Wood, m)
	local spin = rng:NextNumber(0, 90)
	for i = 0, 3 do
		local r = hub * CFrame.new(0, 0, -0.8) * CFrame.Angles(0, 0, math.rad(spin + i * 90))
		P("SailArm", V(0.6, 17, 0.4), r * CFrame.new(0, 8.5, 0), rgb(90, 70, 50), Enum.Material.Wood, m)
		P("Sail", V(3.6, 13, 0.15), r * CFrame.new(1.9, 10, 0), rgb(245, 240, 225), Enum.Material.Fabric, m, { t = 0.1 })
	end
	P("Door", V(3, 6, 0.4), cf * CFrame.new(0, 3, -6.9), rgb(110, 60, 40), Enum.Material.Wood, m)
	window(m, cf, 0, 15, -5.9, 2, 2.4, WHITE)
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		if k ~= 9 then
			local p = cf * CFrame.new(math.cos(a) * 12, 0, math.sin(a) * 12)
			local q = cf * CFrame.new(math.cos(a + math.pi / 6) * 12, 0, math.sin(a + math.pi / 6) * 12)
			local mid = (p.Position + q.Position) / 2
			P("Fence", V(0.25, 1.6, (q.Position - p.Position).Magnitude), CFrame.lookAt(mid + V(0, 0.8, 0), q.Position + V(0, 0.8, 0)), WHITE, Enum.Material.Wood, m)
		end
	end
	return m
end

-- fenced field with a few sheep and cows, a trough and a little shed
function E.farmField(parent, cf, w, d, rng)
	local m = model("FarmField", parent)
	m.PrimaryPart = P("Field", V(w, 0.2, d), cf * CFrame.new(0, 0.1, 0), rgb(110, 165, 75), Enum.Material.Grass, m)
	local wood = rgb(120, 90, 60)
	for _, z in { -d / 2, d / 2 } do
		for _, y in { 1, 2.2 } do P("Rail", V(w, 0.3, 0.3), cf * CFrame.new(0, y, z), wood, Enum.Material.Wood, m) end
	end
	for _, x in { -w / 2, w / 2 } do
		for _, y in { 1, 2.2 } do P("Rail", V(0.3, 0.3, d), cf * CFrame.new(x, y, 0), wood, Enum.Material.Wood, m) end
	end
	for x = -w / 2, w / 2, 8 do for _, z in { -d / 2, d / 2 } do P("Post", V(0.5, 2.8, 0.5), cf * CFrame.new(x, 1.4, z), wood, Enum.Material.Wood, m) end end
	local function animal(kind, pos, yaw)
		local a = model(kind, m)
		local base = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
		if kind == "Sheep" then
			P("Wool", V(2.6, 2, 3.6), base * CFrame.new(0, 2, 0), rgb(240, 238, 230), Enum.Material.Fabric, a)
			P("Head", V(1.2, 1.2, 1.3), base * CFrame.new(0, 2.6, -2.2), rgb(40, 38, 40), SM, a)
			for _, lx in { -0.8, 0.8 } do for _, lz in { -1.2, 1.2 } do P("Leg", V(0.4, 1.2, 0.4), base * CFrame.new(lx, 0.6, lz), rgb(40, 38, 40), SM, a) end end
		else
			P("Body", V(3, 2.6, 5.4), base * CFrame.new(0, 3, 0), rgb(245, 245, 240), SM, a)
			for i = 1, 3 do P("Patch", V(3.05, rng:NextNumber(0.8, 1.6), rng:NextNumber(1, 1.8)), base * CFrame.new(0, 3 + rng:NextNumber(-0.5, 0.5), rng:NextNumber(-1.8, 1.8)), rgb(30, 30, 32), SM, a) end
			P("Head", V(1.8, 1.8, 2), base * CFrame.new(0, 3.6, -3.4), rgb(245, 245, 240), SM, a)
			P("Nose", V(1.4, 0.8, 0.4), base * CFrame.new(0, 3.1, -4.5), rgb(240, 170, 170), SM, a)
			for _, lx in { -1, 1 } do for _, lz in { -1.9, 1.9 } do P("Leg", V(0.6, 1.8, 0.6), base * CFrame.new(lx, 0.9, lz), rgb(245, 245, 240), SM, a) end end
		end
	end
	for i = 1, 6 do animal("Sheep", (cf * CFrame.new(rng:NextNumber(-w / 2 + 4, w / 2 - 4), 0, rng:NextNumber(-d / 2 + 4, d / 2 - 4))).Position, rng:NextNumber(0, 6.28)) end
	for i = 1, 3 do animal("Cow", (cf * CFrame.new(rng:NextNumber(-w / 2 + 5, w / 2 - 5), 0, rng:NextNumber(-d / 2 + 5, d / 2 - 5))).Position, rng:NextNumber(0, 6.28)) end
	P("Trough", V(6, 1.4, 2), cf * CFrame.new(w / 2 - 6, 0.7, d / 2 - 4), rgb(110, 110, 115), Enum.Material.Metal, m)
	local shed = cf * CFrame.new(-w / 2 + 6, 0, -d / 2 + 6)
	P("Shed", V(8, 6, 6), shed * CFrame.new(0, 3, 0), rgb(160, 45, 40), Enum.Material.WoodPlanks, m)
	gable(m, shed, 8, 6, 6, 2.5, rgb(60, 60, 64), 0.4)
	return m
end

-- blue parking sign with a white P
function E.parkingSign(parent, cf)
	local m = model("ParkingSign", parent)
	P("Pole", V(0.25, 6, 0.25), cf * CFrame.new(0, 3, 0), DARK, Enum.Material.Metal, m)
	local plate = P("Plate", V(2, 2, 0.15), cf * CFrame.new(0, 6, 0), rgb(30, 80, 170), SM, m)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui"); g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 50; g.Parent = plate
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = "P"; t.TextScaled = true; t.Font = Enum.Font.GothamBlack; t.TextColor3 = WHITE; t.Parent = g
	end
	return m
end

return E
