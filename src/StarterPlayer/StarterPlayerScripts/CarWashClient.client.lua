-- CarWashClient: animates the FuelUp car wash on this player's screen.
-- Everyone sees the gantry move, the brushes spin and the water/foam/air spray.
-- The driver of the car being washed also gets a cinematic camera and a progress banner.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

------------------------------------------------ timeline (seconds after the wash starts)
-- gantry x positions: it starts by the entrance (132) and sweeps over the car 5 times
local FAR, NEAR = 104, 132
local PHASES = {
	{ t0 = 0,    t1 = 3.6,  from = NEAR, to = FAR,  water = true,  label = "Pre-soak" },
	{ t0 = 3.6,  t1 = 7.2,  from = FAR,  to = NEAR, foam = true,   label = "Foam" },
	{ t0 = 7.2,  t1 = 10.8, from = NEAR, to = FAR,  brushes = true, foam = true, label = "Brushes" },
	{ t0 = 10.8, t1 = 14.4, from = FAR,  to = NEAR, brushes = true, water = true, label = "Rinse" },
	{ t0 = 14.4, t1 = 18,   from = NEAR, to = FAR,  air = true,    label = "Drying" },
}
local RETURN_TIME = 3 -- after the wash the gantry glides back to the entrance

local function smooth(u) u = math.clamp(u, 0, 1) return u * u * (3 - 2 * u) end

------------------------------------------------ banner for the driver
local gui = Instance.new("ScreenGui")
gui.Name = "CarWashGui"; gui.ResetOnSpawn = false; gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")
local banner = Instance.new("TextLabel")
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, 70)
banner.Size = UDim2.fromOffset(420, 54)
banner.BackgroundColor3 = Color3.fromRGB(25, 90, 170)
banner.BackgroundTransparency = 0.15
banner.TextColor3 = Color3.new(1, 1, 1)
banner.Font = Enum.Font.GothamBlack
banner.TextScaled = true
banner.Text = ""
banner.Parent = gui
Instance.new("UICorner", banner).CornerRadius = UDim.new(0, 12)
local pad = Instance.new("UIPadding", banner)
pad.PaddingTop = UDim.new(0, 8); pad.PaddingBottom = UDim.new(0, 8)
local barBack = Instance.new("Frame")
barBack.AnchorPoint = Vector2.new(0.5, 0)
barBack.Position = UDim2.new(0.5, 0, 0, 130)
barBack.Size = UDim2.fromOffset(420, 8)
barBack.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
barBack.BackgroundTransparency = 0.3
barBack.Parent = gui
Instance.new("UICorner", barBack).CornerRadius = UDim.new(1, 0)
local bar = Instance.new("Frame")
bar.Size = UDim2.fromScale(0, 1)
bar.BackgroundColor3 = Color3.fromRGB(110, 200, 255)
bar.Parent = barBack
Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

------------------------------------------------ the wash model (it can stream in and out)
local wash, gantry, parts, brushes, emitters, waterSound, beacon

local function grab()
	local ob = workspace:FindFirstChild("Town") and workspace.Town:FindFirstChild("OtherBuildings")
	local w = ob and ob:FindFirstChild("CarWash")
	local g = w and w:FindFirstChild("Gantry")
	if not g then wash = nil return false end
	if w == wash then return true end
	wash, gantry = w, g
	local builtX = g:GetAttribute("BuiltX")
	local z = 0
	local anyPart = g:FindFirstChild("Frame") and g.Frame:FindFirstChild("Beam")
	if anyPart then z = anyPart.Position.Z end
	local G0 = CFrame.new(builtX, 0, z)
	-- remember where every part sits relative to the gantry (and to its brush axis)
	parts = {}
	for _, p in g.Frame:GetChildren() do
		if p:IsA("BasePart") then table.insert(parts, { p = p, off = G0:ToObjectSpace(p.CFrame) }) end
	end
	brushes = {}
	for _, b in g:GetChildren() do
		local axisLocal = b:GetAttribute("AxisLocal")
		if axisLocal then
			local vertical = b.Name ~= "BrushTop"
			local spinFrame0 = G0 * axisLocal * (vertical and CFrame.new() or CFrame.Angles(math.rad(90), 0, 0))
			local list = {}
			for _, p in b:GetChildren() do
				if p:IsA("BasePart") then table.insert(list, { p = p, off = spinFrame0:ToObjectSpace(p.CFrame) }) end
			end
			brushes[b.Name] = { axisLocal = axisLocal, vertical = vertical, parts = list, spin = 0 }
		end
	end
	emitters = { water = {}, foam = {}, air = {} }
	for _, e in g:GetDescendants() do
		if e:IsA("ParticleEmitter") then
			if e.Name == "Water" or e.Name == "WaterSide" then table.insert(emitters.water, e)
			elseif e.Name == "Foam" then table.insert(emitters.foam, e)
			elseif e.Name == "Air" then table.insert(emitters.air, e) end
		end
	end
	waterSound = g:FindFirstChild("WaterSound", true)
	beacon = g.Frame:FindFirstChild("Beacon")
	return true
end

local function setEmitters(list, on)
	for _, e in list do if e.Enabled ~= on then e.Enabled = on end end
end

