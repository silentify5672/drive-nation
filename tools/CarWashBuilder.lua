-- CarWashBuilder: rearranges the FuelUp petrol station and builds a drive-through car wash.
-- Developer tool used by Claude. Run: require(game.ServerStorage.DevTools.CarWashBuilder:Clone()).build()
--
-- Traffic flow (one way):  IN (z -552) -> east along the south side -> north up the lane behind the shop
--   -> turn left into the wash tunnel (enter at the east end) -> stop on the bay -> wash
--   -> drive straight out of the west end -> exit lane -> OUT (z -619) onto Main Road.
local M = {}

local V = Vector3.new
local SM = Enum.Material.SmoothPlastic
local X0, X1, ZC = 100, 136, -619 -- tunnel inside runs x 100..136, centred on z -619
M.BAY = V(118, 0.24, ZC)
M.GX_HOME = 132 -- gantry rests near the entrance

local function P(parent, name, size, cf, color, mat, o)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = mat or SM
	p.Anchored = true; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if o then
		if o.ghost then p.CanCollide = false; p.CanTouch = false; p.CanQuery = false end
		if o.shape then p.Shape = o.shape end
		if o.transparency then p.Transparency = o.transparency end
		if o.noShadow then p.CastShadow = false end
	end
	p.Parent = parent
	return p
end

local function text(part, face, str, color, bg, font, name)
	local g = Instance.new("SurfaceGui")
	g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 40
	g.LightInfluence = 0.2
	g.Parent = part
	local t = Instance.new("TextLabel")
	t.Name = name or "Text"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = bg and 0 or 1
	if bg then t.BackgroundColor3 = bg end
	t.Text = str; t.TextScaled = true; t.Font = font or Enum.Font.GothamBlack
	t.TextColor3 = color
	t.Parent = g
	return t
end

-- painted words on the forecourt, readable by a driver heading in direction `dir`
local function groundText(parent, name, pos, dir, str, w, l)
	local p = P(parent, name, V(w, 0.1, l), CFrame.lookAt(V(pos.X, 0.2, pos.Z), V(pos.X + dir.X, 0.2, pos.Z + dir.Z)), Color3.new(1, 1, 1), SM, { ghost = true, transparency = 1, noShadow = true })
	local t = text(p, Enum.NormalId.Top, str, Color3.fromRGB(245, 245, 245), nil, Enum.Font.GothamBold)
	return p, t
end

local function smoke(parent, name, o)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Enabled = false
	e.Color = ColorSequence.new(o.color)
	e.Size = NumberSequence.new(o.size0, o.size1)
	e.Transparency = NumberSequence.new(o.t0, 1)
	e.Lifetime = NumberRange.new(o.life * 0.7, o.life)
	e.Speed = NumberRange.new(o.speed * 0.8, o.speed)
	e.Rate = o.rate
	e.SpreadAngle = Vector2.new(o.spread or 12, o.spread or 12)
	e.Acceleration = o.accel or V(0, 0, 0)
	e.EmissionDirection = o.dir or Enum.NormalId.Bottom
	e.LightEmission = o.glow or 0.1
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.Parent = parent
	return e
end

