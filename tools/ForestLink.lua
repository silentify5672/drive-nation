-- Forest Link: road from the main road (by the Driving Centre) over the highway into Timberline Forest. Studio only (Luau).
-- Not part of ForestGen (changing ForestGen's roads would move the hills); this edits terrain locally.
local L = {}
local T = workspace.Terrain
local AIR = Enum.Material.Air
local OFF = 2

L.W = 28          -- ground road width (like Dealership Drive)
L.DW = 30         -- bridge deck width (like the flyovers)
L.TOP = 0.22      -- ground road top
L.H = 19          -- bridge deck top (highway at 0.2, so about 17 clear under the girders)
L.K = 0.0486      -- axis slope: the forest road's first stretch, extended east
L.S0X = -1868     -- west foot x
L.HALF_DECK = 80  -- flat deck each side of the highway centre
L.RAMP = 320      -- ramp length each side
L.SEG = 16        -- ramp segment length

local ASPH = Color3.fromRGB(55, 55, 60)
local CONC = Color3.fromRGB(190, 190, 186)
local WHITE = Color3.fromRGB(240, 240, 240)

local function V2(x, z) return Vector2.new(x, z) end
local function unit(x, z) local l = math.sqrt(x * x + z * z) return V2(x / l, z / l) end
local function smooth(t) if t <= 0 then return 0 elseif t >= 1 then return 1 end return t * t * (3 - 2 * t) end
local function zax(x) return -3300 + (x + 1700) * L.K end
L.zax = zax
local U = unit(1, L.K)               -- along the axis, east
local NS = unit(-L.K, 1)             -- normal, south side
local FOOT0 = V2(L.S0X, zax(L.S0X))
L.U, L.NS, L.FOOT0 = U, NS, FOOT0

local function segDist(p, a, b)
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
	return (p - (a + ab * t)).Magnitude, t
end
L.segDist = segDist

function L.at(s) return FOOT0 + U * s end

-- where the axis crosses the highway centre line (G.HWY)
function L.setup(G)
	L.G = G
	local best
	for i = 1, #G.HWY - 1 do
		local a, b = V2(G.HWY[i][1], G.HWY[i][2]), V2(G.HWY[i + 1][1], G.HWY[i + 1][2])
		local d = b - a
		local den = U.X * (-d.Y) - U.Y * (-d.X)
		if math.abs(den) > 1e-6 then
			local r = a - FOOT0
			local s = (r.X * (-d.Y) - r.Y * (-d.X)) / den
			local t = (U.X * r.Y - U.Y * r.X) / den
			if t >= 0 and t <= 1 and s > 0 then best = {s = s, a = a, b = b} end
		end
	end
	assert(best, "axis does not cross the highway")
	L.SC = best.s
	L.HWA, L.HWB = best.a, best.b
	L.S1 = L.SC - L.HALF_DECK
	L.S2 = L.SC + L.HALF_DECK
	L.SEND = L.S2 + L.RAMP
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Include rp.FilterDescendantsInstances = {T}
	local r = workspace:Raycast(Vector3.new(FOOT0.X, 200, FOOT0.Y), Vector3.new(0, -400, 0), rp)
	L.H0 = r and r.Position.Y or 1.1
	local Cd = V2(-970, zax(-970 - 220 * NS.X) + 220 * NS.Y)
	local Pfoot = Cd - NS * 220
	L.ARC2C, L.PFOOT = Cd, Pfoot
	L.PIECES = {
		{kind = "line", a = V2(-14, -1405), b = V2(-600, -1405)},
		{kind = "arc", c = V2(-600, -1555), r = 150, a0 = math.rad(90), a1 = math.rad(180)},
		{kind = "line", a = V2(-750, -1555), b = V2(-750, Cd.Y)},
		{kind = "arc", c = Cd, r = 220, a0 = 0, a1 = math.atan2(-NS.Y, -NS.X)},
		{kind = "line", a = Pfoot, b = L.at(L.SEND)},
	}
	local pts = {}
	for _, p in ipairs(L.PIECES) do
		if p.kind == "line" then
			local n = math.max(1, math.ceil((p.b - p.a).Magnitude / 4))
			for i = 0, n do pts[#pts + 1] = p.a:Lerp(p.b, i / n) end
		else
			local n = math.ceil(math.abs(p.a1 - p.a0) * p.r / 4)
			for i = 0, n do local a = p.a0 + (p.a1 - p.a0) * i / n pts[#pts + 1] = p.c + V2(math.cos(a), math.sin(a)) * p.r end
		end
	end
	L.GPTS = pts
	local R1 = G.ROADS[1].samples
	local n = #R1
	L.OLD = {}
	for i = n - 48, n do L.OLD[#L.OLD + 1] = V2(R1[i].x, R1[i].z) end
	for i = 1, #R1 do if R1[i].x > L.S0X - 6 then L.OLD[#L.OLD + 1] = V2(R1[i].x, R1[i].z) else break end end
	L.CONN_A = V2(R1[n - 48].x, R1[n - 48].z)
	L.JUNC = V2(-1895, zax(-1895))
	L.KEEP = {}
	for i = n - 140, n - 48 do L.KEEP[#L.KEEP + 1] = V2(R1[i].x, R1[i].z) end
	for i = 1, #R1 do if R1[i].x <= -2100 then break end if R1[i].x <= L.S0X - 6 then L.KEEP[#L.KEEP + 1] = V2(R1[i].x, R1[i].z) end end
	L.KEEPA, L.KEEPB = {}, {}
	for i = 1, #L.KEEP do if i <= 93 then L.KEEPA[#L.KEEPA + 1] = L.KEEP[i] else L.KEEPB[#L.KEEPB + 1] = L.KEEP[i] end end
	return L
end

function L.hs(s)
	if s <= L.S1 then return L.H0 + (L.H - L.H0) * smooth(s / L.S1)
	elseif s <= L.S2 then return L.H
	else return L.TOP + (L.H - L.TOP) * smooth((L.SEND - s) / (L.SEND - L.S2)) end
end

function L.hwyDist(p) return (segDist(p, L.HWA, L.HWB)) end

local function minDist(p, list)
	local best = 1e9
	for i = 1, #list - 1 do
		local d = segDist(p, list[i], list[i + 1])
		if d < best then best = d end
	end
	return best
end
L.minDist = minDist

function L.axisCoords(p)
	local r = p - FOOT0
	return r:Dot(U), r:Dot(NS)
end

function L.linkDist(p)
	local d = minDist(p, L.GPTS)
	local s, lat = L.axisCoords(p)
	if s >= 0 and s <= L.SEND then d = math.min(d, math.abs(lat)) end
	return d
end

function L.keepDist(p) return math.min(minDist(p, L.KEEPA), minDist(p, L.KEEPB)) end
function L.connDist(p) return (segDist(p, L.CONN_A, L.JUNC)) end

local function part(parent, name, size, cf, mat, col, coll)
	local p = Instance.new("Part")
	p.Name = name p.Size = size p.CFrame = cf p.Anchored = true
	p.Material = mat p.Color = col
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = coll ~= false
	if coll == false then p.CanQuery = false p.CanTouch = false p.CastShadow = false end
	p.Parent = parent
	return p
end

local function groundSeg(m, a, b, ext, lines)
	local len = (b - a).Magnitude
	local mid = (a + b) / 2
	local cf = CFrame.lookAt(Vector3.new(mid.X, L.TOP - 0.5, mid.Y), Vector3.new(b.X, L.TOP - 0.5, b.Y))
	part(m, "Surface", Vector3.new(L.W, 1, len + ext), cf, Enum.Material.Asphalt, ASPH)
	if lines then
		for _, sx in ipairs({-13, 13}) do
			part(m, "EdgeLine", Vector3.new(0.4, 0.05, len + ext), cf * CFrame.new(sx, 0.525, 0), Enum.Material.SmoothPlastic, WHITE, false)
		end
	end
end

function L.buildGround(m)
	for _, p in ipairs(L.PIECES) do
		if p.kind == "line" then
			groundSeg(m, p.a, p.b, 0, true)
		else
			local n = math.ceil(math.abs(p.a1 - p.a0) * p.r / 8)
			for i = 0, n - 1 do
				local a0 = p.a0 + (p.a1 - p.a0) * i / n
				local a1 = p.a0 + (p.a1 - p.a0) * (i + 1) / n
				local A = p.c + V2(math.cos(a0), math.sin(a0)) * p.r
				local B = p.c + V2(math.cos(a1), math.sin(a1)) * p.r
				groundSeg(m, A, B, 1.0, false)
				for _, off in ipairs({-13, 13}) do
					local rr = p.r + off
					local EA = p.c + V2(math.cos(a0), math.sin(a0)) * rr
					local EB = p.c + V2(math.cos(a1), math.sin(a1)) * rr
					local len = (EB - EA).Magnitude
					local mid = (EA + EB) / 2
					part(m, "EdgeLine", Vector3.new(0.4, 0.05, len + 0.3), CFrame.lookAt(Vector3.new(mid.X, L.TOP + 0.025, mid.Y), Vector3.new(EB.X, L.TOP + 0.025, EB.Y)), Enum.Material.SmoothPlastic, WHITE, false)
				end
			end
		end
	end
	local pts = L.GPTS
	local acc, nextD = 0, 20
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local l = (b - a).Magnitude
		while acc + l >= nextD do
			local t = (nextD - acc) / l
			local p = a:Lerp(b, t)
			local d = (b - a).Unit
			part(m, "CentreDash", Vector3.new(0.5, 0.05, 6), CFrame.lookAt(Vector3.new(p.X, L.TOP + 0.025, p.Y), Vector3.new(p.X + d.X, L.TOP + 0.025, p.Y + d.Y)), Enum.Material.SmoothPlastic, WHITE, false)
			nextD += 12
		end
		acc += l
	end
	for k = 0, 5 do
		part(m, "GiveWay_Link", Vector3.new(0.6, 0.05, 1.4), CFrame.new(-15.5, L.TOP + 0.025, -1417 + k * 2.5), Enum.Material.SmoothPlastic, WHITE, false)
	end
end

local function p3(s) local q = L.at(s) return Vector3.new(q.X, L.hs(s), q.Y) end
L.p3 = p3

local rpG = RaycastParams.new()
rpG.FilterType = Enum.RaycastFilterType.Exclude

function L.buildBridge(m)
	rpG.FilterDescendantsInstances = {m, workspace.Timberline.Nature}
	local n = math.ceil(L.SEND / L.SEG)
	local ds = L.SEND / n
	for i = 0, n - 1 do
		local sa, sb = i * ds, (i + 1) * ds
		local A, B = p3(sa), p3(sb)
		local mid = (A + B) / 2
		local len = (B - A).Magnitude
		local cfTop = CFrame.lookAt(mid, B)
		local hm = L.hs((sa + sb) / 2)
		local g = workspace:Raycast(Vector3.new(mid.X, hm - 2.2, mid.Z), Vector3.new(0, -60, 0), rpG)
		local gy = g and g.Position.Y or 0
		local lift = hm - gy
		part(m, "RampDeck", Vector3.new(L.DW, 1.6, len + 0.3), cfTop * CFrame.new(0, -0.8, 0), Enum.Material.Asphalt, ASPH)
		for _, sx in ipairs({-13, 13}) do
			part(m, "RampLine", Vector3.new(0.4, 0.05, len + 0.3), cfTop * CFrame.new(sx, 0.025, 0), Enum.Material.SmoothPlastic, WHITE, false)
		end
		if lift > 1.4 then
			for _, sx in ipairs({-14.6, 14.6}) do
				part(m, "Parapet", Vector3.new(0.8, 2.6, len + 0.3), cfTop * CFrame.new(sx, 1.3, 0), Enum.Material.Concrete, CONC)
			end
		end
		if lift > 6.5 then
			part(m, "Girder", Vector3.new(20, 2.2, len + 0.3), cfTop * CFrame.new(0, -1.6 - 1.1, 0), Enum.Material.Concrete, CONC)
		elseif lift > 1.5 then
			local fh = lift - 1.6 + 2.5
			part(m, "RampFill", Vector3.new(L.DW - 0.2, fh, len + 0.3), cfTop * CFrame.new(0, -1.6 - fh / 2, 0), Enum.Material.Concrete, CONC)
		end
	end
	local s = 40
	while s < L.SEND do
		local h = L.hs(s)
		local q = L.at(s)
		local g = workspace:Raycast(Vector3.new(q.X, h - 4.5, q.Y), Vector3.new(0, -60, 0), rpG)
		local gy = g and g.Position.Y or 0
		if h - gy > 6.5 and L.hwyDist(q) > 58 then
			local topY = h - 1.6 - 2.2 - 1.4
			local ph = topY - gy + 1
			if ph > 1 then
				local dir = Vector3.new(U.X, 0, U.Y)
				local base = CFrame.lookAt(Vector3.new(q.X, 0, q.Y), Vector3.new(q.X, 0, q.Y) + dir)
				part(m, "Pillar", Vector3.new(4.2, ph, 4.2), base + Vector3.new(0, gy - 1 + ph / 2, 0), Enum.Material.Concrete, CONC)
				part(m, "PillarCap", Vector3.new(18, 1.4, 3.6), base + Vector3.new(0, topY + 0.7, 0), Enum.Material.Concrete, CONC)
			end
		end
		s += 40
	end
	local sd = 8
	while sd < L.SEND - 4 do
		local A, B = p3(sd - 3), p3(sd + 3)
		part(m, "RampDash", Vector3.new(0.5, 0.05, 6), CFrame.lookAt((A + B) / 2, B) * CFrame.new(0, 0.025, 0), Enum.Material.SmoothPlastic, WHITE, false)
		sd += 12
	end
end

-- is the old map's flat floor (Baseplate tiles at y 0) under this spot? Only there may low ground be removed.
local rpTile = RaycastParams.new()
rpTile.FilterType = Enum.RaycastFilterType.Include
rpTile.FilterDescendantsInstances = {workspace.Baseplate}
function L.tileAt(x, z)
	local r = workspace:Raycast(Vector3.new(x, 20, z), Vector3.new(0, -40, 0), rpTile)
	return r ~= nil and math.abs(r.Position.Y) < 0.6
end

L.Y0, L.Y1 = -8, 40 -- height range editBox works in (set L.Y1 higher for hills)
function L.editBox(x0, x1, z0, z1, fn)
	x0, z0 = math.floor(x0 / 4) * 4, math.floor(z0 / 4) * 4
	x1, z1 = math.ceil(x1 / 4) * 4, math.ceil(z1 / 4) * 4
	local changed = 0
	for bx = x0, x1 - 1, 128 do
		for bz = z0, z1 - 1, 128 do
			local ex, ez = math.min(bx + 128, x1), math.min(bz + 128, z1)
			local region = Region3.new(Vector3.new(bx, L.Y0, bz), Vector3.new(ex, L.Y1, ez))
			local mats, occs = T:ReadVoxels(region, 4)
			local sx, sy, sz = mats.Size.X, mats.Size.Y, mats.Size.Z
			local dirty = false
			for i = 1, sx do
				local cx = bx + (i - 1) * 4 + 2
				for k = 1, sz do
					local cz = bz + (k - 1) * 4 + 2
					local top, topMat, hasWater = nil, nil, false
					for j = sy, 1, -1 do
						local m = mats[i][j][k]
						if m == Enum.Material.Water then hasWater = true end
						if m ~= AIR and m ~= Enum.Material.Water and occs[i][j][k] > 0 then
							top = L.Y0 + (j - 1) * 4 + 4 * occs[i][j][k] + OFF
							topMat = m
							break
						end
					end
					if not top and not hasWater then top, topMat = 0, Enum.Material.Grass end -- bare floor (no terrain): treat as ground at 0
					local capped = top and top >= L.Y1 - 0.5
					if top and not hasWater and not capped then
						local nh, nm = fn(cx, cz, top, topMat)
						if nh or nm then
							nh = nh or top
							nm = nm or topMat
							local hh = nh - OFF
							for j = 1, sy do
								local yb = L.Y0 + (j - 1) * 4
								local o = math.clamp((hh - yb) / 4, 0, 1)
								if nh <= 0.4 and L.tileAt(cx, cz) then o = 0 end
								if o > 0 then
									mats[i][j][k] = ((hh - yb) > 10) and Enum.Material.Ground or nm
									occs[i][j][k] = o
								else
									mats[i][j][k] = AIR
									occs[i][j][k] = 0
								end
							end
							dirty = true
							changed += 1
						end
					end
				end
			end
			if dirty then
				T:FillRegion(region, 4, AIR)
				T:WriteVoxels(region, 4, mats, occs)
			end
		end
	end
	if changed > 0 then task.wait(0.15) end -- let the new ground settle before anything measures it
	return changed
end

function L.terrain(shoulderMat)
	local stats = {}
	stats.deck = L.editBox(L.S0X - 20, L.at(L.SEND).X + 40, -3360, -3200, function(x, z, h)
		local s, lat = L.axisCoords(V2(x, z))
		if s >= 2.5 and s <= L.SEND - 2.5 and math.abs(lat) < 15.5 then
			local lim = L.hs(math.clamp(s, 0, L.SEND)) - 2.2
			if h > lim then return lim end
		end
	end)
	local function groundCut(x, z, h)
		local p = V2(x, z)
		local d = minDist(p, L.GPTS)
		local s, lat = L.axisCoords(p)
		if s >= L.SEND - 60 and s <= L.SEND and math.abs(lat) < d then d = math.abs(lat) end
		if d < 14.5 then
			if h > 0.4 then return 0 end
		elseif d < 30 then
			local want = 0.4 + (h - 0.4) * smooth((d - 14.5) / 15.5)
			if h > want + 0.05 then return want end
		end
	end
	stats.east = L.editBox(-1120, -700, -3320, -1380, groundCut)
	stats.east2 = L.editBox(-700, -10, -1460, -1350, groundCut)
	local function nearOld(p) return minDist(p, L.OLD) < 19 end
	local function nearKeep(p) return L.keepDist(p) < 19 or L.connDist(p) < 19 end
	stats.grass = L.editBox(-1960, -1660, -3660, -3260, function(x, z, h, m)
		local p = V2(x, z)
		if nearOld(p) and not nearKeep(p) and m ~= Enum.Material.Grass and m ~= Enum.Material.LeafyGrass then
			return nil, Enum.Material.Grass
		end
	end)
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Include rp.FilterDescendantsInstances = {T}
	local ha = workspace:Raycast(Vector3.new(L.CONN_A.X, 200, L.CONN_A.Y), Vector3.new(0, -400, 0), rp).Position.Y
	local hb = workspace:Raycast(Vector3.new(L.JUNC.X, 200, L.JUNC.Y), Vector3.new(0, -400, 0), rp).Position.Y
	stats.ha, stats.hb = ha, hb
	stats.conn = L.editBox(-1945, -1855, -3640, -3300, function(x, z, h, m)
		local p = V2(x, z)
		local d, t = segDist(p, L.CONN_A, L.JUNC)
		local hr = ha + (hb - ha) * t
		if t <= 0 or t >= 1 then
			if d > 30 then return end
			if L.keepDist(p) < 19 then return end
		end
		if d < 13 then return hr, Enum.Material.Asphalt
		elseif d < 17 then return hr, shoulderMat
		elseif d < 30 then
			local w = smooth((d - 17) / 13)
			local nh = hr + (h - hr) * w
			local nm
			if (m == Enum.Material.Asphalt or m == shoulderMat) and L.keepDist(p) >= 19 then nm = Enum.Material.Grass end
			if math.abs(nh - h) > 0.05 or nm then return nh, nm end
		end
	end)
	return stats
end

function L.clearNature()
	local removed = 0
	for _, cell in ipairs(workspace.Timberline.Nature:GetChildren()) do
		for _, grp in ipairs(cell:GetChildren()) do
			for _, p in ipairs(grp:GetChildren()) do
				if p:IsA("BasePart") then
					local q = V2(p.Position.X, p.Position.Z)
					local r = (grp.Name == "Trees") and 24 or 18
					if L.linkDist(q) < r or L.connDist(q) < r - 4 then p:Destroy() removed += 1 end
				end
			end
		end
	end
	return removed
end

function L.fixLines()
	local removed, added = 0, 0
	local RL = workspace.Timberline.RoadLines
	for _, d in ipairs(RL:GetDescendants()) do
		if d:IsA("BasePart") then
			local q = V2(d.Position.X, d.Position.Z)
			if (minDist(q, L.OLD) < 14 and L.keepDist(q) > 14 and L.connDist(q) > 14) or L.linkDist(q) < 16 then d:Destroy() removed += 1 end
		end
	end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Include rp.FilterDescendantsInstances = {T}
	local len = (L.JUNC - L.CONN_A).Magnitude
	local dir = (L.JUNC - L.CONN_A).Unit
	local model = RL:FindFirstChild("-4_-7")
	local d = 10
	while d < len - 20 do
		local q = L.CONN_A + dir * d
		local r = workspace:Raycast(Vector3.new(q.X, 200, q.Y), Vector3.new(0, -400, 0), rp)
		if r then
			local p = Instance.new("Part")
			p.Name = "Dash" p.Size = Vector3.new(0.6, 0.12, 8) p.Anchored = true
			p.Material = Enum.Material.SmoothPlastic p.Color = Color3.fromRGB(235, 235, 225)
			p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
			p.CFrame = CFrame.lookAt(r.Position + Vector3.new(0, 0.04, 0), r.Position + Vector3.new(dir.X, 0.04, dir.Y))
			p.Parent = model
			added += 1
		end
		d += 20
	end
	return removed, added
end

function L.moveSign()
	local sign
	for _, s in ipairs(workspace.Timberline.Signs:GetChildren()) do
		if s.Name == "Sign_TIMBERLINEFOREST" then
			local cf = s:GetBoundingBox()
			if (V2(cf.X, cf.Z) - V2(-1760, -3270)).Magnitude < 60 then sign = s end
		end
	end
	if not sign then return "not found" end
	local board = sign:FindFirstChild("Board")
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Include rp.FilterDescendantsInstances = {T, workspace.Baseplate}
	local g0 = workspace:Raycast(board.Position + Vector3.new(0, 50, 0), Vector3.new(0, -120, 0), rp)
	local above = board.Position.Y - (g0 and g0.Position.Y or 0)
	local q = V2(-1965, zax(-1965)) + NS * 30
	local g1 = workspace:Raycast(Vector3.new(q.X, 200, q.Y), Vector3.new(0, -400, 0), rp)
	local pos = Vector3.new(q.X, (g1 and g1.Position.Y or 0) + above, q.Y)
	local want = CFrame.lookAt(pos, pos - Vector3.new(1, 0, 0))
	sign:PivotTo(want * board.CFrame:Inverse() * sign:GetPivot())
	return string.format("moved to %.0f,%.0f", pos.X, pos.Z)
end

function L.keepoutSegments()
	local segs = {}
	local function add(a, b, r) segs[#segs + 1] = {a.X, a.Y, b.X, b.Y, r} end
	add(L.CONN_A, L.JUNC, 20)
	add(L.at(0), L.at(L.SEND), 24)
	local g = L.GPTS
	for i = 1, #g - 1, 10 do add(g[i], g[math.min(i + 10, #g)], 24) end
	return segs
end

return L
