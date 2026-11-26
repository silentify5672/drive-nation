-- VillageKit: worn, not-rich hill-village buildings and bits (developer tool used by Claude, round 25).
-- Creator: "proper poor village vibes" (patched stone, peeling paint, rusty sheds, leaning fences, washing lines,
-- log piles, old cars), houses well spread out, some parts of the village higher up the slope.
-- Convention (same as BuildingKit / EstateKit): front = ground point in the middle of the front wall,
-- facing = the way the front looks. Here front.Y is the real ground height (mountains), and each building sits
-- on a stone plinth that reaches well into the ground so it never floats on a slope.
local VK = {}
local V = Vector3.new
local M = Enum.Material
local SM = M.SmoothPlastic
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local function pick(rng, t) return t[rng:NextInteger(1, #t)] end
local function shade(c, f) return Color3.new(math.clamp(c.R * f, 0, 1), math.clamp(c.G * f, 0, 1), math.clamp(c.B * f, 0, 1)) end
VK.rgb, VK.pick, VK.shade = rgb, pick, shade

VK.STONE = { rgb(128, 124, 116), rgb(140, 132, 120), rgb(118, 112, 104), rgb(150, 142, 128), rgb(134, 128, 118) }
VK.LIME = { rgb(214, 206, 190), rgb(200, 196, 182), rgb(222, 214, 196) } -- old lime-wash, faded
VK.SLATE = { rgb(66, 68, 74), rgb(78, 76, 80), rgb(72, 74, 70), rgb(88, 86, 84) }
VK.DOOR = { rgb(92, 62, 46), rgb(70, 92, 82), rgb(122, 52, 46), rgb(62, 72, 96), rgb(110, 104, 70) }
VK.FRAME = rgb(214, 208, 196)
VK.GLASS = rgb(70, 82, 92)
VK.RUST = { rgb(140, 82, 52), rgb(120, 70, 46), rgb(150, 98, 64) }
VK.WOOD = { rgb(112, 80, 54), rgb(96, 70, 48), rgb(126, 94, 64) }
VK.DARK = rgb(34, 34, 38)

local function P(name, size, cf, color, mat, parent, o)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = mat or SM
	p.Anchored = true; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if o then
		if o.t then p.Transparency = o.t end
		if o.shape then p.Shape = o.shape end
		if o.ghost then p.CanCollide = false; p.CanTouch = false end
		if o.noShadow then p.CastShadow = false end
	end
	p.Parent = parent
	return p
end
VK.P = P
local UP = CFrame.Angles(0, 0, math.rad(90))
local function cyl(name, cf, h, dia, color, mat, parent, o) o = o or {}; o.shape = Enum.PartType.Cylinder; return P(name, V(h, dia, dia), cf * UP, color, mat, parent, o) end
local function ball(name, pos, d, color, parent, mat) return P(name, V(d, d, d), CFrame.new(pos), color, mat or SM, parent, { shape = Enum.PartType.Ball, ghost = true }) end
-- a cylinder lying along the local X axis of cf (wheels, logs, hay bales)
local function rod(name, cf, len, dia, color, mat, parent, o) o = o or {}; o.shape = Enum.PartType.Cylinder; return P(name, V(len, dia, dia), cf, color, mat, parent, o) end
-- a flat disc facing the -Z way of cf (signs, clock faces)
local function disc(name, cf, thick, dia, color, mat, parent) return P(name, V(thick, dia, dia), cf * CFrame.Angles(0, math.rad(90), 0), color, mat, parent, { shape = Enum.PartType.Cylinder }) end
VK.cyl, VK.ball, VK.rod, VK.disc = cyl, ball, rod, disc
local function model(name, parent) local m = Instance.new("Model"); m.Name = name; m.Parent = parent; return m end
VK.model = model
-- building frame: origin at the middle of the footprint, at the floor height, -Z = the front
local function frame(front, facing, d, y)
	local f = V(facing.X, 0, facing.Z).Unit
	local p = V(front.X, y or front.Y, front.Z)
	return CFrame.lookAt(p, p + f) * CFrame.new(0, 0, d / 2)
end
VK.frame = frame

-- ground height under a point (terrain), nil if nothing
local rpG = RaycastParams.new()
rpG.FilterType = Enum.RaycastFilterType.Include
rpG.FilterDescendantsInstances = { workspace.Terrain }
function VK.ground(x, z)
	local hit = workspace:Raycast(V(x, 1500, z), V(0, -1700, 0), rpG)
	return hit and hit.Position.Y or nil, hit and hit.Material
end
-- lowest and highest ground under a footprint (w x d, at base CFrame without height)
function VK.groundRange(base, w, d)
	local lo, hi = 1e9, -1e9
	for _, sx in { -0.5, 0, 0.5 } do
		for _, sz in { -0.5, 0, 0.5 } do
			local p = (base * CFrame.new(sx * w, 0, sz * d)).Position
			local g = VK.ground(p.X, p.Z)
			if g then lo = math.min(lo, g); hi = math.max(hi, g) end
		end
	end
	return lo, hi
end

-- a sign board with short text (SurfaceGui on the front face)
function VK.text(part, text, fg, font, face)
	local g = Instance.new("SurfaceGui"); g.Face = face or Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 40; g.LightInfluence = 1; g.Parent = part
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1
	t.Text = text; t.TextScaled = true; t.Font = font or Enum.Font.Merriweather; t.TextColor3 = fg or rgb(235, 228, 210); t.Parent = g
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0.05, 0); pad.PaddingRight = UDim.new(0.05, 0); pad.PaddingTop = UDim.new(0.12, 0); pad.PaddingBottom = UDim.new(0.12, 0); pad.Parent = t
	return g
end

local function window(m, base, x, y, zFace, ww, wh, rng, frameC)
	frameC = frameC or (rng and rng:NextNumber() < 0.3 and shade(VK.FRAME, 0.82) or VK.FRAME) -- some peeling / grubby
	P("WindowFrame", V(ww + 0.7, wh + 0.7, 0.3), base * CFrame.new(x, y, zFace - 0.12), frameC, M.Wood, m)
	P("Window", V(ww, wh, 0.32), base * CFrame.new(x, y, zFace - 0.18), VK.GLASS, M.Glass, m, { t = 0.1 })
	P("Bar", V(0.25, wh, 0.36), base * CFrame.new(x, y, zFace - 0.2), frameC, M.Wood, m)
	P("Sill", V(ww + 1.2, 0.35, 0.8), base * CFrame.new(x, y - wh / 2 - 0.3, zFace - 0.4), rgb(160, 152, 140), M.Slate, m)
	if rng and rng:NextNumber() < 0.15 then -- a boarded-up window here and there
		P("Board", V(ww * 0.9, 0.7, 0.2), base * CFrame.new(x, y + 0.6, zFace - 0.36) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-12, 12))), pick(rng, VK.WOOD), M.WoodPlanks, m)
	end
