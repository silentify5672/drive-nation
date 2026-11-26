-- DrivingCentreBuilder: builds the driving centre north of the highway (CDC-style circuit).
-- Developer tool used by Claude. Each build function clears and rebuilds its own folder.
-- Layout (studs, north = -Z): see the project doc driving-test-plan.md section 1.
local DC = {}
local DT = game.ServerStorage.DevTools
local B = require(DT.TownBuilder:Clone())
local SW = require(DT.StreetWorks:Clone())
DC.B, DC.SW = B, SW
local V = Vector3.new
local function P(x, z) return V(x, 0, z) end
DC.P = P
local C = B.C
local SM = Enum.Material.SmoothPlastic

---------------------------------------------------------------- layout numbers
local L = {
	loop = { x0 = -466, x1 = 166, z0 = -1366, z1 = -874, R = 30, W = 28 },
	ns = -150, -- inner north-south road (x)
	ew = -1120, -- inner east-west road (z)
	entranceX = 0,
}
DC.L = L

---------------------------------------------------------------- folders
function DC.folder(parentName, name)
	local root = workspace:FindFirstChild(parentName)
	local dc = root:FindFirstChild("DrivingCentre")
	if not dc then dc = Instance.new("Folder"); dc.Name = "DrivingCentre"; dc.Parent = root end
	return B.folder(name, dc)
end
function DC.get(parentName, name)
	local root = workspace:FindFirstChild(parentName)
	local dc = root and root:FindFirstChild("DrivingCentre")
	return dc and dc:FindFirstChild(name)
end

---------------------------------------------------------------- painting helpers
local function markPart(parent, name, size, cf, color)
	return B.part(name, size, cf, color or C.White, SM, parent, { mark = true })
end
DC.markPart = markPart

-- arrow painted on the road at pos, pointing along dir
function DC.arrow(parent, name, pos, dir, len, color)
	len = len or 9
	dir = V(dir.X, 0, dir.Z).Unit
	local cf = CFrame.lookAt(V(pos.X, B.TOP + 0.03, pos.Z), V(pos.X + dir.X, B.TOP + 0.03, pos.Z + dir.Z))
	markPart(parent, name .. "_Shaft", V(0.8, 0.05, len * 0.7), cf * CFrame.new(0, 0, len * 0.15), color)
	for _, s in { -1, 1 } do
		markPart(parent, name .. "_Head", V(0.8, 0.05, len * 0.38), cf * CFrame.new(0, 0, -len * 0.5) * CFrame.Angles(0, s * math.rad(35), 0) * CFrame.new(0, 0, len * 0.19), color)
	end
end

-- words painted on the ground, readable by a driver heading in direction dir
function DC.groundText(parent, name, pos, dir, str, w, l, color, y)
	dir = V(dir.X, 0, dir.Z).Unit
	local top = (y or B.TOP) + 0.04
	local p = B.part(name, V(w, 0.05, l), CFrame.lookAt(V(pos.X, top, pos.Z), V(pos.X + dir.X, top, pos.Z + dir.Z)), C.White, SM, parent, { mark = true, transparency = 1 })
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Top; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 30; g.LightInfluence = 0.3
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextScaled = true
	t.Font = Enum.Font.GothamBold; t.Text = str; t.TextColor3 = color or Color3.fromRGB(245, 245, 245)
	t.Parent = g
	return p
end

-- polyline offset sideways by d (positive = right of travel), mitred corners
function DC.offsetPolyline(pts, d)
	local out = {}
	local Y = Vector3.yAxis
	for i, p in pts do
		local tPrev = i > 1 and (p - pts[i - 1]).Unit or nil
		local tNext = i < #pts and (pts[i + 1] - p).Unit or nil
		if tPrev and tNext then
			local n1, n2 = tPrev:Cross(Y), tNext:Cross(Y)
			local m = n1 + n2
			if m.Magnitude < 1e-3 then m = n1 else m = m.Unit end
			out[i] = p + m * (d / math.max(0.3, m:Dot(n1)))
		else
			local t = tPrev or tNext
			out[i] = p + t:Cross(Y) * d
		end
	end
	return out
end

-- low course kerb along a polyline, red / white blocks. Every block is tagged for the driving test.
function DC.kerbLine(parent, course, pts, d, opts)
	opts = opts or {}
	local h, w = opts.h or 0.6, opts.w or 0.8
	local o = DC.offsetPolyline(pts, d)
	local n = 0
	for i = 1, #o - 1 do
		local a, b = o[i], o[i + 1]
		local len = (b - a).Magnitude
		local pieces = math.max(1, math.floor(len / 4 + 0.5))
		for j = 1, (len > 0.05 and pieces or 0) do
			n += 1
			local pa, pb = a:Lerp(b, (j - 1) / pieces), a:Lerp(b, j / pieces)
			local mid = (pa + pb) / 2
			local cf = CFrame.lookAt(V(mid.X, h / 2, mid.Z), V(pb.X, h / 2, pb.Z))
			local col = (n % 2 == 0) and Color3.fromRGB(235, 235, 235) or Color3.fromRGB(200, 40, 40)
			local ov = (j == pieces) and (opts.overlap or w) or 0.02
			local k = B.part("Kerb_" .. course .. "_" .. n, V(w, h, len / pieces + ov), cf * CFrame.new(0, 0, -(ov - 0.02) / 2 * (j == pieces and 1 or 0)), col, Enum.Material.Concrete, parent)
			k:SetAttribute("CourseKerb", course)
		end
	end
end

-- flat road along a polyline with square corners (crank courses)
function DC.polySurface(parent, name, pts, W, top)
	top = top or 0.19
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local len = (b - a).Magnitude
		local ext = W -- reaches half a lane past each corner on both ends
		local mid = (a + b) / 2
		local cf = CFrame.lookAt(V(mid.X, top - 0.5, mid.Z), V(b.X, top - 0.5, b.Z))
		local p = B.part(name .. "_" .. i, V(W, 1, len + ext), cf, C.Asphalt, Enum.Material.Asphalt, parent)
		p:SetAttribute("RoadSurface", true)
		p.CastShadow = false
	end
end

-- a white line painted along a polyline
function DC.lineAlong(parent, name, pts, d, width, color)
	local o = DC.offsetPolyline(pts, d or 0)
	for i = 1, #o - 1 do
		local a, b = o[i], o[i + 1]
		local len = (b - a).Magnitude
		local mid = (a + b) / 2
		markPart(parent, name .. "_" .. i, V(width or 0.4, 0.05, len + (width or 0.4)), CFrame.lookAt(V(mid.X, B.TOP + 0.03, mid.Z), V(b.X, B.TOP + 0.03, b.Z)), color)
	end
end

-- invisible box used by the driving test to know where a course / bay / checkpoint is
function DC.zone(parent, name, cf, size, attrs)
	local z = B.part(name, size, cf, Color3.fromRGB(255, 0, 255), SM, parent, { ghost = true, transparency = 1 })
	z.CastShadow = false
	z.CanQuery = false
	for k, v in attrs or {} do z:SetAttribute(k, v) end
	return z
end

