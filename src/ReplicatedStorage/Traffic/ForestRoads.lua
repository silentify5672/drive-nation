-- ForestRoads (27 Nov): GPS routes inside Timberline Forest and along the Forest Link road.
-- The town's GPS (RouteFinder) uses the AI lane map; the forest has no lanes (AI cars never go there), so this
-- module has its own road network (roads, dirt tracks and the 7 trails), made by the forest builder (Data, Edges).
--   FR.isForest(p)      -> true for places on the forest side of the highway, or on the Forest Link road
--   FR.route(a, b)      -> { Vector3 } along the forest roads from a to b (or nil)
--   FR.nearestPos(p, r) -> the road point nearest p (or nil)
--   FR.GATE             -> where the Forest Link road meets Main Road (the hand-over to the town GPS)
local D = require(script:WaitForChild("Data"))
local EDGES = require(script:WaitForChild("Edges"))
-- (28 Nov) Circuit Road (raceway): extra nodes and edges from the Extra module, joined onto the Forest Link
do
	local ex = script:FindFirstChild("Extra")
	if ex then
		local E = require(ex)
		local base = #D.x
		local nx, ny, nz = table.clone(D.x), table.clone(D.y), table.clone(D.z)
		for k = 1, #E.x do nx[base + k] = E.x[k] ny[base + k] = E.y[k] nz[base + k] = E.z[k] end
		if E.move then for id, p in pairs(E.move) do nx[id] = p[1] ny[id] = p[2] nz[id] = p[3] end end
		local drop = {}
		if E.remove then for k = 1, #E.remove, 2 do drop[E.remove[k] .. ":" .. E.remove[k + 1]] = true drop[E.remove[k + 1] .. ":" .. E.remove[k]] = true end end
		local ne = {}
		for k = 1, #EDGES, 3 do
			if not drop[EDGES[k] .. ":" .. EDGES[k + 1]] then ne[#ne + 1] = EDGES[k] ne[#ne + 1] = EDGES[k + 1] ne[#ne + 1] = EDGES[k + 2] end
		end
		for k = 1, #E.edges, 3 do
			local a2, b2 = E.edges[k], E.edges[k + 1]
			ne[#ne + 1] = a2 > 0 and base + a2 or -a2
			ne[#ne + 1] = b2 > 0 and base + b2 or -b2
			ne[#ne + 1] = E.edges[k + 2]
		end
		D = { x = nx, y = ny, z = nz, linkN = D.linkN, hwy = D.hwy }
		EDGES = ne
	end
end
local V = Vector3.new
local FR = {}
local X, Y, Z = D.x, D.y, D.z
local N = #X
FR.GATE = V(-7, 0.3, -1405)

local adj = table.create(N)
for i = 1, N do adj[i] = {} end
for k = 1, #EDGES, 3 do
	local i, j, c = EDGES[k], EDGES[k + 1], EDGES[k + 2]
	local a, b = adj[i], adj[j]
	a[#a + 1] = j a[#a + 1] = c
	b[#b + 1] = i b[#b + 1] = c
end

local CELL = 64
local grid = {}
for i = 1, N do
	local k = (X[i] // CELL) * 100000 + (Z[i] // CELL)
	local t = grid[k]
	if not t then t = {} grid[k] = t end
	t[#t + 1] = i
end
local function nearest(p, maxR)
	local cx, cz = p.X // CELL, p.Z // CELL
	local r = math.ceil(maxR / CELL)
	local best, bd = nil, maxR * maxR
	for dx = -r, r do for dz = -r, r do
		local t = grid[(cx + dx) * 100000 + (cz + dz)]
		if t then
			for _, i in t do
				local d = (X[i] - p.X) ^ 2 + (Z[i] - p.Z) ^ 2
				if d < bd then best, bd = i, d end
			end
		end
	end end
	return best, best and math.sqrt(bd)
end
FR.nearest = nearest
function FR.nearestPos(p, maxR)
	local i = nearest(p, maxR or 400)
	return i and V(X[i], Y[i], Z[i]) or nil
end

-- which side of the highway: the forest is outside the motorway loop (west and north of it)
local HW = {}
for _, q in D.hwy do table.insert(HW, Vector2.new(q[1], q[2])) end
local function side(p)
	local q = Vector2.new(p.X, p.Z)
	local best, bs = math.huge, 0
	for i = 1, #HW - 1 do
		local a, b = HW[i], HW[i + 1]
		local ab = b - a
		local t = (q - a):Dot(ab) / ab:Dot(ab)
		if i > 1 then t = math.max(t, 0) end
		if i < #HW - 1 then t = math.min(t, 1) end
		local d = (q - (a + ab * t)).Magnitude
		if d < best then best, bs = d, ab.X * (q - a).Y - ab.Y * (q - a).X end
	end
	return bs
end
local FOREST_SIGN = side(V(-5000, 0, -5000)) > 0
function FR.isForest(p)
	-- (28 Nov) the raceway and the Circuit Road (west of Rustvale) use this network too
	if p.X > -770 and p.X < 880 and p.Z < -2440 and p.Z > -4990 + 360 * math.clamp(p.X, 0, 880) / 880 then return true end
	-- (28 Nov, forest jobs) the Rustvale scrapyard gate: reached along Circuit Road (Extra has the Rustvale roads to it)
	if (Vector3.new(p.X - 2932, 0, p.Z + 3558)).Magnitude < 45 then return true end
	if (p.X < -1300 and p.Z < -900) or p.Z < -5150 then
		if (side(p) > 0) == FOREST_SIGN then return true end
	end
	-- on the Forest Link road itself (between Main Road and the bridge)
	local i, d = nearest(p, 26)
	if i and i <= D.linkN and d < 22 and (p - FR.GATE).Magnitude > 60 then return true end
	return false
end

-- A* along the forest roads
local function push(h, item, f)
	local n = #h + 1
	h[n] = { item, f }
	while n > 1 do
		local q = n // 2
		if h[q][2] <= h[n][2] then break end
		h[q], h[n] = h[n], h[q]
		n = q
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

function FR.route(a, b)
	local s = nearest(a, 400)
	local t = nearest(b, 2500)
	if not (s and t) then return nil end
	local tx, tz = X[t], Z[t]
	local cost, came, open = { [s] = 0 }, {}, {}
	push(open, s, 0)
	local found = false
	local steps = 0
	while #open > 0 do
		local i = pop(open)[1]
		if i == t then found = true break end
		steps += 1
		if steps > 40000 then break end
		local ci = cost[i]
		local nb = adj[i]
		for k = 1, #nb, 2 do
			local j = nb[k]
			local c = ci + nb[k + 1]
			if not cost[j] or c < cost[j] then
				cost[j] = c
				came[j] = i
				push(open, j, c + math.sqrt((X[j] - tx) ^ 2 + (Z[j] - tz) ^ 2) / 70 * 100)
			end
		end
	end
	if not found then return nil end
	local chain = {}
	local n = t
	while n do table.insert(chain, 1, n) n = came[n] end
	-- keep only the points where the road bends (fewer line pieces to draw)
	local function P(i) return V(X[i], Y[i], Z[i]) end
	local pts = { a }
	local lastKept = P(chain[1])
	table.insert(pts, lastKept)
	for k = 2, #chain - 1 do
		local p, nx = P(chain[k]), P(chain[k + 1])
		local d1, d2 = p - lastKept, nx - p
		if d1.Magnitude > 0.1 and d2.Magnitude > 0.1 and (d1.Unit:Dot(d2.Unit) < 0.996 or d1.Magnitude > 250) then
			table.insert(pts, p)
			lastKept = p
		end
	end
	if #chain > 1 then table.insert(pts, P(chain[#chain])) end
	table.insert(pts, b)
	return pts
end

return FR
