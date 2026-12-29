-- JobBoardClient (round 49, creator 17 Nov: a job board like "Can You Pass A Driving Test?").
-- A side button opens a panel at the left edge (never over the middle of the road). It lists the jobs you can do,
-- highest MINIMUM pay first, then locked jobs (greyed, with the licence they need). Tap a job: a short card with
-- what to do, where it starts and the minimum pay, and a button that sets the GPS route to the job's pickup.
-- Data: ReplicatedStorage.JobBoard (JobBoardServer).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("JobBoard")
local TOUCH = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

local GOLD = Color3.fromRGB(255, 205, 60)
local DARK = Color3.fromRGB(22, 24, 30)
local CARD = Color3.fromRGB(40, 44, 54)
local GREEN = Color3.fromRGB(110, 220, 130)
local GREY = Color3.fromRGB(140, 142, 150)
local PURPLE = Color3.fromRGB(120, 60, 200)

local gui = Instance.new("ScreenGui")
gui.Name = "JobBoard"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5 -- (2 Dec) same layer as the other side buttons, so open panels (garage, My Cars...) cover it
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(p, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = p end
local function text(parent, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextScaled = false
	t.TextSize = 14
	t.TextXAlignment = Enum.TextXAlignment.Left
	for k, v in props do t[k] = v end
	t.Parent = parent
	return t
end
local function money(n)
	local s = tostring(math.floor(n))
	repeat local k; s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
	return "$" .. s
end

---------------------------------------------------------------- side button (HudLayout lines it up with the others)
local btn = Instance.new("TextButton")
btn.Name = "JobsButton"
btn.Position = UDim2.fromOffset(12, 258)
btn.Size = UDim2.fromOffset(52, 52)
btn.BackgroundColor3 = DARK
btn.BackgroundTransparency = 0.3
btn.Text = "📋"
btn.TextScaled = true
btn.Font = Enum.Font.GothamBold
btn.Parent = gui
corner(btn, 12)
local bpad = Instance.new("UIPadding"); for _, k in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do bpad[k] = UDim.new(0, 8) end; bpad.Parent = btn
text(btn, { Name = "Hint", Position = UDim2.new(1, 6, 0.5, -9), Size = UDim2.fromOffset(100, 18), Text = "Jobs", TextStrokeTransparency = 0.5 })

---------------------------------------------------------------- panel (left edge)
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0, 0.5)
panel.Position = UDim2.new(0, 76, 0.5, 0)
panel.Size = UDim2.new(0, TOUCH and 300 or 360, 0.78, 0)
panel.BackgroundColor3 = DARK
panel.BackgroundTransparency = 0.08
panel.Visible = false
panel.Parent = gui
corner(panel, 14)
local psc = Instance.new("UISizeConstraint"); psc.MaxSize = Vector2.new(400, 560); psc.Parent = panel
text(panel, { Text = "📋 JOB BOARD", Font = Enum.Font.GothamBlack, TextSize = 18, TextColor3 = GOLD, Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -60, 0, 24) })
text(panel, { Text = "Minimum pay shown. Drive well for more!", TextSize = 12, TextColor3 = GREY, Font = Enum.Font.GothamMedium,
	Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -28, 0, 16) })
local close = Instance.new("TextButton")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -10, 0, 10)
close.Size = UDim2.fromOffset(32, 32)
close.BackgroundColor3 = Color3.fromRGB(150, 45, 45)
close.Text = "X"
close.TextColor3 = Color3.new(1, 1, 1)
close.Font = Enum.Font.GothamBold
close.TextSize = 16
close.Parent = panel
corner(close, 16)

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(10, 56)
list.Size = UDim2.new(1, -20, 1, -66)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 5
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = panel
local ll = Instance.new("UIListLayout"); ll.Padding = UDim.new(0, 5); ll.SortOrder = Enum.SortOrder.LayoutOrder; ll.Parent = list

