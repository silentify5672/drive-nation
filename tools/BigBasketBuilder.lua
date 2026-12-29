-- BigBasketBuilder (29 Nov 2026): the 3-floor Big Basket Centre (developer tool used by Claude).
-- Helpers + shell, atrium (escalators, stairs, lift) and outside. Rooms are in BigBasketRooms.
-- Run in Edit:
--   local H = require(game.ServerStorage.DevTools.BigBasketBuilder:Clone())
--   local root = H.root(true)   -- true = start again (destroys the current Supermarket model)
--   H.shell(root); H.atrium(root); H.outside(root)
--   local R = require(game.ServerStorage.DevTools.BigBasketRooms:Clone()); R.ground(H, root); R.toilets(H, root); R.floor2(H, root); R.floor3(H, root)
--   H.finish(root)
-- Plan: project doc claude/big-basket-centre-plan.md. Old building: ServerStorage.SupermarketBackup_29Nov.
local CS = game:GetService("CollectionService")
local H = {}
local V, rgb = Vector3.new, Color3.fromRGB
local M = Enum.Material
H.V, H.rgb, H.M, H.CS = V, rgb, M, CS

H.X0, H.X1, H.Z0, H.Z1 = -425, -205, -124, 22
H.FL = { 0.5, 16.5, 32.5 }   -- floor tops
H.CEIL = { 15.5, 31.5, 47.5 } -- ceiling (slab underside / roof underside)
H.WALL = rgb(238, 238, 232)
H.WALL_IN = rgb(246, 245, 240)
H.GREEN = rgb(45, 145, 75)
H.DARK = rgb(62, 64, 72)
H.FLOOR = rgb(232, 230, 224)
H.GLASS = rgb(150, 195, 225)
H.METAL = rgb(200, 202, 206)
H.WOOD = rgb(150, 105, 65)
H.WHITE = rgb(250, 250, 250)

function H.mk(parent, name, size, cf, col, mat, deco, cls)
	local p = Instance.new(cls or "Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
	p.Color = col
	p.Material = mat or M.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if deco then p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false end
	if p.Material == M.Glass then p.Transparency = 0.5; p.CastShadow = false end
	p.Parent = parent
	return p
end
local mk = H.mk
function H.bx(parent, name, x0, x1, y0, y1, z0, z1, col, mat, deco)
	if x0 > x1 then x0, x1 = x1, x0 end
	if y0 > y1 then y0, y1 = y1, y0 end
	if z0 > z1 then z0, z1 = z1, z0 end
	return mk(parent, name, V(x1 - x0, y1 - y0, z1 - z0), V((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), col, mat, deco)
end
local bx = H.bx
function H.ball(parent, name, pos, d, col, mat)
	local p = mk(parent, name, V(d, d, d), pos, col, mat or M.SmoothPlastic, true)
	p.Shape = Enum.PartType.Ball
	return p
end
-- upright cylinder (diameter d, height h) standing on y0
function H.cyl(parent, name, x, y0, z, d, h, col, mat, deco)
	local p = mk(parent, name, V(h, d, d), CFrame.new(x, y0 + h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), col, mat, deco)
	p.Shape = Enum.PartType.Cylinder
	return p
end
function H.model(parent, name)
	local m = Instance.new("Model"); m.Name = name; m.Parent = parent
	return m
end
function H.sign(p, face, text, col, font, bg, ppS)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = ppS or 30
	sg.LightInfluence = 0.15
	sg.MaxDistance = 400
	sg.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = bg and 0 or 1
	if bg then t.BackgroundColor3 = bg end
	t.TextScaled = true
	t.Font = font or Enum.Font.GothamBlack
	t.TextColor3 = col
	t.Text = text
	t.Parent = sg
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0.04, 0), UDim.new(0.04, 0)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0.12, 0), UDim.new(0.12, 0)
	pad.Parent = t
	return sg
end
function H.interact(p, kind, shop)
	p:SetAttribute("Interact", kind)
	if shop then p:SetAttribute("ShopName", shop) end
	CS:AddTag(p, "Interact")
end
function H.tag(p, tag, attrs)
	CS:AddTag(p, tag)
	for k, v in pairs(attrs or {}) do p:SetAttribute(k, v) end
	return p
end
-- invisible spot for a staff member (BigBasketLife puts a person here)
function H.staff(parent, pos, lookAt, outfit, name, pose)
	local s = mk(parent, "StaffSpot", V(1, 1, 1), CFrame.lookAt(pos, lookAt), H.WHITE, nil, true)
	s.Transparency = 1
	s:SetAttribute("Outfit", outfit)
	s:SetAttribute("StaffName", name)
	if pose then s:SetAttribute("Pose", pose) end
	return s
end

---------------------------------------------------------------- walls with holes
local function uniq(t)
	table.sort(t)
	local o = {}
	for _, v in t do if #o == 0 or math.abs(v - o[#o]) > 1e-3 then table.insert(o, v) end end
	return o
