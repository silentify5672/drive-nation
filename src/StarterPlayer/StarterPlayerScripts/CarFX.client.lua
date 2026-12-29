-- CarFX (4 Dec 2026, creator: garage mods "tyre smoke colour" and "exhaust pops"). Drawn on every screen, for every
-- player car near the camera:
--   * tyre smoke while a car slides sideways, does a handbrake turn or spins its wheels (burnout). Light grey for
--     everyone; the garage's Tyre smoke mod (car attribute SmokeColor) colours it.
--   * exhaust pops when the driver lifts off the gas at high revs (garage Exhaust mod, car attribute Exhaust:
--     1 = pops, 2 = pops + flames).
-- Everything is made on this screen only (nothing is sent to the server), and the emitters stay switched off:
-- puffs are given out with :Emit(), so Performance Mode (which switches emitters off) can't leave one stuck on.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local CarSystem = ReplicatedStorage:WaitForChild("CarSystem")
local RANGE = 220
local DEFAULT_SMOKE = Color3.fromRGB(225, 225, 228)

local fx = {} -- [car] = state (false = couldn't be set up yet)
local retryAt = {} -- [car] = when to try setting it up again

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude

local function wheelsOf(car)
	local out = {}
	for _, w in car:GetChildren() do
		if w:IsA("BasePart") and w:GetAttribute("Front") ~= nil then table.insert(out, w) end
	end
	return out
end

local function makeSmoke(parentAtt)
	local e = Instance.new("ParticleEmitter")
	e.Name = "TyreSmoke"
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Enabled = false
	e.Lifetime = NumberRange.new(1.4, 2.2)
	e.Speed = NumberRange.new(1.5, 4)
	e.SpreadAngle = Vector2.new(35, 35)
	e.Drag = 1.5
	e.Acceleration = Vector3.new(0, 2.5, 0)
	e.RotSpeed = NumberRange.new(-40, 40)
	e.Rotation = NumberRange.new(0, 360)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 7) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.6, 0.75), NumberSequenceKeypoint.new(1, 1) })
	e.LightInfluence = 0.8
	e.EmissionDirection = Enum.NormalId.Top
	e.Parent = parentAtt
	return e
end

local function makeFlame(parentAtt)
	local e = Instance.new("ParticleEmitter")
	e.Name = "ExhaustFlame"
	e.Texture = "rbxasset://textures/particles/fire_main.dds"
	e.Enabled = false
	e.LightEmission = 1
	e.Lifetime = NumberRange.new(0.08, 0.16)
	e.Speed = NumberRange.new(10, 16)
	e.SpreadAngle = Vector2.new(8, 8)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.2) })
	e.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120), Color3.fromRGB(255, 90, 30))
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.EmissionDirection = Enum.NormalId.Front
	e.Parent = parentAtt
	local l = Instance.new("PointLight")
	l.Name = "FlameLight"
	l.Color = Color3.fromRGB(255, 150, 60)
	l.Range = 8
	l.Brightness = 0
	l.Shadows = false
	l.Parent = parentAtt
	return e, l
end

