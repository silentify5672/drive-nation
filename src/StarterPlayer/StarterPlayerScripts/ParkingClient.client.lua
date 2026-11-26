-- ParkingClient (22 Nov 2026): the screen for parking challenges (server: ParkingServer).
--   * Thin bar at the top middle (same place as the time-trial bar): spot name, timer, star time, cones, X to stop.
--   * The target bay glows green on the ground (only on your screen) with an arrow for the way to face.
--   * Cone weave: the next gate shows as two blue posts.
--   * Hints ("Handbrake on (F) to finish") and the result card sit just under the bar. Nothing in the middle.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Parking")
local M = require(ReplicatedStorage:WaitForChild("ParkingSpots"))
local TOUCH = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

local GOLD = Color3.fromRGB(255, 205, 60)
local DARK = Color3.fromRGB(22, 24, 30)
local GREEN = Color3.fromRGB(90, 230, 120)
local BLUE = Color3.fromRGB(60, 150, 255)
local RED = Color3.fromRGB(255, 130, 130)

local function fmt(sec)
	sec = math.max(0, sec)
	return string.format("%d:%04.1f", sec // 60, sec % 60)
end
local function money(n)
	local s = tostring(math.floor(n + 0.5))
	while true do
		local k
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then break end
	end
	return "$" .. s
end
local function starText(n) return string.rep("⭐", n) .. string.rep("☆", 3 - n) end

---------------------------------------------------------------- screen
local gui = Instance.new("ScreenGui")
gui.Name = "Parking"
gui.ResetOnSpawn = false
gui.DisplayOrder = 7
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

local W, H = TOUCH and 230 or 270, TOUCH and 54 or 62
local TOP = TOUCH and 124 or 10 -- phones: under the money / km pills (like the time-trial bar)
local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, TOP)
bar.Size = UDim2.fromOffset(W, H)
bar.BackgroundColor3 = DARK
bar.BackgroundTransparency = 0.25
bar.Visible = false
bar.Parent = gui
corner(bar, 12)
local nameL = text(bar, { Position = UDim2.fromOffset(10, 3), Size = UDim2.new(1, -50, 0, H * 0.26), TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left })
local timeL = text(bar, { Position = UDim2.fromOffset(10, H * 0.3), Size = UDim2.fromOffset(W - 44 - 96 - 14, H * 0.62), Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, Text = "0:00.0" })
local goalL = text(bar, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -44, 0, H * 0.32), Size = UDim2.fromOffset(96, H * 0.28), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(200, 200, 210) })
local infoL = text(bar, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -44, 0, H * 0.62), Size = UDim2.fromOffset(96, H * 0.28), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(200, 200, 210) })
local stop = Instance.new("TextButton")
stop.Name = "Stop"
stop.AnchorPoint = Vector2.new(1, 0.5)
stop.Position = UDim2.new(1, -6, 0.5, 0)
stop.Size = UDim2.fromOffset(34, 34)
stop.BackgroundColor3 = Color3.fromRGB(70, 72, 84)
stop.Text = "X"
stop.TextColor3 = Color3.new(1, 1, 1)
stop.Font = Enum.Font.GothamBold
stop.TextSize = 18
stop.Parent = bar
corner(stop, 8)

-- hint line / result card, just under the bar
local card = Instance.new("Frame")
card.Name = "Card"
card.AnchorPoint = Vector2.new(0.5, 0)
card.Position = UDim2.new(0.5, 0, 0, TOP + H + 8)
card.Size = UDim2.fromOffset(TOUCH and 260 or 320, TOUCH and 70 or 84)
card.BackgroundColor3 = DARK
card.BackgroundTransparency = 0.2
card.Visible = false
card.Parent = gui
corner(card, 14)
local cardTop = text(card, { Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 0.5, -6), Font = Enum.Font.GothamBlack, TextColor3 = GOLD })
local cardSub = text(card, { Position = UDim2.new(0, 10, 0.5, 2), Size = UDim2.new(1, -20, 0.4, -4), TextColor3 = Color3.fromRGB(220, 220, 230), RichText = true })
local cardToken = 0
local function showCard(top, sub, secs, color, small)
	cardToken += 1
	local my = cardToken
	if TOUCH then -- phones: the handbrake is the P button
		top = (top or ""):gsub("%(F%)", "(P)")
		sub = (sub or ""):gsub("%(F%)", "(P)")
	end
	card.Size = small and UDim2.fromOffset(TOUCH and 230 or 270, TOUCH and 28 or 34) or UDim2.fromOffset(TOUCH and 240 or 320, TOUCH and 58 or 84)
	cardTop.Size = small and UDim2.new(1, -20, 1, -8) or UDim2.new(1, -20, 0.5, -6)
	cardSub.Visible = not small
	cardTop.Text = top
	cardTop.TextColor3 = color or GOLD
	cardSub.Text = sub or ""
	card.Visible = true
	task.delay(secs or 3, function() if cardToken == my then card.Visible = false end end)
