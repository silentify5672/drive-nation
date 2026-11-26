-- ResidencesInteract (round 46): Highcrest Residences' two lifts and The Auto Vault.
--   Lifts (tag HC_Elevator, a model with PrimaryPart CarFloor; attribute Stops = "n:localY,..."): stand in the car and
--   pick a floor on the panel (StarterPlayerScripts.ResidencesClient), or press "Call lift" at a landing. Landing doors
--   (tag HC_LandingDoor: Lift, Stop, Side) only open where the car is. Riders are held still and moved with the car.
--   The Auto Vault (tags HC_VaultKiosk, HC_VaultLift, HC_VaultDoor, HC_VaultBay): "Choose a car" at the kiosk; the
--   lift fetches a car from a bay, brings it down, the glass door opens and your own car is put on the platform
--   (PlayerCarServer's ServerStorage.VaultBringOut).
local Players = game:GetService("Players")
local CS = game:GetService("CollectionService")
local TS = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local V = Vector3.new

local remote = RS:FindFirstChild("ResidencesRemote") or Instance.new("RemoteEvent")
remote.Name = "ResidencesRemote"
remote.Parent = RS

local function hrpOf(pl) local ch = pl.Character; return ch and ch:FindFirstChild("HumanoidRootPart") end
local function inBox(cf, size, p, pad)
	local l = cf:PointToObjectSpace(p)
	return math.abs(l.X) < size.X / 2 + (pad or 0) and math.abs(l.Y) < size.Y / 2 + 3 and math.abs(l.Z) < size.Z / 2 + (pad or 0)
end

---------------------------------------------------------------- lifts
local lifts = {}
local function parseStops(s)
	local t, order = {}, {}
	for part in string.gmatch(s or "", "[^,]+") do
		local n, y = part:match("^(%d+):([%-%d%.]+)$")
		if n then t[tonumber(n)] = tonumber(y); table.insert(order, tonumber(n)) end
	end
	table.sort(order)
	return t, order
end
local function landingDoors(house, lift, stop)
	local out = {}
	for _, d in ipairs(CS:GetTagged("HC_LandingDoor")) do
		if d:GetAttribute("Lift") == lift and d:GetAttribute("Stop") == stop and d:IsDescendantOf(house) then table.insert(out, d) end
	end
	return out
end
local function slideLeaves(leaves, open, closedKey, t)
	for _, d in ipairs(leaves) do
		local closed = d:GetAttribute(closedKey)
		if typeof(closed) ~= "CFrame" then closed = d.CFrame; d:SetAttribute(closedKey, closed) end
		local side = d:GetAttribute("Side") or 1
		local w = math.max(d.Size.X, d.Size.Z)
		local goal = open and (closed + (d.Size.Z > d.Size.X and V(0, 0, side * w) or V(side * w, 0, 0))) or closed
		TS:Create(d, TweenInfo.new(t or 0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = goal }):Play()
		d.CanCollide = not open
	end
end
local function setupLift(m)
	if lifts[m] or not m.PrimaryPart then return end
	local house = m:FindFirstAncestor("HighcrestResidences") or m.Parent
	local stops, order = parseStops(m:GetAttribute("Stops"))
	if #order == 0 then return end
	local st = { model = m, house = house, stops = stops, order = order, at = order[1], busy = false }
	lifts[m] = st
	m:SetAttribute("Stop", st.at)
	local carDoors = {}
	for _, d in ipairs(m:GetChildren()) do if d.Name == "CarDoor" then table.insert(carDoors, d) end end
	st.carDoors = carDoors
	local val = Instance.new("CFrameValue"); val.Value = m:GetPivot()
	st.val = val
	local riders = {}
	st.riders = riders
	val.Changed:Connect(function(c)
		m:PivotTo(c)
		for hrp, off in pairs(riders) do if hrp.Parent then hrp.CFrame = c * off end end
	end)
	local function carDoorsOpen(open)
		for _, d in ipairs(carDoors) do
			local rel = d:GetAttribute("RelClosed")
			if typeof(rel) ~= "CFrame" then rel = m:GetPivot():ToObjectSpace(d.CFrame); d:SetAttribute("RelClosed", rel) end
			local side = d:GetAttribute("Side") or 1
			local goal = m:GetPivot() * rel + V(0, 0, open and side * d.Size.Z or 0)
			TS:Create(d, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = goal }):Play()
			d.CanCollide = not open
		end
	end
	st.carDoorsOpen = carDoorsOpen
	task.delay(1, function()
		slideLeaves(landingDoors(house, m:GetAttribute("Lift"), st.at), true, "Closed")
		carDoorsOpen(true)
	end)
