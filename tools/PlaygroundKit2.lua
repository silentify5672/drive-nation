-- PlaygroundKit2 (25 Nov 2026, creator: "make the playgrounds in the main town a lot more spacious ... a lot more
-- details", then "make some parts bigger ... fit for the players"). A big park (88 x 60, fenced) at player size.
-- Made to work by ServerScriptService.PlaygroundServer + StarterPlayerScripts.PlaygroundClient (tags PG_*).
--   K.build(estateName) -> report     K.all() -> the 4 town estates
-- Layout (park axes, x -44..44, z -30..30, gate + benches on the south side z = -30):
--   west:   big swings (-29,-21), nest swing (-29,0), sandpit (-30,16)
--   middle: tower A (-4,-10) h7 + straight slide south + fire pole, rope bridge, tower B (10,-10) h10 +
--           climbing wall (east) + wavy slide north
--   east:   monkey bars (22..40, z -24), roundabout (31,-8), 2 trampolines (25,8) (38,8)
--   north:  3 spring riders, 2 see-saws (z 18), zip line along z 26 (tower x 38 -> post x -38)
local K = {}
local CS = game:GetService("CollectionService")

-- (25 Nov 00:36, creator: "a lot of them are literally on the road ... make it a bit smaller")
-- The parks are now 68 x 48 inside the fence (72 x 60 with the bench strip). Each sits in a free rectangle found by
-- a road/house scan (4-stud margin), given in the old playground floor's axes (Extras attribute PlaygroundBaseCF):
-- rect = centre of the free rectangle, turn = degrees. The park is shifted 3.5 north inside it (bench strip south).
K.SITES = {
	NorthWestEstate = { rect = Vector3.new(-18, 0, -12), turn = 0 },
	MeadowEstate = { rect = Vector3.new(2, 0, 24), turn = 0 },
	WillowbrookEstate = { rect = Vector3.new(0, 0, -78), turn = 90 },
	SwallowEstate = { rect = Vector3.new(18, 0, -14), turn = 0 },
}
K.HALF_X, K.HALF_Z = 34, 24

local C = {
	blue = Color3.fromRGB(40, 95, 205), red = Color3.fromRGB(215, 55, 50), yellow = Color3.fromRGB(250, 200, 40),
	green = Color3.fromRGB(60, 165, 80), orange = Color3.fromRGB(245, 140, 40), purple = Color3.fromRGB(140, 80, 200),
	wood = Color3.fromRGB(150, 100, 62), darkwood = Color3.fromRGB(105, 70, 45), steel = Color3.fromRGB(175, 180, 190),
	dark = Color3.fromRGB(38, 38, 44), white = Color3.fromRGB(240, 240, 240), sand = Color3.fromRGB(225, 200, 140),
	padBlue = Color3.fromRGB(70, 110, 170), padRed = Color3.fromRGB(170, 80, 70), padGreen = Color3.fromRGB(70, 140, 90),
	padYellow = Color3.fromRGB(200, 160, 70), rope = Color3.fromRGB(200, 170, 110),
}

-- things that may be cleared away to make room (moved to a backup, never deleted)
local SOFT = { "Tree", "Bush", "Orchard", "Picnic", "Flower", "Hedge", "Bench", "Shrub", "Rock" }
local function isSoft(name)
	for _, s in SOFT do if name:find(s) then return true end end
	return false
end
-- what to move for a part in the way: the tree / bush model it belongs to, or (inside a big group like an orchard)
-- just that one piece of the group. nil = not a soft thing.
local function softOwner(h)
	local node = h
	while node.Parent and node.Parent ~= workspace do
		local par = node.Parent
		if isSoft(par.Name) and #par:GetChildren() > 6 then return node end
		if isSoft(node.Name) and not isSoft(par.Name) then return node end
		node = par
	end
	return nil
end
K.softOwner = softOwner

function K.build(est)
	local site = K.SITES[est]
	local extras = workspace.Town[est].Extras
	local oldPg = extras:FindFirstChild("Playground")
	local baseCF = extras:GetAttribute("PlaygroundBaseCF")
	if not baseCF then return est .. ": no PlaygroundBaseCF on Extras" end
	local flat = CFrame.new(baseCF.Position.X, 0, baseCF.Position.Z) * baseCF.Rotation
	local F = flat * CFrame.new(site.rect) * CFrame.Angles(0, math.rad(site.turn), 0) * CFrame.new(0, 0, 3.5)
	-- backups
	local bk = game.ServerStorage:FindFirstChild("PlaygroundBackup_25Nov") or Instance.new("Folder")
	bk.Name = "PlaygroundBackup_25Nov" bk.Parent = game.ServerStorage
	local report = {}
	if oldPg then
		if oldPg:GetAttribute("ParkCF") then oldPg:Destroy() else oldPg.Name = est .. "_OldPlayground" oldPg.Parent = bk end
	end
	-- clear soft things (trees, bushes ...) in the park and the bench strip; report anything else in the way
	local op = OverlapParams.new() op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("Baseplate") }
	local moved, blocked = {}, {}
	for _, h in workspace:GetPartBoundsInBox(F * CFrame.new(0, 8, -4), Vector3.new(K.HALF_X * 2 + 4, 15, K.HALF_Z * 2 + 18), op) do
		local ground = h.Position.Y + h.Size.Y / 2 <= 0.3 and not h:IsDescendantOf(workspace.Roads)
		if h.Parent and h.Transparency < 0.95 and h.Size.Magnitude < 600 and not ground then
			local owner = softOwner(h)
			if owner then
				if not moved[owner] then moved[owner] = true owner:SetAttribute("ClearedFrom", owner.Parent:GetFullName()) owner.Parent = bk end
			else
				local m = h
				while m.Parent and m.Parent ~= workspace and not m.Parent:IsA("Folder") do m = m.Parent end
				blocked[m:GetFullName()] = true
			end
		end
	end
	local nm, nb = 0, {}
	for _ in moved do nm += 1 end
	for k in blocked do table.insert(nb, (k:gsub("Workspace%.", ""))) end

	local park = Instance.new("Model")
	park.Name = "Playground"
	park:SetAttribute("ParkCF", F)
	local count = 0
	local function P(name, size, lcf, color, props, parent, class)
		local p = Instance.new(class or "Part")
		p.Name = name
		p.Size = size
		p.CFrame = F * lcf
		p.Color = color or C.steel
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		for k, v in props or {} do p[k] = v end
		p.Parent = parent or park
		count += 1
		return p
	end
	local function cylinder(name, dia, len, lcf, color, props, parent) -- length along lcf's Y
		local p = P(name, Vector3.new(len, dia, dia), lcf * CFrame.Angles(0, 0, math.rad(90)), color, props, parent)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local function beam(name, a, b, w, color, props, parent) -- a bar from a to b (park coords)
		local len = (b - a).Magnitude
		return P(name, Vector3.new(w, w, len), CFrame.lookAt((a + b) / 2, b), color, props, parent)
	end
	local function weld(a, b) local w = Instance.new("WeldConstraint") w.Part0, w.Part1 = a, b w.Parent = a end
	local function prompt(parent, name, action, object, dist)
		local pr = Instance.new("ProximityPrompt")
		pr.Name = name pr.ActionText = action pr.ObjectText = object or ""
		pr.MaxActivationDistance = dist or 8 pr.RequiresLineOfSight = false pr.HoldDuration = 0
		pr.Parent = parent
		return pr
	end
	local function att(part, name, worldPos)
		local a = Instance.new("Attachment") a.Name = name a.Parent = part a.WorldPosition = worldPos
		return a
	end
	local function W(x, y, z) return (F * CFrame.new(x, y, z)).Position end
	local function ladder(m, x, z, h, faceX, width) -- rungs + an invisible truss so everyone can climb (phones too)
		width = width or 2.4
		local along = faceX and Vector3.new(0, 0, 1) or Vector3.new(1, 0, 0)
		for _, s in { -1, 1 } do
			local o = along * s * width / 2
			P("LadderSide", Vector3.new(0.35, h + 1, 0.35), CFrame.new(x + o.X, (h + 1) / 2, z + o.Z), C.yellow, nil, m)
		end
		for r = 1, math.floor(h / 1.2) do
			P("Rung", faceX and Vector3.new(0.3, 0.3, width) or Vector3.new(width, 0.3, 0.3), CFrame.new(x, r * 1.2, z), C.yellow, nil, m)
		end
		P("ClimbTruss", Vector3.new(2, h, 2), CFrame.new(x, h / 2, z), C.yellow, { Transparency = 1 }, m, "TrussPart")
	end
	local function slidePath(m, pts, width, color, promptAt)
		-- pts: park coords (on the slide surface). The first chute holds the path (P1..Pn) and the prompt.
		local first
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			local d = b - a
			local len = d.Magnitude
			local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -0.2, 0)
			local ch = P("SlideChute", Vector3.new(width, 0.4, len + 0.6), cf, color, { CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0, 100, 1) }, m)
			for _, s in { -1, 1 } do P("SlideSide", Vector3.new(0.3, 1.3, len + 0.6), cf * CFrame.new(s * (width / 2 + 0.15), 0.55, 0), color, nil, m) end
			first = first or ch
		end
		for i, p in pts do att(first, "P" .. i, W(p.X, p.Y + 2.6, p.Z)) end
		first:SetAttribute("Points", #pts)
		CS:AddTag(first, "PG_Slide")
		local pa = att(first, "PromptSpot", W(promptAt.X, promptAt.Y, promptAt.Z))
		prompt(pa, "SlidePrompt", "Slide down", "Slide", 8)
		return first
	end

	---------------------------------------------------------------- ground: coloured rubber pads, sand, paths
	local ground = Instance.new("Model") ground.Name = "Ground" ground.Parent = park
	local function pad(name, x0, x1, z0, z1, color, mat)
		P(name, Vector3.new(x1 - x0, 0.5, z1 - z0), CFrame.new((x0 + x1) / 2, 0.3, (z0 + z1) / 2), color, { Material = mat or Enum.Material.Rubber }, ground)
	end
	pad("SwingPad", -34, -14, -24, 16, C.padBlue)
	pad("TowerPad", -14, 14, -24, 10, C.padRed)
	pad("EastPad", 15, 34, -24, 10, C.padGreen)
	pad("NorthPad", -14, 34, 10, 16, C.padYellow)
	pad("Path", -34, 34, 16.5, 24, Color3.fromRGB(190, 185, 175), Enum.Material.Pavement)

	---------------------------------------------------------------- fence with the south gate (x -14..-8)
	local fence = Instance.new("Model") fence.Name = "Fence" fence.Parent = park
	local FX, FZ, FH = K.HALF_X + 0.5, K.HALF_Z + 0.5, 3.6
	local function fenceRun(a, b) -- park coords at ground
		local d = b - a
		local len = d.Magnitude
		if len < 0.5 then return end
		local n = math.max(1, math.ceil(len / 8))
		for i = 0, n do P("FencePost", Vector3.new(0.6, FH + 0.4, 0.6), CFrame.new(a:Lerp(b, i / n) + Vector3.new(0, (FH + 0.4) / 2, 0)), C.green, nil, fence) end
		for _, y in { 1.3, FH - 0.2 } do beam("FenceRail", a + Vector3.new(0, y, 0), b + Vector3.new(0, y, 0), 0.35, C.green, nil, fence) end
		P("FencePanel", Vector3.new(0.12, FH - 1.6, len), CFrame.lookAt(a:Lerp(b, 0.5) + Vector3.new(0, FH / 2 + 0.25, 0), b + Vector3.new(0, FH / 2 + 0.25, 0)), C.white, { Transparency = 0.55, Material = Enum.Material.Glass, CanCollide = true }, fence)
	end
	local V = Vector3.new
	fenceRun(V(-FX, 0, -FZ), V(-14, 0, -FZ))
	fenceRun(V(-8, 0, -FZ), V(FX, 0, -FZ))
	fenceRun(V(FX, 0, -FZ), V(FX, 0, FZ))
	fenceRun(V(FX, 0, FZ), V(-FX, 0, FZ))
	fenceRun(V(-FX, 0, FZ), V(-FX, 0, -FZ))
	-- entrance arch with the sign
	for _, x in { -14.4, -7.6 } do P("ArchPost", V(0.9, 11, 0.9), CFrame.new(x, 5.5, -FZ), C.blue, nil, fence) end
	local board = P("ArchSign", V(10, 2.4, 0.4), CFrame.new(-11, 10, -FZ), C.yellow, nil, fence)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui") g.Face = face g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.PixelsPerStud = 40 g.Parent = board
		local t = Instance.new("TextLabel") t.Size = UDim2.fromScale(1, 1) t.BackgroundTransparency = 1 t.Font = Enum.Font.FredokaOne t.TextScaled = true t.TextColor3 = C.blue t.Text = "PLAYGROUND" t.Parent = g
	end
	for _, x in { -14.4, -7.6 } do P("ArchBall", V(1.4, 1.4, 1.4), CFrame.new(x, 11.6, -FZ), C.red, { Shape = Enum.PartType.Ball }, fence) end

	---------------------------------------------------------------- big swings (2 seats)
	local function swingFrame(m, cx, cz, H, span)
		for _, sx in { -1, 1 } do for _, sz in { -1, 1 } do
			beam("Leg", V(cx + sx * span / 2, 0.3, cz + sz * 3.4), V(cx + sx * span / 2, H, cz), 0.7, C.blue, { Material = Enum.Material.Metal }, m)
		end end
		return P("TopBar", V(span + 1, 0.8, 0.8), CFrame.new(cx, H, cz), C.blue, { Material = Enum.Material.Metal }, m)
	end
	local function hinge(seat, bar, worldTop, worldSeat)
		local a0 = Instance.new("Attachment") a0.Name = "HingeTop" a0.Parent = bar a0.WorldPosition = worldTop
		local a1 = Instance.new("Attachment") a1.Name = "HingeSeat" a1.Parent = seat a1.WorldPosition = worldTop
		-- (the bar and the seat both line up with the park, so their own X axis runs along the bar: the default hinge axis)
		local h = Instance.new("HingeConstraint")
		h.Attachment0, h.Attachment1 = a0, a1
		h.LimitsEnabled = true h.UpperAngle = 80 h.LowerAngle = -80
		h.ActuatorType = Enum.ActuatorType.Motor h.MotorMaxTorque = 6000 h.AngularVelocity = 0
		h.Parent = seat
	end
	do
		local m = Instance.new("Model") m.Name = "BigSwings" m.Parent = park
		local cx, cz, H = -25, -15, 13
		local bar = swingFrame(m, cx, cz, H, 12)
		for i, sx in { -3, 3 } do
			local sw = Instance.new("Model") sw.Name = "Swing" .. i sw.Parent = m
			local seat = P("SwingSeat", V(3.2, 0.4, 1.7), CFrame.new(cx + sx, 3.2, cz), C.dark, { Anchored = false, Material = Enum.Material.Rubber, CustomPhysicalProperties = PhysicalProperties.new(3, 0.6, 0) }, sw, "Seat")
			for _, ox in { -1.45, 1.45 } do
				local ch = P("Chain", V(0.15, H - 3.5, 0.15), CFrame.new(cx + sx + ox, (H + 3.5) / 2, cz), C.steel, { Anchored = false, CanCollide = false, Massless = true, Material = Enum.Material.Metal }, sw)
				weld(ch, seat)
			end
			hinge(seat, bar, W(cx + sx, H, cz), nil)
			CS:AddTag(seat, "PG_SwingSeat")
		end
	end
	---------------------------------------------------------------- nest swing
	do
		local m = Instance.new("Model") m.Name = "NestSwing" m.Parent = park
		local cx, cz, H = -25, 5, 12
		local bar = swingFrame(m, cx, cz, H, 10)
		local sw = Instance.new("Model") sw.Name = "Nest" sw.Parent = m
		local seat = P("NestSeat", V(3.4, 0.4, 3.4), CFrame.new(cx, 3.3, cz), C.dark, { Anchored = false, Transparency = 1, CustomPhysicalProperties = PhysicalProperties.new(3, 0.6, 0) }, sw, "Seat")
		local net = cylinder("NestNet", 5.6, 0.5, CFrame.new(cx, 3.15, cz), C.orange, { Anchored = false, Massless = true, Material = Enum.Material.Fabric }, sw)
		local ring = cylinder("NestRing", 6.0, 0.35, CFrame.new(cx, 3.45, cz), C.blue, { Anchored = false, Massless = true, CanCollide = false }, sw)
		weld(net, seat) weld(ring, seat)
		for _, d in { V(-2.6, 0, 0), V(2.6, 0, 0), V(0, 0, 2.6), V(0, 0, -2.6) } do
			local top = V(cx + d.X * 0.6, H, cz)
			local bot = V(cx + d.X, 3.4, cz + d.Z)
			local r = beam("Rope", top, bot, 0.2, C.rope, { Anchored = false, CanCollide = false, Massless = true }, sw)
			weld(r, seat)
		end
		hinge(seat, bar, W(cx, H, cz))
		CS:AddTag(seat, "PG_SwingSeat")
	end
	---------------------------------------------------------------- sandpit + sandcastles
	do
		local m = Instance.new("Model") m.Name = "Sandpit" m.Parent = park
		local x0, x1, z0, z1 = 1, 13, -23, -14
		local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
		local sand = P("Sand", V(x1 - x0, 0.7, z1 - z0), CFrame.new(cx, 0.35, cz), C.sand, { Material = Enum.Material.Sand }, m)
		P("Edge", V(x1 - x0 + 1, 1.1, 0.8), CFrame.new(cx, 0.55, z0 - 0.4), C.wood, { Material = Enum.Material.Wood }, m)
		P("Edge", V(x1 - x0 + 1, 1.1, 0.8), CFrame.new(cx, 0.55, z1 + 0.4), C.wood, { Material = Enum.Material.Wood }, m)
		P("Edge", V(0.8, 1.1, z1 - z0), CFrame.new(x0 - 0.4, 0.55, cz), C.wood, { Material = Enum.Material.Wood }, m)
		P("Edge", V(0.8, 1.1, z1 - z0), CFrame.new(x1 + 0.4, 0.55, cz), C.wood, { Material = Enum.Material.Wood }, m)
		-- toys
		cylinder("Bucket", 1.2, 1.2, CFrame.new(3, 1.3, -21), C.red, nil, m)
		cylinder("Bucket", 1.2, 1.2, CFrame.new(11, 1.3, -16), C.blue, nil, m)
		P("Spade", V(0.3, 0.15, 2.2), CFrame.new(4.5, 0.8, -20.5) * CFrame.Angles(0, 0.6, 0), C.yellow, nil, m)
		P("Spade", V(0.3, 0.15, 2.2), CFrame.new(9.5, 0.8, -16.5) * CFrame.Angles(0, -0.9, 0), C.green, nil, m)
		-- a fixed castle to show what it's for
		P("Castle", V(2.4, 1.6, 2.4), CFrame.new(7, 1.5, -19), C.sand, { Material = Enum.Material.Sand }, m)
		P("CastleTop", V(1.2, 1, 1.2), CFrame.new(7, 2.8, -19), C.sand, { Material = Enum.Material.Sand }, m)
		sand:SetAttribute("X0", x0 + 2) sand:SetAttribute("X1", x1 - 2) sand:SetAttribute("Z0", z0 + 2) sand:SetAttribute("Z1", z1 - 2)
		CS:AddTag(sand, "PG_Sandpit")
		prompt(sand, "CastlePrompt", "Build a sandcastle", "Sandpit", 14)
	end

	---------------------------------------------------------------- the big play structure
	do
		local m = Instance.new("Model") m.Name = "PlayTower" m.Parent = park
		local function tower(cx, cz, h, roofCol)
			for _, sx in { -3.3, 3.3 } do for _, sz in { -3.3, 3.3 } do
				P("Post", V(0.8, h + 7, 0.8), CFrame.new(cx + sx, (h + 7) / 2, cz + sz), C.wood, { Material = Enum.Material.Wood }, m)
			end end
			P("Deck", V(7.4, 0.5, 7.4), CFrame.new(cx, h, cz), C.darkwood, { Material = Enum.Material.WoodPlanks }, m)
			-- a pyramid-ish roof
			P("Roof", V(8.4, 0.5, 8.4), CFrame.new(cx, h + 7.2, cz), roofCol, nil, m)
			P("RoofTop", V(5, 1, 5), CFrame.new(cx, h + 7.9, cz), roofCol, nil, m)
			P("RoofTip", V(2, 1, 2), CFrame.new(cx, h + 8.8, cz), C.yellow, nil, m)
		end
		local ax, az, ah = -6, -6, 7
		local bx, bz, bh = 7, -6, 10
		tower(ax, az, ah, C.red)
		tower(bx, bz, bh, C.blue)
		-- tower A: ladder on the west side, rails on the north, straight slide south, fire pole on the north-west
		ladder(m, ax - 4.4, az, ah, true, 2.6)
		P("Rail", V(3.6, 0.35, 0.35), CFrame.new(ax + 1.75, ah + 2.4, az + 3.6), C.yellow, nil, m) -- (the west half stays open for the fire pole)
		P("Panel", V(3.4, 2, 0.25), CFrame.new(ax + 1.75, ah + 1.2, az + 3.6), C.orange, nil, m)
		slidePath(m, { V(ax, ah + 0.3, az - 3.7), V(ax, 0.9, -21.5) }, 4.6, C.red, V(ax, ah + 2.5, az - 2.5))
		local pole = cylinder("FirePole", 0.5, ah + 6, CFrame.new(ax - 2.2, (ah + 6) / 2, az + 5.3), C.steel, { Material = Enum.Material.Metal }, m)
		P("PoleBar", V(0.3, 0.3, 2), CFrame.new(ax - 2.2, ah + 5.8, az + 4.4), C.steel, { Material = Enum.Material.Metal }, m)
		pole:SetAttribute("Top", W(ax - 2.2, ah + 3, az + 4.3))
		pole:SetAttribute("Bottom", W(ax - 2.2, 3.2, az + 4.6))
		CS:AddTag(pole, "PG_Pole")
		prompt(att(pole, "PromptSpot", W(ax - 2.2, ah + 2.5, az + 2.8)), "PolePrompt", "Slide down the pole", "Fire pole", 7)
		-- rope bridge between the towers
		local a0, a1 = V(ax + 3.7, ah + 0.2, az), V(bx - 3.7, bh + 0.2, bz)
		local n = 5
		local dir = (a1 - a0).Unit
		for i = 0, n - 1 do
			local p = a0:Lerp(a1, (i + 0.5) / n)
			P("Plank", V(4.2, 0.3, 0.85), CFrame.lookAt(p, p + dir), i % 2 == 0 and C.wood or C.darkwood, { Material = Enum.Material.Wood, CanCollide = false }, m)
		end
		-- a smooth invisible walkway just under the planks
		P("BridgeWalk", V(4, 0.3, (a1 - a0).Magnitude + 0.6), CFrame.lookAt((a0 + a1) / 2, a1) * CFrame.new(0, -0.05, 0), C.wood, { Transparency = 1 }, m)
		for _, s in { -2.1, 2.1 } do
			beam("BridgeRope", a0 + V(0, 2.6, s), a1 + V(0, 2.6, s), 0.25, C.rope, nil, m)
			for i = 1, n - 1 do
				local p = a0:Lerp(a1, i / n)
				beam("BridgeNet", p + V(0, 0, s), p + V(0, 2.6, s), 0.15, C.rope, { CanCollide = false }, m)
			end
		end
		-- tower B: climbing wall on the east side, rails south + north-east, wavy slide north
		local wall = P("ClimbWall", V(0.6, bh + 0.5, 7), CFrame.new(bx + 3.9, (bh + 0.5) / 2, bz), C.purple, nil, m)
		local holdCols = { C.yellow, C.red, C.green, C.orange, C.blue }
		for i = 1, 18 do
			local hy = 1 + ((i * 37) % 9) + ((i % 3) * 0.3)
			local hz = bz - 3 + ((i * 53) % 60) / 10
			P("Hold", V(0.5, 0.6, 0.7), CFrame.new(bx + 4.35, math.min(hy, bh - 0.5), hz) * CFrame.Angles(0, 0, (i % 4) * 0.4), holdCols[i % 5 + 1], nil, m)
		end
		P("ClimbTruss", V(2, bh, 2), CFrame.new(bx + 5.2, bh / 2, bz), C.purple, { Transparency = 1 }, m, "TrussPart")
		P("Rail", V(7, 0.35, 0.35), CFrame.new(bx, bh + 2.4, bz - 3.6), C.yellow, nil, m)
		P("Panel", V(7, 2, 0.25), CFrame.new(bx, bh + 1.2, bz - 3.6), C.green, nil, m)
		slidePath(m, { V(bx, bh + 0.3, bz + 3.7), V(bx, 5.2, 6), V(bx, 5.0, 9), V(bx, 0.9, 15) }, 4.6, C.yellow, V(bx, bh + 2.5, bz + 2.5))
	end

	---------------------------------------------------------------- monkey bars
	do
		local m = Instance.new("Model") m.Name = "MonkeyBars" m.Parent = park
		-- runs north-south along x = 30 (z -20 .. -5), a step at each end with its ladder on the west side
		local x, z0, z1, H = 30, -20, -5, 10.5
		for _, z in { z0, z1 } do
			for _, s in { -1.6, 1.6 } do P("Post", V(0.6, H + 0.4, 0.6), CFrame.new(x + s, (H + 0.4) / 2, z), C.orange, { Material = Enum.Material.Metal }, m) end
			local deckZ = z == z0 and z - 1.8 or z + 1.8
			P("Step", V(3.6, 0.5, 3), CFrame.new(x, 6.5, deckZ), C.darkwood, { Material = Enum.Material.WoodPlanks }, m)
			for _, s in { -1.7, 1.7 } do P("StepPost", V(0.5, 6.5, 0.5), CFrame.new(x + s, 3.25, deckZ + (z == z0 and -1.2 or 1.2)), C.orange, nil, m) end
			ladder(m, x - 2.8, deckZ, 6.5, true, 2.4)
		end
		for _, s in { -1.6, 1.6 } do P("SideBar", V(0.45, 0.45, z1 - z0), CFrame.new(x + s, H, (z0 + z1) / 2), C.orange, { Material = Enum.Material.Metal }, m) end
		for z = z0 + 1.5, z1 - 1.5, 1.8 do P("Bar", V(3.2, 0.3, 0.3), CFrame.new(x, H, z), C.steel, { Material = Enum.Material.Metal }, m) end
		local track = P("Track", V(0.2, 0.2, z1 - z0), CFrame.new(x, H + 0.4, (z0 + z1) / 2), C.steel, { Transparency = 1, CanCollide = false }, m)
		att(track, "A", W(x, H, z0 - 1.8)) att(track, "B", W(x, H, z1 + 1.8))
		CS:AddTag(track, "PG_MonkeyBars")
		prompt(att(track, "PromptA", W(x, 8.5, z0 - 1.8)), "BarsPrompt", "Monkey bars", "", 6)
		prompt(att(track, "PromptB", W(x, 8.5, z1 + 1.8)), "BarsPrompt", "Monkey bars", "", 6)
	end

	---------------------------------------------------------------- roundabout
	do
		local m = Instance.new("Model") m.Name = "Roundabout" m.Parent = park
		local rx, rz = 21, -14
		local hub = cylinder("Hub", 2, 1, CFrame.new(rx, 0.5, rz), C.dark, nil, m)
		local disc = cylinder("Disc", 10, 0.6, CFrame.new(rx, 1.3, rz), C.yellow, { Anchored = false, CustomPhysicalProperties = PhysicalProperties.new(4, 0.9, 0) }, m)
		local edge = cylinder("DiscEdge", 10.4, 0.35, CFrame.new(rx, 1.05, rz), C.red, { Anchored = false, Massless = true, CanCollide = false }, m)
		weld(edge, disc)
		for k = 0, 5 do
			local a = k * math.pi / 3
			local c = CFrame.new(rx, 0, rz) * CFrame.Angles(0, a, 0)
			local post = P("HandlePost", V(0.35, 3.4, 0.35), c * CFrame.new(0, 3.3, -4.4), C.green, { Anchored = false, Massless = true, Material = Enum.Material.Metal }, m)
			local bar = P("HandleBar", V(0.35, 0.35, 4.4), c * CFrame.new(0, 5, -2.2), C.green, { Anchored = false, Massless = true, Material = Enum.Material.Metal }, m)
			weld(post, disc) weld(bar, disc)
		end
		local cap = cylinder("Cap", 1.2, 3.6, CFrame.new(rx, 3.4, rz), C.green, { Anchored = false, Massless = true, Material = Enum.Material.Metal }, m)
		weld(cap, disc)
		local a0 = Instance.new("Attachment") a0.Name = "Spin" a0.Parent = hub
		local a1 = Instance.new("Attachment") a1.Name = "Spin" a1.CFrame = CFrame.new(-0.8, 0, 0) a1.Parent = disc
		local h = Instance.new("HingeConstraint")
		h.Attachment0, h.Attachment1 = a0, a1
		h.ActuatorType = Enum.ActuatorType.Motor h.MotorMaxTorque = 600000 h.AngularVelocity = 0
		h.Parent = disc
		CS:AddTag(disc, "PG_Roundabout")
		prompt(hub, "SpinPrompt", "Spin it!", "Roundabout", 12)
	end

	---------------------------------------------------------------- trampolines
	for i, pos in { V(20, 0, 4), V(29.5, 0, 4) } do
		local m = Instance.new("Model") m.Name = "Trampoline" .. i m.Parent = park
		cylinder("Frame", 9.4, 1.4, CFrame.new(pos.X, 0.7, pos.Z), C.dark, { Material = Enum.Material.Metal }, m)
		local mat = cylinder("Mat", 8.6, 0.3, CFrame.new(pos.X, 1.5, pos.Z), i == 1 and C.blue or C.purple, { Material = Enum.Material.Fabric }, m)
		CS:AddTag(mat, "PG_Trampoline")
		for k = 0, 9 do
			P("Pad", V(2.1, 0.4, 0.7), CFrame.new(pos.X, 1.45, pos.Z) * CFrame.Angles(0, k * math.pi / 5, 0) * CFrame.new(0, 0, -4.4), k % 2 == 0 and C.red or C.yellow, nil, m)
		end
	end

	---------------------------------------------------------------- see-saws (seats face the middle, where the handles are)
	for i, spot in { V(-4, 0, 12), V(24, 0, 13.3) } do
		local m = Instance.new("Model") m.Name = "SeeSaw" .. i m.Parent = park
		local cx, cz = spot.X, spot.Z
		P("Pivot", V(1.2, 2.2, 2.4), CFrame.new(cx, 1.1, cz), C.dark, { Material = Enum.Material.Metal }, m)
		local arm = Instance.new("Model") arm.Name = "Arm" arm.Parent = m
		local bm = P("Beam", V(16, 0.5, 1.4), CFrame.new(cx, 2.4, cz), i == 1 and C.green or C.orange, nil, arm)
		for _, sx in { -1, 1 } do
			local sx7 = sx * 6.8
			-- face the middle: the left seat looks +x, the right seat looks -x
			P("SeeSawSeat", V(1.8, 0.4, 1.6), CFrame.new(cx + sx7, 2.85, cz) * CFrame.Angles(0, sx < 0 and -math.pi / 2 or math.pi / 2, 0), C.red, nil, arm, "Seat")
			P("Grip", V(0.3, 1.6, 1.4), CFrame.new(cx + sx7 - sx * 1.5, 3.4, cz), C.yellow, nil, arm)
			P("GripBar", V(0.3, 0.3, 1.8), CFrame.new(cx + sx7 - sx * 1.5, 4.2, cz), C.yellow, nil, arm)
			P("Bumper", V(1.4, 0.7, 1.4), CFrame.new(cx + sx7, 0.35, cz), C.dark, { Material = Enum.Material.Rubber }, m)
		end
		arm.PrimaryPart = bm
		bm:SetAttribute("PivotAt", W(cx, 2.2, cz))
		bm:SetAttribute("MaxDeg", 14)
		CS:AddTag(arm, "PG_SeeSaw")
	end

	---------------------------------------------------------------- spring riders (big)
	for i, d in { { 1, C.red, "horse" }, { 6.5, C.yellow, "duck" }, { 12, C.green, "frog" } } do
		local x, col = -16, d[2]
		local z = d[1]
		local m = Instance.new("Model") m.Name = "SpringRider" .. i m.Parent = park
		P("Base", V(2.2, 0.3, 2.2), CFrame.new(x, 0.65, z), C.dark, nil, m)
		local body = Instance.new("Model") body.Name = "Body" body.Parent = m
		local spring = cylinder("Spring", 1.0, 2.4, CFrame.new(x, 2.0, z), C.steel, { Material = Enum.Material.Metal }, body)
		P("Torso", V(1.8, 1.4, 3.6), CFrame.new(x, 3.8, z), col, nil, body)
		P("Neck", V(1.2, 1.6, 1.2), CFrame.new(x, 5.0, z - 1.6), col, nil, body)
		P("Head", V(1.4, 1.3, 2.0), CFrame.new(x, 6.1, z - 2.1), col, nil, body)
		P("Eye", V(0.3, 0.3, 0.3), CFrame.new(x - 0.72, 6.3, z - 2.6), C.dark, nil, body)
		P("Eye", V(0.3, 0.3, 0.3), CFrame.new(x + 0.72, 6.3, z - 2.6), C.dark, nil, body)
		if d[3] == "horse" then
			P("Ear", V(0.3, 0.6, 0.3), CFrame.new(x - 0.4, 7.0, z - 1.8), col, nil, body)
			P("Ear", V(0.3, 0.6, 0.3), CFrame.new(x + 0.4, 7.0, z - 1.8), col, nil, body)
			P("Tail", V(0.4, 1.2, 0.4), CFrame.new(x, 3.6, z + 2.0) * CFrame.Angles(0.5, 0, 0), C.darkwood, nil, body)
		elseif d[3] == "duck" then
			P("Beak", V(1.0, 0.4, 1.0), CFrame.new(x, 6.0, z - 3.4), C.orange, nil, body)
		else
			P("EyeBump", V(0.6, 0.6, 0.6), CFrame.new(x - 0.5, 6.8, z - 2.2), col, nil, body)
			P("EyeBump", V(0.6, 0.6, 0.6), CFrame.new(x + 0.5, 6.8, z - 2.2), col, nil, body)
		end
		P("Handle", V(2.2, 0.3, 0.3), CFrame.new(x, 5.4, z - 1.0), C.dark, nil, body)
		P("RiderSeat", V(1.6, 0.3, 1.6), CFrame.new(x, 4.6, z + 0.4), C.dark, nil, body, "Seat")
		body.PrimaryPart = spring
		spring:SetAttribute("PivotAt", W(x, 0.8, z))
		CS:AddTag(body, "PG_SpringRider")
	end

	---------------------------------------------------------------- zip line (tower at x 28 -> post at x -30, along z 20.5)
	do
		local m = Instance.new("Model") m.Name = "ZipLine" m.Parent = park
		local tx, tz, th = 28, 20.5, 11
		for _, sx in { -2.6, 2.6 } do for _, sz in { -2.6, 2.6 } do
			P("Post", V(0.8, th + 6, 0.8), CFrame.new(tx + sx, (th + 6) / 2, tz + sz), C.steel, { Material = Enum.Material.Metal }, m)
		end end
		P("Deck", V(6, 0.5, 6), CFrame.new(tx, th, tz), C.darkwood, { Material = Enum.Material.WoodPlanks }, m)
		P("Roof", V(7, 0.5, 7), CFrame.new(tx, th + 6.2, tz), C.green, nil, m)
		P("Rail", V(6, 0.35, 0.35), CFrame.new(tx, th + 2.4, tz + 2.9), C.yellow, nil, m) -- (south side open: the ladder)
		P("Rail", V(0.35, 0.35, 6), CFrame.new(tx + 2.9, th + 2.4, tz), C.yellow, nil, m)
		ladder(m, tx + 1.2, tz - 3.6, th, false, 2.6) -- on the south side of the tower
		-- the end post and the cable
		local ex, eh = -30, 7.2
		P("EndPost", V(1, eh + 3, 1), CFrame.new(ex - 1.5, (eh + 3) / 2, tz), C.steel, { Material = Enum.Material.Metal }, m)
		P("EndBuffer", V(1.4, 1.4, 1.4), CFrame.new(ex - 0.5, eh + 2, tz), C.red, nil, m)
		local sTop, eTop = V(tx - 3, th + 5.5, tz), V(ex, eh + 2, tz)
		local cable = beam("Cable", sTop, eTop, 0.2, C.dark, { CanCollide = false }, m)
		att(cable, "Start", W(sTop.X, sTop.Y, sTop.Z)) att(cable, "End", W(eTop.X, eTop.Y, eTop.Z))
		CS:AddTag(cable, "PG_Zip")
		prompt(att(cable, "PromptSpot", W(tx - 1.5, th + 2.5, tz)), "ZipPrompt", "Ride the zip line", "Zip line", 7)
		-- a soft landing mat at the end
		P("LandingMat", V(8, 0.5, 6), CFrame.new(ex + 6, 0.6, tz), C.blue, { Material = Enum.Material.Rubber }, m)
	end

	---------------------------------------------------------------- outside the gate: benches, picnic tables, bins, lamps, flowers, fountain
	do
		local m = Instance.new("Model") m.Name = "Furniture" m.Parent = park
		local z = -K.HALF_Z - 3.5
		local function bench(x, zz, faceIn)
			local r = CFrame.new(x, 0, zz) * CFrame.Angles(0, faceIn and math.pi or 0, 0)
			P("BenchSeat", V(5, 0.35, 1.6), r * CFrame.new(0, 1.6, 0), C.wood, { Material = Enum.Material.Wood }, m, "Seat")
			P("BenchBack", V(5, 1.6, 0.3), r * CFrame.new(0, 2.6, 0.75), C.wood, { Material = Enum.Material.Wood }, m)
			for _, s in { -2.1, 2.1 } do P("BenchLeg", V(0.35, 1.5, 1.5), r * CFrame.new(s, 0.75, 0.1), C.dark, nil, m) end
		end
		local function picnic(x, zz)
			P("TableTop", V(6, 0.4, 3), CFrame.new(x, 2.8, zz), C.wood, { Material = Enum.Material.Wood }, m)
			for _, s in { -2.4, 2.4 } do P("TableLeg", V(0.4, 2.6, 2.4), CFrame.new(x + s, 1.4, zz), C.darkwood, nil, m) end
			for _, s in { -2.6, 2.6 } do P("TableBench", V(6, 0.35, 1.1), CFrame.new(x, 1.6, zz + s), C.wood, { Material = Enum.Material.Wood }, m, "Seat").CFrame = F * CFrame.new(x, 1.6, zz + s) * CFrame.Angles(0, s > 0 and math.pi or 0, 0) end
			cylinder("Umbrella", 7, 0.3, CFrame.new(x, 7, zz), C.red, nil, m)
			cylinder("UmbrellaPole", 0.25, 6.5, CFrame.new(x, 4, zz), C.white, nil, m)
		end
		bench(-26, z, true) bench(2, z, true) bench(10, z, true) bench(20, z, true)
		picnic(29, z - 1.5)
		for _, x in { -21, 6 } do
			cylinder("Bin", 1.4, 2.4, CFrame.new(x, 1.2, z + 1), C.green, nil, m)
			cylinder("BinLid", 1.5, 0.3, CFrame.new(x, 2.5, z + 1), C.dark, nil, m)
		end
		for _, x in { -32, 15 } do
			cylinder("LampPole", 0.4, 12, CFrame.new(x, 6, z + 1), C.dark, nil, m)
			local head = P("LampHead", V(1.4, 0.8, 1.4), CFrame.new(x, 12.2, z + 1), C.dark, nil, m)
			local glow = P("LampGlass", V(1.1, 0.3, 1.1), CFrame.new(x, 11.7, z + 1), Color3.fromRGB(255, 240, 200), { Material = Enum.Material.Neon }, m)
			local l = Instance.new("PointLight") l.Range = 18 l.Brightness = 1.2 l.Color = Color3.fromRGB(255, 225, 170) l.Parent = glow
		end
		for _, x in { -17, -5 } do
			P("Planter", V(3.4, 1.2, 2), CFrame.new(x, 0.6, -K.HALF_Z - 1.7), C.darkwood, { Material = Enum.Material.Wood }, m)
			for k = -1, 1 do
				P("Flower", V(0.8, 0.8, 0.8), CFrame.new(x + k * 1.0, 1.5, -K.HALF_Z - 1.7), ({ C.red, C.yellow, C.purple })[k + 2], { Shape = Enum.PartType.Ball, Material = Enum.Material.Plastic }, m)
			end
		end
		-- drinking fountain inside the gate
		local f = cylinder("DrinkFountain", 1.4, 3.2, CFrame.new(-17, 1.6, -21.5), C.steel, { Material = Enum.Material.Metal }, m)
		local bowl = cylinder("FountainBowl", 2, 0.4, CFrame.new(-17, 3.3, -21.5), C.white, nil, m)
		local pe = Instance.new("ParticleEmitter") pe.Name = "Water" pe.Enabled = false pe.Color = ColorSequence.new(Color3.fromRGB(150, 200, 255))
		pe.Size = NumberSequence.new(0.25, 0.05) pe.Speed = NumberRange.new(6, 9) pe.SpreadAngle = Vector2.new(12, 12) pe.Lifetime = NumberRange.new(0.5, 0.8) pe.Acceleration = Vector3.new(0, -30, 0) pe.Transparency = NumberSequence.new(0.2, 1)
		pe.Parent = bowl
		CS:AddTag(bowl, "PG_Fountain")
		prompt(bowl, "DrinkPrompt", "Drink", "Water fountain", 7)
	end

	---------------------------------------------------------------- trees around the outside (only where there's room)
	do
		local m = Instance.new("Model") m.Name = "Trees" m.Parent = park
		local opT = OverlapParams.new() opT.FilterType = Enum.RaycastFilterType.Exclude opT.FilterDescendantsInstances = { park, workspace.Terrain, workspace:FindFirstChild("Baseplate") }
		local spots = { V(-39, 0, -14), V(-39, 0, 0), V(-39, 0, 14), V(39, 0, -14), V(39, 0, 0), V(39, 0, 14), V(-20, 0, 29), V(0, 0, 29), V(20, 0, 29) }
		for i, s in spots do
			local free = true
			-- (bigger box: keeps trees 3+ studs from roads, pavements, houses)
			for _, h in workspace:GetPartBoundsInBox(F * CFrame.new(s.X, 7, s.Z), V(14, 13, 14), opT) do
				local ground = h.Position.Y + h.Size.Y / 2 <= 0.3 and not h:IsDescendantOf(workspace.Roads)
				if h.Transparency < 0.95 and not ground and not softOwner(h) then free = false break end
			end
			if free then
				P("Trunk", V(1.3, 7, 1.3), CFrame.new(s.X, 3.5, s.Z), C.darkwood, { Material = Enum.Material.Wood }, m)
				P("Leaves", V(8, 7, 8), CFrame.new(s.X, 9, s.Z), Color3.fromRGB(70, 145 + (i % 3) * 15, 70), { Shape = Enum.PartType.Ball, Material = Enum.Material.Grass }, m)
				P("Leaves", V(5.5, 5, 5.5), CFrame.new(s.X + 2, 11.5, s.Z - 1), Color3.fromRGB(80, 160, 75), { Shape = Enum.PartType.Ball, Material = Enum.Material.Grass }, m)
			end
		end
	end

	park.Parent = extras
	return string.format("%s: %d parts, cleared %d, blocked by: %s", est, count, nm, #nb > 0 and table.concat(nb, ", ") or "nothing")
end

function K.all()
	local out = {}
	for _, est in { "NorthWestEstate", "MeadowEstate", "WillowbrookEstate", "SwallowEstate" } do table.insert(out, K.build(est)) end
	return table.concat(out, "\n")
end

return K