---------------------------------------------------------------- rearrange the existing station
local function rearrange(ps)
	local R90 = CFrame.Angles(0, math.rad(90), 0)
	local function move(name, pos, sizeX)
		local p = ps:FindFirstChild(name)
		if not p then return end
		if sizeX then p.Size = V(sizeX, p.Size.Y, p.Size.Z) end
		p.CFrame = CFrame.new(pos) * R90
		return p
	end
	-- remove the old dead-end wash, old bay lines and bins
	for _, p in ps:GetChildren() do
		if p.Name:match("^Wash") or p.Name == "Brush" or p.Name == "BayLine" or p.Name == "Bin" then p:Destroy() end
	end
	-- shop: shorter (z -598..-560) and moved west (x 114..136) so cars can drive round the back
	move("ShopBody", V(125, 6.5, -579))
	ps.ShopBody.Size = V(38, 13, 22)
	move("ShopStripe", V(125, 12.9, -579))
	ps.ShopStripe.Size = V(38.2, 0.6, 22.2)
	move("ShopGlass", V(113.8, 4.3, -575), 18)
	move("ShopDoor", V(113.8, 3.8, -589))
	move("ShopSign", V(113.7, 11.2, -579), 36)
	move("ATM", V(113.7, 3, -563.5))
	move("IceFreezer", V(112.4, 2, -569))
	move("GasCage", V(112.4, 2.5, -596))
	move("RoofAC", V(125, 14.2, -585))
	for i, z in { -580.5, -578.3 } do
		P(ps, "Bin", V(1.6, 2.6, 1.6), CFrame.new(112.6, 1.3, z), i == 1 and Color3.fromRGB(40, 110, 60) or Color3.fromRGB(60, 60, 65))
	end
	-- parking bays in front of the shop
	for _, z in { -598, -588, -578, -568 } do
		P(ps, "BayLine", V(0.3, 0.1, 12), CFrame.new(105, 0.2, z) * R90, Color3.new(1, 1, 1), SM, { ghost = true, noShadow = true })
	end
	-- air & water: south edge, facing into the forecourt
	if ps:FindFirstChild("AirPost") then ps.AirPost.CFrame = CFrame.new(106, 2.5, -542.6) end
	if ps:FindFirstChild("AirSign") then ps.AirSign.CFrame = CFrame.new(106, 5.8, -542.6) end
	-- price pylon: middle of the frontage, out of the new exit lane, on a small planter
	local legs = {}
	for _, p in ps:GetChildren() do if p.Name == "PylonLeg" then table.insert(legs, p) end end
	for i, p in legs do p.CFrame = CFrame.new(18, 9, i == 1 and -582 or -588) * R90 end
	for _, n in { "PylonBrand", "PylonPrices", "PylonGlow" } do
		local p = ps:FindFirstChild(n)
		if p then p.CFrame = CFrame.new(18, p.Position.Y, -585) * R90 end
	end
	if not ps:FindFirstChild("PylonPlanter") then
		P(ps, "PylonPlanter", V(5, 0.7, 11), CFrame.new(18, 0.35, -585), Color3.fromRGB(150, 150, 145), Enum.Material.Concrete)
		P(ps, "PylonGrass", V(4.2, 0.2, 10.2), CFrame.new(18, 0.75, -585), Color3.fromRGB(80, 140, 60), Enum.Material.Grass)
	end
	-- OUT marking moves onto the exit lane
	for _, p in ps:GetChildren() do
		if p.Name == "GroundText" and math.abs(p.Position.Z + 612) < 1 then p.CFrame = p.CFrame + V(0, 0, -7) end
	end
end

---------------------------------------------------------------- the wash tunnel
local BLUE = Color3.fromRGB(30, 110, 200)
local WHITE = Color3.fromRGB(238, 240, 242)
local STEEL = Color3.fromRGB(150, 155, 162)

