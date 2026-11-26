-- TrafficLamps (developer tool used by Claude): brake lights and indicators for the detailed AI traffic models
-- (ServerStorage.TrafficCars, Detailed). Built from each body's OWN lamp shapes where it has them (the red tail
-- lamp parts become the brake lights; the outermost lamp part each side becomes that side's indicator), otherwise
-- small lamps placed on the body surface found by rays. Every lamp is hidden until it lights up.
--   TL.flip(t)   turn a model round (for bodies that were built facing backwards)
--   TL.fix(t)    rebuild its lamps (Brake1.., IndFL/IndFR/IndBL/IndBR + IndFL2.. extra pieces)

local TL = {}
local V = Vector3.new
local BRAKE = Color3.fromRGB(255, 30, 30)
local AMBER = Color3.fromRGB(255, 160, 20)

local function maxDim(p) return math.max(p.Size.X, p.Size.Y, p.Size.Z) end
local function aabb(cf0, p)
	local cf = cf0:ToObjectSpace(p.CFrame)
	local s = p.Size / 2
	local mn, mx = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, sx in { -1, 1 } do for _, sy in { -1, 1 } do for _, sz in { -1, 1 } do
		local q = cf * V(s.X * sx, s.Y * sy, s.Z * sz)
		mn = mn:Min(q); mx = mx:Max(q)
	end end end
	return mn, mx
end
local function isLampName(n) return n:match("^Brake") or n:match("^Ind") end
local function isWheel(n) return n == "tire" or n:find("wheel") ~= nil end

local function bodyParts(t)
	local list = {}
	for _, p in t:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "Hull" and not isLampName(p.Name) and p.Transparency < 0.9 then table.insert(list, p) end
	end
	return list
end

local function weldAll(t, on)
	for _, w in t:GetDescendants() do if w:IsA("WeldConstraint") then w.Enabled = on end end
end

function TL.flip(t)
	local hull = t.Hull
	local c = hull.CFrame
	weldAll(t, false)
	local rot = c * CFrame.Angles(0, math.pi, 0) * c:Inverse()
	for _, p in t:GetChildren() do
		if p:IsA("BasePart") and p ~= hull then p.CFrame = rot * p.CFrame end
	end
	weldAll(t, true)
end

-- a lamp part: a copy of a body lamp shape (slightly bigger, so it shows over it) or a small pill
local function lampFrom(src, name, col, grow, hull, parent)
	local p = src:Clone()
	for _, ch in p:GetChildren() do if not ch:IsA("SpecialMesh") then ch:Destroy() end end
	p.Name = name
	p.Size = p.Size * grow
	p.Color = col
	p.Material = Enum.Material.Neon
	if p:IsA("MeshPart") then pcall(function() p.TextureID = "" end) end
	p.Transparency = 1
	p.Reflectance = 0
	p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true; p.CastShadow = false
	p.Anchored = hull.Anchored
	p:SetAttribute("HideWhenOff", true)
	p.Parent = parent
	local w = Instance.new("WeldConstraint"); w.Part0 = hull; w.Part1 = p; w.Parent = p
	return p
