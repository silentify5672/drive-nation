-- TimeTrialServer (2026-11-18): mountain time trials (Summit Sprint, Gorse Fell Climb, South Pike Climb).
--   * Drive through a START arch (workspace.TimeTrials) the right way and the clock starts. Hit every checkpoint
--     in order, then the FINISH arch. Routes: ReplicatedStorage.TimeTrialRoutes. Screen: TimeTrialClient.
--   * Ghost traffic: during a run, your car can't hit AI cars (collision group "TrialCar") and the AI cars look
--     see-through on your screen only. Everyone else sees and hits them as normal.
--   * Best times are saved on the player (BestTimes, JSON) and in an OrderedDataStore per trial for the boards.
--   * Rewards: first ever finish of a trial $2,000; a new personal best $500; every finish 30 XP.
--   * (27 Nov) Timberline Forest trials: a route may set cpRadius (smaller checkpoints, e.g. the mud bog) and
--     loop = true (the finish is back at the start arch); after a finish the same trial can't restart for 8 s.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local PhysicsService = game:GetService("PhysicsService")
local HttpService = game:GetService("HttpService")

local Routes = require(ReplicatedStorage:WaitForChild("TimeTrialRoutes"))
local Progression = require(ServerStorage:WaitForChild("Progression"))

local CP_RADIUS = 45 -- how close you must pass a checkpoint
local CP_TIMEOUT = 75 -- seconds allowed between checkpoints
local GATE_HALF = 16 -- half width of the start gate (from the road centre)

local remote = ReplicatedStorage:FindFirstChild("TimeTrial") or Instance.new("RemoteEvent")
remote.Name = "TimeTrial"
remote.Parent = ReplicatedStorage

pcall(function() PhysicsService:RegisterCollisionGroup("TrialCar") end)
for _, g in { "AITraffic", "AIGhost" } do
	pcall(function() PhysicsService:RegisterCollisionGroup(g) end)
	pcall(function() PhysicsService:CollisionGroupSetCollidable("TrialCar", g, false) end)
end

local byId = {}
for _, t in Routes do
	byId[t.id] = t
	t.right = CFrame.lookAt(t.start, t.start + t.startDir).RightVector
	t.centre = t.start + t.right * 6
end

local stores = {}
for _, t in Routes do
	pcall(function() stores[t.id] = DataStoreService:GetOrderedDataStore("TimeTrial_" .. t.id .. "_v1") end)
end

local runs = {} -- [player] = { t, startT, cp, lastCp, car, groups = {[part] = oldGroup} }
local lastS = {} -- [player] = { [trialId] = signed distance past the start line last frame }
local recent = {} -- [player] = { id = trial id, at = os.clock() } of the last finish (loop trials end at their start)

