-- DrivingSounds (creator 2026-11-18: "the better driving sounds seem amazing ... that has to be done")
-- Extra sounds for players' cars, played on your own screen (EngineSounds still does the engine):
--   * tyre squeal: sliding sideways in a fast corner, braking hard, or a handbrake turn (on hard ground)
--   * gravel / grass rumble: driving off the road at speed
--   * wind: your own car at speed (quieter in first person)
--   * crash: a heavy thud for a big hit, a small knock for a bump
-- Your own car plus the nearest few other players' cars (fewer on phones). AI cars stay quiet (engine only).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local PHONE = (UIS.TouchEnabled and not UIS.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true
local MAX_OTHERS = PHONE and 2 or 4
local RANGE = 110
local IDS = {
	squeal = "rbxassetid://109487442763183", -- tyre squeal loop
	dirt = "rbxassetid://9119186275", -- skids / gravel on dirt (looped as a rumble)
	wind = "rbxassetid://5113213873", -- wind loop
	crash = "rbxassetid://9116546593", -- big metal crash
	bump = "rbxassetid://70951531892215", -- short knock
}
local SOFT = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true, [Enum.Material.Ground] = true, [Enum.Material.Sand] = true,
	[Enum.Material.Mud] = true, [Enum.Material.Snow] = true, [Enum.Material.Rock] = true, [Enum.Material.Salt] = true }

local active = {} -- [car] = state

local function snd(parent, id, looped, maxD)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Looped = looped
	s.Volume = 0
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = maxD or 140
	s.Parent = parent
	return s
end

local function build(car)
	local ch = car:FindFirstChild("Chassis") or car.PrimaryPart
	if not ch then return nil end
	local a = Instance.new("Attachment")
	a.Name = "DrivingSounds"
	a.Parent = ch
	local e = { car = car, ch = ch, a = a, lastVel = ch.AssemblyLinearVelocity, crashT = 0 }
	e.squeal = snd(a, IDS.squeal, true)
	e.dirt = snd(a, IDS.dirt, true, 100)
	e.squeal:Play(); e.dirt:Play()
	e.squeal.TimePosition = math.random() * 2
	e.dirt.TimePosition = math.random() * 8
	e.crash = snd(a, IDS.crash, false, 200)
	e.bump = snd(a, IDS.bump, false, 120)
	return e
end
local function destroy(e) if e and e.a then e.a:Destroy() end end

-- your own wind (not on the car: it follows the camera)
local wind = Instance.new("Sound")
wind.Name = "DriveWind"
wind.SoundId = IDS.wind
wind.Looped = true
wind.Volume = 0
wind.Parent = script
wind:Play()

local function myCar()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	return seat and seat:IsA("VehicleSeat") and seat.Parent or nil, seat
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
local function groundUnder(e)
	rp.FilterDescendantsInstances = { e.car, player.Character }
	local hit = workspace:Raycast(e.ch.Position, Vector3.new(0, -5, 0), rp)
	if not hit then return nil end
	if hit.Instance:IsA("Terrain") then return SOFT[hit.Material] and "soft" or "hard" end
	local n = hit.Instance.Name
	if n == "Baseplate" or n:find("GroundTile") or n:find("Grass") or n:find("Lawn") then return "soft" end
	return "hard"
end

