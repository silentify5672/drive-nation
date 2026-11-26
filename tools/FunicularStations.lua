-- FunicularStations (round 46, creator 23:45): the two funicular stations squared to their buildings.
-- The track runs at an angle (about 17.5 degrees off the z axis), but each station's platform and canopy now line up
-- with the building beside it. The platform sits exactly at the car's floor height. It has a cut-out where the car
-- stands and travels, and strips along both sides of the car's path follow the car's own angle, so there is no gap.
-- The terrain is cut away along the whole track (FS.trench), so the car never runs through the hillside.
-- All positions are LOCAL to the building's plot frame (axes = world axes).
local FS = {}
local V = Vector3.new
local M = Enum.Material
local PAVE = Color3.fromRGB(222, 214, 198)
local WHITE = Color3.fromRGB(248, 248, 244)
local BRONZE = Color3.fromRGB(120, 92, 58)
local NAVY = Color3.fromRGB(28, 40, 66)
local GOLD = Color3.fromRGB(200, 164, 90)
local CAR_HALF_L, CAR_HALF_W = 6.2, 4.5 -- (floor 12 x 8, roof 12.6 x 8.6, plus a little)

-- how far a point can move along `dir` before it leaves the rectangle R = {x0, x1, z0, z1}
local function exitT(p, dir, R)
	local t = math.huge
	if dir.X > 1e-6 then t = math.min(t, (R[2] - p.X) / dir.X) elseif dir.X < -1e-6 then t = math.min(t, (R[1] - p.X) / dir.X) end
	if dir.Z > 1e-6 then t = math.min(t, (R[4] - p.Z) / dir.Z) elseif dir.Z < -1e-6 then t = math.min(t, (R[3] - p.Z) / dir.Z) end
	return math.max(t, 0)
end

