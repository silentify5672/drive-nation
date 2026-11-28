-- ForestDetail (28 Nov): small scattered scenes that make Timberline Forest feel lived in.
-- Abandoned camps, hunter stands, rusty wrecks, fallen giant trees, boulders, woodpiles, hermit cabins,
-- beehives, old wagons, cairns, mushroom rings, lost picnics, viewpoint benches, fishing spots, canoes,
-- fingerpost signs at junctions and wildlife. Needs LMKit (K), ForestGen (G), ForestNature (N). Studio only.
local FD = {}
local K, G, N
local C
local M = Enum.Material
local CS = game:GetService("CollectionService")
local V3, V2 = Vector3.new, Vector2.new

function FD.setup(k, g, n) K, G, N = k, g, n C = K.C return FD end

local function root()
	local tl = workspace.Timberline
	local f = tl:FindFirstChild("Detail")
	if not f then f = Instance.new("Folder") f.Name = "Detail" f.Parent = tl end
	return f
end
FD.root = root

local function cull(m, pos, r, view, perf)
	m:SetAttribute("CullPos", V3(pos.X, 0, pos.Z))
	m:SetAttribute("CullRadius", r)
	m:SetAttribute("CullView", view or 900)
	m:SetAttribute("PerfView", perf or 450)
	CS:AddTag(m, "FarCull")
end
FD.cull = cull

local function clearAround(x, z, r)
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
FD.clearAround = clearAround

local P, W, Cyl = function(...) return K.P(...) end, function(...) return K.W(...) end, function(...) return K.Cyl(...) end

local S = {}

function S.camp(m, cf, rng)
	local cols = {Color3.fromRGB(150, 110, 70), Color3.fromRGB(110, 120, 90), Color3.fromRGB(150, 70, 55), Color3.fromRGB(90, 110, 140)}
	K.tent(m, cf * CFrame.new(-6, 0, 2) * CFrame.Angles(0, math.rad(rng:NextNumber(-20, 20)), 0), cols[rng:NextInteger(1, 4)]:Lerp(Color3.fromRGB(160, 150, 130), 0.3), 1)
	K.campfire(m, cf * CFrame.new(5, 0, -2), false)
	for _, a in ipairs({0.3, 2.2}) do
		local p = cf * CFrame.new(5 + math.cos(a) * 5, 0, -2 + math.sin(a) * 5)
		local y = K.gy(p.X, p.Z)
		Cyl(m, "SeatLog", 5, 1.3, CFrame.new(p.X, y + 0.5, p.Z) * CFrame.Angles(0, -a, 0), M.Wood, C.log)
	end
	P(m, "Cooler", V3(2.4, 1.6, 1.6), cf * CFrame.new(-1, 0.8, -4) * CFrame.Angles(0, 0.4, 0), M.SmoothPlastic, Color3.fromRGB(60, 110, 170))
	P(m, "Backpack", V3(1.4, 1.8, 1), cf * CFrame.new(-3, 0.9, -1) * CFrame.Angles(0.2, 0.8, 0), M.Fabric, Color3.fromRGB(170, 70, 40), "deco")
end

