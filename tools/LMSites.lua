-- Timberline Forest landmarks: one function per site. Needs LMKit (K), ForestGen (G) and ForestLink (L, for editBox). Studio only.
local S = {}
local K, G, L
local C
local M = Enum.Material
local T = workspace.Terrain
local OFF = 2

function S.setup(k, g, l) K, G, L = k, g, l C = K.C return S end

local function V2(x, z) return Vector2.new(x, z) end
local function smooth(t) if t <= 0 then return 0 elseif t >= 1 then return 1 end return t * t * (3 - 2 * t) end
local function yawTo(fx, fz) return math.deg(math.atan2(-fx, -fz)) end
S.yawTo = yawTo

function S.spur(pts, hw, mat, maxGrade)
	maxGrade = maxGrade or 0.1
	local P = {}
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local n = math.max(1, math.ceil((b - a).Magnitude / 4))
		for k = 0, n - (i < #pts - 1 and 1 or 0) do P[#P + 1] = a:Lerp(b, k / n) end
	end
	local H = {}
	for i, p in ipairs(P) do H[i] = K.gy(p.X, p.Y) end
	for _ = 1, 6 do
		local H2 = {}
		for i = 1, #H do
			local s, n = 0, 0
			for k = math.max(1, i - 4), math.min(#H, i + 4) do s += H[k] n += 1 end
			H2[i] = s / n
		end
		H2[1], H2[#H] = H[1], H[#H]
		H = H2
	end
	for _ = 1, 3 do
		for i = 2, #H - 1 do H[i] = math.clamp(H[i], H[i - 1] - maxGrade * 4, H[i - 1] + maxGrade * 4) end
		for i = #H - 1, 2, -1 do H[i] = math.clamp(H[i], H[i + 1] - maxGrade * 4, H[i + 1] + maxGrade * 4) end
	end
	local function near(x, z)
		local best, bh = 1e9, 0
		for i = 1, #P - 1 do
			local a, b = P[i], P[i + 1]
			local ab = b - a
			local t = math.clamp((V2(x, z) - a):Dot(ab) / ab:Dot(ab), 0, 1)
			local d = (V2(x, z) - (a + ab * t)).Magnitude
			if d < best then best = d bh = H[i] + (H[i + 1] - H[i]) * t end
		end
		return best, bh
	end
	local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
	for _, p in ipairs(P) do x0 = math.min(x0, p.X) x1 = math.max(x1, p.X) z0 = math.min(z0, p.Y) z1 = math.max(z1, p.Y) end
	local pad = hw + 14
	local n = L.editBox(x0 - pad, x1 + pad, z0 - pad, z1 + pad, function(x, z, h, m)
		local d, hr = near(x, z)
		if d < hw then return hr, mat
		elseif d < hw + 12 then
			local w = smooth((d - hw) / 12)
			local nh = hr + (h - hr) * w
			if math.abs(nh - h) > 0.05 then return nh end
		end
	end)
	local cleared = 0
	for _, cell in ipairs(workspace.Timberline.Nature:GetChildren()) do
		for _, grp in ipairs(cell:GetChildren()) do
			for _, p in ipairs(grp:GetChildren()) do
				if p:IsA("BasePart") then
					local d = near(p.Position.X, p.Position.Z)
					if d < hw + ((grp.Name == "Trees") and 8 or 3) then p:Destroy() cleared += 1 end
				end
			end
		end
	end
	return n, cleared, P, H
end

function S.flatten(x, z, r, y, mat, edge)
	edge = edge or 16
	return L.editBox(x - r - edge, x + r + edge, z - r - edge, z + r + edge, function(cx, cz, h, m)
		local d = math.sqrt((cx - x) ^ 2 + (cz - z) ^ 2)
		if d < r then return y, mat
		elseif d < r + edge then
			local w = smooth((d - r) / edge)
			local nh = y + (h - y) * w
			if math.abs(nh - h) > 0.05 then return nh end
		end
	end)
end

function S.pond(x, z, rx, rz, yaw, wl, depth, bankMat)
	local ca, sa = math.cos(math.rad(yaw)), math.sin(math.rad(yaw))
	local r = math.max(rx, rz) + 12
	local x0, z0 = math.floor((x - r) / 4) * 4, math.floor((z - r) / 4) * 4
	local x1, z1 = math.ceil((x + r) / 4) * 4, math.ceil((z + r) / 4) * 4
	local region = Region3.new(Vector3.new(x0, -16, z0), Vector3.new(x1, 32, z1))
	local mats, occs = T:ReadVoxels(region, 4)
	local sx, sy, sz = mats.Size.X, mats.Size.Y, mats.Size.Z
	for i = 1, sx do
		local cx = x0 + (i - 1) * 4 + 2
		for k = 1, sz do
			local cz = z0 + (k - 1) * 4 + 2
			local dx, dz = cx - x, cz - z
			local u, v = (dx * ca + dz * sa) / rx, (-dx * sa + dz * ca) / rz
			local e = math.sqrt(u * u + v * v)
			if e < 1.25 then
				local bottom
				if e < 1 then bottom = wl - depth * (1 - e * e) - 0.6 else bottom = nil end
				if bottom then
					local hh = bottom - OFF
					for j = 1, sy do
						local yb = -16 + (j - 1) * 4
						local ol = math.clamp((hh - yb) / 4, 0, 1)
						if ol > 0 and not (wl > yb and ol < 0.5) then
							mats[i][j][k] = ((hh - yb) > 6) and M.Ground or (bankMat or M.Mud) occs[i][j][k] = ol
						elseif wl > yb then
							mats[i][j][k] = M.Water occs[i][j][k] = math.clamp((wl - yb) / 4, 0, 1)
						else
							mats[i][j][k] = M.Air occs[i][j][k] = 0
						end
					end
				else
					for j = sy, 1, -1 do
						if mats[i][j][k] ~= M.Air and mats[i][j][k] ~= M.Water and occs[i][j][k] > 0 then
							if mats[i][j][k] == M.Grass or mats[i][j][k] == M.LeafyGrass then mats[i][j][k] = bankMat or M.Mud end
							break
						end
					end
				end
			end
		end
	end
	T:FillRegion(region, 4, M.Air)
	T:WriteVoxels(region, 4, mats, occs)
end

local function newSite(name, x, z, r)
	local m, f = K.root(name)
	K.clearCircle(x, z, r)
	return m, function()
		K.cull(m, x, z, r + 40, 1600, 900)
		m.Parent = f
	end
end

local function fogPuffs(m, pts, y)
	for _, p in ipairs(pts) do
		local e = K.P(m, "Fog", Vector3.new(40, 1, 40), CFrame.new(p.X, y(p.X, p.Y) + 1.5, p.Y), M.SmoothPlastic, C.hole, "deco")
		e.Transparency = 1
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
		pe.Color = ColorSequence.new(Color3.fromRGB(200, 205, 210))
		pe.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 18), NumberSequenceKeypoint.new(1, 34)})
		pe.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.86), NumberSequenceKeypoint.new(0.7, 0.88), NumberSequenceKeypoint.new(1, 1)})
		pe.Lifetime = NumberRange.new(14, 20)
		pe.Rate = 0.7
		pe.Speed = NumberRange.new(0.6, 1.4)
		pe.SpreadAngle = Vector2.new(180, 8)
		pe.Rotation = NumberRange.new(0, 360)
		pe.RotSpeed = NumberRange.new(-4, 4)
		pe.LightInfluence = 1
		pe.Parent = e
	end