end
VK.window = window

-- gable roof, ridge along the width; slopes to the front and back
local function gable(m, base, w, d, yTop, roofH, color, over, mat)
	over = over or 1
	for _, s in { -1, 1 } do
		local wd = Instance.new("WedgePart")
		wd.Name = "Roof"; wd.Anchored = true; wd.Color = color; wd.Material = mat or M.Slate
		wd.TopSurface = Enum.SurfaceType.Smooth; wd.BottomSurface = Enum.SurfaceType.Smooth
		wd.Size = V(w + over * 2, roofH, d / 2 + over)
		wd.CFrame = base * CFrame.new(0, yTop + roofH / 2, s * (d / 4 + over / 2)) * (s > 0 and CFrame.Angles(0, math.pi, 0) or CFrame.new())
		wd.Parent = m
	end
	-- gable ends (triangles) so you can't see into the roof
	for _, sx in { -1, 1 } do
		for _, s in { -1, 1 } do
			local tri = Instance.new("WedgePart"); tri.Name = "GableEnd"; tri.Anchored = true
			tri.Size = V(0.6, roofH, d / 2); tri.Color = m:FindFirstChild("Walls") and m.Walls.Color or color; tri.Material = m:FindFirstChild("Walls") and m.Walls.Material or M.Slate
			tri.CFrame = base * CFrame.new(sx * (w / 2 - 0.3), yTop + roofH / 2, s * d / 4) * (s > 0 and CFrame.Angles(0, math.pi, 0) or CFrame.new())
			tri.Parent = m
		end
	end
	P("Ridge", V(w + over * 2, 0.5, 0.9), base * CFrame.new(0, yTop + roofH + 0.1, 0), shade(color, 0.8), M.Slate, m)
end
VK.gable = gable

-- stone walls with a few patched / lighter bits and a plinth into the ground
local function walls(m, base, w, d, h, rng, o)
	o = o or {}
	local col = o.color or pick(rng, VK.STONE)
	local mat = o.mat or M.Slate
	local wl = P("Walls", V(w, h, d), base * CFrame.new(0, h / 2, 0), col, mat, m)
	m.PrimaryPart = wl
	P("Plinth", V(w + 0.6, 7, d + 0.6), base * CFrame.new(0, -3.3, 0), shade(col, 0.82), M.Cobblestone, m)
	-- patches: repaired bits in a different stone / render
	for _ = 1, rng:NextInteger(2, 4) do
		local side = pick(rng, { -1, 1 })
		local pw, ph = rng:NextNumber(2.5, 5), rng:NextNumber(1.5, 3.5)
		local px, py = rng:NextNumber(-w / 2 + pw / 2 + 0.5, w / 2 - pw / 2 - 0.5), rng:NextNumber(ph / 2 + 0.3, h - ph / 2 - 0.3)
		local c = rng:NextNumber() < 0.5 and shade(col, rng:NextNumber(0.75, 0.9)) or pick(rng, { rgb(170, 162, 148), rgb(110, 116, 96) })
		P("Patch", V(pw, ph, 0.12), base * CFrame.new(px, py, side * (d / 2 + 0.06)), c, rng:NextNumber() < 0.5 and M.Cobblestone or M.Concrete, m, { ghost = true, noShadow = true })
	end
	return wl
end

local function chimney(m, base, x, z, yTop, rng)
	local c = pick(rng, VK.STONE)
	P("Chimney", V(2.4, 6, 2.4), base * CFrame.new(x, yTop + 3, z), c, M.Slate, m)
	P("ChimneyCap", V(2.8, 0.5, 2.8), base * CFrame.new(x, yTop + 6.2, z), shade(c, 0.8), M.Slate, m)
	cyl("Pot", base * CFrame.new(x + 0.4, yTop + 7, z), 1.4, 0.8, rgb(150, 80, 60), M.Brick, m)
end

local function door(m, base, x, zFace, rng, col)
	col = col or pick(rng, VK.DOOR)
	if rng:NextNumber() < 0.5 then col = shade(col, 0.8) end -- faded
	P("DoorFrame", V(4, 7.6, 0.3), base * CFrame.new(x, 3.8, zFace - 0.1), rgb(150, 142, 128), M.Slate, m)
	P("Door", V(3.2, 7, 0.36), base * CFrame.new(x, 3.5, zFace - 0.2), col, M.WoodPlanks, m)
	P("Step", V(4.4, 0.6, 1.6), base * CFrame.new(x, 0.1, zFace - 0.8), rgb(150, 145, 136), M.Slate, m)
	ball("Knob", (base * CFrame.new(x + 1.1, 3.4, zFace - 0.45)).Position, 0.3, rgb(160, 140, 80), m, M.Metal)
