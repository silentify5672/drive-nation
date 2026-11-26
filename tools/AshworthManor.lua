-- Ashworth Manor v2 (round 43): a Tudor manor in LOCAL coordinates (plot centre = origin, pad level 0, local +x = the
-- gate / the main road), moved into place by HouseSites. Red-brick ground floor, jettied black-and-white upper floor,
-- a steep tiled roof with three chimneys, a gabled porch, leaded windows, a rose garden with a sundial at the back.
-- Rooms are laid out for a 3.5-stud walker everywhere: furniture flush against walls or 4.6+ studs from anything.
local AM = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, KH, HS, P
AM.NAME = "AshworthManor"
AM.SPOT = { x = 1128, y = 6.2, z = -434, rot = 90 } -- local +x -> world -z (the main road is north)
AM.DRIVE = { road = "Rich_MainRoad", pts = { V(1128, 0, -486), V(1128, 0, -472.6) }, w = 8 }
local G, F = 0, 0.8
local F2 = 11.2 -- upper floor top
local CG = F2 - 0.6 -- ground-floor ceiling (the slab's underside)
local WT = 20.6 -- upper walls' top
local CU = WT - 0.2 -- upper ceiling (underside)

local BRICK = Color3.fromRGB(150, 70, 52)
local PLASTER = Color3.fromRGB(240, 234, 218)
local TIMBER = Color3.fromRGB(40, 32, 28)
local TILE = Color3.fromRGB(150, 72, 50)
local STONE = Color3.fromRGB(196, 184, 160)
local OAK = Color3.fromRGB(120, 82, 50)
local DARKOAK = Color3.fromRGB(84, 56, 36)
local GREEN = Color3.fromRGB(46, 84, 50)
local BURG = Color3.fromRGB(120, 36, 44)
local LINEN = Color3.fromRGB(236, 228, 210)
local GOLD = Color3.fromRGB(201, 164, 92)
local NAVY = Color3.fromRGB(40, 52, 86)
local GRAVEL = Color3.fromRGB(200, 190, 170)

local function box(...) return HK.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function plank(parent, name, a, b, w, th, color, mat, o)
	return P(parent, name, V(w, th, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), color, mat, o)
end
local function noKids(m, pat) for _, c in ipairs(m:GetDescendants()) do if c.Parent and c.Name:match(pat) then c:Destroy() end end end

function AM.rose(parent, p, rng)
	local m = HK.model(parent, "RoseBush")
	local cols = { Color3.fromRGB(196, 30, 44), Color3.fromRGB(236, 130, 160), Color3.fromRGB(246, 240, 232), Color3.fromRGB(240, 190, 80) }
	local col = cols[rng:NextInteger(1, #cols)]
	HL.ball(m, "RoseLeaves", 1.5, CFrame.new(p + V(0, 0.75, 0)), Color3.fromRGB(56, 92, 48), M.Grass, { nc = true })
	for k = 1, 5 do HL.ball(m, "Rose", 0.4, CFrame.new(p + V(rng:NextNumber(-0.55, 0.55), 1.1 + rng:NextNumber(0, 0.35) + k * 0.01, rng:NextNumber(-0.55, 0.55))), col, M.SmoothPlastic, { nc = true }) end
	return m
end
-- leaded window: glass, frame, mullions and a transom
-- black timber frame on a plaster wall face (studs, rails, corner braces), skipping the windows
function AM.timber(f, axis, line, out, a, b, y0, y1, wins)
	local off = out * 0.58
	local function inWin(u, pad) for _, w in ipairs(wins) do if u > w[1] - pad and u < w[2] + pad then return w end end end
	local rails = { y0 + 0.15, y0 + 2.45, y1 - 0.35 }
	for _, y in ipairs(rails) do
		if axis == "x" then box(f, "TimberRail", a, y - 0.15, line + off - 0.08, b, y + 0.15, line + off + 0.08, TIMBER, M.Wood, { nc = true })
		else box(f, "TimberRail", line + off - 0.08, y - 0.15, a, line + off + 0.08, y + 0.15, b, TIMBER, M.Wood, { nc = true }) end
	end
	for u = a + 0.3, b - 0.2, 1.8 do
		local w = inWin(u, 0.4)
		local segs = w and { { y0 + 0.3, y0 + 2.3 } } or { { y0 + 0.3, y0 + 2.3 }, { y0 + 2.6, y1 - 0.5 } }
		if w then
			local top = w[4] + 0.35
			if top < y1 - 0.5 then table.insert(segs, { top, y1 - 0.5 }) end
		end
		for _, sgm in ipairs(segs) do
			if axis == "x" then box(f, "TimberStud", u - 0.15, sgm[1], line + off - 0.08, u + 0.15, sgm[2], line + off + 0.08, TIMBER, M.Wood, { nc = true })
			else box(f, "TimberStud", line + off - 0.08, sgm[1], u - 0.15, line + off + 0.08, sgm[2], u + 0.15, TIMBER, M.Wood, { nc = true }) end
		end
	end
	-- braces in the bottom panels at both ends
	for _, e in ipairs({ { a + 0.45, a + 3.4 }, { b - 0.45, b - 3.4 } }) do
		local pa = axis == "x" and V(e[1], y0 + 0.35, line + off) or V(line + off, y0 + 0.35, e[1])
		local pb2 = axis == "x" and V(e[2], y0 + 2.3, line + off) or V(line + off, y0 + 2.3, e[2])
		local cf = CFrame.lookAt((pa + pb2) / 2, pb2, V(0, 1, 0))
		P(f, "TimberBrace", V(0.16, 0.3, (pb2 - pa).Magnitude), cf, TIMBER, M.Wood, { nc = true })
	end
end

-- leaded window bars (a transom and a mullion) in an opening of a wall line
local function leaded(f, axis, line, uc, w, y0, h)
	local yt = y0 + h * 0.66
	if axis == "x" then
		box(f, "Transom", uc - w / 2, yt - 0.07, line - 0.2, uc + w / 2, yt + 0.07, line + 0.2, TIMBER, M.Wood, { nc = true })
		box(f, "Mullion", uc - 0.07, y0, line - 0.2, uc + 0.07, y0 + h, line + 0.2, TIMBER, M.Wood, { nc = true })
	else
		box(f, "Transom", line - 0.2, yt - 0.07, uc - w / 2, line + 0.2, yt + 0.07, uc + w / 2, TIMBER, M.Wood, { nc = true })
		box(f, "Mullion", line - 0.2, y0, uc - 0.07, line + 0.2, y0 + h, uc + 0.07, TIMBER, M.Wood, { nc = true })
	end
end
local function W(f, sp, color, mat)
	sp.color = color or PLASTER; sp.mat = mat or M.Plaster
	local r = VS.wall(f, sp)
	for _, wn in ipairs(sp.wins or {}) do leaded(f, sp.axis, sp.line, wn[1], wn[2], sp.floor + wn[3], wn[4]) end
	return r
end

---------------------------------------------------------------------------------------------- site
-- plot x -38..38 (local +x = gate side), z -42..42; house x -24..10 (upper floor jettied to -24.8 / 10.8), z -26..26
function AM.site(house)
	local f = HK.model(house, "Site")
	local rng = Random.new(61)
	-- brick boundary wall with stone coping; gate at x 38, z -5..5
	local wl = HK.model(f, "Walls")
	local WTp = G + 4.2
	local function wall(x0, z0, x1, z1)
		box(wl, "GardenWall", x0, G - 1.5, z0, x1, WTp, z1, BRICK, M.Brick)
		box(wl, "WallCoping", x0 - 0.15, WTp, z0 - 0.15, x1 + 0.15, WTp + 0.3, z1 + 0.15, STONE, M.Limestone)
	end
	wall(-38, -42, 38, -41)
	wall(-38, 41, 38, 42)
	wall(-38, -41, -37, 41)
	wall(37, -41, 38, -7)
	wall(37, 7, 38, 41)
	local gt = HK.model(f, "Gate")
	for _, zz in ipairs({ { -7, -5 }, { 5, 7 } }) do
		box(gt, "GatePier", 36.7, G - 1.5, zz[1], 38.3, G + 7, zz[2], BRICK, M.Brick)
		box(gt, "GatePierCap", 36.5, G + 7, zz[1] - 0.2, 38.5, G + 7.4, zz[2] + 0.2, STONE, M.Limestone)
		HL.ball(gt, "PierBall", 1.2, CFrame.new(37.5, G + 8.0, (zz[1] + zz[2]) / 2), STONE, M.Limestone)
	end
	PB.doorA(gt, "ManorGate", "z", 37.5, -5, 5, G, 6.4, -1, { double = true, color = DARKOAK, frame = TIMBER, mode = "Auto", t = 1.2, flush = true })
	for _, dd in ipairs(gt:GetChildren()) do if dd:IsA("Model") and dd.Name:find("ManorGate") then dd:SetAttribute("Range", 16) end end
	box(gt, "GatePaving", 37, G - 0.25, -5, 38.4, G, 5, STONE, M.Slate)
	------------------------------------------------ front court (gravel), porch, carport pergola with roses
	box(f, "Court", 10, G - 0.25, -41, 36.7, G, 41, GRAVEL, M.Pebble)
	box(f, "PorchFloor", 10, G - 0.25, -1.2, 15.6, F, 6.2, STONE, M.Slate)
	local cp = HK.model(f, "Carport")
	for _, x in ipairs({ 14.6, 33.4 }) do for _, z in ipairs({ -40.4, -32.8, -25.2 }) do box(cp, "PergolaPost", x - 0.35, G, z - 0.35, x + 0.35, G + 8.4, z + 0.35, OAK, M.Wood) end end
	for _, x in ipairs({ 14.6, 33.4 }) do box(cp, "PergolaBeam", x - 0.3, G + 8.4, -41, x + 0.3, G + 9.1, -24.6, OAK, M.Wood) end
	for z = -40.4, -25.1, 1.6 do box(cp, "PergolaSlat", 13.9, G + 9.1, z - 0.15, 34.1, G + 9.6, z + 0.15, HL.tint(OAK, 0.1), M.Wood, { nc = true }) end
	for k = 1, 10 do AM.rose(cp, V(14 + k * 1.9, G + 9.6, rng:NextNumber(-40, -26)), rng) end
	HK.ceilingLight(cp, "AM_Carport", 24, G + 9.1, -36.6, 16)
	HK.ceilingLight(cp, "AM_Carport", 24, G + 9.1, -29, 16)
	sw(cp, "AM_Carport", 33.0, G + 4.5, -25.2, "-x", "Carport lights")
	HK.displayCar(cp, CFrame.new(24, G, -36.6) * CFrame.Angles(0, math.rad(90), 0), "Highland")
	HK.displayCar(cp, CFrame.new(24, G, -29) * CFrame.Angles(0, math.rad(90), 0), "Solace")
	-- clipped yew balls and box hedges along the court's walls, lanterns by the porch
	for z = -18, 38, 7 do if math.abs(z) > 6 then HL.ball(f, "YewBall", 2.4, CFrame.new(35.6, G + 1.2, z), GREEN, M.Grass) end end
	for _, z in ipairs({ -3, 8 }) do HL.lantern(f, CFrame.new(16.2, G, z), 3) end
	------------------------------------------------ back garden: lawn, rose beds round a sundial, a bench
	box(f, "GardenPath", -37, G - 0.25, -1.5, -24, G + 0.05, 1.5, STONE, M.Slate)
	box(f, "GardenPath", -33, G - 0.25, -36, -30, G + 0.05, 36, STONE, M.Slate)
	box(f, "SundialBase", -32.5, G, -1.4, -30.5, G + 2.6, 1.4, STONE, M.Limestone)
	HL.vcyl(f, "SundialPlate", 0.15, 2.0, CFrame.new(-31.5, G + 2.6, 0), Color3.fromRGB(160, 120, 60), M.Metal)
	P(f, "Gnomon", V(0.1, 0.9, 0.9), CFrame.new(-31.5, G + 3.05, 0) * CFrame.Angles(math.rad(45), 0, 0), Color3.fromRGB(120, 90, 40), M.Metal, { nc = true })
	for _, bed in ipairs({ { -36.5, -33.5, -36, -4 }, { -36.5, -33.5, 4, 36 }, { -29.5, -26, -36, -4 }, { -29.5, -26, 4, 36 } }) do
		box(f, "RoseBed", bed[1], G, bed[3], bed[2], G + 0.15, bed[4], Color3.fromRGB(96, 70, 48), M.Ground)
		for z = bed[3] + 1, bed[4] - 1, 2.2 do AM.rose(f, V((bed[1] + bed[2]) / 2 + rng:NextNumber(-0.4, 0.4), G + 0.15, z), rng) end
	end
	HL.bench(f, at(-36, G + 0.05, 10, "+x"), 4, OAK)
	for _, q in ipairs({ { -24.6, -30 }, { -24.6, 30 } }) do HL.lantern(f, CFrame.new(q[1], G, q[2]), 3) end
	-- side gardens (by the gable ends): lawn with a pair of trees each side
	for _, q in ipairs({ { -6, -34 }, { 2, -36 }, { -6, 34 }, { 2, 36 } }) do
		local m = HK.model(f, "Tree")
		HL.vcyl(m, "Trunk", 6.8, 0.9, CFrame.new(q[1], G - 0.2, q[2]), Color3.fromRGB(96, 76, 58), M.Wood)
		for k = 1, 6 do HL.ball(m, "Leaves", rng:NextNumber(3, 4), CFrame.new(q[1] + rng:NextNumber(-1.8, 1.8), G + 6 + rng:NextNumber(0, 2), q[2] + rng:NextNumber(-1.8, 1.8)), Color3.fromRGB(70, 110, 60), M.Grass, { nc = true }) end
	end
	return f
end

---------------------------------------------------------------------------------------------- the house
function AM.shell(house)
	local f = HK.model(house, "House")
	local g0 = F - 0.4
	box(f, "Plinth", -24.6, G - 1.5, -26.6, 10.6, g0, 26.6, STONE, M.Limestone)
	box(f, "Floor", -24, g0, -26, 10, F, 26, OAK, M.WoodPlanks)
	box(f, "HallFlags", -23.5, F, -5.5, 9.5, F + 0.04, 5.5, Color3.fromRGB(70, 66, 62), M.Slate, { nc = true })
	------------------------------------------------ ground floor: brick
	local LH = CG - g0
	local gF = { { -21, 3, 3, 4.5 }, { -11, 3, 3, 4.5 }, { 15, 3, 3, 4.5 }, { 20, 3, 3, 4.5 } }
	local gB = { { -15, 3, 3, 4.5 }, { -10, 2.4, 3.5, 4 }, { 12, 3, 3, 4.5 }, { 20, 3, 3, 4.5 } }
	W(f, { name = "BrickWall", axis = "z", line = 10, a = -26.5, b = 26.5, y0 = g0, h = LH, floor = F, wins = gF,
		doors = { { 0.25, 4.75, 8.4, -1, { double = true, color = DARKOAK } } }, doorName = "FrontDoor" }, BRICK, M.Brick)
	W(f, { name = "BrickWall", axis = "z", line = -24, a = -26.5, b = 26.5, y0 = g0, h = LH, floor = F, wins = gB,
		doors = { { 0.25, 4.75, 8.4, 1, { double = true, glass = true, color = DARKOAK } } }, doorName = "GardenDoor" }, BRICK, M.Brick)
	W(f, { name = "BrickWall", axis = "x", line = -26, a = -23.5, b = 9.5, y0 = g0, h = LH, floor = F }, BRICK, M.Brick)
	W(f, { name = "BrickWall", axis = "x", line = 26, a = -23.5, b = 9.5, y0 = g0, h = LH, floor = F }, BRICK, M.Brick)
	-- inner walls downstairs
	local IH = CG - g0
	W(f, { name = "Partition", axis = "x", line = -6, a = -23.5, b = 9.5, y0 = g0, h = IH, floor = F,
		doors = { { 4.6, 9.1, 8.2, -1, { color = DARKOAK } }, { -16, -11.5, 8.2, -1, { color = DARKOAK } } }, doorName = "WestDoor" })
	W(f, { name = "Partition", axis = "x", line = 6, a = -23.5, b = 9.5, y0 = g0, h = IH, floor = F,
		doors = { { 2, 6.5, 8.2, 1, { color = DARKOAK } }, { -16, -11.5, 8.2, 1, { color = DARKOAK } } }, doorName = "EastDoor" })
	W(f, { name = "Partition", axis = "z", line = -6, a = -25.5, b = -6.5, y0 = g0, h = IH, floor = F })
	W(f, { name = "Partition", axis = "z", line = -6, a = 6.5, b = 25.5, y0 = g0, h = IH, floor = F })
	------------------------------------------------ the oak staircase in the hall (rises towards the back)
	local st = HK.model(f, "Stair")
	local n = 13
	local rise = (F2 - F) / n
	local SF, SE = 4.6, -9.3
	local tr = (SF - SE) / n
	for i = 1, n do
		local x1 = SF - (i - 1) * tr
		box(st, "StairStep", x1 - tr, F, -5.5, x1, F + rise * i, -1.0, OAK, M.WoodPlanks)
	end
	PB.stairRail(st, V(SF - 0.6, F, -1.3), V(SE + 1.5, F2 - rise, -1.3), { skipNewel = { false, true } })
	------------------------------------------------ upper floor slab (jettied front and back), beams, bressumers
	for _, b in ipairs(PB.rectMinus(-25.3, 11.3, -26.5, 26.5, { { -9.3, 4.6, -5.5, -1.0 } })) do
		box(f, "UpperSlab", b[1], CG, b[3], b[2], F2 - 0.3, b[4], DARKOAK, M.Wood)
		box(f, "FloorU", b[1], F2 - 0.3, b[3], b[2], F2, b[4], OAK, M.WoodPlanks)
	end
	for x = -20.5, 7, 3 do
		if math.abs(x + 6) > 0.9 then
			local spans = (x > -9.6 and x < 4.9) and { { -25.5, -6.5 }, { -1.0 + 0.1, 25.5 } } or { { -25.5, 25.5 } }
			for _, sp in ipairs(spans) do
				for _, seg in ipairs({ { sp[1], math.min(sp[2], -6.6) }, { math.max(sp[1], -5.4), math.min(sp[2], 5.4) }, { math.max(sp[1], 6.6), sp[2] } }) do
					if seg[2] - seg[1] > 0.5 then box(f, "CeilingBeam", x - 0.3, CG - 0.6, seg[1], x + 0.3, CG - 0.02, seg[2], TIMBER, M.Wood, { nc = true }) end
				end
			end
		end
	end
	for _, x in ipairs({ -24.85, 10.85 }) do box(f, "Bressumer", x - 0.35, CG - 0.6, -26.6, x + 0.35, CG - 0.02, 26.6, TIMBER, M.Wood) end
	------------------------------------------------ upper floor: plaster and black timber (front/back walls jettied out)
	local UH = WT - F2
	local uF = { { -16, 3, 3, 4.5 }, { 2.75, 2.4, 3.5, 4 }, { 14, 3, 3, 4.5 }, { 21, 3, 3, 4.5 } }
	local uB = { { -20, 3, 3, 4.5 }, { -12, 3, 3, 4.5 }, { 0, 2.4, 4, 3.5 }, { 11, 2.4, 4, 3.5 }, { 21, 2.4, 4, 3.5 } }
	W(f, { name = "UpperWall", axis = "z", line = 10.8, a = -26.5, b = 26.5, y0 = F2, h = UH, floor = F2, wins = uF })
	W(f, { name = "UpperWall", axis = "z", line = -24.8, a = -26.5, b = 26.5, y0 = F2, h = UH, floor = F2, wins = uB })
	W(f, { name = "UpperWall", axis = "x", line = -26, a = -24.3, b = 10.3, y0 = F2, h = UH, floor = F2 })
	W(f, { name = "UpperWall", axis = "x", line = 26, a = -24.3, b = 10.3, y0 = F2, h = UH, floor = F2 })
	local function wl(list) local o = {}; for _, w in ipairs(list) do table.insert(o, { w[1] - w[2] / 2, w[1] + w[2] / 2, F2 + w[3], F2 + w[3] + w[4] }) end; return o end
	AM.timber(f, "z", 10.8, 1, -26.5, 26.5, F2, WT, wl(uF))
	AM.timber(f, "z", -24.8, -1, -26.5, 26.5, F2, WT, wl(uB))
	AM.timber(f, "x", -26, -1, -24.3, 10.3, F2, WT, {})
	AM.timber(f, "x", 26, 1, -24.3, 10.3, F2, WT, {})
	-- inner walls upstairs
	local UI = CU - F2 - 0.06
	W(f, { name = "PartitionU", axis = "x", line = -6, a = -24.3, b = 10.3, y0 = F2, h = UI, floor = F2,
		doors = { { 5.3, 9.8, 8, -1, { color = DARKOAK } }, { -14.5, -10, 8, -1, { color = DARKOAK } } }, doorName = "BedDoor" })
	W(f, { name = "PartitionU", axis = "x", line = 6, a = -24.3, b = 10.3, y0 = F2, h = UI, floor = F2,
		doors = { { 0, 4.5, 8, 1, { color = DARKOAK } } }, doorName = "MasterDoor" })
	W(f, { name = "PartitionU", axis = "z", line = -15, a = -5.5, b = 5.5, y0 = F2, h = UI, floor = F2,
		doors = { { 0.5, 5.0, 8, 1, { color = DARKOAK } } }, doorName = "BathDoor" })
	W(f, { name = "PartitionU", axis = "z", line = -6, a = -25.5, b = -6.5, y0 = F2, h = UI, floor = F2 })
	W(f, { name = "PartitionU", axis = "z", line = -6, a = 6.5, b = 25.5, y0 = F2, h = UI, floor = F2,
		doors = { { 7.5, 12, 8, -1, { color = DARKOAK } } }, doorName = "DressingDoor" })
	W(f, { name = "PartitionU", axis = "x", line = 17, a = -24.3, b = -6.5, y0 = F2, h = UI, floor = F2,
		doors = { { -17, -12.5, 8, 1, { color = DARKOAK } } }, doorName = "EnsuiteDoor" })
	box(f, "UpperCeiling", -24.3, CU - 0.06, -25.5, 10.3, CU, 25.5, PLASTER, M.Plaster, { nc = true })
	-- rail round the stair hole upstairs (its long open side and the front end; the top of the flight stays open)
	PB.stairRail(st, V(-8.9, F2, -0.65), V(4.95, F2, -0.65))
	PB.stairRail(st, V(4.95, F2, -5.15), V(4.95, F2, -0.65), { skipNewel = { false, true } })
	------------------------------------------------ the roof: steep tiled planes, plastered gables, three chimneys
	local rf = HK.model(f, "Roof")
	local RX, RH = -7, WT + 13.3
	plank(rf, "RoofTiles", V(11.9, WT - 0.2, 0), V(RX, RH, 0), 54.4, 0.6, TILE, M.ClayRoofTiles)
	plank(rf, "RoofTiles", V(-25.9, WT - 0.2, 0), V(RX, RH, 0), 54.4, 0.6, TILE, M.ClayRoofTiles)
	box(rf, "Ridge", RX - 0.5, RH - 0.1, -27.3, RX + 0.5, RH + 0.5, 27.3, HL.tint(TILE, -0.15), M.ClayRoofTiles)
	HS.tri3(rf, V(10.8, WT, 25.5), V(-24.8, WT, 25.5), V(RX, RH - 0.6, 25.5), 1, PLASTER, M.Plaster, "Gable")
	HS.tri3(rf, V(10.8, WT, -26.5), V(-24.8, WT, -26.5), V(RX, RH - 0.6, -26.5), 1, PLASTER, M.Plaster, "Gable")
	for _, z in ipairs({ -26.6, 26.6 }) do
		box(rf, "GableBeam", -24.9, WT - 0.15, z - 0.12, 10.9, WT + 0.15, z + 0.12, TIMBER, M.Wood, { nc = true })
		box(rf, "KingPost", RX - 0.15, WT, z - 0.12, RX + 0.15, RH - 1.2, z + 0.12, TIMBER, M.Wood, { nc = true })
		for _, sx in ipairs({ -1, 1 }) do
			local xa = RX + sx * 9
			box(rf, "GableStud", xa - 0.15, WT, z - 0.12, xa + 0.15, WT + 13.3 * (1 - 9 / 17.8) - 1.0, z + 0.12, TIMBER, M.Wood, { nc = true })
		end
	end
	for _, c in ipairs({ { 2, -1 }, { 2, 1 }, { -15, -1 } }) do
		local x, sd = c[1], c[2]
		local z0 = sd > 0 and 26.5 or -28.1
		local roofAt = WT + 13.3 * (1 - math.abs(x - RX) / 18.8)
		box(rf, "Chimney", x - 1.8, G - 1, z0, x + 1.8, roofAt + 3.4, z0 + 1.6, BRICK, M.Brick)
		box(rf, "ChimneyCap", x - 2.0, roofAt + 3.4, z0 - 0.2, x + 2.0, roofAt + 3.8, z0 + 1.8, STONE, M.Limestone)
		for _, dx in ipairs({ -0.8, 0.8 }) do HL.vcyl(rf, "ChimneyPot", 1.4, 0.8, CFrame.new(x + dx, roofAt + 3.8, z0 + 0.8), Color3.fromRGB(170, 90, 60), M.Slate) end
	end
	------------------------------------------------ gabled porch over the front door
	local po = HK.model(f, "Porch")
	for _, z in ipairs({ -0.8, 5.8 }) do
		box(po, "PorchPost", 14.8, F, z - 0.3, 15.4, F + 7.2, z + 0.3, OAK, M.Wood)
		box(po, "PorchBrace", 13.0, F + 6.4, z - 0.15, 14.8, F + 6.8, z + 0.15, OAK, M.Wood, { nc = true })
	end
	box(po, "PorchBeam", 10.5, F + 7.2, -1.1, 15.6, F + 7.7, -0.5, OAK, M.Wood)
	box(po, "PorchBeam", 10.5, F + 7.2, 5.5, 15.6, F + 7.7, 6.1, OAK, M.Wood)
	plank(po, "PorchRoof", V(13.7, F + 7.7, -1.6), V(13.7, F + 8.9, 2.5), 4.8, 0.4, TILE, M.ClayRoofTiles)
	plank(po, "PorchRoof", V(13.7, F + 7.7, 6.6), V(13.7, F + 8.9, 2.5), 4.8, 0.4, TILE, M.ClayRoofTiles)
	HS.tri3(po, V(15.6, F + 7.7, -1.0), V(15.6, F + 7.7, 6.0), V(15.6, F + 8.7, 2.5), 0.3, PLASTER, M.Plaster, "PorchGable")
	return f
end

---------------------------------------------------------------------------------------------- rooms
function AM.rooms(house)
	local R = HK.model(house, "Rooms")
	------------------------------------------------ hall (x -23.5..9.5, z -5.5..5.5; the stair along z -5.5..-1)
	do
		local m, g = HK.model(R, "Hall"), "AM_Hall"
		HL.console(m, at(-4.75, F, 4.6, "-z"), 3, DARKOAK)
		PB.mirror(m, at(-4.75, F + 6.2, 5.38, "-z"), 2.4, 3)
		HL.tableLamp(m, at(-5.6, F + 2.47, 4.6, "-z"), g, 1.3)
		HL.bench(m, at(-19.95, F, -4.6, "+z"), 7.1, BURG)
		HL.art(m, at(-19.95, F + 6.8, -5.38, "+z"), 3.6, 2, 601)
		HL.rug(m, at(-2, F + 0.04, 2.25, "-z"), 10, 4.6, BURG, GOLD)
		HL.chandelier(m, g, -2, CG, 2.5, 2.4, 2.2)
		HL.chandelier(m, g, -16, CG, 0, 2.2, 2)
		sw(m, g, 9.44, F + 4.5, -0.4, "-x", "Hall lights")
	end
	------------------------------------------------ library (x -5.5..9.5, z -25.5..-6.5)
	do
		local m, g = HK.model(R, "Library"), "AM_Library"
		for _, z in ipairs({ -22.33, -16.0, -9.67 }) do HK.bookshelf(m, at(-4.8, F, z, "+x"), 6.3, 8.6, DARKOAK) end
		HK.fireplace(m, at(-0.6, F, -25.5, "+z"), 4, g)
		HL.art(m, at(-0.6, F + 7.4, -25.38, "+z"), 3.6, 2, 602)
		HL.sofa(m, at(0.2, F, -8.4, "+z"), 8.44, GREEN, GOLD)
		local dk = HK.desk(m, at(8.2, F, -16, "-x"), 4, DARKOAK)
		noKids(dk, "Chair")
		HL.tableLamp(m, at(8.6, F + 2.6, -17.3, "-x"), g, 1.3)
		HL.rug(m, at(2, F, -16, "-z"), 8, 6, BURG, NAVY)
		HL.chandelier(m, g, 2, CG, -16, 2.4, 2)
		sw(m, g, 9.44, F + 4.5, -12.0, "-x", "Library lights")
	end
	------------------------------------------------ drawing room (x -5.5..9.5, z 6.5..25.5): a grand piano, the fire with a
	-- small sofa either side, a sideboard in the corner by the door
	do
		local m, g = HK.model(R, "Drawing"), "AM_Drawing"
		-- an upright piano against the front wall (its bench as wide as the piano), a long sofa on the inner wall
		box(m, "PianoBody", 7.5, F, 11.5, 9.5, F + 4.4, 16.5, Color3.fromRGB(24, 22, 24), M.SmoothPlastic)
		box(m, "PianoKeys", 6.9, F + 2.6, 11.7, 7.5, F + 2.8, 16.3, Color3.fromRGB(240, 238, 230), M.SmoothPlastic)
		box(m, "PianoLid", 7.4, F + 4.4, 11.4, 9.5, F + 4.6, 16.6, Color3.fromRGB(30, 28, 30), M.SmoothPlastic)
		HL.bench(m, at(6.0, F, 14, "+x"), 5, Color3.fromRGB(24, 22, 24))
		HL.sofa(m, at(-3.6, F, 10.08, "+x"), 7, GREEN, GOLD)
		HK.fireplace(m, at(2, F, 25.5, "-z"), 4, g)
		HL.art(m, at(2, F + 7.4, 25.38, "-z"), 3.6, 2, 603)
		HL.sofa(m, at(-3.6, F, 23.6, "-z"), 3.6, NAVY, GOLD)
		HL.sofa(m, at(7.4, F, 23.6, "-z"), 3.6, NAVY, GOLD)
		HL.console(m, at(8.6, F, 9.0, "-x"), 4.9, DARKOAK)
		HL.tableLamp(m, at(8.6, F + 2.47, 10.4, "-x"), g, 1.3)
		HL.rug(m, at(2, F, 16, "-z"), 10, 8, NAVY, GOLD)
		HL.chandelier(m, g, 2, CG, 16, 2.6, 2.2)
		sw(m, g, 0.6, F + 4.5, 6.56, "+z", "Drawing room lights")
	end
	------------------------------------------------ dining room (x -23.5..-6.5, z 6.5..25.5)
	do
		local m, g = HK.model(R, "Dining"), "AM_Dining"
		local dt = HL.diningTable(m, CFrame.new(-15, F, 16) * CFrame.Angles(0, math.rad(90), 0), 9, 3.4, 3, DARKOAK, LINEN)
		for _, c in ipairs(dt:GetChildren()) do if c:IsA("Model") and c.Name:match("Chair") then c:Destroy() end end
		for _, p in ipairs(dt:GetDescendants()) do if p.Name == "Runner" then p:Destroy() elseif p.Name == "PedestalCap" then p.CFrame = p.CFrame * CFrame.new(0, -0.04, 0) end end
		HL.bench(m, at(-17.6, F, 16, "+x"), 9, BURG)
		HL.bench(m, at(-12.4, F, 16, "-x"), 9, BURG)
		HL.plant(m, at(-22.5, F, 24.5, "+x"), 4, Color3.fromRGB(150, 80, 60))
		HL.plant(m, at(-7.5, F, 24.5, "-x"), 4, Color3.fromRGB(150, 80, 60))
		HL.art(m, at(-15, F + 6.8, 25.38, "-z"), 5, 2.6, 604)
		HL.chandelier(m, g, -15, CG, 13.5, 2.4, 2.2)
		HL.chandelier(m, g, -15, CG, 18.5, 2.4, 2.2)
		sw(m, g, -10.6, F + 4.5, 6.56, "+z", "Dining room lights")
	end
	------------------------------------------------ kitchen (x -23.5..-6.5, z -25.5..-6.5)
	do
		local m, g = HK.model(R, "Kitchen"), "AM_Kitchen"
		HL.kitchen(m, at(-15, F, -24.25, "+z"), 16.8, Color3.fromRGB(70, 92, 76), Color3.fromRGB(236, 230, 218), g)
		HK.fridge(m, at(-22.1, F, -21.3, "+x"))
		local isl = HL.island(m, CFrame.new(-15, F, -15.5), 6, 3, Color3.fromRGB(70, 92, 76), Color3.fromRGB(236, 230, 218), TIMBER)
		for _, c in ipairs(isl:GetChildren()) do if c:IsA("Model") then c:Destroy() end end
		for _, x in ipairs({ -17, -13 }) do HK.pendant(m, g, x, CG, -15.5, 3.4, Color3.fromRGB(255, 220, 160)) end
		sw(m, g, -10.6, F + 4.5, -6.56, "-z", "Kitchen lights")
	end
	------------------------------------------------ upstairs: family bathroom (x -24.3..-15.5, z -5.5..5.5)
	do
		local m, g = HK.model(R, "Bath"), "AM_Bath"
		local tub = HL.bathtub(m, CFrame.new(-18.475, F2, -4.05) * CFrame.Angles(0, math.rad(90), 0), 5.95, 2.8, g)
		VS.tubDeck(m, tub, -24.3, -5.5, -21.45, -2.65, F2)
		HL.vanity(m, at(-23.2, F2, -1.35, "+x"), 2.4, g)
		PB.wallToilet(m, at(-24.3, F2, 0.7, "+x"))
		box(m, "LinenCupboard", -24.3, F2, 1.45, -22.15, F2 + 7.4, 5.5, LINEN, M.Wood)
		HK.ceilingLight(m, g, -19, CU - 0.06, 0, 12)
		sw(m, g, -15.56, F2 + 4.5, -1.0, "-x", "Lights")
	end
	------------------------------------------------ landing + corridor
	do
		local m, g = HK.model(R, "Landing"), "AM_Landing"
		HL.art(m, at(-14.38, F2 + 6.8, -2.5, "+x"), 2.6, 2.2, 605)
		HL.rug(m, at(-2, F2, 2.6, "-z"), 18, 4.4, BURG, GOLD)
		for _, x in ipairs({ -11, 0, 7.5 }) do HK.ceilingLight(m, g, x, CU - 0.06, 2.5, 12) end
		sw(m, g, -14.44, F2 + 4.5, 4.4, "+x", "Landing lights")
	end
	------------------------------------------------ bedroom 2 (front, x -5.5..10.3, z -25.5..-6.5)
	do
		local m, g = HK.model(R, "Bedroom2"), "AM_Bed2"
		HL.bed(m, at(-2.7, F2, -22.1, "+z"), 5, 5.4, DARKOAK, LINEN, GREEN)
		HL.nightstand(m, at(1.05, F2, -24.65, "+z"), DARKOAK, g)
		HL.wardrobe(m, at(-2.9, F2, -7.6, "-z"), 5.1, 8, DARKOAK)
		HL.wardrobe(m, at(2.3, F2, -7.6, "-z"), 5.1, 8, DARKOAK)
		HL.art(m, at(-2.7, F2 + 7.0, -25.38, "+z"), 3, 1.6, 606)
		HK.ceilingLight(m, g, 3, CU - 0.06, -16, 14)
		sw(m, g, 10.24, F2 + 4.5, -11.6, "-x", "Lights")
	end
	------------------------------------------------ bedroom 3 (back, x -24.3..-6.5, z -25.5..-6.5)
	do
		local m, g = HK.model(R, "Bedroom3"), "AM_Bed3"
		HL.bed(m, at(-21.5, F2, -22.1, "+z"), 5, 5.4, OAK, LINEN, NAVY)
		HL.nightstand(m, at(-17.75, F2, -24.65, "+z"), OAK, g)
		HL.wardrobe(m, at(-21.95, F2, -7.6, "-z"), 4.6, 8, OAK)
		HL.wardrobe(m, at(-17.25, F2, -7.6, "-z"), 4.6, 8, OAK)
		HL.console(m, at(-7.4, F2, -18, "-x"), 4, OAK)
		PB.mirror(m, at(-6.62, F2 + 5.8, -18, "-x"), 2.6, 3)
		HL.art(m, at(-21.5, F2 + 7.0, -25.38, "+z"), 3, 1.6, 607)
		HK.ceilingLight(m, g, -15, CU - 0.06, -16, 14)
		sw(m, g, -9.4, F2 + 4.5, -6.56, "-z", "Lights")
	end
	------------------------------------------------ master bedroom (front, x -5.5..10.3, z 6.5..25.5)
	do
		local m, g = HK.model(R, "Master"), "AM_Master"
		HL.bed(m, at(-2.5, F2, 22.1, "-z"), 5.4, 5.4, DARKOAK, LINEN, BURG)
		HL.nightstand(m, at(1.45, F2, 24.65, "-z"), DARKOAK, g)
		HL.console(m, at(9.4, F2, 13.5, "-x"), 5, DARKOAK)
		PB.mirror(m, at(10.18, F2 + 5.8, 13.5, "-x"), 2.6, 3)
		HL.art(m, at(-2.5, F2 + 7.0, 25.38, "-z"), 3.4, 1.6, 608)
		HL.rug(m, at(1, F2, 15, "-z"), 9, 6, BURG, GOLD)
		HL.chandelier(m, g, 2, CU - 0.06, 15, 2.4, 2)
		sw(m, g, 4.9, F2 + 4.5, 6.56, "+z", "Bedroom lights")
	end
	------------------------------------------------ dressing room (x -24.3..-6.5, z 6.5..16.5)
	do
		local m, g = HK.model(R, "Dressing"), "AM_Dressing"
		HL.wardrobe(m, at(-21.075, F2, 7.6, "+z"), 6.35, 8, DARKOAK)
		HL.wardrobe(m, at(-14.625, F2, 7.6, "+z"), 6.35, 8, DARKOAK)
		HL.wardrobe(m, at(-20.85, F2, 15.4, "-z"), 6.8, 8, DARKOAK)
		PB.mirror(m, at(-6.62, F2 + 4.4, 14.5, "-x"), 2.2, 5)
		HK.ceilingLight(m, g, -15, CU - 0.06, 11.5, 12)
		sw(m, g, -6.56, F2 + 4.5, 13.0, "-x", "Lights")
	end
	------------------------------------------------ master bathroom (x -24.3..-6.5, z 17.5..25.5)
	do
		local m, g = HK.model(R, "MasterBath"), "AM_MasterBath"
		local tub = HL.bathtub(m, CFrame.new(-22.9, F2, 22.525), 5.95, 2.8, g)
		VS.tubDeck(m, tub, -24.3, 17.5, -21.5, 19.55, F2)
		HL.shower(m, at(-9.4, F2, 20.4, "-x"), 5.8, g)
		HL.vanity(m, at(-14.75, F2, 24.4, "-z"), 13.3, g, true)
		PB.wallToilet(m, at(-7.25, F2, 25.5, "-z"))
		HK.ceilingLight(m, g, -15, CU - 0.06, 21, 14)
		sw(m, g, -18.0, F2 + 4.5, 17.56, "+z", "Lights")
	end
	return R
end

---------------------------------------------------------------------------------------------- build
function AM.build(hs)
	HS = hs
	local L = HS.L
	HK, HL, PB, VS, KH = L.HK, L.HL, L.PB, L.VS, L.KH
	P = HK.P
	local S = AM.SPOT
	local T = HS.frame(V(0, 0, 0), V(S.x, S.y, S.z), S.rot)
	AM.T = T
	local x0, x1, z0, z1 = HS.rect(T, -38.4, 38.4, -42.4, 42.4)
	HS.addShape({ kind = "pad", name = "AshworthPad", x0 = x0, x1 = x1, z0 = z0, z1 = z1, y = S.y })
	local d = HS.prepDrive({ name = "Ashworth", road = AM.DRIVE.road, pts = AM.DRIVE.pts, yEnd = S.y, w = AM.DRIVE.w })
	HS.driveShape(d)
	AM.drive = d
	local bx0, bx1, bz0, bz1 = x0 - 44, x1 + 44, z0 - 44, z1 + 44
	for _, p in ipairs(d.dense) do bx0 = math.min(bx0, p.X - 30); bx1 = math.max(bx1, p.X + 30); bz0 = math.min(bz0, p.Z - 30); bz1 = math.max(bz1, p.Z + 30) end
	HS.writeTerrain(bx0, bz0, bx1, bz1)
	HS.pressRoads(bx0, bz0, bx1, bz1)
	local house = L.HH.root("AshworthManor")
	for _, step in ipairs({ "site", "shell", "rooms" }) do AM[step](house); task.wait() end
	HS.flatDecor(house)
	HS.place(house, T)
	HS.clearMouth(d)
	HS.buildDrive(house:FindFirstChild("Site"), d, { color = GRAVEL, mat = M.Pebble, kerb = STONE, kerbMat = M.Limestone, noKerbEnd = 0 })
	return house
end

return AM
