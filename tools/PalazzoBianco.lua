-- PalazzoBianco (PB): builds Highcrest house G2, Palazzo Bianco, on the top of the low hill (see the project doc
-- palazzo-bianco-plan.md). Uses DevTools.HighcrestKit (HK), HighcrestLux (HL) and HighcrestHouses (HH helpers).
-- Rebuild:  PB.init(HK, HL, HH); PB.build()  -> workspace.Highcrest.Houses.PalazzoBianco
-- The ground (platform at 49.5, garden terrace at 41) and the drive's climbing end come from DevTools.RichHills
-- (RH.SITES "Palazzo*", RH.rebuildPalazzoArea()).
-- Stage 1 (round 38): the estate gate + gatekeeper's lodge at the bottom of the drive, the private drive (cypresses,
-- no centre line, NoAI), the forecourt (kept clear for cars), its balustrades and piers, the coach house.
local PB = {}
local V = Vector3.new
local M = Enum.Material
local CS = game:GetService("CollectionService")
local HK, HL, HH, P

PB.PY = 49.5 -- platform (terrain surface, the drive's end)
PB.PT = 49.55 -- forecourt paving top
PB.GATE_D = 80 -- the gate stands this far along the drive (after the junction's give-way lines)
local STUCCO = Color3.fromRGB(246, 243, 236)
local STONE = Color3.fromRGB(226, 220, 205)
local STONE2 = Color3.fromRGB(206, 198, 180)
local DARKSTONE = Color3.fromRGB(150, 142, 128)
local PAVE = Color3.fromRGB(214, 206, 188)
local IRON = Color3.fromRGB(24, 24, 26)
local GOLD = Color3.fromRGB(201, 164, 92)
local FOLIAGE = Color3.fromRGB(42, 74, 44)
PB.STUCCO, PB.STONE, PB.STONE2, PB.DARKSTONE = STUCCO, STONE, STONE2, DARKSTONE

function PB.init(hk, hl, hh) HK = hk; HL = hl; HH = hh; P = hk.P; HH.init(HK, HL) end

local function ground() local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { workspace.Terrain }; return rp end
local function gy(p, up)
	local h = workspace:Raycast(V(p.X, (up or p.Y) + 60, p.Z), V(0, -200, 0), ground())
	return h and h.Position.Y or p.Y
end
PB.gy = gy

---------------------------------------------------------------------------------------------- shared pieces
-- classical stone balustrade from a to b (both at the walking level y): plinth, vase balusters, handrail; a pedestal at
-- each end and every <= 12 studs. Height to the top of the rail 3.65.
function PB.balustrade(parent, a, b, o)
	o = o or {}
	local m = HK.model(parent, o.name or "Balustrade")
	local flat = V(b.X - a.X, 0, b.Z - a.Z)
	local len = flat.Magnitude
	if len < 0.5 then return m end
	local cf = CFrame.lookAt(a, a + flat)
	local col = o.color or STONE
	P(m, "BalPlinth", V(1.1, 0.6, len), cf * CFrame.new(0, 0.3, -len / 2), col, M.Limestone)
	P(m, "BalRail", V(1.2, 0.45, len), cf * CFrame.new(0, 3.42, -len / 2), col, M.Limestone)
	P(m, "BalRailLip", V(1.35, 0.12, len), cf * CFrame.new(0, 3.71, -len / 2), HL.tint(col, 0.2), M.Limestone, { nc = true })
	-- pedestals
	local nP = math.max(1, math.ceil(len / 12))
	local peds = {}
	for i = 0, nP do peds[#peds + 1] = len * i / nP end
	for i, s in ipairs(peds) do
		if not (o.noEndPeds and (i == 1 or i == #peds)) then
			P(m, "BalPedestal", V(1.7, 3.9, 1.7), cf * CFrame.new(0, 1.95, -s), col, M.Limestone)
			P(m, "BalPedCap", V(2.0, 0.3, 2.0), cf * CFrame.new(0, 4.05, -s), HL.tint(col, 0.15), M.Limestone)
		end
	end
	-- balusters between pedestals, ~1.1 apart
	for i = 1, #peds - 1 do
		local s0, s1 = peds[i] + 1.1, peds[i + 1] - 1.1
		local n = math.max(0, math.floor((s1 - s0) / 1.1))
		for k = 0, n do
			local s = (n == 0) and (s0 + s1) / 2 or s0 + (s1 - s0) * k / n
			local base = cf * CFrame.new(0, 0.6, -s)
			HL.vcyl(m, "Baluster", 2.6, 0.38, base, col, M.Limestone)
			HL.ball(m, "BalusterBelly", 0.72, base * CFrame.new(0, 0.85, 0), col, M.Limestone, { nc = true })
			HL.vcyl(m, "BalusterNeck", 0.18, 0.6, base * CFrame.new(0, 2.32, 0), col, M.Limestone, { nc = true })
		end
	end
	return m
end

-- tall stone pier (rusticated bands, cornice cap, stone ball on top), ground g, top at yTop
function PB.pier(parent, p, g, yTop, w, o)
	o = o or {}
	local m = HK.model(parent, o.name or "Pier")
	w = w or 3.2
	local base = CFrame.new(p.X, 0, p.Z) * (o.rot or CFrame.new())
	local y0 = g - 2
	P(m, "PierShaft", V(w, yTop - y0, w), base + V(0, (y0 + yTop) / 2, 0), STONE, M.Limestone)
	P(m, "PierPlinth", V(w + 0.6, 1.4, w + 0.6), base + V(0, g + 0.2, 0), STONE2, M.Limestone)
	for y = g + 2.4, yTop - 2.2, 1.6 do
		P(m, "PierBand", V(w + 0.12, 0.18, w + 0.12), base + V(0, y, 0), STONE2, M.Limestone, { nc = true })
	end
	P(m, "PierCornice", V(w + 0.8, 0.5, w + 0.8), base + V(0, yTop + 0.25, 0), HL.tint(STONE, 0.12), M.Limestone)
	P(m, "PierCap", V(w + 0.3, 0.6, w + 0.3), base + V(0, yTop + 0.8, 0), STONE, M.Limestone)
	if o.ball ~= false then
		HL.vcyl(m, "BallNeck", 0.6, w * 0.45, base + V(0, yTop + 1.1, 0), STONE2, M.Limestone)
		HL.ball(m, "PierBall", w * 0.62, base + V(0, yTop + 1.7 + w * 0.31, 0), STONE, M.Limestone)
	end
	return m
end

-- wall lantern on a bracket, on a wall face at p, sticking out along 'out'
function PB.wallLantern(parent, p, out)
	local m = HK.model(parent, "WallLantern")
	local cf = CFrame.lookAt(p, p + out)
	P(m, "LanternPlate", V(0.8, 1.2, 0.15), cf * CFrame.new(0, 0, -0.08), IRON, M.Metal)
	P(m, "LanternArm", V(0.15, 0.15, 1.0), cf * CFrame.new(0, 0.3, -0.6), IRON, M.Metal, { nc = true })
	local lc = cf * CFrame.new(0, -0.3, -1.1)
	P(m, "LanternTop", V(0.9, 0.18, 0.9), lc * CFrame.new(0, 0.85, 0), IRON, M.Metal, { nc = true })
	P(m, "LanternGlass", V(0.65, 1.2, 0.65), lc, Color3.fromRGB(255, 226, 170), M.Neon, { nc = true, noShadow = true })
	P(m, "LanternBottom", V(0.8, 0.15, 0.8), lc * CFrame.new(0, -0.68, 0), IRON, M.Metal, { nc = true })
	HL.ball(m, "LanternFinial", 0.25, lc * CFrame.new(0, 1.05, 0), GOLD, M.Metal, { nc = true })
	return m
end

-- classical window on a wall: cf = centre of the opening at the wall's outer face (LookVector = out of the wall),
-- w x h opening. Glass, a cross bar, a stone surround, a sill and a hood (cornice) on top.
function PB.window(parent, cf, w, h, o)
	o = o or {}
	local m = HK.model(parent, "Window")
	P(m, "WinGlass", V(w, h, 0.12), cf * CFrame.new(0, 0, 0.4), HK.C.Glass, M.Glass, { t = 0.55, refl = 0.08 })
	P(m, "WinBar", V(0.18, h, 0.2), cf * CFrame.new(0, 0, 0.35), IRON, M.Metal, { nc = true })
	P(m, "WinBar", V(w, 0.18, 0.2), cf * CFrame.new(0, h * 0.18, 0.35), IRON, M.Metal, { nc = true })
	local sc = o.color or STONE
	P(m, "WinSurround", V(0.55, h + 1.1, 0.35), cf * CFrame.new(-w / 2 - 0.275, 0, -0.12), sc, M.Limestone)
	P(m, "WinSurround", V(0.55, h + 1.1, 0.35), cf * CFrame.new(w / 2 + 0.275, 0, -0.12), sc, M.Limestone)
	P(m, "WinSurround", V(w + 1.1, 0.55, 0.35), cf * CFrame.new(0, h / 2 + 0.275, -0.12), sc, M.Limestone)
	P(m, "WinSill", V(w + 1.6, 0.4, 0.7), cf * CFrame.new(0, -h / 2 - 0.2, -0.4), sc, M.Limestone) -- (all outside the wall face)
	P(m, "WinHood", V(w + 2.0, 0.45, 0.8), cf * CFrame.new(0, h / 2 + 0.9, -0.35), HL.tint(sc, 0.1), M.Limestone)
	P(m, "WinHoodTop", V(w + 1.6, 0.25, 0.6), cf * CFrame.new(0, h / 2 + 1.25, -0.3), sc, M.Limestone, { nc = true })
	return m
end

-- quoins: alternating long / short stone blocks up a building corner, only 0.12 proud of the walls.
-- O = the outer corner point (at the bottom), n1 / n2 = the two walls' outward normals (flat units), T = wall
-- thickness, from y0 to y1.
function PB.quoins(parent, O, n1, n2, T, y0, y1, color)
	local pr = 0.12
	local h = 1.1
	local k = 0
	local y = y0
	while y + h <= y1 + 0.01 do
		local Lq = (k % 2 == 0) and 2.0 or 1.3
		local a, b = n1, n2
		if k % 2 == 1 then a, b = n2, n1 end
		-- block lies against face 'a': across a from -T to +pr, along -b from +pr down to pr - Lq
		local ca = (-T + 0.06 + pr) / 2 -- (stops just short of the wall's inside face: no flicker indoors)
		local cb = (pr + (pr - Lq)) / 2
		local ctr = V(O.X, y + h / 2, O.Z) + a * ca + b * cb
		local cf = CFrame.fromMatrix(ctr, a, V(0, 1, 0))
		P(parent, "Quoin", V(T - 0.06 + pr, h - 0.08, Lq), cf, color or STONE, M.Limestone)
		y += h
		k += 1
	end
end

-- cypress tree (tall, narrow); trunk collides, foliage doesn't
-- level the ground round a building down to its floor (never raises it): flat within `inner` studs of the
-- footprint (rect of size w x d in rcf's X/Z), blending back to the land by `outer`. Asphalt (roads) is left alone.
-- `drop` = how far under the floor top the drawn surface ends up.
function PB.levelAround(rcf, w, d, floorTop, inner, outer, drop)
	local T = workspace.Terrain
	drop = drop or 0.3
	local c = rcf.Position
	local R = math.max(w, d) / 2 + outer + 4
	local reg = Region3.new(V(c.X - R, floorTop - 16, c.Z - R), V(c.X + R, floorTop + 24, c.Z + R)):ExpandToGrid(4)
	local mats, occ = T:ReadVoxels(reg, 4)
	local lo = reg.CFrame.Position - reg.Size / 2
	local sx, sy, sz = mats.Size.X, mats.Size.Y, mats.Size.Z
	local target = floorTop - drop - 2 -- (the surface is drawn ~2 above the cell level written)
	local changed = 0
	for x = 1, sx do
		for z = 1, sz do
			local wx, wz = lo.X + x * 4 - 2, lo.Z + z * 4 - 2
			local l = rcf:PointToObjectSpace(V(wx, rcf.Y, wz))
			local dx = math.max(0, math.abs(l.X) - w / 2)
			local dz = math.max(0, math.abs(l.Z) - d / 2)
			local dist = math.sqrt(dx * dx + dz * dz)
			if dist < outer then
				-- current surface level of this column (top of the solid cells)
				local top, topY, asphalt = nil, nil, false
				for y = sy, 1, -1 do
					if mats[x][y][z] ~= M.Air and occ[x][y][z] > 0 then
						top = y; topY = lo.Y + (y - 1) * 4 + 4 * occ[x][y][z]
						asphalt = mats[x][y][z] == M.Asphalt
						break
					end
				end
				if top and not asphalt then
					local k = (dist <= inner) and 0 or ((dist - inner) / (outer - inner))
					k = k * k * (3 - 2 * k)
					local want = target + (topY - target) * k
					if want < topY - 0.05 then
						for y = 1, sy do
							local y0 = lo.Y + (y - 1) * 4
							if y0 >= want then
								if occ[x][y][z] > 0 then mats[x][y][z] = M.Air; occ[x][y][z] = 0; changed += 1 end
							elseif y0 + 4 > want then
								local o = math.clamp((want - y0) / 4, 0, 1)
								if o < occ[x][y][z] then occ[x][y][z] = o; if mats[x][y][z] == M.Air then mats[x][y][z] = M.Grass end; changed += 1 end
							end
						end
					end
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
	return changed
end

-- bare ground only right under / round the stonework (grass blades poked up through paving and floors);
-- grass everywhere else in these boxes. Run once everything is built (it needs the parts to be there).
PB._bare = {}
function PB.bare(reg) table.insert(PB._bare, reg) end
function PB.groundFix(house)
	local T = workspace.Terrain
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { house }
	local function counts(p)
		if p.Transparency >= 0.95 or p:FindFirstAncestor("Cypress") then return false end
		local sz = p.Size -- (footprint of the part's world box)
		local w = math.abs(p.CFrame.RightVector.X) * sz.X + math.abs(p.CFrame.UpVector.X) * sz.Y + math.abs(p.CFrame.LookVector.X) * sz.Z
		local d = math.abs(p.CFrame.RightVector.Z) * sz.X + math.abs(p.CFrame.UpVector.Z) * sz.Y + math.abs(p.CFrame.LookVector.Z) * sz.Z
		return w >= 1.5 and d >= 1.5
	end
	local nG, nB = 0, 0
	for _, reg in ipairs(PB._bare) do
		local mats, occ = T:ReadVoxels(reg, 4)
		local sx, sy, sz = mats.Size.X, mats.Size.Y, mats.Size.Z
		local lo = reg.CFrame.Position - reg.Size / 2
		for x = 1, sx do
			for z = 1, sz do
				for y = 1, sy do
					local m = mats[x][y][z]
					if occ[x][y][z] > 0 and (m == M.Grass or m == M.LeafyGrass or m == M.Ground) then
						local c = lo + V(x * 4 - 2, y * 4 - 2, z * 4 - 2)
						local near = false
						for _, p in ipairs(workspace:GetPartBoundsInBox(CFrame.new(c + V(0, 1, 0)), V(7, 6, 7), op)) do
							if counts(p) then near = true break end
						end
						local want = near and M.Ground or (m == M.Ground and M.Grass or m)
						if want ~= m then mats[x][y][z] = want; if near then nB += 1 else nG += 1 end end
					end
				end
			end
			if x % 8 == 0 then task.wait() end
		end
		T:WriteVoxels(reg, 4, mats, occ)
		task.wait()
	end
	PB._bare = {}
	return nB, nG
end

function PB.cypress(parent, p, h)
	local m = HK.model(parent, "Cypress")
	h = h or 15
	local cf = CFrame.new(p)
	HL.vcyl(m, "Trunk", 2.5, 0.7, cf * CFrame.new(0, -0.5, 0), Color3.fromRGB(86, 66, 48), M.Wood)
	-- a tall narrow spindle (ellipsoid meshes), a slightly darker inner one for depth
	local function spindle(name, w, hh, x, y, z, col)
		local p = P(m, name, V(w, hh, w), cf * CFrame.new(x, y, z), col, M.SmoothPlastic, { nc = true })
		local sm = Instance.new("SpecialMesh"); sm.MeshType = Enum.MeshType.Sphere; sm.Parent = p
		return p
	end
	spindle("Foliage", 3.8, h, 0, 1.2 + h / 2, 0, FOLIAGE)
	spindle("Foliage", 3.0, h * 0.7, 0.55, 1.0 + h * 0.42, 0.35, HL.tint(FOLIAGE, 0.07))
	spindle("Foliage", 2.6, h * 0.55, -0.5, 1.4 + h * 0.6, -0.3, HL.shade(FOLIAGE, 0.12))
	return m
end

-- the drive's pieces (from the guides), ordered from the junction up the hill: { seg, a, b, tan, d0, d1 }
local function driveSamples()
	local road = workspace.Roads.Mountains:FindFirstChild("Rich_LowHillDrive")
	local segs = {}
	for _, s in ipairs(road:GetChildren()) do if s:IsA("BasePart") and s.Name:match("^Seg_") then table.insert(segs, s) end end
	table.sort(segs, function(a, b) return tonumber(a.Name:match("%d+")) < tonumber(b.Name:match("%d+")) end)
	local S, d = {}, 0
	for _, s in ipairs(segs) do
		local top = s.CFrame * CFrame.new(0, s.Size.Y / 2, 0)
		local a = top * CFrame.new(0, 0, s.Size.Z / 2)
		local b = top * CFrame.new(0, 0, -s.Size.Z / 2)
		table.insert(S, { seg = s, a = a.Position, b = b.Position })
	end
	-- orient each piece so that 'a' is the end nearer the previous piece
	for i = 1, #S do
		local q = S[i]
		local prev = S[i - 1]
		if prev then
			if (q.b - prev.b).Magnitude < (q.a - prev.b).Magnitude then q.a, q.b = q.b, q.a end
		else
			local nxt = S[2]
			if nxt and (q.a - nxt.a).Magnitude < (q.b - nxt.a).Magnitude and (q.a - nxt.b).Magnitude < (q.b - nxt.b).Magnitude then q.a, q.b = q.b, q.a end
		end
		q.tan = V(q.b.X - q.a.X, 0, q.b.Z - q.a.Z).Unit
		q.d0 = d; d += (V(q.b.X, 0, q.b.Z) - V(q.a.X, 0, q.a.Z)).Magnitude; q.d1 = d
	end
	return S, road
end
PB.driveSamples = driveSamples
-- point on the drive 'dist' studs from the junction: position (on the road surface), flat direction of travel
local function drivePoint(S, dist)
	for _, q in ipairs(S) do
		if dist <= q.d1 then
			local t = (dist - q.d0) / math.max(q.d1 - q.d0, 1e-6)
			return q.a:Lerp(q.b, t), q.tan, q
		end
	end
	local q = S[#S]
	return q.b, q.tan, q
end
PB.drivePoint = drivePoint
-- where the drive crosses the forecourt's front line: distance along the drive, the crossing point
PB.ENTRY_OFF = 12.8 -- entrance piers / approach balustrades this far either side of the drive's centre line
function PB.entry(S)
	local zLine = -266.6
	for d = 200, S[#S].d1, 0.25 do
		local p = drivePoint(S, d)
		if p.Z <= zLine then return d, V(p.X, p.Y, zLine) end
	end
end

---------------------------------------------------------------------------------------------- 1) the estate gate
function PB.gate(house)
	local S, road = driveSamples()
	local f = HK.model(house, "EstateGate")
	local c, dir = drivePoint(S, PB.GATE_D)
	local side = V(-dir.Z, 0, dir.X) -- across the road
	local yR = c.Y
	local half, po = 10.9, 13.4 -- (hinges just clear of the piers' plinths)
	local static = {}
	local function keep(m) if m:IsA("BasePart") then table.insert(static, m) end; for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then table.insert(static, d) end end; return m end
	local rot = CFrame.fromMatrix(V(), side, V(0, 1, 0))
	for _, s in ipairs({ -1, 1 }) do
		local p = c + side * (s * po)
		local g = math.min(gy(p), yR)
		keep(PB.pier(f, p, g, yR + 12.5, 3.6, { name = "GatePier", rot = rot }))
		-- (round 39: the drive is cut into the hill here now; keep the bank back off the pier's plinth)
		PB.levelAround(CFrame.new(p.X, yR, p.Z) * rot, 4.4, 4.4, yR + 0.3, 1.5, 7, 0.4)
		-- quadrant wall (where the ground allows) from the pier out and back, a smaller pier at its end
		local w0 = c + side * (s * (po + 1.8))
		local wEnd = c + side * (s * (po + 13)) - dir * 4
		local gMid = gy(c + side * (s * (po + 7)))
		if gy(wEnd) > yR - 3 and gMid > yR - 3 and gy(wEnd) < yR + 1.5 and gMid < yR + 1.5 then -- (not where the hill would bury it)
			local gw = math.min(gy((w0 + wEnd) / 2), gy(wEnd), g)
			local wh = (yR + 5) - (gw - 2)
			local wl = (V(wEnd.X, 0, wEnd.Z) - V(w0.X, 0, w0.Z)).Magnitude
			local wcf = CFrame.lookAt(V(w0.X, 0, w0.Z), V(wEnd.X, 0, wEnd.Z)) * CFrame.new(0, 0, -wl / 2)
			keep(P(f, "QuadrantWall", V(1.6, wh, wl), wcf + V(0, (gw - 2) + wh / 2, 0), STONE, M.Limestone))
			keep(P(f, "QuadrantCoping", V(2.1, 0.4, wl), wcf + V(0, yR + 5.2, 0), HL.tint(STONE, 0.15), M.Limestone))
			keep(PB.pier(f, wEnd, math.min(gy(wEnd), yR), yR + 6.5, 2.4, { name = "QuadrantPier", rot = rot }))
		end
		-- the gate leaf: hinged at the pier, reaching to the middle; bars rise in a gentle arc to the middle
		local hingePos = c + side * (s * half) + V(0, 0.65, 0) -- (bottom rail clears the kerbs it swings over)
		local along = -side * s
		local L = half - 0.05
		local m = HK.model(f, s < 0 and "GateLeft" or "GateRight")
		local hcf = CFrame.lookAt(hingePos, hingePos + along)
		local hinge = P(m, "Hinge", V(0.3, 9, 0.3), hcf * CFrame.new(0, 4.5, 0), IRON, M.Metal, { t = 1, nc = true })
		for _, y in ipairs({ 0.4, 1.9, 6.9 }) do P(m, "Rail", V(0.3, 0.3, L), hcf * CFrame.new(0, y, -L / 2), IRON, M.Metal) end
		P(m, "Stile", V(0.45, 9.4, 0.45), hcf * CFrame.new(0, 4.7, -0.22), IRON, M.Metal)
		P(m, "Stile", V(0.45, 9.0, 0.45), hcf * CFrame.new(0, 4.5, -L + 0.22), IRON, M.Metal)
		local k = 0
		for t = 0.9, L - 0.5, 0.75 do
			k += 1
			local top = 7.6 + 1.6 * math.sin(math.pi * 0.5 * (t / L)) -- rising towards the middle
			P(m, "Bar", V(0.16, top - 0.3, 0.16), hcf * CFrame.new(0, (top + 0.3) / 2, -t), IRON, M.Metal)
			HL.ball(m, "Finial", 0.34, hcf * CFrame.new(0, top + 0.12, -t), GOLD, M.Metal, { nc = true })
			if k % 2 == 0 then HL.ball(m, "Rosette", 0.36, hcf * CFrame.new(0, 1.15, -t - 0.37), GOLD, M.Metal, { nc = true }) end
		end
		P(m, "Band", V(0.12, 0.12, L - 0.6), hcf * CFrame.new(0, 1.15, -L / 2), GOLD, M.Metal, { nc = true })
		HL.ball(m, "Crest", 1.5, hcf * CFrame.new(0, 4.4, -L * 0.55), GOLD, M.Metal, { nc = true })
		P(m, "CrestRing", V(0.18, 2.4, 2.4), hcf * CFrame.new(0, 4.4, -L * 0.55) * CFrame.Angles(0, math.rad(90), 0), IRON, M.Metal, { nc = true, shape = Enum.PartType.Cylinder })
		m.PrimaryPart = hinge
		-- opens towards the arriving car (down the hill): uphill the ground rises and the leaves would dig into it
		local ang = (-hcf.RightVector):Dot(dir) > 0 and -90 or 90
		m:SetAttribute("OpenCF", hinge.CFrame * CFrame.Angles(0, math.rad(ang), 0))
		m:SetAttribute("Mode", "Auto"); m:SetAttribute("Range", 24)
		CS:AddTag(m, "HC_Door")
	end
	-- iron overthrow arch between the piers (well above any car), a gold name plate in it
	local ov = HK.model(f, "Overthrow")
	local n = 14
	local prev
	for i = 0, n do
		local t = i / n
		local x = -po + 2 * po * t
		local y = yR + 13.6 + 3.2 * math.sin(math.pi * t)
		local p = V(c.X, y, c.Z) + side * x
		if prev then
			local L = (p - prev).Magnitude
			keep(P(ov, "ArchBar", V(0.3, 0.3, L + 0.1), CFrame.lookAt(prev, p) * CFrame.new(0, 0, -L / 2), IRON, M.Metal, { nc = true }))
			local mid = (p + prev) / 2
			if i % 2 == 0 and mid.Y - (yR + 13.2) > 0.3 then
				keep(P(ov, "ArchSpoke", V(0.14, mid.Y - (yR + 13.2), 0.14), CFrame.new(mid.X, (mid.Y + yR + 13.2) / 2, mid.Z), IRON, M.Metal, { nc = true }))
			end
		end
		prev = p
	end
	local b0, b1 = V(c.X, yR + 13.2, c.Z) - side * po, V(c.X, yR + 13.2, c.Z) + side * po
	keep(P(ov, "ArchBase", V(0.3, 0.3, 2 * po), CFrame.lookAt(b0, b1) * CFrame.new(0, 0, -po), IRON, M.Metal, { nc = true }))
	local pc = V(c.X, yR + 15.0, c.Z)
	local plate = keep(P(ov, "NamePlate", V(9, 1.5, 0.15), CFrame.lookAt(pc, pc - dir), GOLD, M.Metal, { nc = true }))
	for _, fc in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local sg = Instance.new("SurfaceGui"); sg.Face = fc; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 40; sg.Parent = plate
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = "PALAZZO BIANCO"
		t.Font = Enum.Font.Garamond; t.TextColor3 = Color3.fromRGB(28, 26, 24); t.TextScaled = true; t.Parent = sg
	end
	keep(HL.ball(ov, "ArchCrown", 1.2, CFrame.new(c.X, yR + 13.6 + 3.2 + 0.6, c.Z), GOLD, M.Metal, { nc = true }))
	-- gatekeeper's lodge inside the gate
	PB.lodge(f, S, keep)
	-- road decoration in the way of the gate or the lodge (kerbs, lamps, walls) goes to a backup
	local bk = game.ServerStorage:FindFirstChild("HighcrestBackup")
	local op = OverlapParams.new(); op.FilterType = Enum.RaycastFilterType.Include; op.FilterDescendantsInstances = { road }
	for _, p in ipairs(static) do
		if p.Parent then
			for _, q in ipairs(workspace:GetPartsInPart(p, op)) do
				if not q.Name:match("^Seg_") and q.Transparency < 1 and q.Parent then
					local holder = (q.Parent:IsA("Model") and q.Parent.Name == "LampPost") and q.Parent or q
					holder:SetAttribute("FromPath", holder:GetFullName())
					holder.Parent = bk
				end
			end
		end
	end
	-- kerbs etc. in the gate leaves' swing go to the backup too
	for _, n in ipairs({ "GateLeft", "GateRight" }) do
		local gm = f:FindFirstChild(n)
		local p0 = gm:GetPivot()
		for _, t in ipairs({ 0.2, 0.4, 0.6, 0.8, 1 }) do
			gm:PivotTo(p0:Lerp(gm:GetAttribute("OpenCF"), t))
			for _, part in ipairs(gm:GetDescendants()) do
				if part:IsA("BasePart") then
					for _, q in ipairs(workspace:GetPartsInPart(part, op)) do
						if not q.Name:match("^Seg_") and q.Transparency < 1 and q.Parent then
							local holder = (q.Parent:IsA("Model") and q.Parent.Name == "LampPost") and q.Parent or q
							holder:SetAttribute("FromPath", holder:GetFullName())
							holder.Parent = bk
						end
					end
				end
			end
		end
		gm:PivotTo(p0)
	end
	-- NoAI on the whole drive (it only leads to the palace: AI cars never turn into it, and don't U-turn at the gate),
	-- and no centre line past the gate
	for _, q in ipairs(S) do q.seg:SetAttribute("NoAI", true) end
	local mk = road:FindFirstChild("Markings")
	if mk then
		for _, d in ipairs(mk:GetChildren()) do
			if d.Name == "CentreDash" then
				local best, bd = 1e9, 0
				local pd = V(d.Position.X, 0, d.Position.Z)
				for _, q in ipairs(S) do
					local pa, pb = V(q.a.X, 0, q.a.Z), V(q.b.X, 0, q.b.Z)
					local v = pb - pa
					local t = math.clamp((pd - pa):Dot(v) / math.max(v:Dot(v), 1e-6), 0, 1)
					local dd = (pa + v * t - pd).Magnitude
					if dd < best then best = dd; bd = q.d0 + (q.d1 - q.d0) * t end
				end
				if bd > PB.GATE_D then d:SetAttribute("FromPath", d:GetFullName()); d.Parent = bk end
			end
		end
	end
	return f
end

-- small classical lodge beside the drive, just inside the gate, on the side where the ground is nearer the road;
-- on a stone base down to the ground
function PB.lodge(f, S, keep)
	local c, tan = drivePoint(S, PB.GATE_D + 22)
	local sd = V(-tan.Z, 0, tan.X)
	local yR = c.Y
	local sgn = (math.abs(gy(c + sd * 20) - yR) < math.abs(gy(c - sd * 20) - yR)) and 1 or -1
	local W, D, H = 12, 10, 9 -- along the road, deep, wall height
	local front = 16 -- front wall this far from the road's centre line
	local ctr = c + sd * (sgn * (front + D / 2))
	local fwd = -sd * sgn -- the lodge faces the road
	local fl = yR + 0.6 -- floor (one step up from the road)
	local cf = CFrame.lookAt(V(ctr.X, fl, ctr.Z), V(ctr.X, fl, ctr.Z) + fwd) -- local -Z = towards the road, X = along
	local m = HK.model(f, "Lodge")
	-- base down to the ground (lowest point under and just round the footprint)
	local low = fl
	for _, ox in ipairs({ -W / 2 - 1, 0, W / 2 + 1 }) do for _, oz in ipairs({ -D / 2 - 3, 0, D / 2 + 1 }) do low = math.min(low, gy((cf * CFrame.new(ox, 0, oz)).Position)) end end
	local bh = fl - (low - 3)
	P(m, "LodgeBase", V(W + 2, bh, D + 4), cf * CFrame.new(0, -bh / 2, -1), STONE2, M.Limestone)
	P(m, "LodgeFloor", V(W - 0.8, 0.2, D - 0.8), cf * CFrame.new(0, 0.1, 0), Color3.fromRGB(200, 196, 188), M.Marble)
	workspace.Terrain:FillBlock(cf * CFrame.new(0, (H - 2.4) / 2, -1), V(W + 2, H + 2.4, D + 4), M.Air) -- from 2.6 below the floor top (the terrain surface is drawn ~2 above its voxels)
	local function wall(x0, z0, x1, z1, openings)
		local a = (cf * CFrame.new(x0, 0, z0)).Position
		local b = (cf * CFrame.new(x1, 0, z1)).Position
		HK.wall(m, "LodgeWall", a.X, a.Z, b.X, b.Z, fl, H, 0.8, STUCCO, M.Plaster, openings)
	end
	wall(-W / 2, -D / 2, W / 2, -D / 2, { { 2.0, 5.5, 0, 7.5 }, { 7.5, 10.5, 3, 7 } }) -- front: door + window
	wall(W / 2, -D / 2, W / 2, D / 2, { { 3, 7, 3, 7 } })
	wall(W / 2, D / 2, -W / 2, D / 2, { { 8.5, 11, 3, 7 } })
	wall(-W / 2, D / 2, -W / 2, -D / 2, { { 3, 7, 3, 7 } })
	for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
		local O = (cf * CFrame.new(sx * (W / 2 + 0.4), 0, sz * (D / 2 + 0.4))).Position
		PB.quoins(m, V(O.X, fl, O.Z), cf.RightVector * sx, cf.LookVector * -sz, 0.8, 0.3 + fl, fl + H - 0.2)
	end end
	-- no grass blades round the lodge (they poked through the floor and the path): bare ground there
	local pad = cf * CFrame.new(0, 0, -2)
	PB.bare(Region3.new(pad.Position - V(14, 12, 14), pad.Position + V(14, 4, 14)):ExpandToGrid(4))
	P(m, "LodgeCornice", V(W + 1.6, 0.8, D + 1.6), cf * CFrame.new(0, H + 0.4, 0), STONE, M.Limestone)
	P(m, "LodgeRoof", V(W + 0.8, 0.6, D + 0.8), cf * CFrame.new(0, H + 1.1, 0), STONE2, M.Limestone)
	P(m, "LodgeParapet", V(W + 1.2, 1.0, 0.6), cf * CFrame.new(0, H + 1.9, -D / 2 - 0.3), STONE, M.Limestone)
	P(m, "LodgeParapet", V(W + 1.2, 1.0, 0.6), cf * CFrame.new(0, H + 1.9, D / 2 + 0.3), STONE, M.Limestone)
	P(m, "LodgeParapet", V(0.6, 1.0, D), cf * CFrame.new(-W / 2 - 0.3, H + 1.9, 0), STONE, M.Limestone)
	P(m, "LodgeParapet", V(0.6, 1.0, D), cf * CFrame.new(W / 2 + 0.3, H + 1.9, 0), STONE, M.Limestone)
	HL.urn(m, cf * CFrame.new(-W / 2 - 0.3, H + 2.4, -D / 2 - 0.3))
	HL.urn(m, cf * CFrame.new(W / 2 + 0.3, H + 2.4, -D / 2 - 0.3))
	-- the door (swings in), a little stone canopy, a lantern each side
	local dh = (cf * CFrame.new(-W / 2 + 2.0, 0, -D / 2)).Position
	HK.swingDoor(m, "LodgeDoor", V(dh.X, fl + 0.22, dh.Z), cf.RightVector, 3.5, 7.25, Color3.fromRGB(70, 46, 32), M.Wood, -88, "Prompt", false, 1.2) -- (bottom above the marble floor; opens to just short of the wall)
	P(m, "DoorCanopy", V(5.6, 0.4, 2.2), cf * CFrame.new(-W / 2 + 3.75, 8.3, -D / 2 - 1.1), STONE, M.Limestone)
	for _, x in ipairs({ -W / 2 + 1.2, -W / 2 + 6.3 }) do
		PB.wallLantern(m, (cf * CFrame.new(x, 5.8, -D / 2 - 0.4)).Position, cf.LookVector)
	end
	-- path from the door to the road edge
	local p0 = (cf * CFrame.new(-W / 2 + 3.75, 0, -D / 2 - 0.5)).Position
	local along = (p0 - c):Dot(tan)
	local p1 = c + tan * along + sd * (sgn * 10.9)
	local L = (V(p1.X, 0, p1.Z) - V(p0.X, 0, p0.Z)).Magnitude
	if L > 0.5 then
		local ph = fl - (low - 1)
		local pcf = CFrame.lookAt(V(p0.X, fl - 0.06, p0.Z), V(p1.X, fl - 0.06, p1.Z)) * CFrame.new(0, -ph / 2, -L / 2)
		P(m, "LodgePath", V(4, ph, L), pcf, PAVE, M.Pavement)
		workspace.Terrain:FillBlock(pcf * CFrame.new(0, ph / 2 + 3 - 0.15, 0), V(4.6, 6, L + 0.6), M.Air)
	end
	-- the ground between the lodge and the road no higher than the floor
	workspace.Terrain:FillBlock(cf * CFrame.new(0, 3 - 0.2, -D / 2 - 3), V(W + 2, 6, 5.6), M.Air)
	-- round 39: the drive now runs lower here (gentler climb), so the lodge sat in a hollow: level the ground
	-- round it to just under its floor, blending back to the hillside
	PB.levelAround(cf * CFrame.new(0, 0, -1), W + 2, D + 4, fl, 4, 13, 0.35)
	-- inside: the guard's desk with monitors, a stool, a cabinet with a kettle, a light + switch
	local g = "PB_Lodge"
	local desk = cf * CFrame.new(1.5, 0, 2.6) -- against the back wall; the guard sits on the road side of it
	P(m, "DeskTop", V(6, 0.3, 2.4), desk * CFrame.new(0, 3.0, 0), Color3.fromRGB(92, 64, 44), M.Wood)
	P(m, "DeskSide", V(0.3, 2.85, 2.2), desk * CFrame.new(-2.85, 1.42, 0), Color3.fromRGB(92, 64, 44), M.Wood)
	P(m, "DeskSide", V(0.3, 2.85, 2.2), desk * CFrame.new(2.85, 1.42, 0), Color3.fromRGB(92, 64, 44), M.Wood)
	for _, x in ipairs({ -1.8, 0, 1.8 }) do
		HK.tv(m, desk * CFrame.new(x, 4.1, 0.7), 1.7, g .. "Screens")
		-- a stand under each screen (they hovered over the desk)
		P(m, "MonitorNeck", V(0.16, 0.5, 0.16), desk * CFrame.new(x, 3.39, 0.78), Color3.fromRGB(30, 30, 32), M.Metal)
		P(m, "MonitorFoot", V(0.8, 0.06, 0.5), desk * CFrame.new(x, 3.18, 0.72), Color3.fromRGB(30, 30, 32), M.Metal)
	end
	HL.barStool(m, desk * CFrame.new(0, 0, -2.0) * CFrame.Angles(0, math.rad(180), 0), Color3.fromRGB(40, 40, 44), 2.8)
	local cab = cf * CFrame.new(-W / 2 + 1.2, 0, 2.2) * CFrame.Angles(0, math.rad(-90), 0)
	P(m, "Cabinet", V(3.4, 2.8, 1.6), cab * CFrame.new(0, 1.4, 0), Color3.fromRGB(230, 226, 218), M.SmoothPlastic)
	P(m, "CabinetTop", V(3.6, 0.15, 1.8), cab * CFrame.new(0, 2.875, 0), Color3.fromRGB(60, 60, 64), M.Granite) -- (under the window sill)
	HL.vcyl(m, "Kettle", 0.9, 0.7, cab * CFrame.new(-0.8, 2.95, 0), Color3.fromRGB(205, 208, 212), M.Metal, { nc = true })
	HL.vcyl(m, "Mug", 0.45, 0.4, cab * CFrame.new(0.4, 2.95, 0.2), Color3.fromRGB(180, 40, 40), M.SmoothPlastic, { nc = true })
	HK.ceilingLight(m, g, cf.X, fl + H, cf.Z, 14)
	HK.switch(m, g, cf * CFrame.new(-W / 2 + 6.2, 4.5, -D / 2 + 0.47) * CFrame.Angles(0, math.rad(180), 0), "Lodge")
	keep(m)
	return m
end

---------------------------------------------------------------------------------------------- 2) the private drive
-- cypresses both sides from the gate to the forecourt, only where the ground beside the road is near road height and
-- nothing (lamp, wall, kerb) is close
function PB.drive(house)
	local S, road = driveSamples()
	local f = HK.model(house, "Drive")
	local total = S[#S].d1
	-- (lamp posts and walls only: the kerbs along the edge are always within a few studs)
	local inc = { house }
	for _, n in ipairs({ "Lamps", "Walls" }) do local x = road:FindFirstChild(n); if x then table.insert(inc, x) end end
	local op = OverlapParams.new(); op.FilterType = Enum.RaycastFilterType.Include; op.FilterDescendantsInstances = inc
	local side = 1
	for d = PB.GATE_D + 34, total - 70, 21 do
		local c, tan = drivePoint(S, d)
		local sd = V(-tan.Z, 0, tan.X)
		for _, s in ipairs({ side, -side }) do
			local p = c + sd * (s * 15.5)
			local g = gy(p, c.Y + 10)
			local clear = #workspace:GetPartBoundsInRadius(V(p.X, g + 3, p.Z), 7, op) == 0
			if math.abs(g - c.Y) < 2.2 and clear and not (p.X > 1214 and p.X < 1384 and p.Z < -262) then
				PB.cypress(f, V(p.X, g, p.Z), 14 + (d % 3))
			end
		end
		side = -side
	end
	return f
end

---------------------------------------------------------------------------------------------- 3) the forecourt
-- paved court in front of the palace, between its wings and up to the coach house; NOTHING stands in it
PB.FC = { x0 = 1222, x1 = 1348, z0 = -308, z1 = -266 } -- main part
PB.BAY = { x0 = 1248, x1 = 1312, z0 = -322, z1 = -308 } -- between the wings, up to the main block's front
function PB.forecourt(house)
	local f = HK.model(house, "Forecourt")
	local PT = PB.PT
	local FC, BAY = PB.FC, PB.BAY
	-- the drive's kerbs / lines / lamps / walls inside the forecourt go to a backup (the paving covers the road there)
	local road = workspace.Roads.Mountains:FindFirstChild("Rich_LowHillDrive")
	local bk = game.ServerStorage:FindFirstChild("HighcrestBackup")
	if road then
		for _, d in ipairs(road:GetDescendants()) do
			if d:IsA("BasePart") and not d.Name:match("^Seg_") and d.Parent then
				local p = d.Position
				local inside = (p.X > FC.x0 - 1 and p.X < FC.x1 + 1 and p.Z > FC.z0 - 1 and p.Z < FC.z1 + 0.5) or (p.X > BAY.x0 - 1 and p.X < BAY.x1 + 1 and p.Z > BAY.z0 - 1 and p.Z < BAY.z1)
				if inside then
					local holder = (d.Parent:IsA("Model") and d.Parent.Name == "LampPost") and d.Parent or d
					holder:SetAttribute("FromPath", holder:GetFullName())
					holder.Parent = bk
				end
			end
		end
	end
	-- road decoration (walls, lamp posts) on the last stretch of the drive just outside the entrance: clutter next to the
	-- entrance piers, the forecourt's own lanterns light the way in
	if road then
		for _, d in ipairs(road:GetDescendants()) do
			if d:IsA("BasePart") and d.Parent and (d.Parent.Name == "LampPost" or d.Name == "Wall" or d.Name == "WallTop") then
				local p = d.Position
				if p.X > FC.x0 - 10 and p.X < FC.x1 + 10 and p.Z > FC.z1 - 1 and p.Z < FC.z1 + 26 then
					local holder = d.Parent.Name == "LampPost" and d.Parent or d
					holder:SetAttribute("FromPath", holder:GetFullName())
					holder.Parent = bk
				end
			end
		end
	end
	-- under the paving: no terrain bumps above it and no grass (its blades grew up through the paving)
	for _, r in ipairs({ FC, BAY }) do
		local reg = Region3.new(V(r.x0 - 1, PT - 16, r.z0 - 1), V(r.x1 + 1, PT + 8, r.z1 + 1)):ExpandToGrid(4)
		PB.bare(reg)
		-- down to 2.6 under the paving top: smooth terrain draws its surface ~2 above its last full voxel, so the drive's
		-- turning-circle asphalt showed through the paving when cut only 1.2 down
		-- (4 past the edges too: smooth terrain blends with the cells next to it)
		workspace.Terrain:FillBlock(CFrame.new((r.x0 + r.x1) / 2, PT + 3.4, (r.z0 + r.z1) / 2), V(r.x1 - r.x0 + 8, 12, r.z1 - r.z0 + 8), M.Air)
	end
	-- the slab (reaching down into the ground)
	HK.box(f, "Paving", FC.x0, PT - 2.5, FC.z0, FC.x1, PT, FC.z1, PAVE, M.Pavement)
	HK.box(f, "Paving", BAY.x0, PT - 2.5, BAY.z0, BAY.x1, PT, BAY.z1, PAVE, M.Pavement)
	-- flush inlays (a few hundredths proud: nothing to trip or bump on): a dark stone border band and a big rosette
	-- in front of the portico
	local function band(x0, z0, x1, z1) HK.box(f, "PavingBand", x0, PT, z0, x1, PT + 0.04, z1, DARKSTONE, M.Pavement, { nc = true }) end
	band(FC.x0 + 1, FC.z1 - 2.6, FC.x1 - 1, FC.z1 - 1) -- front
	band(FC.x0 + 1, FC.z0 + 1, FC.x0 + 2.6, FC.z1 - 2.6) -- west
	band(BAY.x0 + 1, BAY.z0 + 1, BAY.x1 - 1, BAY.z0 + 2.6) -- along the main block
	local cx, cz = 1280, -290
	for _, r in ipairs({ { 13, DARKSTONE, 0.04 }, { 12, PAVE, 0.06 }, { 7, STONE2, 0.08 }, { 6.2, PAVE, 0.1 }, { 2.4, DARKSTONE, 0.12 } }) do
		P(f, "Rosette", V(r[3], r[1] * 2, r[1] * 2), CFrame.new(cx, PT + r[3] / 2, cz) * CFrame.Angles(0, 0, math.rad(90)), r[2], M.Pavement, { nc = true, shape = Enum.PartType.Cylinder })
	end
	for i = 0, 7 do -- 8 star points between the rings
		local a = i * math.pi / 4
		local cf = CFrame.new(cx, PT + 0.09, cz) * CFrame.Angles(0, -a, 0)
		P(f, "RosetteRay", V(0.5, 0.06, 4.6), cf * CFrame.new(0, 0, -9.4), DARKSTONE, M.Pavement, { nc = true })
	end
	-- balustrade round the open edges (front, west), with an opening for the drive and big piers either side of it
	local yb = PT
	local _, ep = PB.entry(driveSamples())
	local pw = PB.ENTRY_OFF
	PB.balustrade(f, V(FC.x0 + 0.6, yb, FC.z1 - 0.6), V(FC.x0 + 0.6, yb, FC.z0 + 1.0), { name = "BalustradeWest" })
	PB.balustrade(f, V(ep.X + pw + 1.3, yb, FC.z1 - 0.6), V(FC.x1 - 1.0, yb, FC.z1 - 0.6), { name = "BalustradeFront" })
	if ep.X - pw - 1.3 > FC.x0 + 1.5 then
		PB.balustrade(f, V(FC.x0 + 0.6, yb, FC.z1 - 0.6), V(ep.X - pw - 1.3, yb, FC.z1 - 0.6), { name = "BalustradeFrontW", noEndPeds = true })
	end
	for _, x in ipairs({ ep.X - pw, ep.X + pw }) do
		PB.pier(f, V(x, 0, FC.z1 - 0.6), PT, PT + 8.5, 2.6, { name = "EntrancePier", ball = false })
		HL.lantern(f, CFrame.new(x, PT + 9.6, FC.z1 - 0.6), 0.4)
	end
	return f
end

---------------------------------------------------------------------------------------------- 3b) the approach
-- the last ~44 studs of the drive climb the raised platform's edge: stone balustrades along both sides (instead of
-- the district's kerbs / walls / lamps there), following the slope, joining the entrance piers
function PB.approach(house)
	local S, road = driveSamples()
	local f = HK.model(house, "Approach")
	local FC = PB.FC
	local dEntry, ep = PB.entry(S)
	if not dEntry then return f end
	local d0 = dEntry - 62
	local bk = game.ServerStorage:FindFirstChild("HighcrestBackup")
	-- road decoration along this stretch goes to the backup
	local p0 = drivePoint(S, d0)
	for _, d in ipairs(road:GetDescendants()) do
		if d:IsA("BasePart") and d.Parent and (d.Name == "Kerb" or d.Name == "Wall" or d.Name == "WallTop" or d.Parent.Name == "LampPost") then
			-- distance along the drive of this piece
			local pd = V(d.Position.X, 0, d.Position.Z)
			local best, bd = 1e9, 0
			for _, q in ipairs(S) do
				local pa, pb = V(q.a.X, 0, q.a.Z), V(q.b.X, 0, q.b.Z)
				local v = pb - pa
				local t = math.clamp((pd - pa):Dot(v) / math.max(v:Dot(v), 1e-6), 0, 1)
				local dd = (pa + v * t - pd).Magnitude
				if dd < best then best = dd; bd = q.d0 + (q.d1 - q.d0) * t end
			end
			-- (also any kerb piece standing steeply tilted: the district's kerb tool lifted a few where the ground beside
			-- the road rises, and they looked broken)
			local steep = d.Name == "Kerb" and math.abs(d.CFrame.LookVector.Y) > 0.26
			if (bd > d0 - (d.Name == "Kerb" and 14 or 4) and best < 25) or steep then
				local holder = d.Parent.Name == "LampPost" and d.Parent or d
				holder:SetAttribute("FromPath", holder:GetFullName())
				holder.Parent = bk
			end
		end
	end
	-- sloped balustrades, in straight pieces about 8 long, pedestals at the joins; ends at the entrance piers
	local col = STONE
	for _, s in ipairs({ -1, 1 }) do
		local n = 8
		local pts = {}
		for i = 0, n do
			local d = d0 + (dEntry - d0) * i / n
			local c, tan = drivePoint(S, d)
			local sd = V(-tan.Z, 0, tan.X)
			local p = c + sd * (s * PB.ENTRY_OFF)
			pts[i] = V(p.X, c.Y, p.Z)
		end
		-- the last point is the entrance pier on the forecourt's front line (+x side for s = +1 when driving in)
		local _, tanE = drivePoint(S, dEntry)
		local sdE = V(-tanE.Z, 0, tanE.X)
		pts[n] = V(ep.X + PB.ENTRY_OFF * (sdE.X * s > 0 and 1 or -1), ep.Y, ep.Z)
		for i = 0, n - 1 do
			local p = pts[i]
			local g = math.min(gy(p, p.Y + 6), p.Y)
			local ph = (p.Y + 3.96) - (g - 1) -- (top just inside the cap: no two faces level with the rail lip)
			P(f, "BalPedestal", V(1.7, ph, 1.7), CFrame.new(p.X, (g - 1) + ph / 2, p.Z), col, M.Limestone)
			P(f, "BalPedCap", V(2.0, 0.3, 2.0), CFrame.new(p.X, p.Y + 4.05, p.Z), HL.tint(col, 0.15), M.Limestone)
			if i == 0 then HL.urn(f, CFrame.new(p.X, p.Y + 4.2, p.Z)) end
		end
		for i = 0, n - 1 do
			local a, b = pts[i], pts[i + 1]
			local L = (b - a).Magnitude
			local cf = CFrame.lookAt(a, b)
			P(f, "BalRail", V(1.2, 0.45, L), cf * CFrame.new(0, 3.42, -L / 2), col, M.Limestone)
			P(f, "BalRailLip", V(1.35, 0.12, L), cf * CFrame.new(0, 3.71, -L / 2), HL.tint(col, 0.2), M.Limestone, { nc = true })
			-- plinth: a sloped strip on top of a wall down to the ground
			local mid = (a + b) / 2
			local g = math.min(gy(a, a.Y + 6), gy(b, b.Y + 6), gy(mid, mid.Y + 6), math.min(a.Y, b.Y))
			local wh = (mid.Y + 0.6) - (g - 1)
			P(f, "BalWall", V(1.1, wh, L), CFrame.lookAt(V(a.X, 0, a.Z), V(b.X, 0, b.Z)) * CFrame.new(0, 0, -L / 2) + V(0, (g - 1) + wh / 2, 0), col, M.Limestone)
			local k = math.max(1, math.floor((L - 2.2) / 1.1))
			for j = 0, k do
				local t = (1.1 + (L - 2.2) * j / k) / L
				local p = a:Lerp(b, t)
				local base = CFrame.new(p.X, p.Y + 0.6, p.Z)
				HL.vcyl(f, "Baluster", 2.6, 0.38, base, col, M.Limestone)
				HL.ball(f, "BalusterBelly", 0.72, base * CFrame.new(0, 0.85, 0), col, M.Limestone, { nc = true })
				HL.vcyl(f, "BalusterNeck", 0.18, 0.6, base * CFrame.new(0, 2.32, 0), col, M.Limestone, { nc = true })
			end
		end
	end
	return f
end

--------------------------------------------------------------------------------------------- 4) the coach house
-- 4 garage bays facing the forecourt (west), a games lounge upstairs, flat roof with a balustrade and a clock cupola
PB.CH = { x0 = 1348, x1 = 1378, z0 = -308.5, z1 = -269 }
function PB.coach(house)
	local f = HK.model(house, "CoachHouse")
	local CH = PB.CH
	local PT = PB.PT
	local F0 = PT + 0.05 -- garage floor top
	local GH = 12 -- ground floor clear height
	local UF = F0 + GH + 1 -- upper floor top
	local UH = 10
	local RT = UF + UH -- roof slab bottom
	local T = 1
	local g0, g1 = "PB_CoachGarage", "PB_CoachLounge"
	local WOOD = Color3.fromRGB(92, 64, 44)
	-- clear terrain inside, no grass under or round the building (its blades poke through floors)
	local creg = Region3.new(V(CH.x0 - 6, F0 - 16, CH.z0 - 18), V(CH.x1 + 4, F0 + 8, CH.z1 + 6)):ExpandToGrid(4)
	PB.bare(creg)
	workspace.Terrain:FillBlock(CFrame.new((CH.x0 + CH.x1) / 2, F0 + 10.8, (CH.z0 + CH.z1) / 2), V(CH.x1 - CH.x0 + 2, 24, CH.z1 - CH.z0 + 2), M.Air)
	-- base + floors
	HK.box(f, "CoachBase", CH.x0 - 0.5, F0 - 14, CH.z0 - 0.5, CH.x1 + 0.5, F0 - 0.2, CH.z1 + 0.5, STONE2, M.Limestone) -- (deep into the slope: no gap under it)
	local fl = HK.box(f, "GarageFloor", CH.x0, F0 - 0.2, CH.z0, CH.x1, F0, CH.z1, Color3.fromRGB(58, 58, 62), M.SmoothPlastic)
	fl.Reflectance = 0.1
	-- the stair (east side, climbing north): the hole in the upper floor ends exactly where the last step ends
	local sx0, sx1 = 1372.4, 1377.0
	local sBaseZ = -275
	local run = 13 * 1.6
	local holeZ0 = sBaseZ - run
	HH.slab(f, "UpperFloor", CH.x0 + 0.5, CH.x1 - 0.5, CH.z0 + 0.5, CH.z1 - 0.5, UF - 1, UF, { { sx0, sx1, holeZ0, sBaseZ } }, Color3.fromRGB(150, 110, 76), M.WoodPlanks)
	HK.box(f, "GarageCeiling", CH.x0 + 0.5, UF - 1.05, CH.z0 + 0.5, sx0, UF - 1.0, CH.z1 - 0.5, Color3.fromRGB(240, 238, 232), M.SmoothPlastic, { nc = true })
	HK.box(f, "GarageCeiling", sx0, UF - 1.05, CH.z0 + 0.5, CH.x1 - 0.5, UF - 1.0, holeZ0, Color3.fromRGB(240, 238, 232), M.SmoothPlastic, { nc = true })
	HK.box(f, "GarageCeiling", sx0, UF - 1.05, sBaseZ, CH.x1 - 0.5, UF - 1.0, CH.z1 - 0.5, Color3.fromRGB(240, 238, 232), M.SmoothPlastic, { nc = true })
	HK.stairs(f, "CoachStairs", V((sx0 + sx1) / 2, F0, sBaseZ), V(0, 0, -1), sx1 - sx0, UF - F0, Color3.fromRGB(150, 110, 76), M.WoodPlanks, false, true)
	-- handrail + balusters along the open (west) side of the flight; wooden rails round the hole upstairs
	local function woodRail(a, b)
		local L = (b - a).Magnitude
		local cfr = CFrame.lookAt(a, b)
		P(f, "WoodRail", V(0.35, 0.3, L), cfr * CFrame.new(0, 3.5, -L / 2), WOOD, M.Wood)
		P(f, "WoodRailBottom", V(0.3, 0.25, L), cfr * CFrame.new(0, 0.4, -L / 2), WOOD, M.Wood)
		for s = 0, L, 0.8 do P(f, "Spindle", V(0.16, 3.0, 0.16), cfr * CFrame.new(0, 1.95, -s), Color3.fromRGB(236, 232, 224), M.SmoothPlastic) end
	end
	local a0 = V(sx0 + 0.18, F0, sBaseZ)
	local a1 = V(sx0 + 0.18, UF, holeZ0)
	local L = (a1 - a0).Magnitude
	local scf = CFrame.lookAt(a0 + V(0, 3.4, 0), a1 + V(0, 3.4, 0))
	P(f, "StairHandrail", V(0.3, 0.3, L), scf * CFrame.new(0, 0, -L / 2), WOOD, M.Wood)
	for s = 1.6, L - 0.5, 1.6 do
		local p = a0:Lerp(a1, s / L)
		P(f, "StairBaluster", V(0.16, 3.4, 0.16), CFrame.new(p + V(0, 1.7, 0)), Color3.fromRGB(236, 232, 224), M.SmoothPlastic)
	end
	P(f, "NewelPost", V(0.6, 4.2, 0.6), CFrame.new(sx0 + 0.3, F0 + 2.1, sBaseZ - 0.3), WOOD, M.Wood)
	woodRail(V(sx0 - 0.2, UF, sBaseZ + 0.2), V(sx0 - 0.2, UF, holeZ0 + 0.6)) -- upstairs, west side of the hole
	woodRail(V(sx0 - 0.2, UF, sBaseZ + 0.2), V(CH.x1 - 0.6, UF, sBaseZ + 0.2)) -- upstairs, south end of the hole
	-- walls: west (4 garage doors below, 4 windows above), others with windows, a side door on the north wall
	local doorW, pierW = 8, 1.5
	local ops = {}
	for i = 0, 3 do local s = pierW + i * (doorW + pierW); table.insert(ops, { s, s + doorW, 0, 9 }) end
	HK.wall(f, "CoachWall", CH.x0 + 0.5, CH.z0, CH.x0 + 0.5, CH.z1, F0, GH + 1, T, STONE, M.Limestone, ops)
	local upOps = {}
	for i = 0, 3 do local s = pierW + i * (doorW + pierW) + 2; table.insert(upOps, { s, s + 4, 2.5, 8 }) end
	HK.wall(f, "CoachWallUp", CH.x0 + 0.5, CH.z0, CH.x0 + 0.5, CH.z1, UF, UH, T, STUCCO, M.Plaster, upOps)
	local northG = { { 1.5, 6.5, 0, 8 }, { 14, 18, 4, 9 } }
	local southG = { { 10, 14, 4, 9 }, { 18, 22, 4, 9 } }
	HK.wall(f, "CoachWall", CH.x1, CH.z0 + 0.5, CH.x0, CH.z0 + 0.5, F0, GH + 1, T, STONE, M.Limestone, northG)
	HK.wall(f, "CoachWallUp", CH.x1, CH.z0 + 0.5, CH.x0, CH.z0 + 0.5, UF, UH, T, STUCCO, M.Plaster, { { 3, 7, 2.5, 8 }, { 24, 28, 2.5, 8 } })
	HK.wall(f, "CoachWall", CH.x0, CH.z1 - 0.5, CH.x1, CH.z1 - 0.5, F0, GH + 1, T, STONE, M.Limestone, southG)
	HK.wall(f, "CoachWallUp", CH.x0, CH.z1 - 0.5, CH.x1, CH.z1 - 0.5, UF, UH, T, STUCCO, M.Plaster, { { 6, 10, 2.5, 8 }, { 18, 22, 2.5, 8 } })
	HK.wall(f, "CoachWall", CH.x1 - 0.5, CH.z1, CH.x1 - 0.5, CH.z0, F0, GH + 1, T, STONE, M.Limestone, {})
	HK.wall(f, "CoachWallUp", CH.x1 - 0.5, CH.z1, CH.x1 - 0.5, CH.z0, UF, UH, T, STUCCO, M.Plaster, { { 8, 12, 2.5, 8 }, { 26, 30, 2.5, 8 } })
	-- outside details: rustication lines on the stone ground floor, string course, quoins upstairs, cornice, roof,
	-- balustrade parapet, window dressings, lanterns between the doors, keystones over the doors
	local function rust(x0, z0, x1, z1, out, holes)
		local a, b = V(x0, 0, z0), V(x1, 0, z1)
		local len = (b - a).Magnitude
		local cfl = CFrame.lookAt(a, b)
		table.sort(holes, function(p, q) return p[1] < q[1] end)
		for y = F0 + 1.5, F0 + GH - 0.5, 1.5 do
			local cur = 0
			local pieces = {}
			for _, h in ipairs(holes) do
				if y > F0 + h[3] - 0.1 and y < F0 + h[4] + 0.1 then
					if h[1] - 0.3 > cur then table.insert(pieces, { cur, h[1] - 0.3 }) end
					cur = h[2] + 0.3
				end
			end
			if len > cur then table.insert(pieces, { cur, len }) end
			for _, pc in ipairs(pieces) do
				local l = pc[2] - pc[1]
				if l > 0.3 then
					P(f, "Rustication", V(0.12, 0.16, l), cfl * CFrame.new(0, y, -(pc[1] + pc[2]) / 2) + out * 0.03, STONE2, M.Limestone, { nc = true })
				end
			end
		end
	end
	rust(CH.x0 - 0.01, CH.z0, CH.x0 - 0.01, CH.z1, V(-1, 0, 0), ops)
	rust(CH.x1 + 0.01, CH.z0, CH.x1 + 0.01, CH.z1, V(1, 0, 0), {})
	rust(CH.x1, CH.z0 - 0.01, CH.x0, CH.z0 - 0.01, V(0, 0, -1), northG)
	rust(CH.x0, CH.z1 + 0.01, CH.x1, CH.z1 + 0.01, V(0, 0, 1), southG)
	local function ring(name, w, y0, y1, color, mat)
		HK.box(f, name, CH.x0 - w, y0, CH.z0 - w, CH.x1 + w, y1, CH.z0, color, mat)
		HK.box(f, name, CH.x0 - w, y0, CH.z1, CH.x1 + w, y1, CH.z1 + w, color, mat)
		HK.box(f, name, CH.x0 - w, y0, CH.z0, CH.x0, y1, CH.z1, color, mat)
		HK.box(f, name, CH.x1, y0, CH.z0, CH.x1 + w, y1, CH.z1, color, mat)
	end
	ring("StringCourse", 0.6, UF - 1.2, UF - 0.2, HL.tint(STONE, 0.1), M.Limestone)
	for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
		local O = V(sx < 0 and CH.x0 or CH.x1, UF, sz < 0 and CH.z0 or CH.z1)
		PB.quoins(f, O, V(sx, 0, 0), V(0, 0, sz), T, UF + 0.1, RT - 1.0)
	end end
	ring("Cornice", 1.0, RT, RT + 0.9, HL.tint(STONE, 0.12), M.Limestone)
	ring("CorniceFrieze", 0.4, RT - 0.9, RT, STONE, M.Limestone)
	HK.box(f, "Roof", CH.x0 + 0.5, RT, CH.z0 + 0.5, CH.x1 - 0.5, RT + 1.0, CH.z1 - 0.5, STONE2, M.Slate)
	HK.box(f, "LoungeCeiling", CH.x0 + 0.5, RT - 0.05, CH.z0 + 0.5, CH.x1 - 0.5, RT, CH.z1 - 0.5, Color3.fromRGB(244, 242, 236), M.SmoothPlastic, { nc = true })
	local ry = RT + 0.9
	PB.balustrade(f, V(CH.x0 - 0.4, ry, CH.z0 - 0.4), V(CH.x1 + 0.4, ry, CH.z0 - 0.4), { name = "RoofBalustrade" })
	PB.balustrade(f, V(CH.x1 + 0.4, ry, CH.z0 - 0.4), V(CH.x1 + 0.4, ry, CH.z1 + 0.4), { name = "RoofBalustrade" })
	PB.balustrade(f, V(CH.x1 + 0.4, ry, CH.z1 + 0.4), V(CH.x0 - 0.4, ry, CH.z1 + 0.4), { name = "RoofBalustrade" })
	PB.balustrade(f, V(CH.x0 - 0.4, ry, CH.z1 + 0.4), V(CH.x0 - 0.4, ry, CH.z0 - 0.4), { name = "RoofBalustrade" })
	for _, x in ipairs({ CH.x0 - 0.4, CH.x1 + 0.4 }) do for _, z in ipairs({ CH.z0 - 0.4, CH.z1 + 0.4 }) do HL.urn(f, CFrame.new(x, ry + 4.2, z)) end end
	-- clock cupola in the middle of the roof
	local cc = CFrame.new((CH.x0 + CH.x1) / 2, RT + 1.0, (CH.z0 + CH.z1) / 2)
	P(f, "CupolaBase", V(8, 2, 8), cc * CFrame.new(0, 1, 0), STONE, M.Limestone)
	for _, x in ipairs({ -3.2, 3.2 }) do for _, z in ipairs({ -3.2, 3.2 }) do
		HL.vcyl(f, "CupolaColumn", 4.5, 0.8, cc * CFrame.new(x, 2, z), STUCCO, M.Plaster)
	end end
	P(f, "CupolaFloorTop", V(7, 0.2, 7), cc * CFrame.new(0, 2.1, 0), STONE2, M.Limestone)
	HL.vcyl(f, "CupolaBell", 1.6, 1.8, cc * CFrame.new(0, 3.2, 0), Color3.fromRGB(176, 140, 70), M.Metal, { nc = true })
	HL.vcyl(f, "BellRod", 1.7, 0.15, cc * CFrame.new(0, 4.8, 0), IRON, M.Metal, { nc = true })
	P(f, "CupolaDrum", V(8, 3.4, 8), cc * CFrame.new(0, 6.5 + 1.7, 0), STONE, M.Limestone)
	P(f, "CupolaCornice", V(8.8, 0.5, 8.8), cc * CFrame.new(0, 6.5 + 3.4 + 0.25, 0), HL.tint(STONE, 0.12), M.Limestone)
	HL.ball(f, "CupolaDome", 6.6, cc * CFrame.new(0, 6.5 + 3.4, 0), Color3.fromRGB(96, 128, 112), M.Metal)
	HL.vcyl(f, "CupolaFinial", 1.6, 0.25, cc * CFrame.new(0, 6.5 + 3.4 + 3.2, 0), GOLD, M.Metal, { nc = true })
	HL.ball(f, "CupolaFinialBall", 0.6, cc * CFrame.new(0, 6.5 + 3.4 + 4.9, 0), GOLD, M.Metal, { nc = true })
	P(f, "WeatherVane", V(2.4, 0.5, 0.08), cc * CFrame.new(0.4, 6.5 + 3.4 + 4.5, 0), GOLD, M.Metal, { nc = true })
	for i = 0, 3 do -- clock faces on the drum, hands at ten past ten
		local fcf = cc * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 6.5 + 1.7, -4.06)
		P(f, "ClockFace", V(0.1, 2.8, 2.8), fcf * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(248, 246, 238), M.SmoothPlastic, { nc = true, shape = Enum.PartType.Cylinder })
		P(f, "ClockRim", V(0.08, 3.1, 3.1), fcf * CFrame.new(0, 0, 0.02) * CFrame.Angles(0, math.rad(90), 0), GOLD, M.Metal, { nc = true, shape = Enum.PartType.Cylinder })
		for h = 0, 11 do
			local a = h * math.pi / 6
			P(f, "ClockTick", V(0.1, h % 3 == 0 and 0.4 or 0.22, 0.05), fcf * CFrame.new(math.sin(a) * 1.15, math.cos(a) * 1.15, -0.08) * CFrame.Angles(0, 0, -a), IRON, M.Metal, { nc = true })
		end
		P(f, "ClockHand", V(0.12, 0.9, 0.05), fcf * CFrame.new(0, 0, -0.1) * CFrame.Angles(0, 0, math.rad(-300)) * CFrame.new(0, 0.45, 0), IRON, M.Metal, { nc = true })
		P(f, "ClockHand", V(0.1, 1.2, 0.05), fcf * CFrame.new(0, 0, -0.12) * CFrame.Angles(0, 0, math.rad(-60)) * CFrame.new(0, 0.6, 0), IRON, M.Metal, { nc = true })
	end
	-- garage doors (roll up and over inside), lintels + keystones, lanterns on the piers between them
	for i, op in ipairs(ops) do
		local zc = CH.z0 + (op[1] + op[2]) / 2
		local dc = V(CH.x0 + 0.5, F0 + 4.5, zc)
		HK.rollDoor(f, "GarageDoor" .. i, CFrame.lookAt(dc, dc + V(1, 0, 0)), doorW, 9)
		P(f, "DoorLintel", V(0.5, 0.9, doorW + 1.2), CFrame.new(CH.x0 - 0.2, F0 + 9.45, zc), HL.tint(STONE, 0.1), M.Limestone)
		P(f, "Keystone", V(0.7, 1.5, 1.2), CFrame.new(CH.x0 - 0.3, F0 + 9.6, zc), STONE, M.Limestone)
	end
	for i = 1, 3 do PB.wallLantern(f, V(CH.x0, F0 + 7.2, CH.z0 + i * (doorW + pierW) + pierW / 2), V(-1, 0, 0)) end
	-- window dressings (outside faces)
	for _, op in ipairs(upOps) do
		local z = CH.z0 + (op[1] + op[2]) / 2
		PB.window(f, CFrame.lookAt(V(CH.x0, UF + 5.25, z), V(CH.x0 - 1, UF + 5.25, z)), 4, 5.5)
	end
	for _, op in ipairs({ { 3, 7 }, { 24, 28 } }) do
		local x = CH.x1 - (op[1] + op[2]) / 2
		PB.window(f, CFrame.lookAt(V(x, UF + 5.25, CH.z0), V(x, UF + 5.25, CH.z0 - 1)), 4, 5.5)
	end
	for _, op in ipairs({ { 6, 10 }, { 18, 22 } }) do
		local x = CH.x0 + (op[1] + op[2]) / 2
		PB.window(f, CFrame.lookAt(V(x, UF + 5.25, CH.z1), V(x, UF + 5.25, CH.z1 + 1)), 4, 5.5)
	end
	for _, op in ipairs({ { 8, 12 }, { 26, 30 } }) do
		local z = CH.z1 - (op[1] + op[2]) / 2
		PB.window(f, CFrame.lookAt(V(CH.x1, UF + 5.25, z), V(CH.x1 + 1, UF + 5.25, z)), 4, 5.5)
	end
	PB.window(f, CFrame.lookAt(V(CH.x1 - 16, F0 + 6.5, CH.z0), V(CH.x1 - 16, F0 + 6.5, CH.z0 - 1)), 4, 5, { color = STONE2 })
	for _, op in ipairs({ { 10, 14 }, { 18, 22 } }) do
		local x = CH.x0 + (op[1] + op[2]) / 2
		PB.window(f, CFrame.lookAt(V(x, F0 + 6.5, CH.z1), V(x, F0 + 6.5, CH.z1 + 1)), 4, 5, { color = STONE2 })
	end
	-- side door (north wall, swings in)
	HK.swingDoor(f, "CoachSideDoor", V(CH.x1 - 1.5, F0 + 0.02, CH.z0 + 0.5), V(-1, 0, 0), 5, 8, Color3.fromRGB(70, 46, 32), M.Wood, 86, "Prompt", false, 1.2) -- (opens flat against the east wall, not into it)
	PB.wallLantern(f, V(CH.x1 - 8.0, F0 + 6.2, CH.z0), V(0, 0, -1))
	-- inside the garage: 4 display cars (facing the doors), bay lines, lights, a tool chest
	local cars = { "NimbusExecutive", "Solace", "Highland", "Blaze" }
	for i, op in ipairs(ops) do
		local zc = CH.z0 + (op[1] + op[2]) / 2
		HK.displayCar(f, HH.at(1359.5, F0, zc, -1, 0), cars[i])
		if i < 4 then P(f, "BayLine", V(16, 0.03, 0.25), CFrame.new(1360, F0 + 0.015, CH.z0 + op[2] + pierW / 2), Color3.fromRGB(235, 235, 235), M.SmoothPlastic, { nc = true }) end
	end
	for _, z in ipairs({ -303.5, -294, -284.5, -275 }) do HK.ceilingLight(f, g0, 1364.5, UF - 1.05, z, 16) end
	HK.ceilingLight(f, g0, 1374.7, UF - 1.05, -303, 14)
	HK.switch(f, g0, CFrame.lookAt(V(CH.x1 - 7.8, F0 + 4.5, CH.z0 + 1.07), V(CH.x1 - 7.8, F0 + 4.5, CH.z0 + 2)), "Garage")
	local tch = CFrame.lookAt(V(1376.0, F0, -300), V(1370, F0, -300)) -- against the east wall under the stair landing
	P(f, "ToolChest", V(4.4, 3.4, 1.8), tch * CFrame.new(0, 1.7, 0), Color3.fromRGB(170, 30, 30), M.Metal)
	for k = 0, 4 do P(f, "ToolDrawer", V(4.0, 0.08, 0.05), tch * CFrame.new(0, 0.5 + k * 0.6, -0.93), Color3.fromRGB(210, 210, 214), M.Metal, { nc = true }) end
	P(f, "ToolChestTop", V(4.6, 0.15, 2.0), tch * CFrame.new(0, 3.48, 0), Color3.fromRGB(40, 40, 44), M.Rubber)
	-- upstairs: games lounge
	local u = HK.model(f, "Lounge")
	HL.rug(u, CFrame.new(1356, UF, -277.5), 13, 13, Color3.fromRGB(120, 30, 40), Color3.fromRGB(60, 40, 34))
	PB.billiards(u, CFrame.new(1359, UF, -291.5))
	for _, x in ipairs({ 1356.5, 1361.5 }) do HK.pendant(u, g1, x, RT - 0.05, -291.5, 3, Color3.fromRGB(255, 226, 170)) end
	HK.tv(u, CFrame.lookAt(V(1349.2, UF + 5.2, -279.25), V(1351, UF + 5.2, -279.25)), 4.4, g1 .. "TV")
	HL.sofa(u, HH.at(1358.2, UF, -279.25, -1, 0), 9, Color3.fromRGB(70, 52, 40), Color3.fromRGB(176, 140, 84))
	HL.coffeeTable(u, HH.at(1353.6, UF, -279.25, -1, 0), 4.6, 2.4)
	HL.armchair(u, HH.at(1363.5, UF, -273.2, -0.5, -0.85), Color3.fromRGB(110, 70, 48), Color3.fromRGB(236, 228, 212))
	local bx = CFrame.lookAt(V(1360, UF, -306.8), V(1360, UF, -304)) -- bar along the north wall, between its windows
	P(u, "BackBar", V(10, 3.2, 1.4), bx * CFrame.new(0, 1.6, 0), Color3.fromRGB(70, 46, 32), M.Wood)
	P(u, "BackBarShelf", V(10, 0.2, 1.0), bx * CFrame.new(0, 5.2, 0.2), Color3.fromRGB(70, 46, 32), M.Wood)
	for k = 0, 9 do
		HL.vcyl(u, "Bottle", 1.0, 0.35, bx * CFrame.new(-4.5 + k, 5.3, 0.2), (k % 3 == 0) and Color3.fromRGB(40, 90, 50) or (k % 3 == 1) and Color3.fromRGB(150, 90, 30) or Color3.fromRGB(200, 200, 205), M.Glass, { nc = true, t = 0.2 })
	end
	P(u, "BarCounter", V(10, 3.4, 1.6), bx * CFrame.new(0, 1.7, -4.2), WOOD, M.Wood)
	P(u, "BarTop", V(10.4, 0.2, 2.0), bx * CFrame.new(0, 3.5, -4.2), Color3.fromRGB(30, 30, 32), M.Marble)
	for k = -1, 1 do HL.barStool(u, bx * CFrame.new(k * 3, 0, -6.2) * CFrame.Angles(0, math.rad(180), 0), Color3.fromRGB(110, 30, 36)) end
	HL.art(u, CFrame.lookAt(V(CH.x0 + 1.07, UF + 5.5, -298.25), V(CH.x0 + 2, UF + 5.5, -298.25)), 3.6, 2.6, 81)
	HL.plant(u, CFrame.new(1351.2, UF, -271.2), 5)
	HL.floorLamp(u, CFrame.new(1360.8, UF, -271.4), g1)
	for _, p in ipairs({ { 1355, -277 }, { 1366, -279 }, { 1360, -303.5 }, { 1374.5, -302 } }) do HK.ceilingLight(u, g1, p[1], RT - 0.05, p[2], 16) end
	HK.switch(u, g1, CFrame.lookAt(V(1369.5, UF + 4.5, CH.z0 + 1.07), V(1369.5, UF + 4.5, CH.z0 + 2)), "Lounge")
	return f
end

-- billiards table: cf = floor centre, long side along local X
function PB.billiards(parent, cf)
	local m = HK.model(parent, "Billiards")
	local L, W, H = 9, 4.6, 3.0
	local wood = Color3.fromRGB(70, 42, 26)
	P(m, "TableBody", V(L, 1.0, W), cf * CFrame.new(0, H - 0.6, 0), wood, M.Wood)
	for _, x in ipairs({ -L / 2 + 0.6, 0, L / 2 - 0.6 }) do for _, z in ipairs({ -W / 2 + 0.6, W / 2 - 0.6 }) do
		P(m, "TableLeg", V(0.7, H - 1.1, 0.7), cf * CFrame.new(x, (H - 1.1) / 2, z), wood, M.Wood)
	end end
	P(m, "Felt", V(L - 0.8, 0.12, W - 0.8), cf * CFrame.new(0, H - 0.04, 0), Color3.fromRGB(30, 110, 60), M.Fabric)
	for _, s in ipairs({ -1, 1 }) do
		P(m, "Cushion", V(L - 0.2, 0.35, 0.4), cf * CFrame.new(0, H + 0.12, s * (W / 2 - 0.2)), wood, M.Wood)
		P(m, "Cushion", V(0.4, 0.35, W - 0.2), cf * CFrame.new(s * (L / 2 - 0.2), H + 0.12, 0), wood, M.Wood)
	end
	for _, x in ipairs({ -L / 2 + 0.45, 0, L / 2 - 0.45 }) do for _, z in ipairs({ -W / 2 + 0.45, W / 2 - 0.45 }) do
		HL.vcyl(m, "Pocket", 0.14, 0.55, cf * CFrame.new(x, H + 0.02, z), Color3.fromRGB(14, 14, 14), M.SmoothPlastic, { nc = true })
	end end
	local cols = { Color3.fromRGB(220, 180, 30), Color3.fromRGB(30, 60, 170), Color3.fromRGB(190, 30, 30), Color3.fromRGB(100, 30, 130), Color3.fromRGB(230, 120, 30), Color3.fromRGB(30, 120, 60), Color3.fromRGB(120, 30, 30), Color3.fromRGB(16, 16, 16) }
	local k = 0
	for row = 0, 3 do for j = 0, row do
		k += 1
		HL.ball(m, "PoolBall", 0.32, cf * CFrame.new(1.6 + row * 0.29, H + 0.18, (j - row / 2) * 0.33), cols[(k - 1) % #cols + 1], M.SmoothPlastic, { nc = true })
	end end
	HL.ball(m, "CueBall", 0.32, cf * CFrame.new(-2.2, H + 0.18, 0), Color3.fromRGB(240, 240, 236), M.SmoothPlastic, { nc = true })
	P(m, "Cue", V(5.2, 0.12, 0.12), cf * CFrame.new(-0.6, H + 0.08, 1.4) * CFrame.Angles(0, math.rad(8), 0), Color3.fromRGB(200, 160, 100), M.Wood, { nc = true })
	return m
end

---------------------------------------------------------------------------------------------- build
---------------------------------------------------------------------------------------------- 5) the palace (stage 2)
-- Main block 64 x 48 (two storeys + a dome over the grand hall), a one-storey (double height) wing each side.
-- All x / z below are wall CENTRE lines (walls 1 thick). Front = +z (the forecourt), back = -z (the gardens).
PB.PAL = { F0 = PB.PT + 2.0 } -- ground floor top (4 steps up from the forecourt)
PB.PAL.UF = PB.PAL.F0 + 17 -- upper floor top (16 clear below + 1 slab)
PB.PAL.RT = PB.PAL.UF + 13 -- main roof slab bottom (upper floor 13 clear)
PB.PAL.WR = PB.PAL.F0 + 22 -- wing roof slab bottom (ballroom / pool hall 22 clear)
PB.MB = { x0 = 1248, x1 = 1312, zf = -322, zb = -370 }
PB.WW = { x0 = 1226, x1 = 1248, zf = -308, zb = -370 } -- ballroom
PB.EW = { x0 = 1312, x1 = 1334, zf = -308, zb = -370 } -- pool hall, lobby, changing rooms
PB.HALL = { x0 = 1266, x1 = 1294 }
-- the indoor pool's water (inside faces of the basin): on the 4-stud terrain grid so the terrain water fills it exactly
PB.POOL = { x0 = 1316, x1 = 1328, z0 = -360, z1 = -336, bottom = 44, water = 51.05 }
PB.DOME = { x = 1280, z = -346, r = 11 }
PB.STAIR = { landZ = -362.5, footZ = -348.1, cx0 = 1273.5, cx1 = 1286.5 } -- imperial stair (see PB.palaceStair)
local MARBLE = Color3.fromRGB(236, 234, 228)
local PLASTER = Color3.fromRGB(241, 236, 225)
local WOODF = Color3.fromRGB(150, 110, 76)
local WOODF2 = Color3.fromRGB(170, 126, 86)
local DOORWOOD = Color3.fromRGB(96, 66, 44)
PB.MARBLE, PB.PLASTER = MARBLE, PLASTER

-- wall along x (axis "x": at z = line) or along z (axis "z": at x = line), from a to b; openings in ABSOLUTE
-- coordinates along the wall { u0, u1, bottom, top } (bottom / top relative to the wall's own bottom y0)
local function wallA(f, name, axis, line, a, b, y0, h, color, mat, ops, t)
	local rel = {}
	for _, o in ipairs(ops or {}) do
		if o.rel then table.insert(rel, { o[1], o[2], o[3], o[4] }) continue end
		local u0, u1 = math.abs(o[1] - a), math.abs(o[2] - a)
		table.insert(rel, { math.min(u0, u1), math.max(u0, u1), o[3], o[4] })
	end
	if axis == "x" then return HK.wall(f, name, a, line, b, line, y0, h, t or 1, color, mat, rel) end
	return HK.wall(f, name, line, a, line, b, y0, h, t or 1, color, mat, rel)
end
PB.wallA = wallA

-- framed swing door in a wall (axis / line as wallA) across u0..u1, floor y, leaf height h, opening into the side
-- 'into' (+1 / -1 along the wall's normal). o: double, glass, mode, frame colour, t (wall thickness)
local function doorA(f, name, axis, line, u0, u1, y, h, into, o)
	o = o or {}
	local w = u1 - u0
	local function pos(u) if axis == "x" then return V(u, y + 0.06, line) else return V(line, y + 0.06, u) end end
	local dirP = (axis == "x") and V(1, 0, 0) or V(0, 0, 1)
	local sgn = (axis == "x") and -1 or 1 -- the side a positive swing opens a +u leaf towards
	local swing = 86 * ((into == sgn) and 1 or -1)
	local col, mat, mode = o.color or DOORWOOD, o.mat or M.Wood, o.mode or "Prompt"
	if o.double then
		HK.swingDoor(f, name .. "L", pos(u0), dirP, w / 2, h - 0.06, col, mat, swing, mode, o.glass)
		HK.swingDoor(f, name .. "R", pos(u1), -dirP, w / 2, h - 0.06, col, mat, -swing, mode, o.glass)
	else
		HK.swingDoor(f, name, pos(u0), dirP, w, h - 0.06, col, mat, swing, mode, o.glass)
	end
	-- frame (jambs + head), proud of both wall faces
	local fd = (o.t or 1) + 0.3
	local fdj = o.flush and (o.t or 1) or fd -- (round 43) o.flush: jambs flush with the wall faces
	local fc = o.frame or STONE
	local function bx(u, uw, yy, hh, d)
		d = d or fd
		if axis == "x" then return P(f, name .. "Frame", V(uw, hh, d), CFrame.new(u, yy, line), fc, M.Limestone) end
		return P(f, name .. "Frame", V(d, hh, uw), CFrame.new(line, yy, u), fc, M.Limestone)
	end
	bx(u0 - 0.2, 0.4, y + (h + 0.4) / 2, h + 0.4, fdj)
	bx(u1 + 0.2, 0.4, y + (h + 0.4) / 2, h + 0.4, fdj)
	bx((u0 + u1) / 2, w + 0.8, y + h + 0.2, 0.4)
end
PB.doorA = doorA

-- a wall with its windows and doors: spec = { name, axis, line, a, b, y0, h, color, mat, out (+1/-1 outside
-- direction for exterior walls), floor (floor level for doors / sills), wins = { {uc, w, sill, h} }, doors =
-- { {u0, u1, h, into, opts} } }
local function buildWall(f, sp)
	local ops = {}
	local fl = sp.floor or sp.y0
	for _, wn in ipairs(sp.wins or {}) do table.insert(ops, { wn[1] - wn[2] / 2, wn[1] + wn[2] / 2, fl + wn[3] - sp.y0, fl + wn[3] + wn[4] - sp.y0 }) end
	for _, e in ipairs(sp.extra or {}) do table.insert(ops, e) end -- (relative to the wall start, already)
	for _, d in ipairs(sp.doors or {}) do table.insert(ops, { d[1], d[2], 0, fl + d[3] + 0.4 - sp.y0 }) end
	wallA(f, sp.name, sp.axis, sp.line, sp.a, sp.b, sp.y0, sp.h, sp.color, sp.mat, ops, sp.t)
	for _, wn in ipairs(sp.wins or {}) do
		local yc = fl + wn[3] + wn[4] / 2
		local p, look
		if sp.axis == "x" then p = V(wn[1], yc, sp.line + (sp.out or 1) * 0.5); look = V(0, 0, sp.out or 1)
		else p = V(sp.line + (sp.out or 1) * 0.5, yc, wn[1]); look = V(sp.out or 1, 0, 0) end
		PB.window(f, CFrame.lookAt(p, p + look), wn[2], wn[4], { color = STONE })
	end
	for i, d in ipairs(sp.doors or {}) do
		doorA(f, (sp.doorName or "Door") .. i, sp.axis, sp.line, d[1], d[2], fl, d[3], d[4], d[5])
	end
	return ops
end
PB.buildWall = buildWall

-- ring of boxes round a rectangle's OUTER faces (x0..x1, z0..z1 = outer faces), w proud, from y0 to y1; sides =
-- which sides to do ("f" = +z front, "b" = -z back, "w" = -x, "e" = +x)
local function ringR(f, name, x0, x1, z0, z1, w, y0, y1, color, mat, sides)
	sides = sides or "fbwe"
	if sides:find("f") then HK.box(f, name, x0 - w, y0, z1, x1 + w, y1, z1 + w, color, mat) end
	if sides:find("b") then HK.box(f, name, x0 - w, y0, z0 - w, x1 + w, y1, z0, color, mat) end
	if sides:find("w") then HK.box(f, name, x0 - w, y0, z0, x0, y1, z1, color, mat) end
	if sides:find("e") then HK.box(f, name, x1, y0, z0, x1 + w, y1, z1, color, mat) end
end

-- horizontal rustication grooves on a wall face (x0,z0)-(x1,z1) = the outer face line, 'out' = outward normal,
-- between y0 and y1, skipping the openings (absolute { u0, u1, yb, yt } with yb / yt absolute heights)
function PB.rust(f, x0, z0, x1, z1, out, y0, y1, holes, step)
	local a, b = V(x0, 0, z0), V(x1, 0, z1)
	local len = (b - a).Magnitude
	local cfl = CFrame.lookAt(a, b)
	local along = (math.abs(x1 - x0) > math.abs(z1 - z0)) and "x" or "z"
	local hs = {}
	for _, h in ipairs(holes or {}) do
		local u0 = math.abs(h[1] - (along == "x" and x0 or z0))
		local u1 = math.abs(h[2] - (along == "x" and x0 or z0))
		table.insert(hs, { math.min(u0, u1), math.max(u0, u1), h[3], h[4] })
	end
	table.sort(hs, function(p, q) return p[1] < q[1] end)
	for y = y0, y1, step or 1.5 do
		local cur, pieces = 0, {}
		for _, h in ipairs(hs) do
			if y > h[3] - 0.25 and y < h[4] + 0.25 then
				if h[1] - 0.7 > cur then table.insert(pieces, { cur, h[1] - 0.7 }) end
				cur = math.max(cur, h[2] + 0.7)
			end
		end
		if len > cur then table.insert(pieces, { cur, len }) end
		for _, pc in ipairs(pieces) do
			local l = pc[2] - pc[1]
			if l > 0.3 then P(f, "Rustication", V(0.12, 0.16, l), cfl * CFrame.new(0, y, -(pc[1] + pc[2]) / 2) + out * 0.03, STONE2, M.Limestone, { nc = true }) end
		end
	end
end

-- sliding pocket door in a wall (axis / line as wallA), opening u0..u1 (absolute), floor y, height h: a wooden leaf
-- in the middle of the wall that slides 'dir' (+1 / -1 along the wall) into the wall when opened; a frame round the
-- opening. The interact script moves the model to OpenCF (attribute Pocket: it hides inside the wall by design).
function PB.pocketDoor(f, name, axis, line, u0, u1, y, h, dir)
	local w = u1 - u0
	local m = HK.model(f, name)
	local uc = (u0 + u1) / 2
	local along = axis == "x" and V(1, 0, 0) or V(0, 0, 1)
	local c = axis == "x" and V(uc, y + 0.06 + (h - 0.06) / 2, line) or V(line, y + 0.06 + (h - 0.06) / 2, uc)
	local cf = CFrame.lookAt(c, c + (axis == "x" and V(0, 0, 1) or V(1, 0, 0))) -- local X along the wall
	local leaf = P(m, "Leaf", V(w, h - 0.06, 0.3), cf, DOORWOOD, M.Wood)
	for _, s in ipairs({ -1, 1 }) do
		P(m, "Panel", V(w - 1.0, (h - 1.2) / 2 - 0.3, 0.06), cf * CFrame.new(0, s * (h - 1.2) / 4, s * 0 + 0.17), HL.tint(DOORWOOD, 0.08), M.Wood, { nc = true })
		P(m, "Panel", V(w - 1.0, (h - 1.2) / 2 - 0.3, 0.06), cf * CFrame.new(0, s * (h - 1.2) / 4, -0.17), HL.tint(DOORWOOD, 0.08), M.Wood, { nc = true })
		P(m, "Pull", V(0.2, 1.2, 0.08), cf * CFrame.new(-dir * (w / 2 - 0.5), 0, s * 0.18), GOLD, M.Metal, { nc = true })
	end
	m.PrimaryPart = leaf
	m:SetAttribute("Mode", "Prompt")
	m:SetAttribute("Pocket", true)
	m:SetAttribute("OpenCF", leaf.CFrame * CFrame.new(dir * w, 0, 0) * CFrame.new(0, 0, 0))
	-- the leaf slides along local X: +X of cf is 'along' for axis z? (lookAt +x -> right vector = -z): fix the sign
	local rightAlong = cf.RightVector:Dot(along)
	m:SetAttribute("OpenCF", leaf.CFrame * CFrame.new(dir * w * rightAlong, 0, 0))
	CS:AddTag(m, "HC_Door")
	-- frame (jambs + head), proud of both faces
	local fd = 1.3
	local function bx(u, uw, yy, hh)
		if axis == "x" then return P(f, name .. "Frame", V(uw, hh, fd), CFrame.new(u, yy, line), STONE, M.Limestone) end
		return P(f, name .. "Frame", V(fd, hh, uw), CFrame.new(line, yy, u), STONE, M.Limestone)
	end
	bx(u0 - 0.2, 0.4, y + (h + 0.4) / 2, h + 0.4)
	bx(u1 + 0.2, 0.4, y + (h + 0.4) / 2, h + 0.4)
	bx(uc, w + 0.8, y + h + 0.2, 0.4)
	return m
end

function PB.palaceShell(house)
	local f = HK.model(house, "Palace")
	local PAL = PB.PAL
	local F0, UF, RT, WR = PAL.F0, PAL.UF, PAL.RT, PAL.WR
	local MB, WW, EW = PB.MB, PB.WW, PB.EW
	local G0 = F0 - 0.3 -- walls / podium top (the floor finishes are 0.3 thick)
	-- ground: grass only away from the stonework; terrain kept under the podium
	PB.bare(Region3.new(V(WW.x0 - 6, PB.PT - 16, MB.zb - 14), V(EW.x1 + 48, PB.PT + 8, WW.zf + 2)):ExpandToGrid(4))
	workspace.Terrain:FillBlock(CFrame.new((WW.x0 + EW.x1) / 2, F0 + 8, (MB.zb + WW.zf) / 2), V(EW.x1 - WW.x0 + 6, 16, WW.zf - MB.zb + 6), M.Air)
	-- podium (base course): under the building, the portico and the back terrace, 1 stud past the wall lines
	local pod = HK.model(f, "Podium")
	-- (the bay between the wings is forecourt paving: the podium stops at the main block's front there)
	HK.box(pod, "Podium", WW.x0 - 1, PB.PT - 3, MB.zb - 1, WW.x1 + 0.5, G0, WW.zf + 1, STONE2, M.Limestone)
	do -- east wing: round the pool basin (PB.POOL; the basin walls are 0.5 thick)
		local q = PB.POOL
		local X0, X1, Z0, Z1 = EW.x0 - 0.5, EW.x1 + 1, MB.zb - 1, EW.zf + 1
		local hx0, hx1, hz0, hz1 = q.x0 - 0.5, q.x1 + 0.5, q.z0 - 0.5, q.z1 + 0.5
		HK.box(pod, "Podium", X0, PB.PT - 3, Z0, hx0, G0, Z1, STONE2, M.Limestone)
		HK.box(pod, "Podium", hx1, PB.PT - 3, Z0, X1, G0, Z1, STONE2, M.Limestone)
		HK.box(pod, "Podium", hx0, PB.PT - 3, Z0, hx1, G0, hz0, STONE2, M.Limestone)
		HK.box(pod, "Podium", hx0, PB.PT - 3, hz1, hx1, G0, Z1, STONE2, M.Limestone)
	end
	HK.box(pod, "Podium", WW.x1 + 0.5, PB.PT - 3, MB.zb - 1, EW.x0 - 0.5, G0, MB.zf + 0.5, STONE2, M.Limestone)
	HK.box(pod, "Podium", 1262, PB.PT, MB.zf + 0.5, 1298, G0, -311, STONE2, M.Limestone) -- portico (on the paving)
	HK.box(pod, "Podium", WW.x0 - 1, PB.PT - 3, -377, EW.x1 + 1, G0, MB.zb - 1, STONE2, M.Limestone) -- back terrace
	-- floor finishes (centre line to centre line), 0.3 thick
	local fin = HK.model(f, "Floors")
	local function floor(name, x0, x1, z0, z1, color, mat) return HK.box(fin, name, x0, G0, z0, x1, F0, z1, color, mat) end
	floor("BallroomFloor", WW.x0, WW.x1, WW.zb, WW.zf, MARBLE, M.Marble)
	do -- pool hall floor round the basin and its 1-stud coping
		local q, c = PB.POOL, Color3.fromRGB(222, 228, 230)
		floor("PoolHallFloor", EW.x0, q.x0 - 1, EW.zb, -328, c, M.Marble)
		floor("PoolHallFloor", q.x1 + 1, EW.x1, EW.zb, -328, c, M.Marble)
		floor("PoolHallFloor", q.x0 - 1, q.x1 + 1, EW.zb, q.z0 - 1, c, M.Marble)
		floor("PoolHallFloor", q.x0 - 1, q.x1 + 1, q.z1 + 1, -328, c, M.Marble)
	end
	floor("LobbyFloor", EW.x0, EW.x1, -316, EW.zf, MARBLE, M.Marble)
	floor("ChangingFloor", EW.x0, EW.x1, -328, -316, Color3.fromRGB(214, 218, 220), M.Marble)
	floor("LibraryFloor", MB.x0, PB.HALL.x0, -341, MB.zf, WOODF, M.WoodPlanks)
	floor("DrawingFloor", MB.x0, PB.HALL.x0, MB.zb, -341, WOODF2, M.WoodPlanks)
	floor("HallFloor", PB.HALL.x0, PB.HALL.x1, MB.zb, MB.zf, MARBLE, M.Marble)
	floor("VestibuleFloor", PB.HALL.x1, 1304, -334, MB.zf, MARBLE, M.Marble)
	floor("PowderFloor", 1304, MB.x1, -334, MB.zf, Color3.fromRGB(205, 200, 192), M.Marble)
	floor("KitchenFloor", PB.HALL.x1, MB.x1, -341, -334, Color3.fromRGB(200, 196, 188), M.Slate)
	floor("DiningFloor", PB.HALL.x1, MB.x1, MB.zb, -341, WOODF, M.WoodPlanks)
	floor("PorticoFloor", 1262, 1298, MB.zf, -311, MARBLE, M.Marble)
	floor("TerraceFloor", WW.x0 - 1, EW.x1 + 1, -377, MB.zb, PAVE, M.Pavement)

	------------------------------------------------------------------ outside walls
	local ext = HK.model(f, "Walls")
	local SW = { color = STONE, mat = M.Limestone }
	-- main block, front (ground: stone; upper: stucco)
	-- (the front doors: two leaves that open by themselves as you walk up, into the hall)
	local frontG = buildWall(ext, { name = "FrontWall", axis = "x", line = MB.zf, a = MB.x0, b = MB.x1, y0 = G0, h = UF - G0, color = STONE, mat = M.Limestone, out = 1, floor = F0,
		wins = { { 1252, 4, 3, 10 }, { 1259.5, 4, 3, 10 }, { 1270.5, 3.5, 3, 10 }, { 1289.5, 3.5, 3, 10 }, { 1300.5, 4, 3, 10 }, { 1308, 4, 3, 10 } },
		doors = { { 1276, 1284, 13, -1, { double = true, mode = "Auto", color = Color3.fromRGB(70, 44, 30) } } }, doorName = "FrontDoor" })
	local frontU = buildWall(ext, { name = "FrontWallUp", axis = "x", line = MB.zf, a = MB.x0, b = MB.x1, y0 = UF, h = RT + 1 - UF, color = STUCCO, mat = M.Plaster, out = 1, floor = UF,
		wins = { { 1252, 4, 2.5, 7.5 }, { 1259.5, 4, 2.5, 7.5 }, { 1300.5, 4, 2.5, 7.5 }, { 1308, 4, 2.5, 7.5 } },
		doors = { { 1274, 1279, 9, -1, { double = true, glass = true } }, { 1281, 1286, 9, -1, { double = true, glass = true } } }, doorName = "BalconyDoor" })
	-- main block, back
	local backG = buildWall(ext, { name = "BackWall", axis = "x", line = MB.zb, a = MB.x0, b = MB.x1, y0 = G0, h = UF - G0, color = STONE, mat = M.Limestone, out = -1, floor = F0,
		wins = { { 1280, 8, 10.2, 5 } },
		doors = { { 1251, 1256, 10, 1, { double = true, glass = true } }, { 1258, 1263, 10, 1, { double = true, glass = true } },
			{ 1297, 1302, 10, 1, { double = true, glass = true } }, { 1304, 1309, 10, 1, { double = true, glass = true } } }, doorName = "TerraceDoor" })
	local backU = buildWall(ext, { name = "BackWallUp", axis = "x", line = MB.zb, a = MB.x0, b = MB.x1, y0 = UF, h = RT + 1 - UF, color = STUCCO, mat = M.Plaster, out = -1, floor = UF,
		wins = { { 1272, 3.5, 2.5, 7 }, { 1288, 3.5, 2.5, 7 }, { 1296.5, 3, 2.5, 7 }, { 1303, 3.5, 2.5, 7 }, { 1309, 3.5, 2.5, 7 } },
		doors = { { 1251, 1256, 9.5, 1, { double = true, glass = true } }, { 1258, 1263, 9.5, 1, { double = true, glass = true } } }, doorName = "MasterBalconyDoor" })
	-- main block sides: shared with the wings below their roofs; small windows above the wing roofs
	buildWall(ext, { name = "SideWall", axis = "z", line = MB.x0, a = MB.zf, b = MB.zb, y0 = G0, h = RT + 1 - G0, color = STUCCO, mat = M.Plaster, out = -1, floor = F0,
		wins = { { -331, 3, WR + 1.6 - F0, 3.5 }, { -361, 3, WR + 1.6 - F0, 3.5 } },
		doors = { { -334, -328, 11, -1, { double = true } }, { -358, -352, 11, -1, { double = true } } }, doorName = "BallroomDoor" })
	buildWall(ext, { name = "SideWall", axis = "z", line = MB.x1, a = MB.zf, b = MB.zb, y0 = G0, h = RT + 1 - G0, color = STUCCO, mat = M.Plaster, out = 1, floor = F0,
		wins = { { -334.5, 3, WR + 1.6 - F0, 3.5 }, { -349, 3, WR + 1.6 - F0, 3.5 }, { -361, 3, WR + 1.6 - F0, 3.5 } },
		doors = { { -357, -352, 10, -1 } }, doorName = "PoolDoor" })
	-- west wing (ballroom)
	local wwO = buildWall(ext, { name = "WingWall", axis = "z", line = WW.x0, a = WW.zf, b = WW.zb, y0 = G0, h = WR + 1 - G0, color = STUCCO, mat = M.Plaster, out = -1, floor = F0,
		wins = { { -315, 5, 3, 13 }, { -327, 5, 3, 13 }, { -339, 5, 3, 13 }, { -351, 5, 3, 13 }, { -363, 5, 3, 13 } } })
	local wwF = buildWall(ext, { name = "WingWall", axis = "x", line = WW.zf, a = WW.x0, b = WW.x1, y0 = G0, h = WR + 1 - G0, color = STUCCO, mat = M.Plaster, out = 1, floor = F0,
		wins = { { 1231.5, 5, 3, 13 }, { 1242.5, 5, 3, 13 } } })
	local wwB = buildWall(ext, { name = "WingWall", axis = "x", line = WW.zb, a = WW.x0, b = WW.x1, y0 = G0, h = WR + 1 - G0, color = STUCCO, mat = M.Plaster, out = -1, floor = F0,
		doors = { { 1229.5, 1234.5, 11, 1, { double = true, glass = true } }, { 1239.5, 1244.5, 11, 1, { double = true, glass = true } } }, doorName = "BallroomTerraceDoor" })
	local wwI = buildWall(ext, { name = "WingWall", axis = "z", line = WW.x1, a = WW.zf, b = MB.zf, y0 = G0, h = WR + 1 - G0, color = STUCCO, mat = M.Plaster, out = 1, floor = F0,
		wins = { { -315, 4, 3, 10 } } })
	-- east wing (lobby + changing rooms + pool hall)
	local ewO = buildWall(ext, { name = "WingWall", axis = "z", line = EW.x1, a = EW.zf, b = EW.zb, y0 = G0, h = WR + 1 - G0, color = STUCCO, mat = M.Plaster, out = 1, floor = F0,
		wins = { { -322, 4, 9, 3 }, { -335, 5, 3, 13 }, { -346, 5, 3, 13 }, { -357, 5, 3, 13 } },
		doors = { { -315.4, -310.6, 7.5, -1, { double = true, glass = true } } }, doorName = "ColonnadeDoor" })
	local ewF = buildWall(ext, { name = "WingWall", axis = "x", line = EW.zf, a = EW.x0, b = EW.x1, y0 = G0, h = WR + 1 - G0, color = STUCCO, mat = M.Plaster, out = 1, floor = F0,
		wins = { { 1317.5, 4, 3, 10 }, { 1328.5, 4, 3, 10 } } })
	local ewB = buildWall(ext, { name = "WingWall", axis = "x", line = EW.zb, a = EW.x0, b = EW.x1, y0 = G0, h = WR + 1 - G0, color = STUCCO, mat = M.Plaster, out = -1, floor = F0,
		wins = { { 1330, 4, 3, 13 } },
		doors = { { 1318, 1323, 11, 1, { double = true, glass = true } } }, doorName = "PoolTerraceDoor" })
	local ewI = buildWall(ext, { name = "WingWall", axis = "z", line = EW.x0, a = EW.zf, b = MB.zf, y0 = G0, h = WR + 1 - G0, color = STUCCO, mat = M.Plaster, out = -1, floor = F0,
		wins = { { -320, 3, 9, 3 } },
		doors = { { -315.4, -310.6, 8, 1, { double = true, glass = true } } }, doorName = "LobbyDoor" })
	PB._ops = { frontG = frontG, frontU = frontU, backG = backG, backU = backU, wwO = wwO, wwF = wwF, wwB = wwB, wwI = wwI, ewO = ewO, ewF = ewF, ewB = ewB, ewI = ewI }

	------------------------------------------------------------------ inside walls (ground floor)
	local inn = HK.model(f, "InnerWalls")
	local IW = function(sp) sp.color = sp.color or PLASTER; sp.mat = sp.mat or M.Plaster; sp.y0 = sp.y0 or G0; sp.h = sp.h or (UF - 1 - G0); sp.floor = sp.floor or F0; return buildWall(inn, sp) end
	IW({ name = "HallWall", axis = "z", line = PB.HALL.x0, a = MB.zf, b = MB.zb, doors = { { -334, -328, 11, -1, { double = true } }, { -347.6, -341.6, 11, -1, { double = true } } }, doorName = "HallDoorW" })
	IW({ name = "HallWall", axis = "z", line = PB.HALL.x1, a = MB.zf, b = MB.zb, doors = { { -329.5, -324.5, 10, -1 }, { -347.6, -341.6, 11, 1, { double = true } } }, doorName = "HallDoorE" })
	IW({ name = "LibraryWall", axis = "x", line = -341, a = MB.x0, b = PB.HALL.x0, doors = { { 1258.5, 1264.5, 10, 1, { double = true } } }, doorName = "LibraryDoor" })
	IW({ name = "PowderWall", axis = "z", line = 1304, a = MB.zf, b = -334, doors = { { -327, -323, 9, -1 }, { -333, -329, 9, -1 } }, doorName = "PowderDoor" })
	IW({ name = "PowderWall", axis = "x", line = -328, a = 1304, b = MB.x1 })
	IW({ name = "KitchenWall", axis = "x", line = -334, a = PB.HALL.x1, b = MB.x1, doors = { { 1295, 1299, 9, 1 } }, doorName = "KitchenDoor" })
	IW({ name = "KitchenWall", axis = "x", line = -341, a = PB.HALL.x1, b = MB.x1, doors = { { 1304, 1309, 10, -1 } }, doorName = "DiningDoor" })
	-- east wing: lobby / changing rooms / pool hall
	IW({ name = "LobbyWall", axis = "x", line = -316, a = EW.x0, b = EW.x1, h = WR - G0, doors = { { 1313, 1318, 9, -1 }, { 1328, 1333, 9, -1 } }, doorName = "ChangingDoor" })
	IW({ name = "ChangingWall", axis = "z", line = 1323, a = -316, b = -328, h = 11 })
	IW({ name = "ChangingWall", axis = "x", line = -328, a = EW.x0, b = EW.x1, h = WR - G0, doors = { { 1317, 1322, 9, -1 }, { 1324, 1329, 9, -1 } }, doorName = "PoolHallDoor" })
	HK.box(inn, "ChangingCeiling", EW.x0 + 0.5, F0 + 10.7, -327.5, EW.x1 - 0.5, F0 + 11, -316.5, PLASTER, M.Plaster) -- (low ceiling over the changing rooms)

	------------------------------------------------------------------ upper floor
	local up = HK.model(f, "UpperFloor")
	local ST = PB.STAIR
	local holes = { { PB.HALL.x0 + 0.5, PB.HALL.x1 - 0.5, MB.zb + 0.5, ST.footZ }, { ST.cx0, ST.cx1, ST.footZ, -329.5 } }
	HH.slab(up, "UpperFloor", MB.x0 + 0.5, MB.x1 - 0.5, MB.zb + 0.5, MB.zf - 0.5, UF - 1, UF, holes, MARBLE, M.Marble)
	HH.slab(up, "Ceiling", MB.x0 + 0.5, MB.x1 - 0.5, MB.zb + 0.5, MB.zf - 0.5, UF - 1.06, UF - 1.0, holes, PLASTER, M.Plaster)
	for _, c in ipairs(up:GetChildren()) do if c.Name == "Ceiling" then c.CanCollide = false; c.CanTouch = false end end
	-- room floors (wood) a little above the gallery marble
	HK.box(up, "RoomFloor", MB.x0 + 0.5, UF, MB.zb + 0.5, PB.HALL.x0 - 0.5, UF + 0.05, MB.zf - 0.5, WOODF2, M.WoodPlanks)
	HK.box(up, "RoomFloor", PB.HALL.x1 + 0.5, UF, MB.zb + 0.5, MB.x1 - 0.5, UF + 0.05, MB.zf - 0.5, WOODF2, M.WoodPlanks)
	local UW = function(sp) sp.color = sp.color or PLASTER; sp.mat = sp.mat or M.Plaster; sp.y0 = sp.y0 or UF; sp.h = sp.h or (RT - UF); sp.floor = sp.floor or (UF + 0.05); return buildWall(up, sp) end
	UW({ name = "GalleryWall", axis = "z", line = PB.HALL.x0, a = MB.zf, b = MB.zb, doors = { { -346.6, -341.6, 9, -1 } }, doorName = "MasterDoor" })
	UW({ name = "GalleryWall", axis = "z", line = PB.HALL.x1, a = MB.zf, b = MB.zb, doors = { { -337, -332, 9, 1 }, { -346.6, -341.6, 9, 1, { double = true } } }, doorName = "GuestDoor" })
	UW({ name = "MasterWall", axis = "x", line = -340, a = MB.x0, b = PB.HALL.x0, doors = { { 1250, 1255, 9, 1 }, { 1259, 1264, 9, 1 } }, doorName = "SuiteDoor" })
	UW({ name = "MasterWall", axis = "z", line = 1256, a = MB.zf, b = -340 })
	UW({ name = "GuestWall", axis = "x", line = -338, a = PB.HALL.x1, b = MB.x1 })
	-- (guest corridor 5 clear: the 5-wide door from the gallery swings into it without touching the far wall)
	UW({ name = "GuestWall", axis = "z", line = 1300, a = -338, b = MB.zb, doors = { { -351, -347, 9, 1 }, { -367, -363, 9, 1 } }, doorName = "GuestDoorC" })
	UW({ name = "GuestWall", axis = "x", line = -354, a = 1300, b = MB.x1 })
	-- en-suites (round 40): GR1's in its north-east corner, GR2's and GR3's against the corridor; sliding pocket doors
	-- (the leaf slides into the wall), so nothing swings into the small rooms
	local ens = {
		{ wall = { "z", 1305, -322, -331 }, cross = { "x", -331, 1305, MB.x1 }, door = { -326.45, -322.55 }, slide = -1 },
		{ wall = { "z", 1305, -338, -345 }, cross = { "x", -345, 1300, 1305 }, door = { -344.5, -341.5 }, slide = 1 },
		{ wall = { "z", 1305, -354, -361 }, cross = { "x", -361, 1300, 1305 }, door = { -360.5, -357.5 }, slide = 1 },
	}
	for i, e in ipairs(ens) do
		local w = e.wall
		UW({ name = "EnsuiteWall", axis = w[1], line = w[2], a = w[3], b = w[4], extra = { { math.min(math.abs(e.door[1] - w[3]), math.abs(e.door[2] - w[3])), math.max(math.abs(e.door[1] - w[3]), math.abs(e.door[2] - w[3])), 0, 8.95, rel = true } } })
		UW({ name = "EnsuiteWall", axis = e.cross[1], line = e.cross[2], a = e.cross[3], b = e.cross[4] })
		PB.pocketDoor(up, "EnsuiteDoor" .. i, "z", w[2], e.door[1], e.door[2], UF + 0.05, 8.5, e.slide)
	end

	------------------------------------------------------------------ roofs (wings: plaster slabs; main: with the dome's round hole)
	local roof = HK.model(f, "Roofs")
	HK.box(roof, "WingRoof", WW.x0 + 0.5, WR, WW.zb + 0.5, WW.x1 - 0.5, WR + 1, WW.zf - 0.5, PLASTER, M.Plaster)
	HK.box(roof, "WingRoof", EW.x0 + 0.5, WR, EW.zb + 0.5, EW.x1 - 0.5, WR + 1, EW.zf - 0.5, PLASTER, M.Plaster)
	local slab = P(roof, "MainRoof", V(MB.x1 - MB.x0 - 1, 1, MB.zf - MB.zb - 1), CFrame.new((MB.x0 + MB.x1) / 2, RT + 0.5, (MB.zf + MB.zb) / 2), PLASTER, M.Plaster)
	local hole = Instance.new("Part"); hole.Shape = Enum.PartType.Cylinder; hole.Anchored = true
	hole.Size = V(4, PB.DOME.r * 2, PB.DOME.r * 2); hole.CFrame = CFrame.new(PB.DOME.x, RT + 0.5, PB.DOME.z) * CFrame.Angles(0, 0, math.rad(90))
	local ok, res = pcall(function() return game:GetService("GeometryService"):SubtractAsync(slab, { hole }, { CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false }) end)
	hole:Destroy()
	if ok and res and res[1] then
		local u = res[1]; u.Name = "MainRoof"; u.UsePartColor = true; u.Color = PLASTER; u.Material = M.Plaster; u.Anchored = true; u.Parent = roof
		slab:Destroy()
	else
		warn("PB: roof hole failed: " .. tostring(res))
	end
	return f
end

-- one classical column (Tuscan-Doric, fluted): base centre at 'b' (floor), shaft diameter d, top of the abacus at yTop
function PB.column(parent, b, d, yTop, o)
	o = o or {}
	local m = HK.model(parent, o.name or "Column")
	local col = o.color or STUCCO
	local y0 = b.Y
	P(m, "ColPlinth", V(d * 1.32, 0.5, d * 1.32), CFrame.new(b.X, y0 + 0.25, b.Z), STONE, M.Limestone)
	HL.vcyl(m, "ColTorus", 0.45, d * 1.22, CFrame.new(b.X, y0 + 0.5, b.Z), STONE, M.Limestone)
	HL.vcyl(m, "ColTorus", 0.25, d * 1.1, CFrame.new(b.X, y0 + 0.95, b.Z), STONE, M.Limestone, { nc = true })
	local sh0, sh1 = y0 + 1.2, yTop - 1.35
	HL.vcyl(m, "ColShaft", sh1 - sh0, d, CFrame.new(b.X, sh0, b.Z), col, M.Limestone)
	local nf = o.flutes or 12
	for i = 0, nf - 1 do
		local ang = i * 2 * math.pi / nf
		local c = CFrame.new(b.X, (sh0 + sh1) / 2, b.Z) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -(d / 2 - 0.04))
		P(m, "ColFlute", V(math.max(0.1, d * 0.07), sh1 - sh0 - 1.2, 0.1), c, STONE2, M.Limestone, { nc = true })
	end
	HL.vcyl(m, "ColAstragal", 0.25, d * 1.08, CFrame.new(b.X, sh1 - 0.45, b.Z), STONE, M.Limestone, { nc = true })
	HL.vcyl(m, "ColNeck", 0.3, d * 0.98, CFrame.new(b.X, sh1, b.Z), col, M.Limestone)
	HL.vcyl(m, "ColEchinus", 0.55, d * 1.25, CFrame.new(b.X, sh1 + 0.3, b.Z), STONE, M.Limestone)
	P(m, "ColAbacus", V(d * 1.38, 0.5, d * 1.38), CFrame.new(b.X, yTop - 0.25, b.Z), STONE, M.Limestone)
	return m
end

-- sloped stair rail (iron balusters, gold handrail): a = bottom, b = top, both on the walking line at the rail's
-- position. Newel posts at both ends unless o.noNewel.
function PB.stairRail(parent, a, b, o)
	o = o or {}
	local m = HK.model(parent, o.name or "StairRail")
	local L = (b - a).Magnitude
	if L < 0.3 then return m end
	local h = o.h or 3.5
	-- (round 43) the rails sit straight above the line a-b (they used to lean back over the floor at the foot)
	P(m, "Handrail", V(0.35, 0.3, L), CFrame.lookAt(a + V(0, h, 0), b + V(0, h, 0)) * CFrame.new(0, 0, -L / 2), GOLD, M.Metal)
	P(m, "BottomRail", V(0.25, 0.22, L), CFrame.lookAt(a + V(0, 0.55, 0), b + V(0, 0.55, 0)) * CFrame.new(0, 0, -L / 2), IRON, M.Metal)
	local n = math.max(1, math.floor(L / 0.75))
	for i = 1, n - 1 do
		local p = a:Lerp(b, i / n)
		P(m, "Baluster", V(0.14, h - 0.6, 0.14), CFrame.new(p + V(0, 0.55 + (h - 0.6) / 2, 0)), IRON, M.Metal)
		if i % 2 == 0 then HL.ball(m, "BalusterKnot", 0.28, CFrame.new(p + V(0, 0.55 + (h - 0.6) * 0.45, 0)), GOLD, M.Metal, { nc = true }) end
	end
	if not o.noNewel then
		for k, p in ipairs({ a, b }) do
			if o.skipNewel and o.skipNewel[k] then continue end
			P(m, "Newel", V(0.7, h + 0.4, 0.7), CFrame.new(p + V(0, (h + 0.4) / 2, 0)), IRON, M.Metal)
			HL.ball(m, "NewelBall", 0.6, CFrame.new(p + V(0, h + 0.7, 0)), GOLD, M.Metal, { nc = true })
		end
	end
	return m
end

-- level gallery rail: glass panels between gold posts, gold handrail
function PB.galleryRail(parent, a, b, o)
	o = o or {}
	local m = HK.model(parent, o.name or "GalleryRail")
	local L = (b - a).Magnitude
	if L < 0.3 then return m end
	local cf = CFrame.lookAt(a, b)
	P(m, "RailGlass", V(0.15, 3.1, L), cf * CFrame.new(0, 1.75, -L / 2), HK.C.Glass, M.Glass, { t = 0.6 })
	P(m, "RailShoe", V(0.4, 0.2, L), cf * CFrame.new(0, 0.1, -L / 2), GOLD, M.Metal)
	P(m, "Handrail", V(0.4, 0.3, L), cf * CFrame.new(0, 3.45, -L / 2), GOLD, M.Metal)
	local n = math.max(1, math.ceil(L / 4))
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		P(m, "RailPost", V(0.3, 3.4, 0.3), CFrame.new(p + V(0, 1.7, 0)), GOLD, M.Metal, { nc = true })
	end
	return m
end

function PB.palacePortico(f)
	local m = HK.model(f, "Portico")
	local PAL, MB = PB.PAL, PB.MB
	local F0, UF, RT = PAL.F0, PAL.UF, PAL.RT
	local zc = -313 -- column line
	local x0, x1 = 1262, 1298
	-- six giant columns (two storeys), the middle gap lines up with the front doors
	for _, x in ipairs({ 1265, 1271, 1277, 1283, 1289, 1295 }) do PB.column(m, V(x, F0, zc), 2.3, F0 + 27.1, { name = "PorticoColumn" }) end
	-- half columns (pilasters) against the wall behind the end columns
	for _, x in ipairs({ 1265, 1295 }) do
		P(m, "Respond", V(2.4, 25.9, 0.35), CFrame.new(x, F0 + 1.2 + 25.9 / 2, MB.zf + 0.68), STONE, M.Limestone)
		P(m, "RespondCap", V(3.0, 1.0, 0.6), CFrame.new(x, F0 + 26.6, MB.zf + 0.8), STONE, M.Limestone)
		P(m, "RespondBase", V(3.0, 1.0, 0.6), CFrame.new(x, F0 + 0.5, MB.zf + 0.8), STONE, M.Limestone)
	end
	-- entablature: architrave + frieze on the columns and back to the wall at both sides, cornice above
	local eA0, eA1 = F0 + 27.1, F0 + 28.6
	HK.box(m, "Architrave", x0 + 1, eA0, zc - 1.6, x1 - 1, eA1, zc + 1.6, STONE, M.Limestone)
	HK.box(m, "Architrave", x0 + 1, eA0, MB.zf + 0.5, x0 + 4.2, eA1, zc - 1.6, STONE, M.Limestone)
	HK.box(m, "Architrave", x1 - 4.2, eA0, MB.zf + 0.5, x1 - 1, eA1, zc - 1.6, STONE, M.Limestone)
	HK.box(m, "Frieze", x0 + 1, eA1, MB.zf + 0.5, x1 - 1, RT, zc + 1.4, STUCCO, M.Plaster)
	for i = 0, 16 do -- triglyphs along the front of the frieze
		local x = x0 + 2.2 + i * (x1 - x0 - 4.4) / 16
		P(m, "Triglyph", V(0.9, RT - eA1 - 0.1, 0.2), CFrame.new(x, (eA1 + RT) / 2, zc + 1.5), STONE, M.Limestone, { nc = true })
	end
	HK.box(m, "PorticoCornice", x0 - 0.4, RT, MB.zf + 0.5, x1 + 0.4, RT + 1.0, zc + 2.6, HL.tint(STONE, 0.12), M.Limestone)
	-- coffered ceiling under the portico roof
	HK.box(m, "PorticoCeiling", x0 + 1, eA1 - 0.13, MB.zf + 0.5, x1 - 1, eA1 - 0.08, zc - 1.6, STUCCO, M.Plaster, { nc = true })
	for i = 1, 5 do HK.box(m, "Coffer", x0 + 1 + i * (x1 - x0 - 2) / 6 - 0.3, eA1 - 0.7, MB.zf + 0.5, x0 + 1 + i * (x1 - x0 - 2) / 6 + 0.3, eA1 - 0.05, zc - 1.6, STONE, M.Limestone, { nc = true }) end
	HK.box(m, "Coffer", x0 + 1, eA1 - 0.7, -318 - 0.3, x1 - 1, eA1 - 0.05, -318 + 0.3, STONE, M.Limestone, { nc = true })
	-- pediment: recessed tympanum, raking cornices, a gold-rimmed medallion, urns on the corners and the top
	local pb, ph = RT + 1.0, 7.2
	local half = (x1 - x0) / 2 + 0.4
	local pz0, pz1 = MB.zf + 0.5, zc + 1.9 -- back / front of the tympanum
	local depth = pz1 - pz0
	local cx = (x0 + x1) / 2
	for _, sd in ipairs({ -1, 1 }) do
		local c = V(cx + sd * half / 2, pb + ph / 2, (pz0 + pz1) / 2)
		P(m, "Tympanum", V(depth, ph, half), CFrame.lookAt(c, c + V(sd, 0, 0)), STUCCO, M.Plaster, { cls = "WedgePart" }) -- (a wedge rises towards its +Z: the middle)
	end
	local slopeL = math.sqrt(half * half + ph * ph)
	for _, sd in ipairs({ -1, 1 }) do
		local pa = V(cx + sd * (half + 0.3), pb + 0.2, 0)
		local pt = V(cx, pb + ph + 0.35, 0)
		local mid = (pa + pt) / 2
		local cf = CFrame.lookAt(V(mid.X, mid.Y, (pz0 + pz1 + 0.8) / 2), V(pt.X, pt.Y, (pz0 + pz1 + 0.8) / 2))
		P(m, "RakingCornice", V(depth + 0.8, 0.9, slopeL + 1.0), cf, HL.tint(STONE, 0.12), M.Limestone)
	end
	local mc = CFrame.new(cx, pb + ph * 0.38, pz1 + 0.05) * CFrame.Angles(0, math.rad(90), 0)
	P(m, "MedallionRim", V(0.3, 3.6, 3.6), mc, GOLD, M.Metal, { nc = true, shape = Enum.PartType.Cylinder })
	P(m, "Medallion", V(0.4, 3.0, 3.0), mc * CFrame.new(0.05, 0, 0), STONE, M.Marble, { nc = true, shape = Enum.PartType.Cylinder })
	HL.urn(m, CFrame.new(cx, pb + ph + 0.8, (pz0 + pz1) / 2))
	for _, sd in ipairs({ -1, 1 }) do
		P(m, "Acroterion", V(1.6, 0.8, 1.6), CFrame.new(cx + sd * (half - 0.4), pb + 0.4, (pz0 + pz1) / 2 + 0.6), STONE, M.Limestone)
		HL.urn(m, CFrame.new(cx + sd * (half - 0.4), pb + 0.8, (pz0 + pz1) / 2 + 0.6))
	end
	-- the roof over the portico (behind the pediment)
	HK.box(m, "PorticoRoof", x0 + 0.6, RT + 0.3, MB.zf + 0.5, x1 - 0.6, RT + 0.95, zc + 1.6, STONE2, M.Slate) -- (just under the cornices' tops)
	-- steps up from the forecourt (4 x 0.5), stone cheeks with urns, gold handrails at both ends
	local PT = PB.PT
	for i = 1, 4 do
		local zf = -308 - 0.75 * (i - 1)
		HK.box(m, "PorticoStep", x0, PT, -311, x1, PT + 0.5 * i, zf, MARBLE, M.Marble)
	end
	for _, x in ipairs({ x0 - 0.8, x1 + 0.8 }) do
		HK.box(m, "StepCheek", x - 0.8, PT, -322 + 0.5, x + 0.8, F0 + 0.8, -308, STONE, M.Limestone)
		P(m, "StepCheekCap", V(2.0, 0.3, 2.0), CFrame.new(x, F0 + 0.95, -309), HL.tint(STONE, 0.15), M.Limestone)
		HL.urn(m, CFrame.new(x, F0 + 1.1, -309))
	end
	for _, x in ipairs({ x0 + 0.6, x1 - 0.6 }) do
		PB.stairRail(m, V(x, PT, -307.6), V(x, F0, -311), { name = "StepRail", h = 3.3 })
	end
	-- portico sides: balustrade from the end column back to the wall (the floor is 2 above the paving)
	for _, x in ipairs({ x0 + 0.6, x1 - 0.6 }) do
		PB.balustrade(m, V(x, F0, -311.6), V(x, F0, MB.zf + 0.6), { name = "PorticoSide", noEndPeds = true })
	end
	-- the balcony from the upstairs gallery, behind the columns
	local by = UF
	local bz = -316.4 -- (5 deep: the rail's pedestals stay clear of the doors)
	HK.box(m, "BalconySlab", 1268, by - 1, MB.zf + 0.5, 1292, by, bz, MARBLE, M.Marble)
	for i = 0, 5 do
		local x = 1268.6 + i * (1292 - 1268 - 1.2) / 5
		P(m, "BalconyConsole", V(0.8, 1.6, 4.8), CFrame.new(x, by - 1.8, MB.zf + 0.5 + 2.4), STONE, M.Limestone)
	end
	-- (pedestals between the three doors, not in front of them)
	for _, seg in ipairs({ { 1268.4, 1280 }, { 1280, 1291.6 } }) do
		PB.balustrade(m, V(seg[1], by, bz - 0.6), V(seg[2], by, bz - 0.6), { name = "BalconyBalustrade" })
	end
	PB.balustrade(m, V(1268.4, by, MB.zf + 0.6), V(1268.4, by, bz - 0.6), { name = "BalconyBalustrade", noEndPeds = true })
	PB.balustrade(m, V(1291.6, by, MB.zf + 0.6), V(1291.6, by, bz - 0.6), { name = "BalconyBalustrade", noEndPeds = true })
	-- front door dressing: a stone surround and a broken pediment, a lantern each side
	HK.box(m, "DoorSurround", 1274.6, F0, MB.zf + 0.5, 1275.4, F0 + 14.4, MB.zf + 0.9, STONE, M.Limestone)
	HK.box(m, "DoorSurround", 1284.6, F0, MB.zf + 0.5, 1285.4, F0 + 14.4, MB.zf + 0.9, STONE, M.Limestone)
	HK.box(m, "DoorSurround", 1274.6, F0 + 13.6, MB.zf + 0.5, 1285.4, F0 + 14.4, MB.zf + 0.9, STONE, M.Limestone)
	HK.box(m, "DoorHood", 1273.8, F0 + 14.4, MB.zf + 0.5, 1286.2, F0 + 15.0, MB.zf + 1.4, HL.tint(STONE, 0.12), M.Limestone)
	P(m, "DoorKeystone", V(1.2, 1.9, 0.6), CFrame.new(1280, F0 + 14.45, MB.zf + 1.1), STONE, M.Limestone) -- (top above the hood's)
	for _, x in ipairs({ 1273.4, 1286.6 }) do PB.wallLantern(m, V(x, F0 + 9, MB.zf + 0.5), V(0, 0, 1)) end
	return m
end

-- the imperial staircase at the back of the grand hall: one 13-wide flight up to a landing against the back wall,
-- then two 7-wide flights turning back along the side walls up to the gallery. Solid marble. The hole in the upper
-- floor ends exactly where the side flights end (PB.STAIR.footZ).
function PB.palaceStair(f)
	local m = HK.model(f, "GrandStair")
	local PAL, MB, H, ST = PB.PAL, PB.MB, PB.HALL, PB.STAIR
	local F0, UF = PAL.F0, PAL.UF
	local mid = F0 + (UF - F0) / 2
	local hx0, hx1 = H.x0 + 0.5, H.x1 - 0.5
	local zb = MB.zb + 0.5
	-- landing
	HK.box(m, "Landing", hx0, F0, zb, hx1, mid, ST.landZ, MARBLE, M.Marble)
	-- central flight (solid), from the hall floor up to the landing
	HK.stairs(m, "CentralFlight", V((ST.cx0 + ST.cx1) / 2, F0, ST.footZ), V(0, 0, -1), ST.cx1 - ST.cx0, mid - F0, MARBLE, M.Marble, false, true)
	-- side flights: solid block under them, then the steps from the landing up to the gallery
	for _, side in ipairs({ { hx0, ST.cx0 }, { ST.cx1, hx1 } }) do
		HK.box(m, "SideFlightBase", side[1], F0, ST.landZ, side[2], mid, ST.footZ, MARBLE, M.Marble)
		HK.stairs(m, "SideFlight", V((side[1] + side[2]) / 2, mid, ST.landZ), V(0, 0, 1), side[2] - side[1], UF - mid, MARBLE, M.Marble, false, true)
	end
	-- dark marble skirting where the flights meet the hall floor (front faces of the two side blocks)
	for _, side in ipairs({ { hx0, ST.cx0 }, { ST.cx1, hx1 } }) do
		HK.box(m, "StairPlinth", side[1], F0, ST.footZ, side[2], F0 + 1.0, ST.footZ + 0.12, Color3.fromRGB(70, 66, 62), M.Marble, { nc = true })
	end
	-- rails: along the inner edge of each side flight, then round the gallery (glass + gold), down the other flight
	local yL, yU = mid, UF
	PB.stairRail(m, V(ST.cx0 - 0.25, yL, ST.landZ + 0.2), V(ST.cx0 - 0.25, yU, ST.footZ), { name = "StairRailW" })
	PB.stairRail(m, V(ST.cx1 + 0.25, yL, ST.landZ + 0.2), V(ST.cx1 + 0.25, yU, ST.footZ), { name = "StairRailE" })
	local gz = -329.5
	PB.galleryRail(m, V(ST.cx0 - 0.25, UF, ST.footZ - 0.1), V(ST.cx0 - 0.25, UF, gz + 0.25))
	PB.galleryRail(m, V(ST.cx0 - 0.25, UF, gz + 0.25), V(ST.cx1 + 0.25, UF, gz + 0.25))
	PB.galleryRail(m, V(ST.cx1 + 0.25, UF, gz + 0.25), V(ST.cx1 + 0.25, UF, ST.footZ - 0.1))
	-- wall handrails on the outer side of the side flights
	for _, x in ipairs({ hx0 + 0.35, hx1 - 0.35 }) do
		local a0, a1 = V(x, yL + 3.3, ST.landZ), V(x, yU + 3.3, ST.footZ)
		local L = (a1 - a0).Magnitude
		P(m, "WallHandrail", V(0.3, 0.3, L), CFrame.lookAt(a0, a1) * CFrame.new(0, 0, -L / 2), GOLD, M.Metal)
		for t = 0.1, 0.95, 0.28 do
			local p = a0:Lerp(a1, t)
			P(m, "HandrailBracket", V(0.4, 0.15, 0.15), CFrame.new(p.X + (x < 1280 and -0.2 or 0.2), p.Y - 0.12, p.Z), GOLD, M.Metal, { nc = true })
		end
	end
	return m
end

-- CSG helper: outer part minus the others -> one anchored union (falls back to the plain outer part)
local function carve(parent, name, outer, cuts, color, mat, o)
	o = o or {}
	local ok, res = pcall(function()
		return game:GetService("GeometryService"):SubtractAsync(outer, cuts, { CollisionFidelity = o.fidelity or Enum.CollisionFidelity.PreciseConvexDecomposition, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false })
	end)
	for _, c in ipairs(cuts) do c:Destroy() end
	if ok and res and res[1] then
		local u = res[1]
		u.Name = name; u.UsePartColor = true; u.Color = color; u.Material = mat; u.Anchored = true
		if o.nc then u.CanCollide = false; u.CanTouch = false end
		u.Parent = parent
		outer:Destroy()
		return u
	end
	warn("PB carve failed (" .. name .. "): " .. tostring(res))
	outer.Name = name; outer.Color = color; outer.Material = mat; outer.Parent = parent
	return outer
end
local function rawPart(shape, size, cf)
	local p = Instance.new("Part"); p.Shape = shape; p.Size = size; p.CFrame = cf; p.Anchored = true
	return p
end
local function vCyl(r, h, cy, x, z) -- vertical cylinder, centre height cy
	return rawPart(Enum.PartType.Cylinder, V(h, r * 2, r * 2), CFrame.new(x, cy, z) * CFrame.Angles(0, 0, math.rad(90)))
end
PB.carve = carve

function PB.palaceDome(f)
	local m = HK.model(f, "Dome")
	local D = PB.DOME
	local RT = PB.PAL.RT
	local x, z = D.x, D.z
	local base = RT + 1 -- top of the roof slab
	local rIn = D.r -- 11 (same as the hole in the roof)
	local DH = 9 -- drum height
	local LEADC = Color3.fromRGB(112, 150, 132) -- green copper (matte: shiny metal mirrored the sky and looked blue)
	-- drum: stone ring with 8 tall windows (glazed), a base ring and a cornice
	local nW = 8
	local cuts = { vCyl(rIn, DH + 1, base + DH / 2, x, z) }
	for i = 0, nW - 1 do
		local ang = (i + 0.5) * 2 * math.pi / nW
		table.insert(cuts, rawPart(Enum.PartType.Block, V(3.2, 5.2, 4), CFrame.new(x, base + 4.4, z) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -(rIn + 0.6))))
	end
	carve(m, "Drum", vCyl(rIn + 1.2, DH, base + DH / 2, x, z), cuts, STONE, M.Limestone)
	carve(m, "DrumBase", vCyl(rIn + 1.8, 1.0, base + 0.5, x, z), { vCyl(rIn, 2, base + 0.5, x, z) }, STONE2, M.Limestone)
	carve(m, "DrumCornice", vCyl(rIn + 1.9, 0.8, base + DH - 0.4, x, z), { vCyl(rIn, 2, base + DH - 0.4, x, z) }, HL.tint(STONE, 0.12), M.Limestone)
	for i = 0, nW - 1 do
		local ang = (i + 0.5) * 2 * math.pi / nW
		local cf = CFrame.new(x, base + 4.4, z) * CFrame.Angles(0, ang, 0)
		P(m, "DrumGlass", V(3.2, 5.2, 0.12), cf * CFrame.new(0, 0, -(rIn + 0.6)), HK.C.Glass, M.Glass, { t = 0.5, refl = 0.08 })
		P(m, "DrumWinBar", V(0.16, 5.2, 0.16), cf * CFrame.new(0, 0, -(rIn + 0.55)), IRON, M.Metal, { nc = true })
		P(m, "DrumWinHood", V(4.2, 0.4, 0.9), cf * CFrame.new(0, 3.0, -(rIn + 1.45)), HL.tint(STONE, 0.1), M.Limestone, { nc = true })
		P(m, "DrumWinSill", V(3.8, 0.3, 0.7), cf * CFrame.new(0, -2.75, -(rIn + 1.4)), STONE, M.Limestone, { nc = true })
		-- a pilaster between this window and the next
		local cf2 = CFrame.new(x, base + DH / 2, z) * CFrame.Angles(0, ang + math.pi / nW, 0)
		P(m, "DrumPilaster", V(1.1, DH - 1.6, 0.45), cf2 * CFrame.new(0, 0, -(rIn + 1.35)), STUCCO, M.Limestone, { nc = true })
	end
	-- the dome: lead-grey outer shell, white inner shell (seen from the hall), both half balls
	local c = V(x, base + DH, z)
	local function halfShell(name, rO, rI, color, mat, o)
		local outer = rawPart(Enum.PartType.Ball, V(rO * 2, rO * 2, rO * 2), CFrame.new(c))
		local inner = rawPart(Enum.PartType.Ball, V(rI * 2, rI * 2, rI * 2), CFrame.new(c))
		local below = rawPart(Enum.PartType.Block, V(rO * 2 + 2, rO + 1, rO * 2 + 2), CFrame.new(c - V(0, (rO + 1) / 2, 0)))
		return carve(m, name, outer, { inner, below }, color, mat, o)
	end
	halfShell("DomeOuter", rIn + 1.85, rIn + 1.25, LEADC, M.SmoothPlastic)
	halfShell("DomeInner", rIn + 0.6, rIn, Color3.fromRGB(246, 242, 232), M.Plaster, { nc = true })
	-- gilded rings inside (at the foot of the dome and round the drum's base)
	carve(m, "DomeGoldRing", vCyl(rIn + 0.05, 0.5, base + DH + 0.25, x, z), { vCyl(rIn - 0.35, 2, base + DH + 0.25, x, z) }, GOLD, M.Metal, { nc = true })
	carve(m, "DrumGoldRing", vCyl(rIn + 0.05, 0.4, base + 0.6, x, z), { vCyl(rIn - 0.3, 2, base + 0.6, x, z) }, GOLD, M.Metal, { nc = true })
	-- 16 gold ribs over the outer shell, from the foot to the lantern
	local R = rIn + 1.92
	local nR, nS = 16, 9
	local phiTop = math.rad(78)
	for i = 0, nR - 1 do
		local ang = i * 2 * math.pi / nR
		local dirH = V(math.sin(ang), 0, math.cos(ang))
		for k = 0, nS - 1 do
			local p0 = phiTop * k / nS
			local p1 = phiTop * (k + 1) / nS
			local A = c + dirH * (R * math.cos(p0)) + V(0, R * math.sin(p0), 0)
			local B = c + dirH * (R * math.cos(p1)) + V(0, R * math.sin(p1), 0)
			local mid = (A + B) / 2
			local nrm = (mid - c).Unit
			P(m, "DomeRib", V(0.45, 0.3, (B - A).Magnitude + 0.15), CFrame.lookAt(mid, B, nrm), GOLD, M.Metal, { nc = true })
		end
	end
	-- lantern on top: base ring, 8 little columns, cap, a small dome, gold ball and spire
	local rL = 2.6
	local yT = c.Y + math.sqrt((rIn + 1.85) ^ 2 - rL ^ 2) - 0.4
	HL.vcyl(m, "LanternBase", 1.2, rL * 2 + 0.4, CFrame.new(x, yT, z), STONE, M.Limestone)
	for i = 0, 7 do
		local ang = i * math.pi / 4
		HL.vcyl(m, "LanternColumn", 3.2, 0.45, CFrame.new(x + math.sin(ang) * (rL - 0.4), yT + 1.2, z + math.cos(ang) * (rL - 0.4)), STUCCO, M.Limestone)
	end
	HL.vcyl(m, "LanternGlassCore", 3.2, rL * 2 - 1.4, CFrame.new(x, yT + 1.2, z), HK.C.Glass, M.Glass, { t = 0.5 })
	HL.vcyl(m, "LanternCap", 0.6, rL * 2 + 0.6, CFrame.new(x, yT + 4.4, z), HL.tint(STONE, 0.12), M.Limestone)
	local cupC = V(x, yT + 5.0, z)
	carve(m, "LanternDome", rawPart(Enum.PartType.Ball, V(rL * 2, rL * 2, rL * 2), CFrame.new(cupC)), { rawPart(Enum.PartType.Block, V(rL * 2 + 2, rL + 1, rL * 2 + 2), CFrame.new(cupC - V(0, (rL + 1) / 2, 0))) }, LEADC, M.SmoothPlastic, { fidelity = Enum.CollisionFidelity.Box })
	HL.vcyl(m, "Finial", 1.4, 0.4, CFrame.new(x, cupC.Y + rL - 0.2, z), GOLD, M.Metal, { nc = true })
	HL.ball(m, "FinialBall", 1.0, CFrame.new(x, cupC.Y + rL + 1.6, z), GOLD, M.Metal, { nc = true })
	HL.vcyl(m, "FinialSpire", 1.6, 0.18, CFrame.new(x, cupC.Y + rL + 2.0, z), GOLD, M.Metal, { nc = true })
	return m
end

-- outside dressing: base course, rustication, string course, cornices, quoins, pilasters, roof balustrades + urns,
-- steps at the lobby's bay door, lanterns at the side doors
function PB.palaceDress(f)
	local m = HK.model(f, "Dressing")
	local PAL, MB, WW, EW = PB.PAL, PB.MB, PB.WW, PB.EW
	local F0, UF, RT, WR = PAL.F0, PAL.UF, PAL.RT, PAL.WR
	local G0 = F0 - 0.3
	local CORN = HL.tint(STONE, 0.12)
	-- outer faces
	local mb = { x0 = MB.x0 - 0.5, x1 = MB.x1 + 0.5, z0 = MB.zb - 0.5, z1 = MB.zf + 0.5 }
	local ww = { x0 = WW.x0 - 0.5, x1 = WW.x1 + 0.5, z0 = WW.zb - 0.5, z1 = WW.zf + 0.5 }
	local ew = { x0 = EW.x0 - 0.5, x1 = EW.x1 + 0.5, z0 = EW.zb - 0.5, z1 = EW.zf + 0.5 }
	-- base course (plinth band) round everything that stands on the podium
	ringR(m, "BaseCourse", ww.x0, ww.x1, ww.z0, ww.z1, 0.25, G0, F0 + 1.2, STONE2, M.Limestone, "fbw")
	HK.box(m, "BaseCourse", ww.x1, G0, mb.z1, ww.x1 + 0.25, F0 + 1.2, ww.z1, STONE2, M.Limestone)
	ringR(m, "BaseCourse", ew.x0, ew.x1, ew.z0, ew.z1, 0.25, G0, F0 + 1.2, STONE2, M.Limestone, "fbe")
	HK.box(m, "BaseCourse", ew.x0 - 0.25, G0, mb.z1, ew.x0, F0 + 1.2, ew.z1, STONE2, M.Limestone)
	HK.box(m, "BaseCourse", mb.x0 + 1, G0, mb.z1, 1262, F0 + 1.2, mb.z1 + 0.25, STONE2, M.Limestone)
	HK.box(m, "BaseCourse", 1298, G0, mb.z1, mb.x1 - 1, F0 + 1.2, mb.z1 + 0.25, STONE2, M.Limestone)
	HK.box(m, "BaseCourse", ww.x1, G0, mb.z0 - 0.25, ew.x0, F0 + 1.2, mb.z0, STONE2, M.Limestone)
	-- rustication on the main block's stone ground storey (front + back)
	local function holes(ops) local t = {} for _, o in ipairs(ops) do table.insert(t, { o[1], o[2], G0 + o[3], G0 + o[4] }) end return t end
	PB.rust(m, mb.x0 + 0.5, mb.z1 + 0.01, mb.x1 - 0.5, mb.z1 + 0.01, V(0, 0, 1), F0 + 2.7, UF - 1.6, holes(PB._ops.frontG))
	PB.rust(m, mb.x0 + 0.5, mb.z0 - 0.01, mb.x1 - 0.5, mb.z0 - 0.01, V(0, 0, -1), F0 + 2.7, UF - 1.6, holes(PB._ops.backG))
	-- string course at the upper floor, main block front + back
	HK.box(m, "StringCourse", mb.x0, UF - 1.2, mb.z1, 1263.6, UF - 0.2, mb.z1 + 0.5, CORN, M.Limestone)
	HK.box(m, "StringCourse", 1296.4, UF - 1.2, mb.z1, mb.x1, UF - 0.2, mb.z1 + 0.5, CORN, M.Limestone)
	HK.box(m, "StringCourse", mb.x0, UF - 1.2, mb.z0 - 0.5, mb.x1, UF - 0.2, mb.z0, CORN, M.Limestone)
	-- cornices: main block at the roof, wings at their roofs (frieze band under each)
	ringR(m, "Frieze", mb.x0, mb.x1, mb.z0, mb.z1, 0.35, RT - 0.8, RT + 0.1, STONE, M.Limestone)
	ringR(m, "Cornice", mb.x0, mb.x1, mb.z0, mb.z1, 1.0, RT + 0.1, RT + 1.0, CORN, M.Limestone)
	for _, w in ipairs({ { ww, "fbw", ww.x1, "e" }, { ew, "fbe", ew.x0, "w" } }) do
		local r = w[1]
		ringR(m, "Frieze", r.x0, r.x1, r.z0, r.z1, 0.35, WR - 0.8, WR + 0.1, STONE, M.Limestone, w[2])
		ringR(m, "Cornice", r.x0, r.x1, r.z0, r.z1, 1.0, WR + 0.1, WR + 1.0, CORN, M.Limestone, w[2])
		-- the bay-facing side (front part only, the rest is against the main block)
		if w[4] == "e" then
			HK.box(m, "Frieze", r.x1, WR - 0.8, mb.z1, r.x1 + 0.35, WR + 0.1, r.z1, STONE, M.Limestone)
			HK.box(m, "Cornice", r.x1, WR + 0.1, mb.z1, r.x1 + 1.0, WR + 1.0, r.z1 + 1.0, CORN, M.Limestone)
		else
			HK.box(m, "Frieze", r.x0 - 0.35, WR - 0.8, mb.z1, r.x0, WR + 0.1, r.z1, STONE, M.Limestone)
			HK.box(m, "Cornice", r.x0 - 1.0, WR + 0.1, mb.z1, r.x0, WR + 1.0, r.z1 + 1.0, CORN, M.Limestone)
		end
	end
	-- quoins: wing corners full height, main block corners above the wing roofs
	local qs = {
		{ V(ww.x0, 0, ww.z1), V(-1, 0, 0), V(0, 0, 1), F0 + 1.3, WR - 0.9 }, { V(ww.x0, 0, ww.z0), V(-1, 0, 0), V(0, 0, -1), F0 + 1.3, WR - 0.9 },
		{ V(ww.x1, 0, ww.z1), V(1, 0, 0), V(0, 0, 1), F0 + 1.3, WR - 0.9 },
		{ V(ew.x1, 0, ew.z1), V(1, 0, 0), V(0, 0, 1), F0 + 1.3, WR - 0.9 }, { V(ew.x1, 0, ew.z0), V(1, 0, 0), V(0, 0, -1), F0 + 1.3, WR - 0.9 },
		{ V(ew.x0, 0, ew.z1), V(-1, 0, 0), V(0, 0, 1), F0 + 1.3, WR - 0.9 },
		{ V(mb.x0, 0, mb.z1), V(-1, 0, 0), V(0, 0, 1), WR + 1.2, RT - 0.9 }, { V(mb.x1, 0, mb.z1), V(1, 0, 0), V(0, 0, 1), WR + 1.2, RT - 0.9 },
		{ V(mb.x0, 0, mb.z0), V(-1, 0, 0), V(0, 0, -1), WR + 1.2, RT - 0.9 }, { V(mb.x1, 0, mb.z0), V(1, 0, 0), V(0, 0, -1), WR + 1.2, RT - 0.9 },
	}
	for _, q in ipairs(qs) do PB.quoins(m, V(q[1].X, q[4], q[1].Z), q[2], q[3], 1, q[4], q[5]) end
	-- pilasters (flat columns) between the tall wing windows and between the main block's upper windows
	local function pilaster(p, out, y0, y1, w)
		w = w or 1.8
		local cf = CFrame.lookAt(p, p + out)
		P(m, "Pilaster", V(w, y1 - y0, 0.3), cf * CFrame.new(0, (y0 + y1) / 2 - p.Y, -0.15), STUCCO, M.Limestone)
		P(m, "PilasterCap", V(w + 0.6, 0.7, 0.6), cf * CFrame.new(0, y1 + 0.35 - p.Y, -0.3), STONE, M.Limestone)
		P(m, "PilasterBase", V(w + 0.5, 0.6, 0.55), cf * CFrame.new(0, y0 + 0.3 - p.Y, -0.27), STONE, M.Limestone)
	end
	for _, zz in ipairs({ -321, -333, -345, -357 }) do pilaster(V(ww.x0, 0, zz), V(-1, 0, 0), F0 + 1.2, WR - 1.5) end
	for _, zz in ipairs({ -317, -340.5, -351.5, -363 }) do pilaster(V(ew.x1, 0, zz), V(1, 0, 0), F0 + 1.2, WR - 1.5) end
	pilaster(V(1237, 0, ww.z1), V(0, 0, 1), F0 + 1.2, WR - 1.5)
	pilaster(V(1323, 0, ew.z1), V(0, 0, 1), F0 + 1.2, WR - 1.5)
	for _, xx in ipairs({ 1255.75, 1304.25 }) do pilaster(V(xx, 0, mb.z1), V(0, 0, 1), UF + 0.2, RT - 1.5, 1.2) end
	-- roof balustrades on the wall lines, urns on the corners
	local function bal(a, b) PB.balustrade(m, a, b, { name = "RoofBalustrade" }) end
	local yM, yW = RT + 1, WR + 1
	bal(V(MB.x0, yM, MB.zf), V(1261.4, yM, MB.zf)); bal(V(1298.6, yM, MB.zf), V(MB.x1, yM, MB.zf))
	bal(V(MB.x0, yM, MB.zb), V(MB.x1, yM, MB.zb))
	bal(V(MB.x0, yM, MB.zf), V(MB.x0, yM, MB.zb)); bal(V(MB.x1, yM, MB.zf), V(MB.x1, yM, MB.zb))
	bal(V(WW.x0, yW, WW.zf), V(WW.x1, yW, WW.zf)); bal(V(WW.x0, yW, WW.zf), V(WW.x0, yW, WW.zb)); bal(V(WW.x0, yW, WW.zb), V(WW.x1 - 0.6, yW, WW.zb))
	bal(V(WW.x1, yW, WW.zf), V(WW.x1, yW, MB.zf + 0.6))
	bal(V(EW.x0, yW, EW.zf), V(EW.x1, yW, EW.zf)); bal(V(EW.x1, yW, EW.zf), V(EW.x1, yW, EW.zb)); bal(V(EW.x0 + 0.6, yW, EW.zb), V(EW.x1, yW, EW.zb))
	bal(V(EW.x0, yW, EW.zf), V(EW.x0, yW, MB.zf + 0.6))
	for _, p in ipairs({ V(MB.x0, yM, MB.zf), V(MB.x1, yM, MB.zf), V(MB.x0, yM, MB.zb), V(MB.x1, yM, MB.zb),
		V(WW.x0, yW, WW.zf), V(WW.x1, yW, WW.zf), V(WW.x0, yW, WW.zb), V(EW.x0, yW, EW.zf), V(EW.x1, yW, EW.zf), V(EW.x1, yW, EW.zb) }) do
		HL.urn(m, CFrame.new(p.X, p.Y + 4.2, p.Z))
	end
	-- the master bedroom's balcony (its two glass doors open onto it), on stone consoles
	local bz0, bz1 = mb.z0, mb.z0 - 4.6
	HK.box(m, "MasterBalcony", 1249.5, UF - 1, bz1, 1264.5, UF, bz0, MARBLE, M.Marble)
	HK.box(m, "MasterBalconyLip", 1249.3, UF - 1.3, bz1 - 0.2, 1264.7, UF - 0.9, bz0, CORN, M.Limestone)
	for i = 0, 3 do
		local x = 1250.3 + i * (1264.5 - 1250.3 - 0.8) / 3 + 0.4
		P(m, "BalconyConsole", V(0.8, 1.8, 4.0), CFrame.new(x, UF - 2.2, bz0 - 2.0), STONE, M.Limestone)
	end
	PB.balustrade(m, V(1249.9, UF, bz1 + 0.6), V(1264.1, UF, bz1 + 0.6), { name = "MasterBalconyBalustrade" })
	PB.balustrade(m, V(1249.9, UF, bz0 - 0.1), V(1249.9, UF, bz1 + 0.6), { name = "MasterBalconyBalustrade", noEndPeds = true })
	PB.balustrade(m, V(1264.1, UF, bz0 - 0.1), V(1264.1, UF, bz1 + 0.6), { name = "MasterBalconyBalustrade", noEndPeds = true })
	-- steps from the bay up to the lobby's side door (x 1312), stone cheeks with gold rails
	local PT = PB.PT
	local face = EW.x0 - 0.5
	for i = 1, 4 do HK.box(m, "LobbyStep", face - 0.75 * (5 - i), PT, -315.6, face, PT + 0.5 * i, -309.4, MARBLE, M.Marble) end
	for _, zz in ipairs({ -309.0, -316.0 }) do
		HK.box(m, "LobbyStepCheek", face - 3.2, PT, zz - 0.4, face, F0 + 0.6, zz + 0.4, STONE, M.Limestone)
		PB.stairRail(m, V(face - 3.0, PT + 0.6, zz), V(face - 0.2, F0 + 0.6, zz), { name = "LobbyStepRail", h = 2.8 })
	end
	-- lanterns beside the side doors and the terrace doors
	for _, zz in ipairs({ -308.7, -316.4 }) do PB.wallLantern(m, V(face, F0 + 7.5, zz), V(-1, 0, 0)) end
	for _, zz in ipairs({ -308.7, -316.4 }) do PB.wallLantern(m, V(ew.x1, F0 + 7.5, zz), V(1, 0, 0)) end
	for _, xx in ipairs({ 1237, 1257, 1303, 1326 }) do PB.wallLantern(m, V(xx, F0 + 8.5, mb.z0), V(0, 0, -1)) end
	return m
end

-- covered colonnade from the coach house's north door to the pool lobby's east door: a gentle ramp (the palace
-- floor is 2 higher), Tuscan columns on low balustrades both sides, a flat roof with a cornice
function PB.palaceColonnade(f)
	local m = HK.model(f, "Colonnade")
	local F0, PT = PB.PAL.F0, PB.PT
	local zA, zB = -317.6, -308.9 -- outer edges (north / south): 6.5 clear between the rails, the lobby door fits between them
	local xA = PB.EW.x1 + 0.5 -- the wing's outer face
	local xR0, xR1 = xA + 2, 1370 -- ramp from the lobby landing down to the coach house level
	local xE = 1379.5
	local yC = PT + 0.05
	local function floorY(x) if x <= xR0 then return F0 elseif x >= xR1 then return yC end return F0 + (yC - F0) * (x - xR0) / (xR1 - xR0) end
	-- floor: landing, ramp, level end (solid down into the ground)
	HK.box(m, "ColonnadeFloor", xA, PT - 2, zA, xR0, F0, zB, PAVE, M.Pavement)
	local a, b = V(xR0, F0, (zA + zB) / 2), V(xR1, yC, (zA + zB) / 2)
	local L = (b - a).Magnitude
	P(m, "ColonnadeRamp", V(zB - zA, 3, L), CFrame.lookAt(a, b) * CFrame.new(0, -1.5, -L / 2), PAVE, M.Pavement)
	HK.box(m, "ColonnadeFloor", xR1, PT - 2, zA, xE, yC, zB, PAVE, M.Pavement)
	-- the coach house door is at x 1371.5..1376.5 on the south side: no column / balustrade there
	local doorX0, doorX1 = 1370.2, 1377.8
	local roofB = PT + 10.0 -- underside of the roof (its top stays under the coach house's string course)
	local winX0, winX1 = 1358.6, 1365.4 -- the coach house's north window: no column in front of it
	-- (first columns 4.5 out from the wall: the lobby door needs 3 studs clear in front of it; one more at the end)
	local xs = {}
	for x = xA + 4.5, xE - 3, 5.8 do table.insert(xs, x) end
	table.insert(xs, xE - 0.8)
	table.insert(xs, 1, xA - 0.7) -- (a virtual post at the wall: the first balustrade runs from the wall)
	for _, zc in ipairs({ zA + 0.6, zB - 0.9 }) do -- (south line clear of the coach house's window sills)
		for _, x in ipairs(xs) do
			if x > xA and not (zc > -313 and ((x > doorX0 - 0.8 and x < doorX1 + 0.8) or (x > winX0 and x < winX1))) then
				PB.column(m, V(x, floorY(x), zc), 1.2, roofB, { name = "ColonnadeColumn", flutes = 8 })
			end
		end
		-- low balustrade between the columns (stone rail on a plinth), following the floor
		for i = 1, #xs - 1 do
			local x0, x1 = xs[i] + 0.9, xs[i + 1] - 0.9
			if not (zc > -313 and x1 > doorX0 and x0 < doorX1) then
				local p0, p1 = V(x0, floorY(x0), zc), V(x1, floorY(x1), zc)
				local LL = (p1 - p0).Magnitude
				local cf = CFrame.lookAt(p0, p1)
				P(m, "ColBalPlinth", V(0.9, 0.5, LL), cf * CFrame.new(0, 0.25, -LL / 2), STONE, M.Limestone)
				P(m, "ColBalRail", V(1.0, 0.4, LL), cf * CFrame.new(0, 3.3, -LL / 2), STONE, M.Limestone)
				local k = math.max(1, math.floor(LL / 1.0))
				for j = 0, k do
					local p = p0:Lerp(p1, (j + 0.5) / (k + 1))
					HL.vcyl(m, "ColBaluster", 2.6, 0.34, CFrame.new(p.X, p.Y + 0.5, p.Z), STONE, M.Limestone)
				end
			end
		end
	end
	-- roof: entablature + slab + cornice
	HK.box(m, "ColonnadeBeam", xA, roofB, zA, xE, roofB + 1.0, zB, STONE, M.Limestone)
	HK.box(m, "ColonnadeRoof", xA, roofB + 1.0, zA - 0.5, xE + 0.5, roofB + 1.6, zB + 0.2, HL.tint(STONE, 0.12), M.Limestone)
	HK.box(m, "ColonnadeCeiling", xA, roofB - 0.11, zA + 1.5, xE - 0.6, roofB - 0.06, zB - 1.9, STUCCO, M.Plaster, { nc = true })
	-- hanging lanterns between the columns (a chain + a lantern)
	for x = xA + 7.4, xE - 3, 5.8 do
		local zc = (zA + zB) / 2
		P(m, "LanternChain", V(0.12, 1.6, 0.12), CFrame.new(x, roofB - 0.9, zc), IRON, M.Metal, { nc = true })
		P(m, "LanternTop", V(1.0, 0.2, 1.0), CFrame.new(x, roofB - 1.8, zc), IRON, M.Metal, { nc = true })
		P(m, "LanternGlass", V(0.7, 1.2, 0.7), CFrame.new(x, roofB - 2.5, zc), Color3.fromRGB(255, 226, 170), M.Neon, { nc = true, noShadow = true })
		P(m, "LanternBottom", V(0.9, 0.18, 0.9), CFrame.new(x, roofB - 3.2, zc), IRON, M.Metal, { nc = true })
		HL.ball(m, "LanternFinial", 0.25, CFrame.new(x, roofB - 3.4, zc), GOLD, M.Metal, { nc = true })
	end
	return m
end

-- the back terrace (palace floor level, 7 deep along the whole back), balustrade with a gap for wide steps down to
-- the garden level; the gardens themselves come in stage 4
function PB.palaceTerrace(f)
	local m = HK.model(f, "BackTerrace")
	local F0, PT = PB.PAL.F0, PB.PT
	local x0, x1 = PB.WW.x0 - 1, PB.EW.x1 + 1
	local zE = -377
	local sx0, sx1 = 1270, 1290
	PB.balustrade(m, V(x0 + 0.6, F0, zE + 0.6), V(sx0 - 1.0, F0, zE + 0.6), { name = "TerraceBalustrade" })
	PB.balustrade(m, V(sx1 + 1.0, F0, zE + 0.6), V(x1 - 0.6, F0, zE + 0.6), { name = "TerraceBalustrade" })
	PB.balustrade(m, V(x0 + 0.6, F0, PB.MB.zb - 1.0), V(x0 + 0.6, F0, zE + 0.6), { name = "TerraceBalustrade", noEndPeds = true })
	PB.balustrade(m, V(x1 - 0.6, F0, PB.MB.zb - 1.0), V(x1 - 0.6, F0, zE + 0.6), { name = "TerraceBalustrade", noEndPeds = true })
	for i = 1, 4 do HK.box(m, "TerraceStep", sx0, PT - 1, zE - 0.75 * (5 - i), sx1, PT + 0.5 * i, zE, MARBLE, M.Marble) end
	for _, x in ipairs({ sx0 - 0.9, sx1 + 0.9 }) do
		HK.box(m, "TerraceStepCheek", x - 0.9, PT - 1, zE - 3.2, x + 0.9, F0 + 0.8, zE + 1.2, STONE, M.Limestone)
		P(m, "StepCheekCap", V(2.2, 0.3, 2.2), CFrame.new(x, F0 + 0.95, zE - 0.4), HL.tint(STONE, 0.15), M.Limestone)
		HL.urn(m, CFrame.new(x, F0 + 1.1, zE - 0.4))
	end
	-- the podium edge under the balustrade gets a cornice-like lip
	HK.box(m, "TerraceLip", x0, F0 - 0.5, zE - 0.3, sx0 - 1.8, F0 - 0.1, zE, HL.tint(STONE, 0.1), M.Limestone)
	HK.box(m, "TerraceLip", sx1 + 1.8, F0 - 0.5, zE - 0.3, x1, F0 - 0.1, zE, HL.tint(STONE, 0.1), M.Limestone)
	return m
end

-- the palace, in stages: shell (round 39) ...
function PB.palace(house)
	local f = PB.palaceShell(house)
	for _, step in ipairs({ "palacePortico", "palaceStair", "palaceDome", "palaceDress", "palaceColonnade", "palaceTerrace", "palacePool", "palaceRooms" }) do
		if PB[step] then PB[step](f) end
	end
	return f
end

---------------------------------------------------------------------------------------------- stage 3: the rooms
-- (round 40) furniture and lights in every room. Each room has its own light group and a switch by its main door.
-- Positions are worked out from the wall faces (centre line +- 0.5) and the door swings; PBCheckAll / PBDoorSweep
-- check them.
local RC = {
	GREEN = Color3.fromRGB(52, 82, 66), WINE = Color3.fromRGB(112, 38, 46), CREAM = Color3.fromRGB(236, 226, 206),
	NAVY = Color3.fromRGB(40, 54, 88), SAND = Color3.fromRGB(212, 192, 160), BLUSH = Color3.fromRGB(214, 176, 168),
	TEAL = Color3.fromRGB(46, 104, 108), IVORY = Color3.fromRGB(246, 240, 228), WALNUT = Color3.fromRGB(92, 62, 42),
}
PB.RC = RC
local DIRS = { ["+x"] = V(1, 0, 0), ["-x"] = V(-1, 0, 0), ["+z"] = V(0, 0, 1), ["-z"] = V(0, 0, -1) }
-- floor point (x, y, z) facing a direction ("+x", "-x", "+z", "-z")
local function at(x, y, z, d) local p = V(x, y, z); return CFrame.lookAt(p, p + DIRS[d]) end
PB.at = at
-- gold-framed mirror on a wall: cf = centre of the glass, facing out of the wall
function PB.mirror(parent, cf, w, h)
	local m = HK.model(parent, "Mirror")
	P(m, "MirrorFrame", V(w + 0.6, h + 0.6, 0.2), cf, GOLD, M.Metal)
	P(m, "MirrorGlass", V(w, h, 0.06), cf * CFrame.new(0, 0, -0.12), Color3.fromRGB(205, 220, 228), M.Glass, { refl = 0.55, nc = true })
	return m
end
-- a big extra light in a chandelier (big rooms): toggled with the chandelier's group
local function bigLight(ch, range, bright)
	local b = ch:FindFirstChild("Body")
	local L = Instance.new("PointLight"); L.Range = range; L.Brightness = bright or 0.8; L.Color = Color3.fromRGB(255, 222, 176); L.Shadows = false; L.Parent = b
	return L
end
local function switch(parent, group, x, y, z, d, label) return HK.switch(parent, group, at(x, y, z, d), label) end
local function tag(m, group) m:SetAttribute("Group", group); CS:AddTag(m, "HC_Light") end
local function curtain(parent, cf, w, h, color)
	local m = HL.curtain(parent, cf, w, h, color)
	local n = math.max(3, math.floor(w / 0.5))
	for _, p in ipairs(m:GetChildren()) do
		if p.Name == "Pleat" then
			local lx = cf:PointToObjectSpace(p.Position).X
			local i = math.floor((lx + w / 2) / (w / n)) + 1
			if i % 2 == 0 then p.Size = p.Size - V(0, 0.05, 0); p.CFrame = p.CFrame * CFrame.new(0, -0.025, 0) end
		end
	end
	return m
end

-- ground floor of the main block: hall, library, drawing room, dining room, kitchen, vestibule, powder rooms
function PB.roomsGround(f)
	local R = HK.model(f, "RoomsGround")
	local F0 = PB.PAL.F0
	local CG = PB.PAL.UF - 1.06 -- ground-floor ceiling (under the upper floor)
	------------------------------------------------ hall (switch by the front doors)
	do
		local m, g = HK.model(R, "Hall"), "PB_Hall"
		local ch = HL.chandelier(m, g, 1280, 102.4, -346, 5, 28) -- from the dome's crown, hangs in the stair well
		bigLight(ch, 60, 1.1)
		-- marble star in the floor between the front doors and the stair
		local c = V(1280, F0, -337.5)
		local flat = CFrame.Angles(0, 0, math.rad(90))
		P(m, "FloorInlay", V(0.03, 10, 10), CFrame.new(c + V(0, 0.015, 0)) * flat, Color3.fromRGB(62, 84, 74), M.Marble, { nc = true, shape = Enum.PartType.Cylinder })
		P(m, "FloorInlay", V(0.03, 9, 9), CFrame.new(c + V(0, 0.045, 0)) * flat, Color3.fromRGB(240, 238, 232), M.Marble, { nc = true, shape = Enum.PartType.Cylinder })
		for i = 0, 7 do
			local a = i * math.pi / 4
			local dir = V(math.cos(a), 0, math.sin(a))
			local len = (i % 2 == 0) and 3.4 or 2.4
			local mid = c + dir * (1.05 + len / 2) + V(0, 0.075, 0)
			P(m, "FloorInlay", V(i % 2 == 0 and 0.7 or 0.45, 0.03, len), CFrame.lookAt(mid, mid + dir), i % 2 == 0 and GOLD or Color3.fromRGB(62, 84, 74), M.Marble, { nc = true })
		end
		P(m, "FloorInlay", V(0.04, 2.2, 2.2), CFrame.new(c + V(0, 0.08, 0)) * flat, GOLD, M.Metal, { nc = true, shape = Enum.PartType.Cylinder })
		-- urns on pedestals at the foot of the stair
		for _, x in ipairs({ 1271.5, 1288.5 }) do
			HK.box(m, "UrnPedestal", x - 1.3, F0, -347.4, x + 1.3, F0 + 3, -344.8, STONE, M.Limestone)
			HK.box(m, "UrnPedestal", x - 1.5, F0 + 3, -347.6, x + 1.5, F0 + 3.3, -344.6, STONE, M.Limestone)
			HL.urn(m, at(x, F0 + 3.3, -346.1, "+z"))
		end
		-- consoles with mirrors and lamps on the side walls
		for _, s in ipairs({ { 1267.4, -338, "+x", 1266.62 }, { 1292.6, -337.5, "-x", 1293.38 } }) do
			HL.console(m, at(s[1], F0, s[2], s[3]), 4, DOORWOOD)
			PB.mirror(m, at(s[4], F0 + 7, s[2], s[3]), 3, 4.5)
			HL.tableLamp(m, at(s[1], F0 + 2.35, s[2] - 1.2, s[3]), g, 2.2)
			HL.tableLamp(m, at(s[1], F0 + 2.35, s[2] + 1.2, s[3]), g, 2.2)
		end
		HL.plant(m, at(1273.6, F0, -324, "-z"), 6.5)
		HL.plant(m, at(1286.4, F0, -324, "-z"), 6.5)
		for _, p in ipairs({ { 1270, -326 }, { 1280, -325.5 }, { 1290, -326 }, { 1270, -337 }, { 1290, -337 } }) do HK.ceilingLight(m, g, p[1], CG, p[2], 16) end
		HK.ceilingLight(m, g, 1299, CG, -328, 14) -- vestibule (same switch)
		switch(m, g, 1274.8, F0 + 4.5, -322.56, "-z", "Hall lights")
	end
	------------------------------------------------ library
	do
		local m, g = HK.model(R, "Library"), "PB_Library"
		local BW = Color3.fromRGB(78, 52, 34)
		HK.bookshelf(m, at(1249.2, F0, -325.0, "+x"), 4.6, 12, BW)
		HK.bookshelf(m, at(1249.2, F0, -337.5, "+x"), 5.6, 12, BW)
		HK.bookshelf(m, at(1255.75, F0, -323.2, "-z"), 3.0, 12, BW)
		HK.bookshelf(m, at(1263.6, F0, -323.2, "-z"), 3.6, 12, BW)
		HK.bookshelf(m, at(1254.0, F0, -339.8, "+z"), 7.8, 12, BW)
		-- rolling ladder against the long shelf
		for _, x in ipairs({ 1252.4, 1253.8 }) do
			local a, b = V(x, F0, -337.3), V(x, F0 + 11.6, -338.95)
			P(m, "LadderRail", V(0.2, (b - a).Magnitude, 0.2), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(math.rad(-90), 0, 0), BW, M.Wood, { nc = true })
		end
		for i = 1, 9 do
			local t = i / 10
			P(m, "LadderRung", V(1.4, 0.15, 0.2), CFrame.new(1253.1, F0 + 11.6 * t, -337.3 - 1.65 * t), BW, M.Wood, { nc = true })
		end
		-- writing desk facing the windows, chair, lamp, globe, books
		HK.table(m, at(1257.5, F0, -327, "-z"), 5, 2.6, 2.9, RC.WALNUT, M.Wood, GOLD)
		P(m, "DeskLeather", V(3, 0.04, 1.6), CFrame.new(1257.5, F0 + 2.92, -327.2), RC.GREEN, M.Fabric, { nc = true })
		HL.diningChair(m, at(1257.5, F0, -329.2, "+z"), RC.WALNUT, RC.GREEN)
		HL.tableLamp(m, at(1255.6, F0 + 2.9, -326.4, "+z"), g, 1.8)
		P(m, "GlobeStand", V(0.2, 0.8, 0.2), CFrame.new(1259.6, F0 + 3.3, -326.6), GOLD, M.Metal, { nc = true })
		P(m, "Globe", V(1.2, 1.2, 1.2), CFrame.new(1259.6, F0 + 4.1, -326.6), Color3.fromRGB(70, 120, 150), M.SmoothPlastic, { nc = true, shape = Enum.PartType.Ball })
		for i, c in ipairs({ RC.WINE, RC.NAVY, RC.GREEN }) do P(m, "Book", V(1.3, 0.25, 0.9), CFrame.new(1258.3, F0 + 2.9 + i * 0.25 - 0.12, -326.3) * CFrame.Angles(0, i * 0.3, 0), c, M.SmoothPlastic, { nc = true }) end
		-- reading corner: two armchairs and a low table on a rug, a floor lamp
		HL.rug(m, at(1256.2, F0, -332.6, "-z"), 11, 7, RC.CREAM, RC.WINE)
		HL.armchair(m, at(1252.8, F0, -333, "+x"), RC.WINE)
		HL.armchair(m, at(1259.6, F0, -333, "-x"), RC.WINE)
		HL.coffeeTable(m, at(1256.2, F0, -333, "-z"), 2.4, 2.2)
		HL.floorLamp(m, at(1251.4, F0, -336.4, "+x"), g)
		HL.art(m, at(1265.38, F0 + 7.5, -338, "-x"), 2.4, 3, 11)
		HL.chandelier(m, g, 1256.5, CG, -332, 3.5, 3.5)
		for _, p in ipairs({ { 1252, -327 }, { 1262, -327 }, { 1262, -337 } }) do HK.ceilingLight(m, g, p[1], CG, p[2], 16) end
		switch(m, g, 1265.44, F0 + 4.5, -335.0, "-x", "Library lights")
	end
	------------------------------------------------ drawing room
	do
		local m, g = HK.model(R, "Drawing"), "PB_Drawing"
		-- (the group sits 0.5 south of the wall's middle: the library door's west leaf needs the room behind it)
		HK.fireplace(m, at(1248.5, F0, -347.25, "+x"), 4, g)
		HL.art(m, at(1248.62, F0 + 8.2, -347.25, "+x"), 4.4, 3.2, 21)
		HL.rug(m, at(1255.4, F0, -347.25, "-z"), 7.6, 10, RC.CREAM, RC.GREEN)
		HL.coffeeTable(m, at(1253.4, F0, -347.25, "-z"), 1.8, 3.4)
		HL.sofa(m, at(1257.2, F0, -347.25, "-x"), 7, RC.GREEN, GOLD)
		HL.armchair(m, at(1253.4, F0, -343.7, "-z"), RC.WINE)
		HL.armchair(m, at(1253.4, F0, -350.8, "+z"), RC.WINE)
		HL.floorLamp(m, at(1257.2, F0, -352.2, "-x"), g)
		HL.piano(m, at(1259.5, F0, -358.5, "+x"))
		HL.armchair(m, at(1263.6, F0, -353, "-x"), RC.CREAM)
		HL.sideTable(m, at(1263.8, F0, -350.2, "-x"), g)
		HL.art(m, at(1265.38, F0 + 7, -358, "-x"), 5, 3.6, 22)
		HL.art(m, at(1248.62, F0 + 7, -363.75, "+x"), 5, 3.6, 23)
		for _, x in ipairs({ 1249.9, 1264.1 }) do curtain(m, at(x, F0, -369.15, "+z"), 1.0, 12.5, RC.GREEN) end
		local ch = HL.chandelier(m, g, 1257, CG, -355, 4, 3)
		bigLight(ch, 26, 0.6)
		for _, p in ipairs({ { 1252, -362 }, { 1262, -362 }, { 1262, -346 } }) do HK.ceilingLight(m, g, p[1], CG, p[2], 16) end
		switch(m, g, 1265.44, F0 + 4.5, -348.6, "-x", "Drawing room lights")
	end
	------------------------------------------------ dining room (table for 16)
	do
		local m, g = HK.model(R, "Dining"), "PB_Dining"
		HL.rug(m, at(1302, F0, -356.4, "-z"), 8.8, 22, RC.CREAM, RC.WINE)
		local dt = HL.diningTable(m, CFrame.new(1302, F0, -356.4) * CFrame.Angles(0, math.rad(90), 0), 16.8, 4.2, 7, RC.WALNUT, RC.CREAM)
		for _, p in ipairs(dt:GetDescendants()) do if p.Name == "PedestalCap" then p.CFrame = p.CFrame * CFrame.new(0, -0.04, 0) end end
		for _, z in ipairs({ -351, -361.8 }) do bigLight(HL.chandelier(m, g, 1302, CG, z, 3.5, 3), 24, 0.5) end
		HL.console(m, at(1310.6, F0, -361, "-x"), 6, RC.WALNUT)
		HL.console(m, at(1310.6, F0, -348.5, "-x"), 5, RC.WALNUT)
		for _, z in ipairs({ -361, -348.5 }) do
			PB.mirror(m, at(1311.38, F0 + 7.2, z, "-x"), 3.4, 4.4)
			HL.tableLamp(m, at(1310.6, F0 + 2.35, z - 1.6, "-x"), g, 2.2)
			HL.tableLamp(m, at(1310.6, F0 + 2.35, z + 1.6, "-x"), g, 2.2)
		end
		HL.art(m, at(1294.62, F0 + 7.5, -353, "+x"), 4.4, 3.2, 31)
		HL.art(m, at(1294.62, F0 + 7.5, -362, "+x"), 4.4, 3.2, 32)
		for _, x in ipairs({ 1295.9, 1310.1 }) do curtain(m, at(x, F0, -369.15, "+z"), 1.0, 12.5, RC.WINE) end
		for _, p in ipairs({ { 1297.5, -366 }, { 1306.5, -366 }, { 1297.5, -345 } }) do HK.ceilingLight(m, g, p[1], CG, p[2], 16) end
		switch(m, g, 1294.56, F0 + 4.5, -348.6, "+x", "Dining room lights")
	end
	------------------------------------------------ kitchen (run along the north wall, fridge on the west wall)
	do
		local m, g = HK.model(R, "Kitchen"), "PB_Kitchen"
		local SAGE = Color3.fromRGB(104, 128, 110)
		HL.kitchen(m, at(1306.6, F0, -335.8, "-z"), 9.6, SAGE, Color3.fromRGB(242, 240, 234), g)
		-- wall cabinets either side of a hood over the hob (the hob is a quarter of the run east of its middle)
		local hx = 1306.6 + 9.6 / 4
		for _, seg in ipairs({ { 1301.8, hx - 1.7 }, { hx + 1.7, 1311.4 } }) do
			local a, b = seg[1], seg[2]
			HK.box(m, "WallCabinet", a, F0 + 6.6, -335.9, b, F0 + 9.6, -334.5, SAGE, M.SmoothPlastic)
			HK.box(m, "WallCabinetCornice", a - 0.05, F0 + 9.6, -336.05, b + 0.05, F0 + 9.85, -334.5, Color3.fromRGB(242, 240, 234), M.Marble)
			local n = math.max(1, math.floor((b - a) / 1.8))
			for i = 1, n do
				local x = a + (i - 0.5) * (b - a) / n
				P(m, "CabinetHandle", V(0.1, 0.8, 0.1), CFrame.new(x + ((b - a) / n) / 2 - 0.3, F0 + 7.2, -335.97), GOLD, M.Metal, { nc = true })
				if i < n then P(m, "CabinetGap", V(0.05, 2.8, 0.05), CFrame.new(a + i * (b - a) / n, F0 + 8.1, -335.93), HL.tint(SAGE, -0.3), M.SmoothPlastic, { nc = true }) end
			end
		end
		HK.box(m, "RangeHood", hx - 1.7, F0 + 6.4, -336.4, hx + 1.7, F0 + 7.3, -334.5, Color3.fromRGB(205, 210, 215), M.Metal)
		HK.box(m, "RangeHoodChimney", hx - 0.8, F0 + 7.3, -335.6, hx + 0.8, CG - 0.02, -334.5, Color3.fromRGB(205, 210, 215), M.Metal)
		P(m, "HoodLight", V(2.4, 0.06, 0.8), CFrame.new(hx, F0 + 6.37, -335.6), Color3.fromRGB(255, 240, 215), M.Neon, { nc = true })
		HK.fridge(m, at(1297.6, F0, -339.1, "+z")) -- (against the south wall: its door swings clear of the run)
		for _, x in ipairs({ 1303.5, 1306.6, 1309.7 }) do HK.pendant(m, g, x, CG, -337.6, 6.5) end
		HK.ceilingLight(m, g, 1299.5, CG, -338, 14)
		switch(m, g, 1294.56, F0 + 4.5, -336.0, "+x", "Kitchen lights")
	end
	------------------------------------------------ vestibule (lit with the hall)
	do
		local m = HK.model(R, "Vestibule")
		HL.console(m, at(1298.3, F0, -323.4, "-z"), 3, DOORWOOD)
		HL.plant(m, at(1298.3, F0 + 2.35, -323.4, "-z"), 1.6, GOLD)
		HL.art(m, at(1301.8, F0 + 6, -333.38, "+z"), 2.4, 3, 41)
	end
	------------------------------------------------ powder rooms
	for i, z in ipairs({ { -324.0, -326.45, -322.56, -327.44 }, { -332.4, -329.6, -328.56, -333.44 } }) do
		local m, g = HK.model(R, "Powder" .. i), "PB_Powder" .. i
		HL.vanity(m, at(1310.35, F0, z[1], "-x"), i == 1 and 2.0 or 1.8, g)
		HL.toilet(m, at(1309.75, F0, z[2], "-x"), g)
		HL.towelRail(m, at(1307, F0, z[4], i == 1 and "-z" or "+z"))
		HK.ceilingLight(m, g, 1307.5, CG, (z[1] + z[2]) / 2, 12)
		switch(m, g, 1305.2, F0 + 4.5, z[3], "-z", "Lights")
	end
	return R
end

-- wall-hung toilet: the cistern is in the wall (a flush plate shows), the bowl reaches 2 out. cf = floor point on the
-- wall face, facing out
function PB.wallToilet(parent, cf)
	local m = HK.model(parent, "Toilet")
	local W = Color3.fromRGB(250, 250, 250)
	P(m, "WallPlate", V(1.5, 3.2, 0.2), cf * CFrame.new(0, 1.6, -0.1), Color3.fromRGB(236, 232, 224), M.Marble)
	P(m, "FlushPlate", V(0.9, 0.55, 0.06), cf * CFrame.new(0, 2.6, -0.23), Color3.fromRGB(205, 210, 215), M.Metal, { nc = true })
	P(m, "Bowl", V(1.3, 0.9, 1.6), cf * CFrame.new(0, 1.35, -1.0), W, M.SmoothPlastic)
	P(m, "BowlFront", V(1.1, 0.9, 0.4), cf * CFrame.new(0, 1.35, -1.95), W, M.SmoothPlastic)
	P(m, "Seat", V(1.35, 0.1, 1.9), cf * CFrame.new(0, 1.85, -1.15), Color3.fromRGB(253, 253, 253), M.SmoothPlastic, { nc = true })
	P(m, "Lid", V(1.3, 1.6, 0.1), cf * CFrame.new(0, 2.7, -0.3) * CFrame.Angles(math.rad(-8), 0, 0), Color3.fromRGB(252, 252, 252), M.SmoothPlastic, { nc = true })
	return m
end

-- lockers: a bank of tall doors on a wall (cf = floor point, facing out of the wall), w wide
function PB.lockers(parent, cf, w, color)
	local m = HK.model(parent, "Lockers")
	P(m, "LockerBody", V(w, 7, 1.4), cf * CFrame.new(0, 3.5, 0), color, M.SmoothPlastic)
	local n = math.max(2, math.floor(w / 0.95))
	for i = 1, n do
		local x = -w / 2 + (i - 0.5) * w / n
		if i < n then P(m, "LockerGap", V(0.06, 6.6, 0.06), cf * CFrame.new(-w / 2 + i * w / n, 3.5, -0.71), HL.tint(color, -0.25), M.SmoothPlastic, { nc = true }) end
		P(m, "LockerHandle", V(0.12, 0.5, 0.1), cf * CFrame.new(x + w / n / 2 - 0.25, 3.6, -0.74), Color3.fromRGB(205, 210, 215), M.Metal, { nc = true })
		for k = 0, 2 do P(m, "LockerVent", V(w / n - 0.3, 0.06, 0.05), cf * CFrame.new(x, 6.2 + k * 0.18, -0.72), HL.tint(color, -0.25), M.SmoothPlastic, { nc = true }) end
	end
	return m
end

-- the wings: ballroom, lobby, changing rooms, pool hall (22 high, ceilings at the wing roof)
function PB.roomsWings(f)
	local R = HK.model(f, "RoomsWings")
	local F0, WR = PB.PAL.F0, PB.PAL.WR
	------------------------------------------------ ballroom
	do
		local m, g = HK.model(R, "Ballroom"), "PB_Ballroom"
		-- stage at the north end, two steps up in the middle, a piano, players' chairs and music stands, speakers
		HK.box(m, "Stage", 1229, F0, -316.5, 1245, F0 + 1.2, -308.5, RC.WALNUT, M.WoodPlanks)
		HK.box(m, "StageNosing", 1229, F0 + 1.0, -316.62, 1245, F0 + 1.15, -316.5, GOLD, M.Metal)
		HK.box(m, "StageStep", 1234, F0, -317.7, 1240, F0 + 0.6, -316.5, RC.WALNUT, M.WoodPlanks)
		HL.piano(m, at(1243, F0 + 1.2, -312, "+x"))
		for i, x in ipairs({ 1231.2, 1233.6 }) do
			HL.diningChair(m, at(x, F0 + 1.2, -311.4, "-z"), RC.WALNUT, RC.WINE)
			P(m, "MusicStand", V(0.12, 3.4, 0.12), CFrame.new(x, F0 + 1.2 + 1.7, -313.6), IRON, M.Metal, { nc = true })
			P(m, "MusicDesk", V(1.4, 1.0, 0.08), CFrame.new(x, F0 + 1.2 + 3.5, -313.5) * CFrame.Angles(math.rad(-20), 0, 0), IRON, M.Metal, { nc = true })
			P(m, "MusicStandFoot", V(1.0, 0.08, 1.0), CFrame.new(x, F0 + 1.24, -313.6), IRON, M.Metal, { nc = true })
		end
		P(m, "MicStand", V(0.1, 4.6, 0.1), CFrame.new(1237, F0 + 1.2 + 2.3, -315.2), IRON, M.Metal, { nc = true })
		P(m, "Mic", V(0.35, 0.35, 0.35), CFrame.new(1237, F0 + 1.2 + 4.7, -315.25), Color3.fromRGB(60, 60, 64), M.Metal, { nc = true, shape = Enum.PartType.Ball })
		P(m, "MicFoot", V(1.0, 0.08, 1.0), CFrame.new(1237, F0 + 1.24, -315.2), IRON, M.Metal, { nc = true })
		for _, x in ipairs({ 1229.8, 1244.2 }) do
			HK.box(m, "Speaker", x - 0.6, F0 + 1.2, -316.2, x + 0.6, F0 + 6.2, -315.0, Color3.fromRGB(28, 28, 30), M.SmoothPlastic)
			for _, y in ipairs({ 2.4, 4.6 }) do P(m, "SpeakerCone", V(0.06, 0.8, 0.8), CFrame.new(x, F0 + 1.2 + y, -316.23) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, 0), Color3.fromRGB(70, 70, 74), M.SmoothPlastic, { nc = true, shape = Enum.PartType.Cylinder }) end
		end
		-- parquet dance floor (a dark border, then 2-stud squares of two woods)
		HK.box(m, "DanceFloor", 1230, F0, -354, 1244, F0 + 0.04, -324, RC.WALNUT, M.WoodPlanks, { nc = true })
		for i = 0, 5 do for k = 0, 13 do
			local x0, z0 = 1231 + i * 2, -353 + k * 2
			HK.box(m, "DanceFloor", x0, F0 + 0.04, z0, x0 + 2, F0 + 0.08, z0 + 2, (i + k) % 2 == 0 and Color3.fromRGB(196, 150, 100) or Color3.fromRGB(150, 104, 66), M.WoodPlanks, { nc = true })
		end end
		for _, z in ipairs({ -325, -339, -353 }) do bigLight(HL.chandelier(m, g, 1237, WR, z, 5, 4), 42, 0.9) end
		-- mirrors, curtains and benches
		PB.mirror(m, at(1247.38, F0 + 7.5, -343, "-x"), 8, 11)
		for _, z in ipairs({ -321, -333, -345, -357 }) do
			PB.mirror(m, at(1226.62, F0 + 7, z, "+x"), 3.4, 9)
			HL.bench(m, at(1227.9, F0, z, "+x"), 3.4, RC.WINE)
		end
		for _, uc in ipairs({ -315, -327, -339, -351, -363 }) do
			for _, sd in ipairs({ -1, 1 }) do curtain(m, at(1226.85, F0, uc + sd * 3.15, "+x"), 1.1, 16.3, RC.WINE) end
		end
		for _, x in ipairs({ 1228.35, 1245.65 }) do curtain(m, at(x, F0, -308.85, "-z"), 1.1, 16.3, RC.WINE) end
		for _, x in ipairs({ 1234.65, 1239.35 }) do curtain(m, at(x, F0 + 1.2, -308.85, "-z"), 1.1, 15.1, RC.WINE) end
		for _, x in ipairs({ 1228.5, 1235.5, 1238.5, 1245.5 }) do curtain(m, at(x, F0, -369.15, "+z"), 1.1, 12.6, RC.WINE) end
		for _, z in ipairs({ -324.5, -343, -364 }) do HL.bench(m, at(1246.1, F0, z, "-x"), z == -343 and 5 or 4, RC.WINE) end
		for _, p in ipairs({ { 1228.3, -367.8 }, { 1246.2, -367.8 }, { 1228.4, -319.5 }, { 1246.2, -319.5 } }) do HL.plant(m, at(p[1], F0, p[2], "+z"), 7) end
		switch(m, g, 1247.44, F0 + 4.5, -335.0, "-x", "Ballroom lights")
	end
	------------------------------------------------ lobby
	do
		local m, g = HK.model(R, "Lobby"), "PB_Lobby"
		HL.console(m, at(1323, F0, -314.6, "+z"), 6, RC.WALNUT)
		PB.mirror(m, at(1323, F0 + 6.5, -315.38, "+z"), 4, 4)
		HL.tableLamp(m, at(1320.8, F0 + 2.35, -314.6, "+z"), g, 2.2)
		HL.tableLamp(m, at(1325.2, F0 + 2.35, -314.6, "+z"), g, 2.2)
		HL.bench(m, at(1317.5, F0, -309.6, "-z"), 3.6, RC.TEAL)
		HL.bench(m, at(1328.5, F0, -309.6, "-z"), 3.6, RC.TEAL)
		HL.plant(m, at(1323, F0, -309.6, "-z"), 6)
		bigLight(HL.chandelier(m, g, 1323, WR, -312, 3, 7), 24, 0.6)
		switch(m, g, 1319.0, F0 + 4.5, -315.44, "+z", "Lobby lights")
	end
	------------------------------------------------ changing rooms (lockers, a bench, a shower, a mirror)
	for i, c in ipairs({ { x0 = 1312.5, x1 = 1322.5, lock = 1320.55, bench = 1317, shower = 1314.4, mirrorX = 1322.38, mirrorD = "-x", swX = 1312.56, swD = "+x" },
		{ x0 = 1323.5, x1 = 1333.5, lock = 1325.55, bench = 1327, shower = 1331.6, mirrorX = 1323.62, mirrorD = "+x", swX = 1333.44, swD = "-x" } }) do
		local m, g = HK.model(R, "Changing" .. i), "PB_Changing" .. i
		PB.lockers(m, at(c.lock, F0, -317.2, "-z"), 3.8, i == 1 and Color3.fromRGB(150, 176, 180) or Color3.fromRGB(176, 160, 150))
		HL.bench(m, CFrame.new(c.bench, F0, i == 1 and -322.5 or -323.0) * CFrame.Angles(0, math.rad(90), 0), 4, RC.TEAL)
		HL.shower(m, at(c.shower, F0, -325.7, "+z"), 3.4, g)
		PB.mirror(m, at(c.mirrorX, F0 + 5.5, -320, c.mirrorD), 2, 3)
		HL.towelRail(m, at(c.mirrorX + (i == 1 and 0.12 or -0.12), F0, -323.6, c.mirrorD))
		HK.ceilingLight(m, g, (c.x0 + c.x1) / 2, F0 + 10.7, -322, 12)
		switch(m, g, c.swX, F0 + 4.5, -322.0, c.swD, "Lights")
	end
	------------------------------------------------ pool hall
	do
		local m, g = HK.model(R, "PoolHall"), "PB_Pool"
		for _, z in ipairs({ -339.5, -348.5, -357.5 }) do HL.lounger(m, at(1331.4, F0, z, "-z"), RC.IVORY) end
		for _, z in ipairs({ -344, -353 }) do HL.sideTable(m, at(1331.4, F0, z, "-x"), g) end
		for _, x in ipairs({ 1326, 1330.5 }) do HL.lounger(m, at(x, F0, -365.5, "+z"), RC.IVORY) end
		HL.plant(m, at(1313.6, F0, -333.6, "+z"), 6.5)
		HL.plant(m, at(1332.3, F0, -330.2, "+z"), 6.5)
		for _, z in ipairs({ -342, -354 }) do bigLight(HL.chandelier(m, g, 1322, WR, z, 4, 5), 34, 0.7) end
		local pool = f:FindFirstChild("Pool")
		if pool then tag(pool, g) end
		switch(m, g, 1316.2, F0 + 4.5, -328.56, "-z", "Pool lights")
	end
	return R
end

-- upper floor: gallery, master suite (bedroom, bath, wardrobe room), corridor, three guest rooms with en-suites
function PB.roomsUpper(f)
	local R = HK.model(f, "RoomsUpper")
	local UF, RT = PB.PAL.UF, PB.PAL.RT
	local U = UF + 0.05 -- room floors (wood, a little above the gallery marble)
	------------------------------------------------ gallery
	do
		local m, g = HK.model(R, "Gallery"), "PB_Gallery"
		for i, z in ipairs({ -326, -335 }) do HL.art(m, at(1266.62, UF + 5.5, z, "+x"), 4, 3, 50 + i) end
		HL.art(m, at(1293.38, UF + 5.5, -326.5, "-x"), 4, 3, 53)
		HL.bench(m, CFrame.new(1268.6, UF, -338) * CFrame.Angles(0, math.rad(90), 0), 4, RC.WINE)
		HL.bench(m, CFrame.new(1291.4, UF, -339.5) * CFrame.Angles(0, math.rad(90), 0), 3, RC.WINE)
		HL.plant(m, at(1268.5, UF, -324.5, "-z"), 6)
		HL.plant(m, at(1291.5, UF, -324.5, "-z"), 6)
		for _, p in ipairs({ { 1270, -326 }, { 1280, -326.5 }, { 1290, -326 }, { 1270, -340 }, { 1290, -340 } }) do HK.ceilingLight(m, g, p[1], RT, p[2], 16) end
		switch(m, g, 1266.56, UF + 4.5, -340.6, "+x", "Gallery lights")
	end
	------------------------------------------------ master bedroom
	do
		local m, g = HK.model(R, "MasterBedroom"), "PB_Master"
		HL.rug(m, at(1254, U, -355, "-z"), 10, 13, RC.CREAM, RC.NAVY)
		HL.bed(m, at(1252.95, U, -355, "+x"), 7, 7.5, RC.WALNUT, RC.IVORY, RC.NAVY, true)
		for _, z in ipairs({ -360.2, -349.8 }) do HL.nightstand(m, at(1249.35, U, z, "+x"), RC.WALNUT, g) end
		HL.bench(m, CFrame.new(1257.9, U, -355) * CFrame.Angles(0, math.rad(90), 0), 4.5, RC.NAVY)
		HK.fireplace(m, at(1265.5, U, -356, "-x"), 4, g)
		HL.art(m, at(1265.38, U + 7.6, -356, "-x"), 4, 2.6, 61)
		HL.armchair(m, at(1260.6, U, -352.6, "+x"), RC.CREAM)
		HL.armchair(m, at(1260.6, U, -359.4, "+x"), RC.CREAM)
		HL.coffeeTable(m, at(1261.0, U, -356, "+x"), 2.2, 1.6)
		HK.table(m, at(1263.7, U, -365, "-x"), 4, 2.0, 2.9, RC.WALNUT, M.Wood, GOLD)
		HL.diningChair(m, at(1261.6, U, -365, "+x"), RC.WALNUT, RC.NAVY)
		HL.tableLamp(m, at(1263.9, U + 2.9, -366.4, "-x"), g, 1.8)
		PB.mirror(m, at(1265.38, U + 5.8, -365, "-x"), 2.6, 3.2)
		for _, x in ipairs({ 1249.9, 1264.1 }) do curtain(m, at(x, U, -369.15, "+z"), 1.0, 10.4, RC.NAVY) end
		HL.chandelier(m, g, 1257, RT, -355, 3.5, 3)
		for _, p in ipairs({ { 1252, -344 }, { 1262, -366 }, { 1252, -366 } }) do HK.ceilingLight(m, g, p[1], RT, p[2], 16) end
		switch(m, g, 1265.44, U + 4.5, -347.4, "-x", "Bedroom lights")
	end
	------------------------------------------------ master bath
	do
		local m, g = HK.model(R, "MasterBath"), "PB_MasterBath"
		HL.bathtub(m, CFrame.new(1260.3, U, -324.8) * CFrame.Angles(0, math.rad(90), 0), 5.8, 3.4, g)
		HL.toilet(m, at(1264.4, U, -324.25, "-z"), g)
		HL.vanity(m, at(1264.35, U, -330, "-x"), 4, g, true)
		HL.shower(m, at(1258.25, U, -333, "+x"), 3.5, g)
		HL.towelRail(m, at(1256.5, U, -328.6, "+x"))
		HL.plant(m, at(1257.6, U, -338.3, "+z"), 3.5, GOLD)
		for _, p in ipairs({ { 1260, -326 }, { 1261, -335 } }) do HK.ceilingLight(m, g, p[1], RT, p[2], 14) end
		switch(m, g, 1258.2, U + 4.5, -339.44, "+z", "Lights")
	end
	------------------------------------------------ wardrobe room
	do
		local m, g = HK.model(R, "Wardrobe"), "PB_Wardrobe"
		HL.wardrobe(m, at(1249.65, U, -329.45, "+x"), 9.9, 6.5, RC.WALNUT)
		HL.wardrobe(m, at(1254.35, U, -328, "-x"), 8, 6.5, RC.WALNUT)
		PB.mirror(m, at(1248.62, U + 4, -337, "+x"), 2, 6)
		HL.chandelier(m, g, 1252, RT, -330, 2.5, 3)
		switch(m, g, 1249.2, U + 4.5, -339.44, "+z", "Lights")
	end
	------------------------------------------------ guest corridor
	do
		local m, g = HK.model(R, "Corridor"), "PB_Corridor"
		HL.rug(m, at(1297.5, U, -357.25, "-z"), 2.6, 10.5, RC.CREAM, RC.TEAL)
		HL.console(m, at(1295.4, U, -358, "+x"), 4, RC.WALNUT)
		HL.art(m, at(1294.62, U + 6, -358, "+x"), 3, 2.4, 71)
		HL.plant(m, at(1297, U, -368.4, "+z"), 4)
		for _, z in ipairs({ -343, -352.5, -362 }) do HK.ceilingLight(m, g, 1297, RT, z, 14) end
		switch(m, g, 1299.44, U + 4.5, -340.5, "-x", "Corridor lights")
	end
	------------------------------------------------ guest room 1 (+ en-suite in its north-east corner)
	do
		local m, g = HK.model(R, "Guest1"), "PB_Guest1"
		HL.rug(m, at(1300, U, -328, "-z"), 8, 9, RC.CREAM, RC.NAVY)
		HL.bed(m, at(1298.7, U, -326.5, "+x"), 6, 7, RC.WALNUT, RC.IVORY, RC.NAVY)
		HL.nightstand(m, at(1295.35, U, -330.9, "+x"), RC.WALNUT, g)
		HL.art(m, at(1294.62, U + 6.2, -326.5, "+x"), 3, 2.2, 81)
		HL.wardrobe(m, at(1302, U, -336.35, "+z"), 4, 6.5, RC.WALNUT)
		HL.armchair(m, at(1309.5, U, -334.5, "-x"), RC.NAVY)
		HL.shower(m, at(1309.8, U, -328.8, "+z"), 3.4, g)
		HL.toilet(m, at(1309.75, U, -324.5, "-x"), g)
		HL.vanity(m, at(1306.7, U, -329.35, "+z"), 2.2, g)
		for _, p in ipairs({ { 1300, -330 }, { 1308, -334.5 }, { 1308.5, -326 } }) do HK.ceilingLight(m, g, p[1], RT, p[2], 14) end
		switch(m, g, 1294.56, U + 4.5, -331.0, "+x", "Lights")
	end
	------------------------------------------------ guest rooms 2 and 3 (en-suites against the corridor)
	-- (the beds keep a 2.3-stud way between their sides and the en-suite corner, so the far side of each room is
	-- reachable; no nightstand there for the same reason)
	for i, c in ipairs({ { bedZ = -350.65, wardZ = -339.65, chairZ = -342.85, sw = -352.0, art = { 1302.5, -353.38, "+z" },
			shZ = -340.0, wcZ = -343.7, vanZ = -342.2, sh = 3.0, lightZ = -341.5 },
		{ bedZ = -366.65, wardZ = -355.65, chairZ = -358.85, sw = -368.0,
			shZ = -356.0, wcZ = -359.7, vanZ = -358.2, sh = 3.0, lightZ = -357.5 } }) do
		local m, g = HK.model(R, "Guest" .. (i + 1)), "PB_Guest" .. (i + 1)
		HL.bed(m, at(1307.55, U, c.bedZ, "-x"), 5, 6.5, RC.WALNUT, RC.IVORY, i == 1 and RC.TEAL or RC.WINE)

		HL.wardrobe(m, at(1308.5, U, c.wardZ, "-z"), 5, 6.5, RC.WALNUT)
		HL.armchair(m, at(1309.6, U, c.chairZ, "-x"), i == 1 and RC.TEAL or RC.WINE)
		if c.art then HL.art(m, at(c.art[1], U + 6, c.art[2], c.art[3]), 3, 2.2, 90 + i) end
		HL.shower(m, at(1302.5, U, c.shZ, "-z"), c.sh, g)
		HL.vanity(m, at(1301.65, U, c.vanZ, "+x"), 1.4, g)
		PB.wallToilet(m, at(1300.5, U, c.wcZ, "+x"))
		HK.ceilingLight(m, g, 1302.5, RT, c.lightZ, 12)
		HK.ceilingLight(m, g, 1306, RT, c.bedZ, 14)
		HK.ceilingLight(m, g, 1308.5, RT, c.chairZ, 14)
		switch(m, g, 1300.56, U + 4.5, c.sw, "+x", "Lights")
	end
	return R
end

function PB.palaceRooms(f)
	for _, step in ipairs({ "roomsGround", "roomsWings", "roomsUpper" }) do
		if PB[step] then PB[step](f) end
	end
end

-- the indoor pool (round 40): a tiled basin in the pool hall with terrain water you can swim in, steps down at the
-- north (changing-room) end with rails, a ladder at the south end, underwater lights, a stone coping
function PB.palacePool(f)
	local m = HK.model(f, "Pool")
	local q, F0 = PB.POOL, PB.PAL.F0
	local G0 = F0 - 0.3
	local TILE = Color3.fromRGB(122, 178, 196)
	local TILE2 = Color3.fromRGB(232, 240, 242)
	local y0 = q.bottom - 1
	-- basin: floor slab and four walls (outside the water box)
	HK.box(m, "PoolBasin", q.x0 - 0.5, y0, q.z0 - 0.5, q.x1 + 0.5, q.bottom, q.z1 + 0.5, TILE, M.Marble)
	HK.box(m, "PoolBasin", q.x0 - 0.5, q.bottom, q.z0 - 0.5, q.x0, G0, q.z1 + 0.5, TILE, M.Marble)
	HK.box(m, "PoolBasin", q.x1, q.bottom, q.z0 - 0.5, q.x1 + 0.5, G0, q.z1 + 0.5, TILE, M.Marble)
	HK.box(m, "PoolBasin", q.x0, q.bottom, q.z0 - 0.5, q.x1, G0, q.z0, TILE, M.Marble)
	HK.box(m, "PoolBasin", q.x0, q.bottom, q.z1, q.x1, G0, q.z1 + 0.5, TILE, M.Marble)
	-- a pale band at the waterline and lane stripes on the floor (thin, raised: no flicker)
	for _, b in ipairs({ { q.x0, q.x0 + 0.05, q.z0, q.z1 }, { q.x1 - 0.05, q.x1, q.z0, q.z1 }, { q.x0, q.x1, q.z0, q.z0 + 0.05 }, { q.x0, q.x1, q.z1 - 0.05, q.z1 } }) do
		HK.box(m, "PoolBand", b[1], q.water - 0.35, b[3], b[2], q.water + 0.4, b[4], TILE2, M.Glass, { nc = true })
	end
	for _, x in ipairs({ q.x0 + 4, q.x1 - 4 }) do
		HK.box(m, "PoolStripe", x - 0.3, q.bottom, q.z0 + 2, x + 0.3, q.bottom + 0.04, q.z1 - 6, Color3.fromRGB(40, 70, 110), M.SmoothPlastic, { nc = true })
		HK.box(m, "PoolStripe", x - 1.2, q.bottom, q.z0 + 2, x + 1.2, q.bottom + 0.04, q.z0 + 2.6, Color3.fromRGB(40, 70, 110), M.SmoothPlastic, { nc = true })
	end
	-- coping (stone, 0.1 proud of the floor): north and south full width, east and west between them
	local CO = Color3.fromRGB(238, 232, 218)
	HK.box(m, "PoolCoping", q.x0 - 1, G0, q.z1, q.x1 + 1, F0 + 0.1, q.z1 + 1, CO, M.Limestone)
	HK.box(m, "PoolCoping", q.x0 - 1, G0, q.z0 - 1, q.x1 + 1, F0 + 0.1, q.z0, CO, M.Limestone)
	HK.box(m, "PoolCoping", q.x0 - 1, G0, q.z0, q.x0, F0 + 0.1, q.z1, CO, M.Limestone)
	HK.box(m, "PoolCoping", q.x1, G0, q.z0, q.x1 + 1, F0 + 0.1, q.z1, CO, M.Limestone)
	-- steps at the north end, full width: each 1.5 deep, 2 lower
	for i = 1, 6 do
		local t, z1 = F0 - i, q.z1 - (i - 1) * 1.1
		HK.box(m, "PoolStep", q.x0, q.bottom, z1 - 1.1, q.x1, t, z1, TILE, M.Marble)
		HK.box(m, "PoolStepNose", q.x0, t, z1 - 1.1, q.x1, t + 0.04, z1 - 0.9, TILE2, M.Marble, { nc = true })
	end
	-- chrome hand rails down the steps (one each side, 1 in from the walls)
	local CHROME = Color3.fromRGB(205, 210, 215)
	for _, x in ipairs({ q.x0 + 1.2, q.x1 - 1.2 }) do
		local a, b = V(x, F0 + 3, q.z1 + 0.5), V(x, F0 - 3.6, q.z1 - 6.6)
		local mid = (a + b) / 2
		P(m, "PoolRail", V(0.25, 0.25, (b - a).Magnitude), CFrame.lookAt(mid, b), CHROME, M.Metal, { nc = true })
		P(m, "PoolRail", V(0.25, 3, 0.25), CFrame.new(a.X, F0 + 1.5, a.Z), CHROME, M.Metal)
	end
	-- ladder at the south end (two rails and rungs against the wall)
	local lx = (q.x0 + q.x1) / 2
	for _, dx in ipairs({ -0.9, 0.9 }) do
		P(m, "PoolLadder", V(0.2, F0 + 2.5 - (q.bottom + 1), 0.2), CFrame.new(lx + dx, (F0 + 2.5 + q.bottom + 1) / 2, q.z0 + 0.45), CHROME, M.Metal, { nc = true })
		P(m, "PoolLadder", V(0.2, 0.2, 1.1), CFrame.new(lx + dx, F0 + 2.5, q.z0 - 0.1), CHROME, M.Metal, { nc = true })
	end
	for y = q.bottom + 1.5, F0 - 0.5, 1.2 do P(m, "PoolLadder", V(1.8, 0.15, 0.35), CFrame.new(lx, y, q.z0 + 0.45), CHROME, M.Metal) end
	-- underwater lights in the long walls
	for z = q.z0 + 3, q.z1 - 7, 5 do
		for _, sd in ipairs({ -1, 1 }) do
			local x = sd < 0 and q.x0 + 0.06 or q.x1 - 0.06
			local l = P(m, "PoolLight", V(0.12, 0.7, 1.2), CFrame.new(x, q.bottom + 3, z), Color3.fromRGB(190, 240, 255), M.Neon, { nc = true, noShadow = true })
			local pl = Instance.new("PointLight"); pl.Color = Color3.fromRGB(120, 210, 255); pl.Range = 9; pl.Brightness = 1.2; pl.Parent = l
		end
	end
	m:SetAttribute("Swim", true)
	return m
end

-- the pool's water: terrain voxels (full up to 48, the 48..52 layer 76% full -> a flat surface at 51.05). Written
-- LAST in PB.build (groundFix re-fills the ground under the building).
function PB.poolWater()
	local q = PB.POOL
	local T = workspace.Terrain
	-- the water box is one 4-stud cell bigger than the basin on every side (that cell is inside the basin walls and the
	-- podium, out of sight): smooth terrain rounds a water body's edge, so the rounding happens where nobody sees it and
	-- the surface in the pool is flat. Air first (water written over ground keeps the ground), and a ring of empty
	-- cells beyond it. Below: the ground layer under the basin floor, half full.
	local function write(x0, x1, z0, z1, fn)
		local nx, nz = (x1 - x0) / 4, (z1 - z0) / 4
		local mats, occ = {}, {}
		for i = 1, nx do mats[i], occ[i] = {}, {}
			for j = 1, 3 do mats[i][j], occ[i][j] = {}, {}
				for k = 1, nz do mats[i][j][k], occ[i][j][k] = fn(i, j, k, nx, nz) end
			end
		end
		T:WriteVoxels(Region3.new(V(x0, q.bottom - 4, z0), V(x1, q.bottom + 8, z1)), 4, mats, occ)
	end
	local X0, X1, Z0, Z1 = q.x0 - 8, q.x1 + 8, q.z0 - 8, q.z1 + 8
	write(X0, X1, Z0, Z1, function(i, j, k, nx, nz)
		if j == 1 then return M.Ground, (i > 2 and i <= nx - 2 and k > 2 and k <= nz - 2) and 0.5 or 1 end
		return M.Air, 0
	end)
	write(X0, X1, Z0, Z1, function(i, j, k, nx, nz)
		local inner = i > 1 and i < nx and k > 1 and k < nz
		if j == 1 then return M.Ground, (i > 2 and i <= nx - 2 and k > 2 and k <= nz - 2) and 0.5 or 1 end
		if not inner then return M.Air, 0 end
		return M.Water, j == 2 and 1 or (q.water - (q.bottom + 4)) / 4
	end)
end
---------------------------------------------------------------------------------------------- stage 4: the gardens
-- (round 41) behind the palace: the upper terrace at the platform level (49.5) with two long reflecting pools and jets,
-- loungers, urns and cypresses; a retaining wall with a projecting landing (wall fountain under it) and two flights
-- down to the lower terrace (41): a gravel walk, four box-hedge parterres, a cross walk, a round temple, benches,
-- lanterns, balustrades round every drop.
PB.GARDEN = { up = 49.65, low = 41.12, wallZ = -401.2, landX0 = 1274, landX1 = 1286, landZ = -407.2 }
-- boxes covering a rect minus holes (holes = { {x0, x1, z0, z1} }, z0 < z1): no two boxes overlap
local function rectMinus(x0, x1, z0, z1, holes)
	local xs = { x0, x1 }
	for _, h in ipairs(holes) do
		if h[1] > x0 and h[1] < x1 then table.insert(xs, h[1]) end
		if h[2] > x0 and h[2] < x1 then table.insert(xs, h[2]) end
	end
	table.sort(xs)
	local out = {}
	for i = 1, #xs - 1 do
		local a, b = xs[i], xs[i + 1]
		if b - a > 0.01 then
			local cuts = {}
			for _, h in ipairs(holes) do if h[1] <= a + 0.001 and h[2] >= b - 0.001 then table.insert(cuts, { math.max(h[3], z0), math.min(h[4], z1) }) end end
			table.sort(cuts, function(p, q) return p[1] < q[1] end)
			local z = z0
			for _, c in ipairs(cuts) do
				if c[1] > z + 0.01 then table.insert(out, { a, b, z, c[1] }) end
				z = math.max(z, c[2])
			end
			if z1 > z + 0.01 then table.insert(out, { a, b, z, z1 }) end
		end
	end
	return out
end
PB.rectMinus = rectMinus

-- small water jets along a line (always on): nozzle + particle spray
local function jet(parent, p, height)
	local n = HL.vcyl(parent, "JetNozzle", 0.25, 0.3, CFrame.new(p), GOLD, M.Metal, { nc = true })
	local a = Instance.new("Attachment"); a.Parent = n
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 45; pe.Lifetime = NumberRange.new(0.8, 1.0); pe.Speed = NumberRange.new(height * 2.1)
	pe.Acceleration = V(0, -height * 4.6, 0); pe.SpreadAngle = Vector2.new(3, 3)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0.32) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0.85) })
	pe.Color = ColorSequence.new(Color3.fromRGB(225, 240, 255)); pe.LightEmission = 0.2
	pe.EmissionDirection = Enum.NormalId.Top; pe.Parent = n
	return n
end

-- a generic stone garden bench: two scrolled legs and a slab (cf = floor point, facing where you look when sitting)
local function stoneBench(parent, cf, w)
	local m = HK.model(parent, "StoneBench")
	for _, sx in ipairs({ -1, 1 }) do
		P(m, "BenchLeg", V(0.7, 1.5, 1.6), cf * CFrame.new(sx * (w / 2 - 0.6), 0.75, 0), STONE, M.Limestone)
		P(m, "BenchScroll", V(0.8, 0.35, 1.8), cf * CFrame.new(sx * (w / 2 - 0.6), 0.2, 0), STONE2, M.Limestone)
	end
	P(m, "BenchSeat", V(w, 0.35, 1.9), cf * CFrame.new(0, 1.67, 0), HL.tint(STONE, 0.08), M.Limestone)
	P(m, "BenchBack", V(w, 1.6, 0.35), cf * CFrame.new(0, 2.65, 0.8), STONE, M.Limestone)
	P(m, "BenchBackCap", V(w + 0.2, 0.25, 0.5), cf * CFrame.new(0, 3.55, 0.8), HL.tint(STONE, 0.12), M.Limestone)
	return m
end

-- topiary cone (stretched sphere) on a little pot
local function cone(parent, p, h)
	local m = HK.model(parent, "Topiary")
	HL.vcyl(m, "TopiaryPot", 0.9, 1.4, CFrame.new(p), Color3.fromRGB(176, 150, 120), M.Slate)
	local c = P(m, "TopiaryCone", V(1.6, h, 1.6), CFrame.new(p + V(0, 0.9 + h / 2 - 0.1, 0)), Color3.fromRGB(46, 88, 46), M.Grass, { nc = true })
	local sm = Instance.new("SpecialMesh"); sm.MeshType = Enum.MeshType.Sphere; sm.Parent = c
	return m
end

-- one box-hedge parterre bed: lawn, border hedge (4 pieces, gaps in the middle of the long sides), an X of
-- diagonal hedges stopping short of a round centre (topiary ball on a pedestal), flowers in the four triangles,
-- cones at the corners
local function parterre(parent, x0, x1, z0, z1, seed)
	local m = HK.model(parent, "Parterre")
	local y = PB.GARDEN.low
	local HEDGE = Color3.fromRGB(50, 90, 48)
	HK.box(m, "BedLawn", x0, y - 0.1, z0, x1, y + 0.08, z1, Color3.fromRGB(96, 140, 70), M.Grass)
	local t, hh = 1.0, 1.4
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	-- long sides along x with a 3-wide gap in the middle; short sides between them
	for _, zz in ipairs({ { z0, z0 + t }, { z1 - t, z1 } }) do
		HK.box(m, "Hedge", x0, y + 0.08, zz[1], cx - 1.5, y + 0.08 + hh, zz[2], HEDGE, M.Grass)
		HK.box(m, "Hedge", cx + 1.5, y + 0.08, zz[1], x1, y + 0.08 + hh, zz[2], HEDGE, M.Grass)
	end
	for _, xx in ipairs({ { x0, x0 + t }, { x1 - t, x1 } }) do
		HK.box(m, "Hedge", xx[1], y + 0.08, z0 + t, xx[2], y + 0.08 + hh, z1 - t, HEDGE, M.Grass)
	end
	-- centre: round pedestal + ball; diagonals from the inner corners to 2.4 short of the centre
	HL.vcyl(m, "BedPedestal", 1.6, 2.2, CFrame.new(cx, y + 0.08, cz), STONE, M.Limestone)
	HL.ball(m, "TopiaryBall", 2.4, CFrame.new(cx, y + 2.9, cz), HL.tint(HEDGE, 0.05), M.Grass, { nc = true })
	local corners = { V(x0 + t + 0.4, 0, z0 + t + 0.4), V(x1 - t - 0.4, 0, z0 + t + 0.4), V(x0 + t + 0.4, 0, z1 - t - 0.4), V(x1 - t - 0.4, 0, z1 - t - 0.4) }
	local c0 = V(cx, 0, cz)
	for _, c in ipairs(corners) do
		local d = (c0 - c)
		local len = d.Magnitude - 2.6
		local mid = c + d.Unit * (len / 2)
		P(m, "Hedge", V(0.8, 1.0, len), CFrame.lookAt(V(mid.X, y + 0.58, mid.Z), V(c0.X, y + 0.58, c0.Z)), HEDGE, M.Grass)
	end
	-- flowers: clumps in the four triangles (between the diagonals, along each side's middle)
	local rng = Random.new(seed)
	local cols = { Color3.fromRGB(214, 60, 80), Color3.fromRGB(240, 200, 70), Color3.fromRGB(245, 245, 240), Color3.fromRGB(160, 90, 200), Color3.fromRGB(240, 130, 160) }
	local spots = { { cx, z0 + t + 1.6 }, { cx, z1 - t - 1.6 }, { x0 + t + 2.2, cz }, { x1 - t - 2.2, cz } }
	for i, sp in ipairs(spots) do
		local col = cols[(i + seed) % #cols + 1]
		for k = 1, 7 do
			local px, pz = sp[1] + rng:NextNumber(-1.6, 1.6) * ((i <= 2) and 1.6 or 0.5), sp[2] + rng:NextNumber(-1, 1) * ((i <= 2) and 0.4 or 1.4)
			HL.ball(m, "Flower", rng:NextNumber(0.5, 0.75), CFrame.new(px, y + 0.4, pz), col, M.SmoothPlastic, { nc = true })
		end
		HK.box(m, "FlowerSoil", sp[1] - ((i <= 2) and 3 or 1), y + 0.08, sp[2] - ((i <= 2) and 0.8 or 2.4), sp[1] + ((i <= 2) and 3 or 1), y + 0.12, sp[2] + ((i <= 2) and 0.8 or 2.4), Color3.fromRGB(92, 66, 46), M.Ground, { nc = true })
	end
	for _, c in ipairs(corners) do cone(m, V(c.X, y + 0.08, c.Z), 3.2) end
	return m
end

-- round temple (tholos): 3 round steps, 8 fluted columns, entablature, cornice, a real half-dome, gold finial
local function temple(parent, cx, cz)
	local m = HK.model(parent, "Temple")
	local y = PB.GARDEN.low
	local steps = { { 14, 0.5 }, { 12.8, 0.5 }, { 11.6, 0.5 } }
	local yy = y - 0.12
	for _, st in ipairs(steps) do HL.vcyl(m, "TempleStep", st[2] + (yy == y - 0.12 and 0.12 or 0), st[1], CFrame.new(cx, yy, cz), MARBLE, M.Marble); yy = yy + st[2] + (yy == y - 0.12 and 0.12 or 0) end
	local fl = y + 1.5
	HL.vcyl(m, "TempleInlay", 0.03, 7, CFrame.new(cx, fl, cz), Color3.fromRGB(62, 84, 74), M.Marble, { nc = true })
	HL.vcyl(m, "TempleInlay", 0.03, 5.6, CFrame.new(cx, fl + 0.03, cz), Color3.fromRGB(240, 238, 232), M.Marble, { nc = true })
	local top = fl + 9
	for i = 0, 7 do
		local a = i * math.pi / 4 + math.pi / 8
		PB.column(m, V(cx + math.cos(a) * 4.6, fl, cz + math.sin(a) * 4.6), 0.85, top, { flutes = 8, color = STUCCO })
	end
	HL.vcyl(m, "Architrave", 1.0, 11, CFrame.new(cx, top, cz), STONE, M.Limestone)
	HL.vcyl(m, "Frieze", 0.8, 10.8, CFrame.new(cx, top + 1.0, cz), STUCCO, M.Limestone)
	HL.vcyl(m, "FriezeBand", 0.2, 10.9, CFrame.new(cx, top + 1.3, cz), GOLD, M.Metal, { nc = true })
	HL.vcyl(m, "Cornice", 0.45, 12, CFrame.new(cx, top + 1.8, cz), HL.tint(STONE, 0.1), M.Limestone)
	-- half dome: a ball minus its lower half (GeometryService), copper green like the palace dome
	local db = top + 2.25
	local ballP = Instance.new("Part"); ballP.Shape = Enum.PartType.Ball; ballP.Size = V(10, 10, 10); ballP.Anchored = true; ballP.CFrame = CFrame.new(cx, db, cz)
	local cut = Instance.new("Part"); cut.Anchored = true; cut.Size = V(12, 6, 12); cut.CFrame = CFrame.new(cx, db - 3, cz)
	local ok, res = pcall(function() return game:GetService("GeometryService"):SubtractAsync(ballP, { cut }, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false }) end)
	if ok and res and res[1] then
		local d = res[1]; d.Name = "TempleDome"; d.UsePartColor = true; d.Color = Color3.fromRGB(112, 150, 132); d.Material = M.SmoothPlastic; d.Anchored = true; d.Parent = m
	else
		warn("PB temple dome: " .. tostring(res))
	end
	ballP:Destroy(); cut:Destroy()
	HL.vcyl(m, "DomeRing", 0.35, 10.3, CFrame.new(cx, db, cz), GOLD, M.Metal)
	HL.vcyl(m, "FinialBase", 0.5, 1.0, CFrame.new(cx, db + 4.9, cz), GOLD, M.Metal)
	HL.ball(m, "Finial", 0.9, CFrame.new(cx, db + 5.8, cz), GOLD, M.Metal)
	-- inside: an urn on a round pedestal (generic, no statue of anyone)
	HL.vcyl(m, "TemplePedestal", 2.4, 1.8, CFrame.new(cx, fl, cz), STONE, M.Limestone)
	HL.urn(m, CFrame.new(cx, fl + 2.4, cz))
	return m
end

function PB.gardens(house)
	local f = HK.model(house, "Gardens")
	local G = PB.GARDEN
	local UP, LOW = G.up, G.low
	local T = workspace.Terrain
	local PY = PB.PY
	-- terrain: upper terrace cleared just above the platform; the strip in front of the wall cut down and filled
	-- flat at the lower terrace level; the lower terrace cleared above its level
	T:FillBlock(CFrame.new(1284, PY + 6, -388.8), V(124, 12, 23.6), M.Air)
	T:FillBlock(CFrame.new(1280, 46, -406), V(88, 10, 9.6), M.Air)
	T:FillBlock(CFrame.new(1280, 39, -406), V(88, 4, 9.6), M.Ground)
	T:FillBlock(CFrame.new(1280, 47, -423), V(80, 12, 42), M.Air)
	------------------------------------------------ upper terrace
	local up = HK.model(f, "UpperTerrace")
	local pools = { { 1232, 1268, -391.5, -385.5 }, { 1292, 1328, -391.5, -385.5 } }
	local holes = {}
	for _, p in ipairs(pools) do table.insert(holes, { p[1] - 0.8, p[2] + 0.8, p[3] - 0.8, p[4] + 0.8 }) end
	table.insert(holes, { 1268.1, 1291.9, -380.3, -377 }) -- the back terrace's steps and their cheeks
	for _, b in ipairs(rectMinus(1222, 1346, -400.6, -377.05, holes)) do HK.box(up, "GardenPaving", b[1], PY - 0.1, b[3], b[2], UP, b[4], PAVE, M.Pavement) end
	-- central axis: a lighter marble band with dark edging (raised a little: no flicker)
	HK.box(up, "AxisBand", 1274.5, UP, -400.4, 1285.5, UP + 0.03, -380.6, MARBLE, M.Marble, { nc = true })
	for _, x in ipairs({ 1274.2, 1285.8 }) do HK.box(up, "AxisEdge", x - 0.3, UP, -400.4, x + 0.3, UP + 0.03, -380.6, DARKSTONE, M.Marble, { nc = true }) end
	-- reflecting pools: coping, basin, water, jets
	for i, p in ipairs(pools) do
		local x0, x1, z0, z1 = p[1], p[2], p[3], p[4]
		T:FillBlock(CFrame.new((x0 + x1) / 2, PY - 0.5, (z0 + z1) / 2), V(x1 - x0 + 2, 4, z1 - z0 + 2), M.Air)
		local TILE = Color3.fromRGB(58, 92, 100)
		HK.box(up, "PoolFloor", x0 - 0.8, PY - 2.2, z0 - 0.8, x1 + 0.8, PY - 1.6, z1 + 0.8, TILE, M.Marble)
		HK.box(up, "PoolWall", x0 - 0.8, PY - 1.6, z0 - 0.8, x0, PY - 0.1, z1 + 0.8, TILE, M.Marble)
		HK.box(up, "PoolWall", x1, PY - 1.6, z0 - 0.8, x1 + 0.8, PY - 0.1, z1 + 0.8, TILE, M.Marble)
		HK.box(up, "PoolWall", x0, PY - 1.6, z0 - 0.8, x1, PY - 0.1, z0, TILE, M.Marble)
		HK.box(up, "PoolWall", x0, PY - 1.6, z1, x1, PY - 0.1, z1 + 0.8, TILE, M.Marble)
		-- coping (stone, 0.3 proud): long sides full length, ends between them
		local CO = Color3.fromRGB(238, 232, 218)
		HK.box(up, "PoolCoping", x0 - 0.8, PY - 0.1, z0 - 0.8, x1 + 0.8, UP + 0.3, z0, CO, M.Limestone)
		HK.box(up, "PoolCoping", x0 - 0.8, PY - 0.1, z1, x1 + 0.8, UP + 0.3, z1 + 0.8, CO, M.Limestone)
		HK.box(up, "PoolCoping", x0 - 0.8, PY - 0.1, z0, x0, UP + 0.3, z1, CO, M.Limestone)
		HK.box(up, "PoolCoping", x1, PY - 0.1, z0, x1 + 0.8, UP + 0.3, z1, CO, M.Limestone)
		P(up, "ReflectingWater", V(x1 - x0, 0.1, z1 - z0), CFrame.new((x0 + x1) / 2, UP - 0.25, (z0 + z1) / 2), Color3.fromRGB(70, 122, 132), M.Glass, { t = 0.2, refl = 0.35, nc = true })
		for k = 0, 5 do jet(up, V(x0 + 3 + k * (x1 - x0 - 6) / 5, PY - 1.6, (z0 + z1) / 2), 4.5) end
		-- urns on tall pedestals at both ends
		for _, ux in ipairs({ x0 - 3.2, x1 + 3.2 }) do
			HK.box(up, "UrnPedestal", ux - 1.1, UP, (z0 + z1) / 2 - 1.1, ux + 1.1, UP + 2.6, (z0 + z1) / 2 + 1.1, STONE, M.Limestone)
			HK.box(up, "UrnPedestalCap", ux - 1.4, UP + 2.6, (z0 + z1) / 2 - 1.4, ux + 1.4, UP + 2.9, (z0 + z1) / 2 + 1.4, HL.tint(STONE, 0.12), M.Limestone)
			HL.urn(up, CFrame.new(ux, UP + 2.9, (z0 + z1) / 2))
		end
		-- loungers + parasols along the front strip
		local xs = i == 1 and { 1238, 1252 } or { 1308, 1322 }
		for _, lx in ipairs(xs) do
			HL.lounger(up, PB.at(lx - 2.3, UP, -395.6, "+x"), RC.IVORY)
			HL.lounger(up, PB.at(lx + 2.3, UP, -395.6, "+x"), RC.IVORY)
		end
		HL.parasol(up, CFrame.new(i == 1 and 1245 or 1315, UP, -395.6), RC.TEAL)
		HL.sideTable(up, PB.at(i == 1 and 1245 or 1315, UP, -393.2, "+z"))
	end
	-- cypresses down both sides
	for _, x in ipairs({ 1225.6, 1342.4 }) do for _, z in ipairs({ -381.5, -388.5, -395.5 }) do PB.cypress(up, V(x, UP, z), 14) end end
	-- balustrades: both sides, and along the wall top either side of the landing
	PB.balustrade(up, V(1222.6, UP, -377.3), V(1222.6, UP, -400.4), { name = "GardenBalustrade" })
	PB.balustrade(up, V(1345.4, UP, -377.3), V(1345.4, UP, -400.4), { name = "GardenBalustrade" })
	PB.balustrade(up, V(1222.6, UP, -400.6), V(G.landX0 - 0.6, UP, -400.6), { name = "GardenBalustrade", noEndPeds = true })
	PB.balustrade(up, V(G.landX1 + 0.6, UP, -400.6), V(1345.4, UP, -400.6), { name = "GardenBalustrade", noEndPeds = true })
	------------------------------------------------ retaining wall, landing, two flights, wall fountain
	local w = HK.model(f, "GardenStair")
	local B = 33
	HK.box(w, "RetainingWall", 1222, B, G.wallZ, 1346, PY - 0.1, -400.6, STONE2, M.Limestone)
	HK.box(w, "WallCoping", 1222, PY - 0.1, G.wallZ - 0.35, 1346, UP - 0.02, G.wallZ, HL.tint(STONE, 0.1), M.Limestone)
	-- rusticated bands and pilasters on the wall face (thin, proud)
	for _, y in ipairs({ LOW + 2.2, LOW + 4.6 }) do HK.box(w, "WallBand", 1222, y, G.wallZ - 0.15, 1346, y + 0.3, G.wallZ, HL.shade(STONE2, 0.06), M.Limestone, { nc = true }) end
	for _, x in ipairs({ 1224, 1238.6, 1250, 1310, 1321.4, 1336, 1344 }) do
		local inside = x > 1241 and x < 1319 -- on the lower terrace: stands on the gravel
		HK.box(w, "WallPilaster", x - 0.7, inside and LOW or B, G.wallZ - 0.4, x + 0.7, PY - 0.5, G.wallZ - 0.15, STONE, M.Limestone)
	end
	HK.box(w, "Landing", G.landX0, B, G.landZ, G.landX1, UP, G.wallZ, STONE2, M.Limestone)
	HK.box(w, "LandingTop", G.landX0, UP, G.landZ, G.landX1, UP + 0.03, G.wallZ - 0.35, MARBLE, M.Marble, { nc = true })
	for i = 1, 17 do
		local top = UP - 0.5 * i
		HK.box(w, "GardenStep", G.landX0 - i, B, G.landZ, G.landX0 - i + 1, top, G.wallZ, MARBLE, M.Marble)
		HK.box(w, "GardenStep", G.landX1 + i - 1, B, G.landZ, G.landX1 + i, top, G.wallZ, MARBLE, M.Marble)
	end
	-- outer rails down both flights, balustrade round the landing front
	PB.stairRail(w, V(G.landX0 - 16.6, LOW, G.landZ + 0.45), V(G.landX0 - 0.5, UP, G.landZ + 0.45))
	PB.stairRail(w, V(G.landX1 + 16.6, LOW, G.landZ + 0.45), V(G.landX1 + 0.5, UP, G.landZ + 0.45))
	PB.balustrade(w, V(G.landX0 + 0.2, UP, G.landZ + 0.6), V(G.landX1 - 0.2, UP, G.landZ + 0.6), { name = "LandingBalustrade", noEndPeds = true })
	-- wall fountain under the landing: a shell niche, a spout, a stream into a basin
	local fz = G.landZ
	HK.box(w, "FountainNiche", 1277.5, LOW + 2.4, fz - 0.12, 1282.5, LOW + 6.6, fz, HL.shade(STONE2, 0.15), M.Limestone, { nc = true })
	-- a scallop shell over the spout: a half disc with ribs fanning out from its hinge
	local shellC = CFrame.new(1280, LOW + 5.4, fz - 0.2)
	P(w, "FountainShell", V(0.2, 3.6, 3.6), shellC * CFrame.Angles(0, math.rad(90), 0), HL.tint(STONE, 0.15), M.Limestone, { nc = true, shape = Enum.PartType.Cylinder })
	HK.box(w, "FountainShellCut", 1277.9, LOW + 3.55, fz - 0.33, 1282.1, LOW + 5.35, fz - 0.12, HL.shade(STONE2, 0.15), M.Limestone, { nc = true })
	for k = 0, 6 do
		local ang = math.rad(-75 + k * 25)
		P(w, "FountainShellRib", V(0.16, 1.7, 0.12), shellC * CFrame.Angles(0, 0, ang) * CFrame.new(0, 0.85, -0.13), HL.tint(STONE, 0.25), M.Limestone, { nc = true })
	end
	P(w, "FountainSpout", V(0.5, 0.5, 0.9), CFrame.new(1280, LOW + 4.6, fz - 0.45), GOLD, M.Metal, { nc = true })
	P(w, "FountainStream", V(0.35, 3.2, 0.12), CFrame.new(1280, LOW + 2.95, fz - 0.95), Color3.fromRGB(190, 225, 240), M.Glass, { t = 0.35, nc = true })
	HK.box(w, "FountainBasin", 1276.5, LOW - 0.12, fz - 2.8, 1283.5, LOW + 1.4, fz, STONE, M.Limestone)
	HK.box(w, "FountainWater", 1277.1, LOW + 1.4, fz - 2.2, 1282.9, LOW + 1.43, fz - 0.05, Color3.fromRGB(80, 132, 140), M.Glass, { t = 0.2, refl = 0.3, nc = true })
	HK.box(w, "FountainLip", 1276.3, LOW + 1.4, fz - 3.0, 1283.7, LOW + 1.7, fz - 2.6, HL.tint(STONE, 0.12), M.Limestone)
	local spr = jet(w, V(1280, LOW + 1.43, fz - 1.6), 1.2)
	------------------------------------------------ lower terrace
	local lo = HK.model(f, "LowerTerrace")
	local beds = { { 1244, 1276.5, -421.5, -410.5 }, { 1283.5, 1316, -421.5, -410.5 }, { 1244, 1272, -439.5, -426.5 }, { 1288, 1316, -439.5, -426.5 } }
	local gHoles = { { 1276.3, 1283.7, G.landZ - 3.0, G.landZ }, { G.landX0 - 17, G.landX1 + 17, G.landZ, G.wallZ } } -- the fountain basin; the flights + landing
	for _, b in ipairs(beds) do table.insert(gHoles, { b[1], b[2], b[3], b[4] }) end
	table.insert(gHoles, { 1273, 1287, -443, -429 }) -- the temple's round steps
	for _, b in ipairs(rectMinus(1241.2, 1318.8, -442.85, G.wallZ, gHoles)) do HK.box(lo, "GardenGravel", b[1], LOW - 0.3, b[3], b[2], LOW, b[4], Color3.fromRGB(204, 192, 168), M.Pebble) end
	for i, b in ipairs(beds) do parterre(lo, b[1], b[2], b[3], b[4], i * 7) end
	temple(lo, 1280, -436)
	-- balustrades round the lower terrace's three open sides
	PB.balustrade(lo, V(1240.6, LOW, G.wallZ - 1.0), V(1240.6, LOW, -443.4), { name = "GardenBalustrade" })
	PB.balustrade(lo, V(1319.4, LOW, G.wallZ - 1.0), V(1319.4, LOW, -443.4), { name = "GardenBalustrade" })
	PB.balustrade(lo, V(1240.6, LOW, -443.4), V(1319.4, LOW, -443.4), { name = "GardenBalustrade", noEndPeds = true })
	-- benches: two against the wall (looking at the gardens), four along the south walk (looking back at the palace)
	for _, x in ipairs({ 1247, 1313 }) do stoneBench(lo, PB.at(x, LOW, -402.6, "-z"), 3.6) end
	for _, x in ipairs({ 1251, 1264, 1296, 1309 }) do stoneBench(lo, PB.at(x, LOW, -441.6, "+z"), 3.6) end
	-- lanterns at the walk corners and along the axis
	for _, p in ipairs({ { 1243, -409 }, { 1317, -409 }, { 1243, -424 }, { 1317, -424 }, { 1275.4, -424.6 }, { 1284.6, -424.6 } }) do HL.lantern(lo, CFrame.new(p[1], LOW, p[2]), 5) end
	-- cypresses: a pair flanking the temple and the two outer corners
	for _, p in ipairs({ { 1243.2, -441.4 }, { 1316.8, -441.4 }, { 1271.6, -441.4 }, { 1288.4, -441.4 } }) do PB.cypress(lo, V(p[1], LOW, p[2]), 13) end
	------------------------------------------------ stone retaining walls round both terraces' open sides
	-- (grass on a steep bank shows as bare dirt): the ground outside is cut back to a low shelf, so a stone wall
	-- shows under each balustrade and the banks below are gentle and green
	local rw = HK.model(f, "TerraceWalls")
	T:FillBlock(CFrame.new(1280, 40, -449), V(96, 14, 9.2), M.Air) -- south of the lower terrace: down to 33
	for _, x in ipairs({ 1232.5, 1327.5 }) do T:FillBlock(CFrame.new(x, 42, -425), V(15, 14, 48), M.Air) end -- its sides: down to 35
	for _, x in ipairs({ 1216, 1352 }) do T:FillBlock(CFrame.new(x, 47, -389), V(9.2, 14, 26), M.Air) end -- the upper terrace's sides: down to 40
	local WC = HL.shade(STONE2, 0.03)
	local function rwall(x0, z0, x1, z1, y0, y1)
		HK.box(rw, "TerraceWall", x0, y0, z0, x1, y1, z1, WC, M.Limestone)
		-- rusticated joints: thin darker bands on the outer face every 1.6 up
		local alongX = math.abs(x1 - x0) > math.abs(z1 - z0)
		for y = y0 + 1.6, y1 - 0.8, 1.6 do
			if alongX then HK.box(rw, "WallJoint", x0, y, z0 - 0.08, x1, y + 0.12, z0, HL.shade(WC, 0.12), M.Limestone, { nc = true })
			else
				local xo = (x0 < 1280) and x0 - 0.08 or x1
				HK.box(rw, "WallJoint", xo, y, z0, xo + 0.08, y + 0.12, z1, HL.shade(WC, 0.12), M.Limestone, { nc = true })
			end
		end
	end
	rwall(1239.4, -444.4, 1320.6, -442.85, 30, LOW - 0.02)
	rwall(1239.4, -442.85, 1241.2, G.wallZ, 31, LOW - 0.02)
	rwall(1318.8, -442.85, 1320.6, G.wallZ, 31, LOW - 0.02)
	rwall(1220.6, G.wallZ, 1222, -377.05, 36, PY - 0.1)
	rwall(1346, G.wallZ, 1347.4, -377.05, 36, PY - 0.1)
	------------------------------------------------ planting on the banks round the gardens
	-- the banks were the hills' bare-dirt slope look: grass now, with shrubs and a few cypresses; under the paving,
	-- gravel and beds the ground is plain earth (grass blades poked up through the parts)
	local function reg(x0, y0, z0, x1, y1, z1) return Region3.new(V(x0, y0, z0), V(x1, y1, z1)):ExpandToGrid(4) end
	for _, mat in ipairs({ M.Ground, M.Mud, M.Sand, M.Sandstone, M.Rock }) do T:ReplaceMaterial(reg(1192, 10, -480, 1368, 49, -399), 4, mat, M.Grass) end
	for _, mat in ipairs({ M.Grass, M.LeafyGrass }) do
		T:ReplaceMaterial(reg(1240, 30, -444, 1320, 45, -400), 4, mat, M.Ground)
		T:ReplaceMaterial(reg(1220, 44, -400, 1348, 53, -376), 4, mat, M.Ground)
	end
	local banks = HK.model(f, "Banks")
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { workspace.Terrain }
	local rng = Random.new(41)
	local placed = 0
	for i = 1, 400 do
		if placed >= 46 then break end
		local x, z = rng:NextNumber(1200, 1360), rng:NextNumber(-472, -398)
		local inGarden = x > 1236 and x < 1324 and z > -448 and z < -398
		local nearWall = z > -404
		if not inGarden and not nearWall then
			local h = workspace:Raycast(V(x, 90, z), V(0, -120, 0), rp)
			if h and h.Normal.Y > 0.72 and h.Position.Y < 47 then
				placed += 1
				if placed % 8 == 0 then
					PB.cypress(banks, h.Position - V(0, 0.3, 0), rng:NextNumber(10, 14))
				else
					local m = HK.model(banks, "Shrub")
					local base = h.Position
					for k = 1, 3 do
						local d = rng:NextNumber(1.6, 2.6)
						HL.ball(m, "ShrubLeaf", d, CFrame.new(base + V(rng:NextNumber(-1, 1), d * 0.35, rng:NextNumber(-1, 1))), HL.tint(Color3.fromRGB(58, 98, 52), rng:NextNumber(-0.08, 0.08)), M.Grass, { nc = true })
					end
					if rng:NextNumber() < 0.35 then HL.ball(m, "ShrubFlower", 0.6, CFrame.new(base + V(0, 1.7, 0)), Color3.fromRGB(230, 110, 160), M.SmoothPlastic, { nc = true }) end
				end
			end
		end
	end
	return f
end

function PB.build()
	PB._bare = {}
	local house = HH.root("PalazzoBianco")
	PB.gate(house)
	PB.forecourt(house)
	PB.approach(house)
	PB.coach(house)
	PB.palace(house)
	PB.drive(house)
	PB.groundFix(house)
	if PB.gardens then PB.gardens(house) end
	PB.poolWater()
	return house
end

return PB
