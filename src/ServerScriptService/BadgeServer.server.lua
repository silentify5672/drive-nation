-- BadgeServer: Drive Nation badges (plan: claude/badges-plan.md).
--
-- HOW TO ADD THE REAL ROBLOX BADGES (creator):
--   1. Creator Hub -> Drive Nation -> Associated Items -> Badges -> Create a badge (name, description, icon).
--   2. Copy its badge ID and paste it as `id = 1234567890` in the matching row of BADGES below.
--   That's all. Badges with id = 0 still work inside the game (pop-up + saved), and as soon as you add the id,
--   everyone who already earned it in-game gets the real Roblox badge the next time they join.
--
-- Earned badge keys are saved in the player's data (Badges); counters (deliveries on time, horn presses...)
-- in Counters (JSON). Everything is checked on the server. No badges for bad behaviour.

local Players = game:GetService("Players")
local BadgeService = game:GetService("BadgeService")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progression = require(game.ServerStorage:WaitForChild("Progression"))

-- key = { id, name, desc, icon }    (icon is only for the in-game pop-up)
local BADGES = {
	-- getting started
	Welcome = { id = 2457640224259408, name = "Welcome to Drive Nation", desc = "Join the game", icon = "👋" },
	FirstDrive = { id = 4180856474890074, name = "First Drive", desc = "Drive your first kilometre", icon = "🚗" },
	SignalPro = { id = 0, name = "Signal Pro", desc = "Use your indicators in 25 drives", icon = "↔️" }, -- (round 49: replaced Buckle Up, seatbelts are gone)
	-- licences and tests
	C1 = { id = 3552154459551232, name = "C1 Licence", desc = "Pass the C1 test", icon = "📜" },
	C2 = { id = 142229326708710, name = "C2 Licence", desc = "Pass the C2 test", icon = "📜" },
	C3 = { id = 1860227087986013, name = "C3 Licence", desc = "Pass the C3 test", icon = "📜" },
	C4 = { id = 1662345993144159, name = "C4 Licence", desc = "Pass the C4 test", icon = "📜" },
	FirstTimePass = { id = 3520554691108205, name = "First-Time Pass", desc = "Pass a test on your first try", icon = "🌟" },
	PerfectTest = { id = 0, name = "Perfect Test", desc = "Pass a test with zero faults", icon = "💯" },
	FullLicence = { id = 1350628383845611, name = "Full Licence", desc = "Hold C1, C2, C3 and C4", icon = "🎓" },
	NeverGiveUp = { id = 0, name = "Never Give Up", desc = "Pass a test after failing it 3 times", icon = "💪" },
	BackToBack = { id = 0, name = "Back-to-Back", desc = "Pass two tests in one visit", icon = "⚡" },
	-- driving skill (clean-driving streak)
	CleanDriver = { id = 2748353048605136, name = "Clean Driver", desc = "Drive 1 km without a crash or red light", icon = "✨" },
	Spotless = { id = 3233025438222315, name = "Spotless", desc = "Drive 3 km clean in a row", icon = "✨" },
	Flawless = { id = 0, name = "Flawless", desc = "Drive 5 km clean in a row", icon = "🏆" },
	RoadTripper = { id = 0, name = "Road Tripper", desc = "Drive 50 km in total", icon = "🛣️" },
	-- deliveries
	FirstDelivery = { id = 1091541064823987, name = "First Delivery", desc = "Finish your first delivery", icon = "📦" },
	Courier = { id = 2878775647767931, name = "Courier", desc = "Make 10 deliveries", icon = "📦" },
	ExpressCourier = { id = 0, name = "Express Courier", desc = "Make 50 deliveries", icon = "🥈" },
	DeliveryLegend = { id = 0, name = "Delivery Legend", desc = "Make 250 deliveries", icon = "🥇" },
	OnTime = { id = 4354609659662038, name = "On Time", desc = "Make 10 deliveries on time", icon = "⏱️" },
	PerfectDelivery = { id = 0, name = "Perfect Delivery", desc = "Finish a whole job on time with no crashes", icon = "💎" },
	BusyDay = { id = 0, name = "Busy Day", desc = "Make 5 deliveries in one visit", icon = "📅" },
	-- progress and money
	Level5 = { id = 2873790088679733, name = "Level 5", desc = "Reach driver level 5", icon = "5️⃣" },
	Level10 = { id = 2418769430044158, name = "Level 10", desc = "Reach driver level 10", icon = "🔟" },
	Level25 = { id = 0, name = "Level 25", desc = "Reach driver level 25", icon = "🎖️" },
	Level50 = { id = 0, name = "Level 50", desc = "Reach driver level 50", icon = "👑" },
	PocketMoney = { id = 154074241627735, name = "Pocket Money", desc = "Earn $5,000 in total", icon = "💵" },
	Saver = { id = 0, name = "Saver", desc = "Have $50,000 at once", icon = "💰" },
	Millionaire = { id = 0, name = "Millionaire", desc = "Earn $1,000,000 in total", icon = "🤑" },
	DailyDriver = { id = 2962990006271295, name = "Daily Driver", desc = "Claim all 7 daily rewards", icon = "🎁" },
	Regular = { id = 0, name = "Regular", desc = "Claim 30 daily rewards", icon = "📆" },
	-- social
	PassengerPal = { id = 0, name = "Passenger Pal", desc = "Drive a friend around as a passenger", icon = "🧑‍🤝‍🧑" },
	FullHouse = { id = 0, name = "Full House", desc = "Drive with every seat filled", icon = "🚐" },
	-- just for fun
	HonkHonk = { id = 0, name = "Honk Honk", desc = "Use the horn 100 times", icon = "📢" },
	-- town life (TownLife / CarWashServer fire ServerStorage.TownEvent)
	FullService = { id = 962148098320432, name = "Full Service", desc = "Get your car filled up by the FuelUp attendant", icon = "⛽" },
	PumpRegular = { id = 0, name = "Regular at the Pumps", desc = "Use full service 25 times", icon = "🛢️" },
	SqueakyClean = { id = 1815418909023284, name = "Squeaky Clean", desc = "Put your car through the car wash", icon = "🫧" },
	DingDong = { id = 1433619976116220, name = "Ding Dong", desc = "Ring 10 doorbells", icon = "🔔" },
	MakeAWish = { id = 4447826712230956, name = "Make a Wish", desc = "Toss a coin into a fountain", icon = "⛲" },
	DuckFriend = { id = 0, name = "Duck Friend", desc = "Feed the ducks in Central Park", icon = "🦆" },
	TownExplorer = { id = 1828097355105092, name = "Town Explorer", desc = "Try 10 different places around town", icon = "🗺️" },
	HotHand = { id = 0, name = "Hot Hand", desc = "Score 5 hoops in a row in Central Park", icon = "🏀" },
	-- parking challenges (22 Nov; ParkingServer fires ServerStorage.ParkingEvent)
	PerfectPark = { id = 0, name = "Perfect Park", desc = "Get 3 stars at a parking challenge", icon = "🅿️" },
	ParkingPro = { id = 0, name = "Parking Pro", desc = "Get 3 stars 10 times", icon = "⭐" },
	ParallelMaster = { id = 0, name = "Parallel Master", desc = "Get 3 stars at a parallel park 5 times", icon = "↔️" },
	-- (26 Nov) Rustvale stunts (StuntServer fires ServerStorage.StuntJumped: player, air, metres, takeoff)
	LiftOff = { id = 937538290043491, name = "Lift Off", desc = "Land your first jump in Rustvale", icon = "🚀" },
	BigAir = { id = 4006158938102927, name = "Big Air", desc = "Land a 25 m jump", icon = "🛫" },
	SkyHigh = { id = 0, name = "Sky High", desc = "Land a 40 m jump", icon = "☁️" },
	HangTime = { id = 2474538637083728, name = "Hang Time", desc = "Stay in the air for 2 seconds", icon = "⏳" },
	StuntDriver = { id = 0, name = "Stunt Driver", desc = "Land 50 jumps", icon = "🎬" },
	MegaRamp = { id = 1475577550311517, name = "Mega Ramp", desc = "Jump off the Mega Ramp", icon = "🏔️" },
	StuntHunter = { id = 0, name = "Stunt Hunter", desc = "Find every stunt jump in Rustvale", icon = "⭐" },
	-- (26 Nov) Rustvale places
	Rustvale = { id = 3186086355722038, name = "Welcome to Rustvale", desc = "Drive into Rustvale", icon = "🏚️" },
	IronBridge = { id = 0, name = "Iron Bridge", desc = "Drive across the Iron Bridge", icon = "🌉" },
	MudLover = { id = 0, name = "Mud Lover", desc = "Drive a lap of the dirt track", icon = "🏁" },
	BoxHopper = { id = 0, name = "Box Hopper", desc = "Drive over a container jump", icon = "📦" },
	ScrapHunter = { id = 0, name = "Scrap Hunter", desc = "Drive into the scrapyard", icon = "🔧" },
	UpThere = { id = 0, name = "Up There", desc = "Climb the Rustvale lookout tower", icon = "🔭" },
	-- (26 Nov) cars
	CarOwner = { id = 3986932672987913, name = "Car Owner", desc = "Buy your first car", icon = "🔑" },
	GarageCollector = { id = 0, name = "Garage Collector", desc = "Own 5 cars", icon = "🚘" },
	GarageMaster = { id = 0, name = "Garage Master", desc = "Own 10 cars", icon = "🏎️" },
	TestDriver = { id = 1992393327700994, name = "Test Driver", desc = "Take a dealership test drive", icon = "🚘" },
	FreshPaint = { id = 0, name = "Fresh Paint", desc = "Repaint a car", icon = "🎨" },
	Tuner = { id = 2837619171710762, name = "Tuner", desc = "Fit your first upgrade", icon = "🛠️" },
	FullyTuned = { id = 0, name = "Fully Tuned", desc = "Max out every upgrade on one car", icon = "⚙️" },
	-- (26 Nov) long-term
	LongHaul = { id = 0, name = "Long Haul", desc = "Drive 250 km in total", icon = "🚚" },
	Globetrotter = { id = 0, name = "Globetrotter", desc = "Drive 1,000 km in total", icon = "🌍" },
	Dedicated = { id = 0, name = "Dedicated Driver", desc = "Play for 10 hours", icon = "🕙" },
	SeasonStarter = { id = 0, name = "Season Starter", desc = "Claim your first Season Pass reward", icon = "🎟️" },
	-- (26 Nov) exploring and time trials
	HighLife = { id = 0, name = "High Life", desc = "Visit Highcrest", icon = "🏰" },
	MountainGoat = { id = 0, name = "Mountain Goat", desc = "Reach the Fire Lookout on the mountain top", icon = "⛰️" },
	AgainstTheClock = { id = 0, name = "Against the Clock", desc = "Finish a time trial", icon = "⏲️" },
	TrialMaster = { id = 0, name = "Trial Master", desc = "Finish every time trial", icon = "🏅" },
}