local pick = 0
RunService.RenderStepped:Connect(function(dt)
	if dt <= 0 then return end
	local mine, mySeat = myCar()
	pick -= dt
	if pick <= 0 then
		pick = 0.5
		local camPos = camera.CFrame.Position
		local others = {}
		for _, car in CollectionService:GetTagged("Car") do
			if car ~= mine and car:IsDescendantOf(workspace) and not car:GetAttribute("AITraffic") then
				local ch = car:FindFirstChild("Chassis") or car.PrimaryPart
				if ch and car:FindFirstChild("DriverSeat") and car.DriverSeat.Occupant then
					local d = (ch.Position - camPos).Magnitude
					if d < RANGE then table.insert(others, { car = car, d = d }) end
				end
			end
		end
		table.sort(others, function(x, y) return x.d < y.d end)
		local want = {}
		if mine then want[mine] = true end
		for i = 1, math.min(#others, player:GetAttribute("PerfActive") and 1 or MAX_OTHERS) do want[others[i].car] = true end -- (Performance mode: 1)
		for car, e in active do if not want[car] or not car.Parent then destroy(e); active[car] = nil end end
		for car in want do if not active[car] then active[car] = build(car) end end
	end

	for car, e in active do
		local ch = e.ch
		if not ch.Parent then destroy(e); active[car] = nil; continue end
		local own = car == mine
		local vel = ch.AssemblyLinearVelocity
		local flatV = Vector3.new(vel.X, 0, vel.Z)
		local speed = flatV.Magnitude
		-- bikes are built facing along X (their LookVector points out to the side)
		local look = car:GetAttribute("BikeId") and ch.CFrame.XVector or ch.CFrame.LookVector
		local fwd = Vector3.new(look.X, 0, look.Z)
		fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
		local right = Vector3.new(-fwd.Z, 0, fwd.X)
		local lateral = math.abs(flatV:Dot(right))
		-- how hard we are braking (studs/s per second, along the car)
		local fwdSpeed = flatV:Dot(fwd)
		local lastFwd = Vector3.new(e.lastVel.X, 0, e.lastVel.Z):Dot(fwd)
		local decel = (math.abs(lastFwd) - math.abs(fwdSpeed)) / dt
		local ground = groundUnder(e)
		local k = own and 1 or 0.7
		-- tyre squeal
		local sq = 0
		if ground == "hard" and speed > 14 then
			sq = math.clamp((lateral - 7) / 14, 0, 1)
			if decel > 30 and speed > 22 then sq = math.max(sq, math.clamp((decel - 30) / 40, 0, 0.8)) end
			if car:GetAttribute("Handbrake") == true or car:GetAttribute("LiveHandbrake") == true then sq = math.max(sq, math.clamp(speed / 40, 0, 0.9)) end
		end
		e.sq = (e.sq or 0) + (sq - (e.sq or 0)) * math.min(1, dt * 10)
		e.squeal.Volume = 0.55 * e.sq * k
		e.squeal.PlaybackSpeed = 0.9 + 0.2 * e.sq
		-- off-road rumble
		local dirt = 0
		if ground == "soft" and speed > 6 then dirt = math.clamp(speed / 45, 0, 1) end
		e.dr = (e.dr or 0) + (dirt - (e.dr or 0)) * math.min(1, dt * 5)
		e.dirt.Volume = 0.35 * e.dr * k
		e.dirt.PlaybackSpeed = 0.8 + 0.35 * e.dr
		-- crashes: a sudden change of speed in one frame
		e.crashT -= dt
		local hit = (vel - e.lastVel).Magnitude
		if e.crashT <= 0 and hit > 14 and hit / math.max(dt, 1 / 120) > 450 then
			e.crashT = 0.7
			local big = hit > 30
			local s = big and e.crash or e.bump
			s.Volume = (big and math.clamp(hit / 60, 0.35, 0.9) or math.clamp(hit / 30, 0.25, 0.6)) * k
			s.PlaybackSpeed = 0.9 + math.random() * 0.2
			s.TimePosition = 0
			s:Play()
		end
		e.lastVel = vel
	end

	-- wind for your own car
	local w = 0
	if mine then
		local ch = mine:FindFirstChild("Chassis") or mine.PrimaryPart
		if ch then
			local v = ch.AssemblyLinearVelocity.Magnitude
			w = math.clamp((v - 45) / 120, 0, 1)
			local inside = mySeat and (camera.CFrame.Position - mySeat.Position).Magnitude < 6
			if inside then w *= 0.45 end
		end
	end
	wind.Volume += (0.5 * w - wind.Volume) * math.min(1, dt * 3)
	wind.PlaybackSpeed = 0.85 + 0.3 * w
end)
