-- Timberline Forest: the remaining plan items (gorge, boathouse, wetlands, quarry, railway, gateway campsite, picnic spots, ranger car park).
-- Needs LMKit (K), LMSites (S, for spur/flatten), ForestGen (G), ForestLink (L, for editBox). Studio only.
local X = {}
local K, S, G, L, N
local C
local M = Enum.Material
local T = workspace.Terrain
local OFF = 2

function X.setup(k, s, g, l, n) K, S, G, L, N = k, s, g, l, n C = K.C return X end

local function V2(x, z) return Vector2.new(x, z) end
local function smooth(t) if t <= 0 then return 0 elseif t >= 1 then return 1 end return t * t * (3 - 2 * t) end
local function lerp(a, b, t) return a + (b - a) * t end

local function newSite(name, x, z, r, clear)
	local m, f = K.root(name)
	if clear ~= false then K.clearCircle(x, z, r) end
	return m, function()
		K.cull(m, x, z, r + 40, 1600, 900)
		m.Parent = f
	end
end

local function segNear(p, a, b)
	local ab = b - a
	local t = (p - a):Dot(ab) / ab:Dot(ab)
	local tc = math.clamp(t, 0, 1)
	return (p - (a + ab * tc)).Magnitude, tc, t
end

local typeOf
local function tree(parent, name, x, z, s, rng)
	if not typeOf then typeOf = {} for _, d in pairs(N.TYPES) do typeOf[d.name] = d end end
	local d = typeOf[name]
	local tp = game.ServerStorage.ForestAssets[name]:Clone()
	tp.Size = d.size * s
	local gy = K.gy(x, z)
	tp.CFrame = CFrame.new(x, gy + tp.Size.Y / 2 - tp.Size.Y * d.sink, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	tp.Anchored = true tp.CanCollide = false tp.CanQuery = false tp.CanTouch = false
	tp.Parent = parent
	if d.col then
		local c = Instance.new("Part") c.Name = "TreeCol" c.Shape = Enum.PartType.Cylinder
		c.Size = Vector3.new(d.col[1] * s, d.col[2] * s, d.col[2] * s)
		c.CFrame = CFrame.new(x, gy + d.col[1] * s / 2 - 1, z) * CFrame.Angles(0, 0, math.pi / 2)
		c.Anchored = true c.Transparency = 1 c.CanTouch = false c.CanQuery = false c.CastShadow = false
		c.Parent = parent
	end
end
X.tree = tree

local function removeNature(test)
	local n = 0
	for _, cell in ipairs(workspace.Timberline.Nature:GetChildren()) do
		for _, grp in ipairs(cell:GetChildren()) do
			for _, p in ipairs(grp:GetChildren()) do
				if p:IsA("BasePart") and test(p.Position.X, p.Position.Z) then p:Destroy() n += 1 end
			end
		end
	end
	return n
end

local function emitter(parent, cf, size, props)
	local p = K.P(parent, props.name or "Emitter", size, cf, M.SmoothPlastic, C.hole, "deco")
	p.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.LightInfluence = 1
	for k, v in pairs(props) do if k ~= "name" then e[k] = v end end
	e.Parent = p
	return p
end

local function jetty(parent, landX, landZ, dir, len, wl, boats)
	local jt = Instance.new("Model") jt.Name = "Jetty" jt.Parent = parent
	local yaw = math.deg(math.atan2(-dir.X, -dir.Y))
	local cfJ = CFrame.new(landX, wl + 2.2, landZ) * CFrame.Angles(0, math.rad(yaw), 0)
	K.P(jt, "Deck", Vector3.new(7, 0.6, len), cfJ * CFrame.new(0, 0, -len / 2), M.WoodPlanks, C.plank)
	K.P(jt, "End", Vector3.new(14, 0.6, 7), cfJ * CFrame.new(0, 0, -len - 3.5), M.WoodPlanks, C.plank)
	for k = 1, math.floor(len / 8) do
		for _, s2 in ipairs({-1, 1}) do
			K.Cyl(jt, "Pile", 8, 0.9, cfJ * CFrame.new(s2 * 3.2, -3.4, -k * 8) * CFrame.Angles(0, 0, math.pi / 2), M.Wood, C.darkWood)
		end
	end
	for b = 1, (boats or 0) do
		local s2 = (b % 2 == 0) and -1 or 1
		local bcf = cfJ * CFrame.new(s2 * 7, -1.9, -len + 6 - math.floor((b - 1) / 2) * 14) * CFrame.Angles(0, math.rad(s2 * 4), 0)
		local bm = Instance.new("Model") bm.Name = "Rowboat" bm.Parent = jt
		local col = ({Color3.fromRGB(150, 60, 45), Color3.fromRGB(60, 100, 150), Color3.fromRGB(220, 220, 210), Color3.fromRGB(70, 120, 80)})[(b - 1) % 4 + 1]
		K.P(bm, "Hull", Vector3.new(4.4, 1.6, 11), bcf, M.WoodPlanks, col)
		K.W(bm, "Bow", Vector3.new(4.4, 1.6, 3), bcf * CFrame.new(0, 0, -7), M.WoodPlanks, col)
		K.P(bm, "Seat", Vector3.new(4.2, 0.3, 1.2), bcf * CFrame.new(0, 0.6, 1), M.WoodPlanks, C.plank, "deco")
	end
	return jt, cfJ
end
X.jetty = jetty

function X.gorge()
	local r1 = G.RIVERS[1]
	local A, B, Cc = V2(r1.pts[4][1], r1.pts[4][2]), V2(r1.pts[5][1], r1.pts[5][2]), V2(r1.pts[6][1], r1.pts[6][2])
	local d4, d5 = (B - A).Unit, (Cc - B).Unit
	local n4, n5 = V2(-d4.Y, d4.X), V2(-d5.Y, d5.X)
	local function gpos(f) if f <= 1 then return A:Lerp(B, f) else return B:Lerp(Cc, f - 1) end end
	local function gnorm(f) return f <= 1 and n4 or n5 end
	local function W(f) return f < 1 and 16 or 12 end
	local function R(f)
		if f < 0.7 then return lerp(52, 46, f / 0.7) elseif f < 1.3 then return lerp(46, 40, (f - 0.7) / 0.6) else return lerp(40, 34, math.min(1, (f - 1.3) / 0.55)) end
	end
	local L0, L1 = 0.04, 0.72
	local function ledgeH(f) return lerp(17.5, R(L1), (f - L0) / (L1 - L0)) end
	local function where(x, z)
		local p = V2(x, z)
		local da, ta, ra = segNear(p, A, B)
		local db, tb, rb = segNear(p, B, Cc)
		if ra < 0 then return nil end
		local f, base
		if da <= db then f, base = ta, A:Lerp(B, ta) else f, base = 1 + tb, B:Lerp(Cc, tb) end
		local side = (p - base):Dot(gnorm(f))
		return math.min(da, db), f, side >= 0 and 1 or -1
	end
	local m, done = newSite("CanyonGorge", -5200, -7560, 420, false)
	removeNature(function(x, z)
		local d, f = where(x, z)
		return d and f <= 2.0 and d < 112
	end)
	L.editBox(-5700, -4650, -7930, -7130, function(x, z, h, mat)
		local d, f, side = where(x, z)
		if not d or f > 2.0 or d < 15 then return end
		local taper = (f > 1.85) and smooth((2.0 - f) / 0.15) or 1
		local Rf = R(f)
		local inLedge = side > 0 and f >= L0 and f <= L1
		local p, newMat
		if inLedge and d >= 27 and d < 36 then
			p = ledgeH(f) newMat = M.Ground
			return p, newMat
		elseif inLedge and d >= 36 and d < 41 then
			p = lerp(ledgeH(f), Rf, smooth((d - 36) / 5)) newMat = M.Rock
			return p, newMat
		elseif d < 25 then
			p = lerp(W(f) + 1, Rf, smooth((d - 15) / 10)) newMat = M.Rock
		elseif d < 60 then
			p = Rf if d < 29 then newMat = M.Rock end
		elseif d < 110 then
			local w = smooth((d - 60) / 50)
			p = Rf * (1 - w) + h * w
		else return end
		p = h + (math.max(p, h) - h) * taper
		if p > h + 0.3 then return p, newMat end
	end)
	local lip = A + d4 * 4
	local base = A + d4 * 18
	local top3 = Vector3.new(lip.X, 47.6, lip.Y)
	local bot3 = Vector3.new(base.X, 16.2, base.Y)
	local fall = K.P(m, "Waterfall", Vector3.new(26, 0.6, (bot3 - top3).Magnitude), CFrame.lookAt((top3 + bot3) / 2, bot3), M.Glass, Color3.fromRGB(190, 225, 245), "deco")
	fall.Transparency = 0.45
	local look = Vector3.new(d4.X, 0, d4.Y)
	emitter(m, CFrame.lookAt(top3 + Vector3.new(0, 0.6, 0), top3 + Vector3.new(0, 0.6, 0) + look), Vector3.new(26, 0.5, 2), {name = "FallSpray",
		EmissionDirection = Enum.NormalId.Front, Rate = 90, Speed = NumberRange.new(5, 8), Acceleration = Vector3.new(0, -70, 0),
		Lifetime = NumberRange.new(0.9, 1.1), Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 9)}),
		Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.8, 0.6), NumberSequenceKeypoint.new(1, 1)}),
		Color = ColorSequence.new(Color3.fromRGB(235, 245, 255)), SpreadAngle = Vector2.new(4, 4), Rotation = NumberRange.new(0, 360)})
	emitter(m, CFrame.new(bot3 + Vector3.new(0, 1, 0) + look * 4), Vector3.new(30, 1, 16), {name = "Mist",
		EmissionDirection = Enum.NormalId.Top, Rate = 10, Speed = NumberRange.new(2, 5), Lifetime = NumberRange.new(4, 6),
		Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 14), NumberSequenceKeypoint.new(1, 30)}),
		Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.75), NumberSequenceKeypoint.new(1, 1)}),
		Color = ColorSequence.new(Color3.fromRGB(240, 245, 250)), SpreadAngle = Vector2.new(30, 30), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-6, 6)})
	emitter(m, CFrame.new(bot3 + Vector3.new(0, 0.4, 0)), Vector3.new(24, 0.4, 6), {name = "Foam",
		EmissionDirection = Enum.NormalId.Top, Rate = 30, Speed = NumberRange.new(3, 6), Lifetime = NumberRange.new(0.8, 1.2), Acceleration = Vector3.new(0, -12, 0),
		Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 5)}),
		Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1)}),
		Color = ColorSequence.new(Color3.new(1, 1, 1)), SpreadAngle = Vector2.new(70, 70)})
	local cave = A - d4 * 2 + n4 * 6
	T:FillBall(Vector3.new(cave.X, 23, cave.Y), 12, M.Air)
	T:FillBlock(CFrame.new(cave.X, 13.5, cave.Y) * CFrame.Angles(0, math.atan2(-d4.X, -d4.Y), 0), Vector3.new(26, 7, 26), M.Ground)
	do
		local lantern = K.P(m, "CaveLantern", Vector3.new(0.8, 1.2, 0.8), CFrame.new(cave.X - d4.X * 6, 20, cave.Y - d4.Y * 6), M.Neon, Color3.fromRGB(255, 200, 120), "deco")
		local pl = Instance.new("PointLight") pl.Range = 22 pl.Brightness = 1.3 pl.Color = Color3.fromRGB(255, 190, 120) pl.Shadows = false pl.Parent = lantern
		K.P(m, "LanternPost", Vector3.new(0.4, 3, 0.4), CFrame.new(cave.X - d4.X * 6, 18.5, cave.Y - d4.Y * 6), M.Wood, C.darkWood, "deco")
		local yaw = math.deg(math.atan2(d4.X, d4.Y))
		K.sign(m, CFrame.new(cave.X - d4.X * 4 + n4.X * 2, 17, cave.Y - d4.Y * 4 + n4.Y * 2) * CFrame.Angles(0, math.rad(yaw), 0), "Hidden cave", "BEHIND THE FALLS")
	end
	local vf = 0.82
	local vp = gpos(vf) + n4 * 48
	local vy = R(vf)
	S.flatten(vp.X, vp.Y, 18, vy, M.Ground, 12)
	for _, seg in ipairs({{0.79, 0.98}}) do
		local a3 = gpos(seg[1]) + n4 * 31
		local b3 = gpos(seg[2]) + n4 * 31
		K.fence(m, Vector3.new(a3.X, 0, a3.Y), Vector3.new(b3.X, 0, b3.Y), false, C.wood)
	end
	K.sign(m, K.at(vp.X + n4.X * 14, vp.Y + n4.Y * 14, math.deg(math.atan2(n4.X, n4.Y))), "Gorge falls", "LEDGE ROAD TO THE CAVE")
	for k = -1, 1, 2 do
		local bp = gpos(vf + k * 0.05) + n4 * 34
		K.bench(m, K.at(bp.X, bp.Y, math.deg(math.atan2(n4.X, n4.Y))))
	end
	do
		local rf = 0.36
		local c0 = gpos(rf)
		local nn = gnorm(rf)
		local pA, pB = c0 - nn * 32, c0 + nn * 32
		local yA, yB = K.gy(pA.X, pA.Y) + 0.2, K.gy(pB.X, pB.Y) + 0.2
		local rb = Instance.new("Model") rb.Name = "RopeBridge" rb.Parent = m
		local nSeg = 16
		local function pt(t, up) local q = pA:Lerp(pB, t) return Vector3.new(q.X, lerp(yA, yB, t) - 5 * 4 * t * (1 - t) + (up or 0), q.Y) end
		for i = 0, nSeg - 1 do
			local a3, b3 = pt(i / nSeg), pt((i + 1) / nSeg)
			K.P(rb, "Plank", Vector3.new(5, 0.4, (b3 - a3).Magnitude + 0.2), CFrame.lookAt((a3 + b3) / 2, b3), M.WoodPlanks, C.oldWood)
			for _, s2 in ipairs({-2.7, 2.7}) do
				local side = Vector3.new(d4.X, 0, d4.Y) * s2
				local ra, rbb = pt(i / nSeg, 3.2) + side, pt((i + 1) / nSeg, 3.2) + side
				K.P(rb, "Rope", Vector3.new(0.25, 0.25, (rbb - ra).Magnitude + 0.1), CFrame.lookAt((ra + rbb) / 2, rbb), M.Fabric, Color3.fromRGB(170, 140, 95), "deco")
			end
		end
		for _, e in ipairs({{pA, yA}, {pB, yB}}) do
			for _, s2 in ipairs({-2.9, 2.9}) do
				K.P(rb, "Post", Vector3.new(0.8, 6, 0.8), CFrame.new(e[1].X + d4.X * s2, e[2] + 2, e[1].Y + d4.Y * s2), M.Wood, C.darkWood)
			end
		end
	end
	local hf = 1.35
	local hc, hn = gpos(hf), gnorm(hf)
	local nEnd, sEnd = hc - hn * 44, hc + hn * 44
	local deckY = math.max(R(hf), (K.gy(nEnd.X, nEnd.Y)), (K.gy(sEnd.X, sEnd.Y))) + 0.6
	do
		local br = Instance.new("Model") br.Name = "HighBridge" br.Parent = m
		local a3, b3 = Vector3.new(nEnd.X, deckY, nEnd.Y), Vector3.new(sEnd.X, deckY, sEnd.Y)
		local cf = CFrame.lookAt((a3 + b3) / 2, b3)
		local len = (b3 - a3).Magnitude
		local steel = Color3.fromRGB(78, 92, 84)
		K.P(br, "Deck", Vector3.new(16, 1.2, len + 2), cf * CFrame.new(0, -0.6, 0), M.Concrete, Color3.fromRGB(120, 118, 112))
		for _, sx in ipairs({-8.4, 8.4}) do
			K.P(br, "Girder", Vector3.new(1, 4, len), cf * CFrame.new(sx, -2.6, 0), M.Metal, steel)
			K.P(br, "TopChord", Vector3.new(0.9, 0.9, len - 8), cf * CFrame.new(sx, 8, 0), M.Metal, steel)
			local nb = 8
			for i = 0, nb do
				local z = -len / 2 + 4 + (len - 8) * i / nb
				K.P(br, "Vertical", Vector3.new(0.7, 8, 0.7), cf * CFrame.new(sx, 4, z), M.Metal, steel)
				if i < nb then
					local z2 = -len / 2 + 4 + (len - 8) * (i + 1) / nb
					local pa, pb = cf * Vector3.new(sx, 0.3, z), cf * Vector3.new(sx, 7.7, z2)
					if i % 2 == 1 then pa, pb = cf * Vector3.new(sx, 7.7, z), cf * Vector3.new(sx, 0.3, z2) end
					K.P(br, "Diagonal", Vector3.new(0.5, 0.5, (pb - pa).Magnitude), CFrame.lookAt((pa + pb) / 2, pb), M.Metal, steel)
				end
			end
		end
		for i = 1, 3 do K.P(br, "Cross", Vector3.new(17, 0.6, 0.6), cf * CFrame.new(0, 8, -len / 2 + len * i / 4), M.Metal, steel, "deco") end
		for _, e in ipairs({a3, b3}) do
			local gy = K.gy(e.X, e.Z)
			local hgt = deckY - gy + 3
			K.P(br, "Abutment", Vector3.new(18, hgt, 8), CFrame.new(e.X, gy - 3 + hgt / 2, e.Z) * (cf - cf.Position), M.Concrete, C.stone)
		end
	end
	local nRoad = nEnd - hn * 4
	local sRoad = sEnd + hn * 4
	local _, _, PN = S.spur({V2(-5150, -8127), V2(-5120, -7860), V2(nRoad.X, nRoad.Y)}, 7, M.Ground, 0.1)
	local mid = gpos(1.05) + n5 * 62
	local _, _, PS = S.spur({V2(sRoad.X, sRoad.Y), mid, vp}, 7, M.Ground, 0.1)
	local _, _, PL = S.spur({vp, gpos(L1) + n4 * 31.5}, 6, M.Ground, 0.12)
	local function nearRoad(p)
		for _, PP in ipairs({PN, PS, PL}) do for i = 1, #PP, 2 do if (PP[i] - p).Magnitude < 16 then return true end end end
		return false
	end
	S.flatten(nRoad.X, nRoad.Y, 6, deckY, M.Ground, 10)
	S.flatten(sRoad.X, sRoad.Y, 6, deckY, M.Ground, 10)
	local rng = Random.new(61)
	local planted = 0
	for i = 1, 140 do
		local f = rng:NextNumber(0.05, 1.85)
		local side = rng:NextNumber() < 0.5 and -1 or 1
		local off = rng:NextNumber(36, 100)
		local p = gpos(f) + gnorm(f) * off * side
		local okSpot = (p - vp).Magnitude > 34 and (p - V2(hc.X, hc.Y)).Magnitude > 60
		if okSpot and nearRoad(p) then okSpot = false end
		if okSpot then
			local nm = ({"Pine", "Spruce", "TallPine", "Pine", "YoungFir"})[rng:NextInteger(1, 5)]
			tree(m, nm, p.X, p.Y, rng:NextNumber(0.7, 1.25), rng)
			planted += 1
			if planted >= 60 then break end
		end
	end
	done()
	return m, {deckY = deckY, vp = vp, cave = cave}
