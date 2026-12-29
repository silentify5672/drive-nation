-- MiniMap: round map in the top-right corner while you're in a car.
-- The roads come from ReplicatedStorage.MiniMapRoads (flat copies of the road surfaces, so the map
-- works even for roads far away that haven't loaded yet). The map turns with your car: up = forward.
-- Tap / click the map to zoom in or out. The MAP button / M opens the full map (BigMap).
-- Route = true on a marker draws the quickest road route to it (purple line).
-- Markers: any script can put a Vector3Value in PlayerGui.MapMarkers (attributes Icon = text, Color = Color3,
-- Big = true for the current target). Markers further away than the map shows sit on the rim, pointing the way.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local roads = ReplicatedStorage:WaitForChild("MiniMapRoads")
local TOUCH = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

local SIZE = TOUCH and 112 or 170
local ZOOMS = { 100, 170, 380, 700 } -- how many studs from the middle to the edge (4 zoom levels)
local zoom = 2 -- Default starting zoom level is 170 (2nd option)
local FOV = 20
local hidden = false

local gui = Instance.new("ScreenGui")
gui.Name = "MiniMap"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")

local holder = Instance.new("TextButton") -- a button so it can be tapped to zoom
holder.Text = ""
holder.AutoButtonColor = false
holder.AnchorPoint = Vector2.new(1, 0)
holder.Position = UDim2.new(1, -12, 0, TOUCH and 8 or 62) -- below the test info box
holder.Size = UDim2.fromOffset(SIZE, SIZE)
holder.BackgroundTransparency = 1
holder.Visible = false
holder.Parent = gui

local vp = Instance.new("ViewportFrame")
vp.Size = UDim2.fromScale(1, 1)
vp.BackgroundColor3 = Color3.fromRGB(96, 140, 84) -- grass
vp.BackgroundTransparency = 0.1
vp.Ambient = Color3.fromRGB(110, 110, 115) -- darker so the roads stand out from the grass
vp.LightColor = Color3.fromRGB(120, 120, 120)
vp.LightDirection = Vector3.new(0, -1, 0)
vp.Parent = holder
local round = Instance.new("UICorner"); round.CornerRadius = UDim.new(0.5, 0); round.Parent = vp
local rim = Instance.new("UIStroke"); rim.Color = Color3.fromRGB(20, 20, 25); rim.Thickness = 3; rim.Transparency = 0.2; rim.Parent = vp

local cam = Instance.new("Camera")
cam.FieldOfView = FOV
cam.Parent = vp
vp.CurrentCamera = cam
-- The roads are cut into 600-stud squares and only the squares near you go in the map,
-- so the map stays quick on phones even with all the mountain roads.
local CHUNK = 600
local chunks = {} -- [key] = { src = {road pieces}, f = Model (made when first needed), cx, cz, on }
do
	-- (25 Nov, phones) only note which square each road piece is in. A square's copy is made the first time
	-- it's needed: joining used to copy all ~9,700 pieces at once and keep them all in memory.
	for _, p in roads:GetDescendants() do
		if p:IsA("BasePart") then
			local cx, cz = math.floor(p.Position.X / CHUNK), math.floor(p.Position.Z / CHUNK)
			local k = cx .. "," .. cz
			local c = chunks[k]
			if not c then c = { src = {}, cx = cx, cz = cz, on = false }; chunks[k] = c end
			table.insert(c.src, p)
		end
	end
end
local chunkAt, chunkZoom = 0, nil
local function updateChunks(pos)
	local now = os.clock()
	if now - chunkAt < 0.5 and chunkZoom == zoom then return end
	chunkAt, chunkZoom = now, zoom
	local r = ZOOMS[zoom] + CHUNK -- the map's edge, plus room for long road pieces
	for _, c in chunks do
		local want = math.abs((c.cx + 0.5) * CHUNK - pos.X) <= r and math.abs((c.cz + 0.5) * CHUNK - pos.Z) <= r
		if want ~= c.on then
			c.on = want
			if want and not c.f then
				c.f = Instance.new("Model")
				for _, p in c.src do p:Clone().Parent = c.f end
			end
			if c.f then c.f.Parent = want and vp or nil end
		end
	end
end

-- you (always in the middle, pointing up)
local me = Instance.new("TextLabel")
me.BackgroundTransparency = 1
me.AnchorPoint = Vector2.new(0.5, 0.5)
me.Position = UDim2.fromScale(0.5, 0.5)
me.Size = UDim2.fromOffset(SIZE * 0.14, SIZE * 0.14)
me.Text = "▲"
me.TextScaled = true
me.TextColor3 = Color3.fromRGB(255, 210, 60)
me.TextStrokeTransparency = 0
me.Font = Enum.Font.GothamBlack
me.ZIndex = 3
me.Parent = holder

-- "N" on the rim, so you always know where north is
local north = Instance.new("TextLabel")
north.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
north.AnchorPoint = Vector2.new(0.5, 0.5)
north.Size = UDim2.fromOffset(SIZE * 0.15, SIZE * 0.15)
north.Text = "N"
north.TextScaled = true
north.TextColor3 = Color3.new(1, 1, 1)
north.Font = Enum.Font.GothamBold
north.ZIndex = 3
north.Parent = holder
local nr = Instance.new("UICorner"); nr.CornerRadius = UDim.new(0.5, 0); nr.Parent = north

-- --- NEW ZOOM BUTTONS SETUP ---
local btnSize = TOUCH and 28 or 26 -- Button size based on touch vs PC input
local gap = 6                      -- Small gap between the + and - buttons

-- Container frame for positioning both buttons side by side centered under the map
local btnContainer = Instance.new("Frame")
btnContainer.Name = "ZoomButtons"
btnContainer.AnchorPoint = Vector2.new(1, 0.5)
btnContainer.Position = UDim2.new(0, -8, 0.5, 0) -- just left of the minimap, halfway down
if TOUCH then
	-- (20 Nov) on phones the distance / pay pills sit left of the map: the buttons go under the map instead
	-- (2 Dec, creator: + / - sat on top of View / Exit / Lights) they now sit in the map's two bottom corners,
	-- inside the map's square, so nothing below the map is covered
	btnContainer.AnchorPoint = Vector2.new(0, 0)
	btnContainer.Position = UDim2.fromScale(0, 0)
end
btnContainer.Size = TOUCH and UDim2.fromScale(1, 1) or UDim2.fromOffset((btnSize * 2) + gap, btnSize)
btnContainer.BackgroundTransparency = 1
btnContainer.Parent = holder

-- Helper function to create stylish round zoom buttons
local function createZoomButton(name, text, xPosition)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = UDim2.fromOffset(btnSize, btnSize)
	btn.Position = UDim2.fromOffset(xPosition, 0)
	btn.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
	btn.BackgroundTransparency = 0.2
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = TOUCH and 18 or 14
	btn.Parent = btnContainer

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0.5, 0) -- Makes the buttons round
	btnCorner.Parent = btn

	return btn
