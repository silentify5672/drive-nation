-- Rustvale stunt jumps, part 2 (26 Nov, creator: "add in the rest of the stunt jobs... make sure that the jumps
-- dont land awkwardly"). Builds into workspace.Rustvale.Stunts:
--   GapJump    over Back Lane where it runs through a cutting (kicker on one bank, land on the other)
--   Rooftop    a flat-roof garage block: ramp up, drive across the roof, kicker off the end onto a long landing slope
--   DeadEnd_*  kickers at the ends of Hill Lane (lands down the hillside) and Cinder Lane (onto a landing mound)
-- Landing slopes are terrain, only ever raised. S.build(RV) rebuilds everything here.
local S = {}
local V, CF = Vector3.new, CFrame.new
local M = Enum.Material
local rgb = Color3.fromRGB
local T = workspace.Terrain

local RUST, RUST2, STEEL = rgb(120, 80, 54), rgb(96, 70, 52), rgb(112, 108, 102)

local function part(parent, name, size, cf, color, mat, solid)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = mat
	p.Anchored = true; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if solid then p.CanTouch = false else p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false end
	p.Parent = parent
	return p
end
S.part = part

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
local function groundY(x, z)
	rp.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("Baseplate") }
	local h = workspace:Raycast(V(x, 400, z), V(0, -500, 0), rp)
	return h and h.Position.Y or 0
end
S.groundY = groundY

function S.signText(p, text, color, face)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 26
	gui.LightInfluence = 1
	gui.MaxDistance = 400
	gui.Parent = p
	local tl = Instance.new("TextLabel")
	tl.BackgroundTransparency = 1
	tl.Size = UDim2.fromScale(1, 1)
	tl.Text = text
	tl.Font = Enum.Font.GothamBlack
	tl.TextScaled = true
	tl.TextColor3 = color or rgb(240, 220, 180)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.05, 0); pad.PaddingRight = UDim.new(0.05, 0)
	pad.PaddingTop = UDim.new(0.1, 0); pad.PaddingBottom = UDim.new(0.1, 0)
	pad.Parent = tl
	tl.Parent = gui
end

-- a frame: origin on the ground, look = the jump direction
local function at(base, u, v, h) return (base * CF(v, h, -u)).Position end
S.at = at

-- slab whose TOP runs (u0,h0) -> (u1,h1) along the frame, centred on v
local function slab(parent, name, base, u0, h0, u1, h1, v, w, color, mat, t)
	t = t or 1.4
	local a, b = at(base, u0, v, h0), at(base, u1, v, h1)
	local cf = CFrame.lookAt((a + b) / 2, b) * CF(0, -t / 2, 0)
	return part(parent, name, V(w, t, (b - a).Magnitude + 0.05), cf, color, mat, true)
end
S.slab = slab

