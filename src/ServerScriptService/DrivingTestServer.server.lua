-- DrivingTestServer: the driving centre's reception desk, the examiner and the marking of every driving test.
--
-- How a test works:
--   1. Player talks to the receptionist (ProximityPrompt) -> DrivingTestClient shows the licences, the guide and Book.
--   2. Booking spawns a test car in a free TEST bay with the examiner in the passenger seat and sits the player in it.
--   3. The test is a list of STEPS (see the ROUTES section). Each step sends an instruction (text + arrow target).
--   4. Every 0.1 s the server checks the rules (FAULT CHECKS section) and adds demerit points or fails the test.
--   5. At the end the player gets a result sheet. Passing adds the licence to the player's "Licences" attribute.
-- Points, limits, texts: ReplicatedStorage.CarSystem.DrivingTests. Speed limits: ReplicatedStorage.CarSystem.SpeedLimits.
-- Licences are not saved between sessions yet (that comes with Stage 2 saving).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local CarSystem = ReplicatedStorage:WaitForChild("CarSystem")
local Tests = require(CarSystem:WaitForChild("DrivingTests"))
local PedState = require(game.ServerStorage:WaitForChild("PedestrianState")) -- walking people (for pedestrian faults)
local Licences = require(CarSystem:WaitForChild("LicenceClasses"))
local SpeedLimits = require(CarSystem:WaitForChild("SpeedLimits"))
local carEvent = CarSystem:WaitForChild("CarEvent")
local carSignals = game.ServerStorage:WaitForChild("CarSignals")

local function remote(class, name)
	local r = CarSystem:FindFirstChild(name)
	if not r then r = Instance.new(class); r.Name = name; r.Parent = CarSystem end
	return r
end
local testEvent = remote("RemoteEvent", "TestEvent")
local testFunction = remote("RemoteFunction", "TestFunction")

local V = Vector3.new
local function flat(v) return V(v.X, 0, v.Z) end
local function now() return os.clock() end

local roads = workspace:WaitForChild("Roads")
local centre = roads:WaitForChild("DrivingCentre")
local Zones = centre:WaitForChild("Zones")
local site = workspace:WaitForChild("Town"):WaitForChild("DrivingCentre"):WaitForChild("Site")
local office = site:WaitForChild("Office")

local testCarsFolder = workspace:FindFirstChild("TestCars") or Instance.new("Folder")
testCarsFolder.Name = "TestCars"
testCarsFolder.Parent = workspace

-- where players are put after a test (in front of the reception)
local AFTER_TEST_SPOT = CFrame.lookAt(V(24, 4, -1640), V(40, 4, -1640))
local CAR_HEIGHT = 1.82 -- car pivot height above the road
local FOOT_HALF = V(3.1, 0, 6.7) -- half size of the car's footprint (a little smaller than the body)
-- (round 49, creator: tests too hard) the car may stick out of a bay by up to this much on each side
local PARK_MARGIN = 1.6 -- (2026-11-17 easier: the car may stick out of a bay by this much on each side)

---------------------------------------------------------------- zones (invisible boxes)
local extraZones = Zones:FindFirstChild("RoadTestZones") or Instance.new("Folder")
extraZones.Name = "RoadTestZones"
extraZones.Parent = Zones
local function makeZone(name, cf, size, attrs)
	local z = extraZones:FindFirstChild(name) or Instance.new("Part")
	z.Name = name; z.Anchored = true; z.CanCollide = false; z.CanTouch = false; z.CanQuery = false
	z.Transparency = 1; z.CFrame = cf; z.Size = size
	for k, v in attrs or {} do z:SetAttribute(k, v) end
	z.Parent = extraZones
	return z
end
local function zone(name) return Zones:FindFirstChild(name, true) end

local function inZone(z, p)
	local l = z.CFrame:PointToObjectSpace(p)
	return math.abs(l.X) <= z.Size.X / 2 and math.abs(l.Z) <= z.Size.Z / 2 and math.abs(l.Y) <= math.max(z.Size.Y / 2, 8)
end
-- is the whole car (footprint corners) inside the zone?
local function carInside(z, cf, margin)
	margin = margin or 0
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local p = cf:PointToWorldSpace(V(sx * (FOOT_HALF.X - margin), 0, sz * (FOOT_HALF.Z - margin)))
			local l = z.CFrame:PointToObjectSpace(p)
			if math.abs(l.X) > z.Size.X / 2 or math.abs(l.Z) > z.Size.Z / 2 then return false end
		end
	end
	return true
end

-- road-test zones that aren't part of the circuit
-- Elm Street kerbside stop (south kerb, between the parked cars at x -202 and -112)
makeZone("Kerbside_Elm", CFrame.new(-157, 3, -372.5), V(66, 6, 3.4), { Role = "Kerbside" })
-- High Street parallel parking gap (north parking strip, heading east)
makeZone("HighStreet_Gap", CFrame.new(-130, 3, -219), V(28, 6, 10), { Role = "Bay" })
-- Supermarket car park bays: north row (z -78..-62) and south row (z 2..18), x -196..-26, 10 wide
local supermarketBays = {}
for i = 1, 17 do
	local x = -191 + (i - 1) * 10
	table.insert(supermarketBays, makeZone("Supermarket_N" .. i, CFrame.new(x, 3, -70), V(10, 6, 16), { Role = "Bay", Label = "N" .. i }))
	table.insert(supermarketBays, makeZone("Supermarket_S" .. i, CFrame.new(x, 3, 10), V(10, 6, 16), { Role = "Bay", Label = "S" .. i }))
end

-- an extra parked car so the High Street gap is a real "between two cars" space
do
	local pv = workspace.Town:FindFirstChild("ParkedVehicles")
	if pv and not pv:FindFirstChild("StreetParked_TestGap") then
		local src
		for _, v in pv:GetChildren() do
			if v.Name:match("^StreetParked") and v:IsA("Model") then src = v; break end
		end
		if src then
			local c = src:Clone()
			c.Name = "StreetParked_TestGap"
			local y = src:GetPivot().Y
			c:PivotTo(CFrame.lookAt(V(-153, y, -219), V(-152, y, -219)))
			c.Parent = pv
		end
	end
end

---------------------------------------------------------------- player licences
local function heldOf(player)
	local t = {}
	for id in string.gmatch(player:GetAttribute("Licences") or "", "[^,]+") do t[id] = true end
	return t
end
local function grant(player, id)
	local held = heldOf(player)
	held[id] = true
	-- (round 49) one licence per class: a car class is stored as both ids
	local l = Licences.ById[id]
	if l and l.vehicle == "Car" then held[l.class .. "_A"], held[l.class .. "_M"] = true, true end
	local list = {}
	for k in held do table.insert(list, k) end
	table.sort(list)
	player:SetAttribute("Licences", table.concat(list, ","))
	-- Hardcore clutch mode unlocks once every car class (C1-C4) is held
	local all = true
	for _, cls in { "C1", "C2", "C3", "C4" } do
		if not (held[cls .. "_A"] or held[cls .. "_M"]) then all = false end
	end
	if all then player:SetAttribute("HardcoreUnlocked", true) end
end

-- attempts and practice time live in player attributes so PlayerDataServer saves them
local HttpService = game:GetService("HttpService")
local function getAttempts(player)
	local ok, t = pcall(function() return HttpService:JSONDecode(player:GetAttribute("TestAttempts") or "{}") end)
	return (ok and type(t) == "table") and t or {}
end
local function addAttempt(player, id)
	local t = getAttempts(player)
	t[id] = (t[id] or 0) + 1
	player:SetAttribute("TestAttempts", HttpService:JSONEncode(t))
end
local function getPractice(player) return player:GetAttribute("PracticeSeconds") or 0 end
local guideRead = {} -- [player] = { [id] = true }
local sessions = {} -- [player] = test session

---------------------------------------------------------------- people (receptionist, examiner)
local SIT_ANIM = "rbxassetid://2506281703"
local function makePerson(name, shirt, pants, skin)
	local desc = Instance.new("HumanoidDescription")
	skin = skin or Color3.fromRGB(234, 184, 146)
	desc.HeadColor, desc.LeftArmColor, desc.RightArmColor = skin, skin, skin
	desc.TorsoColor = shirt
	desc.LeftLegColor, desc.RightLegColor = pants, pants
	local ok, model = pcall(function() return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15) end)
	if not ok or not model then return nil end
	model.Name = name
	local hum = model:FindFirstChildOfClass("Humanoid")
	hum.DisplayName = name
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.NameDisplayDistance = 40
	hum.BreakJointsOnDeath = false
	hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true end
	end
	return model, hum
end

local function setupReception()
	local desk = office:WaitForChild("ReceptionDesk")
	local spot = office:WaitForChild("ReceptionistSpot")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BookTestPrompt"
	prompt.ActionText = "Driving tests"
	prompt.ObjectText = "Reception"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Parent = desk
	prompt.Triggered:Connect(function(player)
		testEvent:FireClient(player, "OpenDesk")
	end)
	local person, hum = makePerson("Receptionist", Color3.fromRGB(40, 110, 70), Color3.fromRGB(40, 40, 50), Color3.fromRGB(198, 140, 100))
	if person then
		local root = person:FindFirstChild("HumanoidRootPart")
		root.Anchored = true
		local floor = spot.Position.Y - spot.Size.Y / 2
		local y = floor + hum.HipHeight + root.Size.Y / 2
		person:PivotTo(CFrame.lookAt(V(spot.Position.X, y, spot.Position.Z), V(spot.Position.X - 5, y, spot.Position.Z)))
		person.Parent = office
	end
end
task.spawn(setupReception)

---------------------------------------------------------------- traffic features the marking needs
local stopLines = {}
local zebras = {}
local function collectRoadFeatures()
	local signals = CollectionService:GetTagged("TrafficSignal")
	for _, p in roads:GetDescendants() do
		if p:IsA("BasePart") and p.Name:match("^StopLine_") then
			local travel = flat(p.CFrame.LookVector)
			if travel.Magnitude > 0.5 then
				travel = travel.Unit
				local group = math.abs(travel.Z) > 0.5 and "NS" or "EW"
				local sig
				for _, s in signals do
					if s:IsDescendantOf(workspace) and s:GetAttribute("Group") == group and (s:GetPivot().Position - p.Position).Magnitude < 45 then sig = s; break end
				end
				table.insert(stopLines, { pos = p.Position, travel = travel, right = travel:Cross(Vector3.yAxis), half = p.Size.X / 2 + 1, signal = sig, name = p.Name })
			end
		end
	end
	local crossings = roads:FindFirstChild("Crossings")
	if crossings then
		for _, m in crossings:GetChildren() do
			if m:IsA("Model") then
				local cf, size = m:GetBoundingBox()
				table.insert(zebras, { cf = cf, size = size })
			end
		end
	end
	local oz = zone("Zebra_Office")
	if oz then table.insert(zebras, { cf = oz.CFrame, size = oz.Size }) end
