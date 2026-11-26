-- DevTools.PerfTools (2026-11-18): phone performance helpers, run from Studio (edit mode).
--   PT.tagFarCull()            tags building models "FarCull" + CullPos / CullRadius (used by PhoneViewDistance)
--   PT.shadowsOff()            small parts stop casting shadows (undo = version history)
--   PT.mergeModel(model, opt)  merges plain parts that never move into fewer pieces; opt.backup = keep a copy
--   PT.unmerge(name)           puts a merged model back from ServerStorage.MergeBackup
--   PT.start(fn, ...)          runs a long job in the background; progress in _G.PT_STATUS (poll it)
--   PT.tagDetail()             (2026-11-19) Performance mode: tags interiors (CullView 80) and small decorations
--                              (CullView 250) as FarCull + PerfOnly, parked cars get PerfView 250. PT.untagDetail() undoes it.
--   ** Never mass-merge again: unions make the place file too big to save (19 Nov). **
-- Every long loop yields (task.wait) so Studio never freezes.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local PT = {}

local function status(s) _G.PT_STATUS = s end

-- never touched: vehicles, characters, AI traffic, the player's cars, time trial arches
local SKIP_ROOTS = { PlayerCars = true, Cars = true, TrafficCars = true, TrafficPool = true, CarWalkers = true,
	TimeTrials = true, TimeTrialRings = true, ShotRings = true, ShotGhost = true, Camera = true }
local function skipped(inst)
	local a = inst
	while a and a ~= workspace do
		if a.Parent == workspace and SKIP_ROOTS[a.Name] then return true end
		if a.Name == "ParkedVehicles" then return true end
		if a:IsA("Model") and a:FindFirstChildOfClass("Humanoid") then return true end
		a = a.Parent
	end
	return false
end

---------------------------------------------------------------- 0. Performance mode tags (only used when a player has Performance mode on)
local INTERIOR = {}
for _, n in { "CeilingLight", "Art", "Chandelier", "Bed", "Vanity", "Pendant", "Toilet", "Sofa", "Kitchen", "Console",
	"Shower", "Lamp", "Mirror", "CoffeeTable", "Wardrobe", "Chair", "Bathtub", "Stool", "Armchair", "Bookshelf",
	"Nightstand", "Dining", "Rug", "Recliner", "Shelf", "Fireplace", "FloorLamp", "SideTable", "Fridge", "FridgeDoor",
	"Treadmill", "Island", "TV", "TowelRail", "Piano", "Lockers", "Desk", "Table", "Bookcase", "Cabinet" } do INTERIOR[n] = true end
local DECOR = {}
for _, n in { "Bench", "Lounger", "Plant", "Urn", "GardenLamp", "Lantern", "PlotFence", "Topiary", "WallLantern",
	"Junk", "Parasol", "PicnicTable", "Planter", "Mailbox", "GardenLights", "Cone", "WashingLine", "FlowerBed",
	"TerraceTable", "Bin", "Bollard", "Pot", "Flowers", "Bush" } do DECOR[n] = true end
-- never tagged: these areas, and anything with a button / seat logic / tag a script uses
local DETAIL_SKIP = { "Jobs", "TimeTrials", "DrivingCentre", "Dealership", "TrafficSignals", "Signs", "Crossings", "ParkedVehicles" }
local function detailSkipped(m)
	if skipped(m) then return true end
	local a = m
	while a and a ~= workspace do
		if table.find(DETAIL_SKIP, a.Name) then return true end
		a = a.Parent
	end
	if #CollectionService:GetTags(m) > 0 and not CollectionService:HasTag(m, "FarCull") then return true end
	for _, d in m:GetDescendants() do
		if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("Humanoid") or d:IsA("ParticleEmitter") then return true end
		if #CollectionService:GetTags(d) > 0 then return true end
	end
	return false
end

