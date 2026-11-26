-- StuntServer (25 Nov, Rustvale plan "stunt score"): jumps in Rustvale (ReplicatedStorage.StuntZones).
-- Watches each driver's car 20 times a second. A jump = the car leaves the ground in the stunt zone for at least
-- 0.6 s and lands on its wheels. Then:
--   * a short card on the player's screen: "Nice jump!  2.1 s  ·  24 m" (StuntClient)
--   * a little cash + XP (Progression.reward), at most DAILY_CAP cash from jumps per day
--   * BestJump (metres, saved by PlayerDataServer) -> the "Biggest jump" leaderboard (LeaderboardServer)
-- 1 stud = 0.278 m (the speedometer shows 1 km/h for each stud per second).
-- Also sets the car attribute LandedAt (os.clock) so DrivingRules doesn't call a hard landing a crash.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Zones = require(ReplicatedStorage:WaitForChild("StuntZones"))
local Progression = require(game.ServerStorage:WaitForChild("Progression"))

local M_PER_STUD = 0.278
local MIN_AIR = 0.6
local DAILY_CAP = 2500
local CHECK = 0.05

local remote = ReplicatedStorage:FindFirstChild("StuntEvent") or Instance.new("RemoteEvent")
remote.Name = "StuntEvent"
remote.Parent = ReplicatedStorage

-- (26 Nov) stunt jumps to find: ReplicatedStorage.StuntSpots (Configurations: Title, Lip, Dir, Radius).
-- Taking off near one and landing on your wheels finds it once: a bonus, saved in StuntFound (",01,04,").
local SPOT_CASH, SPOT_XP, ALL_CASH = 300, 60, 2000
local spots = {}
do
	local f = ReplicatedStorage:FindFirstChild("StuntSpots")
	if f then
		for _, c in f:GetChildren() do
			if c:GetAttribute("Lip") then table.insert(spots, { id = c.Name, title = c:GetAttribute("Title") or "Jump", lip = c:GetAttribute("Lip"), r = c:GetAttribute("Radius") or 26 }) end
		end
	end
	table.sort(spots, function(a, b) return a.id < b.id end)
end
local function spotAt(pos)
	for _, s in spots do
		local d = pos - s.lip
		if Vector3.new(d.X, 0, d.Z).Magnitude < s.r and math.abs(d.Y) < 15 then return s end
	end
end
local function foundCount(str)
	local n = 0
	for _ in string.gmatch(str, ",%d+") do n += 1 end
	return n
