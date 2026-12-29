-- RouteFinder: the quickest way along the roads from A to B (for the GPS line on the minimap).
--   R.find(fromPos, fromLook, toPos) -> { Vector3, ... } (points along the route, starting at you) or nil
-- How it works:
--   * The main part follows the AI lane map (RoadGraph): lanes are one-way and keep left, so the route uses the
--     right side of the road and real junction turns. Cost = time (length / speed limit), so faster roads win.
--   * Getting from you to the lane map (back lanes, car parks, the depot yard...) and from the lane map to the
--     place you're going uses a grid made from the road surfaces (ReplicatedStorage.MiniMapRoads), so the line
--     always follows roads and never cuts through buildings.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RG = require(script.Parent:WaitForChild("RoadGraph"))
local POS, NXT, LIMIT = RG.pos, RG.nxt, RG.limit
local V = Vector3.new
local R = {}

---------------------------------------------------------------- small binary heap
local function push(h, item, f)
	local n = #h + 1
	h[n] = { item, f }
	while n > 1 do
		local p = n // 2
		if h[p][2] <= h[n][2] then break end
		h[p], h[n] = h[n], h[p]
		n = p
	end
end
local function pop(h)
	local top = h[1]
	local last = table.remove(h)
	if #h > 0 then
		h[1] = last
		local n = 1
		while true do
			local l, r, m = n * 2, n * 2 + 1, n
			if h[l] and h[l][2] < h[m][2] then m = l end
			if h[r] and h[r][2] < h[m][2] then m = r end
			if m == n then break end
			h[m], h[n] = h[n], h[m]
			n = m
		end
	end
	return top
end

---------------------------------------------------------------- lane nodes near a point
local CELL = 40
local grid = {}
for i = 1, RG.count do
	local p = POS[i]
	local k = math.floor(p.X / CELL) .. "," .. math.floor(p.Z / CELL)
	grid[k] = grid[k] or {}
	table.insert(grid[k], i)
end
local function laneDir(i)
	-- (where two road pieces meet, a lane's last point and the next lane's first point sit on the same spot:
	-- look a few points further on for the real direction)
	local n, hops = i, 0
	while hops < 4 do
		n = NXT[n] and NXT[n][1]
		if not n then return nil end
		local d = V(POS[n].X - POS[i].X, 0, POS[n].Z - POS[i].Z)
		if d.Magnitude > 0.1 then return d.Unit end
		hops += 1
	end
	return nil
end
-- nearest node; with `look`, prefer lanes going the way you face
local function nearest(p, look, maxR)
	local best, bs
	local cx, cz = math.floor(p.X / CELL), math.floor(p.Z / CELL)
	local r = math.ceil((maxR or 60) / CELL)
	for dx = -r, r do for dz = -r, r do
		for _, i in grid[(cx + dx) .. "," .. (cz + dz)] or {} do
			local q = POS[i]
			local d = V(q.X - p.X, 0, q.Z - p.Z).Magnitude
			if math.abs(q.Y - p.Y) < 12 and d < (maxR or 60) and NXT[i] and #NXT[i] > 0 then
				local score = d
				if look then
					local dir = laneDir(i)
					if dir then score += (1 - dir:Dot(look)) * 12 end
					if V(q.X - p.X, 0, q.Z - p.Z):Dot(look) < -4 then score += 10 end
				end
				if not bs or score < bs then best, bs = i, score end
			end
		end
	end end
	return best, bs
end
R.nearest = nearest

---------------------------------------------------------------- road-surface grid
local G = 4 -- grid cell size (studs)
local OFF = 4096
local roadY, roadY2, roadY3 = nil, nil, nil -- [key] = surface height (roadY2/3: other heights, e.g. a bridge above or
-- mountain roads that pass over each other on the switchbacks)
local nodesAt = {} -- [key] = { lane nodes in that cell }
local building = false
local function key(ix, iz) return (ix + OFF) * 8192 + (iz + OFF) end
local function cellOf(p) return math.floor(p.X / G), math.floor(p.Z / G) end

local function addCell(ix, iz, y)
	local k = key(ix, iz)
	local y1 = roadY[k]
	if not y1 then roadY[k] = y return end
	if math.abs(y1 - y) <= 4 then
		if y > y1 then roadY[k] = y end
		return
	end
	local y2 = roadY2[k]
	if not y2 then roadY2[k] = y return end
	if math.abs(y2 - y) <= 4 then
		if y > y2 then roadY2[k] = y end
		return
	end
	local y3 = roadY3[k]
	if not y3 or (math.abs(y3 - y) <= 4 and y > y3) then roadY3[k] = y end
