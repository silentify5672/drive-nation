-- PlaygroundServer (24 Nov 2026): makes the playground equipment work (built by ServerStorage.DevTools.PlaygroundKit).
--   Swings (PG_SwingSeat): real swings on a hinge. Whoever sits on one gets its physics (so it's smooth for them);
--     PlaygroundClient pumps it higher. When it's empty a gentle brake stops it.
--   Roundabout (PG_Roundabout): "Spin it!" prompt speeds it up (anyone can push, up to a limit), it slows by itself.
--   See-saw (PG_SeeSaw) and spring riders (PG_SpringRider): rock while someone sits on them.
--   Every seat also has a small "Sit" prompt (easier on phones than walking into it).
-- The slide and the trampoline are done in PlaygroundClient (your own character moves on your own screen).
local CS = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local function sitPrompt(seat, text, parentTo)
	if seat:FindFirstChild("SitPrompt", true) then return end
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "SitPrompt"
	pr.ActionText = text
	pr.ObjectText = ""
	pr.MaxActivationDistance = 6
	pr.RequiresLineOfSight = false
	pr.HoldDuration = 0
	pr.Parent = parentTo or seat
	pr.Triggered:Connect(function(player)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and not seat.Occupant and not hum.SeatPart then seat:Sit(hum) end
	end)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function() pr.Enabled = seat.Occupant == nil end)
end

