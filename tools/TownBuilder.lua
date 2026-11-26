-- TownBuilder: helper functions Claude uses to build the town in Studio.
-- This is a developer tool only. Nothing in the running game uses it.

local CollectionService = game:GetService("CollectionService")

local B = {}
B.TOP = 0.2 -- height of the road surface
B.T = 1 -- road thickness
B.LANE = 14
B.WALK_TOP = 0.7 -- pavement (sidewalk) top
B.C = {
	Asphalt = Color3.fromRGB(55, 55, 60),
	CarPark = Color3.fromRGB(78, 78, 84),
	White = Color3.fromRGB(240, 240, 240),
	Yellow = Color3.fromRGB(240, 200, 40),
	Walk = Color3.fromRGB(185, 185, 180),
	Kerb = Color3.fromRGB(150, 150, 145),
	Concrete = Color3.fromRGB(165, 165, 160),
	Barrier = Color3.fromRGB(200, 200, 195),
	Grass = Color3.fromRGB(86, 145, 64),
	Pole = Color3.fromRGB(90, 90, 95),
}
local C = B.C
local SMOOTH = Enum.Material.SmoothPlastic
local ASPHALT = Enum.Material.Asphalt

function B.V(x, z) return Vector3.new(x, 0, z) end
local function atY(v, y) return Vector3.new(v.X, y, v.Z) end
B.atY = atY

function B.part(name, size, cf, color, material, parent, o)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = material or SMOOTH
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if o then
		if o.mark then p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.CastShadow = false end
		if o.ghost then p.CanCollide = false; p.CanTouch = false end
		if o.shape then p.Shape = o.shape end
		if o.transparency then p.Transparency = o.transparency end
	end
	p.Parent = parent
	return p
end

function B.wedge(name, size, cf, color, material, parent)
	local p = Instance.new("WedgePart")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = material or SMOOTH
	p.Anchored = true
	p.Parent = parent
	return p
end

function B.model(name, parent)
	local m = Instance.new("Model"); m.Name = name; m.Parent = parent; return m
end
function B.folder(name, parent)
	local f = parent:FindFirstChild(name)
	if f then f:Destroy() end
	f = Instance.new("Folder"); f.Name = name; f.Parent = parent; return f
end

local function label(part, face, text, textColor, bgColor, font)
	local g = Instance.new("SurfaceGui")
	g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 40
	g.LightInfluence = 0.3
	g.Parent = part
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = bgColor and 0 or 1
	if bgColor then t.BackgroundColor3 = bgColor end
	t.Text = text; t.TextScaled = true; t.Font = font or Enum.Font.GothamBold
	t.TextColor3 = textColor
	t.Parent = g
	return g, t
end
B.label = label

---------------------------------------------------------------- road markings on any surface frame
-- cfTop: CFrame at the centre of the road's top surface, -Z pointing along the road
function B.mark(parent, name, cfTop, x, z, sizeX, sizeZ, color)
	return B.part(name, Vector3.new(sizeX, 0.05, sizeZ), cfTop * CFrame.new(x, 0.03, z), color or C.White, SMOOTH, parent, { mark = true })
end

function B.dashes(parent, prefix, cfTop, len, x, dash, gap, width)
	dash, gap, width = dash or 6, gap or 6, width or 0.5
	local n = math.floor((len - 4) / (dash + gap))
	local off = -(n * (dash + gap)) / 2 + (dash + gap) / 2
	for i = 0, n - 1 do
		B.mark(parent, string.format("%s_%02d", prefix, i + 1), cfTop, x, off + i * (dash + gap), width, dash)
	end
end

