-- The Butterfly (Highcrest medium house 4): a mid-century house with a V-shaped butterfly roof on the flat west of
-- the back road. Kidney pool with a stone patio and palms, a flat carport on steel posts, a breeze-block screen wall,
-- stacked-stone fireplace wall, teak and orange-and-teal interiors. Round 41.
local BF = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, KH, P
function BF.init(hk, hl, pb, vs, kh, hh) HK = hk; HL = hl; PB = pb; VS = vs; KH = kh; BF.HH = hh; P = hk.P end

BF.G = 3.4
BF.PL = 4.0 -- house floor
BF.PLOT = { x0 = 1172, x1 = 1226, z0 = 84, z1 = 136 }
BF.H = { x0 = 1176, x1 = 1222, z0 = 104, z1 = 124 }
BF.POOL = { x0 = 1176, x1 = 1200, z0 = 88, z1 = 100, water = 2.9 }

local WHITE = Color3.fromRGB(242, 240, 232)
local TEAK = Color3.fromRGB(150, 92, 52)
local STONEC = Color3.fromRGB(150, 138, 120)
local TRAV = Color3.fromRGB(226, 214, 190)
local ORANGE = Color3.fromRGB(222, 112, 44)
local TEAL = Color3.fromRGB(40, 128, 128)
local MUSTARD = Color3.fromRGB(214, 168, 56)
local STEEL = Color3.fromRGB(60, 62, 66)
local HEDGE = Color3.fromRGB(60, 102, 52)
local LINEN = Color3.fromRGB(238, 230, 214)
local GOLD = Color3.fromRGB(201, 164, 92)
local ROOFC = Color3.fromRGB(224, 222, 214)

local function box(...) return VS.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function rod(parent, name, a, b, d, color, mat, o)
	local oo = { shape = Enum.PartType.Cylinder }
	for k, v in pairs(o or {}) do if k ~= "shape" then oo[k] = v end end
	return P(parent, name, V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), color, mat, oo)
end
local function inKidney(x, z)
	return ((x - 1183) ^ 2 + (z - 94.5) ^ 2 <= 25) or ((x - 1193.5) ^ 2 + (z - 94) ^ 2 <= 16) or (x >= 1186 and x <= 1191 and z >= 91.4 and z <= 97.2)
end
BF.inKidney = inKidney

