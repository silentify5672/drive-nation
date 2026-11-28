-- Raceway2 (28 Nov): run-off, barriers, pit lane, pits, paddock, stands and detail for Drive Nation Raceway.
-- Needs Raceway (R) set up with R.geo(). Studio build tool (DevTools).
local X = {}
local R
local V3, V2, CF = Vector3.new, Vector2.new, CFrame.new
local M = Enum.Material
local part, COL

function X.setup(r) R = r part = R.part COL = R.COL R.geo() return X end

local function sgnIn(g) return g.sweep < 0 and 1 or -1 end -- side of the corner centre (+ = left of travel)
local function segByCorner(name)
	for _, g in ipairs(R.segs) do if g.kind == "A" and g.corner.name == name then return g end end
end
X.segByCorner = segByCorner

local function textGui(p, face, text, opts)
	opts = opts or {}
	local g = Instance.new("SurfaceGui")
	g.Face = face g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.PixelsPerStud = opts.pps or 20
	g.LightInfluence = 1 g.MaxDistance = opts.maxDist or 500 g.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1) t.BackgroundTransparency = opts.bg and 0 or 1
	if opts.bg then t.BackgroundColor3 = opts.bg end
	t.Font = opts.font or Enum.Font.GothamBlack t.TextScaled = true t.Text = text
	t.TextColor3 = opts.color or Color3.new(1, 1, 1) t.Parent = g
	return g
end
X.textGui = textGui

local function model(parent, name)
	local m = Instance.new("Model") m.Name = name m.Parent = parent return m
end

---------------------------------------------------------------- run-off (gravel + tyre walls)
X.GRAVEL = {"T1", "T4", "T7", "T8", "T9"}
function X.runoff()
	local root = R.root()
	local old = root:FindFirstChild("Runoff") if old then old:Destroy() end
	local F = Instance.new("Folder") F.Name = "Runoff"
	local W = R.W
	local n, tyres = 0, 0
	X.gravelRanges = {}
	for _, name in ipairs(X.GRAVEL) do
		local g = segByCorner(name)
		local out = -sgnIn(g)
		local s0, s1 = g.s0 + g.len * 0.15, g.s0 + g.len + 45
		local m = model(F, "Gravel_" .. name)
		local depth = (name == "T9") and 34 or 44
		n += R.strip(m, "Gravel", R.segs, R.total, s0, s1, out * (W / 2 + 3.2 + depth / 2), depth, R.TOP - 0.06, M.Pebble, COL.gravel, "flat", 8, 0.02)
		-- tyre wall behind the gravel
		local off = out * (W / 2 + 3.2 + depth + 2)
		local L = s1 - s0
		local cnt = math.floor(L / 2.6)
		for k = 0, cnt do
			local p = R.sample(R.segs, R.total, s0 + L * k / cnt, off)
			local col = (k % 6 == 0) and Color3.fromRGB(235, 235, 235) or COL.tyre
			local c = part(m, "Tyres", V3(3.4, 2.6, 2.6), CF(p.X, 1.7, p.Y) * CFrame.Angles(0, 0, math.pi / 2), M.SmoothPlastic, col)
			c.Shape = Enum.PartType.Cylinder
			tyres += 1
		end
		table.insert(X.gravelRanges, {s0 = s0 - 4, s1 = s1 + 4, side = out})
		local mid = R.sample(R.segs, R.total, (s0 + s1) / 2, out * 40)
		R.cull(m, V3(mid.X, 0, mid.Y), 160, 1600, 900)
	end
	F.Parent = root
	return n, tyres
end

---------------------------------------------------------------- pit lane path (open fillet path)
X.PIT_V = {
	{-610, -3130, 0}, {-660, -3020, 60}, {-660, -2702, 170}, {470, -2702, 90}, {640, -2753, 0},
}
X.PITWALL_V = {
	{-632, -3005, 0}, {-632, -2724, 142}, {468, -2724, 0},
}
function X.pitGeo()
	local segs, corners, total = R.buildPath(X.PIT_V, false)
	X.pitSegs, X.pitTotal = segs, total
	local ws, wc, wt = R.buildPath(X.PITWALL_V, false)
	X.wallSegs, X.wallTotal = ws, wt
	return segs, total
end

