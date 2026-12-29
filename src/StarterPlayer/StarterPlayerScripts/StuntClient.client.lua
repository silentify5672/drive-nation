-- StuntClient (25 Nov): jumps in Rustvale (ReplicatedStorage.StuntZones).
--   * In the air in Rustvale your car floats (more with more speed), keeps level and lands softly on its wheels:
--     all in ReplicatedStorage.StuntPhysics (26 Nov), shared with the Studio ramp test rig.
--   * Shows the jump card from StuntServer: "Nice jump!  2.1 s · 24 m  +$80" (the small toast at the top).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Zones = require(ReplicatedStorage:WaitForChild("StuntZones"))
local remote = ReplicatedStorage:WaitForChild("StuntEvent")

local Physics = require(ReplicatedStorage:WaitForChild("StuntPhysics"))
local state, forCar

local function clear()
	if state then Physics.destroy(state) end
	state, forCar = nil, nil
end

RunService.Heartbeat:Connect(function()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if not (seat and seat:IsA("VehicleSeat") and seat.Name == "DriverSeat") then if forCar then clear() end return end
	local car = seat.Parent
	local ch = car and car:FindFirstChild("Chassis")
	-- bikes keep themselves upright and level (BikeClient); the car stunt float would fight that
	if not ch or car:GetAttribute("InTest") or car:GetAttribute("BikeId") then if forCar then clear() end return end
	if forCar ~= car then
		clear()
		state, forCar = Physics.new(car, ch), car
	end
	Physics.step(state, player.Character)
end)

---------------------------------------------------------------- the jump card
local function money(n)
	local s = tostring(math.floor(n))
	local r
	repeat s, r = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2") until r == 0
	return "$" .. s
end

remote.OnClientEvent:Connect(function(kind, d)
	local lt = player.PlayerGui:FindFirstChild("LocalToast")
	if not lt then return end
	if kind == "Jump" then
		local line = string.format("%.1f s  ·  %d m", d.air, math.floor(d.m + 0.5))
		if d.cash and d.cash > 0 then line ..= "  ·  +" .. money(d.cash) end
		if d.capped and (d.cash or 0) == 0 then line ..= "  ·  jump cash done for today" end
		local title = d.record and "New best jump!" or (d.air >= 2.5 and "Huge jump!" or (d.air >= 1.4 and "Big jump!" or "Nice jump!"))
		local colour = d.record and Color3.fromRGB(255, 200, 40) or Color3.fromRGB(120, 220, 140)
		lt:Fire({ icon = d.record and "🏆" or "🚀", title = title, text = line, colour = colour, time = d.record and 4 or 2.6 })
	elseif kind == "Crash" then
		lt:Fire({ icon = "💥", title = "Landed on the roof!", text = "Land on your wheels to score", colour = Color3.fromRGB(255, 120, 90), time = 2.4 })
	elseif kind == "Found" then
		local title = d.all and "All stunt jumps found!" or ("Stunt jump " .. d.n .. " of " .. d.total .. " found!")
		lt:Fire({ icon = "⭐", title = title, text = d.title .. "  ·  +" .. money(d.cash), colour = Color3.fromRGB(255, 200, 40), time = d.all and 5 or 3.5 })
	end
end)

---------------------------------------------------------------- stunt jump stars (26 Nov)
-- A small star over each stunt jump in ReplicatedStorage.StuntSpots: gold until you find it, then green.
local GOLD, GREEN = Color3.fromRGB(255, 200, 40), Color3.fromRGB(90, 220, 120)
local stars = {}
local spotsFolder = ReplicatedStorage:WaitForChild("StuntSpots", 10)
if spotsFolder then
	local holder = Instance.new("Folder")
	holder.Name = "StuntStars"
	holder.Parent = workspace
	for _, c in spotsFolder:GetChildren() do
		local lip = c:GetAttribute("Lip")
		if not lip then continue end
		local p = Instance.new("Part")
		p.Name = "Star" .. c.Name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Transparency = 1
		p.Size = Vector3.new(1, 1, 1)
		p.Position = lip + Vector3.new(0, 14, 0)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(110, 46)
		bb.MaxDistance = 450
		bb.LightInfluence = 0
		bb.Parent = p
		local star = Instance.new("TextLabel")
		star.Size = UDim2.new(1, 0, 0.6, 0)
		star.BackgroundTransparency = 1
		star.Font = Enum.Font.GothamBold
		star.TextScaled = true
		star.Text = "★"
		star.TextColor3 = GOLD
		star.TextStrokeTransparency = 0.4
		star.Parent = bb
		local name = Instance.new("TextLabel")
		name.Position = UDim2.new(0, 0, 0.6, 0)
		name.Size = UDim2.new(1, 0, 0.4, 0)
		name.BackgroundTransparency = 1
		name.Font = Enum.Font.GothamBold
		name.TextScaled = true
		name.Text = "STUNT JUMP"
		name.TextColor3 = Color3.new(1, 1, 1)
		name.TextStrokeTransparency = 0.4
		name.Parent = bb
		p.Parent = holder
		stars[c.Name] = { star = star, name = name }
	end
	local function paint()
		local str = player:GetAttribute("StuntFound") or ""
		for id, s in stars do
			local got = string.find(str, "," .. id .. ",", 1, true) ~= nil
			s.star.TextColor3 = got and GREEN or GOLD
			s.name.Text = got and "FOUND" or "STUNT JUMP"
		end
	end
	paint()
	player:GetAttributeChangedSignal("StuntFound"):Connect(paint)
	-- a little bob so they catch the eye (27 Nov: moves the label, not the part, 20 times a second and only
	-- when the camera is within 900 studs of a star, so it costs nothing elsewhere on the map)
	local t, acc = 0, 0
	local bbs = {}
	for _, p in holder:GetChildren() do
		local bb = p:FindFirstChildOfClass("BillboardGui")
		if bb then table.insert(bbs, { bb = bb, pos = p.Position }) end
	end
	RunService.Heartbeat:Connect(function(dt)
		t += dt
		acc += dt
		if acc < 0.05 then return end
		acc = 0
		local cam = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position
		if not cam then return end
		local off = Vector3.new(0, math.sin(t * 2) * 0.8, 0)
		for _, s in bbs do
			if (s.pos - cam).Magnitude < 900 then s.bb.StudsOffset = off end
		end
	end)
end