---------------------------------------------------------------- swings
local function setupSwing(seat)
	local hinge = seat:FindFirstChildOfClass("HingeConstraint")
	if not hinge then return end
	sitPrompt(seat, seat.Name == "NestSeat" and "Sit in the nest" or "Swing")
	local function update()
		local hum = seat.Occupant
		local player = hum and Players:GetPlayerFromCharacter(hum.Parent)
		if player then
			hinge.ActuatorType = Enum.ActuatorType.None
			pcall(function() seat:SetNetworkOwner(player) end)
		else
			pcall(function() seat:SetNetworkOwner(nil) end)
			hinge.ActuatorType = Enum.ActuatorType.Motor
			hinge.AngularVelocity = 0
			-- a gentle brake, so an empty swing slows down and stops (scaled to the swing's weight)
			hinge.MotorMaxTorque = math.max(2500, seat.AssemblyMass * 250)
		end
	end
	seat:GetPropertyChangedSignal("Occupant"):Connect(update)
	update()
end

---------------------------------------------------------------- roundabouts
local spinners = {}
local function setupRoundabout(disc)
	local hinge = disc:FindFirstChildOfClass("HingeConstraint")
	local hub = disc.Parent and disc.Parent:FindFirstChild("Hub")
	local pr = hub and hub:FindFirstChild("SpinPrompt")
	if not hinge or not pr then return end
	pcall(function() disc:SetNetworkOwner(nil) end)
	local s = { disc = disc, hinge = hinge, speed = 0, dir = 1 }
	spinners[disc] = s
	pr.Triggered:Connect(function()
		s.speed = math.min(s.speed + 1.2, 3.6)
	end)
end

---------------------------------------------------------------- see-saws and spring riders (anchored, moved here)
local rockers = {}
local function setupRocker(model, kind)
	local prim = model.PrimaryPart
	local at = prim and prim:GetAttribute("PivotAt")
	if not at then return end
	local pivot = CFrame.new(at) * prim.CFrame.Rotation
	local r = { model = model, kind = kind, pivot = pivot, rel = pivot:Inverse() * model:GetPivot(), seats = {}, t = 0, angle = 0 }
	for _, d in model:GetDescendants() do
		if d:IsA("Seat") then
			table.insert(r.seats, d)
			sitPrompt(d, kind == "SeeSaw" and "Sit" or "Ride")
		end
	end
	rockers[model] = r
end

local function watch(tag, fn)
	for _, x in CS:GetTagged(tag) do task.spawn(fn, x) end
	CS:GetInstanceAddedSignal(tag):Connect(fn)
end
watch("PG_SwingSeat", setupSwing)
watch("PG_Roundabout", setupRoundabout)
watch("PG_SeeSaw", function(m) setupRocker(m, "SeeSaw") end)
watch("PG_SpringRider", function(m) setupRocker(m, "Spring") end)

---------------------------------------------------------------- (25 Nov) sandcastles and the water fountain
local function setupSandpit(sand)
	local pr = sand:FindFirstChild("CastlePrompt")
	if not pr then return end
	local castles = {}
	local last = {}
	pr.Triggered:Connect(function(player)
		if last[player] and os.clock() - last[player] < 3 then return end
		last[player] = os.clock()
		for i = #castles, 1, -1 do if not castles[i].Parent then table.remove(castles, i) end end
		if #castles >= 6 then castles[1]:Destroy() table.remove(castles, 1) end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then return end
		-- in front of the player, kept inside the sandpit
		local l = sand.CFrame:PointToObjectSpace(root.Position + root.CFrame.LookVector * 3)
		local hx, hz = sand.Size.X / 2 - 2, sand.Size.Z / 2 - 2
		local at = sand.CFrame * CFrame.new(math.clamp(l.X, -hx, hx), sand.Size.Y / 2, math.clamp(l.Z, -hz, hz))
		local m = Instance.new("Model")
		m.Name = "SandCastle"
		local sandCol = sand.Color
		local function part(size, cf, shape)
			local p = Instance.new("Part")
			p.Anchored = true p.CanCollide = false p.Size = size p.CFrame = at * cf
			p.Material = Enum.Material.Sand p.Color = sandCol
			if shape then p.Shape = shape end
			p.Parent = m
		end
		local s = 0.8 + math.random() * 0.5
		part(Vector3.new(2.4, 1.4, 2.4) * s, CFrame.new(0, 0.7 * s, 0))
		for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			part(Vector3.new(0.8, 2.2, 0.8) * s, CFrame.new(c[1] * 1.2 * s, 1.1 * s, c[2] * 1.2 * s))
		end
		part(Vector3.new(1.2, 1.2, 1.2) * s, CFrame.new(0, 1.9 * s, 0))
		local flag = Instance.new("Part")
		flag.Anchored = true flag.CanCollide = false flag.Size = Vector3.new(0.05, 0.5, 0.7)
		flag.CFrame = at * CFrame.new(0, 2.9 * s, 0.35) flag.Color = BrickColor.random().Color flag.Parent = m
		m.Parent = sand.Parent
		table.insert(castles, m)
		task.delay(90, function() if m.Parent then m:Destroy() end end)
	end)
end
local function setupFountain(bowl)
	local pr = bowl:FindFirstChild("DrinkPrompt")
	local pe = bowl:FindFirstChildOfClass("ParticleEmitter")
	if not pr or not pe then return end
	local busy = false
	pr.Triggered:Connect(function()
		if busy then return end
		busy = true
		pe.Enabled = true
		task.delay(1.5, function() pe.Enabled = false busy = false end)
	end)
end
watch("PG_Sandpit", setupSandpit)
watch("PG_Fountain", setupFountain)

RunService.Heartbeat:Connect(function(dt)
	for disc, s in spinners do
		if not disc.Parent then spinners[disc] = nil continue end
		if s.speed > 0 then
			s.speed = math.max(0, s.speed - 0.35 * dt)
		end
		s.hinge.AngularVelocity = s.speed
		s.hinge.MotorMaxTorque = s.speed > 0.05 and 200000 or 20000 -- (when stopped it holds still)
	end
	for model, r in rockers do
		if not model.Parent then rockers[model] = nil continue end
		local busy = false
		for _, seat in r.seats do if seat.Occupant then busy = true end end
		local target
		if busy then
			r.t += dt
			if r.kind == "SeeSaw" then
				target = math.rad(model.PrimaryPart:GetAttribute("MaxDeg") or 13) * math.sin(r.t * math.pi * 2 / 2.4)
			else
				target = math.rad(9) * math.sin(r.t * math.pi * 2 / 1.1)
			end
		else
			r.t = 0
			target = r.kind == "SeeSaw" and math.rad(-9) or 0 -- an empty see-saw rests on one end
		end
		local new = busy and target or (r.angle + (target - r.angle) * math.min(1, dt * 3))
		if math.abs(new - r.angle) > 0.0005 then
			r.angle = new
			local rot = r.kind == "SeeSaw" and CFrame.Angles(0, 0, new) or CFrame.Angles(new, 0, new * 0.4)
			r.model:PivotTo(r.pivot * rot * r.rel)
		end
	end
end)
