-- ChallengeClient: the 🎯 Challenges button (left, under Daily; hidden while driving) and the challenges panel
-- (3 daily + 3 weekly, progress bars, rewards, time left). Progress / done pop-ups use the town-life cards.
-- Server: ChallengeServer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local fn = ReplicatedStorage:WaitForChild("Challenges")
local notify = ReplicatedStorage:WaitForChild("ChallengeNotify")

local GOLD = Color3.fromRGB(255, 205, 60)
local DARK = Color3.fromRGB(22, 24, 30)
local CARD = Color3.fromRGB(40, 44, 54)
local GREEN = Color3.fromRGB(90, 210, 120)

local gui = Instance.new("ScreenGui")
gui.Name = "Challenges"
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

---------------------------------------------------------------- button
local btn = Instance.new("TextButton")
btn.Name = "ChallengesButton"
btn.Position = UDim2.fromOffset(12, 202) -- under the Daily button, same size
btn.Size = UDim2.fromOffset(52, 52)
btn.BackgroundColor3 = DARK
btn.BackgroundTransparency = 0.3
btn.Text = "🎯"
btn.TextScaled = true
btn.Font = Enum.Font.GothamBold
btn.Parent = gui
corner(btn, 12)
local pad = Instance.new("UIPadding"); for _, k in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do pad[k] = UDim.new(0, 8) end; pad.Parent = btn
text(btn, { Name = "Hint", Position = UDim2.new(1, 6, 0.5, -9), Size = UDim2.fromOffset(100, 18), TextScaled = false, TextSize = 14,
	Text = "Challenges", TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.5 })
local badge = Instance.new("TextLabel")
badge.AnchorPoint = Vector2.new(0.5, 0.5)
badge.Position = UDim2.new(1, -2, 0, 2)
badge.Size = UDim2.fromOffset(18, 18)
badge.BackgroundColor3 = Color3.fromRGB(60, 160, 90)
badge.TextColor3 = Color3.new(1, 1, 1)
badge.Font = Enum.Font.GothamBold
badge.TextSize = 11
badge.Text = "0"
badge.Parent = btn
corner(badge, 9)

---------------------------------------------------------------- panel
local W, H = 520, 410
local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(W, H)
panel.BackgroundColor3 = DARK
panel.Visible = false
panel.Parent = gui
corner(panel, 16)
local scale = Instance.new("UIScale"); scale.Parent = panel
local function fit()
	local vs = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.min(1, (vs.X - 30) / W, (vs.Y - 30) / H)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()
-- (24 Nov) two tabs: Challenges and the Season Pass (no new button on the screen)
local function tabButton(x, w, label)
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromOffset(x, 10)
	b.Size = UDim2.fromOffset(w, 36)
	b.BackgroundColor3 = Color3.fromRGB(70, 72, 84)
	b.Text = label
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBlack
	b.TextSize = 16
	b.Parent = panel
	corner(b, 8)
	return b
end
local tabCh = tabButton(20, 160, "🎯 Challenges")
local tabPass = tabButton(188, 170, "🎟️ Season Pass")
local close = Instance.new("TextButton")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -12, 0, 10)
close.Size = UDim2.fromOffset(40, 36)
close.BackgroundColor3 = Color3.fromRGB(70, 72, 84)
close.Text = "X"; close.TextColor3 = Color3.new(1, 1, 1); close.Font = Enum.Font.GothamBold; close.TextSize = 20
close.Parent = panel
corner(close, 8)

local sections = {}
local function section(y, title)
	local head = text(panel, { Text = title, Position = UDim2.fromOffset(20, y), Size = UDim2.fromOffset(200, 20), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(200, 205, 215) })
	local left = text(panel, { Text = "", Position = UDim2.new(1, -220, 0, y), Size = UDim2.fromOffset(200, 18), TextXAlignment = Enum.TextXAlignment.Right, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(160, 165, 180) })
	local rows = {}
	for k = 1, 3 do
		local r = Instance.new("Frame")
		r.Position = UDim2.fromOffset(20, y + 24 + (k - 1) * 46)
		r.Size = UDim2.new(1, -40, 0, 40)
		r.BackgroundColor3 = CARD
		r.Parent = panel
		corner(r, 10)
		local icon = text(r, { Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(28, 28) })
		local name = text(r, { Position = UDim2.fromOffset(44, 4), Size = UDim2.new(1, -170, 0, 17), TextXAlignment = Enum.TextXAlignment.Left })
		local back = Instance.new("Frame"); back.Position = UDim2.fromOffset(44, 26); back.Size = UDim2.new(1, -170, 0, 8); back.BackgroundColor3 = Color3.fromRGB(70, 74, 86); back.Parent = r; corner(back, 4)
		local fill = Instance.new("Frame"); fill.Size = UDim2.fromScale(0, 1); fill.BackgroundColor3 = GREEN; fill.Parent = back; corner(fill, 4)
		local count = text(r, { Position = UDim2.new(1, -120, 0, 4), Size = UDim2.fromOffset(46, 17), TextXAlignment = Enum.TextXAlignment.Right, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(200, 205, 215) })
		local reward = text(r, { Position = UDim2.new(1, -68, 0, 4), Size = UDim2.fromOffset(60, 32), TextWrapped = true, TextColor3 = GREEN, Font = Enum.Font.GothamBold })
		rows[k] = { frame = r, icon = icon, name = name, fill = fill, count = count, reward = reward }
	end
	return { head = head, left = left, rows = rows }