end

function X.boathouse()
	local rpw = RaycastParams.new() rpw.FilterType = Enum.RaycastFilterType.Include rpw.FilterDescendantsInstances = {T} rpw.IgnoreWater = false
	local z = -5400
	local shoreX
	for x = -4400, -4900, -2 do
		local r = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -600, 0), rpw)
		if r and r.Material == Enum.Material.Water then shoreX = x + 2 break end
	end
	local wl = -4
	local m, done = newSite("Boathouse", shoreX + 30, z, 70)
	S.spur({V2(-4294, -5402), V2(-4450, -5402), V2(shoreX + 56, z)}, 7, M.Ground, 0.1)
	S.flatten(shoreX + 50, z, 14, K.gy(shoreX + 56, z), M.Ground, 8)
	local dir = V2(-1, 0)
	local cf = K.site(shoreX + 12, z, math.deg(math.atan2(-dir.X, -dir.Y)), 20, 24)
	K.gable(m, cf, 20, 24, 12, {name = "Boathouse", wall = Color3.fromRGB(70, 96, 120), wallMat = M.WoodPlanks, roof = C.roofGrey, door = false, windows = 0, trim = C.white})
	K.P(m, "BoatDoor", Vector3.new(12, 9, 0.4), cf * CFrame.new(0, 5, -12.1), M.WoodPlanks, Color3.fromRGB(230, 230, 220), "deco")
	local slip = cf * CFrame.new(0, 0, -12)
	local sy = slip.Y
	local endP = Vector3.new(slip.X - 18, wl - 2, slip.Z)
	local startP = Vector3.new(slip.X, sy + 0.3, slip.Z)
	K.P(m, "Slipway", Vector3.new(12, 0.8, (endP - startP).Magnitude), CFrame.lookAt((startP + endP) / 2, endP), M.WoodPlanks, C.plank)
	jetty(m, shoreX - 1, z - 26, dir, 44, wl, 3)
	jetty(m, shoreX - 1, z + 26, dir, 36, wl, 2)
	K.sign(m, K.at(shoreX + 50, z - 20, 90), "Boat house", "GREAT LAKE")
	K.bench(m, K.at(shoreX + 6, z - 40, 90))
	K.bench(m, K.at(shoreX + 6, z + 40, 90))
	K.picnic(m, K.at(shoreX + 30, z + 30, 10))
	done()
	return m
