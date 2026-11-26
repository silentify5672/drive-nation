-- TutorialClient: a short step-by-step guide for new players (shown until it's finished or skipped).
-- A slim card near the top of the screen (under the job bar, never over the driving buttons) says what to do
-- next; each step ticks itself off when you've done it.
--   1. walk to a car: a gold trail on the ground leads to the nearest free practice car, and a bouncing
--      "Get in here" marker shows its driver's door
--   2. get in as the driver (F / tap Drive)
--   then the steps for that car's gearbox:
--      automatic: engine on -> handbrake off -> drive
--      manual:    engine on (in N) -> handbrake off -> 1st gear (E / G+) -> drive -> 2nd gear as you speed up
--   then: follow the purple GPS line to the Parcel Depot -> stop in a loading bay.
-- Server: TutorialServer (saves TutorialDone, pays $100 + 100 XP at the end).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Tutorial")
local TOUCH = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

local GOLD = Color3.fromRGB(255, 205, 60)
local DARK = Color3.fromRGB(22, 24, 30)

-- wait for the save, then only run for players who haven't done it
local t0 = os.clock()
while player:GetAttribute("DataStatus") == nil and os.clock() - t0 < 20 do task.wait(0.5) end
if player:GetAttribute("TutorialDone") == true then return end
task.wait(2)
if player:GetAttribute("TutorialDone") == true then return end
remote:FireServer("Start")

---------------------------------------------------------------- the card
local gui = Instance.new("ScreenGui")
gui.Name = "Tutorial"
gui.ResetOnSpawn = false
gui.DisplayOrder = 7
gui.Parent = player:WaitForChild("PlayerGui")

local W = TOUCH and 330 or 440
local H = TOUCH and 76 or 74
local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0.5, 0)
card.Position = UDim2.new(0.5, 0, 0, TOUCH and 66 or 84)
card.Size = UDim2.fromOffset(W, H)
card.BackgroundColor3 = DARK
card.BackgroundTransparency = 0.1
card.Parent = gui
local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = card
local st = Instance.new("UIStroke"); st.Color = GOLD; st.Thickness = 2; st.Parent = card
local function label(props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Font = Enum.Font.GothamMedium
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextWrapped = true
	for k, v in props do t[k] = v end
	t.Parent = card
	return t
end
local stepText = label({ Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -90, 0, 18), Font = Enum.Font.GothamBold, TextColor3 = GOLD, TextSize = TOUCH and 13 or 15 })
local bodyText = label({ Position = UDim2.fromOffset(12, 24), Size = UDim2.new(1, -90, 1, -28), TextScaled = true, TextYAlignment = Enum.TextYAlignment.Top })
local maxSize = Instance.new("UITextSizeConstraint"); maxSize.MaxTextSize = TOUCH and 13 or 15; maxSize.MinTextSize = 8; maxSize.Parent = bodyText
local skip = Instance.new("TextButton")
skip.AnchorPoint = Vector2.new(1, 0.5)
skip.Position = UDim2.new(1, -10, 0.5, 0)
skip.Size = UDim2.fromOffset(66, 30)
skip.BackgroundColor3 = Color3.fromRGB(70, 72, 84)
skip.Text = "Skip"
skip.TextColor3 = Color3.new(1, 1, 1)
skip.Font = Enum.Font.GothamBold
skip.TextSize = 14
skip.Parent = card
local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0, 8); sc.Parent = skip
-- (20 Nov) an action button for steps that offer something (the supercar taste)
local action = skip:Clone()
action.Name = "Action"
action.Position = UDim2.new(1, -82, 0.5, 0)
action.Size = UDim2.fromOffset(78, 30)
action.BackgroundColor3 = Color3.fromRGB(40, 150, 80)
action.Text = "Try it!"
action.Visible = false
action.Parent = card

---------------------------------------------------------------- helpers
local function hum() return player.Character and player.Character:FindFirstChildOfClass("Humanoid") end
local function root() return player.Character and player.Character:FindFirstChild("HumanoidRootPart") end
local function carOf(part)
	local m = part.Parent
	while m and m ~= workspace and not CollectionService:HasTag(m, "Car") do m = m.Parent end
	return (m and m ~= workspace) and m or part.Parent
