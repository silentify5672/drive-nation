-- BigMap: the whole map, full screen (creator 2026-11-13: "expand the minimap to see the whole map ... zoom in and out").
-- Open: the MAP button under the minimap, or M on a keyboard. Close: X or M.
-- Zoom: + / - buttons, mouse wheel, or pinch on a phone. Move: drag. "◎" button: back to you.
-- Shows the roads (ReplicatedStorage.MiniMapRoads), places (ReplicatedStorage.MapPlaces), job markers
-- (PlayerGui.MapMarkers) and the purple GPS route to the job target.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local V = Vector3.new
local TOUCH = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

local FOV = 20
local TANH = math.tan(math.rad(FOV / 2))
local MIN_R, MAX_R = 150, 7000 -- studs from the middle to the top edge
local BG = Color3.fromRGB(96, 140, 84)
local DARK = Color3.fromRGB(20, 20, 25)

local gui = Instance.new("ScreenGui")
gui.Name = "BigMap"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.IgnoreGuiInset = true
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local shade = Instance.new("Frame")
shade.Size = UDim2.fromScale(1, 1)
shade.BackgroundColor3 = Color3.new(0, 0, 0)
shade.BackgroundTransparency = 0.45
shade.Parent = gui

local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.fromScale(0.5, 0.5)
frame.Size = TOUCH and UDim2.new(1, -24, 1, -24) or UDim2.new(1, -120, 1, -100)
frame.BackgroundColor3 = BG
frame.ClipsDescendants = true
frame.Parent = gui
local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0, 14); fc.Parent = frame
local fs = Instance.new("UIStroke"); fs.Color = DARK; fs.Thickness = 3; fs.Parent = frame

local vp = Instance.new("ViewportFrame")
vp.Size = UDim2.fromScale(1, 1)
vp.BackgroundColor3 = BG
vp.BackgroundTransparency = 0
vp.Ambient = Color3.fromRGB(110, 110, 115)
vp.LightColor = Color3.fromRGB(120, 120, 120)
vp.LightDirection = V(0, -1, 0)
vp.Active = true
vp.Parent = frame
local cam = Instance.new("Camera")
cam.FieldOfView = FOV
cam.Parent = vp
vp.CurrentCamera = cam

local overlay = Instance.new("Frame") -- labels go here (on top of the 3D view)
overlay.Size = UDim2.fromScale(1, 1)
overlay.BackgroundTransparency = 1
overlay.ZIndex = 2
overlay.Parent = frame

local function button(text, pos, size)
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(1, 0)
	b.Position = pos
	b.Size = UDim2.fromOffset(size, size)
	b.BackgroundColor3 = DARK
	b.BackgroundTransparency = 0.15
	b.Text = text
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = TOUCH and 22 or 20
	b.ZIndex = 5
	b.Parent = frame
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0.5, 0); c.Parent = b
	return b
end
local BS = TOUCH and 46 or 40
local closeBtn = button("X", UDim2.new(1, -12, 0, 12), BS)
closeBtn.Name = "Close"
closeBtn.BackgroundColor3 = Color3.fromRGB(150, 40, 40)
local zoomIn = button("+", UDim2.new(1, -12, 0, 12 + (BS + 10)), BS)
zoomIn.Name = "ZoomIn"
local zoomOut = button("−", UDim2.new(1, -12, 0, 12 + (BS + 10) * 2), BS)
zoomOut.Name = "ZoomOut"
local meBtn = button("◎", UDim2.new(1, -12, 0, 12 + (BS + 10) * 3), BS)
meBtn.Name = "Me"
frame.Name = "Map"

local title = Instance.new("TextLabel")
title.BackgroundColor3 = DARK
title.BackgroundTransparency = 0.2
title.Position = UDim2.fromOffset(12, 12)
title.Size = UDim2.fromOffset(TOUCH and 200 or 260, TOUCH and 30 or 34)
title.Font = Enum.Font.GothamBold
title.TextSize = TOUCH and 15 or 17
title.TextColor3 = Color3.new(1, 1, 1)
title.Text = "MAP"
title.Size = UDim2.fromOffset(TOUCH and 70 or 80, TOUCH and 30 or 34)
title.ZIndex = 5
title.Parent = frame
local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(0, 8); tc.Parent = title

