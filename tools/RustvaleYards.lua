-- Rustvale yards kit (25 Nov): warehouses, shipping containers, cranes, scrap piles, sheds, small places, stunt ramps.
-- Uses DevTools.RustvaleHouses (H) for parts and junk. Local frame like the houses: origin on the ground, the front
-- (doors / yard opening) faces -Z = the CFrame's LookVector.
local Y = {}
local V, CF = Vector3.new, CFrame.new
local M = Enum.Material
local rgb = Color3.fromRGB
local H, P, pick, shade

function Y.init(houses)
	H = houses
	P, pick, shade = H.P, H.pick, H.shade
end

Y.CONTAINER = { rgb(150, 66, 52), rgb(56, 86, 120), rgb(62, 104, 74), rgb(176, 112, 52), rgb(120, 120, 116), rgb(150, 132, 70), rgb(92, 60, 70) }

-- one shipping container (L = 20 or 40), standing on its bottom at cf
function Y.container(m, rng, cf, L, col)
	local c = col or pick(rng, Y.CONTAINER)
	c = shade(c, rng:NextNumber(0.8, 1.0))
	local W, Hh = 8, 8.5
	P(m, "Container", V(W, Hh, L), cf * CF(0, Hh / 2, 0), c, M.SmoothPlastic, { solid = true, shadow = true })
	-- ribs along the sides
	for i = -L / 2 + 2, L / 2 - 2, (L > 30) and 4 or 3 do
		for _, s in ipairs({ -1, 1 }) do
			P(m, "Rib", V(0.25, Hh - 1, 0.9), cf * CF(s * (W / 2 + 0.05), Hh / 2, i), shade(c, 0.86), M.SmoothPlastic)
		end
	end
	-- door end: two doors, locking bars
	local e = cf * CF(0, Hh / 2, -L / 2 - 0.08)
	P(m, "DoorLine", V(0.2, Hh - 0.8, 0.1), e, shade(c, 0.6), M.SmoothPlastic)
	for _, x in ipairs({ -2.8, -1.2, 1.2, 2.8 }) do
		P(m, "LockBar", V(0.2, Hh - 1, 0.25), e * CF(x, 0, -0.1), rgb(70, 66, 60), M.CorrodedMetal)
	end
	-- rust: a patch and a run along the bottom
	P(m, "Rust", V(W + 0.1, 0.9, L * rng:NextNumber(0.4, 0.9)), cf * CF(0, 0.5, rng:NextNumber(-L / 6, L / 6)), rgb(110, 70, 44), M.CorrodedMetal)
	if rng:NextNumber() < 0.7 then
		local s = rng:NextNumber() < 0.5 and -1 or 1
		P(m, "Rust", V(0.1, rng:NextNumber(2, 5), rng:NextNumber(3, 7)), cf * CF(s * (W / 2 + 0.12), rng:NextNumber(3, 6), rng:NextNumber(-L / 3, L / 3)), rgb(110, 70, 44), M.CorrodedMetal)
	end
	return Hh
end

