-- ParkingBuilder (22 Nov 2026): builds workspace.ParkingChallenges from ReplicatedStorage.ParkingSpots.
-- Run in Edit: clone this module into ServerStorage, require it, call .build(), destroy the clone.
-- Per spot: blue start pad with a floating name tag, cones, painted lines (top deck), an invisible ReserveAI box
-- (TrafficServer never parks there), and a MapPlaces entry (Park = true) for the minimap and big map.

local RS = game:GetService("ReplicatedStorage")
local CS = game:GetService("CollectionService")
local B = {}

local BLUE = Color3.fromRGB(40, 120, 235)

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do p[k] = v end
	return p
end

local function stars(diff)
	return diff == "Easy" and "★☆☆" or diff == "Medium" and "★★☆" or "★★★"
end

function B.build()
	local M = require(RS.ParkingSpots:Clone())
	local old = workspace:FindFirstChild("ParkingChallenges")
	if old then old:Destroy() end
	local root = Instance.new("Folder")
	root.Name = "ParkingChallenges"
	local coneSrc = workspace.Town.DrivingCentre.BikeArea:FindFirstChild("Cone")
	local places = RS:FindFirstChild("MapPlaces")
	local report = {}
	for _, s in M.Spots do
		local f = Instance.new("Folder")
		f.Name = s.id
		-- start pad: flat blue square with a big P (on the ground) and a floating name tag
		local pad = part({ Name = "Pad", Size = Vector3.new(10, 0.06, 10), Color = BLUE, Material = Enum.Material.SmoothPlastic, Transparency = 0.2 })
		pad.CFrame = CFrame.lookAt(s.pad + Vector3.new(0, 0.05, 0), s.pad + Vector3.new(0, 0.05, 0) + s.padFace)
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Top
		sg.CanvasSize = Vector2.new(200, 200)
		sg.LightInfluence = 0
		sg.Parent = pad
		local pl = Instance.new("TextLabel")
		pl.BackgroundTransparency = 1
		pl.Size = UDim2.fromScale(1, 1)
		pl.Text = "P"
		pl.TextScaled = true
		pl.Font = Enum.Font.GothamBlack
		pl.TextColor3 = Color3.new(1, 1, 1)
		pl.Rotation = 90 -- (Top face: this makes the P read the right way when you drive onto the pad)
		pl.Parent = sg
		local bb = Instance.new("BillboardGui")
		bb.Name = "Tag"
		bb.Size = UDim2.fromOffset(190, 52)
		bb.StudsOffsetWorldSpace = Vector3.new(0, 7, 0)
		bb.MaxDistance = 140
		bb.LightInfluence = 0
		bb.Parent = pad
		local t1 = Instance.new("TextLabel")
		t1.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
		t1.BackgroundTransparency = 0.2
		t1.Size = UDim2.fromScale(1, 1)
		t1.RichText = true
		t1.Text = "🅿️ <b>" .. s.name .. "</b>\n<font color=\"#FFCD3C\">" .. stars(s.diff) .. "</font>  Stop on the P to start"
		t1.TextScaled = true
		t1.Font = Enum.Font.GothamBold
		t1.TextColor3 = Color3.new(1, 1, 1)
		t1.Parent = bb
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = t1
		local pad2 = Instance.new("UIPadding"); pad2.PaddingLeft = UDim.new(0, 6); pad2.PaddingRight = UDim.new(0, 6); pad2.PaddingTop = UDim.new(0, 3); pad2.PaddingBottom = UDim.new(0, 3); pad2.Parent = t1
		pad.Parent = f
		-- cones (no collision: touching one is noticed by the server, which tips it over until the run ends)
		for i, p in s.cones or {} do
			local cone = coneSrc:Clone()
			cone.Name = "Cone_" .. i
			for _, d in cone:GetDescendants() do
				if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false; d.CanTouch = false; d.CanQuery = false end
			end
			local cf, size = cone:GetBoundingBox()
			cone:PivotTo(cone:GetPivot() + (p - Vector3.new(cf.X, cf.Y - size.Y / 2, cf.Z)))
			cone:SetAttribute("Home", cone:GetPivot())
			cone.Parent = f
		end
		-- the most room the spot has: AI cars never park inside it (TrafficServer reads ReserveAI)
		local cfMax, wMax, lMax = M.target(s, s.maxW - M.SLACK[s.diff].w, s.maxL - M.SLACK[s.diff].l)
		local res = part({ Name = "Reserve", Size = Vector3.new(wMax, 4, lMax), Transparency = 1, CFrame = cfMax + Vector3.new(0, 2, 0) })
		res:SetAttribute("ReserveAI", true)
		res.Parent = f
		-- map
		if places then
			local v = places:FindFirstChild("Park_" .. s.id) or Instance.new("Vector3Value")
			v.Name = "Park_" .. s.id
			v.Value = s.pad
			v:SetAttribute("Icon", "🅿️")
			v:SetAttribute("Label", s.name)
			v:SetAttribute("Park", true)
			v:SetAttribute("Color", BLUE)
			v.Parent = places
		end
		f.Parent = root
		table.insert(report, s.id)
	end
	-- painted lines on the top deck (the other spots use the bays and kerbs already there)
	local function line(f, a, b, w)
		local len = (b - a).Magnitude
		local p = part({ Name = "Line", Size = Vector3.new(w or 0.35, 0.05, len), Color = Color3.fromRGB(240, 240, 235), Material = Enum.Material.SmoothPlastic })
		p.CFrame = CFrame.lookAt((a + b) / 2 + Vector3.new(0, 0.03, 0), b + Vector3.new(0, 0.03, 0))
		p.Parent = f
	end
	local td = root.TopDeck
	line(td, Vector3.new(-125.5, 23.2, -634.2), Vector3.new(-125.5, 23.2, -613))
	line(td, Vector3.new(-114.5, 23.2, -634.2), Vector3.new(-114.5, 23.2, -613))
	local cw = root.ConeWeave
	line(cw, Vector3.new(-105.5, 23.2, -634.2), Vector3.new(-105.5, 23.2, -613), 0.3)
	line(cw, Vector3.new(-94.5, 23.2, -634.2), Vector3.new(-94.5, 23.2, -613), 0.3)
	line(cw, Vector3.new(-105.5, 23.2, -613), Vector3.new(-94.5, 23.2, -613), 0.3)
	-- High Street: one more parked car so there's a proper gap to parallel park into (back of it at x 143.5)
	local hs = root.HighStreet
	local pc = workspace.Town.ParkedVehicles:FindFirstChild("ParkedCar_14")
	if pc then
		local car = pc:Clone()
		car.Name = "GapCar"
		for _, d in car:GetDescendants() do if d:IsA("LuaSourceContainer") then d:Destroy() end end
		local cf = car:GetBoundingBox()
		car:PivotTo(car:GetPivot() + (Vector3.new(152, cf.Y, cf.Z) - cf.Position))
		car.Parent = hs
	end
	-- Country Club: a second supercar so the bay sits between two of them (the Cascade is already there)
	local cc = root.CountryClub
	local src = workspace.Highcrest.Houses.CountryClub.Site.CarPark:FindFirstChild("DisplayCar_Solace")
	if src then
		local car = src:Clone()
		car.Name = "ValetCar"
		for _, d in car:GetDescendants() do if d:IsA("LuaSourceContainer") then d:Destroy() end end
		-- face the aisle (+Z), body middle at the bay to the west of the target: x 1607.5, z -270.5
		local cf = car:GetBoundingBox()
		-- the source car already faces +Z; keep its orientation, move its box middle
		car:PivotTo(car:GetPivot() + (Vector3.new(1607.5, cf.Y, -270.5) - cf.Position))
		car.Parent = cc
	end
	root.Parent = workspace
	return table.concat(report, ", ")
end

return B
