-- ParkedCarSwap (developer tool used by Claude): swaps the town's parked cars (Town.ParkedVehicles) for
-- light, static copies of the detailed AI traffic models (ServerStorage.TrafficCars, Detailed + Class).
-- Everyday C1 cars are the most common, C3 / C4 rare. Each spot gets a car that fits the space in front of
-- and behind it (other parked cars, walls, poles). Copies drop tiny details, are anchored, only their
-- invisible Hull box collides, and they stream as one piece with a low-detail look far away.
-- PS.run({ seed = 7 }) -> summary string. Bikes are left alone.

local PS = {}
local V = Vector3.new
local CLASS_WEIGHT = { 50, 32, 12, 6 }
local OLD_LEN = 12.5
-- spots that must keep a normal-length car (the parallel-parking test gap on the High Street)
local KEEP_SHORT = { { pos = V(-153, 0, -219), r = 34 } }

local function maxDim(p) return math.max(p.Size.X, p.Size.Y, p.Size.Z) end

-- a light static copy of a traffic template (built once per template)
local light = {}
local function lightCopy(t)
	if light[t] then return light[t] end
	local m = t:Clone()
	local top = -math.huge
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			local n = d.Name
			if n ~= "Hull" and (n:match("^Brake") or n:match("^Ind") or d.Transparency >= 0.99 or (maxDim(d) < 0.8 and n ~= "tire")) then
				d:Destroy()
			else
				d.Anchored = true
				if n ~= "Hull" then
					d.CanCollide = false; d.CanTouch = false; d.CanQuery = false
					top = math.max(top, d.Position.Y + d.Size.Y / 2)
				end
			end
		elseif d:IsA("WeldConstraint") or d:IsA("Weld") or d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	-- the Hull becomes the car's solid box (road is y = 0 in the template)
	local hull = m.Hull
	local h = math.max(2, top - 0.6)
	hull.Size = V(hull.Size.X, h, hull.Size.Z)
	hull.CFrame = CFrame.new(hull.Position.X, 0.45 + h / 2, hull.Position.Z)
	hull.CanCollide = true; hull.CanQuery = true; hull.CanTouch = false
	hull.Anchored = true
	m.PrimaryPart = hull
	-- pivot: on the road, centre of the car, facing forwards (-Z) (a model with a PrimaryPart uses its PivotOffset)
	hull.PivotOffset = CFrame.new(0, -hull.Position.Y, 0)
	m:SetAttribute("AITraffic", nil)
	m:SetAttribute("ParkedModel", t.Name)
	pcall(function() m.LevelOfDetail = Enum.ModelLevelOfDetail.StreamingMesh end)
	pcall(function() m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic end)
	light[t] = m
	return m
end

-- how much longer than the old 12.5 car this spot can take (studs, total)
local function roomAt(car, cf, all, overlap)
	local front, back = 4, 4 -- at most +4 each end
	for _, o in all do
		if o ~= car then
			local l = cf:PointToObjectSpace(o.cf.Position)
			if math.abs(l.X) < 4.8 and math.abs(l.Z) < 40 then
				local gap = math.abs(l.Z) - OLD_LEN
				local each = math.max(0, gap / 2 - 0.7)
				if l.Z < 0 then front = math.min(front, each) else back = math.min(back, each) end
			end
		end
	end
	-- walls, poles, bins, buildings (anything solid and taller than a kerb)
	local function clearTo(dir, limit)
		local ok = 0
		for e = 0.5, limit, 0.5 do
			local centre = cf * CFrame.new(0, 2.6, dir * (OLD_LEN / 2 + e / 2))
			local hits = workspace:GetPartBoundsInBox(centre, V(5.6, 3.6, e), overlap)
			local blocked = false
			for _, p in hits do
				if p.Position.Y + p.Size.Y / 2 > 1.3 then blocked = true break end
			end
			if blocked then break end
			ok = e
		end
		return ok
	end
	front = clearTo(-1, front)
	back = clearTo(1, back)
	return OLD_LEN + 2 * math.min(front, back)
end

