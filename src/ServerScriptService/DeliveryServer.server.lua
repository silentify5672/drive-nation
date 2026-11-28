-- DeliveryServer: the delivery job (creator, 2026-11-11).
--   Where: the Parcel Depot (loading bays behind the petrol station) and Click & Collect at the supermarket
--   (zones in Workspace.Jobs, built by DevTools.JobsBuilder). Stop in a bay in any car -> pick a job.
--   Jobs:
--     Starter parcel  (no licence needed)   1 short drop near the depot
--     Parcel round    (C1 or higher)        3 drops around town, one after the other
--     Food delivery   (C1 or higher)        1-2 drops from the supermarket, tighter time, tip if on time
--   Mountain post (2026-11-13): post offices in Ashfell (car park behind the shops) and Gorsedale (forecourt by
--   the General Store). Their addresses (village homes, shops, the cliff buildings and caves) are in
--   ServerStorage.DeliveryExtras. Pay and time use the real road distance (RouteFinder), because the
--   mountain roads wind about so much.
--   Each drop: follow the gold beacon / minimap marker, stop by the house (within 10 studs, speed below 3) for a
--   moment and the parcel is delivered. Pay: on time = +25% (food: + tip), late = less (never below 60%),
--   every crash on the way = -15% (never below 40%). Speeding does NOT cut pay. The clean-driving streak bonus
--   (Progression) multiplies pay and XP. Leaving the car for 60 s, or the car disappearing, ends the job.
-- Remote: ReplicatedStorage.DeliveryRemote (RemoteEvent)
--   server -> client: "Offer" {depot, jobs}, "Job" {job state}, "Delivered" {...}, "Ended" {reason}, "Message" text
--   client -> server: "Start" jobId, "Cancel"

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Progression = require(game.ServerStorage:WaitForChild("Progression"))
local RG = require(ReplicatedStorage:WaitForChild("Traffic"):WaitForChild("RoadGraph"))
local Route = require(ReplicatedStorage.Traffic:WaitForChild("RouteFinder"))
task.spawn(Route.buildGrid)

local remote = ReplicatedStorage:FindFirstChild("DeliveryRemote") or Instance.new("RemoteEvent")
remote.Name = "DeliveryRemote"
remote.Parent = ReplicatedStorage

local drivingEvent = game.ServerStorage:FindFirstChild("DrivingEvent") or Instance.new("BindableEvent")
drivingEvent.Name = "DrivingEvent"
drivingEvent.Parent = game.ServerStorage
local jobEvent = game.ServerStorage:FindFirstChild("JobEvent") or Instance.new("BindableEvent") -- for badges
jobEvent.Name = "JobEvent"
jobEvent.Parent = game.ServerStorage

local function flat(v) return Vector3.new(v.X, 0, v.Z) end

