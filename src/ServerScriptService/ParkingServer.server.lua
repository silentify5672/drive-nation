-- ParkingServer (22 Nov 2026): parking challenges. Plan: claude/parking-challenges-plan.md
--   * Stop your own car on a blue P pad (workspace.ParkingChallenges) and the run starts. The target bay is your
--     car's size + a bit of room (ReplicatedStorage.ParkingSpots), so every car gets the same difficulty.
--   * Park with the whole car inside, facing the right way, stopped, then handbrake on (F).
--   * Everything is decided here: position, speed, handbrake, timer, cones, stars, money. ParkingClient only draws.
--   * Stars: 3 = under the fast time, no cones/cars touched, straight; 2 = under the slow time, at most 1 touch; 1 = in time.
--   * Cash once per spot every 5 minutes (saved, so rejoining doesn't reset it), XP every time; first 3 stars at a
--     spot pays the 3-star amount again once. Money only when the save is loaded.
--   * While you park, AI cars can't hit your car (same collision group as the time trials).
--   * Fires ServerStorage.ParkingEvent(player, spotId, stars, info) for ChallengeServer and BadgeServer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local PhysicsService = game:GetService("PhysicsService")

local M = require(ReplicatedStorage:WaitForChild("ParkingSpots"))
local Progression = require(ServerStorage:WaitForChild("Progression"))

local V = Vector3.new
local PAD_R = 5.5 -- how close to the middle of the pad the car must stop
local FAR = 90 -- drive further than this from the bay and the run ends
-- (3 Dec, creator's friend: "can't finish the parking challenge despite being in the box") a little more forgiving,
-- and the hints now repeat and say which way to move (before, each hint showed once and then nothing)
local ANGLE_OK = 20 -- degrees: parked this straight or better counts (was 15)
local EDGE = 0.8 -- the car may stick out of the bay by this much (wheels on the line) (was 0.25)
local HINT_GAP = 4 -- seconds before the same hint shows again
local HOLD = 0.6 -- seconds stopped inside before the handbrake finishes it
local RETRY = 3 -- seconds between runs

local remote = ReplicatedStorage:FindFirstChild("Parking") or Instance.new("RemoteEvent")
remote.Name = "Parking"
remote.Parent = ReplicatedStorage
local event = ServerStorage:FindFirstChild("ParkingEvent") or Instance.new("BindableEvent")
event.Name = "ParkingEvent"
event.Parent = ServerStorage

pcall(function() PhysicsService:RegisterCollisionGroup("TrialCar") end)
for _, g in { "AITraffic", "AIGhost" } do
	pcall(function() PhysicsService:RegisterCollisionGroup(g) end)
	pcall(function() PhysicsService:CollisionGroupSetCollidable("TrialCar", g, false) end)
end

local folder = workspace:WaitForChild("ParkingChallenges", 30)

local function flat(v) return V(v.X, 0, v.Z) end

---------------------------------------------------------------- props per spot: cones and the parked cars round the bay
local props = {} -- [id] = { cones = { {model, home} }, cars = { {cf, size, name} } }
local function carBox(m)
	if not m then return nil end
	local cf, size = m:GetBoundingBox()
	return { cf = cf, size = size, name = m.Name }
end
for _, s in M.Spots do
	local p = { cones = {}, cars = {} }
	local f = folder and folder:FindFirstChild(s.id)
	if f then
		for _, c in f:GetChildren() do
			if c:IsA("Model") and c.Name:sub(1, 5) == "Cone_" then table.insert(p.cones, { model = c, home = c:GetAttribute("Home") or c:GetPivot() }) end
		end
	end
	local pv = workspace:FindFirstChild("Town") and workspace.Town:FindFirstChild("ParkedVehicles")
	local names = ({
		Visitor = { "OfficeVisitorCar_6", "OfficeVisitorCar_5" },
		HighStreet = { "ParkedCar_9" },
	})[s.id]
	for _, n in names or {} do
		local b = carBox(pv and pv:FindFirstChild(n))
		if b then table.insert(p.cars, b) end
	end
	if s.id == "HighStreet" then
		local b = carBox(f and f:FindFirstChild("GapCar"))
		if b then table.insert(p.cars, b) end
	end
	if s.id == "CountryClub" then
		table.insert(p.cars, carBox(f and f:FindFirstChild("ValetCar")))
		local cp = workspace.Highcrest.Houses.CountryClub.Site.CarPark
		table.insert(p.cars, carBox(cp:FindFirstChild("DisplayCar_Cascade")))
	end
	props[s.id] = p
end

---------------------------------------------------------------- the car's real size (body, without the mirrors)
local fpCache = setmetatable({}, { __mode = "k" })
local function footprint(car)
	if fpCache[car] then return fpCache[car] end
	local ch = car:FindFirstChild("Chassis")
	local body = car:FindFirstChild("Body")
	if not (ch and body) then return nil end
	local mnX, mxX, mnZ, mxZ = math.huge, -math.huge, math.huge, -math.huge
	for _, p in body:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 and not p.Name:find("Mirror") then
			local cf = ch.CFrame:ToObjectSpace(p.CFrame)
			local s = p.Size / 2
			for _, dx in { -1, 1 } do for _, dy in { -1, 1 } do for _, dz in { -1, 1 } do
				local q = cf * V(dx * s.X, dy * s.Y, dz * s.Z)
				mnX = math.min(mnX, q.X); mxX = math.max(mxX, q.X); mnZ = math.min(mnZ, q.Z); mxZ = math.max(mxZ, q.Z)
			end end end
		end
	end
	if mnX == math.huge then return nil end
	-- body meshes include the door mirrors: use the wheels (+ a little) when that's narrower
	local wheelX, n = 0, 0
	for _, p in car:GetDescendants() do
		if p:IsA("BasePart") and p.Name:match("^Wheel_[FR]%a+$") then
			n += 1
			local cf = ch.CFrame:ToObjectSpace(p.CFrame)
			wheelX = math.max(wheelX, math.abs(cf.X) + math.min(p.Size.X, p.Size.Y, p.Size.Z) / 2)
		end
	end
	local w = mxX - mnX
	if n > 0 then w = math.min(w, wheelX * 2 + 1.2) end
	local fp = { w = w, l = mxZ - mnZ, cx = (mnX + mxX) / 2, cz = (mnZ + mxZ) / 2 }
	fpCache[car] = fp
	return fp
end

---------------------------------------------------------------- saved progress (player attribute ParkData, JSON)
local function getData(player)
	local ok, t = pcall(HttpService.JSONDecode, HttpService, player:GetAttribute("ParkData") or "{}")
	t = ok and type(t) == "table" and t or {}
	t.best = type(t.best) == "table" and t.best or {}
	t.paid = type(t.paid) == "table" and t.paid or {}
	t.first = type(t.first) == "table" and t.first or {}
	t.count = tonumber(t.count) or 0
	t.perfect = tonumber(t.perfect) or 0
	t.parallel3 = tonumber(t.parallel3) or 0
	return t
end
local function setData(player, t)
	player:SetAttribute("ParkData", HttpService:JSONEncode(t))
end
local function loaded(player) return player:GetAttribute("DataStatus") == "Loaded" end
local function cooldownLeft(player, id)
	local paid = getData(player).paid[id]
	return math.max(0, (tonumber(paid) or 0) + M.COOLDOWN - os.time())
end

---------------------------------------------------------------- helpers
local function driverSeat(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if seat and seat:IsA("VehicleSeat") then return seat end
	return nil
end
local function carOf(seat)
	local m = seat:FindFirstAncestorOfClass("Model")
	while m and m.Parent and m.Parent ~= workspace and m.Parent:IsA("Model") do m = m.Parent end
	return m
end
-- is this part a vehicle or a person? (the only things that make a bay "taken")
local function isVehicleOrPerson(p)
	local m = p:FindFirstAncestorOfClass("Model")
	while m do
		if m:FindFirstChildOfClass("Humanoid") or m:FindFirstChildWhichIsA("VehicleSeat", true) or m:GetAttribute("AITraffic") then return true end
		m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model") or nil
	end
	local tf = workspace:FindFirstChild("TrafficCars")
	return tf ~= nil and p:IsDescendantOf(tf)
end

local runs = {} -- [player] = run
local busy = {} -- [spot id] = player
local lastEnd = {} -- [player] = os.clock()
local padState = {} -- [player] = { id, still, told }
local mustLeave = {} -- [player] = spot id: after a run ends you drive off that pad before it can start again

local function ghost(run, on)
	if on then
		run.groups = {}
		for _, m in { run.car, run.player.Character } do
			if m then
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") and p.CollisionGroup ~= "TrialCar" then run.groups[p] = p.CollisionGroup; p.CollisionGroup = "TrialCar" end
				end
			end
		end
	else
		for p, g in run.groups or {} do if p.Parent and p.CollisionGroup == "TrialCar" then p.CollisionGroup = g end end
		run.groups = nil
	end
end

local function resetProps(id)
	for _, c in props[id].cones do
		if c.model.Parent then c.model:PivotTo(c.home) end
		c.down = nil
	end
end

local function endRun(player, kind, data)
	local run = runs[player]
	if not run then return end
	runs[player] = nil
	if busy[run.spot.id] == player then busy[run.spot.id] = nil end
	ghost(run, false)
	lastEnd[player] = os.clock()
	mustLeave[player] = run.spot.id
	local id = run.spot.id
	task.delay(2.5, function() if not busy[id] then resetProps(id) end end)
	if player.Parent then
		player:SetAttribute("ParkingSpot", nil)
		remote:FireClient(player, kind, data)
	end
end

local function msg(player, text)
	remote:FireClient(player, "Msg", { text = text })
end
-- a hint that can show again after HINT_GAP seconds (only one hint at a time)
local function hint(player, run, text)
	local now = os.clock()
	if run.hintText == text and now - (run.hintAt or 0) < HINT_GAP then return end
	if run.hintText ~= text and now - (run.hintAt or 0) < 1.5 then return end
	run.hintText, run.hintAt = text, now
	msg(player, text)
end

---------------------------------------------------------------- start
local function tryStart(player, spot, car, ch)
	if os.clock() - (lastEnd[player] or 0) < RETRY then return false end
	if car:GetAttribute("OwnerUserId") ~= player.UserId then return "Use your own car for parking challenges." end
	if car:GetAttribute("TestDrive") then return "Not in a test drive car. Use one of your own cars." end
	if player:GetAttribute("InTest") == true or player:GetAttribute("TimeTrialId") ~= nil then return false end
	if busy[spot.id] and busy[spot.id] ~= player and busy[spot.id].Parent then return "Someone is using this spot. Try again soon." end
	local fp = footprint(car)
	if not fp then return false end
	local cf, w, l = M.target(spot, fp.w, fp.l)
	if not cf then return "Your car is too big for this spot. Try a smaller car!" end
	-- something already standing in the bay? (another car or a person)
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = { car, player.Character, folder }
	for _, p in workspace:GetPartBoundsInBox(cf + V(0, 2.5, 0), V(math.max(1, w - 0.6), 3.5, math.max(1, l - 0.6)), op) do
		if isVehicleOrPerson(p) then return "Something is in the bay. Try again soon." end
	end
	local run = {
		player = player, spot = spot, car = car, ch = ch, fp = fp, cf = cf, w = w, l = l,
		t0 = os.clock(), gate = 1, touches = 0, carsHit = {}, still = 0, hinted = {},
		startDist = (flat(ch.Position) - flat(cf.Position)).Magnitude,
	}
	runs[player] = run
	busy[spot.id] = player
	ghost(run, true)
	player:SetAttribute("ParkingSpot", spot.id)
	local d = getData(player)
	local gates = {}
	for _, g in spot.gates or {} do table.insert(gates, { pos = g.pos, size = g.size }) end
	remote:FireClient(player, "Start", {
		id = spot.id, cf = cf, w = w, l = l, gates = gates, times = spot.times, best = d.best[spot.id],
		cooldown = loaded(player) and cooldownLeft(player, spot.id) or 0,
	})
	return true
end

---------------------------------------------------------------- finish
local function finish(player, run, angle)
	local spot = run.spot
	local secs = os.clock() - run.t0
	-- faster than a car could really do it (teleporting): doesn't count
	if secs < math.max(2.5, run.startDist / 70) then
		endRun(player, "Fail", { reason = "That one didn't count. Try again!" })
		return
	end
	local stars = M.stars(spot, secs, run.touches, angle)
	local cash, bonus, left = 0, 0, 0
	local gotCash, gotXp = 0, 0
	local newBest, best = false, nil
	if loaded(player) then
		local d = getData(player)
		left = math.max(0, (tonumber(d.paid[spot.id]) or 0) + M.COOLDOWN - os.time())
		if left == 0 then
			cash = M.PAY[spot.diff][4 - stars]
			d.paid[spot.id] = os.time()
		end
		if stars == 3 and not d.first[spot.id] then
			bonus = M.PAY[spot.diff][1]
			d.first[spot.id] = true
		end
		local old = d.best[spot.id]
		if type(old) ~= "table" or stars > (old.s or 0) or (stars == (old.s or 0) and secs < (old.t or math.huge)) then
			newBest = type(old) == "table"
			d.best[spot.id] = { s = stars, t = math.floor(secs * 10) / 10 }
		end
		best = d.best[spot.id]
		d.count += 1
		if stars == 3 then d.perfect += 1 end
		if stars == 3 and spot.side then d.parallel3 += 1 end
		setData(player, d)
		gotCash, gotXp = Progression.reward(player, { cash = cash + bonus, xp = M.XP[spot.diff], reason = "Parking", friends = true, quiet = true })
		event:Fire(player, spot.id, stars, { count = d.count, perfect = d.perfect, parallel3 = d.parallel3, parallel = spot.side ~= nil })
	end
	endRun(player, "Done", {
		id = spot.id, stars = stars, time = secs, touches = run.touches, angle = angle,
		cash = gotCash, xp = gotXp, bonus = bonus > 0, cooldown = (cash == 0 and loaded(player)) and left or 0,
		best = best, newBest = newBest, saved = loaded(player),
	})
end

---------------------------------------------------------------- every tick of a run
local function touching(run, cf, size)
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { run.car }
	return #workspace:GetPartBoundsInBox(cf, size, op) > 0
end

local function tickRun(player, run, seat, dt)
	local spot = run.spot
	local car, ch = run.car, run.ch
	if not (car.Parent and ch.Parent) then
		endRun(player, "Fail", { reason = "Your car was reset." })
		return
	end
	if not seat or carOf(seat) ~= car then
		endRun(player, "Fail", { reason = "You left your car." })
		return
	end
	if player:GetAttribute("InTest") == true or player:GetAttribute("TimeTrialId") ~= nil then
		endRun(player, "Fail", { quiet = true })
		return
	end
	local secs = os.clock() - run.t0
	if secs > spot.times[3] then
		endRun(player, "Fail", { reason = "Out of time! Try again." })
		return
	end
	local ccf = ch.CFrame * CFrame.new(run.fp.cx, 0, run.fp.cz) -- the middle of the car's body
	if (flat(ccf.Position) - flat(run.cf.Position)).Magnitude > FAR then
		endRun(player, "Fail", { reason = "You drove too far away." })
		return
	end
	-- cones: touch one and it tips over (counts once)
	for _, c in props[spot.id].cones do
		if not c.down and c.model.Parent then
			local cf, size = c.model:GetBoundingBox()
			if touching(run, cf, size + V(0.3, 0, 0.3)) then
				c.down = true
				run.touches += 1
				local away = flat(cf.Position - ccf.Position)
				away = away.Magnitude > 0.1 and away.Unit or V(1, 0, 0)
				local axis = away:Cross(V(0, 1, 0))
				c.model:PivotTo(CFrame.new(c.home.Position + away * 1.2) * CFrame.fromAxisAngle(axis, -math.rad(80)) * (c.home - c.home.Position))
				remote:FireClient(player, "Touch", { touches = run.touches, what = "cone" })
			end
		end
	end
	-- the parked cars round the bay: a bump counts once per car
	for _, b in props[spot.id].cars do
		if not run.carsHit[b.name] and touching(run, b.cf, b.size + V(0.3, 0.3, 0.3)) then
			run.carsHit[b.name] = true
			run.touches += 1
			remote:FireClient(player, "Touch", { touches = run.touches, what = "car" })
		end
	end
	-- the weave: the middle of the car must pass through each gate in order
	local gates = spot.gates
	if gates and run.gate <= #gates then
		local g = gates[run.gate]
		local d = ccf.Position - g.pos
		if math.abs(d.X) <= g.size.X / 2 and math.abs(d.Z) <= g.size.Y / 2 then
			run.gate += 1
			remote:FireClient(player, "Gate", { gate = run.gate })
		end
		run.still = 0
		return
	end
	-- parked? every corner of the car inside the bay, facing the right way, stopped
	local inside = true
	local outX, outZ = 0, 0 -- how far (and which way, in the bay's own directions) the worst corner sticks out
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local p = ccf * V(sx * run.fp.w / 2, 0, sz * run.fp.l / 2)
			local l = run.cf:PointToObjectSpace(p)
			local ox = math.abs(l.X) - (run.w / 2 + EDGE)
			local oz = math.abs(l.Z) - (run.l / 2 + EDGE)
			if ox > 0 or oz > 0 then inside = false end
			if ox > math.abs(outX) then outX = ox * math.sign(l.X) end
			if oz > math.abs(outZ) then outZ = oz * math.sign(l.Z) end
		end
	end
	local look = flat(ch.CFrame.LookVector)
	look = look.Magnitude > 0.05 and look.Unit or spot.face
	local dot = look:Dot(spot.face)
	local wrongWay = not spot.both and dot < 0
	if spot.both then dot = math.abs(dot) end
	local angle = math.deg(math.acos(math.clamp(dot, -1, 1)))
	local speed = flat(ch.AssemblyLinearVelocity).Magnitude
	if inside and speed < 0.6 then
		if wrongWay then
			hint(player, run, spot.anchor == "back" and "Wrong way round! Reverse in." or "Wrong way round! Drive in forwards.")
			run.still = 0
			return
		end
		if angle > ANGLE_OK then
			hint(player, run, "Straighten up a bit.")
			run.still = 0
			return
		end
		run.still += dt
		if run.still >= HOLD then
			if car:GetAttribute("Handbrake") == true then
				finish(player, run, angle)
			else
				hint(player, run, "Nice! Now put the handbrake on.")
			end
		end
	else
		run.still = 0
		-- stopped close to the bay but a bit out: say which way to move (in the car's own directions)
		local near = (flat(ccf.Position) - flat(run.cf.Position)).Magnitude < math.max(run.w, run.l)
		if not inside and near and speed < 0.6 then
			run.outStill = (run.outStill or 0) + dt
			if run.outStill >= 1 and angle > 8 and not wrongWay then
				-- crooked: moving won't help, straightening will
				hint(player, run, "Straighten up a bit.")
			elseif run.outStill >= 1 then
				-- the way the stuck-out corner points, turned into the car's view (forward / back / left / right)
				-- (the bay's local +Z is world -LookVector)
				local axis = math.abs(outZ) >= math.abs(outX) and run.cf:VectorToWorldSpace(V(0, 0, math.sign(outZ))) or run.cf:VectorToWorldSpace(V(math.sign(outX), 0, 0))
				local f = axis:Dot(flat(ch.CFrame.LookVector).Unit)
				local r = axis:Dot(flat(ch.CFrame.RightVector).Unit)
				local text
				if math.abs(f) >= math.abs(r) then
					text = f > 0 and "Almost! Back up a little." or "Almost! Pull forward a little."
				else
					text = r > 0 and "Almost! Move a little to the left." or "Almost! Move a little to the right."
				end
				hint(player, run, text)
			end
		else
			run.outStill = 0
		end
	end
end

---------------------------------------------------------------- main loop (10 times a second)
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then return end
	dt = acc
	acc = 0
	for _, player in Players:GetPlayers() do
		local seat = driverSeat(player)
		local run = runs[player]
		if run then
			local ok, err = pcall(tickRun, player, run, seat, dt)
			if not ok then warn("ParkingServer: " .. tostring(err)); endRun(player, "Fail", { reason = "Something went wrong. Try again." }) end
		elseif seat and seat.Name == "DriverSeat" then
			local car = carOf(seat)
			local ch = car and car:FindFirstChild("Chassis")
			local st = padState[player]
			local on = nil
			if ch then
				local pos = ch.Position
				for _, s in M.Spots do
					if (flat(pos) - flat(s.pad)).Magnitude < PAD_R and math.abs(pos.Y - s.pad.Y) < 8 then on = s break end
				end
			end
			if mustLeave[player] and (not on or on.id ~= mustLeave[player]) then mustLeave[player] = nil end
			if on and on.id == mustLeave[player] then on = nil end
			if on then
				if not st or st.id ~= on.id then st = { id = on.id, still = 0 }; padState[player] = st end
				if flat(ch.AssemblyLinearVelocity).Magnitude < 1.2 then st.still += dt else st.still = 0 end
				if st.still >= 0.5 and not st.told then
					local r = tryStart(player, on, car, ch)
					if r == true then padState[player] = nil
					elseif type(r) == "string" then st.told = true; msg(player, r) end
				end
			else
				padState[player] = nil
			end
		else
			padState[player] = nil
		end
	end
end)

remote.OnServerEvent:Connect(function(player, action)
	if action == "Quit" then endRun(player, "Fail", { quiet = true }) end
end)

Players.PlayerRemoving:Connect(function(player)
	local run = runs[player]
	if run then
		runs[player] = nil
		if busy[run.spot.id] == player then busy[run.spot.id] = nil end
		ghost(run, false)
		task.delay(1, function() if not busy[run.spot.id] then resetProps(run.spot.id) end end)
	end
	lastEnd[player] = nil
	padState[player] = nil
	mustLeave[player] = nil
end)

-- Studio test helper: ServerStorage.ParkingTest:Invoke(player, "start", spotId) starts a run where the car is.
local testFn = ServerStorage:FindFirstChild("ParkingTest") or Instance.new("BindableFunction")
testFn.Name = "ParkingTest"
testFn.Parent = ServerStorage
testFn.OnInvoke = function(player, action, id)
	if not RunService:IsStudio() then return "studio only" end
	if action == "start" then
		local seat = driverSeat(player)
		if not seat then return "not driving" end
		local car = carOf(seat)
		lastEnd[player] = 0
		mustLeave[player] = nil
		return tryStart(player, M.ById[id], car, car:FindFirstChild("Chassis"))
	elseif action == "run" then
		local r = runs[player]
		return r and { id = r.spot.id, w = r.w, l = r.l, cf = r.cf, gate = r.gate, touches = r.touches, t = os.clock() - r.t0, fp = r.fp } or nil
	elseif action == "age" then
		-- pretend the run started N seconds ago (to test star times without waiting)
		local r = runs[player]
		if r then r.t0 -= id end
		return r ~= nil
	end
end