-- a stack: rows x cols x random heights; returns the top height of each column
function Y.stack(m, rng, cf, rows, maxH, L)
	local tops = {}
	for r = 0, rows - 1 do
		local h = rng:NextInteger(1, maxH)
		for k = 0, h - 1 do
			local skew = CFrame.Angles(0, math.rad(rng:NextNumber(-4, 4)), 0) * CF(rng:NextNumber(-0.6, 0.6), 0, rng:NextNumber(-1.2, 1.2))
			Y.container(m, rng, cf * CF((r - (rows - 1) / 2) * 8.4, k * 8.5, 0) * skew, L or ((rng:NextNumber() < 0.5) and 40 or 20))
		end
		tops[#tops + 1] = h * 8.5
	end
	return tops
end

-- a big rusty corrugated warehouse with roller doors and a loading apron
function Y.warehouse(m, rng, cf, W, D, Hh)
	local wall = pick(rng, { rgb(108, 74, 54), rgb(96, 92, 88), rgb(120, 112, 98), rgb(84, 90, 96) })
	local rusty = rng:NextNumber() < 0.5
	local wm = rusty and M.CorrodedMetal or M.Slate
	P(m, "Shed", V(W, Hh, D), cf * CF(0, Hh / 2, 0), wall, wm, { solid = true, shadow = true })
	P(m, "Plinth", V(W + 0.4, 9, D + 0.4), cf * CF(0, -4.2, 0), H.FOUND, M.Concrete, { solid = true })
	-- vertical cladding lines
	for x = -W / 2 + 3, W / 2 - 3, 3 do
		if rng:NextNumber() < 0.55 then
			P(m, "Clad", V(0.3, Hh - 0.4, 0.12), cf * CF(x, Hh / 2, -D / 2 - 0.06), shade(wall, 0.82), wm)
		end
	end
	-- patched panels in another colour
	for i = 1, rng:NextInteger(2, 4) do
		local s = pick(rng, { -1, 1 })
		local pw, ph = rng:NextNumber(3, 7), rng:NextNumber(4, Hh - 3)
		P(m, "Patch", V(0.15, ph, pw), cf * CF(s * (W / 2 + 0.08), ph / 2 + rng:NextNumber(0, Hh - ph), rng:NextNumber(-D / 2 + pw, D / 2 - pw)), rusty and rgb(96, 92, 88) or rgb(112, 74, 50), rusty and M.Slate or M.CorrodedMetal)
	end
	-- low gable roof
	H.gable(m, rng, cf * CF(0, Hh, 0), D, W, D * 0.14, { attic = wall, atticMat = wm, over = 1, overEnd = 0.8, streaks = true })
	-- roller doors on the front
	local nd = W > 44 and 2 or 1
	for i = 1, nd do
		local x = (nd == 1) and rng:NextNumber(-W / 6, W / 6) or (i == 1 and -W / 4 or W / 4)
		local dw, dh = 14, math.min(14, Hh - 3)
		local open = rng:NextNumber()
		P(m, "DoorFrame", V(dw + 1.4, dh + 1, 0.4), cf * CF(x, dh / 2 + 0.3, -D / 2 - 0.15), rgb(70, 70, 68), M.Slate)
		if open < 0.3 then
			-- half open: dark inside below
			P(m, "Dark", V(dw, dh * 0.45, 0.3), cf * CF(x, dh * 0.225, -D / 2 - 0.25), rgb(18, 18, 18), M.SmoothPlastic)
			P(m, "Roller", V(dw, dh * 0.55, 0.3), cf * CF(x, dh * 0.725, -D / 2 - 0.3), rgb(128, 126, 118), M.DiamondPlate)
		else
			P(m, "Roller", V(dw, dh, 0.3), cf * CF(x, dh / 2, -D / 2 - 0.3), pick(rng, { rgb(128, 126, 118), rgb(110, 76, 54), rgb(90, 100, 110) }), open < 0.6 and M.DiamondPlate or M.CorrodedMetal)
		end
		for yy = 2, dh - 1, 2.2 do
			P(m, "RollerLine", V(dw, 0.12, 0.1), cf * CF(x, yy, -D / 2 - 0.5), rgb(80, 78, 72), M.SmoothPlastic)
		end
	end
	-- small door and a row of high dirty windows
	H.door(m, rng, CF(0, 0, 0) * cf * CF(W / 2 - 4, 0, -D / 2) , rgb(150, 146, 136), { w = 3.4, h = 7 })
	for x = -W / 2 + 5, W / 2 - 5, 7 do
		for _, s in ipairs({ -1, 1 }) do
			if rng:NextNumber() < 0.7 then
				local st = pick(rng, { "dirty", "dirty", "broken", "boarded" })
				local fr = cf * CF(s * W / 2, Hh - 3, x) * CFrame.Angles(0, -s * math.pi / 2, 0)
				H.window(m, rng, fr, 4, 2.2, st, rgb(90, 88, 84))
			end
		end
	end
	-- concrete apron in front (cracked: 3 slabs at slightly different tilts)
	for i = -1, 1 do
		local aw = W / 3
		P(m, "Apron", V(aw - 0.3, 1, 16), cf * CF(i * aw, -0.42, -D / 2 - 8) * CFrame.Angles(math.rad(rng:NextNumber(-0.6, 0.6)), 0, math.rad(rng:NextNumber(-0.5, 0.5))), shade(rgb(150, 146, 136), rng:NextNumber(0.85, 1)), M.Concrete, { solid = true })
	end
	return { W = W, D = D }
end

-- a rusty tower crane (looks only). h = mast height, jib length L
function Y.crane(m, rng, cf, h, L, jibYaw)
	local c = pick(rng, { rgb(176, 136, 56), rgb(150, 92, 52), rgb(160, 150, 120) })
	local mat = M.CorrodedMetal
	local s = 2.2
	P(m, "CraneBase", V(9, 2, 9), cf * CF(0, 0.6, 0), rgb(130, 126, 118), M.Concrete, { solid = true })
	for _, a in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
		P(m, "MastLeg", V(0.7, h, 0.7), cf * CF(a[1] * s, h / 2 + 1.5, a[2] * s), c, mat, { solid = true, shadow = true })
	end
	for y = 4, h, 6 do
		for k, rot in ipairs({ 0, math.pi / 2, math.pi, 3 * math.pi / 2 }) do
			local f = cf * CFrame.Angles(0, rot, 0) * CF(0, y + 1.5, -s)
			P(m, "MastTie", V(2 * s, 0.35, 0.35), f, c, mat)
			P(m, "MastBrace", V(0.3, 0.3, math.sqrt((2 * s) ^ 2 + 36)), f * CF(0, 3, 0) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.atan2(6, 2 * s), 0, 0), c, mat)
		end
	end
	local yaw = CFrame.Angles(0, jibYaw or rng:NextNumber(0, 6.28), 0)
	local top = cf * CF(0, h + 1.5, 0) * yaw
	P(m, "Slew", V(6, 2, 6), top * CF(0, 1, 0), c, mat, { solid = true })
	P(m, "Cab", V(3.6, 3.4, 3.6), top * CF(3.6, 1.2, -2.6), rgb(170, 166, 150), M.SmoothPlastic)
	P(m, "CabGlass", V(3.7, 1.6, 3.7), top * CF(3.6, 1.8, -2.6), rgb(34, 40, 44), M.Glass)
	-- jib (two chords and ties), counter-jib with weights
	for _, z in ipairs({ -1, 1 }) do
		P(m, "JibChord", V(L, 0.5, 0.5), top * CF(L / 2, 2.4, z * 1.2), c, mat, { shadow = true })
		P(m, "CJibChord", V(L * 0.35, 0.5, 0.5), top * CF(-L * 0.175, 2.4, z * 1.2), c, mat)
	end
	P(m, "JibTop", V(L, 0.4, 0.4), top * CF(L / 2, 4.6, 0), c, mat)
	for x = 3, L - 2, 5 do
		P(m, "JibTie", V(0.3, 2.6, 2.6), top * CF(x, 3.5, 0) * CFrame.Angles(math.pi / 4, 0, 0), c, mat)
	end
	P(m, "Apex", V(1, 9, 1), top * CF(0, 6.5, 0), c, mat)
	local tie = (V(L * 0.7, 0, 0) - V(0, 9, 0))
	P(m, "Pendant", V(tie.Magnitude, 0.2, 0.2), top * CF(L * 0.35, 6.5, 0) * CFrame.Angles(0, 0, -math.atan2(9 - 2.4, L * 0.7)), rgb(60, 58, 56), M.Metal)
	for i = 1, 3 do
		P(m, "Counterweight", V(2.4, 3, 3.4), top * CF(-L * 0.3 + i * 2.6, 0.4, 0), rgb(128, 124, 116), M.Concrete, { shadow = true })
	end
	-- trolley, cable and hook
	local hx = rng:NextNumber(L * 0.4, L * 0.9)
	local drop = rng:NextNumber(h * 0.35, h * 0.75)
	P(m, "Trolley", V(2.4, 0.8, 2.4), top * CF(hx, 1.8, 0), rgb(70, 66, 60), mat)
	P(m, "Cable", V(0.15, drop, 0.15), top * CF(hx, 1.6 - drop / 2, 0), rgb(40, 40, 40), M.Metal)
	P(m, "Hook", V(1.4, 1.8, 0.8), top * CF(hx, 0.6 - drop, 0), rgb(176, 136, 56), M.CorrodedMetal)
