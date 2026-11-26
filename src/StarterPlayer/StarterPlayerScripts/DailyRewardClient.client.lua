-- DailyRewardClient: the gift button + 7-day reward panel (your cash is on the player card: ProgressClient) (server: DailyRewardServer).
-- The button sits top-left, right of the Emote button, only while walking (hidden in cars so it never covers the
-- driving buttons). It glows when a reward is ready, and the panel opens once by itself when you join.
-- (2026-11-18) The panel has 3 tabs: Daily, Playtime (gifts at 5/10/20/30 min a day, ExtraRewardsServer) and Codes.
-- The text next to the button counts down to the next playtime gift.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("DailyReward")
local TOUCH = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

local GOLD = Color3.fromRGB(255, 205, 60)
local DARK = Color3.fromRGB(22, 24, 30)
local CARD = Color3.fromRGB(40, 44, 54)

local gui = Instance.new("ScreenGui")
gui.Name = "DailyReward"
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

---------------------------------------------------------------- gift button + cash
local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.BackgroundTransparency = 1
bar.Position = UDim2.fromOffset(12, 142) -- straight under the Emote button, same size (the emote list opens below this)
bar.Size = UDim2.fromOffset(52, 52)
bar.Parent = gui

local gift = Instance.new("TextButton")
gift.Name = "Gift"
gift.Size = UDim2.fromOffset(52, 52)
gift.BackgroundColor3 = DARK
gift.BackgroundTransparency = 0.3
gift.Text = "🎁"
gift.TextScaled = true
gift.Font = Enum.Font.GothamBold
gift.Parent = bar
corner(gift, 12)
local giftPad = Instance.new("UIPadding"); for _, k in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do giftPad[k] = UDim.new(0, 8) end; giftPad.Parent = gift
local giftStroke = Instance.new("UIStroke"); giftStroke.Color = GOLD; giftStroke.Thickness = 2; giftStroke.Transparency = 1; giftStroke.Parent = gift
local dot = Instance.new("Frame")
dot.Name = "Ready"
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.new(1, -2, 0, 2)
dot.Size = UDim2.fromOffset(14, 14)
dot.BackgroundColor3 = Color3.fromRGB(235, 60, 60)
dot.Visible = false
dot.Parent = gift
corner(dot, 7)

local giftHint = text(gift, {
	Name = "Hint", Position = UDim2.new(1, 6, 0.5, -9), Size = UDim2.fromOffset(90, 18), TextScaled = false, TextSize = 14,
	Text = "Daily", TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.5,
})

---------------------------------------------------------------- panel
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(560, 300)
panel.BackgroundColor3 = DARK
panel.Visible = false
panel.Parent = gui
corner(panel, 16)
-- shrink on small screens so it always fits
local scale = Instance.new("UIScale"); scale.Parent = panel
local function fit()
	local vs = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.min(1, (vs.X - 40) / 560, (vs.Y - 40) / 300)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()

-- tabs: Daily / Playtime / Codes
local extra = ReplicatedStorage:WaitForChild("ExtraRewards", 15)
local pages, tabs = {}, {}
local function page(name)
	local f = Instance.new("Frame")
	f.Name = name .. "Page"
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromScale(1, 1)
	f.Visible = false
	f.Parent = panel
	pages[name] = f
	return f
end
local dailyPage, playPage, codesPage = page("Daily"), page("Playtime"), page("Codes")
local showTab -- set further down
for i, t in { { "Daily", "📅 Daily" }, { "Playtime", "⏰ Playtime" }, { "Codes", "🔑 Codes" } } do
	local b = Instance.new("TextButton")
	b.Name = "Tab" .. t[1]
	b.Position = UDim2.fromOffset(20 + (i - 1) * 128, 12)
	b.Size = UDim2.fromOffset(120, 34)
	b.BackgroundColor3 = CARD
	b.Text = t[2]
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 16
	b.AutoButtonColor = true
	b.Parent = panel
	corner(b, 8)
	b.Activated:Connect(function() showTab(t[1]) end)
	tabs[t[1]] = b
