-- Landmark kit: simple low-part buildings and props for Timberline Forest (town house style). Studio only (Luau).
local K = {}
local T = workspace.Terrain
local CS = game:GetService("CollectionService")
local A = game.ServerStorage.ForestAssets

K.C = {
	wood = Color3.fromRGB(124, 88, 58), darkWood = Color3.fromRGB(86, 64, 46), oldWood = Color3.fromRGB(92, 82, 70),
	log = Color3.fromRGB(110, 78, 50), logEnd = Color3.fromRGB(170, 135, 95), plank = Color3.fromRGB(160, 120, 80),
	stone = Color3.fromRGB(128, 126, 120), darkStone = Color3.fromRGB(92, 92, 90), roofRed = Color3.fromRGB(120, 60, 45),
	roofGreen = Color3.fromRGB(60, 82, 60), roofGrey = Color3.fromRGB(72, 72, 76), roofBrown = Color3.fromRGB(80, 60, 45),
	trim = Color3.fromRGB(230, 225, 210), glass = Color3.fromRGB(140, 185, 215), hole = Color3.fromRGB(20, 18, 16),
	metal = Color3.fromRGB(90, 90, 95), rust = Color3.fromRGB(130, 70, 40), tyre = Color3.fromRGB(28, 28, 30),
	canvas = Color3.fromRGB(196, 180, 140), white = Color3.fromRGB(240, 240, 240),
}
local C = K.C
local M = Enum.Material

function K.P(parent, name, size, cf, mat, col, opt)
	local p = Instance.new("Part")
	p.Name = name p.Size = size p.CFrame = cf p.Anchored = true
	p.Material = mat or M.SmoothPlastic p.Color = col or C.wood
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	if opt == "deco" then p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	elseif opt == "nocol" then p.CanCollide = false p.CanTouch = false end
	p.Parent = parent
	return p
end
function K.W(parent, name, size, cf, mat, col, opt)
	local p = Instance.new("WedgePart")
	p.Name = name p.Size = size p.CFrame = cf p.Anchored = true
	p.Material = mat or M.SmoothPlastic p.Color = col or C.wood
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	if opt == "deco" then p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false end
	p.Parent = parent
	return p
end
function K.Cyl(parent, name, len, d, cf, mat, col, opt)
	local p = K.P(parent, name, Vector3.new(len, d, d), cf, mat, col, opt)
	p.Shape = Enum.PartType.Cylinder
	return p
end
local P, W, Cyl = K.P, K.W, K.Cyl

local rpT = RaycastParams.new()
rpT.FilterType = Enum.RaycastFilterType.Include
rpT.FilterDescendantsInstances = {T}
function K.gy(x, z)
	local r = workspace:Raycast(Vector3.new(x, 1500, z), Vector3.new(0, -3000, 0), rpT)
	return r and r.Position.Y or 0, r and r.Material, r and r.Normal
end
function K.at(x, z, yaw, dy)
	local y = K.gy(x, z)
	return CFrame.new(x, y + (dy or 0), z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
end
function K.footprint(cf, w, d)
	local lo, hi = 1e9, -1e9
	for _, sx in ipairs({-0.5, 0, 0.5}) do
		for _, sz in ipairs({-0.5, 0, 0.5}) do
			local p = cf * Vector3.new(sx * w, 0, sz * d)
			local y = K.gy(p.X, p.Z)
			lo = math.min(lo, y) hi = math.max(hi, y)
		end
	end
	return lo, hi
end
function K.site(x, z, yaw, w, d)
	local cf0 = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw), 0)
	local lo, hi = K.footprint(cf0, w, d)
	return cf0 + Vector3.new(0, hi, 0), hi - lo
end