-- C = centre of the car's floor top when it stands in this station; away = level unit vector the car leaves along;
-- R = the platform rectangle; extra = more rectangles at the same height (no hole)
function FS.platform(L, parent, C, away, R, o)
	o = o or {}
	local HK, PB = L.HK, L.PB
	local col, mat = o.color or PAVE, o.mat or M.Limestone
	local y = C.Y
	away = V(away.X, 0, away.Z).Unit
	local r = V(-away.Z, 0, away.X)
	local m = HK.model(parent, o.name or "FunicularPlatform")
	local c2 = V(C.X, 0, C.Z)
	local tEnd = exitT(c2, away, R)
	-- the cut-out: a box round the car at rest and along its path to the platform's edge
	local hx0, hx1, hz0, hz1 = math.huge, -math.huge, math.huge, -math.huge
	for _, t in ipairs({ 0, tEnd }) do
		for _, a in ipairs({ -CAR_HALF_L, CAR_HALF_L }) do
			for _, b in ipairs({ -CAR_HALF_W, CAR_HALF_W }) do
				local p = c2 + away * (t + a) + r * b
				hx0 = math.min(hx0, p.X); hx1 = math.max(hx1, p.X); hz0 = math.min(hz0, p.Z); hz1 = math.max(hz1, p.Z)
			end
		end
	end
	hx0, hx1 = math.max(hx0, R[1]), math.min(hx1, R[2])
	hz0, hz1 = math.max(hz0, R[3]), math.min(hz1, R[4])
	for _, b in ipairs(PB.rectMinus(R[1], R[2], R[3], R[4], { { hx0, hx1, hz0, hz1 } })) do
		HK.box(m, "Platform", b[1], -0.3, b[3], b[2], y, b[4], col, mat)
	end
	for _, e in ipairs(o.extra or {}) do HK.box(m, "Platform", e[1], -0.3, e[3], e[2], y, e[4], col, mat) end
	-- strips that follow the car's angle (0.06 lower than the platform, so where they overlap it they stay hidden)
	local yTop = y - 0.06
	local h = yTop + 0.3
	local W = 7
	for _, s in ipairs({ -1, 1 }) do
		local lat = s * (CAR_HALF_W - 0.25 + W / 2)
		local base = c2 + r * lat
		local s0 = -CAR_HALF_L - 3.2
		local s1 = math.max(exitT(base, away, R), 0)
		local mid = base + away * ((s0 + s1) / 2)
		local cf = CFrame.lookAt(V(mid.X, yTop - h / 2, mid.Z), V(mid.X, yTop - h / 2, mid.Z) + away)
		HK.P(m, "PlatformEdge", V(W, h, s1 - s0), cf, col, mat)
	end
	-- the sill at the station end of the car (closes the corners between the car's end and the cut-out)
	local se = c2 - away * (CAR_HALF_L - 0.1 + 1.6)
	local cf = CFrame.lookAt(V(se.X, yTop - h / 2, se.Z), V(se.X, yTop - h / 2, se.Z) + away)
	HK.P(m, "PlatformSill", V(2 * CAR_HALF_W + 2 * W - 0.5, h, 3.2), cf, col, mat)
	-- a yellow safety line along the platform edge at the car's station end
	local ln = c2 - away * (CAR_HALF_L - 0.1 + 0.25)
	HK.P(m, "SafetyLine", V(2 * CAR_HALF_W + 0.4, 0.04, 0.35), CFrame.lookAt(V(ln.X, yTop + 0.02, ln.Z), V(ln.X, yTop + 0.02, ln.Z) + away),
		Color3.fromRGB(230, 190, 60), M.SmoothPlastic, { nc = true })
	return m
end

-- an open canopy squared to the building (posts outside the car's path), sign on the side people come from
function FS.canopy(L, parent, C, o)
	o = o or {}
	local HK, HL = L.HK, L.HL
	local m = HK.model(parent, o.name or "Station")
	local y = C.Y - 0.06
	local hx, hz = o.hx or 8.5, o.hz or 9
	for _, q in ipairs({ { -hx, -hz }, { hx, -hz }, { -hx, hz }, { hx, hz } }) do
		HL.vcyl(m, "StationPost", 10, 0.6, CFrame.new(C.X + q[1], y, C.Z + q[2]), BRONZE, M.Metal)
	end
	local top = y + 10
	HK.box(m, "StationRoof", C.X - hx - 1.2, top + 0.3, C.Z - hz - 1.2, C.X + hx + 1.2, top + 0.9, C.Z + hz + 1.2, WHITE, M.SmoothPlastic)
	HK.box(m, "StationFascia", C.X - hx - 1.4, top, C.Z - hz - 1.4, C.X + hx + 1.4, top + 0.3, C.Z + hz + 1.4, BRONZE, M.Metal)
	HK.box(m, "StationLight", C.X - 0.6, top - 0.12, C.Z - 0.6, C.X + 0.6, top, C.Z + 0.6, Color3.fromRGB(255, 236, 200), M.Neon, { nc = true })
	if o.sign then
		local zs = o.signSide or -1
		local z = C.Z + zs * (hz + 1.5)
		local sg = HK.box(m, "StationSign", C.X - 5, top - 1.4, z - 0.1, C.X + 5, top - 0.1, z + 0.1, NAVY, M.SmoothPlastic, { nc = true })
		local g = Instance.new("SurfaceGui"); g.Face = zs < 0 and Enum.NormalId.Front or Enum.NormalId.Back
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 40; g.Parent = sg
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1
		t.TextColor3 = GOLD; t.Font = Enum.Font.Garamond; t.TextScaled = true; t.Text = o.sign; t.Parent = g
	end
	return m
end

-- cut the terrain out of the car's way along the whole track (world points A, B = car floor-top centres at the ends)
-- (terrain is drawn about 2 studs above its voxels, so the cut goes 5.6 under the car floor: the drawn ground then
-- stays under the track beam; FS.bed fills any new gap under the beam with a concrete bed)
function FS.trench(A, B, width, depth)
	depth = depth or 5.6
	local T = workspace.Terrain
	local d = B - A
	local mid = (A + B) / 2
	local cf = CFrame.lookAt(mid, B) * CFrame.new(0, (9 - depth) / 2, 0)
	T:FillBlock(cf, V(width or 10, 9 + depth, d.Magnitude + 16), M.Air)
end
-- a concrete bed under the track beam wherever it no longer reaches the ground (parent = the track model, world A, B)
function FS.bed(parent, A, B, step)
	step = step or 2
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { workspace.Terrain }
	local L = (B - A).Magnitude
	local n = math.floor(L / step)
	local made = 0
	for i = 0, n - 1 do
		local p, q = A:Lerp(B, i / n), A:Lerp(B, (i + 1) / n)
		local c = (p + q) / 2
		local beamBottom = c.Y - 3.4
		local h = workspace:Raycast(V(c.X, c.Y - 3.45, c.Z), V(0, -30, 0), rp)
		local gy = h and h.Position.Y or (beamBottom - 30)
		local gap = beamBottom - gy
		if gap > 0.1 and gap < 6 then
			local hgt = gap + 1.2
			local cf = CFrame.lookAt(V(c.X, beamBottom - hgt / 2, c.Z), V(q.X, beamBottom - hgt / 2 + (q.Y - p.Y), q.Z))
			local part = Instance.new("Part")
			part.Name = "TrackBed"; part.Anchored = true; part.Size = V(6.4, hgt, (q - p).Magnitude + 0.1); part.CFrame = cf
			part.Color = Color3.fromRGB(196, 192, 184); part.Material = M.Concrete
			part.TopSurface = Enum.SurfaceType.Smooth; part.BottomSurface = Enum.SurfaceType.Smooth
			part.Parent = parent
			made += 1
		end
	end
	return made
end

return FS
