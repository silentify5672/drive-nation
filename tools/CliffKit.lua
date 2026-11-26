-- CliffKit: buildings on the Summit cone that stick out of the cliffs, each reached by its own tunnel
-- (round 27, creator 05:43: "more buildings extending out from the tunnels, different tunnels").
-- Use: CK.buildAll(MR) after the MountainRoads tool is loaded (MR.roads.SummitRoad.S must exist).
local CK = {}
local V = Vector3.new
local M = Enum.Material
local T = workspace.Terrain
CK.PEAK = V(-298, 0, 8647)

-- spur tunnels: start sample on SummitRoad, bend point M, face point F (floor height), outward dir
CK.SPOTS = {
	Skywalk = { i = 904, M = V(-226.4, 550.8, 8523.5), F = V(-319.8, 565.0, 8398.3), dir = V(-0.0872, 0, -0.9962), back = 16, title = "Skywalk" },
	Rescue = { i = 1246, M = V(-167.1, 639.9, 8660.3), F = V(-180.3, 625.0, 8850.8), dir = V(0.5000, 0, 0.8660), back = 10, title = "Mountain Rescue" },
	Cafe = { i = 1315, M = V(-201.5, 686.3, 8654.8), F = V(-137.8, 694.0, 8554.5), dir = V(0.8660, 0, -0.5000), back = 22, title = "Eagle's Nest Café" },
	Pods = { i = 1183, M = V(-421.0, 641.0, 8642.3), F = V(-461.4, 650.0, 8784.1), dir = V(-0.7660, 0, 0.6428), back = 10, title = "Cliff Pods" },
	Observatory = { i = 1636, M = V(-321.9, 795.1, 8650.5), F = V(-312.9, 800.0, 8731.4), dir = V(-0.1736, 0, 0.9848), back = 18, title = "Observatory" },
	Hotel = { i = 1123, M = V(-352.9, 599.7, 8649.3), F = V(-538.3, 590.0, 8559.5), dir = V(-0.9397, 0, -0.3420), back = 22, title = "Cliff Hotel" },
}
CK.MINE = { i = 760, len = 150 }

-- Gorse Fell spots (round 28, creator 06:08: buildings like the Summit ones on the other mountains too)
local GPK = V(-602, 0, 5796)
CK.GORSE_PEAK = GPK
for k, v in pairs({
	Climbing = { i = 1111, M = V(-695.3, 568.9, 5906.5), F = V(-602.0, 585.0, 6028.6), dir = V(0.0000, 0, 1.0000), back = 12, title = "Climbing Centre" },
	Spa = { i = 1033, M = V(-549.3, 543.2, 5924.7), F = V(-336.8, 560.0, 5949.1), dir = V(0.8660, 0, 0.5000), back = 14, title = "Fell Spa" },
	Cube = { i = 1474, M = V(-644.4, 685.5, 5812.7), F = V(-693.2, 695.0, 5954.0), dir = V(-0.5000, 0, 0.8660), back = 8, title = "Glass Cube" },
	Bunker = { i = 742, M = V(-668.5, 448.6, 5654.4), F = V(-902.4, 470.0, 5622.5), dir = V(-0.8660, 0, -0.5000), back = 20, title = "Old Bunker" },
	Diner = { i = 1375, M = V(-526.9, 643.6, 5797.6), F = V(-510.9, 645.0, 5638.1), dir = V(0.5000, 0, -0.8660), back = 18, title = "Fell Diner" },
}) do v.road = "GorseFellRoad"; v.folder = "GorseSpots"; v.peak = GPK; CK.SPOTS[k] = v end
CK.ICE = { road = "GorseFellRoad", i = 1250, len = 120, peak = GPK }

-- South Pike spots (round 28): the new SouthPikeRoad spiral
local SPK = V(1200, 0, 8100)
CK.PIKE_PEAK = SPK
for k, v in pairs({
	Lodge = { i = 1459, M = V(1114.0, 697.0, 8091.5), F = V(1024.3, 705.0, 8201.4), dir = V(-0.8660, 0, 0.5000), back = 16, title = "Waterfall Lodge" },
	Fondue = { i = 1147, M = V(1148.3, 598.7, 7943.8), F = V(972.2, 615.0, 7968.5), dir = V(-0.8660, 0, -0.5000), back = 14, title = "Fondue Hut" },
	Tower = { i = 1291, M = V(1317.9, 643.3, 8161.2), F = V(1413.8, 655.0, 8100.0), dir = V(1.0000, 0, 0.0000), back = 10, title = "Fire Lookout" },
	Glider = { i = 1216, M = V(1247.8, 623.1, 8045.0), F = V(1200.0, 640.0, 7835.1), dir = V(0, 0, -1.0000), back = 8, title = "Glider Club" },
	Museum = { i = 922, M = V(1179.7, 525.4, 8322.4), F = V(1377.5, 545.0, 8407.5), dir = V(0.5000, 0, 0.8660), back = 22, title = "Motor Museum" },
}) do v.road = "SouthPikeRoad"; v.folder = "PikeSpots"; v.peak = SPK; CK.SPOTS[k] = v end
CK.CRYSTAL = { road = "SouthPikeRoad", i = 573, len = 130, peak = SPK }

-- colours
local C = {
	stone = Color3.fromRGB(128, 124, 116), dark = Color3.fromRGB(45, 45, 50), steel = Color3.fromRGB(70, 74, 80),
	glass = Color3.fromRGB(170, 210, 230), wood = Color3.fromRGB(120, 84, 54), lightwood = Color3.fromRGB(176, 136, 92),
	white = Color3.fromRGB(232, 230, 224), red = Color3.fromRGB(190, 40, 36), conc = Color3.fromRGB(160, 158, 152),
	warm = Color3.fromRGB(255, 214, 160), slate = Color3.fromRGB(70, 72, 78), orange = Color3.fromRGB(235, 120, 40),
}
CK.C = C

function CK.P(name, size, cf, color, mat, parent, o)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = mat; p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if o then
		if o.t then p.Transparency = o.t end
		if o.shape then p.Shape = o.shape end
		if o.nc then p.CanCollide = false; p.CanTouch = false; p.CanQuery = false end
		if o.ns then p.CastShadow = false end
	end
	p.Parent = parent
	return p
end
local P = CK.P
local function glassO() return { t = 0.55 } end

function CK.rod(name, a, b, th, color, mat, parent)
	local len = (b - a).Magnitude
	return P(name, V(th, th, len), CFrame.lookAt((a + b) / 2, b), color, mat, parent)
end

function CK.light(part, range, bright)
	local l = Instance.new("PointLight"); l.Range = range or 16; l.Brightness = bright or 1; l.Color = C.warm; l.Shadows = false; l.Parent = part
	return l
end

function CK.sign(part, text, face, color, txtColor)
	local g = Instance.new("SurfaceGui"); g.Face = face or Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 40; g.Parent = part
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1
	t.TextColor3 = txtColor or Color3.new(1, 1, 1); t.Font = Enum.Font.GothamBold; t.TextScaled = true; t.Text = text; t.Parent = g
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0.05, 0); pad.PaddingRight = UDim.new(0.05, 0)
	pad.PaddingTop = UDim.new(0.12, 0); pad.PaddingBottom = UDim.new(0.12, 0); pad.Parent = t
	return g
end

-- local frame: x right, y up, z outward from the cliff
function CK.frame(F, dir) return CFrame.lookAt(F, F + dir) end
local function L(cf, x, y, z) return cf * CFrame.new(x, y, -z) end
CK.L = L

-- carve a box of air in the local frame (x0..x1, y0..y1, z0..z1)
function CK.air(cf, x0, x1, y0, y1, z0, z1)
	-- rock left just under a floor draws its surface ~2 higher and pokes through: always clear to 3 below
	if y0 > -3 and y0 <= 0 then y0 = -3 end
	T:FillBlock(L(cf, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), V(x1 - x0, y1 - y0, z1 - z0), M.Air)
end
-- terrain floor whose surface sits at local y = 0 (terrain draws ~2 above the block top)
function CK.tfloor(cf, x0, x1, z0, z1, mat)
	T:FillBlock(L(cf, (x0 + x1) / 2, -5, (z0 + z1) / 2), V(x1 - x0, 6, z1 - z0), mat)
end

function CK.folder(name)
	name = name or "SummitSpots"
	local f = workspace.Roads.Mountains:FindFirstChild(name)
	if not f then f = Instance.new("Folder"); f.Name = name; f.Parent = workspace.Roads.Mountains end
	return f
end

local function bez(Pp, Mm, E, t) return Pp * (1 - t) ^ 2 + Mm * 2 * (1 - t) * t + E * t * t end

-- remove road wall pieces across a spur mouth (Pp = road centre, tan = road direction, n = into the spur).
-- Note: MR.buildWalls on that road puts them back, so run the spot builders (or this) again after it.
-- a name board on two posts at the road edge, beside a spur mouth (portals in shallow slopes get half buried)
function CK.roadSign(MR, roadName, Pp, tan, n, text, parent)
	local old = parent:FindFirstChild("RoadSign") if old then old:Destroy() end
	local m = Instance.new("Model"); m.Name = "RoadSign"; m.Parent = parent
	local hw = (MR.roads[roadName].width or 20) / 2
	local base = Pp + n * (hw + 3) + tan * 15
	local cf = CFrame.lookAt(base, base - n)
	for _, x in ipairs({ -3.6, 3.6 }) do P("Post", V(0.5, 7, 0.5), cf * CFrame.new(x, 3.5, 0), C.steel, M.Metal, m) end
	local b = P("Board", V(9, 2.6, 0.3), cf * CFrame.new(0, 6, -0.3), Color3.fromRGB(30, 80, 60), M.SmoothPlastic, m)
	CK.sign(b, text .. "  >", Enum.NormalId.Front)
	return m
end

function CK.clearWalls(MR, roadName, Pp, tan, n)
	local wm = MR.roads[roadName].model and MR.roads[roadName].model:FindFirstChild("Walls")
	if not wm then return 0 end
	local k = 0
	for _, p in ipairs(wm:GetDescendants()) do
		if p:IsA("BasePart") then
			local d = p.Position - Pp
			local along, across = d:Dot(tan), d:Dot(n)
			if math.abs(along) < 15 and across > 0 and across < 22 and math.abs(d.Y) < 10 then p:Destroy(); k += 1 end
		end
	end
	return k
end