local BASE = {}
function K.asset(parent, name, cf, scale, collide)
	local tp = A:FindFirstChild(name)
	if not tp then return end
	if not BASE[name] then
		BASE[name] = tp.Size
		local N = _G.FNat
		if N then for _, d in pairs(N.TYPES) do if d.name == name then BASE[name] = d.size end end end
	end
	local p = tp:Clone()
	p.Size = BASE[name] * scale
	p.CFrame = cf * CFrame.new(0, p.Size.Y * 0.4, 0)
	p.Anchored = true
	if collide then p.CanCollide = true p.CanQuery = true p.CollisionFidelity = Enum.CollisionFidelity.Hull
	else p.CanCollide = false p.CanQuery = false end
	p.CanTouch = false
	p.Parent = parent
	return p
end

function K.gable(parent, cf, w, d, h, o)
	o = o or {}
	local m = Instance.new("Model") m.Name = o.name or "House" m.Parent = parent
	local trim = o.trim or C.trim
	local wallC, wallM = o.wall or C.wood, o.wallMat or M.WoodPlanks
	local lo = K.footprint(cf, w + 1, d + 1)
	local found = math.max(1, cf.Y - lo + 1)
	P(m, "Foundation", Vector3.new(w + 0.6, found, d + 0.6), cf * CFrame.new(0, -found / 2 + 0.5, 0), M.Concrete, o.foundCol or C.darkStone)
	P(m, "Walls", Vector3.new(w, h, d), cf * CFrame.new(0, 0.5 + h / 2, 0), wallM, wallC)
	local rh = o.roofH or d * 0.38
	local top = 0.5 + h
	local ov = 0.8
	local roofC, roofM = o.roof or C.roofRed, o.roofMat or M.Slate
	if o.broken then
		W(m, "Roof", Vector3.new(w + ov, rh, d / 2 + ov), cf * CFrame.new(0, top + rh / 2, -(d / 2 + ov) / 2), roofM, roofC)
		local keep = w * 0.45
		W(m, "Roof", Vector3.new(keep, rh, d / 2 + ov), cf * CFrame.new(-(w + ov) / 2 + keep / 2, top + rh / 2, (d / 2 + ov) / 2) * CFrame.Angles(0, math.pi, 0), roofM, roofC)
		local slope = math.atan2(rh, d / 2)
		local rl = math.sqrt(rh * rh + (d / 2) ^ 2)
		for i = 1, 3 do
			local x = -(w + ov) / 2 + keep + (w - keep) * i / 4
			P(m, "Rafter", Vector3.new(0.6, 0.6, rl), cf * CFrame.new(x, top + rh / 2, d / 4) * CFrame.Angles(slope, 0, 0), M.Wood, C.oldWood)
		end
	else
		W(m, "Roof", Vector3.new(w + ov, rh, d / 2 + ov), cf * CFrame.new(0, top + rh / 2, -(d / 2 + ov) / 2), roofM, roofC)
		W(m, "Roof", Vector3.new(w + ov, rh, d / 2 + ov), cf * CFrame.new(0, top + rh / 2, (d / 2 + ov) / 2) * CFrame.Angles(0, math.pi, 0), roofM, roofC)
		P(m, "Ridge", Vector3.new(w + ov + 0.2, 0.4, 0.7), cf * CFrame.new(0, top + rh + 0.1, 0), M.SmoothPlastic, roofC:Lerp(Color3.new(0, 0, 0), 0.25))
	end
	local dx = o.doorX or 0
	if o.door ~= false then
		P(m, "DoorFrame", Vector3.new(4.4, 8, 0.3), cf * CFrame.new(dx, 0.5 + 4, -d / 2 - 0.1), M.SmoothPlastic, o.broken and C.oldWood or trim, "deco")
		if o.broken then
			P(m, "Door", Vector3.new(3.4, 7.2, 0.3), cf * CFrame.new(dx + 0.6, 0.5 + 3.4, -d / 2 - 0.9) * CFrame.Angles(0, math.rad(35), math.rad(4)), M.WoodPlanks, C.oldWood, "deco")
			P(m, "Doorway", Vector3.new(3.4, 7.2, 0.2), cf * CFrame.new(dx, 0.5 + 3.6, -d / 2 - 0.2), M.SmoothPlastic, C.hole, "deco")
		else
			P(m, "Door", Vector3.new(3.4, 7.2, 0.3), cf * CFrame.new(dx, 0.5 + 3.6, -d / 2 - 0.2), M.Wood, o.doorCol or C.darkWood, "deco")
		end
		P(m, "Step", Vector3.new(5, 0.6, 2), cf * CFrame.new(dx, 0.3, -d / 2 - 1.2), M.Concrete, C.stone)
	end
	local function window(lcf, ww, wh)
		P(m, "WindowFrame", Vector3.new(ww + 0.8, wh + 0.8, 0.2), lcf * CFrame.new(0, 0, -0.05), M.SmoothPlastic, o.broken and C.oldWood or trim, "deco")
		if o.broken then
			P(m, "Window", Vector3.new(ww, wh, 0.2), lcf * CFrame.new(0, 0, -0.12), M.SmoothPlastic, C.hole, "deco")
			P(m, "Board", Vector3.new(ww + 1.4, 0.7, 0.2), lcf * CFrame.new(0, 0.4, -0.25) * CFrame.Angles(0, 0, math.rad(12)), M.WoodPlanks, C.oldWood, "deco")
		else
			P(m, "Glass", Vector3.new(ww, wh, 0.2), lcf * CFrame.new(0, 0, -0.12), M.Glass, o.lit and Color3.fromRGB(215, 195, 150) or C.glass, "deco")
		end
	end
	local wy = 0.5 + math.min(h * 0.55, 5.2)
	local nf = o.windows or 2
	for i = 1, nf do
		local x = -w / 2 + w * i / (nf + 1)
		if math.abs(x - dx) > 3.4 then window(cf * CFrame.new(x, wy, -d / 2), 3.6, 3.6) end
	end
	for _, side in ipairs({-1, 1}) do
		window(cf * CFrame.new(side * w / 2, wy, 0) * CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.Angles(0, math.pi, 0), 3.6, 3.6)
	end
	if h > 13 then
		for i = 1, nf do
			local x = -w / 2 + w * i / (nf + 1)
			window(cf * CFrame.new(x, 0.5 + h * 0.78, -d / 2), 3.2, 3.2)
		end
	end
	if o.chimney then
		P(m, "Chimney", Vector3.new(2.4, rh + 3, 2.4), cf * CFrame.new(w * 0.3, top + (rh + 3) / 2, d * 0.15), M.Brick, o.chimneyCol or C.darkStone)
	end
	if o.porch then
		local pd = 5
		P(m, "Porch", Vector3.new(w * 0.7, 0.6, pd), cf * CFrame.new(0, 0.8, -d / 2 - pd / 2), M.WoodPlanks, C.plank)
		for _, sx in ipairs({-1, 1}) do
			P(m, "PorchPost", Vector3.new(0.6, h * 0.62, 0.6), cf * CFrame.new(sx * (w * 0.35 - 0.5), 0.8 + h * 0.31, -d / 2 - pd + 0.5), M.Wood, C.darkWood)
		end
		P(m, "PorchRoof", Vector3.new(w * 0.7 + 1, 0.5, pd + 0.6), cf * CFrame.new(0, 0.8 + h * 0.62 + 0.2, -d / 2 - pd / 2) * CFrame.Angles(math.rad(-8), 0, 0), roofM, roofC)
	end
	if o.light and false then -- no night in this game: lights only made yellow pools in daylight
		local l = Instance.new("PointLight") l.Range = 14 l.Brightness = 0.9 l.Color = Color3.fromRGB(255, 200, 140) l.Shadows = false
		l.Parent = m.Walls
	end
	return m