end

local function roadPoint(R, i, lat)
	local s = R.samples
	local a, b = s[math.max(1, i - 2)], s[math.min(#s, i + 2)]
	local dx, dz = b.x - a.x, b.z - a.z
	local l = math.sqrt(dx * dx + dz * dz)
	dx, dz = dx / l, dz / l
	local nx, nz = -dz, dx
	return s[i].x + nx * lat, s[i].z + nz * lat, -nx * (lat > 0 and 1 or -1), -nz * (lat > 0 and 1 or -1)
end

function S.hollow()
	local x0, z0 = -6750, -1800
	local m, done = newSite("HollowVillage", x0, z0, 210)
	local R = G.ROADS[2]
	local rng = Random.new(41)
	local spots = {{565, 30}, {577, -30}, {583, 31}, {595, -30}, {559, -32}, {589, 32}, {571, -31}}
	for idx, s in ipairs(spots) do
		local px, pz, fx, fz = roadPoint(R, s[1], s[2])
		local w, d, h = rng:NextInteger(18, 24), rng:NextInteger(15, 19), rng:NextInteger(10, 14)
		local back = d / 2 + 6
		px, pz = px - fx * back + fx * 6, pz - fz * back + fz * 6
		local cf = K.site(px, pz, yawTo(fx, fz), w, d)
		local walls = ({Color3.fromRGB(110, 98, 84), Color3.fromRGB(96, 92, 86), Color3.fromRGB(118, 104, 92), Color3.fromRGB(88, 80, 70)})[idx % 4 + 1]
		local hm = K.gable(m, cf, w, d, h, {name = "Ruin", broken = (idx % 3 ~= 0), wall = walls, wallMat = (idx % 2 == 0) and M.WoodPlanks or M.Brick, roof = C.roofGrey, chimney = (idx % 2 == 1), found = 1})
		if idx % 3 == 0 then
			for _, g in ipairs(hm:GetChildren()) do if g.Name == "Glass" then g.Material = M.SmoothPlastic g.Color = C.hole end end
		end
		for k = 1, 3 do
			local ox, oz = rng:NextNumber(-w / 2, w / 2), (rng:NextNumber() < 0.5 and -1 or 1) * (d / 2 + 1)
			local p = cf * Vector3.new(ox, 0, oz)
			K.asset(m, ({"Bush", "Fern", "BerryBush"})[k], K.at(p.X, p.Z, rng:NextNumber(0, 360)), rng:NextNumber(0.9, 1.5))
		end
		local fa, fb = cf * Vector3.new(-w / 2 - 2, 0, -d / 2 - 5), cf * Vector3.new(w / 2 + 2, 0, -d / 2 - 5)
		K.fence(m, fa, fb, true)
	end
	do
		local px, pz, fx, fz = roadPoint(R, 577, -95)
		local yaw = yawTo(fx, fz)
		local cf = K.site(px, pz, yaw, 24, 44)
		local ch = Instance.new("Model") ch.Name = "Church" ch.Parent = m
		K.P(ch, "Foundation", Vector3.new(25, 3, 45), cf * CFrame.new(0, -1, 0), M.Cobblestone, C.darkStone)
		K.P(ch, "Nave", Vector3.new(22, 17, 42), cf * CFrame.new(0, 0.5 + 8.5, 0), M.Cobblestone, Color3.fromRGB(120, 118, 112))
		K.W(ch, "Roof", Vector3.new(43, 9, 12), cf * CFrame.new(-6, 17.5 + 4.5, 0) * CFrame.Angles(0, math.pi / 2, 0), M.Slate, C.roofGrey)
		for k = -1, 1 do
			K.P(ch, "Rafter", Vector3.new(13, 0.8, 0.8), cf * CFrame.new(6, 17.5 + 4.5, k * 12) * CFrame.Angles(0, 0, math.rad(-37)), M.Wood, C.oldWood)
		end
		K.P(ch, "Tower", Vector3.new(10, 30, 10), cf * CFrame.new(0, 0.5 + 15, -24), M.Cobblestone, Color3.fromRGB(112, 110, 104))
		K.P(ch, "TowerTop", Vector3.new(11, 1.2, 11), cf * CFrame.new(0, 30.5, -24), M.Cobblestone, C.darkStone)
		K.W(ch, "Spire", Vector3.new(10, 8, 5), cf * CFrame.new(0, 31 + 4, -26.5), M.Slate, C.roofGrey)
		K.P(ch, "Belfry", Vector3.new(4, 5, 0.3), cf * CFrame.new(0, 24, -29.1), M.SmoothPlastic, C.hole, "deco")
		K.P(ch, "Doorway", Vector3.new(5, 9, 0.3), cf * CFrame.new(0, 5, -29.1), M.SmoothPlastic, C.hole, "deco")
		for _, sx in ipairs({-1, 1}) do
			for k = -1, 1 do
				K.P(ch, "Window", Vector3.new(0.3, 7, 3), cf * CFrame.new(sx * 11.05, 9, k * 11), M.SmoothPlastic, C.hole, "deco")
			end
		end
		local gy = Instance.new("Model") gy.Name = "Graveyard" gy.Parent = m
		for r = 0, 2 do
			for c = 0, 4 do
				local p = cf * Vector3.new(24 + c * 6, 0, -12 + r * 9)
				local gcf = K.at(p.X, p.Z, yaw + rng:NextNumber(-8, 8)) * CFrame.Angles(math.rad(rng:NextNumber(-10, 10)), 0, math.rad(rng:NextNumber(-8, 8)))
				K.P(gy, "Headstone", Vector3.new(2.4, rng:NextNumber(2.6, 3.6), 0.6), gcf * CFrame.new(0, 1.2, 0), M.Slate, Color3.fromRGB(120, 122, 120))
			end
		end
		local g1, g2, g3 = cf * Vector3.new(20, 0, -18), cf * Vector3.new(52, 0, -18), cf * Vector3.new(52, 0, 10)
		K.fence(gy, g1, g2, true, Color3.fromRGB(60, 60, 62))
		K.fence(gy, g2, g3, true, Color3.fromRGB(60, 60, 62))
		K.asset(m, "DeadTree", K.at((cf * Vector3.new(40, 0, 16)).X, (cf * Vector3.new(40, 0, 16)).Z, 30), 1.3)
	end
	do
		local px, pz = roadPoint(R, 583, -62)
		local cf = K.at(px, pz, 0)
		local w = Instance.new("Model") w.Name = "Well" w.Parent = m
		K.Cyl(w, "Ring", 3, 7, cf * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.pi / 2), M.Cobblestone, C.stone)
		K.Cyl(w, "Water", 0.2, 6, cf * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, 0, math.pi / 2), M.SmoothPlastic, Color3.fromRGB(20, 30, 30), "deco")
		for _, sx in ipairs({-3, 3}) do K.P(w, "Post", Vector3.new(0.6, 7, 0.6), cf * CFrame.new(sx, 3.5, 0), M.Wood, C.oldWood) end
		K.W(w, "Roof", Vector3.new(8, 2, 3), cf * CFrame.new(0, 8, -1.5), M.WoodPlanks, C.oldWood)
		K.W(w, "Roof", Vector3.new(8, 2, 3), cf * CFrame.new(0, 8, 1.5) * CFrame.Angles(0, math.pi, 0), M.WoodPlanks, C.oldWood)
	end
	for k = 1, 9 do
		local a = rng:NextNumber(0, math.pi * 2)
		local rr = rng:NextNumber(70, 190)
		local px, pz = x0 + math.cos(a) * rr, z0 + math.sin(a) * rr
		if G.pathClear(px, pz) > 14 then K.asset(m, "DeadTree", K.at(px, pz, rng:NextNumber(0, 360)), rng:NextNumber(0.9, 1.5)) end
	end
	do
		local px, pz, fx, fz = roadPoint(R, 571, 26)
		local cf = K.at(px, pz, yawTo(fx, fz) + 70) * CFrame.Angles(0, 0, math.rad(4))
		local car = Instance.new("Model") car.Name = "OldCar" car.Parent = m
		K.P(car, "Body", Vector3.new(7, 2.6, 15), cf * CFrame.new(0, 2.1, 0), M.CorrodedMetal, C.rust)
		K.P(car, "Top", Vector3.new(6.4, 2.2, 7), cf * CFrame.new(0, 4.5, 1), M.CorrodedMetal, C.rust)
		K.P(car, "Windows", Vector3.new(6.5, 1.6, 6.6), cf * CFrame.new(0, 4.6, 1), M.SmoothPlastic, C.hole, "deco")
		for _, z in ipairs({-5, 5}) do for _, sx in ipairs({-1, 1}) do K.Cyl(car, "Wheel", 1.2, 2.8, cf * CFrame.new(sx * 3.3, 0.9, z), M.SmoothPlastic, C.tyre) end end
	end
	for _, e in ipairs({{601, -24}, {559, 24}}) do
		local px, pz, fx, fz = roadPoint(R, e[1], e[2])
		local cfS = K.at(px, pz, 0)
		K.sign(m, CFrame.lookAt(cfS.Position, cfS.Position - Vector3.new(fx, 0, fz)), "Hollow village", "ABANDONED")
	end
	local fog = {}
	for k = 1, 6 do local a = k / 6 * math.pi * 2 fog[k] = V2(x0 + 20 + math.cos(a) * 60, z0 + math.sin(a) * 70) end
	fogPuffs(m, fog, function(x, z) return (K.gy(x, z)) end)
	done()
	return m
