-- RetailParkBuilder: the new bit of town west of Main Road, between the houses and the highway slip road.
-- Developer tool used by Claude. Run: require(game.ServerStorage.DevTools.RetailParkBuilder:Clone()).build()
-- Safe to run again (it removes what it built before).
--   * Retail Park Road: a two-lane access road off Main Road (z -553..-537), pavement + kerb opened up
--   * Multi-storey car park (x -170..-90, z -632..-553): ground + 2 decks, straight ramps (scissor layout),
--     painted bays, columns, parapets, lights, level signs
--   * Big Bite drive-through (x -82..-22): one-way lane round the building, menu board, serving window,
--     picnic tables, pylon sign. TownLife adds the prompts (Interact = "DriveThru").
local CollectionService = game:GetService("CollectionService")
local B = {}
local V = Vector3.new
local rgb = Color3.fromRGB
local ASPHALT = rgb(70, 72, 80)
local CONC = rgb(178, 176, 170)
local TOP = 0.2 -- road surface height

local function part(parent, name, size, cf, colour, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
	p.Color = colour
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
-- flat slab whose top is at y, covering x0..x1, z0..z1
local function slab(parent, name, x0, x1, z0, z1, y, colour, mat, thick)
	thick = thick or 1
	return part(parent, name, V(x1 - x0, thick, z1 - z0), V((x0 + x1) / 2, y - thick / 2, (z0 + z1) / 2), colour, mat)
end
local function line(parent, x0, x1, z0, z1, y, colour)
	local l = slab(parent, "Line", x0, x1, z0, z1, y + 0.03, colour or rgb(240, 240, 240), Enum.Material.SmoothPlastic, 0.05)
	l.CanCollide = false
	return l
end
local function label(p, face, text, colour, bg)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0.3
	sg.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = bg and 0 or 1
	t.BackgroundColor3 = bg or rgb(0, 0, 0)
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = colour
	t.Text = text
	t.Parent = sg
	return sg
end

---------------------------------------------------------------- access road
local function buildRoad(root)
	local m = Instance.new("Model"); m.Name = "RetailParkRoad"; m.Parent = root
	local z0, z1 = -553, -537
	slab(m, "Surface", -172, -14, z0, z1, TOP, ASPHALT, Enum.Material.Asphalt)
	line(m, -172, -18, -545.15, -544.85, TOP, rgb(240, 240, 240)) -- centre line (dashed below)
	m.Line:Destroy()
	for x = -165, -25, 10 do line(m, x - 2.5, x + 2.5, -545.2, -544.8, TOP) end
	line(m, -20.5, -20, z0 + 0.5, -545.2, TOP) -- give-way line (entering Main Road)
	for x = -20.6, -20, 0.6 do end
	-- pavement along the house side (south), joining Main Road's pavement
	slab(m, "Pavement", -172, -22, z1, z1 + 5, 0.7, CONC, Enum.Material.Concrete)
	slab(m, "Kerb", -172, -22, z1, z1 + 0.6, 0.72, rgb(160, 158, 152), Enum.Material.Concrete)
	-- open Main Road's west pavement + kerb where the new road joins
	local main = workspace.Roads.Streets:FindFirstChild("MainRoad_North")
	if main then
		for _, n in { "Pavement_R_1", "Kerb_R_1" } do
			local p = main:FindFirstChild(n)
			if p and p.Size.Z > 100 then
				local a, b = -638, -500 -- the piece runs z -638..-500
				local cut0, cut1 = z0, z1
				local south = p:Clone(); south.Name = n; south.Size = V(p.Size.X, p.Size.Y, b - cut1); south.Position = V(p.Position.X, p.Position.Y, (cut1 + b) / 2); south.Parent = main
				p.Size = V(p.Size.X, p.Size.Y, cut0 - a); p.Position = V(p.Position.X, p.Position.Y, (a + cut0) / 2)
			end
		end
	end
	-- sign at the junction
	local post = part(m, "SignPost", V(0.4, 7, 0.4), V(-24, 3.7, -556), rgb(60, 60, 66), Enum.Material.Metal)
	local board = part(m, "SignBoard", V(0.3, 2.6, 7), V(-24, 7.6, -556), rgb(25, 70, 160))
	label(board, Enum.NormalId.Right, "P  Car Park\n🍔 Big Bite", rgb(255, 255, 255))
	return m
end

---------------------------------------------------------------- multi-storey car park
local CP = { x0 = -168, x1 = -88, z0 = -632, z1 = -553, w = 12 } -- (the furniture warehouse ends at x -169.5) -- ramp strips 12 wide at each side
local function buildCarPark(root)
	local m = Instance.new("Model"); m.Name = "MultiStoreyCarPark"; m.Parent = root
	local xW0, xW1 = CP.x0, CP.x0 + CP.w -- west strip (ramp 2)
	local xE0, xE1 = CP.x1 - CP.w, CP.x1 -- east strip (ramp 1)
	local xm0, xm1 = xW1, xE0          -- middle
	local z0, z1 = CP.z0, CP.z1
	local L = { TOP, TOP + 10, TOP + 20 }
	local deckC = rgb(150, 150, 152)
	-- ground floor
	slab(m, "Surface", xW0, xE0, z0, z1, L[1], ASPHALT, Enum.Material.Asphalt)
	-- level 1: middle + the two north landings
	local d1 = Instance.new("Model"); d1.Name = "Level1"; d1.Parent = m
	slab(d1, "Deck", xm0, xm1, z0, z1, L[2], deckC, Enum.Material.Concrete)
	slab(d1, "Deck", xW0, xm0, z0, -620, L[2], deckC, Enum.Material.Concrete)
	slab(d1, "Deck", xm1, xE1, z0, -620, L[2], deckC, Enum.Material.Concrete)
	-- level 2 (roof): middle + east strip + the south-west landing
	local d2 = Instance.new("Model"); d2.Name = "Level2"; d2.Parent = m
	slab(d2, "Deck", xm0, xE1, z0, z1, L[3], deckC, Enum.Material.Concrete)
	slab(d2, "Deck", xW0, xm0, -560, z1, L[3], deckC, Enum.Material.Concrete)
	-- ramps (12 wide): 1 = east, ground (z -560) up north to level 1 (z -620); 2 = west, level 1 (z -620) up south to level 2 (z -560)
	local function ramp(name, x, za, ya, zb, yb)
		local a, b = V(x, ya, za), V(x, yb, zb)
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -0.5, 0)
		local r = part(m, name, V(CP.w, 1, len + 0.6), cf, ASPHALT, Enum.Material.Asphalt)
		r:SetAttribute("RampAssist", true) -- StarterPlayerScripts.RampAssist helps cars up (the slope is steep for small engines)
		-- railings on both sides
		for _, s in { -1, 1 } do
			part(m, name .. "Rail", V(0.6, 1.2, len), cf * CFrame.new(s * (CP.w / 2 - 0.3), 1.1, 0), CONC, Enum.Material.Concrete)
		end
		-- yellow chevrons
		for k = -2, 2 do
			local c = part(m, "Arrow", V(2, 0.05, 0.4), cf * CFrame.new(0, 0.53, k * 10) * CFrame.Angles(0, math.rad(zb < za and 0 or 180), 0), rgb(250, 210, 40))
			c.CanCollide = false
		end
		return r
	end
	ramp("Ramp1", (xE0 + xE1) / 2, -560, L[1], -620, L[2])
	ramp("Ramp2", (xW0 + xW1) / 2, -620, L[2], -560, L[3])
	-- columns (between the strips and the middle, and on the outer corners)
	for _, x in { xm0, xm1 } do
		for _, z in { -608, -593, -578, -565 } do
			part(m, "Column", V(1.2, 20, 1.2), V(x, L[1] + 9.5, z), CONC, Enum.Material.Concrete)
		end
	end
	for _, x in { xW0 + 0.6, xE1 - 0.6 } do
		for _, z in { z0 + 0.6, z1 - 0.6 } do
			part(m, "Column", V(1.2, 20, 1.2), V(x, L[1] + 9.5, z), CONC, Enum.Material.Concrete)
		end
	end
	-- parapets (1.2 high walls along open deck edges)
	local function wall(x0, x1, za, zb, y)
		part(m, "Parapet", V(math.max(0.6, x1 - x0), 1.2, math.max(0.6, zb - za)), V((x0 + x1) / 2, y + 0.6, (za + zb) / 2), CONC, Enum.Material.Concrete)
	end
	-- level 1
	wall(xW0, xE1, z0, z0 + 0.6, L[2])         -- north
	wall(xm0, xm1, z1 - 0.6, z1, L[2])         -- south (middle only)
	wall(xW0, xW0 + 0.6, z0, -620, L[2])       -- west of the NW landing
	wall(xE1 - 0.6, xE1, z0, -620, L[2])       -- east of the NE landing
	wall(xm0 - 0.3, xm0 + 0.3, -620, z1, L[2]) -- beside ramp 2 hole
	wall(xm1 - 0.3, xm1 + 0.3, -620, z1, L[2]) -- beside ramp 1 hole
	-- level 2
	wall(xm0, xE1, z0, z0 + 0.6, L[3])
	wall(xW0, xE1, z1 - 0.6, z1, L[3])
	wall(xE1 - 0.6, xE1, z0, z1, L[3])
	wall(xW0, xW0 + 0.6, -560, z1, L[3])
	wall(xm0 - 0.3, xm0 + 0.3, z0, -560, L[3])
	-- facade bands (spandrels) round the outside of each deck, so it looks like a building from the street
	local blue = rgb(40, 80, 150)
	for _, y in { L[2], L[3] } do
		local function band(x0, x1, za, zb)
			part(m, "Spandrel", V(math.max(0.4, x1 - x0), 2.2, math.max(0.4, zb - za)), V((x0 + x1) / 2, y + 1.6, (za + zb) / 2), y == L[3] and blue or CONC, Enum.Material.SmoothPlastic)
		end
		band(xW0 - 0.4, xE1 + 0.4, z0 - 0.4, z0)           -- north side
		band(xE1, xE1 + 0.4, z0, z1)                       -- east side (by the drive-through)
		band(xW0 - 0.4, xW0, z0, z1)                       -- west side (by the warehouse)
	end
	-- bays: rows of 5 across the middle (10.4 wide, 15 deep), lines only
	local bw = (xm1 - xm0) / 5
	local function bays(y, za, zb)
		for k = 0, 5 do
			local x = xm0 + k * bw
			line(m, x - 0.15, x + 0.15, za, zb, y)
		end
		line(m, xm0, xm1, (zb > za) and za or zb, ((zb > za) and za or zb) + 0.3, y)
	end
	bays(L[1], z0 + 1, z0 + 15)
	bays(L[1], -602, -587); bays(L[1], -587, -572)
	bays(L[2], -604, -589); bays(L[2], z1 - 15, z1 - 1)
	bays(L[3], z0 + 1, z0 + 15); bays(L[3], -602, -587)
	-- level numbers painted on the floor at each ramp top + signs on the columns
	local function floorText(text, pos, y, rot)
		local p = part(m, "FloorText", V(8, 0.05, 4), CFrame.new(pos.X, y + 0.04, pos.Z) * CFrame.Angles(0, math.rad(rot or 0), 0), ASPHALT)
		p.Transparency = 1; p.CanCollide = false
		local sg = label(p, Enum.NormalId.Top, text, rgb(250, 210, 40))
		return p
	end
	floorText("GROUND", V((xm0 + xm1) / 2, 0, -560), L[1])
	floorText("LEVEL 1", V((xE0 + xE1) / 2, 0, -626), L[2], 90)
	floorText("LEVEL 2", V((xm0 + xm1) / 2, 0, -560), L[3])
	-- lights under the decks (ground and level 1)
	for _, y in { L[2] - 1.2, L[3] - 1.2 } do
		for _, x in { -145, -130, -115 } do
			for _, z in { -615, -590, -565 } do
				local f = part(m, "LightPanel", V(3, 0.2, 0.8), V(x, y + 0.1, z), rgb(250, 250, 240), Enum.Material.Neon)
				f.CanCollide = false
				local pl = Instance.new("SurfaceLight"); pl.Face = Enum.NormalId.Bottom; pl.Range = 16; pl.Brightness = 1.2; pl.Angle = 120; pl.Parent = f
			end
		end
	end
	-- big "P" sign on the corner by the road + name band
	local band = part(m, "NameBand", V(40, 2.4, 0.4), V(-130, L[3] + 2.4, z1 + 0.2), rgb(25, 70, 160))
	label(band, Enum.NormalId.Back, "MULTI-STOREY CAR PARK", rgb(255, 255, 255))
	local pSign = part(m, "PSign", V(4, 4, 0.5), V(-92, L[3] + 3.5, z1 + 0.3), rgb(25, 70, 160))
	label(pSign, Enum.NormalId.Back, "P", rgb(255, 255, 255))
	part(m, "PSignPost", V(0.4, 3, 0.4), V(-92, L[3] + 1.5, z1 + 0.3), rgb(60, 60, 66), Enum.Material.Metal)
	local free = part(m, "FreeSign", V(6, 2, 0.3), V((xE0 + xE1) / 2, 3.5, -556), rgb(255, 255, 255))
	label(free, Enum.NormalId.Back, "FREE PARKING\nRamp ↑", rgb(25, 70, 160))
	part(m, "FreePost", V(0.3, 3, 0.3), V((xE0 + xE1) / 2, 1.5, -556), rgb(60, 60, 66), Enum.Material.Metal).CanCollide = false
	free.CanCollide = false
	return m
