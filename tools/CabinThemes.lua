-- CabinThemes (developer tool used by Claude): each drivable car's own interior look, applied by
-- CabinThemes.finish(car, id) after the car is built (ReadyBodyKit calls it at the end of RB.build).
-- finish() also tidies the cabin for a clear first-person view (eye height, visors flat to the roof), puts the
-- rear-view mirror ahead of the driver, and gives cars without side mirrors working ones.
--
-- A theme: dash (main dash colour), top (dash top / cluster hood), seat, insert (seat + door inserts), stitch,
-- trim (material + colour of the trim strips), door, carpet, headliner, wheel, ambient (neon strip, or nil),
-- bigScreen (bigger centre screen), seatMat (seat material).

local T = {}
local V = Vector3.new
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local M = Enum.Material

T.THEMES = {
	Cascade = { name = "Classic grey", dash = rgb(58, 60, 64), top = rgb(36, 37, 40), seat = rgb(104, 106, 110), insert = rgb(80, 82, 88), stitch = rgb(220, 220, 220),
		trim = { M.Metal, rgb(170, 172, 176) }, door = rgb(58, 60, 64), carpet = rgb(40, 40, 42), headliner = rgb(170, 170, 166), wheel = rgb(30, 30, 32) },
	Meridian = { name = "Navy sport", dash = rgb(26, 28, 34), top = rgb(18, 19, 22), seat = rgb(30, 40, 72), insert = rgb(20, 26, 50), stitch = rgb(120, 160, 230),
		trim = { M.Metal, rgb(120, 130, 150) }, door = rgb(30, 32, 40), carpet = rgb(24, 24, 28), headliner = rgb(40, 40, 44), wheel = rgb(20, 20, 24), ambient = rgb(80, 140, 255) },
	Summit = { name = "Grey and teal", dash = rgb(70, 72, 76), top = rgb(40, 42, 46), seat = rgb(120, 124, 128), insert = rgb(40, 150, 145), stitch = rgb(40, 170, 160),
		trim = { M.SmoothPlastic, rgb(40, 160, 150) }, door = rgb(70, 72, 76), carpet = rgb(44, 46, 48), headliner = rgb(180, 182, 180), wheel = rgb(34, 34, 36) },
	Blaze = { name = "Orange carbon", dash = rgb(22, 22, 24), top = rgb(14, 14, 16), seat = rgb(240, 110, 20), insert = rgb(24, 24, 26), stitch = rgb(255, 140, 40),
		trim = { M.DiamondPlate, rgb(30, 30, 34) }, door = rgb(22, 22, 24), carpet = rgb(18, 18, 20), headliner = rgb(26, 26, 28), wheel = rgb(18, 18, 20), ambient = rgb(255, 120, 30), seatMat = M.Leather , digital = true },
	Ridgeback = { name = "Rugged", dash = rgb(46, 46, 48), top = rgb(30, 30, 32), seat = rgb(70, 70, 72), insert = rgb(150, 30, 30), stitch = rgb(200, 40, 40),
		trim = { M.DiamondPlate, rgb(90, 90, 94) }, door = rgb(50, 50, 52), carpet = rgb(30, 30, 30), headliner = rgb(60, 60, 62), wheel = rgb(28, 28, 30) },
	Nomad = { name = "Eco light", dash = rgb(222, 214, 196), top = rgb(40, 40, 42), seat = rgb(226, 218, 200), insert = rgb(196, 186, 166), stitch = rgb(190, 120, 90),
		trim = { M.Wood, rgb(196, 160, 116) }, door = rgb(214, 206, 188), carpet = rgb(90, 84, 76), headliner = rgb(232, 228, 220), wheel = rgb(60, 56, 52), ambient = rgb(90, 220, 230), bigScreen = true , digital = true },
	Arlo = { name = "Modern blue", dash = rgb(24, 25, 28), top = rgb(16, 16, 18), seat = rgb(28, 29, 32), insert = rgb(30, 90, 200), stitch = rgb(60, 130, 240),
		trim = { M.Metal, rgb(60, 120, 230) }, door = rgb(26, 27, 30), carpet = rgb(20, 20, 22), headliner = rgb(30, 30, 32), wheel = rgb(18, 18, 20), ambient = rgb(60, 130, 255), bigScreen = true , digital = true },
	ArloPremium = { name = "Tan leather", dash = rgb(52, 36, 26), top = rgb(28, 22, 18), seat = rgb(176, 112, 62), insert = rgb(150, 92, 50), stitch = rgb(240, 220, 190),
		trim = { M.Wood, rgb(92, 56, 32) }, door = rgb(160, 100, 56), carpet = rgb(40, 30, 24), headliner = rgb(214, 204, 186), wheel = rgb(60, 38, 24), seatMat = M.Leather, bigScreen = true },
	NimbusCompact = { name = "Sporty red", dash = rgb(26, 26, 28), top = rgb(16, 16, 18), seat = rgb(30, 30, 32), insert = rgb(180, 30, 36), stitch = rgb(220, 40, 40),
		trim = { M.SmoothPlastic, rgb(190, 30, 36) }, door = rgb(28, 28, 30), carpet = rgb(20, 20, 22), headliner = rgb(34, 34, 36), wheel = rgb(20, 20, 22), ambient = rgb(255, 50, 60) },
	NimbusFastback = { name = "White luxury", dash = rgb(20, 20, 22), top = rgb(14, 14, 16), seat = rgb(236, 236, 230), insert = rgb(210, 210, 204), stitch = rgb(60, 60, 64),
		trim = { M.Glass, rgb(10, 10, 12) }, door = rgb(230, 230, 224), carpet = rgb(30, 30, 32), headliner = rgb(236, 234, 228), wheel = rgb(22, 22, 24), ambient = rgb(240, 240, 255), seatMat = M.Leather, bigScreen = true , digital = true },
	NimbusTourer = { name = "Cognac", dash = rgb(64, 66, 70), top = rgb(36, 36, 40), seat = rgb(140, 78, 38), insert = rgb(118, 64, 30), stitch = rgb(230, 200, 160),
		trim = { M.Metal, rgb(176, 178, 182) }, door = rgb(130, 74, 38), carpet = rgb(42, 40, 38), headliner = rgb(160, 158, 154), wheel = rgb(40, 30, 24), seatMat = M.Leather },
	Okami = { name = "Adventure orange", dash = rgb(40, 42, 44), top = rgb(26, 26, 28), seat = rgb(52, 54, 56), insert = rgb(230, 120, 30), stitch = rgb(240, 130, 40),
		trim = { M.SmoothPlastic, rgb(230, 120, 30) }, door = rgb(44, 46, 48), carpet = rgb(30, 30, 30), headliner = rgb(70, 72, 74), wheel = rgb(30, 30, 32) },
	RapidSport = { name = "Racing yellow", dash = rgb(18, 18, 20), top = rgb(12, 12, 14), seat = rgb(24, 24, 26), insert = rgb(250, 200, 30), stitch = rgb(255, 210, 40),
		trim = { M.DiamondPlate, rgb(36, 36, 40) }, door = rgb(20, 20, 22), carpet = rgb(16, 16, 18), headliner = rgb(24, 24, 26), wheel = rgb(16, 16, 18), ambient = rgb(255, 200, 40) },
	Vantor = { name = "Carbon red", dash = rgb(20, 20, 22), top = rgb(12, 12, 14), seat = rgb(160, 26, 30), insert = rgb(26, 26, 28), stitch = rgb(255, 255, 255),
		trim = { M.DiamondPlate, rgb(30, 30, 34) }, door = rgb(22, 22, 24), carpet = rgb(16, 16, 18), headliner = rgb(20, 20, 22), wheel = rgb(150, 24, 28), ambient = rgb(255, 40, 50), seatMat = M.Leather , digital = true },
	NimbusExecutive = { name = "Executive cream", dash = rgb(26, 24, 22), top = rgb(18, 16, 14), seat = rgb(232, 222, 200), insert = rgb(210, 198, 174), stitch = rgb(120, 90, 60),
		trim = { M.Wood, rgb(80, 46, 26) }, door = rgb(222, 212, 190), carpet = rgb(50, 40, 32), headliner = rgb(230, 224, 210), wheel = rgb(70, 44, 28), ambient = rgb(255, 210, 150), seatMat = M.Leather, bigScreen = true , digital = true },
	Highland = { name = "Off-road brown", dash = rgb(36, 36, 38), top = rgb(24, 24, 26), seat = rgb(108, 70, 44), insert = rgb(86, 54, 32), stitch = rgb(210, 180, 140),
		trim = { M.Metal, rgb(150, 152, 156) }, door = rgb(100, 66, 42), carpet = rgb(36, 32, 28), headliner = rgb(150, 146, 140), wheel = rgb(40, 30, 22), seatMat = M.Leather },
}