end

function K.cabin(parent, cf, w, d, o)
	o = o or {}
	local h = o.h or 10
	local m = K.gable(parent, cf, w, d, h, {name = o.name or "Cabin", wall = C.log, wallMat = M.Wood, roof = o.roof or C.roofBrown, roofMat = M.WoodPlanks, porch = true, chimney = true, chimneyCol = C.stone, windows = 2, trim = C.darkWood, lit = o.lit, light = o.light, doorCol = C.darkWood})
	for _, sx in ipairs({-1, 1}) do
		for _, sz in ipairs({-1, 1}) do
			Cyl(m, "CornerLog", h + 1, 1.6, cf * CFrame.new(sx * w / 2, 0.5 + (h + 1) / 2, sz * d / 2) * CFrame.Angles(0, 0, math.pi / 2), M.Wood, C.logEnd)
		end
	end
	return m
end

function K.tent(parent, cf, col, size)
	local s = size or 1
	local m = Instance.new("Model") m.Name = "Tent" m.Parent = parent
	local w, h, d = 7 * s, 5 * s, 9 * s
	W(m, "Side", Vector3.new(d, h, w / 2), cf * CFrame.new(0, h / 2, -w / 4), M.Fabric, col)
	W(m, "Side", Vector3.new(d, h, w / 2), cf * CFrame.new(0, h / 2, w / 4) * CFrame.Angles(0, math.pi, 0), M.Fabric, col)
	P(m, "Flap", Vector3.new(0.2, h * 0.7, w * 0.25), cf * CFrame.new(-d / 2 - 0.05, h * 0.35, 0), M.Fabric, col:Lerp(Color3.new(0, 0, 0), 0.45), "deco")
	P(m, "Sheet", Vector3.new(d + 1.5, 0.2, w + 1), cf * CFrame.new(0, 0.1, 0), M.Fabric, Color3.fromRGB(70, 80, 60), "deco")
	return m
