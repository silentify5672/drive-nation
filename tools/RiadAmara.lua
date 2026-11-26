-- Riad Amara (Highcrest medium house 9): a Moroccan riad west of Casa del Sol, reached by a lane off the back road.
-- Plain ochre walls outside; inside, rooms round a zellige-tiled courtyard with a fountain and orange trees, a gallery
-- with arches, a salon with banquettes, a roof terrace with crenellated parapets, cushions and lanterns. Round 41.
local RA = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, KH, P
function RA.init(hk, hl, pb, vs, kh, hh) HK = hk; HL = hl; PB = pb; VS = vs; KH = kh; RA.HH = hh; P = hk.P end

RA.G = 3.4
RA.F = 4.2
RA.RT = 14.2 -- roof terrace floor top
RA.PLOT = { x0 = 1112, x1 = 1194, z0 = 150, z1 = 214 }
RA.O = { x0 = 1124, x1 = 1164, z0 = 160, z1 = 200 } -- outer walls
RA.C = { x0 = 1134, x1 = 1154, z0 = 170, z1 = 190 } -- courtyard walls
RA.HOLE = { 1160, 1163.4, 172, 185 }
RA.LANE = { x0 = 1176, x1 = 1275, z0 = 139.6, z1 = 147.4 }

local OCHRE = Color3.fromRGB(206, 142, 92)
local OCHRE2 = Color3.fromRGB(186, 122, 78)
local WHITE = Color3.fromRGB(240, 234, 222)
local CEDAR = Color3.fromRGB(120, 76, 46)
local BLUE = Color3.fromRGB(30, 76, 140)
local GREEN = Color3.fromRGB(30, 110, 80)
local TERRA = Color3.fromRGB(176, 92, 60)
local BRASS = Color3.fromRGB(200, 160, 80)
local RED = Color3.fromRGB(160, 40, 44)
local SAFFRON = Color3.fromRGB(220, 160, 40)
local LINEN = Color3.fromRGB(236, 226, 206)

local function box(...) return VS.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end

