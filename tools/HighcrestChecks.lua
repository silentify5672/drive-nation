-- HighcrestChecks: automatic "does anything look glitchy" checks for a built house model.
-- Usage (Edit mode): local HC = require(clone); local report = HC.run(houseModel)
-- A house = floors (Models directly under the house). Parts directly under a floor = structure; Models under a floor = items.
local HC = {}

local function solid(p)
	return p:IsA("BasePart") and p.CanCollide and p.Transparency < 0.6 and not p:IsA("Seat") and not p:IsA("VehicleSeat")
		and p.Size.X > 0.15 and p.Size.Y > 0.15 and p.Size.Z > 0.15
end

local function aabb(p)
	local cf, s = p.CFrame, p.Size / 2
	local r = cf.RightVector, cf.UpVector, cf.LookVector
	local R, U, L = cf.RightVector, cf.UpVector, cf.LookVector
	local ext = Vector3.new(
		math.abs(R.X) * s.X + math.abs(U.X) * s.Y + math.abs(L.X) * s.Z,
		math.abs(R.Y) * s.X + math.abs(U.Y) * s.Y + math.abs(L.Y) * s.Z,
		math.abs(R.Z) * s.X + math.abs(U.Z) * s.Y + math.abs(L.Z) * s.Z)
	return cf.Position - ext, cf.Position + ext
end

local function depth(a, b)
	local a0, a1 = aabb(a); local b0, b1 = aabb(b)
	local dx = math.min(a1.X, b1.X) - math.max(a0.X, b0.X)
	local dy = math.min(a1.Y, b1.Y) - math.max(a0.Y, b0.Y)
	local dz = math.min(a1.Z, b1.Z) - math.max(a0.Z, b0.Z)
	return math.min(dx, dy, dz)
end

local function itemOf(p, house)
	local cur = p
	while cur.Parent and cur.Parent.Parent ~= house do cur = cur.Parent end
	return cur -- floor-level child (item model or structure part)
end

local function fmt(v) return string.format("(%.1f,%.1f,%.1f)", v.X, v.Y, v.Z) end

-- 1) solid item parts that sink into another item or into the structure
function HC.overlaps(house, minDepth)
	minDepth = minDepth or 0.2
	local out, seen = {}, {}
	local op = OverlapParams.new(); op.FilterType = Enum.RaycastFilterType.Include; op.FilterDescendantsInstances = { house }
	local n = 0
	for _, p in ipairs(house:GetDescendants()) do
		if solid(p) then
			local ip = itemOf(p, house)
			if ip:IsA("Model") then -- only items are checked against everything
				for _, q in ipairs(workspace:GetPartsInPart(p, op)) do
					if solid(q) then
						local iq = itemOf(q, house)
						if iq ~= ip then
							local key = ip:GetFullName() .. "|" .. iq:GetFullName()
							local d = depth(p, q)
							if d > minDepth and not seen[key] then
								seen[key] = true
								table.insert(out, string.format("%s/%s.%s into %s.%s depth %.2f at %s", ip.Parent.Name, ip.Name, p.Name, iq.Name, q.Name, d, fmt(p.Position)))
							end
						end
					end
				end
				n += 1
				if n % 300 == 0 then task.wait() end
			end
		end
	end
	return out
end

-- 2) lights hidden inside solid parts
function HC.lights(house)
	local out = {}
	local op = OverlapParams.new(); op.FilterType = Enum.RaycastFilterType.Include; op.FilterDescendantsInstances = { house }
	for _, l in ipairs(house:GetDescendants()) do
		if l:IsA("Light") and l.Parent:IsA("BasePart") then
			local pos = l.Parent.Position
			for _, q in ipairs(workspace:GetPartBoundsInRadius(pos, 0.05, op)) do
				if q ~= l.Parent and solid(q) and q.Transparency < 0.2 then
					local lp = q.CFrame:PointToObjectSpace(pos)
					local s = q.Size / 2 - Vector3.new(0.05, 0.05, 0.05)
					if math.abs(lp.X) < s.X and math.abs(lp.Y) < s.Y and math.abs(lp.Z) < s.Z then
						table.insert(out, l.Parent:GetFullName():gsub("^.-GlassCrown%.", "") .. " light inside " .. q.Name .. " at " .. fmt(pos))
						break
					end
				end
			end
		end
	end
	return out
