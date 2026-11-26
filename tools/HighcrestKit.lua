-- HighcrestKit (HK): building blocks for the Highcrest houses (2026-11-14).
-- Everything is plain anchored parts. Interactive things are only TAGGED here; ServerScriptService.HighcrestInteract
-- makes them work at runtime:
--   HC_Door   (Model, PrimaryPart): attribute Mode = "Auto" (slides/swings open when someone is near) | "Prompt" | "Roll";
--             OpenCF = the PrimaryPart's open CFrame (the model is pivoted between ClosedCF and OpenCF)
--   HC_Switch (Part): attribute Group -> toggles every light in models tagged HC_Light with that Group
--   HC_Toggle (Part): attribute Group, Action -> toggles effects (Fire, ParticleEmitter, lights) tagged HC_Effect + screens HC_Screen
--   HC_Seat   (Seat): gets a "Sit" prompt (touch sitting is off: CanTouch = false)
--   HC_Turntable (Model): spins slowly
--   HC_Lift   (Model): attribute Rise; prompt moves it up/down
local HK = {}
local V = Vector3.new
local M = Enum.Material
local CS = game:GetService("CollectionService")

HK.C = {
	White = Color3.fromRGB(242, 242, 238), Concrete = Color3.fromRGB(205, 203, 196), Dark = Color3.fromRGB(38, 38, 42),
	Glass = Color3.fromRGB(170, 214, 232), Wood = Color3.fromRGB(196, 160, 118), DarkWood = Color3.fromRGB(92, 64, 44),
	Stone = Color3.fromRGB(74, 71, 68), Marble = Color3.fromRGB(236, 234, 228), Gold = Color3.fromRGB(212, 175, 95),
	Fabric = Color3.fromRGB(150, 150, 156), Cream = Color3.fromRGB(232, 222, 200), Water = Color3.fromRGB(70, 170, 225),
	Green = Color3.fromRGB(78, 139, 58), Leaf = Color3.fromRGB(60, 112, 50), Black = Color3.fromRGB(22, 22, 24),
}

function HK.P(parent, name, size, cf, color, mat, o)
	local p = Instance.new(o and o.cls or "Part")
	p.Name = name; p.Size = size; p.CFrame = cf
	p.Color = color or HK.C.White; p.Material = mat or M.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if o then
		if o.t then p.Transparency = o.t end
		if o.nc then p.CanCollide = false; p.CanTouch = false end
		if o.nq then p.CanQuery = false end
		if o.shape then p.Shape = o.shape end
		if o.refl then p.Reflectance = o.refl end
		if o.noShadow then p.CastShadow = false end
	end
	p.Parent = parent
	return p
end
local P = HK.P

function HK.model(parent, name)
	local m = Instance.new("Model"); m.Name = name; m.Parent = parent
	return m
end
function HK.folder(parent, name)
	local f = parent:FindFirstChild(name)
	if not f then f = Instance.new("Folder"); f.Name = name; f.Parent = parent end
	return f
end

-- axis-aligned box from two corners (x0,y0,z0)-(x1,y1,z1)
function HK.box(parent, name, x0, y0, z0, x1, y1, z1, color, mat, o)
	return P(parent, name, V(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0)), CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), color, mat, o)
end

-- straight wall from (x0,z0) to (x1,z1), bottom y0, height h, thickness t; openings = { {a, b, oy0, oy1}, ... } in studs
-- along the wall from (x0,z0), heights relative to y0: a wall piece is kept BELOW oy0 and ABOVE oy1 (a door = {a, b, 0, doorHeight}). Glass walls: o = HK.GLASS (adds mullions every 'mull' studs)
HK.GLASS = { glass = true }
function HK.wall(parent, name, x0, z0, x1, z1, y0, h, t, color, mat, openings, o)
	local a, b = V(x0, 0, z0), V(x1, 0, z1)
	local len = (b - a).Magnitude
	local dir = (b - a).Unit
	local cf0 = CFrame.lookAt(a, b) -- -Z along the wall
	local glass = o and o.glass
	local function seg(s0, s1, yy0, yy1)
		if s1 - s0 < 0.05 or yy1 - yy0 < 0.05 then return end
		local c = cf0 * CFrame.new(0, y0 + (yy0 + yy1) / 2, -(s0 + s1) / 2)
		if glass then
			P(parent, name, V(t * 0.4, yy1 - yy0, s1 - s0), c, HK.C.Glass, M.Glass, { t = 0.55, refl = 0.08 })
		else
			P(parent, name, V(t, yy1 - yy0, s1 - s0), c, color, mat)
		end
	end
	openings = openings or {}
	table.sort(openings, function(p, q) return p[1] < q[1] end)
	local cur = 0
	for _, op in ipairs(openings) do
		seg(cur, op[1], 0, h)
		seg(op[1], op[2], 0, op[3])
		seg(op[1], op[2], op[4], h)
		cur = op[2]
	end
	seg(cur, len, 0, h)
	if glass then
		-- slim dark frame: top rail, bottom rail (stopped at doorways), mullions, and a full frame round every opening
		local fr = HK.C.Dark
		local function rail(s0, s1, yc, hh)
			if s1 - s0 > 0.05 then P(parent, name .. "Frame", V(t * 0.6, hh, s1 - s0), cf0 * CFrame.new(0, y0 + yc, -(s0 + s1) / 2), fr, M.Metal) end
		end
		rail(0, len, h - 0.2, 0.4)
		local c0 = 0
		for _, op in ipairs(openings) do
			if op[3] <= 0.01 then rail(c0, op[1], 0.2, 0.4); c0 = op[2] end
		end
		rail(c0, len, 0.2, 0.4)
		for _, op in ipairs(openings) do
			-- jambs both sides, a head bar over the opening (under the glass above it), a sill if it starts above the floor, a flush threshold
			for _, s in ipairs({ op[1], op[2] }) do
				P(parent, name .. "Jamb", V(t * 0.7, h, 0.45), cf0 * CFrame.new(0, y0 + h / 2, -s), fr, M.Metal)
			end
			if op[4] < h - 0.3 then rail(op[1], op[2], op[4] + 0.2, 0.4) end
			if op[3] > 0.05 then rail(op[1], op[2], op[3] - 0.2, 0.4)
			else P(parent, name .. "Threshold", V(t * 0.7, 0.1, op[2] - op[1]), cf0 * CFrame.new(0, y0 + 0.05, -(op[1] + op[2]) / 2), fr, M.Metal, { nc = true }) end
		end
		local step = o.mull or 10
		local n = math.max(1, math.floor(len / step + 0.5))
		for i = 0, n do
			local s = len * i / n
			local blocked = false
			for _, op in ipairs(openings) do if s > op[1] - 1.2 and s < op[2] + 1.2 then blocked = true end end
			if not blocked then P(parent, name .. "Mullion", V(t * 0.6, h, 0.35), cf0 * CFrame.new(0, y0 + h / 2, -s), fr, M.Metal) end
		end
	end
	return len, dir