end
local function myCar()
	local h = hum()
	local s = h and h.SeatPart
	if not (s and s:IsA("VehicleSeat")) then return nil end
	return carOf(s), s
end
-- (round 49) manual gears are the player's own setting now, not the car's
local function isManual(car) return game:GetService("Players").LocalPlayer:GetAttribute("ManualMode") == true end

-- a free practice car near you (learner cars first; automatic preferred, it's easier)
local function freeCar()
	local r = root()
	if not r then return nil end
	local best, bestScore
	for _, car in CollectionService:GetTagged("Car") do
		local seat = car:FindFirstChild("DriverSeat")
		if seat and car:IsDescendantOf(workspace) and not seat.Occupant and car:GetAttribute("Locked") ~= true and car:GetAttribute("InTest") ~= true
			and not car:GetAttribute("AITraffic") then
			local d = (seat.Position - r.Position).Magnitude
			local score = d + (isManual(car) and 25 or 0) + ((car:GetAttribute("LicenceClass") or "C1") == "C1" and 0 or 400)
			if d < 1500 and (not bestScore or score < bestScore) then best, bestScore = car, score end
		end
	end
	return best
end

---------------------------------------------------------------- "walk here" guide: a trail on the ground + a marker over the door
local guide = Instance.new("Folder")
guide.Name = "TutorialGuide"
local doorMarker = Instance.new("Part")
doorMarker.Name = "DoorMarker"
doorMarker.Anchored = true; doorMarker.CanCollide = false; doorMarker.CanQuery = false; doorMarker.CanTouch = false
doorMarker.Transparency = 1
doorMarker.Size = Vector3.new(1, 1, 1)
doorMarker.Parent = guide
local ring = Instance.new("Part")
ring.Name = "Ring"
ring.Shape = Enum.PartType.Cylinder
ring.Anchored = true; ring.CanCollide = false; ring.CanQuery = false; ring.CanTouch = false
ring.Material = Enum.Material.Neon
ring.Color = GOLD
ring.Transparency = 0.45
ring.Size = Vector3.new(0.12, 4, 4)
ring.Parent = guide
local bb = Instance.new("BillboardGui")
bb.Size = UDim2.fromOffset(150, 64)
bb.StudsOffset = Vector3.new(0, 7, 0)
bb.AlwaysOnTop = false -- (AlwaysOnTop labels on parts don't draw in this place; high up instead so walls rarely hide it)
bb.LightInfluence = 0
bb.MaxDistance = 2000
bb.Parent = doorMarker
local bbText = Instance.new("TextLabel")
bbText.Size = UDim2.new(1, 0, 0, 28)
bbText.BackgroundColor3 = DARK
bbText.BackgroundTransparency = 0.1
bbText.TextColor3 = GOLD
bbText.Font = Enum.Font.GothamBold
bbText.TextScaled = true
bbText.Text = "🚗 Get in here"
bbText.Parent = bb
local bbc = Instance.new("UICorner"); bbc.CornerRadius = UDim.new(0, 8); bbc.Parent = bbText
local arrow = Instance.new("TextLabel")
arrow.Position = UDim2.fromOffset(0, 28)
arrow.Size = UDim2.new(1, 0, 0, 34)
arrow.BackgroundTransparency = 1
arrow.Text = "▼"
arrow.TextColor3 = GOLD
arrow.TextStrokeTransparency = 0.3
arrow.Font = Enum.Font.GothamBlack
arrow.TextScaled = true
arrow.Parent = bb
local distText = Instance.new("TextLabel")
distText.Position = UDim2.new(0, 0, 0, -18)
distText.Size = UDim2.new(1, 0, 0, 16)
distText.BackgroundTransparency = 1
distText.TextColor3 = Color3.new(1, 1, 1)
distText.TextStrokeTransparency = 0.4
distText.Font = Enum.Font.GothamBold
distText.TextSize = 14
distText.Parent = bb

local DOTS = 24
local dots = {}
for i = 1, DOTS do
	local d = Instance.new("Part")
	d.Name = "TrailDot"
	d.Shape = Enum.PartType.Ball
	d.Anchored = true; d.CanCollide = false; d.CanQuery = false; d.CanTouch = false; d.CastShadow = false
	d.Material = Enum.Material.Neon
	d.Color = GOLD
	d.Size = Vector3.new(0.6, 0.6, 0.6)
	d.Transparency = 1
	d.Parent = guide
	dots[i] = d
end
local guideCar
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
local function groundAt(p)
	rp.FilterDescendantsInstances = { guide, player.Character }
	local hit = workspace:Raycast(p + Vector3.new(0, 6, 0), Vector3.new(0, -20, 0), rp)
	return hit and hit.Position or p
end
-- the walking route to the door goes round things (PathfindingService), so the dots never go through walls
local PathfindingService = game:GetService("PathfindingService")
local walkPath = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 3 })
local route, routeFor, routeAt, routeBusy = nil, nil, 0, false
local function updateRoute(from, to)
	if routeBusy then return end
	if routeFor and (routeFor - to).Magnitude < 1 and os.clock() - routeAt < 1.5 then return end
	routeBusy = true
	task.spawn(function()
		local ok = pcall(function() walkPath:ComputeAsync(from, to) end)
		if ok and walkPath.Status == Enum.PathStatus.Success then
			local pts = {}
			for _, w in walkPath:GetWaypoints() do table.insert(pts, w.Position) end
			route = pts
		else
			route = nil
		end
		routeFor, routeAt, routeBusy = to, os.clock(), false
	end)