end

-- 3) opened doors that hit something
function HC.doors(house)
	local CS = game:GetService("CollectionService")
	local out = {}
	local op = OverlapParams.new(); op.FilterType = Enum.RaycastFilterType.Include; op.FilterDescendantsInstances = { house }
	for _, d in ipairs(CS:GetTagged("HC_Door")) do
		if d:IsDescendantOf(house) and d:IsA("BasePart") then
			local ocf = d:GetAttribute("OpenCF")
			if typeof(ocf) == "CFrame" then
				local ghost = Instance.new("Part"); ghost.Anchored = true; ghost.CanCollide = false
				ghost.Size = d.Size - Vector3.new(0.1, 0.1, 0.1); ghost.CFrame = ocf; ghost.Parent = workspace
				local own = d.Parent
				for _, q in ipairs(workspace:GetPartsInPart(ghost, op)) do
					if solid(q) and q ~= d and not q:IsDescendantOf(own) and not CS:HasTag(q, "HC_Door") and depth(ghost, q) > 0.15 then
						table.insert(out, d:GetFullName():gsub("^.-GlassCrown%.", "") .. " opens into " .. itemOf(q, house).Name .. "." .. q.Name)
						break
					end
				end
				ghost:Destroy()
			end
		end
	end
	return out
end

-- 4) flat faces at the same height that overlap (flicker / z-fighting)
function HC.zfight(house)
	local flat = {}
	for _, p in ipairs(house:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.5 and p.ClassName == "Part" and p.Shape == Enum.PartType.Block then
			local U = p.CFrame.UpVector
			if math.abs(U.Y) > 0.999 then table.insert(flat, p) end
		end
	end
	local out = {}
	local buckets = {}
	for _, p in ipairs(flat) do
		for _, sgn in ipairs({ 1 }) do -- top faces only: bottom faces rest on floors and can't be seen
			local y = p.Position.Y + sgn * p.Size.Y / 2
			local k = math.floor(y * 20 + 0.5)
			buckets[k] = buckets[k] or {}
			table.insert(buckets[k], { p, y, sgn })
		end
	end
	local seen = {}
	for k, list in pairs(buckets) do
		local near = {}
		for _, e in ipairs(list) do table.insert(near, e) end
		for _, e in ipairs(buckets[k + 1] or {}) do table.insert(near, e) end
		for i = 1, #list do
			for j = 1, #near do
				local a, b = list[i], near[j]
				if a[1] ~= b[1] and a[3] == b[3] and math.abs(a[2] - b[2]) < 0.02 and (a[1].Color ~= b[1].Color or a[1].Material ~= b[1].Material) then
					local a0, a1 = aabb(a[1]); local b0, b1 = aabb(b[1])
					local dx = math.min(a1.X, b1.X) - math.max(a0.X, b0.X)
					local dz = math.min(a1.Z, b1.Z) - math.max(a0.Z, b0.Z)
					if dx > 0.05 and dz > 0.05 then
						seen[a[1]] = seen[a[1]] or {}
						seen[b[1]] = seen[b[1]] or {}
						if not seen[a[1]][b[1]] then
							seen[a[1]][b[1]] = true; seen[b[1]][a[1]] = true
							table.insert(out, string.format("%s.%s / %s.%s %s face y %.2f", itemOf(a[1], house).Name, a[1].Name, itemOf(b[1], house).Name, b[1].Name, a[3] > 0 and "top" or "bottom", a[2]))
						end
					end
				end
			end
		end
	end
	return out
end

-- 5) terrain poking into the rooms
function HC.terrain(house)
	local out = {}
	for _, floor in ipairs(house:GetChildren()) do
		if floor:IsA("Model") and floor.Name ~= "Outside" and floor.Name ~= "EstateGate" and floor.Name ~= "PoolDeck" then
			local cf, size = floor:GetBoundingBox()
			local lo = cf.Position - size / 2 + Vector3.new(2, 1.5, 2)
			local hi = cf.Position + size / 2 - Vector3.new(2, 1, 2)
			local function snap(v, f) return Vector3.new(f(v.X / 4) * 4, f(v.Y / 4) * 4, f(v.Z / 4) * 4) end
			local region = Region3.new(snap(lo, math.floor), snap(hi, math.ceil))
			local mats, occ = workspace.Terrain:ReadVoxels(region, 4)
			local sz = mats.Size
			local count, first = 0, nil
			for x = 1, sz.X do for y = 1, sz.Y do for z = 1, sz.Z do
				if occ[x][y][z] > 0.05 and mats[x][y][z] ~= Enum.Material.Water then
					local p = region.CFrame.Position - region.Size / 2 + Vector3.new(x - 0.5, y - 0.5, z - 0.5) * 4
					if p.X > lo.X and p.X < hi.X and p.Y > lo.Y and p.Y < hi.Y and p.Z > lo.Z and p.Z < hi.Z then
						count += 1; first = first or p
					end
				end
			end end end
			if count > 0 then table.insert(out, floor.Name .. ": " .. count .. " terrain cells inside, e.g. " .. fmt(first)) end
		end
	end
	return out