end

function K.campfire(parent, cf, lit)
	local m = Instance.new("Model") m.Name = "Campfire" m.Parent = parent
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2
		P(m, "Stone", Vector3.new(1.3, 0.9, 1.1), cf * CFrame.new(math.cos(a) * 2.6, 0.35, math.sin(a) * 2.6) * CFrame.Angles(0, a + 0.4, math.rad(8)), M.Slate, C.darkStone, "deco")
	end
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2
		Cyl(m, "Log", 3.6, 0.7, cf * CFrame.new(math.cos(a) * 0.5, 0.6, math.sin(a) * 0.5) * CFrame.Angles(0, a, math.rad(25)), M.Wood, C.log, "deco")
	end
	local core = P(m, "FireCore", Vector3.new(1, 1, 1), cf * CFrame.new(0, 1, 0), M.SmoothPlastic, C.hole, "deco")
	core.Transparency = 1
	if lit ~= false then
		local f = Instance.new("Fire") f.Size = 3.5 f.Heat = 6 f.Color = Color3.fromRGB(255, 140, 40) f.SecondaryColor = Color3.fromRGB(255, 70, 20) f.Parent = core
		local l = Instance.new("PointLight") l.Range = 10 l.Brightness = 0.6 l.Color = Color3.fromRGB(255, 160, 80) l.Shadows = false l.Parent = core
	end
	return m
end

function K.logPile(parent, cf, len, rows, dia)
	local m = Instance.new("Model") m.Name = "LogPile" m.Parent = parent
	dia = dia or 2.4
	local n = rows
	for r = 0, rows - 1 do
		for i = 0, n - 1 do
			local z = (i - (n - 1) / 2) * dia
			Cyl(m, "Log", len, dia, cf * CFrame.new(0, dia / 2 + r * dia * 0.86, z), M.Wood, (i + r) % 2 == 0 and C.log or C.wood)
		end
		n -= 1
	end
	return m
end

function K.bench(parent, cf)
	local m = Instance.new("Model") m.Name = "Bench" m.Parent = parent
	P(m, "Seat", Vector3.new(6, 0.4, 1.8), cf * CFrame.new(0, 1.8, 0), M.WoodPlanks, C.plank)
	P(m, "Back", Vector3.new(6, 1.6, 0.3), cf * CFrame.new(0, 2.9, 0.85) * CFrame.Angles(math.rad(-10), 0, 0), M.WoodPlanks, C.plank, "deco")
	for _, sx in ipairs({-2.5, 2.5}) do P(m, "Leg", Vector3.new(0.4, 1.8, 1.6), cf * CFrame.new(sx, 0.9, 0), M.Metal, C.metal, "deco") end
	return m
