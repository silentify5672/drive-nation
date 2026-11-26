-- CabinEra (round 47, creator 2026-11-17: "their interior have to be respective of their age"):
-- turns our standard (modern) cabin into one that fits the car's age. Run after the cabin is built and trimmed.
--   "antique" (before 1946): wooden dash, no screen / vents / console, thin wheel with wooden spokes, bench-look
--                            leather seats with no headrests, tall floor gear lever, plank floor, one dial
--   "classic" (1946-1989):  no screen; a radio with chrome knobs and a tuning strip in the dash; wind-up windows;
--                            no airbag; analogue dials; no headrests before 1975
--   "y2k"     (1990-2009):  a small radio / CD unit instead of the touch screen; analogue dials; no mood lighting
local E = {}
local V = Vector3.new
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local M = Enum.Material

local function hide(p) p.Transparency = 1; p.CanQuery = false; for _, c in p:GetChildren() do if c:IsA("SurfaceGui") or c:IsA("Decal") then c.Enabled = false end end end
local function weldTo(ch, p)
	local w = Instance.new("WeldConstraint"); w.Part0 = ch; w.Part1 = p; w.Parent = p
end
local function part(inner, ch, name, size, cf, colour, mat, shape)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = colour; p.Material = mat or M.SmoothPlastic
	if shape then p.Shape = shape end
	p.Anchored = ch.Anchored; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.Massless = true; p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = inner
	weldTo(ch, p)
	return p
end
local function moveTo(p, cf)
	local ws = {}
	for _, w in p:GetChildren() do if w:IsA("WeldConstraint") and w.Enabled then w.Enabled = false; table.insert(ws, w) end end
	p.CFrame = cf
	for _, w in ws do w.Enabled = true end
end

local SEAT = { Cushion = true, CushionBolster = true, CushionInsert = true, Backrest = true, BackBolster = true, BackInsert = true, BackStitch = true, SeatShell = true, SeatBase = true, ArmRest = true }
local MODERN = { CupHolder = true, WheelButtons = true, WindowSwitches = false }

-- analogue dials (and only a speedometer in antiques)
local function dials(inner, era)
	local gz = inner:FindFirstChild("ClusterFace") and inner.ClusterFace:FindFirstChild("Gauges")
	local fr = gz and gz:FindFirstChildOfClass("Frame")
	if not fr then return end
	local sp, rv = fr:FindFirstChild("Speed"), fr:FindFirstChild("Rev")
	if sp then sp.Visible = true end
	if rv then rv.Visible = era ~= "antique" end
	local bar = fr:FindFirstChild("AccentBar"); if bar then bar.Visible = false end
	if era == "antique" then fr.BackgroundColor3 = rgb(40, 26, 16) end
end

-- the radio in the middle of the dash (classic: chrome knobs and a cream tuning strip; y2k: a CD unit with an amber display)
local function radio(inner, ch, era)
	local dash = inner:FindFirstChild("Dashboard")
	if not dash then return end
	local base = ch.CFrame
	local d = base:PointToObjectSpace(dash.Position)
	local faceZ = d.Z + dash.Size.Z / 2 + 0.03 -- the dash's cabin-side face
	-- the climate knobs move down a little to make room
	for _, k in inner:GetChildren() do
		if k:IsA("BasePart") and k.Name == "ClimateKnob" and k.Transparency < 1 then
			local l = base:PointToObjectSpace(k.Position)
			moveTo(k, base * CFrame.new(l.X, l.Y - 0.3, l.Z) * (base:ToObjectSpace(k.CFrame) - base:ToObjectSpace(k.CFrame).Position))
		end
	end
	local y = d.Y + 0.18
	local at = base * CFrame.new(0, y, faceZ)
	if era == "classic" then
		part(inner, ch, "RadioFascia", V(0.95, 0.26, 0.05), at, rgb(28, 26, 24))
		part(inner, ch, "RadioDial", V(0.5, 0.08, 0.02), at * CFrame.new(0, 0.03, 0.03), rgb(232, 220, 190))
		part(inner, ch, "RadioNeedle", V(0.015, 0.08, 0.025), at * CFrame.new(0.06, 0.03, 0.035), rgb(200, 40, 30))
		for _, x in { -0.38, 0.38 } do
			part(inner, ch, "RadioKnob", V(0.06, 0.12, 0.12), at * CFrame.new(x, 0, 0.045) * CFrame.Angles(0, math.rad(90), 0), rgb(200, 204, 210), M.Metal, Enum.PartType.Cylinder)
		end
		for i = 0, 4 do
			part(inner, ch, "RadioButton", V(0.07, 0.05, 0.04), at * CFrame.new(-0.16 + i * 0.08, -0.08, 0.03), rgb(190, 194, 200), M.Metal)
		end
	else
		part(inner, ch, "RadioFascia", V(0.85, 0.26, 0.05), at, rgb(22, 22, 24))
		part(inner, ch, "RadioDisplay", V(0.34, 0.06, 0.02), at * CFrame.new(0, 0.04, 0.03), rgb(190, 120, 45))
		part(inner, ch, "RadioSlot", V(0.5, 0.015, 0.02), at * CFrame.new(0, -0.05, 0.03), rgb(8, 8, 8))
		for _, x in { -0.33, 0.33 } do
			part(inner, ch, "RadioKnob", V(0.05, 0.1, 0.1), at * CFrame.new(x, 0, 0.04) * CFrame.Angles(0, math.rad(90), 0), rgb(40, 40, 44), M.SmoothPlastic, Enum.PartType.Cylinder)
		end
	end
