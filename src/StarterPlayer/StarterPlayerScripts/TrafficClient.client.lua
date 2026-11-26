-- TrafficClient: far-away "background" traffic, drawn only on this player's computer.
-- These are simple shapes that slide along the lane map 340-1500 studs away so the town looks busy.
-- When you get close they fade out, and the real AI cars (TrafficServer) take over near you.
-- Also adds the small "Traffic" button (top-left) so each player can pick their own amount.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local TrafficFolder = ReplicatedStorage:WaitForChild("Traffic")
local Graph = require(TrafficFolder:WaitForChild("RoadGraph"))
local POS, NXT, LIMIT, CTRL, KIND = Graph.pos, Graph.nxt, Graph.limit, Graph.ctrl, Graph.kind
local prefEvent = TrafficFolder:WaitForChild("SetTrafficPref", 30)
-- (2026-11-17, phone lag) phones start on Low traffic (once; the Traffic button still changes it)
task.spawn(function()
	local UIS = game:GetService("UserInputService")
	local touch = (UIS.TouchEnabled and not UIS.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true
	if not touch or not prefEvent then return end
	local t0 = os.clock()
	while player:GetAttribute("DataStatus") == nil and os.clock() - t0 < 20 do task.wait(0.5) end
	if player:GetAttribute("PhoneTrafficSet") ~= true then prefEvent:FireServer("Low", "phoneDefault") end
end)

local V = Vector3.new
local COUNT = { Off = 0, Low = 20, Medium = 45, High = 80 }
local ORDER = { Off = 0, Low = 1, Medium = 2, High = 3 }
local NEAR, FADE, FAR = 340, 30, 1500

-- nodes a background car may start on
local starts = {}
for i = 1, Graph.count do
	if KIND[i] == nil and #NXT[i] > 0 and not CTRL[i] then table.insert(starts, i) end
end

-- traffic lights (so background cars also stop at red)
local signalOf = {}
for i, c in CTRL do
	if c:sub(1, 2) == "L:" then
		local inst = game
		for part in c:sub(3):gmatch("[^%.]+") do
			if inst == game then inst = (part == "Workspace") and workspace or game:FindFirstChild(part) else inst = inst and inst:FindFirstChild(part) end
		end
		signalOf[i] = inst
	end
end

local folder = Instance.new("Folder")
folder.Name = "BackgroundTraffic"
folder.Parent = workspace

local COLOURS = {
	Color3.fromRGB(200, 40, 40), Color3.fromRGB(30, 80, 170), Color3.fromRGB(235, 235, 235), Color3.fromRGB(25, 25, 28),
	Color3.fromRGB(150, 150, 155), Color3.fromRGB(40, 110, 60), Color3.fromRGB(110, 60, 140), Color3.fromRGB(80, 160, 200),
}

local function part(size, colour)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size = size
	p.Color = colour
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = folder
	return p
end

local cars = {}
local occupied = {} -- node -> car (stops background cars driving through each other)

local function makeCar()
	local r = math.random()
	local kind = r < 0.05 and "Bus" or r < 0.17 and "Van" or r < 0.29 and "Taxi" or "Car"
	local colour = kind == "Taxi" and Color3.fromRGB(240, 190, 30) or kind == "Bus" and Color3.fromRGB(190, 30, 30)
		or kind == "Van" and Color3.fromRGB(235, 235, 235) or COLOURS[math.random(1, #COLOURS)]
	local c = { kind = kind, parts = {}, offs = {}, fade = -1 }
	if kind == "Bus" then
		c.parts[1] = part(V(6.8, 7, 28), colour); c.offs[1] = CFrame.new(0, 4.3, 0)
		c.parts[2] = part(V(6.9, 1.6, 26), Color3.fromRGB(30, 35, 45)); c.offs[2] = CFrame.new(0, 5.6, 0)
		c.len, c.speed = 28, 0.7
	elseif kind == "Van" then
		c.parts[1] = part(V(6, 2.4, 15), colour); c.offs[1] = CFrame.new(0, 2, 0)
		c.parts[2] = part(V(5.8, 3.4, 10), colour); c.offs[2] = CFrame.new(0, 4.8, 2)
		c.len, c.speed = 15, 0.85
	else
		c.parts[1] = part(V(5.6, 1.8, 12.4), colour); c.offs[1] = CFrame.new(0, 1.7, 0)
		c.parts[2] = part(V(5, 1.6, 6.4), Color3.fromRGB(40, 45, 55)); c.offs[2] = CFrame.new(0, 3.3, 0.6)
		c.len, c.speed = 12.4, 0.85 + math.random() * 0.2
	end
	return c
end

local function camPos()
	return workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position or Vector3.zero
end

local function flatDist(a, b) return ((a - b) * V(1, 0, 1)).Magnitude end

local function pickNext(c, i)
	local opts = NXT[i]
	if #opts == 0 then return nil end
	local good = {}
	for _, j in opts do
		if #NXT[j] > 0 and not (c.kind == "Bus" and LIMIT[j] < 50) then table.insert(good, j) end
	end
	if #good == 0 then good = opts end
	return good[math.random(1, #good)]
end

local function place(c)
	local cam = camPos()
	for _ = 1, 30 do
		local i = starts[math.random(1, #starts)]
		local d = flatDist(POS[i], cam)
		if d > NEAR + 60 and d < FAR and not occupied[i] then
			local j = pickNext(c, i)
			if j and not occupied[j] then
				if c.a then occupied[c.a] = nil end
				c.a, c.b, c.t = i, j, 0
				occupied[i] = c
				return true
			end
		end
	end
	return false
end

local function setTransparency(c, t)
	if c.fade == t then return end
	c.fade = t
	for _, p in c.parts do p.Transparency = t end
end

local function removeCar(k)
	local c = cars[k]
	if c.a and occupied[c.a] == c then occupied[c.a] = nil end
	for _, p in c.parts do p:Destroy() end
	table.remove(cars, k)
end

-- how many background cars this player wants
local function wanted()
	local server = workspace:GetAttribute("TrafficLevel") or "Medium"
	local pref = player:GetAttribute("TrafficPref") or "Medium"
	if not ORDER[server] then server = "Medium" end
	if not ORDER[pref] then pref = "Medium" end
	return COUNT[ORDER[pref] < ORDER[server] and pref or server]
end

local partsList, cfList = {}, {}
RunService.Heartbeat:Connect(function(dt)
	-- add / remove cars to match the setting
	local want = wanted()
	if #cars < want then
		local c = makeCar()
		if place(c) then table.insert(cars, c) else for _, p in c.parts do p:Destroy() end end
	elseif #cars > want then
		removeCar(#cars)
	end

	local cam = camPos()
	table.clear(partsList)
	table.clear(cfList)
	for k = #cars, 1, -1 do
		local c = cars[k]
		local a, b = c.a, c.b
		local pa, pb = POS[a], POS[b]
		local segLen = math.max(0.1, flatDist(pa, pb))
		-- stop at red lights and behind other background cars
		local go = true
		local sig = signalOf[b]
		if sig then
			local st = sig:GetAttribute("State")
			if st == "Red" or st == "RedAmber" or st == "Amber" then go = false end
		end
		local holder = occupied[b]
		if holder and holder ~= c then go = false end
		local speed = (LIMIT[a] or 30) * c.speed
		if KIND[a] == "ring" then speed = math.min(speed, 18) elseif KIND[a] == "uturn" then speed = 9 end
		local t = c.t + speed * dt / segLen
		if t >= 1 then
			if go then
				local n = pickNext(c, b)
				if occupied[a] == c then occupied[a] = nil end
				occupied[b] = c
				c.a = b
				if n then
					c.b, c.t = n, math.min(t - 1, 0.5)
				else
					place(c) -- dead end: start again somewhere else
				end
			else
				c.t = 0.999
			end
		else
			c.t = t
		end
		local p = POS[c.a]:Lerp(POS[c.b], c.t)
		local d = flatDist(p, cam)
		if d < NEAR or d > FAR + 200 then
			-- too close (the real AI cars are here) or too far: start again somewhere else
			if not place(c) then removeCar(k) continue end
			p = POS[c.a]
			setTransparency(c, 1)
		else
			setTransparency(c, d < NEAR + FADE and math.floor((1 - (d - NEAR) / FADE) * 10) / 10 or 0)
		end
		local dir = POS[c.b] - POS[c.a]
		if dir.Magnitude < 0.05 then dir = V(0, 0, -1) end
		local base = CFrame.lookAt(p, p + dir)
		for n, pt in c.parts do
			table.insert(partsList, pt)
			table.insert(cfList, base * c.offs[n])
		end
	end
	if #partsList > 0 then workspace:BulkMoveTo(partsList, cfList, Enum.BulkMoveMode.FireCFrameChanged) end
end)

---------------------------------------------------------------- the player's own traffic setting
local gui = Instance.new("ScreenGui")
gui.Name = "TrafficSetting"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local button = Instance.new("TextButton")
button.AnchorPoint = Vector2.new(0, 0)
button.Position = UDim2.new(0, 12, 0, 12)
button.Size = UDim2.new(0, 0, 0, 26)
button.AutomaticSize = Enum.AutomaticSize.X -- grows to fit "Traffic: High (server Medium)"
local pad = Instance.new("UIPadding")
pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
pad.Parent = button
button.BackgroundColor3 = Color3.fromRGB(25, 28, 36)
button.BackgroundTransparency = 0.35
button.TextColor3 = Color3.new(1, 1, 1)
button.Font = Enum.Font.GothamMedium
button.TextSize = 14
button.Parent = gui
Instance.new("UICorner", button).CornerRadius = UDim.new(0, 6)

local LEVELS = { "Off", "Low", "Medium", "High" }
local function refresh()
	local pref = player:GetAttribute("TrafficPref") or "Medium"
	local server = workspace:GetAttribute("TrafficLevel") or "Medium"
	button.Text = "Traffic: " .. pref .. ((ORDER[server] or 2) < (ORDER[pref] or 2) and " (server " .. server .. ")" or "")
end
button.MouseButton1Click:Connect(function()
	local pref = player:GetAttribute("TrafficPref") or "Medium"
	local idx = table.find(LEVELS, pref) or 3
	local nextLevel = LEVELS[idx % #LEVELS + 1]
	if prefEvent then prefEvent:FireServer(nextLevel) end
end)
player:GetAttributeChangedSignal("TrafficPref"):Connect(refresh)
workspace:GetAttributeChangedSignal("TrafficLevel"):Connect(refresh)
refresh()
