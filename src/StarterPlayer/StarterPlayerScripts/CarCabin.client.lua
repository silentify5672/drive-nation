-- CarCabin: brings the detailed cars' cabins to life on this screen (for every car near you, not just yours).
-- * steering wheel turns, pedals go down, gear lever moves, handbrake goes up and down, seatbelt shows when worn
-- * live gauges: speedometer + rev counter needles, digital speed, gear, warning lights, indicator arrows
-- * the people in the front seats: hands on the steering wheel (or in their lap), feet on the pedals
-- The driver's own car uses the instant values (attributes Live*); other cars use the values the server shares.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local V = Vector3.new
local RANGE = 140 -- only animate cabins this close to the camera

local cars = {} -- [car] = info

local function mover(inner, name)
	local p = inner:FindFirstChild(name, true)
	local w = p and p:FindFirstChild("MoveWeld")
	local b = p and p:FindFirstChild("BaseC0")
	if w and b then return { part = p, weld = w, base = b.Value, cur = 0 } end
end

local function setup(car)
	if cars[car] then return end
	local inner = car:WaitForChild("Interior", 10)
	local ch = car:WaitForChild("Chassis", 10)
	if not (inner and ch) or not car.Parent then return end
	local gauges = inner:FindFirstChild("Gauges", true)
	local root = gauges and gauges:FindFirstChildOfClass("Frame")
	local screen = inner:FindFirstChild("ScreenGui", true)
	cars[car] = {
		car = car, ch = ch, inner = inner,
		wheel = mover(inner, "SteeringHub"), gas = mover(inner, "GasPedal"), brake = mover(inner, "BrakePedal"),
		clutch = mover(inner, "ClutchPedal"), gear = mover(inner, "GearLever"), hb = mover(inner, "HandbrakeLever"),
		footRest = inner:FindFirstChild("FootRest", true),
		belt = inner:FindFirstChild("SeatbeltDriver", true),
		speedNeedle = root and root:FindFirstChild("Speed") and root.Speed:FindFirstChild("Needle"),
		speedMax = root and root:FindFirstChild("Speed") and root.Speed:GetAttribute("Max") or 160,
		revNeedle = root and root:FindFirstChild("Rev") and root.Rev:FindFirstChild("Needle"),
		revMax = root and root:FindFirstChild("Rev") and root.Rev:GetAttribute("Max") or 7000,
		mid = root and root:FindFirstChild("Middle"),
		screen = screen,
		speedShown = 0, rpmShown = 0, steer = 0, gasV = 0, brakeV = 0, clutchV = 0, gearV = V(), hbV = 0, rightOnBrake = 0,
	}
end

for _, c in CollectionService:GetTagged("DetailedCar") do task.spawn(setup, c) end
CollectionService:GetInstanceAddedSignal("DetailedCar"):Connect(function(c) task.spawn(setup, c) end)
CollectionService:GetInstanceRemovedSignal("DetailedCar"):Connect(function(c) cars[c] = nil end)

local function approach(cur, target, rate, dt)
	local d = target - cur
	local m = rate * dt
	if math.abs(d) <= m then return target end
	return cur + math.sign(d) * m
end

---------------------------------------------------------------- posing a character (two-bone reach, works for Motor6D and AnimationConstraint rigs)
local function joint(part, name)
	local j = part and part:FindFirstChild(name)
	if not j then return nil end
	if j:IsA("Motor6D") then
		return { j = j, p0 = j.Part0, c0 = j.C0, c1 = j.C1 }
	elseif j:IsA("AnimationConstraint") and j.Attachment0 and j.Attachment1 then
		return { j = j, p0 = j.Attachment0.Parent, c0 = j.Attachment0.CFrame, c1 = j.Attachment1.CFrame }
	end
end