-- details card (covers the list while open)
local card = Instance.new("Frame")
card.Position = UDim2.fromOffset(10, 56)
card.Size = UDim2.new(1, -20, 1, -66)
card.BackgroundColor3 = CARD
card.Visible = false
card.Parent = panel
corner(card, 10)
local cTitle = text(card, { Font = Enum.Font.GothamBlack, TextSize = 17, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 44) })
local cBody = text(card, { Font = Enum.Font.GothamMedium, TextSize = 14, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
	Position = UDim2.fromOffset(12, 58), Size = UDim2.new(1, -24, 1, -168), RichText = true })
local cRoute = Instance.new("TextButton")
cRoute.AnchorPoint = Vector2.new(0.5, 1)
cRoute.Position = UDim2.new(0.5, 0, 1, -56)
cRoute.Size = UDim2.new(1, -24, 0, 40)
cRoute.BackgroundColor3 = PURPLE
cRoute.Text = "📍 Set GPS route"
cRoute.TextColor3 = Color3.new(1, 1, 1)
cRoute.Font = Enum.Font.GothamBold
cRoute.TextSize = 16
cRoute.Parent = card
corner(cRoute, 10)
local cBack = Instance.new("TextButton")
cBack.AnchorPoint = Vector2.new(0.5, 1)
cBack.Position = UDim2.new(0.5, 0, 1, -10)
cBack.Size = UDim2.new(1, -24, 0, 36)
cBack.BackgroundColor3 = Color3.fromRGB(70, 72, 84)
cBack.Text = "Back to the list"
cBack.TextColor3 = Color3.new(1, 1, 1)
cBack.Font = Enum.Font.GothamBold
cBack.TextSize = 15
cBack.Parent = card
corner(cBack, 10)

---------------------------------------------------------------- waypoint (same marker the big map uses)
local function setWaypoint(pos)
	if _G.DN_SetWaypoint then _G.DN_SetWaypoint(pos) return end
	local f = player.PlayerGui:FindFirstChild("MapMarkers")
	if not f then return end
	local w = f:FindFirstChild("Waypoint") or Instance.new("Vector3Value")
	w.Name = "Waypoint"
	w.Value = pos
	w:SetAttribute("Route", true)
	w:SetAttribute("Icon", "📍")
	w:SetAttribute("Color", Color3.fromRGB(150, 70, 255))
	w.Parent = f
end

local current
local function showCard(j)
	current = j
	cTitle.Text = j.icon .. " " .. j.name
	local lines = {
		j.desc or "",
		"",
		"<b>Starts at:</b> " .. (j.where or "?"),
		"<b>Minimum pay:</b> <font color='#6EDC82'>" .. money(j.minPay) .. "</font>",
		"",
		"Earn more by driving cleanly and on time.",
	}
	if j.locked then table.insert(lines, 1, "<font color='#FF8A80'>🔒 You need a C" .. j.lic .. " licence.</font>") end
	cBody.Text = table.concat(lines, "\n")
	card.Visible = true
	list.Visible = false
end
cBack.Activated:Connect(function() card.Visible = false; list.Visible = true end)
cRoute.Activated:Connect(function()
	if current and current.pos then
		setWaypoint(current.pos)
		cRoute.Text = "Route set! Follow the purple line."
		task.delay(2, function() cRoute.Text = "📍 Set GPS route" end)
	end
end)

