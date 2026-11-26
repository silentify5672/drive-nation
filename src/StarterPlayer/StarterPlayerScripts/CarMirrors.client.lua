-- CarMirrors: working rear-view and side mirrors in the detailed cars (only on the driver's screen, only in the
-- first-person view, so it costs nothing the rest of the time).
-- How: each mirror has a ViewportFrame. A copy of the nearby world (big shapes: roads, ground, buildings, trees)
-- is made mirror-image once (flipped across a fixed plane), then each frame one move puts that flipped copy where
-- the real mirror would show it. Cars nearby are copied too and moved every frame. The camera inside each
-- ViewportFrame sits at the driver's eye and looks at the mirror.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local V = Vector3.new

local PHONE = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true
local STATIC_RADIUS = PHONE and 130 or 170
local STATIC_MAX = PHONE and 160 or 320
local CAR_RADIUS = 120
local CAR_MAX = PHONE and 4 or 8

local active -- { car, mirrors = { {part, vf, cam, world, static, cars = {}} } }

-- reflect a world CFrame across the plane x = 0 (as a proper rotation for symmetric shapes)
local function flip0(cf)
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
	return CFrame.new(-x, y, z, r00, -r01, -r02, -r10, r11, r12, -r20, r21, r22)
end
-- rigid move G so that reflect(P) = G * flip0  (P = plane through `point` with normal `n`)
local function mirrorMove(point, n)
	local up = math.abs(n.Y) < 0.95 and V(0, 1, 0) or V(1, 0, 0)
	-- fromMatrix(pos, X, Y): X axis = the mirror normal
	local A = CFrame.fromMatrix(point, n, (up - n * up:Dot(n)).Unit)
	return A * flip0(A:Inverse())
end

local function stripClone(src)
	local c = src:Clone()
	for _, d in c:GetDescendants() do
		if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false; d.CanQuery = false; d.CanTouch = false
		elseif d:IsA("LuaSourceContainer") or d:IsA("Constraint") or d:IsA("JointInstance") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("ProximityPrompt") or d:IsA("BillboardGui") or d:IsA("SurfaceGui") or d:IsA("WeldConstraint") or d:IsA("Attachment") then d:Destroy() end
	end
	return c
end