end

-- straight stairs: bottom front edge centre at 'base' (Vector3, floor height), climbing towards 'dir' (flat unit), width w,
-- total rise, step rise ~1. Returns run length.
function HK.stairs(parent, name, base, dir, w, rise, color, mat, rail, solid)
	local n = math.max(1, math.ceil(rise / 1.0))
	local r = rise / n
	local run = 1.6
	local cf = CFrame.lookAt(base, base + dir)
	for i = 1, n do
		local top = r * i
		local th = solid and top or math.min(top, 0.8)
		P(parent, name, V(w, th, run), cf * CFrame.new(0, top - th / 2, -(i - 0.5) * run), color, mat)
	end
	if not solid then -- a dark steel stringer under each side (starts 1.3 up the slope, so it doesn't poke through
		-- the floor into the room below)
		local L = n * run
		local len = math.sqrt(L * L + rise * rise)
		local sc = CFrame.lookAt(base, base + dir * L + V(0, rise, 0))
		local s0 = 1.3
		for _, s in ipairs({ -1, 1 }) do
			P(parent, name .. "Stringer", V(0.4, 1.2, len - s0), sc * CFrame.new(s * (w / 2 - 0.2), -0.9, -(s0 + len) / 2), HK.C.Dark, M.Metal)
		end
	end
	if rail then
		local L = n * run
		local slope = CFrame.lookAt(base + V(0, 3.6, 0), base + dir * L + V(0, rise + 3.6, 0))
		local len = math.sqrt(L * L + rise * rise)
		for _, s in ipairs({ -1, 1 }) do
			P(parent, name .. "Rail", V(0.25, 0.25, len), slope * CFrame.new(s * (w / 2 - 0.15), 0, -len / 2), HK.C.Dark, M.Metal)
			P(parent, name .. "RailGlass", V(0.15, 2.8, len), slope * CFrame.new(s * (w / 2 - 0.15), -1.5, -len / 2), HK.C.Glass, M.Glass, { t = 0.6 })
		end
	end
	return n * run
end

-- ======== lights and switches ========
-- ceiling light: a flat glowing puck under the ceiling at (x, yCeil, z)
function HK.ceilingLight(parent, group, x, yCeil, z, range, color)
	local m = HK.model(parent, "CeilingLight")
	local p = P(m, "Bulb", V(2.2, 0.15, 2.2), CFrame.new(x, yCeil - 0.08, z), Color3.fromRGB(255, 244, 222), M.Neon, { nc = true, noShadow = true })
	local L = Instance.new("PointLight"); L.Range = math.min(range or 16, 16); L.Brightness = 0.35; L.Color = color or Color3.fromRGB(255, 226, 188); L.Shadows = false; L.Parent = p
	m:SetAttribute("Group", group)
	CS:AddTag(m, "HC_Light")
	return m
end
function HK.pendant(parent, group, x, yCeil, z, drop, color)
	local m = HK.model(parent, "Pendant")
	P(m, "Cord", V(0.1, drop, 0.1), CFrame.new(x, yCeil - drop / 2, z), HK.C.Dark, M.Metal, { nc = true })
	local g = P(m, "Bulb", V(1.6, 1.6, 1.6), CFrame.new(x, yCeil - drop - 0.6, z), color or Color3.fromRGB(255, 220, 160), M.Neon, { nc = true, shape = Enum.PartType.Ball, noShadow = true })
	local L = Instance.new("PointLight"); L.Range = 14; L.Brightness = 0.5; L.Color = Color3.fromRGB(255, 214, 160); L.Shadows = false; L.Parent = g
	m:SetAttribute("Group", group)
	CS:AddTag(m, "HC_Light")
	return m
end
-- wall switch plate at cf (facing out of the wall)
function HK.switch(parent, group, cf, label)
	local p = P(parent, "LightSwitch", V(0.6, 0.9, 0.12), cf, Color3.fromRGB(245, 245, 240), M.SmoothPlastic)
	P(parent, "SwitchRocker", V(0.25, 0.4, 0.1), cf * CFrame.new(0, 0, -0.08), Color3.fromRGB(200, 200, 196), M.SmoothPlastic, { nc = true })
	p:SetAttribute("Group", group)
	p:SetAttribute("Label", label or "Lights")
	CS:AddTag(p, "HC_Switch")
	return p
end