---------------------------------------------------------------- STEP 2: circuit roads
function DC.buildRoads()
	local f = DC.folder("Roads", "CircuitRoads")
	local lp = L.loop
	local W, R = lp.W, lp.R
	local opts = { width = W, centre = "dash" }
	-- outer loop, anticlockwise: east along the south side, north up the east side, west along the north side, south down the west side
	local pos, dir = P(lp.x0 + R, lp.z1), V(1, 0, 0)
	local sides = {
		{ name = "Loop_South", to = P(lp.x1 - R, lp.z1) },
		{ name = "Loop_East", to = P(lp.x1, lp.z0 + R) },
		{ name = "Loop_North", to = P(lp.x0 + R, lp.z0) },
		{ name = "Loop_West", to = P(lp.x0, lp.z1 - R) },
	}
	local corners = { "Loop_CornerSE", "Loop_CornerNE", "Loop_CornerNW", "Loop_CornerSW" }
	for i, s in sides do
		B.straight(f, s.name, pos, s.to, opts)
		pos, dir = B.corner(f, corners[i], s.to, dir, 1, R, 10, opts)
	end
	-- inner roads (two-way)
	local ns, ew = L.ns, L.ew
	local hw = W / 2
	B.straight(f, "Inner_NS_South", P(ns, lp.z1 - hw), P(ns, ew + hw), opts)
	B.straight(f, "Inner_NS_North", P(ns, ew - hw), P(ns, lp.z0 + hw), opts)
	B.straight(f, "Inner_EW_West", P(lp.x0 + hw, ew), P(ns - hw, ew), opts)
	B.straight(f, "Inner_EW_East", P(ns + hw, ew), P(lp.x1 - hw, ew), opts)
	-- entrance road (Main Road crosses the loop into the office zone, then meets the E-W inner road)
	local ex = L.entranceX
	local ent, entInfo = B.straight(f, "EntranceRoad", P(ex, lp.z1 - hw), P(ex, ew + hw), opts)
	DC.entranceInfo = entInfo
	-- connectors across the loop to the truck yard (north) and the motorbike area (east)
	B.straight(f, "TruckYardGate", P(ns, lp.z0 - hw), P(ns, -1400), opts)
	B.straight(f, "BikeAreaGate", P(lp.x1 + hw, ew), P(200, ew), opts)

	-- open the edge lines where roads meet
	local roots = { f }
	local function mouth(p) SW.cutMouth(p, hw + 2, hw + 2, roots) end
	for _, p in {
		P(ns, lp.z1 - hw), P(ns, ew + hw), P(ns, ew - hw), P(ns, lp.z0 + hw), P(ns, lp.z0 - hw),
		P(lp.x0 + hw, ew), P(ns - hw, ew), P(ns + hw, ew), P(lp.x1 - hw, ew), P(lp.x1 + hw, ew),
		P(ex, lp.z1 - hw), P(ex, lp.z1 + hw), P(ex, ew + hw),
	} do mouth(p) end
	-- Main Road's own edge lines at the crossing
	SW.cutMouth(P(ex, lp.z1 + hw), hw + 2, hw + 2, { workspace.Roads.Streets.DrivingCentreRoad })

	-- centre crossroads: box junction + the circuit's only traffic lights
	local c = P(ns, ew)
	local arms = {}
	for _, a in { { V(0, 0, 1), "S" }, { V(0, 0, -1), "N" }, { V(1, 0, 0), "E" }, { V(-1, 0, 0), "W" } } do
		table.insert(arms, { dir = a[1], tag = "Box_" .. a[2], control = "lights", halfLen = hw + 1.5, laneOffset = 7, laneWidth = 14 })
	end
	local jm = B.junction(f, "Junction_BoxLights", c, W, W, arms)
	local yellow = C.Yellow
	local jcf = CFrame.new(c.X, B.TOP, c.Z)
	for _, e in { { 0, -12.5, 25, 0.5 }, { 0, 12.5, 25, 0.5 }, { -12.5, 0, 0.5, 25 }, { 12.5, 0, 0.5, 25 } } do
		B.mark(jm, "BoxEdge", jcf, e[1], e[2], e[3], e[4], yellow)
	end
	for _, ang in { 45, -45 } do
		for _, off in { -8, 0, 8 } do
			local len = 2 * (12.5 - math.abs(off) / math.sqrt(2)) * math.sqrt(2) - 1.2 -- stays inside the yellow box
			B.mark(jm, "BoxCross", jcf * CFrame.Angles(0, math.rad(ang), 0), off, 0, 0.45, len, yellow)
		end
	end
	for _, a in arms do
		local d = a.dir
		local travel = -d
		local left = V(travel.Z, 0, -travel.X)
		local sp = c + d * (hw + 4) + left * (hw + 2)
		B.trafficSignal(jm, "Signal_" .. a.tag, sp, d, math.abs(d.Z) > 0.5 and "NS" or "EW")
	end

	-- T-junctions where inner roads meet the loop: give way to the loop, turn left only
	local gw = B.model("GiveWays", f)
	local function giveWay(tag, mouthP, awayDir)
		B.entryLine(gw, tag, mouthP, awayDir, 1.5, "giveway", 7, 14)
		-- left-turn arrow on the approach lane
		local travel = -awayDir
		local left = V(travel.Z, 0, -travel.X)
		DC.arrow(gw, "TurnLeft_" .. tag, mouthP + awayDir * 14 + left * 7, travel, 8)
		DC.arrow(gw, "TurnLeft2_" .. tag, mouthP + awayDir * 6 + left * 7 + left * 2.5, left, 5)
	end
	giveWay("NS_South", P(ns, lp.z1 - hw), V(0, 0, -1))
	giveWay("EW_West", P(lp.x0 + hw, ew), V(1, 0, 0))
	-- crossings of the loop (north gate, east gate, entrance): stop, loop traffic has priority
	local stops = B.model("Stops", f)
	local function stop(tag, mouthP, awayDir)
		B.entryLine(stops, tag, mouthP, awayDir, 1.5, "stop", 7, 14)
		local travel = -awayDir
		local left = V(travel.Z, 0, -travel.X)
		B.stopSign(stops, "StopSign_" .. tag, mouthP + awayDir * 3 + left * (hw + 2.5), awayDir)
	end
	stop("Gate_N_In", P(ns, lp.z0 + hw), V(0, 0, 1))
	stop("Gate_N_Out", P(ns, lp.z0 - hw), V(0, 0, -1))
	stop("Gate_E_In", P(lp.x1 - hw, ew), V(-1, 0, 0))
	stop("Gate_E_Out", P(lp.x1 + hw, ew), V(1, 0, 0))
	stop("Entrance_In", P(ex, lp.z1 + hw), V(0, 0, 1))
	stop("Entrance_Out", P(ex, lp.z1 - hw), V(0, 0, -1))
	-- E-W inner road meets the entrance road: give way
	B.entryLine(gw, "Entrance_EW", P(ex, ew + hw), V(0, 0, 1), 1.5, "giveway", 7, 14)

	-- one-way arrows all round the loop
	local arrows = B.model("LoopArrows", f)
	local k = 0
	local function along(a, b, every)
		local d = (b - a)
		local len = d.Magnitude
		d = d.Unit
		local right = d:Cross(Vector3.yAxis)
		for t = 40, len - 40, every do
			for _, lane in { -7, 7 } do
				k += 1
				DC.arrow(arrows, "Arrow_" .. k, a + d * t + right * lane, d, 9)
			end
		end
	end
	along(P(lp.x0 + R, lp.z1), P(lp.x1 - R, lp.z1), 120)
	along(P(lp.x1, lp.z1 - R), P(lp.x1, lp.z0 + R), 120)
	along(P(lp.x1 - R, lp.z0), P(lp.x0 + R, lp.z0), 120)
	along(P(lp.x0, lp.z0 + R), P(lp.x0, lp.z1 - R), 120)
	-- "ONE WAY" boards facing traffic arriving from Main Road
	B.board(f, "Sign_OneWay", P(ex - 26, lp.z1 - hw - 6), V(0, 0, 1), "ONE WAY  --->", 12, 2.4, Color3.fromRGB(30, 60, 160), Color3.new(1, 1, 1), 3)
	B.speedSign(f, "Speed30_Entrance", P(ex - 17, lp.z1 + hw + 10), V(0, 0, 1), 30)
	-- circuit roads sit at the normal road height; nothing here should cast shadows on the ground
	for _, p in f:GetDescendants() do
		if p:IsA("BasePart") and p.Material == Enum.Material.Asphalt then p.CastShadow = false end
	end
	return f