end

function S.lakeside()
	local x0, z0 = -4700, -4650
	local m, done = newSite("LakesideVillage", x0, z0, 200)
	local rng = Random.new(77)
	S.spur({V2(-4728, -4356), V2(-4720, -4430), V2(-4705, -4500)}, 8, M.Ground, 0.1)
	local lx, lz = -4858 - x0, -4924 - z0
	local ll = math.sqrt(lx * lx + lz * lz)
	lx, lz = lx / ll, lz / ll
	do
		local cf = K.site(x0 - 10, z0 + 130, yawTo(0, 1), 26, 18)
		K.gable(m, cf, 26, 18, 12, {name = "GeneralStore", wall = Color3.fromRGB(150, 110, 75), wallMat = M.WoodPlanks, roof = C.roofGreen, porch = true, windows = 3, chimney = true, light = true})
		K.sign(m, cf * CFrame.new(19, 0, -6) * CFrame.Angles(0, math.pi, 0), "General store", "LAKESIDE")
		for k = -1, 1, 2 do K.lamp(m, K.at((cf * Vector3.new(k * 16, 0, -12)).X, (cf * Vector3.new(k * 16, 0, -12)).Z, 0)) end
		K.picnic(m, K.at((cf * Vector3.new(20, 0, 4)).X, (cf * Vector3.new(20, 0, 4)).Z, 20))
	end
	local base = math.atan2(lz, lx)
	for k = -4, 4 do
		local a = base + k * 0.22
		local rr = 150 + (k % 2) * 8
		local px, pz = x0 + math.cos(a) * rr, z0 + math.sin(a) * rr
		local fx, fz = math.cos(a), math.sin(a)
		local w, d = rng:NextInteger(15, 19), rng:NextInteger(13, 16)
		local cf = K.site(px, pz, yawTo(fx, fz), w, d)
		local roofs = {C.roofBrown, C.roofGreen, C.roofRed, C.roofGrey}
		K.cabin(m, cf, w, d, {roof = roofs[(k + 5) % 4 + 1], lit = (k % 2 == 0), light = (k % 3 == 0)})
		if k % 2 == 0 then K.campfire(m, K.at((cf * Vector3.new(0, 0, -d / 2 - 14)).X, (cf * Vector3.new(0, 0, -d / 2 - 14)).Z, 0), true) end
		K.bench(m, K.at((cf * Vector3.new(w / 2 + 4, 0, -d / 2 - 6)).X, (cf * Vector3.new(w / 2 + 4, 0, -d / 2 - 6)).Z, yawTo(-fx, -fz) + 180))
		K.logPile(m, K.at((cf * Vector3.new(w / 2 + 2.5, 0, d / 4)).X, (cf * Vector3.new(w / 2 + 2.5, 0, d / 4)).Z, yawTo(fx, fz) + 90), 6, 2, 1.4)
	end
	local cx, cz = x0 + 95, z0 + 10
	local tents = {Color3.fromRGB(190, 70, 50), Color3.fromRGB(60, 110, 160), Color3.fromRGB(210, 170, 60), Color3.fromRGB(80, 140, 80), Color3.fromRGB(196, 180, 140)}
	for k = 1, 5 do
		local a = k / 5 * math.pi * 2
		local px, pz = cx + math.cos(a) * 30, cz + math.sin(a) * 30
		K.tent(m, K.at(px, pz, math.deg(-a) + 90), tents[k], rng:NextNumber(0.9, 1.15))
	end
	K.campfire(m, K.at(cx, cz, 0), true)
	for k = 1, 4 do local a = k / 4 * math.pi * 2 + 0.4 K.bench(m, K.at(cx + math.cos(a) * 9, cz + math.sin(a) * 9, math.deg(-a) - 90)) end
	K.picnic(m, K.at(cx + 50, cz - 20, 10))
	K.picnic(m, K.at(cx + 48, cz + 18, -15))
	K.sign(m, K.at(cx - 40, cz + 40, 135), "Campsite", "LAKESIDE")
	local sx, sz = -4858 + lx * 6, -4924 + lz * 6
	local startX, startZ = x0 + lx * 150, z0 + lz * 150
	S.spur({V2(startX, startZ), V2(sx - lx * 10, sz - lz * 10)}, 4, M.Ground, 0.12)
	do
		local wl = -4
		local yaw = yawTo(lx, lz)
		local jt = Instance.new("Model") jt.Name = "Jetty" jt.Parent = m
		local len = 48
		local base3 = Vector3.new(sx - lx * 8, wl + 2.2, sz - lz * 8)
		local cfJ = CFrame.new(base3) * CFrame.Angles(0, math.rad(yaw), 0)
		K.P(jt, "Deck", Vector3.new(8, 0.6, len), cfJ * CFrame.new(0, 0, -len / 2), M.WoodPlanks, C.plank)
		K.P(jt, "End", Vector3.new(18, 0.6, 8), cfJ * CFrame.new(0, 0, -len - 4), M.WoodPlanks, C.plank)
		for k = 0, 6 do
			for _, s2 in ipairs({-1, 1}) do
				K.Cyl(jt, "Pile", 7, 0.9, cfJ * CFrame.new(s2 * 3.6, -2.8, -k * 8 - 2) * CFrame.Angles(0, 0, math.pi / 2), M.Wood, C.darkWood)
			end
		end
		for _, s2 in ipairs({-1, 1}) do
			K.Cyl(jt, "Pile", 7, 0.9, cfJ * CFrame.new(s2 * 8.6, -2.8, -len - 4) * CFrame.Angles(0, 0, math.pi / 2), M.Wood, C.darkWood)
			local bcf = cfJ * CFrame.new(s2 * 8, -1.9, -len + 10) * CFrame.Angles(0, math.rad(s2 * 4), 0)
			local b = Instance.new("Model") b.Name = "Rowboat" b.Parent = jt
			K.P(b, "Hull", Vector3.new(4.4, 1.6, 11), bcf, M.WoodPlanks, Color3.fromRGB(150, 60, 45))
			K.W(b, "Bow", Vector3.new(4.4, 1.6, 3), bcf * CFrame.new(0, 0, -7), M.WoodPlanks, Color3.fromRGB(150, 60, 45))
			K.P(b, "Seat", Vector3.new(4.2, 0.3, 1.2), bcf * CFrame.new(0, 0.6, 1), M.WoodPlanks, C.plank, "deco")
		end
		local bp = cfJ * Vector3.new(10, 0, 8)
		K.bench(m, K.at(bp.X, bp.Z, yaw))
		K.lamp(m, CFrame.new(cfJ * Vector3.new(4.6, 0.3, -len - 7)) * CFrame.Angles(0, math.rad(yaw), 0))
	end
	for k = -3, 3, 2 do
		local a = base + k * 0.22
		K.lamp(m, K.at(x0 + math.cos(a) * 128, z0 + math.sin(a) * 128, math.deg(-a) + 90))
	end
	K.sign(m, K.at(-4740, -4440, 180), "Lakeside village", "CABINS AND CAMPSITE")
	done()
	return m