function S.hunterStand(m, cf, rng)
	local h = 12
	for _, sx in ipairs({-2.6, 2.6}) do for _, sz in ipairs({-2.6, 2.6}) do
		P(m, "Leg", V3(0.7, h + 1, 0.7), cf * CFrame.new(sx * 1.1, (h + 1) / 2 - 0.5, sz * 1.1) * CFrame.Angles(math.rad(-sz * 1.5), 0, math.rad(sx * 1.5)), M.Wood, C.darkWood)
	end end
	P(m, "Floor", V3(6.4, 0.5, 6.4), cf * CFrame.new(0, h, 0), M.WoodPlanks, C.oldWood)
	for _, s in ipairs({{0, 3, 6.4, 0.4}, {3, 0, 0.4, 6.4}, {-3, 0, 0.4, 6.4}}) do
		P(m, "Wall", V3(s[3], 2.4, s[4]), cf * CFrame.new(s[1], h + 1.4, s[2]), M.WoodPlanks, C.oldWood)
	end
	P(m, "Roof", V3(7.2, 0.4, 7.2), cf * CFrame.new(0, h + 5, 0.4) * CFrame.Angles(math.rad(8), 0, 0), M.CorrodedMetal, Color3.fromRGB(90, 96, 80))
	for _, sx in ipairs({-3, 3}) do P(m, "RoofPost", V3(0.4, 4, 0.4), cf * CFrame.new(sx, h + 2.6, 2.8), M.Wood, C.darkWood, "deco") end
	for k = 1, 5 do P(m, "Rung", V3(2.2, 0.3, 0.3), cf * CFrame.new(0, k * 2.2, -3.4), M.Wood, C.darkWood, "deco") end
	for _, sx in ipairs({-1, 1}) do P(m, "Rail", V3(0.3, h, 0.3), cf * CFrame.new(sx, h / 2, -3.4), M.Wood, C.darkWood, "deco") end
end

function S.wreck(m, cf, rng)
	local col = ({Color3.fromRGB(130, 70, 40), Color3.fromRGB(95, 110, 100), Color3.fromRGB(120, 100, 70), Color3.fromRGB(80, 80, 95)})[rng:NextInteger(1, 4)]
	local c = cf * CFrame.new(0, -0.5, 0) * CFrame.Angles(math.rad(rng:NextNumber(-3, 3)), 0, math.rad(rng:NextNumber(-6, 6)))
	P(m, "Body", V3(7, 2.6, 15), c * CFrame.new(0, 2.1, 0), M.CorrodedMetal, col)
	P(m, "Cabin", V3(6.4, 2.2, 7), c * CFrame.new(0, 4.5, 1), M.CorrodedMetal, col)
	P(m, "Windows", V3(6.5, 1.6, 6.6), c * CFrame.new(0, 4.6, 1), M.SmoothPlastic, C.hole, "deco")
	local missing = rng:NextInteger(1, 4)
	local k = 0
	for _, z in ipairs({-5, 5}) do for _, sx in ipairs({-1, 1}) do
		k += 1
		if k ~= missing then Cyl(m, "Wheel", 1.2, 2.8, c * CFrame.new(sx * 3.3, 0.9, z), M.SmoothPlastic, C.tyre) end
	end end
	P(m, "Hood", V3(6.6, 0.3, 4), c * CFrame.new(0, 4, -6.4) * CFrame.Angles(math.rad(-35), 0, 0), M.CorrodedMetal, col, "deco")
	K.asset(m, "Bush", c * CFrame.new(3.8, 0, 4), rng:NextNumber(1, 1.4))
	K.asset(m, "Fern", c * CFrame.new(-3.6, 0, -3), 1.2)
end

function S.fallenGiant(m, cf, rng)
	local len, d = rng:NextNumber(30, 42), rng:NextNumber(3.2, 4.4)
	local p0 = cf * V3(-len / 2, 0, 0)
	local p1 = cf * V3(len / 2, 0, 0)
	local y0, y1 = K.gy(p0.X, p0.Z), K.gy(p1.X, p1.Z)
	local a, b = V3(p0.X, y0 + d * 0.35, p0.Z), V3(p1.X, y1 + d * 0.35, p1.Z)
	Cyl(m, "Trunk", (b - a).Magnitude, d, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), M.Wood, C.log)
	Cyl(m, "RootPlate", 1.6, d * 2.6, CFrame.lookAt(a, b) * CFrame.new(0, d * 0.4, 0.6) * CFrame.Angles(0, math.rad(90), 0), M.Ground, Color3.fromRGB(95, 75, 55))
	for k = 1, 3 do
		local t = 0.65 + k * 0.08
		local q = a:Lerp(b, t)
		Cyl(m, "Branch", rng:NextNumber(5, 8), d * 0.25, CFrame.new(q) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), math.rad(rng:NextNumber(20, 60))), M.Wood, C.log, "deco")
	end
	K.asset(m, "Mushrooms", CFrame.new(a:Lerp(b, 0.3) - V3(0, d * 0.35, 0)) * CFrame.new(0, 0, d * 0.6), 1.3)
	K.asset(m, "Fern", CFrame.new(a:Lerp(b, 0.5) - V3(0, d * 0.35, 0)) * CFrame.new(0, 0, -d * 0.7), 1.3)
