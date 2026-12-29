-- CarServer: the server side of every car tagged "Car".
-- Handles who is driving, indicator / hazard lights, brake + reverse lights and the horn,
-- so that EVERY player sees and hears them (the driving itself runs in CarController).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local carEvent = ReplicatedStorage:WaitForChild("CarSystem"):WaitForChild("CarEvent")

-- Server-only signal other scripts (the driving test) listen to: Fire(car, player, kind, value)
-- kinds: "Stall", "Jolt", "Reset", "DriverChanged"
local carSignals = game.ServerStorage:FindFirstChild("CarSignals")
if not carSignals then
	carSignals = Instance.new("BindableEvent")
	carSignals.Name = "CarSignals"
	carSignals.Parent = game.ServerStorage
end

local BLINK_PERIOD = 0.7 -- seconds for one on+off flash (about 85 flashes a minute, like a real car)
local COLOURS = {
	IndicatorOff = Color3.fromRGB(110, 70, 20),
	IndicatorOn = Color3.fromRGB(255, 100, 0),
	TailOff = Color3.fromRGB(110, 0, 0),
	TailBrake = Color3.fromRGB(255, 30, 30),
	ReverseOff = Color3.fromRGB(170, 170, 170),
	ReverseOn = Color3.fromRGB(255, 255, 255),
}
local VALID_INDICATOR = { Off = true, Left = true, Right = true, Hazard = true }

local cars = {} -- [car Model] = state

-- Detailed (3D model) cars: each lamp part is an invisible holder; its "lens" children sit exactly on the
-- body's own light shapes and are what glows (MeshCarKit.lamps). level: 0 off, 1 dim (tail lights), 2 full.
local function glow(lens, level)
	if level <= 0 then
		lens.Material = Enum.Material[lens:GetAttribute("OffMat") or "SmoothPlastic"]
		lens.Color = lens:GetAttribute("OffColor") or lens.Color
		lens.Reflectance = lens:GetAttribute("Refl") or 0
	else
		lens.Material = Enum.Material.Neon
		lens.Color = (level == 1 and lens:GetAttribute("DimColor")) or lens:GetAttribute("OnColor") or lens.Color
		lens.Reflectance = 0
	end
	-- see-through glow copies (3D-model cars): hidden when off, faint when dim, solid when fully on
	if lens:GetAttribute("OffTrans") ~= nil then
		lens.Transparency = level <= 0 and lens:GetAttribute("OffTrans") or (level == 1 and lens:GetAttribute("DimTrans") or lens:GetAttribute("OnTrans"))
	end
	for _, l in lens:GetChildren() do
		if l:IsA("Light") then l.Enabled = (l.Name == "Beam") and level >= 2 or (l.Name ~= "Beam" and level > 0) end
	end
end
-- level for one lens, from its Role and the car's state
local function lensLevel(role, on, state)
	if role == "Lamp" then return on and 2 or 0 end
	-- (brakeFlash: hard braking flashes the brake lights, like an emergency-stop signal)
	local braking = state.brake and state.brakeFlash ~= false
	if role == "Tail" then return braking and 2 or (state.lights and 1 or 0) end
	if role == "Brake" then return braking and 2 or 0 end
	if role == "Reflector" or role == "Plate" then return state.lights and 1 or 0 end
	if role == "Low" then return state.lights and 2 or 0 end
	if role == "High" then return state.main and 2 or 0 end
	if role == "DRL" then return (state.engine or state.lights) and 2 or 0 end
	-- whole smooth headlight piece (3D-model cars): soft glow with the engine running, bright with the lights on
	if role == "HeadMesh" then return state.lights and 2 or (state.engine and 1 or 0) end
	-- (indicators: indLevel 1 while a bulb warms up / fades out, so the blink is soft rather than a hard switch)
	return on and (state.indLevel or 2) or 0
end
local function setLamp(part, on, onColour, offColour, state)
	local hasLens = false
	for _, c in part:GetChildren() do
		local role = c:IsA("BasePart") and c:GetAttribute("Role")
		if role then
			hasLens = true
			glow(c, lensLevel(role, on, state or {}))
		end
	end
	if hasLens or part:GetAttribute("HideAlways") then
		part.Transparency = 1
		return
	end
	part.Color = on and onColour or offColour
	part.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
	-- (older detailed cars) the glow only shows while the lamp is on
	if part:GetAttribute("HideWhenOff") then part.Transparency = on and 0.15 or 1 end