-- set up a car the first time it comes near: smoke at the back wheels, exhausts at the back of the body
local function setup(car)
	local ch = car:FindFirstChild("Chassis")
	if not ch then return nil end
	local wheels = wheelsOf(car)
	if #wheels < 4 then return nil end
	local st = { car = car, ch = ch, smoke = {}, pipes = {}, atts = {}, acc = 0, lastGas = 0, popsLeft = 0, nextPop = 0 }
	-- which way is forward (front wheels minus back wheels), in the chassis' own space
	local f, r, nf, nr = Vector3.zero, Vector3.zero, 0, 0
	for _, w in wheels do
		local lp = ch.CFrame:PointToObjectSpace(w.Position)
		if w:GetAttribute("Front") then f += lp; nf += 1 else r += lp; nr += 1 end
	end
	if nf == 0 or nr == 0 then return nil end
	local fwd = ((f / nf) - (r / nr)) * Vector3.new(1, 0, 1)
	if fwd.Magnitude < 0.5 then return nil end
	fwd = fwd.Unit
	st.fwdLocal = fwd
	-- smoke: one attachment at the bottom of each back wheel (follows the chassis, not the spinning wheel)
	local R = 1.2
	for _, w in wheels do
		if not w:GetAttribute("Front") then
			R = math.max(w.Size.X, w.Size.Y, w.Size.Z) / 2
			local a = Instance.new("Attachment")
			a.Name = "_SmokeAt"
			a.Position = ch.CFrame:PointToObjectSpace(w.Position) - Vector3.new(0, R * 0.7, 0)
			a.Parent = ch
			table.insert(st.smoke, makeSmoke(a))
			table.insert(st.atts, a)
		end
	end
	-- exhausts: the back of the body, low down, left and right of centre
	local body = car:FindFirstChild("Body")
	local back, minY, half = -math.huge, math.huge, 1
	if body then
		for _, p in body:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 0.9 then
				local lp = ch.CFrame:PointToObjectSpace(p.Position)
				local ext = math.max(p.Size.X, p.Size.Y, p.Size.Z) / 2
				back = math.max(back, -(lp:Dot(fwd)) + ext * 0.5)
				minY = math.min(minY, lp.Y - p.Size.Y / 2)
			end
		end
	end
	local rBack = -((r / nr):Dot(fwd))
	if back == -math.huge or back > rBack + 8 then back = rBack + R + 1.5 end
	local side = Vector3.new(-fwd.Z, 0, fwd.X)
	local y = (r / nr).Y - R * 0.35
	-- (4 Dec, checked on all 68 cars) the pipes sit just under the back bumper: look at the car from behind at
	-- many heights, find the bumper's back face (the furthest-back part of the body), and put the pipe under its
	-- bottom edge. (Taking the first thing hit low down put some pipes under the middle of the car.)
	local bp = RaycastParams.new()
	bp.FilterType = Enum.RaycastFilterType.Include
	bp.FilterDescendantsInstances = { body or car }
	local axleY = (r / nr).Y
	local groundY = axleY - R
	local function bumper(s)
		if not body then return nil end
		local samples, maxD = {}, -math.huge
		for yy = groundY + 0.2, axleY + R * 1.2, 0.08 do
			local lo = -fwd * (rBack + R + 10) + side * s * 0.9 + Vector3.new(0, yy, 0)
			local hit = workspace:Raycast(ch.CFrame:PointToWorldSpace(lo), ch.CFrame:VectorToWorldSpace(fwd * 16), bp)
			if hit then
				local d = -(ch.CFrame:PointToObjectSpace(hit.Position):Dot(fwd))
				table.insert(samples, { y = yy, d = d })
				maxD = math.max(maxD, d)
			end
		end
		if maxD <= rBack then return nil end
		local bottom
		for _, sm in samples do if sm.d >= maxD - 0.35 then bottom = sm.y break end end
		local py = math.max(groundY + 0.45, (bottom or axleY) - 0.1)
		return -fwd * (maxD - 0.15) + side * s * 0.9 + Vector3.new(0, py, 0)
	end
	for _, s in { -1, 1 } do
		local a = Instance.new("Attachment")
		a.Name = "_ExhaustAt"
		a.Position = bumper(s) or (-fwd * (rBack + R + 1.2) + side * s * 0.9 + Vector3.new(0, y, 0))
		a.Axis = -fwd -- emits backwards
		a.SecondaryAxis = Vector3.yAxis
		a.Parent = ch
		local e, l = makeFlame(a)
		table.insert(st.pipes, { att = a, flame = e, light = l })
		table.insert(st.atts, a)
	end
	local snd = CarSystem:FindFirstChild("BackfireSound")
	if snd then
		st.sound = snd:Clone()
		st.sound.Name = "_Backfire"
		st.sound.RollOffMaxDistance = 160
		st.sound.Volume = 0.9
		st.sound.Parent = st.pipes[1].att
	end
	return st
end

local function teardown(st)
	for _, a in st.atts do if a.Parent then a:Destroy() end end
end

local function newState(car)
	local ok, res = pcall(setup, car)
	return ok and res or nil
end

local function pop(st, flames)
	-- each bang is its own short sound, so a string of pops doesn't cut itself off
	if st.sound then
		local s = st.sound:Clone()
		s.Name = "_Pop"
		s.PlaybackSpeed = 0.9 + math.random() * 0.35
		s.Parent = st.sound.Parent
		s:Play()
		game:GetService("Debris"):AddItem(s, 1.5)
	end
	if flames then
		for _, p in st.pipes do
			p.flame:Emit(math.random(4, 8))
			p.light.Brightness = 3
			task.delay(0.07, function() if p.light.Parent then p.light.Brightness = 0 end end)
		end
	end
