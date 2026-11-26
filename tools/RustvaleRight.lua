-- Rustvale right side (25 Nov): scrapyard, trailer park, dirt track, lookout tower.
-- Uses DevTools.RustvaleHouses (H) and DevTools.RustvaleYards (Y). init(H, Y) first.
local R = {}
local V, CF = Vector3.new, CFrame.new
local M = Enum.Material
local rgb = Color3.fromRGB
local H, Y, P, pick, shade

function R.init(h, y)
	H, Y = h, y
	P, pick, shade = H.P, H.pick, H.shade
end

---------------------------------------------------------------- scrapyard (a lot: front faces the road)
function R.scrapyard(m, rng)
	local W, D = 110, 86
	local z0, z1 = -D / 2, D / 2
	-- tin fence round three sides and the front, with a wide gate gap
	H.tinFence(m, rng, V(-W / 2, 0, z1), V(W / 2, 0, z1))
	H.tinFence(m, rng, V(-W / 2, 0, z0), V(-W / 2, 0, z1))
	H.tinFence(m, rng, V(W / 2, 0, z0), V(W / 2, 0, z1))
	H.tinFence(m, rng, V(-W / 2, 0, z0), V(-14, 0, z0))
	H.tinFence(m, rng, V(14, 0, z0), V(W / 2, 0, z0))
	-- gate posts and a sign
	for _, x in ipairs({ -14, 14 }) do
		P(m, "GatePost", V(1.2, 10, 1.2), CF(x, 4.6, z0), rgb(70, 64, 58), M.CorrodedMetal, { solid = true })
	end
	local sg = P(m, "GateSign", V(22, 3.2, 0.3), CF(0, 10.4, z0 - 0.2), rgb(110, 74, 52), M.CorrodedMetal, { solid = true })
	Y.signText(sg, "SCRAPYARD", rgb(232, 222, 196))
	P(m, "Gate", V(13, 6, 0.3), CF(-14, 3.2, z0 - 0.2) * CFrame.Angles(0, math.rad(-70), 0) * CF(6.5, 0, 0), rgb(96, 92, 88), M.DiamondPlate)
	-- piles of crushed cars, 2-4 high
	local piles = { { -38, 22 }, { -18, 30 }, { 26, 28 }, { 42, 8 }, { -40, -6 } }
	for _, pl in ipairs(piles) do
		local n = rng:NextInteger(2, 4)
		local yaw = rng:NextNumber(0, 0.4)
		for i = 1, n do
			local c = shade(pick(rng, Y.CONTAINER), rng:NextNumber(0.6, 0.85))
			P(m, "CrushedCar", V(6.4, 2.3, 12.5), CF(pl[1] + rng:NextNumber(-0.6, 0.6), 1.15 + (i - 1) * 2.35, pl[2] + rng:NextNumber(-0.8, 0.8)) * CFrame.Angles(0, yaw + rng:NextNumber(-0.15, 0.15), math.rad(rng:NextNumber(-3, 3))),
				c, rng:NextNumber() < 0.5 and M.CorrodedMetal or M.SmoothPlastic, { solid = true, shadow = true })
		end
	end
	-- whole wrecks waiting their turn
	for i = 1, 4 do
		H.JUNK.car(m, rng, -30 + i * 13, 6 + rng:NextNumber(-3, 3), rng:NextNumber(-0.3, 0.3))
	end
	-- a tyre mountain and scrap heaps
	P(m, "TyreHill", V(18, 7, 16), CF(36, 0.6, -20), rgb(30, 30, 30), M.Rubber, { shape = "ball", solid = true })
	for i = 1, 14 do
		local a = rng:NextNumber(0, 6.28)
		local r = rng:NextNumber(2, 8)
		P(m, "Tyre", V(1.1, 3.2, 3.2), CF(36 + math.cos(a) * r, 3.2 - r * 0.3 + rng:NextNumber(0, 1), -20 + math.sin(a) * r * 0.9) * CFrame.Angles(rng:NextNumber(-1, 1), rng:NextNumber(0, 6), rng:NextNumber(-1, 1)), rgb(26, 26, 26), M.Rubber, { shape = "cyl" })
	end
	Y.scrap(m, rng, CF(-4, 0, 30), 11)
	Y.scrap(m, rng, CF(44, 0, 30), 8)
	-- the car crusher (looks only): a big steel box, a press plate up on four rams, a car inside
	local cc = CF(-30, 0, -26)
	P(m, "CrusherBed", V(14, 3, 22), cc * CF(0, 1.5, 0), rgb(150, 120, 46), M.CorrodedMetal, { solid = true, shadow = true })
	for _, s in ipairs({ -1, 1 }) do
		P(m, "CrusherWall", V(1.2, 5, 22), cc * CF(s * 6.4, 5.5, 0), rgb(176, 136, 56), M.CorrodedMetal, { solid = true })
	end
	for _, a in ipairs({ { -5, -9 }, { 5, -9 }, { -5, 9 }, { 5, 9 } }) do
		P(m, "Ram", V(0.9, 12, 0.9), cc * CF(a[1], 9, a[2]), rgb(170, 170, 166), M.SmoothPlastic, { shape = nil })
	end
	P(m, "PressPlate", V(12, 1.4, 21), cc * CF(0, 13.5, 0), rgb(176, 136, 56), M.CorrodedMetal, { shadow = true })
	P(m, "PressTop", V(14, 1.6, 23), cc * CF(0, 15.6, 0), rgb(150, 120, 46), M.CorrodedMetal, { shadow = true })
	P(m, "CarInCrusher", V(6, 3, 12), cc * CF(0, 4.5, 0) * CFrame.Angles(0, 0.05, math.rad(3)), rgb(60, 80, 110), M.SmoothPlastic)
	P(m, "ControlBox", V(2, 3, 1.4), cc * CF(8.6, 1.5, -8), rgb(200, 170, 40), M.SmoothPlastic)
	-- crane with a magnet over the car piles
	Y.crane(m, rng, CF(-46, 0, 36), 44, 40, math.rad(-35))
	for _, d in ipairs(m:GetChildren()) do
		if d.Name == "Hook" then
			local mg = P(m, "Magnet", V(1.2, 6, 6), d.CFrame * CF(0, -1.2, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(60, 60, 60), M.Metal, { shape = "cyl" })
			mg.CFrame = CF(d.Position - V(0, 1.4, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			d:Destroy()
		end
	end
	-- the yard office: an old portacabin on blocks, with a dog kennel
	local of = CF(30, 0, -32)
	P(m, "Office", V(20, 8, 9), of * CF(0, 5, 0), rgb(196, 188, 160), M.SmoothPlastic, { solid = true, shadow = true })
	P(m, "OfficeRoof", V(20.4, 0.5, 9.4), of * CF(0, 9.2, 0), rgb(110, 106, 100), M.Slate)
	P(m, "OfficeBlocks", V(19, 1.2, 8), of * CF(0, 0.6, 0), rgb(130, 126, 118), M.Concrete, { solid = true })
	H.window(m, rng, of * CF(-5, 5.4, -4.5), 4, 2.6, "dirty", rgb(90, 88, 84))
	H.window(m, rng, of * CF(5, 5.4, -4.5), 4, 2.6, "glass", rgb(90, 88, 84))
	P(m, "OfficeDoor", V(3, 6.4, 0.3), of * CF(0, 4.4, -4.6), rgb(90, 96, 90), M.SmoothPlastic)
	P(m, "OfficeStep", V(4, 1.2, 2.4), of * CF(0, 0.6, -5.8), rgb(130, 126, 118), M.Concrete, { solid = true })
	P(m, "Kennel", V(3.6, 3, 4.4), of * CF(13, 1.5, 0), rgb(120, 96, 70), M.WoodPlanks, { solid = true })
	-- a scrap ramp: a kicker built from old sheets, aimed across the open middle of the yard
	Y.kicker(m, rng, CF(-2, 0, -14) * CFrame.Angles(0, math.pi / 2, 0), 12, 5, 16, "metal")
	Y.landing(m, rng, CF(28, 0, -14) * CFrame.Angles(0, math.pi / 2, 0), 12, 4, 18, "metal")
	-- dirt floor
	return { W = W, D = D }
end

---------------------------------------------------------------- caravans and mobile homes (front faces the road)
-- old caravans: yellowed, greyed and grubby, never bright white
local CREAM = { rgb(178, 170, 148), rgb(164, 162, 146), rgb(186, 174, 148), rgb(152, 156, 140), rgb(170, 160, 140) }
local STRIPE = { rgb(150, 70, 52), rgb(70, 96, 130), rgb(170, 120, 60), rgb(90, 110, 80), rgb(120, 90, 70) }

function R.caravan(m, rng, decay)
	local L, W, Hh = rng:NextInteger(18, 24), 8, 8.2
	local body = pick(rng, CREAM)
	local f = CF(0, 1.8, 0) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-1.5, 1.5))) -- long side to the road
	P(m, "Body", V(W, Hh - 1.5, L), f * CF(0, (Hh - 1.5) / 2, 0), body, M.SmoothPlastic, { solid = true, shadow = true })
	local roof = P(m, "RoofCurve", V(L - 0.2, W, W), f * CF(0, Hh - 1.5 - W / 2 + 1.6, 0) * CFrame.Angles(0, math.pi / 2, 0), shade(body, 0.95), M.SmoothPlastic, { shape = "cyl", solid = true })
	roof.CastShadow = true
	local st = pick(rng, STRIPE)
	for _, s in ipairs({ -1, 1 }) do
		P(m, "Stripe", V(0.1, 0.8, L), f * CF(s * (W / 2 + 0.03), 2.0, 0), st, M.SmoothPlastic)
		P(m, "Stripe", V(0.1, 0.3, L), f * CF(s * (W / 2 + 0.03), 2.8, 0), shade(st, 1.2), M.SmoothPlastic)
		-- green mould along the bottom, rust run under the windows
		P(m, "Mould", V(0.08, 1.6, L * rng:NextNumber(0.6, 0.98)), f * CF(s * (W / 2 + 0.05), 0.9, rng:NextNumber(-2, 2)), rgb(90, 104, 66), M.SmoothPlastic).Transparency = 0.3
		for r = 1, rng:NextInteger(1, 3) do
			local sl = rng:NextNumber(1.5, 3.5)
			P(m, "RustStreak", V(0.08, sl, rng:NextNumber(0.3, 0.6)), f * CF(s * (W / 2 + 0.06), 3.6 - sl / 2, rng:NextNumber(-L / 2 + 1, L / 2 - 1)), rgb(110, 76, 50), M.SmoothPlastic).Transparency = 0.25
		end
		-- windows (rounded corners skipped: dark tinted panes with a frame)
		for _, z in ipairs({ -L / 2 + 3.2, L / 2 - 3.2, s < 0 and 0 or nil }) do
			if z then
				local state = (rng:NextNumber() < decay * 0.5) and "broken" or "dirty"
				local fr = f * CF(s * W / 2, 4.6, z) * CFrame.Angles(0, -s * math.pi / 2, 0)
				if rng:NextNumber() < decay * 0.35 then state = "boarded" end
				H.window(m, rng, fr, 3.6, 1.8, state, rgb(170, 168, 160))
			end
		end
	end
	-- door on the road side (f's +X is the model's -Z), with steps made of blocks
	local ds = 1
	local dfr = f * CF(ds * W / 2, 0, -2) * CFrame.Angles(0, -ds * math.pi / 2, 0)
	P(m, "Door", V(2.4, 5.6, 0.2), dfr * CF(0, 3, -0.1), shade(body, 0.92), M.SmoothPlastic)
	P(m, "DoorWindow", V(1.4, 1.4, 0.1), dfr * CF(0, 4.6, -0.22), rgb(34, 40, 44), M.Glass)
	P(m, "Steps", V(3, 1, 2), dfr * CF(0, -0.8, -1.2), rgb(130, 126, 118), M.Concrete, { solid = true })
	P(m, "Steps", V(3, 2, 2), dfr * CF(0, -1.6, -2.8), rgb(120, 116, 108), M.Concrete, { solid = true })
	-- chassis: wheel, steadies, A-frame hitch with a jockey wheel, gas bottles
	P(m, "Chassis", V(W - 1.5, 0.6, L - 1), f * CF(0, -0.3, 0), rgb(50, 50, 50), M.CorrodedMetal)
	for _, s in ipairs({ -1, 1 }) do
		P(m, "Wheel", V(1.0, 2.6, 2.6), f * CF(s * (W / 2 - 0.4), -0.5, 1) * CFrame.Angles(0, 0, 0), rgb(28, 28, 28), M.Rubber, { shape = "cyl" })
		for _, z in ipairs({ -L / 2 + 1, L / 2 - 1 }) do
			P(m, "Steady", V(0.4, 3, 0.4), f * CF(s * (W / 2 - 1), -1.6, z), rgb(80, 76, 70), M.CorrodedMetal)
		end
	end
	for _, s in ipairs({ -1, 1 }) do
		P(m, "Hitch", V(0.4, 0.4, 5.6), f * CF(s * 1.2, -0.3, -L / 2 - 2.4) * CFrame.Angles(0, s * math.rad(-14), 0), rgb(50, 50, 50), M.CorrodedMetal)
	end
	P(m, "Jockey", V(0.6, 2.8, 0.6), f * CF(0, -1.2, -L / 2 - 4.6), rgb(60, 60, 60), M.Metal)
	for i = 1, 2 do
		P(m, "GasBottle", V(2.6, 1.5, 1.5), f * CF(-1 + i * 0.8, 0.6, -L / 2 - 1.6) * CFrame.Angles(0, 0, math.pi / 2), rgb(70, 110, 160), M.SmoothPlastic, { shape = "cyl" })
	end
	-- awning on the door side, sometimes torn and sagging
	if rng:NextNumber() < 0.6 then
		local ac = pick(rng, { rgb(150, 120, 90), rgb(110, 130, 110), rgb(170, 100, 80), rgb(120, 120, 140) })
		local sag = rng:NextNumber() < 0.4 and math.rad(rng:NextNumber(10, 22)) or math.rad(5)
		P(m, "Awning", V(6, 0.15, L * 0.6), f * CF(ds * (W / 2 + 3), 6.6, 0) * CFrame.Angles(0, 0, ds * -sag), ac, M.Fabric)
		for _, z in ipairs({ -L * 0.28, L * 0.28 }) do
			P(m, "AwningPole", V(0.25, 6.6, 0.25), f * CF(ds * (W / 2 + 5.8), 3.3 - 1.8, z), rgb(150, 150, 146), M.SmoothPlastic)
		end
	end
	return { W = L + 10, D = W, front = -W / 2 - 7, back = W / 2 + 4, door = (f * CF(ds * W / 2, 0, -2) * CF(ds * 4, -1.8, 0)).Position }