end
VK.door = door

-- stretch every stone plinth down to the lowest ground under it, so no building floats on a slope (creator 05:05)
function VK.fixPlinths(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and (p.Name == "Plinth" or p.Name == "TowerPlinth") then
			local cf, s = p.CFrame, p.Size
			local lo = 1e9
			for _, sx in { -0.5, -0.25, 0, 0.25, 0.5 } do
				for _, sz in { -0.5, -0.25, 0, 0.25, 0.5 } do
					local q = (cf * CFrame.new(sx * s.X, 0, sz * s.Z)).Position
					local g = VK.ground(q.X, q.Z)
					if g then lo = math.min(lo, g) end
				end
			end
			local top = cf.Position.Y + s.Y / 2
			local bot = math.min(cf.Position.Y - s.Y / 2, lo - 2)
			p.Size = V(s.X, top - bot, s.Z)
			p.CFrame = cf + V(0, (top + bot) / 2 - cf.Position.Y, 0)
		end
	end
end

---------------------------------------------------------------- homes
-- worn stone cottage (or a wooden cabin with o.cabin). Returns the model.
function VK.cottage(parent, name, front, facing, rng, o)
	o = o or {}
	local m = model(name, parent)
	local w, d = o.cabin and 18 or rng:NextInteger(19, 23), o.cabin and 13 or rng:NextInteger(14, 16)
	local two = (not o.cabin) and rng:NextNumber() < 0.35
	local h = two and 15 or (o.cabin and 9 or 10)
	local base0 = frame(front, facing, d, 0)
	local lo, hi = VK.groundRange(base0, w, d)
	local base = frame(front, facing, d, hi + 0.3)
	if o.cabin then
		walls(m, base, w, d, h, rng, { color = pick(rng, VK.WOOD), mat = M.WoodPlanks })
	else
		local limewash = rng:NextNumber() < 0.3
		walls(m, base, w, d, h, rng, limewash and { color = pick(rng, VK.LIME), mat = M.Plaster } or nil)
	end
	local roofC = o.cabin and pick(rng, VK.RUST) or pick(rng, VK.SLATE)
	gable(m, base, w, d, h, o.cabin and 7 or 6, roofC, 1.1, o.cabin and M.CorrodedMetal or M.Slate)
	if rng:NextNumber() < 0.4 and not o.cabin then -- moss on the roof
		P("Moss", V(rng:NextNumber(3, 6), 0.2, 3), base * CFrame.new(rng:NextNumber(-w / 3, w / 3), h + 2.2, -d / 4) * CFrame.Angles(math.atan(6 / (d / 2 + 1.1)), 0, 0), rgb(86, 104, 62), M.Grass, m, { ghost = true, noShadow = true })
	end
	chimney(m, base, pick(rng, { -1, 1 }) * (w / 2 - 2), 1, h, rng)
	local fz = -d / 2
	local dx = rng:NextNumber() < 0.5 and 0 or pick(rng, { -1, 1 }) * (w / 4)
	door(m, base, dx, fz, rng)
	for _, x in { -w / 2 + 3.5, w / 2 - 3.5 } do
		if math.abs(x - dx) > 4 then window(m, base, x, 4.8, fz, 3, 3, rng) end
		if two then window(m, base, x, 11, fz, 3, 2.6, rng) end
	end
	if dx ~= 0 then window(m, base, -dx, 4.8, fz, 3, 3, rng) end
	window(m, base, 0, 4.8, d / 2 + 0.6, 2.6, 2.6, rng) -- back
	-- gutter and down pipe
	P("Gutter", V(w + 1.6, 0.4, 0.5), base * CFrame.new(0, h - 0.1, fz - 1.2) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-1.5, 1.5))), rgb(40, 40, 42), M.Metal, m)
	P("DownPipe", V(0.4, h, 0.4), base * CFrame.new(w / 2 - 0.3, h / 2, fz - 1), rgb(40, 40, 42), M.Metal, m)
	if not o.cabin and rng:NextNumber() < 0.45 then -- rusty lean-to on the side
		local s = pick(rng, { -1, 1 })
		P("LeanTo", V(5, 6, d - 4), base * CFrame.new(s * (w / 2 + 2.5), 3, 1), pick(rng, VK.WOOD), M.WoodPlanks, m)
		P("LeanToRoof", V(6, 0.3, d - 3), base * CFrame.new(s * (w / 2 + 2.8), 6.4, 1) * CFrame.Angles(0, 0, math.rad(s * -12)), pick(rng, VK.RUST), M.CorrodedMetal, m)
	end
	if o.cabin then -- porch with posts
		P("Porch", V(w, 0.6, 4), base * CFrame.new(0, 0.3, fz - 2), pick(rng, VK.WOOD), M.WoodPlanks, m)
		for _, x in { -w / 2 + 0.5, w / 2 - 0.5 } do P("PorchPost", V(0.6, 7, 0.6), base * CFrame.new(x, 3.8, fz - 3.6), pick(rng, VK.WOOD), M.Wood, m) end
		P("PorchRoof", V(w + 1, 0.3, 4.6), base * CFrame.new(0, 7.4, fz - 2), roofC, M.CorrodedMetal, m)
	end
	m:SetAttribute("Village", true)
	VK.fixPlinths(m)
	return m, base, w, d
end

