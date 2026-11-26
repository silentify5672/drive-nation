-- Rustvale run-down houses (creator 25 Nov 20:42: "all houses can be outside only... put in a lot of design and effort...
-- a rustier and older vibe"). Each house is a few solid volumes (walls, attic) plus surface details: faded paint,
-- grime, rusty tin roofs with patches, boarded / broken windows, sagging porches, junk in the yards.
-- Local frame of a house: origin = middle of the footprint at floor level, the FRONT faces -Z (the CFrame's LookVector).
local H = {}
local V, CF = Vector3.new, CFrame.new
local M = Enum.Material
local rgb = Color3.fromRGB

H.PAINT = { rgb(168, 186, 190), rgb(201, 184, 138), rgb(160, 180, 152), rgb(194, 158, 144), rgb(208, 202, 186),
	rgb(146, 138, 126), rgb(178, 150, 112), rgb(120, 136, 146), rgb(186, 170, 150), rgb(150, 160, 120) }
H.TRIM = { rgb(214, 208, 192), rgb(92, 74, 58), rgb(96, 112, 92), rgb(190, 180, 160), rgb(118, 64, 52) }
-- (CorrodedMetal draws much brighter and more orange than its colour, so these are dark)
H.RUST = { rgb(104, 70, 50), rgb(92, 84, 78), rgb(112, 76, 52), rgb(80, 62, 52), rgb(98, 94, 88), rgb(118, 72, 46), rgb(74, 66, 60) }
-- roof looks: rusty tin, old grey galvanised tin (with rust patches), dark brown tin
-- (Metal mirrors the sky and turns blue, so old grey tin is drawn with Slate)
H.ROOFS = {
	{ mat = Enum.Material.CorrodedMetal, c = { rgb(104, 70, 50), rgb(112, 76, 52), rgb(118, 72, 46) } },
	{ mat = Enum.Material.Slate, c = { rgb(84, 80, 78), rgb(96, 92, 88), rgb(76, 74, 74) } },
	{ mat = Enum.Material.Slate, c = { rgb(84, 80, 78), rgb(96, 92, 88), rgb(70, 72, 74) } },
	{ mat = Enum.Material.Slate, c = { rgb(96, 70, 60), rgb(110, 78, 62) } },
	{ mat = Enum.Material.Concrete, c = { rgb(150, 146, 138), rgb(132, 128, 120) } },
}
H.BRICK = { rgb(150, 86, 66), rgb(128, 92, 78), rgb(140, 104, 84), rgb(112, 76, 64) }
H.STUCCO = { rgb(196, 186, 166), rgb(176, 168, 152), rgb(204, 190, 160), rgb(170, 160, 150) }
H.DOOR = { rgb(96, 60, 48), rgb(70, 86, 74), rgb(66, 74, 92), rgb(150, 136, 110), rgb(128, 58, 48), rgb(90, 84, 78) }
H.WOOD = rgb(140, 118, 92)
H.OLDWOOD = rgb(118, 104, 88)
H.FOUND = rgb(120, 116, 108)
H.GLASS = rgb(34, 40, 44)

local function pick(rng, t) return t[rng:NextInteger(1, #t)] end
local function shade(c, f) return Color3.new(math.clamp(c.R * f, 0, 1), math.clamp(c.G * f, 0, 1), math.clamp(c.B * f, 0, 1)) end
H.pick, H.shade = pick, shade

-- a part in house space
local function P(m, name, size, cf, color, mat, opt)
	local p
	if opt and opt.shape == "wedge" then p = Instance.new("WedgePart")
	elseif opt and opt.shape == "cyl" then p = Instance.new("Part"); p.Shape = Enum.PartType.Cylinder
	elseif opt and opt.shape == "ball" then p = Instance.new("Part"); p.Shape = Enum.PartType.Ball
	else p = Instance.new("Part") end
	p.Name = name; p.Size = size; p.CFrame = m:GetAttribute("_base") and m._B.Value * cf or cf
	p.Color = color; p.Material = mat or M.SmoothPlastic
	p.Anchored = true; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	local solid = opt and opt.solid
	if not solid then p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.CastShadow = (opt and opt.shadow) or false
	else p.CanTouch = false end
	if opt and opt.refl then p.Reflectance = opt.refl end
	p.Parent = m
	return p
end
H.P = P

local function newModel(name, base)
	local m = Instance.new("Model")
	m.Name = name
	local b = Instance.new("CFrameValue")
	b.Name = "_B"; b.Value = base; b.Parent = m
	m:SetAttribute("_base", true)
	return m
end
H.newModel = newModel

-- face frames of a box volume {cx, cz, W, D}: X along the wall, Y up, -Z outward
local function face(vol, f, u, v)
	local cx, cz, W, D = vol.cx, vol.cz, vol.W, vol.D
	if f == "F" then return CF(cx + u, v, cz - D / 2)
	elseif f == "B" then return CF(cx - u, v, cz + D / 2) * CFrame.Angles(0, math.pi, 0)
	elseif f == "L" then return CF(cx - W / 2, v, cz - u) * CFrame.Angles(0, math.pi / 2, 0)
	else return CF(cx + W / 2, v, cz + u) * CFrame.Angles(0, -math.pi / 2, 0) end
end
H.face = face

---------------------------------------------------------------- walls
-- body: one solid box + grime band + corner boards + a foundation that runs down into the ground
function H.body(m, rng, vol, Hh, wallColor, wallMat, trimColor, opt)
	opt = opt or {}
	local cx, cz, W, D = vol.cx, vol.cz, vol.W, vol.D
	P(m, "Walls", V(W, Hh, D), CF(cx, Hh / 2, cz), wallColor, wallMat, { solid = true, shadow = true })
	-- grime / rising damp along the bottom
	P(m, "Grime", V(W + 0.1, 1.4, D + 0.1), CF(cx, 0.7, cz), shade(wallColor, 0.72), wallMat)
	-- foundation (stops floating on slopes)
	local fd = opt.found or 8
	P(m, "Foundation", V(W + 0.6, fd, D + 0.6), CF(cx, -fd / 2 + 0.05, cz), H.FOUND, M.Concrete, { solid = true })
	if wallMat == M.WoodPlanks and not opt.noCorners then
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				P(m, "CornerBoard", V(0.7, Hh, 0.7), CF(cx + sx * W / 2, Hh / 2, cz + sz * D / 2), trimColor, M.Wood)
			end
		end
	end
	-- weeds growing at the foot of the walls
	for i = 1, rng:NextInteger(1, 3) do
		local sx, sz = rng:NextNumber() < 0.5 and -1 or 1, rng:NextNumber() < 0.5 and -1 or 1
		local s = rng:NextNumber(1.6, 3.2)
		P(m, "Weeds", V(s * 1.6, s, s * 1.3), CF(cx + sx * (W / 2 + 0.2), s * 0.2 - 0.3, cz + sz * rng:NextNumber(0, D / 2)), pick(rng, { rgb(96, 112, 60), rgb(112, 118, 66), rgb(84, 100, 56) }), M.Grass, { shape = "ball" })
	end
	-- peeling paint: a couple of patches of bare / older paint
	for i = 1, rng:NextInteger(1, 3) do
		local f = pick(rng, { "F", "L", "R", "B" })
		local len = (f == "F" or f == "B") and W or D
		local pw, ph = rng:NextNumber(2.5, 6), rng:NextNumber(1.5, 3.5)
		local u = rng:NextNumber(-len / 2 + pw / 2 + 1, len / 2 - pw / 2 - 1)
		local c = rng:NextNumber() < 0.5 and shade(wallColor, rng:NextNumber(0.78, 0.9)) or H.OLDWOOD
		P(m, "Peel", V(pw, ph, 0.1), face(vol, f, u, rng:NextNumber(2, Hh - 2)) * CF(0, 0, -0.04), c, wallMat)
	end
end

-- windows: "glass", "dirty", "boarded", "broken", with optional shutters / a sagging sill
function H.window(m, rng, fr, w, h, state, trim, opt)
	opt = opt or {}
	P(m, "WinFrame", V(w + 0.7, h + 0.7, 0.24), fr * CF(0, 0, -0.1), trim, M.Wood)
	local pane = state == "dirty" and rgb(86, 90, 82) or (state == "broken" and rgb(14, 14, 14) or H.GLASS)
	P(m, "Pane", V(w, h, 0.24), fr * CF(0, 0, -0.16), pane, state == "glass" and M.Glass or M.SmoothPlastic, state == "glass" and { refl = 0.08 } or nil)
	P(m, "Sill", V(w + 1.2, 0.3, 0.7), fr * CF(0, -h / 2 - 0.45, -0.3) * CFrame.Angles(0, 0, (rng:NextNumber() < 0.25) and math.rad(rng:NextNumber(-5, 5)) or 0), trim, M.Wood)
	if state == "glass" or state == "dirty" then
		P(m, "Mullion", V(0.18, h, 0.12), fr * CF(0, 0, -0.32), trim, M.Wood)
		P(m, "Mullion", V(w, 0.18, 0.12), fr * CF(0, 0, -0.32), trim, M.Wood)
		if rng:NextNumber() < 0.45 then -- old net curtain, half drawn
			local cw = w * rng:NextNumber(0.3, 0.5)
			P(m, "Curtain", V(cw, h - 0.2, 0.05), fr * CF((w - cw) / 2 * (rng:NextNumber() < 0.5 and -1 or 1), 0, -0.29), pick(rng, { rgb(190, 180, 150), rgb(150, 120, 100), rgb(160, 150, 120) }), M.Fabric)
		end
	elseif state == "boarded" then
		local n = rng:NextInteger(2, 3)
		for i = 1, n do
			local y = (i - (n + 1) / 2) * (h / n)
			P(m, "Board", V(w + 1.4, 0.9, 0.2), fr * CF(0, y, -0.36) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-9, 9))), shade(H.WOOD, rng:NextNumber(0.75, 1.05)), M.WoodPlanks)
		end
	elseif state == "broken" then
		P(m, "Shard", V(w * 0.45, h * 0.4, 0.06), fr * CF(-w * 0.27, h * 0.3, -0.3) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(10, 35))), H.GLASS, M.Glass, { refl = 0.1 })
		P(m, "Mullion", V(0.18, h, 0.12), fr * CF(0, 0, -0.32) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-12, 12))), trim, M.Wood)
	end
	if opt.shutters then
		local sc = opt.shutterColor or shade(trim, 0.8)
		for _, s in ipairs({ -1, 1 }) do
			local off = CF(s * (w / 2 + 1.0), 0, -0.2)
			if s == 1 and rng:NextNumber() < 0.45 then -- hanging off one hinge
				off = CF(s * (w / 2 + 1.1), -0.6, -0.35) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(12, 24)))
			end
			if not (s == -1 and rng:NextNumber() < 0.25) then -- one fell off
				P(m, "Shutter", V(1.4, h + 0.4, 0.2), fr * off, sc, M.Wood)
			end
		end
	end