---------------------------------------------------------------------------------------------- terrain: level the plot + the pool water
function BF.terrain()
	local T = workspace.Terrain
	local p = BF.PLOT
	local reg = Region3.new(V(1168, -8, 80), V(1244, 20, 140))
	local mats, occ = T:ReadVoxels(reg, 4)
	local sx, sy, sz = mats.Size.X, mats.Size.Y, mats.Size.Z
	local q = BF.POOL
	for i = 1, sx do
		local x = 1168 + (i - 0.5) * 4
		for k = 1, sz do
			local z = 80 + (k - 0.5) * 4
			local inPlot = x > p.x0 and x < p.x1 and z > p.z0 and z < p.z1
			local mouth = x > p.x1 - 2 and x < 1240 and z > 88 and z < 100
			local ring = (not inPlot and not mouth) and ((z > p.z0 - 4 and z < p.z0 and x > 1200 and x < p.x1 + 4) or (x > p.x1 and x < p.x1 + 4 and z > p.z0 - 4 and z < p.z1))
			if ring then
				for j = 1, sy do if occ[i][j][k] > 0 and mats[i][j][k] ~= M.Water then mats[i][j][k] = M.Ground end end
			end
			if inPlot or mouth then
				local pool = x > q.x0 and x < q.x1 and z > q.z0 and z < q.z1
				local lawn = inPlot and not pool and (x < 1222 and z > 128) -- (the lawn behind / beside the house)
				for j = 1, sy do
					local yb = -8 + (j - 1) * 4
					if pool then
						if yb < -4 then mats[i][j][k] = M.Ground; occ[i][j][k] = 1
						else mats[i][j][k] = M.Air; occ[i][j][k] = 0 end -- (water goes in on a second pass: it won't replace solid)
					else
						local t = BF.G - 2.3
						local o = math.clamp((t - yb) / 4, 0, 1)
						mats[i][j][k] = o > 0 and (lawn and M.Grass or M.Ground) or M.Air
						occ[i][j][k] = o
					end
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
	-- the pool water, one cell past the basin under the paving so its surface stays flat
	local wr = Region3.new(V(q.x0, -4, q.z0), V(q.x1, 4, q.z1))
	local wm, wo = T:ReadVoxels(wr, 4)
	for i = 1, wm.Size.X do for k = 1, wm.Size.Z do
		wm[i][1][k] = M.Water; wo[i][1][k] = 1
		wm[i][2][k] = M.Water; wo[i][2][k] = math.clamp(q.water / 4, 0, 1)
	end end
	T:WriteVoxels(wr, 4, wm, wo)
end
function BF.clearKerb()
	local bk = game.ServerStorage:FindFirstChild("HighcrestBackup")
	local keep = bk:FindFirstChild("ButterflyKerb") or Instance.new("Folder")
	keep.Name = "ButterflyKerb"; keep.Parent = bk
	for _, d in ipairs(workspace:GetPartBoundsInBox(CFrame.new(1238, 4, 93), V(12, 8, 12))) do
		if d:GetFullName():find("Rich_BackRoad") and d.Name == "Kerb" then d:SetAttribute("From", d.Parent:GetFullName()); d.Parent = keep end
	end
end

---------------------------------------------------------------------------------------------- garden pieces
function BF.palm(parent, p, h, rng)
	local m = HK.model(parent, "Palm")
	local lean = V(rng:NextNumber(-1.2, 1.2), 0, rng:NextNumber(-1.2, 1.2))
	local mid = p + V(0, h * 0.5, 0) + lean * 0.4
	local top = p + V(0, h, 0) + lean
	rod(m, "PalmTrunk", p + V(0, 0.2, 0), mid, 0.8, Color3.fromRGB(150, 124, 96), M.Wood)
	rod(m, "PalmTrunk", mid, top, 0.65, Color3.fromRGB(150, 124, 96), M.Wood)
	for k = 0, 8 do
		local a = k * 2 * math.pi / 9 + rng:NextNumber(-0.15, 0.15)
		local dir = V(math.cos(a), 0, math.sin(a))
		local tip = top + dir * 4.2 - V(0, 1.6 + rng:NextNumber(0, 0.6), 0)
		local cf = CFrame.lookAt((top + tip) / 2, tip)
		P(m, "PalmFrond", V(1.4, 0.08, (tip - top).Magnitude), cf, Color3.fromRGB(72, 128, 60):Lerp(Color3.fromRGB(110, 150, 70), rng:NextNumber(0, 1)), M.Grass, { nc = true })
	end
	HL.ball(m, "PalmHeart", 0.9, CFrame.new(top), Color3.fromRGB(96, 110, 60), M.Grass, { nc = true })
	return m
end
function BF.hedge(parent, x0, z0, x1, z1)
	return box(parent, "Hedge", x0, BF.G, z0, x1, BF.G + 3.2, z1, HEDGE, M.Grass)
end

---------------------------------------------------------------------------------------------- site
function BF.site(house)
	local G, F = BF.G, BF.PL
	local f = HK.model(house, "Site")
	local rng = Random.new(404)
	local p = BF.PLOT
	------------------------------------------------ hedges, breeze-block screen on the street side
	BF.hedge(f, p.x0, p.z0, p.x0 + 1.6, p.z1)
	BF.hedge(f, p.x0 + 1.6, p.z1 - 1.6, p.x1, p.z1)
	BF.hedge(f, p.x0 + 1.6, p.z0, 1204, p.z0 + 1.6)
	local bb = HK.model(f, "BreezeBlockWall")
	local function screen(z0, z1)
		box(bb, "ScreenBase", p.x1 - 1.0, G - 0.5, z0, p.x1, G + 0.6, z1, WHITE, M.Concrete)
		box(bb, "ScreenCap", p.x1 - 1.1, G + 5.4, z0, p.x1 + 0.1, G + 5.8, z1, WHITE, M.Concrete)
		local n = math.floor((z1 - z0) / 1.6 + 0.5)
		for k = 0, n do local z = z0 + k * (z1 - z0) / n; box(bb, "ScreenBlock", p.x1 - 0.9, G + 0.6, z - 0.12, p.x1 - 0.1, G + 5.4, z + 0.12, WHITE, M.Concrete) end
		for y = G + 1.8, G + 4.4, 1.3 do box(bb, "ScreenBlock", p.x1 - 0.85, y - 0.1, z0 + 0.12, p.x1 - 0.15, y + 0.1, z1 - 0.12, WHITE, M.Concrete, { nc = true }) end
	end
	screen(p.z0, 88)
	screen(100, p.z1 - 1.6)
	box(f, "DrivePaving", p.x1, G - 0.25, 88, 1241, G, 100, Color3.fromRGB(140, 140, 142), M.Concrete)
	------------------------------------------------ carport + drive + walkway to the door
	box(f, "CourtPaving", 1204, G - 0.25, p.z0, p.x1 - 1.0, G, 103.5, Color3.fromRGB(140, 140, 142), M.Concrete)
	box(f, "CourtPaving", 1222.5, G - 0.25, 103.5, p.x1 - 1.0, G, p.z1 - 1.6, Color3.fromRGB(140, 140, 142), M.Concrete)
	local cp = HK.model(f, "Carport")
	for _, x in ipairs({ 1206.4, 1222.6 }) do for _, z in ipairs({ 86.4, 99.4 }) do box(cp, "CarportPost", x - 0.2, G, z - 0.2, x + 0.2, G + 8, z + 0.2, STEEL, M.Metal) end end
	box(cp, "CarportRoof", 1205, G + 8, 85.2, 1224, G + 8.6, 102.2, WHITE, M.Concrete)
	box(cp, "CarportFascia", 1204.9, G + 8.6, 85.1, 1224.1, G + 8.9, 102.3, TEAL, M.SmoothPlastic)
	HK.displayCar(cp, CFrame.new(1210.6, G, 93) * CFrame.Angles(0, math.rad(90), 0), "Cascade")
	HK.ceilingLight(cp, "BF_Carport", 1214.5, G + 8, 93, 18)
	sw(cp, "BF_Carport", 1222.81, G + 4.5, 99.4, "+x", "Carport lights")
	------------------------------------------------ pool patio: kidney pool, loungers, palms
	local pd = HK.model(f, "PoolPatio")
	local x0, x1, z0, z1 = p.x0 + 1.6, 1204, p.z0 + 1.6, 103.5
	for z = z0, z1 - 0.01, 1 do
		local zc = z + 0.5
		local segs, cur = {}, nil
		for x = x0, x1 - 0.01, 1 do
			local inside = inKidney(x + 0.5, zc)
			if not inside then if not cur then cur = { x, math.min(x + 1, x1) } else cur[2] = math.min(x + 1, x1) end
			elseif cur then table.insert(segs, cur); cur = nil end
		end
		if cur then table.insert(segs, cur) end
		for _, sg in ipairs(segs) do
			local edge = (sg[1] > x0 and inKidney(sg[1] - 0.5, zc)) or (sg[2] < x1 and inKidney(sg[2] + 0.5, zc)) or inKidney((sg[1] + sg[2]) / 2, zc - 1) or inKidney((sg[1] + sg[2]) / 2, zc + 1)
			box(pd, "PatioPaving", sg[1], G - 0.3, z, sg[2], G, z + 1, TRAV, M.Limestone)
		end
	end
	-- white coping round the pool (one-stud pieces on the edge cells)
	for z = z0, z1 - 0.01, 1 do
		for x = x0, x1 - 0.01, 1 do
			if not inKidney(x + 0.5, z + 0.5) then
				local near = inKidney(x - 0.5, z + 0.5) or inKidney(x + 1.5, z + 0.5) or inKidney(x + 0.5, z - 0.5) or inKidney(x + 0.5, z + 1.5)
				if near then box(pd, "Coping", x + 0.02, G, z + 0.02, x + 0.98, G + 0.08, z + 0.98, WHITE, M.SmoothPlastic, { nc = true }) end
			end
		end
	end
	for _, z in ipairs({ 99.2, 99.2 }) do end
	for k, x in ipairs({ 1179.4, 1186.6 }) do HL.lounger(pd, CFrame.new(x, G, 100.6) * CFrame.Angles(0, math.rad(90), 0), k == 2 and ORANGE or WHITE) end
	HL.parasol(pd, CFrame.new(1191.6, G, 100.6), ORANGE)
	BF.palm(pd, V(1200.5, G, 87.6), 13, rng)
	BF.palm(pd, V(1175.6, G, 88.0), 11, rng)
	BF.palm(pd, V(1201.6, G, 99.8), 10, rng)
	for _, q in ipairs({ { 1197, 86.6 }, { 1176.8, 97 } }) do
		local m = HK.model(pd, "Planter")
		HL.vcyl(m, "Planter", 1.2, 2.2, CFrame.new(q[1], G, q[2]), WHITE, M.Concrete)
		VS.boug(m, V(q[1], G + 1.5, q[2]), 3, rng)
	end
	-- lawn behind the house, a sculpture, lanterns
	box(f, "Sculpture", 1192.6, G, 131, 1193.4, G + 1.0, 131.8, STEEL, M.Metal)
	local yb = G + 1.0
	for k = 0, 2 do local d = 1.2 - k * 0.25; HL.ball(f, "SculptureOrb", d, CFrame.new(1193, yb + d / 2 - 0.05, 131.4), k == 1 and ORANGE or TEAL, M.SmoothPlastic, { nc = true }); yb = yb + d - 0.1 end
	BF.palm(f, V(1180, G, 130.4), 12, rng)
	BF.palm(f, V(1213, G, 130.6), 11, rng)
	for _, q in ipairs({ { 1203.4, 102.6 }, { 1223.4, 102.6 } }) do HL.lantern(f, CFrame.new(q[1], G, q[2]), 2.6) end
	return f
end

---------------------------------------------------------------------------------------------- the house
function BF.shell(house)
	local G, F = BF.G, BF.PL
	local H = BF.H
	local f = HK.model(house, "House")
	local Y0 = F + 11 -- roof underside at the outer (north / south) wall lines
	local s = 0.25
	local zr = (H.z0 + H.z1) / 2
	local YV = Y0 - s * (zr - H.z0) -- at the valley
	local WT = Y0 - 0.3 -- outer wall tops (under the soffit)
	box(f, "Plinth", H.x0 - 0.5, G - 0.3, H.z0 - 0.5, H.x1 + 0.5, F - 0.4, H.z1 + 0.5, STEEL, M.Concrete)
	box(f, "Floor", H.x0 + 0.5, F - 0.4, H.z0 + 0.5, H.x1 - 0.5, F, H.z1 - 0.5, Color3.fromRGB(176, 128, 84), M.WoodPlanks)
	------------------------------------------------ outer walls (white render; teak cladding on the ends)
	local function op(u0, u1, y0, y1) return { u0, u1, y0 - (F - 0.4), y1 - (F - 0.4) } end
	local OH = WT - (F - 0.4)
	local LH = F + 8.9 - (F - 0.4)
	PB.wallA(f, "SouthWall", "x", H.z0, H.x0 - 0.5, H.x1 + 0.5, F - 0.4, LH, WHITE, M.Plaster, {
		op(1178.6, 1186.4, F, F + 8.4), op(1189.6, 1202.4, F, F + 8.4), op(1205.6, 1209.4, F, F + 8.8), op(1215.5, 1220.5, F + 2.6, F + 8.4) }, 1)
	PB.wallA(f, "NorthWall", "x", H.z1, H.x0 - 0.5, H.x1 + 0.5, F - 0.4, LH, WHITE, M.Plaster, {
		op(1177.5, 1182.5, F + 5, F + 7.6), op(1206, 1212, F + 4.4, F + 7.6), op(1216.5, 1220, F + 5, F + 7.6) }, 1)
	for _, ln in ipairs({ H.z0, H.z1 }) do
		PB.wallA(f, ln == H.z0 and "SouthWall" or "NorthWall", "x", ln, H.x0 - 0.5, H.x1 + 0.5, F + 8.9, WT - (F + 8.9), WHITE, M.Plaster, { { 1178.6, 1220.5, 0.2, WT - 0.4 - (F + 8.9) } }, 1)
	end
	PB.wallA(f, "EndWall", "z", H.x0, H.z0 + 0.5, H.z1 - 0.5, F - 0.4, YV - (F - 0.4), TEAK, M.WoodPlanks, { op(118.5, 122.5, F + 4.6, F + 7.2) }, 1)
	PB.wallA(f, "EndWall", "z", H.x1, H.z0 + 0.5, H.z1 - 0.5, F - 0.4, YV - (F - 0.4), TEAK, M.WoodPlanks, {}, 1)
	-- clerestory strips + windows
	KH.win(f, "x", H.z0, 1178.6, 1220.5, F + 8.9, WT - 0.4, 1)
	KH.win(f, "x", H.z1, 1177.5, 1220.5, F + 8.9, WT - 0.4, 1)
	KH.win(f, "x", H.z0, 1215.5, 1220.5, F + 2.6, F + 8.4, 1)
	KH.win(f, "x", H.z1, 1177.5, 1182.5, F + 5, F + 7.6, 1); KH.win(f, "x", H.z1, 1206, 1212, F + 4.4, F + 7.6, 1); KH.win(f, "x", H.z1, 1216.5, 1220, F + 5, F + 7.6, 1)
	KH.win(f, "z", H.x0, 118.5, 122.5, F + 4.6, F + 7.2, 1)
	-- V-shaped tops of the end walls
	for _, x in ipairs({ H.x0, H.x1 }) do
		local h = Y0 - YV - 0.3
		for _, half in ipairs({ { H.z0 + 0.5, zr, math.pi }, { zr, H.z1 - 0.5, 0 } }) do
			local w = Instance.new("WedgePart")
			w.Name = "EndWallTop"; w.Anchored = true; w.Size = V(1, h, half[2] - half[1])
			w.CFrame = CFrame.new(x, YV + h / 2, (half[1] + half[2]) / 2) * CFrame.Angles(0, half[3], 0)
			w.Color = TEAK; w.Material = M.WoodPlanks; w.TopSurface = Enum.SurfaceType.Smooth; w.BottomSurface = Enum.SurfaceType.Smooth; w.Parent = f
		end
	end
	------------------------------------------------ doors: glass sliders to the pool, the front door
	KH.frame(f, "x", H.z0, 1178.6, 1186.4, F, F + 8.4, 1, TEAK)
	KH.frame(f, "x", H.z0, 1189.6, 1202.4, F, F + 8.4, 1, TEAK)
	KH.slider(f, "MasterPoolDoor", "x", H.z0, 1178.6, 1182.5, F, 8.4, -1, 0.78, 3.9, "Prompt", "glass")
	box(f, "FixedGlass", 1182.5, F, H.z0 - 0.06, 1186.4, F + 8.4, H.z0 + 0.06, HK.C.Glass, M.Glass, { t = 0.5 })
	KH.slider(f, "PoolDoorL", "x", H.z0, 1189.6, 1196, F, 8.4, -1, 0.78, -6.4, "Auto", "glass")
	box(f, "FixedGlass", 1196, F, H.z0 - 0.06, 1202.4, F + 8.4, H.z0 + 0.06, HK.C.Glass, M.Glass, { t = 0.5 })
	box(f, "GlassMullion", 1195.9, F, H.z0 - 0.2, 1196.1, F + 8.4, H.z0 + 0.2, TEAK, M.Wood)
	PB.doorA(f, "FrontDoor", "x", H.z0, 1205.6, 1209.4, F, 8.4, 1, { color = ORANGE, frame = TEAK, mode = "Auto", flush = true })
	for _, d in ipairs(f:GetChildren()) do if d:IsA("Model") and d.Name == "FrontDoor" then d:SetAttribute("Range", 9) end end
	box(f, "DoorStep", 1205.2, G, H.z0 - 1.8, 1209.8, F - 0.4, H.z0 - 0.5, STEEL, M.Concrete)
	------------------------------------------------ partitions: stone fireplace wall, others plaster
	local PH = YV - 0.2 - F
	local function iop(u0, u1, h) return { u0, u1, 0, h } end
	PB.wallA(f, "StoneWall", "z", 1188, H.z0 + 0.5, H.z1 - 0.5, F, PH, STONEC, M.Slate, { iop(104.5, 108.3, 8.2) }, 1.2)
	PB.wallA(f, "Partition", "z", 1204, H.z0 + 0.5, H.z1 - 0.5, F, PH, WHITE, M.Plaster, { iop(105, 109.6, 8.4), iop(112, 122, 8.4) }, 0.6)
	PB.wallA(f, "Partition", "z", 1214, H.z0 + 0.5, H.z1 - 0.5, F, PH, WHITE, M.Plaster, { iop(104.5, 108.6, 8.2) }, 0.6)
	PB.wallA(f, "Partition", "x", 116, H.x0 + 0.5, 1187.4, F, PH, WHITE, M.Plaster, { iop(1183.5, 1187.1, 8.2) }, 0.6)
	PB.wallA(f, "Partition", "x", 110.5, 1204.3, 1213.7, F, PH, WHITE, M.Plaster, { iop(1205, 1213, 8.4) }, 0.6)
	PB.wallA(f, "Partition", "x", 115, 1214.3, H.x1 - 0.5, F, PH, WHITE, M.Plaster, { iop(1214.6, 1218.4, 8.2) }, 0.6)
	KH.frame(f, "z", 1204, 105, 109.6, F, F + 8.4, 0.6, TEAK)
	KH.frame(f, "z", 1204, 112, 122, F, F + 8.4, 0.6, TEAK)
	KH.frame(f, "x", 110.5, 1205, 1213, F, F + 8.4, 0.6, TEAK)
	local DO = { color = TEAK, frame = TEAK, t = 0.6, flush = true }
	PB.doorA(f, "MasterDoor", "z", 1188, 104.5, 108.3, F, 8.2, -1, { color = TEAK, frame = TEAK, t = 1.2, flush = true })
	PB.doorA(f, "MasterBathDoor", "x", 116, 1183.5, 1187.1, F, 8.2, 1, DO)
	PB.doorA(f, "Bedroom2Door", "z", 1214, 104.8, 108.6, F, 8.2, 1, DO)
	box(f, "DoorJambFill", 1213.7, F, 104.5, 1214.3, F + 8.2, 104.8, TEAK, M.Wood)
	PB.doorA(f, "Bath2Door", "x", 115, 1214.6, 1218.4, F, 8.2, 1, DO)
	------------------------------------------------ butterfly roof: two slabs falling to a valley gutter
	local function slab(za, zb, sgn)
		local ya = Y0 + s * (sgn > 0 and (H.z0 - za) or (za - H.z1))
		local yb = Y0 + s * (sgn > 0 and (H.z0 - zb) or (zb - H.z1))
		local a, b = V((H.x0 + H.x1) / 2, ya, za), V((H.x0 + H.x1) / 2, yb, zb)
		local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0)
		P(f, "RoofSlab", V((b - a).Magnitude, 0.5, H.x1 - H.x0 + 4), cf * CFrame.new(0, 0.25, 0), ROOFC, M.Concrete)
		P(f, "RoofSoffit", V((b - a).Magnitude, 0.08, H.x1 - H.x0 + 4), cf * CFrame.new(0, -0.06, 0), Color3.fromRGB(196, 150, 104), M.WoodPlanks)
	end
	slab(H.z0 - 2.5, zr, 1)
	slab(H.z1 + 2.5, zr, -1)
	box(f, "Gutter", H.x0 - 2, YV - 0.35, zr - 0.5, H.x1 + 2, YV - 0.05, zr + 0.5, STEEL, M.Metal)
	for _, x in ipairs({ H.x0 - 2.2, H.x1 + 2.2 }) do
		rod(f, "RainChain", V(x, YV - 0.2, zr), V(x, G + 0.2, zr), 0.18, Color3.fromRGB(176, 120, 70), M.Metal, { nc = true })
		HL.vcyl(f, "RainBasin", 0.5, 1.4, CFrame.new(x, G, zr), STEEL, M.Slate)
	end
	return f