-- (round 49, creator) help line along the bottom, like the brief's screenshot
local help = Instance.new("TextLabel")
help.AnchorPoint = Vector2.new(0.5, 1)
help.Position = UDim2.new(0.5, 0, 1, -8)
help.Size = UDim2.new(1, -24, 0, TOUCH and 20 or 22)
help.BackgroundTransparency = 1
help.Font = Enum.Font.GothamBold
help.TextSize = TOUCH and 12 or 14
help.TextColor3 = Color3.new(1, 1, 1)
help.TextStrokeTransparency = 0.3
help.Text = TOUCH and "Drag to look around • Pinch to zoom • Tap to set a waypoint" or "Drag to look around • Scroll to zoom • M to close • Click to set a waypoint"
help.ZIndex = 5
help.Parent = frame

-- clear-waypoint button (only while a waypoint is set)
local clearBtn = Instance.new("TextButton")
clearBtn.AnchorPoint = Vector2.new(0, 0)
clearBtn.Position = UDim2.fromOffset(12 + (TOUCH and 70 or 80) + 8, 12)
clearBtn.Size = UDim2.fromOffset(TOUCH and 130 or 150, TOUCH and 30 or 34)
clearBtn.BackgroundColor3 = Color3.fromRGB(120, 50, 170)
clearBtn.Text = "Clear waypoint"
clearBtn.TextColor3 = Color3.new(1, 1, 1)
clearBtn.Font = Enum.Font.GothamBold
clearBtn.TextSize = TOUCH and 13 or 15
clearBtn.Visible = false
clearBtn.ZIndex = 5
clearBtn.Parent = frame
local cbc = Instance.new("UICorner"); cbc.CornerRadius = UDim.new(0, 8); cbc.Parent = clearBtn

---------------------------------------------------------------- view
local center = V(0, 0, 1500)
local radius = 1500
local built = false
local function build()
	if built then return end
	built = true
	local roads = ReplicatedStorage:FindFirstChild("MiniMapRoads")
	if roads then roads:Clone().Parent = vp end
end
local function focusPos()
	local char = player.Character
	local root = char and (char:FindFirstChild("HumanoidRootPart"))
	return root and root.Position or V(0, 0, 0)
end
local function aspect()
	local s = vp.AbsoluteSize
	return s.Y > 0 and s.X / s.Y or 1.6
end
local function updateCamera()
	local h = radius / TANH
	cam.CFrame = CFrame.lookAt(V(center.X, center.Y + h, center.Z), V(center.X, center.Y, center.Z), V(0, 0, -1))
end
-- world -> position in the frame (0..1), north up
local function project(p)
	local h = radius / TANH
	local depth = h - (p.Y - center.Y)
	if depth < 1 then depth = 1 end
	local half = depth * TANH
	local x = (p.X - center.X) / (half * aspect())
	local y = (p.Z - center.Z) / half
	return 0.5 + x * 0.5, 0.5 + y * 0.5
end
local function screenToWorld(sx, sy) -- sx, sy in pixels inside the frame
	local s = vp.AbsoluteSize
	local half = radius
	local x = (sx / s.X - 0.5) * 2 * half * aspect()
	local z = (sy / s.Y - 0.5) * 2 * half
	return V(center.X + x, center.Y, center.Z + z)
end
local function zoomAt(factor, sx, sy)
	local before = sx and screenToWorld(sx, sy)
	radius = math.clamp(radius * factor, MIN_R, MAX_R)
	if before then
		local after = screenToWorld(sx, sy)
		center += V(before.X - after.X, 0, before.Z - after.Z)
	end
end