-- one parked car at a ground point facing `cf` (LookVector = the car's front), picked by class weight
-- from the models no longer than maxLen. Returns the model (parented to `parent`).
function PS.place(cf, rng, maxLen, parent, name)
	local byClass = { {}, {}, {}, {} }
	for _, t in game.ServerStorage.TrafficCars:GetChildren() do
		if t:GetAttribute("Detailed") and t:GetAttribute("Class") and (t:GetAttribute("Length") or 17) <= (maxLen or 99) then
			table.insert(byClass[t:GetAttribute("Class")], t)
		end
	end
	local r, pick = rng:NextNumber() * 100, nil
	for k = 1, 4 do
		r -= CLASS_WEIGHT[k]
		if r <= 0 and #byClass[k] > 0 then pick = byClass[k][rng:NextInteger(1, #byClass[k])] break end
	end
	if not pick then for k = 1, 4 do if #byClass[k] > 0 then pick = byClass[k][rng:NextInteger(1, #byClass[k])] break end end end
	local c = lightCopy(pick):Clone()
	c:PivotTo(cf)
	c.Name = name or ("Parked_" .. pick.Name)
	c:SetAttribute("Class", pick:GetAttribute("Class"))
	c.Parent = parent
	return c
end

-- PS.tidyKerbside(): kerbside cars (not bays / car parks) hug the kerb, are no wider than MAX_W, and are never
-- parked right opposite another car, so a car can always get through between them.
function PS.tidyKerbside(opt)
	opt = opt or {}
	local MAX_W, MIN_GAP = opt.maxW or 8.4, opt.minGap or 12.5
	local rng = Random.new(opt.seed or 5)
	local pv = workspace.Town.ParkedVehicles
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Roads }
	local function onRoad(p)
		local h = workspace:Raycast(V(p.X, 5, p.Z), V(0, -8, 0), rp)
		return h and h.Instance.Material == Enum.Material.Asphalt and h.Position.Y < 0.5
	end
	local function widthOf(m) local h = m:FindFirstChild("Hull"); return h and h.Size.X + 0.8 or 6.4 end
	local function lenOf(m) local h = m:FindFirstChild("Hull"); return h and h.Size.Z + 0.8 or 12.5 end
	local cars = {}
	for _, m in pv:GetChildren() do
		local n = m.Name
		if m:IsA("Model") and not n:find("Bike") and not n:find("Bay") and not n:find("Supermarket") and not n:find("OfficeVisitor") then
			table.insert(cars, m)
		end
	end
	local swapped, shifted, removed = 0, 0, 0
	-- 1. too wide for the kerb: swap for a narrower model
	local narrow = {}
	for _, t in game.ServerStorage.TrafficCars:GetChildren() do
		if t:GetAttribute("Detailed") and t:GetAttribute("Class") and t.Hull.Size.X + 0.8 <= MAX_W then
			narrow[t:GetAttribute("Class")] = narrow[t:GetAttribute("Class")] or {}
			table.insert(narrow[t:GetAttribute("Class")], t)
		end
	end
	for i, m in cars do
		if widthOf(m) > MAX_W then
			local c = m:GetAttribute("Class") or 1
			local list = narrow[c] or narrow[1]
			local pick = list[rng:NextInteger(1, #list)]
			local nm = lightCopy(pick):Clone()
			if pick:GetAttribute("Length") > lenOf(m) - 0.8 + 0.5 then
				local s = math.max(0.86, (lenOf(m) - 0.8) / pick:GetAttribute("Length"))
				if s < 1 then nm:ScaleTo(s) end
			end
			nm:PivotTo(m:GetPivot())
			nm.Name = m.Name
			nm:SetAttribute("Class", pick:GetAttribute("Class"))
			nm.Parent = pv
			m:Destroy()
			cars[i] = nm
			swapped += 1
		end
	end
	-- 2. hug the kerb: slide sideways so the kerb-side edge is 0.4 from the road edge
	for _, m in cars do
		local cf = m:GetPivot()
		local right = cf.RightVector
		local function edge(dir)
			for k = 1, 80 do
				if not onRoad(cf.Position + right * dir * (k * 0.25)) then return k * 0.25 end
			end
			return 20
		end
		local a, b = edge(1), edge(-1)
		local near, dir = a, 1
		if b < a then near, dir = b, -1 end
		local want = widthOf(m) / 2 - 0.4 + 0.4 -- half width + 0.4 clearance (hull is 0.8 narrower than the body)
		local move = near - want
		if math.abs(move) > 0.15 and math.abs(move) < 4 and near < 9 and near > 1.5 then
			m:PivotTo(cf + right * dir * move)
			shifted += 1
		end
	end
	-- 3. no cars right opposite each other
	local gone = {}
	for i, a in cars do
		if not gone[a] then
			local ca = a:GetPivot()
			for j, b in cars do
				if j ~= i and not gone[b] then
					local l = ca:PointToObjectSpace(b:GetPivot().Position)
					if math.abs(l.Z) < (lenOf(a) + lenOf(b)) / 2 - 1 and math.abs(l.X) > 3 and math.abs(l.X) < 30 then
						local gap = math.abs(l.X) - (widthOf(a) + widthOf(b)) / 2
						if gap < MIN_GAP then
							gone[b] = true
						end
					end
				end
			end
		end
	end
	local keep = game.ServerStorage:FindFirstChild("ParkedVehicles_Removed") or Instance.new("Folder")
	keep.Name = "ParkedVehicles_Removed"
	keep.Parent = game.ServerStorage
	for m in gone do m.Parent = keep; removed += 1 end
	return string.format("kerbside %d: narrower %d, moved to kerb %d, removed opposite %d", #cars, swapped, shifted, removed)
end

function PS.run(opt)
	opt = opt or {}
	local rng = Random.new(opt.seed or 7)
	local pv = workspace.Town.ParkedVehicles
	local byClass = { {}, {}, {}, {} }
	for _, t in game.ServerStorage.TrafficCars:GetChildren() do
		if t:GetAttribute("Detailed") and t:GetAttribute("Class") then
			table.insert(byClass[t:GetAttribute("Class")], { t = t, len = t:GetAttribute("Length") or 17 })
		end
	end
	local shortest
	for c = 1, 4 do for _, e in byClass[c] do if not shortest or e.len < shortest.len then shortest = e end end end
	-- spots
	local all = {}
	for _, m in pv:GetChildren() do
		if m:IsA("Model") and not m.Name:find("Bike") and not m:GetAttribute("ParkedModel") then
			local bcf, bsz = m:GetBoundingBox()
			local look = m:GetPivot().LookVector
			local ground = bcf.Position - V(0, bsz.Y / 2, 0)
			table.insert(all, { m = m, cf = CFrame.lookAt(ground, ground + V(look.X, 0, look.Z)) })
		end
	end
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { pv, workspace.Terrain }
	for _, n in { "Roads", "Cars", "TrafficCars", "CarStyleTrial" } do if workspace:FindFirstChild(n) then table.insert(ex, workspace[n]) end end
	overlap.FilterDescendantsInstances = ex
	overlap.RespectCanCollide = true
	local tally, n, scaled = { 0, 0, 0, 0 }, 0, 0
	for i, s in all do
		local allowed = math.min(20.5, roomAt(s, s.cf, all, overlap))
		local nm = s.m.Name
		if nm:find("Bay") or nm:find("Supermarket") then allowed = math.min(allowed, 16.5) end
		local keepShort = false
		for _, k in KEEP_SHORT do
			if (V(s.cf.X, 0, s.cf.Z) - k.pos).Magnitude < k.r and nm:find("StreetParked") then keepShort = true end
		end
		-- pick a class by weight, then a model in that class that fits
		local pick
		if not keepShort then
			for _ = 1, 12 do
				local r, c = rng:NextNumber() * 100, 1
				for k = 1, 4 do r -= CLASS_WEIGHT[k]; if r <= 0 then c = k break end end
				local list = byClass[c]
				if #list > 0 then
					local e = list[rng:NextInteger(1, #list)]
					if e.len <= allowed then pick = e break end
				end
			end
		end
		local scale = 1
		if not pick then
			pick = shortest
			local want = keepShort and OLD_LEN or allowed
			if pick.len > want then scale = math.max(0.86, want / pick.len); scaled += 1 end
		end
		local c = lightCopy(pick.t):Clone()
		if scale < 1 then c:ScaleTo(scale) end
		-- random way round in the spot? keep the old car's direction (kerbside cars face the traffic flow)
		c:PivotTo(s.cf)
		c.Name = nm
		c:SetAttribute("Class", pick.t:GetAttribute("Class"))
		c.Parent = pv
		s.m:Destroy()
		tally[pick.t:GetAttribute("Class")] += 1
		n += 1
		if i % 20 == 0 then task.wait() end
	end
	return string.format("swapped %d (C1 %d, C2 %d, C3 %d, C4 %d), scaled-down %d", n, tally[1], tally[2], tally[3], tally[4], scaled)
end

return PS
