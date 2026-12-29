-- SeamFix (5 Dec 2026, creator: "some roads still have lines on them"): removes the dark lines across hilly part
-- roads. A road is a chain of pieces (Seg_1, Seg_2 ... and Pavement_L1, Pavement_L2 ...), each tilted a little
-- differently, so at every join the higher piece's edge stood up to 0.25 studs and showed as a line.
-- For each chain this re-tilts every piece (same place and turn on the map; only its height, slope along and
-- slope across change) so that neighbours meet at the same height along the whole join line. The later piece is
-- left BIAS (0.03) above the earlier one inside the overlap, so the overlap can't flicker.
-- Usage (Edit mode, require a :Clone()):
--   S.chain(listOfParts)              -- one chain, in order
--   S.road(model, {"Seg_", "Pavement_L", "Pavement_R"})   -- every chain in one road model
--   S.revert(root)                    -- puts pieces back (attribute SeamOrigCF)
-- Returns the biggest join step before and after.
local S = {}
S.BIAS = 0.03
S.JOIN = 2.0 -- ends closer than this (studs, flat) count as a join
S.MAXSTEP = 0.6 -- a bigger height difference at the join is not a join
S.MAXMOVE = 0.3 -- a piece is never raised or lowered more than this (else left alone)

local UP = Vector3.yAxis
local function flat(v) v = Vector3.new(v.X, 0, v.Z) return v.Magnitude > 1e-6 and v.Unit or Vector3.new(0, 0, -1) end

-- the piece's top as a plane: height at a world point (x, z)
local function topAt(p, pt)
	local up = p.CFrame.UpVector
	local tc = p.Position + up * p.Size.Y / 2
	return tc.Y - ((pt.X - tc.X) * up.X + (pt.Z - tc.Z) * up.Z) / up.Y
end
S.topAt = topAt

local function ends(p)
	local tc = p.Position + p.CFrame.UpVector * p.Size.Y / 2
	local lk = p.CFrame.LookVector * p.Size.Z / 2
	return tc + lk, tc - lk
end

-- the join between two pieces: middle point + direction across the road (flat), or nil
local function joinOf(a, b)
	local af, ab = ends(a)
	local bf, bb = ends(b)
	local best, ea, eb = math.huge, nil, nil
	for _, x in { af, ab } do for _, y in { bf, bb } do
		local d = (Vector3.new(x.X, 0, x.Z) - Vector3.new(y.X, 0, y.Z)).Magnitude
		if d < best then best, ea, eb = d, x, y end
	end end
	if best > S.JOIN then return nil end
	local m = (ea + eb) / 2
	-- two pieces at different levels (a bridge over a road, a ramp beside it) are not a join
	if math.abs(topAt(a, m) - topAt(b, m)) > S.MAXSTEP then return nil end
	local ra, rb = flat(a.CFrame.RightVector), flat(b.CFrame.RightVector)
	if ra:Dot(rb) < 0 then rb = -rb end
	return m, flat(ra + rb), math.min(a.Size.X, b.Size.X) * 0.48
end

-- biggest height difference along the join line
function S.step(a, b)
	local m, across, hw = joinOf(a, b)
	if not m then return nil end
	local worst = 0
	for k = -1, 1, 0.5 do
		local pt = m + across * hw * k
		worst = math.max(worst, math.abs(topAt(a, pt) - topAt(b, pt)))
	end
	return worst
end