end
local sub = text(panel, { Text = "", Position = UDim2.fromOffset(20, 52), Size = UDim2.new(1, -40, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(200, 200, 210) })
local close = Instance.new("TextButton")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -12, 0, 12)
close.Size = UDim2.fromOffset(40, 36)
close.BackgroundColor3 = Color3.fromRGB(70, 72, 84)
close.Text = "X"
close.TextColor3 = Color3.new(1, 1, 1)
close.Font = Enum.Font.GothamBold
close.TextSize = 20
close.Parent = panel
corner(close, 8)
close.ZIndex = 3

local cards = {}
for d = 1, 7 do
	local big = d == 7
	local c = Instance.new("Frame")
	c.Name = "Day" .. d
	c.Position = UDim2.fromOffset(20 + (d - 1) * 74, 76)
	c.Size = UDim2.fromOffset(big and 72 or 66, 132)
	c.BackgroundColor3 = CARD
	c.Parent = panel
	corner(c, 10)
	local st = Instance.new("UIStroke"); st.Thickness = 2; st.Color = GOLD; st.Transparency = 1; st.Parent = c
	text(c, { Text = "Day " .. d, Position = UDim2.fromOffset(4, 6), Size = UDim2.new(1, -8, 0, 18), TextColor3 = Color3.fromRGB(190, 190, 200) })
	text(c, { Text = big and "🏆" or "💵", Position = UDim2.fromOffset(4, 28), Size = UDim2.new(1, -8, 0, 36) })
	local amt = text(c, { Text = "", Position = UDim2.fromOffset(4, 70), Size = UDim2.new(1, -8, 0, 36), TextWrapped = true, TextColor3 = Color3.fromRGB(120, 230, 120) })
	local tick = text(c, { Text = "✓", Position = UDim2.fromOffset(4, 106), Size = UDim2.new(1, -8, 0, 20), TextColor3 = Color3.fromRGB(120, 230, 120), Visible = false })
	cards[d] = { frame = c, stroke = st, amt = amt, tick = tick }
end

local claimBtn = Instance.new("TextButton")
claimBtn.AnchorPoint = Vector2.new(0.5, 1)
claimBtn.Position = UDim2.new(0.5, 0, 1, -16)
claimBtn.Size = UDim2.fromOffset(260, 52)
claimBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 80)
claimBtn.Text = "CLAIM"
claimBtn.TextColor3 = Color3.new(1, 1, 1)
claimBtn.Font = Enum.Font.GothamBlack
claimBtn.TextSize = 22
claimBtn.Parent = panel
corner(claimBtn, 12)

-- the daily things live on the Daily tab
sub.Parent = dailyPage
for _, c in cards do c.frame.Parent = dailyPage end
claimBtn.Parent = dailyPage