end

---------------------------------------------------------------- the glowing bay and gates (your screen only)
local marks = Instance.new("Folder")
marks.Name = "ParkingMarks"
marks.Parent = workspace

local function mark(size, cf, color, transparency)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = transparency or 0.15
	p.Size = size
	p.CFrame = cf
	p.Parent = marks
	return p
end

-- ground height under a point (the bay on the mountain isn't quite flat)
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local function groundY(p, fallback)
	rayParams.FilterDescendantsInstances = { marks, player.Character }
	local r = workspace:Raycast(p + Vector3.new(0, 6, 0), Vector3.new(0, -14, 0), rayParams)
	return r and r.Position.Y or fallback
end

local active -- { spot, t0, cf, w, l, gates, gate, touches }
local function drawBay()
	for _, c in marks:GetChildren() do if c.Name ~= "Gate" then c:Destroy() end end
	local cf, w, l = active.cf, active.w, active.l
	local y = groundY(cf.Position, cf.Y)
	local base = CFrame.new(cf.X, y + 0.06, cf.Z) * (cf - cf.Position)
	local t = 0.35
	mark(Vector3.new(t, 0.12, l + t), base * CFrame.new(-w / 2, 0, 0), GREEN)
	mark(Vector3.new(t, 0.12, l + t), base * CFrame.new(w / 2, 0, 0), GREEN)
	mark(Vector3.new(w + t, 0.12, t), base * CFrame.new(0, 0, -l / 2), GREEN)
	mark(Vector3.new(w + t, 0.12, t), base * CFrame.new(0, 0, l / 2), GREEN)
	local fill = mark(Vector3.new(w, 0.05, l), base, GREEN, 0.82)
	fill.Name = "Fill"
	-- arrow: which way the car should face when parked (both ways for parallel parks)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Top
	sg.CanvasSize = Vector2.new(100 * l / w, 100) -- (on a Top face the canvas runs along the bay's length)
	sg.LightInfluence = 0
	sg.Parent = fill
	local a = Instance.new("TextLabel")
	a.BackgroundTransparency = 1
	a.AnchorPoint = Vector2.new(0.5, 0.5)
	a.Position = UDim2.fromScale(0.5, 0.5)
	a.Size = UDim2.fromOffset(75, 75) -- (canvas units; the bay is 100 wide on the canvas)
	a.Text = active.spot.both and "▲\n▼" or "▲"
	a.TextScaled = true
	a.Font = Enum.Font.GothamBlack
	a.TextColor3 = Color3.new(1, 1, 1)
	a.TextTransparency = 0.25
	a.Rotation = 90 -- points the way the car must face
	a.Parent = sg
end

local function drawGate()
	for _, c in marks:GetChildren() do if c.Name == "Gate" then c:Destroy() end end
	local gates = active and active.gates
	if not gates or active.gate > #gates then return end
	local g = gates[active.gate]
	for _, sx in { -1, 1 } do
		local p = g.pos + Vector3.new(sx * g.size.X / 2, 0, 0)
		local y = groundY(p, g.pos.Y)
		local post = mark(Vector3.new(0.6, 5, 0.6), CFrame.new(p.X, y + 2.5, p.Z), BLUE, 0.2)
		post.Name = "Gate"
	end
	local y = groundY(g.pos, g.pos.Y)
	local line = mark(Vector3.new(g.size.X, 0.1, 0.4), CFrame.new(g.pos.X, y + 0.06, g.pos.Z), BLUE, 0.3)
	line.Name = "Gate"
end

---------------------------------------------------------------- ghost traffic (see-through AI cars, your screen only)
local ghosted = {}
local ghostConn
local function ghostPart(p)
	if p:IsA("BasePart") and not ghosted[p] then
		ghosted[p] = true
		p.LocalTransparencyModifier = 0.7
	end
end
local function ghostOn()
	local f = workspace:FindFirstChild("TrafficCars")
	if not f then return end
	for _, d in f:GetDescendants() do ghostPart(d) end
	if ghostConn then ghostConn:Disconnect() end
	ghostConn = f.DescendantAdded:Connect(ghostPart)
end
local function ghostOff()
	if ghostConn then ghostConn:Disconnect(); ghostConn = nil end
	for p in ghosted do if p.Parent then p.LocalTransparencyModifier = 0 end end
	table.clear(ghosted)
end

---------------------------------------------------------------- run state
-- the floating name tag over the pad you're using: hidden during your run (it says "Stop on the P to start")
local function padTag(id, on)
	local f = workspace:FindFirstChild("ParkingChallenges")
	local pad = f and f:FindFirstChild(id) and f[id]:FindFirstChild("Pad")
	local tag = pad and pad:FindFirstChild("Tag")
	if tag then tag.Enabled = on end
end

local function stopRun()
	if active then padTag(active.spot.id, true) end
	active = nil
	bar.Visible = false
	marks:ClearAllChildren()
	ghostOff()
end

local function updateInfo()
	if not active then return end
	local parts = {}
	if active.gates and #active.gates > 0 then
		table.insert(parts, active.gate > #active.gates and "Gates ✔" or ("Gate " .. active.gate .. "/" .. #active.gates))
	end
	table.insert(parts, active.touches > 0 and ("Touched " .. active.touches) or "No touches")
	infoL.Text = table.concat(parts, " · ")
	infoL.TextColor3 = active.touches > 0 and RED or Color3.fromRGB(200, 200, 210)
end

remote.OnClientEvent:Connect(function(kind, data)
	data = data or {}
	if kind == "Start" then
		local spot = M.ById[data.id]
		if not spot then return end
		active = { spot = spot, t0 = os.clock(), cf = data.cf, w = data.w, l = data.l, gates = data.gates, gate = 1, touches = 0 }
		nameL.Text = "🅿️ " .. spot.name
		goalL.Text = "⭐⭐⭐ under " .. spot.times[1] .. "s"
		updateInfo()
		bar.Visible = true
		drawBay()
		drawGate()
		ghostOn()
		padTag(spot.id, false)
		local how = spot.kind .. ". Handbrake on (F) to finish."
		if data.gates and #data.gates > 0 then how = "Drive through the blue gates, then park nose in." end
		local sub = how
		if data.cooldown and data.cooldown > 0 then sub = how .. "\n<font color=\"#AAB0BE\">Cash here again in " .. math.ceil(data.cooldown / 60) .. " min (XP still counts)</font>" end
		showCard("GO!", sub, TOUCH and 3 or 4)
	elseif kind == "Gate" and active then
		active.gate = data.gate
		updateInfo()
		drawGate()
	elseif kind == "Touch" and active then
		active.touches = data.touches
		updateInfo()
		showCard(data.what == "car" and "Bumped the parked car!" or "Hit a cone!", nil, 1.6, RED, true)
	elseif kind == "Msg" then
		showCard(data.text or "", nil, 3, Color3.new(1, 1, 1), true)
	elseif kind == "Done" then
		stopRun()
		local lines = {}
		if data.cash and data.cash > 0 then table.insert(lines, "<font color=\"#6EDC82\">+" .. money(data.cash) .. "</font>") end
		if data.xp and data.xp > 0 then table.insert(lines, "+" .. data.xp .. " XP") end
		if data.bonus then table.insert(lines, "First 3 stars bonus!") end
		if data.newBest then table.insert(lines, "New best!") end
		if data.cooldown and data.cooldown > 0 then table.insert(lines, "Cash here again in " .. math.ceil(data.cooldown / 60) .. " min") end
		if data.saved == false then table.insert(lines, "(not saved)") end
		if data.stars < 3 then
			local why = {}
			local spot = M.ById[data.id]
			if spot and data.time > spot.times[1] then table.insert(why, "faster") end
			if data.touches > 0 then table.insert(why, "no touches") end
			if (data.angle or 0) > M.STRAIGHT then table.insert(why, "straighter") end
			if #why > 0 then table.insert(lines, "3⭐: " .. table.concat(why, ", ")) end
		end
		showCard(starText(data.stars) .. "  " .. fmt(data.time), table.concat(lines, " · "), 6, data.stars == 3 and GOLD or Color3.new(1, 1, 1))
	elseif kind == "Fail" then
		stopRun()
		if not data.quiet then showCard("Parking over", data.reason or "", 3, RED) end
	end
end)

stop.Activated:Connect(function()
	remote:FireServer("Quit")
	stopRun()
end)

RunService.RenderStepped:Connect(function()
	if active then
		local t = os.clock() - active.t0
		timeL.Text = fmt(t)
		timeL.TextColor3 = t > active.spot.times[2] and RED or (t > active.spot.times[1] and Color3.fromRGB(255, 220, 120) or Color3.new(1, 1, 1))
	end
end)

player.CharacterAdded:Connect(function() if active then stopRun() end end)
