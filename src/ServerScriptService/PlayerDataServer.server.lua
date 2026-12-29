-- PlayerDataServer: saves each player's progress between visits (Roblox DataStore "PlayerData_v1").
--
-- What is saved (kept on the player as attributes while they play, so other scripts just read/write those):
--   Licences          "C1_A,C2_M,..."   licences passed
--   HardcoreUnlocked  true/false        all car licences held
--   HardcoreClutch    true/false        hardcore clutch mode switched on
--   TestAttempts      JSON  {C1_A = 2}  how many times each test was taken (for retake prices)
--   PracticeSeconds   number            circuit practice since the last test (for the cheaper retake)
--   Money             number            cash (daily rewards now; jobs later)
--
-- Saves: a few seconds after something changes, every 2 minutes, when the player leaves and when the server shuts down.
-- If loading fails (e.g. Roblox's data service is down) nothing is saved for that player, so their old save is never wiped.
-- In Studio this needs: Game Settings > Security > Enable Studio Access to API Services.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local VERSION = 1
local FIELDS = {
	Licences = "", HardcoreUnlocked = false, HardcoreClutch = false,
	ManualMode = false, -- (round 49) manual gears switched on (works in any car; automatic is the default)
	TestAttempts = "{}", PracticeSeconds = 0, Money = 0,
	TrafficPref = "Medium", -- player's own AI traffic amount (Off/Low/Medium/High)
	PhoneTrafficSet = false, -- (2026-11-17) phones start on Low traffic once; any later choice is kept
	SteerMode = "Buttons", -- phone steering: Buttons / Wheel / Tilt
	DistanceKm = 0, -- km driven (for the leaderboards; added by LeaderboardServer)
	PlaySeconds = 0, -- time played (for the leaderboards)
	DailyDay = 1, -- daily reward: next day to claim (1-7) (DailyRewardServer)
	DailyLast = 0, -- daily reward: os.time() of the last claim
	StreakSavers = 0, -- daily reward: protects one missed day each
	DailyClaims = 0, -- daily reward: total claims (for badges later)
	XP = 0, -- driver XP (level and title are worked out from it: ServerStorage.Progression)
	TotalEarned = 0, -- all money ever earned (for badges)
	Deliveries = 0, -- deliveries completed (DeliveryServer; for badges)
	BestStreakKm = 0, -- longest clean-driving streak (DrivingRules; for badges)
	Badges = "", -- badge keys already awarded, comma separated (BadgeServer)
	Counters = "{}", -- JSON counters for badges (BadgeServer)
	Challenges = "{}", -- JSON: today's and this week's challenges + progress (ChallengeServer)
	TutorialDone = false, -- the first-time tutorial has been shown (it only ever starts once) (TutorialServer)
	DailySeenDay = 0, -- daily reward: the day (os.time() // 86400) the panel last opened by itself (DailyRewardServer)
	OwnedCars = "", -- car ids the player owns, comma separated (PlayerCarServer, CarCatalogue)
	OwnedBikes = "", -- (4 Dec) bike ids given by an admin, comma separated (BikeServer; admins can ride every bike)
	CarPaints = "{}", -- JSON: car id -> paint colour key (dealership paint shop, PlayerCarServer)
	TestDriveDay = 0, -- the day (os.time() // 86400) of the player's last free dealership test drive (one a day)

	EconomyV = 0, -- (round 50) 1 = this save already got the one-time x5 money boost

	-- (2026-11-18) ExtraRewardsServer: playtime gifts + codes
	GiftDay = 0, -- the day (os.time() // 86400) the playtime gifts below belong to
	GiftSecs = 0, -- seconds played that day
	GiftClaimed = 0, -- playtime gifts already given that day (0-4)
	CodesUsed = "", -- reward codes already used, comma separated
	BestTimes = "{}", -- JSON: time trial id -> best time in seconds (TimeTrialServer)
	PerfMode = "Auto", -- (2026-11-19) Performance mode: Auto / On / Off (PerformanceMode client script)
	PerfAutoOn = false, -- Auto found this device slow once, so it starts on next time
	SupercarTaste = false, -- (20 Nov, first minute) had the free 60-second supercar drive from the tutorial
	ParkData = "{}", -- (22 Nov) JSON: parking challenges (ParkingServer): best stars/time, cash cooldowns, first 3 stars, counts
	PassData = "{}", -- (24 Nov) JSON: Season Pass { s = season, xp, f = claimed free tiers, p = claimed paid tiers, u = unlocked looks } (SeasonPassServer)
	CarTunes = "{}", -- (24 Nov) JSON: tuning shop upgrades per car { carId = { E=, T=, G=, B= } } (PlayerCarServer, CarSystem.Tuning)
	BestJump = 0, -- (25 Nov) longest jump in Rustvale, metres (StuntServer; "Biggest jump" leaderboard)
	StuntDay = 0, -- (25 Nov) the day (os.time() // 86400) StuntCash belongs to
	StuntCash = 0, -- (25 Nov) cash from jumps that day (daily cap, StuntServer)
	StuntFound = "", -- (26 Nov) stunt jumps found, e.g. ",01,04," (ReplicatedStorage.StuntSpots, StuntServer)
	ForestFound = "", -- (27 Nov) Timberline Forest hidden spots found, e.g. ",HiddenCave,MillWheel," (ForestFindsServer)
	ForestAllPaid = false, -- (27 Nov) the bonus for finding every forest spot has been paid

}

-- phones: the player picks how to steer (saved with the rest of their data)
do
	local carSystem = game:GetService("ReplicatedStorage"):WaitForChild("CarSystem")
	local ev = carSystem:FindFirstChild("SetSteerMode") or Instance.new("RemoteEvent")
	ev.Name = "SetSteerMode"
	ev.Parent = carSystem
	ev.OnServerEvent:Connect(function(player, mode)
		if mode == "Buttons" or mode == "Wheel" or mode == "Tilt" then player:SetAttribute("SteerMode", mode) end
	end)
end

local store
local storeOk = pcall(function() store = DataStoreService:GetDataStore("PlayerData_v1") end)

local state = {} -- [player] = { loaded = bool, dirty = bool, changedAt = clock }

local function key(player) return "u_" .. player.UserId end

-- (27 Nov) session lock: each save carries { id = this server, t = time }. A server only writes a save it
-- holds, so a player hopping servers can't have their new progress overwritten by the old server's late save.
-- Leaving releases the lock. A lock older than LOCK_STALE (a crashed server) is taken over.
local SERVER_ID = game:GetService("HttpService"):GenerateGUID(false)
local LOCK_STALE = 45
local LOCK_WAIT_TRIES = 5 -- x 3 s, then take it anyway
local function lockedByOther(old)
	return type(old) == "table" and type(old.lock) == "table" and old.lock.id ~= SERVER_ID
		and type(old.lock.t) == "number" and os.time() - old.lock.t < LOCK_STALE
end

local function snapshot(player)
	local d = { v = VERSION }
	for name, default in FIELDS do
		local v = player:GetAttribute(name)
		if v == nil then v = default end
		d[name] = v
	end
	return d
end

local function save(player, release)
	local st = state[player]
	if not st or not st.loaded or not store or st.fresh or st.lost then return false end
	local data = snapshot(player)
	data.lock = (not release) and { id = SERVER_ID, t = os.time() } or nil
	local ok, err, lost
	for attempt = 1, 3 do
		ok, err = pcall(function()
			store:UpdateAsync(key(player), function(old)
				lost = false
				if lockedByOther(old) then lost = true return nil end -- another server has this player now
				return data
			end)
		end)
		if ok then break end
		task.wait(attempt * 2)
	end
	if ok and lost then
		st.lost = true
		warn("PlayerDataServer: " .. player.Name .. "'s save is held by another server - not overwriting it")
		return false
	end
	if ok then st.dirty = false else warn("PlayerDataServer: couldn't save " .. player.Name .. ": " .. tostring(err)) end
	return ok
end

local function load(player)
	local st = { loaded = false, dirty = false, changedAt = 0 }
	state[player] = st
	for name, default in FIELDS do
		if player:GetAttribute(name) == nil then player:SetAttribute(name, default) end
	end
	-- (20 Nov) Studio only: workspace attribute FreshPlayerTest = true plays as a brand-new player.
	-- The real save is never loaded or written, and the leaderboards skip this player (attribute FreshTest).
	if game:GetService("RunService"):IsStudio() and workspace:GetAttribute("FreshPlayerTest") == true then
		st.loaded, st.fresh = true, true
		player:SetAttribute("FreshTest", true)
		player:SetAttribute("DataStatus", "Loaded")
		return
	end
	if not store then return end
	-- load and take the session lock in one step; if another server still holds it (the player just left it
	-- and its last save is on the way), wait a few seconds for it to let go, then take it anyway
	local ok, data
	local busyTries, failTries = 0, 0
	while player.Parent do
		local busy = false
		ok, data = pcall(function()
			local before
			store:UpdateAsync(key(player), function(old)
				busy = false
				before = old
				if busyTries < LOCK_WAIT_TRIES and lockedByOther(old) then busy = true return nil end
				local new = type(old) == "table" and table.clone(old) or { v = VERSION }
				new.lock = { id = SERVER_ID, t = os.time() }
				return new
			end)
			return before
		end)
		if ok and not busy then break end
		if ok and busy then
			busyTries += 1
			task.wait(3)
		else
			failTries += 1
			if failTries >= 3 then break end
			task.wait(failTries * 2)
		end
	end
	if not player.Parent then return end
	if not ok then
		warn("PlayerDataServer: couldn't load " .. player.Name .. " - progress this visit won't be saved. (" .. tostring(data) .. ")")
		player:SetAttribute("DataStatus", "NotSaving")
		return
	end
	if type(data) == "table" then
		for name, default in FIELDS do
			local v = data[name]
			if v ~= nil and typeof(v) == typeof(default) then player:SetAttribute(name, v) end
		end
	end
	-- (round 49, creator: one licence per class) an old automatic OR manual licence keeps that class.
	-- Inside the game a class is stored as both ids (C1_A,C1_M) so every older check still works.
	do
		local held = {}
		for id in string.gmatch(player:GetAttribute("Licences") or "", "[^,]+") do held[id] = true end
		for _, c in { "C1", "C2", "C3", "C4" } do
			if held[c .. "_A"] or held[c .. "_M"] or held[c] then held[c .. "_A"], held[c .. "_M"], held[c] = true, true, nil end
		end
		local list = {}
		for id in held do table.insert(list, id) end
		table.sort(list)
		local s = table.concat(list, ",")
		if s ~= (player:GetAttribute("Licences") or "") then player:SetAttribute("Licences", s) end
	end
	-- (round 50, creator: all money x5 when cars got real prices) old saves get their cash x5, once
	if (player:GetAttribute("EconomyV") or 0) < 1 then
		player:SetAttribute("Money", math.floor((player:GetAttribute("Money") or 0) * 5))
		player:SetAttribute("TotalEarned", math.floor((player:GetAttribute("TotalEarned") or 0) * 5))
		player:SetAttribute("EconomyV", 1)
		st.dirty, st.changedAt = true, os.clock() -- save the boost soon
	end
	st.loaded = true
	player:SetAttribute("DataStatus", "Loaded")
	-- save soon after anything important changes (e.g. passing a test)
	for name in FIELDS do
		player:GetAttributeChangedSignal(name):Connect(function()
			st.dirty = true
			st.changedAt = os.clock()
		end)
	end
end

-- (2026-11-19) Performance mode choice (PerformanceMode client script sends it; saved with the rest)
do
	local ev = game:GetService("ReplicatedStorage"):FindFirstChild("SetPerfMode") or Instance.new("RemoteEvent")
	ev.Name = "SetPerfMode"
	ev.Parent = game:GetService("ReplicatedStorage")
	ev.OnServerEvent:Connect(function(player, mode, autoOn)
		if mode == "Auto" or mode == "On" or mode == "Off" then player:SetAttribute("PerfMode", mode) end
		if type(autoOn) == "boolean" then player:SetAttribute("PerfAutoOn", autoOn) end
	end)
end

-- (round 49) the manual-gears switch (CarController sends it; saved with the rest)
do
	local CarSystem = game:GetService("ReplicatedStorage"):WaitForChild("CarSystem")
	local ev = CarSystem:FindFirstChild("SetGearbox") or Instance.new("RemoteEvent")
	ev.Name = "SetGearbox"
	ev.Parent = CarSystem
	ev.OnServerEvent:Connect(function(player, manual)
		if type(manual) ~= "boolean" then return end
		player:SetAttribute("ManualMode", manual)
	end)
end

Players.PlayerAdded:Connect(load)
for _, p in Players:GetPlayers() do task.spawn(load, p) end

Players.PlayerRemoving:Connect(function(player)
	save(player, true) -- last save, and let go of the session lock
	state[player] = nil
end)

-- background saving: 5 s after a change, and everyone every 2 minutes
task.spawn(function()
	local lastFull = os.clock()
	while true do
		task.wait(1)
		local full = os.clock() - lastFull > 120
		if full then lastFull = os.clock() end
		for player, st in state do
			-- 5 s after a change, but not more than once every 20 s per player (driving changes the
			-- distance all the time; saving on every change filled up Roblox's save queue)
			if st.loaded and st.dirty and (full or (os.clock() - st.changedAt > 5 and os.clock() - (st.lastSave or 0) > 20)) then
				st.lastSave = os.clock()
				task.spawn(save, player)
			end
		end
	end
end)

game:BindToClose(function()
	if RunService:IsStudio() and not storeOk then return end
	local pending = 0
	for _, player in Players:GetPlayers() do
		pending += 1
		task.spawn(function() save(player, true); pending -= 1 end)
	end
	local t0 = os.clock()
	while pending > 0 and os.clock() - t0 < 20 do task.wait(0.2) end
end)