end

function K.picnic(parent, cf)
	local m = Instance.new("Model") m.Name = "PicnicTable" m.Parent = parent
	P(m, "Top", Vector3.new(7, 0.4, 3), cf * CFrame.new(0, 2.8, 0), M.WoodPlanks, C.plank)
	for _, sz in ipairs({-2.6, 2.6}) do P(m, "Seat", Vector3.new(7, 0.3, 1.2), cf * CFrame.new(0, 1.6, sz), M.WoodPlanks, C.plank) end
	for _, sx in ipairs({-2.8, 2.8}) do P(m, "Frame", Vector3.new(0.4, 2.6, 6), cf * CFrame.new(sx, 1.3, 0), M.Wood, C.darkWood, "deco") end
	return m
end

function K.lamp(parent, cf, on)
	local m = Instance.new("Model") m.Name = "Lamp" m.Parent = parent
	P(m, "Post", Vector3.new(0.5, 8, 0.5), cf * CFrame.new(0, 4, 0), M.Wood, C.darkWood)
	P(m, "Arm", Vector3.new(0.3, 0.3, 1.6), cf * CFrame.new(0, 7.6, -0.7), M.Metal, C.metal, "deco")
	local g = P(m, "Lantern", Vector3.new(0.9, 1.2, 0.9), cf * CFrame.new(0, 6.9, -1.4), on == false and M.Glass or M.Neon, Color3.fromRGB(255, 205, 130), "deco")
	if on ~= false then
	end
	return m
end

function K.fence(parent, a, b, broken, col)
	local m = Instance.new("Model") m.Name = "Fence" m.Parent = parent
	col = col or C.oldWood
	local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local len = d.Magnitude
	local n = math.max(1, math.floor(len / 8 + 0.5))
	local rng = Random.new(math.floor(a.X * 7 + a.Z * 13))
	local prev
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		local y = K.gy(p.X, p.Z)
		local here = Vector3.new(p.X, y, p.Z)
		local tilt = broken and math.rad(rng:NextNumber(-12, 12)) or 0
		P(m, "FencePost", Vector3.new(0.5, 3.6, 0.5), CFrame.new(here + Vector3.new(0, 1.6, 0)) * CFrame.Angles(tilt, 0, tilt * 0.5), M.Wood, col)
		if prev and not (broken and rng:NextNumber() < 0.35) then
			for _, ry in ipairs({1.2, 2.6}) do
				local s, e = prev + Vector3.new(0, ry, 0), here + Vector3.new(0, ry, 0)
				P(m, "Rail", Vector3.new(0.25, 0.4, (e - s).Magnitude), CFrame.lookAt((s + e) / 2, e), M.Wood, col)
			end
		end
		prev = here
	end
	return m
end

