-- ViewDistance (2026-11-19; was PhoneViewDistance from 18 Nov). Hides far-away things on THIS screen only.
-- Models tagged "FarCull" (DevTools.PerfTools) carry: CullPos (centre), CullRadius (half size), and optionally
--   CullView   own distance (default 1,200; parked cars 400, interiors 60, decorations 250)
--   PerfView   distance used instead when Performance mode is on (parked cars 250)
--   PerfOnly   only used when Performance mode is on (interiors, rooms, small decorations)
--   SmallOnly  only parts up to this size hide (rooms: floors, walls and windows always stay)
-- Who uses which rules:
--   computer, Performance mode off: nothing hides
--   phone/tablet, Performance mode off: the normal rules (buildings 1,200, parked cars 400)
--   Performance mode on (any device): normal rules + PerfOnly ones, with PerfView distances
-- Performance mode is decided by the PerformanceMode script (LocalPlayer attribute "PerfActive").
-- Hiding = LocalTransparencyModifier 1; lights / signs on a hidden model are switched off on this screen too.
-- Work is spread over frames (no stutter). A model inside another tagged model looks after its own parts.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local TOUCH = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

local VIEW = 1200
local PER_FRAME = 400

local tagged = {} -- [model] = true (everything tagged, active or not)
local models = {} -- [model] = state, only the ACTIVE ones
local queue = {}
local perf = false

local function wanted(m)
	if m:GetAttribute("PerfOnly") then return perf end
	return TOUCH or perf
end

-- the nearest active tagged model above d (or nil)
local function ownerOf(d)
	local a = d.Parent
	while a and a ~= workspace do
		if models[a] then return a end
		a = a.Parent
	end
	return nil
end

local function partOk(st, d)
	if st.small then
		local p = d:IsA("BasePart") and d or d.Parent -- a decal goes with the part it's on
		if not (p and p:IsA("BasePart")) then return false end
		local s = p.Size
		return math.max(s.X, s.Y, s.Z) <= st.small
	end
	return true
end

local ownList -- (below)
local function activate(m)
	if models[m] then return end
	local p = m:GetAttribute("CullPos")
	if typeof(p) ~= "Vector3" then return end
	local view = (perf and m:GetAttribute("PerfView")) or m:GetAttribute("CullView") or VIEW
	local st = { pos = p, radius = m:GetAttribute("CullRadius") or 0, view = view, margin = math.min(80, view * 0.25),
		small = m:GetAttribute("SmallOnly"), hidden = false, applied = false, off = {} }
	models[m] = st
	st.conn = m.DescendantAdded:Connect(function(d)
		if st.applied and (d:IsA("BasePart") or d:IsA("Decal")) and ownerOf(d) == m and partOk(st, d) then
			d.LocalTransparencyModifier = 1
		end
	end)
	-- this model looks after its own parts from now on and starts "shown": undo anything a model around it hid
	-- (with streaming, a room can arrive before the furniture inside it, so the room may have hidden it first)
	for _, d in ownList(m) do
		if (d:IsA("BasePart") or d:IsA("Decal")) and d.LocalTransparencyModifier == 1 then d.LocalTransparencyModifier = 0 end
	end
end

-- the parts this model looks after (not the ones inside an active tagged model within it)
function ownList(m)
	local out = {}
	local function walk(x)
		for _, c in x:GetChildren() do
			if not models[c] then
				table.insert(out, c)
				walk(c)
			end
		end
	end
	walk(m)
	return out
end

-- show everything this model hid, right now (used when the rules change)
local function showNow(m, st)
	for _, d in ownList(m) do
		if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = 0 end
	end
	for l in st.off do if l.Parent then l.Enabled = true end end
	table.clear(st.off)
end

local work
local function deactivateAll()
	work = nil
	table.clear(queue)
	-- inner models first, so an outer model's show doesn't skip their parts afterwards
	local list = {}
	for m, st in models do table.insert(list, { m, st }) end
	-- (also the ones still being hidden: some of their parts may already be see-through)
	for _, e in list do if e[2].applied or e[2].hidden then showNow(e[1], e[2]) end end
	for _, e in list do
		if e[2].conn then e[2].conn:Disconnect() end
		models[e[1]] = nil
	end
end

local function rebuild()
	deactivateAll()
	for m in tagged do
		if m.Parent and wanted(m) then activate(m) end
	end
end

local function onTagged(m)
	if not m:IsA("Model") then return end
	tagged[m] = true
	if wanted(m) then activate(m) end
end
local function onUntagged(m)
	tagged[m] = nil
	local st = models[m]
	if st then
		if m.Parent and (st.applied or st.hidden) then showNow(m, st) end
		if st.conn then st.conn:Disconnect() end
		models[m] = nil
	end
end
for _, m in CollectionService:GetTagged("FarCull") do onTagged(m) end
CollectionService:GetInstanceAddedSignal("FarCull"):Connect(onTagged)
CollectionService:GetInstanceRemovedSignal("FarCull"):Connect(onUntagged)

-- Performance mode switched on/off: start again with the new rules
local function readPerf()
	local now = player:GetAttribute("PerfActive") == true
	if now ~= perf then
		perf = now
		rebuild()
	end
end
player:GetAttributeChangedSignal("PerfActive"):Connect(readPerf)
readPerf()

-- apply queued changes a few hundred parts at a time; a job always uses the model's CURRENT state
RunService.Heartbeat:Connect(function()
	local budget = PER_FRAME
	while budget > 0 do
		if not work then
			local m = table.remove(queue, 1)
			if not m then return end
			local st = models[m]
			if st and m.Parent and st.applied ~= st.hidden then
				work = { m = m, st = st, list = ownList(m), i = 1, hide = st.hidden }
			end
		else
			local list, hide, st = work.list, work.hide, work.st
			while budget > 0 and work.i <= #list do
				local d = list[work.i]
				work.i += 1
				if d.Parent then
					if (d:IsA("BasePart") or d:IsA("Decal")) and partOk(st, d) then
						d.LocalTransparencyModifier = hide and 1 or 0
						budget -= 1
					elseif (d:IsA("Light") or d:IsA("SurfaceGui") or d:IsA("BillboardGui")) and not st.small then
						-- only switch back on what this script switched off (some lights are off by day)
						if hide and d.Enabled then
							d.Enabled = false
							st.off[d] = true
						elseif not hide and st.off[d] then
							d.Enabled = true
							st.off[d] = nil
						end
					end
				end
			end
			if work.i > #list then
				st.applied = hide
				if st.hidden ~= hide then table.insert(queue, 1, work.m) end
				work = nil
			end
		end
	end
end)

-- check distances twice a second
task.spawn(function()
	while true do
		task.wait(0.5)
		local cam = workspace.CurrentCamera
		if cam then
			local c = cam.CFrame.Position
			for m, st in models do
				if not m.Parent then
					onUntagged(m)
				else
					local d = (st.pos - c).Magnitude - st.radius
					if not st.hidden and d > st.view then
						st.hidden = true
						table.insert(queue, m)
					elseif st.hidden and d < st.view - st.margin then
						st.hidden = false
						table.insert(queue, 1, m)
					end
				end
			end
		end
	end
end)
