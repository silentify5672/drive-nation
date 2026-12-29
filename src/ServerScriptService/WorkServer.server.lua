-- WorkServer: the other jobs (creator 2026-11-14: "A LOT of jobs ... a huge variety").
--   Uses the same screens as deliveries (DeliveryClient + ReplicatedStorage.DeliveryRemote):
--   stop your car in a job zone (Workspace.Jobs, attribute Depot) -> job board -> follow the gold light.
--   One job at a time: the player attribute OnJob is set by this script and by DeliveryServer.
--   Jobs here:
--     🚕 Taxi (rank on the High Street): 6 fares to pick from, each with its own passenger, place and price.
--        The further the ride, the more it pays; long rides need a higher licence. The passenger waits at the
--        kerb, sits in your car, and gets out at the end. On time + no crashes = a tip.
--   (more job kinds are added in the KINDS table below)
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Progression = require(game.ServerStorage:WaitForChild("Progression"))
local Route = require(ReplicatedStorage:WaitForChild("Traffic"):WaitForChild("RouteFinder"))
task.spawn(Route.buildGrid)
local remote = ReplicatedStorage:WaitForChild("DeliveryRemote")
local drivingEvent = game.ServerStorage:WaitForChild("DrivingEvent")
local jobEvent = game.ServerStorage:WaitForChild("JobEvent")

local V = Vector3.new
local function flat(v) return V(v.X, 0, v.Z) end
local ON_TIME_BONUS, LATE_FLOOR, CRASH_CUT, CRASH_FLOOR = 0.25, 0.6, 0.15, 0.4

local function licLevel(player)
	local best = 0
	for n in (player:GetAttribute("Licences") or ""):gmatch("C(%d)_") do best = math.max(best, tonumber(n)) end
	return best
end
local function money(n) local s = tostring(math.floor(n + 0.5)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "") return "$" .. s end
local function km(studs) return string.format("%.1f km", studs / 3600 * 1.0 + 0.05) end

-- road distance along the real roads (straight line x1.5 if no route)
local function roadDistance(a, b)
	local ok, pts = pcall(Route.find, a, nil, b)
	if ok and pts and #pts > 1 then
		local s = 0
		for i = 2, #pts do s += (pts[i] - pts[i - 1]).Magnitude end
		return s
	end
	return flat(b - a).Magnitude * 1.5
end