end
sections.daily = section(52, "TODAY")
sections.weekly = section(240, "THIS WEEK")
local bonusText = text(panel, { Text = "", Position = UDim2.fromOffset(20, 214), Size = UDim2.new(1, -40, 0, 16), Font = Enum.Font.Gotham, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left })
-- everything above (except the tabs and X) belongs to the Challenges tab
local challengeBits = {}
for _, c in panel:GetChildren() do
	if c:IsA("GuiObject") and c ~= tabCh and c ~= tabPass and c ~= close then table.insert(challengeBits, c) end
end

---------------------------------------------------------------- (24 Nov) Season Pass tab
local SP = require(ReplicatedStorage:WaitForChild("SeasonPass"))
local Looks = require(ReplicatedStorage:WaitForChild("CarSystem"):WaitForChild("CarLooks"))
local passFn = ReplicatedStorage:WaitForChild("SeasonPassFn")
local passView = Instance.new("Frame")
passView.Name = "SeasonPass"
passView.BackgroundTransparency = 1
passView.Size = UDim2.fromScale(1, 1)
passView.Visible = false
passView.Parent = panel
local pName = text(passView, { Text = SP.NAME, Position = UDim2.fromOffset(20, 54), Size = UDim2.fromOffset(280, 20), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD })
local pLeft = text(passView, { Text = "", Position = UDim2.new(1, -200, 0, 55), Size = UDim2.fromOffset(180, 18), TextXAlignment = Enum.TextXAlignment.Right, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(160, 165, 180) })
local pTier = text(passView, { Text = "", Position = UDim2.fromOffset(20, 80), Size = UDim2.fromOffset(110, 20), TextXAlignment = Enum.TextXAlignment.Left })
local xpBack = Instance.new("Frame"); xpBack.Position = UDim2.fromOffset(136, 85); xpBack.Size = UDim2.new(1, -266, 0, 10); xpBack.BackgroundColor3 = Color3.fromRGB(70, 74, 86); xpBack.Parent = passView; corner(xpBack, 5)
local xpFill = Instance.new("Frame"); xpFill.Size = UDim2.fromScale(0, 1); xpFill.BackgroundColor3 = GOLD; xpFill.Parent = xpBack; corner(xpFill, 5)
local pXP = text(passView, { Text = "", Position = UDim2.new(1, -124, 0, 81), Size = UDim2.fromOffset(104, 18), TextXAlignment = Enum.TextXAlignment.Right, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(200, 205, 215) })
text(passView, { Text = "FREE", Position = UDim2.fromOffset(14, 150), Size = UDim2.fromOffset(46, 16), TextColor3 = Color3.fromRGB(200, 205, 215) })
text(passView, { Text = "PAID", Position = UDim2.fromOffset(14, 268), Size = UDim2.fromOffset(46, 16), TextColor3 = GOLD })
local scroll = Instance.new("ScrollingFrame")
scroll.Position = UDim2.fromOffset(64, 106)
scroll.Size = UDim2.new(1, -78, 0, 262)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 6
scroll.ScrollingDirection = Enum.ScrollingDirection.X
scroll.CanvasSize = UDim2.fromOffset(SP.MAX * 88 + 4, 0)
scroll.Parent = passView
local pInfo = text(passView, { Text = "", Position = UDim2.fromOffset(20, 374), Size = UDim2.new(1, -210, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(200, 205, 215) })
local buyBtn = Instance.new("TextButton")
buyBtn.AnchorPoint = Vector2.new(1, 0)
buyBtn.Position = UDim2.new(1, -14, 0, 370)
buyBtn.Size = UDim2.fromOffset(170, 30)
buyBtn.BackgroundColor3 = Color3.fromRGB(200, 150, 40)
buyBtn.TextColor3 = Color3.new(1, 1, 1)
buyBtn.Font = Enum.Font.GothamBold
buyBtn.TextSize = 14
buyBtn.Parent = passView
corner(buyBtn, 8)

-- (24 Nov) Season titles: one small button bottom-left, tap to switch between the titles you've unlocked
local titleBtn = Instance.new("TextButton")
titleBtn.Position = UDim2.fromOffset(20, 370)
titleBtn.Size = UDim2.new(1, -210, 0, 30)
titleBtn.BackgroundColor3 = Color3.fromRGB(40, 44, 54)
titleBtn.TextColor3 = Color3.fromRGB(60, 230, 210)
titleBtn.Font = Enum.Font.GothamBold
titleBtn.TextSize = 13
titleBtn.TextTruncate = Enum.TextTruncate.AtEnd
titleBtn.Visible = false
titleBtn.Parent = passView
corner(titleBtn, 8)
local sayId = 0
local pass -- last status from the server
local refreshAll -- set further down (refreshes the challenges too, for the badge)
local function passTime(sec)
	sec = math.max(0, math.floor(sec))
	local d, h, m = sec // 86400, (sec % 86400) // 3600, (sec % 3600) // 60
	if d > 0 then return string.format("%dd %dh", d, h) end
	return string.format("%dh %02dm", h, m)
end
local cards = {} -- [tier] = { f = card, p = card }
-- a message in the bottom-left for 3 seconds (the title button comes back after)
local function say(msg, col)
	sayId += 1
	local id = sayId
	pInfo.Text = msg
	pInfo.TextColor3 = col or Color3.fromRGB(200, 205, 215)
	pInfo.Visible = true
	titleBtn.Visible = false
	task.delay(3, function()
		if sayId ~= id then return end
		if pass and pass.titles and #pass.titles > 0 then pInfo.Visible = false; titleBtn.Visible = true end
	end)
end
local function claimPass(track, tier)
	local ok, a, b = pcall(function() return passFn:InvokeServer("Claim", track, tier) end)
	local good, msg = ok and a, ok and b or "Try again in a moment."
	say(msg or "", good and GREEN or Color3.fromRGB(255, 150, 120))
	if refreshAll then refreshAll() end
end
local function makeCard(col, y, track, tier)
	local c = Instance.new("TextButton")
	c.Position = UDim2.fromOffset(0, y)
	c.Size = UDim2.fromOffset(82, 110)
	c.BackgroundColor3 = CARD
	c.Text = ""
	c.AutoButtonColor = true
	c.Parent = col
	corner(c, 10)
	local stroke = Instance.new("UIStroke"); stroke.Thickness = 2; stroke.Transparency = 1; stroke.Color = GREEN; stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Parent = c
	local r = SP.TIERS[tier][track == "f" and "free" or "paid"]
	local icon = text(c, { Text = SP.icon(r), Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 30) })
	local desc = text(c, { Text = SP.describe(r, Looks), Position = UDim2.fromOffset(4, 42), Size = UDim2.new(1, -8, 0, 32), TextScaled = false, TextSize = 12, TextWrapped = true, Font = Enum.Font.GothamBold })
	local state = text(c, { Text = "", Position = UDim2.fromOffset(4, 82), Size = UDim2.new(1, -8, 0, 20), TextScaled = false, TextSize = 12, Font = Enum.Font.GothamBlack })
	c.Activated:Connect(function() claimPass(track, tier) end)
	return { b = c, stroke = stroke, icon = icon, desc = desc, state = state, r = r }