end

-- headlights: "Off", "On" (dipped) or "Main" (main beam). Daytime running lights glow while the engine runs.
local function applyHeadlights(car, state)
	local lights = car:FindFirstChild("Lights")
	if not lights then return end
	state.engine = car:GetAttribute("EngineOn") == true
	for _, p in lights:GetChildren() do
		if p.Name:match("^Headlight_") then
			for _, c in p:GetChildren() do
				local role = c:IsA("BasePart") and c:GetAttribute("Role")
				if role then glow(c, lensLevel(role, state.lights, state)) end
			end
		end
	end
end

local function applyIndicators(car, state, flashOn, level)
	local left = state.indicator == "Left" or state.indicator == "Hazard"
	local right = state.indicator == "Right" or state.indicator == "Hazard"
	local lights = car:FindFirstChild("Lights")
	if not lights then return end -- car is being removed (e.g. a finished test car)
	state.indLevel = level
	for _, p in lights:GetChildren() do
		if p.Name:match("^Indicator_") then
			local isLeft = p.Name:match("Left$") ~= nil
			setLamp(p, flashOn and ((isLeft and left) or (not isLeft and right)), COLOURS.IndicatorOn, COLOURS.IndicatorOff, state)
		end
	end
	state.indLevel = nil
	-- the driver's dashboard arrow and the tick-tock relay follow this (every kind of car, lamp parts or lenses)
	local lit = flashOn and state.indicator ~= "Off"
	if car:GetAttribute("IndFlash") ~= lit then car:SetAttribute("IndFlash", lit) end
end

local function applyBrakeReverse(car, state)
	local lights = car:FindFirstChild("Lights")
	if not lights then return end
	for _, p in lights:GetChildren() do
		if p.Name:match("^TailLight_") then
			setLamp(p, state.brake, COLOURS.TailBrake, COLOURS.TailOff, state)
		elseif p.Name:match("^ReverseLight_") then
			setLamp(p, state.reverse, COLOURS.ReverseOn, COLOURS.ReverseOff, state)
		end
	end
	-- the high centre brake light (in the body: on with the brake only, never with the tail lights)
	local body = car:FindFirstChild("Body")
	local b3 = body and body:FindFirstChild("BrakeLight3")
	if b3 then
		if b3:GetAttribute("OffColor") == nil then b3:SetAttribute("OffColor", b3.Color); b3:SetAttribute("OffMat", b3.Material.Name) end
		local on = state.brake and state.brakeFlash ~= false
		b3.Material = on and Enum.Material.Neon or Enum.Material[b3:GetAttribute("OffMat")]
		b3.Color = on and Color3.fromRGB(255, 26, 22) or b3:GetAttribute("OffColor")
	end
end

-- Hold a parked car still and straighten its wheels.
-- (Tiny random numbers make sure the change is really sent to players' computers.)
local function parkCar(car)
	for _, d in car:GetDescendants() do
		if d:IsA("HingeConstraint") then
			if d.ActuatorType == Enum.ActuatorType.Motor then
				d.AngularVelocity = 0
				d.MotorMaxTorque = 2500 + math.random()
			end
		elseif d:IsA("Attachment") and d.Name:match("^Wheel_Front.*_StrutAttachment$") then
			d.Orientation = Vector3.new(0, (math.random() - 0.5) * 0.01, 90) -- straighten the steering
		end
	end
end

local function setupCar(car)
	if cars[car] then return end
	local seat = car:WaitForChild("DriverSeat")
	local chassis = car:WaitForChild("Chassis")
	car:WaitForChild("Lights")
	local horn = chassis:FindFirstChild("Horn")
	-- (round 49, creator: no licence / AUTOMATIC / MANUAL pop-ups over cars any more)
	local oldLabel = chassis:FindFirstChild("Label")
	if oldLabel and oldLabel:IsA("BillboardGui") then oldLabel:Destroy() end
	local label = nil

	local state = { indicator = "Off", brake = false, reverse = false, driver = nil, lights = false, main = false, engine = false }
	cars[car] = state
	-- remember where this car lives, so it can be sent back there
	if car:GetAttribute("HomeCFrame") == nil then car:SetAttribute("HomeCFrame", car:GetPivot()) end
	car:SetAttribute("Headlights", "Off")
	applyIndicators(car, state, false)
	applyBrakeReverse(car, state)
	applyHeadlights(car, state)
	car:GetAttributeChangedSignal("EngineOn"):Connect(function() applyHeadlights(car, state) end)
	-- (4 Dec) a new headlight colour from the garage shows straight away
	car:GetAttributeChangedSignal("Looks"):Connect(function() applyHeadlights(car, state) end)

	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local humanoid = seat.Occupant
		local player = humanoid and Players:GetPlayerFromCharacter(humanoid.Parent)
		state.driver = player
		car:SetAttribute("Driver", player and player.Name or "")
		-- a fresh driver starts with the engine off, no seatbelt and the handbrake on
		car:SetAttribute("EngineOn", false)
		car:SetAttribute("Seatbelt", false)
		car:SetAttribute("Handbrake", true)
		car:SetAttribute("Indicator", "Off")
		carSignals:Fire(car, player, "DriverChanged")
		if label then label.Enabled = humanoid == nil end
		if player then
			pcall(function() chassis:SetNetworkOwner(player) end)
		else
			state.indicator, state.brake, state.reverse = "Off", false, false
			state.lights, state.main = false, false
			car:SetAttribute("Headlights", "Off")
			if horn then horn:Stop() end
			applyIndicators(car, state, false)
			applyBrakeReverse(car, state)
			applyHeadlights(car, state)
			parkCar(car)
			pcall(function() chassis:SetNetworkOwnershipAuto() end)
		end
	end)