---------------------------------------------------------------- flat straight road
-- opts: width (28), centre "dash"|"double"|"none", parking (lane width each side, 0),
--       sidewalk (width, 0), walkGaps { {from=, to=, side="L"|"R"|"both"} } (distance from a),
--       bayFrom/bayTo (distance from a where parking bays are drawn), noBays { {from=, to=} }, edges (true)
function B.straight(parent, name, a, b, opts)
	opts = opts or {}
	local W = opts.width or 28
	local m = B.model(name, parent)
	local len = (b - a).Magnitude
	local cfTop = CFrame.lookAt(atY((a + b) / 2, B.TOP), atY(b, B.TOP))
	m.PrimaryPart = B.part("Surface", Vector3.new(W, B.T, len), cfTop * CFrame.new(0, -B.T / 2, 0), C.Asphalt, ASPHALT, m)
	local function zOf(t) return len / 2 - t end -- distance from a -> local z
	local park = opts.parking or 0

	-- centre line
	local centre = opts.centre or "dash"
	if centre == "dash" then
		B.dashes(m, "CentreDash", cfTop, len, 0)
	elseif centre == "double" then
		B.mark(m, "CentreLine_A", cfTop, -0.45, 0, 0.35, len - 2)
		B.mark(m, "CentreLine_B", cfTop, 0.45, 0, 0.35, len - 2)
	end
	-- edge / parking lane lines
	if opts.edges ~= false then
		for _, s in { -1, 1 } do
			local side = s < 0 and "L" or "R"
			if park > 0 then
				B.mark(m, "ParkingLine_" .. side, cfTop, s * (W / 2 - park), 0, 0.35, len - 2)
			else
				B.mark(m, "EdgeLine_" .. side, cfTop, s * (W / 2 - 1), 0, 0.4, len - 2)
			end
		end
	end

	-- parking bays (returns world CFrames of each bay centre, facing along the traffic in that lane)
	local bays = {}
	if park > 0 then
		local from, to = opts.bayFrom or 30, opts.bayTo or (len - 30)
		local bayLen = opts.bayLen or 16
		local function blocked(t)
			for _, nb in opts.noBays or {} do
				if t > nb.from - bayLen / 2 and t < nb.to + bayLen / 2 then return true end
			end
			return false
		end
		local t = from
		local i = 0
		while t + bayLen <= to do
			if not blocked(t + bayLen / 2) then
				i += 1
				for _, s in { -1, 1 } do
					local x = s * (W / 2 - park / 2)
					B.mark(m, string.format("BayLine_%s_%02da", s < 0 and "L" or "R", i), cfTop, x, zOf(t), park, 0.3)
					B.mark(m, string.format("BayLine_%s_%02db", s < 0 and "L" or "R", i), cfTop, x, zOf(t + bayLen), park, 0.3)
					-- left-hand traffic: cars on the left (s<0) face along a->b, on the right face b->a
					local centreCF = cfTop * CFrame.new(x, 0, zOf(t + bayLen / 2))
					if s > 0 then centreCF = centreCF * CFrame.Angles(0, math.pi, 0) end
					table.insert(bays, centreCF)
				end
			end
			t += bayLen
		end
	end

	-- pavements
	local sw = opts.sidewalk or 0
	if sw > 0 then
		for _, s in { -1, 1 } do
			local side = s < 0 and "L" or "R"
			local cuts = {}
			for _, g in opts.walkGaps or {} do
				if g.side == "both" or g.side == side then table.insert(cuts, { g.from, g.to }) end
			end
			table.sort(cuts, function(p, q) return p[1] < q[1] end)
			local pieces, start = {}, 0
			for _, c in cuts do
				if c[1] > start then table.insert(pieces, { start, c[1] }) end
				start = math.max(start, c[2])
			end
			if start < len then table.insert(pieces, { start, len }) end
			for k, pc in pieces do
				local l = pc[2] - pc[1]
				local zc = zOf((pc[1] + pc[2]) / 2)
				local base = CFrame.lookAt(atY((a + b) / 2, 0), atY(b, 0)) * CFrame.new(s * (W / 2 + sw / 2), 0.2, zc)
				B.part(string.format("Pavement_%s_%d", side, k), Vector3.new(sw, 1, l), base, C.Walk, Enum.Material.Concrete, m)
				local kerbCF = CFrame.lookAt(atY((a + b) / 2, 0), atY(b, 0)) * CFrame.new(s * (W / 2 + 0.3), 0.21, zc)
				B.part(string.format("Kerb_%s_%d", side, k), Vector3.new(0.6, 1.02, l), kerbCF, C.Kerb, Enum.Material.Concrete, m)
			end
		end
	end
	return m, { cfTop = cfTop, len = len, bays = bays, width = W }
end

---------------------------------------------------------------- curved road through control points (Catmull-Rom spline)
local function catmull(p0, p1, p2, p3, t)
	local t2, t3 = t * t, t * t * t
	return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
end