-- side mirror glass spots for bodies whose own mirror is part of a bigger panel (chassis space, right side;
-- the left one is mirrored)
T.MIRROR_OWN = { Vireo = true }
T.MIRROR_AT = {
	Nomad = V(3.6, 2.08, -2.3),
	Highland = V(4.15, 3.32, -1.55),
}

local SEAT = { Cushion = true, CushionBolster = true, Backrest = true, BackBolster = true, Headrest = true, ArmRest = true, ArmRestBox = true }
local INSERT = { CushionInsert = true, BackInsert = true, DoorInsert = true }
local DASH = { Dashboard = true, LowerDash = true, Console = true, ConsoleFront = true, ColumnShroud = true, Glovebox = true, RearPanel = true }
local TOP = { DashTop = true, ClusterHood = true, DashLip = true, ConsoleTop = true }
local TRIM = { DashTrim = true, ConsoleTrim = true, GearSurround = true, SpokeTrim = true, DoorTop = true }
local LINER = { Headliner = true, SunVisor = true, GrabHandle = true }

-- point / direction helpers in the chassis' space
local function L2W(ch, v) return ch.CFrame:PointToWorldSpace(v) end
local function W2L(ch, v) return ch.CFrame:PointToObjectSpace(v) end

-- a mirror glass facing so it shows what is behind the car to someone at `eyeW`
local function aimMirror(ch, glass, eyeW)
	local m = glass.Position
	local toEye = (eyeW - m).Unit
	local back = ch.CFrame.LookVector * -1 -- behind the car (the car faces -Z)
	local n = (toEye + back).Unit
	-- the mirror's picture is drawn on its Back (+Z) face, so +Z must point along n
	local ws = {}
	for _, w in glass:GetChildren() do if w:IsA("WeldConstraint") and w.Enabled then w.Enabled = false; table.insert(ws, w) end end
	glass.CFrame = CFrame.lookAt(m, m - n, ch.CFrame.UpVector)
	for _, w in ws do w.Enabled = true end
end

local function aabb(ch, p)
	local cf = ch.CFrame:ToObjectSpace(p.CFrame)
	local s = p.Size / 2
	local mn, mx = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, sx in { -1, 1 } do for _, sy in { -1, 1 } do for _, sz in { -1, 1 } do
		local q = cf * V(s.X * sx, s.Y * sy, s.Z * sz)
		mn = mn:Min(q); mx = mx:Max(q)
	end end end
	return mn, mx