local remote = ReplicatedStorage:FindFirstChild("BadgeNotify") or Instance.new("RemoteEvent")
remote.Name = "BadgeNotify"
remote.Parent = ReplicatedStorage

-- the badge list for the in-game badge book (BadgeClient)
local listFn = ReplicatedStorage:FindFirstChild("BadgeList") or Instance.new("RemoteFunction")
listFn.Name = "BadgeList"
listFn.Parent = ReplicatedStorage

local ORDER = {
	"Welcome", "FirstDrive", "SignalPro", "C1", "C2", "C3", "C4", "FirstTimePass", "PerfectTest", "FullLicence", "NeverGiveUp", "BackToBack",
	"CleanDriver", "Spotless", "Flawless", "RoadTripper", "FirstDelivery", "Courier", "ExpressCourier", "DeliveryLegend", "OnTime",
	"PerfectDelivery", "BusyDay", "Level5", "Level10", "Level25", "Level50", "PocketMoney", "Saver", "Millionaire", "DailyDriver", "Regular",
	"PassengerPal", "FullHouse", "HonkHonk",
	"FullService", "PumpRegular", "SqueakyClean", "DingDong", "MakeAWish", "DuckFriend", "TownExplorer", "HotHand",
	"PerfectPark", "ParkingPro", "ParallelMaster",
	"Rustvale", "LiftOff", "BigAir", "SkyHigh", "HangTime", "StuntDriver", "MegaRamp", "StuntHunter", "BoxHopper", "IronBridge", "MudLover", "ScrapHunter", "UpThere",
	"CarOwner", "TestDriver", "FreshPaint", "Tuner", "FullyTuned", "GarageCollector", "GarageMaster",
	"LongHaul", "Globetrotter", "Dedicated", "SeasonStarter", "HighLife", "MountainGoat", "AgainstTheClock", "TrialMaster",
}