---------------------------------------------------------------- Playtime tab
local playSub = text(playPage, { Text = "Play and get a free gift! New gifts every day.", Position = UDim2.fromOffset(20, 52), Size = UDim2.new(1, -40, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(200, 200, 210) })
local giftCards = {}
for i = 1, 4 do
	local c = Instance.new("Frame")
	c.Name = "Gift" .. i
	c.Position = UDim2.fromOffset(20 + (i - 1) * 132, 76)
	c.Size = UDim2.fromOffset(122, 132)
	c.BackgroundColor3 = CARD
	c.Parent = playPage
	corner(c, 10)
	local st = Instance.new("UIStroke"); st.Thickness = 2; st.Color = GOLD; st.Transparency = 1; st.Parent = c
	local mins = text(c, { Text = "", Position = UDim2.fromOffset(4, 6), Size = UDim2.new(1, -8, 0, 18), TextColor3 = Color3.fromRGB(190, 190, 200) })
	local icon = text(c, { Text = i == 4 and "🏆" or "🎁", Position = UDim2.fromOffset(4, 28), Size = UDim2.new(1, -8, 0, 36) })
	local amt = text(c, { Text = "", Position = UDim2.fromOffset(4, 70), Size = UDim2.new(1, -8, 0, 22), TextColor3 = Color3.fromRGB(120, 230, 120) })
	local barBg = Instance.new("Frame")
	barBg.Position = UDim2.fromOffset(10, 104)
	barBg.Size = UDim2.new(1, -20, 0, 10)
	barBg.BackgroundColor3 = Color3.fromRGB(25, 27, 33)
	barBg.Parent = c
	corner(barBg, 5)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = GOLD
	fill.Parent = barBg
	corner(fill, 5)
	local tick = text(c, { Text = "✓ Got it", Position = UDim2.fromOffset(4, 100), Size = UDim2.new(1, -8, 0, 20), TextColor3 = Color3.fromRGB(120, 230, 120), Visible = false })
	giftCards[i] = { frame = c, stroke = st, mins = mins, icon = icon, amt = amt, barBg = barBg, fill = fill, tick = tick }
end
local playNext = Instance.new("TextLabel")
playNext.AnchorPoint = Vector2.new(0.5, 1)
playNext.Position = UDim2.new(0.5, 0, 1, -16)
playNext.Size = UDim2.fromOffset(320, 52)
playNext.BackgroundColor3 = Color3.fromRGB(70, 72, 84)
playNext.Text = ""
playNext.TextColor3 = Color3.new(1, 1, 1)
playNext.Font = Enum.Font.GothamBlack
playNext.TextSize = 20
playNext.Parent = playPage
corner(playNext, 12)

---------------------------------------------------------------- Codes tab
text(codesPage, { Text = "Got a code? Type it here.", Position = UDim2.fromOffset(20, 60), Size = UDim2.new(1, -40, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(200, 200, 210) })
local codeBox = Instance.new("TextBox")
codeBox.Name = "CodeBox"
codeBox.Position = UDim2.fromOffset(20, 92)
codeBox.Size = UDim2.fromOffset(350, 50)
codeBox.BackgroundColor3 = CARD
codeBox.PlaceholderText = "Enter code"
codeBox.PlaceholderColor3 = Color3.fromRGB(140, 140, 150)
codeBox.Text = ""
codeBox.ClearTextOnFocus = false
codeBox.TextColor3 = Color3.new(1, 1, 1)
codeBox.Font = Enum.Font.GothamBold
codeBox.TextSize = 22
codeBox.Parent = codesPage
corner(codeBox, 10)
local redeemBtn = Instance.new("TextButton")
redeemBtn.Position = UDim2.fromOffset(382, 92)
redeemBtn.Size = UDim2.fromOffset(158, 50)
redeemBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 80)
redeemBtn.Text = "USE CODE"
redeemBtn.TextColor3 = Color3.new(1, 1, 1)
redeemBtn.Font = Enum.Font.GothamBlack
redeemBtn.TextSize = 20
redeemBtn.Parent = codesPage
corner(redeemBtn, 10)
local codeMsg = text(codesPage, { Text = "", Position = UDim2.fromOffset(20, 156), Size = UDim2.new(1, -40, 0, 24), TextScaled = false, TextSize = 18 })
local goalLbl = text(codesPage, { Text = "👍 Like the game to unlock new codes!", Position = UDim2.fromOffset(20, 214), Size = UDim2.new(1, -40, 0, 22), TextColor3 = GOLD })
text(codesPage, { Text = "New codes are posted in the game description.", Position = UDim2.fromOffset(20, 244), Size = UDim2.new(1, -40, 0, 18), Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(200, 200, 210) })

---------------------------------------------------------------- logic
local last -- last status from the server
local waitUntil = 0

local function timeText(sec)
	sec = math.max(0, math.floor(sec))
	local h, m = sec // 3600, (sec % 3600) // 60
	if h > 0 then return h .. "h " .. m .. "m" end
	return m .. "m " .. (sec % 60) .. "s"
end

local function draw()
	if not last then return end
	local ready = last.canClaim
	dot.Visible = ready
	giftStroke.Transparency = ready and 0 or 1
	for d, c in cards do
		local r = last.rewards[d]
		c.amt.Text = r and r.text or ""
		local claimed = d < last.day
		c.tick.Visible = claimed
		c.frame.BackgroundColor3 = d == last.day and Color3.fromRGB(70, 62, 30) or CARD
		c.stroke.Transparency = d == last.day and 0 or 1
		c.frame.BackgroundTransparency = claimed and 0.4 or 0
	end
	local saver = last.savers > 0 and ("   Streak Savers: " .. last.savers) or ""
	if ready then
		sub.Text = (last.willUseSaver and "A Streak Saver kept your streak going! " or "Your reward for day " .. last.day .. " is ready.") .. saver
		claimBtn.Text = "CLAIM DAY " .. last.day
		claimBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 80)
	else
		sub.Text = "Come back every day. Miss more than 2 days and you start again at day 1." .. saver
		claimBtn.Text = "Next reward in " .. timeText(waitUntil - os.clock())
		claimBtn.BackgroundColor3 = Color3.fromRGB(70, 72, 84)
	end
