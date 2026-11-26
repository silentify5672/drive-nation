-- JobsBuilder (developer tool used by Claude): builds the delivery job places.
--   Parcel Depot (Warehouse_Parcels): a driveway off Main Road (south of the petrol station) to a loading yard in
--   front of the depot's roller doors, with 3 marked loading bays.  Roads.CarParks.ParcelDepot (15 km/h, car park).
--   Supermarket: 3 "CLICK & COLLECT" bays in the car park by the store entrance.
-- Each place gets an invisible zone in Workspace.Jobs (attribute Depot = "Parcels" / "Supermarket"), a sign and a
-- floating label everyone can see. Run J.build() once (it removes an older copy first).
local J = {}
local V = Vector3.new
local rgb = Color3.fromRGB

local function part(parent, name, size, cf, color, mat, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props or {} do p[k] = v end
	p.Parent = parent
	return p
end
local function paint(parent, name, size, cf, color)
	return part(parent, name, size, cf, color, Enum.Material.SmoothPlastic, { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
end
local function words(p, face, text, color, bg)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 30
	g.LightInfluence = 0.2
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = bg and 0 or 1
	t.BackgroundColor3 = bg or Color3.new()
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = color
	t.Parent = g
	return t
end

-- floating label over a job place (seen from far away)
local function label(parent, at, icon, title, sub, color)
	local a = part(parent, "LabelAnchor", V(1, 1, 1), CFrame.new(at), color, Enum.Material.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	local b = Instance.new("BillboardGui")
	b.Name = "JobLabel"
	b.Size = UDim2.fromOffset(220, 64)
	b.StudsOffset = V(0, 0, 0)
	b.MaxDistance = 450
	b.AlwaysOnTop = false
	b.LightInfluence = 0
	b.Parent = a
	local f = Instance.new("Frame"); f.Size = UDim2.fromScale(1, 1); f.BackgroundColor3 = rgb(20, 22, 28); f.BackgroundTransparency = 0.15; f.Parent = b
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = f
	local s = Instance.new("UIStroke"); s.Color = color; s.Thickness = 3; s.Parent = f
	local t1 = Instance.new("TextLabel"); t1.BackgroundTransparency = 1; t1.Position = UDim2.fromOffset(8, 4); t1.Size = UDim2.new(1, -16, 0, 32)
	t1.Text = icon .. "  " .. title; t1.TextScaled = true; t1.Font = Enum.Font.GothamBlack; t1.TextColor3 = color; t1.Parent = f
	local t2 = Instance.new("TextLabel"); t2.BackgroundTransparency = 1; t2.Position = UDim2.fromOffset(8, 36); t2.Size = UDim2.new(1, -16, 0, 22)
	t2.Text = sub; t2.TextScaled = true; t2.Font = Enum.Font.GothamBold; t2.TextColor3 = rgb(230, 230, 235); t2.Parent = f
	return a
end

local function zone(parent, name, depot, cf, size)
	local z = part(parent, name, size, cf, rgb(255, 200, 0), Enum.Material.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	z:SetAttribute("Depot", depot)
	return z
end

function J.build()
	local roads = workspace.Roads
	local carParks = roads.CarParks
	for _, n in { "ParcelDepot" } do local o = carParks:FindFirstChild(n); if o then o:Destroy() end end
	local jobs = workspace:FindFirstChild("Jobs") or Instance.new("Folder")
	jobs.Name = "Jobs"
	jobs:ClearAllChildren()
	jobs.Parent = workspace

	-------------------------------------------------- Parcel Depot
	local TOP = 0.2 -- same height as the road: a plain flat driveway (creator: no pavement crossing, no lane markings)
	local dep = Instance.new("Folder"); dep.Name = "ParcelDepot"; dep.Parent = carParks
	local ASPH, DARK = rgb(88, 90, 96), rgb(70, 72, 78)
	local function slab(name, x0, x1, z0, z1)
		return part(dep, name, V(x1 - x0, 1, z1 - z0), CFrame.new((x0 + x1) / 2, TOP - 0.5, (z0 + z1) / 2), ASPH, Enum.Material.Asphalt)
	end
	-- driveway from Main Road (east kerb at x 13) along the back of the gardens to the yard
	slab("Surface", 13, 166, -537, -523)
	-- the yard in front of the roller doors
	slab("Surface", 160, 300, -558, -520)
	-- the Main Road pavement and kerb stop either side of the driveway (no crossing to climb over)
	local street = roads:FindFirstChild("Streets") and roads.Streets:FindFirstChild("MainRoad_North")
	if street then
		for _, n in { "Pavement_L_2", "Kerb_L_2" } do
			local p = street:FindFirstChild(n)
			if p and p.Size.Z > 30 then
				local z0, z1 = p.Position.Z - p.Size.Z / 2, p.Position.Z + p.Size.Z / 2
				local a = p:Clone(); a.Size = V(p.Size.X, p.Size.Y, -537 - z0); a.Position = V(p.Position.X, p.Position.Y, (z0 - 537) / 2); a.Parent = street
				local b = p:Clone(); b.Size = V(p.Size.X, p.Size.Y, z1 + 523); b.Position = V(p.Position.X, p.Position.Y, (z1 - 523) / 2); b.Parent = street
				p:Destroy()
			end
		end
	end
	-- loading bays in front of the 3 roller doors
	local YEL = rgb(255, 205, 40)
	for i, x in { 203.33, 240, 276.67 } do
		local z0, z1 = -558, -536
		for _, sx in { -1, 1 } do paint(dep, "BayLine", V(0.4, 0.05, z1 - z0), CFrame.new(x + sx * 6.5, TOP + 0.03, (z0 + z1) / 2), YEL) end
		paint(dep, "BayLine", V(13.4, 0.05, 0.4), CFrame.new(x, TOP + 0.03, z1), YEL)
		-- hatching by the door
		for k = 0, 2 do paint(dep, "Hatch", V(13, 0.05, 0.6), CFrame.new(x, TOP + 0.03, -556.5 + k * 1.4), rgb(40, 40, 44)) end
		local n = paint(dep, "BayNumber", V(6, 0.05, 6), CFrame.new(x, TOP + 0.03, -544) * CFrame.Angles(0, math.pi, 0), YEL)
		n.Transparency = 1
		words(n, Enum.NormalId.Top, tostring(i), YEL)
		-- dock bumpers on the wall
		for _, sx in { -1, 1 } do part(dep, "DockBumper", V(1.2, 1.6, 0.6), CFrame.new(x + sx * 4.5, 1.8, -559.4), rgb(25, 25, 25)) end
	end
	paint(dep, "BayLine", V(0.4, 0.05, 22), CFrame.new(190, TOP + 0.03, -547), YEL)
	-- sign by the entrance
	local post1 = part(dep, "SignPost", V(0.5, 7, 0.5), CFrame.new(25, TOP + 3.5, -540), rgb(60, 60, 66), Enum.Material.Metal)
	local post2 = part(dep, "SignPost", V(0.5, 7, 0.5), CFrame.new(33, TOP + 3.5, -540), rgb(60, 60, 66), Enum.Material.Metal)
	local board = part(dep, "SignBoard", V(10, 4, 0.3), CFrame.new(29, TOP + 6, -540), rgb(20, 70, 160)) -- faces up and down Main Road
	local sgTxt = "PARCEL DEPOT\nDeliveries →"
	words(board, Enum.NormalId.Front, sgTxt, rgb(255, 255, 255), rgb(20, 70, 160))
	words(board, Enum.NormalId.Back, sgTxt, rgb(255, 255, 255), rgb(20, 70, 160))
	zone(jobs, "ParcelsZone", "Parcels", CFrame.new(240, TOP + 3, -547), V(100, 6, 24))
	label(jobs, V(240, 34, -548), "📦", "PARCEL DEPOT", "Drive into a loading bay", rgb(255, 205, 40))

	-------------------------------------------------- Supermarket click & collect
	local sm = Instance.new("Folder"); sm.Name = "ClickAndCollect"; sm.Parent = jobs
	local ORANGE = rgb(255, 140, 30)
	local smTop = 0.21
	local x0, x1 = -199.5, -183.5
	for i = 0, 3 do paint(sm, "BayLine", V(x1 - x0, 0.05, 0.4), CFrame.new((x0 + x1) / 2, smTop + 0.03, -46 + i * 10), ORANGE) end
	for i = 0, 2 do
		local z = -41 + i * 10
		local f = paint(sm, "BayFill", V(x1 - x0 - 1, 0.04, 9.4), CFrame.new((x0 + x1) / 2, smTop + 0.02, z), rgb(70, 50, 30))
		f.Transparency = 0.5
		local t = paint(sm, "BayWords", V(7, 0.05, 8), CFrame.new(-189, smTop + 0.04, z) * CFrame.Angles(0, math.rad(-90), 0), ORANGE)
		t.Transparency = 1
		words(t, Enum.NormalId.Top, "COLLECT", ORANGE)
	end
	local sp1 = part(sm, "SignPost", V(0.5, 8, 0.5), CFrame.new(-193, smTop + 4, -48.5), rgb(60, 60, 66), Enum.Material.Metal)
	local sboard = part(sm, "SignBoard", V(8, 3.2, 0.3), CFrame.new(-193, smTop + 7.4, -48.5) * CFrame.Angles(0, math.rad(90), 0), ORANGE)
	local smTxt = "CLICK & COLLECT\nfood + grocery deliveries"
	words(sboard, Enum.NormalId.Front, smTxt, rgb(255, 255, 255), ORANGE)
	words(sboard, Enum.NormalId.Back, smTxt, rgb(255, 255, 255), ORANGE)
	zone(jobs, "SupermarketZone", "Supermarket", CFrame.new(-191.5, smTop + 3, -31), V(18, 6, 32))
	label(jobs, V(-192, 30, -31), "🛒", "CLICK & COLLECT", "Food + grocery deliveries", ORANGE)

	-- the depot driveway on the minimap
	local mm = game.ReplicatedStorage:FindFirstChild("MiniMapRoads")
	if mm then
		local old = mm:FindFirstChild("ParcelDepot"); if old then old:Destroy() end
		local f = Instance.new("Folder"); f.Name = "ParcelDepot"
		local sample = mm:FindFirstChildWhichIsA("BasePart", true)
		for _, s in dep:GetChildren() do
			if s.Name == "Surface" then
				local c = s:Clone()
				c:ClearAllChildren()
				if sample then c.Color = sample.Color; c.Material = sample.Material end
				c.Parent = f
			end
		end
		f.Parent = mm
	end
	-- clear any garden trees / bushes standing on the new driveway or yard
	local removed = 0
	for _, s in dep:GetChildren() do
		if s.Name == "Surface" then
			for _, p in workspace:GetPartBoundsInBox(s.CFrame + V(0, 3, 0), s.Size + V(0, 6, 0)) do
				local m = p:FindFirstAncestorWhichIsA("Model")
				if m and m:IsDescendantOf(workspace.Town.Nature) and m.Parent then m:Destroy(); removed += 1 end
			end
		end
	end
	return "built; removed " .. removed .. " plants"
end

return J