local session = {} -- [player] = { passes = n, deliveries = n }

local function owned(player)
	local set = {}
	for k in string.gmatch(player:GetAttribute("Badges") or "", "[^,]+") do set[k] = true end
	return set
end

local function awardRoblox(player, b)
	if not b or not b.id or b.id == 0 then return end
	task.spawn(function()
		local ok, has = pcall(function() return BadgeService:UserHasBadgeAsync(player.UserId, b.id) end)
		if ok and not has then
			local ok2, err = pcall(function() BadgeService:AwardBadge(player.UserId, b.id) end)
			if not ok2 then warn("BadgeServer: couldn't award " .. b.name .. ": " .. tostring(err)) end
		end
	end)
end

local function award(player, key)
	local b = BADGES[key]
	if not b or not player.Parent then return end
	-- wait for the save to load, so badges earned on an earlier visit aren't shown again
	if player:GetAttribute("DataStatus") == nil then return end
	local set = owned(player)
	if set[key] then return end
	set[key] = true
	local list = {}
	for k in set do table.insert(list, k) end
	player:SetAttribute("Badges", table.concat(list, ","))
	remote:FireClient(player, "Earned", { key = key, name = b.name, desc = b.desc, icon = b.icon })
	Progression.reward(player, { xp = 50, reason = "Badge", quiet = true })
	awardRoblox(player, b)
