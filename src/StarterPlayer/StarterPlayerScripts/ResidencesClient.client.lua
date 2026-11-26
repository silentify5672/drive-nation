-- ResidencesClient (round 46): the floor panel when you stand in a Highcrest Residences lift, and the car list at The
-- Auto Vault's screen. Panels sit on the right side of the screen (HUD rule: sides, never the middle).
local Players = game:GetService("Players")
local CS = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local remote = RS:WaitForChild("ResidencesRemote", 60)
if not remote then return end

local NAMES = { [1] = "Lobby", [3] = "Gym + library", [4] = "Cinema + games", [11] = "Pool club + sky pool", [18] = "Sky lounge", [19] = "Penthouse", [20] = "Penthouse (upper)", [21] = "Roof garden" }
local GOLD = Color3.fromRGB(214, 180, 110)
local DARK = Color3.fromRGB(22, 26, 34)

local gui = Instance.new("ScreenGui")
gui.Name = "ResidencesGui"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = false; gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")

local function panel(title)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(1, 0.5); f.Position = UDim2.new(1, -12, 0.5, 0)
	f.Size = UDim2.new(0, 230, 0, 360); f.BackgroundColor3 = DARK; f.BackgroundTransparency = 0.08
	f.Visible = false; f.Parent = gui
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
	local st = Instance.new("UIStroke", f); st.Color = GOLD; st.Thickness = 1.5
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -44, 0, 34); t.Position = UDim2.new(0, 12, 0, 6); t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold; t.TextSize = 17; t.TextColor3 = GOLD; t.TextXAlignment = Enum.TextXAlignment.Left
	t.Text = title; t.Parent = f
	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.new(0, 8, 0, 44); list.Size = UDim2.new(1, -16, 1, -52); list.BackgroundTransparency = 1
	list.ScrollBarThickness = 6; list.CanvasSize = UDim2.new(); list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = f
	local lay = Instance.new("UIListLayout", list); lay.Padding = UDim.new(0, 6); lay.SortOrder = Enum.SortOrder.LayoutOrder
	local cam = workspace.CurrentCamera
	local function fit()
		local h = cam.ViewportSize.Y
		f.Size = UDim2.new(0, h < 500 and 190 or 230, 0, math.clamp(h * 0.62, 220, 420))
	end
	fit(); cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	return f, list, t
end
local function button(list, text, order, sub)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -8, 0, sub and 46 or 38); b.BackgroundColor3 = Color3.fromRGB(44, 50, 64)
	b.AutoButtonColor = true; b.Text = ""; b.LayoutOrder = order; b.Parent = list
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1; l.Size = UDim2.new(1, -16, 0, 22); l.Position = UDim2.new(0, 8, 0, sub and 4 or 8)
	l.Font = Enum.Font.GothamMedium; l.TextSize = 15; l.TextColor3 = Color3.new(1, 1, 1); l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = text; l.Parent = b
	if sub then
		local s = l:Clone(); s.Position = UDim2.new(0, 8, 0, 24); s.TextSize = 12; s.Font = Enum.Font.Gotham; s.TextColor3 = GOLD; s.Text = sub; s.Parent = b
	end
	return b
end

local liftPanel, liftList, liftTitle = panel("Choose a floor")
local shownFor
local function fillLift(car)
	for _, c in ipairs(liftList:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
	local order = {}
	for part in string.gmatch(car:GetAttribute("Stops") or "", "[^,]+") do
		local n = tonumber(part:match("^(%d+):"))
		if n then table.insert(order, n) end
	end
	table.sort(order, function(a, b) return a > b end)
	local here = car:GetAttribute("Stop")
	for i, n in ipairs(order) do
		local label = (n == 21 and "Roof" or ("Floor " .. n))
		local b = button(liftList, label .. (n == here and "  (here)" or ""), i, NAMES[n])
		b.Activated:Connect(function() remote:FireServer("Lift", car, n) end)
	end
end
task.spawn(function()
	while true do
		task.wait(0.25)
		local ch = player.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		local inCar
		if hrp then
			for _, car in ipairs(CS:GetTagged("HC_Elevator")) do
				if car:IsA("Model") and car.Parent then
					local cf, size = car:GetBoundingBox()
					local l = cf:PointToObjectSpace(hrp.Position)
					if math.abs(l.X) < size.X / 2 and math.abs(l.Z) < size.Z / 2 and math.abs(l.Y) < size.Y / 2 + 3 then inCar = car end
				end
			end
		end
		if inCar ~= shownFor or (inCar and liftTitle:GetAttribute("Stop") ~= inCar:GetAttribute("Stop")) then
			shownFor = inCar
			if inCar then fillLift(inCar); liftTitle:SetAttribute("Stop", inCar:GetAttribute("Stop")) end
			liftPanel.Visible = inCar ~= nil
		end
	end
end)

local vaultPanel, vaultList = panel("The Auto Vault")
local close = Instance.new("TextButton")
close.Size = UDim2.new(0, 30, 0, 30); close.Position = UDim2.new(1, -38, 0, 8); close.BackgroundColor3 = Color3.fromRGB(60, 40, 40)
close.Text = "X"; close.Font = Enum.Font.GothamBold; close.TextSize = 15; close.TextColor3 = Color3.new(1, 1, 1); close.Parent = vaultPanel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)
close.Activated:Connect(function() vaultPanel.Visible = false end)
local toast = Instance.new("TextLabel")
toast.AnchorPoint = Vector2.new(1, 1); toast.Position = UDim2.new(1, -12, 0.5, -200); toast.Size = UDim2.new(0, 260, 0, 34)
toast.BackgroundColor3 = DARK; toast.BackgroundTransparency = 0.1; toast.TextColor3 = Color3.new(1, 1, 1)
toast.Font = Enum.Font.GothamMedium; toast.TextSize = 14; toast.TextWrapped = true; toast.Visible = false; toast.Parent = gui
Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 8)
local toastN = 0
remote.OnClientEvent:Connect(function(kind, data)
	if kind == "VaultMenu" then
		for _, c in ipairs(vaultList:GetChildren()) do if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end end
		if #data == 0 then
			local l = Instance.new("TextLabel"); l.Size = UDim2.new(1, -8, 0, 60); l.BackgroundTransparency = 1; l.TextWrapped = true
			l.Font = Enum.Font.Gotham; l.TextSize = 14; l.TextColor3 = Color3.new(1, 1, 1)
			l.Text = "You don't have a car yet. Pick a starter car at the driving centre!"; l.Parent = vaultList
		end
		for i, c in ipairs(data) do
			local b = button(vaultList, c.name, i, c.class ~= "" and (c.class .. " car") or nil)
			b.Activated:Connect(function() vaultPanel.Visible = false; remote:FireServer("VaultPick", c.id) end)
		end
		vaultPanel.Visible = true
	elseif kind == "Toast" and type(data) == "string" and data ~= "" then
		toastN += 1
		local my = toastN
		toast.Text = data; toast.Visible = true
		task.delay(4, function() if toastN == my then toast.Visible = false end end)
	end
end)
