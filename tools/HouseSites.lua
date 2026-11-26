-- HouseSites (round 43): move a Highcrest house to a new spot, level its plot and give it a smooth drive to the road.
-- A house module still builds in its own "design" coordinates (where it first stood); HS.place then moves the whole
-- model with one rigid transform T (rotation in steps of 90 + a shift, also up/down). Terrain for the new plot is
-- written by RichHills (natural hills + roads) with extra shapes: pads (flat plots with banks) and drives.
local HS = {}
local V = Vector3.new
local M = Enum.Material
local DT = game.ServerStorage.DevTools
local function ss(a, b, x) local t = math.clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t) end
HS.ss = ss

local function req(n) local c = DT[n]:Clone(); c.Parent = game.ServerStorage; local m = require(c); c:Destroy(); return m end
HS.req = req
-- the shared kits (fresh copies)
function HS.libs()
	local HK, HL, HH, PB, VS, KH = req("HighcrestKit"), req("HighcrestLux"), req("HighcrestHouses"), req("PalazzoBianco"), req("VillaSerena"), req("KoiHouse")
	PB.init(HK, HL, HH); VS.init(HK, HL, HH, PB); KH.init(HK, HL, PB, VS, HH)
	HS.L = { HK = HK, HL = HL, HH = HH, PB = PB, VS = VS, KH = KH }
	return HS.L
end

---------------------------------------------------------------------------------------------- moving
-- design point dc goes to world point wc, turned rot degrees about the vertical (+90: design +x -> world -z)
function HS.frame(dc, wc, rot) return CFrame.new(wc) * CFrame.Angles(0, math.rad(rot), 0) * CFrame.new(-dc) end
function HS.place(model, T)
	model:PivotTo(T * model:GetPivot())
	for _, d in ipairs(model:GetDescendants()) do
		for k, v in pairs(d:GetAttributes()) do
			if typeof(v) == "CFrame" then d:SetAttribute(k, T * v) end
		end
	end
	model:SetAttribute("PadY", T.Position.Y)
	HS.autoNoGrass(model, T.Position.Y)
end
-- no grass blades through anything flat lying on the pad (courts, decks, floors, plinths, paths, pool decks): the
-- terrain cells whose centres are under such a part become bare ground
function HS.autoNoGrass(model, py)
	-- round 43c: cells (4 x 4) touched by anything flat lying on the ground become bare Ground (hidden under it); the
	-- ring of cells round them becomes LeafyGrass (green but no blades), so no grass blade leans in over paving,
	-- decks or pool edges; steep bare dirt banks round the plot turn green (Grass)
	local T0 = workspace.Terrain
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { T0 }
	local under, ys = {}, {}
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.9 and p.CanCollide ~= false or (p:IsA("BasePart") and p.Name:match("Water")) then
			local cf, sz = p.CFrame, p.Size
			local hx = math.abs(cf.RightVector.X * sz.X) + math.abs(cf.UpVector.X * sz.Y) + math.abs(cf.LookVector.X * sz.Z)
			local hy = math.abs(cf.RightVector.Y * sz.X) + math.abs(cf.UpVector.Y * sz.Y) + math.abs(cf.LookVector.Y * sz.Z)
			local hz = math.abs(cf.RightVector.Z * sz.X) + math.abs(cf.UpVector.Z * sz.Y) + math.abs(cf.LookVector.Z * sz.Z)
			if hx > 1.5 and hz > 1.5 and hy < 6 then
				local bot = cf.Position.Y - hy / 2
				local g = workspace:Raycast(V(cf.Position.X, bot + 4, cf.Position.Z), V(0, -12, 0), rp)
				if g and math.abs(g.Position.Y - bot) < 2.5 then
					local x0, x1 = cf.Position.X - hx / 2, cf.Position.X + hx / 2
					local z0, z1 = cf.Position.Z - hz / 2, cf.Position.Z + hz / 2
					for cx = math.floor(x0 / 4) * 4, x1 - 0.8, 4 do
						for cz = math.floor(z0 / 4) * 4, z1 - 0.8, 4 do
							local ox = math.min(cx + 4, x1) - math.max(cx, x0)
							local oz = math.min(cz + 4, z1) - math.max(cz, z0)
							if ox > 0.8 and oz > 0.8 then
								local k = cx .. "," .. cz
								under[k] = { cx, cz }; ys[k] = math.min(ys[k] or 1e9, bot)
							end
						end
					end
				end
			end
		end
	end
	local function region(cx, cz, y) local y0 = math.floor((y - 9) / 4) * 4; return Region3.new(V(cx, y0, cz), V(cx + 4, y0 + 16, cz + 4)) end
	-- green banks round the plot (before anything else, so the ring and the under-cells win)
	local cf, sz = model:GetBoundingBox()
	local bx0, bx1 = math.floor((cf.X - sz.X / 2 - 24) / 4) * 4, cf.X + sz.X / 2 + 24
	local bz0, bz1 = math.floor((cf.Z - sz.Z / 2 - 24) / 4) * 4, cf.Z + sz.Z / 2 + 24
	local y0 = math.floor(((py or cf.Y) - 40) / 4) * 4
	for cx = bx0, bx1, 16 do
		for cz = bz0, bz1, 16 do
			local r = Region3.new(V(cx, y0, cz), V(cx + 16, y0 + 80, cz + 16))
			for _, m in ipairs({ M.Ground, M.Sandstone, M.Rock, M.Mud, M.Slate }) do T0:ReplaceMaterial(r, 4, m, M.Grass) end
		end
	end
	-- inside the plot: tidy lawn (LeafyGrass has no tall blades)
	local site = model:FindFirstChild("Site")
	local scf, ssz = (site or model):GetBoundingBox()
	local ix0, ix1 = math.floor((scf.X - ssz.X / 2) / 4) * 4, scf.X + ssz.X / 2
	local iz0, iz1 = math.floor((scf.Z - ssz.Z / 2) / 4) * 4, scf.Z + ssz.Z / 2
	for cx = ix0, ix1, 16 do
		for cz = iz0, iz1, 16 do
			T0:ReplaceMaterial(Region3.new(V(cx, y0, cz), V(math.min(cx + 16, math.ceil(ix1 / 4) * 4), y0 + 80, math.min(cz + 16, math.ceil(iz1 / 4) * 4))), 4, M.Grass, M.LeafyGrass)
		end
	end
	for k, c in pairs(under) do
		for dx = -4, 4, 4 do
			for dz = -4, 4, 4 do
				local k2 = (c[1] + dx) .. "," .. (c[2] + dz)
				if not under[k2] then
					local r = region(c[1] + dx, c[2] + dz, ys[k])
					T0:ReplaceMaterial(r, 4, M.Grass, M.LeafyGrass)
				end
			end
		end
	end
	for k, c in pairs(under) do
		local r = region(c[1], c[2], ys[k])
		T0:ReplaceMaterial(r, 4, M.Grass, M.Ground)
		T0:ReplaceMaterial(r, 4, M.LeafyGrass, M.Ground)
	end
end
local function terrainParams() local r = RaycastParams.new(); r.FilterType = Enum.RaycastFilterType.Include; r.FilterDescendantsInstances = { workspace.Terrain }; return r end
-- the ground under a design point, as a design height (raycast at the world spot)
function HS.groundFn(T)
	local rp = terrainParams()
	return function(x, z)
		local w = T * V(x, 0, z)
		local h = workspace:Raycast(V(w.X, 300, w.Z), V(0, -420, 0), rp)
		local wy = h and h.Position.Y or 0
		return (T:Inverse() * V(w.X, wy, w.Z)).Y
	end
