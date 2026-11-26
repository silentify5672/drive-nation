-- NewCarsR47 (round 47, creator's choices 2026-11-17): the 42 creator-store cars chosen to keep, built as Drive Nation
-- cars on our chassis, with their own lamp shapes (DevTools.OwnLamps) and checked by DevTools.CarCheck.
--   NC.source(id)      copy of the reviewed model (workspace.NewCarsToReview, attribute ReviewNo) -> ServerStorage.CreatorCarSources
--   NC.build(id, at)   build into workspace.NewCarBuilds at `at` (CFrame), own lamps + generic fixes -> car
--   NC.finish(car)     after CarCheck.precise(car, true): cabin fitted to the body, poking parts trimmed -> notes
--   NC.SPECS[id]       the spec of each car (made-up names, no real makers' names anywhere)
local NC = {}
local SS = game:GetService("ServerStorage")
local V = Vector3.new
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

-- real length in metres -> studs (the game's cars are a little squeezed: small cars a bit bigger, big ones smaller)
local function len(m) return math.floor((17.5 + (m - 4.7) * 3.0) * 10 + 0.5) / 10 end
NC.len = len

local SPORT_GEARS = "3.1,2.1,1.6,1.25,1.0"
-- no, id, name, metres, licence class, engine, power, torque, top speed, drive, extra
local LIST = {
	{ 2, "VarroSS", "Varro SS", 5.0, "C3", "V8", 150000, 6800, 160, "Rear", { chrome = true } },
	{ 4, "Mimo72", "Mimo 72", 3.6, "C1", "Small", 80000, 3800, 115, "Front", { chrome = true } },
	{ 7, "Brackett", "Brackett Ranger", 4.5, "C2", "V8", 130000, 6500, 135, "All", { offroad = true, spring = 30000, steer = 50 } },
	{ 8, "Grandvale", "Grandvale Wagon", 5.5, "C2", "V8", 120000, 6000, 135, "Rear", { chrome = true } },
	{ 11, "FennickGT", "Fennick GT", 4.55, "C3", "V8", 145000, 6200, 155, "Rear" },
	{ 12, "Kaito18R", "Kaito 18R", 4.54, "C3", "Sports", 140000, 5000, 160, "Rear" },
	{ 14, "RaidenR4", "Raiden R4", 4.6, "C4", "Sports", 190000, 6400, 180, "All" },
	{ 16, "VosslerV5", "Vossler V5", 4.86, "C3", "Sports", 180000, 6200, 180, "Rear" },
	{ 18, "SakumaSTR", "Sakuma STR", 4.42, "C3", "Sports", 160000, 5800, 165, "All" },
	{ 19, "Miko3", "Miko 3", 3.75, "C1", "Small", 85000, 4000, 120, "Front" },
	{ 21, "HanuHatch", "Hanu Hatch", 4.1, "C1", "Small", 95000, 4300, 128, "Front" },
	{ 24, "AldrenEstate", "Aldren Estate", 4.93, "C2", "Smooth", 145000, 6000, 150, "Rear" },
	{ 25, "VosslerTouring", "Vossler Touring", 4.94, "C2", "Smooth", 140000, 5800, 150, "All" },
	{ 27, "VosslerCS", "Vossler CS", 5.0, "C4", "Sports", 220000, 7800, 190, "All" },
	{ 28, "Kiro2", "Kiro 2", 4.06, "C1", "Small", 90000, 4100, 125, "Front" },
	{ 30, "VosslerClassic", "Vossler Classic", 4.72, "C3", "Sports", 150000, 5600, 165, "Rear" },
	{ 33, "PellCompact", "Pell Compact", 3.9, "C1", "Small", 85000, 4000, 120, "Front" },
	{ 35, "HayatoHatch", "Hayato Hatch", 4.5, "C1", "Small", 105000, 4600, 135, "Front" },
	{ 36, "VenerraGTR", "Venerra GTR", 4.6, "C4", "Sports", 230000, 7400, 200, "Rear" },
	{ 39, "PipCity", "Pip City", 3.62, "C1", "Small", 75000, 3600, 112, "Front" },
	{ 42, "RaidenR5", "Raiden R5", 4.71, "C4", "Sports", 220000, 7600, 195, "All" },
	{ 43, "MarlowePGTR", "Marlowe P-GTR", 4.6, "C4", "Sports", 260000, 8000, 215, "Rear" },
	{ 46, "HachiCoupe", "Hachi Coupe", 4.2, "C2", "Small", 110000, 4200, 140, "Rear" },
	{ 48, "NordalEstate", "Nordal Estate", 4.76, "C2", "Smooth", 130000, 5600, 145, "Front" },
	{ 50, "Durant70", "Durant 70", 5.28, "C3", "V8", 170000, 7200, 165, "Rear", { chrome = true } },
	{ 51, "SakumaRally", "Sakuma Rally", 4.35, "C3", "Sports", 150000, 5600, 160, "All" },
	{ 53, "Tinley14", "Tinley 14", 3.4, "C1", "Small", 40000, 2500, 60, "Rear", { chrome = true, classic = true } },
	{ 54, "Balthazar", "Balthazar Farm Truck", 5.5, "C2", "Small", 60000, 3500, 80, "Rear", { chrome = true, classic = true } },
	{ 55, "HaruPickup", "Haru Pickup", 4.7, "C2", "Small", 100000, 5000, 128, "Rear" },
	{ 58, "Cargomax", "Cargomax Van", 5.7, "C2", "V8", 140000, 7000, 130, "Rear", { spring = 32000 } },
	{ 61, "AldrenGX", "Aldren GX", 5.2, "C3", "Smooth", 170000, 7000, 155, "All", { spring = 30000 } },
	{ 62, "SovereignESV", "Sovereign ESV", 5.77, "C3", "V8", 175000, 7600, 150, "All", { spring = 30000 } },
	{ 64, "ValtierV16", "Valtier V16", 4.67, "C4", "Sports", 260000, 8000, 220, "All" },
	{ 66, "Valtier57", "Valtier 57 Atlantique", 4.0, "C3", "Smooth", 110000, 4500, 125, "Rear", { chrome = true, classic = true } },
	{ 67, "CargomaxClassic", "Cargomax Classic", 4.9, "C2", "V8", 115000, 5800, 120, "Rear", { chrome = true } },
	{ 68, "ArdenteXK", "Ardente XK", 4.9, "C4", "Sports", 260000, 8000, 215, "Rear" },
	{ 69, "Titanor650", "Titanor 650", 7.0, "C4", "Diesel", 200000, 12000, 115, "Rear", { spring = 40000, steer = 42 } },
	{ 71, "Ridgerunner", "Ridgerunner", 5.9, "C3", "V8", 175000, 8000, 150, "All", { offroad = true, spring = 32000, steer = 52 } },
	{ 74, "Morbius", "Morbius", 4.6, "C4", "Sports", 240000, 7600, 205, "Rear" },
	{ 78, "MesaSUV", "Mesa SUV", 5.1, "C2", "V8", 150000, 6800, 145, "All", { spring = 30000 } },
	{ 80, "Trekker70", "Trekker 70", 5.3, "C2", "Diesel", 120000, 7000, 125, "All", { offroad = true, spring = 32000, steer = 50 } },
	{ 82, "ArdenteF8", "Ardente F8", 4.84, "C4", "Sports", 270000, 8200, 225, "All" },
}
NC.ORDER = {}
NC.SPECS = {}
for _, e in LIST do
	local no, id, name, m, cls, eng, power, torque, top, drive, x = table.unpack(e)
	x = x or {}
	local sports = eng == "Sports"
	local spec = {
		id = id, reviewNo = no, generic = true, length = x.length or len(m), licenceClass = cls, modelName = name,
		src = function() return SS.CreatorCarSources:FindFirstChild(id) end,
		chrome = x.chrome, offroad = x.offroad, classic = x.classic,
		attrs = {
			EngineType = eng, Power = power, Torque = torque, MaxSpeed = top, DriveWheels = drive,
			Redline = sports and 8000 or (eng == "Diesel" and 4200 or (eng == "Small" and 6500 or 6200)),
			Gears = sports and SPORT_GEARS or nil, DragCoef = sports and 0.017 or nil,
			SpringStiffness = x.spring, MaxSteerAngle = x.steer or (m > 5.4 and 46 or 45),
		},
	}
	NC.SPECS[id] = spec
	table.insert(NC.ORDER, id)
end

NC.EXTRA = {
	-- the classics: no high centre brake light (they never had one)
	VarroSS = { noBrake3 = true },
	Mimo72 = { noBrake3 = true },
	Grandvale = { noBrake3 = true },
	Durant70 = { noBrake3 = true },
	Tinley14 = { noBrake3 = true },
	Balthazar = { noBrake3 = true },
	Valtier57 = { noBrake3 = true },
	CargomaxClassic = { noBrake3 = true },
	FennickGT = { noBrake3 = true },
	VosslerClassic = { noBrake3 = true },
	HachiCoupe = { noBrake3 = true },
	Brackett = { noBrake3 = true },
	-- models without a driver's seat (or with it turned round): which way is forward
	Miko3 = { forward = Vector3.new(0, 0, 1) },
	SakumaSTR = { forward = Vector3.new(0, 0, -1) },
	Balthazar = { forward = Vector3.new(0, 0, -1), noBrake3 = true },
	ArdenteF8 = { forward = Vector3.new(0.7071, 0, -0.7071) },
}

NC.EXTRA.Brackett.finishFix = function(car, NC)
	-- the maker's oval on the grille (printed in the grille texture)
	NC.cover(car, -1, 0, NC.lampY(car, "Headlight_Left") or 1.9, 0.9, 0.42)
end
function NC.bodyParts(car, test)
	local ch = car.Chassis
	local out = {}
	for _, p in car.Body:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.95 then
			local c, h = _G.CC.ext(ch, p)
			if test(p, c, h) then table.insert(out, p) end
		end
	end
	return out
end
NC.EXTRA.Brackett.finishFix = function(car, NC)
	NC.cover(car, -1, 0, NC.lampY(car, "Headlight_Left") or 1.9, 0.9, 0.42)
	-- the tall corner tail lamps are plain white body pieces in the model
	for _, p in NC.bodyParts(car, function(p, c, h) return c.Z > 8 and math.abs(c.X) > 3 and h.Y > 0.35 and h.X < 0.3 and p.Color.R > 0.85 and p.Color.G > 0.85 end) do
		_G.OL.fromBody(car, p, "tail", Color3.fromRGB(150, 16, 18))
	end
end
-- number plates (creator 02:22: plates in the right spot, no front plates). The creator's own plate spot is used when
-- the model has a part named like a plate; a bracket left at the front is hidden.
function NC.plates(car)
	local ch = car.Chassis
	local base = ch.CFrame
	local src = NC.source(car.Name)
	local sp, bp, s = _G.OL.anchorPair(src, car.Body)
	local notes = {}
	local spots = {}
	if sp then
		for _, d in src:GetDescendants() do
			if d:IsA("BasePart") then
				local n = d.Name:lower()
				local big = math.max(d.Size.X, d.Size.Y, d.Size.Z)
				if (n:find("plate") or n:find("licen")) and not n:find("frame") and not n:find("number_") and not n:find("dash") and not n:find("scrap") and big > 0.8 and big < 3 then
					local rel = sp.CFrame:ToObjectSpace(d.CFrame)
					local cf = bp.CFrame * CFrame.new(rel.Position * s)
					local l = base:PointToObjectSpace(cf.Position)
					if math.abs(l.X) < 1.2 then table.insert(spots, { l = l, size = big * s }) end
				end
			end
		end
	end
	local zs = {}
	for _, p in car.Body:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.95 then local c, h = _G.CC.ext(ch, p); table.insert(zs, c.Z - h.Z); table.insert(zs, c.Z + h.Z) end end
	-- a hand-picked height for the rear plate (cars whose plate recess is part of a big mesh)
	local spec = NC.spec(car.Name)
	if spec.plateY then spots = { { l = V(0, spec.plateY, 99), size = 1 } } end
	local zmin, zmax = math.huge, -math.huge
	for _, z in zs do zmin = math.min(zmin, z); zmax = math.max(zmax, z) end
	local list = {}
	for _, p in car.Body:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.6 and p.Name ~= "PlateRear" and p.Name ~= "PlateRecess" and p.Name ~= "LampGlass" then table.insert(list, p) end end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = list
	local plate, recess = car.Body:FindFirstChild("PlateRear"), car.Body:FindFirstChild("PlateRecess")
	for _, sp2 in spots do
		local l = sp2.l
		if l.Z > zmax - 2.5 and plate then
			-- rear: our plate onto the creator's plate spot, flat against the surface there
			local r = workspace:Raycast(base:PointToWorldSpace(V(0, l.Y, zmax + 4)), base:VectorToWorldSpace(V(0, 0, -(zmax + 4 - zmin))), rp)
			if r then
				local hit = base:PointToObjectSpace(r.Position)
				local nrm = base:VectorToObjectSpace(r.Normal)
				if nrm.Z > 0.6 and hit.Z > zmax - 2.5 then
					local cf = base * CFrame.lookAt(hit + nrm * 0.035, hit + nrm * 2, V(0, 1, 0))
					local function mv(p, c)
						local ws = {}
						for _, w in p:GetChildren() do if w:IsA("WeldConstraint") and w.Enabled then w.Enabled = false; table.insert(ws, w) end end
						p.CFrame = c
						for _, w in ws do w.Enabled = true end
					end
					-- (our plate's front face is its -Z side in the old placement: keep the same facing as before)
					local old = base:ToObjectSpace(plate.CFrame)
					local flip = old.LookVector.Z > 0
					local rot = flip and CFrame.Angles(0, 0, 0) or CFrame.Angles(0, math.pi, 0)
					mv(plate, cf * rot)
					if recess then mv(recess, cf * rot * CFrame.new(0, 0, flip and 0.03 or -0.03)) end
					-- anything of the body still in front of it (a bracket, a bumper lip): out in front of that
					local all = table.clone(list); table.insert(all, plate)
					local rp2 = RaycastParams.new(); rp2.FilterType = Enum.RaycastFilterType.Include; rp2.FilterDescendantsInstances = all
					local front = nil
					local pc = base:PointToObjectSpace(plate.Position)
					local hx = plate.Size.X / 2
					for _, dx in { -0.8, 0, 0.8 } do for _, dy in { -0.6, 0, 0.6 } do
						local r2 = workspace:Raycast(base:PointToWorldSpace(V(pc.X + hx * dx, pc.Y + 0.25 * dy, zmax + 4)), base:VectorToWorldSpace(V(0, 0, -(zmax + 4 - zmin))), rp2)
						if r2 and r2.Instance ~= plate then
							local z = base:PointToObjectSpace(r2.Position).Z
							if z > pc.Z and (not front or z > front) then front = z end
						end
					end end
					if front then
						local d = front - pc.Z + 0.035
						local push = base:VectorToWorldSpace(V(0, 0, d))
						mv(plate, plate.CFrame + push)
						if recess then mv(recess, recess.CFrame + push) end
					end
					table.insert(notes, string.format("rear plate on the creator's spot (y %.1f)", hit.Y))
				end
			end
		elseif l.Z < zmin + 2.5 then
			-- front: no plate; a dark bracket there goes
			for _, p in car.Body:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 0.95 then
					local c, h = _G.CC.ext(ch, p)
					if math.abs(c.X - l.X) < 0.4 and math.abs(c.Y - l.Y) < 0.4 and math.abs(c.Z - l.Z) < 0.6 and h.X < 1.0 and h.Y < 0.5 and (p.Color.R + p.Color.G + p.Color.B) / 3 < 0.3 then
						p.Transparency = 1; p:SetAttribute("PlateBracketHidden", true)
						table.insert(notes, "front plate bracket hidden")
					end
				end
			end
		end
	end
	return table.concat(notes, ", ")
end
NC.EXTRA.Grandvale.finishFix = function(car, NC)
	-- maker's name and model script printed on the tailgate
	NC.cover(car, 1, -1.75, 1.42, 1.6, 0.36)
	NC.cover(car, 1, 2.05, 1.42, 1.6, 0.36)
end
NC.EXTRA.FennickGT.finishFix = function(car, NC)
	NC.cover(car, 1, 2.25, 1.62, 0.6, 0.3) -- the maker's oval on the tail panel
end
-- cars where none of the creator's lamp parts could be used: their lamp glass (one textured mesh per lamp band)
-- becomes the lamp instead of our estimated boxes
function NC.lampsFromGlass(car)
	local ch = car.Chassis
	local notes = {}
	local function hasOwn(prefix)
		for _, h in car.Lights:GetChildren() do
			if h.Name:match("^" .. prefix) then
				for _, g in h:GetChildren() do
					-- (an own lamp that can't be seen from outside doesn't count)
					local seen = g:GetAttribute("Seen")
					if g:GetAttribute("OwnLamp") and g:GetAttribute("Role") ~= "Brake" and (seen == nil or seen >= 0.08 or g:GetAttribute("Flat")) then return true end
				end
			end
		end
		return false
	end
	local zmin, zmax = math.huge, -math.huge
	for _, p in car.Body:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.95 then local c, h = _G.CC.ext(ch, p); zmin = math.min(zmin, c.Z - h.Z); zmax = math.max(zmax, c.Z + h.Z) end end
	local seen = {}
	local function pick(front)
		local out = {}
		for _, p in car.Body:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "LampGlass" then
				local c, h = _G.CC.ext(ch, p)
				local key = string.format("%.2f_%.2f_%.2f", c.X, c.Y, c.Z)
				local atEnd = front and (c.Z < zmin + 1.6) or (not front and c.Z > zmax - 1.6)
				if atEnd and not seen[key] and h.Y < 0.6 and c.Y > 0 then
					seen[key] = true
					table.insert(out, { p = p, c = c, h = h })
				end
			end
		end
		return out
	end
	if not hasOwn("Headlight_") then
		local list = pick(true)
		if #list > 0 then for _, h in car.Lights:GetChildren() do if h.Name:match("^Headlight_") then for _, g in h:GetChildren() do if g:GetAttribute("OwnLamp") then g:Destroy() end end end end end
		-- the headlamps: the biggest pieces at the highest band
		table.sort(list, function(a, b) return a.c.Y > b.c.Y end)
		local topY = list[1] and list[1].c.Y
		for _, e in list do
			if math.abs(e.c.Y - topY) < 0.25 and (e.h.X > 0.3) then _G.OL.fromBody(car, e.p, "head"); e.p.Transparency = math.max(e.p.Transparency, 0.72); table.insert(notes, "headlamps from lamp glass") end
		end
	end
	if not hasOwn("TailLight_") then
		-- red lamp pieces of the body (lenses the build sorted as lamp housings)
		local made = 0
		for _, p in car.Body:GetDescendants() do
			if p:IsA("BasePart") and (p.Name == "BodyTaillights" or p.Name == "BodyLights") and p.Transparency < 0.9 then
				local c, h = _G.CC.ext(ch, p)
				local col = p.Color
				if c.Z > zmax - 1.6 and col.R > 0.3 and col.R > col.G * 1.8 and math.max(h.X, h.Y) > 0.15 and math.abs(c.X) > 0.5 then
					_G.OL.fromBody(car, p, "tail"); made += 1
				end
			end
		end
		if made > 0 then table.insert(notes, made .. " tail lamps from red lamp pieces") end
		for _, e in (made > 0 and {} or pick(false)) do
			if e.h.X > 0.3 then _G.OL.fromBody(car, e.p, "tail"); e.p.Transparency = math.max(e.p.Transparency, 0.6); table.insert(notes, "tail lamps from lamp glass") end
		end
	end
	return table.concat(notes, ", ")
end
NC.EXTRA.FennickGT.finishFix = function(car, NC)
	NC.cover(car, 1, 2.25, 1.62, 0.6, 0.3) -- the maker's oval on the tail panel
end
NC.EXTRA.FennickGT.finishFix = function(car, NC)
	-- the maker's oval on the tail panel (it sits on the lamp glass, so placed by hand)
	_G.RB.cover(car, Vector3.new(2.22, 1.64, 8.07), Vector3.new(0, 0, 1), 0.62, 0.32)
end
NC.EXTRA.Kaito18R = { plateY = 0.3 }
NC.EXTRA.Kaito18R = { plateY = 0.32, finishFix = function(car, NC)
	-- the pop-up headlamps: their lens is lamp glass up on the bonnet
	for _, p in NC.bodyParts(car, function(p, c, h) return p.Name == "LampGlass" and c.Z < -6 and c.Y > 0.9 and math.abs(c.X) > 1.2 and h.X > 0.3 end) do
		_G.OL.fromBody(car, p, "head"); p.Transparency = math.max(p.Transparency, 0.72)
	end
end }
NC.EXTRA.RaidenR4 = { finishFix = function(car, NC)
	local y = NC.lampY(car, "TailLight_Left") or 1.5
	NC.cover(car, 1, 0, y + 0.3, 0.75, 0.2) -- the model badge on the boot lid
end }
NC.EXTRA.VosslerV5 = { finishFix = function(car, NC)
	local y = NC.lampY(car, "TailLight_Left") or 1.6
	NC.cover(car, 1, 0, y + 0.15, 0.42, 0.42) -- the maker's roundel on the boot
	NC.cover(car, 1, 1.25, y + 0.15, 0.55, 0.18) -- the model badge
end }
NC.EXTRA.VosslerV5 = { finishFix = function(car, NC)
	local y = NC.lampY(car, "TailLight_Left") or 1.6
	NC.cover(car, 1, 0, y + 0.15, 0.42, 0.42, "paint") -- the maker's roundel on the boot
	NC.cover(car, 1, 1.25, y + 0.15, 0.55, 0.18, "paint") -- the model badge
end }
NC.EXTRA.VosslerV5 = { finishFix = function(car, NC)
	local y = NC.lampY(car, "TailLight_Left") or 1.6
	NC.cover(car, 1, 0, y + 0.15, 0.45, 0.45, "paint") -- the maker's roundel on the boot
	NC.cover(car, 1, 1.4, y, 0.6, 0.2, "paint") -- the model badge
end }
NC.EXTRA.VosslerV5 = { finishFix = function(car, NC)
	local y = NC.lampY(car, "TailLight_Left") or 1.6
	local red = Color3.fromRGB(122, 12, 16) -- (the paint comes from the body's texture: matched by eye)
	NC.cover(car, 1, 0, y + 0.15, 0.45, 0.45, red) -- the maker's roundel on the boot
	NC.cover(car, 1, 1.32, y + 0.17, 0.66, 0.22, red) -- the model badge
end }
NC.EXTRA.VosslerV5 = { finishFix = function(car, NC)
	local y = NC.lampY(car, "TailLight_Left") or 1.6
	local red = Color3.fromRGB(122, 12, 16) -- (the paint comes from the body's texture: matched by eye)
	NC.cover(car, 1, 0, y + 0.15, 0.45, 0.45, red) -- the maker's roundel on the boot
	NC.cover(car, 1, 1.32, y + 0.34, 0.66, 0.24, red) -- the model badge
	local hy = NC.lampY(car, "Headlight_Left") or 1.3
	NC.cover(car, -1, 0, hy + 0.42, 0.42, 0.42, red) -- the roundel on the bonnet nose
end }
-- small thin pieces on the nose / tail that are not lamps: badges and lettering (the build only catches the ones in the middle)
function NC.badges(car)
	local ch = car.Chassis
	local zmin, zmax = math.huge, -math.huge
	for _, p in car.Body:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.95 then local c, h = _G.CC.ext(ch, p); zmin = math.min(zmin, c.Z - h.Z); zmax = math.max(zmax, c.Z + h.Z) end end
	local SKIP = { BodyLights = true, LampGlass = true, LampCover = true, PlateRear = true, PlateRecess = true, BadgeCover = true, BodyHeadlights = true, BodyTaillights = true, BrakeLight3 = true, RearWiper = true }
	local n = 0
	for _, p in car.Body:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.95 and not SKIP[p.Name] then
			local c, h = _G.CC.ext(ch, p)
			local atEnd = c.Z > zmax - 1.2 or c.Z < zmin + 1.2
			local thin = math.min(h.X, h.Y, h.Z) < 0.075
			if atEnd and thin and math.max(h.X, h.Y) < 0.42 and math.abs(c.X) < 2.0 and c.Y > 0.2 then
				p.Transparency = 1; p:SetAttribute("BadgeHidden", true); n += 1
			end
		end
	end
	return n
end
NC.EXTRA.VosslerV5 = { finishFix = function(car, NC)
	local y = NC.lampY(car, "TailLight_Left") or 1.6
	local red = Color3.fromRGB(122, 12, 16) -- (the paint comes from the body's texture: matched by eye)
	NC.cover(car, 1, 0, y + 0.15, 0.45, 0.45, red) -- the maker's roundel on the boot
	local hy = NC.lampY(car, "Headlight_Left") or 1.3
	NC.cover(car, -1, 0, hy + 0.27, 0.4, 0.4, red) -- the roundel on the bonnet nose
end }
-- a cover at a point picked on a photo (car frame position + surface normal)
function NC.coverAt(car, p, n, w, h, colour)
	-- ("paint": the cover is painted with the body, also in the paint shop)
	return _G.RB.cover(car, Vector3.new(p[1], p[2], p[3]), Vector3.new(n[1], n[2], n[3]), w, h, colour)
end
NC.EXTRA.SakumaSTR.finishFix = function(car, NC)
	local blue = Color3.fromRGB(20, 40, 140)
	NC.coverAt(car, { 0.01, 2.22, 7.77 }, { 0, 0.12, 0.99 }, 0.62, 0.36, blue) -- maker's oval on the hatch
	NC.coverAt(car, { 1.68, 1.48, 7.65 }, { 0.18, 0.05, 0.98 }, 0.5, 0.18, blue) -- model badge
	NC.coverAt(car, { -0.94, 0.94, -8.24 }, { -0.2, 0.16, -0.97 }, 0.45, 0.2, Color3.fromRGB(28, 28, 32)) -- grille badge
end
NC.EXTRA.SakumaSTR.finishFix = function(car, NC)
	NC.coverAt(car, { 0.01, 2.22, 7.77 }, { 0, 0.12, 0.99 }, 0.62, 0.36, "paint") -- maker's oval on the hatch
	NC.coverAt(car, { 1.68, 1.48, 7.65 }, { 0.18, 0.05, 0.98 }, 0.5, 0.18, "paint") -- model badge
	NC.coverAt(car, { -0.94, 0.94, -8.24 }, { -0.2, 0.16, -0.97 }, 0.45, 0.2, Color3.fromRGB(28, 28, 32)) -- grille badge
end
NC.EXTRA.VosslerV5.finishFix = function(car, NC)
	local y = NC.lampY(car, "TailLight_Left") or 1.6
	NC.cover(car, 1, 0, y + 0.15, 0.45, 0.45, "paint") -- the maker's roundel on the boot
	local hy = NC.lampY(car, "Headlight_Left") or 1.3
	NC.cover(car, -1, 0, hy + 0.27, 0.4, 0.4, "paint") -- the roundel on the bonnet nose
end
-- wheel pieces that sit off the wheel's axle (a hub cap or calliper copied in the wrong place) poke below the tyre
function NC.wheelStrays(car)
	local ch = car.Chassis
	local hubs = {}
	for _, w in car:GetChildren() do if w:IsA("BasePart") and w.Name:match("^Wheel_%a+$") then table.insert(hubs, ch.CFrame:PointToObjectSpace(w.Position)) end end
	local R = car:GetAttribute("WheelRadius") or 1.2
	local n = 0
	for _, p in car:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "WheelRim" or p.Name == "WheelTyre") and p.Transparency < 0.95 then
			local c = ch.CFrame:PointToObjectSpace(p.Position)
			local best = math.huge
			for _, h in hubs do best = math.min(best, math.sqrt((c.Y - h.Y) ^ 2 + (c.Z - h.Z) ^ 2)) end
			if best > R * 0.5 then p.Transparency = 1; p:SetAttribute("StrayHidden", true); n += 1 end
		end
	end
	return n
end
NC.EXTRA.HanuHatch = { finishFix = function(car, NC)
	NC.coverAt(car, { 0.01, 0.40, -8.08 }, { 0, 0.45, -0.89 }, 0.62, 0.36, Color3.fromRGB(38, 38, 42)) -- maker's logo on the grille
	NC.coverAt(car, { 0.05, 1.40, 7.02 }, { 0, 0.06, 1 }, 0.55, 0.42, "paint") -- maker's logo on the hatch
end }
NC.EXTRA.AldrenEstate = { finishFix = function(car, NC)
	-- the maker's big star in the grille: a dark grille panel over it
	NC.coverAt(car, { -0.05, 0.78, -8.58 }, { 0, 0.15, -1 }, 1.05, 0.95, Color3.fromRGB(26, 26, 30))
end }
-- windscreen base of each body, measured once on exact collision shapes (the build's own rough shapes misread some)
NC.WS = {}
NC.WS.VarroSS = -3.00
NC.WS.Mimo72 = -3.00
NC.WS.Brackett = -3.00
NC.WS.FennickGT = -4.75
NC.WS.Kaito18R = -2.75
NC.WS.RaidenR4 = -3.00
NC.WS.VosslerV5 = -3.25
NC.WS.SakumaSTR = -4.00
NC.WS.Miko3 = -4.50
NC.WS.HanuHatch = -3.75
NC.WS.AldrenEstate = -3.00
NC.WS.VosslerTouring = -3.25
NC.WS.VosslerCS = -3.25
NC.WS.Kiro2 = -4.00
NC.WS.VosslerClassic = -3.25
NC.WS.PellCompact = -4.00
NC.WS.HayatoHatch = -4.00
NC.WS.VenerraGTR = -4.75
NC.WS.PipCity = -3.50
NC.WS.RaidenR5 = -3.00
NC.WS.MarlowePGTR = -5.25
NC.WS.HachiCoupe = -3.00
NC.WS.NordalEstate = -3.75
NC.WS.Durant70 = -0.75
NC.WS.SakumaRally = -4.25
NC.WS.Tinley14 = -2.25
NC.WS.Balthazar = -3.25
NC.WS.HaruPickup = -3.50
NC.WS.AldrenGX = -4.00
NC.WS.ValtierV16 = -2.50
NC.WS.Valtier57 = 0.00
NC.WS.Titanor650 = -6.50
NC.WS.Ridgerunner = -4.75
NC.WS.Morbius = -4.75
NC.WS.MesaSUV = -4.25
NC.WS.Trekker70 = -3.00
NC.WS.ArdenteF8 = -6.50
NC.WS.Grandvale = -3.0 -- (read past the roof box)
NC.EXTRA.AldrenEstate.lampOver = { LeftIn = "skip", RightIn = "skip", LeftDRL2 = "skip", RightDRL2 = "skip", HB = "skip", AL = "ind", AL2 = "ind" }
-- our high centre brake light: not when the car has its own, not when it ended up low or hidden
function NC.brake3(car)
	local b = car.Body:FindFirstChild("BrakeLight3")
	if not b then return "" end
	local ch = car.Chassis
	local own, tailY = false, -99
	for _, h in car.Lights:GetChildren() do
		for _, g in h:GetChildren() do
			if g:IsA("BasePart") and g:GetAttribute("Role") then
				if g:GetAttribute("Role") == "Brake" and g:GetAttribute("OwnLamp") then own = true end
				if h.Name:match("^TailLight_") then tailY = math.max(tailY, ch.CFrame:PointToObjectSpace(g.Position).Y) end
			end
		end
	end
	if own then b:Destroy(); return "our centre brake light removed (the car has its own)" end
	local c = ch.CFrame:PointToObjectSpace(b.Position)
	if c.Y < tailY + 0.3 then b:Destroy(); return "centre brake light removed (it sat low)" end
	local list = {}
	for _, p in car.Body:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.6 then table.insert(list, p) end end
	local q = b.CanQuery; b.CanQuery = true
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = list
	local r = workspace:Raycast(ch.CFrame:PointToWorldSpace(V(c.X, c.Y, c.Z + 6)), ch.CFrame:VectorToWorldSpace(V(0, 0, -8)), rp)
	b.CanQuery = q
	if not (r and r.Instance == b) then b:Destroy(); return "centre brake light removed (hidden)" end
	-- (pickups) nothing under or in front of it: it hangs in the air behind the bed; onto the back of the cab roof
	local under = workspace:Raycast(ch.CFrame:PointToWorldSpace(V(c.X, c.Y, c.Z - 0.15)), ch.CFrame:VectorToWorldSpace(V(0, -1.2, 0)), rp)
	local ahead = workspace:Raycast(ch.CFrame:PointToWorldSpace(V(c.X, c.Y, c.Z)), ch.CFrame:VectorToWorldSpace(V(0, 0, -1.2)), rp)
	if not under and not ahead then
		for dz = 0, 16, 0.25 do
			local z = c.Z - dz
			local hit = workspace:Raycast(ch.CFrame:PointToWorldSpace(V(0, c.Y + 4, z)), ch.CFrame:VectorToWorldSpace(V(0, -8, 0)), rp)
			if hit then
				local y = ch.CFrame:PointToObjectSpace(hit.Position).Y
				if y > c.Y - 0.6 then
					local w = {}
					for _, j in b:GetChildren() do if j:IsA("WeldConstraint") then j.Enabled = false; table.insert(w, j) end end
					b.CFrame = b.CFrame + ch.CFrame:VectorToWorldSpace(V(0, y - 0.1 - c.Y, z + 0.06 - c.Z))
					for _, j in w do j.Enabled = true end
					return "centre brake light moved onto the cab (it hung behind the bed)"
				end
			end
		end
		b:Destroy(); return "centre brake light removed (floating)"
	end
	return ""
end
-- saloons, coupes, supercars and pickups have no rear wiper
NC.EXTRA.VarroSS = NC.EXTRA.VarroSS or {}; NC.EXTRA.VarroSS.noWiper = true
NC.EXTRA.FennickGT = NC.EXTRA.FennickGT or {}; NC.EXTRA.FennickGT.noWiper = true
NC.EXTRA.RaidenR4 = NC.EXTRA.RaidenR4 or {}; NC.EXTRA.RaidenR4.noWiper = true
NC.EXTRA.VosslerV5 = NC.EXTRA.VosslerV5 or {}; NC.EXTRA.VosslerV5.noWiper = true
NC.EXTRA.VosslerCS = NC.EXTRA.VosslerCS or {}; NC.EXTRA.VosslerCS.noWiper = true
NC.EXTRA.VosslerClassic = NC.EXTRA.VosslerClassic or {}; NC.EXTRA.VosslerClassic.noWiper = true
NC.EXTRA.RaidenR5 = NC.EXTRA.RaidenR5 or {}; NC.EXTRA.RaidenR5.noWiper = true
NC.EXTRA.MarlowePGTR = NC.EXTRA.MarlowePGTR or {}; NC.EXTRA.MarlowePGTR.noWiper = true
NC.EXTRA.VenerraGTR = NC.EXTRA.VenerraGTR or {}; NC.EXTRA.VenerraGTR.noWiper = true
NC.EXTRA.Durant70 = NC.EXTRA.Durant70 or {}; NC.EXTRA.Durant70.noWiper = true
NC.EXTRA.Morbius = NC.EXTRA.Morbius or {}; NC.EXTRA.Morbius.noWiper = true
NC.EXTRA.ValtierV16 = NC.EXTRA.ValtierV16 or {}; NC.EXTRA.ValtierV16.noWiper = true
NC.EXTRA.Valtier57 = NC.EXTRA.Valtier57 or {}; NC.EXTRA.Valtier57.noWiper = true
NC.EXTRA.ArdenteXK = NC.EXTRA.ArdenteXK or {}; NC.EXTRA.ArdenteXK.noWiper = true
NC.EXTRA.ArdenteF8 = NC.EXTRA.ArdenteF8 or {}; NC.EXTRA.ArdenteF8.noWiper = true
NC.EXTRA.SakumaRally = NC.EXTRA.SakumaRally or {}; NC.EXTRA.SakumaRally.noWiper = true
NC.EXTRA.HaruPickup = NC.EXTRA.HaruPickup or {}; NC.EXTRA.HaruPickup.noWiper = true
NC.EXTRA.Ridgerunner = NC.EXTRA.Ridgerunner or {}; NC.EXTRA.Ridgerunner.noWiper = true
NC.EXTRA.Trekker70 = NC.EXTRA.Trekker70 or {}; NC.EXTRA.Trekker70.noWiper = true
NC.EXTRA.Titanor650 = NC.EXTRA.Titanor650 or {}; NC.EXTRA.Titanor650.noWiper = true
NC.EXTRA.Tinley14 = NC.EXTRA.Tinley14 or {}; NC.EXTRA.Tinley14.noWiper = true
NC.EXTRA.Balthazar = NC.EXTRA.Balthazar or {}; NC.EXTRA.Balthazar.noWiper = true
NC.EXTRA.Brackett = NC.EXTRA.Brackett or {}; NC.EXTRA.Brackett.noWiper = true
NC.EXTRA.VosslerCS = NC.EXTRA.VosslerCS or {}
NC.EXTRA.VosslerCS.noWiper = true
NC.EXTRA.VosslerCS.finishFix = function(car, NC)
	NC.coverAt(car, { 0.01, 2.10, 9.33 }, { -0.04, 0.02, 1 }, 0.42, 0.42, "paint") -- roundel on the boot
	NC.coverAt(car, { 0, 1.34, -8.18 }, { 0, 0.88, -0.48 }, 0.4, 0.4, "paint") -- roundel on the bonnet
end
NC.EXTRA.VosslerCS.finishFix = function(car, NC)
	NC.coverAt(car, { 0, 1.34, -8.18 }, { 0, 0.88, -0.48 }, 0.34, 0.34, "paint") -- roundel on the bonnet
end
NC.EXTRA.Kiro2 = { finishFix = function(car, NC)
	-- the model badges on the hatch were made as little coloured "light" pieces
	for _, p in NC.bodyParts(car, function(p, c, h) return p.Name == "BodyLights" and c.Z > 6.5 and math.max(h.X, h.Y) < 0.2 and c.Y > 1.5 end) do
		p.Transparency = 1; p:SetAttribute("BadgeHidden", true)
	end
end }
do local f = NC.EXTRA.Kiro2.finishFix
NC.EXTRA.Kiro2.finishFix = function(car, NC)
	f(car, NC)
	NC.coverAt(car, { -0.04, 0.47, -7.57 }, { 0, 0.38, -0.92 }, 0.5, 0.36, Color3.fromRGB(22, 22, 26)) -- maker's emblem in the grille
end end
function NC.lampSanity(car)
	local ch = car.Chassis
	local tailY = nil
	for _, h in car.Lights:GetChildren() do
		if h.Name:match("^TailLight_") then
			for _, g in h:GetChildren() do if g:IsA("BasePart") and g:GetAttribute("Role") == "Tail" then local y = ch.CFrame:PointToObjectSpace(g.Position).Y; tailY = tailY and math.max(tailY, y) or y end end
		end
	end
	if not tailY then return 0 end
	local n = 0
	for _, h in car.Lights:GetChildren() do
		if h.Name:match("^ReverseLight_") or h.Name:match("^Indicator_Rear") then
			local bad, keep = {}, 0
			for _, g in h:GetChildren() do
				if g:IsA("BasePart") and g:GetAttribute("Role") then
					if not g:GetAttribute("OwnLamp") and ch.CFrame:PointToObjectSpace(g.Position).Y > tailY + 0.6 then table.insert(bad, g) else keep += 1 end
				end
			end
			-- (only when something is left in that lamp: a lamp in an odd place beats no lamp)
			if keep > 0 then for _, g in bad do g:Destroy(); n += 1 end end
		end
	end
	return n
end
-- a car left with no rear indicator on a side: its tail lamp flashes amber for it (no indicator is never OK)
function NC.rearIndFallback(car)
	local n = 0
	for _, side in { "Left", "Right" } do
		local ind = car.Lights:FindFirstChild("Indicator_Rear" .. side)
		local has = false
		if ind then for _, g in ind:GetChildren() do if g:IsA("BasePart") and g:GetAttribute("Role") then has = true end end end
		if not has then
			local src
			local want = side == "Left" and -1 or 1
			for _, tail in car.Lights:GetChildren() do
				if tail.Name:match("^TailLight_") then
					for _, g in tail:GetChildren() do
						if g:IsA("BasePart") and (g:GetAttribute("Role") == "Tail" or g:GetAttribute("Role") == "Brake") then
							local x = car.Chassis.CFrame:PointToObjectSpace(g.Position).X
							if x * want > 0.6 and (not src or g.Size.Magnitude > src.Size.Magnitude) then src = g end
						end
					end
				end
			end
			if src then
				if not ind then
					ind = Instance.new("Part"); ind.Name = "Indicator_Rear" .. side; ind.Size = Vector3.new(0.2, 0.2, 0.2); ind.Transparency = 1
					ind.CanCollide = false; ind.CanQuery = false; ind.Massless = true; ind.Anchored = car.Chassis.Anchored; ind.CFrame = car.Chassis.CFrame
					ind:SetAttribute("HideAlways", true); ind.Parent = car.Lights
					local w = Instance.new("WeldConstraint"); w.Part0 = car.Chassis; w.Part1 = ind; w.Parent = ind
				end
				local g = src:Clone()
				for _, c in g:GetChildren() do if c:IsA("WeldConstraint") then c:Destroy() end end
				g.Size = src.Size * 1.01
				for _, m in g:GetChildren() do if m:IsA("SpecialMesh") then m.Scale = m.Scale * 1.01 end end
				local amber = Color3.fromRGB(255, 92, 0)
				g.Color = amber; g:SetAttribute("Role", "Ind"); g:SetAttribute("OnColor", amber); g:SetAttribute("OffColor", amber); g:SetAttribute("DimColor", amber)
				g:SetAttribute("OffTrans", 1); g:SetAttribute("DimTrans", 0.5); g:SetAttribute("OnTrans", 0.1)
				g.Transparency = 1; g.Parent = ind
				local w = Instance.new("WeldConstraint"); w.Part0 = car.Chassis; w.Part1 = g; w.Parent = g
				n += 1
			end
		end
	end
	return n
end
NC.EXTRA.VenerraGTR = { plateY = 0.85, finishFix = function(car, NC)
	-- plain white blocks the creator used as lamp bulbs / stands, visible by day
	for _, p in NC.bodyParts(car, function(p, c, h) return p.ClassName == "Part" and p.Color.R > 0.85 and p.Color.G > 0.85 and p.Color.B > 0.85 and math.abs(c.Z) > 6 end) do
		p.Transparency = 1; p:SetAttribute("BlockHidden", true)
	end
end }
NC.SPECS.VenerraGTR.attrs.SeatMinY = -1.2 -- (a low roof: the driver sits lower)
NC.EXTRA.RaidenR5 = NC.EXTRA.RaidenR5 or {}
NC.EXTRA.RaidenR5.finishFix = function(car, NC)
	for _, p in NC.bodyParts(car, function(p, c, h) return math.abs(c.X - 1.30) < 0.1 and math.abs(c.Y - 1.49) < 0.1 and c.Z > 8 and h.X < 0.3 end) do p.Transparency = 1 end -- model badge
	NC.coverAt(car, { 3.39, 0.55, -2.58 }, { 0.98, 0.13, 0.12 }, 0.8, 0.9, "paint") -- race number on the door
	NC.coverAt(car, { -3.39, 0.55, -2.58 }, { -0.98, 0.13, 0.12 }, 0.8, 0.9, "paint")
end
NC.EXTRA.MarlowePGTR = { plateY = 1.0 }
-- a lamp glow placed by hand (photo pick): a thin glowing panel on the lens
function NC.flatLamp(car, p, n, w, h, kind)
	local ch = car.Chassis
	local pos, nrm = Vector3.new(p[1], p[2], p[3]), Vector3.new(n[1], n[2], n[3]).Unit
	local f = Instance.new("Part")
	f.Name = "OwnLamp"; f.Size = Vector3.new(w, h, 0.03); f.Material = Enum.Material.Neon; f.CastShadow = false
	f.CanCollide = false; f.CanQuery = false; f.CanTouch = false; f.Massless = true; f.Anchored = ch.Anchored
	f.CFrame = ch.CFrame * CFrame.lookAt(pos + nrm * 0.03, pos + nrm * 2)
	local COL = { head = Color3.fromRGB(255, 246, 232), tail = Color3.fromRGB(255, 28, 24), ind = Color3.fromRGB(255, 92, 0), rev = Color3.fromRGB(255, 255, 255) }
	local ROLE = { head = "HeadMesh", tail = "Tail", ind = "Ind", rev = "Rev" }
	local c = COL[kind]
	f.Color = c; f.Transparency = 1
	f:SetAttribute("Role", ROLE[kind]); f:SetAttribute("OwnLamp", true); f:SetAttribute("Flat", true); f:SetAttribute("SrcName", "hand")
	f:SetAttribute("OnColor", c); f:SetAttribute("OffColor", c); f:SetAttribute("DimColor", c)
	f:SetAttribute("OffMat", "Neon"); f:SetAttribute("OffTrans", 1); f:SetAttribute("DimTrans", 0.55); f:SetAttribute("OnTrans", kind == "head" and 0.12 or 0.2)
	local side = pos.X < 0 and "Left" or "Right"
	local hname = kind == "head" and "Headlight_" .. side or kind == "tail" and "TailLight_" .. side or kind == "rev" and "ReverseLight_" .. side or ("Indicator_" .. (pos.Z < 0 and "Front" or "Rear") .. side)
	local holder = car.Lights:FindFirstChild(hname)
	f.Parent = holder or car.Lights
	local wc = Instance.new("WeldConstraint"); wc.Part0 = ch; wc.Part1 = f; wc.Parent = f
	return f
end
NC.EXTRA.MarlowePGTR.finishFix = function(car, NC)
	NC.flatLamp(car, { 2.72, 0.62, -6.8 }, { 0.3, 0.45, -0.85 }, 0.55, 0.3, "head")
	NC.flatLamp(car, { -2.72, 0.62, -6.8 }, { -0.3, 0.45, -0.85 }, 0.55, 0.3, "head")
end
NC.EXTRA.MarlowePGTR.finishFix = function(car, NC)
	-- the projector headlamps sit deep in the "eyes": a glow just in front of them; the estimated indicator boxes in the eyes go
	NC.flatLamp(car, { 2.83, 0.62, -6.88 }, { 0, 0.1, -1 }, 0.5, 0.22, "head")
	NC.flatLamp(car, { -2.83, 0.62, -6.88 }, { 0, 0.1, -1 }, 0.5, 0.22, "head")
	for _, h in car.Lights:GetChildren() do
		if h.Name:match("^Indicator_Front") then
			for _, g in h:GetChildren() do if g:IsA("BasePart") and g:GetAttribute("Role") and not g:GetAttribute("OwnLamp") then g.Size = Vector3.new(g.Size.X * 0.45, g.Size.Y * 0.45, g.Size.Z) end end
		end
	end
end
NC.EXTRA.NordalEstate = { finishFix = function(car, NC)
	NC.coverAt(car, { 0.02, 1.98, 8.85 }, { 0.02, 0.56, 0.83 }, 2.6, 0.2, "paint") -- the maker's name across the tailgate
	NC.coverAt(car, { -1.97, 1.17, 8.64 }, { 0.1, -0.2, 0.97 }, 0.55, 0.2, "paint") -- model badge
	NC.coverAt(car, { 1.86, 1.15, 8.68 }, { 0.28, -0.1, 0.95 }, 0.45, 0.2, "paint") -- engine badge
	NC.coverAt(car, { 0.02, -0.10, -8.45 }, { 0.01, -0.18, -0.98 }, 1.85, 0.42, "paint") -- the empty front plate panel
end }
NC.EXTRA.Durant70 = NC.EXTRA.Durant70 or {}; NC.EXTRA.Durant70.keepSmall = true -- (built from hundreds of small blocks)
NC.EXTRA.SakumaRally.noWiper = nil
NC.EXTRA.SakumaRally.finishFix = function(car, NC)
	NC.coverAt(car, { -1.56, 1.67, 7.70 }, { 0, 0, 1 }, 0.95, 0.18, "paint") -- maker's name
	NC.coverAt(car, { 1.62, 1.67, 7.70 }, { 0, 0, 1 }, 0.95, 0.18, "paint") -- model name
	-- the grille opening (its engine parts were badge-named and left out): a grille mesh panel
	local g = NC.coverAt(car, { 0, 1.32, -7.82 }, { 0, 0, -1 }, 2.9, 0.48, Color3.fromRGB(24, 24, 28))
	if g then g.Material = Enum.Material.DiamondPlate; g.Name = "GrillePanel" end
end
NC.EXTRA.Tinley14.finishFix = function(car, NC)
	-- brass headlamps: clear glass and a glow behind it
	for _, p in NC.bodyParts(car, function(p, c, h) return p.Name == "BodyGlass" and c.Z < -4.5 and math.max(h.X, h.Y) < 0.6 end) do
		p.Name = "LampGlass"; p.Color = Color3.fromRGB(235, 236, 230); p.Transparency = 0.55
	end
	NC.flatLamp(car, { 1.33, 1.29, -5.14 }, { 0.1, 0, -1 }, 0.42, 0.42, "head")
	NC.flatLamp(car, { -1.24, 1.30, -5.16 }, { -0.07, 0, -1 }, 0.42, 0.42, "head")
	-- the estimated lamps that floated by the axles go; small lamps on the bed corners instead
	for _, h in car.Lights:GetChildren() do
		for _, g in h:GetChildren() do
			if g:IsA("BasePart") and g:GetAttribute("Role") and not g:GetAttribute("OwnLamp") then g:Destroy() end
		end
	end
	NC.flatLamp(car, { -1.76, 1.50, 7.26 }, { 0, 0, 1 }, 0.3, 0.3, "tail")
	NC.flatLamp(car, { 1.80, 1.50, 7.26 }, { 0, 0, 1 }, 0.3, 0.3, "tail")
	NC.flatLamp(car, { -1.76, 1.12, 7.26 }, { 0, 0, 1 }, 0.24, 0.2, "ind")
	NC.flatLamp(car, { 1.80, 1.12, 7.26 }, { 0, 0, 1 }, 0.24, 0.2, "ind")
	NC.flatLamp(car, { 1.33, 0.95, -5.14 }, { 0, 0, -1 }, 0.22, 0.16, "ind")
	NC.flatLamp(car, { -1.24, 0.95, -5.16 }, { 0, 0, -1 }, 0.22, 0.16, "ind")
end
-- move the whole body (and its lamps) sideways onto the chassis centre (sources whose body is off the wheels' centre)
function NC.shiftBody(car, dx)
	local base = car.Chassis.CFrame
	local move = base:VectorToWorldSpace(V(dx, 0, 0))
	local parts = {}
	for _, f in { car:FindFirstChild("Body"), car:FindFirstChild("Lights") } do
		if f then for _, p in f:GetDescendants() do if p:IsA("BasePart") then table.insert(parts, p) end end end
	end
	local set = {}; for _, p in parts do set[p] = true end
	local ws = {}
	for _, d in car:GetDescendants() do
		if d:IsA("WeldConstraint") and d.Enabled and (set[d.Part0] or set[d.Part1]) then d.Enabled = false; table.insert(ws, d) end
	end
	for _, p in parts do p.CFrame = p.CFrame + move end
	for _, w in ws do w.Enabled = true end
	return #parts
end
-- our rear plate at a hand-picked spot (x, y, z in chassis space), facing backwards
function NC.putPlate(car, pos)
	local base = car.Chassis.CFrame
	local plate, recess = car.Body:FindFirstChild("PlateRear"), car.Body:FindFirstChild("PlateRecess")
	local old = base:ToObjectSpace(plate.CFrame)
	local flip = old.LookVector.Z > 0
	local rot = flip and CFrame.Angles(0, 0, 0) or CFrame.Angles(0, math.pi, 0)
	local p = V(pos[1], pos[2], pos[3])
	local cf = base * CFrame.lookAt(p, p + V(0, 0, 2), V(0, 1, 0))
	local function mv(q, c)
		local ws = {}
		for _, w in q:GetChildren() do if w:IsA("WeldConstraint") and w.Enabled then w.Enabled = false; table.insert(ws, w) end end
		q.CFrame = c
		for _, w in ws do w.Enabled = true end
	end
	mv(plate, cf * rot)
	if recess then mv(recess, cf * rot * CFrame.new(0, 0, flip and 0.03 or -0.03)) end
end
NC.EXTRA.Balthazar.fix = function(car) NC.shiftBody(car, -0.33) end

-- wheel sets: only round pieces (tyre, rim discs) stay on a spinning wheel; springs and shackles from the source go.
-- mirrorFrom = { from = "Wheel_RearLeft", to = "Wheel_RearRight" } copies a good wheel set onto a broken one
function NC.cleanWheels(car, mirror)
	local base = car.Chassis.CFrame
	local n = 0
	for _, p in car:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "WheelRim" or p.Name == "WheelTyre" or p.Name == "WheelTrim") then
			local s = { p.Size.X, p.Size.Y, p.Size.Z }; table.sort(s)
			if p.Transparency >= 0.99 or s[2] < 1.2 then p:Destroy(); n += 1 end
		end
	end
	for _, m in mirror or {} do
		local from, to = car:FindFirstChild(m.from), car:FindFirstChild(m.to)
		local fl = base:PointToObjectSpace(from.Position); local tl = base:PointToObjectSpace(to.Position)
		-- the broken set goes
		for _, p in car:GetChildren() do
			if p:IsA("BasePart") and (p.Name == "WheelRim" or p.Name == "WheelTyre" or p.Name == "WheelTrim") then
				local w = p:FindFirstChildWhichIsA("WeldConstraint")
				local other = w and (w.Part0 == p and w.Part1 or w.Part0)
				if other == to then p:Destroy() end
			end
		end
		for _, p in car:GetChildren() do
			if p:IsA("BasePart") and (p.Name == "WheelRim" or p.Name == "WheelTyre" or p.Name == "WheelTrim") then
				local w = p:FindFirstChildWhichIsA("WeldConstraint")
				local other = w and (w.Part0 == p and w.Part1 or w.Part0)
				if other == from then
					local c = p:Clone()
					for _, j in c:GetChildren() do if j:IsA("WeldConstraint") then j:Destroy() end end
					local rel = CFrame.new(-fl) * base:ToObjectSpace(p.CFrame)
					c.CFrame = base * CFrame.new(tl) * CFrame.Angles(0, math.pi, 0) * rel
					c.Parent = car
					local nw = Instance.new("WeldConstraint"); nw.Part0 = to; nw.Part1 = c; nw.Parent = c
				end
			end
		end
	end
	return n
end
NC.EXTRA.Balthazar.finishFix = function(car, NC)
	NC.cleanWheels(car, { { from = "Wheel_RearLeft", to = "Wheel_RearRight" } })
	-- the source's plate holder deep under the bed: hidden; our plate hangs above the tow bar at the back
	for _, p in car.Body:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "BodyTrim" then
			local c = car.Chassis.CFrame:PointToObjectSpace(p.Position)
			if math.abs(c.X) < 0.3 and math.abs(c.Y - 0.82) < 0.1 and math.abs(c.Z - 8.0) < 0.15 then p.Transparency = 1 end
		end
		if p:IsA("BasePart") and p.Transparency >= 0.99 and p.Name == "BodyTrim" then p:Destroy() end
	end
	NC.putPlate(car, { 0, 0.62, 9.88 })
end

-- for heavy bodies: our cabin's small modern extras go (vents, knobs, clips), so the car stays phone-friendly
function NC.slimInterior(car)
	local drop = { VentSlat = true, AirVent = true, ClimateKnob = true, WheelButtons = true, VisorClip = true, BeltAnchor = true, PullHandle = true, DoorPocket = true }
	local n = 0
	local int = car:FindFirstChild("Interior")
	if int then for _, p in int:GetDescendants() do if p:IsA("BasePart") and drop[p.Name] then p:Destroy(); n += 1 end end end
	for _, p in car.Body:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "BodyTrim" and math.max(p.Size.X, p.Size.Y, p.Size.Z) < 0.2 then p:Destroy(); n += 1 end
	end
	return n
end
do
	local f = NC.EXTRA.Balthazar.finishFix
	NC.EXTRA.Balthazar.finishFix = function(car, NC) f(car, NC); NC.slimInterior(car) end
end

NC.EXTRA.Cargomax = NC.EXTRA.Cargomax or {}
NC.EXTRA.Cargomax.plateY = 1.2 -- under the door handle surround
NC.EXTRA.Cargomax.finishFix = function(car, NC)
	NC.coverAt(car, { 0.02, 1.52, -9.59 }, { 0, 0.05, -1 }, 0.64, 0.3, Color3.fromRGB(56, 58, 62)) -- grille emblem
	NC.coverAt(car, { -1.97, 1.44, 10.16 }, { -0.12, 0, 0.99 }, 0.8, 0.2, "paint") -- rear door script
	NC.coverAt(car, { 3.34, 0.88, -4.2 }, { 0.99, -0.1, 0 }, 0.85, 0.2, "paint") -- side script (right)
	NC.coverAt(car, { -3.34, 0.88, -4.2 }, { -0.99, -0.1, 0 }, 0.85, 0.2, "paint") -- side script (left)
end

NC.EXTRA.Cargomax.paintColour = Color3.new(0.972549, 0.972549, 0.972549) -- the white "Color" shells, not the dark inner layer
NC.EXTRA.Cargomax.colour = Color3.new(0.972549, 0.972549, 0.972549)

do
	local f = NC.EXTRA.Cargomax.finishFix
	NC.EXTRA.Cargomax.finishFix = function(car, NC)
		f(car, NC)
		-- the tail lamps are one smoked lens over both pillars: a red lens, and our lamps on its face
		for _, p in NC.bodyParts(car, function(p, c, h) return p.Name == "BodyGlass" and c.Z > 9 and c.Y > 2.8 end) do
			p.Name = "LampGlass"; p.Color = Color3.fromRGB(150, 22, 26); p.Transparency = 0.3
		end
		for _, hn in { "TailLight_Left", "TailLight_Right", "Indicator_RearLeft", "Indicator_RearRight", "ReverseLight_Left", "ReverseLight_Right" } do
			local h = car.Lights:FindFirstChild(hn)
			if h then for _, g in h:GetChildren() do if g:IsA("BasePart") and g:GetAttribute("Role") then g:Destroy() end end end
		end
		for _, s in { -1, 1 } do
			NC.flatLamp(car, { s * 2.655, 3.85, 9.80 }, { s * 0.45, 0.2, 0.87 }, 0.3, 0.55, "tail")
			NC.flatLamp(car, { s * 2.68, 3.43, 9.89 }, { s * 0.45, 0.18, 0.88 }, 0.3, 0.24, "ind")
			NC.flatLamp(car, { s * 2.70, 3.15, 9.94 }, { s * 0.42, 0.17, 0.89 }, 0.3, 0.2, "rev")
		end
	end
end

NC.EXTRA.AldrenGX = NC.EXTRA.AldrenGX or {}
NC.EXTRA.AldrenGX.paintNamed = true -- paint = the source's "Color" shells (black trim around them is the same black)

-- turn the whole body (and its lamps) about the chassis centre (sources standing a little skew on their wheels)
function NC.yawBody(car, a)
	local base = car.Chassis.CFrame
	local rot = base * CFrame.Angles(0, a, 0) * base:Inverse()
	local parts = {}
	for _, f in { car:FindFirstChild("Body"), car:FindFirstChild("Lights") } do
		if f then for _, p in f:GetDescendants() do if p:IsA("BasePart") then table.insert(parts, p) end end end
	end
	local set = {}; for _, p in parts do set[p] = true end
	local ws = {}
	for _, d in car:GetDescendants() do
		if d:IsA("WeldConstraint") and d.Enabled and (set[d.Part0] or set[d.Part1]) then d.Enabled = false; table.insert(ws, d) end
	end
	for _, p in parts do p.CFrame = rot * p.CFrame end
	for _, w in ws do w.Enabled = true end
end
NC.EXTRA.AldrenGX.fix = function(car) NC.yawBody(car, -math.atan(0.40 / 16.75)) end

NC.EXTRA.AldrenGX.finishFix = function(car, NC)
	-- the estimated front/rear indicators landed at the back: ours go in the headlamp and tail lamp units
	for _, hn in { "Indicator_FrontLeft", "Indicator_FrontRight", "Indicator_RearLeft", "Indicator_RearRight" } do
		local h = car.Lights:FindFirstChild(hn)
		if h then for _, g in h:GetChildren() do if g:IsA("BasePart") and g:GetAttribute("Role") then g:Destroy() end end end
	end
	for _, s in { -1, 1 } do
		NC.flatLamp(car, { s * 2.70, 1.67, -7.49 }, { s * 0.63, 0.29, -0.72 }, 0.5, 0.08, "ind")
		NC.flatLamp(car, { s * 2.22, 2.27, 9.35 }, { s * 0.2, 0.1, 0.97 }, 0.55, 0.1, "ind")
	end
end

-- plain centre caps over textured rim faces (a maker's emblem printed in the middle of the wheel)
function NC.hubCaps(car, dia, colour)
	local base = car.Chassis.CFrame
	local n = 0
	for _, p in car:GetChildren() do
		if p:IsA("MeshPart") and (p.Name == "WheelRim" or p.Name == "WheelTrim") and p.TextureID ~= "" and p.Transparency < 0.5 then
			local s = { p.Size.X, p.Size.Y, p.Size.Z }; table.sort(s)
			if s[1] < 0.25 and s[2] > 1.4 then
				local w = p:FindFirstChildWhichIsA("WeldConstraint")
				local wheel = w and (w.Part0 == p and w.Part1 or w.Part0)
				local l = base:PointToObjectSpace(p.Position)
				local side = l.X >= 0 and 1 or -1
				local cap = Instance.new("Part")
				cap.Name = "WheelTrim"; cap.Shape = Enum.PartType.Cylinder
				cap.Size = Vector3.new(0.05, dia, dia); cap.Material = Enum.Material.SmoothPlastic
				cap.Color = colour or Color3.fromRGB(38, 38, 42)
				cap.CanCollide = false; cap.CanQuery = false; cap.CanTouch = false; cap.Massless = true; cap.CastShadow = false
				cap.CFrame = base * CFrame.new(l.X + side * (s[1] / 2 + 0.03), l.Y, l.Z)
				cap.Parent = car
				if wheel then local nw = Instance.new("WeldConstraint"); nw.Part0 = wheel; nw.Part1 = cap; nw.Parent = cap end
				n += 1
			end
		end
	end
	return n
end
do
	local f = NC.EXTRA.AldrenGX.finishFix
	NC.EXTRA.AldrenGX.finishFix = function(car, NC)
		f(car, NC)
		NC.hubCaps(car, 0.42)
		NC.coverAt(car, { 3.40, 1.93, -3.92 }, { 0.95, 0.31, 0 }, 0.68, 0.16, "paint") -- engine script on the wing
		NC.coverAt(car, { -3.40, 1.93, -3.92 }, { -0.95, 0.31, 0 }, 0.68, 0.16, "paint")
	end
end

NC.EXTRA.SovereignESV = NC.EXTRA.SovereignESV or {}
NC.EXTRA.SovereignESV.paintColour = Color3.fromRGB(163, 162, 165) -- textured body: the textured panels carry the paint

NC.EXTRA.SovereignESV.finishFix = function(car, NC)
	-- the tail lamp mesh is the whole tailgate (its texture draws the lamps): keep its own black, no glow over it
	for _, p in car.Body:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("LensRed") and p.Size.Magnitude > 4 then p.Color = Color3.fromRGB(17, 17, 17); p:SetAttribute("LensRed", nil) end
	end
	for _, h in car.Lights:GetChildren() do
		for _, g in h:GetChildren() do
			if g:IsA("BasePart") and g:GetAttribute("Role") then
				local src = g:GetAttribute("SrcName")
				if src == "TailLight" or src == "common_headlight_metals" or not g:GetAttribute("OwnLamp") and (h.Name == "Indicator_FrontRight" or h.Name == "Indicator_FrontLeft") then g:Destroy() end
			end
		end
	end
	-- the right side's amber DRL copy belongs to the indicator
	local hr = car.Lights:FindFirstChild("Headlight_Right")
	local drls = {}
	for _, g in hr:GetChildren() do if g:IsA("BasePart") and g:GetAttribute("Role") == "DRL" then table.insert(drls, g) end end
	if #drls > 1 then
		local g = drls[2]
		g:SetAttribute("Role", "Ind"); g.Parent = car.Lights:FindFirstChild("Indicator_FrontRight")
		local c = Color3.fromRGB(255, 92, 0)
		g.Color = c; g:SetAttribute("OnColor", c); g:SetAttribute("DimColor", c); g:SetAttribute("OffColor", c)
	end
	for _, s in { -1, 1 } do
		NC.flatLamp(car, { s * 2.47, 2.06, -8.96 }, { s * 0.47, 0.14, -0.87 }, 0.75, 0.18, "head")
	end
	NC.coverAt(car, { 0, 1.93, -9.57 }, { 0, 0.05, -1 }, 0.95, 0.45, Color3.fromRGB(44, 46, 50)) -- crest on the grille
end

do
	local f = NC.EXTRA.SovereignESV.finishFix
	NC.EXTRA.SovereignESV.finishFix = function(car, NC)
		f(car, NC)
		for _, s in { -1, 1 } do
			NC.flatLamp(car, { s * 2.93, 2.20, 10.25 }, { s * 0.3, 0.03, 0.95 }, 0.2, 0.75, "tail")
			NC.flatLamp(car, { s * 2.81, 3.35, 10.11 }, { s * 0.2, 0.5, 0.84 }, 0.18, 0.55, "tail")
		end
	end
end

do
	local f = NC.EXTRA.SovereignESV.finishFix
	NC.EXTRA.SovereignESV.finishFix = function(car, NC)
		f(car, NC)
		NC.coverAt(car, { 0, 3.06, 10.51 }, { 0, 0, 1 }, 0.6, 0.26, Color3.fromRGB(17, 17, 17)) -- crest on the tailgate
	end
end

NC.EXTRA.SovereignESV.symSides = true

NC.EXTRA.ValtierV16 = NC.EXTRA.ValtierV16 or {}
NC.EXTRA.ValtierV16.finishFix = function(car, NC)
	NC.coverAt(car, { 0.02, 0.07, -8.70 }, { 0, 0.04, -1 }, 0.44, 0.3, Color3.fromRGB(22, 22, 26)) -- maker's oval on the grille bar
	-- the horseshoe opened straight into painted ducts: a dark mesh behind it
	NC.coverAt(car, { 0, -0.3, -8.25 }, { 0, 0, -1 }, 2.4, 1.4, Color3.fromRGB(22, 22, 26))
end

do
	local f = NC.EXTRA.ValtierV16.finishFix
	NC.EXTRA.ValtierV16.finishFix = function(car, NC)
		f(car, NC)
		-- the lamp lenses came over as dark smoked glass, which swallowed the glow: clear at the front, red at the back
		for _, p in NC.bodyParts(car, function(p, c, h) return p.Name == "LampGlass" end) do
			local c = car.Chassis.CFrame:PointToObjectSpace(p.Position)
			if c.Z < 0 then p.Color = Color3.fromRGB(225, 228, 232); p.Transparency = 0.82
			else p.Color = Color3.fromRGB(110, 12, 16); p.Transparency = 0.45 end
		end
	end
end

do
	local f = NC.EXTRA.ValtierV16.finishFix
	NC.EXTRA.ValtierV16.finishFix = function(car, NC)
		f(car, NC)
		-- the slim headlamp slits: our glow along each one
		for _, s in { -1, 1 } do
			NC.flatLamp(car, { s * 2.70, 0.60, -7.17 }, { s * 0.42, 0.25, -0.87 }, 1.4, 0.13, "head")
		end
	end
end

do
	local f = NC.EXTRA.ValtierV16.finishFix
	NC.EXTRA.ValtierV16.finishFix = function(car, NC)
		f(car, NC)
		-- the thin light bar across the tail
		for _, s in { -1, 1 } do
			NC.flatLamp(car, { s * 0.7, 1.57, 7.84 }, { s * 0.15, 0.35, 0.92 }, 1.15, 0.07, "tail")
			NC.flatLamp(car, { s * 1.6, 1.57, 7.47 }, { s * 0.45, 0.35, 0.82 }, 0.95, 0.07, "tail")
			NC.flatLamp(car, { s * 2.4, 1.55, 7.02 }, { s * 0.65, 0.35, 0.67 }, 0.85, 0.07, "tail")
		end
	end
end

-- an estimated front indicator that landed at the back (or a rear one at the front) goes
function NC.endSanity(car)
	local base = car.Chassis.CFrame
	local n = 0
	for _, h in car.Lights:GetChildren() do
		local front = h.Name:match("^Indicator_Front") ~= nil
		local rear = h.Name:match("^Indicator_Rear") ~= nil
		if front or rear then
			for _, g in h:GetChildren() do
				if g:IsA("BasePart") and g:GetAttribute("Role") then
					local z = base:PointToObjectSpace(g.Position).Z
					if (front and z > 1) or (rear and z < -1) then g:Destroy(); n += 1 end
				end
			end
		end
	end
	return n
end
NC.EXTRA.Valtier57 = NC.EXTRA.Valtier57 or {}
NC.EXTRA.Valtier57.finishFix = function(car, NC)
	local base = car.Chassis.CFrame
	-- modern estimated bars across the tail go; small lamps low on the tail by the plate instead
	for _, hn in { "TailLight_Left", "TailLight_Right", "Indicator_RearLeft", "Indicator_RearRight", "ReverseLight_Left", "ReverseLight_Right" } do
		local h = car.Lights:FindFirstChild(hn)
		if h then for _, g in h:GetChildren() do if g:IsA("BasePart") and g:GetAttribute("Role") and not g:GetAttribute("OwnLamp") then g:Destroy() end end end
	end
	-- odd chrome strips mid-car that came over as headlamps
	for _, hn in { "Headlight_Left", "Headlight_Right" } do
		for _, g in car.Lights[hn]:GetChildren() do
			if g:IsA("BasePart") and math.abs(base:PointToObjectSpace(g.Position).Z) < 4 then g:Destroy() end
		end
	end
	-- the creator's tiny amber dots under the tail
	for _, p in NC.bodyParts(car, function(p, c, h) return c.Z > 8 and c.Y < -0.55 and math.max(h.X, h.Y, h.Z) < 0.12 end) do p.Transparency = 1 end
	for _, s in { -1, 1 } do
		NC.flatLamp(car, { s * 1.74, -0.18, 8.27 }, { s * 0.40, 0.05, 0.92 }, 0.3, 0.24, "tail")
		NC.flatLamp(car, { s * 1.74, -0.45, 8.25 }, { s * 0.40, -0.15, 0.90 }, 0.3, 0.14, "ind")
		NC.flatLamp(car, { s * 1.74, -0.64, 8.22 }, { s * 0.40, -0.2, 0.89 }, 0.24, 0.1, "rev")
		NC.flatLamp(car, { s * 1.38, -0.02, -6.66 }, { 0, 0.1, -1 }, 0.28, 0.12, "ind")
	end
end

NC.EXTRA.Valtier57.paintColour = Color3.fromRGB(0, 38, 60) -- the dark blue body (too dark for the automatic paint pick)
NC.EXTRA.Valtier57.colour = Color3.fromRGB(0, 38, 60)

-- tyres bigger than our wheels sink into the road: shrink each wheel's visible set about its centre to fit
function NC.fitTyres(car)
	local R = car:GetAttribute("WheelRadius")
	if not R then return 0 end
	local n = 0
	for _, w in car:GetChildren() do
		if w:IsA("BasePart") and w:FindFirstChild("Motor") then
			local set, tyreR = {}, 0
			for _, p in car:GetChildren() do
				if p:IsA("BasePart") and (p.Name == "WheelTyre" or p.Name == "WheelRim" or p.Name == "WheelTrim") then
					local wc = p:FindFirstChildWhichIsA("WeldConstraint")
					local other = wc and (wc.Part0 == p and wc.Part1 or wc.Part0)
					if other == w then
						table.insert(set, p)
						if p.Name == "WheelTyre" and p.Transparency < 0.5 then
							local s = { p.Size.X, p.Size.Y, p.Size.Z }; table.sort(s)
							tyreR = math.max(tyreR, s[3] / 2)
						end
					end
				end
			end
			if tyreR > R + 0.04 then
				local k = R / tyreR
				local c = w.Position
				for _, p in set do
					local ws = {}
					for _, j in p:GetChildren() do if j:IsA("WeldConstraint") and j.Enabled then j.Enabled = false; table.insert(ws, j) end end
					local rel = p.CFrame - p.Position
					local pos = c + (p.Position - c) * k
					p.Size = p.Size * k
					p.CFrame = rel + pos
					for _, j in ws do j.Enabled = true end
				end
				n += 1
			end
		end
	end
	return n
end
-- brake calipers and brackets carried over with a wheel set would spin with the wheel: off-axis pieces go onto the
-- strut (moves with the suspension, does not spin)
function NC.calipers(car)
	local base = car.Chassis.CFrame
	local n = 0
	for _, p in car:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "WheelRim" or p.Name == "WheelTrim") then
			local wc = p:FindFirstChildWhichIsA("WeldConstraint")
			local w = wc and (wc.Part0 == p and wc.Part1 or wc.Part0)
			local strut = w and car:FindFirstChild(w.Name .. "_Strut")
			if strut and w:FindFirstChild("Motor") then
				local d = base:VectorToObjectSpace(p.Position - w.Position)
				if math.sqrt(d.Y * d.Y + d.Z * d.Z) > 0.22 then
					wc:Destroy()
					local nw = Instance.new("WeldConstraint"); nw.Part0 = strut; nw.Part1 = p; nw.Parent = p
					p.Name = "WheelCaliper"; p.Massless = true
					n += 1
				end
			end
		end
	end
	return n
end
NC.EXTRA.ArdenteXK = NC.EXTRA.ArdenteXK or {}
NC.EXTRA.ArdenteXK.finishFix = function(car, NC)
	NC.fitTyres(car)
	for _, g in car.Lights.Headlight_Left:GetChildren() do if g:IsA("BasePart") and g:GetAttribute("SrcName") == "F" then g:Destroy() end end
	for _, s in { -1, 1 } do
		NC.flatLamp(car, { s * 2.72, 1.60, -7.30 }, { s * 0.45, 0.73, -0.51 }, 0.55, 0.11, "head")
		NC.flatLamp(car, { s * 2.88, 1.12, 7.28 }, { s * 0.5, 0.08, 0.86 }, 0.42, 0.16, "tail")
	end
	NC.coverAt(car, { -2.0, 0.31, -8.48 }, { -0.12, 0.97, -0.2 }, 0.85, 0.32, "paint") -- name on the splitter
end

-- bodies that came with no wheel meshes (only physics balls): a wheel set copied from another of our built cars,
-- scaled to this car's wheel size
function NC.borrowWheels(car, donorId)
	local donor = workspace.NewCarBuilds:FindFirstChild(donorId)
	assert(donor, "donor not built: " .. donorId)
	local base, dbase = car.Chassis.CFrame, donor.Chassis.CFrame
	local k = (car:GetAttribute("WheelRadius") or 1) / (donor:GetAttribute("WheelRadius") or 1)
	-- the car's own wheel pieces go
	for _, p in car:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "WheelTyre" or p.Name == "WheelRim" or p.Name == "WheelTrim" or p.Name == "WheelCaliper") then p:Destroy() end
	end
	local n = 0
	for _, w in car:GetChildren() do
		if w:IsA("BasePart") and w:FindFirstChild("Motor") then
			local dw = donor:FindFirstChild(w.Name)
			local wl, dl = base:PointToObjectSpace(w.Position), dbase:PointToObjectSpace(dw.Position)
			for _, p in donor:GetChildren() do
				if p:IsA("BasePart") and (p.Name == "WheelTyre" or p.Name == "WheelRim" or p.Name == "WheelTrim") and p.Transparency < 0.99 then
					local wc = p:FindFirstChildWhichIsA("WeldConstraint")
					local other = wc and (wc.Part0 == p and wc.Part1 or wc.Part0)
					if other == dw then
						local c = p:Clone()
						for _, j in c:GetChildren() do if j:IsA("WeldConstraint") then j:Destroy() end end
						local rel = dbase:ToObjectSpace(p.CFrame)
						local off = (rel.Position - dl) * k
						c.Size = c.Size * k
						c.CFrame = base * (CFrame.new(wl + off) * (rel - rel.Position))
						c.Parent = car
						local nw = Instance.new("WeldConstraint"); nw.Part0 = w; nw.Part1 = c; nw.Parent = c
						n += 1
					end
				end
			end
		end
	end
	return n
end

NC.EXTRA.Titanor650 = NC.EXTRA.Titanor650 or {}
-- the cab shell's exact collision shape has holes in the roof (rays fell through to the floor and every cabin part
-- looked "outside"): the big cab pieces keep a hull shape
NC.EXTRA.Titanor650.fix = function(car)
	local base = car.Chassis.CFrame
	for _, p in car.Body:GetDescendants() do
		if p:IsA("MeshPart") and (p.Name == "BodyPaint" or p.Name == "BodyTrim") then
			local c = base:PointToObjectSpace(p.Position)
			if p.Size.Y > 3.5 and c.Y > 3 and math.abs(c.Z + 2) < 1.5 then
				p:SetAttribute("KeepFidelity", true)
				pcall(function() p.CollisionFidelity = Enum.CollisionFidelity.Hull end)
			end
		end
	end
end

NC.EXTRA.Titanor650.fix = function(car)
	for _, p in car.Body:GetDescendants() do
		if p:IsA("MeshPart") and (p.Name == "BodyPaint" or p.Name == "BodyTrim" or p.Name == "BodyGlass") then
			local c, h = _G.CC.ext(car.Chassis, p)
			if h.Y > 0.8 and c.Y + h.Y > 5 and c.Z + h.Z > -1 and c.Z - h.Z < -1 then
				p:SetAttribute("KeepFidelity", true)
				pcall(function() p.CollisionFidelity = Enum.CollisionFidelity.Hull end)
			end
		end
	end
end
NC.EXTRA.Titanor650.finishFix = function(car, NC)
	NC.borrowWheels(car, "Ridgerunner")
end

NC.EXTRA.Titanor650.finishFix = function(car, NC)
	NC.borrowWheels(car, "Ridgerunner")
	-- the white light-bar band across the tailgate: a dark applique instead
	for _, p in NC.bodyParts(car, function(p, c, h) return c.Z > 11.5 and c.Y > 2.3 and c.Y < 3.3 and h.X > 1 and (p.Name == "BodyLights" or (p.Name == "BodyTrim" and p.Color.R > 0.9 and p.Color.G > 0.9)) end) do
		p.Name = "BodyTrim"; p.Color = Color3.fromRGB(58, 58, 62); p.Material = Enum.Material.SmoothPlastic; p.Transparency = 0
	end
	NC.coverAt(car, { 0.1, 2.09, 12.43 }, { 0, 0, 1 }, 3.0, 0.32, "paint") -- name on the tailgate
	NC.coverAt(car, { 0, 2.80, -11.16 }, { 0, 0, -1 }, 1.5, 0.7, Color3.fromRGB(205, 207, 212)) -- maker's oval on the grille
	NC.coverAt(car, { -0.05, 3.83, -10.92 }, { 0, 0.8, -0.6 }, 3.15, 0.34, Color3.fromRGB(214, 216, 220)) -- name over the grille
end

do
	local f = NC.EXTRA.Titanor650.finishFix
	NC.EXTRA.Titanor650.finishFix = function(car, NC)
		f(car, NC)
		for _, p in NC.bodyParts(car, function(p, c, h) return c.Z > 11.5 and c.Y > 2.3 and c.Y < 3.3 and h.X > 1 and p.Reflectance > 0.3 end) do
			p.Reflectance = 0.08
		end
	end
end

do
	local f = NC.EXTRA.Titanor650.finishFix
	NC.EXTRA.Titanor650.finishFix = function(car, NC)
		f(car, NC)
		local base = car.Chassis.CFrame
		for _, p in car.Body:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "BadgeCover" and base:PointToObjectSpace(p.Position).Z < -10 and base:PointToObjectSpace(p.Position).Y < 3.3 then
				p.Material = Enum.Material.Metal; p.Reflectance = 0.35; p.Color = Color3.fromRGB(150, 152, 158)
			end
		end
	end
end

NC.EXTRA.Ridgerunner = NC.EXTRA.Ridgerunner or {}
NC.EXTRA.Ridgerunner.paintColour = Color3.fromRGB(248, 248, 248) -- the white body, not the dark flares and bumpers
NC.EXTRA.Ridgerunner.colour = Color3.fromRGB(248, 248, 248)

NC.EXTRA.Ridgerunner.finishFix = function(car, NC)
	-- grille: the maker's name across the bar, odd lamp bits in the mesh
	for _, p in NC.bodyParts(car, function(p, c, h) return p.Name == "BodyLights" and c.Z < -9.2 and math.abs(c.X) < 2.2 and c.Y > 1.3 and c.Y < 2.2 end) do p.Transparency = 1 end
	local dark = Color3.fromRGB(38, 38, 41)
	NC.coverAt(car, { 0, 1.96, -9.69 }, { 0, 0.14, -0.99 }, 1.7, 0.42, dark)
	NC.coverAt(car, { 1.42, 1.95, -9.56 }, { 0.2, 0.13, -0.97 }, 1.0, 0.42, dark)
	NC.coverAt(car, { -1.42, 1.95, -9.56 }, { -0.2, 0.13, -0.97 }, 1.0, 0.42, dark)
	-- tailgate: names, oval, and the two red strips (body colour now)
	NC.coverAt(car, { -2.49, 2.27, 10.63 }, { 0, 0, 1 }, 0.8, 0.26, "paint")
	NC.coverAt(car, { 0, 2.31, 10.67 }, { 0, 0, 1 }, 0.8, 0.32, "paint")
	NC.coverAt(car, { 2.2, 2.23, 10.63 }, { 0.03, -0.03, 1 }, 1.6, 0.42, "paint")
	for _, p in NC.bodyParts(car, function(p, c, h) return p.Name == "BodyLights" and c.Z > 10 and c.Y > 1.0 and c.Y < 1.5 and h.X > 1 end) do
		p.Name = "BodyPaint"; p.Color = Color3.fromRGB(248, 248, 248); p:SetAttribute("Paint", true)
	end
end

do
	local f = NC.EXTRA.Ridgerunner.finishFix
	NC.EXTRA.Ridgerunner.finishFix = function(car, NC)
		f(car, NC)
		-- the lamps it found were grille bits, bumper strips and spots under the bed: ours on the real lamps instead
		for _, h in car.Lights:GetChildren() do
			if not h.Name:match("^Indicator_Side") and not h.Name:match("^Indicator_Front") then
				for _, g in h:GetChildren() do if g:IsA("BasePart") and g:GetAttribute("Role") then g:Destroy() end end
			end
		end
		for _, s in { -1, 1 } do
			NC.flatLamp(car, { s * 2.82, 2.13, -8.93 }, { s * 0.6, 0.18, -0.78 }, 0.8, 0.32, "head")
			NC.flatLamp(car, { s * 3.21, 2.62, 10.57 }, { s * 0.23, 0.1, 0.97 }, 0.26, 0.34, "tail")
			NC.flatLamp(car, { s * 3.23, 2.30, 10.57 }, { s * 0.23, 0, 0.97 }, 0.26, 0.2, "rev")
			NC.flatLamp(car, { s * 3.25, 2.00, 10.57 }, { s * 0.23, -0.1, 0.97 }, 0.26, 0.22, "ind")
		end
		if #car.Lights.Indicator_SideRight:GetChildren() == 0 then
			local g = NC.flatLamp(car, { 4.47, 3.37, -3.01 }, { 1, 0, 0 }, 0.3, 0.1, "ind")
			g.Parent = car.Lights.Indicator_SideRight
		end
	end
end

do
	local f = NC.EXTRA.Ridgerunner.finishFix
	NC.EXTRA.Ridgerunner.finishFix = function(car, NC)
		f(car, NC)
		for _, s in { -1, 1 } do NC.flatLamp(car, { s * 2.80, 1.66, -8.96 }, { s * 0.5, 0.35, -0.79 }, 0.5, 0.12, "ind") end
	end
end

NC.EXTRA.Morbius = NC.EXTRA.Morbius or {}
NC.EXTRA.Morbius.finishFix = function(car, NC)
	-- the lamps it found were bits by the exhaust and the engine cover: ours on the real lamp units
	for _, h in car.Lights:GetChildren() do
		if not h.Name:match("^Indicator_Side") and h.Name ~= "Headlight_Left" then
			for _, g in h:GetChildren() do if g:IsA("BasePart") and g:GetAttribute("Role") then g:Destroy() end end
		end
	end
	for _, s in { -1, 1 } do
		NC.flatLamp(car, { s * 3.08, 0.95, -6.60 }, { s * 0.25, 0.45, -0.86 }, 0.34, 0.55, "head")
		NC.flatLamp(car, { s * 3.0, 0.72, -6.80 }, { s * 0.2, 0.5, -0.84 }, 0.3, 0.13, "ind")
		NC.flatLamp(car, { s * 2.76, 1.15, 6.90 }, { s * 0.45, 0.45, 0.77 }, 1.25, 0.11, "tail")
		NC.flatLamp(car, { s * 2.72, 1.03, 6.97 }, { s * 0.45, 0.35, 0.82 }, 0.9, 0.08, "ind")
		NC.flatLamp(car, { s * 0.9, 0.51, 8.33 }, { 0, 0, 1 }, 0.35, 0.2, "rev")
	end
	NC.coverAt(car, { 1.64, 0.52, 7.84 }, { 0.1, 0.1, 0.99 }, 0.85, 0.24, Color3.fromRGB(30, 30, 33)) -- name on the tail
	NC.coverAt(car, { 0, -0.40, -8.45 }, { 0.07, 0.07, -1 }, 0.24, 0.24, Color3.fromRGB(42, 44, 50)) -- badge on the splitter
	NC.coverAt(car, { 0.01, 0.32, -7.84 }, { 0, 0.86, -0.51 }, 0.4, 0.32, "paint") -- emblem on the nose
end

NC.EXTRA.MesaSUV = NC.EXTRA.MesaSUV or {}
-- a civilian SUV: every police flasher (blue + red pairs in the fog lamps, mirrors and beside the plate) goes
NC.EXTRA.MesaSUV.fix = function(car)
	local blues = {}
	for _, p in car.Body:GetDescendants() do if p:IsA("BasePart") and p.Color.B > 0.9 and p.Color.R < 0.1 and p.Color.G < 0.1 then table.insert(blues, p.Position) end end
	for _, p in car.Body:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "BodyPaint" and p.Size.Magnitude < 1.2 then
			for _, b in blues do if (p.Position - b).Magnitude < 0.32 then p.Transparency = 1; p.CanQuery = false; p:SetAttribute("PoliceLight", true) break end end
		end
	end
end

NC.EXTRA.MesaSUV.finishFix = function(car, NC)
	NC.coverAt(car, { 0, 2.66, 9.71 }, { 0, -0.03, 1 }, 1.85, 0.2, Color3.fromRGB(28, 28, 30)) -- name on the tail lamp bar
	NC.coverAt(car, { -1.91, 1.44, 9.40 }, { -0.2, -0.11, 0.97 }, 0.55, 0.22, "paint") -- badge on the tailgate
end

NC.EXTRA.Trekker70 = NC.EXTRA.Trekker70 or {}
NC.EXTRA.Trekker70.finishFix = function(car, NC)
	-- the tall aerial, the chrome stack in the bed and the plate hanging under the bumper go
	for _, p in NC.bodyParts(car, function(p, c, h)
		return (c.Y + h.Y > 6) or (p.Reflectance > 0.9 and c.Z > 8 and c.Y > 2 and c.X > 1.1) or (c.Z > 10 and c.Y < 0.5 and math.abs(c.X - 1.38) < 0.3 and h.Z < 0.05)
	end) do p.Transparency = 1; p.CanQuery = false end
	-- lamps are drawn on the body: our glow over them
	for _, s in { -1, 1 } do
		NC.flatLamp(car, { s * 2.25, 1.43, -7.68 }, { 0, 0, -1 }, 0.62, 0.62, "head")
		NC.flatLamp(car, { s * 2.89, 1.47, -7.14 }, { s * 0.55, 0.3, -0.75 }, 0.24, 0.34, "ind")
		NC.flatLamp(car, { s * 2.37, 0.82, 9.84 }, { 0, 0, 1 }, 0.3, 0.3, "ind")
		NC.flatLamp(car, { s * 1.86, 0.82, 9.84 }, { 0, 0, 1 }, 0.62, 0.3, "tail")
		NC.flatLamp(car, { s * 1.52, 0.82, 9.84 }, { 0, 0, 1 }, 0.12, 0.3, "rev")
	end
	-- maker's names drawn on the body
	NC.coverAt(car, { -1.42, 1.63, 9.90 }, { 0, 0.03, 1 }, 0.5, 0.42, "paint")
	NC.coverAt(car, { 1.42, 1.63, 9.90 }, { 0, 0.03, 1 }, 0.5, 0.42, "paint")
	NC.coverAt(car, { -2.10, 1.49, 9.90 }, { 0, 0.03, 1 }, 0.66, 0.22, "paint")
	NC.coverAt(car, { 2.13, 1.50, 9.90 }, { 0, 0.03, 1 }, 0.52, 0.24, "paint")
	NC.coverAt(car, { -0.04, 1.46, -8.10 }, { 0, 0.07, -1 }, 0.74, 0.46, Color3.fromRGB(46, 48, 53))
	NC.coverAt(car, { 0.02, 2.40, -7.56 }, { 0, 0.06, -1 }, 0.3, 0.3, "paint") -- bonnet ornament
end

-- a round flat lamp (round headlamps): a thin disc facing along n
function NC.roundLamp(car, p, n, d, kind)
	local f = NC.flatLamp(car, p, n, d, d, kind)
	local cf = f.CFrame
	f.Shape = Enum.PartType.Cylinder
	f.Size = Vector3.new(0.03, d, d)
	local ws = {}
	for _, j in f:GetChildren() do if j:IsA("WeldConstraint") then j.Enabled = false; table.insert(ws, j) end end
	f.CFrame = cf * CFrame.Angles(0, math.pi / 2, 0)
	for _, j in ws do j.Enabled = true end
	return f
end
do
	local f = NC.EXTRA.Trekker70.finishFix
	NC.EXTRA.Trekker70.finishFix = function(car, NC)
		-- estimated lenses (they sat on the top corners of the tailgate) go before ours go on
		for _, h in car.Lights:GetChildren() do
			if not h.Name:match("^Indicator_Side") then
				for _, g in h:GetChildren() do if g:IsA("BasePart") and g:GetAttribute("Role") and not g:GetAttribute("OwnLamp") then g:Destroy() end end
			end
		end
		f(car, NC)
		-- round headlamps
		for _, g in car.Lights:GetDescendants() do
			if g:IsA("BasePart") and g:GetAttribute("Role") == "HeadMesh" and g:GetAttribute("Flat") then
				local pos, look = car.Chassis.CFrame:ToObjectSpace(g.CFrame).Position, car.Chassis.CFrame:VectorToObjectSpace(g.CFrame.LookVector)
				g:Destroy()
				NC.roundLamp(car, { pos.X, pos.Y, pos.Z - 0.03 }, { look.X, look.Y, look.Z }, 0.64, "head")
			end
		end
	end
end

NC.EXTRA.ArdenteF8 = NC.EXTRA.ArdenteF8 or {}
NC.EXTRA.ArdenteF8.finishFix = function(car, NC)
	-- the bonnet's air duct is a real hole: a dark floor in it so the cabin under the bonnet doesn't show
	local ch = car.Chassis
	local p = Instance.new("Part")
	p.Name = "BodyTrim"; p.Size = Vector3.new(2.95, 0.08, 1.95); p.Color = Color3.fromRGB(20, 20, 23); p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false; p.CanTouch = false; p.Massless = true; p.CastShadow = false; p.Anchored = ch.Anchored
	p.CFrame = ch.CFrame * CFrame.new(0, 0.74, -5.95)
	p.Parent = car.Body
	local w = Instance.new("WeldConstraint"); w.Part0 = ch; w.Part1 = p; w.Parent = p
end

do
	local f = NC.EXTRA.ArdenteF8.finishFix
	NC.EXTRA.ArdenteF8.finishFix = function(car, NC)
		f(car, NC)
		-- the left headlamp strip came over as paint: it's the lamp
		for _, p in NC.bodyParts(car, function(p, c, h) return p.Name == "BodyPaint" and c.X < -2.3 and c.X > -3.2 and math.abs(c.Y - 0.2) < 0.3 and c.Z < -7.5 and c.Z > -8.6 and h.Y < 0.2 end) do
			p.Name = "BodyLights"; p:SetAttribute("Paint", nil)
			pcall(_G.OL.fromBody, car, p, "head")
		end
		-- estimated lenses (a reversing lamp at the front) go; ours on the lamp strips
		for _, h in car.Lights:GetChildren() do
			if not h.Name:match("^Indicator_Side") then
				for _, g in h:GetChildren() do if g:IsA("BasePart") and g:GetAttribute("Role") and not g:GetAttribute("OwnLamp") then g:Destroy() end end
			end
		end
		for _, s in { -1, 1 } do
			NC.flatLamp(car, { s * 2.72, 0.24, -8.66 }, { s * 0.3, 0, -0.95 }, 0.34, 0.11, "ind")
			NC.flatLamp(car, { s * 2.6, 1.50, 7.83 }, { s * 0.4, -0.1, 0.91 }, 0.4, 0.08, "ind")
			NC.flatLamp(car, { s * 1.92, 1.49, 8.08 }, { s * 0.3, -0.1, 0.95 }, 0.26, 0.07, "rev")
		end
		NC.coverAt(car, { 0.03, 1.51, 6.85 }, { 0.14, 0.4, 0.9 }, 0.3, 0.3, "paint") -- emblem on the deck
	end
end

NC.EXTRA.Miko3 = NC.EXTRA.Miko3 or {}
-- (round 47) the original's wheels are plain balls with tyre pictures: a donor hatch's real wheel set instead;
-- the maker's badge on the grille goes
NC.EXTRA.Miko3.removeNames = { "logo(front)" }
NC.EXTRA.Miko3.finishFix = function(car, NC)
	NC.borrowWheels(car, "PellCompact")
end

NC.EXTRA.Miko3.finishFix = function(car, NC)
	NC.borrowWheels(car, "PellCompact")
	-- the maker's emblem is moulded into the grille mesh: a grille-coloured cover over it
	local c = NC.coverAt(car, { 0, 1.58, -7.35 }, { 0, 0.41, -0.91 }, 0.74, 0.44, Color3.fromRGB(17, 17, 17))
	if c then c.Material = Enum.Material.Plastic end
end

-- an oval cover (a blank badge plate) over a maker's emblem: pos/normal in chassis space, w x h studs
function NC.ovalCover(car, pos, normal, w, h, colour, mat)
	local ch = car.Chassis
	local n = Vector3.new(normal[1], normal[2], normal[3]).Unit
	local at = Vector3.new(pos[1], pos[2], pos[3]) + n * 0.06
	local p = Instance.new("Part")
	p.Name = "BadgeCover"; p.Size = Vector3.new(w, 0.05, h)
	p.CFrame = ch.CFrame * CFrame.lookAt(at, at + n) * CFrame.Angles(math.pi / 2, 0, 0)
	local m = Instance.new("SpecialMesh"); m.MeshType = Enum.MeshType.Cylinder; m.Parent = p
	p.Color = colour; p.Material = mat or Enum.Material.Plastic
	p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true; p.Anchored = ch.Anchored; p.CastShadow = false
	p.Parent = car.Body
	local wc = Instance.new("WeldConstraint"); wc.Part0 = ch; wc.Part1 = p; wc.Parent = p
	return p
end
NC.EXTRA.Miko3.finishFix = function(car, NC)
	NC.borrowWheels(car, "PellCompact")
	-- the maker's emblem is moulded into the grille mesh: a blank oval plate over it
	NC.ovalCover(car, { 0, 1.575, -7.345 }, { 0, 0.41, -0.91 }, 0.80, 0.42, Color3.fromRGB(24, 24, 26))
end

function NC.ovalCover(car, pos, normal, w, h, colour, mat)
	local ch = car.Chassis
	local n = Vector3.new(normal[1], normal[2], normal[3]).Unit
	local at = Vector3.new(pos[1], pos[2], pos[3]) + n * 0.06
	local p = Instance.new("Part")
	-- a mesh cylinder lies along X: X along the normal, Y up, Z across
	p.Name = "BadgeCover"; p.Size = Vector3.new(0.05, h, w)
	p.CFrame = ch.CFrame * CFrame.lookAt(at, at + n) * CFrame.Angles(0, math.pi / 2, 0)
	local m = Instance.new("SpecialMesh"); m.MeshType = Enum.MeshType.Cylinder; m.Parent = p
	p.Color = colour; p.Material = mat or Enum.Material.Plastic
	p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true; p.Anchored = ch.Anchored; p.CastShadow = false
	p.Parent = car.Body
	local wc = Instance.new("WeldConstraint"); wc.Part0 = ch; wc.Part1 = p; wc.Parent = p
	return p
end

NC.EXTRA.Miko3.finishFix = function(car, NC)
	NC.borrowWheels(car, "PellCompact")
	-- the maker's emblem is moulded into the grille mesh: a blank oval plate over it
	NC.ovalCover(car, { 0, 1.575, -7.345 }, { 0, 0.41, -0.91 }, 0.80, 0.42, Color3.fromRGB(24, 24, 26))
	-- the estimated indicator strips stood out of the curved lamp ends, and the headlamp mesh glow was too faint:
	-- glows drawn inside the lamps instead
	for _, h in car.Lights:GetChildren() do
		if h.Name:find("^Indicator_Front") or h.Name:find("^Indicator_Rear") then
			for _, p in h:GetChildren() do if p:IsA("BasePart") then p:Destroy() end end
		end
	end
	local hl = car.Lights:FindFirstChild("Headlight_Left")
	if hl then for _, p in hl:GetChildren() do if p:IsA("BasePart") and p:GetAttribute("Role") == "HeadMesh" then p:Destroy() end end end
	for _, s in { -1, 1 } do
		NC.roundLamp(car, { s * 2.52, 1.62, -6.15 }, { 0, 0, -1 }, 0.5, "head")
		NC.flatLamp(car, { s * 2.60, 2.13, -5.88 }, { s * 0.3, 0, -0.95 }, 0.34, 0.13, "ind")
		NC.flatLamp(car, { s * 2.56, 2.18, 6.13 }, { s * 0.6, 0.02, 0.8 }, 0.28, 0.26, "ind")
	end
end

do
	local f = NC.EXTRA.Miko3.finishFix
	NC.EXTRA.Miko3.finishFix = function(car, NC)
		f(car, NC)
		-- the lamp lenses are one smoked Glass shell: Glass hides see-through glows behind it, so it becomes plastic
		for _, p in car.Body:GetChildren() do
			if p.Name == "LampCover" then p.Material = Enum.Material.SmoothPlastic; p.Transparency = math.max(p.Transparency, 0.85) end
		end
	end
end

-- (round 47) any estimated lamp at the wrong end of the car goes: front indicators and headlamps behind the
-- middle, rear indicators, tail and reversing lamps ahead of it (hand-placed glows are left alone)
function NC.endSanity(car)
	local base = car.Chassis.CFrame
	local n = 0
	for _, h in car.Lights:GetChildren() do
		local front = h.Name:match("^Indicator_Front") ~= nil or h.Name:match("^Headlight_") ~= nil
		local rear = h.Name:match("^Indicator_Rear") ~= nil or h.Name:match("^TailLight_") ~= nil or h.Name:match("^ReverseLight_") ~= nil
		if front or rear then
			for _, g in h:GetChildren() do
				if g:IsA("BasePart") and g:GetAttribute("Role") and not g:GetAttribute("Flat") then
					local z = base:PointToObjectSpace(g.Position).Z
					if (front and z > 1) or (rear and z < -1) then g:Destroy(); n += 1 end
				end
			end
		end
	end
	return n
end

do
	local f = NC.EXTRA.HanuHatch.finishFix
	NC.EXTRA.HanuHatch.finishFix = function(car, NC)
		f(car, NC)
		-- (round 47) its tyres are split into halves (one half got lost as a stray piece) and the hub carries the
		-- maker's name: a donor hatch's whole wheel set instead
		NC.borrowWheels(car, "PellCompact")
	end
end

NC.EXTRA.VosslerV5 = NC.EXTRA.VosslerV5 or {}
do
	local f = NC.EXTRA.VosslerV5.finishFix
	NC.EXTRA.VosslerV5.finishFix = function(car, NC)
		if f then f(car, NC) end
		-- (round 47) the chrome grille surround and the exhaust tips matched the silver paint and were taken as paint:
		-- they stay chrome when the car is repainted
		local base = car.Chassis.CFrame
		for _, p in car.Body:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("Paint") then
				local c = base:PointToObjectSpace(p.Position)
				if (math.abs(c.X) < 0.3 and math.abs(c.Y - 0.91) < 0.15 and math.abs(c.Z + 8.21) < 0.2)
					or (math.abs(c.X) < 0.3 and math.abs(c.Y + 0.32) < 0.12 and math.abs(c.Z - 8.66) < 0.2 and p.Size.Y < 0.5) then
					p:SetAttribute("Paint", nil); p.Name = "BodyTrim"
					p.Material = Enum.Material.Metal; p.Reflectance = 0.3
				end
			end
		end
	end
end

function NC.spec(id)
	local s = NC.SPECS[id]
	if NC.WS and NC.WS[id] and s.windscreenZ == nil then s.windscreenZ = NC.WS[id] end
	local x = NC.EXTRA[id]
	if x then for k, v in x do s[k] = v end end
	-- (round 47) licence class and engine numbers agreed with the creator (ReplicatedStorage.CarSystem.CarTuning)
	local t = require(game:GetService("ReplicatedStorage").CarSystem.CarTuning)[id]
	if t then
		s.licenceClass = t.cls
		s.attrs = s.attrs or {}
		s.attrs.Power, s.attrs.Torque, s.attrs.DragCoef, s.attrs.MaxSpeed = t.P, t.T, t.D, t.V
		s.attrs.Horsepower, s.attrs.ZeroTo100, s.attrs.LicenceClass = t.hp, t.acc, t.cls
	end
	return s
end

function NC.source(id)
	local spec = NC.SPECS[id]
	local store = SS:FindFirstChild("CreatorCarSources")
	local old = store:FindFirstChild(id)
	if old then return old end
	local m
	for _, c in workspace.NewCarsToReview:GetChildren() do
		if c:GetAttribute("ReviewNo") == spec.reviewNo then m = c end
	end
	assert(m, "no review model for " .. id)
	local c = m:Clone()
	local CS = game:GetService("CollectionService")
	for _, d in c:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("ScreenGui") or d:IsA("Sound") or d:IsA("ProximityPrompt") or d:IsA("ClickDetector") then
			d:Destroy()
		end
	end
	for _, d in c:GetDescendants() do for _, t in CS:GetTags(d) do CS:RemoveTag(d, t) end end
	c.Name = id
	c:SetAttribute("ReviewNo", spec.reviewNo)
	c.Parent = store
	return c
end

local function wiperCheck(car, spec, notes)
	local base = car.Chassis.CFrame
	-- our rear wiper only belongs on a rear window: if something else is right behind it, it goes
	local wiper = car.Body:FindFirstChild("RearWiper")
	if wiper then
		local list = {}
		for _, p in car.Body:GetDescendants() do if p:IsA("BasePart") and p ~= wiper and p.Transparency < 0.95 then table.insert(list, p) end end
		local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = list
		local r = workspace:Raycast(wiper.Position + base.LookVector * -3, base.LookVector * 4, rp)
		if not (r and r.Instance.Name == "BodyGlass") or spec.noWiper then
			wiper:Destroy(); table.insert(notes, "rear wiper removed (no rear window there)")
		end
	end
end

local function post(car, spec)
	local ch = car.Chassis
	local notes = {}
	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "MirrorHousingAdded" or d.Name == "MirrorArmAdded") then
			if spec.chrome then d.Color = rgb(206, 208, 214); d.Material = Enum.Material.Metal; d.Reflectance = 0.25
			else d.Color = rgb(26, 26, 30) end
		end
	end
	local base = ch.CFrame
	local zmin = math.huge
	for _, p in car.Body:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.95 then
			local l, h = _G.CC.ext(ch, p)
			zmin = math.min(zmin, l.Z - h.Z)
		end
	end
	for _, p in car.Body:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.95 then
			local l, s = _G.CC.ext(ch, p)
			s = s * 2
			local w, h = s.X, s.Y
			local c = p.Color
			if math.abs(l.X) < 0.25 and l.Z < zmin + 1.6 and w > 0.8 and w < 1.8 and h > 0.25 and h < 0.8 and math.min(s.X, s.Z) < 0.45
				and (c.R + c.G + c.B) / 3 < 0.15 then
				p.Transparency = 1; p:SetAttribute("PlateBracketHidden", true)
				table.insert(notes, "front plate bracket hidden")
			end
		end
	end
	car:SetAttribute("ModelName", spec.modelName)
	if spec.offroad then car:SetAttribute("Offroad", true) end
	return table.concat(notes, ", ")
end

function NC.build(id, at)
	local RB, OL = _G.RB, _G.OL
	local spec = NC.spec(id)
	local src = NC.source(id)
	local folder = workspace:FindFirstChild("NewCarBuilds")
	local old = folder:FindFirstChild(id); if old then old:Destroy() end
	local t = os.clock()
	RB.fromSpec(spec, { cframe = at or CFrame.new(6000, 400, 6000), parent = folder })
	local car = folder:FindFirstChild(id)
	assert(car, "build failed: " .. id)
	local p = post(car, spec)
	if spec.fix then spec.fix(car, RB) end
	car:SetAttribute("BuildNotes", p)
	return car, nil, os.clock() - t
end

-- the car's own lamps, once the body has exact collision shapes (so a lamp buried behind a lens that is part of
-- a big body mesh can be told apart from one you can see: those keep the estimated lenses)
function NC.lamps(car)
	local OL = _G.OL
	local spec = NC.spec(car.Name)
	OL.useVis = true
	local rep = OL.apply(car, NC.source(car.Name), spec.lampOver)
	OL.useVis = false
	local s = "lamps: " .. table.concat(rep.found, " ") .. " | skipped: " .. table.concat(rep.skipped, " ")
	car:SetAttribute("LampNotes", s)
	return s
end
-- a plain plate over a maker's badge printed in the body's texture (found from outside: front = -1, back = 1)
function NC.cover(car, endSign, x, y, w, h, colour)
	local ch = car.Chassis
	local list = {}
	for _, p in car.Body:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.6 and p.Name ~= "LampGlass" then table.insert(list, p) end end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = list
	local r = workspace:Raycast(ch.CFrame:PointToWorldSpace(V(x, y, endSign * 20)), ch.CFrame:VectorToWorldSpace(V(0, 0, -endSign * 25)), rp)
	if not r then return nil end
	local pos = ch.CFrame:PointToObjectSpace(r.Position)
	local n = ch.CFrame:VectorToObjectSpace(r.Normal)
	-- ("paint": the cover is painted with the body, also in the paint shop)
	if colour == nil then colour = r.Instance.Color end
	return _G.RB.cover(car, pos, n, w, h, colour)
end
-- y of a lamp holder's lenses (to place covers level with the lamps)
function NC.lampY(car, holder)
	local h = car.Lights:FindFirstChild(holder)
	if not h then return nil end
	local s, n = 0, 0
	for _, g in h:GetChildren() do if g:IsA("BasePart") and g:GetAttribute("Role") then s += car.Chassis.CFrame:PointToObjectSpace(g.Position).Y; n += 1 end end
	return n > 0 and s / n or nil
end

function NC.finish(car)
	local CT = require(SS.DevTools.CabinThemes)
	local l = NC.lamps(car)
	local wn = {}
	wiperCheck(car, NC.spec(car.Name), wn)
	if #wn > 0 then l = l .. " | " .. table.concat(wn, ", ") end
	local lg = NC.lampsFromGlass(car)
	if lg ~= "" then l = l .. " | " .. lg end
	local ls = NC.lampSanity(car)
	if ls > 0 then l = l .. " | " .. ls .. " stray estimated lenses removed" end
	local rf = NC.rearIndFallback(car)
	if rf > 0 then l = l .. " | rear indicators in the tail lamps (" .. rf .. ")" end
	local b3 = NC.brake3(car)
	if b3 ~= "" then l = l .. " | " .. b3 end
	local ws = NC.wheelStrays(car)
	if ws > 0 then l = l .. " | " .. ws .. " stray wheel pieces hidden" end
	local bn = NC.badges(car)
	if bn > 0 then l = l .. " | " .. bn .. " badges hidden" end
	local pn = NC.plates(car)
	if pn ~= "" then l = l .. " | " .. pn end
	local spec = NC.spec(car.Name)
	do local n = NC.calipers(car); if n > 0 then l = l .. " | " .. n .. " calipers onto the struts" end end
	do local n = NC.endSanity(car); if n > 0 then l = l .. " | " .. n .. " lamps at the wrong end removed" end end
	if spec.finishFix then local ok, e = pcall(spec.finishFix, car, NC); if not ok then l = l .. " | FIX ERROR " .. tostring(e) end end
	local a = CT.fitShell(car)
	local b = _G.CC.trimCabin(car)
	return l .. "\nfit: " .. tostring(a) .. " | trim: " .. tostring(b)
end

-- (round 47) phone part budget: a car over 400 parts drops the pieces that can never be seen (hidden by the
-- cabin trim or as stray wheel bits). Lamps, collision boxes, seats and anything with more than welds inside stay.
function NC.dropHidden(car)
	local n = 0
	for _, p in car:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency >= 0.99 and not p:GetAttribute("Role") and not p.CanCollide
			and not p:IsA("Seat") and not p:IsA("VehicleSeat") and p.Name ~= "Chassis" and not p.Name:find("^Wheel_")
			and not p:IsDescendantOf(car.Lights) and not p.Name:find("Plate") then
			local ok = true
			for _, c in p:GetChildren() do if not c:IsA("WeldConstraint") then ok = false break end end
			if ok then p:Destroy(); n += 1 end
		end
	end
	return n
end
do
	local finish0 = NC.finish
	function NC.finish(car)
		local r = finish0(car)
		-- (round 47) a cabin that fits the car's age (no screens in old cars)
		local okE, era = pcall(function() return require(SS.DevTools.CabinEra).forCar(car) end)
		r = r .. " | cabin: " .. (okE and tostring(era) or ("ERA ERROR " .. tostring(era)))
		local count = 0
		for _, p in car:GetDescendants() do if p:IsA("BasePart") then count += 1 end end
		if count > 400 then r = r .. " | " .. NC.dropHidden(car) .. " hidden pieces dropped for phones" end
		return r
	end
end

return NC
