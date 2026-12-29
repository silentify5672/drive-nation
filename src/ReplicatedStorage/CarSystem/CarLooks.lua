-- CarLooks (24 Nov 2026): tuning shop part 2 - rims, underglow, window tint, number plate.
-- Plan: claude/tuning-battlepass-plan.md (Part B). Shared by PlayerCarServer (sells + applies) and the garage screen.
-- Saved in the same CarTunes entry as the performance upgrades:
--   R = rim colour (0 = standard), U = underglow colour (0 = off), W = window tint (0-3), P = plate text ("" = standard)
-- apply() always remembers the car's own look first (Orig* attributes), so changing back to standard works.

local L = {}

L.RIMS = {
	{ name = "Silver", c = Color3.fromRGB(200, 204, 210), mat = Enum.Material.Metal },
	{ name = "Black", c = Color3.fromRGB(28, 28, 32), mat = Enum.Material.SmoothPlastic },
	{ name = "White", c = Color3.fromRGB(240, 240, 240), mat = Enum.Material.SmoothPlastic },
	{ name = "Red", c = Color3.fromRGB(200, 30, 35), mat = Enum.Material.SmoothPlastic },
	{ name = "Blue", c = Color3.fromRGB(35, 90, 210), mat = Enum.Material.SmoothPlastic },
	{ name = "Green", c = Color3.fromRGB(40, 170, 70), mat = Enum.Material.SmoothPlastic },
	{ name = "Orange", c = Color3.fromRGB(240, 120, 20), mat = Enum.Material.SmoothPlastic },
	{ name = "Pink", c = Color3.fromRGB(240, 110, 170), mat = Enum.Material.SmoothPlastic },
	{ name = "Gold", c = Color3.fromRGB(215, 170, 60), mat = Enum.Material.Metal, vip = true },
	{ name = "Bronze", c = Color3.fromRGB(150, 100, 60), mat = Enum.Material.Metal, vip = true },
	-- Season Pass colours (unlocked in the Season Pass, then free to fit). Always add new ones at the end.
	{ name = "Neon Lime", c = Color3.fromRGB(170, 255, 40), mat = Enum.Material.SmoothPlastic, pass = "S1Lime" },
	{ name = "Street Teal", c = Color3.fromRGB(20, 190, 180), mat = Enum.Material.SmoothPlastic, pass = "S1Teal" },
	{ name = "Sunset", c = Color3.fromRGB(255, 95, 60), mat = Enum.Material.Metal, pass = "S1Sunset" },
	{ name = "Sunset Gold", c = Color3.fromRGB(255, 170, 60), mat = Enum.Material.Metal, pass = "S1Sunset2" },
	{ name = "Pearl", c = Color3.fromRGB(235, 225, 245), mat = Enum.Material.Metal, pass = "S1Pearl" },
}
L.GLOWS = {
	{ name = "Blue", c = Color3.fromRGB(40, 120, 255) },
	{ name = "Purple", c = Color3.fromRGB(150, 60, 255) },
	{ name = "Pink", c = Color3.fromRGB(255, 60, 170) },
	{ name = "Red", c = Color3.fromRGB(255, 40, 40) },
	{ name = "Orange", c = Color3.fromRGB(255, 130, 20) },
	{ name = "Yellow", c = Color3.fromRGB(255, 220, 40) },
	{ name = "Green", c = Color3.fromRGB(40, 255, 90) },
	{ name = "White", c = Color3.fromRGB(235, 240, 255) },
	-- Season Pass colours
	{ name = "Street Teal", c = Color3.fromRGB(20, 230, 210), pass = "S1Teal" },
	{ name = "Sunset", c = Color3.fromRGB(255, 90, 50), pass = "S1Sunset" },
	{ name = "Neon Lime", c = Color3.fromRGB(170, 255, 40), pass = "S1Lime" },
}

-- has the player unlocked this Season Pass look? (player attribute PassUnlocks: ",rim:S1Teal,glow:S1Lime,")
function L.unlocked(player, kind, entry)
	if not entry or not entry.pass then return true end
	local u = player:GetAttribute("PassUnlocks") or ""
	local pre = kind == "R" and "rim:" or kind == "S" and "plate:" or "glow:"
	return u:find("," .. pre .. entry.pass .. ",", 1, true) ~= nil