end

local function counters(player)
	local ok, t = pcall(function() return HttpService:JSONDecode(player:GetAttribute("Counters") or "{}") end)
	return (ok and type(t) == "table") and t or {}
end
local function bump(player, name, n)
	local t = counters(player)
	t[name] = (t[name] or 0) + (n or 1)
	player:SetAttribute("Counters", HttpService:JSONEncode(t))
	return t[name]
end

---------------------------------------------------------------- checks from the player's saved numbers
local function checkAll(player)
	if player:GetAttribute("DataStatus") == nil then return end
	award(player, "Welcome")
	local lic = player:GetAttribute("Licences") or ""
	local has = {}
	for code in lic:gmatch("[^,]+") do local c = code:match("^(C%d)"); if c then has[c] = true end end
	for _, c in { "C1", "C2", "C3", "C4" } do if has[c] then award(player, c) end end
	if has.C1 and has.C2 and has.C3 and has.C4 then award(player, "FullLicence") end
	local km = player:GetAttribute("DistanceKm") or 0
	if km >= 1 then award(player, "FirstDrive") end
	if km >= 50 then award(player, "RoadTripper") end
	local d = player:GetAttribute("Deliveries") or 0
	if d >= 1 then award(player, "FirstDelivery") end
	if d >= 10 then award(player, "Courier") end
	if d >= 50 then award(player, "ExpressCourier") end
	if d >= 250 then award(player, "DeliveryLegend") end
	local lv = player:GetAttribute("Level") or 1
	for _, n in { 5, 10, 25, 50 } do if lv >= n then award(player, "Level" .. n) end end
	local earned = player:GetAttribute("TotalEarned") or 0
	if earned >= 5000 then award(player, "PocketMoney") end
	if earned >= 1000000 then award(player, "Millionaire") end
	if (player:GetAttribute("Money") or 0) >= 50000 then award(player, "Saver") end
	local best = player:GetAttribute("BestStreakKm") or 0
	if best >= 1 then award(player, "CleanDriver") end
	if best >= 3 then award(player, "Spotless") end
	if best >= 5 then award(player, "Flawless") end
	if (player:GetAttribute("DailyClaims") or 0) >= 30 then award(player, "Regular") end
	local c = counters(player)
	if (c.OnTime or 0) >= 10 then award(player, "OnTime") end
	if (c.SignalDrives or 0) >= 25 then award(player, "SignalPro") end
	if (c.Horn or 0) >= 100 then award(player, "HonkHonk") end
	if (c.FillUps or 0) >= 1 then award(player, "FullService") end
	if (c.FillUps or 0) >= 25 then award(player, "PumpRegular") end
	if (c.Doorbells or 0) >= 10 then award(player, "DingDong") end
	-- (26 Nov) new badges from saved numbers
	if km >= 250 then award(player, "LongHaul") end
	if km >= 1000 then award(player, "Globetrotter") end
	if (player:GetAttribute("PlaySeconds") or 0) >= 36000 then award(player, "Dedicated") end
	local jump = player:GetAttribute("BestJump") or 0
	if jump > 0 then award(player, "LiftOff") end
	if jump >= 25 then award(player, "BigAir") end
	if jump >= 40 then award(player, "SkyHigh") end
	if (c.Jumps or 0) >= 50 then award(player, "StuntDriver") end
	do -- (26 Nov) stunt jumps found (StuntServer)
		local sf = ReplicatedStorage:FindFirstChild("StuntSpots")
		local n = 0
		for _ in string.gmatch(player:GetAttribute("StuntFound") or "", ",%d+") do n += 1 end
		if sf and n > 0 and n >= #sf:GetChildren() then award(player, "StuntHunter") end
	end
	local cars = 0
	for _ in string.gmatch(player:GetAttribute("OwnedCars") or "", "[^,]+") do cars += 1 end
	if cars >= 2 then award(player, "CarOwner") end -- the first car is the free starter
	if cars >= 5 then award(player, "GarageCollector") end
	if cars >= 10 then award(player, "GarageMaster") end
	if (player:GetAttribute("TestDriveDay") or 0) > 0 then award(player, "TestDriver") end
	local function json(attr)
		local ok, t = pcall(function() return HttpService:JSONDecode(player:GetAttribute(attr) or "{}") end)
		return (ok and type(t) == "table") and t or {}
	end
	if next(json("CarPaints")) then award(player, "FreshPaint") end
	for _, tune in json("CarTunes") do
		if type(tune) == "table" then
			local any, full = false, true
			for _, k in { "E", "T", "G", "B" } do
				local lv = tonumber(tune[k]) or 0
				if lv > 0 then any = true end
				if lv < 3 then full = false end
			end
			if any then award(player, "Tuner") end
			if full then award(player, "FullyTuned") end
		end
	end
	local trials = 0
	for _ in json("BestTimes") do trials += 1 end
	if trials >= 1 then award(player, "AgainstTheClock") end
	local tt = workspace:FindFirstChild("TimeTrials")
	if tt and trials >= #tt:GetChildren() and trials > 0 then award(player, "TrialMaster") end
	local pass = json("PassData")
	if type(pass.f) == "table" and next(pass.f) or type(pass.p) == "table" and next(pass.p) then award(player, "SeasonStarter") end