end

-- a heap of scrap: tyres, drums, twisted sheets, pipes and old car bodies on a dirt mound
function Y.scrap(m, rng, cf, r)
	local gy = function(x, z) return H.groundY(m, x, z) end
	P(m, "Heap", V(r * 1.6, r * 0.5, r * 1.4), cf * CF(0, r * 0.05, 0), rgb(92, 78, 62), M.Ground, { shape = "ball", solid = true })
	for i = 1, math.floor(r * 2.2) do
		local a, d = rng:NextNumber(0, 6.28), rng:NextNumber(0, r * 0.7)
		local x, z = math.cos(a) * d * 0.8, math.sin(a) * d * 0.7
		local y = r * 0.25 * (1 - d / (r * 0.8)) + 0.4
		local rot = CFrame.Angles(rng:NextNumber(-1, 1), rng:NextNumber(0, 6), rng:NextNumber(-1, 1))
		local k = rng:NextInteger(1, 6)
		if k == 1 then
			P(m, "ScrapSheet", V(rng:NextNumber(3, 7), 0.25, rng:NextNumber(2, 5)), cf * CF(x, y, z) * rot, pick(rng, H.RUST), M.CorrodedMetal)
		elseif k == 2 then
			P(m, "ScrapPipe", V(rng:NextNumber(5, 10), 0.8, 0.8), cf * CF(x, y, z) * rot, rgb(96, 80, 66), M.CorrodedMetal, { shape = "cyl" })
		elseif k == 3 then
			P(m, "Tyre", V(1.1, 3.2, 3.2), cf * CF(x, y, z) * rot, rgb(30, 30, 30), M.Rubber, { shape = "cyl" })
		elseif k == 4 then
			P(m, "Drum", V(3.2, 2.2, 2.2), cf * CF(x, y, z) * rot, pick(rng, { rgb(130, 76, 48), rgb(70, 90, 120), rgb(90, 100, 70) }), M.CorrodedMetal, { shape = "cyl" })
		elseif k == 5 then
			P(m, "ScrapPanel", V(rng:NextNumber(4, 7), rng:NextNumber(1.5, 3), 0.3), cf * CF(x, y, z) * rot, pick(rng, Y.CONTAINER), M.SmoothPlastic)
		else
			P(m, "ScrapBeam", V(rng:NextNumber(6, 12), 0.7, 0.7), cf * CF(x, y, z) * rot, rgb(120, 80, 52), M.CorrodedMetal)
		end
	end
	-- a crushed car or two on top
	for i = 1, rng:NextInteger(1, 2) do
		local c = pick(rng, Y.CONTAINER)
		P(m, "CrushedCar", V(6, 2.2, 12), cf * CF(rng:NextNumber(-r / 3, r / 3), r * 0.22 + i * 1.6, rng:NextNumber(-r / 4, r / 4)) * CFrame.Angles(math.rad(rng:NextNumber(-12, 12)), rng:NextNumber(0, 6), math.rad(rng:NextNumber(-10, 10))), shade(c, 0.8), M.CorrodedMetal, { shadow = true })
	end
end

-- a small tin shed
function Y.shed(m, rng, cf, W, D)
	local c = pick(rng, H.RUST)
	P(m, "Shed", V(W, 7, D), cf * CF(0, 3.5, 0), c, M.CorrodedMetal, { solid = true, shadow = true })
	P(m, "Plinth", V(W + 0.3, 6, D + 0.3), cf * CF(0, -2.9, 0), H.FOUND, M.Concrete, { solid = true })
	H.skillion(m, rng, cf * CF(0, 8.4, D / 2 + 0.4) * CFrame.Angles(0, 0, 0), W + 1, D + 1.6, 1.6)
	P(m, "ShedDoor", V(4, 6, 0.3), cf * CF(rng:NextNumber(-W / 4, W / 4), 3, -D / 2 - 0.15), rgb(60, 52, 46), M.Wood)
end

---------------------------------------------------------------- small places
local function signText(part, text, color, font)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 1
	gui.MaxDistance = 400
	gui.Parent = part
	local tl = Instance.new("TextLabel")
	tl.BackgroundTransparency = 1
	tl.Size = UDim2.fromScale(1, 1)
	tl.Text = text
	tl.Font = font or Enum.Font.SourceSansBold
	tl.TextScaled = true
	tl.TextColor3 = color or rgb(232, 222, 196)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.05, 0); pad.PaddingRight = UDim.new(0.05, 0)
	pad.PaddingTop = UDim.new(0.12, 0); pad.PaddingBottom = UDim.new(0.12, 0)
	pad.Parent = tl
	tl.Parent = gui
end
Y.signText = signText