end

---------------------------------------------------------------- drive-through
local function buildDriveThru(root)
	local m = Instance.new("Model"); m.Name = "BigBiteDriveThru"; m.Parent = root
	local red, yellow, cream = rgb(200, 40, 35), rgb(250, 195, 40), rgb(245, 235, 215)
	-- lanes: in (x -70..-62, going north), across the top (z -626..-618, going east), out (x -30..-22, going south)
	slab(m, "Lane", -70, -62, -626, -553, TOP, ASPHALT, Enum.Material.Asphalt)
	slab(m, "Lane", -70, -22, -626, -618, TOP, ASPHALT, Enum.Material.Asphalt)
	slab(m, "Lane", -30, -22, -626, -553, TOP, ASPHALT, Enum.Material.Asphalt)
	-- paved patio in the middle + grass round the edge
	slab(m, "Patio", -62, -30, -618, -553, 0.45, rgb(200, 190, 175), Enum.Material.Slate)
	slab(m, "Grass", -82, -70, -632, -553, 0.3, rgb(90, 140, 70), Enum.Material.Grass)
	slab(m, "Grass", -70, -14, -632, -626, 0.3, rgb(90, 140, 70), Enum.Material.Grass)
	-- arrows + "DRIVE THRU" painted on the lanes
	for _, z in { -565, -600 } do
		local a = part(m, "Arrow", V(1.2, 0.05, 4), V(-66, TOP + 0.03, z), rgb(240, 240, 240)); a.CanCollide = false
	end
	for _, z in { -600, -565 } do
		local a = part(m, "Arrow", V(1.2, 0.05, 4), V(-26, TOP + 0.03, z), rgb(240, 240, 240)); a.CanCollide = false
	end
	local dt = part(m, "LaneText", V(7, 0.05, 3), CFrame.new(-66, TOP + 0.04, -558) * CFrame.Angles(0, math.rad(180), 0), ASPHALT)
	dt.Transparency = 1; dt.CanCollide = false
	label(dt, Enum.NormalId.Top, "DRIVE THRU", rgb(250, 210, 40))
	local ex = part(m, "LaneText", V(7, 0.05, 3), V(-26, TOP + 0.04, -560), ASPHALT)
	ex.Transparency = 1; ex.CanCollide = false
	label(ex, Enum.NormalId.Top, "EXIT", rgb(250, 210, 40))
	-- building (x -60..-38, z -608..-584), walls with windows, red roof band
	local bx0, bx1, bz0, bz1 = -60, -38, -608, -584
	local h = 11
	local cx, cz = (bx0 + bx1) / 2, (bz0 + bz1) / 2
	part(m, "Floor", V(bx1 - bx0, 0.4, bz1 - bz0), V(cx, 0.65, cz), rgb(120, 60, 50), Enum.Material.Slate)
	-- west wall with the serving window (opening z -600..-596, y 3.3..6.3)
	local wx = bx0 + 0.5
	part(m, "Wall", V(1, h, bz1 - (-596)), V(wx, h / 2 + 0.45, (-596 + bz1) / 2), cream, Enum.Material.SmoothPlastic)
	part(m, "Wall", V(1, h, (-600) - bz0), V(wx, h / 2 + 0.45, (bz0 - 600) / 2), cream, Enum.Material.SmoothPlastic)
	part(m, "Wall", V(1, 3, 4), V(wx, 1.95, -598), cream)
	part(m, "Wall", V(1, h - 6.3 + 0.45, 4), V(wx, (6.75 + h + 0.45) / 2, -598), cream)
	local glass = part(m, "WindowGlass", V(0.2, 3, 4), V(wx - 0.1, 4.8, -598), rgb(180, 210, 230), Enum.Material.Glass)
	glass.Transparency = 1; glass.CanCollide = false
	local sill = part(m, "Sill", V(1.6, 0.25, 4.4), V(wx - 0.3, 3.35, -598), rgb(200, 200, 205), Enum.Material.Metal)
	local hatchSign = part(m, "WindowSign", V(0.2, 0.9, 4.4), V(wx - 0.6, 6.9, -598), red)
	label(hatchSign, Enum.NormalId.Left, "PAY & COLLECT", rgb(255, 255, 255))
	-- other walls
	part(m, "Wall", V(1, h, bz1 - bz0), V(bx1 - 0.5, h / 2 + 0.45, cz), cream)
	part(m, "Wall", V(bx1 - bx0, h, 1), V(cx, h / 2 + 0.45, bz0 + 0.5), cream)
	-- south front with a big window + door
	part(m, "Wall", V(6, h, 1), V(bx0 + 3, h / 2 + 0.45, bz1 - 0.5), cream)
	part(m, "Wall", V(6, h, 1), V(bx1 - 3, h / 2 + 0.45, bz1 - 0.5), cream)
	part(m, "Wall", V(10, h - 8, 1), V(cx, 8.45 + (h - 8) / 2, bz1 - 0.5), cream)
	local fg = part(m, "FrontGlass", V(10, 8, 0.3), V(cx, 4.45, bz1 - 0.5), rgb(150, 190, 215), Enum.Material.Glass)
	fg.Transparency = 0.5
	part(m, "Roof", V(bx1 - bx0 + 1, 0.8, bz1 - bz0 + 1), V(cx, h + 0.85, cz), rgb(60, 60, 66))
	part(m, "RoofBand", V(bx1 - bx0 + 1.4, 1.8, bz1 - bz0 + 1.4), V(cx, h - 0.2, cz), red)
	local fascia = part(m, "Fascia", V(16, 2.4, 0.4), V(cx, h - 0.2, bz1 + 0.75), red)
	label(fascia, Enum.NormalId.Back, "BIG BITE", yellow)
	local side = part(m, "FasciaSide", V(0.4, 2.4, 14), V(bx0 - 0.75, h - 0.2, cz), red)
	label(side, Enum.NormalId.Left, "BIG BITE · DRIVE THRU", yellow)
	-- inside: counter, kitchen glow, fryer
	part(m, "Counter", V(3, 3.4, 10), V(bx0 + 3, 2.15, -598), rgb(80, 80, 86), Enum.Material.Metal)
	local grill = part(m, "Grill", V(4, 3, 6), V(bx1 - 4, 2, -600), rgb(160, 160, 166), Enum.Material.Metal)
	local warm = Instance.new("PointLight"); warm.Range = 14; warm.Brightness = 1; warm.Color = rgb(255, 210, 150); warm.Parent = grill
	-- the spot where the staff member stands (TownLife spawns them) and where cars stop
	local staff = part(m, "StaffSpot", V(1, 1, 1), CFrame.lookAt(V(bx0 + 1.6, 3.7, -598), V(bx0 - 5, 3.7, -598)), cream)
	staff.Transparency = 1; staff.CanCollide = false; staff.CanQuery = false
	local stop = part(m, "WindowBay", V(8, 1, 12), V(-66, 2.5, -598), cream)
	stop.Transparency = 1; stop.CanCollide = false; stop.CanQuery = false; stop.CanTouch = false
	stop:SetAttribute("Interact", "DriveThru")
	CollectionService:AddTag(stop, "Interact")
	-- menu board before the window, on the driver's side (right when heading north)
	local mb = part(m, "MenuBoard", V(0.4, 4.5, 6), V(-60.5, 4.4, -574), rgb(30, 30, 34))
	for _, z in { -576.5, -571.5 } do part(m, "MenuLeg", V(0.4, 2.2, 0.4), V(-60.5, 1.3, z), rgb(30, 30, 34), Enum.Material.Metal) end
	local sg = Instance.new("SurfaceGui"); sg.Face = Enum.NormalId.Left; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 50; sg.LightInfluence = 0; sg.Parent = mb
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundColor3 = rgb(30, 30, 34); t.TextColor3 = yellow
	t.Font = Enum.Font.GothamBold; t.TextScaled = true; t.TextXAlignment = Enum.TextXAlignment.Left
	t.Text = "  BIG BITE MENU\n  Burger meal ..... $6\n  Chicken wrap .... $5\n  Fries ........... $3\n  Milkshake ....... $3\n  Order at the window →"
	t.Parent = sg
	local spk = part(m, "Speaker", V(0.8, 1.2, 0.8), V(-61, 2.8, -579), rgb(60, 60, 66), Enum.Material.Metal)
	-- picnic tables on the patio (sit on the benches)
	local function picnic(pos)
		local pm = Instance.new("Model"); pm.Name = "PicnicTable"; pm.Parent = m
		part(pm, "Top", V(6, 0.3, 3), pos + V(0, 2.75, 0), rgb(150, 105, 60), Enum.Material.Wood)
		for _, s in { -1, 1 } do
			part(pm, "Bench", V(6, 0.3, 1.2), pos + V(0, 1.7, s * 2.4), rgb(150, 105, 60), Enum.Material.Wood)
			part(pm, "Leg", V(0.3, 2.3, 5.6), pos + V(s * 2.4, 1.5, 0), rgb(60, 60, 66), Enum.Material.Metal)
			for _, xo in { -1.5, 1.5 } do
				local seat = Instance.new("Seat")
				seat.Name = "PicnicSeat"; seat.Anchored = true; seat.Transparency = 1; seat.CanCollide = false
				seat.Size = V(2, 0.3, 1.2)
				seat.CFrame = CFrame.lookAt(pos + V(xo, 1.85, s * 2.4), pos + V(xo, 1.85, 0))
				seat.Parent = pm
			end
		end
		local u = part(pm, "Umbrella", V(0.3, 6, 6), CFrame.new(pos + V(0, 6.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), red)
		u.Shape = Enum.PartType.Cylinder
		part(pm, "Pole", V(0.25, 4, 0.25), pos + V(0, 4.3, 0), rgb(240, 240, 240), Enum.Material.Metal)
	end
	picnic(V(-52, 0.45, -568))
	picnic(V(-40, 0.45, -568))
	picnic(V(-46, 0.45, -578))
	-- pylon sign by the road
	part(m, "Pylon", V(1.2, 16, 1.2), V(-34, 8.2, -558), rgb(60, 60, 66), Enum.Material.Metal)
	local pyl = part(m, "PylonSign", V(8, 5, 1), V(-34, 18, -558), red)
	label(pyl, Enum.NormalId.Back, "BIG BITE\n🍔 DRIVE THRU", yellow)
	label(pyl, Enum.NormalId.Front, "BIG BITE\n🍔 DRIVE THRU", yellow)
	return m
end

function B.build()
	local old = workspace.Town:FindFirstChild("RetailPark")
	if old then old:Destroy() end
	local root = Instance.new("Folder"); root.Name = "RetailPark"; root.Parent = workspace.Town
	buildRoad(root)
	buildCarPark(root)
	buildDriveThru(root)
	-- the flat road bits go on the minimap (and into the GPS road grid)
	local mm = game.ReplicatedStorage:FindFirstChild("MiniMapRoads")
	if mm then
		local prev = mm:FindFirstChild("RetailPark") if prev then prev:Destroy() end
		local f = Instance.new("Folder"); f.Name = "RetailPark"; f.Parent = mm
		local sample = mm:FindFirstChild("ParcelDepot") and mm.ParcelDepot:FindFirstChildWhichIsA("BasePart")
		for _, p in root:GetDescendants() do
			if p:IsA("BasePart") and (p.Name == "Surface" or p.Name == "Lane") then
				local c = p:Clone()
				for _, k in c:GetChildren() do k:Destroy() end
				c.CanCollide = false; c.CanQuery = false; c.CanTouch = false
				if sample then c.Color = sample.Color; c.Material = sample.Material end
				c.Parent = f
			end
		end
	end
	return "ok"
end

return B
