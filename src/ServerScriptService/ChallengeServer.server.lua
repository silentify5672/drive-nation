-- ChallengeServer: daily and weekly challenges (3 of each), picked at random for each player.
-- Daily ones change at midnight (UTC), weekly ones every Monday. Progress is saved (player attribute
-- "Challenges", JSON, saved by PlayerDataServer). A finished challenge pays straight away; finishing all three
-- daily ones gives a bonus. The panel is drawn by StarterPlayerScripts.ChallengeClient.
-- Progress comes from: deliveries (JobEvent), distance driven (DistanceKm), clean driving (StreakKm),
-- town life (TownEvent) and driving tests (TestFinished).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local P = require(game.ServerStorage:WaitForChild("Progression"))

local function bindable(name)
	local e = game.ServerStorage:FindFirstChild(name) or Instance.new("BindableEvent")
	e.Name = name
	e.Parent = game.ServerStorage
	return e
end
local jobEv, townEv, testEv = bindable("JobEvent"), bindable("TownEvent"), bindable("TestFinished")

local fn = ReplicatedStorage:FindFirstChild("Challenges") or Instance.new("RemoteFunction")
fn.Name = "Challenges"
fn.Parent = ReplicatedStorage
local notify = ReplicatedStorage:FindFirstChild("ChallengeNotify") or Instance.new("RemoteEvent")
notify.Name = "ChallengeNotify"
notify.Parent = ReplicatedStorage

-- kind = what counts. goal = how many. cash / xp = reward.
local DAILY = {
	{ id = "d_deliver3", text = "Make 3 deliveries", icon = "📦", kind = "Delivered", goal = 3, cash = 750, xp = 90 },
	{ id = "d_ontime2", text = "Deliver 2 parcels on time", icon = "⏱️", kind = "OnTime", goal = 2, cash = 600, xp = 80 },
	{ id = "d_drive5", text = "Drive 5 km", icon = "🛣️", kind = "Km", goal = 5, cash = 500, xp = 70 },
	{ id = "d_clean2", text = "Drive 2 km without a crash", icon = "✨", kind = "CleanKm", goal = 2, cash = 600, xp = 80 },
	{ id = "d_town3", text = "Try 3 different places in town", icon = "🗺️", kind = "Place", goal = 3, cash = 400, xp = 60 },
	{ id = "d_fill1", text = "Get a full service at FuelUp", icon = "⛽", kind = "FillUp", goal = 1, cash = 300, xp = 50 },
	{ id = "d_bell5", text = "Ring 5 doorbells", icon = "🔔", kind = "Doorbell", goal = 5, cash = 300, xp = 50 },
	{ id = "d_hoops3", text = "Score 3 hoops in Central Park", icon = "🏀", kind = "Hoop", goal = 3, cash = 350, xp = 50 },
	{ id = "d_wish1", text = "Make a wish at a fountain", icon = "⛲", kind = "Coin", goal = 1, cash = 250, xp = 40 },
	{ id = "d_wash1", text = "Put your car through the car wash", icon = "🫧", kind = "Wash", goal = 1, cash = 400, xp = 60 },
	{ id = "d_park3", text = "Finish 3 parking challenges", icon = "🅿️", kind = "Park", goal = 3, cash = 600, xp = 80 }, -- (22 Nov)
	{ id = "d_perfect1", text = "Get 3 stars at a parking spot", icon = "⭐", kind = "Park3", goal = 1, cash = 500, xp = 70 },
}
local WEEKLY = {
	{ id = "w_deliver20", text = "Make 20 deliveries", icon = "📦", kind = "Delivered", goal = 20, cash = 4500, xp = 450 },
	{ id = "w_ontime12", text = "Deliver 12 parcels on time", icon = "⏱️", kind = "OnTime", goal = 12, cash = 4000, xp = 400 },
	{ id = "w_drive40", text = "Drive 40 km", icon = "🛣️", kind = "Km", goal = 40, cash = 3500, xp = 380 },
	{ id = "w_clean15", text = "Drive 15 km without crashing", icon = "✨", kind = "CleanKm", goal = 15, cash = 4000, xp = 400 },
	{ id = "w_town10", text = "Try 10 different places in town", icon = "🗺️", kind = "Place", goal = 10, cash = 2500, xp = 300 },
	{ id = "w_test1", text = "Pass a driving test", icon = "📜", kind = "TestPass", goal = 1, cash = 3000, xp = 350 },
	{ id = "w_fill5", text = "Get 5 full services at FuelUp", icon = "⛽", kind = "FillUp", goal = 5, cash = 2000, xp = 250 },
	{ id = "w_park10", text = "Finish 10 parking challenges", icon = "🅿️", kind = "Park", goal = 10, cash = 3000, xp = 350 }, -- (22 Nov)
}
local ALL_DAILY_BONUS = { cash = 500, xp = 100 } -- round 50: cash x5
local BY_ID = {}
for _, c in DAILY do BY_ID[c.id] = c end
for _, c in WEEKLY do BY_ID[c.id] = c end