end
collectRoadFeatures()

---------------------------------------------------------------- messages to the learner
local function say(sess, text, kind)
	testEvent:FireClient(sess.player, "Examiner", text, kind or "comment")
end
local function sendStatus(sess)
	testEvent:FireClient(sess.player, "Status", {
		points = sess.points, limit = Tests.FAIL_LIMIT[sess.class], title = sess.lic.name .. (sess.practice and " (practice)" or ""),
		deadline = sess.deadline, step = sess.stepIndex, steps = #sess.steps, current = sess.currentText,
	})
end

local finish -- defined below
local nextStep -- defined below
-- (creator 2026-11-17: "easy to pass, like Can You Pass A Driving Test") only hitting a person, a real crash,
-- Reset or leaving the car end a test now. These used to be instant fails; now they cost points (a warning in
-- C1 / C2 for the getting-lost / too-slow ones) and the examiner helps you carry on.
local SOFT = {
	Lost = { pts = 3, warn = { C1 = true, C2 = true }, say = "Follow the glowing path - it shows you the way." },
	Timeout = { pts = 2, warn = { C1 = true, C2 = true }, say = "Take your time. Follow the glowing path." },
	CourseTime = { pts = 3, warn = { C1 = true, C2 = true }, say = "Over the time, but carry on and finish it." },
	EBrakeFail = { pts = 3, say = "Brake harder next time. Let's carry on." },
	FarSpeeding = { pts = 5, say = "Much too fast! Slow down." },
	WrongWay = { pts = 5, say = "Wrong way! Turn round when it's safe." },
	WrongSide = { pts = 4, say = "Keep to the left side of the road." },
	RedLight = { pts = 5 },
}
local function softFail(sess, key, detail)
	local sf = SOFT[key]
	local cd = sess.cooldowns["soft_" .. key]
	if cd and now() < cd then return end
	sess.cooldowns["soft_" .. key] = now() + 10
	local text = (Tests.INSTANT[key] or key) .. (detail and (" (" .. detail .. ")") or "")
	if sess.practice then
		-- (the practice branch in failTest already gave the tip)
	elseif sf.warn and sf.warn[sess.class] then
		table.insert(sess.faults, { text = text, pts = "WARN" })
		say(sess, "Warning: " .. text .. ". " .. (sf.say or ""), "warn")
	else
		local pts = math.floor(sf.pts * (Tests.POINT_SCALE[sess.class] or 1) + 0.5)
		table.insert(sess.faults, { text = text, pts = pts })
		sess.points += pts
		say(sess, text .. "  (+" .. pts .. ")  " .. (sf.say or ""), "fault")
		sendStatus(sess)
		if sess.points > Tests.FAIL_LIMIT[sess.class] then
			sess.failReason = Tests.INSTANT.TooMany
			finish(sess, false)
			return
		end
	end
	-- help the player carry on
	local step = sess.step
	if key == "Lost" or key == "Timeout" then
		sess.best = math.huge
		sess.stepStart = now()
		sess.wrongFlag = false
		if step and (step.kind == "course" or step.kind == "park" or step.kind == "kerbstop" or step.kind == "ebrake" or step.kind == "prep") and key == "Timeout" then
			if step.kind == "prep" then sess.moving = true end
			nextStep(sess)
		elseif step and step.kind == "course" then
			sess.stepData.outside = 0
		end
	elseif key == "CourseTime" then
		sess.stepData.limit = nil
		sess.stepData.noTimer = true
		sess.deadline = nil
		sendStatus(sess)
	elseif key == "EBrakeFail" then
		nextStep(sess)
	elseif key == "WrongWay" then
		sess.wrongT = 0
	elseif key == "WrongSide" then
		sess.sideT = 0
	end
end
local function failTest(sess, key, detail)
	if sess.ended then return end
	if sess.practice and key ~= "LeftCar" and key ~= "Reset" then
		local cd = sess.cooldowns["prac_" .. key]
		if cd and now() < cd then return end
		sess.cooldowns["prac_" .. key] = now() + 8
		local text = (Tests.INSTANT[key] or key) .. (detail and (" (" .. detail .. ")") or "")
		table.insert(sess.faults, { text = text, pts = "WARN" })
		say(sess, "In a real test that would be a fail: " .. text .. ". Let's carry on.", "warn")
		if SOFT[key] then
			sess.cooldowns["soft_" .. key] = nil
			softFail(sess, key, detail) -- only for the help (re-route etc.): no points in practice
		end
		return
	end
	if SOFT[key] and not sess.strict then softFail(sess, key, detail) return end
	local text = (Tests.INSTANT[key] or key) .. (detail and (" (" .. detail .. ")") or "")
	sess.failReason = text
	table.insert(sess.faults, { text = text, pts = "FAIL" })
	say(sess, "That's a fail, I'm afraid: " .. text .. ".", "fail")
	finish(sess, false)
end

local function fault(sess, key, text, cooldownKey, cooldown)
	if sess.ended then return end
	if cooldownKey then
		local t = sess.cooldowns[cooldownKey]
		if t and now() < t then return end
		sess.cooldowns[cooldownKey] = now() + (cooldown or 5)
	end
	local f = Tests.FAULTS[key]
	text = text or (f and f.text) or key
	-- (2026-11-17) practice runs: no points, just a friendly tip
	if sess.practice then
		table.insert(sess.faults, { text = text, pts = "WARN" })
		say(sess, "Tip: " .. text, "warn")
		return
	end
	-- earlier classes are lenient: minor faults are only a warning
	local warnOnly = Tests.WARN_ONLY[sess.class]
	if warnOnly and warnOnly[key] then
		table.insert(sess.faults, { text = text, pts = "WARN" })
		-- (creator 2026-11-17: signalling never decides a pass in C1-C3) only the first few signal reminders are said
		if key == "Signal" then
			sess.signalWarns = (sess.signalWarns or 0) + 1
			if sess.signalWarns > 3 then return end
		end
		say(sess, "Warning: " .. text .. " (no points this time)", "warn")
		return
	end
	local pts = math.floor((f and f.pts or 3) * (Tests.POINT_SCALE[sess.class] or 1) + 0.5)
	table.insert(sess.faults, { text = text, pts = pts })
	sess.points += pts
	say(sess, text .. "  (+" .. pts .. ")", "fault")
	sendStatus(sess)
	if sess.points > Tests.FAIL_LIMIT[sess.class] then
		failTest(sess, "TooMany", sess.points .. " points")
	end
end

---------------------------------------------------------------- ROUTES
-- step helpers
local function go(x, z, text, signal, r)
	return { kind = "go", to = V(x, 0.2, z), r = r or 14, text = text, signal = signal }
end
local function zoneStep(zoneName, text, signal)
	return { kind = "zone", zone = zoneName, text = text, signal = signal }
end
local function course(name, text)
	return { kind = "course", course = name, text = text }
end
local function park(zoneNames, text, opts)
	local s = { kind = "park", zones = zoneNames, text = text }
	for k, v in opts or {} do s[k] = v end
	return s
end
local function names(prefix, a, b)
	local t = {}
	for i = a, b do table.insert(t, prefix .. i) end
	return t
end
local function concat(...)
	local out = {}
	for _, list in { ... } do for _, s in list do table.insert(out, s) end end
	return out
end

local R = {}
function R.startOut()
	return {
		{ kind = "prep" },
		go(-7, -1560, "Drive out. Turn RIGHT at the end.", "Right", 12),
		go(-40, -1713, "Give way. Turn LEFT at the T-junction.", "Left", 14),
		go(-157, -1760, "Turn RIGHT at the lights. Keep the box clear.", "Right", 14),
	}
end
function R.sCourse(timed)
	return {
		zoneStep("Course_S_Start", "Turn LEFT into the S-course." .. (timed and (" You have " .. timed .. " seconds.") or ""), "Left"),
		course("S", "Drive through. Don't touch the kerbs."),
		go(-459, -1850, "Give way. Turn LEFT onto the loop.", "Left", 14),
	}
end
function R.crank(timed)
	return {
		zoneStep("Course_Crank_Start", "Turn LEFT into the crank course." .. (timed and (" You have " .. timed .. " seconds.") or ""), "Left"),
		course("Crank", "Drive through. Don't touch the kerbs."),
	}
end
function R.toBays()
	return {
		go(30, -1535, "Turn RIGHT into the test car park.", "Right", 12),
		{ kind = "finish" },
	}
end
function R.homeFromMainRoad()
	return concat({
		go(-10, -560, "Roundabout: straight on, second exit.", nil, 18),
		go(-7, -790, "Straight on at the lights.", nil, 16),
		go(-7, -950, "Straight on, over the highway bridge.", nil, 16),
		go(-7, -1110, "Straight on at the lights.", nil, 16),
		go(-7, -1505, "STOP at the line. Then go straight across.", nil, 12),
	}, R.toBays())
end
function R.parallel()
	return {
		go(-430, -1650, "Turn LEFT into parallel parking.", "Left", 10),
		park(names("Bay_Parallel_", 1, 4), "Reverse into space %s on your LEFT. Handbrake on.", { label = "PP", orient = "parallel", pullOut = "Right", course = "Parallel" }),
	}
end
function R.vertical()
	return {
		go(-120, -1900, "Turn RIGHT into bay parking.", "Right", 12),
		park(names("Bay_Vertical_", 1, 24), "Park in bay %s. Handbrake on.", { label = "V", course = "Vertical" }),
		go(159, -1930, "Turn LEFT onto the loop at the end.", "Left", 14),
	}
end

-- The circuit part of each test is built from COURSE BLOCKS. Each block starts from a point on the
-- one-way outer loop and ends back on the loop, so blocks can be done in any order. The test picks
-- its courses (some at random) and visits them in the order they come round the loop - no wasted laps.