end

function X.wetlands()
	local cx, cz, rx, rz = -5600, -3000, 180, 120
	local wl = -4
	local m, done = newSite("Wetlands", cx, cz, 200, false)
	local rng = Random.new(8)
	local pts = {V2(cx + 200, cz + 20), V2(cx + 130, cz + 10), V2(cx + 80, cz - 30), V2(cx + 60, cz - 90), V2(cx + 40, cz - 140)}
	local bw = Instance.new("Model") bw.Name = "Boardwalk" bw.Parent = m
	local deckY = wl + 1.6
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local len = (b - a).Magnitude
		local nSeg = math.ceil(len / 10)
		for k = 0, nSeg - 1 do
			local p0, p1 = a:Lerp(b, k / nSeg), a:Lerp(b, (k + 1) / nSeg)
			local g0, g1 = K.gy(p0.X, p0.Y), K.gy(p1.X, p1.Y)
			local y0, y1 = math.max(deckY, g0 + 0.5), math.max(deckY, g1 + 0.5)
			local a3, b3 = Vector3.new(p0.X, y0, p0.Y), Vector3.new(p1.X, y1, p1.Y)
			local cf = CFrame.lookAt((a3 + b3) / 2, b3)
			K.P(bw, "Deck", Vector3.new(5, 0.4, (b3 - a3).Magnitude + 0.3), cf, M.WoodPlanks, C.plank)
			for _, s2 in ipairs({-2.6, 2.6}) do
				local pp = cf * Vector3.new(s2, 0, -(b3 - a3).Magnitude / 2)
				local gy = K.gy(pp.X, pp.Z)
				local hh = pp.Y - gy + 3
				K.Cyl(bw, "Post", hh, 0.6, CFrame.new(pp.X, gy - 3 + hh / 2, pp.Z) * CFrame.Angles(0, 0, math.pi / 2), M.Wood, C.darkWood)
				K.P(bw, "Rail", Vector3.new(0.3, 0.3, (b3 - a3).Magnitude + 0.3), cf * CFrame.new(s2, 2.6, 0), M.Wood, C.darkWood, "deco")
			end
		end
	end
	do
		local p = pts[3]
		local cf = CFrame.new(p.X, deckY, p.Y)
		K.P(bw, "Platform", Vector3.new(12, 0.4, 12), cf, M.WoodPlanks, C.plank)
		K.bench(m, cf * CFrame.new(0, 0.2, 4))
	end
	K.sign(m, K.at(pts[1].X + 8, pts[1].Y + 12, 270), "Wetlands", "BOARDWALK")
	local lp = Instance.new("Model") lp.Name = "LilyPads" lp.Parent = m
	local rpw = RaycastParams.new() rpw.FilterType = Enum.RaycastFilterType.Include rpw.FilterDescendantsInstances = {T} rpw.IgnoreWater = false
	local placed = 0
	for i = 1, 400 do
		local a = rng:NextNumber(0, math.pi * 2)
		local e = rng:NextNumber(0.55, 0.95)
		local x, z = cx + math.cos(a) * rx * e, cz + math.sin(a) * rz * e
		local r = workspace:Raycast(Vector3.new(x, 50, z), Vector3.new(0, -100, 0), rpw)
		if r and r.Material == Enum.Material.Water then
			local d = rng:NextNumber(2, 4)
			K.Cyl(lp, "Pad", 0.12, d, CFrame.new(x, r.Position.Y + 0.05, z) * CFrame.Angles(0, 0, math.pi / 2), M.SmoothPlastic, Color3.fromRGB(70, 120, 60), "deco")
			if rng:NextNumber() < 0.2 then
				local fl = K.P(lp, "Flower", Vector3.new(0.9, 0.9, 0.9), CFrame.new(x, r.Position.Y + 0.4, z), M.SmoothPlastic, Color3.fromRGB(235, 170, 200), "deco")
				fl.Shape = Enum.PartType.Ball
			end
			placed += 1
			if placed >= 60 then break end
		end
	end
	do
		local bx, bz = cx - 70, cz - 50
		T:FillBall(Vector3.new(bx, wl - 4, bz), 11, M.Mud)
		local top = K.gy(bx, bz)
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2
			local cf = CFrame.new(bx + math.cos(a) * 5, top - 1, bz + math.sin(a) * 5) * CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(35), 0, 0)
			K.asset(m, "Log", cf, rng:NextNumber(0.5, 0.8), false)
		end
	end
	local r2 = G.RIVERS[2]
	for _, d in ipairs({{6, 7, 0.5}, {3, 4, 0.5}}) do
		local a, b = V2(r2.pts[d[1]][1], r2.pts[d[1]][2]), V2(r2.pts[d[2]][1], r2.pts[d[2]][2])
		local p = a:Lerp(b, d[3])
		local dir = (b - a).Unit
		local nn = V2(-dir.Y, dir.X)
		removeNature(function(x, z) return (V2(x, z) - p).Magnitude < 22 end)
		T:FillBlock(CFrame.new(p.X, wl - 3, p.Y) * CFrame.Angles(0, math.atan2(-dir.X, -dir.Y), 0), Vector3.new(30, 5, 6), M.Mud)
		for k = -2, 2 do
			local q = p + nn * (k * 5)
			local cf = CFrame.new(q.X, wl - 0.2 + (k % 2) * 0.6, q.Y) * CFrame.Angles(0, math.atan2(nn.X, nn.Y) + rng:NextNumber(-0.3, 0.3), 0) * CFrame.Angles(0, math.pi / 2, math.rad(rng:NextNumber(-8, 8)))
			K.asset(m, "Log", cf, rng:NextNumber(0.9, 1.2), true)
		end
		K.sign(m, K.at(p.X + nn.X * 26, p.Y + nn.Y * 26, math.deg(math.atan2(-nn.X, -nn.Y))), "Beaver dam", nil)
	end
	for k = 1, 4 do
		local a = k / 4 * math.pi * 2
		emitter(m, CFrame.new(cx + math.cos(a) * 90, wl + 1, cz + math.sin(a) * 60), Vector3.new(40, 1, 40), {name = "Fog",
			Rate = 0.6, Speed = NumberRange.new(0.5, 1.2), Lifetime = NumberRange.new(14, 20), SpreadAngle = Vector2.new(180, 8),
			Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 18), NumberSequenceKeypoint.new(1, 34)}),
			Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.86), NumberSequenceKeypoint.new(0.7, 0.88), NumberSequenceKeypoint.new(1, 1)}),
			Color = ColorSequence.new(Color3.fromRGB(200, 205, 210)), Rotation = NumberRange.new(0, 360)})
	end
	done()
	return m