-- s ranges on the track where the right side (outside of the loop) has pit lane instead of barriers
function X.pitZone()
	local sIn = R.nearestS(V2(-600, -3135), 1)
	local sOut = R.nearestS(V2(650, -2760), 1)
	return sIn, sOut -- right side from sIn (near the end of the lap) round to sOut is the pit area
end

function X.pitLane()
	local root = R.root()
	local old = root:FindFirstChild("PitLane") if old then old:Destroy() end
	local F = Instance.new("Folder") F.Name = "PitLane"
	X.pitGeo()
	local top = R.TOP + 0.04
	local n = R.strip(F, "PitAsphalt", X.pitSegs, X.pitTotal, 0, X.pitTotal, 0, R.PITW, top, M.Asphalt, COL.pitAsphalt, "flat", 7, 0.02)
	-- edge lines (start after the split / end before the merge)
	for _, sgn in ipairs({1, -1}) do
		n += R.strip(F, "PitLine", X.pitSegs, X.pitTotal, 60, X.pitTotal - 70, sgn * (R.PITW / 2 - 0.8), 0.6, top + 0.075, M.SmoothPlastic, COL.line, "deco", 6, 0, 0.05)
	end
	-- pit wall + catch fence
	local wall = model(F, "PitWall")
	n += R.strip(wall, "Wall", X.wallSegs, X.wallTotal, 0, X.wallTotal, 0, 1.4, 3.4, M.Concrete, COL.concrete, nil, 8, 0, 3.6)
	n += R.strip(wall, "WallTop", X.wallSegs, X.wallTotal, 0, X.wallTotal, 0, 1.5, 3.55, M.SmoothPlastic, Color3.fromRGB(235, 235, 235), "deco", 8, 0, 0.15)
	local straight0 = X.wallTotal - (468 - (-490))
	n += R.strip(wall, "CatchFence", X.wallSegs, X.wallTotal, straight0, X.wallTotal, 0, 0.2, 11.5, M.SmoothPlastic, Color3.fromRGB(160, 165, 170), "deco", 10, 0, 8)
	for _, p in ipairs(wall:GetChildren()) do if p.Name == "CatchFence" then p.Transparency = 0.72 p.CanCollide = true p.CanQuery = true end end
	for s = straight0, X.wallTotal, 16 do
		local p = R.sample(X.wallSegs, X.wallTotal, s, 0)
		part(wall, "FencePost", V3(0.35, 8.4, 0.35), CF(p.X, 7.6, p.Y), M.Metal, COL.post, "deco")
		n += 1
	end
	-- pit boxes (yellow outlines) in front of each garage + garage numbers on the lane
	local boxes = model(F, "PitBoxes")
	for i = 0, 15 do
		local x0 = -360 + i * 50 + 6
		local zf = -2702 + 1 -- lane centre line is the working side (south half)
		for _, seg in ipairs({{x0, x0 + 38, -2694.5}, {x0, x0 + 38, -2701}}) do
			part(boxes, "BoxLine", V3(seg[2] - seg[1], 0.05, 0.4), CF((seg[1] + seg[2]) / 2, top + 0.075, seg[3]), M.SmoothPlastic, Color3.fromRGB(240, 200, 40), "deco")
		end
		for _, xx in ipairs({x0, x0 + 38}) do
			part(boxes, "BoxLine", V3(0.4, 0.05, 6.5), CF(xx, top + 0.075, -2697.75), M.SmoothPlastic, Color3.fromRGB(240, 200, 40), "deco")
		end
		n += 4
	end
	-- PIT IN / PIT OUT + speed signs
	local function sign(pos, yaw, text)
		local s = model(F, "PitSign")
		part(s, "Post", V3(0.4, 6, 0.4), CF(pos.X, 3, pos.Z), M.Metal, COL.post)
		local b = part(s, "Board", V3(5, 2.4, 0.3), CF(pos.X, 6.4, pos.Z) * CFrame.Angles(0, yaw, 0), M.SmoothPlastic, Color3.fromRGB(30, 60, 140))
		textGui(b, Enum.NormalId.Front, text, {pps = 30}) textGui(b, Enum.NormalId.Back, text, {pps = 30})
	end
	sign(V3(-676, 0, -3060), math.rad(0), "PIT IN")
	sign(V3(-676, 0, -2960), math.rad(0), "PIT 50")
	sign(V3(-470, 0, -2689), math.rad(90), "PIT 50")
	sign(V3(480, 0, -2689), math.rad(90), "PIT OUT")
	F.Parent = root
	return n
end