-- a curved steel kicker. profile = { {u, h}, ... } (h above the frame's ground), lip at the last point.
-- The first point is at ground height so there is no edge to hit.
function S.kicker(parent, base, w, profile, opt)
	opt = opt or {}
	local m = Instance.new("Model")
	m.Name = opt.name or "Kicker"
	for i = 1, #profile - 1 do
		local a, b = profile[i], profile[i + 1]
		local s = slab(m, "Ramp", base, a[1], a[2], b[1], b[2], 0, w, opt.color or RUST, M.CorrodedMetal)
		s:SetAttribute("StuntRamp", true)
		s:SetAttribute("NoRampAssist", true)
	end
	local u0, u1 = profile[1][1], profile[#profile][1]
	local hmax = profile[#profile][2]
	-- solid body under it (top kept under the riding surface), side plates, lip stripes
	for i = 1, #profile - 1 do
		local a, b = profile[i], profile[i + 1]
		local h = math.min(a[2], b[2]) - 0.6
		if h > 0.4 then
			local c = at(base, (a[1] + b[1]) / 2, 0, (h - 3) / 2)
			part(m, "Body", V(w - 0.4, h + 3, b[1] - a[1] + 0.3), base.Rotation + c, RUST2, M.CorrodedMetal, true)
		end
		-- side skirts follow the slope just under the riding surface (test 26 Nov: box-shaped ones stood up to
		-- 0.9 above the start of the ramp and tripped a fast car that wasn't dead centre)
		for _, sd in ipairs({ -1, 1 }) do
			local sk = slab(m, "Side", base, a[1], a[2] - 0.15, b[1], b[2] - 0.15, sd * (w / 2 + 0.2), 0.4, RUST2, M.CorrodedMetal, 2.6)
			sk.CanCollide = false
		end
	end
	for x = -w / 2 + 1, w / 2 - 1, 2 do
		local p = at(base, u1 - 0.4, x, hmax + 0.05)
		part(m, "Stripe", V(1, 0.1, 0.8), base.Rotation + p, (math.floor((x + w) / 2) % 2 == 0) and rgb(230, 190, 40) or rgb(30, 30, 30), M.SmoothPlastic)
	end
	-- yellow chevrons painted up the ramp
	for k = 1, 2 do
		local uu = u0 + (u1 - u0) * (k / 3)
		local hh
		for i = 1, #profile - 1 do
			local a, b = profile[i], profile[i + 1]
			if uu >= a[1] and uu <= b[1] then hh = a[2] + (b[2] - a[2]) * (uu - a[1]) / (b[1] - a[1]) end
		end
		for _, sd in ipairs({ -1, 1 }) do
			local p = at(base, uu, sd * 2.2, (hh or 0) + 0.06)
			part(m, "Chevron", V(0.7, 0.08, 4), base.Rotation * CFrame.Angles(0, sd * math.rad(40), 0) + p, rgb(230, 190, 40), M.SmoothPlastic)
		end
	end
	m.Parent = parent
	-- (test drive 26 Nov: the ground under a kicker on a bank top poked through its first slabs; a car hit it)
	S.carveUnder(base, profile, w + 2)
	return m, at(base, u1, 0, hmax)
end

-- push any terrain under a ramp down below its riding surface (never raises anything)
function S.carveUnder(base, profile, w)
	local u0, u1 = profile[1][1] - 2, profile[#profile][1] + 1
	local pts = {}
	for _, c in ipairs({ { u0, -w / 2 }, { u1, -w / 2 }, { u0, w / 2 }, { u1, w / 2 } }) do pts[#pts + 1] = at(base, c[1], c[2], 0) end
	local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
	for _, p in ipairs(pts) do x0 = math.min(x0, p.X); x1 = math.max(x1, p.X); z0 = math.min(z0, p.Z); z1 = math.max(z1, p.Z) end
	local y0 = base.Position.Y
	local reg = Region3.new(V(x0 - 4, y0 - 12, z0 - 4), V(x1 + 4, y0 + 24, z1 + 4)):ExpandToGrid(4)
	local mats, occ = T:ReadVoxels(reg, 4)
	local rx = reg.CFrame.Position.X - reg.Size.X / 2
	local ry = reg.CFrame.Position.Y - reg.Size.Y / 2
	local rz = reg.CFrame.Position.Z - reg.Size.Z / 2
	local inv = base:Inverse()
	local function topAt(u)
		if u <= profile[1][1] then return profile[1][2] end
		for i = 1, #profile - 1 do
			local a, b = profile[i], profile[i + 1]
			if u <= b[1] then return a[2] + (b[2] - a[2]) * (u - a[1]) / (b[1] - a[1]) end
		end
		return profile[#profile][2]
	end
	for i = 1, mats.Size.X do
		for k = 1, mats.Size.Z do
			local l = inv * V(rx + (i - 0.5) * 4, y0, rz + (k - 0.5) * 4)
			local u, v = -l.Z, l.X
			if u >= u0 - 2 and u <= u1 and math.abs(v) <= w / 2 + 2 then
				-- the drawn surface ~1.3 above the fill: keep the fill 2 under the ramp top
				local cap = y0 + math.max(0, topAt(u)) - 2.2
				for j = 1, mats.Size.Y do
					local mx = math.clamp((cap - (ry + (j - 1) * 4)) / 4, 0, 1)
					if occ[i][j][k] > mx then
						occ[i][j][k] = mx
						if mx <= 0 then mats[i][j][k] = M.Air end
					end
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
end

-- raise the terrain into a landing slope along the frame: height(u) from the frame ground, only raised
function S.landing(base, u0, u1, hFn, half, taper)
	taper = taper or 24
	local pts = {}
	for _, c in ipairs({ { u0, -half - taper }, { u1, -half - taper }, { u0, half + taper }, { u1, half + taper } }) do pts[#pts + 1] = at(base, c[1], c[2], 0) end
	local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
	for _, p in ipairs(pts) do x0 = math.min(x0, p.X); x1 = math.max(x1, p.X); z0 = math.min(z0, p.Z); z1 = math.max(z1, p.Z) end
	local y0 = base.Position.Y
	local reg = Region3.new(V(x0, y0 - 8, z0), V(x1, y0 + 60, z1)):ExpandToGrid(4)
	local mats, occ = T:ReadVoxels(reg, 4)
	local rx = reg.CFrame.Position.X - reg.Size.X / 2
	local ry = reg.CFrame.Position.Y - reg.Size.Y / 2
	local rz = reg.CFrame.Position.Z - reg.Size.Z / 2
	local inv = base:Inverse()
	local n = 0
	for i = 1, mats.Size.X do
		for k = 1, mats.Size.Z do
			local wp = V(rx + (i - 0.5) * 4, y0, rz + (k - 0.5) * 4)
			local l = inv * wp
			local u, v = -l.Z, l.X
			if u >= u0 and u <= u1 then
				local s = 0
				for j = 1, mats.Size.Y do if mats[i][j][k] ~= M.Air and mats[i][j][k] ~= M.Water then s += occ[i][j][k] end end
				local cur = ry + s * 4
				local want = y0 + hFn(u) - 1.3 -- (the drawn surface sits ~1.3 above the filled height: mega ramp landing check)
				local off = math.abs(v)
				local tgt = want
				if off > half then
					local t = math.clamp((off - half) / taper, 0, 1)
					t = t * t * (3 - 2 * t)
					tgt = want + (cur - want) * t
				end
				if tgt > cur + 0.2 then
					for j = 1, mats.Size.Y do
						local o = math.clamp((tgt - (ry + (j - 1) * 4)) / 4, 0, 1)
						if o > occ[i][j][k] then
							occ[i][j][k] = o
							mats[i][j][k] = (tgt - (ry + (j - 1) * 4) < 8) and M.Grass or M.Ground
						end
					end
					n += 1
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
	return n
end

-- a warning / name sign on two posts
function S.sign(parent, base, u, v, text, color)
	local y = groundY(at(base, u, v, 0).X, at(base, u, v, 0).Z)
	local f = CFrame.lookAt(V(0, 0, 0), -base.LookVector) -- faces back towards the drivers coming
	local c = at(base, u, v, 0)
	for _, x in ipairs({ -4, 4 }) do
		local pp = (CF(c.X, y, c.Z) * f.Rotation) * CF(x, 3.6, 0)
		part(parent, "SignPost", V(0.5, 7.2, 0.5), pp, rgb(96, 86, 74), M.Wood, true)
	end
	local b = part(parent, "Sign", V(10, 3, 0.3), (CF(c.X, y, c.Z) * f.Rotation) * CF(0, 6.4, -0.3), rgb(40, 36, 34), M.Metal, true)
	S.signText(b, text, color or rgb(255, 200, 40))
	return b
end

---------------------------------------------------------------- the jumps
-- each returns { lip = Vector3, name = text } for the stunt-jump markers

-- over Back Lane where it runs through the cutting between Hill 5's shoulders
function S.gapJump(root, RV)
	local def = RV.MR.roads.Rust_BackRoad
	local s = def.S[70]
	local n = V(-s.tan.Z, 0, s.tan.X)
	local c = V(s.pos.X, 0, s.pos.Z)
	local w = (s.w or def.width) / 2
	local startLat = w + 32
	local o = c + n * startLat
	local base = CFrame.lookAt(V(o.X, groundY(o.X, o.Z), o.Z), V(o.X, groundY(o.X, o.Z), o.Z) - n)
	local m = Instance.new("Model")
	m.Name = "GapJump"
	-- (test 26 Nov: the first kicker needed 105+ km/h to clear the gap; this one is taller and steeper)
	-- (creator 26 Nov 09:09: wider ramps for big cars: 20 studs)
	local _, lip = S.kicker(m, base, 20, { { 0, 0 }, { 7, 0.9 }, { 13, 2.8 }, { 18, 5.4 }, { 21, 7.2 } }, { name = "GapKicker" })
	S.sign(m, base, -6, -15, "GAP JUMP  70+ km/h")
	-- a rusty landing deck reaching out from the far bank (the gap from the lip is about 34 studs, not 44)
	local farLat = -(w + 12)
	local deckFrom, deckTo = -(w + 5), -(w + 34)
	local bankTop = groundY((c + n * farLat).X, (c + n * farLat).Z)
	for _, v in ipairs({ 0 }) do
		local a = c + n * deckFrom
		local b = c + n * deckTo
		local pa, pb = V(a.X, bankTop + 0.6, a.Z), V(b.X, bankTop - 0.4, b.Z)
		local deck = part(m, "LandingDeck", V(22, 1.2, (pb - pa).Magnitude), CFrame.lookAt((pa + pb) / 2, pb) * CF(0, -0.6, 0), rgb(110, 106, 100), M.DiamondPlate, true)
		deck:SetAttribute("NoRampAssist", true)
		-- legs down to the bank slope
		for _, f in ipairs({ 0.1, 0.35 }) do
			for _, sd in ipairs({ -1, 1 }) do
				local q = pa:Lerp(pb, f) + s.tan * sd * 9.5
				local gy = groundY(q.X, q.Z)
				local h = q.Y - gy
				if h > 0.6 then part(m, "DeckLeg", V(1, h + 1, 1), CF(q.X, gy + h / 2 - 0.6, q.Z), RUST, M.CorrodedMetal, true) end
			end
		end
		-- yellow edge where you land
		local e1 = pa + (pb - pa).Unit * 0.5
		part(m, "DeckEdge", V(22, 0.1, 1), CFrame.lookAt(e1, e1 + (pb - pa)) + V(0, 0.02, 0), rgb(230, 190, 40), M.SmoothPlastic)
	end
	-- a low rusty barrier along the far bank top, either side of the landing (not in front of it)
	m:SetAttribute("RoadY", s.y)
	m.Parent = root
	return { lip = lip, name = "Gap Jump", model = m, base = base }
end

-- a garage block with a drivable roof: up the ramp, across the roof, off the kicker, down the landing slope
function S.rooftop(root, centre, angle)
	local d = V(math.cos(math.rad(angle)), 0, math.sin(math.rad(angle)))
	local o = centre - d * 140
	local gy = groundY(o.X, o.Z)
	local base = CFrame.lookAt(V(o.X, gy, o.Z), V(o.X, gy, o.Z) + d)
	local m = Instance.new("Model")
	m.Name = "RooftopJump"
	local H = 14
	-- access ramp (drives like a flat road going up: RampAssist)
	local ramp = Instance.new("WedgePart")
	ramp.Name = "AccessRamp"
	ramp.Size = V(22, H, 52)
	ramp.CFrame = base.Rotation * CFrame.Angles(0, math.pi, 0) + at(base, 26, 0, H / 2)
	ramp.Color = rgb(120, 116, 108); ramp.Material = M.DiamondPlate; ramp.Anchored = true; ramp.CanTouch = false
	ramp:SetAttribute("RampAssist", true)
	ramp.Parent = m
	for _, sd in ipairs({ -1, 1 }) do
		local a, b = at(base, 2, sd * 11.3, 1.4), at(base, 52, sd * 11.3, H + 1.4)
		part(m, "Rail", V(0.5, 0.5, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), rgb(200, 170, 50), M.Metal, true)
	end
	-- the block
	local L0, L1, W = 52, 124, 34
	local wallC = rgb(108, 74, 54)
	local blk = part(m, "Block", V(W, H + 6, L1 - L0), base.Rotation + at(base, (L0 + L1) / 2, 0, (H - 6) / 2), wallC, M.CorrodedMetal, true)
	part(m, "Roof", V(W - 0.2, 0.4, L1 - L0 - 0.2), base.Rotation + at(base, (L0 + L1) / 2, 0, H - 0.15), rgb(140, 136, 128), M.Concrete, true)
	-- parapets along both long edges, a lane painted down the middle
	for _, sd in ipairs({ -1, 1 }) do
		part(m, "Parapet", V(1.2, 1.6, L1 - L0), base.Rotation + at(base, (L0 + L1) / 2, sd * (W / 2 - 0.6), H + 0.8), rgb(130, 126, 118), M.Concrete, true)
		for u = L0 + 4, L1 - 4, 12 do
			part(m, "LaneMark", V(0.6, 0.06, 6), base.Rotation + at(base, u, sd * 9, H + 0.06), rgb(230, 190, 40), M.SmoothPlastic)
		end
		-- cladding lines, roller doors, dirty windows on the long sides
		for u = L0 + 3, L1 - 3, 3.5 do
			if (u * 7) % 3 < 2 then part(m, "Clad", V(0.12, H - 1, 0.3), base.Rotation + at(base, u, sd * (W / 2 + 0.06), (H - 1) / 2), rgb(88, 62, 46), M.CorrodedMetal) end
		end
		for k, u in ipairs({ L0 + 16, L0 + 40 }) do
			part(m, "Roller", V(0.3, 10, 13), base.Rotation + at(base, u, sd * (W / 2 + 0.2), 5), (k == 1) and rgb(128, 126, 118) or rgb(110, 76, 54), M.DiamondPlate)
		end
		for u = L0 + 8, L1 - 8, 10 do
			part(m, "Window", V(0.2, 2, 5), base.Rotation + at(base, u, sd * (W / 2 + 0.15), H - 2.6), rgb(60, 64, 60), M.SmoothPlastic)
		end
	end
	-- the sign arches high over the lane (test 26 Nov: a car hit the first one, only 1.8 over the roof)
	local sg = part(m, "Sign", V(18, 3.2, 0.4), base.Rotation + at(base, L0 + 0.5, 0, H + 11), rgb(40, 36, 34), M.Metal, false)
	sg.CFrame = CFrame.lookAt(sg.Position, sg.Position - d)
	S.signText(sg, "ROOFTOP JUMP", rgb(255, 200, 40))
	for _, sd in ipairs({ -1, 1 }) do
		part(m, "SignPost", V(0.6, 12.4, 0.6), base.Rotation + at(base, L0 + 0.5, sd * (W / 2 - 0.6), H + 6.2), RUST, M.CorrodedMetal, true)
	end
	-- the kicker at the far end of the roof
	local roofBase = base * CF(0, H, 0)
	local _, lip = S.kicker(m, roofBase, 20, { { L1 - 22, 0 }, { L1 - 14, 0.8 }, { L1 - 8, 2.3 }, { L1 - 3, 4.0 }, { L1, 5.2 } }, { name = "RoofKicker" })
	m.Parent = root
	-- the landing slope: from just under the roof down to the ground over 180 studs
	local n = S.landing(base, L1 - 2, L1 + 190, function(u)
		local t = math.clamp((u - L1) / 180, 0, 1)
		return (H - 1) * (0.5 + 0.5 * math.cos(math.pi * t))
	end, 24, 26)
	return { lip = lip, name = "Rooftop Jump", model = m, base = base, landCols = n }
end

-- a kicker at a lane's dead end, past the turning circle
function S.deadEnd(root, RV, roadName, label, landing)
	local S_ = RV.MR.roads[roadName].S
	local e = S_[#S_]
	local t = V(e.tan.X, 0, e.tan.Z).Unit
	local o = V(e.pos.X, 0, e.pos.Z) + t * 12
	local gy = groundY(o.X, o.Z)
	local base = CFrame.lookAt(V(o.X, gy, o.Z), V(o.X, gy, o.Z) + t)
	local m = Instance.new("Model")
	m.Name = "DeadEnd_" .. roadName
	local _, lip = S.kicker(m, base, 20, { { 0, 0 }, { 8, 0.9 }, { 14, 2.7 }, { 19, 5.2 }, { 21, 6.4 } }, { name = "DeadEndKicker" })
	S.sign(m, base, -10, -11, label)
	m.Parent = root
	if landing then
		-- a landing slope that starts well under the lip (test 26 Nov: the first one was so close under it that
		-- cars hardly left the ground)
		S.landing(base, 34, 190, function(u)
			local k = math.clamp((u - 34) / 156, 0, 1)
			return 3.2 * (0.5 + 0.5 * math.cos(math.pi * k))
		end, 18, 22)
	end
	return { lip = lip, name = label, model = m, base = base }
end

return S
