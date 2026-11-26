-- MountainRoadDefs: the centre lines of every mountain road (data only).
-- Order matters: roads that join another road get their start/end height from it (joinStart / joinEnd).
-- Build with: MT (MountainTerrain) + MR (MountainRoads): D.addAll(MR) then MR.index(), regrade chunks, MR.buildDeck / MR.buildWalls.
local D = {}

-- Peak roads (creator 2026-11-13: "roads close to the peak", "a lot of hairpins and tunnels").
-- The road goes round the peak at a rising height: for each step round the peak it sits at the distance where the
-- (averaged) ground is at the height it needs. On the lower face it zig-zags inside a wedge (a hairpin at each edge),
-- higher up it spirals right round the peak, and it stops near the top.
-- o = { start = {x,z}, peak = {x,z}, face = angle (rad, from the peak), half = wedge half-angle (rad), grade,
--       rho (hairpin radius), rSpiral, rEnd, topH, sense (+1 = anticlockwise seen from above), rMax }
function D.walkUp(MR, o)
	local MT = MR.MT
	local V2 = Vector2.new
	local C = V2(o.peak[1], o.peak[2])
	local step = o.step or 6
	local g = o.grade or 0.085
	local rho = o.rho or 30
	local sense = o.sense or 1
	local pts = {}
	local function add(p) pts[#pts + 1] = { p.X, p.Y } end
	local function h(p) return MT.hAll(p.X, p.Y) end
	local function dirOf(th) return V2(math.cos(th), math.sin(th)) end
	-- ground height along a ray from the peak, smoothed
	local function hr(th, r)
		local d = dirOf(th)
		local t = V2(-d.Y, d.X)
		local sum = 0
		for _, o2 in ipairs({ { 0, 0 }, { 14, 0 }, { -14, 0 }, { 0, 14 }, { 0, -14 } }) do
			sum += h(C + d * (r + o2[1]) + t * o2[2])
		end
		return sum / 5
	end
	-- distance from the peak where the ground is at height H, searching from r0 (prefers the nearest crossing)
	local function rFor(th, H, r0)
		local lo, hi = o.rEnd * 0.6, o.rMax or 1600
		local function f(r) return hr(th, r) - H end
		local best
		for k = 0, 120 do
			for _, sg in ipairs({ -1, 1 }) do
				local ra, rb = r0 + sg * k * 4, r0 + sg * (k + 1) * 4
				if ra >= lo and rb >= lo and ra <= hi and rb <= hi then
					local fa, fb = f(ra), f(rb)
					if fa * fb <= 0 then
						-- refine
						for _ = 1, 8 do
							local rm = (ra + rb) / 2
							if f(ra) * f(rm) <= 0 then rb = rm else ra = rm end
						end
						best = (ra + rb) / 2
						break
					end
				end
			end
			if best then break end
		end
		return best
	end
	local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end
	-- 1) approach: straight towards the peak while the ground rises gently
	local P = V2(o.start[1], o.start[2])
	add(P)
	local H = h(P)
	local towards = (C - P).Unit
	for _ = 1, 400 do
		local q = P + towards * step
		if h(q) > H + g * step + 0.5 then break end
		P = q; H = math.max(H, h(P)); add(P)
	end
	-- (a gentle bend, radius ~55, from heading for the peak to going round it)
	do
		local hd = towards
		for _ = 1, 40 do
			local th0 = math.atan2(P.Y - C.Y, P.X - C.X)
			local want = dirOf(th0 + math.pi / 2) * sense
			local a0 = math.atan2(hd.Y, hd.X)
			local da = wrap(math.atan2(want.Y, want.X) - a0)
			if math.abs(da) < math.rad(6) then break end
			da = math.clamp(da, -math.rad(6.3), math.rad(6.3))
			hd = V2(math.cos(a0 + da), math.sin(a0 + da))
			P += hd * step; add(P)
			H += g * step
		end
	end
	-- 2) round the peak
	local th = math.atan2(P.Y - C.Y, P.X - C.X)
	local r = (P - C).Magnitude
	local phase = "switch"
	local hairpins, why = 0, "steps"
	local sinceTurn = 0
	for _ = 1, o.maxSteps or 2500 do
		if H >= o.topH then why = "height"; break end
		if r <= o.rEnd then why = "near top"; break end
		if phase == "switch" and (r < o.rSpiral or (o.spiralSlope and (hr(th, r - 20) - hr(th, r + 20)) / 40 > o.spiralSlope)) then phase = "spiral" end
		local dth = sense * step / r
		local th2 = th + dth
		local H2 = H + g * step
		local r2 = rFor(th2, H2, r)
		if not r2 then
			-- no ground at that height this way round (a saddle or a higher ridge behind): keep the distance;
			-- the road goes through that bit in a tunnel or a cutting
			if phase == "switch" and hairpins == 0 and sinceTurn < 5 then why = "no ground at that height"; break end
			r2 = r
		end
		r2 = math.clamp(r2, r - step * 0.7, r + step * 0.7) -- no sudden jumps
		local turn = phase == "switch" and sinceTurn > 25 and math.abs(wrap(th2 - o.face)) > o.half
			and math.abs(wrap(th2 - o.face)) > math.abs(wrap(th - o.face))
		if turn then
			-- hairpin towards the peak
			local Pn = C + dirOf(th) * r
			local fwd = dirOf(th + math.pi / 2) * sense
			local inw = -dirOf(th)
			local cen = Pn + inw * rho
			for k = 1, 14 do
				local f = math.pi * k / 14
				add(cen + (-inw * math.cos(f) + fwd * math.sin(f)) * rho)
			end
			local P2 = cen + inw * rho
			r = (P2 - C).Magnitude
			th = math.atan2(P2.Y - C.Y, P2.X - C.X)
			H = math.max(H + g * math.pi * rho, hr(th, r))
			sense = -sense
			hairpins += 1
			sinceTurn = 0
		else
			th, r, H = th2, r2, H2
			add(C + dirOf(th) * r)
			sinceTurn += 1
		end
	end
	-- 3) a tunnel straight through the top of the peak, out to a lookout on the far side
	local through = 0
	if o.throughPeak then
		local P0 = C + dirOf(th) * r
		local d = (C - P0).Unit
		-- turn in gently: keep going round a little while swinging towards the peak
		local Pc, hd = P0, dirOf(th + math.pi / 2) * sense
		local Q = C + d * (r + 60) -- aim for the far side of the peak
		for _ = 1, 400 do
			local want = (Q - Pc).Unit
			local a0 = math.atan2(hd.Y, hd.X)
			local da = math.clamp(wrap(math.atan2(want.Y, want.X) - a0), -math.rad(8), math.rad(8)) -- (radius ~43, tighter than the loop)
			hd = V2(math.cos(a0 + da), math.sin(a0 + da))
			Pc += hd * step; add(Pc)
			if math.abs(da) < 1e-3 or (Q - Pc).Magnitude < 2 * step then break end
		end
		local passed = false
		for _ = 1, 400 do
			Pc += hd * step; add(Pc); through += step
			if (Pc - C):Dot(hd) > 20 then passed = true end
			if passed and h(Pc) < H + 2 then break end
		end
		for _ = 1, 8 do Pc += hd * step; add(Pc) end -- the lookout
	end
	return pts, { hairpins = hairpins, why = why, endH = H, endR = r, phase = phase, through = through }