-- position along the anticlockwise loop (studs from the south-west corner)
local LOOP_LEN = 2196
local function loopS(side, c)
	if side == "south" then return c + 436 end -- c = x, heading east
	if side == "east" then return 619 + (-1504 - c) end -- c = z, heading north
	if side == "north" then return 1098 + (136 - c) end -- c = x, heading west
	return 1717 + (c + 1936) -- west side: c = z, heading south
end
local CORNER_EXITS = {
	{ s = 16, x = -420, z = -1481 }, { s = 635, x = 159, z = -1520 },
	{ s = 1114, x = 120, z = -1959 }, { s = 1733, x = -459, z = -1920 },
}
local function aheadOnLoop(from, to)
	local d = (to - from) % LOOP_LEN
	if d < 25 then d += LOOP_LEN end -- too close to turn in: go round again
	return d
end
local function followLoop(from, to)
	local d = aheadOnLoop(from, to)
	local list = {}
	for _, c in CORNER_EXITS do
		local dc = (c.s - from) % LOOP_LEN
		if dc > 0 and dc < d then table.insert(list, { dc = dc, c = c }) end
	end
	table.sort(list, function(p, q) return p.dc < q.dc end)
	local steps = {}
	for i, e in list do
		table.insert(steps, go(e.c.x, e.c.z, i == 1 and "Follow the loop round to the left." or "Keep following the loop.", nil, 16))
	end
	return steps
end

function R.startToLoop()
	return {
		{ kind = "prep" },
		go(7, -1505, "Drive out. Turn LEFT at the end.", "Left", 12),
		go(40, -1481, "STOP at the line. Then turn LEFT.", "Left", 14),
	}
end
function R.viaLights()
	return {
		go(-157, -1505, "Turn LEFT onto the inner road.", "Left", 12),
		go(-157, -1760, "Straight on at the lights. Keep the box clear.", nil, 14),
	}
end

function R.fromNorth()
	return { go(-143, -1935, "Turn LEFT onto the inner road.", "Left", 12) }
end

local BLOCK = {}
BLOCK.S = function(timed)
	local tail = R.sCourse(timed)
	local fromNorth = table.clone(tail)
	fromNorth[1] = zoneStep("Course_S_Start", "Turn RIGHT into the S-course." .. (timed and (" You have " .. timed .. " seconds.") or ""), "Right")
	return { exit = loopS("west", -1850), options = {
		{ entry = loopS("south", -175), steps = concat(R.viaLights(), tail) },
		{ entry = loopS("north", -120), steps = concat(R.fromNorth(), fromNorth) },
	} }
end
BLOCK.Vertical = function()
	local v = R.vertical()
	local fromNorth = table.clone(v)
	fromNorth[1] = go(-120, -1900, "Turn LEFT into bay parking.", "Left", 12)
	return { exit = loopS("east", -1930), options = {
		{ entry = loopS("south", -175), steps = concat(R.viaLights(), v) },
		{ entry = loopS("north", -120), steps = concat(R.fromNorth(), fromNorth) },
	} }
end
BLOCK.Directional = function()
	local course = {
		go(-120, -1790, "Turn RIGHT into the garage course.", "Right", 12),
		park(names("Garage_", 1, 5), "Reverse into garage %s. Handbrake on.", { label = "G", orient = "reverseIn", course = "Directional" }),
		park(names("Bay_Directional_", 1, 5), "Drive forwards into bay %s opposite. Handbrake on.", { label = "B", orient = "forwardSouth", sameAsPrevious = true, course = "Directional" }),
		go(159, -1820, "Turn LEFT onto the loop at the end.", "Left", 14),
	}
	local fromNorth = table.clone(course)
	fromNorth[1] = go(-120, -1790, "Turn LEFT into the garage course.", "Left", 12)
	return { exit = loopS("east", -1820), options = {
		{ entry = loopS("south", -175), steps = concat(R.viaLights(), course) },
		{ entry = loopS("north", -120), steps = concat(R.fromNorth(), fromNorth) },
	} }
end
BLOCK.Crank = function(timed)
	return { entry = loopS("west", -1790), exit = loopS("north", -185), steps = concat(R.crank(timed), {
		go(-157, -1855, "Turn LEFT at the end.", "Left", 12),
		go(-185, -1959, "STOP at the line. Then turn LEFT.", "Left", 14),
	}) }
end
BLOCK.Parallel = function()
	return { entry = loopS("west", -1665), exit = loopS("south", -110), steps = concat(R.parallel(), {
		go(-143, -1610, "Turn RIGHT at the end.", "Right", 12),
		go(-110, -1481, "Give way. Turn LEFT onto the loop.", "Left", 12),
	}) }
end
BLOCK.Kerbside = function()
	return { entry = loopS("west", -1535), exit = loopS("south", -110), steps = {
		go(-430, -1518, "Turn LEFT into the kerbside stop.", "Left", 10),
		{ kind = "kerbstop", zone = "Kerbside_Course", text = "Stop by the LEFT kerb, in the gap. Handbrake on.", pullOut = "Right" },
		go(-143, -1500, "Turn RIGHT at the end.", "Right", 10),
		go(-110, -1481, "Give way. Turn LEFT onto the loop.", "Left", 12),
	} }
end
BLOCK.EBrake = function()
	return { entry = loopS("north", 125), exit = loopS("north", -40), steps = { { kind = "ebrake" } } }
end