function K.truck(parent, cf, col, logs)
	local m = Instance.new("Model") m.Name = "LogTruck" m.Parent = parent
	P(m, "Chassis", Vector3.new(7, 1.2, 30), cf * CFrame.new(0, 2.6, 0), M.Metal, C.metal)
	P(m, "Cab", Vector3.new(7.6, 6, 7.5), cf * CFrame.new(0, 6.2, -10.5), M.SmoothPlastic, col)
	P(m, "Hood", Vector3.new(7.2, 3, 4), cf * CFrame.new(0, 4.6, -16), M.SmoothPlastic, col)
	P(m, "Windscreen", Vector3.new(6.6, 2.6, 0.2), cf * CFrame.new(0, 7.6, -14.3) * CFrame.Angles(math.rad(-10), 0, 0), M.Glass, Color3.fromRGB(40, 50, 60), "deco")
	P(m, "Grille", Vector3.new(6, 2.2, 0.2), cf * CFrame.new(0, 4.6, -18.05), M.DiamondPlate, C.metal, "deco")
	P(m, "Exhaust", Vector3.new(0.6, 7, 0.6), cf * CFrame.new(3.6, 8, -6.6), M.Metal, C.metal, "deco")
	for _, z in ipairs({-14, 4, 9.5}) do
		for _, sx in ipairs({-1, 1}) do
			Cyl(m, "Wheel", 1.6, 4, cf * CFrame.new(sx * 3.4, 2, z), M.SmoothPlastic, C.tyre)
		end
	end
	for _, z in ipairs({-5, 3, 11}) do
		for _, sx in ipairs({-1, 1}) do P(m, "Stake", Vector3.new(0.4, 5, 0.4), cf * CFrame.new(sx * 3.4, 5.6, z), M.Metal, C.metal, "deco") end
	end
	if logs ~= false then
		local cfl = cf * CFrame.new(0, 3.2, 3) * CFrame.Angles(0, math.pi / 2, 0)
		K.logPile(m, cfl, 21, 3, 2.1).Name = "Load"
	end
	return m
end

function K.sign(parent, cf, title, sub)
	local m = Instance.new("Model") m.Name = "Sign_" .. title:gsub("%W", "") m.Parent = parent
	for _, sx in ipairs({-4.5, 4.5}) do
		P(m, "Post", Vector3.new(0.9, 9, 0.9), cf * CFrame.new(sx, 3.5, -0.75), M.Wood, Color3.fromRGB(110, 82, 58))
	end
	local b = P(m, "Board", Vector3.new(11, 4.4, 0.6), cf * CFrame.new(0, 6.4, 0), M.WoodPlanks, Color3.fromRGB(96, 70, 48))
	local gui = Instance.new("SurfaceGui") gui.Face = Enum.NormalId.Back gui.CanvasSize = Vector2.new(440, 176) gui.LightInfluence = 1 gui.Parent = b
	local t1 = Instance.new("TextLabel") t1.BackgroundTransparency = 1 t1.Size = UDim2.new(1, -20, sub and 0.58 or 0.9, 0) t1.Position = UDim2.new(0, 10, 0, 6)
	t1.Font = Enum.Font.GothamBold t1.TextScaled = true t1.TextColor3 = Color3.fromRGB(245, 235, 210) t1.Text = title t1.Parent = gui
	if sub then
		local t2 = Instance.new("TextLabel") t2.BackgroundTransparency = 1 t2.Size = UDim2.new(1, -20, 0.3, 0) t2.Position = UDim2.new(0, 10, 0.64, 0)
		t2.Font = Enum.Font.GothamMedium t2.TextScaled = true t2.TextColor3 = Color3.fromRGB(225, 210, 180) t2.Text = sub t2.Parent = gui
	end
	return m
end

function K.cull(m, x, z, r, view, perf)
	m:SetAttribute("CullPos", Vector3.new(x, 0, z))
	m:SetAttribute("CullRadius", r)
	m:SetAttribute("CullView", view or 1500)
	if perf then m:SetAttribute("PerfView", perf) end
	CS:AddTag(m, "FarCull")
end

function K.root(name)
	local tl = workspace.Timberline
	local f = tl:FindFirstChild("Landmarks")
	if not f then f = Instance.new("Folder") f.Name = "Landmarks" f.Parent = tl end
	local old = f:FindFirstChild(name)
	if old then old:Destroy() end
	local m = Instance.new("Model") m.Name = name
	return m, f
end

function K.clearCircle(x, z, r)
	local n = 0
	for _, cell in ipairs(workspace.Timberline.Nature:GetChildren()) do
		for _, grp in ipairs(cell:GetChildren()) do
			for _, p in ipairs(grp:GetChildren()) do
				if p:IsA("BasePart") then
					local dx, dz = p.Position.X - x, p.Position.Z - z
					if dx * dx + dz * dz < r * r then p:Destroy() n += 1 end
				end
			end
		end
	end
	return n
end

return K
