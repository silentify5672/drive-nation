-- BikeClient (4 Dec 2026): riding the bikes (BikeServer), on every device.
--   * Your own bike: W/S (or the phone stick / pedals) = throttle and brake, A/D = steer. The bike leans into
--     turns by itself (more at speed, like a real one) and stands back up when you go straight. It can't fall over.
--     Space = get off.
--   * Every bike near the camera: the wheels roll, the bars turn, the rider's hands are on the grips and feet on the
--     pegs (a foot goes down when stopped).
--   * A small "Bike" button (left side) for players who have a bike (admins have them all): get it out / put away.
-- The rider's screen moves the bike (it owns the physics while seated); nothing here is trusted by the server.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("BikeRemote", 30)
local camera = workspace.CurrentCamera
local V = Vector3.new
local RANGE = 220
-- engine sound (two loops, cross-faded by the revs)
local ENGINE_RUN = "rbxassetid://85771080101712" -- "lxsr2" (Creator Store): an XSR on throttle
local ENGINE_IDLE = "rbxassetid://134638037198140" -- "Motorcycle Idle 450cc" (Creator Store): a single-cylinder idle
local function toward2(x, want, rate) return x + (want - x) * math.min(1, rate) end
local THIGH_DROP = 0.34 -- seated: how far the thighs slope down from the hips (sin of about 20°)
local MAX_DROP = 1.0 -- how far the hips may slide down off the saddle so the feet reach (at 0.8 size)
local STOP_SIDE, STOP_LEAN = 0.3, 10 -- at a stop: hips to the left, and the bike leans onto the left foot (deg)
local SOUND_RANGE = 130
local GEARS = { 22, 40, 58, 76, 96, 130 } -- top speed (km/h) of each of the 6 gears
local KNEE_FROM, KNEE_FULL = 24, 12 -- the inside knee starts coming out at a 24° lean, fully out by 36°
local HANG_SIDE, HANG_DOWN, HANG_ROLL = 0.32, 0.3, 6 -- hips to the inside (studs), down off the seat, body roll (°)

-- a crash: a thud and a short shake of the camera
local shake = 0
local function bump(part, strength)
	local snd = Instance.new("Sound")
	snd.SoundId = "rbxasset://sounds/impact_explosion_03.mp3"
	snd.Volume = 0.35 * strength
	snd.PlaybackSpeed = 1.6
	snd.Parent = part
	snd:Play()
	game:GetService("Debris"):AddItem(snd, 2)
	shake = 0.35 * strength
end
RunService:BindToRenderStep("BikeCrashShake", Enum.RenderPriority.Camera.Value + 2, function(dt)
	if shake > 0 then
		shake = math.max(0, shake - dt)
		local a = shake * 0.05
		camera.CFrame *= CFrame.Angles((math.random() - 0.5) * a, (math.random() - 0.5) * a, 0)
	end
end)

-- riding numbers (1 stud/s = 1 km/h in this game; real gravity in studs for the lean = 35)
local ACCEL = 15 -- studs/s² from standstill
local BRAKE = 34
local COAST = 2.2
local REVERSE = 2.0 -- going backwards with both feet down: a slow, steady roll (studs/s)
local REV_AHEAD, REV_WIDE = 0.15, 0.85 -- going backwards: both feet down this far ahead of the pegs, and this wide
local G_LEAN = 35
-- (5 Dec, creator: "the bike's wheels go through part of the road ... the bumpy feel is not there") a stiffer
-- spring under the wheels, damped against the ROAD's up/down movement (it used to damp all vertical speed, so on a
-- climb it held the bike down: 1.2 studs into the road at 60 km/h uphill, and floating downhill)
local HOVER_K, HOVER_C = 320, 22

---------------------------------------------------------------- the rider's pose (same two-bone reach as CarCabin)
local function joint(part, name)
	local j = part and part:FindFirstChild(name)
	if not j then return nil end
	if j:IsA("Motor6D") then return { j = j, p0 = j.Part0, c0 = j.C0, c1 = j.C1 } end
	if j:IsA("AnimationConstraint") and j.Attachment0 and j.Attachment1 then
		return { j = j, p0 = j.Attachment0.Parent, c0 = j.Attachment0.CFrame, c1 = j.Attachment1.CFrame }
	end
