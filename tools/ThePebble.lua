-- The Pebble (Highcrest medium house 11): a futuristic white house with rounded corners, round windows and a glass
-- bubble lounge. Shell, roof and floor are GeometryService shapes. Round 41.
local PE = {}
local V = Vector3.new
local M = Enum.Material
local HK, HL, PB, VS, KH, P
function PE.init(hk, hl, pb, vs, kh, hh) HK = hk; HL = hl; PB = pb; VS = vs; KH = kh; PE.HH = hh; P = hk.P end

PE.G = 3.4
PE.F = 4.2
PE.PLOT = { x0 = 1056, x1 = 1108, z0 = -110, z1 = -64 }
PE.H = { x0 = 1066, x1 = 1096, z0 = -98, z1 = -80, r = 4 }
PE.DOME = { x = 1081, z = -100, r = 8 }

local WHITE = Color3.fromRGB(246, 246, 244)
local PEARL = Color3.fromRGB(232, 234, 236)
local GREY = Color3.fromRGB(150, 152, 156)
local DARK = Color3.fromRGB(44, 46, 50)
local GLASS = Color3.fromRGB(180, 214, 230)
local TEAL = Color3.fromRGB(60, 170, 180)
local WARM = Color3.fromRGB(255, 230, 200)
local GS = game:GetService("GeometryService")

local function box(...) return VS.box(...) end
local function at(x, y, z, d) return PB.at(x, y, z, d) end
local function sw(parent, g, x, y, z, d, label) return HK.switch(parent, g, at(x, y, z, d), label) end
local function raw(name, shape, size, cf, col, mat)
	local p = Instance.new("Part"); p.Name = name; p.Anchored = true; p.TopSurface = 0; p.BottomSurface = 0
	if shape then p.Shape = shape end
	p.Size = size; p.CFrame = cf; p.Color = col; p.Material = mat
	return p
end
local CY, BA = Enum.PartType.Cylinder, Enum.PartType.Ball
local function vcyl(name, r, y0, y1, x, z, col, mat) return raw(name, CY, V(y1 - y0, r * 2, r * 2), CFrame.new(x, (y0 + y1) / 2, z) * CFrame.Angles(0, 0, math.rad(90)), col, mat) end
-- rounded-rectangle solid (list of parts) inset by d
local function rrect(y0, y1, d, col, mat)
	local H = PE.H
	local r = H.r - d
	local t = {}
	table.insert(t, raw("A", nil, V(H.x1 - H.x0 - 2 * H.r, y1 - y0, H.z1 - H.z0 - 2 * d), CFrame.new((H.x0 + H.x1) / 2, (y0 + y1) / 2, (H.z0 + H.z1) / 2), col, mat))
	table.insert(t, raw("B", nil, V(H.x1 - H.x0 - 2 * d, y1 - y0, H.z1 - H.z0 - 2 * H.r), CFrame.new((H.x0 + H.x1) / 2, (y0 + y1) / 2, (H.z0 + H.z1) / 2), col, mat))
	for _, c in ipairs({ { H.x0 + H.r, H.z0 + H.r }, { H.x1 - H.r, H.z0 + H.r }, { H.x0 + H.r, H.z1 - H.r }, { H.x1 - H.r, H.z1 - H.r } }) do
		table.insert(t, vcyl("C", r, y0, y1, c[1], c[2], col, mat))
	end
	return t
end
local function union(list, name, parent)
	local first = table.remove(list, 1)
	local res = GS:UnionAsync(first, list, { CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false })
	local u = res[1]; u.Name = name; u.Anchored = true
	if parent then u.Parent = parent end
	return u
end
local function subtract(part, cutters, name, parent)
	local res = GS:SubtractAsync(part, cutters, { CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false })
	local u = res[1]; u.Name = name; u.Anchored = true
	if parent then u.Parent = parent end
	return u
end