end

function S.logging()
	local x0, z0 = -2650, -7650
	local m, done = newSite("LoggingCamp", x0, z0, 210)
	local rng = Random.new(19)
	S.spur({V2(-2726, -7748), V2(-2705, -7720), V2(-2660, -7665)}, 9, M.Ground, 0.1)
	local y0 = K.gy(x0, z0)
	do
		local cf = K.site(x0, z0 - 20, 0, 44, 26)
		local sm = Instance.new("Model") sm.Name = "Sawmill" sm.Parent = m
		K.P(sm, "Floor", Vector3.new(44, 1.4, 26), cf * CFrame.new(0, 0.2, 0), M.Concrete, C.stone)
		for _, sx in ipairs({-21, -7, 7, 21}) do
			for _, sz in ipairs({-12, 12}) do K.P(sm, "Post", Vector3.new(1.2, 16, 1.2), cf * CFrame.new(sx, 8.7, sz), M.Wood, C.darkWood) end
		end
		K.W(sm, "Roof", Vector3.new(47, 5, 15), cf * CFrame.new(0, 19.2, -7.5), M.CorrodedMetal, Color3.fromRGB(120, 115, 105))
		K.W(sm, "Roof", Vector3.new(47, 5, 15), cf * CFrame.new(0, 19.2, 7.5) * CFrame.Angles(0, math.pi, 0), M.CorrodedMetal, Color3.fromRGB(120, 115, 105))
		K.P(sm, "SawTable", Vector3.new(36, 3.2, 4), cf * CFrame.new(0, 2.5, 0), M.Metal, C.metal)
		K.Cyl(sm, "Blade", 0.4, 9, cf * CFrame.new(2, 4.6, 0) * CFrame.Angles(0, math.pi / 2, 0), M.Metal, Color3.fromRGB(200, 200, 205))
		K.P(sm, "BladeGuard", Vector3.new(3, 3, 1.6), cf * CFrame.new(2, 8.4, 0), M.Metal, Color3.fromRGB(200, 160, 40))
		K.Cyl(sm, "LogOnTable", 18, 3, cf * CFrame.new(-9, 5.6, 0), M.Wood, C.log)
		K.P(sm, "Planks", Vector3.new(14, 3.4, 5), cf * CFrame.new(12, 0.9 + 1.7, 7.5), M.Wood, C.plank)
		K.P(sm, "Planks", Vector3.new(10, 2.2, 5), cf * CFrame.new(-12, 0.9 + 1.1, 7.5), M.Wood, C.plank)
		local dust = K.P(sm, "Sawdust", Vector3.new(7, 7, 7), cf * CFrame.new(27, -1.5, 6), M.Sand, Color3.fromRGB(205, 175, 120))
		dust.Shape = Enum.PartType.Ball
	end
	for k = 0, 4 do
		local px, pz = x0 - 70 + k * 30, z0 + 40 + (k % 2) * 10
		K.logPile(m, K.at(px, pz, 90 + rng:NextNumber(-6, 6)), 22, 4, 2.6)
	end
	K.truck(m, K.at(x0 + 80, z0 + 20, 180), Color3.fromRGB(180, 140, 40), true)
	K.truck(m, K.at(x0 + 100, z0 + 20, 180), Color3.fromRGB(70, 110, 140), false)
	do
		local cf = K.at(x0 - 40, z0 + 75, 20)
		local cr = Instance.new("Model") cr.Name = "Loader" cr.Parent = m
		K.P(cr, "Base", Vector3.new(8, 3, 8), cf * CFrame.new(0, 1.5, 0), M.Metal, Color3.fromRGB(200, 160, 40))
		K.P(cr, "Mast", Vector3.new(1.6, 18, 1.6), cf * CFrame.new(0, 12, 0), M.Metal, Color3.fromRGB(200, 160, 40))
		K.P(cr, "Boom", Vector3.new(1.4, 1.4, 22), cf * CFrame.new(0, 19, -9) * CFrame.Angles(math.rad(12), 0, 0), M.Metal, Color3.fromRGB(200, 160, 40))
		K.P(cr, "Cable", Vector3.new(0.2, 9, 0.2), cf * CFrame.new(0, 12.2, -19), M.Metal, C.metal, "deco")
		K.P(cr, "Grab", Vector3.new(3, 1.6, 2), cf * CFrame.new(0, 7.4, -19), M.Metal, C.metal)
	end
	do
		local cf = K.site(x0 + 70, z0 - 60, yawTo(-1, 0.3), 18, 14)
		K.gable(m, cf, 18, 14, 10, {name = "Office", wall = Color3.fromRGB(150, 120, 80), roof = C.roofRed, windows = 2, porch = true, light = true})
		local cf2 = K.site(x0 - 75, z0 - 60, yawTo(1, 0.2), 32, 14)
		K.gable(m, cf2, 32, 14, 10, {name = "Bunkhouse", wall = C.log, wallMat = M.Wood, roof = C.roofGreen, windows = 4, chimney = true, lit = true})
		K.campfire(m, K.at(x0 - 50, z0 - 35, 0), true)
		K.bench(m, K.at(x0 - 50, z0 - 26, 180))
		K.bench(m, K.at(x0 - 58, z0 - 38, 90))
	end
	do
		local cf = K.at(x0 + 40, z0 - 75, 0)
		for _, sz in ipairs({-5, 5}) do
			K.Cyl(m, "FuelTank", 14, 7, cf * CFrame.new(0, 5, sz), M.Metal, Color3.fromRGB(170, 50, 40))
			for _, sx in ipairs({-5, 5}) do K.P(m, "Stand", Vector3.new(1, 3, 6), cf * CFrame.new(sx, 1.5, sz), M.Metal, C.metal) end
		end
	end
	for k = 1, 40 do
		local a = rng:NextNumber(0, math.pi * 2)
		local rr = rng:NextNumber(120, 205)
		local px, pz = x0 + math.cos(a) * rr, z0 + math.sin(a) * rr
		if G.pathClear(px, pz) > 12 then K.asset(m, "Stump", K.at(px, pz, rng:NextNumber(0, 360)), rng:NextNumber(0.9, 1.6), true) end
	end
	for k = 1, 6 do
		local a = rng:NextNumber(0, math.pi * 2)
		local px, pz = x0 + math.cos(a) * 150, z0 + math.sin(a) * 150
		if G.pathClear(px, pz) > 14 then K.asset(m, "Log", K.at(px, pz, rng:NextNumber(0, 360)), rng:NextNumber(1, 1.4), true) end
	end
	K.lamp(m, K.at(x0 + 30, z0 + 5, 0))
	K.lamp(m, K.at(x0 - 30, z0 + 5, 0))
	K.sign(m, K.at(-2725, -7700, yawTo(-1, 0)), "Logging camp", "SAWMILL")
	done()
	return m