end

local zoomInBtn = createZoomButton("ZoomIn", "+", 0)
local zoomOutBtn = createZoomButton("ZoomOut", "−", btnSize + gap)
if TOUCH then
	zoomInBtn.AnchorPoint = Vector2.new(0, 1)
	zoomInBtn.Position = UDim2.new(0, -2, 1, 2)
	zoomOutBtn.AnchorPoint = Vector2.new(1, 1)
	zoomOutBtn.Position = UDim2.new(1, 2, 1, 2)
	zoomInBtn.ZIndex, zoomOutBtn.ZIndex = 4, 4
end

-- Function to update button colors so they look dimmed when at maximum/minimum zoom limits
local function updateButtonStates()
	-- If at index 1 (100 studs), can't zoom in further -> dim the + button
	zoomInBtn.TextTransparency = (zoom == 1) and 0.5 or 0
	zoomInBtn.BackgroundTransparency = (zoom == 1) and 0.6 or 0.2

	-- If at max index (700 studs), can't zoom out further -> dim the - button
	zoomOutBtn.TextTransparency = (zoom == #ZOOMS) and 0.5 or 0
	zoomOutBtn.BackgroundTransparency = (zoom == #ZOOMS) and 0.6 or 0.2
end

-- Button clicks: '+' zooms in (smaller index), '-' zooms out (larger index)
zoomInBtn.Activated:Connect(function()
	if zoom > 1 then
		zoom = zoom - 1
		updateButtonStates()
	end
end)

zoomOutBtn.Activated:Connect(function()
	if zoom < #ZOOMS then
		zoom = zoom + 1
		updateButtonStates()
	end
end)

-- Tap the minimap itself to cycle through all 4 zoom levels
holder.Activated:Connect(function()
	zoom = zoom % #ZOOMS + 1
	updateButtonStates()
end)

-- Initialize button appearance at startup
updateButtonStates()

---------------------------------------------------------------- markers (jobs etc.)
local markerFolder = player.PlayerGui:FindFirstChild("MapMarkers") or Instance.new("Folder")
markerFolder.Name = "MapMarkers"
markerFolder.Parent = player.PlayerGui
local markerGuis = {} -- [Vector3Value] = label
local function markerGui(v)
	local g = markerGuis[v]
	if g then return g end
	g = Instance.new("TextLabel")
	g.AnchorPoint = Vector2.new(0.5, 0.5)
	g.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
	g.BackgroundTransparency = 0.15
	g.TextScaled = true
	g.Font = Enum.Font.GothamBold
	g.TextColor3 = Color3.new(1, 1, 1)
	g.ZIndex = 4
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0.5, 0); c.Parent = g
	local st = Instance.new("UIStroke"); st.Thickness = 2; st.Parent = g
	local pad = Instance.new("UIPadding"); for _, k in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do pad[k] = UDim.new(0.12, 0) end; pad.Parent = g
	g.Parent = holder
	markerGuis[v] = g
	v.Destroying:Connect(function() g:Destroy(); markerGuis[v] = nil end)
	return g
end
local function drawMarkers(pos, look)
	local right = Vector3.new(-look.Z, 0, look.X)
	local radius = ZOOMS[zoom]
	for _, v in markerFolder:GetChildren() do
		if v:IsA("Vector3Value") then
			local g = markerGui(v)
			local big = v:GetAttribute("Big") == true
			local dot = v:GetAttribute("Dot") == true -- (round 49: job places are small quiet dots)
			local px = dot and math.max(6, SIZE * 0.06) or SIZE * (big and 0.2 or 0.15)
			g.Size = UDim2.fromOffset(px, px)
			g.Text = dot and "" or (v:GetAttribute("Icon") or "•")
			local col = v:GetAttribute("Color") or Color3.fromRGB(255, 200, 40)
			g.UIStroke.Color = col
			local rel = v.Value - pos
			local x, y = rel:Dot(right) / radius, -rel:Dot(look) / radius -- map units, -1..1 = edge
			local d = math.sqrt(x * x + y * y)
			local edge = 0.84
			local onRim = d > edge
			if onRim then x, y = x / d * edge, y / d * edge end
			g.Position = UDim2.fromScale(0.5 + x * 0.5, 0.5 + y * 0.5)
			g.BackgroundColor3 = (onRim or dot) and col or Color3.fromRGB(20, 20, 25)
			g.TextColor3 = onRim and Color3.fromRGB(20, 20, 25) or Color3.new(1, 1, 1)
			g.Visible = not (onRim and v:GetAttribute("NoRim") == true)
		end
	end
end

---------------------------------------------------------------- places (villages, cliff buildings, caves...)
-- ReplicatedStorage.MapPlaces: Vector3Values with Icon and Label attributes. They only show when they are
-- inside the map (never on the rim), and the name shows when you are zoomed in a bit.
-- (22 Nov, creator: "the minimap has way too many things") the minimap only shows the main buildings
-- (Mini = true) and the job boards (Job = true, green ring). The big map (M) still shows every place.
local placeFolder = ReplicatedStorage:FindFirstChild("MapPlaces")
local placeGuis = {}
local function placeGui(v)
	local g = placeGuis[v]
	if g then return g end
	g = Instance.new("TextLabel")
	g.AnchorPoint = Vector2.new(0.5, 0.5)
	g.BackgroundColor3 = Color3.fromRGB(245, 245, 240)
	g.BackgroundTransparency = 0.1
	g.TextScaled = true
	g.Font = Enum.Font.GothamBold
	g.Size = UDim2.fromOffset(SIZE * 0.11, SIZE * 0.11)
	g.ZIndex = 2
	g.Text = v:GetAttribute("Icon") or "•"
	local job = v:GetAttribute("Job") == true or v:GetAttribute("Park") == true -- (22 Nov) parking challenges: blue ring
	if job then g.Size = UDim2.fromOffset(SIZE * 0.13, SIZE * 0.13) end
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0.5, 0); c.Parent = g
	local st = Instance.new("UIStroke"); st.Thickness = job and 2.5 or 1.5
	st.Color = job and (v:GetAttribute("Color") or Color3.fromRGB(70, 200, 100)) or Color3.fromRGB(20, 20, 25); st.Parent = g
	local name = Instance.new("TextLabel")
	name.Name = "PlaceName"
	name.BackgroundTransparency = 1
	name.AnchorPoint = Vector2.new(0.5, 0)
	name.Position = UDim2.new(0.5, 0, 1, 1)
	name.Size = UDim2.fromOffset(SIZE * 0.6, TOUCH and 10 or 12)
	name.Font = Enum.Font.GothamBold
	name.TextSize = TOUCH and 9 or 11
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextStrokeTransparency = 0.2
	name.Text = v:GetAttribute("Label") or v.Name
	name.ZIndex = 2
	name.Parent = g
	g.Parent = holder
	placeGuis[v] = g
	return g