end
local rigs = {}
local function rigOf(char)
	local r = rigs[char]
	if r ~= nil then return r or nil end
	local function limb(upName, lowName, endName, j1, j2, j3)
		local up, low, en = char:FindFirstChild(upName), char:FindFirstChild(lowName), char:FindFirstChild(endName)
		local a, b, c = joint(up, j1), joint(low, j2), joint(en, j3)
		if not (a and b and c) then return nil end
		return { a = a, b = b, c = c, lenA = (b.c0.Position - a.c1.Position).Magnitude, lenB = (c.c0.Position - b.c1.Position).Magnitude,
			dirA = (b.c0.Position - a.c1.Position).Unit, dirB = (c.c0.Position - b.c1.Position).Unit }
	end
	r = {
		RA = limb("RightUpperArm", "RightLowerArm", "RightHand", "RightShoulder", "RightElbow", "RightWrist"),
		LA = limb("LeftUpperArm", "LeftLowerArm", "LeftHand", "LeftShoulder", "LeftElbow", "LeftWrist"),
		RL = limb("RightUpperLeg", "RightLowerLeg", "RightFoot", "RightHip", "RightKnee", "RightAnkle"),
		LL = limb("LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "LeftHip", "LeftKnee", "LeftAnkle"),
	}
	local ut = char:FindFirstChild("UpperTorso")
	r.waist = ut and ut:FindFirstChild("Waist")
	if not (r.RA and r.LA and r.RL and r.LL) then rigs[char] = false return nil end
	rigs[char] = r
	char.AncestryChanged:Connect(function() if not char.Parent then rigs[char] = nil end end)
	return r
end
local function rotBetween(a, b)
	local axis = a:Cross(b)
	local dot = math.clamp(a:Dot(b), -1, 1)
	if axis.Magnitude < 1e-5 then return CFrame.new() end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(dot))
end
local function reach(L, target, pole)
	local A, B = L.a, L.b
	local jf = A.p0.CFrame * A.c0
	local S = jf.Position
	local la, lb = L.lenA, L.lenB
	local toT = target - S
	local d = math.clamp(toT.Magnitude, math.abs(la - lb) + 0.05, la + lb - 0.02)
	local dir = toT.Unit
	local cosA = math.clamp((la * la + d * d - lb * lb) / (2 * la * d), -1, 1)
	local sinA = math.sqrt(1 - cosA * cosA)
	local pv = pole - dir * pole:Dot(dir)
	pv = pv.Magnitude > 1e-4 and pv.Unit or V(0, 1, 0)
	local E = S + dir * la * cosA + pv * la * sinA
	local rest = jf * A.c1:Inverse()
	local up = CFrame.new(S) * rotBetween(rest:VectorToWorldSpace(L.dirA), (E - S).Unit) * CFrame.new(-S) * rest
	A.j.Transform = jf:Inverse() * up * A.c1
	local jf2 = up * B.c0
	local rest2 = jf2 * B.c1:Inverse()
	local T = S + dir * d
	local low = CFrame.new(E) * rotBetween(rest2:VectorToWorldSpace(L.dirB), (T - E).Unit) * CFrame.new(-E) * rest2
	B.j.Transform = jf2:Inverse() * low * B.c1
	L.c.j.Transform = CFrame.new()
end