-- ======== doors ========
-- swing door: hinge at (hx, y0, hz), the leaf runs from the hinge towards 'dir' (flat unit) for width w, height h.
-- swing > 0 opens it towards (up x dir), swing < 0 towards (dir x up). frameDepth: adds a frame (two jambs + head) round the doorway.
function HK.swingDoor(parent, name, hinge, dir, w, h, color, mat, swing, mode, glass, frameDepth)
	local m = HK.model(parent, name)
	local cf = CFrame.lookAt(hinge, hinge + dir) * CFrame.Angles(0, math.rad(90), 0) -- local X runs along the door (towards dir)
	local leaf = P(m, "Leaf", V(w, h, 0.3), cf * CFrame.new(w / 2, h / 2, 0), glass and HK.C.Glass or color, glass and M.Glass or mat, glass and { t = 0.5 } or nil)
	for _, s in ipairs({ -1, 1 }) do
		P(m, "Handle", V(0.7, 0.2, 0.2), cf * CFrame.new(w - 0.7, h * 0.45, s * 0.3), HK.C.Gold, M.Metal, { nc = true })
	end
	if frameDepth then
		local fc = Color3.fromRGB(225, 222, 214)
		P(parent, name .. "Frame", V(0.3, h + 0.3, frameDepth), cf * CFrame.new(-0.15, (h + 0.3) / 2, 0), fc, M.SmoothPlastic)
		P(parent, name .. "Frame", V(0.3, h + 0.3, frameDepth), cf * CFrame.new(w + 0.15, (h + 0.3) / 2, 0), fc, M.SmoothPlastic)
		P(parent, name .. "Frame", V(w + 0.6, 0.3, frameDepth), cf * CFrame.new(w / 2, h + 0.15, 0), fc, M.SmoothPlastic)
	end
	local pivot = P(m, "Hinge", V(0.3, h, 0.3), cf * CFrame.new(0, h / 2, 0), color, mat, { t = 1, nc = true })
	m.PrimaryPart = pivot
	m:SetAttribute("Mode", mode or "Prompt")
	m:SetAttribute("OpenCF", pivot.CFrame * CFrame.Angles(0, math.rad(swing or 95), 0))
	CS:AddTag(m, "HC_Door")
	return m
end
-- sliding door: the doorway's centre is cf (local X along the wall, local Z across it), the leaf hangs 'off' studs
-- in front of the wall (local Z) so it slides past the fixed glass beside it, 'slide' studs along local X.
-- The leaf has a full frame; a track bar runs along the top of the slide.
function HK.slideDoor(parent, name, cf, w, h, slide, mode, color, off)
	local m = HK.model(parent, name)
	local c = cf * CFrame.new(0, 0, off or 0)
	local fc = color or HK.C.Dark
	local leaf = P(m, "Leaf", V(w - 0.4, h - 0.4, 0.2), c, HK.C.Glass, M.Glass, { t = 0.45, refl = 0.1 })
	P(m, "Edge", V(0.3, h, 0.36), c * CFrame.new(w / 2 - 0.15, 0, 0), fc, M.Metal)
	P(m, "Edge", V(0.3, h, 0.36), c * CFrame.new(-w / 2 + 0.15, 0, 0), fc, M.Metal)
	P(m, "Edge", V(w, 0.3, 0.36), c * CFrame.new(0, h / 2 - 0.15, 0), fc, M.Metal)
	P(m, "Edge", V(w, 0.3, 0.36), c * CFrame.new(0, -h / 2 + 0.15, 0), fc, M.Metal)
	for _, s in ipairs({ -1, 1 }) do
		P(m, "Pull", V(0.15, 2.5, 0.2), c * CFrame.new(-(w / 2 - 0.8) * math.sign(slide), 0, s * 0.3), HK.C.Gold, M.Metal, { nc = true })
	end
	if off and off ~= 0 then
		P(parent, name .. "Track", V(w + math.abs(slide), 0.3, 0.3), c * CFrame.new(slide / 2, h / 2 + 0.15, 0), fc, M.Metal)
	end
	m.PrimaryPart = leaf
	m:SetAttribute("Mode", mode or "Auto")
	m:SetAttribute("OpenCF", leaf.CFrame * CFrame.new(slide, 0, 0))
	CS:AddTag(m, "HC_Door")
	return m
end
-- garage door: centre cf (local -Z = inside the garage), width w, height h. Opens up and over: it ends lying flat
-- just under the ceiling inside (needs ~2.6 studs of wall above the opening), never through the floor above.
function HK.rollDoor(parent, name, cf, w, h)
	local m = HK.model(parent, name)
	local main = P(m, "Panel", V(w, h, 0.4), cf, Color3.fromRGB(70, 70, 74), M.Metal)
	for i = 1, math.floor(h / 1.2) do
		P(m, "Slat", V(w, 0.12, 0.5), cf * CFrame.new(0, -h / 2 + i * 1.2, 0), Color3.fromRGB(50, 50, 54), M.Metal, { nc = true })
	end
	m.PrimaryPart = main
	m:SetAttribute("Mode", "Roll")
	m:SetAttribute("OpenCF", main.CFrame * CFrame.new(0, h / 2 + 2.2, -h / 2 - 0.7) * CFrame.Angles(math.rad(-90), 0, 0))
	CS:AddTag(m, "HC_Door")
	return m
end

-- ======== furniture (cf = floor point, LookVector = the way it faces) ========
local function seat(parent, cf, label)
	local s = Instance.new("Seat")
	s.Name = "Seat"; s.Size = V(2, 0.4, 2); s.CFrame = cf; s.Anchored = true
	s.Transparency = 1; s.CanCollide = false; s.CanTouch = false
	s:SetAttribute("Label", label or "Sit")
	s.Parent = parent
	CS:AddTag(s, "HC_Seat")
	return s
end
HK.seat = seat

