-- LeaderboardServer: rankings for the leaderboard screens at the spawn plaza.
-- (25 Nov) the lists hold the top 100 (creator: "players can scroll down the leaderboard up till 100 players").
-- The server works out the top 100 lists and puts them in ReplicatedStorage.Leaderboards (one StringValue of JSON
-- per board + view, e.g. "Distance_AllTime"). StarterPlayerScripts.LeaderboardClient draws the screens, so each
-- player can tap ALL-TIME / THIS WEEK / THIS SERVER for themselves (otherwise it switches every 10 s).
-- Global rankings use OrderedDataStores: written about every 2 minutes per player, read every 90 seconds.
-- Players in the server always show their newest numbers straight away.
-- Also counts distance driven (DistanceKm) and time played (PlaySeconds); PlayerDataServer saves them.
-- To add a board: add an entry to BOARDS and a screen with that LeaderboardKey (SpawnPlazaBuilder).

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local STUDS_PER_KM = 3600 -- the speedometer shows 1 km/h for every stud per second
local WRITE_EVERY = 120
local READ_EVERY = 90
local SWITCH_EVERY = 8
local TOP = 100 -- how many places each list holds (100 is also the most one data store page can give)

local function commas(n)
	local s = tostring(math.floor(n))
	local r
	repeat s, r = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2") until r == 0
	return s
end

local function licenceCount(player)
	local set, n = {}, 0
	for code in string.gmatch(player:GetAttribute("Licences") or "", "[^,]+") do
		local cls = code:match("^(%w+)_") or code
		if not set[cls] then set[cls] = true; n += 1 end
	end
	return n
end

local BOARDS = {
	Distance = { title = "🚗 DISTANCE DRIVEN", views = { "AllTime", "Weekly", "Server" },
		get = function(p) return p:GetAttribute("DistanceKm") or 0 end,
		toStore = function(v) return math.floor(v * 10) end, fromStore = function(n) return n / 10 end,
		fmt = function(v) return string.format("%.1f km", v) end },
	PlayTime = { title = "⏰ TIME PLAYED", views = { "AllTime", "Weekly", "Server" },
		get = function(p) return p:GetAttribute("PlaySeconds") or 0 end,
		toStore = function(v) return math.floor(v) end, fromStore = function(n) return n end,
		fmt = function(s) if s < 3600 then return math.floor(s / 60) .. " min" end return string.format("%.1f h", s / 3600) end },
	Cash = { title = "💰 RICHEST DRIVERS", views = { "AllTime", "Server" },
		get = function(p) return p:GetAttribute("Money") or 0 end,
		toStore = function(v) return math.floor(v) end, fromStore = function(n) return n end,
		fmt = function(v) return "$" .. commas(v) end },
	-- (25 Nov) longest jump in Rustvale (StuntServer sets BestJump in metres); screens in Rustvale
	Jump = { title = "🚀 BIGGEST JUMP", views = { "AllTime", "Server" },
		get = function(p) return p:GetAttribute("BestJump") or 0 end,
		toStore = function(v) return math.floor(v * 10) end, fromStore = function(n) return n / 10 end,
		fmt = function(v) return string.format("%.1f m", v) end },
}
local VIEW_NAMES = { AllTime = "ALL-TIME", Weekly = "THIS WEEK", Server = "THIS SERVER" }

---------------------------------------------------------------- data stores
local function weekId() return math.floor((os.time() - 4 * 86400) / 604800) end -- weeks start on Monday (UTC)

local stores = {}
local function store(key, weekly)
	local name = "LB_" .. key .. (weekly and ("_W" .. weekId()) or "_All") .. "_v1"
	if stores[name] == nil then
		local ok, s = pcall(function() return DataStoreService:GetOrderedDataStore(name) end)
		stores[name] = ok and s or false
	end
	return stores[name] or nil
end

---------------------------------------------------------------- counting distance and time
local track = {} -- [player] = { joined, lastPos, dist, secs, weekPending = {key = store units}, sent = {key = value}, lastWrite }

local function addPlayer(p)
	track[p] = { joined = os.clock(), dist = 0, secs = 0, weekPending = {}, sent = {}, lastWrite = os.clock() }