end

local WATCH = { "Licences", "DistanceKm", "Deliveries", "Level", "TotalEarned", "Money", "BestStreakKm", "DailyClaims", "DataStatus",
	"BestJump", "StuntFound", "OwnedCars", "TestDriveDay", "CarPaints", "CarTunes", "BestTimes", "PassData" } -- (PlaySeconds is checked in the place loop below)
local function onPlayer(player)
	session[player] = { passes = 0, deliveries = 0 }
	for _, a in WATCH do player:GetAttributeChangedSignal(a):Connect(function() checkAll(player) end) end
	-- once the save is loaded: catch up, and give real badges for ones earned before their id was added
	task.spawn(function()
		local t0 = os.clock()
		while player.Parent and player:GetAttribute("DataStatus") == nil and os.clock() - t0 < 30 do task.wait(1) end
		if not player.Parent then return end
		if player:GetAttribute("DataStatus") == nil then player:SetAttribute("DataStatus", "NotSaving") end
		checkAll(player)
		for key in owned(player) do awardRoblox(player, BADGES[key]) end
	end)
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do task.spawn(onPlayer, p) end
Players.PlayerRemoving:Connect(function(p) session[p] = nil end)

---------------------------------------------------------------- hooks from other systems
-- driving tests (DrivingTestServer fires: player, class, passed, points, firstTry)
-- parking challenges (ParkingServer fires: player, spotId, stars, { perfect, parallel3, ... })
do
	local pe = game.ServerStorage:FindFirstChild("ParkingEvent") or Instance.new("BindableEvent")
	pe.Name = "ParkingEvent"
	pe.Parent = game.ServerStorage
	pe.Event:Connect(function(player, spotId, stars, info)
		if not player or not player.Parent or stars ~= 3 then return end
		award(player, "PerfectPark")
		if info and (info.perfect or 0) >= 10 then award(player, "ParkingPro") end
		if info and (info.parallel3 or 0) >= 5 then award(player, "ParallelMaster") end
	end)
