-- LakeLifeClient (round 33): the fish, ducks and water weeds of the Gorsedale lake move on each player's own
-- screen (nothing is sent over the network). Fish wander about under the water and dart away from swimmers,
-- ducks paddle about on top, weeds sway. Only runs while the camera is near the lake.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local root = workspace:WaitForChild("LakeLife", 60)
if not root then return end

local CX, CZ = root:GetAttribute("CX"), root:GetAttribute("CZ")
local RX, RZ = root:GetAttribute("RX"), root:GetAttribute("RZ")
local TOP = root:GetAttribute("Top")
local V = Vector3.new
local rng = Random.new()
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }
rp.IgnoreWater = true

local function bedAt(x, z)
	local r = workspace:Raycast(V(x, TOP + 30, z), V(0, -120, 0), rp)
	return r and r.Position.Y or (TOP - 6)
end
local function randomSpot(eMax)
	local a, r = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber()) * eMax
	return CX + math.cos(a) * r * RX, CZ + math.sin(a) * r * RZ
end

-- a model's parts as offsets from its main part, so we can move it with one CFrame
local function rig(model)
	local main = model.PrimaryPart
	if not main then return nil end
	local parts, rel = {}, {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then table.insert(parts, p) table.insert(rel, main.CFrame:ToObjectSpace(p.CFrame)) end
	end
	return { model = model, main = main, parts = parts, rel = rel, cf = main.CFrame, speed = model:GetAttribute("Speed") or 4, size = model:GetAttribute("Size") or 1 }
end

-- (the place streams: models arrive (and leave) as the player moves, so this list is checked every 2 s)
local fish, ducks, stems = {}, {}, {}
local known = {}
local newFishTarget, newDuckTarget
local function rescan()
	for _, list in { fish, ducks } do
		for i = #list, 1, -1 do if not list[i].main.Parent then known[list[i].model] = nil table.remove(list, i) end end
	end
	for i = #stems, 1, -1 do if not stems[i].part.Parent then known[stems[i].part] = nil table.remove(stems, i) end end
	for _, m in root.Fish:GetChildren() do
		if not known[m] and m.PrimaryPart and #m:GetChildren() >= 5 then local r = rig(m) if r then known[m] = true newFishTarget(r) table.insert(fish, r) end end
	end
	for _, m in root.Ducks:GetChildren() do
		if not known[m] and m.PrimaryPart and #m:GetChildren() >= 4 then local r = rig(m) if r then known[m] = true newDuckTarget(r) table.insert(ducks, r) end end
	end
	for _, clump in root.Weeds:GetChildren() do
		for _, s in clump:GetChildren() do
			local base = s:GetAttribute("Base")
			if base and not known[s] then
				known[s] = true
				table.insert(stems, { part = s, base = base, rel = base:ToObjectSpace(s.CFrame), phase = s:GetAttribute("Phase") or 0 })
			end
		end
	end
end

function newFishTarget(f)
	local x, z = randomSpot(0.85)
	local bed = bedAt(x, z)
	local y = rng:NextNumber(math.min(bed + 1.5, TOP - 2), TOP - 1.5)
	f.target = V(x, y, z)
end
function newDuckTarget(d)
	local x, z = randomSpot(0.75)
	d.target = V(x, TOP + 0.45, z)
end
task.spawn(function()
	while true do
		pcall(rescan)
		task.wait(2)
	end
end)

local function place(r, cf, tailYaw)
	local cfs = table.create(#r.parts)
	for i, p in r.parts do
		local rc = r.rel[i]
		if tailYaw and p.Name == "Tail" then
			-- wiggle the tail about its front edge
			local hinge = CFrame.new(rc.Position - V(0, 0, p.Size.Z / 2))
			rc = hinge * CFrame.Angles(0, tailYaw, 0) * CFrame.new(0, 0, p.Size.Z / 2)
		end
		cfs[i] = cf * rc
	end
	workspace:BulkMoveTo(r.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	r.cf = cf
end

local acc, accW = 0, 0
local clock = 0
RunService.Heartbeat:Connect(function(dt)
	clock += dt
	acc += dt
	if acc < 1 / 30 then return end
	local step = acc
	acc = 0
	local cam = workspace.CurrentCamera
	if not cam then return end
	local cp = cam.CFrame.Position
	local far = (V(cp.X, 0, cp.Z) - V(CX, 0, CZ)).Magnitude
	if far > RX + 400 then return end
	local char = Players.LocalPlayer.Character
	local me = char and char:FindFirstChild("HumanoidRootPart")
	local myPos = me and me.Position
	-- fish
	for _, f in fish do
		local pos = f.cf.Position
		local speed = f.speed
		local goal = f.target
		if myPos and (myPos - pos).Magnitude < 12 then
			-- a swimmer is close: dart away
			local away = (pos - myPos)
			away = V(away.X, away.Y * 0.3, away.Z)
			if away.Magnitude > 0.1 then goal = pos + away.Unit * 20 speed *= 3 end
		end
		local d = goal - pos
		if d.Magnitude < 2 then newFishTarget(f) d = f.target - pos end
		local dir = d.Unit
		-- turn smoothly towards where it is going
		local look = f.cf.LookVector:Lerp(dir, math.min(1, step * 2.5))
		if look.Magnitude < 0.01 then look = dir end
		local np = pos + look.Unit * speed * step
		local ny = math.clamp(np.Y, -100, TOP - 1)
		np = V(np.X, ny, np.Z)
		local wig = math.sin(clock * (6 + speed) + f.size) * 0.45
		place(f, CFrame.lookAt(np, np + look.Unit), wig)
	end
	-- ducks
	for _, d in ducks do
		local pos = d.cf.Position
		local dd = d.target - pos
		if dd.Magnitude < 2 then newDuckTarget(d) dd = d.target - pos end
		local flat = V(dd.X, 0, dd.Z)
		local look = d.cf.LookVector:Lerp(flat.Unit, math.min(1, step * 1.2))
		look = V(look.X, 0, look.Z)
		if look.Magnitude < 0.01 then look = flat.Unit end
		local np = pos + look.Unit * d.speed * step
		np = V(np.X, TOP + 0.45 + math.sin(clock * 2 + d.speed) * 0.08, np.Z)
		place(d, CFrame.lookAt(np, np + look.Unit))
	end
	-- weeds sway (only when quite close, 15 times a second)
	accW += step
	if far < RX + 150 and accW > 1 / 15 then
		accW = 0
		local parts, cfs = {}, {}
		for _, s in stems do
			local a = math.sin(clock * 0.9 + s.phase) * 0.09
			local b = math.cos(clock * 0.7 + s.phase * 1.3) * 0.06
			table.insert(parts, s.part)
			table.insert(cfs, s.base * CFrame.Angles(a, 0, b) * s.rel)
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
