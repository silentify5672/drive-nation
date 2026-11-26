-- TownLifeClient: the on-screen side of ServerScriptService.TownLife.
--   * small pop-up cards (left side, next to the Emote / Daily buttons, never in the middle of the screen)
--   * the cash machine card and the fill-up progress card
--   * shows driving-only prompts (petrol pump, air post) only while you drive, and on-foot prompts
--     (shops, doorbells, fountains...) only while you walk
--   * effects: coins flying into fountains, cans dropping in vending machines, ducks paddling about

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("TownLife")
local TOUCH = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

local DARK = Color3.fromRGB(24, 26, 32)
local GOLD = Color3.fromRGB(255, 200, 60)

local gui = Instance.new("ScreenGui")
gui.Name = "TownLife"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = player:WaitForChild("PlayerGui")

-- column to the right of the Emote / Daily buttons
local X0 = TOUCH and 150 or 170 -- clear of the "Emote" / "Daily" / "Challenges" labels
local Y0 = TOUCH and 70 or 175
local W = TOUCH and 220 or 270

local stack = Instance.new("Frame")
stack.Name = "Cards"
stack.BackgroundTransparency = 1
stack.Position = UDim2.fromOffset(X0, Y0)
stack.Size = UDim2.fromOffset(W, 400)
stack.Parent = gui
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = stack