-- a one-storey shop with a flat roof, parapet, shopfront windows, faded awning and a sign board
function Y.shop(m, rng, W, D, name, opt)
	opt = opt or {}
	local Hh = opt.h or 12
	local wc = opt.wall or pick(rng, H.BRICK)
	local vol = { cx = 0, cz = 0, W = W, D = D }
	H.body(m, rng, vol, Hh, wc, M.Brick, rgb(200, 194, 178))
	P(m, "Parapet", V(W + 0.6, 1.6, D + 0.6), CF(0, Hh + 0.8, 0), shade(wc, 0.9), M.Brick, { solid = true })
	P(m, "Coping", V(W + 1, 0.4, D + 1), CF(0, Hh + 1.8, 0), rgb(150, 146, 136), M.Concrete)
	P(m, "FlatRoof", V(W - 0.4, 0.3, D - 0.4), CF(0, Hh + 0.4, 0), rgb(70, 68, 66), M.Slate)
	-- shopfront: a big window either side of the door, a dark band (fascia) above with the sign
	local dx = opt.doorX or rng:NextNumber(-2, 2)
	local fr = H.face(vol, "F", 0, 0)
	H.door(m, rng, H.face(vol, "F", dx, 0), rgb(60, 60, 58), { w = 3.8, h = 7.4, color = rgb(60, 70, 66) })
	local ww = (W / 2 - 3.5)
	for _, s in ipairs({ -1, 1 }) do
		local x = dx + s * (2.4 + ww / 2)
		local state = opt.closed and "boarded" or pick(rng, { "dirty", "glass", "dirty" })
		H.window(m, rng, H.face(vol, "F", x, 4.4), ww - 0.6, 5.6, state, rgb(60, 60, 58))
		if opt.shutter and s == 1 then
			P(m, "Shutter", V(ww, 3.2, 0.3), H.face(vol, "F", x, 5.6) * CF(0, 0, -0.5), rgb(130, 128, 120), M.DiamondPlate)
		end
		if opt.machines then
			for k = 0, math.floor((ww - 2) / 3) - 1 do
				P(m, "MachineDoor", V(0.2, 2.2, 2.2), H.face(vol, "F", x - ww / 2 + 2 + k * 3, 3.4) * CF(0, 0, -0.34) * CFrame.Angles(0, math.pi / 2, 0), rgb(200, 200, 196), M.SmoothPlastic, { shape = "cyl" })
			end
		end
	end
	local fascia = P(m, "Fascia", V(W - 1, 2.6, 0.4), H.face(vol, "F", 0, Hh - 1.7) * CF(0, 0, -0.25), opt.fascia or pick(rng, { rgb(52, 70, 92), rgb(110, 40, 36), rgb(40, 74, 54), rgb(70, 60, 52) }), M.Wood)
	if name then signText(fascia, name, opt.textColor) end
	-- faded striped awning
	if not opt.noAwning then
		local ac = pick(rng, { { rgb(168, 72, 60), rgb(206, 196, 176) }, { rgb(60, 104, 80), rgb(206, 196, 176) }, { rgb(66, 88, 130), rgb(206, 196, 176) } })
		local aw = W - 2
		local n = math.floor(aw / 2)
		for i = 0, n - 1 do
			local x = -aw / 2 + (i + 0.5) * (aw / n)
			P(m, "Awning", V(aw / n, 0.15, 5), CF(x, Hh - 3.9, -D / 2 - 2.3) * CFrame.Angles(math.rad(22), 0, 0), shade(ac[(i % 2) + 1], 0.92), M.Fabric)
		end
		if rng:NextNumber() < 0.5 then -- a torn bit hanging
			P(m, "AwningTear", V(aw / n, 2.2, 0.15), CF(-aw / 2 + aw / n * 1.5, Hh - 5.8, -D / 2 - 4.6) * CFrame.Angles(math.rad(8), 0, 0), shade(ac[1], 0.9), M.Fabric)
		end
	end
	-- pavement strip in front, bins at the side
	P(m, "Pavement", V(W + 6, 1, 7), CF(0, -0.42, -D / 2 - 3.5), rgb(150, 146, 136), M.Concrete, { solid = true })
	for i = 1, 2 do
		P(m, "Bin", V(2.4, 3.4, 2.4), CF(W / 2 + 2, 1.7, -D / 2 + 3 + i * 3), pick(rng, { rgb(46, 60, 48), rgb(40, 40, 44), rgb(70, 60, 52) }), M.Plastic, { solid = true })
	end
	P(m, "BinBag", V(1.8, 1.6, 1.8), CF(W / 2 + 4.2, 0.6, -D / 2 + 5), rgb(26, 26, 28), M.Plastic, { shape = "ball" })
	return { W = W, D = D, front = -D / 2 - 7, back = D / 2, door = V(dx, -1, -D / 2 - 6) }
end