-- fence on the ground between two points: posts every ~6, two rails; some posts lean, some rails are missing
function VK.fence(parent, a, b, rng, o)
	o = o or {}
	local m = parent
	local L = (V(b.X, 0, b.Z) - V(a.X, 0, a.Z)).Magnitude
	local n = math.max(1, math.floor(L / 6 + 0.5))
	local col = o.color or pick(rng, VK.WOOD)
	local prev
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		local g = VK.ground(p.X, p.Z) or p.Y
		local top = V(p.X, g + 3.6, p.Z)
		local lean = rng:NextNumber() < 0.18 and math.rad(rng:NextNumber(-12, 12)) or 0
		P("Post", V(0.5, 4.4, 0.5), CFrame.new(V(p.X, g + 1.4, p.Z)) * CFrame.Angles(lean, 0, lean * 0.5), col, M.Wood, m)
		if prev and rng:NextNumber() > (o.gaps or 0.08) then
			for _, hy in { 1.2, 2.6 } do
				local q1, q2 = prev + V(0, hy - 3.6, 0), top + V(0, hy - 3.6, 0)
				local len = (q2 - q1).Magnitude
				if len > 0.1 then P("Rail", V(0.25, 0.45, len), CFrame.lookAt(q1, q2) * CFrame.new(0, 0, -len / 2), col, M.Wood, m, { noShadow = true }) end
			end
		end
		prev = top
	end
end

-- dry-stone wall on the ground between two points (pieces of ~6, uneven tops)
function VK.stoneWall(parent, a, b, rng, o)
	o = o or {}
	local L = (V(b.X, 0, b.Z) - V(a.X, 0, a.Z)).Magnitude
	local n = math.max(1, math.ceil(L / 6))
	local h0 = o.h or 3.2
	for i = 0, n - 1 do
		local p1, p2 = a:Lerp(b, i / n), a:Lerp(b, (i + 1) / n)
		local g1, g2 = VK.ground(p1.X, p1.Z) or p1.Y, VK.ground(p2.X, p2.Z) or p2.Y
		local h = h0 + rng:NextNumber(-0.4, 0.4)
		local q1, q2 = V(p1.X, g1 + h / 2 - 0.8, p1.Z), V(p2.X, g2 + h / 2 - 0.8, p2.Z)
		local len = (q2 - q1).Magnitude
		if len > 0.1 then
			P("StoneWall", V(o.thick or 1.8, h + 1.6, len + 0.4), CFrame.lookAt(q1, q2) * CFrame.new(0, 0, -len / 2), shade(pick(rng, VK.STONE), rng:NextNumber(0.85, 1.05)), M.Slate, parent)
		end
	end
end

-- simple worn shed (wood or rusty metal)
function VK.shed(parent, cf, rng)
	local m = model("Shed", parent)
	local metal = rng:NextNumber() < 0.5
	P("Shed", V(7, 6, 6), cf * CFrame.new(0, 3, 0), metal and pick(rng, VK.RUST) or pick(rng, VK.WOOD), metal and M.CorrodedMetal or M.WoodPlanks, m)
	P("ShedRoof", V(7.6, 0.3, 6.8), cf * CFrame.new(0, 6.3, 0) * CFrame.Angles(math.rad(8), 0, 0), pick(rng, VK.RUST), M.CorrodedMetal, m)
	P("ShedDoor", V(2.6, 5, 0.2), cf * CFrame.new(1, 2.6, -3.05), shade(pick(rng, VK.WOOD), 0.8), M.WoodPlanks, m)
	return m
end

function VK.washingLine(parent, a, b, rng)
	local m = model("WashingLine", parent)
	local ga, gb = VK.ground(a.X, a.Z) or a.Y, VK.ground(b.X, b.Z) or b.Y
	P("LinePost", V(0.4, 7, 0.4), CFrame.new(a.X, ga + 3.5, a.Z), rgb(120, 110, 100), M.Wood, m)
	P("LinePost", V(0.4, 7, 0.4), CFrame.new(b.X, gb + 3.5, b.Z), rgb(120, 110, 100), M.Wood, m)
	local q1, q2 = V(a.X, ga + 6.7, a.Z), V(b.X, gb + 6.7, b.Z)
	local len = (q2 - q1).Magnitude
	P("Line", V(0.08, 0.08, len), CFrame.lookAt(q1, q2) * CFrame.new(0, 0, -len / 2), rgb(220, 220, 220), SM, m, { ghost = true, noShadow = true })
	for i = 1, rng:NextInteger(3, 5) do
		local t = i / 6
		local q = q1:Lerp(q2, t)
		P("Cloth", V(rng:NextNumber(1.2, 2.4), rng:NextNumber(1.5, 2.6), 0.08), CFrame.lookAt(q, q + (q2 - q1)) * CFrame.Angles(0, math.rad(90), 0) * CFrame.new(0, -1.1, 0),
			pick(rng, { rgb(210, 210, 205), rgb(150, 170, 200), rgb(200, 120, 110), rgb(120, 150, 110), rgb(220, 200, 140) }), M.Fabric, m, { ghost = true })
	end
	return m
end

function VK.logPile(parent, cf, rng)
	local m = model("LogPile", parent)
	for row = 0, 2 do
		for i = 0, 3 - row do
			rod("Log", cf * CFrame.new(-2.4 + i * 1.6 + row * 0.8, 0.8 + row * 1.35, 0) * CFrame.Angles(0, math.rad(90), 0), 5, 1.5, pick(rng, { rgb(120, 86, 56), rgb(140, 100, 64), rgb(104, 76, 50) }), M.Wood, m)
		end
	end
	return m
end

