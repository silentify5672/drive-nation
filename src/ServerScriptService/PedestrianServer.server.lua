-- PedestrianServer: simple people walking on the pavements near players.
-- * Walk network built from the town's Pavement parts when the server starts.
-- * They cross at the 4 zebra crossings (when no car is coming, or after waiting a while)
--   and at the town-centre traffic lights (only while the cars on that road have a red light).
-- * AI cars stop for them (TrafficServer reads ServerStorage.PedestrianState).
-- * How many: same setting as traffic (lower of the server level and the player's own choice).
-- They're light: no Humanoid, the server only moves one invisible root part; arms and legs swing
-- on each player's computer (StarterPlayerScripts.PedestrianClient).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local State = require(game.ServerStorage:WaitForChild("PedestrianState"))
local Outfits = require(game.ServerStorage:WaitForChild("PedestrianOutfits"))

local V = Vector3.new
local function flat(v) return V(v.X, 0, v.Z) end

local PER_PLAYER = { Off = 0, Low = 6, Medium = 12, High = 20 }
local ORDER = { Off = 0, Low = 1, Medium = 2, High = 3 }
local MAX_TOTAL = 50
local SPAWN_MIN, SPAWN_MAX, DESPAWN = 50, 220, 280

local folder = workspace:FindFirstChild("Pedestrians") or Instance.new("Folder")
folder.Name = "Pedestrians"
folder.Parent = workspace

---------------------------------------------------------------- walk network
local nodes, links = {}, {}
local crossing = {} -- [a .. ":" .. b] = { kind = "zebra"/"light", centre = Vector3, signal = Model }
local grid, GC = {}, 6
local function cellKey(x, z) return math.floor(x / GC) .. "," .. math.floor(z / GC) end
local function nearestNode(p, maxD)
	local best, bd
	local r = math.ceil(maxD / GC)
	local gx, gz = math.floor(p.X / GC), math.floor(p.Z / GC)
	for ox = -r, r do for oz = -r, r do
		for _, i in grid[(gx + ox) .. "," .. (gz + oz)] or {} do
			local d = (flat(nodes[i]) - flat(p)).Magnitude
			if d < maxD and math.abs(nodes[i].Y - p.Y) < 4 and (not bd or d < bd) then bd, best = d, i end
		end
	end end
	return best, bd
end
local function addNode(p)
	local near = nearestNode(p, 3)
	if near then return near end
	table.insert(nodes, p)
	local i = #nodes
	links[i] = {}
	local k = cellKey(p.X, p.Z)
	grid[k] = grid[k] or {}
	table.insert(grid[k], i)
	return i
end
local function link(a, b)
	if a and b and a ~= b and not table.find(links[a], b) then
		table.insert(links[a], b)
		table.insert(links[b], a)
	end
end

local ready = false
local spawnCells = {} -- big squares of nodes for quick spawning
task.spawn(function()
	local pieces = {}
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") and d.Name:sub(1, 8) == "Pavement" and not d:GetAttribute("NoWalk") and d.Size.Y < 3 and math.abs(d.CFrame.UpVector.Y) > 0.95 then
			table.insert(pieces, d)
		end
	end
	for n, p in pieces do
		if n % 200 == 0 then task.wait() end
		local cf, s = p.CFrame, p.Size
		local top = p.Position.Y + s.Y / 2
		local c = V(p.Position.X, top, p.Position.Z)
		local axis, len
		if s.X >= s.Z then axis, len = flat(cf.RightVector).Unit, s.X else axis, len = flat(cf.LookVector).Unit, s.Z end
		if len < 10 then
			addNode(c) -- small block (e.g. roundabout ring pieces)
		else
			local steps = math.max(1, math.ceil((len - 2) / 16))
			local prev
			for j = 0, steps do
				local q = c + axis * (-(len - 2) / 2 + (len - 2) * j / steps)
				local i = addNode(q)
				if prev then link(prev, i) end
				prev = i
			end
		end
	end
	-- join loose ends to the nearest other pavement within 8 studs (corners, ring pieces)
	for i = 1, #nodes do
		if #links[i] <= 1 then
			local best, bd
			local gx, gz = math.floor(nodes[i].X / GC), math.floor(nodes[i].Z / GC)
			for ox = -2, 2 do for oz = -2, 2 do
				for _, j in grid[(gx + ox) .. "," .. (gz + oz)] or {} do
					if j ~= i and not table.find(links[i], j) then
						local d = (nodes[j] - nodes[i]).Magnitude
						if d < 8 and (not bd or d < bd) then bd, best = d, j end
					end
				end
			end end
			if best then link(i, best) end
		end
	end
	local function addCrossing(e1, e2, info)
		local a = nearestNode(e1, 10) or addNode(e1)
		local b = nearestNode(e2, 10) or addNode(e2)
		if a == b then return false end
		if #links[a] == 0 then local n = nearestNode(e1 + V(0, 0, 0.01), 10) link(a, n) end
		link(a, b)
		crossing[a .. ":" .. b] = info
		crossing[b .. ":" .. a] = info
		return true
	end
	-- zebra crossings
	local zebras = 0
	local cr = workspace:FindFirstChild("Roads") and workspace.Roads:FindFirstChild("Crossings")
	if cr then
		for _, m in cr:GetChildren() do
			if m:IsA("Model") then
				local cf, size = m:GetBoundingBox()
				local dir, L
				if size.X >= size.Z then dir, L = flat(cf.RightVector).Unit, size.X else dir, L = flat(cf.LookVector).Unit, size.Z end
				local y = 0.7
				local n0 = nearestNode(cf.Position + dir * (L / 2 + 3), 12)
				if n0 then y = nodes[n0].Y end
				local c = V(cf.Position.X, y, cf.Position.Z)
				if addCrossing(c - dir * (L / 2 + 3), c + dir * (L / 2 + 3), { kind = "zebra", centre = c }) then zebras += 1 end
			end
		end
	end
	-- crossings at traffic lights: just past each stop line that has a signal, kerb to kerb
	local lights = 0
	local signals = CollectionService:GetTagged("TrafficSignal")
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Roads }
	local function pavementAt(p)
		local r = workspace:Raycast(p + V(0, 5, 0), V(0, -8, 0), rp)
		return r and r.Instance.Name:sub(1, 8) == "Pavement" and not r.Instance:GetAttribute("NoWalk") and r.Position
	end
	for _, p in workspace.Roads:GetDescendants() do
		if p:IsA("BasePart") and p.Name:match("^StopLine_") then
			local travel = flat(p.CFrame.LookVector)
			if travel.Magnitude > 0.5 then
				travel = travel.Unit
				local group = math.abs(travel.Z) > 0.5 and "NS" or "EW"
				local sig
				for _, s in signals do
					if s:IsDescendantOf(workspace) and s:GetAttribute("Group") == group and (s:GetPivot().Position - p.Position).Magnitude < 45 then sig = s break end
				end
				if sig then
					-- the stop line covers the left half of the road; the road's middle is 7 studs to its right.
					-- Cross between the nearest pavement corners on each side of this road.
					local right = travel:Cross(Vector3.yAxis)
					local mid = p.Position + right * 7 - travel * 2
					local ends = {}
					for _, sgn in { 1, -1 } do
						local want = mid + right * sgn * 20
						local best, bd
						for i, q in nodes do
							local rel = flat(q - mid)
							-- on the correct side of the road and not out in the junction
							if rel:Dot(right) * sgn > 12 and #links[i] > 0 then
								local d = (flat(q) - flat(want)).Magnitude
								if d < 26 and (not bd or d < bd) then bd, best = d, i end
							end
						end
						ends[sgn] = best
					end
					if ends[1] and ends[-1] and (nodes[ends[1]] - nodes[ends[-1]]).Magnitude < 70 then
						local a, b = ends[-1], ends[1]
						local c = (nodes[a] + nodes[b]) / 2
						link(a, b)
						crossing[a .. ":" .. b] = { kind = "light", centre = c, signal = sig }
						crossing[b .. ":" .. a] = crossing[a .. ":" .. b]
						lights += 1
					end
				end
			end
		end
	end
	for i, p in nodes do
		if #links[i] > 0 then
			local k = math.floor(p.X / 60) .. "," .. math.floor(p.Z / 60)
			spawnCells[k] = spawnCells[k] or {}
			table.insert(spawnCells[k], i)
		end
	end
	print(string.format("PedestrianServer: %d pavement pieces -> %d walk points, %d zebra + %d light crossings", #pieces, #nodes, zebras, lights))
	ready = true
end)

---------------------------------------------------------------- people
local SKIN = { Color3.fromRGB(255, 220, 180), Color3.fromRGB(230, 185, 140), Color3.fromRGB(190, 140, 100), Color3.fromRGB(140, 95, 60), Color3.fromRGB(95, 65, 45) }
local SHIRT = { Color3.fromRGB(200, 50, 50), Color3.fromRGB(40, 90, 170), Color3.fromRGB(240, 240, 240), Color3.fromRGB(40, 40, 45), Color3.fromRGB(60, 140, 80), Color3.fromRGB(230, 180, 40), Color3.fromRGB(150, 80, 160), Color3.fromRGB(240, 130, 60) }
local TROUSERS = { Color3.fromRGB(30, 40, 70), Color3.fromRGB(40, 40, 45), Color3.fromRGB(110, 90, 70), Color3.fromRGB(80, 80, 85), Color3.fromRGB(60, 80, 120) }
local function pick(t) return t[math.random(1, #t)] end

local function part(model, name, size, colour, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = colour
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.Parent = model
	return p
end

local function makePerson(cf)
	local m = Instance.new("Model")
	m.Name = "Person"
	local root = part(m, "Root", V(2, 2, 1), Color3.new(), nil)
	root.Transparency = 1
	root.Anchored = true
	root.CFrame = cf
	m.PrimaryPart = root
	local shirt, skin, trousers = pick(SHIRT), pick(SKIN), pick(TROUSERS)
	local torso = part(m, "Torso", V(2, 2, 1), shirt)
	torso.CFrame = cf
	local head = part(m, "Head", V(1.25, 1.25, 1.25), skin)
	head.CFrame = cf * CFrame.new(0, 1.65, 0)
	if math.random() < 0.5 then
		local hair = part(m, "Hair", V(1.3, 0.45, 1.3), pick({ Color3.fromRGB(40, 30, 20), Color3.fromRGB(90, 60, 30), Color3.fromRGB(200, 170, 90), Color3.fromRGB(20, 20, 20) }))
		hair.CFrame = cf * CFrame.new(0, 2.2, 0)
		local w = Instance.new("WeldConstraint"); w.Part0 = head; w.Part1 = hair; w.Parent = hair
	end
	for _, pr in { { torso, root }, { head, torso } } do
		local w = Instance.new("WeldConstraint"); w.Part0 = pr[2]; w.Part1 = pr[1]; w.Parent = pr[1]
	end
	-- limbs on Motor6Ds so each player's computer can swing them
	local function limb(name, colour, jointOffset)
		local l = part(m, name, V(1, 2, 1), colour)
		local mo = Instance.new("Motor6D")
		mo.Name = name .. "Joint"
		mo.Part0 = torso
		mo.Part1 = l
		mo.C0 = CFrame.new(jointOffset)
		mo.C1 = CFrame.new(0, 1, 0)
		mo.Parent = torso
		return l
	end
	limb("LeftArm", skin, V(-1.5, 1, 0))
	limb("RightArm", skin, V(1.5, 1, 0))
	limb("LeftLeg", trousers, V(-0.5, -1, 0))
	limb("RightLeg", trousers, V(0.5, -1, 0))
	m:SetAttribute("Walk", 0)
	m.Parent = folder
	return m, root
end

local peds = {}
local HEIGHT = 3 -- root centre above the pavement
local checkHits -- defined below

local function spawnPed(node)
	local opts = links[node]
	local nextN = opts[math.random(1, #opts)]
	if crossing[node .. ":" .. nextN] then return end
	local p = nodes[node] + V(0, HEIGHT, 0)
	local dir = flat(nodes[nextN] - nodes[node])
	if dir.Magnitude < 0.1 then return end
	-- 20 outfit presets with random skin / hair / height / extras (ServerStorage.PedestrianOutfits)
	local model, root, info = Outfits.build(folder, CFrame.lookAt(p, p + dir), Outfits.areaAt(p))
	table.insert(peds, { model = model, root = root, a = node, b = nextN, t = 0, speed = info.speed, waitT = 0, waiting = false, pause = 0 })
end

-- vehicles that matter for crossing the road
local function vehicles()
	local t = {}
	local tc = workspace:FindFirstChild("TrafficCars")
	if tc then for _, m in tc:GetChildren() do if m.PrimaryPart then table.insert(t, m.PrimaryPart) end end end
	for _, m in CollectionService:GetTagged("Car") do
		if m:IsDescendantOf(workspace) and m.PrimaryPart then table.insert(t, m.PrimaryPart) end
	end
	return t
end

local function canCross(info, waitT, cars)
	if info.kind == "light" then
		local stt = info.signal and info.signal:GetAttribute("State")
		return stt == "Red"
	end
	-- zebra: nobody coming fast; after a long wait just step out if nothing is very close
	for _, h in cars do
		local rel = flat(info.centre) - flat(h.Position)
		local d = rel.Magnitude
		if d < 12 and flat(h.AssemblyLinearVelocity).Magnitude > 1.5 then return false end
		if waitT < 8 and d < 45 and d > 0.1 and flat(h.AssemblyLinearVelocity):Dot(rel.Unit) > 3 then return false end
	end
	return true
end

local function chooseNext(ped)
	local opts = links[ped.b]
	local list = {}
	for _, n in opts do if n ~= ped.a then table.insert(list, n) end end
	if #list == 0 then return ped.a end -- dead end: turn back
	-- crossings are picked now and then, not every time
	local plain, cross = {}, {}
	for _, n in list do if crossing[ped.b .. ":" .. n] then table.insert(cross, n) else table.insert(plain, n) end end
	if #cross > 0 and (#plain == 0 or math.random() < 0.4) then return cross[math.random(1, #cross)] end
	return plain[math.random(1, #plain)]
end

local function levelFor(player)
	local server = workspace:GetAttribute("TrafficLevel") or "Medium"
	local pref = player:GetAttribute("TrafficPref") or "Medium"
	if not ORDER[server] then server = "Medium" end
	if not ORDER[pref] then pref = "Medium" end
	return ORDER[pref] < ORDER[server] and pref or server
end

-- spawn / remove
task.spawn(function()
	while not ready do task.wait(0.5) end
	while true do
		task.wait(0.4)
		local spots = {}
		for _, pl in Players:GetPlayers() do
			local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			if r then table.insert(spots, { pl = pl, pos = r.Position }) end
		end
		for k = #peds, 1, -1 do
			local near = false
			for _, s in spots do
				if (flat(s.pos) - flat(peds[k].root.Position)).Magnitude < DESPAWN then near = true break end
			end
			if not near or (workspace:GetAttribute("TrafficLevel") == "Off") then peds[k].model:Destroy(); table.remove(peds, k) end
		end
		for _, s in spots do
			local want = PER_PLAYER[levelFor(s.pl)] or 0
			local have = 0
			for _, p in peds do if (flat(p.root.Position) - flat(s.pos)).Magnitude < SPAWN_MAX + 30 then have += 1 end end
			if have < want and #peds < MAX_TOTAL then
				local cx, cz = math.floor(s.pos.X / 60), math.floor(s.pos.Z / 60)
				for _ = 1, 12 do
					local list = spawnCells[(cx + math.random(-4, 4)) .. "," .. (cz + math.random(-4, 4))]
					if list then
						local n = list[math.random(1, #list)]
						local d = (flat(nodes[n]) - flat(s.pos)).Magnitude
						if d > SPAWN_MIN and d < SPAWN_MAX and math.abs(nodes[n].Y - s.pos.Y) < 30 then spawnPed(n) break end
					end
				end
			end
		end
	end
end)

---------------------------------------------------------------- getting hit by a player's car
-- The person goes floppy (ball-socket joints) and is flung depending on how fast the car was going,
-- then fades away after a few seconds. A driving-test car that does this fails the test.
local hitEvent = game.ServerStorage:FindFirstChild("PedestrianHit") or Instance.new("BindableEvent")
hitEvent.Name = "PedestrianHit"
hitEvent.Parent = game.ServerStorage
local fallen = {}

local function ragdoll(ped, carVel)
	local m, root = ped.model, ped.root
	m:SetAttribute("Walk", 0)
	m:SetAttribute("Fallen", true)
	local torso = m:FindFirstChild("Torso")
	if torso then
		for _, mo in torso:GetChildren() do
			if mo:IsA("Motor6D") then
				local a0 = Instance.new("Attachment"); a0.CFrame = mo.C0; a0.Parent = mo.Part0
				local a1 = Instance.new("Attachment"); a1.CFrame = mo.C1; a1.Parent = mo.Part1
				local bs = Instance.new("BallSocketConstraint")
				bs.Attachment0, bs.Attachment1 = a0, a1
				bs.LimitsEnabled, bs.UpperAngle = true, 80
				bs.TwistLimitsEnabled, bs.TwistLowerAngle, bs.TwistUpperAngle = true, -30, 30
				bs.Parent = mo.Part0
				mo:Destroy()
			end
		end
	end
	local flat2 = flat(carVel)
	local sp = flat2.Magnitude
	local fling = flat2 * 1.15 + V(0, 3 + sp * 0.35, 0)
	local spin = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * (2 + sp * 0.25)
	local parts = {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(parts, p)
			p.Anchored = false
			p.Massless = (p == root)
			p.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.6, 0.1)
		end
	end
	for _, p in parts do
		pcall(function() p:SetNetworkOwner(nil) end)
		p.AssemblyLinearVelocity = fling
		p.AssemblyAngularVelocity = spin
	end
	-- start colliding (with the ground, cars...) once clear of the car that hit them
	task.delay(0.2, function()
		for _, p in parts do if p.Parent and p ~= root then p.CanCollide = true end end
	end)
	table.insert(fallen, { model = m, parts = parts, t = os.clock() })
end

checkHits = function(cars)
	if #cars == 0 then return end
	-- player cars only (AI cars stop for people)
	local playerCars = {}
	for _, m in CollectionService:GetTagged("Car") do
		if m:IsDescendantOf(workspace) and m.PrimaryPart and not m:GetAttribute("AITraffic") then table.insert(playerCars, m) end
	end
	-- (4 Dec) and players' bikes
	for _, m in CollectionService:GetTagged("Bike") do
		if m:IsDescendantOf(workspace) and m.PrimaryPart then table.insert(playerCars, m) end
	end
	if #playerCars == 0 then return end
	for k = #peds, 1, -1 do
		local ped = peds[k]
		local p = ped.root.Position
		for _, m in playerCars do
			if (m.PrimaryPart.Position - p).Magnitude < 20 then
				local cf, size = m:GetBoundingBox()
				local l = cf:PointToObjectSpace(p)
				if math.abs(l.X) < size.X / 2 + 0.7 and math.abs(l.Z) < size.Z / 2 + 0.7 and math.abs(l.Y) < size.Y / 2 + 3 then
					local vel = m.PrimaryPart.AssemblyLinearVelocity
					local sp = flat(vel).Magnitude
					if sp > 1.5 then
						table.remove(peds, k)
						ragdoll(ped, vel)
						hitEvent:Fire(m, sp)
					elseif not ped.bumpT or os.clock() > ped.bumpT then
						-- walked into a parked / stopped car: turn round
						ped.bumpT = os.clock() + 2
						ped.a, ped.b, ped.t, ped.nextN = ped.b, ped.a, 1 - math.min(ped.t, 1), nil
					end
					break
				end
			end
		end
	end
end

-- fallen people fade away after a few seconds
task.spawn(function()
	while true do
		task.wait(0.25)
		for k = #fallen, 1, -1 do
			local f = fallen[k]
			local age = os.clock() - f.t
			if age > 8 or not f.model.Parent then
				f.model:Destroy()
				table.remove(fallen, k)
			elseif age > 6.5 then
				for _, p in f.parts do if p.Name ~= "Root" then p.Transparency = math.min(1, (age - 6.5) / 1.5) end end
			end
		end
	end
end)

-- walking (20 times a second)
local acc = 0
local roots, cfs = {}, {}
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.05 then return end
	local step = acc
	acc = 0
	if #peds == 0 then table.clear(State.list) return end
	local cars = vehicles()
	table.clear(roots); table.clear(cfs); table.clear(State.list)
	for _, ped in peds do
		local a, b = nodes[ped.a], nodes[ped.b]
		local seg = flat(b - a)
		local len = math.max(0.1, seg.Magnitude)
		local moving = true
		if ped.t >= 1 then
			-- at a corner: pick where to go next
			if not ped.nextN then ped.nextN = chooseNext(ped) end
			local info = crossing[ped.b .. ":" .. ped.nextN]
			if info and not canCross(info, ped.waitT, cars) then
				ped.waitT += step
				moving = false
				if info.kind == "light" and ped.waitT > 40 then ped.nextN = nil; ped.waitT = 0 end -- give up, walk on
			else
				ped.a, ped.b, ped.t, ped.waitT = ped.b, ped.nextN, 0, 0
				ped.onCrossing = info ~= nil
				ped.nextN = nil
				a, b = nodes[ped.a], nodes[ped.b]
				seg = flat(b - a)
				len = math.max(0.1, seg.Magnitude)
			end
		end
		local speed = ped.onCrossing and ped.speed * 1.25 or ped.speed
		if moving then ped.t = math.min(1, ped.t + speed * step / len) end
		local pos = a:Lerp(b, ped.t) + V(0, HEIGHT, 0)
		local look = seg.Magnitude > 0.05 and seg.Unit or flat(ped.root.CFrame.LookVector)
		if not moving and ped.nextN then
			local f = flat(nodes[ped.nextN] - b)
			if f.Magnitude > 0.1 then look = f.Unit end -- face the road while waiting
		end
		table.insert(roots, ped.root)
		table.insert(cfs, CFrame.lookAt(pos, pos + look))
		local w = moving and speed or 0
		if ped.walk ~= w then ped.walk = w; ped.model:SetAttribute("Walk", w) end
		local onInfo = ped.onCrossing and ped.t < 1 and crossing[ped.a .. ":" .. ped.b]
		local waitInfo = (not moving) and ped.nextN and crossing[ped.b .. ":" .. ped.nextN]
		local ci = onInfo or waitInfo
		table.insert(State.list, {
			pos = pos - V(0, HEIGHT, 0), vel = moving and look * speed or Vector3.zero,
			crossing = onInfo and true or false, waiting = waitInfo and true or false, waitT = ped.waitT,
			kind = ci and ci.kind, centre = ci and ci.centre,
		})
	end
	workspace:BulkMoveTo(roots, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	checkHits(cars)
	-- debug counts (visible on the Pedestrians folder)
	local crossingNow, waitingNow = 0, 0
	for _, ped in peds do
		if ped.onCrossing and ped.t < 1 then crossingNow += 1 end
		if ped.waitT > 0 then waitingNow += 1 end
	end
	if folder:GetAttribute("OnCrossing") ~= crossingNow then folder:SetAttribute("OnCrossing", crossingNow) end
	if folder:GetAttribute("Waiting") ~= waitingNow then folder:SetAttribute("Waiting", waitingNow) end
end)