end

---------------------------------------------------------------- STEP 3: courses
-- S-course side offset at distance s along a curved section of length len (two bends per wavelength lam).
-- The bends fade in and out smoothly, so there is no kink where the straight lead-in meets the curve.
function DC.sShape(s, len, lam, A)
	if s <= 0 or s >= len then return 0 end
	local function smooth(u) u = math.clamp(u, 0, 1) return u * u * (3 - 2 * u) end
	local w = smooth(s / 30) * smooth((len - s) / 30)
	return A * math.sin(2 * math.pi * s / lam) * w
end
-- flat course surface along a list of sample points (curves)
function DC.curveSurface(parent, name, pts, W, top)
	top = top or 0.19
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local len = (b - a).Magnitude
		local mid = (a + b) / 2
		local p = B.part(name .. "_" .. i, V(W, 1, len + 0.8), CFrame.lookAt(V(mid.X, top - 0.5, mid.Z), V(b.X, top - 0.5, b.Z)), C.Asphalt, Enum.Material.Asphalt, parent)
		p:SetAttribute("RoadSurface", true)
		p.CastShadow = false
	end
end

local function rect(parent, name, x0, x1, z0, z1, top, color, material)
	local p = B.part(name, V(math.abs(x1 - x0), 1, math.abs(z1 - z0)), CFrame.new((x0 + x1) / 2, (top or 0.19) - 0.5, (z0 + z1) / 2), color or C.Asphalt, material or Enum.Material.Asphalt, parent)
	p.CastShadow = false
	if (material or Enum.Material.Asphalt) == Enum.Material.Asphalt then p:SetAttribute("RoadSurface", true) end
	return p
end
DC.rect = rect

-- a straight course kerb block (axis-aligned box helper)
local function kerbBox(parent, course, name, x0, x1, z0, z1, h, y0)
	h = h or 0.6
	local sx, sz = math.max(0.8, math.abs(x1 - x0)), math.max(0.8, math.abs(z1 - z0))
	local long = math.max(sx, sz)
	local pieces = (h < 1.5 and long > 6) and math.floor(long / 4 + 0.5) or 1
	local first
	for i = 1, pieces do
		local t0, t1 = (i - 1) / pieces, i / pieces
		local cx, cz, px, pz
		if sx >= sz then
			local a, b = math.min(x0, x1), math.max(x0, x1)
			cx, cz, px, pz = a + (b - a) * (t0 + t1) / 2, (z0 + z1) / 2, sx / pieces, sz
		else
			local a, b = math.min(z0, z1), math.max(z0, z1)
			cx, cz, px, pz = (x0 + x1) / 2, a + (b - a) * (t0 + t1) / 2, sx, sz / pieces
		end
		local col = (i % 2 == 0) and Color3.fromRGB(235, 235, 235) or Color3.fromRGB(200, 40, 40)
		local k = B.part("Kerb_" .. course .. "_" .. name, V(px, h, pz), CFrame.new(cx, (y0 or 0) + h / 2, cz), col, Enum.Material.Concrete, parent)
		k:SetAttribute("CourseKerb", course)
		first = first or k
	end
	return first
end
DC.kerbBox = kerbBox

local function flatLine(parent, name, x0, x1, z0, z1, color, y)
	return markPart(parent, name, V(math.max(0.4, math.abs(x1 - x0)), 0.05, math.max(0.4, math.abs(z1 - z0))), CFrame.new((x0 + x1) / 2, (y or B.TOP) + 0.03, (z0 + z1) / 2), color)
end
DC.flatLine = flatLine

local function zoneBox(parent, name, x0, x1, z0, z1, attrs, h)
	h = h or 12
	return DC.zone(parent, name, CFrame.new((x0 + x1) / 2, h / 2, (z0 + z1) / 2), V(math.abs(x1 - x0), h, math.abs(z1 - z0)), attrs)
end
DC.zoneBox = zoneBox

function DC.courseBoard(parent, num, title, pos, facing)
	return B.board(parent, "CourseBoard_" .. num, pos, facing, num .. "  " .. title, 10, 2.6, Color3.fromRGB(20, 110, 60), Color3.new(1, 1, 1), 3)
end

