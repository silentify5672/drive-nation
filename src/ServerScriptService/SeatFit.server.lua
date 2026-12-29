-- SeatFit: while a player sits in a car
--  * their body doesn't touch the outside world (legs hanging under low cars caught on kerbs and slowed the car);
--    the car itself still hits things normally
--  * (v2, 25 Nov 2026, creator: "the side of the avatar's body sticks out or sometimes the top") nothing of the
--    seated avatar may poke out through the car's sides, windows or roof. After sitting down the body is measured
--    against the car's own outer skin (rays from outside, glass counts):
--      1. poking out of a side: the avatar slides up to 0.45 towards the middle of the car
--      2. still out (sides or roof): the avatar is made smaller, a step at a time, down to 72%
--      3. still out: hats / hair that poke out are hidden while seated
--    Lower arms, hands and legs aren't measured here: CarCabin poses them on every screen (hands on the wheel
--    or in the lap, feet on the pedals / floor), and the server only sees the plain sitting pose, whose legs
--    stick out by the wheel arches. The upper arms are measured, as they start at the shoulder.
--    Everything goes back to normal on getting out.
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")

local GROUP = "SeatedPlayers"
pcall(function() PhysicsService:RegisterCollisionGroup(GROUP) end)
local function updateGroups()
	for _, g in PhysicsService:GetRegisteredCollisionGroups() do
		pcall(function() PhysicsService:CollisionGroupSetCollidable(GROUP, g.name, false) end)
	end
end
updateGroups()
task.delay(10, updateGroups) -- groups other scripts register later (e.g. AITraffic)

local MIN_SCALE = 0.72
local OK_OUT = 0.03 -- how far a point may be outside the skin before it counts
local MAX_SHIFT = 0.45
local ARMS = { LeftLowerArm = true, LeftHand = true, RightLowerArm = true, RightHand = true,
	["Left Arm"] = true, ["Right Arm"] = true,
	LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true, RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
	["Left Leg"] = true, ["Right Leg"] = true }

local function carOf(seat)
	local m = seat:FindFirstAncestorOfClass("Model")
	while m and not m:FindFirstChild("Chassis") do m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model") end
	return m
end

local function setGroup(char, seated)
	for _, p in char:GetDescendants() do
		if p:IsA("BasePart") then
			if seated then
				if p.CollisionGroup ~= GROUP then p:SetAttribute("GroupBeforeSeat", p.CollisionGroup); p.CollisionGroup = GROUP end
			elseif p.CollisionGroup == GROUP then
				p.CollisionGroup = p:GetAttribute("GroupBeforeSeat") or "Default"
				p:SetAttribute("GroupBeforeSeat", nil)
			end
		end
	end
end

-- the car's outer skin (body + glass) for rays
local function skinParams(car)
	local body = car:FindFirstChild("Body")
	if not body then return nil end
	local list = {}
	for _, p in body:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.95 then table.insert(list, p) end
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = list
	return rp
end

-- a hat / hair / face accessory (not layered clothing)
local function headAccessory(part)
	local acc = part.Parent
	if not (acc and acc:IsA("Accessory")) then return nil end
	if part:FindFirstChildOfClass("WrapLayer") then return nil end
	for _, a in part:GetChildren() do
		if a:IsA("Attachment") and (a.Name:find("Hat") or a.Name:find("Hair") or a.Name:find("Face") or a.Name:find("Neck")) then return acc end
	end
	return nil
end

-- how far the avatar pokes out of the car: worst side, worst top, and the head accessories that poke out
local OFFS = {}
for _, o in { { 0, 0, 0 }, { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 }, { 1, 1, 0 }, { -1, 1, 0 }, { 1, -1, 0 }, { -1, -1, 0 } } do
	table.insert(OFFS, Vector3.new(o[1], o[2], o[3]))
