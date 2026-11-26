-- CarCheck (round 47): checks a built car for design errors, and fixes the common ones.
--   CC.precise(car, true|false)  body meshes get exact collision shapes (needed for every ray test), or back to Default.
--                                Slow (Studio works out each shape): run it in task.spawn and poll CC.status[car].
--   CC.check(car) -> report text + list of problems
--   CC.trimCabin(car)            interior parts reaching out past the body (a dash poking through the grille, a
--                                mirror above the roof, ...) are cut back to the body or hidden
local CC = {}
local V = Vector3.new
CC.status = {}

local function W2L(ch, v) return ch.CFrame:PointToObjectSpace(v) end
local function ext(ch, p)
	local cf = ch.CFrame:ToObjectSpace(p.CFrame)
	local sz = p.Size
	local hx = (math.abs(cf.RightVector.X) * sz.X + math.abs(cf.UpVector.X) * sz.Y + math.abs(cf.LookVector.X) * sz.Z) / 2
	local hy = (math.abs(cf.RightVector.Y) * sz.X + math.abs(cf.UpVector.Y) * sz.Y + math.abs(cf.LookVector.Y) * sz.Z) / 2
	local hz = (math.abs(cf.RightVector.Z) * sz.X + math.abs(cf.UpVector.Z) * sz.Y + math.abs(cf.LookVector.Z) * sz.Z) / 2
	return cf.Position, V(hx, hy, hz), cf
end
CC.ext = ext