function PE.terrain()
	local T = workspace.Terrain
	local p = PE.PLOT
	local reg = Region3.new(V(1052, -8, -112), V(1132, 20, -60))
	local mats, occ = T:ReadVoxels(reg, 4)
	local sx, sy, sz = mats.Size.X, mats.Size.Y, mats.Size.Z
	for i = 1, sx do
		local x = 1052 + (i - 0.5) * 4
		for k = 1, sz do
			local z = -112 + (k - 0.5) * 4
			local inPlot = x > p.x0 and x < p.x1 and z > p.z0 and z < p.z1
			local drive = x > p.x1 - 2 and x < 1124 and z > -84 and z < -68
			if inPlot or drive then
				local bare = drive or (x > 1064 and x < 1098 and z > -108 and z < -78) or (x > 1084 and x < 1108 and z > -80 and z < -64)
				for j = 1, sy do
					local yb = -8 + (j - 1) * 4
					local o = math.clamp((PE.G - 2.3 - yb) / 4, 0, 1)
					mats[i][j][k] = o > 0 and (bare and M.Ground or M.Grass) or M.Air
					occ[i][j][k] = o
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, mats, occ)
end
function PE.clearKerbs()
	local bk = game.ServerStorage:FindFirstChild("HighcrestBackup")
	local keep = bk:FindFirstChild("PebbleKerbs") or Instance.new("Folder")
	keep.Name = "PebbleKerbs"; keep.Parent = bk
	for _, d in ipairs(workspace:GetPartBoundsInBox(CFrame.new(1126, 4, -76), V(14, 10, 14))) do
		local full = d:GetFullName()
		if full:find("Rich_BackRoad") and (d.Name == "Kerb" or full:find("LampPost")) then
			local m = d.Parent and d.Parent.Name == "LampPost" and d.Parent or d
			m:SetAttribute("From", m.Parent:GetFullName()); m.Parent = keep
		end
	end
end

PE.WINDOWS = {
	{ "S", 1071.5, 4.5, 1.5 }, { "S", 1075.5, 4.5, 1.5 }, { "S", 1088.5, 4.5, 1.5 },
	{ "W", -89, 4.6, 2.2 }, { "N", 1087, 5.6, 1.2 }, { "N", 1090.5, 5.6, 1.2 }, { "E", -91, 6.0, 1.1 },
}
local function wcf(side, u, y)
	local H = PE.H
	if side == "S" then return CFrame.new(u, y, H.z0 + 0.4) * CFrame.Angles(0, math.rad(90), 0), CFrame.new(u, y, H.z0 - 0.1) * CFrame.Angles(0, math.rad(90), 0) end
	if side == "N" then return CFrame.new(u, y, H.z1 - 0.4) * CFrame.Angles(0, math.rad(90), 0), CFrame.new(u, y, H.z1 + 0.1) * CFrame.Angles(0, math.rad(90), 0) end
	if side == "W" then return CFrame.new(H.x0 + 0.4, y, u), CFrame.new(H.x0 - 0.1, y, u) end
	return CFrame.new(H.x1 - 0.4, y, u), CFrame.new(H.x1 + 0.1, y, u)
end