local function dayKey() return os.date("!%Y-%m-%d") end
local function weekKey()
	-- weeks start on Monday (1 Jan 1970 was a Thursday)
	return tostring(math.floor((os.time() - 4 * 86400) / (7 * 86400)))
end
local function secondsLeft(weekly)
	local now = os.time()
	if weekly then
		local start = math.floor((now - 4 * 86400) / (7 * 86400)) * 7 * 86400 + 4 * 86400
		return start + 7 * 86400 - now
	end
	return 86400 - (now % 86400)
end

local function pick3(pool, rng)
	local idx = {}
	for i = 1, #pool do idx[i] = i end
	for i = #idx, 2, -1 do
		local j = rng:NextInteger(1, i)
		idx[i], idx[j] = idx[j], idx[i]
	end
	local out = {}
	for k = 1, 3 do table.insert(out, { id = pool[idx[k]].id, p = 0, done = false }) end
	return out
end

local cache = {} -- [player] = data table
local function load(player)
	local d = cache[player]
	if not d then
		local ok, t = pcall(function() return HttpService:JSONDecode(player:GetAttribute("Challenges") or "{}") end)
		d = (ok and type(t) == "table") and t or {}
		cache[player] = d
	end
	local rng = Random.new()
	if d.day ~= dayKey() or type(d.d) ~= "table" then
		d.day, d.d, d.bonus, d.places = dayKey(), pick3(DAILY, rng), false, {}
	end
	if d.week ~= weekKey() or type(d.w) ~= "table" then
		d.week, d.w, d.wplaces = weekKey(), pick3(WEEKLY, rng), {}
	end
	d.places = d.places or {}
	d.wplaces = d.wplaces or {}
	return d
end
local function store(player)
	local d = cache[player]
	if d then player:SetAttribute("Challenges", HttpService:JSONEncode(d)) end
end

local function view(player)
	local d = load(player)
	local function list(t)
		local out = {}
		for _, c in t do
			local def = BY_ID[c.id]
			if def then
				table.insert(out, { id = c.id, text = def.text, icon = def.icon, p = math.min(c.p, def.goal), goal = def.goal, done = c.done, cash = def.cash, xp = def.xp, kind = def.kind })
			end
		end
		return out
	end
	return { daily = list(d.d), weekly = list(d.w), bonus = d.bonus, bonusCash = ALL_DAILY_BONUS.cash, bonusXp = ALL_DAILY_BONUS.xp, dayLeft = secondsLeft(false), weekLeft = secondsLeft(true) }
end