-- a closed-down two-storey pub with a hanging sign
function Y.pub(m, rng, name)
	local W, D, Hh = 30, 22, 20
	local wc = pick(rng, H.BRICK)
	local vol = { cx = 0, cz = 0, W = W, D = D }
	H.body(m, rng, vol, Hh, wc, M.Brick, rgb(200, 194, 178))
	P(m, "Band", V(W + 0.3, 1, D + 0.3), CF(0, 10.5, 0), rgb(40, 40, 42), M.Wood)
	H.gable(m, rng, CF(0, Hh, 0), D, W, 7, { attic = shade(wc, 0.95), atticMat = M.Brick, look = H.ROOFS[2] })
	H.chimney(m, rng, -W / 2 + 2, 0, Hh - 1, Hh + 10)
	H.chimney(m, rng, W / 2 - 2, 0, Hh - 1, Hh + 10)
	H.door(m, rng, H.face(vol, "F", 0, 0), rgb(40, 40, 42), { boarded = true, color = rgb(40, 40, 42) })
	H.windowsOn(m, rng, vol, "F", { -10, -5, 5, 10 }, 5, 3.4, 5, rgb(40, 40, 42), { "boarded", "boarded", "broken" })
	H.windowsOn(m, rng, vol, "F", { -9, 0, 9 }, 15, 3.2, 4.4, rgb(200, 194, 178), { "boarded", "broken", "dirty" })
	H.windowsOn(m, rng, vol, "L", { -5, 5 }, 5, 3.2, 4.4, rgb(40, 40, 42), { "boarded", "broken" })
	H.windowsOn(m, rng, vol, "R", { -5, 5 }, 5, 3.2, 4.4, rgb(40, 40, 42), { "boarded", "broken" })
	local fascia = P(m, "Fascia", V(W - 4, 2.4, 0.4), H.face(vol, "F", 0, 9.2) * CF(0, 0, -0.25), rgb(30, 30, 32), M.Wood)
	signText(fascia, name, rgb(200, 170, 100), Enum.Font.Merriweather)
	-- hanging sign on a bracket, swinging off one chain
	P(m, "SignArm", V(0.4, 0.4, 4.5), H.face(vol, "F", -W / 2 + 3, 13.5) * CF(0, 0, -2.2), rgb(40, 40, 40), M.Metal)
	local hs = P(m, "HangingSign", V(3.4, 3.8, 0.3), H.face(vol, "F", -W / 2 + 3, 11.2) * CF(0, 0, -3.6) * CFrame.Angles(0, math.pi / 2, math.rad(14)), rgb(80, 52, 40), M.Wood)
	local cl = P(m, "Closed", V(10, 1.8, 0.1), H.face(vol, "F", 0, 6.2) * CF(0, 0, -0.75) * CFrame.Angles(0, 0, math.rad(-3)), rgb(200, 190, 160), M.Fabric)
	signText(cl, "CLOSED", rgb(150, 40, 36))
	-- old beer garden: broken benches
	for i = 1, 3 do
		local x, z = W / 2 + 6, -D / 2 + i * 6
		local tilt = (i == 2) and math.rad(25) or 0
		P(m, "BenchTop", V(3, 0.4, 6), CF(x, 2.6, z) * CFrame.Angles(0, 0, tilt), H.OLDWOOD, M.WoodPlanks)
		P(m, "BenchSeat", V(1.2, 0.3, 6), CF(x - 2.4, 1.5, z), H.OLDWOOD, M.WoodPlanks)
		P(m, "BenchSeat", V(1.2, 0.3, 6), CF(x + 2.4, 1.5, z), H.OLDWOOD, M.WoodPlanks)
	end
	P(m, "Pavement", V(W + 6, 1, 7), CF(0, -0.42, -D / 2 - 3.5), rgb(150, 146, 136), M.Concrete, { solid = true })
	return { W = W + 14, D = D, front = -D / 2 - 7, back = D / 2, door = V(0, -1, -D / 2 - 6) }
end

-- a bus stop shelter (cracked glass, old bench, sign pole). Faces -Z (the road)
function Y.busStop(m, rng)
	local c = rgb(70, 76, 72)
	for _, x in ipairs({ -5, 5 }) do
		P(m, "ShelterPost", V(0.4, 8, 0.4), CF(x, 4, 1.5), c, M.Metal, { solid = true })
	end
	P(m, "ShelterRoof", V(11.5, 0.4, 4.4), CF(0, 8.1, 0.6) * CFrame.Angles(math.rad(-4), 0, 0), rgb(84, 80, 78), M.Slate, { solid = true, shadow = true })
	P(m, "BackGlass", V(10, 5.4, 0.15), CF(0, 4.4, 2.3), rgb(150, 170, 176), M.Glass).Transparency = 0.55
	P(m, "Crack", V(3, 0.1, 0.05), CF(-2, 5, 2.2) * CFrame.Angles(0, 0, math.rad(35)), rgb(230, 230, 230), M.SmoothPlastic)
	P(m, "Bench", V(8, 0.4, 1.6), CF(0, 1.8, 1.4), H.OLDWOOD, M.WoodPlanks, { solid = true })
	P(m, "SignPole", V(0.3, 9, 0.3), CF(-7.5, 4.5, -1), rgb(110, 110, 106), M.Metal, { solid = true })
	local sg = P(m, "BusSign", V(2.6, 2.6, 0.2), CF(-7.5, 8.2, -1.2) * CFrame.Angles(0, 0, math.rad(6)), rgb(200, 196, 180), M.SmoothPlastic)
	signText(sg, "BUS", rgb(40, 60, 110))
	P(m, "Pad", V(14, 1, 6), CF(0, -0.42, 0.6), rgb(140, 136, 128), M.Concrete, { solid = true })
	return { W = 16, D = 6, front = -2, back = 3, door = V(0, -1, -3) }
end

---------------------------------------------------------------- stunt pieces (solid, drivable)
-- a kicker ramp: rises over len to height h, width w. Front (low end) faces -Z
function Y.kicker(m, rng, cf, w, h, len, look)
	local metal = look == "metal"
	local c = metal and rgb(120, 84, 58) or shade(H.WOOD, rng:NextNumber(0.85, 1))
	local mat = metal and M.CorrodedMetal or M.WoodPlanks
	local w0 = P(m, "Ramp", V(w, h, len), cf * CF(0, h / 2, 0), c, mat, { shape = "wedge", solid = true, shadow = true })
	w0.CanQuery = true
	w0:SetAttribute("StuntRamp", true)
	-- side skirts: wedges just under the riding surface (box ones stood above the low end and could trip a wheel)
	for _, s in ipairs({ -1, 1 }) do
		local sk = P(m, "RampSide", V(0.4, h - 0.15, len), cf * CF(s * (w / 2 + 0.2), (h - 0.15) / 2, 0), rgb(70, 64, 58), M.CorrodedMetal, { shape = "wedge" })
	end
	P(m, "RampLip", V(w, 0.4, 0.8), cf * CF(0, h + 0.1, len / 2 - 0.3), rgb(90, 88, 84), M.DiamondPlate)
	-- hazard stripes on the lip
	for x = -w / 2 + 1, w / 2 - 1, 2 do
		P(m, "Stripe", V(0.9, 0.42, 0.82), cf * CF(x, h + 0.12, len / 2 - 0.3), rgb(210, 170, 40), M.SmoothPlastic)
	end
	return w0