local function corner(o, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = o end
local function label(parent, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamMedium
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextWrapped = true
	t.TextSize = TOUCH and 12 or 14
	for k, v in props do t[k] = v end
	t.Parent = parent
	return t
end

local order = 0
local function card(height, accent)
	order += 1
	local f = Instance.new("Frame")
	f.BackgroundColor3 = DARK
	f.BackgroundTransparency = 0.12
	f.Size = UDim2.fromOffset(W, height)
	f.LayoutOrder = order
	corner(f, 12)
	local st = Instance.new("UIStroke"); st.Color = accent or GOLD; st.Thickness = 2; st.Transparency = 0.2; st.Parent = f
	f.Parent = stack
	-- keep at most 3 cards (2 on phones)
	local cards = {}
	for _, c in stack:GetChildren() do if c:IsA("Frame") then table.insert(cards, c) end end
	table.sort(cards, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
	for i = 1, #cards - (TOUCH and 2 or 3) do cards[i]:Destroy() end -- phones: 2, so the cards never reach the driving buttons
	return f
end
local function fadeAway(f, after)
	task.delay(after, function()
		if not f.Parent then return end
		local ti = TweenInfo.new(0.35)
		TweenService:Create(f, ti, { BackgroundTransparency = 1 }):Play()
		for _, d in f:GetDescendants() do
			if d:IsA("TextLabel") or d:IsA("TextButton") then TweenService:Create(d, ti, { TextTransparency = 1 }):Play() end
			if d:IsA("UIStroke") then TweenService:Create(d, ti, { Transparency = 1 }):Play() end
			if d:IsA("Frame") then TweenService:Create(d, ti, { BackgroundTransparency = 1 }):Play() end
		end
		task.wait(0.4)
		f:Destroy()
	end)
end

---------------------------------------------------------------- phone pop-ups (19 Nov, creator: cards covered the road)
-- phones: one thin line at the top centre, just under the job bar, one at a time, ~3 s each.
-- A new card with the same title replaces the old one (challenge progress ticks don't pile up).
local PILL_Y = 44 -- the phone job bar is 6..38
local pill = Instance.new("Frame")
pill.Name = "PhonePill"
pill.AnchorPoint = Vector2.new(0.5, 0)
pill.Position = UDim2.new(0.5, 0, 0, PILL_Y)
pill.Size = UDim2.fromOffset(340, 28)
pill.BackgroundColor3 = DARK
pill.BackgroundTransparency = 0.25
pill.Visible = false
pill.Parent = gui
corner(pill, 14)
local pillStroke = Instance.new("UIStroke"); pillStroke.Color = GOLD; pillStroke.Thickness = 1.5; pillStroke.Transparency = 0.3; pillStroke.Parent = pill
local pillText = label(pill, { RichText = true, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(10, 0) })
local function esc(s) return (tostring(s or ""):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
local pillQueue, pillCur, pillId = {}, nil, 0
local showPill
local function pillLine(d)
	local s = (d.icon and (esc(d.icon) .. "  ") or "") .. '<font color="#FFC83C"><b>' .. esc(d.title) .. "</b></font>"
	if d.text and d.text ~= "" then s ..= "  " .. esc(d.text) end
	if d.sub then s ..= '  <font color="#78E68C"><b>' .. esc(d.sub) .. "</b></font>" end
	return s
end
function showPill()
	if pillCur or #pillQueue == 0 then return end
	pillCur = table.remove(pillQueue, 1)
	pillId += 1
	local my = pillId
	pillText.Text = pillLine(pillCur)
	pillStroke.Color = pillCur.colour or GOLD
	pill.Visible = true
	pill.BackgroundTransparency = 1; pillText.TextTransparency = 1
	TweenService:Create(pill, TweenInfo.new(0.15), { BackgroundTransparency = 0.25 }):Play()
	TweenService:Create(pillText, TweenInfo.new(0.15), { TextTransparency = 0 }):Play()
	task.delay(math.min(pillCur.time or 3, 4), function()
		if my ~= pillId then return end
		TweenService:Create(pill, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(pillText, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
		task.wait(0.22)
		if my ~= pillId then return end
		pill.Visible = false
		pillCur = nil
		showPill()
	end)
end
local function phonePill(d)
	-- same title as the one on screen: just update it (and keep it up a bit longer)
	if pillCur and pillCur.title == d.title then
		pillCur = nil
		table.insert(pillQueue, 1, d)
		showPill()
		return
	end
	for i, q in pillQueue do if q.title == d.title then pillQueue[i] = d return end end
	table.insert(pillQueue, d)
	while #pillQueue > 3 do table.remove(pillQueue, 1) end
	showPill()
end

local function toast(d)
	if TOUCH then phonePill(d) return end
	local hasSub = d.sub ~= nil
	local f = card(hasSub and (TOUCH and 74 or 84) or (TOUCH and 58 or 66))
	label(f, { Text = d.icon or "✨", TextScaled = true, Size = UDim2.fromOffset(TOUCH and 30 or 36, TOUCH and 30 or 36), Position = UDim2.fromOffset(8, 10), TextXAlignment = Enum.TextXAlignment.Center })
	local x = TOUCH and 44 or 52
	label(f, { Text = d.title or "", Font = Enum.Font.GothamBold, TextColor3 = GOLD, Size = UDim2.new(1, -x - 8, 0, 18), Position = UDim2.fromOffset(x, 6), TextTruncate = Enum.TextTruncate.AtEnd })
	label(f, { Text = d.text or "", Size = UDim2.new(1, -x - 8, 0, TOUCH and 30 or 36), Position = UDim2.fromOffset(x, 24), TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(225, 228, 235) })
	if hasSub then
		label(f, { Text = d.sub, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(120, 230, 140), Size = UDim2.new(1, -x - 8, 0, 16), Position = UDim2.new(0, x, 1, -20) })
	end
	fadeAway(f, 5)
end

---------------------------------------------------------------- cash machine
local atmCard
local function money(n) local s = tostring(math.floor(n)); return "$" .. s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "") end
local function showATM(d)
	if atmCard then atmCard:Destroy() end
	local f = card(TOUCH and 128 or 148, Color3.fromRGB(90, 200, 120))
	atmCard = f
	label(f, { Text = "🏧  CASH MACHINE", Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(120, 230, 140), Size = UDim2.new(1, -40, 0, 18), Position = UDim2.fromOffset(10, 8) })
	local close = Instance.new("TextButton")
	close.Text = "✕"; close.Font = Enum.Font.GothamBold; close.TextSize = 16; close.TextColor3 = Color3.new(1, 1, 1)
	close.BackgroundColor3 = Color3.fromRGB(60, 62, 70); close.Size = UDim2.fromOffset(26, 26); close.Position = UDim2.new(1, -32, 0, 6)
	corner(close, 13); close.Parent = f
	close.Activated:Connect(function() f:Destroy() end)
	label(f, { Text = money(d.money), Font = Enum.Font.GothamBlack, TextSize = TOUCH and 24 or 30, TextColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 28) })
	local lines = string.format("Earned in total: %s\nDeliveries made: %d\nDriver level %d · %s", money(d.earned), d.deliveries, d.level, d.title)
	if d.boost and d.boost > 0 then lines ..= string.format("\n☕ XP boost: %d:%02d left", d.boost // 60, d.boost % 60) end
	label(f, { Text = lines, Size = UDim2.new(1, -20, 1, -66), Position = UDim2.fromOffset(10, 64), TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(210, 214, 222) })
	fadeAway(f, 10)
end

---------------------------------------------------------------- fill-up progress
local serviceCard, serviceBar, serviceText
local STAGES = { Coming = "Sam is walking over...", Filling = "Filling up the tank...", Cleaning = "Cleaning your windscreen...", Done = "All done! 👋" }
local function showService(d)
	if not serviceCard or not serviceCard.Parent then
		serviceCard = card(TOUCH and 54 or 62, Color3.fromRGB(30, 135, 80))
		label(serviceCard, { Text = "⛽", TextScaled = true, Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(8, 8), TextXAlignment = Enum.TextXAlignment.Center })
		serviceText = label(serviceCard, { Text = "", Font = Enum.Font.GothamBold, Size = UDim2.new(1, -52, 0, 20), Position = UDim2.fromOffset(44, 8) })
		local back = Instance.new("Frame")
		back.BackgroundColor3 = Color3.fromRGB(55, 58, 66); back.BorderSizePixel = 0
		back.Size = UDim2.new(1, -56, 0, 8); back.Position = UDim2.new(0, 44, 1, -18)
		corner(back, 4); back.Parent = serviceCard
		serviceBar = Instance.new("Frame")
		serviceBar.BackgroundColor3 = Color3.fromRGB(60, 200, 110); serviceBar.BorderSizePixel = 0
		serviceBar.Size = UDim2.fromScale(0, 1)
		corner(serviceBar, 4); serviceBar.Parent = back
	end
	serviceText.Text = STAGES[d.stage] or ""
	if d.stage == "Coming" then
		serviceBar.Size = UDim2.fromScale(0.05, 1)
	elseif d.stage == "Filling" then
		TweenService:Create(serviceBar, TweenInfo.new(d.time or 5, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0.75, 1) }):Play()
	elseif d.stage == "Cleaning" then
		TweenService:Create(serviceBar, TweenInfo.new(d.time or 2.5, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) }):Play()
	elseif d.stage == "Done" then
		serviceBar.Size = UDim2.fromScale(1, 1)
		fadeAway(serviceCard, 2)
		serviceCard = nil
	end
end

---------------------------------------------------------------- effects
local function coinEffect(d)
	local coin = Instance.new("Part")
	coin.Shape = Enum.PartType.Cylinder
	coin.Size = Vector3.new(0.08, 0.45, 0.45)
	coin.Color = GOLD
	coin.Material = Enum.Material.Metal
	coin.Anchored = true; coin.CanCollide = false; coin.CanQuery = false; coin.CastShadow = false
	coin.Parent = workspace
	local t0 = os.clock()
	local from, to = d.from, d.to
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local u = math.min(1, (os.clock() - t0) / 0.7)
		local p = from:Lerp(to, u) + Vector3.new(0, math.sin(u * math.pi) * 4, 0)
		coin.CFrame = CFrame.new(p) * CFrame.Angles(u * 20, u * 7, 0)
		if u >= 1 then
			conn:Disconnect()
			coin.Transparency = 1
			local a = Instance.new("Attachment"); a.WorldPosition = to; a.Parent = workspace.Terrain
			local pe = Instance.new("ParticleEmitter")
			pe.Color = ColorSequence.new(Color3.fromRGB(200, 230, 255))
			pe.Size = NumberSequence.new(0.3, 0.05); pe.Speed = NumberRange.new(5, 8); pe.SpreadAngle = Vector2.new(35, 35)
			pe.Acceleration = Vector3.new(0, -25, 0); pe.Lifetime = NumberRange.new(0.4, 0.6); pe.EmissionDirection = Enum.NormalId.Top
			pe.Rate = 0; pe.Parent = a
			pe:Emit(18)
			task.delay(1.2, function() a:Destroy(); coin:Destroy() end)
		end
	end)
end

local function vendEffect(d)
	local tray = d.tray
	if not tray then return end
	local can = Instance.new("Part")
	can.Shape = Enum.PartType.Cylinder
	can.Size = Vector3.new(0.75, 0.42, 0.42)
	can.Color = d.brand == "AQUA" and Color3.fromRGB(120, 200, 255) or Color3.fromRGB(220, 40, 40)
	can.Material = Enum.Material.Metal
	can.Anchored = true; can.CanCollide = false; can.CanQuery = false
	local top = tray.CFrame * CFrame.new(0, 1.2, 0.3) * CFrame.Angles(0, 0, math.rad(90))
	can.CFrame = top
	can.Parent = workspace
	TweenService:Create(can, TweenInfo.new(0.35, Enum.EasingStyle.Bounce), { CFrame = tray.CFrame * CFrame.new(0, -0.15, 0.3) * CFrame.Angles(0, math.rad(90), 0) }):Play()
	task.delay(2.5, function()
		TweenService:Create(can, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		task.wait(0.5)
		can:Destroy()
	end)
end

local function hoopEffect(d)
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(0.95, 0.95, 0.95)
	ball.Color = Color3.fromRGB(230, 110, 40)
	ball.Anchored = true; ball.CanCollide = false; ball.CanQuery = false
	ball.Parent = workspace
	local from = d.from
	local target = d.made and d.rim or (d.rim + Vector3.new(0.9, 0.4, 0.5))
	local peak = math.max(from.Y, target.Y) + 5
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local u = math.min(1, (os.clock() - t0) / 1.0)
		local p = from:Lerp(target, u)
		-- a smooth arc: up to the peak and down into the hoop
		local h = (1 - u) * from.Y + u * target.Y + 4 * (peak - math.max(from.Y, target.Y)) * u * (1 - u)
		ball.CFrame = CFrame.new(p.X, h, p.Z) * CFrame.Angles(u * 12, 0, 0)
		if u >= 1 then
			conn:Disconnect()
			-- then drop down (through the net, or bouncing off the rim)
			local drop = d.made and Vector3.new(0, -8, 0) or Vector3.new(3, -8, 2)
			TweenService:Create(ball, TweenInfo.new(0.7, Enum.EasingStyle.Bounce), { CFrame = CFrame.new(target + drop) }):Play()
			task.delay(1.5, function() ball:Destroy() end)
		end
	end)
end

---------------------------------------------------------------- ducks
local duckState = {} -- duck model -> { angle, radius, speed, target, until }
local function ducksSetup(model)
	for _, d in model:GetChildren() do
		if d:IsA("Model") and d.PrimaryPart and not duckState[d] then
			local c = model:GetAttribute("Centre")
			local p = d.PrimaryPart.Position
			duckState[d] = {
				model = model, pos = Vector3.new(p.X, 0, p.Z), heading = math.random() * math.pi * 2,
				turn = (math.random() - 0.5) * 0.6, phase = math.random() * 6, y = p.Y, centre = c,
			}
		end
	end
end
-- other scripts on this computer can show a card too (ChallengeClient, TutorialClient)
local localToast = player.PlayerGui:FindFirstChild("LocalToast") or Instance.new("BindableEvent")
localToast.Name = "LocalToast"
localToast.Parent = player.PlayerGui
localToast.Event:Connect(function(d) toast(d) end)

remote.OnClientEvent:Connect(function(kind, d)
	if kind == "Toast" then toast(d)
	elseif kind == "ATM" then showATM(d)
	elseif kind == "Service" then showService(d)
	elseif kind == "Coin" then coinEffect(d)
	elseif kind == "Vend" then vendEffect(d)
	elseif kind == "Hoop" then hoopEffect(d)
	elseif kind == "Ducks" and d.model then
		ducksSetup(d.model)
		for duck, s in duckState do
			if s.model == d.model then
				local off = Vector3.new(math.random() * 6 - 3, 0, math.random() * 6 - 3)
				s.target = Vector3.new(d.target.X, 0, d.target.Z) + off
				s.targetUntil = os.clock() + 10
			end
		end
	end
end)

RunService.RenderStepped:Connect(function(dt)
	local camPos = workspace.CurrentCamera.CFrame.Position
	for duck, s in duckState do
		if not duck.Parent or not duck.PrimaryPart then duckState[duck] = nil continue end
		if (duck.PrimaryPart.Position - camPos).Magnitude > 250 then continue end
		local c = s.centre
		local r = s.model:GetAttribute("Radius") or 20
		local speed = 1.6
		local want
		if s.target and os.clock() < s.targetUntil then
			want = s.target - s.pos
			speed = want.Magnitude > 1.5 and 4 or 0
		else
			s.target = nil
			-- drift about, turning back when getting close to the bank
			s.heading += s.turn * dt
			if math.random() < dt * 0.3 then s.turn = (math.random() - 0.5) * 0.8 end
			local fromC = s.pos - Vector3.new(c.X, 0, c.Z)
			if fromC.Magnitude > r - 5 then
				want = -fromC
			else
				want = Vector3.new(math.cos(s.heading), 0, math.sin(s.heading))
			end
		end
		if want and want.Magnitude > 0.01 then
			local desired = math.atan2(want.Z, want.X)
			local diff = (desired - s.heading + math.pi) % (2 * math.pi) - math.pi
			s.heading += math.clamp(diff, -2 * dt, 2 * dt)
		end
		local dir = Vector3.new(math.cos(s.heading), 0, math.sin(s.heading))
		s.pos += dir * speed * dt
		s.phase += dt * 2.2
		local bob = math.sin(s.phase) * 0.06
		local p = Vector3.new(s.pos.X, s.y + bob, s.pos.Z)
		duck:PivotTo(CFrame.lookAt(p, p + dir) * CFrame.Angles(math.sin(s.phase * 0.7) * 0.05, 0, 0))
	end
end)
task.spawn(function()
	local park = workspace:WaitForChild("Town", 60) and workspace.Town:WaitForChild("Nature", 60)
	park = park and park:WaitForChild("CentralPark", 60)
	local ducks = park and park:WaitForChild("Ducks", 60)
	if ducks then
		task.wait(1)
		ducksSetup(ducks)
		ducks.ChildAdded:Connect(function() ducksSetup(ducks) end)
	end
end)

---------------------------------------------------------------- driving-only / on-foot-only prompts
local function isDriving()
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local s = h and h.SeatPart
	return s ~= nil and s:IsA("VehicleSeat"), s ~= nil
end
local function applyPrompt(pr)
	local driving, seated = isDriving()
	local mode = pr:GetAttribute("Mode")
	if mode == "Driver" then pr.Enabled = driving
	elseif mode == "Foot" then pr.Enabled = not seated end
end
local function applyAll()
	for _, pr in CollectionService:GetTagged("TownPrompt") do applyPrompt(pr) end
end
CollectionService:GetInstanceAddedSignal("TownPrompt"):Connect(applyPrompt)
local function hookCharacter(char)
	local h = char:WaitForChild("Humanoid", 10)
	if h then h:GetPropertyChangedSignal("SeatPart"):Connect(function() task.defer(applyAll) end) end
	applyAll()
end
if player.Character then task.spawn(hookCharacter, player.Character) end
player.CharacterAdded:Connect(hookCharacter)
applyAll()