local function buildTunnel(cw)
	local L, Xm = X1 - X0, (X0 + X1) / 2
	-- floor, drains, guide lines
	P(cw, "Floor", V(L, 0.2, 14), CFrame.new(Xm, 0.14, ZC), Color3.fromRGB(78, 86, 98), SM, { noShadow = true })
	for i, x in { 104, 111, 125, 132 } do
		P(cw, "Drain", V(0.8, 0.05, 12), CFrame.new(x, 0.265, ZC), Color3.fromRGB(35, 35, 40), Enum.Material.DiamondPlate, { ghost = true, noShadow = true })
	end
	for _, dz in { -3.6, 3.6 } do
		P(cw, "GuideLine", V(L - 2, 0.05, 0.35), CFrame.new(Xm, 0.265, ZC + dz), Color3.fromRGB(240, 200, 40), SM, { ghost = true, noShadow = true })
	end
	-- the stop mark for the front wheels
	P(cw, "StopMark", V(0.6, 0.05, 8), CFrame.new(M.BAY.X - 4.2, 0.27, ZC), Color3.fromRGB(230, 50, 50), SM, { ghost = true, noShadow = true })
	-- north wall (solid) and south wall (blue base, big windows, white top)
	P(cw, "WallNorth", V(L, 11, 1), CFrame.new(Xm, 5.7, ZC - 7.5), WHITE)
	P(cw, "WallSouthBase", V(L, 2.8, 1), CFrame.new(Xm, 1.6, ZC + 7.5), BLUE)
	P(cw, "WallSouthTop", V(L, 2.8, 1), CFrame.new(Xm, 9.8, ZC + 7.5), WHITE)
	local glass = P(cw, "WallSouthGlass", V(L, 5.4, 0.3), CFrame.new(Xm, 5.7, ZC + 7.5), Color3.fromRGB(190, 225, 255), Enum.Material.Glass, { transparency = 0.7 })
	glass.CastShadow = false
	for x = X0 + 6, X1 - 6, 6 do
		P(cw, "Mullion", V(0.5, 5.4, 0.7), CFrame.new(x, 5.7, ZC + 7.5), BLUE)
	end
	for _, x in { X0, X1 } do
		for _, dz in { -7.5, 7.5 } do
			P(cw, "Pillar", V(1.6, 11.2, 1.6), CFrame.new(x, 5.6, ZC + dz), BLUE)
		end
	end
	-- roof with blue fascia and signs
	P(cw, "Roof", V(L + 2, 1, 18), CFrame.new(Xm, 11.7, ZC), WHITE)
	local fs = P(cw, "FasciaSouth", V(L + 2, 2, 0.4), CFrame.new(Xm, 11.4, ZC + 9.2), BLUE)
	text(fs, Enum.NormalId.Back, "FUELUP  CAR WASH", Color3.new(1, 1, 1))
	local fn = P(cw, "FasciaNorth", V(L + 2, 2, 0.4), CFrame.new(Xm, 11.4, ZC - 9.2), BLUE)
	text(fn, Enum.NormalId.Front, "FUELUP  CAR WASH", Color3.new(1, 1, 1))
	local fe = P(cw, "SignEntrance", V(0.4, 2.4, 18), CFrame.new(X1 + 1.2, 11.4, ZC), BLUE)
	text(fe, Enum.NormalId.Right, "CAR WASH  -  DRIVE IN", Color3.new(1, 1, 1))
	local fw = P(cw, "SignExit", V(0.4, 2.4, 18), CFrame.new(X0 - 1.2, 11.4, ZC), Color3.fromRGB(40, 160, 90))
	text(fw, Enum.NormalId.Left, "EXIT  -  THANK YOU!", Color3.new(1, 1, 1))
	-- inside message board at the far (exit) end, facing the driver
	local board = P(cw, "Board", V(0.4, 2.2, 10), CFrame.new(X0 + 1.2, 9.4, ZC), Color3.fromRGB(20, 20, 25))
	text(board, Enum.NormalId.Right, "DRIVE IN SLOWLY", Color3.fromRGB(80, 230, 120), Color3.fromRGB(20, 20, 25), Enum.Font.Arcade, "BoardText")
	-- entrance traffic light (outside, south of the entrance, facing arriving cars)
	P(cw, "LightPole", V(0.5, 6, 0.5), CFrame.new(X1 + 2.2, 3, ZC + 8.6), Color3.fromRGB(60, 60, 65))
	P(cw, "LightBox", V(0.9, 3, 1.4), CFrame.new(X1 + 2.2, 7.2, ZC + 8.6), Color3.fromRGB(25, 25, 28))
	P(cw, "LampRed", V(0.3, 1, 1), CFrame.new(X1 + 2.7, 7.9, ZC + 8.6), Color3.fromRGB(90, 20, 20), SM, { ghost = true, shape = Enum.PartType.Cylinder })
	P(cw, "LampGreen", V(0.3, 1, 1), CFrame.new(X1 + 2.7, 6.5, ZC + 8.6), Color3.fromRGB(40, 255, 110), Enum.Material.Neon, { ghost = true, shape = Enum.PartType.Cylinder })
	-- entrance boom barrier (raised = open). Hinge on the north side.
	P(cw, "BoomPost", V(0.9, 3.6, 0.9), CFrame.new(X1 + 2.6, 1.9, ZC - 7.6), Color3.fromRGB(240, 200, 40))
	local hinge = CFrame.new(X1 + 2.6, 3.4, ZC - 7.1)
	local boom = Instance.new("Model"); boom.Name = "Boom"; boom.Parent = cw
	boom:SetAttribute("HingeCF", hinge)
	for i = 1, 7 do
		local seg = P(boom, "Arm_" .. i, V(0.45, 0.45, 2), hinge * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.new(0, 0, (i - 0.5) * 2), i % 2 == 1 and Color3.fromRGB(220, 40, 40) or WHITE)
		seg:SetAttribute("Along", (i - 0.5) * 2)
	end
	-- invisible marker: the wash position (faces west, the way cars drive through)
	local bay = P(cw, "BayCentre", V(4, 0.2, 4), CFrame.lookAt(M.BAY, M.BAY + V(-1, 0, 0)), Color3.new(1, 0, 0), SM, { ghost = true, transparency = 1 })
	return bay
