-- TimeTrialClient (2026-11-18): the time trial timer, checkpoint rings and ghost traffic (server: TimeTrialServer).
-- Timer: small bar at the top middle of the screen with an X to stop. Results pop up for a few seconds.
-- Ghost traffic: while you're in a run, AI cars look see-through on YOUR screen (the server also stops your car hitting them).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("TimeTrial")
local Routes = require(ReplicatedStorage:WaitForChild("TimeTrialRoutes"))
local TOUCH = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

local GOLD = Color3.fromRGB(255, 205, 60)
local DARK = Color3.fromRGB(22, 24, 30)
local byId = {}
for _, t in Routes do byId[t.id] = t end

local function fmt(sec)
	sec = math.max(0, sec)
	return string.format("%d:%05.2f", sec // 60, sec % 60)
end

---------------------------------------------------------------- screen
local gui = Instance.new("ScreenGui")
gui.Name = "TimeTrial"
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
local bar = Instance.new("Frame")
bar.Name = "Timer"
-- phones: a bit lower, under the money / km pills (on small phones those reach the middle of the top edge)
local TOP = TOUCH and 124 or 10
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, TOP)
bar.Size = UDim2.fromOffset(W, H)
bar.BackgroundColor3 = DARK
bar.BackgroundTransparency = 0.25
bar.Visible = false
bar.Parent = gui
corner(bar, 12)
local nameL = text(bar, { Position = UDim2.fromOffset(10, 3), Size = UDim2.new(1, -50, 0, H * 0.26), TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left })
local timeL = text(bar, { Position = UDim2.fromOffset(10, H * 0.3), Size = UDim2.fromOffset(W - 44 - 84 - 14, H * 0.62), Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, Text = "0:00.00" })
local cpL = text(bar, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -44, 0, H * 0.32), Size = UDim2.new(0.38, -44, 0, H * 0.28), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(200, 200, 210) })
local bestL = text(bar, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -44, 0, H * 0.62), Size = UDim2.new(0.38, -44, 0, H * 0.28), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(200, 200, 210) })
-- (cp and best share the right side with the stop button)
cpL.Size = UDim2.fromOffset(84, H * 0.28)
bestL.Size = UDim2.fromOffset(84, H * 0.28)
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

-- big message in the middle (GO!, results)
local msg = Instance.new("Frame")
msg.Name = "Result"
msg.AnchorPoint = Vector2.new(0.5, 0)
msg.Position = UDim2.new(0.5, 0, 0, TOP + H + 8)
msg.Size = UDim2.fromOffset(TOUCH and 260 or 320, TOUCH and 70 or 84)
msg.BackgroundColor3 = DARK
msg.BackgroundTransparency = 0.2
msg.Visible = false
msg.Parent = gui
corner(msg, 14)
local msgTop = text(msg, { Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 0.5, -6), Font = Enum.Font.GothamBlack, TextColor3 = GOLD })
local msgSub = text(msg, { Position = UDim2.new(0, 10, 0.5, 2), Size = UDim2.new(1, -20, 0.4, -4), TextColor3 = Color3.fromRGB(220, 220, 230) })
local msgToken = 0
local function showMsg(top, sub, secs, color)
	msgToken += 1
	local my = msgToken
	msgTop.Text = top
	msgTop.TextColor3 = color or GOLD
	msgSub.Text = sub or ""
	msg.Visible = true
	task.delay(secs or 3, function() if msgToken == my then msg.Visible = false end end)
end

---------------------------------------------------------------- checkpoint rings (only on your screen)
local ringFolder = Instance.new("Folder")
ringFolder.Name = "TimeTrialRings"
ringFolder.Parent = workspace

local function makeRing(pos, dir, isFinish, size)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	size = size or 34
	p.Size = Vector3.new(0.6, size, size)
	p.CFrame = CFrame.lookAt(pos + Vector3.new(0, size * 0.35, 0), pos + Vector3.new(0, size * 0.35, 0) + dir) * CFrame.Angles(0, math.rad(90), 0)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = isFinish and Color3.new(1, 1, 1) or GOLD
	p.Transparency = 0.75
	p.Parent = ringFolder
	return p
end

local active -- { t, startClock, cp, count }

local function cpDir(t, i)
	local a = t.cps[i]
	local b = t.cps[i + 1] or (a + t.finishDir)
	local prev = t.cps[i - 1] or t.start
	local d = (b - prev)
	d = Vector3.new(d.X, 0, d.Z)
	return d.Magnitude > 0 and d.Unit or t.finishDir
end

local function drawRings()
	ringFolder:ClearAllChildren()
	if not active then return end
	local t = active.t
	for i = active.cp, math.min(active.cp + 1, #t.cps) do
		local r = makeRing(t.cps[i], cpDir(t, i), i == #t.cps, t.cpRadius and math.min(34, t.cpRadius * 1.5) or nil)
		if i > active.cp then r.Transparency = 0.9 end
	end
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
	local folder = workspace:FindFirstChild("TrafficCars")
	if not folder then return end
	for _, d in folder:GetDescendants() do ghostPart(d) end
	if ghostConn then ghostConn:Disconnect() end
	ghostConn = folder.DescendantAdded:Connect(ghostPart)
end
local function ghostOff()
	if ghostConn then ghostConn:Disconnect(); ghostConn = nil end
	for p in ghosted do if p.Parent then p.LocalTransparencyModifier = 0 end end
	table.clear(ghosted)
end

---------------------------------------------------------------- run state
local function stopRun()
	active = nil
	bar.Visible = false
	ringFolder:ClearAllChildren()
	ghostOff()
end

remote.OnClientEvent:Connect(function(kind, data)
	if kind == "Start" then
		local t = byId[data.id]
		if not t then return end
		active = { t = t, startClock = os.clock(), cp = 1, count = data.count or #t.cps }
		nameL.Text = "⏱ " .. t.name
		bestL.Text = data.best and ("Best " .. fmt(data.best)) or ""
		cpL.Text = "0/" .. active.count
		bar.Visible = true
		drawRings()
		ghostOn()
		showMsg("GO!", "Hit every ring. AI cars are ghosts!", 2.5)
	elseif kind == "CP" and active then
		active.cp = data.cp
		active.startClock = os.clock() - data.time -- keep in step with the server
		cpL.Text = (data.cp - 1) .. "/" .. active.count
		drawRings()
	elseif kind == "Finish" then
		stopRun()
		local sub
		if data.old == nil then sub = "First finish! Your best: " .. fmt(data.time)
		elseif data.newBest then sub = "NEW BEST! " .. string.format("%.2f", data.old - data.time) .. "s faster"
		else sub = "Best: " .. fmt(data.best) end
		showMsg("🏁 " .. fmt(data.time), sub, 6, data.newBest and GOLD or Color3.new(1, 1, 1))
	elseif kind == "Fail" then
		stopRun()
		if not (data and data.quiet) then showMsg("Time trial over", data and data.reason or "", 3, Color3.fromRGB(255, 130, 130)) end
	elseif kind == "Restart" then
		stopRun()
	end
end)

stop.Activated:Connect(function()
	remote:FireServer("Quit")
	stopRun()
end)

RunService.RenderStepped:Connect(function()
	if active then timeL.Text = fmt(os.clock() - active.startClock) end
end)

-- if the character resets, the run is over (the server ends it too)
player.CharacterAdded:Connect(function() if active then stopRun() end end)
