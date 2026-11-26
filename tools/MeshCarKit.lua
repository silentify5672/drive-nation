-- MeshCarKit (v3): turns a body made with Studio's 3D model tool into a detailed, drivable car (developer tool used by Claude).
-- The generated body must be split into parts named like "painted body panels", "window glass", "lights",
-- "black trim ...", "wheels". Steps (K.build does all of them):
--   K.make      - removes the old block body from the drivable template, sizes the body so a Roblox character fits
--                 (wide enough for the arms, roof above the head), lines its wheels up with ours, paintable panels
--   K.wheels    - our tyres + alloys (spin and steer with the real wheels)
--   K.fitLights - our lamps on the body's own light shapes (only glow when on), grille, plates, rear wiper, 3rd brake light
--   K.interior  - full cabin: dashboard with live gauges, steering wheel, pedals, seats, gear lever, handbrake,
--                 doors, mirrors (working, see CarMirrors), boot. Moving parts use Welds with a "BaseC0" value;
--                 StarterPlayerScripts.CarCabin moves them (and the driver's arms and legs) on every screen.
-- Local axes of the chassis: -Z = front, +X = right (driver sits on the right), y 0 = chassis centre, ground y = -1.8.
local K = {}
local V = Vector3.new
local rgb = Color3.fromRGB

K.SEAT_Y = 0.45     -- seat height (chassis space): high enough to see out
K.HEAD_ROOM = 4.45  -- the inside of the roof must be at least this high above the driver's seat area
K.WIDTH = 7.5       -- body width, so a seated character's arms stay inside

K.PALETTE = {
	{ "Racing Red", rgb(190, 30, 40) }, { "Arctic White", rgb(236, 238, 240) }, { "Midnight Black", rgb(24, 26, 30) },
	{ "Ocean Blue", rgb(28, 82, 168) }, { "Silver", rgb(170, 174, 182) }, { "Lime", rgb(130, 196, 50) },
	{ "Sunset Orange", rgb(236, 120, 34) }, { "Sky Blue", rgb(110, 176, 226) }, { "Royal Purple", rgb(98, 52, 150) },
	{ "Racing Green", rgb(22, 92, 58) }, { "Sunny Yellow", rgb(244, 200, 40) }, { "Candy Pink", rgb(236, 120, 170) },
}

local function role(name)
	name = name:lower()
	-- v3 bodies have their own smooth headlight and tail light pieces (switched on and off as a whole)
	if name:find("head") and name:find("light") then return "headlamp" end
	if name:find("tail") and name:find("light") then return "taillamp" end
	if name:find("paint") or name:find("body") then return "paint" end
	if name:find("glass") or name:find("window") then return "glass" end
	if name:find("light") then return "lights" end
	if name:find("wheel") or name:find("tyre") or name:find("tire") then return "wheels" end
	return "trim"
end
K.role = role

function K.paint(car, colour)
	for _, p in car:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("Paint") then p.Color = colour end
	end
	car:SetAttribute("PaintColor", colour)
end

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = a, b
	w.Parent = b
	return w
end

local function newPart(parent, name, size, cf, color, mat, cls, shape)
	local p = Instance.new(cls or "Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end

-- decorative part fixed to `to`
local function deco(parent, to, name, size, cf, color, mat, cls, shape)
	local p = newPart(parent, name, size, cf, color, mat, cls, shape)
	weld(to, p)
	return p
end
K.deco = deco

-- a part that CarCabin can move: Weld from the chassis with C0 = pivot (chassis space), part sits at pivot * offset
local function mover(parent, ch, name, size, pivot, offset, color, mat, shape)
	local base = ch.CFrame
	local p = newPart(parent, name, size, base * pivot * offset, color, mat, "Part", shape)
	local w = Instance.new("Weld")
	w.Name = "MoveWeld"
	w.Part0, w.Part1 = ch, p
	w.C0, w.C1 = pivot, offset:Inverse()
	w.Parent = p
	local bc = Instance.new("CFrameValue"); bc.Name = "BaseC0"; bc.Value = pivot; bc.Parent = p
	return p
end

local function bboxLocal(base, parts)
	local mn, mx = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, part in parts do
		local l = base:ToObjectSpace(part.CFrame)
		local s = part.Size
		for _, a in { -1, 1 } do for _, b in { -1, 1 } do for _, c in { -1, 1 } do
			local p = l:PointToWorldSpace(V(a * s.X / 2, b * s.Y / 2, c * s.Z / 2))
			mn = V(math.min(mn.X, p.X), math.min(mn.Y, p.Y), math.min(mn.Z, p.Z))
			mx = V(math.max(mx.X, p.X), math.max(mx.Y, p.Y), math.max(mx.Z, p.Z))
		end end end
	end
	return mn, mx
end
K.bboxLocal = bboxLocal

-- every body part with this name (3D-model bodies have one of each; ready-made bodies have many panels)
function K.named(body, n)
	local list = {}
	for _, c in body:GetChildren() do if c.Name == n and c:IsA("BasePart") then table.insert(list, c) end end
	return list
end

-- stretch body parts about a chassis-space point (fx, fy, fz)
local function stretch(parts, base, about, f)
	for _, d in parts do
		local l = base:ToObjectSpace(d.CFrame)
		local rot = l - l.Position
		local grow = V(0, 0, 0)
		for _, axis in { { V(1, 0, 0), f.X }, { V(0, 1, 0), f.Y }, { V(0, 0, 1), f.Z } } do
			local a = rot:VectorToObjectSpace(axis[1])
			grow += V(math.abs(a.X), math.abs(a.Y), math.abs(a.Z)) * (axis[2] - 1)
		end
		d.Size = d.Size * (V(1, 1, 1) + grow)
		local p = l.Position - about
		d.CFrame = base * CFrame.new(about + V(p.X * f.X, p.Y * f.Y, p.Z * f.Z)) * rot
	end
end

---------------------------------------------------------------- body
-- paint: a SurfaceAppearance tints the model's own (light-coloured) texture, so shut lines, shading and details stay
local function tint(p, colour)
	local sa = p:FindFirstChildOfClass("SurfaceAppearance")
	if sa then sa.Color = colour end
	-- plain panels laid over the textured body take the texture's brightness so they match
	local shade = p:GetAttribute("Shade")
	p.Color = shade and Color3.new(colour.R * shade, colour.G * shade, colour.B * shade) or colour
end
function K.paint(car, colour)
	for _, p in car:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("Paint") then tint(p, colour) end
	end
	car:SetAttribute("PaintColor", colour)
end

function K.make(body, template, name, colour)
	local car = template:Clone()
	car.Name = name or "MeshCar"
	local ch = car.Chassis
	local base = ch.CFrame
	for _, n in { "LowerBody", "Cabin", "Roof", "FrontBumper", "RearBumper", "FrontPlate", "RearPlate", "LPlate_Front", "LPlate_Rear", "SteeringWheel" } do
		local p = car:FindFirstChild(n)
		if p then p:Destroy() end
	end
	local src = body:Clone()
	local parts, all = {}, {}
	for _, d in src:GetDescendants() do
		if d:IsA("MeshPart") then
			local r = role(d.Name)
			parts[r] = parts[r] or {}
			table.insert(parts[r], d)
			table.insert(all, d)
		end
	end
	-- keep the model's own proportions: one uniform scale so its axles are as far apart as ours (8 studs)
	local pv = src:GetPivot()
	local wmn, wmx = bboxLocal(pv, parts.wheels or all)
	local wheelD = parts.wheels and (wmx.Y - wmn.Y) or 2.8
	local spacing = parts.wheels and ((wmx.Z - wmn.Z) - wheelD) or 7
	local _, bsize = src:GetBoundingBox()
	local sc = 8 / math.max(spacing, 1)
	sc = math.clamp(sc, 6.3 / bsize.X, 7.9 / bsize.X) -- not too narrow (arms) or too wide
	src:ScaleTo(src:GetScale() * sc)
	pv = src:GetPivot()
	wmn, wmx = bboxLocal(pv, parts.wheels or all)
	wheelD = parts.wheels and (wmx.Y - wmn.Y) or 2.8
	local wc = (wmn + wmx) / 2
	if not parts.wheels then wc = V(wc.X, wmn.Y + 1.4, wc.Z) end
	src:PivotTo(base * CFrame.new(0, -0.2, 0) * CFrame.new(-wc))
	-- our physical wheels take the size of the model's wheels (they fill the arches); the speedometer uses WheelRadius
	local D = math.clamp(wheelD, 2.5, 3.6)
	for _, w in car:GetChildren() do
		if w:IsA("BasePart") and w:GetAttribute("Front") ~= nil and w:FindFirstChild("Motor") then
			w.Size = V(w.Size.X, D, D)
			local hub = car:FindFirstChild(w.Name .. "_Hub")
			if hub then hub.Size = V(hub.Size.X, D * 0.5, D * 0.5) end
		end
	end
	car:SetAttribute("WheelRadius", D / 2)
	car:SetAttribute("GroundY", -0.2 - D / 2)
	local holder = Instance.new("Model")
	holder.Name = "Body"
	holder.Parent = car
	for r, list in parts do
		for _, p in list do
			if r == "wheels" then p:Destroy()
			else
				p.Anchored = false
				p.CanCollide = false
				p.CanTouch = false
				p.CanQuery = true
				p.Massless = true
				p.CastShadow = r ~= "glass"
				p.Name = r == "paint" and "BodyPaint" or r == "glass" and "BodyGlass" or r == "lights" and "BodyLights"
					or r == "headlamp" and "BodyHeadlights" or r == "taillamp" and "BodyTaillights" or "BodyTrim"
				if r == "paint" or r == "trim" then
					local tex = p.TextureID
					if tex ~= "" then
						local sa = Instance.new("SurfaceAppearance")
						sa.ColorMap = tex
						sa.AlphaMode = Enum.AlphaMode.TintMask
						sa.Parent = p
					end
					p.Material = Enum.Material.SmoothPlastic
					p:SetAttribute("Paint", true)
				elseif r == "glass" then
					p.TextureID = ""
					p.Color = rgb(60, 74, 88)
					p.Material = Enum.Material.Glass
					p.Transparency = 0.6 -- see-through both ways
					p.Reflectance = 0.03
				end
				-- both sides drawn: from inside the car you see the inside of the pillars and roof, not through them
				pcall(function() p.DoubleSided = true end)
				p.Parent = holder
				weld(ch, p)
			end
		end
	end
	src:Destroy()
	K.paint(car, colour or K.PALETTE[1][2])
	ch.Transparency = 1 -- the physics block pokes out under the bumpers
	game:GetService("CollectionService"):AddTag(car, "DetailedCar")
	return car, holder
end

---------------------------------------------------------------- our wheels: dark tyre face, 5-spoke alloy, brake disc
-- 3D-model wheels (ServerStorage.CarBodies.Wheel_Alloy10: "tyre" + "alloy rim", axle along the mesh's Z,
-- rim face on its -Z side). Welded to the real spinning wheels, so they turn and steer.
function K.meshWheels(car, template)
	local ch = car.Chassis
	local n = 0
	for _, w in car:GetChildren() do
		if w:IsA("BasePart") and w:GetAttribute("Front") ~= nil and w:FindFirstChild("Motor") then
			local D = w.Size.Y
			local side = ch.CFrame:PointToObjectSpace(w.Position).X > 0 and 1 or -1
			local axis = ch.CFrame.RightVector * side
			local src = template:Clone()
			local _, s = src:GetBoundingBox()
			src:ScaleTo(src:GetScale() * (D / math.max(s.Y, 0.1)))
			src:PivotTo(CFrame.lookAt(w.Position, w.Position + axis) * CFrame.new(0, 0, -(w.Size.X / 2 - 0.25)))
			for _, m in src:GetDescendants() do
				if m:IsA("MeshPart") then
					m.Name = m.Name:find("rim") and "WheelRim" or "WheelTyre"
					m.Anchored = false; m.CanCollide = false; m.CanTouch = false; m.CanQuery = false; m.Massless = true
					m.Parent = car
					weld(w, m)
				end
			end
			src:Destroy()
			w.Transparency = 1
			local hub = car:FindFirstChild(w.Name .. "_Hub")
			if hub then hub.Transparency = 1 end
			n += 1
		end
	end
	return n
end

function K.wheels(car)
	local ch = car.Chassis
	for _, w in car:GetChildren() do
		if w:IsA("BasePart") and w:GetAttribute("Front") ~= nil and w:FindFirstChild("Motor") then
			local D = w.Size.Y
			w.Color = rgb(26, 26, 28)
			w.Material = Enum.Material.Fabric
			local hub = car:FindFirstChild(w.Name .. "_Hub")
			if hub then hub.Transparency = 1 end
			local side = ch.CFrame:PointToObjectSpace(w.Position).X > 0 and 1 or -1
			local axis = ch.CFrame.RightVector * side
			local c = w.Position
			local half = w.Size.X / 2
			local function disc(name, d, off, color, mat, len)
				local cf = CFrame.lookAt(c + axis * off, c + axis * off + ch.CFrame.LookVector)
				return deco(car, w, name, V(len or 0.1, d, d), cf, color, mat, "Part", Enum.PartType.Cylinder)
			end
			local rimD = D * 0.66
			disc("TyreWall", D * 0.82, half - 0.02, rgb(38, 38, 40), Enum.Material.SmoothPlastic, 0.08)
			disc("Rim", rimD, half, rgb(196, 200, 206), Enum.Material.Metal, 0.1)
			disc("RimDish", rimD * 0.76, half + 0.02, rgb(56, 58, 64), Enum.Material.Metal, 0.1)
			disc("BrakeDisc", rimD * 0.72, half - 0.15, rgb(120, 120, 126), Enum.Material.Metal, 0.08)
			for k = 0, 4 do
				local a = k * (2 * math.pi / 5)
				local up = (ch.CFrame.UpVector * math.cos(a) + ch.CFrame.LookVector * math.sin(a))
				local sp = c + axis * (half + 0.06) + up * rimD * 0.22
				deco(car, w, "Spoke", V(0.14, 0.28, rimD * 0.44), CFrame.lookAt(sp, sp + up), rgb(205, 209, 215), Enum.Material.Metal)
			end
			disc("CentreCap", 0.45, half + 0.1, rgb(40, 40, 46), Enum.Material.Metal, 0.1)
		end
	end
end

---------------------------------------------------------------- lamps, grille, plates, wiper
function K.fitLights(car)
	local ch = car.Chassis
	local base = ch.CFrame
	local body = car.Body
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { body }
	local function hitZ(x, y, front)
		local dir = front and 1 or -1
		local o = base:PointToWorldSpace(V(x, y, -dir * 12))
		local r = workspace:Raycast(o, base:VectorToWorldSpace(V(0, 0, dir * 24)), rp)
		return r and base:PointToObjectSpace(r.Position), r and r.Instance
	end
	local function scan(front)
		local spots = { [-1] = {}, [1] = {} }
		for x = -3.6, 3.6, 0.25 do
			for y = -1.2, 2.8, 0.2 do
				local p, inst = hitZ(x, y, front)
				local want = front and "BodyHeadlights" or "BodyTaillights"
				if inst and (inst.Name == "BodyLights" or inst.Name == want) then table.insert(spots[x < 0 and -1 or 1], p) end
			end
		end
		local res = {}
		for side, list in spots do
			if #list > 0 then
				local sum, minX, maxX, minY, maxY = V(0, 0, 0), 1e9, -1e9, 1e9, -1e9
				for _, p in list do
					sum += p; minX = math.min(minX, p.X); maxX = math.max(maxX, p.X); minY = math.min(minY, p.Y); maxY = math.max(maxY, p.Y)
				end
				res[side] = { c = sum / #list, w = maxX - minX + 0.25, h = maxY - minY + 0.2 }
			end
		end
		return res
	end
	local fr, rr = scan(true), scan(false)
	local function place(name, size, x, y, front, color, mat, extraOut)
		local q = hitZ(x, y, front)
		if not q then return end
		return deco(body, ch, name, size, base * CFrame.new(q.X, q.Y, q.Z + (front and -1 or 1) * (0.03 + (extraOut or 0))), color, mat)
	end
	-- grille, intake, diffuser, plates
	local function plate(front, y)
		local p = place(front and "PlateFront" or "PlateRear", V(2.4, 0.5, 0.05), 0, y, front, front and rgb(245, 245, 245) or rgb(250, 210, 40), Enum.Material.SmoothPlastic, 0.03)
		if not p then return end
		local sg = Instance.new("SurfaceGui"); sg.Face = front and Enum.NormalId.Front or Enum.NormalId.Back; sg.PixelsPerStud = 60; sg.Parent = p
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = "DN24 NTN"; t.Font = Enum.Font.GothamBlack; t.TextScaled = true; t.TextColor3 = rgb(20, 20, 20); t.Parent = sg
		-- rear: plate light + recess frame
		if not front then
			deco(body, ch, "PlateRecess", V(2.7, 0.75, 0.04), p.CFrame * CFrame.new(0, 0, -0.03), rgb(20, 20, 22))
		end
	end
	plate(false, -0.2) -- rear only: no front number plate (creator, 2026-11-11)
	-- the lamps the game switches on and off
	for _, p in car.Lights:GetChildren() do
		if p:IsA("BasePart") then
			local n = p.Name
			local left = n:match("Left$") ~= nil
			local side = left and -1 or 1
			local front = (n:match("Front") or n:match("^Headlight")) ~= nil
			local spot = front and fr[side] or (not front) and rr[side]
			if n:match("Side") then
				local o = base:PointToWorldSpace(V(side * 7, 1.0, -3.2))
				local r = workspace:Raycast(o, base:VectorToWorldSpace(V(-side * 7, 0, 0)), rp)
				if r then
					local q = base:PointToObjectSpace(r.Position)
					p.Size = V(0.06, 0.12, 0.45)
					p.CFrame = base * CFrame.new(q.X + side * 0.04, q.Y, q.Z)
				end
			else
				local l = base:PointToObjectSpace(p.Position)
				local x, y, w, h = l.X, l.Y, p.Size.X, p.Size.Y
				if spot then x, y, w, h = spot.c.X, spot.c.Y, math.clamp(spot.w, 0.6, 2.2), math.clamp(spot.h, 0.18, 0.7) end
				local partW = w
				if n:match("^Indicator") then partW = w * 0.3; x = x + side * w * 0.35
				elseif n:match("^Reverse") then partW = w * 0.3; x = x - side * w * 0.3 end
				local q = hitZ(x, y, front)
				if q then
					p.Size = V(partW, h, 0.12)
					p.CFrame = base * CFrame.new(q.X, q.Y, q.Z + (front and -0.05 or 0.05))
				end
			end
			p:SetAttribute("HideWhenOff", true)
			p.Transparency = 1
		end
	end
	-- rear window: wiper and third brake light along the top
	local gmn, gmx = bboxLocal(base, { body.BodyGlass })
	local topY = gmx.Y - 0.25
	local q = hitZ(0, topY, false)
	if q then deco(body, ch, "BrakeLight3", V(1.3, 0.1, 0.06), base * CFrame.new(0, q.Y, q.Z + 0.04), rgb(160, 20, 24), Enum.Material.SmoothPlastic) end
	local wq = hitZ(0, (gmn.Y + gmx.Y) / 2 - 0.2, false)
	if wq then
		local a = V(0.2, wq.Y - 0.5, wq.Z + 0.05)
		local b = V(-1.6, wq.Y + 0.15, wq.Z + 0.05)
		deco(body, ch, "RearWiper", V(0.08, 0.06, (b - a).Magnitude), base * CFrame.lookAt(a:Lerp(b, 0.5), b), rgb(20, 20, 20))
	end
end

---------------------------------------------------------------- cabin
function K.interior(car)
	local ch = car.Chassis
	local base = ch.CFrame
	local body = car.Body
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { body }
	local gmn, gmx = bboxLocal(base, { body.BodyGlass })
	local pmn, pmx = bboxLocal(base, K.named(body, "BodyPaint"))
	local function ray(from, dir)
		local r = workspace:Raycast(base:PointToWorldSpace(from), base:VectorToWorldSpace(dir), rp)
		return r and base:PointToObjectSpace(r.Position), r
	end
	local floorY = -0.4
	-- ready-made bodies (ShellFromOutside): their collision shapes are rough on the inside, so the roof and sides
	-- are measured from outside (top surface / side surface) minus the panel thickness
	local fromOut = car:GetAttribute("ShellFromOutside") == true
	local function outerTop(x, z)
		local r = workspace:Raycast(base:PointToWorldSpace(V(x, 14, z)), base:VectorToWorldSpace(V(0, -16, 0)), rp)
		return r and base:PointToObjectSpace(r.Position).Y
	end
	-- windscreen bottom (where the bonnet meets the glass)
	local zWs = gmn.Z
	if car:GetAttribute("WindscreenZ") then
		zWs = car:GetAttribute("WindscreenZ") -- set by hand for bodies the scan reads wrongly
	else
		for z = gmn.Z, gmn.Z + 5, 0.1 do
			local p, r = ray(V(0, gmn.Y + 0.3, z), V(0, 8, 0))
			if r and r.Instance.Name == "BodyGlass" then zWs = z break end
		end
	end
	-- the driver sits about 3.4 behind it; seat height: a seated character's head top is about 3.7 above the seat,
	-- so the seat is as high as the roof allows (good view) but never so high that the head pokes through
	local SZ = car:GetAttribute("SeatZ") or math.clamp(zWs + 3.4, -1, 2) -- SeatZ: set by hand for odd cabins (mid-engine hypercars)
	local roofHit = ray(V(1.3, 0.5, SZ + 0.2), V(0, 12, 0))
	local roofIn = (roofHit and roofHit.Y or gmx.Y) - 0.1
	if fromOut then roofIn = (outerTop(1.3, SZ + 0.2) or gmx.Y) - 0.35 end
	if car:GetAttribute("RoofY") then roofIn = car:GetAttribute("RoofY") end -- open-top cars: an imagined roof line for the seat / eye height
	-- low sports bodies may set SeatMinY to sit lower (the floor drops with the seat)
	-- tall bodies (pickups) may set SeatMaxY to sit higher: the cabin floor rises with the seat
	local seatMax = math.max(K.SEAT_Y, car:GetAttribute("SeatMaxY") or K.SEAT_Y)
	local SY = math.clamp(roofIn - 3.85, car:GetAttribute("SeatMinY") or -0.25, seatMax)
	floorY = SY > K.SEAT_Y and (SY - 0.85) or math.min(floorY, SY - 0.15)
	car:SetAttribute("SeatY", SY)
	for _, sn in { "DriverSeat", "PassengerSeat" } do
		local st = car:FindFirstChild(sn)
		if st then
			local welds = {}
			for _, w in car:GetDescendants() do if w:IsA("WeldConstraint") and (w.Part0 == st or w.Part1 == st) then table.insert(welds, w); w.Enabled = false end end
			local sl = base:ToObjectSpace(st.CFrame)
			st.CFrame = base * CFrame.new(sl.X, SY, SZ) * (sl - sl.Position)
			st.Transparency = 1
			for _, w in welds do w.Enabled = true end
		end
	end
	local DX = base:ToObjectSpace(car.DriverSeat.CFrame).X
	local PX = car:FindFirstChild("PassengerSeat") and base:ToObjectSpace(car.PassengerSeat.CFrame).X or -DX
	-- shell measurements
	local roofP = ray(V(DX, 1, SZ), V(0, 12, 0))
	local roofY = (roofP and roofP.Y or gmx.Y) - 0.12
	if fromOut then roofY = (outerTop(DX, SZ) or gmx.Y) - 0.32 end
	if car:GetAttribute("RoofY") then roofY = car:GetAttribute("RoofY") end
	local belt = gmn.Y + 0.08
	local function sideIn(sx, y, z)
		if fromOut then
			local q = ray(V(sx * 12, y, z), V(-sx * 12, 0, 0))
			if q then return math.abs(q.X) - 0.4 end
		end
		local p = ray(V(0, y, z), V(sx * 12, 0, 0))
		return p and math.abs(p.X) or math.abs(sx > 0 and pmx.X or pmn.X)
	end
	local halfIn = math.min(sideIn(1, belt - 0.6, SZ), sideIn(-1, belt - 0.6, SZ)) - 0.22
	local zR = gmx.Z - 0.35
	car:SetAttribute("EyeHeight", math.min(SY + 3.05, roofY - 0.45)) -- a little below the roof line: more windscreen, less roof
	car:SetAttribute("CabinRoof", roofY)

	local inner = Instance.new("Model"); inner.Name = "Interior"; inner.Parent = car
	local C = {
		dash = rgb(34, 34, 38), dashSoft = rgb(46, 44, 46), trim = rgb(156, 158, 164), chrome = rgb(200, 204, 210),
		seat = rgb(40, 40, 46), seatInsert = rgb(70, 70, 78), stitch = rgb(150, 60, 50), carpet = rgb(30, 30, 32),
		headliner = rgb(168, 164, 158), door = rgb(52, 50, 54), black = rgb(16, 16, 18),
	}
	local F, M, S, Fa, Gl, Ne = Enum.Material.Fabric, Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Fabric, Enum.Material.Glass, Enum.Material.Neon
	local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
	local function P(name, size, l, color, mat, shape, parent) return deco(parent or inner, ch, name, size, base * l, color, mat, "Part", shape) end
	local function W(name, size, l, color, mat, parent) return deco(parent or inner, ch, name, size, base * l, color, mat, "WedgePart") end
	local function at(x, y, z) return CFrame.new(x, y, z) end
	local midZ = (zWs + zR) / 2
	local len = zR - zWs

	------------------------------------------------ lining: the generated shell is only drawn from outside
	P("Floor", V(halfIn * 2, 0.2, len + 1.5), at(0, floorY, midZ), C.carpet, Fa)
	for _, x in { DX, PX } do P("FloorMat", V(1.8, 0.04, 2.2), at(x, floorY + 0.12, SZ - 1.9), rgb(22, 22, 24), Fa) end
	P("Tunnel", V(1.0, 0.5, len), at(0, floorY + 0.3, midZ), C.carpet, Fa)
	local hz0 = zWs + 1.2
	for z = zWs, zWs + 4, 0.1 do
		local p, r = ray(V(0, roofY - 0.5, z), V(0, 4, 0))
		if r and r.Instance.Name ~= "BodyGlass" then hz0 = z + 0.15 break end
	end
	local hlHalf = math.min(sideIn(1, roofY - 0.25, SZ), sideIn(-1, roofY - 0.25, SZ)) - 0.15
	-- (rays hit the body's rough collision shape, which sits a bit outside the visible shell, so stay well inside)
	hlHalf -= 0.3
	P("Headliner", V(hlHalf * 2, 0.1, math.max(1, zR - 0.9 - hz0)), at(0, roofY - 0.22, (hz0 + zR - 0.9) / 2 + 0.15), C.headliner, S)
	P("DomeLight", V(0.8, 0.06, 0.4), at(0, roofY - 0.29, SZ - 0.2), rgb(235, 235, 225), S)
	for _, sx in { -1, 1 } do
		-- door cards: armrest, pull handle, chrome door handle, window switches, speaker, pocket
		local dz = (zWs + zR) / 2
		P("DoorCard", V(0.16, belt - floorY + 0.05, len + 0.4), at(sx * halfIn, (belt + floorY) / 2, dz), C.door, Fa)
		P("DoorTop", V(0.32, 0.12, len + 0.4), at(sx * (halfIn - 0.08), belt, dz), C.dash, S)
		P("DoorInsert", V(0.06, 0.7, len * 0.7), at(sx * (halfIn - 0.1), belt - 0.75, dz), C.seatInsert, Fa)
		P("ArmRest", V(0.4, 0.2, 2.0), at(sx * (halfIn - 0.22), belt - 0.95, SZ - 0.4), C.dashSoft, Fa)
		P("PullHandle", V(0.16, 0.14, 0.9), at(sx * (halfIn - 0.42), belt - 0.75, SZ - 0.9), C.dash, S)
		P("DoorHandle", V(0.08, 0.1, 0.45), at(sx * (halfIn - 0.11), belt - 0.38, SZ - 1.6), C.chrome, M)
		P("WindowSwitches", V(0.2, 0.06, 0.6), at(sx * (halfIn - 0.24), belt - 0.84, SZ - 0.2), C.black, S)
		P("Speaker", V(0.06, 0.75, 0.75), at(sx * (halfIn - 0.09), floorY + 0.65, SZ - 1.7), rgb(24, 24, 26), Enum.Material.DiamondPlate, CYL)
		P("DoorPocket", V(0.2, 0.3, 1.6), at(sx * (halfIn - 0.18), floorY + 0.55, SZ - 0.4), C.black, S)
		P("GrabHandle", V(0.12, 0.1, 0.8), at(sx * (hlHalf - 0.15), roofY - 0.38, SZ + 0.1), C.headliner, S)
		-- sun visors folded up flat against the headliner, right at the top of the windscreen (out of the view)
		P("SunVisor", V(1.25, 0.05, 0.5), at(sx * 0.95, roofY - 0.3, hz0 + 0.28), C.headliner, S)
		P("VisorClip", V(0.08, 0.06, 0.08), at(sx * 0.3, roofY - 0.3, hz0 + 0.1), C.trim, S)
	end
	P("RearPanel", V(halfIn * 2, belt - floorY + 0.3, 0.2), at(0, (belt + floorY) / 2 + 0.15, zR + 0.25), C.door, Fa)

	------------------------------------------------ bonnet seen from inside (painted)
	local function topAt(z, x)
		local r = workspace:Raycast(base:PointToWorldSpace(V(x or 0, 9, z)), base:VectorToWorldSpace(V(0, -14, 0)), rp)
		return r and base:PointToObjectSpace(r.Position).Y
	end
	local zA, zB = zWs - 0.25, pmn.Z + 0.9
	for _, sx in { -1, 0, 1 } do
		local x = sx * (halfIn * 0.62)
		local ya, yb = topAt(zA, x), topAt(zB, x)
		if ya and yb then
			local a, b = V(x, ya - 0.12, zA), V(x, yb - 0.12, zB)
			local bp = deco(inner, ch, "BonnetInside", V(halfIn * 0.66 + 0.1, 0.06, (b - a).Magnitude), base * CFrame.lookAt((a + b) / 2, b), body.BodyPaint.Color)
			bp:SetAttribute("Paint", true)
		end
	end

	------------------------------------------------ dashboard
	local dashTop = math.clamp(belt + 0.1, SY + 1.7, SY + 2.1)
	local dashBack = SZ - 2.6
	local dashFront = zWs - 0.1
	local dashLen = dashBack - dashFront
	P("Dashboard", V(halfIn * 2, dashTop - floorY - 0.6, dashLen), at(0, (dashTop + floorY + 0.6) / 2, (dashBack + dashFront) / 2), C.dash, S)
	P("DashTop", V(halfIn * 2, 0.1, dashLen + 0.2), at(0, dashTop, (dashBack + dashFront) / 2 - 0.1), rgb(26, 26, 30), Fa)
	P("DashLip", V(halfIn * 2 - 0.2, 0.22, 0.25), at(0, dashTop - 0.05, dashBack + 0.08), C.dashSoft, Fa)
	P("DashTrim", V(halfIn * 2 - 0.3, 0.07, 0.06), at(0, dashTop - 0.45, dashBack + 0.02), C.trim, M)
	P("LowerDash", V(halfIn * 2, 0.6, 0.8), at(0, floorY + 1.1 + (SY - 0.45), dashBack - 0.4), C.dash, S)
	-- glovebox (passenger side)
	P("Glovebox", V(1.6, 0.55, 0.05), at(PX, dashTop - 0.85, dashBack + 0.02), C.dashSoft, S)
	P("GloveHandle", V(0.4, 0.08, 0.06), at(PX, dashTop - 0.65, dashBack + 0.06), C.chrome, M)
	-- air vents with slats
	for _, vx in { -halfIn + 0.5, -0.45, 0.45, halfIn - 0.5 } do
		P("AirVent", V(0.6, 0.28, 0.05), at(vx, dashTop - 0.28, dashBack + 0.02), C.black, S)
		for k = -1, 1 do P("VentSlat", V(0.56, 0.03, 0.06), at(vx, dashTop - 0.28 + k * 0.07, dashBack + 0.03), C.trim, M) end
	end
	-- centre stack: touch screen, climate knobs, hazard button
	local stackZ = dashBack + 0.02
	local screen = P("Screen", V(1.05, 0.56, 0.05), at(0, dashTop + 0.12, dashBack + 0.3) * CFrame.Angles(math.rad(-14), 0, 0), rgb(10, 10, 12), S)
	deco(inner, ch, "ScreenFrame", V(1.15, 0.66, 0.04), screen.CFrame * CFrame.new(0, 0, -0.035), C.black, S)
	local sg = Instance.new("SurfaceGui"); sg.Name = "ScreenGui"; sg.Face = Enum.NormalId.Back; sg.PixelsPerStud = 90; sg.LightInfluence = 0; sg.Parent = screen
	local bg = Instance.new("Frame"); bg.Size = UDim2.fromScale(1, 1); bg.BackgroundColor3 = rgb(14, 30, 52); bg.BorderSizePixel = 0; bg.Parent = sg
	local function lbl(parent, txt, pos, size, col, font)
		local t = Instance.new("TextLabel"); t.BackgroundTransparency = 1; t.Position = pos; t.Size = size; t.Text = txt; t.TextScaled = true; t.Font = font or Enum.Font.GothamBold; t.TextColor3 = col or rgb(255, 255, 255); t.Parent = parent; return t
	end
	lbl(bg, "DRIVE NATION", UDim2.fromScale(0.05, 0.06), UDim2.fromScale(0.6, 0.18), rgb(255, 205, 40), Enum.Font.GothamBlack)
	local clock = lbl(bg, "12:00", UDim2.fromScale(0.68, 0.06), UDim2.fromScale(0.28, 0.18)); clock.Name = "Clock"
	lbl(bg, "\u{266B}  Drive FM  98.4", UDim2.fromScale(0.05, 0.36), UDim2.fromScale(0.9, 0.16), rgb(200, 220, 255), Enum.Font.Gotham)
	local road = lbl(bg, "", UDim2.fromScale(0.05, 0.6), UDim2.fromScale(0.9, 0.16), rgb(160, 200, 160), Enum.Font.Gotham); road.Name = "RoadName"
	local kph = lbl(bg, "0 km/h", UDim2.fromScale(0.05, 0.8), UDim2.fromScale(0.5, 0.14), rgb(255, 255, 255)); kph.Name = "ScreenSpeed"
	for i, kx in { -0.35, 0, 0.35 } do
		P("ClimateKnob", V(0.12, 0.2, 0.2), at(kx, dashTop - 0.72, stackZ + 0.03) * CFrame.Angles(0, math.pi / 2, 0), i == 2 and C.chrome or C.black, i == 2 and M or S, CYL)
	end
	local hz = P("HazardButton", V(0.22, 0.12, 0.06), at(0, dashTop - 0.48, stackZ + 0.03), rgb(200, 30, 30), S)
	hz:SetAttribute("Lamp", "Hazard")
	-- cluster (live gauges) under a hood in front of the driver
	-- the cluster sits just above the top of the steering wheel as seen from the driver's eyes
	local clZ = SZ - 2.95
	local clY = SY + 2.32
	P("ClusterHood", V(2.2, 0.1, 0.6), at(DX, clY + 0.42, clZ + 0.2), C.dashSoft, Fa)
	P("ClusterBack", V(2.2, 0.72, 0.3), at(DX, clY, clZ - 0.12), C.black, S)
	local cluster = P("ClusterFace", V(2.05, 0.66, 0.04), at(DX, clY, clZ + 0.05) * CFrame.Angles(math.rad(-8), 0, 0), C.black, S)
	K.buildGauges(cluster, car)

	------------------------------------------------ steering wheel (moves): hub pivot, rim, spokes, airbag, stalks
	local wheelPivot = CFrame.new(DX, SY + 1.72, SZ - 1.95) * CFrame.Angles(math.rad(-24), 0, 0)
	local hub = mover(inner, ch, "SteeringHub", V(0.55, 0.55, 0.2), wheelPivot, CFrame.new(), rgb(30, 30, 34), S)
	local R = 0.58
	for k = 0, 23 do
		local a = k * math.pi / 12
		local cf = hub.CFrame * CFrame.Angles(0, 0, a) * CFrame.new(0, R, 0)
		deco(inner, hub, "WheelRim", V(0.2, 0.19, 0.19), cf, rgb(24, 24, 26), Fa)
	end
	deco(inner, hub, "Airbag", V(0.48, 0.48, 0.14), hub.CFrame * CFrame.new(0, 0, 0.1) * CFrame.Angles(0, math.pi / 2, 0), rgb(36, 36, 40), S, "Part", CYL)
	deco(inner, hub, "WheelBadge", V(0.16, 0.1, 0.03), hub.CFrame * CFrame.new(0, 0, 0.18), C.chrome, M)
	for _, a in { math.pi / 2, -math.pi / 2, math.pi } do
		deco(inner, hub, "WheelSpoke", V(0.14, R - 0.2, 0.08), hub.CFrame * CFrame.Angles(0, 0, a) * CFrame.new(0, (R + 0.2) / 2, 0), rgb(40, 40, 46), S)
		deco(inner, hub, "SpokeTrim", V(0.03, R - 0.3, 0.09), hub.CFrame * CFrame.Angles(0, 0, a) * CFrame.new(0, (R + 0.2) / 2, 0.01), C.trim, M)
	end
	for _, b in { V(-0.3, -0.1, 0.12), V(0.3, -0.1, 0.12) } do deco(inner, hub, "WheelButtons", V(0.16, 0.1, 0.04), hub.CFrame * CFrame.new(b), C.black, S) end
	P("Column", V(0.3, 0.3, 0.9), wheelPivot * CFrame.new(0, 0, -0.55), C.dash, S)
	P("ColumnShroud", V(0.5, 0.36, 0.5), wheelPivot * CFrame.new(0, -0.08, -0.45), C.dashSoft, S)
	for _, sx in { -1, 1 } do P("Stalk", V(0.5, 0.05, 0.05), wheelPivot * CFrame.new(sx * 0.42, 0.02, -0.38), C.black, S) end
	-- seatbelt shown when it's on (CarCabin)
	------------------------------------------------ pedals (move): gas, brake, clutch on manual cars; footrest
	local pedalZ = SZ - 2.1
	local hingeY = floorY + 1.05
	local isManual = car:GetAttribute("Transmission") == "Manual"
	local function pedal(name, x, w, h)
		local pivot = CFrame.new(x, hingeY, pedalZ)
		local p = mover(inner, ch, name, V(w, h, 0.08), pivot, CFrame.new(0, -0.55, 0.05) * CFrame.Angles(math.rad(14), 0, 0), rgb(36, 36, 38), M)
		deco(inner, p, name .. "Arm", V(0.07, 0.6, 0.07), p.CFrame * CFrame.new(0, 0.42, -0.06), rgb(30, 30, 32), M)
		deco(inner, p, name .. "Rubber", V(w - 0.04, h - 0.04, 0.03), p.CFrame * CFrame.new(0, 0, 0.05), rgb(20, 20, 20), Enum.Material.DiamondPlate)
		return p
	end
	pedal("GasPedal", DX + 0.42, 0.28, 0.6)
	pedal("BrakePedal", DX - 0.12, 0.48, 0.38)
	if isManual then pedal("ClutchPedal", DX - 0.68, 0.4, 0.36) else P("FootRest", V(0.35, 0.5, 0.08), at(DX - 0.75, floorY + 0.4, pedalZ + 0.25) * CFrame.Angles(math.rad(35), 0, 0), C.dash, M) end
	inner:SetAttribute("PedalZ", pedalZ)

	------------------------------------------------ centre console: gear lever (moves), handbrake (moves), cupholders, armrest
	local conZ = SZ - 1.1
	P("ConsoleFront", V(0.9, 0.9, 1.0), at(0, floorY + 0.75, dashBack - 0.1), C.dash, S)
	P("Console", V(0.95, 0.7, 2.6), at(0, floorY + 0.6, conZ + 0.3), C.dash, S)
	P("ConsoleTop", V(0.95, 0.06, 2.6), at(0, floorY + 0.96, conZ + 0.3), C.dashSoft, Fa)
	P("ConsoleTrim", V(0.04, 0.05, 2.6), at(0.48, floorY + 0.9, conZ + 0.3), C.trim, M)
	P("ConsoleTrim", V(0.04, 0.05, 2.6), at(-0.48, floorY + 0.9, conZ + 0.3), C.trim, M)
	-- gear lever with a leather boot and a pattern plate
	local gearPivot = CFrame.new(0, floorY + 0.98, conZ - 0.55)
	P("GearSurround", V(0.55, 0.04, 0.55), gearPivot * CFrame.new(0, 0.01, 0), C.trim, M)
	P("GearBoot", V(0.42, 0.32, 0.42), gearPivot * CFrame.new(0, 0.12, 0), rgb(26, 26, 28), Fa)
	local lever = mover(inner, ch, "GearLever", V(0.1, 0.6, 0.1), gearPivot, CFrame.new(0, 0.32, 0), rgb(40, 40, 44), M)
	deco(inner, lever, "GearKnob", V(0.3, 0.3, 0.3), lever.CFrame * CFrame.new(0, 0.33, 0), rgb(30, 30, 32), Fa, "Part", BALL)
	deco(inner, lever, "GearKnobTop", V(0.2, 0.03, 0.2), lever.CFrame * CFrame.new(0, 0.47, 0), C.chrome, M, "Part", CYL)
	local plate = P("GearPlate", V(0.5, 0.03, 0.4), gearPivot * CFrame.new(0, 0.03, 0.42), C.black, S)
	local pg = Instance.new("SurfaceGui"); pg.Face = Enum.NormalId.Top; pg.PixelsPerStud = 120; pg.LightInfluence = 0; pg.Parent = plate
	lbl(pg, isManual and "1 3 5\nR 2 4 6" or "P R N D", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), rgb(230, 230, 230))
	-- handbrake lever next to the gear lever (passenger side of it, as in a right-hand-drive car)
	local hbPivot = CFrame.new(-0.18, floorY + 0.98, conZ + 0.2)
	local hb = mover(inner, ch, "HandbrakeLever", V(0.14, 0.12, 1.0), hbPivot, CFrame.new(0, 0.05, -0.45), rgb(30, 30, 32), Fa)
	deco(inner, hb, "HandbrakeGrip", V(0.16, 0.14, 0.4), hb.CFrame * CFrame.new(0, 0.01, -0.3), rgb(22, 22, 24), Fa)
	deco(inner, hb, "HandbrakeButton", V(0.08, 0.08, 0.08), hb.CFrame * CFrame.new(0, 0, -0.52), C.chrome, M, "Part", CYL)
	P("HandbrakeGaiter", V(0.24, 0.1, 0.5), hbPivot * CFrame.new(0, 0.03, -0.15), rgb(24, 24, 26), Fa)
	for k, cz in { 0.25, 0.6 } do
		P("CupHolder", V(0.04, 0.32, 0.32), at(0.18, floorY + 0.97, conZ + cz + 0.3) * CFrame.Angles(0, 0, math.pi / 2), C.black, S, CYL)
	end
	P("ArmRestBox", V(0.9, 0.35, 1.0), at(0, floorY + 1.15, SZ + 0.55), C.dashSoft, Fa)

	------------------------------------------------ front seats: cushion + bolsters, backrest + bolsters, headrest on posts, rails, lever
	for _, sn in { "DriverSeat", "PassengerSeat" } do
		local st = car:FindFirstChild(sn)
		if st then
			local x = base:ToObjectSpace(st.CFrame).X
			local seat = Instance.new("Model"); seat.Name = sn .. "Trim"; seat.Parent = inner
			local function sp(n, size, l, col, mat, shape) return P(n, size, l, col or C.seat, mat or Fa, shape, seat) end
			local cy = SY - 0.05
			sp("Cushion", V(1.55, 0.4, 1.9), at(x, cy, SZ - 0.15))
			sp("CushionInsert", V(1.0, 0.04, 1.6), at(x, cy + 0.21, SZ - 0.2), C.seatInsert)
			for _, sx in { -1, 1 } do
				sp("CushionBolster", V(0.3, 0.55, 1.9), at(x + sx * 0.75, cy + 0.08, SZ - 0.15))
			end
			sp("SeatBase", V(1.4, 0.35, 1.6), at(x, floorY + 0.35, SZ - 0.1), C.black, S)
			for _, sx in { -1, 1 } do sp("SeatRail", V(0.08, 0.06, 2.0), at(x + sx * 0.55, floorY + 0.15, SZ - 0.1), C.trim, M) end
			local backCF = CFrame.new(x, cy + 1.3, SZ + 0.95) * CFrame.Angles(math.rad(-14), 0, 0)
			sp("Backrest", V(1.55, 2.3, 0.42), backCF)
			sp("BackInsert", V(1.0, 1.9, 0.04), backCF * CFrame.new(0, -0.05, -0.22), C.seatInsert)
			sp("BackStitch", V(0.03, 1.9, 0.045), backCF * CFrame.new(-0.52, -0.05, -0.22), C.stitch)
			sp("BackStitch", V(0.03, 1.9, 0.045), backCF * CFrame.new(0.52, -0.05, -0.22), C.stitch)
			for _, sx in { -1, 1 } do
				sp("BackBolster", V(0.3, 1.9, 0.6), backCF * CFrame.new(sx * 0.76, -0.1, -0.08))
			end
			sp("SeatShell", V(1.5, 2.2, 0.08), backCF * CFrame.new(0, 0, 0.24), C.black, S)
			for _, sx in { -0.32, 0.32 } do sp("HeadrestPost", V(0.06, 0.4, 0.06), backCF * CFrame.new(sx, 1.32, 0.02), C.chrome, M) end
			sp("Headrest", V(1.0, 0.6, 0.38), backCF * CFrame.new(0, 1.7, 0.02))
			sp("ReclineLever", V(0.06, 0.12, 0.45), at(x + (x > 0 and 0.95 or -0.95), cy + 0.05, SZ + 0.55), C.black, S)
		end
	end
	------------------------------------------------ seatbelts (shown when worn, CarCabin) + B-pillar trims
	for _, sn in { "DriverSeat", "PassengerSeat" } do
		local st = car:FindFirstChild(sn)
		if st then
			local x = base:ToObjectSpace(st.CFrame).X
			local out = x > 0 and 1 or -1
			local a, b = V(x + out * 0.75, SY + 2.6, SZ + 0.45), V(x - out * 0.55, SY + 0.6, SZ - 0.05)
			local strap = deco(inner, ch, sn == "DriverSeat" and "SeatbeltDriver" or "SeatbeltPassenger", V(0.26, 0.04, (b - a).Magnitude), base * CFrame.lookAt((a + b) / 2, b), rgb(28, 28, 30), Fa)
			strap.Transparency = 1
			P("BeltAnchor", V(0.14, 0.3, 0.1), at(x + out * 0.75, SY + 2.7, SZ + 0.6), C.trim, M)
			P("Buckle", V(0.14, 0.24, 0.1), at(x - out * 0.85, SY + 0.35, SZ + 0.2), C.black, S)
		end
	end

	------------------------------------------------ rear bench, parcel shelf and boot
	if zR - SZ > 2.2 then
		local rz = math.min(zR - 1.2, SZ + 3.0)
		P("RearCushion", V(halfIn * 2 - 0.4, 0.45, 1.6), at(0, floorY + 0.85, rz), C.seat, Fa)
		P("RearBack", V(halfIn * 2 - 0.4, 2.0, 0.4), at(0, floorY + 2.0, rz + 0.95) * CFrame.Angles(math.rad(-12), 0, 0), C.seat, Fa)
		for _, hx in { -1.5, 0, 1.5 } do
			if math.abs(hx) < halfIn - 0.5 then P("RearHeadrest", V(0.9, 0.5, 0.32), at(hx, floorY + 3.2, rz + 1.2), C.seat, Fa) end
		end
		for _, sx in { -1, 1 } do P("RearBuckle", V(0.12, 0.2, 0.1), at(sx * 0.6, floorY + 1.15, rz + 0.45), C.black, S) end
		local shelfY = belt + 0.05
		local bz0, bz1 = rz + 1.4, pmx.Z - 0.6
		if bz1 > bz0 + 0.3 then
			P("ParcelShelf", V(halfIn * 2, 0.08, bz1 - bz0), at(0, shelfY, (bz0 + bz1) / 2), rgb(36, 36, 38), Fa)
			P("BootFloor", V(halfIn * 2, 0.15, bz1 - bz0), at(0, floorY + 0.5, (bz0 + bz1) / 2), C.carpet, Fa)
			for _, sx in { -1, 1 } do P("BootSide", V(0.12, shelfY - floorY - 0.5, bz1 - bz0), at(sx * (halfIn - 0.05), (shelfY + floorY + 0.5) / 2, (bz0 + bz1) / 2), C.carpet, Fa) end
			P("BootLight", V(0.4, 0.05, 0.2), at(0, shelfY - 0.06, (bz0 + bz1) / 2), rgb(230, 230, 220), S)
			P("RearSpeaker", V(0.05, 0.5, 0.5), at(halfIn - 0.6, shelfY + 0.05, (bz0 + bz1) / 2) * CFrame.Angles(0, 0, math.pi / 2), rgb(20, 20, 22), Enum.Material.DiamondPlate, CYL)
			P("RearSpeaker", V(0.05, 0.5, 0.5), at(-halfIn + 0.6, shelfY + 0.05, (bz0 + bz1) / 2) * CFrame.Angles(0, 0, math.pi / 2), rgb(20, 20, 22), Enum.Material.DiamondPlate, CYL)
		end
	end

	------------------------------------------------ mirrors (screens are filled in by CarMirrors on the driver's computer)
	-- high up at the top of the windscreen, where the glass meets the roof (creator: it must not block the view)
	local mirrorZ = hz0 - 0.15
	local g = ray(V(0.15, roofY - 1.2, mirrorZ), V(0, 4, 0))
	-- (rays hit the body's rough outer shape, ~0.2 outside the real glass)
	local my = (g and g.Y or roofY) - 0.36
	local rvm = P("RearViewMirror", V(0.9, 0.26, 0.09), at(0.15, my, mirrorZ) * CFrame.Angles(math.rad(-4), math.rad(-8), 0), C.black, S)
	local stemTop = (g and g.Y or roofY) - 0.26
	P("MirrorStem", V(0.06, math.max(0.12, stemTop - my), 0.06), at(0.15, (my + stemTop) / 2, mirrorZ - 0.05), C.black, S)
	P("MirrorMount", V(0.3, 0.05, 0.22), at(0.15, stemTop, mirrorZ - 0.05), C.black, S)
	local rvmGlass = deco(inner, rvm, "MirrorRear", V(0.8, 0.2, 0.02), rvm.CFrame * CFrame.new(0, 0, 0.055), rgb(150, 170, 190), S)
	rvmGlass:SetAttribute("Mirror", "Rear")
	-- side mirrors: find the model's mirror housing (the part sticking out sideways near the front of the side
	-- windows), then put the mirror glass on its back face; if there is none, add a housing of our own
	local bodyHalf = math.max(math.abs(pmn.X), math.abs(pmx.X))
	for _, sx in { -1, 1 } do
		local pts = {}
		for z = zWs - 1.0, zWs + 2.2, 0.1 do
			for y = belt - 0.4, belt + 1.0, 0.1 do
				local p, r = ray(V(sx * 8, y, z), V(-sx * 8, 0, 0))
				if p and r.Instance.Name ~= "BodyGlass" and math.abs(p.X) > halfIn + 0.55 and y > belt - 0.2 then table.insert(pts, p) end
			end
		end
		-- the mirror is the outermost blob above the belt line
		local outer = 0
		for _, p in pts do outer = math.max(outer, math.abs(p.X)) end
		local mx, my, mz, mw, mh
		local cluster = {}
		for _, p in pts do if math.abs(p.X) > outer - 0.35 then table.insert(cluster, p) end end
		if #cluster >= 3 and outer > halfIn + 0.8 then
			local sum, zmax, ymin, ymax = V(0, 0, 0), -1e9, 1e9, -1e9
			for _, p in cluster do sum += p; ymin = math.min(ymin, p.Y); ymax = math.max(ymax, p.Y) end
			local c = sum / #cluster
			-- back face of the housing: ray forwards from behind it
			local back = ray(V(c.X - sx * 0.15, c.Y, c.Z + 3), V(0, 0, -6))
			mx, my, mz = c.X - sx * 0.12, c.Y, (back and back.Z or c.Z + 0.2) + 0.03
			mh = math.clamp(ymax - ymin, 0.36, 0.48)
			mw = math.clamp(outer - (halfIn + 0.55), 0.6, 0.85)
			mx = sx * (outer - mw / 2 - 0.03)
		else
			mw, mh = 0.65, 0.42
			mx, my, mz = sx * (bodyHalf + 0.35), belt + 0.3, zWs + 0.7
			local arm = P("MirrorArm", V(0.4, 0.14, 0.25), at(sx * (bodyHalf + 0.05), belt + 0.15, zWs + 0.55), C.black, S)
			local hous = P("MirrorHousing", V(mw + 0.12, mh + 0.12, 0.38), at(mx, my, mz - 0.22), body.BodyPaint.Color, S)
			hous:SetAttribute("Paint", true)
		end
		local g = P(sx > 0 and "MirrorRight" or "MirrorLeft", V(mw, mh, 0.03), at(mx, my, mz) * CFrame.Angles(0, sx * math.rad(10), 0), rgb(150, 170, 190), S)
		g:SetAttribute("Mirror", sx > 0 and "Right" or "Left")
	end
	-- aim each mirror like a real one: half-way between "towards the driver's eyes" and "towards what it should show"
	local eye = V(DX, car:GetAttribute("EyeHeight"), SZ + 0.05)
	-- move several welded parts at once (all their welds off while moving, so none drags another)
	local function setCFs(list)
		local ws = {}
		for _, e in list do
			for _, w in e[1]:GetChildren() do if w:IsA("WeldConstraint") and w.Enabled then w.Enabled = false; table.insert(ws, w) end end
		end
		for _, e in list do e[1].CFrame = e[2] end
		for _, w in ws do w.Enabled = true end
	end
	for _, mp in inner:GetChildren() do
		local kind = mp:IsA("BasePart") and mp:GetAttribute("Mirror")
		if kind then
			local M = base:PointToObjectSpace(mp.Position)
			-- rear: straight back down the road; sides: the lane beside and behind the car
			local target = kind == "Rear" and V(0, SY + 2.0, zR + 40) or V((kind == "Right" and 1 or -1) * (bodyHalf + 2.5), SY - 1.0, zR + 30)
			local n = ((eye - M).Unit + (target - M).Unit).Unit
			local cf = base * CFrame.lookAt(M, M - n)
			if kind == "Rear" then setCFs({ { mp, cf }, { rvm, cf * CFrame.new(0, 0, -0.055) } }) else setCFs({ { mp, cf } }) end
		end
	end
	for _, m in inner:GetChildren() do
		if m:IsA("BasePart") and m:GetAttribute("Mirror") then
			-- the live picture is made by CarMirrors on the driver's screen; everyone else sees shiny glass
			m.Color = rgb(150, 175, 200); m.Material = Enum.Material.Glass; m.Reflectance = 0.4
		end
	end
	return { roofY = roofY, belt = belt, halfIn = halfIn, zWs = zWs, zR = zR, dashTop = dashTop }
end

---------------------------------------------------------------- live gauges (CarCabin fills them in)
function K.buildGauges(face, car)
	local g = Instance.new("SurfaceGui")
	g.Name = "Gauges"; g.Face = Enum.NormalId.Back; g.PixelsPerStud = 200; g.LightInfluence = 0; g.Parent = face
	local root = Instance.new("Frame"); root.Size = UDim2.fromScale(1, 1); root.BackgroundColor3 = rgb(8, 8, 10); root.BorderSizePixel = 0; root.Parent = g
	local maxSpeed = math.ceil(((car:GetAttribute("MaxSpeed") or 140) * 1.15) / 20) * 20
	local function dial(name, cx, maxV, step, label, redFrom)
		local d = Instance.new("Frame"); d.Name = name; d.AnchorPoint = Vector2.new(0.5, 0.5); d.Position = UDim2.fromScale(cx, 0.52)
		d.Size = UDim2.fromScale(0.3, 0.9); d.BackgroundColor3 = rgb(14, 14, 18); d.Parent = root
		local ar = Instance.new("UIAspectRatioConstraint"); ar.Parent = d
		local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0.5, 0); cr.Parent = d
		local st = Instance.new("UIStroke"); st.Color = rgb(200, 200, 210); st.Thickness = 2; st.Parent = d
		-- ticks and numbers from -135 to +135 degrees
		local n = math.floor(maxV / step)
		for i = 0, n do
			local v = i * step
			local a = math.rad(-135 + 270 * v / maxV)
			local hold = Instance.new("Frame"); hold.AnchorPoint = Vector2.new(0.5, 0.5); hold.Position = UDim2.fromScale(0.5, 0.5); hold.Size = UDim2.fromScale(1, 1); hold.BackgroundTransparency = 1; hold.Rotation = math.deg(a); hold.Parent = d
			local t = Instance.new("Frame"); t.AnchorPoint = Vector2.new(0.5, 0); t.Position = UDim2.fromScale(0.5, 0.03); t.Size = UDim2.fromScale(0.025, 0.09); t.BorderSizePixel = 0
			t.BackgroundColor3 = (redFrom and v >= redFrom) and rgb(230, 50, 40) or rgb(235, 235, 240); t.Parent = hold
			local num = Instance.new("TextLabel"); num.BackgroundTransparency = 1; num.AnchorPoint = Vector2.new(0.5, 0.5)
			num.Position = UDim2.fromScale(0.5 + 0.33 * math.sin(a), 0.5 - 0.33 * math.cos(a)); num.Size = UDim2.fromScale(0.2, 0.12)
			num.Text = tostring(label == "rpm" and v / 1000 or v); num.TextScaled = true; num.Font = Enum.Font.GothamBold; num.TextColor3 = rgb(230, 230, 235); num.Parent = d
		end
		local needleHold = Instance.new("Frame"); needleHold.Name = "Needle"; needleHold.AnchorPoint = Vector2.new(0.5, 0.5); needleHold.Position = UDim2.fromScale(0.5, 0.5)
		needleHold.Size = UDim2.fromScale(1, 1); needleHold.BackgroundTransparency = 1; needleHold.Rotation = -135; needleHold.Parent = d
		local nd = Instance.new("Frame"); nd.AnchorPoint = Vector2.new(0.5, 1); nd.Position = UDim2.fromScale(0.5, 0.5); nd.Size = UDim2.fromScale(0.03, 0.42); nd.BorderSizePixel = 0; nd.BackgroundColor3 = rgb(255, 80, 30); nd.Parent = needleHold
		local cap = Instance.new("Frame"); cap.AnchorPoint = Vector2.new(0.5, 0.5); cap.Position = UDim2.fromScale(0.5, 0.5); cap.Size = UDim2.fromScale(0.12, 0.12); cap.BackgroundColor3 = rgb(40, 40, 44); cap.Parent = d
		local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0.5, 0); cc.Parent = cap
		local unit = Instance.new("TextLabel"); unit.BackgroundTransparency = 1; unit.AnchorPoint = Vector2.new(0.5, 0.5); unit.Position = UDim2.fromScale(0.5, 0.75); unit.Size = UDim2.fromScale(0.4, 0.09)
		unit.Text = label == "rpm" and "x1000 rpm" or "km/h"; unit.TextScaled = true; unit.Font = Enum.Font.Gotham; unit.TextColor3 = rgb(170, 170, 180); unit.Parent = d
		d:SetAttribute("Max", maxV)
		return d
	end
	local redline = car:GetAttribute("Redline") or 6500
	dial("Speed", 0.2, maxSpeed, maxSpeed > 200 and 40 or 20, "kmh")
	dial("Rev", 0.8, math.ceil((redline + 1000) / 1000) * 1000, 1000, "rpm", redline)
	-- middle screen: digital speed, gear, warning lights
	local mid = Instance.new("Frame"); mid.Name = "Middle"; mid.AnchorPoint = Vector2.new(0.5, 0.5); mid.Position = UDim2.fromScale(0.5, 0.5); mid.Size = UDim2.fromScale(0.32, 0.85); mid.BackgroundColor3 = rgb(16, 22, 32); mid.Parent = root
	local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0.08, 0); mc.Parent = mid
	local function t(name, txt, y, h, col, font)
		local l = Instance.new("TextLabel"); l.Name = name; l.BackgroundTransparency = 1; l.Position = UDim2.fromScale(0.05, y); l.Size = UDim2.fromScale(0.9, h); l.Text = txt; l.TextScaled = true; l.Font = font or Enum.Font.GothamBlack; l.TextColor3 = col; l.Parent = mid
		return l
	end
	t("DigitalSpeed", "0", 0.08, 0.36, rgb(255, 255, 255))
	t("Unit", "km/h", 0.42, 0.1, rgb(160, 170, 190), Enum.Font.Gotham)
	t("Gear", "P", 0.55, 0.25, rgb(255, 205, 40))
	local icons = Instance.new("Frame"); icons.Name = "Icons"; icons.BackgroundTransparency = 1; icons.Position = UDim2.fromScale(0.04, 0.82); icons.Size = UDim2.fromScale(0.92, 0.15); icons.Parent = mid
	local list = Instance.new("UIListLayout"); list.FillDirection = Enum.FillDirection.Horizontal; list.HorizontalAlignment = Enum.HorizontalAlignment.Center; list.Padding = UDim.new(0.04, 0); list.Parent = icons
	for _, ic in { { "Left", "\u{25C0}", rgb(60, 220, 80) }, { "Handbrake", "(P)", rgb(240, 60, 50) }, { "Belt", "BELT", rgb(240, 60, 50) }, { "Engine", "ENG", rgb(255, 170, 30) }, { "Right", "\u{25B6}", rgb(60, 220, 80) } } do
		local l = Instance.new("TextLabel"); l.Name = ic[1]; l.BackgroundTransparency = 1; l.Size = UDim2.fromScale(0.16, 1); l.Text = ic[2]; l.TextScaled = true; l.Font = Enum.Font.GothamBold; l.TextColor3 = ic[3]; l.TextTransparency = 0.85; l.Parent = icons
	end
	return g
end

---------------------------------------------------------------- real lamps on the body's own light shapes
-- CarSurfaceMap reads the body's real mesh + texture, so every lamp is built exactly on the light shape painted
-- on the car: thin "lens" strips that follow the surface. The game's lamp parts (car.Lights) become invisible
-- holders; their lens children glow (CarServer.setLamp). Lens attribute Role:
--   Lamp (on/off) - Tail (dim with headlights, bright when braking) - Brake (only braking) - Reflector (dim with headlights)
--   Low / High (headlights dipped / main beam) - DRL (daytime running light, engine on) - Plate (plate light)
local NEON = Enum.Material.Neon
local LENS = {
	HeadLow = { off = rgb(206, 212, 222), on = rgb(255, 250, 232), refl = 0.35 },
	HeadDRL = { off = rgb(176, 182, 192), on = rgb(235, 245, 255), refl = 0.3 },
	IndFront = { off = rgb(214, 188, 146), on = rgb(255, 96, 0), refl = 0.3 },
	Projector = { off = rgb(150, 156, 168), on = rgb(255, 252, 240), refl = 0.5 },
	Tail = { off = rgb(84, 8, 12), on = rgb(255, 28, 28), dim = rgb(150, 8, 10), refl = 0.04 },
	IndRear = { off = rgb(92, 30, 16), on = rgb(255, 92, 0), refl = 0.04 },
	Reverse = { off = rgb(150, 146, 150), on = rgb(255, 255, 255), refl = 0.08 },
	Reflector = { off = rgb(104, 12, 16), on = rgb(150, 8, 10), dim = rgb(150, 8, 10), refl = 0.06 },
}

local function lensPart(parent, ch, name, size, cf, kind, role)
	local L = LENS[kind]
	local p = deco(parent, ch, name, size, cf, L.off, Enum.Material.SmoothPlastic)
	p.Reflectance = L.refl
	p:SetAttribute("Role", role)
	p:SetAttribute("OffColor", L.off)
	p:SetAttribute("OnColor", L.on)
	if L.dim then p:SetAttribute("DimColor", L.dim) end
	p:SetAttribute("Refl", L.refl)
	return p
end

-- turn grid cells into surface-hugging strips. assign(cell, x, y) -> key (any string) or nil.
-- emit(key, cf, size, outward) is called for every strip.
local function strips(g, assign, emit, smooth)
	local st, nx = g.step, g.nx
	local function cx(i) return g.x0 + (i + 0.5) * st end
	local function cy(j) return g.y0 + (j + 0.5) * st end
	-- 0) which lamp each cell belongs to, smoothed (3x3 majority, twice) so the outlines are clean
	local keys = {}
	for k, c in g.cells do keys[k] = assign(c, cx(k % nx), cy(k // nx)) end
	for _ = 1, smooth or 2 do
		local nk = {}
		for k in g.cells do
			local i, j = k % nx, k // nx
			local tally, best, bestN = {}, nil, 0
			for dj = -1, 1 do
				for di = -1, 1 do
					local q = keys[(j + dj) * nx + (i + di)]
					if q and i + di >= 0 and i + di < nx then
						tally[q] = (tally[q] or 0) + 1
						if tally[q] > bestN then best, bestN = q, tally[q] end
					end
				end
			end
			if bestN >= 5 then nk[k] = best end
		end
		keys = nk
	end
	-- 1) runs along each row, split where the surface bends
	local rows = {}
	for j = 0, g.ny - 1 do
		local list, cur = {}, nil
		for i = 0, nx - 1 do
			local c = g.cells[j * nx + i]
			local key = c and keys[j * nx + i] 
			local extend = false
			if key and cur and cur.key == key and cur.i1 == i - 1 then
				local n = i - cur.i0
				local predicted = cur.slope and (cur.z0 + cur.slope * n) or c.z
				extend = math.abs(c.z - predicted) < 0.022 and math.abs(c.z - cur.zLast) < st * 1.5
			end
			if extend then
				if not cur.slope then cur.slope = c.z - cur.z0 end
				cur.i1, cur.zLast, cur.z1 = i, c.z, c.z
			else
				if cur then table.insert(list, cur) end
				cur = key and { key = key, i0 = i, i1 = i, z0 = c.z, z1 = c.z, zLast = c.z } or nil
			end
		end
		if cur then table.insert(list, cur) end
		rows[j] = list
	end
	-- 2) stack identical runs of neighbouring rows into one strip while the surface stays flat
	local used = {}
	for j = 0, g.ny - 1 do
		for _, r in rows[j] do
			if not used[r] then
				used[r] = true
				local top, jt = r, j
				local dz0, dz1
				while rows[jt + 1] do
					local nxt
					for _, q in rows[jt + 1] do
						if not used[q] and q.key == r.key and q.i0 == r.i0 and q.i1 == r.i1 then nxt = q break end
					end
					if not nxt then break end
					local a, b = nxt.z0 - top.z0, nxt.z1 - top.z1
					if dz0 and (math.abs(a - dz0) > 0.02 or math.abs(b - dz1) > 0.02) then break end
					dz0, dz1 = a, b
					used[nxt] = true
					top, jt = nxt, jt + 1
				end
				-- corners (cell centres, then pushed out to the cell edges)
				local hx = st / 2
				local x0, x1 = cx(r.i0) - hx, cx(r.i1) + hx
				local y0, y1 = cy(j) - hx, cy(jt) + hx
				local function zEdge(za, zb, n) -- extend a line through two centres to the outer edges
					if n <= 0 then return za, zb end
					local s = (zb - za) / n
					return za - s * 0.5, zb + s * 0.5
				end
				local zb0, zb1 = zEdge(r.z0, r.z1, r.i1 - r.i0)
				local zt0, zt1 = zEdge(top.z0, top.z1, r.i1 - r.i0)
				local P00, P10, P01, P11 = V(x0, y0, zb0), V(x1, y0, zb1), V(x0, y1, zt0), V(x1, y1, zt1)
				local centre = (P00 + P10 + P01 + P11) / 4
				local right = ((P10 + P11) - (P00 + P01)) / 2
				local up = ((P01 + P11) - (P00 + P10)) / 2
				local X = right.Unit
				local Y = (up - X * up:Dot(X)).Unit
				local Z = X:Cross(Y)
				local outward = g.front and -1 or 1
				local nOut = Z * (Z.Z * outward >= 0 and 1 or -1)
				emit(r.key, CFrame.fromMatrix(centre, X, Y, Z), V(right.Magnitude + 0.012, up.Magnitude + 0.012, 0.02), nOut, Z)
			end
		end
	end