end

---------------------------------------------------------------- the moving gantry (animated on players' computers by CarWashClient)
local function buildGantry(cw)
	local g = Instance.new("Model"); g.Name = "Gantry"; g.Parent = cw
	local G = CFrame.new(M.GX_HOME, 0, ZC)
	g:SetAttribute("BuiltX", M.GX_HOME)
	local frame = Instance.new("Model"); frame.Name = "Frame"; frame.Parent = g
	local postL = P(frame, "PostL", V(0.8, 10.4, 0.8), G * CFrame.new(0, 5.4, -6.4), STEEL, Enum.Material.Metal, { ghost = true })
	local postR = P(frame, "PostR", V(0.8, 10.4, 0.8), G * CFrame.new(0, 5.4, 6.4), STEEL, Enum.Material.Metal, { ghost = true })
	P(frame, "Beam", V(0.8, 0.8, 13.6), G * CFrame.new(0, 10.6, 0), STEEL, Enum.Material.Metal, { ghost = true })
	P(frame, "MotorBox", V(1.4, 1.2, 1.4), G * CFrame.new(0, 9.4, 6.4), BLUE, SM, { ghost = true })
	P(frame, "MotorBox", V(1.4, 1.2, 1.4), G * CFrame.new(0, 9.4, -6.4), BLUE, SM, { ghost = true })
	P(frame, "Beacon", V(0.6, 0.5, 0.6), G * CFrame.new(0, 10.3, 7.1), Color3.fromRGB(120, 80, 20), SM, { ghost = true })
	local spray = P(frame, "SprayBar", V(0.35, 0.35, 12), G * CFrame.new(0.9, 9.8, 0), STEEL, Enum.Material.Metal, { ghost = true })
	local dryer = P(frame, "Dryer", V(1.4, 1.1, 11), G * CFrame.new(-1.2, 9.6, 0), Color3.fromRGB(60, 60, 70), SM, { ghost = true })
	-- particles
	smoke(spray, "Water", { color = Color3.fromRGB(175, 215, 255), size0 = 0.5, size1 = 1.4, t0 = 0.35, life = 0.6, speed = 16, rate = 140, spread = 14, accel = V(0, -40, 0) })
	smoke(spray, "Foam", { color = Color3.fromRGB(255, 215, 240), size0 = 1.2, size1 = 2.6, t0 = 0.1, life = 1.4, speed = 6, rate = 70, spread = 25, accel = V(0, -10, 0), glow = 0 })
	smoke(dryer, "Air", { color = Color3.fromRGB(240, 245, 255), size0 = 1, size1 = 3.5, t0 = 0.8, life = 0.35, speed = 26, rate = 90, spread = 10 })
	smoke(postL, "WaterSide", { color = Color3.fromRGB(175, 215, 255), size0 = 0.5, size1 = 1.3, t0 = 0.4, life = 0.4, speed = 14, rate = 60, spread = 10, accel = V(0, -30, 0), dir = Enum.NormalId.Back })
	smoke(postR, "WaterSide", { color = Color3.fromRGB(175, 215, 255), size0 = 0.5, size1 = 1.3, t0 = 0.4, life = 0.4, speed = 14, rate = 60, spread = 10, accel = V(0, -30, 0), dir = Enum.NormalId.Front })
	local snd = Instance.new("Sound")
	snd.Name = "WaterSound"; snd.SoundId = "rbxassetid://9126200774"; snd.Looped = true; snd.Volume = 0.6
	snd.RollOffMaxDistance = 90; snd.Parent = spray
	-- brushes (built retracted). Each brush model has an "Axis" CFrame attribute (relative to the gantry base)
	local function brush(name, axisLocal, vertical, len)
		local b = Instance.new("Model"); b.Name = name; b.Parent = g
		b:SetAttribute("AxisLocal", axisLocal)
		local A = G * axisLocal
		-- local frame where the spin axis is local Y
		local spinFrame = vertical and A or (A * CFrame.Angles(math.rad(90), 0, 0))
		P(b, "Core", V(len, 1.2, 1.2), spinFrame * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(230, 230, 235), SM, { ghost = true, shape = Enum.PartType.Cylinder })
		for k = 0, 7 do
			local a = k * math.pi / 4
			local col = (k % 2 == 0) and Color3.fromRGB(40, 120, 225) or Color3.fromRGB(235, 80, 140)
			P(b, "Bristle", V(0.5, len - 0.2, 1.1), spinFrame * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 1.05), col, Enum.Material.Fabric, { ghost = true })
		end
		return b
	end
	brush("BrushL", CFrame.new(0, 4.1, -5.9), true, 7)
	brush("BrushR", CFrame.new(0, 4.1, 5.9), true, 7)
	brush("BrushTop", CFrame.new(0, 9.2, 0), false, 10)
	return g
