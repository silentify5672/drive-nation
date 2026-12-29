-- TrafficServer: the AI cars that drive around near players (the "real" traffic you can bump into).
--
-- * Cars follow the lane map (ReplicatedStorage.Traffic.RoadGraph): keep left, slow for bends, stop at red lights,
--   stop at stop lines, give way, keep a gap to whatever is in front (AI cars, players' cars, people), signal before turns.
-- * Each car is a real physics body pushed along by a LinearVelocity with LIMITED force, so if a player hits one
--   it gets shoved and spun like a real car, then steers itself back onto its lane.
-- * Cars spawn 220-380 studs from players and are removed when no player is within 460 studs.
-- * How many: workspace attribute TrafficLevel (admin panel) and each player's own TrafficPref (Off/Low/Medium/High).
-- Far-away traffic is drawn by each player's computer (StarterPlayerScripts.TrafficClient), not here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local Graph = require(ReplicatedStorage:WaitForChild("Traffic"):WaitForChild("RoadGraph"))
local POS, NXT, LIMIT, CTRL, KIND = Graph.pos, Graph.nxt, Graph.limit, Graph.ctrl, Graph.kind
local TEMPLATES = game.ServerStorage:WaitForChild("TrafficCars")
local PedState = require(game.ServerStorage:WaitForChild("PedestrianState")) -- people walking (AI cars stop for them)

local V = Vector3.new
local function flat(v) return V(v.X, 0, v.Z) end

-- settings
-- (round 47, creator 2026-11-17: cars popped up too close on the highway) new cars appear 480-760 studs away,
-- out of reach of a quick look ahead; the counts went up so about as many are close by as before
-- (creator 2026-11-17: "slightly decreasing the amount of cars ... reduce the lag") about 28% fewer than before (9 / 18 / 30)
local PER_PLAYER = { Off = 0, Low = 7, Medium = 13, High = 21 } -- AI cars around each player
local MAX_TOTAL = 45 -- (2026-11-18, creator: less rubber-banding on mid phones; servers are 15 players now) was 60
local SPAWN_MIN, SPAWN_MAX, DESPAWN = 480, 760, 860
local ORDER = { Off = 0, Low = 1, Medium = 2, High = 3 }
if workspace:GetAttribute("TrafficLevel") == nil then workspace:SetAttribute("TrafficLevel", "Medium") end

-- player's own setting (saved by PlayerDataServer)
local prefEvent = ReplicatedStorage.Traffic:FindFirstChild("SetTrafficPref") or Instance.new("RemoteEvent")
prefEvent.Name = "SetTrafficPref"
prefEvent.Parent = ReplicatedStorage.Traffic
prefEvent.OnServerEvent:Connect(function(player, level, why)
	if not ORDER[level] then return end
	-- (2026-11-17, phone lag) a phone's first visit starts on Low; only once, so the player's own pick is kept
	if why == "phoneDefault" then
		if player:GetAttribute("PhoneTrafficSet") == true then return end
		player:SetAttribute("PhoneTrafficSet", true)
		if ORDER[player:GetAttribute("TrafficPref") or "Medium"] > ORDER.Low then player:SetAttribute("TrafficPref", "Low") end
		return
	end
	player:SetAttribute("PhoneTrafficSet", true)
	player:SetAttribute("TrafficPref", level)
end)

local folder = workspace:FindFirstChild("TrafficCars") or Instance.new("Folder")
folder.Name = "TrafficCars"
folder.Parent = workspace
-- AI cars don't physically catch on the town's parked cars (the lanes already steer around them;
-- in the tightest spots this stops a tiny scrape from jamming the street). Players are unaffected.
local PhysicsService = game:GetService("PhysicsService")
pcall(function() PhysicsService:RegisterCollisionGroup("AITraffic") end)
pcall(function() PhysicsService:RegisterCollisionGroup("ParkedCars") end)
pcall(function() PhysicsService:CollisionGroupSetCollidable("AITraffic", "ParkedCars", false) end)
-- AI cars bump into each other like real cars (they used to pass through each other). Flinging is stopped
-- in the drive step instead (no lift while airborne, upward speed capped), merging cars take turns
-- (mergeYield) and new cars on fast roads only appear with plenty of room in front of them (freeSpot).
pcall(function() PhysicsService:CollisionGroupSetCollidable("AITraffic", "AITraffic", true) end)
-- "ghost" for a few seconds: two AI cars wedged into each other (tight bends, junctions) that backing up
-- didn't free drive through each other for a moment instead of jamming the road
pcall(function() PhysicsService:RegisterCollisionGroup("AIGhost") end)
pcall(function() PhysicsService:CollisionGroupSetCollidable("AIGhost", "AITraffic", false) end)
pcall(function() PhysicsService:CollisionGroupSetCollidable("AIGhost", "AIGhost", false) end)
pcall(function() PhysicsService:CollisionGroupSetCollidable("AIGhost", "ParkedCars", false) end)
-- AI cars don't touch the terrain (creator 2026-11-14: mountain jams). They already float at road height by
-- feeling the ground with rays (groundFit); the mountain roads are terrain, and its small steps and banked
-- edges caught the low, invisible body box and wedged cars on hairpins and at junctions. Everything else
-- (players, their cars, people) still stands on the terrain as before.
pcall(function() PhysicsService:RegisterCollisionGroup("TerrainGround") end)
pcall(function() workspace.Terrain.CollisionGroup = "TerrainGround" end)
pcall(function() PhysicsService:CollisionGroupSetCollidable("AITraffic", "TerrainGround", false) end)
pcall(function() PhysicsService:CollisionGroupSetCollidable("AIGhost", "TerrainGround", false) end)
-- AI cars don't touch the mountain roads' stone walls, parapets, bridge sides or tunnel portals either
-- (2026-11-14, a friend's pictures: a van wedged against the river-bridge parapet, cars caught on the walls
-- round hairpins). They follow their lane exactly, so the walls only ever trapped them; players still hit them.
pcall(function() PhysicsService:RegisterCollisionGroup("RoadEdges") end)
pcall(function() PhysicsService:CollisionGroupSetCollidable("AITraffic", "RoadEdges", false) end)
pcall(function() PhysicsService:CollisionGroupSetCollidable("AIGhost", "RoadEdges", false) end)
task.spawn(function()
	local mtn = workspace:FindFirstChild("Roads") and workspace.Roads:FindFirstChild("Mountains")
	if not mtn then return end
	local n = 0
	for _, d in mtn:GetDescendants() do
		if d:IsA("BasePart") and d.CanCollide and not d.Name:match("^Seg_") and not d.Name:match("^Patch") then
			d.CollisionGroup = "RoadEdges"
			n += 1
			if n % 2000 == 0 then task.wait() end
		end
	end
end)
local parked = workspace:FindFirstChild("Town") and workspace.Town:FindFirstChild("ParkedVehicles")
if parked then
	for _, d in parked:GetDescendants() do if d:IsA("BasePart") then d.CollisionGroup = "ParkedCars" end end
end
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.FilterDescendantsInstances = { folder }
rayParams.RespectCanCollide = true
-- (round 34b, creator's pictures: AI cars sitting on top of a stone wall and a lookout wall) the ground rays
-- that hold the cars at road height ignore walls, parapets and other road edges (group "AIRay" = everything
-- except RoadEdges), so a car whose body brushes a wall on a tight bend stays on the road instead of riding up
pcall(function() PhysicsService:RegisterCollisionGroup("AIRay") end)
pcall(function() PhysicsService:CollisionGroupSetCollidable("AIRay", "RoadEdges", false) end)
pcall(function() PhysicsService:CollisionGroupSetCollidable("AIRay", "ParkedCars", true) end)
rayParams.CollisionGroup = "AIRay"

---------------------------------------------------------------- lane map helpers
local count = Graph.count
-- how many steps until a dead end (cars avoid lanes that lead into one)
local deadSoon = {}
do
	local prev = {}
	for i = 1, count do prev[i] = {} end
	for i = 1, count do for _, j in NXT[i] do table.insert(prev[j], i) end end
	local frontier = {}
	for i = 1, count do if #NXT[i] == 0 then deadSoon[i] = 0; table.insert(frontier, i) end end
	for step = 1, 30 do
		local nf = {}
		for _, i in frontier do
			for _, p in prev[i] do
				-- only counts if every way out of p leads to the dead end
				local all = true
				for _, q in NXT[p] do if deadSoon[q] == nil then all = false end end
				if all and deadSoon[p] == nil then deadSoon[p] = step; table.insert(nf, p) end
			end
		end
		frontier = nf
	end
end

-- traffic lights used by the map
local signalOf = {}
for i, c in CTRL do
	if c:sub(1, 2) == "L:" then
		local inst = game
		for part in c:sub(3):gmatch("[^%.]+") do
			if inst == game then inst = (part == "Workspace") and workspace or game:FindFirstChild(part) else inst = inst and inst:FindFirstChild(part) end
		end
		signalOf[i] = inst
	end
end

-- narrow bits: where the lane going the other way is too close for two cars to pass
-- (usually next to parked cars). Each narrow bit gets a group id; a car only drives in
-- if nobody is coming the other way through it, otherwise it waits before it at the side.
local NARROW_GAP = 7.4
local groupOf, sideOf = {}, {}
local narrowCount, groupCount = 0, 0
do
	local dirOf = {}
	local grid = {}
	local GC = 16
	for i = 1, count do
		-- lane direction measured over ~10 studs (very short links at piece joins point anywhere)
		local n = NXT[i][1]
		local hops = 0
		while n and flat(POS[n] - POS[i]).Magnitude < 8 and hops < 4 do n = NXT[n][1]; hops += 1 end
		if n and KIND[i] == nil then
			local d = flat(POS[n] - POS[i])
			if d.Magnitude > 6 then
				dirOf[i] = d.Unit
				local k = math.floor(POS[i].X / GC) .. "," .. math.floor(POS[i].Z / GC)
				grid[k] = grid[k] or {}
				table.insert(grid[k], i)
			end
		end
	end
	-- (2026-11-17, messy staggered junction at (-405, 78)) lanes squeeze together at a junction mouth; that is not a
	-- single-lane bit. Treating it as one made cars turning in wait in the middle of the main road. Nodes within
	-- 16 studs of a turn path are left out (the crossing check looks after the junction itself).
	local nearJ = {}
	do
		local jg = {}
		for i = 1, count do
			local k = KIND[i]
			if k == "junction" or k == "enter" or k == "exit" then
				local key = math.floor(POS[i].X / GC) .. "," .. math.floor(POS[i].Z / GC)
				jg[key] = jg[key] or {}
				table.insert(jg[key], i)
			end
		end
		for i in dirOf do
			local p = POS[i]
			local gx, gz = math.floor(p.X / GC), math.floor(p.Z / GC)
			for ox = -1, 1 do for oz = -1, 1 do
				for _, j in jg[(gx + ox) .. "," .. (gz + oz)] or {} do
					if flat(POS[j] - p).Magnitude < 16 and math.abs(POS[j].Y - p.Y) < 3 then nearJ[i] = true end
				end
			end end
		end
	end
	local opp = {} -- i -> list of close nodes going the other way
	for i, d in dirOf do
		if nearJ[i] then continue end
		local p = POS[i]
		local gx, gz = math.floor(p.X / GC), math.floor(p.Z / GC)
		for ox = -1, 1 do for oz = -1, 1 do
			for _, j in grid[(gx + ox) .. "," .. (gz + oz)] or {} do
				if j ~= i and d:Dot(dirOf[j]) < -0.7 and math.abs(POS[j].Y - p.Y) < 3 then
					local rel = flat(POS[j] - p)
					local lat = math.abs(rel.X * d.Z - rel.Z * d.X)
					if lat < NARROW_GAP and math.abs(rel:Dot(d)) < 9 then
						opp[i] = opp[i] or {}
						table.insert(opp[i], j)
					end
				end
			end
		end end
	end
	-- join narrow nodes into groups (along the lane = same side, across = other side)
	for start in opp do
		if not groupOf[start] then
			groupCount += 1
			local g = groupCount
			groupOf[start], sideOf[start] = g, 1
			local stack = { start }
			while #stack > 0 do
				local i = table.remove(stack)
				narrowCount += 1
				local function visit(j, side)
					if opp[j] and not groupOf[j] then groupOf[j], sideOf[j] = g, side; table.insert(stack, j) end
				end
				for _, j in opp[i] do visit(j, -sideOf[i]) end
				for _, j in NXT[i] do visit(j, sideOf[i]) end
				-- also step over one wider node, so a tiny gap between parked cars doesn't split the group
				for _, j in NXT[i] do
					if not opp[j] then for _, k in NXT[j] do visit(k, sideOf[i]) end end
				end
			end
		end
	end
end
print(string.format("TrafficServer: %d narrow lane points in %d single-lane bits", narrowCount, groupCount))
local groupNodes = {}
for i, g in groupOf do groupNodes[g] = groupNodes[g] or {}; table.insert(groupNodes[g], i) end

-- nodes grouped in big squares, to find spawn spots near a player quickly
local CELL = 100
local cells = {}
for i = 1, count do
	if KIND[i] == nil and #NXT[i] > 0 and not deadSoon[i] and not CTRL[i] and not groupOf[i] then
		local p = POS[i]
		local k = math.floor(p.X / CELL) .. "," .. math.floor(p.Z / CELL)
		cells[k] = cells[k] or {}
		table.insert(cells[k], i)
	end
end

---------------------------------------------------------------- vehicles
local cars = {} -- list of car records
local serial = 0
local COLOURS = {
	Color3.fromRGB(200, 40, 40), Color3.fromRGB(30, 80, 170), Color3.fromRGB(235, 235, 235), Color3.fromRGB(25, 25, 28),
	Color3.fromRGB(150, 150, 155), Color3.fromRGB(40, 110, 60), Color3.fromRGB(110, 60, 140), Color3.fromRGB(80, 160, 200),
	Color3.fromRGB(210, 120, 40), Color3.fromRGB(120, 30, 30),
}
local LAMP = {
	brakeOn = Color3.fromRGB(255, 30, 30), brakeOff = Color3.fromRGB(110, 0, 0),
	indOn = Color3.fromRGB(255, 160, 0), indOff = Color3.fromRGB(110, 70, 20),
}

-- detailed traffic cars (templates with the Detailed attribute: smooth bodies and older classics, body only)
-- each has a licence Class (1-4): everyday C1 cars are the most common, C3 / C4 cars are rare
local DETAILED = {}
local CLASS_WEIGHT = { 50, 32, 12, 6 } -- % chance of each class
local byClass = { {}, {}, {}, {} }
for _, t in TEMPLATES:GetChildren() do
	if t:GetAttribute("Detailed") then
		table.insert(DETAILED, t.Name)
		local c = math.clamp(t:GetAttribute("Class") or 1, 1, 4)
		table.insert(byClass[c], t.Name)
	end
end
local function pickDetailed()
	local total = 0
	for c = 1, 4 do if #byClass[c] > 0 then total += CLASS_WEIGHT[c] end end
	local r = math.random() * total
	for c = 1, 4 do
		if #byClass[c] > 0 then
			r -= CLASS_WEIGHT[c]
			if r <= 0 then return byClass[c][math.random(1, #byClass[c])] end
		end
	end
	return DETAILED[math.random(1, #DETAILED)]
end

-- Highcrest (round 45, stage 6): in the rich district the traffic is mostly expensive cars (C3 / C4 common, no buses,
-- few vans or taxis)
local SL_RICH = require(game:GetService("ReplicatedStorage"):WaitForChild("CarSystem"):WaitForChild("SpeedLimits"))
local richNode = {}
local function isRich(node)
	local v = richNode[node]
	if v == nil then
		local p = POS[node]
		local ok, _, e = pcall(SL_RICH.villageAt, p.X, p.Z)
		v = ok and e ~= nil and e.kind == "Residential" or false
		richNode[node] = v
	end
	return v
end
local RICH_WEIGHT = { 8, 22, 38, 32 }
local function pickPosh()
	local total = 0
	for c = 1, 4 do if #byClass[c] > 0 then total += RICH_WEIGHT[c] end end
	local r = math.random() * total
	for c = 1, 4 do
		if #byClass[c] > 0 then
			r -= RICH_WEIGHT[c]
			if r <= 0 then return byClass[c][math.random(1, #byClass[c])] end
		end
	end
	return DETAILED[math.random(1, #DETAILED)]
end
-- (creator 2026-11-17: "some of the really bad ai cars has not been removed yet") the old blocky Car / Van / Taxi / Bus
-- templates are no longer picked; vans come from the detailed vans instead. (The blocky ones stay in TrafficCars for debug.)
local DETAILED_VANS = {}
for _, t in TEMPLATES:GetChildren() do
	if t:GetAttribute("Detailed") and (t:GetAttribute("Kind") == "Van" or t.Name:find("Van")) then table.insert(DETAILED_VANS, t.Name) end
end
local function pickVan()
	if #DETAILED_VANS > 0 then return DETAILED_VANS[math.random(1, #DETAILED_VANS)] end
	return pickDetailed()
end
local function pickKind(node)
	local r = math.random()
	if #DETAILED == 0 then return "Car" end
	if isRich(node) then
		if r < 0.03 then return pickVan() end
		return pickPosh()
	end
	if r < 0.10 then return pickVan() end
	return pickDetailed()
end

-- (round 47, creator 2026-11-17: "the ai cars should not u turn at junctions") does going on to j turn the car
-- right round? Looks ~30 studs down the new lane and compares with the way the car came in
local function turnsBack(prev, i, j)
	if KIND[j] == "uturn" then return true end
	if not prev then return false end
	local inDir = flat(POS[i] - POS[prev])
	if inDir.Magnitude < 0.1 then return false end
	inDir = inDir.Unit
	local k, walked = j, 0
	for _ = 1, 12 do
		local nx = NXT[k] and NXT[k][1]
		if not nx then break end
		walked += (POS[nx] - POS[k]).Magnitude
		k = nx
		if KIND[k] == "uturn" then return true end
		if walked > 30 then break end
	end
	local outDir = flat(POS[k] - POS[i])
	if outDir.Magnitude < 0.1 then return false end
	return outDir.Unit:Dot(inDir) < -0.3
end

-- choose where to go next from node i
local function chooseNext(car, i)
	local options = NXT[i]
	if #options == 0 then return nil end
	if #options == 1 then return options[1] end
	-- straight on, left or right only: U-turns are dropped while there is another way (a dead end's turning
	-- circle still lets a car turn round, as it is the only way out)
	local prev = car.path and #car.path >= 2 and car.path[#car.path] == i and car.path[#car.path - 1] or nil
	local fwd = {}
	for _, j in options do if not turnsBack(prev, i, j) then table.insert(fwd, j) end end
	if #fwd > 0 and #fwd < #options then options = fwd end
	local good = {}
	for _, j in options do
		local ok = deadSoon[j] == nil
		if ok and car.kind == "Bus" and LIMIT[j] < 50 then ok = false end -- buses stay on main roads
		if ok then table.insert(good, j) end
	end
	if #good == 0 then
		for _, j in options do if deadSoon[j] == nil then table.insert(good, j) end end
	end
	if #good == 0 then good = options end
	return good[math.random(1, #good)]
end

local function extendPath(car)
	while #car.path < 14 do
		local last = car.path[#car.path]
		local n = chooseNext(car, last)
		if not n then break end
		table.insert(car.path, n)
	end
end

local function setLamp(list, on, onC, offC)
	for _, p in list do
		p.Color = on and onC or offC
		p.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
		-- detailed traffic cars: their lamps are only seen while lit (the body has its own lamp shapes)
		if p:GetAttribute("HideWhenOff") then p.Transparency = on and 0.1 or 1 end
	end
end

-- (round 49, creator: short freezes when AI cars appear) cars that leave are kept in a pool, parked high above
-- the map and anchored, and used again instead of copying a new one. Every traffic car is a Persistent model, so
-- phones keep it once they have it and a re-used car only moves (no new copy to build on the phone).
local POOL = {} -- [kind] = { { model, att, lift, lv, ao } }
local POOL_MAX = 6 -- per kind
local poolSerial = 0
local poolFolder = workspace:FindFirstChild("TrafficPool") or Instance.new("Folder")
poolFolder.Name = "TrafficPool"
poolFolder.Parent = workspace
local function takeFromPool(kind)
	local list = POOL[kind]
	if not list or #list == 0 then return nil end
	return table.remove(list)
end
local function putInPool(car)
	local model = car.model
	if not (model and model.Parent and car.kind and car.lv and car.ao) then return false end
	POOL[car.kind] = POOL[car.kind] or {}
	if #POOL[car.kind] >= POOL_MAX then return false end
	car.lv.VectorVelocity = Vector3.zero
	car.hull.AssemblyLinearVelocity = Vector3.zero
	car.hull.AssemblyAngularVelocity = Vector3.zero
	car.hull.Anchored = true
	poolSerial += 1
	model:PivotTo(CFrame.new((poolSerial % 40) * 30, 4000, math.floor(poolSerial / 40) % 40 * 30))
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("HideWhenOff") then p.Transparency = 1 end
	end
	model.Name = "Pooled_" .. car.kind
	model.Parent = poolFolder
	table.insert(POOL[car.kind], { model = model, att = car.hull:FindFirstChild("DriveAttachment"), lift = car.lift, lv = car.lv, ao = car.ao })
	return true
end

local function spawnCar(node, forceKind)
	local kind = forceKind or pickKind(node)
	local pooled = takeFromPool(kind)
	local model = pooled and pooled.model or TEMPLATES[kind]:Clone()
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local hull = model.PrimaryPart
	if kind == "Car" or kind == "Van" then
		local col = COLOURS[math.random(1, #COLOURS)]
		if kind == "Van" and math.random() < 0.6 then col = Color3.fromRGB(235, 235, 235) end
		for _, p in model:GetChildren() do if p.Name == "Paint" then p.Color = col end end
	end
	local nextNode = NXT[node][1]
	local dir = (POS[nextNode] - POS[node])
	dir = flat(dir).Magnitude > 0.1 and flat(dir).Unit or V(0, 0, -1)
	local p = POS[node] + V(0, 0.05, 0)
	model:PivotTo(CFrame.lookAt(p, p + dir))
	local att, lift, lv, ao, mass
	if pooled then
		att, lift, lv, ao = pooled.att, pooled.lift, pooled.lv, pooled.ao
		lv.VectorVelocity = Vector3.zero
		ao.CFrame = CFrame.lookAt(Vector3.zero, dir)
		hull.Anchored = false
		mass = hull.AssemblyMass
	else
		-- driving forces (limited, so collisions push the car around)
		att = Instance.new("Attachment")
		att.Name = "DriveAttachment"
		att.Parent = hull
		hull.CollisionGroup = "AITraffic"
		mass = hull.AssemblyMass
		-- the body hovers just above the road (no snagging on road joins); this force cancels gravity
		lift = Instance.new("VectorForce")
		lift.Attachment0 = att
		lift.RelativeTo = Enum.ActuatorRelativeTo.World
		lift.ApplyAtCenterOfMass = true
		lift.Force = V(0, mass * workspace.Gravity, 0)
		lift.Parent = hull
		lv = Instance.new("LinearVelocity")
		lv.Attachment0 = att
		lv.RelativeTo = Enum.ActuatorRelativeTo.World
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		lv.VectorVelocity = Vector3.zero
		lv.MaxForce = mass * 60
		lv.Parent = hull
		ao = Instance.new("AlignOrientation")
		ao.Attachment0 = att
		ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
		ao.AlignType = Enum.AlignType.AllAxes
		ao.CFrame = CFrame.lookAt(Vector3.zero, dir)
		ao.MaxTorque = mass * 4000
		ao.Responsiveness = 18
		ao.Parent = hull
	end
	if model.Parent ~= folder then model.Parent = folder end
	pcall(function() hull:SetNetworkOwner(nil) end)
	local function lamps(prefix)
		local t = {}
		for _, x in model:GetChildren() do if x.Name:sub(1, #prefix) == prefix then table.insert(t, x) end end
		return t
	end
	serial += 1
	model.Name = kind .. serial
	local car = {
		id = serial, model = model, why = nil, gapWho = nil,
		ride = TEMPLATES[kind].PrimaryPart.Position.Y + 0.05, -- hull height above the road
		hull = hull, lv = lv, ao = ao, kind = kind, mass = mass, lift = lift,
		len = model:GetAttribute("Length") or 12.4,
		-- on fast roads (highway, ramps) a new car starts already moving, so it doesn't crawl along
		path = { node, nextNode }, v = ((LIMIT[node] or 30) >= 60) and (LIMIT[node] * 0.7) or 0,
		factor = (kind == "Bus" and 0.75 or kind == "Van" and 0.9 or 1) * (0.85 + math.random() * 0.2),
		-- (2026-11-17) about 1 in 10 drivers is a bit "cheeky": a little faster and quicker off the mark (never closer)
		cheeky = math.random() < 0.1,
		stoppedAt = nil, waitT = 0, stuckT = 0, flipT = 0, offT = 0,
		brakes = lamps("Brake"), indL = (function() local t = lamps("IndFL"); for _, x in lamps("IndBL") do table.insert(t, x) end; return t end)(),
		indR = (function() local t = lamps("IndFR"); for _, x in lamps("IndBR") do table.insert(t, x) end; return t end)(),
		signal = nil, brakeOn = nil,
	}
	if car.cheeky then car.factor = math.min(1.1, car.factor * 1.1) end
	extendPath(car)
	table.insert(cars, car)
	return car
end

local function removeCar(k)
	local car = cars[k]
	if car.model and not putInPool(car) then car.model:Destroy() end
	table.remove(cars, k)
end

---------------------------------------------------------------- what's on the road (for keeping a gap)
local obstacles = {}
local testCarPos = {} -- positions of players' cars on a driving test (refreshed every planning tick)
local function gatherObstacles()
	table.clear(obstacles)
	for _, car in cars do
		if car.hull.Parent then
			table.insert(obstacles, { pos = car.hull.Position, half = car.len / 2, vel = car.hull.AssemblyLinearVelocity, car = car, look = flat(car.hull.CFrame.LookVector) })
		end
	end
	for _, m in CollectionService:GetTagged("Car") do
		local pp = m:IsDescendantOf(workspace) and m.PrimaryPart
		if pp then
			local ds = m:FindFirstChild("DriverSeat", true)
			local driven = ds ~= nil and ds.Occupant ~= nil
			local still = pp.AssemblyLinearVelocity.Magnitude < 0.6
			-- (round 43c) a car that was let through is solid for AI cars again once someone drives it
			if m:GetAttribute("AIPass") and (driven or not still) then
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") and p:GetAttribute("AIPassGroup") then p.CollisionGroup = p:GetAttribute("AIPassGroup"); p:SetAttribute("AIPassGroup", nil) end
				end
				m:SetAttribute("AIPass", nil)
			end
			-- players' cars: half their length (the bigger detailed cars set CarLength; the older ones are about 14)
			table.insert(obstacles, { pos = pp.Position, half = (m:GetAttribute("CarLength") or 14) / 2, vel = pp.AssemblyLinearVelocity, look = flat(pp.CFrame.LookVector), driven = driven,
				model = m, parked = not driven and still })
		end
	end
	-- (4 Dec) players' bikes (BikeServer): AI cars see them like cars (a bike's forward is its X axis)
	for _, m in CollectionService:GetTagged("Bike") do
		local pp = m:IsDescendantOf(workspace) and m.PrimaryPart
		if pp then
			local ds = m:FindFirstChild("DriverSeat")
			local driven = ds ~= nil and ds.Occupant ~= nil
			local still = pp.AssemblyLinearVelocity.Magnitude < 0.6
			table.insert(obstacles, { pos = pp.Position, half = 3, vel = pp.AssemblyLinearVelocity, look = flat(pp.CFrame.XVector), driven = driven,
				model = m, parked = not driven and still })
		end
	end
	for _, pl in Players:GetPlayers() do
		local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
		if root and hum and not hum.SeatPart then table.insert(obstacles, { pos = root.Position, half = 1.5, vel = root.AssemblyLinearVelocity, person = true }) end
	end
	for _, p in PedState.list do
		table.insert(obstacles, { pos = p.pos + V(0, 1, 0), half = 1.5, vel = p.vel, person = true, ped = true })
	end
end

-- merging (ramps joining the highway, lanes joining): two cars heading for the same join point take turns.
-- The one that would get there later (or, if close, the one on the slower road) eases off to slot in behind.
local JOIN = {}
do
	local nIn = {}
	for i, list in NXT do for _, j in list do nIn[j] = (nIn[j] or 0) + 1 end end
	for j, n in nIn do if n >= 2 and not KIND[j] then JOIN[j] = true end end
end
local function joinAhead(c, maxD)
	local here = flat(c.hull.Position)
	local d = (flat(POS[c.path[1]]) - here).Magnitude
	for k = 1, math.min(#c.path, 14) do
		local n = c.path[k]
		if k > 1 then d += (flat(POS[n]) - flat(POS[c.path[k - 1]])).Magnitude end
		if d > maxD then return nil end
		if JOIN[n] then return n, d, k end
	end
	return nil
end
local function mergeYield(car, list)
	local j, myD = joinAhead(car, 160)
	if not j then return nil end
	local myT = myD / math.max(car.v, 4)
	local best
	for _, o in list do
		if o ~= car and o.hull.Parent and o.path and o.path[1] then
			local oj, oD = joinAhead(o, 190)
			-- (a car already on our own lane is handled by gapAhead)
			if oj == j and car.path[1] ~= o.path[1] then
				local oT = oD / math.max(o.v, 4)
				local mineLim, theirLim = LIMIT[car.path[1]] or 30, LIMIT[o.path[1]] or 30
				local iYield
				if math.abs(oT - myT) < 0.6 then
					iYield = mineLim < theirLim or (mineLim == theirLim and car.id > o.id)
				else
					iYield = oT < myT
				end
				if iYield and oT < myT + 1.6 then
					local want = myD / (oT + 1.4) -- get there 1.4 s after them
					if not best or want < best then best = want end
				end
			end
		end
	end
	return best
end

-- closest distance between two cars' bodies, seen as lines along their length (from above).
-- Also returns where on car a that is: 0 = its back, 1 = its nose.
local function bodyGap(a, b)
	local pa, pb = flat(a.hull.Position), flat(b.hull.Position)
	local da, db = flat(a.hull.CFrame.LookVector), flat(b.hull.CFrame.LookVector)
	da = da.Magnitude > 0.1 and da.Unit or V(0, 0, -1)
	db = db.Magnitude > 0.1 and db.Unit or V(0, 0, -1)
	local A0, B0 = pa - da * (a.len / 2), pb - db * (b.len / 2)
	local u, v = da * a.len, db * b.len
	local w = A0 - B0
	local aa, bb, cc, dd, ee = u:Dot(u), u:Dot(v), v:Dot(v), u:Dot(w), v:Dot(w)
	local den = aa * cc - bb * bb
	local s = den > 1e-6 and math.clamp((bb * ee - cc * dd) / den, 0, 1) or 0
	local t = math.clamp((bb * s + ee) / cc, 0, 1)
	s = math.clamp((bb * t - dd) / aa, 0, 1)
	local gap = ((A0 + u * s) - (B0 + v * t)).Magnitude
	return gap, s
end
local function widthOf(c) return math.min(c.hull.Size.X, 7.5) end

-- (round 43c, creator's pictures: traffic jams on the highways) a player's car left standing empty on a lane
-- used to hold the AI cars up for good. Now an AI car waits 4 s behind it, then drives on through it (the empty
-- car stops colliding with AI cars until someone drives it again; players still bump into it as normal).
local PARK_WAIT = 4
local function letThrough(m)
	if m:GetAttribute("AIPass") then return end
	m:SetAttribute("AIPass", true)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.CollisionGroup ~= "ParkedCars" then
			p:SetAttribute("AIPassGroup", p.CollisionGroup)
			p.CollisionGroup = "ParkedCars"
		end
	end
end

-- distance along the planned path to the first thing blocking it (or nil)
local function gapAhead(car, here)
	local best
	local pts = { here }
	local along = { 0 }
	-- look far enough ahead to slow down in time (highway speeds need ~250 studs)
	local look = math.clamp(car.v * car.v / 26 + 40, 70, 270)
	for k = 1, math.min(#car.path, 14) do
		local p = POS[car.path[k]]
		table.insert(along, along[#along] + (flat(p) - flat(pts[#pts])).Magnitude)
		table.insert(pts, p)
		if along[#along] > look then break end
	end
	local myDir = flat(car.hull.CFrame.LookVector)
	local bestCar, bestObs
	for _, o in obstacles do
		-- (two "ghost" cars drive through each other: they don't stop for each other)
		if car.ghost and o.car and o.car.ghost then continue end
		-- an empty player's car we've already waited behind (or one that has been let through)
		if o.parked and o.model then
			if o.model:GetAttribute("AIPass") then continue end
			local since = car.parkWait and car.parkWait.model == o.model and car.parkWait.t
			if since and os.clock() - since > PARK_WAIT then letThrough(o.model); continue end
		end
		-- (a car we were deadlocked with: we're driving through it for a moment)
		if o.car and car.passThru == o.car and os.clock() < (car.passThruUntil or 0) then continue end
		-- two AI cars waiting for each other (e.g. both turning at a junction): the older one goes first.
		-- Not when they're nose to nose though: then the older one waits while the other backs up
		-- (instead of shoving it out of the way).
		local noseToNose = o.look and o.look:Dot(myDir) < -0.25
		-- an AI car coming at us at an angle (tight mountain bends, turns at junctions) whose body is about
		-- to touch our nose: it doesn't sit on our lane line, so stop for it instead of driving into it
		local angled = false
		if o.car and o.car ~= car and o.car.hull.Parent and math.abs(o.look:Dot(myDir)) < 0.85 then
			local rel0 = flat(o.pos) - flat(here)
			if rel0.Magnitude < (car.len + o.car.len) / 2 + 8 then
				local g, s = bodyGap(car, o.car)
				if s > 0.65 and g < (widthOf(car) + widthOf(o.car)) / 2 + 1.5 and not (o.car.blocker == car and car.id < o.car.id) then
					local d = math.max(0, g - (widthOf(car) + widthOf(o.car)) / 2)
					if not best or d < best then best = d; bestCar = o.car; bestObs = o; car.gapWho = o.car.kind .. o.car.id .. "(side)" end
					angled = true
				end
			end
		end
		if not angled and o.car ~= car and not (o.car and o.car.blocker == car and car.id < o.car.id and not noseToNose) then
			-- narrow streets: an oncoming AI car with priority makes us wait for it to pass
			local width = 4.2
			if o.car and o.car.id < car.id and flat(o.vel):Dot(myDir) < -2 then width = 6.6 end
			-- players' cars are big: stop for one that is partly in our lane, don't squeeze past into it
			if not o.car and not o.person then width = 6.4 end
			local rel = flat(o.pos) - flat(here)
			if rel.Magnitude < look + 6 and math.abs(o.pos.Y - here.Y) < 8 then
				for s = 1, #pts - 1 do
					local a, b = flat(pts[s]), flat(pts[s + 1])
					local ab = b - a
					local L = ab.Magnitude
					if L > 0.01 then
						local t = math.clamp((flat(o.pos) - a):Dot(ab) / (L * L), 0, 1)
						local closest = a + ab * t
						if (flat(o.pos) - closest).Magnitude < width then
							local d = along[s] + L * t - car.len / 2 - o.half
							if d > -6 and (not best or d < best) then best = d; bestCar = o.car; bestObs = o; car.gapWho = o.car and (o.car.kind .. o.car.id) or (o.person and "person" or "playercar") end
							break
						end
					end
				end
			end
		end
	end
	car.blocker = bestCar
	car.blockObs = bestObs
	-- start (or keep) the clock while an empty player's car is what holds us up (we're stopped close behind it)
	if bestObs and bestObs.parked and bestObs.model and best and best < 15 and (car.v or 0) < 1.5 then
		if not (car.parkWait and car.parkWait.model == bestObs.model) then car.parkWait = { model = bestObs.model, t = os.clock() } end
	else
		car.parkWait = nil
	end
	return best
end

-- is anyone moving near this point (for give way)?
local function busyNear(point, radius, car)
	for _, o in obstacles do
		if o.car ~= car and not o.person and (flat(o.pos) - flat(point)).Magnitude < radius and flat(o.vel).Magnitude > 2 then
			-- ignore things driving away from the point
			if flat(o.vel):Dot(flat(point) - flat(o.pos)) > -2 then return true end
		end
	end
	return false
end

-- is someone coming the other way through single-lane bit g?
local function narrowBusy(g, side, me)
	for _, c in cars do
		if c ~= me and c.claim == g and c.claimSide ~= side then return true end
	end
	-- players' cars driving through it the other way
	for _, o in obstacles do
		if not o.car and not o.person and flat(o.vel).Magnitude > 1 then
			for _, i in groupNodes[g] do
				if sideOf[i] ~= side and (flat(POS[i]) - flat(o.pos)).Magnitude < 8.5 then return true end
			end
		end
	end
	return false
end

---------------------------------------------------------------- parking
-- Some AI cars turn into the supermarket car park, park in a free bay, wait, reverse out and leave.
-- Others pull in to the kerb on wide streets (High Street, Market Street...), wait, signal and pull out.
-- While parked they stay real cars (you can bump them).
local function nearestLaneNode(x, z, dirZ)
	local best, bd
	for i = 1, count do
		local n = NXT[i][1]
		if n and KIND[i] == nil then
			local d = flat(POS[n] - POS[i])
			if d.Magnitude > 1 and d.Unit.Z * dirZ > 0.9 then
				local dist = (flat(POS[i]) - V(x, 0, z)).Magnitude
				if not bd or dist < bd then bd, best = dist, i end
			end
		end
	end
	return best
end

-- supermarket car park (aisle between z -62 and 2; bays north z -78..-62 and south z 2..18)
local SM = workspace.Roads:FindFirstChild("CarParks") and workspace.Roads.CarParks:FindFirstChild("SupermarketCarPark")
local bays = {}
local SM_ENTRY = nearestLaneNode(-7, -10, -1) -- southbound Main Road, just before the car park entrance
local SM_JOIN = nearestLaneNode(-7, -58, -1) -- where cars leaving rejoin Main Road
local SM_Y = 0.21
local Z_IN, Z_OUT = -24, -36 -- aisle lanes: in = heading west, out = heading east (drive on the left)
if SM then
	SM_Y = SM.Surface.Position.Y + SM.Surface.Size.Y / 2
	for _, row in { { prefix = "BayLine_N_", z = -70, face = -1 }, { prefix = "BayLine_S_", z = 10, face = 1 } } do
		local xs = {}
		for _, p in SM:GetChildren() do if p.Name:sub(1, #row.prefix) == row.prefix then table.insert(xs, p.Position.X) end end
		table.sort(xs)
		for k = 1, #xs - 1 do
			table.insert(bays, { x = (xs[k] + xs[k + 1]) / 2, z = row.z, face = row.face, taken = nil })
		end
	end
end

local function bayFree(b)
	if b.taken and b.taken.model and b.taken.model.Parent then return false end
	b.taken = nil
	-- a player's car or anything else standing in it?
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = { workspace.Roads, folder }
	for _, h in workspace:GetPartBoundsInBox(CFrame.new(b.x, SM_Y + 2.5, b.z), V(8, 4, 14), op) do
		if h.CanCollide then return false end
	end
	return true
end

local function wp(x, z, opts)
	local w = opts or {}
	w.p = V(x, SM_Y, z)
	return w
end

local function bayInPath(b)
	local x, f = b.x, b.face
	local t = {
		wp(-8, -16, { sig = -1 }), wp(-12, -21, { sig = -1 }), wp(-18, Z_IN, { sig = -1 }), wp(-26, Z_IN),
	}
	if f == 1 then -- south row: turn left out of the westbound aisle lane
		table.insert(t, wp(x + 11, Z_IN, { sig = -1 }))
		table.insert(t, wp(x + 5, Z_IN + 4, { sig = -1 }))
		table.insert(t, wp(x + 1.5, Z_IN + 11))
		table.insert(t, wp(x, Z_IN + 18))
	else -- north row: turn right across the aisle
		table.insert(t, wp(x + 13, Z_IN, { sig = 1 }))
		table.insert(t, wp(x + 6, Z_IN - 6, { sig = 1 }))
		table.insert(t, wp(x + 2, Z_IN - 16))
		table.insert(t, wp(x, Z_IN - 26))
	end
	table.insert(t, wp(x, b.z, { stop = true }))
	return t
end

local function bayOutPath(b)
	local x, f = b.x, b.face
	local t = {}
	-- reverse out, swinging the back to the west so the car ends up facing east (towards the exit)
	local mouth = f == 1 and 2 or -62
	local zR = mouth - f * 16
	if x < -175 then
		-- the two bays at the west end have no room to swing west: swing east, then U-turn in the aisle
		table.insert(t, wp(x, mouth - f * 4, { rev = true }))
		table.insert(t, wp(x + 2, mouth - f * 11, { rev = true }))
		table.insert(t, wp(x + 8, zR, { rev = true, stop = true }))
		table.insert(t, wp(x + 2, zR))
		table.insert(t, wp(x - 1, (zR + Z_OUT) / 2))
		table.insert(t, wp(x + 3, Z_OUT))
		table.insert(t, wp(x + 10, Z_OUT))
	else
		table.insert(t, wp(x, mouth - f * 4, { rev = true }))
		table.insert(t, wp(x - 2, mouth - f * 11, { rev = true }))
		table.insert(t, wp(x - 8, zR, { rev = true, stop = true }))
		-- drive to the eastbound aisle lane and along to the exit
		table.insert(t, wp(x - 1, (zR + Z_OUT) / 2))
		table.insert(t, wp(x + 7, Z_OUT))
	end
	table.insert(t, wp(-26, Z_OUT, { sig = -1 }))
	table.insert(t, wp(-19, Z_OUT - 1, { sig = -1 }))
	-- give way to Main Road traffic, then turn left onto it
	table.insert(t, wp(-14, Z_OUT - 4, { sig = -1, giveWay = V(-7, 0, -40), stop = false }))
	table.insert(t, wp(-9, Z_OUT - 10, { sig = -1 }))
	return t
end

-- kerbside spots: lane points on wide streets where there's road (not pavement) and nothing solid
-- 6 studs to the left. Found in the background when the server starts.
local kerbStart = {} -- node -> { n1, n2, n3, n4 }
task.spawn(function()
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Roads }
	local function roadAt(p)
		local r = workspace:Raycast(p + V(0, 6, 0), V(0, -8, 0), rp)
		if not r or math.abs(r.Position.Y - p.Y) > 0.3 then return false end
		local top = r.Instance
		while top.Parent and top.Parent ~= workspace.Roads and not top.Parent:IsA("Folder") do top = top.Parent end
		local n = top.Name
		return not (n:find("Highway") or n:find("Slip") or n:find("Junction") or n:find("Roundabout") or n:find("CarPark"))
	end
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = { workspace.Roads, folder }
	local good = {}
	for i = 1, count do
		if i % 300 == 0 then task.wait() end
		local n = NXT[i][1]
		if n and #NXT[i] == 1 and KIND[i] == nil and not CTRL[i] and not groupOf[i] then
			local d = flat(POS[n] - POS[i])
			if d.Magnitude > 10 then
				d = d.Unit
				local left = V(d.Z, 0, -d.X)
				local ok = true
				for _, along in { -6, 0, 6 } do
					for _, lat in { 3.4, 6, 9.1 } do
						if not roadAt(POS[i] + d * along + left * lat) then ok = false break end
					end
					if not ok then break end
				end
				if ok then
					local c = POS[i] + left * 6 + V(0, 2, 0)
					for _, h in workspace:GetPartBoundsInBox(CFrame.lookAt(c, c + d), V(6, 3, 14), op) do
						if h.CanCollide then ok = false break end
					end
				end
				if ok then good[i] = left end
			end
		end
	end
	local spots = 0
	for i in good do
		local n1 = NXT[i][1]
		local n2 = n1 and NXT[n1][1]
		local n3 = n2 and NXT[n2][1]
		local n4 = n3 and NXT[n3][1]
		if n4 and good[n1] and good[n2] and good[n3] and NXT[n4][1] then
			kerbStart[i] = { n1, n2, n3, n4, left = good[n2] }
			spots += 1
		end
	end
	print(string.format("TrafficServer: %d supermarket bays, %d kerbside parking spots", #bays, spots))
end)

-- (22 Nov) parking challenge bays (workspace.ParkingChallenges, parts with ReserveAI): AI cars never park in them
local reserved = {}
task.spawn(function()
	-- (3 Dec, creator: "npc cars should not park where the players have to stop to get a job") the yellow job
	-- boxes (Workspace.Jobs.JobBays, ZoneCF / ZoneSize) are kept free too: no kerb parking or car park bays in them
	local jobs = workspace:WaitForChild("Jobs", 30)
	local jb = jobs and jobs:WaitForChild("JobBays", 30)
	local nJob = 0
	for _, b in jb and jb:GetChildren() or {} do
		local cf, size = b:GetAttribute("ZoneCF"), b:GetAttribute("ZoneSize")
		if typeof(cf) == "CFrame" and typeof(size) == "Vector3" then
			table.insert(reserved, { cf = cf, size = size })
			nJob += 1
		end
	end
	print(string.format("TrafficServer: %d job stop boxes kept free of AI cars", nJob))
	local f = workspace:WaitForChild("ParkingChallenges", 30)
	if f then
		for _, p in f:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("ReserveAI") then table.insert(reserved, { cf = p.CFrame, size = p.Size }) end
		end
	end
	local keep = {}
	for _, b in bays do
		local hit = false
		for _, r in reserved do
			local l = r.cf:PointToObjectSpace(V(b.x, r.cf.Y, b.z))
			if math.abs(l.X) <= r.size.X / 2 + 5 and math.abs(l.Z) <= r.size.Z / 2 + 8 then hit = true end
		end
		if not hit then table.insert(keep, b) end
	end
	if #keep ~= #bays then table.clear(bays); for _, b in keep do table.insert(bays, b) end end
	print(string.format("TrafficServer: %d parking challenge bays kept free of AI cars", #reserved - nJob))
end)
local function reservedNear(p)
	for _, r in reserved do
		local l = r.cf:PointToObjectSpace(V(p.X, r.cf.Y, p.Z))
		if math.abs(l.X) <= r.size.X / 2 + 6 and math.abs(l.Z) <= r.size.Z / 2 + 10 then return true end
	end
	return false
end

local function countParking()
	local bay, kerb = 0, 0
	for _, c in cars do
		if c.mode then if c.bay then bay += 1 else kerb += 1 end end
	end
	return bay, kerb
end

local function startCustom(car, mode, wps)
	car.mode, car.wps, car.wpi, car.v = mode, wps, 1, car.v or 0
	car.waitT, car.stuckT = 0, 0
	car.claim, car.releasing, car.inClaim = nil, false, false
	car.trail, car.backing = {}, nil
end

-- called while driving on the road: maybe turn into the car park or pull in at the kerb
local function maybePark(car, here)
	if car.kind == "Bus" then return end
	-- supermarket: decide a few nodes before the entrance, start the turn at it
	if SM_ENTRY and #bays > 0 then
		if not car.parkBay and car.parkAsked ~= SM_ENTRY then
			for k = 1, math.min(3, #car.path) do
				if car.path[k] == SM_ENTRY then
					car.parkAsked = SM_ENTRY
					local nBay = countParking()
					if math.random() < 0.5 and nBay < 14 then
						local free = {}
						-- (3 Dec) also checked here, in case the bays were made after the job boxes were read
						for _, b in bays do if bayFree(b) and not reservedNear(V(b.x, 0, b.z)) then table.insert(free, b) end end
						if #free > 0 then
							car.parkBay = free[math.random(1, #free)]
							car.parkBay.taken = car
						end
					end
					break
				end
			end
		end
		if car.parkBay and car.prevNode == SM_ENTRY then
			car.bay = car.parkBay
			car.parkBay = nil
			startCustom(car, "in", bayInPath(car.bay))
			return true
		end
	end
	-- kerbside
	local k = kerbStart[car.path[1]]
	if k and car.kerbAsked ~= car.path[1] then
		car.kerbAsked = car.path[1]
		local _, nKerb = countParking()
		if math.random() < 0.08 and nKerb < 6 then
			local left = k.left
			local spot = POS[k[2]] + left * 6
			if reservedNear(spot) then return end
			for _, o in obstacles do
				if o.car ~= car and (flat(o.pos) - flat(spot)).Magnitude < 18 then return end
			end
			local function at(n, side, opts)
				local w = opts or {}
				w.p = POS[n] + left * side
				return w
			end
			local d = flat(POS[k[2]] - POS[k[1]]).Unit
			car.kerb = k
			startCustom(car, "in", {
				at(car.path[1], 0.8, { sig = -1 }),
				at(k[1], 3, { sig = -1 }),
				{ p = POS[k[1]] + d * 7 + left * 5.3, sig = -1 },
				at(k[2], 6, { stop = true }),
			})
			return true
		end
	end
end

-- the ground under the car, felt at its nose, tail and both sides (like wheels), so the body follows dips,
-- crests and banked hairpins instead of digging its nose into the road (creator 2026-11-14: mountain jams).
-- Returns the ground height under the middle, the ground's up direction and the centre hit.
local function groundHit(p)
	local r = workspace:Raycast(p + V(0, 4, 0), V(0, -16, 0), rayParams)
	if r and r.Instance ~= workspace.Terrain then
		local m = r.Instance:FindFirstAncestorOfClass("Model")
		if m and (m:FindFirstChild("DriverSeat", true) or m:FindFirstChildOfClass("Humanoid")) then return nil end -- a player's car or a person
	end
	return r
end
local function groundFit(car)
	local hull = car.hull
	local hp = hull.Position
	local ray = workspace:Raycast(hp + V(0, 2, 0), V(0, -12, 0), rayParams)
	local groundY = ray and ray.Position.Y or nil
	local n = (ray and ray.Normal.Y > 0.85) and ray.Normal or V(0, 1, 0)
	local lk = flat(hull.CFrame.LookVector)
	lk = lk.Magnitude > 0.1 and lk.Unit or V(0, 0, -1)
	local rt = V(-lk.Z, 0, lk.X)
	local half = car.len * 0.42
	local wHalf = math.min(hull.Size.X, 7.5) * 0.4
	local rF, rB = groundHit(hp + lk * half), groundHit(hp - lk * half)
	if rF and rB and math.abs(rF.Position.Y - hp.Y) < 9 and math.abs(rB.Position.Y - hp.Y) < 9 then
		local rR, rL = groundHit(hp + rt * wHalf), groundHit(hp - rt * wHalf)
		local across = (rR and rL) and (rR.Position - rL.Position) or rt
		local nn = across:Cross(rF.Position - rB.Position)
		if nn.Magnitude > 0.01 then
			nn = nn.Unit
			if nn.Y < 0 then nn = -nn end
			if nn.Y > 0.8 then n = nn end
		end
		local ends = (rF.Position.Y + rB.Position.Y) / 2
		groundY = groundY and math.max(groundY, ends) or ends
	end
	return groundY, n, ray
end

local function hoverVy(car)
	local hull = car.hull
	local groundY = groundFit(car) or (hull.Position.Y - car.ride)
	return math.clamp((groundY + car.ride - hull.Position.Y) * 6, -25, 25)
end

-- something in the way of a car moving slowly through a car park / kerbside manoeuvre?
local function blockedSlow(car, fhere, motion, reach)
	for _, o in obstacles do
		if o.car ~= car then
			local rel = flat(o.pos) - fhere
			local along = rel:Dot(motion)
			local lat = math.abs(rel.X * motion.Z - rel.Z * motion.X)
			if along > 0 and along < reach + car.len / 2 + o.half and lat < (o.person and 4 or 5.8) then
				if not (o.car and o.car.slowBlock == car and car.id < o.car.id) then return o.car or true end
			end
		end
	end
	return nil
end

---------------------------------------------------------------- people walking to / from parked cars
-- (creator's list 2026-11-14) A driver walks up to a parked AI car just before it leaves, and someone gets
-- out and walks off when one parks. Simple part people, only when a player is close enough to see them.
local walkerFolder = workspace:FindFirstChild("CarWalkers") or Instance.new("Folder")
walkerFolder.Name = "CarWalkers"
walkerFolder.Parent = workspace
local SKIN = { Color3.fromRGB(255, 220, 185), Color3.fromRGB(225, 175, 130), Color3.fromRGB(160, 110, 75), Color3.fromRGB(95, 65, 45) }
local CLOTH = { Color3.fromRGB(40, 80, 160), Color3.fromRGB(170, 40, 40), Color3.fromRGB(60, 120, 60), Color3.fromRGB(230, 230, 230), Color3.fromRGB(40, 40, 46), Color3.fromRGB(220, 170, 40), Color3.fromRGB(120, 70, 150) }
local function newWalker()
	local m = Instance.new("Model")
	m.Name = "Walker"
	local skin, top, legs = SKIN[math.random(#SKIN)], CLOTH[math.random(#CLOTH)], CLOTH[math.random(#CLOTH)]
	local function p(name, size, col)
		local x = Instance.new("Part")
		x.Name = name; x.Size = size; x.Color = col; x.Anchored = true; x.CanCollide = false; x.CanQuery = false; x.CanTouch = false
		x.Material = Enum.Material.SmoothPlastic; x.TopSurface = Enum.SurfaceType.Smooth; x.BottomSurface = Enum.SurfaceType.Smooth
		x.Parent = m
		return x
	end
	local parts = {
		torso = p("Torso", V(2, 2, 1), top), head = p("Head", V(1.2, 1.2, 1.2), skin),
		la = p("LeftArm", V(0.9, 2, 0.9), top), ra = p("RightArm", V(0.9, 2, 0.9), top),
		ll = p("LeftLeg", V(0.95, 2, 0.95), legs), rl = p("RightLeg", V(0.95, 2, 0.95), legs),
	}
	parts.head.Shape = Enum.PartType.Ball
	m.PrimaryPart = parts.torso
	m.Parent = walkerFolder
	return m, parts
end
local function poseWalker(parts, cf, phase)
	-- cf = feet position facing the walking direction
	local sw = math.sin(phase) * 0.6
	parts.torso.CFrame = cf * CFrame.new(0, 3, 0)
	parts.head.CFrame = cf * CFrame.new(0, 4.6, 0)
	parts.la.CFrame = cf * CFrame.new(-1.45, 3.9, 0) * CFrame.Angles(-sw, 0, 0) * CFrame.new(0, -0.9, 0)
	parts.ra.CFrame = cf * CFrame.new(1.45, 3.9, 0) * CFrame.Angles(sw, 0, 0) * CFrame.new(0, -0.9, 0)
	parts.ll.CFrame = cf * CFrame.new(-0.5, 2, 0) * CFrame.Angles(sw, 0, 0) * CFrame.new(0, -1, 0)
	parts.rl.CFrame = cf * CFrame.new(0.5, 2, 0) * CFrame.Angles(-sw, 0, 0) * CFrame.new(0, -1, 0)
end
local walkRay = RaycastParams.new()
walkRay.FilterType = Enum.RaycastFilterType.Exclude
walkRay.FilterDescendantsInstances = { folder, walkerFolder }
local function walkLine(a, b, secs)
	local m, parts = newWalker()
	local t0 = os.clock()
	while os.clock() - t0 < secs and m.Parent do
		local t = (os.clock() - t0) / secs
		local at = a:Lerp(b, t)
		local hit = workspace:Raycast(at + V(0, 5, 0), V(0, -10, 0), walkRay)
		local g = hit and hit.Position or at
		local dir = flat(b - a)
		dir = dir.Magnitude > 0.1 and dir.Unit or V(0, 0, -1)
		poseWalker(parts, CFrame.lookAt(g, g + dir), (os.clock() - t0) * 7)
		task.wait(0.08)
	end
	m:Destroy()
end
local function someoneNear(pos, r)
	for _, pl in Players:GetPlayers() do
		local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - pos).Magnitude < r then return true end
	end
	return false
end
-- the spot beside the driver's door, and a spot ~22 studs away on that side (the pavement / shop side)
local function doorSpots(car)
	local cf = car.hull.CFrame
	local side = -cf.RightVector -- drivers sit on the right in this town? the door on the kerb side looks best: use the left
	local door = car.hull.Position + flat(side) * (car.hull.Size.X / 2 + 1.6) + flat(cf.LookVector) * (car.len * 0.1)
	local away = door + flat(side) * 18 + flat(cf.LookVector) * math.random(-8, 8)
	return V(door.X, car.hull.Position.Y, door.Z), V(away.X, car.hull.Position.Y, away.Z)
end
local function driverArrives(car)
	if car.walkerSent or not someoneNear(car.hull.Position, 160) then return end
	car.walkerSent = true
	local door, away = doorSpots(car)
	task.spawn(walkLine, away, door, 6)
end
local function driverLeaves(car)
	if not someoneNear(car.hull.Position, 160) then return end
	local door, away = doorSpots(car)
	task.delay(1, function() walkLine(door, away, 6) end)
end

local function driveCustom(car, dt, now)
	local hull = car.hull
	if not hull.Parent then return false end
	local here = hull.Position - V(0, hull.Size.Y / 2, 0)
	local fhere = flat(here)
	local speed = flat(hull.AssemblyLinearVelocity).Magnitude
	local side, braking = 0, true

	if car.mode == "parked" then
		car.lv.VectorVelocity = V(0, hoverVy(car), 0)
		-- the driver walks up 6 s before the car leaves
		if now >= car.leaveAt - 6.5 then driverArrives(car) end
		if now >= car.leaveAt then
			car.walkerSent = nil
			if car.bay then
				startCustom(car, "out", bayOutPath(car.bay))
			else
				local k = car.kerb
				local left = k.left
				startCustom(car, "out", {
					{ p = POS[k[3]] + left * 3.5, sig = 1, giveWay = POS[k[1]] },
					{ p = POS[k[4]] + left * 0.5, sig = 1 },
				})
				car.join, car.joinPrev = NXT[k[4]][1], k[4]
			end
			if car.bay then car.join, car.joinPrev = SM_JOIN and NXT[SM_JOIN][1], SM_JOIN end
		end
		side, braking = 0, false
	else
		local wps = car.wps
		-- reached / passed the current waypoint?
		while car.wpi <= #wps do
			local w = wps[car.wpi]
			local to = flat(w.p) - fhere
			local reach = w.stop and 1.2 or 3
			local nextW = wps[car.wpi + 1]
			local passed = nextW and not w.stop and to.Magnitude < 7 and to:Dot(flat(nextW.p) - flat(w.p)) < 0
			if to.Magnitude < reach or passed then car.wpi += 1 else break end
		end
		if car.wpi > #wps then
			if car.mode == "in" then
				car.mode = "parked"
				car.leaveAt = now + (car.bay and math.random(30, 120) or math.random(20, 60))
				driverLeaves(car) -- someone gets out and walks off
				car.v = 0
				car.lv.VectorVelocity = V(0, hoverVy(car), 0)
				setLamp(car.brakes, false, LAMP.brakeOn, LAMP.brakeOff); car.brakeOn = false
				setLamp(car.indL, false, LAMP.indOn, LAMP.indOff); setLamp(car.indR, false, LAMP.indOn, LAMP.indOff)
				return true
			end
			-- back on the road
			if car.bay then car.bay.taken = nil end
			car.bay, car.kerb, car.mode, car.wps = nil, nil, nil, nil
			if not car.join then return false end
			car.path = { car.join }
			car.prevNode = car.joinPrev
			extendPath(car)
			return #car.path >= 2
		end
		local w = wps[car.wpi]
		-- aim a little ahead along the waypoints
		local aim = flat(w.p)
		if not w.stop and (aim - fhere).Magnitude < 4 and wps[car.wpi + 1] then aim = flat(wps[car.wpi + 1].p) end
		local motion = aim - fhere
		motion = motion.Magnitude > 0.05 and motion.Unit or flat(hull.CFrame.LookVector).Unit
		-- distance to the next place we must stop (end of reversing, the bay, the kerb)
		local toStop = (flat(w.p) - fhere).Magnitude
		local j = car.wpi
		while not wps[j].stop and wps[j + 1] do
			toStop += (flat(wps[j + 1].p) - flat(wps[j].p)).Magnitude
			j += 1
		end
		local hasStop = wps[j].stop
		local target = w.rev and 4 or (car.mode == "in" and car.kerb and 10 or 8)
		if hasStop then target = math.min(target, math.sqrt(2 * 3 * math.max(0, toStop - 0.3)) + 0.3) end
		-- give way before pulling out
		if w.giveWay then
			if busyNear(w.giveWay, 34, car) then
				target = 0
			end
		end
		local blocker = blockedSlow(car, fhere, motion, 4 + speed * 0.8)
		car.slowBlock = type(blocker) == "table" and blocker or nil
		if blocker then target = 0 end
		local accel = target > car.v and 4 or 10
		if target > car.v then car.v = math.min(target, car.v + accel * dt) else car.v = math.max(target, car.v - accel * dt) end
		local want = motion * car.v
		car.lv.VectorVelocity = V(want.X, hoverVy(car), want.Z)
		local look = w.rev and -motion or motion
		if car.v > 0.3 then car.ao.CFrame = CFrame.lookAt(Vector3.zero, look) end
		side = w.sig or 0
		braking = target < car.v - 0.3 or car.v < 0.5
		-- give up if stuck for a long time
		if car.v < 0.3 and speed < 0.5 then car.stuckT += dt else car.stuckT = 0 end
		if car.stuckT > 40 then return false end
	end

	-- lights
	if braking ~= car.brakeOn then
		car.brakeOn = braking
		setLamp(car.brakes, braking, LAMP.brakeOn, LAMP.brakeOff)
	end
	local blink = (now % 0.7) < 0.35
	if side ~= car.signal or side ~= 0 then
		car.signal = side
		setLamp(car.indL, side == -1 and blink, LAMP.indOn, LAMP.indOff)
		setLamp(car.indR, side == 1 and blink, LAMP.indOn, LAMP.indOff)
	end
	if car.why ~= car.mode then car.why = car.mode; car.model:SetAttribute("Why", "parking: " .. tostring(car.mode)) end
	return true
end

-- put a car straight into a free bay (so the car park isn't empty when you arrive)
local function spawnParked(center)
	if not SM_JOIN or #bays == 0 then return false end
	local free = {}
	for _, b in bays do
		local d = (V(b.x, 0, b.z) - flat(center)).Magnitude
		if d > 300 and d < SPAWN_MAX and bayFree(b) then table.insert(free, b) end
	end
	if #free == 0 then return false end
	local b = free[math.random(1, #free)]
	local r = math.random()
	local car = spawnCar(SM_JOIN, r < 0.12 and pickVan() or pickDetailed())
	local p = V(b.x, SM_Y + 0.05, b.z)
	car.model:PivotTo(CFrame.lookAt(p, p + V(0, 0, b.face)))
	car.ao.CFrame = CFrame.lookAt(Vector3.zero, V(0, 0, b.face))
	b.taken = car
	car.bay = b
	car.mode = "parked"
	car.leaveAt = os.clock() + math.random(10, 120)
	return true
end

---------------------------------------------------------------- jams: backing up to let someone through
-- When two cars end up nose to nose (narrow street, a turn across a junction) or a ring of cars is
-- all waiting for each other, the one with LESS right of way reverses along the road it just drove
-- (cars remember the last ~35 studs), lets the other car through, then carries on.
-- Right of way: already in the single-lane bit > on a roundabout > bigger (faster) road > can't reverse
-- (queue or a player right behind) > older car. Cars queued behind a reversing car back up with it.
local function followersOf(c)
	local t = {}
	local p = flat(c.hull.Position)
	local d = flat(c.hull.CFrame.LookVector).Unit
	for _, o in cars do
		if o ~= c and not o.mode and o.hull.Parent then
			local rel = flat(o.hull.Position) - p
			local along = rel:Dot(d)
			local lat = math.abs(rel.X * d.Z - rel.Z * d.X)
			if along < 0 and -along < (c.len + o.len) / 2 + 8 and lat < 3.5 and flat(o.hull.CFrame.LookVector):Dot(d) > 0.6 then
				table.insert(t, o)
			end
		end
	end
	return t
end

-- a player (or their car) right behind? then we can't reverse
local function playerBehind(c)
	local p = flat(c.hull.Position)
	local d = flat(c.hull.CFrame.LookVector).Unit
	for _, o in obstacles do
		if not o.car then
			local rel = flat(o.pos) - p
			local along = rel:Dot(d)
			local lat = math.abs(rel.X * d.Z - rel.Z * d.X)
			if along < 0 and -along < c.len / 2 + o.half + 6 and lat < 4.5 then return true end
		end
	end
	return false
end

local function rightOfWay(c)
	local n = c.path[1]
	local s = LIMIT[n] or 30 -- bigger roads first
	if c.claim and c.inClaim then s += 100 end -- already driving through the single-lane bit
	if KIND[n] == "ring" or KIND[c.prevNode or 0] == "ring" then s += 200 end -- on the roundabout
	if not c.trail or #c.trail < 3 or playerBehind(c) then s += 300 end -- can't really reverse
	s += 25 * #followersOf(c) -- a queue behind makes reversing harder
	return s + 1 / c.id -- tie: the older car goes first
end

-- would AI car `other` see something at pos as in its way?
local function inPathOf(other, pos)
	if not other.hull.Parent then return false end
	local prev = flat(other.hull.Position)
	local tot = 0
	for k = 1, math.min(#other.path, 8) do
		local b = flat(POS[other.path[k]])
		local ab = b - prev
		local L = ab.Magnitude
		if L > 0.01 then
			local t = math.clamp((flat(pos) - prev):Dot(ab) / (L * L), 0, 1)
			if (flat(pos) - (prev + ab * t)).Magnitude < 7.2 then return true end
		end
		tot += L
		if tot > 45 then break end
		prev = b
	end
	return false
end

local function startBacking(car, info, depth)
	depth = depth or 0
	if car.backing or car.mode or not car.hull.Parent then return end
	car.backing = { other = info.other, lead = info.lead, retreat = info.retreat, t = 0, clearT = 0, from = flat(car.hull.Position) }
	car.claim, car.inClaim, car.releasing = nil, false, false -- let the other car use the single-lane bit
	car.why = "backing up"
	car.model:SetAttribute("Why", "backing up" .. (info.lead and " (queue)" or ""))
	if depth < 4 then
		for _, f in followersOf(car) do startBacking(f, { lead = car }, depth + 1) end
	end
end

local function driveBacking(car, dt, now, here, speed)
	local B = car.backing
	local hull = car.hull
	local fhere = flat(here)
	local myDir = flat(hull.CFrame.LookVector)
	myDir = myDir.Magnitude > 0.1 and myDir.Unit or V(0, 0, -1)
	B.t += dt
	local moved = (fhere - B.from).Magnitude
	local wantBack, done = true, false
	if B.lead then
		-- part of a queue making room: back up only while the car in front needs the space
		local L = B.lead
		if not L.backing or not L.hull.Parent then
			done = true
		else
			local gapF = (flat(L.hull.Position) - fhere).Magnitude - (L.len + car.len) / 2
			wantBack = gapF < 5
		end
	elseif B.retreat then
		-- stuck on a bank / wall at a tight turn: back up ~7 studs, then try again
		wantBack = moved < 7
		if not wantBack or B.t > 4 then done = true end
	elseif B.other then
		local o = B.other
		if not o.hull.Parent or not o.model.Parent then
			done = true
		else
			local rel = flat(o.hull.Position) - fhere
			if rel:Dot(myDir) < -car.len / 2 or rel.Magnitude > 45 then done = true end -- it has gone past
			local front = here + V(myDir.X, 0, myDir.Z) * (car.len / 2)
			wantBack = inPathOf(o, here) or inPathOf(o, front)
			if not wantBack and flat(o.hull.AssemblyLinearVelocity).Magnitude < 0.5 then B.clearT += dt else B.clearT = 0 end
			if B.clearT > 6 then done = true end -- out of its way but it isn't moving: stop waiting
		end
	else
		-- a player's car nose to nose with us: back off a little, then wait for it to go
		wantBack = moved < 10
		local g = gapAhead(car, here)
		if not g or g > 16 then B.clearT += dt else B.clearT = 0 end
		if B.clearT > 1.5 then done = true end
	end
	if moved > 34 then wantBack = false end
	if B.t > 25 then done = true end

	-- reverse along the road we came along
	local trail = car.trail or {}
	while #trail > 0 and (trail[#trail] - fhere).Magnitude < 1.5 do table.remove(trail) end
	local motion = -myDir
	if #trail > 0 then
		local m = trail[#trail] - fhere
		if m.Magnitude > 0.05 then motion = m.Unit end
	elseif moved > 6 then
		wantBack = false -- don't reverse blind for long
	end
	local target = wantBack and 4.5 or 0
	if wantBack and blockedSlow(car, fhere, motion, 2.5) then target = 0 end -- something behind us
	if target > car.v then car.v = math.min(target, car.v + 4 * dt) else car.v = math.max(target, car.v - 10 * dt) end
	local want = motion * car.v
	car.lv.VectorVelocity = V(want.X, hoverVy(car), want.Z)
	if car.v > 0.3 then car.ao.CFrame = CFrame.lookAt(Vector3.zero, -motion) end
	-- lights: brakes on while stopped, hazards while backing up
	local braking = car.v < 1
	if braking ~= car.brakeOn then car.brakeOn = braking; setLamp(car.brakes, braking, LAMP.brakeOn, LAMP.brakeOff) end
	local blink = (now % 0.7) < 0.35
	setLamp(car.indL, blink, LAMP.indOn, LAMP.indOff)
	setLamp(car.indR, blink, LAMP.indOn, LAMP.indOff)
	car.signal = 2
	car.stuckT = 0
	car.lastMoveT = now
	if done then
		car.backing = nil
		car.jamT = 0
		car.coolT = now + 8 -- give the other car time before we'd think about backing up again
		car.why = nil
	end
	return true
end

---------------------------------------------------------------- un-jamming (creator 2026-11-14: "traffic buildup in the mountains")
-- Cars that want to drive but haven't moved for a few seconds look for the AI car their body is pressed
-- against (at tight bends and junctions it often isn't on their lane line, so the normal checks miss it).
--   1. the one with less right of way backs up along the road it came on (its queue backs up with it)
--   2. still wedged after that: both turn "ghost" for a few seconds and drive through each other
--   3. stuck with nothing touching it (wall, kerb, bank): it's put back on its lane when nobody is near
local function touchingCar(car)
	local best, bestG
	for _, o in cars do
		if o ~= car and o.hull.Parent and not o.mode then
			if (flat(o.hull.Position) - flat(car.hull.Position)).Magnitude < (car.len + o.len) / 2 + 6 then
				local g, s = bodyGap(car, o)
				if s > 0.4 and g < (widthOf(car) + widthOf(o)) / 2 + 1.2 and (not bestG or g < bestG) then best, bestG = o, g end
			end
		end
	end
	return best
end

local function setGhost(car, on, now)
	if not car.model.Parent then return end
	if on then
		car.ghostUntil = now + 5
		if car.ghost then return end
		car.ghost = {}
		for _, p in car.model:GetDescendants() do
			if p:IsA("BasePart") and p.CanCollide then car.ghost[p] = p.CollisionGroup; p.CollisionGroup = "AIGhost" end
		end
	else
		if not car.ghost then return end
		for p, g in car.ghost do if p.Parent then p.CollisionGroup = g end end
		car.ghost, car.ghostUntil = nil, nil
	end
end

local function playerNear(pos, r)
	for _, pl in Players:GetPlayers() do
		local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		if root and (flat(root.Position) - flat(pos)).Magnitude < r then return true end
	end
	return false
end

-- returns true if it took over this car's step
local function unjam(car, dt, now, speed, gap)
	-- ghost time over: solid again once nothing overlaps it
	if car.ghost and now > (car.ghostUntil or 0) then
		if not touchingCar(car) then setGhost(car, false, now) else car.ghostUntil = now + 1 end
	end
	local wants = car.v > 1.5 or (gap and gap < 3 and car.blocker ~= nil)
	if car.retryAt and now - car.retryAt > 25 then car.retries, car.retryAt = 0, nil end
	-- "not moving" = less than 2.5 studs in the last few seconds (a car pushing against something jitters,
	-- so its speed alone isn't a good sign)
	local fh = flat(car.hull.Position)
	if not wants or not car.progPos or (fh - car.progPos).Magnitude > 2.5 then
		car.progPos, car.progT = fh, now
	end
	if not wants or now - car.progT < 0.5 then
		car.wedgeT, car.wedgeWith = 0, nil
		if not wants then car.lostT = 0 end
		return false
	end
	car.wedgeT = now - car.progT
	if car.wedgeT < 2.5 then return false end
	local o = touchingCar(car) or (gap and gap < 3 and car.blocker)
	if o then
		car.lostT = 0
		local myD = flat(car.hull.CFrame.LookVector).Unit
		local oD = flat(o.hull.CFrame.LookVector).Unit
		local rel = flat(o.hull.Position) - flat(car.hull.Position)
		-- just the car in front of us in a queue: nothing to sort out here (that car sorts out its own jam)
		if myD:Dot(oD) > 0.8 and rel:Dot(myD) > 0 then car.progT = now return false end
		-- it's still moving (just driving past us): wait for it
		if flat(o.hull.AssemblyLinearVelocity).Magnitude > 3 and not car.ghost then car.progT = now - 1.5 return false end
		if car.wedgeWith ~= o then car.wedgeWith, car.wedgeStart = o, now end
		local long = now - car.wedgeStart
		-- (backing up already tried twice here in the last 40 s and they keep meeting again: don't loop)
		if car.jamTriesAt and now - car.jamTriesAt > 40 then car.jamTries = 0 end
		if long > 9 or (car.ghost and long > 3) or (car.jamTries or 0) >= 2 then
			car.jamTries, o.jamTries = 0, 0
			-- backing up didn't free it (or couldn't): drive through each other
			setGhost(car, true, now)
			setGhost(o, true, now)
			if o.backing then o.backing = nil end
			car.wedgeStart = now
			return false
		end
		if not car.backing and not o.backing and now > (car.coolT or 0) then
			car.jamTries, car.jamTriesAt = (car.jamTries or 0) + 1, now
			o.jamTries, o.jamTriesAt = (o.jamTries or 0) + 1, now
			if rightOfWay(car) < rightOfWay(o) then
				startBacking(car, { other = o })
			elseif not o.mode then
				startBacking(o, { other = car })
			end
			if car.backing then
				car.v = 0
				car.lv.VectorVelocity = V(0, hoverVy(car), 0)
				return true
			end
		end
		return false
	end
	-- nothing we can see is holding it: a wall, a bank or a kerb at a tight bend.
	-- First back up a few studs and try the turn again (like a real driver); after two goes, or when
	-- nobody is watching, it's put back on its lane.
	car.lostT = (car.lostT or 0) + dt
	if car.lostT > 3 and (car.retries or 0) < 2 and not car.backing and (car.trail and #car.trail >= 2) then
		car.lostT = 0
		car.retries = (car.retries or 0) + 1
		car.retryAt = now
		startBacking(car, { retreat = true })
		if car.backing then
			car.v = 0
			car.lv.VectorVelocity = V(0, hoverVy(car), 0)
			return true
		end
	end
	if car.lostT > 4 or (car.lostT > 2 and (car.retries or 0) >= 2) then
		car.lostT = 0
		if (car.retries or 0) >= 2 or not playerNear(car.hull.Position, 90) then
			car.retries = 0
			if not car.path[2] then return false end
			-- back onto the lane a little further on, facing along it (only if that spot is clear)
			local a, b = POS[car.path[1]], POS[car.path[2]]
			local dir = flat(b - a)
			if dir.Magnitude > 0.5 then
				local clear = true
				for _, o2 in obstacles do
					if o2.car ~= car and (flat(o2.pos) - flat(a)).Magnitude < car.len / 2 + (o2.half or 2) + 3 then clear = false break end
				end
				if clear then
					car.model:PivotTo(CFrame.lookAt(a + V(0, 0.05, 0), a + V(0, 0.05, 0) + dir.Unit))
					car.hull.AssemblyLinearVelocity = Vector3.zero
					car.hull.AssemblyAngularVelocity = Vector3.zero
					car.ao.CFrame = CFrame.lookAt(Vector3.zero, dir.Unit)
					car.trail = {}
					car.wedgeT = 0
				end
			end
		else
			-- someone is watching: drive through whatever it is for a moment instead
			setGhost(car, true, now)
		end
	end
	return false
end

---------------------------------------------------------------- driving
---------------------------------------------------------------- lane changes (2026-11-17): overtake slow cars on wide roads
-- On a road with two or more lanes the same way (highway, ring roads, dual carriageways), a car stuck behind a much
-- slower car looks for the lane beside it. It only moves over when that lane carries on straight for a good way (no
-- junction, no slip road turning off), the gap there is clear behind and ahead, and it signals first.
local function laneDir(i)
	local j = NXT[i] and NXT[i][1]
	if not j then return nil end
	local d = flat(POS[j] - POS[i])
	return d.Magnitude > 0.5 and d.Unit or nil
end
local function findSideLane(car, here, myDir)
	local cx, cz = math.floor(here.X / CELL), math.floor(here.Z / CELL)
	local onPath = {}
	for k = 1, math.min(#car.path, 6) do onPath[car.path[k]] = true end
	local right = Vector3.new(-myDir.Z, 0, myDir.X)
	local best, bestAlong
	for gx = cx - 1, cx + 1 do
		for gz = cz - 1, cz + 1 do
			for _, n in (cells[gx .. "," .. gz] or {}) do
				if not onPath[n] and not KIND[n] then
					local rel = flat(POS[n]) - flat(here)
					local along = rel:Dot(myDir)
					local side = rel:Dot(right)
					if along > 10 and along < 30 and math.abs(side) > 2.8 and math.abs(side) < 15 and math.abs(POS[n].Y - here.Y) < 3 then
						local d = laneDir(n)
						if d and d:Dot(myDir) > 0.97 and (not bestAlong or along < bestAlong) then best, bestAlong = n, along end
					end
				end
			end
		end
	end
	if not best then return nil end
	-- that lane must carry on straight, beside ours, for ~80 studs (not a slip road peeling off)
	local n, dist = best, 0
	for _ = 1, 30 do
		local j = NXT[n] and NXT[n][1]
		if not j or KIND[j] or #NXT[n] > 1 then return nil end
		dist += flat(POS[j] - POS[n]).Magnitude
		local d = laneDir(j)
		if not d or d:Dot(myDir) < 0.93 then return nil end
		n = j
		if dist > 80 then break end
	end
	if dist < 80 then return nil end
	return best, (flat(POS[best]) - flat(here)):Dot(right) > 0 and 1 or -1
end
local function laneClear(car, node, myDir)
	local p = flat(POS[node])
	for _, o in obstacles do
		if o.car ~= car then
			local rel = flat(o.pos) - p
			local along = rel:Dot(myDir)
			local side = math.abs(rel:Dot(Vector3.new(-myDir.Z, 0, myDir.X)))
			if side < 4 and along > -35 and along < 30 then return false end
		end
	end
	return true
end
local function tryLaneChange(car, here, gap, lim, now)
	if car.mode or car.backing or car.claim then car.lcSide = nil return end
	if now < (car.lcCool or 0) then return end
	if lim < 50 or not gap or gap > 45 then car.lcSide = nil; car.lcSince = nil return end
	local b = car.blocker
	local leadV = car.blockObs and flat(car.blockObs.vel).Magnitude or 0
	if not (b or car.blockObs) or car.blockObs.person or leadV > lim * car.factor * 0.85 then car.lcSide = nil; car.lcSince = nil return end
	-- no junctions coming up
	for k = 1, math.min(#car.path, 8) do if KIND[car.path[k]] then return end end
	local myDir = flat(car.hull.CFrame.LookVector)
	if myDir.Magnitude < 0.1 then return end
	myDir = myDir.Unit
	local node, side = findSideLane(car, here, myDir)
	if not node or not laneClear(car, node, myDir) then car.lcSide = nil; car.lcSince = nil return end
	-- signal for a moment first, then move over
	if not car.lcSince then car.lcSince = now; car.lcSide = side return end
	if now - car.lcSince < 1.2 then return end
	car.path = { node }
	car.prevNode = nil
	extendPath(car)
	car.lcSince = nil
	car.lcCool = now + 8
	task.delay(1.5, function() car.lcSide = nil end)
	folder:SetAttribute("LaneChanges", (folder:GetAttribute("LaneChanges") or 0) + 1)
end

---------------------------------------------------------------- crossing paths (creator 2026-11-17: "SO MUCH MORE SMARTER")
-- Every car looks ~3 s ahead along its own route and checks every car nearby along THEIR routes (AI cars) or
-- straight ahead (players' cars, people on foot). If the two would be in the same place at the same time while
-- crossing each other (junctions, roundabout entries, turning across oncoming traffic, a player pulling out),
-- the one that would get there later gives way and stops BEFORE the crossing point. A tie goes to the car with
-- right of way (main road, already on the roundabout...). AI cars always give way to players.
-- A car that has decided to give way keeps doing so until the other car has gone by (no dithering), and a car
-- that sees the other one is already giving way to it just goes, so two cars never both wait.
local PRED_T, PRED_DT = 3.2, 0.2
local predCache, predTick = {}, 0
local function polyOf(c)
	local here = flat(c.hull.Position)
	local poly, cum = { here }, { 0 }
	for k = 1, math.min(#c.path, 18) do
		local p = flat(POS[c.path[k]])
		local L = (p - poly[#poly]).Magnitude
		if L > 0.05 then
			table.insert(poly, p)
			table.insert(cum, cum[#cum] + L)
			if cum[#cum] > 140 then break end
		end
	end
	return poly, cum
end
local function sampleAlong(poly, cum, d)
	if #poly == 1 then return poly[1], nil end
	for i = 2, #poly do
		if cum[i] >= d or i == #poly then
			local L = cum[i] - cum[i - 1]
			local t = L > 0 and math.clamp((d - cum[i - 1]) / L, 0, 1) or 1
			local dir = poly[i] - poly[i - 1]
			return poly[i - 1]:Lerp(poly[i], t), dir.Magnitude > 0.01 and dir.Unit or nil, (d > cum[#cum])
		end
	end
end
-- positions (and travel directions) every PRED_DT seconds at speed v
local function predictAI(c, v)
	local poly, cum = polyOf(c)
	local pts, dirs = {}, {}
	local look = flat(c.hull.CFrame.LookVector)
	look = look.Magnitude > 0.1 and look.Unit or V(0, 0, -1)
	for i = 0, math.floor(PRED_T / PRED_DT) do
		local p, d, past = sampleAlong(poly, cum, v * i * PRED_DT)
		if past then break end
		pts[i + 1] = p
		dirs[i + 1] = d or look
	end
	return pts, dirs
end
local function predictObs(o)
	local pts, dirs = {}, {}
	local v = flat(o.vel)
	local d = v.Magnitude > 1 and v.Unit or (o.look and o.look.Magnitude > 0.1 and o.look.Unit) or V(0, 0, -1)
	for i = 0, math.floor(PRED_T / PRED_DT) do
		pts[i + 1] = flat(o.pos) + v * (i * PRED_DT)
		dirs[i + 1] = d
	end
	return pts, dirs
end
local function cachedPred(other)
	local p = predCache[other]
	if p and p.tick == predTick then return p.pts, p.dirs end
	local sp = flat(other.hull.AssemblyLinearVelocity).Magnitude
	local v = math.max(sp, (other.sV or 0))
	local pts, dirs = predictAI(other, v)
	predCache[other] = { tick = predTick, pts = pts, dirs = dirs }
	return pts, dirs
end

-- returns a speed cap (or nil) and who we give way to
local function crossingCheck(car, here, target, speed)
	local now = os.clock()
	-- keep giving way to the same car until it has gone by
	if car.yieldTo and now > (car.yieldUntil or 0) then car.yieldTo = nil end
	local vMe = math.max(speed, math.min(target, 14), 6)
	if target < 1 and speed < 1 then vMe = 6 end
	local myPts, myDirs = predictAI(car, vMe)
	if #myPts < 3 then return nil end
	local fhere = flat(here)
	local wMe = widthOf(car)
	local bestCap, bestWho
	-- near a junction (turn paths ahead)? then oncoming cars count too (one may be turning across us,
	-- or the lanes squeeze together through the junction)
	local nearJ = false
	for k = 1, math.min(#car.path, 8) do
		local kd = KIND[car.path[k]]
		if kd and kd ~= "uturn" then nearJ = true break end
	end
	for _, o in obstacles do
		if o.car == car or o.ped then continue end
		if o.car and (o.car == car.blocker or (car.ghost and o.car.ghost) or (car.passThru == o.car and now < (car.passThruUntil or 0))) then continue end
		local rel = flat(o.pos) - fhere
		if rel.Magnitude > 75 or math.abs(o.pos.Y - here.Y) > 8 then continue end
		if o.parked then continue end
		local oPts, oDirs
		if o.car then
			if not o.car.hull.Parent or o.car.mode then continue end
			oPts, oDirs = cachedPred(o.car)
		else
			oPts, oDirs = predictObs(o)
		end
		local wO = o.car and widthOf(o.car) or (o.person and 2 or 6.5)
		-- find the first moment we'd be crossing each other's path close together
		local hit
		for i = 1, math.min(#myPts, #oPts) do
			local a, b = myPts[i], oPts[i]
			local d = (a - b).Magnitude
			local c = math.abs(myDirs[i]:Dot(oDirs[i]))
			local thr
			if c < 0.9 then thr = (wMe + wO) / 2 + 3.2 -- crossing: allow for the long bodies
			elseif nearJ and myDirs[i]:Dot(oDirs[i]) < 0 then thr = (wMe + wO) / 2 + 0.6 -- oncoming, in a junction
			else thr = (o.person and 3 or 3.4) end -- side by side / nose to tail: only a real overlap counts
			if d < thr then hit = i break end
		end
		if hit and hit > 1 then
			local P = (myPts[hit] + oPts[hit]) / 2
			-- when does each of us first get near that point?
			local function firstNear(pts)
				for i = 1, #pts do if (pts[i] - P).Magnitude < 6 then return i end end
				return #pts + 1
			end
			local tMe, tO = firstNear(myPts), firstNear(oPts)
			local iYield
			if not o.car then
				iYield = true -- players (and their cars) always go first
			elseif o.car.yieldTo == car then
				iYield = false -- it's already waiting for us: go
			elseif car.yieldTo == o.car then
				iYield = true
			elseif tO + 1 < tMe then
				iYield = true -- it gets there clearly first
			elseif tMe + 1 < tO then
				iYield = false
			else
				iYield = rightOfWay(car) < rightOfWay(o.car)
			end
			if iYield then
				-- stop with our nose short of the crossing point (if we're not already in it)
				local dStop = (tMe - 1) * PRED_DT * vMe - car.len / 2 - 2.5
				if dStop > 0.5 then
					local cap = math.sqrt(2 * 9 * math.max(0, dStop - 1))
					if not bestCap or cap < bestCap then bestCap, bestWho = cap, o end
				end
			end
		end
	end
	if bestWho then
		if bestWho.car then
			car.yieldTo = bestWho.car
			car.yieldUntil = now + 4
		end
		return bestCap, bestWho
	end
	return nil
end

local function drive(car, dt, now)
	car.smooth = false -- (set again at the end of a normal drive step; the per-frame smoother only runs then)
	if car.mode then return driveCustom(car, dt, now) end
	local hull = car.hull
	if not hull.Parent then return false end
	local here = hull.Position - V(0, hull.Size.Y / 2, 0)
	local vel = hull.AssemblyLinearVelocity
	local speed = flat(vel).Magnitude

	-- flipped over? give up on this car after a while
	if hull.CFrame.UpVector.Y < 0.4 then
		car.flipT += dt
		if car.flipT > 6 then return false end
	else
		car.flipT = 0
	end
	if car.backing then return driveBacking(car, dt, now, here, speed) end

	-- move along the path: drop nodes we've reached or passed
	while #car.path > 1 do
		local a, b = POS[car.path[1]], POS[car.path[2]]
		local toA = flat(a) - flat(here)
		local seg = flat(b) - flat(a)
		if toA.Magnitude < 3.5 or (seg.Magnitude > 0.01 and toA:Dot(seg) < 0 and toA.Magnitude < 14) then
			if car.stoppedAt == car.path[1] then car.stoppedAt = nil end
			local g = groupOf[car.path[1]]
			car.curG = g
			car.prevNode = car.path[1]
			table.remove(car.path, 1)
			-- left the single-lane bit we were driving through: let others use it
			if car.claim and g ~= car.claim and groupOf[car.path[1]] ~= car.claim and groupOf[car.path[2] or 0] ~= car.claim then
				if car.inClaim then car.releasing = true end
			elseif car.claim and g == car.claim then
				car.inClaim = true
				car.releasing = false
				car.lastClaimNode = car.prevNode
			end
		else
			break
		end
	end
	extendPath(car)
	if #car.path < 2 then return false end -- reached a dead end
	-- remember the road just driven (so the car can back up along it if it has to give way)
	car.trail = car.trail or {}
	local tl = car.trail
	if #tl == 0 or (tl[#tl] - flat(here)).Magnitude > 2 then
		table.insert(tl, flat(here))
		if #tl > 18 then table.remove(tl, 1) end
	end
	if maybePark(car, here) then return true end
	-- only free the single-lane bit once the back of the car is out of it too
	if car.releasing and car.claim and (not car.lastClaimNode or (flat(POS[car.lastClaimNode]) - flat(here)).Magnitude > car.len / 2 + 3) then
		car.claim, car.releasing, car.inClaim = nil, false, false
	end

	-- knocked far off the lane (a crash): find the lane again
	local offLane = (flat(POS[car.path[1]]) - flat(here)).Magnitude
	if offLane > 30 then
		car.offT += dt
		if car.offT > 8 then return false end
	else
		car.offT = 0
	end

	-- aim at a point a little way along the lane (this also steers the car back after being pushed)
	-- (find the nearest point on the lane, then aim a few studs further along it, so the car
	-- follows bends closely instead of cutting the corner into parked cars)
	local fhere = flat(here)
	local a = flat(car.prevNode and POS[car.prevNode] or here)
	local b = flat(POS[car.path[1]])
	local ab = b - a
	local t = ab.Magnitude > 0.1 and math.clamp((fhere - a):Dot(ab) / ab:Dot(ab), 0, 1) or 1
	local cur = a + ab * t
	local remain = 5 + speed * 0.15
	local k = 1
	local segEnd = b
	while true do
		local seg = segEnd - cur
		if seg.Magnitude >= remain then cur += seg.Unit * remain break end
		remain -= seg.Magnitude
		cur = segEnd
		if not car.path[k + 1] then break end
		k += 1
		segEnd = flat(POS[car.path[k]])
	end
	local aimNode = car.path[k]
	local aim = V(cur.X, POS[aimNode].Y, cur.Z)
	local aimDir = flat(aim) - fhere
	aimDir = aimDir.Magnitude > 0.1 and aimDir.Unit or flat(hull.CFrame.LookVector).Unit

	-- how fast we'd like to go
	local lim = LIMIT[car.path[1]] or 30
	local target = lim * (lim >= 90 and math.max(car.factor, 0.93) or car.factor)
	-- slow for bends: biggest change of direction in the next ~35 studs
	local turnAhead = 0
	local dist = 0
	local prevDir = aimDir
	local turnSide = 0
	local bendCap = math.huge
	local distToFirst = (flat(POS[car.path[1]]) - flat(here)).Magnitude
	for k = 1, math.min(#car.path - 1, 10) do
		local a, b = POS[car.path[k]], POS[car.path[k + 1]]
		local d = flat(b) - flat(a)
		if d.Magnitude > 2.5 then -- (tiny links at road-piece joins can point anywhere)
			local dd = d.Unit
			local ang = math.acos(math.clamp(prevDir:Dot(dd), -1, 1))
			turnAhead = math.max(turnAhead, ang)
			-- (2026-11-17 smoother AI) a speed for this bend that changes smoothly with how sharp it is,
			-- and start slowing early enough to reach it gently (instead of jumping between 20 / 13 / 9)
			local deg = math.deg(ang)
			if deg > 15 then
				local vb
				if deg < 25 then vb = 40 - (deg - 15) * 2
				elseif deg < 55 then vb = 20 - (deg - 25) * (7 / 30)
				elseif deg < 115 then vb = 13 - (deg - 55) * (4 / 60)
				else vb = math.max(8, 9 - (deg - 115) / 65) end
				local before = math.max(0, distToFirst + dist - 3)
				bendCap = math.min(bendCap, math.sqrt(vb * vb + 2 * 6 * before))
			end
			-- which way is the turn (for the indicator)
			local crossY = aimDir.X * dd.Z - aimDir.Z * dd.X
			if math.acos(math.clamp(aimDir:Dot(dd), -1, 1)) > math.rad(40) and turnSide == 0 and dist < 40 then
				turnSide = crossY > 0 and 1 or -1 -- +1 = right turn (x->z rotation is clockwise from above)
			end
		end
		dist += (flat(b) - flat(a)).Magnitude
		if dist > 55 then break end
	end
	target = math.min(target, bendCap)
	local k1 = KIND[car.path[1]]
	if k1 == "ring" then target = math.min(target, 18) elseif k1 == "uturn" then target = math.min(target, 9) end

	local why = "road"
	-- calm near a learner on a driving test: slower, so it never rushes them
	for _, tp in testCarPos do
		local d = (flat(tp) - flat(here)).Magnitude
		if d < 80 then target = math.min(target, math.max(10, lim * 0.7)) break end
	end
	local function stopIn(d) target = math.min(target, math.sqrt(2 * 9 * math.max(0, d - 1))) end
	if car.parkBay then target = math.min(target, 12) end -- slowing to turn into the car park

	-- traffic controls ahead
	dist = (flat(POS[car.path[1]]) - flat(here)).Magnitude
	for k = 1, #car.path do
		local n = car.path[k]
		if k > 1 then dist += (flat(POS[n]) - flat(POS[car.path[k - 1]])).Magnitude end
		if dist > 60 then break end
		local c = CTRL[n]
		if c and car.stoppedAt ~= n and car.passed ~= n then
			if c:sub(1, 2) == "L:" then
				local sig = signalOf[n]
				local st = sig and sig:GetAttribute("State")
				if st == "Red" or st == "RedAmber" or (st == "Amber" and dist > 10) then stopIn(dist) why = "light" break end
			elseif c == "S" or c == "G" then
				why = c .. string.format("%.0f", dist)
				if c == "S" then stopIn(dist)
				else
					-- (2026-11-17 smarter AI) look early: nothing coming -> keep a calm 11 through the give way
					-- (2026-11-17 smarter AI) nothing near at all -> approach a little quicker (8), but still
					-- come to the line and look (the crossing check decides if it's safe to go)
					local ahead2 = car.path[k + 2] and POS[car.path[k + 2]] or POS[n]
					if dist < 28 and not busyNear(ahead2, 60, car) then
						target = math.min(target, 8 + dist * 0.4)
					else
						target = math.min(target, 6 + dist * 0.5)
					end
				end
				if dist < 4 then
					if c == "S" and speed > 1 then break end
					-- at the line: wait until nothing is coming
					car.waitT += dt
					local ahead = car.path[k + 2] and POS[car.path[k + 2]] or POS[n]
					if (c == "S" and car.waitT < 1) or busyNear(ahead, 26, car) then
						stopIn(dist)
						if car.waitT > 12 then car.passed = n; car.waitT = 0 end -- don't wait forever
					else
						car.passed = n
						car.waitT = 0
					end
				end
				break
			end
		end
	end

	-- single-lane bit ahead (parked cars both sides): only go in if nobody is coming the other way
	do
		local d = (flat(POS[car.path[1]]) - flat(here)).Magnitude
		for k = 1, #car.path do
			local n = car.path[k]
			if k > 1 then d += (flat(POS[n]) - flat(POS[car.path[k - 1]])).Magnitude end
			if d > 45 then break end
			local g = groupOf[n]
			if g and g ~= car.claim then
				if g == car.curG then
					car.claim, car.claimSide, car.inClaim = g, sideOf[n], true -- already in it
				elseif narrowBusy(g, sideOf[n], car) then
					-- stop with the whole car (not just its middle) before the narrow bit
					local t2 = math.sqrt(2 * 9 * math.max(0, d - car.len / 2 - 3))
					if t2 < target then target = t2; why = "narrow wait" end
				elseif d < 30 + car.len / 2 then
					car.claim, car.claimSide, car.inClaim = g, sideOf[n], false
				end
				break
			end
			if g and g == car.claim then break end
		end
	end

	-- keep a safe gap to whatever is in front
	local gap = gapAhead(car, here)
	if gap then
		local t2 = math.max(0, (gap - 5) * 0.8)
		-- something moving ahead (highway): we may go as fast as it plus what we can still brake away
		local lead = car.blockObs and math.max(0, flat(car.blockObs.vel):Dot(flat(hull.CFrame.LookVector)))
		-- (2026-11-17, "look two cars ahead") if the car in front is an AI car that is about to slow down (its plan
		-- is slower than it's going), use that, so braking ripples smoothly down a queue instead of late and hard
		if lead and car.blocker and car.blocker.v then lead = math.min(lead, car.blocker.v + 1) end
		if lead and lead > 3 then
			local room = math.max(0, gap - 8 - 0.45 * lead)
			t2 = math.max(t2, math.sqrt(lead * lead + 2 * 11 * room))
		end
		if t2 < target then target = t2; why = "gap" .. math.floor(gap) .. "/" .. tostring(car.gapWho) end
	end
	pcall(tryLaneChange, car, here, gap, lim, now)
	-- (2026-11-17) honk (politely) at a player who has been blocking the road for a while; never pushes
	do
		local bo2 = car.blockObs
		local byPlayer = bo2 and not bo2.car and not bo2.ped and (bo2.person or bo2.driven or (bo2.model ~= nil and not bo2.parked))
		if byPlayer and gap and gap < 14 and car.v < 1 then
			car.honkT = (car.honkT or 0) + dt
			if car.honkT > 5 and now > (car.honkAt or 0) then
				car.honkAt = now + 9
				local snd = hull:FindFirstChild("AIHorn")
				if not snd then
					snd = Instance.new("Sound")
					snd.Name = "AIHorn"
					snd.SoundId = "rbxassetid://130596202107609"
					snd.Volume = 0.55
					snd.RollOffMaxDistance = 140
					snd.Parent = hull
				end
				snd.TimePosition = 0
				snd:Play()
				task.delay(0.45, function() if snd.Parent then snd:Stop() end end)
			end
		else
			car.honkT = 0
		end
	end
	-- crossing paths: give way to whoever gets to the crossing point first (see crossingCheck)
	do
		local cap, who = crossingCheck(car, here, target, speed)
		if cap and cap < target then
			target = cap
			why = "give way to " .. (who.car and (who.car.kind .. who.car.id) or (who.person and "person" or "player"))
		end
	end
	-- deadlock (2026-11-14, a friend's pictures of mountain hairpins and a junction): two AI cars each stopped
	-- for the other (coming round a hairpin at an angle, nose to nose, or both turning at a junction). The
	-- "stuck" check below never sees this (neither car is trying to move), so: after 3 s both drive through
	-- each other for a moment. A car simply queuing behind a stopped car in its own lane doesn't count.
	do
		local b = car.blocker
		local waiting = gap and gap < 10 and car.v < 1.5 and b and b.hull and b.hull.Parent
		if waiting then
			local myD = flat(hull.CFrame.LookVector)
			local bD = flat(b.hull.CFrame.LookVector)
			myD = myD.Magnitude > 0.1 and myD.Unit or V(0, 0, -1)
			bD = bD.Magnitude > 0.1 and bD.Unit or V(0, 0, -1)
			local ahead = (flat(b.hull.Position) - flat(here)):Dot(myD) > 0
			local queue = myD:Dot(bD) > 0.8 and ahead and b.blocker ~= car
			if not queue and flat(b.hull.AssemblyLinearVelocity).Magnitude < 1.5 then
				car.deadT = (car.deadT or 0) + dt
			else
				car.deadT = 0
			end
		else
			car.deadT = 0
		end
		if car.deadT > 3 then
			car.deadT = 0
			car.passThru, car.passThruUntil = b, os.clock() + 6
			b.passThru, b.passThruUntil = car, os.clock() + 6
			setGhost(car, true, now)
			setGhost(b, true, now)
			folder:SetAttribute("DeadlocksFreed", (folder:GetAttribute("DeadlocksFreed") or 0) + 1)
		end
	end
	-- merging: take turns with the car joining from the other lane
	do
		car.mergeT = (car.mergeT or 0) - dt
		if car.mergeT <= 0 then car.mergeT = 0.25; car.mergeWant = mergeYield(car, cars) end
		if car.mergeWant and car.mergeWant < target then target = car.mergeWant; why = "merge" end
	end
	-- don't drive into a junction or roundabout unless there's room to get out the other side
	-- (a queue stopped just past it would leave us blocking everyone crossing)
	local bo = car.blockObs
	if gap and bo and flat(bo.vel).Magnitude < 3 and KIND[car.path[1]] == nil then
		local d = (flat(POS[car.path[1]]) - fhere).Magnitude
		local dStart, dEnd
		for k = 1, math.min(#car.path, 14) do
			local n = car.path[k]
			if k > 1 then d += (flat(POS[n]) - flat(POS[car.path[k - 1]])).Magnitude end
			if d > 70 then break end
			local kd = KIND[n]
			if kd and kd ~= "uturn" and not dStart then dStart = d
			elseif dStart and not kd then dEnd = d break end
		end
		if dStart and dEnd and dStart > car.len / 2 + 0.5 then
			local room = gap + car.len / 2 - dEnd -- free road after the junction
			if room < car.len + 2 then
				local t2 = math.sqrt(2 * 9 * math.max(0, dStart - car.len / 2 - 1.5))
				if t2 < target then target = t2; why = "keep junction clear" end
			end
		end
	end

	-- jammed? (stopped close behind something that is facing us, or a ring of cars all waiting
	-- for each other, or pushing against something that isn't moving)
	local front
	if gap and gap < 10 and bo then front = bo end
	if not front and car.v > 2 and speed < 0.6 then
		local myD = flat(hull.CFrame.LookVector).Unit
		for _, o in obstacles do
			if o.car ~= car and not o.person then
				local rel = flat(o.pos) - fhere
				local along = rel:Dot(myD)
				if along > 0 and along < car.len / 2 + o.half + 3 and math.abs(rel.X * myD.Z - rel.Z * myD.X) < 4.5 then front = o break end
			end
		end
	end
	if front and speed < 0.8 then car.jamT = (car.jamT or 0) + dt else car.jamT = 0 end
	if car.jamT > 2.5 and now > (car.coolT or 0) and front.look then
		local myD = flat(hull.CFrame.LookVector).Unit
		local headOn = myD:Dot(front.look) < -0.25
		local cycle = false
		if front.car then
			local c, n = front.car.blocker, 0
			while c and n < 8 do
				if c == car then cycle = true break end
				c = c.blocker
				n += 1
			end
		end
		if headOn or cycle then
			local other = front.car
			if not other then
				-- a player driving at us: players always get the right of way (an empty parked car: just wait)
				if front.driven then startBacking(car, {}) end
			elseif not other.backing and (car.jamTries or 0) < 2 and rightOfWay(car) < rightOfWay(other) then
				startBacking(car, { other = other })
				if car.backing then
					car.jamTries, car.jamTriesAt = (car.jamTries or 0) + 1, now
					other.jamTries, other.jamTriesAt = (other.jamTries or 0) + 1, now
				end
			end
			car.jamT = 0
			if car.backing then
				car.v = 0
				car.lv.VectorVelocity = V(0, hoverVy(car), 0)
				return true
			end
		end
	end

	if unjam(car, dt, now, speed, gap) then return true end
	if car.ghost then why = "ghost " .. why end

	local whyText = why .. " t" .. math.floor(target)
	if whyText ~= car.why then car.why = whyText; car.model:SetAttribute("Why", whyText) end

	-- smooth speed changes
	-- pick up speed faster on fast roads (joining the highway), gently in town
	local accel = target > car.v and ((lim >= 60) and 10 or 7) * (car.cheeky and 1.25 or 1) or 16
	if target > car.v then car.v = math.min(target, car.v + accel * dt) else car.v = math.max(target, car.v - accel * dt) end

	-- stuck (blocked for a long time, e.g. by a crash): remove it
	if car.v < 0.5 and speed < 0.5 then car.stuckT += dt else car.stuckT = 0 end
	if car.stuckT > 45 then return false end
	-- wedged: hasn't really moved for 40 s (even if it keeps trying), and isn't just waiting at a red light.
	-- If a player is close by it gets a bit longer (so it doesn't vanish in front of them), 90 s at most.
	if not car.lastPos or (flat(here) - car.lastPos).Magnitude > 3 then car.lastPos = flat(here); car.lastMoveT = now end
	local still = now - car.lastMoveT
	if still > 40 and not (why == "light" and still < 90) then
		local close = false
		for _, pl in Players:GetPlayers() do
			local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			if r and (flat(r.Position) - flat(here)).Magnitude < 50 then close = true break end
		end
		if not close or still > 90 then return false end
	end

	-- push the car along (the limited force means collisions still shove it)
	local fitY, fitN, ray = groundFit(car)
	local groundY = fitY or POS[car.path[1]].Y
	-- airborne (knocked up by a crash): no lift, so it falls back down instead of floating away
	local airborne = hull.Position.Y - groundY > car.ride + 3
	local wantLift = airborne and 0 or car.mass * workspace.Gravity
	-- a bump never throws a car up into the air
	local av = hull.AssemblyLinearVelocity
	if av.Y > 12 then hull.AssemblyLinearVelocity = V(av.X, 12, av.Z) end
	local aa = hull.AssemblyAngularVelocity
	if aa.Magnitude > 4 then hull.AssemblyAngularVelocity = aa.Unit * 4 end
	if car.lift and car.lift.Force.Y ~= wantLift then car.lift.Force = V(0, wantLift, 0) end
	-- follow the road's own slope (ramps): move along the ground and tilt the body to match it, so the
	-- body's ends never scrape a slope (that made cars bounce on the highway ramps)
	local flatAim = V(aimDir.X, 0, aimDir.Z)
	flatAim = flatAim.Magnitude > 0.01 and flatAim.Unit or V(0, 0, -1)
	local n = fitN
	local gdir = flatAim - n * flatAim:Dot(n)
	gdir = gdir.Magnitude > 0.01 and gdir.Unit or flatAim
	local want = gdir * car.v
	local vy = math.clamp(want.Y + (groundY + car.ride - hull.Position.Y) * 6, -25, 25)
	car.lv.VectorVelocity = V(want.X, vy, want.Z)
	car.ao.CFrame = CFrame.lookAt(Vector3.zero, gdir, n)
	-- (2026-11-17 smoother AI) the 10-per-second plan; smoothMotion() eases towards it every frame
	if not car.smoothWas then
		local lk = flat(hull.CFrame.LookVector)
		car.sDir = lk.Magnitude > 0.1 and lk.Unit or gdir
		car.sV = speed
	end
	car.gY, car.gN, car.gDir = groundY, n, gdir
	car.smooth = true

	-- lights: brakes when slowing / stopped, indicator before a turn
	local braking = (target < car.v - 0.5) or car.v < 1
	if braking ~= car.brakeOn then
		car.brakeOn = braking
		setLamp(car.brakes, braking, LAMP.brakeOn, LAMP.brakeOff)
	end
	local blink = (now % 0.7) < 0.35
	local side = car.parkBay and -1 or car.lcSide or turnSide
	if side ~= car.signal or side ~= 0 then
		car.signal = side
		setLamp(car.indL, side == -1 and blink, LAMP.indOn, LAMP.indOff)
		setLamp(car.indR, side == 1 and blink, LAMP.indOn, LAMP.indOff)
	end
	return true
end

---------------------------------------------------------------- spawning / removing
local function levelFor(player)
	local server = workspace:GetAttribute("TrafficLevel") or "Medium"
	local pref = player:GetAttribute("TrafficPref") or "Medium"
	if not ORDER[server] then server = "Medium" end
	if not ORDER[pref] then pref = "Medium" end
	return ORDER[pref] < ORDER[server] and pref or server
end

local function playerSpots()
	local t = {}
	for _, pl in Players:GetPlayers() do
		local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		if root then table.insert(t, { player = pl, pos = root.Position }) end
	end
	return t
end

local function freeSpot(node)
	local p = POS[node]
	local fast = (LIMIT[node] or 30) >= 60
	local nx = NXT[node] and NXT[node][1]
	local dir = nx and flat(POS[nx] - p) or Vector3.zero
	dir = dir.Magnitude > 0.1 and dir.Unit or nil
	for _, o in obstacles do
		local rel = o.pos - p
		if rel.Magnitude < 28 then return false end
		-- a fast road: a new car starts moving at once, so keep well clear of anything just ahead / behind
		if fast and dir and math.abs(rel.Y) < 8 then
			local fr = flat(rel)
			local along = fr:Dot(dir)
			local side = math.abs(fr.X * dir.Z - fr.Z * dir.X)
			if along > 0 and along < 160 and side < 9 then return false end
			if along < 0 and along > -70 and side < 9 then return false end
		end
	end
	return true
end

-- quieter by default in the mountains and the rich district (creator 2026-11-14 07:01): half the cars around
-- a player there, unless the player is on / next to the highway (fast lanes within 60)
local SpeedLimitsQ = require(ReplicatedStorage:WaitForChild("CarSystem"):WaitForChild("SpeedLimits"))
local QUIET = 0.5
local function quietAt(p)
	local cx, cz = math.floor(p.X / CELL), math.floor(p.Z / CELL)
	for gx = cx - 1, cx + 1 do
		for gz = cz - 1, cz + 1 do
			local list = cells[gx .. "," .. gz]
			if list then
				for _, n in list do
					if (LIMIT[n] or 0) >= 70 and (flat(POS[n]) - flat(p)).Magnitude < 60 then return false end
				end
			end
		end
	end
	if p.Z > 1000 then return true end -- the mountains (both ranges and their villages) are all south of the river
	local _, v = SpeedLimitsQ.villageAt(p.X, p.Z)
	return v ~= nil and v.kind == "Residential"
end

local function trySpawnNear(center)
	if math.random() < 0.2 and spawnParked(center) then return true end
	local cx, cz = math.floor(center.X / CELL), math.floor(center.Z / CELL)
	local r = math.ceil(SPAWN_MAX / CELL)
	for _ = 1, 25 do
		local gx, gz = cx + math.random(-r, r), cz + math.random(-r, r)
		local list = cells[gx .. "," .. gz]
		if list then
			local node = list[math.random(1, #list)]
			local d = (flat(POS[node]) - flat(center)).Magnitude
			if d > SPAWN_MIN and d < SPAWN_MAX and math.abs(POS[node].Y - center.Y) < 40 and freeSpot(node) then
				spawnCar(node)
				return true
			end
		end
	end
	return false
end

task.spawn(function()
	while true do
		task.wait(0.5)
		local spots = playerSpots()
		-- remove cars nobody is near
		for k = #cars, 1, -1 do
			local car = cars[k]
			local near = false
			if car.hull.Parent then
				for _, s in spots do
					if (flat(s.pos) - flat(car.hull.Position)).Magnitude < DESPAWN then near = true break end
				end
			end
			if not near then removeCar(k) end
		end
		if (workspace:GetAttribute("TrafficLevel") or "Medium") == "Off" then
			for k = #cars, 1, -1 do removeCar(k) end
		else
			-- top up around each player
			for _, s in spots do
				local want = PER_PLAYER[levelFor(s.player)] or 0
				if want > 0 and quietAt(s.pos) then want = math.max(2, math.floor(want * QUIET + 0.5)) end
				local have = 0
				for _, car in cars do
					if (flat(car.hull.Position) - flat(s.pos)).Magnitude < SPAWN_MAX + 40 then have += 1 end
				end
				if have < want and #cars < MAX_TOTAL then trySpawnNear(s.pos) end
			end
		end
	end
end)

-- testing hook (Studio / admin tools): spawn an AI car on a given lane node
do
	local dbg = game.ServerStorage:FindFirstChild("TrafficDebug") or Instance.new("BindableFunction")
	dbg.Name = "TrafficDebug"
	dbg.Parent = game.ServerStorage
	dbg.OnInvoke = function(cmd, a)
		if cmd == "spawnAt" and NXT[a] and #NXT[a] > 0 then
			local c = spawnCar(a, "Car")
			return c.model
		elseif cmd == "headon" then
			-- car A drives along from node a; car B is put further along A's lane facing it (as if it went
			-- the wrong way), so the two meet nose to nose
			local lane, d = { a }, 0
			while d < 45 do
				local n = NXT[lane[#lane]][1]
				if not n then break end
				d += flat(POS[n] - POS[lane[#lane]]).Magnitude
				table.insert(lane, n)
			end
			local A = spawnCar(a, "Car")
			local B = spawnCar(lane[#lane], "Car")
			local path = {}
			for k = #lane - 1, 1, -1 do table.insert(path, lane[k]) end
			B.path = path
			B.prevNode = lane[#lane]
			local p = POS[lane[#lane]] + V(0, 0.05, 0)
			local dir = flat(POS[lane[#lane - 1]] - POS[lane[#lane]]).Unit
			B.model:PivotTo(CFrame.lookAt(p, p + dir))
			B.ao.CFrame = CFrame.lookAt(Vector3.zero, dir)
			-- give both a little road behind them to reverse along
			A.trail, B.trail = {}, {}
			for k = 6, 1, -1 do
				table.insert(A.trail, flat(POS[a]) - flat(POS[lane[2]] - POS[a]).Unit * (k * 2))
				table.insert(B.trail, flat(p) - dir * (k * 2))
			end
			return A.model, B.model
		elseif cmd == "pair" then
			-- a single-lane bit with a node and an oncoming node ~22 studs ahead (to test head-on meetings)
			local skip = a or 0
			for i, g in groupOf do
				local n = NXT[i][1]
				if n and flat(POS[n] - POS[i]).Magnitude > 1 then
					local d = flat(POS[n] - POS[i]).Unit
					for _, j in groupNodes[g] do
						if sideOf[j] ~= sideOf[i] then
							local rel = flat(POS[j] - POS[i])
							local along = rel:Dot(d)
							local lat = math.abs(rel.X * d.Z - rel.Z * d.X)
							if along > 18 and along < 26 and lat < 6 then
								if skip <= 0 then return i, j, lat end
								skip -= 1
								break
							end
						end
					end
				end
			end
		end
	end
end

-- (2026-11-17, creator: "make the ai cars smoother") every frame, ease each car's speed and heading towards
-- what the 10-per-second planner wants, so speed changes and turns are smooth curves instead of little steps.
-- Braking eases in faster than speeding up, so cars still stop where the planner wants them to.
local function smoothMotion(dt)
	for _, car in cars do
		local hull = car.hull
		if car.smooth and hull and hull.Parent and car.gDir then
			if not car.sDir then car.sDir = car.gDir; car.sV = car.v end
			local turnK = 1 - math.exp(-dt * 9)
			local d = car.sDir:Lerp(car.gDir, turnK)
			car.sDir = d.Magnitude > 0.01 and d.Unit or car.gDir
			local rate = car.v < car.sV and 14 or 6
			car.sV += (car.v - car.sV) * (1 - math.exp(-dt * rate))
			local hv = car.sDir * car.sV
			local vy = math.clamp(hv.Y + (car.gY + car.ride - hull.Position.Y) * 6, -25, 25)
			car.lv.VectorVelocity = V(hv.X, vy, hv.Z)
			car.ao.CFrame = CFrame.lookAt(Vector3.zero, car.sDir, car.gN)
		end
		car.smoothWas = car.smooth
	end
end

-- drive every car 10 times a second (the physics constraints keep the motion smooth in between)
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	pcall(smoothMotion, dt)
	acc += dt
	if acc < 0.1 then return end
	local step = acc
	acc = 0
	gatherObstacles()
	-- (2026-11-17) cars on a driving test: AI drives calmly near them
	table.clear(testCarPos)
	for _, o in obstacles do
		if o.model and o.model:GetAttribute("InTest") then table.insert(testCarPos, o.pos) end
	end
	predTick += 1
	if predTick % 50 == 0 then for k in predCache do if not k.hull or not k.hull.Parent then predCache[k] = nil end end end
	local now = os.clock()
	for k = #cars, 1, -1 do
		local ok, keep = pcall(drive, cars[k], step, now)
		if not ok then warn("TrafficServer: ", keep) end
		if not ok or not keep then removeCar(k) end
	end
end)
