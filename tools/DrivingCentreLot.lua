-- DrivingCentreLot (developer tool used by Claude): the driving centre's visitor car park (behind the office)
-- and the Starter & Exclusive car lot (where the old visitor car park was, next to the Spawn Plaza).
--   L.carPark()  -- builds Roads.DrivingCentre.Site.OfficeCarPark + Town.DrivingCentre.Site.OfficeCarParkDecor
--   L.lot()      -- builds the lot (see the lot section)

local L = {}
local V = Vector3.new
local ROAD_COL = Color3.fromRGB(78, 78, 84)
local LINE_COL = Color3.fromRGB(240, 240, 240)

local function part(parent, name, size, cf, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props or {} do p[k] = v end
	p.Parent = parent
	return p
end
L.part = part

-- flat road-type surface whose top is at y = 0.2 (like the town's roads)
local function asphalt(parent, name, x0, x1, z0, z1)
	local p = part(parent, name, V(math.abs(x1 - x0), 1, math.abs(z1 - z0)), CFrame.new((x0 + x1) / 2, -0.3, (z0 + z1) / 2),
		{ Material = Enum.Material.Asphalt, Color = ROAD_COL })
	p:SetAttribute("RoadSurface", true)
	return p
end
L.asphalt = asphalt

local function line(parent, x0, x1, z0, z1, col)
	return part(parent, "BayLine", V(math.max(0.35, math.abs(x1 - x0)), 0.05, math.max(0.35, math.abs(z1 - z0))),
		CFrame.new((x0 + x1) / 2, 0.23, (z0 + z1) / 2), { Material = Enum.Material.SmoothPlastic, Color = col or LINE_COL, CanCollide = false, CanQuery = false })
end
L.line = line

local function kerb(parent, x0, x1, z0, z1)
	return part(parent, "Kerb", V(math.abs(x1 - x0), 0.6, math.abs(z1 - z0)), CFrame.new((x0 + x1) / 2, 0.3, (z0 + z1) / 2),
		{ Material = Enum.Material.Concrete, Color = Color3.fromRGB(186, 186, 180) })
end
L.kerb = kerb

local function minimapRect(name, x0, x1, z0, z1)
	local mm = game.ReplicatedStorage:FindFirstChild("MiniMapRoads")
	if not mm then return end
	local old = mm:FindFirstChild(name)
	if old then old:Destroy() end
	local src
	for _, c in mm:GetChildren() do if c:IsA("BasePart") then src = c break end end
	if not src then return end
	local p = src:Clone()
	for _, ch in p:GetChildren() do ch:Destroy() end
	p.Name = name
	p.Size = V(math.abs(x1 - x0), src.Size.Y, math.abs(z1 - z0))
	p.CFrame = CFrame.new((x0 + x1) / 2, src.Position.Y, (z0 + z1) / 2)
	p.Parent = mm
	return p
end
L.minimapRect = minimapRect

local function cloneStreetLight(pos, faceDir, name)
	local src = workspace.Town.StreetLights:GetChildren()[1]
	local m = src:Clone()
	m.Name = name
	local piv = src:GetPivot()
	-- the arm sticks out along the model's LookVector
	m:PivotTo(CFrame.lookAt(V(pos.X, piv.Y, pos.Z), V(pos.X, piv.Y, pos.Z) + faceDir))
	m.Parent = workspace.Town.StreetLights
	return m
end
L.cloneStreetLight = cloneStreetLight

---------------------------------------------------------------- the office car park (behind the office)
-- surface x 98..148, z -1100..-968; entrance to the north (Inner_EW_East road edge z -1107)
-- two-way aisle x 116..130; bays 18 deep x 11 wide each side, nose-in
L.CP = { x0 = 98, x1 = 148, z0 = -1100, z1 = -968, aisle0 = 116, aisle1 = 130, bayW = 11, bayStart = -1098, bays = 11, walkBay = 6 }

function L.carPark(opt)
	opt = opt or {}
	local C = L.CP
	local roadsSite = workspace.Roads.DrivingCentre.Site
	local old = roadsSite:FindFirstChild("OfficeCarPark"); if old then old:Destroy() end
	local townSite = workspace.Town.DrivingCentre.Site
	local oldD = townSite:FindFirstChild("OfficeCarParkDecor"); if oldD then oldD:Destroy() end
	for _, c in workspace.Town.StreetLights:GetChildren() do if c.Name:match("^OfficeCarParkLight") then c:Destroy() end end
	for _, c in workspace.Town.ParkedVehicles:GetChildren() do if c.Name:match("^OfficeVisitorCar") then c:Destroy() end end
	local f = Instance.new("Model"); f.Name = "OfficeCarPark"; f.Parent = roadsSite
	local d = Instance.new("Model"); d.Name = "OfficeCarParkDecor"; d.Parent = townSite
	-- trees and bushes standing where the car park goes
	local moved = { Tree_9 = V(104, 0, -1104), Tree_13 = V(142, 0, -1104) }
	for _, t in townSite.Trees:GetChildren() do
		local p = t:GetPivot().Position
		if p.X > 93 and p.X < 153 and p.Z > -1108 and p.Z < -962 then
			if moved[t.Name] then
				local tp = t:GetPivot()
				t:PivotTo(tp - tp.Position + V(moved[t.Name].X, tp.Y, moved[t.Name].Z))
			else t:Destroy() end
		end
	end
	for _, b in workspace.Town.Nature.Bushes:GetChildren() do
		local p = b:GetPivot().Position
		if p.X > 93 and p.X < 153 and p.Z > -1108 and p.Z < -962 then b:Destroy() end
	end
	-- surface + entrance (overlaps the road a little so there is no seam)
	asphalt(f, "Surface", C.x0, C.x1, C.z0, C.z1)
	asphalt(f, "Entrance", C.aisle0 - 1, C.aisle1 + 1, -1108, C.z0)
	-- bay lines (both sides), the walkway across the west row to the office's back door
	for i = 0, C.bays do
		local z = C.bayStart + C.bayW * i
		line(f, C.x0 + 0.5, C.aisle0, z, z)
		line(f, C.aisle1, C.x1 - 0.5, z, z)
	end
	local wz0 = C.bayStart + C.bayW * C.walkBay
	local wz1 = wz0 + C.bayW
	for k = 0, 7 do
		local z = wz0 + 1 + k * 1.3
		line(f, C.x0 + 1, C.aisle0 - 1, z, z + 0.6)
	end
	-- give-way lines where the entrance meets the road
	for k = 0, 3 do
		line(f, C.aisle0 + 0.5 + k * 3.4, C.aisle0 + 2.3 + k * 3.4, -1106.3, -1105.9)
	end
	-- kerbs, leaving the entrance and the walkway open
	kerb(d, C.x0 - 0.6, C.x0, C.z0, wz0)
	kerb(d, C.x0 - 0.6, C.x0, wz1, C.z1)
	kerb(d, C.x1, C.x1 + 0.6, C.z0, C.z1)
	kerb(d, C.x0 - 0.6, C.x1 + 0.6, C.z1, C.z1 + 0.6)
	kerb(d, C.x0 - 0.6, C.aisle0 - 1, C.z0 - 0.6, C.z0)
	kerb(d, C.aisle1 + 1, C.x1 + 0.6, C.z0 - 0.6, C.z0)
	-- footpath to the office's back wall (x 92) with a door
	part(d, "Footpath", V(C.x0 - 0.6 - 92, 0.3, wz1 - wz0 - 4), CFrame.new((92 + C.x0 - 0.6) / 2, 0.15, (wz0 + wz1) / 2),
		{ Material = Enum.Material.Concrete, Color = Color3.fromRGB(200, 198, 190) })
	local dz = (wz0 + wz1) / 2
	part(d, "BackDoorFrame", V(0.4, 8.4, 6.4), CFrame.new(92.2, 4.2, dz), { Material = Enum.Material.Metal, Color = Color3.fromRGB(40, 44, 52) })
	part(d, "BackDoorGlass", V(0.2, 7.6, 5.6), CFrame.new(92.45, 4, dz), { Material = Enum.Material.Glass, Color = Color3.fromRGB(150, 190, 210), Transparency = 0.35, CanCollide = true })
	part(d, "BackDoorCanopy", V(3, 0.4, 8), CFrame.new(93.5, 8.8, dz), { Material = Enum.Material.Metal, Color = Color3.fromRGB(30, 110, 80) })
	-- hedge along the east road and the south end
	part(d, "Hedge_East", V(2.2, 3, C.z1 - C.z0 - 4), CFrame.new(C.x1 + 2, 1.5, (C.z0 + C.z1) / 2), { Material = Enum.Material.Grass, Color = Color3.fromRGB(58, 110, 52) })
	part(d, "Hedge_South", V(C.x1 - C.x0, 3, 2.2), CFrame.new((C.x0 + C.x1) / 2, 1.5, C.z1 + 2), { Material = Enum.Material.Grass, Color = Color3.fromRGB(58, 110, 52) })
	-- flower beds by the entrance
	for _, x in { C.aisle0 - 9, C.aisle1 + 9 } do
		part(d, "FlowerBed", V(12, 0.6, 4), CFrame.new(x, 0.3, -1103.5), { Material = Enum.Material.Ground, Color = Color3.fromRGB(92, 64, 44) })
		for k = -2, 2 do
			part(d, "Flowers", V(1.6, 1.2, 1.6), CFrame.new(x + k * 2.3, 1.1, -1103.5), { Material = Enum.Material.Grass, Shape = Enum.PartType.Ball,
				Color = ({ Color3.fromRGB(230, 80, 110), Color3.fromRGB(250, 210, 70), Color3.fromRGB(150, 90, 210) })[(k + 3) % 3 + 1], CanCollide = false })
		end
	end
	-- sign at the entrance
	local sv = workspace.Town.DrivingCentre.Site:FindFirstChild("Sign_VisitorParking") or (opt.signSource)
	if sv then
		local s = sv:Clone()
		s.Name = "Sign_VisitorParking"
		local y = sv:GetPivot().Y
		s:PivotTo(CFrame.lookAt(V(C.aisle0 - 4.5, y, -1104), V(C.aisle0 - 4.5, y, -1110)))
		s.Parent = d
	end
	-- street lights
	local n = 0
	for _, z in { -1080, -1035, -990 } do
		n += 1; cloneStreetLight(V(C.x1 + 0.9, 0, z), V(-1, 0, 0), "OfficeCarParkLight_" .. n)
		n += 1; cloneStreetLight(V(C.x0 - 1.2, 0, z + 20), V(1, 0, 0), "OfficeCarParkLight_" .. n)
	end
	-- minimap
	minimapRect("OfficeCarPark", C.x0, C.x1, C.z0, C.z1)
	minimapRect("OfficeCarParkEntrance", C.aisle0, C.aisle1, -1108, C.z0)
	-- visitors' parked cars (static, from the AI traffic models)
	local PS = require(script.Parent.ParkedCarSwap)
	local rng = Random.new(opt.seed or 11)
	local k = 0
	for side = -1, 1, 2 do
		for i = 0, C.bays - 1 do
			if not (side == -1 and i == C.walkBay) and rng:NextNumber() < (opt.fill or 0.62) then
				local z = C.bayStart + C.bayW * (i + 0.5)
				local x = side == -1 and (C.x0 + C.aisle0) / 2 + 0.6 or (C.aisle1 + C.x1) / 2 - 0.6
				local at = V(x, 0.2, z)
				k += 1
				PS.place(CFrame.lookAt(at, at + V(side, 0, 0)), rng, 17.5, workspace.Town.ParkedVehicles, "OfficeVisitorCar_" .. k)
			end
		end
	end
	return string.format("office car park built, %d visitor cars", k)
end

---------------------------------------------------------------- the Starter & Exclusive car lot (old visitor car park)
-- forecourt (display pads) x -127..-24, z -1066..-1034: Starter section east (4 pads), Exclusive section west (5)
-- aisle x -127..-14, z -1031..-1011 (exits onto the Entrance Road); bay row z -1011..-989:
-- 7 collection bays (where a player's own car is brought out) + 2 learner bays (the practice cars)
L.LOT = {
	starterX = { -66, -54, -42, -30 }, exclusiveX = { -121.7, -111.1, -100.5, -89.9, -79.3 }, padZ = -1050,
	bayZ = -1000, collectX = {}, learnerX = { -39, -29 },
}
do
	local w = (126 - 44) / 7
	for i = 0, 6 do table.insert(L.LOT.collectX, -126 + w * (i + 0.5)) end
	L.LOT.collectW = w
end

local BLUE = Color3.fromRGB(28, 70, 160)
local YELLOW = Color3.fromRGB(255, 205, 40)
local GOLD = Color3.fromRGB(214, 172, 60)
local DARK = Color3.fromRGB(34, 36, 44)

local function signText(p, face, lines, bg, fg)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.2
	g.Parent = p
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = bg
	f.BorderSizePixel = 0
	f.Parent = g
	local list = Instance.new("UIListLayout")
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0.02, 0)
	list.Parent = f
	for i, l in lines do
		local t = Instance.new("TextLabel")
		t.Name = "Line" .. i
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(0.94, l.h or 0.4)
		t.Font = l.font or Enum.Font.GothamBlack
		t.TextScaled = true
		t.TextColor3 = l.col or fg
		t.Text = l.text
		t.Parent = f
	end
	return g
end
L.signText = signText

function L.lot(opt)
	opt = opt or {}
	local X = L.LOT
	local roadsSite = workspace.Roads.DrivingCentre.Site
	local townSite = workspace.Town.DrivingCentre.Site
	-- remove the old visitor car park (surfaces, bay lines, visitor cars, sign)
	local vcp = roadsSite:FindFirstChild("VisitorCarPark")
	if vcp then
		if not game.ServerStorage:FindFirstChild("Old_VisitorCarPark") then
			local keep = Instance.new("Folder"); keep.Name = "Old_VisitorCarPark"; keep.Parent = game.ServerStorage
			vcp:Clone().Parent = keep
			for _, c in townSite:GetChildren() do if c.Name:match("^VisitorCar_") or c.Name == "Sign_VisitorParking" then c:Clone().Parent = keep end end
		end
		vcp:Destroy()
	end
	for _, c in townSite:GetChildren() do if c.Name:match("^VisitorCar_") or c.Name == "Sign_VisitorParking" then c:Destroy() end end
	local oldLot = roadsSite:FindFirstChild("CarLotRoads"); if oldLot then oldLot:Destroy() end
	local oldDec = townSite:FindFirstChild("CarLot"); if oldDec then oldDec:Destroy() end
	for _, c in workspace.Town.StreetLights:GetChildren() do if c.Name:match("^CarLotLight") then c:Destroy() end end
	local mm = game.ReplicatedStorage:FindFirstChild("MiniMapRoads")
	if mm then
		for _, c in mm:GetChildren() do
			if c:IsA("BasePart") and math.abs(c.Position.X + 72) < 8 and math.abs(c.Position.Z + 1020) < 20 and c.Size.X > 100 then c:Destroy() end
		end
	end
	local r = Instance.new("Model"); r.Name = "CarLotRoads"; r.Parent = roadsSite
	local d = Instance.new("Model"); d.Name = "CarLot"; d.Parent = townSite
	local pads = Instance.new("Folder"); pads.Name = "Pads"; pads.Parent = d
	local bays = Instance.new("Folder"); bays.Name = "CollectionBays"; bays.Parent = d

	------------------------------------------------ driving surfaces
	asphalt(r, "Aisle", -127, -14, -1031, -1011)
	asphalt(r, "BayRow", -127, -24, -1011, -989)
	minimapRect("CarLotAisle", -127, -14, -1031, -1011)
	minimapRect("CarLotBays", -127, -24, -1011, -989)
	-- bay lines: collection bays (yellow) and learner bays (white)
	for i = 0, 7 do
		local x = -126 + X.collectW * i
		line(r, x, x, -1010.5, -990, YELLOW)
	end
	for _, x in { -34, -24.5 } do line(r, x, x, -1010.5, -990) end
	for i, x in X.collectX do
		local b = part(bays, "CollectionBay_" .. i, V(X.collectW - 1.5, 0.1, 19), CFrame.new(x, 0.2, X.bayZ),
			{ Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
		b:SetAttribute("Bay", i)
		-- "YOUR CAR" painted at the back of each bay
		local paint = part(r, "BayText", V(3, 0.05, 8), CFrame.new(x, 0.231, -992.5) * CFrame.Angles(0, math.rad(-90), 0), { Transparency = 1, CanCollide = false, CanQuery = false })
		local sg = Instance.new("SurfaceGui"); sg.Face = Enum.NormalId.Top; sg.PixelsPerStud = 30; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.Parent = paint
		local tl = Instance.new("TextLabel"); tl.BackgroundTransparency = 1; tl.Size = UDim2.fromScale(1, 1); tl.Font = Enum.Font.GothamBlack; tl.TextScaled = true
		tl.TextColor3 = YELLOW; tl.Text = "YOUR CAR"; tl.Parent = sg
	end
	-- give-way lines at the exit onto the Entrance Road
	for k = 0, 4 do line(r, -14.6, -14.2, -1030 + k * 4, -1028 + k * 4) end
	-- kerb between the bay row and the plaza
	kerb(d, -127, -24, -989, -988.4)
	kerb(d, -127.6, -127, -1066, -988.4)

	------------------------------------------------ the forecourt: light paving (starter) and dark granite (exclusive)
	part(d, "Forecourt_Starter", V(48.5, 0.5, 32), CFrame.new(-48.25, 0.1, -1050), { Material = Enum.Material.Pavement, Color = Color3.fromRGB(206, 204, 198) })
	part(d, "Forecourt_Exclusive", V(54.5, 0.5, 32), CFrame.new(-99.75, 0.1, -1050), { Material = Enum.Material.Granite, Color = Color3.fromRGB(52, 54, 62) })
	part(d, "ForecourtEdge", V(103, 0.6, 1), CFrame.new(-75.5, 0.3, -1033.5), { Material = Enum.Material.Concrete, Color = Color3.fromRGB(186, 186, 180) })
	-- a strip of blue between the two sections
	part(d, "Divider", V(1.2, 0.56, 32), CFrame.new(-73.4, 0.13, -1050), { Material = Enum.Material.SmoothPlastic, Color = BLUE })
	-- planters along the divider, with small trees
	for _, z in { -1060, -1047, -1038 } do
		part(d, "Planter", V(3.2, 1.6, 3.2), CFrame.new(-73.4, 1.15, z), { Material = Enum.Material.Concrete, Color = Color3.fromRGB(70, 74, 84) })
		part(d, "PlanterSoil", V(2.8, 0.2, 2.8), CFrame.new(-73.4, 1.95, z), { Material = Enum.Material.Ground, Color = Color3.fromRGB(80, 58, 40), CanCollide = false })
		part(d, "Shrub", V(3.4, 2.8, 3.4), CFrame.new(-73.4, 3.3, z), { Material = Enum.Material.Grass, Color = Color3.fromRGB(62, 128, 60), Shape = Enum.PartType.Ball, CanCollide = false })
	end

	------------------------------------------------ display pads
	local function pad(name, x, w, col, edge, kind, idx)
		local m = Instance.new("Model"); m.Name = name; m.Parent = pads
		local base = part(m, "Pad", V(w, 0.3, 21), CFrame.new(x, 0.5, X.padZ), { Material = Enum.Material.SmoothPlastic, Color = col })
		part(m, "EdgeL", V(0.3, 0.34, 21.2), CFrame.new(x - w / 2, 0.52, X.padZ), { Material = Enum.Material.Neon, Color = edge, CanCollide = false })
		part(m, "EdgeR", V(0.3, 0.34, 21.2), CFrame.new(x + w / 2, 0.52, X.padZ), { Material = Enum.Material.Neon, Color = edge, CanCollide = false })
		part(m, "EdgeF", V(w, 0.34, 0.3), CFrame.new(x, 0.52, X.padZ + 10.5), { Material = Enum.Material.Neon, Color = edge, CanCollide = false })
		m.PrimaryPart = base
		m:SetAttribute("Kind", kind)
		m:SetAttribute("Index", idx)
		-- info stand in front of the pad
		local stand = part(m, "InfoStand", V(0.4, 2.6, 0.4), CFrame.new(x + w / 2 - 1.2, 1.6, X.padZ + 12.4), { Material = Enum.Material.Metal, Color = DARK })
		local board = part(m, "InfoBoard", V(3.6, 2.2, 0.2), CFrame.new(x + w / 2 - 1.2, 3.6, X.padZ + 12.4) * CFrame.Angles(math.rad(-15), 0, 0),
			{ Material = Enum.Material.SmoothPlastic, Color = DARK })
		signText(board, Enum.NormalId.Back, {
			{ text = "", h = 0.3 }, { text = "", h = 0.22, font = Enum.Font.GothamBold }, { text = "", h = 0.34, font = Enum.Font.GothamMedium },
		}, kind == "Exclusive" and Color3.fromRGB(26, 26, 30) or Color3.fromRGB(16, 40, 96), Color3.new(1, 1, 1))
		board.SurfaceGui.Name = "Info"
		-- a spotlight above each car
		local lamp = part(m, "Spot", V(1.2, 0.8, 1.2), CFrame.new(x, 13.2, X.padZ - 2), { Material = Enum.Material.Metal, Color = DARK, CanCollide = false })
		local sl = Instance.new("SpotLight"); sl.Face = Enum.NormalId.Bottom; sl.Angle = 70; sl.Range = 18; sl.Brightness = 2.2
		sl.Color = kind == "Exclusive" and Color3.fromRGB(255, 226, 170) or Color3.fromRGB(235, 242, 255); sl.Parent = lamp
		return m
	end
	for i, x in X.starterX do pad("StarterPad_" .. i, x, 10.6, Color3.fromRGB(236, 238, 242), Color3.fromRGB(60, 140, 255), "Starter", i) end
	for i, x in X.exclusiveX do pad("ExclusivePad_" .. i, x, 9.8, Color3.fromRGB(24, 24, 28), GOLD, "Exclusive", i) end

	------------------------------------------------ gantries (big signs + spotlight beams) at the back
	local function gantry(name, x0, x1, col, title, sub, titleCol)
		local m = Instance.new("Model"); m.Name = name; m.Parent = d
		for _, x in { x0 + 0.8, x1 - 0.8 } do
			part(m, "Pillar", V(1.4, 14, 1.4), CFrame.new(x, 7.25, -1063.5), { Material = Enum.Material.Metal, Color = col })
			-- arms reaching forward over the pads (carry the spotlights)
		end
		part(m, "Beam", V(x1 - x0, 1, 1.2), CFrame.new((x0 + x1) / 2, 13.8, -1063.5), { Material = Enum.Material.Metal, Color = col })
		part(m, "LightRail", V(x1 - x0 - 2, 0.6, 0.6), CFrame.new((x0 + x1) / 2, 13.8, -1052), { Material = Enum.Material.Metal, Color = DARK })
		for _, x in { x0 + 0.8, x1 - 0.8, (x0 + x1) / 2 } do
			part(m, "RailArm", V(0.5, 0.5, 11.5), CFrame.new(x, 13.8, -1057.75), { Material = Enum.Material.Metal, Color = DARK })
		end
		local board = part(m, "SignBoard", V(x1 - x0 - 6, 4.6, 0.6), CFrame.new((x0 + x1) / 2, 16.6, -1063.5), { Material = Enum.Material.SmoothPlastic, Color = col })
		signText(board, Enum.NormalId.Back, { { text = title, h = 0.55, col = titleCol }, { text = sub, h = 0.3, font = Enum.Font.GothamBold } }, col, Color3.new(1, 1, 1))
		signText(board, Enum.NormalId.Front, { { text = title, h = 0.55, col = titleCol }, { text = sub, h = 0.3, font = Enum.Font.GothamBold } }, col, Color3.new(1, 1, 1))
		-- a back wall (frosted glass panels) so the display has a backdrop
		part(m, "Backdrop", V(x1 - x0 - 3, 9, 0.4), CFrame.new((x0 + x1) / 2, 4.75, -1064.6), { Material = Enum.Material.Glass, Color = col, Transparency = 0.25 })
		return m
	end
	gantry("StarterGantry", -72.4, -24.4, BLUE, "STARTER CARS", "New driver? Pick one for FREE!", YELLOW)
	gantry("ExclusiveGantry", -127, -74.4, Color3.fromRGB(22, 22, 26), "EXCLUSIVE COLLECTION", "Earn them by beating tough challenges", GOLD)
	-- move each pad's spotlight onto the rail
	for _, m in pads:GetChildren() do m.Spot.CFrame = CFrame.new(m.Pad.Position.X, 13.2, -1052) end

	------------------------------------------------ velvet ropes in front of the exclusive cars (gaps at each car)
	local ropes = Instance.new("Model"); ropes.Name = "Ropes"; ropes.Parent = d
	local xs = { -126.6 }
	for _, x in X.exclusiveX do table.insert(xs, x - 3); table.insert(xs, x + 3) end
	table.insert(xs, -74.6)
	local function post(x)
		part(ropes, "Post", V(0.35, 3, 0.35), CFrame.new(x, 1.85, -1037.2), { Material = Enum.Material.Metal, Color = GOLD })
		part(ropes, "PostBase", V(1, 0.2, 1), CFrame.new(x, 0.45, -1037.2), { Material = Enum.Material.Metal, Color = GOLD, Shape = Enum.PartType.Cylinder })
		part(ropes, "PostTop", V(0.55, 0.55, 0.55), CFrame.new(x, 3.45, -1037.2), { Material = Enum.Material.Metal, Color = GOLD, Shape = Enum.PartType.Ball })
	end
	for _, x in xs do post(x) end
	-- ropes between pads (from x+3 of one car to x-3 of the next)
	local function rope(a, b)
		part(ropes, "Rope", V(math.abs(b - a), 0.25, 0.25), CFrame.new((a + b) / 2, 2.9, -1037.2), { Material = Enum.Material.Fabric, Color = Color3.fromRGB(150, 20, 40), CanCollide = false })
	end
	for k = 1, #xs - 1, 2 do rope(xs[k], xs[k + 1]) end

	------------------------------------------------ flags + lights + a welcome arch over the footpath into the lot
	local flags = Instance.new("Model"); flags.Name = "Flags"; flags.Parent = d
	for i, x in { -126, -100, -74, -48, -25 } do
		part(flags, "FlagPole", V(0.4, 18, 0.4), CFrame.new(x, 9, -1067), { Material = Enum.Material.Metal, Color = Color3.fromRGB(220, 220, 220) })
		part(flags, "Flag", V(0.1, 3, 5), CFrame.new(x, 16, -1069.6), { Material = Enum.Material.Fabric, Color = (i % 2 == 0) and YELLOW or BLUE, CanCollide = false })
	end
	local n = 0
	for _, x in { -110, -75, -40 } do
		n += 1; cloneStreetLight(V(x, 0, -987.6), V(0, 0, -1), "CarLotLight_" .. n)
	end
	return "lot built"
end

---------------------------------------------------------------- player car models + the lot's display cars
-- L.storeCars(): copies the drivable cars in Workspace.CarStyleTrial (ReadyCars + CreatorCars) into
-- ServerStorage.PlayerCars, each with its ground point at the origin facing -Z, plus FootSize.
function L.storeCars(floorY)
	floorY = floorY or 0.4
	local store = game.ServerStorage:FindFirstChild("PlayerCars") or Instance.new("Folder")
	store.Name = "PlayerCars"
	store.Parent = game.ServerStorage
	local n = 0
	for _, f in { workspace.CarStyleTrial.ReadyCars, workspace.CarStyleTrial.CreatorCars } do
		for _, car in f:GetChildren() do
			if car:IsA("Model") and car:FindFirstChild("DriverSeat") then
				local old = store:FindFirstChild(car.Name); if old then old:Destroy() end
				local piv = car:GetPivot()
				local look = V(piv.LookVector.X, 0, piv.LookVector.Z).Unit
				local ground = CFrame.lookAt(V(piv.X, floorY, piv.Z), V(piv.X, floorY, piv.Z) + look)
				local c = car:Clone()
				c:SetAttribute("HomeCFrame", nil)
				c:PivotTo(ground:Inverse() * piv)
				local _, sz = c:GetBoundingBox()
				c:SetAttribute("FootSize", V(sz.X + 0.6, 0, sz.Z + 0.6))
				c.Parent = store
				n += 1
			end
		end
	end
	return n
end

-- L.displays(): a static copy of each catalogue car on its lot pad + the prompt players use
function L.displays()
	local Catalogue = require(game.ReplicatedStorage.CarSystem.CarCatalogue)
	local CS = game:GetService("CollectionService")
	local lot = workspace.Town.DrivingCentre.Site.CarLot
	local store = game.ServerStorage.PlayerCars
	local n = 0
	for _, info in Catalogue.Cars do
		local pad = info.pad and lot.Pads:FindFirstChild(info.kind .. "Pad_" .. info.pad) -- (dealer cars have no pad here)
		local src = store:FindFirstChild(info.id)
		if pad and src then
			for _, c in pad:GetChildren() do if c.Name == "DisplayCar" or c.Name == "PromptSpot" then c:Destroy() end end
			local car = src:Clone()
			car.Name = "DisplayCar"
			for _, d in car:GetDescendants() do
				if d:IsA("Seat") or d:IsA("VehicleSeat") or d:IsA("BaseScript") or d:IsA("ProximityPrompt") or d:IsA("Sound") or d:IsA("BillboardGui") then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			for _, t in CS:GetTags(car) do CS:RemoveTag(car, t) end
			local top = pad.Pad.Position.Y + pad.Pad.Size.Y / 2
			local at = V(pad.Pad.Position.X, top, pad.Pad.Position.Z)
			car:PivotTo(CFrame.lookAt(at, at + V(0, 0, 1)) * src:GetPivot())
			car.Parent = pad
			local spot = part(pad, "PromptSpot", V(1, 1, 1), CFrame.new(at.X, 3, at.Z + 11.6), { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
			local pr = Instance.new("ProximityPrompt")
			pr.Name = "CarPrompt"
			pr.ActionText = "Look"
			pr.ObjectText = info.name
			pr.HoldDuration = 0.25
			pr.MaxActivationDistance = 10
			pr.RequiresLineOfSight = false
			pr.Parent = spot
			pad:SetAttribute("CarId", info.id)
			n += 1
		end
	end
	return n
end

return L
