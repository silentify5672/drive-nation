-- CarBuilder: builds a drivable car model (developer tool, used by Claude in Studio).
-- The car works with StarterPlayerScripts.CarController and ServerScriptService.CarServer.
--
-- How the wheels work:
--   Chassis --(PrismaticConstraint + SpringConstraint = suspension)--> Strut --(HingeConstraint motor)--> Wheel
--   Front wheels steer by turning their chassis "StrutAttachment" left/right.

local CollectionService = game:GetService("CollectionService")

local CarBuilder = {}

CarBuilder.Sounds = {
	Horn = "rbxassetid://130596202107609",
	IndicatorTick = "rbxassetid://9120103827",
	Engine = "rbxassetid://80317022777602",
}

-- options: name, color, transmission ("Automatic"/"Manual"), cframe (ground point, facing -Z), plate, learner (bool), groundY
-- optional size options (bigger ready-made bodies): halfBase, halfTrack, wheelRadius, wheelWidth, seatX
function CarBuilder.build(o)
	local GROUND = o.groundY or 0.2
	local R, WW = o.wheelRadius or 1.6, o.wheelWidth or 1.2
	local HALF_TRACK, HALF_BASE = o.halfTrack or 2.6, o.halfBase or 4.0
	local SEAT_X = o.seatX or 1.3
	local baseCF = o.cframe
	local car = Instance.new("Model")
	car.Name = o.name

	local attrs = {
		Transmission = o.transmission, LicenceClass = o.licenceClass or "C1",
		Gears = "3.4,2.1,1.5,1.15,0.92", ReverseRatio = 3.2,
		IdleRPM = 850, Redline = 6500, MaxSpeed = 137, Power = 105000, DragCoef = 0.022,
		Torque = 4500, BrakeTorque = 3500, DriveWheels = "Front",
		MaxSteerAngle = 40, SteerSpeedFalloff = 38, SteerRate = 3, SteerReturnRate = 4,
		WheelRadius = R, Wheelbase = HALF_BASE * 2, TrackWidth = HALF_TRACK * 2,
		SpringStiffness = 24000, SpringDamping = 1400,
	}
	for k, v in attrs do car:SetAttribute(k, v) end

	local function mk(nm, size, cf, color, mat, parent)
		local p = Instance.new("Part")
		p.Name = nm; p.Size = size; p.CFrame = cf; p.Color = color
		p.Material = mat or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = false
		p.Parent = parent or car
		return p
	end
	local function att(nm, parent, pos, orient)
		local a = Instance.new("Attachment"); a.Name = nm
		a.Position = pos or Vector3.zero; a.Orientation = orient or Vector3.zero
		a.Parent = parent; return a
	end
	local function gui(part, face, text, fg, bg)
		local g = Instance.new("SurfaceGui"); g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 50; g.Parent = part
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = bg and 0 or 1
		if bg then t.BackgroundColor3 = bg end
		t.Text = text; t.TextScaled = true; t.Font = Enum.Font.GothamBlack; t.TextColor3 = fg; t.Parent = g
	end

	local wheelY = GROUND + R
	local chassis = mk("Chassis", Vector3.new(4, 0.8, HALF_BASE * 2 + 4), baseCF * CFrame.new(0, wheelY + 0.2, 0), Color3.fromRGB(35, 35, 35))
	chassis.CustomPhysicalProperties = PhysicalProperties.new(4, 0.3, 0, 1, 1)
	car.PrimaryPart = chassis

	local lights = Instance.new("Folder"); lights.Name = "Lights"; lights.Parent = car
	local function deco(nm, size, localCF, color, mat, transp, parent)
		local p = mk(nm, size, chassis.CFrame * localCF, color, mat, parent)
		p.Massless = true; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false
		p.Transparency = transp or 0
		local w = Instance.new("WeldConstraint"); w.Part0 = chassis; w.Part1 = p; w.Parent = p
		return p
	end
	local bodyColor = o.color
	deco("LowerBody", Vector3.new(6.2, 1.8, 13), CFrame.new(0, 0.7, 0), bodyColor)
	deco("Cabin", Vector3.new(5.8, 2.4, 6.5), CFrame.new(0, 2.8, 0.8), Color3.fromRGB(150, 190, 220), Enum.Material.Glass, 0.6)
	deco("Roof", Vector3.new(6, 0.3, 6.2), CFrame.new(0, 4.15, 0.8), bodyColor)
	deco("FrontBumper", Vector3.new(6.4, 0.7, 0.4), CFrame.new(0, -0.05, -6.6), Color3.fromRGB(40, 40, 40))
	deco("RearBumper", Vector3.new(6.4, 0.7, 0.4), CFrame.new(0, -0.05, 6.6), Color3.fromRGB(40, 40, 40))
	local sw = deco("SteeringWheel", Vector3.new(0.25, 1.3, 1.3), CFrame.new(1.3, 2.0, -1.3) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, math.rad(-25)), Color3.fromRGB(25, 25, 25))
	sw.Shape = Enum.PartType.Cylinder
	local fp = deco("FrontPlate", Vector3.new(2.6, 0.6, 0.05), CFrame.new(0, 0.6, -6.82), Color3.fromRGB(245, 245, 245))
	gui(fp, Enum.NormalId.Front, o.plate, Color3.new(0, 0, 0))
	local rp = deco("RearPlate", Vector3.new(2.6, 0.6, 0.05), CFrame.new(0, 0.6, 6.82), Color3.fromRGB(250, 210, 40))
	gui(rp, Enum.NormalId.Back, o.plate, Color3.new(0, 0, 0))
	if o.learner then
		-- L-plates (learner driver), front and back
		local lf = deco("LPlate_Front", Vector3.new(1.3, 1.3, 0.05), CFrame.new(-2.1, 1.0, -6.6), Color3.new(1, 1, 1))
		gui(lf, Enum.NormalId.Front, "L", Color3.fromRGB(210, 20, 20), Color3.new(1, 1, 1))
		local lb = deco("LPlate_Rear", Vector3.new(1.3, 1.3, 0.05), CFrame.new(-2.1, 1.0, 6.6), Color3.new(1, 1, 1))
		gui(lb, Enum.NormalId.Back, "L", Color3.fromRGB(210, 20, 20), Color3.new(1, 1, 1))
	end
	local zF, zR, yL = -6.53, 6.53, 1.2
	for _, s in { -1, 1 } do
		local side = s < 0 and "Left" or "Right"
		deco("Headlight_" .. side, Vector3.new(1.4, 0.5, 0.1), CFrame.new(s * 1.9, yL, zF), Color3.fromRGB(255, 250, 215), Enum.Material.Neon, 0, lights)
		deco("TailLight_" .. side, Vector3.new(1.3, 0.5, 0.1), CFrame.new(s * 1.9, yL, zR), Color3.fromRGB(110, 0, 0), nil, 0, lights)
		deco("ReverseLight_" .. side, Vector3.new(0.6, 0.5, 0.1), CFrame.new(s * 0.9, yL, zR), Color3.fromRGB(170, 170, 170), nil, 0, lights)
		deco("Indicator_Front" .. side, Vector3.new(0.5, 0.5, 0.1), CFrame.new(s * 2.85, yL, zF), Color3.fromRGB(110, 70, 20), nil, 0, lights)
		deco("Indicator_Rear" .. side, Vector3.new(0.5, 0.5, 0.1), CFrame.new(s * 2.85, yL, zR), Color3.fromRGB(110, 70, 20), nil, 0, lights)
		deco("Indicator_Side" .. side, Vector3.new(0.1, 0.3, 0.6), CFrame.new(s * 3.12, 1.0, -4.2), Color3.fromRGB(110, 70, 20), nil, 0, lights)
	end

	-- seats: right-hand drive
	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriverSeat"; seat.Size = Vector3.new(2, 0.6, 2)
	seat.CFrame = chassis.CFrame * CFrame.new(SEAT_X, 0.7, 0.4)
	seat.Color = Color3.fromRGB(30, 30, 30); seat.Massless = true; seat.HeadsUpDisplay = false; seat.CanCollide = false -- low seats would catch on kerbs
	seat.TopSurface = Enum.SurfaceType.Smooth; seat.Parent = car
	local w1 = Instance.new("WeldConstraint"); w1.Part0 = chassis; w1.Part1 = seat; w1.Parent = seat
	local pseat = Instance.new("Seat")
	pseat.Name = "PassengerSeat"; pseat.Size = Vector3.new(2, 0.6, 2)
	pseat.CFrame = chassis.CFrame * CFrame.new(-SEAT_X, 0.7, 0.4)
	pseat.Color = Color3.fromRGB(30, 30, 30); pseat.Massless = true; pseat.CanCollide = false
	pseat.TopSurface = Enum.SurfaceType.Smooth; pseat.Parent = car
	local w2 = Instance.new("WeldConstraint"); w2.Part0 = chassis; w2.Part1 = pseat; w2.Parent = pseat

	-- sounds
	local function sound(nm, id, vol, looped, maxDist)
		local s = Instance.new("Sound"); s.Name = nm; s.SoundId = id; s.Volume = vol; s.Looped = looped
		s.RollOffMaxDistance = maxDist or 150; s.Parent = chassis; return s
	end
	sound("Horn", CarBuilder.Sounds.Horn, 0.8, true, 250)
	sound("IndicatorTick", CarBuilder.Sounds.IndicatorTick, 0.35, false)
	sound("Engine", CarBuilder.Sounds.Engine, 0.4, true, 120)

	-- label above empty cars
	local bb = Instance.new("BillboardGui"); bb.Name = "Label"; bb.Size = UDim2.fromOffset(200, 50)
	bb.StudsOffset = Vector3.new(0, 6.5, 0); bb.MaxDistance = 80; bb.AlwaysOnTop = true; bb.Parent = chassis
	local lt = Instance.new("TextLabel"); lt.Size = UDim2.fromScale(1, 1); lt.BackgroundTransparency = 0.3
	lt.BackgroundColor3 = Color3.fromRGB(20, 20, 20); lt.TextColor3 = Color3.new(1, 1, 1)
	lt.Font = Enum.Font.GothamBold; lt.TextScaled = true
	lt.Text = (o.transmission == "Manual" and "MANUAL" or "AUTOMATIC") .. "  •  " .. (o.licenceClass or "C1")
	local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 8); corner.Parent = lt
	lt.Parent = bb

	-- wheels with suspension
	local grip = PhysicalProperties.new(1, 1.3, 0, 100, 100)
	local sprungLoad = (chassis.AssemblyMass + 10) * workspace.Gravity / 4
	local K, D = attrs.SpringStiffness, attrs.SpringDamping
	local SPRING_TOP = 2
	local function wheel(nm, x, z)
		local localPos = Vector3.new(x, -0.2, z)
		local worldCF = CFrame.new((chassis.CFrame * CFrame.new(localPos)).Position) * (baseCF - baseCF.Position)
		local wp = mk(nm, Vector3.new(WW, R * 2, R * 2), worldCF, Color3.fromRGB(25, 25, 25))
		wp.Shape = Enum.PartType.Cylinder
		wp.CustomPhysicalProperties = grip
		local hub = mk(nm .. "_Hub", Vector3.new(WW + 0.1, 1.6, 1.6), worldCF, Color3.fromRGB(190, 190, 195), Enum.Material.Metal)
		hub.Shape = Enum.PartType.Cylinder; hub.Massless = true; hub.CanCollide = false; hub.CanTouch = false; hub.CanQuery = false
		local hw = Instance.new("WeldConstraint"); hw.Part0 = wp; hw.Part1 = hub; hw.Parent = hub
		att("WheelAttachment", wp)

		local strut = mk(nm .. "_Strut", Vector3.new(0.6, 0.6, 0.6), worldCF, Color3.new(1, 1, 1))
		strut.Transparency = 1; strut.CanCollide = false; strut.CanTouch = false; strut.CanQuery = false
		strut.CustomPhysicalProperties = PhysicalProperties.new(5, 0.3, 0, 1, 1)

		local s0 = att(nm .. "_StrutAttachment", chassis, localPos, Vector3.new(0, 0, 90)) -- X axis points up
		local s1 = att("StrutAttachment", strut, Vector3.zero, Vector3.new(0, 0, 90))
		local slide = Instance.new("PrismaticConstraint"); slide.Name = "Suspension"
		slide.Attachment0 = s0; slide.Attachment1 = s1
		slide.LimitsEnabled = true; slide.LowerLimit = -0.7; slide.UpperLimit = 0.7; slide.Restitution = 0
		slide.Parent = strut
		local top = att(nm .. "_SpringTop", chassis, localPos + Vector3.new(0, SPRING_TOP, 0))
		local bottom = att("SpringBottom", strut)
		local spring = Instance.new("SpringConstraint"); spring.Name = "Spring"
		spring.Attachment0 = top; spring.Attachment1 = bottom
		spring.Stiffness = K; spring.Damping = D; spring.FreeLength = SPRING_TOP + sprungLoad / K
		spring.Visible = false
		spring.Parent = strut

		local axle = att("AxleAttachment", strut)
		local motor = Instance.new("HingeConstraint"); motor.Name = "Motor"
		motor.ActuatorType = Enum.ActuatorType.Motor
		motor.Attachment0 = axle; motor.Attachment1 = wp.WheelAttachment
		motor.MotorMaxTorque = 2500; motor.AngularVelocity = 0 -- parked
		motor.Parent = wp
		for _, solid in { chassis, seat, pseat } do
			local nc = Instance.new("NoCollisionConstraint"); nc.Name = "NoCollide_" .. solid.Name
			nc.Part0 = wp; nc.Part1 = solid; nc.Parent = wp
		end
		wp:SetAttribute("Front", z < 0)
		wp:SetAttribute("Side", x < 0 and "Left" or "Right")
	end
	wheel("Wheel_FrontLeft", -HALF_TRACK, -HALF_BASE)
	wheel("Wheel_FrontRight", HALF_TRACK, -HALF_BASE)
	wheel("Wheel_RearLeft", -HALF_TRACK, HALF_BASE)
	wheel("Wheel_RearRight", HALF_TRACK, HALF_BASE)

	CollectionService:AddTag(car, "Car")
	car.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	car.Parent = o.parent or workspace
	return car
end

return CarBuilder
