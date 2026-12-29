-- BikeServer (4 Dec 2026, creator: "add the driving mechanics for both versions of the xsr155 ... only admins can
-- access it for now, and I can give the bike to players").
--   * Bikes: ServerStorage.PlayerBikes (built by DevTools.BikeBuilder + BikeRig). One bike out per player, in
--     workspace.PlayerBikes as "Bike_<name>".
--   * Who can ride: admins (any bike), and players given a bike (saved player attribute OwnedBikes = "id,id").
--   * Riding: the rider's screen drives it (BikeClient); this script hands the rider the physics while seated, and
--     parks the bike (anchored, on its side stand) when nobody is on it.
--   * ReplicatedStorage.BikeRemote: "List", "Spawn" id, "PutAway", "Ride" (the Ride prompt).
--   * ServerStorage.BikeAdmin (BindableFunction, for AdminServer): ("Give" | "Take", targetPlayer, id) and ("Spawn", player, id).
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local MODELS = ServerStorage:WaitForChild("PlayerBikes")
local folder = workspace:FindFirstChild("PlayerBikes") or Instance.new("Folder")
folder.Name = "PlayerBikes"
folder.Parent = workspace

local remote = ReplicatedStorage:FindFirstChild("BikeRemote") or Instance.new("RemoteFunction")
remote.Name = "BikeRemote"
remote.Parent = ReplicatedStorage

local V = Vector3.new
local STAND_LEAN = math.rad(9)

local function isAdmin(p) return p:GetAttribute("IsAdmin") == true end
local function ownedSet(p)
	local s = {}
	for id in tostring(p:GetAttribute("OwnedBikes") or ""):gmatch("[^,]+") do s[id] = true end
	return s
end
local function canUse(p, id) return MODELS:FindFirstChild(id) ~= nil and (isAdmin(p) or ownedSet(p)[id] == true) end

local function bikeOf(p) return folder:FindFirstChild("Bike_" .. p.Name) end

local function frameOf(bike)
	local off = bike:GetAttribute("FrameOffset") or V(0.2, -0.9, 0)
	return bike.PrimaryPart.CFrame * CFrame.new(off), off
end

local function rayParams(bike)
	local ex = { folder }
	for _, pl in Players:GetPlayers() do if pl.Character then table.insert(ex, pl.Character) end end
	-- whoever is still sitting on it (their feet hang below the seat and must not count as ground)
	for _, sn in { "DriverSeat", "PassengerSeat" } do
		local st = bike and bike:FindFirstChild(sn)
		local oc = st and st.Occupant
		if oc and oc.Parent then table.insert(ex, oc.Parent) end
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = ex
	rp.IgnoreWater = false
	return rp
end

local function showStand(bike, on)
	for _, d in bike:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Stand") then d.Transparency = on and 0 or 1 end
	end
end

local function setPhysics(bike, on)
	local ch = bike.PrimaryPart
	for _, n in { "Balance", "Drive", "Hover" } do
		local c = ch:FindFirstChild(n)
		if c then c.Enabled = false end -- the rider's screen switches them on for itself
	end
end

-- park: wheels on the ground, leaning a little onto the side stand (left), anchored
local function park(bike, cf)
	local ch = bike.PrimaryPart
	if not ch then return end
	local F, off = frameOf(bike)
	if cf then F = cf end
	local fwd = (F.XVector * V(1, 0, 1))
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or V(1, 0, 0)
	local wb = (bike:GetAttribute("Wheelbase") or 6.42) / 2
	local R = bike:GetAttribute("WheelRadius") or 1.48
	local rp = rayParams(bike)
	local mid = F.Position
	local function groundAt(p)
		local h = workspace:Raycast(p + V(0, 6, 0), V(0, -40, 0), rp)
		return h and h.Position.Y
	end
	local gf = groundAt(mid + fwd * wb) or (mid.Y - R)
	local gr = groundAt(mid - fwd * wb) or (mid.Y - R)
	local pitch = math.atan2(gf - gr, wb * 2)
	local f2 = (fwd * math.cos(pitch) + V(0, math.sin(pitch), 0)).Unit
	local right = fwd:Cross(V(0, 1, 0)).Unit
	local up = right:Cross(f2).Unit -- perpendicular to f2, upwards
	local contact = V(mid.X, (gf + gr) / 2, mid.Z)
	local base = CFrame.fromMatrix(contact, f2, up)
	local frame = base * CFrame.Angles(-STAND_LEAN, 0, 0) * CFrame.new(0, R, 0)
	ch.Anchored = true
	ch.AssemblyLinearVelocity = Vector3.zero
	ch.AssemblyAngularVelocity = Vector3.zero
	ch.CFrame = frame * CFrame.new(off):Inverse()
	setPhysics(bike, false)
	showStand(bike, true)
	bike:SetAttribute("Parked", true)
	bike:SetAttribute("Rider", nil)
end

-- the riding pose (4 Dec, creator: "make it look like he is actually sat down ... a passenger seat ... the arms
-- don't look natural"). Both seats: the seat weld puts the bottom of the LowerTorso down on the saddle and leans
-- the body forward from the hips; Roblox's own IKControls put the hands and feet on the bike's IK_ points (on every
-- screen, on every avatar type). The sitting animation keeps the hips and thighs seated.
local POSE = {
	rider = { lean = 16, fwd = -0.1, hands = { "IK_GripL", "IK_GripR" }, handsOnSteer = true, elbows = { "IK_ElbowL", "IK_ElbowR" },
		feet = { "IK_PegL", "IK_PegR" }, knees = { "IK_KneeL", "IK_KneeR" } },
	passenger = { lean = 8, fwd = 0, hands = { "IK_PHandL", "IK_PHandR" }, elbows = { "IK_PElbowL", "IK_PElbowR" },
		feet = { "IK_PPegL", "IK_PPegR" }, knees = { "IK_PKneeL", "IK_PKneeR" } },
}
local function clearPose(hum)
	for _, c in hum:GetChildren() do
		if c:IsA("IKControl") and c.Name:sub(1, 7) == "BikeIK_" then c:Destroy() end
	end
	local char = hum.Parent
	if char then
		for _, d in char:GetDescendants() do
			if d:IsA("Attachment") and d.Name:sub(1, 7) == "BikeAim" then d:Destroy() end
			-- their weight back
			if d:IsA("BasePart") and d:GetAttribute("BikeMassless") then d.Massless = false; d:SetAttribute("BikeMassless", nil) end
		end
	end
end
-- (creator: "the bike is literally jumping") an avatar weighs about as much as the whole bike in the physics, so
-- every time the rider's hips moved (sitting down, leaning into a push, a foot down) the bike bounced. While sat
-- on a bike the rider and passenger weigh nothing; clearPose gives it back.
local function weightless(char)
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") and not d.Massless then d.Massless = true; d:SetAttribute("BikeMassless", true) end
	end
end
local function applyPose(bike, seat, hum, kind)
	local P = table.clone(POSE[kind])
	-- each bike can set its own riding position (BikeRig: RiderLean / PassLean, RiderFwd / PassFwd)
	local pre = kind == "rider" and "Rider" or "Pass"
	P.lean = bike:GetAttribute(pre .. "Lean") or P.lean
	P.fwd = bike:GetAttribute(pre .. "Fwd") or P.fwd
	local w = seat:FindFirstChild("SeatWeld")
	local char = hum.Parent
	local lt = char and char:FindFirstChild("LowerTorso")
	local rj = lt and lt:FindFirstChild("Root")
	local ltInRoot
	if rj and rj:IsA("Motor6D") then ltInRoot = rj.C0 * rj.C1:Inverse()
	elseif rj and rj:IsA("AnimationConstraint") and rj.Attachment0 and rj.Attachment1 then ltInRoot = rj.Attachment0.CFrame * rj.Attachment1.CFrame:Inverse() end
	if w and w:IsA("Weld") and lt and ltInRoot then
		local bottom = (ltInRoot * CFrame.new(0, -lt.Size.Y / 2, 0)).Position.Y
		local hip = CFrame.new(0, bottom + lt.Size.Y * 0.3, 0)
		local lean = hip * CFrame.Angles(-math.rad(P.lean), 0, 0) * hip:Inverse()
		w.C0 = CFrame.new(0, seat.Size.Y / 2 - bottom - 0.06, P.fwd) * lean * w.C1
	end
	clearPose(hum)
	if char then weightless(char) end -- (after clearPose, which gives the weight back)
	local sr, chp = bike:FindFirstChild("SteerRoot"), bike.PrimaryPart
	local function ik(name, root, tip, target, pole, tipAtt)
		local r0, t0 = char:FindFirstChild(root), char:FindFirstChild(tip)
		if not (r0 and t0 and target) then return end
		t0 = (tipAtt and t0:FindFirstChild(tipAtt)) or t0
		local c = Instance.new("IKControl")
		c.Name = "BikeIK_" .. name
		c.Type = Enum.IKControlType.Position
		c.ChainRoot = r0
		c.EndEffector = t0
		c.Target = target
		c.Pole = pole
		c.Weight = 1
		c.SmoothTime = 0.03
		c.Priority = 5
		c.Parent = hum
		return c
	end
	local handHome = P.handsOnSteer and sr or chp
	local la = ik("LA", "LeftUpperArm", "LeftHand", handHome and handHome:FindFirstChild(P.hands[1]), chp:FindFirstChild(P.elbows[1]), "LeftGripAttachment")
	local ra = ik("RA", "RightUpperArm", "RightHand", handHome and handHome:FindFirstChild(P.hands[2]), chp:FindFirstChild(P.elbows[2]), "RightGripAttachment")
	-- the rider's hands are turned to the grips too (fist round the bar, not a flat hand through it)
	if kind == "rider" then
		for _, c in { la, ra } do if c then c.Type = Enum.IKControlType.Transform end end
	end
	if kind == "rider" then
		-- the rider's legs in two steps, so the knee can go where it should (on the tank, or out in a deep lean):
		-- first the thigh aims at the knee point (IK_KneeL/R), then the whole leg reaches the foot point (IK_PegL/R)
		-- from there, so the foot stays on the peg. (The avatar's knee only bends one way, like a real one, so a
		-- shin-only aim swung the foot out instead of the knee.) Every screen moves both points each frame (BikeClient).
		for _, side in { "Left", "Right" } do
			local s1 = side:sub(1, 1)
			local ul, ll, ft = char:FindFirstChild(side .. "UpperLeg"), char:FindFirstChild(side .. "LowerLeg"), char:FindFirstChild(side .. "Foot")
			local function a(p, n) return p and p:FindFirstChild(side .. n) end
			local hip, knee1, knee2, ank2, ank3, sole = a(ul, "HipRigAttachment"), a(ul, "KneeRigAttachment"), a(ll, "KneeRigAttachment"),
				a(ll, "AnkleRigAttachment"), a(ft, "AnkleRigAttachment"), a(ft, "FootAttachment")
			local kneeT, footT = chp:FindFirstChild("IK_Knee" .. s1), chp:FindFirstChild("IK_Peg" .. s1)
			if hip and knee1 and knee2 and ank2 and ank3 and sole and kneeT and footT then
				local thighAim = Instance.new("Attachment")
				thighAim.Name = "BikeAimThigh"
				thighAim.CFrame = CFrame.lookAt(hip.Position, knee1.Position)
				thighAim.Parent = ul
				local function look(name, root, eff, target, prio)
					local c = Instance.new("IKControl")
					c.Name = "BikeIK_" .. name
					c.Type = Enum.IKControlType.LookAt
					c.ChainRoot = root
					c.EndEffector = eff
					c.Target = target
					c.Weight = 1
					c.SmoothTime = 0.03
					c.Priority = prio
					c.Parent = hum
				end
				look(s1 .. "T", ul, thighAim, kneeT, 1) -- (thigh 1, whole leg 10: the order that works)
				local c = Instance.new("IKControl")
				c.Name = "BikeIK_" .. s1 .. "L"
				c.Type = Enum.IKControlType.Position
				c.ChainRoot = ul
				c.EndEffector = sole
				c.Target = footT
				c.Weight = 1
				c.SmoothTime = 0.03
				c.Priority = 10
				c.Parent = hum
			end
		end
	else
		ik("LL", "LeftUpperLeg", "LeftFoot", chp:FindFirstChild(P.feet[1]), chp:FindFirstChild(P.knees[1]), "LeftFootAttachment")
		ik("RL", "RightUpperLeg", "RightFoot", chp:FindFirstChild(P.feet[2]), chp:FindFirstChild(P.knees[2]), "RightFootAttachment")
	end
end
-- off a seat: step down beside the bike (left for the rider, right for the passenger), not on top of it
-- the rider body (5 Dec, creator: "make the bike true size next to the cars and just make the avatar taller and
-- end up with longer legs as soon as they sit on the bike and go back to normal once they leave ... standardised"):
-- on a bike seat everyone gets the same plain body, taller (about 1.8 m next to the cars) with longer legs, so the
-- true-size bike fits every rider the same way. Their own clothes, face, hair, accessories and colours stay.
-- Their own body (the description they had) comes back when they get off.
local RIDER_BODY = { HeightScale = 1.08, WidthScale = 0.92, DepthScale = 0.92, HeadScale = 1, BodyTypeScale = 1, ProportionScale = 0.5 }
local ownBodies = setmetatable({}, { __mode = "k" }) -- [humanoid] = their own HumanoidDescription
local function toRiderBody(hum)
	if ownBodies[hum] then return true end
	local ok, desc = pcall(function() return hum:GetAppliedDescription() end)
	if not (ok and desc) then return false end
	ownBodies[hum] = desc:Clone()
	local d = desc:Clone()
	for _, part in { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" } do d[part] = 0 end
	for k, v in RIDER_BODY do d[k] = v end
	hum:SetAttribute("BikeBody", true)
	local applied = pcall(function() hum:ApplyDescription(d) end)
	d:Destroy()
	return applied
end
local function toOwnBody(hum)
	local own = ownBodies[hum]
	ownBodies[hum] = nil
	hum:SetAttribute("BikeBody", nil)
	if own then
		if hum.Parent and hum.Health > 0 then pcall(function() hum:ApplyDescription(own) end) end
		own:Destroy()
	end
end

local function stepOff(bike, hum, side)
	clearPose(hum)
	local char = hum.Parent
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or hum.Health <= 0 then ownBodies[hum] = nil return end
	task.delay(0.1, function()
		-- (only "still seated" if that seat really has them: SeatPart can lag behind the seat letting go)
		local sp = hum.SeatPart
		if sp and sp.Occupant == hum then return end
		toOwnBody(hum)
		if not (root.Parent and bike.Parent and bike.PrimaryPart) then return end
		local F = frameOf(bike)
		if (root.Position - F.Position).Magnitude > 8 then return end
		local spot = F.Position + F.ZVector * 2.4 * side + Vector3.new(0, 2.5, 0)
		local look = F.XVector * Vector3.new(1, 0, 1)
		char:PivotTo(CFrame.lookAt(spot, spot + (look.Magnitude > 0.1 and look.Unit or Vector3.new(1, 0, 0))))
	end)
end

local function prompt(parent, name, action, key, object)
	local pr = Instance.new("ProximityPrompt")
	pr.Name = name
	pr.ActionText = action
	pr.ObjectText = object
	pr.KeyboardKeyCode = key
	pr.HoldDuration = 0
	pr.MaxActivationDistance = 9
	pr.RequiresLineOfSight = false
	pr.Parent = parent
	return pr
end
local function sitOn(seat, p)
	local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 and not seat.Occupant and not hum.SeatPart then
		p.Character:PivotTo(seat.CFrame + Vector3.new(0, 2.5, 0))
		seat:Sit(hum)
	end
end

local function setupBike(bike, owner)
	local seat = bike:FindFirstChild("DriverSeat")
	local pseat = bike:FindFirstChild("PassengerSeat")
	local ch = bike.PrimaryPart
	local name = bike:GetAttribute("BikeName") or "Bike"
	-- Ride (owner / admins; BikeClient hides it on other screens). Passengers just walk onto the back of the seat
	-- and sit, like a car's passenger seats (creator: "remove the press G to get on as a passenger")
	local pr = prompt(ch, "RidePrompt", "Ride", Enum.KeyCode.F, name)
	pr.Triggered:Connect(function(p) if p == owner or isAdmin(p) then sitOn(seat, p) end end)
	if pseat then pseat.CanTouch = true end

	local lastRider = nil
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local hum = seat.Occupant
		if hum then
			local p = Players:GetPlayerFromCharacter(hum.Parent)
			if not p or (p ~= owner and not isAdmin(p)) then
				hum.Sit = false
				hum.Jump = true
				return
			end
			lastRider = hum
			task.spawn(function()
				if seat.Occupant ~= hum then return end
				toRiderBody(hum)
				if seat.Occupant == hum then applyPose(bike, seat, hum, "rider") end
			end)
			showStand(bike, false)
			bike:SetAttribute("Parked", nil)
			bike:SetAttribute("Rider", p.UserId)
			ch.Anchored = false
			pcall(function() ch:SetNetworkOwner(p) end)
			pr.Enabled = false
		else
			local h = lastRider
			lastRider = nil
			if h then stepOff(bike, h, -1) end
			-- off the bike: stop it where it is and put it on its stand (a passenger stays sat on it)
			task.defer(function()
				if bike.Parent and not seat.Occupant then
					pcall(function() ch:SetNetworkOwner(nil) end)
					park(bike)
					pr.Enabled = true
				end
			end)
		end
	end)
	if pseat then
		local lastP = nil
		pseat:GetPropertyChangedSignal("Occupant"):Connect(function()
			local hum = pseat.Occupant
			if hum then
				lastP = hum
				task.spawn(function()
					if pseat.Occupant ~= hum then return end
					toRiderBody(hum)
					if pseat.Occupant == hum then applyPose(bike, pseat, hum, "passenger") end
				end)
			else
				local h = lastP
				lastP = nil
				if h then stepOff(bike, h, 1) end
			end
		end)
	end
end

-- take a bike away: the rider and passenger get their arms and legs back first
local function removeBike(b)
	for _, sn in { "DriverSeat", "PassengerSeat" } do
		local st = b:FindFirstChild(sn)
		local h = st and st.Occupant
		if h then clearPose(h); h.Sit = false; task.spawn(toOwnBody, h) end
	end
	b:Destroy()
end

local lastSpawn = {}
local function spawnBike(p, id)
	if not canUse(p, id) then return false, "You don't have that bike." end
	if lastSpawn[p] and os.clock() - lastSpawn[p] < 2 then return false, "One moment..." end
	lastSpawn[p] = os.clock()
	local char = p.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and root) or hum.Health <= 0 then return false, "Try again in a moment." end
	if hum.SeatPart then
		hum.Sit = false
		task.wait(0.2)
	end
	local old = bikeOf(p)
	if old then removeBike(old) end
	local look = root.CFrame.LookVector * V(1, 0, 1)
	look = look.Magnitude > 0.1 and look.Unit or V(0, 0, -1)
	local at = root.Position + look * 6
	-- room check: nothing solid where the bike goes
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = { char }
	local bike = MODELS[id]:Clone()
	bike.Name = "Bike_" .. p.Name
	bike:SetAttribute("OwnerUserId", p.UserId)
	-- sideways to the player, so it's easy to get on
	local side = look:Cross(V(0, 1, 0)).Unit
	local frame = CFrame.fromMatrix(at + V(0, MODELS[id]:GetAttribute("WheelRadius") or 1.1, 0), side, V(0, 1, 0))
	local clutter = workspace:GetPartBoundsInBox(frame * CFrame.new(0, 1.2, 0), V(9, 3, 2.5), op)
	for _, part in clutter do
		if part.CanCollide and part.Transparency < 0.9 and not part:IsDescendantOf(folder) then
			bike:Destroy()
			return false, "No room here. Try an open road."
		end
	end
	bike.PrimaryPart.Anchored = true
	bike.Parent = folder
	park(bike, frame)
	CollectionService:AddTag(bike, "Bike")
	setupBike(bike, p)
	return true, "Here's your " .. (bike:GetAttribute("BikeName") or "bike") .. "! Walk up to it and press Ride."
end

remote.OnServerInvoke = function(p, action, id)
	if action == "List" then
		local out = {}
		for _, m in MODELS:GetChildren() do
			if canUse(p, m.Name) then table.insert(out, { id = m.Name, name = m:GetAttribute("BikeName") or m.Name }) end
		end
		table.sort(out, function(a, b) return a.id < b.id end)
		return out
	elseif action == "Spawn" and type(id) == "string" then
		return spawnBike(p, id)
	elseif action == "PutAway" then
		local b = bikeOf(p)
		if not b then return false, "Your bike isn't out." end
		removeBike(b)
		return true, "Bike put away."
	end
	return false, ""
end

-- for AdminServer
local admin = ServerStorage:FindFirstChild("BikeAdmin") or Instance.new("BindableFunction")
admin.Name = "BikeAdmin"
admin.Parent = ServerStorage
admin.OnInvoke = function(action, target, id)
	if action == "Spawn" then return spawnBike(target, id) end
	if action == "List" then
		local out = {}
		for _, m in MODELS:GetChildren() do table.insert(out, { id = m.Name, name = m:GetAttribute("BikeName") or m.Name }) end
		table.sort(out, function(a, b) return a.id < b.id end)
		return out
	end
	if not (target and target:IsA("Player")) then return false, "No such player" end
	local s = ownedSet(target)
	if action == "Give" then
		if id == "ALL" then for _, m in MODELS:GetChildren() do s[m.Name] = true end
		elseif MODELS:FindFirstChild(id) then s[id] = true
		else return false, "No such bike" end
	elseif action == "Take" then
		if id == "ALL" then s = {} else s[id] = nil end
		local b = bikeOf(target)
		if b and not isAdmin(target) and (id == "ALL" or b:GetAttribute("BikeId") == id) then removeBike(b) end
	else
		return false, "?"
	end
	local list = {}
	for k in s do table.insert(list, k) end
	table.sort(list)
	target:SetAttribute("OwnedBikes", table.concat(list, ","))
	return true, (action == "Give" and "Gave " or "Took ") .. (id == "ALL" and "all bikes" or id) .. (action == "Give" and " to " or " from ") .. target.Name
end

Players.PlayerRemoving:Connect(function(p)
	local b = bikeOf(p)
	if b then removeBike(b) end
	lastSpawn[p] = nil
end)