end

---------------------------------------------------------------------------------------------- rooms
function BF.rooms(house)
	local F = BF.PL
	local H = BF.H
	local R = HK.model(house, "Rooms")
	local NC = { nc = true }
	local zr = (H.z0 + H.z1) / 2
	local function soff(z) local Y0 = F + 11; return (z < zr and (Y0 - 0.25 * (z - H.z0)) or (Y0 - 0.25 * (H.z1 - z))) - 0.1 end
	local function hang(m, g, x, z, low) local y = soff(z); HK.pendant(m, g, x, y, z, y - low, Color3.fromRGB(255, 214, 150)) end
	local WARM = Color3.fromRGB(255, 214, 150)
	------------------------------------------------ living / dining: stone fireplace, sunburst clock
	do
		local m, g = HK.model(R, "Living"), "BF_Living"
		HK.fireplace(m, at(1188.6, F, 119.85, "+x"), 4, g)
		-- round 43c: sofa facing the fireplace (end against the north wall), dining by the pool doors
		HL.rug(m, at(1194.4, F, 118.6, "-x"), 6, 7, Color3.fromRGB(236, 222, 196), ORANGE)
		HL.sofa(m, at(1197.75, F, 119.92, "-x"), 7, TEAL, MUSTARD)
		local cc = V(1201.5, F + 6.2, 123.42)
		HL.ball(m, "ClockFace", 0.9, CFrame.new(cc), GOLD, M.Metal, NC)
		for k = 0, 11 do
			local a = k * math.pi / 6
			local d = V(math.cos(a), math.sin(a), 0)
			rod(m, "ClockRay", cc + d * 0.5, cc + d * (k % 2 == 0 and 1.7 or 1.3), 0.08, GOLD, M.Metal, NC)
		end
		local dt = HL.diningTable(m, CFrame.new(1195.9, F, 110.45) * CFrame.Angles(0, math.rad(90), 0), 3.4, 2.8, 2, TEAK, LINEN)
		for _, c in ipairs(dt:GetChildren()) do if c:IsA("Model") and c.Name:match("Chair") then c:Destroy() end end
		for _, p in ipairs(dt:GetDescendants()) do
			if p.Name == "PedestalCap" then p.CFrame = p.CFrame * CFrame.new(0, -0.04, 0) end
			if p.Name == "Runner" then p:Destroy() end
		end
		HL.bench(m, at(1193.6, F, 110.45, "+x"), 3.4, TEAK)
		HL.bench(m, at(1198.2, F, 110.45, "-x"), 3.4, TEAK)
		hang(m, g, 1195.9, 110.55, F + 7.4)
		hang(m, g, 1194.4, 118.6, F + 8.0)
		sw(m, g, 1203.64, F + 4.5, 110.6, "-x", "Living room lights")
	end
	------------------------------------------------ kitchen
	do
		local m, g = HK.model(R, "Kitchen"), "BF_Kitchen"
		HL.kitchen(m, at(1210.15, F, 122.2, "-z"), 6.9, TEAL, Color3.fromRGB(240, 236, 226), g)
		box(m, "Fridge", 1204.3, F, 121.2, 1206.6, F + 7.0, 123.5, Color3.fromRGB(150, 210, 200), M.SmoothPlastic)
		box(m, "FridgeHandle", 1206.6, F + 3, 121.6, 1206.75, F + 5.6, 121.75, Color3.fromRGB(220, 220, 220), M.Metal, NC)
		hang(m, g, 1209, 117.5, F + 7.6)
		sw(m, g, 1213.36, F + 4.5, 117.0, "-x", "Kitchen lights")
	end
	------------------------------------------------ entry hall
	do
		local m, g = HK.model(R, "Entry"), "BF_Entry"
		HL.rug(m, at(1209, F, 107.4, "-z"), 6, 4, Color3.fromRGB(236, 222, 196), TEAL)
		hang(m, g, 1209.5, 107.5, F + 8.2)
		sw(m, g, 1210.6, F + 4.5, 104.56, "+z", "Hall lights")
	end
	------------------------------------------------ master bedroom + bath
	do
		local m, g = HK.model(R, "Master"), "BF_Master"
		HL.bed(m, at(1180.15, F, 112.9, "+x"), 5.0, 6, TEAK, LINEN, ORANGE)
		HL.rug(m, at(1182, F, 108.2, "+x"), 6, 5, LINEN, TEAL)
		hang(m, g, 1182, 110.6, F + 8.0)
		sw(m, g, 1187.34, F + 4.5, 110.4, "-x", "Bedroom lights")
		local b, gb = HK.model(R, "MasterBath"), "BF_MasterBath"
		local tub = HL.bathtub(b, CFrame.new(1180.25, F, 122.1) * CFrame.Angles(0, math.rad(90), 0), 5.95, 2.8, gb)
		VS.tubDeck(b, tub, 1176.5, 120.5, 1183.25, 123.5, F)
		PB.wallToilet(b, at(1184.0, F, 123.5, "-z"))
		HL.vanity(b, at(1186.03, F, 122.4, "-z"), 2.35, gb)
		hang(b, gb, 1182, 120, F + 7.6)
		sw(b, gb, 1182.0, F + 4.5, 116.36, "+z", "Lights")
	end
	------------------------------------------------ bedroom 2 + bath 2
	do
		local m, g = HK.model(R, "Bedroom2"), "BF_Bedroom2"
		HL.bed(m, at(1219.7, F, 111.85, "-z"), 3.0, 4.4, TEAK, LINEN, TEAL)
		hang(m, g, 1218, 109.5, F + 8.0)
		sw(m, g, 1214.36, F + 4.5, 112.6, "+x", "Lights")
		local b, gb = HK.model(R, "Bath2"), "BF_Bath2"
		local tub = HL.bathtub(b, CFrame.new(1217.9, F, 122.1) * CFrame.Angles(0, math.rad(90), 0), 5.95, 2.8, gb)
		VS.tubDeck(b, tub, 1214.3, 120.7, 1221.5, 123.5, F)
		HL.vanity(b, at(1220.4, F, 116.2, "-x"), 1.6, gb)
		PB.wallToilet(b, at(1221.5, F, 117.85, "-x"))
		box(b, "Cupboard", 1219.35, F, 118.6, 1221.5, F + 7.4, 120.7, TEAK, M.Wood)
		hang(b, gb, 1217.5, 119, F + 7.6)
		sw(b, gb, 1219.4, F + 4.5, 115.36, "+z", "Lights")
	end
	return R
