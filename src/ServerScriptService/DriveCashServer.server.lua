-- DriveCashServer (round 50): you earn cash just by driving (creator 2026-11-17).
--   $40 per km x class factor (C1 x1, C2 x1.5, C3 x2.5, C4 x4)   (CarSystem.Economy)
--   Long-drive bonus: +10% every 2 km of non-stop driving, up to x2 after 20 km.
--   A crash, hitting someone, or 20 s stopped / off the road puts the bonus back to x1.
--   Only counts above walking pace and on a road (no AFK circles on the grass).
--   Player attributes for the screen (ProgressClient): DriveTrip ($ this drive), DriveBonus (x1.0 - x2.0).
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local E = require(game.ReplicatedStorage.CarSystem.Economy)
local Catalogue = require(game.ReplicatedStorage.CarSystem.CarCatalogue)
local P = require(ServerStorage:WaitForChild("Progression"))

local STUDS_PER_KM = 3600 -- same as the speedometer / LeaderboardServer
local PAY_EVERY = 5       -- seconds between payouts (the screen still counts up every second)
local GOOD = { [Enum.Material.Asphalt] = true, [Enum.Material.Concrete] = true, [Enum.Material.Pavement] = true,
	[Enum.Material.Cobblestone] = true, [Enum.Material.Slate] = true, [Enum.Material.Basalt] = true }
local ROAD_FOLDERS = { workspace:WaitForChild("Roads") }
for _, n in { "Highcrest", "Town" } do
	local f = workspace:FindFirstChild(n)
	if f then table.insert(ROAD_FOLDERS, f) end
end

local function flat(v) return Vector3.new(v.X, 0, v.Z) end

local function drivenCar(player)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if not (seat and seat:IsA("VehicleSeat") and seat.Name == "DriverSeat") then return nil end
	local car = seat.Parent
	if not (car and CollectionService:HasTag(car, "Car")) then return nil end
	if car:GetAttribute("InTest") or car:GetAttribute("TestDrive") then return nil end
	return car
end

local function classOf(car)
	local c = car:GetAttribute("LicenceClass")
	if E.CLASS_FACTOR[c] then return c end
	local info = Catalogue.ById[car:GetAttribute("ModelId") or car:GetAttribute("PlayerCarId") or car.Name]
	return info and E.CLASS_FACTOR[info.class] and info.class or "C1"
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local function onRoad(car, pos)
	local ignore = { car }
	for _, p in Players:GetPlayers() do if p.Character then table.insert(ignore, p.Character) end end
	rayParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -16, 0), rayParams)
	if not hit or hit.Instance == workspace.Terrain then return false end
	if GOOD[hit.Material] then return true end
	for _, f in ROAD_FOLDERS do
		if f ~= workspace.Town and hit.Instance:IsDescendantOf(f) then return true end
	end
	return false
end

local state = {} -- [player] = { car, lastPos, streakStuds, idle, pending, trip, paidAt }

local function resetBonus(player, st)
	st.streakStuds = 0
	player:SetAttribute("DriveBonus", 1)
end

local function payOut(player, st)
	if st.pending >= 1 then
		local whole = math.floor(st.pending)
		st.pending -= whole
		local got = P.reward(player, { cash = whole, reason = "Driving", quiet = true })
		st.paid += got
	end
	st.paidAt = os.clock()
end

-- crashes and hitting people end the long-drive bonus (DrivingRules fires this)
local drivingEvent = ServerStorage:WaitForChild("DrivingEvent", 30)
if drivingEvent then
	drivingEvent.Event:Connect(function(player, kind)
		local st = state[player]
		if st and (kind == "Crash" or kind == "Pedestrian") then resetBonus(player, st) end
	end)
end

Players.PlayerRemoving:Connect(function(player)
	local st = state[player]
	if st then payOut(player, st) end
	state[player] = nil
end)

while true do
	local dt = task.wait(1)
	for _, player in Players:GetPlayers() do
		local st = state[player]
		local car = drivenCar(player)
		if car and car.PrimaryPart then
			if not st or st.car ~= car then
				if st then payOut(player, st) end
				st = { car = car, streakStuds = 0, idle = 0, pending = 0, paid = 0, paidAt = os.clock() }
				state[player] = st
				player:SetAttribute("DriveTrip", 0)
				player:SetAttribute("DriveBonus", 1)
			end
			local root = car.PrimaryPart
			local pos = root.Position
			local speed = flat(root.AssemblyLinearVelocity).Magnitude
			local moved = st.lastPos and flat(pos - st.lastPos).Magnitude or 0
			st.lastPos = pos
			-- (27 Nov) fast cars still earn: the distance that counts is capped at 200 studs/s (it used to drop to
			-- nothing above 200, so a hypercar at full speed earned $0). A jump much bigger than the car's own top speed
			-- allows is a teleport / respawn and doesn't count.
			local top = math.max(200, (car:GetAttribute("MaxSpeed") or 200) * 1.3)
			if speed > top + 40 or moved > math.max(40, top * dt * 1.25 + 30) then
				moved = 0 -- teleported / respawned / speed hack: doesn't count
			else
				moved = math.min(moved, 200 * dt)
			end
			if speed >= E.MIN_SPEED and moved > 0 and onRoad(car, pos) then
				st.idle = 0
				local km = moved / STUDS_PER_KM
				local bonus = E.bonusFor(st.streakStuds / STUDS_PER_KM)
				st.pending += km * E.DRIVE_PER_KM * E.CLASS_FACTOR[classOf(car)] * bonus
				st.streakStuds += moved
				local nb = math.floor(E.bonusFor(st.streakStuds / STUDS_PER_KM) * 10 + 0.5) / 10
				if player:GetAttribute("DriveBonus") ~= nb then player:SetAttribute("DriveBonus", nb) end
			else
				st.idle += dt
				if st.idle >= E.STOP_RESET and st.streakStuds > 0 then resetBonus(player, st) end
			end
			if os.clock() - st.paidAt >= PAY_EVERY then payOut(player, st) end
			local passMult = player:GetAttribute("Pass_DoubleCash") == true and 2 or 1
			local show = math.floor(st.paid + st.pending * passMult)
			if player:GetAttribute("DriveTrip") ~= show then player:SetAttribute("DriveTrip", show) end
		elseif st then
			-- out of the car: pay what's owed; the bonus survives a short stop
			if st.pending >= 1 then payOut(player, st) end
			st.idle += dt
			st.lastPos = nil
			if st.idle >= E.STOP_RESET then
				payOut(player, st)
				state[player] = nil
				player:SetAttribute("DriveBonus", 1)
			end
		end
	end
end