function HK.sofa(parent, cf, w, color, legColor)
	local m = HK.model(parent, "Sofa")
	color = color or HK.C.Fabric
	P(m, "Base", V(w, 1.3, 3.4), cf * CFrame.new(0, 0.95, 0), color, M.Fabric)
	P(m, "Cushion", V(w - 1.2, 0.6, 2.6), cf * CFrame.new(0, 1.9, -0.25), color:Lerp(Color3.new(1, 1, 1), 0.12), M.Fabric)
	P(m, "Back", V(w, 2.4, 0.9), cf * CFrame.new(0, 2.5, 1.25), color, M.Fabric)
	for _, s in ipairs({ -1, 1 }) do P(m, "Arm", V(0.7, 1.4, 3.4), cf * CFrame.new(s * (w / 2 - 0.35), 2.0, 0), color, M.Fabric) end
	for _, x in ipairs({ -w / 2 + 0.4, w / 2 - 0.4 }) do for _, z in ipairs({ -1.4, 1.4 }) do
		P(m, "Leg", V(0.3, 0.3, 0.3), cf * CFrame.new(x, 0.15, z), legColor or HK.C.Dark, M.Metal)
	end end
	for i = 1, math.max(1, math.floor((w - 1.2) / 3)) do
		local x = -w / 2 + 0.6 + (i - 0.5) * (w - 1.2) / math.max(1, math.floor((w - 1.2) / 3))
		seat(m, cf * CFrame.new(x, 2.1, -0.3))
		P(m, "Pillow", V(1.6, 1.3, 0.5), cf * CFrame.new(x, 2.7, 0.65) * CFrame.Angles(math.rad(-12), 0, 0), Color3.fromHSV((i * 0.17) % 1, 0.25, 0.92), M.Fabric, { nc = true })
	end
	return m
end
function HK.armchair(parent, cf, color)
	local m = HK.model(parent, "Armchair")
	P(m, "Base", V(3.4, 1.3, 3.2), cf * CFrame.new(0, 0.95, 0), color, M.Fabric)
	P(m, "Back", V(3.4, 2.4, 0.8), cf * CFrame.new(0, 2.5, 1.2), color, M.Fabric)
	for _, s in ipairs({ -1, 1 }) do P(m, "Arm", V(0.6, 1.4, 3.2), cf * CFrame.new(s * 1.4, 2.0, 0), color, M.Fabric) end
	seat(m, cf * CFrame.new(0, 2.0, -0.2))
	return m
end
function HK.table(parent, cf, w, d, h, color, mat, legColor)
	local m = HK.model(parent, "Table")
	P(m, "Top", V(w, 0.3, d), cf * CFrame.new(0, h - 0.15, 0), color, mat or M.Wood)
	for _, x in ipairs({ -w / 2 + 0.4, w / 2 - 0.4 }) do for _, z in ipairs({ -d / 2 + 0.4, d / 2 - 0.4 }) do
		P(m, "Leg", V(0.3, h - 0.3, 0.3), cf * CFrame.new(x, (h - 0.3) / 2, z), legColor or color, legColor and M.Metal or (mat or M.Wood))
	end end
	return m
end
function HK.chair(parent, cf, color, seatColor)
	local m = HK.model(parent, "Chair")
	P(m, "SeatPad", V(1.8, 0.3, 1.8), cf * CFrame.new(0, 1.7, 0), seatColor or color, M.Fabric)
	P(m, "Back", V(1.8, 2.0, 0.25), cf * CFrame.new(0, 2.9, 0.8), color, M.Wood)
	for _, x in ipairs({ -0.7, 0.7 }) do for _, z in ipairs({ -0.7, 0.7 }) do
		P(m, "Leg", V(0.2, 1.6, 0.2), cf * CFrame.new(x, 0.8, z), color, M.Wood)
	end end
	seat(m, cf * CFrame.new(0, 1.85, 0))
	return m
end
function HK.stool(parent, cf, color)
	local m = HK.model(parent, "Stool")
	P(m, "Top", V(1.5, 0.3, 1.5), cf * CFrame.new(0, 3.0, 0), color or HK.C.Dark, M.Fabric, { shape = Enum.PartType.Cylinder })
	m.Top.CFrame = cf * CFrame.new(0, 3.0, 0) * CFrame.Angles(0, 0, math.rad(90))
	P(m, "Pole", V(0.3, 2.9, 0.3), cf * CFrame.new(0, 1.45, 0), HK.C.Dark, M.Metal)
	P(m, "Foot", V(1.3, 0.15, 1.3), cf * CFrame.new(0, 0.08, 0), HK.C.Dark, M.Metal)
	seat(m, cf * CFrame.new(0, 3.2, 0))
	return m
end
function HK.diningSet(parent, cf, len, color, chairColor)
	local m = HK.model(parent, "Dining")
	HK.table(m, cf, len, 4.4, 2.9, color, M.Wood)
	local n = math.max(1, math.floor(len / 3))
	for i = 1, n do
		local x = -len / 2 + (i - 0.5) * len / n
		HK.chair(m, cf * CFrame.new(x, 0, -3.1) * CFrame.Angles(0, math.rad(180), 0), chairColor or HK.C.DarkWood, HK.C.Cream)
		HK.chair(m, cf * CFrame.new(x, 0, 3.1), chairColor or HK.C.DarkWood, HK.C.Cream)
	end
	return m
end
function HK.rug(parent, cf, w, d, color)
	return P(parent, "Rug", V(w, 0.08, d), cf * CFrame.new(0, 0.04, 0), color, M.Fabric, { nc = true })
end
function HK.plant(parent, cf, h)
	local m = HK.model(parent, "Plant")
	h = h or 5
	P(m, "Pot", V(1.6, 1.6, 1.6), cf * CFrame.new(0, 0.8, 0), Color3.fromRGB(235, 232, 225), M.SmoothPlastic)
	P(m, "Soil", V(1.4, 0.1, 1.4), cf * CFrame.new(0, 1.6, 0), Color3.fromRGB(70, 50, 35), M.Ground, { nc = true })
	for i = 1, 5 do
		local a = i * 72
		P(m, "Leaf", V(0.8, h * 0.6, 0.3), cf * CFrame.new(0, 1.6 + h * 0.3, 0) * CFrame.Angles(0, math.rad(a), math.rad(18)), HK.C.Leaf, M.Grass, { nc = true })
	end
	return m
