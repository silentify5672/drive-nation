-- EmoteMenu: an Emote button (key B) for everyone while on foot.
-- Built-in emotes work for every avatar; "My emotes" opens Roblox's own emote wheel with the player's equipped emotes.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer

local EMOTES = {
	{ name = "wave", label = "Wave", icon = "👋" },
	{ name = "point", label = "Point", icon = "👉" },
	{ name = "cheer", label = "Cheer", icon = "🎉" },
	{ name = "laugh", label = "Laugh", icon = "😂" },
	{ name = "dance", label = "Dance 1", icon = "🕺" },
	{ name = "dance2", label = "Dance 2", icon = "💃" },
	{ name = "dance3", label = "Dance 3", icon = "✨" },
}
local TOUCH = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true -- (round 51: phone test mode too)

---------------------------------------------------------------- screen
local gui = Instance.new("ScreenGui")
gui.Name = "EmoteMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5

local function round(obj, r)
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 12); c.Parent = obj
end
local function outline(obj, t)
	local st = Instance.new("UIStroke"); st.Color = Color3.new(1, 1, 1); st.Transparency = t or 0.5; st.Thickness = 2
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; st.Parent = obj
	return st
end

local btn = Instance.new("TextButton")
btn.Name = "EmoteButton"
btn.Position = UDim2.fromOffset(12, 82)
btn.Size = UDim2.fromOffset(52, 52)
btn.BackgroundColor3 = Color3.fromRGB(20, 24, 32)
btn.BackgroundTransparency = 0.35
btn.Text = "💃"
btn.TextScaled = true
btn.Font = Enum.Font.GothamBold
btn.TextColor3 = Color3.new(1, 1, 1)
btn.Parent = gui
round(btn)
local btnStroke = outline(btn)
local bp = Instance.new("UIPadding")
for _, k in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do bp[k] = UDim.new(0, 8) end
bp.Parent = btn
local hint = Instance.new("TextLabel")
hint.BackgroundTransparency = 1
hint.Position = UDim2.new(1, 6, 0.5, -9)
hint.Size = UDim2.fromOffset(90, 18)
hint.TextXAlignment = Enum.TextXAlignment.Left
hint.Font = Enum.Font.GothamBold
hint.TextSize = 14
hint.TextColor3 = Color3.new(1, 1, 1)
hint.TextStrokeTransparency = 0.5
hint.Text = TOUCH and "Emote" or "Emote (B)"
hint.Parent = btn

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Position = UDim2.fromOffset(12, 202) -- below the Emote and Daily reward buttons
panel.Size = UDim2.fromOffset(232, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundColor3 = Color3.fromRGB(20, 24, 32)
panel.BackgroundTransparency = 0.2
panel.Visible = false
panel.Parent = gui
round(panel, 14)
outline(panel, 0.6)
local pp = Instance.new("UIPadding")
for _, k in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do pp[k] = UDim.new(0, 8) end
pp.Parent = panel
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.fromOffset(104, 40)
grid.CellPadding = UDim2.fromOffset(8, 8)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = panel

local function setOpen(open)
	panel.Visible = open
	btnStroke.Color = open and Color3.fromRGB(255, 220, 80) or Color3.new(1, 1, 1)
	btnStroke.Transparency = open and 0 or 0.5
end

---------------------------------------------------------------- playing
local function play(name)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local animate = char and char:FindFirstChild("Animate")
	local pe = animate and animate:FindFirstChild("PlayEmote")
	if not (hum and pe) or hum.Sit or hum.Health <= 0 then return end
	pcall(function() pe:Invoke(name) end)
end

local function option(order, icon, label, onClick)
	local b = Instance.new("TextButton")
	b.LayoutOrder = order
	b.BackgroundColor3 = Color3.fromRGB(45, 52, 68)
	b.AutoButtonColor = true
	b.Text = icon .. " " .. label
	b.Font = Enum.Font.GothamBold
	b.TextSize = 15
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Parent = panel
	round(b, 10)
	b.Activated:Connect(function()
		setOpen(false)
		onClick()
	end)
	return b
end

for i, e in EMOTES do
	option(i, e.icon, e.label, function() play(e.name) end)
end
-- the player's own equipped Roblox emotes (shown only if they have some)
local mine = option(100, "⭐", "My emotes", function()
	pcall(function() GuiService:SetEmotesMenuOpen(true) end)
end)
mine.BackgroundColor3 = Color3.fromRGB(120, 90, 20)
mine.Visible = false

local function refreshMine()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local desc = hum and hum:FindFirstChildOfClass("HumanoidDescription")
	local n = 0
	if desc then
		local ok, eq = pcall(function() return desc:GetEquippedEmotes() end)
		if ok and eq then n = #eq end
	end
	mine.Visible = n > 0
end

btn.Activated:Connect(function() setOpen(not panel.Visible) end)

---------------------------------------------------------------- only on foot
local function refreshVisible()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local onFoot = hum and hum.Health > 0 and not hum.SeatPart
	btn.Visible = onFoot == true
	if not onFoot then setOpen(false) end
end

local function hook(char)
	local hum = char:WaitForChild("Humanoid")
	hum.Seated:Connect(function() task.defer(refreshVisible) end)
	hum.Died:Connect(refreshVisible)
	task.delay(1, refreshMine)
	refreshVisible()
end
if player.Character then task.spawn(hook, player.Character) end
player.CharacterAdded:Connect(hook)

-- key B (not while typing in chat or driving)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.B and btn.Visible then
		setOpen(not panel.Visible)
	end
end)

gui.Parent = player:WaitForChild("PlayerGui")
refreshVisible()
