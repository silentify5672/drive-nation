-- ReadyBodyKit: turns one of Roblox's own free vehicle models (smooth, hand-made bodies with separate panels)
-- into a Drive Nation car (developer tool used by Claude in Studio).
-- Only the body shell and wheel meshes are used: their scripts, sounds, decals and left-hand-drive interior are
-- thrown away. The car underneath is our own (CarBuilder): our physics, lamps, right-hand-drive cabin, gauges.
--
-- RB.build(src, spec) -> car
--   src  : the vehicle Model (with a "Body" model inside, wheel models FL/FR/RL/RR)
--   spec : name, scale, colour, cframe (ground point facing -Z), transmission, licenceClass, learner,
--          attrs (driving attributes), modelId, modelName, seatX, removeNames (extra part names to drop)

local CarBuilder = require(script.Parent.CarBuilder)
local K = require(script.Parent.MeshCarKit)
local CollectionService = game:GetService("CollectionService")

local RB = {}
local V = Vector3.new
local rgb = Color3.fromRGB

local KEEP = { MeshPart = true, Part = true, UnionOperation = true, SurfaceAppearance = true, SpecialMesh = true, Model = true, Folder = true }

local function lower(n) return n:lower() end

-- what each part of the ready-made body is
local function kindOf(n)
	n = lower(n)
	if n:match("^sig_") then return "signal" end
	if n == "interior" or n == "center" or n:find("rack") or n:find("blue") or n:find("siren") then return "drop" end
	if n == "tire" or n:find("_wheel") then return "wheel" end
	if n:find("glass") and (n:find("light") or n == "r_glass" or n == "bumper_glass") then return "lens" end -- clear covers over lamps
	if n == "light_white" or n == "lights_white" or n == "headlights" then return "headlamp" end
	if n == "light_red_tail" or n == "light_tail_red" or n == "tail_light" or n == "light_red" then return "taillamp" end
	if n:find("light") then return "lampHousing" end
	if n:match("_door_mirror$") or n:match("^%a+_door_mirror$") then return "mirror" end
	if n:find("glass") then return "glass" end
	if n:match("_door$") or n:find("fender") or n:find("hood") or n:find("roof") or n == "trunk" or n:find("bumper")
		or n == "body" or n:find("mirror_frame") or n == "fenders" then return "paint" end
	return "trim"
end
RB.kindOf = kindOf

local function weld(a, b)
	local w = Instance.new("WeldConstraint"); w.Part0, w.Part1 = a, b; w.Parent = b; return w
end