-- an old car left in a garden (never driven): boxy, faded, rusty, sometimes on bricks
function VK.oldCar(parent, cf, rng)
	local m = model("OldCar", parent)
	local col = pick(rng, { rgb(122, 60, 46), rgb(70, 92, 110), rgb(150, 140, 110), rgb(84, 100, 72), rgb(170, 160, 150) })
	local onBricks = rng:NextNumber() < 0.4
	local y = onBricks and 1.6 or 1.2
	P("Body", V(6, 2.2, 13), cf * CFrame.new(0, y + 1.3, 0), col, M.SmoothPlastic, m)
	P("Cabin", V(5.4, 2, 6.5), cf * CFrame.new(0, y + 3.4, 0.6), shade(col, 0.9), M.SmoothPlastic, m)
	P("Glass", V(5.5, 1.5, 6.6), cf * CFrame.new(0, y + 3.5, 0.6), VK.GLASS, M.Glass, m, { t = 0.2 })
	P("Rust", V(2.5, 1.2, 0.1), cf * CFrame.new(1.4, y + 1, -6.55), pick(rng, VK.RUST), M.CorrodedMetal, m, { ghost = true })
	for _, x in { -2.6, 2.6 } do
		for _, z in { -4.2, 4.2 } do
			if onBricks then P("Brick", V(1.2, 1.4, 2), cf * CFrame.new(x, 0.7, z), rgb(150, 80, 60), M.Brick, m)
			else rod("Wheel", cf * CFrame.new(x, 1.2, z), 1, 2.4, VK.DARK, M.Rubber, m) end
		end
	end
	return m
end

---------------------------------------------------------------- shops and public buildings
-- two-storey stone shop: shop window, door, faded awning, painted sign board
function VK.shop(parent, name, front, facing, rng, sign, o)
	o = o or {}
	local m = model(name, parent)
	local w, d, h = o.w or 24, o.d or 16, o.h or 16
	local lo, hi = VK.groundRange(frame(front, facing, d, 0), w, d)
	local base = frame(front, facing, d, hi + 0.3)
	walls(m, base, w, d, h, rng, o.lime and { color = pick(rng, VK.LIME), mat = M.Plaster } or nil)
	gable(m, base, w, d, h, 6, pick(rng, VK.SLATE), 1.1)
	chimney(m, base, w / 2 - 2.5, 2, h, rng)
	local fz = -d / 2
	local paint = o.paint or pick(rng, { rgb(60, 82, 70), rgb(96, 40, 40), rgb(46, 60, 88), rgb(90, 70, 50) })
	P("ShopFront", V(w - 2, 8.4, 0.5), base * CFrame.new(0, 4.4, fz - 0.25), shade(paint, 0.9), M.Wood, m)
	P("ShopWindow", V(w * 0.5, 5, 0.6), base * CFrame.new(-w * 0.15, 4.2, fz - 0.4), VK.GLASS, M.Glass, m, { t = 0.15 })
	P("Door", V(3.2, 7, 0.6), base * CFrame.new(w * 0.3, 3.5, fz - 0.4), shade(paint, 0.7), M.WoodPlanks, m)
	local board = P("SignBoard", V(w - 3, 2.2, 0.5), base * CFrame.new(0, 9.6, fz - 0.4), paint, M.Wood, m)
	VK.text(board, sign, rgb(232, 222, 196), Enum.Font.Merriweather)
	if o.awning ~= false then
		P("Awning", V(w * 0.6, 0.2, 4), base * CFrame.new(-w * 0.15, 7.7, fz - 2) * CFrame.Angles(math.rad(-18), 0, 0), o.awningColor or shade(pick(rng, { rgb(170, 70, 60), rgb(70, 110, 80), rgb(180, 150, 80) }), 0.75), M.Fabric, m)
	end
	for _, x in { -w / 2 + 4, 0, w / 2 - 4 } do window(m, base, x, 12.6, fz, 2.8, 2.8, rng) end
	VK.fixPlinths(m)
	return m, base, w, d
end

-- the pub: stone, a hanging painted sign on an iron bracket
function VK.pub(parent, name, front, facing, rng, sign)
	local m, base, w, d = VK.shop(parent, name, front, facing, rng, sign, { w = 28, d = 18, h = 15, paint = rgb(60, 44, 34), awning = false })
	local fz = -d / 2
	P("Bracket", V(0.3, 0.3, 4), base * CFrame.new(-w / 2 + 1, 11.5, fz - 2), VK.DARK, M.Metal, m)
	local hs = P("HangingSign", V(0.3, 4, 3.4), base * CFrame.new(-w / 2 + 1, 9, fz - 3.2), rgb(40, 60, 40), M.Wood, m)
	VK.text(hs, sign, rgb(230, 210, 150), Enum.Font.Fondamento, Enum.NormalId.Left)
	VK.text(hs, sign, rgb(230, 210, 150), Enum.Font.Fondamento, Enum.NormalId.Right)
	return m, base, w, d
end