------------------------------------------------ cinematic camera for the washed car's driver
local cinematic = false
local SHOTS = {
	-- { until time, camera from -> to (moves slowly), look at }
	{ t = 6.5,  a = Vector3.new(146, 7, -614),  b = Vector3.new(142, 6, -621), look = Vector3.new(116, 3, -619) }, -- from the entrance
	{ t = 13,   a = Vector3.new(110, 7.5, -603), b = Vector3.new(126, 7.5, -603), look = Vector3.new(118, 3, -619) }, -- through the side windows
	{ t = 99,   a = Vector3.new(90, 6, -616),    b = Vector3.new(94, 5, -623), look = Vector3.new(120, 3.5, -619) }, -- from the exit
}
local function cameraAt(t)
	local prev = 0
	for _, s in SHOTS do
		if t < s.t then
			local u = math.clamp((t - prev) / math.max(0.1, math.min(s.t, 18) - prev), 0, 1)
			local pos = s.a:Lerp(s.b, smooth(u))
			return CFrame.lookAt(pos, s.look)
		end
		prev = s.t
	end
end
local function endCinematic()
	if not cinematic then return end
	cinematic = false
	camera.CameraType = Enum.CameraType.Custom
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then camera.CameraSubject = hum end
end

local washEvent = ReplicatedStorage:WaitForChild("CarWashEvent", 30)
if washEvent then
	washEvent.OnClientEvent:Connect(function(kind, car)
		if kind == "Start" then
			cinematic = true
			camera.CameraType = Enum.CameraType.Scriptable
			gui.Enabled = true
		elseif kind == "Done" then
			endCinematic()
			banner.Text = "Sparkling clean! Drive out"
			banner.BackgroundColor3 = Color3.fromRGB(40, 160, 90)
			bar.Size = UDim2.fromScale(1, 1)
			task.delay(4, function()
				gui.Enabled = false
				banner.BackgroundColor3 = Color3.fromRGB(25, 90, 170)
			end)
		end
	end)
end

------------------------------------------------ every frame
local lastT = os.clock()
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	local dt = math.min(now - lastT, 0.1)
	lastT = now
	if not grab() then return end

	local st = wash:GetAttribute("State")
	local start = wash:GetAttribute("StartTime") or 0
	local t = workspace:GetServerTimeNow() - start
	local duration = wash:GetAttribute("Duration") or 18

	local gx, ext, spinning = NEAR, 0, false
	local water, foam, air = false, false, false
	local label
	if st == "Washing" and t >= 0 and t < duration + 0.5 then
		for _, ph in PHASES do
			if t >= ph.t0 and t < ph.t1 then
				local u = (t - ph.t0) / (ph.t1 - ph.t0)
				gx = ph.from + (ph.to - ph.from) * smooth(u)
				water, foam, air = ph.water or false, ph.foam or false, ph.air or false
				label = ph.label
				if ph.brushes then
					spinning = true
					-- brushes swing in at the start of the phase and out at the end
					ext = math.min(smooth(u * 5), smooth((1 - u) * 5))
				end
			end
		end
		if t >= PHASES[#PHASES].t1 then gx = FAR end
	elseif st == "Done" then
		local done = workspace:GetServerTimeNow() - (wash:GetAttribute("DoneTime") or 0)
		gx = FAR + (NEAR - FAR) * smooth(done / RETURN_TIME)
	end

	-- move the gantry frame
	local z = parts[1] and (parts[1].p.Position.Z - parts[1].off.Position.Z) or -619
	local G = CFrame.new(gx, 0, z)
	for _, e in parts do e.p.CFrame = G * e.off end
	-- brushes: swing in, spin
	for name, b in brushes do
		if spinning then b.spin += dt * 9 end
		local axis = b.axisLocal
		if name == "BrushL" then axis = CFrame.new(0, 4.1, -5.9 + 1.25 * ext)
		elseif name == "BrushR" then axis = CFrame.new(0, 4.1, 5.9 - 1.25 * ext)
		else axis = CFrame.new(0, 9.2 - 1.75 * ext, 0) end
		local frame = G * axis * (b.vertical and CFrame.new() or CFrame.Angles(math.rad(90), 0, 0))
		local sign = (name == "BrushR") and -1 or 1
		local rot = frame * CFrame.Angles(0, b.spin * sign, 0)
		for _, e in b.parts do e.p.CFrame = rot * e.off end
	end
	-- water, foam, air, sound, flashing beacon
	setEmitters(emitters.water, water)
	setEmitters(emitters.foam, foam)
	setEmitters(emitters.air, air)
	if waterSound then
		local want = water or foam or air
		if want and not waterSound.IsPlaying then waterSound:Play() elseif not want and waterSound.IsPlaying then waterSound:Stop() end
		waterSound.PlaybackSpeed = air and 0.45 or 1
	end
	if beacon then
		local on = (st == "Washing") and (math.floor(now * 3) % 2 == 0)
		beacon.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
		beacon.Color = on and Color3.fromRGB(255, 170, 30) or Color3.fromRGB(120, 80, 20)
	end

	-- driver's camera + banner
	if cinematic then
		if st ~= "Washing" then
			endCinematic()
		else
			local cf = cameraAt(t)
			if cf then camera.CFrame = cf end
			banner.Text = "CAR WASH: " .. (label or "Finishing")
			bar.Size = UDim2.fromScale(math.clamp(t / duration, 0, 1), 1)
		end
	end
end)