function CC.precise(car, on)
	CC.status[car] = "working"
	local list = {}
	for _, p in car.Body:GetDescendants() do if p:IsA("MeshPart") then table.insert(list, p) end end
	local want = on and Enum.CollisionFidelity.PreciseConvexDecomposition or Enum.CollisionFidelity.Default
	local t = os.clock()
	for i, p in list do
		if p.CollisionFidelity ~= want and not p:GetAttribute("KeepFidelity") then
			pcall(function() p.CollisionFidelity = want end)
			task.wait()
		end
	end
	CC.status[car] = string.format("done %d in %.1fs", #list, os.clock() - t)
end

local function bodyRP(car)
	local solid = {}
	for _, p in car.Body:GetDescendants() do
		-- (windows count: they close the cabin)
		if p:IsA("BasePart") and p.Transparency < 0.95 and p.Name ~= "LampCover" then table.insert(solid, p) end
	end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = solid
	return rp
end

local function probes(car)
	local ch = car.Chassis
	local rp = bodyRP(car)
	local P = {}
	function P.top(x, z)
		local r = workspace:Raycast(ch.CFrame:PointToWorldSpace(V(x, 14, z)), ch.CFrame:VectorToWorldSpace(V(0, -18, 0)), rp)
		return r and W2L(ch, r.Position).Y
	end
	function P.side(sx, y, z)
		local r = workspace:Raycast(ch.CFrame:PointToWorldSpace(V(sx * 14, y, z)), ch.CFrame:VectorToWorldSpace(V(-sx * 14, 0, 0)), rp)
		return r and math.abs(W2L(ch, r.Position).X)
	end
	function P.e(sz, x, y)
		local r = workspace:Raycast(ch.CFrame:PointToWorldSpace(V(x, y, sz * 20)), ch.CFrame:VectorToWorldSpace(V(0, 0, -sz * 20)), rp)
		return r and math.abs(W2L(ch, r.Position).Z)
	end
	return P
end
CC.probes = probes

local function outside(P, q, tol)
	tol = tol or 0.05
	local t = P.top(q.X, q.Z)
	if not t or q.Y > t + tol then return "top" end
	local sx = q.X >= 0 and 1 or -1
	local s = P.side(sx, q.Y, q.Z)
	if s and math.abs(q.X) > s + tol then return "side" end
	local sz = q.Z >= 0 and 1 or -1
	local e = P.e(sz, q.X, q.Y)
	if e and math.abs(q.Z) > e + tol then return "end" end
	return nil
end
CC.outside = outside

-- the bottom front edge of the windscreen (z in the car's frame, front = -Z): the cabin ends there; anything of
-- the interior further forward sits under the bonnet and shows through grilles and gaps
function CC.firewall(car)
	-- the roof line seen from above, from the driver forward: the windscreen falls steeply, the bonnet hardly at all;
	-- the base is where the steep fall ends
	local ch = car.Chassis
	local P = probes(car)
	local seat = car:FindFirstChild("DriverSeat")
	local z0 = seat and W2L(ch, seat.Position).Z or 0
	local function top(z)
		local a, b = P.top(1.0, z), P.top(-1.0, z)
		if not a or not b then return nil end
		return math.max(a, b)
	end
	local steep = false
	local prev = top(z0)
	for z = z0 - 0.25, z0 - 9, -0.25 do
		local t = top(z)
		if not t or not prev then return nil end
		local slope = (prev - t) / 0.25
		if slope > 0.5 then steep = true
		elseif steep and slope < 0.3 then return z + 0.25 end
		prev = t
	end
	return nil
end

local SKIP_TRIM = { MirrorLeft = true, MirrorRight = true, MirrorHousingAdded = true, MirrorArmAdded = true }
function CC.trimCabin(car)
	local ch, inner = car.Chassis, car:FindFirstChild("Interior")
	if not inner then return "no interior" end
	local P = probes(car)
	local notes, cut, hid = {}, 0, 0
	local allWelds = {}
	for _, w in inner:GetDescendants() do if w:IsA("WeldConstraint") and w.Enabled then w.Enabled = false; table.insert(allWelds, w) end end
	for _, p in inner:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 and not SKIP_TRIM[p.Name] then
			local c, h, cf = ext(ch, p)
			local bad = {}
			for _, dx in { -0.85, 0, 0.85 } do for _, dy in { -0.85, 0.85 } do for _, dz in { -0.9, 0, 0.9 } do
				local q = c + V(h.X * dx, h.Y * dy, h.Z * dz)
				local why = outside(P, q, 0.06)
				if why then table.insert(bad, { q = q, dz = dz, dx = dx, why = why }) end
			end end end
			if #bad > 0 then
				local front, back, other = 0, 0, 0
				for _, b in bad do if b.dz < 0 then front += 1 elseif b.dz > 0 then back += 1 else other += 1 end end
				local axisZ = math.abs(cf.LookVector.Z) > 0.9 or math.abs(cf.RightVector.Z) > 0.9 or math.abs(cf.UpVector.Z) > 0.9
				local done = false
				if axisZ and other == 0 and (front == 0 or back == 0) and h.Z > 0.4 then
					local sgn = front > 0 and -1 or 1
					local z0, z1 = c.Z - h.Z, c.Z + h.Z
					local edge = sgn < 0 and z0 or z1
					local step = 0.1
					local ok = false
					for _ = 1, math.floor(h.Z * 2 / step) do
						edge -= sgn * step
						local allIn = true
						for _, dx in { -0.85, 0, 0.85 } do for _, dy in { -0.85, 0.85 } do
							if outside(P, V(c.X + h.X * dx, c.Y + h.Y * dy, edge), 0.06) then allIn = false end
						end end
						if allIn then ok = true break end
					end
					if ok then
						if sgn < 0 then z0 = edge else z1 = edge end
						if z1 - z0 > 0.15 then
							local newLen = z1 - z0
							local s = p.Size
							if math.abs(cf.LookVector.Z) > 0.9 then s = V(s.X, s.Y, newLen)
							elseif math.abs(cf.RightVector.Z) > 0.9 then s = V(newLen, s.Y, s.Z)
							else s = V(s.X, newLen, s.Z) end
							p.Size = s
							p.CFrame = ch.CFrame * CFrame.new(c.X, c.Y, (z0 + z1) / 2) * (cf - cf.Position)
							cut += 1; done = true
							table.insert(notes, string.format("%s cut %s to %.1f", p.Name, sgn < 0 and "front" or "back", newLen))
						end
					end
				end
				if not done then
					p.Transparency = 1; p:SetAttribute("PokeHidden", true); hid += 1
					table.insert(notes, p.Name .. " hidden (" .. bad[1].why .. ")")
				end
			end
		end
	end
	-- nothing of the cabin ahead of the windscreen's bottom edge (a dash poking through the grille)
	local fw = CC.firewall(car)
	if fw then
		local limit = fw - 0.35
		for _, p in inner:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 and not SKIP_TRIM[p.Name] then
				local c, h, cf = ext(ch, p)
				if c.Z + h.Z < limit then
					p.Transparency = 1; p:SetAttribute("PokeHidden", true); hid += 1
					table.insert(notes, p.Name .. " hidden (under the bonnet)")
				elseif c.Z - h.Z < limit then
					local z0, z1 = limit, c.Z + h.Z
					local newLen = z1 - z0
					local s = p.Size
					local along = math.abs(cf.LookVector.Z) > 0.9 and "Z" or math.abs(cf.RightVector.Z) > 0.9 and "X" or math.abs(cf.UpVector.Z) > 0.9 and "Y"
					if along and p.ClassName == "Part" then
						if along == "Z" then s = V(s.X, s.Y, newLen) elseif along == "X" then s = V(newLen, s.Y, s.Z) else s = V(s.X, newLen, s.Z) end
						p.Size = s
						p.CFrame = ch.CFrame * CFrame.new(c.X, c.Y, (z0 + z1) / 2) * (cf - cf.Position)
						cut += 1
						table.insert(notes, string.format("%s cut at the windscreen (%.1f)", p.Name, newLen))
					end
				end
			end
		end
		table.insert(notes, string.format("windscreen base z %.1f", fw))
	end
	for _, w in allWelds do if w.Parent then w.Enabled = true end end
	return string.format("cut %d hidden %d: %s", cut, hid, table.concat(notes, "; "))
end

function CC.check(car)
	local ch = car.Chassis
	local probs, info = {}, {}
	local function bad(s) table.insert(probs, s) end
	local n = 0
	for _, p in car:GetDescendants() do if p:IsA("BasePart") then n += 1 end end
	table.insert(info, "parts " .. n)
	if n > 420 then bad("many parts (" .. n .. ")") end
	for _, d in car:GetDescendants() do
		if d:IsA("LuaSourceContainer") then bad("SCRIPT " .. d:GetFullName()) end
		if d:IsA("Decal") or d:IsA("Texture") then bad("decal " .. d.Parent.Name .. "/" .. d.Name) end
		if d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
			local ours = d.Name == "PlateGui" or d.Parent.Name:find("Plate") or d:GetAttribute("Ours") or d.Parent.Name == "Chassis"
				or (car:FindFirstChild("Interior") and d:IsDescendantOf(car.Interior))
			if not ours then bad("gui " .. d.Parent.Name .. "/" .. d.Name) end
		end
		if d:IsA("BasePart") then
			local l = d.Name:lower()
			if d.Name ~= "WheelBadge" and d.Name ~= "BadgeCover" and (l:find("logo") or l:find("badge") or l:find("emblem") or l:find("decal") or l:find("sticker")) then bad("named " .. d.Name) end
		end
	end
	local wy = {}
	for _, w in car:GetChildren() do
		if w.Name:match("^Wheel_%a+$") and w:IsA("BasePart") then
			local l = W2L(ch, w.Position)
			table.insert(wy, l.Y - w.Size.Y / 2)
		end
	end
	local ground = math.huge
	for _, y in wy do ground = math.min(ground, y) end
	local low = math.huge
	local lowName
	for _, p in car.Body:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.9 then
			local c, h = ext(ch, p)
			if c.Y - h.Y < low then low = c.Y - h.Y; lowName = p.Name end
		end
	end
	table.insert(info, string.format("ground clearance %.2f (%s)", low - ground, tostring(lowName)))
	if low - ground < 0.15 then bad(string.format("body scrapes the ground (%.2f)", low - ground)) end
	if low - ground > 1.6 and not car:GetAttribute("Offroad") then bad(string.format("body very high (%.2f)", low - ground)) end
	local tyreBottom = math.huge
	for _, p in car:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "WheelTyre" or p.Name == "WheelRim") and p.Transparency < 0.95 then
			local c, h = ext(ch, p)
			tyreBottom = math.min(tyreBottom, c.Y - h.Y)
		end
	end
	if tyreBottom < math.huge then
		table.insert(info, string.format("tyre bottom %.2f vs wheel %.2f", tyreBottom, ground))
		if math.abs(tyreBottom - ground) > 0.25 then bad(string.format("tyres float/sink %.2f", tyreBottom - ground)) end
	end
	local L = car:FindFirstChild("Lights")
	local lamp = {}
	if L then
		for _, h in L:GetChildren() do
			local own, est = 0, 0
			for _, c in h:GetChildren() do
				if c:IsA("BasePart") and c:GetAttribute("Role") then if c:GetAttribute("OwnLamp") then own += 1 else est += 1 end end
			end
			lamp[h.Name] = { own = own, est = est }
		end
		for _, need in { "Headlight_Left", "Headlight_Right", "TailLight_Left", "TailLight_Right", "Indicator_FrontLeft", "Indicator_FrontRight", "Indicator_RearLeft", "Indicator_RearRight" } do
			local x = lamp[need]
			if not x or x.own + x.est == 0 then
				local other = need:gsub("Left$", "X"):gsub("Right$", "Left"):gsub("X$", "Right")
				local o = lamp[other]
				if not (need:match("^Headlight") or need:match("^TailLight")) or not o or o.own == 0 then bad("no lamp in " .. need) end
			end
		end
		local s = {}
		for k, v in lamp do table.insert(s, string.format("%s %d+%d", k, v.own, v.est)) end
		table.sort(s)
		table.insert(info, "lamps own+est: " .. table.concat(s, " "))
	else
		bad("no Lights folder")
	end
	local seat = car:FindFirstChild("DriverSeat")
	if seat then
		local l = W2L(ch, seat.Position)
		local P = probes(car)
		local headY = l.Y + seat.Size.Y / 2 + 2.6
		local roof = P.top(l.X, l.Z + 0.3)
		table.insert(info, string.format("seat %.1f,%.1f,%.1f roof %.2f head %.2f", l.X, l.Y, l.Z, roof or -1, headY))
		if roof and roof > l.Y + 1 and roof < headY + 0.05 and not car:GetAttribute("Open") then bad(string.format("head through roof by %.2f", headY - roof)) end
		if math.abs(seat.CFrame.LookVector:Dot(ch.CFrame.LookVector)) < 0.95 then bad("seat not facing forward") end
		if seat.CFrame.LookVector:Dot(ch.CFrame.LookVector) < 0 then bad("seat backwards") end
	end
	if car:FindFirstChild("Interior") then
		local P = probes(car)
		local outN, names = 0, {}
		for _, p in car.Interior:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 and not SKIP_TRIM[p.Name] then
				local c, h = ext(ch, p)
				for _, d in { V(0, 0, 0), V(0.8, 0.8, 0.9), V(-0.8, 0.8, -0.9), V(0.8, -0.8, -0.9), V(-0.8, -0.8, 0.9) } do
					local why = outside(P, c + V(h.X * d.X, h.Y * d.Y, h.Z * d.Z), 0.08)
					if why then outN += 1; names[p.Name .. "(" .. why .. ")"] = true break end
				end
			end
		end
		if outN > 0 then
			local s = {} for k in names do table.insert(s, k) end
			bad(outN .. " cabin parts outside the body: " .. table.concat(s, ", "))
		end
	end
	-- number plates: one at the back, centred, at the back end, seen from behind; none at the front
	do
		local plate = car.Body:FindFirstChild("PlateRear")
		if not plate then bad("no rear plate") else
			local c, h = ext(ch, plate)
			local zmax = -math.huge
			for _, p in car.Body:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.95 then local c2, h2 = ext(ch, p); zmax = math.max(zmax, c2.Z + h2.Z) end end
			if math.abs(c.X) > 0.35 then bad(string.format("rear plate off-centre %.2f", c.X)) end
			if c.Z < zmax - 2.6 then bad("rear plate not at the back") end
			local list = {}
			for _, p in car:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.6 and p.Name ~= "LampGlass" then table.insert(list, p) end end
			local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = list
			local seen = 0
			local q0 = plate.CanQuery; plate.CanQuery = true
			for _, dx in { -0.35, 0, 0.35 } do for _, dy in { -0.3, 0, 0.3 } do -- (inside the edges: a plate tilted to the surface has a taller box than face)
				local from = ch.CFrame:PointToWorldSpace(V(c.X + h.X * dx * 2, c.Y + h.Y * dy * 2, zmax + 5))
				local r = workspace:Raycast(from, ch.CFrame:VectorToWorldSpace(V(0, 0, -8)), rp)
				if r and (r.Instance == plate or r.Instance.Name == "PlateRecess") then seen += 1 end
			end end
			plate.CanQuery = q0
			table.insert(info, string.format("plate y %.2f seen %d/9", c.Y, seen))
			if seen < 6 then bad("rear plate hidden or poking (" .. seen .. "/9 seen)") end
		end
		for _, n in { "FrontPlate", "PlateFront", "LPlate_Front" } do
			local f = car:FindFirstChild(n, true)
			if f and f:IsA("BasePart") and f.Transparency < 0.9 then bad("front plate present") end
		end
	end
	local _, sz = car:GetBoundingBox()
	table.insert(info, string.format("size %.1f x %.1f x %.1f", sz.X, sz.Y, sz.Z))
	return #probs == 0 and "OK" or ("PROBLEMS: " .. table.concat(probs, " | ")), table.concat(info, " | "), probs
end

-- photo pose: a turned-round twin beside the car, so one picture shows the car's front and (the twin's) back.
-- returns camera position + look-at for screen_capture. lit = lamps on (night shot)
function CC.pose(car, lit, OL)
	local old = car.Parent:FindFirstChild(car.Name .. "_Twin"); if old then old:Destroy() end
	local cf, sz = car:GetBoundingBox()
	local twin = car:Clone()
	twin.Name = car.Name .. "_Twin"
	for _, d in twin:GetDescendants() do
		if d:IsA("BasePart") then d.Anchored = true end
		-- (a photo copy: box shapes, so Studio doesn't work out exact shapes for it again)
		if d:IsA("MeshPart") then pcall(function() d.CollisionFidelity = Enum.CollisionFidelity.Box end) end
	end
	local piv = car.Chassis.CFrame
	local gap = sz.X + 2.5
	local tp = twin:GetPivot()
	local rel = piv:ToObjectSpace(tp)
	twin:PivotTo(CFrame.new(piv.Position + piv.RightVector * gap) * CFrame.Angles(0, math.pi, 0) * (piv - piv.Position) * rel)
	twin.Parent = car.Parent
	if OL then OL.preview(car, lit); OL.preview(twin, lit) end
	game.Lighting.ClockTime = lit and 21 or 14
	local mid = piv.Position + piv.RightVector * gap / 2
	local camAt = mid + piv.LookVector * (sz.Z * 0.62 + 9) + V(0, sz.Y * 0.45 + 1.2, 0) - piv.RightVector * 2
	return { camAt.X, camAt.Y, camAt.Z }, { mid.X, mid.Y - 0.4, mid.Z }
end
function CC.unpose(car, OL)
	local old = car.Parent:FindFirstChild(car.Name .. "_Twin"); if old then old:Destroy() end
	if OL then OL.preview(car, false) end
	game.Lighting.ClockTime = 14
end

return CC