---------------------------------------------------------------- labels
local labels = {} -- [instance] = TextLabel
local function label(key, icon, name, colour, big)
	local g = labels[key]
	if not g then
		g = Instance.new("TextLabel")
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.BackgroundColor3 = Color3.fromRGB(245, 245, 240)
		g.BackgroundTransparency = 0.1
		g.TextScaled = true
		g.Font = Enum.Font.GothamBold
		g.ZIndex = 3
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0.5, 0); c.Parent = g
		local st = Instance.new("UIStroke"); st.Thickness = 2; st.Parent = g
		local n = Instance.new("TextLabel")
		n.Name = "PlaceName"
		n.BackgroundTransparency = 1
		n.AnchorPoint = Vector2.new(0.5, 0)
		n.Position = UDim2.new(0.5, 0, 1, 2)
		n.Size = UDim2.fromOffset(160, 14)
		n.Font = Enum.Font.GothamBold
		n.TextSize = TOUCH and 11 or 13
		n.TextColor3 = Color3.new(1, 1, 1)
		n.TextStrokeTransparency = 0.2
		n.ZIndex = 3
		n.Parent = g
		g.Parent = overlay
		labels[key] = g
	end
	g.Text = icon
	g.UIStroke.Color = colour or DARK
	g.PlaceName.Text = name or ""
	local px = big and (TOUCH and 30 or 34) or (TOUCH and 22 or 24)
	g.Size = UDim2.fromOffset(px, px)
	return g
end
local function place(g, pos, showName)
	local x, y = project(pos)
	local inside = x > -0.05 and x < 1.05 and y > -0.05 and y < 1.05
	g.Visible = inside
	if inside then g.Position = UDim2.fromScale(x, y) end
	g.PlaceName.Visible = showName
end

local me = Instance.new("TextLabel")
me.AnchorPoint = Vector2.new(0.5, 0.5)
me.BackgroundTransparency = 1
me.Size = UDim2.fromOffset(TOUCH and 28 or 32, TOUCH and 28 or 32)
me.Text = "▲"
me.TextScaled = true
me.Font = Enum.Font.GothamBlack
me.TextColor3 = Color3.fromRGB(255, 210, 60)
me.TextStrokeTransparency = 0
me.ZIndex = 4
me.Parent = overlay

---------------------------------------------------------------- route (same as the minimap's purple line)
local RouteFinder = require(ReplicatedStorage:WaitForChild("Traffic"):WaitForChild("RouteFinder"))
local routeFolder = Instance.new("Folder")
routeFolder.Name = "Route"
routeFolder.Parent = vp
local routeParts, routePts, routeAt = {}, nil, 0
local function drawRoute()
	local n = 0
	if routePts then
		local w = radius * 0.012
		for i = 2, #routePts do
			local a, b = routePts[i - 1] + V(0, 3, 0), routePts[i] + V(0, 3, 0)
			local len = (b - a).Magnitude
			if len > 0.05 then
				n += 1
				local p = routeParts[n]
				if not p then
					p = Instance.new("Part")
					p.Anchored = true
					p.CanCollide = false
					p.Material = Enum.Material.Neon
					p.Color = Color3.fromRGB(150, 70, 255)
					p.Parent = routeFolder
					routeParts[n] = p
				end
				p.Size = V(w, 0.2, len + w * 0.9)
				p.CFrame = CFrame.lookAt((a + b) / 2, b)
				p.Transparency = 0
			end
		end
	end
	for i = n + 1, #routeParts do routeParts[i].Transparency = 1 end
end
local routeRadius
local function updateRoute()
	if routeRadius ~= radius and routePts then routeRadius = radius drawRoute() end -- line width follows the zoom
	if os.clock() - routeAt < 2 then return end
	routeAt = os.clock()
	local markers = player.PlayerGui:FindFirstChild("MapMarkers")
	-- the player's own waypoint comes first, then a job's target
	local target = markers and markers:FindFirstChild("Waypoint")
	if not target then
		-- (20 Nov) the current job wins over the tutorial / next-goal routes
		local RANK = { JobTarget = 1, TutorialTarget = 2, NextGoal = 3, FirstGoal = 4 }
		for _, v in (markers and markers:GetChildren() or {}) do
			if v:IsA("Vector3Value") and v:GetAttribute("Route") == true then
				if not target or (RANK[v.Name] or 2.5) < (RANK[target.Name] or 2.5) then target = v end
			end
		end
	end
	if not target then routePts = nil drawRoute() return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	local from = seat and seat.Position or focusPos()
	local look = seat and seat.CFrame.LookVector or nil
	local ok, path = pcall(RouteFinder.find, from, look, target.Value)
	routePts = ok and path or nil
	drawRoute()
end

---------------------------------------------------------------- open / close
local open = false
local function setOpen(v)
	open = v
	gui.Enabled = v
	if v then
		build()
		center = focusPos()
		radius = 1200
		routeAt = 0
	end
end
closeBtn.Activated:Connect(function() setOpen(false) end)
zoomIn.Activated:Connect(function() zoomAt(0.5) end)
zoomOut.Activated:Connect(function() zoomAt(2) end)
meBtn.Activated:Connect(function() center = focusPos() end)

-- the MAP button: right-hand side, just under the minimap (on foot too). M on a keyboard.
do
	local bg = Instance.new("ScreenGui")
	bg.Name = "BigMapButton"
	bg.ResetOnSpawn = false
	bg.DisplayOrder = 5
	bg.Parent = player.PlayerGui
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(1, 0)
	local w, h = TOUCH and 70 or 84, TOUCH and 30 or 28
	-- (minimap: 12 from the right, top at 8 / 62, size 112 / 170)
	b.Position = UDim2.new(1, -12 - ((TOUCH and 112 or 170) - w) / 2, 0, TOUCH and (8 + 112 + 8) or (62 + 170 + 8))
	b.Size = UDim2.fromOffset(w, h)
	b.BackgroundColor3 = DARK
	b.BackgroundTransparency = 0.2
	b.Text = TOUCH and "🗺 MAP" or "🗺 MAP (M)"
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.Parent = bg
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0.5, 0); c.Parent = b
	b.Activated:Connect(function() setOpen(not open) end)
	-- (2026-11-17, creator: phone buttons overlapping) on a phone in a car the View / Exit / Lights row came up
	-- under the MAP button, so while driving it sits left of the minimap, under the km and cash-per-drive pills
	if TOUCH then
		local onFoot = b.Position
		task.spawn(function()
			while b.Parent do
				local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				local seat = hum and hum.SeatPart
				-- (3 Dec) passengers see the minimap too, so follow the minimap itself, not just the driver's seat
				local inCar = player:GetAttribute("InCarMap") == true or (seat and seat:IsA("VehicleSeat"))
				local want = inCar and UDim2.new(1, -(112 + 24), 0, 8 + 30 + 4 + 26 + 6) or onFoot
				if b.Position ~= want then b.Position = want end
				task.wait(0.3)
			end
		end)
	end