end

function S.mine()
	local x0, z0 = -150, -7700
	local m, done = newSite("OldMine", x0, z0, 150)
	local rng = Random.new(5)
	S.spur({V2(-60, -8018), V2(-75, -7930), V2(-110, -7850), V2(-130, -7800)}, 9, M.Ground, 0.1)
	local y0 = K.gy(x0, z0)
	local hx, hz = x0 - 60, z0 + 75
	K.clearCircle(hx, hz, 110)
	local balls = {{0, 0, 48, 30}, {-30, 20, 40, 22}, {35, 10, 36, 16}, {5, 40, 42, 26}, {-45, -10, 30, 8}, {40, 45, 30, 18}}
	for _, b in ipairs(balls) do
		T:FillBall(Vector3.new(hx + b[1], y0 + b[4] - b[3] * 0.45, hz + b[2]), b[3], (b[3] > 38) and M.Rock or M.Slate)
	end
	local dx, dz = hx - x0, hz - z0
	local dl = math.sqrt(dx * dx + dz * dz)
	dx, dz = dx / dl, dz / dl
	local yaw = yawTo(-dx, -dz)
	local fd = 30
	for dd = 20, 130, 2 do
		if K.gy(x0 + dx * dd, z0 + dz * dd) > y0 + 12 then fd = dd break end
	end
	local portal = Vector3.new(x0 + dx * (fd - 4), y0, z0 + dz * (fd - 4))
	local cfP = CFrame.new(portal) * CFrame.Angles(0, math.rad(yaw), 0)
	T:FillBlock(cfP * CFrame.new(0, 7, 18), Vector3.new(14, 14, 44), M.Air)
	T:FillBlock(cfP * CFrame.new(0, -1.5, 18), Vector3.new(16, 3, 46), M.Ground)
	local tn = Instance.new("Model") tn.Name = "Tunnel" tn.Parent = m
	for k = 0, 4 do
		local f = cfP * CFrame.new(0, 0, k * 8 + 1)
		for _, sx in ipairs({-6, 6}) do K.P(tn, "Prop", Vector3.new(1.4, 12, 1.4), f * CFrame.new(sx, 6, 0), M.Wood, C.darkWood) end
		K.P(tn, "Cap", Vector3.new(14, 1.6, 1.6), f * CFrame.new(0, 12.6, 0), M.Wood, C.darkWood)
	end
	K.P(tn, "Dark", Vector3.new(12, 12, 0.5), cfP * CFrame.new(0, 6, 38), M.SmoothPlastic, C.hole)
	K.P(tn, "Lintel", Vector3.new(18, 2.4, 2.4), cfP * CFrame.new(0, 13.6, -0.5), M.Wood, C.darkWood)
	local lamp = K.P(tn, "TunnelLamp", Vector3.new(0.8, 1, 0.8), cfP * CFrame.new(0, 11, 12), M.Neon, Color3.fromRGB(255, 200, 120), "deco")
	local pl = Instance.new("PointLight") pl.Range = 20 pl.Brightness = 1.2 pl.Color = Color3.fromRGB(255, 190, 120) pl.Shadows = false pl.Parent = lamp
	K.sign(m, cfP * CFrame.new(-14, 0, -4) * CFrame.Angles(0, math.pi, 0), "Old mine", "KEEP OUT")
	local railLen = 70
	local cfR = cfP * CFrame.new(0, 0, 30 - railLen / 2 - 8)
	local rails = Instance.new("Model") rails.Name = "Rails" rails.Parent = m
	for _, sx in ipairs({-2.2, 2.2}) do K.P(rails, "Rail", Vector3.new(0.4, 0.5, railLen), cfR * CFrame.new(sx, 0.55, 0), M.Metal, C.rust) end
	for k = 0, math.floor(railLen / 5) do K.P(rails, "Sleeper", Vector3.new(6.4, 0.4, 1), cfR * CFrame.new(0, 0.2, -railLen / 2 + k * 5), M.Wood, C.darkWood, "deco") end
	for k = 0, 2 do
		local cc = cfR * CFrame.new(0, 0, -railLen / 2 + 8 + k * 9)
		local cart = Instance.new("Model") cart.Name = "MineCart" cart.Parent = m
		K.P(cart, "Bin", Vector3.new(5.4, 3.4, 6.5), cc * CFrame.new(0, 2.8, 0), M.CorrodedMetal, C.rust)
		K.P(cart, "Ore", Vector3.new(4.6, 0.8, 5.6), cc * CFrame.new(0, 4.3, 0), M.Slate, Color3.fromRGB(70, 66, 62), "deco")
		for _, sz in ipairs({-2, 2}) do for _, sx in ipairs({-2.2, 2.2}) do K.Cyl(cart, "Wheel", 0.5, 1.6, cc * CFrame.new(sx, 1.1, sz), M.Metal, C.metal, "deco") end end
	end
	do
		local cf = cfR * CFrame.new(0, 0, -railLen / 2 - 8)
		local tb = Instance.new("Model") tb.Name = "OreBin" tb.Parent = m
		for _, sx in ipairs({-5, 5}) do for _, sz in ipairs({-4, 4}) do K.P(tb, "Leg", Vector3.new(1, 10, 1), cf * CFrame.new(sx, 5, sz), M.Wood, C.darkWood) end end
		K.P(tb, "Bin", Vector3.new(12, 6, 10), cf * CFrame.new(0, 13, 0), M.WoodPlanks, C.oldWood)
		K.W(tb, "Chute", Vector3.new(4, 3, 6), cf * CFrame.new(0, 8.5, -7) * CFrame.Angles(0, math.pi, math.pi), M.Metal, C.rust)
	end
	do
		local cf = K.at(x0 + 60, z0 + 30, 30)
		local hf = Instance.new("Model") hf.Name = "Headframe" hf.Parent = m
		K.P(hf, "Collar", Vector3.new(12, 1.4, 12), cf * CFrame.new(0, 0.5, 0), M.Wood, C.darkWood)
		K.P(hf, "Shaft", Vector3.new(8, 0.3, 8), cf * CFrame.new(0, 1.25, 0), M.SmoothPlastic, C.hole, "deco")
		for _, sx in ipairs({-5, 5}) do
			for _, sz in ipairs({-5, 5}) do
				K.P(hf, "Leg", Vector3.new(1.2, 26, 1.2), cf * CFrame.new(sx * 0.7, 13, sz * 0.7) * CFrame.Angles(math.rad(-sz * 1.2), 0, math.rad(sx * 1.2)), M.Wood, C.darkWood)
			end
		end
		for _, y in ipairs({9, 18}) do
			K.P(hf, "Brace", Vector3.new(8, 0.8, 0.8), cf * CFrame.new(0, y, -3.6), M.Wood, C.darkWood)
			K.P(hf, "Brace", Vector3.new(8, 0.8, 0.8), cf * CFrame.new(0, y, 3.6), M.Wood, C.darkWood)
		end
		K.Cyl(hf, "Wheel", 0.8, 7, cf * CFrame.new(0, 27, 0) * CFrame.Angles(0, math.pi / 2, 0), M.Metal, C.rust)
		K.P(hf, "Head", Vector3.new(4, 1.2, 9), cf * CFrame.new(0, 26, 0), M.Wood, C.darkWood)
		K.fence(m, cf * Vector3.new(-9, 0, -9), cf * Vector3.new(9, 0, -9), false, C.darkWood)
	end
	local cfS = K.site(x0 + 40, z0 - 55, yawTo(-0.6, 0.8), 16, 12)
	K.gable(m, cfS, 16, 12, 9, {name = "MinersShack", wall = Color3.fromRGB(120, 90, 70), wallMat = M.WoodPlanks, roof = C.rust, roofMat = M.CorrodedMetal, windows = 1, chimney = true, lit = true})
	for k = 1, 3 do
		local px, pz = x0 + 30 + k * 18, z0 - 30 + (k % 2) * 12
		for j = 1, 4 do K.asset(m, "Rock", K.at(px + rng:NextNumber(-5, 5), pz + rng:NextNumber(-5, 5), rng:NextNumber(0, 360)), rng:NextNumber(0.8, 1.5), true) end
	end
	K.lamp(m, K.at(x0 + 25, z0 + 5, 0))
	K.lamp(m, K.at(x0 + 30, z0 + 50, 0))
	done()
	return m
