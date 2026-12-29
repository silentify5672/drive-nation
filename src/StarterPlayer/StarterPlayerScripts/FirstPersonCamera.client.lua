-- FirstPersonCamera: driver's-seat view while driving a car.
-- V (computer) or the eye button (all devices) switches between the normal camera and first person.
-- Computer: hold the RIGHT mouse button and move the mouse to look around; let go and the view swings back.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local FP_FOV = 80
local BIKE_FOV, BIKE_PITCH = 90, math.rad(-22) -- on a bike: a wider view, looking further down
local REST_PITCH = math.rad(-4) -- looks a little down the road, so more of it shows over the dashboard
local EYE_UP, EYE_FWD = 0.35, 0.2 -- from the head: a little up and forward
local MAX_YAW, MAX_PITCH = math.rad(110), math.rad(35)

local wanted = false -- player's choice (kept while getting in and out of cars)
local active = false
local yaw, pitch = 0, 0
local looking = false
local savedFov
local car, seat

---------------------------------------------------------------- button
local gui = Instance.new("ScreenGui")
gui.Name = "FirstPersonButton"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Enabled = false
local btn = Instance.new("TextButton")
btn.Name = "Eye"
btn.AnchorPoint = Vector2.new(0, 0)
btn.Position = UDim2.fromOffset(12, 82)
btn.Size = UDim2.fromOffset(52, 52)
btn.BackgroundColor3 = Color3.fromRGB(20, 24, 32)
btn.BackgroundTransparency = 0.35
btn.Text = "👁"
btn.TextScaled = true
btn.TextColor3 = Color3.new(1, 1, 1)
btn.Font = Enum.Font.GothamBold
btn.Parent = gui
local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 12); corner.Parent = btn
local stroke = Instance.new("UIStroke"); stroke.Color = Color3.new(1, 1, 1); stroke.Transparency = 0.5; stroke.Thickness = 2; stroke.Parent = btn
local pad = Instance.new("UIPadding")
for _, k in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do pad[k] = UDim.new(0, 8) end
pad.Parent = btn
local hint = Instance.new("TextLabel")
hint.BackgroundTransparency = 1
hint.AnchorPoint = Vector2.new(0, 0)
hint.Position = UDim2.new(1, 6, 0.5, -9)
hint.Size = UDim2.fromOffset(80, 18)
hint.TextXAlignment = Enum.TextXAlignment.Left
hint.Font = Enum.Font.GothamBold
hint.TextSize = 14
hint.TextColor3 = Color3.new(1, 1, 1)
hint.TextStrokeTransparency = 0.5
hint.Text = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and "View" or "View (V)"
hint.Parent = btn
gui.Parent = player:WaitForChild("PlayerGui")

local function refreshButton()
	stroke.Color = active and Color3.fromRGB(255, 220, 80) or Color3.new(1, 1, 1)
	stroke.Transparency = active and 0 or 0.5
end