---------------------------------------------------------------- barriers (armco on the outside of the loop, catch fence by the main stand)
function X.barriers()
	local root = R.root()
	local old = root:FindFirstChild("Barriers") if old then old:Destroy() end
	local F = Instance.new("Folder") F.Name = "Barriers"
	local W = R.W
	local off = -(W / 2 + 20)   -- right side = outside of the anticlockwise loop
	local sIn, sOut = X.pitZone()
	-- ranges on the right side: from sOut to sIn, minus gravel on the right side
	local ranges = {{sOut + 10, sIn - 10}}
	for _, gr in ipairs(X.gravelRanges or {}) do
		if gr.side < 0 then
			local new = {}
			for _, r in ipairs(ranges) do
				if gr.s1 <= r[1] or gr.s0 >= r[2] then table.insert(new, r)
				else
					if gr.s0 > r[1] then table.insert(new, {r[1], gr.s0}) end
					if gr.s1 < r[2] then table.insert(new, {gr.s1, r[2]}) end
				end
			end
			ranges = new
		end
	end
	local n = 0
	local idx = 0
	for _, r in ipairs(ranges) do
		idx += 1
		local m = model(F, "Armco_" .. idx)
		n += R.strip(m, "Rail", R.segs, R.total, r[1], r[2], off, 0.5, 2.5, M.Metal, COL.armco, nil, 10, 0, 1.5)
		n += R.strip(m, "RailLow", R.segs, R.total, r[1], r[2], off, 0.45, 1.3, M.Metal, COL.armco, "deco", 10, 0, 0.5)
		for s = r[1], r[2], 14 do
			local p = R.sample(R.segs, R.total, s, off - 0.6)
			part(m, "Post", V3(0.4, 2.6, 0.4), CF(p.X, 1.3, p.Y), M.Metal, COL.post, "deco")
			n += 1
		end
		local mid = R.sample(R.segs, R.total, (r[1] + r[2]) / 2, off)
		R.cull(m, V3(mid.X, 0, mid.Y), (r[2] - r[1]) / 2 + 40, 1400, 800)
	end
	-- left side: armco on the outside (left) of the right-hand corners T3 and T5
	for _, name in ipairs({"T3", "T5"}) do
		local g = segByCorner(name)
		local m = model(F, "Armco_" .. name)
		n += R.strip(m, "Rail", R.segs, R.total, g.s0 - 20, g.s0 + g.len + 40, W / 2 + 20, 0.5, 2.5, M.Metal, COL.armco, nil, 10, 0, 1.5)
		for s = g.s0 - 20, g.s0 + g.len + 40, 14 do
			local p = R.sample(R.segs, R.total, s, W / 2 + 20.6)
			part(m, "Post", V3(0.4, 2.6, 0.4), CF(p.X, 1.3, p.Y), M.Metal, COL.post, "deco")
		end
	end
	-- catch fence in front of the main grandstand (left side of the main straight)
	local fs0 = R.nearestS(V2(-350, -2760))
	local fs1 = R.nearestS(V2(400, -2760))
	local fm = model(F, "MainStandFence")
	n += R.strip(fm, "Rail", R.segs, R.total, fs0, fs1, W / 2 + 10, 0.5, 2.5, M.Metal, COL.armco, nil, 10, 0, 1.5)
	n += R.strip(fm, "CatchFence", R.segs, R.total, fs0, fs1, W / 2 + 10.4, 0.2, 10.5, M.SmoothPlastic, Color3.fromRGB(160, 165, 170), "deco", 10, 0, 8)
	for _, p in ipairs(fm:GetChildren()) do if p.Name == "CatchFence" then p.Transparency = 0.72 p.CanCollide = true p.CanQuery = true end end
	for s = fs0, fs1, 16 do
		local p = R.sample(R.segs, R.total, s, W / 2 + 10.6)
		part(fm, "FencePost", V3(0.35, 10.5, 0.35), CF(p.X, 5.25, p.Y), M.Metal, COL.post, "deco")
	end
	F.Parent = root
	return n, #ranges
end