function PT.tagDetail()
	local nI, nD, nP, n = 0, 0, 0, 0
	for _, root in { workspace:FindFirstChild("Highcrest"), workspace:FindFirstChild("Town"), workspace:FindFirstChild("Roads"), workspace:FindFirstChild("LakeLife") } do
		for _, m in root:GetDescendants() do
			n += 1
			if n % 2000 == 0 then task.wait() end
			if m:IsA("Model") and (INTERIOR[m.Name] or DECOR[m.Name]) and not CollectionService:HasTag(m, "FarCull") then
				local parts = 0
				for _, d in m:GetDescendants() do if d:IsA("BasePart") then parts += 1 end end
				local cf, size = m:GetBoundingBox()
				if parts > 0 and size.Magnitude < 40 and not detailSkipped(m) then
					CollectionService:AddTag(m, "FarCull")
					m:SetAttribute("CullPos", cf.Position)
					m:SetAttribute("CullRadius", math.floor(size.Magnitude / 2))
					m:SetAttribute("CullView", INTERIOR[m.Name] and 80 or 250)
					m:SetAttribute("PerfOnly", true)
					if INTERIOR[m.Name] then nI += 1 else nD += 1 end
				end
			end
		end
	end
	-- rooms inside houses: only their SMALL parts hide (furniture, fittings, merged furniture pieces); floors, walls and
	-- windows stay, so a building never looks hollow from outside. Big room groups are split into their child rooms.
	local ROOMWORDS = { "Apartment", "Room", "Bedroom", "Living", "Kitchen", "Bath", "Master", "Hall", "Corridor", "Gallery",
		"Landing", "Guest", "Suite", "Lounge", "Study", "Office", "Floor", "Interior", "Inside", "Ensuite", "Dining", "Cinema",
		"Gym", "Library", "Spa", "Wine" }
	local function isRoom(nm) for _, w in ROOMWORDS do if nm:find(w) then return true end end return false end
	local nR = 0
	local function walkRooms(m)
		for _, c in m:GetChildren() do
			if c:IsA("Model") and not CollectionService:HasTag(c, "FarCull") then
				local cf, size = c:GetBoundingBox()
				if isRoom(c.Name) and size.Magnitude <= 120 then
					CollectionService:AddTag(c, "FarCull")
					c:SetAttribute("CullPos", cf.Position)
					c:SetAttribute("CullRadius", math.floor(size.Magnitude / 2))
					c:SetAttribute("CullView", 60)
					c:SetAttribute("SmallOnly", 8)
					c:SetAttribute("PerfOnly", true)
					nR += 1
				else
					walkRooms(c)
				end
			end
		end
	end
	local hh = workspace:FindFirstChild("Highcrest") and workspace.Highcrest:FindFirstChild("Houses")
	if hh then for _, house in hh:GetChildren() do walkRooms(house) task.wait() end end
	local pv = workspace:FindFirstChild("Town") and workspace.Town:FindFirstChild("ParkedVehicles")
	if pv then
		for _, c in pv:GetChildren() do
			if c:IsA("Model") and CollectionService:HasTag(c, "FarCull") then c:SetAttribute("PerfView", 250); nP += 1 end
		end
	end
	return { interiors = nI, decorations = nD, rooms = nR, parkedCars = nP }
end

function PT.untagDetail()
	local n = 0
	for _, m in CollectionService:GetTagged("FarCull") do
		if m:GetAttribute("PerfOnly") then
			CollectionService:RemoveTag(m, "FarCull")
			for _, a in { "CullPos", "CullRadius", "CullView", "PerfOnly", "SmallOnly" } do m:SetAttribute(a, nil) end
			n += 1
		end
		m:SetAttribute("PerfView", nil)
	end
	return n
end