-- stone church: nave, tower with battlements, tall windows, big door
function VK.church(parent, name, front, facing, rng)
	local m = model(name, parent)
	local w, d, h = 18, 38, 14
	local lo, hi = VK.groundRange(frame(front, facing, d, 0), w, d)
	local base = frame(front, facing, d, hi + 0.3)
	local col = rgb(146, 140, 128)
	walls(m, base, w, d, h, rng, { color = col })
	-- roof ridge runs front-to-back on a church
	local rb = base * CFrame.Angles(0, math.rad(90), 0)
	gable(m, rb, d, w, h, 10, rgb(70, 72, 78), 1, M.Slate)
	-- tower at the front
	local tb = base * CFrame.new(0, 0, -d / 2 - 5)
	P("Tower", V(12, 34, 12), tb * CFrame.new(0, 17, 0), shade(col, 0.95), M.Slate, m)
	P("TowerPlinth", V(12.6, 7, 12.6), tb * CFrame.new(0, -3.3, 0), shade(col, 0.8), M.Cobblestone, m)
	for _, sx in { -1, 1 } do for _, sz in { -1, 1 } do
		P("Battlement", V(2.4, 3, 2.4), tb * CFrame.new(sx * 4.8, 35.5, sz * 4.8), shade(col, 0.95), M.Slate, m)
	end end
	P("TowerTop", V(12.4, 0.8, 12.4), tb * CFrame.new(0, 34.2, 0), shade(col, 0.85), M.Slate, m)
	P("Door", V(4.6, 9, 0.5), tb * CFrame.new(0, 4.5, -6.1), rgb(70, 46, 32), M.WoodPlanks, m)
	P("DoorArch", V(6, 1.4, 0.6), tb * CFrame.new(0, 9.5, -6.15), rgb(170, 164, 150), M.Limestone, m)
	P("BelfryWindow", V(2.6, 4.5, 0.4), tb * CFrame.new(0, 27, -6.1), rgb(30, 30, 32), SM, m)
	-- clock (stopped, long ago)
	disc("Clock", tb * CFrame.new(0, 21, -6.15), 0.4, 4, rgb(220, 214, 196), SM, m)
	P("Hand", V(0.25, 1.6, 0.2), tb * CFrame.new(0, 21.6, -6.4), VK.DARK, SM, m)
	for _, sx in { -1, 1 } do
		for z = -d / 2 + 6, d / 2 - 6, 8 do
			P("ChurchWindow", V(0.4, 7, 2.6), base * CFrame.new(sx * (w / 2 + 0.1), 7, z), rgb(64, 70, 90), M.Glass, m)
		end
	end
	VK.fixPlinths(m)
	return m, base, w, d
end

-- single-storey building with a sign (village hall, school)
function VK.hall(parent, name, front, facing, rng, sign, o)
	o = o or {}
	local m = model(name, parent)
	local w, d, h = o.w or 30, o.d or 16, o.h or 10
	local lo, hi = VK.groundRange(frame(front, facing, d, 0), w, d)
	local base = frame(front, facing, d, hi + 0.3)
	walls(m, base, w, d, h, rng, o.lime and { color = pick(rng, VK.LIME), mat = M.Plaster } or nil)
	gable(m, base, w, d, h, 6, pick(rng, VK.SLATE), 1.1)
	local fz = -d / 2
	door(m, base, 0, fz, rng, rgb(70, 92, 82))
	for x = -w / 2 + 4, w / 2 - 4, 6 do if math.abs(x) > 3 then window(m, base, x, 5, fz, 3, 3.4, rng) end end
	local board = P("SignBoard", V(math.min(w - 6, 16), 2, 0.4), base * CFrame.new(0, h - 1.6, fz - 0.3), rgb(40, 54, 70), M.Wood, m)
	VK.text(board, sign, rgb(232, 222, 196))
	if o.bell then -- bell cupola on the ridge
		local by = h + 6
		for _, sx in { -1, 1 } do for _, sz in { -1, 1 } do P("CupolaPost", V(0.4, 3, 0.4), base * CFrame.new(sx * 1.2, by + 1.5, sz * 1.2), rgb(220, 214, 200), M.Wood, m) end end
		P("CupolaRoof", V(3.6, 0.6, 3.6), base * CFrame.new(0, by + 3.2, 0), rgb(70, 72, 78), M.Slate, m)
		ball("Bell", (base * CFrame.new(0, by + 1.4, 0)).Position, 1.4, rgb(150, 120, 60), m, M.Metal)
	end
	VK.fixPlinths(m)
	return m, base, w, d
end

-- village garage: rusty metal workshop, roller door, sign, tyre stack, oil drums
function VK.garage(parent, name, front, facing, rng, sign)
	local m = model(name, parent)
	local w, d, h = 24, 20, 12
	local lo, hi = VK.groundRange(frame(front, facing, d, 0), w, d)
	local base = frame(front, facing, d, hi + 0.3)
	walls(m, base, w, d, h, rng, { color = pick(rng, VK.RUST), mat = M.CorrodedMetal })
	P("Roof", V(w + 1, 0.6, d + 1), base * CFrame.new(0, h + 0.6, 0) * CFrame.Angles(math.rad(4), 0, 0), pick(rng, VK.RUST), M.CorrodedMetal, m)
	local fz = -d / 2
	P("RollerDoor", V(12, 9, 0.4), base * CFrame.new(-3, 4.5, fz - 0.2), rgb(120, 124, 120), M.DiamondPlate, m)
	door(m, base, w / 2 - 3.5, fz, rng, rgb(60, 70, 80))
	local board = P("SignBoard", V(14, 2.2, 0.4), base * CFrame.new(-1, h - 1.2, fz - 0.3), rgb(230, 222, 200), M.Wood, m)
	VK.text(board, sign, rgb(160, 40, 36), Enum.Font.Oswald)
	-- tyres and drums out the front
	for i = 0, 3 do cyl("Tyre", base * CFrame.new(w / 2 + 2.5, 0.6 + i * 1.1, fz + 2), 1.1, 3, VK.DARK, M.Rubber, m) end
	for i = 0, 2 do cyl("Drum", base * CFrame.new(-w / 2 - 2, 1.6, fz + 2 + i * 2.6), 3.2, 2.2, pick(rng, { rgb(40, 90, 150), rgb(160, 40, 36), rgb(60, 100, 60) }), M.CorrodedMetal, m) end
	VK.fixPlinths(m)
	return m, base, w, d
end