end
-- axis "x": the wall runs along x, between z = f0..f1. axis "z": runs along z, between x = f0..f1.
-- cuts = { {a0, a1, y0, y1}, ... } holes. Solid cells are merged into as few parts as possible.
function H.wall(parent, name, axis, f0, f1, a0, a1, y0, y1, cuts, col, mat)
	local as, ys = { a0, a1 }, { y0, y1 }
	for _, c in cuts do
		table.insert(as, math.clamp(c[1], a0, a1)); table.insert(as, math.clamp(c[2], a0, a1))
		table.insert(ys, math.clamp(c[3], y0, y1)); table.insert(ys, math.clamp(c[4], y0, y1))
	end
	as, ys = uniq(as), uniq(ys)
	local open, made = {}, 0
	local function emit(r)
		if axis == "x" then bx(parent, name, r[1], r[2], r[3], r[4], f0, f1, col or H.WALL, mat)
		else bx(parent, name, f0, f1, r[3], r[4], r[1], r[2], col or H.WALL, mat) end
		made += 1
	end
	for j = 1, #ys - 1 do
		local ym = (ys[j] + ys[j + 1]) / 2
		local spans, cur = {}, nil
		for i = 1, #as - 1 do
			local am = (as[i] + as[i + 1]) / 2
			local solid = true
			for _, c in cuts do
				if am > c[1] and am < c[2] and ym > c[3] and ym < c[4] then solid = false break end
			end
			if solid then
				if cur then cur[2] = as[i + 1] else cur = { as[i], as[i + 1] } end
			elseif cur then
				table.insert(spans, cur); cur = nil
			end
		end
		if cur then table.insert(spans, cur) end
		local nextOpen = {}
		for _, s in spans do
			local key = string.format("%.3f:%.3f", s[1], s[2])
			local r = open[key]
			if r then r[4] = ys[j + 1]; nextOpen[key] = r; open[key] = nil
			else nextOpen[key] = { s[1], s[2], ys[j], ys[j + 1] } end
		end
		for _, r in open do emit(r) end
		open = nextOpen
	end
	for _, r in open do emit(r) end
	return made
end
-- evenly spaced window panes between a0..a1
function H.panes(a0, a1, y0, y1, w, gap, extra)
	local out = {}
	local n = math.max(1, math.floor((a1 - a0 + gap) / (w + gap)))
	local total = n * w + (n - 1) * gap
	local s = a0 + ((a1 - a0) - total) / 2
	for i = 0, n - 1 do
		local a = s + i * (w + gap)
		local c = { a, a + w, y0, y1 }
		for k, v in pairs(extra or {}) do c[k] = v end
		table.insert(out, c)
	end
	return out
end
function H.add(t, list) for _, c in list do table.insert(t, c) end return t end
-- a wall with glass in every cut that isn't marked open
function H.facade(parent, axis, f0, f1, a0, a1, y0, y1, cuts, col)
	H.wall(parent, "Wall", axis, f0, f1, a0, a1, y0, y1, cuts, col)
	local fm = (f0 + f1) / 2
	-- one glass strip behind each row of panes (the wall pillars hide the joins)
	local rows, merged = {}, {}
	for _, c in cuts do
		if not c.open then
			local key = string.format("%.2f:%.2f:%s", c[3], c[4], tostring(c.frost))
			rows[key] = rows[key] or {}
			table.insert(rows[key], c)
		end
	end
	for _, list in rows do
		table.sort(list, function(p, q) return p[1] < q[1] end)
		local cur
		for _, c in list do
			if cur and c[1] - cur[2] <= 3.01 then cur[2] = c[2]
			else
				if cur then table.insert(merged, cur) end
				cur = { c[1], c[2], c[3], c[4], frost = c.frost, t = c.t }
			end
		end
		if cur then table.insert(merged, cur) end
	end
	for _, c in merged do
		do
			local g
			if axis == "x" then g = bx(parent, "Window", c[1], c[2], c[3], c[4], fm - 0.2, fm + 0.2, H.GLASS, M.Glass)
			else g = bx(parent, "Window", fm - 0.2, fm + 0.2, c[3], c[4], c[1], c[2], H.GLASS, M.Glass) end
			g.Transparency = c.t or 0.45
			if c.frost then g.Transparency = 0.1; g.Color = rgb(228, 236, 240); g.Material = M.SmoothPlastic end
		end
	end
end
-- glass railing with a metal handrail, from (x0,z0) to (x1,z1) (straight along x or z)
function H.rail(parent, x0, z0, x1, z1, y)
	if math.abs(z1 - z0) < 0.01 then
		bx(parent, "Railing", x0, x1, y, y + 3.2, z0 - 0.12, z0 + 0.12, H.GLASS, M.Glass).Transparency = 0.6
		bx(parent, "Handrail", x0, x1, y + 3.2, y + 3.5, z0 - 0.22, z0 + 0.22, H.METAL, M.Metal)
	else
		bx(parent, "Railing", x0 - 0.12, x0 + 0.12, y, y + 3.2, z0, z1, H.GLASS, M.Glass).Transparency = 0.6
		bx(parent, "Handrail", x0 - 0.22, x0 + 0.22, y + 3.2, y + 3.5, z0, z1, H.METAL, M.Metal)
	end
end
-- railing along one line with gaps: axis "x" (line at z = f) or "z" (line at x = f)
function H.railGaps(parent, axis, f, a0, a1, y, gaps)
	table.sort(gaps, function(p, q) return p[1] < q[1] end)
	local a = a0
	for _, g in gaps do
		if g[1] > a + 0.1 then
			if axis == "x" then H.rail(parent, a, f, g[1], f, y) else H.rail(parent, f, a, f, g[1], y) end
		end
		a = math.max(a, g[2])
	end
	if a1 > a + 0.1 then
		if axis == "x" then H.rail(parent, a, f, a1, f, y) else H.rail(parent, f, a, f, a1, y) end
	end
end
-- ceiling light panels on a grid; every `every`-th panel gets a real light
function H.lights(parent, x0, x1, z0, z1, y, sx, sz, every)
	local i = 0
	for x = x0, x1, sx do
		for z = z0, z1, sz do
			i += 1
			local l = bx(parent, "CeilingLight", x - 3, x + 3, y - 0.25, y, z - 0.8, z + 0.8, rgb(255, 253, 245), M.Neon, true)
			if every and i % every == 0 then
				local s = Instance.new("SurfaceLight"); s.Face = Enum.NormalId.Bottom; s.Range = 26; s.Brightness = 1.3; s.Angle = 150; s.Color = rgb(255, 248, 235); s.Parent = l
			end
		end
	end