function PE.shell(house)
	local G, F, H, D = PE.G, PE.F, PE.H, PE.DOME
	local f = HK.model(house, "House")
	local TOP = F + 9
	local O = union(rrect(G - 0.3, TOP, 0, WHITE, M.SmoothPlastic), "Outer")
	local I = union(rrect(G - 0.6, TOP + 0.3, 0.8, WHITE, M.SmoothPlastic), "Inner")
	local cut = { I }
	for _, w in ipairs(PE.WINDOWS) do
		local c = wcf(w[1], w[2], F + w[3])
		table.insert(cut, raw("Hole", CY, V(3, w[4] * 2, w[4] * 2), c, WHITE, M.SmoothPlastic))
	end
	table.insert(cut, raw("DoorHole", nil, V(4.4, 7.4, 2.4), CFrame.new(1081, F + 3.7, H.z1 - 0.4), WHITE, M.SmoothPlastic))
	table.insert(cut, raw("DomeHole", nil, V(4, 7.0, 2.4), CFrame.new(1081, F + 3.5, H.z0 + 0.4), WHITE, M.SmoothPlastic))
	local wall = subtract(O, cut, "PebbleWall", f)
	wall.Color = WHITE; wall.Material = M.SmoothPlastic
	-- round windows: glass + a white ring outside
	for _, w in ipairs(PE.WINDOWS) do
		local c, ring = wcf(w[1], w[2], F + w[3])
		local gl = raw("RoundGlass", CY, V(0.8, w[4] * 2 - 0.04, w[4] * 2 - 0.04), c, GLASS, M.Glass)
		gl.Transparency = 0.45; gl.Parent = f
		local r0 = raw("R", CY, V(0.2, w[4] * 2 + 0.6, w[4] * 2 + 0.6), ring, PEARL, M.SmoothPlastic)
		local r1 = raw("R", CY, V(0.4, w[4] * 2, w[4] * 2), ring, PEARL, M.SmoothPlastic)
		local rg = subtract(r0, { r1 }, "WindowRing", f); rg.Color = DARK; rg.Material = M.Metal
	end
	-- floor + roof with a round skylight
	local fl = union(rrect(G - 0.3, F, 0.8, PEARL, M.SmoothPlastic), "Floor", f)
	fl.Color = PEARL; fl.Material = M.Marble
	local ro = union(rrect(TOP, TOP + 0.8, -0.4, WHITE, M.SmoothPlastic), "R")
	local roof = subtract(ro, { vcyl("S", 2.4, TOP - 1, TOP + 2, 1074, -89, WHITE, M.SmoothPlastic) }, "Roof", f)
	roof.Color = WHITE; roof.Material = M.SmoothPlastic
	local sk = vcyl("Skylight", 2.38, TOP, TOP + 0.8, 1074, -89, GLASS, M.Glass); sk.Transparency = 0.4; sk.Parent = f
	local band = union(rrect(TOP + 0.8, TOP + 1.0, -0.2, TEAL, M.Neon), "R")
	local bandIn = union(rrect(TOP + 0.7, TOP + 1.1, 0.4, TEAL, M.Neon), "R")
	local lip = subtract(band, { bandIn }, "RoofLip", f); lip.Color = PEARL; lip.Material = M.SmoothPlastic
	-- glass bubble lounge (a half sphere on the south side)
	local outerHouse = union(rrect(G - 2, TOP + 2, 0, WHITE, M.SmoothPlastic), "R")
	local b0 = raw("B", BA, V(D.r * 2, D.r * 2, D.r * 2), CFrame.new(D.x, F, D.z), GLASS, M.Glass)
	local b1 = raw("B", BA, V(D.r * 2 - 0.8, D.r * 2 - 0.8, D.r * 2 - 0.8), CFrame.new(D.x, F, D.z), GLASS, M.Glass)
	local below = raw("B", nil, V(20, 10, 20), CFrame.new(D.x, F - 5, D.z), GLASS, M.Glass)
	local dome = subtract(b0, { b1, below, outerHouse }, "BubbleGlass", f)
	dome.Color = GLASS; dome.Material = M.Glass; dome.Transparency = 0.55
	local dfl = subtract(vcyl("B", D.r, G - 0.3, F, D.x, D.z, PEARL, M.Marble), { outerHouse }, "BubbleFloor", f)
	dfl.Color = PEARL; dfl.Material = M.Marble
	local curb = subtract(vcyl("B", D.r + 0.3, G - 0.3, F + 0.3, D.x, D.z, WHITE, M.SmoothPlastic), { vcyl("B", D.r, G - 1, F + 1, D.x, D.z, WHITE, M.SmoothPlastic), outerHouse }, "BubbleCurb", f)
	curb.Color = WHITE; curb.Material = M.SmoothPlastic
	-- front door + step
	PB.doorA(f, "FrontDoor", "x", H.z1 - 0.4, 1078.8, 1083.2, F, 7.4, -1, { color = TEAL, frame = DARK, mode = "Auto", t = 0.8, flush = true })
	for _, d in ipairs(f:GetChildren()) do if d:IsA("Model") and d.Name == "FrontDoor" then d:SetAttribute("Range", 9) end end
	local st = vcyl("DoorStep", 2.2, G, F - 0.4, 1081, H.z1 + 1.6, PEARL, M.SmoothPlastic); st.Parent = f
	-- partitions
	local IH = 9
	PB.wallA(f, "Partition", "z", 1084, H.z0 + 0.8, H.z1 - 0.8, F, IH, WHITE, M.SmoothPlastic, { { -96.9, -93.7, 0, 7.4 }, { -86.2, -82, 0, 7.4 } }, 0.6)
	PB.wallA(f, "Partition", "x", -88.5, 1084.3, H.x1 - 0.8, F, IH, WHITE, M.SmoothPlastic, {}, 0.6)
	local DO = { color = WHITE, frame = PEARL, t = 0.6, flush = true }
	PB.doorA(f, "BedroomDoor", "z", 1084, -96.9, -93.7, F, 7.4, 1, DO)
	PB.doorA(f, "BathDoor", "z", 1084, -86.2, -82, F, 7.4, 1, DO)
	return f
