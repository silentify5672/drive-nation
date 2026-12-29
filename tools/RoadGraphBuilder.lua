-- RoadGraphBuilder (developer tool, used by Claude in Studio): reads every road in the town and builds the
-- LANE MAP the AI traffic drives on. Run RG.build() after changing roads; it writes ReplicatedStorage.Traffic.RoadGraph.
--
-- The map is a list of points (nodes). Each node knows which nodes come next (lanes are one-way chains of nodes).
--   * two-way roads: one lane each way, on the left (offset 7 on wide roads, 3 on narrow streets with parked cars)
--   * highway + slip roads: one-way lanes, added by hand below
--   * junctions: every lane that ends near a junction is joined to the lanes leaving it (curved turn paths)
--   * roads that meet a road in the middle (T and Y junctions): joined into the passing lanes
--   * roundabouts: a clockwise ring lane; entries give way
--   * turning circles: a U-turn loop
--   * controls: traffic light / stop line / give way, stored on the node where a car must wait
-- The driving centre is left out (no public traffic in the circuit).

local RG = {}
local V = Vector3.new
local SpeedLimits = require(game.ReplicatedStorage.CarSystem.SpeedLimits)
local CS = game:GetService("CollectionService")

local Roads = workspace.Roads
local STEP = 14 -- spacing of nodes along straight lanes

local function flat(v) return V(v.X, 0, v.Z) end
local function leftOf(dir) return Vector3.yAxis:Cross(dir).Unit end -- left of travel (drive on the left)

---------------------------------------------------------------- graph storage
local G
local function newGraph()
	G = { pos = {}, dir = {}, nxt = {}, prv = {}, limit = {}, ctrl = {}, piece = {}, laneEnd = {}, laneStart = {}, kind = {}, road = {}, side = {}, mtn = {} }
end
local function addNode(p, d, limit, piece)
	local i = #G.pos + 1
	G.pos[i] = p
	G.dir[i] = d
	G.nxt[i] = {}
	G.prv[i] = {}
	G.limit[i] = limit
	G.piece[i] = piece
	return i
end
local function link(a, b)
	if a == b then return end
	for _, x in G.nxt[a] do if x == b then return end end
	table.insert(G.nxt[a], b)
	table.insert(G.prv[b], a)
end

-- a lane as a chain of nodes from A to B (both on the road surface)
local function addLane(A, B, limit, pieceId)
	local d = B - A
	local len = d.Magnitude
	if len < 0.5 then return nil end
	local dir = d.Unit
	local n = math.max(1, math.ceil(len / STEP))
	local first, prev
	for k = 0, n do
		local i = addNode(A:Lerp(B, k / n), dir, limit, pieceId)
		if prev then link(prev, i) end
		first = first or i
		prev = i
	end
	G.laneStart[first] = true
	G.laneEnd[prev] = true
	return first, prev
end

-- smooth turn from node a (lane end) to node b (lane start): quadratic curve, a few in-between nodes
local function turn(a, b, limit, kind)
	local pa, pb = G.pos[a], G.pos[b]
	local da, db = G.dir[a], G.dir[b]
	local dist = (pb - pa).Magnitude
	local ctrl
	-- where the two lane lines cross (flat)
	local den = da.X * db.Z - da.Z * db.X
	if math.abs(den) > 0.15 then
		local w = pb - pa
		local t = (w.X * db.Z - w.Z * db.X) / den
		if t > 0 and t < dist * 1.5 then ctrl = pa + da * t end
	end
	ctrl = ctrl or (pa + pb) / 2
	local steps = math.clamp(math.floor(dist / 6), 1, 6)
	local prev = a
	for k = 1, steps - 1 do
		local t = k / steps
		local p = pa * (1 - t) ^ 2 + ctrl * 2 * (1 - t) * t + pb * t * t
		local tan = ((ctrl - pa) * (1 - t) + (pb - ctrl) * t)
		local i = addNode(p, tan.Magnitude > 0.01 and tan.Unit or da, limit, -1)
		G.kind[i] = kind
		link(prev, i)
		prev = i
	end
	link(prev, b)
end

---------------------------------------------------------------- reading the roads
local function inFolder(p, ...)
	for _, name in { ... } do
		local f = Roads:FindFirstChild(name, true)
		if f and p:IsDescendantOf(f) then return true end
	end
	return false
end
local function underAncestorNamed(p, pattern)
	local a = p.Parent
	while a and a ~= Roads do
		if a.Name:match(pattern) then return true end
		a = a.Parent
	end
	return false
end