---------------------------------------------------------------- the jobs
local JOBS = {
	Starter = { name = "Starter parcel", icon = "📦", depot = "Parcels", stops = 1, minD = 150, maxD = 550, base = 45, perStud = 0.06, xp = 25, licence = false,
		desc = "1 short drop near the depot. No licence needed." },
	Parcels = { name = "Parcel round", icon = "📦", depot = "Parcels", stops = 3, minD = 250, maxD = 1400, base = 55, perStud = 0.08, xp = 30, licence = true, roundBonus = 60,
		desc = "3 drops around town. Bonus for finishing the round." },
	Food = { name = "Food delivery", icon = "🍔", depot = "Supermarket", stops = 1, minD = 200, maxD = 1100, base = 60, perStud = 0.09, xp = 35, licence = true, tip = { 15, 45 }, fast = true,
		desc = "Hot food: less time, but a tip if it's on time." },
	Groceries = { name = "Grocery run", icon = "🛒", depot = "Supermarket", stops = 2, minD = 200, maxD = 1200, base = 55, perStud = 0.08, xp = 30, licence = true,
		desc = "2 grocery drops near the supermarket." },
	StarterFood = { name = "Starter groceries", icon = "🛒", depot = "Supermarket", stops = 1, minD = 150, maxD = 550, base = 45, perStud = 0.06, xp = 25, licence = false,
		desc = "1 short grocery drop. No licence needed." },
	-- mountain post (creator 2026-11-13: 6-8 jobs per post office; far = more pay, higher licence = more pay)
	--   pool = which places the drops can be (village name, or Cliff / Cave), kinds = home / business only
	--   lic = licence class needed (0 none, 1 = C1 ... 4 = C4); pay per stud of real road goes up with the class
	AshfellLocal = { name = "Village post", icon = "📮", depot = "AshfellPost", stops = 1, minD = 50, base = 35, perStud = 0.07, xp = 20, lic = 0,
		pool = { Ashfell = true }, kinds = { home = true }, desc = "1 letter round Ashfell. No licence needed." },
	AshfellShops = { name = "Shop restock", icon = "📦", depot = "AshfellPost", stops = 2, minD = 40, base = 35, perStud = 0.07, xp = 25, lic = 0,
		pool = { Ashfell = true }, kinds = { business = true }, desc = "2 boxes for the village shops. No licence needed." },
	AshfellRound = { name = "Ashfell round", icon = "📮", depot = "AshfellPost", stops = 3, minD = 60, base = 45, perStud = 0.08, xp = 30, lic = 1, roundBonus = 50,
		pool = { Ashfell = true }, desc = "3 drops round the village. Bonus for the full round." },
	SummitFootRun = { name = "Summit Foot parcel", icon = "📦", depot = "AshfellPost", stops = 1, minD = 300, base = 120, perStud = 0.065, xp = 55, lic = 1,
		pool = { SummitFoot = true }, desc = "1 parcel to the hamlet at the foot of the Summit." },
	FellRun = { name = "Fell run", icon = "⛰️", depot = "AshfellPost", stops = 1, minD = 300, base = 150, perStud = 0.075, xp = 70, lic = 2,
		pool = { Gorsedale = true }, desc = "1 long drop over the fells to Gorsedale." },
	TwoVillages = { name = "Two-village round", icon = "🚚", depot = "AshfellPost", stops = 2, minD = 300, base = 140, perStud = 0.08, xp = 90, lic = 2, roundBonus = 120,
		pool = { Gorsedale = true, SummitFoot = true }, desc = "2 drops: Gorsedale and Summit Foot." },
	CliffExpress = { name = "Cliff express", icon = "🏔️", depot = "AshfellPost", stops = 1, minD = 300, base = 250, perStud = 0.09, xp = 120, lic = 3,
		pool = { Cliff = true, Cave = true }, desc = "Rush order to a cliff building, far over the fells." },
	GrandTour = { name = "Mountain grand tour", icon = "👑", depot = "AshfellPost", stops = 3, minD = 300, base = 300, perStud = 0.10, xp = 220, lic = 4, roundBonus = 400,
		pool = { Cliff = true, Cave = true }, desc = "3 drops high on the cliffs. The longest job there is." },

	GorseLocal = { name = "Village post", icon = "📮", depot = "GorsedalePost", stops = 1, minD = 50, base = 35, perStud = 0.07, xp = 20, lic = 0,
		pool = { Gorsedale = true, SummitFoot = true }, kinds = { home = true }, desc = "1 letter in Gorsedale or Summit Foot. No licence needed." },
	GorseShops = { name = "Shop restock", icon = "📦", depot = "GorsedalePost", stops = 2, minD = 40, base = 35, perStud = 0.07, xp = 25, lic = 0,
		pool = { Gorsedale = true, SummitFoot = true }, kinds = { business = true }, desc = "2 boxes for the shops, inn and farm. No licence needed." },
	GorseRound = { name = "Gorsedale round", icon = "📮", depot = "GorsedalePost", stops = 3, minD = 60, base = 45, perStud = 0.08, xp = 30, lic = 1, roundBonus = 50,
		pool = { Gorsedale = true }, desc = "3 drops round the village. Bonus for the full round." },
	MountainPost = { name = "Mountain round", icon = "📮", depot = "GorsedalePost", stops = 2, minD = 150, base = 70, perStud = 0.08, xp = 45, lic = 1, roundBonus = 70,
		pool = { SummitFoot = true, Cliff = true }, desc = "2 drops: Summit Foot and the cliff buildings." },
	CliffSupplies = { name = "Cliff supplies", icon = "🏔️", depot = "GorsedalePost", stops = 1, minD = 300, base = 90, perStud = 0.09, xp = 60, lic = 2,
		pool = { Cliff = true }, desc = "Supplies up to a cliff café, hotel or club. Steep roads!" },
	CaveSupplies = { name = "Cave tours run", icon = "⛏️", depot = "GorsedalePost", stops = 2, minD = 300, base = 100, perStud = 0.09, xp = 80, lic = 2, roundBonus = 80,
		pool = { Cave = true }, desc = "2 drops to the mine, ice cave or crystal cave." },
	PeakExpress = { name = "Peak express", icon = "🚁", depot = "GorsedalePost", stops = 3, minD = 300, base = 150, perStud = 0.10, xp = 150, lic = 3, roundBonus = 200,
		pool = { Cliff = true }, desc = "3 rush drops on three different peaks." },
	ValleyHaul = { name = "Valley haul", icon = "🚚", depot = "GorsedalePost", stops = 1, minD = 300, base = 200, perStud = 0.085, xp = 100, lic = 3,
		pool = { Ashfell = true }, desc = "1 big parcel all the way back to Ashfell." },
}
-- High Street shops (2026-11-14): newsagent, florist, pharmacy
JOBS.PaperRound = { name = "Paper round", icon = "📰", depot = "Newsagent", stops = 5, minD = 40, maxD = 500, base = 14, perStud = 0.05, xp = 12, lic = 0, roundBonus = 40,
	desc = "5 newspapers to houses nearby. No licence needed." }
JOBS.MagazineRound = { name = "Magazine round", icon = "📰", depot = "Newsagent", stops = 4, minD = 150, maxD = 1200, base = 25, perStud = 0.06, xp = 20, lic = 1, roundBonus = 60,
	desc = "4 drops all over town." }