-- big, solid things around the car (not cars or people)
local function gatherStatic(center, car)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { car }
	for _, n in { "TrafficCars", "Pedestrians", "Cars", "AdminCars", "TestCars" } do local f = workspace:FindFirstChild(n); if f then table.insert(ex, f) end end
	for _, p in Players:GetPlayers() do if p.Character then table.insert(ex, p.Character) end end
	params.FilterDescendantsInstances = ex
	local list = {}
	for _, p in workspace:GetPartBoundsInRadius(center, STATIC_RADIUS, params) do
		if p.Transparency < 0.9 and p.Size.Magnitude > 5 and not p:IsA("Terrain") then table.insert(list, p) end
	end
	table.sort(list, function(a, b) return a.Size.Magnitude > b.Size.Magnitude end)
	local out = {}
	for i = 1, math.min(#list, STATIC_MAX) do out[i] = list[i] end
	local bp = workspace:FindFirstChild("Baseplate")
	if bp then table.insert(out, bp) end
	return out
end

local function buildStatic(m, parts)
	local model = Instance.new("Model")
	model.Name = "Static"
	for i, p in parts do
		local c = p:Clone()
		c:ClearAllChildren()
		for _, d in p:GetChildren() do if d:IsA("SpecialMesh") or d:IsA("SurfaceAppearance") or d:IsA("Texture") or d:IsA("Decal") then d:Clone().Parent = c end end
		c.Anchored = true; c.CanCollide = false; c.CanQuery = false; c.CanTouch = false
		c.CFrame = flip0(p.CFrame)
		c.Parent = model
		if i % 80 == 0 then task.wait() end
	end
	model.WorldPivot = CFrame.new()
	return model
end

local function stop()
	if not active then return end
	for _, m in active.mirrors do
		if m.gui then m.gui:Destroy() end
	end
	active = nil
end

local function start(car)
	stop()
	local inner = car:FindFirstChild("Interior")
	if not inner then return end
	active = { car = car, mirrors = {}, staticCenter = nil, building = false }
	for _, p in inner:GetChildren() do
		local kind = p:IsA("BasePart") and p:GetAttribute("Mirror")
		if kind then
			-- ViewportFrames only draw when their SurfaceGui lives in PlayerGui (adorned to the part),
			-- not when the SurfaceGui sits inside the workspace part itself
			local gui = Instance.new("SurfaceGui")
			gui.Name = "MirrorView_" .. kind
			gui.Face = Enum.NormalId.Back
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = PHONE and 80 or 140
			gui.LightInfluence = 0
			gui.ResetOnSpawn = false
			gui.Adornee = p
			local vf = Instance.new("ViewportFrame")
			vf.Name = "View"
			vf.Size = UDim2.fromScale(1, 1)
			vf.BackgroundColor3 = Color3.fromRGB(150, 190, 230)
			vf.Ambient = Color3.fromRGB(170, 170, 170)
			vf.LightColor = Color3.fromRGB(255, 255, 255)
			vf.LightDirection = V(-0.3, -1, -0.2)
			vf.Parent = gui
			local cam = Instance.new("Camera")
			cam.Parent = vf
			vf.CurrentCamera = cam
			local world = Instance.new("WorldModel")
			world.Parent = vf
			gui.Parent = player:WaitForChild("PlayerGui")
			table.insert(active.mirrors, { part = p, kind = kind, vf = vf, cam = cam, world = world, gui = gui, cars = {} })
		end
	end
end

local function myCar()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if not (seat and seat.Name == "DriverSeat") then return nil end
	local car = seat.Parent
	if car and car:FindFirstChild("Interior") then return car end
end

local function refreshStatic()
	if not active or active.building then return end
	active.building = true
	local car = active.car
	local center = car.Chassis.Position
	active.staticCenter = center
	task.spawn(function()
		local parts = gatherStatic(center, car)
		local first
		for _, m in active and active.mirrors or {} do
			-- build one copy, clone it for the other mirrors
			local model
			if not first then first = buildStatic(m, parts); model = first else model = first:Clone() end
			if not active then model:Destroy() return end
			if m.static then m.static:Destroy() end
			m.static = model
			model.Parent = m.world
			task.wait()
		end
		if active then active.building = false end
	end)
end

-- nearby cars (other players' and AI) are copied once and moved every frame
local function nearbyCars(center, car)
	local list = {}
	for _, folder in { workspace:FindFirstChild("TrafficCars"), workspace:FindFirstChild("Cars"), workspace:FindFirstChild("AdminCars"), workspace:FindFirstChild("CarStyleTrial") } do
		if folder then
			for _, m in folder:GetChildren() do
				if m:IsA("Model") and m ~= car then
					local ok, cf = pcall(function() return m:GetPivot() end)
					if ok and (cf.Position - center).Magnitude < CAR_RADIUS then table.insert(list, { m = m, d = (cf.Position - center).Magnitude }) end
				end
			end
		end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	local out = {}
	for i = 1, math.min(#list, CAR_MAX) do out[i] = list[i].m end
	return out
end

local carTimer = 0
local checkTimer = 0
RunService.RenderStepped:Connect(function(dt)
	checkTimer -= dt
	if checkTimer <= 0 then
		checkTimer = 0.5
		local car = myCar()
		-- only in first person (camera inside the car)
		local inside = car and (camera.CFrame.Position - car.Chassis.Position).Magnitude < 7
		if not (car and inside) then stop()
		elseif not active or active.car ~= car then start(car) end
	end
	if not active then return end
	local car = active.car
	if not car.Parent then stop() return end
	local center = car.Chassis.Position
	if not active.staticCenter or (center - active.staticCenter).Magnitude > 45 then refreshStatic() end
	-- which cars to show
	carTimer -= dt
	local wanted
	if carTimer <= 0 then carTimer = 0.6; wanted = nearbyCars(center, car) end
	local eye = camera.CFrame.Position
	for _, m in active.mirrors do
		local p = m.part
		local n = p.CFrame.LookVector * -1 -- the mirror faces backwards (its Back face, towards the driver)
		local G = mirrorMove(p.Position, n)
		if m.static then m.static:PivotTo(G) end
		if wanted then
			local keep = {}
			for _, src in wanted do keep[src] = true end
			for src, cl in m.cars do if not keep[src] or not src.Parent then cl:Destroy(); m.cars[src] = nil end end
			for _, src in wanted do
				if not m.cars[src] then
					local ok, cl = pcall(stripClone, src)
					if ok and cl then cl.Parent = m.world; m.cars[src] = cl end
				end
			end
		end
		for src, cl in m.cars do
			if src.Parent then
				local ok, cf = pcall(function() return src:GetPivot() end)
				if ok then cl:PivotTo(G * flip0(cf)) end
			end
		end
		-- camera: at the eye, looking at the mirror; field of view just covers the glass
		local toM = p.Position - eye
		local dist = math.max(toM.Magnitude, 0.5)
		m.cam.CFrame = CFrame.lookAt(eye, p.Position, p.CFrame.UpVector)
		-- real side mirrors are slightly curved (they show more), the rear one a little too
		local widen = m.kind == "Rear" and 1.7 or 2.6
		m.cam.FieldOfView = math.clamp(math.deg(2 * math.atan((p.Size.Y / 2) / dist)) * widen, 8, 60)
	end
end)