---------------------------------------------------------------- start / finish line, grid, start lights gantry
X.START_X = -100
function X.startLine()
	local root = R.root()
	local old = root:FindFirstChild("StartFinish") if old then old:Destroy() end
	local m = Instance.new("Model") m.Name = "StartFinish"
	local zc = -2760
	local top = R.TOP + 0.075
	local x = X.START_X
	-- chequered line: 2 rows of 2x2 squares
	for row = 0, 1 do
		for k = 0, 19 do
			local col = ((k + row) % 2 == 0) and Color3.fromRGB(245, 245, 245) or Color3.fromRGB(20, 20, 20)
			part(m, "Chequer", V3(2, 0.05, 2), CF(x - 1 + row * 2, top + 0.002, zc - 19 + k * 2), M.SmoothPlastic, col, "deco")
		end
	end
	-- grid slots: 16 cars, two staggered columns behind the line
	for i = 0, 7 do
		for col = 0, 1 do
			local gx = x - 14 - i * 26 - col * 13
			local gz = zc + (col == 0 and 8 or -8)
			part(m, "GridLine", V3(0.6, 0.05, 9), CF(gx, top, gz), M.SmoothPlastic, Color3.fromRGB(240, 240, 240), "deco")
			part(m, "GridTick", V3(4, 0.05, 0.6), CF(gx - 2, top, gz - 4.2), M.SmoothPlastic, Color3.fromRGB(240, 240, 240), "deco")
			part(m, "GridTick", V3(4, 0.05, 0.6), CF(gx - 2, top, gz + 4.2), M.SmoothPlastic, Color3.fromRGB(240, 240, 240), "deco")
		end
	end
	-- start lights gantry
	local gy = 17
	local zR, zL = -2731, -2786
	for _, zz in ipairs({zR, zL}) do
		part(m, "GantryLeg", V3(2.4, gy + 2, 2.4), CF(x + 4, (gy + 2) / 2, zz), M.Metal, Color3.fromRGB(60, 62, 68))
		part(m, "GantryFoot", V3(4, 0.6, 4), CF(x + 4, 0.3, zz), M.Concrete, COL.concrete, "deco")
	end
	local beam = part(m, "GantryBeam", V3(3, 3, zR - zL + 2.4), CF(x + 4, gy + 0.5, (zR + zL) / 2), M.Metal, Color3.fromRGB(60, 62, 68))
	textGui(beam, Enum.NormalId.Left, "START", {pps = 10, color = Color3.fromRGB(255, 255, 255)})
	local lights = model(m, "StartLights")
	for k = 0, 4 do
		local lz = zc - 16 + k * 8
		part(lights, "Pod", V3(1.6, 5.2, 3), CF(x + 2.6, gy - 3.4, lz), M.SmoothPlastic, Color3.fromRGB(25, 25, 28), "deco")
		for j = 0, 1 do
			local l = part(lights, "Lamp" .. (k + 1), V3(0.3, 1.5, 1.5), CF(x + 1.7, gy - 2.2 - j * 2.2, lz), M.SmoothPlastic, Color3.fromRGB(70, 10, 10), "deco")
			l.Shape = Enum.PartType.Cylinder
		end
	end
	-- finish line board on the pit wall
	local post = part(m, "FinishPost", V3(0.6, 9, 0.6), CF(x, 4.5, -2724), M.Metal, COL.post, "deco")
	local board = part(m, "FinishBoard", V3(0.3, 2.4, 9), CF(x, 10, -2726), M.SmoothPlastic, Color3.fromRGB(20, 20, 20), "deco")
	textGui(board, Enum.NormalId.Left, "FINISH", {pps = 20}) textGui(board, Enum.NormalId.Right, "FINISH", {pps = 20})
	m.Parent = root
	return m
end