end
function HK.bookshelf(parent, cf, w, h, color)
	local m = HK.model(parent, "Bookshelf")
	P(m, "Back", V(w, h, 0.2), cf * CFrame.new(0, h / 2, 0.6), color, M.Wood)
	for _, s in ipairs({ -1, 1 }) do P(m, "Side", V(0.25, h, 1.4), cf * CFrame.new(s * (w / 2 - 0.12), h / 2, 0), color, M.Wood) end
	local rows = math.floor(h / 2)
	local rng = Random.new(math.floor(cf.X * 13 + cf.Z * 7))
	for r = 0, rows do
		P(m, "Shelf", V(w, 0.2, 1.4), cf * CFrame.new(0, r * 2 + 0.1, 0), color, M.Wood)
		if r < rows then
			local x = -w / 2 + 0.4
			while x < w / 2 - 0.6 do
				local bw = rng:NextNumber(0.25, 0.5)
				local bh = rng:NextNumber(1.1, 1.7)
				if rng:NextNumber() < 0.85 then
					P(m, "Book", V(bw, bh, 1.0), cf * CFrame.new(x + bw / 2, r * 2 + 0.2 + bh / 2, 0), Color3.fromHSV(rng:NextNumber(), rng:NextNumber(0.3, 0.7), rng:NextNumber(0.35, 0.8)), M.SmoothPlastic, { nc = true })
				end
				x += bw + 0.03
			end
		end
	end
	return m
end
function HK.bed(parent, cf, w, l, frameColor, sheetColor)
	local m = HK.model(parent, "Bed")
	P(m, "Frame", V(w + 0.6, 1.2, l + 0.6), cf * CFrame.new(0, 0.6, 0), frameColor, M.Wood)
	P(m, "Mattress", V(w, 1.0, l), cf * CFrame.new(0, 1.7, 0), Color3.fromRGB(246, 244, 240), M.Fabric)
	P(m, "Duvet", V(w + 0.1, 0.4, l * 0.62), cf * CFrame.new(0, 2.3, -l * 0.19), sheetColor, M.Fabric)
	P(m, "Headboard", V(w + 0.6, 4.2, 0.5), cf * CFrame.new(0, 2.1, l / 2 + 0.3), frameColor, M.Fabric)
	for _, s in ipairs({ -1, 1 }) do
		P(m, "Pillow", V(w / 2 - 0.4, 0.6, 1.4), cf * CFrame.new(s * w / 4, 2.45, l / 2 - 1.0), Color3.fromRGB(250, 250, 248), M.Fabric, { nc = true })
	end
	for _, s in ipairs({ -1, 1 }) do seat(m, cf * CFrame.new(s * w / 4, 2.3, l / 2 - 2.8), "Sit") end
	return m
end
function HK.nightstand(parent, cf, color, group)
	local m = HK.model(parent, "Nightstand")
	P(m, "Body", V(2, 2, 1.8), cf * CFrame.new(0, 1, 0), color, M.Wood)
	P(m, "LampBase", V(0.5, 1.0, 0.5), cf * CFrame.new(0, 2.5, 0), HK.C.Dark, M.Metal)
	local shade = P(m, "Shade", V(1.2, 1.0, 1.2), cf * CFrame.new(0, 3.4, 0), Color3.fromRGB(255, 236, 200), M.Neon, { nc = true, noShadow = true })
	local L = Instance.new("PointLight"); L.Range = 10; L.Brightness = 0.8; L.Color = Color3.fromRGB(255, 210, 150); L.Shadows = false; L.Parent = shade
	if group then m:SetAttribute("Group", group); CS:AddTag(m, "HC_Light") end
	return m
end
function HK.wardrobe(parent, cf, w, h, color)
	local m = HK.model(parent, "Wardrobe")
	P(m, "Body", V(w, h, 2.2), cf * CFrame.new(0, h / 2, 0), color, M.Wood)
	local n = math.max(2, math.floor(w / 2.5))
	for i = 1, n - 1 do P(m, "Gap", V(0.06, h - 0.4, 0.05), cf * CFrame.new(-w / 2 + i * w / n, h / 2, -1.12), HK.C.Dark, M.SmoothPlastic, { nc = true }) end
	for i = 1, n do P(m, "Knob", V(0.12, 0.8, 0.12), cf * CFrame.new(-w / 2 + (i - 0.5) * w / n + 0.6, h / 2, -1.18), HK.C.Gold, M.Metal, { nc = true }) end
	return m
end
function HK.desk(parent, cf, w, color)
	local m = HK.model(parent, "Desk")
	HK.table(m, cf, w, 2.6, 2.9, color, M.Wood)
	P(m, "Screen", V(2.4, 1.5, 0.15), cf * CFrame.new(0, 3.9, 0.6), HK.C.Black, M.SmoothPlastic)
	P(m, "Stand", V(0.3, 0.8, 0.3), cf * CFrame.new(0, 3.2, 0.7), HK.C.Dark, M.Metal)
	HK.chair(m, cf * CFrame.new(0, 0, -2.4) * CFrame.Angles(0, math.rad(180), 0), HK.C.Dark, HK.C.Dark)
	return m
