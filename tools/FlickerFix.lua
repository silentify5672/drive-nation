-- FlickerFix (26 Nov): finds and fixes flicker ("z-fighting"): two parts whose faces lie in the same plane, face the
-- same way and overlap, so the renderer swaps between them as the camera moves.
-- Edit mode only. Usage (require a :Clone()):
--   local F = require(clone)
--   F.run(workspace, opts)   -- background: progress in _G.FF_STATUS, report in _G.FF_REPORT
--   F.revert(root)           -- puts every changed part back (ZF_OrigCF / ZF_OrigSize attributes)
-- How a pair is fixed: the part with the smaller face moves that one face out by 0.03 studs (blocks / cylinders grow on
-- that side only; wedges move along the face normal). Faces that overlap several others get 0.03, 0.06 ... (greedy
-- levels, biggest face stays). An exact duplicate part (same shape, size, place) is moved to
-- ServerStorage.FlickerFixBackup instead. Faces hidden inside another solid part are left alone.
-- Skipped: unanchored parts, invisible parts (Transparency >= 0.95), parts with a mesh child, cars, moving things
-- (doors, lifts, swings ... by tag), and the folders in SKIP_FOLDERS.
local CS = game:GetService("CollectionService")
local F = {}

F.EPS = 0.03 -- how far a face moves per level
F.PLANE = 0.015 -- faces closer than this count as the same plane
F.MIN_AREA = 0.15 -- smaller overlaps are ignored
F.CELL = 32
F.SKIP_FOLDERS = { "TrafficPool", "LakeLife", "CarWalkers", "Cars", "NewCarsToReview", "StuntStars", "TrafficCars" }
F.MOVER_TAGS = { "AutoDoor", "HC_Door", "HC_Elevator", "HC_Funicular", "HC_LandingDoor", "HC_Lift", "HC_Turntable",
	"HC_VaultBay", "HC_VaultDoor", "HC_VaultLift", "HC_VaultSpot", "Interact", "PG_MonkeyBars", "PG_Roundabout", "PG_SeeSaw",
	"PG_SpringRider", "PG_SwingSeat", "PG_Zip", "PG_Slide", "PG_Pole", "PG_Trampoline", "Underglow", "BeaconGlobe", "LeaderboardScreen" }
local WHEEL_NAMES = { WheelTyre = true, WheelRim = true, tire = true, Tire = true, fl_wheel = true, fr_wheel = true, rl_wheel = true, rr_wheel = true, Wheels = true, Hull = true }

local function status(s) _G.FF_STATUS = s end

---------------------------------------------------------------- which parts
function F.skipSet(root)
	local skipRoots = {}
	for _, n in ipairs(F.SKIP_FOLDERS) do
		local f = workspace:FindFirstChild(n)
		if f then skipRoots[f] = true end
	end
	for _, t in ipairs(F.MOVER_TAGS) do
		for _, i in ipairs(CS:GetTagged(t)) do skipRoots[i] = true end
	end
	-- cars: the model holding wheels or a vehicle seat
	for _, d in ipairs(root:GetDescendants()) do
		if WHEEL_NAMES[d.Name] or d:IsA("VehicleSeat") then
			local m = d:FindFirstAncestorOfClass("Model")
			if m then
				skipRoots[m] = true
				-- a body model inside a car model: skip the outer one too
				local up = m.Parent
				if up and up:IsA("Model") and (up:FindFirstChildWhichIsA("VehicleSeat", true) or up.Name == "Car") then skipRoots[up] = true end
			end
		end
	end
	return skipRoots
end

local function skipped(p, skipRoots)
	local a = p
	while a and a ~= workspace do
		if skipRoots[a] then return true end
		a = a.Parent
	end
	return false
end

local function usable(p)
	if not p.Anchored or p.Transparency >= 0.95 then return false end
	if p:FindFirstChildWhichIsA("DataModelMesh") then return false end
	if p:IsA("WedgePart") then return true end
	if p:IsA("Part") then return p.Shape == Enum.PartType.Block or p.Shape == Enum.PartType.Cylinder end
	return false
end

-- (5 Dec) road and pavement surfaces under workspace.Roads are left alone: overlapping same-colour asphalt hardly
-- flickers, but the 0.03 lift this tool gave them showed as dark lines across the roads (creator: "lines on the roads")
local ROAD_MATS = { [Enum.Material.Asphalt] = true, [Enum.Material.Concrete] = true }
local function roadSurface(d)
	local roads = workspace:FindFirstChild("Roads")
	return roads and ROAD_MATS[d.Material] and d:IsDescendantOf(roads)