---------------------------------------------------------------- hiding your own body (so it doesn't block the view)
-- only the head and hats/hair are hidden, so you can see your own hands on the wheel and feet on the pedals
-- (in the old simple cars, which have no proper cabin, the whole body is hidden)
local function setBodyHidden(hidden)
	local char = player.Character
	if not char then return end
	-- bikes count as detailed: you see your hands on the bars and the dials, not through your own body
	local detailed = car and (car:FindFirstChild("Interior") ~= nil or car:GetAttribute("BikeId") ~= nil)
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			local headish = d.Name == "Head" or d:FindFirstAncestorWhichIsA("Accessory") ~= nil or (d:IsA("Decal") and d.Parent and d.Parent.Name == "Head")
			-- on a bike you look down past your own chest: hide it (arms and hands stay)
			if car and car:GetAttribute("BikeId") and d.Name == "UpperTorso" then headish = true end
			d.LocalTransparencyModifier = (hidden and (headish or not detailed)) and 1 or 0
		end
	end
end

-- the tinted glass cabin would tint the whole view from inside: make it almost clear (only on your screen)
local function setGlassClear(c, clear)
	if not c then return end
	for _, p in c:GetDescendants() do
		if p:IsA("BasePart") and (p.Name == "Cabin" or p.Name:match("Window") or p.Name:match("Glass") or p.Name:match("Windscreen")) then
			p.LocalTransparencyModifier = clear and 0.85 or 0
		end
	end
end

---------------------------------------------------------------- switching
local function enter()
	if active or not seat then return end
	active = true
	yaw, pitch = 0, REST_PITCH
	savedFov = camera.FieldOfView
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FP_FOV
	setGlassClear(car, true)
	refreshButton()
end

local function leave()
	if not active then return end
	active = false
	looking = false
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	camera.CameraType = Enum.CameraType.Custom
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then camera.CameraSubject = hum end
	if savedFov then camera.FieldOfView = savedFov end
	setBodyHidden(false)
	setGlassClear(car, false)
	refreshButton()
end

local function toggle()
	if not seat then return end
	wanted = not active
	if wanted then enter() else leave() end
end

btn.Activated:Connect(toggle)
-- on phones the View button is part of the car's button grid (CarController), which bumps this attribute
player:GetAttributeChangedSignal("FirstPersonToggle"):Connect(toggle)
-- phones use the View button in the car's button grid instead (this one sat on top of the P button)
local PHONE = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

---------------------------------------------------------------- in a car?
local function carOf(s)
	if not (s and s:IsA("VehicleSeat")) then return nil end
	local m = s:FindFirstAncestorWhichIsA("Model")
	while m and not m:FindFirstChild("Chassis") do m = m:FindFirstAncestorWhichIsA("Model") end
	return m
end

local function onSeat(s)
	local c = carOf(s)
	if c then
		car, seat = c, s
		-- phones: cars have a View button in their own button grid; bikes don't, so they get this one
		gui.Enabled = not PHONE or c:GetAttribute("BikeId") ~= nil
		ContextActionService:BindActionAtPriority("FirstPersonToggle", function(_, state)
			if state == Enum.UserInputState.Begin then toggle() end
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.KeyCode.V)
		if wanted then enter() end
	else
		leave()
		car, seat = nil, nil
		gui.Enabled = false
		ContextActionService:UnbindAction("FirstPersonToggle")
	end
end

local function hookCharacter(char)
	local hum = char:WaitForChild("Humanoid")
	hum.Seated:Connect(function() onSeat(hum.SeatPart) end)
	hum.Died:Connect(function() onSeat(nil) end)
	if hum.SeatPart then onSeat(hum.SeatPart) end
end
if player.Character then task.spawn(hookCharacter, player.Character) end
player.CharacterAdded:Connect(function(char)
	onSeat(nil)
	hookCharacter(char)
end)

---------------------------------------------------------------- look around (computer: hold right mouse button)
UserInputService.InputBegan:Connect(function(input, processed)
	if active and input.UserInputType == Enum.UserInputType.MouseButton2 and not processed then
		looking = true
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 and looking then
		looking = false
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if active and looking and input.UserInputType == Enum.UserInputType.MouseMovement then
		yaw = math.clamp(yaw - input.Delta.X * 0.006, -MAX_YAW, MAX_YAW)
		pitch = math.clamp(pitch - input.Delta.Y * 0.006, -MAX_PITCH, MAX_PITCH)
	end
end)

---------------------------------------------------------------- the camera itself
RunService:BindToRenderStep("FirstPersonCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not active then return end
	if not (seat and seat.Parent and car and car.Parent) then leave(); return end
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	-- the seat faces the way the car drives
	local rot = seat.CFrame - seat.CFrame.Position
	local eye = head and head.Position or (seat.Position + seat.CFrame.UpVector * 2.4)
	eye += rot.UpVector * EYE_UP + rot.LookVector * EYE_FWD
	-- detailed cars say how high the driver's eyes are (so the view is under the roof, not through it)
	local eh = car:GetAttribute("EyeHeight")
	local ch = car:FindFirstChild("Chassis")
	-- on a bike the view only follows about a third of the lean (riders hold their head nearer level than the bike)
	local bike = car:GetAttribute("BikeId") ~= nil
	if bike then
		local f = rot.LookVector * Vector3.new(1, 0, 1)
		if f.Magnitude > 0.1 then
			local lean = math.asin(math.clamp(rot.RightVector.Y, -1, 1))
			rot = CFrame.lookAt(Vector3.zero, f.Unit) * CFrame.Angles(0, 0, lean * 0.35)
			-- the bars are almost straight under a rider's eyes: the view sits just in front of the face and looks
			-- further down, so the clocks, bars and your hands show at the bottom of the screen
			if head then eye = head.Position + rot.UpVector * 0.2 + f.Unit * 0.5 end
		end
	end
	if eh and ch then
		local sl = ch.CFrame:PointToObjectSpace(seat.Position)
		eye = ch.CFrame:PointToWorldSpace(Vector3.new(sl.X, eh, sl.Z + 0.05 - (car:GetAttribute("EyeForward") or 0)))
	end
	if not looking then
		local k = math.min(1, dt * 4)
		yaw += (0 - yaw) * k
		pitch += (REST_PITCH - pitch) * k
	end
	local wantFov = bike and BIKE_FOV or FP_FOV
	if camera.FieldOfView ~= wantFov then camera.FieldOfView = wantFov end
	camera.CFrame = CFrame.new(eye) * rot * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch + (bike and BIKE_PITCH or 0), 0, 0)
	setBodyHidden(true)
end)