-- build a tunnel from SummitRoad sample i through bend Mm to E (floor heights interpolate); carved with MR.carveTunnels
function CK.tunnel(MR, name, pts, width, model)
	-- pts: dense list of Vector3 (x, y, z) along the centre line
	local S, dist = {}, 0
	local acc, lastP = 0, pts[1]
	local cum = { 0 }
	for k = 2, #pts do cum[k] = cum[k - 1] + (V(pts[k].X, 0, pts[k].Z) - V(pts[k - 1].X, 0, pts[k - 1].Z)).Magnitude end
	local total = cum[#pts]
	local k = 1
	for d = 0, total, 2 do
		while k < #pts - 1 and cum[k + 1] < d do k += 1 end
		local f = (d - cum[k]) / math.max(1e-6, cum[k + 1] - cum[k])
		local p = pts[k]:Lerp(pts[k + 1], f)
		S[#S + 1] = { pos = V(p.X, 0, p.Z), y = p.Y, dist = d, tunnel = true }
	end
	for j = 1, #S do
		local a, b = S[math.max(1, j - 1)], S[math.min(#S, j + 1)]
		local t = V(b.pos.X - a.pos.X, 0, b.pos.Z - a.pos.Z)
		S[j].tan = t.Magnitude > 1e-4 and t.Unit or V(0, 0, 1)
	end
	MR.roads[name] = { S = S, width = width, model = model, name = name }
	MR.carveTunnels(name)
	MR.roads[name] = nil
	-- only the road-side portal: the far one would sit inside the garage (and can poke out of a shallow slope)
	local tun = model:FindFirstChild("Tunnels")
	if tun then
		local ps = {}
		for _, c in ipairs(tun:GetChildren()) do if c.Name == "Portal" then ps[#ps + 1] = c end end
		for k = 2, #ps do ps[k]:Destroy() end
	end
	return S
end

-- spur for one cliff spot; returns the local frame at the face and the model
function CK.spur(MR, key)
	local sp = CK.SPOTS[key]
	local RS = MR.roads[sp.road or "SummitRoad"].S
	local PK = sp.peak or CK.PEAK
	local s0 = RS[sp.i]
	local Pp = V(s0.pos.X, s0.y, s0.pos.Z)
	local F = sp.F
	local E = F - sp.dir * (sp.back + 14)
	-- leave the road square-on (straight into the rock for 28 studs), then bend round to the building
	local tan = V(s0.tan.X, 0, s0.tan.Z).Unit
	local n = V(-tan.Z, 0, tan.X)
	local toPk = V(PK.X - Pp.X, 0, PK.Z - Pp.Z)
	if n:Dot(toPk) < 0 then n = -n end
	local P1 = Pp + n * 28
	local pts = {}
	for j = 0, 13 do pts[#pts + 1] = Pp + n * (j * 2) end
	for j = 1, 120 do
		local t = j / 120
		local q = bez(P1, sp.M, E, t)
		pts[#pts + 1] = q
	end
	-- the road's stone wall must open where the spur leaves (creator 06:26: "the road does not connect")
	CK.clearWalls(MR, sp.road or "SummitRoad", Pp, tan, n)
	local f0 = CK.folder(sp.folder)
	local holder = f0:FindFirstChild(key) -- (rebuilt below; the sign goes in after)
	CK._pendingSign = { MR, sp.road or "SummitRoad", Pp, tan, n, sp.title }
	-- a clean square mouth by the road
	local mcf = CFrame.lookAt(Pp + n * 14, Pp + n * 15)
	T:FillBlock(mcf * CFrame.new(0, 9, 0), V(24, 22, 22), M.Air)
	T:FillBlock(mcf * CFrame.new(0, -5, 0), V(24, 6, 22), M.Asphalt)
	-- even grade along the whole spur
	local cum = { 0 }
	for j = 2, #pts do cum[j] = cum[j - 1] + (V(pts[j].X, 0, pts[j].Z) - V(pts[j - 1].X, 0, pts[j - 1].Z)).Magnitude end
	for j = 1, #pts do pts[j] = V(pts[j].X, Pp.Y + (F.Y - Pp.Y) * cum[j] / cum[#pts], pts[j].Z) end
	local f = CK.folder(sp.folder)
	local old = f:FindFirstChild(key) if old then old:Destroy() end
	local m = Instance.new("Model"); m.Name = key; m.Parent = f
	local tm = Instance.new("Model"); tm.Name = "Tunnel"; tm.Parent = m
	CK.tunnel(MR, "Spur_" .. key, pts, 14, tm)
	-- name board over the road-side portal
	if CK._pendingSign then local a = CK._pendingSign; CK.roadSign(a[1], a[2], a[3], a[4], a[5], a[6], m); CK._pendingSign = nil end
	local tun = tm:FindFirstChild("Tunnels")
	local portal = tun and tun:FindFirstChild("Portal")
	if portal then
		local lin = portal:FindFirstChild("Lintel")
		-- (name is on the road-side board now; a lintel in a shallow slope is half buried and showed stray letters)
	end
	return CK.frame(F, sp.dir), m
end

-- garage cave behind a building (local z from -(back+28) to -back)
function CK.garage(cf, back, m, title, w)
	w = w or 34
	CK.air(cf, -w / 2, w / 2, 0, 20, -(back + 30), -back)
	CK.tfloor(cf, -w / 2, w / 2, -(back + 30), -back, M.Asphalt)
	-- where the slope above is thin, give the cave a rock roof (a small mound outside rather than a hole)
	local rpR = RaycastParams.new(); rpR.FilterType = Enum.RaycastFilterType.Include; rpR.FilterDescendantsInstances = { T }; rpR.IgnoreWater = true
	for x = -w / 2, w / 2, 4 do
		for z = -(back + 30), -back - 4, 4 do
			local p = L(cf, x, 0, z).Position
			local h = workspace:Raycast(p + V(0, 500, 0), V(0, -495, 0), rpR)
			local top = h and (h.Position.Y - p.Y) or 0
			if top < 25 then T:FillBlock(L(cf, x, 23, z), V(5, 6, 5), M.Rock) end
		end
	end
	local g = Instance.new("Model"); g.Name = "Garage"; g.Parent = m
	for x = -w / 2 + 6, w / 2 - 6, 7 do
		if math.abs(x) > 5 then P("BayLine", V(0.3, 0.05, 9), L(cf, x, 0.03, -(back + 6)), C.white, M.SmoothPlastic, g, { nc = true }) end
	end
	for _, x in ipairs({ -w / 4, w / 4 }) do
		local lp = P("Lamp", V(4, 0.4, 1.2), L(cf, x, 12, -(back + 14)), C.warm, M.Neon, g, { nc = true, ns = true })
		CK.light(lp, 28, 1.3)
	end
	local b = P("Board", V(10, 2.4, 0.3), L(cf, 0, 9.5, -back - 0.4), C.slate, M.SmoothPlastic, g)
	CK.sign(b, title, Enum.NormalId.Back)
	return g
end

-- back wall of a building (at z = -back) with a door gap in the middle
function CK.backWall(cf, back, w, h, y0, m, color, mat)
	local side = (w - 6) / 2
	P("BackWall", V(side, h, 1), L(cf, -(3 + side / 2), y0 + h / 2, -back), color, mat, m)
	P("BackWall", V(side, h, 1), L(cf, (3 + side / 2), y0 + h / 2, -back), color, mat, m)
	if h > 8 then P("DoorHead", V(6, h - 8, 1), L(cf, 0, y0 + 8 + (h - 8) / 2, -back), color, mat, m) end
end

function CK.table(cf, x, z, m)
	P("TableTop", V(3.4, 0.3, 3.4), L(cf, x, 3, z), C.lightwood, M.Wood, m)
	P("TableLeg", V(0.5, 3, 0.5), L(cf, x, 1.5, z), C.dark, M.Metal, m)
	for _, s in ipairs({ -1, 1 }) do
		P("Seat", V(1.8, 0.3, 1.8), L(cf, x + s * 2.7, 1.9, z), C.wood, M.Wood, m)
		P("SeatLeg", V(0.4, 1.9, 0.4), L(cf, x + s * 2.7, 0.95, z), C.dark, M.Metal, m)
		P("SeatBack", V(0.3, 2.2, 1.8), L(cf, x + s * 3.5, 3, z), C.wood, M.Wood, m)
	end
end

-- glass railing from local (x0,z0) to (x1,z1) at floor height y
function CK.rail(cf, x0, z0, x1, z1, y, m)
	local a, b = L(cf, x0, y, z0).Position, L(cf, x1, y, z1).Position
	local len = (b - a).Magnitude
	local mid = (a + b) / 2
	local look = CFrame.lookAt(mid, b)
	P("RailGlass", V(0.25, 2.8, len), look * CFrame.new(0, 1.5, 0), C.glass, M.Glass, m, glassO())
	P("Handrail", V(0.4, 0.3, len + 0.3), look * CFrame.new(0, 3.05, 0), C.steel, M.Metal, m)
end

----------------------------------------------------------------
-- 1. Eagle's Nest Café
function CK.cafe(MR)
	local sp = CK.SPOTS.Cafe
	local cf, m = CK.spur(MR, "Cafe")
	local back, W, D, H = sp.back, 30, 16, 11
	CK.air(cf, -17, 17, -1, H + 4, -back, D + 9)
	CK.garage(cf, back, m, "Eagle's Nest Café")
	local b = Instance.new("Model"); b.Name = "EaglesNestCafe"; b.Parent = m
	P("Floor", V(W, 1.2, back + D), L(cf, 0, -0.6, (D - back) / 2), C.lightwood, M.WoodPlanks, b)
	P("Deck", V(W - 2, 1, 6), L(cf, 0, -0.5, D + 3), C.wood, M.WoodPlanks, b)
	P("UnderBeam", V(W, 1.6, 1.6), L(cf, 0, -1.8, D), C.steel, M.Metal, b)
	P("GlassFront", V(W, H - 0.5, 0.4), L(cf, 0, H / 2, D), C.glass, M.Glass, b, glassO())
	for _, sx in ipairs({ -1, 1 }) do
		P("GlassSide", V(0.4, H - 0.5, D), L(cf, sx * W / 2, H / 2, D / 2), C.glass, M.Glass, b, glassO())
		P("StoneWall", V(1, H, back), L(cf, sx * W / 2, H / 2, -back / 2), C.stone, M.Slate, b)
		P("Corner", V(0.8, H, 0.8), L(cf, sx * W / 2, H / 2, D), C.steel, M.Metal, b)
	end
	for x = -W / 2 + 5, W / 2 - 5, 5 do P("Mullion", V(0.4, H - 0.5, 0.6), L(cf, x, H / 2, D), C.steel, M.Metal, b) end
	CK.backWall(cf, back, W, H, 0, b, C.stone, M.Slate)
	P("Roof", V(W + 3, 1, back + D + 4), L(cf, 0, H + 0.5, (D + 4 - back) / 2), C.slate, M.Slate, b)
	local sg = P("Sign", V(18, 2.6, 0.4), L(cf, 0, H + 2.4, D + 1.5), C.dark, M.SmoothPlastic, b)
	CK.sign(sg, "Eagle's Nest Café", Enum.NormalId.Front, nil, Color3.fromRGB(255, 225, 170))
	CK.rail(cf, -W / 2 + 1, D + 6, W / 2 - 1, D + 6, 0, b)
	CK.rail(cf, -W / 2 + 1, D, -W / 2 + 1, D + 6, 0, b)
	CK.rail(cf, W / 2 - 1, D, W / 2 - 1, D + 6, 0, b)
	for _, x in ipairs({ -12, -4, 4, 12 }) do
		CK.rod("Strut", L(cf, x, -2, D + 4).Position, L(cf, x, -26, -2).Position, 1.2, C.steel, M.Metal, b)
	end
	-- inside
	-- counter off to one side so the door from the garage stays clear
	P("Counter", V(10, 3.6, 2.6), L(cf, -9, 1.8, -back + 5), C.wood, M.Wood, b)
	P("CounterTop", V(10.4, 0.3, 3), L(cf, -9, 3.75, -back + 5), C.stone, M.Marble, b)
	P("CoffeeMachine", V(2.4, 2, 1.6), L(cf, -11, 4.9, -back + 5), C.steel, M.Metal, b)
	for _, t in ipairs({ { -9, 3 }, { 9, 3 }, { -9, 11 }, { 0, 12 }, { 9, 11 }, { 8, -8 } }) do CK.table(cf, t[1], t[2], b) end
	for _, t in ipairs({ { -8, 4 }, { 8, 4 }, { 0, 11 }, { 0, -10 } }) do
		local lp = P("Pendant", V(1.4, 0.8, 1.4), L(cf, t[1], H - 2.2, t[2]), C.warm, M.Neon, b, { nc = true })
		P("Cord", V(0.15, 1.8, 0.15), L(cf, t[1], H - 0.9, t[2]), C.dark, M.Metal, b, { nc = true })
		CK.light(lp, 18, 0.9)
	end
	return m
end

----------------------------------------------------------------
-- 2. Cliff Hotel (3 floors, lobby at the tunnel level, two floors of rooms below)
function CK.hotel(MR)
	local sp = CK.SPOTS.Hotel
	local cf, m = CK.spur(MR, "Hotel")
	local back, W, D, FH = sp.back, 40, 14, 10
	CK.air(cf, -22, 22, -21, 14, -back, D + 7)
	CK.garage(cf, back, m, "Cliff Hotel")
	local b = Instance.new("Model"); b.Name = "CliffHotel"; b.Parent = m
	local render = Color3.fromRGB(226, 218, 200)
	for f = 0, 2 do
		local y0 = -f * FH
		P("Floor", V(W, 1, back + D), L(cf, 0, y0 - 0.5, (D - back) / 2), C.lightwood, M.WoodPlanks, b)
		P("Balcony", V(W - 4, 0.8, 4), L(cf, 0, y0 - 0.4, D + 2), C.conc, M.Concrete, b)
		CK.rail(cf, -W / 2 + 2, D + 4, W / 2 - 2, D + 4, y0, b)
		P("WallLow", V(W, 1.5, 0.8), L(cf, 0, y0 + 0.75, D), render, M.SmoothPlastic, b)
		P("Glass", V(W, 6.5, 0.4), L(cf, 0, y0 + 4.75, D), C.glass, M.Glass, b, glassO())
		P("WallHigh", V(W, 2, 0.8), L(cf, 0, y0 + 9, D), render, M.SmoothPlastic, b)
		for x = -W / 2 + 5, W / 2 - 5, 10 do P("Mullion", V(0.6, 6.5, 0.7), L(cf, x, y0 + 4.75, D), C.wood, M.Wood, b) end
		for _, sx in ipairs({ -1, 1 }) do P("SideWall", V(0.8, FH, back + D), L(cf, sx * W / 2, y0 + FH / 2, (D - back) / 2), render, M.SmoothPlastic, b) end
		if f == 0 then
			CK.backWall(cf, back, W, FH, y0, b, render, M.SmoothPlastic)
		else
			P("BackWall", V(W, FH, 1), L(cf, 0, y0 + FH / 2, -back), render, M.SmoothPlastic, b)
			-- rooms: walls between, a bed and a lamp in each
			for x = -10, 10, 10 do P("RoomWall", V(0.4, FH - 1, back + D - 6), L(cf, x, y0 + (FH - 1) / 2, (D - back + 6) / 2), render, M.SmoothPlastic, b) end
			for x = -15, 15, 10 do
				P("Bed", V(5, 1.6, 7), L(cf, x, y0 + 0.8, 2), C.white, M.Fabric, b)
				P("Headboard", V(5, 3, 0.5), L(cf, x, y0 + 1.5, -1.6), C.wood, M.Wood, b)
				P("Blanket", V(5.1, 0.3, 4.5), L(cf, x, y0 + 1.7, 3.5), Color3.fromRGB(140, 60, 60), M.Fabric, b)
				local lp = P("Lamp", V(1, 0.6, 1), L(cf, x, y0 + FH - 1.5, 0), C.warm, M.Neon, b, { nc = true })
				CK.light(lp, 12, 0.7)
			end
		end
	end
	P("Roof", V(W + 3, 1.2, back + D + 3), L(cf, 0, FH + 0.6, (D + 3 - back) / 2), C.slate, M.Slate, b)
	local sg = P("Sign", V(20, 3, 0.4), L(cf, 0, FH + 2.8, D + 1), C.dark, M.SmoothPlastic, b)
	CK.sign(sg, "Cliff Hotel", Enum.NormalId.Front, nil, Color3.fromRGB(255, 225, 170))
	-- lobby
	P("Desk", V(12, 3.6, 2.4), L(cf, -8, 1.8, -back + 6), C.wood, M.Wood, b)
	P("DeskTop", V(12.4, 0.3, 2.8), L(cf, -8, 3.75, -back + 6), C.stone, M.Marble, b)
	for _, x in ipairs({ -10, 10 }) do
		P("Sofa", V(8, 2, 3), L(cf, x, 1, 8), Color3.fromRGB(90, 70, 60), M.Fabric, b)
		P("SofaBack", V(8, 2.2, 0.8), L(cf, x, 2.6, 6.8), Color3.fromRGB(90, 70, 60), M.Fabric, b)
	end
	P("Rug", V(14, 0.1, 8), L(cf, 0, 0.05, 9), Color3.fromRGB(130, 40, 40), M.Fabric, b, { nc = true })
	for _, x in ipairs({ -12, 0, 12 }) do local lp = P("Lamp", V(1.6, 0.6, 1.6), L(cf, x, FH - 1.2, 2), C.warm, M.Neon, b, { nc = true }) CK.light(lp, 18, 1) end
	for _, x in ipairs({ -14, 0, 14 }) do
		CK.rod("Strut", L(cf, x, -21, D).Position, L(cf, x, -40, -3).Position, 1.6, C.steel, M.Metal, b)
	end
	return m
end

----------------------------------------------------------------
-- 3. Rescue ledge with a helipad
function CK.rescue(MR)
	local sp = CK.SPOTS.Rescue
	local cf, m = CK.spur(MR, "Rescue")
	local back, W, D = sp.back, 36, 30
	CK.air(cf, -19, 19, -1, 14, -back, D + 4)
	CK.garage(cf, back, m, "Mountain Rescue")
	local b = Instance.new("Model"); b.Name = "RescueLedge"; b.Parent = m
	P("Platform", V(W, 2, back + D), L(cf, 0, -1, (D - back) / 2), C.conc, M.Concrete, b)
	local pc = L(cf, 0, 0, D / 2 + 3)
	local up = CFrame.Angles(0, 0, math.rad(90))
	P("PadRing", V(0.12, 24, 24), pc * CFrame.new(0, 0.06, 0) * up, C.white, M.SmoothPlastic, b, { shape = Enum.PartType.Cylinder, nc = true })
	P("PadInner", V(0.14, 22, 22), pc * CFrame.new(0, 0.07, 0) * up, Color3.fromRGB(70, 74, 72), M.Concrete, b, { shape = Enum.PartType.Cylinder, nc = true })
	P("H_Left", V(1.4, 0.16, 9), L(cf, -3.5, 0.08, D / 2 + 3), C.white, M.SmoothPlastic, b, { nc = true })
	P("H_Right", V(1.4, 0.16, 9), L(cf, 3.5, 0.08, D / 2 + 3), C.white, M.SmoothPlastic, b, { nc = true })
	P("H_Mid", V(7, 0.16, 1.4), L(cf, 0, 0.08, D / 2 + 3), C.white, M.SmoothPlastic, b, { nc = true })
	-- edge lights and a low safety rail
	for _, e in ipairs({ { -W / 2 + 0.6, 0, -W / 2 + 0.6, D }, { -W / 2 + 0.6, D - 0.6, W / 2 - 0.6, D - 0.6 }, { W / 2 - 0.6, D, W / 2 - 0.6, 0 } }) do
		local a, c = Vector2.new(e[1], e[2]), Vector2.new(e[3], e[4])
		local n = math.floor((c - a).Magnitude / 6)
		for k = 0, n do
			local q = a:Lerp(c, k / n)
			local lp = P("EdgeLight", V(0.6, 0.4, 0.6), L(cf, q.X, 0.2, q.Y), Color3.fromRGB(255, 200, 60), M.Neon, b, { nc = true })
		end
		local a3, c3 = L(cf, e[1], 0, e[2]).Position, L(cf, e[3], 0, e[4]).Position
		local look = CFrame.lookAt((a3 + c3) / 2, c3)
		P("SafetyRail", V(0.3, 0.3, (c3 - a3).Magnitude), look * CFrame.new(0, 1.6, 0), C.orange, M.Metal, b)
		for k = 0, n do local q = a:Lerp(c, k / n) P("RailPost", V(0.3, 1.6, 0.3), L(cf, q.X, 0.8, q.Y), C.steel, M.Metal, b) end
	end
	-- hut
	local hx, hz = -11, -3
	P("Hut", V(12, 9, 11), L(cf, hx, 4.5, hz), C.red, M.SmoothPlastic, b)
	P("HutStripe", V(12.1, 1.2, 11.1), L(cf, hx, 6, hz), C.white, M.SmoothPlastic, b)
	P("HutRoof", V(13, 0.8, 12), L(cf, hx, 9.4, hz), C.slate, M.Metal, b)
	P("HutDoor", V(3.6, 7, 0.3), L(cf, hx + 2, 3.5, hz + 5.6), Color3.fromRGB(240, 240, 240), M.SmoothPlastic, b)
	P("HutWindow", V(4, 2.6, 0.3), L(cf, hx - 3, 5.2, hz + 5.6), C.glass, M.Glass, b, glassO())
	local hs = P("HutSign", V(10, 1.8, 0.3), L(cf, hx, 8, hz + 5.7), C.white, M.SmoothPlastic, b)
	CK.sign(hs, "Mountain Rescue", Enum.NormalId.Front, nil, C.red)
	-- windsock
	P("SockPole", V(0.4, 10, 0.4), L(cf, 15, 5, 3), C.steel, M.Metal, b)
	local sockCf = L(cf, 15, 9.4, 3) * CFrame.Angles(0, math.rad(60), 0)
	P("Sock", V(1.6, 1.6, 4.5), sockCf * CFrame.new(0, 0, -2.4), C.orange, M.Fabric, b)
	-- supports under the ledge
	for _, x in ipairs({ -14, -5, 5, 14 }) do
		CK.rod("Strut", L(cf, x, -2, D - 2).Position, L(cf, x, -30, -2).Position, 2.2, C.conc, M.Concrete, b)
	end
	return m
end

----------------------------------------------------------------
-- 4. Skywalk restaurant + glass walkway out over the drop
function CK.skywalk(MR)
	local sp = CK.SPOTS.Skywalk
	local cf, m = CK.spur(MR, "Skywalk")
	local back, W, D, H = sp.back, 26, 10, 10
	CK.air(cf, -15, 15, -1, H + 22, -back, D + 3)
	CK.air(cf, -10, 10, -1, 6, D, D + 62)
	CK.garage(cf, back, m, "Skywalk")
	local b = Instance.new("Model"); b.Name = "Skywalk"; b.Parent = m
	local timber = Color3.fromRGB(110, 76, 48)
	P("Floor", V(W, 1.2, back + D), L(cf, 0, -0.6, (D - back) / 2), C.lightwood, M.WoodPlanks, b)
	for _, sx in ipairs({ -1, 1 }) do P("SideWall", V(1, H, back + D), L(cf, sx * W / 2, H / 2, (D - back) / 2), timber, M.WoodPlanks, b) end
	CK.backWall(cf, back, W, H, 0, b, timber, M.WoodPlanks)
	-- front: glass either side of a door onto the walkway
	for _, sx in ipairs({ -1, 1 }) do
		P("GlassFront", V((W - 6) / 2, H - 1, 0.4), L(cf, sx * (3 + (W - 6) / 4), H / 2, D), C.glass, M.Glass, b, glassO())
	end
	P("DoorHead", V(6, 2, 0.8), L(cf, 0, H - 1, D), timber, M.WoodPlanks, b)
	P("Roof", V(W + 2, 1, back + D + 2), L(cf, 0, H + 0.5, (D + 2 - back) / 2), C.slate, M.Slate, b)
	local sg = P("Sign", V(14, 2.4, 0.4), L(cf, 0, H + 2.2, D + 0.6), C.dark, M.SmoothPlastic, b)
	CK.sign(sg, "Skywalk", Enum.NormalId.Front, nil, Color3.fromRGB(255, 225, 170))
	-- walkway
	local len = 44
	P("WalkGlass", V(6, 0.4, len), L(cf, 0, -0.2, D + len / 2), C.glass, M.Glass, b, { t = 0.45 })
	for _, sx in ipairs({ -1, 1 }) do
		P("WalkBeam", V(0.7, 1.2, len), L(cf, sx * 3.35, -0.6, D + len / 2), C.steel, M.Metal, b)
		CK.rail(cf, sx * 3.2, D, sx * 3.2, D + len, 0, b)
	end
	-- round platform at the end
	local endZ = D + len + 7
	local pc = L(cf, 0, -0.3, endZ)
	P("EndDeck", V(0.6, 16, 16), pc * CFrame.Angles(0, 0, math.rad(90)), C.steel, M.DiamondPlate, b, { shape = Enum.PartType.Cylinder })
	for k = 0, 11 do
		local a0, a1 = math.rad(k * 30), math.rad(k * 30 + 30)
		if not (k == 5 or k == 6) then -- gap where the walkway joins (towards the cliff)
			local x0, z0 = math.sin(a0) * 7.6, endZ + math.cos(a0) * 7.6
			local x1, z1 = math.sin(a1) * 7.6, endZ + math.cos(a1) * 7.6
			CK.rail(cf, x0, z0, x1, z1, 0, b)
		end
	end
	-- cable stays from a mast on the roof
	local top = L(cf, 0, H + 20, D - 1).Position
	CK.rod("Mast", L(cf, 0, H + 1, D - 1).Position, top, 1.2, C.steel, M.Metal, b)
	for _, z in ipairs({ D + 18, D + 34, endZ }) do
		for _, sx in ipairs({ -1, 1 }) do CK.rod("Cable", top, L(cf, sx * 3.35, 0, z).Position, 0.25, C.dark, M.Metal, b) end
	end
	for _, sx in ipairs({ -1, 1 }) do CK.rod("BackStay", top, L(cf, sx * 10, H + 1, -back + 2).Position, 0.3, C.dark, M.Metal, b) end
	-- tables inside
	for _, t in ipairs({ { -7, 4 }, { 7, 4 }, { -7, -6 }, { 7, -6 } }) do CK.table(cf, t[1], t[2], b) end
	P("Bar", V(9, 3.6, 2.4), L(cf, 7.5, 1.8, -back + 4), C.wood, M.Wood, b)
	for _, x in ipairs({ -6, 6 }) do local lp = P("Lamp", V(1.4, 0.6, 1.4), L(cf, x, H - 1.3, 0), C.warm, M.Neon, b, { nc = true }) CK.light(lp, 18, 1) end
	return m
end

----------------------------------------------------------------
-- 5. Cliff pods: three little cabins on a walkway along the face
function CK.pods(MR)
	local sp = CK.SPOTS.Pods
	local cf, m = CK.spur(MR, "Pods")
	local back = sp.back
	CK.air(cf, -36, 36, -1, 11, -back, 16)
	CK.air(cf, -6, 6, -1, 11, -back - 2, 2)
	CK.garage(cf, back, m, "Cliff Pods")
	local b = Instance.new("Model"); b.Name = "CliffPods"; b.Parent = m
	P("Landing", V(12, 1, back + 2), L(cf, 0, -0.5, (2 - back) / 2), C.steel, M.DiamondPlate, b)
	P("Walkway", V(70, 0.6, 3.4), L(cf, 0, -0.3, 3.4), C.steel, M.DiamondPlate, b)
	for x = -34, 34, 6 do CK.rod("Bracket", L(cf, x, -0.6, 5).Position, L(cf, x, -6, 0).Position, 0.5, C.steel, M.Metal, b) end
	local podX = { -24, 0, 24 }
	-- front rail between the pods
	local segs = { { -35, -29 }, { -19, -5 }, { 5, 19 }, { 29, 35 } }
	for _, s in ipairs(segs) do CK.rail(cf, s[1], 5, s[2], 5, 0, b) end
	CK.rail(cf, -35, 1.7, -35, 5, 0, b)
	CK.rail(cf, 35, 1.7, 35, 5, 0, b)
	local shell = Color3.fromRGB(240, 238, 232)
	for n, x in ipairs(podX) do
		local pm = Instance.new("Model"); pm.Name = "Pod" .. n; pm.Parent = b
		P("PodFloor", V(9, 0.8, 9), L(cf, x, -0.4, 9.6), C.lightwood, M.WoodPlanks, pm)
		-- hollow shell: two sides, roof and a back wall with a doorway
		for _, sx in ipairs({ -1, 1 }) do P("PodSide", V(0.6, 8, 9), L(cf, x + sx * 4.7, 4, 9.6), shell, M.SmoothPlastic, pm) end
		P("PodTop", V(10, 0.6, 9), L(cf, x, 7.7, 9.6), shell, M.SmoothPlastic, pm)
		for _, sx in ipairs({ -1, 1 }) do P("PodBack", V(3.3, 8, 0.6), L(cf, x + sx * 3.35, 4, 5.4), shell, M.SmoothPlastic, pm) end
		P("PodBackTop", V(3.4, 1.4, 0.6), L(cf, x, 7.3, 5.4), shell, M.SmoothPlastic, pm)
		P("PodRoof", V(10.6, 0.8, 9.6), L(cf, x, 8.2, 9.6), C.orange, M.SmoothPlastic, pm)
		P("PodNose", V(8, 10, 10), L(cf, x, 4, 14.2) * CFrame.Angles(0, 0, math.rad(90)), shell, M.SmoothPlastic, pm, { shape = Enum.PartType.Cylinder })
		P("PodWindow", V(0.3, 6.4, 6.4), L(cf, x, 4.2, 19.25) * CFrame.Angles(0, math.rad(90), 0), C.glass, M.Glass, pm, { shape = Enum.PartType.Cylinder, t = 0.35 })
		P("PodDoor", V(0.3, 6.4, 3.2), L(cf, x - 1.7, 3.4, 3.5), C.orange, M.SmoothPlastic, pm) -- left open
		P("PodBed", V(5, 1.4, 4), L(cf, x, 0.7, 11), C.white, M.Fabric, pm)
		local lp = P("PodLamp", V(1, 0.4, 1), L(cf, x, 7.4, 9.6), C.warm, M.Neon, pm, { nc = true }) CK.light(lp, 12, 0.8)
		for _, sx in ipairs({ -1, 1 }) do CK.rod("PodStrut", L(cf, x + sx * 3.5, -0.8, 13).Position, L(cf, x + sx * 3.5, -14, -1).Position, 0.9, C.steel, M.Metal, pm) end
		local ns = P("PodNumber", V(1.6, 1.6, 0.2), L(cf, x + 3.2, 6.8, 5.0), C.dark, M.SmoothPlastic, pm)
		CK.sign(ns, tostring(n), Enum.NormalId.Back)
	end
	return m
end

----------------------------------------------------------------
-- 6. Observatory near the top
function CK.observatory(MR)
	local sp = CK.SPOTS.Observatory
	local cf, m = CK.spur(MR, "Observatory")
	local back, D = sp.back, 14
	CK.air(cf, -16, 16, -1, 22, -back, D + 3)
	CK.garage(cf, back, m, "Observatory", 28)
	local b = Instance.new("Model"); b.Name = "Observatory"; b.Parent = m
	P("Platform", V(30, 1.6, back + D), L(cf, 0, -0.8, (D - back) / 2), C.conc, M.Concrete, b)
	local cz, R, H = 2, 9, 9
	local wallC = Color3.fromRGB(214, 210, 200)
	for k = 0, 15 do
		local a = math.rad(k * 22.5 + 11.25)
		if k ~= 7 and k ~= 8 then -- doorway on the cliff side
			local x, z = math.sin(a) * R, cz + math.cos(a) * R
			local pcf = L(cf, x, H / 2, z) * CFrame.Angles(0, -a, 0)
			P("Wall", V(2 * R * math.tan(math.rad(11.25)) + 0.3, H, 0.8), pcf, wallC, M.SmoothPlastic, b)
		end
	end
	P("Dome", V(2 * R + 0.6, 2 * R + 0.6, 2 * R + 0.6), L(cf, 0, H, cz), Color3.fromRGB(236, 236, 236), M.SmoothPlastic, b, { shape = Enum.PartType.Ball, nc = true })
	P("DomeRing", V(1, 2 * R + 1.6, 2 * R + 1.6), L(cf, 0, H, cz) * CFrame.Angles(0, 0, math.rad(90)), C.steel, M.Metal, b, { shape = Enum.PartType.Cylinder })
	-- slit and telescope (pointing out over the valley)
	for k = 1, 4 do
		local a = math.rad(10 + k * 17)
		P("Slit", V(2.6, 0.5, 4.6), L(cf, 0, H + math.cos(a) * (R + 0.35), cz + math.sin(a) * (R + 0.35)) * CFrame.Angles(-a, 0, 0), C.dark, M.SmoothPlastic, b)
	end
	local tb = L(cf, 0, H + 2, cz)
	P("Telescope", V(1.8, 1.8, 14), tb * CFrame.Angles(math.rad(40), 0, 0) * CFrame.new(0, 0, -4), C.white, M.Metal, b)
	P("Mount", V(2, H + 2, 2), L(cf, 0, (H + 2) / 2, cz), C.steel, M.Metal, b)
	P("DoorFrame", V(7.4, 1.2, 1), L(cf, 0, 7.4, cz - R + 0.4), C.steel, M.Metal, b)
	for _, e in ipairs({ { -14, D, 14, D }, { -14, 0, -14, D }, { 14, 0, 14, D } }) do CK.rail(cf, e[1], e[2], e[3], e[4], 0, b) end
	local sg = P("Sign", V(12, 2, 0.3), L(cf, 0, 12, -back + 0.8), C.dark, M.SmoothPlastic, b)
	CK.sign(sg, "Observatory", Enum.NormalId.Back)
	local lp = P("Lamp", V(1.4, 0.6, 1.4), L(cf, 0, H + 6, cz), C.warm, M.Neon, b, { nc = true }) CK.light(lp, 16, 0.8)
	for _, x in ipairs({ -10, 0, 10 }) do CK.rod("Strut", L(cf, x, -1.6, D - 1).Position, L(cf, x, -20, -2).Position, 1.4, C.conc, M.Concrete, b) end
	return m
end

----------------------------------------------------------------
-- 7. Old mine: a tunnel from the lowest lap into a big cave inside the mountain
function CK.mine(MR)
	local RS = MR.roads.SummitRoad.S
	local s0 = RS[CK.MINE.i]
	local Pp = V(s0.pos.X, s0.y, s0.pos.Z)
	local inward = (V(CK.PEAK.X, 0, CK.PEAK.Z) - V(Pp.X, 0, Pp.Z)).Unit
	CK.clearWalls(MR, "SummitRoad", Pp, V(s0.tan.X, 0, s0.tan.Z).Unit, inward)
	local E = Pp + inward * CK.MINE.len
	local pts = {}
	for j = 0, 60 do pts[#pts + 1] = Pp:Lerp(E, j / 60) end
	local f = CK.folder()
	local old = f:FindFirstChild("Mine") if old then old:Destroy() end
	local m = Instance.new("Model"); m.Name = "Mine"; m.Parent = f
	local tm = Instance.new("Model"); tm.Name = "Tunnel"; tm.Parent = m
	CK.tunnel(MR, "Spur_Mine", pts, 14, tm)
	local tun = tm:FindFirstChild("Tunnels")
	local portal = tun and tun:FindFirstChild("Portal")
	do local t0 = V(s0.tan.X, 0, s0.tan.Z).Unit local np = V(-t0.Z, 0, t0.X) if np:Dot(inward) < 0 then np = -np end CK.roadSign(MR, "SummitRoad", Pp, t0, np, "Old Mine", m) end
	-- the cave: local frame at the tunnel end looking further in
	local cf = CFrame.lookAt(E, E + inward)
	local function LL(x, y, z) return cf * CFrame.new(x, y, -z) end
	T:FillBlock(LL(0, 11, 30), V(52, 28, 62), M.Air)
	T:FillBlock(LL(0, -5, 30), V(52, 6, 62), M.Slate)
	T:FillBlock(LL(-14, 3, 52), V(14, 6, 14), M.Rock)
	local b = Instance.new("Model"); b.Name = "OldMine"; b.Parent = m
	local timber = Color3.fromRGB(96, 70, 46)
	-- timber frames along the last stretch of tunnel and round the cave mouth
	for z = -40, 0, 8 do
		for _, sx in ipairs({ -1, 1 }) do P("Post", V(1.2, 15, 1.2), LL(sx * 9.5, 7.5, z), timber, M.Wood, b) end
		P("Beam", V(20.4, 1.4, 1.4), LL(0, 15, z), timber, M.Wood, b)
	end
	-- rails with sleepers
	for z = -40, 56, 2.5 do P("Sleeper", V(4.4, 0.3, 0.8), LL(0, 0.15, z), timber, M.Wood, b) end
	for _, sx in ipairs({ -1, 1 }) do P("Rail", V(0.3, 0.35, 96), LL(sx * 1.5, 0.45, 8), C.steel, M.Metal, b) end
	-- mine carts
	for n, z in ipairs({ 6, 14, 40 }) do
		local cm = Instance.new("Model"); cm.Name = "Cart" .. n; cm.Parent = b
		P("Tub", V(4, 2.4, 6), LL(0, 2.2, z), Color3.fromRGB(90, 70, 60), M.CorrodedMetal, cm)
		P("Ore", V(3.4, 0.8, 5.4), LL(0, 3.3, z), Color3.fromRGB(70, 66, 62), M.Slate, cm)
		for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1.8, 1.8 }) do
			P("Wheel", V(0.4, 1.4, 1.4), LL(sx * 1.7, 0.8, z + sz), C.dark, M.Metal, cm, { shape = Enum.PartType.Cylinder })
		end end
	end
	-- ore heaps, lanterns, office shed, lift frame
	for _, h in ipairs({ { 16, 36, 7 }, { 19, 46, 5 }, { -18, 20, 6 } }) do P("OreHeap", V(h[3], h[3] * 0.7, h[3]), LL(h[1], h[3] * 0.3, h[2]), Color3.fromRGB(80, 76, 70), M.Slate, b, { shape = Enum.PartType.Ball }) end
	for _, l in ipairs({ { -9, -36 }, { 9, -20 }, { -9, -4 }, { -22, 20 }, { 22, 20 }, { 0, 50 } }) do
		local lp = P("Lantern", V(0.8, 1.2, 0.8), LL(l[1], 11, l[2]), Color3.fromRGB(255, 170, 80), M.Neon, b, { nc = true })
		CK.light(lp, 26, 1.2).Color = Color3.fromRGB(255, 170, 90)
	end
	P("Shed", V(10, 8, 8), LL(-17, 4, 6), timber, M.WoodPlanks, b)
	P("ShedRoof", V(11, 0.6, 9), LL(-17, 8.3, 6), C.slate, M.CorrodedMetal, b)
	P("ShedDoor", V(0.3, 6, 3), LL(-11.9, 3, 6), C.dark, M.Wood, b)
	local ss = P("ShedSign", V(0.3, 1.6, 6), LL(-11.8, 7, 6), C.lightwood, M.Wood, b)
	CK.sign(ss, "Mine Office", Enum.NormalId.Right, nil, Color3.fromRGB(50, 30, 20))
	for _, c in ipairs({ { 14, 52 }, { 22, 52 }, { 14, 60 }, { 22, 60 } }) do P("LiftPost", V(1, 24, 1), LL(c[1], 12, c[2]), C.steel, M.CorrodedMetal, b) end
	P("LiftCage", V(7, 7, 7), LL(18, 3.5, 56), C.steel, M.DiamondPlate, b, { t = 0.3 })
	P("LiftTop", V(10, 1, 10), LL(18, 23.5, 56), C.steel, M.CorrodedMetal, b)
	local ms = P("MineSign", V(14, 2.6, 0.4), LL(0, 17.5, 0), C.lightwood, M.Wood, b)
	CK.sign(ms, "Old Mine", Enum.NormalId.Back, nil, Color3.fromRGB(50, 30, 20))
	return m
end

----------------------------------------------------------------
-- Weather station on the very top + a worn footpath up from the Summit Lookout
local rpT = RaycastParams.new(); rpT.FilterType = Enum.RaycastFilterType.Include; rpT.FilterDescendantsInstances = { T }; rpT.IgnoreWater = true
local function surf(x, z) local h = workspace:Raycast(V(x, 1500, z), V(0, -1700, 0), rpT) return h and h.Position.Y or nil end
CK.surf = surf

function CK.station()
	local f = CK.folder()
	local old = f:FindFirstChild("WeatherStation") if old then old:Destroy() end
	local m = Instance.new("Model"); m.Name = "WeatherStation"; m.Parent = f
	-- highest point near the peak
	local best, bx, bz = -1e9, CK.PEAK.X, CK.PEAK.Z
	for dx = -24, 24, 3 do for dz = -24, 24, 3 do local h = surf(CK.PEAK.X + dx, CK.PEAK.Z + dz) if h and h > best then best, bx, bz = h, CK.PEAK.X + dx, CK.PEAK.Z + dz end end end
	local top = best - 6
	-- a small flat top
	T:FillCylinder(CFrame.new(bx, top + 15, bz), 30, 13, M.Air)
	T:FillCylinder(CFrame.new(bx, top - 4, bz), 4, 12, M.Rock)
	for k = 1, 5 do T:FillCylinder(CFrame.new(bx, top - 4 - k * 4, bz), 4, 12 + k * 3, M.Rock) end
	local cf = CFrame.new(bx, top, bz)
	P("Pad", V(20, 1, 20), cf * CFrame.new(0, -0.5, 0), C.conc, M.Concrete, m)
	P("Hut", V(9, 7, 7), cf * CFrame.new(-4, 3.5, 3), C.white, M.SmoothPlastic, m)
	P("HutRoof", V(9.6, 0.6, 7.6), cf * CFrame.new(-4, 7.3, 3), C.slate, M.Metal, m)
	P("HutDoor", V(2.6, 5.4, 0.3), cf * CFrame.new(-2, 2.7, -0.6), C.steel, M.Metal, m)
	local hs = P("HutSign", V(6, 1.2, 0.2), cf * CFrame.new(-4, 6, -0.6), C.dark, M.SmoothPlastic, m)
	CK.sign(hs, "Weather Station", Enum.NormalId.Front)
	-- lattice mast
	local mx, mz, H = 5, 4, 34
	for _, sx in ipairs({ -1.2, 1.2 }) do for _, sz in ipairs({ -1.2, 1.2 }) do P("MastLeg", V(0.3, H, 0.3), cf * CFrame.new(mx + sx, H / 2, mz + sz), Color3.fromRGB(200, 200, 200), M.Metal, m) end end
	for y = 3, H - 2, 4 do
		P("MastRing", V(2.7, 0.2, 0.2), cf * CFrame.new(mx, y, mz - 1.2), Color3.fromRGB(200, 60, 50), M.Metal, m)
		P("MastRing", V(2.7, 0.2, 0.2), cf * CFrame.new(mx, y, mz + 1.2), Color3.fromRGB(200, 60, 50), M.Metal, m)
		P("MastRing", V(0.2, 0.2, 2.7), cf * CFrame.new(mx - 1.2, y, mz), Color3.fromRGB(200, 60, 50), M.Metal, m)
		P("MastRing", V(0.2, 0.2, 2.7), cf * CFrame.new(mx + 1.2, y, mz), Color3.fromRGB(200, 60, 50), M.Metal, m)
	end
	local beacon = P("Beacon", V(1, 1, 1), cf * CFrame.new(mx, H + 0.6, mz), Color3.fromRGB(255, 40, 30), M.Neon, m, { shape = Enum.PartType.Ball, nc = true })
	local bl = CK.light(beacon, 20, 1.5); bl.Color = Color3.fromRGB(255, 60, 40)
	for _, a in ipairs({ 0, 120, 240 }) do -- guy wires
		local r = math.rad(a)
		CK.rod("GuyWire", (cf * CFrame.new(mx, H - 4, mz)).Position, (cf * CFrame.new(mx + math.cos(r) * 9, 0, mz + math.sin(r) * 9)).Position, 0.12, C.dark, M.Metal, m)
	end
	-- anemometer and solar panel
	P("WindPole", V(0.3, 9, 0.3), cf * CFrame.new(-6, 4.5, -6), C.steel, M.Metal, m)
	for _, a in ipairs({ 0, 90, 180, 270 }) do
		local r = math.rad(a)
		P("WindArm", V(0.15, 0.15, 1.6), cf * CFrame.new(-6, 9, -6) * CFrame.Angles(0, r, 0) * CFrame.new(0, 0, -0.8), C.steel, M.Metal, m)
		P("WindCup", V(0.5, 0.5, 0.5), cf * CFrame.new(-6, 9, -6) * CFrame.Angles(0, r, 0) * CFrame.new(0, 0, -1.6), C.white, M.SmoothPlastic, m, { shape = Enum.PartType.Ball })
	end
	P("SolarPanel", V(5, 0.3, 3.4), cf * CFrame.new(4, 2.6, -6) * CFrame.Angles(math.rad(35), 0, 0), Color3.fromRGB(30, 40, 70), M.Glass, m)
	P("PanelLeg", V(0.3, 2.4, 0.3), cf * CFrame.new(4, 1.2, -6), C.steel, M.Metal, m)
	-- low rail round the edge
	for k = 0, 11 do
		local a0, a1 = math.rad(k * 30), math.rad(k * 30 + 30)
		if k ~= 4 then
			local p0 = (cf * CFrame.new(math.cos(a0) * 9.6, 0, math.sin(a0) * 9.6)).Position
			local p1 = (cf * CFrame.new(math.cos(a1) * 9.6, 0, math.sin(a1) * 9.6)).Position
			local look = CFrame.lookAt((p0 + p1) / 2, p1)
			P("Rail", V(0.25, 0.25, (p1 - p0).Magnitude), look * CFrame.new(0, 3, 0), C.orange, M.Metal, m)
			P("RailPost", V(0.25, 3, 0.25), CFrame.new(p0 + V(0, 1.5, 0)), C.steel, M.Metal, m)
		end
	end
	local sb = P("TopSign", V(5, 2, 0.3), cf * CFrame.new(-8, 3.4, -3) * CFrame.Angles(0, math.rad(60), 0), Color3.fromRGB(40, 70, 55), M.Wood, m)
	CK.sign(sb, "Summit\n948 up", Enum.NormalId.Front)
	-- footpath from the lookout: worn earth on the surface + marker posts
	local pts = { V(-326, 0, 8556), V(-292, 0, 8574), V(-322, 0, 8596), V(-288, 0, 8612), V(-312, 0, 8628), V(bx, 0, bz) }
	local mk = Instance.new("Model"); mk.Name = "Footpath"; mk.Parent = m
	local dsum = 0
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local L = (b - a).Magnitude
		for d = 0, L, 2 do
			local q = a:Lerp(b, d / L)
			local h = surf(q.X, q.Z)
			if h then
				for _, mat in ipairs({ M.Rock, M.Snow, M.Grass, M.Glacier }) do
					T:ReplaceMaterial(Region3.new(V(q.X - 3, h - 6, q.Z - 3), V(q.X + 3, h + 2, q.Z + 3)):ExpandToGrid(4), 4, mat, M.Ground)
				end
				dsum += 2
				if dsum % 16 == 0 then P("MarkerPost", V(0.5, 3, 0.5), CFrame.new(q.X + 3, h + 1.2, q.Z), C.orange, M.Wood, mk) end
			end
		end
		task.wait()
	end
	return m
end

----------------------------------------------------------------
-- The green foot of the Summit cone: base hut + car park, hill farm, chapel, three chalets (on SummitLane_Foot)
function CK.levelPad(cx, cz, hx, hz, rot, h0, margin, mat)
	local cf = CFrame.new(cx, h0, cz) * CFrame.Angles(0, rot or 0, 0)
	local R = math.max(hx, hz) + margin + 4
	for x = math.floor((cx - R) / 4) * 4 + 2, cx + R, 4 do
		for z = math.floor((cz - R) / 4) * 4 + 2, cz + R, 4 do
			local l = cf:PointToObjectSpace(V(x, h0, z))
			local dx, dz = math.max(0, math.abs(l.X) - hx), math.max(0, math.abs(l.Z) - hz)
			local d = math.sqrt(dx * dx + dz * dz)
			if d < margin then
				local g = surf(x, z)
				if g then
					local t = math.clamp(d / margin, 0, 1); t = t * t * (3 - 2 * t)
					local y = h0 + (g - h0) * t
					T:FillBlock(CFrame.new(x, y + 20, z), V(4, 40, 4), M.Air)
					local bot = math.min(g, y) - 6
					T:FillBlock(CFrame.new(x, (bot + y - 2) / 2, z), V(4, y - 2 - bot, 4), d < 0.5 and (mat or M.Ground) or M.Grass)
				end
			end
		end
		task.wait()
	end
end

function CK.foot(MR, VK)
	local town = workspace.Town
	local f = town:FindFirstChild("SummitFoot") if f then f:Destroy() end
	f = Instance.new("Folder"); f.Name = "SummitFoot"; f.Parent = town
	local homes = Instance.new("Folder"); homes.Name = "Homes"; homes.Parent = f
	local bld = Instance.new("Folder"); bld.Name = "Buildings"; bld.Parent = f
	local fields = Instance.new("Folder"); fields.Name = "Fields"; fields.Parent = f
	local rng = Random.new(2711)
	local lane = MR.roads.SummitLane_Foot.S
	local function laneY(x, z) local b, by = 1e9, 0 for _, s in ipairs(lane) do local d = (V(s.pos.X, 0, s.pos.Z) - V(x, 0, z)).Magnitude if d < b then b, by = d, s.y end end return by end
	-- base hut + gravel car park
	local cy = laneY(-395, 7966)
	CK.levelPad(-395, 7984, 16, 14, 0, cy, 10, M.Ground)
	local cp = Instance.new("Model"); cp.Name = "CarPark"; cp.Parent = bld
	for x = -408, -382, 6.5 do P("BayLine", V(0.3, 0.06, 9), CFrame.new(x, cy + 0.04, 7990), C.white, M.SmoothPlastic, cp, { nc = true }) end
	VK.hall(bld, "SummitBaseHut", V(-440, 0, 7978), V(0, 0, -1), rng, "Summit Base Hut", { w = 26, d = 14, h = 10, lime = true })
	VK.board(bld, CFrame.new(-412, VK.ground(-412, 7970) or cy, 7970) * CFrame.Angles(0, math.rad(180), 0), "Summit road\nSteep bends ahead")
	VK.lamp(bld, V(-420, 0, 7969), V(0, 0, -1))
	VK.lamp(bld, V(-380, 0, 7972), V(0, 0, -1))
	VK.bins(bld, CFrame.new(-386, cy, 8001))
	-- hill farm (south of the track)
	local fh = VK.cottage(homes, "SummitFoot_Farmhouse", V(-345, 0, 7928), V(0, 0, 1), rng)
	local barn = VK.garage(bld, "FellFarmBarn", V(-305, 0, 7926), V(0, 0, 1), rng, "Fell Farm")
	VK.shed(bld, CFrame.new(-325, VK.ground(-325, 7905) or cy, 7905), rng)
	VK.oldCar(bld, CFrame.new(-262, VK.ground(-262, 7930) or cy, 7930) * CFrame.Angles(0, math.rad(80), 0), rng)
	local pen = { V(-395, 0, 7930), V(-365, 0, 7930), V(-365, 0, 7895), V(-395, 0, 7895) }
	for i = 1, 4 do VK.fence(fields, pen[i], pen[i % 4 + 1], rng) end
	VK.gate(fields, CFrame.new(-380, VK.ground(-380, 7930) or cy, 7930.5))
	for i = 1, 6 do VK.sheep(fields, V(rng:NextNumber(-392, -368), 0, rng:NextNumber(7898, 7926)), rng) end
	for _, p in ipairs({ { -275, 7905 }, { -270, 7912 }, { -279, 7914 } }) do VK.hayBale(fields, V(p[1], 0, p[2]), rng) end
	VK.stoneWall(fields, V(-400, 0, 7888), V(-260, 0, 7888), rng)
	-- chapel (north of the track)
	local ch = VK.church(bld, "FellChapel", V(-240, 0, 7982), V(0, 0, -1), rng)
	for _, p in ipairs({ { -258, 8010 }, { -222, 8010 }, { -260, 8024 } }) do VK.stoneCross(fields, V(p[1], 0, p[2])) end
	VK.stoneWall(fields, V(-266, 0, 7968), V(-266, 0, 8032), rng)
	VK.stoneWall(fields, V(-214, 0, 7968), V(-214, 0, 8032), rng)
	VK.stoneWall(fields, V(-266, 0, 8032), V(-214, 0, 8032), rng)
	-- three chalets
	local chalets = { { -150, 7944, 1 }, { -90, 7976, -1 }, { -40, 7944, 1 } }
	for n, c in ipairs(chalets) do
		local m = VK.cottage(homes, "SummitFoot_Chalet_" .. n, V(c[1], 0, c[2]), V(0, 0, c[3]), rng, { cabin = true })
		VK.logPile(bld, CFrame.new(c[1] + 12, VK.ground(c[1] + 12, c[2] - c[3] * 6) or cy, c[2] - c[3] * 6) * CFrame.Angles(0, math.rad(90), 0), rng)
	end
	VK.footpathSign(bld, V(-450, 0, 7975), V(1, 0, 0))
	return f
end

----------------------------------------------------------------
-- Gorse Fell buildings
function CK.spa(MR)
	local sp = CK.SPOTS.Spa
	local cf, m = CK.spur(MR, "Spa")
	local back, W, D = sp.back, 36, 20
	CK.air(cf, -19, 19, -1, 14, -back, D + 4)
	CK.garage(cf, back, m, "Fell Spa")
	local b = Instance.new("Model"); b.Name = "FellSpa"; b.Parent = m
	local stone = Color3.fromRGB(176, 166, 150)
	P("Terrace", V(W, 2, back + D), L(cf, 0, -1, (D - back) / 2), stone, M.Limestone, b)
	-- spa house in the rock
	for _, sx in ipairs({ -1, 1 }) do P("HouseWall", V(1, 10, back), L(cf, sx * (W / 2), 5, -back / 2), C.wood, M.WoodPlanks, b) end
	CK.backWall(cf, back, W, 10, 0, b, C.wood, M.WoodPlanks)
	P("HouseRoof", V(W + 2, 1, back + 4), L(cf, 0, 10.5, -back / 2 + 2), C.slate, M.Slate, b)
	local sg = P("Sign", V(14, 2.4, 0.4), L(cf, 0, 12.2, 1), C.dark, M.SmoothPlastic, b)
	CK.sign(sg, "Fell Spa", Enum.NormalId.Front, nil, Color3.fromRGB(255, 225, 170))
	-- two hot pools with real water and steam
	for _, pz in ipairs({ { -10, 8 }, { 10, 12 } }) do
		local x, z = pz[1], pz[2]
		local pw, pd = 14, 10
		for _, sx in ipairs({ -1, 1 }) do P("PoolRim", V(1.2, 2.6, pd + 2.4), L(cf, x + sx * (pw / 2 + 0.6), 1.3, z), stone, M.Slate, b) end
		for _, sz in ipairs({ -1, 1 }) do P("PoolRim", V(pw, 2.6, 1.2), L(cf, x, 1.3, z + sz * (pd / 2 + 0.6)), stone, M.Slate, b) end
		P("PoolFloor", V(pw, 0.4, pd), L(cf, x, 0.2, z), Color3.fromRGB(80, 140, 150), M.SmoothPlastic, b)
		T:FillBlock(L(cf, x, 1.5, z), V(pw, 2.2, pd), M.Water)
		local st = P("Steam", V(pw - 2, 0.2, pd - 2), L(cf, x, 2.4, z), C.white, M.SmoothPlastic, b, { t = 1, nc = true })
		local pe = Instance.new("ParticleEmitter"); pe.Rate = 6; pe.Lifetime = NumberRange.new(3, 5); pe.Speed = NumberRange.new(1, 2)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 6) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) })
		pe.Color = ColorSequence.new(Color3.new(1, 1, 1)); pe.Parent = st
		local lp = P("PoolLight", V(1, 0.3, 1), L(cf, x, 0.5, z), Color3.fromRGB(120, 220, 255), M.Neon, b, { nc = true })
		local l = CK.light(lp, 14, 1); l.Color = Color3.fromRGB(120, 220, 255)
	end
	-- loungers and towels
	for _, x in ipairs({ -14, -10, 10, 14 }) do
		local lz = x < 0 and 17 or 2
		P("Lounger", V(2.6, 0.8, 6), L(cf, x, 1, lz), C.white, M.SmoothPlastic, b)
		P("LoungerBack", V(2.6, 0.6, 2.6), L(cf, x, 1.8, lz - 3) * CFrame.Angles(math.rad(40), 0, 0), C.white, M.SmoothPlastic, b)
		P("Towel", V(2, 0.1, 3), L(cf, x, 1.45, lz + 0.5), Color3.fromRGB(80, 150, 200), M.Fabric, b, { nc = true })
	end
	CK.rail(cf, -W / 2 + 1, D - 0.5, W / 2 - 1, D - 0.5, 0, b)
	CK.rail(cf, -W / 2 + 1, 0, -W / 2 + 1, D - 0.5, 0, b)
	CK.rail(cf, W / 2 - 1, 0, W / 2 - 1, D - 0.5, 0, b)
	for _, x in ipairs({ -14, -5, 5, 14 }) do CK.rod("Corbel", L(cf, x, -2, D - 2).Position, L(cf, x, -24, -2).Position, 2, stone, M.Limestone, b) end
	return m
end

function CK.cube(MR)
	local sp = CK.SPOTS.Cube
	local cf, m = CK.spur(MR, "Cube")
	local back = sp.back
	local S, z0 = 16, 4 -- cube size, starts 4 out from the face
	CK.air(cf, -10, 10, -1, S + 2, -back, z0 + S + 2)
	CK.garage(cf, back, m, "Glass Cube", 28)
	local b = Instance.new("Model"); b.Name = "GlassCube"; b.Parent = m
	P("Landing", V(10, 1, back + z0), L(cf, 0, -0.5, (z0 - back) / 2), C.steel, M.DiamondPlate, b)
	local zc = z0 + S / 2
	P("GlassFloor", V(S, 0.6, S), L(cf, 0, -0.3, zc), C.glass, M.Glass, b, { t = 0.35 })
	P("GlassRoof", V(S, 0.4, S), L(cf, 0, S, zc), C.glass, M.Glass, b, { t = 0.5 })
	P("GlassFront", V(S, S, 0.4), L(cf, 0, S / 2, z0 + S), C.glass, M.Glass, b, { t = 0.5 })
	for _, sx in ipairs({ -1, 1 }) do P("GlassSide", V(0.4, S, S), L(cf, sx * S / 2, S / 2, zc), C.glass, M.Glass, b, { t = 0.5 }) end
	for _, sx in ipairs({ -1, 1 }) do P("GlassBack", V(5, S, 0.4), L(cf, sx * 5.5, S / 2, z0), C.glass, M.Glass, b, { t = 0.5 }) end
	P("GlassBackTop", V(6, S - 8, 0.4), L(cf, 0, 8 + (S - 8) / 2, z0), C.glass, M.Glass, b, { t = 0.5 })
	-- steel edges
	for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ 0, 1 }) do P("Edge", V(0.6, S, 0.6), L(cf, sx * S / 2, S / 2, z0 + sz * S), C.dark, M.Metal, b) end end
	for _, y in ipairs({ 0, S }) do
		for _, sx in ipairs({ -1, 1 }) do P("Edge", V(0.6, 0.6, S), L(cf, sx * S / 2, y, zc), C.dark, M.Metal, b) end
		for _, sz in ipairs({ 0, 1 }) do P("Edge", V(S, 0.6, 0.6), L(cf, 0, y, z0 + sz * S), C.dark, M.Metal, b) end
	end
	P("Bench", V(8, 1.4, 2), L(cf, 0, 0.7, zc - 3), C.lightwood, M.Wood, b)
	for _, sx in ipairs({ -1, 1 }) do CK.rod("Strut", L(cf, sx * 7, -0.6, z0 + S - 1).Position, L(cf, sx * 7, -22, -2).Position, 1.2, C.dark, M.Metal, b) end
	local sg = P("Sign", V(10, 2, 0.3), L(cf, 0, 12, -back + 0.8), C.dark, M.SmoothPlastic, b)
	CK.sign(sg, "Glass Cube", Enum.NormalId.Back)
	return m