end

function PE.rooms(house)
	local F = PE.F
	local CE = F + 9
	local R = HK.model(house, "Rooms")
	do
		local m, g = HK.model(R, "Living"), "PE_Living"
		-- round 43c: sofa along the west wall, open floor everywhere else
		HL.rug(m, at(1071.5, F, -90.2, "-x"), 6, 5, Color3.fromRGB(220, 222, 226), TEAL)
		HL.sofa(m, at(1074.1, F, -90.3, "-x"), 5.6, WHITE, TEAL)
		HK.bookshelf(m, at(1083.1, F, -88.6, "-x"), 3.4, 7, WHITE)
		local kr = HL.kitchen(m, at(1075.9, F, -82.1, "-z"), 4.6, WHITE, DARK, g)
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") and d.Name == "Hob" then d.CFrame = d.CFrame + V(0, 0.07, 0) end
			if d:IsA("BasePart") and (d.Name == "Uppers" or d.Name == "HoodChimney" or d.Name == "UnderLight" or (d.Name == "Handle" and d.Position.Y > F + 5)) then d:Destroy() end
		end
		for _, x in ipairs({ 1073.4, 1076.6 }) do HK.pendant(m, g, x, CE, -84.2, 3, WARM) end
		HK.ceilingLight(m, g, 1079, CE, -90, 14)
		sw(m, g, 1078.9, F + 4.5, -80.8 - 0.06, "-z", "Living room lights")
	end
	do
		local m, g = HK.model(R, "Bedroom"), "PE_Bedroom"
		HL.bed(m, at(1087.67, F, -90.82, "+x"), 3.4, 5.4, WHITE, PEARL, TEAL)
		HK.ceilingLight(m, g, 1089.5, CE, -93, 12)
		sw(m, g, 1084.36, F + 4.5, -90.6, "+x", "Lights")
	end
	do
		local b, gb = HK.model(R, "Bath"), "PE_Bath"
		PB.wallToilet(b, at(1090.9, F, -88.2, "+z"))
		HL.vanity(b, at(1089.25, F, -87.1, "+z"), 1.6, gb)
		HL.towelRail(b, at(1086.4, F, -87.86, "+z"))
		HK.ceilingLight(b, gb, 1090, CE, -84.5, 8)
		sw(b, gb, 1084.36, F + 4.5, -81.6, "+x", "Lights")
	end
	do
		local m, g = HK.model(R, "Bubble"), "PE_Bubble"
		-- a round rug and two bean bags to flop into (soft: you can walk through them)
		HL.rug(m, at(1081, F, -102.6, "-z"), 6, 4, Color3.fromRGB(220, 222, 226), TEAL)
		-- a low planter of succulents along the far glass
		box(m, "GlassPlanter", 1077.5, F, -106.6, 1084.5, F + 1.0, -105.0, WHITE, M.SmoothPlastic)
		for _, x in ipairs({ 1075.5 }) do
			box(m, "GlassPlanter", x - 0.6, F, -100.6, x + 0.6, F + 1.0, -99.4, WHITE, M.SmoothPlastic)
			HL.ball(m, "Succulent", 0.9, CFrame.new(x, F + 1.25, -100), Color3.fromRGB(110, 160, 120), M.Grass, { nc = true })
		end
		for k = 0, 5 do HL.ball(m, "Succulent", 0.9, CFrame.new(1078.2 + k * 1.12, F + 1.25, -105.8), Color3.fromRGB(110, 160, 120), M.Grass, { nc = true }) end
		for _, x in ipairs({ 1078.6, 1083.4 }) do
			local bb = HL.ball(m, "BeanBag", 2.4, CFrame.new(x, F + 0.9, -103.4), TEAL, Enum.Material.Fabric)
			if bb and bb:IsA("BasePart") then bb.Size = Vector3.new(2.6, 1.8, 2.6); bb.CanCollide = false end
		end
	end
	return R