end

function S.highland()
	local ex, ez = -6860, -8770
	local m, done = newSite("HighlandCamp", ex - 50, ez, 110)
	local cx, cz = ex - 70, ez - 10
	local y = K.gy(cx, cz)
	S.flatten(cx, cz, 34, y, nil, 18)
	S.flatten(ex - 18, ez, 14, K.gy(ex - 18, ez), M.Ground, 10)
	local cfH = K.site(cx - 18, cz - 18, yawTo(1, 0.6), 16, 12)
	K.cabin(m, cfH, 16, 12, {name = "RangerHut", roof = C.roofGreen, lit = true, light = true})
	for k = 1, 3 do
		local a = 0.8 + k * 0.7
		K.tent(m, K.at(cx + math.cos(a) * 20, cz + math.sin(a) * 20, math.deg(-a) + 90), ({Color3.fromRGB(200, 90, 40), Color3.fromRGB(70, 120, 90), Color3.fromRGB(60, 100, 170)})[k], 1)
	end
	K.campfire(m, K.at(cx + 4, cz + 4, 0), true)
	K.bench(m, K.at(cx + 4, cz + 13, 180))
	K.picnic(m, K.at(cx + 20, cz - 12, 30))
	local vx, vz = cx - 40, cz + 35
	K.bench(m, K.at(vx, vz, yawTo(-0.87, 0.5)))
	K.sign(m, K.at(ex - 30, ez + 16, yawTo(1, 0) + 180), "Highland camp", "VIEWPOINT")
	K.lamp(m, K.at(cx + 22, cz + 4, 0))
	done()
	return m
end