end
local testEv = game.ServerStorage:FindFirstChild("TestFinished") or Instance.new("BindableEvent")
testEv.Name = "TestFinished"
testEv.Parent = game.ServerStorage
testEv.Event:Connect(function(player, class, passed, points, firstTry)
	if not passed then bump(player, "Fails_" .. tostring(class)) return end
	if firstTry then award(player, "FirstTimePass") end
	if points == 0 then award(player, "PerfectTest") end
	if (counters(player)["Fails_" .. tostring(class)] or 0) >= 3 then award(player, "NeverGiveUp") end
	local s = session[player]
	if s then
		s.passes += 1
		if s.passes >= 2 then award(player, "BackToBack") end
	end
end)

-- deliveries (DeliveryServer fires: player, "Delivered"/"Finished", jobId, info)
local jobEv = game.ServerStorage:FindFirstChild("JobEvent") or Instance.new("BindableEvent")
jobEv.Name = "JobEvent"
jobEv.Parent = game.ServerStorage
local jobClean = {} -- [player] = true while every drop of the current job was on time with no crashes
jobEv.Event:Connect(function(player, kind, jobId, info)
	if kind == "Started" then
		jobClean[player] = true
	elseif kind == "Delivered" then
		if info and info.onTime then
			if bump(player, "OnTime") >= 10 then award(player, "OnTime") end
		end
		if not (info and info.onTime and info.crashes == 0) then jobClean[player] = false end
		local s = session[player]
		if s then
			s.deliveries += 1
			if s.deliveries >= 5 then award(player, "BusyDay") end
		end
	elseif kind == "Finished" then
		if jobClean[player] then award(player, "PerfectDelivery") end
		jobClean[player] = nil
	end
end)

-- daily reward day 7
local function watchDaily(player)
	local last = player:GetAttribute("DailyDay")
	player:GetAttributeChangedSignal("DailyDay"):Connect(function()
		local now = player:GetAttribute("DailyDay")
		if last == 7 and now == 1 then award(player, "DailyDriver") end
		last = now
	end)
end
Players.PlayerAdded:Connect(watchDaily)
for _, p in Players:GetPlayers() do watchDaily(p) end