end
for t = 1, SP.MAX do
	local col = Instance.new("Frame")
	col.BackgroundTransparency = 1
	col.Position = UDim2.fromOffset((t - 1) * 88, 0)
	col.Size = UDim2.fromOffset(82, 250)
	col.Parent = scroll
	text(col, { Text = tostring(t), Size = UDim2.new(1, 0, 0, 18), TextColor3 = Color3.fromRGB(200, 205, 215) })
	cards[t] = { f = makeCard(col, 22, "f", t), p = makeCard(col, 138, "p", t) }
end
local function has(list, n) for _, v in (list or {}) do if v == n then return true end end return false end
local function passClaimable()
	if not pass then return 0 end
	local n = 0
	for t = 1, math.min(pass.tier, SP.MAX) do
		if not has(pass.f, t) then n += 1 end
		if pass.premium and not has(pass.p, t) and not SP.TIERS[t].paid.soon then n += 1 end
	end
	return n
end
local function drawPass()
	if not pass then return end
	pTier.Text = "Tier " .. pass.tier .. " / " .. SP.MAX
	xpFill.Size = UDim2.fromScale(math.clamp(pass.into / pass.need, 0, 1), 1)
	pXP.Text = pass.into .. " / " .. pass.need .. " XP"
	if pass.active then pLeft.Text = passTime(pass.left) .. " left"
	elseif pass.startsIn > 0 then pLeft.Text = "Starts in " .. passTime(pass.startsIn)
	else pLeft.Text = "Season over" end
	for t, pair in cards do
		for track, c in pair do
			local claimed = has(track == "f" and pass.f or pass.p, t)
			local reached = pass.tier >= t
			local locked = track == "p" and not pass.premium
			local ready = reached and not claimed and not locked and not c.r.soon
			c.stroke.Transparency = ready and 0 or 1
			c.b.BackgroundColor3 = ready and Color3.fromRGB(40, 70, 52) or (claimed and Color3.fromRGB(32, 34, 40) or CARD)
			c.icon.TextTransparency = claimed and 0.6 or 0
			c.desc.TextTransparency = claimed and 0.5 or 0
			if claimed then c.state.Text = "✔ Claimed"; c.state.TextColor3 = Color3.fromRGB(150, 155, 165)
			elseif c.r.soon then c.state.Text = "Coming soon"; c.state.TextColor3 = Color3.fromRGB(160, 165, 180)
			elseif locked then c.state.Text = "🔒 Paid"; c.state.TextColor3 = GOLD
			elseif ready then c.state.Text = "CLAIM"; c.state.TextColor3 = GREEN
			else c.state.Text = "Tier " .. t; c.state.TextColor3 = Color3.fromRGB(150, 155, 165) end
		end
	end
	if pass.premium then buyBtn.Visible = false
	else
		buyBtn.Visible = true
		buyBtn.Text = pass.canBuy and ("Get paid pass " .. SP.PRICE_TEXT) or "Paid pass: coming soon"
		buyBtn.BackgroundColor3 = pass.canBuy and Color3.fromRGB(200, 150, 40) or Color3.fromRGB(70, 72, 84)
	end
	if pInfo.Text == "" then pInfo.Text = pass.active and "Earn XP from jobs and driving." or "" end
	local hasTitles = pass.titles and #pass.titles > 0
	titleBtn.Text = "🏷️ Title: " .. ((pass.title ~= "" and pass.title) or "Level title") .. "  (tap to change)"
	if hasTitles and sayId == 0 then titleBtn.Visible = true; pInfo.Visible = false end
	if not hasTitles then titleBtn.Visible = false; pInfo.Visible = true end