local function row(j, i)
	local b = Instance.new("TextButton")
	b.LayoutOrder = i
	b.Size = UDim2.new(1, -6, 0, 44)
	b.BackgroundColor3 = j.locked and Color3.fromRGB(32, 34, 40) or CARD
	b.AutoButtonColor = true
	b.Text = ""
	b.Parent = list
	corner(b, 8)
	local dim = j.locked and 0.45 or 0
	text(b, { Text = j.icon, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(4, 0), Size = UDim2.new(0, 34, 1, 0), TextTransparency = dim })
	text(b, { Text = j.name, TextSize = 14, Position = UDim2.fromOffset(40, 5), Size = UDim2.new(1, -130, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, TextTransparency = dim })
	text(b, { Text = j.locked and ("🔒 C" .. j.lic .. " licence") or j.where, TextSize = 11, Font = Enum.Font.GothamMedium,
		TextColor3 = j.locked and Color3.fromRGB(255, 140, 130) or GREY, Position = UDim2.fromOffset(40, 23), Size = UDim2.new(1, -130, 0, 15), TextTruncate = Enum.TextTruncate.AtEnd })
	text(b, { Text = money(j.minPay), TextSize = 16, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = j.locked and GREY or GREEN, Position = UDim2.new(1, -90, 0, 0), Size = UDim2.new(0, 80, 1, 0) })
	b.Activated:Connect(function() showCard(j) end)
end

local function refresh()
	for _, c in list:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	local ok, jobs = pcall(function() return remote:InvokeServer() end)
	if not ok or type(jobs) ~= "table" then
		text(list, { Text = "Couldn't load jobs. Try again.", Size = UDim2.new(1, 0, 0, 30) })
		return
	end
	local shownLockedHeader = false
	for i, j in jobs do
		if j.locked and not shownLockedHeader then
			shownLockedHeader = true
			text(list, { LayoutOrder = i - 0.5, Text = "Locked jobs", TextSize = 13, TextColor3 = GREY, Size = UDim2.new(1, 0, 0, 22) })
		end
		row(j, i)
	end
end

local function setOpen(v)
	panel.Visible = v
	if v then card.Visible = false; list.Visible = true; refresh() end
end
btn.Activated:Connect(function() setOpen(not panel.Visible) end)
close.Activated:Connect(function() setOpen(false) end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.J then setOpen(not panel.Visible) end
end)

---------------------------------------------------------------- where the button goes
-- on foot: in the left column (HudLayout). In a car: a small button top-left, under the Traffic / Admin buttons,
-- and the panel closes by itself once you drive off (so it never covers the road while moving).
local function hookChar(char)
	local hum = char:WaitForChild("Humanoid")
	local function upd()
		local seated = hum.SeatPart ~= nil
		btn:SetAttribute("InCar", seated)
		if not seated and btn:FindFirstChild("Hint") then btn.Hint.Visible = true end
		if seated then
			btn.AnchorPoint = Vector2.zero
			btn.Size = UDim2.fromOffset(40, 40)
			btn.Position = UDim2.fromOffset(12, 168)
			btn.Hint.Visible = not TOUCH
			-- (2026-11-17, creator: phone buttons overlapping) on a phone it goes in the same row as Engine / Gears,
			-- just right of Gears, and the same size (it used to sit on top of the P button)
			if TOUCH then
				task.spawn(function()
					while hum.SeatPart ~= nil and btn.Parent do
						local hud = player.PlayerGui:FindFirstChild("CarHUD")
						local gears = hud and hud:FindFirstChild("Btn_Gears", true)
						if gears and gears.AbsoluteSize.X > 0 then
							local base = btn.Parent.AbsolutePosition
							local x = gears.AbsolutePosition.X + gears.AbsoluteSize.X * 1.18 - base.X
							local y = gears.AbsolutePosition.Y - base.Y
							local want = UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5))
							if btn.Position ~= want then btn.Position = want end
							local sz = UDim2.fromOffset(gears.AbsoluteSize.X, gears.AbsoluteSize.Y)
							if btn.Size ~= sz then btn.Size = sz end
						end
						task.wait(0.4)
					end
				end)
			end
		end
	end
	hum:GetPropertyChangedSignal("SeatPart"):Connect(upd)
	upd()
end
if player.Character then task.spawn(hookChar, player.Character) end
player.CharacterAdded:Connect(hookChar)
task.spawn(function()
	while true do
		task.wait(0.5)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		if panel.Visible and seat and seat.AssemblyLinearVelocity.Magnitude > 12 then setOpen(false) end
	end
end)
