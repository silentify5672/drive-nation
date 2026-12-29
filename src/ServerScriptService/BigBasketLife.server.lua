-- BigBasketLife (29 Nov 2026): the moving bits of the Big Basket Centre (built by ServerStorage.DevTools.BigBasketBuilder).
--   BBEscalator  escalator steps carry you up / down (anchored conveyor)
--   BBLift       lift buttons: Press E, doors close, ding, you arrive on that floor
--   BBTap        sink taps: water runs for a few seconds
--   BBDryer      hand dryers: whirr
--   BBCubicle    toilet cubicle doors: open / close; the Lock inside locks it (light goes red, others see "Occupied")
--   BBFlush      flush buttons
--   StaffSpot    a member of staff stands here (Outfit / StaffName / Pose attributes)
-- Tills, shops, food counters, the fountain and the sliding doors are run by TownLife.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local V = Vector3.new
local SOUNDS = { Sink = 9113368896, Dryer = 106593526813937, Flush = 116759736098379, Ding = 18192219147 }
local remote = ReplicatedStorage:WaitForChild("TownLife", 30)

local function toast(player, icon, title, text)
	if remote then remote:FireClient(player, "Toast", { icon = icon, title = title, text = text }) end
end
local function play(part, key, vol, secs)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. SOUNDS[key]
	s.Volume = vol or 0.5
	s.RollOffMinDistance = 4
	s.RollOffMaxDistance = 40
	s.Parent = part
	s:Play()
	Debris:AddItem(s, secs or 8)
	return s
end
local function prompt(part, action, object, dist, los)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object or ""
	p.MaxActivationDistance = dist or 6
	p.RequiresLineOfSight = los == true
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.GamepadKeyCode = Enum.KeyCode.ButtonX
	p:SetAttribute("Mode", "Foot")
	p.Parent = part
	CollectionService:AddTag(p, "TownPrompt")
	return p
end
local function rootOf(player)
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end
local function onTag(tag, fn)
	for _, p in CollectionService:GetTagged(tag) do task.spawn(fn, p) end
	CollectionService:GetInstanceAddedSignal(tag):Connect(fn)
end

---------------------------------------------------------------- escalators
onTag("BBEscalator", function(steps)
	steps.AssemblyLinearVelocity = steps.CFrame.LookVector * 6 * (steps:GetAttribute("EscDir") or 1)
end)

---------------------------------------------------------------- lift
local liftBusy = {}
onTag("BBLift", function(btn)
	local from, to = btn:GetAttribute("From"), btn:GetAttribute("To")
	local pr = prompt(btn, "Go to floor " .. to, "Lift", 5)
	pr.Triggered:Connect(function(player)
		local r = rootOf(player)
		if not r or liftBusy[player] then return end
		if (r.Position - btn.Position).Magnitude > 9 then return end
		liftBusy[player] = true
		play(btn, "Ding", 0.5, 4)
		task.wait(1.4)
		r = rootOf(player)
		if r and (r.Position - btn.Position).Magnitude < 9 then
			r.CFrame = r.CFrame + V(0, (to - from) * 16, 0)
			r.AssemblyLinearVelocity = Vector3.zero
			task.delay(0.2, function() play(btn, "Ding", 0.3, 4) end)
		end
		task.wait(0.5)
		liftBusy[player] = nil
	end)
end)

---------------------------------------------------------------- taps and dryers
onTag("BBTap", function(tap)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Water"
	pe.Enabled = false
	pe.Rate = 60
	pe.Lifetime = NumberRange.new(0.25, 0.35)
	pe.Speed = NumberRange.new(0.5)
	pe.Acceleration = V(0, -40, 0)
	pe.EmissionDirection = Enum.NormalId.Bottom
	pe.Size = NumberSequence.new(0.12)
	pe.Transparency = NumberSequence.new(0.3)
	pe.Color = ColorSequence.new(Color3.fromRGB(180, 220, 255))
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.LightEmission = 0.3
	pe.Parent = tap
	local busy = false
	local pr = prompt(tap, "Wash hands", "Sink", 5)
	pr.Triggered:Connect(function()
		if busy then return end
		busy = true
		pe.Enabled = true
		play(tap, "Sink", 0.4, 6)
		task.wait(3.5)
		pe.Enabled = false
		busy = false
	end)
end)
onTag("BBDryer", function(d)
	local busy = false
	local pr = prompt(d, "Dry hands", "Hand dryer", 5)
	pr.Triggered:Connect(function()
		if busy then return end
		busy = true
		play(d, "Dryer", 0.5, 6)
		task.wait(4)
		busy = false
	end)
end)
onTag("BBFlush", function(f)
	local busy = false
	local pr = prompt(f, "Flush", "Toilet", 5)
	pr.Triggered:Connect(function()
		if busy then return end
		busy = true
		play(f, "Flush", 0.5, 8)
		task.wait(4)
		busy = false
	end)
end)

---------------------------------------------------------------- toilet cubicles
local GREEN, RED = Color3.fromRGB(80, 200, 90), Color3.fromRGB(230, 60, 50)
local cubicles = {}
local function setDoor(c, open)
	c.open = open
	local goal = open and c.openCF or c.closedCF
	TweenService:Create(c.door, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { CFrame = goal }):Play()
	c.doorPrompt.ActionText = open and "Close door" or "Open door"