end

function CK.bunker(MR)
	local sp = CK.SPOTS.Bunker
	local cf, m = CK.spur(MR, "Bunker")
	local back, W, D, H = sp.back, 30, 10, 9
	CK.air(cf, -17, 17, -1, H + 4, -back, D + 3)
	CK.garage(cf, back, m, "Old Bunker")
	local b = Instance.new("Model"); b.Name = "OldBunker"; b.Parent = m
	local conc, camo = Color3.fromRGB(120, 122, 112), Color3.fromRGB(78, 88, 66)
	P("Floor", V(W, 1, back + D), L(cf, 0, -0.5, (D - back) / 2), conc, M.Concrete, b)
	P("Roof", V(W + 4, 3, back + D + 3), L(cf, 0, H + 1.5, (D + 3 - back) / 2), camo, M.Concrete, b)
	T:FillBlock(L(cf, 0, H + 6, -back / 2 - 1), V(W + 8, 6, back + 2), M.Snow) -- the slope closes over the back half
	for _, sx in ipairs({ -1, 1 }) do P("SideWall", V(2.5, H, back + D), L(cf, sx * (W / 2), H / 2, (D - back) / 2), camo, M.Concrete, b) end
	CK.backWall(cf, back, W, H, 0, b, conc, M.Concrete)
	-- thick front with a long viewing slit
	P("FrontLow", V(W, 4.5, 2.5), L(cf, 0, 2.25, D), camo, M.Concrete, b)
	P("FrontHigh", V(W, 2.5, 2.5), L(cf, 0, H - 1.25, D), camo, M.Concrete, b)
	for _, x in ipairs({ -7, 0, 7 }) do P("SlitPost", V(1.4, 2, 2.5), L(cf, x, 5.5, D), camo, M.Concrete, b) end
	P("Barrel", V(12, 1.6, 1.6), L(cf, 9, 5.4, D + 4) * CFrame.Angles(0, math.rad(90), 0), C.dark, M.Metal, b, { shape = Enum.PartType.Cylinder })
	P("GunBase", V(3, 3, 3), L(cf, 9, 3, D - 3), C.dark, M.Metal, b)
	-- inside: map table, crates, sandbags, lamps
	P("MapTable", V(8, 3.2, 5), L(cf, -6, 1.6, -4), C.wood, M.Wood, b)
	local map = P("Map", V(7, 0.1, 4), L(cf, -6, 3.25, -4), Color3.fromRGB(210, 196, 150), M.SmoothPlastic, b, { nc = true })
	for _, c in ipairs({ { 10, -12 }, { 12, -9 }, { 10, -6 } }) do P("Crate", V(3, 3, 3), L(cf, c[1], 1.5, c[2]), Color3.fromRGB(110, 100, 60), M.WoodPlanks, b) end
	for x = -12, 12, 3 do P("Sandbag", V(2.8, 1.2, 1.6), L(cf, x, 0.6, D + 2.5), Color3.fromRGB(150, 136, 100), M.Fabric, b) end
	for _, x in ipairs({ -8, 8 }) do local lp = P("Lamp", V(1, 0.6, 1), L(cf, x, H - 0.6, -2), C.warm, M.Neon, b, { nc = true }) CK.light(lp, 16, 0.8) end
	local sg = P("Sign", V(12, 2.2, 0.3), L(cf, 0, H + 1.6, D + 1.4), Color3.fromRGB(60, 64, 52), M.SmoothPlastic, b)
	CK.sign(sg, "Old Bunker", Enum.NormalId.Front, nil, Color3.fromRGB(230, 220, 170))
	return m