end

-- door: frame, slab, knob; sometimes boarded, sometimes a torn screen door
function H.door(m, rng, fr, trim, opt)
	opt = opt or {}
	local w, h = opt.w or 3.6, opt.h or 7.4
	local f = fr * CF(0, h / 2, 0)
	P(m, "DoorFrame", V(w + 0.8, h + 0.5, 0.26), f * CF(0, 0.2, -0.1), trim, M.Wood)
	local dc = opt.color or pick(rng, H.DOOR)
	P(m, "Door", V(w, h, 0.26), f * CF(0, 0, -0.18), dc, M.Wood)
	P(m, "DoorPanel", V(w - 1.2, h * 0.32, 0.08), f * CF(0, h * 0.18, -0.33), shade(dc, 0.85), M.Wood)
	P(m, "DoorPanel", V(w - 1.2, h * 0.32, 0.08), f * CF(0, -h * 0.2, -0.33), shade(dc, 0.85), M.Wood)
	P(m, "Knob", V(0.35, 0.35, 0.35), f * CF(w / 2 - 0.55, -0.3, -0.45), rgb(150, 130, 80), M.Metal, { shape = "ball" })
	local r = rng:NextNumber()
	if opt.boarded or r < 0.15 then
		for i = 1, 2 do
			P(m, "Board", V(w + 1.4, 0.9, 0.2), f * CF(0, (i - 1.5) * 3.2, -0.5) * CFrame.Angles(0, 0, math.rad((i == 1 and 1 or -1) * rng:NextNumber(18, 30))), shade(H.WOOD, 0.9), M.WoodPlanks)
		end
	elseif r < 0.5 then
		-- screen door left ajar
		P(m, "ScreenDoor", V(w, h, 0.12), f * CF(-w / 2, 0, -0.5) * CFrame.Angles(0, math.rad(rng:NextNumber(18, 40)), 0) * CF(w / 2, 0, 0), rgb(60, 62, 60), M.Metal).Transparency = 0.55
	end
	return f
end

---------------------------------------------------------------- roofs
-- gable over a volume. frame: CFrame at the middle of the wall tops, ridge along the frame's X.
-- span = width across the slopes, len = ridge length
function H.gable(m, rng, frame, span, len, rise, opt)
	opt = opt or {}
	local over, overEnd, t = opt.over or 1.6, opt.overEnd or 1.2, 0.45
	local attic = opt.attic or Color3.new(0.6, 0.6, 0.6)
	local atticMat = opt.atticMat or M.WoodPlanks
	local look = opt.look or pick(rng, H.ROOFS)
	local roofC = opt.roof or pick(rng, look.c)
	local roofMat = opt.roofMat or look.mat
	-- attic fill: two wedges
	P(m, "Gable", V(len, rise, span / 2), frame * CF(0, rise / 2, -span / 4), attic, atticMat, { shape = "wedge", solid = true, shadow = true })
	P(m, "Gable", V(len, rise, span / 2), frame * CF(0, rise / 2, span / 4) * CFrame.Angles(0, math.pi, 0), attic, atticMat, { shape = "wedge", solid = true, shadow = true })
	local a = math.atan2(rise, span / 2)
	local run = span / 2 + over
	local Ls = run / math.cos(a)
	local plates = {}
	for _, s in ipairs({ -1, 1 }) do
		local zc = s * run / 2
		local yc = rise - run / 2 * math.tan(a)
		local pcf = frame * CF(0, yc, zc) * CFrame.Angles(s * a, 0, 0) * CF(0, t / 2, 0)
		local sag = 0
		local pl = P(m, "Roof", V(len + overEnd * 2, t, Ls), pcf, roofC, roofMat, { solid = true, shadow = true })
		table.insert(plates, { cf = pcf, s = s, L = Ls })
		-- rusty patches and newer replacement sheets
		for i = 1, rng:NextInteger(1, roofMat == M.CorrodedMetal and 2 or 4) do
			local pw, pd = rng:NextNumber(3, 7), rng:NextNumber(2.5, Ls * 0.6)
			local px = rng:NextNumber(-len / 2 + pw / 2, len / 2 - pw / 2)
			local pz = rng:NextNumber(-Ls / 2 + pd / 2, Ls / 2 - pd / 2)
			local newer = rng:NextNumber() < 0.35
			local c = newer and rgb(150, 148, 142) or pick(rng, H.RUST)
			P(m, "RoofPatch", V(pw, 0.12, pd), pcf * CF(px, t / 2 + 0.04, pz) * CFrame.Angles(0, math.rad(rng:NextNumber(-3, 3)), 0), c, newer and M.Concrete or M.CorrodedMetal)
		end
		-- gutter, sometimes hanging loose at one end
		local ey = rise - run * math.tan(a) - 0.25
		local gcf = frame * CF(0, ey, s * (run + 0.2))
		if not opt.noGutter then
			if rng:NextNumber() < 0.35 then
				local ang = math.rad(rng:NextNumber(6, 12)) * (rng:NextNumber() < 0.5 and -1 or 1)
				P(m, "Gutter", V(len * 0.6, 0.45, 0.5), gcf * CF(-len * 0.2, 0, 0), rgb(110, 106, 100), M.Slate)
				P(m, "Gutter", V(len * 0.42, 0.45, 0.5), gcf * CF(len * 0.1, 0, 0) * CFrame.Angles(0, 0, -math.abs(ang)) * CF(len * 0.21, 0, 0), rgb(110, 106, 100), M.Slate)
			elseif rng:NextNumber() < 0.8 then
				P(m, "Gutter", V(len + overEnd, 0.45, 0.5), gcf, rgb(110, 106, 100), M.Slate)
			end
		end
	end
	P(m, "RidgeCap", V(len + overEnd * 2, 0.35, 1.4), frame * CF(0, rise + t + 0.05, 0), shade(roofC, 0.85), roofMat)
	-- rust run-off streaks down the walls under the eaves
	if opt.streaks ~= false then
		for _, s in ipairs({ -1, 1 }) do
			for i = 1, rng:NextInteger(1, 3) do
				local sl = rng:NextNumber(2.5, 5.5)
				local st = P(m, "RustStreak", V(rng:NextNumber(0.4, 0.9), sl, 0.08), frame * CF(rng:NextNumber(-len / 2 + 1, len / 2 - 1), -sl / 2 - 0.2, s * (span / 2 + 0.05)), rgb(104, 66, 42), M.SmoothPlastic)
				st.Transparency = 0.25
			end
		end
	end
	-- barge boards on the gable ends
	for _, e in ipairs({ -1, 1 }) do
		for _, s in ipairs({ -1, 1 }) do
			P(m, "Barge", V(0.3, 0.8, Ls), frame * CF(e * (len / 2 + overEnd), rise - run / 2 * math.tan(a), s * run / 2) * CFrame.Angles(s * a, 0, 0), opt.trim or H.TRIM[1], M.Wood)
		end
	end
	return plates, a