end

function R.buildGrid()
	if roadY or building then return end
	building = true
	local ry, ry2, ry3 = {}, {}, {}
	roadY, roadY2, roadY3 = ry, ry2, ry3
	local roads = ReplicatedStorage:WaitForChild("MiniMapRoads", 30)
	local count = 0
	-- (25 Nov, smoother) work in small slices of at most ~3 ms a frame, so building the grid never stutters
	local slice = os.clock()
	if roads then
		local forestDraw = roads:FindFirstChild("Forest")
		for _, p in roads:GetDescendants() do
			if p:IsA("BasePart") and not (forestDraw and p:IsDescendantOf(forestDraw)) then
				local cf, s = p.CFrame, p.Size
				local cyl = p:IsA("Part") and p.Shape == Enum.PartType.Cylinder
				local top = p.Position.Y + (cyl and s.X or s.Y) / 2 * math.abs(cyl and cf.RightVector.Y or cf.UpVector.Y)
				-- axis-aligned box around the part, then test each cell centre
				local hx, hz
				if cyl then
					local r = math.min(s.Y, s.Z) / 2
					hx, hz = r, r
				else
					local ax, az = cf.RightVector * s.X / 2, cf.LookVector * s.Z / 2
					hx = math.abs(ax.X) + math.abs(az.X)
					hz = math.abs(ax.Z) + math.abs(az.Z)
				end
				local x0, x1 = math.floor((p.Position.X - hx) / G), math.floor((p.Position.X + hx) / G)
				local z0, z1 = math.floor((p.Position.Z - hz) / G), math.floor((p.Position.Z + hz) / G)
				for ix = x0, x1 do
					for iz = z0, z1 do
						local c = V((ix + 0.5) * G, p.Position.Y, (iz + 0.5) * G)
						local inside
						if cyl then
							inside = V(c.X - p.Position.X, 0, c.Z - p.Position.Z).Magnitude <= math.min(s.Y, s.Z) / 2 + 0.5
						else
							local l = cf:PointToObjectSpace(c)
							inside = math.abs(l.X) <= s.X / 2 + 0.5 and math.abs(l.Z) <= s.Z / 2 + 0.5
						end
						if inside then addCell(ix, iz, top) end
					end
				end
				count += 1
				if os.clock() - slice > 0.003 then task.wait(); slice = os.clock() end
			end
		end
	end
	-- lane nodes, by cell
	for i = 1, RG.count do
		if NXT[i] and #NXT[i] > 0 then
			local ix, iz = cellOf(POS[i])
			local k = key(ix, iz)
			nodesAt[k] = nodesAt[k] or {}
			table.insert(nodesAt[k], i)
		end
	end
	building = false
end

local function heightAt(k, y)
	local y1, y2, y3 = roadY[k], roadY2[k], roadY3[k]
	if y1 and math.abs(y1 - y) <= 3 then return y1 end
	if y2 and math.abs(y2 - y) <= 3 then return y2 end
	if y3 and math.abs(y3 - y) <= 3 then return y3 end
	return nil