end
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.M then setOpen(not open) end
end)

---------------------------------------------------------------- waypoint (round 49): a short tap / click sets it, dragging still moves the map
local RouteSnap = RouteFinder.snap
local function markerFolder()
	local f = player.PlayerGui:FindFirstChild("MapMarkers")
	if not f then
		f = Instance.new("Folder")
		f.Name = "MapMarkers"
		f.Parent = player.PlayerGui
	end
	return f
end
local function setWaypoint(pos)
	local f = markerFolder()
	local w = f:FindFirstChild("Waypoint") or Instance.new("Vector3Value")
	w.Name = "Waypoint"
	w.Value = pos
	w:SetAttribute("Route", true)
	w:SetAttribute("Icon", "📍")
	w:SetAttribute("Color", Color3.fromRGB(150, 70, 255))
	w.Parent = f
	routeAt = 0
end
local function clearWaypoint()
	local f = player.PlayerGui:FindFirstChild("MapMarkers")
	local w = f and f:FindFirstChild("Waypoint")
	if w then w:Destroy() end
	routeAt = 0
end
clearBtn.Activated:Connect(clearWaypoint)
_G.DN_SetWaypoint = setWaypoint -- (the job board's "Set GPS route" uses the same waypoint)
-- arriving clears it
task.spawn(function()
	while true do
		task.wait(0.5)
		local f = player.PlayerGui:FindFirstChild("MapMarkers")
		local w = f and f:FindFirstChild("Waypoint")
		clearBtn.Visible = w ~= nil
		if w then
			local p = focusPos()
			if Vector3.new(p.X - w.Value.X, 0, p.Z - w.Value.Z).Magnitude < 30 then w:Destroy() end
		end
	end
end)

---------------------------------------------------------------- drag, wheel, pinch
local dragging, lastPos
local tapStart, tapAt, pinched
vp.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = input
		lastPos = input.Position
		tapStart, tapAt, pinched = input.Position, os.clock(), false
	end
end)
vp.InputEnded:Connect(function(input)
	if not tapStart then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
	local moved = (Vector2.new(input.Position.X, input.Position.Y) - Vector2.new(tapStart.X, tapStart.Y)).Magnitude
	local quick = os.clock() - tapAt < 0.35
	tapStart = nil
	if moved < 8 and quick and not pinched then
		-- input positions skip the top bar; this map ignores it (IgnoreGuiInset), so add the top bar back
		local inset = game:GetService("GuiService"):GetGuiInset()
		local rel = Vector2.new(input.Position.X, input.Position.Y) + inset - vp.AbsolutePosition
		local world = screenToWorld(rel.X, rel.Y)
		local snapped = RouteSnap and RouteSnap(world)
		if snapped then setWaypoint(snapped) end
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if not open then return end
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		local m = UserInputService:GetMouseLocation() - vp.AbsolutePosition -- (both are full-screen: IgnoreGuiInset)
		zoomAt(input.Position.Z > 0 and 0.8 or 1.25, m.X, m.Y)
	elseif dragging and (input == dragging or (input.UserInputType == Enum.UserInputType.MouseMovement and dragging.UserInputType == Enum.UserInputType.MouseButton1)) and lastPos then
		local d = input.Position - lastPos
		lastPos = input.Position
		local s = vp.AbsoluteSize
		center -= V(d.X / s.X * 2 * radius * aspect(), 0, d.Y / s.Y * 2 * radius)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input == dragging or input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = nil end
end)
local pinchStart
UserInputService.TouchPinch:Connect(function(_, scale, _, state)
	if not open then return end
	pinched = true
	if state == Enum.UserInputState.Begin then pinchStart = radius
	elseif pinchStart and scale > 0 then
		radius = math.clamp(pinchStart / scale, MIN_R, MAX_R)
		dragging = nil
	end
end)

