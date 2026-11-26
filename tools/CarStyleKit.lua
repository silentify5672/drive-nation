-- CarStyleKit: the "built from parts" detailed car for the car-style trial (developer tool used by Claude).
-- Same size as the current C1 car (6.4 wide, 13.4 long, axles at z = +-4, wheel radius 1.6, right-hand drive),
-- so the winning style can later go straight onto the drivable chassis.
-- Local axes: -Z = front, +X = right. y = 0 is the chassis centre; the ground is at y = -1.8.
-- K.build(parent, cframeOfCentre, paintColour) -> Model  (made-up brand "Nippa", model "Pico")
local K = {}
local V = Vector3.new
local rgb = Color3.fromRGB

function K.build(parent, origin, paint)
	paint = paint or rgb(196, 34, 44)
	local m = Instance.new("Model")
	m.Name = "PartsCar_NippaPico"
	local function P(name, size, cf, color, mat, cls, extra)
		local p = Instance.new(cls or "Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.Size = size
		p.CFrame = origin * cf
		p.Color = color
		p.Material = mat or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if extra then for k, v in extra do p[k] = v end end
		p.Parent = m
		return p
	end
	local function cyl(name, len, d, cf, color, mat, extra)
		local p = P(name, V(len, d, d), cf, color, mat, "Part", extra)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local BODY = Enum.Material.SmoothPlastic
	local GLASS = rgb(30, 38, 48)
	local TRIM = rgb(28, 28, 32)
	local CHROME = rgb(190, 194, 200)
	local glassProps = { Transparency = 0.35, Reflectance = 0.15 }
	local CF = CFrame.new
	local Y180 = CFrame.Angles(0, math.pi, 0)

	---------------- body shell
	P("Body", V(6.2, 1.9, 11.6), CF(0, -0.05, 0.05), paint, BODY)
	-- rounded front and rear ends (half cylinders lying across the car)
	cyl("BodyNose", 5.0, 1.9, CF(0, -0.05, -5.8), paint, BODY)
	cyl("BodyTail", 5.0, 1.9, CF(0, -0.05, 5.85), paint, BODY)
	-- rounded side corners (vertical cylinders at the 4 corners)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			cyl("BodyCorner", 1.9, 1.2, CF(sx * 2.7, -0.05, sz * (sz < 0 and 5.75 or 5.85)) * CFrame.Angles(0, 0, math.pi / 2), paint, BODY)
		end
	end
	-- shoulder (belt line) above the body, from the windscreen back
	P("Shoulder", V(5.9, 0.55, 8.7), CF(0, 1.17, 1.45), paint, BODY)
	-- bonnet: a gentle slope up to the windscreen
	P("Bonnet", V(5.9, 0.55, 3.6), CF(0, 1.17, -4.4), paint, BODY, "WedgePart")
	P("BonnetCrease", V(0.06, 0.02, 3.2), CF(-1.4, 1.2, -4.4) * CFrame.Angles(math.rad(-8.5), 0, 0), TRIM)
	P("BonnetCrease", V(0.06, 0.02, 3.2), CF(1.4, 1.2, -4.4) * CFrame.Angles(math.rad(-8.5), 0, 0), TRIM)

	---------------- glasshouse
	local ws = P("Windscreen", V(5.5, 2.25, 2.3), CF(0, 2.57, -1.45), GLASS, Enum.Material.Glass, "WedgePart", glassProps)
	P("Roof", V(5.6, 0.32, 5.1), CF(0, 3.86, 2.1), paint, BODY)
	P("RoofTop", V(5.2, 0.12, 4.6), CF(0, 4.07, 2.1), paint, BODY)
	for _, sx in { -1, 1 } do
		P("RoofRail", V(0.18, 0.16, 4.4), CF(sx * 2.45, 4.15, 2.1), TRIM, Enum.Material.Metal)
		-- side windows with pillars
		P("SideGlassFront", V(0.12, 2.1, 2.4), CF(sx * 2.8, 2.5, 0.75), GLASS, Enum.Material.Glass, "Part", glassProps)
		P("SideGlassRear", V(0.12, 2.1, 2.2), CF(sx * 2.8, 2.5, 3.35), GLASS, Enum.Material.Glass, "Part", glassProps)
		P("BPillar", V(0.16, 2.2, 0.35), CF(sx * 2.8, 2.5, 2.0), TRIM)
		P("CPillar", V(0.2, 2.2, 0.9), CF(sx * 2.75, 2.5, 4.75), paint, BODY)
		P("WindowTrim", V(0.14, 0.08, 5.0), CF(sx * 2.84, 1.47, 2.05), CHROME, Enum.Material.Metal)
		-- A pillar along the windscreen edge
		local a0, a1 = V(sx * 2.75, 1.45, -2.6), V(sx * 2.75, 3.7, -0.35)
		P("APillar", V(0.3, 0.3, (a1 - a0).Magnitude), CFrame.lookAt((a0 + a1) / 2, a1), TRIM)
	end
	-- tailgate glass, leaning backwards
	P("RearGlass", V(5.3, 2.0, 1.1), CF(0, 2.65, 5.15) * Y180, GLASS, Enum.Material.Glass, "WedgePart", glassProps)
	P("Spoiler", V(5.3, 0.22, 0.8), CF(0, 3.95, 4.95), paint, BODY)
	P("BrakeLight3", V(1.4, 0.1, 0.1), CF(0, 3.85, 5.36), rgb(200, 20, 20), Enum.Material.Neon)

	---------------- front
	P("BumperFront", V(6.3, 0.75, 0.7), CF(0, -0.75, -6.45), TRIM)
	P("Grille", V(3.0, 0.55, 0.12), CF(0, 0.15, -6.65), rgb(18, 18, 22), Enum.Material.DiamondPlate)
	P("GrilleTrim", V(3.1, 0.07, 0.14), CF(0, 0.45, -6.66), CHROME, Enum.Material.Metal)
	P("LowerIntake", V(3.6, 0.35, 0.1), CF(0, -0.8, -6.82), rgb(14, 14, 16))
	for _, sx in { -1, 1 } do
		P("Headlight", V(1.35, 0.5, 0.25), CF(sx * 2.25, 0.5, -6.45) * CFrame.Angles(0, sx * math.rad(-14), 0), rgb(220, 232, 245), Enum.Material.Glass, "Part", { Reflectance = 0.3 })
		P("DRL", V(1.2, 0.08, 0.1), CF(sx * 2.25, 0.3, -6.58) * CFrame.Angles(0, sx * math.rad(-14), 0), rgb(240, 248, 255), Enum.Material.Neon)
		P("FogLight", V(0.5, 0.25, 0.1), CF(sx * 2.4, -0.75, -6.82), rgb(230, 230, 210), Enum.Material.Neon)
	end
	P("PlateFront", V(2.6, 0.55, 0.06), CF(0, -0.25, -6.84), rgb(245, 245, 245))
	P("Badge", V(0.5, 0.3, 0.06), CF(0, 0.15, -6.73), CHROME, Enum.Material.Metal)

	---------------- rear
	P("BumperRear", V(6.3, 0.75, 0.7), CF(0, -0.75, 6.55), TRIM)
	P("Diffuser", V(3.4, 0.25, 0.3), CF(0, -1.1, 6.75), rgb(14, 14, 16))
	cyl("Exhaust", 0.6, 0.4, CF(-1.9, -1.05, 6.85) * CFrame.Angles(0, math.pi / 2, 0), CHROME, Enum.Material.Metal)
	for _, sx in { -1, 1 } do
		P("TailLight", V(1.2, 0.75, 0.25), CF(sx * 2.4, 0.75, 6.55), rgb(170, 18, 24), Enum.Material.Glass, "Part", { Reflectance = 0.2 })
		P("TailLightGlow", V(1.0, 0.12, 0.08), CF(sx * 2.4, 0.95, 6.69), rgb(255, 40, 40), Enum.Material.Neon)
		P("ReverseLight", V(0.35, 0.3, 0.08), CF(sx * 2.0, 0.55, 6.69), rgb(240, 240, 240), Enum.Material.Neon)
	end
	P("PlateRear", V(2.6, 0.55, 0.06), CF(0, 0.3, 6.92), rgb(250, 210, 40))
	P("TailgateHandle", V(1.2, 0.12, 0.08), CF(0, 0.8, 6.9), CHROME, Enum.Material.Metal)
	-- plate text (made-up)
	for _, pl in { m.PlateFront, m.PlateRear } do
		local g = Instance.new("SurfaceGui")
		g.Face = pl == m.PlateFront and Enum.NormalId.Front or Enum.NormalId.Back
		g.PixelsPerStud = 60
		g.Parent = pl
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Text = "DN24 PCO"
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.TextColor3 = rgb(20, 20, 20)
		t.Parent = g
	end

	---------------- sides
	for _, sx in { -1, 1 } do
		P("SideSkirt", V(0.2, 0.35, 5.0), CF(sx * 3.12, -0.9, 0.1), TRIM)
		P("DoorLine", V(0.04, 2.2, 0.06), CF(sx * 3.11, 0.3, -1.6), rgb(90, 20, 24))
		P("DoorLine", V(0.04, 2.2, 0.06), CF(sx * 3.11, 0.3, 2.0), rgb(90, 20, 24))
		P("DoorLine", V(0.04, 2.2, 0.06), CF(sx * 3.11, 0.3, 4.2), rgb(90, 20, 24))
		P("Handle", V(0.08, 0.14, 0.6), CF(sx * 3.13, 0.95, 0.9), CHROME, Enum.Material.Metal)
		P("Handle", V(0.08, 0.14, 0.6), CF(sx * 3.13, 0.95, 3.4), CHROME, Enum.Material.Metal)
		P("SideCrease", V(0.04, 0.06, 9.5), CF(sx * 3.11, 0.55, 0.2), CHROME, Enum.Material.Metal)
		-- mirror on a small arm
		P("MirrorArm", V(0.5, 0.15, 0.2), CF(sx * 3.05, 1.55, -1.95), TRIM)
		local mh = P("Mirror", V(0.75, 0.5, 0.35), CF(sx * 3.45, 1.7, -1.9), paint, BODY)
		P("MirrorGlass", V(0.6, 0.38, 0.04), CF(sx * 3.45, 1.7, -1.71), rgb(160, 180, 200), Enum.Material.Glass, "Part", { Reflectance = 0.6 })
		P("Indicator", V(0.06, 0.1, 0.4), CF(sx * 3.69, 1.65, -1.9), rgb(255, 160, 30), Enum.Material.Neon)
		-- wheel arches (dark rings around the wheels)
		for _, az in { -4, 4 } do
			cyl("Arch", 0.1, 3.75, CF(sx * 3.12, -0.2, az), rgb(22, 22, 24))
		end
	end

	---------------- wheels: tyre, alloy rim with 5 spokes, centre cap, brake disc
	for _, sx in { -1, 1 } do
		for _, az in { -4, 4 } do
			local c = CF(sx * 2.62, -0.2, az)
			cyl("Tyre", 1.2, 3.2, c, rgb(24, 24, 26), Enum.Material.Fabric)
			cyl("TyreWall", 1.24, 2.5, c, rgb(36, 36, 38), BODY)
			cyl("Rim", 1.26, 2.25, c, rgb(200, 204, 210), Enum.Material.Metal, { Reflectance = 0.15 })
			cyl("RimDish", 1.28, 1.7, c, rgb(60, 62, 68), Enum.Material.Metal)
			for k = 0, 4 do
				local a = k * (2 * math.pi / 5)
				P("Spoke", V(0.12, 0.28, 1.0), c * CFrame.new(sx * 0.62, 0, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 0.5, 0) * CFrame.Angles(math.pi / 2, 0, 0), rgb(205, 209, 215), Enum.Material.Metal)
			end
			cyl("CentreCap", 1.32, 0.5, c, rgb(40, 40, 46), Enum.Material.Metal)
			cyl("BrakeDisc", 0.2, 1.9, c * CFrame.new(-sx * 0.2, 0, 0), rgb(120, 120, 126), Enum.Material.Metal)
		end
	end

	---------------- interior (for the first-person view)
	local DASH = rgb(34, 34, 38)
	P("Dashboard", V(5.4, 0.7, 1.0), CF(0, 1.55, -1.9), DASH)
	P("DashTop", V(5.4, 0.12, 1.4), CF(0, 1.95, -2.1), rgb(26, 26, 30), Enum.Material.Fabric)
	P("Cluster", V(1.4, 0.5, 0.2), CF(1.3, 1.75, -1.45), rgb(10, 10, 12))
	for _, gx in { 1.0, 1.6 } do
		cyl("Gauge", 0.05, 0.38, CF(gx, 1.75, -1.33) * CFrame.Angles(0, math.pi / 2, 0), rgb(240, 240, 240), Enum.Material.Neon, { Transparency = 0.3 })
	end
	P("Screen", V(1.1, 0.65, 0.08), CF(0, 2.15, -1.7) * CFrame.Angles(math.rad(-12), 0, 0), rgb(40, 110, 170), Enum.Material.Neon, "Part", { Transparency = 0.2 })
	P("CentreConsole", V(0.8, 0.7, 2.6), CF(0, 0.75, -0.3), DASH)
	P("GearLever", V(0.15, 0.5, 0.15), CF(0, 1.3, -0.4), rgb(20, 20, 20))
	local swc = CF(1.3, 1.85, -1.15) * CFrame.Angles(math.rad(-22), 0, 0)
	cyl("SteeringRim", 0.14, 1.35, swc * CFrame.Angles(0, math.pi / 2, 0), rgb(22, 22, 24))
	cyl("SteeringCentre", 0.2, 0.5, swc * CFrame.Angles(0, math.pi / 2, 0) * CFrame.new(0.05, 0, 0), rgb(50, 50, 56))
	for _, sx in { -1, 1 } do
		local seat = rgb(48, 48, 54)
		P("SeatBase", V(1.8, 0.45, 1.8), CF(sx * 1.3, 0.75, 0.4), seat, Enum.Material.Fabric)
		P("SeatBack", V(1.8, 2.0, 0.4), CF(sx * 1.3, 1.85, 1.35) * CFrame.Angles(math.rad(-12), 0, 0), seat, Enum.Material.Fabric)
		P("Headrest", V(1.0, 0.6, 0.35), CF(sx * 1.3, 3.1, 1.6), seat, Enum.Material.Fabric)
		P("DoorCard", V(0.15, 1.1, 4.8), CF(sx * 2.85, 1.0, 1.4), rgb(60, 58, 60), Enum.Material.Fabric)
	end
	P("RearBench", V(5.0, 0.45, 1.6), CF(0, 0.75, 3.4), rgb(48, 48, 54), Enum.Material.Fabric)
	P("RearBack", V(5.0, 1.8, 0.35), CF(0, 1.8, 4.25) * CFrame.Angles(math.rad(-10), 0, 0), rgb(48, 48, 54), Enum.Material.Fabric)
	P("Floor", V(5.6, 0.1, 7.2), CF(0, 0.45, 1.2), rgb(30, 30, 32), Enum.Material.Fabric)
	P("RearViewMirror", V(0.8, 0.25, 0.1), CF(0, 3.4, -0.55), rgb(30, 30, 30))

	m.PrimaryPart = m.Body
	m.Parent = parent
	return m
end

return K