end

function BF.build()
	local house = BF.HH.root("TheButterfly")
	BF.clearKerb()
	BF.terrain()
	for _, step in ipairs({ "site", "shell", "rooms" }) do
		if BF[step] then BF[step](house) end
		task.wait()
	end
	return house
end

-- round 43c: map v2 spot on the high hill's east side, at the end of the suites road (gate faces west to it)
BF.SPOT = { x = 1752, y = 30.5, z = 268, rot = 180 }
function BF.buildV2(HS)
	local V = Vector3.new
	return HS.moveOld(BF, {
		name = "TheButterfly", oldC = V(1199, BF.G, 110), spot = BF.SPOT,
		pads = { { 1171.6, 1226.4, 83.6, 136.4 } },
		drive = { road = "Rich_SuitesRoad", pts = { V(1711, 0, 240), V(1711, 0, 258), V(1714, 0, 276), V(1718, 0, 284), V(1725.2, 0, 284) }, w = 12, freeStart = true }, -- round 44b: starts where the turning circle's asphalt ends
		style = { color = Color3.fromRGB(140, 140, 142), mat = Enum.Material.Concrete, kerb = Color3.fromRGB(240, 240, 236), kerbMat = Enum.Material.Concrete, noKerbEnd = 0 },
		remove = { "DrivePaving" },
		pools = { { 1176, 1200, 88, 100, -4.4, -0.5 } },
		fix = function(house)
			-- a low white wall along the court's open side (the plot edge drops away there)
			local site = house:FindFirstChild("Site")
			local P = BF.HH and nil
			local w = Instance.new("Part"); w.Name = "PlotWall"; w.Anchored = true
			w.Size = V(1225 - 1204, 3, 0.6); w.CFrame = CFrame.new((1204 + 1225) / 2, BF.G + 1.5, 84.3)
			w.Color = Color3.fromRGB(240, 240, 236); w.Material = Enum.Material.Concrete; w.TopSurface = 0; w.BottomSurface = 0; w.Parent = site
		end,
		init = function(L) BF.init(L.HK, L.HL, L.PB, L.VS, L.KH, L.HH) end,
	})
end
return BF
