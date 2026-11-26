-- ShopClient: the Shop button (left column, under My Cars, on foot) and the Shop panel (left side).
-- Two tabs: game passes and cash / boosts. Prices in Robux come from ReplicatedStorage.ShopConfig.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Shop = require(ReplicatedStorage:WaitForChild("ShopConfig"))
local msgEvent = ReplicatedStorage:WaitForChild("ShopMessage", 30)
local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local DARK = Color3.fromRGB(20, 24, 32)
local GOLD = Color3.fromRGB(255, 205, 40)
local ROBUX = Color3.fromRGB(40, 160, 85)

local gui = Instance.new("ScreenGui")
gui.Name = "ShopGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 8 -- (round 51: above the side buttons' names)
gui.Parent = player:WaitForChild("PlayerGui")
local function corner(o, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = o end
local function label(parent, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Font = Enum.Font.GothamBold
	t.TextXAlignment = Enum.TextXAlignment.Left
	for k, v in props do t[k] = v end
	t.Parent = parent
	return t
end

-- the Shop button (same look as My Cars)
local btn = Instance.new("TextButton")
btn.Name = "ShopButton"
btn.Position = UDim2.fromOffset(12, 314)
btn.Size = UDim2.fromOffset(52, 52)
btn.BackgroundColor3 = Color3.fromRGB(20, 24, 32)
btn.BackgroundTransparency = 0.35
btn.Text = "🛒"
btn.TextScaled = true
btn.Font = Enum.Font.GothamBold
btn.Parent = gui
corner(btn, 12)
local bs = Instance.new("UIStroke"); bs.Color = Color3.new(1, 1, 1); bs.Transparency = 0.5; bs.Thickness = 2; bs.Parent = btn
local pad = Instance.new("UIPadding")
for _, k in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do pad[k] = UDim.new(0, 8) end
pad.Parent = btn
label(btn, { Position = UDim2.new(1, 6, 0.5, -9), Size = UDim2.fromOffset(80, 18), TextSize = 14, TextStrokeTransparency = 0.5, Text = "Shop" })

-- the panel
local PW, PH = 460, 420
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromOffset(PW, PH)
panel.BackgroundColor3 = DARK
panel.BackgroundTransparency = 0.04
panel.Visible = false
panel.Parent = gui
corner(panel, 14)
local ps = Instance.new("UIStroke"); ps.Color = GOLD; ps.Transparency = 0.5; ps.Thickness = 2; ps.Parent = panel
local sc = Instance.new("UIScale"); sc.Parent = panel
local function fit()
	local vs = workspace.CurrentCamera.ViewportSize
	local s = math.clamp(math.min((vs.X - 90) / PW, (vs.Y - 70) / PH), 0.45, 1)
	sc.Scale = s
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, math.max(10, math.floor((vs.Y - PH * s) / 2))) -- (round 51: centred)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()
label(panel, { Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -70, 0, 30), Font = Enum.Font.GothamBlack, TextSize = 24, TextColor3 = GOLD, Text = "🛒  SHOP" })
local close = Instance.new("TextButton")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -12, 0, 10)
close.Size = UDim2.fromOffset(40, 34)
close.BackgroundColor3 = Color3.fromRGB(70, 74, 88)
close.Text = "X"
close.Font = Enum.Font.GothamBlack
close.TextSize = 20
close.TextColor3 = Color3.new(1, 1, 1)
close.Parent = panel
corner(close, 8)

local tab = "Passes"
local tabs = {}
for i, t in { { "Passes", "⭐ Passes" }, { "Cash", "💵 Cash" }, { "Boosts", "⚡ Boosts" } } do
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromOffset(16 + (i - 1) * 142, 48)
	b.Size = UDim2.fromOffset(132, 30)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 15
	b.Text = t[2]
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Parent = panel
	corner(b, 15)
	tabs[t[1]] = b
end
local list = Instance.new("ScrollingFrame")
list.BackgroundTransparency = 1
list.Position = UDim2.fromOffset(12, 88)
list.Size = UDim2.new(1, -20, 1, -130)
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollBarThickness = 7
list.ScrollBarImageColor3 = GOLD
list.BorderSizePixel = 0
list.Parent = panel
local ll = Instance.new("UIListLayout"); ll.Padding = UDim.new(0, 8); ll.SortOrder = Enum.SortOrder.LayoutOrder; ll.Parent = list
local status = label(panel, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -10), Size = UDim2.new(1, -32, 0, 28), Font = Enum.Font.GothamMedium, TextSize = 14, TextWrapped = true, TextColor3 = Color3.fromRGB(190, 200, 220), Text = "" })