end
-- TV (wall-mounted, facing LookVector) with an on/off screen
function HK.tv(parent, cf, w, group)
	local m = HK.model(parent, "TV")
	P(m, "Body", V(w, w * 0.56, 0.3), cf, HK.C.Black, M.SmoothPlastic)
	local scr = P(m, "Screen", V(w - 0.3, w * 0.56 - 0.3, 0.05), cf * CFrame.new(0, 0, -0.17), Color3.fromRGB(12, 12, 14), M.SmoothPlastic, { nc = true })
	scr:SetAttribute("Group", group)
	CS:AddTag(scr, "HC_Screen")
	local btn = P(m, "PowerButton", V(0.4, 0.2, 0.1), cf * CFrame.new(w / 2 - 0.6, -w * 0.28 + 0.1, -0.17), Color3.fromRGB(200, 40, 40), M.Neon, { nc = true })
	btn:SetAttribute("Group", group); btn:SetAttribute("Action", "TV")
	CS:AddTag(btn, "HC_Toggle")
	return m
end
-- fireplace: opening in a wall-ish block at cf (facing LookVector), width w
function HK.fireplace(parent, cf, w, group)
	-- cf = floor point on the wall face, front = local -z. The firebox stands OUT of the wall (an opening cut into a
	-- solid block hid the logs and the fire inside the stone).
	local m = HK.model(parent, "Fireplace")
	local D = 1.75
	local zc = 0.15 - D / 2
	local stone = HK.C.Stone
	P(m, "Surround", V(1, 4, D), cf * CFrame.new(-(w / 2 + 0.5), 2, zc), stone, M.Slate)
	P(m, "Surround", V(1, 4, D), cf * CFrame.new(w / 2 + 0.5, 2, zc), stone, M.Slate)
	P(m, "Lintel", V(w, 1.4, D), cf * CFrame.new(0, 3.3, zc), stone, M.Slate)
	P(m, "FireBase", V(w, 0.35, D), cf * CFrame.new(0, 0.175, zc), stone, M.Slate)
	P(m, "FireBack", V(w, 2.25, 0.14), cf * CFrame.new(0, 1.475, 0.07), HK.C.Black, M.Slate, { nc = true })
	for _, s in ipairs({ -1, 1 }) do
		P(m, "FireSide", V(0.06, 2.25, D - 0.3), cf * CFrame.new(s * (w / 2 - 0.03), 1.475, zc + 0.15), HK.C.Black, M.Slate, { nc = true })
	end
	P(m, "Hearth", V(w + 3, 0.2, 1.1), cf * CFrame.new(0, 0.1, 0.15 - D - 0.5), Color3.fromRGB(45, 45, 50), M.Marble)
	P(m, "Mantel", V(w + 3, 0.3, D + 0.4), cf * CFrame.new(0, 4.15, 0.15 - (D + 0.4) / 2), HK.C.DarkWood, M.Wood)
	for _, s in ipairs({ -1, 1 }) do -- gold candlesticks on the mantel
		local b = cf * CFrame.new(s * (w / 2 + 0.6), 4.3, -0.6)
		P(m, "Candlestick", V(0.5, 0.12, 0.5), b * CFrame.new(0, 0.06, 0), HK.C.Gold, M.Metal, { nc = true })
		P(m, "Candlestick", V(0.15, 0.9, 0.15), b * CFrame.new(0, 0.55, 0), HK.C.Gold, M.Metal, { nc = true })
		P(m, "Candle", V(0.18, 0.5, 0.18), b * CFrame.new(0, 1.25, 0), HK.C.White, M.SmoothPlastic, { nc = true })
	end
	for _, s in ipairs({ -0.25, 0.25 }) do -- grate
		P(m, "Grate", V(w - 0.6, 0.1, 0.1), cf * CFrame.new(0, 0.42, -0.55 + s * 2), HK.C.Dark, M.Metal, { nc = true })
	end
	local logs = P(m, "Logs", V(w - 1.2, 0.4, 0.7), cf * CFrame.new(0, 0.67, -0.55), HK.C.DarkWood, M.Wood, { nc = true })
	local f = Instance.new("Fire"); f.Size = 3; f.Heat = 4; f.Color = Color3.fromRGB(255, 140, 50); f.SecondaryColor = Color3.fromRGB(255, 220, 90); f.Parent = logs
	local L = Instance.new("PointLight"); L.Range = 14; L.Brightness = 1.2; L.Color = Color3.fromRGB(255, 150, 70); L.Parent = logs
	logs:SetAttribute("Group", group); CS:AddTag(logs, "HC_Effect")
	local btn = P(m, "Control", V(0.5, 0.5, 0.15), cf * CFrame.new(w / 2 + 0.5, 3.0, 0.15 - D - 0.08), HK.C.Gold, M.Metal, { nc = true })
	btn:SetAttribute("Group", group); btn:SetAttribute("Action", "Fire")
	CS:AddTag(btn, "HC_Toggle")
	return m
end
function HK.art(parent, cf, w, h, seed)
	local m = HK.model(parent, "Art")
	P(m, "Frame", V(w + 0.4, h + 0.4, 0.15), cf, HK.C.Dark, M.Metal)
	local rng = Random.new(seed or 1)
	P(m, "Canvas", V(w, h, 0.05), cf * CFrame.new(0, 0, -0.09), Color3.fromHSV(rng:NextNumber(), 0.15, 0.95), M.SmoothPlastic, { nc = true })
	for i = 1, 3 do
		local bw, bh = rng:NextNumber(0.2, 0.55) * w, rng:NextNumber(0.2, 0.55) * h
		P(m, "Paint", V(bw, bh, 0.04), cf * CFrame.new(rng:NextNumber(-1, 1) * (w - bw) / 2, rng:NextNumber(-1, 1) * (h - bh) / 2, -0.12 - i * 0.01), Color3.fromHSV(rng:NextNumber(), 0.7, 0.85), M.SmoothPlastic, { nc = true })
	end
	return m