end
local function poking(char, base, rp, enclosed, seatX, roofY)
	local right, up = base.RightVector, base.UpVector
	local worstSide, worstTop, accOut = 0, 0, {}
	for _, part in char:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 1 and not ARMS[part.Name]
			and not part:FindFirstChildOfClass("WrapLayer") then
			local s = part.Size * 0.42
			local acc = headAccessory(part)
			local mine = 0
			for _, o in OFFS do
				local l = base:PointToObjectSpace(part.CFrame * (o * s))
				local sign = l.X >= 0 and 1 or -1
				-- side: the skin at this height seen from outside. A ray that gets in through an open window or a gap
				-- and hits something inside (the far door, the middle of the car) isn't the skin: look a little lower
				-- for the door top instead
				local skin
				local inner = (sign * seatX > 0) and (math.abs(seatX) + 0.3) or 0.3
				for _, dy in { 0, -0.4, -0.8, -1.2, -1.6 } do
					local h = workspace:Raycast(base:PointToWorldSpace(Vector3.new(sign * 12, l.Y + dy, l.Z)), -right * sign * 12, rp)
					if h then
						local hx = base:PointToObjectSpace(h.Position).X * sign
						if hx >= inner then skin = hx break end
					end
				end
				if skin then
					local out = math.abs(l.X) - skin
					if out > worstSide then worstSide = out end
					if out > mine then mine = out end
				end
				-- top: the roof seen from above
				if enclosed then
					local h = workspace:Raycast(base:PointToWorldSpace(Vector3.new(l.X, l.Y + 8, l.Z)), -up * 8, rp)
					if h then
						local out = l.Y - base:PointToObjectSpace(h.Position).Y
						if out > worstTop then worstTop = out end
						if out > mine then mine = out end
					end
					-- (3 Dec, creator: "the yellow car has the avatar's head sticking out") a ray only sees the body's
					-- collision shape, which on mesh cars sits higher than the roof you can see. Cars built by the kit
					-- know where the inside of their roof is (CabinRoof): the head must stay under the roof panel.
					if roofY and math.abs(l.X) < 2.6 then
						local out = l.Y - (roofY + 0.12)
						if out > worstTop then worstTop = out end
						if out > mine then mine = out end
					end
				end
			end
			if acc and mine > OK_OUT then accOut[acc] = true end
		end
	end
	return worstSide, worstTop, accOut
end

local function settle()
	for _ = 1, 2 do RunService.Heartbeat:Wait() end
end

