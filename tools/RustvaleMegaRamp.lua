-- Rustvale mega ramp on top of Hill 1 (25 Nov, plan: "mega ramp off the top").
-- A rusty steel tower on the hill top: drive up the access ramp onto the start deck, turn round, drop into the
-- in-run (full gravity there: attribute NoRampAssist, see RampAssist), across the hill top and off the kicker at
-- the edge. The hillside below is reshaped into a long smooth landing slope that eases out onto the flat.
-- Frame: C = hill top centre, u = along the jump (15 degrees, the only side with no roads or houses), v = across.
-- MR.build() -> workspace.Rustvale.MegaRamp (rebuilds it). Needs DevTools.RustvaleHouses (H) and Yards (Y) for parts/signs.
local MR = {}
local V, CF = Vector3.new, CFrame.new
local M = Enum.Material
local rgb = Color3.fromRGB
local T = workspace.Terrain

MR.C = V(1460, 0, -3660)
MR.ANGLE = 15
MR.TOP = 81.2 -- hill top surface
MR.V = 35 -- the jump runs along this line across the top
MR.W = 24 -- in-run width (creator 26 Nov 09:09: wider for big cars; was 18)
MR.DECK = 30 -- start deck height above the top

local RUST = rgb(120, 80, 54)
local RUST2 = rgb(96, 70, 52)
local STEEL = rgb(98, 96, 92)

function MR.frame()
	local d = V(math.cos(math.rad(MR.ANGLE)), 0, math.sin(math.rad(MR.ANGLE)))
	local n = V(-d.Z, 0, d.X)
	return d, n
end

function MR.at(u, v, y)
	local d, n = MR.frame()
	local p = MR.C + d * u + n * v
	return V(p.X, y, p.Z)
end

local function part(parent, name, size, cf, color, mat, solid)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = mat
	p.Anchored = true; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if not solid then p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false else p.CanTouch = false end
	p.Parent = parent
	return p
end

-- a slab whose TOP runs from (u0, v, y0) to (u1, v, y1), width w along v
local function slab(parent, name, u0, y0, u1, y1, v, w, color, mat, t)
	t = t or 1.4
	local a, b = MR.at(u0, v, y0), MR.at(u1, v, y1)
	local L = (b - a).Magnitude
	local cf = CFrame.lookAt((a + b) / 2, b) * CF(0, -t / 2, 0)
	return part(parent, name, V(w, t, L + 0.05), cf, color, mat, true), cf, L
end

-- steel legs under a slab every `step` studs, down to the hill top
local function legs(parent, u0, y0, u1, y1, v, w, step)
	for u = u0 + 2, u1 - 1, step do
		local y = y0 + (y1 - y0) * (u - u0) / (u1 - u0) - 1.4
		local h = y - MR.TOP + 2
		if h > 1.5 then
			for _, s in ipairs({ -1, 1 }) do
				local p = MR.at(u, v + s * (w / 2 - 1.2), 0)
				part(parent, "Leg", V(1.2, h, 1.2), CF(p.X, MR.TOP - 2 + h / 2, p.Z), RUST, M.CorrodedMetal, true)
			end
			-- cross brace
			local a, b = MR.at(u, v - w / 2 + 1.2, MR.TOP + h * 0.2), MR.at(u, v + w / 2 - 1.2, MR.TOP + h * 0.8 - 2)
			part(parent, "Brace", V(0.5, 0.5, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), RUST2, M.CorrodedMetal)
			local c = MR.at(u, v, y - 0.8)
			local d = MR.frame()
			part(parent, "Beam", V(w - 1, 1, 1), CFrame.lookAt(c, c + d), RUST2, M.CorrodedMetal)
		end
	end
end

-- guard rails along both sides of a slab
local function rails(parent, u0, y0, u1, y1, v, w, sides)
	for _, s in ipairs(sides or { -1, 1 }) do
		local a, b = MR.at(u0, v + s * (w / 2 + 0.3), y0 + 1.6), MR.at(u1, v + s * (w / 2 + 0.3), y1 + 1.6)
		part(parent, "Rail", V(0.5, 0.5, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), rgb(200, 170, 50), M.Metal, true)
		local a2, b2 = MR.at(u0, v + s * (w / 2 + 0.3), y0 + 0.8), MR.at(u1, v + s * (w / 2 + 0.3), y1 + 0.8)
		part(parent, "RailLow", V(0.4, 1.6, (b2 - a2).Magnitude), CFrame.lookAt((a2 + b2) / 2, b2), RUST, M.CorrodedMetal, true)
	end