end

for _, car in CollectionService:GetTagged("Car") do
	task.spawn(setupCar, car)
end
CollectionService:GetInstanceAddedSignal("Car"):Connect(setupCar)
CollectionService:GetInstanceRemovedSignal("Car"):Connect(function(car) cars[car] = nil end)

---------------------------------------------------------------- resetting stuck / flipped cars
local CHASSIS_ABOVE_ROAD = 1.85 -- chassis height above the road surface when the car is standing on its wheels
local lastReset = {} -- [car] = os.clock() of the last reset

local function tell(player, text)
	if player then carEvent:FireClient(player, "Message", text) end
end

-- is this a road part a car can be put down on?
local function isRoadSurface(p)
	if not p:IsA("Part") or not p.CanCollide then return false end
	if p.Material ~= Enum.Material.Asphalt and p.Name ~= "Surface" then return false end
	if p.Shape == Enum.PartType.Cylinder then return p.Size.Y >= 12 end
	return math.min(p.Size.X, p.Size.Z) >= 6 and p.CFrame.UpVector.Y > 0.95
end

-- nothing else (buildings, parked cars, lamp posts...) in the space a car needs?
local probe = Instance.new("Part")
probe.Anchored = true; probe.CanCollide = false; probe.CanTouch = false; probe.Transparency = 1
probe.Size = Vector3.new(7, 5, 14)
local function spaceFree(cf, car)
	probe.CFrame = cf
	probe.Parent = workspace
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { car, workspace:FindFirstChild("Baseplate"), probe }
	local hits = workspace:GetPartsInPart(probe, params)
	probe.Parent = nil
	for _, h in hits do
		-- road surfaces, pavements and kerbs are fine; anything else solid (barriers, signs, islands, buildings, cars) is not
		local flatRoad = h:IsDescendantOf(workspace.Roads) and (isRoadSurface(h) or h.Name:match("^Pavement") or h.Name:match("^Kerb"))
		if h.CanCollide and not flatRoad then return false end
	end
	return true
end