end

-- a flat lean-to (skillion) roof: from (x, yHigh) at the wall out to depth dep, falling by drop
function H.skillion(m, rng, frame, w, dep, drop, color, opt)
	local a = math.atan2(drop, dep)
	local L = dep / math.cos(a) + 0.8
	local pcf = frame * CF(0, -drop / 2, -dep / 2) * CFrame.Angles(-a, 0, 0)
	local look = pick(rng, H.ROOFS)
	P(m, "LeanRoof", V(w, 0.4, L), pcf, color or pick(rng, look.c), look.mat, { solid = true, shadow = true })
	if rng:NextNumber() < 0.5 then
		P(m, "RoofPatch", V(rng:NextNumber(2, 4), 0.1, rng:NextNumber(2, L * 0.7)), pcf * CF(rng:NextNumber(-w / 3, w / 3), 0.25, 0), pick(rng, H.RUST), M.CorrodedMetal)
	end
	return pcf
end

---------------------------------------------------------------- extras on the house
function H.chimney(m, rng, x, z, y0, y1, brick)
	local c = brick or pick(rng, H.BRICK)
	local h = y1 - y0
	P(m, "Chimney", V(2.6, h, 2.6), CF(x, y0 + h / 2, z), c, M.Brick, { shadow = true })
	P(m, "ChimneyCap", V(3.2, 0.5, 3.2), CF(x, y1 + 0.25, z), rgb(110, 104, 96), M.Concrete)
	if rng:NextNumber() < 0.6 then
		P(m, "Pot", V(1.4, 0.9, 0.9), CF(x, y1 + 1, z) * CFrame.Angles(0, 0, math.pi / 2), rgb(150, 92, 66), M.Slate, { shape = "cyl" })
	end
end

function H.stovePipe(m, rng, x, z, y0, y1)
	local h = y1 - y0
	P(m, "StovePipe", V(h, 1, 1), CF(x, y0 + h / 2, z) * CFrame.Angles(0, 0, math.pi / 2), rgb(70, 62, 56), M.CorrodedMetal, { shape = "cyl" })
	P(m, "PipeHat", V(0.4, 2, 2), CF(x, y1 + 0.5, z) * CFrame.Angles(0, 0, math.pi / 2), rgb(80, 70, 62), M.CorrodedMetal, { shape = "cyl" })
end

function H.dish(m, rng, fr)
	P(m, "DishArm", V(0.25, 0.25, 1.8), fr * CF(0, 0, -0.9), rgb(120, 120, 116), M.Metal)
	P(m, "Dish", V(0.3, 3, 3), fr * CF(0, 0.3, -1.9) * CFrame.Angles(0, math.rad(rng:NextNumber(50, 80)), math.rad(rng:NextNumber(-25, -10))), rgb(196, 192, 182), M.SmoothPlastic, { shape = "cyl" })
end

function H.acUnit(m, rng, fr)
	P(m, "ACUnit", V(2.6, 1.8, 1.6), fr * CF(0, 0, -0.8), rgb(150, 146, 136), M.SmoothPlastic)
	P(m, "ACGrille", V(2.2, 1.4, 0.1), fr * CF(0, 0, -1.62), rgb(70, 70, 66), M.DiamondPlate)
	P(m, "RustStreak", V(0.5, rng:NextNumber(2, 4), 0.06), fr * CF(0.6, -2, -0.03), rgb(120, 74, 46), M.SmoothPlastic)
end

function H.aerial(m, rng, x, y, z)
	P(m, "Aerial", V(0.2, 6, 0.2), CF(x, y + 3, z) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-8, 8))), rgb(120, 116, 110), M.Metal)
	for i = 1, 3 do
		P(m, "AerialBar", V(3.4 - i * 0.6, 0.15, 0.15), CF(x, y + 3.5 + i * 0.8, z) * CFrame.Angles(0, math.rad(rng:NextNumber(0, 180)), 0), rgb(120, 116, 110), M.Metal)
	end
end

