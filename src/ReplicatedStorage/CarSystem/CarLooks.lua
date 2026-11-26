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
L.PRICE = { R = 1500, U = 5000, W = 2000, P = 2500, S = 0, F = 1000, X = 3000 }
L.NAME = { R = "Rims", U = "Underglow", W = "Window tint", P = "Number plate", S = "Plate style", F = "Glow effect", X = "Spoiler" }
function L.price(kind, value)
	if kind == "X" then return L.WINGS[value] and L.WINGS[value].price or 0 end
	return L.PRICE[kind] or 0
end
L.PLATE_MAX = 7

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
	return { R = idx(tune.R, #L.RIMS), U = idx(tune.U, #L.GLOWS), W = idx(tune.W, #L.TINTS), P = L.cleanPlate(tune.P), S = idx(tune.S, #L.PLATES),
		F = idx(tune.F, #L.GLOW_FX), X = idx(tune.X, #L.WINGS) }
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

-- put the looks on a car model (server). plateText must already be filtered (or "" for none).
function L.apply(car, tune, plateText)
	local t = L.of(tune)
	-- rims
	local rim = L.RIMS[t.R]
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
	local glow = L.GLOWS[t.U]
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
	car:SetAttribute("Looks", string.format("R%dU%dF%dW%dS%dX%d%s", t.R, t.U, t.F, t.W, t.S, t.X, t.P ~= "" and "P" or ""))
end

return L