end

function MR.signText(part, text, color)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	gui.LightInfluence = 1
	gui.MaxDistance = 600
	gui.Parent = part
	local tl = Instance.new("TextLabel")
	tl.BackgroundTransparency = 1
	tl.Size = UDim2.fromScale(1, 1)
	tl.Text = text
	tl.Font = Enum.Font.GothamBlack
	tl.TextScaled = true
	tl.TextColor3 = color or rgb(240, 220, 180)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.04, 0); pad.PaddingRight = UDim.new(0.04, 0)
	pad.PaddingTop = UDim.new(0.1, 0); pad.PaddingBottom = UDim.new(0.1, 0)
	pad.Parent = tl
	tl.Parent = gui
end

-- the in-run: (u, height above the top) points, top surface of the run
MR.RUN = {
	{ -46, 30 }, { -20, 21 }, { 4, 13.4 }, { 26, 7.6 }, { 44, 3.6 }, { 58, 1.4 }, { 70, 0.5 }, { 84, 0.5 },
}
-- the kicker (lip at u 106, at the hill edge). Test drive 25 Nov: a 21-degree lip gave 14-36 m; now about 30 degrees.
MR.KICK = { { 84, 0.5 }, { 91, 1.4 }, { 97, 3.2 }, { 102, 5.4 }, { 106, 7.8 } }