---------------------------------------------------------------- every bike near the camera
-- a rider's thigh length (hip to knee) and shin length (knee to sole), as BikeServer aims them
local KNEE_SIDES = { { name = "Left", z = -1 }, { name = "Right", z = 1 } }
-- (measured every time: the rider's body changes size on and off the bike, BikeServer)
local function legLengths(char, side)
	local ul, ll, ft = char:FindFirstChild(side .. "UpperLeg"), char:FindFirstChild(side .. "LowerLeg"), char:FindFirstChild(side .. "Foot")
	local function a(p, n) return p and p:FindFirstChild(side .. n) end
	local hip, k1, k2, an2, an3, sole = a(ul, "HipRigAttachment"), a(ul, "KneeRigAttachment"), a(ll, "KneeRigAttachment"),
		a(ll, "AnkleRigAttachment"), a(ft, "AnkleRigAttachment"), a(ft, "FootAttachment")
	if not (hip and k1 and k2 and an2 and an3 and sole) then return nil end
	return { (hip.Position - k1.Position).Magnitude, (k2.Position - (an2.Position + sole.Position - an3.Position)).Magnitude }
end
-- can this character's left leg reach a point on the road? (hip to sole, straight)
local function legReaches(char, point)
	local lt = char:FindFirstChild("LowerTorso")
	local hipA = lt and lt:FindFirstChild("LeftHipRigAttachment")
	local legs = legLengths(char, "Left")
	if not (hipA and legs) then return false end
	return (hipA.WorldPosition - point).Magnitude < (legs[1] + legs[2]) * 0.98
end
local bikes = {} -- [bike] = { spinF, spinR, steerVis }
local function stateOf(bike)
	local s = bikes[bike]
	if s then return s end
	local ch = bike.PrimaryPart
	local steer = ch and ch:FindFirstChild("Steer")
	local steerRoot = bike:FindFirstChild("SteerRoot")
	local fs = steerRoot and steerRoot:FindFirstChild("FrontSpin")
	local rs = ch and ch:FindFirstChild("RearSpin")
	if not (ch and steer and fs and rs) then return nil end
	s = { ch = ch, steerM = steer, fs = fs, rs = rs, root = steerRoot, seat = bike:FindFirstChild("DriverSeat"), aF = 0, aR = 0, steerVis = 0 }
	bikes[bike] = s
	-- the Ride prompt only shows for the owner (and admins)
	local pr = ch:FindFirstChild("RidePrompt")
	if pr and bike:GetAttribute("OwnerUserId") ~= player.UserId and player:GetAttribute("IsAdmin") ~= true then pr.Enabled = false end
	return s
end

---------------------------------------------------------------- riding my bike
local my = nil -- { bike, ch, seat, speed, fwd, lean, steer, ... }
local speedGui
local function speedo(on, text)
	if on and not speedGui then
		speedGui = Instance.new("ScreenGui")
		speedGui.Name = "BikeSpeed"
		speedGui.ResetOnSpawn = false
		speedGui.Parent = player:WaitForChild("PlayerGui")
		local f = Instance.new("TextLabel")
		f.Name = "Speed"
		f.AnchorPoint = Vector2.new(1, 1)
		f.Position = UDim2.new(1, -16, 1, -16)
		f.Size = UDim2.fromOffset(150, 54)
		f.BackgroundColor3 = Color3.fromRGB(20, 24, 32)
		f.BackgroundTransparency = 0.15
		f.TextColor3 = Color3.new(1, 1, 1)
		f.Font = Enum.Font.GothamBlack
		f.TextSize = 26
		f.Parent = speedGui
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = f
	end
	if speedGui then
		speedGui.Enabled = on
		if text then speedGui.Speed.Text = text end
	end
end

local function startRiding(bike, seat)
	local ch = bike.PrimaryPart
	local fwd = ch.CFrame.XVector * V(1, 0, 1)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or V(1, 0, 0)
	my = { bike = bike, ch = ch, seat = seat, speed = 0, fwd = fwd, lean = -math.rad(9), steer = 0, pitch = 0,
		ao = ch:FindFirstChild("Balance"), lv = ch:FindFirstChild("Drive"), vf = ch:FindFirstChild("Hover"),
		off = bike:GetAttribute("FrameOffset") or V(0.2, -0.9, 0), wb = bike:GetAttribute("Wheelbase") or 6.42,
		R = bike:GetAttribute("WheelRadius") or 1.48, top = bike:GetAttribute("TopSpeed") or 118,
		maxLean = math.rad(bike:GetAttribute("MaxLean") or 42), blocked = 0 }
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	my.rp = rp
	speedo(true, "0 km/h")
end
local function stopRiding()
	if my then
		for _, c in { my.ao, my.lv, my.vf } do if c then c.Enabled = false end end
	end
	my = nil
	speedo(false)
end

local function onCharacter(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	hum.Seated:Connect(function(active, seatPart)
		if active and seatPart and seatPart:IsA("VehicleSeat") and seatPart.Parent and CollectionService:HasTag(seatPart.Parent, "Bike") then
			startRiding(seatPart.Parent, seatPart)
		else
			stopRiding()
		end
	end)
	hum.Died:Connect(stopRiding)
end
if player.Character then task.spawn(onCharacter, player.Character) end
player.CharacterAdded:Connect(onCharacter)

local function ride(dt)
	local s = my
	local ch = s.ch
	if not ch.Parent or ch.Anchored then return end
	local seat = s.seat
	local thr = seat.ThrottleFloat
	local st = seat.SteerFloat
	-- (Studio tests only: a test script can ride the bike; nothing in the game sets this)
	if game:GetService("RunService"):IsStudio() and player:GetAttribute("BikeTestThr") ~= nil then
		thr, st = player:GetAttribute("BikeTestThr"), player:GetAttribute("BikeTestSteer") or 0
	end
	if (s.crashT or 0) > 0 then
		s.crashT -= dt
		if thr > 0 then thr = 0 end
	end
	local mass = ch.AssemblyMass
	local g = workspace.Gravity
	-- ground under each wheel (the bike, its rider, its passenger and other people ignored: a passenger's feet
	-- hang below the seat and would read as ground, lifting the bike into the air)
	local skip = { s.bike, player.Character }
	local ps = s.bike:FindFirstChild("PassengerSeat")
	if ps and ps.Occupant and ps.Occupant.Parent then table.insert(skip, ps.Occupant.Parent) end
	for _, other in Players:GetPlayers() do
		if other ~= player and other.Character then table.insert(skip, other.Character) end
	end
	s.rp.FilterDescendantsInstances = skip
	local frame = ch.CFrame * CFrame.new(s.off)
	local half = s.wb / 2
	-- the road under one wheel: the tyre is round, so it sits on the highest bump anywhere under it (3 points along
	-- the tyre), not just the point straight under the axle
	-- a leaned tyre touches the road to the side of its axle (by the wheel size x sin of the lean)
	local sideways = (ch.CFrame.YVector * V(1, 0, 1)) * -s.R
	local function ground(dx)
		local best = nil
		for _, o in { -0.85, -0.45, 0, 0.45, 0.85 } do
			local p = frame.Position + s.fwd * (dx + o * s.R) + sideways
			local h = workspace:Raycast(p + V(0, 2.5, 0), V(0, -(2.5 + s.R + 2.2), 0), s.rp)
			if h then
				local y = h.Position.Y - s.R * (1 - math.sqrt(1 - o * o))
				if not best or y > best then best = y end
			end
		end
		return best
	end
	local gf = ground(half)
	local gr = ground(-half)
	local grounded = gf ~= nil and gr ~= nil
	local vel = ch.AssemblyLinearVelocity
	local actual = vel:Dot(s.fwd)
	-- speed
	local v = s.speed
	if grounded then
		if thr > 0.05 then
			if v < -0.5 then v += BRAKE * dt
			else v += ACCEL * thr * math.max(0.05, 1 - (v / s.top) ^ 2) * dt end
		elseif thr < -0.05 then
			if v > 0.5 then v -= BRAKE * -thr * dt
			else
				-- (creator: "what do other bike games in roblox do ... just follow that") rolled back slowly and
				-- steadily with both feet down, like the motorcycle games on Roblox do: no surges
				v = math.max(v - 3 * dt, -REVERSE * -thr)
			end
		else
			local d = (COAST + 0.0007 * v * v) * dt
			if v > 0 then v = math.max(0, v - d) else v = math.min(0, v + d) end
		end
	end
	-- ran into something hard (a wall, a car): a jolt, a small bounce back and a moment before the gas works again
	if v > 25 and actual < v - 22 then
		bump(ch, math.clamp(v / 80, 0.3, 1))
		v = -math.min(5, v * 0.12)
		s.crashT = 0.7
	end
	-- ran into something: the speed follows what the bike really does
	if v > 0 and actual < v - 10 then v = math.max(0, actual + 10) end
	if v < 0 and actual > v + 6 then v = math.min(0, actual - 6) end
	s.speed = v
	-- steering: wide at walking pace, small at speed (like a real bike)
	s.steer += (st - s.steer) * math.min(1, dt * 4)
	local av = math.abs(v)
	local maxSteer = math.rad(28 + (3.5 - 28) * math.clamp(av / 100, 0, 1))
	local delta = s.steer * maxSteer
	local yawRate = 0
	if grounded then
		yawRate = -(v * math.tan(delta)) / s.wb
		-- the tyres' grip: no more than about 0.85 g sideways (a 40° lean, about what road tyres on a small bike
		-- manage), so fast turns are wide like a real bike
		local cap = 30 / math.max(av, 1)
		yawRate = math.clamp(yawRate, -cap, cap)
	end
	s.fwd = (CFrame.fromAxisAngle(V(0, 1, 0), yawRate * dt) * s.fwd)
	s.fwd = (s.fwd * V(1, 0, 1)).Unit
	-- lean: from how hard it's turning (tan lean = speed x turn rate / g); a little to the left when stopped
	local leanT
	if av < 3 then
		-- stopped: leaning onto the rider's left foot; going backwards (both feet down): upright
		local rest = (v < -0.2 or thr < -0.05) and 0 or -math.rad(STOP_LEAN)
		leanT = rest * (1 - av / 3) + math.atan(v * -yawRate / G_LEAN) * (av / 3)
	else
		leanT = math.atan(v * -yawRate / G_LEAN)
	end
	leanT = math.clamp(leanT, -s.maxLean, s.maxLean)
	s.lean += (leanT - s.lean) * math.min(1, dt * 4)

	-- pitch with the road
	if grounded then
		local pT = math.atan2(gf - gr, s.wb)
		s.pitch += (pT - s.pitch) * math.min(1, dt * 30)
	end
	local f2 = (s.fwd * math.cos(s.pitch) + V(0, math.sin(s.pitch), 0)).Unit
	local right = s.fwd:Cross(V(0, 1, 0)).Unit
	local up = right:Cross(f2).Unit
	s.ao.CFrame = CFrame.fromMatrix(Vector3.zero, f2, up) * CFrame.Angles(s.lean, 0, 0)
	s.ao.Responsiveness = 70 -- (5 Dec) quick enough to tip over a crest or into a climb with the road
	s.ao.Enabled = true
	-- drive along the ground (sideways grip is total: bikes don't slide here)
	s.lv.MaxForce = mass * 120
	s.lv.PlaneVelocity = Vector2.new(s.fwd.X * v, s.fwd.Z * v)
	s.lv.Enabled = grounded
	-- hold the wheels on the road (a spring under each axle, as one)
	if grounded then
		local wantY = (gf + gr) / 2 + s.R * math.cos(s.lean)
		local err = wantY - frame.Position.Y
		-- each wheel on its own too (the bike's pitch lags a little over a crest or the start of a climb): if one
		-- of them would be in the road, lift the bike enough to clear it
		local sp = ch.CFrame.XVector.Y * half
		local errF = gf + s.R * math.cos(s.lean) - (frame.Position.Y + sp)
		local errR = gr + s.R * math.cos(s.lean) - (frame.Position.Y - sp)
		local worst = math.max(errF, errR)
		if worst > 0.04 then err = math.max(err, worst - 0.02) end
		-- how fast the road itself goes up or down under the bike (the slope times the speed)
		local roadVY = actual * (gf - gr) / s.wb
		local fy = mass * (g + HOVER_K * err - HOVER_C * (vel.Y - roadVY))
		s.vf.Force = V(0, math.max(0, fy), 0)
		s.vf.Enabled = true
		-- a wheel in the road: out of it at once (a bump, the start of a climb)
		if err > 0.07 then
			local need = roadVY + err * 18
			if vel.Y < need then ch.AssemblyLinearVelocity = V(vel.X, need, vel.Z) end
		end
	else
		s.vf.Enabled = false
	end
	s.grounded = grounded
	speedo(true, tostring(math.floor(av + 0.5)) .. " km/h")
end

---------------------------------------------------------------- the menu ("Bike" button)
local gui = Instance.new("ScreenGui")
gui.Name = "BikeMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")
local btn = Instance.new("TextButton")
btn.Name = "BikeButton"
btn.AnchorPoint = Vector2.new(0, 0.5)
btn.Position = UDim2.new(0, 14, 0.62, 0)
btn.Size = UDim2.fromOffset(92, 36)
btn.BackgroundColor3 = Color3.fromRGB(28, 32, 42)
btn.BackgroundTransparency = 0.1
btn.TextColor3 = Color3.new(1, 1, 1)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 15
btn.Text = "🏍 Bike"
btn.Visible = false
btn.Parent = gui
do local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = btn end
local menu = Instance.new("Frame")
menu.AnchorPoint = Vector2.new(0, 0.5)
menu.Position = UDim2.new(0, 112, 0.62, 0)
menu.Size = UDim2.fromOffset(200, 0)
menu.AutomaticSize = Enum.AutomaticSize.Y
menu.BackgroundColor3 = Color3.fromRGB(20, 24, 32)
menu.BackgroundTransparency = 0.06
menu.Visible = false
menu.Parent = gui
do
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = menu
	local p = Instance.new("UIPadding"); p.PaddingTop = UDim.new(0, 8); p.PaddingBottom = UDim.new(0, 8); p.PaddingLeft = UDim.new(0, 8); p.PaddingRight = UDim.new(0, 8); p.Parent = menu
	local l = Instance.new("UIListLayout"); l.Padding = UDim.new(0, 6); l.SortOrder = Enum.SortOrder.LayoutOrder; l.Parent = menu
end
local msg
local function item(text, col, order, fn)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 34)
	b.BackgroundColor3 = col
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.Text = text
	b.LayoutOrder = order
	b.Parent = menu
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 9); c.Parent = b
	b.Activated:Connect(fn)
	return b