end

function CK.diner(MR)
	local sp = CK.SPOTS.Diner
	local cf, m = CK.spur(MR, "Diner")
	local back, W, D, H = sp.back, 34, 14, 10
	CK.air(cf, -19, 19, -1, H + 5, -back, D + 3)
	CK.garage(cf, back, m, "Fell Diner")
	local b = Instance.new("Model"); b.Name = "FellDiner"; b.Parent = m
	local red, chrome = Color3.fromRGB(196, 40, 46), Color3.fromRGB(210, 214, 220)
	-- black and white floor
	local n = 0
	for x = -W / 2 + 2, W / 2 - 2, 4 do
		for z = -back + 2, D - 2, 4 do
			n += 1
			P("Tile", V(4, 1, 4), L(cf, x, -0.5, z), ((math.floor(x / 4) + math.floor(z / 4)) % 2 == 0) and C.white or Color3.fromRGB(30, 30, 30), M.SmoothPlastic, b)
		end
	end
	for _, sx in ipairs({ -1, 1 }) do P("SideWall", V(1, H, back + D), L(cf, sx * W / 2, H / 2, (D - back) / 2), chrome, M.Metal, b) end
	CK.backWall(cf, back, W, H, 0, b, red, M.SmoothPlastic)
	P("FrontLow", V(W, 3, 0.8), L(cf, 0, 1.5, D), red, M.SmoothPlastic, b)
	P("Stripe", V(W + 0.2, 0.6, 1), L(cf, 0, 3.1, D), chrome, M.Metal, b)
	P("Window", V(W, H - 4, 0.4), L(cf, 0, 3.4 + (H - 4) / 2, D), C.glass, M.Glass, b, { t = 0.45 })
	P("Roof", V(W + 2, 1, back + D + 2), L(cf, 0, H + 0.5, (D + 2 - back) / 2), chrome, M.Metal, b)
	local sg = P("Sign", V(16, 3, 0.4), L(cf, 0, H + 2.6, D), Color3.fromRGB(20, 20, 30), M.SmoothPlastic, b)
	CK.sign(sg, "Fell Diner", Enum.NormalId.Front, nil, Color3.fromRGB(255, 90, 170))
	local glow = P("SignGlow", V(16.4, 0.3, 0.3), L(cf, 0, H + 1, D + 0.3), Color3.fromRGB(255, 90, 170), M.Neon, b, { nc = true })
	CK.light(glow, 16, 1).Color = Color3.fromRGB(255, 90, 170)
	-- counter with stools, booths by the window
	P("Counter", V(13, 3.6, 2.4), L(cf, 10, 1.8, -back + 6), chrome, M.Metal, b)
	P("CounterTop", V(13.4, 0.3, 2.8), L(cf, 10, 3.75, -back + 6), red, M.SmoothPlastic, b)
	for x = 5, 15, 3.4 do
		P("Stool", V(1.6, 0.4, 1.6), L(cf, x, 2.6, -back + 8.6), red, M.SmoothPlastic, b)
		P("StoolPole", V(0.3, 2.4, 0.3), L(cf, x, 1.2, -back + 8.6), chrome, M.Metal, b)
	end
	for _, x in ipairs({ -12, -4, 4, 12 }) do
		P("BoothTable", V(4, 0.3, 3.4), L(cf, x, 3, D - 3), C.white, M.SmoothPlastic, b)
		P("BoothLeg", V(0.4, 3, 0.4), L(cf, x, 1.5, D - 3), chrome, M.Metal, b)
		for _, s in ipairs({ -1, 1 }) do
			P("BoothSeat", V(1.8, 1.8, 3.4), L(cf, x + s * 2.9, 0.9, D - 3), red, M.Fabric, b)
			P("BoothBack", V(0.6, 2.4, 3.4), L(cf, x + s * 3.6, 3, D - 3), red, M.Fabric, b)
		end
	end
	for _, x in ipairs({ -10, 0, 10 }) do local lp = P("Lamp", V(1.4, 0.5, 1.4), L(cf, x, H - 1, 2), C.warm, M.Neon, b, { nc = true }) CK.light(lp, 16, 1) end
	for _, x in ipairs({ -12, 0, 12 }) do CK.rod("Strut", L(cf, x, -1, D - 1).Position, L(cf, x, -22, -2).Position, 1.4, chrome, M.Metal, b) end
	return m
