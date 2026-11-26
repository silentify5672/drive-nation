-- RoomScore (round 43, own implementation): how much of each floor of a house a 3.5-stud walker can reach.
-- Grid of 0.5-stud cells over the house. For each floor level y and cell:
--   roof  = something of the house above (ray up from y+0.6, 60 studs)
--   floor = a walkable floor within 0.35 of y (ray down from y+0.6; thin flat trim lying on a floor is looked through,
--           a narrow part under 0.9 wide - a handrail, a newel - is not a floor)
--   free  = nothing of the house in a 0.45 x 4.6 x 0.45 box from y+0.6 to y+5.2
-- cell value: 0 no roof, -1 roofed but no floor, 1 blocked, 2 free, 3 free floor open to the sky (a balcony, a patio:
-- the walker may step onto it, but it is not scored). Cells joined to the outside through cells of value 0, 2 or 3 are
-- outside. Coverage: a free cell counts when a 7 x 7 block of free cells (2 or 3) fits round it. Tiny parts (light
-- switches, handles: under 1 stud long and under 0.05 cubic studs) and parts you can walk through (CanCollide off) are not
-- obstacles. A railing doesn't separate inside from outside (cells blocked only by low thin parts let the outside in).
return function(name)
	local house = workspace:FindFirstChild(name, true)
	assert(house, "no house " .. name)
	local levels = _G.RoomSpaceLevels(name)
	-- the grid: the House model's box (as a world box), 2 studs bigger all round (the same grid as before round 43)
	local hm = house:FindFirstChild("House") or house
	local bcf, bsz = hm:GetBoundingBox()
	local ax = math.abs(bcf.RightVector.X) * bsz.X + math.abs(bcf.UpVector.X) * bsz.Y + math.abs(bcf.LookVector.X) * bsz.Z
	local az = math.abs(bcf.RightVector.Z) * bsz.X + math.abs(bcf.UpVector.Z) * bsz.Y + math.abs(bcf.LookVector.Z) * bsz.Z
	local cell = 0.5
	local x0, z0 = bcf.X - ax / 2 - 2, bcf.Z - az / 2 - 2
	local nx, nz = math.ceil((ax + 4) / cell), math.ceil((az + 4) / cell)
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { house }
	local op = OverlapParams.new(); op.FilterType = Enum.RaycastFilterType.Include; op.FilterDescendantsInstances = { house }
	local function ext(p)
		local cf, sz = p.CFrame, p.Size
		local hx = math.abs(cf.RightVector.X) * sz.X + math.abs(cf.UpVector.X) * sz.Y + math.abs(cf.LookVector.X) * sz.Z
		local hy = math.abs(cf.RightVector.Y) * sz.X + math.abs(cf.UpVector.Y) * sz.Y + math.abs(cf.LookVector.Y) * sz.Z
		local hz = math.abs(cf.RightVector.Z) * sz.X + math.abs(cf.UpVector.Z) * sz.Y + math.abs(cf.LookVector.Z) * sz.Z
		return hx, hy, hz
	end
	local R = { name = name, levels = {} }
	_G.RoomSpaceRes = _G.RoomSpaceRes or {}
	_G.RoomSpaceRes[name] = R
	local probe = Vector3.new(0.45, 4.6, 0.45)
	local t = {}
	local n = 0
	for li, y in ipairs(levels) do
		local g = {}
		for i = 1, nx do
			local col = table.create(nz, 0)
			g[i] = col
			local x = x0 + (i - 0.5) * cell
			for j = 1, nz do
				local z = z0 + (j - 0.5) * cell
				local o = Vector3.new(x, y + 0.6, z)
				local v = 0
				local roofed = workspace:Raycast(o, Vector3.new(0, 60, 0), rp) ~= nil
				do
					v = -1
					-- floor
					local off = {}
					for _ = 1, 6 do
						local hit = workspace:Raycast(o, Vector3.new(0, -1.2, 0), rp)
						if not hit then break end
						local p = hit.Instance
						local hx, hy, hz = ext(p)
						if math.abs(hit.Position.Y - y) <= 0.35 and math.min(hx, hz) >= 0.9 then v = 2; break end
						if p.Position.Y + hy / 2 < y + 0.3 and hit.Position.Y < y + 0.3 then p.CanQuery = false; table.insert(off, p) else break end
					end
					for _, p in ipairs(off) do p.CanQuery = true end
					do -- (probed even with no floor: a closed door over a doorway with no floor still shuts it)
						local hadFloor = v == 2
						v = 2
						-- obstacles: collidable parts that are not tiny; a cell blocked only by railing-like parts
						-- (low and thin: balusters, handrails, newels) is 4 (not walkable, but it doesn't wall off the outside)
						local rail = false
						for _, p in ipairs(workspace:GetPartBoundsInBox(CFrame.new(x, y + 2.9, z), probe, op)) do
							local sz = p.Size
							-- unions / meshes: their box is not their shape; test the real geometry (round 43c)
							local real = true
							if p:IsA("PartOperation") or p:IsA("MeshPart") then
								_G.RS_ProbePart = _G.RS_ProbePart or Instance.new("Part")
								local pp = _G.RS_ProbePart
								pp.Anchored = true; pp.CanCollide = false; pp.Size = probe; pp.CFrame = CFrame.new(x, y + 2.9, z)
								pp.Parent = workspace
								local opi = OverlapParams.new(); opi.FilterType = Enum.RaycastFilterType.Include; opi.FilterDescendantsInstances = { p }
								real = #workspace:GetPartsInPart(pp, opi) > 0
								pp.Parent = nil
							end
							if real and p.CanCollide and (math.max(sz.X, sz.Y, sz.Z) >= 1.0 or sz.X * sz.Y * sz.Z >= 0.05) then
								local hx, hy, hz = ext(p)
								if hy < 4.5 and math.min(hx, hz) < 0.8 then rail = true else v = 1; break end
							end
						end
						if v == 2 and rail then v = 4 end
						if v == 2 and not hadFloor then v = -1 end
					end
					if not roofed then v = (v == 2) and 3 or (v == 4 and 4 or 0) end
				end
				col[j] = v
			end
			n += nz
			if n > 4000 then n = 0; task.wait() end
		end
		local raw = {}
		for ii = 1, nx do raw[ii] = table.clone(g[ii]) end
		-- the outside: flood from the border through cells of value 0 or 2
		local q, head = {}, 1
		local seen = {}
		local function push(i, j)
			if i < 1 or j < 1 or i > nx or j > nz then return end
			local k = (i - 1) * nz + j
			if seen[k] then return end
			local v = g[i][j]
			if v ~= 1 then seen[k] = true; table.insert(q, k) end -- (everything but a wall / furniture lets the outside in)
		end
		for i = 1, nx do push(i, 1); push(i, nz) end
		for j = 1, nz do push(1, j); push(nx, j) end
		while head <= #q do
			local k = q[head]; head += 1
			local i, j = (k - 1) // nz + 1, (k - 1) % nz + 1
			if g[i][j] == 2 or g[i][j] == 3 then g[i][j] = 0 end
			push(i + 1, j); push(i - 1, j); push(i, j + 1); push(i, j - 1)
		end
		local L = { y = y, grid = g, raw = raw, x0 = x0, z0 = z0, nx = nx, nz = nz, cell = cell, flooded = true, dist = {} }
		R.levels[li] = L
		local c, f = _G.RoomCover(L)
		table.insert(t, ("y%.1f: %d%% of %d cells"):format(y, f > 0 and math.floor(100 * c / f) or 100, f))
	end
	return name .. ": " .. table.concat(t, "; ")
end
