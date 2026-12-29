-- AdminServer: the admin panel (F2) for the game's owner and the people the owner makes admin.
-- Every check happens HERE on the server, so other players can't use the panel even if they find it.
--   Owner  = whoever owns the game (or, for a group game, the group owner). Can do everything,
--            including giving / taking away admin.
--   Admins = saved in a DataStore ("AdminList_v1"), so they stay admin in every server.
--            (Saving works in the published game, or in Studio with "Enable Studio Access to API Services" on.)
-- The panel itself is StarterPlayerScripts.AdminClient.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local Licences = require(ReplicatedStorage:WaitForChild("CarSystem"):WaitForChild("LicenceClasses"))
-- (24 Nov) the driving-test hook is made near the END of DrivingTestServer. Waiting for it here (the old
-- WaitForChild) meant that if that script was slow or stopped early in a live server, this whole script waited
-- for ever: no panel, no Admin button. Now it's looked up only when a test button is pressed.
local testHook = setmetatable({}, { __index = function(_, k)
	if k ~= "Invoke" then return nil end
	return function(_, ...)
		local h = game.ServerStorage:FindFirstChild("DrivingTestAdmin") or game.ServerStorage:WaitForChild("DrivingTestAdmin", 5)
		if not h then return false, "Driving tests aren't ready on this server yet" end
		return h:Invoke(...)
	end
end })

local remote = ReplicatedStorage:FindFirstChild("AdminRemote") or Instance.new("RemoteFunction")
remote.Name = "AdminRemote"
remote.Parent = ReplicatedStorage

local V = Vector3.new

---------------------------------------------------------------- who is the owner / an admin
local ownerId = nil
task.spawn(function()
	if game.CreatorType == Enum.CreatorType.User then
		ownerId = game.CreatorId
	elseif game.CreatorType == Enum.CreatorType.Group then
		local ok, info = pcall(function() return game:GetService("GroupService"):GetGroupInfoAsync(game.CreatorId) end)
		if ok and info and info.Owner then ownerId = info.Owner.Id end
	end
end)

local store
pcall(function() store = DataStoreService:GetDataStore("AdminList_v1") end)
local admins = {} -- [userId (string)] = name
local saveWorks = false
do
	local ok, data = pcall(function() return store and store:GetAsync("admins") end)
	if ok then
		saveWorks = store ~= nil
		if type(data) == "table" then admins = data end
	else
		warn("AdminServer: couldn't load the admin list (in Studio, turn on API access). Admins given now won't be saved.")
	end
end
local function saveAdmins()
	if not store then return false end
	local ok = pcall(function() store:SetAsync("admins", admins) end)
	saveWorks = ok
	return ok
end

local function isOwner(player)
	if ownerId and player.UserId == ownerId then return true end
	-- an unpublished place in Studio has no owner: let the person testing in Studio in
	if RunService:IsStudio() and game.CreatorId == 0 then return true end
	return false
end
local function isAdmin(player)
	return isOwner(player) or admins[tostring(player.UserId)] ~= nil
end
-- (29 Nov, creator: "my friend doesn't have the new features that I do") every admin gets the whole panel now -
-- money, XP, cars, the message to everyone - and the other admin extras around the game (bug reports tab, test-drive
-- / upgrade / paint any car). Only adding and removing admins stays with the owner.
-- The IsAdmin / TestDriveAll player attributes are set here, on the server, so other scripts can read them safely.
local function markAdmin(p)
	local yes = isAdmin(p)
	p:SetAttribute("IsAdmin", yes or nil)
	if yes then p:SetAttribute("TestDriveAll", true) end
end
Players.PlayerAdded:Connect(function(p) task.defer(markAdmin, p) end)
task.defer(function() for _, p in Players:GetPlayers() do markAdmin(p) end end)