end
-- a shop front in a wall along `axis` at plane f (thickness 0.6): glass + door gap + header with the name
function H.shopfront(parent, axis, f, a0, a1, yF, d0, d1, name, face, signCol, textCol)
	local cuts = { { a0, d0, yF, yF + 10 }, { d1, a1, yF, yF + 10 }, { d0, d1, yF, yF + 9, open = true } }
	if d0 <= a0 + 0.01 then table.remove(cuts, 1) end
	H.facade(parent, axis, f - 0.3, f + 0.3, a0, a1, yF, yF + 15, cuts, H.WALL_IN)
	local hp
	if axis == "x" then
		hp = bx(parent, "ShopSign", a0 + 2, a1 - 2, yF + 10.6, yF + 13.4, f + (face == Enum.NormalId.Back and 0.3 or -0.5), f + (face == Enum.NormalId.Back and 0.5 or -0.3), signCol or H.GREEN, M.SmoothPlastic, true)
	else
		hp = bx(parent, "ShopSign", f + (face == Enum.NormalId.Right and 0.3 or -0.5), f + (face == Enum.NormalId.Right and 0.5 or -0.3), yF + 10.6, yF + 13.4, a0 + 2, a1 - 2, signCol or H.GREEN, M.SmoothPlastic, true)
	end
	H.sign(hp, face, name, textCol or H.WHITE, Enum.Font.GothamBold)
	return hp
end

---------------------------------------------------------------- doors (30 Nov)
-- a pair of automatic sliding doors filling a gap d0..d1 in a wall along `axis` at plane f (TownLife opens them)
function H.slidePair(parent, axis, f, d0, d1, yF, h, col, solid)
	local w = (d1 - d0) / 2
	for i, s in { -1, 1 } do
		local a0 = d0 + (i - 1) * w
		local a1 = a0 + w
		local p
		-- (30 Nov) the panels run just in front of the wall (no flicker against the wall or glass when they slide open)
		if axis == "x" then p = bx(parent, "ShopDoor", a0 + 0.05, a1 - 0.05, yF, yF + h, f + 0.33, f + 0.41, col or rgb(170, 210, 235), solid and M.SmoothPlastic or M.Glass)
		else p = bx(parent, "ShopDoor", f + 0.33, f + 0.41, yF, yF + h, a0 + 0.05, a1 - 0.05, col or rgb(170, 210, 235), solid and M.SmoothPlastic or M.Glass) end
		p.Transparency = solid and 0 or 0.35
		p.CastShadow = false
		p:SetAttribute("ClosedCF", p.CFrame)
		p:SetAttribute("OpenOffset", axis == "x" and V(s * (w - 0.3), 0, 0) or V(0, 0, s * (w - 0.3)))
		CS:AddTag(p, "AutoDoor")
	end
	-- door frame: a bar across the top of the gap
	if axis == "x" then bx(parent, "DoorFrame", d0 - 0.04, d1 + 0.04, yF + h - 0.05, yF + h + 0.35, f - 0.46, f + 0.46, H.METAL, M.Metal)
	else bx(parent, "DoorFrame", f - 0.46, f + 0.46, yF + h - 0.05, yF + h + 0.35, d0 - 0.04, d1 + 0.04, H.METAL, M.Metal) end
end
-- a hinged door (Press E to open, BigBasketLife closes it again); swing = +1 / -1 = which side it opens to
function H.hingeDoor(parent, axis, f, d0, d1, yF, h, col, swing)
	local door, hinge, ang
	if axis == "x" then
		door = bx(parent, "Door", d0 + 0.05, d1 - 0.05, yF, yF + h, f - 0.1, f + 0.1, col)
		hinge = V(d0, yF + h / 2, f)
		ang = swing > 0 and -90 or 90
	else
		door = bx(parent, "Door", f - 0.1, f + 0.1, yF, yF + h, d0 + 0.05, d1 - 0.05, col)
		hinge = V(f, yF + h / 2, d0)
		ang = swing > 0 and 90 or -90
	end
	H.tag(door, "BBDoor", { Hinge = hinge, OpenAngle = ang })
	-- handle
	local hp = axis == "x" and V(d1 - 0.6, yF + 3.6, f) or V(f, yF + 3.6, d1 - 0.6)
	local handle = mk(parent, "DoorHandle", axis == "x" and V(0.25, 0.25, 0.5) or V(0.5, 0.25, 0.25), hp, H.METAL, M.Metal, true)
	handle:SetAttribute("FollowDoor", true)
	local wd = Instance.new("WeldConstraint") wd.Part0 = door wd.Part1 = handle wd.Parent = handle
	handle.Anchored = false
	handle.Massless = true
	return door
end