end

function S.boulders(m, cf, rng)
	for k = 1, rng:NextInteger(3, 6) do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(0, 8)
		local p = cf * V3(math.cos(a) * r, 0, math.sin(a) * r)
		K.asset(m, "Rock", K.at(p.X, p.Z, rng:NextNumber(0, 360)) * CFrame.new(0, -0.6, 0), rng:NextNumber(1.2, 2.8), true)
	end
	K.asset(m, "Fern", cf * CFrame.new(6, 0, 4), 1.2)
end

function S.woodpile(m, cf, rng)
	K.logPile(m, cf * CFrame.Angles(0, math.rad(90), 0), 10, 3, 1.6)
	Cyl(m, "ChopBlock", 1.8, 2.6, cf * CFrame.new(6, 0.9, -2) * CFrame.Angles(0, 0, math.pi / 2), M.Wood, C.logEnd)
	P(m, "AxeHandle", V3(0.3, 2.6, 0.3), cf * CFrame.new(6.3, 2.6, -2) * CFrame.Angles(0, 0, math.rad(-25)), M.Wood, C.plank, "deco")
	P(m, "AxeHead", V3(0.3, 0.8, 1.2), cf * CFrame.new(5.8, 1.9, -2) * CFrame.Angles(0, 0, math.rad(-25)), M.Metal, C.metal, "deco")
	for k = 1, 4 do
		local p = cf * V3(rng:NextNumber(4, 9), 0, rng:NextNumber(-5, 1))
		Cyl(m, "Split", 1.6, 0.8, K.at(p.X, p.Z, rng:NextNumber(0, 360)) * CFrame.new(0, 0.4, 0), M.Wood, C.logEnd, "deco")
	end
end

function S.hermitCabin(m, cf, rng)
	K.cabin(m, cf, 12, 10, {name = "HermitCabin", h = 8, roof = ({C.roofGreen, C.roofBrown, C.roofGrey})[rng:NextInteger(1, 3)]})
	local o = cf * CFrame.new(11, 0, 4)
	local oy = K.gy(o.X, o.Z)
	local ocf = CFrame.new(o.X, oy, o.Z) * (cf - cf.Position)
	P(m, "Outhouse", V3(3.6, 7, 3.6), ocf * CFrame.new(0, 3.5, 0), M.WoodPlanks, C.oldWood)
	W(m, "OuthouseRoof", V3(4.2, 1.2, 4.4), ocf * CFrame.new(0, 7.6, 0), M.WoodPlanks, C.darkWood)
	P(m, "OuthouseDoor", V3(2.4, 5.6, 0.2), ocf * CFrame.new(0, 3, -1.85), M.WoodPlanks, C.darkWood, "deco")
	S.woodpile(m, cf * CFrame.new(-11, 0, 2), rng)
	K.fence(m, cf * V3(-8, 0, -9), cf * V3(8, 0, -9), true, C.oldWood)
end

function S.beehives(m, cf, rng)
	for k = 0, 3 do
		local p = cf * CFrame.new(-6 + k * 4, 0, 0)
		local y = K.gy(p.X, p.Z)
		local b = CFrame.new(p.X, y, p.Z) * (cf - cf.Position)
		P(m, "Stand", V3(3, 1, 3), b * CFrame.new(0, 0.5, 0), M.Wood, C.darkWood)
		P(m, "Hive", V3(2.6, 2.6, 2.6), b * CFrame.new(0, 2.3, 0), M.WoodPlanks, ({Color3.fromRGB(235, 225, 190), Color3.fromRGB(200, 170, 80), Color3.fromRGB(170, 190, 200)})[k % 3 + 1])
		P(m, "Lid", V3(3, 0.4, 3), b * CFrame.new(0, 3.8, 0), M.WoodPlanks, Color3.fromRGB(120, 110, 100))
	end
	for k = 1, 5 do K.asset(m, "Flowers", cf * CFrame.new(rng:NextNumber(-9, 9), 0, rng:NextNumber(3, 8)), rng:NextNumber(1, 1.6)) end