end
function F.collect(root)
	local skipRoots = F.skipSet(root)
	local parts = {}
	local n = 0
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") and usable(d) and not skipped(d, skipRoots) and not roadSurface(d) then parts[#parts + 1] = d end
		n += 1
		if n % 20000 == 0 then task.wait() end
	end
	return parts
end

---------------------------------------------------------------- faces
-- a face: n (normal), d (plane), c (centre), u/hu, v/hv (axes and half sizes), axis (1 X, 2 Y, 3 Z), sg (+1/-1), kind
function F.faces(p)
	local f = {}
	local cf, s = p.CFrame, p.Size
	local function add(n, c, u, hu, v, hv, axis, sg, kind)
		f[#f + 1] = { n = n, d = n:Dot(c), c = c, u = u, hu = hu, v = v, hv = hv, axis = axis, sg = sg, kind = kind }
	end
	if p:IsA("WedgePart") then
		add(-cf.UpVector, cf.Position - cf.UpVector * s.Y / 2, cf.RightVector, s.X / 2, cf.LookVector, s.Z / 2, 2, -1, "w")
		add(-cf.LookVector, cf.Position - cf.LookVector * s.Z / 2, cf.RightVector, s.X / 2, cf.UpVector, s.Y / 2, 3, 1, "w") -- the tall +Z end
		local n = cf:VectorToWorldSpace(Vector3.new(0, s.Z, -s.Y).Unit)
		local along = cf:VectorToWorldSpace(Vector3.new(0, s.Y, s.Z).Unit)
		add(n, cf.Position, cf.RightVector, s.X / 2, along, math.sqrt(s.Y ^ 2 + s.Z ^ 2) / 2, 0, 0, "w")
		-- the two triangle sides (as a smaller box round the triangle's middle)
		for _, sg in ipairs({ 1, -1 }) do
			add(cf.RightVector * sg, cf.Position + cf.RightVector * sg * s.X / 2 + cf.UpVector * (-s.Y / 6) + cf.LookVector * (-s.Z / 6), cf.UpVector, s.Y / 4, cf.LookVector, s.Z / 4, 1, sg, "w")
		end
		return f
	end
	local cyl = p.Shape == Enum.PartType.Cylinder
	local ax = { { cf.RightVector, s.X, cf.UpVector, s.Y, cf.LookVector, s.Z }, { cf.UpVector, s.Y, cf.RightVector, s.X, cf.LookVector, s.Z }, { cf.LookVector, s.Z, cf.RightVector, s.X, cf.UpVector, s.Y } }
	for i, a in ipairs(ax) do
		if cyl and i ~= 1 then continue end
		for _, sg in ipairs({ 1, -1 }) do
			local n = a[1] * sg
			local hu, hv = a[4] / 2, a[6] / 2
			if cyl then local r = math.min(s.Y, s.Z) / 2 * 0.85 hu, hv = r, r end
			add(n, cf.Position + n * a[2] / 2, a[3], hu, a[5], hv, i, sg, cyl and "c" or "b")
		end
	end
	return f
end

-- overlap of f2 on f1 (in f1's axes): area and centre point
local function overlap(f1, f2)
	local minU, maxU, minV, maxV = math.huge, -math.huge, math.huge, -math.huge
	for _, su in ipairs({ 1, -1 }) do
		for _, sv in ipairs({ 1, -1 }) do
			local q = f2.c + f2.u * f2.hu * su + f2.v * f2.hv * sv - f1.c
			local a, b = q:Dot(f1.u), q:Dot(f1.v)
			if a < minU then minU = a end
			if a > maxU then maxU = a end
			if b < minV then minV = b end
			if b > maxV then maxV = b end
		end
	end
	local u0, u1 = math.max(minU, -f1.hu), math.min(maxU, f1.hu)
	local v0, v1 = math.max(minV, -f1.hv), math.min(maxV, f1.hv)
	if u1 - u0 <= 0.05 or v1 - v0 <= 0.05 then return 0 end
	return (u1 - u0) * (v1 - v0), f1.c + f1.u * (u0 + u1) / 2 + f1.v * (v0 + v1) / 2
end

-- is the point inside a solid, visible part (other than a and b)?
local function inside(p, pt)
	local lp = p.CFrame:PointToObjectSpace(pt)
	local s = p.Size / 2
	if math.abs(lp.X) > s.X or math.abs(lp.Y) > s.Y or math.abs(lp.Z) > s.Z then return false end
	if p:IsA("WedgePart") then return lp:Dot(Vector3.new(0, p.Size.Z, -p.Size.Y)) <= 0 end
	if p:IsA("Part") then
		if p.Shape == Enum.PartType.Block then return true end
		if p.Shape == Enum.PartType.Cylinder then return math.sqrt(lp.Y ^ 2 + lp.Z ^ 2) <= math.min(s.Y, s.Z) end
		if p.Shape == Enum.PartType.Ball then return lp.Magnitude <= math.min(s.X, s.Y, s.Z) end
	end
	return false -- meshes / unions: can't tell, so not hidden
end
local op = OverlapParams.new()
op.FilterType = Enum.RaycastFilterType.Exclude
function F.hidden(a, b, pt, n)
	local probe = pt + n * 0.05
	op.FilterDescendantsInstances = { a, b }
	for _, p in ipairs(workspace:GetPartBoundsInRadius(probe, 0.02, op)) do
		if p.Transparency < 0.3 and inside(p, probe) then return true end
	end
	return false
end

---------------------------------------------------------------- scan
local function aabb(p)
	local cf, s = p.CFrame, p.Size / 2
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	local e = Vector3.new(
		math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z,
		math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z,
		math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z)
	return cf.Position - e, cf.Position + e
end

function F.scan(parts)
	local C = F.CELL
	local lo, hi, grid = {}, {}, {}
	for i, p in ipairs(parts) do
		local a, b = aabb(p)
		lo[i], hi[i] = a, b
		local x0, x1 = math.floor(a.X / C), math.floor(b.X / C)
		local z0, z1 = math.floor(a.Z / C), math.floor(b.Z / C)
		if (x1 - x0 + 1) * (z1 - z0 + 1) <= 400 then
			for x = x0, x1 do
				for z = z0, z1 do
					local k = x * 100000 + z
					local g = grid[k]
					if not g then g = {} grid[k] = g end
					g[#g + 1] = i
				end
			end
		end
		if i % 5000 == 0 then status("grid " .. i .. "/" .. #parts) task.wait() end
	end
	local faces = {}
	local hits = {}
	local work, cells = 0, 0
	local T = 0.02
	for k, g in pairs(grid) do
		cells += 1
		local cx, cz = k // 100000, k % 100000
		if cz > 50000 then cz -= 100000 cx += 1 end
		for ii = 1, #g do
			local i = g[ii]
			local ai, bi = lo[i], hi[i]
			for jj = ii + 1, #g do
				local j = g[jj]
				local aj, bj = lo[j], hi[j]
				if ai.X <= bj.X + T and aj.X <= bi.X + T and ai.Y <= bj.Y + T and aj.Y <= bi.Y + T and ai.Z <= bj.Z + T and aj.Z <= bi.Z + T then
					-- only in the first cell both share (no double counting)
					local mx, mz = math.floor(math.max(ai.X, aj.X) / C), math.floor(math.max(ai.Z, aj.Z) / C)
					local kx = math.max(mx, math.floor(ai.X / C), math.floor(aj.X / C))
					if mx * 100000 + mz == k then
						local fi = faces[i] if not fi then fi = F.faces(parts[i]) faces[i] = fi end
						local fj = faces[j] if not fj then fj = F.faces(parts[j]) faces[j] = fj end
						for x, f1 in ipairs(fi) do
							for y, f2 in ipairs(fj) do
								-- 2 Dec: same colour + material faces don't visibly flicker; stepping one up drew seam lines on road joins. Skip.
								local pa, pb = parts[i], parts[j]
								local lookSame = pa.Material == pb.Material and math.abs(pa.Transparency - pb.Transparency) < 0.05 and math.abs(pa.Color.R - pb.Color.R) < 0.02 and math.abs(pa.Color.G - pb.Color.G) < 0.02 and math.abs(pa.Color.B - pb.Color.B) < 0.02
								if not lookSame and math.abs(f1.d - f2.d) < F.PLANE and f1.n:Dot(f2.n) > 0.999 then
									local ar, pt = overlap(f1, f2)
									if ar > F.MIN_AREA then hits[#hits + 1] = { i = i, j = j, fi = x, fj = y, area = ar, pt = pt, n = f1.n } end
								end
							end
						end
					end
				end
				work += 1
				if work % 400000 == 0 then status("scan cells " .. cells .. ", hits " .. #hits) task.wait() end
			end
		end
	end
	return hits, faces
end

---------------------------------------------------------------- fix
local function remember(p)
	if p:GetAttribute("ZF_OrigCF") == nil then
		p:SetAttribute("ZF_OrigCF", p.CFrame)
		p:SetAttribute("ZF_OrigSize", p.Size)
	end
end

local function moveFace(p, f, off)
	remember(p)
	if f.kind == "w" and (f.axis == 0 or true) then
		-- wedges: move the whole part out along the face normal
		if f.kind == "w" then p.CFrame = p.CFrame + f.n * off return end
	end
	local s = p.Size
	if f.axis == 1 then s = Vector3.new(s.X + off, s.Y, s.Z)
	elseif f.axis == 2 then s = Vector3.new(s.X, s.Y + off, s.Z)
	else s = Vector3.new(s.X, s.Y, s.Z + off) end
	local cf = p.CFrame
	p.Size = s
	p.CFrame = cf + f.n * (off / 2)
end

local function same(a, b)
	return a.ClassName == b.ClassName and (not a:IsA("Part") or a.Shape == b.Shape)
		and (a.Size - b.Size).Magnitude < 0.01 and (a.Position - b.Position).Magnitude < 0.01
		and a.CFrame.LookVector:Dot(b.CFrame.LookVector) > 0.9999 and a.CFrame.UpVector:Dot(b.CFrame.UpVector) > 0.9999
		and #b:GetChildren() == 0 and #CS:GetTags(b) == 0
end

function F.fix(parts, hits, faces)
	local backup = game.ServerStorage:FindFirstChild("FlickerFixBackup")
	if not backup then backup = Instance.new("Folder") backup.Name = "FlickerFixBackup" backup.Parent = game.ServerStorage end
	local rep = { pairs = #hits, hidden = 0, dup = 0, moved = 0, levels = {} }
	local gone = {}
	-- 1) visible hits only; exact duplicates removed
	local vis = {}
	for h, x in ipairs(hits) do
		local a, b = parts[x.i], parts[x.j]
		if gone[x.i] or gone[x.j] then continue end
		if same(a, b) then
			b:SetAttribute("FromPath", b:GetFullName())
			b.Parent = backup
			gone[x.j] = true
			rep.dup += 1
		elseif F.hidden(a, b, x.pt, x.n) then
			rep.hidden += 1
		else
			vis[#vis + 1] = x
		end
		if h % 500 == 0 then status("checking " .. h .. "/" .. #hits) task.wait() end
	end
	-- 2) face graph + greedy levels (biggest face stays at 0)
	local node, nodes = {}, {}
	local function key(i, fi)
		local k = i * 8 + fi
		if not node[k] then
			local f = faces[i][fi]
			node[k] = { i = i, fi = fi, f = f, area = f.hu * f.hv, nb = {}, level = nil }
			nodes[#nodes + 1] = node[k]
		end
		return node[k]
	end
	for _, x in ipairs(vis) do
		if gone[x.i] or gone[x.j] then continue end
		local A, B = key(x.i, x.fi), key(x.j, x.fj)
		A.nb[#A.nb + 1] = B
		B.nb[#B.nb + 1] = A
	end
	table.sort(nodes, function(a, b) return a.area > b.area end)
	for c, nd in ipairs(nodes) do
		local used = {}
		for _, o in ipairs(nd.nb) do if o.level then used[o.level] = true end end
		local L = 0
		while used[L] do L += 1 end
		nd.level = L
		rep.levels[L] = (rep.levels[L] or 0) + 1
		if L > 0 then
			moveFace(parts[nd.i], nd.f, L * F.EPS)
			rep.moved += 1
		end
		if c % 2000 == 0 then status("fixing " .. c .. "/" .. #nodes) task.wait() end
	end
	rep.visible = #vis
	return rep
end

---------------------------------------------------------------- run / revert
function F.scanOnly(root)
	local parts = F.collect(root)
	local hits, faces = F.scan(parts)
	return parts, hits, faces
end

function F.run(root, opts)
	opts = opts or {}
	_G.FF_REPORT = nil
	task.spawn(function()
		local t0 = os.clock()
		status("collecting")
		local parts = F.collect(root)
		status("scanning " .. #parts .. " parts")
		local hits, faces = F.scan(parts)
		local rep
		if opts.dry then
			local vis = 0
			for h, x in ipairs(hits) do
				if not F.hidden(parts[x.i], parts[x.j], x.pt, x.n) then vis += 1 end
				if h % 500 == 0 then status("checking " .. h .. "/" .. #hits) task.wait() end
			end
			rep = { pairs = #hits, visible = vis, dry = true }
		else
			rep = F.fix(parts, hits, faces)
		end
		rep.parts = #parts
		rep.seconds = math.floor(os.clock() - t0)
		_G.FF_REPORT = rep
		_G.FF_LAST = { parts = parts, hits = hits }
		status("done")
	end)
end

function F.revert(root)
	local n = 0
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") and d:GetAttribute("ZF_OrigCF") then
			d.Size = d:GetAttribute("ZF_OrigSize")
			d.CFrame = d:GetAttribute("ZF_OrigCF")
			d:SetAttribute("ZF_OrigCF", nil)
			d:SetAttribute("ZF_OrigSize", nil)
			n += 1
		end
	end
	return n
end

return F