end
local function goLift(st, stop)
	if st.busy or not st.stops[stop] or stop == st.at then return end
	st.busy = true
	local m = st.model
	local lift = m:GetAttribute("Lift")
	slideLeaves(landingDoors(st.house, lift, st.at), false, "Closed")
	st.carDoorsOpen(false)
	task.wait(1.0)
	local cf, size = m:GetBoundingBox()
	for _, pl in ipairs(Players:GetPlayers()) do
		local hrp = hrpOf(pl)
		if hrp and inBox(cf, size, hrp.Position, 0.2) then
			hrp.Anchored = true
			st.riders[hrp] = m:GetPivot():ToObjectSpace(hrp.CFrame)
		end
	end
	local from = m:GetPivot()
	local dy = st.stops[stop] - st.stops[st.at]
	local to = from + V(0, dy, 0)
	local t = math.clamp(math.abs(dy) / 26, 2, 13)
	st.val.Value = from
	local tw = TS:Create(st.val, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Value = to })
	tw:Play(); tw.Completed:Wait()
	for hrp in pairs(st.riders) do if hrp.Parent then hrp.Anchored = false end end
	table.clear(st.riders)
	st.at = stop
	m:SetAttribute("Stop", stop)
	slideLeaves(landingDoors(st.house, lift, stop), true, "Closed")
	st.carDoorsOpen(true)
	task.wait(1.0)
	st.busy = false
end
local function setupCall(btn)
	if btn:GetAttribute("Ready") then return end
	btn:SetAttribute("Ready", true)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Call lift " .. (btn:GetAttribute("Lift") or "")
	pp.ObjectText = "Lift"
	pp.HoldDuration = 0; pp.MaxActivationDistance = 8; pp.RequiresLineOfSight = false
	pp.Parent = btn
	pp.Triggered:Connect(function(pl)
		for m, st in pairs(lifts) do
			if m:GetAttribute("Lift") == btn:GetAttribute("Lift") and btn:IsDescendantOf(st.house) then
				task.spawn(goLift, st, btn:GetAttribute("Stop"))
			end
		end
	end)
end

---------------------------------------------------------------- the Auto Vault
local vault = { busy = false }
local Catalogue
pcall(function() Catalogue = require(RS:WaitForChild("CarSystem"):WaitForChild("CarCatalogue")) end)
local function vaultParts(house)
	local v = { house = house }
	for _, x in ipairs(CS:GetTagged("HC_VaultLift")) do if x:IsDescendantOf(house) then v.lift = x end end
	for _, x in ipairs(CS:GetTagged("HC_VaultDoor")) do if x:IsDescendantOf(house) then v.door = x end end
	for _, x in ipairs(CS:GetTagged("HC_VaultSpot")) do if x:IsDescendantOf(house) then v.spot = x end end
	v.bays = {}
	for _, x in ipairs(CS:GetTagged("HC_VaultBay")) do if x:IsDescendantOf(house) then table.insert(v.bays, x) end end
	return v
end
local function doorOpen(door, open)
	for _, p in ipairs(door:GetChildren()) do
		if p.Name == "CarDoorPanel" then
			local c = p:GetAttribute("Closed")
			if typeof(c) == "CFrame" then
				local goal = open and (c + V(0, 11, 0)) or c
				TS:Create(p, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { CFrame = goal, Transparency = open and 1 or 0.35 }):Play()
				p.CanCollide = not open
			end
		end
	end
end
local function ownedList(pl)
	local list = {}
	local s = pl:GetAttribute("OwnedCars") or ""
	for id in string.gmatch(s, "[^,]+") do table.insert(list, id) end
	if #list == 0 and pl:GetAttribute("TestDriveAll") and SS:FindFirstChild("PlayerCars") then
		for _, c in ipairs(SS.PlayerCars:GetChildren()) do table.insert(list, c.Name) end
		table.sort(list)
	end
	local out = {}
	for _, id in ipairs(list) do
		local info = Catalogue and Catalogue.ById[id]
		table.insert(out, { id = id, name = info and info.name or id, class = info and info.class or "" })
	end
	return out
end
local function bayCar(bay)
	for _, c in ipairs(bay:GetChildren()) do if c:IsA("Model") and c.Name:match("^DisplayCar_") then return c end end