-- porch along the front face of a volume. returns the step position (house space)
function H.porch(m, rng, vol, w, dep, ph, trim, opt)
	opt = opt or {}
	local z0 = vol.cz - vol.D / 2
	local cx = opt.cx or vol.cx
	local deckC = shade(H.OLDWOOD, rng:NextNumber(0.85, 1.05))
	P(m, "PorchDeck", V(w, 0.6, dep), CF(cx, -0.3, z0 - dep / 2), deckC, M.WoodPlanks, { solid = true })
	P(m, "PorchBase", V(w - 0.6, 7, dep - 0.6), CF(cx, -3.9, z0 - dep / 2), rgb(70, 64, 58), M.WoodPlanks, { solid = true })
	-- posts
	local n = math.max(2, math.floor(w / 7) + 1)
	local xs = {}
	for i = 0, n - 1 do xs[#xs + 1] = cx - w / 2 + 0.5 + i * (w - 1) / (n - 1) end
	local sagPost = rng:NextInteger(1, n + 2)
	for i, x in ipairs(xs) do
		if i == sagPost then
			P(m, "PorchPost", V(0.7, ph - 0.6, 0.7), CF(x, (ph - 0.6) / 2, z0 - dep + 0.5) * CFrame.Angles(math.rad(4), 0, math.rad(5)), trim, M.Wood)
		else
			P(m, "PorchPost", V(0.7, ph, 0.7), CF(x, ph / 2, z0 - dep + 0.5), trim, M.Wood)
		end
	end
	P(m, "PorchBeam", V(w, 0.7, 0.7), CF(cx, ph + 0.1, z0 - dep + 0.5) * CFrame.Angles(0, 0, (sagPost <= n) and math.rad(1.2) or 0), trim, M.Wood)
	-- tin roof from the wall to the beam
	local top = opt.wallTop or (ph + 1.6)
	H.skillion(m, rng, CF(cx, top, z0 + 0.3), w + 1, dep + 0.8, top - ph - 0.3, opt.roof)
	-- railing with the middle open for the steps, and a broken bit
	local stepX = opt.stepX or cx
	local segs = { { cx - w / 2 + 0.5, stepX - 2.4 }, { stepX + 2.4, cx + w / 2 - 0.5 } }
	for _, sg in ipairs(segs) do
		local L = sg[2] - sg[1]
		if L > 1.5 then
			local mid = (sg[1] + sg[2]) / 2
			if rng:NextNumber() < 0.3 then
				P(m, "Rail", V(L, 0.35, 0.35), CF(sg[1], 2.6, z0 - dep + 0.5) * CFrame.Angles(0, 0, -math.rad(rng:NextNumber(10, 22))) * CF(L / 2, 0, 0), trim, M.Wood)
			else
				P(m, "Rail", V(L, 0.35, 0.35), CF(mid, 2.9, z0 - dep + 0.5), trim, M.Wood)
			end
			P(m, "Rail", V(L, 0.3, 0.3), CF(mid, 0.6, z0 - dep + 0.5), trim, M.Wood)
			for x = sg[1] + 1.2, sg[2] - 0.6, 1.4 do
				if rng:NextNumber() < 0.75 then
					P(m, "Baluster", V(0.25, 2.2, 0.25), CF(x, 1.75, z0 - dep + 0.5), trim, M.Wood)
				end
			end
		end
		-- side rails
	end
	-- steps
	P(m, "Step", V(4.6, 0.6, 1.6), CF(stepX, -1.2, z0 - dep - 0.8), deckC, M.WoodPlanks, { solid = true })
	P(m, "Step", V(4.6, 2.4, 1.6), CF(stepX, -3.3, z0 - dep - 2.4), shade(deckC, 0.9), M.WoodPlanks, { solid = true })
	-- porch junk: old sofa, a chair, a bucket
	local r = rng:NextNumber()
	local side = (stepX - cx > 0) and -1 or 1
	local jx = cx + side * (w / 4 + 0.5)
	if r < 0.45 and w > 14 then
		local sc = pick(rng, { rgb(110, 96, 70), rgb(96, 70, 60), rgb(84, 96, 80), rgb(120, 110, 96) })
		P(m, "Sofa", V(5.5, 1.4, 2.4), CF(jx, 0.7, z0 - 1.6), sc, M.Fabric)
		P(m, "SofaBack", V(5.5, 2, 0.8), CF(jx, 1.9, z0 - 0.6), shade(sc, 0.9), M.Fabric)
		P(m, "SofaArm", V(0.8, 1.6, 2.4), CF(jx - 2.75, 1.6, z0 - 1.6), shade(sc, 0.9), M.Fabric)
	elseif r < 0.75 then
		P(m, "Chair", V(1.8, 0.3, 1.8), CF(jx, 1.6, z0 - 1.8), rgb(160, 150, 130), M.Plastic)
		P(m, "ChairBack", V(1.8, 2, 0.25), CF(jx, 2.6, z0 - 0.95) * CFrame.Angles(math.rad(-8), 0, 0), rgb(160, 150, 130), M.Plastic)
		P(m, "ChairLegs", V(1.6, 1.5, 1.6), CF(jx, 0.75, z0 - 1.8), rgb(120, 116, 106), M.Plastic).Transparency = 0.5
	end
	return V(stepX, -3, z0 - dep - 3.6)
end

-- a little stoop (no roof) in front of a door
function H.stoop(m, rng, x, z0, w)
	w = w or 6
	local c = rng:NextNumber() < 0.5 and rgb(128, 122, 112) or shade(H.OLDWOOD, 0.95)
	local mat = c == H.OLDWOOD and M.WoodPlanks or M.Concrete
	P(m, "Stoop", V(w, 0.6, 3.6), CF(x, -0.3, z0 - 1.8), c, mat, { solid = true })
	P(m, "Stoop", V(w, 6, 3.4), CF(x, -3.6, z0 - 1.8), shade(c, 0.85), mat, { solid = true })
	P(m, "Step", V(w - 1, 2.2, 1.6), CF(x, -1.5, z0 - 4.4), shade(c, 0.9), mat, { solid = true })
	P(m, "Step", V(w - 1, 4, 1.6), CF(x, -4.2, z0 - 6), shade(c, 0.9), mat, { solid = true })
	return V(x, -3, z0 - 7)
end

-- windows along one face, skipping a door gap
local function windowsOn(m, rng, vol, f, xs, v, w, h, trim, states, opt)
	for _, u in ipairs(xs) do
		H.window(m, rng, face(vol, f, u, v), w, h, pick(rng, states), trim, opt)
	end
end
H.windowsOn = windowsOn

local function wallLook(rng, kind)
	if kind == "brick" then return pick(rng, H.BRICK), M.Brick end
	if kind == "stucco" then return pick(rng, H.STUCCO), M.Concrete end
	return pick(rng, H.PAINT), M.WoodPlanks
end

-- window states: how run-down this house is (0 lived in .. 1 abandoned)
local function states(decay)
	if decay > 0.75 then return { "boarded", "boarded", "broken", "broken", "dirty" } end
	if decay > 0.4 then return { "dirty", "dirty", "glass", "boarded", "broken" } end
	return { "glass", "glass", "dirty", "dirty", "boarded" }
end

---------------------------------------------------------------- house types
-- each returns info: { door = step point (house space), half = Vector2 half-size incl. porch, front = z of the front line }
H.TYPES = {}

function H.TYPES.shack(m, rng, decay)
	local W, D, Hh = rng:NextInteger(16, 19), rng:NextInteger(12, 14), 9
	local wc, wm = wallLook(rng, "wood")
	local trim = pick(rng, H.TRIM)
	local vol = { cx = 0, cz = 0, W = W, D = D }
	H.body(m, rng, vol, Hh, wc, wm, trim)
	H.gable(m, rng, CF(0, Hh, 0), D, W, 4.4, { attic = wc, atticMat = wm, trim = trim })
	local dx = (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(2, W / 2 - 3.5)
	H.door(m, rng, face(vol, "F", dx, 0), trim, { boarded = decay > 0.85 })
	local st = states(decay)
	windowsOn(m, rng, vol, "F", { dx > 0 and dx - 6 or dx + 6 }, 5, 3, 3.6, trim, st, { shutters = rng:NextNumber() < 0.4 })
	windowsOn(m, rng, vol, "L", { 0 }, 5, 3, 3.4, trim, st)
	windowsOn(m, rng, vol, "R", { rng:NextNumber(-2, 2) }, 5, 3, 3.4, trim, st)
	windowsOn(m, rng, vol, "B", { -W / 4, W / 4 }, 5, 2.6, 3, trim, st)
	H.stovePipe(m, rng, rng:NextNumber(-W / 3, W / 3), D / 4, Hh, Hh + 6.5)
	local step = H.stoop(m, rng, dx, -D / 2, 5)
	if rng:NextNumber() < 0.5 then H.acUnit(m, rng, face(vol, "R", -D / 4, 3)) end
	return { door = step, W = W, D = D, front = -D / 2 - 7, back = D / 2 }
end

function H.TYPES.cottage(m, rng, decay)
	local W, D, Hh = rng:NextInteger(26, 30), rng:NextInteger(18, 20), 10
	local wc, wm = wallLook(rng, rng:NextNumber() < 0.8 and "wood" or "stucco")
	local trim = pick(rng, H.TRIM)
	local vol = { cx = 0, cz = 0, W = W, D = D }
	H.body(m, rng, vol, Hh, wc, wm, trim)
	H.gable(m, rng, CF(0, Hh, 0), D, W, 6, { attic = wc, atticMat = wm, trim = trim })
	local dx = rng:NextNumber(-2.5, 2.5)
	H.door(m, rng, face(vol, "F", dx, 0), trim, { boarded = decay > 0.85 })
	local st = states(decay)
	local sh = rng:NextNumber() < 0.55
	windowsOn(m, rng, vol, "F", { dx - 5.5, dx - 10.5, dx + 5.5, dx + 10.5 }, 5.2, 3.2, 4.4, trim, st, { shutters = sh })
	windowsOn(m, rng, vol, "L", { -4, 4 }, 5.2, 3.2, 4.2, trim, st)
	windowsOn(m, rng, vol, "R", { -4, 4 }, 5.2, 3.2, 4.2, trim, st)
	windowsOn(m, rng, vol, "B", { -8, 0, 8 }, 5.4, 3, 3.6, trim, st)
	local cs = rng:NextNumber() < 0.5 and -1 or 1
	H.chimney(m, rng, cs * (W / 2 - 1.6), rng:NextNumber(-2, 2), Hh - 2, Hh + 8.5)
	local step = H.porch(m, rng, vol, W - 2, 7, 7.4, trim, { wallTop = Hh - 1.1, stepX = dx })
	if rng:NextNumber() < 0.55 then H.dish(m, rng, face(vol, cs > 0 and "L" or "R", 5, Hh - 1.5)) end
	if rng:NextNumber() < 0.35 then H.aerial(m, rng, -cs * W / 4, Hh + 5.5, 0) end
	return { door = step, W = W, D = D, front = -D / 2 - 10.5, back = D / 2 }
end

function H.TYPES.farmhouse(m, rng, decay)
	local W, D, Hh = rng:NextInteger(22, 25), rng:NextInteger(18, 20), 19
	local wc, wm = wallLook(rng, "wood")
	local trim = pick(rng, H.TRIM)
	local vol = { cx = 0, cz = 0, W = W, D = D }
	H.body(m, rng, vol, Hh, wc, wm, trim)
	P(m, "FloorBand", V(W + 0.3, 0.8, D + 0.3), CF(0, 10, 0), trim, M.Wood)
	H.gable(m, rng, CF(0, Hh, 0), D, W, 8, { attic = wc, atticMat = wm, trim = trim })
	local st = states(decay)
	H.door(m, rng, face(vol, "F", 0, 0), trim, { boarded = decay > 0.85 })
	local sh = rng:NextNumber() < 0.6
	windowsOn(m, rng, vol, "F", { -6.5, 6.5 }, 5.2, 3.2, 4.6, trim, st, { shutters = sh })
	windowsOn(m, rng, vol, "F", { -6.5, 0, 6.5 }, 14.4, 3, 4.4, trim, st, { shutters = sh })
	windowsOn(m, rng, vol, "L", { -4, 4 }, 5.2, 3, 4.4, trim, st)
	windowsOn(m, rng, vol, "L", { 0 }, 14.4, 3, 4.2, trim, st)
	windowsOn(m, rng, vol, "R", { 0 }, 14.4, 3, 4.2, trim, st)
	windowsOn(m, rng, vol, "B", { -5, 5 }, 5.2, 3, 4, trim, st)
	windowsOn(m, rng, vol, "B", { -5, 5 }, 14.4, 3, 4, trim, st)
	H.chimney(m, rng, rng:NextNumber(-4, 4), 0, Hh - 1, Hh + 10.5)
	-- lean-to shed on one side, rusty tin all over
	local s = rng:NextNumber() < 0.5 and -1 or 1
	local lv = { cx = s * (W / 2 + 4), cz = rng:NextNumber(-1, 3), W = 8, D = 11 }
	local lc = pick(rng, H.RUST)
	H.body(m, rng, lv, 8.2, lc, M.CorrodedMetal, trim, { noCorners = true })
	H.skillion(m, rng, CF(s * W / 2, 10.2, lv.cz) * CFrame.Angles(0, -s * math.pi / 2, 0), lv.D + 1.4, 8.8, 2.4)
	if rng:NextNumber() < 0.6 then
		P(m, "ShedDoor", V(0.2, 6.4, 4.4), CF(lv.cx, 3.2, lv.cz - lv.D / 2 - 0.1) * CFrame.Angles(0, math.pi / 2, 0) * CF(0, 0, 0), rgb(60, 52, 46), M.Wood)
	end
	local step = H.porch(m, rng, vol, 11, 6, 8, trim, { wallTop = 9.4, stepX = 0 })
	if rng:NextNumber() < 0.5 then H.dish(m, rng, face(vol, s > 0 and "L" or "R", -5, 12)) end
	return { door = step, W = W + 18, D = D, front = -D / 2 - 9.5, back = D / 2 }
end

function H.TYPES.shotgun(m, rng, decay)
	local W, D, Hh = rng:NextInteger(12, 14), rng:NextInteger(30, 34), 11
	local wc, wm = wallLook(rng, "wood")
	local trim = pick(rng, H.TRIM)
	local vol = { cx = 0, cz = 0, W = W, D = D }
	H.body(m, rng, vol, Hh, wc, wm, trim)
	H.gable(m, rng, CF(0, Hh, 0) * CFrame.Angles(0, math.pi / 2, 0), W, D, 5.5, { attic = wc, atticMat = wm, trim = trim, over = 1.2, overEnd = 2 })
	local st = states(decay)
	local s = rng:NextNumber() < 0.5 and -1 or 1
	H.door(m, rng, face(vol, "F", s * W / 4 + s * 0.2, 0), trim, { boarded = decay > 0.85, w = 3.2 })
	H.window(m, rng, face(vol, "F", -s * W / 4, 5.4), 2.8, 5, pick(rng, st), trim, { shutters = true })
	-- attic vent in the front gable
	P(m, "Vent", V(2.4, 1.6, 0.3), CF(0, Hh + 2, -D / 2 - 0.1), shade(trim, 0.6), M.Wood)
	P(m, "Vent", V(1.8, 1.0, 0.3), CF(0, Hh + 2, -D / 2 - 0.2), rgb(30, 30, 30), M.SmoothPlastic)
	windowsOn(m, rng, vol, "L", { -10, -1, 8 }, 5.4, 2.8, 4.6, trim, st, { shutters = rng:NextNumber() < 0.4 })
	windowsOn(m, rng, vol, "R", { -9, 3 }, 5.4, 2.8, 4.6, trim, st)
	windowsOn(m, rng, vol, "B", { 0 }, 5.4, 2.8, 4.2, trim, st)
	H.stovePipe(m, rng, s * 2.5, D / 5, Hh + 2, Hh + 8)
	local step = H.porch(m, rng, vol, W + 1, 6, 8.4, trim, { wallTop = 10.2, stepX = s * W / 4 })
	if rng:NextNumber() < 0.5 then H.acUnit(m, rng, face(vol, s > 0 and "L" or "R", -10, 3.2)) end
	return { door = step, W = W, D = D, front = -D / 2 - 9.5, back = D / 2 }
end

function H.TYPES.brickpair(m, rng, decay)
	local W, D, Hh = rng:NextInteger(30, 34), 18, 11
	local wc, wm = wallLook(rng, "brick")
	local trim = pick(rng, { H.TRIM[1], H.TRIM[4], H.TRIM[2] })
	local vol = { cx = 0, cz = 0, W = W, D = D }
	H.body(m, rng, vol, Hh, wc, wm, trim)
	P(m, "PartyLine", V(0.4, Hh, 0.2), CF(0, Hh / 2, -D / 2 - 0.05), shade(wc, 0.8), M.Brick)
	H.gable(m, rng, CF(0, Hh, 0), D, W, 6, { attic = shade(wc, 0.95), atticMat = M.Brick, trim = trim })
	H.chimney(m, rng, 0, 0, Hh - 1, Hh + 9, shade(wc, 0.9))
	-- one half lived in, the other half abandoned
	local dead = rng:NextNumber() < 0.5 and -1 or 1
	local steps
	for _, s in ipairs({ -1, 1 }) do
		local st = s == dead and { "boarded", "boarded", "broken" } or states(math.min(decay, 0.5))
		H.door(m, rng, face(vol, "F", s * 3.4, 0), trim, { boarded = s == dead })
		windowsOn(m, rng, vol, "F", { s * 9.5 }, 5.4, 4.2, 4.6, trim, st)
		P(m, "Lintel", V(5.2, 0.7, 0.4), face(vol, "F", s * 9.5, 8.2) * CF(0, 0, -0.2), rgb(150, 144, 130), M.Concrete)
		windowsOn(m, rng, vol, s < 0 and "L" or "R", { 0 }, 5.4, 3, 4.2, trim, st)
		windowsOn(m, rng, vol, "B", { s * 7 }, 5.4, 3, 4, trim, st)
		local sp = H.stoop(m, rng, s * 3.4, -D / 2, 5)
		if s ~= dead then steps = sp end
	end
	if rng:NextNumber() < 0.6 then H.dish(m, rng, face(vol, "F", -dead * 13, 9)) end
	return { door = steps, W = W, D = D, front = -D / 2 - 7, back = D / 2 }
end

function H.TYPES.bungalow(m, rng, decay)
	local W, D, Hh = rng:NextInteger(24, 27), 16, 9.5
	local wc, wm = wallLook(rng, rng:NextNumber() < 0.6 and "stucco" or "wood")
	local trim = pick(rng, H.TRIM)
	local s = rng:NextNumber() < 0.5 and -1 or 1
	local vol = { cx = 0, cz = 0, W = W, D = D }
	local wing = { cx = s * (W / 2 - 6), cz = -D / 2 - 4.5, W = 12, D = 9 }
	H.body(m, rng, vol, Hh, wc, wm, trim)
	H.body(m, rng, wing, Hh, wc, wm, trim)
	H.gable(m, rng, CF(0, Hh, 0), D, W, 5.5, { attic = wc, atticMat = wm, trim = trim })
	H.gable(m, rng, CF(wing.cx, Hh, wing.cz - 0.5) * CFrame.Angles(0, math.pi / 2, 0), 12, wing.D + 1, 5, { attic = wc, atticMat = wm, trim = trim, noGutter = true })
	local st = states(decay)
	local dx = -s * 3
	H.door(m, rng, face(vol, "F", dx, 0), trim, { boarded = decay > 0.85 })
	windowsOn(m, rng, vol, "F", { -s * 9 }, 5, 4.4, 4, trim, st)
	H.window(m, rng, face(wing, "F", 0, 5), 5, 4, pick(rng, st), trim)
	windowsOn(m, rng, wing, s > 0 and "R" or "L", { 0 }, 5, 3, 3.8, trim, st)
	windowsOn(m, rng, vol, s > 0 and "L" or "R", { 0 }, 5, 3.4, 3.8, trim, st)
	windowsOn(m, rng, vol, "B", { -7, 6 }, 5, 3, 3.6, trim, st)
	local step = H.stoop(m, rng, dx, -D / 2, 6)
	-- carport on the other side: rusty roof on posts
	local cpx = -s * (W / 2 + 6.5)
	for _, pz in ipairs({ -D / 2 - 6, D / 2 - 2 }) do
		P(m, "CarportPost", V(0.6, 8, 0.6), CF(cpx - s * 5.5, 4, pz), rgb(110, 106, 100), M.CorrodedMetal)
	end
	H.skillion(m, rng, CF(-s * W / 2, 8.8, -4) * CFrame.Angles(0, s * math.pi / 2, 0), D + 8, 12.5, 1.2)
	if rng:NextNumber() < 0.5 then H.aerial(m, rng, s * 4, Hh + 4.5, 0) end
	return { door = step, W = W + 26, D = D, front = -D / 2 - 9, back = D / 2, carport = V(cpx, 0, -4) }
end

---------------------------------------------------------------- yard junk (world-snapped to the ground)
local function groundY(m, x, z)
	local b = m._B.Value
	local w = b * V(x, 0, z)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("Baseplate") }
	local h = workspace:Raycast(V(w.X, w.Y + 40, w.Z), V(0, -80, 0), rp)
	return (h and h.Position.Y or 0) - b.Y
end
H.groundY = groundY

local J = {}
H.JUNK = J
function J.car(m, rng, x, z, yaw)
	local y = groundY(m, x, z)
	local c = pick(rng, { rgb(120, 70, 50), rgb(96, 104, 110), rgb(140, 120, 80), rgb(80, 96, 80), rgb(130, 60, 50), rgb(150, 146, 136) })
	local f = CF(x, y, z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(rng:NextNumber(-2, 2)), 0, math.rad(rng:NextNumber(-3, 3)))
	P(m, "WreckBody", V(6.4, 2.4, 13.5), f * CF(0, 2.6, 0), c, M.SmoothPlastic, { solid = true, shadow = true })
	P(m, "WreckRust", V(6.5, 1.0, 12), f * CF(0, 1.9, 0.4), rgb(118, 72, 44), M.CorrodedMetal)
	P(m, "WreckCabin", V(5.8, 2.2, 6.6), f * CF(0, 4.9, 1.2), shade(c, 0.95), M.SmoothPlastic, { shadow = true })
	P(m, "WreckGlass", V(5.9, 1.3, 6.2), f * CF(0, 5.0, 1.2), rgb(26, 28, 30), M.Glass)
	P(m, "WreckHood", V(5.6, 0.3, 4.4), f * CF(0, 4.2, -4.6) * CFrame.Angles(math.rad(-rng:NextNumber(0, 35)), 0, 0) * CF(0, 0, -0.4), shade(c, 0.9), M.SmoothPlastic)
	for _, bz in ipairs({ -4.2, 4.2 }) do
		P(m, "Blocks", V(5, 1.5, 1.6), f * CF(0, 0.7, bz), rgb(130, 126, 118), M.Concrete)
	end
	if rng:NextNumber() < 0.6 then
		P(m, "OldWheel", V(1, 2.8, 2.8), f * CF(4.6, 0.5, -3) * CFrame.Angles(0, 0, math.pi / 2), rgb(28, 28, 28), M.Rubber, { shape = "cyl" })
	end
end
function J.tyres(m, rng, x, z)
	local y = groundY(m, x, z)
	for i = 1, rng:NextInteger(2, 5) do
		P(m, "Tyre", V(1.1, 3.2, 3.2), CF(x + rng:NextNumber(-0.3, 0.3), y + 0.55 + (i - 1) * 1.1, z + rng:NextNumber(-0.3, 0.3)) * CFrame.Angles(0, 0, math.pi / 2 + math.rad(rng:NextNumber(-6, 6))), rgb(30, 30, 30), M.Rubber, { shape = "cyl" })
	end
end
function J.drums(m, rng, x, z)
	for i = 1, rng:NextInteger(1, 3) do
		local dx, dz = x + rng:NextNumber(-2.5, 2.5), z + rng:NextNumber(-2.5, 2.5)
		local y = groundY(m, dx, dz)
		local c = pick(rng, { rgb(130, 76, 48), rgb(70, 90, 120), rgb(90, 100, 70), rgb(150, 120, 60) })
		if rng:NextNumber() < 0.3 then
			P(m, "Drum", V(3.2, 2.2, 2.2), CF(dx, y + 1.0, dz) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), c, M.CorrodedMetal, { shape = "cyl" })
		else
			P(m, "Drum", V(3.2, 2.2, 2.2), CF(dx, y + 1.6, dz) * CFrame.Angles(0, 0, math.pi / 2), c, M.CorrodedMetal, { shape = "cyl" })
		end
	end