end
-- built 2026-11-12 (Ashfell range)
D.built = {
	{ name = "AshfellLoop_1", width = 24, kind = "Mountain", maxGrade = 0.12, pts = {
		{ 396, 2003 },
		{ 200, 2050 },
		{ -22, 2090 },
		{ -370, 2177 },
		{ -560, 2262 },
		{ arc = { -630, 2316, 54, -90, -270, 10 } },
		{ -560, 2370 },
		{ -360, 2418 },
		{ arc = { -300, 2481, 62, -90, 90, 10 } },
		{ -360, 2543 },
		{ -560, 2605 },
		{ arc = { -648, 2664, 56, -90, -270, 10 } },
		{ -600, 2722 },
		{ -540, 2735 },
		{ arc = { -540, 2785, 50, -90, 90, 10 } },
		{ -620, 2836 },
		{ -891, 2837 },
	}},
	{ name = "AshfellLoop_2", width = 24, kind = "Mountain", maxGrade = 0.12, joinStart = { "AshfellLoop_1", "end" }, joinEnd = { "AshfellLoop_1", "start" }, pts = {
		{ -891, 2837 },
		{ -1109, 2907 },
		{ -1205, 3060 },
		{ -1215, 3140 },
		{ -1170, 3180 },
		{ -1080, 3195 },
		{ arc = { -996, 3264, 52, -90, 90, 10 } },
		{ -1080, 3330 },
		{ -1200, 3380 },
		{ arc = { -1274, 3446, 52, -90, -270, 10 } },
		{ -1180, 3520 },
		{ -1031, 3603 },
		{ -935, 3820 },
		{ -544, 3907 },
		{ -239, 3846 },
		{ -40, 3800 },
		{ arc = { 22, 3733, 61, 90, -90, 12 } },
		{ -60, 3668 },
		{ -150, 3632 },
		{ arc = { -170, 3568, 52, 90, 270, 10 } },
		{ -100, 3500 },
		{ 170, 3429 },
		{ 500, 3324 },
		{ 848, 3324 },
		{ 1109, 3211 },
		{ 1457, 3168 },
		{ 1880, 3152 },
		{ arc = { 1945, 3098, 52, 90, -90, 10 } },
		{ 1880, 3044 },
		{ 1650, 2995 },
		{ arc = { 1580, 2942, 52, 90, 270, 10 } },
		{ 1650, 2888 },
		{ 1780, 2864 },
		{ 1930, 2840 },
		{ 1990, 2800 },
		{ 2040, 2720 },
		{ 2076, 2646 },
		{ 2119, 2429 },
		{ 2015, 2211 },
		{ 1815, 2055 },
		{ 1600, 2010 },
		{ 1554, 2080 },
		{ 1554, 2180 },
		{ arc = { 1502, 2229, 52, 0, 180, 10 } },
		{ 1450, 2180 },
		{ 1450, 2070 },
		{ arc = { 1397, 2020, 52, 0, -180, 10 } },
		{ 1345, 2080 },
		{ 1345, 2190 },
		{ 1240, 2200 },
		{ 1109, 2177 },
		{ 717, 2072 },
		{ 500, 2025 },
		{ 396, 2003 },
	}},
	{ name = "AshfellMiddle_A", width = 20, kind = "Mountain", maxGrade = 0.13, joinStart = { "AshfellLoop_1", 239, 2037 }, joinEnd = { "AshfellLoop_2", 309, 3384 }, pts = {
		{ 239, 2037 },
		{ 222, 2298 },
		{ 360, 2333 },
		{ arc = { 413, 2377, 43.5, -90, 90, 8 } },
		{ 360, 2420 },
		{ 65, 2437 },
		{ arc = { 65, 2481, 43.5, -90, -270, 8 } },
		{ 120, 2524 },
		{ 369, 2559 },
		{ arc = { 370, 2611, 52, -90, 90, 9 } },
		{ 320, 2663 },
		{ 22, 2698 },
		{ arc = { 22, 2742, 43.5, -90, -270, 8 } },
		{ 80, 2785 },
		{ 326, 2837 },
		{ arc = { 326, 2881, 43.5, -90, 90, 8 } },
		{ 280, 2924 },
		{ 109, 2976 },
		{ arc = { 109, 3020, 43.5, -90, -270, 8 } },
		{ 160, 3063 },
		{ 257, 3168 },
		{ 309, 3384 },
	}},
	{ name = "AshfellMiddle_B", width = 20, kind = "Mountain", maxGrade = 0.13, joinStart = { "AshfellMiddle_A", 257, 3168 }, joinEnd = { "AshfellLoop_2", 1780, 2864 }, pts = {
		{ 257, 3168 },
		{ 587, 3150 },
		{ 691, 3133 },
		{ 691, 2930 },
		{ arc = { 735, 2890, 43.5, 180, 360, 8 } },
		{ 778, 2930 },
		{ 778, 3060 },
		{ arc = { 822, 3098, 43.5, 180, 0, 8 } },
		{ 865, 3060 },
		{ 865, 2880 },
		{ 880, 2800 },
		{ 960, 2740 },
		{ 1239, 2594 },
		{ 1543, 2629 },
		{ 1780, 2864 },
	}},
	{ name = "AshfellMiddle_C", width = 20, kind = "Mountain", maxGrade = 0.13, joinStart = { "AshfellLoop_2", 1109, 2177 }, joinEnd = { "AshfellMiddle_B", 1150, 2628 }, pts = {
		{ 1109, 2177 },
		{ 1126, 2281 },
		{ 1200, 2298 },
		{ arc = { 1239, 2342, 43.5, -90, 90, 8 } },
		{ 1200, 2385 },
		{ 891, 2403 },
		{ arc = { 891, 2446, 43.5, -90, -270, 8 } },
		{ 950, 2490 },
		{ 1150, 2520 },
		{ 1150, 2628 },
	}},
	{ name = "AshfellRoad", width = 24, kind = "Mountain", maxGrade = 0.10, startY = 0.2, joinEnd = { "AshfellLoop_1", "start" }, bridgeRiver = true, pts = {
		{ 150, 814 },
		{ 150, 840 },
		{ 150, 880 },
		{ 150, 925 },
		{ 160, 1000 },
		{ 190, 1168 },
		{ 60, 1420 },
		{ 300, 1680 },
		{ 380, 1900 },
		{ 396, 2003 },
	}},
}

