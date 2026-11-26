-- MountainRoads: smooth mountain roads for the Ashfell and Southern ranges.
-- Each road: a centre line (control points, hairpin arcs), a height profile that follows the land but keeps
-- the climb gentle (max grade, flatter on hairpins), terrain cut/fill around it, and sloped asphalt "Seg_" pieces
-- that RoadGraphBuilder reads as normal two-way roads.
-- Use: MR = require(clone); MR.init(MT); MR.add(def); MR.prepare(); MR.regrade(); MR.buildDeck(name)
local MR = {}
local V = Vector3.new
local M = Enum.Material
local MT
MR.roads = {}
MR.order = {}

MR.C = {
	Asphalt = Color3.fromRGB(46, 46, 50), -- same as the terrain asphalt
	Patch = Color3.fromRGB(46, 46, 50),
	White = Color3.fromRGB(225, 225, 220),
	Wall = Color3.fromRGB(128, 124, 116),
	WallTop = Color3.fromRGB(110, 106, 98),
}

function MR.init(mt) MT = mt; MR.MT = mt end

-- points along a circular arc (centre cx,cz; radius r; from angle a0 to a1 in degrees; 0 = +x, 90 = +z)
function MR.arc(cx, cz, r, a0, a1, n)
	local pts = {}
	n = n or math.max(4, math.ceil(math.abs(a1 - a0) / 12))
	for i = 0, n do
		local a = math.rad(a0 + (a1 - a0) * i / n)
		pts[#pts + 1] = { cx + r * math.cos(a), cz + r * math.sin(a) }
	end
	return pts
end

-- def = { name, width, kind, pts = { {x,z} or {arc = {...}} ... }, maxGrade, startY, endY }
function MR.add(def)
	local flat = {}
	for _, p in ipairs(def.pts) do
		if p.arc then
			for _, q in ipairs(MR.arc(table.unpack(p.arc))) do flat[#flat + 1] = q end
		else
			flat[#flat + 1] = p
		end
	end
	def.ctrl = flat
	MR.roads[def.name] = def
	table.insert(MR.order, def.name)
	return def
end

local function catmull(p0, p1, p2, p3, t)
	local t2, t3 = t * t, t * t * t
	return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
end

-- sample the centre line every ~4 studs, then work out the height profile
function MR.prepare(def)
	local ctrl = {}
	for i, p in ipairs(def.ctrl) do ctrl[i] = V(p[1], 0, p[2]) end
	-- drop control points that are almost on top of each other
	local c2 = { ctrl[1] }
	for i = 2, #ctrl do if (ctrl[i] - c2[#c2]).Magnitude > 1 then c2[#c2 + 1] = ctrl[i] end end
	ctrl = c2
	-- straight lines between the control points every ~2 studs, then smoothed many times (ends fixed):
	-- corners become gentle curves, hairpin arcs stay round, and nothing overshoots into a kink
	local fine = {}
	for i = 1, #ctrl - 1 do
		local p1, p2 = ctrl[i], ctrl[i + 1]
		local n = math.max(1, math.ceil((p2 - p1).Magnitude / 2))
		for k = 0, n - 1 do fine[#fine + 1] = p1:Lerp(p2, k / n) end
	end
	fine[#fine + 1] = ctrl[#ctrl]
	for _ = 1, def.smooth or 220 do
		local nxt = { fine[1] }
		for i = 2, #fine - 1 do nxt[i] = (fine[i - 1] + fine[i] * 2 + fine[i + 1]) / 4 end
		nxt[#fine] = fine[#fine]
		fine = nxt
	end
	-- resample every ~4 studs along the smoothed line
	local pts = { fine[1] }
	local acc = 0
	for i = 2, #fine do
		acc += (fine[i] - fine[i - 1]).Magnitude
		if acc >= 4 then pts[#pts + 1] = fine[i]; acc = 0 end
	end
	if (pts[#pts] - fine[#fine]).Magnitude > 0.5 then pts[#pts + 1] = fine[#fine] else pts[#pts] = fine[#fine] end
	local S = {}
	local dist = 0
	for i, p in ipairs(pts) do
		p = V(p.X, 0, p.Z)
		if i > 1 then dist += (p - S[i - 1].pos).Magnitude end
		S[i] = { pos = p, dist = dist }
	end
	for i, s in ipairs(S) do
		local a, b = S[math.max(i - 1, 1)].pos, S[math.min(i + 1, #S)].pos
		s.tan = (b - a).Unit
	end
	-- road width at each sample (def.taper = { w0, len }: the width eases from w0 at each end up to def.width)
	for _, s in ipairs(S) do
		s.w = def.width
		if def.taper then
			local e = math.min(s.dist, dist - s.dist)
			local f = MT.ss and MT.ss(0, def.taper.len, e) or math.clamp(e / def.taper.len, 0, 1)
			s.w = def.taper.w0 + (def.width - def.taper.w0) * f
		end
	end
	-- curvature radius from heading change over ~16 studs
	for i, s in ipairs(S) do
		local a, b = S[math.max(i - 2, 1)], S[math.min(i + 2, #S)]
		local ang = math.acos(math.clamp(a.tan:Dot(b.tan), -1, 1))
		local len = math.max(b.dist - a.dist, 1)
		s.radius = ang > 1e-3 and len / ang or 1e6
	end
	-- height profile: natural ground, smoothed, then grade-limited both ways
	local n = #S
	local g0 = {}
	for i, s in ipairs(S) do g0[i] = MT.hAll(s.pos.X, s.pos.Z) end
	local e = {}
	local R = 10 -- +-40 studs
	for i = 1, n do
		local sum, cnt = 0, 0
		for k = math.max(1, i - R), math.min(n, i + R) do sum += g0[k]; cnt += 1 end
		e[i] = sum / cnt
	end
	if def.startY then e[1] = def.startY end
	if def.endY then e[n] = def.endY end
	local gmax = def.maxGrade or 0.12
	local function gAt(i)
		local r = S[i].radius
		if r < 70 then return math.min(gmax, 0.06) end
		if r < 140 then return math.min(gmax, 0.09) end
		return gmax
	end
	local pinY = {}
	if def.overHighway then
		for i, s in ipairs(S) do
			if MT.sampleDist(s.pos.X, s.pos.Z) < 50 then s.noGrade = true; s.overHighway = true end
		end
	end
	if def.pin then
		for i, s in ipairs(S) do
			local y, noGrade = def.pin(s)
			if y then pinY[i] = y; e[i] = y end
			if noGrade then s.noGrade = true end
		end
	end
	if def.lowRoad then
		-- low roads (Southern range, creator 2026-11-13): prefer cuttings and tunnels to bridges. The road sits at most
		-- maxFill above the smoothed land, except where it must meet a junction height or clear the highway.
		local FILL = def.maxFill or 8
		-- def.maxFillBase: the road keeps close to the ground (this much above at most) and only gets the full
		-- maxFill around hairpins, where the legs need it (round 25b: the peak roads rode 30 up all the way)
		local fillAt = table.create(n, FILL)
		if def.maxFillBase then
			for i = 1, n do fillAt[i] = def.maxFillBase end
			for i = 1, n do
				if S[i].radius < 60 then
					for j = math.max(1, i - 20), math.min(n, i + 20) do fillAt[j] = FILL end
				end
			end
		end
		local U = {}
		for i = 1, n do U[i] = e[i] + fillAt[i] end
		local C = table.create(n, -1e9)
		if def.startY then C[1] = def.startY end
		if def.endY then C[n] = def.endY end
		if def.overHighway then for i, s in ipairs(S) do if s.overHighway then C[i] = math.max(C[i], def.highwayClear or 24) end end end
		for _ = 1, 2 do
			for i = 2, n do C[i] = math.max(C[i], C[i - 1] - gAt(i) * (S[i].dist - S[i - 1].dist)) end
			for i = n - 1, 1, -1 do C[i] = math.max(C[i], C[i + 1] - gAt(i) * (S[i + 1].dist - S[i].dist)) end
		end
		for i = 1, n do U[i] = math.max(U[i], C[i]) end
		if def.startY then U[1] = def.startY end
		if def.endY then U[n] = def.endY end
		local y = table.clone(U)
		for _ = 1, 3 do
			for i = 2, n do y[i] = math.min(y[i], y[i - 1] + gAt(i) * (S[i].dist - S[i - 1].dist)) end
			for i = n - 1, 1, -1 do y[i] = math.min(y[i], y[i + 1] + gAt(i) * (S[i + 1].dist - S[i].dist)) end
		end
		-- gentle vertical curves (the ends stay exactly where they are)
		-- (averaged by distance, because the samples are not exactly evenly spaced)
		-- (done on an even 1-stud grid along the road, because the samples are not exactly evenly spaced)
		local RD = def.vSmooth or 24
		local ng = math.floor(dist) + 1
		local yg = table.create(ng + 1)
		local k = 1
		for j = 0, ng do
			local d = math.min(j, dist)
			while k < n - 1 and S[k + 1].dist < d do k += 1 end
			local a, b = S[k], S[k + 1]
			local t = (b.dist > a.dist) and math.clamp((d - a.dist) / (b.dist - a.dist), 0, 1) or 0
			yg[j + 1] = y[k] + (y[k + 1] - y[k]) * t
		end
		local m = #yg
		for _ = 1, 3 do
			local pre = table.create(m + 1, 0)
			for j = 1, m do pre[j + 1] = pre[j] + yg[j] end
			local nyg = table.create(m)
			for j = 1, m do
				local r = math.min(RD, j - 1, m - j)
				nyg[j] = (pre[j + r + 1] - pre[j - r]) / (2 * r + 1)
			end
			yg = nyg
		end
		for i = 1, n do
			local d = S[i].dist
			local j = math.clamp(math.floor(d), 0, m - 2)
			local t = math.clamp(d - j, 0, 1)
			y[i] = math.max(yg[j + 1] + (yg[j + 2] - yg[j + 1]) * t, C[i] - 3) -- highway clearance 24 - 3 is still over 20
		end
		if def.startY then y[1] = def.startY end
		if def.endY then y[n] = def.endY end
		e = y
	end
	for _ = 1, def.lowRoad and 0 or 3 do
		for i, y in pairs(pinY) do e[i] = y end
		for i = 2, n do
			local ds = S[i].dist - S[i - 1].dist
			local g = gAt(i) * ds
			e[i] = math.clamp(e[i], e[i - 1] - g, e[i - 1] + g)
		end
		if def.endY then e[n] = def.endY end
		for i = n - 1, 1, -1 do
			local ds = S[i + 1].dist - S[i].dist
			local g = gAt(i) * ds
			e[i] = math.clamp(e[i], e[i + 1] - g, e[i + 1] + g)
		end
		if def.startY then e[1] = def.startY end
	end
	for i, y in pairs(pinY) do e[i] = y end
	-- over the highway the road must be at least 20 up; raise it (never force it down) and keep the grade gentle around it
	if def.overHighway and not def.lowRoad then
		local g = gmax
		for _ = 1, 3 do
			for i, s in ipairs(S) do if s.overHighway then e[i] = math.max(e[i], 20) end end
			for i = 2, n do e[i] = math.max(e[i], e[i - 1] - g * (S[i].dist - S[i - 1].dist)) end
			for i = n - 1, 1, -1 do e[i] = math.max(e[i], e[i + 1] - g * (S[i + 1].dist - S[i].dist)) end
		end
	end
	-- at least 2.4 up, so there's always terrain asphalt under the road (the ground plates are at 0)
	for i = 1, n do S[i].y = pinY[i] or math.max(e[i], 3.0) end
	-- viaducts (def.viaducts): road more than 25 above the land for 40+ studs = bridge on piers
	if def.viaducts then
		local flag = {}
		local thr = def.lowRoad and (def.viaductRoad and 6 or 8) or 25
		for i, s in ipairs(S) do flag[i] = s.overHighway or (S[i].y - MT.hAll(s.pos.X, s.pos.Z) > thr) end
		local i = 1
		while i <= n do
			if flag[i] then
				local j = i
				while j < n and flag[j + 1] do j += 1 end
				local hw = false
				for k = i, j do if S[k].overHighway then hw = true end end
				local ok
				if def.viaductRoad then ok = S[j].dist - S[i].dist >= 30 or hw -- the viaduct roads: every high stretch
				elseif def.lowRoad then ok = hw -- low roads: only the highway crossings are bridges
				else ok = S[j].dist - S[i].dist >= 40 or S[i].overHighway end
				if ok then
					-- a little extra at each end so the bridge lands on the ground
					for k = math.max(1, i - 2), math.min(n, j + 2) do
						-- low roads: never a bridge right at a junction (the road meets the other road on the ground)
						if def.lowRoad and not S[k].overHighway and (S[k].dist < 24 or dist - S[k].dist < 24) then continue end
						S[k].bridge = true; S[k].noGrade = true
					end
				end
				i = j + 1
			else
				i += 1
			end
		end
	end
	-- tunnels: where the land is far above the road for a good stretch, go through the mountain instead of a deep cutting
	if def.tunnels ~= false then
		local TUN = def.tunnelCut or 38
		local flag = {}
		for i, s in ipairs(S) do flag[i] = (not s.noGrade) and (not s.bridge) and (MT.hAll(s.pos.X, s.pos.Z) - s.y > TUN) end
		-- join runs separated by short gaps
		local lastEnd
		for i = 1, n do
			if flag[i] then
				if lastEnd and i - lastEnd > 1 and S[i].dist - S[lastEnd].dist < 40 then
					for k = lastEnd, i do flag[k] = true end
				end
				lastEnd = i
			end
		end
		local i = 1
		while i <= n do
			if flag[i] then
				local j = i
				while j < n and flag[j + 1] do j += 1 end
				if S[j].dist - S[i].dist >= 60 then
					for k = i, j do S[k].tunnel = true end
				end
				i = j + 1
			else
				i += 1
			end
		end
	end
	def.S = S
	def.length = dist
	return S
end

-- spatial index of all road samples
function MR.index()
	local G = 32
	local idx = {}
	for _, name in ipairs(MR.order) do
		local def = MR.roads[name]
		if def.S then
			for i, s in ipairs(def.S) do
				if s.noGrade then continue end
				local key = math.floor(s.pos.X / G) * 100000 + math.floor(s.pos.Z / G)
				local b = idx[key]
				if not b then b = {}; idx[key] = b end
				b[#b + 1] = { def, i }
			end
		end
	end
	MR.idx = idx
	MR.idxG = G
end

local function nearestOnRoad(def, i, x, z)
	-- distance from (x,z) to the polyline around sample i, with interpolated height
	local S = def.S
	local best, by = 1e9, S[i].y
	for j = math.max(1, i - 1), math.min(#S - 1, i) do
		local a, b = S[j], S[j + 1]
		local vx, vz = b.pos.X - a.pos.X, b.pos.Z - a.pos.Z
		local wx, wz = x - a.pos.X, z - a.pos.Z
		local L = vx * vx + vz * vz
		local t = L > 0 and math.clamp((wx * vx + wz * vz) / L, 0, 1) or 0
		local dx, dz = wx - vx * t, wz - vz * t
		local d = math.sqrt(dx * dx + dz * dz)
		if d < best then best = d; by = a.y + (b.y - a.y) * t end
	end
	return best, by
end

MR.SEARCH = 320
-- for a column: list of {d, y, halfW} for each road nearby (nearest sample per road)
function MR.near(x, z)
	local G = MR.idxG
	local r = math.ceil(MR.SEARCH / G)
	local ix, iz = math.floor(x / G), math.floor(z / G)
	local bestPer = {}
	for a = ix - r, ix + r do
		for c = iz - r, iz + r do
			local b = MR.idx[a * 100000 + c]
			if b then
				for _, e in ipairs(b) do
					local def, i = e[1], e[2]
					local s = def.S[i]
					local dx, dz = x - s.pos.X, z - s.pos.Z
					local d2 = dx * dx + dz * dz
					local cur = bestPer[def]
					if not cur or d2 < cur[2] then bestPer[def] = { i, d2 } end
				end
			end
		end
	end
	local list = {}
	for def, v in pairs(bestPer) do
		local d, y = nearestOnRoad(def, v[1], x, z)
		if d < MR.SEARCH then list[#list + 1] = { d = d, y = y, hw = (def.S[v[1] ].w or def.width) / 2, def = def, tunnel = def.S[v[1] ].tunnel } end
	end
	table.sort(list, function(p, q) return p.d > q.d end) -- nearest last so it wins
	return list
end

MR.DECK = 2.0 -- the road surface IS the terrain (Asphalt): terrain draws its surface ~2 studs above the given height, so give road top - 2
MR.SHOULDER = 3
function MR.hGraded(x, z)
	local h = MT.hAll(x, z)
	if not MR.idx then return h end
	for _, r in ipairs(MR.near(x, z)) do
		if r.tunnel then continue end -- above a tunnel the mountain stays whole
		local core = r.hw + MR.SHOULDER
		local t = r.y - MR.DECK
		local dd = math.max(0, r.d - core)
		-- cut / fill slopes: gentle by default, steep rock cuts on the peak roads (def.cutSlope / def.fillSlope)
		local hc = math.clamp(h, t - dd * (r.def.fillSlope or 1.0), t + dd * (r.def.cutSlope or 0.85))
		-- fade back to the natural ground near the edge of the search area (no cliff edges)
		local f = MT.ss(MR.SEARCH - 90, MR.SEARCH, r.d)
		h = hc + (h - hc) * f
	end
	return h
end

-- verges next to the road are bare earth
function MR.matHook(x, z)
	if not MR.idx then return nil end
	local list = MR.near(x, z)
	local r = list[#list]
	if not r or r.tunnel then return nil end
	if r.d < r.hw + 0.5 then return r.def.surface or M.Asphalt end -- (village lanes: gravel)
	if r.d < r.hw + MR.SHOULDER + 1 then return M.Grass end -- grass right up to the road edge (clear edge)
	return nil
end

-- terrain chunks (256) touched by the roads
function MR.chunksForRoads(names)
	local set, list = {}, {}
	for _, name in ipairs(names or MR.order) do
		local def = MR.roads[name]
		for _, s in ipairs(def.S) do
			for dx = -MR.SEARCH, MR.SEARCH, 64 do
				for dz = -MR.SEARCH, MR.SEARCH, 64 do
					local cx = math.floor((s.pos.X + dx + 3456) / 256) * 256 - 3456
					local cz = math.floor((s.pos.Z + dz - 896) / 256) * 256 + 896
					local k = cx .. "," .. cz
					if not set[k] then set[k] = true; list[#list + 1] = { cx, cz } end
				end
			end
		end
	end
	return list
end

local function part(name, size, cf, color, mat, parent, mark)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = mat
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if mark then p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.CastShadow = false end
	p.Parent = parent
	return p
end

function MR.folder()
	local roads = workspace.Roads
	local f = roads:FindFirstChild("Mountains")
	if not f then f = Instance.new("Folder"); f.Name = "Mountains"; f.Parent = roads end
	return f
end

-- asphalt pieces + lines for one road
function MR.buildDeck(name)
	local def = MR.roads[name]
	local S = def.S
	local W = def.width
	local f = MR.folder()
	local old = f:FindFirstChild(name)
	if old then old:Destroy() end
	local m = Instance.new("Model"); m.Name = name
	m:SetAttribute("RoadKind", def.kind or "Mountain")
	-- choose piece ends: long on straights, short on bends
	local ends = { 1 }
	local i = 1
	while i < #S do
		local j = i + 1
		while j < #S do
			local len = S[j].dist - S[i].dist
			local turn = math.acos(math.clamp(S[i].tan:Dot(S[j].tan), -1, 1))
			local dy = math.abs(S[j].y - S[i].y)
			if len >= 20 or turn > math.rad(7) then break end
			j += 1
		end
		ends[#ends + 1] = j
		i = j
	end
	local P = {}
	for k, idx in ipairs(ends) do P[k] = V(S[idx].pos.X, S[idx].y, S[idx].pos.Z) end
	local function chordAngle(k) -- angle at point k between chords (k-1,k) and (k,k+1), flat
		if k <= 1 or k >= #P then return 0 end
		local u = V(P[k].X - P[k - 1].X, 0, P[k].Z - P[k - 1].Z)
		local v = V(P[k + 1].X - P[k].X, 0, P[k + 1].Z - P[k].Z)
		if u.Magnitude < 0.01 or v.Magnitude < 0.01 then return 0 end
		return math.acos(math.clamp(u.Unit:Dot(v.Unit), -1, 1))
	end
	local rng = Random.new(#name * 7919)
	for k = 1, #P - 1 do
		local A, B = P[k], P[k + 1]
		local len = (B - A).Magnitude
		if len > 0.05 then
			local W = S[ends[k]].w or def.width
			local exS = (W / 2) * math.tan(math.min(chordAngle(k), 1.2) / 2) + 0.2
			local exE = (W / 2) * math.tan(math.min(chordAngle(k + 1), 1.2) / 2) + 0.2
			local cfTop = CFrame.lookAt(A, B)
			-- river-bridge spans are real parts; viaducts get a terrain-asphalt deck (no joint lines), so their pieces are guides too
			local visible = S[ends[k]].noGrade and S[ends[k + 1] ].noGrade and not S[ends[k]].bridge and not S[ends[k + 1] ].bridge
			-- viaduct roads (def.partDeck): a proper road deck on the bridge. Every other piece sits 0.04 higher, so the
			-- overlapping ends never flicker against each other (that flicker was the "lines" across the old bridge decks)
			local deckPart = def.partDeck and S[ends[k]].bridge and S[ends[k + 1] ].bridge
			if deckPart then visible = true end
			local th = deckPart and 2 or 1
			-- straight joints butt exactly (no overlap, no step); only pieces meeting at a bend overlap, one a hair higher
			local bendS, bendE = chordAngle(k) > math.rad(0.5), chordAngle(k + 1) > math.rad(0.5)
			if deckPart then
				if not bendS then exS = 0 end
				if not bendE then exE = 0 end
			end
			local lift = (deckPart and k % 2 == 0 and (bendS or bendE)) and 0.02 or 0
			local seg = part("Seg_" .. k, V(W, th, len + exS + exE), cfTop * CFrame.new(0, -th / 2 + lift, -len / 2 - (exE - exS) / 2), MR.C.Asphalt, M.Asphalt, m)
			seg:SetAttribute("RoadSurface", true)
			if not visible then
				-- the road surface is terrain asphalt; this piece only tells the AI lane map where the road is
				seg.Transparency = 1; seg.CanCollide = false; seg.CanQuery = false; seg.CanTouch = false; seg.CastShadow = false
				seg:SetAttribute("Guide", true)
			end
			if k == 1 then m.PrimaryPart = seg end
			local mid = cfTop * CFrame.new(0, 0, -len / 2)
			-- no lane lines on mountain roads (creator, 2026-11-12); set def.lines = true to add them
			if def.lines and len > 6 then
				part("Dash_" .. k, V(0.45, 0.05, math.min(len * 0.45, 7)), mid * CFrame.new(0, 0.03, 0), MR.C.White, M.SmoothPlastic, m, true)
			end
			for _, sgn in ipairs(def.lines and { -1, 1 } or {}) do
				part("Edge_" .. k .. (sgn < 0 and "L" or "R"), V(0.35, 0.05, len + 0.3), mid * CFrame.new(sgn * (W / 2 - 1.2), 0.03, 0), MR.C.White, M.SmoothPlastic, m, true)
			end
			-- an old repair patch here and there
			if visible and rng:NextNumber() < 0.12 and len > 10 then
				local pw = rng:NextNumber(3, W / 2 - 2)
				part("Patch_" .. k, V(pw, 0.04, rng:NextNumber(4, math.min(10, len - 2))), mid * CFrame.new(rng:NextNumber(-W / 4, W / 4), 0.02, 0), MR.C.Patch, M.Asphalt, m, true)
			end
		end
	end
	m.Parent = f
	def.model = m
	return m, #P - 1
end

-- tunnels: cut the hole through the terrain, asphalt floor, concrete portals, ceiling lights
MR.TUNNEL_H = 17
function MR.carveTunnels(name)
	local def = MR.roads[name]
	local S, W = def.S, def.width
	local T = workspace.Terrain
	local m = def.model
	local old = m:FindFirstChild("Tunnels")
	if old then old:Destroy() end
	local tf = Instance.new("Model"); tf.Name = "Tunnels"; tf.Parent = m
	local runs = {}
	local i = 1
	while i <= #S do
		if S[i].tunnel then
			local j = i
			while j < #S and S[j + 1].tunnel do j += 1 end
			runs[#runs + 1] = { i, j }
			i = j + 1
		else
			i += 1
		end
	end
	local concrete = Color3.fromRGB(170, 166, 158)
	for r, run in ipairs(runs) do
		-- carve a little past each end so the opening is clean
		local a, b = math.max(1, run[1] - 3), math.min(#S, run[2] + 3)
		for k = a, b do
			local s = S[k]
			local p = V(s.pos.X, s.y, s.pos.Z)
			local cf = CFrame.lookAt(p, p + s.tan)
			-- terrain surfaces draw ~2 studs above the block edge: floor block top at road - 2, air from road - 2
			T:FillBlock(cf * CFrame.new(0, (MR.TUNNEL_H - 2) / 2, 0), V(W + 6, MR.TUNNEL_H + 2, 7), M.Air)
			T:FillBlock(cf * CFrame.new(0, -5, 0), V(W + 6, 6, 7), M.Asphalt)
			if k % 2 == 0 then task.wait() end
		end
		-- portals where the mountain really starts above the road (near the ends the cutting is open to the sky)
		local rpp = RaycastParams.new()
		rpp.FilterType = Enum.RaycastFilterType.Include
		rpp.FilterDescendantsInstances = { T }
		local function covered(k)
			local q = S[k]
			local hit = workspace:Raycast(V(q.pos.X, q.y + 400, q.pos.Z), V(0, -500, 0), rpp)
			return hit and hit.Position.Y > q.y + MR.TUNNEL_H + 5
		end
		local k1, k2 = run[1], run[2]
		while k1 < run[2] and not covered(k1) do k1 += 1 end
		while k2 > k1 and not covered(k2) do k2 -= 1 end
		for _, k in ipairs({ k1, k2 }) do
			local s = S[k]
			local p = V(s.pos.X, s.y, s.pos.Z)
			local cf = CFrame.lookAt(p, p + s.tan)
			local pm = Instance.new("Model"); pm.Name = "Portal"; pm.Parent = tf
			for _, sg in ipairs({ -1, 1 }) do
				part("Pillar", V(3, MR.TUNNEL_H + 2, 4), cf * CFrame.new(sg * (W / 2 + 4.5), (MR.TUNNEL_H + 2) / 2 - 1, 0), concrete, M.Concrete, pm)
			end
			part("Lintel", V(W + 12, 5, 4), cf * CFrame.new(0, MR.TUNNEL_H + 1.5, 0), concrete, M.Concrete, pm)
			part("Facade", V(W + 20, 10, 2), cf * CFrame.new(0, MR.TUNNEL_H + 8, 0), Color3.fromRGB(150, 146, 138), M.Concrete, pm)
		end
		-- ceiling lights every ~44 studs
		local lastD = -1e9
		for k = k1, k2 do -- lights only under real rock (between the portals)
			local s = S[k]
			if s.dist - lastD >= 44 then
				lastD = s.dist
				local p = V(s.pos.X, s.y, s.pos.Z)
				local cf = CFrame.lookAt(p, p + s.tan)
				local lamp = part("Lamp", V(4, 0.4, 1.2), cf * CFrame.new(0, MR.TUNNEL_H - 3.2, 0), Color3.fromRGB(255, 220, 160), M.Neon, tf, true)
				local pl = Instance.new("PointLight"); pl.Range = 30; pl.Brightness = 1.4; pl.Color = Color3.fromRGB(255, 214, 160); pl.Shadows = false; pl.Parent = lamp
			end
		end
	end
	return #runs
end

-- low stone walls on the side where the ground drops away
function MR.buildWalls(name)
	local def = MR.roads[name]
	local S, W = def.S, def.width
	local m = def.model
	local wf = m:FindFirstChild("Walls")
	if wf then wf:Destroy() end
	if def.noWalls then return 0 end -- (village lanes)
	wf = Instance.new("Model"); wf.Name = "Walls"; wf.Parent = m
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = def.wallRayInclude or { workspace.Terrain }
	local runs = { [-1] = nil, [1] = nil }
	local count = 0
	local function flush(sgn, a, b)
		if not a or b - a < 2 then return end
		-- wall from sample a to b on side sgn, in pieces of ~12 studs
		local k = a
		while k < b do
			local j = math.min(b, k + 3)
			local s1, s2 = S[k], S[j]
			local n1 = s1.tan:Cross(Vector3.yAxis) * -1
			local n2 = s2.tan:Cross(Vector3.yAxis) * -1
			local p1 = V(s1.pos.X, s1.y, s1.pos.Z) + n1 * (sgn * ((s1.w or W) / 2 + 1.2))
			local p2 = V(s2.pos.X, s2.y, s2.pos.Z) + n2 * (sgn * ((s2.w or W) / 2 + 1.2))
			local len = (p2 - p1).Magnitude
			if len > 0.5 then
				local cf = CFrame.lookAt(p1, p2) * CFrame.new(0, 1.0, -len / 2)
				part("Wall", V(1.6, 6, len + 1.4), cf * CFrame.new(0, -1.7, 0), MR.C.Wall, M.Slate, wf) -- reaches 3.7 into the ground so it never floats on a rounded edge
				part("WallTop", V(1.9, 0.4, len + 1.4), cf * CFrame.new(0, 1.5, 0), MR.C.WallTop, M.Cobblestone, wf, false)
				count += 1
			end
			k = j
		end
	end
	local function otherRoadNear(p)
		if not MR.idx then return false end
		for _, r in ipairs(MR.near(p.X, p.Z)) do
			if r.def ~= def and r.d < r.hw + 14 then return true end
		end
		return false
	end
	for i, s in ipairs(S) do
		for _, sgn in ipairs({ -1, 1 }) do
			local nrm = s.tan:Cross(Vector3.yAxis) * -1
			local sw = s.w or W
			local wallAt = s.pos + nrm * (sgn * (sw / 2 + 1.2))
			-- (viaduct roads: the bridge builds its own stone parapets)
			if otherRoadNear(wallAt) or s.tunnel or (def.partDeck and s.bridge) then
				if runs[sgn] then flush(sgn, runs[sgn], i); runs[sgn] = nil end
				continue
			end
			local q = V(s.pos.X, s.y + 20, s.pos.Z) + nrm * (sgn * (sw / 2 + 9))
			local r = workspace:Raycast(q, V(0, -200, 0), rp)
			local drop = (not r) or (r.Position.Y < s.y - 4)
			if drop then
				if not runs[sgn] then runs[sgn] = i end
			else
				if runs[sgn] then flush(sgn, runs[sgn], i); runs[sgn] = nil end
			end
		end
	end
	for _, sgn in ipairs({ -1, 1 }) do if runs[sgn] then flush(sgn, runs[sgn], #S) end end
	return count
end

-- keep tunnels away from road ends and junction points (list of {x, z}); drop tunnel bits shorter than 60
function MR.tidyTunnels(points, gap)
	gap = gap or 50
	for _, name in ipairs(MR.order) do
		local S = MR.roads[name].S
		local endsAt = { V(S[1].pos.X, 0, S[1].pos.Z), V(S[#S].pos.X, 0, S[#S].pos.Z) }
		for _, p in ipairs(points or {}) do endsAt[#endsAt + 1] = V(p[1], 0, p[2]) end
		for _, s in ipairs(S) do
			if s.tunnel then
				for _, e in ipairs(endsAt) do
					if (s.pos - e).Magnitude < gap then s.tunnel = nil; break end
				end
			end
		end
		local i = 1
		while i <= #S do
			if S[i].tunnel then
				local j = i
				while j < #S and S[j + 1].tunnel do j += 1 end
				if S[j].dist - S[i].dist < 60 then for k = i, j do S[k].tunnel = nil end end
				i = j + 1
			else
				i += 1
			end
		end
	end
end

-- final pass for a road: asphalt floor exactly at the road height and nothing solid above it (open roads up to 10, tunnels already carved)
function MR.pressRoad(name)
	local def = MR.roads[name]
	local S, W = def.S, def.width
	local T = workspace.Terrain
	local function onOtherRoad(q)
		for _, r in ipairs(MR.near(q.X, q.Z)) do
			if r.def ~= def and r.d < r.hw + 1 then return true end
		end
		return false
	end
	for k, s in ipairs(S) do
		-- through roads (the loops) are always pressed; a joining road stops at the edge of the road it joins
		if s.bridge or (not s.noGrade and (def.through or name:match("Loop") or not onOtherRoad(s.pos))) then
			local W = s.w or W
			local p = V(s.pos.X, s.y, s.pos.Z)
			local cf = CFrame.lookAt(p, p + s.tan)
			local h = s.tunnel and MR.TUNNEL_H or 10
			local w = s.tunnel and (W + 6) or (W - 1)
			T:FillBlock(cf * CFrame.new(0, (h - 2) / 2, 0), V(w, h + 2, 6), M.Air)
			-- on a bridge the deck slab reaches under the parapets, so its rounded terrain edges stay hidden
			if not (def.partDeck and s.bridge) then -- viaduct roads have a real deck on the bridge
				T:FillBlock(cf * CFrame.new(0, -5, 0), V(s.bridge and (W + 4) or W, 6, 6), def.surface or M.Asphalt)
			end
			if k % 25 == 0 then task.wait() end
		end
	end
end

-- piers under viaducts (every ~48 studs, never on the highway itself)
function MR.buildPiers(name)
	local def = MR.roads[name]
	local S, W = def.S, def.width
	local m = def.model
	local old = m:FindFirstChild("Piers")
	if old then old:Destroy() end
	local pf = Instance.new("Model"); pf.Name = "Piers"; pf.Parent = m
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain, workspace.Baseplate }
	local concrete = Color3.fromRGB(160, 156, 148)
	local lastD = -1e9
	local n = 0
	for k, s in ipairs(S) do
		if s.bridge then
			local p = V(s.pos.X, s.y, s.pos.Z)
			local cf = CFrame.lookAt(p, p + s.tan)
			-- underside beam along the whole bridge
			if k < #S and S[k + 1].bridge then
				local q = V(S[k + 1].pos.X, S[k + 1].y, S[k + 1].pos.Z)
				local len = (q - p).Magnitude
				if len > 0.1 then
					part("Beam", V(W - 2, 2.5, len + 0.6), CFrame.lookAt(p, q) * CFrame.new(0, -2.2, -len / 2), concrete, M.Concrete, pf)
				end
			end
			if s.dist - lastD >= 48 and MT.sampleDist(s.pos.X, s.pos.Z) > 60 then
				local hit = workspace:Raycast(p + V(0, -3.5, 0), V(0, -600, 0), rp)
				if hit and s.y - hit.Position.Y > 4 then
					lastD = s.dist
					local top, bot = s.y - 3.4, hit.Position.Y - 3
					part("Pier", V(W * 0.45, top - bot, 5), cf * CFrame.new(0, (top + bot) / 2 - s.y, 0), concrete, M.Concrete, pf)
					n += 1
				end
			end
		end
	end
	return n
end

-- the highway viaducts (creator 2026-11-13): terrain-asphalt deck on a stone girder, stone piers with arches between them,
-- pilasters and lamp posts on the parapets, and a red steel arch over the highway itself
function MR.buildBridge(name)
	local def = MR.roads[name]
	local S, W = def.S, def.width
	local m = def.model
	for _, nm in ipairs({ "Piers", "Bridge" }) do local o = m:FindFirstChild(nm); if o then o:Destroy() end end
	local bf = Instance.new("Model"); bf.Name = "Bridge"; bf.Parent = m
	local STONE = Color3.fromRGB(150, 142, 128)
	local LIGHT = Color3.fromRGB(190, 183, 170)
	local GIRDER = Color3.fromRGB(164, 158, 146)
	local STEEL = Color3.fromRGB(128, 38, 34)
	local IRON = Color3.fromRGB(34, 34, 38)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain, workspace.Baseplate, workspace.Roads }
	local function P(k, up) local s = S[k]; return V(s.pos.X, s.y + (up or 0), s.pos.Z) end
	local function side(k) return S[k].tan:Cross(Vector3.yAxis) * -1 end
	local archW = math.floor(W * 0.55)
	-- runs of bridge samples
	local runs, i = {}, 1
	while i <= #S do
		if S[i].bridge then
			local j = i
			while j < #S and S[j + 1].bridge do j += 1 end
			runs[#runs + 1] = { i, j }
			i = j + 1
		else i += 1 end
	end
	local nParts = 0
	local function add(...) nParts += 1; return part(...) end
	for _, run in ipairs(runs) do
		local a, b = run[1], run[2]
		-- girder under the whole deck (hides the underside of the terrain deck)
		for k = a, b - 1 do
			local p, q = P(k), P(k + 1)
			local len = (q - p).Magnitude
			if len > 0.1 then
				add("Girder", V(W + 3, 9, len + 1), CFrame.lookAt(p, q) * CFrame.new(0, -7.5, -len / 2), GIRDER, M.Concrete, bf)
			end
			if k % 40 == 0 then task.wait() end
		end
		-- the highway span: samples near the highway (no piers there)
		local h1, h2
		for k = a, b do
			if MT.sampleDist(S[k].pos.X, S[k].pos.Z) < 70 then h1 = h1 or k; h2 = k end
		end
		-- pier positions: the two big piers either side of the highway, the rest ~48 apart
		local piers = {}
		local function spread(k1, k2)
			local L = S[k2].dist - S[k1].dist
			local nsp = math.max(1, math.floor(L / 48 + 0.5))
			local k = k1
			for sp = 1, nsp - 1 do
				local want = S[k1].dist + L * sp / nsp
				while k < k2 and S[k].dist < want do k += 1 end
				piers[#piers + 1] = { k = k }
			end
		end
		if h1 then
			h1 = math.max(a + 1, h1 - 1); h2 = math.min(b - 1, h2 + 1)
			spread(a, h1); piers[#piers + 1] = { k = h1, big = true }
			piers[#piers + 1] = { k = h2, big = true }; spread(h2, b)
		else
			spread(a, b)
		end
		table.sort(piers, function(p, q) return p.k < q.k end)
		-- ground under each pier
		for _, pr in ipairs(piers) do
			local hit = workspace:Raycast(P(pr.k, -12.5), V(0, -700, 0), rp)
			if hit and not hit.Instance:IsDescendantOf(workspace.Roads) then pr.ground = hit.Position.Y end
		end
		for _, pr in ipairs(piers) do
			local k = pr.k
			local s = S[k]
			local cf = CFrame.lookAt(P(k), P(k) + V(s.tan.X, 0, s.tan.Z))
			local top = s.y - 12
			if pr.ground and top - pr.ground > 3 then
				local bot = pr.ground - 4
				local across = pr.big and (archW + 4) or (archW + 1)
				local along = pr.big and 10 or 7
				add("Pier", V(across, top - bot, along), cf * CFrame.new(0, (top + bot) / 2 - s.y, 0), STONE, M.Slate, bf)
				add("Plinth", V(across + 4, 8, along + 4), cf * CFrame.new(0, pr.ground + 1 - s.y, 0), LIGHT, M.Concrete, bf)
				-- a light stone band every 28 studs up a tall pier
				for yb = pr.ground + 28, top - 10, 28 do
					add("Band", V(across + 1.2, 1.4, along + 1.2), cf * CFrame.new(0, yb - s.y, 0), LIGHT, M.Concrete, bf)
				end
			end
			-- cap under the girder
			add("PierCap", V(pr.big and (W + 12) or (W + 4), 3, pr.big and 12 or 9), cf * CFrame.new(0, -13.5, 0), LIGHT, M.Concrete, bf)
			-- pilasters on the parapets above each pier
			for _, sg in ipairs({ -1, 1 }) do
				add("Pilaster", V(2.6, 9, 3), cf * CFrame.new(sg * (W / 2 + 1.2), 0.8, 0), LIGHT, M.Concrete, bf)
				add("PilasterCap", V(3.2, 0.8, 3.6), cf * CFrame.new(sg * (W / 2 + 1.2), 5.7, 0), STONE, M.Slate, bf)
			end
		end
		task.wait()
		-- arches between piers (and from the bridge ends to the first pier), not over the highway
		local stops = { { k = a, ground = nil } }
		for _, pr in ipairs(piers) do stops[#stops + 1] = pr end
		stops[#stops + 1] = { k = b }
		for si = 1, #stops - 1 do
			local k1, k2 = stops[si].k, stops[si + 1].k
			if stops[si].big and stops[si + 1].big then continue end -- the highway span gets the steel arch instead
			local L = S[k2].dist - S[k1].dist
			if L < 16 then continue end
			-- clearance in the middle of the span
			local km = math.floor((k1 + k2) / 2)
			local hit = workspace:Raycast(P(km, -12), V(0, -700, 0), rp)
			local clear = hit and (S[km].y - 12 - hit.Position.Y) or 0
			if clear < 14 or (hit and hit.Instance:IsDescendantOf(workspace.Roads)) then continue end
			local rise = math.min(L * 0.38, clear - 6, 22)
			local pts = {}
			for k = k1, k2 do
				local t = (S[k].dist - S[k1].dist) / L
				local u = 2 * t - 1
				local off = rise * (1 - math.sqrt(math.max(0, 1 - u * u)))
				pts[#pts + 1] = { k = k, y = S[k].y - 12 - off }
			end
			for idx = 1, #pts - 1 do
				local A, B = pts[idx], pts[idx + 1]
				local pa = V(S[A.k].pos.X, A.y, S[A.k].pos.Z)
				local pb = V(S[B.k].pos.X, B.y, S[B.k].pos.Z)
				local len = (pb - pa).Magnitude
				if len > 0.1 then
					-- the arch ring
					add("Arch", V(archW + 0.6, 2.6, len + 0.8), CFrame.lookAt(pa, pb) * CFrame.new(0, 0, -len / 2), LIGHT, M.Concrete, bf)
					-- the stone wall above the arch, up to the girder
					local mid = (pa + pb) / 2
					local gtop = (S[A.k].y + S[B.k].y) / 2 - 11.5
					local hgt = gtop - mid.Y
					if hgt > 0.6 then
						local flatA, flatB = V(pa.X, 0, pa.Z), V(pb.X, 0, pb.Z)
						local fl = (flatB - flatA).Magnitude
						if fl > 0.1 then
							local cfw = CFrame.lookAt(flatA, flatB) * CFrame.new(0, mid.Y + hgt / 2, -fl / 2)
							add("Spandrel", V(archW, hgt + 0.6, fl + 0.3), cfw, STONE, M.Slate, bf)
						end
					end
				end
			end
			task.wait()
		end
		-- the steel arch over the highway span
		if h1 and h2 > h1 then
			local L = S[h2].dist - S[h1].dist
			local H = math.clamp(L * 0.22, 18, 34)
			local OFF = W / 2 + 3.4
			local function ribPt(k, sg)
				local t = (S[k].dist - S[h1].dist) / L
				return P(k, H * math.sin(math.pi * t)) + side(k) * (sg * OFF), t
			end
			local lastHanger, lastBrace = -1e9, -1e9
			for k = h1, h2 do
				for _, sg in ipairs({ -1, 1 }) do
					local p = ribPt(k, sg)
					if k < h2 then
						local q = ribPt(k + 1, sg)
						local len = (q - p).Magnitude
						add("ArchRib", V(2.4, 3, len + 0.7), CFrame.lookAt(p, q) * CFrame.new(0, 0, -len / 2), STEEL, M.Metal, bf)
					end
				end
				local d = S[k].dist
				local _, t = ribPt(k, 1)
				local ht = H * math.sin(math.pi * t)
				if d - lastHanger >= 8 and ht > 3 then
					lastHanger = d
					for _, sg in ipairs({ -1, 1 }) do
						local base = P(k, 2.3) + side(k) * (sg * OFF)
						local hh = ht - 3.8
						if hh > 0.5 then add("Hanger", V(0.5, hh, 0.5), CFrame.new(base + V(0, hh / 2, 0)), STEEL, M.Metal, bf, true) end
					end
				end
				if d - lastBrace >= 16 and ht > 22 then
					lastBrace = d
					local pl, pr2 = ribPt(k, -1), ribPt(k, 1)
					local len = (pr2 - pl).Magnitude
					add("Brace", V(1.4, 1.4, len), CFrame.lookAt(pl, pr2) * CFrame.new(0, 0, -len / 2), STEEL, M.Metal, bf, true)
				end
			end
			-- feet of the arch on the big pier caps
			for _, k in ipairs({ h1, h2 }) do
				for _, sg in ipairs({ -1, 1 }) do
					local p = P(k) + side(k) * (sg * OFF)
					add("ArchFoot", V(4, 15, 5), CFrame.lookAt(p, p + V(S[k].tan.X, 0, S[k].tan.Z)) * CFrame.new(0, -5.5, 0), LIGHT, M.Concrete, bf)
				end
			end
		end
		-- lamp posts on the parapets, every ~40 studs, sides taking turns
		local lastLamp, sgn = -1e9, 1
		for k = a + 3, b - 3 do
			local s = S[k]
			if s.dist - lastLamp >= 40 then
				lastLamp = s.dist
				sgn = -sgn
				local cf = CFrame.lookAt(P(k), P(k) + V(s.tan.X, 0, s.tan.Z)) * CFrame.new(sgn * (W / 2 + 1.2), 0, 0)
				local lm = Instance.new("Model"); lm.Name = "Lamp"
				part("Post", V(0.7, 11, 0.7), cf * CFrame.new(0, 7.8, 0), IRON, M.Metal, lm)
				part("Arm", V(3.2, 0.4, 0.4), cf * CFrame.new(-sgn * 1.5, 13.2, 0), IRON, M.Metal, lm, true)
				local head = part("Head", V(1.6, 0.9, 1.2), cf * CFrame.new(-sgn * 3, 12.8, 0), IRON, M.Metal, lm, true)
				local glow = part("Glow", V(1.2, 0.3, 0.9), cf * CFrame.new(-sgn * 3, 12.25, 0), Color3.fromRGB(255, 214, 150), M.Neon, lm, true)
				local pl = Instance.new("PointLight"); pl.Range = 26; pl.Brightness = 1.2; pl.Color = Color3.fromRGB(255, 210, 150); pl.Shadows = false; pl.Parent = glow
				lm.Parent = bf
				nParts += 4
			end
		end
	end
	return nParts, #runs
end

-- Old stone viaduct (creator 2026-11-13, for the two highway crossings): a solid stone body as wide as the road,
-- round arches between stone piers, one wide arch over the highway, stone parapets with a light coping,
-- a cornice along each face, pilasters over the piers and old iron lamps. The deck is real road pieces (buildDeck).
function MR.buildStoneViaduct(name)
	local def = MR.roads[name]
	local S = def.S
	local m = def.model
	for _, nm in ipairs({ "Piers", "Bridge", "Viaduct" }) do local o = m:FindFirstChild(nm); if o then o:Destroy() end end
	local vf = Instance.new("Model"); vf.Name = "Viaduct"; vf.Parent = m
	local STONE = Color3.fromRGB(134, 126, 114)
	local DRESS = Color3.fromRGB(198, 190, 172)
	local IRON = Color3.fromRGB(30, 30, 34)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain, workspace.Baseplate, workspace.Roads.Highway }
	local n = 0
	local function add(nm, size, cf, col, mat, mark) n += 1; return part(nm, size, cf, col, mat, vf, mark) end
	local function Wk(k) return S[k].w or def.width end
	local function nrm(t) return t:Cross(Vector3.yAxis) * -1 end
	-- position / height / direction at a distance along the road
	local function at(d)
		local lo, hi = 1, #S
		while hi - lo > 1 do local mid = (lo + hi) // 2; if S[mid].dist <= d then lo = mid else hi = mid end end
		local a, b = S[lo], S[hi]
		local t = b.dist > a.dist and math.clamp((d - a.dist) / (b.dist - a.dist), 0, 1) or 0
		local pos = a.pos:Lerp(b.pos, t)
		local tan = (a.tan:Lerp(b.tan, t)).Unit
		return V(pos.X, a.y + (b.y - a.y) * t, pos.Z), tan, (a.w or def.width) + ((b.w or def.width) - (a.w or def.width)) * t
	end
	local function flatCF(p, tan) local q = V(p.X, 0, p.Z); return CFrame.lookAt(q, q + V(tan.X, 0, tan.Z)) end
	local function groundAt(p)
		local hit = workspace:Raycast(V(p.X, p.Y - 3, p.Z), V(0, -900, 0), rp)
		return hit and hit.Position.Y or -4
	end
	local runs, i = {}, 1
	while i <= #S do
		if S[i].bridge then
			local j = i
			while j < #S and S[j + 1].bridge do j += 1 end
			runs[#runs + 1] = { i, j }
			i = j + 1
		else i += 1 end
	end
	for _, run in ipairs(runs) do
		local a, b = run[1], run[2]
		-- 1) parapets, coping and cornice
		for k = a, b - 1 do
			local s1, s2 = S[k], S[k + 1]
			for _, sg in ipairs({ -1, 1 }) do
				local p1 = V(s1.pos.X, s1.y, s1.pos.Z) + nrm(s1.tan) * (sg * (Wk(k) / 2 + 1))
				local p2 = V(s2.pos.X, s2.y, s2.pos.Z) + nrm(s2.tan) * (sg * (Wk(k + 1) / 2 + 1))
				local len = (p2 - p1).Magnitude
				if len > 0.05 then
					local cf = CFrame.lookAt(p1, p2) * CFrame.new(0, 0, -len / 2)
					add("Parapet", V(2, 5.5, len + 0.6), cf * CFrame.new(0, 0.75, 0), STONE, M.Slate)
					add("Coping", V(2.8, 0.7, len + 0.6), cf * CFrame.new(0, 3.85, 0), DRESS, M.Limestone)
					add("Cornice", V(1.4, 1.2, len + 0.6), cf * CFrame.new(-sg * 1.5, -2.8, 0), DRESS, M.Limestone)
				end
			end
			if k % 30 == 0 then task.wait() end
		end
		-- 2) piers: one wide span over the highway, the rest about 40 apart
		local d0, d1 = S[a].dist, S[b].dist
		local hs, he
		for k = a, b do
			if MT.sampleDist(S[k].pos.X, S[k].pos.Z) < 18 then hs = hs or S[k].dist; he = S[k].dist end
		end
		local stops = { { d = d0, half = 0 } }
		local function spread(da, db)
			local L = db - da
			local ns = math.max(1, math.floor(L / 40 + 0.5))
			for sp = 1, ns - 1 do stops[#stops + 1] = { d = da + L * sp / ns, half = 3.5 } end
		end
		if hs then
			local ba, bb = math.max(d0 + 12, hs - 8), math.min(d1 - 12, he + 8)
			spread(d0, ba); stops[#stops + 1] = { d = ba, half = 5.5, big = true }
			stops[#stops + 1] = { d = bb, half = 5.5, big = true }; spread(bb, d1)
		else
			spread(d0, d1)
		end
		stops[#stops + 1] = { d = d1, half = 0 }
		local lampNo = 0
		for si = 2, #stops - 1 do
			local st = stops[si]
			local p, tan, w = at(st.d)
			local cf = flatCF(p, tan)
			local g = groundAt(p)
			local top = p.Y - 2
			local along = st.half * 2
			if top - g > 2 then
				local bot = g - 4
				add("Pier", V(w + 4, top - bot, along), cf * CFrame.new(0, (top + bot) / 2, 0), STONE, M.Slate)
				add("Plinth", V(w + 7, 6, along + 3), cf * CFrame.new(0, g + 1, 0), STONE, M.Slate)
				for yb = g + 26, top - 14, 26 do
					add("Band", V(w + 4.8, 1, along + 0.8), cf * CFrame.new(0, yb, 0), DRESS, M.Limestone)
				end
			end
			-- pilasters on both faces, up to the coping
			for _, sg in ipairs({ -1, 1 }) do
				local x = -sg * (w / 2 + 2.4)
				local pb = math.max(g, p.Y - 16)
				add("Pilaster", V(1.2, p.Y + 4.2 - pb, st.big and 9 or 6), cf * CFrame.new(x, (p.Y + 4.2 + pb) / 2, 0), DRESS, M.Limestone)
			end
			-- an old iron lamp above every other pier, sides taking turns
			lampNo += 1
			if lampNo % 2 == 1 or st.big then
				local sg = (lampNo % 4 == 1) and 1 or -1
				local base = cf * CFrame.new(-sg * (w / 2 + 1), p.Y + 4.2, 0)
				local lm = Instance.new("Model"); lm.Name = "Lamp"; lm.Parent = vf
				part("Base", V(1.4, 1.2, 1.4), base * CFrame.new(0, 0.6, 0), IRON, M.Metal, lm)
				part("Post", V(0.5, 8, 0.5), base * CFrame.new(0, 5, 0), IRON, M.Metal, lm)
				part("Lantern", V(1.6, 2, 1.6), base * CFrame.new(0, 10, 0), IRON, M.Metal, lm, true)
				local glow = part("Glow", V(1.2, 1.4, 1.2), base * CFrame.new(0, 10, 0), Color3.fromRGB(255, 205, 140), M.Neon, lm, true)
				part("Cap", V(2, 0.4, 2), base * CFrame.new(0, 11.2, 0), IRON, M.Metal, lm, true)
				local pl = Instance.new("PointLight"); pl.Range = 28; pl.Brightness = 1.3; pl.Color = Color3.fromRGB(255, 205, 140); pl.Shadows = false; pl.Parent = glow
				n += 5
			end
		end
		task.wait()
		-- 3) arches (or a solid stone wall where it's too low for one) between the stops
		for si = 1, #stops - 1 do
			local A, B = stops[si], stops[si + 1]
			local da, db = A.d + A.half, B.d - B.half
			local c = db - da
			if c >= 4 then
				local nsl = math.max(2, math.ceil(c / 3))
				-- clearance under this span
				local clear = 1e9
				for q = 0, nsl do
					local p = at(da + c * q / nsl)
					clear = math.min(clear, (p.Y - 6) - groundAt(p))
				end
				local f
				if A.big and B.big then
					f = math.min(c / 2, clear - 24) -- room for traffic on the highway under the arch
				else
					f = math.min(c / 2, clear - 6)
				end
				local arch = f >= 4
				local R = arch and (c * c / 4 + f * f) / (2 * f) or 0
				local uc = (da + db) / 2
				local function intrados(d, p)
					if not arch then return groundAt(p) - 3 end
					local u = d - uc
					local z = math.sqrt(math.max(0, R * R - u * u)) - (R - f)
					return p.Y - 6 - f + z
				end
				local prev
				for q = 0, nsl do
					local d = da + c * q / nsl
					local p, tan, w = at(d)
					local yi = intrados(d, p)
					if prev then
						local pm = (prev.p + p) / 2
						local sl = (V(p.X, 0, p.Z) - V(prev.p.X, 0, prev.p.Z)).Magnitude
						local ylo = math.min(yi, prev.yi)
						local yhi = math.min(p.Y, prev.p.Y) - 1.8
						if yhi - ylo > 0.3 and sl > 0.05 then
							-- the stone between the arch and the deck
							add("Spandrel", V(w + 4, yhi - ylo, sl + 0.25), flatCF(pm, tan) * CFrame.new(0, (yhi + ylo) / 2, 0), STONE, M.Slate)
						end
						if arch then
							-- the underside of the arch and the dressed arch ring on both faces
							local pa, pb = V(prev.p.X, prev.yi, prev.p.Z), V(p.X, yi, p.Z)
							local L = (pb - pa).Magnitude
							if L > 0.05 then
								local cfa = CFrame.lookAt(pa, pb) * CFrame.new(0, 0, -L / 2)
								add("Soffit", V(w + 4, 1.2, L + 0.3), cfa * CFrame.new(0, 0.5, 0), STONE, M.Slate)
								for _, sg in ipairs({ -1, 1 }) do
									add("ArchRing", V(0.8, 3.2, L + 0.3), cfa * CFrame.new(-sg * (w / 2 + 2.2), 1.5, 0), DRESS, M.Limestone)
								end
							end
						end
					end
					prev = { p = p, yi = yi }
				end
			end
			task.wait()
		end
	end
	return n, #runs
end

return MR