end
local function drawPlaces(pos, look)
	if not placeFolder then return end
	local right = Vector3.new(-look.Z, 0, look.X)
	local radius = ZOOMS[zoom]
	for _, v in placeFolder:GetChildren() do
		if v:IsA("Vector3Value") and (v:GetAttribute("Mini") == true or v:GetAttribute("Job") == true or v:GetAttribute("Park") == true) then
			local rel = v.Value - pos
			local x, y = rel:Dot(right) / radius, -rel:Dot(look) / radius
			local inside = x * x + y * y < 0.78 * 0.78
			local g = placeGuis[v]
			if inside then
				g = placeGui(v)
				g.Position = UDim2.fromScale(0.5 + x * 0.5, 0.5 + y * 0.5)
				-- (parking spots: just the P icon here, their names are on the big map)
				g.PlaceName.Visible = (zoom <= 3 or v:GetAttribute("Big") == true) and v:GetAttribute("Park") ~= true
				g.Visible = true
			elseif g then
				g.Visible = false
			end
		end
	end
end

---------------------------------------------------------------- route line (like the GPS line in big city games)
-- When a marker has Route = true (the current delivery target), the quickest way there along the roads
-- is drawn on the map as a bright purple line. It follows real lanes (keep left, proper junction turns)
-- and prefers faster roads. It updates every second or so as you drive, so it starts from where you are.
local RouteFinder = require(ReplicatedStorage:WaitForChild("Traffic"):WaitForChild("RouteFinder"))
-- (25 Nov) the road-surface grid (so the line never cuts through buildings) is built the first time a route is
-- needed (RouteFinder.find starts it), not while the player is still joining
local ROUTE_COLOR = Color3.fromRGB(150, 70, 255)
local routeFolder = Instance.new("Folder")
routeFolder.Name = "Route"
routeFolder.Parent = vp
local routeParts = {}
local routePts = nil
local routeTarget, routeFrom, routeAt, routeZoom = nil, nil, 0, nil
local function routeSeg(i)
	local p = routeParts[i]
	if not p then
		p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.Material = Enum.Material.Neon
		p.Color = ROUTE_COLOR
		p.TopSurface = Enum.SurfaceType.Smooth
		p.Parent = routeFolder
		routeParts[i] = p
	end
	return p