end

function E.apply(car, era, year)
	local inner, ch = car:FindFirstChild("Interior"), car:FindFirstChild("Chassis")
	if not (inner and ch) or not era or era == "modern" then return "modern" end
	if car:GetAttribute("CabinEra") == era then return "already " .. era end
	local notes = {}
	-- no touch screen, no mood lighting, no cup holders or steering-wheel buttons
	for _, p in inner:GetDescendants() do
		if p:IsA("BasePart") then
			if p.Name == "Screen" or p.Name == "ScreenFrame" or MODERN[p.Name] then hide(p)
			elseif p.Material == M.Neon and p.Parent == inner then hide(p) end
		end
	end
	if era == "classic" or era == "antique" then
		for _, p in inner:GetDescendants() do
			if p:IsA("BasePart") and (p.Name == "WindowSwitches" or p.Name == "Airbag") then hide(p) end
		end
	end
	if (year and year < 1975) or era == "antique" then
		for _, p in car:GetDescendants() do
			if p:IsA("BasePart") and (p.Name == "Headrest" or p.Name == "HeadrestPost") then hide(p) end
		end
	end
	dials(inner, era)
	if era ~= "antique" then
		radio(inner, ch, era)
	else
		local WOOD, BRASS, LEATHER = rgb(98, 62, 36), rgb(176, 140, 70), rgb(66, 42, 28)
		-- open old bodies have no dash of ours left, and the cabin trim can take the steering wheel with it: it comes back
		for _, p in inner:GetDescendants() do
			if p:IsA("BasePart") and (p.Name == "WheelRim" or p.Name == "WheelSpoke" or p.Name == "SteeringHub" or p.Name == "Column") and p.Transparency >= 1 then
				p.Transparency = 0
			end
		end
		local GONE = { AirVent = true, VentSlat = true, ClimateKnob = true, HazardButton = true, Console = true, ConsoleFront = true, ConsoleTop = true,
			ConsoleTrim = true, ArmRestBox = true, GearBoot = true, GearSurround = true, GearPlate = true, HandbrakeButton = true, HandbrakeGaiter = true,
			Speaker = true, DomeLight = true, Stalk = true, WheelBadge = true, SpokeTrim = true, DoorPocket = true, Buckle = true, BeltAnchor = true,
			SeatbeltDriver = true, SeatbeltPassenger = true, GloveHandle = true, Glovebox = true, FloorMat = true, GrabHandle = true, PullHandle = true,
			Tunnel = true, ReclineLever = true, SeatRail = true }
		for _, p in car:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				local n = p.Name
				if GONE[n] then hide(p)
				elseif n == "Dashboard" or n == "LowerDash" or n == "DashTop" or n == "DashLip" or n == "ClusterHood" then p.Material = M.Wood; p.Color = WOOD
				elseif n == "DashTrim" then p.Material = M.Metal; p.Color = BRASS
				elseif n == "WheelSpoke" then p.Material = M.Wood; p.Color = rgb(130, 86, 48)
				elseif n == "WheelRim" and p.Parent == inner then p.Material = M.Wood; p.Color = rgb(60, 36, 22)
				elseif n == "SteeringHub" then p.Material = M.Metal; p.Color = BRASS; p.Size = V(0.26, 0.26, p.Size.Z * 0.6)
				elseif n == "Floor" then p.Material = M.WoodPlanks; p.Color = rgb(110, 78, 48)
				elseif SEAT[n] then p.Material = M.Leather; p.Color = LEATHER
				elseif n == "DoorCard" or n == "DoorInsert" or n == "DoorTop" then p.Material = M.Leather; p.Color = LEATHER
				elseif n == "GearKnob" then p.Shape = Enum.PartType.Ball; p.Color = rgb(20, 18, 16); p.Material = M.SmoothPlastic
				elseif n == "GearKnobTop" then hide(p)
				elseif n == "GearLever" then p.Color = rgb(30, 30, 32) end
			end
		end
		-- our dash panel was cut away by the cabin trim (the body has its own): its bits on top would float, so they go too
		local dash = inner:FindFirstChild("Dashboard")
		if not dash or dash.Transparency >= 1 then
			for _, p in inner:GetDescendants() do
				if p:IsA("BasePart") and (p.Name == "DashTop" or p.Name == "DashLip" or p.Name == "DashTrim" or p.Name == "ClusterFace" or p.Name == "ClusterHood"
					or p.Name == "ClusterBack" or p.Name == "LowerDash" or p.Name == "Glovebox" or p.Name == "GloveHandle") then hide(p) end
			end
			table.insert(notes, "body's own dash")
		end
		for _, p in car:GetDescendants() do if p:IsA("BasePart") and (p.Name == "ArmRest" or p.Name == "DoorTop") then hide(p) end end
		-- the body has its own rear-view mirror: ours goes
		local glass = inner:FindFirstChild("MirrorRear")
		if glass then
			local own = false
			for _, b in car.Body:GetDescendants() do
				if b:IsA("BasePart") and b.Transparency < 0.9 and ((b.Position - glass.Position).Magnitude < 1.2 and b.Size.Magnitude < 3.5 or (b.Position - glass.Position).Magnitude < 0.6 and b.Size.Magnitude < 4.6) then own = true break end
			end
			if own then
				for _, p in inner:GetChildren() do
					if p:IsA("BasePart") and (p.Name == "MirrorRear" or p.Name == "RearViewMirror" or p.Name == "MirrorStem" or p.Name == "MirrorMount") then hide(p) end
				end
				table.insert(notes, "body's own mirror")
			end
		end
		table.insert(notes, "antique dash")
	end
	car:SetAttribute("CabinEra", era)
	return era .. (#notes > 0 and (" (" .. table.concat(notes, ", ") .. ")") or "")
end

-- the body has its own rear-view mirror next to ours: ours goes (any car, any age)
function E.ownMirror(car)
	local inner = car:FindFirstChild("Interior")
	local glass = inner and inner:FindFirstChild("MirrorRear")
	if not glass or glass.Transparency >= 1 or not car:FindFirstChild("Body") then return false end
	for _, b in car.Body:GetDescendants() do
		if b:IsA("BasePart") and b.Transparency < 0.9 then
			local d = (b.Position - glass.Position).Magnitude
			if (d < 1.2 and math.max(b.Size.X, b.Size.Y, b.Size.Z) < 1.5) or (d < 0.6 and b.Size.Magnitude < 4.6) then
				for _, p in inner:GetChildren() do
					if p:IsA("BasePart") and (p.Name == "MirrorRear" or p.Name == "RearViewMirror" or p.Name == "MirrorStem" or p.Name == "MirrorMount") then hide(p) end
				end
				return true
			end
		end
	end
	return false
end

-- the year each player car's model comes from (cars from 2010 on keep the modern cabin)
E.ERA = {
	Tinley14 = { "antique", 1914 }, Balthazar = { "antique", 1936 }, Valtier57 = { "antique", 1936 },
	VarroSS = { "classic", 1967 }, Mimo72 = { "classic", 1972 }, Brackett = { "classic", 1987 }, Grandvale = { "classic", 1989 },
	HachiCoupe = { "classic", 1985 }, HaruPickup = { "classic", 1989 }, CargomaxClassic = { "classic", 1985 }, VosslerClassic = { "classic", 1990 },
	FennickGT = { "y2k", 1993 }, RaidenR4 = { "y2k", 1999 }, VosslerV5 = { "y2k", 2006 }, SakumaSTR = { "y2k", 2008 }, Miko3 = { "y2k", 2006 },
	PellCompact = { "y2k", 2008 }, SakumaRally = { "y2k", 1996 }, Cargomax = { "y2k", 2005 }, Trekker70 = { "y2k", 2007 }, Sora = { "y2k", 1995 },
	Nomad = { "y2k", 2005 }, HanuHatch = { "y2k", 2009 },
	-- (20 Nov) the friends' cars
	Nordberg200 = { "classic", 1980 }, LancasterContinental = { "classic", 1978 }, Vossler5Classic = { "y2k", 1999 }, NordbergRoyale = { "y2k", 1995 },
}
function E.forCar(car)
	E.ownMirror(car)
	local id = car:GetAttribute("ModelId") or car.Name
	local e = E.ERA[id]
	if not e then return "modern" end
	return E.apply(car, e[1], e[2])
end

return E
