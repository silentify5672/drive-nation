-- CarWashServer: runs the FuelUp drive-through car wash.
-- Drive in from the east end, stop on the red line, and the wash starts by itself.
-- The server holds the car still, works the barrier, lights and message board.
-- The moving gantry, brushes, water and camera are animated on each player's computer (CarWashClient).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local wash = workspace:WaitForChild("Town"):WaitForChild("OtherBuildings"):WaitForChild("CarWash")
local bay = wash:WaitForChild("BayCentre")
local board = wash:WaitForChild("Board"):FindFirstChildWhichIsA("SurfaceGui"):FindFirstChild("BoardText")
local lampRed, lampGreen = wash:WaitForChild("LampRed"), wash:WaitForChild("LampGreen")
local boom = wash:WaitForChild("Boom")

local DURATION = wash:GetAttribute("Duration") or 18

-- message to the washed car's driver (shown by CarWashClient)
local washEvent = ReplicatedStorage:FindFirstChild("CarWashEvent")
if not washEvent then
	washEvent = Instance.new("RemoteEvent")
	washEvent.Name = "CarWashEvent"
	washEvent.Parent = ReplicatedStorage
end

------------------------------------------------ lights, board, barrier
local function setLights(go)
	lampGreen.Material = go and Enum.Material.Neon or Enum.Material.SmoothPlastic
	lampGreen.Color = go and Color3.fromRGB(40, 255, 110) or Color3.fromRGB(20, 70, 35)
	lampRed.Material = go and Enum.Material.SmoothPlastic or Enum.Material.Neon
	lampRed.Color = go and Color3.fromRGB(90, 20, 20) or Color3.fromRGB(255, 40, 40)
end

local lastBoard
local function setBoard(msg, color)
	if not board or lastBoard == msg then return end
	lastBoard = msg
	board.Text = msg
	board.TextColor3 = color or Color3.fromRGB(80, 230, 120)
end

local hinge = boom:GetAttribute("HingeCF")
local boomAngle = -90 -- -90 = raised, 0 = down across the entrance
local boomBusy = false
local function setBoomAngle(a)
	boomAngle = a
	for _, seg in boom:GetChildren() do
		if seg:IsA("BasePart") then
			seg.CFrame = hinge * CFrame.Angles(math.rad(a), 0, 0) * CFrame.new(0, 0, seg:GetAttribute("Along"))
		end
	end
end
local function moveBoom(target)
	task.spawn(function()
		while boomBusy do task.wait() end
		boomBusy = true
		local from = boomAngle
		local steps = 20
		for i = 1, steps do
			local u = i / steps
			u = u * u * (3 - 2 * u)
			setBoomAngle(from + (target - from) * u)
			task.wait(0.04)
		end
		boomBusy = false
	end)
end

------------------------------------------------ finding cars
local function driverOf(car)
	local seat = car:FindFirstChild("DriverSeat")
	local hum = seat and seat.Occupant
	return hum and Players:GetPlayerFromCharacter(hum.Parent), seat
end

-- position of a car relative to the wash bay: along > 0 means it still has to drive forward
local function relative(car)
	local chassis = car.PrimaryPart
	if not chassis then return nil end
	local p = bay.CFrame:PointToObjectSpace(chassis.Position)
	return -p.Z, p.X, chassis -- (forward distance still to go, sideways offset, chassis)
end

local function carsInTunnel()
	local list = {}
	for _, car in workspace:WaitForChild("Cars"):GetChildren() do
		if car:IsA("Model") and car.PrimaryPart then
			local along, side = relative(car)
			if along and math.abs(side) < 7 and along > -20 and along < 22 then table.insert(list, car) end
		end
	end
	return list
end

------------------------------------------------ the wash itself
local state = "Idle"
local function setState(s)
	state = s
	wash:SetAttribute("State", s)
end