local function fit(char, hum, seat)
	local car = carOf(seat)
	local ch = car and car:FindFirstChild("Chassis")
	local rp = car and skinParams(car)
	if not (ch and rp) then return end
	local shifted = 0
	local note = seat.Name
	-- the sitting pose arrives from the player's own computer a moment after sitting down, so check a few times
	-- over the first few seconds and only ever move further in / make smaller
	for pass, delay in { 0.5, 0.6, 1.2, 2.2 } do
		task.wait(delay)
		if hum.SeatPart ~= seat then return end
		local w = seat:FindFirstChild("SeatWeld")
		if not (w and w.Part1 and w.Part1:IsDescendantOf(char)) then return end
		local base = ch.CFrame
		-- a closed cabin has a roof over the seat
		-- (3 Dec, creator: "the player's body still sticks out") the ray used to go UP from inside the car, but it
		-- starts inside the body mesh's collision shape and never hits the roof, so every car counted as roofless and
		-- the top was never measured. Now it looks DOWN from above: a hit above head height means a roof.
		local fromAbove = workspace:Raycast(seat.Position + base.UpVector * 12, -base.UpVector * 9.5, rp)
		local enclosed = fromAbove ~= nil and base:PointToObjectSpace(fromAbove.Position).Y > base:PointToObjectSpace(seat.Position).Y + 2.6
		local seatX = base:PointToObjectSpace(seat.Position).X
		local roofY = car:GetAttribute("CabinRoof")
		local side, top, accOut = poking(char, base, rp, enclosed, seatX, roofY)
		note ..= string.format(" | %d: %.2f/%.2f", pass, side, top)
		-- 1) slide towards the middle of the car
		if side > OK_OUT and shifted < MAX_SHIFT then
			local dir = base:PointToObjectSpace(seat.Position).X >= 0 and -1 or 1
			local shift = math.min(side + 0.06, MAX_SHIFT - shifted)
			shifted += shift
			w.C0 = w.C0 * CFrame.new(seat.CFrame:VectorToObjectSpace(base.RightVector * dir * shift))
			settle()
			if hum.SeatPart ~= seat then return end
			side, top, accOut = poking(char, ch.CFrame, rp, enclosed, seatX, roofY)
		end
		-- 2) a little smaller, a step at a time
		local scale = char:GetScale()
		while (side > OK_OUT or top > OK_OUT) and scale > MIN_SCALE + 0.001 do
			if char:GetAttribute("ScaleBeforeSeat") == nil then char:SetAttribute("ScaleBeforeSeat", scale) end
			local new = math.max(MIN_SCALE, scale * 0.94)
			char:ScaleTo(new)
			-- the seat weld still holds the body where the big one sat: bring the smaller one down onto the cushion
			w.C1 = CFrame.new(w.C1.Position * (new / scale)) * w.C1.Rotation
			scale = new
			settle()
			if hum.SeatPart ~= seat then return end
			side, top, accOut = poking(char, ch.CFrame, rp, enclosed, seatX, roofY)
		end
		-- 3) still out: hide the hats / hair that poke out while seated
		for acc in accOut do
			for _, p in acc:GetDescendants() do
				if p:IsA("BasePart") and p:GetAttribute("SeatHidden") == nil then
					p:SetAttribute("SeatHidden", p.Transparency)
					p.Transparency = 1
				end
			end
		end
		note ..= string.format(" -> %.2f/%.2f x%.2f in%.2f", side, top, scale, shifted)
	end
	char:SetAttribute("SeatFitNote", note)
end

local function unfit(char)
	local s = char:GetAttribute("ScaleBeforeSeat")
	if s then
		char:SetAttribute("ScaleBeforeSeat", nil)
		pcall(function() char:ScaleTo(s) end)
	end
	for _, p in char:GetDescendants() do
		if p:IsA("BasePart") then
			local t = p:GetAttribute("SeatHidden")
			if t ~= nil then p.Transparency = t p:SetAttribute("SeatHidden", nil) end
		end
	end
end

local function hook(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	local busy = false
	local sits = 0 -- counts sit-downs, so hopping out and back in quickly still gets checked
	-- safety net: never stay small (or ghost-like) once out of the car, whatever order things happened in
	task.spawn(function()
		while char.Parent and hum.Parent do
			task.wait(1)
			if not hum.SeatPart and not busy then
				unfit(char)
				local ut = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
				if ut and ut.CollisionGroup == GROUP then setGroup(char, false) end
			end
		end
	end)
	hum.Seated:Connect(function(active, seat)
		if active and seat and carOf(seat) then
			-- (changing the body's collision group in the same moment as sitting can stand the player up again)
			task.delay(0.5, function() if hum.SeatPart == seat then setGroup(char, true) end end)
			sits += 1
			if not busy then
				busy = true
				task.spawn(function()
					local done = 0
					while done ~= sits and char.Parent do
						done = sits
						local s = hum.SeatPart
						if not (s and carOf(s)) then break end
						local ok, err = pcall(fit, char, hum, s)
						if not ok then warn("SeatFit: " .. tostring(err)) end
					end
					busy = false
				end)
			end
		elseif not active then
			setGroup(char, false)
			unfit(char)
		end
	end)
end

Players.PlayerAdded:Connect(function(p)
	p.CharacterAdded:Connect(hook)
	if p.Character then task.spawn(hook, p.Character) end
end)
for _, p in Players:GetPlayers() do
	p.CharacterAdded:Connect(hook)
	if p.Character then task.spawn(hook, p.Character) end
end