---------------------------------------------------------------- addresses (from DeliveryServer)
local town, mountain = {}, {}
task.spawn(function()
	local book = game.ServerStorage:WaitForChild("AddressBook", 120)
	if book then town, mountain = book:Invoke() end
	print("WorkServer: " .. #town .. " town + " .. #mountain .. " mountain addresses")
end)

---------------------------------------------------------------- zones
local zones = {} -- [depot] = part
local function inZone(z, pos)
	local l = z.CFrame:PointToObjectSpace(pos)
	return math.abs(l.X) <= z.Size.X / 2 and math.abs(l.Z) <= z.Size.Z / 2 and math.abs(l.Y) <= z.Size.Y / 2 + 2
end

---------------------------------------------------------------- people (passengers etc.)
-- light figures made of parts (no Humanoid), like the pedestrians
local SKIN = { Color3.fromRGB(255, 220, 190), Color3.fromRGB(234, 184, 146), Color3.fromRGB(198, 140, 100), Color3.fromRGB(141, 95, 64), Color3.fromRGB(96, 64, 44) }
local SHIRT = { Color3.fromRGB(200, 60, 60), Color3.fromRGB(60, 110, 200), Color3.fromRGB(70, 150, 90), Color3.fromRGB(230, 180, 60), Color3.fromRGB(120, 80, 160), Color3.fromRGB(240, 240, 240), Color3.fromRGB(40, 40, 46), Color3.fromRGB(230, 120, 160) }
local TROUSER = { Color3.fromRGB(40, 50, 80), Color3.fromRGB(50, 50, 55), Color3.fromRGB(120, 100, 80), Color3.fromRGB(70, 70, 90) }
local HAIR = { Color3.fromRGB(30, 22, 18), Color3.fromRGB(90, 60, 30), Color3.fromRGB(200, 160, 90), Color3.fromRGB(140, 60, 30), Color3.fromRGB(160, 160, 160) }
local function pick(t) return t[math.random(1, #t)] end

-- seated = true: hips at the origin, legs forward (-Z is forward)
local function makeFigure(cf, seated, label, waving)
	local m = Instance.new("Model")
	m.Name = "JobPerson"
	local skin, shirt, trousers, hair = pick(SKIN), pick(SHIRT), pick(TROUSER), pick(HAIR)
	local parts = {}
	local function P(name, size, rel, col, mat)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf * rel
		p.Color = col
		p.Material = mat or Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = m
		table.insert(parts, p)
		return p
	end
	local hip = seated and 0 or 2.0
	local torso = P("Torso", V(1.6, 1.8, 0.8), CFrame.new(0, hip + 0.95, 0), shirt)
	local head = P("Head", V(1.0, 1.0, 1.0), CFrame.new(0, hip + 2.4, 0), skin)
	P("Hair", V(1.05, 0.35, 1.05), CFrame.new(0, hip + 2.85, 0.05), hair)
	if seated then
		for _, sx in { -0.4, 0.4 } do
			P("Thigh", V(0.7, 0.6, 1.6), CFrame.new(sx, 0.2, -0.6), trousers)
			P("Shin", V(0.65, 1.4, 0.6), CFrame.new(sx, -0.4, -1.3), trousers)
		end
		for _, sx in { -1.0, 1.0 } do P("Arm", V(0.45, 1.5, 0.5), CFrame.new(sx, 0.9, -0.25) * CFrame.Angles(math.rad(25), 0, 0), skin) end
	else
		for _, sx in { -0.4, 0.4 } do P("Leg", V(0.7, 2.0, 0.7), CFrame.new(sx, 1.0, 0), trousers) end
		P("Arm", V(0.45, 1.7, 0.5), CFrame.new(-1.05, hip + 1.0, 0), skin)
		if waving then
			P("Arm", V(0.45, 1.7, 0.5), CFrame.new(1.15, hip + 2.4, 0) * CFrame.Angles(0, 0, math.rad(-20)), skin)
		else
			P("Arm", V(0.45, 1.7, 0.5), CFrame.new(1.05, hip + 1.0, 0), skin)
		end
	end
	m.PrimaryPart = torso
	if label then
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(150, 30)
		bb.StudsOffset = V(0, 2.2, 0)
		bb.MaxDistance = 140
		bb.LightInfluence = 0
		bb.Parent = head
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 0.25
		t.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
		t.TextColor3 = Color3.fromRGB(255, 210, 60)
		t.Font = Enum.Font.GothamBold
		t.TextScaled = true
		t.Text = label
		t.Parent = bb
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0.4, 0); c.Parent = t
	end
	return m, parts
end

-- the ground under a point: the first big flat surface (skips trees, people, small props)
-- maxY (optional): anything higher than this is a roof / porch / canopy, not the ground (3 Dec, creator: "the
-- leaflet jobs are on the roof")
local function groundY(p, maxY)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip = {}
	local from = V(p.X, p.Y + 30, p.Z)
	for _ = 1, 12 do
		params.FilterDescendantsInstances = skip
		local h = workspace:Raycast(from, V(0, -80, 0), params)
		if not h then return p.Y end
		local inst = h.Instance
		-- (with maxY: pavements and garden paths count too, they're narrower than 6)
		local minSize = maxY and 2 or 6
		local big = inst:IsA("Terrain") or (inst.Size.X >= minSize and inst.Size.Z >= minSize and h.Normal.Y > 0.9 and inst.CanCollide)
		if big and (not maxY or h.Position.Y <= maxY or inst:IsA("Terrain")) then return h.Position.Y end
		if inst:IsA("Terrain") then return p.Y end
		table.insert(skip, inst)
	end
	return p.Y
end

-- standing on the pavement next to a kerb point, facing the road
local function standAt(kerb, home, label, waving)
	local side = flat(home - kerb)
	side = side.Magnitude > 0.1 and side.Unit or V(1, 0, 0)
	local p = kerb + side * 8
	local y = groundY(p)
	local cf = CFrame.lookAt(V(p.X, y, p.Z), V(kerb.X, y, kerb.Z))
	local m = makeFigure(cf, false, label, waving)
	m.Parent = workspace
	return m
end

-- sit a figure in a free passenger seat of the car (welded, so it rides along)
local function seatIn(car, label)
	local seat
	for _, name in { "PassengerSeat", "RearSeatRight", "RearSeatLeft" } do
		local s = car:FindFirstChild(name)
		if s and s:IsA("Seat") and not s.Occupant and not s:FindFirstChild("JobPerson") then seat = s break end
	end
	if not seat then return nil end
	local cf = seat.CFrame * CFrame.new(0, seat.Size.Y / 2 + 0.3, 0.35)
	local m, parts = makeFigure(cf, true, nil, false)
	for _, p in parts do
		p.Anchored = false
		local w = Instance.new("WeldConstraint")
		w.Part0 = seat
		w.Part1 = p
		w.Parent = p
	end
	m.Parent = seat
	return m
end

-- walk off towards a point and vanish
local function walkAway(m, to, secs)
	if not m or not m.Parent then return end
	local pp = m.PrimaryPart
	local start = pp.CFrame
	local goal = V(to.X, start.Position.Y, to.Z)
	local cf = CFrame.lookAt(start.Position, goal)
	local offs = {}
	for _, p in m:GetChildren() do if p:IsA("BasePart") then offs[p] = start:ToObjectSpace(p.CFrame) end end
	task.spawn(function()
		local t0 = os.clock()
		while m.Parent and os.clock() - t0 < secs do
			local a = (os.clock() - t0) / secs
			local c = cf.Rotation + start.Position:Lerp(goal, a)
			for p, o in offs do if p.Parent then p.CFrame = c * o end end
			task.wait(0.05)
		end
		m:Destroy()
	end)
end

---------------------------------------------------------------- per player
local active = {} -- [player] = job
local offered = {} -- [player] = { depot, list = { [id] = offer } }

local function drivenCar(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if not (seat and seat:IsA("VehicleSeat") and seat.Name == "DriverSeat") then return nil end
	local car = seat.Parent
	if car and CollectionService:HasTag(car, "Car") and car.PrimaryPart then return car end
end

local function jobState(job)
	local s = job.stops[job.idx]
	return {
		id = job.id, name = job.name, icon = job.icon, idx = job.idx, total = #job.stops,
		target = s and s.pos, home = s and s.home, address = s and s.label,
		deadline = s and (s.est - (os.clock() - job.legStart)) or 0, est = s and s.est or 0,
		earned = job.earned, crashes = job.legCrashes, paused = job.leftAt ~= nil,
		stopIcon = s and s.icon, stopHint = s and s.hint, startText = job.startText, stopText = s and s.text,
	}
end

local function cleanup(job)
	for _, m in job.props or {} do if m and m.Parent then m:Destroy() end end
	job.props = {}
end

local function endJob(player, reason)
	player:SetAttribute("JobHoldLeft", nil)
	local job = active[player]
	if not job then return end
	active[player] = nil
	player:SetAttribute("OnJob", nil)
	cleanup(job)
	remote:FireClient(player, "Ended", { reason = reason, earned = job.earned, done = job.idx - 1, total = #job.stops })
end

---------------------------------------------------------------- job kinds
local KINDS = {}

-- 🚕 TAXI ----------------------------------------------------------------
local NAMES = { "Sam", "Priya", "Tom", "Aisha", "Leo", "Mia", "Raj", "Chloe", "Ben", "Wei", "Nora", "Jack", "Zara", "Omar", "Ella",
	"Finn", "Maya", "Kai", "Ruby", "Dev", "Grace", "Hugo", "Isla", "Max", "Lily", "Arjun", "Rosa", "Ivan", "Hana", "Theo" }
local FARE_TYPES = {
	-- min/max = straight-line distance of the ride; lic = licence class needed; rate = $ per stud of road
	-- 22 Nov 2026: fares x1.5 (creator said yes after the money check)
	{ label = "Short hop", min = 250, max = 800, lic = 0, rate = 0.09, base = 22.5, xp = 20 },
	{ label = "Short hop", min = 250, max = 800, lic = 0, rate = 0.09, base = 22.5, xp = 20 },
	{ label = "Across town", min = 800, max = 1600, lic = 1, rate = 0.105, base = 30, xp = 35 },
	{ label = "Across town", min = 1200, max = 99999, lic = 1, rate = 0.105, base = 30, xp = 40 },
	{ label = "To Ashfell", village = "Ashfell", lic = 2, rate = 0.1125, base = 60, xp = 70 },
	{ label = "Mountain ride", village = { Gorsedale = true, SummitFoot = true }, lic = 3, rate = 0.12, base = 90, xp = 130 },
}
local function farePeople(kind)
	return pick(NAMES)
end

KINDS.TaxiRank = {
	name = "Taxi Rank", icon = "🚕", sub = "Pick a fare. The further the ride, the more it pays.",
	makeOffers = function(player, zone)
		local rank = zone.Position
		local list, order = {}, {}
		local used = {}
		-- pickups near the rank (a short drive away)
		local near = {}
		for i, a in town do
			local d = flat(a.pos - rank).Magnitude
			if d > 70 and d < 480 then table.insert(near, i) end
		end
		if #near == 0 then return nil end
		for n, ft in FARE_TYPES do
			local pi = near[math.random(1, #near)]
			local pu = town[pi]
			local dest
			if ft.village then
				local c = {}
				for _, a in mountain do
					local ok = type(ft.village) == "table" and ft.village[a.village] or a.village == ft.village
					if ok then table.insert(c, a) end
				end
				dest = #c > 0 and c[math.random(1, #c)]
			else
				local c = {}
				for i, a in town do
					local d = flat(a.pos - pu.pos).Magnitude
					if i ~= pi and not used[i] and d >= ft.min and d <= ft.max then table.insert(c, i) end
				end
				if #c > 0 then local i = c[math.random(1, #c)]; used[i] = true; dest = town[i] end
			end
			if dest then
				local road = roadDistance(pu.pos, dest.pos)
				local pay = ft.base + road * ft.rate
				local who = farePeople()
				local id = "Fare" .. n
				list[id] = { kind = "TaxiRank", who = who, pickup = pu, dest = dest, road = road, pay = pay, lic = ft.lic, xp = ft.xp + road / 60,
					label = ft.label, mountain = ft.village ~= nil }
				table.insert(order, { id = id, name = who .. " → " .. (dest.name:match(",%s*([^,]+)$") and dest.name or dest.name),
					icon = "🚕", stops = 1, desc = ft.label .. " · " .. km(road) .. " · from " .. pu.name,
					pay = money(pay) .. "-" .. money(pay * (1 + ON_TIME_BONUS) * 1.15), need = ft.lic, locked = licLevel(player) < ft.lic })
			end
			if n % 2 == 0 then task.wait() end
		end
		return list, order
	end,
	start = function(player, job, o, car)
		local here = car.PrimaryPart.Position
		local toPick = roadDistance(here, o.pickup.pos)
		local speed = o.mountain and 17 or 15
		job.name = "Taxi: " .. o.who
		job.icon = "🚕"
		job.startText = "Pick up " .. o.who .. " at " .. o.pickup.name .. ". Follow the gold light, then stop by them."
		job.stops = {
			{ pos = o.pickup.pos, home = o.pickup.home, label = "Pick up " .. o.who .. " · " .. o.pickup.name, icon = "🙋",
				hint = "stop by " .. o.who, est = math.floor(toPick / 14 + 30), hold = 1.5, pickup = true },
			{ pos = o.dest.pos, home = o.dest.home, label = "Take " .. o.who .. " to " .. o.dest.name, icon = "🏁",
				hint = "drop off", est = math.floor(o.road / speed + 35), hold = 1.2, pay = o.pay, xp = o.xp, tip = true,
				text = o.who .. " got in. Take them to " .. o.dest.name .. "." },
		}
		-- the passenger waits at the kerb, waving
		local fig = standAt(o.pickup.pos, o.pickup.home, "🚕 " .. o.who, true)
		job.props = { fig }
		job.who = o.who
	end,
	arrive = function(player, job, s)
		if s.pickup then
			cleanup(job)
			local seated = seatIn(job.car)
			job.props = { seated }
			job.rider = true
		elseif s.pay then
			job.rider = nil
			cleanup(job)
			local fig = standAt(s.pos, s.home, nil, false)
			walkAway(fig, s.home, 4)
		end
	end,
	doneTitle = "✔ Fare paid!",
	nextText = "Head back to the taxi rank for another fare.",
}

-- helpers for jobs that go to places --------------------------------------
local function randomTown(minD, maxD, from, used)
	local c = {}
	for i, a in town do
		local d = flat(a.pos - from).Magnitude
		if d >= minD and d <= maxD and not (used and used[i]) then table.insert(c, i) end
	end
	if #c == 0 then return nil end
	local i = c[math.random(1, #c)]
	if used then used[i] = true end
	return town[i]
end
local function randomMountain(villages, kinds)
	local c = {}
	for _, a in mountain do
		if villages[a.village] and (not kinds or kinds[a.kind]) then table.insert(c, a) end
	end
	return #c > 0 and c[math.random(1, #c)] or nil
end

-- 🚚 EXPRESS COURIER (works yard behind the warehouses) ---------------------
-- Long, fast drops: tight timers, big pay. Further = more pay; mountain runs need C2+.
local COURIER = {
	{ label = "Town express", lic = 1, rate = 0.075, base = 30, xp = 40, drops = 1, town = { 900, 99999 } },
	{ label = "Two-drop express", lic = 1, rate = 0.075, base = 30, xp = 45, drops = 2, town = { 700, 99999 } },
	{ label = "Ashfell express", lic = 2, rate = 0.085, base = 60, xp = 80, drops = 1, villages = { Ashfell = true } },
	{ label = "Gorsedale haul", lic = 3, rate = 0.09, base = 120, xp = 140, drops = 1, villages = { Gorsedale = true, SummitFoot = true } },
	{ label = "Cliff rush", lic = 4, rate = 0.1, base = 200, xp = 220, drops = 1, villages = { Cliff = true } },
	{ label = "Mountain triple", lic = 4, rate = 0.1, base = 200, xp = 260, drops = 3, villages = { Gorsedale = true, SummitFoot = true, Cliff = true }, bonus = 300 },
	-- (28 Nov) Timberline Forest: very far, so big pay (seq = one village per drop, in order; road = about how far, for the job board)
	{ label = "Hollow Village express", lic = 3, rate = 0.02, base = 122, xp = 200, drops = 1, villages = { Hollow = true }, road = 11400 },
	{ label = "Highland haul", lic = 4, rate = 0.022, base = 186, xp = 260, drops = 1, villages = { Highland = true }, road = 14200 },
	{ label = "Forest grand tour", lic = 4, rate = 0.022, base = 50, xp = 360, drops = 3, seq = { { Lakeside = true }, { Logging = true }, { Highland = true } }, bonus = 60, road = 20400 },
}
KINDS.CourierHub = {
	name = "Express Courier", icon = "🚚", sub = "Fast drops on tight timers. Further and higher licence = more pay.",
	makeOffers = function(player, zone)
		local hub = zone.Position
		local list, order = {}, {}
		for n, c in COURIER do
			local drops, used = {}, {}
			for k = 1, c.drops do
				local a = c.town and randomTown(c.town[1], c.town[2], hub, used) or randomMountain(c.seq and c.seq[k] or c.villages)
				if a then table.insert(drops, a) end
			end
			if #drops > 0 then
				local legs, total, cur = {}, 0, hub
				for _, a in drops do local r = roadDistance(cur, a.pos); table.insert(legs, r); total += r; cur = a.pos end
				local pay = 0
				for _, r in legs do pay += c.base + r * c.rate end
				local id = "Courier" .. n
				list[id] = { kind = "CourierHub", drops = drops, legs = legs, rate = c.rate, base = c.base, lic = c.lic, xp = c.xp, bonus = c.bonus, label = c.label }
				local where = drops[1].name
				table.insert(order, { id = id, name = c.label, icon = "🚚", stops = #drops,
					desc = km(total) .. " · to " .. where .. (#drops > 1 and (" + " .. (#drops - 1) .. " more") or ""),
					pay = money(pay + (c.bonus or 0)) .. "-" .. money((pay * (1 + ON_TIME_BONUS)) + (c.bonus or 0)), need = c.lic, locked = licLevel(player) < c.lic })
			end
			task.wait()
		end
		return list, order
	end,
	start = function(player, job, o, car)
		job.name = o.label
		job.icon = "🚚"
		job.roundBonus = o.bonus
		job.startText = "Express parcel for " .. o.drops[1].name .. ". The timer is tight: use the fast roads!"
		job.stops = {}
		for i, a in o.drops do
			local r = o.legs[i]
			local fast = a.village ~= nil and 21 or 19
			table.insert(job.stops, { pos = a.pos, home = a.home, label = a.name, icon = "📦", hint = "stop here",
				est = math.floor(r / fast + 25), hold = 1, pay = o.base + r * o.rate, xp = o.xp / #o.drops + r / 80,
				text = i > 1 and ("Next: " .. a.name) or nil })
		end
	end,
	doneTitle = "✔ Express delivered!",
	nextText = "Back to the works yard for another express job.",
}

-- 🔧 BREAKDOWN RESCUE (works yard, orange bays) ------------------------------
-- A car has broken down somewhere: drive there, stop by it, and fix it (hold still for a few seconds).
local RESCUE = {
	{ label = "Flat battery", lic = 1, rate = 0.07, base = 45, xp = 40, town = { 200, 900 }, fix = 3 },
	{ label = "Flat tyre", lic = 1, rate = 0.07, base = 55, xp = 45, town = { 500, 1500 }, fix = 4 },
	{ label = "Won't start", lic = 2, rate = 0.075, base = 60, xp = 55, town = { 1000, 99999 }, fix = 5 },
	{ label = "Stuck in Ashfell", lic = 2, rate = 0.085, base = 90, xp = 90, villages = { Ashfell = true }, kinds = { home = true }, fix = 5 },
	{ label = "Mountain breakdown", lic = 3, rate = 0.09, base = 150, xp = 160, villages = { Gorsedale = true, SummitFoot = true }, fix = 6 },
}
local function brokenCar(stopPos, home)
	local pv = workspace.Town:FindFirstChild("ParkedVehicles")
	local pool = {}
	for _, m in (pv and pv:GetChildren() or {}) do if m:IsA("Model") and not m.Name:match("Bike") then table.insert(pool, m) end end
	if #pool == 0 then return nil end
	local src = pool[math.random(1, #pool)]
	local m = src:Clone()
	m.Name = "BrokenDownCar"
	for _, d in m:GetDescendants() do
		if d:IsA("Script") or d:IsA("LocalScript") then d:Destroy()
		elseif d:IsA("BasePart") then d.Anchored = true end
	end
	for _, t in game:GetService("CollectionService"):GetTags(m) do game:GetService("CollectionService"):RemoveTag(m, t) end
	local side = flat(home - stopPos)
	side = side.Magnitude > 0.1 and side.Unit or V(1, 0, 0)
	local along = V(-side.Z, 0, side.X)
	local cf, size = m:GetBoundingBox()
	local p = stopPos + side * 4 + along * 9
	local y = groundY(p)
	-- long side along the road
	local target = CFrame.lookAt(V(p.X, y + size.Y / 2, p.Z), V(p.X, y + size.Y / 2, p.Z) + along)
	if size.X > size.Z then target *= CFrame.Angles(0, math.rad(90), 0) end
	m:PivotTo(target * cf:ToObjectSpace(m:GetPivot()))
	-- hazard lights + warning triangle
	local haz = {}
	for _, s in { -1, 1 } do
		local l = Instance.new("Part")
		l.Name = "Hazard"
		l.Size = V(0.6, 0.4, 0.4)
		l.Material = Enum.Material.Neon
		l.Color = Color3.fromRGB(255, 160, 20)
		l.Anchored = true
		l.CanCollide = false
		l.CFrame = CFrame.new(V(p.X, y + size.Y * 0.75, p.Z) + along * (math.max(size.X, size.Z) / 2 + 0.3) * s)
		l.Parent = m
		table.insert(haz, l)
	end
	local tri = Instance.new("WedgePart")
	tri.Name = "WarningTriangle"
	tri.Size = V(0.2, 1.4, 1.6)
	tri.Color = Color3.fromRGB(220, 40, 30)
	tri.Anchored = true
	tri.CanCollide = false
	tri.CFrame = CFrame.lookAt(V(p.X, y + 0.7, p.Z) - along * 12, V(p.X, y + 0.7, p.Z) - along * 13)
	tri.Parent = m
	m.Parent = workspace
	task.spawn(function()
		local on = true
		while m.Parent do
			on = not on
			for _, l in haz do l.Transparency = on and 0 or 0.85 end
			task.wait(0.5)
		end
	end)
	return m
end
KINDS.RescueBase = {
	name = "Breakdown Rescue", icon = "🔧", sub = "Drive to the broken-down car and fix it. Further away = more pay.",
	makeOffers = function(player, zone)
		local base = zone.Position
		local list, order = {}, {}
		for n, c in RESCUE do
			local a = c.town and randomTown(c.town[1], c.town[2], base) or randomMountain(c.villages, c.kinds)
			if a then
				local r = roadDistance(base, a.pos)
				local pay = c.base + r * c.rate
				local who = pick(NAMES)
				local id = "Rescue" .. n
				list[id] = { kind = "RescueBase", a = a, road = r, pay = pay, lic = c.lic, xp = c.xp + r / 70, fix = c.fix, label = c.label, who = who }
				table.insert(order, { id = id, name = c.label .. " · " .. who, icon = "🔧", stops = 1,
					desc = km(r) .. " away · " .. a.name, pay = money(pay) .. "-" .. money(pay * (1 + ON_TIME_BONUS)), need = c.lic, locked = licLevel(player) < c.lic })
			end
			task.wait()
		end
		return list, order
	end,
	start = function(player, job, o, car)
		job.name = "Rescue: " .. o.label
		job.icon = "🔧"
		job.startText = o.who .. "'s car has broken down near " .. o.a.name .. ". Get there, stop by it and hold still to fix it."
		local speed = o.a.village and 17 or 15
		job.stops = { { pos = o.a.pos, home = o.a.home, label = o.label .. " · " .. o.a.name, icon = "🔧", hint = "stop and hold " .. o.fix .. " s",
			est = math.floor(o.road / speed + 35), hold = o.fix, pay = o.pay, xp = o.xp } }
		local m = brokenCar(o.a.pos, o.a.home)
		local fig = standAt(o.a.pos, o.a.home, "🔧 " .. o.who, true)
		job.props = { m, fig }
	end,
	arrive = function(player, job, s)
		-- fixed: hazards off, the owner walks off happy, the car is gone a bit later
		local m, fig = job.props[1], job.props[2]
		if m then for _, d in m:GetDescendants() do if d.Name == "Hazard" or d.Name == "WarningTriangle" then d:Destroy() end end end
		if fig then walkAway(fig, s.home, 4) end
	end,
	doneTitle = "✔ Car fixed!",
	nextText = "Back to the works yard for another call-out.",
}

-- 🌲 FOREST + RACEWAY JOBS (28 Nov, creator approved claude/forest-jobs-plan.md) -------------------------
-- Two new job bays: Ranger Station Post (ranger car park, forest) and Raceway Paddock (in front of Race Control).
-- Each job is a list of steps:
--   pool = { Village = true }  a drop spot from ServerStorage.ForestAddresses (name = only spots whose name has this text)
--   town = true                a house in town          at = "Scrapyard" / "Parcels" / "Supermarket"  a fixed place
--   pickup = true              collect something first: no pay there, the next drop pays for the whole drive
--   order = "lap"              (marshal run) the posts in lap order, starting after the pit exit
-- Pay at a drop = base + road studs driven since the last paid stop x rate (x5 like all pay), +25% if on time.
-- road = about how far the whole job drives (only for the job board's minimum pay).
local FOREST_JOBS = {
	RangerPost = {
		{ label = "Campsite supplies", icon = "🏕️", lic = 0, base = 14, rate = 0.013, xp = 30, road = 2030, steps = { { pool = { GateCamp = true } } } },
		{ label = "Lakeside parcel", icon = "📦", lic = 1, base = 29, rate = 0.016, xp = 60, road = 3800, steps = { { pool = { Lakeside = true } } } },
		{ label = "Lakeside round", icon = "📮", lic = 1, base = 14, rate = 0.016, xp = 80, road = 4400, bonus = 15,
			steps = { { pool = { Lakeside = true } }, { pool = { Lakeside = true } }, { pool = { Lakeside = true } } } },
		{ label = "Mill and picnic run", icon = "🧺", lic = 1, base = 17, rate = 0.016, xp = 90, road = 6700, steps = { { pool = { Mill = true } }, { pool = { Picnic = true } } } },
		{ label = "Logging camp run", icon = "🪵", lic = 2, base = 27, rate = 0.018, xp = 110, road = 5350, steps = { { pool = { Logging = true } }, { pool = { Logging = true } } } },
		{ label = "Hollow Village drop", icon = "🏚️", lic = 2, base = 60, rate = 0.018, xp = 130, road = 6500, steps = { { pool = { Hollow = true }, name = "Church" } } },
		{ label = "Mine and quarry haul", icon = "⛏️", lic = 3, base = 54, rate = 0.02, xp = 170, road = 8800, steps = { { pool = { Mine = true } }, { pool = { Quarry = true } } } },
		{ label = "Highland express", icon = "⛺", lic = 4, base = 113, rate = 0.022, xp = 220, road = 9550, tip = true, fast = true, steps = { { pool = { Highland = true } } } },
		{ label = "Town post", icon = "✉️", lic = 1, base = 24, rate = 0.016, xp = 70, road = 5500, steps = { { town = true } } },
		{ label = "Lakeside crafts", icon = "🎨", lic = 2, base = 54, rate = 0.018, xp = 160, road = 13450,
			steps = { { pool = { Lakeside = true }, name = "General Store", pickup = true, what = "crafts" }, { town = true } } },
		{ label = "Ore samples", icon = "🪨", lic = 3, base = 120, rate = 0.02, xp = 260, road = 22600,
			steps = { { pool = { Mine = true }, name = "Ore Bin", pickup = true, what = "ore samples" }, { at = "Scrapyard" } } },
	},
	RacewayPaddock = {
		{ label = "Pit parts run", icon = "🔩", lic = 0, base = 3, rate = 0.01, xp = 25, road = 1000,
			steps = { { pool = { RacewayGarage = true } }, { pool = { RacewayGarage = true } }, { pool = { RacewayGarage = true } } } },
		{ label = "Marshal flag run", icon = "🚩", lic = 1, base = 4, rate = 0.008, xp = 60, road = 5000, order = "lap",
			steps = { { pool = { RacewayMarshal = true } }, { pool = { RacewayMarshal = true } }, { pool = { RacewayMarshal = true } }, { pool = { RacewayMarshal = true } } } },
		{ label = "Rustvale spares", icon = "⚙️", lic = 1, base = 14, rate = 0.006, xp = 70, road = 8900,
			steps = { { at = "Scrapyard", pickup = true, what = "spare parts" }, { pool = { RacewayGarage = true } } } },
		{ label = "Tyre run", icon = "🛞", lic = 1, base = 46, rate = 0.0094, xp = 80, road = 8550,
			steps = { { at = "Parcels", pickup = true, what = "tyres" }, { pool = { RacewayGarage = true } } } },
		{ label = "Race day catering", icon = "🍱", lic = 2, base = 37, rate = 0.0097, xp = 110, road = 11900, tip = true,
			steps = { { at = "Supermarket", pickup = true, what = "food" }, { pool = { RacewayTruck = true } } } },
	},
}
local LAP, PIT_OUT = 6763, 1300 -- raceway lap length and where the pit lane comes out (studs round the lap)
local FIXED_NAMES = { Parcels = "Parcel Depot", Supermarket = "Click & Collect" }
local function fixedPlace(at)
	if at == "Scrapyard" then
		for _, a in mountain do if a.village == "Scrapyard" then return a end end
		return nil
	end
	local jobs = workspace:FindFirstChild("Jobs")
	for _, z in jobs and jobs:GetChildren() or {} do
		if z:IsA("BasePart") and z:GetAttribute("Depot") == at then
			local p = Vector3.new(z.Position.X, z.Position.Y - z.Size.Y / 2 + 1, z.Position.Z)
			return { pos = p, home = p, name = FIXED_NAMES[at] or at }
		end
	end
end
local function pickPlace(step, from, used)
	if step.at then return fixedPlace(step.at) end
	if step.town then
		for _ = 1, 20 do
			local a = randomTown(300, 99999, from)
			if a and not used[a] then return a end
		end
		return nil
	end
	local c = {}
	for _, a in mountain do
		if step.pool[a.village] and not used[a] and (not step.name or a.name:find(step.name, 1, true)) then table.insert(c, a) end
	end
	return #c > 0 and c[math.random(1, #c)] or nil
end
local function forestKind(depot, name, icon, sub, doneTitle, nextText)
	KINDS[depot] = {
		name = name, icon = icon, sub = sub, doneTitle = doneTitle, nextText = nextText,
		makeOffers = function(player, zone)
			local base = zone.Position
			local list, order = {}, {}
			for n, j in FOREST_JOBS[depot] do
				local picks, used = {}, {}
				for _, st in j.steps do
					local a = pickPlace(st, base, used)
					if not a then picks = nil break end
					used[a] = true
					table.insert(picks, { a = a, step = st })
				end
				if picks and j.order == "lap" then
					table.sort(picks, function(x, y) return ((x.a.s or 0) - PIT_OUT) % LAP < ((y.a.s or 0) - PIT_OUT) % LAP end)
				end
				if picks then
					local legs, pays, cur, acc, total, sum = {}, {}, base, 0, 0, 0
					for k, pk in picks do
						local r = roadDistance(cur, pk.a.pos)
						legs[k] = r
						total += r
						acc += r
						cur = pk.a.pos
						if not pk.step.pickup then
							pays[k] = j.base + acc * j.rate
							sum += pays[k]
							acc = 0
						end
					end
					local drops = 0
					for _, pk in picks do if not pk.step.pickup then drops += 1 end end
					local id = depot .. n
					list[id] = { kind = depot, def = j, picks = picks, legs = legs, pays = pays, lic = j.lic, drops = drops }
					local first = picks[1].a.name
					local desc = km(total) .. " · " .. (picks[1].step.pickup and ("pick up at " .. first) or ("to " .. first))
					if #picks > 1 then desc ..= " + " .. (#picks - 1) .. " more" end
					local bonus = j.bonus or 0
					table.insert(order, { id = id, name = j.label, icon = j.icon, stops = drops, desc = desc,
						pay = money(sum + bonus) .. "-" .. money(sum * (1 + ON_TIME_BONUS) + bonus), need = j.lic, locked = licLevel(player) < j.lic })
				end
				task.wait()
			end
			return list, order
		end,
		start = function(player, job, o, car)
			local j = o.def
			job.name = j.label
			job.icon = j.icon
			job.roundBonus = j.bonus
			local p1 = o.picks[1]
			job.startText = p1.step.pickup and ("Pick up the " .. (p1.step.what or "load") .. " at " .. p1.a.name .. ". Follow the gold light.")
				or ((o.drops > 1 and (o.drops .. " drops. First: ") or "Take it to ") .. p1.a.name .. ". Follow the gold light.")
			job.stops = {}
			local carrying
			for k, pk in o.picks do
				local r = o.legs[k]
				local forest = pk.a.village ~= nil
				local speed = (j.fast and 20) or (forest and 17) or 15
				local est = math.floor(r / speed + 30)
				if pk.step.pickup then
					carrying = pk.step.what or "load"
					table.insert(job.stops, { pos = pk.a.pos, home = pk.a.home, label = "Pick up " .. carrying .. " · " .. pk.a.name, icon = "📦",
						hint = "stop to load up", est = est, hold = 2, pickup = true })
				else
					local text
					if carrying then text = "Loaded! Take the " .. carrying .. " to " .. pk.a.name .. "." carrying = nil
					elseif k > 1 then text = "Next: " .. pk.a.name end
					table.insert(job.stops, { pos = pk.a.pos, home = pk.a.home, label = pk.a.name, icon = j.icon, hint = "stop here",
						est = est, hold = 1, pay = o.pays[k], xp = j.xp / o.drops + r / 80, tip = j.tip, text = text })
				end
			end
		end,
	}
end
forestKind("RangerPost", "Ranger Station Post", "📮", "Forest deliveries. The further the village, the more it pays.", "✔ Delivered!", "Head back to the Ranger Station for another job.")
forestKind("RacewayPaddock", "Raceway Paddock", "🏁", "Pit, marshal and race-day runs round the raceway.", "✔ Job done!", "Back to the paddock for another job.")

---------------------------------------------------------------- start / finish
local function startJob(player, id)
	if active[player] or player:GetAttribute("OnJob") then return end
	local off = offered[player]
	local o = off and off.list and off.list[id]
	if not o then return end
	if licLevel(player) < (o.lic or 0) then
		remote:FireClient(player, "Message", "You need a C" .. o.lic .. " licence for that. Pass the C" .. o.lic .. " test at the driving centre!")
		return
	end
	local car = drivenCar(player)
	if not car or car:GetAttribute("InTest") then return end
	local kind = KINDS[o.kind]
	local job = { id = id, kind = kind, idx = 1, legStart = os.clock(), legCrashes = 0, earned = 0, car = car, props = {}, legFrom = car.PrimaryPart and car.PrimaryPart.Position }
	kind.start(player, job, o, car)
	active[player] = job
	player:SetAttribute("OnJob", o.kind)
	offered[player] = nil
	remote:FireClient(player, "Job", jobState(job))
	jobEvent:Fire(player, "Started", o.kind)
end

local function arrive(player, job)
	local s = job.stops[job.idx]
	local took = os.clock() - job.legStart
	if job.kind.arrive then job.kind.arrive(player, job, s) end
	local last = job.idx == #job.stops
	-- (27 Nov) faster than any car could really get there (straight line from the last stop): a teleport, no pay
	local legDist = (job.legFrom and s.pos) and Vector3.new(s.pos.X - job.legFrom.X, 0, s.pos.Z - job.legFrom.Z).Magnitude or 0
	if s.pay and took < legDist / 330 then
		remote:FireClient(player, "Message", "That one didn't count.")
		s = { pay = nil }
	end
	if s.pay then
		local onTime = took <= s.est
		local timeFactor = onTime and (1 + ON_TIME_BONUS) or math.max(LATE_FLOOR, 1 - (took - s.est) / s.est)
		local crashFactor = math.max(CRASH_FLOOR, 1 - CRASH_CUT * job.legCrashes)
		local tip = (s.tip and onTime and job.legCrashes == 0) and math.floor(s.pay * (0.08 + math.random() * 0.1)) or 0
		local cash = s.pay * timeFactor * crashFactor + tip
		local xp = (s.xp or 30) + (onTime and 10 or 0)
		if last and job.roundBonus then cash += job.roundBonus; xp += 20 end
		local gotCash, gotXp = Progression.reward(player, { cash = cash, xp = xp, streak = true, reason = job.kind.name, quiet = true })
		job.earned += gotCash
		remote:FireClient(player, "Delivered", {
			address = s.label, cash = gotCash, xp = gotXp, onTime = onTime, took = math.floor(took), est = s.est,
			tip = tip, crashes = job.legCrashes, mult = Progression.streakMultiplier(player), last = last,
			bonus = last and job.roundBonus or nil, title = job.kind.doneTitle,
		})
		jobEvent:Fire(player, "Delivered", job.kind.name, { onTime = onTime, crashes = job.legCrashes })
	end
	if last then
		jobEvent:Fire(player, "Finished", job.kind.name, { earned = job.earned })
		active[player] = nil
		player:SetAttribute("OnJob", nil)
		task.delay(6, function() cleanup(job) end)
		remote:FireClient(player, "Ended", { reason = "Done", earned = job.earned, done = #job.stops, total = #job.stops, nextText = job.kind.nextText })
	else
		job.legFrom = job.stops[job.idx].pos
		job.idx += 1
		job.legStart = os.clock()
		job.legCrashes = 0
		remote:FireClient(player, "Job", jobState(job))
	end
end

drivingEvent.Event:Connect(function(player, kind)
	local job = active[player]
	if job and (kind == "Crash" or kind == "Pedestrian") then
		job.legCrashes += 1
		remote:FireClient(player, "Job", jobState(job))
		remote:FireClient(player, "Message", "Careful! Crashes cut the pay for this job.")
	end
end)

remote.OnServerEvent:Connect(function(player, action, arg)
	if action == "Start" and typeof(arg) == "string" then
		startJob(player, arg)
	elseif action == "Cancel" then
		endJob(player, "Cancelled")
	elseif action == "Dismiss" then
		if offered[player] then offered[player].dismissed = true end
	end
end)

---------------------------------------------------------------- main loop
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.2 then return end
	local step = acc
	acc = 0
	for _, player in Players:GetPlayers() do
		local car = drivenCar(player)
		local job = active[player]
		if job then
			-- (20 Nov, creator) only the X button ends a job. Reset your car or switch cars: the job carries on
			-- in whatever car you drive now (not a driving-test car); a taxi passenger gets back in with you.
			if car and car ~= job.car and not car:GetAttribute("InTest") then
				job.car = car
				if job.rider then
					for _, m in job.props or {} do if m and m.Parent then m:Destroy() end end
					local seated = seatIn(car)
					job.props = { seated }
				end
			end
			if car ~= job.car or not job.car.Parent then
				if not job.leftAt then
					job.leftAt = os.clock()
					remote:FireClient(player, "Message", "Job paused. Get in a car to carry on.")
					remote:FireClient(player, "Job", jobState(job))
				end
				continue
			end
			if job.leftAt then
				job.legStart += os.clock() - job.leftAt
				job.leftAt = nil
				remote:FireClient(player, "Job", jobState(job))
			end
			if car:GetAttribute("InTest") then endJob(player, "Driving test") continue end
			local s = job.stops[job.idx]
			local pos = car.PrimaryPart.Position
			local speed = flat(car.PrimaryPart.AssemblyLinearVelocity).Magnitude
			-- (20 Nov) same easier "stopped at the circle" check as deliveries
			local stopped = speed < 4.5 or car:GetAttribute("Handbrake") == true
			-- (20 Nov, creator's friend: sat by the broken-down car on a hill and it never finished) the broken car stands
			-- a few studs off the stop, so the circle is bigger here; a little roll on a slope no longer starts the count
			-- again (it just pauses), and the job bar shows the countdown ("Fixing... 3 s")
			local r = (s.hold or 1) > 2 and 18 or 14
			local need = math.min(s.hold or 1, 4)
			if flat(pos - s.pos).Magnitude < r and math.abs(pos.Y - s.pos.Y) < 14 and stopped then
				job.holdT = (job.holdT or 0) + step
				if need > 1.6 then player:SetAttribute("JobHoldLeft", math.max(1, math.ceil(need - job.holdT))) end
				if job.holdT >= need then job.holdT = 0; player:SetAttribute("JobHoldLeft", nil); arrive(player, job) end
			else
				job.holdT = math.max(0, (job.holdT or 0) - step * 0.5)
				if job.holdT == 0 then player:SetAttribute("JobHoldLeft", nil) end
			end
		elseif car and not car:GetAttribute("InTest") and not player:GetAttribute("OnJob") then
			local pos = car.PrimaryPart.Position
			local speed = flat(car.PrimaryPart.AssemblyLinearVelocity).Magnitude
			local here
			for depot, z in zones do if inZone(z, pos) then here = depot end end
			local off = offered[player]
			if here and speed < 3 then
				if not off or off.depot ~= here then
					offered[player] = { depot = here, busy = true }
					local kind = KINDS[here]
					task.spawn(function()
						local ok, list, order = pcall(kind.makeOffers, player, zones[here])
						local o2 = offered[player]
						if not (o2 and o2.depot == here) then return end
						if not ok then warn("WorkServer offers: " .. tostring(list)) return end
						if not list then return end
						o2.list = list
						o2.busy = false
						remote:FireClient(player, "Offer", { depot = here, name = kind.name, icon = kind.icon, jobs = order,
							streak = Progression.streakMultiplier(player), sub = kind.sub })
					end)
				end
			elseif off and not here then
				offered[player] = nil
				remote:FireClient(player, "OfferGone")
			end
		elseif offered[player] then
			offered[player] = nil
			remote:FireClient(player, "OfferGone")
		end
	end
end)

---------------------------------------------------------------- on-foot jobs (no licence, no car)
-- 🗑️ Litter picking: a council notice board (ProximityPrompt). Litter appears round the area; walk over
-- each bit to pick it up before the time runs out. Pay per bit + a bonus for all of them.
local FOOT = {
	{ key = "Litter", name = "Litter picking", icon = "🗑️", item = "litter", count = 8, radius = 70, time = 150, each = 9, bonus = 25, xp = 6,
		at = V(121, 0, -242), title = "COUNCIL JOBS", text = "Litter picking" },
	{ key = "Leaflets", name = "Leaflet drop", icon = "📄", item = "door", count = 6, radius = 140, time = 180, each = 12, bonus = 30, xp = 8,
		at = V(139, 0, -242), title = "LEAFLET JOBS", text = "Leaflet drop" },
}
-- round 50: all pay x5 (see CarSystem.Economy)
do
	local E = require(game.ReplicatedStorage.CarSystem.Economy)
	E.scaleJobs(FARE_TYPES, { "base", "rate" })
	E.scaleJobs(COURIER, { "base", "rate", "bonus" })
	E.scaleJobs(RESCUE, { "base", "rate" })
	E.scaleJobs(FOOT, { "each", "bonus" })
	E.scaleJobs(FOREST_JOBS.RangerPost, { "base", "rate", "bonus" })
	E.scaleJobs(FOREST_JOBS.RacewayPaddock, { "base", "rate", "bonus" })
end
local footJobs = {} -- [player] = { def, items = { part }, got, t0 }
local function litterBit(pos)
	local p = Instance.new("Part")
	p.Name = "Litter"
	local kinds = {
		{ V(0.8, 1.2, 0.8), Color3.fromRGB(200, 40, 40), Enum.Material.Metal },   -- can
		{ V(1.4, 0.3, 1.0), Color3.fromRGB(240, 240, 230), Enum.Material.Fabric }, -- paper
		{ V(1.2, 0.8, 1.0), Color3.fromRGB(90, 140, 220), Enum.Material.Plastic }, -- bottle / bag
	}
	local k = kinds[math.random(1, #kinds)]
	p.Size = k[1]
	p.Color = k[2]
	p.Material = k[3]
	p.Anchored = true
	p.CanCollide = false
	p.CFrame = CFrame.new(pos + V(0, k[1].Y / 2, 0)) * CFrame.Angles(0, math.random() * 6.28, 0)
	p.Parent = workspace
	return p
end
local function footState(player, fj)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local best, bd
	for _, it in fj.items do
		if it.Parent then
			local d = root and (it.Position - root.Position).Magnitude or 0
			if not bd or d < bd then best, bd = it, d end
		end
	end
	local left = fj.def.time - (os.clock() - fj.t0)
	return {
		id = fj.def.key, name = fj.def.name, icon = fj.def.icon, idx = fj.got + 1, total = fj.def.count,
		target = best and best.Position, home = best and best.Position,
		address = fj.def.name .. ": " .. fj.got .. "/" .. fj.def.count, deadline = left, est = fj.def.time,
		earned = 0, crashes = 0, paused = false, stopIcon = fj.def.icon,
		stopHint = fj.def.item == "door" and "walk to the door" or "walk over it",
		startText = fj.def.item == "door" and "Walk to each glowing front door to post a leaflet." or "Walk over each bit of litter to pick it up. Follow the gold light!",
	}
end
local function endFoot(player, reason)
	local fj = footJobs[player]
	if not fj then return end
	footJobs[player] = nil
	player:SetAttribute("OnJob", nil)
	for _, it in fj.items do if it.Parent then it:Destroy() end end
	local cash, xp = 0, 0
	if fj.got > 0 then
		local all = fj.got >= fj.def.count
		cash, xp = Progression.reward(player, { friends = true, cash = fj.got * fj.def.each + (all and fj.def.bonus or 0), xp = fj.got * fj.def.xp + (all and 15 or 0),
			streak = false, reason = fj.def.name, quiet = true })
	end
	if reason == "Done" then
		remote:FireClient(player, "Delivered", { address = fj.def.name, cash = cash, xp = xp, onTime = true, took = math.floor(os.clock() - fj.t0), est = fj.def.time,
			tip = 0, crashes = 0, mult = 1, last = true, title = "✔ All done!", lines = { fj.got .. " of " .. fj.def.count .. " + bonus " .. money(fj.def.bonus) } })
	end
	remote:FireClient(player, "Ended", { reason = reason, earned = cash, done = fj.got, total = fj.def.count, nextText = "The notice board has more work." })
end
local function startFoot(player, def)
	if player:GetAttribute("OnJob") or active[player] or footJobs[player] then
		remote:FireClient(player, "Message", "Finish your other job first.")
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.SeatPart then return end
	local items = {}
	if def.item == "door" then
		-- glowing front doors of nearby homes
		local c = {}
		for _, a in town do if flat(a.home - def.at).Magnitude < def.radius + 60 then table.insert(c, a) end end
		for _ = 1, math.min(def.count, #c) do
			local i = math.random(1, #c)
			local a = table.remove(c, i)
			-- a glowing spot on the path, between the kerb and the house
			-- (3 Dec) walk from the kerb towards the house and stop just in front of the first wall / gate / hedge,
			-- so the spot is outside at the doorstep (before, houses close to the street got it inside, on the roof)
			local dir = flat(a.home - a.pos)
			local want = math.min(14, dir.Magnitude * 0.6)
			dir = dir.Magnitude > 0.1 and dir.Unit or V(1, 0, 0)
			local wallRp = RaycastParams.new()
			wallRp.FilterType = Enum.RaycastFilterType.Exclude
			local skipList = {}
			for _, pl in Players:GetPlayers() do if pl.Character then table.insert(skipList, pl.Character) end end
			wallRp.FilterDescendantsInstances = skipList
			local wall = workspace:Raycast(a.pos + V(0, 3, 0), dir * want, wallRp)
			local dist = want
			if wall then dist = math.max(2, (flat(wall.Position - a.pos)).Magnitude - 2) end
			local p = a.pos + dir * dist
			local y = groundY(p, a.pos.Y + 5) -- (at street level, never on a porch roof)
			-- (a thin grass strip by the wall is lower than the pavement and hid the spot: use the higher of the two)
			y = math.max(y, groundY(a.pos + dir * math.max(1, dist - 2.5), a.pos.Y + 5))
			local s = Instance.new("Part")
			s.Name = "LeafletSpot"
			s.Shape = Enum.PartType.Cylinder
			s.Size = V(0.2, 4, 4) -- (was 5: a little smaller so it fits on the pavement by the door)
			s.CFrame = CFrame.new(p.X, y + 0.1, p.Z) * CFrame.Angles(0, 0, math.rad(90))
			s.Material = Enum.Material.Neon
			s.Color = Color3.fromRGB(255, 220, 80)
			s.Transparency = 0.4
			s.Anchored = true
			s.CanCollide = false
			s.Parent = workspace
			table.insert(items, s)
		end
	else
		local tries = 0
		while #items < def.count and tries < 200 do
			tries += 1
			local a = math.random() * 6.283
			local r = 10 + math.random() * def.radius
			local p = def.at + V(math.cos(a) * r, 0, math.sin(a) * r)
			local h = workspace:Raycast(V(p.X, 60, p.Z), V(0, -80, 0))
			if h and h.Position.Y < 3 and h.Normal.Y > 0.9 and h.Material ~= Enum.Material.Water then
				table.insert(items, litterBit(h.Position))
			end
		end
	end
	if #items == 0 then return end
	local fj = { def = def, items = items, got = 0, t0 = os.clock() }
	fj.def = table.clone(def)
	fj.def.count = #items
	footJobs[player] = fj
	player:SetAttribute("OnJob", def.key)
	remote:FireClient(player, "Job", footState(player, fj))
end
-- the notice boards
task.spawn(function()
	local folder = workspace:FindFirstChild("FootJobs") or Instance.new("Folder")
	folder.Name = "FootJobs"
	folder:ClearAllChildren()
	folder.Parent = workspace
	for _, def in FOOT do
		local y = groundY(def.at)
		local m = Instance.new("Model")
		m.Name = def.key .. "Board"
		local function P(name, size, cf, col, mat)
			local p = Instance.new("Part")
			p.Name = name; p.Size = size; p.CFrame = cf; p.Color = col; p.Material = mat; p.Anchored = true
			p.Parent = m
			return p
		end
		local base = CFrame.new(def.at.X, y, def.at.Z)
		P("Leg", V(0.4, 6, 0.4), base * CFrame.new(-2.2, 3, 0), Color3.fromRGB(70, 50, 35), Enum.Material.Wood)
		P("Leg", V(0.4, 6, 0.4), base * CFrame.new(2.2, 3, 0), Color3.fromRGB(70, 50, 35), Enum.Material.Wood)
		local b = P("Board", V(5, 3, 0.3), base * CFrame.new(0, 4.6, 0), Color3.fromRGB(30, 80, 50), Enum.Material.WoodPlanks)
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local g = Instance.new("SurfaceGui"); g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 40; g.Parent = b
			local t = Instance.new("TextLabel"); t.BackgroundTransparency = 1; t.Size = UDim2.fromScale(1, 1); t.TextScaled = true
			t.Font = Enum.Font.GothamBlack; t.TextColor3 = Color3.new(1, 1, 1); t.Text = def.icon .. " " .. def.title .. "\n" .. def.text .. "\nNo licence needed"; t.Parent = g
		end
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText = "Start: " .. def.name
		pr.ObjectText = "$" .. def.each .. " each"
		pr.HoldDuration = 0.4
		pr.MaxActivationDistance = 10
		pr.RequiresLineOfSight = false
		pr.Parent = b
		pr.Triggered:Connect(function(player) startFoot(player, def) end)
		m.Parent = folder
	end
end)
-- (Studio tests: ServerStorage.WorkTest:Fire(player, "Litter") starts an on-foot job without the prompt)
do
	local t = game.ServerStorage:FindFirstChild("WorkTest") or Instance.new("BindableEvent")
	t.Name = "WorkTest"
	t.Parent = game.ServerStorage
	t.Event:Connect(function(player, key)
		for _, def in FOOT do if def.key == key then startFoot(player, def) end end
	end)
end
-- picking up / timing out
task.spawn(function()
	while true do
		task.wait(0.2)
		for player, fj in footJobs do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not root then endFoot(player, "You left") continue end
			local changed = false
			for _, it in fj.items do
				if it.Parent and flat(it.Position - root.Position).Magnitude < (fj.def.item == "door" and 3.5 or 4) and math.abs(it.Position.Y - root.Position.Y) < 6 then
					it:Destroy()
					fj.got += 1
					changed = true
				end
			end
			if fj.got >= fj.def.count then endFoot(player, "Done")
			elseif os.clock() - fj.t0 > fj.def.time then endFoot(player, "Time's up")
			else
				fj.tick = (fj.tick or 0) + 1
				if changed or fj.tick % 5 == 0 then remote:FireClient(player, "Job", footState(player, fj)) end
			end
		end
	end
end)
remote.OnServerEvent:Connect(function(player, action)
	if action == "Cancel" and footJobs[player] then endFoot(player, "Cancelled") end
end)

Players.PlayerRemoving:Connect(function(p)
	if footJobs[p] then for _, it in footJobs[p].items do it:Destroy() end footJobs[p] = nil end
	local job = active[p]
	if job then cleanup(job) end
	active[p] = nil
	offered[p] = nil
end)

task.spawn(function()
	local jobs = workspace:WaitForChild("Jobs", 30)
	if not jobs then return end
	for _, z in jobs:GetChildren() do
		local d = z:IsA("BasePart") and z:GetAttribute("Depot")
		if d and KINDS[d] then zones[d] = z end
	end
end)

---------------------------------------------------------------- job board list (round 49, creator: one job board)
-- ServerStorage.JobBoardWork:Invoke() -> same shape as JobBoardDelivery. minPay = late + many crashes, no tips.
do
	local fn = game.ServerStorage:FindFirstChild("JobBoardWork") or Instance.new("BindableFunction")
	fn.Name = "JobBoardWork"
	fn.Parent = game.ServerStorage
	local FLOOR = LATE_FLOOR * CRASH_FLOOR
	local function r5(n) return math.max(5, math.floor(n / 5 + 0.5) * 5) end
	fn.OnInvoke = function()
		local list = {}
		local function add(depot, id, name, icon, lic, minPay, desc)
			local z = zones[depot]
			if not z then return end
			table.insert(list, { id = "W_" .. id, name = name, icon = icon, where = KINDS[depot] and KINDS[depot].name or depot,
				pos = z.Position, lic = lic, minPay = r5(minPay), desc = desc })
		end
		local seen = {}
		for i, f in FARE_TYPES do
			if not seen[f.label] then
				seen[f.label] = true
				local road = (f.min or 1500) * 1.3
				add("TaxiRank", "Taxi" .. i, "Taxi: " .. f.label, "🚕", f.lic, (f.base + road * f.rate) * FLOOR, "Pick up a passenger and drive them there.")
			end
		end
		for i, c in COURIER do
			local road = c.town and c.town[1] * 1.3 or c.road or 1800
			-- (c.road = the whole trip, so it is not multiplied by the number of drops)
			local minPay = c.road and (c.base * c.drops + c.road * c.rate) * FLOOR or (c.base + road * c.rate) * c.drops * FLOOR
			add("CourierHub", "Courier" .. i, "Courier: " .. c.label, "🚚", c.lic, minPay, "Fast drops on a tight timer.")
		end
		for i, c in RESCUE do
			local road = c.town and c.town[1] * 1.3 or 1800
			add("RescueBase", "Rescue" .. i, "Rescue: " .. c.label, "🔧", c.lic, (c.base + road * c.rate) * FLOOR, "Drive to the broken-down car and fix it.")
		end
		-- (28 Nov) Ranger Station Post + Raceway Paddock
		for depot, jl in FOREST_JOBS do
			for i, j in jl do
				local drops = 0
				for _, st in j.steps do if not st.pickup then drops += 1 end end
				add(depot, "F" .. depot .. i, j.label, j.icon, j.lic, (j.base * drops + j.road * j.rate) * FLOOR,
					depot == "RacewayPaddock" and "A job round the raceway." or (j.steps[1].pickup and "Pick up, then deliver." or "Deliveries round the forest."))
			end
		end
		for _, f in FOOT do
			table.insert(list, { id = "W_" .. f.key, name = f.name, icon = f.icon, where = "High Street notice boards", pos = f.at, lic = 0,
				minPay = r5(f.each * math.floor(f.count / 2)), desc = "On foot. No car or licence needed." })
		end
		return list
	end
end