end
-- kitchen run: counters along local X (w long), against the wall behind (+Z), with sink + hob + upper cupboards
function HK.kitchenRun(parent, cf, w, color, topColor, group)
	local m = HK.model(parent, "Kitchen")
	P(m, "Cabinets", V(w, 3.0, 2.4), cf * CFrame.new(0, 1.5, 0), color, M.SmoothPlastic)
	P(m, "Worktop", V(w + 0.2, 0.25, 2.6), cf * CFrame.new(0, 3.12, -0.05), topColor, M.Marble)
	P(m, "Splash", V(w, 2.6, 0.15), cf * CFrame.new(0, 4.55, 1.12), topColor, M.Marble)
	P(m, "Uppers", V(w, 2.4, 1.4), cf * CFrame.new(0, 7.2, 0.55), color, M.SmoothPlastic)
	for i = 1, math.floor(w / 2.2) do P(m, "Gap", V(0.05, 2.8, 0.05), cf * CFrame.new(-w / 2 + i * 2.2, 1.5, -1.22), HK.C.Dark, M.SmoothPlastic, { nc = true }) end
	P(m, "Sink", V(2.4, 0.1, 1.6), cf * CFrame.new(-w / 4, 3.26, -0.1), Color3.fromRGB(200, 204, 208), M.Metal, { nc = true })
	local tap = P(m, "Tap", V(0.2, 1.2, 0.2), cf * CFrame.new(-w / 4, 3.85, 0.7), Color3.fromRGB(200, 204, 208), M.Metal)
	local spout = P(m, "Spout", V(0.2, 0.2, 0.8), cf * CFrame.new(-w / 4, 4.4, 0.35), Color3.fromRGB(200, 204, 208), M.Metal, { nc = true })
	local pe = Instance.new("ParticleEmitter"); pe.Rate = 60; pe.Lifetime = NumberRange.new(0.25); pe.Speed = NumberRange.new(4); pe.EmissionDirection = Enum.NormalId.Bottom
	pe.Size = NumberSequence.new(0.18); pe.Color = ColorSequence.new(Color3.fromRGB(190, 225, 255)); pe.Transparency = NumberSequence.new(0.3); pe.Enabled = false; pe.Parent = spout
	spout:SetAttribute("Group", group .. "_Tap"); CS:AddTag(spout, "HC_Effect")
	tap:SetAttribute("Group", group .. "_Tap"); tap:SetAttribute("Action", "Tap"); CS:AddTag(tap, "HC_Toggle")
	P(m, "Hob", V(2.4, 0.06, 1.8), cf * CFrame.new(w / 4, 3.27, -0.1), HK.C.Black, M.Glass, { nc = true })
	return m
end
function HK.island(parent, cf, w, d, color, topColor)
	local m = HK.model(parent, "Island")
	P(m, "Body", V(w, 3.0, d), cf * CFrame.new(0, 1.5, 0), color, M.SmoothPlastic)
	P(m, "Top", V(w + 0.8, 0.25, d + 1.6), cf * CFrame.new(0, 3.12, -0.4), topColor, M.Marble)
	local n = math.floor(w / 2.6)
	for i = 1, n do HK.stool(m, cf * CFrame.new(-w / 2 + (i - 0.5) * w / n, 0, -d / 2 - 1.6) * CFrame.Angles(0, math.pi, 0), HK.C.Dark) end -- stools face the island
	return m
end
-- fridge with an opening door (swing prompt)
function HK.fridge(parent, cf)
	local m = HK.model(parent, "Fridge")
	P(m, "Body", V(3.2, 7, 2.6), cf * CFrame.new(0, 3.5, 0.1), Color3.fromRGB(200, 204, 208), M.Metal)
	P(m, "Inside", V(2.8, 6.4, 0.2), cf * CFrame.new(0, 3.5, -1.0), Color3.fromRGB(240, 246, 250), M.Neon, { nc = true })
	for i = 1, 3 do P(m, "Shelf", V(2.8, 0.1, 2.0), cf * CFrame.new(0, 1.5 * i + 0.5, -0.1), Color3.fromRGB(220, 230, 236), M.Glass, { t = 0.3, nc = true }) end
	for i, c in ipairs({ Color3.fromRGB(230, 80, 60), Color3.fromRGB(240, 200, 60), Color3.fromRGB(90, 170, 80) }) do
		P(m, "Food", V(0.6, 0.8, 0.6), cf * CFrame.new(-1 + i * 0.6, 1.5 * i + 0.95, -0.2), c, M.SmoothPlastic, { nc = true })
	end
	HK.swingDoor(m, "FridgeDoor", (cf * CFrame.new(1.6, 0.1, -1.3)).Position, -cf.RightVector, 3.2, 6.8, Color3.fromRGB(210, 214, 218), M.Metal, -110, "Prompt")
	return m
end
function HK.bathtub(parent, cf, l, w)
	local m = HK.model(parent, "Bathtub")
	P(m, "Tub", V(w, 2.0, l), cf * CFrame.new(0, 1, 0), Color3.fromRGB(250, 250, 250), M.SmoothPlastic)
	P(m, "Water", V(w - 0.8, 0.1, l - 0.8), cf * CFrame.new(0, 1.85, 0), Color3.fromRGB(170, 215, 240), M.Glass, { t = 0.3, nc = true })
	P(m, "Tap", V(0.25, 0.9, 0.25), cf * CFrame.new(0, 2.4, l / 2 - 0.4), Color3.fromRGB(200, 204, 208), M.Metal)
	return m
end
function HK.toilet(parent, cf)
	local m = HK.model(parent, "Toilet")
	P(m, "Bowl", V(1.6, 1.6, 2.2), cf * CFrame.new(0, 0.8, -0.2), Color3.fromRGB(250, 250, 250), M.SmoothPlastic)
	P(m, "Tank", V(1.8, 1.6, 0.8), cf * CFrame.new(0, 2.0, 0.9), Color3.fromRGB(250, 250, 250), M.SmoothPlastic)
	return m