end

function R.mobileHome(m, rng, decay)
	local L, W, Hh = rng:NextInteger(36, 44), 13, 9
	local body = pick(rng, { rgb(170, 166, 150), rgb(150, 160, 156), rgb(176, 164, 136), rgb(160, 150, 144) })
	local vol = { cx = 0, cz = 0, W = L, D = W }
	P(m, "Body", V(L, Hh, W), CF(0, Hh / 2 + 1.6, 0), body, M.SmoothPlastic, { solid = true, shadow = true })
	-- siding lines
	for x = -L / 2 + 2, L / 2 - 2, 2.2 do
		if rng:NextNumber() < 0.6 then P(m, "Siding", V(0.18, Hh - 0.4, 0.06), CF(x, Hh / 2 + 1.6, -W / 2 - 0.04), shade(body, 0.88), M.SmoothPlastic) end
	end
	-- skirting (some panels missing)
	for x = -L / 2 + 2, L / 2 - 2, 4 do
		if rng:NextNumber() > 0.2 * (1 + decay) then
			P(m, "Skirt", V(4, 3.2, 0.2), CF(x, 0.4, -W / 2 + 0.4), rgb(150, 140, 120), M.WoodPlanks)
		end
	end
	P(m, "Base", V(L - 1, 6, W - 1.2), CF(0, -1.4, 0), rgb(90, 86, 80), M.Concrete, { solid = true })
	H.gable(m, rng, CF(0, Hh + 1.6, 0), W, L, 1.8, { attic = shade(body, 0.9), atticMat = M.SmoothPlastic, over = 0.8, overEnd = 0.6, streaks = true })
	local st = rng:NextNumber() < decay and { "boarded", "broken", "dirty" } or { "dirty", "glass", "dirty" }
	local fr = function(u, v) return CF(u, v + 1.6, -W / 2) end
	for _, u in ipairs({ -L / 2 + 5, -L / 4, L / 4, L / 2 - 5 }) do
		H.window(m, rng, fr(u, 5), 4.2, 3, pick(rng, st), rgb(200, 196, 186), { shutters = rng:NextNumber() < 0.3 })
	end
	local dx = rng:NextNumber(-3, 3)
	H.door(m, rng, fr(dx, -1.6 + 1.6), rgb(200, 196, 186), { w = 3.2, h = 6.8 })
	-- a little wooden deck and steps
	P(m, "Deck", V(8, 0.6, 5), CF(dx, 1.3, -W / 2 - 2.5), shade(H.OLDWOOD, 0.95), M.WoodPlanks, { solid = true })
	P(m, "DeckBase", V(7.4, 5, 4.4), CF(dx, -1.5, -W / 2 - 2.5), rgb(70, 64, 58), M.WoodPlanks, { solid = true })
	P(m, "Step", V(3.4, 1, 1.6), CF(dx, 0.4, -W / 2 - 5.8), shade(H.OLDWOOD, 0.9), M.WoodPlanks, { solid = true })
	if rng:NextNumber() < 0.6 then H.acUnit(m, rng, CF(-L / 2, 4, 2) * CFrame.Angles(0, math.pi / 2, 0)) end
	if rng:NextNumber() < 0.6 then H.dish(m, rng, CF(L / 2, 8, 0) * CFrame.Angles(0, -math.pi / 2, 0)) end
	return { W = L + 8, D = W, front = -W / 2 - 7, back = W / 2 + 6, door = V(dx, -1, -W / 2 - 7.5) }