end

function PE.site(house)
	local G = PE.G
	local f = HK.model(house, "Site")
	local rng = Random.new(1111)
	local p = PE.PLOT
	local wl = HK.model(f, "Walls")
	local function wall(x0, z0, x1, z1) box(wl, "PlotWall", x0, G, z0, x1, G + 2.6, z1, WHITE, M.SmoothPlastic) end
	wall(p.x0, p.z0, p.x1, p.z0 + 0.6); wall(p.x0, p.z1 - 0.6, p.x1, p.z1); wall(p.x0, p.z0 + 0.6, p.x0 + 0.6, p.z1 - 0.6)
	wall(p.x1 - 0.6, p.z0 + 0.6, p.x1, -81); wall(p.x1 - 0.6, -71, p.x1, p.z1 - 0.6)
	for _, z in ipairs({ -81.6, -70.4 }) do local c = vcyl("GatePier", 0.9, G, G + 4, p.x1 - 0.3, z, PEARL, M.SmoothPlastic); c.Parent = wl end
	box(f, "DrivePaving", p.x1 - 12, G - 0.25, -80, 1123, G, -72, GREY, M.Concrete)
	box(f, "Parking", 1086, G - 0.25, -79, p.x1 - 12, G, -66, GREY, M.Concrete)
	HK.displayCar(f, CFrame.new(1092, G, -71.5) * CFrame.Angles(0, math.rad(90), 0), "Vireo")
	for k = 0, 3 do local s = vcyl("SteppingStone", 0.9, G - 0.1, G + 0.08, 1084.2 - k * 0.0 + (k == 0 and 0 or 0), -77.4 - 0 * k, PEARL, M.SmoothPlastic); s.CFrame = s.CFrame + V(-k * 0, 0, 0); if k > 0 then s:Destroy() else s.Parent = f end end
	-- white gravel ring + round topiary + palms
	local gd = HK.model(f, "Garden")
	for _, t in ipairs({ { 1060, -70 }, { 1062, -104 }, { 1102, -104 }, { 1060, -88 }, { 1100, -92 } }) do
		local pot = vcyl("Planter", 1.2, G, G + 1.2, t[1], t[2], WHITE, M.SmoothPlastic); pot.Parent = gd
		HL.ball(gd, "Topiary", 2.0, CFrame.new(t[1], G + 2.1 + rng:NextNumber(0, 0.1), t[2]), Color3.fromRGB(80, 130, 70), M.Grass)
	end
	for _, t in ipairs({ { 1070, -68 }, { 1100, -100 } }) do
		local m = HK.model(gd, "BallTree")
		HL.vcyl(m, "TreeTrunk", 7, 0.35, CFrame.new(t[1], G, t[2]), Color3.fromRGB(235, 235, 232), M.SmoothPlastic)
		HL.ball(m, "TreeCrown", 5.2, CFrame.new(t[1], G + 9.2, t[2]), Color3.fromRGB(90, 150, 80), M.Grass, { nc = true })
		HL.ball(m, "TreeCrown", 3.0, CFrame.new(t[1] + 1.6, G + 7.6, t[2] + 0.8), Color3.fromRGB(100, 160, 86), M.Grass, { nc = true })
	end
	return f