-- DRAFTS for the Southern range (not built: they need re-routing to suit the land, see mountains-plan.md)
D.drafts = {
	{ name = "SouthValleyLoop", width = 24, kind = "Mountain", maxGrade = 0.12, overHighway = true, pts = {
		{ 848, 3324 },
		{ 940, 3380 },
		{ 1010, 3520 },
		{ 1080, 3900 },
		{ 1160, 4440 },
		{ arc = { 1320, 4630, 75, -60, 90, 8 } }, -- (round 24: was a sharp V at 1400, 4580)
		{ 920, 4683 },
		{ arc = { 840, 4760, 80, -90, -270, 10 } },
		{ 920, 4840 },
		{ 1420, 4920 },
		{ arc = { 1500, 5000, 80, -90, 90, 10 } },
		{ 1420, 5080 },
		{ 900, 5160 },
		{ 800, 5500 },
		{ 700, 5800 },
		{ 400, 6100 },
		{ 0, 6400 }, -- (round 24: the zig-zag to 120, 6470 removed)
		{ -480, 6560 },
		{ arc = { -560, 6640, 80, -90, -270, 10 } },
		{ -480, 6720 },
		{ 120, 6800 },
		{ arc = { 200, 6880, 80, -90, 90, 10 } },
		{ 120, 6960 },
		{ -500, 7040 },
		{ -640, 7300 },
		{ -1200, 7240 },
		{ -1700, 7100 },
		{ -2320, 6960 },
		{ arc = { -2400, 6880, 80, 90, 270, 10 } },
		{ -2320, 6800 },
		{ -1840, 6680 },
		{ arc = { -1760, 6600, 80, 90, -90, 10 } },
		{ -1840, 6520 },
		{ -2360, 6400 },
		{ arc = { -2440, 6320, 80, 90, 270, 10 } },
		{ -2360, 6240 },
		{ -1840, 6120 },
		{ -1700, 5600 },
		{ -1400, 5000 },
		{ -1080, 4360 },
		{ -1000, 3950 },
		{ -983, 3712 },
	}},
	{ name = "SouthEastRoad", width = 22, kind = "Mountain", maxGrade = 0.12, pts = {
		{ 700, 5800 },
		{ 1300, 5900 },
		{ 1700, 5880 },
		{ 2500, 5920 },
		{ 3080, 5800 },
		{ arc = { 3160, 5720, 80, 90, -90, 10 } },
		{ 3080, 5640 },
		{ 2580, 5560 },
		{ arc = { 2500, 5480, 80, 90, 270, 10 } },
		{ 2580, 5400 },
		{ 3080, 5320 },
		{ arc = { 3160, 5240, 80, 90, -90, 10 } },
		{ 3040, 4700 },
		{ 2500, 4280 },
		{ 2175, 4199 }, { 2159, 4197 }, { 2144, 4199 }, { 2130, 4205 }, { 2117, 4215 }, { 2108, 4227 }, { 2102, 4241 }, { 2100, 4257 }, -- (round 24: was a sharp V at 2100, 4180)
		{ 2100, 4400 },
		{ arc = { 2000, 4480, 100, 0, 180, 10 } },
		{ 1900, 4400 },
		{ 1900, 4222 }, { 1898, 4208 }, { 1894, 4195 }, { 1887, 4184 }, { 1877, 4174 }, { 1865, 4167 }, { 1852, 4163 }, { 1839, 4162 }, -- (round 24: was a sharp V at 1900, 4160)
		{ 1500, 4170 },
		{ 1300, 4290 },
		{ 1150, 4370 }, -- joins the valley loop where it's on the ground (not on the highway bridge)
	}},
	{ name = "SummitRoad", width = 20, kind = "Mountain", maxGrade = 0.13, pts = {
		{ -640, 7300 },
		{ -500, 7400 },
		{ 80, 7520 },
		{ arc = { 160, 7600, 80, -90, 90, 10 } },
		{ 80, 7680 },
		{ -480, 7760 },
		{ arc = { -560, 7840, 80, -90, -270, 10 } },
		{ -480, 7920 },
		{ 80, 8000 },
		{ arc = { 160, 8080, 80, -90, 90, 10 } },
		{ 80, 8160 },
		{ 10, 8190 },
	}},
}