end
-- a design rectangle -> world rectangle (axis-aligned: rot is a multiple of 90)
function HS.rect(T, x0, x1, z0, z1)
	local a, b = T * V(x0, 0, z0), T * V(x1, 0, z1)
	return math.min(a.X, b.X), math.max(a.X, b.X), math.min(a.Z, b.Z), math.max(a.Z, b.Z)
end

---------------------------------------------------------------------------------------------- terrain shapes
-- pads: { kind = "pad", x0, x1, z0, z1, y (floor/paving top), soft = material inside or nil }
-- drives: { kind = "drive", pts = { Vector3 (with heights) }, w }
HS.SHAPES = {}
local function bank(h, t, dd, b0, b1)
	local hc = math.clamp(h, t - dd * 1.1, t + dd * 0.9)
	return hc + (h - hc) * ss(b0, b1, dd)
end
local function polyNear(pts, x, z)
	local best, bs, by, cum = nil, 0, 0, 0
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local ab = V(b.X - a.X, 0, b.Z - a.Z)
		local L = ab.Magnitude
		if L > 1e-4 then
			local t = math.clamp((V(x - a.X, 0, z - a.Z)):Dot(ab) / (L * L), 0, 1)
			local q = V(a.X + ab.X * t, 0, a.Z + ab.Z * t)
			local d = (V(x, 0, z) - q).Magnitude
			if not best or d < best then best = d; bs = cum + L * t; by = a.Y + (b.Y - a.Y) * t end
			cum += L
		end
	end
	return best, bs, by
end
HS.polyNear = polyNear
function HS.shapeH(x, z, h)
	for _, s in ipairs(HS.SHAPES) do
		if s.kind == "drive" and x > s.bx0 and x < s.bx1 and z > s.bz0 and z < s.bz1 then
			local d, sd, y = polyNear(s.pts, x, z)
			local hw = s.w / 2 + 1.5 + (sd < 8 and 6 * (1 - sd / 8) or 0) -- (wider at the road: the bell-mouth)
			local dd = math.max(0, d - hw)
			local t = y - (s.depth or 3.05) -- (round 44: `depth` per drive; 2.6 on flat ground, where 3.05 left a ditch down to the base plate) (the drawn terrain can sit ~0.6 above what a raycast reports: keep it well under the paving)
			h = dd == 0 and t or bank(h, t, dd, s.b0 or 10, s.b1 or 24)
		end
	end
	for _, s in ipairs(HS.SHAPES) do
		if s.kind == "pad" and x > s.x0 - 44 and x < s.x1 + 44 and z > s.z0 - 44 and z < s.z1 + 44 then
			local dx = math.max(s.x0 - x, 0, x - s.x1)
			local dz = math.max(s.z0 - z, 0, z - s.z1)
			local dd = math.sqrt(dx * dx + dz * dz)
			local t = s.y - 2.25
			h = dd == 0 and t or bank(h, t, dd, s.b0 or 16, s.b1 or 40)
		end
	end
	for k = #HS.SHAPES, 1, -1 do
		local s = HS.SHAPES[k]
		if s.kind == "pad" and x >= s.x0 and x <= s.x1 and z >= s.z0 and z <= s.z1 then return s.y - 2.25 end
	end
	return h
end
function HS.addShape(s)
	if s.kind == "drive" then
		s.bx0, s.bx1, s.bz0, s.bz1 = 1e9, -1e9, 1e9, -1e9
		for _, p in ipairs(s.pts) do s.bx0 = math.min(s.bx0, p.X - 40); s.bx1 = math.max(s.bx1, p.X + 40); s.bz0 = math.min(s.bz0, p.Z - 40); s.bz1 = math.max(s.bz1, p.Z + 40) end
	end
	for i = #HS.SHAPES, 1, -1 do if HS.SHAPES[i].name == s.name then table.remove(HS.SHAPES, i) end end
	table.insert(HS.SHAPES, s)
end
-- RichHills with the roads prepared and the shapes hooked into its ground (cached for the session)
function HS.rich()
	if _G.HS_RH then return _G.HS_RH end
	local RH = req("RichHills")
	RH.buildHwGrid()
	RH.roads()
	RH._prep = false
	local base = RH.hBase
	RH.hBase = function(x, z, forRoads)
		local h = base(x, z, forRoads)
		if forRoads then return h end
		return HS.shapeH(x, z, h)
	end
	_G.HS_RH = RH
	return RH
end
-- rewrite the terrain in a world rectangle (natural hills + roads + shapes); writes 64-stud tiles
function HS.writeTerrain(x0, z0, x1, z1)
	local RH = HS.rich()
	x0, z0 = math.floor(x0 / 4) * 4, math.floor(z0 / 4) * 4
	x1, z1 = math.ceil(x1 / 4) * 4, math.ceil(z1 / 4) * 4
	local n = 0
	for cx = x0, x1 - 1, 64 do
		for cz = z0, z1 - 1, 64 do
			RH.writeChunk(cx, cz, 64)
			n += 1
			task.wait()
		end
	end
	HS.regrass(x0, z0, x0 + math.ceil((x1 - x0) / 64) * 64, z0 + math.ceil((z1 - z0) / 64) * 64)
	return n
end
-- after terrain is rewritten: bare ground back under every house's paving and drives, pools refilled
function HS.regrass(x0, z0, x1, z1)
	local houses = workspace:FindFirstChild("Highcrest") and workspace.Highcrest:FindFirstChild("Houses")
	if houses then
		for _, h in ipairs(houses:GetChildren()) do
			local py = h:GetAttribute("PadY")
			if py and h:IsA("Model") then
				local cf, sz = h:GetBoundingBox()
				if cf.X + sz.X / 2 > x0 and cf.X - sz.X / 2 < x1 and cf.Z + sz.Z / 2 > z0 and cf.Z - sz.Z / 2 < z1 then
					HS.autoNoGrass(h, py)
					for _, dm in ipairs(h:GetDescendants()) do
						if dm:IsA("Model") and dm.Name == "Drive" and dm:GetAttribute("NoGrass") then HS.driveNoGrassStr(dm:GetAttribute("NoGrass")) end
					end
					task.wait()
				end
			end
		end
	end
	local bk = game.ServerStorage:FindFirstChild("HighcrestBackup")
	local cv = bk and bk:FindFirstChild("Carves43")
	if cv then
		for _, v in ipairs(cv:GetChildren()) do
			local p, sz = v.Value.Position, v:GetAttribute("Size")
			if sz and p.X + sz.Magnitude > x0 and p.X - sz.Magnitude < x1 and p.Z + sz.Magnitude > z0 and p.Z - sz.Magnitude < z1 then HS.carve(v.Name, v.Value, sz, true) end
		end
	end
	local pf = bk and bk:FindFirstChild("Pools43")
	if pf then
		for _, v in ipairs(pf:GetChildren()) do
			local t = string.split(v.Value, ",")
			local a = {}
			for i, q in ipairs(t) do a[i] = tonumber(q) end
			if a[2] > x0 and a[1] < x1 and a[4] > z0 and a[3] < z1 then HS.pool(a[1], a[2], a[3], a[4], a[5], a[6], true) end
		end
	end