function MR.build()
	local root = workspace:FindFirstChild("Rustvale")
	local old = root:FindFirstChild("MegaRamp")
	if old then old:Destroy() end
	local m = Instance.new("Model")
	m.Name = "MegaRamp"
	local d, n = MR.frame()
	local top = MR.TOP
	local v, w = MR.V, MR.W
	-- start deck: covers the top of the in-run and the access ramp lane
	local deckY = top + MR.DECK
	local du0, du1 = -74, -46
	local dv0, dv1 = v - w / 2 - 2, v + w / 2 + 22
	local dc = MR.at((du0 + du1) / 2, (dv0 + dv1) / 2, deckY - 0.7)
	part(m, "Deck", V(dv1 - dv0, 1.4, du1 - du0), CFrame.lookAt(dc, dc + n) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(0, math.pi / 2, 0), rgb(110, 106, 100), M.DiamondPlate, true)
	-- (re-orient: size X along v, Z along u)
	m.Deck.CFrame = CFrame.fromMatrix(dc, n, Vector3.yAxis, -d) 
	m.Deck.Size = V(dv1 - dv0, 1.4, du1 - du0)
	m.Deck:SetAttribute("RampAssist", true)
	legs(m, du0, deckY, du1, deckY, v, w, 9)
	legs(m, du0, deckY, du1, deckY, v + w / 2 + 13, 22, 9)
	-- deck rails: back, the two ends (open at the in-run and the access ramp)
	local function railLine(a, b)
		part(m, "Rail", V(0.5, 0.5, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), rgb(200, 170, 50), M.Metal, true)
		part(m, "RailLow", V(0.4, 1.6, (b - a).Magnitude), CFrame.lookAt((a + b) / 2 - V(0, 0.8, 0), b - V(0, 0.8, 0)), RUST, M.CorrodedMetal, true)
	end
	railLine(MR.at(du0, dv0, deckY + 1.6), MR.at(du0, dv1, deckY + 1.6))
	railLine(MR.at(du0, dv0, deckY + 1.6), MR.at(du1, dv0, deckY + 1.6))
	railLine(MR.at(du0, dv1, deckY + 1.6), MR.at(du1 - 0.5, dv1, deckY + 1.6))
	-- between the two lanes at the deck edge (stops a car rolling off the deck there)
	railLine(MR.at(du1, v + w / 2 + 0.5, deckY + 1.6), MR.at(du1, v + w / 2 + 3.5, deckY + 1.6))
	-- access ramp: from the hill top at u 36 up to the deck at u -46, on the lane next to the in-run
	local av = v + w / 2 + 13
	local ar = slab(m, "AccessRamp", 36, top + 0.2, du1, deckY, av, 20, rgb(120, 116, 108), M.DiamondPlate)
	ar:SetAttribute("RampAssist", true) -- drives like a flat road going up (car-park ramp rule)
	legs(m, du1, deckY, 36, top + 0.2, av, 20, 10)
	rails(m, du1, deckY, 36, top + 0.2, av, 20)
	-- a little foot so there's no lip at the bottom of the access ramp
	local fp = MR.at(39, av, top - 0.1)
	part(m, "RampFoot", V(20, 0.6, 7), CFrame.fromMatrix(fp, n, Vector3.yAxis, -d), rgb(120, 116, 108), M.DiamondPlate, true)
	-- the in-run
	local pts = MR.RUN
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local s = slab(m, "InRun", a[1], top + a[2], b[1], top + b[2], v, w, rgb(112, 108, 102), M.DiamondPlate)
		s:SetAttribute("NoRampAssist", true)
		s:SetAttribute("StuntRamp", true)
		legs(m, a[1], top + a[2], b[1], top + b[2], v, w, 8)
		rails(m, a[1], top + a[2], b[1], top + b[2], v, w)
		-- yellow hazard edge lines on the run
		for _, sd in ipairs({ -1, 1 }) do
			local p0, p1 = MR.at(a[1], v + sd * (w / 2 - 0.8), top + a[2] + 0.03), MR.at(b[1], v + sd * (w / 2 - 0.8), top + b[2] + 0.03)
			part(m, "EdgeLine", V(0.6, 0.06, (p1 - p0).Magnitude), CFrame.lookAt((p0 + p1) / 2, p1), rgb(230, 190, 40), M.SmoothPlastic)
		end
	end
	-- the kicker (curved: 3 pieces)
	for i = 1, #MR.KICK - 1 do
		local a, b = MR.KICK[i], MR.KICK[i + 1]
		local s = slab(m, "Kicker", a[1], top + a[2], b[1], top + b[2], v, w + 2, RUST, M.CorrodedMetal)
		s:SetAttribute("NoRampAssist", true)
		s:SetAttribute("StuntRamp", true)
		-- solid fill under the kicker
		local hh = math.max(a[2], b[2]) + 4
		local c = MR.at((a[1] + b[1]) / 2, v, top + hh / 2 - 4.2 + math.min(a[2], b[2]) * 0.5)
	end
	-- base under the kicker (its top stays under the riding surface: a test car hit its front edge once)
	local kb = MR.at(96, v, top - 3.8)
	part(m, "KickerBase", V(w + 2, 6, 24), CFrame.fromMatrix(kb, n, Vector3.yAxis, -d), RUST2, M.CorrodedMetal, true)
	-- side plates closing the gap under the steep end
	for _, sd in ipairs({ -1, 1 }) do
		for i = 2, #MR.KICK - 1 do
			local a, b = MR.KICK[i], MR.KICK[i + 1]
			local h = b[2] + 2
			local c = MR.at((a[1] + b[1]) / 2, v + sd * (w / 2 + 1), top + h / 2 - 1.6)
			part(m, "KickerSide", V(0.4, h, b[1] - a[1] + 0.2), CFrame.fromMatrix(c, n, Vector3.yAxis, -d), RUST2, M.CorrodedMetal, true)
		end
	end
	-- hazard stripes on the lip
	local lip = MR.KICK[#MR.KICK]
	for x = -w / 2 - 0.5, w / 2 + 0.5, 2 do
		local p = MR.at(lip[1] - 0.4, v + x, top + lip[2] + 0.05)
		part(m, "Stripe", V(1, 0.1, 0.8), CFrame.fromMatrix(p, n, Vector3.yAxis, -d), (math.floor(x / 2) % 2 == 0) and rgb(230, 190, 40) or rgb(30, 30, 30), M.SmoothPlastic)
	end
	-- the MEGA RAMP board over the start
	local bp = MR.at(du0 - 1, v, deckY + 9)
	for _, s in ipairs({ -1, 1 }) do
		local pp = MR.at(du0 - 1, v + s * (w / 2 + 1), 0)
		part(m, "BoardPost", V(1, 12, 1), CF(pp.X, deckY + 5.3, pp.Z), RUST, M.CorrodedMetal, true)
	end
	local board = part(m, "Board", V(w + 4, 4.6, 0.4), CFrame.fromMatrix(bp, n, Vector3.yAxis, -d) * CFrame.Angles(0, math.pi, 0), rgb(40, 36, 34), M.Metal, true)
	MR.signText(board, "MEGA RAMP", rgb(255, 200, 40))
	-- a second board facing the hill top (where the road arrives)
	local b2p = MR.at(38, av + 12, top + 6)
	for _, s in ipairs({ -1, 1 }) do
		local pp = MR.at(38 + s * 6, av + 12, 0)
		part(m, "SignPost", V(0.8, 9, 0.8), CF(pp.X, top + 3.5, pp.Z), RUST, M.CorrodedMetal, true)
	end
	local b2 = part(m, "Sign", V(13, 3.4, 0.3), CFrame.fromMatrix(b2p, -d, Vector3.yAxis, -n), RUST, M.CorrodedMetal, true)
	MR.signText(b2, "MEGA RAMP ↑ UP THE RAMP", rgb(240, 220, 180))
	m.Parent = root
	return m
end

-- the landing: the hillside past the lip becomes a long smooth slope easing out to the flat (only ever raised)
MR.LAND_U0, MR.LAND_U1 = 104, 440
MR.LAND_HALF, MR.LAND_TAPER = 34, 40
function MR.landHeight(u)
	local t = math.clamp((u - MR.LAND_U0) / (MR.LAND_U1 - MR.LAND_U0), 0, 1)
	return 5 + (MR.TOP - 0.5 - 5) * (0.5 + 0.5 * math.cos(math.pi * t))
end

function MR.landing()
	local d, n = MR.frame()
	local half, taper = MR.LAND_HALF, MR.LAND_TAPER
	local pts = {}
	for _, c in ipairs({ { MR.LAND_U0 - 10, MR.V - half - taper }, { MR.LAND_U1 + 30, MR.V - half - taper }, { MR.LAND_U0 - 10, MR.V + half + taper }, { MR.LAND_U1 + 30, MR.V + half + taper } }) do
		pts[#pts + 1] = MR.at(c[1], c[2], 0)
	end
	local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
	for _, p in ipairs(pts) do x0 = math.min(x0, p.X); x1 = math.max(x1, p.X); z0 = math.min(z0, p.Z); z1 = math.max(z1, p.Z) end
	local reg = Region3.new(V(x0, -4, z0), V(x1, 96, z1)):ExpandToGrid(4)
	local mats, occ = T:ReadVoxels(reg, 4)
	local rx = reg.CFrame.Position.X - reg.Size.X / 2
	local ry = reg.CFrame.Position.Y - reg.Size.Y / 2
	local rz = reg.CFrame.Position.Z - reg.Size.Z / 2
	local n2 = 0
	for i = 1, mats.Size.X do
		for k = 1, mats.Size.Z do
			local wx, wz = rx + (i - 0.5) * 4, rz + (k - 0.5) * 4
			local rel = V(wx, 0, wz) - MR.C
			local u, vv = rel:Dot(d), rel:Dot(n)
			if u >= MR.LAND_U0 - 6 and u <= MR.LAND_U1 + 30 then
				local off = math.abs(vv - MR.V)
				local want = MR.landHeight(u)
				local s = 0
				for j = 1, mats.Size.Y do if mats[i][j][k] ~= M.Air and mats[i][j][k] ~= M.Water then s += occ[i][j][k] end end
				local cur = ry + s * 4
				local tgt = want
				if off > half then
					local t = math.clamp((off - half) / taper, 0, 1)
					t = t * t * (3 - 2 * t)
					tgt = want + (cur - want) * t
				end
				-- ease in at the far end too
				if u > MR.LAND_U1 then
					local t = math.clamp((u - MR.LAND_U1) / 30, 0, 1)
					tgt = tgt + (cur - tgt) * t
				end
				if tgt > cur + 0.2 then
					for j = 1, mats.Size.Y do
						local o = math.clamp((tgt - (ry + (j - 1) * 4)) / 4, 0, 1)
						if o > occ[i][j][k] then
							occ[i][j][k] = o
							mats[i][j][k] = (tgt - (ry + (j - 1) * 4) < 8) and M.Grass or M.Ground
						end
					end
					n2 += 1
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
	return n2
end

return MR