end
titleBtn.Activated:Connect(function()
	if not pass or not pass.titles then return end
	local list = { "" }
	for _, t in pass.titles do table.insert(list, t) end
	local nextOne = list[1]
	for i, t in list do if t == pass.title then nextOne = list[i % #list + 1] end end
	local ok, a, b = pcall(function() return passFn:InvokeServer("Title", nextOne) end)
	if ok and a then pass.title = nextOne; titleBtn.Text = "🏷️ Title: " .. (nextOne ~= "" and nextOne or "Level title") .. "  (tap to change)" end
end)
buyBtn.Activated:Connect(function()
	local ok, a, b = pcall(function() return passFn:InvokeServer("Buy") end)
	if ok and not a and b then say(b, GOLD) end
end)
local function refreshPass()
	local ok, s = pcall(function() return passFn:InvokeServer("Status") end)
	if ok and type(s) == "table" then pass = s; drawPass() end
end
local curTab = "Challenges"
local function showTab(name)
	curTab = name
	for _, c in challengeBits do c.Visible = name == "Challenges" end
	passView.Visible = name == "Pass"
	tabCh.BackgroundColor3 = name == "Challenges" and Color3.fromRGB(200, 150, 40) or Color3.fromRGB(70, 72, 84)
	tabPass.BackgroundColor3 = name == "Pass" and Color3.fromRGB(200, 150, 40) or Color3.fromRGB(70, 72, 84)
	if name == "Pass" then
		pInfo.Text = ""
		refreshPass()
		if pass then
			local first = math.clamp(pass.tier, 1, SP.MAX)
			for t = 1, pass.tier do if not has(pass.f, t) then first = t break end end
			scroll.CanvasPosition = Vector2.new(math.max(0, (first - 2) * 88), 0)
		end
	end
end
tabCh.Activated:Connect(function() showTab("Challenges") end)
tabPass.Activated:Connect(function() showTab("Pass") end)

local function timeText(sec)
	sec = math.max(0, math.floor(sec))
	local d, h, m = sec // 86400, (sec % 86400) // 3600, (sec % 3600) // 60
	if d > 0 then return string.format("%dd %dh left", d, h) end
	return string.format("%dh %02dm left", h, m)
end

local last
local function draw()
	if not last then return end
	local open = 0
	for key, list in { daily = last.daily, weekly = last.weekly } do
		local sec = sections[key]
		sec.left.Text = timeText(key == "daily" and last.dayLeft or last.weekLeft)
		for k, row in sec.rows do
			local c = list[k]
			row.frame.Visible = c ~= nil
			if c then
				row.icon.Text = c.done and "✅" or c.icon
				row.name.Text = c.text
				row.name.TextColor3 = c.done and Color3.fromRGB(150, 155, 165) or Color3.new(1, 1, 1)
				local p = c.kind == "Km" and string.format("%.1f", c.p) or tostring(math.floor(c.p))
				row.count.Text = p .. "/" .. c.goal
				row.fill.Size = UDim2.fromScale(math.clamp(c.p / c.goal, 0, 1), 1)
				row.fill.BackgroundColor3 = c.done and Color3.fromRGB(110, 120, 130) or GREEN
				row.reward.Text = c.done and "Done" or ("$" .. c.cash .. "\n+" .. c.xp .. " XP")
				if not c.done then open += 1 end
			end
		end
	end
	bonusText.Text = last.bonus and "✅ All 3 done today: bonus collected!" or string.format("Finish all 3 today for a bonus: $%d + %d XP", last.bonusCash, last.bonusXp)
	open += passClaimable() -- (24 Nov) Season Pass rewards waiting count too
	badge.Text = tostring(open)
	badge.Visible = open > 0
end
local function refresh()
	local ok, s = pcall(function() return fn:InvokeServer("Status") end)
	if ok and type(s) == "table" then last = s; draw() end
end

local function openPanel()
	refresh()
	showTab(curTab)
	panel.Visible = true
	scale.Scale = scale.Scale * 0.95
	fit()
end
refreshAll = function() refreshPass(); refresh() end
btn.Activated:Connect(function() if panel.Visible then panel.Visible = false else openPanel() end end)
close.Activated:Connect(function() panel.Visible = false end)

-- hidden while sitting in a car (the driving buttons need the space)
local function hookChar(char)
	local hum = char:WaitForChild("Humanoid")
	local function upd()
		local seated = hum.SeatPart ~= nil
		btn.Visible = not seated
		if seated then panel.Visible = false end
	end
	hum:GetPropertyChangedSignal("SeatPart"):Connect(upd)
	upd()
end
if player.Character then task.spawn(hookChar, player.Character) end
player.CharacterAdded:Connect(hookChar)

-- pop-ups
local function card(d)
	local lt = player.PlayerGui:FindFirstChild("LocalToast")
	if lt then lt:Fire(d) end
end
notify.OnClientEvent:Connect(function(kind, d)
	if kind == "Progress" then
		card({ icon = d.icon, title = (d.weekly and "Weekly" or "Daily") .. " challenge", text = d.text, sub = d.p .. " / " .. d.goal })
	elseif kind == "Done" then
		card({ icon = "🎯", title = "Challenge complete!", text = d.text, sub = "+$" .. d.cash .. "   +" .. d.xp .. " XP" })
	elseif kind == "AllDaily" then
		card({ icon = "🏆", title = "All daily challenges done!", text = "Bonus collected. New ones tomorrow!", sub = "+$" .. d.cash .. "   +" .. d.xp .. " XP" })
	elseif kind == "PassTier" then
		card({ icon = "🎟️", title = "Season Pass", text = "Tier " .. d.tier .. " reached!", sub = "Claim it in Challenges" })
	elseif kind == "PassBonus" then
		card({ icon = "🎟️", title = "Season Pass bonus", text = "Extra reward for playing on!", sub = "+$" .. d.cash })
	end
	refreshPass()
	refresh()
end)

task.spawn(function()
	local t0 = os.clock()
	while player:GetAttribute("DataStatus") == nil and os.clock() - t0 < 15 do task.wait(0.5) end
	task.wait(1)
	refreshPass()
	refresh()
	while true do
		task.wait(30)
		if panel.Visible then refreshPass(); refresh() elseif last then
			last.dayLeft -= 30; last.weekLeft -= 30
			if last.dayLeft <= 0 then refresh() end
		end
	end
end)