end
-- re-press the roads that pass through a rectangle (exact asphalt surface)
function HS.pressRoads(x0, z0, x1, z1)
	local RH = HS.rich()
	local MR = RH.MR
	local hit = {}
	for _, name in ipairs(MR.order) do
		local r = MR.roads[name]
		r.model = r.model or workspace.Roads.Mountains:FindFirstChild(name)
		for _, s in ipairs(r.S or {}) do
			if s.pos.X > x0 - 30 and s.pos.X < x1 + 30 and s.pos.Z > z0 - 30 and s.pos.Z < z1 + 30 then hit[name] = true; break end
		end
	end
	-- the same order as RichHills' own finish: branches first, the crest road again (the suites road joins it), and the
	-- through roads last, so at every junction the road being joined wins (a branch pressed last leaves a steep ridge)
	local done = {}
	for _, name in ipairs(MR.order) do if hit[name] and not MR.roads[name].through then MR.pressRoad(name); table.insert(done, name); task.wait() end end
	if hit["Rich_CrestRoad"] or hit["Rich_SuitesRoad"] then MR.pressRoad("Rich_CrestRoad"); task.wait() end
	for _, name in ipairs(MR.order) do if hit[name] and MR.roads[name].through then MR.pressRoad(name); table.insert(done, name); task.wait() end end
	local T = workspace.Terrain
	for _, p in ipairs(RH.PADS or {}) do
		if p.x > x0 - 40 and p.x < x1 + 40 and p.z > z0 - 40 and p.z < z1 + 40 then
			T:FillCylinder(CFrame.new(p.x, p.y + 4.5, p.z), 9, p.r, Enum.Material.Air)
			T:FillCylinder(CFrame.new(p.x, p.y - 5, p.z), 6, p.r, Enum.Material.Asphalt)
		end
	end
	return done
