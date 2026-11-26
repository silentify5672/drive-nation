-- Smoother road joins at the dealership forecourt (creator 25 Nov 21:26: "the roads where i have circled should
-- transition better... it feels too sudden").
-- West: the town road (DealershipDrive) into the forecourt gate. East: the forecourt out to Rustvale Road.
-- Each join gets curved flared corners (bell-mouth), a cobblestone strip across the entrance, and tidy markings.
-- Run: require(clone).build()  -> workspace.Town.Dealership.Joins (rebuilds it).
local J = {}
local V, CF = Vector3.new, CFrame.new
local M = Enum.Material
local rgb = Color3.fromRGB

local ASPHALT = rgb(72, 74, 78)
local LINE = rgb(235, 235, 230)

local function part(parent, name, size, cf, color, mat, collide)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = mat
	p.Anchored = true; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = false
	if not collide then p.CanCollide = false; p.CanTouch = false; p.CanQuery = false end
	p.Parent = parent
	return p
end

-- a flat triangle a,b,c (all at the same height = top surface), thickness t below it: two wedges
local function tri(parent, a, b, c, t, color, mat)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then c, a = a, c
	elseif acd > bcd and acd > abd then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local h = math.abs(ab:Dot(up))
	local down = V(0, -t / 2, 0)
	local function wedge(size, cf)
		local w = Instance.new("WedgePart")
		w.Name = "Flare"; w.Size = size; w.CFrame = cf; w.Color = color; w.Material = mat
		w.Anchored = true; w.CastShadow = false; w.CanTouch = false
		w.TopSurface = Enum.SurfaceType.Smooth; w.BottomSurface = Enum.SurfaceType.Smooth
		w.Parent = parent
	end
	if h < 0.05 then return end
	local l1, l2 = math.abs(ab:Dot(back)), math.abs(ac:Dot(back))
	if l1 > 0.05 then wedge(V(t, h, l1), CFrame.fromMatrix((a + b) / 2 + down, right, up, back)) end
	if l2 > 0.05 then wedge(V(t, h, l2), CFrame.fromMatrix((a + c) / 2 + down, -right, up, -back)) end
end

-- flared corners where a road (half width hw, direction t pointing AWAY from the forecourt) meets the forecourt
-- edge at O. R = corner radius. lines = draw a curved white edge line round each corner (offset 1 inside).
local function flare(parent, O, t, hw, R, top, opt)
	opt = opt or {}
	t = V(t.X, 0, t.Z).Unit
	local n = V(-t.Z, 0, t.X)
	local N = opt.steps or 10
	for _, s in ipairs({ -1, 1 }) do
		local Q = O + n * s * hw
		local C = O + t * R + n * s * (hw + R)
		local function A(th) return C - t * (R * math.cos(th)) - n * s * (R * math.sin(th)) end
		for i = 0, N - 1 do
			local a1, a2 = A(i / N * math.pi / 2), A((i + 1) / N * math.pi / 2)
			tri(parent, V(Q.X, top, Q.Z), V(a1.X, top, a1.Z), V(a2.X, top, a2.Z), 1, opt.color or ASPHALT, opt.mat or M.Asphalt)
		end
		-- fill the little gap between the corner point and the road end (in case the road stops short)
		if opt.lines then
			local r2 = R + 1
			local function B(th) return C - t * (r2 * math.cos(th)) - n * s * (r2 * math.sin(th)) end
			local M2 = 6
			for i = 0, M2 - 1 do
				local th1, th2 = (0.12 + i / M2 * (math.pi / 2 - 0.12)), (0.12 + (i + 1) / M2 * (math.pi / 2 - 0.12))
				local b1, b2 = B(th1), B(th2)
				local mid = (b1 + b2) / 2
				local L = (b2 - b1).Magnitude + 0.15
				part(parent, "EdgeLineCurve", V(0.4, 0.05, L), CFrame.lookAt(V(mid.X, top + 0.03, mid.Z), V(b2.X, top + 0.03, b2.Z)), LINE, M.SmoothPlastic)
			end
		end
	end
end

function J.build()
	local dl = workspace.Town.Dealership
	local f = dl:FindFirstChild("Joins")
	if f then f:Destroy() end
	f = Instance.new("Model")
	f.Name = "Joins"
	local west = Instance.new("Folder"); west.Name = "West"; west.Parent = f
	local east = Instance.new("Folder"); east.Name = "East"; east.Parent = f

	---------------- west: DealershipDrive (28 wide, along x, centre z -1405) into the gate at x 580
	local drive = workspace.Roads.Streets.DealershipDrive
	local RW = 9
	flare(west, V(580, 0, -1405), V(-1, 0, 0), 14, RW, 0.2, { lines = true })
	-- edge lines stop where the corners start; the last centre dash goes (the give-way line is there)
	for _, l in ipairs(drive:GetChildren()) do
		if l.Name == "EdgeLine" and l.Size.Z > 500 and not l:GetAttribute("JoinTrimmed") then
			local x0 = l.Position.X - l.Size.Z / 2
			local x1 = 580 - RW - 0.1
			l.Size = V(l.Size.X, l.Size.Y, x1 - x0)
			l.CFrame = CF((x0 + x1) / 2, l.Position.Y, l.Position.Z) * CFrame.Angles(0, -math.pi / 2, 0)
			l:SetAttribute("JoinTrimmed", true)
		elseif l.Name == "CentreDash_46" then
			l.Transparency = 1
			l:SetAttribute("JoinHidden", true)
		end
	end
	-- give-way line across the road, just before the gate (two rows of short dashes)
	for _, x in ipairs({ 575.2, 576.6 }) do
		for z = -1417.5, -1392.5, 2.6 do
			part(west, "GiveWay", V(0.45, 0.05, 1.5), CF(x, 0.23, z), LINE, M.SmoothPlastic)
		end
	end
	-- cobblestone strip through the gate, between the pillars
	part(west, "Threshold", V(5, 0.1, 31), CF(582.5, 0.17, -1405), rgb(138, 134, 126), M.Cobblestone, true)
	part(west, "ThresholdEdge", V(0.6, 0.12, 31), CF(585.3, 0.17, -1405), rgb(170, 166, 156), M.Concrete, true)

	---------------- east: forecourt edge x 885 out to Rustvale Road (22 wide, heading a little south of east)
	local def = _G.RV and _G.RV.MR and _G.RV.MR.roads.Rust_MainRoad
	local tE = V(1, 0, -0.053).Unit
	if def then
		local a, b = def.S[1].pos, def.S[4].pos
		tE = V(b.X - a.X, 0, b.Z - a.Z).Unit
	end
	local OE = V(885, 0, -1465)
	local RE = 16
	flare(east, OE, tE, 11, RE, 0.19, { color = rgb(78, 78, 80) })
	-- worn concrete strip on the forecourt edge, as wide as the mouth
	local mouth = 22 + RE * 2 + 2
	part(east, "Threshold", V(4.5, 0.1, mouth), CF(882.6, 0.17, OE.Z - tE.Z / tE.X * 0) , rgb(132, 128, 120), M.Cobblestone, true)
	-- the walls start where the road starts to climb (none in the first ~45 studs)
	local store = game.ServerStorage:FindFirstChild("JoinRemovedWalls") or Instance.new("Folder")
	store.Name = "JoinRemovedWalls"; store.Parent = game.ServerStorage
	local walls = workspace.Roads.Mountains.Rust_MainRoad:FindFirstChild("Walls")
	if walls then
		for _, w in ipairs(walls:GetChildren()) do
			if w:IsA("BasePart") and w.Position.X < 936 and math.abs(w.Position.Z + 1466) < 30 then
				w.Parent = store
			end
		end
	end
	-- an old rusty sign on the grass beside the way in
	local side = V(-tE.Z, 0, tE.X)
	local sp = OE + tE * 30 + side * 26
	local sign = Instance.new("Model"); sign.Name = "RustvaleSign"; sign.Parent = east
	local facing = CFrame.lookAt(V(sp.X, 0, sp.Z), V(sp.X, 0, sp.Z) - tE + side * 0.6)
	for _, x in ipairs({ -4.5, 4.5 }) do
		part(sign, "Post", V(0.6, 9, 0.6), facing * CF(x, 4.2, 0) * CFrame.Angles(0, 0, math.rad(x > 0 and 2 or -1)), rgb(96, 86, 74), M.Wood, true)
	end
	local board = part(sign, "Board", V(11.5, 3.4, 0.3), facing * CF(0, 7, -0.4) * CFrame.Angles(0, 0, math.rad(-2.5)), rgb(110, 74, 52), M.CorrodedMetal, true)
	part(sign, "Patch", V(2.2, 1.2, 0.05), facing * CF(3.6, 6.2, -0.58) * CFrame.Angles(0, 0, math.rad(-2.5)), rgb(126, 80, 50), M.CorrodedMetal)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 1
	gui.Parent = board
	local tl = Instance.new("TextLabel")
	tl.BackgroundTransparency = 1
	tl.Size = UDim2.fromScale(1, 1)
	tl.Text = "RUSTVALE"
	tl.Font = Enum.Font.Michroma
	tl.TextScaled = true
	tl.TextColor3 = rgb(232, 222, 196)
	tl.TextTransparency = 0.12
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.06, 0); pad.PaddingRight = UDim.new(0.06, 0)
	pad.PaddingTop = UDim.new(0.14, 0); pad.PaddingBottom = UDim.new(0.14, 0)
	pad.Parent = tl
	tl.Parent = gui

	f.Parent = dl
	return f
end

return J