local function isRoadPiece(p)
	if not p:IsA("Part") or p.Shape ~= Enum.PartType.Block then return false end
	if not (p.Name == "Surface" or p.Name:match("^Segment_") or p.Name:match("^Seg_")) then return false end
	if p:GetAttribute("NoAI") then return false end -- private roads (e.g. the Glass Crown's drive above its estate gate)
	-- (28 Nov) roads kept out of the AI map: a NoLanes attribute on any folder / model above the piece
	--  (Circuit Road, the Forest Link, Rustvale's roads); a piece with KeepLanes stays in (the Forest Link stub by GATE)
	if not p:GetAttribute("KeepLanes") then
		local a = p.Parent
		while a and a ~= Roads do
			if a:GetAttribute("NoLanes") then return false end
			a = a.Parent
		end
	end
	if p:IsDescendantOf(Roads.DrivingCentre) or p:IsDescendantOf(Roads.Highway) or p:IsDescendantOf(Roads.CarParks) then return false end
	if underAncestorNamed(p, "^Junction") or underAncestorNamed(p, "^Roundabout") or underAncestorNamed(p, "^SlipLink") then return false end
	if p.CFrame.UpVector.Y < 0.95 or p.Size.X < 18 or p.Size.X > 60 then return false end
	return true
end

local function laneOffset(width)
	if width >= 27 then return 7 end -- 2-lane roads (and roads with parking strips)
	-- narrow streets: as far left as fits, so two cars can pass; RG.avoidParked() then moves
	-- the lane in where cars are parked (those bits become single-lane and AI cars take turns)
	return math.clamp(width / 2 - 3.8, 3, 6)
end

---------------------------------------------------------------- build
function RG.build()
	newGraph()
	local pieces = {}
	for _, p in Roads:GetDescendants() do
		if isRoadPiece(p) then table.insert(pieces, p) end
	end
	local pieceLanes = {} -- [pieceId] = { {first,last}, {first,last} }
	for id, p in pieces do
		local cf, s = p.CFrame, p.Size
		local f = flat(cf.LookVector).Unit
		-- lane ends on the piece's own top surface (mountain pieces slope; flat pieces are unchanged)
		local c = p.Position + cf.UpVector * (s.Y / 2)
		local A, B = c - cf.LookVector * (s.Z / 2), c + cf.LookVector * (s.Z / 2)
		local o = laneOffset(s.X)
		local L = leftOf(f) * o
		local kind = SpeedLimits.kindOfPart(p) or "Main"
		local limit = SpeedLimits.limitFor(kind, "C2") or 40
		-- mountain villages are 30 between their signs
		if kind == "Mountain" and SpeedLimits.villageAt and SpeedLimits.villageAt(c.X, c.Z) then limit = SpeedLimits.LIMITS.Village or 30 end
		G.mtn[id] = kind == "Mountain"
		local a1, b1 = addLane(A + L, B + L, limit, id)
		local a2, b2 = addLane(B - L, A - L, limit, id)
		pieceLanes[id] = { { a1, b1 }, { a2, b2 } }
		local top = p.Parent
		while top.Parent and not top.Parent:IsA("Folder") do top = top.Parent end
		G.road[id] = top
		for k = a1, b1 do G.side[k] = 1 end
		for k = a2, b2 do G.side[k] = 2 end
	end

	-- highway (one-way, drive on the left: eastbound on the north side)
	local function rayY(x, z, near)
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Include
		rp.FilterDescendantsInstances = { Roads }
		local r = workspace:Raycast(V(x, (near or 0) + 6, z), V(0, -12, 0), rp)
		return r and r.Position.Y or near or 0.2
	end
	local function polyLane(pts, limit, tag, step)
		-- pts: list of {x, z, yHint}; samples the real surface height
		local first, prev
		for k = 1, #pts - 1 do
			local a, b = pts[k], pts[k + 1]
			local A = V(a[1], 0, a[2])
			local B = V(b[1], 0, b[2])
			local n = math.max(1, math.ceil((B - A).Magnitude / (step or STEP)))
			for j = (k == 1 and 0 or 1), n do
				local t = j / n
				local q = A:Lerp(B, t)
				local yh = a[3] + (b[3] - a[3]) * t
				local p = V(q.X, rayY(q.X, q.Z, yh), q.Z)
				local i = addNode(p, (B - A).Unit, limit, tag)
				if prev then link(prev, i) end
				first = first or i
				prev = i
			end
		end
		G.laneStart[first] = true
		G.laneEnd[prev] = true
		return first, prev
	end
	-- (round 33: the old raised town highway and its 4 slips are gone; the South Ring now runs through town and
	--  comes from HighwayExtRoute like the rest of the highway)

	-- the long highway (HighwayExtBuilder): two lanes each way, keep left (lane centres 11 and 25 from the centre
	-- line), plus the single-lane ramps of the two flyover junctions, joined where they split off / merge in.
	local extMod = script.Parent:FindFirstChild("HighwayExtRoute")
	if extMod then
		-- (a fresh copy: Studio keeps the first require of a module, even after HighwayExtBuilder rewrites it)
		local extCopy = extMod:Clone()
		extCopy.Parent = extMod.Parent
		local okR, data = pcall(require, extCopy)
		extCopy:Destroy()
		if okR then
			local routes = data.routes or data
			local laneNodes = {} -- every node of the highway lanes (to join the ramps to)
			local function collect(first)
				local i, guard = first, 0
				while i and guard < 5000 do
					table.insert(laneNodes, i)
					local nx = G.nxt[i][1]
					if not nx then break end
					i = nx
					guard += 1
				end
			end
			for ri, r in routes do
				local verts, ys = {}, {}
				for _, q in r.pts do table.insert(verts, V(q[1], 0, q[2])) table.insert(ys, q[3] or 0.2) end
				-- a closed loop (round 33: the South Ring): the last point is the first one again
				local closed = #verts > 2 and (verts[1] - verts[#verts]).Magnitude < 1
				if closed then table.remove(verts) table.remove(ys) end
				local n = #verts
				local segN, mit = {}, {}
				for i = 1, n - 1 do
					local u = (verts[i + 1] - verts[i]).Unit
					segN[i] = V(u.Z, 0, -u.X)
				end
				if closed then local u = (verts[1] - verts[n]).Unit segN[0] = V(u.Z, 0, -u.X) segN[n] = segN[0] end
				for i = 1, n do
					local na, nb = segN[i - 1] or segN[i], segN[i] or segN[i - 1]
					mit[i] = (na + nb) / (1 + na:Dot(nb))
				end
				for _, o in { 25, 11 } do
					local fwd, back = {}, {}
					for i = 1, n do
						local p = verts[i] + mit[i] * o
						table.insert(fwd, { p.X, p.Z, ys[i] })
					end
					for i = n, 1, -1 do
						local p = verts[i] - mit[i] * o
						table.insert(back, { p.X, p.Z, ys[i] })
					end
					-- outer lane 105, inner (overtaking) lane 120
					local lim = o == 11 and 120 or 105
					for _, lanePts in { fwd, back } do
						local a, b = polyLane(lanePts, lim, -30 - ri, 24)
						if closed then link(b, a) G.laneStart[a] = nil G.laneEnd[b] = nil end
						collect(a)
					end
				end
			end
			-- ramps (heights given, no ray needed)
			local function nearest(p, dir, maxD, test)
				local best, bd = nil, maxD
				for _, i in laneNodes do
					local q = G.pos[i]
					local d = (flat(q) - flat(p)).Magnitude
					if d < bd and math.abs(q.Y - p.Y) < 4 and G.dir[i]:Dot(dir) > 0.6 and (not test or test(i)) then best, bd = i, d end
				end
				return best
			end
			local joined = 0
			local rampNodes = {} -- (for finish = "join": into a lane made just before)
			local rampFirst, rampLast = {}, {} -- (round 34: ramps that run on from / into a named ramp)
			for _, rp in data.ramps or {} do
				local pts = {}
				for _, q in rp.pts do table.insert(pts, V(q[1], q[2], q[3])) end
				local first, prev
				local k = 1
				while true do
					local p = pts[k]
					local nx = pts[math.min(k + 1, #pts)]
					local pv = pts[math.max(k - 1, 1)]
					local d = (k < #pts) and (nx - p) or (p - pv)
					local i = addNode(p, flat(d).Unit, 70, -50)
					table.insert(rampNodes, i)
					if prev then link(prev, i) end
					first = first or i
					prev = i
					if k == #pts then break end
					k = math.min(k + 2, #pts) -- about every 16 studs
				end
				rampFirst[rp.name], rampLast[rp.name] = first, prev
				local d0 = G.dir[first]
				local d1 = G.dir[prev]
				local p0, p1 = G.pos[first], G.pos[prev]
				-- how it starts
				local from
				if rp.start == "open" then
					-- (round 32b: starts where a normal road's lane ends; the junction pass below joins them)
					G.laneStart[first] = true
				elseif rp.start == "split" then
					from = nearest(p0, d0, 8, function(i) return G.laneEnd[i] end)
				else
					from = nearest(p0, d0, 24, function(i) return flat(p0 - G.pos[i]):Dot(d0) > 2 end)
				end
				if from then link(from, first) joined += 1 end
				-- how it finishes
				if rp.finish == "open" then
					G.laneEnd[prev] = true -- joined to the next road's lane by the junction pass below
				elseif rp.finish == "join" then
					local best, bd = nil, 26
					for _, i in rampNodes do
						local q = G.pos[i]
						local dd = (flat(q) - flat(p1)).Magnitude
						if dd < bd and G.piece[i] == -50 and G.dir[i]:Dot(d1) > 0.6 and flat(q - p1):Dot(d1) > 4 then best, bd = i, dd end
					end
					if best then link(prev, best) joined += 1 end
				elseif rp.finish == "feed" then
					for _, i in laneNodes do
						if G.laneStart[i] and (flat(G.pos[i]) - flat(p1)).Magnitude < 18 and G.dir[i]:Dot(d1) > 0.6 then link(prev, i) joined += 1 end
					end
				else
					local to = nearest(p1, d1, 26, function(i) return flat(G.pos[i] - p1):Dot(d1) > 4 end)
					if to then link(prev, to) joined += 1 end
				end
			end
			for _, rp in data.ramps or {} do
				if rp.from and rampLast[rp.from] and rampFirst[rp.name] then link(rampLast[rp.from], rampFirst[rp.name]) joined += 1 end
				if rp.to and rampFirst[rp.to] and rampLast[rp.name] then link(rampLast[rp.name], rampFirst[rp.to]) joined += 1 end
			end
			print("RoadGraphBuilder: highway ramps joined at " .. joined .. " points")
		end
	end

	-- spatial hash of nodes for quick searches
	local CELL = 40
	local grid = {}
	local function cellKey(x, z) return math.floor(x / CELL) .. "," .. math.floor(z / CELL) end
	local function gridAdd(i)
		local p = G.pos[i]
		local k = cellKey(p.X, p.Z)
		grid[k] = grid[k] or {}
		table.insert(grid[k], i)
	end
	for i in G.pos do gridAdd(i) end
	local function near(p, r)
		local out = {}
		for gx = math.floor((p.X - r) / CELL), math.floor((p.X + r) / CELL) do
			for gz = math.floor((p.Z - r) / CELL), math.floor((p.Z + r) / CELL) do
				for _, i in grid[gx .. "," .. gz] or {} do
					local q = G.pos[i]
					if (flat(q) - flat(p)).Magnitude <= r and math.abs(q.Y - p.Y) < 6 then table.insert(out, i) end
				end
			end
		end
		return out
	end

	-- 1) consecutive road pieces: lane end meets lane start of the next piece
	for i in G.pos do
		if G.laneEnd[i] then
			-- only one next piece: the one that carries on furthest ahead (on mountain bends the pieces overlap,
			-- and a lane end could otherwise also join a piece that starts just behind it)
			local best, bs
			for _, j in near(G.pos[i], 3) do
				if G.laneStart[j] and G.piece[j] ~= G.piece[i] and G.dir[i]:Dot(G.dir[j]) > 0.8 then
					local s = flat(G.pos[j] - G.pos[i]):Dot(flat(G.dir[i])) + G.dir[i]:Dot(G.dir[j])
					if not bs or s > bs then best, bs = j, s end
				end
			end
			if best then link(i, best) end
		end
	end
	-- 1b) same road, same lane, a small gap (pieces on tight mountain bends don't quite meet): join them straight on
	for i in G.pos do
		if G.laneEnd[i] and #G.nxt[i] == 0 and G.piece[i] and G.piece[i] >= 0 then
			local ri = G.road[G.piece[i]]
			local best, bd
			for _, j in near(G.pos[i], 9) do
				if G.laneStart[j] and #G.prv[j] == 0 and G.piece[j] ~= G.piece[i] and G.piece[j] and G.piece[j] >= 0
					and G.road[G.piece[j]] == ri and G.side[j] == G.side[i] and G.dir[i]:Dot(G.dir[j]) > 0.4 then
					local d = (G.pos[j] - G.pos[i]).Magnitude
					if not bd or d < bd then best, bd = j, d end
				end
			end
			if best then link(i, best) end
		end
	end
	-- 1c) road pieces overlap a little at their joins, so a lane's last point can sit just past the next piece's
	--     first point (a tiny link pointing backwards, which made AI cars think a sharp bend was coming): merge them
	local merged = 0
	for i in G.pos do
		if G.laneEnd[i] and #G.nxt[i] == 1 then
			local j = G.nxt[i][1]
			if G.laneStart[j] and (flat(G.pos[j]) - flat(G.pos[i])).Magnitude < 2.5 then
				local mid = (G.pos[i] + G.pos[j]) / 2
				G.pos[i], G.pos[j] = mid, mid
				merged += 1
			end
		end
	end
	local roadIds = {}
	local function laneOf(i)
		local pc = G.piece[i]
		local road = pc and G.road[pc]
		if not road then return "p" .. tostring(pc) end
		roadIds[road] = roadIds[road] or tostring(#G.pos + math.random(1, 1e6))
		return roadIds[road] .. ":" .. tostring(G.side[i])
	end
	local function sameRoadOtherSide(i, j)
		local pi, pj = G.piece[i], G.piece[j]
		return pi and pj and G.road[pi] and G.road[pi] == G.road[pj] and G.side[i] ~= G.side[j]
	end
	local function openEnd(i) return G.laneEnd[i] and #G.nxt[i] == 0 end
	local function openStart(i) return G.laneStart[i] and #G.prv[i] == 0 end

	-- 2) roundabouts: clockwise ring lane (seen from above: south -> west -> north -> east)
	local roundabouts = {}
	for _, m in Roads:GetDescendants() do
		if m:IsA("Model") and m.Name:match("^Roundabout") then
			local isl = m:FindFirstChild("Island", true)
			if isl then
				local c = isl.Position
				local rIn, rOut = math.huge, 0
				local top = 0.2
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") and p.Name:match("^Ring") then
						local d = (flat(p.Position) - flat(c)).Magnitude
						rIn = math.min(rIn, d - p.Size.X / 2)
						rOut = math.max(rOut, d + p.Size.X / 2)
						top = p.Position.Y + p.Size.Y / 2
					end
				end
				if rOut > 0 then table.insert(roundabouts, { c = V(c.X, top, c.Z), r = (rIn + rOut) / 2, rOut = rOut, name = m.Name }) end
			end
		end
	end
	local ringNodes = {}
	for ri, rb in roundabouts do
		local n = math.max(16, math.floor(2 * math.pi * rb.r / 10))
		local nodes = {}
		for k = 0, n - 1 do
			-- angle measured with x = cos, z = sin; increasing angle = clockwise on a north-up map
			local a = 2 * math.pi * k / n
			local p = rb.c + V(math.cos(a) * rb.r, 0, math.sin(a) * rb.r)
			local tan = V(-math.sin(a), 0, math.cos(a))
			local i = addNode(p, tan, 30, -100 - ri)
			G.kind[i] = "ring"
			nodes[k + 1] = { i = i, a = a }
		end
		for k = 1, n do link(nodes[k].i, nodes[k % n + 1].i) end
		ringNodes[ri] = nodes
		for _, e in nodes do gridAdd(e.i) end
	end
	local function angleOf(rb, p) return math.atan2(p.Z - rb.c.Z, p.X - rb.c.X) % (2 * math.pi) end
	for ri, rb in roundabouts do
		local nodes = ringNodes[ri]
		local n = #nodes
		local function ringIndexAt(a) return (math.floor(a / (2 * math.pi) * n + 0.5) % n) + 1 end
		for _, i in near(rb.c, rb.rOut + 30) do
			local p = G.pos[i]
			local d = (flat(p) - flat(rb.c)).Magnitude
			if G.kind[i] ~= "ring" and d > rb.r then
				local toC = (flat(rb.c) - flat(p)).Unit
				if openEnd(i) and G.dir[i]:Dot(toC) > 0.5 then
					-- entering: join the ring a little clockwise of straight ahead
					local k = ringIndexAt(angleOf(rb, p) + 0.25)
					turn(i, nodes[k].i, 20, "enter")
					G.ctrl[i] = "G"
				elseif openStart(i) and G.dir[i]:Dot(toC) < -0.5 then
					-- leaving: peel off a little before the exit
					local k = ringIndexAt(angleOf(rb, p) - 0.25)
					turn(nodes[k].i, i, 20, "exit")
				end
			end
		end
	end
	-- highway lanes into / out of the two highway roundabouts

	-- 3) turning circles: a U-turn loop from the lane that ends there to the lane that starts there
	for _, cyl in Roads:GetDescendants() do
		if cyl:IsA("Part") and cyl.Shape == Enum.PartType.Cylinder and cyl.Size.Y >= 30 and not cyl:IsDescendantOf(Roads.DrivingCentre) and not underAncestorNamed(cyl, "^Roundabout") and cyl.Name ~= "Island" then
			local c = V(cyl.Position.X, cyl.Position.Y + cyl.Size.X / 2, cyl.Position.Z)
			local R = cyl.Size.Y / 2
			local ends, starts = {}, {}
			for _, i in near(c, R + 25) do
				if openEnd(i) then table.insert(ends, i) elseif openStart(i) then table.insert(starts, i) end
			end
			for _, e in ends do
				for _, s in starts do
					-- loop round the circle, keeping left (clockwise)
					local r = math.max(6, R - 8)
					local a0 = math.atan2(G.pos[e].Z - c.Z, G.pos[e].X - c.X)
					local a1 = math.atan2(G.pos[s].Z - c.Z, G.pos[s].X - c.X)
					local sweep = (a1 - a0) % (2 * math.pi)
					if sweep < 0.5 then sweep += 2 * math.pi end
					local prev = e
					local steps = math.max(6, math.floor(sweep * r / 6))
					for k = 1, steps - 1 do
						local a = a0 + sweep * k / steps
						local i = addNode(c + V(math.cos(a) * r, 0, math.sin(a) * r), V(-math.sin(a), 0, math.cos(a)), 15, -1)
						G.kind[i] = "uturn"
						link(prev, i)
						prev = i
					end
					link(prev, s)
				end
			end
		end
	end

	-- (mountain roads' first / last lane points, for 4c below)
	local mtnEnds, mtnStarts = {}, {}
	for i in G.pos do
		local pc = G.piece[i]
		if pc and pc >= 0 and G.mtn[pc] then
			if openEnd(i) then table.insert(mtnEnds, i) end
			if openStart(i) then table.insert(mtnStarts, i) end
		end
	end
	-- 4) junctions: lanes that end are joined to lanes that start nearby, or into passing lanes (T / Y junctions)
	local junctionEnds = {}
	for i in G.pos do if openEnd(i) then table.insert(junctionEnds, i) end end
	for _, e in junctionEnds do
		local pe, de = G.pos[e], G.dir[e]
		local bestPerLane = {}
		for _, j in near(pe, 46) do
			if j ~= e and G.kind[j] ~= "ring" and G.piece[j] ~= G.piece[e] and not sameRoadOtherSide(e, j) then
				local off = G.pos[j] - pe
				local ahead = flat(off):Dot(de)
				local dj = G.dir[j]
				-- targets must be ahead of us and not pointing straight back at us
				if ahead > 1 and dj:Dot(de) > -0.5 and flat(off).Unit:Dot(dj) > -0.2 and (G.laneStart[j] or (#G.prv[j] > 0 and G.piece[j] >= 0)) then
					-- one target per lane (piece + direction): the one at a comfortable turning distance
					local laneKey = laneOf(j)
					local dist = off.Magnitude
					local want = G.laneStart[j] and 0 or 12 -- joining a passing lane: pick a node a bit downstream
					local score = math.abs(dist - want) + (G.laneStart[j] and 0 or 6)
					if not bestPerLane[laneKey] or score < bestPerLane[laneKey].score then
						bestPerLane[laneKey] = { j = j, score = score }
					end
				end
			end
		end
		local count = 0
		for _, b in bestPerLane do
			turn(e, b.j, 20, "junction")
			count += 1
		end
	end
	-- lanes that start next to a passing road (leaving a main road into a side street / Y branch)
	-- (round 33: also the town slip roads that start at MainRoad, piece -50)
	for i in G.pos do
		if openStart(i) and G.piece[i] and (G.piece[i] >= 0 or G.piece[i] == -50) then
			local ps, ds = G.pos[i], G.dir[i]
			local bestPerLane = {}
			for _, j in near(ps, 46) do
				if G.kind[j] ~= "ring" and G.piece[j] ~= G.piece[i] and G.piece[j] and G.piece[j] >= 0 and not sameRoadOtherSide(i, j) then
					local off = ps - G.pos[j]
					local behind = flat(off):Dot(ds)
					local dj = G.dir[j]
					if behind > 1 and dj:Dot(ds) > -0.5 and flat(off).Unit:Dot(dj) > -0.2 and #G.nxt[j] > 0 then
						local laneKey = laneOf(j)
						local score = math.abs(off.Magnitude - 12)
						if not bestPerLane[laneKey] or score < bestPerLane[laneKey].score then
							bestPerLane[laneKey] = { j = j, score = score }
						end
					end
				end
			end
			for _, b in bestPerLane do turn(b.j, i, 20, "junction") end
		end
	end

	-- 4c) mountain T-junctions meet at sharp angles, so step 4 misses the hard turns (2026-11-13: you couldn't turn
	--     right out of Gorse Fell Road towards Gorsedale, so the GPS sent you 13,000 studs round the valley).
	--     Every mountain road's first / last lane point is joined to each other mountain lane close by that it
	--     isn't joined to yet.
	local function lanesVia(i, forward) -- the lanes i already reaches through its junction turn nodes
		local set = {}
		for _, j in (forward and G.nxt[i] or G.prv[i]) do
			local k, hops = j, 0
			while G.kind[k] == "junction" and hops < 12 do
				local l = forward and G.nxt[k] or G.prv[k]
				if #l == 0 then break end
				k = l[1]
				hops += 1
			end
			set[laneOf(k)] = true
		end
		return set
	end
	local function hardTargets(p, roadOf, have, isOk)
		local best = {}
		for _, j in near(p, 40) do
			local pj = G.piece[j]
			if pj and pj >= 0 and G.mtn[pj] and G.road[pj] ~= roadOf and G.kind[j] == nil and isOk(j) then
				local key = laneOf(j)
				if not have[key] then
					local score = math.abs((flat(G.pos[j]) - flat(p)).Magnitude - 16)
					if not best[key] or score < best[key].score then best[key] = { j = j, score = score } end
				end
			end
		end
		return best
	end
	local hard = 0
	for _, e in mtnEnds do
		local pe = G.pos[e]
		for _, b in hardTargets(pe, G.road[G.piece[e]], lanesVia(e, true), function(j)
			local off = flat(G.pos[j] - pe)
			return #G.prv[j] > 0 and off.Magnitude > 8 and off.Magnitude < 34 and off.Unit:Dot(G.dir[j]) > 0.3
		end) do
			turn(e, b.j, 15, "junction")
			hard += 1
		end
	end
	for _, s in mtnStarts do
		local ps = G.pos[s]
		for _, b in hardTargets(ps, G.road[G.piece[s]], lanesVia(s, false), function(j)
			local off = flat(ps - G.pos[j])
			return #G.nxt[j] > 0 and off.Magnitude > 8 and off.Magnitude < 34 and off.Unit:Dot(G.dir[j]) > 0.3
		end) do
			turn(b.j, s, 15, "junction")
			hard += 1
		end
	end
	print("RoadGraphBuilder: " .. hard .. " extra turns at mountain junctions")

	-- 4b) mountain roads that end (the lookouts at the top of the peak roads): a U-turn loop onto the other lane
	local uturns = 0
	for i in G.pos do
		if openEnd(i) and G.piece[i] and G.piece[i] >= 0 then
			local pe, de = G.pos[i], G.dir[i]
			local best, bd
			for _, j in near(pe, 26) do
				if openStart(j) and sameRoadOtherSide(i, j) and G.dir[j]:Dot(de) < -0.7 then
					local d = (G.pos[j] - pe).Magnitude
					if not bd or d < bd then best, bd = j, d end
				end
			end
			if best then
				local ps = G.pos[best]
				-- (round 34b: the loop runs out over the lookout pad, radius ~11.4; the lookouts' stone ring, benches and
				--  telescope were taken away so nothing is in the way - creator 06:01: "easier for the cars to turn")
				local C = (pe + ps) / 2 + flat(de).Unit * 9
				local R = (flat(pe) - flat(C)).Magnitude
				local a0 = math.atan2(pe.Z - C.Z, pe.X - C.X)
				local a1 = math.atan2(ps.Z - C.Z, ps.X - C.X)
				-- go round the far side (the arc's middle must be ahead of the lane end)
				local sweep = (a1 - a0) % (2 * math.pi)
				local mid = a0 + sweep / 2
				if V(math.cos(mid), 0, math.sin(mid)):Dot(flat(de).Unit) < 0 then sweep -= 2 * math.pi end
				local steps = math.max(6, math.floor(math.abs(sweep) * R / 4))
				local prev = i
				for k = 1, steps - 1 do
					local a = a0 + sweep * k / steps
					local y = pe.Y + (ps.Y - pe.Y) * k / steps
					local tan = V(-math.sin(a), 0, math.cos(a)) * (sweep > 0 and 1 or -1)
					local n = addNode(V(C.X + math.cos(a) * R, y, C.Z + math.sin(a) * R), tan, 15, -1)
					G.kind[n] = "uturn"
					link(prev, n)
					prev = n
				end
				link(prev, best)
				uturns += 1
			end
		end
	end
	print("RoadGraphBuilder: " .. uturns .. " U-turn loops at road ends")

	-- 5) controls where cars must wait: traffic lights, stop lines, give way
	local signals = CS:GetTagged("TrafficSignal")
	local stopLines, giveWays = {}, {}
	for _, p in Roads:GetDescendants() do
		if p:IsA("BasePart") and not p:IsDescendantOf(Roads.DrivingCentre) then
			if p.Name:match("^StopLine_") then table.insert(stopLines, p)
			elseif p.Name:match("^GiveWay") then table.insert(giveWays, p) end
		end
	end
	for i in G.pos do
		if G.laneEnd[i] and #G.nxt[i] > 0 and not G.ctrl[i] then
			local p, d = G.pos[i], G.dir[i]
			for _, sl in stopLines do
				local rel = sl.Position - p
				if flat(rel).Magnitude < 14 and flat(sl.CFrame.LookVector):Dot(d) > 0.7 then
					local group = math.abs(d.Z) > 0.5 and "NS" or "EW"
					local sig
					for _, s in signals do
						if s:IsDescendantOf(workspace) and not s:IsDescendantOf(Roads.DrivingCentre) and s:GetAttribute("Group") == group and (s:GetPivot().Position - sl.Position).Magnitude < 45 then sig = s break end
					end
					G.ctrl[i] = sig and ("L:" .. sig:GetFullName()) or "S"
					break
				end
			end
			if not G.ctrl[i] then
				for _, gw in giveWays do
					if (flat(gw.Position) - flat(p)).Magnitude < 12 then G.ctrl[i] = "G" break end
				end
			end
			-- a side road joining a road that carries on (no markings found): give way anyway
			if not G.ctrl[i] then
				local joinsPassing = false
				for _, j in G.nxt[i] do
					local k = j
					local guard = 0
					while G.piece[k] == -1 and G.nxt[k][1] and guard < 10 do k = G.nxt[k][1] guard += 1 end
					if not G.laneStart[k] then joinsPassing = true end
				end
				if joinsPassing then G.ctrl[i] = "G" end
			end
		end
	end

	-- 6) (24 Nov) lane points that overshoot a road-piece join by up to 7.5 studs (step 1c only caught 2.5): merge
	--    each with the point it hops back to, so AI cars don't brake for a fake hairpin (DevTools.RoadGraphSmooth)
	local smoothMod = script.Parent:FindFirstChild("RoadGraphSmooth")
	if smoothMod then
		local okS, Sm = pcall(require, smoothMod:Clone())
		if okS then print("RoadGraphBuilder: smoothed " .. Sm.smooth(G.pos, G.nxt, G.kind) .. " overshooting joins") end
	end

	-- report
	local deadEnds, spawns, total, links = 0, 0, #G.pos, 0
	for i in G.pos do
		links += #G.nxt[i]
		if #G.nxt[i] == 0 then deadEnds += 1 end
		if #G.prv[i] == 0 then spawns += 1 end
	end
	RG.G = G
	return string.format("nodes %d, links %d, dead ends %d, unreachable starts %d, roundabouts %d, road pieces %d", total, links, deadEnds, spawns, #roundabouts, #pieces)
end

---------------------------------------------------------------- draw the map in the world (to check it), and clear it
function RG.draw(onlyProblems)
	RG.clear()
	local f = Instance.new("Folder")
	f.Name = "RoadGraphDebug"
	local function seg(a, b, col)
		local p = Instance.new("Part")
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Material = Enum.Material.Neon p.Color = col
		local len = (b - a).Magnitude
		p.Size = V(0.6, 0.3, math.max(0.3, len))
		p.CFrame = CFrame.lookAt((a + b) / 2 + V(0, 0.6, 0), b + V(0, 0.6, 0))
		p.Parent = f
	end
	for i, p in G.pos do
		for _, j in G.nxt[i] do
			local k = G.kind[j] or G.kind[i]
			local col = k == "ring" and Color3.fromRGB(255, 160, 0) or (k == "junction" or k == "enter" or k == "exit") and Color3.fromRGB(0, 200, 255) or k == "uturn" and Color3.fromRGB(200, 0, 255) or Color3.fromRGB(60, 255, 90)
			if not onlyProblems then seg(p, G.pos[j], col) end
		end
		local function dot(col, h)
			local d = Instance.new("Part")
			d.Anchored = true d.CanCollide = false d.CanQuery = false d.Material = Enum.Material.Neon d.Color = col
			d.Shape = Enum.PartType.Ball d.Size = V(3, 3, 3) d.Position = p + V(0, h or 2, 0)
			d.Parent = f
		end
		if #G.nxt[i] == 0 then dot(Color3.fromRGB(255, 0, 0)) end
		if #G.prv[i] == 0 then dot(Color3.fromRGB(255, 255, 255), 4) end
		local c = G.ctrl[i]
		if c and not onlyProblems then dot(c == "G" and Color3.fromRGB(255, 255, 0) or c == "S" and Color3.fromRGB(255, 0, 120) or Color3.fromRGB(0, 0, 255), 1.5) end
	end
	f.Parent = workspace
end
function RG.clear()
	local f = workspace:FindFirstChild("RoadGraphDebug")
	if f then f:Destroy() end
end

---------------------------------------------------------------- save the map for the game (ReplicatedStorage.Traffic.RoadGraph)
-- move lane points sideways where a car driving there would touch a parked car (max 5.5 studs)
function RG.avoidParked()
	local bodies = {}
	local pv = workspace:FindFirstChild("Town") and workspace.Town:FindFirstChild("ParkedVehicles")
	if not pv then return 0 end
	for _, d in pv:GetDescendants() do
		if d:IsA("BasePart") and d.CanCollide and d.Size.Magnitude > 4 then table.insert(bodies, d) end
	end
	local shifts, moved = {}, 0
	for i, p in G.pos do
		local nx = G.nxt[i] and G.nxt[i][1]
		local hops = 0
		while nx and ((G.pos[nx] - p) * Vector3.new(1, 0, 1)).Magnitude < 8 and hops < 4 do nx = G.nxt[nx] and G.nxt[nx][1]; hops += 1 end
		if nx and not G.kind[i] then
			local dir = (G.pos[nx] - p) * Vector3.new(1, 0, 1)
			if dir.Magnitude > 6 then
				dir = dir.Unit
				local side = Vector3.new(-dir.Z, 0, dir.X)
				local push = 0
				for _, b in bodies do
					local rel = (b.Position - p) * Vector3.new(1, 0, 1)
					if rel.Magnitude < 20 then
						local cf = b.CFrame
						local hx, hz = b.Size.X / 2, b.Size.Z / 2
						local across = math.abs(cf.RightVector:Dot(side)) * hx + math.abs(cf.LookVector:Dot(side)) * hz
						local alongExt = math.abs(cf.RightVector:Dot(dir)) * hx + math.abs(cf.LookVector:Dot(dir)) * hz
						if math.abs(rel:Dot(dir)) < alongExt + 6.2 then
							local lat = rel:Dot(side)
							local over = (3.0 + across + 0.4) - math.abs(lat)
							if over > 0 then
								local s = lat > 0 and -over or over
								if math.abs(s) > math.abs(push) then push = s end
							end
						end
					end
				end
				if push ~= 0 then shifts[i] = side * math.clamp(push, -5.5, 5.5); moved += 1 end
			end
		end
	end
	for i, s in shifts do G.pos[i] += s end
	return moved
end

function RG.save()
	RG.avoidParked()
	-- Roblox scripts can hold at most 200,000 characters, so the map is split into parts
	local folder = game.ReplicatedStorage:FindFirstChild("Traffic") or Instance.new("Folder")
	folder.Name = "Traffic"
	folder.Parent = game.ReplicatedStorage
	local function module(name, body)
		local mod = folder:FindFirstChild(name) or Instance.new("ModuleScript")
		mod.Name = name
		mod.Source = "-- GENERATED by ServerStorage.DevTools.RoadGraphBuilder - don't edit by hand.\n" .. body
		mod.Parent = folder
		return #mod.Source
	end
	local total = 0
	-- positions (x, y, z per node), split into chunks
	local CHUNK = 3000
	local chunks = 0
	for start = 1, #G.pos, CHUNK do
		chunks += 1
		local buf = {}
		for i = start, math.min(#G.pos, start + CHUNK - 1) do
			local v = G.pos[i]
			table.insert(buf, string.format("%.1f,%.2f,%.1f", v.X, v.Y, v.Z))
		end
		total += module("RoadGraph_P" .. chunks, "return {" .. table.concat(buf, ",") .. "}\n")
	end
	-- links, also split (with the mountain roads the map outgrew one script)
	local NCH = 12000
	local nChunks = 0
	for start = 1, #G.pos, NCH do
		nChunks += 1
		local buf = {}
		for i = start, math.min(#G.pos, start + NCH - 1) do table.insert(buf, "{" .. table.concat(G.nxt[i], ",") .. "}") end
		total += module("RoadGraph_N" .. nChunks, "return {" .. table.concat(buf, ",") .. "}\n")
	end
	local sb, cb, kb = {}, {}, {}
	for i in G.pos do table.insert(sb, tostring(G.limit[i] or 30)) end
	for i, v in G.ctrl do table.insert(cb, string.format("[%d]=%q", i, v)) end
	for i, v in G.kind do table.insert(kb, string.format("[%d]=%q", i, v)) end
	total += module("RoadGraph_XS", "return {" .. table.concat(sb, ",") .. "}\n")
	total += module("RoadGraph_X", "return { c = {" .. table.concat(cb, ",") .. "}, k = {" .. table.concat(kb, ",") .. "} }\n")
	local oldN = folder:FindFirstChild("RoadGraph_N") if oldN then oldN:Destroy() end
	-- the module other scripts require
	total += module("RoadGraph", ([==[
-- RoadGraph: the lane map for AI traffic.
--   pos[i]  = Vector3 of node i (on the road surface)      nxt[i] = list of nodes that come after i (lanes are one-way)
--   limit[i] = speed limit there                            ctrl[i] = "G" give way, "S" stop line, "L:<path>" traffic light
--   kind[i] = "ring" (roundabout), "junction"/"enter"/"exit" (turn paths), "uturn" (turning circle), or nil
local folder = script.Parent
local raw = {}
for c = 1, %d do
	for _, v in require(folder:WaitForChild("RoadGraph_P" .. c)) do table.insert(raw, v) end
end
local pos = {}
for i = 1, #raw / 3 do pos[i] = Vector3.new(raw[i * 3 - 2], raw[i * 3 - 1], raw[i * 3]) end
local fixMod = folder:FindFirstChild("RoadGraph_Fix")
if fixMod then
	local cell = {}
	for _, f in require(fixMod) do cell[math.floor(f.from.X) .. "," .. math.floor(f.from.Z)] = f end
	for i, p in pos do
		local f = cell[math.floor(p.X) .. "," .. math.floor(p.Z)]
		if f and (p - f.from).Magnitude < 0.1 then pos[i] = f.to end
	end
end
local x = require(folder:WaitForChild("RoadGraph_X"))
local nxt = {}
for c = 1, %d do
	for _, v in require(folder:WaitForChild("RoadGraph_N" .. c)) do table.insert(nxt, v) end
end
return { pos = pos, nxt = nxt, limit = require(folder:WaitForChild("RoadGraph_XS")), ctrl = x.c, kind = x.k, count = #pos }
]==]):format(chunks, nChunks))
	-- remove leftover chunks from an older, bigger map
	for _, c in folder:GetChildren() do
		local n = tonumber(c.Name:match("^RoadGraph_P(%d+)$"))
		if n and n > chunks then c:Destroy() end
		local m2 = tonumber(c.Name:match("^RoadGraph_N(%d+)$"))
		if m2 and m2 > nChunks then c:Destroy() end
	end
	return total
end

return RG