-- centre-line samples of a curve without building anything (same maths as B.path)
function B.pathSamples(ctrl, step)
	step = step or 8
	local pts = {}
	for i = 1, #ctrl - 1 do
		local p0, p1, p2, p3 = ctrl[math.max(i - 1, 1)], ctrl[i], ctrl[i + 1], ctrl[math.min(i + 2, #ctrl)]
		local n = math.max(1, math.ceil((p2 - p1).Magnitude / step))
		for k = 0, n - 1 do table.insert(pts, catmull(p0, p1, p2, p3, k / n)) end
	end
	table.insert(pts, ctrl[#ctrl])
	local samples, dist = {}, 0
	for i, p in pts do
		p = Vector3.new(p.X, 0, p.Z); pts[i] = p
		if i > 1 then dist += (p - pts[i - 1]).Magnitude end
	end
	dist = 0
	for i, p in pts do
		if i > 1 then dist += (p - pts[i - 1]).Magnitude end
		local a, b = pts[math.max(i - 1, 1)], pts[math.min(i + 1, #pts)]
		table.insert(samples, { pos = p, tan = (b - a).Unit, dist = dist })
	end
	return samples, dist
end

-- opts: width (24), sidewalk (0), centre ("dash"/"none"), edges (bool), step (8), walkGaps { {from=, to=, side="L"|"R"|"both"} } by distance
-- Returns the model, a list of samples { pos, tan, dist } along the centre line, and the total length.
function B.path(parent, name, ctrl, opts)
	opts = opts or {}
	local W, sw, step = opts.width or 24, opts.sidewalk or 0, opts.step or 8
	local m = B.model(name, parent)
	local pts = {}
	for i = 1, #ctrl - 1 do
		local p0, p1, p2, p3 = ctrl[math.max(i - 1, 1)], ctrl[i], ctrl[i + 1], ctrl[math.min(i + 2, #ctrl)]
		local n = math.max(1, math.ceil((p2 - p1).Magnitude / step))
		for k = 0, n - 1 do table.insert(pts, catmull(p0, p1, p2, p3, k / n)) end
	end
	table.insert(pts, ctrl[#ctrl])
	for i, p in pts do pts[i] = Vector3.new(p.X, 0, p.Z) end
	local samples, dist = {}, 0
	for i, p in pts do
		if i > 1 then dist += (p - pts[i - 1]).Magnitude end
		local a, b = pts[math.max(i - 1, 1)], pts[math.min(i + 1, #pts)]
		table.insert(samples, { pos = p, tan = (b - a).Unit, dist = dist })
	end
	local function inGap(d, side)
		for _, g in opts.walkGaps or {} do
			if (g.side == "both" or g.side == side) and d >= g.from and d <= g.to then return true end
		end
		return false
	end
	-- angle between two consecutive chords of a polyline (0 at the ends)
	local function chordAngle(P, j)
		if j < 1 or j + 2 > #P then return 0 end
		local u, v = P[j + 1] - P[j], P[j + 2] - P[j + 1]
		if u.Magnitude < 0.01 or v.Magnitude < 0.01 then return 0 end
		return math.acos(math.clamp(u.Unit:Dot(v.Unit), -1, 1))
	end
	-- offset polylines of the two pavement centre lines
	local offPts = {}
	for _, s in { -1, 1 } do
		local L = {}
		for j, smp in samples do L[j] = smp.pos + smp.tan:Cross(Vector3.yAxis) * (s * (W / 2 + sw / 2)) end
		offPts[s] = L
	end
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local len = (b - a).Magnitude
		if len > 0.01 then
			local mid = (a + b) / 2
			local ang = math.acos(math.clamp(samples[i].tan:Dot(samples[i + 1].tan), -1, 1))
			-- extend each end by enough to close the outside corner against the neighbouring piece
			local aS, aE = chordAngle(pts, i - 1), chordAngle(pts, i)
			local exS = (W / 2 + sw) * math.tan(math.min(aS, 1.2) / 2) + 0.15
			local exE = (W / 2 + sw) * math.tan(math.min(aE, 1.2) / 2) + 0.15
			local cfTop = CFrame.lookAt(atY(mid, B.TOP), atY(b, B.TOP))
			local seg = B.part("Seg_" .. i, Vector3.new(W, B.T, len + exS + exE), cfTop * CFrame.new(0, -B.T / 2, -(exE - exS) / 2), C.Asphalt, ASPHALT, m)
			seg:SetAttribute("RoadSurface", true)
			if i == 1 then m.PrimaryPart = seg end
			if opts.centre == "dash" and i % 2 == 0 then B.mark(m, "Dash_" .. i, cfTop, 0, 0, 0.5, math.min(len * 0.8, 6)) end
			if opts.edges then
				for _, s in { -1, 1 } do B.mark(m, "Edge_" .. i, cfTop, s * (W / 2 - 1), 0, 0.4, len + 0.2) end
			end
			if sw > 0 then
				-- pavement only between pavFrom and pavTo (distances); pieces are clipped exactly at those points
				local d0, d1 = samples[i].dist, samples[i + 1].dist
				local pf, pt = opts.pavFrom or -1e9, opts.pavTo or 1e9
				local c0, c1 = math.max(d0, pf), math.min(d1, pt)
				if c1 > c0 then
					-- pieces follow the pavement's own offset line, so they don't stick out on tight bends
					for _, s in { -1, 1 } do
						local sideName = s < 0 and "L" or "R"
						-- exact intervals on this side: [c0, c1] minus the walk gaps
						local ivs = { { c0, c1 } }
						for _, g in opts.walkGaps or {} do
							if g.side == "both" or g.side == sideName then
								local nxt = {}
								for _, iv in ivs do
									if g.to <= iv[1] or g.from >= iv[2] then table.insert(nxt, iv)
									else
										if g.from > iv[1] then table.insert(nxt, { iv[1], g.from }) end
										if g.to < iv[2] then table.insert(nxt, { g.to, iv[2] }) end
									end
								end
								ivs = nxt
							end
						end
						local lat = s * (W / 2 + sw / 2)
						local ra = samples[i].tan:Cross(Vector3.yAxis)
						local rb = samples[i + 1].tan:Cross(Vector3.yAxis)
						local A0, B0 = a + ra * lat, b + rb * lat
						for k, iv in ivs do
							local e0, e1 = iv[1], iv[2]
							if e1 - e0 > 0.05 then
								local A1 = A0:Lerp(B0, (e0 - d0) / (d1 - d0))
								local B1 = A0:Lerp(B0, (e1 - d0) / (d1 - d0))
								local dir = (B1 - A1)
								if dir.Magnitude > 0.01 then
									dir = dir.Unit
									local so = (e0 > d0) and 0 or ((sw / 2) * math.tan(math.min(chordAngle(offPts[s], i - 1), 1.2) / 2) + 0.1)
									local eo = (e1 < d1) and 0 or ((sw / 2) * math.tan(math.min(chordAngle(offPts[s], i), 1.2) / 2) + 0.1)
									local P0, P1 = A1 - dir * so, B1 + dir * eo
									local pm = (P0 + P1) / 2
									local pv = B.part("Pavement_" .. sideName .. i .. (k > 1 and ("_" .. k) or ""), Vector3.new(sw, 1, (P1 - P0).Magnitude), CFrame.lookAt(atY(pm, 0.2), atY(P1, 0.2)), C.Walk, Enum.Material.Concrete, m)
									pv:SetAttribute("PathPavement", true)
								end
							end
						end
					end
				end
			end
		end
	end
	return m, samples, dist
end

---------------- smooth 90 degree bend
-- turn = 1 for a left turn, -1 for a right turn. Returns end position and direction.
function B.corner(parent, name, start, dir, turn, R, N, opts)
	opts = opts or {}
	local W = opts.width or 28
	local sw = opts.sidewalk or 0
	local m = B.model(name, parent)
	local left = Vector3.yAxis:Cross(dir)
	local centre = start + left * turn * R
	local dTheta = math.rad(90 / N)
	local radial0 = (start - centre).Unit
	for i = 0, N - 1 do
		local rot = CFrame.Angles(0, (i + 0.5) * dTheta * turn, 0)
		local mid = centre + rot:VectorToWorldSpace(radial0) * R
		local tangent = rot:VectorToWorldSpace(dir)
		local cfTop = CFrame.lookAt(atY(mid, B.TOP), atY(mid + tangent, B.TOP))
		local seg = B.part(string.format("Segment_%02d", i + 1), Vector3.new(W, B.T, 2 * (R + W / 2) * math.tan(dTheta / 2) + 0.4), cfTop * CFrame.new(0, -B.T / 2, 0), C.Asphalt, ASPHALT, m)
		if i == 0 then m.PrimaryPart = seg end
		for _, s in { -1, 1 } do
			local r = R + s * turn * (W / 2 - 1)
			B.mark(m, string.format("EdgeLine_%02d_%s", i + 1, s < 0 and "L" or "R"), cfTop, s * (W / 2 - 1), 0, 0.4, 2 * r * math.tan(dTheta / 2) + 0.05)
			if sw > 0 then
				local rw = R + s * turn * (W / 2 + sw / 2)
				local base = CFrame.lookAt(atY(mid, 0), atY(mid + tangent, 0)) * CFrame.new(s * (W / 2 + sw / 2), 0.2, 0)
				B.part(string.format("Pavement_%02d_%s", i + 1, s < 0 and "L" or "R"), Vector3.new(sw, 1, 2 * (rw + sw / 2) * math.tan(dTheta / 2) + 0.1), base, C.Walk, Enum.Material.Concrete, m)
			end
		end
		if i % 2 == 0 and (opts.centre or "dash") == "dash" then
			B.mark(m, string.format("CentreDash_%02d", i // 2 + 1), cfTop, 0, 0, 0.5, 2 * R * math.tan(dTheta / 2) * 0.9)
		end
	end
	local endRot = CFrame.Angles(0, math.rad(90) * turn, 0)
	return centre + endRot:VectorToWorldSpace(radial0) * R, endRot:VectorToWorldSpace(dir)
end

---------------------------------------------------------------- give-way (double dashed) and stop lines
-- d points AWAY from the junction along the arm. laneOffset = distance of the entry lane centre from road centre.
function B.entryLine(parent, tag, centre, d, dist, kind, laneOffset, laneWidth)
	laneOffset, laneWidth = laneOffset or 7, laneWidth or 14
	local travel = -d
	local left = Vector3.yAxis:Cross(travel)
	if kind == "stop" or kind == "lights" then
		local pos = centre + d * dist + left * laneOffset
		local cf = CFrame.lookAt(atY(pos, B.TOP), atY(pos + travel, B.TOP))
		B.mark(parent, "StopLine_" .. tag, cf, 0, 0, laneWidth, 0.9)
		if kind == "stop" then
			local tpos = centre + d * (dist + 7) + left * laneOffset
			local tcf = CFrame.lookAt(atY(tpos, B.TOP), atY(tpos + travel, B.TOP))
			local p = B.part("StopText_" .. tag, Vector3.new(4, 0.05, laneWidth * 0.7), tcf * CFrame.new(0, 0.03, 0) * CFrame.Angles(0, math.rad(90), 0), C.White, SMOOTH, parent, { mark = true })
			p.Transparency = 1
			local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Top; g.Parent = p
			g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 30
			local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1
			t.Text = "STOP"; t.TextScaled = true; t.Font = Enum.Font.GothamBold; t.TextColor3 = C.White
			t.Parent = g
		end
	else
		for row = 0, 1 do
			local pos = centre + d * (dist + row * 1.4) + left * laneOffset
			local cf = CFrame.lookAt(atY(pos, B.TOP), atY(pos + travel, B.TOP))
			local n = math.floor(laneWidth / 3.5)
			for k = 0, n - 1 do
				B.mark(parent, string.format("GiveWay_%s_%d_%d", tag, row + 1, k + 1), cf, -laneWidth / 2 + 1.75 + k * 3.5, 0, 2.4, 0.6)
			end
		end
	end
end

---------------------------------------------------------------- roundabout
-- arms: { {dir=Vector3, tag="N", laneOffset=7, laneWidth=14} }
function B.roundabout(parent, name, c, arms, rIn, rOut)
	rIn, rOut = rIn or 20, rOut or 42
	local m = B.model(name, parent)
	local N = math.max(36, math.floor(rOut * 0.9))
	local dTheta = math.rad(360 / N)
	local rMid = (rIn + rOut) / 2
	for i = 0, N - 1 do
		local a = i * dTheta
		local radial = Vector3.new(math.sin(a), 0, math.cos(a))
		local tangent = Vector3.new(math.cos(a), 0, -math.sin(a))
		local mid = c + radial * rMid
		local cfTop = CFrame.lookAt(atY(mid, B.TOP), atY(mid + tangent, B.TOP))
		local seg = B.part(string.format("Ring_%02d", i + 1), Vector3.new(rOut - rIn, B.T, 2 * rOut * math.tan(dTheta / 2) + 0.4), cfTop * CFrame.new(0, -B.T / 2, 0), C.Asphalt, ASPHALT, m)
		if i == 0 then m.PrimaryPart = seg end
	end
	local up = CFrame.Angles(0, 0, math.rad(90))
	B.part("Kerb", Vector3.new(0.5, rIn * 2 + 1.5, rIn * 2 + 1.5), CFrame.new(c.X, 0.45, c.Z) * up, C.Barrier, Enum.Material.Concrete, m, { shape = Enum.PartType.Cylinder })
	B.part("Island", Vector3.new(1, rIn * 2, rIn * 2), CFrame.new(c.X, 0.6, c.Z) * up, C.Grass, Enum.Material.Grass, m, { shape = Enum.PartType.Cylinder })
	for _, arm in arms do
		B.entryLine(m, arm.tag, c, arm.dir, rOut + 2, "giveway", arm.laneOffset, arm.laneWidth)
	end
	return m
end

---------------------------------------------------------------- junction (square) with stop lines
-- arms: { {dir=, tag=, control="stop"|"giveway"|"lights"|"none", halfLen=, laneOffset=, laneWidth=} }
function B.junction(parent, name, c, sizeX, sizeZ, arms)
	local m = B.model(name, parent)
	m.PrimaryPart = B.part("Surface", Vector3.new(sizeX, B.T, sizeZ), CFrame.new(c.X, B.TOP - B.T / 2, c.Z), C.Asphalt, ASPHALT, m)
	for _, arm in arms do
		if arm.control and arm.control ~= "none" then
			local halfLen = arm.halfLen or (math.abs(arm.dir.X) > 0.5 and sizeX / 2 or sizeZ / 2)
			B.entryLine(m, arm.tag, c, arm.dir, halfLen + 1.5, arm.control, arm.laneOffset, arm.laneWidth)
		end
	end
	return m
end

---------------------------------------------------------------- sloped / raised slab (highway pieces)
-- aTop/bTop: 3D points at the centre of the top surface. Returns the model and the top-centre CFrame.
function B.slab(parent, name, aTop, bTop, width, thick, color, material)
	thick = thick or 2
	local len = (bTop - aTop).Magnitude
	local cfTop = CFrame.lookAt((aTop + bTop) / 2, bTop)
	local p = B.part(name, Vector3.new(width, thick, len + 0.2), cfTop * CFrame.new(0, -thick / 2, 0), color or C.Asphalt, material or ASPHALT, parent)
	return p, cfTop, len
end

-- concrete wall between two points on a road surface (works on slopes)
function B.barrier(parent, name, aTop, bTop, height, width)
	height, width = height or 2.6, width or 1.6
	local len = (bTop - aTop).Magnitude
	local cf = CFrame.lookAt((aTop + bTop) / 2, bTop) * CFrame.new(0, height / 2 - 0.05, 0)
	return B.part(name, Vector3.new(width, height, len + 0.1), cf, C.Barrier, Enum.Material.Concrete, parent)
end

function B.pillar(parent, name, pos, topY, size)
	size = size or 5
	local h = topY
	return B.part(name, Vector3.new(size, h, size), CFrame.new(pos.X, h / 2, pos.Z), C.Concrete, Enum.Material.Concrete, parent)
end

---------------------------------------------------------------- signs
local function pole(parent, pos, h)
	local full = h + B.WALK_TOP -- poles start at ground level so they never float
	return B.part("Pole", Vector3.new(0.4, full, 0.4), CFrame.new(pos.X, full / 2, pos.Z), C.Pole, Enum.Material.Metal, parent)
end

-- facing: direction the sign's face points (towards the drivers who must obey it)
function B.stopSign(parent, name, pos, facing)
	local m = B.model(name, parent)
	pole(m, pos, 7.5)
	local cf = CFrame.lookAt(atY(pos, B.WALK_TOP + 7.2), atY(pos + facing, B.WALK_TOP + 7.2)) * CFrame.new(0, 0, -0.3)
	-- octagon = four thin bars turned 0, 45, 90 and 135 degrees (bar length S, bar height S x 0.414)
	local S = 3.2
	local a = S * (math.sqrt(2) - 1)
	for i = 0, 3 do
		local rot = CFrame.Angles(0, 0, math.rad(45 * i))
		B.part("Red_" .. i, Vector3.new(S, a, 0.1), cf * rot, Color3.fromRGB(200, 20, 30), SMOOTH, m)
		B.part("Back_" .. i, Vector3.new(S, a, 0.1), cf * CFrame.new(0, 0, 0.1) * rot, Color3.fromRGB(150, 150, 150), Enum.Material.Metal, m)
	end
	local plate = B.part("Text", Vector3.new(S * 0.85, S * 0.4, 0.05), cf * CFrame.new(0, 0, -0.08), Color3.new(1, 1, 1), SMOOTH, m, { transparency = 1, ghost = true })
	local _, t = label(plate, Enum.NormalId.Front, "STOP", Color3.new(1, 1, 1), nil, Enum.Font.GothamBlack)
	t.Parent.LightInfluence = 0
	CollectionService:AddTag(m, "StopSign")
	return m
end

function B.speedSign(parent, name, pos, facing, limit)
	local m = B.model(name, parent)
	pole(m, pos, 7.5)
	local cf = CFrame.lookAt(atY(pos, B.WALK_TOP + 7.2), atY(pos + facing, B.WALK_TOP + 7.2)) * CFrame.new(0, 0, -0.3)
	local plate = B.part("Face", Vector3.new(3, 3, 0.15), cf, Color3.new(1, 1, 1), SMOOTH, m, { transparency = 1 })
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui"); g.Face = face; g.CanvasSize = Vector2.new(200, 200); g.LightInfluence = 0.3; g.Parent = plate
		local ring = Instance.new("Frame"); ring.Size = UDim2.fromScale(1, 1); ring.BorderSizePixel = 0
		ring.BackgroundColor3 = face == Enum.NormalId.Front and Color3.fromRGB(200, 20, 30) or Color3.fromRGB(150, 150, 150); ring.Parent = g
		local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0.5, 0); rc.Parent = ring
		if face == Enum.NormalId.Front then
			local inner = Instance.new("Frame"); inner.AnchorPoint = Vector2.new(0.5, 0.5); inner.Position = UDim2.fromScale(0.5, 0.5)
			inner.Size = UDim2.fromScale(0.78, 0.78); inner.BackgroundColor3 = Color3.new(1, 1, 1); inner.BorderSizePixel = 0; inner.Parent = ring
			local ic = Instance.new("UICorner"); ic.CornerRadius = UDim.new(0.5, 0); ic.Parent = inner
			local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(0.8, 0.6); t.AnchorPoint = Vector2.new(0.5, 0.5)
			t.Position = UDim2.fromScale(0.5, 0.5); t.BackgroundTransparency = 1; t.Text = tostring(limit); t.TextScaled = true
			t.Font = Enum.Font.GothamBlack; t.TextColor3 = Color3.new(0, 0, 0); t.Parent = inner
		end
	end
	m:SetAttribute("SpeedLimit", limit)
	CollectionService:AddTag(m, "SpeedSign")
	return m
end

-- rectangular board sign (e.g. place names)
function B.board(parent, name, pos, facing, text, w, h, bg, fg, height)
	local m = B.model(name, parent)
	height = height or 6
	for _, s in { -1, 1 } do
		local pp = (CFrame.lookAt(atY(pos, 0), atY(pos + facing, 0)) * CFrame.new(s * (w / 2 - 0.5), 0, 0)).Position
		pole(m, pp, height + h / 2)
	end
	local cf = CFrame.lookAt(atY(pos, B.WALK_TOP + height + h / 2), atY(pos + facing, B.WALK_TOP + height + h / 2)) * CFrame.new(0, 0, -0.3)
	local p = B.part("Board", Vector3.new(w, h, 0.3), cf, bg, SMOOTH, m)
	label(p, Enum.NormalId.Front, text, fg)
	return m
end

---------------------------------------------------------------- traffic signal head (state is run by the TrafficSignals script)
function B.trafficSignal(parent, name, pos, facing, group)
	local m = B.model(name, parent)
	pole(m, pos, 9)
	local cf = CFrame.lookAt(atY(pos, B.WALK_TOP + 8), atY(pos + facing, B.WALK_TOP + 8)) * CFrame.new(0, 0, -0.5)
	B.part("Housing", Vector3.new(1.6, 4.6, 1), cf, Color3.fromRGB(25, 25, 25), SMOOTH, m)
	local colours = { Red = Color3.fromRGB(70, 10, 10), Amber = Color3.fromRGB(70, 45, 5), Green = Color3.fromRGB(10, 60, 20) }
	for i, n in { "Red", "Amber", "Green" } do
		local lamp = B.part(n, Vector3.new(0.2, 1.2, 1.2), cf * CFrame.new(0, 1.5 - (i - 1) * 1.5, -0.55) * CFrame.Angles(0, math.rad(90), 0), colours[n], SMOOTH, m, { shape = Enum.PartType.Cylinder })
		lamp.CastShadow = false
	end
	m:SetAttribute("Group", group)
	CollectionService:AddTag(m, "TrafficSignal")
	return m
end

---------------------------------------------------------------- zebra crossing with flashing beacons
-- cfTop: road top frame (from B.straight), z = local position along road, W = road width
function B.zebra(parent, name, cfTop, z, W)
	local m = B.model(name, parent)
	local n = math.floor((W - 2) / 3.2)
	local start = -((n - 1) * 3.2) / 2
	for i = 0, n - 1 do
		B.mark(m, string.format("Stripe_%02d", i + 1), cfTop, start + i * 3.2, z, 1.6, 7)
	end
	for _, s in { -1, 1 } do
		local pos = (cfTop * CFrame.new(s * (W / 2 + 2), 0, z - 4.5)).Position
		local pm = B.model("Beacon_" .. (s < 0 and "L" or "R"), m)
		B.part("Pole", Vector3.new(0.5, 7, 0.5), CFrame.new(pos.X, B.WALK_TOP + 3.5, pos.Z), Color3.fromRGB(30, 30, 30), SMOOTH, pm)
		local ball = B.part("Globe", Vector3.new(1.4, 1.4, 1.4), CFrame.new(pos.X, B.WALK_TOP + 7.6, pos.Z), Color3.fromRGB(255, 170, 30), Enum.Material.Neon, pm, { shape = Enum.PartType.Ball })
		ball.CastShadow = false
		CollectionService:AddTag(ball, "BeaconGlobe")
	end
	return m
end

---------------------------------------------------------------- street light
function B.streetLight(parent, name, pos, towardRoad)
	local m = B.model(name, parent)
	B.part("Pole", Vector3.new(0.6, 14, 0.6), CFrame.new(pos.X, B.WALK_TOP + 7, pos.Z), C.Pole, Enum.Material.Metal, m)
	local armCF = CFrame.lookAt(atY(pos, B.WALK_TOP + 13.8), atY(pos + towardRoad, B.WALK_TOP + 13.8)) * CFrame.new(0, 0, -2)
	B.part("Arm", Vector3.new(0.4, 0.4, 4), armCF, C.Pole, Enum.Material.Metal, m)
	local lamp = B.part("Lamp", Vector3.new(1, 0.4, 2), armCF * CFrame.new(0, -0.35, -1.6), Color3.fromRGB(255, 240, 200), Enum.Material.Neon, m)
	lamp.CastShadow = false
	CollectionService:AddTag(m, "StreetLight")
	return m
end

---------------------------------------------------------------- nature
function B.tree(parent, name, pos, scale, rng)
	scale = scale or 1
	local m = B.model(name, parent)
	local y0 = pos.Y
	B.part("Trunk", Vector3.new(6 * scale, 1.4 * scale, 1.4 * scale), CFrame.new(pos.X, y0 + 3 * scale, pos.Z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(105, 75, 50), Enum.Material.Wood, m, { shape = Enum.PartType.Cylinder })
	local g = rng and rng:NextInteger(0, 30) or 15
	B.part("Leaves", Vector3.new(9, 9, 9) * scale, CFrame.new(pos.X, y0 + 9 * scale, pos.Z), Color3.fromRGB(50 + g, 120 + g, 50), Enum.Material.Grass, m, { shape = Enum.PartType.Ball })
	return m
end

---------------------------------------------------------------- buildings
-- frontPos: point on the ground at the middle of the building's front wall. facing: direction the front faces.
local function frame(frontPos, facing, depth, y)
	return CFrame.lookAt(atY(frontPos, y), atY(frontPos + facing, y)) * CFrame.new(0, 0, depth / 2)
end
B.frame = frame

function B.shop(parent, name, frontPos, facing, w, d, h, color, sign, awning)
	local m = B.model(name, parent)
	local base = frame(frontPos, facing, d, 0)
	m.PrimaryPart = B.part("Body", Vector3.new(w, h, d), base * CFrame.new(0, B.WALK_TOP + h / 2, 0), color, Enum.Material.SmoothPlastic, m)
	B.part("ShopWindow", Vector3.new(w - 3, 7, 0.3), base * CFrame.new(0, B.WALK_TOP + 4.5, -d / 2 - 0.1), Color3.fromRGB(150, 200, 230), Enum.Material.Glass, m, { transparency = 0.25 })
	B.part("Door", Vector3.new(4, 7.5, 0.4), base * CFrame.new(w / 2 - 5, B.WALK_TOP + 3.75, -d / 2 - 0.15), Color3.fromRGB(60, 45, 35), Enum.Material.Wood, m)
	local aw = B.part("Awning", Vector3.new(w, 0.4, 4.5), base * CFrame.new(0, B.WALK_TOP + 9.6, -d / 2 - 2.1) * CFrame.Angles(math.rad(-15), 0, 0), awning, Enum.Material.Fabric, m)
	aw.CanCollide = false
	local board = B.part("SignBoard", Vector3.new(w * 0.8, 2.6, 0.4), base * CFrame.new(0, B.WALK_TOP + 12, -d / 2 - 0.2), Color3.fromRGB(245, 240, 230), SMOOTH, m)
	label(board, Enum.NormalId.Front, sign, Color3.fromRGB(30, 30, 40))
	if h > 16 then
		for floor = 1, math.floor((h - 14) / 7) do
			B.part("UpperWindows_" .. floor, Vector3.new(w - 4, 3, 0.3), base * CFrame.new(0, B.WALK_TOP + 14 + floor * 7 - 2, -d / 2 - 0.1), Color3.fromRGB(140, 180, 210), Enum.Material.Glass, m)
		end
	end
	return m
end

function B.office(parent, name, frontPos, facing, w, d, h, color, sign)
	local m = B.model(name, parent)
	local base = frame(frontPos, facing, d, 0)
	m.PrimaryPart = B.part("Body", Vector3.new(w, h, d), base * CFrame.new(0, B.WALK_TOP + h / 2, 0), Color3.fromRGB(120, 160, 190), Enum.Material.Glass, m)
	local floors = math.floor(h / 8)
	for i = 1, floors do
		B.part("FloorBand_" .. i, Vector3.new(w + 0.4, 1.2, d + 0.4), base * CFrame.new(0, B.WALK_TOP + i * 8, 0), color, Enum.Material.Concrete, m)
	end
	B.part("Entrance", Vector3.new(8, 8, 0.4), base * CFrame.new(0, B.WALK_TOP + 4, -d / 2 - 0.2), Color3.fromRGB(40, 40, 45), SMOOTH, m)
	if sign then
		local board = B.part("SignBoard", Vector3.new(math.min(w - 4, 24), 3, 0.4), base * CFrame.new(0, B.WALK_TOP + 10, -d / 2 - 0.3), Color3.fromRGB(30, 30, 35), SMOOTH, m)
		label(board, Enum.NormalId.Front, sign, Color3.new(1, 1, 1))
	end
	return m
end

function B.house(parent, name, frontPos, facing, w, d, color, roofColor)
	local m = B.model(name, parent)
	local base = frame(frontPos, facing, d, 0)
	local h = 12
	m.PrimaryPart = B.part("Walls", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), color, Enum.Material.Brick, m)
	local roofH = 6
	for _, s in { -1, 1 } do
		-- two wedges make a pitched roof
		B.wedge("Roof_" .. (s < 0 and "Front" or "Back"), Vector3.new(w + 1, roofH, d / 2 + 0.5), base * CFrame.new(0, h + roofH / 2, s * (d / 4 + 0.25)) * CFrame.Angles(0, s > 0 and math.pi or 0, 0), roofColor, Enum.Material.Slate, m)
	end
	B.part("Door", Vector3.new(3.5, 7, 0.4), base * CFrame.new(-w / 4, 3.5, -d / 2 - 0.15), Color3.fromRGB(90, 50, 35), Enum.Material.Wood, m)
	B.part("Window_1", Vector3.new(5, 4, 0.3), base * CFrame.new(w / 5, 6, -d / 2 - 0.1), Color3.fromRGB(150, 200, 230), Enum.Material.Glass, m)
	B.part("Window_2", Vector3.new(w - 6, 3, 0.3), base * CFrame.new(0, 10, -d / 2 - 0.1), Color3.fromRGB(150, 200, 230), Enum.Material.Glass, m)
	return m
end

function B.box(parent, name, frontPos, facing, w, d, h, color, material, sign)
	local m = B.model(name, parent)
	local base = frame(frontPos, facing, d, 0)
	m.PrimaryPart = B.part("Body", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), color, material or Enum.Material.Concrete, m)
	if sign then
		local board = B.part("SignBoard", Vector3.new(math.min(w * 0.6, 40), 4, 0.4), base * CFrame.new(0, h - 3, -d / 2 - 0.25), Color3.fromRGB(245, 245, 240), SMOOTH, m)
		label(board, Enum.NormalId.Front, sign, Color3.fromRGB(30, 30, 40))
	end
	return m
end

---------------------------------------------------------------- parked vehicles (scenery only, anchored)
function B.parkedCar(parent, name, cf, color)
	local m = B.model(name, parent)
	local base = cf - cf.Position + atY(cf.Position, B.TOP)
	m.PrimaryPart = B.part("Body", Vector3.new(6, 2, 12.5), base * CFrame.new(0, 2.3, 0), color, SMOOTH, m)
	B.part("Cabin", Vector3.new(5.6, 2.2, 6), base * CFrame.new(0, 4.4, 0.8), Color3.fromRGB(140, 180, 210), Enum.Material.Glass, m, { transparency = 0.3 })
	B.part("Roof", Vector3.new(5.8, 0.3, 6), base * CFrame.new(0, 5.6, 0.8), color, SMOOTH, m)
	for _, x in { -2.6, 2.6 } do
		for _, z in { -4, 4 } do
			B.part("Wheel", Vector3.new(1.2, 3, 3), base * CFrame.new(x, 1.5, z), Color3.fromRGB(25, 25, 25), SMOOTH, m, { shape = Enum.PartType.Cylinder })
		end
	end
	return m
end

function B.parkedBike(parent, name, cf, color)
	local m = B.model(name, parent)
	local base = cf - cf.Position + atY(cf.Position, B.TOP)
	m.PrimaryPart = B.part("Frame", Vector3.new(0.8, 1.6, 4), base * CFrame.new(0, 2.6, 0), color, SMOOTH, m)
	B.part("Seat", Vector3.new(1, 0.4, 2), base * CFrame.new(0, 3.6, 0.6), Color3.fromRGB(25, 25, 25), SMOOTH, m)
	B.part("Handlebar", Vector3.new(2.4, 0.3, 0.3), base * CFrame.new(0, 4, -1.8), Color3.fromRGB(40, 40, 40), Enum.Material.Metal, m)
	for _, z in { -2, 2 } do
		B.part("Wheel", Vector3.new(0.5, 2.6, 2.6), base * CFrame.new(0, 1.3, z), Color3.fromRGB(25, 25, 25), SMOOTH, m, { shape = Enum.PartType.Cylinder })
	end
	return m
end

return B