---------------------------------------------------------------- escalators, stairs
function H.escalator(parent, xc, zb, yb, zt, yt, up)
	local m = H.model(parent, up and "EscalatorUp" or "EscalatorDown")
	local b, t = V(xc, yb, zb), V(xc, yt, zt)
	local L = (t - b).Magnitude
	local cf = CFrame.lookAt((b + t) / 2, t)
	local tread = mk(m, "Steps", V(4, 0.4, L), cf * CFrame.new(0, -0.2, 0), rgb(72, 74, 80), M.DiamondPlate)
	tread:SetAttribute("EscDir", up and 1 or -1)
	CS:AddTag(tread, "BBEscalator")
	mk(m, "Truss", V(5.4, 2.4, L), cf * CFrame.new(0, -1.6, 0), H.METAL, M.Metal)
	for _, s in { -1, 1 } do
		local gl = mk(m, "Balustrade", V(0.25, 2.8, L), cf * CFrame.new(s * 2.3, 1.4, 0), H.GLASS, M.Glass)
		gl.Transparency = 0.5
		mk(m, "Handrail", V(0.5, 0.35, L + 0.6), cf * CFrame.new(s * 2.3, 2.95, 0), rgb(25, 25, 28), M.Rubber)
	end
	local flat = V(t.X - b.X, 0, t.Z - b.Z).Unit
	mk(m, "Comb", V(4.4, 0.1, 2), CFrame.lookAt(b - flat + V(0, 0.05, 0), b + V(0, 0.05, 0)), rgb(205, 170, 40), M.Metal, true)
	mk(m, "Comb", V(4.4, 0.1, 2), CFrame.lookAt(t + flat + V(0, 0.05, 0), t + flat * 2 + V(0, 0.05, 0)), rgb(205, 170, 40), M.Metal, true)
	local arrow = mk(m, "Arrow", V(3, 0.1, 1.6), CFrame.lookAt(b - flat * 2.6 + V(0, 0.06, 0), b - flat * 2.6 + V(0, 0.06, 0) - flat), up and rgb(60, 180, 90) or rgb(220, 80, 60), M.Neon, true)
	H.sign(arrow, Enum.NormalId.Top, up and "UP" or "DOWN", H.WHITE, Enum.Font.GothamBold)
	return m
end
-- 16 steps of 1 stud rising from (zs, ys) to ze
function H.stairs(parent, x0, x1, zs, ys, ze)
	local m = H.model(parent, "Stairs")
	local n = 16
	local dz = (ze - zs) / n
	for i = 0, n - 1 do
		local ytop = ys + (i + 1)
		bx(m, "Step", x0, x1, ytop - 1.1, ytop, zs + dz * i, zs + dz * (i + 1), rgb(208, 202, 192), M.Marble)
	end
	for _, x in { x0 - 0.3, x1 + 0.3 } do
		local bb, tt = V(x, ys, zs), V(x, ys + 16, ze)
		local L = (tt - bb).Magnitude
		local cf = CFrame.lookAt((bb + tt) / 2, tt)
		mk(m, "Stringer", V(0.6, 1.8, L), cf * CFrame.new(0, -0.2, 0), H.METAL, M.Metal)
		local g = mk(m, "StairGlass", V(0.2, 3, L), cf * CFrame.new(0, 2.2, 0), H.GLASS, M.Glass)
		g.Transparency = 0.55
		mk(m, "StairRail", V(0.4, 0.3, L), cf * CFrame.new(0, 3.8, 0), H.METAL, M.Metal)
	end
	return m
end

---------------------------------------------------------------- root
function H.root(fresh)
	local ob = workspace.Town.OtherBuildings
	local r = ob:FindFirstChild("Supermarket")
	if r and fresh then r:Destroy(); r = nil end
	if not r then r = Instance.new("Model"); r.Name = "Supermarket"; r.Parent = ob end
	return r
end
function H.section(root, name)
	local o = root:FindFirstChild(name)
	if o then o:Destroy() end
	return H.model(root, name)
end

