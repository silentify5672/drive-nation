-- ProgressClient: your money, driver level and clean-driving streak on screen (server: ServerStorage.Progression,
-- DrivingRules). Everything sits at the sides of the screen (creator's rule).
--   * Player card, top-right while walking: cash, level + title, XP bar.
--   * Streak meter, top-right next to the minimap while driving: clean km and the pay/XP bonus.
--   * Level-up banner, and small pop-ups for rewards and for losing the streak.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local notify = ReplicatedStorage:WaitForChild("ProgressNotify")
local TOUCH = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true
local MAP = TOUCH and 112 or 170 -- minimap size (MiniMap script)

local GOLD = Color3.fromRGB(255, 205, 60)
local DARK = Color3.fromRGB(22, 24, 30)
local GREEN = Color3.fromRGB(120, 230, 120)
local RED = Color3.fromRGB(255, 100, 90)

-- same curve as Progression.needFor / levelFor
local function needFor(level) return 150 + 75 * (level - 1) end
local function levelFor(xp)
	local level, left = 1, math.max(0, math.floor(xp or 0))
	while level < 100 and left >= needFor(level) do left -= needFor(level); level += 1 end
	return level, left, needFor(level)
end

local gui = Instance.new("ScreenGui")
gui.Name = "Progress"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(p, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = p end
local function text(parent, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextScaled = true
	for k, v in props do t[k] = v end
	t.Parent = parent
	return t
end
local function money(n)
	local s = tostring(math.floor(n))
	repeat local k; s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
	return "$" .. s
end

---------------------------------------------------------------- player card (walking)
local card = Instance.new("Frame")
card.Name = "Card"
card.AnchorPoint = Vector2.new(1, 0)
card.Position = UDim2.new(1, -12, 0, 12)
card.Size = UDim2.fromOffset(176, 62)
-- (round 51, creator: Roblox's own player list covers the top-right corner on a computer)
-- computer: the card sits bottom-left, just above the cash pill. Phone: top-right as before.
local CARD_BOTTOM = 82 -- px from the bottom of the screen (cash pill: 40 + its 36 height + a 6 gap)
if not TOUCH then
	card.AnchorPoint = Vector2.new(0, 1)
	card.Position = UDim2.new(0, 12, 1, -CARD_BOTTOM)
end
card.BackgroundColor3 = DARK
card.BackgroundTransparency = 0.3
card.Parent = gui
corner(card, 12)
local cash = text(card, { Name = "Cash", Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 0, 24), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = GREEN, Font = Enum.Font.GothamBlack, Text = "$0" })
local lvl = text(card, { Name = "Level", Position = UDim2.fromOffset(10, 31), Size = UDim2.new(1, -20, 0, 15), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD, Text = "Lv 1  New Driver" })
local barBack = Instance.new("Frame")
barBack.Position = UDim2.fromOffset(10, 50)
barBack.Size = UDim2.new(1, -20, 0, 6)
barBack.BackgroundColor3 = Color3.fromRGB(60, 62, 72)
barBack.BorderSizePixel = 0
barBack.Parent = card
corner(barBack, 3)
local barFill = Instance.new("Frame")
barFill.Size = UDim2.fromScale(0, 1)
barFill.BackgroundColor3 = GOLD
barFill.BorderSizePixel = 0
barFill.Parent = barBack
corner(barFill, 3)

---------------------------------------------------------------- cash, always on screen (round 49, creator)
-- computer: bottom-left, on foot and driving (just above the keyboard help line)
-- phone: on foot it is on the card (top-right); driving it sits beside the streak meter, away from the buttons
local cashPill = Instance.new("Frame")
cashPill.Name = "CashPill"
cashPill.BackgroundColor3 = DARK
cashPill.BackgroundTransparency = 0.3
cashPill.Size = UDim2.fromOffset(TOUCH and 96 or 130, TOUCH and 30 or 36)
if TOUCH then
	cashPill.AnchorPoint = Vector2.new(1, 0)
	cashPill.Position = UDim2.new(1, -(MAP + 24 + 118 + 8), 0, 8)
else
	cashPill.AnchorPoint = Vector2.new(0, 1)
	cashPill.Position = UDim2.new(0, 12, 1, -40)
end
cashPill.Parent = gui
corner(cashPill, 10)
local cashPillText = text(cashPill, { Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 1, -8), TextColor3 = GREEN, Font = Enum.Font.GothamBlack, Text = "$0" })
if not TOUCH then cash.Visible = false end -- (the pill shows it on a computer)

local function refreshCard()
	cash.Text = money(player:GetAttribute("Money") or 0)
	cashPillText.Text = "💵 " .. money(player:GetAttribute("Money") or 0)
	local level, into, need = levelFor(player:GetAttribute("XP") or 0)
	lvl.Text = "Lv " .. level .. "  " .. (player:GetAttribute("Title") or "New Driver")
	TweenService:Create(barFill, TweenInfo.new(0.4), { Size = UDim2.fromScale(math.clamp(into / need, 0, 1), 1) }):Play()
end
for _, a in { "Money", "XP", "Title", "Level" } do player:GetAttributeChangedSignal(a):Connect(refreshCard) end
refreshCard()

---------------------------------------------------------------- streak meter (driving)
local streak = Instance.new("Frame")
streak.Name = "Streak"
streak.AnchorPoint = Vector2.new(1, 0)
streak.Position = UDim2.new(1, -(MAP + 24), 0, TOUCH and 8 or 62)
streak.Size = UDim2.fromOffset(TOUCH and 118 or 150, TOUCH and 30 or 34)
streak.BackgroundColor3 = DARK
streak.BackgroundTransparency = 0.3
streak.Visible = false
streak.Parent = gui
corner(streak, 10)
local streakStroke = Instance.new("UIStroke"); streakStroke.Thickness = 2; streakStroke.Color = GREEN; streakStroke.Transparency = 0.4; streakStroke.Parent = streak
local streakText = text(streak, { Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 1, -8), Text = "" })
local flashUntil = 0
local function refreshStreak()
	if os.clock() < flashUntil then return end
	local km = player:GetAttribute("StreakKm") or 0
	local mult = 1 + math.min(0.5, math.floor(km) * 0.1)
	streakText.Text = string.format("🛣 %.1f km  x%.1f", km, mult)
	streakText.TextColor3 = mult > 1 and GREEN or Color3.fromRGB(220, 220, 228)
	streakStroke.Color = mult > 1 and GREEN or Color3.fromRGB(120, 120, 130)
end
player:GetAttributeChangedSignal("StreakKm"):Connect(refreshStreak)
refreshStreak()
-- (round 50) driving cash: "+$1,240  x1.3" under the km meter (DriveCashServer sets DriveTrip / DriveBonus)
local drivePay = Instance.new("Frame")
drivePay.Name = "DrivePay"
drivePay.AnchorPoint = Vector2.new(1, 0)
drivePay.Position = UDim2.new(1, -(MAP + 24), 0, streak.Position.Y.Offset + streak.Size.Y.Offset + 4)
drivePay.Size = UDim2.fromOffset(TOUCH and 118 or 150, TOUCH and 26 or 30)
drivePay.BackgroundColor3 = DARK
drivePay.BackgroundTransparency = 0.3
drivePay.Visible = false
drivePay.Parent = gui
corner(drivePay, 10)
local drivePayText = text(drivePay, { Position = UDim2.fromOffset(8, 3), Size = UDim2.new(1, -16, 1, -6), Text = "", TextColor3 = GREEN })
local function refreshDrivePay()
	local trip = player:GetAttribute("DriveTrip") or 0
	local bonus = player:GetAttribute("DriveBonus") or 1
	drivePayText.Text = "💵 +" .. money(trip) .. (bonus > 1 and string.format("  x%.1f", bonus) or "")
	drivePayText.TextColor3 = bonus > 1 and GOLD or GREEN
end
player:GetAttributeChangedSignal("DriveTrip"):Connect(refreshDrivePay)
player:GetAttributeChangedSignal("DriveBonus"):Connect(refreshDrivePay)
refreshDrivePay()
local function flash(msg, colour, seconds)
	flashUntil = os.clock() + (seconds or 2.5)
	streakText.Text = msg
	streakText.TextColor3 = colour
	streakStroke.Color = colour
	streakStroke.Transparency = 0
	task.delay(seconds or 2.5, function()
		if os.clock() >= flashUntil then streakStroke.Transparency = 0.4; refreshStreak() end
	end)
end

-- walking: card; driving (and not on a test): streak meter
local function hookChar(char)
	local hum = char:WaitForChild("Humanoid")
	local function upd()
		local seat = hum.SeatPart
		local driving = seat ~= nil and seat:IsA("VehicleSeat")
		local car = seat and seat.Parent
		card.Visible = seat == nil
		streak.Visible = driving and not (car and car:GetAttribute("InTest"))
		drivePay.Visible = streak.Visible and not (car and car:GetAttribute("TestDrive"))
		cashPill.Visible = (not TOUCH) or seat ~= nil
	end
	hum:GetPropertyChangedSignal("SeatPart"):Connect(upd)
	upd()
end
if player.Character then task.spawn(hookChar, player.Character) end
player.CharacterAdded:Connect(hookChar)

---------------------------------------------------------------- level-up banner + reward pop-ups
local banner = Instance.new("Frame")
banner.Name = "LevelUp"
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, 70)
banner.Size = UDim2.fromOffset(300, 74)
banner.BackgroundColor3 = DARK
banner.BackgroundTransparency = 0.1
banner.Visible = false
banner.Parent = gui
corner(banner, 14)
local bStroke = Instance.new("UIStroke"); bStroke.Color = GOLD; bStroke.Thickness = 3; bStroke.Parent = banner
local bTitle = text(banner, { Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 32), Font = Enum.Font.GothamBlack, TextColor3 = GOLD, Text = "LEVEL UP!" })
local bSub = text(banner, { Position = UDim2.fromOffset(10, 42), Size = UDim2.new(1, -20, 0, 22), Text = "" })
local bannerId = 0
local function showBanner(title, sub, colour)
	if TOUCH then
		-- phones (19 Nov): the thin line at the top instead of a big banner
		local lt = player.PlayerGui:FindFirstChild("LocalToast")
		if lt then lt:Fire({ icon = "⭐", title = title, text = sub, colour = colour, time = 3 }) return end
	end
	bannerId += 1
	local my = bannerId
	bTitle.Text = title
	bSub.Text = sub
	bTitle.TextColor3 = colour or GOLD
	bStroke.Color = colour or GOLD
	banner.Visible = true
	banner.Size = UDim2.fromOffset(240, 60)
	TweenService:Create(banner, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(300, 74) }):Play()
	task.delay(3.2, function() if bannerId == my then banner.Visible = false end end)