---------------------------------------------------------------- 1. far culling tags
local MIN_PARTS = 40 -- a "building" = a Model with at least this many parts...
local MAX_SIZE = 700 -- ...that isn't bigger than this (bigger = a whole district: look inside it instead)
function PT.tagFarCull()
	local tagged, n = 0, 0
	local function walk(folder)
		for _, ch in folder:GetChildren() do
			n += 1
			if n % 200 == 0 then task.wait() end
			if (ch:IsA("Model") or ch:IsA("Folder")) and not skipped(ch) then
				local count = 0
				for _, d in ch:GetDescendants() do if d:IsA("BasePart") then count += 1 end end
				if ch:IsA("Model") and count >= MIN_PARTS then
					local cf, size = ch:GetBoundingBox()
					if size.Magnitude <= MAX_SIZE then
						CollectionService:AddTag(ch, "FarCull")
						ch:SetAttribute("CullPos", cf.Position)
						ch:SetAttribute("CullRadius", math.floor(size.Magnitude / 2))
						tagged += 1
					else
						walk(ch)
					end
				elseif ch:IsA("Folder") and count >= MIN_PARTS then
					walk(ch)
				end
			end
		end
	end
	walk(workspace)
	return tagged
end

---------------------------------------------------------------- 2. shadows off on small parts
local function isSmall(p)
	local s = p.Size
	local a, c = math.min(s.X, s.Y, s.Z), math.max(s.X, s.Y, s.Z)
	local b = s.X + s.Y + s.Z - a - c
	if a * b * c < 64 then return true end -- bins, plants, signs, bricks, trim, small furniture
	if a < 1.2 and b < 1.2 then return true end -- thin poles, rails, cables, lamp posts
	return false