end
-- window tint: how see-through the glass is (standard glass is about 0.6). Kept light enough to see out.
L.TINTS = {
	{ name = "Light", t = 0.5, c = Color3.fromRGB(70, 80, 90) },
	{ name = "Medium", t = 0.42, c = Color3.fromRGB(40, 45, 55) },
	{ name = "Dark", t = 0.35, c = Color3.fromRGB(20, 22, 28) },
}
-- number plate styles (S): all from the Season Pass, free to fit once unlocked; they show on your own plate text
L.PLATES = {
	{ name = "Season 1", bg = Color3.fromRGB(20, 170, 160), fg = Color3.fromRGB(255, 255, 255), pass = "S1Plate" },
	{ name = "Gold", bg = Color3.fromRGB(225, 180, 60), fg = Color3.fromRGB(40, 30, 10), pass = "Gold" },
	{ name = "Neon", bg = Color3.fromRGB(15, 15, 20), fg = Color3.fromRGB(170, 255, 40), pass = "Neon" },
	{ name = "Sunset", bg = Color3.fromRGB(255, 120, 60), fg = Color3.fromRGB(45, 15, 40), pass = "Sunset" },
}
-- (25 Nov) underglow effects (G) and spoilers (X)
L.GLOW_FX = { { name = "Steady" }, { name = "Pulse" }, { name = "Colour cycle" } } -- key F (G is Tyres in Tuning!): 0 or 1 = Steady
L.WINGS = {
	{ name = "Lip", price = 3000 },
	{ name = "Ducktail", price = 4500 },
	{ name = "Wing", price = 7000 },
	{ name = "GT wing", price = 12000 },
}
-- (4 Dec, creator: "add in more modifications to the garage") paint finish (N), ride height (H), headlight colour (L),
-- tyre smoke colour (M), exhaust pops (K), horn (Q). 0 = standard for all of them.
L.FINISHES = {
	{ name = "Gloss", mat = Enum.Material.SmoothPlastic, refl = 0.18, c = Color3.fromRGB(120, 130, 150) },
	{ name = "Matte", mat = Enum.Material.SmoothPlastic, refl = 0, c = Color3.fromRGB(70, 72, 78) },
	{ name = "Metallic", mat = Enum.Material.Metal, refl = 0.12, c = Color3.fromRGB(150, 155, 165) },
	{ name = "Pearl", mat = Enum.Material.SmoothPlastic, refl = 0.38, c = Color3.fromRGB(225, 220, 240) },
	-- (4 Dec) no longer VIP only (the creator dropped the premium versions); dearer instead
	{ name = "Chrome", mat = Enum.Material.Foil, refl = 0.55, c = Color3.fromRGB(210, 215, 225), price = 6000 },
}
-- ride height: how far the body sits lower (-) or higher (+). Done with the springs, so the whole car (and you
-- in it) moves together; the suspension keeps its full travel.
L.HEIGHTS = {
	{ name = "Lowered", dh = -0.25 },
	{ name = "Slammed", dh = -0.45 },
	{ name = "Lifted", dh = 0.35 },
}
L.HEADLIGHTS = {
	{ name = "Warm", c = Color3.fromRGB(255, 205, 140) },
	{ name = "Ice blue", c = Color3.fromRGB(165, 205, 255) },
	{ name = "Yellow", c = Color3.fromRGB(255, 215, 70) },
	{ name = "Purple", c = Color3.fromRGB(190, 140, 255), vip = true },
}
L.SMOKES = {
	{ name = "Black", c = Color3.fromRGB(45, 45, 50) },
	{ name = "Red", c = Color3.fromRGB(255, 70, 70) },
	{ name = "Blue", c = Color3.fromRGB(70, 140, 255) },
	{ name = "Green", c = Color3.fromRGB(80, 230, 110) },
	{ name = "Yellow", c = Color3.fromRGB(255, 220, 70) },
	{ name = "Pink", c = Color3.fromRGB(255, 120, 200) },
	{ name = "Purple", c = Color3.fromRGB(160, 90, 255) },
	{ name = "Orange", c = Color3.fromRGB(255, 140, 40) },
}
L.EXHAUSTS = {
	{ name = "Pops", price = 3000 },
	{ name = "Flames", price = 6000 },
}
-- (5 Dec, creator: "a lot more exhaust options with different noises") exhaust sound (A). Changes how this car's
-- own engine sounds (EngineSounds reads the ExhaustSound attribute; the sound settings are in
-- EngineProfiles.EXHAUST, same order). Works together with Pops / Flames (K). Always add new ones at the end.
L.EXHAUST_SOUNDS = {
	{ name = "Touring", price = 1500, about = "Quieter and softer" },
	{ name = "Sport", price = 2500, about = "A bit louder and sharper" },
	{ name = "Valved", price = 4000, about = "Quiet at low revs, loud at high revs" },
	{ name = "Muffler delete", price = 3000, about = "Loud and deep, some crackles" },
	{ name = "Straight pipe", price = 4500, about = "Very loud and raw" },
	{ name = "Titanium race", price = 6000, about = "High, sharp race sound" },
	{ name = "Burble tune", price = 5000, about = "Lots of pops when you lift off" },
	{ name = "Rally anti-lag", price = 7000, about = "Bangs and turbo hiss off the gas" },
	{ name = "Turbo kit", price = 8000, about = "Turbo whistle and blow-off" },
}
L.HORNS = {
	{ name = "Deep", speed = 0.75 },
	{ name = "High", speed = 1.35 },
	{ name = "Truck", speed = 0.55 },
	{ name = "Toy", speed = 1.9 },
}
L.PRICE = { R = 1500, U = 5000, W = 2000, P = 2500, S = 0, F = 1000, X = 3000, N = 3000, H = 2500, L = 2000, M = 2500, K = 3000, Q = 1000, A = 3000 }
L.NAME = { R = "Rims", U = "Underglow", W = "Window tint", P = "Number plate", S = "Plate style", F = "Glow effect", X = "Spoiler",
	N = "Paint finish", H = "Ride height", L = "Headlights", M = "Tyre smoke", K = "Exhaust", Q = "Horn", A = "Exhaust sound" }