end

-- a landing ramp (down-slope): high end at -Z
function Y.landing(m, rng, cf, w, h, len, look)
	return Y.kicker(m, rng, cf * CFrame.Angles(0, math.pi, 0), w, h, len, look)
end

-- a container jump: ramp up onto a line of containers, run along the top, ramp down the far side
function Y.containerJump(m, rng, cf)
	-- two containers side by side (16.4 wide) so a car has room on top (test 25 Nov: one container wide flipped cars)
	-- (creator 26 Nov 09:09: wider for big cars) three containers side by side, 24.6 wide
	local n = rng:NextInteger(2, 3)
	for i = 0, n - 1 do
		for _, x in ipairs({ -8.3, 0, 8.3 }) do
			Y.container(m, rng, cf * CF(x, 0, (i - (n - 1) / 2) * 20.1), 20)
		end
	end
	-- a flat steel deck on top hides the seams and the ribs
	P(m, "JumpDeck", V(24.8, 0.3, n * 20.1), cf * CF(0, 8.65, 0), rgb(100, 96, 90), M.DiamondPlate, { solid = true })
	local half = n * 20.1 / 2
	-- up ramp (front, -Z) and down ramp (back, +Z)
	-- (a wedge is high at its +Z end: the up ramp climbs towards the containers, the down ramp falls away from them)
	local up = P(m, "Ramp", V(24.8, 8.8, 30), cf * CF(0, 4.4, -half - 15), rgb(120, 84, 58), M.CorrodedMetal, { shape = "wedge", solid = true, shadow = true })
	local dn = P(m, "Ramp", V(24.8, 8.8, 36), cf * CF(0, 4.4, half + 18) * CFrame.Angles(0, math.pi, 0), rgb(120, 84, 58), M.CorrodedMetal, { shape = "wedge", solid = true, shadow = true })
	for _, r in ipairs({ up, dn }) do r.CanQuery = true; r:SetAttribute("StuntRamp", true) end
	-- (the lead-in from the ground to each ramp's edge is added after placing: Y.leadIns)
	return { front = -half - 34, back = half + 40, W = 26 }
end

-- a quarter pipe from curved slats (radius r, width w). The open side faces -Z
function Y.quarterPipe(m, rng, cf, r, w)
	local n = 9
	local c = shade(H.WOOD, 0.9)
	for i = 0, n - 1 do
		local a1, a2 = (i / n) * math.pi / 2, ((i + 1) / n) * math.pi / 2
		local p1 = V(0, r - r * math.cos(a1), -r + r * math.sin(a1))
		local p2 = V(0, r - r * math.cos(a2), -r + r * math.sin(a2))
		local mid = (p1 + p2) / 2
		local L = (p2 - p1).Magnitude + 0.1
		local s = P(m, "PipeSlat", V(w, 0.6, L), cf * CFrame.lookAt(mid, p2) * CF(0, -0.3, 0), c, M.WoodPlanks, { solid = true })
		s.CanQuery = true
	end
	P(m, "PipeBack", V(w, r, 1), cf * CF(0, r / 2, 0.5), rgb(80, 70, 60), M.WoodPlanks, { solid = true, shadow = true })
	P(m, "PipeDeck", V(w, 0.6, 4), cf * CF(0, r + 0.3, 2), shade(c, 0.9), M.WoodPlanks, { solid = true })
	P(m, "Coping", V(w, 0.6, 0.6), cf * CF(0, r + 0.3, -r + 0.1 + r), rgb(120, 116, 110), M.Metal)
end

-- (test drive 25 Nov: a car hit the front edge of a ramp that sat 1.5 studs above the sloping ground)
-- every stunt wedge gets a shallow lead-in wedge from the real ground up to its low edge
function Y.leadIns(folder)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("Baseplate") }
	local n = 0
	for _, w in ipairs(folder:GetDescendants()) do
		if w:IsA("WedgePart") and w:GetAttribute("StuntRamp") then
			for _, old in ipairs(w.Parent:GetChildren()) do
				if old.Name == "LeadIn" and old:GetAttribute("For") == w:GetDebugId() then old:Destroy() end
			end
			local edge = w.CFrame * V(0, -w.Size.Y / 2, -w.Size.Z / 2)
			-- the slope climbs towards local +Z; the low edge is at local -Z = the LookVector side, so out from it = LookVector
			local fwd = (w.CFrame.LookVector * V(1, 0, 1)).Unit
			local lowest = 1e9
			for _, x in ipairs({ -0.45, 0, 0.45 }) do
				for _, back in ipairs({ 0.5, 3 }) do
					local p = edge + w.CFrame.RightVector * (x * w.Size.X) + fwd * back
					local h = workspace:Raycast(p + V(0, 20, 0), V(0, -60, 0), rp)
					if h then lowest = math.min(lowest, h.Position.Y) end
				end
			end
			local gap = edge.Y - lowest
			if lowest < 1e8 and gap > 0.15 then
				local h = gap + 0.6 -- a little into the ground
				local len = math.max(4, h * 7)
				local look = -fwd -- the lead-in climbs towards the ramp
				local c = edge + fwd * (len / 2) + V(0, -0.6 + h / 2, 0)
				local li = Instance.new("WedgePart")
				li.Name = "LeadIn"
				li.Size = V(w.Size.X, h, len)
				li.CFrame = CFrame.lookAt(c, c - look) -- WedgePart: high at +Z = towards the ramp
				li.Color = w.Color; li.Material = w.Material
				li.Anchored = true; li.CanTouch = false
				li:SetAttribute("For", w:GetDebugId())
				li.Parent = w.Parent
				n += 1
			end
		end
	end
	return n