end

function CK.climbing(MR)
	local sp = CK.SPOTS.Climbing
	local cf, m = CK.spur(MR, "Climbing")
	local back, W, D = sp.back, 30, 12
	CK.air(cf, -17, 17, -1, 12, -back, D + 3)
	CK.air(cf, -12, 12, 0, 34, -2, 6)
	CK.garage(cf, back, m, "Climbing Centre")
	local b = Instance.new("Model"); b.Name = "ClimbingCentre"; b.Parent = m
	P("Deck", V(W, 1.2, back + D), L(cf, 0, -0.6, (D - back) / 2), C.lightwood, M.WoodPlanks, b)
	-- the climbing wall against the face
	local wallC = Color3.fromRGB(150, 160, 170)
	P("Wall", V(20, 30, 1.2), L(cf, 0, 15, 0.5), wallC, M.Concrete, b)
	for _, sx in ipairs({ -1, 1 }) do P("WallFrame", V(0.8, 31, 1.6), L(cf, sx * 10.2, 15.5, 0.6), C.steel, M.Metal, b) end
	P("WallTop", V(21.4, 1, 3), L(cf, 0, 30.5, 1), C.steel, M.Metal, b)
	local rng = Random.new(808)
	local cols = { Color3.fromRGB(230, 60, 60), Color3.fromRGB(60, 160, 230), Color3.fromRGB(250, 200, 40), Color3.fromRGB(80, 200, 100), Color3.fromRGB(200, 90, 220) }
	for i = 1, 60 do
		local x, y = rng:NextNumber(-9, 9), rng:NextNumber(1.5, 29)
		P("Hold", V(0.9, 0.7, 0.6), L(cf, x, y, 1.3), cols[rng:NextInteger(1, #cols)], M.SmoothPlastic, b)
	end
	for _, x in ipairs({ -5, 5 }) do
		-- an invisible truss in front of each route, so players can really climb it
		local tr = Instance.new("TrussPart"); tr.Name = "ClimbRoute"; tr.Size = V(2, 28, 2); tr.CFrame = L(cf, x, 15, 2.2)
		tr.Anchored = true; tr.Transparency = 1; tr.Parent = b
		P("Rope", V(0.2, 29, 0.2), L(cf, x + 1.4, 15.5, 2.4), Color3.fromRGB(240, 120, 30), M.Fabric, b, { nc = true })
		P("CrashMat", V(8, 1.2, 6), L(cf, x, 0.6, 4.5), Color3.fromRGB(40, 80, 160), M.Fabric, b)
	end
	-- hut and rail
	P("Hut", V(10, 8, 9), L(cf, 11, 4, -5), C.wood, M.WoodPlanks, b)
	P("HutRoof", V(11, 0.6, 10), L(cf, 11, 8.3, -5), C.slate, M.CorrodedMetal, b)
	local sg = P("Sign", V(12, 2.2, 0.4), L(cf, -6, 33, 1.5), C.dark, M.SmoothPlastic, b)
	CK.sign(sg, "Climbing Centre", Enum.NormalId.Front, nil, Color3.fromRGB(255, 225, 170))
	CK.rail(cf, -W / 2 + 1, D - 0.5, W / 2 - 1, D - 0.5, 0, b)
	CK.rail(cf, -W / 2 + 1, 6, -W / 2 + 1, D - 0.5, 0, b)
	CK.rail(cf, W / 2 - 1, 6, W / 2 - 1, D - 0.5, 0, b)
	for _, x in ipairs({ -12, 0, 12 }) do CK.rod("Strut", L(cf, x, -1.2, D - 1).Position, L(cf, x, -22, -2).Position, 1.2, C.steel, M.Metal, b) end
	return m
end

-- Ice cave inside Gorse Fell
function CK.icecave(MR)
	local RS = MR.roads[CK.ICE.road].S
	local s0 = RS[CK.ICE.i]
	local Pp = V(s0.pos.X, s0.y, s0.pos.Z)
	local inward = (V(CK.ICE.peak.X, 0, CK.ICE.peak.Z) - V(Pp.X, 0, Pp.Z)).Unit
	CK.clearWalls(MR, CK.ICE.road, Pp, V(s0.tan.X, 0, s0.tan.Z).Unit, inward)
	local E = Pp + inward * CK.ICE.len
	local pts = {}
	for j = 0, 60 do pts[#pts + 1] = Pp:Lerp(E, j / 60) end
	local f = CK.folder("GorseSpots")
	local old = f:FindFirstChild("IceCave") if old then old:Destroy() end
	local m = Instance.new("Model"); m.Name = "IceCave"; m.Parent = f
	local tm = Instance.new("Model"); tm.Name = "Tunnel"; tm.Parent = m
	CK.tunnel(MR, "Spur_IceCave", pts, 14, tm)
	local tun = tm:FindFirstChild("Tunnels")
	local portal = tun and tun:FindFirstChild("Portal")
	do local t0 = V(s0.tan.X, 0, s0.tan.Z).Unit local np = V(-t0.Z, 0, t0.X) if np:Dot(inward) < 0 then np = -np end CK.roadSign(MR, CK.ICE.road, Pp, t0, np, "Ice Cave", m) end
	local cf = CFrame.lookAt(E, E + inward)
	local function LL(x, y, z) return cf * CFrame.new(x, y, -z) end
	-- an ice shell round the cave, then the cave itself
	T:FillBlock(LL(0, 13, 32), V(64, 34, 74), M.Glacier)
	T:FillBlock(LL(0, 11, 32), V(54, 28, 64), M.Air)
	T:FillBlock(LL(0, -5, 32), V(54, 6, 64), M.Slate)
	T:FillBlock(LL(0, 6, -10), V(20, 18, 24), M.Air) -- mouth from the tunnel
	T:FillBlock(LL(0, -5, -10), V(20, 6, 24), M.Slate)
	for _, c in ipairs({ { -16, 46, 10 }, { 18, 22, 8 }, { 12, 54, 12 } }) do T:FillBall(LL(c[1], 0, c[2]).Position, c[3], M.Glacier) end
	local b = Instance.new("Model"); b.Name = "IceCaveInside"; b.Parent = m
	local ice = Color3.fromRGB(170, 220, 245)
	local rng = Random.new(77)
	-- icicles from the roof
	for i = 1, 40 do
		local x, z = rng:NextNumber(-24, 24), rng:NextNumber(2, 60)
		local len = rng:NextNumber(2, 7)
		P("Icicle", V(0.6 + len * 0.12, len, 0.6 + len * 0.12), LL(x, 24.5 - len / 2, z), ice, M.Ice, b, { t = 0.2, nc = true })
	end
	-- ice sculptures: a bear, a tower, a car
	P("BearBody", V(5, 4, 7), LL(-10, 3, 20), ice, M.Ice, b, { t = 0.25 })
	P("BearHead", V(3, 3, 3), LL(-10, 5.5, 24.5), ice, M.Ice, b, { t = 0.25 })
	for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do P("BearLeg", V(1.4, 2, 1.4), LL(-10 + sx * 1.6, 1, 20 + sz * 2.4), ice, M.Ice, b, { t = 0.25 }) end end
	for k = 0, 3 do P("IceTower", V(5 - k, 3, 5 - k), LL(10, 1.5 + k * 3, 30), ice, M.Ice, b, { t = 0.2 }) end
	P("IceCarBody", V(6, 2.2, 12), LL(-2, 2, 44), ice, M.Ice, b, { t = 0.2 })
	P("IceCarTop", V(5.4, 2, 6), LL(-2, 4.1, 45), ice, M.Ice, b, { t = 0.2 })
	for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do P("IceWheel", V(1, 2.2, 2.2), LL(-2 + sx * 3.1, 1.1, 44 + sz * 3.6), ice, M.Ice, b, { shape = Enum.PartType.Cylinder, t = 0.2 }) end end
	for _, l in ipairs({ { -18, 10 }, { 18, 10 }, { -18, 40 }, { 18, 40 }, { 0, 58 } }) do
		local lp = P("BlueLight", V(1, 1, 1), LL(l[1], 2, l[2]), Color3.fromRGB(110, 190, 255), M.Neon, b, { nc = true, shape = Enum.PartType.Ball })
		local pl = CK.light(lp, 30, 1.6); pl.Color = Color3.fromRGB(120, 190, 255)
	end
	local ms = P("Sign", V(12, 2.4, 0.4), LL(0, 15, -1), Color3.fromRGB(30, 60, 90), M.SmoothPlastic, b)
	CK.sign(ms, "Ice Cave", Enum.NormalId.Back)
	return m
end

function CK.buildGorse(MR)
	for _, n in ipairs({ "spa", "cube", "bunker", "diner", "climbing", "icecave" }) do CK[n](MR); task.wait() end
end

----------------------------------------------------------------
-- South Pike buildings
local function classicCar(parent, cf, color)
	local m = Instance.new("Model"); m.Name = "ClassicCar"; m.Parent = parent
	P("Body", V(6, 2, 13), cf * CFrame.new(0, 1.9, 0), color, M.SmoothPlastic, m)
	P("Hood", V(5.6, 0.6, 4.5), cf * CFrame.new(0, 3.1, -3.6), color, M.SmoothPlastic, m)
	P("Cabin", V(5.2, 2.2, 5.5), cf * CFrame.new(0, 4, 0.8), color, M.SmoothPlastic, m)
	P("Glass", V(5.3, 1.6, 5.6), cf * CFrame.new(0, 4.1, 0.8), C.glass, M.Glass, m, { t = 0.3 })
	P("Chrome", V(6.2, 0.6, 0.6), cf * CFrame.new(0, 1.4, -6.6), C.white, M.Metal, m)
	P("Chrome", V(6.2, 0.6, 0.6), cf * CFrame.new(0, 1.4, 6.6), C.white, M.Metal, m)
	for _, sx in ipairs({ -1, 1 }) do
		P("Lamp", V(1, 1, 0.3), cf * CFrame.new(sx * 2.2, 2.3, -6.55), Color3.fromRGB(255, 240, 200), M.Neon, m)
		for _, sz in ipairs({ -4, 4 }) do P("Wheel", V(0.9, 2.4, 2.4), cf * CFrame.new(sx * 3, 1.2, sz), C.dark, M.Rubber, m, { shape = Enum.PartType.Cylinder }) end
	end
	return m
end

function CK.museum(MR)
	local sp = CK.SPOTS.Museum
	local cf, m = CK.spur(MR, "Museum")
	local back, W, D, H = sp.back, 38, 16, 11
	CK.air(cf, -20, 20, -1, H + 4, -back, D + 8)
	CK.garage(cf, back, m, "Motor Museum")
	local b = Instance.new("Model"); b.Name = "MotorMuseum"; b.Parent = m
	P("Floor", V(W, 1.2, back + D), L(cf, 0, -0.6, (D - back) / 2), Color3.fromRGB(225, 222, 215), M.Marble, b)
	P("Balcony", V(W - 4, 1, 6), L(cf, 0, -0.5, D + 3), C.conc, M.Concrete, b)
	CK.rail(cf, -W / 2 + 2, D + 6, W / 2 - 2, D + 6, 0, b)
	P("GlassFront", V(W, H - 0.5, 0.4), L(cf, 0, H / 2, D), C.glass, M.Glass, b, { t = 0.5 })
	for x = -W / 2 + 6, W / 2 - 6, 6 do P("Fin", V(0.4, H - 0.5, 1.2), L(cf, x, H / 2, D), C.white, M.Metal, b) end
	for _, sx in ipairs({ -1, 1 }) do P("SideWall", V(1, H, back + D), L(cf, sx * W / 2, H / 2, (D - back) / 2), C.white, M.SmoothPlastic, b) end
	CK.backWall(cf, back, W, H, 0, b, C.white, M.SmoothPlastic)
	P("Roof", V(W + 3, 1.2, back + D + 3), L(cf, 0, H + 0.6, (D + 3 - back) / 2), C.dark, M.Metal, b)
	local sg = P("Sign", V(20, 2.6, 0.4), L(cf, 0, H + 2.5, D + 1.5), C.dark, M.SmoothPlastic, b)
	CK.sign(sg, "Motor Museum", Enum.NormalId.Front, nil, Color3.fromRGB(255, 225, 170))
	-- three classic cars on plinths, roped off
	for n, c in ipairs({ { -12, 6, Color3.fromRGB(180, 30, 36) }, { 0, 2, Color3.fromRGB(40, 90, 150) }, { 12, 6, Color3.fromRGB(230, 190, 60) } }) do
		P("Plinth", V(10, 0.8, 16), L(cf, c[1], 0.4, c[2]), Color3.fromRGB(60, 60, 66), M.SmoothPlastic, b)
		classicCar(b, L(cf, c[1], 0.8, c[2]) * CFrame.Angles(0, math.rad(n * 25 - 50), 0), c[3])
		for _, sx in ipairs({ -1, 1 }) do P("Stanchion", V(0.4, 3, 0.4), L(cf, c[1] + sx * 5.5, 1.5, c[2] - 8.5), C.steel, M.Metal, b) end
		P("Rope", V(11, 0.25, 0.25), L(cf, c[1], 2.7, c[2] - 8.5), C.red, M.Fabric, b, { nc = true })
		local lp = P("Spot", V(1.4, 0.5, 1.4), L(cf, c[1], H - 0.6, c[2]), C.warm, M.Neon, b, { nc = true }) CK.light(lp, 16, 1.2)
	end
	for _, x in ipairs({ -14, 0, 14 }) do CK.rod("Strut", L(cf, x, -1.2, D + 4).Position, L(cf, x, -26, -2).Position, 1.4, C.steel, M.Metal, b) end
	return m
end

function CK.lodge(MR)
	local sp = CK.SPOTS.Lodge
	local cf, m = CK.spur(MR, "Lodge")
	local back, W, D, H = sp.back, 28, 12, 10
	CK.air(cf, -16, 26, -1, H + 9, -back, D + 8)
	CK.garage(cf, back, m, "Waterfall Lodge")
	local b = Instance.new("Model"); b.Name = "WaterfallLodge"; b.Parent = m
	local logs = Color3.fromRGB(128, 88, 56)
	P("Floor", V(W, 1.2, back + D), L(cf, 0, -0.6, (D - back) / 2), C.lightwood, M.WoodPlanks, b)
	P("Porch", V(W + 10, 1, 7), L(cf, 5, -0.5, D + 3.5), C.wood, M.WoodPlanks, b)
	CK.rail(cf, -W / 2, D + 7, W / 2 + 10, D + 7, 0, b)
	for _, sx in ipairs({ -1, 1 }) do P("Wall", V(1, H, back + D), L(cf, sx * W / 2, H / 2, (D - back) / 2), logs, M.Wood, b) end
	CK.backWall(cf, back, W, H, 0, b, logs, M.Wood)
	-- log front with windows and a door
	P("FrontLow", V(W, 3, 1), L(cf, 0, 1.5, D), logs, M.Wood, b)
	P("FrontHigh", V(W, 2, 1), L(cf, 0, H - 1, D), logs, M.Wood, b)
	for _, x in ipairs({ -10, -4, 10 }) do P("Window", V(5, 5, 0.4), L(cf, x, 5.5, D), C.glass, M.Glass, b, { t = 0.4 }) end
	for _, x in ipairs({ -12.5, -7, -1, 13 }) do P("Post", V(1, 5, 1), L(cf, x, 5.5, D), logs, M.Wood, b) end
	P("DoorFrame", V(1, 5, 1), L(cf, 7, 5.5, D), logs, M.Wood, b)
	-- pitched roof (two slopes)
	for _, s in ipairs({ -1, 1 }) do
		P("RoofSlope", V(W / 2 + 3, 0.8, back + D + 4), L(cf, s * (W / 4 + 0.6), H + 2.6, (D + 4 - back) / 2) * CFrame.Angles(0, 0, math.rad(-s * 25)), Color3.fromRGB(90, 60, 44), M.WoodPlanks, b)
	end
	local sg = P("Sign", V(14, 2.2, 0.4), L(cf, 0, H - 2.4, D + 0.8), Color3.fromRGB(60, 40, 26), M.Wood, b)
	CK.sign(sg, "Waterfall Lodge", Enum.NormalId.Front, nil, Color3.fromRGB(255, 230, 180))
	for _, t in ipairs({ { -6, 4 }, { 6, 4 } }) do CK.table(cf, t[1], t[2], b) end
	P("Fireplace", V(6, 7, 2), L(cf, -8, 3.5, -back + 1.6), C.stone, M.Slate, b)
	local fire = P("Fire", V(3, 1.5, 1), L(cf, -8, 1.2, -back + 2.8), Color3.fromRGB(255, 140, 40), M.Neon, b, { nc = true })
	local fl = CK.light(fire, 18, 1.4); fl.Color = Color3.fromRGB(255, 150, 60)
	local fx = Instance.new("Fire"); fx.Size = 3; fx.Heat = 4; fx.Parent = fire
	-- the waterfall: a sheet of water down the cliff beside the porch, with spray
	T:FillBlock(L(cf, 19, -6, 3), V(6, 70, 4), M.Water)
	local spray = P("Spray", V(6, 0.2, 4), L(cf, 19, 2, 6), C.white, M.SmoothPlastic, b, { t = 1, nc = true })
	local pe = Instance.new("ParticleEmitter"); pe.Rate = 12; pe.Lifetime = NumberRange.new(2, 3); pe.Speed = NumberRange.new(2, 4)
	pe.SpreadAngle = Vector2.new(40, 40); pe.Size = NumberSequence.new(3, 6)
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) }); pe.Parent = spray
	for _, x in ipairs({ -10, 0, 10 }) do CK.rod("Strut", L(cf, x, -1.2, D + 5).Position, L(cf, x, -22, -2).Position, 1.2, logs, M.Wood, b) end
	return m
end

function CK.glider(MR)
	local sp = CK.SPOTS.Glider
	local cf, m = CK.spur(MR, "Glider")
	local back = sp.back
	CK.air(cf, -14, 14, -1, 12, -back, 34)
	CK.garage(cf, back, m, "Glider Club")
	local b = Instance.new("Model"); b.Name = "GliderClub"; b.Parent = m
	P("Deck", V(24, 1, back + 6), L(cf, 0, -0.5, (6 - back) / 2), C.wood, M.WoodPlanks, b)
	-- launch ramp, tipping down over the edge
	local a = math.rad(14)
	local len = 26
	local rcf = L(cf, 0, 0, 6) * CFrame.Angles(-a, 0, 0) * CFrame.new(0, -0.4, -len / 2)
	P("Ramp", V(10, 0.8, len), rcf, Color3.fromRGB(70, 140, 70), M.Grass, b)
	for _, sx in ipairs({ -1, 1 }) do P("RampEdge", V(0.6, 1.2, len), rcf * CFrame.new(sx * 5.2, 0.4, 0), C.wood, M.Wood, b) end
	for _, z in ipairs({ 8, 16 }) do CK.rod("RampLeg", (L(cf, 0, 0, 6) * CFrame.Angles(-a, 0, 0) * CFrame.new(0, -0.6, -z)).Position, L(cf, 0, -16, 0).Position, 1, C.wood, M.Wood, b) end
	-- two hang gliders resting on the deck
	for n, x in ipairs({ -8, 8 }) do
		local gcf = L(cf, x, 3, -3) * CFrame.Angles(math.rad(-10), 0, 0)
		local col = n == 1 and Color3.fromRGB(230, 70, 60) or Color3.fromRGB(60, 120, 220)
		P("WingL", V(6, 0.2, 5), gcf * CFrame.new(-2.6, 0, 0) * CFrame.Angles(0, math.rad(-25), math.rad(8)), col, M.Fabric, b, { nc = true })
		P("WingR", V(6, 0.2, 5), gcf * CFrame.new(2.6, 0, 0) * CFrame.Angles(0, math.rad(25), math.rad(-8)), col, M.Fabric, b, { nc = true })
		P("Keel", V(0.3, 0.3, 7), gcf, C.steel, M.Metal, b)
		P("Bar", V(4, 0.2, 0.2), gcf * CFrame.new(0, -3, 0.5), C.steel, M.Metal, b)
		CK.rod("Strut", (gcf * CFrame.new(0, 0, 0.5)).Position, (gcf * CFrame.new(-2, -3, 0.5)).Position, 0.15, C.steel, M.Metal, b)
		CK.rod("Strut", (gcf * CFrame.new(0, 0, 0.5)).Position, (gcf * CFrame.new(2, -3, 0.5)).Position, 0.15, C.steel, M.Metal, b)
	end
	P("Hut", V(8, 8, 7), L(cf, -9, 4, -back + 4), C.white, M.WoodPlanks, b)
	local hs = P("HutSign", V(7, 1.4, 0.3), L(cf, -9, 6.5, -back + 7.6), C.dark, M.SmoothPlastic, b)
	CK.sign(hs, "Glider Club", Enum.NormalId.Front)
	P("SockPole", V(0.4, 10, 0.4), L(cf, 11, 5, 4), C.steel, M.Metal, b)
	P("Sock", V(1.6, 1.6, 4.5), L(cf, 11, 9.4, 4) * CFrame.Angles(0, math.rad(50), 0) * CFrame.new(0, 0, -2.4), C.orange, M.Fabric, b)
	CK.rail(cf, -12, -back, -12, 6, 0, b)
	CK.rail(cf, 12, -back, 12, 6, 0, b)
	return m
end

function CK.tower(MR)
	local sp = CK.SPOTS.Tower
	local cf, m = CK.spur(MR, "Tower")
	local back, W, D = sp.back, 20, 16
	CK.air(cf, -12, 12, -1, 34, -back, D + 4)
	CK.garage(cf, back, m, "Fire Lookout")
	local b = Instance.new("Model"); b.Name = "FireLookout"; b.Parent = m
	local timber = Color3.fromRGB(110, 78, 50)
	P("Ledge", V(W, 1.6, back + D), L(cf, 0, -0.8, (D - back) / 2), C.conc, M.Concrete, b)
	local zc, Ht = 8, 22
	for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
		CK.rod("Leg", L(cf, sx * 5, 0, zc + sz * 5).Position, L(cf, sx * 3.6, Ht, zc + sz * 3.6).Position, 0.9, timber, M.Wood, b)
	end end
	for _, y in ipairs({ 6, 12, 18 }) do
		local k = 5 - y / Ht * 1.4
		P("Brace", V(2 * k, 0.4, 0.4), L(cf, 0, y, zc - k), timber, M.Wood, b)
		P("Brace", V(2 * k, 0.4, 0.4), L(cf, 0, y, zc + k), timber, M.Wood, b)
		P("Brace", V(0.4, 0.4, 2 * k), L(cf, -k, y, zc), timber, M.Wood, b)
		P("Brace", V(0.4, 0.4, 2 * k), L(cf, k, y, zc), timber, M.Wood, b)
	end
	-- the cab on top, with a ladder up the middle (climbable)
	P("CabFloor", V(10, 0.8, 10), L(cf, 0, Ht, zc), timber, M.WoodPlanks, b)
	for _, sx in ipairs({ -1, 1 }) do
		P("CabGlass", V(0.3, 5, 10), L(cf, sx * 5, Ht + 3, zc), C.glass, M.Glass, b, { t = 0.4 })
		P("CabGlass", V(10, 5, 0.3), L(cf, 0, Ht + 3, zc + sx * 5), C.glass, M.Glass, b, { t = 0.4 })
	end
	P("CabRoof", V(12, 0.8, 12), L(cf, 0, Ht + 5.8, zc), C.red, M.SmoothPlastic, b)
	P("CabRoofTop", V(6, 1.4, 6), L(cf, 0, Ht + 6.8, zc), C.red, M.SmoothPlastic, b)
	local tr = Instance.new("TrussPart"); tr.Name = "Ladder"; tr.Size = V(2, Ht + 2, 2); tr.CFrame = L(cf, 0, (Ht + 2) / 2, zc - 2); tr.Anchored = true; tr.Color = timber; tr.Material = M.Wood; tr.Parent = b
	P("Hatch", V(2.6, 0.2, 2.6), L(cf, 0, Ht + 0.5, zc - 2), C.dark, M.Wood, b, { t = 1, nc = true })
	local cf2 = b:FindFirstChild("CabFloor")
	if cf2 then cf2.Size = V(10, 0.8, 10) end
	local sg = P("Sign", V(10, 2, 0.3), L(cf, 0, Ht + 7.8, zc + 3.2), C.dark, M.SmoothPlastic, b)
	CK.sign(sg, "Fire Lookout", Enum.NormalId.Front)
	P("Binoculars", V(1.6, 0.8, 1.2), L(cf, 0, Ht + 2.8, zc + 4), C.dark, M.Metal, b)
	CK.rail(cf, -W / 2 + 1, D - 0.5, W / 2 - 1, D - 0.5, 0, b)
	CK.rail(cf, -W / 2 + 1, 0, -W / 2 + 1, D - 0.5, 0, b)
	CK.rail(cf, W / 2 - 1, 0, W / 2 - 1, D - 0.5, 0, b)
	for _, x in ipairs({ -7, 7 }) do CK.rod("Strut", L(cf, x, -1.6, D - 1).Position, L(cf, x, -22, -2).Position, 1.6, C.conc, M.Concrete, b) end
	return m
end

function CK.fondue(MR)
	local sp = CK.SPOTS.Fondue
	local cf, m = CK.spur(MR, "Fondue")
	local back, W, D, H = sp.back, 26, 10, 9
	CK.air(cf, -16, 16, -1, H + 9, -back, D + 12)
	CK.garage(cf, back, m, "Fondue Hut")
	local b = Instance.new("Model"); b.Name = "FondueHut"; b.Parent = m
	local timber, white = Color3.fromRGB(122, 80, 48), Color3.fromRGB(236, 230, 214)
	P("Floor", V(W, 1.2, back + D), L(cf, 0, -0.6, (D - back) / 2), C.lightwood, M.WoodPlanks, b)
	P("Terrace", V(W + 4, 1, 10), L(cf, 0, -0.5, D + 5), C.wood, M.WoodPlanks, b)
	CK.rail(cf, -W / 2 - 1, D + 10, W / 2 + 1, D + 10, 0, b)
	for _, sx in ipairs({ -1, 1 }) do P("Wall", V(1, H, back + D), L(cf, sx * W / 2, H / 2, (D - back) / 2), white, M.Plaster, b) end
	CK.backWall(cf, back, W, H, 0, b, white, M.Plaster)
	P("FrontLow", V(W, 3, 1), L(cf, 0, 1.5, D), timber, M.Wood, b)
	P("FrontHigh", V(W, 1.6, 1), L(cf, 0, H - 0.8, D), timber, M.Wood, b)
	for _, x in ipairs({ -9, 9 }) do
		P("Window", V(5, 4.4, 0.4), L(cf, x, 5.2, D), C.glass, M.Glass, b, { t = 0.4 })
		P("Shutter", V(1.6, 4.4, 0.3), L(cf, x - 3.4, 5.2, D + 0.4), C.red, M.Wood, b)
		P("Shutter", V(1.6, 4.4, 0.3), L(cf, x + 3.4, 5.2, D + 0.4), C.red, M.Wood, b)
		P("FlowerBox", V(5.4, 1, 1.2), L(cf, x, 2.6, D + 0.9), timber, M.Wood, b)
		for k = -2, 2 do P("Flower", V(0.8, 0.8, 0.8), L(cf, x + k, 3.4, D + 0.9), k % 2 == 0 and C.red or Color3.fromRGB(240, 200, 60), M.SmoothPlastic, b, { shape = Enum.PartType.Ball, nc = true }) end
	end
	for _, x in ipairs({ -12.5, -2.5, 2.5, 12.5 }) do P("Post", V(1, H - 4.6, 1), L(cf, x, 3 + (H - 4.6) / 2, D), timber, M.Wood, b) end
	for _, x in ipairs({ -5, 5 }) do P("FrontPanel", V(3, H - 4.6, 1), L(cf, x, 3 + (H - 4.6) / 2, D), white, M.Plaster, b) end
	for _, s in ipairs({ -1, 1 }) do
		P("RoofSlope", V(W / 2 + 4, 0.8, back + D + 6), L(cf, s * (W / 4 + 0.8), H + 2.8, (D + 6 - back) / 2) * CFrame.Angles(0, 0, math.rad(-s * 28)), Color3.fromRGB(80, 54, 40), M.WoodPlanks, b)
	end
	local sg = P("Sign", V(12, 2, 0.4), L(cf, 0, H + 1.4, D + 2.6), timber, M.Wood, b)
	CK.sign(sg, "Fondue Hut", Enum.NormalId.Front, nil, Color3.fromRGB(255, 236, 190))
	-- terrace tables with parasols
	for _, x in ipairs({ -9, 0, 9 }) do
		CK.table(cf, x, D + 5, b)
		P("ParasolPole", V(0.3, 7, 0.3), L(cf, x, 3.5, D + 5), C.white, M.Metal, b, { nc = true })
		P("Parasol", V(0.4, 7, 7), L(cf, x, 7, D + 5) * CFrame.Angles(0, 0, math.rad(90)), x == 0 and C.red or Color3.fromRGB(240, 236, 220), M.Fabric, b, { shape = Enum.PartType.Cylinder, nc = true })
	end
	for _, t in ipairs({ { -6, 2 }, { 6, 2 } }) do CK.table(cf, t[1], t[2], b) end
	local pot = P("FonduePot", V(1.4, 1, 1.4), L(cf, -6, 3.6, 2), Color3.fromRGB(170, 60, 40), M.SmoothPlastic, b, { shape = Enum.PartType.Ball, nc = true })
	for _, x in ipairs({ -6, 6 }) do local lp = P("Lamp", V(1.2, 0.5, 1.2), L(cf, x, H - 0.8, 0), C.warm, M.Neon, b, { nc = true }) CK.light(lp, 16, 1) end
	for _, x in ipairs({ -12, 0, 12 }) do CK.rod("Strut", L(cf, x, -1, D + 9).Position, L(cf, x, -24, -2).Position, 1.2, timber, M.Wood, b) end
	return m
end

function CK.crystal(MR)
	local RS = MR.roads[CK.CRYSTAL.road].S
	local s0 = RS[CK.CRYSTAL.i]
	local Pp = V(s0.pos.X, s0.y, s0.pos.Z)
	local inward = (V(CK.CRYSTAL.peak.X, 0, CK.CRYSTAL.peak.Z) - V(Pp.X, 0, Pp.Z)).Unit
	CK.clearWalls(MR, CK.CRYSTAL.road, Pp, V(s0.tan.X, 0, s0.tan.Z).Unit, inward)
	local E = Pp + inward * CK.CRYSTAL.len
	local pts = {}
	for j = 0, 60 do pts[#pts + 1] = Pp:Lerp(E, j / 60) end
	local f = CK.folder("PikeSpots")
	local old = f:FindFirstChild("CrystalCave") if old then old:Destroy() end
	local m = Instance.new("Model"); m.Name = "CrystalCave"; m.Parent = f
	local tm = Instance.new("Model"); tm.Name = "Tunnel"; tm.Parent = m
	CK.tunnel(MR, "Spur_CrystalCave", pts, 14, tm)
	local tun = tm:FindFirstChild("Tunnels")
	local portal = tun and tun:FindFirstChild("Portal")
	do local t0 = V(s0.tan.X, 0, s0.tan.Z).Unit local np = V(-t0.Z, 0, t0.X) if np:Dot(inward) < 0 then np = -np end CK.roadSign(MR, CK.CRYSTAL.road, Pp, t0, np, "Crystal Cave", m) end
	local cf = CFrame.lookAt(E, E + inward)
	local function LL(x, y, z) return cf * CFrame.new(x, y, -z) end
	T:FillBlock(LL(0, 11, 34), V(56, 28, 70), M.Air)
	T:FillBlock(LL(0, -5, 34), V(56, 6, 70), M.Basalt)
	T:FillBlock(LL(0, 6, -10), V(20, 18, 24), M.Air)
	T:FillBlock(LL(0, -5, -10), V(20, 6, 24), M.Basalt)
	-- an underground pool at the far end
	T:FillBlock(LL(0, -4.5, 56), V(40, 9, 20), M.Air)
	T:FillBlock(LL(0, -12, 56), V(40, 6, 20), M.Basalt)
	T:FillBlock(LL(0, -5, 56), V(40, 8, 20), M.Water)
	local b = Instance.new("Model"); b.Name = "Crystals"; b.Parent = m
	local rng = Random.new(4242)
	local cols = { Color3.fromRGB(170, 90, 255), Color3.fromRGB(80, 220, 255), Color3.fromRGB(255, 110, 210) }
	for i = 1, 34 do
		local side = rng:NextNumber() < 0.5 and -1 or 1
		local x = side * rng:NextNumber(14, 26)
		local z = rng:NextNumber(2, 66)
		local h = rng:NextNumber(3, 10)
		local col = cols[rng:NextInteger(1, #cols)]
		local pc = LL(x, h / 2 - 0.5, z) * CFrame.Angles(math.rad(rng:NextNumber(-25, 25)), rng:NextNumber(0, 6), math.rad(rng:NextNumber(-25, 25)))
		local cr = P("Crystal", V(h * 0.28, h, h * 0.28), pc, col, M.Neon, b, { t = 0.15 })
		if i % 4 == 0 then local l = CK.light(cr, 22, 1.2); l.Color = col end
	end
	for i = 1, 14 do
		local x, z = rng:NextNumber(-24, 24), rng:NextNumber(4, 64)
		local h = rng:NextNumber(2, 6)
		P("RoofCrystal", V(h * 0.3, h, h * 0.3), LL(x, 25 - h / 2, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), cols[rng:NextInteger(1, #cols)], M.Neon, b, { t = 0.15, nc = true })
	end
	local ms = P("Sign", V(12, 2.4, 0.4), LL(0, 15, -1), Color3.fromRGB(50, 30, 80), M.SmoothPlastic, b)
	CK.sign(ms, "Crystal Cave", Enum.NormalId.Back)
	return m
end

-- lookout at the end of a peak road (round 26 style: cobbled pad on a rock base, wall, benches, telescope, board)
function CK.lookout(MR, roadName, peak, title)
	local S = MR.roads[roadName].S
	local e = S[#S]
	local tan = V(e.tan.X, 0, e.tan.Z).Unit
	local y, R = e.y, 20
	local c = V(e.pos.X, 0, e.pos.Z) + tan * (R - 4)
	local out2 = c - V(peak.X, 0, peak.Z); out2 = V(out2.X, 0, out2.Z).Unit
	local below = {}
	for _, s in ipairs(S) do if y - s.y > 6 and (V(s.pos.X, 0, s.pos.Z) - c).Magnitude < 90 then below[#below + 1] = s end end
	local Rmax = R + 40
	for x = math.floor((c.X - Rmax) / 4) * 4 + 2, c.X + Rmax, 4 do
		for z = math.floor((c.Z - Rmax) / 4) * 4 + 2, c.Z + Rmax, 4 do
			local d = (V(x, 0, z) - c).Magnitude
			if d < Rmax then
				local target = y - 2 - math.max(0, d - R) * 1.3
				local g = MR.hGraded(x, z)
				if target > g + 0.5 then
					local ok = true
					for _, s in ipairs(below) do if (V(s.pos.X, 0, s.pos.Z) - V(x, 0, z)).Magnitude < 16 and target > s.y + 4 then ok = false break end end
					if ok then T:FillBlock(CFrame.new(x, (g - 4 + target) / 2, z), V(4, target - g + 4, 4), M.Rock) end
				end
				if d < R - 1 then T:FillBlock(CFrame.new(x, y + 14, z), V(4, 28, 4), M.Air) end
			end
		end
		task.wait()
	end
	T:FillCylinder(CFrame.new(c.X, y - 3, c.Z), 2, R, M.Cobblestone)
	MR.pressRoad(roadName)
	local L2 = MR.folder():FindFirstChild("Lookouts")
	if not L2 then L2 = Instance.new("Folder"); L2.Name = "Lookouts"; L2.Parent = MR.folder() end
	local old = L2:FindFirstChild(roadName .. "_Lookout") if old then old:Destroy() end
	local m = Instance.new("Model"); m.Name = roadName .. "_Lookout"
	local stone = Color3.fromRGB(128, 124, 116)
	local base = math.atan2(out2.Z, out2.X)
	for i = 0, 13 do
		local a0 = base - math.rad(115) + i * math.rad(230) / 14
		local a1 = a0 + math.rad(230) / 14
		local p0 = c + V(math.cos(a0), 0, math.sin(a0)) * (R - 1.5)
		local p1 = c + V(math.cos(a1), 0, math.sin(a1)) * (R - 1.5)
		local mid = (p0 + p1) / 2
		local ccf = CFrame.lookAt(V(mid.X, y + 1.25, mid.Z), V(p1.X, y + 1.25, p1.Z))
		P("Wall", V(1.8, 3.5, (p1 - p0).Magnitude + 0.4), ccf * CFrame.new(0, -0.5, 0), stone, M.Slate, m)
		P("WallTop", V(2.2, 0.5, (p1 - p0).Magnitude + 0.4), ccf * CFrame.new(0, 1.45, 0), Color3.fromRGB(150, 146, 138), M.Slate, m)
	end
	local side = V(-out2.Z, 0, out2.X)
	for _, s in ipairs({ -1, 1 }) do
		local bp = c + out2 * (R - 7) + side * s * 6
		local bcf = CFrame.lookAt(V(bp.X, y, bp.Z), V(bp.X, y, bp.Z) + out2)
		P("Seat", V(6, 0.4, 1.8), bcf * CFrame.new(0, 1.6, 0), C.wood, M.WoodPlanks, m)
		P("Back", V(6, 1.6, 0.3), bcf * CFrame.new(0, 2.6, 1), C.wood, M.WoodPlanks, m)
	end
	local bp = c - tan * 2 + V(-tan.Z, 0, tan.X) * (R - 5)
	local bcf = CFrame.lookAt(V(bp.X, y, bp.Z), V(bp.X, y, bp.Z) - tan)
	for _, x in ipairs({ -2.2, 2.2 }) do P("Post", V(0.4, 4.5, 0.4), bcf * CFrame.new(x, 2.25, 0), C.wood, M.Wood, m) end
	local board = P("Board", V(5, 3, 0.3), bcf * CFrame.new(0, 4, 0), Color3.fromRGB(40, 70, 55), M.SmoothPlastic, m)
	CK.sign(board, title .. "\nEnjoy the view!", Enum.NormalId.Front)
	m.Parent = L2
	return m
end

function CK.buildPike(MR)
	CK.lookout(MR, "SouthPikeRoad", CK.PIKE_PEAK, "South Pike Lookout")
	for _, n in ipairs({ "museum", "lodge", "glider", "tower", "fondue", "crystal" }) do CK[n](MR); task.wait() end
end

function CK.buildAll(MR)
	local list = { "cafe", "hotel", "rescue", "skywalk", "pods", "observatory", "mine" }
	for _, n in ipairs(list) do CK[n](MR); task.wait() end
end

return CK