end

function X.quarry()
	local cx, cz, rx, rz = 250, -8050, 260, 200
	local wl = -1
	local m, done = newSite("FloodedQuarry", cx, cz, 300, false)
	local function ell(x, z) local dx, dz = (x - cx) / rx, (z - cz) / rz return math.sqrt(dx * dx + dz * dz), math.deg(math.atan2(z - cz, x - cx)) end
	removeNature(function(x, z) local e, a = ell(x, z) return e > 0.95 and e < 1.5 and a > -175 and a < 30 end)
	L.editBox(cx - rx * 1.5, cx + rx * 1.5, cz - rz * 1.5, cz + rz * 0.6, function(x, z, h)
		local e, a = ell(x, z)
		if e < 1.0 or e > 1.5 then return end
		local arc = smooth((a + 175) / 25) * smooth((30 - a) / 25)
		if arc <= 0 then return end
		local p
		if e < 1.07 then p = lerp(wl + 2, wl + 14, smooth((e - 1.0) / 0.07))
		elseif e < 1.15 then p = wl + 14
		elseif e < 1.21 then p = lerp(wl + 14, wl + 27, smooth((e - 1.15) / 0.06))
		elseif e < 1.3 then p = wl + 27
		else p = lerp(wl + 27, h, smooth((e - 1.3) / 0.2)) end
		p = h + (math.max(p, h) - h) * arc
		if p > h + 0.3 then return p, (e < 1.24) and M.Slate or nil end
	end)
	local rng = Random.new(12)
	do
		local p = V2(cx + 30, cz - rz * 1.11)
		local cf = K.at(p.X, p.Y, 180)
		local dk = Instance.new("Model") dk.Name = "Derrick" dk.Parent = m
		K.P(dk, "Base", Vector3.new(8, 2, 8), cf * CFrame.new(0, 1, 0), M.Concrete, C.stone)
		K.P(dk, "Mast", Vector3.new(1.4, 26, 1.4), cf * CFrame.new(0, 14, 0), M.CorrodedMetal, C.rust)
		K.P(dk, "Boom", Vector3.new(1.2, 1.2, 34), cf * CFrame.new(0, 18, -14) * CFrame.Angles(math.rad(18), 0, 0), M.CorrodedMetal, C.rust)
		K.P(dk, "Stay", Vector3.new(0.3, 0.3, 30), cf * CFrame.new(0, 21, -13) * CFrame.Angles(math.rad(-6), 0, 0), M.Metal, C.metal, "deco")
		K.P(dk, "Cable", Vector3.new(0.2, 12, 0.2), cf * CFrame.new(0, 7.5, -30), M.Metal, C.metal, "deco")
		K.P(dk, "Hook", Vector3.new(2, 2, 2), cf * CFrame.new(0, 1.5, -30), M.CorrodedMetal, C.rust, "deco")
	end
	do
		local a3 = Vector3.new(cx - 60, K.gy(cx - 60, cz - rz * 1.03) + 2, cz - rz * 1.03)
		local bz = cz - rz * 1.26
		local b3 = Vector3.new(cx - 60, K.gy(cx - 60, bz) + 8, bz)
		local cf = CFrame.lookAt((a3 + b3) / 2, b3)
		K.P(m, "Conveyor", Vector3.new(4, 0.6, (b3 - a3).Magnitude), cf, M.CorrodedMetal, C.rust)
		for i = -1, 1 do
			local q = cf * Vector3.new(0, 0, i * (b3 - a3).Magnitude / 3)
			local gy = K.gy(q.X, q.Z)
			K.P(m, "ConveyorLeg", Vector3.new(0.8, q.Y - gy + 1, 0.8), CFrame.new(q.X, (q.Y + gy - 1) / 2, q.Z), M.Metal, C.metal)
		end
	end
	for k = 1, 3 do
		local p = V2(cx - 140 + k * 70, cz - rz * 1.33)
		for j = 1, 4 do K.asset(m, "Rock", K.at(p.X + rng:NextNumber(-6, 6), p.Y + rng:NextNumber(-5, 5), rng:NextNumber(0, 360)), rng:NextNumber(0.7, 1.4), true) end
	end
	local hut = K.site(cx + 150, cz - rz * 1.38, 180, 14, 10)
	K.gable(m, hut, 14, 10, 9, {name = "QuarryHut", wall = Color3.fromRGB(110, 100, 90), wallMat = M.CorrodedMetal, roof = C.rust, roofMat = M.CorrodedMetal, windows = 1})
	local prev
	for a = -170, 25, 15 do
		local x, z = cx + math.cos(math.rad(a)) * rx * 1.24, cz + math.sin(math.rad(a)) * rz * 1.24
		local v = Vector3.new(x, 0, z)
		if prev then K.fence(m, prev, v, false, Color3.fromRGB(70, 70, 72)) end
		prev = v
	end
	K.sign(m, K.at(cx - rx - 20, cz - 60, 90), "Flooded quarry", "DEEP WATER")
	done()
	return m