-- add progress to every active challenge of this kind
local function add(player, kind, amount, place)
	if player:GetAttribute("DataStatus") == nil then return end
	local d = load(player)
	local changed = false
	for _, set in { { list = d.d, places = d.places, weekly = false }, { list = d.w, places = d.wplaces, weekly = true } } do
		for _, c in set.list do
			local def = BY_ID[c.id]
			if def and def.kind == kind and not c.done then
				local inc = amount
				if kind == "Place" then
					if set.places[place] then inc = 0 else set.places[place] = true end
				end
				if inc > 0 then
					local before = math.floor(c.p)
					c.p = math.min(def.goal, c.p + inc)
					changed = true
					if c.p >= def.goal then
						c.done = true
						local cash, xp = P.reward(player, { cash = def.cash, xp = def.xp, reason = "Challenge", quiet = true })
						notify:FireClient(player, "Done", { text = def.text, icon = def.icon, cash = cash, xp = xp, weekly = set.weekly })
					elseif math.floor(c.p) > before then
						notify:FireClient(player, "Progress", { text = def.text, icon = def.icon, p = math.floor(c.p), goal = def.goal, weekly = set.weekly })
					end
				end
			end
		end
	end
	-- all three daily ones done: bonus
	if not d.bonus then
		local all = true
		for _, c in d.d do if not c.done then all = false end end
		if all then
			d.bonus = true
			changed = true
			local cash, xp = P.reward(player, { cash = ALL_DAILY_BONUS.cash, xp = ALL_DAILY_BONUS.xp, reason = "Daily challenges", quiet = true })
			notify:FireClient(player, "AllDaily", { cash = cash, xp = xp })
		end
	end
	if changed then store(player) end
end

jobEv.Event:Connect(function(player, kind, jobId, info)
	if kind == "Delivered" then
		add(player, "Delivered", 1)
		if info and info.onTime then add(player, "OnTime", 1) end
	end
end)
townEv.Event:Connect(function(player, kind, detail)
	if not player or not player.Parent then return end
	if kind == "FillUp" or kind == "Doorbell" or kind == "Coin" or kind == "Wash" or kind == "Ducks" then add(player, kind, 1) end
	if kind == "HoopMade" then add(player, "Hoop", 1) end
	if detail and kind ~= "HoopMade" then add(player, "Place", 1, tostring(detail)) end
end)
testEv.Event:Connect(function(player, class, passed)
	if passed then add(player, "TestPass", 1) end
end)
-- (22 Nov) parking challenges (ParkingServer fires: player, spotId, stars, info)
bindable("ParkingEvent").Event:Connect(function(player, spotId, stars)
	if not player or not player.Parent then return end
	add(player, "Park", 1)
	if stars == 3 then add(player, "Park3", 1) end
end)

local function watch(player)
	local lastKm = player:GetAttribute("DistanceKm")
	player:GetAttributeChangedSignal("DistanceKm"):Connect(function()
		local km = player:GetAttribute("DistanceKm") or 0
		if lastKm and km > lastKm and km - lastKm < 2 then add(player, "Km", km - lastKm) end
		lastKm = km
	end)
	local lastStreak = math.floor(player:GetAttribute("StreakKm") or 0)
	player:GetAttributeChangedSignal("StreakKm"):Connect(function()
		local s = math.floor(player:GetAttribute("StreakKm") or 0)
		if s > lastStreak then add(player, "CleanKm", s - lastStreak) end
		lastStreak = s
	end)
	-- once the save has loaded, set up today's challenges
	task.spawn(function()
		local t0 = os.clock()
		while player.Parent and player:GetAttribute("DataStatus") == nil and os.clock() - t0 < 30 do task.wait(1) end
		cache[player] = nil
		if player.Parent then load(player); store(player); lastKm = player:GetAttribute("DistanceKm") end
	end)
end
Players.PlayerAdded:Connect(watch)
for _, p in Players:GetPlayers() do task.spawn(watch, p) end
Players.PlayerRemoving:Connect(function(p) cache[p] = nil end)

fn.OnServerInvoke = function(player, action)
	if action == "Status" then
		if player:GetAttribute("DataStatus") == nil then return nil end
		return view(player)
	end
end
