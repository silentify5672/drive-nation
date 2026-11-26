-- HighwayExtBuilder (developer tool, used by Claude in Studio): the long highway (round 16).
-- Layout: the SOUTH RING runs from the west highway roundabout, out west, round the far south and back in to
-- the east highway roundabout (one non-stop road). The NORTH LOOP leaves it at two flyover junctions:
--   J1 (west, near -1617,-508) and J2 (east, near 2178,482). Each is a "directional T" (drive on the left):
--     M1 left turn at ground, M3 left turn at ground, M4 right turn on a flyover (level 1, 17 high),
--     M2 right turn on a higher flyover (level 2, 34 high) that crosses over M4. Nobody ever stops.
-- Cross-section of the main roads (each side of the centre line): 2 centre strip, 2 margin, 2 lanes of 14,
-- 10 hard shoulder; inner edge line at 4, dashed lane line at 18, shoulder line at 32, edge 42, guard rail 44.
-- HB.build() = everything (ground, roads, ramps, map copies, route data); HB.signs() = blue signs.
-- The ramp design was checked first (bends, slopes, bridge clearances) - see claude/next-steps.md.
local HB = {}
local V = Vector3.new
local Y_ROAD = 0.2
local Roads = workspace.Roads

HB.HALF = 42
HB.NEND = 520 -- the north loop ends this far from the through road; the ramps take over from there
HB.L1, HB.L2 = 17, 34
HB.RAMP_HALF = 10
HB.RB = {
	W = { c = V(-860, 0, -700), rOut = 58 },
	E = { c = V(860, 0, -700), rOut = 58 },
}

local function leftN(u) return V(u.Z, 0, -u.X) end
local function frameFromEx(O, ex) ex = ex.Unit return { O = O, ex = ex, ez = V(-ex.Z, 0, ex.X) } end
local function frameFromEz(O, ez) ez = ez.Unit return { O = O, ex = V(ez.Z, 0, -ez.X), ez = ez } end
HB.J = {
	J1 = frameFromEx(V(-1617, 0, -508), V(-1445, 0, -561) - V(-1784, 0, -441)),
	J2 = frameFromEz(V(2178, 0, 482), -V(0.893, 0, -0.451)), -- the north loop comes in from the east
	-- J3 (round 32): on the west side of the South Ring; its branch goes IN (east) into the Ashfell foothills.
	-- Round 32b (creator 03:30): no roundabout at its end any more: the highway ends gradually (HB.buildJ3End):
	-- 2 lanes each way -> 1 lane each way, the barrier ends, the two sides come together, the lines fade out,
	-- and it carries on as the mountain road J3Road_Ashfell (MountainRoadDefs), which J3Road_Loop leaves later
	J3 = frameFromEz(V(-1624, 0, 1524.5), V(-0.9735, 0, 0.2285)),
	-- JT (round 33, creator 03:30): the town junction. The South Ring now runs straight through town (no more
	-- roundabouts), on the ground, dipping under MainRoad (x 0). +x' = east, +z' = the town side (westbound side).
	-- (round 34: the town section moved 250 south to z -950, to make room for the curved slip roads)
	JT = frameFromEx(V(0, 0, -950), V(1, 0, 0)),
}
-- the dip under the MainRoad bridge: the highway is 14 lower for |x| < 60 and back on the ground by |x| 340
HB.DIP = { depth = 14, x0 = 60, x1 = 340, zc = -950, zHalf = 80 }
function HB.dipY(p)
	local d = HB.DIP
	if math.abs(p.Z - d.zc) > d.zHalf or math.abs(p.X) >= d.x1 then return 0.2 end
	local t = math.clamp((math.abs(p.X) - d.x0) / (d.x1 - d.x0), 0, 1)
	return 0.2 - d.depth * (1 - t * t * (3 - 2 * t))
end
for nm, j in HB.J do j.name = nm end
HB.J3_RB = 560 -- (old: the J3 roundabout centre was this far past the branch end; unused)
HB.J3_END = 470 -- the J3 branch (dual carriageway) runs this far past NEND, then the ending zone starts
local function L2W(j, x, z) return j.O + j.ex * x + j.ez * z end
local function xz(p) return { p.X, p.Z } end

-- control points (x, z)
local WEST = { { -860, -700 }, { -1000, -700 }, { -1230, -645 }, { -1445, -561 }, { -1617, -508 } }
local SOUTH = { { -1617, -508 }, { -1784, -441 }, { -1905, -230 }, { -1880, 512 }, { -1560, 2012 }, { -1880, 3450 },
	{ -1420, 4172 }, { -627, 4382 }, { 33, 4232 }, { 693, 3632 }, { 1221, 3392 }, { 2013, 3422 },
	{ 2310, 2912 }, { 2400, 2192 }, { 2760, 1350 }, { 2620, 940 }, { 2303, 611 }, { 2178, 482 } }
local EAST = { { 860, -700 }, { 1000, -700 }, { 1400, -840 }, { 1800, -760 }, { 2010, -380 }, { 2090, 80 }, { 2178, 482 } }
-- round 33: one closed loop. It starts and ends under the MainRoad bridge (0, -700), heading west through town.
-- round 34: through town at z -950 (was -700), long gentle bends back to the old line by x -1230 / 1400
local SR = { { 0, -950 }, { -450, -950 }, { -850, -820 } }
for i = 3, #WEST do table.insert(SR, WEST[i]) end
for i = 2, #SOUTH do table.insert(SR, SOUTH[i]) end
for i = #EAST - 1, 3, -1 do table.insert(SR, EAST[i]) end
table.insert(SR, { 900, -905 })
table.insert(SR, { 450, -950 })
table.insert(SR, { 0, -950 })
local NR = { xz(L2W(HB.J.J1, 0, -HB.NEND)), xz(L2W(HB.J.J1, 0, -HB.NEND - 160)),
	{ -1848, -2188 }, { -1419, -3388 }, { -1386, -4288 }, { -957, -4948 }, { -297, -5128 }, { 363, -4948 }, { 1023, -4648 },
	{ 1683, -4768 }, { 2409, -5068 }, { 2739, -4948 }, { 2805, -4168 }, { 2343, -2788 }, { 2805, -1588 }, { 2860, -988 },
	{ 2990, -380 }, { 2960, 40 }, xz(L2W(HB.J.J2, 0, -HB.NEND - 160)), xz(L2W(HB.J.J2, 0, -HB.NEND)) }
local J3R = { xz(L2W(HB.J.J3, 0, -HB.NEND)), xz(L2W(HB.J.J3, 0, -HB.NEND - 160)), xz(L2W(HB.J.J3, 0, -HB.NEND - HB.J3_END)) }
HB.ROUTES = {
	{ name = "SouthRing", pts = SR, closed = true, yAt = HB.dipY },
	{ name = "NorthLoop", pts = NR, branchStart = true, branchEnd = true },
	{ name = "J3Link", pts = J3R, branchStart = true, openEnd = true },
}

---------------------------------------------------------------- geometry
local function catmull(P, step)
	local n = #P
	local ext = { P[1] + (P[1] - P[2]) }
	for i = 1, n do ext[i + 1] = P[i] end
	ext[n + 2] = P[n] + (P[n] - P[n - 1])
	local pts = {}
	for i = 2, n do
		local p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
		local function tj(t, a, b) return t + math.sqrt(math.max((b - a).Magnitude, 0.01)) end
		local t0 = 0
		local t1 = tj(t0, p0, p1)
		local t2 = tj(t1, p1, p2)
		local t3 = tj(t2, p2, p3)
		local m = math.max(2, math.ceil((p2 - p1).Magnitude / step))
		for k = 0, m - 1 do
			local t = t1 + (t2 - t1) * k / m
			local A1 = p0 * ((t1 - t) / (t1 - t0)) + p1 * ((t - t0) / (t1 - t0))
			local A2 = p1 * ((t2 - t) / (t2 - t1)) + p2 * ((t - t1) / (t2 - t1))
			local A3 = p2 * ((t3 - t) / (t3 - t2)) + p3 * ((t - t2) / (t3 - t2))
			local B1 = A1 * ((t2 - t) / (t2 - t0)) + A2 * ((t - t0) / (t2 - t0))
			local B2 = A2 * ((t3 - t) / (t3 - t1)) + A3 * ((t - t1) / (t3 - t1))
			table.insert(pts, B1 * ((t2 - t) / (t2 - t1)) + B2 * ((t - t1) / (t2 - t1)))
		end
	end
	table.insert(pts, P[n])
	return pts