end

-- 6) floor edges with a drop and no rail / wall (creator 09:35: "why is there no railings there")
function HC.edges(house)
	local out = {}
	local op = OverlapParams.new(); op.FilterType = Enum.RaycastFilterType.Include; op.FilterDescendantsInstances = { house }
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = {}
	for _, p in ipairs(house:GetDescendants()) do
		local structural = p.Parent and p.Parent.Parent == house
		if p:IsA("BasePart") and structural and p.CanCollide and math.abs(p.CFrame.UpVector.Y) > 0.99 and p.Size.X > 3 and p.Size.Z > 3
			and p.Size.Y <= 3 and not p.Name:find("Ceiling") and not p.Name:find("Canopy") then
			local top = p.Position.Y + p.Size.Y / 2
			local hx, hz = p.Size.X / 2, p.Size.Z / 2
			for _, side in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
				local len = side[1] ~= 0 and p.Size.Z or p.Size.X
				local bad, first = 0, nil
				local function flush()
					if bad >= 2 then table.insert(out, string.format("%s/%s: %d studs of open edge from %s", p.Parent.Name, p.Name, bad * 2, fmt(first))) end
					bad, first = 0, nil
				end
				local t = -len / 2 + 1
				while t <= len / 2 - 1 do
					local lx = side[1] ~= 0 and side[1] * (hx - 0.3) or t
					local lz = side[2] ~= 0 and side[2] * (hz - 0.3) or t
					local w = p.CFrame * Vector3.new(lx, 0, lz)
					local inP = Vector3.new(w.X, top, w.Z)
					local outDir = p.CFrame:VectorToWorldSpace(Vector3.new(side[1], 0, side[2])).Unit
					local covered = #workspace:GetPartBoundsInBox(CFrame.new(inP + Vector3.new(0, 0.6, 0)), Vector3.new(0.2, 0.6, 0.2), op) > 0
					local hit = workspace:Raycast(inP + outDir * 0.8 + Vector3.new(0, 0.5, 0), Vector3.new(0, -4, 0), rp)
					local guarded = false
					if not hit and not covered then
						for _, q in ipairs(workspace:GetPartBoundsInBox(CFrame.new(inP + outDir * 0.3 + Vector3.new(0, 2, 0)), Vector3.new(1.6, 2.5, 1.6), op)) do
							if q ~= p and q.CanCollide and q.Position.Y + q.Size.Y / 2 > top + 1.5 then guarded = true break end
						end
					end
					if not hit and not covered and not guarded then bad += 1; first = first or inP else flush() end
					t += 2
				end
				flush()
			end
			if #out > 60 then break end
		end
	end
	return out
end

function HC.run(house)
	local r = {}
	for _, name in ipairs({ "overlaps", "lights", "doors", "zfight", "terrain", "edges" }) do
		local ok, res = pcall(HC[name], house)
		r[name] = ok and res or { "ERROR " .. tostring(res) }
	end
	return r
end

return HC