end
local function setLock(c, player)
	c.locked = player
	if c.light then c.light.Color = player and RED or GREEN end
	c.lockPrompt.ActionText = player and "Unlock" or "Lock"
	c.doorPrompt.ObjectText = player and "Occupied" or "Toilet"
end
onTag("BBCubicle", function(door)
	local m = door.Parent
	local c = { door = door, closedCF = door.CFrame, open = false, locked = nil, model = m }
	local slide = door:GetAttribute("Slide")
	if slide then
		c.openCF = door.CFrame + slide
	else
		local hinge = door:GetAttribute("Hinge")
		local ang = math.rad(door:GetAttribute("OpenAngle") or -90)
		local h = CFrame.new(hinge)
		c.openCF = h * CFrame.Angles(0, ang, 0) * (h:Inverse() * door.CFrame)
	end
	c.light = m:FindFirstChild("LockLight")
	c.lock = m:FindFirstChild("Lock")
	c.doorPrompt = prompt(door, "Open door", "Toilet", 6)
	c.doorPrompt.Triggered:Connect(function(player)
		if c.locked and c.locked ~= player then
			toast(player, "🚻", "Occupied", "Someone's in there! Try another one.")
			return
		end
		if c.locked == player then setLock(c, nil) end
		setDoor(c, not c.open)
	end)
	if c.lock then
		c.lockPrompt = prompt(c.lock, "Lock", "Door lock", 4, true)
		c.lockPrompt.Triggered:Connect(function(player)
			if c.locked == player then
				setLock(c, nil)
			elseif not c.locked then
				if c.open then setDoor(c, false) end
				setLock(c, player)
			end
		end)
	end
	c.centre = m:GetAttribute("Centre")
	if door:GetAttribute("StartOpen") then
		-- vacant cubicles rest open so you can just walk in
		c.restOpen = true
		door.CFrame = c.openCF
		c.open = true
		c.doorPrompt.ActionText = "Close door"
	end
	table.insert(cubicles, c)
end)
---------------------------------------------------------------- plain hinged doors (stockroom, cleaner's cupboard): Press E, close again after 10 s
onTag("BBDoor", function(door)
	local closed = door.CFrame
	local h = CFrame.new(door:GetAttribute("Hinge"))
	local opened = h * CFrame.Angles(0, math.rad(door:GetAttribute("OpenAngle") or 90), 0) * (h:Inverse() * closed)
	local isOpen, stamp = false, 0
	local pr = prompt(door, "Open door", "Door", 7)
	local function set(o)
		isOpen = o
		TweenService:Create(door, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { CFrame = o and opened or closed }):Play()
		pr.ActionText = o and "Close door" or "Open door"
	end
	pr.Triggered:Connect(function()
		set(not isOpen)
		stamp += 1
		local my = stamp
		if isOpen then task.delay(10, function() if stamp == my and isOpen then set(false) end end) end
	end)
end)

-- unlock when the person walks away or leaves the game; close doors left open after a while
task.spawn(function()
	while true do
		task.wait(2)
		for _, c in cubicles do
			if c.locked then
				local r = c.locked.Parent and rootOf(c.locked)
				if not r or (r.Position - c.lock.Position).Magnitude > 9 then setLock(c, nil) end
			end
			-- an empty cubicle swings back open after a few seconds
			if c.restOpen and not c.open and not c.locked and c.centre then
				local someone = false
				for _, pl in Players:GetPlayers() do
					local r = rootOf(pl)
					if r and (r.Position - c.centre).Magnitude < 4.5 then someone = true break end
				end
				if someone then c.emptyFor = 0 else c.emptyFor = (c.emptyFor or 0) + 2 end
				if c.emptyFor >= 6 then c.emptyFor = 0; setDoor(c, true) end
			end
		end
	end
end)

---------------------------------------------------------------- toilet seats: no sitting by bumping into them, Press E to sit
task.spawn(function()
	local sm = workspace.Town.OtherBuildings:WaitForChild("Supermarket", 30)
	local t = sm and sm:WaitForChild("Toilets", 30)
	if not t then return end
	for _, s in t:GetDescendants() do
		if s:IsA("Seat") then
			s.CanTouch = false
			local pr = prompt(s, "Sit down", "Toilet", 4)
			pr.Triggered:Connect(function(player)
				local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				if h and not s.Occupant then s:Sit(h) end
			end)
		end
	end
end)

---------------------------------------------------------------- staff
task.spawn(function()
	local ok, Outfits = pcall(require, game.ServerStorage:WaitForChild("PedestrianOutfits"))
	if not ok then warn("BigBasketLife: no outfits") return end
	local folder = workspace:WaitForChild("TownStaff", 30)
	if not folder then return end
	local sm = workspace.Town.OtherBuildings:WaitForChild("Supermarket", 30)
	if not sm then return end
	for _, s in sm:GetDescendants() do
		if s.Name == "StaffSpot" and s:IsA("BasePart") then
			local ok2, m = pcall(Outfits.build, folder, s.CFrame, "street", s:GetAttribute("Outfit") or "Cashier")
			if ok2 and m then
				m.Name = s:GetAttribute("StaffName") or "Staff"
				if s:GetAttribute("Pose") then m:SetAttribute("Pose", s:GetAttribute("Pose")) end
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(p) liftBusy[p] = nil end)
print("BigBasketLife: ready")
