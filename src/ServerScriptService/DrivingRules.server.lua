-- DrivingRules: watches players driving freely (not on a driving test) for the clean-driving streak and jobs.
--   Mistakes: "Crash" (hit something hard), "RedLight" (drove through a red light), "Pedestrian" (hit a person).
--   Speeding does NOT count (creator, 2026-11-11).
--   Each mistake fires ServerStorage.DrivingEvent (BindableEvent): Fire(player, kind, car).
--   Streak: while you drive without a mistake, StreakKm (player attribute) grows; every clean km gives +10 XP and
--   +10% pay/XP on jobs (Progression.streakMultiplier, up to +50%). A mistake sets the streak back to 0.
--   BestStreakKm (saved) remembers your longest streak.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progression = require(game.ServerStorage:WaitForChild("Progression"))

local STUDS_PER_KM = 3600 -- same as the speedometer / leaderboards
local CHECK = 0.1

local drivingEvent = game.ServerStorage:FindFirstChild("DrivingEvent") or Instance.new("BindableEvent")
drivingEvent.Name = "DrivingEvent"
drivingEvent.Parent = game.ServerStorage

local roads = workspace:WaitForChild("Roads")
local function flat(v) return Vector3.new(v.X, 0, v.Z) end

---------------------------------------------------------------- stop lines with traffic lights (same as the driving test)
local lights = {}
task.defer(function()
	local signals = CollectionService:GetTagged("TrafficSignal")
	for _, p in roads:GetDescendants() do
		if p:IsA("BasePart") and p.Name:match("^StopLine_") then
			local travel = flat(p.CFrame.LookVector)
			if travel.Magnitude > 0.5 then
				travel = travel.Unit
				local group = math.abs(travel.Z) > 0.5 and "NS" or "EW"
				for _, s in signals do
					if s:IsDescendantOf(workspace) and s:GetAttribute("Group") == group and (s:GetPivot().Position - p.Position).Magnitude < 45 then
						table.insert(lights, { pos = p.Position, travel = travel, right = travel:Cross(Vector3.yAxis), half = p.Size.X / 2 + 1, signal = s })
						break
					end
				end
			end
		end
	end
end)

---------------------------------------------------------------- who is driving what
local state = {} -- [player] = { car, lastPos, lastSpeed, lineD = {}, cool = {}, km = 0 }

local function drivenCar(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if not (seat and seat:IsA("VehicleSeat") and seat.Name == "DriverSeat") then return nil end
	local car = seat.Parent
	if not (car and CollectionService:HasTag(car, "Car")) then return nil end
	return car
end

local function mistake(player, st, kind)
	if st.cool[kind] and os.clock() < st.cool[kind] then return end
	st.cool[kind] = os.clock() + (kind == "Crash" and 2 or 4)
	local had = player:GetAttribute("StreakKm") or 0
	player:SetAttribute("StreakKm", 0)
	st.km = 0
	drivingEvent:Fire(player, kind, st.car)
	local text = kind == "Crash" and "Crash!" or kind == "RedLight" and "Red light!" or "You hit someone!"
	Progression.notify:FireClient(player, "StreakLost", { kind = kind, text = text, had = had })
end

-- a player's car ran into a pedestrian (PedestrianServer)
do
	local hitEvent = game.ServerStorage:FindFirstChild("PedestrianHit") or Instance.new("BindableEvent")
	hitEvent.Name = "PedestrianHit"
	hitEvent.Parent = game.ServerStorage
	hitEvent.Event:Connect(function(carModel)
		for player, st in state do
			if st.car == carModel then mistake(player, st, "Pedestrian") end
		end
	end)
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < CHECK then return end
	local step = acc
	acc = 0
	for _, player in Players:GetPlayers() do
		local car = drivenCar(player)
		local st = state[player]
		if not car or car:GetAttribute("InTest") or not car.PrimaryPart then
			if st then st.car = nil end
			continue
		end
		if not st or st.car ~= car then
			st = st or { cool = {}, km = 0 }
			st.car, st.lastPos, st.lastSpeed, st.lineD = car, nil, nil, {}
			st.km = player:GetAttribute("StreakKm") or 0
			state[player] = st
		end
		local root = car.PrimaryPart
		local pos = root.Position
		local vel = root.AssemblyLinearVelocity
		local speed = flat(vel).Magnitude
		local look = flat(root.CFrame.LookVector)
		look = look.Magnitude > 0.1 and look.Unit or Vector3.zAxis
		if st.lastPos then
			local moved = flat(pos - st.lastPos).Magnitude
			if moved > 60 * step + 20 then
				-- teleported / reset: not driving
			else
				-- crash: the car lost a lot of speed in an instant (much more than the brakes can do)
				-- (25 Nov) landing a jump isn't a crash (StuntServer marks cars in the air / just landed)
				local landed = car:GetAttribute("LandedAt")
				local jumping = car:GetAttribute("Airborne") or (landed and os.clock() - landed < 0.8)
				if not jumping and st.lastSpeed and st.lastSpeed > 12 and (st.lastSpeed - speed) > math.max(11, st.lastSpeed * 0.45) then
					mistake(player, st, "Crash")
				end
				-- clean distance
				if speed > 3 then
					local before = math.floor(st.km)
					st.km += moved / STUDS_PER_KM
					player:SetAttribute("StreakKm", math.floor(st.km * 100) / 100)
					if math.floor(st.km) > before then
						-- another clean km
						Progression.reward(player, { friends = true, xp = 10, reason = "Clean driving km " .. math.floor(st.km), quiet = true })
						Progression.notify:FireClient(player, "StreakKm", { km = math.floor(st.km), mult = Progression.streakMultiplier(player) })
						if st.km > (player:GetAttribute("BestStreakKm") or 0) then player:SetAttribute("BestStreakKm", math.floor(st.km)) end
					end
				end
			end
		end
		-- red lights
		local front = pos + look * 6.6
		for i, line in lights do
			local rel = front - line.pos
			if math.abs(rel.X) < 60 and math.abs(rel.Z) < 60 and math.abs(rel.Y) < 8 then
				local d = rel:Dot(line.travel)
				local lat = math.abs(rel:Dot(line.right))
				local prev = st.lineD[i]
				if lat <= line.half and prev and prev < 1 and d >= 1 and vel:Dot(line.travel) > 0.5 then
					local s = line.signal:GetAttribute("State")
					if s == "Red" or s == "RedAmber" then mistake(player, st, "RedLight") end
				end
				st.lineD[i] = (lat <= line.half + 4) and d or nil
			else
				st.lineD[i] = nil
			end
		end
		st.lastPos, st.lastSpeed = pos, speed
	end
end)

Players.PlayerRemoving:Connect(function(p) state[p] = nil end)