function DC.buildCourses()
	local f = DC.folder("Roads", "Courses")
	local zf = DC.folder("Roads", "Zones")
	local roadsF = DC.get("Roads", "CircuitRoads")
	local mouths = {} -- points on the loop centreline next to course mouths (for removing loop arrows)
	local function cut(p, half) SW.cutMouth(p, half, half, { roadsF }) end
	local ns = L.ns
	local lp = L.loop
	local xW = lp.x0 + 14 -- loop west inner edge  (-452)
	local xE = lp.x1 - 14 -- loop east inner edge  (152)
	local nsW, nsE = ns - 14, ns + 14

	------------------------------------------------ 1  S-course (east -> west, from the N-S road to the loop)
	do
		local m = B.model("Course1_SCourse", f)
		local W, A, lam, zc = 12, 15, 120, -1290
		local pts = {}
		local span = nsW - xW
		for t = 0, span, 3 do
			local z = zc
			z = zc + DC.sShape(t - 24, 2 * lam, lam, A)
			table.insert(pts, P(nsW - t, z))
		end
		if (pts[#pts] - P(xW, zc)).Magnitude > 0.1 then table.insert(pts, P(xW, zc)) end
		DC.curveSurface(m, "Surface", pts, W)
		local kp = {}
		for i, p in pts do if p.X < nsW - 4 and p.X > xW + 4 then table.insert(kp, p) end end
		DC.kerbLine(m, "S", kp, W / 2 + 0.4)
		DC.kerbLine(m, "S", kp, -(W / 2 + 0.4))
		cut(P(nsW, zc), W / 2 + 0.5); cut(P(xW, zc), W / 2 + 0.5)
		table.insert(mouths, P(lp.x0, zc))
		DC.arrow(m, "Arrow_In", P(nsW - 10, zc), V(-1, 0, 0), 7)
		B.entryLine(m, "S_Exit", P(xW, zc), V(1, 0, 0), 1.5, "giveway", 0, W)
		DC.courseBoard(m, 5, "S-COURSE", P(nsW - 6, zc - W / 2 - 10), V(1, 0, 0))
		zoneBox(zf, "Course_S_Start", nsW - 14, nsW - 4, zc - W / 2, zc + W / 2, { Course = "S", Role = "Start" })
		zoneBox(zf, "Course_S_End", xW + 2, xW + 12, zc - W / 2, zc + W / 2, { Course = "S", Role = "End" })
		zoneBox(zf, "Course_S_Area", xW, nsW, zc - A - W, zc + A + W, { Course = "S", Role = "Area" })
	end

	------------------------------------------------ 2  Crank (west -> east, from the loop to the N-S road)
	do
		local m = B.model("Course2_Crank", f)
		local W = 15
		local pts = { P(xW, -1175), P(-405, -1175), P(-405, -1222), P(-345, -1222), P(-345, -1175), P(-285, -1175), P(-285, -1222), P(nsW, -1222) }
		DC.polySurface(m, "Surface", pts, W)
		local kp = table.clone(pts)
		kp[1] = P(xW + 4, -1175); kp[#kp] = P(nsW - 4, -1222)
		DC.kerbLine(m, "Crank", kp, W / 2 + 0.4)
		DC.kerbLine(m, "Crank", kp, -(W / 2 + 0.4))
		cut(P(xW, -1175), W / 2 + 0.5); cut(P(nsW, -1222), W / 2 + 0.5)
		table.insert(mouths, P(lp.x0, -1175))
		DC.arrow(m, "Arrow_In", P(xW + 10, -1175), V(1, 0, 0), 7)
		B.entryLine(m, "Crank_Exit", P(nsW, -1222), V(-1, 0, 0), 1.5, "giveway", 0, W)
		DC.courseBoard(m, 6, "CRANK", P(xW + 8, -1175 + W / 2 + 10), V(-1, 0, 0)) -- outside of the turn in
		zoneBox(zf, "Course_Crank_Start", xW + 4, xW + 14, -1182.5, -1167.5, { Course = "Crank", Role = "Start" })
		zoneBox(zf, "Course_Crank_End", nsW - 14, nsW - 4, -1229.5, -1214.5, { Course = "Crank", Role = "End" })
		zoneBox(zf, "Course_Crank_Area", xW, nsW, -1232, -1165, { Course = "Crank", Role = "Area" })
	end

	------------------------------------------------ 3  Parallel parking (two one-way lanes heading east, notches on the left)
	do
		local m = B.model("Course3_Parallel", f)
		local W, D, BL = 14, 9, 22
		local bayN = 0
		for li, zl in { -1050, -985 } do
			rect(m, "Lane" .. li, xW - 2, nsW + 2, zl - W / 2, zl + W / 2)
			cut(P(xW, zl), W / 2 + 0.5); cut(P(nsW, zl), W / 2 + 0.5)
			table.insert(mouths, P(lp.x0, zl))
			-- south kerb all along
			kerbBox(m, "Parallel", "S" .. li, xW + 2, nsW - 2, zl + W / 2, zl + W / 2 + 0.8)
			-- north side: kerb with notches
			local zN = zl - W / 2
			local last = xW + 2
			for _, bx in { -390, -340, -290, -240 } do
				bayN += 1
				local x0, x1 = bx - BL / 2, bx + BL / 2
				kerbBox(m, "Parallel", "N" .. bayN, last, x0, zN - 0.8, zN)
				rect(m, "Notch" .. bayN, x0, x1, zN - D, zN + 0.5)
				kerbBox(m, "Parallel", "Back" .. bayN, x0 - 0.8, x1 + 0.8, zN - D - 0.8, zN - D)
				kerbBox(m, "Parallel", "EndW" .. bayN, x0 - 0.8, x0, zN - D, zN)
				kerbBox(m, "Parallel", "EndE" .. bayN, x1, x1 + 0.8, zN - D, zN)
				DC.groundText(m, "BayNo" .. bayN, P(bx, zN - D / 2), V(0, 0, -1), "PP" .. bayN, 4, 3)
				zoneBox(zf, "Bay_Parallel_" .. bayN, x0, x1, zN - D, zN, { Course = "Parallel", Role = "Bay", Bay = bayN })
				last = x1
			end
			kerbBox(m, "Parallel", "N" .. li .. "_end", last, nsW - 2, zN - 0.8, zN)
			DC.arrow(m, "Arrow_In" .. li, P(xW + 12, zl), V(1, 0, 0), 7)
			B.entryLine(m, "Parallel_Exit" .. li, P(nsW, zl), V(-1, 0, 0), 1.5, "giveway", 0, W)
			zoneBox(zf, "Course_Parallel" .. li .. "_Area", xW, nsW, zl - W / 2 - D, zl + W / 2, { Course = "Parallel", Role = "Area", Lane = li })
		end
		DC.courseBoard(m, 9, "PARALLEL PARKING", P(xW + 8, -1050 + 7 + 10), V(-1, 0, 0))
	end

	------------------------------------------------ 10  Kerbside stop (one-way heading east, parked cars along the left kerb)
	do
		local m = B.model("Course4_Kerbside", f)
		local W, zl = 20, -918 -- 7-wide kerbside strip on the north (left) side + 13-wide driving lane
		local zN, zS = zl - W / 2, zl + W / 2
		rect(m, "Lane", xW - 2, nsW + 2, zN, zS)
		cut(P(xW, zl), W / 2 + 0.5); cut(P(nsW, zl), W / 2 + 0.5)
		table.insert(mouths, P(lp.x0, zl))
		kerbBox(m, "Kerbside", "N", xW + 4, nsW - 4, zN - 0.8, zN)
		kerbBox(m, "Kerbside", "S", xW + 4, nsW - 4, zS, zS + 0.8)
		-- dashed line marking the kerbside strip
		for x = xW + 12, nsW - 12, 8 do flatLine(m, "StripLine", x, x + 4, zN + 6.8, zN + 7.2) end
		-- parked cars along the kerb, with a gap to pull into (x -378 .. -326)
		local colours = SW.carColours
		for i, x in { -420, -405, -385, -320, -255, -240 } do
			B.parkedCar(m, "KerbsideCar_" .. i, CFrame.lookAt(P(x, zN + 4), P(x + 1, zN + 4)), colours[(i % #colours) + 1])
		end
		DC.zone(zf, "Kerbside_Course", CFrame.new(-352, 3, zN + 6.4), V(36, 6, 3.6), { Course = "Kerbside", Role = "Kerbside" })
		B.entryLine(m, "Kerbside_Exit", P(nsW, zl), V(-1, 0, 0), 1.5, "giveway", 0, W)
		DC.arrow(m, "Arrow_In", P(xW + 12, zl + 3), V(1, 0, 0), 7)
		DC.courseBoard(m, 10, "KERBSIDE STOP", P(xW + 8, zS + 10), V(-1, 0, 0))
		zoneBox(zf, "Course_Kerbside_Area", xW, nsW, zN, zS, { Course = "Kerbside", Role = "Area" })
	end

	------------------------------------------------ 5  Vertical parking (aisle heading east, bays both sides)
	do
		local m = B.model("Course5_Vertical", f)
		local zA, AW, BD, BW = -1300, 24, 16, 10
		rect(m, "Aisle", nsE - 2, xE + 2, zA - AW / 2, zA + AW / 2)
		cut(P(nsE, zA), AW / 2 + 0.5); cut(P(xE, zA), AW / 2 + 0.5)
		table.insert(mouths, P(lp.x1, zA))
		local x0 = -100
		local n = 0
		for _, side in { -1, 1 } do -- -1 = north row, 1 = south row
			local zIn = zA + side * AW / 2
			local zOut = zIn + side * BD
			rect(m, "BayRow" .. side, x0, x0 + 12 * BW, math.min(zIn, zOut), math.max(zIn, zOut) + (side < 0 and 0.5 or 0) - (side > 0 and 0.5 or 0))
			for i = 0, 12 do
				local x = x0 + i * BW
				flatLine(m, "BayLine", x - 0.2, x + 0.2, math.min(zIn, zOut), math.max(zIn, zOut))
			end
			kerbBox(m, "Vertical", "Back" .. side, x0 - 0.4, x0 + 12 * BW + 0.4, math.min(zOut, zOut + side * 0.8), math.max(zOut, zOut + side * 0.8), 0.5)
			for i = 1, 12 do
				n += 1
				local bx = x0 + (i - 0.5) * BW
				DC.groundText(m, "BayNo" .. n, P(bx, zOut - side * 3), V(0, 0, side), "V" .. n, 4, 3)
				zoneBox(zf, "Bay_Vertical_" .. n, bx - BW / 2, bx + BW / 2, math.min(zIn, zOut), math.max(zIn, zOut), { Course = "Vertical", Role = "Bay", Bay = n, Side = side })
			end
		end
		DC.arrow(m, "Arrow_In", P(nsE + 12, zA + 6), V(1, 0, 0), 8)
		B.entryLine(m, "Vertical_Exit", P(xE, zA), V(-1, 0, 0), 1.5, "giveway", 6, 12)
		DC.courseBoard(m, 7, "VERTICAL PARKING", P(nsE + 12, zA - AW / 2 - 10), V(-1, 0, 0)) -- north side = outside of the right turn in
		zoneBox(zf, "Course_Vertical_Area", nsE, xE, zA - AW / 2 - BD, zA + AW / 2 + BD, { Course = "Vertical", Role = "Area" })
	end

	------------------------------------------------ 6  Directional change (garages north of the aisle, bays south)
	do
		local m = B.model("Course6_Directional", f)
		local zA, AW, GD, GW = -1190, 24, 18, 12
		rect(m, "Aisle", nsE - 2, xE + 2, zA - AW / 2, zA + AW / 2)
		cut(P(nsE, zA), AW / 2 + 0.5); cut(P(xE, zA), AW / 2 + 0.5)
		table.insert(mouths, P(lp.x1, zA))
		local zN = zA - AW / 2
		local zS = zA + AW / 2
		local wallC = Color3.fromRGB(225, 215, 190)
		for i, gx in { -90, -66, -42, -18, 6 } do
			rect(m, "GarageFloor" .. i, gx - GW / 2, gx + GW / 2, zN - GD, zN + 0.5)
			-- open lot (no walls or roof): painted side lines and a low kerb at the back
			flatLine(m, "LotLineW", gx - GW / 2 - 0.2, gx - GW / 2 + 0.2, zN - GD, zN)
			flatLine(m, "LotLineE", gx + GW / 2 - 0.2, gx + GW / 2 + 0.2, zN - GD, zN)
			kerbBox(m, "Garage", "Back" .. i, gx - GW / 2, gx + GW / 2, zN - GD - 0.8, zN - GD, 0.5)
			DC.groundText(m, "GarageNo" .. i, P(gx, zN - GD + 4), V(0, 0, -1), "G" .. i, 4, 3)
			-- matching bay on the south side
			rect(m, "Bay" .. i, gx - GW / 2, gx + GW / 2, zS - 0.5, zS + GD)
			flatLine(m, "BayLineW", gx - GW / 2 - 0.2, gx - GW / 2 + 0.2, zS, zS + GD)
			flatLine(m, "BayLineE", gx + GW / 2 - 0.2, gx + GW / 2 + 0.2, zS, zS + GD)
			flatLine(m, "BayLineBack", gx - GW / 2, gx + GW / 2, zS + GD - 0.2, zS + GD + 0.2)
			zoneBox(zf, "Garage_" .. i, gx - GW / 2, gx + GW / 2, zN - GD, zN, { Course = "Directional", Role = "Garage", Bay = i })
			DC.groundText(m, "BayNo" .. i, P(gx, zS + GD - 4), V(0, 0, 1), "B" .. i, 4, 3)
			zoneBox(zf, "Bay_Directional_" .. i, gx - GW / 2, gx + GW / 2, zS, zS + GD, { Course = "Directional", Role = "Bay", Bay = i })
		end
		DC.arrow(m, "Arrow_In", P(nsE + 12, zA + 6), V(1, 0, 0), 8)
		B.entryLine(m, "Directional_Exit", P(xE, zA), V(-1, 0, 0), 1.5, "giveway", 6, 12)
		DC.courseBoard(m, 8, "DIRECTIONAL CHANGE", P(nsE + 12, zA - AW / 2 - 10), V(-1, 0, 0))
		zoneBox(zf, "Course_Directional_Area", nsE, xE, zN - GD, zS + GD, { Course = "Directional", Role = "Area" })
	end

	------------------------------------------------ 7  Emergency brake (north side of the loop, heading west, left lane)
	do
		local m = B.model("Course7_EBrake", f)
		local zl = lp.z0 + 7 -- left (south) lane of the westbound north side
		local xs, xb, xe = 110, -10, -100
		DC.groundText(m, "EBrakeText", P(xs - 6, zl), V(-1, 0, 0), "E-BRAKE", 10, 3, Color3.fromRGB(255, 215, 0))
		flatLine(m, "EBrakeStart", xs - 0.4, xs + 0.4, zl - 6, zl + 6, Color3.fromRGB(255, 215, 0))
		for x = xb, xe, -10 do flatLine(m, "EBrakeZone", x - 1.5, x + 1.5, zl - 6.5, zl - 6, Color3.fromRGB(255, 215, 0)); flatLine(m, "EBrakeZone", x - 1.5, x + 1.5, zl + 6, zl + 6.5, Color3.fromRGB(255, 215, 0)) end
		DC.courseBoard(m, 11, "EMERGENCY BRAKE", P(xs + 6, lp.z0 + 14 + 7.5), V(1, 0, 0))
		zoneBox(zf, "Course_EBrake_Run", xb, xs, zl - 7, zl + 7, { Course = "EBrake", Role = "Run" })
		zoneBox(zf, "Course_EBrake_Stop", xe, xb, zl - 7, zl + 7, { Course = "EBrake", Role = "Stop" })
	end

	-- take away loop arrows that sit in a course mouth / crossing
	for _, p in { P(lp.x0, L.ew), P(L.ns, lp.z0), P(lp.x1, L.ew), P(L.ns, lp.z1), P(L.entranceX, lp.z1) } do table.insert(mouths, p) end
	local arrows = roadsF:FindFirstChild("LoopArrows")
	if arrows then
		for _, a in arrows:GetChildren() do
			local pos = a.Position
			for _, mp in mouths do
				if math.abs(pos.X - mp.X) < 24 and math.abs(pos.Z - mp.Z) < 24 then a:Destroy(); break end
			end
		end
	end
	for _, p in f:GetDescendants() do if p:IsA("BasePart") then p.CastShadow = p.Size.Y > 1.5 and not p:GetAttribute("RoadSurface") end end
	return f
end

---------------------------------------------------------------- STEP 4: office, visitor car park, test-car bays, bike area, truck yard
local function cone(parent, pos)
	local m = B.model("Cone", parent)
	B.part("Base", V(2.2, 0.3, 2.2), CFrame.new(pos.X, B.TOP + 0.15, pos.Z), Color3.fromRGB(30, 30, 30), SM, m)
	for i, s in { { 1.5, 0.9 }, { 1.1, 0.9 }, { 0.7, 0.9 } } do
		local c = (i == 2) and Color3.new(1, 1, 1) or Color3.fromRGB(255, 120, 20)
		B.part("Tier", V(0.9, s[1], s[1]), CFrame.new(pos.X, B.TOP + 0.3 + (i - 0.5) * 0.9, pos.Z) * CFrame.Angles(0, 0, math.rad(90)), c, SM, m, { shape = Enum.PartType.Cylinder })
	end
	for _, p in m:GetChildren() do p:SetAttribute("CourseKerb", "Cone") end
	return m
end
DC.cone = cone

local function ring(parent, name, c, r, w, color, segs)
	segs = segs or 36
	for i = 1, segs do
		local a0, a1 = (i - 1) / segs * 2 * math.pi, i / segs * 2 * math.pi
		local p0 = c + V(math.cos(a0) * r, 0, math.sin(a0) * r)
		local p1 = c + V(math.cos(a1) * r, 0, math.sin(a1) * r)
		local mid = (p0 + p1) / 2
		markPart(parent, name, V(w, 0.05, (p1 - p0).Magnitude + w * 0.5), CFrame.lookAt(V(mid.X, B.TOP + 0.03, mid.Z), V(p1.X, B.TOP + 0.03, p1.Z)), color)
	end
end

function DC.buildSite()
	local rf = DC.folder("Roads", "Site")
	local tf = DC.folder("Town", "Site")
	local zf = DC.get("Roads", "Zones")
	local roadsF = DC.get("Roads", "CircuitRoads")
	local function cut(p, half) SW.cutMouth(p, half, half, { roadsF }) end
	local rng = Random.new(77)
	local ex = L.entranceX

	------------------------------------------------ visitor car park (west of the entrance road)
	local cp = B.model("VisitorCarPark", rf)
	local zA = -1020
	rect(cp, "Aisle", -126, ex - 13, zA - 10, zA + 10, 0.19, C.CarPark)
	cut(P(ex - 14, zA), 10.5)
	local vn = 0
	for _, side in { -1, 1 } do
		local zIn = zA + side * 10
		local zOut = zIn + side * 16
		rect(cp, "Row" .. side, -126, -24, math.min(zIn, zOut), math.max(zIn, zOut), 0.19, C.CarPark)
		for i = 0, 10 do flatLine(cp, "BayLine", -124 + i * 10 - 0.2, -124 + i * 10 + 0.2, math.min(zIn, zOut), math.max(zIn, zOut)) end
		for i = 1, 10 do
			vn += 1
			local bx = -124 + (i - 0.5) * 10
			if rng:NextNumber() < 0.55 then
				local col = SW.carColours[rng:NextInteger(1, #SW.carColours)]
				local face = rng:NextNumber() < 0.7 and -side or side
				B.parkedCar(tf, "VisitorCar_" .. vn, CFrame.lookAt(P(bx, (zIn + zOut) / 2), P(bx, (zIn + zOut) / 2) + V(0, 0, face)), col)
			end
		end
	end
	B.entryLine(cp, "CarPark_Exit", P(ex - 14, zA), V(-1, 0, 0), 1.5, "giveway", 5, 10)
	B.board(tf, "Sign_VisitorParking", P(-30, zA + 10 + 16 + 4), V(0, 0, 1), "VISITOR PARKING", 12, 2.4, Color3.fromRGB(30, 60, 160), Color3.new(1, 1, 1), 3)

	------------------------------------------------ zebra crossing + footpaths between the car park and the office
	local zz = -1052
	local ent = roadsF:FindFirstChild("EntranceRoad")
	local entCF = CFrame.lookAt(V(ex, B.TOP, -997), V(ex, B.TOP, -1106))
	B.zebra(rf, "Zebra_Office", entCF, zz + 997, 28)
	for _, p in rf.Zebra_Office:GetDescendants() do if p:IsA("BasePart") and (p.Name == "Globe" or p.Name:match("Globe")) then game:GetService("CollectionService"):AddTag(p, "BeaconGlobe") end end
	zoneBox(zf, "Zebra_Office", ex - 14, ex + 14, zz - 4, zz + 4, { Course = "Zebra", Role = "Crossing" })
	local walk = function(name, x0, x1, z0, z1) local p = rect(rf, name, x0, x1, z0, z1, B.WALK_TOP, C.Walk, Enum.Material.Concrete); p:SetAttribute("RoadSurface", nil); p.Name = "Pavement_" .. name; return p end
	walk("CarParkPath", -126, ex - 14, zz - 4, zz + 4)
	walk("Plaza", ex + 14, 42, -1066, -984)
	B.speedSign(tf, "Speed15_Office", P(ex - 17, -1080), V(0, 0, 1), 15)

	------------------------------------------------ office building (front faces the plaza / entrance road)
	local om = B.model("Office", tf)
	local ox0, ox1, oz0, oz1, oh = 42, 92, -1062, -988, 18
	local cream, trim = Color3.fromRGB(236, 228, 210), Color3.fromRGB(40, 110, 70)
	B.part("Body", V(ox1 - ox0, oh, oz1 - oz0), CFrame.new((ox0 + ox1) / 2, oh / 2, (oz0 + oz1) / 2), cream, Enum.Material.Concrete, om)
	B.part("RoofTrim", V(ox1 - ox0 + 1, 1.2, oz1 - oz0 + 1), CFrame.new((ox0 + ox1) / 2, oh + 0.6, (oz0 + oz1) / 2), trim, SM, om)
	for i = 0, 5 do
		local z = oz0 + 8 + i * 11.6
		for _, y in { 5, 13 } do B.part("Window", V(0.3, 4, 7), CFrame.new(ox0 - 0.1, y, z), Color3.fromRGB(110, 160, 200), Enum.Material.Glass, om, { transparency = 0.15 }) end
	end
	local doorZ = -1025
	B.part("Doors", V(0.3, 8, 12), CFrame.new(ox0 - 0.15, B.WALK_TOP + 4, doorZ), Color3.fromRGB(150, 200, 230), Enum.Material.Glass, om, { transparency = 0.25 })
	-- canopy over the reception counter
	B.part("Canopy", V(16, 0.8, 34), CFrame.new(ox0 - 8, 10.5, doorZ), trim, SM, om)
	for _, z in { doorZ - 16, doorZ + 16 } do B.part("CanopyPost", V(0.8, 10, 0.8), CFrame.new(ox0 - 15.5, 5.5, z), C.Pole, Enum.Material.Metal, om) end
	local sign = B.part("SignBoard", V(0.4, 4, 40), CFrame.new(ox0 - 0.4, oh - 3, doorZ), Color3.fromRGB(245, 245, 240), SM, om)
	do
		local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Left; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 40; g.Parent = sign
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextScaled = true; t.Font = Enum.Font.GothamBold
		t.Text = "DRIVING CENTRE"; t.TextColor3 = trim; t.Parent = g
	end
	-- reception counter (the test system adds the receptionist and the prompt)
	local desk = B.part("ReceptionDesk", V(3, 3.6, 12), CFrame.new(ox0 - 6, B.WALK_TOP + 1.8, doorZ), Color3.fromRGB(120, 85, 55), Enum.Material.Wood, om)
	B.part("DeskTop", V(3.6, 0.3, 12.6), CFrame.new(ox0 - 6, B.WALK_TOP + 3.75, doorZ), Color3.fromRGB(235, 235, 235), SM, om)
	local spot = B.part("ReceptionistSpot", V(2, 1, 2), CFrame.new(ox0 - 3, B.WALK_TOP + 0.5, doorZ), Color3.new(1, 0, 1), SM, om, { ghost = true, transparency = 1 })
	spot.CanQuery = false
	B.board(tf, "Sign_Reception", P(ox0 - 13, doorZ - 20), V(-1, 0, 0), "RECEPTION - BOOK A TEST", 12, 2, trim, Color3.new(1, 1, 1), 2)

	------------------------------------------------ test-car bays (east of the entrance road, near the loop)
	local tb = B.model("TestCarBays", rf)
	local zT = -930
	rect(tb, "Aisle", ex + 13, 146, zT - 10, zT + 10, 0.19, C.CarPark)
	cut(P(ex + 14, zT), 10.5)
	local tn = 0
	for _, side in { -1, 1 } do
		local zIn = zT + side * 10
		local zOut = zIn + side * 16
		rect(tb, "Row" .. side, 26, 146, math.min(zIn, zOut), math.max(zIn, zOut), 0.19, C.CarPark)
		for i = 0, 10 do flatLine(tb, "BayLine", 26 + i * 12 - 0.2, 26 + i * 12 + 0.2, math.min(zIn, zOut), math.max(zIn, zOut), side < 0 and C.Yellow or C.White) end
		for i = 1, 10 do
			tn += 1
			local bx = 26 + (i - 0.5) * 12
			DC.groundText(tb, "BayNo", P(bx, zOut - side * 2.5), V(0, 0, side), (side < 0 and ("TEST " .. tn) or "PRACTICE"), side < 0 and 8 or 4, 2.5, side < 0 and C.Yellow or nil)
			local z = DC.zone(zf, "TestBay_" .. tn, CFrame.lookAt(V(bx, 3, (zIn + zOut) / 2), V(bx, 3, (zIn + zOut) / 2) + V(0, 0, -side)), V(12, 6, 16), { Role = side < 0 and "TestBay" or "PracticeBay", Bay = tn })
		end
	end
	B.entryLine(tb, "TestBays_Exit", P(ex + 14, zT), V(1, 0, 0), 1.5, "giveway", 5, 10)
	B.board(tf, "Sign_TestCars", P(150, zT - 10 - 16 - 5), V(-1, 0, 0), "TEST CARS", 10, 2.4, Color3.fromRGB(200, 150, 20), Color3.new(0, 0, 0), 3)

	------------------------------------------------ trees and lamp posts around the site
	local trees = B.model("Trees", tf)
	local spots = {
		{ -116, -950 }, { -100, -950 }, { -70, -950 }, { -40, -950 }, { -116, -1095 }, { -95, -1095 }, { -60, -1095 }, { -30, -1095 },
		{ 110, -1060 }, { 130, -1030 }, { 110, -1000 }, { 135, -990 }, { 140, -1090 }, { 100, -1095 },
		{ -440, -1145 }, { -180, -1150 }, { -440, -1335 }, { -175, -1335 }, { -300, -1340 }, { -230, -1255 }, { -380, -1255 },
		{ -440, -1080 }, { -300, -952 }, { -180, -900 }, { -200, -1020 }, { -320, -1020 }, { -420, -950 },
		{ 60, -1340 }, { 140, -1340 }, { 140, -1250 }, { 40, -1250 }, { -110, -1150 }, { 140, -1150 }, { -120, -1250 },
	}
	for i, s in spots do B.tree(trees, "Tree_" .. i, V(s[1], 0, s[2]), rng:NextNumber(0.8, 1.15), rng) end
	return rf, tf
end

function DC.buildBikeArea()
	local rf = DC.folder("Roads", "BikeArea")
	local tf = DC.folder("Town", "BikeArea")
	local x0, x1, z0, z1 = 200, 480, -1380, -860
	rect(rf, "Pad", x0 - 2, x1, z0, z1, 0.19, C.CarPark)
	for _, e in { { x0, x1, z0, z0 + 0.5 }, { x0, x1, z1 - 0.5, z1 }, { x1 - 0.5, x1, z0, z1 } } do flatLine(rf, "PadEdge", e[1], e[2], e[3], e[4]) end
	flatLine(rf, "PadEdgeW", x0, x0 + 0.5, z0, -1135); flatLine(rf, "PadEdgeW", x0, x0 + 0.5, -1105, z1)
	DC.groundText(rf, "Title", P(250, -1120), V(1, 0, 0), "MOTORCYCLE AREA", 30, 5)
	B.board(tf, "Sign_BikeArea", P(204, -1100), V(-1, 0, 0), "MOTORCYCLE AREA - COMING SOON", 16, 2.4, Color3.fromRGB(120, 40, 140), Color3.new(1, 1, 1), 3)
	-- figure 8
	for _, c in { P(300, -1320), P(300, -1280) } do
		ring(rf, "Fig8Outer", c, 20, 0.5)
		B.part("Fig8Island", V(1.2, 12, 12), CFrame.new(c.X, B.TOP + 0.3, c.Z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(200, 40, 40), Enum.Material.Concrete, tf, { shape = Enum.PartType.Cylinder })
	end
	DC.groundText(rf, "Fig8Text", P(300, -1350), V(0, 0, -1), "FIGURE 8", 14, 3)
	-- plank
	local plank = B.part("Plank", V(1.4, 0.5, 34), CFrame.new(400, B.TOP + 0.25, -1320), Color3.fromRGB(240, 200, 40), SM, tf)
	plank:SetAttribute("CourseKerb", "Plank")
	DC.groundText(rf, "PlankText", P(400, -1345), V(0, 0, -1), "PLANK", 10, 3)
	-- pylon slalom
	for i = 0, 9 do cone(tf, P(380 + ((i % 2 == 0) and -2 or 2), -1250 + i * 11)) end
	DC.groundText(rf, "SlalomText", P(380, -1265), V(0, 0, -1), "SLALOM", 10, 3)
	-- narrow crank
	local kp = { P(232, -1000), P(262, -1000), P(262, -960), P(302, -960), P(302, -1000), P(340, -1000) }
	DC.kerbLine(tf, "BikeCrank", kp, 3.6, { h = 0.4, w = 0.6 })
	DC.kerbLine(tf, "BikeCrank", kp, -3.6, { h = 0.4, w = 0.6 })
	DC.groundText(rf, "CrankText", P(285, -1020), V(1, 0, 0), "CRANK", 10, 3)
	-- emergency brake lane
	flatLine(rf, "EBLaneW", 452, 452.4, -1370, -880); flatLine(rf, "EBLaneE", 466, 466.4, -1370, -880)
	for z = -1000, -940, 10 do flatLine(rf, "EBZone", 453, 466, z - 0.4, z + 0.4, C.Yellow) end
	DC.groundText(rf, "EBText", P(459, -1340), V(0, 0, 1), "E-BRAKE", 10, 3, C.Yellow)
	-- shelter with a few bikes
	local sh = B.model("BikeShelter", tf)
	B.part("Roof", V(14, 0.5, 30), CFrame.new(222, 8, -930), Color3.fromRGB(120, 40, 140), SM, sh)
	for _, z in { -944, -916 } do for _, x in { 216, 228 } do B.part("Post", V(0.6, 8, 0.6), CFrame.new(x, 4, z), C.Pole, Enum.Material.Metal, sh) end end
	for i = 0, 4 do B.parkedBike(tf, "Bike_" .. i, CFrame.lookAt(P(222, -942 + i * 6), P(221, -942 + i * 6)), SW.carColours[i + 1]) end
	return rf, tf
end

function DC.buildTruckYard()
	local rf = DC.folder("Roads", "TruckYard")
	local tf = DC.folder("Town", "TruckYard")
	local x0, x1, z0, z1 = -480, 180, -1760, -1400
	rect(rf, "Pad", x0, x1, z0, z1 + 1, 0.19, C.CarPark)
	for _, e in { { x0, x1, z0, z0 + 0.5 }, { x0, x0 + 0.5, z0, z1 }, { x1 - 0.5, x1, z0, z1 }, { x0, -164, z1 - 0.5, z1 }, { -136, x1, z1 - 0.5, z1 } } do flatLine(rf, "PadEdge", e[1], e[2], e[3], e[4]) end
	DC.groundText(rf, "Title", P(-150, -1440), V(0, 0, -1), "TRUCK YARD", 30, 6)
	B.board(tf, "Sign_TruckYard", P(-122, -1404), V(0, 0, 1), "TRUCK YARD - COMING SOON", 14, 2.4, Color3.fromRGB(200, 120, 20), Color3.new(0, 0, 0), 3)
	-- wide S-course (heading west)
	do
		local W, A, lam, zc = 24, 22, 140, -1520
		local pts = {}
		for t = 0, 300, 4 do
			local z = zc
			z = zc + DC.sShape(t - 10, 2 * lam, lam, A)
			table.insert(pts, P(-170 - t, z))
		end
		DC.kerbLine(tf, "TruckS", pts, W / 2 + 0.4)
		DC.kerbLine(tf, "TruckS", pts, -(W / 2 + 0.4))
		DC.groundText(rf, "STText", P(-160, zc), V(-1, 0, 0), "S", 6, 6)
	end
	-- wide crank (heading east)
	do
		local W = 26
		local pts = { P(-470, -1630), P(-400, -1630), P(-400, -1700), P(-310, -1700), P(-310, -1630), P(-170, -1630) }
		DC.kerbLine(tf, "TruckCrank", pts, W / 2 + 0.4)
		DC.kerbLine(tf, "TruckCrank", pts, -(W / 2 + 0.4))
	end
	-- truck bays 18 x 65 along the north edge
	for i = 0, 10 do flatLine(rf, "TruckBayLine", -100 + i * 18 - 0.25, -100 + i * 18 + 0.25, z0 + 4, z0 + 69) end
	flatLine(rf, "TruckBayFront", -100, 80, z0 + 68.75, z0 + 69.25)
	for i = 1, 10 do DC.groundText(rf, "TruckBayNo", P(-100 + (i - 0.5) * 18, z0 + 62), V(0, 0, 1), tostring(60 + i), 5, 4) end
	-- loading dock building on the east side
	local dock = B.model("LoadingDock", tf)
	B.part("Warehouse", V(50, 22, 140), CFrame.new(150, 11, -1560), Color3.fromRGB(170, 175, 180), Enum.Material.Metal, dock)
	B.part("DockPlatform", V(6, 4, 140), CFrame.new(122, 2, -1560), C.Concrete, Enum.Material.Concrete, dock)
	for i = 0, 5 do
		local z = -1615 + i * 22
		B.part("DockDoor", V(0.3, 12, 14), CFrame.new(124.9, 10, z), Color3.fromRGB(80, 90, 100), Enum.Material.Metal, dock)
		flatLine(rf, "DockBayLine", 60, 119, z - 11.25, z - 10.75, C.Yellow)
		B.part("DockBumper", V(0.8, 1.2, 3), CFrame.new(118.6, 1.2, z - 5), Color3.fromRGB(25, 25, 25), SM, dock)
		B.part("DockBumper", V(0.8, 1.2, 3), CFrame.new(118.6, 1.2, z + 5), Color3.fromRGB(25, 25, 25), SM, dock)
	end
	local sign = B.part("SignBoard", V(0.4, 4, 40), CFrame.new(124.8, 19, -1560), Color3.fromRGB(245, 245, 240), SM, dock)
	do
		local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Left; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 40; g.Parent = sign
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextScaled = true; t.Font = Enum.Font.GothamBold
		t.Text = "LOADING DOCK"; t.TextColor3 = Color3.fromRGB(200, 120, 20); t.Parent = g
	end
	-- a few trees outside the yard fence line
	local rng = Random.new(91)
	for i = 0, 10 do B.tree(tf, "Tree_" .. i, V(-470 + i * 64, 0, -1785), rng:NextNumber(0.9, 1.2), rng) end
	return rf, tf
end

-- rebuild everything (courses must come before the site: the site adds its zones to the Zones folder)
function DC.buildAll()
	DC.buildRoads(); task.wait()
	DC.buildCourses(); task.wait()
	DC.buildSite(); task.wait()
	DC.buildBikeArea(); task.wait()
	DC.buildTruckYard()
end

return DC
