-- PassengerServer: getting into cars and passengers (creator, 2026-11-11).
-- (round 49, creator 17 Nov: door locking removed completely. Anyone can always ride as a passenger, but only
--  the owner of a player car can ever sit in its driver's seat.)
--   * DRIVE: press F (or tap the "Drive" button on a phone) next to a car to get in as the driver. The driver's seat
--     can't be sat in by bumping into it any more, and the button is hidden while you're sitting in a car.
--   * RIDE: walk into a car from any side and you get in as a passenger (nearest free passenger seat).
--     Jump to get out. Not while the car is moving, and not straight after getting out (2.5 s).
--   * Detailed cars (with an Interior) also get 2 rear seats on the back bench (4 seats in total).
--   * A player's car (attribute OwnerUserId) can only be driven by its owner. Others get a passenger seat.
--   * Driving with passengers fires ServerStorage.PassengerRide (driver, passengers, seats) for badges.
-- Not for AI cars or driving-test cars.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local carEvent = ReplicatedStorage:WaitForChild("CarSystem"):WaitForChild("CarEvent")
local rideEv = game.ServerStorage:FindFirstChild("PassengerRide") or Instance.new("BindableEvent")
rideEv.Name = "PassengerRide"
rideEv.Parent = game.ServerStorage

-- may this player sit in this car's driver's seat?
local function mayDrive(car, player)
	local owner = car:GetAttribute("OwnerUserId")
	return owner == nil or (player ~= nil and player.UserId == owner)
end

local function tell(player, text)
	if player then carEvent:FireClient(player, "Message", text) end
end

local function seatsOf(car)
	local list = {}
	for _, s in car:GetChildren() do
		if s:IsA("Seat") and not s:IsA("VehicleSeat") then table.insert(list, s) end
	end
	return list
end

-- rear seats on the back bench of detailed cars
local function addRearSeats(car)
	local inner = car:FindFirstChild("Interior")
	local ch = car:FindFirstChild("Chassis")
	local front = car:FindFirstChild("PassengerSeat")
	if not (inner and ch and front) or car:FindFirstChild("RearSeatLeft") then return end
	local cushion = inner:FindFirstChild("RearCushion", true)
	if not cushion then return end
	local base = ch.CFrame
	local c = base:PointToObjectSpace(cushion.Position)
	local top = c.Y + cushion.Size.Y / 2
	-- head room: a seated character's head top is ~3.7 above the seat
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	local body = car:FindFirstChild("Body")
	rp.FilterDescendantsInstances = { body or car }
	local hit = workspace:Raycast(base:PointToWorldSpace(Vector3.new(1.3, top + 0.5, c.Z)), base.UpVector * 8, rp)
	local roof = hit and base:PointToObjectSpace(hit.Position).Y or (top + 4)
	-- (25 Nov) never more than 0.6 below the cushion: SeatFit now makes a tall avatar smaller instead of sinking
	-- them into the floor
	local y = math.max(top - 0.9, math.min(top - 0.3, roof - 0.15 - 3.95))
	-- (25 Nov) how far apart: from the cabin's own width at shoulder height, so arms and shoulders stay inside the
	-- doors of narrow cars (it used to be 1.4 either side on every car)
	local function inner(sign)
		local best = 2.6
		for _, dy in { 1.6, 2.2 } do
			local from = base:PointToWorldSpace(Vector3.new(0, y + dy, c.Z))
			local h = workspace:Raycast(from, base.RightVector * sign * 6, rp)
			if h then best = math.min(best, math.abs(base:PointToObjectSpace(h.Position).X)) end
		end
		return best
	end
	local xL = -math.clamp(inner(-1) - 1.15, 0.85, 1.4)
	local xR = math.clamp(inner(1) - 1.15, 0.85, 1.4)
	local frontLocal = base:ToObjectSpace(front.CFrame)
	for _, e in { { "RearSeatLeft", xL }, { "RearSeatRight", xR } } do
		local s = front:Clone()
		s:ClearAllChildren()
		s.Name = e[1]
		s.Anchored = false
		-- seats never collide: on shorter cars the back seats sit right next to the rear wheels, and a solid seat
		-- pushed the wheels up off the road (the back of the car dragged on the ground)
		s.CanCollide, s.CanTouch, s.Massless = false, false, true
		s.CFrame = base * CFrame.new(e[2], y, c.Z + 0.1) * (frontLocal - frontLocal.Position)
		s.Parent = car
		local w = Instance.new("WeldConstraint"); w.Part0 = ch; w.Part1 = s; w.Parent = s
	end
end

local cars = {} -- [car] = { lockedBy = name or nil, emptySince }

-- take someone out of a seat (the seat weld is what holds them; the player's own computer controls Sit)
local leaveSeat = ReplicatedStorage:FindFirstChild("LeaveSeat") or Instance.new("RemoteEvent")
leaveSeat.Name = "LeaveSeat"
leaveSeat.Parent = ReplicatedStorage
local function kickOut(seat, hum, text)
	local p = Players:GetPlayerFromCharacter(hum.Parent)
	if p then
		-- the player's own computer controls their character: ask it to jump out
		leaveSeat:FireClient(p)
		tell(p, text or "Only the owner can drive this car.")
	else
		local w = seat:FindFirstChild("SeatWeld")
		if w then w:Destroy() end
		hum.Sit = false
	end
end

local cooldown = {} -- [player] = os.clock() until which bumping into a car does nothing

local function applyLock(car)
	local ds = car:FindFirstChild("DriverSeat")
	if ds then
		-- nobody sits in the driver's seat by bumping into it; only the Drive button (F) puts you there
		if ds.Occupant == nil then ds.Disabled = true end -- (never change it under someone sitting there)
		local p = ds:FindFirstChild("DrivePrompt")
		if p then p.Enabled = ds.Occupant == nil end
	end
	for _, s in seatsOf(car) do
		if s.Occupant == nil then s.Disabled = true end -- passengers get in by walking into the car (see the loop below)
		local old = s:FindFirstChild("RidePrompt"); if old then old:Destroy() end
	end
end

local function freeSeat(car, near)
	local best, bd
	for _, s in seatsOf(car) do
		if s.Occupant == nil then
			local d = (s.Position - near).Magnitude
			if not bd or d < bd then best, bd = s, d end
		end
	end
	return best
end

local function setup(car)
	if cars[car] or car:GetAttribute("AITraffic") or not car:IsDescendantOf(workspace) then return end
	if car:GetAttribute("InTest") or car:FindFirstAncestor("TestCars") then return end
	cars[car] = {}
	addRearSeats(car)
	for _, n in { "DriverSeat", "PassengerSeat" } do
		local seat = car:FindFirstChild(n)
		if seat and car:GetAttribute("BodyStyle") == "Model" then seat.CanCollide = false end
	end
	local ds = car:FindFirstChild("DriverSeat")
	if ds then
		local old = ds:FindFirstChild("UnlockPrompt"); if old then old:Destroy() end
		local p = Instance.new("ProximityPrompt")
		p.Name = "DrivePrompt"
		p.ActionText = "Drive"
		p.ObjectText = car:GetAttribute("DisplayName") or "Car"
		p.KeyboardKeyCode = Enum.KeyCode.F
		p.GamepadKeyCode = Enum.KeyCode.ButtonY
		p.HoldDuration = 0
		p.MaxActivationDistance = 9
		p.RequiresLineOfSight = false
		p.Parent = ds
		p.Triggered:Connect(function(player)
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 or hum.SeatPart or ds.Occupant then return end
			if not mayDrive(car, player) then
				-- someone else's car: ride along instead
				local seat = freeSeat(car, hum.Parent:GetPivot().Position)
				if seat and car.PrimaryPart and car.PrimaryPart.AssemblyLinearVelocity.Magnitude < 3 then
					seat:Sit(hum)
					tell(player, "Not your car. You're a passenger.")
				else
					tell(player, "Only the owner can drive this car.")
				end
				return
			end
			ds:Sit(hum)
		end)
		ds:GetPropertyChangedSignal("Occupant"):Connect(function()
			local hum = ds.Occupant
			local pl = hum and Players:GetPlayerFromCharacter(hum.Parent)
			if hum and pl and not mayDrive(car, pl) then
				task.defer(kickOut, ds, hum)
			end
			applyLock(car)
		end)
	end
	applyLock(car)
end

for _, c in CollectionService:GetTagged("Car") do task.spawn(setup, c) end
CollectionService:GetInstanceAddedSignal("Car"):Connect(function(c) task.defer(setup, c) end)
CollectionService:GetInstanceRemovedSignal("Car"):Connect(function(c) cars[c] = nil end)

-- after getting out of any seat, bumping does nothing for a moment (or you'd be sat straight back in)
local function hookChar(player, char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	cooldown[player] = os.clock() + 3
	hum:GetPropertyChangedSignal("SeatPart"):Connect(function()
		if hum.SeatPart == nil then cooldown[player] = os.clock() + 2.5 end
	end)
end
local function onPlayer(player)
	player.CharacterAdded:Connect(function(c) hookChar(player, c) end)
	if player.Character then task.spawn(hookChar, player, player.Character) end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do task.spawn(onPlayer, p) end
Players.PlayerRemoving:Connect(function(p) cooldown[p] = nil end)

-- bumping into a car = get in as a passenger
task.spawn(function()
	while true do
		task.wait(0.15)
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not (hum and root) or hum.Health <= 0 or hum.SeatPart or (cooldown[player] and now < cooldown[player]) then continue end
			for car in cars do
				local ch = car.PrimaryPart
				if not (ch and car.Parent) then continue end
				local rel = root.Position - ch.Position
				if rel.Magnitude > 12 then continue end
				-- inside the car's footprint grown by a little (= touching the body)
				local l = ch.CFrame:PointToObjectSpace(root.Position)
				local cf, size = car:GetBoundingBox()
				local lb = cf:PointToObjectSpace(root.Position)
				if math.abs(lb.X) < size.X / 2 + 0.9 and math.abs(lb.Z) < size.Z / 2 + 0.9 and math.abs(l.Y) < 6 then
					if ch.AssemblyLinearVelocity.Magnitude > 3 then break end
					local seat = freeSeat(car, root.Position)
					if seat then
						cooldown[player] = now + 1
						seat:Sit(hum)
					end
					break
				end
			end
		end
	end
end)

-- passenger rides for badges
task.spawn(function()
	while true do
		task.wait(2)
		for car, st in cars do
			if not car.Parent then cars[car] = nil continue end
			local ds = car:FindFirstChild("DriverSeat")
			local riders, seats = 0, 1
			local anyone = ds and ds.Occupant ~= nil
			for _, s in seatsOf(car) do
				seats += 1
				local hum = s.Occupant
				if hum then
					anyone = true
					if Players:GetPlayerFromCharacter(hum.Parent) then riders += 1 end
				end
			end
			local driver = ds and ds.Occupant and Players:GetPlayerFromCharacter(ds.Occupant.Parent)
			local root = car.PrimaryPart
			if driver and riders > 0 and root and root.AssemblyLinearVelocity.Magnitude > 10 then
				rideEv:Fire(driver, riders, seats)
			end
		end
	end
end)
