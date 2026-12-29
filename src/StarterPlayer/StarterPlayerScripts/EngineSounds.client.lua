-- EngineSounds: the engine sound of every car near you, played on your own computer (profiles: CarSystem.EngineProfiles).
--   * Two looping layers per car (idle + rev) cross-fade as the revs rise; the pitch follows the rpm.
--   * Louder under load (pressing the gas), quieter when coasting.
--   * Gear changes: a short dip in pitch and volume, then it climbs again.
--   * Sports and V8 engines crackle when you lift off at high revs.
--   * Your own car uses its live rpm; other players' cars use the rpm they share (~8 times a second);
--     AI cars get an rpm worked out from their speed with a pretend automatic gearbox.
--   * Inside a car in first person the sound is muffled a little (you're behind glass).
--   * Only the nearest cars make sound (fewer on phones).
--   * (5 Dec) every car has its own kind of engine (EngineType), and the garage exhaust sound (ExhaustSound,
--     EngineProfiles.EXHAUST) changes it: louder/quieter, tone, rasp, valves, pops, anti-lag bangs, turbo whistle
--     and blow-off. The garage "Try it" button sets RevDemo on your car (your screen only) for a short rev.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Profiles = require(ReplicatedStorage:WaitForChild("CarSystem"):WaitForChild("EngineProfiles"))
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local PHONE = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true
local PLAYER_RANGE, AI_RANGE = 140, 75
local MAX_PLAYER_CARS, MAX_AI = PHONE and 4 or 8, PHONE and 3 or 6

local active = {} -- [car] = engine state

local function newSound(parent, id, name)
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = id
	s.Looped = true
	s.Volume = 0
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 10
	s.RollOffMaxDistance = 160
	s.Parent = parent
	return s
end

local NO_MOD = { vol = 1, eq = { 0, 0, 0 }, dist = 0 }
local LOUD = Profiles.LOUD or {}
local function exhaustOf(car)
	local i = tonumber(car:GetAttribute("ExhaustSound")) or 0
	return Profiles.EXHAUST and Profiles.EXHAUST[i] and i or 0
end

local function oneShot(parent, id, name, group)
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = id
	s.Volume = 0
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 10
	s.RollOffMaxDistance = 140
	s.SoundGroup = group
	s.Parent = parent
	return s
end

local function build(car)
	local ch = car:FindFirstChild("Chassis") or car.PrimaryPart
	if not ch then return nil end
	local typ = Profiles.typeOf(car)
	local prof = Profiles.PROFILES[typ]
	local exIdx = exhaustOf(car)
	local mod = exIdx > 0 and Profiles.EXHAUST[exIdx] or NO_MOD
	local holder = Instance.new("Attachment")
	holder.Name = "EngineSound"
	holder.Position = Vector3.new(0, 0.5, -3.5) -- the engine is at the front
	holder.Parent = ch
	local idle = newSound(holder, prof.idle[1], "Idle")
	local rev = newSound(holder, prof.rev[1], "Rev")
	-- tone: an EQ per layer group (sounds inside the same SoundGroup share effects)
	local group = Instance.new("SoundGroup")
	group.Name = "EngineFX"
	group.Volume = 1
	group.Parent = holder
	local eq = Instance.new("EqualizerSoundEffect")
	local me = mod.eq or NO_MOD.eq
	eq.LowGain, eq.MidGain, eq.HighGain = math.clamp(prof.eq[1] + me[1], -20, 10), math.clamp(prof.eq[2] + me[2], -20, 10), math.clamp(prof.eq[3] + me[3], -20, 10)
	eq.Priority = 1
	eq.Parent = group
	local cabin = Instance.new("EqualizerSoundEffect") -- muffled when you're inside
	cabin.Name = "Cabin"
	cabin.LowGain, cabin.MidGain, cabin.HighGain = 0, 0, 0
	cabin.Priority = 2
	cabin.Parent = group
	local dist = math.min(0.55, prof.dist + (mod.dist or 0))
	if dist > 0 then
		local d = Instance.new("DistortionSoundEffect")
		d.Level = dist
		d.Priority = 3
		d.Parent = group
	end
	idle.SoundGroup = group
	rev.SoundGroup = group
	idle:Play()
	rev:Play()
	-- stagger the loops so two cars of the same type don't sound like one
	idle.TimePosition = math.random() * 2
	rev.TimePosition = math.random() * 2
	local pop = Instance.new("Sound")
	pop.Name = "Pop"
	pop.SoundId = "rbxassetid://137048982817372" -- short engine burst, pitched up into a crackle
	pop.Volume = 0
	pop.RollOffMaxDistance = 120
	pop.SoundGroup = group
	pop.Parent = holder
	-- turbo whistle (some engines have a little from the factory; the Turbo kit / anti-lag add a lot) + blow-off
	local turboAmt = math.max(prof.turbo or 0, mod.turbo or 0)
	local whistle, bov, bang
	if turboAmt > 0 then
		whistle = newSound(holder, Profiles.SOUND.turbo, "Turbo")
		whistle:Play()
	end
	if (mod.turbo or 0) > 0 then bov = oneShot(holder, Profiles.SOUND.bov, "BlowOff") end
	if mod.antilag then bang = oneShot(holder, Profiles.SOUND.antilag, "AntiLag", group) end
	return {
		car = car, ch = ch, typ = typ, prof = prof, holder = holder, idle = idle, rev = rev, group = group, cabin = cabin, pop = pop,
		rpm = prof.idleRPM, load = 0, dip = 0, lastGear = nil, popT = 0, aiGear = 1,
		ex = exIdx, mod = mod, turboAmt = turboAmt, whistle = whistle, bov = bov, bang = bang, bangT = 0, alT = 0,
		idleK = LOUD[prof.idle[1]] or 1, revK = LOUD[prof.rev[1]] or 1,
	}
end

local function destroy(e)
	if e.holder then e.holder:Destroy() end
end

-- make sure the old single "Engine" sound on the chassis never plays as well
local function silenceOld(car)
	local ch = car:FindFirstChild("Chassis")
	local old = ch and ch:FindFirstChild("Engine")
	if old and old:IsA("Sound") then old.Volume = 0 end
end

local function myCar()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	return seat and seat:IsA("VehicleSeat") and seat.Parent or nil, seat
end

-- AI: pretend automatic gearbox (km/h ~ studs/s)
local AI_GEARS = { 0, 22, 40, 62, 88, 120 }
local function aiRpm(e, speed)
	local prof = e.prof
	local g = 1
	for i = #AI_GEARS, 1, -1 do if speed >= AI_GEARS[i] then g = i break end end
	local lo, hi = AI_GEARS[g], AI_GEARS[g + 1] or 160
	local f = math.clamp((speed - lo) / (hi - lo), 0, 1)
	local top = prof.idleRPM + (prof.redline - prof.idleRPM) * 0.62 -- AI cars drive gently
	return prof.idleRPM + 600 + f * (top - prof.idleRPM - 600) * (speed < 2 and 0 or 1), g
end

-- garage "Try it": a rev made up from the time since the button was pressed -> rpm 0..1 of the range, gas
local function demoRev(t)
	if t < 0.45 then return 0, 0 end
	if t < 1.35 then local u = (t - 0.45) / 0.9; return 0.9 * (1 - (1 - u) ^ 2), 1 end
	if t < 2.25 then local u = (t - 1.35) / 0.9; return 0.9 - 0.75 * u ^ 0.7, 0 end
	if t < 2.6 then local u = (t - 2.25) / 0.35; return 0.15 + 0.5 * u, 1 end
	if t < 3.5 then local u = (t - 2.6) / 0.9; return 0.65 * (1 - u ^ 0.6), 0 end
	return 0, 0
end

local pick = 0
RunService.RenderStepped:Connect(function(dt)
	local camPos = camera.CFrame.Position
	local mine, mySeat = myCar()
	-- every 0.5 s: decide which cars should make sound
	pick -= dt
	if pick <= 0 then
		pick = 0.5
		local players, ais = {}, {}
		local list = CollectionService:GetTagged("Car")
		local tf = workspace:FindFirstChild("TrafficCars") -- AI cars aren't tagged "Car"
		if tf then for _, m in tf:GetChildren() do if m:IsA("Model") then table.insert(list, m) end end end
		for _, car in list do
			if car:IsDescendantOf(workspace) then
				local ch = car:FindFirstChild("Chassis") or car.PrimaryPart
				if ch then
					local d = (ch.Position - camPos).Magnitude
					if car:GetAttribute("AITraffic") then
						if d < AI_RANGE then table.insert(ais, { car = car, d = d }) end
					elseif car == mine or car:GetAttribute("RevDemo") or (car:GetAttribute("EngineOn") == true and d < PLAYER_RANGE) then
						table.insert(players, { car = car, d = car == mine and -1 or d })
						silenceOld(car)
					end
				end
			end
		end
		table.sort(players, function(a, b) return a.d < b.d end)
		table.sort(ais, function(a, b) return a.d < b.d end)
		local want = {}
		for i = 1, math.min(#players, MAX_PLAYER_CARS) do want[players[i].car] = true end
		for i = 1, math.min(#ais, MAX_AI) do want[ais[i].car] = true end
		for car, e in active do
			if not want[car] or not car.Parent or e.typ ~= Profiles.typeOf(car) then destroy(e); active[car] = nil end
		end
		for car in want do
			if not active[car] then active[car] = build(car) end
		end
	end

	local insideCar = mine and mySeat and (camPos - mySeat.Position).Magnitude < 6
	for car, e0 in active do
		local e = e0
		local ch = e.ch
		if not ch.Parent then destroy(e); active[car] = nil; continue end
		-- the exhaust sound was changed (garage): build it again with the new one
		if exhaustOf(car) ~= e.ex then
			destroy(e)
			local ne = build(car)
			active[car] = ne
			if not ne then continue end
			ne.rpm = e.rpm
			e = ne
		end
		local prof = e.prof
		local mod = e.mod
		local isMine = car == mine
		local ai = car:GetAttribute("AITraffic")
		local speed = Vector3.new(ch.AssemblyLinearVelocity.X, 0, ch.AssemblyLinearVelocity.Z).Magnitude
		local on, rpm, gas, gear
		if ai then
			on = true
			local r, g = aiRpm(e, speed)
			rpm, gear = r, g
			local acc = (speed - (e.lastSpeed or speed)) / math.max(dt, 1e-3)
			gas = math.clamp(acc / 8, 0, 1) * 0.8 + (speed > 3 and 0.2 or 0)
		else
			on = car:GetAttribute("EngineOn") == true
			if isMine then
				rpm = car:GetAttribute("LiveRPM") or 0
				gas = car:GetAttribute("LiveGas") or 0
				gear = car:GetAttribute("LiveGear")
			else
				rpm = car:GetAttribute("RPM") or 0
				gas = car:GetAttribute("Gas") or 0
				gear = car:GetAttribute("Gear")
			end
			-- this car's own redline decides how far up the sound goes
		end
		e.lastSpeed = speed
		local redline = (not ai and car:GetAttribute("Redline")) or prof.redline
		local idleRPM = (not ai and car:GetAttribute("IdleRPM")) or prof.idleRPM
		local demoAt = car:GetAttribute("RevDemo")
		local demo = type(demoAt) == "number" and os.clock() - demoAt < 3.6
		if demo then
			local r, g = demoRev(os.clock() - demoAt)
			on, rpm, gas, gear = true, idleRPM + r * (redline - idleRPM), g, nil
		end
		-- gear change: short dip
		if gear ~= nil and e.lastGear ~= nil and gear ~= e.lastGear and on then
			e.dip = 1
		end
		e.lastGear = gear
		e.dip = math.max(0, e.dip - dt * 4.5)
		-- smooth
		local target = on and math.max(rpm, idleRPM) or 0
		-- automatic gearbox shifting up: the revs fall quickly while you're on the gas -> same dip
		if on and e.prevTarget and (e.prevTarget - target) > 350 and gas > 0.3 and e.dip < 0.2 then e.dip = 1 end
		e.prevTarget = target
		e.rpm += (target - e.rpm) * math.min(1, dt * (isMine and 14 or 6))
		e.load += ((on and gas or 0) - e.load) * math.min(1, dt * 6)
		local f = math.clamp((e.rpm - idleRPM) / math.max(1, redline - idleRPM), 0, 1) -- 0 idle .. 1 redline
		local dipK = 1 - prof.dip * e.dip
		local starting = on and e.rpm < idleRPM * 0.6
		if not on and e.rpm < 120 then
			e.idle.Volume, e.rev.Volume = 0, 0
		else
			-- cross-fade: idle layer fades out over the first 35% of the rev range
			local idleMix = math.clamp(1 - f / 0.35, 0, 1)
			local revMix = math.clamp(f / 0.2, 0, 1)
			local loud = prof.gain * (0.55 + 0.45 * e.load) * (1 - 0.35 * e.dip)
			-- exhaust: louder / quieter; valved = quiet low down, opens up high in the revs
			local exVol = mod.vol or 1
			if mod.valve then exVol = 0.7 + 0.65 * math.clamp((f - 0.35) / 0.25, 0, 1) end
			loud *= exVol
			local own = isMine and 1 or (ai and 0.55 or 0.85)
			local onK = on and 1 or math.clamp(e.rpm / idleRPM, 0, 1) -- dies away when switched off
			e.idle.Volume = 0.55 * idleMix * own * onK * prof.gain * e.idleK * (mod.valve and 0.8 or math.sqrt(mod.vol or 1))
			-- right at the top of the revs some engines get a little quieter (no harsh drone on long runs)
			local top = 1 - (prof.topFade or 0) * math.clamp((f - 0.85) / 0.15, 0, 1)
			e.rev.Volume = (0.18 + 0.5 * f) * revMix * loud * own * onK * top * (prof.revVol or 1) * e.revK
			local ip = prof.idle[2] * (1 + 0.25 * f) * dipK * (mod.pitch or 1)
			local rp = (prof.rev[2] + (prof.rev[3] - prof.rev[2]) * f) * dipK * (mod.pitch or 1)
			if starting then ip *= 0.85 end
			e.idle.PlaybackSpeed = ip
			e.rev.PlaybackSpeed = rp
		end
		-- crackles when lifting off at high revs (sports / V8, or a loud exhaust; the burble tune pops a lot more)
		e.popT -= dt
		local moving = speed > 15 or demo
		local lifted = e.load < 0.15 and (e.prevLoad or 0) >= 0.15
		if mod.pops == "burble" then
			if on and f > 0.4 and moving and lifted then e.popBurst = math.random(5, 8) end
		elseif (prof.pops or mod.pops) and on and f > 0.7 and moving and lifted then
			e.popBurst = mod.pops and 3 or 2
		end
		-- turbo: whistle builds with revs and gas; blow-off when you lift after boosting
		if e.whistle then
			local boost = math.clamp((f - 0.2) / 0.6, 0, 1) * e.load
			e.whistle.Volume = (on and 1 or 0) * e.turboAmt * 0.3 * boost ^ 1.3 * (isMine and 1 or 0.7)
			e.whistle.PlaybackSpeed = 0.75 + 0.75 * f
		end
		if e.bov and on and lifted and f > 0.4 then
			e.bov.PlaybackSpeed = 0.95 + math.random() * 0.15
			e.bov.Volume = (isMine and 0.55 or 0.4) * e.turboAmt
			e.bov.TimePosition = 0
			e.bov:Play()
		end
		-- anti-lag: a string of bangs while you're off the gas with the revs up
		if e.bang then
			if on and lifted and f > 0.4 and moving then e.alT = 1.4 end
			if e.load > 0.3 then e.alT = 0 end
			e.alT = math.max(0, e.alT - dt)
			e.bangT -= dt
			if e.alT > 0 and e.bangT <= 0 and f > 0.25 then
				e.bangT = 0.1 + math.random() * 0.22
				e.bang.PlaybackSpeed = 0.9 + math.random() * 0.35
				e.bang.Volume = (isMine and 0.3 or 0.2) * prof.gain
				e.bang.TimePosition = 0
				e.bang:Play()
			end
		end
		e.prevLoad = e.load
		if e.popBurst and e.popBurst > 0 and e.popT <= 0 then
			e.popBurst -= 1
			e.popT = 0.06 + math.random() * 0.12
			e.pop.PlaybackSpeed = 2.6 + math.random() * 0.8
			e.pop.Volume = (isMine and 0.3 or 0.2) * prof.gain * math.sqrt(mod.vol or 1)
			e.pop.TimePosition = 0
			e.pop:Play()
		end
		-- muffled from inside your own car in first person
		local muffle = isMine and insideCar
		e.cabin.HighGain = muffle and -10 or 0
		e.cabin.MidGain = muffle and -3 or 0
	end
end)