-- Southern range (built 2026-11-13): the drafts, joined onto the Ashfell loop and each other,
-- with viaducts where they'd sit high above the land and bridges over the highway
do
	local function draft(name) for _, d in ipairs(D.drafts) do if d.name == name then return d end end end
	local sv = draft("SouthValleyLoop")
	sv.joinStart = { "AshfellLoop_2", 848, 3324 }; sv.joinEnd = { "AshfellLoop_2", -983, 3712 }
	sv.overHighway = true; sv.viaducts = true
	-- creator 2026-11-13: on the ground with tunnels, bridges only over the highway
	for _, d in ipairs({ sv, draft("SouthEastRoad"), draft("SummitRoad") }) do d.lowRoad = true; d.tunnelCut = 24 end
	local se = draft("SouthEastRoad")
	se.joinStart = { "SouthValleyLoop", 700, 5800 }; se.joinEnd = { "SouthValleyLoop", 1150, 4370 }
	se.viaducts = true
	local su = draft("SummitRoad")
	su.joinStart = { "SouthValleyLoop", -640, 7300 }
	su.viaducts = true
	-- (round 24, creator 01:00) the highway crossings become their own wide roads: old stone viaducts, 32 wide
	local vE = { name = "HighwayViaduct_E", width = 32, kind = "Mountain", maxGrade = 0.12, taper = { w0 = 24, len = 70 },
		pts = { { 848, 3324 }, { 940, 3380 }, { 1010, 3520 }, { 1080, 3900 }, { 1137, 4285 } },
		joinStart = { "AshfellLoop_2", 848, 3324 }, overHighway = true, viaducts = true, viaductRoad = true, partDeck = true, tunnels = false }
	local vW = { name = "HighwayViaduct_W", width = 32, kind = "Mountain", maxGrade = 0.12, taper = { w0 = 24, len = 70 },
		pts = { { -1358, 4916 }, { -1080, 4360 }, { -1000, 3950 }, { -983, 3712 } },
		joinStart = { "SouthValleyLoop", "end" }, joinEnd = { "AshfellLoop_2", -983, 3712 }, overHighway = true, viaducts = true, viaductRoad = true, partDeck = true, tunnels = false }
	local svPts = { { 1137, 4285 } }
	local on = false
	for _, p in ipairs(sv.pts) do
		if p[1] == 1160 and p[2] == 4440 then on = true end
		if on then svPts[#svPts + 1] = p end
		if p[1] == -1400 and p[2] == 5000 then break end
	end
	svPts[#svPts + 1] = { -1358, 4916 }
	sv.pts = svPts
	sv.joinStart = { "HighwayViaduct_E", "end" }; sv.joinEnd = nil
	sv.overHighway = nil; sv.viaducts = nil
	-- peak roads: made by D.walkUp on the (steeper) peaks, many hairpins, a loop near the top, a tunnel through the top
	local function peakGen(peakIndex, sense, def0, extra)
		return function(MR, sp)
			local MT = MR.MT
			local pk = MT.peaksB[peakIndex]
			local st = sp or def0
			local o = { start = st, peak = { pk.x, pk.z }, face = math.atan2(st[2] - pk.z, st[1] - pk.x), half = math.rad(25),
				grade = 0.075, rho = 36, rSpiral = 180, spiralSlope = 1.1, rEnd = 110, topH = MT.hAll(pk.x, pk.z) - 140, sense = sense, throughPeak = false } -- (creator 05:17: the turn into the top tunnel was a mess; the road now ends at a lookout)
			for k, v in pairs(extra or {}) do o[k] = v end
			return (D.walkUp(MR, o))
		end
	end
	su.pts = nil; su.gen = peakGen(7, 1, { -640, 7300 }, { spiralSlope = 1.0 }); su.viaducts = nil -- the Summit cone is too steep for hairpins: it spirals
	su.smooth = 90; su.tunnelCut = 24; su.cutSlope = 2.2; su.fillSlope = 2.0; su.maxGrade = 0.12; su.maxFill = 30
	local gf = { name = "GorseFellRoad", width = 20, kind = "Mountain", maxGrade = 0.12, gen = peakGen(1, -1, { 300, 6180 }),
		joinStart = { "SouthValleyLoop", 300, 6180 }, lowRoad = true, smooth = 90, tunnelCut = 20, cutSlope = 2.2, fillSlope = 2.0, maxFill = 30 }
	table.insert(D.built, vE); table.insert(D.built, sv); table.insert(D.built, vW)
	-- round 28: a spiral road up South Pike too (creator wanted cliff buildings on the other mountains), from the valley loop
	-- (walking straight at the peak from the loop dips into a hollow and gives up, so: a short lead-in to the foot, then the walker)
	local spkWalk = peakGen(4, 1, { 500, 7300 })
	local function spkGen(MR, sp)
		local st = sp or { 247, 6941 }
		local pts = { { st[1], st[2] }, { 380, 7130 } }
		for _, p in ipairs(spkWalk(MR, nil)) do pts[#pts + 1] = p end
		return pts
	end
	local spk = { name = "SouthPikeRoad", width = 20, kind = "Mountain", maxGrade = 0.12, gen = spkGen,
		joinStart = { "SouthValleyLoop", 247, 6941 }, lowRoad = true, smooth = 90, tunnelCut = 22, cutSlope = 2.2, fillSlope = 2.0, maxFill = 30 }
	table.insert(D.built, se); table.insert(D.built, su); table.insert(D.built, gf); table.insert(D.built, spk)
	-- village lanes (round 25): narrow gravel lanes, no walls, follow the ground
	local function lane(name, pts, joinStart, joinEnd)
		table.insert(D.built, { name = name, width = 12, kind = "Lane", maxGrade = 0.13, pts = pts, joinStart = joinStart, joinEnd = joinEnd,
			lowRoad = true, maxFill = 4, tunnels = false, noWalls = true, surface = Enum.Material.Ground, snapJoin = true, vSmooth = 12 })
	end
	lane("AshfellLane_Mill", { { 338, 1786 }, { 270, 1772 }, { 190, 1790 }, { 110, 1830 } }, { "AshfellRoad", 338, 1786 })
	lane("AshfellLane_Back", { { 305, 1697 }, { 380, 1676 }, { 460, 1686 }, { 540, 1728 } }, { "AshfellRoad", 305, 1697 })
	-- Gorsedale at the high pass (round 25b): the village centre is just west of the pass junction, where the road is level
	lane("GorsedaleLane_Fell", { { -705, 7262 }, { -708, 7150 }, { -750, 7080 }, { -850, 6975 } }, { "SouthValleyLoop", -705, 7262 })
	lane("GorsedaleLane_Knoll", { { -628, 7330 }, { -560, 7360 }, { -470, 7385 }, { -380, 7360 } }, { "SummitRoad", -628, 7330 })
	lane("GorsedaleLane_Mill", { { -860, 7258 }, { -870, 7340 }, { -840, 7420 } }, { "SouthValleyLoop", -860, 7258 })
	lane("GorsedaleLane_Ford", { { -712, 7115 }, { -680, 7040 }, { -640, 6990 }, { -612, 6960 }, { -560, 6920 }, { -480, 6900 } }, { "GorsedaleLane_Fell", -712, 7115 })
	-- round 27: rough track along the green foot of the Summit cone (base hut, farm, chapel, chalets)
	lane("SummitLane_Foot", { { -476, 7957 }, { -430, 7962 }, { -370, 7950 }, { -300, 7945 }, { -240, 7950 }, { -170, 7955 }, { -100, 7962 }, { -30, 7958 } }, { "SummitRoad", -476, 7957 })
	lane("AshfellLane_Church", { { 476, 1896 }, { 540, 1880 }, { 610, 1872 }, { 655, 1868 }, { 690, 1872 } }) -- ends at the graveyard gate
	-- round 32: the two roads from the J3 highway roundabout (HighwayExtBuilder, centre -572.6, 1277.7) in the foothills
	-- west of Ashfell: one east to AshfellRoad, one up to the Ashfell loop. They start at the roundabout's edge (r 58).
	-- Round 32b: no roundabout any more. J3Road_Ashfell carries straight on from the end of the J3 highway
	-- (HighwayExtBuilder HB.buildJ3End, which ends at s 180; this road starts at s 176, in line with it, flat at 0.2)
	-- and rises gently (90 studs) to the normal mountain road height. J3Road_Loop leaves it later as a T-junction.
	table.insert(D.built, { name = "J3Road_Ashfell", width = 24, kind = "Mountain", maxGrade = 0.10, startY = 0.2, snapJoin = true, rampStart = 90, easeEnd = 100,
		joinEnd = { "AshfellRoad", 71, 1404 }, pts = { { -488.9, 1258.1 }, { -450.0, 1249.0 }, { -380, 1252 }, { -300, 1276 }, { -140, 1325 }, { -10, 1385 }, { 71, 1404 } } })
	table.insert(D.built, { name = "J3Road_Loop", width = 24, kind = "Mountain", maxGrade = 0.10, snapJoin = true,
		joinStart = { "J3Road_Ashfell", -380, 1252 }, joinEnd = { "AshfellLoop_1", -20, 2090 },
		pts = { { -380, 1252 }, { -372, 1320 }, { -360, 1430 }, { -330, 1580 }, { -290, 1740 }, { -140, 1925 }, { -50, 2045 }, { -20, 2090 } } })
	for _, d in ipairs({ vE, vW }) do d.lowRoad = true end
end

local function yAt(def, where, x)
	if where == "start" then return def.S[1].y end
	if where == "end" then return def.S[#def.S].y end
	local best, by = 1e9, 0
	for _, s in ipairs(def.S) do
		local d = (s.pos - Vector3.new(where, 0, x)).Magnitude
		if d < best then best = d; by = s.y end
	end
	return by
end

-- add + prepare every built road, in order
function D.addAll(MR)
	for _, src in ipairs(D.built) do
		local d = table.clone(src)
		-- the point on the joined road nearest a join point
		local function snapPoint(j)
			if j and type(j[2]) == "number" and MR.roads[j[1] ] then
				local best, bp = 1e9, nil
				for _, s in ipairs(MR.roads[j[1] ].S) do
					local dd = (s.pos - Vector3.new(j[2], 0, j[3])).Magnitude
					if dd < best then best = dd; bp = s.pos end
				end
				if bp then return { bp.X, bp.Z } end
			end
			return nil
		end
		if src.gen then
			d.pts = src.gen(MR, snapPoint(src.joinStart)) -- generated roads (peak roads)
		else
			d.pts = table.clone(src.pts)
		end
		-- snap the first/last point exactly onto the road it joins
		local function snap(j, idx)
			local q = snapPoint(j)
			if q then d.pts[idx] = q end
		end
		if src.viaducts or src.snapJoin then -- only the Southern roads and the lanes (the Ashfell roads stay exactly as built)
			snap(src.joinStart, 1)
			snap(src.joinEnd, #d.pts)
		end
		if d.joinStart then d.startY = yAt(MR.roads[d.joinStart[1] ], d.joinStart[2], d.joinStart[3]) end
		if d.joinEnd then d.endY = yAt(MR.roads[d.joinEnd[1] ], d.joinEnd[2], d.joinEnd[3]) end
		if d.viaducts then d.wallRayInclude = { workspace.Terrain, workspace.Baseplate, workspace.Roads.Highway } end
		if d.bridgeRiver then
			d.pin = function(s)
				local z = s.pos.Z
				if z <= 880 then return 0.2 + 5.8 * math.clamp((z - 814) / 66, 0, 1), z < 926 end
				if z <= 900 then return 6.0, true end
				if z <= 926 then return 6.0 - 1.2 * (z - 900) / 26, true end
				return nil, false
			end
			d.wallRayInclude = { workspace.Terrain, workspace.Baseplate, workspace.Town.SouthDistrict.Extras.River }
		end
		if src.rampStart then
			-- starts at a roundabout at ground level (0.2): real asphalt pieces rising to the normal 3.0 over the first studs
			local L = src.rampStart
			-- (round 32b: the real pieces run on 14 studs past the top of the rise, flat at 3.0, so they overlap the
			-- terrain road; before, the last piece was only a guide and left a gap = "a huge bump on that road")
			d.pin = function(s)
				if s.dist <= L + 14 then return 0.2 + 2.8 * MR.MT.ss(0, L, s.dist), true end
				return nil, false
			end
		end
		MR.add(d)
		MR.prepare(MR.roads[d.name])
		if src.easeEnd then
			-- round 32b: no crest just before the join - the last easeEnd studs ease straight to the joined road's height
			local S = d.S
			local L = S[#S].dist
			local a0 = L - src.easeEnd
			local y0
			for _, s in ipairs(S) do if s.dist >= a0 then y0 = y0 or s.y; s.y = y0 + (S[#S].y - y0) * MR.MT.ss(a0, L, s.dist) end end
		end
		-- peak roads: trim the end back to where the road meets the ground (no lookout on a tall bank)
		if src.trimEnd then
			local S = d.S
			local k = #S
			while k > 1 and S[k].y - MR.MT.hAll(S[k].pos.X, S[k].pos.Z) > src.trimEnd and S[#S].dist - S[k].dist < 700 do k -= 1 end
			if k < #S then
				local cut = S[k].pos
				local best, bi = 1e9, #d.ctrl
				for i, p in ipairs(d.ctrl) do
					local dd = (Vector3.new(p[1], 0, p[2]) - Vector3.new(cut.X, 0, cut.Z)).Magnitude
					if dd < best then best = dd; bi = i end
				end
				local nc = {}
				for i = 1, bi do nc[i] = d.ctrl[i] end
				d.ctrl = nc
				MR.prepare(d)
			end
		end
	end
	-- junction points (where a road meets another one part-way along)
	local pts = {}
	for _, src in ipairs(D.built) do
		for _, j in ipairs({ src.joinStart, src.joinEnd }) do
			if j and type(j[2]) == "number" then pts[#pts + 1] = { j[2], j[3] } end
		end
	end
	if MR.tidyTunnels then MR.tidyTunnels(pts, 50) end
end

-- extras that sit on top of the roads (rebuilt after MR.buildDeck)
function D.extras(MR)
	local road = MR.roads.AshfellRoad
	if not (road and road.model) then return end
	local m = road.model
	local function part(name, size, cf, color, mat, parent, mark)
		local p = Instance.new("Part")
		p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = mat; p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		if mark then p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.CastShadow = false end
		p.Parent = parent
		return p
	end
	local function deckTop(z) return road.pin({ pos = Vector3.new(150, 0, z) }) or 4.8 end
	local br = Instance.new("Model"); br.Name = "RiverBridge"; br.Parent = m
	local stone = Color3.fromRGB(140, 134, 124)
	for z = 840, 918, 6 do
		local zc = z + 3
		local top = deckTop(zc) - 1
		local inRiver = math.clamp((zc - 850) / 60, 0, 1)
		local bottom = 0.3 + 3.2 * math.sin(math.pi * inRiver)
		if top - bottom > 0.6 then
			part("Arch", Vector3.new(29, top - bottom, 6.2), CFrame.new(150, (top + bottom) / 2, zc), stone, Enum.Material.Cobblestone, br)
		end
	end
	part("Abutment_N", Vector3.new(30, 3.3, 8), CFrame.new(150, 0.15, 846), stone, Enum.Material.Slate, br)
	part("Abutment_S", Vector3.new(30, 5.1, 8), CFrame.new(150, 1.6, 914), stone, Enum.Material.Slate, br)
	for _, z in ipairs({ 816.6, 818.2 }) do
		for x = 138.8, 148.8, 3 do
			part("GiveWay", Vector3.new(2, 0.05, 0.4), CFrame.new(x + 1, 0.23, z), Color3.fromRGB(235, 235, 230), Enum.Material.SmoothPlastic, m, true)
		end
	end
end

return D