end
local function call(action, id)
	local ok, a, b = pcall(function() return remote:InvokeServer(action, id) end)
	if not ok then return false, "Try again in a moment." end
	return a, b
end
local function say(t)
	if msg then msg.Text = t or "" end
end
local function fillMenu()
	for _, c in menu:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	msg = Instance.new("TextLabel")
	msg.Size = UDim2.new(1, 0, 0, 0)
	msg.AutomaticSize = Enum.AutomaticSize.Y
	msg.BackgroundTransparency = 1
	msg.TextColor3 = Color3.fromRGB(190, 200, 220)
	msg.Font = Enum.Font.GothamMedium
	msg.TextSize = 12
	msg.TextWrapped = true
	msg.LayoutOrder = 99
	msg.Text = ""
	msg.Parent = menu
	local list = call("List") or {}
	for i, b in (type(list) == "table" and list or {}) do
		item(b.name, Color3.fromRGB(40, 110, 70), i, function()
			say("...")
			local _, t = call("Spawn", b.id)
			say(t)
		end)
	end
	item("Put my bike away", Color3.fromRGB(110, 60, 60), 50, function()
		local _, t = call("PutAway")
		say(t)
	end)
end
btn.Activated:Connect(function()
	menu.Visible = not menu.Visible
	if menu.Visible then fillMenu() end
end)
local function refreshButton()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local has = player:GetAttribute("IsAdmin") == true or tostring(player:GetAttribute("OwnedBikes") or "") ~= ""
	local onFoot = hum and hum.SeatPart == nil
	btn.Visible = has and onFoot and true or false
	if not btn.Visible then menu.Visible = false end