---------------------------------------------------------------- grandstand (generic). cf: ground point at the front centre, LookVector = towards the track
function X.grandstand(parent, name, cf, length, rows, opts)
	opts = opts or {}
	local m = model(parent, name)
	local depth, rise = 4, 1.6
	local seatCols = opts.seats or {Color3.fromRGB(200, 40, 40), Color3.fromRGB(235, 235, 235)}
	local sections = opts.sections or math.max(1, math.floor(length / 120))
	local gap = 6
	local secLen = (length - gap * (sections - 1)) / sections
	for s = 0, sections - 1 do
		local cx = -length / 2 + secLen / 2 + s * (secLen + gap)
		for k = 0, rows - 1 do
			local top = 1.2 + rise * (k + 1)
			local z = depth / 2 + k * depth -- local +Z goes away from the track (back of the stand)
			local blockCf = cf * CF(cx, top / 2, z)
			part(m, "Step", V3(secLen, top, depth), blockCf, M.Concrete, COL.concrete)
			part(m, "Seats", V3(secLen - 1, 0.7, 1.3), cf * CF(cx, top + 0.35, z + 0.9), M.SmoothPlastic, seatCols[(s % #seatCols) + 1], "deco")
		end
	end
	-- stairs in the gaps and at both ends
	for s = 0, sections do
		local gx = -length / 2 - gap / 2 + s * (secLen + gap)
		for k = 0, rows * 2 - 1 do
			local top = 1.2 + rise / 2 * (k + 1)
			part(m, "Stair", V3(gap - 0.4, top, depth / 2), cf * CF(gx, top / 2, depth / 4 + k * depth / 2), M.Concrete, Color3.fromRGB(170, 170, 166))
		end
	end
	local backZ = rows * depth
	local topH = 1.2 + rise * rows
	part(m, "BackWall", V3(length + gap * 2, topH + 3, 1), cf * CF(0, (topH + 3) / 2, backZ + 0.5), M.Concrete, Color3.fromRGB(180, 180, 176))
	part(m, "FrontWall", V3(length + gap * 2, 1.6, 0.6), cf * CF(0, 0.8, -0.3), M.Concrete, Color3.fromRGB(180, 180, 176))
	if opts.roof ~= false then
		local roofY = topH + 9
		local roof = part(m, "Roof", V3(length + gap * 2 + 4, 0.8, backZ + 6), cf * CF(0, roofY, backZ / 2 - 2) * CFrame.Angles(math.rad(-4), 0, 0), M.Metal, opts.roofCol or Color3.fromRGB(235, 235, 235))
		local nPosts = math.max(2, math.floor(length / 40) + 1)
		for i = 0, nPosts - 1 do
			local px = -length / 2 - gap + (length + gap * 2) * i / (nPosts - 1)
			part(m, "RoofPost", V3(1.2, roofY - topH + 3, 1.2), cf * CF(px, topH + (roofY - topH) / 2 + 1, backZ + 1.2), M.Metal, Color3.fromRGB(80, 82, 88))
		end
		if opts.label then
			local fascia = part(m, "Fascia", V3(length + gap * 2 + 4, 3, 0.4), cf * CF(0, roofY - 1.6, -4.6), M.SmoothPlastic, opts.fasciaCol or Color3.fromRGB(30, 60, 140), "deco")
			textGui(fascia, Enum.NormalId.Front, opts.label, {pps = 8})
		end
	end
	return m
end

function X.stands()
	local root = R.root()
	local old = root:FindFirstChild("Grandstands") if old then old:Destroy() end
	local F = Instance.new("Folder") F.Name = "Grandstands"
	local W = R.W
	-- main stand: north of the main straight facing south (towards the pits)
	local main = X.grandstand(F, "MainGrandstand", CF(30, 0, -2796) * CFrame.Angles(0, math.pi, 0), 700, 12, {sections = 3, label = "DRIVE NATION RACEWAY", seats = {Color3.fromRGB(200, 40, 40), Color3.fromRGB(30, 80, 170), Color3.fromRGB(200, 40, 40)}})
	R.cull(main, V3(30, 0, -2825), 380, 2200, 1400)
	-- the other stands follow a straight: put them on its left (infield) side facing the track
	local function standAlong(name, cornerA, frac, length, rows, label, seats)
		local s = R.nearestS(cornerA)
		local p, dir = R.sample(R.segs, R.total, s, 0)
		local left = V2(dir.Y, -dir.X)
		local front = p + left * (W / 2 + 14)
		local look = -left -- towards the track
		local cf = CFrame.lookAt(V3(front.X, 0, front.Y), V3(front.X + look.X, 0, front.Y + look.Y))
		local m = X.grandstand(F, name, cf, length, rows, {label = label, seats = seats})
		R.cull(m, V3(front.X, 0, front.Y), length / 2 + 40, 1800, 1000)
		return m
	end
	standAlong("BackStraightStand", V2(540, -3920), 0, 420, 9, "BACK STRAIGHT", {Color3.fromRGB(30, 80, 170)})
	standAlong("HairpinStand", V2(-160, -3650), 0, 260, 8, "HAIRPIN", {Color3.fromRGB(240, 190, 30)})
	standAlong("NorthStand", V2(-330, -4712), 0, 260, 8, "NORTH STAND", {Color3.fromRGB(40, 140, 70)})
	F.Parent = root
	return F
end

return X