end

function PE.build()
	local house = PE.HH.root("ThePebble")
	PE.clearKerbs()
	PE.terrain()
	for _, step in ipairs({ "site", "shell", "rooms" }) do
		if PE[step] then PE[step](house) end
		task.wait()
	end
	return house
end

-- round 43c: map v2 spot by the golf road (east of the low ridge), drive straight in from the golf road
PE.SPOT = { x = 1590, y = 4.5, z = -25, rot = 0 }
function PE.buildV2(HS)
	local V = Vector3.new
	return HS.moveOld(PE, {
		name = "ThePebble", oldC = V(1082, PE.G, -87), spot = PE.SPOT,
		pads = { { 1055.6, 1108.4, -110.4, -63.6 } },
		drive = { road = "Rich_GolfRoad", pts = { V(1652, 0, -14), V(1630, 0, -14), V(1604.2, 0, -14) }, w = 8 },
		style = { color = Color3.fromRGB(150, 152, 156), mat = Enum.Material.Concrete, kerb = Color3.fromRGB(232, 234, 236), kerbMat = Enum.Material.SmoothPlastic, noKerbEnd = 16 },
		remove = { "DrivePaving" },
		fix = function(house)
			-- the rounded wall's collision shape (convex pieces) closed the top of the bubble doorway: plain invisible
			-- box walls take over the collision, with the door and bubble openings left clear
			local f = house:FindFirstChild("House")
			local w = f and f:FindFirstChild("PebbleWall")
			if not w then return end
			w.CanCollide = false
			local cm = Instance.new("Model"); cm.Name = "WallCollision"; cm.Parent = f
			local y0, y1 = PE.G, PE.F + 9.9
			local function col(cf, sx, sz)
				local p = Instance.new("Part"); p.Name = "WallCollider"; p.Anchored = true; p.Transparency = 1; p.CastShadow = false
				p.Size = V(sx, y1 - y0, sz); p.CFrame = cf * CFrame.new(0, 0, 0); p.Parent = cm
			end
			local H = PE.H
			local yc = (y0 + y1) / 2
			local function segX(z0, z1, a, b) col(CFrame.new((a + b) / 2, yc, (z0 + z1) / 2), b - a, z1 - z0) end
			local function segZ(x0, x1, a, b) col(CFrame.new((x0 + x1) / 2, yc, (a + b) / 2), x1 - x0, b - a) end
			segX(H.z0, H.z0 + 0.8, H.x0 + 4, 1079); segX(H.z0, H.z0 + 0.8, 1083, H.x1 - 4)
			segX(H.z1 - 0.8, H.z1, H.x0 + 4, 1078.8); segX(H.z1 - 0.8, H.z1, 1083.2, H.x1 - 4)
			segZ(H.x0, H.x0 + 0.8, H.z0 + 4, H.z1 - 4); segZ(H.x1 - 0.8, H.x1, H.z0 + 4, H.z1 - 4)
			for _, c in ipairs({ { H.x0 + 4, H.z0 + 4, 180, 270 }, { H.x1 - 4, H.z0 + 4, 270, 360 }, { H.x0 + 4, H.z1 - 4, 90, 180 }, { H.x1 - 4, H.z1 - 4, 0, 90 } }) do
				for a = c[3], c[4] - 0.01, 15 do
					local m = math.rad(a + 7.5)
					local r = 3.6
					local pos = V(c[1] + math.cos(m) * r, yc, c[2] + math.sin(m) * r)
					col(CFrame.lookAt(pos, V(c[1], yc, c[2])), 2 * 4 * math.tan(math.rad(7.5)) + 0.1, 0.8)
				end
			end
		end,
		init = function(L) PE.init(L.HK, L.HL, L.PB, L.VS, L.KH, L.HH) end,
	})
end
return PE