end
local function runVault(pl, id, house)
	if vault.busy then remote:FireClient(pl, "Toast", "The vault is busy. One moment!") return end
	vault.busy = true
	local v = vaultParts(house)
	local ok, err = pcall(function()
		if not (v.lift and v.door and v.spot and v.lift.PrimaryPart) then error("vault parts missing") end
		local full = {}
		for _, b in ipairs(v.bays) do if bayCar(b) then table.insert(full, b) end end
		local bay = full[math.random(1, math.max(#full, 1))]
		local val = Instance.new("CFrameValue"); val.Value = v.lift:GetPivot()
		local carried, carriedOff
		val.Changed:Connect(function(c) v.lift:PivotTo(c); if carried then carried:PivotTo(c * carriedOff) end end)
		local home = v.lift:GetPivot()
		local function liftTo(y, t)
			local goal = CFrame.new(home.Position.X, y, home.Position.Z) * (home - home.Position)
			local tw = TS:Create(val, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Value = goal })
			tw:Play(); tw.Completed:Wait()
		end
		remote:FireClient(pl, "Toast", "Fetching your car...")
		if bay then
			local car = bayCar(bay)
			local slot = bay:GetAttribute("Slot")
			local platTop = v.lift.PrimaryPart.Size.Y / 2
			local bayFloorY = (typeof(slot) == "CFrame" and slot.Position.Y) or home.Position.Y
			local t = math.clamp(math.abs(bayFloorY - home.Position.Y) / 30, 2.5, 6)
			liftTo(bayFloorY - platTop, t)
			local start = car:GetPivot()
			local bbc = car:GetBoundingBox()
			local pp = v.lift.PrimaryPart.Position
			local onPlat = start + V(pp.X - bbc.Position.X, 0, pp.Z - bbc.Position.Z)
			local cv = Instance.new("CFrameValue"); cv.Value = start
			cv.Changed:Connect(function(c) car:PivotTo(c) end)
			local tw = TS:Create(cv, TweenInfo.new(2.2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Value = onPlat })
			tw:Play(); tw.Completed:Wait()
			carried = car
			carriedOff = v.lift:GetPivot():ToObjectSpace(car:GetPivot())
			liftTo(home.Position.Y, t)
			car:Destroy()
			carried = nil
			task.delay(40, function()
				local nm = (car.Name:gsub("^DisplayCar_", ""))
				local src = game.ServerStorage:FindFirstChild("CarPreviewModels") and game.ServerStorage.CarPreviewModels:FindFirstChild(nm) -- (25 Nov: picture models moved out of ReplicatedStorage)
				if src and bay.Parent and not bayCar(bay) then
					local c = src:Clone()
					for _, d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true; d.CanTouch = false end end
					c:PivotTo(start); c.Name = car.Name; c.Parent = bay
				end
			end)
		end
		doorOpen(v.door, true)
		task.wait(1.2)
		local fn = SS:FindFirstChild("VaultBringOut")
		local okB, text = false, "The vault is closed."
		if fn then okB, text = fn:Invoke(pl, id) end
		remote:FireClient(pl, "Toast", text or "")
		local t0 = os.clock()
		task.wait(6)
		while os.clock() - t0 < 60 do
			local p = OverlapParams.new(); p.FilterType = Enum.RaycastFilterType.Include
			local pc = workspace:FindFirstChild("PlayerCars")
			if not pc then break end
			p.FilterDescendantsInstances = { pc }
			local hits = workspace:GetPartBoundsInBox(v.spot.CFrame * CFrame.new(0, 3, 0), V(26, 6, 14), p)
			if #hits == 0 then break end
			task.wait(1)
		end
		doorOpen(v.door, false)
	end)
	if not ok then warn("[Vault] " .. tostring(err)) end
	vault.busy = false
end
local function setupKiosk(k)
	if k:GetAttribute("Ready") then return end
	k:SetAttribute("Ready", true)
	local pp = k:FindFirstChildWhichIsA("ProximityPrompt", true)
	if not pp then return end
	pp.Triggered:Connect(function(pl) remote:FireClient(pl, "VaultMenu", ownedList(pl)) end)
end

---------------------------------------------------------------- client requests
remote.OnServerEvent:Connect(function(pl, kind, a, b)
	if kind == "Lift" and typeof(a) == "Instance" and type(b) == "number" then
		local st = lifts[a]
		local hrp = hrpOf(pl)
		if st and hrp then
			local cf, size = a:GetBoundingBox()
			if inBox(cf, size, hrp.Position, 0.5) then task.spawn(goLift, st, b) end
		end
	elseif kind == "VaultPick" and type(a) == "string" then
		local hrp = hrpOf(pl)
		local kiosk
		for _, k in ipairs(CS:GetTagged("HC_VaultKiosk")) do
			local p = k:FindFirstChildWhichIsA("BasePart", true)
			if p and hrp and (p.Position - hrp.Position).Magnitude < 24 then kiosk = k end
		end
		if not kiosk then return end
		local okOwn = false
		for _, c in ipairs(ownedList(pl)) do if c.id == a then okOwn = true end end
		if not okOwn then remote:FireClient(pl, "Toast", "That car isn't yours yet.") return end
		local house = kiosk:FindFirstAncestor("HighcrestResidences") or kiosk.Parent
		task.spawn(runVault, pl, a, house)
	end
end)

local function watch(tag, fn)
	for _, x in ipairs(CS:GetTagged(tag)) do task.spawn(fn, x) end
	CS:GetInstanceAddedSignal(tag):Connect(fn)
end
watch("HC_Elevator", setupLift)
watch("HC_LiftCall", setupCall)
watch("HC_VaultKiosk", setupKiosk)