-- old petrol pumps and a small stone kiosk
function VK.petrol(parent, name, front, facing, rng, sign)
	local m = model(name, parent)
	local km, kbase = VK.shop(m, "Kiosk", front, facing, rng, sign, { w = 14, d = 10, h = 9, awning = false, paint = rgb(140, 40, 36) })
	for _, c in ipairs(km:GetChildren()) do if c.Name == "WindowFrame" or c.Name == "Window" or c.Name == "Bar" or c.Name == "Sill" then if c.Position.Y > kbase.Position.Y + 9 then c:Destroy() end end end
	local f = V(facing.X, 0, facing.Z).Unit
	local side = V(-f.Z, 0, f.X)
	for _, s in ipairs({ -5, 5 }) do
		local p = front + f * 12 + side * s
		local g = VK.ground(p.X, p.Z) or p.Y
		local cf = CFrame.lookAt(V(p.X, g, p.Z), V(p.X, g, p.Z) - f)
		P("PumpBase", V(3.4, 0.6, 3), cf * CFrame.new(0, 0.3, 0), rgb(150, 145, 136), M.Concrete, m)
		P("Pump", V(2.4, 6, 1.8), cf * CFrame.new(0, 3.6, 0), rgb(200, 60, 50), SM, m)
		disc("PumpTop", cf * CFrame.new(0, 7.4, 0), 0.8, 2.4, rgb(240, 236, 220), SM, m)
		P("Hose", V(0.3, 3, 0.3), cf * CFrame.new(1.4, 3, 0), VK.DARK, M.Rubber, m)
	end
	return m
end

---------------------------------------------------------------- street bits
function VK.lamp(parent, pos, facing)
	local m = model("VillageLamp", parent)
	local g = VK.ground(pos.X, pos.Z) or pos.Y
	local cf = CFrame.lookAt(V(pos.X, g, pos.Z), V(pos.X, g, pos.Z) + (facing or V(0, 0, -1)))
	cyl("LampBase", cf * CFrame.new(0, 0.6, 0), 1.2, 1.2, VK.DARK, M.Metal, m)
	cyl("LampPost", cf * CFrame.new(0, 5.5, 0), 11, 0.5, VK.DARK, M.Metal, m)
	P("LampArm", V(0.3, 0.3, 2.6), cf * CFrame.new(0, 10.8, -1.1), VK.DARK, M.Metal, m)
	P("Lantern", V(1.6, 2, 1.6), cf * CFrame.new(0, 9.8, -2.2), VK.DARK, M.Metal, m, { ghost = true })
	local glow = P("Glow", V(1.2, 1.4, 1.2), cf * CFrame.new(0, 9.7, -2.2), rgb(255, 205, 140), M.Neon, m, { ghost = true })
	local pl = Instance.new("PointLight"); pl.Range = 24; pl.Brightness = 1.1; pl.Color = rgb(255, 205, 140); pl.Shadows = false; pl.Parent = glow
	return m
end

function VK.stoneCross(parent, pos)
	local m = model("StoneCross", parent)
	local g = VK.ground(pos.X, pos.Z) or pos.Y
	local c = rgb(160, 154, 142)
	P("Step1", V(7, 1, 7), CFrame.new(pos.X, g + 0.2, pos.Z), shade(c, 0.85), M.Slate, m)
	P("Step2", V(5, 1, 5), CFrame.new(pos.X, g + 1.2, pos.Z), shade(c, 0.9), M.Slate, m)
	P("Shaft", V(1.4, 9, 1.4), CFrame.new(pos.X, g + 6.2, pos.Z), c, M.Limestone, m)
	P("Arm", V(4.2, 1.2, 1.2), CFrame.new(pos.X, g + 8.8, pos.Z), c, M.Limestone, m)
	return m
end

function VK.gritBin(parent, cf)
	local m = model("GritBin", parent)
	P("Bin", V(3.4, 2.4, 2.4), cf * CFrame.new(0, 1.2, 0), rgb(220, 180, 30), SM, m)
	P("Lid", V(3.6, 0.4, 2.6), cf * CFrame.new(0, 2.5, 0) * CFrame.Angles(math.rad(-6), 0, 0), rgb(200, 160, 25), SM, m)
	return m
end

function VK.bins(parent, cf)
	local m = model("RecyclingBins", parent)
	for i, c in ipairs({ rgb(40, 110, 60), rgb(40, 70, 140), rgb(110, 80, 50) }) do
		P("Bin", V(3, 4, 3), cf * CFrame.new((i - 2) * 3.4, 2, 0), c, SM, m)
		P("BinLid", V(3.2, 0.4, 3.2), cf * CFrame.new((i - 2) * 3.4, 4.2, 0), shade(c, 0.8), SM, m)
	end
	return m
end

function VK.board(parent, cf, text, h)
	local m = model("NoticeBoard", parent)
	for _, x in { -2, 2 } do P("Post", V(0.4, h or 6, 0.4), cf * CFrame.new(x, (h or 6) / 2, 0), rgb(96, 70, 48), M.Wood, m) end
	local b = P("Board", V(4.8, 3, 0.4), cf * CFrame.new(0, (h or 6) - 1.6, 0), rgb(40, 54, 70), M.Wood, m)
	VK.text(b, text, rgb(232, 222, 196))
	return m
end