JOBS.Bouquet = { name = "Bouquet", icon = "💐", depot = "Florist", stops = 1, minD = 150, maxD = 700, base = 40, perStud = 0.07, xp = 25, lic = 0, fragile = true, tip = { 5, 25 },
	desc = "Flowers for someone special. Crashes cut the pay twice as much!" }
JOBS.WeddingFlowers = { name = "Wedding flowers", icon = "💒", depot = "Florist", stops = 3, minD = 300, maxD = 1500, base = 60, perStud = 0.08, xp = 40, lic = 2, roundBonus = 100, fragile = true,
	desc = "3 big displays. Drive gently: crashes cost double." }
JOBS.Prescription = { name = "Prescription", icon = "💊", depot = "Pharmacy", stops = 1, minD = 200, maxD = 1200, base = 50, perStud = 0.08, xp = 30, lic = 1, fast = true, tip = { 10, 30 },
	desc = "Urgent medicine: less time, tip if on time." }
JOBS.CareRound = { name = "Care home round", icon = "💊", depot = "Pharmacy", stops = 3, minD = 300, maxD = 1600, base = 50, perStud = 0.08, xp = 40, lic = 2, roundBonus = 80,
	desc = "3 medicine drops across town." }
-- Highcrest (round 45, stage 6): mansion and venue drops in the rich district pay much more than town ones
JOBS.HighcrestParcel = { name = "Highcrest parcel", icon = "💎", depot = "Parcels", stops = 1, minD = 300, base = 150, perStud = 0.10, xp = 60, lic = 1, tip = { 20, 60 },
	pool = { Highcrest = true }, desc = "1 parcel to a Highcrest mansion. Rich clients pay well!" }
JOBS.HighcrestRound = { name = "Mansion round", icon = "🏛️", depot = "Parcels", stops = 3, minD = 300, base = 140, perStud = 0.10, xp = 120, lic = 2, roundBonus = 250,
	pool = { Highcrest = true }, desc = "3 drops round the Highcrest mansions. Big bonus for the full round." }
JOBS.HighcrestGroceries = { name = "Highcrest groceries", icon = "🧺", depot = "Supermarket", stops = 2, minD = 300, base = 120, perStud = 0.09, xp = 70, lic = 1, tip = { 20, 60 },
	pool = { Highcrest = true }, kinds = { home = true }, desc = "2 grocery drops to Highcrest mansions. Tips if you're on time." }
JOBS.HighcrestFlowers = { name = "Highcrest flowers", icon = "💐", depot = "Florist", stops = 1, minD = 300, base = 140, perStud = 0.09, xp = 60, lic = 1, fragile = true, tip = { 30, 80 },
	pool = { Highcrest = true }, desc = "Flowers for a mansion, the hotel or the restaurant. Crashes cost double!" }
local DEPOT_JOBS = { Parcels = { "Starter", "Parcels", "HighcrestParcel", "HighcrestRound" }, Supermarket = { "StarterFood", "Food", "Groceries", "HighcrestGroceries" },
	Newsagent = { "PaperRound", "MagazineRound" }, Florist = { "Bouquet", "WeddingFlowers", "HighcrestFlowers" }, Pharmacy = { "Prescription", "CareRound" },
	AshfellPost = { "AshfellLocal", "AshfellShops", "AshfellRound", "SummitFootRun", "FellRun", "TwoVillages", "CliffExpress", "GrandTour" },
	GorsedalePost = { "GorseLocal", "GorseShops", "GorseRound", "MountainPost", "CliffSupplies", "CaveSupplies", "PeakExpress", "ValleyHaul" } }
local DEPOT_NAMES = { Parcels = "Parcel Depot", Supermarket = "Click & Collect", Newsagent = "Newsagent", Florist = "Florist", Pharmacy = "Pharmacy", AshfellPost = "Ashfell Post Office", GorsedalePost = "Gorsedale Post Office" }
local DEPOT_ICONS = { Parcels = "📦", Supermarket = "🛒", Newsagent = "📰", Florist = "💐", Pharmacy = "💊", AshfellPost = "📮", GorsedalePost = "📮" }
local MOUNTAIN_AREAS = { Ashfell = true, Gorsedale = true, SummitFoot = true } -- (their homes come from DeliveryExtras)
-- round 50: all pay x5 (see CarSystem.Economy)
-- (28 Nov) town to Timberline Forest (creator approved claude/forest-jobs-plan.md). The forest is far, so these pay a lot;
-- the rate per stud is lower than in town because the drives are 5-9 km. minD = about the real road distance (job board).
JOBS.ForestParcel = { name = "Forest parcel", icon = "🌲", depot = "Parcels", stops = 1, minD = 4950, base = 40, perStud = 0.016, xp = 90, lic = 1,
	pool = { RangerStation = true }, desc = "1 parcel to the Ranger Station in Timberline Forest." }
JOBS.LakesideDelivery = { name = "Lakeside delivery", icon = "🛶", depot = "Parcels", stops = 1, minD = 8500, base = 60, perStud = 0.0185, xp = 150, lic = 2,
	pool = { Lakeside = true }, desc = "1 parcel to Lakeside Village, deep in the forest." }