-- best place on the nearest road: on the left-hand lane, facing the way the car was pointing
local function nearestRoadSpot(car)
	local chassis = car.PrimaryPart
	local pos = chassis.Position
	local look = chassis.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.1 then flatLook = Vector3.new(0, 0, -1) end
	flatLook = flatLook.Unit
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Roads }
	for _, radius in { 40, 120, 300, 800 } do
		local options = {}
		for _, p in workspace:GetPartBoundsInRadius(pos, radius, params) do
			if isRoadSurface(p) then
				local cf, top, heading
				if p.Shape == Enum.PartType.Cylinder then
					-- turning circle: stay inside the disc, keep the car's heading
					local r = p.Size.Y / 2 - 5
					local off = Vector3.new(pos.X - p.Position.X, 0, pos.Z - p.Position.Z)
					if off.Magnitude > r then off = off.Unit * r end
					top = Vector3.new(p.Position.X, p.Position.Y + p.Size.X / 2, p.Position.Z) + off
					heading = flatLook
				else
					local l = p.CFrame:PointToObjectSpace(pos)
					local hx, hz = p.Size.X / 2, p.Size.Z / 2
					local roadLook = Vector3.new(p.CFrame.LookVector.X, 0, p.CFrame.LookVector.Z).Unit
					local sgn = (roadLook:Dot(flatLook) >= 0) and 1 or -1
					heading = roadLook * sgn
					local x = math.clamp(l.X, -math.max(0, hx - 4), math.max(0, hx - 4))
					if not p.Name:match("^Ring") and p.Size.X >= 20 and p.Size.Z > p.Size.X * 0.25 then
						-- drive on the left: left of LookVector is local -X
						local lane = p.Size.X > 50 and p.Size.X / 4 or math.min(p.Size.X / 4, 7)
						x = -sgn * lane
					end
					local z = math.clamp(l.Z, -math.max(0, hz - 2), math.max(0, hz - 2))
					top = p.CFrame:PointToWorldSpace(Vector3.new(x, p.Size.Y / 2, z))
				end
				local dist = (top - pos).Magnitude
				table.insert(options, { top = top, heading = heading, dist = dist })
			end
		end
		table.sort(options, function(a, b) return a.dist < b.dist end)
		for i = 1, math.min(#options, 12) do
			local o = options[i]
			-- try the spot itself, then a little further along the road either way
			for _, shift in { 0, 12, -12, 24, -24 } do
				local at = o.top + o.heading * shift
				local base = CFrame.lookAt(at, at + o.heading)
				-- make sure there is still road under the car at the shifted spot
				local ray = workspace:Raycast(at + Vector3.new(0, 4, 0), Vector3.new(0, -8, 0), (function()
					local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { workspace.Roads }; return rp
				end)())
				if ray and isRoadSurface(ray.Instance) then
					local ground = Vector3.new(at.X, ray.Position.Y, at.Z)
					local cf = CFrame.lookAt(ground, ground + o.heading)
					if spaceFree(cf + Vector3.new(0, 3, 0), car) then
						return cf + Vector3.new(0, CHASSIS_ABOVE_ROAD + 0.4, 0)
					end
				end
			end
		end
	end
	return nil
end

-- the nearest spot on the AI lane map (covers every road, including the mountain roads and villages, which are
-- terrain and not road parts). On the left lane, facing the way that lane goes.
local RG
local function laneSpot(car)
	if not RG then
		local ok, m = pcall(require, ReplicatedStorage:WaitForChild("Traffic"):WaitForChild("RoadGraph"))
		if not ok then return nil end
		RG = m
	end
	local chassis = car.PrimaryPart
	local pos = chassis.Position
	local look = chassis.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, -1)
	local POS, NXT, KIND = RG.pos, RG.nxt, RG.kind or {}
	local cands = {}
	for i = 1, RG.count do
		local q = POS[i]
		local dx, dz = q.X - pos.X, q.Z - pos.Z
		local d2 = dx * dx + dz * dz
		if d2 < 1000000 and NXT[i] and #NXT[i] > 0 and KIND[i] == nil then
			-- (height counts too, so a road on the switchback above or below isn't picked)
			table.insert(cands, { i = i, d = math.sqrt(d2) + math.abs(q.Y - pos.Y) * 1.5 })
		end
	end
	table.sort(cands, function(a, b) return a.d < b.d end)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { car }
	for _, p in Players:GetPlayers() do if p.Character then table.insert(ignore, p.Character) end end
	rp.FilterDescendantsInstances = ignore
	local best, bestScore
	for n = 1, math.min(#cands, 40) do
		local i = cands[n].i
		local j = NXT[i][1]
		local k, hops = j, 0
		while k and hops < 4 and (Vector3.new(POS[k].X - POS[i].X, 0, POS[k].Z - POS[i].Z)).Magnitude < 0.5 do
			k = NXT[k] and NXT[k][1]; hops += 1
		end
		if k then
			local dir = Vector3.new(POS[k].X - POS[i].X, 0, POS[k].Z - POS[i].Z)
			if dir.Magnitude > 0.1 then
				dir = dir.Unit
				-- prefer the lane going the way the car points (so you don't end up facing back where you came from)
				local score = cands[n].d + (1 - dir:Dot(flat)) * 10
				if not bestScore or score < bestScore then
					local at = POS[i]
					local ray = workspace:Raycast(at + Vector3.new(0, 6, 0), Vector3.new(0, -14, 0), rp)
					if ray then
						local ground = ray.Position
						local cf = CFrame.lookAt(ground, ground + dir)
						if spaceFree(cf + Vector3.new(0, 3, 0), car) then
							best, bestScore = cf + Vector3.new(0, CHASSIS_ABOVE_ROAD + 0.4, 0), score
						end
					end
				end
			end
		end
	end
	return best
end

-- (3 Dec, creator's friend: "cannot respawn her car at rustvale, it puts her on the highway") Rustvale's streets,
-- the forest tracks and other dirt roads are terrain with no lanes and no road parts, so the two searches above only
-- ever found the highway. The minimap's road copies (ReplicatedStorage.MiniMapRoads) do cover them: find the nearest
-- piece, then put the car on the real ground there.
local mapCells -- [cellKey] = { pieces }
local MAP_CELL = 64
local function buildMapCells()
	mapCells = {}
	local roads = ReplicatedStorage:FindFirstChild("MiniMapRoads")
	if not roads then return end
	for _, p in roads:GetDescendants() do
		if p:IsA("BasePart") and math.max(p.Size.X, p.Size.Z) >= 4 then
			local r = math.max(p.Size.X, p.Size.Z) / 2
			for cx = math.floor((p.Position.X - r) / MAP_CELL), math.floor((p.Position.X + r) / MAP_CELL) do
				for cz = math.floor((p.Position.Z - r) / MAP_CELL), math.floor((p.Position.Z + r) / MAP_CELL) do
					local k = cx .. "," .. cz
					mapCells[k] = mapCells[k] or {}
					table.insert(mapCells[k], p)
				end
			end
		end
	end
end
local function mapRoadSpot(car)
	if not mapCells then buildMapCells() end
	local chassis = car.PrimaryPart
	local pos = chassis.Position
	local look = chassis.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, -1)
	local options, seen = {}, {}
	local R = 4 -- cells each way (about 250 studs)
	local ccx, ccz = math.floor(pos.X / MAP_CELL), math.floor(pos.Z / MAP_CELL)
	for cx = ccx - R, ccx + R do
		for cz = ccz - R, ccz + R do
			for _, p in mapCells[cx .. "," .. cz] or {} do
				if not seen[p] then
					seen[p] = true
					local top, heading
					if p:IsA("Part") and p.Shape == Enum.PartType.Cylinder then
						local r = math.min(p.Size.Y, p.Size.Z) / 2 - 4
						local off = Vector3.new(pos.X - p.Position.X, 0, pos.Z - p.Position.Z)
						if off.Magnitude > math.max(r, 0) then off = off.Magnitude > 0 and off.Unit * math.max(r, 0) or off end
						top = Vector3.new(p.Position.X, p.Position.Y, p.Position.Z) + off
						heading = flat
					else
						local l = p.CFrame:PointToObjectSpace(pos)
						local hx, hz = p.Size.X / 2, p.Size.Z / 2
						top = p.CFrame:PointToWorldSpace(Vector3.new(math.clamp(l.X, -math.max(0, hx - 3), math.max(0, hx - 3)), p.Size.Y / 2, math.clamp(l.Z, -math.max(0, hz - 3), math.max(0, hz - 3))))
						local axis = (p.Size.Z >= p.Size.X) and p.CFrame.LookVector or p.CFrame.RightVector
						axis = Vector3.new(axis.X, 0, axis.Z)
						heading = axis.Magnitude > 0.1 and axis.Unit * ((axis.Unit:Dot(flat) >= 0) and 1 or -1) or flat
					end
					local d = Vector3.new(top.X - pos.X, 0, top.Z - pos.Z).Magnitude + math.abs(top.Y - pos.Y) * 1.5
					table.insert(options, { top = top, heading = heading, d = d })
				 end
			end
		end
	end
	table.sort(options, function(a, b) return a.d < b.d end)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { car }
	for _, pl in Players:GetPlayers() do if pl.Character then table.insert(ignore, pl.Character) end end
	rp.FilterDescendantsInstances = ignore
	rp.IgnoreWater = false
	for n = 1, math.min(#options, 30) do
		local o = options[n]
		for _, shift in { 0, 10, -10 } do
			local at = o.top + o.heading * shift
			local ray = workspace:Raycast(at + Vector3.new(0, 8, 0), Vector3.new(0, -18, 0), rp)
			if ray and ray.Material ~= Enum.Material.Water then
				local ground = ray.Position
				local cf = CFrame.lookAt(ground, ground + o.heading)
				if spaceFree(cf + Vector3.new(0, 3, 0), car) then
					return cf + Vector3.new(0, CHASSIS_ABOVE_ROAD + 0.4, 0)
				end
			end
		end
	end
	return nil
end

local function freezeParts(car)
	for _, p in car:GetDescendants() do
		if p:IsA("BasePart") then
			p.AssemblyLinearVelocity = Vector3.zero
			p.AssemblyAngularVelocity = Vector3.zero
		end
	end
end

-- move the whole car (and whoever is sitting in it) to cf, standing still
local function placeCar(car, cf)
	local chassis = car.PrimaryPart
	local seat = car:FindFirstChild("DriverSeat")
	pcall(function() chassis:SetNetworkOwner(nil) end) -- the server takes control for a moment
	freezeParts(car)
	car:PivotTo(cf)
	freezeParts(car)
	parkCar(car)
	task.wait(0.2)
	freezeParts(car)
	local humanoid = seat and seat.Occupant
	local driver = humanoid and Players:GetPlayerFromCharacter(humanoid.Parent)
	if driver then
		pcall(function() chassis:SetNetworkOwner(driver) end)
	else
		pcall(function() chassis:SetNetworkOwnershipAuto() end)
	end
end

-- kind = "Road" (nearest road) or "CarPark" (where the car started)
local function resetCar(car, kind, player)
	local chassis = car.PrimaryPart
	if not chassis then return false end
	if chassis.Anchored then
		tell(player, "Can't reset right now (the car is in the car wash)")
		return false
	end
	if lastReset[car] and os.clock() - lastReset[car] < 4 then
		tell(player, "Wait a moment before resetting again")
		return false
	end
	lastReset[car] = os.clock()
	local target
	if kind == "Road" then
		-- (creator 2026-11-14: a reset in the mountains sent a player back to the car park, because the mountain
		-- roads are terrain. Now the lane map is checked too, and the closer of the two spots wins.)
		local here = chassis.Position
		-- the closest of: a road part, the AI lane map, a dirt / terrain road from the map (3 Dec: Rustvale)
		-- (height counts extra, so a road on a different level - like the highway below Rustvale - loses)
		local function score(cf)
			local d = cf.Position - here
			return Vector3.new(d.X, 0, d.Z).Magnitude + math.abs(d.Y) * 1.5
		end
		for _, cf in { nearestRoadSpot(car), laneSpot(car), mapRoadSpot(car) } do
			if cf and (not target or score(cf) < score(target)) then target = cf end
		end
		if not target then
			tell(player, "No free road spot nearby - sending you to the car park")
			kind = "CarPark"
		end
	end
	if kind == "CarPark" then
		target = car:GetAttribute("HomeCFrame")
		if not target then return false end
		if not spaceFree(target + Vector3.new(0, 1, 0), car) then
			-- someone is parked in our spot: use the closest free road spot next to it instead
			local saved = chassis.CFrame
			car:PivotTo(target) -- (only to search from there)
			local alt = nearestRoadSpot(car)
			car:PivotTo(saved)
			target = alt or (target + Vector3.new(0, 6, 0))
		end
		target = target + Vector3.new(0, 0.4, 0)
	end
	placeCar(car, target)
	tell(player, kind == "Road" and "Car put back on the road" or "Car returned to the car park")
	return true
end

-- Cars that fall off the map, or are left upside down / abandoned, go home by themselves
task.spawn(function()
	local flippedSince, awaySince = {}, {}
	while true do
		task.wait(0.5)
		for car, state in cars do
			local chassis = car.Parent and car.PrimaryPart
			local home = car:GetAttribute("HomeCFrame")
			if chassis and home and not chassis.Anchored then
				local now = os.clock()
				local occupied = state.driver ~= nil
				if chassis.Position.Y < -40 then
					-- fell off the edge of the world (before Roblox deletes it): back onto the nearest road
					lastReset[car] = nil
					resetCar(car, "Road", state.driver)
				elseif not occupied then
					-- upside down or on its side with nobody in it for 15 s
					if chassis.CFrame.UpVector.Y < 0.4 then
						flippedSince[car] = flippedSince[car] or now
						if now - flippedSince[car] > 15 then
							flippedSince[car] = nil; lastReset[car] = nil
							resetCar(car, "CarPark")
						end
					else
						flippedSince[car] = nil
					end
					-- left somewhere far from the car park with nobody in it for 5 minutes
					if (chassis.Position - home.Position).Magnitude > 60 then
						awaySince[car] = awaySince[car] or now
						if now - awaySince[car] > 300 then
							awaySince[car] = nil; lastReset[car] = nil
							resetCar(car, "CarPark")
						end
					else
						awaySince[car] = nil
					end
				else
					flippedSince[car], awaySince[car] = nil, nil
				end
			end
		end
	end
end)

-- Messages from the driver's computer
carEvent.OnServerEvent:Connect(function(player, car, action, value)
	local state = typeof(car) == "Instance" and cars[car]
	if not state or state.driver ~= player then return end -- only the driver can control the car

	if action == "Indicator" and VALID_INDICATOR[value] then
		state.indicator = value
		car:SetAttribute("Indicator", value)
		applyIndicators(car, state, value ~= "Off" and (os.clock() % BLINK_PERIOD) < BLINK_PERIOD / 2)
	elseif action == "Horn" then
		local horn = car.Chassis:FindFirstChild("Horn")
		if horn then
			if value == true then
				horn:Play()
				local ev = game.ServerStorage:FindFirstChild("HornPressed")
				if ev then ev:Fire(player) end
			else horn:Stop() end
		end
	elseif action == "Lights" and typeof(value) == "table" then
		state.brake = value.brake == true
		state.reverse = value.reverse == true
		state.hard = value.hard == true and state.brake
		if not state.hard then state.brakeFlash = nil end
		applyBrakeReverse(car, state)
	elseif action == "Headlights" and (value == "Off" or value == "On" or value == "Main") then
		state.lights = value ~= "Off"
		state.main = value == "Main"
		car:SetAttribute("Headlights", value)
		applyHeadlights(car, state)
		applyBrakeReverse(car, state) -- tail lights glow with the headlights
	elseif action == "Reset" and (value == "Road" or value == "CarPark") then
		if car:GetAttribute("InTest") then
			carSignals:Fire(car, player, "Reset", value) -- the driving test decides what happens
			return
		end
		task.spawn(resetCar, car, value, player)
	elseif action == "State" and typeof(value) == "table" then
		car:SetAttribute("EngineOn", value.engine == true)
		car:SetAttribute("Seatbelt", value.belt == true)
		car:SetAttribute("Handbrake", value.handbrake == true)
		if typeof(value.gear) == "string" and #value.gear <= 2 then car:SetAttribute("Gear", value.gear) end
	elseif action == "Pose" and typeof(value) == "table" then
		-- steering wheel, pedals and the driver's arms/legs, so every player sees them move (CarCabin)
		local function num(v, lo, hi) return typeof(v) == "number" and v == v and math.clamp(v, lo, hi) or 0 end
		car:SetAttribute("Steer", num(value.steer, -1, 1))
		car:SetAttribute("Gas", num(value.gas, 0, 1))
		car:SetAttribute("Brake", num(value.brake, 0, 1))
		car:SetAttribute("Clutch", num(value.clutch, 0, 1))
		car:SetAttribute("RPM", math.floor(num(value.rpm, 0, 12000)))
	elseif action == "Event" and (value == "Stall" or value == "Jolt") then
		carSignals:Fire(car, player, value)
	end
end)

-- Flash indicators / hazards. Soft, like a real bulb: a quick warm-up step, full, a short fade, off.
-- Hard braking flashes the brake lights about 4 times a second.
local lastStage = nil
local lastHard = nil
local function stageAt(t)
	local p = t % BLINK_PERIOD
	if p < 0.05 then return 1 end
	if p < BLINK_PERIOD / 2 - 0.06 then return 2 end
	if p < BLINK_PERIOD / 2 then return 3 end
	return 0
end
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	local stage = stageAt(now)
	if stage ~= lastStage then
		lastStage = stage
		local on = stage ~= 0
		local level = (stage == 2) and 2 or 1
		for car, state in cars do
			if state.indicator ~= "Off" then
				applyIndicators(car, state, on, level)
			end
		end
	end
	local hardOn = (now % 0.26) < 0.13
	if hardOn ~= lastHard then
		lastHard = hardOn
		for car, state in cars do
			if state.hard and state.brake then
				state.brakeFlash = hardOn
				applyBrakeReverse(car, state)
			end
		end
	end
end)