-- fit a piece's top plane to target heights at points; keep its flat centre and turn
local function refit(p, targets)
	if #targets < 3 then return end
	local cf = p.CFrame
	local tc0 = cf.Position + cf.UpVector * p.Size.Y / 2
	local c = Vector3.new(tc0.X, 0, tc0.Z)
	local lkH, rtH = flat(cf.LookVector), flat(cf.RightVector)
	-- least squares z = a + b*u + c*v (u across, v along)
	local n, su, sv, sz, suu, svv, suv, suz, svz = 0, 0, 0, 0, 0, 0, 0, 0, 0
	for _, t in targets do
		local d = Vector3.new(t[1].X, 0, t[1].Z) - c
		local u, v, z = d:Dot(rtH), d:Dot(lkH), t[2]
		n += 1 su += u sv += v sz += z suu += u * u svv += v * v suv += u * v suz += u * z svz += v * z
	end
	-- solve the 3x3 normal equations
	local A = { { n, su, sv }, { su, suu, suv }, { sv, suv, svv } }
	local B = { sz, suz, svz }
	local function det3(M) return M[1][1] * (M[2][2] * M[3][3] - M[2][3] * M[3][2]) - M[1][2] * (M[2][1] * M[3][3] - M[2][3] * M[3][1]) + M[1][3] * (M[2][1] * M[3][2] - M[2][2] * M[3][1]) end
	local D = det3(A)
	if math.abs(D) < 1e-6 then return end
	local function col(i) local M = { { A[1][1], A[1][2], A[1][3] }, { A[2][1], A[2][2], A[2][3] }, { A[3][1], A[3][2], A[3][3] } } for r = 1, 3 do M[r][i] = B[r] end return det3(M) / D end
	local a0, bu, cv = col(1), col(2), col(3)
	if math.abs(bu) > 0.2 or math.abs(cv) > 0.4 then return end -- never anything wild
	if math.abs(a0 - tc0.Y) > S.MAXMOVE then return end
	local X = (rtH + UP * bu).Unit
	local L = (lkH + UP * cv).Unit
	local Y = X:Cross(-L).Unit -- X x Y = Z(back) -> Y = Z x X
	Y = (-L):Cross(X).Unit
	local Z = X:Cross(Y).Unit
	X = Y:Cross(Z).Unit
	if p:GetAttribute("SeamOrigCF") == nil then p:SetAttribute("SeamOrigCF", cf) end
	local topC = Vector3.new(c.X, a0, c.Z)
	p.CFrame = CFrame.fromMatrix(topC - Y * p.Size.Y / 2, X, Y, Z)
end

-- one chain in order
function S.chain(list)
	local before, after = 0, 0
	local joins = {}
	for i = 1, #list - 1 do
		local st = S.step(list[i], list[i + 1])
		if st then before = math.max(before, st) joins[i] = true end
	end
	for _ = 1, 4 do
		local targets = {}
		for i = 1, #list do targets[i] = {} end
		for i = 1, #list - 1 do
			if joins[i] then
				local a, b = list[i], list[i + 1]
				local m, across, hw = joinOf(a, b)
				if m then
					for _, k in { -1, 1 } do
						local pt = m + across * hw * k
						local h = (topAt(a, pt) + topAt(b, pt)) / 2
						table.insert(targets[i], { pt, h - S.BIAS / 2 })
						table.insert(targets[i + 1], { pt, h + S.BIAS / 2 })
					end
				end
			end
		end
		for i, p in list do
			local t = targets[i]
			if #t > 0 and #t < 4 then
				-- a chain end: keep the free end where it is
				local f, b = ends(p)
				local rt = flat(p.CFrame.RightVector) * p.Size.X * 0.48
				local mid = Vector3.zero
				for _, x in t do mid += Vector3.new(x[1].X, 0, x[1].Z) / #t end
				local df = (mid - Vector3.new(f.X, 0, f.Z)).Magnitude
				local db = (mid - Vector3.new(b.X, 0, b.Z)).Magnitude
				local free = df < db and b or f -- the end away from the join
				table.insert(t, { free + rt, topAt(p, free + rt) })
				table.insert(t, { free - rt, topAt(p, free - rt) })
			end
			if #t >= 4 then refit(p, t) end
		end
	end
	for i = 1, #list - 1 do
		if joins[i] then after = math.max(after, S.step(list[i], list[i + 1]) or 0) end
	end
	return before, after
end

-- all chains in one road model: pieces named <prefix><number> exactly
function S.road(model, prefixes)
	local res = {}
	for _, pre in prefixes do
		local list = {}
		for _, c in model:GetChildren() do
			local n = c:IsA("Part") and c.Name:match("^" .. pre .. "(%d+)$")
			if n then table.insert(list, { tonumber(n), c }) end
		end
		table.sort(list, function(a, b) return a[1] < b[1] end)
		local parts = {}
		for _, x in list do table.insert(parts, x[2]) end
		if #parts >= 2 then
			local b, a = S.chain(parts)
			res[pre] = { b, a, #parts }
		end
	end
	return res
end

function S.revert(root)
	local n = 0
	for _, d in root:GetDescendants() do
		local o = d:IsA("BasePart") and d:GetAttribute("SeamOrigCF")
		if o then d.CFrame = o d:SetAttribute("SeamOrigCF", nil) n += 1 end
	end
	return n
end

return S