local function pickRandom(list, n)
	local pool = table.clone(list)
	local out = {}
	for _ = 1, math.min(n, #pool) do table.insert(out, table.remove(pool, math.random(1, #pool))) end
	return out
end

-- start in a test bay, do these courses in the order that needs the LEAST loop driving (every order and
-- every way in is tried, so there are no wasted laps), finish on the loop's south side near the entrance
local CIRCUIT_START, CIRCUIT_END = loopS("south", 40), loopS("south", -20)
local function bestOrder(blocks)
	local bestCost, bestPlan = math.huge, nil
	local used, plan = {}, {}
	local function search(cur, cost, depth)
		if cost >= bestCost then return end
		if depth > #blocks then
			local total = cost + aheadOnLoop(cur, CIRCUIT_END)
			if total < bestCost then bestCost, bestPlan = total, table.clone(plan) end
			return
		end
		for i, blk in blocks do
			if not used[i] then
				used[i] = true
				for _, opt in blk.options or { { entry = blk.entry, steps = blk.steps } } do
					plan[depth] = { blk = blk, opt = opt }
					search(blk.exit, cost + aheadOnLoop(cur, opt.entry), depth + 1)
				end
				plan[depth] = nil
				used[i] = false
			end
		end
	end
	search(CIRCUIT_START, 0, 1)
	return bestPlan or {}, bestCost
end
local function makeBlocks(courseNames, timeLimits)
	local blocks = {}
	for _, n in courseNames do table.insert(blocks, BLOCK[n](timeLimits and timeLimits[n])) end
	return blocks
end
-- how many studs of loop driving a set of courses needs (used to avoid sets that need an extra lap)
local function circuitCost(courseNames)
	local _, c = bestOrder(makeBlocks(courseNames))
	return c
end
local function circuit(courseNames, timeLimits)
	local steps = R.startToLoop()
	local cur = CIRCUIT_START
	for _, e in (bestOrder(makeBlocks(courseNames, timeLimits))) do
		steps = concat(steps, followLoop(cur, e.opt.entry), e.opt.steps)
		cur = e.blk.exit
	end
	return concat(steps, followLoop(cur, CIRCUIT_END))
end

local function backToCentre()
	return concat({
		go(-7, -790, "Straight on at the lights.", nil, 16),
		go(-7, -950, "Straight on, over the highway bridge.", nil, 16),
		go(-7, -1110, "Straight on at the lights.", nil, 16),
		go(-7, -1505, "STOP at the line. Then go straight across.", nil, 12),
	}, R.toBays())
end

local ROUTES = {}
-- C1: emergency brake + S-course (through the traffic lights), back to a test bay
ROUTES.C1 = function()
	return concat(circuit({ "EBrake", "S" }), {
		go(-7, -1505, "Turn LEFT towards the office.", "Left", 12),
	}, R.toBays())
end
-- C2: one parking course + the S-course or crank + a kerbside stop, all in the circuit (creator, 2026-11-11:
-- under 4 minutes, no driving round for nothing). Only sets that fit in about one lap of the loop are used.
ROUTES.C2 = function()
	local sets = {}
	for _, p in { "Vertical", "Directional", "Parallel" } do
		for _, t in { "S", "Crank" } do
			local set = { p, t, "Kerbside" }
			table.insert(sets, { set = set, cost = circuitCost(set) })
		end
	end
	local best = math.huge
	for _, s in sets do best = math.min(best, s.cost) end
	local ok = {}
	for _, s in sets do if s.cost <= math.max(best + 250, 1800) then table.insert(ok, s.set) end end
	return concat(circuit(ok[math.random(1, #ok)]), {
		go(-7, -1505, "Turn LEFT towards the office.", "Left", 12),
	}, R.toBays())
end
-- C3: one timed course (S or crank), then into town and a short highway run (round 34 interchange): up Main Road
-- over the bridge, east through town to the Swallow Estate road, down its slip road onto the highway, stay in the
-- left lane, leave at the Main Road exit, keep right for the lights, turn right and come back over the bridge (creator, 2026-11-11: under 4 min)
ROUTES.C3 = function()
	local chosen = pickRandom({ "S", "Crank" }, 1)
	return concat(circuit(chosen, Tests.TIME_LIMIT.C3), {
		go(7, -1445, "Turn RIGHT onto Main Road.", "Right", 12),
		go(7, -1110, "Straight on at the lights.", nil, 16),
		go(7, -950, "Straight on, over the highway bridge.", nil, 16),
		go(7, -790, "Straight on at the lights.", nil, 16),
		go(54, -467, "Roundabout: take the FIRST exit, left.", "Left", 18),
		go(487, -400, "Turn RIGHT.", "Right", 16),
		go(534, -207, "Roundabout: take the FIRST exit, left.", "Left", 18),
		go(853, -300, "Turn LEFT at the end.", "Left", 16),
		go(851, -690, "Go down the slip road to the highway.", nil, 18),
		go(657, -885, "Join the highway. Limit 110. Keep left.", nil, 22),
		go(440, -903, "Stay in the left lane. Take the Main Road exit.", "Left", 22),
		go(124, -796, "Keep RIGHT for the traffic lights.", nil, 14),
		go(16, -790, "Turn RIGHT at the lights onto Main Road.", "Right", 14),
		go(-7, -950, "Straight on, over the highway bridge.", nil, 16),
		go(-7, -1110, "Straight on at the lights.", nil, 16),
		go(-7, -1505, "STOP at the line. Then go straight across.", nil, 12),
	}, R.toBays())
end
-- C4: timed S-course (strict), then the High Street parallel park (timed) and straight back up Main Road
-- (creator, 2026-11-11: under 4 minutes - the crank and the supermarket were dropped)
ROUTES.C4 = function()
	local tl = Tests.TIME_LIMIT.C4
	return concat(circuit({ "S" }, tl), {
		go(7, -1445, "Turn RIGHT onto Main Road.", "Right", 12),
		go(7, -1110, "Straight on at the lights.", nil, 16),
		go(7, -950, "Straight on, over the highway bridge.", nil, 16),
		go(7, -790, "Straight on at the lights.", nil, 16),
		go(10, -560, "Straight on at the next junction.", nil, 16),
		go(7, -420, "Roundabout: straight on, second exit.", nil, 18),
		go(-60, -374, "Turn RIGHT into Elm Street. Limit 40.", "Right", 12),
		go(-473, -300, "Turn LEFT at the end.", "Left", 16),
		go(-380, -207, "Roundabout: take the FIRST exit, left.", "Left", 18),
		park({ "HighStreet_Gap" }, "Park in the gap on your LEFT. Handbrake on. %s", { orient = "parallel", pullOut = "Right", timed = tl.Parallel, course = "Parallel" }),
		go(-7, -219, "Turn LEFT onto Main Road.", "Left", 16),
		go(-7, -300, "Straight on at the traffic lights.", nil, 16),
		go(-10, -560, "Roundabout: straight on, second exit.", nil, 18),
	}, backToCentre())
end

---------------------------------------------------------------- choosing free bays
local function occupied(z, ignoreCar)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { roads, ignoreCar }
	for _, p in workspace:GetPartBoundsInBox(z.CFrame, V(z.Size.X - 1, 4, z.Size.Z - 1), params) do
		if p.CanCollide and p.Name ~= "Baseplate" then return true end
	end
	return false
end
local function pickZone(list, ignoreCar, prefer)
	local free = {}
	for _, z in list do
		if typeof(z) == "string" then z = zone(z) end
		if z and not occupied(z, ignoreCar) then table.insert(free, z) end
	end
	if #free == 0 then return nil end
	if prefer then
		local best = {}
		for _, z in free do if prefer(z) then table.insert(best, z) end end
		if #best > 0 then free = best end
	end
	return free[math.random(1, #free)]
end
local function testBays()
	local t = {}
	for _, z in Zones:GetChildren() do
		if z:GetAttribute("Role") == "TestBay" then table.insert(t, z) end
	end
	return t
end
-- supermarket: prefer a free bay with parked cars on both sides
local function betweenCars(z)
	local left = Zones:FindFirstChild("Supermarket_" .. z.Name:match("_(%a)%d+$") .. (tonumber(z.Name:match("(%d+)$")) - 1), true)
	local right = Zones:FindFirstChild("Supermarket_" .. z.Name:match("_(%a)%d+$") .. (tonumber(z.Name:match("(%d+)$")) + 1), true)
	return left and right and occupied(left) and occupied(right)
end

---------------------------------------------------------------- the test car
local function placeCarAt(car, cf)
	local pos = V(cf.X, 0.2 + CAR_HEIGHT, cf.Z)
	local look = flat(cf.LookVector).Unit
	car:PivotTo(CFrame.lookAt(pos, pos + look))
end

local function cleanup(sess)
	if sess.cleaned then return end
	sess.cleaned = true
	sessions[sess.player] = nil
	for _, c in sess.connections do c:Disconnect() end
	for _, p in sess.probes do p:Destroy() end
	local char = sess.player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and sess.car and sess.car.Parent then
		local seat = sess.car:FindFirstChild("DriverSeat")
		if seat and seat.Occupant == hum then
			local w = seat:FindFirstChild("SeatWeld")
			if w then w:Destroy() end
			hum.Sit = false
		end
	end
	task.wait(0.2)
	if sess.player.Parent and char and char.Parent then
		char:PivotTo(AFTER_TEST_SPOT)
	end
	if sess.car then sess.car:Destroy() end
	testEvent:FireClient(sess.player, "Ended")
end

function finish(sess, passed)
	if sess.ended then return end
	sess.ended = true
	sess.passed = passed and sess.points <= Tests.FAIL_LIMIT[sess.class]
	if sess.practice then
		local chassis0 = sess.car and sess.car:FindFirstChild("Chassis")
		if chassis0 then chassis0.Anchored = true end
		testEvent:FireClient(sess.player, "Result", {
			title = sess.lic.name .. " (practice)", passed = passed, practice = true, points = 0, limit = Tests.FAIL_LIMIT[sess.class],
			faults = sess.faults, failReason = sess.failReason, time = math.floor(now() - sess.startTime), id = sess.id, class = sess.class,
		})
		sess.resultShownAt = now()
		return
	end
	if sess.passed then grant(sess.player, sess.id) end
	-- (creator 2026-11-17: the early "wow" car) passing C2 gives a free Sakuma STR
	if sess.passed and sess.class == "C2" then
		local gc = game.ServerStorage:FindFirstChild("GiveCar")
		if gc then
			local ok, given = pcall(function() return gc:Invoke(sess.player, "SakumaSTR") end)
			if ok and given then sess.wowCar = "Sakuma STR" end
		end
	end
	-- freeze the car where it is
	local chassis = sess.car and sess.car:FindFirstChild("Chassis")
	if chassis then chassis.Anchored = true end
	local sheet = {
		title = sess.lic.name, passed = sess.passed, points = sess.points, limit = Tests.FAIL_LIMIT[sess.class],
		faults = sess.faults, failReason = sess.failReason, time = math.floor(now() - sess.startTime),
		hardcoreUnlocked = sess.player:GetAttribute("HardcoreUnlocked") == true,
		id = sess.id, class = sess.class,
	}
	if sess.wowCar then sheet.unlockedCar = sess.wowCar end
	if sess.passed then
		say(sess, "You passed! Well done!", "pass")
	end
	-- rewards (ServerStorage.Progression): pass = cash + XP (x1.5 first try), fail = a little XP for trying
	do
		local REWARD = { C1 = { 1500, 200 }, C2 = { 2500, 300 }, C3 = { 4000, 400 }, C4 = { 6000, 500 } } -- round 50: cash x5
		local r = REWARD[sess.class] or { 1500, 200 }
		local attempts = 0
		pcall(function()
			local list = game:GetService("HttpService"):JSONDecode(sess.player:GetAttribute("TestAttempts") or "{}")
			attempts = list[sess.id] or 0
		end)
		local P = require(game.ServerStorage:WaitForChild("Progression"))
		if sess.passed then
			local first = attempts == 0
			local cash, xp = P.reward(sess.player, { cash = r[1] * (first and 1.5 or 1), xp = r[2] * (first and 1.5 or 1), reason = "Passed " .. sess.lic.name, quiet = true })
			sheet.reward = { cash = cash, xp = xp, first = first }
		else
			local _, xp = P.reward(sess.player, { xp = 25, reason = "Driving test", quiet = true })
			sheet.reward = { cash = 0, xp = xp }
		end
		local ev = game.ServerStorage:FindFirstChild("TestFinished")
		if ev then ev:Fire(sess.player, sess.class, sess.passed, sess.points, attempts == 0) end
	end
	testEvent:FireClient(sess.player, "Result", sheet)
	sess.resultShownAt = now()
	addAttempt(sess.player, sess.id)
	sess.player:SetAttribute("PracticeSeconds", 0)
end

---------------------------------------------------------------- steps
local STEP = {}

local function targetOf(sess, step)
	if step.kind == "go" then return step.to end
	if step.kind == "zone" then local z = zone(step.zone); return z and z.Position end
	if step.kind == "course" then local z = zone("Course_" .. step.course .. "_End"); return z and z.Position end
	if step.kind == "park" or step.kind == "kerbstop" then return sess.parkZone and sess.parkZone.Position end
	if step.kind == "ebrake" then local z = zone("Course_EBrake_Stop"); return z and z.Position end
	if step.kind == "finish" then return sess.finishTarget end
	return nil
end

local function instruct(sess, text, target)
	sess.currentText = text
	-- (20 Nov) the guide line also follows on to the next places, and hides inside a course (follow the kerbs)
	local extra = { nxt = {}, noPath = sess.step and sess.step.kind == "course" or nil }
	local i = (sess.stepIndex or 0) + 1
	while #extra.nxt < 2 and sess.steps and sess.steps[i] do
		local st = sess.steps[i]
		if st.kind ~= "go" and st.kind ~= "zone" then break end
		local t = targetOf(sess, st)
		if t then table.insert(extra.nxt, t) end
		i += 1
	end
	testEvent:FireClient(sess.player, "Instruction", text, target, extra)
	-- (2026-11-17) the bay to park in, for the glowing outline (green when the whole car is in)
	local st = sess.step
	if st and (st.kind == "park" or st.kind == "kerbstop") and sess.parkZone then
		testEvent:FireClient(sess.player, "ParkZone", sess.parkZone.CFrame, sess.parkZone.Size)
	else
		testEvent:FireClient(sess.player, "ParkZone", nil)
	end
	sendStatus(sess)
end

local function signalCheck(sess, signal, since, what)
	if not signal then return end
	if (sess.lastInd[signal] or -1e9) < since then
		fault(sess, "Signal", "No " .. signal:lower() .. " signal " .. what)
	end
end

local function startStep(sess, i)
	sess.stepIndex = i
	local step = sess.steps[i]
	if not step then
		finish(sess, true)
		return
	end
	sess.step = step
	sess.stepStart = now()
	sess.stepStartPos = sess.car.PrimaryPart and sess.car.PrimaryPart.Position
	sess.stepData = {}
	sess.best = math.huge
	sess.wrongFlag = false
	sess.deadline = nil
	local timed
	if step.kind == "course" then
		local tl = Tests.TIME_LIMIT[sess.class]
		timed = tl and tl[step.course]
	elseif step.kind == "park" then
		timed = step.timed
	end
	if timed then sess.deadline = workspace:GetServerTimeNow() + timed; sess.stepData.limit = timed end

	if step.kind == "prep" then
		sess.stepData.startPos = sess.car.PrimaryPart.Position
		local nxt = sess.steps[i + 1]
		instruct(sess, "Engine on (Y), handbrake off (F). Then: " .. (nxt and nxt.text:sub(1, 1):lower() .. nxt.text:sub(2) or "drive off."), nxt and targetOf(sess, nxt))
	elseif step.kind == "park" or step.kind == "kerbstop" then
		local z
		if step.kind == "kerbstop" then
			z = zone(step.zone)
		elseif step.zones == "SUPERMARKET" then
			z = pickZone(supermarketBays, sess.car, betweenCars)
		elseif step.sameAsPrevious and sess.lastParkIndex then
			z = zone(step.zones[sess.lastParkIndex])
		else
			z = pickZone(step.zones, sess.car)
		end
		if not z then
			-- every bay is taken: skip this part of the test
			say(sess, "All spaces are full. We'll skip this.")
			startStep(sess, i + 1)
			return
		end
		sess.parkZone = z
		if step.zones ~= "SUPERMARKET" and type(step.zones) == "table" then
			for k, n in step.zones do if n == z.Name then sess.lastParkIndex = k end end
		end
		local label = z:GetAttribute("Label") or ((step.label or "") .. tostring(z:GetAttribute("Bay") or ""))
		local text = step.text
		if text:find("%%s") then
			if step.zones == "SUPERMARKET" or step.label then
				text = string.format(text, label)
			else
				text = string.format(text, timed and ("You have " .. timed .. " seconds.") or "")
			end
		end
		if timed and not text:find("seconds") then text ..= " You have " .. timed .. " seconds." end
		instruct(sess, text, z.Position)
	elseif step.kind == "ebrake" then
		sess.stepData.triggerX = math.random(10, 45)
		instruct(sess, "Drive at 20 or more. Brake hard when I say STOP!", targetOf(sess, step))
	elseif step.kind == "finish" then
		local z = pickZone(testBays(), sess.car)
		sess.finishTarget = z and z.Position or V(85, 0.2, -1550)
		instruct(sess, "Park in a TEST bay. Handbrake on (F), engine off (Y).", sess.finishTarget)
	else
		instruct(sess, step.text, targetOf(sess, step))
	end
end

function nextStep(sess)
	if sess.ended then return end
	startStep(sess, sess.stepIndex + 1)
end

-- generic "getting there" checks for go / zone steps (wrong way, lost, too slow)
local function progressCheck(sess, dist, step, info)
	if dist < sess.best then sess.best = dist end
	if dist > sess.best + 90 and not sess.wrongFlag then
		sess.wrongFlag = true
		fault(sess, "WrongTurn")
		say(sess, "Wrong way. Turn round and follow the arrow.", "comment")
	elseif dist < sess.best + 25 then
		sess.wrongFlag = false
	end
	if dist > sess.best + 500 then
		failTest(sess, "Lost")
		return
	end
	local allowed = 90 + (step.to and sess.stepStartPos and (flat(step.to) - flat(sess.stepStartPos)).Magnitude / 6 or 60)
	if now() - sess.stepStart > math.max(allowed, 120) then
		failTest(sess, "Timeout")
	end
end

STEP.prep = function(sess, step, info)
	if (info.pos - sess.stepData.startPos).Magnitude > 2.5 then
		sess.moving = true
		nextStep(sess)
	elseif now() - sess.stepStart > 240 then
		failTest(sess, "Timeout")
	end
end

STEP.go = function(sess, step, info)
	local d = (flat(info.pos) - flat(step.to)).Magnitude
	if d <= step.r then
		signalCheck(sess, step.signal, sess.stepStart - 6, "for the turn")
		nextStep(sess)
		return
	end
	progressCheck(sess, d, step, info)
end

STEP.zone = function(sess, step, info)
	local z = zone(step.zone)
	if z and inZone(z, info.pos) then
		signalCheck(sess, step.signal, sess.stepStart - 6, "for the turn")
		nextStep(sess)
		return
	end
	progressCheck(sess, (flat(info.pos) - flat(z.Position)).Magnitude, step, info)
end

STEP.course = function(sess, step, info)
	local endZ = zone("Course_" .. step.course .. "_End")
	local area = zone("Course_" .. step.course .. "_Area")
	if endZ and inZone(endZ, info.pos) then
		local t = now() - sess.stepStart
		if sess.stepData.limit then
			say(sess, string.format("Course done in %.1f seconds (limit %d).", t, sess.stepData.limit))
		end
		nextStep(sess)
		return
	end
	if sess.stepData.limit and now() - sess.stepStart > sess.stepData.limit then
		failTest(sess, "CourseTime", step.course == "S" and "S-course" or "crank course")
		return
	end
	if area and not inZone(area, info.pos) then
		sess.stepData.outside = (sess.stepData.outside or 0) + info.dt
		if sess.stepData.outside > 2 then failTest(sess, "Lost", "left the course") end
	else
		sess.stepData.outside = 0
	end
	if now() - sess.stepStart > 240 then failTest(sess, "Timeout") end
end

local function orientationOk(step, look, zoneCF)
	if step.orient == "parallel" then
		return math.abs(look:Dot(flat(zoneCF.RightVector))) > 0.9 or math.abs(look:Dot(flat(zoneCF.LookVector))) > 0.9
	end
	if step.orient == "reverseIn" then return look.Z > 0.7 end -- garages open to the south: reversed in = facing south
	if step.orient == "forwardSouth" then return look.Z > 0.7 end
	return true
end

local function parkLike(sess, step, info, isKerb)
	local z = sess.parkZone
	local d = sess.stepData
	if d.phase == nil then d.phase = "in" end
	if step.timed and not d.done and not d.noTimer and now() - sess.stepStart > step.timed then
		failTest(sess, "CourseTime", "parking")
		return
	end
	if d.phase == "in" then
		local inside
		if isKerb then
			local l = z.CFrame:PointToObjectSpace(info.pos)
			-- (round 49: easier) a bit further from the kerb and a bit more crooked still counts
			inside = math.abs(l.X) <= z.Size.X / 2 + 1.6 and math.abs(l.Z) <= z.Size.Z / 2 + 1.8 and math.abs(info.look.X) > 0.88
		else
			inside = carInside(z, info.cf, PARK_MARGIN)
		end
		if inside and info.speed < 0.4 then
			d.still = (d.still or 0) + info.dt
		else
			d.still = 0
		end
		if d.still > 0.6 then
			if isKerb then signalCheck(sess, "Left", sess.stepStart - 4, "when pulling in") end
			if not isKerb and not orientationOk(step, info.look, z.CFrame) then
				fault(sess, "WrongWayIn", step.orient == "reverseIn" and "Didn't reverse into the lot" or nil)
			end
			d.phase = "handbrake"
			d.since = now()
			if not info.handbrake then say(sess, "Good. Handbrake on, please (F).") end
		end
		if not inside and now() - sess.stepStart > 300 then failTest(sess, "Timeout") end
	elseif d.phase == "handbrake" then
		if info.handbrake then
			d.done = true
			sess.deadline = nil
			if step.timed then say(sess, string.format("Parked in %.1f seconds.", now() - sess.stepStart)) end
			if step.pullOut then
				sess.pullOut = { zone = z, signal = step.pullOut, since = now() }
			end
			if isKerb then
				say(sess, "Thanks. Signal, then move off when safe.")
			end
			nextStep(sess)
		elseif now() - d.since > 8 then
			fault(sess, "HandbrakePark")
			d.since = math.huge
			d.phase = "handbrake"
		end
		if info.speed > 2 and not info.handbrake then
			-- drove off again without finishing: back to parking
			d.phase = "in"
		end
	end
end
STEP.park = function(sess, step, info) parkLike(sess, step, info, false) end
STEP.kerbstop = function(sess, step, info) parkLike(sess, step, info, true) end

STEP.ebrake = function(sess, step, info)
	local d = sess.stepData
	local run, stopZ = zone("Course_EBrake_Run"), zone("Course_EBrake_Stop")
	if not d.triggered then
		local inRun = inZone(run, info.pos) or inZone(stopZ, info.pos)
		if inRun and info.vel.X < 0 and (info.pos.X <= d.triggerX or inZone(stopZ, info.pos)) then
			d.triggered = true
			d.at = info.pos
			d.time = now()
			if info.speed < 18 then fault(sess, "EBrakeSlow") end
			testEvent:FireClient(sess.player, "Stop")
			say(sess, "STOP!", "stop")
			return
		end
		local d2 = (flat(info.pos) - flat(run.Position)).Magnitude
		progressCheck(sess, d2, step, info)
	else
		if info.speed < 0.5 then
			local dist = (flat(info.pos) - flat(d.at)).Magnitude
			local t = now() - d.time
			if dist > 60 then
				failTest(sess, "EBrakeFail", string.format("%.0f studs", dist))
				return
			elseif dist > 30 or t > 3 then
				fault(sess, "EBrakeLate")
			else
				say(sess, string.format("Good stop - %.0f studs in %.1f s.", dist, t))
			end
			nextStep(sess)
		elseif (flat(info.pos) - flat(d.at)).Magnitude > 60 then
			failTest(sess, "EBrakeFail")
		end
	end
end

STEP.finish = function(sess, step, info)
	local d = sess.stepData
	local inBay = false
	for _, z in testBays() do
		if carInside(z, info.cf, PARK_MARGIN) then inBay = true; break end
	end
	if inBay and info.speed < 0.4 then
		d.still = (d.still or 0) + info.dt
		if info.handbrake and not info.engine then
			finish(sess, true)
			return
		end
		if d.still > 10 and not d.nagged then
			d.nagged = true
			if not info.handbrake then fault(sess, "HandbrakePark") end
			say(sess, "Handbrake on (F) and engine off (Y), please.")
		end
	else
		d.still = 0
		local dist = (flat(info.pos) - flat(sess.finishTarget)).Magnitude
		if now() - sess.stepStart > 240 then failTest(sess, "Timeout") end
		if dist > 400 then failTest(sess, "Lost") end
	end
end

---------------------------------------------------------------- FAULT CHECKS (run every tick)
local LOOP_SIDES = { -- one-way loop: where each side is and which way traffic must go
	{ x0 = -440, x1 = 140, z0 = -1488, z1 = -1460, dir = V(1, 0, 0) },
	{ x0 = 152, x1 = 180, z0 = -1940, z1 = -1500, dir = V(0, 0, -1) },
	{ x0 = -440, x1 = 140, z0 = -1980, z1 = -1952, dir = V(-1, 0, 0) },
	{ x0 = -480, x1 = -452, z0 = -1940, z1 = -1500, dir = V(0, 0, 1) },
}
local ONE_WAY_COURSES = { { "Course_S_Area", V(-1, 0, 0) }, { "Course_Parallel1_Area", V(1, 0, 0) }, { "Course_Parallel2_Area", V(1, 0, 0) }, { "Course_Kerbside_Area", V(1, 0, 0) } }
local BOX_CENTRE = V(-150, 0, -1720)

local function isCarModel(inst)
	local a = inst
	while a and a ~= workspace do
		if a:IsA("Model") and CollectionService:HasTag(a, "Car") then return a end
		a = a.Parent
	end
	return nil
end
local function partTop(p)
	local cf, s = p.CFrame, p.Size
	local up = cf:VectorToObjectSpace(Vector3.yAxis)
	return p.Position.Y + 0.5 * (math.abs(up.X) * s.X + math.abs(up.Y) * s.Y + math.abs(up.Z) * s.Z)
end
local function isGround(p)
	if p:GetAttribute("RoadSurface") or p.Material == Enum.Material.Asphalt then return true end
	local n = p.Name
	return n == "Surface" or n:match("^Segment") or n:match("^Seg_") or n:match("^Ring") or n == "Driveway" or n:match("^Notch") or n:match("^Lane") or n:match("^Aisle") or n:match("^Row") or n:match("^Bay") or n == "Pad" or n:match("^GarageFloor")
end

-- a player's car ran into a pedestrian (sent by PedestrianServer)
do
	local hitEvent = game.ServerStorage:FindFirstChild("PedestrianHit") or Instance.new("BindableEvent")
	hitEvent.Name = "PedestrianHit"
	hitEvent.Parent = game.ServerStorage
	hitEvent.Event:Connect(function(carModel, hitSpeed)
		for _, sess in sessions do
			if sess.car == carModel and not sess.ended then failTest(sess, "Pedestrian") end
		end
	end)
end

local STRICT_PEDS = {} -- classes listed here fail straight away for crossing mistakes (none since the easier tests)

local function pedestrianChecks(sess, info)
	local pos, look, speed = info.pos, info.look, info.speed
	local fl = Vector3.new(look.X, 0, look.Z)
	if fl.Magnitude < 0.1 then return end
	fl = fl.Unit
	for _, p in PedState.list do
		local rel = Vector3.new(p.pos.X - pos.X, 0, p.pos.Z - pos.Z)
		local d = rel.Magnitude
		if d < 50 then
			if p.centre and (p.crossing or (p.waiting and p.kind == "zebra" and p.waitT > 1.5)) then
				local toC = Vector3.new(p.centre.X - pos.X, 0, p.centre.Z - pos.Z)
				local ahead = toC:Dot(fl)
				-- heads-up from the examiner
				if ahead > 14 and ahead < 50 and toC.Magnitude < 52 and speed > 5 then
					if not sess.cooldowns.pedHint or now() > sess.cooldowns.pedHint then
						sess.cooldowns.pedHint = now() + 25
						say(sess, p.crossing and "People crossing ahead. Get ready to stop." or "Someone is at the zebra. Slow down.")
					end
				end
				-- driving over the crossing while they're on it / waiting at the zebra
				if toC.Magnitude < 9 and speed > 3 and ahead > -3 then
					local key = (p.kind == "zebra") and "ZebraPed" or "PedCrossing"
					if STRICT_PEDS[sess.class] then failTest(sess, key) return end
					fault(sess, key, nil, "pedx", 10)
				end
			elseif d < 5.5 and speed > 20 then
				fault(sess, "PedClose", nil, "pedclose", 10)
			end
		end
	end
end

local function collisionChecks(sess, info)
	local car = sess.car
	local params = sess.overlap
	local roadY = info.pos.Y - CAR_HEIGHT
	local body, low = sess.probes[1], sess.probes[2]
	body.CFrame = info.cf * CFrame.new(0, 1.6, 0)
	low.CFrame = info.cf * CFrame.new(0, -0.95, 0)
	local function kerbHit(h)
		local c = h:GetAttribute("CourseKerb")
		fault(sess, "Kerb", c == "Garage" and "Touched the kerb at the back of the lot" or c == "Cone" and "Hit a cone" or ("Touched the kerb (" .. tostring(c) .. ")"), "kerb", 2.5)
	end
	-- a gentle bump (walking pace) is a few points; a real crash fails the test
	local function crash(what)
		if info.speed < 9 then -- (round 49: was 6)
			fault(sess, "Bump", "Bumped into " .. what, "bump", 4)
		else
			failTest(sess, "Collision", what)
		end
	end
	local function hitThing(h)
		-- AI traffic: only your fault if you drove into it
		local ai = h:FindFirstAncestorWhichIsA("Model")
		if ai and ai:GetAttribute("AITraffic") then
			local hp = ai.PrimaryPart
			local aiSpeed = hp and flat(hp.AssemblyLinearVelocity).Magnitude or 0
			if aiSpeed > math.max(3, info.speed + 1) or info.speed < 2 then
				if not sess.cooldowns["hitby"] or now() > sess.cooldowns["hitby"] then
					sess.cooldowns["hitby"] = now() + 5
					say(sess, "That car hit us. Not your fault!")
				end
				return
			end
			crash("another car")
			return
		end
		local other = isCarModel(h)
		if other and other ~= car then
			local oc = other.PrimaryPart
			local theirSpeed = oc and flat(oc.AssemblyLinearVelocity).Magnitude or 0
			local driverName = other:GetAttribute("Driver")
			if driverName and driverName ~= "" and theirSpeed > math.max(3, info.speed + 1) then
				if not sess.cooldowns["hitby"] or now() > sess.cooldowns["hitby"] then
					sess.cooldowns["hitby"] = now() + 5
					say(sess, "Another car hit us. Not your fault!")
					local p = Players:FindFirstChild(driverName)
					if p then carEvent:FireClient(p, "Message", "WARNING: you hit a learner driver on a driving test! Drive carefully.") end
				end
				return
			end
			crash("another car")
			return
		end
		local m = h:FindFirstAncestorWhichIsA("Model")
		if m and m:FindFirstChildOfClass("Humanoid") then
			failTest(sess, "Collision", "a person")
			return
		end
		local what = (m and m ~= workspace and m.Name or h.Name):gsub("_%d+$", ""):gsub("_", " ")
		crash(what)
	end
	for _, h in workspace:GetPartsInPart(body, params) do
		if sess.ended then return end
		if h:GetAttribute("CourseKerb") then kerbHit(h)
		elseif h.CanCollide and not isGround(h) then hitThing(h) end
	end
	for _, h in workspace:GetPartsInPart(low, params) do
		if sess.ended then return end
		if h:GetAttribute("CourseKerb") then
			kerbHit(h)
		elseif h.CanCollide and not isGround(h) and partTop(h) > roadY + 0.45 then
			local n = h.Name
			if n:match("^Pavement") or n:match("^Kerb") or n:match("Island") or n:match("Plaza") then
				fault(sess, "Pavement", nil, "pavement", 4)
			else
				hitThing(h)
			end
		end
	end
end

local function lineChecks(sess, info)
	local front = info.pos + info.look * 6.6
	for i, line in stopLines do
		local rel = front - line.pos
		if math.abs(rel.X) < 70 and math.abs(rel.Z) < 70 and math.abs(rel.Y) < 8 then
			local d = rel:Dot(line.travel)
			local lat = math.abs(rel:Dot(line.right))
			local prev = sess.lineD[i]
			-- "crossed" = the front is more than 1 stud past the line (just touching it isn't crossing)
			if lat <= line.half and prev and prev < 1 and d >= 1 and info.vel:Dot(line.travel) > 0.5 then
				if line.signal then
					local st = line.signal:GetAttribute("State")
					if st == "Red" or st == "RedAmber" then
						fault(sess, "RedLight", nil, "redlight", 8)
						if sess.ended then return end
					end
				elseif (sess.lineMin[i] or 99) > 1.0 then
					fault(sess, "StopLine")
				end
				sess.lineMin[i] = nil
			end
			if lat <= line.half + 2 and d > -16 and d < 1 then
				sess.lineMin[i] = math.min(sess.lineMin[i] or 99, info.speed)
			elseif d < -30 or lat > line.half + 6 then
				sess.lineMin[i] = nil
			end
			sess.lineD[i] = (lat <= line.half + 4) and d or nil
		else
			sess.lineD[i] = nil
		end
	end
end

-- is there a red light just ahead (so stopping is fine)?
local function waitingAtLine(sess, info)
	local front = info.pos + info.look * 6.6
	for _, line in stopLines do
		local rel = front - line.pos
		local d = rel:Dot(line.travel)
		if d > -45 and d < 2 and math.abs(rel:Dot(line.right)) < line.half + 3 and math.abs(rel.Y) < 8 then
			return true
		end
	end
	return false
end

local function roadChecks(sess, info, dt)
	local pos, look, speed = info.pos, info.look, info.speed
	-- speed limit
	local kind, limit, part = SpeedLimits.probe(pos, sess.class)
	if kind then sess.limit = limit end
	sess.roadPart = part
	if sess.limit then
		local over = speed - sess.limit
		if over > (Tests.FAR_SPEED[sess.class] or 15) then
			failTest(sess, "FarSpeeding", math.floor(speed) .. " in a " .. sess.limit)
			return
		end
		if over > (Tests.SPEED_MARGIN[sess.class] or 2) then
			sess.overT += dt
			if sess.overT > 1 then fault(sess, "Speeding", "Went over the speed limit (" .. sess.limit .. ")", "speed", 8) end
		else
			sess.overT = 0
		end
	end
	-- handbrake (round 49: no seatbelts any more)
	if speed > 4 and info.handbrake and not sess.flags.handbrake then
		sess.flags.handbrake = true
		fault(sess, "HandbrakeOn")
	end
	-- yellow box
	local b = pos - BOX_CENTRE
	if math.abs(b.X) < 12.5 and math.abs(b.Z) < 12.5 and speed < 0.3 then
		sess.boxT += dt
		if sess.boxT > 1.5 and not sess.flags.box then
			sess.flags.box = true
			fault(sess, "YellowBox")
		end
	elseif math.abs(b.X) > 14 or math.abs(b.Z) > 14 then
		sess.boxT = 0
		sess.flags.box = false
	end
	-- pedestrians: crossings, zebras, passing too close
	pedestrianChecks(sess, info)
	if sess.ended then return end
	-- zebra crossings: slow down
	if speed > 25 then
		for _, zb in zebras do
			local l = zb.cf:PointToObjectSpace(pos)
			if math.abs(l.X) < zb.size.X / 2 + 10 and math.abs(l.Z) < zb.size.Z / 2 + 10 and math.abs(l.Y) < 10 then
				fault(sess, "Zebra", nil, "zebra", 15)
			end
		end
	end
	-- one-way roads (wrong way = instant fail)
	local fwd = info.fwd
	local wrong = false
	if fwd > 2 then
		for _, s in LOOP_SIDES do
			if pos.X > s.x0 and pos.X < s.x1 and pos.Z > s.z0 and pos.Z < s.z1 and look:Dot(s.dir) < -0.6 then wrong = true end
		end
		for _, c in ONE_WAY_COURSES do
			local z = zone(c[1])
			if z and inZone(z, pos) and look:Dot(c[2]) < -0.6 then wrong = true end
		end
		-- the highway (round 33: the whole of it, through town too): drive on the left of each carriageway piece,
		-- which points along its route (left half = with it, right half = against it)
		if part and part:IsDescendantOf(roads.Highway) and part.Name == "Carriageway" then
			local lx = part.CFrame:PointToObjectSpace(pos).X
			local along = look:Dot(flat(part.CFrame.LookVector).Unit)
			if (lx < -3 and along < -0.6) or (lx > 3 and along > 0.6) then wrong = true end
		end
	end
	if wrong then
		sess.wrongT += dt
		if sess.wrongT > 0.8 then failTest(sess, "WrongWay") return end
	else
		sess.wrongT = 0
	end
	-- keep left on two-way roads
	local twoWay = part and fwd > 2 and (part.Name == "Surface" or part.Name:match("^Segment") or part.Name:match("^Seg_"))
		and part.Size.X >= 20 and part.Size.X <= 60
		and not part:IsDescendantOf(roads.Highway)
		and not (roads:FindFirstChild("Junctions") and part:IsDescendantOf(roads.Junctions))
		and not (roads:FindFirstChild("CarParks") and part:IsDescendantOf(roads.CarParks))
	if twoWay and part:IsDescendantOf(centre) then
		local m = part.Parent
		twoWay = m and (m.Name:match("^Inner_") or m.Name == "EntranceRoad")
	end
	if twoWay then
		local top = part
		while top.Parent and top.Parent ~= roads.Streets and top.Parent ~= workspace do top = top.Parent end
		if top.Name:match("^SlipLink") then twoWay = false end
	end
	if twoWay then
		-- only when driving along the road (turning across it at a junction is fine)
		local along = look:Dot(flat(part.CFrame.LookVector).Unit)
		if math.abs(along) < 0.85 then twoWay = false end
	end
	if twoWay then
		local lx = part.CFrame:PointToObjectSpace(pos).X
		local sgn = look:Dot(flat(part.CFrame.LookVector)) >= 0 and 1 or -1
		if lx * sgn > 1.0 then
			sess.sideT += dt
			if sess.sideT > 1.5 and not sess.flags.centre then
				sess.flags.centre = true
				fault(sess, "CentreLine")
			end
			if sess.sideT > 7 then failTest(sess, "WrongSide") return end
		else
			sess.sideT = math.max(0, sess.sideT - dt * 2)
			if sess.sideT == 0 then sess.flags.centre = false end
		end
	else
		sess.sideT = math.max(0, sess.sideT - dt * 2)
	end
	-- hesitation: stopped for ages for no reason
	local k = sess.step and sess.step.kind
	if speed < 0.3 and (k == "go" or k == "zone" or k == "course") and not waitingAtLine(sess, info) then
		sess.stillT += dt
		if sess.stillT > 20 and not sess.flags.hesitate then
			sess.flags.hesitate = true
			fault(sess, "Hesitation")
		end
	else
		sess.stillT = 0
		if speed > 3 then sess.flags.hesitate = false end
	end
	-- signal when pulling out of a parking space
	if sess.pullOut then
		local po = sess.pullOut
		local l = po.zone.CFrame:PointToObjectSpace(pos)
		if math.abs(l.X) > po.zone.Size.X / 2 + 3 or math.abs(l.Z) > po.zone.Size.Z / 2 + 3 then
			signalCheck(sess, po.signal, po.since, "when pulling out")
			sess.pullOut = nil
		end
	end
end

-- (creator 2026-11-17: examiner heads-ups) say what's coming before the learner gets there:
-- traffic lights / stop lines / speed limit changes on the road ahead (each one once, re-armed after 40 s)
local function headsUp(sess, info)
	if not info or info.speed < 3 then return end
	sess.heard = sess.heard or {}
	local now_ = now()
	local fwd = flat(info.vel)
	if fwd.Magnitude < 1 then return end
	fwd = fwd.Unit
	local pos = info.pos
	for _, l in stopLines do
		local rel = flat(l.pos) - flat(pos)
		local ahead = rel:Dot(fwd)
		local side = math.abs(rel:Dot(Vector3.new(-fwd.Z, 0, fwd.X)))
		if ahead > 18 and ahead < 55 and side < 12 and l.travel:Dot(fwd) > 0.7 then
			local key = l.name .. math.floor(l.pos.X) .. "," .. math.floor(l.pos.Z)
			if not sess.heard[key] or now_ - sess.heard[key] > 40 then
				sess.heard[key] = now_
				if l.signal then say(sess, "Traffic lights ahead. Stop if they're red.")
				else say(sess, "Stop line ahead. Stop, look, then go.") end
			end
			break
		end
	end
	-- speed limit change about 40 studs ahead
	local ok, kind, lim = pcall(SpeedLimits.probe, pos + fwd * 40, sess.class)
	if ok and kind and lim and sess.limit and lim < sess.limit then
		local key = "lim" .. lim
		if not sess.heard[key] or now_ - sess.heard[key] > 40 then
			sess.heard[key] = now_
			say(sess, "Speed limit " .. lim .. " coming up. Slow down a bit.")
		end
	end
end

local function tick(sess, dt)
	if sess.ended or not sess.started then return end
	sess.huT = (sess.huT or 0) + dt
	if sess.huT > 0.5 and sess.lastInfo then sess.huT = 0; pcall(headsUp, sess, sess.lastInfo) end
	local car = sess.car
	local chassis = car and car.Parent and car:FindFirstChild("Chassis")
	if not chassis then
		failTest(sess, "LeftCar")
		return
	end
	-- is the learner still in the driver's seat?
	local char = sess.player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or car.DriverSeat.Occupant ~= hum then
		sess.outT += dt
		if sess.outT > 1 then failTest(sess, "LeftCar") return end
	else
		sess.outT = 0
	end
	local cf = chassis.CFrame
	local vel = chassis.AssemblyLinearVelocity
	local look = flat(cf.LookVector)
	look = look.Magnitude > 0.1 and look.Unit or V(0, 0, -1)
	local info = {
		cf = cf, pos = cf.Position, look = look, vel = flat(vel), speed = flat(vel).Magnitude,
		fwd = vel:Dot(look), dt = dt,
		belt = car:GetAttribute("Seatbelt") == true, handbrake = car:GetAttribute("Handbrake") == true,
		engine = car:GetAttribute("EngineOn") == true,
	}
	sess.lastInfo = info
	-- signals used
	local ind = car:GetAttribute("Indicator")
	if ind == "Left" or ind == "Right" then sess.lastInd[ind] = now() end

	if sess.moving then
		collisionChecks(sess, info)
		if sess.ended then return end
		lineChecks(sess, info)
		if sess.ended then return end
		roadChecks(sess, info, dt)
		if sess.ended then return end
	end
	local step = sess.step
	if step and STEP[step.kind] then STEP[step.kind](sess, step, info) end
end

---------------------------------------------------------------- starting a test
local function startTest(player, id, practice)
	local lic = Licences.ById[id]
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false, "You need to be standing at the desk." end
	-- (round 49) every test uses the class's test car; manual gears are only the player's own setting
	local template = game.ServerStorage.TestCars:FindFirstChild("TestCar_" .. lic.class .. "_Automatic")
		or game.ServerStorage.TestCars:FindFirstChild("TestCar_" .. lic.class .. "_" .. lic.transmission)
	if not template then return false, "No test car for that licence yet." end
	local bay = pickZone(testBays())
	if not bay then return false, "All the test bays are busy - try again in a minute." end

	local car = template:Clone()
	car.Name = "TestCar_" .. player.Name
	car:SetAttribute("InTest", true)
	car:SetAttribute("TestPlayer", player.Name)
	placeCarAt(car, bay.CFrame)
	car:SetAttribute("HomeCFrame", car:GetPivot())
	car.Parent = testCarsFolder
	CollectionService:AddTag(car, "Car")

	local sess = {
		player = player, id = id, lic = lic, class = lic.class, car = car,
		points = 0, faults = {}, cooldowns = {}, flags = {}, lastInd = {},
		lineD = {}, lineMin = {}, overT = 0, boxT = 0, wrongT = 0, sideT = 0, stillT = 0, outT = 0,
		connections = {}, probes = {}, startTime = now(), stepIndex = 0,
		practice = practice == true,
	}
	sessions[player] = sess
	sess.steps = ROUTES[lic.class]()

	-- probes for collision checks
	-- (the car body is 6.4 wide and 13.7 long; the probes are a hair bigger)
	for i, size in { V(6.5, 4.2, 13.8), V(6.6, 1.5, 13.9) } do
		local p = Instance.new("Part")
		p.Name = "TestProbe" .. i
		p.Anchored = true; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.Transparency = 1
		p.Size = size
		p.CFrame = CFrame.new(0, -500, 0)
		p.Parent = workspace
		sess.probes[i] = p
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { car, char, Zones, workspace:FindFirstChild("Baseplate"), sess.probes[1], sess.probes[2] }
	sess.overlap = params

	-- examiner in the passenger seat
	local examiner, eh = makePerson("Examiner", Color3.fromRGB(60, 90, 160), Color3.fromRGB(35, 35, 45))
	if examiner then
		examiner:PivotTo(car.PassengerSeat.CFrame * CFrame.new(0, 3, 0))
		examiner.Parent = car
		task.defer(function()
			car.PassengerSeat:Sit(eh)
			local animator = eh:FindFirstChildOfClass("Animator") or Instance.new("Animator", eh)
			local anim = Instance.new("Animation")
			anim.AnimationId = SIT_ANIM
			local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
			if ok and track then track.Looped = true; track:Play() end
			-- (20 Nov: low sports test cars) keep the examiner's head under the roof
			task.wait(0.3)
			local head = examiner:FindFirstChild("Head")
			local weld = car:FindFirstChild("PassengerSeat") and car.PassengerSeat:FindFirstChild("SeatWeld")
			if head and weld and head:IsA("BasePart") then
				local rp = RaycastParams.new()
				rp.FilterType = Enum.RaycastFilterType.Include
				local list = {}
				for _, d in car:GetDescendants() do
					if d:IsA("BasePart") and not d:IsDescendantOf(examiner) and d.Name ~= "TestSign" then table.insert(list, d) end
				end
				rp.FilterDescendantsInstances = list
				local r = workspace:Raycast(head.Position + Vector3.new(0, 10, 0), Vector3.new(0, -10 - head.Size.Y / 2, 0), rp)
				if r then
					local top = head.Position.Y + head.Size.Y / 2
					local drop = top - (r.Position.Y - 0.35)
					if drop > 0 then weld.C0 = CFrame.new(0, -math.min(drop, 1.6), 0) * weld.C0 end -- (seat space: straight down)
				end
			end
		end)
	end

	-- events from the car
	table.insert(sess.connections, carSignals.Event:Connect(function(c, p, kind)
		if c ~= car or sess.ended then return end
		if kind == "Stall" and sess.moving then fault(sess, "Stall")
		elseif kind == "Jolt" then fault(sess, "Jolt")
		elseif kind == "Reset" then failTest(sess, "Reset") end
	end))

	-- sit the learner in the driver's seat
	task.wait(0.4)
	if hum.Sit then hum.Sit = false; task.wait(0.2) end
	char:PivotTo(car.DriverSeat.CFrame * CFrame.new(0, 3, 0))
	task.wait(0.1)
	car.DriverSeat:Sit(hum)
	task.wait(0.6)
	sess.started = true
	testEvent:FireClient(player, "Started", { title = lic.name .. (sess.practice and " (practice - no points)" or ""), limit = Tests.FAIL_LIMIT[lic.class] })
	startStep(sess, 1)
	return true
end

---------------------------------------------------------------- desk data / remote calls
local function deskData(player)
	local held = heldOf(player)
	local list = {}
	local tries = getAttempts(player)
	for _, l in Licences.List do
		if l.vehicle == "Car" and not l.alias then
			local n = tries[l.id] or 0
			local practised = getPractice(player) >= Tests.PRACTICE_NEEDED
			local reason
			if held[l.id] then reason = "Passed"
			elseif not Licences.CanTakeTest(held, l.id) then reason = "Pass a C" .. (l.tier - 1) .. " test first" end
			table.insert(list, {
				id = l.id, name = l.name, class = l.class, transmission = l.transmission, engine = l.engine,
				fee = Tests.fee(l.fee, n, practised), baseFee = l.fee, attempts = n, practised = practised,
				passed = held[l.id] == true, canTake = reason == nil, reason = reason,
				guideRead = guideRead[player] and guideRead[player][l.id] == true,
			})
		end
	end
	return {
		tests = list, feesActive = Tests.FEES_ACTIVE, practiceSeconds = math.floor(getPractice(player)),
		hardcoreUnlocked = player:GetAttribute("HardcoreUnlocked") == true, hardcore = player:GetAttribute("HardcoreClutch") == true,
		inTest = sessions[player] ~= nil,
	}
end

local function nearDesk(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local desk = office:FindFirstChild("ReceptionDesk")
	return root and desk and (root.Position - desk.Position).Magnitude < 30
end

local booking = {}
testFunction.OnServerInvoke = function(player, action, arg)
	if action == "Desk" then
		return deskData(player)
	elseif action == "ReadGuide" and typeof(arg) == "string" and Licences.ById[arg] then
		guideRead[player] = guideRead[player] or {}
		guideRead[player][arg] = true
		return deskData(player)
	elseif action == "Hardcore" then
		if player:GetAttribute("HardcoreUnlocked") == true then
			player:SetAttribute("HardcoreClutch", arg == true)
		end
		return deskData(player)
	elseif action == "Practice" and typeof(arg) == "string" then
		local lic = Licences.ById[arg]
		if not lic or lic.vehicle ~= "Car" then return { ok = false, message = "Unknown test." } end
		if sessions[player] or booking[player] then return { ok = false, message = "You're already doing a test." } end
		if not nearDesk(player) then return { ok = false, message = "Come to the reception desk." } end
		booking[player] = true
		local ok, a, b = pcall(startTest, player, arg, true)
		booking[player] = nil
		if not ok then
			warn("DrivingTestServer: ", a)
			local s2 = sessions[player]
			if s2 then task.spawn(cleanup, s2) end
			return { ok = false, message = "Something went wrong starting the practice." }
		end
		return { ok = a, message = b }
	elseif action == "Book" and typeof(arg) == "string" then
		local lic = Licences.ById[arg]
		if not lic or lic.vehicle ~= "Car" then return { ok = false, message = "Unknown test." } end
		if sessions[player] or booking[player] then return { ok = false, message = "You're already doing a test." } end
		if not nearDesk(player) then return { ok = false, message = "Come to the reception desk to book." } end
		local held = heldOf(player)
		if not Licences.CanTakeTest(held, arg) then return { ok = false, message = "You can't take that test yet." } end
		if not (guideRead[player] and guideRead[player][arg]) then return { ok = false, message = "Please read the test guide first." } end
		booking[player] = true
		local ok, a, b = pcall(startTest, player, arg)
		booking[player] = nil
		if not ok then
			warn("DrivingTestServer: ", a)
			local s = sessions[player]
			if s then task.spawn(cleanup, s) end
			return { ok = false, message = "Something went wrong starting the test." }
		end
		return { ok = a, message = b }
	elseif action == "CloseResult" then
		local s = sessions[player]
		if s and s.ended then task.spawn(cleanup, s) end
		return true
	end
	return nil
end

---------------------------------------------------------------- main loop
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then return end
	local step = acc
	acc = 0
	for player, sess in sessions do
		local ok, err = pcall(tick, sess, step)
		if not ok then warn("DrivingTestServer tick: ", err) end
		-- result sheet left open: tidy up after a while
		if sess.ended and sess.resultShownAt and now() - sess.resultShownAt > 60 then task.spawn(cleanup, sess) end
	end
end)

-- practice time in the circuit (for the cheaper retake)
task.spawn(function()
	while true do
		task.wait(1)
		for _, player in Players:GetPlayers() do
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local seat = hum and hum.SeatPart
			if seat and seat:IsA("VehicleSeat") and not sessions[player] then
				local p = seat.Position
				if p.X > -480 and p.X < 180 and p.Z > -1980 and p.Z < -1460 and seat.AssemblyLinearVelocity.Magnitude > 3 then
					player:SetAttribute("PracticeSeconds", getPractice(player) + 1)
				end
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	local s = sessions[player]
	if s then
		s.ended = true
		for _, c in s.connections do c:Disconnect() end
		for _, p in s.probes do p:Destroy() end
		if s.car then s.car:Destroy() end
		sessions[player] = nil
	end
	guideRead[player] = nil
end)

-- test cars: only the learner may drive them
local function guardSeat(car)
	local seat = car:WaitForChild("DriverSeat", 5)
	if not seat then return end
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local h = seat.Occupant
		local p = h and Players:GetPlayerFromCharacter(h.Parent)
		if p and car:GetAttribute("TestPlayer") ~= p.Name then
			local w = seat:FindFirstChild("SeatWeld")
			if w then w:Destroy() end
			h.Sit = false
			carEvent:FireClient(p, "Message", "That's a test car - only the learner can drive it.")
		end
	end)
end
testCarsFolder.ChildAdded:Connect(guardSeat)

---------------------------------------------------------------- admin hooks (used only by ServerScriptService.AdminServer)
local adminHook = game.ServerStorage:FindFirstChild("DrivingTestAdmin") or Instance.new("BindableFunction")
adminHook.Name = "DrivingTestAdmin"
adminHook.Parent = game.ServerStorage
adminHook.OnInvoke = function(action, player, id)
	if action == "Start" then
		-- start any test straight away (no prerequisite, no guide tick, from anywhere)
		if not Licences.ById[id] or Licences.ById[id].vehicle ~= "Car" then return false, "Unknown test" end
		if sessions[player] or booking[player] then return false, "Already in a test" end
		booking[player] = true
		local ok, a, b = pcall(startTest, player, id)
		booking[player] = nil
		if not ok then
			local s = sessions[player]
			if s then task.spawn(cleanup, s) end
			return false, tostring(a)
		end
		return a, b
	elseif action == "End" then
		local s = sessions[player]
		if not s then return false, "Not in a test" end
		s.ended = true
		task.spawn(cleanup, s)
		return true
	elseif action == "Grant" then
		if Licences.ById[id] then grant(player, id) return true end
		return false, "Unknown licence"
	elseif action == "GrantAll" then
		for _, l in Licences.List do if l.vehicle == "Car" then grant(player, l.id) end end
		return true
	elseif action == "Clear" then
		player:SetAttribute("Licences", "")
		player:SetAttribute("HardcoreUnlocked", false)
		player:SetAttribute("HardcoreClutch", false)
		return true
	end
	return false, "Unknown action"
end