end
function J.bush(m, rng, x, z)
	local y = groundY(m, x, z)
	for i = 1, rng:NextInteger(1, 3) do
		local s = rng:NextNumber(3, 6.5)
		P(m, "Bush", V(s, s * 0.8, s), CF(x + rng:NextNumber(-2, 2), y + s * 0.22, z + rng:NextNumber(-2, 2)), pick(rng, { rgb(84, 108, 56), rgb(102, 116, 60), rgb(74, 94, 52), rgb(116, 118, 70) }), M.Grass, { shape = "ball" })
	end
end
function J.deadTree(m, rng, x, z)
	local y = groundY(m, x, z)
	local h = rng:NextNumber(11, 16)
	local c = rgb(96, 86, 74)
	P(m, "DeadTrunk", V(1.4, h, 1.4), CF(x, y + h / 2 - 0.5, z) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-4, 4))), c, M.Wood, { solid = true, shadow = true })
	for i = 1, rng:NextInteger(2, 4) do
		local bl = rng:NextNumber(4, 7)
		P(m, "DeadBranch", V(0.6, bl, 0.6), CF(x, y + h * rng:NextNumber(0.55, 0.9), z) * CFrame.Angles(0, rng:NextNumber(0, 6.3), math.rad(rng:NextNumber(30, 60))) * CF(0, bl / 2, 0), c, M.Wood, { shadow = true })
	end
