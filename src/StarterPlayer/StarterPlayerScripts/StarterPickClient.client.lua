-- StarterPickClient (creator 2026-11-17: "the first 60 seconds are very important"): new players spawn by the
-- dealership. Within a few seconds this panel offers a FREE starter car; tapping one brings it to the pickup bays
-- on the forecourt, sets a GPS route to the Driving Centre, and the tutorial guides them to it.
-- The green "FREE CAR" kiosk on the spawn plaza opens it again any time.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local PPS = game:GetService("ProximityPromptService")
local player = Players.LocalPlayer
local CarSystem = ReplicatedStorage:WaitForChild("CarSystem")
local Catalogue = require(CarSystem:WaitForChild("CarCatalogue"))
local remote = CarSystem:WaitForChild("PlayerCars")
local previews = ReplicatedStorage:WaitForChild("CarPreviews", 30) -- stand-ins (pictures: PreviewLoader)
local PreviewLoader = require(ReplicatedStorage:WaitForChild("CarPreviewLoader"))
local TOUCH = (UIS.TouchEnabled and not UIS.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

local GOLD = Color3.fromRGB(255, 205, 60)
local DARK = Color3.fromRGB(22, 24, 30)
local CARD = Color3.fromRGB(40, 44, 54)

local gui = Instance.new("ScreenGui")
gui.Name = "StarterPick"
gui.ResetOnSpawn = false
gui.DisplayOrder = 12
gui.Parent = player:WaitForChild("PlayerGui")

local W, H = TOUCH and 460 or 560, TOUCH and 250 or 300
local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(W, H)
panel.BackgroundColor3 = DARK
panel.BackgroundTransparency = 0.05
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
local st = Instance.new("UIStroke", panel); st.Color = GOLD; st.Thickness = 2; st.Transparency = 0.3
local sc = Instance.new("UIScale", panel)
local function fit()
	local vp = workspace.CurrentCamera.ViewportSize
	sc.Scale = math.min(1, (vp.X - 20) / W, (vp.Y - 30) / H)
end
fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local function text(parent, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextSize = 14
	for k, v in props do t[k] = v end
	t.Parent = parent
	return t
end
text(panel, { Text = "🎁 PICK YOUR FREE CAR", Font = Enum.Font.GothamBlack, TextSize = TOUCH and 20 or 24, TextColor3 = GOLD, Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -70, 0, 30), TextXAlignment = Enum.TextXAlignment.Left })
local sub = text(panel, { Text = "Then drive to the Driving Centre and pass your C1 test!", TextSize = 13, TextColor3 = Color3.fromRGB(200, 205, 220), Position = UDim2.fromOffset(16, 40), Size = UDim2.new(1, -32, 0, 18), TextXAlignment = Enum.TextXAlignment.Left })
local close = Instance.new("TextButton")
close.AnchorPoint = Vector2.new(1, 0); close.Position = UDim2.new(1, -10, 0, 10); close.Size = UDim2.fromOffset(36, 32)
close.BackgroundColor3 = Color3.fromRGB(70, 74, 88); close.Text = "X"; close.TextColor3 = Color3.new(1, 1, 1); close.Font = Enum.Font.GothamBold; close.TextSize = 16
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)
close.Activated:Connect(function() panel.Visible = false end)

local row = Instance.new("Frame")
row.BackgroundTransparency = 1
row.Position = UDim2.fromOffset(12, 66)
row.Size = UDim2.new(1, -24, 1, -78)
row.Parent = panel
local lay = Instance.new("UIListLayout", row)
lay.FillDirection = Enum.FillDirection.Horizontal
lay.Padding = UDim.new(0, 8)
lay.HorizontalAlignment = Enum.HorizontalAlignment.Center

local starters = {}
for _, c in Catalogue.Cars or {} do if c.kind == "Starter" then table.insert(starters, c) end end
if #starters == 0 then for _, c in Catalogue.ById or {} do if type(c) == "table" and c.kind == "Starter" then table.insert(starters, c) end end end
table.sort(starters, function(a, b) return (a.pad or 0) < (b.pad or 0) end)