end

local function refresh()
	local ok, s = pcall(function() return remote:InvokeServer("Status") end)
	if ok and type(s) == "table" then
		last = s
		waitUntil = os.clock() + (s.wait or 0)
		draw()
	end
	return last
end

---------------------------------------------------------------- playtime gifts + codes logic
local giftLast, giftAt = nil, 0

local function mmss(sec)
	sec = math.max(0, math.floor(sec))
	return (sec // 60) .. ":" .. string.format("%02d", sec % 60)
end

local function refreshGifts()
	if not extra then return end
	local ok, s = pcall(function() return extra:InvokeServer("Gifts") end)
	if ok and type(s) == "table" then giftLast, giftAt = s, os.clock() end
end

local function playedNow()
	if not giftLast then return 0 end
	return giftLast.secs + (os.clock() - giftAt)
end

local function nextGiftIn()
	if not giftLast or not giftLast.nextIn then return nil end
	return giftLast.nextIn - (os.clock() - giftAt)
end

local function drawGifts()
	if not giftLast then playNext.Text = "Loading..."; return end
	local played = playedNow()
	playSub.Text = "Play and get free gifts! Played today: " .. math.floor(played / 60) .. " min"
	for i, c in giftCards do
		local g = giftLast.gifts[i]
		if g then
			c.mins.Text = g.min .. " min"
			c.amt.Text = g.text
			local got = i <= giftLast.claimed
			local isNext = i == giftLast.claimed + 1
			c.tick.Visible = got
			c.barBg.Visible = not got
			local from = i == 1 and 0 or giftLast.gifts[i - 1].min * 60
			c.fill.Size = UDim2.fromScale(math.clamp((played - from) / (g.min * 60 - from), 0, 1), 1)
			c.frame.BackgroundColor3 = isNext and Color3.fromRGB(70, 62, 30) or CARD
			c.stroke.Transparency = isNext and 0 or 1
			c.frame.BackgroundTransparency = got and 0.4 or 0
		end
	end
	local left = nextGiftIn()
	if left then
		playNext.Text = "Next gift in " .. mmss(left)
	else
		playNext.Text = "All done today! New gifts in " .. timeText(giftLast.resetIn - (os.clock() - giftAt))
	end
end

local codesInfoDone = false
showTab = function(name)
	for n, p in pages do p.Visible = n == name end
	for n, b in tabs do
		local on = n == name
		b.BackgroundColor3 = on and GOLD or CARD
		b.TextColor3 = on and DARK or Color3.new(1, 1, 1)
	end
	if name == "Playtime" then
		drawGifts()
		task.spawn(function() refreshGifts(); drawGifts() end)
	elseif name == "Codes" and not codesInfoDone and extra then
		codesInfoDone = true
		task.spawn(function()
			local ok, info = pcall(function() return extra:InvokeServer("CodesInfo") end)
			if ok and type(info) == "table" and info.nextGoal then
				goalLbl.Text = "👍 Like the game! New code at " .. info.nextGoal
			end
		end)
	end
end
showTab("Daily")

local redeeming = false
local function doRedeem()
	if redeeming or not extra then return end
	if codeBox.Text:gsub("%s", "") == "" then codeMsg.Text = "Type a code first"; codeMsg.TextColor3 = Color3.fromRGB(255, 120, 120); return end
	redeeming = true
	redeemBtn.Text = "..."
	local ok, r = pcall(function() return extra:InvokeServer("Redeem", codeBox.Text) end)
	redeeming = false
	redeemBtn.Text = "USE CODE"
	if ok and type(r) == "table" then
		codeMsg.Text = r.msg or ""
		codeMsg.TextColor3 = r.ok and Color3.fromRGB(120, 230, 120) or Color3.fromRGB(255, 120, 120)
		if r.ok then codeBox.Text = "" end
	else
		codeMsg.Text = "Something went wrong, try again"
		codeMsg.TextColor3 = Color3.fromRGB(255, 120, 120)
	end
end
redeemBtn.Activated:Connect(doRedeem)
codeBox.FocusLost:Connect(function(enter) if enter then doRedeem() end end)

local function open(tab)
	refresh()
	showTab(tab or "Daily")
	panel.Visible = true
	panel.Size = UDim2.fromOffset(530, 285)
	TweenService:Create(panel, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(560, 300) }):Play()