end
local function toV(list) local out = {} for _, q in list do table.insert(out, V(q[1], 0, q[2])) end return out end
local function arclen(pts) local s = { 0 } for i = 2, #pts do s[i] = s[i - 1] + (pts[i] - pts[i - 1]).Magnitude end return s end
local function resample(pts, step)
	local out = { pts[1] }
	local acc = 0
	for i = 2, #pts do
		local a, b = pts[i - 1], pts[i]
		local d = (b - a).Magnitude
		while acc + d >= step and d > 1e-9 do
			local t = (step - acc) / d
			a = a + (b - a) * t
			table.insert(out, a)
			d = (b - a).Magnitude
			acc = 0
		end
		acc += d
	end
	if (out[#out] - pts[#pts]).Magnitude > 0.5 then table.insert(out, pts[#pts]) end
	return out
end

local function trim(pts, cA, rA, cB, rB)
	local out = {}
	local started = cA == nil
	for i = 1, #pts do
		local p = pts[i]
		if not started then
			local dA = (p - cA).Magnitude
			if dA >= rA and i > 1 then
				local q = pts[i - 1]
				local a0 = (q - cA).Magnitude
				table.insert(out, q:Lerp(p, (rA - a0) / (dA - a0)))
				started = true
			end
		end
		if started then
			if cB and (p - cB).Magnitude <= rB and i > 1 then
				local q = pts[i - 1]
				local b0 = (q - cB).Magnitude
				table.insert(out, q:Lerp(p, (b0 - rB) / (b0 - (p - cB).Magnitude)))
				break
			end
			table.insert(out, p)
		end
	end
	return out
end

local function simplifyTol(pts, tol, maxLen)
	local out = { 1 }
	local a = 1
	while a < #pts do
		local best = a + 1
		local b = a + 2
		while b <= #pts do
			local A, B = pts[a], pts[b]
			if (B - A).Magnitude > maxLen then break end
			local d = (B - A).Unit
			local ok = true
			for k = a + 1, b - 1 do
				local w = pts[k] - A
				if (w - d * w:Dot(d)).Magnitude > tol then ok = false break end
			end
			if not ok then break end
			best = b
			b += 1
		end
		table.insert(out, best)
		a = best
	end
	return out
end

-- the route as vertices (straight pieces between them), trimmed at the town roundabouts
function HB.vertices(route)
	local dense = catmull(toV(route.pts), 2)
	local A, B = route.from and HB.RB[route.from], route.to and HB.RB[route.to]
	dense = trim(dense, A and A.c, A and A.rOut - 1, B and B.c, B and B.rOut - 1)
	local idx = simplifyTol(dense, 0.12, 100)
	local verts = {}
	for _, i in idx do table.insert(verts, dense[i]) end
	if route.yAt then
		-- short pieces where the road goes up or down (the dip under the MainRoad bridge)
		local out = { verts[1] }
		for i = 2, #verts do
			local a, b = verts[i - 1], verts[i]
			local len = (b - a).Magnitude
			local sloped = false
			for k = 0, 8 do
				local q = a:Lerp(b, k / 8)
				if route.yAt(q) ~= Y_ROAD then sloped = true break end
			end
			if sloped and len > 10 then
				local m = math.ceil(len / 10)
				for k = 1, m - 1 do table.insert(out, a:Lerp(b, k / m)) end
			end
			table.insert(out, b)
		end
		verts = out
	end
	return verts, dense
end

local function mitres(verts)
	local n = #verts
	local segN, m = {}, {}
	for i = 1, n - 1 do segN[i] = leftN((verts[i + 1] - verts[i]).Unit) end
	for i = 1, n do
		local a, b = segN[i - 1] or segN[i], segN[i] or segN[i - 1]
		m[i] = (a + b) / (1 + a:Dot(b))
	end
	return segN, m
end
HB.mitres = mitres

---------------------------------------------------------------- the junction ramps
local ringD, ringS, northD, northS
local branchD, branchS = {}, {} -- each junction's branch, as a dense line starting at the junction end
local function prepRoads()
	ringD = catmull(toV(HB.ROUTES[1].pts), 2); ringS = arclen(ringD)
	northD = catmull(toV(HB.ROUTES[2].pts), 2); northS = arclen(northD)
	branchD.J1, branchS.J1 = northD, northS
	local rev = {}
	for i = #northD, 1, -1 do table.insert(rev, northD[i]) end
	branchD.J2, branchS.J2 = rev, arclen(rev)
	local j3 = catmull(toV(HB.ROUTES[3].pts), 2)
	branchD.J3, branchS.J3 = j3, arclen(j3)
end
-- point on the through road `sd` studs from the junction (+ = local +x'), moved `off` to the local +z' side
local function roadAt(j, sd, off)
	local i0, bd = 1, math.huge
	for i, p in ringD do local d = (p - j.O).Magnitude if d < bd then bd, i0 = d, i end end
	local nxt = ringD[math.min(i0 + 1, #ringD)]
	local fwd = (nxt - ringD[i0]).Unit:Dot(j.ex) > 0
	local target = ringS[i0] + (fwd and sd or -sd)
	-- (the ring is a closed loop since round 33: go round past its start / end)
	if HB.ROUTES[1].closed then target = target % ringS[#ringS] end
	local k = #ringD
	for i = 2, #ringD do if ringS[i] >= target then k = i break end end
	local t = (target - ringS[k - 1]) / math.max(ringS[k] - ringS[k - 1], 1e-9)
	local p = ringD[k - 1] + (ringD[k] - ringD[k - 1]) * t
	local u = (ringD[k] - ringD[k - 1]).Unit
	if not fwd then u = -u end
	return p + V(-u.Z, 0, u.X) * off, u
end
-- point on the north loop `sd` studs out from its junction end, moved `off` to its outbound side
local function northAt(j, sd, off)
	local D, Sx = branchD[j.name], branchS[j.name]
	if sd < 0 then
		local p0, u0 = northAt(j, 0, 0)
		return p0 + u0 * sd + leftN(u0) * off, u0
	end
	local k = #D
	for i = 2, #D do if Sx[i] >= sd then k = i break end end
	local t = (sd - Sx[k - 1]) / math.max(Sx[k] - Sx[k - 1], 1e-9)
	local p = D[k - 1] + (D[k] - D[k - 1]) * t
	local u = (D[k] - D[k - 1]).Unit
	return p + leftN(u) * off, u
end

HB.SHIFT = 150 -- studs to move between offset 60 (own road) and 39 (the extra lane beside the highway)
function HB.rampSpecs(jn)
	local L1, L2 = 19, 37
	if jn == "JT" then
		-- Round 34 town junction (creator 04:29-04:41, Nanyang Flyover picture): TWO-lane slip roads; at Main Road
		-- each splits into two smooth one-lane arms: the left-turn arm (green on the plan) curves round, runs
		-- alongside Main Road and merges with no stopping; the right-turn arm (orange) curves round to the traffic
		-- lights at the Main Road junction (north junction z -790, south junction z -1110). Entry slips: the same in
		-- reverse. The estate roads at x +-860 keep short one-lane slips (left in / left out, town side); between an
		-- estate road and Main Road the joining lane carries straight on as the leaving lane.
		-- Local coords: x' = world x, z' = world z + 950 (+ = town side). "L" = local point + direction.
		-- fromRamp / toRamp: the lane map joins this ramp's start to that ramp's end (or its end to that one's start).
		if not ringD then prepRoads() end
		local pM2, uM2 = roadAt(HB.J.J1, 618, 39)
		local A = 0.857
		local B = 0.514
		local function arm(t) t.narrow = true t.h = { { 0, 0 }, { 1, 0 } } t.startKind = t.startKind or "open" t.finishKind = t.finishKind or "open" return t end
		local list = {
			-- estate slips (single lane)
			{ name = "CE_Off", narrow = true, start = { "T", 1000, 60, -1 }, lead = { 80, 30 }, shift = 80, mids = { { 890, 210 } },
				finish = { "L", 866.5, 350, 0, 1 }, h = { { 0, 0 }, { 1, 0 } }, startKind = "diverge", finishKind = "open" },
			{ name = "CE_On", narrow = true, start = { "L", 853.5, 350, 0, -1 }, mids = { { 835, 200 } }, finish = { "T", 730, 60, -1 },
				trail = { 60, 0 }, shift = 120, h = { { 0, 0 }, { 1, 0 } }, startKind = "open", finishKind = "merge" },
			{ name = "CW_Off", narrow = true, start = { "T", -700, 60, -1 }, lead = { 0, 30 }, shift = 120, mids = { { -830, 220 } },
				finish = { "L", -853.5, 350, 0, 1 }, h = { { 0, 0 }, { 1, 0 } }, startKind = "diverge", finishKind = "open" },
			{ name = "CW_On", narrow = true, start = { "L", -866.5, 350, 0, -1 }, mids = { { -880, 250 } },
				finish = { "P", pM2, -uM2 }, h = { { 0, 0 }, { 1, 0 } }, startKind = "open", finishKind = "merge" },
			-- Main Road slip roads: two-lane trunks
			{ name = "MW_Off", start = { "T", 330, 60, -1 }, lead = { 0, 70 }, mids = { { 260, 85 } },
				finish = { "L", 200, 120, -A, B }, h = { { 0, 0 }, { 1, 0 } }, startKind = "diverge", finishKind = "open" },
			{ name = "MW_On", start = { "L", -200, 120, -A, -B }, mids = { { -260, 85 } }, finish = { "T", -330, 60, -1 },
				trail = { 70, 0 }, h = { { 0, 0 }, { 1, 0 } }, startKind = "open", finishKind = "merge" },
			{ name = "ME_Off", start = { "T", -330, -60, 1 }, lead = { 110, 60 }, mids = { { -260, -85 } },
				finish = { "L", -200, -120, A, -B }, h = { { 0, 0 }, { 1, 0 } }, startKind = "diverge", finishKind = "open" },
			{ name = "ME_On", start = { "L", 200, -120, A, B }, mids = { { 260, -85 } }, finish = { "T", 330, -60, 1 },
				trail = { 60, 110 }, h = { { 0, 0 }, { 1, 0 } }, startKind = "open", finishKind = "merge" },
			-- the arms (one lane each), round 34b (creator 05:14): each pair starts side by side from the trunk's two lanes
			-- (centres 6.5 either side of the trunk's centre line). The LEFT arm runs on, then turns on a radius-60 bend
			-- and ends running alongside Main Road as an extra lane at x' 21 (HB.buildMainRoad adds the lane + taper);
			-- the RIGHT arm bends away on a radius-100 curve and meets the lights junction square-on at x' 14.
		}
		-- each arm is a straight + one circular bend (+ a straight), worked out exactly (no wobbles)
		local function arcPath(p0, d0, R, dT, endX, endZ)
			-- turn from d0 onto dT on radius R so the path ends on the line x = endX (dT along z) or z = endZ (dT along x)
			local function run(L1)
				local pts = {}
				local p, d = p0, d0
				for _ = 1, math.floor(L1) do p = p + d table.insert(pts, p) end
				p = p0 + d0 * L1
				local turn = (d.X * dT.Z - d.Z * dT.X) > 0 and 1 or -1 -- +1: turning from +x towards +z
				local nrm = turn > 0 and V(-d.Z, 0, d.X) or V(d.Z, 0, -d.X)
				local c = p + nrm * R
				local a0 = math.atan2(p.Z - c.Z, p.X - c.X)
				local total = math.acos(math.clamp(d0:Dot(dT), -1, 1))
				local steps = math.max(2, math.ceil(total * R))
				for k = 1, steps do
					local a = a0 + turn * total * k / steps
					table.insert(pts, V(c.X + R * math.cos(a), 0, c.Z + R * math.sin(a)))
				end
				return pts
			end
			-- find the straight length that puts the end of the bend on the target line
			local lo, hi = 0, 400
			for _ = 1, 50 do
				local mid = (lo + hi) / 2
				local pts = run(mid)
				local e = pts[#pts]
				local err = endX and (e.X - endX) or (e.Z - endZ)
				local progress = endX and (-d0.X * (endX > p0.X and -1 or 1)) or 1
				if (endX and ((p0.X > endX) == (err > 0))) or (endZ and ((p0.Z < endZ) == (err < 0))) then lo = mid else hi = mid end
			end
			local pts = run(lo)
			return pts
		end
		local d0 = V(-A, 0, B).Unit
		local leftPts = arcPath(V(203.34, 0, 125.57), d0, 70, V(0, 0, 1), 21, nil)
		local rightPts = arcPath(V(196.66, 0, 114.43), d0, 100, V(-1, 0, 0), nil, 160)
		do -- the right arm runs straight on to the junction (x' 14)
			local e = rightPts[#rightPts]
			local x = e.X - 1
			while x > 14 do table.insert(rightPts, V(x, 0, 160)) x -= 1 end
			table.insert(rightPts, V(14, 0, 160))
		end
		HB.ARM_END_Z = leftPts[#leftPts].Z -- local z' where the left arms become Main Road's extra lane
		local function last(t) return t[#t] end
		local base = {
			Left = { start = { 203.34, 125.57, -A, B }, pts = leftPts, finish = { 21, last(leftPts).Z, 0, 1 } },
			Right = { start = { 196.66, 114.43, -A, B }, pts = rightPts, finish = { 14, 160, -1, 0 } },
		}
		-- MW_Off* = base; ME_Off* = turned round (x, z -> -x, -z); MW_On* / ME_On* = mirrored (x or z) and driven the other way
		local function xf(kind, x, z, dx, dz)
			if kind == "MW_Off" then return x, z, dx, dz end
			if kind == "ME_Off" then return -x, -z, -dx, -dz end
			if kind == "MW_On" then return -x, z, dx, -dz end
			return x, -z, -dx, dz -- ME_On
		end
		for _, kind in { "MW_Off", "ME_Off", "MW_On", "ME_On" } do
			for _, side in { "Left", "Right" } do
				local b = base[side]
				local on = kind:find("_On") ~= nil
				local sx, sz, sdx, sdz = xf(kind, b.start[1], b.start[2], b.start[3], b.start[4])
				local fx, fz, fdx, fdz = xf(kind, b.finish[1], b.finish[2], b.finish[3], b.finish[4])
				local mids = {}
				local dense = { V(sx, 0, sz) }
				for _, q in b.pts do local mx, mz = xf(kind, q.X, q.Z, 0, 0) table.insert(dense, V(mx, 0, mz)) end
				if on then local r = {} for k = #dense, 1, -1 do table.insert(r, dense[k]) end dense = r end
				-- to world (JT: x' = x, z' = z + 950)
				local J = HB.J.JT
				for k, q in dense do dense[k] = J.O + J.ex * q.X + J.ez * q.Z end
				local spec = { name = kind .. side, mergeLane = side == "Left" or nil, armSide = side, dense = dense }
				if on then
					local rev = {}
					for k = #mids, 1, -1 do table.insert(rev, mids[k]) end
					spec.start = { "L", fx, fz, fdx, fdz }
					spec.mids = rev
					spec.finish = { "L", sx, sz, sdx, sdz }
					spec.toRamp = kind
				else
					spec.start = { "L", sx, sz, sdx, sdz }
					spec.mids = mids
					spec.finish = { "L", fx, fz, fdx, fdz }
					spec.fromRamp = kind
					spec.stopLine = side == "Right" or nil
				end
				table.insert(list, arm(spec))
			end
		end
		return list
	end
	local list = {
		{ name = "M1", start = { "Q", 0, -25, -1 }, mids = { { "Q", -170, -36 }, { "R", 250, -118 } }, splitLen = 230, finish = { "T", 520, -60, 1 },
			h = { { 0, 0 }, { 1, 0 } }, trail = { 60, 110 }, split = true, startKind = "split", finishKind = "merge" },
		{ name = "M4", start = { "Q", 0, -11, -1 }, mids = { { "Q", -170, -4 }, { "Q", -280, 4 }, { -60, -80 }, { "R", -250, 76 }, { "R", -470, 66 } },
			finish = { "T", -650, 60, -1 }, h = { { 0, 0 }, { 0.12, 0 }, { 0.36, L1 }, { 0.66, L1 }, { 0.86, 0 }, { 1, 0 } }, trail = { 60, 110 }, split = true, startKind = "split", finishKind = "merge" },
		{ name = "M3", start = { "T", -560, -60, 1 }, mids = { { "R", -420, -76 }, { -170, -230 }, { "Q", -100, 40 } }, finish = { "Q", 0, 18 },
			h = { { 0, 0 }, { 1, 0 } }, lead = { 110, 60 }, startKind = "diverge", finishKind = "feed" },
		{ name = "M2", start = { "T", 760, 60, -1 }, mids = { { "R", 560, 80 }, { "R", 390, 100 }, { 175, 42 }, { 70, -95 }, { "Q", -255, -20 }, { "Q", 0, 62 }, { "Q", 180, 60 } },
			finish = { "Q", 400, 60 }, h = { { 0, 0 }, { 0.09, 0 }, { 0.38, L2 }, { 0.66, L2 }, { 0.92, 0 }, { 1, 0 } }, lead = { 110, 60 }, trail = { 60, 110 }, startKind = "diverge", finishKind = "merge" },
	}
	if jn == "J1" or jn == "J3" then
		-- the town roundabout is only ~640 studs away here (J3: keeps it clear of the hills further south)
		list[1].finish = { "T", 380, -60, 1 }
		list[1].trail = { 30, 60 }
		list[1].mids = { { "Q", -170, -36 }, { "R", 200, -118 } }
		list[4].lead = { 0, 90 } -- the extra lane starts right at the roundabout
		list[4].shift = 100
		list[4].start = { "T", 430, 60, -1 }
		list[4].mids = { { "R", 300, 92 }, { 160, 40 }, { 70, -95 }, { "Q", -255, -20 }, { "Q", 0, 64 }, { "Q", 120, 64 } }
		list[4].h = { { 0, 0 }, { 0.09, 0 }, { 0.42, L2 }, { 0.64, L2 }, { 0.92, 0 }, { 1, 0 } }
		if jn == "J3" then
			-- open highway on that side (normal extra lane), and a short branch to the roundabout: join it sooner
			list[4].lead = { 110, 60 }
			list[4].mids = { { "R", 300, 92 }, { 160, 40 }, { 70, -95 }, { "Q", -255, -20 }, { "Q", 0, 64 }, { "Q", 90, 64 } }
			list[4].finish = { "Q", 170, 60 }
			list[4].h = { { 0, 0 }, { 0.09, 0 }, { 0.45, L2 }, { 0.57, L2 }, { 0.92, 0 }, { 1, 0 } } -- (longer lead-in: climb as gently as J1/J2)
		end
	else
		list[4].mids = { { "R", 560, 80 }, { "R", 400, 94 }, { "R", 260, 99 }, { 110, -40 }, { 40, -150 }, { "Q", -255, -20 }, { "Q", -40, 64 }, { "Q", 60, 64 } }
		list[4].finish = { "Q", 160, 60 }
	end
	return list
end
local function attach(j, a)
	if a[1] == "T" then local p, u = roadAt(j, a[2], a[3]) return p, u * a[4] end
	if a[1] == "L" then return L2W(j, a[2], a[3]), (j.ex * a[4] + j.ez * a[5]).Unit end
	if a[1] == "P" then return a[2], a[3].Unit end
	local p, u = northAt(j, a[2], a[3])
	if a[4] and a[4] < 0 then u = -u end
	return p, u
end
local function midPoint(j, m)
	if m[1] == "R" then return (roadAt(j, m[2], m[3])) end
	if m[1] == "Q" then return (northAt(j, m[2], m[3])) end
	return L2W(j, m[1], m[2])
end
local function sstep(t) t = math.clamp(t, 0, 1) return t * t * (3 - 2 * t) end
local function sum2(t) return t[1] + t[2] end
-- centre points every 4 studs + heights above the ground road (same maths as the checked design)
function HB.rampGeometry(jn, spec)
	if not ringD then prepRoads() end
	local j = HB.J[jn]
	local ps, us = attach(j, spec.start)
	local pe, ue = attach(j, spec.finish)
	local ctrl = { ps - us * 60, ps }
	for _, m in spec.mids do table.insert(ctrl, midPoint(j, m)) end
	table.insert(ctrl, pe)
	table.insert(ctrl, pe + ue * 60)
	local dense = spec.dense or catmull(ctrl, 1)
	local i0, i1, b0, b1 = 1, #dense, math.huge, math.huge
	for i, p in dense do
		local d0, d1 = (p - ps).Magnitude, (p - pe).Magnitude
		if d0 < b0 then b0, i0 = d0, i end
		if d1 < b1 then b1, i1 = d1, i end
	end
	local SH = spec.shift or HB.SHIFT
	local OWN = spec.own or 60 -- offset of the ramp's own road (it eases from there to the extra lane at 39)
	local function along(kind, sd0, off0, signDir, n)
		local sgn = off0 > 0 and 1 or -1
		local out = {}
		for k = n, 1, -1 do
			local d = k * 4
			local off = sgn * (OWN - (OWN - 39) * sstep(d / SH))
			local p = kind == "T" and roadAt(j, sd0 + signDir * d, off) or northAt(j, sd0 + signDir * d, off)
			table.insert(out, p)
		end
		return out
	end
	local all = {}
	if spec.lead then
		local a = spec.start
		for _, p in along("T", a[2], a[3], -a[4], math.floor((SH + sum2(spec.lead)) / 4)) do table.insert(all, p) end
	end
	for i = i0, i1 do table.insert(all, dense[i]) end
	if spec.trail then
		local a = spec.finish
		local n = math.floor((SH + sum2(spec.trail)) / 4)
		local tp = a[1] == "T" and along("T", a[2], a[3], a[4], n) or along("Q", a[2], a[3], 1, n)
		for k = #tp, 1, -1 do table.insert(all, tp[k]) end
	end
	local pts = resample(all, spec.armSide and 2 or 4)
	for _ = 1, (spec.armSide and 0 or 3) do
		local sm = table.clone(pts)
		for i = 6, #pts - 5 do
			local acc = Vector3.zero
			for k = i - 5, i + 5 do acc += pts[k] end
			sm[i] = acc / 11
		end
		pts = sm
	end
	local s = arclen(pts)
	local L = s[#s]
	local knots = {}
	for _, k in spec.h do table.insert(knots, { k[1], k[2] }) end
	if spec.trail and #knots > 2 and knots[#knots - 1][2] == 0 then knots[#knots - 1][1] = (L - sum2(spec.trail) - SH - 12) / L end
	if spec.lead and #knots > 2 and knots[2][2] == 0 then knots[2][1] = math.max(knots[2][1], (sum2(spec.lead) + SH + 12) / L) end
	local hs = {}
	for i, si in s do
		local f = si / L
		local val = knots[#knots][2]
		for k = 1, #knots - 1 do
			local f0, h0, f1, h1 = knots[k][1], knots[k][2], knots[k + 1][1], knots[k + 1][2]
			if f >= f0 and f <= f1 then val = h0 + (h1 - h0) * ((f1 > f0) and ((f - f0) / (f1 - f0)) or 0) break end
		end
		hs[i] = val
	end
	local w = 15
	for _ = 1, 3 do
		local n = #hs
		local pad = {}
		for _ = 1, w do table.insert(pad, hs[1]) end
		for i = 1, n do table.insert(pad, hs[i]) end
		for _ = 1, w do table.insert(pad, hs[n]) end
		local out, acc = {}, 0
		for i = 1, 2 * w + 1 do acc += pad[i] end
		out[1] = acc / (2 * w + 1)
		for i = 2, n do acc += pad[i + 2 * w] - pad[i - 1]; out[i] = acc / (2 * w + 1) end
		hs = out
	end
	-- drop points closer than 2 studs
	local P, H = { pts[1] }, { hs[1] }
	for i = 2, #pts do if (pts[i] - P[#P]).Magnitude >= 2 then table.insert(P, pts[i]); table.insert(H, hs[i]) end end
	do -- (always end exactly on the last point)
		local e = pts[#pts]
		local gap = (e - P[#P]).Magnitude
		if gap > 0.01 then
			if gap < 1 and #P > 1 then P[#P] = e; H[#H] = hs[#hs] else table.insert(P, e); table.insert(H, hs[#hs]) end
		end
	end
	local S = arclen(P)
	return P, H, S[#S], S
end

-- widths, lines, barriers and the AI line along a ramp (+ = left of travel)
-- extra lane beside the highway: 14 wide (offset 32..46), taper = it opens / closes; two-lane parts: lanes 13 + 2 margin
function HB.rampRows(spec, P, H, L, S, nearestRoad)
	local rows = {}
	local high = false
	local SH = spec.shift or HB.SHIFT
	for i, p in P do
		local s, se = S[i], L - S[i]
		local z = { kind = "free" }
		if spec.lead then
			local Tl, Pl = spec.lead[1], spec.lead[2]
			if s < Tl then z = { kind = "taper", t = s / Tl }
			elseif s < Tl + Pl then z = { kind = "parallel" }
			elseif s < Tl + Pl + SH then z = { kind = "shift", u = sstep((s - Tl - Pl) / SH) } end
			z.blend = math.min(s / math.max(Tl, 60), 1)
		end
		if spec.trail and z.kind == "free" then
			local Pt, Tt = spec.trail[1], spec.trail[2]
			if se < Tt then z = { kind = "taper", t = se / Tt }
			elseif se < Tt + Pt then z = { kind = "parallel" }
			elseif se < Tt + Pt + SH then z = { kind = "shift", u = sstep((se - Tt - Pt) / SH) } end
			z.blend = math.min(se / math.max(Tt, 60), 1)
		end
		local SPL = spec.splitLen or 100
		if spec.split and s < SPL and z.kind == "free" then z = { kind = "split", v = sstep(s / SPL) } end
		-- (zero-length tapers: the extra lane carries on from / into another slip road)
		if z.kind == "taper" and z.t ~= z.t then z.kind = "parallel" end
		local u = (P[math.min(i + 1, #P)] - P[math.max(i - 1, 1)]).Unit
		local left = leftN(u)
		local d, q = nearestRoad(p)
		local roadLeft = q ~= nil and (q - p):Dot(left) > 0
		local k = z.kind
		local road, far, roadLine, farLine, centre = 15, 15, 13, 13, true
		if k == "taper" then
			local t = z.t
			road, far, roadLine, farLine, centre = 7, 14 * t - 7 + 2 * t, nil, 14 * t - 7, false
		elseif k == "parallel" then
			road, far, roadLine, farLine, centre = 7, 9, nil, 7, false
		elseif k == "shift" then
			local uu = z.u
			road, far = 7 + 8 * uu, 9 + 6 * uu
			roadLine, farLine, centre = road - 2 * uu, far - 2, (road >= 12 and far >= 12)
		elseif k == "split" then
			local v = z.v
			road, far = 7 + 8 * v, 7 + 8 * v
			roadLine = v > 0.05 and (road - 2 * v) or nil
			farLine = roadLine
			centre = road >= 12
		end
		if spec.narrow then
			-- one lane, 14 wide (round 33 town slips)
			if k == "free" then road, far, roadLine, farLine, centre = 7, 7, 5.6, 5.6, false
			elseif k == "shift" then
				local uu = z.u
				road, far, roadLine, farLine, centre = 7, 9 - 2 * uu, uu > 0.3 and 5.6 or nil, 7 - 1.4 * uu, false
			end
		end
		local hl, hr, fl, fr
		if k == "split" or not roadLeft then hl, hr, fl, fr = far, road, farLine, roadLine else hl, hr, fl, fr = road, far, roadLine, farLine end
		local h = H[i]
		if h > 3.2 then high = true elseif h < 2.5 then high = false end
		local bl, br
		if high then bl, br = 2, 2
		else
			local farB = (k == "parallel" or k == "shift" or k == "free" or (k == "taper" and z.t > 0.35)) and 1 or 0
			local roadB = (k == "free" and d > 75) and 1 or 0
			if k == "split" then farB, roadB = 0, 0 end
			if roadLeft then bl, br = roadB, farB else bl, br = farB, roadB end
		end
		local sgnRoad = roadLeft and 1 or -1
		local ai = 6.5
		if k == "taper" or k == "parallel" then ai = sgnRoad * 14 * (1 - z.blend)
		elseif k == "shift" then
			ai = 6.5 * z.u
			if z.blend and z.blend < 1 then ai += sgnRoad * 14 * (1 - z.blend) * (1 - z.u) end
		elseif k == "split" then ai = 6.5 * z.v end
		if spec.narrow then
			if k == "free" then ai = 0 elseif k == "shift" then ai = (z.blend and z.blend < 1) and sgnRoad * 14 * (1 - z.blend) * (1 - z.u) or 0 end
		end
		rows[i] = { p = p, h = h, left = left, hl = hl, hr = hr, fl = fl, fr = fr, centre = centre, bl = bl, br = br,
			ai = p + left * ai, aux = (k == "taper" or k == "parallel"), kind = k, v = z.v }
	end
	return rows
end

---------------------------------------------------------------- building
local ROAD_COL = Color3.fromRGB(55, 55, 60)
local LINE_COL = Color3.fromRGB(235, 235, 235)
local RAIL_COL = Color3.fromRGB(165, 170, 176)
local MAP_COL = Color3.fromRGB(70, 72, 80)
local CONC_COL = Color3.fromRGB(190, 190, 186)
local Y = 0.2

local function part(parent, name, size, cf, color, mat, collide)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = collide ~= false
	if collide == false then p.CanTouch = false end
	p.Parent = parent
	return p
end
-- a flat straight piece from a to b
local function strip(parent, name, a, b, w, h, y0, color, mat, collide, extA, extB)
	local d = V(b.X - a.X, 0, b.Z - a.Z)
	local len = d.Magnitude
	if len < 0.05 then return nil end
	local u = d / len
	local A, B = a - u * (extA or 0), b + u * (extB or 0)
	local mid = (A + B) / 2
	local yc = y0 + h / 2
	return part(parent, name, V(w, h, (V(B.X, 0, B.Z) - V(A.X, 0, A.Z)).Magnitude), CFrame.lookAt(V(mid.X, yc, mid.Z), V(B.X, yc, B.Z)), color, mat, collide)
end
-- a sloped piece whose top-centre runs from a to b
local function strip3(parent, name, a, b, w, h, color, mat, collide, extA, extB)
	local d = b - a
	local len = d.Magnitude
	if len < 0.05 then return nil end
	local u = d / len
	local A, B = a - u * (extA or 0), b + u * (extB or 0)
	local mid = (A + B) / 2
	return part(parent, name, V(w, h, (B - A).Magnitude), CFrame.lookAt(mid, mid + u) * CFrame.new(0, -h / 2, 0), color, mat, collide)
end
HB.strip = strip

-- grid of points (x, z, h) for "is something near here" questions
local function newGrid(cell) return { cell = cell, t = {} } end
local function gridAdd(g, p, h)
	local k = math.floor(p.X / g.cell) .. "," .. math.floor(p.Z / g.cell)
	g.t[k] = g.t[k] or {}
	table.insert(g.t[k], { p = V(p.X, 0, p.Z), h = h or 0 })
end
local function gridNear(g, p, r, test)
	local cx, cz = math.floor(p.X / g.cell), math.floor(p.Z / g.cell)
	local q = V(p.X, 0, p.Z)
	for x = cx - 1, cx + 1 do
		for z = cz - 1, cz + 1 do
			for _, e in g.t[x .. "," .. z] or {} do
				if (e.p - q).Magnitude <= r and (not test or test(e)) then return true end
			end
		end
	end
	return false
end

function HB.buildRoute(route, folder, mapFolder, barrierCol, blocked, auxNear)
	local verts = HB.vertices(route)
	local n = #verts
	local segN, m = mitres(verts)
	local arc = { 0 }
	for i = 2, n do arc[i] = arc[i - 1] + (verts[i] - verts[i - 1]).Magnitude end
	local L = arc[n]
	local function Q(i, o) return verts[i] + m[i] * o end
	local closed = route.closed
	-- a flat piece, or a sloped one where the road goes up / down (route.yAt; round 33: the dip in town)
	local function strip(parent, name, a, b, w, h, y0, color, mat, collide, extA, extB)
		if route.yAt then
			local dA, dB = route.yAt(a) - Y, route.yAt(b) - Y
			if math.abs(dA) > 0.001 or math.abs(dB) > 0.001 then
				local top = y0 + h
				return strip3(parent, name, V(a.X, top + dA, a.Z), V(b.X, top + dB, b.Z), w, h, color, mat, collide, extA, extB)
			end
		 end
		return HB.strip(parent, name, a, b, w, h, y0, color, mat, collide, extA, extB)
	end
	local function ext(i)
		-- (a branch's junction end runs 2.5 on under the start of its ramps, so there's no seam)
		if i <= 1 then return route.branchStart and 2.5 or 0 end
		if i >= n then return route.branchEnd and 2.5 or 0 end
		local th = math.acos(math.clamp(segN[i - 1]:Dot(segN[i]), -1, 1))
		return HB.HALF * math.tan(th / 2) + 0.3
	end
	local chunk, chunkN = nil, 0
	local count = 0
	local phase = { [18] = 3, [-18] = 3 }
	for k = 1, n - 1 do
		if not chunk or chunkN >= 10 then
			chunk = Instance.new("Model")
			chunk.Name = string.format("Highway%s_%03d", route.name, k)
			chunk.Parent = folder
			chunkN = 0
		end
		chunkN += 1
		local a, b = verts[k], verts[k + 1]
		strip(chunk, "Carriageway", a, b, HB.HALF * 2, 1, Y - 1, ROAD_COL, Enum.Material.Asphalt, true, ext(k), ext(k + 1))
		count += 1
		for _, o in { 4, -4 } do
			strip(chunk, "InnerEdgeLine", Q(k, o), Q(k + 1, o), 0.4, 0.05, Y + 0.015, LINE_COL, Enum.Material.SmoothPlastic, false, 0.05, 0.05)
			count += 1
		end
		-- the hard-shoulder line: solid, but dashed (3 on, 3 off) where an extra lane runs beside the highway
		for _, o in { 32, -32 } do
			local A, B = Q(k, o), Q(k + 1, o)
			local len = (B - A).Magnitude
			local nc = math.max(1, math.ceil(len / 6))
			local runStart
			for c = 0, nc do
				local dashed = c < nc and auxNear and auxNear(A:Lerp(B, (c + 0.5) / nc))
				if c < nc and not dashed then
					runStart = runStart or c
				else
					if runStart then
						strip(chunk, "ShoulderLine", A:Lerp(B, runStart / nc), A:Lerp(B, c / nc), 0.4, 0.05, Y + 0.015, LINE_COL, Enum.Material.SmoothPlastic, false, 0.05, 0.05)
						count += 1
						runStart = nil
					end
					if dashed then
						strip(chunk, "ShoulderDash", A:Lerp(B, c / nc), A:Lerp(B, (c + 0.5) / nc), 0.4, 0.05, Y + 0.015, LINE_COL, Enum.Material.SmoothPlastic, false)
						count += 1
					end
				end
			end
		end
		for _, o in { 18, -18 } do
			local A, B = Q(k, o), Q(k + 1, o)
			local seg = (B - A).Magnitude
			local dir = (B - A).Unit
			local t = phase[o]
			while t < seg do
				local sArc = arc[k] + t
				if sArc > 6 and sArc < L - 12 then
					strip(chunk, "LaneDash", A + dir * t, A + dir * (t + 6), 0.4, 0.05, Y + 0.015, LINE_COL, Enum.Material.SmoothPlastic, false)
					count += 1
				end
				t += 18
			end
			phase[o] = t - seg
		end
		local function sub(o, cutA, cutB, fn)
			local s0, s1 = math.max(arc[k], cutA), math.min(arc[k + 1], L - cutB)
			if s1 - s0 < 0.5 then return end
			local A, B = Q(k, o), Q(k + 1, o)
			local seg = arc[k + 1] - arc[k]
			fn(A:Lerp(B, (s0 - arc[k]) / seg), B:Lerp(A, (arc[k + 1] - s1) / seg))
		end
		sub(0, closed and 0 or 16, (route.openEnd or closed) and 0 or 16, function(pA, pB)
			strip(chunk, "CentralBarrier", pA, pB, 1.6, 2.6, Y - 0.05, barrierCol, Enum.Material.Concrete, true, 0.1, 0.1)
			count += 1
		end)
		for _, o in { 44, -44 } do
			-- (a branch's junction end runs straight on into ramps: its rails go right to the end to meet theirs)
			sub(o, (route.branchStart or closed) and 0 or 24, (route.branchEnd or route.openEnd or closed) and 0 or 24, function(pA, pB)
				-- guard rail, with gaps where a ramp joins or leaves at ground level
				local len = (pB - pA).Magnitude
				local nc = math.max(1, math.ceil(len / 8))
				local runStart
				for c = 0, nc do
					local open = c < nc and not (blocked and blocked(pA:Lerp(pB, (c + 0.5) / nc)))
					if open then
						runStart = runStart or pA:Lerp(pB, c / nc)
					elseif runStart then
						strip(chunk, "GuardRail", runStart, pA:Lerp(pB, c / nc), 0.5, 2.3, 0, RAIL_COL, Enum.Material.Metal, true, 0.2, 0.2)
						count += 1
						runStart = nil
					end
				end
			end)
		end
		if mapFolder then
			HB.strip(mapFolder, "Part", a, b, 60, 1, Y - 1, MAP_COL, Enum.Material.SmoothPlastic, false, ext(k) * 0.75, ext(k + 1) * 0.75)
		end
		if k % 15 == 0 then task.wait() end
	end
	-- yellow-and-black crash cushions where the central barrier stops at a fork (round 32)
	local function cushion(atStart)
		local s0 = atStart and 16 or (L - 16)
		local k = 1
		for i = 1, n - 1 do if arc[i + 1] >= s0 then k = i break end end
		local u = (verts[k + 1] - verts[k]).Unit
		local p = verts[k] + u * (s0 - arc[k])
		local out = atStart and -u or u
		local cm = Instance.new("Model")
		cm.Name = "CrashCushion"
		cm.Parent = folder:FindFirstChild(string.format("Highway%s_%03d", route.name, 1)) or folder
		local c = p + out * 2.6
		local cf = CFrame.lookAt(V(c.X, Y + 1.25, c.Z), V(c.X, Y + 1.25, c.Z) + out)
		part(cm, "Body", V(1.9, 2.5, 5.2), cf, Color3.fromRGB(245, 190, 20), Enum.Material.SmoothPlastic, true)
		for _, z in { -1.6, 0, 1.6 } do
			part(cm, "Stripe", V(1.95, 2.52, 0.55), cf * CFrame.new(0, 0, z), Color3.fromRGB(25, 25, 25), Enum.Material.SmoothPlastic, false)
		end
		part(cm, "Nose", V(1.9, 2.5, 1.9), cf * CFrame.new(0, 0, -2.6 - 0.2) * CFrame.Angles(0, math.rad(45), 0), Color3.fromRGB(245, 190, 20), Enum.Material.SmoothPlastic, true)
		count += 5
	end
	if route.branchStart then cushion(true) end
	if route.branchEnd then cushion(false) end
	return verts, count
end

-- straight runs of a polyline (3D) within `tol`, at most `maxLen` long -> list of indices
local function simplify3(pts, tol, maxLen)
	local idx = { 1 }
	local a = 1
	while a < #pts do
		local best = a + 1
		local b = a + 2
		while b <= #pts do
			local A, B = pts[a], pts[b]
			if (B - A).Magnitude > maxLen then break end
			local d = (B - A).Unit
			local ok = true
			for k = a + 1, b - 1 do
				local w = pts[k] - A
				if (w - d * w:Dot(d)).Magnitude > tol then ok = false break end
			end
			if not ok then break end
			best = b
			b += 1
		end
		table.insert(idx, best)
		a = best
	end
	return idx
end

-- one ramp from its rows: deck (widths change through the tapers), lane lines, centre dashes, barriers,
-- girders and pillars under the bridges, and a map copy
function HB.buildRamp(name, rows, folder, mapFolder, ctx)
	local mdl = Instance.new("Model")
	mdl.Name = "HighwayRamp_" .. name
	mdl.Parent = folder
	local count = 0
	local n = #rows
	local function top(i) return V(rows[i].p.X, Y + rows[i].h - 0.03, rows[i].p.Z) end
	-- deck: runs where the width stays the same become long pieces; elsewhere one piece per 4 studs
	local i = 1
	while i < n do
		local j = i + 1
		local same = function(k) return math.abs(rows[k].hl - rows[i].hl) < 0.05 and math.abs(rows[k].hr - rows[i].hr) < 0.05 end
		if same(j) then
			-- extend the run while the width stays and it's nearly straight
			local A = top(i)
			while j + 1 <= n and same(j + 1) do
				local B = top(j + 1)
				if (B - A).Magnitude > 36 then break end
				local d = (B - A).Unit
				local ok = true
				for k = i + 1, j do
					local w = top(k) - A
					if (w - d * w:Dot(d)).Magnitude > 0.1 then ok = false break end
				end
				if not ok then break end
				j += 1
			end
		end
		local A, B = top(i), top(j)
		local ra, rb = rows[i], rows[j]
		local lft = leftN(V(B.X - A.X, 0, B.Z - A.Z).Unit)
		local c = ((ra.hl - ra.hr) + (rb.hl - rb.hr)) / 4
		local w = math.max((ra.hl + ra.hr + rb.hl + rb.hr) / 2, 0.2)
		local hMid = (ra.h + rb.h) / 2
		local thick = hMid > 3 and 1.6 or 1
		if w > 0.3 then
			local deck = strip3(mdl, "RampDeck", A + lft * c, B + lft * c, w, thick, ROAD_COL, Enum.Material.Asphalt, true, 0.3, 0.3)
			if math.abs(A.Y - B.Y) > 0.3 then deck:SetAttribute("RampAssist", true) end
			count += 1
			if hMid > 3.5 then
				strip3(mdl, "Girder", A + lft * c - V(0, thick, 0), B + lft * c - V(0, thick, 0), math.max(6, w - 10), 2.2, CONC_COL, Enum.Material.Concrete, true, 0.3, 0.3)
				count += 1
			end
			if mapFolder then strip3(mapFolder, "Part", A + lft * c, B + lft * c, w * 0.9, 1, MAP_COL, Enum.Material.SmoothPlastic, false, 0.3, 0.3) end
		end
		i = j
	end
	-- polylines along one side: getOff(row) -> offset (+left) or nil; draw(a, b) per straight piece
	local function sideRuns(getOff, lift, draw)
		local run = {}
		local function flush()
			if #run >= 2 then
				local idx = simplify3(run, 0.15, 30)
				for k = 1, #idx - 1 do draw(run[idx[k]], run[idx[k + 1]]) end
			end
			run = {}
		end
		for k = 1, n do
			local off = getOff(rows[k])
			if off then table.insert(run, top(k) + rows[k].left * off + V(0, lift, 0)) else flush() end
		end
		flush()
	end
	local function line(a, b) strip3(mdl, "RampLine", a, b, 0.35, 0.05, LINE_COL, Enum.Material.SmoothPlastic, false, 0.1, 0.1); count += 1 end
	sideRuns(function(r) return r.fl end, 0.05, line)
	sideRuns(function(r) return r.fr and -r.fr end, 0.05, line)
	-- lane dashes (5 on, 10 off): the centre line where there are two lanes, plus any extra dashed tracks a row
	-- asks for (r.dash = { name = offset (+left) }, used at forks)
	do
		local function trackOf(r, name)
			if r.dash then return r.dash[name] end
			if name == "c" and r.centre then return 0 end
			return nil
		end
		for _, name in { "c", "b" } do
			local acc = 0
			for k = 1, n - 1 do
				local o1, o2 = trackOf(rows[k], name), trackOf(rows[k + 1], name)
				local A = top(k) + rows[k].left * (o1 or 0) + V(0, 0.05, 0)
				local B = top(k + 1) + rows[k + 1].left * (o2 or 0) + V(0, 0.05, 0)
				local seg = (B - A).Magnitude
				if o1 and o2 and seg > 0.01 and math.abs(o1 - o2) < 0.6 then -- (no bent dash where a track jumps sideways)
					local d = (B - A) / seg
					local t = 0
					while t < seg do
						local phase = acc % 15
						if phase < 5 then
							local len = math.min(5 - phase, seg - t)
							strip3(mdl, "RampDash", A + d * t, A + d * (t + len), 0.35, 0.05, LINE_COL, Enum.Material.SmoothPlastic, false)
							count += 1
							t += len; acc += len
						else
							local len = math.min(15 - phase, seg - t)
							t += len; acc += len
						end
					end
				else
					acc = 0
				end
			end
		end
	end
	-- barriers: concrete parapets on bridges, steel rails at ground level
	local function barrier(code, sideSign)
		sideRuns(function(r)
			local b = sideSign > 0 and r.bl or r.br
			if b ~= code then return nil end
			local half = sideSign > 0 and r.hl or r.hr
			return sideSign * (code == 2 and (half - 0.4) or (half + 0.6))
		end, code == 2 and 2.4 or 2.3, function(a, b)
			if code == 2 then strip3(mdl, "Parapet", a, b, 0.8, 2.6, CONC_COL, Enum.Material.Concrete, true, 0.3, 0.3)
			else strip3(mdl, "GuardRail", a, b, 0.5, 2.3, RAIL_COL, Enum.Material.Metal, true, 1.5, 1.5) end -- (long ends: meets the highway's rail)
			count += 1
		end)
	end
	for _, code in { 1, 2 } do barrier(code, 1); barrier(code, -1) end
	-- pillars every ~48 studs where the deck is high, never on a road or a lower ramp
	local s, acc = 0, 0
	local nextAt = 30
	for k = 1, n do
		if k > 1 then s += (rows[k].p - rows[k - 1].p).Magnitude end
		local r = rows[k]
		if s >= nextAt and r.h > 8 then
			local h = r.h - 1.6 - 2.2 - 0.03
			if not (ctx.nearRoad(r.p, 50) or ctx.lowerRamp(r.p, r.h, 18)) then
				local u = (rows[math.min(k + 1, n)].p - rows[math.max(k - 1, 1)].p).Unit
				local cf = CFrame.lookAt(V(r.p.X, 0, r.p.Z), V(r.p.X, 0, r.p.Z) + u)
				part(mdl, "Pillar", V(4.2, h, 4.2), cf * CFrame.new(0, h / 2, 0), CONC_COL, Enum.Material.Concrete, true)
				part(mdl, "PillarCap", V(18, 1.4, 3.6), cf * CFrame.new(0, h - 0.7, 0), CONC_COL, Enum.Material.Concrete, true)
				count += 2
				nextAt = s + 48
			else
				nextAt = s + 6
			end
		end
	end
	return count
end

-- road filling the corners where a highway end meets one of the old town roundabouts
function HB.armFill(rbKey, outward, parentModel, mapFolder)
	local rb = HB.RB[rbKey]
	local d0 = math.sqrt(math.max(rb.rOut ^ 2 - HB.HALF ^ 2, 0)) - 2
	local d1 = rb.rOut + 4
	local A, B = rb.c + outward * d0, rb.c + outward * d1
	local p = strip(parentModel, "JoinFill_HighwayExt", A, B, HB.HALF * 2, 1, Y - 0.005 - 1, ROAD_COL, Enum.Material.Asphalt, true)
	p:SetAttribute("RoadSurface", true)
	if mapFolder then strip(mapFolder, "Part", A, B, 60, 1, Y - 1, MAP_COL, Enum.Material.SmoothPlastic, false) end
	return 0
end

-- grass ground for the bigger map (the old baseplate stays)
function HB.ground()
	local bp = workspace.Baseplate
	for _, c in bp:GetChildren() do if c.Name:match("^GroundTile") then c:Destroy() end end
	local rects = { { -2560, -1024, -5632, 5120 }, { 1024, 3584, -5632, 5120 }, { -1024, 1024, -5632, -1824 }, { -1024, 1024, 1024, 5120 } }
	local n = 0
	for _, r in rects do
		local x0, x1, z0, z1 = r[1], r[2], r[3], r[4]
		local x = x0
		while x < x1 do
			local xe = math.min(x + 2048, x1)
			local z = z0
			while z < z1 do
				local ze = math.min(z + 2048, z1)
				part(bp, string.format("GroundTile_%d_%d", x, z), V(xe - x, 16, ze - z), CFrame.new((x + xe) / 2, -8, (z + ze) / 2), bp.Color, bp.Material, true)
				n += 1
				z = ze
			end
			x = xe
		end
	end
	return n
end

function HB.saveRoutes(data, ramps)
	local src = { "-- written by HighwayExtBuilder.build(): road centre lines (vertices) and junction ramps, for RoadGraphBuilder", "return { routes = {" }
	for _, r in data do
		local pts = {}
		for _, p in r.verts do
			if r.yAt then table.insert(pts, string.format("{%.2f,%.2f,%.2f}", p.X, p.Z, r.yAt(p)))
			else table.insert(pts, string.format("{%.2f,%.2f}", p.X, p.Z)) end
		end
		table.insert(src, string.format("\t{ name = %q, pts = { %s } },", r.name, table.concat(pts, ",")))
	end
	table.insert(src, "}, ramps = {")
	for _, r in ramps do
		local pts = {}
		local rows = r.rows
		local function add(i) table.insert(pts, string.format("{%.1f,%.2f,%.1f}", rows[i].ai.X, Y + rows[i].h - 0.03, rows[i].ai.Z)) end
		local function addP(q) table.insert(pts, string.format("{%.1f,%.2f,%.1f}", q.X, Y, q.Z)) end
		-- (round 34b: a left arm's lane carries on along Main Road's extra lane and tapers into its own lane)
		local laneTail = {}
		if r.mergeLane then
			local M = HB.MAINROAD
			local isOn = r.toRamp ~= nil
			local e = isOn and rows[1].p or rows[#rows].p
			local sx = e.X > 0 and 1 or -1
			local dir = e.Z > HB.J.JT.O.Z and 1 or -1
			for s0 = 4, M.mergePar + M.mergeTaper, 4 do
				local c = s0 <= M.mergePar and 21 or (21 - 14 * sstep((s0 - M.mergePar) / M.mergeTaper))
				table.insert(laneTail, V(sx * c, Y, e.Z + dir * s0))
			end
			if isOn then for k = #laneTail, 1, -1 do addP(laneTail[k]) end end
		end
		for i = 1, #rows, 2 do add(i) end
		if (#rows - 1) % 2 ~= 0 then add(#rows) end
		if r.mergeLane and r.fromRamp then for _, q in laneTail do addP(q) end end
		local extra = ""
		if r.fromRamp then extra ..= string.format(", from = %q", r.fromRamp) end
		if r.toRamp then extra ..= string.format(", to = %q", r.toRamp) end
		table.insert(src, string.format("\t{ name = %q, start = %q, finish = %q%s, pts = { %s } },", r.name, r.startKind, r.finishKind, extra, table.concat(pts, ",")))
	end
	-- round 32b: the AI lanes through the end of the J3 branch (HB.buildJ3End): out = away from town
	for _, r in HB.j3EndLanes() do
		local pts = {}
		for _, p in r.pts do table.insert(pts, string.format("{%.1f,%.2f,%.1f}", p.X, p.Y, p.Z)) end
		table.insert(src, string.format("\t{ name = %q, start = %q, finish = %q, pts = { %s } },", r.name, r.start, r.finish, table.concat(pts, ",")))
	end
	table.insert(src, "} }")
	local text = table.concat(src, "\n")
	for _, target in { script.Parent, game.ServerStorage:FindFirstChild("DevTools") } do
		if target then
			local mod = target:FindFirstChild("HighwayExtRoute") or Instance.new("ModuleScript")
			mod.Name = "HighwayExtRoute"
			mod.Source = text
			mod.Parent = target
		end
	end
end

function HB.build()
	local out = {}
	prepRoads()
	local hw = Roads.Highway
	if hw:FindFirstChild("Extension") then hw.Extension:Destroy() end
	for _, nm in { "Roundabout_J1", "Roundabout_J2" } do local o = Roads.Roundabouts:FindFirstChild(nm) if o then o:Destroy() end end
	local mm = game.ReplicatedStorage.MiniMapRoads
	if mm:FindFirstChild("HighwayExt") then mm.HighwayExt:Destroy() end
	for _, nm in { "Roundabout_HighwayWest", "Roundabout_HighwayEast" } do
		local rbm = Roads.Roundabouts:FindFirstChild(nm)
		if rbm then for _, c in rbm:GetDescendants() do if c.Name == "JoinFill_HighwayExt" then c:Destroy() end end end
	end
	table.insert(out, "ground tiles " .. HB.ground())
	local ext = Instance.new("Folder")
	ext.Name = "Extension"
	ext.Parent = hw
	local mapF = Instance.new("Folder")
	mapF.Name = "HighwayExt"
	mapF.Parent = mm
	local oldBarrier = hw:FindFirstChild("CentralBarrier_2")
	local barrierCol = oldBarrier and oldBarrier.Color or Color3.fromRGB(202, 203, 209)

	-- ramps first (their shapes decide where the guard rails open and where the shoulder line is dashed)
	local ramps = {}
	local lowGrid, rampGrid, roadGrid, auxGrid = newGrid(24), newGrid(24), newGrid(60), newGrid(24)
	local j3Trim = HB.vertices(HB.ROUTES[3])
	local j3Dense = {}
	for i = 1, #j3Trim - 1 do
		local a, b = j3Trim[i], j3Trim[i + 1]
		local nn = math.max(1, math.ceil((b - a).Magnitude / 2))
		for q = 0, nn - 1 do table.insert(j3Dense, a:Lerp(b, q / nn)) end
	end
	table.insert(j3Dense, j3Trim[#j3Trim])
	for _, p in resample(ringD, 6) do gridAdd(roadGrid, p) end
	for _, p in resample(northD, 6) do gridAdd(roadGrid, p) end
	for _, p in resample(j3Dense, 6) do gridAdd(roadGrid, p) end
	local roadPts = {}
	for _, p in resample(ringD, 6) do table.insert(roadPts, p) end
	for _, p in resample(northD, 6) do table.insert(roadPts, p) end
	for _, p in resample(j3Dense, 6) do table.insert(roadPts, p) end
	local nearGrid = {}
	for _, p in roadPts do
		local k = math.floor(p.X / 60) .. "," .. math.floor(p.Z / 60)
		nearGrid[k] = nearGrid[k] or {}
		table.insert(nearGrid[k], p)
	end
	local function nearestRoad(p)
		local best, bq = math.huge, nil
		local cx, cz = math.floor(p.X / 60), math.floor(p.Z / 60)
		for x = cx - 2, cx + 2 do
			for z = cz - 2, cz + 2 do
				for _, q in nearGrid[x .. "," .. z] or {} do
					local d = (V(q.X, 0, q.Z) - V(p.X, 0, p.Z)).Magnitude
					if d < best then best, bq = d, q end
				end
			end
		end
		return best, bq
	end
	for _, jn in { "J1", "J2", "J3", "JT" } do
		for _, spec in HB.rampSpecs(jn) do
			local P, H, L, S = HB.rampGeometry(jn, spec)
			local rows = HB.rampRows(spec, P, H, L, S, nearestRoad)
			table.insert(ramps, { name = jn .. "_" .. spec.name, rows = rows, L = L, startKind = spec.startKind, finishKind = spec.finishKind,
				fromRamp = spec.fromRamp and (jn .. "_" .. spec.fromRamp), toRamp = spec.toRamp and (jn .. "_" .. spec.toRamp), stopLine = spec.stopLine,
				mergeLane = spec.mergeLane, armSide = spec.armSide })
			for _, r in rows do
				gridAdd(rampGrid, r.p, r.h)
				if r.h < 2.5 then gridAdd(lowGrid, r.p, r.h) end
				if r.aux then gridAdd(auxGrid, r.p) end
			end
		end
	end
	-- forks (the north loop's end splitting into two ramps): the two decks meet edge to edge instead of
	-- overlapping, one solid line between them, the outer one keeps the hard shoulder at first, and a guard rail
	-- only once there is a real gap between them
	for ri, rp in ramps do
		local sib
		for rj, rq in ramps do
			if rj ~= ri and rq.name:sub(1, 2) == rp.name:sub(1, 2) then
				for _, r in rq.rows do if r.kind == "split" then sib = rj break end end
				if sib then break end
			end
		end
		if sib then
			local sibRows = ramps[sib].rows
			for _, r in rp.rows do
				if r.kind == "split" then
					local best, bq = math.huge, nil
					for _, q in sibRows do
						local d = (V(q.p.X, 0, q.p.Z) - V(r.p.X, 0, r.p.Z)).Magnitude
						if d < best then best, bq = d, q end
					end
					local side = ((bq.p - r.p):Dot(r.left) > 0) and 1 or -1 -- +1: the other ramp is on our left
					local inner = math.min(15, best / 2)
					local v = r.v or 1
					local outerPt = r.p - r.left * side * 3
					local outerIsVerge = nearestRoad(outerPt) > nearestRoad(r.p)
					local outer = 7 + 8 * v
					if outerIsVerge then outer = math.max(outer, 17 - 2 * v) end
					local outerLine = 7 + 6 * v -- the edge line (the hard shoulder stays outside it)
					local touching = best < 30.5
					-- between the two ramps: dashed while they still run together (lanes can be changed), then a solid
					-- line up to the point where they part; drawn by one of the two ramps only
					local innerLine, bnd
					if touching then
						if ri < sib then
							if best < 22 then bnd = side * inner else innerLine = inner end
						end
					else
						-- (eased in from the shared line, so the two edge lines grow out of it with no step)
						innerLine = inner - 2 * sstep((best - 30.5) / 24)
					end
					local gapB = (best - 30 > 8) and 1 or 0
					if side > 0 then
						r.hl, r.hr, r.fl, r.fr = inner, outer, innerLine, outerLine
						r.bl = gapB; r.fixL = true
					else
						r.hl, r.hr, r.fl, r.fr = outer, inner, outerLine, innerLine
						r.br = gapB; r.fixR = true
					end
					-- each ramp's own lane divider: in the middle of its lanes once there's room for two
					local laneW = (touching and inner or (inner - 2)) + outerLine
					local mid = side * ((touching and inner or (inner - 2)) - outerLine) / 2
					r.dash = { c = (laneW >= 19) and mid or nil, b = bnd }
					r.centre = false
				end
			end
		end
	end
	-- round 34b: the town arms. Where a pair leaves (or joins) its two-lane trunk, the outer edge and line ease
	-- out to the trunk's (15 / 13 from its centre line), so the edges and rails carry straight on; the island
	-- between the two arms gets no rail
	for _, rp in ramps do
		if rp.armSide then
			local rows = rp.rows
			local nR = #rows
			local fromStart = rp.fromRamp ~= nil
			local acc = 0
			for k = 1, nR do
				local idx = fromStart and k or (nR - k + 1)
				local r = rows[idx]
				if k > 1 then
					local prevR = rows[fromStart and (k - 1) or (nR - k + 2)]
					acc += (r.p - prevR.p).Magnitude
				end
				local e = 1 - sstep(acc / 40)
				if rp.armSide == "Left" then
					r.hl, r.fl = 7 + 1.5 * e, 5.6 + 0.9 * e
					r.noRailR = true
				else
					r.hr, r.fr = 7 + 1.5 * e, 5.6 + 0.9 * e
					r.noRailL = true
				end
			end
		end
	end
	-- every ramp's deck surface (points across its width), to know which edges border another road
	local deckGrid = newGrid(12)
	for ri, rp in ramps do
		for _, r in rp.rows do
			local x = -r.hr
			while x <= r.hl + 0.01 do
				local p = r.p + r.left * x
				local k = math.floor(p.X / 12) .. "," .. math.floor(p.Z / 12)
				deckGrid.t[k] = deckGrid.t[k] or {}
				table.insert(deckGrid.t[k], { p = V(p.X, 0, p.Z), h = r.h, ramp = ri })
				x += 2
			end
		end
	end
	-- ground-level ramp edges: a guard rail unless that edge runs along the highway or another ramp
	for ri, rp in ramps do
		for _, r in rp.rows do
			for _, sg in { 1, -1 } do
				local cur = sg > 0 and r.bl or r.br
				local fixed = (sg > 0 and r.fixL) or (sg < 0 and r.fixR)
				if cur ~= 2 and not fixed then
					local half = sg > 0 and r.hl or r.hr
					local edge = r.p + r.left * sg * (half + 1.4)
					local d = nearestRoad(edge)
					local covered = d < HB.HALF + 0.5
						or gridNear(deckGrid, edge, 2.6, function(e) return e.ramp ~= ri and math.abs(e.h - r.h) < 2.5 end)
					local b = (covered or half < 2) and 0 or 1
					if sg > 0 then r.bl = b else r.br = b end
				end
			end
		end
	end
	local function blocked(p) return gridNear(deckGrid, p, 2.6, function(e) return e.h < 2.5 end) end
	local function auxNear(p) return gridNear(auxGrid, p, 10) end
	local ctx = {
		nearRoad = function(p, r) return gridNear(roadGrid, p, r) end,
		lowerRamp = function(p, h, r) return gridNear(rampGrid, p, r, function(e) return e.h < h - 4 end) end,
	}

	local data = {}
	local total = 0
	for _, r in HB.ROUTES do
		local verts, count = HB.buildRoute(r, ext, mapF, barrierCol, blocked, auxNear)
		total += count
		table.insert(data, { name = r.name, verts = verts, yAt = r.yAt })
		table.insert(out, string.format("%s: %d parts, %d pieces", r.name, count, #verts - 1))
		task.wait()
	end
	for _, rp in ramps do
		local c = HB.buildRamp(rp.name, rp.rows, ext, mapF, ctx)
		total += c
		local top = 0 for _, r in rp.rows do top = math.max(top, r.h) end
		table.insert(out, string.format("ramp %s: %d long, top %.0f, %d parts", rp.name, rp.L, top, c))
		task.wait()
	end
	-- a ramp's guard rail never stands on another road (a rail end reaching onto the highway at a merge)
	do
		local decks = {}
		for _, mm in ext:GetChildren() do for _, p in mm:GetChildren() do if p.Name == "RampDeck" or p.Name == "Carriageway" then table.insert(decks, p) end end end
		local rpq = RaycastParams.new(); rpq.FilterType = Enum.RaycastFilterType.Include; rpq.FilterDescendantsInstances = decks
		local removed = 0
		for _, mm in ext:GetChildren() do
			if mm.Name:find("^HighwayRamp_") then
				for _, r in mm:GetChildren() do
					if r.Name == "GuardRail" then
						for _, f in { -0.3, 0, 0.3 } do
							local p = r.CFrame:PointToWorldSpace(V(0, 0, f * r.Size.Z))
							local h = workspace:Raycast(p + V(0, 1.5, 0), V(0, -6, 0), rpq)
							if h and h.Instance.Parent ~= mm then r:Destroy(); removed += 1; break end
						end
					end
				end
			end
		end
		table.insert(out, "rails on other roads removed " .. removed)
	end
	total += HB.buildJ3End(ext, mapF)
	local okT, tc = pcall(HB.buildTownJunction, ext, mapF, ramps)
	table.insert(out, okT and ("town junction: " .. tostring(tc)) or ("TOWN JUNCTION ERROR " .. tostring(tc)))
	local okM, mc = pcall(HB.buildMainRoad)
	table.insert(out, okM and ("main road: " .. tostring(mc)) or ("MAIN ROAD ERROR " .. tostring(mc)))
	-- smooth the forks where a branch ends and its ramps begin (round 32, creator: "doesn't look smooth")
	for _, jn in { "J1", "J2", "J3" } do
		local c = HB.forkFill(jn, ext)
		total += c
		table.insert(out, string.format("fork fill %s: %d parts", jn, c))
		task.wait()
	end
	table.insert(out, "guard rails: " .. HB.rails(ext, data, ramps))
	HB.saveRoutes(data, ramps)
	table.insert(out, "parts " .. total)
	return table.concat(out, "\n")
end

-- Round 34b (creator 05:14: "please make the railings connect smoothly on every path of the highway"): every
-- ground-level guard rail is built here again, from the road edges, so the rails always join up. A rail runs
-- 0.3 inside the edge of a road surface (highway or slip road) wherever the ground just outside that edge (0.3 out)
-- is not another road. So where a slip road peels off, the highway's rail turns straight into the slip road's
-- rail, no rail ever stands on a road, and parapets on bridges (0.4 inside the edge) line up with the rails.
function HB.rails(ext, data, ramps)
	local j3m = ext:FindFirstChild("J3_HighwayEnd")
	local removed = 0
	for _, d in ext:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "GuardRail" and not (j3m and d:IsDescendantOf(j3m)) then d:Destroy() removed += 1 end
	end
	for _, c in ext:GetChildren() do if c.Name:match("^GuardRails_") then c:Destroy() end end
	-- every road surface
	local decks = {}
	local DECK = { Carriageway = true, RampDeck = true, ForkFill = true, EndDeck = true, Surface = true, MergeLaneDeck = true }
	for _, root in { ext, Roads.Streets, Roads.Junctions } do
		for _, d in root:GetDescendants() do if d:IsA("BasePart") and DECK[d.Name] then table.insert(decks, d) end end
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = decks
	-- is there another road (not `isSelf`) at this point, at about this height?
	local function otherRoad(q, baseY, isSelf)
		local from = V(q.X, baseY + 3, q.Z)
		for _ = 1, 3 do
			local h = workspace:Raycast(from, V(0, -(from.Y - (baseY - 1.6)), 0), rp)
			if not h then return false end
			if not isSelf(h.Instance) then return math.abs(h.Position.Y - baseY) < 1.6 end
			from = h.Position - V(0, 0.02, 0)
			if from.Y < baseY - 1.6 then return false end
		end
		return false
	end
	local railsMade = 0
	local function draw(parent, pts)
		if #pts < 2 then return end
		local idx = { 1 }
		local a = 1
		while a < #pts do
			local best = a + 1
			local b = a + 2
			while b <= #pts do
				local PA, PB = pts[a], pts[b]
				if (PB - PA).Magnitude > 30 then break end
				local d = (PB - PA).Unit
				local ok = true
				for k = a + 1, b - 1 do
					local w = pts[k] - PA
					if (w - d * w:Dot(d)).Magnitude > 0.15 then ok = false break end
				end
				if not ok then break end
				best = b
				b += 1
			end
			table.insert(idx, best)
			a = best
		end
		for k = 1, #idx - 1 do
			local i1, i2 = idx[k], idx[k + 1]
			local pa, pb = pts[i1] + V(0, 2.3, 0), pts[i2] + V(0, 2.3, 0)
			if (pb - pa).Magnitude > 0.05 then
				strip3(parent, "GuardRail", pa, pb, 0.5, 2.3, RAIL_COL, Enum.Material.Metal, true, 0.3, 0.3)
				railsMade += 1
			end
		end
	end
	-- sample list -> runs of kept points -> rails
	local function emit(parent, samples)
		local run = {}
		for _, sm in samples do
			if sm then table.insert(run, sm) else draw(parent, run) run = {} end
		end
		draw(parent, run)
	end
	local tick = 0
	local function breathe() tick += 1 if tick % 1500 == 0 then task.wait() end end
	-- the highway routes
	for _, rd in data do
		local verts = rd.verts
		local _, m = mitres(verts)
		local name = rd.name
		local prefix = "Highway" .. name .. "_"
		local function isSelf(inst) local pm = inst.Parent return pm ~= nil and pm.Name:sub(1, #prefix) == prefix end
		local mdl = Instance.new("Model") mdl.Name = "GuardRails_" .. name mdl.Parent = ext
		for _, sg in { 1, -1 } do
			local samples = {}
			for k = 1, #verts - 1 do
				local A, B = verts[k] + m[k] * (sg * (HB.HALF - 0.3)), verts[k + 1] + m[k + 1] * (sg * (HB.HALF - 0.3))
				local TA, TB = verts[k] + m[k] * (sg * (HB.HALF + 0.3)), verts[k + 1] + m[k + 1] * (sg * (HB.HALF + 0.3))
				local cnt = math.max(1, math.ceil((B - A).Magnitude))
				for c = 0, cnt - 1 do
					local t = c / cnt
					local q, tq = A:Lerp(B, t), TA:Lerp(TB, t)
					local baseY = rd.yAt and rd.yAt(verts[k]:Lerp(verts[k + 1], t)) or Y
					if otherRoad(tq, baseY, isSelf) then
						table.insert(samples, false)
					else
						table.insert(samples, V(q.X, baseY, q.Z))
					end
					breathe()
				end
			end
			emit(mdl, samples)
		end
	end
	-- the ramps (ground-level edges; bridges have parapets)
	for _, rpm in ramps do
		local mdl = ext:FindFirstChild("HighwayRamp_" .. rpm.name)
		if mdl then
			local function isSelf(inst) return inst.Parent == mdl end
			local rows = rpm.rows
			local isArmJT = rpm.armSide ~= nil
			for _, sg in { 1, -1 } do
				local samples = {}
				for k = 1, #rows - 1 do
					local r1, r2 = rows[k], rows[k + 1]
					local cnt = math.max(1, math.ceil((r2.p - r1.p).Magnitude))
					for c = 0, cnt - 1 do
						local t = c / cnt
						local r = t < 0.5 and r1 or r2
						local code = sg > 0 and r.bl or r.br
						local noRail = (sg > 0 and r.noRailL) or (sg < 0 and r.noRailR)
						local half = sg > 0 and (r1.hl + (r2.hl - r1.hl) * t) or (r1.hr + (r2.hr - r1.hr) * t)
						local p = r1.p:Lerp(r2.p, t)
						local left = r1.left:Lerp(r2.left, t).Unit
						local baseY = Y + (r1.h + (r2.h - r1.h) * t) - 0.03
						local ok = code ~= 2 and not noRail and half >= 2 and not (isArmJT and math.abs(p.X) < 34)
						if ok then
							local q, tq = p + left * sg * (half - 0.3), p + left * sg * (half + 0.3)
							if otherRoad(tq, baseY, isSelf) then ok = false
							else table.insert(samples, V(q.X, baseY, q.Z)) end
						end
						if not ok then table.insert(samples, false) end
						breathe()
					end
				end
				emit(mdl, samples)
			end
		end
	end
	return string.format("%d old removed, %d made", removed, railsMade)
end

-- The end of the J3 branch (round 32b, creator: "the highway ends gradually ... into a normal two lane road and
-- slowly into a one lane road and slowly the lane markings go away"). s = studs past the branch end, along it:
--   0..100   the outer lane of each side ends (edge line 32 -> 18), surface 42 -> 21 each side, barrier to 96 + cushion
--   100..170 the two sides come together (inner edge lines 4 -> 0.35, surface 21 -> 12 = a 24-wide road)
--   135..150 a double white line in the middle, then shorter and shorter centre dashes, gone by 178
--   150..175 the edge lines turn into fading dashes; the mountain road (no lines) carries on from there.
-- Everything is flat at road height 0.2; J3Road_Ashfell starts at s 40 (its first pieces are hidden under this).
HB.J3_END_LEN = 180
function HB.buildJ3End(parent, mapFolder)
	local j = HB.J.J3
	local P0 = L2W(j, 0, -HB.NEND - HB.J3_END)
	local u = -j.ez
	local left = leftN(u)
	local mdl = Instance.new("Model")
	mdl.Name = "J3_HighwayEnd"
	mdl.Parent = parent
	local n = 0
	local function ease(a, b, s0, s1, s) return a + (b - a) * sstep((s - s0) / (s1 - s0)) end
	local function E(s) if s <= 100 then return ease(42, 21, 0, 100, s) end return ease(21, 12, 100, 170, s) end
	local function Lo(s) if s <= 100 then return ease(32, 18, 0, 100, s) end return ease(18, 10.5, 100, 170, s) end
	local function Li(s) return ease(4, 0.35, 100, 135, s) end
	local function at(s, x) return P0 + u * s + left * x end
	-- road surface, 2 studs at a time
	local L = HB.J3_END_LEN
	for s = 0, L - 2, 2 do
		local w = 2 * E(s + 1)
		local p = strip(mdl, "EndDeck", at(s, 0), at(s + 2, 0), w, 1, Y - 1, ROAD_COL, Enum.Material.Asphalt, true, 0.15, 0.15)
		p:SetAttribute("RoadSurface", true)
		n += 1
		if mapFolder and s % 6 == 0 then strip(mapFolder, "Part", at(s, 0), at(s + 6, 0), math.max(w * 0.75, 24), 1, Y - 1, MAP_COL, Enum.Material.SmoothPlastic, false, 0.2, 0.2) end
	end
	-- lines: solid runs as a polyline; "fade" ranges as dashes that get shorter
	local function lineAlong(getX, s0, s1, dashFrom)
		local s = s0
		while s < s1 do
			local s2 = math.min(s + 4, s1)
			local draw, len = true, s2 - s
			if dashFrom and s >= dashFrom then
				-- dashes: on-length shrinks from 4 to 1 across the fade range, gap 6
				local f = math.clamp((s - dashFrom) / math.max(s1 - dashFrom, 1), 0, 1)
				len = 4 - 3 * f
				s2 = s + len
				local pA, pB = at(s, getX(s)), at(s2, getX(s2))
				strip(mdl, "EndLine", pA, pB, 0.4, 0.05, Y + 0.015, LINE_COL, Enum.Material.SmoothPlastic, false)
				n += 1
				s = s2 + 6
			else
				strip(mdl, "EndLine", at(s, getX(s)), at(s2, getX(s2)), 0.4, 0.05, Y + 0.015, LINE_COL, Enum.Material.SmoothPlastic, false, 0.05, 0.05)
				n += 1
				s = s2
			end
		end
	end
	for _, sg in { 1, -1 } do
		lineAlong(function(s) return sg * Lo(s) end, 0, 176, 150) -- edge line, fading out
		lineAlong(function(s) return sg * Li(s) end, 0, 150) -- inner edge line, becomes half of the double line
	end
	lineAlong(function() return 0 end, 152, 178, 152) -- centre dashes, shorter and shorter
	-- central barrier to s 96, then a crash cushion
	strip(mdl, "CentralBarrier", at(0, 0), at(92, 0), 1.6, 2.6, Y - 0.05, Color3.fromRGB(202, 203, 209), Enum.Material.Concrete, true, 0.1, 0)
	local c = at(94.6, 0)
	local cf = CFrame.lookAt(V(c.X, Y + 1.25, c.Z), V(c.X, Y + 1.25, c.Z) + u)
	part(mdl, "Cushion", V(1.9, 2.5, 5.2), cf, Color3.fromRGB(245, 190, 20), Enum.Material.SmoothPlastic, true)
	for _, z in { -1.6, 0, 1.6 } do part(mdl, "CushionStripe", V(1.95, 2.52, 0.55), cf * CFrame.new(0, 0, z), Color3.fromRGB(25, 25, 25), Enum.Material.SmoothPlastic, false) end
	part(mdl, "CushionNose", V(1.9, 2.5, 1.9), cf * CFrame.new(0, 0, -2.8) * CFrame.Angles(0, math.rad(45), 0), Color3.fromRGB(245, 190, 20), Enum.Material.SmoothPlastic, true)
	n += 6
	-- guard rails carry on along the narrowing edges, then stop
	for _, sg in { 1, -1 } do
		for s = 0, 116, 4 do
			local a, b = at(s, sg * (E(s) - 0.3)), at(s + 4, sg * (E(s + 4) - 0.3))
			strip(mdl, "GuardRail", a, b, 0.5, 2.3, 0, RAIL_COL, Enum.Material.Metal, true, 0.25, 0.25)
			n += 1
		end
	end
	return n
end

-- Round 33: the town junction's fixed parts. The old raised town highway, its 4 raised slip ramps, the two town
-- roundabouts and the old under-bridge bits go (backup: ServerStorage.TownHighwayBackup). The highway (South Ring,
-- now a closed loop) runs on the ground and dips 14 under a flat MainRoad bridge: a cutting with concrete walls
-- (the ground plate gets a hole there). Slip roads come from HB.rampSpecs("JT").
HB.TRENCH = { x = 344, half = 48, wall = 46.75 }
function HB.removeOldTown()
	local n = 0
	for _, c in Roads.Highway:GetChildren() do if c.Name ~= "Extension" then c:Destroy() n += 1 end end
	for _, nm in { "Roundabout_HighwayWest", "Roundabout_HighwayEast" } do local o = Roads.Roundabouts:FindFirstChild(nm) if o then o:Destroy() n += 1 end end
	for _, c in Roads.Streets:GetChildren() do if c.Name:match("^SlipLink_") or c.Name == "MainRoad_UnderHighway" then c:Destroy() n += 1 end end
	for _, nm in { "Junction_HighwayNorth", "Junction_HighwaySouth" } do local o = Roads.Junctions:FindFirstChild(nm) if o then o:Destroy() n += 1 end end
	for _, nm in { "Speed90_EastboundSlipRoad", "Speed90_WestboundSlipRoad", "Speed90_HighwayFromEast", "Speed90_HighwayFromWest",
		"Stop_EastboundSlipRoad", "Stop_WestboundSlipRoad", "Stop_DrivingCentreExit" } do
		local o = Roads.Signs:FindFirstChild(nm) if o then o:Destroy() n += 1 end
	end
	return n
end
function HB.cutGround()
	local bp = workspace.Baseplate
	if bp:GetAttribute("CutForDip") and bp:GetAttribute("CutZ") == HB.DIP.zc then return 0 end
	if bp:GetAttribute("CutForDip") then
		-- (the cutting moved: put the plate back whole first)
		-- (only the 3 pieces cutGround made, marked DipPiece; the older 2048 x 800 plate south of it stays)
		for _, c in bp:GetChildren() do
			if c:IsA("BasePart") and c.Name == "Baseplate" and (c:GetAttribute("DipPiece") or c.Size.Z < 300) then c:Destroy() end
		end
		bp.Size = V(2048, 16, 2048)
		bp.CFrame = CFrame.new(0, -8, 0)
		bp:SetAttribute("CutForDip", nil)
	end
	local T = HB.TRENCH
	local function piece(x0, x1, z0, z1)
		local p = bp:Clone()
		for _, c in p:GetChildren() do c:Destroy() end
		p.Size = V(x1 - x0, 16, z1 - z0)
		p.CFrame = CFrame.new((x0 + x1) / 2, -8, (z0 + z1) / 2)
		p.Name = "Baseplate"
		p:SetAttribute("DipPiece", true)
		p.Parent = bp
	end
	local zc = HB.DIP.zc
	piece(-1024, 1024, -1024, zc - T.half)
	piece(-1024, -T.x, zc - T.half, zc + T.half)
	piece(T.x, 1024, zc - T.half, zc + T.half)
	bp.Size = V(2048, 16, 1024 - (zc + T.half))
	bp.CFrame = CFrame.new(0, -8, (1024 + zc + T.half) / 2)
	bp:SetAttribute("CutForDip", true)
	bp:SetAttribute("CutZ", zc)
	return 3
end
function HB.buildTownJunction(parent, mapFolder, ramps)
	local n = HB.cutGround()
	local mdl = Instance.new("Model")
	mdl.Name = "TownCutting"
	mdl.Parent = parent
	local T = HB.TRENCH
	local zc = HB.DIP.zc
	local function y(x) return HB.dipY(V(x, 0, zc)) end
	local FLOOR_COL = Color3.fromRGB(150, 150, 146)
	local x = -T.x
	while x < T.x do
		local x2 = math.min(x + 10, T.x)
		local ya, yb = y(x), y(x2)
		-- floor under the carriageway + concrete verges up to the walls
		strip3(mdl, "CuttingFloor", V(x, ya - 1.02, zc), V(x2, yb - 1.02, zc), 2 * T.half, 3, FLOOR_COL, Enum.Material.Concrete, true, 0.05, 0.05)
		for _, sg in { 1, -1 } do
			strip3(mdl, "CuttingVerge", V(x, ya - 0.04, zc + sg * 45), V(x2, yb - 0.04, zc + sg * 45), 6, 1, FLOOR_COL, Enum.Material.Concrete, true, 0.05, 0.05)
		end
		n += 3
		x = x2
	end
	-- retaining walls (round 34b): only where the cutting is deep (|x| <= 300; the slip roads leave the highway
	-- just past there), and under the MainRoad bridge only up to the bridge deck (no bump across Main Road)
	local WALL_X, BRIDGE_X = 300, 18.5
	local xs = {}
	local xw = -WALL_X
	while xw < WALL_X - 0.01 do
		table.insert(xs, xw)
		local nx = xw + 10
		if xw < -BRIDGE_X and nx > -BRIDGE_X then nx = -BRIDGE_X end
		if xw < BRIDGE_X and nx > BRIDGE_X then nx = BRIDGE_X end
		xw = math.min(nx, WALL_X)
	end
	table.insert(xs, WALL_X)
	for k = 1, #xs - 1 do
		local xa, xb = xs[k], xs[k + 1]
		local underBridge = xa >= -BRIDGE_X - 0.01 and xb <= BRIDGE_X + 0.01
		for _, sg in { 1, -1 } do
			local bot = math.min(y(xa), y(xb)) - 3
			local top = underBridge and -3.25 or 1.4
			if top - bot > 0.5 then
				part(mdl, "RetainingWall", V(xb - xa, top - bot, 1.5), CFrame.new((xa + xb) / 2, (top + bot) / 2, zc + sg * T.wall), CONC_COL, Enum.Material.Concrete, true)
				n += 1
				if not underBridge then
					part(mdl, "WallCap", V(xb - xa + 0.02, 0.35, 2.1), CFrame.new((xa + xb) / 2, top + 0.17, zc + sg * T.wall), Color3.fromRGB(170, 170, 166), Enum.Material.Concrete, true)
					n += 1
				end
			end
		end
	end
	-- (round 34: the arms meet Main Road at traffic lights / merge alongside it: HB.buildMainRoad. Guard rails on the
	--  arms are taken off near Main Road so the merge lanes open onto it)
	for _, mdl2 in parent:GetChildren() do
		if mdl2.Name:match("^HighwayRamp_JT_M%a_O%a+L?e?f?t?R?i?g?h?t?$") and (mdl2.Name:find("Left") or mdl2.Name:find("Right")) then
			for _, p in mdl2:GetChildren() do
				if p.Name == "GuardRail" and math.abs(p.Position.X) < 34 then p:Destroy() end
			end
		end
	end
	for _, rp in {} do
		if rp.name:match("^JT_M%a_Off") then
			local r = rp.rows[#rp.rows]
			local back = rp.rows[math.max(#rp.rows - 2, 1)]
			local u = (r.p - back.p).Unit
			local at = r.p - u * 1.2
			for k = -5, 5, 2 do
				local c = at + r.left * k
				part(mdl, "GiveWay_" .. rp.name .. "_" .. k, V(0.6, 0.05, 1.4), CFrame.lookAt(V(c.X, Y + 0.035, c.Z), V(c.X, Y + 0.035, c.Z) + r.left), LINE_COL, Enum.Material.SmoothPlastic, false)
				n += 1
			end
		end
	end
	return n
end

-- Round 34: Main Road from the town (z -620) over the highway bridge to the driving centre (z -1460), with the two
-- traffic-light junctions where the slip roads' right-turn arms meet it (north z -790, south z -1110).
-- Pieces end at the junctions so the lane map puts the lights on Main Road's lanes there.
HB.MAINROAD = { townZ = -620, dcZ = -1460, jN = -790, jS = -1110, box = 15, mergePar = 8, mergeTaper = 45 }
-- round 34b: where a left arm becomes Main Road's extra lane (x 14..28 each side) and tapers into it.
-- Returns { { sx = side, z0 = world z where the arm ends, dir = +1 / -1 along Main Road (taper direction) } }
function HB.mergeZones()
	if not HB.ARM_END_Z then HB.rampSpecs("JT") end
	local zc = HB.J.JT.O.Z
	return { { sx = 1, z0 = zc + HB.ARM_END_Z, dir = 1 }, { sx = -1, z0 = zc + HB.ARM_END_Z, dir = 1 },
		{ sx = -1, z0 = zc - HB.ARM_END_Z, dir = -1 }, { sx = 1, z0 = zc - HB.ARM_END_Z, dir = -1 } }
end
-- outer edge of the extra lane, s studs from where the arm ends (28 -> 14)
function HB.mergeOuter(s)
	local M = HB.MAINROAD
	if s <= M.mergePar then return 28 end
	return 28 - 14 * sstep((s - M.mergePar) / M.mergeTaper)
end
function HB.buildMainRoad()
	local S, J, TS = Roads.Streets, Roads.Junctions, Roads.TrafficSignals
	local MRd = HB.MAINROAD
	for _, f in { { S, "MainRoad_HighwayBridge" }, { J, "Junction_MainRoadNorth" }, { J, "Junction_MainRoadSouth" }, { TS, "Signals_MainRoadNorth" }, { TS, "Signals_MainRoadSouth" } } do
		local o = f[1]:FindFirstChild(f[2]) if o then o:Destroy() end
	end
	local ROADC = Color3.fromRGB(55, 55, 60)
	local WHITE = Color3.fromRGB(240, 240, 240)
	local n = 0
	local function p(parent, name, size, cf, col, mat, collide)
		n += 1
		return part(parent, name, size, cf, col, mat, collide)
	end
	local m = Instance.new("Model") m.Name = "MainRoad_HighwayBridge"
	local function piece(z0, z1, tag)
		local sub = Instance.new("Model") sub.Name = "MainRoad_" .. tag sub.Parent = m
		p(sub, "Surface", V(28, 1, z1 - z0), CFrame.new(0, -0.3, (z0 + z1) / 2), ROADC, Enum.Material.Asphalt)
		local k = 0
		for z = z0 + 8, z1 - 8, 12 do k += 1 p(sub, string.format("CentreDash_%02d", k), V(0.5, 0.05, 6), CFrame.new(0, 0.23, z), WHITE, Enum.Material.SmoothPlastic, false) end
		for _, x in { -13, 13 } do
			-- (no edge line beside an extra lane: the lane's own lines take over there)
			local cuts = {}
			for _, mz in HB.mergeZones() do
				local zA, zB = mz.z0, mz.z0 + mz.dir * (MRd.mergePar + MRd.mergeTaper)
				table.insert(cuts, { math.min(zA, zB), math.max(zA, zB) })
			end
			local a = z0 + 1
			local segs = {}
			table.sort(cuts, function(c1, c2) return c1[1] < c2[1] end)
			for _, c in cuts do
				if c[2] > a and c[1] < z1 - 1 then
					if c[1] > a then table.insert(segs, { a, c[1] }) end
					a = math.max(a, c[2])
				end
			end
			if z1 - 1 > a then table.insert(segs, { a, z1 - 1 }) end
			for _, sg in segs do
				if sg[2] - sg[1] > 0.5 then p(sub, "EdgeLine", V(0.4, 0.05, sg[2] - sg[1]), CFrame.new(x, 0.23, (sg[1] + sg[2]) / 2), WHITE, Enum.Material.SmoothPlastic, false) end
			end
		end
	end
	local b = MRd.box
	piece(MRd.jN + b, MRd.townZ, "North")
	piece(MRd.jS + b, MRd.jN - b, "Bridge")
	piece(MRd.dcZ, MRd.jS - b, "South")
	-- the extra lanes where the left arms join / leave (deck in thin slices through the taper, outer edge line,
	-- dashed line between the extra lane and Main Road's own lane)
	for k, mz in HB.mergeZones() do
		local lm = Instance.new("Model") lm.Name = "MergeLane_" .. k lm.Parent = m
		local L = MRd.mergePar + MRd.mergeTaper
		local sx, dir = mz.sx, mz.dir
		local function zAt(s0) return mz.z0 + dir * s0 end
		local s0 = -0.3
		while s0 < L do
			local s1 = (s0 < MRd.mergePar) and MRd.mergePar or math.min(s0 + 0.5, L)
			local w = HB.mergeOuter((s0 + s1) / 2) - 14
			if w > 0.05 then
				local d = p(lm, "MergeLaneDeck", V(w + 0.6, 1, s1 - s0), CFrame.new(sx * (13.7 + (w + 0.6) / 2), -0.3, (zAt(s0) + zAt(s1)) / 2), ROADC, Enum.Material.Asphalt)
				d:SetAttribute("RoadSurface", true)
			end
			s0 = s1
		end
		-- outer edge line (1 inside the edge), joining Main Road's edge line at the end of the taper
		local prev
		for s1 = 0, L, 2 do
			local q = V(sx * (HB.mergeOuter(s1) - 1), 0.23, zAt(s1))
			if prev then
				local mid = (prev + q) / 2
				p(lm, "MergeLine", V(0.4, 0.05, (q - prev).Magnitude + 0.1), CFrame.lookAt(mid, q), WHITE, Enum.Material.SmoothPlastic, false)
			end
			prev = q
		end
		-- dashed line between the lanes, while the extra lane is still wide
		local sD = 0.5
		while sD < L do
			local w = HB.mergeOuter(sD + 1.5) - 14
			if w < 7 then break end
			p(lm, "MergeDash", V(0.4, 0.05, 3), CFrame.new(sx * 13.6, 0.23, zAt(sD + 1.5)), WHITE, Enum.Material.SmoothPlastic, false)
			sD += 6
		end
	end
	-- the bridge over the cutting
	local zc = HB.DIP.zc
	local CONC = Color3.fromRGB(190, 190, 186)
	p(m, "BridgeDeck", V(36, 2.4, 101), CFrame.new(0, -2.0, zc), CONC, Enum.Material.Concrete)
	for _, sg in { -1, 1 } do
		p(m, "BridgeEdge", V(4, 0.6, 104), CFrame.new(sg * 16, 0, zc), Color3.fromRGB(175, 175, 170), Enum.Material.Concrete)
		p(m, "Parapet", V(1, 2.6, 104), CFrame.new(sg * 17.5, 1.3, zc), CONC, Enum.Material.Concrete)
		p(m, "ParapetCap", V(1.4, 0.3, 104.2), CFrame.new(sg * 17.5, 2.75, zc), Color3.fromRGB(165, 165, 160), Enum.Material.Concrete)
		p(m, "Fascia", V(0.6, 2.4, 101), CFrame.new(sg * 18.2, -2.0, zc), Color3.fromRGB(70, 110, 160), Enum.Material.SmoothPlastic)
		local plate = p(m, "NamePlate", V(0.2, 1.6, 14), CFrame.new(sg * 18.55, -2.0, zc), Color3.fromRGB(240, 240, 240), Enum.Material.SmoothPlastic, false)
		local gui = Instance.new("SurfaceGui") gui.Face = sg > 0 and Enum.NormalId.Right or Enum.NormalId.Left gui.PixelsPerStud = 40 gui.Parent = plate
		local t = Instance.new("TextLabel") t.Size = UDim2.fromScale(1, 1) t.BackgroundTransparency = 1 t.Text = "MAIN ROAD BRIDGE" t.TextScaled = true t.Font = Enum.Font.GothamBold t.TextColor3 = Color3.fromRGB(40, 60, 90) t.Parent = gui
	end
	m.Parent = S
	-- the two junctions: box, stop lines, traffic lights (copies of the town-centre ones)
	local src = TS:FindFirstChild("Signals_TownCentre")
	local srcC = V(0, 0, -200)
	local function junction(name, zj, armX, armDir, signals)
		local jm = Instance.new("Model") jm.Name = name
		p(jm, "Surface", V(28, 1, 2 * b), CFrame.new(0, -0.3, zj), ROADC, Enum.Material.Asphalt)
		local function stop(nm, at, dir, w)
			p(jm, "StopLine_" .. nm, V(w, 0.05, 0.9), CFrame.lookAt(at, at + dir), WHITE, Enum.Material.SmoothPlastic, false)
		end
		stop("MainRoadN", V(7, 0.23, zj - b - 1.5), V(0, 0, 1), 12)
		stop("MainRoadS", V(-7, 0.23, zj + b + 1.5), V(0, 0, -1), 12)
		stop("SlipRoad", V(armX - armDir.X * 1.5, 0.23, zj), armDir, 12)
		jm.Parent = J
		if src then
			local sm = Instance.new("Model") sm.Name = name:gsub("Junction_", "Signals_")
			for _, sn in signals do
				local s = src:FindFirstChild(sn)
				if s then
					local c = s:Clone()
					c:PivotTo(c:GetPivot() + (V(0, 0, zj) - srcC))
					c.Parent = sm
					n += 1
				end
			end
			sm.Parent = TS
		end
	end
	junction("Junction_MainRoadNorth", MRd.jN, 14, V(-1, 0, 0), { "Signal_FromNorth", "Signal_FromSouth", "Signal_FromEast" })
	junction("Junction_MainRoadSouth", MRd.jS, -14, V(1, 0, 0), { "Signal_FromNorth", "Signal_FromSouth", "Signal_FromWest" })
	-- minimap
	local mm = game.ReplicatedStorage.MiniMapRoads
	for _, c in mm:GetChildren() do
		if c:IsA("BasePart") and c.Name == "MainRoadLink" then c:Destroy() end
		if c:IsA("BasePart") and math.abs(c.Position.X) < 1 and c.Size.X == 28 and c.Position.Z < -620 and c.Position.Z > -1460 then c:Destroy() end
	end
	local mp = part(mm, "MainRoadLink", V(28, 1, MRd.townZ - MRd.dcZ), CFrame.new(0, -0.3, (MRd.townZ + MRd.dcZ) / 2), MAP_COL, Enum.Material.SmoothPlastic, false)
	return n
end

-- AI lanes through the J3 end (RoadGraphBuilder joins "open" ends to the mountain road's lanes; "join" = into
-- the lane made just before it). Lane centres: 11 / 25 on the highway, about 5.5 on the 24-wide road.
function HB.j3EndLanes()
	local j = HB.J.J3
	local P0 = L2W(j, 0, -HB.NEND - HB.J3_END)
	local u = -j.ez
	local left = leftN(u)
	local function ease(a, b, s0, s1, s) return a + (b - a) * sstep((s - s0) / (s1 - s0)) end
	local function lane(fromS, toS, step, xf)
		local pts = {}
		local s = fromS
		local dir = toS > fromS and 1 or -1
		while (toS - s) * dir > -0.01 do
			local p = P0 + u * s + left * xf(s)
			table.insert(pts, V(p.X, Y, p.Z))
			s += step * dir
		end
		return pts
	end
	return {
		{ name = "J3End_Out", start = "split", finish = "open", pts = lane(0, 172, 8, function(s) return ease(11, 5.5, 60, 170, s) end) },
		{ name = "J3End_OutMerge", start = "split", finish = "join", pts = lane(0, 96, 8, function(s) return ease(25, 11.5, 0, 92, s) end) },
		{ name = "J3End_In", start = "open", finish = "merge", pts = lane(172, 0, 8, function(s) return -ease(11, 5.5, 60, 170, s) end) },
	}
end

-- (old, round 32: the J3 roundabout; not built any more since round 32b)
function HB.makeJ3Roundabout(parent, mapFolder)
	local src = Roads.Roundabouts.Roundabout_HighwayWest
	local isl0 = src:FindFirstChild("Island", true)
	local m = src:Clone()
	for _, c in m:GetChildren() do
		if c.Name == "Pavement" or c.Name:match("^JoinFill") or c.Name:match("^GiveWay") then c:Destroy() end
	end
	m.Name = "Roundabout_J3"
	local c = HB.RB.J3.c
	local d = V(c.X - isl0.Position.X, 0, c.Z - isl0.Position.Z)
	m:PivotTo(m:GetPivot() + d)
	m.Parent = parent
	-- give-way lines (double dashes) across each entry lane: the branch (lanes 4..32 left of the way in) and the two
	-- mountain roads at -10 and 60 degrees (MountainRoadDefs J3Road_Ashfell / J3Road_Loop, lane 0..11)
	local ezb = HB.J.J3.ez
	for _, arm in { { math.deg(math.atan2(ezb.Z, ezb.X)), 4.5, 31.5 }, { -10, 0.8, 11 }, { 60, 0.8, 11 } } do
		local a = math.rad(arm[1])
		local outDir = V(math.cos(a), 0, math.sin(a))
		local inDir = -outDir
		local lft = leftN(inDir)
		for row, rr in { HB.RB.J3.rOut + 1.2, HB.RB.J3.rOut + 2.6 } do
			local x = arm[2]
			local i = 1
			while x + 2.4 <= arm[3] + 0.01 do
				local q = c + outDir * rr + lft * (x + 1.2)
				local gw = part(m, string.format("GiveWay_J3_%d_%d", row, i), V(0.6, 0.05, 2.4), CFrame.lookAt(V(q.X, 0.23, q.Z), V(q.X, 0.23, q.Z) + lft), Color3.fromRGB(240, 240, 240), Enum.Material.SmoothPlastic, false)
				gw.CanQuery = false
				x += 3.5
				i += 1
			end
		end
	end
	if mapFolder then
		local disc = Instance.new("Part")
		disc.Name = "Part"
		disc.Shape = Enum.PartType.Cylinder
		disc.Anchored = true
		disc.CanCollide = false
		disc.CanTouch = false
		disc.Size = V(1, 2 * HB.RB.J3.rOut, 2 * HB.RB.J3.rOut)
		disc.CFrame = CFrame.new(c.X, Y - 0.5, c.Z) * CFrame.Angles(0, 0, math.rad(90))
		disc.Color = MAP_COL
		disc.Material = Enum.Material.SmoothPlastic
		disc.Parent = mapFolder
	end
	return m
end

-- Fork smoothing (round 32). Looks straight down across the end of a branch and the start of its ramps, row by row
-- (one row every stud along the branch), and paves (just under the road surface) every gap narrower than 8 studs
-- between road surfaces (the seam at the branch end, the start of the grass wedges) plus small steps on the outer
-- edges right at the branch end, so the road spreads out smoothly instead of in square-cut pieces.
function HB.forkFill(jn, parent)
	if not ringD then prepRoads() end
	local j = HB.J[jn]
	local p0, u0 = northAt(j, 0, 0)
	local left = leftN(u0)
	local T0, T1, X0, X1, DX = -30, 300, -130, 130, 0.5
	local decks = {}
	local ctr = p0 + u0 * ((T0 + T1) / 2)
	for _, d in parent:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "Carriageway" or d.Name == "RampDeck") then
			local q = d.Position
			if (V(q.X, 0, q.Z) - ctr).Magnitude < 360 + d.Size.Magnitude / 2 then table.insert(decks, d) end
		end
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = decks
	local nx = math.floor((X1 - X0) / DX) + 1
	local rows = {}
	for t = T0, T1 do
		local c = p0 + u0 * t
		local cov = table.create(nx, false)
		for i = 1, nx do
			local x = X0 + (i - 1) * DX
			local q = c + left * x
			local r = workspace:Raycast(V(q.X, 1.2, q.Z), V(0, -1.6, 0), rp)
			cov[i] = r ~= nil and r.Position.Y > 0.1
		end
		rows[t] = cov
		if t % 20 == 0 then task.wait() end
	end
	-- fill marks: gaps < 8 studs between covered stretches
	local fill = {}
	local GAP = math.floor(8 / DX)
	for t = T0, T1 do
		local cov = rows[t]
		local f = table.create(nx, false)
		local lastCov
		for i = 1, nx do
			if cov[i] then
				if lastCov and i - lastCov > 1 and i - lastCov - 1 < GAP then
					for k = lastCov + 1, i - 1 do f[k] = true end
				end
				lastCov = i
			end
		end
		fill[t] = f
	end
	-- no ladders: a cell is paved if most of the 7 rows around it say so
	do
		local sm = {}
		for t = T0, T1 do
			local f = table.create(nx, false)
			for i = 1, nx do
				local c = 0
				for t2 = t - 3, t + 3 do if fill[t2] and fill[t2][i] then c += 1 end end
				f[i] = c >= 4
			end
			sm[t] = f
		end
		fill = sm
	end
	-- outer edges near the branch end: taper out small steps (at most 3 studs, 1 in 8)
	local function edges(t)
		local cov, lo, hi = rows[t], nil, nil
		for i = 1, nx do if cov[i] then lo = lo or i; hi = i end end
		return lo, hi
	end
	local K, CAP, W = 0.125 * DX, math.floor(3 / DX), 26
	for t = -20, 40 do
		local lo, hi = edges(t)
		if lo then
			local bestLo, bestHi = lo, hi
			for t2 = math.max(T0, t - W), math.min(T1, t + W) do
				local l2, h2 = edges(t2)
				if l2 then
					local slack = math.abs(t2 - t) / (DX * 8)
					bestLo = math.min(bestLo, math.floor(l2 + slack))
					bestHi = math.max(bestHi, math.ceil(h2 - slack))
				end
			end
			for i = math.max(1, lo - CAP, bestLo), lo - 1 do fill[t][i] = true end
			for i = hi + 1, math.min(nx, hi + CAP, bestHi) do fill[t][i] = true end
		end
	end
	-- build: runs of filled cells per row, merged over rows while they line up
	local mdl = Instance.new("Model")
	mdl.Name = "ForkFill_" .. jn
	local count = 0
	local open = {} -- key "a:b" -> { a, b, t0 }
	local function emit(a, b, ta, tb)
		local xa, xb = X0 + (a - 1) * DX - DX / 2, X0 + (b - 1) * DX + DX / 2
		local ca = p0 + u0 * (ta - 0.5) + left * ((xa + xb) / 2)
		local cb = p0 + u0 * (tb + 0.5) + left * ((xa + xb) / 2)
		local mid = (ca + cb) / 2
		local pp = part(mdl, "ForkFill", V(xb - xa, 1, (cb - ca).Magnitude), CFrame.lookAt(V(mid.X, 0.12 - 0.5, mid.Z), V(cb.X, 0.12 - 0.5, cb.Z)), ROAD_COL, Enum.Material.Asphalt, true)
		pp:SetAttribute("RoadSurface", true)
		count += 1
	end
	for t = T0, T1 + 1 do
		local f = fill[t]
		local runs = {}
		if f then
			local i = 1
			while i <= nx do
				if f[i] then
					local k = i
					while k + 1 <= nx and f[k + 1] do k += 1 end
					runs[i .. ":" .. k] = { i, k }
					i = k + 1
				else
					i += 1
				end
			end
		end
		for key, o in open do
			if not runs[key] then emit(o[1], o[2], o[3], t - 1); open[key] = nil end
		end
		for key, r in runs do
			if not open[key] then open[key] = { r[1], r[2], t } end
		end
	end
	mdl.Parent = parent
	return count
end

---------------------------------------------------------------- blue signs
local function makeSign(parent, name, base, travel, title, lines)
	local mdl = Instance.new("Model")
	mdl.Name = name
	local W, H = (#lines == 0) and 18 or 24, (#lines == 0) and 4.5 or 9
	local right = V(-travel.Z, 0, travel.X)
	for _, sx in { -1, 1 } do
		local p = base + right * (sx * (W / 2 - 2))
		part(mdl, "Pole", V(0.6, 10 + H, 0.6), CFrame.new(p + V(0, (10 + H) / 2, 0)), Color3.fromRGB(90, 90, 95), Enum.Material.Metal, true)
	end
	local c = base + V(0, 10 + H / 2, 0) - travel * 0.5
	local board = part(mdl, "Board", V(W, H, 0.4), CFrame.lookAt(c, c - travel), Color3.fromRGB(28, 84, 176), Enum.Material.SmoothPlastic, true)
	part(mdl, "Back", V(W, H, 0.1), CFrame.lookAt(c + travel * 0.25, c + travel), Color3.fromRGB(150, 150, 155), Enum.Material.Metal, false)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 14
	sg.LightInfluence = 0.3
	sg.Parent = board
	local fr = Instance.new("Frame")
	fr.Size = UDim2.fromScale(1, 1)
	fr.BackgroundTransparency = 1
	fr.Parent = sg
	local st = Instance.new("UIStroke"); st.Color = Color3.new(1, 1, 1); st.Thickness = 4; st.Parent = fr
	local pad = Instance.new("UIPadding")
	for _, k in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do pad[k] = UDim.new(0, 9) end
	pad.Parent = fr
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 2)
	list.Parent = fr
	local function label(text, scaleH, order, font)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, 0, scaleH, -2)
		t.Text = text
		t.TextScaled = true
		t.Font = font
		t.TextColor3 = Color3.new(1, 1, 1)
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.LayoutOrder = order
		t.Parent = fr
	end
	if #lines == 0 then
		label(title, 1, 1, Enum.Font.GothamBlack)
	else
		label(title, 0.4, 1, Enum.Font.GothamBlack)
		for i, l in lines do label(l, 0.6 / #lines, i + 1, Enum.Font.GothamBold) end
	end
	mdl.Parent = parent
	return mdl
end

-- where: { "T", junction, distance along the through road, side offset, travel sign } or { "Q", junction, distance out on the north loop, offset, travel sign }
HB.SIGNS = {
	{ { "P", V(-700, 0, -626), V(-1, 0, 0) }, "J1", { "▲  South Loop", "◀  North Loop" } },
	-- round 33: the town junction (no roundabouts any more)
	{ { "T", "JT", 1400, 52, -1 }, "Swallow Estate", { "◀  Exit: Swallow Estate" } },
	{ { "T", "JT", 540, 56, -1 }, "Town Centre", { "◀  Exit: Town Centre", "◀  Driving Centre" } },
	{ { "T", "JT", -480, 56, -1 }, "Kestrel Estate", { "◀  Exit: Kestrel Estate" } },
	{ { "T", "JT", -900, 52, 1 }, "Town Centre", { "◀  Exit: Town Centre", "◀  Driving Centre", "◀  Dealership" } },
	{ { "T", "J1", -880, -52, 1 }, "J1", { "▲  Town Centre", "◀  North Loop" } },
	{ { "Q", "J1", 330, -52, -1 }, "J1", { "◀  Left lane: Town", "▶  Right lane: South Loop" } },
	{ { "Q", "J1", 760, 52, 1 }, "North Loop", {} },
	{ { "T", "J1", -1000, 52, -1 }, "South Loop", {} },
	{ { "T", "J2", 1080, 52, -1 }, "J2", { "▲  Town Centre", "◀  North Loop" } },
	{ { "T", "J2", -880, -52, 1 }, "J2", { "▲  South Loop", "◀  North Loop" } },
	{ { "Q", "J2", 330, -52, -1 }, "J2", { "◀  Left lane: South Loop", "▶  Right lane: Town" } },
	{ { "Q", "J2", 760, 52, 1 }, "North Loop", {} },
	{ { "T", "J2", 1000, -52, 1 }, "South Loop", {} },
	-- J3 (round 32): Ashfell exit on the west side of the South Ring
	{ { "T", "J3", -1060, -52, 1 }, "J3", { "▲  South Loop", "◀  Ashfell" } },
	{ { "T", "J3", 880, 52, -1 }, "J3", { "▲  Town Centre", "◀  Ashfell" } },
	{ { "Q", "J3", 330, -52, -1 }, "J3", { "◀  Left lane: South Loop", "▶  Right lane: Town" } },
	{ { "Q", "J3", 300, 52, 1 }, "Ashfell", {} },
	{ { "Q", "J3", 420, 52, 1 }, "Highway ends", { "Road narrows to 1 lane" } },
}

function HB.signs()
	if not ringD then prepRoads() end
	local folder = Roads.Signs
	for _, c in folder:GetChildren() do if c.Name:match("^Sign_HighwayExt") then c:Destroy() end end
	local n = 0
	for i, sdef in HB.SIGNS do
		local w = sdef[1]
		local j = HB.J[w[2]]
		local p, u
		local travel, base
		if w[1] == "P" then
			base, travel = w[2], w[3]
		else
			if w[1] == "T" then p, u = roadAt(j, w[3], 0) else p, u = northAt(j, w[3], 0) end
			travel = u * w[5]
			base = p + leftN(travel) * math.abs(w[4])
		end
		makeSign(folder, string.format("Sign_HighwayExt_%02d", i), V(base.X, 0, base.Z), travel, sdef[2], sdef[3])
		n += 1
	end
	-- (round 33: the old "Town" signs before the two town roundabouts are gone with the roundabouts)
	HB.clearSigns()
	return n
end

function HB.plan()
	prepRoads()
	local out = {}
	for _, jn in { "J1", "J2", "J3" } do
		for _, spec in HB.rampSpecs(jn) do
			local pts, hs, L = HB.rampGeometry(jn, spec)
			local top = 0 for _, h in hs do top = math.max(top, h) end
			table.insert(out, string.format("%s_%s: length %d, top %.0f", jn, spec.name, L, top))
		end
	end
	return table.concat(out, "\n")
end

-- HB.clearSigns(): a sign whose posts or board stand over a road (e.g. after ramps were added beside the
-- highway) is slid sideways, the shortest way, until nothing under it is road
function HB.clearSigns()
	local roadsF = workspace:FindFirstChild("Roads")
	local moved = {}
	for _, sign in Roads.Signs:GetChildren() do
		if sign:IsA("Model") and sign.Name:match("^Sign_HighwayExt") then
			local parts = {}
			for _, p in sign:GetDescendants() do if p:IsA("BasePart") then table.insert(parts, p) end end
			local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { Roads.Signs }
			local function onRoad(shift)
				for _, p in parts do
					local c, sz = p.CFrame, p.Size
					for _, fx in { -0.5, -0.25, 0, 0.25, 0.5 } do
						for _, fz in { -0.5, 0, 0.5 } do
							local q = c:PointToWorldSpace(V(sz.X * fx, 0, sz.Z * fz)) + shift
							local r = workspace:Raycast(V(q.X, 120, q.Z), V(0, -240, 0), rp)
							-- anything that is part of the roads (not the grass) counts, with 3 studs of margin around it
							if r and roadsF and r.Instance:IsDescendantOf(roadsF) then return true end
							for _, d in { V(3, 0, 0), V(-3, 0, 0), V(0, 0, 3), V(0, 0, -3) } do
								local r2 = workspace:Raycast(V(q.X, 120, q.Z) + d, V(0, -240, 0), rp)
								if r2 and roadsF and r2.Instance:IsDescendantOf(roadsF) then return true end
							end
						end
					end
				end
				return false
			end
			if onRoad(V(0, 0, 0)) then
				local board = sign:FindFirstChild("Board") or parts[1]
				local side = board.CFrame.RightVector; side = V(side.X, 0, side.Z).Unit
				local back = board.CFrame.LookVector; back = V(back.X, 0, back.Z).Unit
				local done
				for d = 4, 120, 4 do
					for _, dir in { side, -side, back, -back } do
						if not onRoad(dir * d) then done = dir * d break end
					end
					if done then break end
				end
				if done then sign:PivotTo(sign:GetPivot() + done); table.insert(moved, sign.Name .. string.format(" %.0f", done.Magnitude))
				else table.insert(moved, sign.Name .. " (no clear spot)") end
			end
		end
	end
	return moved
end

return HB
