-- HighcrestInteract: makes the Highcrest houses' doors, light switches, seats and gadgets work (tags set by DevTools.HighcrestKit)
local CS = game:GetService("CollectionService")
local TS = game:GetService("TweenService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local V = Vector3.new

local anchors = Instance.new("Folder")
anchors.Name = "HighcrestPrompts"
anchors.Parent = workspace

local function anchorAt(cf, name)
	local a = Instance.new("Part")
	a.Name = name or "PromptAnchor"; a.Size = V(0.5, 0.5, 0.5); a.CFrame = cf
	a.Anchored = true; a.CanCollide = false; a.CanTouch = false; a.CanQuery = false; a.Transparency = 1
	a.Parent = anchors
	return a
end
-- every prompt's action is kept so Studio tests can press them all (ServerStorage.HighcrestTest)
local registry = {}
local function onTrigger(p, fn) registry[p] = fn; p.Triggered:Connect(fn) end
local hook = Instance.new("BindableFunction")
hook.Name = "HighcrestTest"
hook.Parent = game:GetService("ServerStorage")
hook.OnInvoke = function(player, filter)
	local n, errs = 0, {}
	for p, fn in registry do
		if p.Parent and (not filter or p:GetFullName():find(filter) or (p.Parent:GetAttribute("For") or ""):find(filter)) then
			local ok, e = pcall(fn, player)
			n += 1
			if not ok then table.insert(errs, tostring(e)) end
		end
	end
	return n, errs
end
local function prompt(parent, action, object, dist)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action; p.ObjectText = object or ""
	p.MaxActivationDistance = dist or 8
	p.RequiresLineOfSight = false
	p.Style = Enum.ProximityPromptStyle.Default
	p.Parent = parent
	return p
end

---------------------------------------------------------------- doors
local doors = {}
local function setupDoor(m)
	if doors[m] or not m.PrimaryPart then return end
	local d = { m = m, closed = m.PrimaryPart.CFrame, open = m:GetAttribute("OpenCF"), mode = m:GetAttribute("Mode") or "Prompt", isOpen = false, collide = {} }
	if not d.open then return end
	for _, p in m:GetDescendants() do if p:IsA("BasePart") then d.collide[p] = p.CanCollide end end
	d.val = Instance.new("CFrameValue"); d.val.Value = d.closed
	d.val.Changed:Connect(function(c) if m.Parent then m:PivotTo(c) end end)
	doors[m] = d
	local leaf = m:FindFirstChild("Leaf") or m:FindFirstChild("Panel") or m.PrimaryPart
	if d.mode ~= "Auto" then
		local a = anchorAt(leaf.CFrame, "DoorPrompt")
		local text = d.mode == "Roll" and "garage door" or (m.Name == "FridgeDoor" and "fridge" or "door")
		d.prompt = prompt(a, "Open", text, d.mode == "Roll" and 14 or 8)
		onTrigger(d.prompt, function() d.setOpen(not d.isOpen) end)
	end
	function d.setOpen(open)
		if d.isOpen == open then return end
		d.isOpen = open
		if d.tween then d.tween:Cancel() end
		d.tween = TS:Create(d.val, TweenInfo.new(d.mode == "Roll" and 2.2 or 0.7, Enum.EasingStyle.Quad), { Value = open and d.open or d.closed })
		d.tween:Play()
		for p, c in d.collide do if p.Parent then p.CanCollide = (not open) and c end end
		if d.prompt then d.prompt.ActionText = open and "Close" or "Open" end
	end
end

-- automatic doors open when someone is near (within 12 studs of the closed door, or the door's Range attribute)
task.spawn(function()
	local away = {}
	while true do
		task.wait(0.25)
		local roots = {}
		for _, pl in Players:GetPlayers() do
			local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			if r then table.insert(roots, r.Position) end
		end
		for m, d in doors do
			if d.mode == "Auto" then
				local near = false
				local range = m:GetAttribute("Range") or 12
				for _, p in roots do if (p - d.closed.Position).Magnitude < range then near = true break end end
				if near then away[m] = nil; d.setOpen(true)
				elseif d.isOpen then
					away[m] = (away[m] or 0) + 0.25
					if away[m] >= 1.5 then d.setOpen(false); away[m] = nil end
				end
			end
		end
	end
end)

---------------------------------------------------------------- light switches
local lightOn = {}
local function setLights(group, on)
	lightOn[group] = on
	for _, m in CS:GetTagged("HC_Light") do
		if m:GetAttribute("Group") == group then
			for _, d in m:GetDescendants() do
				if d:IsA("Light") then d.Enabled = on
				elseif d:IsA("BasePart") and (d.Name == "Bulb" or d.Name == "Shade") then
					if d:GetAttribute("OnColor") == nil then d:SetAttribute("OnColor", d.Color) end
					d.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
					d.Color = on and d:GetAttribute("OnColor") or Color3.fromRGB(205, 200, 190)
				end
			end
		end
	end
	for _, s in CS:GetTagged("HC_Switch") do
		if s:GetAttribute("Group") == group then
			local p = s:FindFirstChildOfClass("ProximityPrompt")
			if p then p.ActionText = on and "Lights off" or "Lights on" end
		end
	end
end
local function setupSwitch(s)
	if s:FindFirstChildOfClass("ProximityPrompt") then return end
	local g = s:GetAttribute("Group")
	if lightOn[g] == nil then lightOn[g] = true end
	local p = prompt(s, lightOn[g] and "Lights off" or "Lights on", s:GetAttribute("Label") or "", 7)
	onTrigger(p, function() setLights(g, not lightOn[g]) end)
end

---------------------------------------------------------------- toggles (TV, fire, taps, showers, ...)
local togOn = {}
local WORDS = {
	TV = { "Turn on TV", "Turn off TV" }, Cinema = { "Start film", "Stop film" }, Fire = { "Light fire", "Put out fire" },
	Tap = { "Turn on tap", "Turn off tap" }, Shower = { "Turn on shower", "Turn off shower" }, Bubbles = { "Bubbles on", "Bubbles off" },
	Steam = { "Steam on", "Steam off" }, Music = { "Play", "Stop" }, Fountain = { "Fountain on", "Fountain off" },
	Flush = { "Flush", "Flush" },
}
local screens = {}
local function setToggle(group, on)
	togOn[group] = on
	for _, e in CS:GetTagged("HC_Effect") do
		if e:GetAttribute("Group") == group then
			for _, d in e:GetDescendants() do
				if d:IsA("Fire") or d:IsA("ParticleEmitter") or d:IsA("Smoke") or d:IsA("Light") or d:IsA("Sparkles") then d.Enabled = on end
			end
		end
	end
	for _, s in CS:GetTagged("HC_Screen") do
		if s:GetAttribute("Group") == group then screens[s] = on or nil
			if not on then s.Material = Enum.Material.SmoothPlastic; s.Color = Color3.fromRGB(12, 12, 14) end
		end
	end
	for _, t in CS:GetTagged("HC_Toggle") do
		if t:GetAttribute("Group") == group then
			local p = t:FindFirstChildOfClass("ProximityPrompt")
			local w = WORDS[t:GetAttribute("Action")] or { "Turn on", "Turn off" }
			if p then p.ActionText = on and w[2] or w[1] end
		end
	end
end
local function setupToggle(t)
	if t:FindFirstChildOfClass("ProximityPrompt") then return end
	local g = t:GetAttribute("Group")
	if togOn[g] == nil then
		-- starts the way the effects were built (a fire is lit, water and screens are off)
		local on = false
		for _, e in CS:GetTagged("HC_Effect") do
			if e:GetAttribute("Group") == g then
				for _, d in e:GetDescendants() do if (d:IsA("Fire") or d:IsA("ParticleEmitter")) and d.Enabled then on = true end end
			end
		end
		togOn[g] = on
	end
	local w = WORDS[t:GetAttribute("Action")] or { "Turn on", "Turn off" }
	local p = prompt(t, togOn[g] and w[2] or w[1], "", 7)
	if t:GetAttribute("Action") == "Flush" then
		-- a flush runs by itself for a moment, then stops
		onTrigger(p, function()
			if togOn[g] then return end
			setToggle(g, true)
			task.delay(2.5, function() setToggle(g, false) end)
		end)
		return
	end
	onTrigger(p, function() setToggle(g, not togOn[g]) end)
end
-- screens that are on: slow colourful "picture"
task.spawn(function()
	local t = 0
	while true do
		task.wait(0.15)
		t += 0.15
		for s in screens do
			if s.Parent then
				s.Material = Enum.Material.Neon
				local h = (t * 0.05 + (s.Position.X % 7) / 7) % 1
				s.Color = Color3.fromHSV(h, 0.55, 0.55 + 0.25 * math.sin(t * 1.7 + s.Position.Z))
			else screens[s] = nil end
		end
	end
end)

---------------------------------------------------------------- seats: "Sit" prompt (touching a seat does nothing)
local function setupSeat(s)
	if not s:IsA("Seat") or s:FindFirstChildOfClass("ProximityPrompt") then return end
	s.CanTouch = false
	local p = prompt(s, s:GetAttribute("Label") or "Sit", "", 6)
	p.HoldDuration = 0
	onTrigger(p, function(player)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and not s.Occupant and hum.SeatPart == nil then s:Sit(hum) end
	end)
	s:GetPropertyChangedSignal("Occupant"):Connect(function() p.Enabled = s.Occupant == nil end)
end

---------------------------------------------------------------- turntables and car lifts
local spinning = {}
local function setupTurntable(m) spinning[m] = true end
task.spawn(function()
	while true do
		local dt = task.wait(0.1)
		for m in spinning do
			if m.Parent then m:PivotTo(m:GetPivot() * CFrame.Angles(0, math.rad(9) * dt, 0)) else spinning[m] = nil end
		end
	end
end)
local function setupLift(m)
	if m:GetAttribute("Ready") then return end
	m:SetAttribute("Ready", true)
	local rise = m:GetAttribute("Rise") or 12
	local low = m:GetPivot()
	local high = low + V(0, rise, 0)
	local up = false
	local val = Instance.new("CFrameValue"); val.Value = low
	val.Changed:Connect(function(c) m:PivotTo(c) end)
	local p1 = prompt(anchorAt(low + V(0, 4, 0), "LiftPrompt"), "Raise car", "car lift", 14)
	local p2 = prompt(anchorAt(high + V(0, 4, 0), "LiftPrompt"), "Call car up", "car lift", 14)
	local busy = false
	local function go()
		if busy then return end
		busy = true
		up = not up
		local tw = TS:Create(val, TweenInfo.new(5, Enum.EasingStyle.Sine), { Value = up and high or low })
		tw:Play(); tw.Completed:Wait()
		p1.ActionText = up and "Lower car" or "Raise car"
		p2.ActionText = up and "Send car down" or "Call car up"
		busy = false
	end
	onTrigger(p1, go); onTrigger(p2, go)
end

---------------------------------------------------------------- funicular (round 45): one car on an inclined track between two
-- stations. Model tagged HC_Funicular with attributes Bottom / Top (CFrames of the car's pivot at each station) and a
-- child model FunicularCar. Anyone standing in the car rides with it (their root is held to the car while it moves).
local function setupFunicular(m)
	if m:GetAttribute("Ready") then return end
	local car = m:FindFirstChild("FunicularCar")
	local A, B = m:GetAttribute("Bottom"), m:GetAttribute("Top")
	if not car or typeof(A) ~= "CFrame" or typeof(B) ~= "CFrame" then return end
	m:SetAttribute("Ready", true)
	car:PivotTo(A)
	local atTop = false
	local busy = false
	local val = Instance.new("CFrameValue"); val.Value = A
	local inCar = anchorAt(A * CFrame.new(0, 4, 0), "FunicularPrompt")
	local pCar = prompt(inCar, "Ride up", "funicular", 12)
	local pBot = prompt(anchorAt(A * CFrame.new(0, 4, -10), "FunicularCall"), "Call the car", "funicular", 10)
	local pTop = prompt(anchorAt(B * CFrame.new(0, 4, 10), "FunicularCall"), "Call the car", "funicular", 10)
	local riders = {}
	val.Changed:Connect(function(c)
		car:PivotTo(c)
		inCar.CFrame = c * CFrame.new(0, 4, 0)
		for hrp, off in pairs(riders) do if hrp.Parent then hrp.CFrame = c * off end end
	end)
	local function go(wantTop)
		if busy or wantTop == atTop then return end
		busy = true
		local from = atTop and B or A
		local to = atTop and A or B
		-- who is in the car: inside its box
		local cf, size = car:GetBoundingBox()
		for _, pl in ipairs(Players:GetPlayers()) do
			local ch = pl.Character
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
			if hrp then
				local l = cf:PointToObjectSpace(hrp.Position)
				if math.abs(l.X) < size.X / 2 + 1 and math.abs(l.Y) < size.Y / 2 + 3 and math.abs(l.Z) < size.Z / 2 + 1 then
					hrp.Anchored = true
					riders[hrp] = from:ToObjectSpace(hrp.CFrame)
				end
			end
		end
		local t = math.clamp((to.Position - from.Position).Magnitude / 9, 6, 20)
		val.Value = from
		local tw = TS:Create(val, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Value = to })
		tw:Play(); tw.Completed:Wait()
		for hrp in pairs(riders) do if hrp.Parent then hrp.Anchored = false end end
		riders = {}
		atTop = not atTop
		pCar.ActionText = atTop and "Ride down" or "Ride up"
		busy = false
	end
	onTrigger(pCar, function() go(not atTop) end)
	onTrigger(pBot, function() go(false) end)
	onTrigger(pTop, function() go(true) end)
end

---------------------------------------------------------------- hook everything up (also things added later)
local function watch(tag, fn)
	for _, x in CS:GetTagged(tag) do task.spawn(fn, x) end
	CS:GetInstanceAddedSignal(tag):Connect(fn)
end
watch("HC_Door", setupDoor)
watch("HC_Switch", setupSwitch)
watch("HC_Toggle", setupToggle)
watch("HC_Seat", setupSeat)
watch("HC_Turntable", setupTurntable)
watch("HC_Lift", setupLift)
watch("HC_Funicular", setupFunicular)