-- indicators used during a drive (once per drive), horn presses (car attributes set by CarServer)
local function watchCar(car)
	local signalCounted = false
	car:GetAttributeChangedSignal("Driver"):Connect(function() signalCounted = false end)
	car:GetAttributeChangedSignal("Indicator"):Connect(function()
		local ind = car:GetAttribute("Indicator")
		if (ind ~= "Left" and ind ~= "Right") or signalCounted then return end
		local p = Players:FindFirstChild(car:GetAttribute("Driver") or "")
		if p then
			signalCounted = true
			if bump(p, "SignalDrives") >= 25 then award(p, "SignalPro") end
		end
	end)
end
for _, c in CollectionService:GetTagged("Car") do watchCar(c) end
CollectionService:GetInstanceAddedSignal("Car"):Connect(watchCar)

-- town life: (player, kind, detail). kind = FillUp / Wash / Doorbell / Coin / Ducks / Spot (detail = place name)
local townEv = game.ServerStorage:FindFirstChild("TownEvent") or Instance.new("BindableEvent")
townEv.Name = "TownEvent"
townEv.Parent = game.ServerStorage
townEv.Event:Connect(function(player, kind, detail)
	if not player or not player.Parent then return end
	if kind == "FillUp" then
		local n = bump(player, "FillUps")
		award(player, "FullService")
		if n >= 25 then award(player, "PumpRegular") end
	elseif kind == "Wash" then
		award(player, "SqueakyClean")
	elseif kind == "Doorbell" then
		if bump(player, "Doorbells") >= 10 then award(player, "DingDong") end
	elseif kind == "Coin" then
		award(player, "MakeAWish")
	elseif kind == "Ducks" then
		award(player, "DuckFriend")
	elseif kind == "Hoops5" then
		award(player, "HotHand")
	end
	-- different places tried (each counted once)
	if detail then
		local key = "Spot_" .. tostring(detail):gsub("[^%w]", "")
		local c = counters(player)
		if not c[key] then
			bump(player, key)
			local n = 0
			for k in counters(player) do if k:sub(1, 5) == "Spot_" then n += 1 end end
			if n >= 10 then award(player, "TownExplorer") end
		end
	end
end)

local hornEv = game.ServerStorage:FindFirstChild("HornPressed") or Instance.new("BindableEvent")
hornEv.Name = "HornPressed"
hornEv.Parent = game.ServerStorage
hornEv.Event:Connect(function(player)
	if bump(player, "Horn") >= 100 then award(player, "HonkHonk") end
end)

-- passengers (PassengerServer fires: driver, passengerCount, seatCount)
local passEv = game.ServerStorage:FindFirstChild("PassengerRide") or Instance.new("BindableEvent")
passEv.Name = "PassengerRide"
passEv.Parent = game.ServerStorage
passEv.Event:Connect(function(driver, count, seats)
	if count >= 1 then award(driver, "PassengerPal") end
	if seats >= 2 and count >= seats - 1 then award(driver, "FullHouse") end
end)

-- (26 Nov) Rustvale jumps
do
	local places = game.ServerStorage:FindFirstChild("BadgePlaces")
	local ev = game.ServerStorage:FindFirstChild("StuntJumped") or Instance.new("BindableEvent")
	ev.Name = "StuntJumped"
	ev.Parent = game.ServerStorage
	ev.Event:Connect(function(player, air, metres, from)
		if not player or not player.Parent then return end
		award(player, "LiftOff")
		if metres >= 25 then award(player, "BigAir") end
		if metres >= 40 then award(player, "SkyHigh") end
		if air >= 2 then award(player, "HangTime") end
		if bump(player, "Jumps") >= 50 then award(player, "StuntDriver") end
		local lip = places and places:GetAttribute("MegaLip")
		if lip and from and (Vector3.new(from.X - lip.X, 0, from.Z - lip.Z)).Magnitude < 45 and from.Y > lip.Y - 15 then award(player, "MegaRamp") end
	end)
end