end
function PT.shadowsOff()
	local off = 0
	local list = workspace:GetDescendants()
	for i, p in list do
		if i % 3000 == 0 then status("shadows " .. i .. "/" .. #list); task.wait() end
		if p:IsA("BasePart") and p.CastShadow and p.Transparency < 1 and isSmall(p) and not skipped(p) then
			p.CastShadow = false
			off += 1
		end
	end
	return off
end

---------------------------------------------------------------- 3. merging
-- Merged: only plain blocks / wedges that never move and that nothing points at:
--   anchored, no children (no decals, lights, prompts, attachments, welds...), no attributes or tags,
--   not a model's PrimaryPart, not used by any weld / ObjectValue, not a name any script looks for.
-- Parts are merged with siblings (same parent) that look the same (material, see-through, collision...)
-- and sit in the same 48-stud box, at most 60 per piece. Each part keeps its own colour.
local CELL = 48
local MAX_PER = 60

-- names scripts look for -------------------------------------------------------
local exactNames, subNames
local CLASSY = { Part = true, Model = true, Folder = true, BasePart = true, MeshPart = true, WedgePart = true,
	UnionOperation = true, Humanoid = true }
local function addSub(pat)
	-- a match / find pattern: keep its plain text before any pattern symbol (3+ letters), e.g. "^Lamp%d+" -> "Lamp"
	pat = (pat:gsub("^%^", ""))
	local plain = pat:match("^([%w_ ]+)")
	if plain and #plain >= 3 and not CLASSY[plain] then subNames[plain] = true end
end
-- only scripts that run in the game count (not the building kits in DevTools, old backups or car store scripts)
local function runs(s)
	local path = s:GetFullName()
	if path:match("^ServerStorage%.") then
		local top = path:match("^ServerStorage%.([^%.]+)")
		if top == "DevTools" or top == "ScriptBackups" or top == "MergeBackup" or top:match("^Creator") or top:match("^Store_") then return false end
	end
	if s:IsA("BaseScript") and not s.Enabled then return false end
	return true
end

-- words after a dot that are really properties / enum items (part.Position, Enum.Material.Glass), not child names
local notChild
local function buildNotChild()
	notChild = {}
	for _, e in Enum:GetEnums() do
		notChild[tostring(e)] = true
		for _, item in e:GetEnumItems() do notChild[item.Name] = true end
	end
	local samples = { Instance.new("Part"), Instance.new("Model"), Instance.new("Humanoid"), Instance.new("TextButton"),
		Instance.new("ScreenGui"), Instance.new("Sound"), Instance.new("VehicleSeat"), Instance.new("ProximityPrompt"),
		Instance.new("PointLight"), Instance.new("Frame"), Instance.new("UIStroke"), workspace, game:GetService("Lighting") }
	return samples
end
local function isProp(samples, w)
	if notChild[w] then return true end
	local okS, svc = pcall(function() return game:FindService(w) end)
	if okS and svc then return true end
	for _, inst in samples do
		local ok, v = pcall(function() return inst[w] end)
		if ok and v ~= nil and typeof(v) ~= "Instance" then return true end
		if ok and typeof(v) == "Instance" and v.Parent ~= inst then return true end -- Parent, PrimaryPart, CurrentCamera...
	end
	return false
end

function PT.scanScripts()
	exactNames, subNames = {}, {}
	local dotNames = {}
	local samples = buildNotChild()
	for _, s in game:GetDescendants() do
		if s:IsA("LuaSourceContainer") and runs(s) then
			local ok, src = pcall(function() return s.Source end)
			if ok and src then
				for w in src:gmatch('FindFirstChild%w*%(%s*"([^"]+)"') do exactNames[w] = true end
				for w in src:gmatch('WaitForChild%(%s*"([^"]+)"') do exactNames[w] = true end
				for w in src:gmatch('FindFirstAncestor%w*%(%s*"([^"]+)"') do exactNames[w] = true end
				for w in src:gmatch('%[%s*"([^"]+)"%s*%]') do exactNames[w] = true end
				for w in src:gmatch('Name%s*==%s*"([^"]+)"') do exactNames[w] = true end
				for w in src:gmatch('"([^"]+)"%s*==%s*[%w_%.]*Name') do exactNames[w] = true end
				for w in src:gmatch('[%w_%)%]]%.([%a_][%w_]*)') do dotNames[w] = true end -- model.Door, workspace.Town ...
				-- anything compared with == (e.g. d.Name:sub(1, 8) == "Pavement") also protects names that START with it
				for w in src:gmatch('==%s*"([%w_ ]+)"') do exactNames[w] = true if #w >= 4 then subNames[w] = true end end
				for w in src:gmatch('"([%w_ ]+)"%s*==') do exactNames[w] = true if #w >= 4 then subNames[w] = true end end
				for w in src:gmatch('match%(%s*"([^"]+)"') do addSub(w) end
				for w in src:gmatch('find%(%s*"([^"]+)"') do addSub(w) end
				for w in src:gmatch('match%([^,%)]+,%s*"([^"]+)"') do addSub(w) end -- string.match(x, "pat")
				for w in src:gmatch('find%([^,%)]+,%s*"([^"]+)"') do addSub(w) end
			end
		end
	end
	for w in dotNames do
		if not exactNames[w] and not isProp(samples, w) then exactNames[w] = true end
	end
	for _, inst in samples do if inst ~= workspace and inst.ClassName ~= "Lighting" then inst:Destroy() end end
	for c in CLASSY do exactNames[c] = nil end
	local ne, ns = 0, 0
	for _ in exactNames do ne += 1 end
	for _ in subNames do ns += 1 end
	return ne, ns
end
local function nameUsed(name)
	if exactNames[name] then return true end
	for s in subNames do if string.find(name, s, 1, true) then return true end end
	return false
end
function PT.nameUsed(name) if not exactNames then PT.scanScripts() end return nameUsed(name) end

-- parts other things point at -----------------------------------------------------
local pointedAt -- set of parts referenced by ObjectValues anywhere in the game
local function scanPointers()
	pointedAt = {}
	for _, v in game:GetDescendants() do
		if v:IsA("ObjectValue") and v.Value and v.Value:IsA("BasePart") then pointedAt[v.Value] = true end
	end
end

local MERGEABLE = { Part = true, WedgePart = true, CornerWedgePart = true }
local nameCache = {}
local function protectedByName(inst)
	local v = nameCache[inst.Name]
	if v == nil then v = nameUsed(inst.Name); nameCache[inst.Name] = v end
	return v
end

PT.allowUnions = false -- set true to also merge existing unions (not ones this tool made, they're already merged)
local function whyNot(p, protect)
	local okClass = MERGEABLE[p.ClassName] or (PT.allowUnions and p.ClassName == "UnionOperation" and p.Name ~= "Merged")
	if not okClass then return "class" end
	if not p.Anchored then return "unanchored" end
	if p.Transparency >= 1 then return "invisible" end
	if #p:GetChildren() > 0 then return "children" end
	if next(p:GetAttributes()) ~= nil or #CollectionService:GetTags(p) > 0 then return "attr/tag" end
	if protect[p] or pointedAt[p] then return "pointed" end
	if protectedByName(p) then return "name" end
	return nil
end

function PT.countParts(model)
	local n = 0
	for _, d in model:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
	return n
end

local function protectSet(model)
	local protect = {}
	local all = model:GetDescendants()
	for i, d in all do
		if i % 3000 == 0 then task.wait() end
		if d:IsA("Model") and d.PrimaryPart then protect[d.PrimaryPart] = true end
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("NoCollisionConstraint") then
			if d.Part0 then protect[d.Part0] = true end
			if d.Part1 then protect[d.Part1] = true end
		end
	end
	if model:IsA("Model") and model.PrimaryPart then protect[model.PrimaryPart] = true end
	return protect, all
end

-- dry run: how many parts could be merged, and why the rest can't
function PT.survey(model)
	if not exactNames then PT.scanScripts() end
	if not pointedAt then scanPointers() end
	local protect, all = protectSet(model)
	local why, total, ok = {}, 0, 0
	for i, p in all do
		if i % 3000 == 0 then task.wait() end
		if p:IsA("BasePart") then
			total += 1
			local r = whyNot(p, protect)
			if r then why[r] = (why[r] or 0) + 1 else ok += 1 end
		end
	end
	return { total = total, mergeable = ok, why = why }
end

function PT.mergeModel(model, opt)
	opt = opt or {}
	if not exactNames then PT.scanScripts() end
	if not pointedAt then scanPointers() end
	local before = PT.countParts(model)
	if opt.backup then
		local bf = ServerStorage:FindFirstChild("MergeBackup") or Instance.new("Folder")
		bf.Name = "MergeBackup"
		bf.Parent = ServerStorage
		if not bf:FindFirstChild(model.Name) then
			local copy = model:Clone()
			copy:SetAttribute("WasAt", model.Parent:GetFullName())
			copy.Parent = bf
		end
	end
	local protect, all = protectSet(model)
	-- opt.keepSlabs: leave solid flat slabs alone (road / pavement surfaces you drive or walk on stay exactly as they are)
	if opt.keepSlabs then
		for _, p in all do
			if p:IsA("BasePart") and p.CanCollide then
				local s = p.Size
				local a, c = math.min(s.X, s.Y, s.Z), math.max(s.X, s.Y, s.Z)
				local b = s.X + s.Y + s.Z - a - c
				if a < 4 and b > 6 then protect[p] = true end
			end
		end
	end
	-- where a merged piece goes: small furniture models (under SMALL parts, name not used by a script) are
	-- merged into the room around them, so a bed, a sofa and the floor can share pieces
	local partCount = {}
	local function countIn(m)
		local n = partCount[m]
		if n then return n end
		n = 0
		for _, d in m:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
		partCount[m] = n
		return n
	end
	local function owner(p)
		local o = p.Parent
		while o ~= model and o:IsA("Model") and o.Parent and countIn(o) < (opt.small or 30) and not protectedByName(o)
			and not CollectionService:HasTag(o, "FarCull") and next(o:GetAttributes()) == nil do
			o = o.Parent
		end
		return o
	end
	-- group parts that can share one piece
	local byParent = {}
	for i, p in all do
		if i % 2000 == 0 then task.wait() end
		if p:IsA("BasePart") and p.Parent and whyNot(p, protect) == nil then
			local c = p.Position
			local k = table.concat({
				p.Material.Name, p.MaterialVariant, string.format("%.2f", p.Transparency), string.format("%.2f", p.Reflectance),
				tostring(p.CanCollide), tostring(p.CastShadow), tostring(p.CanQuery), tostring(p.CanTouch), p.CollisionGroup,
				math.floor(c.X / CELL), math.floor(c.Y / CELL), math.floor(c.Z / CELL),
			}, "|")
			local o = owner(p)
			local g = byParent[o]
			if not g then g = {}; byParent[o] = g end
			g[k] = g[k] or {}
			table.insert(g[k], p)
		end
	end
	local made, used, failed, done = 0, 0, 0, 0
	for parent, groups in byParent do
		for _, list in groups do
			local i = 1
			while i <= #list do
				local chunk = table.move(list, i, math.min(#list, i + MAX_PER - 1), 1, {})
				i += MAX_PER
				if #chunk >= 3 then
					local first = chunk[1]
					local others = table.move(chunk, 2, #chunk, 1, {})
					-- things you can't bump into only need a simple shape for collision (much quicker to make);
					-- they also stop catching clicks and rays so their box can't block a prompt behind them
					local solid = first.CanCollide
					local fid = solid and Enum.CollisionFidelity.PreciseConvexDecomposition or Enum.CollisionFidelity.Box
					local ok, u = pcall(function()
						return first:UnionAsync(others, fid, Enum.RenderFidelity.Precise)
					end)
					if ok and u then
						u.UsePartColor = false -- every part keeps its own colour
						u.Anchored = true
						u.Material, u.MaterialVariant = first.Material, first.MaterialVariant
						u.Transparency, u.Reflectance = first.Transparency, first.Reflectance
						u.CanCollide, u.CastShadow, u.CanQuery, u.CanTouch = first.CanCollide, first.CastShadow, first.CanQuery, first.CanTouch
						u.CollisionGroup = first.CollisionGroup
						if not solid then u.CanQuery, u.CanTouch = false, false end
						u.Name = "Merged"
						u.Parent = parent
						for _, p in chunk do p:Destroy() end
						made += 1
						used += #chunk
					else
						failed += 1
						if not _G.PT_FIRST_FAIL then _G.PT_FIRST_FAIL = tostring(u) end
					end
					done += 1
					if opt.label then status(opt.label .. ": " .. done .. " pieces") end
					task.wait()
				end
			end
		end
	end
	-- furniture models left with nothing in them are removed
	local emptied = 0
	for _, d in model:GetDescendants() do
		if d:IsA("Model") and d.Parent and #d:GetChildren() == 0 and not protectedByName(d) and next(d:GetAttributes()) == nil then
			d:Destroy()
			emptied += 1
		end
	end
	return { name = model.Name, before = before, after = PT.countParts(model), pieces = made, partsMerged = used, failed = failed, emptyModels = emptied }
end

function PT.unmerge(name)
	local bf = ServerStorage:FindFirstChild("MergeBackup")
	local copy = bf and bf:FindFirstChild(name)
	if not copy then return "no backup for " .. name end
	local parent = game
	for seg in string.gmatch(copy:GetAttribute("WasAt") or "", "[^%.]+") do
		parent = parent:FindFirstChild(seg)
		if not parent then return "the place it was in is gone" end
	end
	local live = parent:FindFirstChild(name)
	if live then live:Destroy() end
	local c = copy:Clone()
	c:SetAttribute("WasAt", nil)
	c.Parent = parent
	return "restored " .. name
end

-- run a long job without the Studio call timing out: PT.start(PT.mergeModel, model, {backup = true, label = "X"})
function PT.start(fn, ...)
	local args = table.pack(...)
	_G.PT_RESULT = nil
	status("starting")
	task.spawn(function()
		local ok, res = pcall(fn, table.unpack(args, 1, args.n))
		if ok then _G.PT_RESULT = res else _G.PT_RESULT = "ERROR: " .. tostring(res) end
		status("done")
	end)
	return "started"
end

return PT