end

gift.Activated:Connect(function() if panel.Visible then panel.Visible = false else open() end end)
close.Activated:Connect(function() panel.Visible = false end)
local claiming = false
claimBtn.Activated:Connect(function()
	if claiming or not (last and last.canClaim) then return end
	claiming = true
	local ok, r = pcall(function() return remote:InvokeServer("Claim") end)
	claiming = false
	if ok and type(r) == "table" then
		if r.ok then
			sub.Text = "You got " .. r.text .. "!"
			claimBtn.Text = "CLAIMED!"
			task.wait(1.2)
		end
		refresh()
		if not r.ok and r.msg then sub.Text = r.msg end
	end
end)

-- hidden while sitting in a car (driving buttons go there), shown when walking
local function hookChar(char)
	local hum = char:WaitForChild("Humanoid")
	local function upd()
		local seated = hum.SeatPart ~= nil
		bar.Visible = not seated
		if seated then panel.Visible = false end
	end
	hum:GetPropertyChangedSignal("SeatPart"):Connect(upd)
	upd()
end
if player.Character then task.spawn(hookChar, player.Character) end
player.CharacterAdded:Connect(hookChar)

-- countdown + a fresh check now and then; open by itself once when you join if a reward is waiting
task.spawn(function()
	-- wait for the save to load first
	local t0 = os.clock()
	while player:GetAttribute("DataStatus") == nil and os.clock() - t0 < 12 do task.wait(0.5) end
	local s = refresh()
	-- (20 Nov, first minute) one thing at a time: on a player's first visit the daily reward waits until the
	-- tutorial is over (the free car picker and the tutorial come first)
	task.spawn(function()
		local t0 = os.clock()
		task.wait(3.5)
		-- (25 Nov) on a slow join a new player's tutorial starts after these 3.5 s, and the daily panel opened on top
		-- of the free car picker. Wait until the tutorial is known to be done or running (max 40 s).
		while player:GetAttribute("TutorialDone") ~= true and os.clock() - t0 < 40 do task.wait(0.5) end
		task.wait(1)
		while player:GetAttribute("TutorialActive") == true do task.wait(1) end
		-- (25 Nov) only once the player has been on foot for a moment (sitting down closes the panel straight away,
		-- and it would then count as seen for the day)
		local function seatedNow()
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			return hum ~= nil and hum.SeatPart ~= nil
		end
		local t1 = os.clock()
		repeat
			while seatedNow() and os.clock() - t1 < 900 do task.wait(1) end
			task.wait(1.5)
		until not seatedNow() or os.clock() - t1 >= 900
		if seatedNow() then return end
		local now = last or s
		if now and now.canClaim and not now.seenToday and bar.Visible and not panel.Visible then
			open()
			pcall(function() remote:InvokeServer("Seen") end)
		end
	end)
	refreshGifts()
	local n = 0
	while true do
		task.wait(1)
		n += 1
		if last and not last.canClaim and os.clock() >= waitUntil then refresh()
		elseif n % 60 == 0 then refresh()
		elseif panel.Visible then draw() end
		-- playtime gifts: check again just after one is due, and every 30 s
		local left = nextGiftIn()
		if (left and left < -2) or n % 30 == 0 then refreshGifts() end
		left = nextGiftIn()
		giftHint.Text = left and ("Gift " .. mmss(left)) or "Daily"
		if playPage.Visible and panel.Visible then drawGifts() end
	end
end)
