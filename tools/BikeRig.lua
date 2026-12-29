-- BikeRig (Developer tool, 4 Dec 2026): turns a bike built by BikeBuilder into a rideable bike for BikeServer /
-- BikeClient.
--   require(game.ServerStorage.DevTools.BikeRig:Clone()).rig(model, frame) -> model (keep it in ServerStorage.PlayerBikes)
-- What it makes (frame: origin between the axles, X forward, Y up, Z right):
--   Chassis   invisible box carrying all the mass; everything else is massless and welded to it
--   SteerRoot on the steering axis (Motor6D "Steer" from the Chassis): fork, bars, headlight, front wheel turn with it
--   FrontHub / RearHub on the axles (Motor6D "FrontSpin" / "RearSpin"): tyre, rim and disc spin
--   DriverSeat a VehicleSeat on the saddle (its Throttle / Steer are the rider's controls on every device)
--   Core attachment + AlignOrientation "Balance", LinearVelocity "Drive", VectorForce "Hover" (off until ridden)
--   attributes: GripL/GripR (SteerRoot space), PegL/PegR (Chassis space), Wheelbase, WheelRadius, FrameOffset
local R = {}
local V = Vector3.new

local FRONT_SPIN = { "TireCB350Front", "RimsFront", "DiskFront__GB350BrakeDisk", "DiskFront__HexBoltSteel" }
local REAR_SPIN = { "TireCB350Rear", "RimsRear", "DiskRear__GB350BrakeDisk", "DiskRear__HexBoltSteel" }
local STEER = { "AxleClamp", "ForkInner", "ForkOuter", "ForkCap", "TopClamp", "LowerClamp", "Calliper", "HL_", "_Handlebar__",
	"Grips", "HandlebarEndCaps", "KnuckleGuards", "ControllerRS", "Retopo_node_5892", "Cylinder846", "_Gauge", "GaugeNumber",
	"FenderFront", "BlinkersFront", "HeadlightGlass", "_Headlight__", "DiskFront", "Object94611" }
local function has(name, list) for _, p in list do if name:find(p, 1, true) then return true end end return false end

local function inv(name, cf, size, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Transparency = 1
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.Anchored = false
	p.Parent = parent
	return p
end
local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = a, b
	w.Parent = b
end
local function motor(name, p0, p1)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0, m.Part1 = p0, p1
	m.C0 = p0.CFrame:ToObjectSpace(p1.CFrame)
	m.C1 = CFrame.new()
	m.Parent = p0
	return m
end

-- k: the size the bike was scaled to (BikeBuilder's model is 1.0; in the game it's 0.8 since 4 Dec evening, creator:
-- "the player seems so much bigger compared to the size of the bike". At 0.8 a Roblox rider's height to the
-- wheelbase is about the same as a real rider on a real XSR155; at 0.64 the rider looked far too big)
-- opts (all optional): riderX / passX = where the two seats are along the bike (in base-size units, default -1.4 / -3.3),
-- riderLean / passLean = how far each leans forward from the hips (degrees; BikeServer reads them)
function R.rig(m, F, k, opts)
	k = k or 1
	opts = opts or {}
	local rx, px = opts.riderX or -1.4, opts.passX or -3.3
	if opts.riderLean then m:SetAttribute("RiderLean", opts.riderLean) end
	if opts.passLean then m:SetAttribute("PassLean", opts.passLean) end
	-- everything visual: unanchored, massless, no collisions (the Chassis box does the colliding)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Massless = true
		elseif d:IsA("WeldConstraint") or d:IsA("Weld") or d:IsA("Motor6D") then
			d:Destroy()
		end
	end
	local chassisCF = F * CFrame.new(-0.2 * k, 0.9 * k, 0)
	local ch = inv("Chassis", chassisCF, V(7.4, 1.5, 1.3) * k, m)
	ch.CanCollide = true
	ch.CanQuery = true
	ch.Massless = false
	ch.CustomPhysicalProperties = PhysicalProperties.new(0.6, 0.05, 0.1, 100, 1)
	m.PrimaryPart = ch
	-- steering axis: through the axle side of the fork tubes, about 25° back from upright
	local dirUp = V(-0.47, 1, 0).Unit
	local axle = V(3.21, 0, 0) * k
	local top = axle + dirUp * 3.0 * k
	local steerCF = F * CFrame.fromMatrix(top, dirUp:Cross(V(0, 0, 1)).Unit, dirUp) -- X forward, Y up the steering axis, Z right
	local steer = inv("SteerRoot", steerCF, V(0.2, 0.2, 0.2), m)
	local fHub = inv("FrontHub", F * CFrame.new(axle), V(0.2, 0.2, 0.2), m)
	local rHub = inv("RearHub", F * CFrame.new(-3.21 * k, 0, 0), V(0.2, 0.2, 0.2), m)
	-- the side stand, turned out a little so its foot meets the ground with the bike leaning 9° onto it
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Name:find("SideStand") then
			local pivot = F * CFrame.new(V(-0.9, -0.15, -0.42) * k)
			d.CFrame = pivot * CFrame.Angles(math.rad(9), 0, 0) * pivot:ToObjectSpace(d.CFrame)
		end
	end
	motor("Steer", ch, steer)
	motor("FrontSpin", steer, fHub)
	motor("RearSpin", ch, rHub)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d ~= ch and d ~= steer and d ~= fHub and d ~= rHub then
			local n = d.Name
			if has(n, FRONT_SPIN) then weld(fHub, d)
			elseif has(n, REAR_SPIN) then weld(rHub, d)
			elseif has(n, STEER) then weld(steer, d)
			else weld(ch, d) end
			if n:find("SideStand") then d:SetAttribute("Stand", true) end
		end
	end
	-- the seat, on the saddle, facing forward
	-- (its top is the saddle's top where the rider sits; BikeServer lowers the rider onto it)
	local seatPos = (F * CFrame.new(rx * k, 2.3 * k - 0.1, 0)).Position
	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriverSeat"
	seat.Size = V(1.2, 0.2, 1.3)
	seat.CFrame = CFrame.lookAt(seatPos, seatPos + F.XVector, F.YVector)
	seat.Transparency = 1
	seat.CanCollide = false
	seat.CanTouch = false -- no sitting by bumping into it: the Ride prompt seats the owner
	seat.Massless = true
	seat.HeadsUpDisplay = false
	seat.MaxSpeed = 0
	seat.Torque = 0
	seat.Parent = m
	weld(ch, seat)
	-- physics (BikeClient switches these on for the rider)
	local core = Instance.new("Attachment")
	core.Name = "Core"
	core.Parent = ch
	local ao = Instance.new("AlignOrientation")
	ao.Name = "Balance"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = core
	ao.Responsiveness = 35
	ao.MaxTorque = 5e7
	ao.MaxAngularVelocity = math.huge
	ao.Enabled = false
	ao.Parent = ch
	local lv = Instance.new("LinearVelocity")
	lv.Name = "Drive"
	lv.Attachment0 = core
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis = V(1, 0, 0)
	lv.SecondaryTangentAxis = V(0, 0, 1)
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.MaxForce = 0
	lv.Enabled = false
	lv.Parent = ch
	local vf = Instance.new("VectorForce")
	vf.Name = "Hover"
	vf.Attachment0 = core
	vf.RelativeTo = Enum.ActuatorRelativeTo.World
	vf.ApplyAtCenterOfMass = true
	vf.Force = Vector3.zero
	vf.Enabled = false
	vf.Parent = ch
	-- where hands and feet go (the grips move with the bars)
	local grips = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Name:find("Grips") then table.insert(grips, d) end
	end
	local gx, gy, gz = 1.05 * k, 3.2 * k, 1.45 * k
	if #grips > 0 then
		local g = F:ToObjectSpace(grips[1].CFrame).Position
		gx, gy = g.X, g.Y
	end
	m:SetAttribute("GripL", steerCF:PointToObjectSpace(F:PointToWorldSpace(V(gx, gy, -gz))))
	m:SetAttribute("GripR", steerCF:PointToObjectSpace(F:PointToWorldSpace(V(gx, gy, gz))))
	-- feet: on the pegs, the ball of the foot over the gear lever (left) and the brake pedal (right)
	m:SetAttribute("PegL", chassisCF:PointToObjectSpace(F:PointToWorldSpace(V(-0.72, 0.02, -1.02) * k)))
	m:SetAttribute("PegR", chassisCF:PointToObjectSpace(F:PointToWorldSpace(V(-0.72, 0.02, 1.02) * k)))
	-- the same points as attachments, for the rider's IKControls (BikeServer): hands, feet, elbows and knees
	local function att(name, parent, worldPos)
		local a = Instance.new("Attachment")
		a.Name = name
		a.Parent = parent
		a.WorldCFrame = CFrame.fromMatrix(worldPos, F.XVector, F.YVector)
		return a
	end
	att("IK_GripL", steer, F:PointToWorldSpace(V(gx, gy, -gz)))
	att("IK_GripR", steer, F:PointToWorldSpace(V(gx, gy, gz)))
	-- (creator: "the hands are not holding onto the handlebar. it just sort of goes through it") the grips are
	-- turned so a hand matched to them (BikeServer: Transform IK) sits over the bar like a fist round it: fingers
	-- forward and down over the front of the bar, the bar running through the hand
	-- (a hand's grip attachment: LookVector = along the fingers, -RightVector = out of the palm on the right hand,
	-- mirrored on the left; checked by eye in Studio)
	for _, n in { "IK_GripL", "IK_GripR" } do
		local a = steer[n]
		local p = a.WorldPosition
		local L = (F.XVector - F.YVector * 0.6).Unit -- fingers: forward and down over the front of the bar
		local X = (F.YVector - L * F.YVector:Dot(L)).Unit * (n == "IK_GripL" and -1 or 1) -- palm down onto the bar
		local Z = -L
		a.WorldCFrame = CFrame.fromMatrix(p, X, Z:Cross(X), Z)
	end
	att("IK_PegL", ch, F:PointToWorldSpace(V(-0.72, 0.02, -1.02) * k))
	att("IK_PegR", ch, F:PointToWorldSpace(V(-0.72, 0.02, 1.02) * k))
	-- elbows: a little out, back and down from the grips, like holding the bars relaxed (a pole further down than
	-- this stopped the hands reaching the grips on the bigger bike); knees: forward against the tank
	att("IK_ElbowL", ch, F:PointToWorldSpace(V(gx - 1.1 * k, gy - 0.75 * k, -(gz + 1.25 * k))))
	att("IK_ElbowR", ch, F:PointToWorldSpace(V(gx - 1.1 * k, gy - 0.75 * k, gz + 1.25 * k)))
	att("IK_KneeL", ch, F:PointToWorldSpace(V(1.2, 2.0, -1.2) * k))
	att("IK_KneeR", ch, F:PointToWorldSpace(V(1.2, 2.0, 1.2) * k))
	-- (4 Dec, creator: "there should be a passenger seat") the back half of the saddle: a plain Seat, feet on the
	-- passenger pegs, hands holding the rider's waist
	local pPos = (F * CFrame.new(px * k, 2.4 * k - 0.1, 0)).Position -- far enough back that the two don't overlap
	local pseat = Instance.new("Seat")
	pseat.Name = "PassengerSeat"
	pseat.Size = V(1.3, 0.2, 2.8) -- wide across the bike, so walking up to its side sits you down (like a car seat)
	pseat.CFrame = CFrame.lookAt(pPos, pPos + F.XVector, F.YVector)
	pseat.Transparency = 1
	pseat.CanCollide = false
	pseat.CanTouch = true -- (creator: "the passenger just walks onto the bike and sits there ... same as for cars")
	pseat.Massless = true
	pseat.Parent = m
	weld(ch, pseat)
	att("IK_PPegL", ch, F:PointToWorldSpace(V(-2.15, 0.62, -1.05) * k))
	att("IK_PPegR", ch, F:PointToWorldSpace(V(-2.15, 0.62, 1.05) * k))
	att("IK_PHandL", ch, F:PointToWorldSpace(V(rx - 0.45, 3.15, -0.78) * k))
	att("IK_PHandR", ch, F:PointToWorldSpace(V(rx - 0.45, 3.15, 0.78) * k))
	att("IK_PElbowL", ch, F:PointToWorldSpace(V(-2.9, 2.5, -1.9) * k))
	att("IK_PElbowR", ch, F:PointToWorldSpace(V(-2.9, 2.5, 1.9) * k))
	att("IK_PKneeL", ch, F:PointToWorldSpace(V(-1.6, 2.1, -1.4) * k))
	att("IK_PKneeR", ch, F:PointToWorldSpace(V(-1.6, 2.1, 1.4) * k))
	m:SetAttribute("Wheelbase", 6.42 * k)
	m:SetAttribute("WheelRadius", 1.48 * k)
	m:SetAttribute("FrameOffset", V(0.2, -0.9, 0) * k) -- chassis -> frame origin (between the axles)
	m:SetAttribute("TopSpeed", 118) -- km/h (1 stud/s = 1 km/h in this game)
	m:SetAttribute("MaxLean", 42)
	return m
end

return R