function S.mudbog()
	local x0, z0 = -5300, -3350
	local m, done = newSite("MudBog", x0, z0, 150)
	local rng = Random.new(11)
	S.spur({V2(-5152, -3348), V2(-5200, -3350), V2(-5230, -3352)}, 8, M.Ground, 0.1)
	local y0 = K.gy(x0, z0)
	local pits = {{-50, -40, 34, 14, 10}, {10, 30, 40, 16, -15}, {55, -35, 26, 12, 40}}
	L.editBox(x0 - 140, x0 + 100, z0 - 110, z0 + 110, function(x, z, h)
		local dx, dz = x - x0, z - z0
		if dx > 95 or dx < -135 or math.abs(dz) > 105 then return end
		local hh = y0
		local mat = M.Mud
		for _, p in ipairs(pits) do
			local ca, sa = math.cos(math.rad(p[5])), math.sin(math.rad(p[5]))
			local u, v = ((dx - p[1]) * ca + (dz - p[2]) * sa) / p[3], (-(dx - p[1]) * sa + (dz - p[2]) * ca) / p[4]
			local e = u * u + v * v
			if e < 1 then hh = math.min(hh, y0 - 2.2 * (1 - e)) end
		end
		if dz > 50 and dz < 95 and dx > -110 and dx < 70 then hh = hh + 1.3 * (0.5 + 0.5 * math.sin(dx / 7)) * (0.5 + 0.5 * math.cos(dz / 6)) end
		if dx < -95 then mat = M.Ground end
		local edge = math.min(95 - dx, dx + 135, 105 - math.abs(dz))
		if edge < 10 then mat = M.Ground end
		return hh, mat
	end)
	for k = 1, 26 do
		local px, pz = x0 - 120 + rng:NextNumber(-12, 12), z0 - 90 + k * 7 + rng:NextNumber(-3, 3)
		K.asset(m, "Rock", K.at(px, pz, rng:NextNumber(0, 360)), rng:NextNumber(1.4, 3.2), true)
	end
	for k = 0, 5 do
		local px, pz = x0 - 20 + k * 13, z0 + 72
		K.asset(m, "Log", K.at(px, pz, 90 + rng:NextNumber(-10, 10)), rng:NextNumber(1.3, 1.7), true)
	end
	for _, j in ipairs({{60, 10, 0}, {-60, 10, 180}}) do
		local cf = K.at(x0 + j[1], z0 + j[2], j[3])
		K.W(m, "Jump", Vector3.new(14, 4, 16), cf * CFrame.new(0, 1.8, 0), M.Ground, Color3.fromRGB(110, 85, 60))
	end
	local function tyres(a, b)
		local n = math.floor((b - a).Magnitude / 8)
		for k = 0, n do
			local p = a:Lerp(b, k / n)
			local cf = K.at(p.X, p.Y, 0)
			K.Cyl(m, "Tyre", 1.5, 4, cf * CFrame.new(0, 0.75, 0) * CFrame.Angles(0, 0, math.pi / 2), M.SmoothPlastic, C.tyre)
			K.Cyl(m, "Tyre", 1.5, 4, cf * CFrame.new(0, 2.25, 0) * CFrame.Angles(0, 0, math.pi / 2), M.SmoothPlastic, (k % 2 == 0) and C.tyre or Color3.fromRGB(200, 60, 40))
		end
	end
	tyres(V2(x0 - 130, z0 - 104), V2(x0 + 90, z0 - 104))
	tyres(V2(x0 + 94, z0 - 100), V2(x0 + 94, z0 - 20))
	tyres(V2(x0 + 94, z0 + 20), V2(x0 + 94, z0 + 100))
	do
		local cf = K.at(x0 + 96, z0, 90)
		local ar = Instance.new("Model") ar.Name = "Arch" ar.Parent = m
		for _, sx in ipairs({-17, 17}) do K.P(ar, "Pillar", Vector3.new(2, 16, 2), cf * CFrame.new(sx, 8, 0), M.Metal, Color3.fromRGB(60, 60, 64)) end
		local b = K.P(ar, "Banner", Vector3.new(36, 4, 0.6), cf * CFrame.new(0, 15, 0), M.SmoothPlastic, Color3.fromRGB(120, 80, 40))
		for _, face in ipairs({Enum.NormalId.Front, Enum.NormalId.Back}) do
			local gui = Instance.new("SurfaceGui") gui.Face = face gui.CanvasSize = Vector2.new(720, 80) gui.LightInfluence = 1 gui.Parent = b
			local t = Instance.new("TextLabel") t.BackgroundTransparency = 1 t.Size = UDim2.new(1, 0, 1, 0) t.Font = Enum.Font.GothamBlack t.TextScaled = true
			t.TextColor3 = Color3.fromRGB(250, 230, 190) t.Text = "MUD BOG" t.Parent = gui
		end
	end
	do
		local cf = K.site(x0 - 10, z0 - 125, 180, 34, 12)
		local bl = Instance.new("Model") bl.Name = "Bleachers" bl.Parent = m
		for k = 0, 2 do K.P(bl, "Step", Vector3.new(34, 1.4 + k * 1.6, 4), cf * CFrame.new(0, (1.4 + k * 1.6) / 2, -4 + k * 4), M.WoodPlanks, C.plank) end
		K.P(bl, "Rail", Vector3.new(34, 0.4, 0.4), cf * CFrame.new(0, 8.4, 6), M.Metal, C.metal)
		for _, sx in ipairs({-16, 16}) do K.P(bl, "Post", Vector3.new(0.4, 3, 0.4), cf * CFrame.new(sx, 6.8, 6), M.Metal, C.metal) end
	end
	for k = 0, 3 do
		local cf = K.at(x0 - 100 + k * 60, z0 - 112, 0)
		K.P(m, "FlagPole", Vector3.new(0.4, 12, 0.4), cf * CFrame.new(0, 6, 0), M.Metal, C.metal)
		K.P(m, "Flag", Vector3.new(4, 2.6, 0.1), cf * CFrame.new(2.2, 10.6, 0), M.Fabric, ({Color3.fromRGB(210, 60, 40), Color3.fromRGB(240, 200, 60), Color3.fromRGB(60, 130, 200), Color3.fromRGB(240, 240, 240)})[k + 1], "deco")
	end
	K.sign(m, K.at(-5170, -3330, yawTo(-1, 0)), "Mud bog", "ROCK CRAWL")
	done()
	return m
end

function S.mill(spurPts)
	local x0, z0 = -3700, -1700
	local m, done = newSite("OldMill", x0, z0, 90)
	if spurPts then S.spur(spurPts, 7, M.Ground, 0.1) end
	local y0 = K.gy(x0, z0)
	local px, pz = x0 - 20, z0 - 5
	S.pond(px, pz, 32, 22, 0, y0 - 0.8, 4, M.Mud)
	S.pond(px - 8, pz + 36, 22, 4.5, 80, y0 - 0.8, 2, M.Mud)
	local cf = K.site(x0 + 20, z0 - 5, yawTo(0, 1), 18, 16)
	K.gable(m, cf, 18, 16, 14, {name = "Mill", wall = Color3.fromRGB(150, 146, 136), wallMat = M.Cobblestone, roof = C.roofRed, windows = 2, chimney = false, lit = true})
	local wcf = cf * CFrame.new(9 + 2.5, 7, 0) * CFrame.Angles(0, math.pi, 0)
	local wh = Instance.new("Model") wh.Name = "WaterWheel" wh.Parent = m
	K.Cyl(wh, "Axle", 6, 1.2, wcf * CFrame.new(1.5, 0, 0), M.Metal, C.metal, "deco")
	K.Cyl(wh, "Rim", 3.4, 18, wcf, M.WoodPlanks, C.darkWood)
	K.Cyl(wh, "Hub", 3.8, 13, wcf, M.Wood, C.oldWood, "deco")
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		K.P(wh, "Paddle", Vector3.new(3.8, 0.5, 4.2), wcf * CFrame.Angles(a, 0, 0) * CFrame.new(0, 9.4, 0), M.WoodPlanks, C.oldWood, "deco")
	end
	do
		local bcf = CFrame.new(px - 6, y0 + 0.2, pz + 40) * CFrame.Angles(0, math.rad(100), 0)
		local br = Instance.new("Model") br.Name = "Footbridge" br.Parent = m
		K.P(br, "Deck", Vector3.new(6, 0.8, 18), bcf * CFrame.new(0, 0.6, 0), M.Cobblestone, C.stone)
		for _, sx in ipairs({-3, 3}) do K.P(br, "Wall", Vector3.new(0.8, 1.4, 18), bcf * CFrame.new(sx, 1.7, 0), M.Cobblestone, C.darkStone) end
	end
	for k = 0, 3 do K.P(m, "Sack", Vector3.new(2, 2.4, 1.6), cf * CFrame.new(6 + (k % 2) * 2.2, 1.7 + math.floor(k / 2) * 2.1, -10), M.Fabric, Color3.fromRGB(190, 170, 130)) end
	do
		local cc = cf * CFrame.new(-4, 0, -14) * CFrame.Angles(0, 0.4, 0)
		K.P(m, "CartBed", Vector3.new(5, 1, 8), cc * CFrame.new(0, 2.6, 0), M.WoodPlanks, C.plank)
		for _, sx in ipairs({-3, 3}) do K.Cyl(m, "CartWheel", 0.5, 4, cc * CFrame.new(sx, 2, 1), M.Wood, C.darkWood) end
		K.P(m, "Handle", Vector3.new(0.4, 0.4, 6), cc * CFrame.new(0, 2.4, -6) * CFrame.Angles(math.rad(-12), 0, 0), M.Wood, C.darkWood, "deco")
	end
	K.bench(m, K.at(px + 10, pz + 28, 0))
	K.fence(m, Vector3.new(x0 - 70, 0, z0 + 40), Vector3.new(x0 + 40, 0, z0 + 40), false, C.wood)
	K.sign(m, K.at(x0 + 40, z0 + 25, yawTo(0, 1) + 180), "Old mill", "MILL POND")
	done()
	return m