end
function J.washing(m, rng, x, z, yaw)
	local f = CF(x, 0, z) * CFrame.Angles(0, yaw, 0)
	local L = 12
	for _, s in ipairs({ -1, 1 }) do
		local p = f * V(s * L / 2, 0, 0)
		local y = groundY(m, p.X, p.Z)
		P(m, "LinePost", V(0.4, 7, 0.4), CF(p.X, y + 3.2, p.Z), rgb(110, 104, 96), M.Metal)
	end
	local y = groundY(m, x, z)
	P(m, "Line", V(L, 0.08, 0.08), f * CF(0, y + 6.4, 0), rgb(200, 200, 190), M.SmoothPlastic)
	for i = 1, rng:NextInteger(2, 4) do
		local cw = rng:NextNumber(1.4, 2.6)
		P(m, "Cloth", V(cw, rng:NextNumber(1.6, 2.8), 0.08), f * CF(-L / 2 + 1.5 + i * 2.4, y + 5.3, 0) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-5, 5))), pick(rng, { rgb(190, 180, 160), rgb(120, 140, 170), rgb(170, 90, 80), rgb(210, 205, 195), rgb(110, 130, 100) }), M.Fabric)
	end
end
function J.tank(m, rng, x, z)
	local y = groundY(m, x, z)
	P(m, "TankStand", V(5.2, 3, 5.2), CF(x, y + 1.3, z), rgb(96, 88, 78), M.WoodPlanks, { solid = true })
	P(m, "WaterTank", V(6, 5, 5), CF(x, y + 5.8, z) * CFrame.Angles(0, 0, math.pi / 2), pick(rng, H.RUST), M.CorrodedMetal, { shape = "cyl", solid = true, shadow = true })
	P(m, "TankLid", V(0.4, 4, 4), CF(x, y + 8.9, z) * CFrame.Angles(0, 0, math.pi / 2), rgb(110, 100, 90), M.CorrodedMetal, { shape = "cyl" })
end
function J.pallets(m, rng, x, z)
	local y = groundY(m, x, z)
	local r = rng:NextNumber(0, 3)
	for i = 1, rng:NextInteger(2, 4) do
		P(m, "Pallet", V(4, 0.55, 4), CF(x, y + 0.3 + (i - 1) * 0.6, z) * CFrame.Angles(0, r + rng:NextNumber(-0.2, 0.2), 0), shade(H.WOOD, rng:NextNumber(0.8, 1.05)), M.WoodPlanks)
	end
end
function J.bathtub(m, rng, x, z)
	local y = groundY(m, x, z)
	local f = CF(x, y, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0)
	P(m, "Tub", V(2.8, 1.8, 5.4), f * CF(0, 1, 0), rgb(200, 196, 184), M.SmoothPlastic)
	P(m, "TubDirt", V(2.2, 0.1, 4.8), f * CF(0, 1.92, 0), rgb(86, 76, 60), M.Ground)
end
function J.mailbox(m, rng, x, z)
	local y = groundY(m, x, z)
	local f = CF(x, y, z) * CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), 0, math.rad(rng:NextNumber(-10, 10)))
	P(m, "MailPost", V(0.4, 4, 0.4), f * CF(0, 2, 0), H.OLDWOOD, M.Wood)
	P(m, "Mailbox", V(1.2, 1.2, 2), f * CF(0, 4.4, 0), pick(rng, { rgb(120, 110, 100), rgb(130, 70, 50), rgb(80, 90, 90) }), M.CorrodedMetal)
end