JOBS.CampsiteGroceries = { name = "Campsite groceries", icon = "🧺", depot = "Supermarket", stops = 1, minD = 7900, base = 35, perStud = 0.0125, xp = 110, lic = 1,
	tip = { 15, 40 }, pool = { GateCamp = true }, desc = "Food for Gateway Campsite. Tip if it's on time." }
table.insert(DEPOT_JOBS.Parcels, "ForestParcel")
table.insert(DEPOT_JOBS.Parcels, "LakesideDelivery")
table.insert(DEPOT_JOBS.Supermarket, "CampsiteGroceries")
require(game.ReplicatedStorage.CarSystem.Economy).scaleJobs(JOBS, { "base", "perStud", "roundBonus", "tip" })

local ON_TIME_BONUS, LATE_FLOOR, CRASH_CUT, CRASH_FLOOR = 0.25, 0.6, 0.15, 0.4

local function hasC1(player)
	return (player:GetAttribute("Licences") or ""):match("C%d_") ~= nil
end
-- highest car licence class held (0 = none, 1 = C1 ... 4 = C4)
local function licLevel(player)
	local best = 0
	for n in (player:GetAttribute("Licences") or ""):gmatch("C(%d)_") do best = math.max(best, tonumber(n)) end
	return best
end
local function needLevel(def) return def.lic or (def.licence and 1 or 0) end

---------------------------------------------------------------- addresses: every home next to a road
local function prettyStreet(name)
	name = name:gsub("_%w+$", function(s) return s:match("^_%d+$") and "" or s end)
	name = name:gsub("_North$", ""):gsub("_South$", ""):gsub("_East$", ""):gsub("_West$", ""):gsub("_%d+$", ""):gsub("_[NSEW]$", ""):gsub("_[NSEW][NSEW]$", "")
	name = name:gsub("_", " ")
	name = name:gsub("(%l)(%u)", "%1 %2")
	return name
end