end
local function findSpot(player, s)
	local str = player:GetAttribute("StuntFound") or ""
	if string.find(str, "," .. s.id .. ",", 1, true) then return end
	if str == "" then str = "," end
	str = str .. s.id .. ","
	player:SetAttribute("StuntFound", str)
	local n = foundCount(str)
	local all = n >= #spots
	Progression.reward(player, { cash = SPOT_CASH + (all and ALL_CASH or 0), xp = SPOT_XP, reason = "Stunt jump found", quiet = true })
	remote:FireClient(player, "Found", { id = s.id, title = s.title, n = n, total = #spots, cash = SPOT_CASH + (all and ALL_CASH or 0), all = all })
	local ev = game.ServerStorage:FindFirstChild("StuntSpotFound")
	if ev then ev:Fire(player, n, #spots) end
end

local state = {} -- [player] = { car, air, t0, from, maxH, landing = {t, pos, air, dist} }

local function drivenCar(player)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if not (seat and seat:IsA("VehicleSeat") and seat.Name == "DriverSeat") then return nil end
	local car = seat.Parent
	if not (car and CollectionService:HasTag(car, "Car")) then return nil end
	if car:GetAttribute("InTest") then return nil end
	return car
end

local function today() return os.time() // 86400 end

local function finishJump(player, st, car, air, dist, height, from)
	local metres = dist * M_PER_STUD
	local root = car.PrimaryPart
	-- landed on its wheels? (look again a moment later)
	task.wait(0.6)
	if not (root and root.Parent) then return end
	if root.CFrame.UpVector.Y < 0.55 then
		remote:FireClient(player, "Crash", { air = air })
		return
	end
	if st.spotHit then findSpot(player, st.spotHit) end
	local best = player:GetAttribute("BestJump") or 0
	local record = metres > best + 0.05
	if record then player:SetAttribute("BestJump", math.floor(metres * 10) / 10) end
	-- cash: bigger jumps pay more, small ones a little; a daily cap
	local day = today()
	if player:GetAttribute("StuntDay") ~= day then
		player:SetAttribute("StuntDay", day)
		player:SetAttribute("StuntCash", 0)
	end
	local paid = player:GetAttribute("StuntCash") or 0
	local want = math.floor(math.min(200, air * 25 + metres * 1.5))
	local cash = math.max(0, math.min(want, DAILY_CAP - paid))
	local xp = math.floor(math.min(25, 4 + air * 5))
	if cash > 0 then player:SetAttribute("StuntCash", paid + cash) end
	Progression.reward(player, { cash = cash, xp = xp, reason = "Jump", friends = true, quiet = true })
	remote:FireClient(player, "Jump", { air = air, m = metres, h = height * M_PER_STUD, cash = cash, xp = xp, record = record and best > 0, first = best == 0, capped = cash < want })
	local ev = game.ServerStorage:FindFirstChild("StuntJumped")
	if ev then ev:Fire(player, air, metres, from) end
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < CHECK then return end
	acc = 0
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local car = drivenCar(player)
		local st = state[player]
		if not car or not car.PrimaryPart then
			state[player] = nil
			continue
		end
		if not st or st.car ~= car then
			st = { car = car, air = false }
			state[player] = st
			st.rp = RaycastParams.new()
			st.rp.FilterType = Enum.RaycastFilterType.Exclude
		end
		local root = car.PrimaryPart
		local pos = root.Position
		st.rp.FilterDescendantsInstances = { car, player.Character }
		local hit = workspace:Raycast(pos, Vector3.new(0, -6.5, 0), st.rp)
		if not hit then
			-- also look along the car's own down (a car on its side / steep ramp)
			hit = workspace:Raycast(pos, root.CFrame.UpVector * -6.5, st.rp)
		end
		local ground = hit ~= nil
		if not ground and not st.air then
			st.air, st.t0, st.from, st.maxY = true, now, pos, pos.Y
			car:SetAttribute("Airborne", true)
			st.zone = Zones.inStunt(pos)
			st.speed = root.AssemblyLinearVelocity.Magnitude
			st.spot = st.zone and spotAt(pos) or nil
		elseif not ground and st.air then
			st.maxY = math.max(st.maxY, pos.Y)
		elseif ground and st.air then
			st.air = false
			local air = now - st.t0
			local dist = Vector3.new(pos.X - st.from.X, 0, pos.Z - st.from.Z).Magnitude
			car:SetAttribute("LandedAt", now)
			car:SetAttribute("Airborne", nil)
			local zone = st.zone or Zones.inStunt(pos)
			-- sanity: not a teleport / reset / fling
			local sane = air < 10 and dist < (st.speed or 0) * air * 1.25 + 30 and (st.speed or 0) < 450
			if zone and sane and air >= MIN_AIR and dist >= 8 then
				st.spotHit = st.spot
				task.spawn(finishJump, player, st, car, air, dist, st.maxY - math.min(st.from.Y, pos.Y), st.from)
			elseif st.spot and sane and air >= 0.15 then
				-- a small hop off a stunt ramp still finds it (if the car lands on its wheels)
				local s = st.spot
				task.spawn(function()
					task.wait(0.6)
					if root.Parent and root.CFrame.UpVector.Y >= 0.55 then findSpot(player, s) end
				end)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(p) state[p] = nil end)