end
K.strips = strips

function K.lamps(car)
	local SM = K.SM or require(game.ServerStorage.DevTools.CarSurfaceMap)
	local ch = car.Chassis
	local base = ch.CFrame
	local body = car.Body
	local lights = car.Lights
	local only = { BodyPaint = true, BodyTrim = true, BodyLights = true }
	local gF = SM.map(car, "front", 0.05, only)
	local gR = SM.map(car, "rear", 0.05, only)
	-- old lens / plate bits from an earlier run
	for _, p in lights:GetDescendants() do if p:IsA("BasePart") and p:GetAttribute("Role") then p:Destroy() end end
	for _, n in { "PlateFront", "FrontPatch" } do
		for _, p in body:GetChildren() do if p.Name == n then p:Destroy() end end
	end
	-- the game's lamp parts: invisible holders from now on
	for _, p in lights:GetChildren() do
		if p:IsA("BasePart") then
			p.Transparency = 1
			p:SetAttribute("HideWhenOff", nil)
			p:SetAttribute("HideAlways", true)
		end
	end
	local function holder(n) return lights:FindFirstChild(n) end
	local function hsv(c) if not c.c then return 0, 0, 1 end return c.c:ToHSV() end
	local function isRed(c) local h, s, v = hsv(c) return s > 0.35 and v > 0.12 and (h < 0.06 or h > 0.93) end
	local function isDark(c) local _, _, v = hsv(c) return v < 0.2 end
	local counts = {}
	local function add(key, cf, size, nOut)
		local side, kind, role, hold = key:match("^(%a+)|(%a+)|(%a+)|(.+)$")
		local h = holder(hold)
		if not h then return end
		counts[hold] = (counts[hold] or 0) + 1
		lensPart(h, ch, "Lens", size, base * (cf + nOut * 0.018), kind, role)
	end

	---- FRONT: the headlight shape is taken from the left lamp (the body's own light part) and mirrored,
	-- so both sides match. Top edge = daytime running light, outer quarter = indicator, the rest = headlight.
	local ext = { x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9 }
	local leftMask = {}
	for k, c in gF.cells do
		local i, j = k % gF.nx, k // gF.nx
		local x, y = gF.x0 + (i + 0.5) * gF.step, gF.y0 + (j + 0.5) * gF.step
		if c.part == "BodyLights" and x < -1.8 and y > 0.6 and y < 2 then
			leftMask[k] = true
			ext.x0, ext.x1 = math.min(ext.x0, -x), math.max(ext.x1, -x)
			ext.y0, ext.y1 = math.min(ext.y0, y), math.max(ext.y1, y)
		end
	end
	local function inHead(x, y)
		local ax = math.abs(x)
		if ext.x1 <= ext.x0 then return false end
		local t = (ax - ext.x0) / (ext.x1 - ext.x0) -- 0 = inner end, 1 = outer end
		if t < 0 or t > 1 then return false end
		local hgt = ext.y1 - ext.y0
		local yTop = ext.y1 - (1 - t) * 0.32 * hgt
		local yBot = ext.y0 + (1 - t) * 0.12 * hgt
		local u = 2 * t - 1
		local v = 2 * (y - yBot) / (yTop - yBot) - 1
		return u ^ 4 + v ^ 4 <= 1
	end
	local haveHead = ext.x0 < ext.x1
	if haveHead then
		local span = ext.x1 - ext.x0
		strips(gF, function(c, x, y)
			if not inHead(x, y) then return nil end
			local s = x < 0 and "Left" or "Right"
			local t = (math.abs(x) - ext.x0) / (ext.x1 - ext.x0)
			local yTop = ext.y1 - (1 - t) * 0.32 * (ext.y1 - ext.y0)
			if y >= yTop - 0.085 then return s .. "|HeadDRL|DRL|Headlight_" .. s end
			if math.abs(x) >= ext.x1 - span * 0.26 then return s .. "|IndFront|Lamp|Indicator_Front" .. s end
			return s .. "|HeadLow|Low|Headlight_" .. s
		end, add, 2)
		-- two projector lenses in each headlight: dipped (inner) and main beam (outer)
		for _, sgn in { -1, 1 } do
			local s = sgn < 0 and "Left" or "Right"
			local h = holder("Headlight_" .. s)
			if h then
				local yMid = ext.y0 + (ext.y1 - ext.y0) * 0.42
				local usable = span * 0.74
				for n, role in { "Low", "High" } do
					local ax = ext.x0 + usable * (n == 1 and 0.3 or 0.72)
					local c = SM.cell(gF, sgn * ax, yMid)
					if c and inHead(sgn * ax, yMid) then
						local d = math.min(0.24, (ext.y1 - ext.y0) * 0.5, usable * 0.32)
						local nrm = c.n.Z < 0 and c.n or -c.n
						local at = V(sgn * ax, yMid, c.z) + nrm * 0.03
						local upP = (V(0, 1, 0) - nrm * nrm.Y).Unit
						local axisCF = CFrame.fromMatrix(at - nrm * 0.008, nrm, upP) -- cylinder axis (X) = out of the car
						local ring = lensPart(h, ch, "ProjectorRing", V(0.03, d + 0.06, d + 0.06), base * axisCF, "Projector", role)
						ring.Shape = Enum.PartType.Cylinder
						ring.Material = Enum.Material.Metal
						ring:SetAttribute("OffMat", "Metal")
						local disc = lensPart(h, ch, "Projector", V(0.04, d, d), ring.CFrame * CFrame.new(0.008, 0, 0), "Projector", role)
						disc.Shape = Enum.PartType.Cylinder
						disc.Color = rgb(150, 156, 168); disc:SetAttribute("OffColor", rgb(150, 156, 168)); disc.Reflectance = 0.25; disc:SetAttribute("Refl", 0.25)
						if role == "Low" then
							local sl = Instance.new("SpotLight")
							sl.Face = Enum.NormalId.Right -- the cylinder's axis (X) points out of the car
							sl.Range, sl.Brightness, sl.Angle = 45, 2.2, 70
							sl.Color = rgb(255, 246, 225)
							sl.Shadows = false
							sl.Enabled = false
							sl.Parent = disc
						else
							local sl = Instance.new("SpotLight")
							sl.Face = Enum.NormalId.Right
							sl.Range, sl.Brightness, sl.Angle = 60, 2.5, 40
							sl.Color = rgb(255, 250, 240)
							sl.Shadows = false
							sl.Enabled = false
							sl.Parent = disc
						end
					end
				end
			end
		end
	end

	---- FRONT: cover the number plate printed on the bumper with body-coloured panel (no front plate)
	do
		local bx0, bx1, by0, by1 = 1e9, -1e9, 1e9, -1e9
		local shadeSum, shadeN = 0, 0
		for k, c in gF.cells do
			local i, j = k % gF.nx, k // gF.nx
			local x, y = gF.x0 + (i + 0.5) * gF.step, gF.y0 + (j + 0.5) * gF.step
			if c.part == "BodyPaint" and math.abs(x) < 1.9 and y > 0.45 and y < 1.1 then
				if isRed(c) or isDark(c) then
					bx0, bx1, by0, by1 = math.min(bx0, x), math.max(bx1, x), math.min(by0, y), math.max(by1, y)
				else
					local _, _, v = hsv(c); shadeSum += v; shadeN += 1
				end
			end
		end
		if bx0 < bx1 then
			bx0, bx1, by0, by1 = bx0 - 0.2, bx1 + 0.2, by0 - 0.1, by1 + 0.3
			local shade = shadeN > 0 and shadeSum / shadeN or 0.85
			strips(gF, function(c, x, y)
				if c.part ~= "BodyLights" and x >= bx0 and x <= bx1 and y >= by0 and y <= by1 then return "Patch" end
			end, function(_, cf, size, nOut)
				local p = deco(body, ch, "FrontPatch", size, base * (cf + nOut * 0.02), rgb(200, 200, 200))
				p:SetAttribute("Paint", true)
				p:SetAttribute("Shade", shade)
			end, 0)
		end
	end

	---- FRONT: the lower intake becomes a dark grille
	for _, p in body:GetChildren() do if p.Name == "LowerGrille" then p:Destroy() end end
	strips(gF, function(c, x, y)
		if c.part ~= "BodyTrim" or math.abs(x) > 1.6 or y < -0.25 or y > 0.5 then return nil end
		local _, _, v = hsv(c)
		return v > 0.35 and "Grille" or nil
	end, function(_, cf, size, nOut)
		local p = deco(body, ch, "LowerGrille", size, base * (cf + nOut * 0.006), rgb(26, 27, 30))
		p.Material = Enum.Material.SmoothPlastic
	end, 2)

	---- REAR: the red light bar + corner clusters. Upper part and bar = tail/brake, lower cluster: outer = indicator,
	-- inner = reversing light. Red strips low on the bumper = reflectors.
	strips(gR, function(c, x, y)
		local ax = math.abs(x)
		local s = x < 0 and "Left" or "Right"
		if ax < 1.95 and y >= 2.14 and y <= 2.31 then return s .. "|Tail|Tail|TailLight_" .. s end
		if c.part ~= "BodyPaint" then return nil end
		if y >= 1.62 and y <= 2.36 and ax <= 3.2 and (isRed(c) or isDark(c)) then
			if ax < 1.95 or y >= 2.04 then return s .. "|Tail|Tail|TailLight_" .. s end
			if ax >= 2.45 then return s .. "|IndRear|Lamp|Indicator_Rear" .. s end
			return s .. "|Reverse|Lamp|ReverseLight_" .. s
		end
		if y >= 0.4 and y <= 0.58 and ax > 0.6 and isRed(c) then return s .. "|Reflector|Reflector|TailLight_" .. s end
		return nil
	end, add)
	-- third brake light: centre of the roof spoiler, above the rear window
	local old3 = body:FindFirstChild("BrakeLight3"); if old3 then old3:Destroy() end
	if holder("TailLight_Left") then
		local yTop
		for y = 3.8, 1.5, -0.05 do if SM.cell(gR, 0, y) then yTop = y break end end
		local c = yTop and SM.cell(gR, 0, yTop - 0.12)
		if c then
			local nrm = c.n.Z > 0 and c.n or -c.n
			local upP = (V(0, 1, 0) - nrm * nrm.Y).Unit
			local cf = CFrame.fromMatrix(V(0, yTop - 0.12, c.z) + nrm * 0.02, upP:Cross(nrm), upP)
			local l = lensPart(holder("TailLight_Left"), ch, "Brake3", V(1.3, 0.09, 0.03), base * cf, "Tail", "Brake")
			l.Color = rgb(60, 12, 14); l:SetAttribute("OffColor", rgb(60, 12, 14))
		end
	end
	local plate = body:FindFirstChild("PlateRear")
	if plate and holder("TailLight_Right") then
		local pl = lensPart(holder("TailLight_Right"), ch, "PlateLamp", V(0.5, 0.04, 0.05), plate.CFrame * CFrame.new(0, plate.Size.Y / 2 + 0.06, -0.02), "Reverse", "Plate")
		local sl = Instance.new("SurfaceLight"); sl.Face = Enum.NormalId.Bottom; sl.Range = 3; sl.Brightness = 2; sl.Angle = 120; sl.Enabled = false; sl.Parent = pl
	end
	-- side repeaters (no light shape on this body): hidden
	for _, n in { "Indicator_SideLeft", "Indicator_SideRight" } do
		local p = holder(n); if p then p.Transparency = 1 end
	end
	K.paint(car, car:GetAttribute("PaintColor") or K.PALETTE[1][2])
	return counts
end

---------------------------------------------------------------- all of it
-- v3 bodies: the body's own smooth headlight and tail light pieces are the lamps (no strip lenses).
-- Headlights: clear lens when off, soft glow with the engine running (daytime running lights), bright with
-- the headlights on (role "HeadMesh" in CarServer). Tail lights: dark red, glow with the lights, bright when braking.
-- Indicators and reversing lights: small rounded lamps on the lamp shapes, only visible while lit.
function K.meshLamps(car)
	local body, lights = car.Body, car.Lights
	for _, p in lights:GetDescendants() do if p:IsA("BasePart") and p:GetAttribute("Role") then p:Destroy() end end
	-- The lamp pieces keep their own look (texture) when off. A see-through copy laid over each one glows:
	-- faintly for daytime running lights / tail lights, strongly for headlights on / braking.
	local function glowCopy(mesh, holderName, roleName, dimTrans, colour)
		local h = lights:FindFirstChild(holderName)
		if not (mesh and h) then return end
		local old = h:FindFirstChild("Glow") if old then old:Destroy() end
		mesh:SetAttribute("Paint", nil)
		mesh.CastShadow = false
		local g = mesh:Clone()
		for _, c in g:GetChildren() do if not c:IsA("WeldConstraint") then c:Destroy() end end
		g.Name = "Glow"
		pcall(function() g.TextureID = "" end)
		g.Size = mesh.Size * 1.012
		g.CFrame = mesh.CFrame
		g.Material = Enum.Material.Neon
		g.Color = colour
		g.Transparency = 1
		g.CastShadow = false
		g.CanQuery = false
		g:SetAttribute("Role", roleName)
		g:SetAttribute("OffColor", colour); g:SetAttribute("DimColor", colour); g:SetAttribute("OnColor", colour)
		g:SetAttribute("OffMat", "Neon")
		g:SetAttribute("OffTrans", 1); g:SetAttribute("DimTrans", dimTrans); g:SetAttribute("OnTrans", 0.15)
		g.Parent = h
		return g
	end
	local head = glowCopy(body:FindFirstChild("BodyHeadlights"), "Headlight_Left", "HeadMesh", 0.55, rgb(255, 250, 238))
	if head then
		local beam = Instance.new("SpotLight")
		beam.Name = "Beam"; beam.Face = Enum.NormalId.Front; beam.Range = 45; beam.Angle = 70; beam.Brightness = 1.6
		beam.Color = rgb(255, 245, 225); beam.Shadows = false; beam.Enabled = false
		beam.Parent = head
	end
	glowCopy(body:FindFirstChild("BodyTaillights"), "TailLight_Left", "Tail", 0.5, rgb(255, 30, 36))
	-- indicators / reversing lights: rounded, only seen while lit
	for _, p in lights:GetChildren() do
		if p:IsA("BasePart") then
			p:SetAttribute("HideAlways", nil)
			local n = p.Name
			if n:match("^Indicator_") or n:match("^ReverseLight_") then
				p:SetAttribute("HideWhenOff", true)
				p.Transparency = 1
				if not p:FindFirstChildOfClass("SpecialMesh") then
					local m = Instance.new("SpecialMesh"); m.MeshType = Enum.MeshType.Sphere; m.Parent = p
				end
				if not n:match("Side") then p.Size = V(math.clamp(p.Size.X, 0.35, 0.8), math.clamp(p.Size.Y, 0.18, 0.32), 0.14) end
			else
				p:SetAttribute("HideAlways", true) -- headlight / tail light holders: the lens pieces glow instead
				p.Transparency = 1
			end
		end
	end
end

-- move a part that is already welded on (moving it with its welds on would drag the whole car along)
local function setCF(p, cf)
	local ws = {}
	for _, w in p:GetChildren() do if w:IsA("WeldConstraint") and w.Enabled then w.Enabled = false; table.insert(ws, w) end end
	p.CFrame = cf
	for _, w in ws do w.Enabled = true end
end

-- the boot's back wall (Interior.RearPanel) must fit inside the tailgate, whatever the body's shape
-- (on bodies that narrow towards the back it used to poke out as a dark frame)
function K.fitRearPanel(car)
	local panel = car:FindFirstChild("Interior") and car.Interior:FindFirstChild("RearPanel", true)
	if not panel then return end
	local base = car.Chassis.CFrame
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { car.Body }
	local function hit(o, d)
		local r = workspace:Raycast(base:PointToWorldSpace(o), base:VectorToWorldSpace(d), rp)
		return r and base:PointToObjectSpace(r.Position)
	end
	-- outer surface of the tailgate (from behind), the panel goes just inside it
	local zr = math.huge
	for _, y in { 0.4, 1.1, 1.8 } do
		local h = hit(V(0, y, 14), V(0, 0, -14))
		if h then zr = math.min(zr, h.Z) end
	end
	if zr == math.huge then return end
	zr -= 0.45
	local hr = hit(V(8, 1.1, zr), V(-8, 0, 0))
	local hl = hit(V(-8, 1.1, zr), V(8, 0, 0))
	local ht = hit(V(0, 8, zr), V(0, -8, 0))
	local hb = hit(V(0, -4, zr), V(0, 5, 0))
	local w = (hr and hl) and (hr.X - hl.X - 0.7) or panel.Size.X
	local top = ht and (ht.Y - 0.35) or 2.4
	local bot = hb and (hb.Y + 0.3) or -0.3
	panel.Size = V(math.clamp(w, 1, math.max(1, panel.Size.X)), math.clamp(top - bot, 0.5, math.max(0.5, panel.Size.Y)), panel.Size.Z)
	setCF(panel, base * CFrame.new(0, (top + bot) / 2, zr))
	-- a flat panel still pokes through tailgates that taper towards the top, so on 3D-model bodies it's hidden
	-- (the body itself closes the boot)
	if car.Body:FindFirstChild("BodyHeadlights") then panel.Transparency = 1 end
end

-- door mirror glass onto the back of the body's own door mirrors (found as the widest point by the windscreen)
function K.fitMirrors(car)
	local base = car.Chassis.CFrame
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { car.Body }
	local function hit(o, d)
		local r = workspace:Raycast(base:PointToWorldSpace(o), base:VectorToWorldSpace(d), rp)
		return r and base:PointToObjectSpace(r.Position)
	end
	for _, side in { -1, 1 } do
		local glass = car.Interior:FindFirstChild(side < 0 and "MirrorLeft" or "MirrorRight", true)
		if glass then
			local best
			for y = 1.6, 3.2, 0.1 do
				for z = -4, 1, 0.1 do
					local h = hit(V(side * 6, y, z), V(-side * 6, 0, 0))
					if h and (not best or math.abs(h.X) > math.abs(best.X)) then best = h end
				end
			end
			if best then
				-- the back of the mirror housing: rays from behind over the area around the widest point
				local pts = {}
				for dx = 0.05, 0.8, 0.05 do
					for dy = -0.5, 0.6, 0.05 do
						local h = hit(V(best.X - side * dx, best.Y + dy, 6), V(0, 0, -10))
						if h and h.Z > best.Z - 0.2 and h.Z < best.Z + 0.35 then table.insert(pts, h) end
					end
				end
				if #pts >= 6 then
					local x0, x1, y0, y1, zs = 1e9, -1e9, 1e9, -1e9, 0
					for _, q in pts do
						x0, x1 = math.min(x0, q.X), math.max(x1, q.X)
						y0, y1 = math.min(y0, q.Y), math.max(y1, q.Y)
						zs = math.max(zs ~= 0 and zs or -1e9, q.Z)
					end
					local rot = base:ToObjectSpace(glass.CFrame).Rotation
					glass.Size = V(math.max(0.25, (x1 - x0) * 0.8), math.max(0.2, (y1 - y0) * 0.75), glass.Size.Z)
					glass.Color = rgb(70, 80, 92)
					setCF(glass, base * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, zs + 0.02) * rot)
				end
			end
		end
	end