end

-- a clear run-up in front of each stunt ramp (and a clear run-out behind the landing): nothing solid there
function Y.runwaysClear(m, len)
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("Baseplate"), m }
	for _, w in ipairs(m:GetDescendants()) do
		if w:IsA("WedgePart") and w:GetAttribute("StuntRamp") then
			local edge = w.CFrame * V(0, -w.Size.Y / 2, -w.Size.Z / 2)
			local fwd = (w.CFrame.LookVector * V(1, 0, 1)).Unit
			local c = edge + fwd * (len / 2 + 1) + V(0, 4, 0)
			for _, p in ipairs(workspace:GetPartBoundsInBox(CFrame.lookAt(c, c + fwd), V(w.Size.X + 2, 7, len), op)) do
				if p.CanCollide and p.Transparency < 1 then return false, p:GetFullName() end
			end
			-- a kicker also needs somewhere to land past its lip (inside the lot too)
			if w:GetAttribute("Kicker") then
				local lip = w.CFrame * V(0, w.Size.Y / 2, w.Size.Z / 2)
				-- (26 Nov: jumps fly further now, so 100 studs of landing)
				local c2 = lip - fwd * 52 + V(0, 2 - w.Size.Y / 2, 0)
				local op2 = OverlapParams.new()
				op2.FilterType = Enum.RaycastFilterType.Exclude
				op2.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("Baseplate"), w }
				for _, p in ipairs(workspace:GetPartBoundsInBox(CFrame.lookAt(c2, c2 - fwd), V(w.Size.X + 6, 30, 100), op2)) do
					if p.CanCollide and p.Transparency < 1 then return false, "landing: " .. p:GetFullName() end
				end
			end
		end
	end
	return true
end

---------------------------------------------------------------- what goes on a lot
Y.LOTS = {
	depot = { W = 96, front = -40, back = 26 },
	containers = { W = 76, front = -40, back = 30 },
	scrap = { W = 64, front = -34, back = 22 },
	sheds = { W = 40, front = -24, back = 14 },
	shop = { W = 38, front = -18, back = 11 },
	laundrette = { W = 34, front = -18, back = 10 },
	pub = { W = 50, front = -19, back = 12 },
	bus = { W = 18, front = -3.5, back = 3.5 },
	pipe = { W = 40, front = -30, back = 6 },
}

local function buildLot(kind, m, rng)
	local e = Y.LOTS[kind]
	if kind == "depot" then
		local W, D = rng:NextInteger(44, 56), rng:NextInteger(30, 38)
		Y.warehouse(m, rng, CF(-12, 0, 4), W, D, rng:NextInteger(17, 22))
		local s = CF(W / 2 + 6, 0, 2) * CFrame.Angles(0, math.rad(rng:NextNumber(-8, 8)), 0)
		Y.stack(m, rng, s, rng:NextInteger(2, 3), 2, 40)
		-- the jib points away from the warehouse (local -X), so the hook never hangs into the roof
		if rng:NextNumber() < 0.5 then Y.crane(m, rng, CF(-12 - W / 2 - 6, 0, 18), rng:NextInteger(42, 56), rng:NextInteger(36, 46), math.pi + rng:NextNumber(-0.5, 0.5)) end
		Y.scrap(m, rng, CF(-W / 2 - 4, 0, -10), 7)
		H.JUNK.pallets(m, rng, 10, -24); H.JUNK.drums(m, rng, -30, -26)
	elseif kind == "containers" then
		-- the container jump runs along the front of the lot (parallel to the road), stacks behind it
		Y.containerJump(m, rng, CF(0, 0, -24) * CFrame.Angles(0, (rng:NextNumber() < 0.5) and math.pi / 2 or -math.pi / 2, 0))
		Y.stack(m, rng, CF(-40, 0, 14) * CFrame.Angles(0, math.rad(rng:NextNumber(-8, 8)), 0), rng:NextInteger(2, 3), 3, 40)
		Y.stack(m, rng, CF(34, 0, 18) * CFrame.Angles(0, math.pi / 2 + math.rad(rng:NextNumber(-8, 8)), 0), 2, 2, 20)
		if rng:NextNumber() < 0.6 then Y.crane(m, rng, CF(0, 0, 20), rng:NextInteger(44, 58), rng:NextInteger(30, 38), -math.pi / 2 + rng:NextNumber(-0.4, 0.4)) end
		H.JUNK.tyres(m, rng, -66, 4); H.JUNK.drums(m, rng, 64, 2)
	elseif kind == "scrap" then
		Y.scrap(m, rng, CF(-16, 0, 8), rng:NextNumber(9, 12))
		Y.scrap(m, rng, CF(14, 0, 10), rng:NextNumber(7, 10))
		Y.shed(m, rng, CF(-2, 0, 14), 10, 8)
		Y.container(m, rng, CF(26, 0, -4) * CFrame.Angles(0, math.rad(rng:NextNumber(70, 110)), 0), 20)
		-- a kicker across the front of the lot, with room to land (test 25 Nov: 4.5 high was only a hop; now 6.5)
		local k = Y.kicker(m, rng, CF(-22, 0, -20) * CFrame.Angles(0, -math.pi / 2, 0), 18, 6.5, 16, "metal") -- (26 Nov: wider for big cars)
		k:SetAttribute("Kicker", true)
		H.JUNK.tyres(m, rng, -30, 0)
	elseif kind == "sheds" then
		Y.shed(m, rng, CF(-8, 0, 4), rng:NextInteger(10, 14), rng:NextInteger(8, 10))
		Y.shed(m, rng, CF(10, 0, 6) * CFrame.Angles(0, math.rad(rng:NextNumber(-12, 12)), 0), rng:NextInteger(8, 11), 8)
		Y.scrap(m, rng, CF(2, 0, -10), 5)
		H.JUNK.drums(m, rng, -16, -8); H.JUNK.bush(m, rng, 16, -8)
	elseif kind == "shop" then
		return Y.shop(m, rng, 26, 20, "CORNER SHOP", { shutter = true })
	elseif kind == "laundrette" then
		return Y.shop(m, rng, 24, 18, "LAUNDRETTE", { machines = true, fascia = rgb(52, 70, 92) })
	elseif kind == "pub" then
		return Y.pub(m, rng, "THE RUSTY ANCHOR")
	elseif kind == "bus" then
		return Y.busStop(m, rng)
	elseif kind == "pipe" then
		-- an old half-pipe made of two quarter pipes, behind something
		Y.quarterPipe(m, rng, CF(0, 0, -2), 7, 16)
		Y.quarterPipe(m, rng, CF(0, 0, -26) * CFrame.Angles(0, math.pi, 0), 7, 16)
		P(m, "PipeFloor", V(16, 0.6, 10), CF(0, 0.1, -14), rgb(150, 146, 136), M.Concrete, { solid = true })
	end