end

local function weldTo(ch, p)
	local w = Instance.new("WeldConstraint"); w.Part0 = ch; w.Part1 = p; w.Parent = p
end

-- move a part (and keep any weld): welds are turned off while it moves
local function setCF(p, cf)
	local ws = {}
	for _, w in p:GetChildren() do if w:IsA("WeldConstraint") and w.Enabled then w.Enabled = false; table.insert(ws, w) end end
	p.CFrame = cf
	for _, w in ws do w.Enabled = true end
end

-- enough steering lock to turn round in a 44-stud estate close in one go (at walking pace)
function T.fitSteer(car)
	local ch = car:FindFirstChild("Chassis")
	if not ch then return end
	local fz, rz, fn, rn = 0, 0, 0, 0
	for _, w in car:GetChildren() do
		if w:IsA("BasePart") and w.Name:match("^Wheel_") and not w.Name:find("Hub") then
			local l = ch.CFrame:PointToObjectSpace(w.Position)
			if w.Name:find("Front") then fz += l.Z; fn += 1 elseif w.Name:find("Rear") then rz += l.Z; rn += 1 end
		end
	end
	if fn == 0 or rn == 0 then return end
	fz /= fn; rz /= rn
	local W = math.abs(rz - fz)
	local cf, size = car:GetBoundingBox()
	local rel = ch.CFrame:ToObjectSpace(cf)
	local Lf = math.abs(rz - (rel.Z - size.Z / 2))
	local r = 21 / 1.02
	local ang = 60
	if Lf < r then ang = math.deg(math.atan(W / math.max(0.1, math.sqrt(r * r - Lf * Lf) - size.X / 2))) * 1.025 end
	car:SetAttribute("MaxSteerAngle", math.clamp(math.max(car:GetAttribute("MaxSteerAngle") or 40, math.ceil(ang)), 40, 60))
end