---------------------------------------------------------------------------------------------- terrain + lane
function RA.terrain()
	local T = workspace.Terrain
	local p, L = RA.PLOT, RA.LANE
	local reg = Region3.new(V(1108, -8, 136), V(1280, 20, 218))
	local mats, occ = T:ReadVoxels(reg, 4)
	local sx, sy, sz = mats.Size.X, mats.Size.Y, mats.Size.Z
	for i = 1, sx do
		local x = 1108 + (i - 0.5) * 4
		for k = 1, sz do
			local z = 136 + (k - 0.5) * 4
			local inPlot = x > p.x0 and x < p.x1 and z > p.z0 and z < p.z1
			local lane = x > L.x0 - 2 and x < L.x1 and z > L.z0 - 2 and z < L.z1 + 2 and not (x > 1196 and x < 1272 and z > 147.4 and z < 148) -- (Casa del Sol's wall)
			if (inPlot or lane) and not (x > 1199 and x < 1269 and z > 147 and z < 217) then
				local soft = inPlot and (x < 1120 or z > 206 or (x > 1168 and z > 184))
				for j = 1, sy do
					local yb = -8 + (j - 1) * 4
					local o = math.clamp((RA.G - 2.3 - yb) / 4, 0, 1)
					mats[i][j][k] = o > 0 and (soft and M.Grass or M.Ground) or M.Air
					occ[i][j][k] = o
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
end
function RA.clearKerbs()
	local bk = game.ServerStorage:FindFirstChild("HighcrestBackup")
	local keep = bk:FindFirstChild("RiadKerbs") or Instance.new("Folder")
	keep.Name = "RiadKerbs"; keep.Parent = bk
	for _, d in ipairs(workspace:GetPartBoundsInBox(CFrame.new(1272, 4, 143.5), V(10, 10, 12))) do
		local full = d:GetFullName()
		if full:find("Rich_BackRoad") and (d.Name == "Kerb" or full:find("LampPost")) then
			local m = d.Parent and d.Parent.Name == "LampPost" and d.Parent or d
			m:SetAttribute("From", m.Parent:GetFullName()); m.Parent = keep
		end
	end
end

-- a pointed arch frame round an opening (two leaning boards meeting over the head) + a zellige dado on the jambs
function RA.archFrame(f, axis, line, u0, u1, y0, y1, t)
	local uc, hw = (u0 + u1) / 2, (u1 - u0) / 2
	local d = t -- (flush with the wall: round 43c)
	local function bx(ua, ub, ya, yb, color, mat)
		if axis == "x" then return box(f, "ArchFrame", ua, ya, line - d / 2, ub, yb, line + d / 2, color, mat) end
		return box(f, "ArchFrame", line - d / 2, ya, ua, line + d / 2, yb, ub, color, mat)
	end
	bx(u0 - 0.3, u0, y0, y1, WHITE, M.Plaster)
	bx(u1, u1 + 0.3, y0, y1, WHITE, M.Plaster)
	bx(u0 - 0.35, u0, y0, y0 + 2.0, GREEN, M.Glass)
	bx(u1, u1 + 0.35, y0, y0 + 2.0, GREEN, M.Glass)
	-- the pointed head: two boards from the springing points up to the apex
	for _, face in ipairs({ -1, 1 }) do
		local off = face * (t / 2 + 0.06)
		for _, sgn in ipairs({ -1, 1 }) do
			local a = axis == "x" and V(uc + sgn * (hw + 0.15), y1, line + off) or V(line + off, y1, uc + sgn * (hw + 0.15))
			local b = axis == "x" and V(uc, y1 + hw * 0.9, line + off) or V(line + off, y1 + hw * 0.9, uc)
			P(f, "ArchHead", V(0.1, 0.3, (b - a).Magnitude + 0.3), CFrame.lookAt((a + b) / 2, b), WHITE, M.Plaster, { nc = true })
		end
	end
end

---------------------------------------------------------------------------------------------- site
function RA.site(house)
	local G = RA.G
	local f = HK.model(house, "Site")
	local rng = Random.new(909)
	local p, L, O = RA.PLOT, RA.LANE, RA.O
	------------------------------------------------ plot wall with a horseshoe-style gate, the lane
	local wl = HK.model(f, "Walls")
	local WT = G + 6
	local function wall(x0, z0, x1, z1)
		box(wl, "PlotWall", x0, G - 1.5, z0, x1, WT, z1, OCHRE, M.Plaster)
		box(wl, "WallCap", x0 - 0.1, WT, z0 - 0.1, x1 + 0.1, WT + 0.3, z1 + 0.1, OCHRE2, M.Plaster)
	end
	wall(p.x0, p.z0, 1176, p.z0 + 1); wall(1186, p.z0, p.x1, p.z0 + 1)
	wall(p.x0, p.z1 - 1, p.x1, p.z1)
	wall(p.x0, p.z0 + 1, p.x0 + 1, p.z1 - 1); wall(p.x1 - 1, p.z0 + 1, p.x1, p.z1 - 1)
	local gt = HK.model(f, "Gate")
	for _, x in ipairs({ 1174.6, 1186 }) do box(gt, "GatePier", x, G - 1.5, p.z0 - 0.4, x + 1.4, WT + 2.4, p.z0 + 1.4, OCHRE2, M.Plaster) end
	box(gt, "GateLintel", 1174.6, WT + 0.8, p.z0 - 0.4, 1187.4, WT + 2.4, p.z0 + 1.4, OCHRE2, M.Plaster)
	for k = 0, 5 do box(gt, "GateTile", 1176.4 + k * 1.6, WT + 1.1, p.z0 - 0.45, 1177.6 + k * 1.6, WT + 2.1, p.z0 - 0.4, k % 2 == 0 and BLUE or GREEN, M.Glass, { nc = true }) end
	PB.doorA(gt, "RiadGate", "x", p.z0 + 0.5, 1176, 1186, G, 6.6, 1, { double = true, color = CEDAR, frame = OCHRE2, mode = "Auto", t = 1 })
	for _, d in ipairs(gt:GetChildren()) do if d:IsA("Model") and d.Name:find("RiadGate") then d:SetAttribute("Range", 16) end end
	box(f, "LanePaving", L.x0, G - 0.25, L.z0, L.x1, G, L.z1, Color3.fromRGB(196, 168, 130), M.Cobblestone)
	box(f, "GatePaving", 1176, G - 0.25, L.z1, 1186, G, p.z0 + 1, Color3.fromRGB(196, 168, 130), M.Cobblestone)
	------------------------------------------------ garden round the riad: paths, palms, olives, lanterns, a parked car
	box(f, "Path", 1156, G - 0.25, p.z0 + 1.4, 1186, G, 158, Color3.fromRGB(214, 190, 150), M.Pebble)
	box(f, "Path", 1156, G - 0.25, 158, 1162, G, 159.4, Color3.fromRGB(214, 190, 150), M.Pebble)
	box(f, "Parking", 1168, G - 0.25, 158, p.x1 - 1, G, 180, Color3.fromRGB(214, 190, 150), M.Pebble)
	HK.displayCar(f, CFrame.new(1180, G, 170) * CFrame.Angles(0, math.rad(90), 0), "Vireo")
	local function palm(pos, h)
		local m = HK.model(f, "Palm")
		HL.vcyl(m, "PalmTrunk", h, 0.8, CFrame.new(pos), Color3.fromRGB(150, 124, 96), M.Wood)
		for k = 0, 8 do
			local a = k * 2 * math.pi / 9
			local top = pos + V(0, h, 0)
			local tip = top + V(math.cos(a) * 4, -1.8, math.sin(a) * 4)
			P(m, "PalmFrond", V(1.4, 0.08, (tip - top).Magnitude), CFrame.lookAt((top + tip) / 2, tip), Color3.fromRGB(72, 128, 60), M.Grass, { nc = true })
		end
		HL.ball(m, "PalmHeart", 0.9, CFrame.new(pos + V(0, h, 0)), Color3.fromRGB(96, 110, 60), M.Grass, { nc = true })
	end
	for _, q in ipairs({ { 1118, 156, 14 }, { 1118, 208, 12 }, { 1170, 208, 13 }, { 1190, 196, 11 }, { 1146, 207, 12 } }) do palm(V(q[1], G, q[2]), q[3]) end
	for _, q in ipairs({ { 1152.6, 157.6 }, { 1163.4, 157.6 } }) do HL.lantern(f, CFrame.new(q[1], G, q[2]), 3) end
	for k = 0, 5 do VS.boug(f, V(1125 + k * 6.5, G + 9.8, O.z0 - 0.9), 3, rng) end
	return f
end

---------------------------------------------------------------------------------------------- the riad
function RA.shell(house)
	local G, F, RT = RA.G, RA.F, RA.RT
	local O, C, HO = RA.O, RA.C, RA.HOLE
	local f = HK.model(house, "House")
	box(f, "Plinth", O.x0 - 0.6, G - 0.3, O.z0 - 0.6, O.x1 + 0.6, F - 0.4, O.z1 + 0.6, OCHRE2, M.Plaster)
	-- floors: terracotta in the rooms, zellige in the courtyard (checker of small tiles round the fountain)
	for _, b in ipairs(PB.rectMinus(O.x0 + 0.6, O.x1 - 0.6, O.z0 + 0.6, O.z1 - 0.6, { { C.x0 + 0.5, C.x1 - 0.5, C.z0 + 0.5, C.z1 - 0.5 } })) do box(f, "Floor", b[1], F - 0.4, b[3], b[2], F, b[4], TERRA, M.Slate) end
	local cols = { WHITE, BLUE, WHITE, GREEN }
	local n = 0
	for x = C.x0 + 0.5, C.x1 - 0.6, 1.9 do
		for z = C.z0 + 0.5, C.z1 - 0.6, 1.9 do
			n += 1
			local i, j = math.floor((x - C.x0) / 1.9), math.floor((z - C.z0) / 1.9)
			box(f, "Zellige", x, F - 0.4, z, math.min(x + 1.9, C.x1 - 0.5), F, math.min(z + 1.9, C.z1 - 0.5), cols[((i + j) % 4) + 1], M.Glass)
		end
	end
	------------------------------------------------ outer walls (to the parapet), small grilled windows outside
	local function op(base, u0, u1, y0, y1) return { u0, u1, y0 - base, y1 - base } end
	local o0 = F - 0.4
	local OH = RT + 2.4 - o0
	PB.wallA(f, "OuterWall", "x", O.z0, O.x0 - 0.6, O.x1 + 0.6, o0, OH, OCHRE, M.Plaster, { op(o0, 1156.8, 1161.2, F, F + 8.6), op(o0, 1128, 1130, F + 4.5, F + 7.5), op(o0, 1143, 1145, F + 4.5, F + 7.5) }, 1.2)
	PB.wallA(f, "OuterWall", "x", O.z1, O.x0 - 0.6, O.x1 + 0.6, o0, OH, OCHRE, M.Plaster, { op(o0, 1143, 1145, F + 4.5, F + 7.5) }, 1.2)
	PB.wallA(f, "OuterWall", "z", O.x0, O.z0 + 0.6, O.z1 - 0.6, o0, OH, OCHRE, M.Plaster, { op(o0, 164, 166, F + 4.5, F + 7.5) }, 1.2)
	PB.wallA(f, "OuterWall", "z", O.x1, O.z0 + 0.6, O.z1 - 0.6, o0, OH, OCHRE, M.Plaster, {}, 1.2)
	for _, w in ipairs({ { "x", O.z0, 1128, 1130 }, { "x", O.z0, 1143, 1145 }, { "x", O.z1, 1143, 1145 }, { "z", O.x0, 164, 166 } }) do
		KH.win(f, w[1], w[2], w[3], w[4], F + 4.5, F + 7.5, 1.2)
	end
	-- merlons on the parapet
	for x = O.x0 - 0.6, O.x1 - 0.4, 2.4 do for _, z in ipairs({ O.z0, O.z1 }) do box(f, "Merlon", x, RT + 2.4, z - 0.6, x + 1.2, RT + 3.4, z + 0.6, OCHRE, M.Plaster) end end
	for z = O.z0 + 1.8, O.z1 - 1.4, 2.4 do for _, x in ipairs({ O.x0, O.x1 }) do box(f, "Merlon", x - 0.6, RT + 2.4, z, x + 0.6, RT + 3.4, z + 1.2, OCHRE, M.Plaster) end end
	-- the front door: tall studded cedar, an arch frame, lanterns
	RA.archFrame(f, "x", O.z0, 1156.8, 1161.2, F, F + 8.6, 1.2)
	PB.doorA(f, "FrontDoor", "x", O.z0, 1156.8, 1161.2, F, 8.6, 1, { color = CEDAR, frame = OCHRE2, mode = "Auto", t = 1.2, flush = true })
	for _, d in ipairs(f:GetChildren()) do if d:IsA("Model") and d.Name == "FrontDoor" then d:SetAttribute("Range", 9) end end
	box(f, "DoorStep", 1156.4, G, O.z0 - 2.0, 1161.6, F - 0.4, O.z0 - 0.6, OCHRE2, M.Plaster)
	------------------------------------------------ inner walls: the courtyard ring + corner partitions
	local IH = RT - 0.66 - F
	PB.wallA(f, "InnerWall", "z", C.x0, O.z0 + 0.6, O.z1 - 0.6, F, IH, WHITE, M.Plaster, { { 162.6, 166.6, 0, 8.2 }, { 177.5, 182.5, 0, 9.2 }, { 192.6, 196.6, 0, 8.2 } }, 0.8)
	PB.wallA(f, "InnerWall", "z", C.x1, O.z0 + 0.6, O.z1 - 0.6, F, IH, WHITE, M.Plaster, { { 162.6, 166.6, 0, 8.2 }, { 172, 176, 0, 8.6 }, { 178, 182, 0, 8.6 }, { 184, 188, 0, 8.6 }, { 192, 197, 0, 8.6 } }, 0.8)
	PB.wallA(f, "InnerWall", "x", C.z0, O.x0 + 0.6, O.x1 - 0.6, F, IH, WHITE, M.Plaster, { { 1140, 1148, 0, 9.2 }, { 1155, 1163.4, 0, 9.2 } }, 0.8)
	PB.wallA(f, "InnerWall", "x", C.z1, O.x0 + 0.6, O.x1 - 0.6, F, IH, WHITE, M.Plaster, { { 1140, 1148, 0, 9.2 }, { 1155, 1159.5, 0, 8.6 } }, 0.8)
	for _, a in ipairs({ { "z", C.x0, 177.5, 182.5, F + 9.2 }, { "z", C.x1, 172, 176, F + 8.6 }, { "z", C.x1, 178, 182, F + 8.6 }, { "z", C.x1, 184, 188, F + 8.6 }, { "x", C.z0, 1140, 1148, F + 9.2 }, { "x", C.z1, 1140, 1148, F + 9.2 } }) do
		RA.archFrame(f, a[1], a[2], a[3], a[4], F, a[5], 0.8)
	end
	local DO = { color = CEDAR, frame = OCHRE2, t = 0.8, flush = true }
	PB.doorA(f, "Bedroom2Door", "z", C.x0, 162.6, 166.6, F, 8.2, -1, DO)
	PB.doorA(f, "EntryDoor", "z", C.x1, 162.6, 166.6, F, 8.2, 1, DO)
	PB.doorA(f, "BathDoor", "z", C.x0, 192.6, 196.6, F, 8.2, -1, DO)
	------------------------------------------------ roof slab (ring), cedar ceiling, courtyard parapet with tiles
	for _, b in ipairs(PB.rectMinus(O.x0 - 0.6, O.x1 + 0.6, O.z0 - 0.6, O.z1 + 0.6, { { C.x0 - 0.4, C.x1 + 0.4, C.z0 - 0.4, C.z1 + 0.4 }, HO })) do
		box(f, "RoofSlab", b[1], RT - 0.6, b[3], b[2], RT - 0.3, b[4], OCHRE2, M.Plaster)
		box(f, "RoofTiles", b[1], RT - 0.3, b[3], b[2], RT, b[4], TERRA, M.Slate)
	end
	for _, b in ipairs(PB.rectMinus(O.x0 + 0.6, O.x1 - 0.6, O.z0 + 0.6, O.z1 - 0.6, { { C.x0 - 0.4, C.x1 + 0.4, C.z0 - 0.4, C.z1 + 0.4 }, HO })) do box(f, "CedarCeiling", b[1], RT - 0.66, b[3], b[2], RT - 0.6, b[4], CEDAR, M.WoodPlanks) end
	for _, r in ipairs({ { C.x0 - 0.4, C.x1 + 0.4, C.z0 - 0.4, C.z0 + 0.4 }, { C.x0 - 0.4, C.x1 + 0.4, C.z1 - 0.4, C.z1 + 0.4 }, { C.x0 - 0.4, C.x0 + 0.4, C.z0 + 0.4, C.z1 - 0.4 }, { C.x1 - 0.4, C.x1 + 0.4, C.z0 + 0.4, C.z1 - 0.4 } }) do
		box(f, "CourtParapet", r[1], RT - 0.6, r[3], r[2], RT + 3.0, r[4], WHITE, M.Plaster)
	end
	for x = C.x0 + 1, C.x1 - 1.5, 2 do box(f, "ParapetTile", x, RT + 1.0, C.z0 - 0.45, x + 1.2, RT + 2.2, C.z0 - 0.4, BLUE, M.Glass, { nc = true }) end
	-- stair to the roof (east gallery, along the outer wall)
	local st = HK.model(f, "Stair")
	local nS = 12
	local rise = (RT - F) / nS
	for k = 1, nS do box(st, "StairStep", HO[1], F, HO[3] + (k - 1), HO[2], F + k * rise, HO[3] + k, TERRA, M.Slate) end
	box(st, "StairWall", HO[1] - 0.5, F, HO[3], HO[1], F + 3.4, HO[3] + nS, WHITE, M.Plaster)
	box(f, "HoleRail", HO[1] - 0.5, RT, HO[3], HO[1], RT + 3.2, HO[4], WHITE, M.Plaster)
	box(f, "HoleRail", HO[1] - 0.5, RT, HO[3] - 0.5, HO[2], RT + 3.2, HO[3], WHITE, M.Plaster)
	------------------------------------------------ the courtyard: fountain, orange trees, lanterns
	local ct = HK.model(f, "Courtyard")
	local cc = V((C.x0 + C.x1) / 2, F, (C.z0 + C.z1) / 2)
	HL.fountain(ct, CFrame.new(cc), 2.8, "RA_Court")
	for _, q in ipairs({ { C.x0 + 1.65, C.z0 + 1.65 }, { C.x0 + 1.65, C.z1 - 1.65 } }) do VS.potTree(ct, V(q[1], F, q[2]), "lemon") end

	sw(ct, "RA_Court", C.x1 - 0.46, F + 4.5, 177, "-x", "Courtyard lights")
	return f
end

---------------------------------------------------------------------------------------------- rooms
function RA.rooms(house)
	local F, RT = RA.F, RA.RT
	local O, C = RA.O, RA.C
	local CE = RT - 0.66
	local R = HK.model(house, "Rooms")
	local NC = { nc = true }
	local WARM = Color3.fromRGB(255, 196, 120)
	local function banquette(m, x0, z0, x1, z1, color)
		box(m, "Banquette", x0, F, z0, x1, F + 1.4, z1, WHITE, M.Plaster)
		box(m, "BanquetteCushion", x0 + 0.05, F + 1.4, z0 + 0.05, x1 - 0.05, F + 1.8, z1 - 0.05, color, M.Fabric)
	end
	local function pouf(m, x, z, color) HL.vcyl(m, "Pouf", 1.2, 1.6, CFrame.new(x, F, z), color, M.Leather) end
	local function brassTable(m, x, z, d)
		HL.vcyl(m, "BrassTableBase", 1.2, d * 0.5, CFrame.new(x, F, z), CEDAR, M.Wood)
		HL.vcyl(m, "BrassTray", 0.12, d, CFrame.new(x, F + 1.2, z), BRASS, M.Metal)
		HL.vcyl(m, "TeaPot", 0.5, 0.4, CFrame.new(x + 0.3, F + 1.32, z), Color3.fromRGB(196, 196, 200), M.Metal, NC)
	end
	------------------------------------------------ salon (north): U of banquettes, brass table, poufs, lanterns
	do
		local m, g = HK.model(R, "Salon"), "RA_Salon"
		banquette(m, C.x0 + 0.5, O.z1 - 2.6, C.x1 - 0.5, O.z1 - 0.6, RED)
		for x = C.x0 + 1.5, C.x1 - 1.5, 2.2 do box(m, "BackCushion", x - 0.9, F + 1.8, O.z1 - 1.3, x + 0.9, F + 3.4, O.z1 - 0.65, (math.floor(x) % 2 == 0) and SAFFRON or BLUE, M.Fabric) end
		HL.rug(m, at(1144, F, 194.6, "+z"), 12, 4.6, RED, SAFFRON)
		for _, x in ipairs({ 1139, 1149 }) do HK.pendant(m, g, x, CE, 195, 3.4, WARM) end
		sw(m, g, C.x1 - 0.4, F + 4.5, 198.6, "-x", "Salon lights")
	end
	------------------------------------------------ dining (south)
	do
		local m, g = HK.model(R, "Dining"), "RA_Dining"
		HL.rug(m, at(1144, F, 164.2, "+z"), 9, 4, BLUE, SAFFRON)
		local dt = HL.diningTable(m, CFrame.new(1144, F, 162.0), 7, 2.8, 3, CEDAR, RED)
		for _, c in ipairs(dt:GetChildren()) do if c:IsA("Model") and c.Name:match("Chair") then c:Destroy() end end
		for _, p in ipairs(dt:GetDescendants()) do
			if p.Name == "PedestalCap" then p.CFrame = p.CFrame * CFrame.new(0, -0.04, 0) end
			if p.Name == "Runner" then p:Destroy() end
		end
		HL.bench(m, at(1144, F, 164.3, "-z"), 7, CEDAR)
		for _, x in ipairs({ 1141.5, 1146.5 }) do HK.pendant(m, g, x, CE, 162.0, 3.2, WARM) end
		sw(m, g, C.x0 + 0.46, F + 4.5, 168.4, "+x", "Dining lights")
	end
	------------------------------------------------ kitchen (north-east): run, tagines
	do
		local m, g = HK.model(R, "Kitchen"), "RA_Kitchen"
		HL.kitchen(m, at(1158.9, F, 198.1, "-z"), 8.8, BLUE, WHITE, g)
		for k = 0, 1 do
			local c = V(1157.4 + k * 3.0, F + 3.05, 198.6)
			HL.vcyl(m, "TaginePlate", 0.15, 1.2, CFrame.new(c), TERRA, M.Slate, NC)
			local cone = P(m, "TagineLid", V(0.9, 0.9, 0.9), CFrame.new(c + V(0, 0.6, 0)), k == 0 and GREEN or TERRA, M.Slate, NC)
			local sm = Instance.new("SpecialMesh"); sm.MeshType = Enum.MeshType.FileMesh; sm.MeshId = "rbxassetid://1033714"; sm.Scale = V(0.5, 0.6, 0.5); sm.Parent = cone
		end
		HK.pendant(m, g, 1159, CE, 194.5, 3.4, WARM)
		sw(m, g, O.x1 - 0.66, F + 4.5, 192.4, "-x", "Kitchen lights")
	end
	------------------------------------------------ master bedroom (west)
	do
		local m, g = HK.model(R, "Master"), "RA_Master"
		HL.rug(m, at(1129, F, 178, "+x"), 6, 7, RED, BLUE)
		HL.bed(m, at(1127.2, F, 185.95, "-z"), 4.6, 6, CEDAR, LINEN, SAFFRON)
		HK.pendant(m, g, 1129, CE, 180, 3.0, WARM)
		sw(m, g, C.x0 - 0.46, F + 4.5, 175.4, "-x", "Bedroom lights")
	end
	------------------------------------------------ bedroom 2 (south-west)
	do
		local m, g = HK.model(R, "Bedroom2"), "RA_Bedroom2"
		HL.bed(m, at(1127.1, F, 166.75, "-z"), 4.4, 4.6, CEDAR, LINEN, BLUE)
		HK.pendant(m, g, 1129, CE, 164, 3.0, WARM)
		sw(m, g, C.x0 - 0.46, F + 4.5, 167.4, "-x", "Lights")
	end
	------------------------------------------------ hammam bath (north-west)
	do
		local m, g = HK.model(R, "Bath"), "RA_Bath"
		box(m, "BathTiles", O.x0 + 0.6, F, 190.4, C.x0 - 0.4, F + 0.05, O.z1 - 0.6, GREEN, M.Glass, NC)
		local tub = HL.bathtub(m, CFrame.new(1128.3, F, 197.9) * CFrame.Angles(0, math.rad(90), 0), 5.95, 2.8, g)
		VS.tubDeck(m, tub, 1124.6, 196.4, 1131.28, 199.4, F)
		box(m, "Cupboard", 1131.28, F, 196.4, 1133.6, F + 7.4, 199.4, CEDAR, M.Wood)
		HL.vanity(m, at(1125.7, F, 191.5, "+x"), 1.6, g)
		PB.wallToilet(m, at(1124.6, F, 193.15, "+x"))
		box(m, "Cupboard", 1124.6, F, 193.9, 1126.75, F + 7.4, 196.4, CEDAR, M.Wood)
		HK.ceilingLight(m, g, 1129, CE, 194, 10)
		sw(m, g, C.x0 - 0.46, F + 4.5, 192.0, "-x", "Lights")
	end
	------------------------------------------------ entry hall + gallery
	do
		local m, g = HK.model(R, "Entry"), "RA_Entry"
		HL.bench(m, at(1162.5, F, 162.1, "-x"), 3, CEDAR)
		PB.mirror(m, at(1163.38, F + 6, 162.1, "-x"), 2, 2.8)
		HK.pendant(m, g, 1159, CE, 165, 3, WARM)
		sw(m, g, 1156.0, F + 4.5, 160.66, "+z", "Hall lights")
		local gm, gg = HK.model(R, "Gallery"), "RA_Gallery"
		for _, z in ipairs({ 174, 186 }) do HK.pendant(gm, gg, 1157, CE, z, 3, WARM) end
		sw(gm, gg, 1154.46, F + 4.5, 170.9, "+x", "Gallery lights")
	end
	------------------------------------------------ roof terrace: cushions, low tables, lanterns, a canopy
	do
		local m = HK.model(R, "RoofTerrace")
		local T = RT
		for _, q in ipairs({ { 1128, 166 }, { 1128, 194 }, { 1144, 196 } }) do
			box(m, "FloorCushion", q[1] - 1.6, T, q[2] - 1.0, q[1] + 1.6, T + 0.6, q[2] + 1.0, RED, M.Fabric)
			HL.vcyl(m, "LowTable", 0.8, 1.6, CFrame.new(q[1], T, q[2] + 2.2), CEDAR, M.Wood)
		end
		for _, q in ipairs({ { 1126, 162 }, { 1162, 162 }, { 1126, 198 }, { 1162, 198 } }) do HL.lantern(m, CFrame.new(q[1], T, q[2]), 2.2) end
		for _, q in ipairs({ { 1131, 186 }, { 1158, 164 } }) do VS.potTree(m, V(q[1], T, q[2]), "olive") end
		-- canopy on four posts over the west side
		for _, q in ipairs({ { 1125.4, 171 }, { 1132.4, 171 }, { 1125.4, 189 }, { 1132.4, 189 } }) do box(m, "CanopyPost", q[1] - 0.2, T, q[2] - 0.2, q[1] + 0.2, T + 7, q[2] + 0.2, CEDAR, M.Wood) end
		box(m, "Canopy", 1125.0, T + 7, 170.6, 1132.8, T + 7.15, 189.4, Color3.fromRGB(236, 220, 190), M.Fabric)
		box(m, "Daybed", 1125.4, T, 174, 1131.6, T + 1.2, 186, WHITE, M.Plaster)
		box(m, "DaybedCushion", 1125.5, T + 1.2, 174.1, 1131.5, T + 1.6, 185.9, SAFFRON, M.Fabric)
	end
	return R
end

function RA.build()
	local house = RA.HH.root("RiadAmara")
	RA.clearKerbs()
	RA.terrain()
	for _, step in ipairs({ "site", "shell", "rooms" }) do
		if RA[step] then RA[step](house) end
		task.wait()
	end
	return house
end

-- round 43c: map v2 spot at the west foot of the high hill; the gate faces east, drive down from the main road
RA.SPOT = { x = 1330, y = 16, z = 470, rot = -90 }
function RA.buildV2(HS)
	local V = Vector3.new
	return HS.moveOld(RA, {
		name = "RiadAmara", oldC = V(1153, RA.G, 182), spot = RA.SPOT,
		pads = { { 1111.6, 1194.4, 146.6, 214.4 } },
		drive = { road = "Rich_MainRoad", pts = { V(1404, 0, 529), V(1389, 0, 528), V(1379, 0, 522), V(1374, 0, 512), V(1372, 0, 504), V(1368, 0, 498.5), V(1365, 0, 498) }, w = 9 }, -- round 44b: mouth moved off Magnolia's, away from the road bank
		style = { color = Color3.fromRGB(196, 168, 130), mat = Enum.Material.Cobblestone, kerb = Color3.fromRGB(214, 190, 150), kerbMat = Enum.Material.Sandstone, noKerbEnd = 0 },
		remove = { "LanePaving" },
		init = function(L) RA.init(L.HK, L.HL, L.PB, L.VS, L.KH, L.HH) end,
	})
end
return RA