end
player:GetAttributeChangedSignal("IsAdmin"):Connect(refreshButton)
player:GetAttributeChangedSignal("OwnedBikes"):Connect(refreshButton)
player.CharacterAdded:Connect(function(c)
	local h = c:WaitForChild("Humanoid", 10)
	if h then h:GetPropertyChangedSignal("SeatPart"):Connect(refreshButton) end
	refreshButton()
end)
if player.Character then
	local h = player.Character:FindFirstChildOfClass("Humanoid")
	if h then h:GetPropertyChangedSignal("SeatPart"):Connect(refreshButton) end
end
task.defer(refreshButton)

---------------------------------------------------------------- every frame
RunService.PreSimulation:Connect(function(dt)
	if my then
		local ok, err = pcall(ride, dt)
		if not ok then warn("BikeClient: " .. tostring(err)) end
	end
end)
-- the look of every bike near the camera (drawn just before the picture, after the characters' animations)
RunService:BindToRenderStep("BikeRiders", Enum.RenderPriority.Character.Value + 2, function(dt)
	local folder = workspace:FindFirstChild("PlayerBikes")
	if not folder then return end
	local camPos = camera.CFrame.Position
	for _, bike in folder:GetChildren() do
		local s = stateOf(bike)
		if not s or (s.ch.Position - camPos).Magnitude > RANGE then continue end
		-- the seat can arrive a moment after the rest of the bike (streaming)
		if not (s.seat and s.seat.Parent) then s.seat = bike:FindFirstChild("DriverSeat") end
		local ch = s.ch
		local vel = ch.AssemblyLinearVelocity
		local fwdSpeed = vel:Dot(ch.CFrame.XVector)
		local R = bike:GetAttribute("WheelRadius") or 1.48
		-- wheels roll
		s.aF = (s.aF - fwdSpeed / R * dt) % (math.pi * 2)
		s.aR = (s.aR - fwdSpeed / R * dt) % (math.pi * 2)
		s.fs.Transform = CFrame.Angles(0, 0, s.aF)
		s.rs.Transform = CFrame.Angles(0, 0, s.aR)
		-- bars turn (my own bike: what I'm steering; others: their seat's steer)
		local st = (my and my.bike == bike) and my.steer or (s.seat and s.seat.SteerFloat or 0)
		local av = math.abs(fwdSpeed)
		local show = st * math.rad(28 + (6 - 28) * math.clamp(av / 60, 0, 1))
		s.steerVis += (show - s.steerVis) * math.min(1, dt * 8)
		s.steerM.Transform = CFrame.Angles(0, -s.steerVis, 0)
		-- the rider's legs (BikeServer aims each thigh at IK_Knee* and then the whole leg at IK_Peg*; every screen
		-- moves those points here, from what the bike is doing):
		--   * rolling: feet on the pegs. In a deep lean the inside knee comes out (creator: "bring his knee like how
		--     they do irl ... only for the sharp leans"); the hips slide to the inside so the foot stays on its peg
		--   * stopped: the left foot down flat on the road, the bike leaning onto it (creator: "when the bike is
		--     stationary, the rider should have his left foot on the ground")
		--   * going backwards: both feet on the road, pushing the bike back step by step (creator: "both legs
		--     should reach down and push")
		-- Roblox legs are short for the body, so for the feet to reach, the hips slide down off the saddle (and to the
		-- left at a stop) only as far as this rider's legs need.
		local hum = s.seat and s.seat.Occupant
		local char = hum and hum.Parent
		local pegL, pegR = ch:FindFirstChild("IK_PegL"), ch:FindFirstChild("IK_PegR")
		local kL, kR = ch:FindFirstChild("IK_KneeL"), ch:FindFirstChild("IK_KneeR")
		if pegL and pegR and kL and kR then
			s.pegHomeL = s.pegHomeL or pegL.Position
			s.pegHomeR = s.pegHomeR or pegR.Position
			local k = (bike:GetAttribute("WheelRadius") or 1.18) / 1.48 / 0.8 -- 1 at 0.8 size
			local lean = math.deg(math.asin(math.clamp(ch.CFrame.ZVector.Y, -1, 1))) -- + = leaning left
			local backing = fwdSpeed < -0.25 or (s.seat ~= nil and s.seat.ThrottleFloat < -0.05 and av < 3)
			s.revHold = backing and 0.7 or math.max(0, (s.revHold or 0) - dt) -- (holds through the pause between pushes)
			local reversing = char ~= nil and s.revHold > 0
			local stopped = char ~= nil and not reversing and av < 1.5
			local function toward(x, want, rate) return x + (want - x) * math.min(1, dt * rate) end
			s.stopT = toward(s.stopT or 0, stopped and 1 or 0, 5)
			s.revT = toward(s.revT or 0, reversing and 1 or 0, 6)
			local rolling = 1 - math.max(s.stopT, s.revT)
			local out = char and math.clamp((math.abs(lean) - KNEE_FROM) / KNEE_FULL, 0, 1) * rolling or 0
			s.kneeL = toward(s.kneeL or 0, lean > 0 and out or 0, 6)
			s.kneeR = toward(s.kneeR or 0, lean < 0 and out or 0, 6)
			-- feet targets (chassis space)
			local footL = s.pegHomeL + V(-0.08, 0.12, 0) * k * s.kneeL
			local footR = s.pegHomeR + V(-0.08, 0.12, 0) * k * s.kneeR
			local down = { L = 0, R = 0 } -- how much each foot is meant to be on the road (0..1)
			local bendOut = { L = 0, R = 0 }
			if char then
				local rp = RaycastParams.new()
				rp.FilterType = Enum.RaycastFilterType.Exclude
				rp.FilterDescendantsInstances = { bike, char }
				local function road(localPt) -- the road under a point beside the bike (chassis space), or nil
					local w = ch.CFrame:PointToWorldSpace(localPt)
					local h = workspace:Raycast(w + V(0, 2.5, 0), V(0, -8, 0), rp)
					return h and ch.CFrame:PointToObjectSpace(h.Position + V(0, 0.06, 0))
				end
				if s.stopT > 0.01 then
					local g = road(s.pegHomeL + V(0.15 * k, 0, -0.6 * k))
					if g then
						footL = footL:Lerp(g, s.stopT)
						down.L = s.stopT
						bendOut.L = 0.5 * s.stopT
					end
				end
				if s.revT > 0.01 then
					-- going backwards (creator: "what do other bike games in roblox do that looks realistic ... just
					-- follow that"): like the motorcycle games on Roblox, one steady pose: sat on the bike, both feet
					-- down flat on the road wide of the pegs, a little ahead of the hips, knees bent, while the bike
					-- rolls slowly back. No stepping.
					for _, sd in { { "L", -1 }, { "R", 1 } } do
						local key = sd[1]
						local home = key == "L" and s.pegHomeL or s.pegHomeR
						local g = road(V(home.X + REV_AHEAD * k, home.Y, REV_WIDE * k * sd[2]))
						if g then
							if key == "L" then footL = footL:Lerp(g, s.revT) else footR = footR:Lerp(g, s.revT) end
							down[key] = math.max(down[key], s.revT)
							bendOut[key] = 0.5 * s.revT
						end
					end
				end
			end
			local follow = 14
			s.fL = (s.fL or footL):Lerp(footL, math.min(1, dt * follow))
			s.fR = (s.fR or footR):Lerp(footR, math.min(1, dt * follow))
			pegL.Position, pegR.Position = s.fL, s.fR
			-- the hips (creator: "the player should be sat down"): Roblox legs are short for the body, so the hips sit
			-- down in the saddle until the thighs lie almost level along the tank with the feet on the pegs, like a
			-- real rider's; with a foot down (stopped / pushing back) they go as low as the legs need to reach the road
			local need = -1
			if char then
				local lt = char:FindFirstChild("LowerTorso")
				for _, sd in KNEE_SIDES do
					local key = sd.z < 0 and "L" or "R"
					local legs = legLengths(char, sd.name)
					local hipA = lt and lt:FindFirstChild(sd.name .. "HipRigAttachment")
					if legs and hipA then
						local peg = ch.CFrame:PointToWorldSpace(key == "L" and s.pegHomeL or s.pegHomeR)
						local high = (hipA.WorldPosition - peg):Dot(ch.CFrame.YVector)
						need = math.max(need, high - (legs[2] * 0.95 + legs[1] * THIGH_DROP))
						if down[key] > 0.5 then
							local P = ch.CFrame:PointToWorldSpace(key == "L" and s.fL or s.fR)
							need = math.max(need, (hipA.WorldPosition - P).Magnitude - (legs[1] + legs[2]) * 0.97)
						end
					end
				end
			end
			if need > -1 then
				s.drop = math.clamp((s.drop or 0) + math.clamp(need, -0.1, 0.1) * math.min(1, dt * 8), 0, MAX_DROP * k)
			else
				s.drop = toward(s.drop or 0, 0, 5)
			end
			local w = s.seat and s.seat:FindFirstChild("SeatWeld")
			if w and w:IsA("Weld") then
				if s.weld ~= w or s.lastC0 == nil or w.C0 ~= s.lastC0 then s.weld, s.baseC0 = w, w.C0 end -- new seat pose
				local side = s.kneeR - s.kneeL -- + = hanging off to the right
				local t = math.max(s.kneeL, s.kneeR)
				local c0 = CFrame.new(side * HANG_SIDE * k - STOP_SIDE * k * s.stopT, -HANG_DOWN * k * t - s.drop, 0)
					* CFrame.Angles(0, 0, -side * math.rad(HANG_ROLL) - math.rad(STOP_LEAN * 0.6) * s.stopT) * s.baseC0
				w.C0 = c0
				s.lastC0 = w.C0
			end
			-- knees: where a thigh and shin of this rider's lengths meet; bent forward onto the tank, out in a deep
			-- lean, and forward and a little out with a foot down
			if char then
				for _, sd in KNEE_SIDES do
					local key = sd.z < 0 and "L" or "R"
					local legs = legLengths(char, sd.name)
					local lt = char:FindFirstChild("LowerTorso")
					local hipA = lt and lt:FindFirstChild(sd.name .. "HipRigAttachment")
					if legs and hipA then
						local t = key == "L" and s.kneeL or s.kneeR
						local H = hipA.WorldPosition
						local Pf = (key == "L" and pegL or pegR).WorldPosition
						local A, B = legs[1], legs[2]
						local d = Pf - H
						local dist = math.clamp(d.Magnitude, math.abs(A - B) + 0.05, (A + B) * 0.995)
						local dir = d.Magnitude > 1e-3 and d.Unit or -ch.CFrame.YVector
						local o = bendOut[key]
						local n = ch.CFrame:VectorToWorldSpace(V(1 - 0.6 * t, -0.2 * t, sd.z * (1.3 * t + o)))
						n = n - dir * n:Dot(dir)
						n = n.Magnitude > 1e-3 and n.Unit or ch.CFrame.XVector
						local cosA = math.clamp((A * A + dist * dist - B * B) / (2 * A * dist), -1, 1)
						local knee = H + dir * A * cosA + n * A * math.sqrt(1 - cosA * cosA)
						;(key == "L" and kL or kR).WorldPosition = knee
					end
				end
			end
		end
		-- engine: a single-cylinder idle and an on-throttle loop per ridden bike near you, cross-faded as the revs
		-- rise through 6 pretend gears (creator: "add the proper engine sound for this bike")
		local camDist = (ch.Position - camPos).Magnitude
		if hum and camDist < SOUND_RANGE then
			if not s.snd then
				local function layer(id, name)
					local snd = Instance.new("Sound")
					snd.Name = name
					snd.SoundId = id
					snd.Looped = true
					snd.Volume = 0
					snd.RollOffMode = Enum.RollOffMode.InverseTapered
					snd.RollOffMinDistance = 8
					snd.RollOffMaxDistance = SOUND_RANGE
					snd.Parent = ch
					snd:Play()
					return snd
				end
				s.snd = layer(ENGINE_RUN, "BikeEngine")
				s.sndIdle = layer(ENGINE_IDLE, "BikeEngineIdle")
				s.gear, s.dip = 1, 0
			end
			local spd = av
			local g = 1
			while g < #GEARS and spd > GEARS[g] do g += 1 end
			local lo = g == 1 and 0 or GEARS[g - 1]
			local frac = math.clamp((spd - lo) / (GEARS[g] - lo), 0, 1)
			if g ~= s.gear then
				if g > s.gear then s.dip = 0.18 end
				s.gear = g
			end
			s.dip = math.max(0, s.dip - dt)
			local thr = (my and my.bike == bike) and math.max(0, my.seat.ThrottleFloat) or math.max(0, s.seat.ThrottleFloat)
			local rpm = spd < 1 and 0.15 * thr or (0.25 + 0.75 * frac) -- 0 = idle, 1 = about to change up
			local run = math.clamp(rpm * 1.6 + thr * 0.3, 0, 1) -- how much of the on-throttle loop
			s.snd.PlaybackSpeed = toward2(s.snd.PlaybackSpeed, 0.75 + rpm * 0.85 - s.dip, dt * 10)
			s.snd.Volume = toward2(s.snd.Volume, (0.25 + 0.4 * rpm + 0.25 * thr) * run, dt * 8)
			s.sndIdle.PlaybackSpeed = toward2(s.sndIdle.PlaybackSpeed, 1 + rpm * 0.4, dt * 10)
			s.sndIdle.Volume = toward2(s.sndIdle.Volume, 0.55 * (1 - run), dt * 8)
		elseif s.snd then
			s.snd:Destroy()
			if s.sndIdle then s.sndIdle:Destroy() end
			s.snd, s.sndIdle = nil, nil
		end
	end
	for bike in bikes do if not bike.Parent then bikes[bike] = nil end end
end)