local function runWash(car, chassis)
	setState("Washing")
	local driver = driverOf(car)
	wash:SetAttribute("CarName", car.Name)
	wash:SetAttribute("StartTime", workspace:GetServerTimeNow())
	setLights(false)
	moveBoom(0)

	-- line the car up neatly on the bay and hold it still
	local look = chassis.CFrame.LookVector
	local dirX = (look.X <= 0) and -1 or 1 -- keep whichever way it is facing
	local pos = Vector3.new(bay.Position.X, chassis.Position.Y, bay.Position.Z)
	for _, p in car:GetDescendants() do
		if p:IsA("BasePart") then p.AssemblyLinearVelocity = Vector3.zero; p.AssemblyAngularVelocity = Vector3.zero end
	end
	car:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(dirX, 0, 0)))
	chassis.Anchored = true
	if driver then washEvent:FireClient(driver, "Start", car) end

	local phases = {
		{ 0, "PRE-SOAK" }, { 3.6, "FOAM" }, { 7.2, "BRUSHES" }, { 10.8, "RINSE" }, { 14.4, "DRYING" },
	}
	local t0 = os.clock()
	while os.clock() - t0 < DURATION do
		local t = os.clock() - t0
		local name = phases[1][2]
		for _, ph in phases do if t >= ph[1] then name = ph[2] end end
		setBoard("WASHING: " .. name, Color3.fromRGB(110, 190, 255))
		task.wait(0.2)
	end

	-- done: let the car go
	if car.Parent and chassis.Parent then
		chassis.Anchored = false
		local d = driverOf(car)
		if d then pcall(function() chassis:SetNetworkOwner(d) end) end
		car:SetAttribute("LastWashed", os.time())
		-- sparkles!
		local sp = Instance.new("ParticleEmitter")
		sp.Name = "WashSparkles"
		sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sp.Rate = 25; sp.Lifetime = NumberRange.new(0.8, 1.4); sp.Speed = NumberRange.new(2, 4)
		sp.Size = NumberSequence.new(0.6, 0); sp.LightEmission = 1
		sp.Acceleration = Vector3.new(0, 5, 0); sp.SpreadAngle = Vector2.new(60, 60)
		sp.EmissionDirection = Enum.NormalId.Top
		sp.Parent = chassis
		task.delay(8, function() sp.Enabled = false task.wait(2) sp:Destroy() end)
		if d then
			washEvent:FireClient(d, "Done", car)
			local te = game.ServerStorage:FindFirstChild("TownEvent")
			if te then te:Fire(d, "Wash", "CarWash") end
		end
	end
	setState("Done")
	wash:SetAttribute("DoneTime", workspace:GetServerTimeNow())
	setBoard("DRIVE OUT  -  THANK YOU!", Color3.fromRGB(80, 230, 120))

	-- wait for the car to leave (or give up after 25 seconds), then open for the next car
	local t1 = os.clock()
	while os.clock() - t1 < 25 do
		local along = car.Parent and relative(car)
		if not along or along > 14 or along < -20 then break end
		task.wait(0.25)
	end
	wash:SetAttribute("CarName", "")
	setState("Idle")
	setLights(true)
	moveBoom(-90)
end

------------------------------------------------ main loop: watch for a car stopping on the bay
setLights(true)
setBoomAngle(-90)
setState("Idle")
local stillSince = {}

while true do
	if state == "Idle" then
		local msg, col = "DRIVE IN SLOWLY", Color3.fromRGB(80, 230, 120)
		local started = false
		for _, car in carsInTunnel() do
			local driver = driverOf(car)
			local along, side, chassis = relative(car)
			if driver and along then
				local speed = chassis.AssemblyLinearVelocity.Magnitude
				local look = chassis.CFrame.LookVector
				local straight = math.abs(look.X) > 0.85
				if math.abs(along) <= 3.2 and math.abs(side) <= 3.2 and straight then
					if speed < 1.5 then
						stillSince[car] = stillSince[car] or os.clock()
						msg, col = "STOP  -  STARTING...", Color3.fromRGB(255, 70, 70)
						if os.clock() - stillSince[car] > 0.8 then
							stillSince = {}
							started = true
							runWash(car, chassis)
							break
						end
					else
						stillSince[car] = nil
						msg, col = "STOP", Color3.fromRGB(255, 70, 70)
					end
				elseif along > 3.2 then
					stillSince[car] = nil
					msg = (along > 10) and "DRIVE IN SLOWLY" or "FORWARD A LITTLE"
				elseif along < -3.2 and along > -10 then
					stillSince[car] = nil
					msg, col = "TOO FAR - BACK UP", Color3.fromRGB(255, 190, 60)
				elseif not straight then
					msg, col = "STRAIGHTEN UP", Color3.fromRGB(255, 190, 60)
				end
			end
		end
		if not started then setBoard(msg, col) end
	end
	task.wait(0.2)
end