end
function HK.vanity(parent, cf, w, group)
	local m = HK.model(parent, "Vanity")
	P(m, "Unit", V(w, 2.8, 2), cf * CFrame.new(0, 1.4, 0), HK.C.DarkWood, M.Wood)
	P(m, "Top", V(w + 0.2, 0.2, 2.1), cf * CFrame.new(0, 2.9, 0), HK.C.Marble, M.Marble)
	P(m, "Mirror", V(w - 0.4, 3.2, 0.1), cf * CFrame.new(0, 5.2, 0.95), Color3.fromRGB(210, 225, 232), M.Glass, { refl = 0.6 })
	local spout = P(m, "Spout", V(0.2, 0.2, 0.6), cf * CFrame.new(0, 3.6, 0.55), Color3.fromRGB(200, 204, 208), M.Metal, { nc = true })
	local pe = Instance.new("ParticleEmitter"); pe.Rate = 50; pe.Lifetime = NumberRange.new(0.2); pe.Speed = NumberRange.new(4); pe.EmissionDirection = Enum.NormalId.Bottom
	pe.Size = NumberSequence.new(0.15); pe.Color = ColorSequence.new(Color3.fromRGB(190, 225, 255)); pe.Transparency = NumberSequence.new(0.3); pe.Enabled = false; pe.Parent = spout
	spout:SetAttribute("Group", group); CS:AddTag(spout, "HC_Effect")
	local tap = P(m, "Tap", V(0.2, 0.7, 0.2), cf * CFrame.new(0, 3.3, 0.8), Color3.fromRGB(200, 204, 208), M.Metal)
	tap:SetAttribute("Group", group); tap:SetAttribute("Action", "Tap"); CS:AddTag(tap, "HC_Toggle")
	return m
end
-- walk-in shower: glass on the open sides, head with water you can turn on
function HK.shower(parent, cf, s, group)
	local m = HK.model(parent, "Shower")
	P(m, "Tray", V(s, 0.2, s), cf * CFrame.new(0, 0.1, 0), Color3.fromRGB(235, 235, 232), M.SmoothPlastic)
	P(m, "Glass", V(s, 7, 0.15), cf * CFrame.new(0, 3.6, -s / 2), HK.C.Glass, M.Glass, { t = 0.65 })
	local head = P(m, "Head", V(1.2, 0.15, 1.2), cf * CFrame.new(0, 7.6, s / 2 - 1.2), Color3.fromRGB(200, 204, 208), M.Metal, { nc = true })
	P(m, "Arm", V(0.15, 0.15, 1.0), cf * CFrame.new(0, 7.7, s / 2 - 0.5), Color3.fromRGB(200, 204, 208), M.Metal, { nc = true })
	local pe = Instance.new("ParticleEmitter"); pe.Rate = 120; pe.Lifetime = NumberRange.new(0.5); pe.Speed = NumberRange.new(12); pe.SpreadAngle = Vector2.new(12, 12)
	pe.EmissionDirection = Enum.NormalId.Bottom; pe.Size = NumberSequence.new(0.12); pe.Color = ColorSequence.new(Color3.fromRGB(200, 230, 255)); pe.Transparency = NumberSequence.new(0.35); pe.Enabled = false; pe.Parent = head
	head:SetAttribute("Group", group); CS:AddTag(head, "HC_Effect")
	local valve = P(m, "Valve", V(0.6, 0.6, 0.2), cf * CFrame.new(s / 2 - 1.0, 4, s / 2 - 0.15), Color3.fromRGB(200, 204, 208), M.Metal)
	valve:SetAttribute("Group", group); valve:SetAttribute("Action", "Shower"); CS:AddTag(valve, "HC_Toggle")
	return m
end
-- display car: a copy of one of the stripped preview cars (ReplicatedStorage.CarPreviews), anchored, at cf (floor point)
function HK.displayCar(parent, cf, id)
	local src = game.ServerStorage:FindFirstChild("CarPreviewModels") -- (25 Nov: moved out of ReplicatedStorage)
	src = src and (src:FindFirstChild(id) or src:GetChildren()[1])
	if not src then return nil end
	local c = src:Clone()
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true; d.CanTouch = false end
		if d:IsA("Script") or d:IsA("LocalScript") then d:Destroy() end
	end
	local cfB, size = c:GetBoundingBox()
	local pivot = c:GetPivot()
	-- put the bottom of the TYRES on the floor (a spun wheel's box corners and some light parts sit lower than the
	-- round tyre, so the bounding box made cars float; creator 09:10)
	local low = math.huge
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") and (d.Name == "WheelTyre" or d.Name:lower():find("tyre") or d.Name:lower():find("tire")) then
			local r = math.max(d.Size.X, d.Size.Y, d.Size.Z) / 2
			low = math.min(low, d.Position.Y - r)
		end
	end
	if low == math.huge then low = cfB.Position.Y - size.Y / 2 end
	local offset = pivot.Position.Y - low
	c:PivotTo(cf * CFrame.new(0, offset, 0))
	c.Name = "DisplayCar_" .. src.Name
	c.Parent = parent
	return c
end
function HK.lounger(parent, cf, color)
	local m = HK.model(parent, "Lounger")
	P(m, "Frame", V(2.4, 0.6, 6), cf * CFrame.new(0, 0.9, 0), HK.C.White, M.SmoothPlastic)
	P(m, "Pad", V(2.2, 0.3, 4.4), cf * CFrame.new(0, 1.35, -0.6), color, M.Fabric)
	P(m, "Back", V(2.2, 0.3, 2.2), cf * CFrame.new(0, 2.0, 2.0) * CFrame.Angles(math.rad(35), 0, 0), color, M.Fabric)
	seat(m, cf * CFrame.new(0, 1.6, 0.6), "Lie down")
	return m
end

return HK