-- (26 Nov) places: checked once a second for each player (driving or on foot)
do
	local places = game.ServerStorage:FindFirstChild("BadgePlaces")
	local okZ, Zones = pcall(require, ReplicatedStorage:WaitForChild("StuntZones", 10))
	local track = {} -- [player] = { next = checkpoint, t = clock when the lap started }
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local function flatDist(a, b) return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				if player:GetAttribute("DataStatus") == nil then continue end
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if not root or not hum then continue end
				if (player:GetAttribute("PlaySeconds") or 0) >= 36000 then award(player, "Dedicated") end
				local seat = hum.SeatPart
				local driving = seat and seat:IsA("VehicleSeat") and seat.Name == "DriverSeat"
				local pos = driving and seat.Position or root.Position
				if places then
					local hc = places:GetAttribute("Highcrest")
					if hc and flatDist(pos, hc) < 420 then award(player, "HighLife") end
					local fl = places:GetAttribute("FireLookout")
					if fl and flatDist(pos, fl) < 90 and pos.Y > fl.Y - 40 then award(player, "MountainGoat") end
					local lo = places:GetAttribute("Lookout")
					if lo and not driving and flatDist(pos, lo) < 9 and pos.Y > lo.Y then award(player, "UpThere") end
				end
				if driving then
					if okZ and Zones.inStunt(pos) then award(player, "Rustvale") end
					if places then
						local sy = places:GetAttribute("Scrapyard")
						if sy and flatDist(pos, sy) < (places:GetAttribute("ScrapyardR") or 50) - 8 then award(player, "ScrapHunter") end
						-- the Iron Bridge: count when the car has been near both ends of the deck
						local a, b = places:GetAttribute("BridgeA"), places:GetAttribute("BridgeB")
						if a and b and math.abs(pos.Y - a.Y) < 6 then
							local s = session[player]
							if s then
								if flatDist(pos, a) < 20 then s.bridgeA = os.clock() end
								if flatDist(pos, b) < 20 then s.bridgeB = os.clock() end
								if s.bridgeA and s.bridgeB and math.abs(s.bridgeA - s.bridgeB) < 20 then award(player, "IronBridge") end
							end
						end
						-- the dirt track: pass the other 3 checkpoints (either way round) and get back to the start within 3 minutes
						local st = track[player]
						local cp1 = places:GetAttribute("TrackCP1")
						if cp1 then
							if flatDist(pos, cp1) < 14 then
								if st and st.seen[2] and st.seen[3] and st.seen[4] and os.clock() - st.t < 180 then award(player, "MudLover") end
								if not st or st.seen[2] or st.seen[3] or st.seen[4] or os.clock() - st.t > 180 then
									track[player] = { seen = {}, t = os.clock() }
								end
							elseif st then
								for i = 2, 4 do
									local cp = places:GetAttribute("TrackCP" .. i)
									if cp and flatDist(pos, cp) < 14 then st.seen[i] = true end
								end
							end
						end
					end
					-- on top of a container jump
					rp.FilterDescendantsInstances = { seat.Parent, char }
					local hit = workspace:Raycast(pos, Vector3.new(0, -8, 0), rp)
					if hit and hit.Instance.Name == "JumpDeck" then award(player, "BoxHopper") end
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p) track[p] = nil end)
end

listFn.OnServerInvoke = function(player)
	local set = owned(player)
	local list = {}
	for _, key in ORDER do
		local b = BADGES[key]
		table.insert(list, { key = key, name = b.name, desc = b.desc, icon = b.icon, got = set[key] == true })
	end
	return list
end

-- (round 51) catch-up: badges a player earned before their Roblox badge existed (id was 0) are
-- given on Roblox the next time they join, once the creator has pasted the badge's id above.
local function catchUp(player)
	for _ = 1, 60 do
		if not player.Parent then return end
		if player:GetAttribute("DataStatus") ~= nil then break end
		task.wait(1)
	end
	if not player.Parent then return end
	for key in owned(player) do
		local b = BADGES[key]
		if b and b.id and b.id ~= 0 then awardRoblox(player, b) end
	end
end
Players.PlayerAdded:Connect(function(p) task.spawn(catchUp, p) end)
for _, p in Players:GetPlayers() do task.spawn(catchUp, p) end