end

-- place lots along the roads: the same road rules as the houses (nothing within 4 studs of any road + its width),
-- and nothing already there in the box (houses, walls, other lots)
function Y.scatter(RV, seed, parent, jobs)
	local rng = Random.new(seed)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("Baseplate") }
	local function gy(x, z)
		local h = workspace:Raycast(V(x, 300, z), V(0, -400, 0), rp)
		return h and h.Position.Y or 0, h and h.Material or M.Air
	end
	local report = {}
	for _, job in ipairs(jobs) do
		local e = Y.LOTS[job.kind]
		local done = false
		for attempt = 1, job.tries or 220 do
			local rname = pick(rng, job.roads)
			local def = RV.MR.roads[rname]
			local d0, d1 = job.from or 30, math.min(job.to or 1e9, def.length - 30)
			local d = rng:NextNumber(d0, d1)
			local s
			for _, q in ipairs(def.S) do if q.dist >= d then s = q; break end end
			if s then
				local side = rng:NextNumber() < 0.5 and -1 or 1
				local n = V(-s.tan.Z, 0, s.tan.X) * side
				local w = s.w or def.width
				local off = w / 2 + 5 + (-e.front) + rng:NextNumber(0, 6)
				local c = V(s.pos.X, 0, s.pos.Z) + n * off
				local okZone = not (RV.hwDist(c.X, c.Z) < 95 or RV.inDist(c.X, c.Z) < 30)
				if okZone and H.KEEP then
					for _, k in ipairs(H.KEEP) do
						if k.box and c.X > k.box[1] - 20 and c.X < k.box[3] + 20 and c.Z > k.box[2] - 20 and c.Z < k.box[4] + 20 then okZone = false end
						if k.c and (V(c.X, 0, c.Z) - k.c).Magnitude < k.r + 30 then okZone = false end
					end
				end
				if okZone then
					local yaw = math.atan2(n.X, n.Z) + math.rad(rng:NextNumber(-8, 8))
					local cf0 = CF(c) * CFrame.Angles(0, yaw, 0)
					local lo, hi, bad = 1e9, -1e9, false
					for _, fx in ipairs({ -0.45, 0, 0.45 }) do
						for _, fz in ipairs({ 0.05, 0.5, 0.95 }) do
							local p = cf0 * V(fx * e.W, 0, e.front + fz * (e.back - e.front))
							local y, mt = gy(p.X, p.Z)
							if mt == M.Water or mt == M.Asphalt then bad = true end
							lo, hi = math.min(lo, y), math.max(hi, y)
						end
					end
					if not bad and hi - lo <= (job.flat or 3) then
						local base = job.kind == "bus" and (s.y + 0.1) or ((lo + hi) / 2 + 0.3)
						local cf = CF(c.X, base, c.Z) * CFrame.Angles(0, yaw, 0)
						local bcf = cf * CF(0, 8, (e.front + e.back) / 2)
						local bsize = V(e.W, 40, e.back - e.front)
						if not H.roadClash(RV, bcf, bsize, job.kind == "bus" and 1.5 or 4) then
							local op = OverlapParams.new()
							op.FilterType = Enum.RaycastFilterType.Exclude
							op.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("Baseplate") }
							if #workspace:GetPartBoundsInBox(bcf, bsize + V(10, 0, 10), op) == 0 then
								local m = H.newModel(job.name or ("Lot_" .. job.kind), cf)
								m.Parent = parent
								buildLot(job.kind, m, Random.new(seed * 100 + attempt))
								m._B:Destroy()
								m:SetAttribute("_base", nil)
								-- stunt lots need a clear run-up to every ramp
								if job.runway and not Y.runwaysClear(m, job.runway) then
									m:Destroy()
									continue
								end
								m:SetAttribute("Kind", job.kind)
								m:SetAttribute("Road", rname)
								m:SetAttribute("LotCF", cf)
								table.insert(report, string.format("%s on %s at (%.0f, %.0f) try %d", m.Name, rname, c.X, c.Z, attempt))
								done = true
								task.wait()
								break
							end
						end
					end
				end
			end
		end
		if not done then table.insert(report, (job.name or job.kind) .. ": no room found") end
	end
	return report
end

return Y