end

function S.wagon(m, cf, rng)
	local c = cf * CFrame.Angles(0, 0, math.rad(rng:NextNumber(4, 10)))
	P(m, "Bed", V3(5, 0.6, 10), c * CFrame.new(0, 2.4, 0), M.WoodPlanks, C.oldWood)
	for _, sx in ipairs({-2.6, 2.6}) do P(m, "Side", V3(0.4, 1.6, 10), c * CFrame.new(sx, 3.4, 0), M.WoodPlanks, C.oldWood) end
	for _, z in ipairs({-3.5, 3.5}) do
		Cyl(m, "Wheel", 0.5, 3.8, c * CFrame.new(-3, 1.9, z), M.Wood, C.darkWood)
	end
	Cyl(m, "FallenWheel", 0.5, 3.8, cf * CFrame.new(5, 0.3, 2) * CFrame.Angles(0, 0, math.pi / 2), M.Wood, C.darkWood, "deco")
	P(m, "Shaft", V3(0.4, 0.4, 7), c * CFrame.new(0, 1, -8) * CFrame.Angles(math.rad(14), 0, 0), M.Wood, C.darkWood, "deco")
	K.asset(m, "GrassTuft", c * CFrame.new(1, 0, 2), 1.4)
end

function S.cairn(m, cf, rng)
	local y = 0
	for k = 1, rng:NextInteger(5, 7) do
		local s = 2.4 - k * 0.25
		P(m, "Stone", V3(s, s * 0.55, s * 0.9), cf * CFrame.new(rng:NextNumber(-0.2, 0.2), y + s * 0.27, 0) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), M.Slate, C.stone)
		y += s * 0.5
	end
end

function S.fairyRing(m, cf, rng)
	local r = rng:NextNumber(4, 6)
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		K.asset(m, "Mushrooms", cf * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r) * CFrame.Angles(0, a, 0), rng:NextNumber(0.9, 1.4))
	end
end

function S.picnic(m, cf, rng)
	P(m, "Blanket", V3(7, 0.12, 5), cf * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0.3, 0), M.Fabric, Color3.fromRGB(190, 60, 55), "deco")
	for k = -1, 1, 2 do P(m, "Stripe", V3(7, 0.13, 0.6), cf * CFrame.new(0, 0.11, k * 1.2) * CFrame.Angles(0, 0.3, 0), M.Fabric, C.white, "deco") end
	P(m, "Basket", V3(2.2, 1.4, 1.5), cf * CFrame.new(1.5, 0.8, 0.5) * CFrame.Angles(0, 0.6, 0), M.WoodPlanks, Color3.fromRGB(170, 130, 80))
	P(m, "Handle", V3(0.2, 1, 1.4), cf * CFrame.new(1.5, 1.9, 0.5) * CFrame.Angles(0, 0.6, 0), M.Wood, Color3.fromRGB(140, 100, 60), "deco")
	local apple = P(m, "Apple", V3(0.5, 0.5, 0.5), cf * CFrame.new(-1.6, 0.4, -0.8), M.SmoothPlastic, Color3.fromRGB(190, 40, 40), "deco") apple.Shape = Enum.PartType.Ball
end

function S.viewBench(m, cf, rng)
	K.bench(m, cf)
	P(m, "SignPost", V3(0.4, 4, 0.4), cf * CFrame.new(5, 2, 0), M.Wood, C.darkWood)
	local b = P(m, "SignBoard", V3(3, 1.2, 0.2), cf * CFrame.new(5, 3.6, 0), M.WoodPlanks, Color3.fromRGB(96, 70, 48))
	local gui = Instance.new("SurfaceGui") gui.Face = Enum.NormalId.Back gui.CanvasSize = Vector2.new(150, 60) gui.LightInfluence = 1 gui.Parent = b
	local t = Instance.new("TextLabel") t.BackgroundTransparency = 1 t.Size = UDim2.fromScale(1, 1) t.Font = Enum.Font.GothamBold t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(245, 235, 210) t.Text = "View" t.Parent = gui