end
-- terrain water in a world rectangle: basin dug to `bottom`, water up to `water` (air first: water can't replace solid)
function HS.pool(x0, x1, z0, z1, bottom, water, again)
	local T = workspace.Terrain
	if not again then
		local bk = game.ServerStorage:FindFirstChild("HighcrestBackup")
		local pf = bk:FindFirstChild("Pools43") or Instance.new("Folder")
		pf.Name = "Pools43"; pf.Parent = bk
		local key = string.format("P_%d_%d", math.floor((x0 + x1) / 2), math.floor((z0 + z1) / 2))
		local v = pf:FindFirstChild(key) or Instance.new("StringValue")
		v.Name = key; v.Value = string.format("%.2f,%.2f,%.2f,%.2f,%.2f,%.2f", x0, x1, z0, z1, bottom, water); v.Parent = pf
	end
	local c = CFrame.new((x0 + x1) / 2, (bottom + water + 6) / 2, (z0 + z1) / 2)
	T:FillBlock(c, V(x1 - x0, water + 6 - bottom, z1 - z0), M.Air)
	T:FillBlock(CFrame.new((x0 + x1) / 2, (bottom + water) / 2, (z0 + z1) / 2), V(x1 - x0, water - bottom, z1 - z0), M.Water)
end

---------------------------------------------------------------------------------------------- roads
function HS.roadSegs(road, p, r)
	local out = {}
	local m = workspace.Roads.Mountains:FindFirstChild(road)
	if not m then return out end
	for _, sp in ipairs(m:GetDescendants()) do
		if sp:IsA("BasePart") and sp.Name:match("^Seg_") and (V(sp.Position.X, 0, sp.Position.Z) - V(p.X, 0, p.Z)).Magnitude < (r or 70) then table.insert(out, sp) end
	end
	return out
end
-- nearest road piece to p: its local position of p, the piece
local function lat(segs, p)
	local best, bl, bs
	for _, sp in ipairs(segs) do
		local l = sp.CFrame:PointToObjectSpace(V(p.X, sp.Position.Y, p.Z))
		local over = math.max(0, math.abs(l.Z) - sp.Size.Z / 2)
		local d = over * 10 + math.max(0, math.abs(l.X) - sp.Size.X / 2)
		if not best or d < best then best = d; bl = l; bs = sp end
	end
	return bl, bs
end
HS.lat = lat

---------------------------------------------------------------------------------------------- drives
-- d = { name, road, pts = { Vector3 (x, _, z) ... } from near the road to the gate, yEnd, w }
-- snaps the first point onto the road's edge, sets heights (flat 4 at the road, eased climb, flat 3 at the gate)
HS.FLARE = 3.5 -- how far the drive's apron widens along the road's edge, each side
function HS.prepDrive(d)
	local segs = HS.roadSegs(d.road, d.pts[1], 90)
	d.segs = segs
	local l, sp = lat(segs, d.pts[1])
	local gate = d.pts[#d.pts]
	local lg = sp.CFrame:PointToObjectSpace(V(gate.X, sp.Position.Y, gate.Z))
	local sx = lg.X >= 0 and 1 or -1 -- (the edge on the side the house is on)
	local lz = math.clamp(l.Z, -sp.Size.Z / 2, sp.Size.Z / 2)
	local e = sp.CFrame:PointToWorldSpace(V(sx * sp.Size.X / 2, sp.Size.Y / 2, lz))
	-- round 44b: a drive off a turning circle (its first point lies past the last road piece) starts where the
	-- asphalt really ends along the drive's own line, not at the corner of the road piece
	local freeDir
	if d.freeStart then
		local p1, p2 = d.pts[1], d.pts[2]
		local dirIn = V(p2.X - p1.X, 0, p2.Z - p1.Z).Unit
		local trp = RaycastParams.new(); trp.FilterType = Enum.RaycastFilterType.Include; trp.FilterDescendantsInstances = { workspace.Terrain }
		local seen, last = false, nil
		for s = 0, 40, 0.25 do
			local q = V(p1.X, 0, p1.Z) + dirIn * s
			local h = workspace:Raycast(V(q.X, 300, q.Z), V(0, -400, 0), trp)
			local asph = h and h.Material == Enum.Material.Asphalt
			if asph then seen = true; last = V(q.X, h.Position.Y, q.Z) elseif seen then break end
		end
		if last then e = last - V(0, 0.1, 0); freeDir = dirIn end
	end
	d.y0 = e.Y + 0.1
	d.sp0 = sp
	local pts = { V(e.X, d.y0, e.Z) }
	for i = 2, #d.pts do table.insert(pts, V(d.pts[i].X, 0, d.pts[i].Z)) end
	-- densify to <= 2 studs, then smooth the corners (ends fixed)
	local dense = { pts[1] }
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local n = math.max(1, math.ceil((b - a).Magnitude / 2))
		for k = 1, n do table.insert(dense, a:Lerp(b, k / n)) end
	end
	for _ = 1, d.smooth or 30 do
		local nw = { dense[1] }
		for i = 2, #dense - 1 do nw[i] = (dense[i - 1] + dense[i] * 2 + dense[i + 1]) / 4 end
		nw[#dense] = dense[#dense]
		dense = nw
	end
	-- keep the first 6 studs square to the road edge
	local rn = freeDir or (sp.CFrame.RightVector * V(1, 0, 1)).Unit * sx -- (from the road's edge outwards, towards the house)
	local cum = { 0 }
	for i = 2, #dense do cum[i] = cum[i - 1] + (V(dense[i].X, 0, dense[i].Z) - V(dense[i - 1].X, 0, dense[i - 1].Z)).Magnitude end
	local e0 = V(e.X, 0, e.Z)
	for i = 2, #dense do
		if cum[i] < 6 then
			local q = e0 + rn * cum[i]
			local f = ss(3, 6, cum[i])
			dense[i] = V(q.X + (dense[i].X - q.X) * f, 0, q.Z + (dense[i].Z - q.Z) * f)
		end
	end
	cum = { 0 }
	for i = 2, #dense do cum[i] = cum[i - 1] + (V(dense[i].X, 0, dense[i].Z) - V(dense[i - 1].X, 0, dense[i - 1].Z)).Magnitude end
	-- round 44b: the last studs run straight in along the house's nearest axis (d.endAxes), so the drive's end is
	-- square to the court / gate line (no wedge-shaped gap beside it)
	if d.endAxes and #dense > 4 then
		local tE = V(dense[#dense].X - dense[#dense - 3].X, 0, dense[#dense].Z - dense[#dense - 3].Z).Unit
		local ed, bd = nil, -2
		for _, ax in ipairs(d.endAxes) do local a = V(ax.X, 0, ax.Z).Unit; if a:Dot(tE) > bd then bd = a:Dot(tE); ed = a end end
		local Lr = cum[#cum]
		local SQ = math.min(d.endSq or 10, Lr * 0.4)
		local eN = V(dense[#dense].X, 0, dense[#dense].Z)
		for i = 2, #dense - 1 do
			local back = Lr - cum[i]
			if back < SQ then
				local q = eN - ed * back
				local f = ss(SQ * 0.35, SQ, back)
				dense[i] = V(q.X + (dense[i].X - q.X) * f, 0, q.Z + (dense[i].Z - q.Z) * f)
			end
		end
		d.endDir = ed
		cum = { 0 }
		for i = 2, #dense do cum[i] = cum[i - 1] + (V(dense[i].X, 0, dense[i].Z) - V(dense[i - 1].X, 0, dense[i - 1].Z)).Magnitude end
	end
	local L = cum[#cum]
	d.L = L
	local function yAt(s)
		if s <= 4 then return d.y0 end
		if s >= L - 3 then return d.yEnd end
		return d.y0 + (d.yEnd - d.y0) * ss(4, L - 3, s)
	end
	d.yAt = yAt
	for i = 1, #dense do dense[i] = V(dense[i].X, yAt(cum[i]), dense[i].Z) end
	d.dense, d.cum = dense, cum
	d.grade = math.abs(d.yEnd - d.y0) / math.max(L - 7, 1) * 1.5
	d.rn = rn
	return d
end
function HS.driveShape(d)
	HS.addShape({ kind = "drive", name = d.name .. "Drive", pts = d.dense, w = d.w, depth = d.depth })
end
-- kerbs, lamps and edge lines of the road at the mouth go to a backup folder (edge lines trimmed)
function HS.clearMouth(d)
	local road = workspace.Roads.Mountains:FindFirstChild(d.road)
	if not road then return 0 end
	local bk = game.ServerStorage:FindFirstChild("HighcrestBackup")
	local keep = bk:FindFirstChild(d.name .. "Mouth43") or Instance.new("Folder")
	keep.Name = d.name .. "Mouth43"; keep.Parent = bk
	-- undo an earlier build of this drive (the mouth may have moved)
	for _, grp in ipairs({ "Markings", "Walls", "Kerbs" }) do
		local g = road:FindFirstChild(grp)
		if g then for _, c in ipairs(g:GetChildren()) do if c:GetAttribute("MouthTrim") == d.name then c:Destroy() end end end
	end
	for _, c in ipairs(keep:GetChildren()) do
		local path = c:GetAttribute("FromPath") or ""
		local grp = path:match("%.(%w+)%.[^%.]+$")
		local g = grp and road:FindFirstChild(grp)
		if g then c:SetAttribute("FromPath", nil); c.Parent = g end
	end
	local a = d.dense[1]
	local half = d.w / 2 + 8
	local dir = (d.rn:Cross(V(0, 1, 0))).Unit -- (along the road)
	local n = 0
	for _, grp in ipairs({ "Lamps" }) do
		local g = road:FindFirstChild(grp)
		if g then
			for _, c in ipairs(g:GetChildren()) do
				local p = c:IsA("Model") and c:GetPivot().Position or (c:IsA("BasePart") and c.Position)
				if p then
					local rel = V(p.X - a.X, 0, p.Z - a.Z)
					local along, out = rel:Dot(dir), rel:Dot(d.rn)
					if math.abs(along) < half + (grp == "Lamps" and 3 or 1) and out > -4 and out < 6 then
						c:SetAttribute("FromPath", c:GetFullName()); c.Parent = keep; n += 1
					end
				end
			end
		end
	end
	for _, grpName in ipairs({ "Markings", "Walls", "Kerbs" }) do
	local mk = road:FindFirstChild(grpName)
	local cut = d.w / 2 + HS.FLARE + 0.2
	if mk then
		for _, c in ipairs(mk:GetChildren()) do
			if c:IsA("BasePart") and (c.Name:find("EdgeLine") or grpName ~= "Markings") and (V(c.Position.X, 0, c.Position.Z) - V(a.X, 0, a.Z)).Magnitude < 40 then
				local half = cut
				local pa = c.CFrame * V(0, 0, -c.Size.Z / 2)
				local pb = c.CFrame * V(0, 0, c.Size.Z / 2)
				local function rel(p) return V(p.X - a.X, 0, p.Z - a.Z) end
				local ta, tb = rel(pa):Dot(dir), rel(pb):Dot(dir)
				local latd = math.abs(rel(c.Position):Dot(d.rn))
				if latd < 4 and math.max(ta, tb) > -half and math.min(ta, tb) < half then
					for _, rg in ipairs({ { -1e9, -half }, { half, 1e9 } }) do
						local t0, t1 = math.max(math.min(ta, tb), rg[1]), math.min(math.max(ta, tb), rg[2])
						if t1 - t0 > 0.3 then
							local function at_t(t) return pa:Lerp(pb, (t - ta) / (tb - ta)) end
							local q0, q1 = at_t(t0), at_t(t1)
							local nc = c:Clone()
							nc.Size = V(c.Size.X, c.Size.Y, (q1 - q0).Magnitude)
							nc.CFrame = CFrame.lookAt((q0 + q1) / 2, q1)
							nc:SetAttribute("MouthTrim", d.name)
							nc.Parent = mk
						end
					end
					c:SetAttribute("FromPath", c:GetFullName()); c.Parent = keep; n += 1
				end
			end
		end
	end
	end
	return n
end
-- triangle by its top-face corners, th thick (two wedges)
function HS.tri3(parent, a, b, c, th, color, mat, name)
	local nrm = (b - a):Cross(c - a)
	if nrm.Magnitude < 1e-5 then return end
	nrm = nrm.Unit
	if nrm.Y < 0 then nrm = -nrm end
	a, b, c = a - nrm * th / 2, b - nrm * th / 2, c - nrm * th / 2
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then c, a = a, c elseif acd > bcd and acd > abd then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	if height < 0.01 then return end
	for k = 1, 2 do
		local w = Instance.new("WedgePart")
		w.Anchored = true; w.Name = name or "Paving"; w.Color = color; w.Material = mat; w.TopSurface = 0; w.BottomSurface = 0
		if k == 1 then
			w.Size = V(th, height, math.abs(ab:Dot(back))); w.CFrame = CFrame.fromMatrix((a + b) / 2, right, up, back)
		else
			w.Size = V(th, height, math.abs(ac:Dot(back))); w.CFrame = CFrame.fromMatrix((a + c) / 2, -right, up, -back)
		end
		w.Parent = parent
	end
end
-- the drive's paving (exact joins at every bend), kerbs, and the bell-mouth to the road's edge
-- style = { color, mat, kerb, kerbMat, noKerbEnd = studs at the gate end without kerbs }
function HS.driveNoGrassStr(str)
	local items = string.split(str, ";")
	local w = tonumber(items[1])
	local pts, cum = {}, {}
	for i = 2, #items do
		local t = string.split(items[i], ",")
		table.insert(pts, V(tonumber(t[1]), tonumber(t[2]), tonumber(t[3]))); table.insert(cum, tonumber(t[4]))
	end
	local hw = w / 2 - 0.1
	local bx0, bx1, bz0, bz1 = 1e9, -1e9, 1e9, -1e9
	for _, p in ipairs(pts) do bx0 = math.min(bx0, p.X); bx1 = math.max(bx1, p.X); bz0 = math.min(bz0, p.Z); bz1 = math.max(bz1, p.Z) end
	local T = workspace.Terrain
	for cx = math.floor((bx0 - 12) / 4) * 4, bx1 + 12, 4 do
		for cz = math.floor((bz0 - 12) / 4) * 4, bz1 + 12, 4 do
			local c = V(cx + 2, 0, cz + 2)
			local best, by = 1e9, 0
			for i, p in ipairs(pts) do
				local dd = (V(p.X, 0, p.Z) - c).Magnitude
				local lim = hw + (cum[i] < 7 and (HS.FLARE + 1) * (1 - cum[i] / 7) or 0)
				if dd - lim < best then best = dd - lim; by = p.Y end
			end
			if best <= 0 then
				local y0 = math.floor((by - 8) / 4) * 4
				local r = Region3.new(V(cx, y0, cz), V(cx + 4, y0 + 12, cz + 4))
				T:ReplaceMaterial(r, 4, M.Grass, M.Ground)
				T:ReplaceMaterial(r, 4, M.LeafyGrass, M.Ground)
			elseif best <= 5 then
				local y0 = math.floor((by - 8) / 4) * 4
				T:ReplaceMaterial(Region3.new(V(cx, y0, cz), V(cx + 4, y0 + 12, cz + 4)), 4, M.Grass, M.LeafyGrass)
			end
		end
	end
end
-- terrain under a model's paving pushed down to `gap` below the paving's top (so the road's pressed asphalt and the
-- terrain's smoothing never show through the drive or its apron)
-- the road's own press can leave a pit beside the drive near the road (behind a retaining wall): fill the ground
-- beside the drive's first studs up to just under the drive
function HS.fillBeside(d, pts)
	local T = workspace.Terrain
	local cum = d.cum
	local N = #pts
	for i = 2, N - 1 do
		if cum[i] > 1 and cum[i] < 18 then
			local a, b = pts[i - 1], pts[i + 1]
			local t = V(b.X - a.X, 0, b.Z - a.Z).Unit
			local nrm = V(-t.Z, 0, t.X)
			for _, sgn in ipairs({ -1, 1 }) do
				local c = pts[i] + nrm * sgn * (d.w / 2 + 3.2)
				local l, sp = lat(d.segs, c)
				local onRoad = sp and math.abs(l.X) < sp.Size.X / 2 + 2.5 and math.abs(l.Z) < sp.Size.Z / 2 + 1
				local g = HS.terrTop and HS.terrTop(V(c.X, pts[i].Y + 2, c.Z)) or -1e9
				local top = pts[i].Y - 0.7
				if not onRoad and g < top - 0.3 then
					local h = top - (g - 2)
					local cf = CFrame.lookAt(V(c.X, top - h / 2, c.Z), V(c.X, top - h / 2, c.Z) + t)
					T:FillBlock(cf, V(4.4, h, 2.4), Enum.Material.Ground)
				end
			end
		end
	end
end
function HS.sinkUnder(m, gap)
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include
	local list = {}
	for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") and (p.Name == "DrivePaving" or p.Name == "MouthApron") then table.insert(list, p) end end
	if #list == 0 then return end
	rp.FilterDescendantsInstances = list
	local cf, sz = m:GetBoundingBox()
	local T = workspace.Terrain
	for cx = math.floor((cf.X - sz.X / 2) / 4) * 4, cf.X + sz.X / 2, 4 do
		for cz = math.floor((cf.Z - sz.Z / 2) / 4) * 4, cf.Z + sz.Z / 2, 4 do
			local tops = {}
			for _, o in ipairs({ { 2, 2 }, { 0.6, 0.6 }, { 3.4, 0.6 }, { 0.6, 3.4 }, { 3.4, 3.4 } }) do
				local h = workspace:Raycast(V(cx + o[1], cf.Y + sz.Y / 2 + 5, cz + o[2]), V(0, -sz.Y - 20, 0), rp)
				if h then table.insert(tops, h.Position.Y) end
			end
			if #tops >= 3 then
				local top = math.huge
				for _, t in ipairs(tops) do top = math.min(top, t) end
				local want = top - gap
				local y0 = math.floor((want - 8) / 4) * 4
				local r = Region3.new(V(cx, y0, cz), V(cx + 4, y0 + 16, cz + 4))
				local mats, occ = T:ReadVoxels(r, 4)
				local changed = false
				for yi = 1, mats.Size.Y do
					local vb = y0 + (yi - 1) * 4
					local o = math.clamp((want - vb) / 4, 0, 1)
					if occ[1][yi][1] > o + 0.01 then
						occ[1][yi][1] = o
						if o == 0 then mats[1][yi][1] = Enum.Material.Air end
						changed = true
					end
				end
				if changed then T:WriteVoxels(r, 4, mats, occ) end
			end
		end
	end
end
function HS.buildDrive(parent, d, style)
	local m = Instance.new("Model"); m.Name = "Drive"; m.Parent = parent
	local P = HS.L.HK.P
	local pts, cum = d.dense, d.cum
	local N = #pts
	local function nrmAt(i)
		local a = pts[math.max(1, i - 1)]
		local b = pts[math.min(N, i + 1)]
		local t = V(b.X - a.X, 0, b.Z - a.Z).Unit
		return V(-t.Z, 0, t.X), t
	end
	-- near the road the visible road surface is pressed terrain: the drive's first studs sit just above whatever
	-- terrain is under them (no asphalt or ground showing through)
	local trp = RaycastParams.new(); trp.FilterType = Enum.RaycastFilterType.Include; trp.FilterDescendantsInstances = { workspace.Terrain }
	local function terrTop(p)
		local h = workspace:Raycast(V(p.X, p.Y + 8, p.Z), V(0, -16, 0), trp)
		return h and h.Position.Y or -1e9
	end
	HS.terrTop = terrTop
	if d.apronAll then return HS.forecourtRamp(m, d, style, terrTop) end
	pts = table.clone(pts)
	for i = 1, N do
		if cum[i] <= 9 then
			local n = nrmAt(i)
			if i == 1 then n = (d.rn:Cross(V(0, 1, 0))).Unit end
			local hi = -1e9
			for _, o in ipairs({ -d.w / 2 - 0.5, -d.w / 4, 0, d.w / 4, d.w / 2 + 0.5 }) do hi = math.max(hi, terrTop(pts[i] + n * o)) end
			local fade = math.clamp((9 - cum[i]) / 3, 0, 1)
			if hi + 0.14 > pts[i].Y then pts[i] = V(pts[i].X, pts[i].Y + (hi + 0.14 - pts[i].Y) * fade, pts[i].Z) end
		end
	end
	local L, R = {}, {}
	for i = 1, N do
		local n = nrmAt(i)
		if i == 1 then n = (d.rn:Cross(V(0, 1, 0))).Unit; local _, t = nrmAt(2); if n:Dot(V(-t.Z, 0, t.X)) < 0 then n = -n end end
		L[i] = pts[i] + n * (d.w / 2)
		R[i] = pts[i] - n * (d.w / 2)
	end
	-- the apron: from the drive k studs in, out to the road's edge, widened HS.FLARE studs either side
	local k = d.apronAll and d.L or math.min(5, d.L * 0.4) -- (apronAll: a court right by the road gets one wide ramp, no drive)
	local ik = 1
	for i = 1, N do if cum[i] <= k + 1e-6 then ik = i end end
	if ik < 2 then ik = 2 end
	k = cum[ik]
	for i = ik, N - 1 do
		HS.tri3(m, L[i], R[i], R[i + 1], 0.6, style.color, style.mat, "DrivePaving")
		HS.tri3(m, L[i], R[i + 1], L[i + 1], 0.6, style.color, style.mat, "DrivePaving")
	end
	for _, side in ipairs({ L, R }) do
		local sgn = side == L and -1 or 1
		for i = 1, N - 1 do
			if cum[i] >= k - 0.01 and cum[i + 1] <= d.L - (style.noKerbEnd or 0) then
				local a, b = side[i], side[i + 1]
				local mid = (a + b) / 2
				local len = (b - a).Magnitude
				if len > 0.05 then
					P(m, "DriveKerb", V(0.6, 0.35, len), CFrame.lookAt(mid, b) * CFrame.new(sgn * 0.3, 0.12, 0), style.kerb, style.kerbMat, { nc = true })
				end
			end
		end
	end
	local segs = d.segs
	local function onEdge(p)
		local l, sp = lat(segs, p)
		local sx = l.X >= 0 and 1 or -1
		local q = sp.CFrame:PointToWorldSpace(V(sx * sp.Size.X / 2, sp.Size.Y / 2, math.clamp(l.Z, -sp.Size.Z / 2, sp.Size.Z / 2)))
		return V(q.X, q.Y + 0.02, q.Z)
	end
	-- the apron (round 44b): a rounded bell-mouth from k studs up the drive out to the road's edge. Its road side
	-- follows the road's edge point by point (bends, cul-de-sacs) and lies just on the road surface you see (pressed
	-- terrain), so there is no lip, notch or twisted corner.
	local FL = d.flare or HS.FLARE
	local ROWS, COLS = 6, 6
	local grid = {}
	local function along(s)
		local j = 1
		while j < N - 1 and cum[j + 1] < s do j += 1 end
		local den = cum[j + 1] - cum[j]
		local f = den > 1e-6 and math.clamp((s - cum[j]) / den, 0, 1) or 0
		local lp, rp2 = L[j]:Lerp(L[j + 1], f), R[j]:Lerp(R[j + 1], f)
		local nrm = V(lp.X - rp2.X, 0, lp.Z - rp2.Z).Unit
		return (lp + rp2) / 2, nrm
	end
	-- where the asphalt you see really ends (pressed terrain; a cul-de-sac's circle reaches past the road pieces):
	-- each column of the apron is walked from the drive towards the road until the ground turns to asphalt
	local trp2 = RaycastParams.new(); trp2.FilterType = Enum.RaycastFilterType.Include; trp2.FilterDescendantsInstances = { workspace.Terrain }
	local function asphaltAt(p)
		local h = workspace:Raycast(V(p.X, p.Y + 8, p.Z), V(0, -18, 0), trp2)
		return h and h.Material == Enum.Material.Asphalt, h and h.Position.Y
	end
	local c0, n0 = along(0)
	local tIn = V(pts[math.min(N, 3)].X - pts[1].X, 0, pts[math.min(N, 3)].Z - pts[1].Z).Unit -- (into the drive)
	local sB = {}
	for ci = 0, COLS do
		local t = -1 + 2 * ci / COLS
		local base = c0 + n0 * (t * (d.w / 2 + FL))
		local found
		for s = k - 0.5, -4, -0.25 do
			local q = base + tIn * s
			if asphaltAt(q) then found = s; break end
		end
		sB[ci] = found and (found - 0.4) or nil
	end
	-- the asphalt's edge is found on the 4-stud voxel grid (ragged, and old pressed bits stick out): one straight edge
	-- through it, moved towards the road just enough (at most 1.5) that the apron reaches the asphalt
	do
		local sx, sy, sxx, sxy, n = 0, 0, 0, 0, 0
		for ci = 0, COLS do if sB[ci] then local t = -1 + 2 * ci / COLS; sx += t; sy += sB[ci]; sxx += t * t; sxy += t * sB[ci]; n += 1 end end
		local a, b = 0, 0
		if n >= 2 then b = (n * sxy - sx * sy) / math.max(n * sxx - sx * sx, 1e-6); a = (sy - b * sx) / n elseif n == 1 then a = sy end
		local extra = 0
		for ci = 0, COLS do if sB[ci] then local t = -1 + 2 * ci / COLS; extra = math.max(extra, (a + b * t) - sB[ci]) end end
		extra = math.min(extra, 1.5)
		for ci = 0, COLS do local t = -1 + 2 * ci / COLS; sB[ci] = math.clamp(a + b * t - extra, -3, k - 0.9) end
	end
	for r = 0, ROWS do
		local s = k * r / ROWS
		local c, nrm = along(s)
		if r == ROWS then c, nrm = (L[ik] + R[ik]) / 2, V(L[ik].X - R[ik].X, 0, L[ik].Z - R[ik].Z).Unit end
		local row = {}
		for ci = 0, COLS do
			local t = -1 + 2 * ci / COLS
			local p
			if r == ROWS then
				p = R[ik]:Lerp(L[ik], (t + 1) / 2) + V(0, -0.01, 0)
			else
				-- rows of this column run from its road end (sB) up to the drive at k
				local s0 = sB[ci] or 0
				local sr = s0 + (k - s0) * r / ROWS
				local u = 1 - r / ROWS
				local hw = d.w / 2 + FL * u * u
				local cc, nn = along(math.max(0, sr))
				if sr < 0 then cc = c0 + tIn * sr; nn = n0 end
				p = cc + nn * (t * hw)
				if r == 0 then
					if not sB[ci] then local e = onEdge(p); p = V(e.X, p.Y, e.Z) end
					local ty = terrTop(V(p.X, p.Y, p.Z))
					p = V(p.X, (ty > -1e8 and ty or p.Y) + 0.05, p.Z)
				end
			end
			row[ci] = p
		end
		grid[r] = row
	end
	for r = 1, ROWS - 1 do
		local g = ss(0, 1, r / ROWS)
		for ci = 0, COLS do
			local p = grid[r][ci]
			grid[r][ci] = V(p.X, grid[0][ci].Y + (grid[ROWS][ci].Y - grid[0][ci].Y) * g, p.Z)
		end
	end
	for r = 0, ROWS - 1 do
		for ci = 0, COLS - 1 do
			local a, b, c2, d2 = grid[r][ci + 1], grid[r][ci], grid[r + 1][ci], grid[r + 1][ci + 1]
			HS.tri3(m, a, b, c2, 0.5, style.color, style.mat, "MouthApron")
			HS.tri3(m, a, c2, d2, 0.5, style.color, style.mat, "MouthApron")
		end
	end
	for _, ci in ipairs({ 0, COLS }) do
		for r = 0, ROWS - 1 do
			local ka, kb = grid[r][ci] + V(0, 0.15, 0), grid[r + 1][ci] + V(0, 0.15, 0)
			local len = (kb - ka).Magnitude
			local mid = (ka + kb) / 2
			local onRoad = asphaltAt(V(mid.X, mid.Y, mid.Z))
			if len > 0.05 and not onRoad then P(m, "MouthKerb", V(0.6, 0.35, len + 0.3), CFrame.lookAt((ka + kb) / 2, kb), style.kerb, style.kerbMat, { nc = true }) end
		end
	end
	d.apronEdge = grid[0]
	-- no grass blades through the paving (kept on the model so a later terrain rewrite can redo it)
	local parts = {}
	for i2, p in ipairs(pts) do table.insert(parts, string.format("%.2f,%.2f,%.2f,%.2f", p.X, p.Y, p.Z, cum[i2])) end
	local str = string.format("%.2f", d.w) .. ";" .. table.concat(parts, ";")
	m:SetAttribute("NoGrass", str)
	HS.driveNoGrassStr(str)
	HS.sinkUnder(m, 0.45)
	HS.capTerrain(d, pts)
	return m
end
-- round 44b: a court right beside the road: one straight ramp, as wide as d.w, from the court's front edge (the
-- drive's last point, square to the house) straight out to where the road's asphalt starts. Kerbs on both sides.
function HS.forecourtRamp(m, d, style, terrTop)
	local P = HS.L.HK.P
	local pts = d.dense
	local N = #pts
	local e = pts[N]
	local out = -(d.endDir or V(pts[N].X - pts[N - 1].X, 0, pts[N].Z - pts[N - 1].Z).Unit) -- (from the court towards the road)
	local side = V(-out.Z, 0, out.X)
	local trp = RaycastParams.new(); trp.FilterType = Enum.RaycastFilterType.Include; trp.FilterDescendantsInstances = { workspace.Terrain }
	local COLS, ROWS = 8, 5
	local grid = {}
	for r = 0, ROWS do grid[r] = {} end
	local lens = {}
	for ci = 0, COLS do
		local t = -1 + 2 * ci / COLS
		local top = V(e.X, d.yEnd, e.Z) + side * (t * d.w / 2)
		local len
		for s = 0.5, 30, 0.25 do
			local q = top + out * s
			local h = workspace:Raycast(V(q.X, q.Y + 20, q.Z), V(0, -40, 0), trp)
			if h and h.Material == Enum.Material.Asphalt then len = s + 0.4; break end
		end
		lens[ci] = len or (d.L or 6)
	end
	-- the asphalt's edge is found on the 4-stud voxel grid (ragged): fit a straight line through it, moved out so the
	-- ramp reaches the asphalt everywhere (it lies on the road surface where it overlaps)
	local sx, sy, sxx, sxy, n = 0, 0, 0, 0, COLS + 1
	for ci = 0, COLS do local t = -1 + 2 * ci / COLS; sx += t; sy += lens[ci]; sxx += t * t; sxy += t * lens[ci] end
	local b = (n * sxy - sx * sy) / math.max(n * sxx - sx * sx, 1e-6)
	local a = (sy - b * sx) / n
	local shift = 0
	for ci = 0, COLS do local t = -1 + 2 * ci / COLS; shift = math.max(shift, lens[ci] - (a + b * t)) end
	for ci = 0, COLS do local t = -1 + 2 * ci / COLS; lens[ci] = a + b * t + shift end
	for ci = 0, COLS do
		local t = -1 + 2 * ci / COLS
		local top = V(e.X, d.yEnd, e.Z) + side * (t * d.w / 2)
		local len = lens[ci]
		local bot = top + out * len
		local ry = terrTop(V(bot.X, top.Y + 4, bot.Z))
		bot = V(bot.X, (ry > -1e8 and ry or d.y0) + 0.05, bot.Z)
		for r = 0, ROWS do
			local f = r / ROWS -- 0 = court edge, 1 = road
			local p = top:Lerp(bot, f)
			local g = ss(0, 1, f)
			local y = top.Y + (bot.Y - top.Y) * g
			-- never under the ground (a road's crowned shoulder can stand above the straight line)
			if r > 0 then local ty = terrTop(V(p.X, y + 4, p.Z)); if ty > -1e8 and ty + 0.06 > y then y = ty + 0.06 end end
			grid[r][ci] = V(p.X, y, p.Z)
		end
	end
	for r = 0, ROWS - 1 do
		for ci = 0, COLS - 1 do
			HS.tri3(m, grid[r][ci], grid[r][ci + 1], grid[r + 1][ci + 1], 0.5, style.color, style.mat, "MouthApron")
			HS.tri3(m, grid[r][ci], grid[r + 1][ci + 1], grid[r + 1][ci], 0.5, style.color, style.mat, "MouthApron")
		end
	end
	-- kerbs on both sides, but only where the ramp crosses ground (none lying out on the road's asphalt)
	for _, ci in ipairs({ 0, COLS }) do
		for r = 0, ROWS - 1 do
			local ka, kb = grid[r][ci] + V(0, 0.15, 0), grid[r + 1][ci] + V(0, 0.15, 0)
			local len = (kb - ka).Magnitude
			local mid = (ka + kb) / 2
			local hh = workspace:Raycast(V(mid.X, mid.Y + 10, mid.Z), V(0, -20, 0), trp)
			local onRoad = hh and hh.Material == Enum.Material.Asphalt
			if len > 0.05 and not onRoad then P(m, "MouthKerb", V(0.6, 0.35, len + 0.3), CFrame.lookAt((ka + kb) / 2, kb) * CFrame.new((ci == 0 and -1 or 1) * 0.3, 0, 0), style.kerb, style.kerbMat, { nc = true }) end
		end
	end
	-- the drive's own mouth point/direction for clearMouth: the ramp's middle at the road
	local parts = {}
	local mid = math.floor(COLS / 2)
	for r = ROWS, 0, -1 do local p = grid[r][mid]; table.insert(parts, string.format("%.2f,%.2f,%.2f,%.2f", p.X, p.Y, p.Z, lens[mid] * (1 - r / ROWS))) end
	local str = string.format("%.2f", d.w) .. ";" .. table.concat(parts, ";")
	m:SetAttribute("NoGrass", str)
	HS.driveNoGrassStr(str)
	HS.sinkUnder(m, 0.45)
	local cp = {}
	for r = ROWS, 0, -1 do table.insert(cp, grid[r][mid]) end
	HS.capTerrain(d, cp)
	return m
end
-- round 44b: no ground standing over a drive. Lowers (never raises) the terrain round the drive so that it stays
-- 0.4 under the paving across the drive, then rises at most 1:1 beside it. Road surfaces are left alone.
function HS.capTerrain(d, pts)
	pts = pts or d.dense
	local T = workspace.Terrain
	local hw = d.w / 2 + 0.6
	local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
	for _, p in ipairs(pts) do x0 = math.min(x0, p.X); x1 = math.max(x1, p.X); z0 = math.min(z0, p.Z); z1 = math.max(z1, p.Z) end
	local pad = hw + 12
	x0, x1 = math.floor((x0 - pad) / 4) * 4, math.ceil((x1 + pad) / 4) * 4
	z0, z1 = math.floor((z0 - pad) / 4) * 4, math.ceil((z1 + pad) / 4) * 4
	local yLo, yHi = 1e9, -1e9
	for _, p in ipairs(pts) do yLo = math.min(yLo, p.Y); yHi = math.max(yHi, p.Y) end
	local y0, y1 = math.floor((yLo - 8) / 4) * 4, math.ceil((yHi + 24) / 4) * 4
	local reg = Region3.new(V(x0, y0, z0), V(x1, y1, z1))
	local mats, occ = T:ReadVoxels(reg, 4)
	local sx, sy, sz = mats.Size.X, mats.Size.Y, mats.Size.Z
	-- road samples: keep the road itself untouched
	local roadPts = {}
	local rd = workspace.Roads.Mountains:FindFirstChild(d.road)
	if rd then for _, sp in ipairs(rd:GetChildren()) do if sp:IsA("BasePart") and sp.Name:match("^Seg_") then table.insert(roadPts, sp) end end end
	local function onRoad(x, z)
		for _, sp in ipairs(roadPts) do
			local l = sp.CFrame:PointToObjectSpace(V(x, sp.Position.Y, z))
			if math.abs(l.X) <= sp.Size.X / 2 + 0.5 and math.abs(l.Z) <= sp.Size.Z / 2 then return true end
		end
		return false
	end
	local changed = 0
	for ix = 1, sx do
		local x = x0 + (ix - 0.5) * 4
		for iz = 1, sz do
			local z = z0 + (iz - 0.5) * 4
			local dist, _, py = polyNear(pts, x, z)
			if dist and dist < hw + 10 and not onRoad(x, z) then
				-- (a 4-stud cell: use its nearest corner for the distance, so the drive's edge is covered)
				local dd = math.max(0, dist - 2.83 - hw)
				local cap = py - 0.4 + dd -- (top of terrain allowed here)
				for iy = 1, sy do
					local cb = y0 + (iy - 1) * 4
					local o = occ[ix][iy][iz]
					if o > 0 then
						local maxO = math.clamp((cap - 2 - cb) / 4, 0, 1) -- (the surface is drawn ~2 above the filled height)
						if o > maxO + 0.01 then
							occ[ix][iy][iz] = maxO
							if maxO <= 0 then mats[ix][iy][iz] = Enum.Material.Air end
							changed += 1
						end
					end
				end
			end
		end
	end
	if changed > 0 then T:WriteVoxels(reg, 4, mats, occ) end
	d.capped = changed
	return changed
end

-- wall-hung flat decor (paintings, mirrors, curtains) can be walked past: no collision (and not an obstacle for the
-- walkability score)
function HS.flatDecor(house)
	for _, d in ipairs(house:GetDescendants()) do
		if d:IsA("Model") and (d.Name == "Art" or d.Name == "Mirror" or d.Name == "Curtain" or d.Name == "TV") then
			for _, p in ipairs(d:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end
		elseif d:IsA("BasePart") and (d.Name == "LightSwitch" or d.Name == "SwitchRocker") then
			d.CanCollide = false
		end
	end
end

-- no grass blades poking through thin paving: grass under a LOCAL rectangle becomes bare ground (the 4-stud
-- terrain cells fully inside the rectangle only, so no brown shows round the edges)
function HS.noGrass(T, lx0, lx1, lz0, lz1, y0, y1)
	local x0, x1, z0, z1 = HS.rect(T, lx0, lx1, lz0, lz1)
	x0, z0 = math.ceil(x0 / 4) * 4, math.ceil(z0 / 4) * 4
	x1, z1 = math.floor(x1 / 4) * 4, math.floor(z1 / 4) * 4
	if x1 <= x0 or z1 <= z0 then return end
	local py = T.Position.Y
	local ya, yb = math.floor((py + (y0 or -8)) / 4) * 4, math.ceil((py + (y1 or 4)) / 4) * 4
	local r = Region3.new(V(x0, ya, z0), V(x1, yb, z1))
	for _, m in ipairs({ M.Grass, M.LeafyGrass }) do workspace.Terrain:ReplaceMaterial(r, 4, m, M.Ground) end
end
-- handles left hanging in the air (a kitchen run's last, narrow cabinet has no door to carry its handle)
function HS.dropLooseHandles(model)
	local op = OverlapParams.new(); op.FilterType = Enum.RaycastFilterType.Exclude
	local n = 0
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and (p.Name == "Handle" or p.Name == "Pull") then
			op.FilterDescendantsInstances = { p }
			local touching = workspace:GetPartBoundsInBox(p.CFrame, p.Size + Vector3.new(0.12, 0.12, 0.12), op)
			if #touching == 0 then p:Destroy(); n += 1 end
		end
	end
	return n
end
-- air inside a building that stands against a higher pad (terrain cells are 4 studs: the high side's cells reach up
-- to 2 studs past the wall); kept in HighcrestBackup.Carves43 so HS.regrass re-applies it after terrain rewrites
function HS.carve(key, cf, size, again)
	workspace.Terrain:FillBlock(cf, size, Enum.Material.Air)
	if again then return end
	local bk = game.ServerStorage:FindFirstChild("HighcrestBackup")
	local f = bk:FindFirstChild("Carves43") or Instance.new("Folder"); f.Name = "Carves43"; f.Parent = bk
	local v = f:FindFirstChild(key) or Instance.new("CFrameValue"); v.Name = key; v.Value = cf; v:SetAttribute("Size", size); v.Parent = f
end
-- round 43c: move a round-41 house (built in old world coordinates) to its map v2 spot: the old builder runs as before
-- (site / shell / rooms, no terrain), then the whole model is moved by T = frame(old centre at pad level -> new spot)
-- cfg = { name, oldC = Vector3 (old centre, y = old pad level), spot = {x, y, z, rot}, pads = {{x0, x1, z0, z1, dy}} in
-- old coords, drive = {road, pts (world), w}, style, remove = {names}, pools = {{x0, x1, z0, z1, bottomRel, waterRel}},
-- carves = {{key, cf (old coords), size}}, fix = function(house) (old coords, before the move), init = function(L) }
function HS.moveOld(X, cfg)
	local L = HS.L
	if cfg.init then cfg.init(L) end
	local S = cfg.spot
	local T = HS.frame(cfg.oldC, V(S.x, S.y, S.z), S.rot)
	X.T = T
	local bx0, bx1, bz0, bz1 = 1e9, -1e9, 1e9, -1e9
	for i, p in ipairs(cfg.pads) do
		local x0, x1, z0, z1 = HS.rect(T, p[1], p[2], p[3], p[4])
		HS.addShape({ kind = "pad", name = cfg.name .. "Pad" .. i, x0 = x0, x1 = x1, z0 = z0, z1 = z1, y = S.y + (p[5] or 0) })
		bx0 = math.min(bx0, x0 - 44); bx1 = math.max(bx1, x1 + 44); bz0 = math.min(bz0, z0 - 44); bz1 = math.max(bz1, z1 + 44)
	end
	local d
	if cfg.drive then
		d = HS.prepDrive({ name = cfg.name, road = cfg.drive.road, pts = cfg.drive.pts, yEnd = S.y + (cfg.drive.dy or 0), w = cfg.drive.w, depth = cfg.drive.depth,
			endAxes = { T.LookVector, -T.LookVector, T.RightVector, -T.RightVector }, freeStart = cfg.drive.freeStart, apronAll = cfg.drive.apronAll, flare = cfg.drive.flare })
		HS.driveShape(d)
		X.drive = d
		for _, p in ipairs(d.dense) do bx0 = math.min(bx0, p.X - 30); bx1 = math.max(bx1, p.X + 30); bz0 = math.min(bz0, p.Z - 30); bz1 = math.max(bz1, p.Z + 30) end
	end
	HS.writeTerrain(bx0, bz0, bx1, bz1)
	HS.pressRoads(bx0, bz0, bx1, bz1)
	for _, p in ipairs(cfg.pools or {}) do
		local x0, x1, z0, z1 = HS.rect(T, p[1], p[2], p[3], p[4])
		HS.pool(x0, x1, z0, z1, S.y + p[5], S.y + p[6])
	end
	local house = L.HH.root(cfg.name)
	for _, step in ipairs({ "site", "shell", "rooms" }) do if X[step] then X[step](house); task.wait() end end
	local rm = {}
	for _, n in ipairs(cfg.remove or {}) do rm[n] = true end
	for _, p in ipairs(house:GetDescendants()) do if rm[p.Name] then p:Destroy() end end
	if cfg.fix then cfg.fix(house) end
	HS.flatDecor(house)
	HS.place(house, T)
	for _, c in ipairs(cfg.carves or {}) do HS.carve(c[1], T * c[2], c[3]) end
	if d then
		HS.clearMouth(d)
		HS.buildDrive(house:FindFirstChild("Site") or house, d, cfg.style)
	end
	HS.dropLooseHandles(house)
	HS.autoNoGrass(house, S.y)
	return house
end
return HS