local function fmt(sec)
	return string.format("%d:%05.2f", sec // 60, sec % 60)
end

local function bestTimes(player)
	local ok, t = pcall(HttpService.JSONDecode, HttpService, player:GetAttribute("BestTimes") or "{}")
	return ok and type(t) == "table" and t or {}
end

---------------------------------------------------------------- ghost: the runner's car can't hit AI cars
local function ghostOn(run, player)
	run.groups = {}
	local function add(model)
		if not model then return end
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p.CollisionGroup ~= "TrialCar" then
				run.groups[p] = p.CollisionGroup
				p.CollisionGroup = "TrialCar"
			end
		end
	end
	add(run.car)
	add(player.Character)
end

local function ghostOff(run)
	for p, g in run.groups or {} do
		if p.Parent and p.CollisionGroup == "TrialCar" then p.CollisionGroup = g end
	end
	run.groups = nil
end

local function endRun(player, kind, data)
	local run = runs[player]
	if not run then return end
	runs[player] = nil
	ghostOff(run)
	if player.Parent then
		player:SetAttribute("TimeTrialId", nil)
		remote:FireClient(player, kind, data)
	end
end

---------------------------------------------------------------- boards (top 5 on each start arch)
local nameCache = {}
local function nameOf(userId)
	if nameCache[userId] then return nameCache[userId] end
	local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	nameCache[userId] = ok and n or ("Player " .. userId)
	return nameCache[userId]
end

local function refreshBoard(t)
	local store = stores[t.id]
	local folder = workspace:FindFirstChild("TimeTrials") and workspace.TimeTrials:FindFirstChild(t.id)
	local board = folder and folder:FindFirstChild("StartArch") and folder.StartArch:FindFirstChild("Board")
	if not (store and board) then return end
	local ok, pages = pcall(function() return store:GetSortedAsync(true, 5) end)
	if not ok then return end
	local rows = {}
	for i, e in pages:GetCurrentPage() do
		rows[i] = i .. ".  " .. fmt(e.value / 1000) .. "   " .. nameOf(tonumber(e.key) or 0)
	end
	for _, gui in board:GetChildren() do
		if gui:IsA("SurfaceGui") then
			for i = 1, 5 do
				local l = gui:FindFirstChild("Row" .. i)
				if l then l.Text = rows[i] or (i .. ".  —") end
			end
		end
	end
end

local boardDirty = {}
task.spawn(function()
	for _, t in Routes do task.spawn(refreshBoard, t) end
	local n = 0
	while true do
		task.wait(5)
		n += 5
		for _, t in Routes do
			if boardDirty[t.id] or n % 120 == 0 then
				boardDirty[t.id] = nil
				task.spawn(refreshBoard, t)
			end
		end
	end
end)

---------------------------------------------------------------- finishing
local function finish(player, run, now)
	local t = run.t
	local time = now - run.startT
	recent[player] = { id = t.id, at = now }
	-- too fast to be real (teleporting etc.): don't count it
	if time < t.len / 400 then
		endRun(player, "Fail", { reason = "That run didn't count" })
		return
	end
	local bests = bestTimes(player)
	local old = bests[t.id]
	local newBest = old == nil or time < old
	local loaded = player:GetAttribute("DataStatus") == "Loaded"
	if newBest and loaded then
		bests[t.id] = math.floor(time * 1000) / 1000
		player:SetAttribute("BestTimes", HttpService:JSONEncode(bests))
		local store = stores[t.id]
		if store then
			local ms = math.floor(time * 1000)
			task.spawn(function()
				pcall(function()
					store:UpdateAsync(tostring(player.UserId), function(cur)
						if cur == nil or ms < cur then return ms end
						return nil
					end)
				end)
				boardDirty[t.id] = true
			end)
		end
	end
	if loaded then
		-- (27 Nov) the $500 for a new best needs a real improvement (at least 2% faster), so shaving off
		-- hundredths run after run isn't a money farm; the new best time is still saved either way
		local bigBest = newBest and old ~= nil and time <= old * 0.98
		local cash = (old == nil and 2000 or 0) + (bigBest and 500 or 0)
		local reason = old == nil and "First " .. t.name .. " finish" or (newBest and "New best time" or "Time trial")
		Progression.reward(player, { cash = cash, xp = 30, reason = reason })
	end
	endRun(player, "Finish", { id = t.id, name = t.name, time = time, best = bests[t.id] or old, old = old, newBest = newBest })
end

---------------------------------------------------------------- main loop
local function driving(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if not (seat and seat:IsA("VehicleSeat")) then return nil end
	return seat
end

local function carOf(seat)
	local m = seat:FindFirstAncestorOfClass("Model")
	while m and m.Parent and m.Parent ~= workspace and m.Parent:IsA("Model") do m = m.Parent end
	return m
end

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local seat = driving(player)
		local run = runs[player]
		if run then
			if not seat or carOf(seat) ~= run.car then
				endRun(player, "Fail", { reason = "You left your car" })
				run = nil
			elseif now - run.lastCp > CP_TIMEOUT then
				endRun(player, "Fail", { reason = "Too slow, try again!" })
				run = nil
			else
				local target = run.t.cps[run.cp]
				if (seat.Position - target).Magnitude < (run.t.cpRadius or CP_RADIUS) then
					run.cp += 1
					run.lastCp = now
					if run.cp > #run.t.cps then
						finish(player, run, now)
						run = nil
					else
						remote:FireClient(player, "CP", { cp = run.cp, time = now - run.startT })
					end
				end
			end
		end
		-- crossing a start line (also restarts a run on the same trial)
		local ls = lastS[player]
		if not ls then ls = {}; lastS[player] = ls end
		if seat and player:GetAttribute("InTest") ~= true then
			local pos = seat.Position
			for _, t in Routes do
				local rel = pos - t.centre
				if math.abs(rel.X) < 120 and math.abs(rel.Z) < 120 then
					local s = rel:Dot(t.startDir)
					local prev = ls[t.id]
					ls[t.id] = s
					if prev and prev < 0 and s >= 0 and prev > -40 and math.abs(rel:Dot(t.right)) < GATE_HALF and math.abs(rel.Y) < 15
						and seat.AssemblyLinearVelocity:Dot(t.startDir) > 2
						and not (recent[player] and recent[player].id == t.id and now - recent[player].at < 8) then
						if runs[player] then endRun(player, "Restart", nil) end
						-- start time: the moment the line was crossed (between the two frames)
						local dt = math.max(1 / 240, now - (ls._t or now))
						local frac = prev / (prev - s)
						local nr = { t = t, startT = now - dt * (1 - frac), cp = 1, lastCp = now, car = carOf(seat) }
						runs[player] = nr
						ghostOn(nr, player)
						player:SetAttribute("TimeTrialId", t.id)
						remote:FireClient(player, "Start", { id = t.id, name = t.name, best = bestTimes(player)[t.id], count = #t.cps })
					end
				else
					ls[t.id] = nil
				end
			end
			ls._t = now
		else
			table.clear(ls)
		end
	end
end)

remote.OnServerEvent:Connect(function(player, action)
	if action == "Quit" then endRun(player, "Fail", { reason = "Time trial stopped", quiet = true }) end
end)

Players.PlayerRemoving:Connect(function(player)
	local run = runs[player]
	if run then ghostOff(run); runs[player] = nil end
	lastS[player] = nil
	recent[player] = nil
end)