---------------------------------------------------------------- every frame while open
RunService.RenderStepped:Connect(function()
	if not open then return end
	gui:SetAttribute("Radius", radius)
	updateCamera()
	-- you
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		local x, y = project(root.Position)
		me.Visible = x > 0 and x < 1 and y > 0 and y < 1
		me.Position = UDim2.fromScale(x, y)
		local lv = root.CFrame.LookVector
		me.Rotation = math.deg(math.atan2(lv.X, -lv.Z))
	end
	-- places
	local places = ReplicatedStorage:FindFirstChild("MapPlaces")
	for _, v in (places and places:GetChildren() or {}) do
		if v:IsA("Vector3Value") then
			local big = v:GetAttribute("Big") == true
			-- (22 Nov) job boards (Job = true) get a green ring
			local g = label(v, v:GetAttribute("Icon") or "•", v:GetAttribute("Label") or v.Name, (v:GetAttribute("Job") or v:GetAttribute("Park")) and (v:GetAttribute("Color") or Color3.fromRGB(70, 200, 100)) or DARK, big)
			-- zoomed far out: only the villages; names only when zoomed in (they overlap otherwise)
			place(g, v.Value, big or radius < 1000)
			if not big and radius > 3500 then g.Visible = false end
		end
	end
	-- job markers (depots, the job target)
	local markers = player.PlayerGui:FindFirstChild("MapMarkers")
	for _, v in (markers and markers:GetChildren() or {}) do
		if v:IsA("Vector3Value") then
			local dot = v:GetAttribute("Dot") == true -- (round 49: job places are small quiet dots)
			local g = label(v, dot and "" or (v:GetAttribute("Icon") or "•"), v:GetAttribute("PlayerName") or "", v:GetAttribute("Color"), not dot)
			if dot then
				g.Size = UDim2.fromOffset(TOUCH and 9 or 10, TOUCH and 9 or 10)
				g.BackgroundColor3 = v:GetAttribute("Color") or Color3.fromRGB(255, 200, 40)
			end
			place(g, v.Value, v:GetAttribute("PlayerName") ~= nil)
		end
	end
	for k, g in labels do
		if not k.Parent then g:Destroy() labels[k] = nil end
	end
	updateRoute()
end)