---------------------------------------------------------------- shell
function H.shell(root)
	local m = H.section(root, "Shell")
	local X0, X1, Z0, Z1 = H.X0, H.X1, H.Z0, H.Z1
	local P, add = H.panes, H.add
	-- floors
	bx(m, "Floor1", X0, X1, 0, 0.5, Z0, Z1, H.FLOOR, M.SmoothPlastic)
	local slab2 = { { X0 + 1, -291, Z0 + 1, Z1 - 1 }, { -291, -271, Z0 + 1, -104 }, { -291, -271, -77, -69 }, { -291, -271, 6, Z1 - 1 },
		{ -271, X1 - 1, Z0 + 1, -60 }, { -271, X1 - 1, -18, Z1 - 1 }, { -271, -262, -60, -18 } }
	for _, r in slab2 do bx(m, "Floor2", r[1], r[2], 15.5, 16.5, r[3], r[4], H.FLOOR, M.SmoothPlastic) end
	local slab3 = { { X0 + 1, -291, Z0 + 1, Z1 - 1 }, { -291, -271, Z0 + 1, -102 }, { -291, -271, -26, -18 }, { -291, -271, 6, Z1 - 1 }, { -271, X1 - 1, Z0 + 1, Z1 - 1 } }
	for _, r in slab3 do bx(m, "Floor3", r[1], r[2], 31.5, 32.5, r[3], r[4], H.FLOOR, M.SmoothPlastic) end
	-- roof with the atrium skylight
	local roof = { { X0 + 1, -291, Z0 + 1, Z1 - 1 }, { -291, -271, Z0 + 1, -104 }, { -291, -271, 6, Z1 - 1 }, { -271, X1 - 1, Z0 + 1, Z1 - 1 } }
	for _, r in roof do bx(m, "Roof", r[1], r[2], 47.5, 48.5, r[3], r[4], rgb(225, 226, 228), M.SmoothPlastic) end
	local sky = bx(m, "Skylight", -291, -271, 47.7, 48.1, -104, 6, rgb(190, 225, 245), M.Glass)
	sky.Transparency = 0.45
	for z = -82, -6, 22 do bx(m, "SkylightBar", -291, -271, 47.6, 48.3, z - 0.3, z + 0.3, H.METAL, M.Metal) end
	bx(m, "SkylightBar", -281.3, -280.7, 47.6, 48.3, -104, 6, H.METAL, M.Metal)
	-- band of green round the top
	local TOP = 51
	-- NORTH wall (z -124..-123), runs along x
	local n = {}
	add(n, P(-421, -302, 9, 13.5, 10, 2))
	add(n, P(-421, -302, 20, 28, 10, 2))
	add(n, P(-421, -302, 42, 46, 10, 2))
	add(n, P(-259, -208, 20, 28, 10, 2))
	add(n, P(-259, -208, 37, 45, 10, 2))
	table.insert(n, { -298, -264, 0.5, 47, open = true })
	H.facade(m, "x", Z0, Z0 + 1, X0, X1, 0, TOP, n)
	-- SOUTH wall (z 21..22)
	local s = {}
	add(s, P(-421, -302, 10.5, 14, 10, 2))
	add(s, P(-421, -302, 20, 28, 10, 2))
	add(s, P(-421, -302, 34.5, 46, 10, 2))
	add(s, P(-258, -208, 11, 14, 4, 3, { frost = true }))
	add(s, P(-259, -208, 20, 28, 10, 2))
	add(s, P(-259, -208, 36, 45, 10, 2))
	table.insert(s, { -298, -264, 0.5, 47, open = true })
	H.facade(m, "x", Z1 - 1, Z1, X0, X1, 0, TOP, s)
	-- WEST wall (x -425..-424), runs along z
	local w = {}
	add(w, P(-120, 18, 9.5, 13.5, 10, 2))
	add(w, P(-120, -62, 20, 28, 10, 2))
	table.insert(w, { -56, -42, 17.5, 30 })
	add(w, P(-36, 18, 20, 28, 10, 2))
	add(w, P(-120, 18, 35, 46, 10, 2))
	H.facade(m, "z", X0, X0 + 1, Z0 + 1, Z1 - 1, 0, TOP, w)
	-- EAST wall (x -206..-205): loading doors, shop windows, the 2-floor glass entrance, the big sign
	local e = {}
	table.insert(e, { -116, -108, 0.5, 10.5, open = true })
	table.insert(e, { -106, -98, 0.5, 10.5, open = true })
	table.insert(e, { -92, -80, 3, 12 })
	table.insert(e, { -74, -64, 3, 12 })
	table.insert(e, { -60, -18, 0.5, 31.5, open = true })
	add(e, P(-14, 18, 11, 14, 4, 3, { frost = true }))
	add(e, P(-118, -62, 20, 28, 10, 2))
	add(e, P(-16, 18, 20, 28, 10, 2))
	add(e, P(-118, -86, 37, 45, 10, 2))
	add(e, P(0, 18, 37, 45, 8, 2))
	H.facade(m, "z", X1 - 1, X1, Z0 + 1, Z1 - 1, 0, TOP, e)
	-- tall glass curtain walls at both ends of the atrium
	for _, zc in { Z0 + 0.5, Z1 - 0.5 } do
		local g = bx(m, "CurtainGlass", -298, -264, 0.5, 47, zc - 0.2, zc + 0.2, H.GLASS, M.Glass)
		g.Transparency = 0.4
		for x = -298, -264, 8.5 do bx(m, "Mullion", x - 0.3, x + 0.3, 0.5, 47, zc - 0.35, zc + 0.35, H.METAL, M.Metal) end
		for _, y in { 15.5, 31.5 } do bx(m, "Transom", -298, -264, y, y + 1, zc - 0.32, zc + 0.32, H.WHITE, M.SmoothPlastic) end
	end
	-- the entrance: glass front over two floors, sliding doors
	local xg = X1 - 0.5
	for _, r in { { -60, -44, 0.5, 31.5 }, { -34, -18, 0.5, 31.5 }, { -44, -34, 10.5, 31.5 } } do
		local g = bx(m, "EntranceGlass", xg - 0.2, xg + 0.2, r[3], r[4], r[1], r[2], H.GLASS, M.Glass)
		g.Transparency = 0.4
	end
	for _, z in { -60, -52, -44, -34, -26, -18 } do bx(m, "Mullion", xg - 0.4, xg + 0.4, 0.5, 31.5, z - 0.3, z + 0.3, H.METAL, M.Metal) end
	bx(m, "Transom", xg - 0.36, xg + 0.36, 15.5, 16.5, -60, -18, H.WHITE)
	bx(m, "DoorHead", xg - 0.4, xg + 0.4, 10, 10.5, -44, -34, H.METAL, M.Metal)
	for _, sd in { -1, 1 } do
		local d = bx(m, "SlidingDoor", xg - 0.15, xg + 0.15, 0.5, 10, -39 + sd * 2.5 - 2.5, -39 + sd * 2.5 + 2.5, rgb(170, 210, 235), M.Glass)
		d.Transparency = 0.3
		d:SetAttribute("ClosedCF", d.CFrame)
		d:SetAttribute("OpenOffset", V(0, 0, sd * 4.8))
		CS:AddTag(d, "AutoDoor")
	end
	-- loading (roller) doors
	for _, z0 in { -116, -106 } do
		bx(m, "RollerDoor", X1 - 0.7, X1 - 0.3, 0.5, 10.5, z0, z0 + 8, rgb(150, 152, 158), M.CorrodedMetal)
		bx(m, "RollerBox", X1, X1 + 0.8, 10.4, 11.6, z0 - 0.3, z0 + 8.3, rgb(120, 122, 128), M.Metal)
	end
	-- green band near the top + parapet cap
	for _, r in { { X0 - 0.1, X1 + 0.1, Z0 - 0.1, Z0 + 0.2 }, { X0 - 0.1, X1 + 0.1, Z1 - 0.2, Z1 + 0.1 } } do
		bx(m, "Band", r[1], r[2], 47.5, 49, r[3], r[4], H.GREEN, M.SmoothPlastic, true)
	end
	for _, r in { { X0 - 0.1, X0 + 0.2 }, { X1 - 0.2, X1 + 0.1 } } do
		bx(m, "Band", r[1], r[2], 47.5, 49, Z0 - 0.1, Z1 + 0.1, H.GREEN, M.SmoothPlastic, true)
	end
	-- the big sign over the entrance
	local bs = bx(m, "BigSign", X1, X1 + 0.6, 35.5, 45.5, -82, -4, H.GREEN)
	H.sign(bs, Enum.NormalId.Right, "BIG BASKET", H.WHITE, Enum.Font.GothamBlack, nil, 20)
	local ss = bx(m, "SubSign", X1, X1 + 0.4, 33, 35, -70, -16, rgb(30, 100, 55))
	H.sign(ss, Enum.NormalId.Right, "SUPERMARKET  ·  SHOPS  ·  FOOD COURT", H.WHITE, Enum.Font.GothamBold, nil, 20)
	local south = bx(m, "RoofSign", -372, -312, 49, 54, Z1 - 1, Z1 - 0.4, H.GREEN)
	H.sign(south, Enum.NormalId.Back, "BIG BASKET", H.WHITE, Enum.Font.GothamBlack, nil, 20)
	bx(m, "RoofSignLeg", -360, -359, 48.5, 49, Z1 - 1.5, Z1 - 0.5, H.DARK)
	bx(m, "RoofSignLeg", -325, -324, 48.5, 49, Z1 - 1.5, Z1 - 0.5, H.DARK)
	-- canopy over the doors (held up by rods to the wall, no posts in the bays)
	bx(m, "Canopy", X1, X1 + 13, 12.6, 13.4, -64, -14, H.WHITE)
	bx(m, "CanopyEdge", X1 + 12.6, X1 + 13.2, 12.2, 13.8, -64.1, -13.9, H.GREEN)
	bx(m, "CanopyLight", X1 + 2, X1 + 11, 12.5, 12.6, -40, -38, rgb(255, 250, 235), M.Neon, true)
	for _, z in { -60, -18 } do
		local a, b = V(X1, 22, z), V(X1 + 12.6, 13.4, z)
		mk(m, "CanopyRod", V(0.3, 0.3, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), H.METAL, M.Metal, true)
	end
	-- paving in front of the doors
	bx(m, "Apron", X1, X1 + 4.5, 0, 0.5, -64, -14, rgb(196, 196, 192), M.Concrete)
	-- roof AC units
	for i, p in { { -400, -100 }, { -380, -100 }, { -240, -10 }, { -240, 6 } } do
		bx(m, "ACUnit", p[1] - 4, p[1] + 4, 48.5, 52, p[2] - 3, p[2] + 3, rgb(205, 208, 212), M.Metal)
		H.cyl(m, "ACFan", p[1], 52, p[2], 4, 0.3, rgb(60, 62, 66), M.Metal, true)
	end
	return m