end
local function drawRoute()
	local n = 0
	if routePts then
		local w = ZOOMS[zoom] * 0.055
		for i = 2, #routePts do
			local a, b = routePts[i - 1], routePts[i]
			a = Vector3.new(a.X, a.Y + 2, a.Z)
			b = Vector3.new(b.X, b.Y + 2, b.Z)
			local len = (b - a).Magnitude
			if len > 0.05 then
				n += 1
				local p = routeSeg(n)
				p.Size = Vector3.new(w, 0.2, len + w * 0.9) -- a little longer so the corners join up
				p.CFrame = CFrame.lookAt((a + b) / 2, b)
				p.Transparency = 0
			end
		end
	end
	for i = n + 1, #routeParts do routeParts[i].Transparency = 1 end
	routeZoom = zoom
end
-- squash runs of nearly straight points into one segment (fewer parts = smoother map)
local function simplify(pts)
	if #pts < 3 then return pts end
	local out = { pts[1] }
	for i = 2, #pts - 1 do
		local a, b, c = out[#out], pts[i], pts[i + 1]
		local d1, d2 = (b - a) * Vector3.new(1, 0, 1), (c - b) * Vector3.new(1, 0, 1)
		if d1.Magnitude > 0.01 and d2.Magnitude > 0.01 and d1.Unit:Dot(d2.Unit) < 0.999 or (b - a).Magnitude > 60 then
			table.insert(out, b)
		end
	end
	table.insert(out, pts[#pts])
	return out
end
local function updateRoute(pos, look)
	-- (20 Nov, creator's friend: "the directions didn't show for a delivery") more than one marker can want a
	-- route (the job, the tutorial goal, the next-goal line): the current JOB always wins
	-- (3 Dec, creator's friend: "the purple line is not updating") a place you pick yourself on the big map
	-- (Waypoint) now wins here too, the same as on the big map: before, the minimap kept the job's line
	local target = markerFolder:FindFirstChild("Waypoint")
	if target and not target:IsA("Vector3Value") then target = nil end
	local RANK = { JobTarget = 1, TutorialTarget = 2, NextGoal = 3, FirstGoal = 4 }
	if not target then for _, v in markerFolder:GetChildren() do
		if v:IsA("Vector3Value") and v:GetAttribute("Route") == true then
			if not target or (RANK[v.Name] or 2.5) < (RANK[target.Name] or 2.5) then target = v end
		end
	end end
	if not target then
		if routePts then routePts = nil; routeTarget = nil; drawRoute() end
		return
	end
	local now = os.clock()
	local moved = routeFrom and (pos - routeFrom).Magnitude or math.huge
	local changed = target ~= routeTarget or (routeTarget and routeTarget:GetAttribute("_v") ~= tostring(target.Value))
	if changed or (now - routeAt > 1 and moved > 6) or now - routeAt > 4 then
		routeAt = now
		routeFrom = pos
		routeTarget = target
		target:SetAttribute("_v", tostring(target.Value))
		local ok, path = pcall(RouteFinder.find, pos, look, target.Value)
		if ok and path then
			-- start the line at the car itself
			table.insert(path, 1, Vector3.new(pos.X, path[1].Y, pos.Z))
			routePts = simplify(path)
		else
			-- no road route found (yet): at least a straight line towards it, and try again soon
			routePts = { pos, target.Value }
			routeAt = now - 3
		end
		drawRoute()
	elseif routeZoom ~= zoom then
		drawRoute()
	end
end

-- (M now opens the big map: BigMap script)

-- the driver's seat of the car a passenger seat belongs to (nil for benches, chairs...). Looks up to 3 models up
-- for a VehicleSeat that is a direct child; remembered per seat so it isn't worked out every frame.
local carSeatCache = setmetatable({}, { __mode = "k" })
local function carSeatOf(seat)
	local c = carSeatCache[seat]
	if c ~= nil then return c or nil end
	local found = false
	local m = seat.Parent
	for _ = 1, 3 do
		if not m or m == workspace then break end
		if m:IsA("Model") then
			for _, ch in m:GetChildren() do
				if ch:IsA("VehicleSeat") then found = ch break end
			end
			if found then break end
		end
		m = m.Parent
	end
	carSeatCache[seat] = found
	return found or nil
end

RunService.RenderStepped:Connect(function()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	-- (3 Dec, creator: "even the passenger of the car should be able to see the minimap") any seat in a car
	-- counts, not just the driver's; the map follows the car (its driver's seat), wherever you sit in it
	if seat and not seat:IsA("VehicleSeat") then seat = carSeatOf(seat) end
	local driving = seat ~= nil
	-- (3 Dec, creator: "players should see the minimap even while walking around") it shows on foot too:
	-- it follows the player and turns with the camera; in a car it follows the car as before
	local root = char and char:FindFirstChild("HumanoidRootPart")
	holder.Visible = (driving or root ~= nil) and not hidden or false
	-- other screens (the MAP button) move out of the map's way while it shows
	if player:GetAttribute("MiniMapOn") ~= holder.Visible then player:SetAttribute("MiniMapOn", holder.Visible) end
	if player:GetAttribute("InCarMap") ~= (driving and holder.Visible) then player:SetAttribute("InCarMap", driving and holder.Visible) end
	if not holder.Visible then return end
	local pos = driving and seat.Position or root.Position
	local look = (driving and seat.CFrame.LookVector or workspace.CurrentCamera.CFrame.LookVector) * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
	look = look.Unit
	-- (3 Dec, creator: "if i zoom out too much it cant be seen") at the furthest zoom the map camera sat ~4,000
	-- studs up, past what Roblox draws on lower graphics settings, so the map went blank. Now the camera never goes
	-- higher than MAX_H: zoomed far out, it widens its view instead of climbing.
	local MAX_H = 1500
	local fov = math.max(FOV, math.deg(2 * math.atan(ZOOMS[zoom] / MAX_H)))
	if cam.FieldOfView ~= fov then cam.FieldOfView = fov end
	local height = ZOOMS[zoom] / math.tan(math.rad(fov / 2))
	cam.CFrame = CFrame.lookAt(pos + Vector3.new(0, height, 0), pos, look)
	-- north (-Z in this world) relative to where the car points
	local ang = math.atan2(-look.X, -look.Z) -- 0 when facing north
	local r = 0.5 - 0.075
	north.Position = UDim2.fromScale(0.5 + math.sin(ang) * r, 0.5 - math.cos(ang) * r)
	updateChunks(pos)
	updateRoute(pos, look)
	drawPlaces(pos, look)
	drawMarkers(pos, look)
end)