function L.price(kind, value)
	if kind == "X" then return L.WINGS[value] and L.WINGS[value].price or 0 end
	if kind == "K" then return L.EXHAUSTS[value] and L.EXHAUSTS[value].price or 0 end
	if kind == "A" then return L.EXHAUST_SOUNDS[value] and L.EXHAUST_SOUNDS[value].price or 0 end
	if kind == "N" and L.FINISHES[value] and L.FINISHES[value].price then return L.FINISHES[value].price end
	return L.PRICE[kind] or 0
end
L.PLATE_MAX = 7

-- (4 Dec, creator: "add the any colour stuff for basically every mod that has colour changes") rims, underglow,
-- headlights and tyre smoke can also be saved as the player's own colour, "#rrggbb". Same price as a listed colour.
L.CUSTOM = { R = true, U = true, L = true, M = true }
local function isHex(v) return type(v) == "string" and #v == 7 and v:match("^#%x%x%x%x%x%x$") ~= nil end
L.isHex = isHex
-- the list entry for a saved value (a listed look, or { name, c } for the player's own colour)
function L.entry(kind, v)
	if L.CUSTOM[kind] and isHex(v) then
		local ok, c = pcall(Color3.fromHex, v)
		if not ok then return nil end
		return { name = "Own colour", c = c, mat = Enum.Material.SmoothPlastic, custom = true }
	end
	local list = L.list(kind)
	return list and list[v] or nil
end

-- plate text: only letters, numbers and spaces, 1-7 long, upper case
function L.cleanPlate(s)
	if type(s) ~= "string" then return "" end
	s = s:upper():gsub("[^A-Z0-9 ]", ""):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
	return s:sub(1, L.PLATE_MAX)
end

-- the saved looks, made safe
function L.of(tune)
	tune = type(tune) == "table" and tune or {}
	local function idx(v, n) v = math.floor(tonumber(v) or 0); return (v >= 1 and v <= n) and v or 0 end
	local function col(v, n) if isHex(v) then return v:lower() end return idx(v, n) end -- a listed colour or the player's own
	return { R = col(tune.R, #L.RIMS), U = col(tune.U, #L.GLOWS), W = idx(tune.W, #L.TINTS), P = L.cleanPlate(tune.P), S = idx(tune.S, #L.PLATES),
		F = idx(tune.F, #L.GLOW_FX), X = idx(tune.X, #L.WINGS),
		N = idx(tune.N, #L.FINISHES), H = idx(tune.H, #L.HEIGHTS), L = col(tune.L, #L.HEADLIGHTS), M = col(tune.M, #L.SMOKES),
		K = idx(tune.K, #L.EXHAUSTS), Q = idx(tune.Q, #L.HORNS), A = idx(tune.A, #L.EXHAUST_SOUNDS) }
end

-- the wheel rims are the WheelRim parts next to the 4 road wheels (the steering wheel also has parts called WheelRim)
function L.rims(car)
	local wheels = {}
	for _, w in car:GetChildren() do
		if w:IsA("BasePart") and w:GetAttribute("Front") ~= nil then table.insert(wheels, w) end
	end
	local out = {}
	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "WheelRim" and d.Transparency < 0.5 then
			for _, w in wheels do
				local r = math.max(w.Size.X, w.Size.Y, w.Size.Z) / 2
				if (d.Position - w.Position).Magnitude < r + 0.6 then table.insert(out, d) break end
			end
		end
	end
	return out
end

local function forwardOf(car)
	-- middle of the front wheels minus middle of the back wheels
	local f, r, nf, nr = Vector3.zero, Vector3.zero, 0, 0
	for _, w in car:GetChildren() do
		if w:IsA("BasePart") and w:GetAttribute("Front") ~= nil then
			if w:GetAttribute("Front") == true then f += w.Position; nf += 1 else r += w.Position; nr += 1 end
		end
	end
	if nf > 0 and nr > 0 then
		local v = (f / nf - r / nr) * Vector3.new(1, 0, 1)
		if v.Magnitude > 0.5 then return v.Unit end
	end
	return car:GetPivot().LookVector
end

-- (4 Dec) the paint-carrying pieces (same rule as the paint shop)
local function paintParts(car)
	local ok, Paints = pcall(require, script.Parent:WaitForChild("PaintColours"))
	local out = {}
	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") then
			local t = d:GetAttribute("PaintTarget")
			if t == nil and ok and Paints.isTarget then t = Paints.isTarget(d); d:SetAttribute("PaintTarget", t) end
			if t then table.insert(out, d) end
		end
	end
	return out
end

-- (4 Dec, checked on all 68 cars) which paint pieces take a finish: plain painted panels only. Wood, sand or
-- stone-look trim keeps its own look, and so does a panel whose SurfaceAppearance carries a picture. The
-- "shine" SurfaceAppearances (no picture, marked FinishSA) are set aside while a finish is on, or the finish
-- wouldn't show.
local FINISH_OK = { SmoothPlastic = true, Plastic = true, Metal = true }
local function finishParts(car)
	local out = {}
	for _, d in paintParts(car) do
		local m = d:GetAttribute("OrigFinishMat") or d.Material.Name
		local sa = d:FindFirstChildOfClass("SurfaceAppearance")
		if FINISH_OK[m] and not (sa and not sa:GetAttribute("FinishSA")) then table.insert(out, d) end
	end
	return out
end
-- a part's shine SurfaceAppearance is kept in a folder inside the part while a finish is on (a folder, not a
-- Lua table: instances in weak tables can be lost to garbage collection, which lost them in testing)
local function aside(d) return d:FindFirstChild("_FinishShine") end
local function putAside(d, sa)
	local f = aside(d)
	if not f then f = Instance.new("Folder"); f.Name = "_FinishShine"; f.Parent = d end
	sa.Parent = f
end
-- headlight glow pieces the colour goes on: the headlights, or (cars whose only lamp piece is the daytime light)
-- that piece
local function headLenses(car)
	local main, drl = {}, {}
	local lights = car:FindFirstChild("Lights")
	if lights then
		for _, p in lights:GetChildren() do
			if p.Name:match("^Headlight_") then
				for _, c in p:GetChildren() do
					local role = c:IsA("BasePart") and c:GetAttribute("Role")
					if role then table.insert(role == "DRL" and drl or main, c) end
				end
			end
		end
	end
	return #main > 0 and main or drl
end
L.headLenses = headLenses

-- (4 Dec) why a look can't go on this car (nil = it can)
function L.cantFit(car, kind)
	if not car then return nil end
	if kind == "R" and #L.rims(car) == 0 then return "This car's wheels can't be changed." end
	if kind == "N" and #finishParts(car) == 0 then return "This car's paint finish can't be changed." end
	if kind == "L" and #headLenses(car) == 0 then return "This car's headlights can't change colour." end
	if kind == "H" and not car:FindFirstChild("Suspension", true) then return "This car's height can't be changed." end
	if kind == "Q" then
		local ch = car:FindFirstChild("Chassis")
		if not (ch and ch:FindFirstChild("Horn")) then return "This car's horn can't be changed." end
	end
	return nil
end

-- (4 Dec) finish, ride height, headlight colour, smoke, exhaust and horn
function L.applyExtras(car, t)
	-- paint finish
	local fin = L.FINISHES[t.N]
	for _, d in finishParts(car) do
		if d:GetAttribute("OrigFinishMat") == nil then
			d:SetAttribute("OrigFinishMat", d.Material.Name)
			d:SetAttribute("OrigFinishRefl", d.Reflectance)
		end
		local sa = d:FindFirstChildOfClass("SurfaceAppearance")
		if fin then
			if sa then putAside(d, sa) end
			d.Material = fin.mat
			d.Reflectance = fin.refl
		else
			-- factory paint again: its own shine comes back (while it's painted a new colour, the paint shop keeps it off)
			local f = aside(d)
			if f and car:GetAttribute("PaintColor") == nil then
				local held = f:FindFirstChildOfClass("SurfaceAppearance")
				if held and not d:FindFirstChildOfClass("SurfaceAppearance") then held.Parent = d end
				f:Destroy()
			end
			pcall(function() d.Material = Enum.Material[d:GetAttribute("OrigFinishMat")] end)
			d.Reflectance = d:GetAttribute("OrigFinishRefl") or 0
		end
	end
	-- ride height: shorter / longer springs, and the strut's travel moved with it so it never runs out
	local h = L.HEIGHTS[t.H]
	local dh = h and h.dh or 0
	-- (4 Dec, checked on all 68 cars) never lower the body into the road: GroundClear is how high the lowest
	-- visible body piece sits at standard height (measured on every car). Slammed uses all the room down to
	-- 0.15 studs; Lowered about half of it, so the two always look different.
	if dh < 0 then
		local room = math.max(0, (tonumber(car:GetAttribute("GroundClear")) or 1) - 0.15)
		dh = (t.H == 2) and -math.min(0.45, room) or -math.min(0.25, room * 0.55)
	end
	for _, s in car:GetDescendants() do
		if s:IsA("SpringConstraint") and s.Name == "Spring" then
			if s:GetAttribute("OrigFree") == nil then s:SetAttribute("OrigFree", s.FreeLength) end
			s.FreeLength = s:GetAttribute("OrigFree") + dh
		elseif s:IsA("PrismaticConstraint") and s.Name == "Suspension" then
			if s:GetAttribute("OrigLower") == nil then
				s:SetAttribute("OrigLower", s.LowerLimit)
				s:SetAttribute("OrigUpper", s.UpperLimit)
			end
			s.LowerLimit = s:GetAttribute("OrigLower") - dh * (s:GetAttribute("HeightSign") or 1)
			s.UpperLimit = s:GetAttribute("OrigUpper") - dh * (s:GetAttribute("HeightSign") or 1)
		end
	end
	car:SetAttribute("RideHeight", dh)
	-- headlight colour: the glow pieces' colours (CarServer re-lights them when Looks changes) and the beams
	local hl = L.entry("L", t.L)
	local lit = {}
	for _, c in headLenses(car) do
		lit[c] = true
		if c:GetAttribute("OrigOnColor") == nil then
			c:SetAttribute("OrigOnColor", c:GetAttribute("OnColor") or c.Color)
			c:SetAttribute("OrigDimColor", c:GetAttribute("DimColor") or c:GetAttribute("OnColor") or c.Color)
		end
		if hl then
			-- a player's own colour is softened a little towards white, like a real tinted bulb
			local col = hl.custom and Color3.new(1, 1, 1):Lerp(hl.c, 0.75) or hl.c
			c:SetAttribute("OnColor", col)
			c:SetAttribute("DimColor", c:GetAttribute("OrigDimColor"):Lerp(col, 0.7))
		else
			c:SetAttribute("OnColor", c:GetAttribute("OrigOnColor"))
			c:SetAttribute("DimColor", c:GetAttribute("OrigDimColor"))
		end
	end
	-- the beams: lights in a coloured glow piece, or in the headlight holders themselves
	local lights = car:FindFirstChild("Lights")
	for _, l in (lights and lights:GetDescendants() or {}) do
		if l:IsA("Light") and l.Parent and (lit[l.Parent] or (l.Parent.Parent == lights and l.Parent.Name:match("^Headlight_"))) then
			if l:GetAttribute("OrigColor") == nil then l:SetAttribute("OrigColor", l.Color) end
			l.Color = hl and hl.c or l:GetAttribute("OrigColor")
		end
	end
	-- tyre smoke colour and exhaust pops: drawn on every player's screen by CarFX
	local sm = L.entry("M", t.M)
	car:SetAttribute("SmokeColor", sm and sm.c or nil)
	car:SetAttribute("Exhaust", t.K)
	-- exhaust sound: played on every player's screen by EngineSounds
	car:SetAttribute("ExhaustSound", (t.A or 0) > 0 and t.A or nil)
	-- horn
	local ch = car:FindFirstChild("Chassis")
	local horn = ch and ch:FindFirstChild("Horn")
	if horn and horn:IsA("Sound") then
		if horn:GetAttribute("OrigSpeed") == nil then horn:SetAttribute("OrigSpeed", horn.PlaybackSpeed) end
		local hn = L.HORNS[t.Q]
		horn.PlaybackSpeed = hn and hn.speed or horn:GetAttribute("OrigSpeed")
	end
end

-- put the looks on a car model (server). plateText must already be filtered (or "" for none).
function L.apply(car, tune, plateText)
	local t = L.of(tune)
	-- rims
	local rim = L.entry("R", t.R)
	for _, d in L.rims(car) do
		if d:GetAttribute("OrigColor") == nil then
			d:SetAttribute("OrigColor", d.Color)
			d:SetAttribute("OrigMaterial", d.Material.Name)
			if d:IsA("MeshPart") then d:SetAttribute("OrigTexture", d.TextureID) end
		end
		if rim then
			d.Color = rim.c
			d.Material = rim.mat
			if d:IsA("MeshPart") then d.TextureID = "" end
			if d:IsA("UnionOperation") then d.UsePartColor = true end
		else
			d.Color = d:GetAttribute("OrigColor")
			pcall(function() d.Material = Enum.Material[d:GetAttribute("OrigMaterial")] end)
			if d:IsA("MeshPart") then d.TextureID = d:GetAttribute("OrigTexture") or "" end
		end
	end
	-- underglow (25 Nov): made to fit this car's own shape by ServerStorage.CarShape (server). The plain strip
	-- below is only a fallback if a car can't be scanned.
	local old = car:FindFirstChild("Underglow")
	if old then old:Destroy() end
	local glow = L.entry("U", t.U)
	local ch = car.PrimaryPart
	local shaped = false
	local RunS = game:GetService("RunService")
	local Shape = (RunS:IsServer() or not RunS:IsRunning()) and game:GetService("ServerStorage"):FindFirstChild("CarShape")
	if Shape then
		local okS, S = pcall(require, Shape)
		if okS then
			local fx = L.GLOW_FX[t.F]
			local okG, res = pcall(S.glow, car, glow and glow.c or nil, fx and (fx.name == "Colour cycle" and "Cycle" or fx.name) or "Steady")
			shaped = okG and res == true
			if not glow then shaped = true end
			-- spoiler, in the car's paint colour
			local paint = car:GetAttribute("PaintColor")
			if not paint then
				for _, d in car:GetDescendants() do if d:IsA("BasePart") and d.Name == "BodyPaint" then paint = d.Color break end end
			end
			pcall(S.wing, car, t.X, paint)
		end
	end
	if glow and ch and not shaped then
		local fwd = forwardOf(car)
		local wheels = {}
		for _, w in car:GetChildren() do
			if w:IsA("BasePart") and w:GetAttribute("Front") ~= nil then table.insert(wheels, w) end
		end
		if #wheels >= 4 then
			local centre, minY, r = Vector3.zero, math.huge, 1
			for _, w in wheels do centre += w.Position / #wheels; r = math.max(w.Size.Y, w.Size.Z) / 2 end
			local right = fwd:Cross(Vector3.yAxis).Unit
			local len, wid = 0, 0
			for _, w in wheels do
				len = math.max(len, math.abs((w.Position - centre):Dot(fwd)) * 2)
				wid = math.max(wid, math.abs((w.Position - centre):Dot(right)) * 2 - w.Size.X - 0.6)
			end
			local p = Instance.new("Part")
			p.Name = "Underglow"
			p.Material = Enum.Material.Neon
			p.Color = glow.c
			p.Size = Vector3.new(math.max(wid, 1), 0.1, math.max(len - r * 2, 2))
			-- at the height of the bottom of the floor (just above the wheel centres' lowest third)
			local y = centre.Y - r * 0.45
			p.CFrame = CFrame.lookAt(Vector3.new(centre.X, y, centre.Z), Vector3.new(centre.X, y, centre.Z) + fwd)
			p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.Anchored = false, false, false, true, false
			p.CastShadow = false
			local light = Instance.new("SurfaceLight")
			light.Face = Enum.NormalId.Bottom
			light.Color = glow.c
			light.Range = 12
			light.Brightness = 8
			light.Angle = 160
			light.Shadows = false
			light.Parent = p
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = p, ch
			weld.Parent = p
			p.Parent = car
		end
	end
	-- window tint
	local tint = L.TINTS[t.W]
	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "BodyGlass" and d.Transparency < 0.95 then
			if d:GetAttribute("OrigColor") == nil then
				d:SetAttribute("OrigColor", d.Color)
				d:SetAttribute("OrigTransparency", d.Transparency)
			end
			if tint then
				d.Color = tint.c
				d.Transparency = math.min(d:GetAttribute("OrigTransparency"), tint.t)
			else
				d.Color = d:GetAttribute("OrigColor")
				d.Transparency = d:GetAttribute("OrigTransparency")
			end
		end
	end
	-- number plate
	local plate = car:FindFirstChild("PlateRear", true)
	if plate then
		local g = plate:FindFirstChild("PlateText")
		if g then g:Destroy() end
		-- the car's own plate picture is hidden while a custom plate is on
		for _, o in plate:GetChildren() do
			if (o:IsA("SurfaceGui") or o:IsA("Decal") or o:IsA("Texture")) and o.Name ~= "PlateText" then
				if o:GetAttribute("OrigOn") == nil then o:SetAttribute("OrigOn", o:IsA("SurfaceGui") and o.Enabled or o.Transparency) end
				local custom = plateText ~= nil and plateText ~= ""
				if o:IsA("SurfaceGui") then o.Enabled = (not custom) and o:GetAttribute("OrigOn") else o.Transparency = custom and 1 or o:GetAttribute("OrigOn") end
			end
		end
		if plateText and plateText ~= "" then
			local back = -forwardOf(car)
			local best, face = -2, Enum.NormalId.Back
			for _, n in Enum.NormalId:GetEnumItems() do
				local d = plate.CFrame:VectorToWorldSpace(Vector3.fromNormalId(n)):Dot(back)
				if d > best then best, face = d, n end
			end
			g = Instance.new("SurfaceGui")
			g.Name = "PlateText"
			g.Face = face
			g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			g.PixelsPerStud = 60
			g.LightInfluence = 1
			g.MaxDistance = 80
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1)
			local style = L.PLATES[t.S]
			tl.BackgroundColor3 = style and style.bg or Color3.fromRGB(245, 245, 240)
			tl.BackgroundTransparency = 0
			tl.BorderSizePixel = 0
			tl.Font = Enum.Font.GothamBlack
			tl.TextScaled = true
			tl.TextColor3 = style and style.fg or Color3.fromRGB(20, 20, 25)
			tl.Text = plateText
			tl.Parent = g
			local pad = Instance.new("UIPadding")
			pad.PaddingTop, pad.PaddingBottom = UDim.new(0.12, 0), UDim.new(0.12, 0)
			pad.Parent = tl
			g.Parent = plate
		end
	end
	L.applyExtras(car, t)
	car:SetAttribute("Looks", string.format("R%sU%sF%dW%dS%dX%dN%dH%dL%sM%sK%dQ%dA%d%s", tostring(t.R), tostring(t.U), t.F, t.W, t.S, t.X, t.N, t.H, tostring(t.L), tostring(t.M), t.K, t.Q, t.A, t.P ~= "" and "P" or ""))
end

-- (2 Dec, creator: "preview the mod ... once they purchase a mod, they should not need to purchase it again")
-- Every mod bought for a car is remembered in that car's CarTunes entry as O = ",R3,U2,C:Red,E2,P,..."
-- (R3 = rim colour 3, C:Red = red paint, E2 = engine level 2, P = custom plate text). Fitting something you own
-- again is free. Looks the car had before 2 Dec count as owned.
local Paints = require(script.Parent:WaitForChild("PaintColours"))
L.TUNE_KEYS = { E = true, T = true, G = true, B = true }
function L.list(kind)
	return (kind == "R" and L.RIMS) or (kind == "U" and L.GLOWS) or (kind == "W" and L.TINTS) or (kind == "S" and L.PLATES)
		or (kind == "X" and L.WINGS) or (kind == "F" and L.GLOW_FX)
		or (kind == "N" and L.FINISHES) or (kind == "H" and L.HEIGHTS) or (kind == "L" and L.HEADLIGHTS) or (kind == "M" and L.SMOKES)
		or (kind == "K" and L.EXHAUSTS) or (kind == "Q" and L.HORNS) or (kind == "A" and L.EXHAUST_SOUNDS) or nil
end
-- the set of things owned for one car: tune = its CarTunes entry, paintKey = its saved paint (or nil)
function L.owned(tune, paintKey)
	tune = type(tune) == "table" and tune or {}
	local s = {}
	for k in tostring(tune.O or ""):gmatch("[^,]+") do s[k] = true end
	local now = L.of(tune)
	for _, k in { "R", "U", "W", "S", "F", "X", "N", "H", "L", "M", "K", "Q", "A" } do
		local v = now[k]
		if v ~= 0 then s[k .. v] = true end
	end
	if now.P ~= "" then s.P = true end
	for k in L.TUNE_KEYS do
		local top = math.clamp(math.floor(tonumber(tune[k]) or 0), 0, 3)
		for lv = 1, top do s[k .. lv] = true end
	end
	if paintKey then s["C:" .. paintKey] = true end
	return s
end
function L.ownedString(s)
	local a = {}
	for k in s do table.insert(a, k) end
	table.sort(a)
	return "," .. table.concat(a, ",") .. ","
end
-- the key a look is owned under
function L.key(kind, value)
	if kind == "P" then return "P" end
	if kind == "C" then return "C:" .. tostring(value) end
	return kind .. tostring(value)
end
-- price of a look before ownership, and why it can't be fitted (nil if it can). VIP / Season Pass looks are free
-- for players who have them. Going back to standard is always free.
function L.cost(player, kind, value)
	local vip = player:GetAttribute("VIP") == true
	if kind == "C" then
		if value == "Factory" then return 0 end
		local c = Paints.ByKey[value]
		if not c then return 0, "Pick a colour." end
		if c.vip and not vip then return 0, "VIP colour. Get VIP in the Shop." end
		return vip and 0 or Paints.PRICE
	end
	if kind == "P" then return (value == nil or value == "") and 0 or L.PRICE.P end
	-- the player's own colour: the usual price (free for VIP, like paint)
	if L.CUSTOM[kind] and type(value) == "string" then
		if not isHex(value) then return 0, "Pick a colour." end
		return vip and 0 or (L.PRICE[kind] or 0)
	end
	value = math.floor(tonumber(value) or 0)
	if value == 0 or (kind == "F" and value == 1) then return 0 end
	local list = L.list(kind)
	local e = list and list[value]
	if not e then return 0, "Pick a look." end
	if e.vip then
		if not vip then return 0, "VIP only. Get VIP in the Shop." end
		return 0
	end
	if e.pass then
		if not L.unlocked(player, kind, e) then return 0, "Unlock it in the Season Pass first." end
		return 0
	end
	return L.price(kind, value)
end

return L