local busy = false
local function setRoute()
	local markers = player.PlayerGui:FindFirstChild("MapMarkers")
	local site = workspace:FindFirstChild("Town") and workspace.Town:FindFirstChild("DrivingCentre")
	if not markers then return end
	-- only for learners: the Driving Centre reception
	if (player:GetAttribute("Licences") or "") ~= "" then return end
	local v = markers:FindFirstChild("FirstGoal") or Instance.new("Vector3Value")
	v.Name = "FirstGoal"
	v.Value = Vector3.new(36, 2.5, -1625)
	v:SetAttribute("Icon", "🎓"); v:SetAttribute("Big", true); v:SetAttribute("Route", true); v:SetAttribute("Color", GOLD)
	v.Parent = markers
end
local cardW = (W - 24 - 8 * (#starters - 1)) / math.max(1, #starters)
for i, c in starters do
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = true
	b.BackgroundColor3 = CARD
	b.Size = UDim2.new(0, cardW, 1, 0)
	b.LayoutOrder = i
	b.Parent = row
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
	local vpf = Instance.new("ViewportFrame")
	vpf.BackgroundTransparency = 1
	vpf.Size = UDim2.new(1, 0, 1, -46)
	vpf.Parent = b
	-- (25 Nov) the picture model is fetched when the picker opens (CarPreviewLoader)
	task.spawn(function()
	local m = PreviewLoader.model(c.id)
	if m and vpf.Parent then
		local clone = m:Clone()
		clone.Parent = vpf
		-- (22 Nov) same angle as every other car picture (ViewCFrame = the real car's forward / up)
		clone.WorldPivot = m:GetPivot() * (m:GetAttribute("ViewCFrame") or CFrame.new())
		local cf, size = clone:GetBoundingBox()
		local cam = Instance.new("Camera")
		cam.FieldOfView = 40
		local r = size.Magnitude * 1.35
		cam.CFrame = CFrame.lookAt(cf.Position + cf.LookVector * r * 0.75 + cf.RightVector * r * 0.55 + Vector3.new(0, r * 0.32, 0), cf.Position)
		cam.Parent = vpf
		vpf.CurrentCamera = cam
	end
	end)
	text(b, { Text = c.name, Font = Enum.Font.GothamBlack, TextSize = TOUCH and 13 or 15, Position = UDim2.new(0, 4, 1, -44), Size = UDim2.new(1, -8, 0, 18) })
	text(b, { Text = c.blurb or "", TextSize = 11, TextWrapped = true, TextColor3 = Color3.fromRGB(190, 195, 210), Position = UDim2.new(0, 4, 1, -25), Size = UDim2.new(1, -8, 0, 22) })
	b.Activated:Connect(function()
		if busy then return end
		busy = true
		sub.Text = "Bringing your " .. c.name .. " round..."
		local ok, msg = remote:InvokeServer("StarterPick", c.id)
		busy = false
		if ok then
			panel.Visible = false
			setRoute()
			player:SetAttribute("StarterPicked", true)
		else
			sub.Text = tostring(msg or "Try again.")
		end
	end)
end

local function open()
	sub.Text = "Then drive to the Driving Centre and pass your C1 test!"
	fit()
	panel.Visible = true
end
PPS.PromptTriggered:Connect(function(pr)
	if pr.Name == "FreeCarPrompt" then open() end
end)

-- first visit: open by itself a few seconds after spawning (only for players without a starter car)
local t0 = os.clock()
while player:GetAttribute("DataStatus") == nil and os.clock() - t0 < 20 do task.wait(0.5) end
task.wait(3)
if not Catalogue.hasStarter(player:GetAttribute("OwnedCars")) and (player:GetAttribute("Licences") or "") == "" then open() end
-- learners who already have their car: still show the way to the Driving Centre
task.wait(1)
if (player:GetAttribute("Licences") or "") == "" and Catalogue.hasStarter(player:GetAttribute("OwnedCars")) then setRoute() end
-- clear the route once they have a licence
player:GetAttributeChangedSignal("Licences"):Connect(function()
	if (player:GetAttribute("Licences") or "") ~= "" then
		local mk = player.PlayerGui:FindFirstChild("MapMarkers")
		local v = mk and mk:FindFirstChild("FirstGoal")
		if v then v:Destroy() end
	end
end)