end
Players.PlayerAdded:Connect(addPlayer)
for _, p in Players:GetPlayers() do addPlayer(p) end

-- don't count anything until the saved numbers have loaded (or the load gave up)
local function ready(p, t) return p:GetAttribute("DataStatus") ~= nil or os.clock() - t.joined > 20 end

local function flush(p, t)
	if t.dist > 0 then
		local km = t.dist / STUDS_PER_KM
		p:SetAttribute("DistanceKm", (p:GetAttribute("DistanceKm") or 0) + km)
		t.weekPending.Distance = (t.weekPending.Distance or 0) + km * 10
		t.dist = 0
	end
	if t.secs > 0 then
		p:SetAttribute("PlaySeconds", (p:GetAttribute("PlaySeconds") or 0) + t.secs)
		t.weekPending.PlayTime = (t.weekPending.PlayTime or 0) + t.secs
		t.secs = 0
	end
end

task.spawn(function()
	local n = 0
	while true do
		task.wait(1)
		n += 1
		for p, t in track do
			if p.Parent and ready(p, t) then
				t.secs += 1
				local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				local seat = hum and hum.SeatPart
				if seat and seat:IsA("VehicleSeat") then
					local pos = seat.Position
					if t.lastPos then
						local d = Vector3.new(pos.X - t.lastPos.X, 0, pos.Z - t.lastPos.Z).Magnitude
						-- (round 34b: fast cars count too - the old 200-studs-a-second cap dropped every second a
						--  supercar drove faster than 200 km/h; a jump much bigger than the car's speed is a teleport / reset)
						local sp = seat.AssemblyLinearVelocity.Magnitude
						-- (round 51) a flung or teleported car once added 8.5 billion km: count at most
						-- 150 studs a second (540 km/h, faster than any car) and nothing while the car flies wildly
						if sp < 200 and d < math.min(150, math.max(30, sp * 1.6 + 20)) then t.dist += d end
					end
					t.lastPos = pos
				else
					t.lastPos = nil
				end
				if n % 5 == 0 then flush(p, t) end -- (round 34b: every 5 s, so YOUR STATS and the boards agree)
			end
		end
	end
end)

---------------------------------------------------------------- writing scores
local function writePlayer(p, t)
	flush(p, t)
	t.lastWrite = os.clock()
	local id = tostring(p.UserId)
	if p.UserId <= 0 then return end -- Studio test players
	if p:GetAttribute("FreshTest") then return end -- (Studio "brand-new player" test: never touch the real boards)
	for key, b in BOARDS do
		local v = b.toStore(b.get(p))
		if v > 0 and v ~= t.sent[key] then
			local s = store(key, false)
			if s and pcall(function() s:SetAsync(id, v) end) then t.sent[key] = v end
		end
		local pend = t.weekPending[key] or 0
		local whole = math.floor(pend)
		if table.find(b.views, "Weekly") and whole >= 1 then
			local s = store(key, true)
			if s and pcall(function() s:IncrementAsync(id, whole) end) then t.weekPending[key] = pend - whole end
		end
	end
end

task.spawn(function()
	while true do
		task.wait(10)
		for p, t in track do
			if p.Parent and ready(p, t) and os.clock() - t.lastWrite > WRITE_EVERY then task.spawn(writePlayer, p, t) end
		end
	end
end)

Players.PlayerRemoving:Connect(function(p)
	local t = track[p]
	track[p] = nil
	if t and ready(p, t) then writePlayer(p, t) end
end)

game:BindToClose(function()
	local pending = 0
	for p, t in track do
		if ready(p, t) then
			pending += 1
			task.spawn(function() writePlayer(p, t); pending -= 1 end)
		end
	end
	local t0 = os.clock()
	while pending > 0 and os.clock() - t0 < 15 do task.wait(0.2) end
end)

---------------------------------------------------------------- reading the top 100
local cache = {} -- cache[key][view] = { {uid, value}, ... }
local names = {}

local function nameOf(uid)
	local p = Players:GetPlayerByUserId(uid)
	if p then names[uid] = p.Name; return p.Name end
	if names[uid] then return names[uid] end
	local ok, n = pcall(function() return Players:GetNameFromUserIdAsync(uid) end)
	names[uid] = ok and n or "Driver"
	return names[uid]
end

-- with 100 names per list, look the unknown ones up one at a time in the background (not 100 at once)
local wanted, queue = {}, {}
local function wantName(uid)
	if names[uid] or wanted[uid] then return end
	wanted[uid] = true
	table.insert(queue, uid)
end
task.spawn(function()
	while true do
		local uid = table.remove(queue, 1)
		if uid then nameOf(uid); task.wait(0.15) else task.wait(1) end
	end
end)

local function fetch(key, weekly)
	local s = store(key, weekly)
	if not s then return nil end
	local ok, pages = pcall(function() return s:GetSortedAsync(false, TOP) end)
	if not ok then return nil end
	local list = {}
	for _, e in pages:GetCurrentPage() do
		local uid = tonumber(e.key)
		if uid then table.insert(list, { uid = uid, value = e.value }); wantName(uid) end
	end
	return list
end

task.spawn(function()
	while true do
		for key, b in BOARDS do
			cache[key] = cache[key] or {}
			cache[key].AllTime = fetch(key, false) or cache[key].AllTime
			if table.find(b.views, "Weekly") then cache[key].Weekly = fetch(key, true) or cache[key].Weekly end
			task.wait(1)
		end
		task.wait(READ_EVERY)
	end
end)

-- the top 100 for one view, with the players in this server always up to date
local function topList(key, view)
	local b = BOARDS[key]
	local map = {}
	if view ~= "Server" then
		for _, e in (cache[key] and cache[key][view]) or {} do map[e.uid] = b.fromStore(e.value) end
	end
	for _, p in Players:GetPlayers() do
		local t = track[p]
		local v
		if view == "Weekly" then
			-- what's already stored this week + what hasn't been written yet
			local pend = t and b.fromStore(t.weekPending[key] or 0) or 0
			if t and key == "Distance" then pend += t.dist / STUDS_PER_KM end
			if t and key == "PlayTime" then pend += t.secs end
			v = (map[p.UserId] or 0) + pend
		else
			v = b.get(p)
			if t and key == "Distance" then v += t.dist / STUDS_PER_KM end
			if t and key == "PlayTime" then v += t.secs end
			-- (distance and time only ever go up: keep the bigger of saved / live. Money goes down when you buy
			--  something, so the richest list always shows a player's money right now - round 34b fix)
			if view == "AllTime" and key ~= "Cash" then v = math.max(v, map[p.UserId] or 0) end
		end
		if v > 0 then map[p.UserId] = v else map[p.UserId] = nil end
	end
	local list = {}
	for uid, v in map do if v > 0 then table.insert(list, { uid = uid, value = v }) end end
	table.sort(list, function(a, c) return a.value > c.value end)
	while #list > TOP do table.remove(list) end
	return list
end

---------------------------------------------------------------- sharing the lists with players
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local folder = ReplicatedStorage:FindFirstChild("Leaderboards") or Instance.new("Folder")
folder.Name = "Leaderboards"
folder.Parent = ReplicatedStorage

local function publish()
	for key, b in BOARDS do
		for _, view in b.views do
			local list = topList(key, view)
			local out = {}
			for i, e in list do
				local n = names[e.uid]
				if not n then
					local p = Players:GetPlayerByUserId(e.uid)
					n = p and p.Name or "Driver"
					wantName(e.uid)
				end
				out[i] = { u = e.uid, n = n, v = b.fmt(e.value) }
			end
			local json = HttpService:JSONEncode(out)
			local sv = folder:FindFirstChild(key .. "_" .. view)
			if not sv then
				sv = Instance.new("StringValue")
				sv.Name = key .. "_" .. view
				sv.Parent = folder
			end
			if sv.Value ~= json then sv.Value = json end
		end
	end
end

task.spawn(function()
	while true do
		local ok, err = pcall(publish)
		if not ok then warn("LeaderboardServer: " .. tostring(err)) end
		task.wait(4)
	end
end)