function T.finish(car, id)
	local ch, seat, inner = car:FindFirstChild("Chassis"), car:FindFirstChild("DriverSeat"), car:FindFirstChild("Interior")
	if not (ch and seat and inner) then return "no cabin" end
	local th = T.THEMES[id or car:GetAttribute("ModelId") or car.Name]
	local roof = car:GetAttribute("CabinRoof")
	-- every weld off while parts move (welds keep the offset they have when switched back on)
	local allWelds = {}
	for _, w in car:GetDescendants() do if w:IsA("WeldConstraint") and w.Enabled then w.Enabled = false; table.insert(allWelds, w) end end
	local sl = W2L(ch, seat.Position)
	local notes = {}

	------------------------------------------------ 1. first-person view: eyes a little higher (still under the roof)
	local eh = car:GetAttribute("EyeHeight")
	-- start from the eye height the cabin builder chose (so running finish again doesn't keep raising the eyes)
	if roof and car:GetAttribute("SeatY") then eh = math.min(car:GetAttribute("SeatY") + 3.05, roof - 0.45) end
	if eh and roof then
		local want = math.min(eh + 0.45, roof - 0.62)
		-- room above the eyes for the rear-view mirror (it sits high, near the roof)
		if want > eh or eh > roof - 0.62 then car:SetAttribute("EyeHeight", want); eh = want end
	end
	-- and a little forward (sees more of the road over the dashboard)
	car:SetAttribute("EyeForward", 0.35)
	local eyeL = V(sl.X, eh or (sl.Y + 2.4), sl.Z + 0.05 - 0.35)
	local eyeW = L2W(ch, eyeL)
	-- sun visors hung into the view (and floated under glass roofs): taken out
	for _, p in inner:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "SunVisor" or p.Name == "VisorClip") then p:Destroy() end
	end
	-- headliner flat against the roof
	if roof then
		for _, p in inner:GetChildren() do
			if p:IsA("BasePart") and (p.Name == "SunVisor" or p.Name == "VisorClip" or p.Name == "Headliner" or p.Name == "DomeLight") then
				local l = W2L(ch, p.Position)
				local y = roof - p.Size.Y / 2 - (p.Name == "DomeLight" and 0.06 or 0.01)
				if l.Y < y then setCF(p, p.CFrame + ch.CFrame.UpVector * (y - l.Y)) end
			end
		end
	end

	------------------------------------------------ 2. rear-view mirror: top middle of the windscreen, ahead of the driver
	local glass = inner:FindFirstChild("MirrorRear")
	if glass and roof then
		local target = V(0.12, math.max(eyeL.Y + 0.3, roof - 0.26), eyeL.Z - 1.6)
		local now = W2L(ch, glass.Position)
		local d = ch.CFrame:VectorToWorldSpace(target - now)
		for _, p in inner:GetChildren() do
			if p:IsA("BasePart") and (p.Name == "MirrorRear" or p.Name == "RearViewMirror" or p.Name == "MirrorStem" or p.Name == "MirrorMount") then
				setCF(p, p.CFrame + d)
			end
		end
		-- the stem reaches up to the roof
		local stem, mount = inner:FindFirstChild("MirrorStem"), inner:FindFirstChild("MirrorMount")
		if stem then
			local top = roof - 0.05
			local sp = W2L(ch, stem.Position)
			local bottom = target.Y + 0.08
			stem.Size = V(stem.Size.X, math.max(0.1, top - bottom), stem.Size.Z)
			setCF(stem, ch.CFrame * CFrame.new(sp.X, (top + bottom) / 2, sp.Z))
			if mount then local mp = W2L(ch, mount.Position); setCF(mount, ch.CFrame * CFrame.new(mp.X, top - 0.02, mp.Z)) end
		end
		aimMirror(ch, glass, eyeW)
		local body = inner:FindFirstChild("RearViewMirror")
		if body then setCF(body, CFrame.lookAt(body.Position, body.Position + glass.CFrame.LookVector, ch.CFrame.UpVector)) end
		table.insert(notes, "rear mirror")
	end

	------------------------------------------------ 3. side mirrors (cars that have none get them, on the body's own housings)
	for _, side in { "Left", "Right" } do
		local name = "Mirror" .. side
		local sx = side == "Left" and -1 or 1
		local g = inner:FindFirstChild(name)
		if not g then
			-- the body's own mirror housing: a small part sticking out past the doors, ahead of the driver
			local hw = 0
			for _, p in car.Body:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 0.5 and math.max(p.Size.X, p.Size.Y, p.Size.Z) > 3 then
					local mn, mx = aabb(ch, p)
					if mn.Z < sl.Z and mx.Z > sl.Z then hw = math.max(hw, math.abs(mn.X), math.abs(mx.X)) end
				end
			end
			local best
			for _, p in car.Body:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 0.5 and math.max(p.Size.X, p.Size.Y, p.Size.Z) < 2.5 then
					local mn, mx = aabb(ch, p)
					local c = (mn + mx) / 2
					local outX = sx > 0 and mx.X or -mn.X
					if c.X * sx > 1.5 and c.Y > eyeL.Y - 2.2 and c.Y < eyeL.Y + 0.3 and c.Z < sl.Z - 0.3 and c.Z > sl.Z - 5 and outX > hw - 0.1 then
						if not best or outX > best.out then best = { out = outX, mn = mn, mx = mx, c = c } end
					end
				end
			end
			local at, w, h
			local fixed = T.MIRROR_AT[id or car.Name]
			-- bodies whose own mirror the scans read wrongly: a small housing of ours instead
			local ownHousing = T.MIRROR_OWN[id or car.Name]
			if ownHousing then best = nil end
			if fixed then
				best = nil
				w, h = 0.5, 0.3
				at = V(sx * fixed.X, fixed.Y, fixed.Z)
			elseif best then
				w = math.clamp((best.mx.X - best.mn.X) * 0.8, 0.35, 0.6)
				h = math.clamp((best.mx.Y - best.mn.Y) * 0.7, 0.22, 0.38)
				at = V(sx * (best.out - w / 2 - 0.05), best.c.Y + 0.02, best.mx.Z + 0.03)
			end
			-- the body's own mirror, found by its shape: scan the body side ahead of the driver; a mirror is where the
			-- side sticks out well past the door
			local bodyParts = {}
			for _, p in car.Body:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.5 and p.Name ~= "BodyGlass" then table.insert(bodyParts, p) end end
			local brp = RaycastParams.new(); brp.FilterType = Enum.RaycastFilterType.Include; brp.FilterDescendantsInstances = bodyParts
			local function sideX(y, z)
				local r = workspace:Raycast(ch.CFrame:PointToWorldSpace(V(sx * 12, y, z)), ch.CFrame:VectorToWorldSpace(V(-sx * 24, 0, 0)), brp)
				return r and math.abs(ch.CFrame:PointToObjectSpace(r.Position).X)
			end
			if not at and not fixed and not ownHousing then
				local xs, pts = {}, {}
				for z = sl.Z - 4.5, sl.Z - 0.3, 0.2 do
					for y = eyeL.Y - 2.0, eyeL.Y + 0.2, 0.15 do
						local x = sideX(y, z)
						if x then table.insert(xs, x); table.insert(pts, V(x, y, z)) end
					end
				end
				if #xs > 20 then
					table.sort(xs)
					local door = xs[math.floor(#xs * 0.5)]
					local top
					for _, q in pts do if q.X > door + 0.45 and (not top or q.X > top.X) then top = q end end
					if top then
						-- the housing: all samples near the top point that stick out
						local zMax, ySum, n = top.Z, 0, 0
						for _, q in pts do
							if q.X > door + 0.3 and math.abs(q.Y - top.Y) < 0.5 and math.abs(q.Z - top.Z) < 0.8 then zMax = math.max(zMax, q.Z); ySum += q.Y; n += 1 end
						end
						w, h = math.clamp(top.X - door - 0.15, 0.35, 0.6), 0.3
						at = V(sx * (top.X - w / 2 - 0.05), ySum / n, zMax + 0.12)
						best = { out = top.X }
					end
				end
			end
			if not at then
				-- no housing on the body: make a small one, right against the body side
				w, h = 0.5, 0.32
				-- just ahead of the driver, on top of the body side (lower if the side there is all glass)
				local yy, zz = eyeL.Y - 0.45, eyeL.Z - 1.7
				local sx0
				for dy = 0, 1.2, 0.1 do
					sx0 = sideX(yy - dy, zz)
					if sx0 then yy = yy - dy + 0.12 break end
				end
				at = V(sx * ((sx0 and (sx0 + 0.4)) or (hw + 0.35)), yy, zz)
				local hcf = ch.CFrame * CFrame.new(at - V(0, 0, 0.22))
				local hs = Instance.new("Part")
				hs.Name = "MirrorHousingAdded"; hs.Size = V(w + 0.12, h + 0.12, 0.4); hs.CFrame = hcf
				hs.Material = M.SmoothPlastic; hs.Color = rgb(30, 30, 34); hs.CanCollide = false; hs.Massless = true; hs.Anchored = ch.Anchored
				hs.Parent = inner; weldTo(ch, hs)
				local arm = Instance.new("Part")
				arm.Name = "MirrorArmAdded"; arm.Size = V(0.4, 0.12, 0.25); arm.CFrame = ch.CFrame * CFrame.new(at.X - sx * (w / 2 + 0.2), at.Y - 0.05, at.Z - 0.22)
				arm.Material = M.SmoothPlastic; arm.Color = rgb(30, 30, 34); arm.CanCollide = false; arm.Massless = true; arm.Anchored = ch.Anchored
				arm.Parent = inner; weldTo(ch, arm)
			end
			g = Instance.new("Part")
			g.Name = name
			g.Size = V(w, h, 0.03)
			g.Material = M.Glass
			g.Color = rgb(70, 80, 92)
			g.CanCollide = false; g.CanQuery = false; g.CanTouch = false; g.Massless = true
			g.Anchored = ch.Anchored
			g.CFrame = ch.CFrame * CFrame.new(at)
			g:SetAttribute("Mirror", side)
			g.Parent = inner
			aimMirror(ch, g, eyeW)
			weldTo(ch, g)
			table.insert(notes, "added " .. side .. (best and " (on body)" or " (own housing)"))
		else
			aimMirror(ch, g, eyeW)
		end
	end

	------------------------------------------------ 4. the theme: colours, materials, trims
	if th then
		local stitchMat = M.Fabric
		for _, p in inner:GetDescendants() do
			if p:IsA("BasePart") then
				local n = p.Name
				if SEAT[n] then p.Color = th.seat; p.Material = th.seatMat or M.Fabric
				elseif INSERT[n] then p.Color = th.insert; p.Material = th.seatMat or M.Fabric
				elseif n == "BackStitch" then p.Color = th.stitch; p.Material = stitchMat
				elseif DASH[n] then p.Color = th.dash
				elseif TOP[n] then p.Color = th.top
				elseif TRIM[n] then p.Material = th.trim[1]; p.Color = th.trim[2]
				elseif n == "DoorCard" then p.Color = th.door
				elseif LINER[n] then p.Color = th.headliner
				elseif n == "Floor" or n == "Tunnel" then p.Color = th.carpet
				elseif n == "WheelRim" then p.Color = th.wheel; p.Material = M.Leather
				elseif n == "GearKnob" then p.Color = th.wheel; p.Material = M.Leather
				elseif n == "ScreenFrame" and th.trim[1] == M.Metal then p.Color = th.trim[2]; p.Material = M.Metal
				end
			end
		end
		-- a glowing strip along the dash (modern cars)
		for _, p in inner:GetChildren() do if p.Name == "AmbientStrip" then p:Destroy() end end
		if th.ambient then
			local dt = inner:FindFirstChild("DashTrim")
			if dt and dt.Transparency < 0.99 then
				local s = Instance.new("Part")
				s.Name = "AmbientStrip"
				s.Size = V(dt.Size.X * 0.96, 0.03, 0.03)
				s.CFrame = dt.CFrame * CFrame.new(0, -dt.Size.Y / 2 - 0.05, 0)
				s.Material = M.Neon; s.Color = th.ambient; s.Transparency = 0.15
				s.CanCollide = false; s.CanQuery = false; s.CanTouch = false; s.Massless = true; s.Anchored = ch.Anchored
				s.Parent = inner
				weldTo(ch, s)
				for _, dc in inner:GetChildren() do
					if dc.Name == "DoorTop" and dc:IsA("BasePart") and dc.Transparency < 0.99 then
						local d2 = s:Clone()
						for _, w in d2:GetChildren() do w:Destroy() end
						d2.Size = V(0.03, 0.03, dc.Size.Z * 0.9)
						d2.CFrame = dc.CFrame * CFrame.new(0, -0.08, 0)
						d2.Parent = inner
						weldTo(ch, d2)
					end
				end
			end
		end
		-- a bigger centre screen
		if th.bigScreen and not car:GetAttribute("BigScreen") then
			local sc, fr = inner:FindFirstChild("Screen"), inner:FindFirstChild("ScreenFrame")
			for _, p in { sc, fr } do
				if p then
					local cf = p.CFrame
					p.Size = V(p.Size.X * 1.35, p.Size.Y * 1.3, p.Size.Z)
					setCF(p, cf * CFrame.new(0, p.Size.Y * 0.08, 0))
				end
			end
			car:SetAttribute("BigScreen", true)
		end
		-- a digital driver's display instead of two round dials
		local gz = inner:FindFirstChild("ClusterFace") and inner.ClusterFace:FindFirstChild("Gauges")
		local fr = gz and gz:FindFirstChildOfClass("Frame")
		if fr then
			local sp, rv, mid = fr:FindFirstChild("Speed"), fr:FindFirstChild("Rev"), fr:FindFirstChild("Middle")
			if th.digital then
				if sp then sp.Visible = false end
				if rv then rv.Visible = false end
				if mid then mid.Size = UDim2.fromScale(0.62, 0.92); mid.Position = UDim2.fromScale(0.5, 0.5) end
				fr.BackgroundColor3 = Color3.fromRGB(8, 10, 16)
				local bar = fr:FindFirstChild("AccentBar") or Instance.new("Frame")
				bar.Name = "AccentBar"; bar.BorderSizePixel = 0; bar.AnchorPoint = Vector2.new(0.5, 1)
				bar.Position = UDim2.fromScale(0.5, 0.97); bar.Size = UDim2.fromScale(0.7, 0.02)
				bar.BackgroundColor3 = th.ambient or th.stitch; bar.Parent = fr
			end
		end
		car:SetAttribute("CabinTheme", th.name)
		table.insert(notes, th.name)
	end
	for _, w in allWelds do if w.Parent then w.Enabled = true end end
	T.fitSteer(car)
	return table.concat(notes, ", ")
end

-- round 16 themes (the Creator Store cars): a base look + its own colours
do
	local base = T.THEMES.Meridian
	local function mk(name, seat, insert, stitch, trim, ambient)
		local th = table.clone(base)
		th.name, th.seat, th.insert, th.stitch, th.trim, th.ambient = name, seat, insert, stitch, trim or base.trim, ambient
		return th
	end
	local MM = Enum.Material
	local add = {
		Solace = mk("Black and red", rgb(30, 30, 34), rgb(150, 22, 30), rgb(220, 40, 50), { MM.SmoothPlastic, rgb(150, 22, 30) }),
		PaceHatch = mk("Grey and blue", rgb(70, 74, 82), rgb(40, 70, 130), rgb(90, 140, 230)),
		Harbor = mk("Soft beige", rgb(196, 182, 156), rgb(170, 156, 130), rgb(120, 110, 90), { MM.Wood, rgb(110, 76, 46) }),
		KazeS5 = mk("Drift red", rgb(170, 20, 26), rgb(24, 24, 26), rgb(250, 60, 60), { MM.DiamondPlate, rgb(30, 30, 34) }),
		KazeR4 = mk("Black sport", rgb(26, 26, 30), rgb(60, 60, 66), rgb(220, 220, 220), { MM.DiamondPlate, rgb(30, 30, 34) }),
		Sora = mk("Red leather", rgb(140, 20, 24), rgb(30, 30, 34), rgb(230, 230, 230)),
		Stallion = mk("Black and red", rgb(24, 24, 26), rgb(36, 36, 40), rgb(210, 30, 40), { MM.Metal, rgb(140, 140, 146) }),
		Volta = mk("White and blue", rgb(220, 222, 226), rgb(40, 90, 200), rgb(60, 130, 255), { MM.SmoothPlastic, rgb(40, 90, 200) }, rgb(60, 150, 255)),
		AtlasHD = mk("Ranch brown", rgb(110, 72, 44), rgb(70, 46, 30), rgb(200, 170, 120), { MM.Wood, rgb(90, 60, 36) }),
		TaurexGale = mk("Black and yellow", rgb(22, 22, 24), rgb(230, 190, 20), rgb(250, 210, 40), { MM.DiamondPlate, rgb(30, 30, 34) }, rgb(255, 200, 40)),
		TaurexRoadster = mk("Black and white", rgb(230, 230, 230), rgb(24, 24, 26), rgb(40, 40, 40), { MM.DiamondPlate, rgb(30, 30, 34) }),
		TaurexSpectre = mk("Carbon red", rgb(22, 22, 24), rgb(170, 20, 26), rgb(240, 50, 50), { MM.DiamondPlate, rgb(30, 30, 34) }, rgb(255, 40, 40)),
		Rosso = mk("Rosso yellow", rgb(26, 26, 28), rgb(240, 200, 20), rgb(250, 220, 40), { MM.DiamondPlate, rgb(30, 30, 34) }),
		Mercury = mk("Papaya carbon", rgb(24, 24, 26), rgb(240, 120, 20), rgb(255, 140, 40), { MM.DiamondPlate, rgb(30, 30, 34) }, rgb(255, 130, 30)),
		Jaeger = mk("Carbon blue", rgb(24, 24, 28), rgb(30, 80, 190), rgb(70, 140, 255), { MM.DiamondPlate, rgb(30, 30, 34) }, rgb(70, 140, 255)),
		Vireo = mk("Blue carbon", rgb(20, 30, 70), rgb(24, 24, 26), rgb(80, 120, 255), { MM.DiamondPlate, rgb(30, 30, 34) }, rgb(90, 110, 255)),
		Dune = mk("Black and gold", rgb(22, 22, 24), rgb(180, 140, 50), rgb(220, 180, 70), { MM.Metal, rgb(180, 140, 50) }, rgb(255, 190, 80)),
		Aurora = mk("White future", rgb(236, 238, 242), rgb(170, 200, 230), rgb(60, 200, 255), { MM.SmoothPlastic, rgb(230, 232, 236) }, rgb(60, 220, 255)),
	}
	for id, th in add do T.THEMES[id] = th end
end

-- T.fitShell(car): after the body's meshes have exact collision shapes (CollisionFidelity = PreciseConvexDecomposition),
-- pulls cabin parts that poke out through the roof or windscreen back inside: the headliner is trimmed to the roof,
-- the rear-view mirror slides back under the glass, grab handles / dome light go under the roof.
function T.fitShell(car)
	local ch, inner = car:FindFirstChild("Chassis"), car:FindFirstChild("Interior")
	if not (ch and inner) then return "no cabin" end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { car.Body }
	local function topAt(x, z)
		local r = workspace:Raycast(ch.CFrame:PointToWorldSpace(V(x, 14, z)), ch.CFrame:VectorToWorldSpace(V(0, -18, 0)), rp)
		return r and W2L(ch, r.Position).Y or -99
	end
	local allWelds = {}
	for _, w in car:GetDescendants() do if w:IsA("WeldConstraint") and w.Enabled then w.Enabled = false; table.insert(allWelds, w) end end
	local notes = {}
	-- 1. headliner: the biggest centred panel that stays under the roof
	for _, p in inner:GetChildren() do
		if p:IsA("BasePart") and p.Name == "Headliner" then
			local l = W2L(ch, p.Position)
			local need = l.Y + p.Size.Y / 2 + 0.1
			local function rowHalf(z)
				local hx = 0
				for x = 0, p.Size.X / 2, 0.1 do
					if topAt(l.X + x, z) < need or topAt(l.X - x, z) < need then break end
					hx = x
				end
				return hx
			end
			local z0, z1 = l.Z, l.Z
			local halfW = rowHalf(l.Z)
			for z = l.Z, l.Z + p.Size.Z / 2, 0.2 do local h = rowHalf(z); if h < 1.2 then break end; z1 = z; halfW = math.min(halfW, h) end
			for z = l.Z, l.Z - p.Size.Z / 2, -0.2 do local h = rowHalf(z); if h < 1.2 then break end; z0 = z; halfW = math.min(halfW, h) end
			if z1 - z0 > 1 and halfW > 1 then
				p.Size = V(halfW * 2, p.Size.Y, z1 - z0)
				p.CFrame = ch.CFrame * CFrame.new(l.X, l.Y, (z0 + z1) / 2)
				table.insert(notes, string.format("headliner %.1f x %.1f", halfW * 2, z1 - z0))
			else
				p:Destroy(); table.insert(notes, "headliner removed")
			end
		end
	end
	-- 2. small roof parts: under the roof where they are, or gone
	for _, p in inner:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "GrabHandle" or p.Name == "DomeLight") then
			local l = W2L(ch, p.Position)
			local t = topAt(l.X, l.Z)
			if l.Y + p.Size.Y / 2 > t - 0.12 then
				if p.Name == "DomeLight" and t > l.Y - 0.6 then
					p.CFrame = p.CFrame - ch.CFrame.UpVector * (l.Y + p.Size.Y / 2 - (t - 0.15))
				else
					p:Destroy()
				end
			end
		end
	end
	-- 3. rear-view mirror: slides back (towards the driver) until the windscreen is above it
	local glass = inner:FindFirstChild("MirrorRear")
	if glass then
		local parts = {}
		for _, p in inner:GetChildren() do
			if p:IsA("BasePart") and (p.Name == "MirrorRear" or p.Name == "RearViewMirror" or p.Name == "MirrorStem" or p.Name == "MirrorMount") then table.insert(parts, p) end
		end
		local gl = W2L(ch, glass.Position)
		local eye = car:GetAttribute("EyeHeight") or (gl.Y - 0.3)
		-- the lowest outer surface across the mirror's width (the windscreen slopes, the roof is above)
		local function under(z) return math.min(topAt(gl.X - 0.45, z), topAt(gl.X + 0.45, z), topAt(gl.X, z - 0.08), topAt(gl.X, z + 0.08)) end
		local pick
		if under(gl.Z) < gl.Y + 0.1 + 0.12 then
			for d = 0, 2.0, 0.05 do
				local y = math.min(gl.Y, under(gl.Z + d) - 0.12 - 0.1)
				if y >= eye + 0.18 then pick = { d = d, y = y } break end
			end
			if not pick then pick = { d = 0, y = math.max(eye + 0.05, under(gl.Z) - 0.22) } end
			-- low canopies: no room for it ahead of the driver's face -> no rear-view mirror at all
			local seat = car:FindFirstChild("DriverSeat")
			local eyeZ = seat and (W2L(ch, seat.Position).Z - 0.3) or (gl.Z + 1.6)
			if gl.Z + pick.d > eyeZ - 0.7 then
				for _, p in parts do p:Destroy() end
				table.insert(notes, "rear mirror removed (no room)")
				pick = nil
			end
		end
		if glass.Parent and pick then
			local mv = ch.CFrame:VectorToWorldSpace(V(0, pick.y - gl.Y, pick.d))
			for _, p in parts do p.CFrame = p.CFrame + mv end
			table.insert(notes, string.format("rear mirror back %.2f down %.2f", pick.d, gl.Y - pick.y))
			-- the stem now reaches the glass right above it
			local stem, mount = inner:FindFirstChild("MirrorStem"), inner:FindFirstChild("MirrorMount")
			if stem then
				local sp = W2L(ch, stem.Position)
				local roofHere = topAt(sp.X, sp.Z) - 0.1
				local bottom = W2L(ch, glass.Position).Y + 0.12
				stem.Size = V(stem.Size.X, math.max(0.05, roofHere - bottom), stem.Size.Z)
				stem.CFrame = ch.CFrame * CFrame.new(sp.X, (roofHere + bottom) / 2, sp.Z)
				if mount then local mp = W2L(ch, mount.Position); mount.CFrame = ch.CFrame * CFrame.new(mp.X, roofHere - 0.03, mp.Z) end
			end
		end
	end
	-- 4. floor pieces that stick out past the body (seen from above, nothing of the body covers them): cut back
	for _, p in inner:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "Floor" or p.Name == "BootFloor" or p.Name == "ParcelShelf" or p.Name == "RearCushion" or p.Name == "LowerDash") then
			local l = W2L(ch, p.Position)
			local hx = p.Size.X / 2
			local function covered(z)
				return topAt(l.X, z) > -90 and topAt(l.X - hx * 0.85, z) > -90 and topAt(l.X + hx * 0.85, z) > -90
			end
			local z0, z1 = l.Z - p.Size.Z / 2, l.Z + p.Size.Z / 2
			local a0, a1 = z0, z1
			while a0 < a1 and not covered(a0) do a0 += 0.1 end
			while a1 > a0 and not covered(a1) do a1 -= 0.1 end
			if a1 - a0 < 0.2 then
				p:Destroy(); table.insert(notes, p.Name .. " removed")
			elseif a0 > z0 + 0.05 or a1 < z1 - 0.05 then
				p.Size = V(p.Size.X, p.Size.Y, a1 - a0)
				p.CFrame = ch.CFrame * CFrame.new(l.X, l.Y, (a0 + a1) / 2) * (ch.CFrame:ToObjectSpace(p.CFrame) - ch.CFrame:ToObjectSpace(p.CFrame).Position)
				table.insert(notes, string.format("%s cut to %.1f", p.Name, a1 - a0))
			end
		end
	end
	-- 5. cabin pieces poking out through the body's sides (door cards under a narrow sill, ...): hidden
	do
		local hidden = 0
		local function sideAt(sx, y, z)
			local r = workspace:Raycast(ch.CFrame:PointToWorldSpace(V(sx * 14, y, z)), ch.CFrame:VectorToWorldSpace(V(-sx * 14, 0, 0)), rp)
			return r and math.abs(W2L(ch, r.Position).X)
		end
		for _, p in inner:GetDescendants() do
			local nm = p.Name
			if p:IsA("BasePart") and p.Transparency < 1 and not nm:find("Mirror") and not nm:find("Seatbelt") then
				local cf = ch.CFrame:ToObjectSpace(p.CFrame)
				local sz = p.Size
				local hx = (math.abs(cf.RightVector.X) * sz.X + math.abs(cf.UpVector.X) * sz.Y + math.abs(cf.LookVector.X) * sz.Z) / 2
				local hy = (math.abs(cf.RightVector.Y) * sz.X + math.abs(cf.UpVector.Y) * sz.Y + math.abs(cf.LookVector.Y) * sz.Z) / 2
				local hz = (math.abs(cf.RightVector.Z) * sz.X + math.abs(cf.UpVector.Z) * sz.Y + math.abs(cf.LookVector.Z) * sz.Z) / 2
				local c = cf.Position
				local sx = c.X >= 0 and 1 or -1
				local outer = math.abs(c.X) + hx
				if math.abs(c.X) > 2.2 then -- door-side bits only (seats, dash and floor stay)
					local out = false
					for _, dy in { -hy, 0, hy } do
						for _, dz in { -hz, 0, hz } do
							local side = sideAt(sx, c.Y + dy * 0.9, c.Z + dz * 0.9)
							if side and side < outer - 0.04 then out = true break end
						end
						if out then break end
					end
					if out then p.Transparency = 1; p:SetAttribute("PokeHidden", true); hidden += 1 end
				end
			end
		end
		-- and through the ends (boot floors / back walls of short-tailed bodies, seen hanging out at the back)
		local function endAt(sz, x, y)
			local r = workspace:Raycast(ch.CFrame:PointToWorldSpace(V(x, y, sz * 16)), ch.CFrame:VectorToWorldSpace(V(0, 0, -sz * 16)), rp)
			return r and math.abs(W2L(ch, r.Position).Z)
		end
		for _, p in inner:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				local cf = ch.CFrame:ToObjectSpace(p.CFrame)
				local sz = p.Size
				local hx = (math.abs(cf.RightVector.X) * sz.X + math.abs(cf.UpVector.X) * sz.Y + math.abs(cf.LookVector.X) * sz.Z) / 2
				local hy = (math.abs(cf.RightVector.Y) * sz.X + math.abs(cf.UpVector.Y) * sz.Y + math.abs(cf.LookVector.Y) * sz.Z) / 2
				local hz = (math.abs(cf.RightVector.Z) * sz.X + math.abs(cf.UpVector.Z) * sz.Y + math.abs(cf.LookVector.Z) * sz.Z) / 2
				local c = cf.Position
				local zs = c.Z >= 0 and 1 or -1
				local outer = math.abs(c.Z) + hz
				if (p.Name == "Floor" or p.Name == "Tunnel" or p.Name == "FloorMat") and math.abs(c.Z) <= 2 then
					-- long floor pieces: trim each end back inside the body (measured a little higher, where the body is)
					local z0, z1 = c.Z - hz, c.Z + hz
					for _, zs2 in { -1, 1 } do
						local e
						for dy = 0.3, 1.5, 0.3 do e = endAt(zs2, c.X, c.Y + dy); if e then break end end
						if e then
							if zs2 > 0 and z1 > e - 0.3 then z1 = e - 0.3 end
							if zs2 < 0 and z0 < -(e - 0.3) then z0 = -(e - 0.3) end
						end
					end
					if z1 - z0 < hz * 2 - 0.05 and z1 > z0 then
						local rot = cf - cf.Position
						p.Size = (math.abs(cf.LookVector.Z) > 0.9) and V(sz.X, sz.Y, z1 - z0) or sz
						p.CFrame = ch.CFrame * CFrame.new(c.X, c.Y, (z0 + z1) / 2) * rot
						hidden += 1
					end
				end
				if math.abs(c.Z) > 2 then
					local out = false
					for _, dx in { -hx * 0.9, 0, hx * 0.9 } do
						for _, dy in { -hy * 0.9, hy * 0.9 } do
							local e = endAt(zs, c.X + dx, c.Y + dy)
							if not e or e < outer - 0.05 then out = true break end
						end
						if out then break end
					end
					if out then p.Transparency = 1; p:SetAttribute("PokeHidden", true); hidden += 1 end
				end
			end
		end
		if hidden > 0 then table.insert(notes, hidden .. " poking out hidden") end
	end
	for _, w in allWelds do if w.Parent then w.Enabled = true end end
	return table.concat(notes, ", ")
end

return T