end

local camera = workspace.CurrentCamera
-- the driver's own screen has the live values straight away; everyone else gets them a few times a second
local function val(car, live, base)
	local v = car:GetAttribute(live)
	if typeof(v) ~= "number" then v = car:GetAttribute(base) end
	return tonumber(v) or 0
end
local function hb(car)
	local v = car:GetAttribute("LiveHandbrake")
	if v == nil then v = car:GetAttribute("Handbrake") end
	return v == true
end
RunService.Heartbeat:Connect(function(dt)
	local folder = workspace:FindFirstChild("PlayerCars")
	if not folder then return end
	local camPos = camera.CFrame.Position
	local perf = player:GetAttribute("PerfActive") == true
	local seen = {}
	for _, car in folder:GetChildren() do
		local ch = car:IsA("Model") and car:FindFirstChild("Chassis")
		if ch and (ch.Position - camPos).Magnitude < RANGE then
			seen[car] = true
			local st = fx[car]
			-- (a car still loading in can't be set up yet: try again every 2 seconds)
			if st == nil or (st == false and os.clock() >= (retryAt[car] or 0)) then
				st = newState(car) or false
				fx[car] = st
				retryAt[car] = (not st) and os.clock() + 2 or nil
			end
			if st then
				local v = ch.AssemblyLinearVelocity
				local look = ch.CFrame:VectorToWorldSpace(st.fwdLocal)
				local right = look:Cross(Vector3.yAxis)
				local fwdSpeed = v:Dot(look)
				local sideSpeed = math.abs(v:Dot(right))
				local speed = v.Magnitude
				local gas = val(car, "LiveGas", "Gas")
				local engineOn = car:GetAttribute("EngineOn") == true
				-- on the ground? (no smoke in the air)
				rp.FilterDescendantsInstances = { car }
				local grounded = ch.CFrame.UpVector.Y > 0.6 and workspace:Raycast(ch.Position, -ch.CFrame.UpVector * 6, rp) ~= nil
				local amount = 0
				if grounded and engineOn then
					if sideSpeed > 9 and speed > 14 then amount = math.clamp((sideSpeed - 9) / 18, 0.15, 1) end
					if hb(car) and math.abs(fwdSpeed) > 15 then amount = math.max(amount, 0.6) end
					-- burnout: full gas, hardly moving, revs high
					local redline = tonumber(car:GetAttribute("Redline")) or 7000
					local rpm = val(car, "LiveRPM", "RPM")
					if gas > 0.9 and math.abs(fwdSpeed) < 6 and rpm > redline * 0.55 and not hb(car) then amount = math.max(amount, 0.5) end
				end
				if amount > 0 then
					local col = car:GetAttribute("SmokeColor")
					if typeof(col) ~= "Color3" then col = DEFAULT_SMOKE end
					st.acc += dt * 38 * amount * (perf and 0.3 or 1)
					local n = math.floor(st.acc)
					if n > 0 then
						st.acc -= n
						for _, e in st.smoke do
							if e.Color.Keypoints[1].Value ~= col then e.Color = ColorSequence.new(col) end
							e:Emit(n)
						end
					end
				else
					st.acc = 0
				end
				-- exhaust pops: lifting off at high revs gives a short string of bangs
				local ex = tonumber(car:GetAttribute("Exhaust")) or 0
				if ex > 0 and engineOn then
					local redline = tonumber(car:GetAttribute("Redline")) or 7000
					local rpm = val(car, "LiveRPM", "RPM")
					local now = os.clock()
					if st.lastGas > 0.7 and gas < 0.15 and rpm > redline * 0.5 and math.abs(fwdSpeed) > 8 then
						st.popsLeft = math.random(2, 4)
						st.nextPop = now + 0.05
					end
					if gas > 0.3 then st.popsLeft = 0 end
					if st.popsLeft > 0 and now >= st.nextPop then
						st.popsLeft -= 1
						st.nextPop = now + 0.09 + math.random() * 0.18
						pop(st, ex >= 2 and not (perf and car.Name ~= "PlayerCar_" .. player.Name))
					end
				end
				st.lastGas = gas
			end
		end
	end
	-- cars that went away / were put away
	for car, st in fx do
		if not seen[car] then
			if st then teardown(st) end
			fx[car] = nil
			retryAt[car] = nil
		end
	end
end)