end

function S.ranger()
	local x0, z0 = -1985, -3385
	local m, done = newSite("RangerStation", x0, z0, 60)
	local cf = K.site(x0, z0 - 15, 180, 26, 16)
	K.gable(m, cf, 26, 16, 12, {name = "RangerStation", wall = C.log, wallMat = M.Wood, roof = C.roofGreen, porch = true, windows = 3, chimney = true, lit = true, light = true})
	K.sign(m, cf * CFrame.new(-17, 0, -12) * CFrame.Angles(0, math.pi, 0), "Ranger station", "TIMBERLINE FOREST")
	local fcf = cf * CFrame.new(16, 0, -14)
	K.P(m, "FlagPole", Vector3.new(0.5, 22, 0.5), fcf * CFrame.new(0, 11, 0), M.Metal, C.metal)
	K.P(m, "Flag", Vector3.new(6, 3.6, 0.1), fcf * CFrame.new(3.2, 19.8, 0), M.Fabric, Color3.fromRGB(50, 110, 60), "deco")
	do
		local bcf = K.at(x0 - 40, z0 + 40, 0)
		local tb = Instance.new("Model") tb.Name = "TrailMap" tb.Parent = m
		for _, sx in ipairs({-6, 6}) do K.P(tb, "Post", Vector3.new(0.8, 10, 0.8), bcf * CFrame.new(sx, 5, -0.6), M.Wood, C.darkWood) end
		K.W(tb, "Cap", Vector3.new(14, 1.4, 1.6), bcf * CFrame.new(0, 10.6, 0) * CFrame.Angles(0, 0, 0), M.WoodPlanks, C.roofGreen)
		local b = K.P(tb, "Board", Vector3.new(12.4, 7.6, 0.4), bcf * CFrame.new(0, 6, 0), M.WoodPlanks, Color3.fromRGB(96, 70, 48))
		local gui = Instance.new("SurfaceGui") gui.Face = Enum.NormalId.Back gui.CanvasSize = Vector2.new(496, 304) gui.LightInfluence = 1 gui.Parent = b
		local list = Instance.new("UIListLayout") list.Padding = UDim.new(0, 2) list.Parent = gui
		local cols_black = Color3.fromRGB(25, 25, 25)
		local function row(txt, col, size)
			local t = Instance.new("TextLabel") t.BackgroundTransparency = 1 t.Size = UDim2.new(1, -16, 0, size) t.Font = Enum.Font.GothamBold t.TextScaled = true
			t.TextXAlignment = Enum.TextXAlignment.Left t.TextColor3 = col t.Text = "  " .. txt t.Parent = gui
			if col == cols_black then t.TextStrokeColor3 = Color3.fromRGB(235, 225, 200) t.TextStrokeTransparency = 0 end
		end
		row("TRAILS", Color3.fromRGB(245, 235, 210), 46)
		local cols = {green = Color3.fromRGB(110, 200, 110), blue = Color3.fromRGB(110, 160, 235), red = Color3.fromRGB(235, 100, 90), black = cols_black}
		for _, t in ipairs(G.TRAILS) do
			local nm, lvl = t.name:match("^(.-) %((%a+)%)$")
			row(nm or t.name, cols[lvl] or Color3.new(1, 1, 1), 34)
		end
	end
	K.picnic(m, K.at(x0 + 20, z0 + 30, 0))
	K.picnic(m, K.at(x0 + 40, z0 + 22, 20))
	K.lamp(m, K.at(x0 - 20, z0 + 38, 180))
	done()
	return m
end

function S.tower(name, x, z)
	local bx, bz, by = x, z, K.gy(x, z)
	for dx = -60, 60, 10 do for dz = -60, 60, 10 do local y = K.gy(x + dx, z + dz) if y > by then bx, bz, by = x + dx, z + dz, y end end end
	local m, done = newSite(name, bx, bz, 24)
	S.flatten(bx, bz, 12, by - 0.5, M.Ground, 10)
	local cf = CFrame.new(bx, by - 0.5, bz)
	local h = 30
	for _, sx in ipairs({-1, 1}) do
		for _, sz in ipairs({-1, 1}) do
			K.P(m, "Leg", Vector3.new(1.2, h + 2, 1.2), cf * CFrame.new(sx * 5.4, (h + 2) / 2 - 1, sz * 5.4) * CFrame.Angles(math.rad(-sz * 2.5), 0, math.rad(sx * 2.5)), M.Wood, C.darkWood)
		end
	end
	for _, y in ipairs({8, 18}) do
		for _, sz in ipairs({-1, 1}) do K.P(m, "Brace", Vector3.new(11, 0.6, 0.6), cf * CFrame.new(0, y, sz * (5.4 - y * 0.044)), M.Wood, C.darkWood, "deco") end
		for _, sx in ipairs({-1, 1}) do K.P(m, "Brace", Vector3.new(0.6, 0.6, 11), cf * CFrame.new(sx * (5.4 - y * 0.044), y, 0), M.Wood, C.darkWood, "deco") end
	end
	K.P(m, "Platform", Vector3.new(12, 0.8, 12), cf * CFrame.new(0, h, 0), M.WoodPlanks, C.plank)
	K.P(m, "CabinBase", Vector3.new(10, 3.4, 10), cf * CFrame.new(0, h + 2.1, 0), M.WoodPlanks, C.wood)
	for _, sx in ipairs({-1, 1}) do for _, sz in ipairs({-1, 1}) do K.P(m, "CabinPost", Vector3.new(0.6, 4, 0.6), cf * CFrame.new(sx * 4.7, h + 5.8, sz * 4.7), M.Wood, C.darkWood) end end
	K.W(m, "Roof", Vector3.new(12, 3, 6), cf * CFrame.new(0, h + 9.3, -3), M.WoodPlanks, C.roofRed)
	K.W(m, "Roof", Vector3.new(12, 3, 6), cf * CFrame.new(0, h + 9.3, 3) * CFrame.Angles(0, math.pi, 0), M.WoodPlanks, C.roofRed)
	for k = 0, 9 do
		K.P(m, "Step", Vector3.new(3, 0.4, 1.4), cf * CFrame.new(7.6, 1 + k * 2.9, -6 + k * 1.3), M.WoodPlanks, C.plank, "deco")
	end
	K.P(m, "Stringer", Vector3.new(0.5, 0.5, 32), cf * CFrame.new(9.2, h / 2, 0) * CFrame.Angles(math.rad(-66), 0, 0), M.Wood, C.darkWood, "deco")
	K.sign(m, cf * CFrame.new(0, 0, 13), "Lookout", nil)
	done()
	return m
end

return S