end

---------------------------------------------------------------- road markings for the one-way loop
local function markings(cw)
	local E, N, W = V(1, 0, 0), V(0, 0, -1), V(-1, 0, 0)
	groundText(cw, "Mark_ToWash1", V(92, 0, -550), E, "CAR WASH  >", 14, 3.5)
	groundText(cw, "Mark_ToWash2", V(145, 0, -575), N, "CAR WASH", 12, 3.5)
	groundText(cw, "Mark_ToWash3", V(145, 0, -593), N, "<  WASH", 10, 3.5)
	groundText(cw, "Mark_Exit", V(80, 0, ZC), W, "EXIT  >", 10, 3.5)
	groundText(cw, "Mark_NoEntry", V(94, 0, ZC), E, "NO ENTRY", 10, 3)
	groundText(cw, "Mark_OneWay", V(146, 0, -556), N, "ONE WAY", 10, 2.6)
end

function M.build()
	local ob = workspace.Town.OtherBuildings
	local ps = ob.PetrolStation
	rearrange(ps)
	local old = ob:FindFirstChild("CarWash") if old then old:Destroy() end
	local cw = Instance.new("Model"); cw.Name = "CarWash"
	cw.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	buildTunnel(cw)
	buildGantry(cw)
	markings(cw)
	cw:SetAttribute("State", "Idle")
	cw:SetAttribute("StartTime", 0)
	cw:SetAttribute("Duration", 18)
	cw:SetAttribute("CarName", "")
	cw:SetAttribute("GantryHome", M.GX_HOME)
	cw.Parent = ob
	return cw
end

return M