local livePrice = {} -- [id] = price in Robux for this player (from Roblox)
local function owns(p)
	return player:GetAttribute(p.key == "VIP" and "VIP" or ("Pass_" .. p.key)) == true
end

local function row(item, isPass, order)
	local f = Instance.new("Frame")
	f.LayoutOrder = order
	f.Size = UDim2.new(1, -8, 0, 84)
	f.BackgroundColor3 = Color3.fromRGB(34, 40, 54)
	f.Parent = list
	corner(f, 12)
	label(f, { Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(56, 84), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 36, Text = item.icon })
	label(f, { Position = UDim2.fromOffset(72, 10), Size = UDim2.new(1, -200, 0, 26), Font = Enum.Font.GothamBlack, TextSize = 19, Text = item.name })
	label(f, { Position = UDim2.fromOffset(72, 36), Size = UDim2.new(1, -200, 0, 40), Font = Enum.Font.Gotham, TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(190, 200, 220), Text = item.desc })
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, -10, 0.5, 0)
	b.Size = UDim2.fromOffset(110, 44)
	b.Font = Enum.Font.GothamBlack
	b.TextSize = 16
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextWrapped = true
	b.Parent = f
	corner(b, 10)
	if item.tag then
		local tg = label(f, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 3), Size = UDim2.fromOffset(110, 14), TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBlack, TextSize = 11, TextColor3 = GOLD, Text = item.tag })
		tg.ZIndex = 2
	end
	if isPass and owns(item) then
		b.Text = "OWNED ✓"
		b.BackgroundColor3 = Color3.fromRGB(70, 76, 92)
	elseif item.id == 0 then
		b.Text = "Coming soon"
		b.TextSize = 13
		b.BackgroundColor3 = Color3.fromRGB(70, 76, 92)
	else
		b.Text = "R$ " .. (livePrice[item.id] or item.robux)
		b.BackgroundColor3 = ROBUX
		-- (round 51) Roblox may set a different price per country (Managed Pricing): show the real one
		if not livePrice[item.id] then
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(item.id, isPass and Enum.InfoType.GamePass or Enum.InfoType.Product)
				end)
				if ok and info and info.PriceInRobux then
					livePrice[item.id] = info.PriceInRobux
					if b.Parent then b.Text = "R$ " .. info.PriceInRobux end
				elseif ok and info and isPass and not info.IsForSale then
					if b.Parent then b.Text = "Coming soon"; b.TextSize = 13; b.BackgroundColor3 = Color3.fromRGB(70, 76, 92) end
				end
			end)
		end
	end
	b.Activated:Connect(function()
		if isPass and owns(item) then status.Text = "You already have " .. item.name .. "." return end
		if item.id == 0 then status.Text = item.name .. " isn't in the shop yet. Check back soon!" return end
		if isPass then
			MarketplaceService:PromptGamePassPurchase(player, item.id)
		else
			MarketplaceService:PromptProductPurchase(player, item.id)
		end
	end)
end

local function refresh()
	for _, c in list:GetChildren() do if c:IsA("Frame") then c:Destroy() end end
	for k, b in tabs do b.BackgroundColor3 = (k == tab) and Color3.fromRGB(255, 160, 20) or Color3.fromRGB(60, 66, 82) end
	if tab == "Passes" then
		for i, p in Shop.Passes do row(p, true, i) end
	else
		local n = 0
		for _, p in Shop.Products do
			local isCash = p.cash ~= nil
			if (tab == "Cash") == isCash then n += 1; row(p, false, n) end
		end
	end
	local boost = player:GetAttribute("XPBoostUntil")
	if boost and boost > os.time() then
		status.Text = string.format("XP boost on: %d min left", math.ceil((boost - os.time()) / 60))
	end
end
for k, b in tabs do b.Activated:Connect(function() tab = k; status.Text = ""; refresh() end) end
close.Activated:Connect(function() panel.Visible = false end)
btn.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then status.Text = ""; refresh() end
end)
for _, a in { "VIP", "Pass_DoubleCash" } do
	player:GetAttributeChangedSignal(a):Connect(function() if panel.Visible then refresh() end end)
end
if msgEvent then msgEvent.OnClientEvent:Connect(function(text) status.Text = text; if panel.Visible then refresh() end end) end

-- only on foot (in a car the left column is for driving buttons)
local function place()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seated = hum and hum.SeatPart ~= nil
	btn.Visible = not seated
	if seated then panel.Visible = false end
end
local function hookChar(char)
	local hum = char:WaitForChild("Humanoid")
	hum:GetPropertyChangedSignal("SeatPart"):Connect(place)
	place()
end
if player.Character then task.spawn(hookChar, player.Character) end
player.CharacterAdded:Connect(hookChar)