end

---------------------------------------------------------------- atrium: escalators, stairs, lift, railings, fountain
function H.atrium(root)
	local m = H.section(root, "Atrium")
	local FL = H.FL
	-- escalators: F1 -> F2 (z -44 -> -69), F2 -> F3 (z -77 -> -102). Up on the west lane, down on the east lane.
	H.escalator(m, -286, -44, FL[1], -69, FL[2], true)
	H.escalator(m, -276, -44, FL[1], -69, FL[2], false)
	H.escalator(m, -286, -77, FL[2], -102, FL[3], true)
	H.escalator(m, -276, -77, FL[2], -102, FL[3], false)
	-- stairs: F1 -> F2 going south (lands on the south bridge), F2 -> F3 going north (lands on the F3 middle bridge)
	H.stairs(m, -289, -282, -18, FL[1], 6)
	H.stairs(m, -280, -273, 6, FL[2], -18)
	-- railings round the open parts
	local R = H.railGaps
	local y2, y3 = FL[2], FL[3]
	-- floor 2: void A (z -104..-77), void B (z -69..6), the lobby void
	R(m, "z", -291, -104, -77, y2, {})
	R(m, "z", -271, -104, -77, y2, {})
	R(m, "x", -104, -291, -271, y2, {})
	R(m, "x", -77, -291, -271, y2, { { -288.5, -283.5 }, { -278.5, -273.5 } })
	R(m, "z", -291, -69, 6, y2, {})
	R(m, "z", -271, -69, 6, y2, {})
	R(m, "x", -69, -291, -271, y2, { { -288.5, -283.5 }, { -278.5, -273.5 } })
	R(m, "x", 6, -291, -271, y2, { { -289.7, -281.3 }, { -280.7, -272.3 } })
	R(m, "z", -262, -60, -18, y2, {})
	-- floor 3: void A (z -102..-26), void B (z -18..6)
	R(m, "z", -291, -102, -26, y3, {})
	R(m, "z", -271, -102, -26, y3, {})
	R(m, "x", -102, -291, -271, y3, { { -288.5, -283.5 }, { -278.5, -273.5 } })
	R(m, "x", -26, -291, -271, y3, {})
	R(m, "z", -291, -18, 6, y3, {})
	R(m, "z", -271, -18, 6, y3, {})
	R(m, "x", -18, -291, -271, y3, { { -280, -273 } })
	R(m, "x", 6, -291, -271, y3, {})
	-- slab edges (white fascia under the railings)
	-- (30 Nov) the white edge strips sit on the open side of each slab edge, just below floor level (no flicker)
	for _, r in { { -291, -290.75, -104, -77, 2 }, { -271.25, -271, -104, -77, 2 }, { -291, -290.75, -69, 6, 2 }, { -271.25, -271, -69, 6, 2 },
		{ -291, -290.75, -102, -26, 3 }, { -271.25, -271, -102, -26, 3 }, { -291, -290.75, -18, 6, 3 }, { -271.25, -271, -18, 6, 3 } } do
		local y = FL[r[5]]
		bx(m, "SlabEdge", r[1], r[2], y - 1.3, y - 0.03, r[3], r[4], H.WHITE, M.SmoothPlastic, true)
	end
	-- lift: 3 stops at the north end (Press E on a button = go to that floor)
	local L = H.model(m, "Lift")
	local x0, x1, z0, z1 = -285, -277, -118, -110
	bx(L, "Shaft", x0, x0 + 0.6, 0.5, 47.5, z0, z1, H.METAL, M.Metal)
	bx(L, "Shaft", x1 - 0.6, x1, 0.5, 47.5, z0, z1, H.METAL, M.Metal)
	bx(L, "Shaft", x0, x1, 0.5, 47.5, z0, z0 + 0.6, H.METAL, M.Metal)
	local cuts = {}
	for _, F in FL do table.insert(cuts, { -283, -279, F - 1, F + 8, open = true }) end
	H.wall(L, "ShaftFront", "x", z1 - 0.6, z1, x0, x1, 0.5, 47.5, cuts, H.METAL, M.Metal)
	for i, F in FL do
		for _, sd in { -1, 1 } do
			local d = bx(L, "LiftDoor", -281 + sd - 1, -281 + sd + 1, F, F + 8, z1 - 0.35, z1 - 0.15, rgb(185, 190, 196), M.Metal)
			d:SetAttribute("ClosedCF", d.CFrame)
			d:SetAttribute("OpenOffset", V(sd * 1.9, 0, 0))
			CS:AddTag(d, "AutoDoor")
		end
		local ind = bx(L, "FloorNumber", -282.2, -279.8, F + 8.5, F + 10, z1, z1 + 0.1, rgb(25, 25, 30), M.SmoothPlastic, true)
		H.sign(ind, Enum.NormalId.Back, tostring(i), rgb(255, 200, 60), Enum.Font.GothamBold)
		local k = 0
		for j = 1, 3 do
			if j ~= i then
				local btn = bx(L, "LiftButton", x1 - 0.8, x1 - 0.6, F + 3.6 + k * 1.3, F + 4.6 + k * 1.3, -114.5, -113.5, j > i and rgb(120, 220, 140) or rgb(255, 200, 90), M.Neon, true)
				btn.CanQuery = true
				H.sign(btn, Enum.NormalId.Left, tostring(j), rgb(20, 20, 20), Enum.Font.GothamBold)
				H.tag(btn, "BBLift", { From = i, To = j })
				k += 1
			end
		end
		bx(L, "LiftLight", x0 + 1.5, x1 - 1.5, H.CEIL[i] - 0.2, H.CEIL[i], z0 + 1.5, z1 - 1.5, rgb(255, 250, 240), M.Neon, true)
		bx(L, "LiftMirror", x0 + 0.6, x0 + 0.7, F + 2, F + 7.5, z0 + 1, z1 - 1, rgb(200, 215, 225), M.Glass, true).Transparency = 0.2
	end
	-- wishing fountain in the middle of the ground floor (TownLife: toss a coin)
	local fx, fz = -281, -89
	local basin = H.cyl(m, "FountainBasin", fx, 0.5, fz, 11, 1.8, rgb(215, 210, 200), M.Marble)
	H.interact(basin, "Fountain")
	H.cyl(m, "FountainWater", fx, 1.6, fz, 10, 0.5, rgb(90, 170, 220), M.Glass, true).Transparency = 0.3
	H.cyl(m, "FountainPillar", fx, 1.8, fz, 1.6, 3.4, rgb(215, 210, 200), M.Marble, true)
	H.cyl(m, "FountainTop", fx, 5.2, fz, 4, 0.6, rgb(215, 210, 200), M.Marble, true)
	local jet = bx(m, "FountainJet", fx - 0.3, fx + 0.3, 5.8, 6.2, fz - 0.3, fz + 0.3, rgb(180, 220, 245), M.Glass, true)
	jet.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Spray"; pe.Rate = 40; pe.Lifetime = NumberRange.new(0.8, 1.2); pe.Speed = NumberRange.new(9, 11); pe.SpreadAngle = Vector2.new(14, 14)
	pe.Acceleration = V(0, -25, 0); pe.Size = NumberSequence.new(0.35, 0.15); pe.Transparency = NumberSequence.new(0.3, 0.8)
	pe.Color = ColorSequence.new(rgb(200, 230, 255)); pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"; pe.LightEmission = 0.2
	pe.Parent = jet
	-- benches and plants on the ground floor
	for _, p in { { -296, -95 }, { -296, -80 }, { -266, -95 }, { -266, -80 } } do
		bx(m, "Bench", p[1] - 1, p[1] + 1, 0.5, 2.3, p[2] - 4, p[2] + 4, H.WOOD, M.Wood)
	end
	for _, p in { { -296, -110 }, { -266, -104 }, { -296, -30 }, { -266, -30 } } do
		H.cyl(m, "Planter", p[1], 0.5, p[2], 3.4, 2.4, rgb(90, 92, 98), M.Concrete)
		H.ball(m, "Plant", V(p[1], 4, p[2]), 3.6, rgb(70, 140, 70), M.Grass)
	end
	-- directory board by the escalators
	local dir = bx(m, "Directory", -270.5, -270, 0.5, 8.5, -40, -34, rgb(30, 100, 55))
	H.sign(dir, Enum.NormalId.Left, "3  Food court · Arcade · Play area\n2  Shops · Café · Candy\n1  Supermarket · Pharmacy · Toilets", H.WHITE, Enum.Font.GothamBold)
	-- toilets sign hanging in the atrium near the toilets
	local ts = bx(m, "ToiletSign", -271, -263, 10, 11.6, -14.1, -13.9, rgb(40, 110, 190), M.SmoothPlastic, true)
	H.sign(ts, Enum.NormalId.Back, "TOILETS  →", H.WHITE, Enum.Font.GothamBold)
	H.sign(ts, Enum.NormalId.Front, "←  TOILETS", H.WHITE, Enum.Font.GothamBold)
	-- lights under the bridges and the walkways
	H.lights(m, -296, -266, -120, -106, H.CEIL[1], 30, 14, 1)
	H.lights(m, -296, -266, -60, 10, H.CEIL[2], 30, 14, 3)
	H.lights(m, -296, -266, -120, 10, H.CEIL[3], 30, 26, 3)
	return m