---------------------------------------------------------------- helpers
local function findPlayer(name)
	if typeof(name) ~= "string" or name == "" then return nil end
	name = name:lower()
	for _, p in Players:GetPlayers() do
		if p.Name:lower() == name or p.DisplayName:lower() == name then return p end
	end
	for _, p in Players:GetPlayers() do
		if p.Name:lower():sub(1, #name) == name then return p end
	end
	return nil
end

local function unseat(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.SeatPart then
		local w = hum.SeatPart:FindFirstChild("SeatWeld")
		if w then w:Destroy() end
		hum.Sit = false
		task.wait(0.2)
	end
	return char, hum
end

-- named teleport places (add a place = one line here + its name in SPOT_ORDER)
local SPOTS = {
	SpawnPlaza = CFrame.lookAt(V(700, 5, -1206), V(700, 5, -1240)), -- (26 Nov) bigger plaza, spawn faces the showroom
	DrivingCentre = CFrame.lookAt(V(24, 4, -1640), V(40, 4, -1640)),
	TestBays = CFrame.lookAt(V(80, 4, -1525), V(80, 4, -1550)),
	TownCentre = CFrame.lookAt(V(-7, 5, -162), V(-7, 5, -176)), -- (28 Nov) moved onto the road (was inside the office podium)
	Supermarket = CFrame.lookAt(V(-110, 4, -30), V(-110, 4, -60)),
	Highway = CFrame.lookAt(V(-102, -9, -928), V(-132, -9, -928)), -- (28 Nov) the old spot was empty ground; now the highway in the town cutting
	MeadowGreen = CFrame.lookAt(V(7, 5, 253), V(7, 5, 223)), -- (28 Nov) moved off the lay-by sign -- (the old start car park is now Meadow Green)
	HawthornEstate = CFrame.lookAt(V(-616, 5, 256), V(-590, 5, 256)),
	WillowbrookEstate = CFrame.lookAt(V(500, 5, 264), V(530, 5, 262)),
	SwallowEstate = CFrame.lookAt(V(752, 5, -545), V(752, 5, -575)),
	NorthWestEstate = CFrame.lookAt(V(-744, 5, -578), V(-744, 5, -610)),
	CarTrial = CFrame.lookAt(V(938, 5, -1530), V(950, 5, -1535)), -- the two trial cars (temporary)
	-- the long ring-road highway (round 16)
	RingRoadJ1 = CFrame.lookAt(V(-1279, 5, -600), V(-1307, 5, -590)),
	NorthLoop = CFrame.lookAt(V(393, 5, -4963), V(421, 5, -4952)),
	SouthLoop = CFrame.lookAt(V(-1391, 5, 4161), V(-1367, 5, 4178)),
	RingRoadJ2 = CFrame.lookAt(V(2118, 5, 97), V(2124, 5, 126)),
	Raceway = CFrame.lookAt(V(-300, 4, -2760), V(-270, 4, -2760)), -- (28 Nov) on the raceway grid
	Forest = CFrame.lookAt(V(-2048, 4.5, -3386), V(-2048, 4.5, -3416)), -- (28 Nov) ranger car park
}
local SPOT_ORDER = { "SpawnPlaza", "DrivingCentre", "TestBays", "TownCentre", "Supermarket", "Highway", "MeadowGreen", "HawthornEstate", "WillowbrookEstate", "SwallowEstate", "NorthWestEstate", "RingRoadJ1", "NorthLoop", "SouthLoop", "RingRoadJ2", "Raceway", "Forest" }
SPOTS.CarTrial = nil -- (20 Nov: the old car trial spot is gone from the list)

-- (20 Nov, creator: "update the places I can teleport to") every place on the big map (ReplicatedStorage.MapPlaces)
-- is a teleport spot too, grouped Town / Highcrest / Mountains / Time trials, so new map places show up by themselves.
local function placeGroup(v)
	local n = v.Name
	if n:match("^TimeTrial_") then return "Time trials" end
	if n:match("^HC_") or n == "Highcrest" then return "Highcrest" end
	if v.Value.Z > 1000 then return "Mountains & villages" end
	return "Town"
end
local function mapPlaces()
	local list = {}
	local f = ReplicatedStorage:FindFirstChild("MapPlaces")
	for _, v in (f and f:GetChildren() or {}) do
		if v:IsA("Vector3Value") then
			table.insert(list, { key = "MP:" .. v.Name, label = (v:GetAttribute("Icon") or "") .. " " .. (v:GetAttribute("Label") or v.Name), group = placeGroup(v), pos = v.Value })
		end
	end
	table.sort(list, function(a, b) if a.group ~= b.group then return a.group < b.group end return a.label < b.label end)
	return list
end
-- a safe spot on the ground at (or under) a point: try just above it first (caves, tunnels), then from the sky
local function groundAt(p, ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore or {}
	local r = workspace:Raycast(p + V(0, 8, 0), V(0, -40, 0), params)
	if not r then r = workspace:Raycast(V(p.X, p.Y + 400, p.Z), V(0, -900, 0), params) end
	return r and r.Position or p
end
local startTime = os.clock()

local adminCars = workspace:FindFirstChild("AdminCars") or Instance.new("Folder")
adminCars.Name = "AdminCars"
adminCars.Parent = workspace

local function carList()
	local t = {}
	for _, c in game.ServerStorage:WaitForChild("TestCars"):GetChildren() do
		table.insert(t, { name = c.Name, class = c:GetAttribute("LicenceClass"), transmission = c:GetAttribute("Transmission"), top = c:GetAttribute("MaxSpeed") })
	end
	table.sort(t, function(a, b) return a.name < b.name end)
	return t
end

local function spawnCar(player, templateName)
	local template = game.ServerStorage.TestCars:FindFirstChild(templateName)
	if not template then return false, "No such car" end
	local old = adminCars:FindFirstChild("AdminCar_" .. player.Name)
	local char, hum = unseat(player)
	if old then old:Destroy() end
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or not hum then return false, "No character" end
	-- put the car on the ground a little in front of the player
	local look = V(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = look.Magnitude > 0.1 and look.Unit or V(0, 0, -1)
	local at = root.Position + look * 10
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, adminCars }
	local hit = workspace:Raycast(at + V(0, 20, 0), V(0, -60, 0), params)
	local groundY = hit and hit.Position.Y or 0.2
	local car = template:Clone()
	car.Name = "AdminCar_" .. player.Name
	car:SetAttribute("TestCar", nil)
	local sign = car:FindFirstChild("TestSign")
	if sign then sign:Destroy() end
	local pos = V(at.X, groundY + 1.82, at.Z)
	car:PivotTo(CFrame.lookAt(pos, pos + look))
	car:SetAttribute("HomeCFrame", car:GetPivot())
	car.Parent = adminCars
	CollectionService:AddTag(car, "Car")
	task.wait(0.4)
	car.DriverSeat:Sit(hum)
	return true, "Spawned " .. templateName
end

---------------------------------------------------------------- money, XP and cars (20 Nov, creator)
local Catalogue = require(ReplicatedStorage.CarSystem:WaitForChild("CarCatalogue"))
local Progression = require(game.ServerStorage:WaitForChild("Progression"))
local CLASS_ORDER = { C1 = 1, C2 = 2, C3 = 3, C4 = 4 }
local function catalogueList()
	local t = {}
	for _, c in Catalogue.Cars do table.insert(t, { id = c.id, name = c.name, class = c.class, kind = c.kind, price = c.price }) end
	table.sort(t, function(a, b)
		local ca, cb = CLASS_ORDER[a.class] or 9, CLASS_ORDER[b.class] or 9
		if ca ~= cb then return ca < cb end
		return (a.price or 0) < (b.price or 0)
	end)
	return t
end
local function setOwned(target, set)
	local list = {}
	for id in set do if Catalogue.ById[id] then table.insert(list, id) end end
	table.sort(list)
	target:SetAttribute("OwnedCars", table.concat(list, ","))
end
local function money(n)
	local s = tostring(math.floor(n))
	repeat local k; s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
	return "$" .. s
end
-- the car the target is driving / has out, if it's one of these ids
local function putAwayCar(target, ids)
	local pc = workspace:FindFirstChild("PlayerCars")
	local car = pc and pc:FindFirstChild("PlayerCar_" .. target.Name)
	if car and ids[car:GetAttribute("PlayerCarId") or ""] and not car:GetAttribute("TestDrive") then
		unseat(target)
		car:Destroy()
	end
end
local function announceText(player, text)
	if typeof(text) ~= "string" then return nil end
	text = text:sub(1, 120)
	if text:gsub("%s", "") == "" then return nil end
	local ok, filtered = pcall(function()
		return game:GetService("TextService"):FilterStringAsync(text, player.UserId):GetNonChatStringForBroadcastAsync()
	end)
	return ok and filtered or nil
end

-- (3 Dec, creator: the panel showed "C1_A, C1_M") plain names: one per class, e.g. "C1, C2, B1"
local function plainLicences(s)
	local seen, out = {}, {}
	for id in string.gmatch(s or "", "[^,]+") do
		local l = Licences.ById[id]
		local label = l and (l.vehicle == "Car" and l.class or l.name) or (id:gsub("_[AM]$", ""))
		if not seen[label] then seen[label] = true; table.insert(out, label) end
	end
	table.sort(out)
	return table.concat(out, ", ")
end

---------------------------------------------------------------- panel data
local function panelData(player)
	local tests = {}
	for _, l in Licences.List do
		if l.vehicle == "Car" and not l.alias then table.insert(tests, { id = l.id, name = l.name }) end
	end
	local players = {}
	for _, p in Players:GetPlayers() do
		table.insert(players, { name = p.Name, display = p.DisplayName, licences = plainLicences(p:GetAttribute("Licences")), owner = isOwner(p), admin = isAdmin(p), me = p == player,
			money = p:GetAttribute("Money") or 0, xp = p:GetAttribute("XP") or 0, level = p:GetAttribute("Level") or 1, owned = p:GetAttribute("OwnedCars") or "",
			ownedBikes = p:GetAttribute("OwnedBikes") or "" })
	end
	local ai, peds = 0, 0
	local tc = workspace:FindFirstChild("TrafficCars")
	if tc then ai = #tc:GetChildren() end
	local pf = workspace:FindFirstChild("Pedestrians")
	if pf then peds = #pf:GetChildren() end
	local list = {}
	for id, name in admins do table.insert(list, { id = id, name = name }) end
	return {
		isAdmin = true, isOwner = isOwner(player), full = true, tests = tests, cars = carList(), players = players,
		admins = list, saveWorks = saveWorks, spots = SPOT_ORDER, places = (function()
			local t = {}
			for _, p in mapPlaces() do table.insert(t, { key = p.key, label = p.label, group = p.group }) end
			return t
		end)(), catalogue = catalogueList(),
		bikes = (function()
			local bf = game.ServerStorage:FindFirstChild("BikeAdmin")
			local ok2, l = pcall(function() return bf and bf:Invoke("List") end)
			return ok2 and l or {}
		end)(),
		traffic = workspace:GetAttribute("TrafficLevel") or "Medium",
		stats = { players = #Players:GetPlayers(), aiCars = ai, pedestrians = peds, uptime = math.floor(os.clock() - startTime), heartbeat = math.floor(workspace:GetRealPhysicsFPS()) },
	}
end

---------------------------------------------------------------- requests from the panel
local function handle(player, action, a, b)
	if not isAdmin(player) then return { isAdmin = false } end -- everyone else gets nothing
	local ok, msg = true, nil
	if action == "Check" then
		return panelData(player)
	elseif action == "StartTest" then
		unseat(player)
		ok, msg = testHook:Invoke("Start", player, a)
		msg = msg or (ok and "Test started" or "Couldn't start")
	elseif action == "EndTest" then
		ok, msg = testHook:Invoke("End", player)
		msg = msg or "Test ended"
	elseif action == "Grant" or action == "Clear" then
		local target = findPlayer(a) or player
		if action == "Clear" then
			ok, msg = testHook:Invoke("Clear", target)
		elseif b == "ALL" then
			ok, msg = testHook:Invoke("GrantAll", target)
		else
			ok, msg = testHook:Invoke("Grant", target, b)
		end
		local lic = target:GetAttribute("Licences") or ""
		if ok then msg = target.Name .. ": " .. (lic ~= "" and plainLicences(lic) or "no licences") end
	elseif action == "Teleport" or action == "TeleportXZ" then
		-- where to
		local cf
		local char = player.Character
		if action == "TeleportXZ" then
			local x, z = tonumber(a), tonumber(b)
			if x and z and math.abs(x) < 20000 and math.abs(z) < 20000 then
				local g = groundAt(V(x, 300, z), { char })
				cf = CFrame.new(g + V(0, 4, 0))
			end
		elseif SPOTS[a] then
			cf = SPOTS[a]
		elseif typeof(a) == "string" and a:sub(1, 3) == "MP:" then
			for _, p in mapPlaces() do
				if p.key == a then cf = CFrame.new(groundAt(p.pos, { char }) + V(0, 4, 0)) end
			end
		end
		if not cf or not char then
			ok, msg = false, "Unknown place"
		else
			-- driving? take the car with you
			local hum = char:FindFirstChildOfClass("Humanoid")
			local car = hum and hum.SeatPart and hum.SeatPart:IsA("VehicleSeat") and hum.SeatPart.Parent
			if car and car:IsA("Model") and car.PrimaryPart and not car:GetAttribute("InTest") then
				local look = car:GetPivot().LookVector * V(1, 0, 1)
				look = look.Magnitude > 0.1 and look.Unit or V(0, 0, -1)
				local p = cf.Position + V(0, 1, 0)
				car:PivotTo(CFrame.lookAt(p, p + look))
				for _, d in car:GetDescendants() do if d:IsA("BasePart") then d.AssemblyLinearVelocity = Vector3.zero; d.AssemblyAngularVelocity = Vector3.zero end end
				msg = "Teleported (with your car)"
			else
				unseat(player)
				char:PivotTo(cf)
				msg = "Teleported"
			end
		end
	elseif action == "Money" or action == "GiveXP" or action == "GiveCar" or action == "TakeCar" or action == "Announce" then
		-- the money / cars / announcement buttons: the owner and every admin (29 Nov; was owner only)
		local target = action ~= "Announce" and (findPlayer(a) or player)
		if action == "Money" then
			local mode, amount = typeof(b) == "table" and b.mode, typeof(b) == "table" and tonumber(b.amount)
			if not amount or amount < 0 or amount > 1e10 then
				ok, msg = false, "Type an amount first"
			else
				amount = math.floor(amount)
				local now = target:GetAttribute("Money") or 0
				local new = mode == "give" and now + amount or mode == "take" and math.max(0, now - amount) or mode == "set" and amount or nil
				if not new then ok, msg = false, "Unknown money action" else
					target:SetAttribute("Money", new)
					msg = target.Name .. ": " .. money(now) .. " -> " .. money(new)
				end
			end
		elseif action == "GiveXP" then
			local n = tonumber(b)
			if not n or n <= 0 or n > 1e7 then ok, msg = false, "Type an amount first" else
				local before = target:GetAttribute("XP") or 0
				-- add all but 1 directly, then 1 through Progression so the level / title update (and level-up shows)
				target:SetAttribute("XP", before + math.floor(n) - 1)
				pcall(Progression.addXP, target, 1)
				msg = target.Name .. ": +" .. math.floor(n) .. " XP"
			end
		elseif action == "GiveCar" or action == "TakeCar" then
			local set = Catalogue.owned(target:GetAttribute("OwnedCars"))
			if b == "ALL" then
				if action == "GiveCar" then
					for _, c in Catalogue.Cars do set[c.id] = true end
					msg = target.Name .. " now owns every car"
				else
					putAwayCar(target, set)
					set = {}
					msg = "Took every car from " .. target.Name
				end
			elseif typeof(b) == "string" and Catalogue.ById[b] then
				if action == "GiveCar" then
					set[b] = true
					msg = "Gave " .. Catalogue.ById[b].name .. " to " .. target.Name
				else
					putAwayCar(target, { [b] = true })
					set[b] = nil
					msg = "Took " .. Catalogue.ById[b].name .. " from " .. target.Name
				end
			else
				ok, msg = false, "Unknown car"
			end
			if ok ~= false then setOwned(target, set) end
		elseif action == "Announce" then
			local text = announceText(player, a)
			if not text then ok, msg = false, "Type a message first (or it couldn't be checked)" else
				local tl = ReplicatedStorage:FindFirstChild("TownLife")
				if tl then tl:FireAllClients("Toast", { icon = "📢", title = "Announcement", text = text, time = 4 }) end
				msg = "Sent to everyone: " .. text
			end
		end
	elseif action == "Respawn" or action == "ToSpawn" or action == "FreeTestDrive" then
		local target = findPlayer(a) or player
		if action == "Respawn" then
			target:LoadCharacter()
			msg = "Respawned " .. target.Name
		elseif action == "ToSpawn" then
			local char = unseat(target)
			if char then char:PivotTo(SPOTS.SpawnPlaza); msg = "Sent " .. target.Name .. " to the spawn" else ok, msg = false, "No character" end
		else
			target:SetAttribute("TestDriveDay", nil)
			msg = target.Name .. " can take another free test drive today"
		end
	elseif action == "SpawnCar" then
		ok, msg = spawnCar(player, a)
	elseif action == "SpawnBike" or action == "GiveBike" or action == "TakeBike" then
		-- (4 Dec, creator) bikes: admins only for now; an admin can give one to any player (BikeServer)
		local bf = game.ServerStorage:FindFirstChild("BikeAdmin")
		if not bf then
			ok, msg = false, "Bikes aren't ready yet"
		elseif action == "SpawnBike" then
			ok, msg = bf:Invoke("Spawn", player, a)
		else
			ok, msg = bf:Invoke(action == "GiveBike" and "Give" or "Take", findPlayer(a) or player, b)
		end
	elseif action == "Traffic" then
		if a == "Off" or a == "Low" or a == "Medium" or a == "High" then
			workspace:SetAttribute("TrafficLevel", a)
			msg = "AI traffic for this server: " .. a
		else
			ok, msg = false, "Unknown traffic level"
		end
	elseif action == "GoTo" or action == "Bring" then
		local target = findPlayer(a)
		if not target or target == player then
			ok, msg = false, "Pick another player first"
		else
			local mover, to = player, target
			if action == "Bring" then mover, to = target, player end
			local dest = to.Character and to.Character:FindFirstChild("HumanoidRootPart")
			local char = unseat(mover)
			if dest and char then
				char:PivotTo(dest.CFrame * CFrame.new(4, 2, 0))
				msg = action == "GoTo" and ("Went to " .. target.Name) or ("Brought " .. target.Name)
			else
				ok, msg = false, "That player has no character right now"
			end
		end
	elseif action == "Kick" then
		local target = findPlayer(a)
		if not target or target == player then
			ok, msg = false, "Pick another player first"
		elseif isOwner(target) or (isAdmin(target) and not isOwner(player)) then
			ok, msg = false, "You can't kick " .. target.Name
		else
			local n = target.Name
			target:Kick("You were removed from this server by an admin.")
			msg = "Kicked " .. n
		end
	elseif action == "FlipCar" then
		local _, hum = player.Character, player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local car = hum and hum.SeatPart and hum.SeatPart:FindFirstAncestorWhichIsA("Model")
		while car and not car:FindFirstChild("Chassis") do car = car:FindFirstAncestorWhichIsA("Model") end
		car = car or adminCars:FindFirstChild("AdminCar_" .. player.Name)
		if car then
			local cf = car:GetPivot()
			local look = V(cf.LookVector.X, 0, cf.LookVector.Z)
			look = look.Magnitude > 0.1 and look.Unit or V(0, 0, -1)
			local p = cf.Position + V(0, 4, 0)
			car:PivotTo(CFrame.lookAt(p, p + look))
			for _, d in car:GetDescendants() do if d:IsA("BasePart") then d.AssemblyLinearVelocity = Vector3.zero; d.AssemblyAngularVelocity = Vector3.zero end end
			msg = "Car put upright"
		else
			ok, msg = false, "Sit in a car first"
		end
	elseif action == "ClearTraffic" then
		local tc = workspace:FindFirstChild("TrafficCars")
		local n = 0
		if tc then for _, c in tc:GetChildren() do c:Destroy(); n += 1 end end
		msg = "Removed " .. n .. " AI cars (new ones will drive in)"
	elseif action == "Stats" then
		msg = "Stats updated"
	elseif action == "RemoveCar" then
		local c = adminCars:FindFirstChild("AdminCar_" .. player.Name)
		if c then unseat(player); c:Destroy(); msg = "Car removed" else ok, msg = false, "You have no spawned car" end
	elseif action == "AddAdmin" or action == "RemoveAdmin" then
		if not isOwner(player) then return { ok = false, message = "Only the owner can change admins", data = panelData(player) } end
		if action == "AddAdmin" then
			local target = findPlayer(a)
			local id, name
			if target then
				id, name = target.UserId, target.Name
			else
				local got, uid = pcall(function() return Players:GetUserIdFromNameAsync(a) end)
				if got and uid then id, name = uid, a end
			end
			if not id then
				ok, msg = false, "No Roblox user called " .. tostring(a)
			else
				admins[tostring(id)] = name
				local saved = saveAdmins()
				local online = Players:GetPlayerByUserId(id)
				if online then markAdmin(online) end
				msg = name .. " is now an admin" .. (saved and "" or " (NOT saved - API access is off, only lasts this session)")
			end
		else
			-- remove by user id (list buttons) or by typed username
			local key = admins[tostring(a)] and tostring(a) or nil
			if not key and typeof(a) == "string" then
				for id, n in admins do if n:lower() == a:lower() then key = id end end
			end
			if not key then
				ok, msg = false, tostring(a) .. " isn't an admin"
			else
				local name = admins[key]
				admins[key] = nil
				local saved = saveAdmins()
				local online = Players:GetPlayerByUserId(tonumber(key))
				if online then
					online:SetAttribute("IsAdmin", nil)
					if online.UserId ~= ownerId then online:SetAttribute("TestDriveAll", nil) end
				end
				msg = tostring(name) .. " is no longer an admin" .. (saved and "" or " (not saved)")
				-- (if they have the panel open, every button now answers "No permission")
			end
		end
	else
		ok, msg = false, "Unknown action"
	end
	return { ok = ok ~= false, message = msg, data = panelData(player) }
end
-- (24 Nov) an error in one button used to come back to the panel as "No permission" (or nothing at all).
-- Now it says what went wrong, and the full error goes to the server log (F9 > Server).
remote.OnServerInvoke = function(player, action, a, b)
	local ok, res = pcall(handle, player, action, a, b)
	if ok then return res end
	warn("AdminServer: " .. tostring(action) .. " failed for " .. player.Name .. ": " .. tostring(res))
	if not isAdmin(player) then return { isAdmin = false } end
	local okData, data = pcall(panelData, player)
	return { ok = false, isAdmin = true, message = "That didn't work: " .. tostring(res):gsub("^.-:%d+: ", ""):sub(1, 90), data = okData and data or nil }
end
print("AdminServer: ready (owner user id " .. tostring(ownerId) .. ")")

Players.PlayerRemoving:Connect(function(player)
	local c = adminCars:FindFirstChild("AdminCar_" .. player.Name)
	if c then c:Destroy() end
end)