end

-- small "+$50 +20 XP" that floats up under the card / streak meter
local function popup(msg, colour)
	if card.Visible and not TOUCH then
		-- computer on foot: float up from just above the card (bottom-left)
		local t = text(gui, {
			AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(200, 22), TextXAlignment = Enum.TextXAlignment.Left,
			Text = msg, TextColor3 = colour or GREEN, TextStrokeTransparency = 0.3, Font = Enum.Font.GothamBlack,
			Position = UDim2.new(0, 14, 1, -(CARD_BOTTOM + card.Size.Y.Offset + 6)),
		})
		TweenService:Create(t, TweenInfo.new(2.2), { Position = t.Position - UDim2.fromOffset(0, 26), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.delay(2.3, function() t:Destroy() end)
		return
	end
	local anchor = card.Visible and card or (drivePay.Visible and drivePay) or streak
	local t = text(gui, {
		AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(200, 22), TextXAlignment = Enum.TextXAlignment.Right,
		Text = msg, TextColor3 = colour or GREEN, TextStrokeTransparency = 0.3, Font = Enum.Font.GothamBlack,
		Position = UDim2.new(anchor.Position.X.Scale, anchor.Position.X.Offset, 0, anchor.Position.Y.Offset + anchor.Size.Y.Offset + 6),
	})
	TweenService:Create(t, TweenInfo.new(2.2), { Position = t.Position + UDim2.fromOffset(0, 26), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(2.3, function() t:Destroy() end)
end

notify.OnClientEvent:Connect(function(kind, d)
	if kind == "LevelUp" then
		showBanner("LEVEL UP!  Lv " .. d.level, d.title, GOLD)
	elseif kind == "Reward" then
		local parts = {}
		if d.cash and d.cash > 0 then table.insert(parts, "+" .. money(d.cash)) end
		if d.xp and d.xp > 0 then table.insert(parts, "+" .. d.xp .. " XP") end
		if #parts > 0 then popup(table.concat(parts, "  ")) end
	elseif kind == "StreakKm" then
		flash(string.format("✨ %d km clean!  x%.1f", d.km, d.mult), GREEN, 2.5)
		popup("+10 XP", GOLD)
	elseif kind == "StreakLost" then
		if (d.had or 0) >= 0.1 then
			flash("💥 " .. d.text .. " Streak lost", RED, 3)
		end
	end
end)