-- fences: wooden post-and-rail along the front (gate gap at the path), rusty tin panels round the back
function H.fence(m, rng, x0, x1, z, gateX)
	local posts = {}
	for x = x0, x1, 6 do
		if not (gateX and math.abs(x - gateX) < 3.5) then
			local y = groundY(m, x, z)
			local lean = rng:NextNumber() < 0.15 and math.rad(rng:NextNumber(8, 16)) or 0
			P(m, "FencePost", V(0.6, 4.4, 0.6), CF(x, y + 1.8, z) * CFrame.Angles(lean, 0, 0), H.OLDWOOD, M.Wood)
			posts[#posts + 1] = { x = x, y = y }
		else
			posts[#posts + 1] = false
		end
	end
	for i = 1, #posts - 1 do
		local a, b = posts[i], posts[i + 1]
		if a and b then
			for _, h in ipairs({ 1.4, 3.2 }) do
				local r = rng:NextNumber()
				if r < 0.12 then
					-- one end dropped to the ground
					local pA, pB = V(a.x, a.y + h, z), V(b.x, b.y + 0.3, z)
					P(m, "FenceRail", V((pB - pA).Magnitude, 0.4, 0.25), CFrame.lookAt((pA + pB) / 2, pB) * CFrame.Angles(0, math.pi / 2, 0), H.OLDWOOD, M.Wood)
				elseif r > 0.18 then
					local pA, pB = V(a.x, a.y + h, z), V(b.x, b.y + h, z)
					P(m, "FenceRail", V((pB - pA).Magnitude, 0.4, 0.25), CFrame.lookAt((pA + pB) / 2, pB) * CFrame.Angles(0, math.pi / 2, 0), H.OLDWOOD, M.Wood)
				end
			end
		end
	end
end

function H.tinFence(m, rng, pA, pB)
	local d = pB - pA
	local L = d.Magnitude
	local n = math.floor(L / 4)
	local dir = d.Unit
	for i = 0, n - 1 do
		if rng:NextNumber() > 0.14 then
			local c = pA + dir * (i * 4 + 2)
			local y = groundY(m, c.X, c.Z)
			local h = rng:NextNumber(5.4, 6.6)
			local lean = rng:NextNumber() < 0.2 and math.rad(rng:NextNumber(-12, 12)) or math.rad(rng:NextNumber(-2, 2))
			local grey = rng:NextNumber() < 0.3
			P(m, "TinPanel", V(4.1, h, 0.2), CFrame.lookAt(V(c.X, y + h / 2 - 0.4, c.Z), V(c.X, y + h / 2 - 0.4, c.Z) + V(-dir.Z, 0, dir.X)) * CFrame.Angles(lean, 0, 0), grey and pick(rng, { rgb(96, 92, 88), rgb(84, 80, 78) }) or pick(rng, H.RUST), grey and M.Slate or M.CorrodedMetal, { solid = true })
		end
	end
end

-- the whole yard round a house. info from the type builder.
function H.yard(m, rng, info, decay)
	local hw = info.W / 2 + rng:NextNumber(6, 10)
	local zf = info.front - rng:NextNumber(3, 6)
	local zb = info.back + rng:NextNumber(10, 16)
	if rng:NextNumber() < 0.75 then H.fence(m, rng, -hw, hw, zf, info.door.X) end
	if rng:NextNumber() < 0.7 then
		H.tinFence(m, rng, V(-hw, 0, zb), V(hw, 0, zb))
		local s = rng:NextNumber() < 0.5 and -1 or 1
		H.tinFence(m, rng, V(s * hw, 0, zb), V(s * hw, 0, info.back - 2))
	end
	J.mailbox(m, rng, info.door.X + 3.5, zf - 1)
	-- spots for junk, away from the house and the path
	local spots = {
		{ x = -hw + 4, z = zb - 5 }, { x = hw - 4, z = zb - 5 }, { x = 0, z = zb - 5 },
		{ x = -hw + 3.5, z = (zf + info.front) / 2 }, { x = hw - 3.5, z = (zf + info.front) / 2 },
		{ x = -hw + 3, z = 0 }, { x = hw - 3, z = 0 },
	}
	local used = {}
	local function spot()
		for _ = 1, 10 do
			local i = rng:NextInteger(1, #spots)
			if not used[i] then used[i] = true; return spots[i] end
		end
	end
	-- an old car first (its side's front spot is then taken)
	if info.carport and rng:NextNumber() < 0.8 then
		J.car(m, rng, info.carport.X, info.carport.Z, rng:NextNumber(-0.1, 0.1))
	elseif rng:NextNumber() < 0.35 + decay * 0.3 then
		local s = rng:NextNumber() < 0.5 and -1 or 1
		local cx = s * math.min(info.W / 2 + 6, hw - 4)
		J.car(m, rng, cx, (zf + info.front) / 2 - 1, rng:NextNumber(-0.4, 0.4) + math.pi / 2)
		used[s < 0 and 4 or 5] = true
		used[s < 0 and 6 or 7] = true
	end
	local list = { "tyres", "drums", "bush", "bush", "deadTree", "washing", "tank", "pallets", "bathtub" }
	local n = math.floor(2 + decay * 3 + rng:NextNumber() * 1.5)
	for i = 1, n do
		local s = spot()
		if not s then break end
		local k = pick(rng, list)
		if k == "washing" or k == "tank" then
			if s.z > info.back then
				if k == "washing" then J.washing(m, rng, s.x * 0.4, s.z, 0) else J.tank(m, rng, s.x, s.z) end
			else
				J.bush(m, rng, s.x, s.z)
			end
		else
			J[k](m, rng, s.x, s.z)
		end
	end
	return { hw = hw, zf = zf, zb = zb }
end

-- worn bare earth: repaint grass cells near the surface (only grass, so roads are never touched)
function H.dirtPatch(rng, wx, wy, wz, r)
	local T = workspace.Terrain
	local reg = Region3.new(V(wx - r, wy - 10, wz - r), V(wx + r, wy + 10, wz + r)):ExpandToGrid(4)
	local mats, occ = T:ReadVoxels(reg, 4)
	local x0 = reg.CFrame.Position.X - reg.Size.X / 2
	local z0 = reg.CFrame.Position.Z - reg.Size.Z / 2
	local changed = false
	local ph = rng:NextNumber(0, 6.28)
	for i = 1, mats.Size.X do
		for k = 1, mats.Size.Z do
			local dx, dz = x0 + (i - 0.5) * 4 - wx, z0 + (k - 0.5) * 4 - wz
			local a = math.atan2(dz, dx)
			local rr = r * (0.75 + 0.25 * math.sin(a * 3 + ph))
			if dx * dx + dz * dz < rr * rr then
				for j = mats.Size.Y, 1, -1 do
					local mt = mats[i][j][k]
					if occ[i][j][k] > 0 and (mt == M.Grass or mt == M.LeafyGrass) then
						mats[i][j][k] = (rng:NextNumber() < 0.25) and M.Mud or M.Ground
						changed = true
					end
					if occ[i][j][k] > 0.5 then break end
				end
			end
		end
	end
	if changed then T:WriteVoxels(reg, 4, mats, occ) end
end

-- build one house. cf = ground point at the door side, LookVector = towards the road
function H.build(kind, seed, cf, decay, parent, name)
	local rng = Random.new(seed)
	local m = newModel(name or ("House_" .. kind), cf)
	m.Parent = parent
	local info = H.TYPES[kind](m, rng, decay)
	local y = H.yard(m, rng, info, decay)
	-- trodden earth in front of the door and round the back
	local dp = cf * V(info.door.X, 0, (info.front + y.zf) / 2)
	H.dirtPatch(rng, dp.X, cf.Y, dp.Z, rng:NextNumber(7, 11))
	if rng:NextNumber() < 0.7 then
		local bp = cf * V(rng:NextNumber(-y.hw / 2, y.hw / 2), 0, (info.back + y.zb) / 2)
		H.dirtPatch(rng, bp.X, cf.Y, bp.Z, rng:NextNumber(8, 13))
	end
	m._B:Destroy()
	m:SetAttribute("_base", nil)
	m:SetAttribute("Kind", kind)
	m:SetAttribute("Decay", math.floor(decay * 100) / 100)
	local door = cf * info.door
	m:SetAttribute("DoorPoint", door)
	local pc = 0
	for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then pc += 1 end end
	return m, info, y, pc
end

---------------------------------------------------------------- scatter along the Rustvale roads
-- (creator 25 Nov 21:16: "make sure that the houses are not on the road")
-- house-local extents before building: W (incl. lean-to / carport), D, front z, back z
H.EXT = {
	shack = { W = 19, front = -14, back = 7, D = 14 },
	cottage = { W = 30, front = -21, back = 10, D = 20 },
	farmhouse = { W = 43, front = -20, back = 10, D = 20 },
	shotgun = { W = 14, front = -27, back = 17, D = 34 },
	brickpair = { W = 34, front = -16, back = 9, D = 18 },
	bungalow = { W = 54, front = -18, back = 8, D = 16 },
}
H.STREETS = {
	Rust_MainRoad = "Rustvale Road", Rust_BridgeRoad = "Ironbridge Road", Rust_BackRoad = "Back Lane",
	Rust_LaneWest = "Cinder Lane", Rust_LaneSouth = "Tanners Lane", Rust_LaneEast = "Gravel Lane", Rust_HillLane = "Hill Lane",
}
-- places kept free for other things (scrapyard, trailer park, dirt track, bridge ends, quarry, Hill 1 top, the entrance)
H.KEEP = {
	{ box = { 2830, -3720, 3130, -3480 } }, { box = { 2900, -2180, 3160, -1920 } }, { box = { 2980, -1520, 3320, -1280 } },
	{ box = { 2150, -2720, 2600, -2560 } },
	{ c = V(1330, 0, -2470), r = 115 }, { c = V(1450, 0, -3650), r = 150 }, { c = V(884, 0, -1465), r = 80 },
}

local function keepOut(x, z)
	for _, k in ipairs(H.KEEP) do
		if k.box then
			if x > k.box[1] and x < k.box[3] and z > k.box[2] and z < k.box[4] then return true end
		elseif (V(x, 0, z) - k.c).Magnitude < k.r then return true end
	end
	return false
end

-- the yard box of a house (fence to back fence), in world space: CFrame + size
function H.yardBox(cf, e, pad)
	pad = pad or 0
	local z0, z1 = e.front - 6 - pad, e.back + 16 + pad
	local hw = e.W / 2 + 10 + pad
	return cf * CF(0, 6, (z0 + z1) / 2), V(hw * 2, 40, z1 - z0)
end

-- true if the box touches any road (road guide pieces + every sample of every Rustvale road, with its width)
function H.roadClash(RV, bcf, bsize, margin)
	margin = margin or 4
	for _, name in ipairs(RV.MR.order) do
		local def = RV.MR.roads[name]
		for _, s in ipairs(def.S) do
			local rel = bcf:PointToObjectSpace(V(s.pos.X, bcf.Y, s.pos.Z))
			local hw = (s.w or def.width) / 2 + margin
			if math.abs(rel.X) < bsize.X / 2 + hw and math.abs(rel.Z) < bsize.Z / 2 + hw then return name end
		end
	end
	-- any other road piece in the world (highway, ramps, junctions)
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { workspace.Roads }
	local hits = workspace:GetPartBoundsInBox(bcf, bsize + V(margin * 2, 0, margin * 2), op)
	if #hits > 0 then return hits[1]:GetFullName() end
	return nil
end

function H.scatter(RV, seed, parent, opt)
	opt = opt or {}
	local rng = Random.new(seed)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("Baseplate") }
	local function gy(x, z)
		local h = workspace:Raycast(V(x, 300, z), V(0, -400, 0), rp)
		return h and h.Position.Y or 0, h and h.Material or M.Air
	end
	local placed = {} -- { cf, e }
	local addrs = {}
	local numbers = {}
	local weights = { "shack", "shack", "shack", "cottage", "cottage", "cottage", "shotgun", "shotgun", "shotgun", "bungalow", "bungalow", "farmhouse", "farmhouse", "brickpair", "brickpair" }
	local stats = { tried = 0, road = 0, other = 0, steep = 0, keep = 0, built = 0, parts = 0 }
	local roads = opt.roads or { "Rust_MainRoad", "Rust_LaneWest", "Rust_LaneSouth", "Rust_LaneEast", "Rust_HillLane", "Rust_BackRoad", "Rust_BridgeRoad" }
	for _, rname in ipairs(roads) do
		local def = RV.MR.roads[rname]
		local S = def.S
		local L = def.length
		local d = rng:NextNumber(25, 60)
		local clumpLeft, side = 0, 1
		while d < L - 25 do
			-- nearest sample
			local s
			for _, q in ipairs(S) do if q.dist >= d then s = q; break end end
			if not s then break end
			if clumpLeft <= 0 then
				clumpLeft = (rng:NextNumber() < 0.25) and 1 or rng:NextInteger(2, 6)
				side = rng:NextNumber() < 0.5 and -1 or 1
			elseif rng:NextNumber() < 0.3 then
				side = -side
			end
			local ok = false
			for attempt = 1, 4 do
				local kind = pick(rng, weights)
				local e = H.EXT[kind]
				local n = V(-s.tan.Z, 0, s.tan.X) * side
				local w = s.w or def.width
				local off = w / 2 + 5 + (-(e.front - 6)) + rng:NextNumber(1, 7)
				local c = V(s.pos.X, 0, s.pos.Z) + n * off + s.tan * rng:NextNumber(-6, 6)
				stats.tried += 1
				if keepOut(c.X, c.Z) or (RV.hwDist and RV.hwDist(c.X, c.Z) < 90) or (RV.inDist and RV.inDist(c.X, c.Z) < 25) then
					stats.keep += 1
				else
					local face = -n
					local yaw = math.atan2(-face.X, -face.Z) + math.rad(rng:NextNumber(-11, 11))
					local cf0 = CF(c) * CFrame.Angles(0, yaw, 0)
					-- ground under the house + porch
					local lo, hi = 1e9, -1e9
					local wet = false
					for _, fx in ipairs({ -0.5, 0, 0.5 }) do
						for _, fz in ipairs({ 0, 0.5, 1 }) do
							local p = cf0 * V(fx * math.min(e.W, 34), 0, e.front + fz * (e.back - e.front))
							local y, mt = gy(p.X, p.Z)
							if mt == M.Water or mt == M.Asphalt then wet = true end
							lo, hi = math.min(lo, y), math.max(hi, y)
						end
					end
					if wet or hi - lo > 5.5 then
						stats.steep += 1
					else
						local cf = CF(c.X, hi + 0.7, c.Z) * CFrame.Angles(0, yaw, 0)
						local bcf, bsize = H.yardBox(cf, e)
						local clash = H.roadClash(RV, bcf, bsize, 4)
						if clash then
							stats.road += 1
						else
							local hitHouse = false
							for _, pl in ipairs(placed) do
								-- yards may touch, houses may not: compare yard boxes shrunk a little
								local acf, asz = H.yardBox(pl.cf, pl.e, -4)
								local rel = acf:PointToObjectSpace(bcf.Position)
								local r1 = math.max(asz.X, asz.Z) / 2
								local r2 = math.max(bsize.X, bsize.Z) / 2 - 4
								if (V(rel.X, 0, rel.Z)).Magnitude < (r1 + r2) * 0.82 then hitHouse = true; break end
							end
							-- anything solid already there (walls, other builds)
							if not hitHouse then
								local op = OverlapParams.new()
								op.FilterType = Enum.RaycastFilterType.Exclude
								op.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("Baseplate"), parent }
								for _, p in ipairs(workspace:GetPartBoundsInBox(bcf, bsize, op)) do
									if p.CanCollide and p.Transparency < 1 then hitHouse = true; break end
								end
							end
							if hitHouse then
								stats.other += 1
							else
								local street = H.STREETS[rname] or rname
								numbers[street] = numbers[street] or { [-1] = -1, [1] = 0 }
								numbers[street][side] += 2
								local num = numbers[street][side]
								local decay = math.clamp(rng:NextNumber() ^ 0.7, 0.15, 1)
								local name = string.format("%s_%d", street:gsub(" ", ""), num)
								local m, info, yd, pc = H.build(kind, seed * 1000 + #placed + 1, cf, decay, parent, name)
								m:SetAttribute("Address", num .. " " .. street)
								m:SetAttribute("Road", rname)
								table.insert(placed, { cf = cf, e = e, m = m })
								-- delivery stop: on the road, on the house's side
								local stop = V(s.pos.X, s.y + 3, s.pos.Z) + n * (w / 4)
								local door = m:GetAttribute("DoorPoint")
								table.insert(addrs, { name = num .. " " .. street, kind = "home", village = "Rustvale", p = stop, h = door + V(0, 3, 0) })
								stats.built += 1
								stats.parts += pc
								ok = true
								task.wait()
								break
							end
						end
					end
				end
			end
			if ok then
				clumpLeft -= 1
				d += (clumpLeft > 0) and rng:NextNumber(40, 58) or rng:NextNumber(130, 260)
			else
				d += rng:NextNumber(20, 35)
			end
		end
	end
	return placed, addrs, stats
end

-- final check after building: no part of any house (incl. yard junk and fences) over a road
function H.verify(RV, folder)
	local bad = {}
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain }
	for _, m in ipairs(folder:GetChildren()) do
		local found
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then
				-- road guide pieces near this part
				local op = OverlapParams.new()
				op.FilterType = Enum.RaycastFilterType.Include
				op.FilterDescendantsInstances = { workspace.Roads }
				local hits = workspace:GetPartBoundsInBox(p.CFrame, p.Size + V(4, 30, 4), op)
				if #hits > 0 then found = p.Name .. " near " .. hits[1].Parent.Name; break end
				local h = workspace:Raycast(p.Position + V(0, 20, 0), V(0, -60, 0), rp)
				if h and h.Material == M.Asphalt then found = p.Name .. " over asphalt"; break end
			end
		end
		if found then table.insert(bad, m.Name .. ": " .. found) end
	end
	return bad
end

return H