local addresses = {} -- { pos = kerbside point, home = Vector3, name = "12 Orchard Road" }
local function buildAddresses()
	local homes = {}
	local town = workspace:WaitForChild("Town")
	local function addFolder(f)
		if not f then return end
		for _, m in f:GetChildren() do
			if m:IsA("Model") then table.insert(homes, m) end
		end
	end
	addFolder(town:FindFirstChild("Houses"))
	for _, area in town:GetChildren() do
		if area:IsA("Folder") and area:FindFirstChild("Homes") and not MOUNTAIN_AREAS[area.Name] then addFolder(area.Homes) end
	end
	for _, m in (town:FindFirstChild("OtherBuildings") and town.OtherBuildings:GetChildren() or {}) do
		if m.Name:match("^Apartments") then table.insert(homes, m) end
	end
	-- lane points (ordinary road, not junctions / highway)
	local cells = {}
	local function key(x, z) return math.floor(x / 60) .. "," .. math.floor(z / 60) end
	for i = 1, RG.count do
		if RG.kind[i] == nil and (RG.limit[i] or 50) <= 60 then
			local p = RG.pos[i]
			local k = key(p.X, p.Z)
			cells[k] = cells[k] or {}
			table.insert(cells[k], p)
		end
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Roads }
	local numbers = {}
	for _, m in homes do
		local ok, cf = pcall(function() return m:GetPivot() end)
		if ok then
			local hp = cf.Position
			local best, bd = nil, 48
			local cx, cz = math.floor(hp.X / 60), math.floor(hp.Z / 60)
			for dx = -1, 1 do for dz = -1, 1 do
				for _, p in cells[(cx + dx) .. "," .. (cz + dz)] or {} do
					local d = flat(p - hp).Magnitude
					if d < bd then best, bd = p, d end
				end
			end end
			if best then
				-- street name from the road under the stop
				local street = "Road"
				local hit = workspace:Raycast(best + Vector3.new(0, 5, 0), Vector3.new(0, -12, 0), rp)
				if hit then
					local top = hit.Instance
					while top.Parent and top.Parent.Parent and top.Parent ~= workspace.Roads and top.Parent.Name ~= "Streets" and top.Parent.Name ~= "SideStreets" and top.Parent.Name ~= "Roads" do top = top.Parent end
					street = prettyStreet(top.Name)
				end
				local num = m.Name:match("_Home_(%d+)$")
				if m.Name:match("^(%a+)_Home_") then street = prettyStreet(m.Name:match("^(%a+)_Home_")) end
				if not num then
					numbers[street] = (numbers[street] or 0) + 1
					num = tostring(numbers[street] * 2 - 1 + (math.floor(hp.X + hp.Z) % 2))
				end
				if m.Name:match("^Apartments") then street = "Flat " .. (m.Name:match("(%d+)$") or "1") .. ", " .. street; num = nil end
				table.insert(addresses, { pos = best, home = hp, name = (num and (num .. " ") or "") .. street, model = m })
			end
		end
	end
	print("DeliveryServer: " .. #addresses .. " addresses from " .. #homes .. " homes")
end

-- mountain addresses (made from the mountain road data; see the DeliveryExtras module)
local mountainAddrs = {}
local function loadMountainAddresses()
	local m = game.ServerStorage:FindFirstChild("DeliveryExtras")
	if not m then return end
	for _, e in require(m) do
		local village = e.village
		if e.name:find("(tours)", 1, true) then village = "Cave" end
		table.insert(mountainAddrs, { pos = e.p, home = e.h, name = e.name, kind = e.kind, village = village })
	end
	print("DeliveryServer: " .. #mountainAddrs .. " mountain addresses")
	-- Highcrest mansions and venues (round 45)
	local hc = game.ServerStorage:FindFirstChild("HighcrestAddresses")
	if hc then
		local n = 0
		for _, e in require(hc) do
			table.insert(mountainAddrs, { pos = e.p, home = e.h, name = e.name, kind = e.kind, village = e.village })
			n += 1
		end
		print("DeliveryServer: " .. n .. " Highcrest addresses")
	end
	-- Rustvale run-down houses (25 Nov; village "Rustvale", not in any job pool yet)
	local rv = game.ServerStorage:FindFirstChild("RustvaleAddresses")
	if rv then
		local n = 0
		for _, e in require(rv) do
			table.insert(mountainAddrs, { pos = e.p, home = e.h, name = e.name, kind = e.kind, village = e.village })
			n += 1
		end
		print("DeliveryServer: " .. n .. " Rustvale addresses")
	end
	-- (28 Nov) forest villages, raceway garages / marshal posts / team trucks, Rustvale scrapyard (ForestAddresses)
	local fa = game.ServerStorage:FindFirstChild("ForestAddresses")
	if fa then
		local n = 0
		for _, e in require(fa) do
			table.insert(mountainAddrs, { pos = e.p, home = e.h, name = e.name, kind = e.kind, village = e.village, s = e.s })
			n += 1
		end
		print("DeliveryServer: " .. n .. " forest + raceway addresses")
	end
end

-- real road distance (the mountain roads wind about); straight line x2.5 if no route is found
local function roadDistance(a, b)
	local ok, pts = pcall(Route.find, a, nil, b)
	if ok and pts and #pts > 1 then
		local s = 0
		for i = 2, #pts do s += (pts[i] - pts[i - 1]).Magnitude end
		return s
	end
	return flat(b - a).Magnitude * 2.5
end

---------------------------------------------------------------- depots
local zones = {} -- [depot] = zone part
local function loadZones()
	local jobs = workspace:WaitForChild("Jobs", 30)
	if not jobs then warn("DeliveryServer: no Workspace.Jobs") return end
	for _, z in jobs:GetChildren() do
		-- (only this script's depots: WorkServer has its own, e.g. the taxi rank)
		if z:IsA("BasePart") and z:GetAttribute("Depot") and DEPOT_JOBS[z:GetAttribute("Depot")] then zones[z:GetAttribute("Depot")] = z end
	end
end
local function inZone(z, pos)
	local l = z.CFrame:PointToObjectSpace(pos)
	return math.abs(l.X) <= z.Size.X / 2 and math.abs(l.Z) <= z.Size.Z / 2 and math.abs(l.Y) <= z.Size.Y / 2 + 2
end

---------------------------------------------------------------- per player
local active = {} -- [player] = job
local offered = {} -- [player] = { depot, t }

local function drivenCar(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if not (seat and seat:IsA("VehicleSeat") and seat.Name == "DriverSeat") then return nil end
	local car = seat.Parent
	if car and CollectionService:HasTag(car, "Car") and car.PrimaryPart then return car end
end

local function estSeconds(dist, fast)
	-- road distance is about 1.4x the straight line; average about 14 studs/s in town, plus time to stop
	local t = dist * 1.4 / 14 + 25
	if fast then t *= 0.85 end
	return math.floor(t)
end

local function pickMountainStops(job, from, count)
	local list, used, cur = {}, {}, from
	for _ = 1, count do
		local choices = {}
		for i, a in mountainAddrs do
			if not used[i] and job.pool[a.village] and (not job.kinds or job.kinds[a.kind]) and flat(a.pos - cur).Magnitude >= job.minD * (cur == from and 1 or 0.6) then
				table.insert(choices, i)
			end
		end
		if #choices == 0 then
			for i, a in mountainAddrs do if not used[i] and job.pool[a.village] and (not job.kinds or job.kinds[a.kind]) then table.insert(choices, i) end end
		end
		if #choices == 0 then break end
		local i = choices[math.random(1, #choices)]
		used[i] = true
		local a = mountainAddrs[i]
		local road = roadDistance(cur, a.pos)
		-- about 18 studs/s on the winding roads, plus time to stop
		table.insert(list, { pos = a.pos, home = a.home, name = a.name, dist = road, est = math.floor(road / 18 + 30) })
		cur = a.pos
	end
	return list
end

local function pickStops(job, from, count)
	if job.pool then return pickMountainStops(job, from, count) end
	local list = {}
	local used = {}
	local cur = from
	for _ = 1, count do
		local choices = {}
		for i, a in addresses do
			if not used[i] then
				local d = flat(a.pos - cur).Magnitude
				local fromDepot = flat(a.pos - from).Magnitude
				if d >= job.minD * (cur == from and 1 or 0.6) and d <= job.maxD and fromDepot <= job.maxD * 1.3 then table.insert(choices, i) end
			end
		end
		if #choices == 0 then
			for i in addresses do if not used[i] then table.insert(choices, i) end end
		end
		if #choices == 0 then break end
		local i = choices[math.random(1, #choices)]
		used[i] = true
		local a = addresses[i]
		local d = flat(a.pos - cur).Magnitude
		table.insert(list, { pos = a.pos, home = a.home, name = a.name, dist = d, est = estSeconds(d, job.fast) })
		cur = a.pos
	end
	return list
end

local function jobState(job)
	local s = job.stops[job.idx]
	return {
		id = job.id, name = job.def.name, icon = job.def.icon, idx = job.idx, total = #job.stops,
		target = s and s.pos, home = s and s.home, address = s and s.name,
		deadline = s and (s.est - (os.clock() - job.legStart)) or 0, est = s and s.est or 0,
		earned = job.earned, crashes = job.legCrashes, paused = job.leftAt ~= nil,
	}
end

local function endJob(player, reason)
	local job = active[player]
	if not job then return end
	active[player] = nil
	player:SetAttribute("OnJob", nil)
	remote:FireClient(player, "Ended", { reason = reason, earned = job.earned, done = job.idx - 1, total = #job.stops })
end

local function startJob(player, jobId)
	if active[player] or player:GetAttribute("OnJob") then return end
	local def = JOBS[jobId]
	local off = offered[player]
	if not def or not off or def.depot ~= off.depot then return end
	if licLevel(player) < needLevel(def) then
		remote:FireClient(player, "Message", "You need a C" .. needLevel(def) .. " licence for that job. Pass the C" .. needLevel(def) .. " test at the driving centre!")
		return
	end
	local car = drivenCar(player)
	if not car or car:GetAttribute("InTest") then return end
	local z = zones[def.depot]
	local stops = pickStops(def, z and z.Position or car.PrimaryPart.Position, def.stops)
	if #stops == 0 then return end
	local job = { id = jobId, def = def, stops = stops, idx = 1, legStart = os.clock(), legCrashes = 0, earned = 0, car = car, xpEarned = 0 }
	active[player] = job
	player:SetAttribute("OnJob", "Delivery")
	offered[player] = nil
	remote:FireClient(player, "Job", jobState(job))
	jobEvent:Fire(player, "Started", jobId)
end

local function deliver(player, job)
	local s = job.stops[job.idx]
	local def = job.def
	local took = os.clock() - job.legStart
	-- (27 Nov) faster than any car could really get there (s.dist is the straight line; the road is longer):
	-- a teleport, so this drop pays nothing
	if took < s.dist / 330 then
		remote:FireClient(player, "Message", "That drop didn't count.")
		if job.idx >= #job.stops then endJob(player, "Cancelled") else job.idx += 1; job.legStart = os.clock(); job.legCrashes = 0; remote:FireClient(player, "Job", jobState(job)) end
		return
	end
	local pay = def.base + s.dist * def.perStud
	local onTime = took <= s.est
	local timeFactor = onTime and (1 + ON_TIME_BONUS) or math.max(LATE_FLOOR, 1 - (took - s.est) / s.est)
	local crashFactor = math.max(CRASH_FLOOR, 1 - CRASH_CUT * (def.fragile and 2 or 1) * job.legCrashes)
	local tip = (onTime and def.tip and job.legCrashes == 0) and math.random(def.tip[1], def.tip[2]) or 0
	local cash = pay * timeFactor * crashFactor + tip
	local xp = def.xp + s.dist / 30 + (onTime and 10 or 0)
	local lastStop = job.idx == #job.stops
	if lastStop and def.roundBonus then cash += def.roundBonus; xp += 20 end
	local gotCash, gotXp = Progression.reward(player, { cash = cash, xp = xp, streak = true, reason = "Delivery", quiet = true })
	job.earned += gotCash
	player:SetAttribute("Deliveries", (player:GetAttribute("Deliveries") or 0) + 1)
	remote:FireClient(player, "Delivered", {
		address = s.name, cash = gotCash, xp = gotXp, onTime = onTime, took = math.floor(took), est = s.est,
		tip = tip, crashes = job.legCrashes, mult = Progression.streakMultiplier(player), last = lastStop,
		bonus = lastStop and def.roundBonus or nil,
	})
	jobEvent:Fire(player, "Delivered", job.id, { onTime = onTime, crashes = job.legCrashes })
	if lastStop then
		jobEvent:Fire(player, "Finished", job.id, { earned = job.earned })
		active[player] = nil
		player:SetAttribute("OnJob", nil)
		remote:FireClient(player, "Ended", { reason = "Done", earned = job.earned, done = #job.stops, total = #job.stops })
	else
		job.idx += 1
		job.legStart = os.clock()
		job.legCrashes = 0
		remote:FireClient(player, "Job", jobState(job))
	end
end

-- crashes during a job
drivingEvent.Event:Connect(function(player, kind)
	local job = active[player]
	if job and kind == "Crash" or (job and kind == "Pedestrian") then
		job.legCrashes += 1
		remote:FireClient(player, "Job", jobState(job))
		remote:FireClient(player, "Message", "Careful! Crashes cut the pay for this drop.")
	end
end)

-- (20 Nov, first minute) a brand-new player's very first job, handed out by the tutorial right where they are:
-- one short drop (150-550 studs), a bit more pay than a normal starter job so the first win feels big.
-- Only once, and only before their first ever delivery.
local function startFirstJob(player)
	if active[player] or player:GetAttribute("OnJob") or player:GetAttribute("FirstJobGiven") then return end
	if (player:GetAttribute("Deliveries") or 0) > 0 then return end
	local car = drivenCar(player)
	if not car or car:GetAttribute("InTest") or not car.PrimaryPart then return end
	local def = table.clone(JOBS.Starter)
	def.name = "First delivery"
	def.base = math.floor(def.base * 2.5)
	-- one of the closest homes to where you are (the spawn is outside town, so "close" can be a few hundred studs)
	local from = car.PrimaryPart.Position
	local near = {}
	for _, a in addresses do
		local d = flat(a.pos - from).Magnitude
		if d >= 120 then table.insert(near, { a = a, d = d }) end
	end
	table.sort(near, function(x, y) return x.d < y.d end)
	if #near == 0 then return end
	local pick = near[math.random(1, math.min(6, #near))]
	local road = roadDistance(from, pick.a.pos) or pick.d * 1.4
	local stops = { { pos = pick.a.pos, home = pick.a.home, name = pick.a.name, dist = pick.d, est = estSeconds(math.max(pick.d, road / 1.4), false) + 20 } }
	player:SetAttribute("FirstJobGiven", true)
	local job = { id = "Starter", def = def, stops = stops, idx = 1, legStart = os.clock(), legCrashes = 0, earned = 0, car = car, xpEarned = 0 }
	active[player] = job
	player:SetAttribute("OnJob", "Delivery")
	remote:FireClient(player, "Job", jobState(job))
	jobEvent:Fire(player, "Started", "Starter")
end

remote.OnServerEvent:Connect(function(player, action, arg)
	if action == "Start" and typeof(arg) == "string" then
		startJob(player, arg)
	elseif action == "FirstJob" then
		startFirstJob(player)
	elseif action == "Cancel" then
		endJob(player, "Cancelled")
	elseif action == "Dismiss" then
		if offered[player] then offered[player].dismissed = true end
	end
end)

-- main loop: offers at depots, arrivals, timeouts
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
			-- in whatever car you drive now (not a driving-test car).
			if car and car ~= job.car and not car:GetAttribute("InTest") then job.car = car end
			-- (20 Nov) walked the parcel to the door: on foot on the circle, with your job car parked close by
			if not car and job.car.Parent and job.car.PrimaryPart then
				local s = job.stops[job.idx]
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if s and root and flat(root.Position - s.pos).Magnitude < 12 and math.abs(root.Position.Y - s.pos.Y) < 14
					and flat(job.car.PrimaryPart.Position - s.pos).Magnitude < 45 then
					job.holdT = (job.holdT or 0) + step
					if job.holdT >= 1 then
						job.holdT = 0
						if job.leftAt then job.legStart += os.clock() - job.leftAt; job.leftAt = nil end
						deliver(player, job)
					end
					continue
				end
			end
			if car ~= job.car or not job.car.Parent then
				-- out of the car: the job waits (its clock stops) until you drive again
				if not job.leftAt then
					job.leftAt = os.clock()
					remote:FireClient(player, "Message", "Job paused. Get in a car to carry on.")
					remote:FireClient(player, "Job", jobState(job))
				end
				continue
			end
			if job.leftAt then
				-- the clock doesn't run while you were out of the car
				job.legStart += os.clock() - job.leftAt
				job.leftAt = nil
				remote:FireClient(player, "Job", jobState(job))
			end
			if car:GetAttribute("InTest") then endJob(player, "Driving test") continue end
			local s = job.stops[job.idx]
			local pos = car.PrimaryPart.Position
			local speed = flat(car.PrimaryPart.AssemblyLinearVelocity).Magnitude
			-- (20 Nov, creator's friend: stopped on the circle but it didn't count) the gold ring is 20 across and the
			-- car's centre is a few studs behind its nose: count anywhere the car overlaps the ring, on slopes too,
			-- and treat a slow creep (or the handbrake) as stopped
			local stopped = speed < 4.5 or car:GetAttribute("Handbrake") == true
			if flat(pos - s.pos).Magnitude < 14 and math.abs(pos.Y - s.pos.Y) < 14 and stopped then
				job.holdT = (job.holdT or 0) + step
				if job.holdT >= 1 then job.holdT = 0; deliver(player, job) end
			else
				job.holdT = 0
			end
		elseif car and not car:GetAttribute("InTest") and not player:GetAttribute("OnJob") then
			-- stopped in a depot bay?
			local pos = car.PrimaryPart.Position
			local speed = flat(car.PrimaryPart.AssemblyLinearVelocity).Magnitude
			local here
			for depot, z in zones do if inZone(z, pos) then here = depot end end
			local off = offered[player]
			if here and speed < 3 then
				if not off or off.depot ~= here then
					local list = {}
					for _, id in DEPOT_JOBS[here] do
						local d = JOBS[id]
						local pay = d.pay
						if not pay and d.pool then
							pay = "Pay by distance"
						elseif not pay then
							local lo = math.floor(d.stops * (d.base + d.minD * d.perStud) + (d.roundBonus or 0))
							local hi = math.floor(d.stops * (d.base + d.maxD * 0.8 * d.perStud) * (1 + ON_TIME_BONUS) + (d.roundBonus or 0) + (d.tip and d.tip[2] or 0))
							pay = "$" .. lo .. "-" .. hi
						end
						table.insert(list, { id = id, name = d.name, icon = d.icon, stops = d.stops, desc = d.desc, pay = pay,
							need = needLevel(d), locked = licLevel(player) < needLevel(d) })
					end
					offered[player] = { depot = here, t = os.clock() }
					remote:FireClient(player, "Offer", { depot = here, name = DEPOT_NAMES[here], icon = DEPOT_ICONS[here], jobs = list, streak = Progression.streakMultiplier(player) })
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

Players.PlayerRemoving:Connect(function(p) active[p] = nil; offered[p] = nil end)
-- the other job scripts can cancel a delivery (one job at a time)
local cancelEv = game.ServerStorage:FindFirstChild("CancelDelivery") or Instance.new("BindableEvent")
cancelEv.Name = "CancelDelivery"
cancelEv.Parent = game.ServerStorage
cancelEv.Event:Connect(function(p, why) endJob(p, why or "Cancelled") end)

task.spawn(function()
	loadZones()
	buildAddresses()
	loadMountainAddresses()
	-- other job scripts (WorkServer: taxi, courier...) use the same addresses
	local book = game.ServerStorage:FindFirstChild("AddressBook") or Instance.new("BindableFunction")
	book.Name = "AddressBook"
	book.OnInvoke = function()
		local town = {}
		for _, a in addresses do table.insert(town, { pos = a.pos, home = a.home, name = a.name }) end
		return town, mountainAddrs
	end
	book.Parent = game.ServerStorage
	-- pay ranges for the mountain jobs, from the real road distances (shown on the job board)
	while not Route.find do task.wait(1) end
	task.wait(5) -- (road grid)
	-- (28 Nov) the town road grid can take longer than that to build: wait until a town route works, so the forest
	-- jobs (town + forest road) don't show a pay range from the forest part only
	do
		local from, to = Vector3.new(240, 1.2, -547), Vector3.new(-7, 0.3, -1405)
		for _ = 1, 60 do
			local ok, pts = pcall(Route.findTown, from, nil, to)
			if ok and pts then break end
			task.wait(1)
		end
	end
	local cache = {}
	for id, d in JOBS do
		if d.pool then
			local z = zones[d.depot]
			if z then
				local lo, hi
				for i, a in mountainAddrs do
					if d.pool[a.village] and (not d.kinds or d.kinds[a.kind]) then
						local key = d.depot .. i
						cache[key] = cache[key] or roadDistance(z.Position, a.pos)
						lo = math.min(lo or math.huge, cache[key])
						hi = math.max(hi or 0, cache[key])
					end
				end
				if lo then
					-- later drops of a round are mostly close to the first one
					local function r10(n) return math.floor(n / 10 + 0.5) * 10 end
					local low = d.base + lo * d.perStud + (d.stops - 1) * (d.base + 60 * d.perStud) + (d.roundBonus or 0)
					local high = (d.base + hi * d.perStud + (d.stops - 1) * (d.base + hi * 0.5 * d.perStud)) * (1 + ON_TIME_BONUS) + (d.roundBonus or 0)
					d.pay = "$" .. r10(low) .. "-" .. r10(high)
				end
			end
			task.wait()
		end
	end
end)

---------------------------------------------------------------- job board list (round 49, creator: one job board)
-- ServerStorage.JobBoardDelivery:Invoke() -> { { id, name, icon, where, pos, lic, minPay, desc } }
-- minPay = what you get even arriving late with lots of crashes (no tips, no round bonus).
do
	local fn = game.ServerStorage:FindFirstChild("JobBoardDelivery") or Instance.new("BindableFunction")
	fn.Name = "JobBoardDelivery"
	fn.Parent = game.ServerStorage
	fn.OnInvoke = function()
		local list = {}
		for depot, ids in DEPOT_JOBS do
			local z = zones[depot]
			if z then
				for _, id in ids do
					local d = JOBS[id]
					if d then
						local per = d.base + (d.minD or 150) * d.perStud
						local minPay = math.floor(d.stops * per * LATE_FLOOR * CRASH_FLOOR / 5 + 0.5) * 5
						table.insert(list, { id = "D_" .. id, name = d.name, icon = d.icon, where = DEPOT_NAMES[depot] or depot,
							pos = z.Position, lic = needLevel(d), minPay = math.max(5, minPay), desc = d.desc, stops = d.stops })
					end
				end
			end
		end
		return list
	end
end