end

---------------------------------------------------------------- dirt track (terrain) + its bits
local T = workspace.Terrain
-- the loop (clockwise seen from above), inside the dirt-track site x 3010..3290, z -1490..-1310
R.TRACK = {
	{ 3130, -1470 }, { 3250, -1470 }, { 3276, -1444 }, { 3255, -1415 }, { 3162, -1415 }, { 3134, -1394 },
	{ 3160, -1372 }, { 3255, -1372 }, { 3277, -1347 }, { 3254, -1324 }, { 3050, -1324 }, { 3027, -1350 },
	{ 3044, -1395 }, { 3042, -1445 }, { 3068, -1470 },
}
R.TRACK_W = 16
R.TRACK_BASE = 4.5

local function catmull(p0, p1, p2, p3, t)
	local t2, t3 = t * t, t * t * t
	return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
end

function R.trackPath()
	local C = {}
	for _, p in ipairs(R.TRACK) do C[#C + 1] = V(p[1], 0, p[2]) end
	local n = #C
	local pts, idxAt = {}, {}
	for i = 1, n do
		idxAt[i] = #pts + 1
		local p0, p1, p2, p3 = C[(i - 2) % n + 1], C[i], C[i % n + 1], C[(i + 1) % n + 1]
		local seg = (p2 - p1).Magnitude
		local k = math.max(4, math.floor(seg / 3))
		for j = 0, k - 1 do pts[#pts + 1] = catmull(p0, p1, p2, p3, j / k) end
	end
	local S, acc = {}, 0
	for i, p in ipairs(pts) do
		if i > 1 then acc += (p - pts[i - 1]).Magnitude end
		S[i] = { p = p, s = acc }
	end
	local total = acc + (pts[1] - pts[#pts]).Magnitude
	for i, q in ipairs(S) do
		local a, b = S[(i - 2) % #S + 1].p, S[i % #S + 1].p
		q.tan = (b - a).Unit
	end
	-- curvature sign (which side is the outside of the bend)
	for i, q in ipairs(S) do
		local a, b = S[(i - 4) % #S + 1].tan, S[(i + 2) % #S + 1].tan
		q.turn = a:Cross(b).Y -- >0: turning one way, <0 the other
	end
	return S, total, idxAt
end

-- height profile along the loop: jumps, whoops, step-up; and berms on the outside of the tight bends
function R.trackFeatures(S, idxAt)
	local sAt = function(i) return S[idxAt[i]].s end
	local F = {}
	local function seg(i) return sAt(i), sAt(i % #R.TRACK + 1) end
	-- AB: a tabletop
	do local a, b = seg(1); local m = (a + b) / 2; table.insert(F, { kind = "table", s0 = m - 20, up = 12, top = 16, down = 12, h = 4.5 }) end
	-- DE: whoops
	do local a, b = seg(4); local m = (a + b) / 2; table.insert(F, { kind = "whoops", s0 = m - 30, len = 60, amp = 1.6, period = 10 }) end
	-- GH: double kickers
	do local a, b = seg(7); local m = (a + b) / 2
		table.insert(F, { kind = "kicker", s0 = m - 28, up = 9, h = 3.2 })
		table.insert(F, { kind = "kicker", s0 = m + 8, up = 9, h = 3.2 }) end
	-- JK (long back straight): step-up, then the big tabletop
	do local a, b = seg(10)
		table.insert(F, { kind = "table", s0 = a + 40, up = 10, top = 26, down = 14, h = 3 })
		table.insert(F, { kind = "table", s0 = a + 120, up = 16, top = 18, down = 16, h = 6.5 }) end
	return F
end

local function ss(e0, e1, x) local t = math.clamp((x - e0) / (e1 - e0), 0, 1) return t * t * (3 - 2 * t) end

function R.heightAt(F, s)
	local h = 0
	for _, f in ipairs(F) do
		local d = s - f.s0
		if f.kind == "table" then
			if d >= 0 and d <= f.up + f.top + f.down then
				if d < f.up then h = math.max(h, f.h * d / f.up)
				elseif d < f.up + f.top then h = math.max(h, f.h)
				else h = math.max(h, f.h * (1 - (d - f.up - f.top) / f.down)) end
			end
		elseif f.kind == "whoops" then
			if d >= 0 and d <= f.len then h = math.max(h, f.amp * (0.5 - 0.5 * math.cos(d / f.period * 2 * math.pi))) end
		elseif f.kind == "kicker" then
			-- a smooth face up, then a steep back
			if d >= 0 and d <= f.up then h = math.max(h, f.h * ss(0, f.up, d))
			elseif d > f.up and d <= f.up + 3 then h = math.max(h, f.h * (1 - (d - f.up) / 3)) end
		end
	end
	return h
end

function R.buildTrack()
	local S, total, idxAt = R.trackPath()
	local F = R.trackFeatures(S, idxAt)
	local w = R.TRACK_W
	local base = R.TRACK_BASE
	local reg = Region3.new(V(2996, -4, -1500), V(3304, 28, -1296)):ExpandToGrid(4)
	local mats, occ = T:ReadVoxels(reg, 4)
	local rx = reg.CFrame.Position.X - reg.Size.X / 2
	local ry = reg.CFrame.Position.Y - reg.Size.Y / 2
	local rz = reg.CFrame.Position.Z - reg.Size.Z / 2
	-- the entry link from the Back Lane turning circle
	local L0, L1 = V(3131, 0, -1494), S[1].p
	local cnt = 0
	for i = 1, mats.Size.X do
		for k = 1, mats.Size.Z do
			local p = V(rx + (i - 0.5) * 4, 0, rz + (k - 0.5) * 4)
			local bd, bq = 1e9, nil
			for _, q in ipairs(S) do
				local d = (q.p - p).Magnitude
				if d < bd then bd, bq = d, q end
			end
			local t, mat = nil, nil
			if bd <= w / 2 then
				t = base + R.heightAt(F, bq.s); mat = M.Mud
			elseif bd <= w / 2 + 8 then
				local x = (bd - w / 2) / 8
				local side = bq.tan:Cross(p - bq.p).Y
				local outside = (bq.turn * side) < 0
				local tight = math.abs(bq.turn) > 0.12
				local hh = R.heightAt(F, bq.s) * (1 - x)
				if outside and tight then
					local berm = 4 * math.min(1, math.abs(bq.turn) / 0.35)
					hh = math.max(hh, berm * (x < 0.55 and (x / 0.55) or (1 - (x - 0.55) / 0.45)))
				end
				t = base + hh; mat = (x < 0.5) and M.Ground or nil
			end
			-- entry link
			local ab = L1 - L0
			local tt = math.clamp((p - L0):Dot(ab) / ab:Dot(ab), 0, 1)
			local dl = (L0 + ab * tt - p).Magnitude
			if dl <= 9 and (not t or bd > w / 2) then t = 4 + 0.5 * tt; mat = M.Mud end
			if t then
				for j = 1, mats.Size.Y do
					local o = math.clamp((t - 2 - (ry + (j - 1) * 4)) / 4, 0, 1)
					occ[i][j][k] = o
					if o > 0 then
						if mat then mats[i][j][k] = mat elseif mats[i][j][k] == M.Air then mats[i][j][k] = M.Grass end
					else
						mats[i][j][k] = M.Air
					end
				end
				cnt += 1
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
	R._S, R._F = S, F
	return cnt, total
end

-- start gate, tyre walls on the outside of the hairpins, hay bales, a small stand, flags, a sign
function R.trackDecor(m, rng)
	local S, F = R._S, R._F
	local w = R.TRACK_W
	local base = R.TRACK_BASE
	local function world(q, lat, up) local n = V(-q.tan.Z, 0, q.tan.X) return q.p + n * lat + V(0, base + (up or 0), 0) end
	local function put(name, size, cf, c, mat, opt) local p = P(m, name, size, cf, c, mat, opt) return p end
	-- start gate across the track a little after the first point
	local q = S[4]
	local n = V(-q.tan.Z, 0, q.tan.X)
	for _, s in ipairs({ -1, 1 }) do
		local p = world(q, s * (w / 2 + 2))
		put("GatePost", V(1, 12, 1), CF(p + V(0, 5.5, 0)), rgb(70, 66, 60), M.CorrodedMetal, { solid = true })
	end
	local bn = put("StartBanner", V(w + 4, 2.6, 0.3), CFrame.lookAt(world(q, 0, 10.4), world(q, 0, 10.4) - q.tan), rgb(196, 186, 160), M.Fabric)
	Y.signText(bn, "START", rgb(150, 40, 36))
	-- tyre walls on the outside of tight bends
	for i = 1, #S, 2 do
		local qq = S[i]
		if math.abs(qq.turn) > 0.2 then
			local side = qq.turn > 0 and -1 or 1
			local outerSide = -side
			local nn = V(-qq.tan.Z, 0, qq.tan.X)
			-- find which normal side is outside: the berm side is where (tan x offset).Y has the opposite sign to turn
			local lat = (qq.turn > 0) and -(w / 2 + 9) or (w / 2 + 9)
			local p = world(qq, lat, 0)
			for k = 0, 1 do
				put("TyreWall", V(1.2, 3.2, 3.2), CF(p + V(0, 0.6 + k * 1.15, 0)) * CFrame.Angles(0, 0, math.pi / 2), (k == 1 and i % 4 == 1) and rgb(200, 200, 196) or rgb(28, 28, 28), M.Rubber, { shape = "cyl", solid = true })
			end
		end
	end
	-- hay bales round the inside of the jumps' landings
	for _, f in ipairs(F) do
		if f.kind == "table" then
			for _, q2 in ipairs(S) do
				if math.abs(q2.s - (f.s0 + f.up + f.top + f.down + 6)) < 1.6 then
					for _, s in ipairs({ -1, 1 }) do
						put("HayBale", V(4, 3, 3), CFrame.lookAt(world(q2, s * (w / 2 + 2.5), 1.5), world(q2, s * (w / 2 + 2.5), 1.5) + q2.tan) * CFrame.Angles(0, math.pi / 2, 0), rgb(196, 168, 96), M.Fabric, { shape = "cyl", solid = true })
					end
					break
				end
			end
		end
	end
	-- a small wooden stand in the middle, facing the first straight
	local st = CF(3196, base, -1442) * CFrame.Angles(0, 0, 0)
	for r = 0, 2 do
		put("StandStep", V(26, 1.4 + r * 1.6, 2.6), st * CF(0, (1.4 + r * 1.6) / 2, -1.3 + r * 2.6 - 2.6), shade(H.OLDWOOD, 0.95 - r * 0.04), M.WoodPlanks, { solid = true, shadow = true })
	end
	put("StandBack", V(26, 7, 0.6), st * CF(0, 3.5, 4), rgb(90, 80, 70), M.WoodPlanks, { solid = true })
	put("StandRoof", V(27, 0.4, 9), st * CF(0, 9, 0) * CFrame.Angles(math.rad(-6), 0, 0), rgb(110, 74, 52), M.CorrodedMetal, { shadow = true })
	for _, x in ipairs({ -12.5, 12.5 }) do put("StandPost", V(0.5, 9, 0.5), st * CF(x, 4.5, 3.6), rgb(70, 66, 60), M.CorrodedMetal) end
	-- flags round the infield
	local cols = { rgb(170, 50, 44), rgb(220, 190, 60), rgb(50, 90, 150), rgb(230, 230, 226) }
	for i, fp in ipairs({ { 3110, -1442 }, { 3236, -1393 }, { 3100, -1350 }, { 3215, -1348 } }) do
		put("FlagPole", V(0.3, 12, 0.3), CF(fp[1], base + 6, fp[2]), rgb(150, 150, 146), M.Metal)
		put("Flag", V(3, 2, 0.1), CF(fp[1] + 1.5, base + 11, fp[2]), cols[(i - 1) % #cols + 1], M.Fabric)
	end
	-- the sign by the way in
	local sp = V(3112, base, -1488)
	local face = CFrame.lookAt(sp, sp + V(0, 0, -1))
	for _, x in ipairs({ -4, 4 }) do put("SignPost", V(0.5, 8, 0.5), face * CF(x, 4, 0), rgb(96, 86, 74), M.Wood, { solid = true }) end
	local sb = put("Sign", V(10.5, 3, 0.3), face * CF(0, 6.6, -0.3) * CFrame.Angles(0, 0, math.rad(2)), rgb(110, 74, 52), M.CorrodedMetal, { solid = true })
	Y.signText(sb, "DIRT TRACK", rgb(232, 222, 196))
end

---------------------------------------------------------------- lookout tower (on foot), at the end of the Mountain Trail
function R.lookout(m, rng, h)
	h = h or 24
	local c = rgb(120, 84, 58)
	local s = 4
	for _, a in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
		P(m, "Leg", V(0.8, h, 0.8), CF(a[1] * s, h / 2, a[2] * s), c, M.CorrodedMetal, { solid = true, shadow = true })
	end
	for y = 4, h - 2, 6 do
		for _, rot in ipairs({ 0, math.pi / 2, math.pi, 3 * math.pi / 2 }) do
			local f = CFrame.Angles(0, rot, 0) * CF(0, y, -s)
			P(m, "Brace", V(0.3, 0.3, math.sqrt((2 * s) ^ 2 + 36)), f * CF(0, 3, 0) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.atan2(6, 2 * s), 0, 0), c, M.CorrodedMetal)
		end
	end
	-- cabin platform on top, railing, roof
	P(m, "Platform", V(14, 0.8, 14), CF(0, h + 0.4, 0), shade(H.OLDWOOD, 0.95), M.WoodPlanks, { solid = true, shadow = true })
	for _, rot in ipairs({ 0, math.pi / 2, math.pi, 3 * math.pi / 2 }) do
		local f = CFrame.Angles(0, rot, 0)
		if rot ~= math.pi then -- the stairs arrive on this side
			P(m, "Rail", V(14, 0.4, 0.4), f * CF(0, h + 4, -7), c, M.CorrodedMetal, { solid = true })
		else
			P(m, "Rail", V(8, 0.4, 0.4), f * CF(-3, h + 4, -7), c, M.CorrodedMetal, { solid = true })
		end
		P(m, "RailPost", V(0.4, 3.6, 0.4), f * CF(-7, h + 2.2, -7), c, M.CorrodedMetal, { solid = true })
	end
	for _, a in ipairs({ { -6.6, -6.6 }, { 6.6, -6.6 }, { 6.6, 6.6 }, { -6.6, 6.6 } }) do
		P(m, "RoofPost", V(0.4, 8, 0.4), CF(a[1], h + 4.8, a[2]), c, M.CorrodedMetal)
	end
	H.gable(m, rng, CF(0, h + 8.8, 0), 14, 14, 3, { attic = rgb(110, 74, 52), atticMat = M.CorrodedMetal, over = 1, overEnd = 1, noGutter = true, streaks = false })
	-- telescope and bench
	P(m, "Tripod", V(0.3, 3.6, 0.3), CF(0, h + 2.6, -5.4), rgb(60, 60, 60), M.Metal)
	P(m, "Telescope", V(3.4, 0.9, 0.9), CF(0, h + 4.6, -5.6) * CFrame.Angles(0, math.pi / 2, math.rad(12)), rgb(150, 140, 110), M.Metal, { shape = "cyl" })
	P(m, "Bench", V(6, 0.4, 1.6), CF(0, h + 2.4, 5), shade(H.OLDWOOD, 0.9), M.WoodPlanks, { solid = true })
	-- zig-zag stairs (ramps you can walk) up the back, with landings
	local flights = math.ceil(h / 6)
	local rise = h / flights
	for i = 0, flights - 1 do
		local dir = (i % 2 == 0) and 1 or -1
		local y0 = i * rise
		local ramp = P(m, "Stair", V(3.4, 0.5, math.sqrt(11 ^ 2 + rise ^ 2)), CF(dir * -0.5 + 0, y0 + rise / 2, s + 3.2) * CFrame.Angles(0, dir * math.pi / 2, 0) * CFrame.Angles(-math.atan2(rise, 11), 0, 0), shade(H.OLDWOOD, 0.9), M.WoodPlanks, { solid = true })
		ramp.CanQuery = true
		P(m, "Landing", V(3.6, 0.5, 3.4), CF(dir * 6.8, y0 + rise, s + 3.2), shade(H.OLDWOOD, 0.85), M.WoodPlanks, { solid = true })
		P(m, "StairRail", V(0.3, 0.3, 11.4), CF(dir * -0.5, y0 + rise / 2 + 3, s + 4.9) * CFrame.Angles(0, dir * math.pi / 2, 0) * CFrame.Angles(-math.atan2(rise, 11), 0, 0), c, M.CorrodedMetal)
	end
	P(m, "TopWalk", V(3.4, 0.5, 5), CF(0, h + 0.2, s + 4.2), shade(H.OLDWOOD, 0.85), M.WoodPlanks, { solid = true })
	local sg = P(m, "Sign", V(7, 2, 0.3), CF(0, 3, -s - 3) * CFrame.Angles(0, math.pi, 0), rgb(110, 74, 52), M.CorrodedMetal, { solid = true })
	Y.signText(sg, "LOOKOUT", rgb(232, 222, 196))
	P(m, "SignLegs", V(6, 2, 0.4), CF(0, 1, -s - 3), rgb(96, 86, 74), M.Wood)
	P(m, "Base", V(12, 4, 12), CF(0, -1.8, 0), rgb(130, 126, 118), M.Concrete, { solid = true })
end

return R