end
local function pill(name, col, cf, size, hull, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = col
	p.Material = Enum.Material.Neon
	p.Transparency = 1
	p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true; p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = hull.Anchored
	p:SetAttribute("HideWhenOff", true)
	p.Parent = parent
	local w = Instance.new("WeldConstraint"); w.Part0 = hull; w.Part1 = p; w.Parent = p
	return p
end

function TL.fix(t)
	local hull = t.Hull
	-- work in the open, far away (rays need it in the world)
	local home = t:GetPivot()
	local oldParent = t.Parent
	local anch = {}
	for _, p in t:GetDescendants() do if p:IsA("BasePart") then anch[p] = p.Anchored; p.Anchored = true end end
	t.Parent = workspace
	t:PivotTo(CFrame.new(0, 3000, 0) * (home - home.Position))
	for _, p in t:GetChildren() do if p:IsA("BasePart") and isLampName(p.Name) then p:Destroy() end end
	local cf0 = hull.CFrame
	local parts = bodyParts(t)
	local mn, mx = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, p in parts do
		if not isWheel(p.Name) then local a, b = aabb(cf0, p); mn = mn:Min(a); mx = mx:Max(b) end
	end
	local L = mx.Z - mn.Z
	local H = mx.Y - mn.Y
	local note = {}
	-- rays against the visible body (queries switched on for the moment)
	local q = {}
	for _, p in parts do q[p] = p.CanQuery; p.CanQuery = true end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = parts
	local function surf(fromL, dirL)
		local r = workspace:Raycast(cf0:PointToWorldSpace(fromL), cf0:VectorToWorldSpace(dirL), rp)
		if r then return r.Position, r.Normal end
	end
	-- the body's own lamp shapes near each end
	local function lampsAt(zone)
		local out = {}
		for _, p in parts do
			if not isWheel(p.Name) and maxDim(p) < math.min(7, L * 0.45) then
				local a, b = aabb(cf0, p)
				local c = (a + b) / 2
				local inZone = zone == "R" and c.Z > mx.Z - L * 0.2 or zone == "F" and c.Z < mn.Z + L * 0.2
				local col = p.Color
				local red = col.R > 0.42 and col.G < 0.3 and col.B < 0.3
				local n = p.Name
				local named = (zone == "R" and (n == "tail_light" or (red and (n == "trim" or n == "light_housing" or n == "light_glass"))))
					or (zone == "F" and (n == "headlights" or n == "light_glass" or n == "light_housing"))
				if inZone and named and c.Y > mn.Y + H * 0.12 and c.Y < mn.Y + H * 0.8 then table.insert(out, { p = p, a = a, b = b, c = c }) end
			end
		end
		return out
	end
	local rear, front = lampsAt("R"), lampsAt("F")
	-- a pill on the body surface at (x, y) on one end (dir -1 front, +1 rear)
	local function pillAt(name, col, x, y, endDir, w, h)
		local z0 = endDir > 0 and mx.Z + 4 or mn.Z - 4
		local pos, nrm = surf(V(x, y, z0), V(0, 0, -endDir * (L + 8)))
		if not pos then return nil end
		local look = nrm
		local p = pill(name, col, CFrame.lookAt(pos + nrm * 0.04, pos + nrm * 1.04), V(w, h, 0.08), hull, t)
		return p
	end
	-- the height and side positions of the tail lamps (from shapes, or a guess)
	local function sideSplit(list)
		local L_, R_ = {}, {}
		for _, e in list do
			if e.b.X < 0.15 then table.insert(L_, e) elseif e.a.X > -0.15 then table.insert(R_, e) end
		end
		return L_, R_
	end
	local function outermost(list, sx)
		local best
		for _, e in list do
			local o = sx < 0 and -e.a.X or e.b.X
			if not best or o > best.o then best = { e = e, o = o } end
		end
		return best and best.e
	end
	------------------------------------------------ brake lights
	local nb = 0
	for _, e in rear do nb += 1; lampFrom(e.p, "Brake" .. nb, BRAKE, 1.04, hull, t) end
	local tailY = mn.Y + H * 0.42
	if #rear > 0 then
		local s, n = 0, 0
		for _, e in rear do s += e.c.Y; n += 1 end
		tailY = s / n
		table.insert(note, nb .. " brake shapes")
	else
		-- no lamp shapes: two strips on the back of the body
		local hw = (mx.X - mn.X) / 2
		for _, sx in { -1, 1 } do
			local p = pillAt("Brake" .. (nb + 1), BRAKE, sx * hw * 0.62, tailY, 1, hw * 0.42, 0.32)
			if p then nb += 1 end
		end
		table.insert(note, nb .. " brake strips")
	end
	------------------------------------------------ indicators
	local function indicators(endDir, list, nameF)
		local Ls, Rs = sideSplit(list)
		local hw = (mx.X - mn.X) / 2
		for _, side in { { -1, "L", Ls }, { 1, "R", Rs } } do
			local sx, tag, own = side[1], side[2], side[3]
			local name = nameF .. tag
			local e = outermost(own, sx)
			local done = false
			if e then
				-- this side's own outermost lamp shape, a little bigger than the brake copy
				lampFrom(e.p, name, AMBER, endDir > 0 and 1.07 or 1.05, hull, t)
				done = true
			end
			if not done then
				-- lamp shapes span both sides (one piece) or none: a pill at the outer end
				local y = endDir > 0 and tailY or nil
				if not y then
					local s, n = 0, 0
					for _, f in list do s += f.c.Y; n += 1 end
					y = n > 0 and s / n or mn.Y + H * 0.38
				end
				local x = sx * hw * 0.8
				local p
				for _, k in { 0.8, 0.74, 0.68, 0.6 } do
					p = pillAt(name, AMBER, sx * hw * k, y, endDir, 0.45, 0.28)
					if p then break end
				end
			end
		end
	end
	indicators(1, rear, "IndB")
	indicators(-1, front, "IndF")
	for p, v in q do if p.Parent then p.CanQuery = v end end
	-- back home
	t:PivotTo(home)
	t.Parent = oldParent
	for _, p in t:GetDescendants() do if p:IsA("BasePart") then if anch[p] ~= nil then p.Anchored = anch[p] else p.Anchored = hull.Anchored end end end
	local cnt = 0
	for _, p in t:GetChildren() do if p.Name:match("^Ind") then cnt += 1 end end
	table.insert(note, cnt .. " indicator pieces, front shapes " .. #front)
	return table.concat(note, ", ")
end

return TL