end

function X.railway()
	local route = {V2(-2560, -7720), V2(-2380, -7860), V2(-2200, -8020), V2(-2080, -8220), V2(-2040, -8420), V2(-1990, -8620), V2(-1900, -8780)}
	local m, done = newSite("TimberRailway", -2230, -8250, 640, false)
	local P = {}
	for i = 1, #route - 1 do
		local a, b = route[i], route[i + 1]
		local n = math.ceil((b - a).Magnitude / 4)
		for k = 0, n - 1 do P[#P + 1] = a:Lerp(b, k / n) end
	end
	P[#P + 1] = route[#route]
	for _ = 1, 8 do
		local Q = {P[1]}
		for i = 2, #P - 1 do Q[i] = (P[i - 1] + P[i] * 2 + P[i + 1]) / 4 end
		Q[#P] = P[#P]
		P = Q
	end
	local Gr = {}
	for i, p in ipairs(P) do Gr[i] = K.gy(p.X, p.Y) end
	local H = table.clone(Gr)
	for _ = 1, 12 do
		local H2 = {}
		for i = 1, #H do local s, n = 0, 0 for k = math.max(1, i - 6), math.min(#H, i + 6) do s += H[k] n += 1 end H2[i] = s / n end
		H = H2
	end
	-- stay well above any water (the stream crossing is a trestle)
	local rpw = RaycastParams.new() rpw.FilterType = Enum.RaycastFilterType.Include rpw.FilterDescendantsInstances = {T} rpw.IgnoreWater = false
	local g = 0.035 * 4
	for i = 2, #H do H[i] = math.clamp(H[i], H[i - 1] - g, H[i - 1] + g) end
	for i = #H - 1, 1, -1 do H[i] = math.clamp(H[i], H[i + 1] - g, H[i + 1] + g) end
	-- last: clearance over water, spreading out at the same gentle grade (only ever raises)
	for i, p in ipairs(P) do
		local r = workspace:Raycast(Vector3.new(p.X, 300, p.Y), Vector3.new(0, -600, 0), rpw)
		if r and r.Material == Enum.Material.Water then H[i] = math.max(H[i], r.Position.Y + 7) end
	end
	for _ = 1, 3 do
		for i = 2, #H do H[i] = math.max(H[i], H[i - 1] - g) end
		for i = #H - 1, 1, -1 do H[i] = math.max(H[i], H[i + 1] - g) end
	end
	removeNature(function(x, z)
		local p = V2(x, z)
		for i = 1, #P - 1, 2 do if (P[i] - p).Magnitude < 12 then return true end end
		return false
	end)
	local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
	for _, p in ipairs(P) do x0 = math.min(x0, p.X) x1 = math.max(x1, p.X) z0 = math.min(z0, p.Y) z1 = math.max(z1, p.Y) end
	local function nearest(x, z)
		local p = V2(x, z)
		local best, bi, bt = 1e9, 1, 0
		for i = 1, #P - 1 do
			local d, t = segNear(p, P[i], P[i + 1])
			if d < best then best, bi, bt = d, i, t end
		end
		return best, lerp(H[bi], H[bi + 1], bt), lerp(Gr[bi], Gr[bi + 1], bt)
	end
	L.editBox(x0 - 20, x1 + 20, z0 - 20, z1 + 20, function(x, z, h)
		local d, ht, gr = nearest(x, z)
		if ht - gr > 3 then return end
		local bed = ht - 0.7
		if d < 4.5 then return bed, M.Slate
		elseif d < 14 then
			local w = smooth((d - 4.5) / 9.5)
			local nh = bed + (h - bed) * w
			if math.abs(nh - h) > 0.05 then return nh end
		end
	end)
	local tr = Instance.new("Model") tr.Name = "Track" tr.Parent = m
	local roadNear = function(x, z) local dr = G.pathClear(x, z) return dr < 6 end
	local step = 4
	for i = 1, #P - 1, step do
		local j = math.min(i + step, #P)
		local a3, b3 = Vector3.new(P[i].X, H[i], P[i].Y), Vector3.new(P[j].X, H[j], P[j].Y)
		local cf = CFrame.lookAt((a3 + b3) / 2, b3)
		local len = (b3 - a3).Magnitude
		local overRoad = roadNear(cf.X, cf.Z)
		for _, sx in ipairs({-2.2, 2.2}) do
			K.P(tr, "Rail", Vector3.new(0.4, 0.5, len + 0.1), cf * CFrame.new(sx, 0.25, 0), M.Metal, C.rust, overRoad and "deco" or nil)
		end
		for k = 0, 2 do
			K.P(tr, "Sleeper", Vector3.new(6.4, 0.4, 1), cf * CFrame.new(0, -0.2, -len / 2 + len * (k + 0.5) / 3), M.Wood, C.darkWood, "deco")
		end
		local gmid = lerp(Gr[i], Gr[j], 0.5)
		if (a3.Y + b3.Y) / 2 - gmid > 3 then
			for _, sx in ipairs({-2.2, 2.2}) do K.P(tr, "Stringer", Vector3.new(1, 1.4, len + 0.2), cf * CFrame.new(sx, -1.1, 0), M.Wood, C.darkWood) end
			local gy = Gr[i]
			local top = a3.Y - 1.8
			local hh = top - gy + 2
			if hh > 2 then
				local bcf = CFrame.lookAt(Vector3.new(a3.X, 0, a3.Z), Vector3.new(b3.X, 0, b3.Z))
				for _, sx in ipairs({-3.2, 3.2}) do
					K.P(tr, "TrestlePost", Vector3.new(1, hh, 1), bcf * CFrame.new(sx * (1 + hh * 0.012), gy - 2 + hh / 2, 0) * CFrame.Angles(0, 0, math.rad(-sx * 0.6)), M.Wood, C.darkWood)
				end
				K.P(tr, "Cap", Vector3.new(9, 1, 1.2), bcf * CFrame.new(0, top - 0.5, 0), M.Wood, C.darkWood)
				local braceLen = math.sqrt(6.4 ^ 2 + (hh * 0.8) ^ 2)
				local braceAng = math.atan2(hh * 0.8, 6.4)
				K.P(tr, "Brace", Vector3.new(braceLen, 0.5, 0.5), bcf * CFrame.new(0, gy + hh * 0.45, 0.6) * CFrame.Angles(0, 0, braceAng), M.Wood, C.darkWood, "deco")
				K.P(tr, "Brace", Vector3.new(braceLen, 0.5, 0.5), bcf * CFrame.new(0, gy + hh * 0.45, -0.6) * CFrame.Angles(0, 0, -braceAng), M.Wood, C.darkWood, "deco")
			end
		end
	end
	for _, e in ipairs({{1, 2}, {#P, #P - 1}}) do
		local a3 = Vector3.new(P[e[1]].X, H[e[1]], P[e[1]].Y)
		local b3 = Vector3.new(P[e[2]].X, H[e[2]], P[e[2]].Y)
		local cf = CFrame.lookAt(a3, b3)
		K.P(tr, "Buffer", Vector3.new(6, 2.4, 1.6), cf * CFrame.new(0, 1.4, 0), M.Wood, Color3.fromRGB(170, 50, 40))
	end
	local function along(idx, dy) local a3 = Vector3.new(P[idx].X, H[idx] + (dy or 0), P[idx].Y) local b3 = Vector3.new(P[idx + 2].X, H[idx + 2] + (dy or 0), P[idx + 2].Y) return CFrame.lookAt(a3, b3) end
	do
		local cf = along(10, 0.5)
		local loco = Instance.new("Model") loco.Name = "OldEngine" loco.Parent = m
		K.P(loco, "Frame", Vector3.new(5.6, 1, 20), cf * CFrame.new(0, 1.6, 0), M.Metal, C.metal)
		K.Cyl(loco, "Boiler", 12, 4.6, cf * CFrame.new(0, 4.6, -3) * CFrame.Angles(0, math.pi / 2, 0), M.Metal, Color3.fromRGB(40, 42, 44))
		K.P(loco, "Cab", Vector3.new(6, 6, 6), cf * CFrame.new(0, 5.2, 6), M.Metal, Color3.fromRGB(110, 40, 35))
		K.P(loco, "CabRoof", Vector3.new(6.8, 0.5, 7), cf * CFrame.new(0, 8.4, 6), M.Metal, Color3.fromRGB(40, 42, 44))
		K.Cyl(loco, "Chimney", 3, 1.4, cf * CFrame.new(0, 8, -7.5) * CFrame.Angles(0, 0, math.pi / 2), M.Metal, Color3.fromRGB(40, 42, 44))
		K.W(loco, "Cowcatcher", Vector3.new(5.6, 1.6, 2.4), cf * CFrame.new(0, 1, -11) * CFrame.Angles(0, math.pi, 0), M.Metal, C.rust)
		for _, z in ipairs({-6, -1, 4}) do for _, sx in ipairs({-2.6, 2.6}) do K.Cyl(loco, "Wheel", 0.6, 3, cf * CFrame.new(sx, 1.5, z), M.Metal, Color3.fromRGB(150, 40, 35)) end end
	end
	for c = 0, 1 do
		local cf = along(18 + c * 7, 0.5)
		local car = Instance.new("Model") car.Name = "LogCar" car.Parent = m
		K.P(car, "Bed", Vector3.new(5.8, 0.8, 18), cf * CFrame.new(0, 2, 0), M.WoodPlanks, C.oldWood)
		for _, z in ipairs({-6, 6}) do for _, sx in ipairs({-2.6, 2.6}) do K.Cyl(car, "Wheel", 0.6, 2.4, cf * CFrame.new(sx, 1.2, z), M.Metal, C.metal, "deco") end end
		K.logPile(car, cf * CFrame.new(0, 2.4, 0) * CFrame.Angles(0, math.pi / 2, 0), 16, 2, 2.2).Name = "Load"
	end
	do
		local idx = #P - 6
		local cf = along(idx, 0)
		local side = cf * CFrame.new(10, 0, 0)
		K.P(m, "LandingDeck", Vector3.new(12, 1, 24), side * CFrame.new(0, 0.8, 0), M.WoodPlanks, C.plank)
		K.logPile(m, side * CFrame.new(0, 1.3, 0), 20, 3, 2.4).Name = "LogPile"
		K.sign(m, cf * CFrame.new(-10, -0.5, 0) * CFrame.Angles(0, -math.pi / 2, 0), "Log landing", "TIMBER RAILWAY")
	end
	K.sign(m, along(4, -0.5) * CFrame.new(-9, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0), "Timber railway", "OLD LINE")
	done()
	return m, {P = P, H = H, G = Gr}
end

function X.gatewayCamp()
	local cx, cz = -2060, -5035
	local m, done = newSite("GatewayCampsite", cx, cz, 60)
	S.spur({V2(-1973, -5045), V2(-2025, -5040)}, 6, M.Ground, 0.1)
	local rng = Random.new(31)
	local cols = {Color3.fromRGB(200, 80, 50), Color3.fromRGB(70, 120, 170), Color3.fromRGB(220, 180, 60), Color3.fromRGB(90, 140, 90)}
	for k = 1, 4 do
		local a = math.rad(-150 + k * 50)
		K.tent(m, K.at(cx + math.cos(a) * 26, cz + math.sin(a) * 22, math.deg(-a) + 90), cols[k], rng:NextNumber(0.95, 1.15))
	end
	K.campfire(m, K.at(cx - 4, cz + 2, 0), true)
	for k = 1, 3 do local a = k / 3 * math.pi * 2 K.bench(m, K.at(cx - 4 + math.cos(a) * 8, cz + 2 + math.sin(a) * 8, math.deg(-a) - 90)) end
	K.picnic(m, K.at(cx + 20, cz + 26, 0))
	K.picnic(m, K.at(cx + 34, cz + 14, 30))
	local cf = K.site(cx + 30, cz - 28, 90, 10, 8)
	K.gable(m, cf, 10, 8, 8, {name = "ToiletBlock", wall = Color3.fromRGB(150, 150, 140), wallMat = M.Brick, roof = C.roofGreen, windows = 0})
	local rpw = RaycastParams.new() rpw.FilterType = Enum.RaycastFilterType.Include rpw.FilterDescendantsInstances = {T} rpw.IgnoreWater = false
	local dir = (V2(-2250, -4900) - V2(cx, cz)).Unit
	local land
	for d = 0, 200, 2 do
		local p = V2(cx, cz) + dir * d
		local r = workspace:Raycast(Vector3.new(p.X, 200, p.Y), Vector3.new(0, -400, 0), rpw)
		if r and r.Material == Enum.Material.Water then land = V2(cx, cz) + dir * (d - 2) break end
	end
	if land then jetty(m, land.X, land.Y, dir, 26, 2, 1) end
	K.sign(m, K.at(-1995, -5062, 90), "Gateway campsite", "LAKESIDE PITCHES")
	done()
	return m
end

function X.picnics()
	local T1 = G.TRAILS[1].samples
	local spots = {V2(-4552, -1992), V2(-4652, -2706), V2(-4038, -2803)}
	local m, done = newSite("BirchPicnics", -4400, -2400, 520, false)
	for idx, s in ipairs(spots) do
		local bi, bd = 1, 1e9
		for i = 1, #T1 do local d = (V2(T1[i].x, T1[i].z) - s).Magnitude if d < bd then bd, bi = d, i end end
		local a = T1[math.max(1, bi - 2)] local b = T1[math.min(#T1, bi + 2)]
		local dir = V2(b.x - a.x, b.z - a.z).Unit
		local side = V2(-dir.Y, dir.X)
		local c = V2(T1[bi].x, T1[bi].z) + side * 24
		K.clearCircle(c.X, c.Y, 16)
		local y = K.gy(c.X, c.Y)
		S.flatten(c.X, c.Y, 10, y, nil, 8)
		local yaw = math.deg(math.atan2(-dir.X, -dir.Y))
		local cf = K.at(c.X, c.Y, yaw)
		K.picnic(m, cf * CFrame.new(-5, 0, 2))
		K.picnic(m, cf * CFrame.new(6, 0, -3) * CFrame.Angles(0, 0.3, 0))
		local bbq = cf * CFrame.new(0, 0, 9)
		K.P(m, "BBQ", Vector3.new(4, 2.6, 2.4), bbq * CFrame.new(0, 1.3, 0), M.Cobblestone, C.stone)
		K.P(m, "Grill", Vector3.new(3.4, 0.2, 1.8), bbq * CFrame.new(0, 2.7, 0), M.DiamondPlate, C.metal, "deco")
		K.Cyl(m, "Bin", 2.4, 1.6, cf * CFrame.new(-10, 1.2, -6) * CFrame.Angles(0, 0, math.pi / 2), M.Metal, Color3.fromRGB(50, 90, 60))
		K.bench(m, cf * CFrame.new(10, 0, 6) * CFrame.Angles(0, math.rad(200), 0))
		local sp = c - side * 12
		K.sign(m, K.at(sp.X, sp.Y, math.deg(math.atan2(side.X, side.Y)) + 180), "Picnic area", "BIRCH VALLEY")
	end
	done()
	return m
end

function X.rangerPark()
	local m, done = newSite("RangerCarPark", -2045, -3385, 30, true)
	S.flatten(-2045, -3392, 18, K.gy(-2045, -3392), M.Asphalt, 6)
	S.spur({V2(-2045, L.zax(-2045) - 10), V2(-2045, -3374)}, 6, M.Asphalt, 0.1)
	local y = K.gy(-2045, -3392)
	for k = 0, 2 do
		local x = -2044 + k * 7
		K.P(m, "BayLine", Vector3.new(0.3, 0.05, 12), CFrame.new(x, y + 0.05, -3398), M.SmoothPlastic, C.white, "deco")
	end
	local bx, bz = -2052, -3388
	for _, o in ipairs({{-4.5, 0, 0.3, 24}, {4.5, 0, 0.3, 24}, {0, -12, 9, 0.3}, {0, 12, 9, 0.3}}) do
		K.P(m, "BoxLine", Vector3.new(o[3], 0.05, o[4]), CFrame.new(bx + o[1], K.gy(bx, bz) + 0.05, bz + o[2]), M.SmoothPlastic, Color3.fromRGB(240, 200, 40), "deco")
	end
	local cf = K.at(-2052, -3388, 180)
	local tt = Instance.new("Model") tt.Name = "TowTruck" tt.Parent = m
	K.P(tt, "Chassis", Vector3.new(6.4, 1, 20), cf * CFrame.new(0, 2.2, 0), M.Metal, C.metal)
	K.P(tt, "Cab", Vector3.new(6.6, 5, 6), cf * CFrame.new(0, 5, -6), M.SmoothPlastic, Color3.fromRGB(60, 110, 70))
	K.P(tt, "Windscreen", Vector3.new(6, 2.2, 0.2), cf * CFrame.new(0, 6.3, -9.05), M.Glass, Color3.fromRGB(40, 50, 60), "deco")
	K.P(tt, "Bed", Vector3.new(6.4, 1.6, 10), cf * CFrame.new(0, 3.4, 4.5), M.Metal, Color3.fromRGB(60, 110, 70))
	K.P(tt, "Boom", Vector3.new(0.8, 0.8, 9), cf * CFrame.new(0, 6.4, 6.5) * CFrame.Angles(math.rad(25), 0, 0), M.Metal, Color3.fromRGB(240, 200, 40))
	K.P(tt, "Beacon", Vector3.new(3, 0.5, 0.8), cf * CFrame.new(0, 7.7, -6), M.Neon, Color3.fromRGB(255, 160, 30), "deco")
	for _, z in ipairs({-6, 5}) do for _, sx in ipairs({-3.1, 3.1}) do K.Cyl(tt, "Wheel", 1.4, 3.4, cf * CFrame.new(sx, 1.7, z), M.SmoothPlastic, C.tyre) end end
	K.sign(m, K.at(-2066, -3374, 90), "Ranger parking", "TOW TRUCK BAY")
	done()
	return m
end

return X
