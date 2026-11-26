-- PlayerCarServer: cars players own (CarCatalogue).
--   * Starter cars: a new driver picks ONE free car at the driving centre lot.
--   * Exclusive cars: unlocked by a hard challenge + the right licence class.
--   * Owned cars (saved in the "OwnedCars" attribute) are brought out from the lot's collection bays, or
--     next to you from the My Cars screen. One car out at a time; it goes away when you leave.
-- Driving your own car needs the licence for its class.
-- Models: ServerStorage.PlayerCars.<id>, stored with their ground point at the origin facing -Z.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local CarSystem = ReplicatedStorage:WaitForChild("CarSystem")
local Catalogue = require(CarSystem:WaitForChild("CarCatalogue"))
local Paints = require(CarSystem:WaitForChild("PaintColours"))
local CarLooks = require(CarSystem:WaitForChild("CarLooks")) -- (24 Nov) rims, underglow, tint, plate (tuning shop part 2)
local TextService = game:GetService("TextService")
-- number plates are filtered by Roblox every time before anyone sees them; "" if filtering fails or hides anything
local function filterPlate(player, text)
	text = CarLooks.cleanPlate(text)
	if text == "" then return "" end
	local ok, out = pcall(function()
		return TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat):GetNonChatStringForBroadcastAsync()
	 end)
	if not ok or type(out) ~= "string" or out ~= text then return "" end
	return out
end
local Tuning = require(CarSystem:WaitForChild("Tuning")) -- (24 Nov) performance upgrades (tuning shop)
local HttpService = game:GetService("HttpService")
local TEST_SECONDS = 300 -- dealership test drives (5 minutes, one a day: the plan agreed with the creator)
local CASHIER_RANGE = 24 -- buying happens at the dealership cashier
local MODELS = ServerStorage:WaitForChild("PlayerCars")
local V = Vector3.new

local remote = Instance.new("RemoteFunction")
remote.Name = "PlayerCars"
remote.Parent = CarSystem
local msg = Instance.new("RemoteEvent")
msg.Name = "PlayerCarsMessage"
msg.Parent = CarSystem

local folder = workspace:FindFirstChild("PlayerCars") or Instance.new("Folder")
folder.Name = "PlayerCars"
folder.Parent = workspace

local site = workspace:WaitForChild("Town"):WaitForChild("DrivingCentre"):WaitForChild("Site")
local lot = site:WaitForChild("CarLot", 30)
local LOT_CENTRE = V(-75, 0, -1630)

local function tell(player, text) msg:FireClient(player, text) end
local function ready(player) return player:GetAttribute("DataStatus") ~= nil end

local function setOwned(player, set)
	local list = {}
	for id in set do if Catalogue.ById[id] then table.insert(list, id) end end
	table.sort(list)
	player:SetAttribute("OwnedCars", table.concat(list, ","))
end

local function carOf(player) return folder:FindFirstChild("PlayerCar_" .. player.Name) end

local function inTest(player)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	local car = seat and seat:FindFirstAncestorWhichIsA("Model")
	return car and car:GetAttribute("InTest") == true
end

---------------------------------------------------------------- finding room for a car
local function carsIn()
	local t = { folder }
	for _, n in { "Cars", "AdminCars", "TrafficCars" } do
		if workspace:FindFirstChild(n) then table.insert(t, workspace[n]) end
	end
	return t
end

-- is a car-sized box at this ground CFrame free of other cars (and, away from the lot, of walls)?
local function roomAt(cf, size, strict)
	local p = OverlapParams.new()
	p.FilterType = Enum.RaycastFilterType.Include
	p.FilterDescendantsInstances = carsIn()
	local box = cf * CFrame.new(0, 2.6, 0)
	if #workspace:GetPartBoundsInBox(box, V(size.X, 3.4, size.Z), p) > 0 then return false end
	if strict then
		local q = OverlapParams.new()
		q.FilterType = Enum.RaycastFilterType.Exclude
		local ex = { workspace.Terrain }
		for _, pl in Players:GetPlayers() do if pl.Character then table.insert(ex, pl.Character) end end
		q.FilterDescendantsInstances = ex
		q.RespectCanCollide = true
		for _, hit in workspace:GetPartBoundsInBox(cf * CFrame.new(0, 2.9, 0), V(size.X, 4, size.Z), q) do
			if hit.Position.Y + hit.Size.Y / 2 > cf.Y + 1.1 then return false end
		end
	end
	return true
end