function RB.build(src, spec)
	local scale = spec.scale or 0.85
	-- other creators' cars: laid out like a Roblox body first (RB.prepare)
	local prepared, prepSeatUp
	if spec.generic then
		local info
		prepared, prepSeatUp, info = RB.prepare(src, spec)
		-- keep the car's own colour unless a colour was asked for
		spec.colour = spec.colour or info.paint or rgb(200, 200, 200)
		if spec.length then
			local ps = {}
			for _, d in prepared:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 0.98 then table.insert(ps, d) end end
			local a, b = K.bboxLocal(prepared.WorldPivot, ps)
			scale = spec.length / (b.Z - a.Z)
		end
	end
	-- how high the original's driver sits above the bottom of its body (tall pickups sit high)
	local srcSeatUp
	if prepared then
		srcSeatUp = prepSeatUp and prepSeatUp * scale
	else
		local vs = src:FindFirstChild("Chassis") and src.Chassis:FindFirstChildOfClass("VehicleSeat")
		if vs then
			local bcf, bsz = src.Body:GetBoundingBox()
			srcSeatUp = (bcf:PointToObjectSpace(vs.Position).Y + bsz.Y / 2) * scale
		end
	end
	------------------------------------------------ 1. clean copy of the body
	local body = prepared or src.Body:Clone()
	for _, d in body:GetDescendants() do
		if not KEEP[d.ClassName] then d:Destroy() end
	end
	local drop = {}
	for _, n in spec.removeNames or {} do drop[lower(n)] = true end
	local parts = {}
	for _, d in body:GetDescendants() do
		if d:IsA("BasePart") then
			local k = kindOf(d.Name)
			if k == "drop" or drop[lower(d.Name)] then d:Destroy() else table.insert(parts, { p = d, k = k }) end
		end
	end
	body:ScaleTo(body:GetScale() * scale)

	------------------------------------------------ 2. measure the wheels (after scaling)
	local pv = body:GetPivot()
	local corners = {}
	for _, e in parts do
		if e.k == "wheel" and lower(e.p.Name) == "tire" then
			table.insert(corners, { tyre = e.p, at = pv:PointToObjectSpace(e.p.Position), d = math.max(e.p.Size.X, e.p.Size.Y, e.p.Size.Z), w = math.min(e.p.Size.X, e.p.Size.Y, e.p.Size.Z) })
		end
	end
	assert(#corners == 4, "expected 4 tyres, found " .. #corners)
	local xs, zs, D, Wd = 0, 0, 0, 0
	for _, c in corners do xs += c.at.X; zs += c.at.Z; D += c.d / 4; Wd += c.w / 4 end
	local mid = V(xs / 4, corners[1].at.Y, zs / 4) -- centre between the four wheel centres
	local halfTrack, halfBase = 0, 0
	for _, c in corners do
		halfTrack += math.abs(c.at.X - mid.X) / 4
		halfBase += math.abs(c.at.Z - mid.Z) / 4
	end

	------------------------------------------------ 3. our drivable car underneath, the same size
	local holderFolder = Instance.new("Folder")
	local tmpl = CarBuilder.build({
		name = spec.name, color = spec.colour, transmission = spec.transmission or "Automatic",
		licenceClass = spec.licenceClass or "C1", plate = "DN24 NTN", learner = false,
		cframe = CFrame.new(0, 0, 0), groundY = 0, parent = holderFolder,
		halfBase = halfBase, halfTrack = halfTrack, wheelRadius = D / 2, wheelWidth = math.max(Wd, 1),
		seatX = spec.seatX or 1.45,
	})
	local car = tmpl
	local ch = car.Chassis
	local base = ch.CFrame
	for _, n in { "LowerBody", "Cabin", "Roof", "FrontBumper", "RearBumper", "FrontPlate", "RearPlate", "LPlate_Front", "LPlate_Rear", "SteeringWheel" } do
		local p = car:FindFirstChild(n); if p then p:Destroy() end
	 end
	-- body onto the chassis: its wheel centres on ours (our wheels sit 0.2 below the chassis centre)
	body:PivotTo(base * CFrame.new(0, -0.2, 0) * CFrame.new(-mid))

	------------------------------------------------ 4. sort the panels into the roles the rest of the game knows
	local holder = Instance.new("Model"); holder.Name = "Body"; holder.Parent = car
	local tyres = {}
	for _, e in parts do
		local p, k = e.p, e.k
		p.Anchored = false; p.CanCollide = false; p.CanTouch = false; p.Massless = true; p.CanQuery = true
		-- (round 47) the creator's own look, so lamp glass can get it back later
		p:SetAttribute("SrcColor", p.Color); p:SetAttribute("SrcT", p.Transparency); p:SetAttribute("SrcMat", p.Material.Name)
		pcall(function() p.DoubleSided = true end)
		if k == "wheel" then
			table.insert(tyres, p)
		else
			if k == "paint" then
				p.Name = "BodyPaint"; p:SetAttribute("Paint", true)
				p.Material = Enum.Material.SmoothPlastic; p.Reflectance = 0.04
			elseif k == "glass" and math.max(p.Size.X, p.Size.Y, p.Size.Z) < 2.6 and math.abs(base:PointToObjectSpace(p.Position).Z) > halfBase + D * 0.35 then
				-- (round 47) small glass ahead of the front wheels / behind the rear ones is lamp glass, not a window:
				-- clear, so the lamp behind it shows (it used to get the dark window tint, which blacked out headlights)
				p.Name = "LampCover"; p.Color = rgb(232, 236, 240); p.Material = Enum.Material.Glass
				p.Transparency = math.max(p.Transparency, 0.8); p.Reflectance = 0.1; p.CastShadow = false; p.CanQuery = false
			elseif k == "glass" then
				p.Name = "BodyGlass"; p.Color = rgb(60, 74, 88); p.Material = Enum.Material.Glass
				p.Transparency = 0.6; p.Reflectance = 0.03; p.CastShadow = false
			elseif k == "headlamp" then
				p.Name = "BodyHeadlights"; p.Material = Enum.Material.Glass; p.Color = rgb(228, 230, 234)
				p.Reflectance = 0.15; p.Transparency = 0; p.CastShadow = false
			elseif k == "taillamp" then
				p.Name = "BodyTaillights"; p.Material = Enum.Material.SmoothPlastic; p.Color = rgb(130, 14, 18)
				p.CastShadow = false
			elseif k == "lampHousing" then
				p.Name = "BodyLights"; p.Material = Enum.Material.SmoothPlastic
				if p.Color.R > 0.3 and p.Color.G < 0.2 then p.Color = rgb(90, 8, 12)
				elseif (p.Color.R + p.Color.G + p.Color.B) / 3 > 0.6 then
					-- white lamps (fog lights, side lights) look like clear lamp glass when off
					p.Material = Enum.Material.Glass; p.Color = rgb(196, 200, 206); p.Reflectance = 0.2
				end
			elseif k == "signal" then
				p.CanQuery = false; p.CastShadow = false -- (moved into car.Lights by RB.signals)
			elseif k == "mirror" then
				p.Name = "BodyTrim"; p.Material = Enum.Material.SmoothPlastic; p.Color = rgb(34, 34, 38)
			elseif k == "lens" then
				p.Name = "LampCover"; p.CanQuery = false; p.CastShadow = false
				p.Material = Enum.Material.Glass; p.Transparency = math.max(p.Transparency, 0.7)
			else
				if p.Material == Enum.Material.Neon then p.Material = Enum.Material.SmoothPlastic end
				p.Name = "BodyTrim"
			end
			p.Parent = holder
			weld(ch, p)
		end
	end
	-- only one headlight / tail light piece is switched as the lamp; any others become plain housings
	for _, n in { "BodyHeadlights", "BodyTaillights" } do
		local list = K.named(holder, n)
		table.sort(list, function(a, b) return a.Size.Magnitude > b.Size.Magnitude end)
		for i = 2, #list do list[i].Name = "BodyLights" end
	end

	------------------------------------------------ 5. the body's own wheels on our spinning wheels
	local ours = {}
	for _, w in car:GetChildren() do
		if w:IsA("BasePart") and w:GetAttribute("Front") ~= nil and w:FindFirstChild("Motor") then table.insert(ours, w) end
	end
	for _, w in ours do
		w.Transparency = 1
		local hub = car:FindFirstChild(w.Name .. "_Hub"); if hub then hub.Transparency = 1 end
	end
	-- each wheel set (tyre + rim + trim) goes to our nearest wheel; the body's track is a touch different
	-- front to back, so the set slides onto our axle
	local moves = {}
	for _, p in tyres do
		local set = p.Parent
		if not moves[set] then
			local tyre = set:FindFirstChild("tire") or p
			local best, bd = nil, math.huge
			for _, w in ours do
				local d = ((w.Position - tyre.Position) * V(1, 0, 1)).Magnitude
				if d < bd then best, bd = w, d end
			end
			moves[set] = { w = best, offset = best.Position - tyre.Position }
		end
	end
	for _, p in tyres do
		local mv = moves[p.Parent]
		local best = mv.w
		p.CFrame = p.CFrame + mv.offset
		p.Name = lower(p.Name) == "tire" and "WheelTyre" or (lower(p.Name):find("trim") and "WheelTrim" or "WheelRim")
		if p.Name == "WheelRim" and spec.rimColour then p.Color = spec.rimColour end
		p.CanQuery = false
		p:SetAttribute("Paint", nil)
		p.Parent = car
		weld(best, p)
	end
	body:Destroy()

	------------------------------------------------ 6. attributes
	car:SetAttribute("WheelRadius", D / 2)
	car:SetAttribute("GroundY", -0.2 - D / 2)
	car:SetAttribute("Wheelbase", halfBase * 2)
	car:SetAttribute("TrackWidth", halfTrack * 2)
	car:SetAttribute("BodyStyle", "Model")
	car:SetAttribute("ShellFromOutside", true)
	if srcSeatUp then car:SetAttribute("SeatMaxY", srcSeatUp - (D / 2 + 0.2)) end
	car:SetAttribute("ReadyBody", true)
	car:SetAttribute("ModelId", spec.modelId)
	car:SetAttribute("ModelName", spec.modelName)
	-- other creators' bodies can be lower inside: the seat may drop further so heads stay under the roof
	if spec.generic then car:SetAttribute("SeatMinY", -0.9) end
	for k, v in spec.attrs or {} do car:SetAttribute(k, v) end
	ch.Transparency = 1
	CollectionService:AddTag(car, "DetailedCar")
	K.paint(car, spec.colour)

	------------------------------------------------ 7. place it, then our lamps, plate and cabin (these need it in the world)
	local off = car:GetPivot():ToObjectSpace(ch.CFrame)
	local groundToChassis = D / 2 + 0.2
	car:PivotTo(spec.cframe * CFrame.new(0, groundToChassis, 0) * off:Inverse())
	for _, p in car:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true end end
	car.Parent = spec.parent or workspace
	holderFolder:Destroy()
	if not car.Body:FindFirstChild("BodyGlass") then
		local g = RB.cabinBox(car)
		if g then g.Parent = car.Body end
	end
	K.fitLights(car)
	RB.fixPlate(car)
	if spec.plateAt then
		local pl, rc = car.Body:FindFirstChild("PlateRear"), car.Body:FindFirstChild("PlateRecess")
		local cf = car.Chassis.CFrame * CFrame.new(0, spec.plateAt[1], spec.plateAt[2])
		local function mv(p, c)
			local ws = {}
			for _, w in p:GetChildren() do if w:IsA("WeldConstraint") and w.Enabled then w.Enabled = false; table.insert(ws, w) end end
			p.CFrame = c
			for _, w in ws do w.Enabled = true end
		end
		if pl then mv(pl, cf) end
		if rc then mv(rc, cf * CFrame.new(0, 0, -0.03)) end
	end
	if spec.noWiper and car.Body:FindFirstChild("RearWiper") then car.Body.RearWiper:Destroy() end
	K.meshLamps(car)
	car:SetAttribute("LampReport", RB.lamps(car))
	car:SetAttribute("SignalReport", RB.signals(car))
	RB.estimateLamps(car)
	if spec.lamps then RB.lampsV2(car, spec.lamps) end -- hand-picked lamp shapes (round 18)
	if spec.noBrake3 and car.Body:FindFirstChild("BrakeLight3") then car.Body.BrakeLight3:Destroy() end
	-- (round 47) other creators' glass is often one mesh for every window (and the lamp glass), so the glass box
	-- can't tell where the windscreen starts: read it off the roof line instead (it falls steeply down the
	-- windscreen, then runs almost flat along the bonnet)
	if spec.generic and not car:GetAttribute("WindscreenZ") then
		local z = spec.windscreenZ or RB.windscreenBase(car)
		if z then car:SetAttribute("WindscreenZ", z) end
		-- glass that sits wholly below the bonnet line is lamp glass (often one mesh for every lamp lens, with the
		-- lens pattern in its texture): it gets the creator's own colour and see-through back, not the window tint
		if z then
			local ch = car.Chassis
			local list = {}
			for _, p in car.Body:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.95 and p.Name ~= "LampCover" then table.insert(list, p) end end
			local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = list
			local r = workspace:Raycast(ch.CFrame:PointToWorldSpace(V(0, 14, z - 0.4)), ch.CFrame:VectorToWorldSpace(V(0, -18, 0)), rp)
			local hoodY = r and ch.CFrame:PointToObjectSpace(r.Position).Y
			if hoodY then
				local above = 0
				for _, p in car.Body:GetDescendants() do
					if p:IsA("BasePart") and p.Name == "BodyGlass" then
						local pc = ch.CFrame:ToObjectSpace(p.CFrame)
						local s4 = p.Size
						local hy4 = (math.abs(pc.RightVector.Y) * s4.X + math.abs(pc.UpVector.Y) * s4.Y + math.abs(pc.LookVector.Y) * s4.Z) / 2
						if pc.Position.Y + hy4 >= hoodY - 0.05 then above += 1 end
					end
				end
				if above == 0 then hoodY = nil end -- (the bonnet line was read wrongly: leave the glass alone)
			end
			if hoodY then
				for _, p in car.Body:GetDescendants() do
					if p:IsA("BasePart") and (p.Name == "BodyGlass" or p.Name == "LampCover") and p:GetAttribute("SrcColor") then
						local pc = ch.CFrame:ToObjectSpace(p.CFrame)
						local s = p.Size
						local hy = (math.abs(pc.RightVector.Y) * s.X + math.abs(pc.UpVector.Y) * s.Y + math.abs(pc.LookVector.Y) * s.Z) / 2
						local hz = (math.abs(pc.RightVector.Z) * s.X + math.abs(pc.UpVector.Z) * s.Y + math.abs(pc.LookVector.Z) * s.Z) / 2
						-- (below the bonnet line, or wholly ahead of the windscreen: headlamp glass)
						if pc.Position.Y + hy < hoodY - 0.05 or pc.Position.Z + hz < z - 1.0 then
							p.Name = "LampGlass"
							p.Color = p:GetAttribute("SrcColor"); p.Transparency = p:GetAttribute("SrcT")
							pcall(function() p.Material = Enum.Material[p:GetAttribute("SrcMat")] end)
							p.CanQuery = false; p.CastShadow = false
						end
					end
				end
			end
		end
	end
	K.interior(car)
	K.fitRearPanel(car)
	K.trimInterior(car)
	K.fitMirrors(car)
	-- the body's own bonnet is drawn from inside too; the extra inside panel only floats above it
	for _, d in car.Interior:GetDescendants() do if d.Name == "BonnetInside" then d:Destroy() end end
	-- other creators' bodies: their own door mirrors stay; our mirror glass can't find them reliably
	if spec.generic then
		for _, d in car.Interior:GetDescendants() do if d.Name == "MirrorLeft" or d.Name == "MirrorRight" or d.Name == "MirrorHousing" or d.Name == "MirrorArm" then d:Destroy() end end
	end
	RB.hideOutside(car)
	K.paint(car, spec.colour)
	if spec.learner then RB.lPlates(car) end
	-- the car's own interior look, clear first-person view, mirrors (DevTools.CabinThemes)
	do
		if spec.generic then
			-- other creators' tyres often carry a real tyre maker's name on the sidewall: plain rubber instead
			for _, d in car:GetDescendants() do
				if d:IsA("MeshPart") and d.Name == "WheelTyre" then
					local sa = d:FindFirstChildOfClass("SurfaceAppearance"); if sa then sa:Destroy() end
					d.TextureID = ""; d.Color = Color3.fromRGB(28, 28, 30); d.Material = Enum.Material.SmoothPlastic
				end
			end
		end
		local ok, err = pcall(function() require(script.Parent.CabinThemes).finish(car, spec.modelId or spec.id) end)
		if not ok then warn("CabinThemes: " .. tostring(err)) end
	end
	-- per-car extras from the spec (e.g. covering a creator's name moulded into a sill)
	if spec.after then spec.after(car, RB) end
	-- plain plates over badges / lettering moulded into the body: { pos, normal, w, h, colour or "paint" }
	for _, cv in spec.covers or {} do RB.cover(car, cv[1], cv[2], cv[3], cv[4], cv[5]) end
	-- the car's length (AI traffic keeps its gap from it)
	do
		local ps = {}
		for _, p in car.Body:GetChildren() do if p:IsA("BasePart") and p.Transparency < 0.98 then table.insert(ps, p) end end
		local a, b = K.bboxLocal(car.Chassis.CFrame, ps)
		car:SetAttribute("CarLength", math.floor((b.Z - a.Z) * 10 + 0.5) / 10)
	end
	for _, p in car:GetDescendants() do if p:IsA("BasePart") then p.Anchored = false end end
	return car
end

-- (round 47) bodies with open windows (no glass at all): an invisible box over the cabin, between the windscreen
-- base, the roof and the rear window base, so the cabin tools can measure it
function RB.cabinBox(car)
	local ch = car.Chassis
	local list = {}
	for _, p in car.Body:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.95 then table.insert(list, p) end end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = list
	local function top(z)
		local r = workspace:Raycast(ch.CFrame:PointToWorldSpace(V(0.8, 14, z)), ch.CFrame:VectorToWorldSpace(V(0, -18, 0)), rp)
		return r and ch.CFrame:PointToObjectSpace(r.Position).Y
	end
	local rz, ry = nil, -99
	for z = -6, 4, 0.25 do local y = top(z); if y and y > ry then ry, rz = y, z end end
	if not rz then return nil end
	local function base(dir)
		local steep, prev = false, ry
		for z = rz + dir * 0.25, rz + dir * 10, dir * 0.25 do
			local t = top(z)
			if not t then return z - dir * 0.25, prev end
			local slope = (prev - t) / 0.25
			if slope > 0.5 then steep = true
			elseif steep and slope < 0.3 and ry - t > 1.0 then return z - dir * 0.25, t end
			prev = t
		end
		return nil
	end
	local zf, yf = base(-1)
	local zb, yb = base(1)
	if not (zf and zb) then return nil end
	local belt = math.max(yf, yb)
	local w = 0
	for _, p in list do
		local l = ch.CFrame:PointToObjectSpace(p.Position)
		if math.abs(l.Z - rz) < 3 then w = math.max(w, math.abs(l.X) + 0.5 * math.min(p.Size.X, p.Size.Z)) end
	end
	local g = Instance.new("Part")
	g.Name = "BodyGlass"; g.Transparency = 1; g.CanCollide = false; g.CanTouch = false; g.Massless = true
	g.Anchored = ch.Anchored; g.CastShadow = false
	g.Size = V(math.max(3, (w - 0.4) * 2), math.max(0.5, ry - belt), math.max(1, zb - zf))
	g.CFrame = ch.CFrame * CFrame.new(0, (ry + belt) / 2, (zf + zb) / 2)
	g:SetAttribute("CabinBox", true)
	local wc = Instance.new("WeldConstraint"); wc.Part0 = ch; wc.Part1 = g; wc.Parent = g
	return g
end

function RB.windscreenBase(car)
	local ch = car.Chassis
	local list = {}
	for _, p in car.Body:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.95 and p.Name ~= "LampCover" then table.insert(list, p) end end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = list
	local function top(z)
		local best
		for _, x in { -1.0, 1.0 } do
			local r = workspace:Raycast(ch.CFrame:PointToWorldSpace(V(x, 14, z)), ch.CFrame:VectorToWorldSpace(V(0, -18, 0)), rp)
			if not r then return nil end
			local y = ch.CFrame:PointToObjectSpace(r.Position).Y
			best = best and math.max(best, y) or y
		end
		return best
	end
	-- the roof: the highest point between -6 and +4 (front = -Z)
	local rz, ry = nil, -99
	for z = -6, 4, 0.25 do local y = top(z); if y and y > ry then ry, rz = y, z end end
	if not rz then return nil end
	local steep, prev, prevZ = false, ry, rz
	for z = rz - 0.25, rz - 9, -0.25 do
		local t = top(z)
		-- (a gap between the windscreen and the bonnet lets a ray through: skip it)
		if t then
			local slope = (prev - t) / (prevZ - z)
			if slope > 0.5 then steep = true
			elseif steep and slope < 0.3 then
				-- (a roof box or a roof step is not the windscreen: the bonnet is well below the roof)
				if ry - t > 1.0 then return prevZ end
				steep = false
			end
			prev, prevZ = t, z
		end
	end
	return nil
end

local function setCF(p, cf)
	local ws = {}
	for _, w in p:GetChildren() do if w:IsA("WeldConstraint") and w.Enabled then w.Enabled = false; table.insert(ws, w) end end
	p.CFrame = cf
	for _, w in ws do w.Enabled = true end
end

-- the rear number plate goes on the flattest upright bit of the back (rays use the body's rough collision
-- shape, so the first guess can end up hidden inside the bumper)
function RB.fixPlate(car)
	local plate = car.Body:FindFirstChild("PlateRear")
	if not plate then return end
	local base = car.Chassis.CFrame
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include
	local list = {}
	for _, p in car.Body:GetChildren() do if p.Name == "BodyPaint" or p.Name == "BodyTrim" then table.insert(list, p) end end
	rp.FilterDescendantsInstances = list
	local back = base:VectorToWorldSpace(V(0, 0, 1))
	local runs, cur = {}, nil
	for y = -0.8, 2.2, 0.1 do
		local r = workspace:Raycast(base:PointToWorldSpace(V(0, y, 16)), base:VectorToWorldSpace(V(0, 0, -30)), rp)
		local good = r and r.Normal:Dot(back) > 0.9
		if good then
			local z = base:PointToObjectSpace(r.Position).Z
			if cur and math.abs(z - cur.z1) < 0.25 then cur.y1 = y; cur.z1 = z; cur.n += 1; cur.zmax = math.max(cur.zmax, z)
			else cur = { y0 = y, y1 = y, z1 = z, zmax = z, n = 1 }; table.insert(runs, cur) end
		else cur = nil end
	end
	table.sort(runs, function(a, b) return a.n > b.n end)
	local best = runs[1]
	if not best or best.n < 4 then return end
	local y = (best.y0 + best.y1) / 2
	local cf = base * CFrame.new(0, y, best.zmax + 0.07)
	setCF(plate, cf)
	local rec = car.Body:FindFirstChild("PlateRecess")
	if rec then setCF(rec, cf * CFrame.new(0, 0, -0.03)) end
end

-- cabin pieces that end up outside the body (low tails, e.g. the boot shelf of a sports car): hidden
function RB.hideOutside(car)
	-- tested against the OUTSIDE of the body (rays from above / the sides / the ends): the collision shapes of
	-- ready-made bodies are only accurate from outside
	local base = car.Chassis.CFrame
	local shell = {}
	-- every visible body piece (some bodies are built from plain parts and unions, not meshes)
	for _, p in car.Body:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.98 then table.insert(shell, p) end end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = shell
	local function hit(o, d)
		local r = workspace:Raycast(base:PointToWorldSpace(o), base:VectorToWorldSpace(d), rp)
		return r and base:PointToObjectSpace(r.Position)
	end
	local function outside(c)
		local t = hit(V(c.X, 14, c.Z), V(0, -16, 0))
		if not t or t.Y < c.Y - 0.03 then return true end
		local sx = c.X >= 0 and 1 or -1
		local sd = hit(V(sx * 12, c.Y, c.Z), V(-sx * 12, 0, 0))
		if (not sd and math.abs(c.X) > 0.8) or (sd and math.abs(sd.X) < math.abs(c.X) - 0.03) then return true end
		local sz = c.Z >= 0 and 1 or -1
		local ed = hit(V(c.X, c.Y, sz * 16), V(0, 0, -sz * 16))
		if ed and math.abs(ed.Z) < math.abs(c.Z) - 0.03 then return true end
		return false
	end
	local n = 0
	for _, p in car.Interior:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 and not p.Name:find("Mirror") and p.Name ~= "Floor" and p.Name ~= "Tunnel" then
			local l = base:ToObjectSpace(p.CFrame)
			local h = p.Size / 2 * 0.92
			local poke = false
			if l.Y + p.Size.Y / 2 > 0.3 then -- floor-level parts are only seen from below
				for _, sx in { -1, 1 } do for _, sy in { -1, 1 } do for _, sz in { -1, 1 } do
					if not poke and outside(l:PointToWorldSpace(V(sx * h.X, sy * h.Y, sz * h.Z))) then poke = true end
				end end end
			end
			if poke then
				p.Transparency = 1; p.CanQuery = false; n += 1
				for _, g in p:GetChildren() do if g:IsA("SurfaceGui") then g.Enabled = false end end
				for _, d in p:GetDescendants() do if d:IsA("Decal") then d.Transparency = 1 end end
			end
		end
	end
	return n
end

-- build one of ReadyCarSpecs by id (or the spec table itself); extra fields in `over` win
function RB.fromSpec(idOrSpec, over)
	local spec = idOrSpec
	if type(idOrSpec) == "string" then
		for _, s in require(script.Parent.ReadyCarSpecs) do if s.id == idOrSpec then spec = s end end
	end
	assert(type(spec) == "table", "unknown ready car " .. tostring(idOrSpec))
	local s = table.clone(spec)
	s.attrs = table.clone(spec.attrs or {})
	for k, v in over or {} do
		if k == "attrs" then for a, b in v do s.attrs[a] = b end else s[k] = v end
	end
	s.name = s.name or s.id
	s.modelId = s.modelId or s.id
	return RB.build(s.src(), s)
end

---------------------------------------------------------------- signal lamps on the body's own light shapes
-- Indicators, reversing lights, brake lights and side repeaters are thin glowing strips laid just outside the
-- body's own lamp shapes, one strip per narrow column so they follow curved lamps. They are invisible until lit
-- (lens attributes for CarServer.glow: Role, OffTrans 1, OnTrans), so the car looks exactly the same when off.
local AMBER, RED, WHITE = rgb(255, 96, 0), rgb(255, 28, 28), rgb(255, 255, 248)
local function lens(holder, ch, cf, size, role, colour)
	local p = Instance.new("Part")
	p.Name = "SignalLens"
	p.Size = size
	p.CFrame = cf
	p.Material = Enum.Material.Neon
	p.Color = colour
	p.Transparency = 1
	p.Anchored = false; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.Massless = true; p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("Role", role)
	p:SetAttribute("OffMat", "Neon")
	p:SetAttribute("OffColor", colour); p:SetAttribute("DimColor", colour); p:SetAttribute("OnColor", colour)
	p:SetAttribute("OffTrans", 1); p:SetAttribute("DimTrans", 1); p:SetAttribute("OnTrans", 0.08)
	p:SetAttribute("RBLamp", true)
	p.Parent = holder
	weld(ch, p)
	return p
end

function RB.lamps(car)
	local ch = car.Chassis
	local base = ch.CFrame
	local body = car.Body
	local lights = car.Lights
	local list = {}
	for _, p in body:GetChildren() do if p:IsA("MeshPart") and p.Name ~= "LampCover" then table.insert(list, p) end end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = list
	local mn, mx = K.bboxLocal(base, list)
	-- the lamp shapes are scanned on their own: the collision shapes of the big panels are rough and cover them
	local lampList = {}
	for _, p in body:GetChildren() do
		if p.Name == "BodyTaillights" or p.Name == "BodyHeadlights" or p.Name == "BodyLights" then table.insert(lampList, p) end
	end
	local rl = RaycastParams.new(); rl.FilterType = Enum.RaycastFilterType.Include; rl.FilterDescendantsInstances = lampList
	-- old strips from an earlier run
	for _, d in lights:GetDescendants() do if d:GetAttribute("RBLamp") then d:Destroy() end end
	local STEP = 0.14
	local function isRed(c) return c.R > 0.3 and c.G < 0.3 and c.B < 0.3 end
	-- scan the front or back: cells[ix][iy] = { z, kind }
	local function scan(front)
		local dir = front and 1 or -1
		local pts = {}
		for x = mn.X + 0.1, mx.X - 0.1, STEP do
			for y = mn.Y + 0.2, mx.Y - 0.2, 0.1 do
				local r = workspace:Raycast(base:PointToWorldSpace(V(x, y, -dir * 30)), base:VectorToWorldSpace(V(0, 0, dir * 60)), rl)
				if r then
					local n = r.Instance.Name
					local q = base:PointToObjectSpace(r.Position)
					-- only surfaces facing forwards / backwards (not the tops of wings)
					local facing = base:VectorToObjectSpace(r.Normal).Z * -dir
					if facing > 0.35 and (n == "BodyTaillights" or n == "BodyHeadlights" or n == "BodyLights") then
						local kind = isRed(r.Instance.Color) and "red" or "white"
						if n == "BodyTaillights" then kind = "red" end
						table.insert(pts, { x = x, y = y, z = q.Z, kind = kind })
					end
				end
			end
			task.wait()
		end
		return pts
	end
	-- strips along the columns of a set of points
	local function strips(holder, pts, front, role, colour, maxH)
		if not holder or #pts == 0 then return 0 end
		local cols = {}
		for _, p in pts do
			local k = math.floor(p.x / STEP + 0.5)
			local c = cols[k]
			if not c then c = { x = p.x, y0 = p.y, y1 = p.y, z = p.z }; cols[k] = c end
			c.y0 = math.min(c.y0, p.y); c.y1 = math.max(c.y1, p.y)
			c.z = front and math.min(c.z, p.z) or math.max(c.z, p.z)
		end
		local n = 0
		for _, c in cols do
			local h = math.min(c.y1 - c.y0 + 0.12, maxH or 99)
			local yc = (c.y0 + c.y1) / 2
			local out = front and -0.05 or 0.05
			lens(holder, ch, base * CFrame.new(c.x, yc, c.z + out), V(STEP + 0.03, h, 0.06), role, colour)
			n += 1
		end
		return n
	end
	local function side(pts, s) local t = {} for _, p in pts do if (p.x < 0) == (s < 0) then table.insert(t, p) end end return t end
	local function of(pts, kind) local t = {} for _, p in pts do if p.kind == kind then table.insert(t, p) end end return t end
	local function band(pts, s, fromOuter, frac)
		-- the outer (fromOuter) or inner part of a side's lamp, by width
		if #pts == 0 then return {} end
		local a, b = math.huge, -math.huge
		for _, p in pts do local ax = math.abs(p.x); a = math.min(a, ax); b = math.max(b, ax) end
		local cut = fromOuter and (b - (b - a) * frac) or (a + (b - a) * frac)
		local t = {}
		for _, p in pts do
			local ax = math.abs(p.x)
			if (fromOuter and ax >= cut) or (not fromOuter and ax <= cut) then table.insert(t, p) end
		end
		return t
	end
	local rear, frontPts = scan(false), scan(true)
	-- keep only the lamp surface near the very end of the car (the scans also see lamp shapes elsewhere)
	local function nearEnd(pts, front)
		if #pts == 0 then return pts end
		local e = front and math.huge or -math.huge
		for _, p in pts do e = front and math.min(e, p.z) or math.max(e, p.z) end
		local t = {}
		for _, p in pts do if math.abs(p.z - e) < 2.2 then table.insert(t, p) end end
		return t
	end
	rear, frontPts = nearEnd(rear, false), nearEnd(frontPts, true)
	-- one neat lamp at the outer / inner end of a side's lamp cluster
	local function pill(holder, pts, s, outer, front, colour, w)
		if not holder or #pts == 0 then return 0 end
		local best = outer and -math.huge or math.huge
		for _, p in pts do local ax = math.abs(p.x); best = outer and math.max(best, ax) or math.min(best, ax) end
		local inX = (outer and best - 0.45) or (best + 0.45)
		local sel = {}
		for _, p in pts do
			local ax = math.abs(p.x)
			if (outer and ax >= best - 0.5) or (not outer and ax <= best + 0.5) then table.insert(sel, p) end
		end
		local y0, y1, z = math.huge, -math.huge, front and math.huge or -math.huge
		for _, p in sel do
			y0 = math.min(y0, p.y); y1 = math.max(y1, p.y)
			z = front and math.min(z, p.z) or math.max(z, p.z)
		end
		local h = math.clamp((y1 - y0) * 0.7, 0.14, 0.3)
		local cx = s * ((outer and best - (w or 0.45) / 2 - 0.05) or (best + (w or 0.45) / 2 + 0.05))
		local cy = (y0 + y1) / 2
		lens(holder, ch, base * CFrame.new(cx, cy, z + (front and -0.06 or 0.06)), V(w or 0.45, h, 0.06), "Lamp", colour)
		return 1
	end
	local report = {}
	for _, s in { -1, 1 } do
		local nm = s < 0 and "Left" or "Right"
		local r = side(rear, s)
		local red = of(r, "red")
		if #red == 0 then red = r end
		local nb = strips(lights:FindFirstChild("TailLight_" .. nm), red, false, "Brake", RED)
		local ni = pill(lights:FindFirstChild("Indicator_Rear" .. nm), red, s, true, false, AMBER, 0.45)
		local nr = pill(lights:FindFirstChild("ReverseLight_" .. nm), red, s, false, false, WHITE, 0.4)
		local f = side(frontPts, s)
		local nf = pill(lights:FindFirstChild("Indicator_Front" .. nm), f, s, true, true, AMBER, 0.4)
		-- side repeater on the front wing, just behind the wheel arch
		local sideHolder = lights:FindFirstChild("Indicator_Side" .. nm)
		local ns = 0
		if sideHolder then
			local zf = -(car:GetAttribute("Wheelbase") or 8) / 2 + (car:GetAttribute("WheelRadius") or 1.4) + 0.45
			-- on the wing just above the top of the wheel arch
			local R = car:GetAttribute("WheelRadius") or 1.4
			local y = math.max(R * 0.55, (car:GetAttribute("GroundY") or (-R - 0.2)) + 2 * R + 0.35)
			local hit = workspace:Raycast(base:PointToWorldSpace(V(s * 12, y, zf)), base:VectorToWorldSpace(V(-s * 12, 0, 0)), rp)
			if hit then
				local q = base:PointToObjectSpace(hit.Position)
				lens(sideHolder, ch, base * CFrame.new(q.X + s * 0.04, q.Y, q.Z), V(0.06, 0.14, 0.5), "Lamp", AMBER)
				ns = 1
			end
		end
		table.insert(report, string.format("%s brake %d ind %d/%d/%d rev %d", nm, nb, nf, ns, ni, nr))
	end
	-- the old holder parts stay invisible (the strips glow instead)
	for _, p in lights:GetChildren() do
		if p:IsA("BasePart") then
			p.Transparency = 1
			p:SetAttribute("HideWhenOff", nil)
			p:SetAttribute("HideAlways", true)
			local sm = p:FindFirstChildOfClass("SpecialMesh"); if sm then sm:Destroy() end
		end
	end
	return table.concat(report, " | ")
end

-- build one of ReadyCarSpecs by id (or the spec table itself); extra fields in `over` win
function RB.fromSpec(idOrSpec, over)
	local spec = idOrSpec
	if type(idOrSpec) == "string" then
		for _, s in require(script.Parent.ReadyCarSpecs) do if s.id == idOrSpec then spec = s end end
	end
	assert(type(spec) == "table", "unknown ready car " .. tostring(idOrSpec))
	local s = table.clone(spec)
	s.attrs = table.clone(spec.attrs or {})
	for k, v in over or {} do
		if k == "attrs" then for a, b in v do s.attrs[a] = b end else s[k] = v end
	end
	s.name = s.name or s.id
	s.modelId = s.modelId or s.id
	return RB.build(s.src(), s)
end

---------------------------------------------------------------- other creators' cars (any layout: A-Chassis etc.)
-- RB.prepare(src, spec) -> body Model laid out like a Roblox body (front = -Z of its pivot, wheels in FL/FR/RL/RR
-- models with a "tire" each, parts renamed body / glass / headlights / tail_light / light_housing / light_glass / trim),
-- seatUp (driver seat height above the bottom of the body). Only visible parts are copied: no scripts, seats, decals,
-- text, number plates, badges or the original cabin.
local DROP_WORDS = { "interior", "seat", "dash", "steer", "pedal", "gauge", "speedo", "plate", "licen", "logo", "badge",
	"emblem", "text", "letter", "sticker", "decal", "sign", "gear", "shifter", "radio", "screen", "display", "mirrorpart",
	"belt", "airbag", "carpet", "cluster", "needle", "hud", "handbrake", "knob", "vent", "stalk", "driver", "passenger" }
local function dropName(n)
	n = n:lower()
	-- (round 47) the windscreen is not a screen
	if n:find("windscreen") or n:find("windshield") then return false end
	for _, w in DROP_WORDS do
		-- "Driver Door" / "Passenger Door" are the outside of the car: keep them
		if n:find(w, 1, true) and not ((w == "driver" or w == "passenger") and n:find("door", 1, true)) then return true end
	end
	return false
end
local function keepChildren(c)
	for _, k in c:GetChildren() do
		if not (k:IsA("SurfaceAppearance") or k:IsA("SpecialMesh") or k:IsA("BlockMesh") or k:IsA("CylinderMesh")) then k:Destroy() end
	end
end
local function maxDim(p) return math.max(p.Size.X, p.Size.Y, p.Size.Z) end
local function bright(c) return (c.R + c.G + c.B) / 3 end

function RB.prepare(src, spec)
	spec = spec or {}
	-- 1. forward direction: the driver's seat faces forwards
	local seat
	for _, d in src:GetDescendants() do
		if d:IsA("VehicleSeat") then seat = d break end
	end
	if not seat then
		for _, d in src:GetDescendants() do if d:IsA("Seat") and d.Name:lower():find("drive") then seat = d break end end
	end
	local vis = {}
	for _, d in src:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.98 and not d:IsA("Seat") and not d:IsA("VehicleSeat") and not d:IsA("Terrain") then
			table.insert(vis, d)
		end
	end
	local fwd = spec.forward or (seat and seat.CFrame.LookVector) or Vector3.new(0, 0, -1)
	fwd = V(fwd.X, 0, fwd.Z).Unit
	local c0 = src:GetBoundingBox().Position
	local frame = CFrame.lookAt(c0, c0 + fwd)
	-- 2. wheels: physical wheels named FL/FR/RL/RR, or parts named like wheels / tyres / rims
	local cand = {}
	for _, d in src:GetDescendants() do
		if d:IsA("BasePart") then
			local n = d.Name:lower()
			local named = d.Name == "FL" or d.Name == "FR" or d.Name == "RL" or d.Name == "RR" or n == "wheel"
			local looks = (n:find("wheel") or n:find("tire") or n:find("tyre") or n:find("rim")) and not n:find("steer") and not n:find("arch") and not n:find("well")
			if (named or (looks and d.Transparency < 0.98)) and maxDim(d) > 1.2 and maxDim(d) < 7 then table.insert(cand, d) end
		end
	end
	-- centre the frame on the wheels themselves (stray props would pull a bounding box centre sideways)
	do
		local named4 = {}
		for _, p in cand do if p.Name == "FL" or p.Name == "FR" or p.Name == "RL" or p.Name == "RR" then named4[p.Name] = p end end
		local s, n = V(0, 0, 0), 0
		if named4.FL and named4.FR and named4.RL and named4.RR then
			for _, p in named4 do s += p.Position; n += 1 end
		else
			for _, p in cand do s += p.Position; n += 1 end
		end
		if n > 0 then c0 = s / n; frame = CFrame.lookAt(c0, c0 + fwd) end
	end
	local mnY = math.huge
	for _, p in vis do
		-- real height of a rotated part (a tilted light strip once made the car's bottom look 3 studs too low)
		local up = frame.UpVector
		local cf = p.CFrame
		local hy = math.abs(cf.RightVector:Dot(up)) * p.Size.X / 2 + math.abs(cf.UpVector:Dot(up)) * p.Size.Y / 2 + math.abs(cf.LookVector:Dot(up)) * p.Size.Z / 2
		mnY = math.min(mnY, frame:PointToObjectSpace(p.Position).Y - hy)
	end
	local quads = {}
	for _, p in cand do
		local l = frame:PointToObjectSpace(p.Position)
		if l.Y - mnY < 4.5 then
			local key = (l.Z < 0 and "F" or "R") .. (l.X < 0 and "L" or "R")
			local q = quads[key]
			if not q or maxDim(p) > maxDim(q) + 0.05 then quads[key] = p end
		end
	end
	-- a wheel that's missing (odd names) is found by mirroring the one on the other side
	local mirror = { FL = "FR", FR = "FL", RL = "RR", RR = "RL" }
	local ghosts = {}
	for _, k in { "FL", "FR", "RL", "RR" } do
		if not quads[k] and quads[mirror[k]] then
			local o = quads[mirror[k]]
			local l = frame:PointToObjectSpace(o.Position)
			local want = frame:PointToWorldSpace(V(-l.X, l.Y, l.Z))
			local best, bd = nil, math.huge
			for _, p in vis do
				local d = (p.Position - want).Magnitude
				if d < maxDim(o) * 0.6 and math.abs(maxDim(p) - maxDim(o)) < maxDim(o) * 0.25 and d < bd then best, bd = p, d end
			end
			if best then quads[k] = best
			else
				-- an invisible stand-in at the mirrored spot
				local g = Instance.new("Part"); g.Size = o.Size; g.CFrame = CFrame.new(want); g.Transparency = 1; g.Name = k
				quads[k] = g; table.insert(ghosts, g)
			end
		end
	end
	for _, k in { "FL", "FR", "RL", "RR" } do assert(quads[k], "no wheel found at " .. k) end
	-- one wheel picked up something bigger (a wheel arch, a spare): use the size the others agree on
	local ds = {}
	for _, p in quads do table.insert(ds, maxDim(p)) end
	table.sort(ds)
	local med = (ds[2] + ds[3]) / 2
	for key, p in quads do
		if maxDim(p) > med * 1.2 then
			local l0 = frame:PointToObjectSpace(p.Position)
			local best
			for _, c in cand do
				local l = frame:PointToObjectSpace(c.Position)
				local k2 = (l.Z < 0 and "F" or "R") .. (l.X < 0 and "L" or "R")
				if k2 == key and maxDim(c) <= med * 1.2 and (not best or maxDim(c) > maxDim(best)) then best = c end
			end
			if best then quads[key] = best end
		end
	end
	-- the car's footprint from its wheels: stray parts far outside it (spare props in the model) are left out
	do
		local ls = {}
		for k, p in quads do ls[k] = frame:PointToObjectSpace(p.Position) end
		local tw = (math.abs(ls.FL.X - ls.FR.X) + math.abs(ls.RL.X - ls.RR.X)) / 2
		local wb = (math.abs(ls.FL.Z - ls.RL.Z) + math.abs(ls.FR.Z - ls.RR.Z)) / 2
		local cx = (ls.FL.X + ls.FR.X + ls.RL.X + ls.RR.X) / 4
		local cz = (ls.FL.Z + ls.FR.Z + ls.RL.Z + ls.RR.Z) / 4
		local wy = (ls.FL.Y + ls.FR.Y + ls.RL.Y + ls.RR.Y) / 4
		local kept = {}
		for _, p in vis do
			local l = frame:PointToObjectSpace(p.Position)
			if math.abs(l.X - cx) < tw / 2 + 2.4 and math.abs(l.Z - cz) < wb / 2 + 7 and l.Y < wy + 9 and l.Y > wy - 4 and maxDim(p) < wb + 14 then
				table.insert(kept, p)
			end
		end
		vis = kept
	end
	local wheelSets = {}
	local inWheel = {}
	for key, tyre in quads do
		local D = maxDim(tyre)
		local set = {}
		for _, p in vis do
			if (p.Position - tyre.Position).Magnitude < D * 0.62 and maxDim(p) <= D * 1.15 then
				table.insert(set, p); inWheel[p] = key
			end
		end
		wheelSets[key] = { tyre = tyre, parts = set, D = D }
	end
	-- 3. copy the visible parts
	local body = Instance.new("Model"); body.Name = "Body"
	local holders = {}
	for key, ws in wheelSets do
		local m = Instance.new("Model"); m.Name = key; m.Parent = body; holders[key] = m
		-- the tyre: the biggest visible part in the set (the physical wheel may be invisible)
		local big
		for _, p in ws.parts do if not big or maxDim(p) > maxDim(big) then big = p end end
		for _, p in ws.parts do
			local c = p:Clone(); keepChildren(c)
			c.Anchored = true
			c.Name = (p == big) and "tire" or (key:lower() .. "_wheel")
			c.Parent = m
		end
		if not big then
			-- nothing visible: use the physical wheel's size for the tyre (invisible)
			local c = ws.tyre:Clone(); keepChildren(c); c.Anchored = true; c.Name = "tire"; c.Transparency = 1; c.Parent = m
		end
	end
	local others = {}
	for _, p in vis do
		if not inWheel[p] and not dropName(p.Name) and not (p.Parent and dropName(p.Parent.Name)) then
			local c = p:Clone(); keepChildren(c)
			c.Anchored = true
			c.Parent = body
			table.insert(others, { src = p, c = c })
		end
	end
	-- 4. what is each part?
	local function isGlass(p)
		local n = p.Name:lower()
		if n:find("paint") then return false end
		if p.Material == Enum.Material.Glass and p.Transparency < 0.05 and p:FindFirstChildOfClass("SurfaceAppearance") then return false end
		-- some creators paint the body with the Glass material (for the shine): solid and light-coloured = paint
		if p.Material == Enum.Material.Glass and p.Transparency < 0.05 and bright(p.Color) > 0.55 and not (n:find("glass") or n:find("window") or n:find("wind"))
			and not (n:find("light") or n:find("lamp")) then return false end
		return p.Material == Enum.Material.Glass or n:find("glass") or n:find("window") or n:find("windshield") or n:find("windscreen")
			or (p.Transparency > 0.15 and p.Transparency < 0.98 and p.Material ~= Enum.Material.Neon)
	end
	local function isLight(p)
		local n = p.Name:lower()
		return p.Material == Enum.Material.Neon or n:find("light") or n:find("lamp") or n:find("led") or n:find("drl")
			or n:find("indicator") or n:find("blinker") or n:find("signal") or n:find("reverse") or n:find("brake")
	end
	local function isRed(c) return c.R > 0.35 and c.G < 0.3 and c.B < 0.3 end
	-- the paint colour: the colour covering the most surface among solid body parts (not black / glass / lights)
	local area = {}
	local function textured(p) return (p:IsA("MeshPart") and p.TextureID ~= "") or p:FindFirstChildOfClass("SurfaceAppearance") ~= nil end
	local named = {}
	local function namedPaint(p) local n = p.Name:lower(); return (n:find("paint") or ((n == "color" or n == "colour") and spec.paintNamed)) and not textured(p) end
	local strict = false -- (sources whose paint shells are named "Color": only those are paint, not every part of that colour)
	for _, e in others do if namedPaint(e.c) then table.insert(named, e.c); local n = e.c.Name:lower(); if (n == "color" or n == "colour") and spec.paintNamed then strict = true end end end
	for _, e in (#named > 0 and {} or others) do
		local p = e.c
		if not isGlass(p) and not isLight(p) and not textured(p) and bright(p.Color) > 0.15 then
			local s = p.Size
			local a = s.X * s.Y + s.Y * s.Z + s.X * s.Z
			local k = string.format("%d_%d_%d", math.floor(p.Color.R * 12 + 0.5), math.floor(p.Color.G * 12 + 0.5), math.floor(p.Color.B * 12 + 0.5))
			area[k] = area[k] or { a = 0, c = p.Color }
			area[k].a += a
		end
	end
	local paintC, bestA = nil, 0
	for _, v in area do if v.a > bestA then bestA, paintC = v.a, v.c end end
	if #named > 0 then
		local big
		for _, p in named do if not big or maxDim(p) > maxDim(big) then big = p end end
		paintC = big.Color
	end
	if spec.paintColour then paintC = spec.paintColour end
	local function near(a, b) return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.12 end
	for _, e in others do
		local p = e.c
		local l = frame:PointToObjectSpace(p.Position)
		if isGlass(p) then
			p.Name = (isLight(p) or p.Name:lower():find("light")) and "light_glass" or "glass"
		elseif isLight(p) then
			if isRed(p.Color) then p.Name = "tail_light"
			elseif l.Z < 0 and bright(p.Color) > 0.55 then p.Name = "headlights"
			else p.Name = "light_housing" end
		elseif (not strict and paintC and near(p.Color, paintC) and not textured(p)) or namedPaint(p) then
			p.Name = "body"
		else
			p.Name = "trim"
		end
	end
	-- (round 47) bodies painted through textures / SurfaceAppearances: nothing matched above, so the paint is the
	-- colour covering the most surface counting textured parts too
	do
		local any = false
		for _, e in others do if e.c.Name == "body" then any = true break end end
		if not any then
			local area2 = {}
			for _, e in others do
				local p = e.c
				if p.Name == "trim" and bright(p.Color) > 0.08 then
					local s3 = p.Size
					local a = s3.X * s3.Y + s3.Y * s3.Z + s3.X * s3.Z
					local k = string.format("%d_%d_%d", math.floor(p.Color.R * 12 + 0.5), math.floor(p.Color.G * 12 + 0.5), math.floor(p.Color.B * 12 + 0.5))
					area2[k] = area2[k] or { a = 0, c = p.Color }
					area2[k].a += a
				end
			end
			local c2, a2 = nil, 0
			for _, v in area2 do if v.a > a2 then a2, c2 = v.a, v.c end end
			if c2 then
				for _, e in others do if e.c.Name == "trim" and near(e.c.Color, c2) then e.c.Name = "body" end end
				paintC = c2
			end
		end
	end
	-- 5. the original cabin: solid parts that sit wholly inside the window area
	local gl = {}
	do
		-- a see-through shell over the whole car (some creators add one for the shine) is not the windows
		local vmn, vmx = K.bboxLocal(frame, vis)
		local carLen = vmx.Z - vmn.Z
		for _, e in others do
			if e.c.Name == "glass" then
				local a1, b1 = K.bboxLocal(frame, { e.c })
				if b1.Z - a1.Z < carLen * 0.7 then table.insert(gl, e.c) end
			end
		end
	end
	local removed = 0
	if #gl > 0 then
		local gmn, gmx = K.bboxLocal(frame, gl)
		-- the body's own sides (big panels only, so mirrors don't widen it): door skins touch these and must stay
		local bigP = {}
		for _, e in others do if e.c.Parent and maxDim(e.c) > 2.5 and e.c.Name ~= "glass" then table.insert(bigP, e.c) end end
		local smn, smx = gmn, gmx
		if #bigP > 0 then smn, smx = K.bboxLocal(frame, bigP) end
		if spec.symSides then
			-- (a stray big panel far out on one side made that side's door skins look like cabin parts)
			local w = math.min(-smn.X, smx.X); smn = V(-w, smn.Y, smn.Z); smx = V(w, smx.Y, smx.Z)
			local g = math.min(-gmn.X, gmx.X); gmn = V(-g, gmn.Y, gmn.Z); gmx = V(g, gmx.Y, gmx.Z)
		end
		for _, e in others do
			local p = e.c
			if p.Parent and p.Name ~= "glass" and p.Name ~= "light_glass" then
				local a, b = K.bboxLocal(frame, { p })
				if a.X > gmn.X + 0.35 and b.X < gmx.X - 0.35 and a.Z > gmn.Z + 0.3 and b.Z < gmx.Z - 0.3 and b.Y < gmx.Y - 0.15 and a.Y > mnY + 0.6
					and a.X > smn.X + 0.6 and b.X < smx.X - 0.6 then
					p:Destroy(); removed += 1
				end
			end
		end
	end
	-- the original car's own light glows (invisible Neon parts that light up): exact lamp shapes for our lamps
	local bmn, bmx = K.bboxLocal(frame, vis)
	local len = bmx.Z - bmn.Z
	-- floating bits (mirrors of opened doors, camera props): small parts that don't touch any big panel
	do
		local boxes, bigs = {}, {}
		for _, e in others do
			if e.c.Parent then
				local a, b = K.bboxLocal(frame, { e.c })
				boxes[e.c] = { a, b }
				if maxDim(e.c) > 2 then table.insert(bigs, e.c) end
			end
		end
		local pad = 0.25
		for _, e in (spec.keepSmall and {} or others) do
			local p = e.c
			if p.Parent and maxDim(p) <= 2 then
				local a, b = boxes[p][1], boxes[p][2]
				local touching = false
				for _, q in bigs do
					local c, d = boxes[q][1], boxes[q][2]
					if a.X - pad < d.X and b.X + pad > c.X and a.Y - pad < d.Y and b.Y + pad > c.Y and a.Z - pad < d.Z and b.Z + pad > c.Z then touching = true break end
				end
				if not touching then p:Destroy() end
			end
		end
	end
	-- badges: small pieces in the middle of the nose or tail
	local badges = 0
	for _, e in (spec.keepSmall and {} or others) do
		local p = e.c
		local thin = math.min(p.Size.X, p.Size.Y, p.Size.Z) < 0.12 and maxDim(p) < 2.6 -- number plates
		if p.Parent and (maxDim(p) < 1.0 or thin) and p.Name ~= "glass" and p.Name ~= "light_glass" and not p.Name:find("light") then
			local l = frame:PointToObjectSpace(p.Position)
			if math.abs(l.X) < 0.7 and (l.Z < bmn.Z + 1.6 or l.Z > bmx.Z - 1.6) then p:Destroy(); badges += 1 end
		end
	end
	local SKIP = { "dome", "ambient", "interior", "dash", "screen", "sensor", "button", "speaker", "warn", "cabin", "courtesy", "puddle", "glove", "trunk light", "boot light" }
	local nsig = 0
	for _, d in src:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency >= 0.98 and d.Material == Enum.Material.Neon and maxDim(d) < 6 and not inWheel[d] then
			local path = (d.Name .. "/" .. (d.Parent and d.Parent.Name or "") .. "/" .. (d.Parent and d.Parent.Parent and d.Parent.Parent.Name or "")):lower()
			local skip = false
			for _, w in SKIP do if path:find(w, 1, true) then skip = true end end
			local l = frame:PointToObjectSpace(d.Position)
			local atEnd = math.abs(l.Z - (bmn.Z + bmx.Z) / 2) > len * 0.3
			if not skip then
				local c = d.Color
				local amber = c.R > 0.6 and c.G > 0.25 and c.G < 0.75 and c.B < 0.3
				local kind
				if path:find("brake") then kind = "brake"
				elseif path:find("rev") then kind = "rev"
				elseif path:find("ind") or path:find("sig") or path:find("turn") or path:find("blink") or path:find("side") or path:match("^si%d") or amber then kind = "ind"
				elseif path:find("high") then kind = "high"
				elseif path:find("run") or path:find("drl") or path:find("day") then kind = "drl"
				elseif path:find("low") or path:find("head") or path:find("front") or path:find("main") then kind = "low"
				elseif path:find("tail") or path:find("rear") then kind = "tail"
				elseif isRed(c) then kind = "tail"
				elseif bright(c) > 0.6 then kind = l.Z < 0 and "low" or "rev" end
				if kind and (atEnd or kind == "ind") then
					local cl = d:Clone(); keepChildren(cl)
					cl.Anchored = true; cl.Name = "sig_" .. kind; cl.Parent = body
					nsig += 1
				end
			end
		end
	end
	-- extra names to drop for this car
	for _, n in spec.dropSrcNames or {} do
		for _, e in others do if e.c.Parent and e.src.Name == n then e.c:Destroy() end end
	end
	-- 6. pivot: wheel centre, facing forwards
	local ctr = V(0, 0, 0)
	for _, ws in wheelSets do ctr += ws.tyre.Position / 4 end
	body.WorldPivot = CFrame.lookAt(ctr, ctr + fwd)
	local seatUp
	if seat then
		local bmn = K.bboxLocal(body.WorldPivot, (function() local t = {} for _, d in body:GetDescendants() do if d:IsA("BasePart") then table.insert(t, d) end end return t end)())
		seatUp = body.WorldPivot:PointToObjectSpace(seat.Position).Y - bmn.Y
	end
	return body, seatUp, { paint = paintC, removedCabin = removed, wheels = wheelSets, signals = nsig }
end

-- the original car's own light glows (sig_* parts from RB.prepare) become our lamps: they replace the strips
-- RB.lamps made for that kind of lamp. Kinds: low, high, drl (headlights), tail, brake, rev, ind.
function RB.signals(car)
	local ch = car.Chassis
	local base = ch.CFrame
	local lights = car.Lights
	local sigs = {}
	for _, p in car.Body:GetChildren() do if p.Name:match("^sig_") then table.insert(sigs, p) end end
	if #sigs == 0 then return "none" end
	local have = {}
	for _, p in sigs do have[p.Name:sub(5)] = true end
	local function clearStrips(prefix)
		for _, h in lights:GetChildren() do
			if h.Name:match(prefix) then for _, l in h:GetChildren() do if l:GetAttribute("RBLamp") then l:Destroy() end end end
		end
	end
	if have.ind then clearStrips("^Indicator_") end
	if have.rev then clearStrips("^ReverseLight_") end
	if have.brake or have.tail then clearStrips("^TailLight_") end
	local counts = {}
	for _, p in sigs do
		local kind = p.Name:sub(5)
		local l = base:PointToObjectSpace(p.Position)
		local sideName = l.X < 0 and "Left" or "Right"
		local front = l.Z < 0
		local holderName, role, dim, col
		if kind == "low" or kind == "high" or kind == "drl" then
			holderName = "Headlight_" .. sideName
			role = kind == "low" and "Low" or (kind == "high" and "High" or "DRL")
			col = p.Color
		elseif kind == "tail" then holderName = "TailLight_" .. sideName; role = "Tail"; dim = 0.45
		elseif kind == "brake" then holderName = "TailLight_" .. sideName; role = "Brake"
		elseif kind == "rev" then holderName = "ReverseLight_" .. sideName; role = "Lamp"; col = WHITE
		elseif kind == "ind" then
			local sideMid = math.abs(l.Z) < (car:GetAttribute("Wheelbase") or 8) / 2
			holderName = "Indicator_" .. (sideMid and "Side" or (front and "Front" or "Rear")) .. sideName
			role = "Lamp"; col = AMBER
		end
		local holder = holderName and lights:FindFirstChild(holderName)
		if holder then
			col = col or p.Color
			p.Name = "SignalLens"
			p.Material = Enum.Material.Neon
			p.Transparency = 1
			p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.Massless = true; p.CastShadow = false
			p:SetAttribute("Paint", nil)
			p:SetAttribute("Role", role)
			p:SetAttribute("OffMat", "Neon")
			p:SetAttribute("OffColor", col); p:SetAttribute("DimColor", col); p:SetAttribute("OnColor", col)
			p:SetAttribute("OffTrans", 1); p:SetAttribute("DimTrans", dim or 0.5); p:SetAttribute("OnTrans", 0.1)
			p:SetAttribute("RBLamp", true)
			p.Parent = holder
			counts[kind] = (counts[kind] or 0) + 1
		else
			p:Destroy()
		end
	end
	local t = {} for k, v in counts do table.insert(t, k .. ":" .. v) end
	return table.concat(t, " ")
end

-- bodies with no lamp pieces at all (lamps only painted in the texture): lamps placed where they normally are
-- (corners of the nose and tail), only for the kinds that have nothing yet. Invisible until lit.
function RB.estimateLamps(car)
	local ch = car.Chassis
	local base = ch.CFrame
	local lights = car.Lights
	local function has(prefix, roles)
		for _, h in lights:GetChildren() do
			if h.Name:match(prefix) then
				for _, l in h:GetChildren() do
					if l:IsA("BasePart") and l:GetAttribute("Role") and (not roles or roles[l:GetAttribute("Role")]) then return true end
				end
			end
		end
		return false
	end
	local list = {}
	for _, p in car.Body:GetChildren() do if p:IsA("MeshPart") or p:IsA("Part") or p:IsA("UnionOperation") then if p.Transparency < 0.98 and p.Name ~= "LampCover" then table.insert(list, p) end end end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = list
	local mn, mx = K.bboxLocal(base, list)
	local glass = K.named(car.Body, "BodyGlass")
	local gmn = #glass > 0 and K.bboxLocal(base, glass) or V(0, mx.Y - 1.5, 0)
	local halfW = (mx.X - mn.X) / 2
	local function surf(x, y, front)
		local dir = front and 1 or -1
		local r = workspace:Raycast(base:PointToWorldSpace(V(x, y, -dir * 30)), base:VectorToWorldSpace(V(0, 0, dir * 60)), rp)
		return r and base:PointToObjectSpace(r.Position).Z
	end
	local made = {}
	local function put(holderName, x, y, front, size, role, colour, dim)
		local h = lights:FindFirstChild(holderName)
		if not h then return end
		-- the beam must land on the right end of the car (low supercar tails / noses sit below the first height
		-- tried, and the beam then flew over them onto the far end): step down until it does
		local z
		local y0 = y
		-- (cars whose glass reaches low: start from 40% of the body height instead)
		if y0 <= mn.Y + 0.6 then y0 = mn.Y + (mx.Y - mn.Y) * 0.4 end
		-- rounded corners: the beam may slip past at the outer edge, so step inward too
		for _, inward in { 0, 0.6, 1.2, 1.8 } do
			local xx = x - math.sign(x) * inward
			local yy = y0
			while yy > mn.Y + 0.5 do
				local zz = surf(xx, yy, front)
				if zz and ((front and zz < mn.Z * 0.6) or (not front and zz > mx.Z * 0.6)) then z = zz break end
				yy -= 0.25
			end
			if z then x, y = xx, yy break end
		end
		if not z then return end
		local p = lens(h, ch, base * CFrame.new(x, y, z + (front and -0.06 or 0.06)), size, role, colour)
		if dim then p:SetAttribute("DimTrans", dim) end
		table.insert(made, holderName)
	end
	local yTail = gmn.Y - 0.5
	local yHead = math.min(gmn.Y - 0.9, mn.Y + (mx.Y - mn.Y) * 0.42)
	local needTail = not has("^TailLight_")
	local needHead = not has("^Headlight_")
	local needIndF = not has("^Indicator_Front")
	local needIndR = not has("^Indicator_Rear")
	local needRev = not has("^ReverseLight_")
	for _, s in { -1, 1 } do
		local nm = s < 0 and "Left" or "Right"
		local xo = s * (halfW - 0.95)
		if needTail then
			put("TailLight_" .. nm, xo, yTail, false, V(1.1, 0.34, 0.06), "Tail", RED, 0.45)
		end
		if needRev then put("ReverseLight_" .. nm, s * (halfW - 1.75), yTail, false, V(0.4, 0.26, 0.06), "Lamp", WHITE) end
		if needIndR then put("Indicator_Rear" .. nm, s * (halfW - 0.3), yTail, false, V(0.36, 0.26, 0.06), "Lamp", AMBER) end
		if needIndF then put("Indicator_Front" .. nm, s * (halfW - 0.35), yHead, true, V(0.36, 0.24, 0.06), "Lamp", AMBER) end
		if needHead then
			put("Headlight_" .. nm, xo, yHead, true, V(1.15, 0.36, 0.06), "Low", rgb(255, 250, 238))
		end
	end
	-- the brake lights use the tail lamps at full brightness
	if needTail then
		for _, h in lights:GetChildren() do
			if h.Name:match("^TailLight_") then for _, l in h:GetChildren() do if l:GetAttribute("Role") == "Tail" then l:SetAttribute("Role", "Tail") end end end
		end
	end
	return #made
end

---------------------------------------------------------------- AI traffic cars (body only)
-- RB.trafficTemplate(src, spec) -> a ServerStorage.TrafficCars template like "Car": an invisible Hull box
-- (the physics), the body welded on (no collisions, no cabin, dark windows), brake / indicator lamps that are
-- only seen while lit (HideWhenOff, TrafficServer.setLamp). spec: name, length, forward.
function RB.trafficTemplate(src, spec)
	local body, _, info = RB.prepare(src, spec)
	local ps = {}
	for _, d in body:GetDescendants() do
		if d:IsA("BasePart") then
			-- traffic cars drop tiny details (fewer parts = smoother on phones)
			if d.Name:match("^sig_") or (maxDim(d) < (spec.minPart or 0.45) and d.Name ~= "tire") then d:Destroy() else table.insert(ps, d) end
		end
	end
	local piv = body.WorldPivot
	local a, b = K.bboxLocal(piv, ps)
	local sc = (spec.length or 16.5) / (b.Z - a.Z)
	body:ScaleTo(body:GetScale() * sc)
	piv = body.WorldPivot
	ps = {}
	for _, d in body:GetDescendants() do if d:IsA("BasePart") then table.insert(ps, d) end end
	a, b = K.bboxLocal(piv, ps)
	-- wheel size (tyres) after scaling
	local D = 0
	for _, k in { "FL", "FR", "RL", "RR" } do
		local t = body:FindFirstChild(k) and body[k]:FindFirstChild("tire")
		if t then D += maxDim(t) / 4 end
	end
	if D == 0 then D = 2.6 end
	-- the road is y = 0 in the template; wheel centres at D/2; the hull hovers like the old traffic cars (1.08)
	local model = Instance.new("Model")
	model.Name = spec.name
	body:PivotTo(CFrame.new(0, D / 2, 0))
	a, b = K.bboxLocal(CFrame.new(), ps)
	local len, wid = b.Z - a.Z, b.X - a.X
	local hull = Instance.new("Part")
	hull.Name = "Hull"
	hull.Size = V(math.max(4, wid - 0.8), 1.2, math.max(8, len - 0.8))
	hull.CFrame = CFrame.new(0, 1.08, (a.Z + b.Z) / 2)
	hull.Transparency = 1
	hull.TopSurface = Enum.SurfaceType.Smooth; hull.BottomSurface = Enum.SurfaceType.Smooth
	hull.Parent = model
	model.PrimaryPart = hull
	local function isGlassName(n) return n == "glass" or n == "light_glass" end
	for _, p in ps do
		if p.Parent then
			p.Anchored = false; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.Massless = true
			if p.Name == "glass" then
				p.Material = Enum.Material.Glass; p.Color = rgb(28, 32, 38); p.Transparency = 0.2; p.Reflectance = 0.1
			elseif p.Name == "light_glass" then
				p.Transparency = math.max(p.Transparency, 0.6)
			elseif p.Material == Enum.Material.Neon then
				if p.Color.R > 0.35 and p.Color.G < 0.3 then p.Color = rgb(110, 10, 14) end
				p.Material = Enum.Material.SmoothPlastic
			end
			pcall(function() p.DoubleSided = false end)
			p.Parent = model
			local w = Instance.new("WeldConstraint"); w.Part0 = hull; w.Part1 = p; w.Parent = p
		end
	end
	body:Destroy()
	-- lamps: on the back / front of the body, found with rays (the template is put in the world for this)
	local tmpF = Instance.new("Folder"); tmpF.Name = "TrafficTemplateBuild"; tmpF.Parent = workspace
	model:TranslateBy(V(0, 600, 0))
	model.Parent = tmpF
	local base = CFrame.new(0, 600, 0)
	local list = {}
	for _, p in model:GetChildren() do if p:IsA("BasePart") and p ~= hull and p.Transparency < 0.95 then table.insert(list, p) end end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = list
	local function surfZ(x, y, front)
		local dir = front and 1 or -1
		local r = workspace:Raycast(base:PointToWorldSpace(V(x, y, -dir * 40)), V(0, 0, dir * 80), rp)
		return r and base:PointToObjectSpace(r.Position).Z
	end
	local halfW = wid / 2
	local h = b.Y - a.Y
	local yRear, yFront = a.Y + h * 0.5, a.Y + h * 0.36
	local function lamp(name, x, y, front, size, colour, hide)
		local z = surfZ(x, y, front)
		if not z then z = front and a.Z or b.Z end
		local p = Instance.new("Part")
		p.Name = name; p.Size = size; p.Color = colour; p.Material = Enum.Material.SmoothPlastic
		p.CFrame = base * CFrame.new(x, y, z + (front and -0.06 or 0.06))
		p.Anchored = false; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.Massless = true; p.CastShadow = false
		p.Transparency = hide and 1 or 0
		if hide then p:SetAttribute("HideWhenOff", true) end
		p.Parent = model
		local w = Instance.new("WeldConstraint"); w.Part0 = hull; w.Part1 = p; w.Parent = p
	end
	for _, s in { -1, 1 } do
		local nm = s < 0 and "L" or "R"
		lamp("Brake" .. nm, s * (halfW - 1.0), yRear, false, V(1.0, 0.32, 0.06), rgb(110, 0, 0), true)
		lamp("IndB" .. nm, s * (halfW - 0.35), yRear, false, V(0.34, 0.26, 0.06), rgb(110, 70, 20), true)
		lamp("IndF" .. nm, s * (halfW - 0.4), yFront, true, V(0.34, 0.24, 0.06), rgb(110, 70, 20), true)
	end
	model.Parent = nil
	tmpF:Destroy()
	model:TranslateBy(V(0, -600, 0))
	model:SetAttribute("AITraffic", true)
	model:SetAttribute("Kind", spec.kind or "Car")
	model:SetAttribute("Length", math.floor(len * 10) / 10)
	model:SetAttribute("Detailed", true)
	model:SetAttribute("ModelName", spec.modelName or spec.name)
	return model
end

-- learner plates on the bonnet front and boot
function RB.lPlates(car)
	local ch = car.Chassis
	local base = ch.CFrame
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { car.Body }
	for _, front in { true, false } do
		local dir = front and 1 or -1
		local r = workspace:Raycast(base:PointToWorldSpace(V(-1.6, 0.6, -dir * 16)), base:VectorToWorldSpace(V(0, 0, dir * 30)), rp)
		if r then
			local q = base:PointToObjectSpace(r.Position)
			local p = K.deco(car, ch, front and "LPlate_Front" or "LPlate_Rear", V(1.1, 1.1, 0.05), base * CFrame.new(q.X, q.Y, q.Z - dir * 0.05), Color3.new(1, 1, 1))
			local g = Instance.new("SurfaceGui"); g.Face = front and Enum.NormalId.Front or Enum.NormalId.Back; g.PixelsPerStud = 50; g.Parent = p
			local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundColor3 = Color3.new(1, 1, 1)
			t.Text = "L"; t.TextScaled = true; t.Font = Enum.Font.GothamBlack; t.TextColor3 = rgb(210, 20, 20); t.Parent = g
		end
	end
end

-- dark strips over both door sills, for bodies with writing moulded into the sill.
-- o = { y = top of the strip, x0 = inner edge, x1 = outer edge, z0, z1 } in the car's pivot space
function RB.sillCovers(car, o)
	local piv = car:GetPivot()
	local weldTo = car:FindFirstChild("Chassis") or car:FindFirstChild("Hull") or car.PrimaryPart
	for _, side in { -1, 1 } do
		local p = Instance.new("Part")
		p.Name = "SillCover"
		p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = o.colour or Color3.fromRGB(28, 28, 31)
		local w, h, l = math.abs(o.x1 - o.x0), o.h or 0.45, math.abs(o.z1 - o.z0)
		p.Size = Vector3.new(w, h, l)
		p.CFrame = piv * CFrame.new(side * (o.x0 + o.x1) / 2, o.y - h / 2, (o.z0 + o.z1) / 2)
		p.Parent = car:FindFirstChild("Body") or car
		if weldTo then
			local wc = Instance.new("WeldConstraint"); wc.Part0 = weldTo; wc.Part1 = p; wc.Parent = p
		end
	end
end

-- a window pillar on both sides, for bodies that have a gap where one should be (chassis space, right side
-- given; the left one is mirrored). o = { z, xBot, yBot, xTop, yTop, w, colour }
function RB.pillar(car, o)
	local ch = car.Chassis
	for _, sx in { -1, 1 } do
		local a = V(sx * o.xBot, o.yBot, o.z)
		local b = V(sx * o.xTop, o.yTop, o.z)
		local p = Instance.new("Part")
		p.Name = "BodyPillar"
		p.Size = V(o.w or 0.55, (b - a).Magnitude, 0.16)
		-- stands from a to b, its thin side facing out
		local up = (b - a).Unit
		local out = V(sx, 0, 0)
		local look = up:Cross(out).Unit
		p.CFrame = ch.CFrame * CFrame.fromMatrix((a + b) / 2, look:Cross(up).Unit * -1, up)
		p.Size = V(0.16, (b - a).Magnitude, o.w or 0.55)
		p.Color = o.colour or Color3.fromRGB(18, 18, 20)
		p.Material = Enum.Material.SmoothPlastic
		p.Reflectance = 0.08
		p.CanCollide = false; p.Massless = true; p.CanTouch = false
		p.Anchored = ch.Anchored
		p.Parent = car.Body
		local w = Instance.new("WeldConstraint"); w.Part0 = ch; w.Part1 = p; w.Parent = p
	end
end

-- lamps that ended up at the wrong end (rear lamps at the front, headlamps half way back): removed and placed again
-- by RB.estimateLamps on the right end of the body
function RB.fixLampEnds(car)
	local ch = car.Chassis
	local list = {}
	for _, p in car.Body:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.9 then table.insert(list, p) end end
	local mn, mx = K.bboxLocal(ch.CFrame, list)
	local fixed = {}
	for _, g in car.Lights:GetChildren() do
		local rear = g.Name:match("^TailLight_") or g.Name:match("^ReverseLight_") or g.Name:match("^Indicator_Rear")
		local front = g.Name:match("^Headlight_") or g.Name:match("^Indicator_Front")
		if rear or front then
			local zs, n = 0, 0
			for _, p in g:GetDescendants() do if p:IsA("BasePart") then zs += ch.CFrame:PointToObjectSpace(p.Position).Z; n += 1 end end
			local z = n > 0 and zs / n or 0
			if n > 0 and ((rear and z < mx.Z * 0.5) or (front and z > mn.Z * 0.6)) then
				for _, p in g:GetChildren() do if p:IsA("BasePart") then p:Destroy() end end
				table.insert(fixed, g.Name)
			end
		end
	end
	for _, pre in { "Headlight_", "TailLight_", "ReverseLight_", "Indicator_Front", "Indicator_Rear" } do
		local cnt = { Left = 0, Right = 0 }
		for _, g in car.Lights:GetChildren() do
			if g.Name:sub(1, #pre) == pre then
				local side = g.Name:find("Left") and "Left" or (g.Name:find("Right") and "Right")
				if side then for _, p in g:GetChildren() do if p:IsA("BasePart") then cnt[side] += 1 end end end
			end
		end
		if (cnt.Left == 0) ~= (cnt.Right == 0) then
			for _, g in car.Lights:GetChildren() do
				if g.Name:sub(1, #pre) == pre then for _, p in g:GetChildren() do if p:IsA("BasePart") then p:Destroy() end end end
			end
			table.insert(fixed, pre .. "(one side)")
		end
	end
	if #fixed > 0 then RB.estimateLamps(car) end
	return fixed
end

-- take out the source car's own cabin pieces that sit wholly inside a box (chassis space); used in specs' after()
function RB.clearBox(car, mn, mx)
	local ch = car.Chassis
	local n = 0
	for _, p in car.Body:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "BodyGlass" then
			local l = ch.CFrame:ToObjectSpace(p.CFrame)
			local s = p.Size / 2
			local R = l - l.Position
			local e = V(math.abs(R.RightVector.X) * s.X + math.abs(R.UpVector.X) * s.Y + math.abs(R.LookVector.X) * s.Z,
				math.abs(R.RightVector.Y) * s.X + math.abs(R.UpVector.Y) * s.Y + math.abs(R.LookVector.Y) * s.Z,
				math.abs(R.RightVector.Z) * s.X + math.abs(R.UpVector.Z) * s.Y + math.abs(R.LookVector.Z) * s.Z)
			local a, b = l.Position - e, l.Position + e
			if a.X > mn.X and a.Y > mn.Y and a.Z > mn.Z and b.X < mx.X and b.Y < mx.Y and b.Z < mx.Z then p:Destroy(); n += 1 end
		end
	end
	return n
end

---------------------------------------------------------------- lamps v2 (round 18): the body's own lamp shapes glow
-- RB.lampsV2(car, def): rebuilds every lamp lens of a ready-made car.
--   def.head = { meshId, ... }   body meshes that ARE the headlight units -> glowing copies (HeadMesh: soft with the
--                                engine on, bright with the lights on; the first gets the light beam)
--   def.tail = { meshId, ... }   body meshes that are the tail lights -> glowing copies (Tail: dim with lights, bright braking)
--   def.headQuads / def.tailQuads = { {x, y, w, h}, ... }  for bodies whose lamps are only painted on: flat lenses laid
--                                onto the body (x is the right-hand lamp's centre, mirrored for the left)
--   def.indF / def.indR / def.rev = { x, y } to place those lenses by hand (right-hand side, mirrored);
--                                otherwise indicators go on the outer end of the head / tail lamps, reversing lights
--                                just inside the tail lights
--   def.lensSize = scale for the small lenses (default 1)
local LAMP_COL = {
	head = Color3.fromRGB(255, 250, 238), tail = Color3.fromRGB(255, 30, 36),
	ind = Color3.fromRGB(255, 96, 0), rev = Color3.fromRGB(255, 255, 248),
}
function RB.lampsV2(car, def)
	local ch, body = car.Chassis, car.Body
	local lights = car:FindFirstChild("Lights")
	if not lights then lights = Instance.new("Folder"); lights.Name = "Lights"; lights.Parent = car end
	local base = ch.CFrame
	-- holders
	local HOLD = { "Headlight_Left", "Headlight_Right", "TailLight_Left", "TailLight_Right", "Indicator_FrontLeft", "Indicator_FrontRight",
		"Indicator_RearLeft", "Indicator_RearRight", "ReverseLight_Left", "ReverseLight_Right" }
	for _, n in HOLD do
		local h = lights:FindFirstChild(n)
		if not h then
			h = Instance.new("Part"); h.Name = n; h.Size = Vector3.new(0.2, 0.2, 0.2); h.CFrame = base
			h.CanCollide = false; h.CanQuery = false; h.CanTouch = false; h.Massless = true; h.Anchored = ch.Anchored
			h.Parent = lights
			local w = Instance.new("WeldConstraint"); w.Part0 = ch; w.Part1 = h; w.Parent = h
		end
		for _, c in h:GetChildren() do if c:IsA("BasePart") then c:Destroy() end end
		h.Transparency = 1; h:SetAttribute("HideAlways", true); h:SetAttribute("HideWhenOff", nil)
		local sm = h:FindFirstChildOfClass("SpecialMesh"); if sm then sm:Destroy() end
	end
	local function setRole(g, role, colour, dimTrans)
		g.Material = Enum.Material.Neon; g.Color = colour; g.Transparency = 1; g.CastShadow = false
		g.CanCollide = false; g.CanTouch = false; g.CanQuery = false; g.Massless = true
		g:SetAttribute("Role", role)
		g:SetAttribute("OffColor", colour); g:SetAttribute("DimColor", colour); g:SetAttribute("OnColor", colour)
		g:SetAttribute("OffMat", "Neon")
		g:SetAttribute("OffTrans", 1); g:SetAttribute("DimTrans", dimTrans); g:SetAttribute("OnTrans", role == "Lamp" and 0.05 or 0.12)
	end
	local function weld(p)
		p.Anchored = ch.Anchored
		for _, w in p:GetChildren() do if w:IsA("WeldConstraint") or w:IsA("Weld") then w:Destroy() end end
		local w = Instance.new("WeldConstraint"); w.Part0 = ch; w.Part1 = p; w.Parent = p
	end
	local made = { head = {}, tail = {} }
	-- 1. glowing copies of the lamp meshes
	local function copies(ids, kind)
		if not ids then return end
		local want = {}
		for _, id in ids do want[tostring(id)] = true end
		for _, p in body:GetDescendants() do
			if p:IsA("MeshPart") and want[p.MeshId:match("%d+$") or ""] and p.Transparency < 1 then
				local l = base:PointToObjectSpace(p.Position)
				local g = p:Clone()
				for _, c in g:GetChildren() do c:Destroy() end
				g.Name = "Glow"
				pcall(function() g.TextureID = "" end)
				g.Size = p.Size * 1.015
				g.CFrame = p.CFrame
				if kind == "head" then setRole(g, "HeadMesh", LAMP_COL.head, 0.55) else setRole(g, "Tail", LAMP_COL.tail, 0.45) end
				local side = l.X < 0 and "Left" or "Right"
				g.Parent = lights[(kind == "head" and "Headlight_" or "TailLight_") .. side]
				weld(g)
				-- a glass lamp cover: clear glass (not the dark window tint), so the lamp inside shows
				if p.Material == Enum.Material.Glass and p.Transparency > 0.3 then
					p.Name = "LampCover"; p.Color = Color3.fromRGB(226, 229, 233); p.Transparency = 0.72
				end
				table.insert(made[kind], g)
			end
		end
	end
	copies(def.head, "head")
	copies(def.tail, "tail")
	-- lamps painted onto a bigger mesh: scan that mesh from the front / back and lay thin glowing strips on
	-- exactly the part of it that shows there (follows the lamp's shape). def.headScan / def.tailScan =
	-- { ids = {meshId...}, box = {x0, x1, y0, y1} (optional, right-hand side, mirrored) }
	local function scan(sd, kind)
		if not sd then return end
		local want = {}
		for _, id in sd.ids do want[tostring(id)] = true end
		local parts, restore = {}, {}
		for _, p in body:GetDescendants() do
			if p:IsA("MeshPart") and want[p.MeshId:match("%d+$") or ""] then table.insert(parts, p); restore[p] = p.CanQuery; p.CanQuery = true end
		end
		if #parts == 0 then return end
		local front = kind == "head"
		local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include
		-- anything of the body in front of the lamp mesh blocks the view (so hidden bits don't glow)
		local blockers = {}
		for _, p in body:GetDescendants() do
			local mine = want[p:IsA("MeshPart") and p.MeshId:match("%d+$") or ""]
			if p:IsA("BasePart") and (mine or (not sd.noBlock and p.Transparency < 0.5 and p.Material ~= Enum.Material.Glass)) then table.insert(blockers, p) end
		end
		rp.FilterDescendantsInstances = blockers
		local dir = front and 1 or -1
		local box = sd.box or { 0, 6, -2, 6 }
		local step = sd.step or 0.1
		for _, sx in { 1, -1 } do
			local holder = lights[(front and "Headlight_" or "TailLight_") .. (sx > 0 and "Right" or "Left")]
			for y = box[3], box[4], step do
				local run
				local function flush()
					if run and run.n >= 1 then
						local p = Instance.new("Part")
						p.Name = "Glow"
						local len = math.abs(run.x1 - run.x0) + step
						p.Size = Vector3.new(len, step * 1.05, 0.03)
						local mid = (run.a + run.b) / 2
						local n = run.nsum.Unit
						local out = Vector3.new(0, 0, -dir)
						if n:Dot(out) < 0.2 then n = (n + out).Unit end
						-- the strip runs along x, faces its surface normal
						local right = Vector3.new(1, 0, 0)
						local upv = n:Cross(right).Magnitude > 0.1 and right:Cross(n).Unit * -1 or Vector3.new(0, 1, 0)
						p.CFrame = base * CFrame.fromMatrix(mid + n * 0.025, right, -(n:Cross(right)).Unit, n) -- x along strip, z = normal
						setRole(p, kind == "head" and "HeadMesh" or "Tail", kind == "head" and LAMP_COL.head or LAMP_COL.tail, kind == "head" and 0.55 or 0.45)
						p.Parent = holder
						weld(p)
						table.insert(made[kind], p)
					end
					run = nil
				end
				for x = box[1], box[2], step do
					local o = base:PointToWorldSpace(Vector3.new(sx * x, y, -dir * 20))
					local r = workspace:Raycast(o, base:VectorToWorldSpace(Vector3.new(0, 0, dir * 40)), rp)
					local hit = r and want[(r.Instance:IsA("MeshPart") and r.Instance.MeshId:match("%d+$")) or ""]
					if hit then
						local l = base:PointToObjectSpace(r.Position)
						local nl = base:VectorToObjectSpace(r.Normal)
						if run and math.abs(l.Z - run.lz) < 0.12 then
							run.x1 = sx * x; run.b = l; run.lz = l.Z; run.n += 1; run.nsum += nl
						else
							flush()
							run = { x0 = sx * x, x1 = sx * x, a = l, b = l, lz = l.Z, n = 1, nsum = nl }
						end
					else
						flush()
					end
				end
				flush()
			end
		end
		for p, v in restore do p.CanQuery = v end
	end
	scan(def.headScan, "head")
	scan(def.tailScan, "tail")
	-- surface finder: a ray from in front / behind along the car onto the body (or onto given parts)
	local function surface(x, y, front, parts)
		local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include
		local list = parts or { body }
		local restore = {}
		if parts then for _, q in parts do restore[q] = q.CanQuery; q.CanQuery = true end end
		rp.FilterDescendantsInstances = list
		local dir = front and 1 or -1
		local r = workspace:Raycast(base:PointToWorldSpace(Vector3.new(x, y, -dir * 20)), base:VectorToWorldSpace(Vector3.new(0, 0, dir * 40)), rp)
		for q, v in restore do q.CanQuery = v end
		if not r then return nil end
		return base:PointToObjectSpace(r.Position), base:VectorToObjectSpace(r.Normal)
	end
	local function lens(holderName, x, y, w, h, front, role, colour, parts, dimTrans)
		local p0, n = surface(x, y, front, parts)
		if not p0 then p0, n = surface(x, y, front, nil) end
		if not p0 then return nil end
		-- keep the lens facing mostly forwards / backwards even on steep corners
		local out = front and Vector3.new(0, 0, -1) or Vector3.new(0, 0, 1)
		if n:Dot(out) < 0.35 then n = (n + out).Unit end
		local p = Instance.new("Part")
		p.Name = "SignalLens"
		p.Size = Vector3.new(w, h, 0.04)
		p.CFrame = base * CFrame.lookAt(p0 + n * 0.03, p0 + n * 2, Vector3.new(0, 1, 0))
		setRole(p, role, colour, dimTrans or 1)
		p:SetAttribute("RBLamp", true)
		p.Parent = lights[holderName]
		weld(p)
		return p
	end
	-- 2. flat lenses where the lamps are only painted on
	for _, q in def.headQuads or {} do
		for _, sx in { 1, -1 } do lens(sx > 0 and "Headlight_Right" or "Headlight_Left", sx * q[1], q[2], q[3], q[4], true, "HeadMesh", LAMP_COL.head, nil, 0.55) end
	end
	for _, q in def.tailQuads or {} do
		for _, sx in { 1, -1 } do lens(sx > 0 and "TailLight_Right" or "TailLight_Left", sx * q[1], q[2], q[3], q[4], false, "Tail", LAMP_COL.tail, nil, 0.45) end
	end
	local beamOn
	for _, side in { "Left", "Right" } do
		local h = lights["Headlight_" .. side]
		local g = h:FindFirstChildWhichIsA("BasePart")
		if g and not beamOn then
			local beam = Instance.new("SpotLight")
			beam.Name = "Beam"; beam.Face = Enum.NormalId.Front; beam.Range = 45; beam.Angle = 70; beam.Brightness = 1.6
			beam.Color = Color3.fromRGB(255, 245, 225); beam.Shadows = false; beam.Enabled = false
			-- the beam must point forwards: give it its own forward-facing attachment part
			local bp = Instance.new("Part")
			bp.Name = "BeamHolder"; bp.Size = Vector3.new(0.2, 0.2, 0.2); bp.Transparency = 1
			bp.CFrame = base * CFrame.new(0, base:PointToObjectSpace(g.Position).Y, base:PointToObjectSpace(g.Position).Z - 0.3)
			bp.CanCollide = false; bp.CanQuery = false; bp.CanTouch = false; bp.Massless = true
			bp:SetAttribute("Role", "HeadMesh"); bp:SetAttribute("OffTrans", 1); bp:SetAttribute("DimTrans", 1); bp:SetAttribute("OnTrans", 1)
			bp.Parent = h; weld(bp)
			beam.Parent = bp
			beamOn = true
		end
	end
	-- 3. extents of the head / tail lamps on one side (right side, x > 0)
	local function extent(holderBase, front)
		local x0, x1, ys, n = 1e9, -1e9, 0, 0
		for _, side in { "Right", "Left" } do
			for _, g in lights[holderBase .. side]:GetChildren() do
				if g:IsA("BasePart") and g.Name ~= "BeamHolder" then
					local cf = base:ToObjectSpace(g.CFrame)
					local sz = g.Size
					local hx = (math.abs(cf.RightVector.X) * sz.X + math.abs(cf.UpVector.X) * sz.Y + math.abs(cf.LookVector.X) * sz.Z) / 2
					-- right-hand half only (a single mesh across the car counts from its middle out)
					local a, b = cf.Position.X - hx, cf.Position.X + hx
					a, b = math.max(a, 0), math.max(b, 0)
					if b > 0.05 then x0 = math.min(x0, a); x1 = math.max(x1, b); ys += cf.Position.Y; n += 1 end
					if side == "Left" then
						local a2, b2 = -(cf.Position.X + hx), -(cf.Position.X - hx)
						a2, b2 = math.max(a2, 0), math.max(b2, 0)
						if b2 > 0.05 then x0 = math.min(x0, a2); x1 = math.max(x1, b2); ys += cf.Position.Y; n += 1 end
					end
				end
			end
		end
		if n == 0 then return nil end
		return x0, x1, ys / n
	end
	local ls = def.lensSize or 1
	local function lampParts(prefix)
		local t = {}
		for _, side in { "Left", "Right" } do for _, g in lights[prefix .. side]:GetChildren() do if g:IsA("BasePart") and g.Name ~= "BeamHolder" then table.insert(t, g) end end end
		return t
	end
	local hx0, hx1, hy = extent("Headlight_", true)
	local tx0, tx1, ty = extent("TailLight_", false)
	for _, sx in { 1, -1 } do
		local S = sx > 0 and "Right" or "Left"
		local xF, yF
		if def.indF then xF, yF = def.indF[1], def.indF[2] elseif hx1 then xF, yF = hx1 - 0.3 * ls, hy end
		if xF then lens("Indicator_Front" .. S, sx * xF, yF, 0.42 * ls, 0.2 * ls, true, "Lamp", LAMP_COL.ind, def.indF and nil or lampParts("Headlight_")) end
		local xR, yR
		if def.indR then xR, yR = def.indR[1], def.indR[2] elseif tx1 then xR, yR = tx1 - 0.3 * ls, ty end
		if xR then lens("Indicator_Rear" .. S, sx * xR, yR, 0.42 * ls, 0.2 * ls, false, "Lamp", LAMP_COL.ind, def.indR and nil or lampParts("TailLight_")) end
		local xV, yV
		if def.rev then xV, yV = def.rev[1], def.rev[2] elseif tx1 then xV, yV = math.max(tx0 + 0.25 * ls, tx1 - 0.85 * ls), ty end
		if xV then lens("ReverseLight_" .. S, sx * xV, yV, 0.34 * ls, 0.2 * ls, false, "Lamp", LAMP_COL.rev, def.rev and nil or lampParts("TailLight_")) end
	end
	-- tinted window glass laid over a lamp makes it look dark: lamp covers are clear glass
	local function box(p)
		local cf = base:ToObjectSpace(p.CFrame)
		local sz = p.Size
		local h = Vector3.new(
			(math.abs(cf.RightVector.X) * sz.X + math.abs(cf.UpVector.X) * sz.Y + math.abs(cf.LookVector.X) * sz.Z) / 2,
			(math.abs(cf.RightVector.Y) * sz.X + math.abs(cf.UpVector.Y) * sz.Y + math.abs(cf.LookVector.Y) * sz.Z) / 2,
			(math.abs(cf.RightVector.Z) * sz.X + math.abs(cf.UpVector.Z) * sz.Y + math.abs(cf.LookVector.Z) * sz.Z) / 2)
		return cf.Position - h, cf.Position + h
	end
	local glowBoxes = {}
	for _, list in made do for _, g in list do local a0, a1 = box(g); table.insert(glowBoxes, { a0, a1 }) end end
	for _, p in body:GetDescendants() do
		if p:IsA("BasePart") and p.Material == Enum.Material.Glass and p.Transparency > 0.3 and p.Name ~= "LampCover" then
			local a0, a1 = box(p)
			local c = (a0 + a1) / 2
			local inLamp = false
			if math.abs(c.Z) > 4 then
				for _, gb in glowBoxes do
					local pad = 0.3
					if c.X > gb[1].X - pad and c.X < gb[2].X + pad and c.Y > gb[1].Y - pad and c.Y < gb[2].Y + pad and c.Z > gb[1].Z - 1 and c.Z < gb[2].Z + 1
						and (a1 - a0).Magnitude < (gb[2] - gb[1]).Magnitude * 1.6 + 0.5 then inLamp = true break end
				end
			end
			if inLamp then p.Name = "LampCover"; p.Color = Color3.fromRGB(226, 229, 233); p.Transparency = 0.75 end
		end
	end
	-- the cabin's flat back wall can stand in front of the tail lights on short-tailed bodies
	local inner = car:FindFirstChild("Interior")
	local rpan = inner and inner:FindFirstChild("RearPanel", true)
	if rpan then rpan.Transparency = 1 end
	car:SetAttribute("LampsV2", true)
	return #made.head, #made.tail
end

function RB.cover(car, pos, normal, w, h, colour)
	local ch = car.Chassis
	local isPaint = colour == "paint" or colour == nil
	if isPaint then
		local best, area = nil, 0
		for _, p in car.Body:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "BodyPaint" and p.Size.X * p.Size.Z > area then best, area = p, p.Size.X * p.Size.Z end
		end
		colour = best and best.Color or Color3.new(1, 1, 1)
	end
	local n = normal.Unit
	local up = math.abs(n.Y) > 0.95 and Vector3.new(0, 0, -1) or Vector3.new(0, 1, 0)
	local p = Instance.new("Part")
	p.Name = "BadgeCover"; p.Size = Vector3.new(w, h, 0.04)
	p.CFrame = ch.CFrame * CFrame.lookAt(pos + n * 0.03, pos + n * 2, up)
	p.Color = colour; p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true; p.Anchored = ch.Anchored
	if isPaint then p:SetAttribute("Paint", true) end
	p.Parent = car.Body
	local wc = Instance.new("WeldConstraint"); wc.Part0 = ch; wc.Part1 = p; wc.Parent = p
	return p
end

return RB