-- a "30" speed sign (round, red ring) on a post
function VK.sign30(parent, pos, facing)
	local m = model("Sign30", parent)
	local g = VK.ground(pos.X, pos.Z) or pos.Y
	local cf = CFrame.lookAt(V(pos.X, g, pos.Z), V(pos.X, g, pos.Z) + V(facing.X, 0, facing.Z))
	cyl("Post", cf * CFrame.new(0, 3.5, 0), 7, 0.35, rgb(140, 140, 140), M.Metal, m)
	disc("Ring", cf * CFrame.new(0, 7.6, -0.2), 0.2, 3.2, rgb(200, 30, 36), SM, m)
	disc("Face", cf * CFrame.new(0, 7.6, -0.32), 0.08, 2.5, rgb(250, 250, 248), SM, m)
	local plate = P("Plate", V(2.2, 2.2, 0.05), cf * CFrame.new(0, 7.6, -0.4), rgb(250, 250, 248), SM, m, { t = 1 })
	VK.text(plate, "30", rgb(20, 20, 20), Enum.Font.GothamBlack)
	return m
end

-- "Welcome to <name>" village sign (two short lines, as the text rules want)
function VK.welcome(parent, pos, facing, name)
	local m = model("WelcomeSign", parent)
	local g = VK.ground(pos.X, pos.Z) or pos.Y
	local cf = CFrame.lookAt(V(pos.X, g, pos.Z), V(pos.X, g, pos.Z) + V(facing.X, 0, facing.Z))
	for _, x in { -3.2, 3.2 } do P("Post", V(0.5, 7, 0.5), cf * CFrame.new(x, 3.5, 0), rgb(96, 70, 48), M.Wood, m) end
	local b = P("Board", V(8, 3.6, 0.4), cf * CFrame.new(0, 5.4, -0.3), rgb(40, 70, 52), M.Wood, m)
	VK.text(b, "Welcome to " .. name .. "\nPlease drive carefully", rgb(236, 228, 204))
	return m
end

-- cattle grid: steel bars across the road (look only, cars drive straight over)
function VK.cattleGrid(parent, pos, along, width)
	local m = model("CattleGrid", parent)
	local g = VK.ground(pos.X, pos.Z) or pos.Y
	local cf = CFrame.lookAt(V(pos.X, g, pos.Z), V(pos.X, g, pos.Z) + V(along.X, 0, along.Z))
	P("Pit", V(width, 0.1, 6), cf * CFrame.new(0, 0.06, 0), rgb(26, 26, 28), SM, m, { ghost = true })
	for z = -2.6, 2.6, 0.65 do P("Bar", V(width, 0.18, 0.3), cf * CFrame.new(0, 0.14, z), rgb(110, 112, 112), M.Metal, m, { ghost = true }) end
	for _, x in { -width / 2 - 0.6, width / 2 + 0.6 } do P("GridWall", V(1.2, 2.4, 7), cf * CFrame.new(x, 1, 0), rgb(150, 145, 136), M.Concrete, m) end
	return m
end

function VK.sheep(parent, pos, rng)
	local m = model("Sheep", parent)
	local g = VK.ground(pos.X, pos.Z) or pos.Y
	local yaw = rng:NextNumber(0, 2 * math.pi)
	local cf = CFrame.new(pos.X, g, pos.Z) * CFrame.Angles(0, yaw, 0)
	local wool = pick(rng, { rgb(236, 232, 220), rgb(222, 216, 200), rgb(210, 204, 190) })
	P("Body", V(2.6, 2.2, 4), cf * CFrame.new(0, 2.4, 0), wool, M.Fabric, m)
	P("Head", V(1.2, 1.4, 1.6), cf * CFrame.new(0, 3.1, -2.5), rgb(40, 38, 36), SM, m)
	for _, x in { -0.8, 0.8 } do for _, z in { -1.4, 1.4 } do P("Leg", V(0.4, 1.4, 0.4), cf * CFrame.new(x, 0.7, z), rgb(40, 38, 36), SM, m) end end
	return m
end

function VK.hayBale(parent, pos, rng)
	local g = VK.ground(pos.X, pos.Z) or pos.Y
	return rod("HayBale", CFrame.new(pos.X, g + 2, pos.Z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), 4, 4.2, rgb(214, 186, 110), M.Grass, parent)
end

function VK.stile(parent, cf)
	local m = model("Stile", parent)
	for _, z in { -1, 1 } do P("Step", V(3, 0.4, 1), cf * CFrame.new(0, 1.2 + (z + 1) * 0.6, z * 1.2), rgb(120, 96, 66), M.Wood, m) end
	P("StilePost", V(0.4, 4, 0.4), cf * CFrame.new(1.6, 2, 0), rgb(120, 96, 66), M.Wood, m)
	return m
end

function VK.gate(parent, cf)
	local m = model("FieldGate", parent)
	local col = rgb(150, 140, 120)
	for _, x in { -5, 5 } do P("GatePost", V(0.8, 5, 0.8), cf * CFrame.new(x, 2.2, 0), rgb(110, 84, 58), M.Wood, m) end
	for i = 0, 4 do P("GateBar", V(9.4, 0.3, 0.2), cf * CFrame.new(0, 0.9 + i * 0.75, 0), col, M.Wood, m) end
	return m
end

function VK.footpathSign(parent, pos, facing)
	local m = model("FootpathSign", parent)
	local g = VK.ground(pos.X, pos.Z) or pos.Y
	local cf = CFrame.lookAt(V(pos.X, g, pos.Z), V(pos.X, g, pos.Z) + V(facing.X, 0, facing.Z))
	P("Post", V(0.5, 6, 0.5), cf * CFrame.new(0, 3, 0), rgb(120, 96, 66), M.Wood, m)
	local arm = P("Arm", V(0.3, 1, 3.6), cf * CFrame.new(0, 5.2, -1.6), rgb(120, 96, 66), M.Wood, m)
	VK.text(arm, "Footpath", rgb(240, 236, 220), nil, Enum.NormalId.Left)
	VK.text(arm, "Footpath", rgb(240, 236, 220), nil, Enum.NormalId.Right)
	return m
end

return VK