end

function S.skidder(m, cf, rng)
	local y = Color3.fromRGB(200, 150, 40)
	P(m, "Chassis", V3(6, 2, 12), cf * CFrame.new(0, 3, 0), M.CorrodedMetal, y)
	P(m, "Cab", V3(5, 4.5, 4.5), cf * CFrame.new(0, 6.2, 1.5), M.CorrodedMetal, y)
	P(m, "CabGlass", V3(5.1, 2.6, 4.6), cf * CFrame.new(0, 6.8, 1.5), M.SmoothPlastic, C.hole, "deco")
	P(m, "Blade", V3(7, 2.4, 0.6), cf * CFrame.new(0, 1.6, -6.6), M.CorrodedMetal, C.rust)
	for _, z in ipairs({-3.5, 3.5}) do for _, sx in ipairs({-3.4, 3.4}) do Cyl(m, "Tyre", 1.6, 4.4, cf * CFrame.new(sx, 2.2, z), M.SmoothPlastic, C.tyre) end end
	K.asset(m, "Bush", cf * CFrame.new(4.5, 0, -4), 1.3)
end

FD.S = S
FD.SIZE = {camp = 13, hunterStand = 6, wreck = 10, fallenGiant = 24, boulders = 11, woodpile = 10, hermitCabin = 20,
	beehives = 11, wagon = 9, cairn = 3, fairyRing = 7, picnic = 6, viewBench = 6, skidder = 10}

function FD.build(kind, x, z, yaw, rng)
	local m = Instance.new("Model")
	m.Name = kind
	local cf = K.at(x, z, yaw)
	clearAround(x, z, FD.SIZE[kind] + 3)
	S[kind](m, cf, rng)
	cull(m, cf.Position, FD.SIZE[kind] + 10, kind == "hermitCabin" and 1100 or 800, kind == "hermitCabin" and 600 or 400)
	m.Parent = root()
	return m
end

function FD.fingerpost(x, z, targets)
	local m = Instance.new("Model") m.Name = "Fingerpost"
	local y = K.gy(x, z)
	P(m, "Post", V3(0.8, 10, 0.8), CFrame.new(x, y + 5, z), M.Wood, C.darkWood)
	P(m, "Cap", V3(1.2, 0.6, 1.2), CFrame.new(x, y + 10.2, z), M.Wood, C.darkWood)
	for i, t in ipairs(targets) do
		local dir = (V2(t[2], t[3]) - V2(x, z)).Unit
		local h = y + 9.2 - (i - 1) * 1.6
		local cf = CFrame.new(x, h, z) * CFrame.Angles(0, math.atan2(dir.Y, -dir.X), 0)
		local b = P(m, "Board", V3(9, 1.2, 0.3), cf * CFrame.new(-5, 0, 0), M.WoodPlanks, Color3.fromRGB(110, 82, 58))
		P(m, "Tip", V3(0.85, 0.85, 0.3), cf * CFrame.new(-9.5, 0, 0) * CFrame.Angles(0, 0, math.rad(45)), M.WoodPlanks, Color3.fromRGB(110, 82, 58), "deco")
		for _, face in ipairs({Enum.NormalId.Front, Enum.NormalId.Back}) do
			local gui = Instance.new("SurfaceGui") gui.Face = face gui.CanvasSize = Vector2.new(360, 48) gui.LightInfluence = 1 gui.Parent = b
			local tl = Instance.new("TextLabel") tl.BackgroundTransparency = 1 tl.Size = UDim2.fromScale(1, 1) tl.Font = Enum.Font.GothamBold tl.TextScaled = true
			tl.TextColor3 = Color3.fromRGB(245, 235, 210) tl.Text = t[1] tl.Parent = gui
		end
	end
	cull(m, V3(x, y, z), 14, 700, 350)
	m.Parent = root()
	return m
end

return FD