local function freeBay(size)
	if not lot or not lot:FindFirstChild("CollectionBays") then return nil end
	local bays = lot.CollectionBays:GetChildren()
	table.sort(bays, function(a, b) return (a:GetAttribute("Bay") or 0) > (b:GetAttribute("Bay") or 0) end)
	for _, b in bays do
		-- cars wait facing the aisle (north), ready to drive out
		local at = V(b.Position.X, 0.2, b.Position.Z)
		local cf = CFrame.lookAt(at, at + V(0, 0, -1))
		if roomAt(cf, V(math.min(size.X, b.Size.X), 0, math.min(size.Z, 18)), false) then return cf end
	end
	return nil
end

-- a spot on the ground just ahead of / beside the player
local function spotNear(player, size)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local look = V(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = look.Magnitude > 0.1 and look.Unit or V(0, 0, -1)
	local side = look:Cross(V(0, 1, 0))
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { player.Character, folder }
	for _, off in { look * 12, look * 12 + side * 9, look * 12 - side * 9, side * 10, -side * 10, -look * 12, look * 22 } do
		local at = root.Position + off
		local hit = workspace:Raycast(at + V(0, 12, 0), V(0, -40, 0), rp)
		if hit and hit.Normal.Y > 0.9 and math.abs(hit.Position.Y - (root.Position.Y - 3)) < 6 then
			local g = hit.Position
			local cf = CFrame.lookAt(g, g + look)
			if roomAt(cf, size, true) then return cf end
		end
	end
	return nil
end

---------------------------------------------------------------- bringing a car out
local lastSpawn = {}

-- the game's creator (and Studio tests) may test-drive every catalogue car, owned or not
local function isCreator(player)
	if game:GetService("RunService"):IsStudio() then return true end
	if game.CreatorType == Enum.CreatorType.User then return player.UserId == game.CreatorId end
	local ok, rank = pcall(function() return player:GetRankInGroup(game.CreatorId) end)
	return ok and rank >= 254
end
Players.PlayerAdded:Connect(function(p) if isCreator(p) then p:SetAttribute("TestDriveAll", true) end end)
for _, p in Players:GetPlayers() do if isCreator(p) then p:SetAttribute("TestDriveAll", true) end end

-- saved paint colours: { [carId] = colour key }
local function paintsOf(player)
	local ok, t = pcall(function() return HttpService:JSONDecode(player:GetAttribute("CarPaints") or "{}") end)
	return (ok and type(t) == "table") and t or {}
end

-- the dealership's test-drive start spot (forecourt, facing the way out)
local function testDriveSpot()
	local d = workspace:FindFirstChild("Town") and workspace.Town:FindFirstChild("Dealership")
	local s = d and d:FindFirstChild("Ground") and d.Ground:FindFirstChild("TestDriveSpot")
	if not s then return nil end
	local at = Vector3.new(s.Position.X, 0.2, s.Position.Z)
	return CFrame.lookAt(at, at + (s:GetAttribute("Face") or Vector3.new(1, 0, 0)))
end

local tasteReturn = {} -- [player] = the car to give back when the supercar taste ends
local function bringOut(player, id, where, test, anyLicence)
	local info = Catalogue.ById[id]
	local src = MODELS:FindFirstChild(id)
	if not info or not src then return false, "That car isn't ready yet." end
	if not test and not Catalogue.owned(player:GetAttribute("OwnedCars"))[id] and not isCreator(player) then return false, "You don't own this car yet." end
	-- (2026-11-17, first minute) learners may drive their free starter car (C1) before passing C1, so a new player
	-- is driving within seconds of joining (to the Driving Centre for the C1 test)
	local learner = (info.kind == "Starter" and info.class == "C1") or anyLicence == true
	if not learner and not Catalogue.hasLicence(player:GetAttribute("Licences"), info.class, src:GetAttribute("Transmission")) then
		return false, "You need a " .. info.class .. " licence first."
	end
	if inTest(player) then return false, "Finish your test first." end
	if lastSpawn[player] and os.clock() - lastSpawn[player] < 4 then return false, "Wait a moment..." end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false, "Try again in a moment." end
	local size = src:GetAttribute("FootSize") or V(8.6, 6, 20)
	-- the old car goes first (so its space can be reused)
	local old = carOf(player)
	if old then
		if hum.SeatPart and hum.SeatPart:IsDescendantOf(old) then hum.Sit = false; hum.Jump = true; task.wait(0.15) end
		old:Destroy()
	end
	local cf
	local root = player.Character:FindFirstChild("HumanoidRootPart")
	local nearLot = root and (V(root.Position.X, 0, root.Position.Z) - LOT_CENTRE).Magnitude < 160
	if where == "dealer" then
		local s = testDriveSpot()
		if s and roomAt(s, size, false) then cf = s end
	end
	-- round 46: the Auto Vault brings your car down onto its platform (the vault script checks the platform is clear)
	if where == "vault" then
		local spot = CollectionService:GetTagged("HC_VaultSpot")[1]
		if spot then
			local g = spot.Position + V(0, spot.Size.Y / 2, 0)
			cf = CFrame.lookAt(g, g + spot.CFrame.LookVector * V(1, 0, 1))
		else
			return false, "The vault is closed."
		end
	end
	-- (2026-11-17) the free-car pickup bays on the dealership forecourt, by the spawn
	if where == "pickup" then
		local f = workspace.Town:FindFirstChild("Dealership") and workspace.Town.Dealership:FindFirstChild("StarterPickup")
		for _, p in (f and f:GetChildren() or {}) do
			if p.Name == "PickupSpot" then
				local c = CFrame.lookAt(p.Position, p.Position + p.CFrame.LookVector * V(1, 0, 1))
				if roomAt(c, size, false) then cf = c break end
			end
		end
	end
	if not cf and (where == "lot" or nearLot) then cf = freeBay(size) end
	if not cf then cf = spotNear(player, size) end
	if not cf then return false, "No room here. Try an open road." end
	if hum.SeatPart then hum.Sit = false; hum.Jump = true; task.wait(0.15) end
	local car = src:Clone()
	car.Name = "PlayerCar_" .. player.Name
	car:SetAttribute("OwnerUserId", player.UserId)
	car:SetAttribute("PlayerCarId", id)
	car:SetAttribute("HomeCFrame", nil)
	car:PivotTo(cf * src:GetPivot())
	car:SetAttribute("HomeCFrame", car:GetPivot())
	-- the player's own paint colour (paint shop)
	local pk = not test and paintsOf(player)[id]
	if pk and Paints.ByKey[pk] then Paints.apply(car, Paints.ByKey[pk].color) end
	-- (24 Nov) the player's upgrades for this car (never on test drives or the supercar taste)
	if not test then Tuning.apply(car, id, Tuning.of(player, id)) end
	-- (24 Nov) the player's looks for this car; the plate text is filtered first, so it's put on a moment later
	if not test then
		local tune = Tuning.of(player, id)
		CarLooks.apply(car, tune, "")
		local want = CarLooks.of(tune).P
		if want ~= "" then
			task.spawn(function()
				local shown = filterPlate(player, want)
				-- the filter can answer before the car is in the world, so wait for that (max 3 s)
				local t0 = os.clock()
				while not car.Parent and os.clock() - t0 < 3 do task.wait(0.1) end
				if shown ~= "" and car.Parent then CarLooks.apply(car, tune, shown) end
			end)
		end
	end
	if test then
		car:SetAttribute("TestDrive", true)
		player:SetAttribute("TestDriveEnds", os.time() + TEST_SECONDS)
		player:SetAttribute("TestDriveCar", info.name)
	else
		player:SetAttribute("TestDriveEnds", nil)
	end
	car.Parent = folder
	if not CollectionService:HasTag(car, "Car") then CollectionService:AddTag(car, "Car") end
	lastSpawn[player] = os.clock()
	task.delay(0.5, function()
		local seat = car.Parent and car:FindFirstChild("DriverSeat")
		if seat and hum.Parent and not seat.Occupant then seat:Sit(hum) end
	end)
	if test then return true, "Test drive: enjoy the " .. info.name .. " for 5 minutes!" end
	return true, "Here's your " .. info.name .. "!"
end

---------------------------------------------------------------- the dealership (Workspace.Town.Dealership)
-- rules (round 32, the plan agreed on 2026-11-08): a car needs the licence for its class to test drive or buy;
-- one free 5-minute test drive a day (saved: TestDriveDay); buying is done at the cashier.
-- (The creator skips the licence and daily limits, except while the server player attribute DealerRulesTest is set.)
local function dealerFree(player) return isCreator(player) and not player:GetAttribute("DealerRulesTest") end
local function licensed(player, id)
	local info = Catalogue.ById[id]
	local src = MODELS:FindFirstChild(id)
	return dealerFree(player) or Catalogue.hasLicence(player:GetAttribute("Licences"), info.class, src and src:GetAttribute("Transmission"))
end
local function today() return os.time() // 86400 end
local function atCashier(player)
	local c = workspace.Town:FindFirstChild("Dealership") and workspace.Town.Dealership:FindFirstChild("Cashier")
	local point = c and c:FindFirstChild("CashierPoint")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return point and root and (root.Position - point.Position).Magnitude <= CASHIER_RANGE
end
local lastMenuBuy = {}
local function buy(player, id, fromMenu)
	local info = Catalogue.ById[id]
	if not info or info.kind ~= "Dealer" or not info.price then return false, "This car isn't for sale." end
	if not ready(player) then return false, "Loading your save..." end
	local owned = Catalogue.owned(player:GetAttribute("OwnedCars"))
	if owned[id] then return false, "You already own the " .. info.name .. "." end
	-- (22 Nov, creator) every class can be bought from the My Cars shop, anywhere; the cashier still works too
	if fromMenu then
		if lastMenuBuy[player] and os.clock() - lastMenuBuy[player] < 1.5 then return false, "One moment..." end
		lastMenuBuy[player] = os.clock()
	elseif not atCashier(player) then
		return false, "Pay at the cashier, by the dealership entrance."
	end
	if not licensed(player, id) then return false, "You need a " .. info.class .. " licence to buy this car." end
	local money = player:GetAttribute("Money") or 0
	if money < info.price then
		local short = tostring(math.floor(info.price - money)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
		return false, "You need $" .. short .. " more."
	end
	player:SetAttribute("Money", money - info.price)
	owned[id] = true
	setOwned(player, owned)
	local ev = ServerStorage:FindFirstChild("CarBought")
	if ev then ev:Fire(player, id) end
	return true, "The " .. info.name .. " is yours! Find it in My Cars."
end

local function testDrive(player, id)
	local info = Catalogue.ById[id]
	if not info or info.kind ~= "Dealer" then return false, "No test drives for this car." end
	if not ready(player) then return false, "Loading your save..." end
	if not licensed(player, id) then return false, "You need a " .. info.class .. " licence to test drive this car." end
	if not dealerFree(player) and (player:GetAttribute("TestDriveDay") or 0) == today() then
		return false, "You've had today's free test drive. Come back tomorrow!"
	end
	local ok, text = bringOut(player, id, "dealer", true)
	if ok then player:SetAttribute("TestDriveDay", today()) end
	return ok, text
end

-- numbers for the car cards (top speed, acceleration, handling, braking as 0..1 against the other dealer cars,
-- seats, gearbox, engine), put on the picture models in ReplicatedStorage.CarPreviews so the cards can read them
task.spawn(function()
	local previews = ReplicatedStorage:WaitForChild("CarPreviews", 30)
	if not previews then return end
	local EP = require(CarSystem:WaitForChild("EngineProfiles"))
	local raw = {}
	for id, info in Catalogue.ById do
		local m = MODELS:FindFirstChild(id)
		if m and info.kind == "Dealer" then
			local mass, seats = 0, 0
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") and not d.Massless then mass += d:GetMass() end
				if d:IsA("Seat") or d:IsA("VehicleSeat") then seats += 1 end
			end
			mass = math.max(mass, 1)
			local a = function(k, def) return tonumber(m:GetAttribute(k)) or def end
			local tw, wb = a("TrackWidth", 5), a("Wheelbase", 10)
			raw[id] = {
				top = a("MaxSpeed", 120),
				accel = (a("Power", 100000) + a("Torque", 5000) * 10) / mass,
				handle = a("MaxSteerAngle", 40) / 60 + tw / wb + (m:GetAttribute("DriveWheels") == "All" and 0.15 or 0) - a("CarLength", 16) / 80,
				brake = a("BrakeTorque", 3000) / mass,
				seats = math.max(seats, 1),
				gearbox = m:GetAttribute("Transmission") or "Automatic",
				engine = (EP.PROFILES[m:GetAttribute("EngineType") or ""] and m:GetAttribute("EngineType")) or EP.DEFAULT_BY_CLASS[info.class] or "Small",
			}
		end
	end
	local lo, hi = {}, {}
	for _, r in raw do
		for _, k in { "top", "accel", "handle", "brake" } do
			lo[k] = math.min(lo[k] or math.huge, r[k]); hi[k] = math.max(hi[k] or -math.huge, r[k])
		end
	end
	for id, r in raw do
		local pv = previews:FindFirstChild(id)
		if pv then
			pv:SetAttribute("StatTopSpeed", math.floor(r.top + 0.5))
			for k, name in { top = "StatTop", accel = "StatAccel", handle = "StatHandling", brake = "StatBrakes" } do
				local span = math.max(hi[k] - lo[k], 1e-6)
				pv:SetAttribute(name, 0.25 + 0.75 * (r[k] - lo[k]) / span)
			end
			pv:SetAttribute("Seats", r.seats)
			pv:SetAttribute("Gearbox", r.gearbox)
			pv:SetAttribute("Engine", r.engine)
		end
	end
end)

-- paint the car you're sitting in (it has to be in the paint shop's bay)
local function paint(player, key)
	local c = Paints.ByKey[key]
	if not c then return false, "Pick a colour." end
	local car = carOf(player)
	if not car or not car.PrimaryPart then return false, "Drive your own car into the paint bay first." end
	if car:GetAttribute("TestDrive") then return false, "You can't paint a test-drive car." end
	local zone = workspace.Town:FindFirstChild("Dealership") and workspace.Town.Dealership:FindFirstChild("PaintShop") and workspace.Town.Dealership.PaintShop:FindFirstChild("PaintZone")
	if zone then
		local l = zone.CFrame:PointToObjectSpace(car.PrimaryPart.Position)
		if math.abs(l.X) > zone.Size.X / 2 + 2 or math.abs(l.Z) > zone.Size.Z / 2 + 2 then return false, "Drive your car into the yellow paint bay first." end
	end
	local vip = player:GetAttribute("VIP") == true
	if c.vip and not vip then return false, "That colour is for VIP players." end
	local cost = vip and 0 or Paints.PRICE
	local money = player:GetAttribute("Money") or 0
	if money < cost then return false, "A new paint job costs $" .. cost .. "." end
	if cost > 0 then player:SetAttribute("Money", money - cost) end
	local id = car:GetAttribute("PlayerCarId")
	local t = paintsOf(player)
	t[id] = key
	player:SetAttribute("CarPaints", HttpService:JSONEncode(t))
	Paints.apply(car, c.color)
	return true, "Fresh paint! Your car is now " .. key:lower() .. "."
end

-- (24 Nov) tuning shop: buy the next level of one upgrade (E/T/G/B) for the car you're sitting in, in the garage bay
local lastTune = {}
local function buyTune(player, part)
	local ok = false
	for _, p in Tuning.PARTS do if p.key == part then ok = true end end
	if not ok then return false, "Pick an upgrade." end
	if lastTune[player] and os.clock() - lastTune[player] < 0.5 then return false, "One moment..." end
	lastTune[player] = os.clock()
	if player:GetAttribute("DataStatus") ~= "Loaded" then return false, "Your progress isn't loaded yet. Try again soon." end
	local car = carOf(player)
	if not car or not car.PrimaryPart then return false, "Drive your own car into the garage bay first." end
	if car:GetAttribute("TestDrive") then return false, "You can't upgrade a test-drive car." end
	local id = car:GetAttribute("PlayerCarId")
	if not id or not (Catalogue.owned(player:GetAttribute("OwnedCars"))[id] or isCreator(player)) then return false, "You can only upgrade your own cars." end
	local zone = workspace.Town:FindFirstChild("Dealership") and workspace.Town.Dealership:FindFirstChild("PaintShop") and workspace.Town.Dealership.PaintShop:FindFirstChild("PaintZone")
	if zone then
		local l = zone.CFrame:PointToObjectSpace(car.PrimaryPart.Position)
		if math.abs(l.X) > zone.Size.X / 2 + 2 or math.abs(l.Z) > zone.Size.Z / 2 + 2 then return false, "Drive your car into the yellow garage bay first." end
	end
	local all = Tuning.decode(player:GetAttribute("CarTunes"))
	local t = Tuning.clean(all[id])
	local level = t[part] + 1
	if level > Tuning.MAX then return false, "That's already maxed out." end
	local price = Tuning.price(id, level)
	local money = player:GetAttribute("Money") or 0
	if money < price then return false, "You need $" .. tostring(price - money) .. " more." end
	player:SetAttribute("Money", money - price)
	t[part] = level
	all[id] = t
	player:SetAttribute("CarTunes", HttpService:JSONEncode(all))
	Tuning.apply(car, id, t)
	local name = part
	for _, p in Tuning.PARTS do if p.key == part then name = p.name end end
	return true, name .. " level " .. level .. " fitted!"
end

-- (24 Nov) tuning shop part 2: looks. arg = "R:3" (rim colour 3), "U:0" (underglow off), "W:2", "P:ABC 123".
-- Going back to standard is free. Same checks as upgrades: own car, in the garage bay, money, rate limit.
local function buyLook(player, arg)
	-- (25 Nov) also X = spoiler, F = glow effect
	local kind, value = string.match(tostring(arg), "^([RUWPSXF]):(.*)$")
	if not kind then return false, "Pick a look." end
	if lastTune[player] and os.clock() - lastTune[player] < 0.5 then return false, "One moment..." end
	lastTune[player] = os.clock()
	if player:GetAttribute("DataStatus") ~= "Loaded" then return false, "Your progress isn't loaded yet. Try again soon." end
	local car = carOf(player)
	if not car or not car.PrimaryPart then return false, "Drive your own car into the garage bay first." end
	if car:GetAttribute("TestDrive") then return false, "You can't change a test-drive car." end
	local id = car:GetAttribute("PlayerCarId")
	if not id or not (Catalogue.owned(player:GetAttribute("OwnedCars"))[id] or isCreator(player)) then return false, "You can only change your own cars." end
	local zone = workspace.Town:FindFirstChild("Dealership") and workspace.Town.Dealership:FindFirstChild("PaintShop") and workspace.Town.Dealership.PaintShop:FindFirstChild("PaintZone")
	if zone then
		local l = zone.CFrame:PointToObjectSpace(car.PrimaryPart.Position)
		if math.abs(l.X) > zone.Size.X / 2 + 2 or math.abs(l.Z) > zone.Size.Z / 2 + 2 then return false, "Drive your car into the yellow garage bay first." end
	end
	local all = Tuning.decode(player:GetAttribute("CarTunes"))
	local t = Tuning.clean(all[id])
	local now = CarLooks.of(t)
	local new, shown
	if kind == "P" then
		new = CarLooks.cleanPlate(value)
		if new ~= "" then
			shown = filterPlate(player, new)
			if shown == "" then return false, "That plate can't be used. Try another." end
		end
	else
		new = math.floor(tonumber(value) or -1)
		local list = kind == "R" and CarLooks.RIMS or kind == "U" and CarLooks.GLOWS or kind == "S" and CarLooks.PLATES
			or kind == "X" and CarLooks.WINGS or kind == "F" and CarLooks.GLOW_FX or CarLooks.TINTS
		if new < 0 or new > #list then return false, "Pick a look." end
		if kind == "F" and now.U == 0 then return false, "Fit an underglow first." end
		if kind == "F" and new == 0 then new = 1 end
		if kind == "R" and list[new] and list[new].vip and player:GetAttribute("VIP") ~= true then return false, "That colour is for VIPs." end
		if list[new] and list[new].pass and not CarLooks.unlocked(player, kind, list[new]) then return false, "Unlock it in the Season Pass first." end
		if kind == "R" and new > 0 and #CarLooks.rims(car) == 0 then return false, "This car's wheels can't be changed." end
	end
	if now[kind] == new or (kind == "F" and new == 1 and now.F == 0) then return false, "Your car already has that." end
	local price = (new == 0 or new == "" or (kind == "F" and new == 1)) and 0 or CarLooks.price(kind, new)
	if kind == "R" and player:GetAttribute("VIP") == true and CarLooks.RIMS[new] and CarLooks.RIMS[new].vip then price = 0 end
	-- Season Pass colours are free to fit once unlocked
	local entry = (kind == "R" and CarLooks.RIMS[new]) or (kind == "U" and CarLooks.GLOWS[new]) or nil
	if entry and entry.pass then price = 0 end
	local money = player:GetAttribute("Money") or 0
	if money < price then return false, "You need $" .. tostring(price - money) .. " more." end
	if price > 0 then player:SetAttribute("Money", money - price) end
	t[kind] = new
	all[id] = t
	player:SetAttribute("CarTunes", HttpService:JSONEncode(all))
	local plate = now.P
	if kind == "P" then plate = shown or "" else plate = plate ~= "" and filterPlate(player, plate) or "" end
	CarLooks.apply(car, t, plate)
	if kind == "X" and new > 0 and not car:FindFirstChild("Spoiler") then
		-- this car's shape has nowhere to put one: give the money back
		t.X = 0 all[id] = t
		player:SetAttribute("CarTunes", HttpService:JSONEncode(all))
		if price > 0 then player:SetAttribute("Money", (player:GetAttribute("Money") or 0) + price) end
		return false, "This car can't take a spoiler."
	end
	if kind == "U" and new == 0 then return true, "Underglow off." end
	if kind == "F" then return true, CarLooks.GLOW_FX[new].name .. " glow on!" end
	if kind == "X" then return true, new == 0 and "Spoiler taken off." or CarLooks.WINGS[new].name .. " fitted!" end
	if new == 0 or new == "" then return true, CarLooks.NAME[kind] .. " back to standard." end
	return true, CarLooks.NAME[kind] .. " fitted!"
end

-- test drives end after TEST_SECONDS, and only then (20 Nov, creator: getting out, resetting the car or
-- respawning must not end it; if you respawn you're put back in the car)
task.spawn(function()
	local outSince = {}
	while true do
		task.wait(1)
		for _, car in folder:GetChildren() do
			if car:GetAttribute("TestDrive") then
				local owner = Players:GetPlayerByUserId(car:GetAttribute("OwnerUserId") or 0)
				local seat = car:FindFirstChild("DriverSeat")
				local ends = owner and owner:GetAttribute("TestDriveEnds") or 0
				if not owner or os.time() >= ends then
					outSince[car] = nil
					local hum = seat and seat.Occupant
					if hum then hum.Sit = false; hum.Jump = true end
					car:Destroy()
					if owner then
						owner:SetAttribute("TestDriveEnds", nil)
						local back = tasteReturn[owner]
						tasteReturn[owner] = nil
						if back then
							tell(owner, "That was a supercar! Pass C4 to own one. Here's your car back.")
							task.delay(1, function() if owner.Parent then lastSpawn[owner] = nil; bringOut(owner, back) end end)
						else
							tell(owner, "Test drive over. Like it? Buy it at the dealership!")
						end
					end
				end
			end
		end
		for car in outSince do if not car.Parent then outSince[car] = nil end end
	end
end)
local function reseatTestDrive(player, char)
	task.wait(1.5)
	local ends = player:GetAttribute("TestDriveEnds")
	if not ends or os.time() >= ends then return end
	local car = carOf(player)
	local seat = car and car:GetAttribute("TestDrive") and car:FindFirstChild("DriverSeat")
	local hum = char.Parent and char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not (seat and hum and root) or seat.Occupant then return end
	root.CFrame = seat.CFrame + Vector3.new(0, 3, 0)
	task.wait(0.2)
	if seat.Parent and not seat.Occupant and hum.Health > 0 then seat:Sit(hum) end
end
local function hookTestReseat(p) p.CharacterAdded:Connect(function(c) task.spawn(reseatTestDrive, p, c) end) end
Players.PlayerAdded:Connect(hookTestReseat)
for _, p in Players:GetPlayers() do hookTestReseat(p) end

---------------------------------------------------------------- claiming
local function claim(player, id)
	local info = Catalogue.ById[id]
	if not info then return false, "Unknown car." end
	if not ready(player) then return false, "Loading your save..." end
	local owned = Catalogue.owned(player:GetAttribute("OwnedCars"))
	if owned[id] then return false, "You already own this car." end
	if info.kind == "Starter" then
		if Catalogue.hasStarter(player:GetAttribute("OwnedCars")) then return false, "You already picked a starter car." end
	elseif info.kind == "Exclusive" then
		if not Catalogue.challengeDone(player, info) then
			return false, info.task .. " (" .. Catalogue.progressText(player, info) .. ")"
		end
		local src = MODELS:FindFirstChild(id)
		if not Catalogue.hasLicence(player:GetAttribute("Licences"), info.class, src and src:GetAttribute("Transmission")) then
			return false, "You need a " .. info.class .. " licence first."
		end
	else
		return false, "This car isn't available here."
	end
	owned[id] = true
	setOwned(player, owned)
	if info.kind == "Exclusive" then
		pcall(function() require(ServerStorage:WaitForChild("Progression")).reward(player, { xp = 250, reason = "Exclusive car", quiet = true }) end)
	end
	return true, info.name .. " is yours!"
end

-- one tap on a lot car: claim it, or bring it out if it's already yours
local function lotAction(player, id)
	local owned = Catalogue.owned(player:GetAttribute("OwnedCars"))
	if owned[id] then return bringOut(player, id, "lot") end
	local ok, text = claim(player, id)
	if ok then
		local info = Catalogue.ById[id]
		local src = MODELS:FindFirstChild(id)
		if Catalogue.hasLicence(player:GetAttribute("Licences"), info.class, src and src:GetAttribute("Transmission")) then
			tell(player, text)
			return bringOut(player, id, "lot")
		end
		return true, text .. " Pass your " .. info.class .. " test to drive it."
	end
	return ok, text
end

remote.OnServerInvoke = function(player, action, id)
	if type(action) ~= "string" then return false, "" end
	if action == "List" then return player:GetAttribute("OwnedCars") or "" end
	if type(id) ~= "string" then return false, "" end
	if action == "Drive" then return bringOut(player, id, "here") end
	-- (2026-11-17) the free-car kiosk at the spawn: claim a starter car (if needed) and bring it to the pickup bays
	if action == "StarterPick" then
		local info = Catalogue.ById[id]
		if not info or info.kind ~= "Starter" then return false, "Pick one of the starter cars." end
		local owned = Catalogue.owned(player:GetAttribute("OwnedCars"))
		if not owned[id] then
			local ok, m = claim(player, id)
			if not ok then return false, m end
		end
		return bringOut(player, id, "pickup")
	end
	if action == "Claim" then return claim(player, id) end
	if action == "Buy" then return buy(player, id) end
	if action == "BuyMenu" then return buy(player, id, true) end
	if action == "TestDrive" then return testDrive(player, id) end
	-- (20 Nov, first minute) the tutorial's free taste of a supercar: once ever, 60 seconds, any licence,
	-- then your own car comes back
	if action == "Taste" then
		if player:GetAttribute("SupercarTaste") == true then return false, "You've had your supercar taste." end
		if player:GetAttribute("OnJob") then return false, "Finish your job first." end
		local old = carOf(player)
		local back = old and not old:GetAttribute("TestDrive") and old:GetAttribute("PlayerCarId")
		local ok, msg = bringOut(player, "RaidenR5", nil, true, true)
		if ok then
			player:SetAttribute("SupercarTaste", true)
			player:SetAttribute("TestDriveEnds", os.time() + 60)
			tasteReturn[player] = back or nil
			return true, "Enjoy the Raiden R5 for 60 seconds! Pass C4 to own one."
		end
		return false, msg
	end
	if action == "Paint" then return paint(player, id) end
	if action == "BuyTune" then return buyTune(player, id) end
	if action == "BuyLook" then return buyLook(player, id) end
	if action == "PutAway" then
		local c = carOf(player)
		if c then c:Destroy() return true, "Car put away." end
		return false, "You have no car out."
	end
	return false, ""
end

---------------------------------------------------------------- the lot's display cars: prompts
local function hookPad(pad)
	local id = pad:GetAttribute("CarId")
	local prompt = pad:FindFirstChild("CarPrompt", true)
	if not id or not prompt then return end
	local busy = {}
	prompt.Triggered:Connect(function(player)
		if busy[player] then return end
		busy[player] = true
		local ok, text = lotAction(player, id)
		if text and text ~= "" then tell(player, text) end
		busy[player] = nil
	end)
end
if lot and lot:FindFirstChild("Pads") then
	for _, pad in lot.Pads:GetChildren() do task.spawn(hookPad, pad) end
end

-- round 46: the Auto Vault (ResidencesInteract) asks for a player's car on its platform
local vaultFn = ServerStorage:FindFirstChild("VaultBringOut") or Instance.new("BindableFunction")
vaultFn.Name = "VaultBringOut"
vaultFn.Parent = ServerStorage
vaultFn.OnInvoke = function(player, id) return bringOut(player, id, "vault") end

Players.PlayerRemoving:Connect(function(player)
	local c = carOf(player)
	if c then c:Destroy() end
	lastSpawn[player] = nil
end)
---------------------------------------------------------------- free cars from other scripts (2026-11-17)
-- ServerStorage.GiveCar:Invoke(player, id) -> true if the car was added (false if already owned).
-- Used by DrivingTestServer: passing the C2 test gives a free Sakuma STR (the early "wow" car).
local giveFn = ServerStorage:FindFirstChild("GiveCar") or Instance.new("BindableFunction")
giveFn.Name = "GiveCar"
giveFn.Parent = ServerStorage
local function giveCar(player, id)
	if not Catalogue.ById[id] then return false end
	local owned = Catalogue.owned(player:GetAttribute("OwnedCars"))
	if owned[id] then return false end
	owned[id] = true
	setOwned(player, owned)
	tell(player, "🎁 A free " .. Catalogue.ById[id].name .. " is yours! Find it in My Cars.")
	return true
end
giveFn.OnInvoke = giveCar
-- catch-up: anyone who already has a C2 licence gets the Sakuma STR once their save has loaded
local function catchUp(player)
	for _ = 1, 60 do
		if not player.Parent then return end
		if ready(player) then break end
		task.wait(1)
	end
	if not ready(player) then return end
	task.wait(2)
	if Catalogue.hasLicence(player:GetAttribute("Licences"), "C2") then giveCar(player, "SakumaSTR") end
end
Players.PlayerAdded:Connect(catchUp)
for _, pl in Players:GetPlayers() do task.spawn(catchUp, pl) end