end
-- a point `d` studs along a list of points
local function along(pts, d)
	for i = 2, #pts do
		local seg = (pts[i] - pts[i - 1]).Magnitude
		if d <= seg then return pts[i - 1]:Lerp(pts[i], seg > 0 and d / seg or 0) end
		d -= seg
	end
	return pts[#pts]
end

local guideConn
local function showGuide(on)
	if not on then
		if guideConn then guideConn:Disconnect(); guideConn = nil end
		guide.Parent = nil
		return
	end
	guide.Parent = workspace
	local lastPick = 0
	guideConn = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now - lastPick > 1 or not guideCar or not guideCar.Parent or (guideCar.DriverSeat and guideCar.DriverSeat.Occupant) then
			guideCar = freeCar()
			lastPick = now
		end
		local r = root()
		if not (guideCar and r and guideCar:FindFirstChild("DriverSeat")) then
			for _, d in dots do d.Transparency = 1 end
			ring.Transparency = 1
			bb.Enabled = false
			return
		end
		bb.Enabled = true
		local seat = guideCar.DriverSeat
		-- the driver sits on the right: stand next to the right-hand door
		local door = seat.Position + seat.CFrame.RightVector * 4.2
		door = groundAt(door)
		doorMarker.Position = door
		ring.CFrame = CFrame.new(door + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
		ring.Transparency = 0.35 + 0.25 * math.sin(now * 4)
		arrow.Position = UDim2.fromOffset(0, 28 + math.abs(math.sin(now * 3)) * 8)
		bbText.Text = "🚗 Get in here"
		local from = r.Position
		local dist = (Vector3.new(door.X, 0, door.Z) - Vector3.new(from.X, 0, from.Z)).Magnitude
		distText.Text = string.format("%d m", math.floor(dist + 0.5))
		-- dots from your feet to the door along the walking route, moving along like a conveyor
		updateRoute(from, door)
		local pts = { from }
		if route and #route > 1 then
			-- start from the waypoint nearest to where you are now
			local bi, bd = 1, math.huge
			for i, q in route do
				local dd = (Vector3.new(q.X, 0, q.Z) - Vector3.new(from.X, 0, from.Z)).Magnitude
				if dd < bd then bi, bd = i, dd end
			end
			for i = bi + 1, #route do table.insert(pts, route[i]) end
		end
		table.insert(pts, door)
		local total = 0
		for i = 2, #pts do total += (pts[i] - pts[i - 1]).Magnitude end
		local gap = 3
		local shift = (now * 1.5) % 1
		for i = 1, DOTS do
			local d = dots[i]
			local s = (i - 1 + shift) * gap + 1.5
			if s < total and dist > 3 then
				local p = along(pts, s)
				d.Position = Vector3.new(p.X, groundAt(p).Y + 0.35, p.Z)
				d.Transparency = 0.15 + 0.6 * (s / (DOTS * gap))
			else
				d.Transparency = 1
			end
		end
	end)
end

local depot = workspace:WaitForChild("Jobs", 30)
depot = depot and depot:FindFirstChild("ParcelsZone")
local markers = player.PlayerGui:WaitForChild("MapMarkers", 10)
local function setTarget(on)
	local m = markers and markers:FindFirstChild("TutorialTarget")
	if on and depot and markers then
		m = m or Instance.new("Vector3Value")
		m.Name = "TutorialTarget"
		m.Value = depot.Position
		m:SetAttribute("Icon", "📦"); m:SetAttribute("Big", true); m:SetAttribute("Route", true)
		m:SetAttribute("Color", GOLD)
		m.Parent = markers
	elseif m then
		m:Destroy()
	end
end

---------------------------------------------------------------- the steps
local K = TOUCH and {
	walk = "Follow the gold dots to the car. Then tap the Drive button by the driver's door.",
	engineA = "Tap the Engine button (bottom left) to start the engine.",
	engineM = "This car is a MANUAL (it has gears). It starts in N (neutral). Tap Engine to start it.",
	handbrake = "Tap P to let the handbrake off.",
	first = "Tap G+ to put it in 1st gear.",
	driveA = "Hold GAS to go and the arrows to steer. BRAKE slows you down.",
	driveM = "Hold GAS to pull away in 1st gear. Steer with the arrows.",
	second = "Speeding up! Tap G+ for 2nd gear. (G- goes back down.)",
} or {
	walk = "Follow the gold dots to the car (W A S D to walk). At the driver's door press F to get in.",
	engineA = "Press Y to start the engine.",
	engineM = "This car is a MANUAL (it has gears). It starts in N (neutral). Press Y to start it.",
	handbrake = "Press F to let the handbrake off.",
	first = "Press E to put it in 1st gear.",
	driveA = "Hold W to go, S to brake, A and D to steer.",
	driveM = "Hold W to pull away in 1st gear. A and D to steer, S to brake.",
	second = "Speeding up! Press E for 2nd gear. (Q goes back down.)",
}
if player:GetAttribute("HardcoreClutch") == true then
	K.first ..= " Hold Left Shift (clutch) while you change gear."
end

local function speedOf()
	local car, seat = myCar()
	if not car then return 0 end
	return (car.PrimaryPart or seat).AssemblyLinearVelocity.Magnitude
end
local function gear() local car = myCar() return car and tostring(car:GetAttribute("LiveGear") or "") end
local moveStart
local function moving(t)
	if speedOf() > 3 then moveStart = moveStart or os.clock() else moveStart = nil end
	return moveStart ~= nil and os.clock() - moveStart > t
end

-- (20 Nov, first minute) the free car picker (StarterPickClient) and this card never fight: while the picker is
-- open the card hides and the walking guide waits; close the picker and the gold dots lead to a practice car.
local function pickerOpen()
	local g = player.PlayerGui:FindFirstChild("StarterPick")
	local f = g and g:FindFirstChildWhichIsA("Frame")
	return f ~= nil and f.Visible and g.Enabled
end
local function noCarYet() return (player:GetAttribute("OwnedCars") or "") == "" end
local COMMON_START = {
	{ title = "Welcome to Drive Nation!", text = "Let's get you driving. " .. K.walk,
		enter = function()
			if noCarYet() then bodyText.Text = "Let's get you driving! Pick your free car, or " .. K.walk:sub(1, 1):lower() .. K.walk:sub(2) end
			showGuide(true)
		end,
		leave = function() showGuide(false) end,
		check = function() return myCar() ~= nil end },
}
local AUTO = {
	{ title = "Start the engine", text = K.engineA,
		check = function() local car = myCar() return car and car:GetAttribute("EngineOn") == true end },
	{ title = "Handbrake off", text = K.handbrake,
		check = function() local car = myCar() return car and car:GetAttribute("LiveHandbrake") == false end },
	{ title = "Let's move", text = K.driveA, check = function() return moving(2) end },
}
local MANUAL = {
	{ title = "Start the engine", text = K.engineM,
		check = function() local car = myCar() return car and car:GetAttribute("EngineOn") == true end },
	{ title = "Handbrake off", text = K.handbrake,
		check = function() local car = myCar() return car and car:GetAttribute("LiveHandbrake") == false end },
	{ title = "First gear", text = K.first, check = function() return gear() == "1" end },
	{ title = "Pull away", text = K.driveM, check = function() return moving(1.5) end },
	{ title = "Change up", text = K.second, check = function() return gear() == "2" end },
}
-- (2026-11-17, first minute) learners (no licence yet) are sent to the Driving Centre for their C1 test
-- instead of the Parcel Depot (jobs need a licence)
local DESK = Vector3.new(36, 2.5, -1625)
local function learner() return (player:GetAttribute("Licences") or "") == "" end
-- (20 Nov, first minute) a quick win: the first job is handed out right where you are (one short drop, no
-- licence needed), so new players earn money within a couple of minutes instead of after the C1 test
local firstJobAsked = 0
local FIRST_JOB = {
	title = "Your first job!", text = "Deliver this parcel: follow the gold light and the 🎯 on your map, then stop by the house.",
	enter = function()
		remote:FireServer("Funnel", 3)
		if (player:GetAttribute("Deliveries") or 0) == 0 then
			firstJobAsked = os.clock()
			ReplicatedStorage:WaitForChild("DeliveryRemote"):FireServer("FirstJob")
		end
	end,
	check = function()
		if (player:GetAttribute("Deliveries") or 0) > 0 then return true end
		-- no job came (no house near, or it was cancelled): carry on with the tutorial
		return os.clock() - firstJobAsked > 6 and player:GetAttribute("OnJob") == nil
	end,
}
-- (20 Nov, first minute) a taste of the end goal: 60 seconds in a supercar, once, then your own car comes back
local tasteOffered, tasteTapped = 0, false
local TASTE = {
	title = "Want to try a supercar?", text = "Nice job! Drive a Raiden R5 supercar for 60 seconds.",
	enter = function()
		tasteOffered = os.clock()
		if player:GetAttribute("SupercarTaste") == true then return end
		action.Visible = true
		bodyText.Size = UDim2.new(1, -176, 1, -28) -- (room for both buttons)
	end,
	leave = function() action.Visible = false; bodyText.Size = UDim2.new(1, -90, 1, -28) end,
	check = function()
		if tasteTapped then
			-- wait until the 60 seconds are over and your own car is back
			return player:GetAttribute("TestDriveEnds") == nil and myCar() ~= nil and not myCar():GetAttribute("TestDrive")
		end
		return player:GetAttribute("SupercarTaste") == true or os.clock() - tasteOffered > 30
	end,
}
action.Activated:Connect(function()
	if tasteTapped then return end
	tasteTapped = true
	action.Visible = false
	local ok, a, b = pcall(function() return ReplicatedStorage.CarSystem.PlayerCars:InvokeServer("Taste", "RaidenR5") end)
	if ok and a then
		bodyText.Text = "Enjoy it! Your own car comes back after 60 seconds."
	else
		tasteTapped = false
		bodyText.Text = tostring(ok and b or "Couldn't start it. Let's carry on!")
		tasteOffered = os.clock() - 25
	end
end)
local LEARNER_END = {
	FIRST_JOB,
	TASTE,
	{ title = "Follow the purple line", text = "Follow the purple line on the map to the 🎓 Driving Centre. Your first goal: pass the C1 test!",
		enter = function()
			local m = markers and markers:FindFirstChild("FirstGoal")
			if markers and not m then
				m = Instance.new("Vector3Value"); m.Name = "FirstGoal"; m.Value = DESK
				m:SetAttribute("Icon", "🎓"); m:SetAttribute("Big", true); m:SetAttribute("Route", true); m:SetAttribute("Color", GOLD)
				m.Parent = markers
			end
		end,
		check = function()
			local r = root()
			local there = r and (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(DESK.X, 0, DESK.Z)).Magnitude < 90
			if there then remote:FireServer("Funnel", 5) end
			return there
		end },
	{ title = "Book your C1 test", text = "Park, walk into the office and talk to the receptionist to book your C1 test. Good luck!",
		check = function()
			local r = root()
			return r and (r.Position - DESK).Magnitude < 22
		end },
}
local COMMON_END = {
	FIRST_JOB,
	{ title = "Follow the purple line", text = "The purple line on the map shows the quickest way along the roads. Follow it to the 📦 Parcel Depot.",
		enter = function() setTarget(true) end,
		check = function()
			local r = root()
			return r and depot and (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(depot.Position.X, 0, depot.Position.Z)).Magnitude < 70
		end },
	{ title = "Pick up a job", text = "Stop in one of the loading bays. A job board opens: try a starter delivery to earn money and XP!",
		check = function()
			local r = root()
			if not (r and depot) then return false end
			local l = depot.CFrame:PointToObjectSpace(r.Position)
			return math.abs(l.X) < depot.Size.X / 2 + 2 and math.abs(l.Z) < depot.Size.Z / 2 + 2
		end },
}

-- the full list depends on the car you get into
local steps = {}
local carType -- "auto" / "manual"
local function buildSteps(kind)
	carType = kind
	steps = {}
	for _, s in COMMON_START do table.insert(steps, s) end
	for _, s in (kind == "manual" and MANUAL or AUTO) do table.insert(steps, s) end
	for _, s in (learner() and LEARNER_END or COMMON_END) do table.insert(steps, s) end
end
buildSteps("auto")

local step = 0
local finished = false
local function show(i)
	local s = steps[i]
	stepText.Text = string.format("Step %d of %d · %s", i, #steps, s.title)
	bodyText.Text = s.text
	if s.enter then s.enter() end
	card.Size = UDim2.fromOffset(W * 0.95, H)
	TweenService:Create(card, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(W, H) }):Play()
end
local function finish(skipped)
	if finished then return end
	finished = true
	showGuide(false)
	guide:Destroy()
	setTarget(false)
	-- (20 Nov) the tutorial's "go to the Driving Centre" route goes too (the next-goal line takes over)
	local fg = markers and markers:FindFirstChild("FirstGoal")
	if fg then fg:Destroy() end
	remote:FireServer(skipped and "Skip" or "Done")
	if not skipped then
		stepText.Text = "Tutorial complete! 🎉"
		bodyText.Text = "You earned $500 and 100 XP. Tip: tap 🎁 Gift, then Codes, and type WELCOME for $2,500!"
		skip.Visible = false
		task.wait(7)
	end
	gui:Destroy()
end
skip.Activated:Connect(function()
	if skip.Text == "Sure?" then finish(true) return end
	skip.Text = "Sure?"
	task.delay(3, function() if skip.Parent then skip.Text = "Skip" end end)
end)

step = 1
show(1)
while not finished do
	task.wait(0.25)
	card.Visible = not pickerOpen()
	-- got out of the car before the driving part was done? go back to "get in"
	if step > 1 and step <= #steps - #(learner() and LEARNER_END or COMMON_END) and not myCar() then
		local s = steps[step]
		if s.leave then s.leave() end
		step = 1
		show(1)
	end
	local s = steps[step]
	local ok, done = pcall(s.check)
	if ok and done then
		if s.leave then s.leave() end
		-- just got in: the next steps are for this car's gearbox
		if step == 1 then
			local car = myCar()
			buildSteps(isManual(car) and "manual" or "auto")
		end
		step += 1
		if step > #steps then
			finish(false)
		else
			show(step)
		end
	end
end
