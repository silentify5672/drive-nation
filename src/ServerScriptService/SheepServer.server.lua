-- SheepServer: now and then a sheep wanders out of its field onto a nearby village lane (Ashfell, Gorsedale,
-- Summit Foot), stands about grazing, then wanders back. If a car comes close it trots back home.
-- Sheep are the anchored 6-part "Sheep" models in the villages; lanes are the lane roads in Roads.Mountains
-- (their invisible Seg_ guide pieces give the lane's centre line).
local Players = game:GetService("Players")
local V = Vector3.new

local SPEED, RUN = 3.5, 9
local MAX_OUT = 2 -- sheep out on the lanes at once (per area)
local REACH = 90 -- a sheep only wanders to a lane this close to its home spot

local lanePts = {}
for _, r in workspace:WaitForChild("Roads"):WaitForChild("Mountains"):GetChildren() do
	if r.Name:find("Lane") then
		for _, p in r:GetDescendants() do
			if p:IsA("BasePart") and p.Name:find("^Seg") then
				local half = p.Size.Z / 2
				for t = -half, half, 6 do table.insert(lanePts, p.CFrame:PointToWorldSpace(V(0, 0, t))) end
			end
		end
	end
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }
local function groundAt(p)
	local r = workspace:Raycast(V(p.X, p.Y + 40, p.Z), V(0, -90, 0), rp)
	return r and r.Position or p
end

local sheep = {}
for _, area in { "Ashfell", "Gorsedale", "SummitFoot" } do
	local f = workspace.Town:FindFirstChild(area)
	if f then
		for _, m in f:GetDescendants() do
			if m:IsA("Model") and m.Name == "Sheep" and #m:GetChildren() <= 12 then
				local home = m:GetPivot()
				local best, bd
				for _, q in lanePts do
					local d = (V(q.X, 0, q.Z) - V(home.X, 0, home.Z)).Magnitude
					if d < REACH and math.abs(q.Y - home.Y) < 25 and (not bd or d < bd) then best, bd = q, d end
				end
				if best then table.insert(sheep, { model = m, home = home, lane = best, area = area, busy = false }) end
			end
		end
	end
end
do
	local per = {}
	for _, s in sheep do per[s.area] = (per[s.area] or 0) + 1 end
	local t = {}
	for a, n in per do table.insert(t, a .. " " .. n) end
	print("SheepServer: " .. #sheep .. " sheep can wander onto lanes (" .. table.concat(t, ", ") .. ")")
end

local outCount = {}
local function carNear(p, r)
	for _, pl in Players:GetPlayers() do
		local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		if seat and (seat.Position - p).Magnitude < r then return true end
	end
	return false
end

-- walk the sheep from where it is to `to`; returns early if `scared` says so
local function walk(s, to, speed, scared)
	local m = s.model
	local from = m:GetPivot()
	local pos = from.Position
	local target = V(to.X, 0, to.Z)
	local yOff = from.Y - groundAt(from.Position).Y
	while m.Parent do
		local flat = V(pos.X, 0, pos.Z)
		local d = target - flat
		if d.Magnitude < 1 then break end
		if scared and scared() then return false end
		local step = math.min(d.Magnitude, speed * 0.1)
		flat += d.Unit * step
		local g = groundAt(V(flat.X, pos.Y, flat.Z))
		pos = V(flat.X, g.Y + yOff, flat.Z)
		local bob = math.sin(os.clock() * speed * 3) * 0.08
		m:PivotTo(CFrame.lookAt(pos, pos + d.Unit) * CFrame.new(0, bob, 0))
		task.wait(0.1)
	end
	return true
end

local function wander(s)
	s.busy = true
	outCount[s.area] = (outCount[s.area] or 0) + 1
	-- a random spot on the lane near its closest point
	local spot = s.lane + V(math.random(-4, 4), 0, math.random(-4, 4))
	local ok = walk(s, spot, SPEED, function() return carNear(s.model:GetPivot().Position, 14) end)
	if ok then
		-- stand about on the lane, nibbling, unless a car comes
		local t0 = os.clock()
		local stay = math.random(15, 40)
		local base = s.model:GetPivot()
		while os.clock() - t0 < stay do
			if carNear(base.Position, 14) then break end
			s.model:PivotTo(base * CFrame.Angles(math.rad(math.sin(os.clock() * 2) * 4), 0, 0))
			task.wait(0.25)
		end
	end
	-- back home (trotting if a car is near)
	local fast = carNear(s.model:GetPivot().Position, 18)
	walk(s, s.home.Position, fast and RUN or SPEED)
	s.model:PivotTo(s.home)
	outCount[s.area] -= 1
	s.busy = false
end

if #sheep > 0 then
	task.spawn(function()
		while true do
			task.wait(math.random(10, 25))
			-- only sheep someone is near enough to see
			local pick = {}
			for _, s in sheep do
				if not s.busy and (outCount[s.area] or 0) < MAX_OUT then
					for _, pl in Players:GetPlayers() do
						local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
						if r and (r.Position - s.home.Position).Magnitude < 600 then table.insert(pick, s) break end
					end
				end
			end
			if #pick > 0 then
				local s = pick[math.random(1, #pick)]
				task.spawn(function()
					local ok, err = pcall(wander, s)
					if not ok then warn("SheepServer: " .. tostring(err)); s.busy = false end
				end)
			end
		end
	end)
end