end
-- the road cell to start from (the cell itself, or the nearest road cell close by)
local function startCell(p, maxR)
	local ix, iz = cellOf(p)
	local best, bd, by
	local r = math.ceil(maxR / G)
	for dx = -r, r do for dz = -r, r do
		local k = key(ix + dx, iz + dz)
		-- the point may be a little above the road (a job zone, a car's seat): look a few studs down too
		local y = heightAt(k, p.Y) or heightAt(k, p.Y - 2) or heightAt(k, p.Y - 4) or heightAt(k, p.Y - 6)
		if y then
			local d = dx * dx + dz * dz
			if not bd or d < bd then best, bd, by = { ix + dx, iz + dz }, d, y end
		end
	end end
	return best, by
end

-- Search the road grid outwards from p. Returns { [node] = { cost = studs, path = {points from p to the node} } }
local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
local function gridSearch(p, maxDist, wantNodes)
	local sc, sy = startCell(p, 40)
	if not sc then return nil end
	local sk = key(sc[1], sc[2])
	local dist, came, cellXY = { [sk] = 0 }, {}, { [sk] = { sc[1], sc[2], sy } }
	local open = {}
	push(open, sk, 0)
	local found, nFound, firstAt = {}, 0, nil
	while #open > 0 do
		local e = pop(open)
		local k, d = e[1], e[2]
		if d <= dist[k] then
			if firstAt and d > firstAt + 80 then break end
			if d > maxDist then break end
			local c = cellXY[k]
			for _, i in nodesAt[k] or {} do
				if not found[i] and math.abs(POS[i].Y - c[3]) < 4 then
					found[i] = { cost = d, cell = k }
					nFound += 1
					firstAt = firstAt or d
				end
			end
			if nFound >= wantNodes then break end
			for _, dd in DIRS do
				local nx, nz = c[1] + dd[1], c[2] + dd[2]
				local nk = key(nx, nz)
				local ny = heightAt(nk, c[3])
				if ny then
					-- diagonal steps only when both side cells are road too (no corner cutting)
					local ok = true
					if dd[1] ~= 0 and dd[2] ~= 0 then
						ok = heightAt(key(c[1] + dd[1], c[2]), c[3]) ~= nil and heightAt(key(c[1], c[2] + dd[2]), c[3]) ~= nil
					end
					if ok then
						local nd = d + G * ((dd[1] ~= 0 and dd[2] ~= 0) and 1.414 or 1)
						if not dist[nk] or nd < dist[nk] then
							dist[nk] = nd
							came[nk] = k
							cellXY[nk] = { nx, nz, ny }
							push(open, nk, nd)
						end
					end
				end
			end
		end
	end
	-- turn each found node's cell chain into points (from p towards the node)
	for i, f in found do
		local chain = {}
		local k = f.cell
		while k do
			local c = cellXY[k]
			table.insert(chain, 1, V((c[1] + 0.5) * G, c[3], (c[2] + 0.5) * G))
			k = came[k]
		end
		f.path = chain
	end
	return found
end

-- straighten a chain of grid points: skip ahead while the straight line stays on the road
local function onRoad(a, b)
	local d = V(b.X - a.X, 0, b.Z - a.Z)
	local steps = math.ceil(d.Magnitude / 1.5)
	for s = 1, steps - 1 do
		local q = a + (b - a) * (s / steps)
		local ix, iz = cellOf(q)
		if not heightAt(key(ix, iz), q.Y) then return false end
	end
	return true
end
local function straighten(pts)
	if #pts < 3 then return pts end
	local out = { pts[1] }
	local i = 1
	while i < #pts do
		local j = #pts
		while j > i + 1 and not onRoad(pts[i], pts[j]) do j -= 1 end
		table.insert(out, pts[j])
		i = j
	end
	return out
end

---------------------------------------------------------------- the route
local MAX_SPEED = 120
local GRID_SPEED = 15 -- how fast we reckon you drive on bits without lanes (car parks, back lanes)
function R.findTown(from, look, to)
	look = look and V(look.X, 0, look.Z)
	look = look and look.Magnitude > 0.01 and look.Unit or nil
	if not roadY then task.spawn(R.buildGrid) end
	local gridReady = roadY ~= nil and not building

	-- where we can join the lane map
	local starts = {} -- node -> { cost (seconds), path (points before the node) }
	local onLane, laneScore = nearest(from, look, 14)
	if onLane and laneScore < 12 then
		starts[onLane] = { cost = 0, path = {} } -- already driving on a lane road
	elseif gridReady then
		local found = gridSearch(from, 700, 12)
		for i, f in found or {} do
			local pen = 0
			local dir = laneDir(i)
			if dir and look then pen = (1 - dir:Dot(look)) * 2 end
			starts[i] = { cost = f.cost / GRID_SPEED + pen, path = f.path }
		end
	end
	if not next(starts) then
		-- (3 Dec) the spawn plaza and other big open spots are far from a lane: look further rather than give up
		-- (giving up drew only a short straight stub on the minimap)
		local s = nearest(from, look, 70) or nearest(from, nil, 450)
		if not s then return nil end
		starts[s] = { cost = 0, path = {} }
	end

	-- where we can leave it
	local goals = {}
	local gn = nearest(to, nil, 12)
	if gn then goals[gn] = { cost = 0, path = {} } end
	if gridReady then
		local found = gridSearch(to, 600, 8) -- long driveways (the Parcel Depot yard is ~230 studs from Main Road)
		for i, f in found or {} do
			if not goals[i] then goals[i] = { cost = f.cost / GRID_SPEED, path = f.path } end
		end
	end
	if not next(goals) then
		local g = nearest(to, nil, 90) or nearest(to, nil, 450)
		if not g then return nil end
		goals[g] = { cost = 0, path = {} }
	end

	-- A* over the lanes, from any start to any goal (GOAL = a virtual end point)
	local GOAL = -1
	local cost, came, open = {}, {}, {}
	for i, s in starts do
		cost[i] = s.cost
		push(open, i, s.cost + (POS[i] - to).Magnitude / MAX_SPEED)
	end
	local steps = 0
	local reached
	while #open > 0 do
		local e = pop(open)
		local i = e[1]
		if i == GOAL then reached = true break end
		steps += 1
		if steps > 150000 then break end -- (28 Nov) was 30000: far mountain spots ran out of steps
		local ci = cost[i]
		if goals[i] then
			local c = ci + goals[i].cost
			if not cost[GOAL] or c < cost[GOAL] then
				cost[GOAL] = c
				came[GOAL] = i
				push(open, GOAL, c)
			end
		end
		for _, j in NXT[i] or {} do
			local d = (POS[j] - POS[i]).Magnitude
			local c = ci + d / math.max(LIMIT[j] or 40, 15)
			if not cost[j] or c < cost[j] then
				cost[j] = c
				came[j] = i
				push(open, j, c + (POS[j] - to).Magnitude / MAX_SPEED)
			end
		end
	end
	if not reached then return nil end

	-- put it together: road from you -> lanes -> road to the place
	local last = came[GOAL]
	local lane = {}
	local n = last
	while n do
		table.insert(lane, 1, n)
		n = came[n]
	end
	local pts = {}
	local first = starts[lane[1]]
	local before = { from }
	for _, q in first.path do table.insert(before, q) end
	table.insert(before, POS[lane[1]])
	for _, q in straighten(before) do table.insert(pts, q) end
	for k = 2, #lane do table.insert(pts, POS[lane[k]]) end
	local tail = goals[last].path
	if #tail > 0 then
		local after = { POS[last] }
		for k = #tail, 1, -1 do table.insert(after, tail[k]) end
		local st = straighten(after)
		for k = 2, #st do table.insert(pts, st[k]) end
	end
	return pts
end

-- (round 49) the road point nearest to a spot on the big map (height ignored: the map only knows X and Z)
function R.snapTown(p)
	local cx, cz = math.floor(p.X / CELL), math.floor(p.Z / CELL)
	for _, maxR in { 60, 160, 400, 1000 } do
		local best, bd
		local r = math.ceil(maxR / CELL)
		for dx = -r, r do for dz = -r, r do
			for _, i in grid[(cx + dx) .. "," .. (cz + dz)] or {} do
				local q = POS[i]
				local d = V(q.X - p.X, 0, q.Z - p.Z).Magnitude
				if d < maxR and NXT[i] and #NXT[i] > 0 and (not bd or d < bd) then best, bd = i, d end
			end
		end end
		if best then return POS[best] end
	end
	return nil
end


---------------------------------------------------------------- (27 Nov) Timberline Forest
-- The forest has no AI lanes, so routes there use ForestRoads; the two networks meet where the Forest Link
-- road joins Main Road (FR.GATE). A trip from town into the forest = town GPS to the gate + forest route on.
local FR = require(script.Parent:WaitForChild("ForestRoads"))
local function join(a, b)
	if not a then return b end
	if not b then return a end
	for k = 2, #b do table.insert(a, b[k]) end
	return a
end
function R.find(from, look, to)
	local fIn, tIn = FR.isForest(from), FR.isForest(to)
	if not fIn and not tIn then return R.findTown(from, look, to) end
	if fIn and tIn then return FR.route(from, to) end
	if tIn then return join(R.findTown(from, look, FR.GATE), FR.route(FR.GATE, to)) end
	return join(FR.route(from, FR.GATE), R.findTown(FR.GATE, V(1, 0, 0), to))
end
function R.snap(p)
	if FR.isForest(p) then
		local q = FR.nearestPos(p, 1200)
		if q then return q end
	end
	return R.snapTown(p)
end

return R