end

---------------------------------------------------------------- outside: service yard, trees, benches, trolley shelter
function H.outside(root)
	local m = H.section(root, "Outside")
	-- service yard (behind the car park, in from the east road)
	bx(m, "Yard", -205, -24, -0.3, 0.2, -124, -86, rgb(78, 80, 86), M.Asphalt)
	for i = 0, 3 do
		local z = -122 + i * 9
		if i < 3 then bx(m, "YardLine", -204, -184, 0.2, 0.24, z + 8.6, z + 9, rgb(240, 200, 60), M.SmoothPlastic, true) end
	end
	bx(m, "YardLine", -204, -184, 0.2, 0.24, -122.4, -122, rgb(240, 200, 60), M.SmoothPlastic, true)
	local yl = bx(m, "YardWords", -196, -190, 0.2, 0.25, -112, -100, rgb(240, 200, 60), M.SmoothPlastic, true)
	H.sign(yl, Enum.NormalId.Top, "LOADING", rgb(40, 40, 44), Enum.Font.GothamBold)
	-- driveway over the pavement to the east road
	bx(m, "Driveway", -24, -13.6, 0.2, 0.8, -118, -96, rgb(84, 86, 92), M.Asphalt)
	for _, z in { -118.4, -95.6 } do bx(m, "DrivewayEdge", -24, -13.6, 0.2, 0.9, z - 0.4, z + 0.4, rgb(180, 180, 176), M.Concrete) end
	mk(m, "DrivewayRamp", V(22, 0.6, 3), CFrame.new(-25.5, 0.5, -107) * CFrame.Angles(0, math.rad(90), 0), rgb(84, 86, 92), M.Asphalt, false, "WedgePart")
	local ds = bx(m, "DeliveriesSign", -27, -26.6, 4, 7, -95, -89, rgb(40, 40, 44))
	H.sign(ds, Enum.NormalId.Right, "DELIVERIES ONLY", rgb(240, 200, 60), Enum.Font.GothamBold)
	bx(m, "SignPost", -27, -26.6, 0.2, 4, -92.2, -91.8, H.METAL, M.Metal)
	-- trolley shelter by the doors
	local ts = H.model(m, "TrolleyShelter")
	bx(ts, "Roof", -204.5, -199.5, 7.6, 8, -13, -3, H.GREEN)
	for _, z in { -12.6, -3.4 } do bx(ts, "Post", -200.2, -199.8, 0.2, 7.6, z - 0.2, z + 0.2, H.METAL, M.Metal) end
	bx(ts, "Back", -204.5, -204.2, 0.5, 7.6, -13, -3, H.GLASS, M.Glass).Transparency = 0.5
	for k = 0, 4 do bx(ts, "Trolley", -203.6, -200.6, 0.8, 3.8, -11.8 + k * 1.8, -10.8 + k * 1.8, rgb(185, 190, 196), M.DiamondPlate).Transparency = 0.15 end
	-- trees, benches and a bike rack along South Street
	for _, x in { -415, -385, -345, -305, -255, -220 } do
		H.cyl(m, "TreeTrunk", x, 0, 30, 1.2, 7, rgb(110, 80, 55), M.Wood)
		H.ball(m, "TreeTop", V(x, 9, 30), 8, rgb(80, 150, 70), M.Grass)
	end
	for _, x in { -365, -280 } do
		bx(m, "Bench", x - 4, x + 4, 0, 1.8, 29, 31, H.WOOD, M.Wood)
		bx(m, "BenchBack", x - 4, x + 4, 1.8, 3.4, 30.6, 31, H.WOOD, M.Wood)
	end
	for k = 0, 3 do bx(m, "BikeRack", -240 + k * 2, -239.7 + k * 2, 0, 2.6, 27, 30, H.METAL, M.Metal) end
	return m
end

---------------------------------------------------------------- finish: FarCull tags, counts
function H.finish(root)
	local n = 0
	for _, d in root:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
	CS:AddTag(root, "FarCull")
	root:SetAttribute("CullPos", V(-315, 24, -51))
	root:SetAttribute("CullRadius", 150)
	for _, name in { "Inside", "Ground", "Toilets", "Floor2", "Floor3", "Atrium" } do
		local s = root:FindFirstChild(name)
		if s then
			CS:AddTag(s, "FarCull")
			local cf, size = s:GetBoundingBox()
			s:SetAttribute("CullPos", cf.Position)
			s:SetAttribute("CullRadius", math.max(size.X, size.Z) / 2)
			s:SetAttribute("CullView", 220)
		end
	end
	return n
end

return H
