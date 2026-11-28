-- Raceway3 (28 Nov): pit garages, race control, paddock, gate, podium, footbridge, big screen, bridge banner,
-- marshal posts, braking boards, ad boards and trees for Drive Nation Raceway. Needs Raceway (R) + Raceway2 (X).
local Y = {}
local R, X
local V3, V2, CF = Vector3.new, Vector2.new, CFrame.new
local M = Enum.Material
local part, COL, textGui

function Y.setup(r, x) R, X = r, x part = R.part COL = R.COL textGui = X.textGui return Y end
local function model(parent, name) local m = Instance.new("Model") m.Name = name m.Parent = parent return m end

local TEAM = {
	Color3.fromRGB(200, 40, 40), Color3.fromRGB(30, 80, 170), Color3.fromRGB(240, 190, 30), Color3.fromRGB(40, 140, 70),
	Color3.fromRGB(240, 120, 30), Color3.fromRGB(120, 60, 160), Color3.fromRGB(30, 30, 34), Color3.fromRGB(235, 235, 235),
}

---------------------------------------------------------------- pit garages (drive-through) + roof terrace
Y.GX0, Y.GN, Y.GW = -360, 16, 50
Y.GZF, Y.GZB = -2690, -2644 -- front (pit lane side) / back (paddock side)
function Y.garages()
	local root = R.root()
	local old = root:FindFirstChild("PitBuilding") if old then old:Destroy() end
	local m = Instance.new("Model") m.Name = "PitBuilding"
	local x0, x1 = Y.GX0, Y.GX0 + Y.GN * Y.GW
	local zf, zb = Y.GZF, Y.GZB
	local zc, depth = (zf + zb) / 2, math.abs(zf - zb)
	local len = x1 - x0
	local white = Color3.fromRGB(236, 236, 232)
	local grey = Color3.fromRGB(150, 152, 156)
	part(m, "Floor", V3(len, 1, depth), CF((x0 + x1) / 2, R.TOP + 0.02 - 0.5, zc), M.Concrete, Color3.fromRGB(176, 176, 172), "flat")
	for i = 0, Y.GN do
		local x = x0 + i * Y.GW
		part(m, "Wall", V3(1.2, 11, depth), CF(x, 5.5, zc), M.Concrete, white)
	end
	for i = 0, Y.GN - 1 do
		local cx = x0 + i * Y.GW + Y.GW / 2
		local lint = part(m, "Lintel", V3(Y.GW - 1.2, 2, 1), CF(cx, 11, zf + 0.5), M.SmoothPlastic, Color3.fromRGB(40, 44, 52))
		textGui(lint, Enum.NormalId.Front, tostring(i + 1), {pps = 12, color = Color3.fromRGB(255, 255, 255)})
		part(m, "Shutter", V3(Y.GW - 1.4, 1, 1.4), CF(cx, 9.5, zf + 1.2), M.Metal, TEAM[(i % #TEAM) + 1], "deco")
		part(m, "BackLintel", V3(Y.GW - 1.2, 2, 1), CF(cx, 11, zb - 0.5), M.SmoothPlastic, Color3.fromRGB(40, 44, 52))
		local side = (i % 2 == 0) and 1 or -1
		part(m, "ToolChest", V3(6, 4, 2.4), CF(cx + side * 18, 2.2, zc), M.SmoothPlastic, TEAM[(i % #TEAM) + 1])
		for t = 0, 2 do
			local c = part(m, "Tyre", V3(1.4, 3, 3), CF(cx - side * 20, 0.95 + t * 1.4, zc + 10) * CFrame.Angles(0, 0, math.pi / 2), M.SmoothPlastic, COL.tyre, "deco")
			c.Shape = Enum.PartType.Cylinder
		end
		part(m, "Light", V3(Y.GW - 8, 0.3, 1.2), CF(cx, 10.6, zc), M.SmoothPlastic, Color3.fromRGB(245, 245, 240), "deco")
	end
	part(m, "Upper", V3(len + 1.2, 10, depth - 4), CF((x0 + x1) / 2, 17, zc), M.Concrete, white)
	part(m, "UpperGlass", V3(len - 2, 6, 0.3), CF((x0 + x1) / 2, 17.5, zf - 0.2 + 2), M.Glass, Color3.fromRGB(70, 110, 140), "deco")
	for i = 0, Y.GN do
		part(m, "Mullion", V3(0.6, 6.4, 0.5), CF(x0 + i * Y.GW, 17.5, zf + 1.7), M.Metal, grey, "deco")
	end
	part(m, "Roof", V3(len + 1.2, 1, depth), CF((x0 + x1) / 2, 22.5, zc), M.Concrete, Color3.fromRGB(205, 205, 200))
	part(m, "Band", V3(len + 1.4, 1.6, 0.4), CF((x0 + x1) / 2, 12.6, zf - 0.1), M.SmoothPlastic, Color3.fromRGB(30, 60, 140), "deco")
	local function railRun(xa, xb, zz)
		part(m, "Rail", V3(xb - xa, 0.3, 0.3), CF((xa + xb) / 2, 26.2, zz), M.Metal, grey)
		part(m, "RailGlass", V3(xb - xa, 3, 0.15), CF((xa + xb) / 2, 24.6, zz), M.Glass, Color3.fromRGB(160, 200, 220)).Transparency = 0.6
	end
	railRun(x0, 410, zf + 0.4)
	railRun(418, x1, zf + 0.4)
	railRun(x0, x0 + 24, zb - 0.4)
	railRun(x0 + 36, x1, zb - 0.4)
	for _, xx in ipairs({x0 + 0.4}) do
		part(m, "RailGlass", V3(0.15, 3, depth), CF(xx, 24.6, zc), M.Glass, Color3.fromRGB(160, 200, 220)).Transparency = 0.6
	end
	local rampLen, rampH = 64, 23
	local w = Instance.new("WedgePart")
	w.Name = "RoofRamp" w.Anchored = true w.Size = V3(6, rampH, rampLen) w.Material = M.Concrete w.Color = Color3.fromRGB(176, 176, 172)
	w.CFrame = CF(x1 + 2 + rampLen / 2, rampH / 2, zc) * CFrame.Angles(0, math.rad(-90), 0) -- east end, rises west onto the roof
	w.TopSurface = Enum.SurfaceType.Smooth w.BottomSurface = Enum.SurfaceType.Smooth
	w.Parent = m
	local sign = part(m, "PaddockSign", V3(160, 6, 0.4), CF((x0 + x1) / 2 + 120, 17, zb - 0.2), M.SmoothPlastic, Color3.fromRGB(30, 60, 140), "deco")
	textGui(sign, Enum.NormalId.Back, "DRIVE NATION RACEWAY", {pps = 6})
	R.cull(m, V3((x0 + x1) / 2, 0, zc), len / 2 + 40, 2200, 1400)
	m.Parent = root
	return m
end

function Y.tower()
	local root = R.root()
	local old = root:FindFirstChild("RaceControl") if old then old:Destroy() end
	local m = Instance.new("Model") m.Name = "RaceControl"
	local cx, cz = -404, -2663
	local w, d = 60, 50
	local white = Color3.fromRGB(236, 236, 232)
	part(m, "Base", V3(w, 30, d), CF(cx, 15, cz), M.Concrete, white)
	for k = 0, 2 do
		part(m, "GlassBand", V3(w + 0.4, 4, d + 0.4), CF(cx, 6 + k * 9, cz), M.Glass, Color3.fromRGB(70, 110, 140), "deco")
	end
	part(m, "Door", V3(8, 8, 0.4), CF(cx, 4, cz + d / 2 + 0.1), M.Glass, Color3.fromRGB(40, 60, 80), "deco")
	part(m, "Cab", V3(w + 10, 11, d + 10), CF(cx, 35.5, cz), M.Glass, Color3.fromRGB(60, 100, 130))
	part(m, "CabFloor", V3(w + 12, 1, d + 12), CF(cx, 30, cz), M.Concrete, Color3.fromRGB(205, 205, 200))
	part(m, "CabRoof", V3(w + 14, 1.4, d + 14), CF(cx, 41.6, cz), M.Concrete, Color3.fromRGB(205, 205, 200))
	for _, sx in ipairs({-1, 1}) do for _, sz in ipairs({-1, 1}) do
		part(m, "CabPost", V3(1, 11, 1), CF(cx + sx * (w / 2 + 4.6), 35.5, cz + sz * (d / 2 + 4.6)), M.Metal, Color3.fromRGB(80, 82, 88), "deco")
	end end
	part(m, "Mast", V3(0.8, 16, 0.8), CF(cx + 18, 50, cz), M.Metal, Color3.fromRGB(200, 200, 205), "deco")
	part(m, "Dish", V3(4, 4, 0.6), CF(cx - 18, 44.5, cz), M.Metal, Color3.fromRGB(230, 230, 230), "deco")
	for _, f in ipairs({{Enum.NormalId.Front, cz - d / 2 - 0.3}, {Enum.NormalId.Back, cz + d / 2 + 0.3}}) do
		local b = part(m, "Sign", V3(w - 6, 4, 0.3), CF(cx, 26.5, f[2]), M.SmoothPlastic, Color3.fromRGB(30, 60, 140), "deco")
		textGui(b, f[1], "RACE CONTROL", {pps = 10})
	end
	R.cull(m, V3(cx, 0, cz), 60, 2400, 1600)
	m.Parent = root
	return m
end

Y.PADDOCK = {x0 = -610, x1 = 560, zN = -2644, zS = -2493}
function Y.paddock()
	local root = R.root()
	local old = root:FindFirstChild("Paddock") if old then old:Destroy() end
	local m = Instance.new("Model") m.Name = "Paddock"
	local P = Y.PADDOCK
	local cx, cz = (P.x0 + P.x1) / 2, (P.zN + P.zS) / 2
	part(m, "Surface", V3(P.x1 - P.x0, 1, P.zS - P.zN), CF(cx, R.TOP - 0.01 - 0.5, cz), M.Asphalt, Color3.fromRGB(88, 88, 92), "flat")
	for _, gx in ipairs({-460, 520}) do
		part(m, "Apron", V3(44, 1, 4), CF(gx, R.TOP - 0.01 - 0.5, -2491), M.Asphalt, Color3.fromRGB(88, 88, 92), "flat")
	end
	local lines = model(m, "BayLines")
	for x = -380, 440, 16 do
		part(lines, "Bay", V3(0.4, 0.05, 18), CF(x, R.TOP + 0.04, -2505), M.SmoothPlastic, COL.line, "deco")
		part(lines, "Bay", V3(0.4, 0.05, 18), CF(x, R.TOP + 0.04, -2531), M.SmoothPlastic, COL.line, "deco")
	end
	part(lines, "BayEnd", V3(820, 0.05, 0.4), CF(30, R.TOP + 0.04, -2522), M.SmoothPlastic, COL.line, "deco")
	local trucks = model(m, "Transporters")
	for i = 0, 7 do
		local x = -330 + i * 100
		local col = TEAM[(i % #TEAM) + 1]
		local zc2 = -2585
		part(trucks, "Trailer", V3(46, 11, 8.6), CF(x, 6.6, zc2), M.SmoothPlastic, col)
		part(trucks, "TrailerStripe", V3(46.2, 1.2, 8.8), CF(x, 3.6, zc2), M.SmoothPlastic, Color3.fromRGB(235, 235, 235), "deco")
		part(trucks, "Cab", V3(10, 9, 8.4), CF(x + 29, 5.6, zc2), M.SmoothPlastic, col)
		part(trucks, "CabGlass", V3(0.3, 3, 7.4), CF(x + 34.1, 7.8, zc2), M.Glass, Color3.fromRGB(50, 70, 90), "deco")
		for _, wx in ipairs({-18, -12, 12, 18, 27, 31}) do
			for _, sz in ipairs({-1, 1}) do
				local c = part(trucks, "Wheel", V3(1.4, 3, 3), CF(x + wx, 1.5, zc2 + sz * 4.2) * CFrame.Angles(0, math.pi / 2, 0), M.SmoothPlastic, COL.tyre, "deco")
				c.Shape = Enum.PartType.Cylinder
			end
		end
		part(trucks, "Awning", V3(40, 0.4, 12), CF(x, 10.8, zc2 - 10.3) * CFrame.Angles(math.rad(-6), 0, 0), M.Fabric, col)
		for _, ax in ipairs({-19, 19}) do part(trucks, "AwningPole", V3(0.4, 10, 0.4), CF(x + ax, 5, zc2 - 15.8), M.Metal, Color3.fromRGB(180, 180, 185), "deco") end
		part(trucks, "Table", V3(6, 0.4, 3), CF(x - 8, 3, zc2 - 9), M.SmoothPlastic, Color3.fromRGB(240, 240, 240))
	end
	local fence = model(m, "Fence")
	local function fenceRun(xa, xb)
		local L = xb - xa
		local f = part(fence, "Mesh", V3(L, 6, 0.2), CF((xa + xb) / 2, 3.1, P.zS + 0.6), M.SmoothPlastic, Color3.fromRGB(160, 165, 170))
		f.Transparency = 0.7
		for x = xa, xb, 12 do part(fence, "Post", V3(0.4, 6.4, 0.4), CF(x, 3.2, P.zS + 0.6), M.Metal, COL.post, "deco") end
	end
	fenceRun(P.x0, -484) fenceRun(-436, 496) fenceRun(544, P.x1)
	local function fenceZ(x, za, zb)
		local f = part(fence, "Mesh", V3(0.2, 6, math.abs(zb - za)), CF(x, 3.1, (za + zb) / 2), M.SmoothPlastic, Color3.fromRGB(160, 165, 170))
		f.Transparency = 0.7
	end
	fenceZ(P.x0, P.zS, P.zN) fenceZ(P.x1, P.zS, P.zN)
	local arch = model(m, "EntranceArch")
	for _, ax in ipairs({-487, -433}) do
		part(arch, "Pillar", V3(4, 20, 4), CF(ax, 10, P.zS + 1), M.Concrete, Color3.fromRGB(40, 44, 52))
	end
	local beam = part(arch, "Beam", V3(58, 6, 3), CF(-460, 19, P.zS + 1), M.SmoothPlastic, Color3.fromRGB(30, 60, 140))
	textGui(beam, Enum.NormalId.Back, "DRIVE NATION RACEWAY", {pps = 10})
	textGui(beam, Enum.NormalId.Front, "DRIVE NATION RACEWAY", {pps = 10})
	part(arch, "Chequer", V3(58, 1, 3.1), CF(-460, 15.5, P.zS + 1), M.SmoothPlastic, Color3.fromRGB(20, 20, 20), "deco")
	part(arch, "BarrierArm", V3(0.6, 0.6, 18), CF(-482, 6, P.zS - 8) * CFrame.Angles(math.rad(80), 0, 0), M.SmoothPlastic, Color3.fromRGB(220, 40, 40), "deco")
	part(arch, "BarrierBox", V3(1.6, 3.4, 1.6), CF(-482, 1.7, P.zS + 4), M.SmoothPlastic, Color3.fromRGB(240, 200, 40))
	local ex = part(m, "ExitSign", V3(10, 2.4, 0.3), CF(520, 7, P.zS + 0.6), M.SmoothPlastic, Color3.fromRGB(30, 60, 140), "deco")
	textGui(ex, Enum.NormalId.Back, "EXIT", {pps = 20}) textGui(ex, Enum.NormalId.Front, "EXIT", {pps = 20})
	local pod = model(m, "Podium")
	local px, pz = -540, -2575
	for _, s in ipairs({{0, 4.5, "1"}, {-9, 3, "2"}, {9, 2, "3"}}) do
		local b = part(pod, "Step" .. s[3], V3(8, s[2], 6), CF(px + s[1], s[2] / 2, pz), M.SmoothPlastic, Color3.fromRGB(245, 245, 245))
		textGui(b, Enum.NormalId.Back, s[3], {pps = 16, color = Color3.fromRGB(30, 60, 140)})
	end
	local back = part(pod, "Backdrop", V3(34, 14, 0.6), CF(px, 7, pz - 6), M.SmoothPlastic, Color3.fromRGB(30, 60, 140))
	textGui(back, Enum.NormalId.Back, "DRIVE NATION RACEWAY", {pps = 8})
	for _, fx in ipairs({-15, 15}) do
		part(pod, "FlagPole", V3(0.4, 20, 0.4), CF(px + fx, 10, pz - 7), M.Metal, Color3.fromRGB(200, 200, 205), "deco")
	end
	for k = 0, 3 do for j = 0, 2 do
		part(pod, "Flag", V3(1.6, 1.6, 0.1), CF(px - 15 + 1 + k * 1.6, 18.4 - j * 1.6, pz - 7), M.Fabric, ((k + j) % 2 == 0) and Color3.fromRGB(20, 20, 20) or Color3.fromRGB(245, 245, 245), "deco")
	end end
	R.cull(m, V3(cx, 0, cz), (P.x1 - P.x0) / 2 + 40, 1800, 1000)
	m.Parent = root
	return m
end

function Y.footbridge()
	local root = R.root()
	local old = root:FindFirstChild("Footbridge") if old then old:Destroy() end
	local m = Instance.new("Model") m.Name = "Footbridge"
	local bx, top = 414, 23
	local z0, z1 = Y.GZF + 0.6, -2804
	local L = math.abs(z1 - z0)
	part(m, "Deck", V3(8, 1, L), CF(bx, top - 0.5, (z0 + z1) / 2), M.Concrete, Color3.fromRGB(200, 200, 196))
	part(m, "Roof", V3(9, 0.6, L), CF(bx, top + 8.5, (z0 + z1) / 2), M.Metal, Color3.fromRGB(235, 235, 235))
	for _, sx in ipairs({-1, 1}) do
		local panel = part(m, "Side", V3(0.4, 3.2, L), CF(bx + sx * 4.2, top + 1.6, (z0 + z1) / 2), M.SmoothPlastic, Color3.fromRGB(30, 60, 140))
		local glass = part(m, "Glass", V3(0.2, 4.6, L), CF(bx + sx * 4.2, top + 5.6, (z0 + z1) / 2), M.Glass, Color3.fromRGB(160, 200, 220), "deco")
		glass.Transparency = 0.65
		textGui(panel, sx < 0 and Enum.NormalId.Left or Enum.NormalId.Right, "DRIVE NATION RACEWAY", {pps = 10})
		for z = z0, z1, -(L / 6) do part(m, "RoofPost", V3(0.4, 8, 0.4), CF(bx + sx * 4.2, top + 4.5, z), M.Metal, Color3.fromRGB(80, 82, 88), "deco") end
	end
	for _, pz in ipairs({-2716, -2796}) do
		part(m, "Pillar", V3(2, top - 1, 2), CF(bx, (top - 1) / 2, pz), M.Concrete, Color3.fromRGB(190, 190, 186))
	end
	local rampLen = 66
	local w = Instance.new("WedgePart")
	w.Name = "Ramp" w.Anchored = true w.Size = V3(8, top, rampLen) w.Material = M.Concrete w.Color = Color3.fromRGB(200, 200, 196)
	w.CFrame = CF(bx, top / 2, z1 - rampLen / 2)
	w.TopSurface = Enum.SurfaceType.Smooth w.Parent = m
	local scr = model(m, "BigScreen")
	local sx, sz = 40, Y.GZF + 8
	for _, ox in ipairs({-26, 26}) do part(scr, "Leg", V3(2, 18, 2), CF(sx + ox, 23 + 9, sz), M.Metal, Color3.fromRGB(60, 62, 68)) end
	part(scr, "Frame", V3(56, 26, 2), CF(sx, 23 + 18 + 13 - 4, sz), M.Metal, Color3.fromRGB(30, 30, 34))
	local screen = part(scr, "Screen", V3(52, 22, 0.3), CF(sx, 23 + 27, sz - 1.1), M.SmoothPlastic, Color3.fromRGB(10, 12, 16), "deco")
	local g = Instance.new("SurfaceGui") g.Face = Enum.NormalId.Front g.CanvasSize = Vector2.new(520, 220) g.LightInfluence = 0 g.Brightness = 1.4 g.MaxDistance = 1200 g.Parent = screen
	local t1 = Instance.new("TextLabel") t1.Size = UDim2.new(1, 0, 0.5, 0) t1.BackgroundTransparency = 1 t1.Font = Enum.Font.GothamBlack t1.TextScaled = true
	t1.Text = "DRIVE NATION RACEWAY" t1.TextColor3 = Color3.fromRGB(255, 255, 255) t1.Parent = g
	local t2 = Instance.new("TextLabel") t2.Size = UDim2.new(1, 0, 0.4, 0) t2.Position = UDim2.new(0, 0, 0.55, 0) t2.BackgroundTransparency = 1 t2.Font = Enum.Font.GothamBold t2.TextScaled = true
	t2.Text = "Open track. Drive safe, have fun!" t2.TextColor3 = Color3.fromRGB(255, 210, 60) t2.Parent = g
	R.cull(m, V3(bx, 0, (z0 + z1) / 2), 120, 2200, 1400)
	m.Parent = root
	return m
end

function Y.bridge()
	local root = R.root()
	local old = root:FindFirstChild("BridgeBanner") if old then old:Destroy() end
	local m = Instance.new("Model") m.Name = "BridgeBanner"
	local s = R.nearestS(V2(552, -4215))
	local p, dir = R.sample(R.segs, R.total, s, 0)
	local left = V2(dir.Y, -dir.X)
	local half = R.W / 2 + 7
	local yaw = math.atan2(-dir.X, -dir.Y)
	local base = CF(p.X, 0, p.Y) * CFrame.Angles(0, yaw, 0)
	for _, sgn in ipairs({1, -1}) do
		local q = p + left * half * sgn
		part(m, "Tower", V3(6, 26, 6), CF(q.X, 13, q.Y) * CFrame.Angles(0, yaw, 0), M.Concrete, Color3.fromRGB(40, 44, 52))
	end
	local beam = part(m, "Beam", V3(half * 2 + 6, 7, 5), base * CF(0, 23, 0), M.SmoothPlastic, Color3.fromRGB(240, 240, 240))
	textGui(beam, Enum.NormalId.Front, "DRIVE NATION", {pps = 8, color = Color3.fromRGB(30, 60, 140)})
	textGui(beam, Enum.NormalId.Back, "DRIVE NATION", {pps = 8, color = Color3.fromRGB(30, 60, 140)})
	part(m, "Stripe", V3(half * 2 + 6.2, 1.2, 5.2), base * CF(0, 19.9, 0), M.SmoothPlastic, Color3.fromRGB(200, 40, 40), "deco")
	R.cull(m, V3(p.X, 0, p.Y), 50, 2200, 1400)
	m.Parent = root
	return m
end

Y.ADS = {"DRIVE NATION", "BIG BITE", "BIG BASKET", "CORNER CAFE", "RUSTVALE MOTORS", "HIGHCREST", "TIMBERLINE FOREST", "LAKE LIFE", "DRIVING CENTRE"}
Y.AD_COLS = {Color3.fromRGB(30, 60, 140), Color3.fromRGB(200, 40, 40), Color3.fromRGB(40, 140, 70), Color3.fromRGB(240, 120, 30), Color3.fromRGB(30, 30, 34)}
function Y.trackside()
	local root = R.root()
	local old = root:FindFirstChild("Trackside") if old then old:Destroy() end
	local F = Instance.new("Folder") F.Name = "Trackside"
	local W = R.W
	local n = 0
	for _, g in ipairs(R.segs) do
		if g.kind == "A" then
			local out = g.sweep < 0 and -1 or 1
			local gravel = table.find(X.GRAVEL, g.corner.name) ~= nil
			local off = out * (gravel and (W / 2 + 3.2 + 44 + 10) or (W / 2 + 26))
			if g.corner.name == "T9" then off = out * (W / 2 + 3.2 + 34 + 10) end
			if g.corner.name == "T12" then off = -out * (W / 2 + 26) end
			local p, dir = R.sample(R.segs, R.total, g.s0 + g.len / 2, off)
			local m = model(F, "Marshal_" .. g.corner.name)
			local yaw = math.atan2(-dir.X, -dir.Y)
			local cf = CF(p.X, 0, p.Y) * CFrame.Angles(0, yaw, 0)
			part(m, "Hut", V3(5, 6, 5), cf * CF(0, 3, 0), M.SmoothPlastic, Color3.fromRGB(240, 240, 240))
			part(m, "HutRoof", V3(6, 0.6, 6), cf * CF(0, 6.3, 0), M.SmoothPlastic, Color3.fromRGB(240, 120, 30))
			part(m, "Window", V3(4, 2, 0.2), cf * CF(0, 4, -2.6), M.Glass, Color3.fromRGB(70, 110, 140), "deco")
			local num = part(m, "Number", V3(4, 2, 0.2), cf * CF(0, 4, 2.6), M.SmoothPlastic, Color3.fromRGB(240, 120, 30), "deco")
			textGui(num, Enum.NormalId.Back, g.corner.name, {pps = 20})
			part(m, "FlagPole", V3(0.25, 9, 0.25), cf * CF(3.2, 4.5, 0), M.Metal, Color3.fromRGB(200, 200, 205), "deco")
			part(m, "Flag", V3(0.1, 1.8, 2.6), cf * CF(3.2, 8, 1.3), M.Fabric, Color3.fromRGB(250, 220, 40), "deco")
			n += 7
		end
	end
	for _, name in ipairs({"T1", "T4", "T7", "T9"}) do
		local g = X.segByCorner(name)
		local inSide = g.sweep < 0 and 1 or -1
		for k, dist in ipairs({300, 200, 100}) do
			local p, dir = R.sample(R.segs, R.total, g.s0 - dist, inSide * (W / 2 + 6))
			local yaw = math.atan2(dir.X, dir.Y)
			local m = model(F, "Brake_" .. name .. "_" .. dist)
			part(m, "Post", V3(0.4, 3, 0.4), CF(p.X, 1.5, p.Y), M.Metal, COL.post, "deco")
			local b = part(m, "Board", V3(4, 3, 0.3), CF(p.X, 4.2, p.Y) * CFrame.Angles(0, yaw, 0), M.SmoothPlastic, Color3.fromRGB(245, 245, 245))
			textGui(b, Enum.NormalId.Front, tostring(dist), {pps = 20, color = Color3.fromRGB(20, 20, 20)})
			n += 3
		end
	end
	local adIdx = 0
	local function adsAlong(a, b, side, every)
		local s0, s1 = R.nearestS(a), R.nearestS(b)
		if s1 < s0 then s0, s1 = s1, s0 end
		for s = s0 + 30, s1 - 30, every do
			adIdx += 1
			local off = side * (W / 2 + 22.5)
			local p, dir = R.sample(R.segs, R.total, s, off)
			local m = model(F, "Ad_" .. adIdx)
			local col = Y.AD_COLS[(adIdx % #Y.AD_COLS) + 1]
			local face = V2(-side * dir.Y, side * dir.X)
			local b = part(m, "Board", V3(24, 3.6, 0.4), CFrame.lookAt(V3(p.X, 2.4, p.Y), V3(p.X + face.X, 2.4, p.Y + face.Y)), M.SmoothPlastic, col)
			textGui(b, Enum.NormalId.Front, Y.ADS[(adIdx % #Y.ADS) + 1], {pps = 10})
			n += 1
		end
	end
	adsAlong(V2(540, -3500), V2(558, -4300), -1, 70)
	adsAlong(V2(-200, -4700), V2(-540, -4720), -1, 70)
	adsAlong(V2(-600, -4500), V2(-600, -4000), -1, 80)
	adsAlong(V2(690, -2850), V2(690, -3080), -1, 70)
	F.Parent = root
	return n
end

function Y.trees()
	local root = R.root()
	local old = root:FindFirstChild("Trees") if old then old:Destroy() end
	local F = Instance.new("Folder") F.Name = "Trees"
	local K = _G.LMK
	local rng = Random.new(2811)
	local names = {"Oak", "Pine", "Birch", "BigOak", "Spruce", "Poplar"}
	local avail = {}
	for _, nm in ipairs(names) do if game.ServerStorage.ForestAssets:FindFirstChild(nm) then table.insert(avail, nm) end end
	if #avail == 0 then for _, c in ipairs(game.ServerStorage.ForestAssets:GetChildren()) do if c:IsA("BasePart") and #avail < 6 then table.insert(avail, c.Name) end end end
	local W = R.W
	local pts = {}
	for s = 0, R.total, 8 do table.insert(pts, (R.sample(R.segs, R.total, s, 0))) end
	local function clearOfTrack(x, z, need)
		local n2 = need * need
		for _, p in ipairs(pts) do
			local dx, dz = p.X - x, p.Y - z
			if dx * dx + dz * dz < n2 then return false end
		end
		return true
	end
	local HW = {{-760,-5010},{-600,-5055},{-440,-5080},{-280,-5090},{-120,-5070},{40,-5025},{200,-4965},{360,-4905},{520,-4830},{680,-4740},{840,-4660},{1000,-4610}}
	local function hwyZ(x)
		for i = 1, #HW - 1 do
			local a, b = HW[i], HW[i + 1]
			if x >= a[1] and x <= b[1] then return a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1]) end
		end
		return -4600
	end
	local blocked = {
		{-640, 580, -2860, -2480}, {-130, -40, -3830, -3460}, {440, 520, -4160, -3680}, {-480, -180, -4700, -4610}, {380, 460, -2880, -2640},
	}
	local function inBlocked(x, z)
		for _, b in ipairs(blocked) do if x > b[1] and x < b[2] and z > b[3] and z < b[4] then return true end end
		return false
	end
	local placed, tries, spots = 0, 0, {}
	while placed < 140 and tries < 4000 do
		tries += 1
		local x = rng:NextNumber(-690, 770)
		local z = rng:NextNumber(-4980, -2870)
		if z > hwyZ(x) + 60 and not inBlocked(x, z) and clearOfTrack(x, z, W / 2 + 60) then
			local ok = true
			for _, s in ipairs(spots) do if (s - V2(x, z)).Magnitude < 22 then ok = false break end end
			if ok then
				table.insert(spots, V2(x, z))
				local nm = avail[rng:NextInteger(1, #avail)]
				local t = K.asset(F, nm, CF(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), rng:NextNumber(0.9, 1.4), true)
				if t then placed += 1 end
			end
		end
		if tries % 400 == 0 then task.wait() end
	end
	F.Parent = root
	return placed, avail
end

return Y
