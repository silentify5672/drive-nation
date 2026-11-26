-- MultiStoreyBuilder (developer tool used by Claude): the Retail Park multi-storey car park.
-- MS.build() replaces Town.RetailPark.MultiStoreyCarPark.
-- Ground + Level 1 + Level 2 (roof). Footprint x -208..-88, z -553 (road side) .. -635 (far side).
--   East ramps (ground <-> Level 1): an UP lane and a DOWN lane, 14 wide each, from the road up to the far side.
--   West ramps (Level 1 <-> Level 2): UP and DOWN lanes, 14 wide each, from the far side up to the road side.
--   Drive on the left: up lanes are on the left going up, down lanes on the left going down.
-- Headroom about 10.5 on every level.

local MS = {}
local V = Vector3.new
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

local X0, X1, ZR, ZF = -208, -88, -553, -635
local G0, L1, L2 = 0.2, 11.7, 23.2 -- floor tops
local ASPH = rgb(70, 72, 80)
local CONC = rgb(150, 150, 152)
local RAIL = rgb(178, 176, 170)
local BLUE = rgb(25, 70, 160)
local WHITE = rgb(240, 240, 240)
local YELLOW = rgb(250, 210, 40)

local model
local function part(name, size, cf, col, mat, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = col
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props or {} do p[k] = v end
	p.Parent = model
	return p
end
-- flat slab whose top is at y
local function slab(name, x0, x1, z0, z1, y, col, mat, thick)
	thick = thick or 1
	return part(name, V(math.abs(x1 - x0), thick, math.abs(z1 - z0)), CFrame.new((x0 + x1) / 2, y - thick / 2, (z0 + z1) / 2), col, mat)
end
-- a low wall from (x0,z0) to (x1,z1) standing on height y
local function wall(name, x0, z0, x1, z1, y, h, w)
	h = h or 3.2; w = w or 0.8 -- car-park walls are tall enough to stop a car
	local a, b = V(x0, y + h / 2, z0), V(x1, y + h / 2, z1)
	local L = (b - a).Magnitude
	return part(name, V(w, h, L), CFrame.lookAt((a + b) / 2, b), RAIL, Enum.Material.Concrete)
end
-- a sloping slab: top surface from (x0..x1) at (zA, yA) to (zB, yB)
local function ramp(name, x0, x1, zA, yA, zB, yB)
	local a, b = V((x0 + x1) / 2, yA, zA), V((x0 + x1) / 2, yB, zB)
	local cf = CFrame.lookAt((a + b) / 2, b)
	local L = (b - a).Magnitude + 0.6
	local p = part(name, V(math.abs(x1 - x0), 1, L), cf * CFrame.new(0, -0.5, 0), ASPH, Enum.Material.Asphalt)
	p:SetAttribute("RampAssist", true)
	return p, cf
end
-- a wall along a ramp edge
local function rampWall(name, x, zA, yA, zB, yB)
	local a, b = V(x, yA + 1.4, zA), V(x, yB + 1.4, zB)
	return part(name, V(0.7, 2.8, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), RAIL, Enum.Material.Concrete)
end
local function line(x0, z0, x1, z1, y, col)
	local a, b = V(x0, y + 0.025, z0), V(x1, y + 0.025, z1)
	local L = (b - a).Magnitude
	return part("Line", V(0.3, 0.05, L), CFrame.lookAt((a + b) / 2, b), col or WHITE, nil, { CanCollide = false, CanQuery = false })
end
local function floorText(text, x, z, y, yaw, col, w)
	local p = part("FloorText", V(w or 9, 0.05, 3.2), CFrame.new(x, y + 0.03, z) * CFrame.Angles(0, yaw, 0), ASPH, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Top; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 30; g.Parent = p
	local t = Instance.new("TextLabel"); t.BackgroundTransparency = 1; t.Size = UDim2.fromScale(1, 1); t.Font = Enum.Font.GothamBlack; t.TextScaled = true
	t.TextColor3 = col or YELLOW; t.Text = text; t.Parent = g
	return p
end
local function sign(text, cf, w, h, bg, fg)
	local p = part("Sign", V(w, h, 0.3), cf, bg or BLUE, nil, { CanCollide = false })
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui"); g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 40; g.Parent = p
		local t = Instance.new("TextLabel"); t.BackgroundTransparency = 1; t.Size = UDim2.fromScale(0.92, 0.86); t.Position = UDim2.fromScale(0.04, 0.07)
		t.Font = Enum.Font.GothamBlack; t.TextScaled = true; t.TextColor3 = fg or Color3.new(1, 1, 1); t.Text = text; t.Parent = g
	end
	return p
end
local function light(x, z, y)
	local p = part("LightPanel", V(3, 0.2, 0.8), CFrame.new(x, y - 0.1, z), rgb(250, 250, 240), Enum.Material.Neon, { CanCollide = false, CanQuery = false })
	local s = Instance.new("SurfaceLight"); s.Face = Enum.NormalId.Bottom; s.Range = 16; s.Brightness = 1.4; s.Angle = 120; s.Parent = p
end
-- bays along z: from zA to zB, bay width 11, between x0 (aisle side) and x1 (back)
local function bayRow(x0, x1, zA, zB, y)
	local n = math.floor(math.abs(zB - zA) / 11)
	local dz = zB > zA and 11 or -11
	for k = 0, n do line(x0, zA + dz * k, x1, zA + dz * k, y) end
	return n
end

function MS.build()
	local rp = workspace.Town.RetailPark
	local old = rp:FindFirstChild("MultiStoreyCarPark")
	local keep = {}
	if old then
		for _, n in { "FreeSign", "FreePost" } do local p = old:FindFirstChild(n); if p then keep[n] = p:Clone() end end
		old:Destroy()
	end
	model = Instance.new("Model")
	model.Name = "MultiStoreyCarPark"
	model.Parent = rp
	local bays = 0

	------------------------------------------------ floors
	slab("Surface", X0, X1, ZR, ZF, G0, ASPH, Enum.Material.Asphalt)
	-- Level 1: the middle, plus the far-side landings over both ramp strips
	slab("Deck", -180, -116, ZR, ZF, L1, CONC, Enum.Material.Concrete)
	slab("Deck", X0, -180, -621, ZF, L1, CONC, Enum.Material.Concrete)
	slab("Deck", -116, X1, -621, ZF, L1, CONC, Enum.Material.Concrete)
	-- Level 2 (roof): everything east of the west ramps, plus the road-side landing over them
	slab("Deck", -180, X1, ZR, ZF, L2, CONC, Enum.Material.Concrete)
	slab("Deck", X0, -180, ZR, -567, L2, CONC, Enum.Material.Concrete)

	------------------------------------------------ ramps (14-wide lanes, divider in the middle)
	-- east: ground (road side) -> Level 1 (far side). Up = west lane, down = east lane.
	ramp("RampUp_G1", -116, -102, ZR - 0.3, G0, -621, L1)
	ramp("RampDown_1G", -102, X1, ZR - 0.3, G0, -621, L1)
	for _, x in { -116, -102, X1 } do rampWall("RampRail", x, ZR, G0, -621, L1) end
	-- west: Level 1 (far side) -> Level 2 (road side). Up = east lane, down = west lane.
	ramp("RampUp_12", -194, -180, -621, L1, -567, L2)
	ramp("RampDown_21", X0, -194, -621, L1, -567, L2)
	for _, x in { X0, -194, -180 } do rampWall("RampRail", x, -621, L1, -567, L2) end
	-- ramp words and arrows
	floorText("UP ↑", -109, -560, G0, math.pi, YELLOW, 8)
	floorText("EXIT ↓", -95, -615, L1, 0, YELLOW, 8)
	floorText("UP ↑", -187, -615, L1, 0, YELLOW, 8)
	floorText("DOWN ↓", -201, -573, L2, math.pi, YELLOW, 8)
	floorText("NO ENTRY", -95, -558, G0, math.pi, rgb(230, 60, 60), 9)

	------------------------------------------------ walls and kerbs
	-- ground: keep cars out from under the low end of the east ramps
	wall("Kerb", -116, -566, -116, ZF, G0, 1.2, 0.8)
	-- Level 1 edges
	wall("Parapet", -180, ZR, -116, ZR, L1)            -- road side
	wall("Parapet", -116, ZR, -116, -621, L1)          -- beside the east ramps
	wall("Parapet", -180, ZR, -180, -621, L1)          -- beside the west ramps
	wall("Parapet", X0, ZF, X1, ZF, L1)                -- far side
	wall("Parapet", X0, -621, X0, ZF, L1); wall("Parapet", X1, -621, X1, ZF, L1)
	-- Level 2 edges
	wall("Parapet", X0, ZR, X1, ZR, L2)
	wall("Parapet", -180, ZF, X1, ZF, L2)
	wall("Parapet", X1, ZR, X1, ZF, L2)
	wall("Parapet", -180, -567, -180, ZF, L2)          -- beside the west ramps
	wall("Parapet", X0, ZR, X0, -567, L2)

	------------------------------------------------ columns (on bay back lines and edges, never in an aisle)
	for _, x in { X0 + 0.6, -148, -116, -102, X1 - 0.6 } do
		for k = 0, 5 do
			local z = ZR - 1 - k * 16.2
			local top = L2 - 1
			if x == X0 + 0.6 and z > -567 then top = L2 - 1 end
			part("Column", V(1.2, top - G0, 1.2), CFrame.new(x, (top + G0) / 2, z), RAIL, Enum.Material.Concrete)
		end
	end

	------------------------------------------------ bays (aisles: west x -180..-166 / east -130..-116, double row in the middle)
	for _, y in { G0, L1, L2 } do
		bays += bayRow(-166, -148, -567, -621, y)
		bays += bayRow(-130, -148, -567, -621, y)
		line(-148, -567, -148, -621, y)
	end
	-- ground: a row along the west wall (under the high part of the west ramps)
	bays += bayRow(-190, X0, -571, ZF + 3, G0)
	-- roof: a row over the east ramps
	bays += bayRow(-116, -98, -567, -621, L2)
	-- direction arrows on the aisles
	for _, y in { G0, L1, L2 } do
		floorText("↓", -173, -594, y, 0, WHITE, 3)
		floorText("↑", -123, -594, y, 0, WHITE, 3)
	end
	floorText("EXIT →", -150, -560, G0, 0, YELLOW, 9)

	------------------------------------------------ lights, fascia, signs
	for _, y in { L1 - 1, L2 - 1 } do
		for _, x in { -173, -148, -123 } do
			for _, z in { -565, -585, -605, -625 } do light(x, z, y) end
		end
	end
	for _, z in { -575, -595, -615 } do light(-201, z, L1 - 1) light(-187, z, L1 - 1) end
	for _, y in { L1, L2 } do
		part("Spandrel", V(X1 - X0 + 0.8, 2.2, 0.4), CFrame.new((X0 + X1) / 2, y - 0.3, ZF - 0.4), BLUE)
		part("Spandrel", V(0.4, 2.2, ZR - ZF), CFrame.new(X1 + 0.4, y - 0.3, (ZR + ZF) / 2), BLUE)
		part("Spandrel", V(0.4, 2.2, ZR - ZF), CFrame.new(X0 - 0.4, y - 0.3, (ZR + ZF) / 2), BLUE)
	end
	part("Spandrel", V(64, 2.2, 0.4), CFrame.new(-148, L1 - 0.3, ZR + 0.4), BLUE)
	local band = sign("MULTI-STOREY CAR PARK", CFrame.new(-148, L2 + 1.2, ZR + 0.5), 46, 2.4)
	band.Name = "NameBand"
	local ps = sign("P", CFrame.new(-95, L2 + 4.8, ZR + 1), 4, 4)
	ps.Name = "PSign"
	part("PSignPost", V(0.4, 3, 0.4), CFrame.new(-95, L2 + 1.5, ZR + 1), rgb(60, 60, 66), Enum.Material.Metal)
	sign("LEVEL 1", CFrame.new(-148, L1 + 7, -603) * CFrame.Angles(0, math.pi / 2, 0), 6, 1.6)
	sign("GROUND", CFrame.new(-148, G0 + 7, -603) * CFrame.Angles(0, math.pi / 2, 0), 6, 1.6)
	sign("WAY OUT", CFrame.new(-95, L1 + 7.5, -628), 7, 1.6, rgb(30, 130, 60))
	sign("IN ↑", CFrame.new(-109, G0 + 8, ZR - 1), 5, 1.6, rgb(30, 130, 60))
	sign("OUT", CFrame.new(-95, G0 + 8, ZR - 1), 5, 1.6, rgb(30, 130, 60))
	for n, p in keep do p.Parent = model end

	------------------------------------------------ the road in front reaches the whole width; old ramp mouth patch goes
	local road = rp.RetailParkRoad
	local rs = road:FindFirstChild("Surface")
	if rs then
		local xE = rs.Position.X + rs.Size.X / 2
		rs.Size = V(xE - X0, rs.Size.Y, rs.Size.Z)
		rs.CFrame = CFrame.new((xE + X0) / 2, rs.Position.Y, rs.Position.Z)
	end
	local patch = road:FindFirstChild("RampEntrance"); if patch then patch:Destroy() end
	-- minimap
	local mm = game.ReplicatedStorage:FindFirstChild("MiniMapRoads") and game.ReplicatedStorage.MiniMapRoads:FindFirstChild("RetailPark")
	if mm then
		for _, c in mm:GetChildren() do
			if c.Name == "Surface" and math.abs(c.Position.Z + 592) < 3 then
				c.Size = V(X1 - X0, c.Size.Y, ZR - ZF); c.CFrame = CFrame.new((X0 + X1) / 2, c.Position.Y, (ZR + ZF) / 2)
			elseif c.Name == "Surface" and math.abs(c.Position.Z + 545) < 3 and rs then
				c.Size = V(rs.Size.X, c.Size.Y, c.Size.Z); c.CFrame = CFrame.new(rs.Position.X, c.Position.Y, c.Position.Z)
			end
		end
	end
	return "multi-storey built, " .. bays .. " bays, " .. #model:GetChildren() .. " parts"
end

return MS