end

-- cabin bits that poke out through a low roof (sporty bodies): hide them. Checks the top of each
-- interior part against the body above it (rays from above); only parts in the cabin area are checked.
function K.trimInterior(car)
	local inter = car:FindFirstChild("Interior")
	if not inter then return 0 end
	local base = car.Chassis.CFrame
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { car.Body }
	local hidden = 0
	for _, p in inter:GetDescendants() do
		-- only headrests: the body's collision shape is rough, so other parts (mirrors, belts) can't be judged this way
		if p:IsA("BasePart") and p.Transparency < 1 and p.Name:find("Headrest") then
			local cf, s = p.CFrame, p.Size
			local poke = false
			for _, ox in { -0.4, 0, 0.4 } do
				for _, oz in { -0.4, 0, 0.4 } do
					local top = cf * V(ox * s.X, s.Y / 2, oz * s.Z)
					local hit = workspace:Raycast(top + V(0, 12, 0), V(0, -12.05, 0), rp)
					-- no body above this point at all (outside the car) or the body's first surface is below the top
					if not hit then
						local below = workspace:Raycast(top + V(0, 12, 0), V(0, -30, 0), rp)
						if below then poke = true end
					end
				end
			end
			if poke then p.Transparency = 1; p.CanQuery = false; hidden += 1 end
		end
	end
	return hidden
end

function K.build(body, template, name, colour, cf)
	local car = K.make(body, template, name, colour)
	local ch = car.Chassis
	local off = car:GetPivot():ToObjectSpace(ch.CFrame)
	car:PivotTo(cf * off:Inverse())
	for _, p in car:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true end end
	car.Parent = workspace
	local wheelModel = game.ServerStorage:FindFirstChild("CarBodies") and game.ServerStorage.CarBodies:FindFirstChild("Wheel_Alloy10")
	if wheelModel then K.meshWheels(car, wheelModel) else K.wheels(car) end
	K.fitLights(car)
	if car.Body:FindFirstChild("BodyHeadlights") then K.meshLamps(car) else K.lamps(car) end
	K.interior(car)
	K.fitRearPanel(car)
	K.trimInterior(car)
	if car.Body:FindFirstChild("BodyHeadlights") then K.fitMirrors(car) end
	for _, p in car:GetDescendants() do if p:IsA("BasePart") then p.Anchored = false end end
	car:SetAttribute("BodyStyle", "Model")
	return car
end

return K