local rigs = {} -- [character] = rig info
local function rigOf(char)
	local r = rigs[char]
	-- (25 Nov) SeatFit can make a seated avatar smaller: the joints change size, so read them again
	if r and r.scale ~= char:GetScale() then r = nil rigs[char] = nil end
	if r ~= nil then return r or nil end
	local function limb(upName, lowName, endName, j1, j2, j3)
		local up, low, en = char:FindFirstChild(upName), char:FindFirstChild(lowName), char:FindFirstChild(endName)
		local a, b, c = joint(up, j1), joint(low, j2), joint(en, j3)
		if not (a and b and c) then return nil end
		-- lengths: joint to joint in each bone's own space
		return { a = a, b = b, c = c, lenA = (b.c0.Position - a.c1.Position).Magnitude, lenB = (c.c0.Position - b.c1.Position).Magnitude,
			dirA = (b.c0.Position - a.c1.Position).Unit, dirB = (c.c0.Position - b.c1.Position).Unit }
	end
	r = {
		RA = limb("RightUpperArm", "RightLowerArm", "RightHand", "RightShoulder", "RightElbow", "RightWrist"),
		LA = limb("LeftUpperArm", "LeftLowerArm", "LeftHand", "LeftShoulder", "LeftElbow", "LeftWrist"),
		RL = limb("RightUpperLeg", "RightLowerLeg", "RightFoot", "RightHip", "RightKnee", "RightAnkle"),
		LL = limb("LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "LeftHip", "LeftKnee", "LeftAnkle"),
	}
	if not (r.RA and r.LA and r.RL and r.LL) then rigs[char] = false return nil end
	r.scale = char:GetScale()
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

-- aim one limb so its end joint reaches `target`, bending towards `pole`
local function reach(L, target, pole)
	local A, B = L.a, L.b
	local parentCF = A.p0.CFrame
	local jf = parentCF * A.c0 -- the shoulder / hip in the world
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
	-- upper bone
	local rest = jf * A.c1:Inverse()
	local vRest = rest:VectorToWorldSpace(L.dirA)
	local up = CFrame.new(S) * rotBetween(vRest, (E - S).Unit) * CFrame.new(-S) * rest
	A.j.Transform = jf:Inverse() * up * A.c1
	-- lower bone
	local jf2 = up * B.c0
	local rest2 = jf2 * B.c1:Inverse()
	local vRest2 = rest2:VectorToWorldSpace(L.dirB)
	local T = S + dir * d
	local low = CFrame.new(E) * rotBetween(vRest2, (T - E).Unit) * CFrame.new(-E) * rest2
	B.j.Transform = jf2:Inverse() * low * B.c1
	L.c.j.Transform = CFrame.new()
end

local function occupantChar(seat)
	local h = seat and seat.Occupant
	return h and h.Parent
end

---------------------------------------------------------------- every frame
local clockT = 0
RunService.PreSimulation:Connect(function(dt)
	local camPos = camera.CFrame.Position
	local myHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	clockT -= dt
	local timeText
	if clockT <= 0 then clockT = 1; timeText = os.date("%H:%M") end
	for car, c in cars do
		if not car.Parent then cars[car] = nil continue end
		local ch = c.ch
		if (ch.Position - camPos).Magnitude > RANGE then continue end
		local driverSeat = car:FindFirstChild("DriverSeat")
		local mine = myHum and driverSeat and driverSeat.Occupant == myHum
		local function val(liveName, sharedName, default)
			local v = mine and car:GetAttribute(liveName)
			if v == nil then v = car:GetAttribute(sharedName) end
			if v == nil then v = default end
			return v
		end
		local occupied = driverSeat and driverSeat.Occupant ~= nil
		local steer = occupied and val("LiveSteer", "Steer", 0) or 0
		local gas = occupied and val("LiveGas", "Gas", 0) or 0
		local brake = occupied and val("LiveBrake", "Brake", 0) or 0
		local clutch = occupied and val("LiveClutch", "Clutch", 0) or 0
		local rpm = occupied and val("LiveRPM", "RPM", 0) or 0
		local gear = val("LiveGear", "Gear", "P")
		local hbOn = val("LiveHandbrake", "Handbrake", true)
		local engine = car:GetAttribute("EngineOn") == true
		local ind = val("LiveIndicator", "Indicator", "Off")
		-- smooth (other players' values arrive a few times a second)
		c.steer = mine and steer or approach(c.steer, steer, 4, dt)
		c.gasV = approach(c.gasV, gas, 6, dt)
		c.brakeV = approach(c.brakeV, brake, 6, dt)
		c.clutchV = approach(c.clutchV, clutch, 6, dt)
		c.hbV = approach(c.hbV, hbOn and 1 or 0, 5, dt)
		c.rightOnBrake = approach(c.rightOnBrake, (brake > 0.05 or (gas < 0.05 and c.rightOnBrake > 0.5)) and 1 or 0, 7, dt)
		-- moving parts
		if c.wheel then c.wheel.weld.C0 = c.wheel.base * CFrame.Angles(0, 0, -c.steer * math.rad(270)) end
		if c.gas then c.gas.weld.C0 = c.gas.base * CFrame.Angles(math.rad(20 * c.gasV), 0, 0) end
		if c.brake then c.brake.weld.C0 = c.brake.base * CFrame.Angles(math.rad(16 * c.brakeV), 0, 0) end
		if c.clutch then c.clutch.weld.C0 = c.clutch.base * CFrame.Angles(math.rad(18 * c.clutchV), 0, 0) end
		if c.hb then c.hb.weld.C0 = c.hb.base * CFrame.Angles(math.rad(24 * c.hbV), 0, 0) end
		-- gear change: the left hand leaves the wheel, moves the lever, and goes straight back (about 0.65 s)
		if c.lastGear == nil then c.lastGear = gear; c.shownGear = gear end
		if gear ~= c.lastGear then
			c.lastGear = gear
			if occupied and c.gear then c.shiftT = 0; c.pendingGear = gear else c.shownGear = gear end
		end
		c.handW = 0
		if c.shiftT then
			c.shiftT += dt
			local t = c.shiftT
			local function ease(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
			if t < 0.24 then c.handW = ease(t / 0.24) elseif t < 0.42 then c.handW = 1 else c.handW = 1 - ease((t - 0.42) / 0.24) end
			if t >= 0.2 and c.pendingGear then c.shownGear = c.pendingGear; c.pendingGear = nil end -- lever moves once the hand is on it
			if t >= 0.66 then c.shiftT = nil; c.handW = 0 end
		end
		if c.gear then
			-- automatic: P R N D front to back; manual: H pattern
			local gear = c.shownGear or gear
			local gx, gz = 0, 0
			local n = tonumber(gear)
			if n then
				local col = math.ceil(n / 2)
				gx = (col - 2) * 12
				gz = (n % 2 == 1) and -14 or 14
			elseif gear == "R" then gx, gz = car:GetAttribute("Transmission") == "Manual" and 24 or 0, car:GetAttribute("Transmission") == "Manual" and 14 or -6
			elseif gear == "N" then gx, gz = 0, car:GetAttribute("Transmission") == "Manual" and 0 or 2
			elseif gear == "P" then gz = -14
			else gz = 12 end -- D
			c.gearV = c.gearV:Lerp(V(gx, 0, gz), math.min(1, dt * 10))
			c.gear.weld.C0 = c.gear.base * CFrame.Angles(math.rad(c.gearV.Z), 0, math.rad(-c.gearV.X))
		end
		if c.belt then c.belt.Transparency = 1 end -- (round 49: no seatbelts)
		-- gauges
		local kmh = math.abs(ch.AssemblyLinearVelocity:Dot(ch.CFrame.LookVector))
		c.speedShown = c.speedShown + (kmh - c.speedShown) * math.min(1, dt * 8)
		c.rpmShown = c.rpmShown + ((engine and rpm or 0) - c.rpmShown) * math.min(1, dt * 10)
		if c.speedNeedle then c.speedNeedle.Rotation = -135 + 270 * math.clamp(c.speedShown / c.speedMax, 0, 1) end
		if c.revNeedle then c.revNeedle.Rotation = -135 + 270 * math.clamp(c.rpmShown / c.revMax, 0, 1) end
		if c.mid then
			local m = c.mid
			m.DigitalSpeed.Text = tostring(math.floor(c.speedShown + 0.5))
			m.Gear.Text = engine and gear or "OFF"
			local flash = (os.clock() % 0.7) < 0.35
			m.Icons.Left.TextTransparency = ((ind == "Left" or ind == "Hazard") and flash) and 0 or 0.88
			m.Icons.Right.TextTransparency = ((ind == "Right" or ind == "Hazard") and flash) and 0 or 0.88
			m.Icons.Handbrake.TextTransparency = hbOn and 0 or 0.88
			m.Icons.Belt.TextTransparency = 1 -- (round 49: no seatbelts)
			m.Icons.Engine.TextTransparency = engine and 0.88 or 0
			m.Parent.BackgroundColor3 = engine and Color3.fromRGB(8, 8, 10) or Color3.fromRGB(4, 4, 5)
		end
		if c.screen then
			local bg = c.screen:FindFirstChildOfClass("Frame")
			if bg then
				if timeText and bg:FindFirstChild("Clock") then bg.Clock.Text = timeText end
				if bg:FindFirstChild("ScreenSpeed") then bg.ScreenSpeed.Text = math.floor(c.speedShown + 0.5) .. " km/h" end
			end
		end

		-- people: driver's hands on the wheel, feet on the pedals; passenger relaxed
		local base = ch.CFrame
		local up, fwd, right = base.UpVector, base.LookVector, base.RightVector
		local dchar = occupantChar(driverSeat)
		local r = dchar and rigOf(dchar)
		if r and c.wheel then
			local hub = c.wheel.part.CFrame
			local R = 0.66
			local turn = math.clamp(-c.steer * math.rad(270), -math.rad(95), math.rad(95))
			-- (25 Nov) how far out the door is beside the wheel (worked out once per car). In narrow cars the wheel
			-- sits close to the door, so the outer hand moves up the rim until it's inside the car
			if c.doorX == nil then
				c.doorX = math.huge
				local list = {}
				local body = car:FindFirstChild("Body")
				if body then for _, q in body:GetDescendants() do if q:IsA("BasePart") and q.Transparency < 0.95 then table.insert(list, q) end end end
				local rp = RaycastParams.new()
				rp.FilterType = Enum.RaycastFilterType.Include
				rp.FilterDescendantsInstances = list
				local hl = base:PointToObjectSpace(hub.Position)
				local sgn = hl.X >= 0 and 1 or -1
				c.doorSign = sgn
				for _, dy in { 0, -0.4, -0.8, -1.2 } do
					local h = workspace:Raycast(base:PointToWorldSpace(V(sgn * 12, hl.Y + dy, hl.Z)), -right * sgn * 12, rp)
					if h then
						local hx = base:PointToObjectSpace(h.Position).X * sgn
						if hx >= math.abs(hl.X) + 0.3 then c.doorX = hx break end
					end
				end
			end
			local limit = c.doorX - 0.45 * dchar:GetScale()
			for _, side in { { r.RA, -1 }, { r.LA, 1 } } do
				-- grip at "10 and 2" (60 degrees from the top), turning with the wheel a bit
				local grip
				for _, deg in { 78, 64, 50, 36, 22 } do
					grip = (hub * CFrame.Angles(0, 0, side[2] * math.rad(deg) + turn * 0.6) * CFrame.new(0, R, 0.12)).Position
					if base:PointToObjectSpace(grip).X * c.doorSign <= limit then break end
				end
				-- (25 Nov) elbows point down and only a little outwards, so they stay inside the door
				local pole = -up * 0.8 - fwd * 0.2 + right * (side[2] == -1 and 1 or -1) * 0.05
				if side[1] == r.LA and c.handW > 0 and c.gear then
					-- hand on the gear knob (top of the lever)
					local lever = c.gear.part
					local knob = (lever.CFrame * CFrame.new(0, lever.Size.Y / 2 + 0.08, 0)).Position + up * 0.1
					grip = grip:Lerp(knob, c.handW)
					pole = pole:Lerp(-up * 0.6 - right * 0.8, c.handW)
				end
				reach(side[1], grip, pole)
			end
			if c.gas and c.brake then
				local function padPoint(m) return (m.part.CFrame * CFrame.new(0, 0.05, 0.3)).Position + up * 0.3 end
				local rf = padPoint(c.gas):Lerp(padPoint(c.brake), c.rightOnBrake)
				reach(r.RL, rf, up + fwd * 0.6)
				local lp = c.clutch and padPoint(c.clutch) or (c.footRest and (c.footRest.Position + up * 0.4 - fwd * -0.2))
				if lp then reach(r.LL, lp, up + fwd * 0.6) end
			end
		end
		-- passengers (front and the 2 back seats): hands in the lap, feet forward. (25 Nov: the back seats too - the
		-- default sitting pose let their arms hang straight down through the doors of narrow cars; elbows tucked in)
		for _, sn in { "PassengerSeat", "RearSeatLeft", "RearSeatRight" } do
			local pseat = car:FindFirstChild(sn)
			local pchar = occupantChar(pseat)
			local pr = pchar and rigOf(pchar)
			if pr then
				local s = pseat.CFrame
				local k = pchar:GetScale()
				reach(pr.RA, (s * CFrame.new(0.4 * k, 0.9 * k, -0.9 * k)).Position, -up - fwd * 0.3 + right * 0.2)
				reach(pr.LA, (s * CFrame.new(-0.4 * k, 0.9 * k, -0.9 * k)).Position, -up - fwd * 0.3 - right * 0.2)
				reach(pr.RL, (s * CFrame.new(0.45 * k, 0.3 * k, -2.3 * k)).Position, up + fwd * 0.6)
				reach(pr.LL, (s * CFrame.new(-0.45 * k, 0.3 * k, -2.3 * k)).Position, up + fwd * 0.6)
			end
		end
	end
end)
