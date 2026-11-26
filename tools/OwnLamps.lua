-- OwnLamps (round 47, creator 2026-11-17 00:29): each new car keeps its ORIGINAL lamp shapes. The lamp parts of the
-- source model (A-Chassis names F / R / FLI / FRI / RLI / RRI / RV, or names like headlight / tail / brake / blinker /
-- reverse, or any glowing part at either end of the car) are found, sorted into roles by name, colour and position,
-- and glowing copies of them are put into the built car's Lights holders, which CarServer already switches
-- (Role = HeadMesh / DRL / High / Tail / Brake / Ind / Rev). Where a car gets its own lamp for a holder, the estimated
-- lenses there are removed.
-- Usage: OL.apply(car, src [, over]) -> report table. over = { [partName] = "head"|"tail"|"brake"|"ind"|"rev"|"drl"|"skip" }
local OL = {}
local V = Vector3.new

local COL = {
	head = Color3.fromRGB(255, 246, 232), drl = Color3.fromRGB(255, 250, 245), high = Color3.fromRGB(240, 245, 255),
	tail = Color3.fromRGB(255, 28, 24), brake = Color3.fromRGB(255, 20, 20), ind = Color3.fromRGB(255, 92, 0),
	rev = Color3.fromRGB(255, 255, 255),
}
OL.COL = COL
local ROLE = { head = "HeadMesh", drl = "DRL", high = "High", tail = "Tail", brake = "Brake", ind = "Ind", rev = "Rev" }
local DIM = { head = 0.55, tail = 0.45, ind = 0.5 } -- (ind: the soft start / end of each blink)

local function lower(s) return string.lower(s) end
local EXACT = {
	f = "head", hb = "high", hb1 = "high", hb2 = "high", highbeams = "high", lowbeam = "head", lowbeam1 = "head", lowbeam2 = "head",
	lowbeam3 = "head", lowbeam4 = "head", drl = "drl", drl1 = "drl", drl2 = "drl", drls = "drl", dlr = "drl",
	r = "tail", rb = "brake", brake = "brake", brake2 = "brake", brakes = "brake", brakelight = "brake", brakelights = "brake",
	fli = "ind", fri = "ind", rli = "ind", rri = "ind", li = "ind", ri = "ind", li1 = "ind", li2 = "ind", ri1 = "ind", ri2 = "ind",
	ts = "ind", t = "tail", blinker = "ind", rv = "rev", rev = "rev", reverse = "rev", rev_l = "rev", rev_r = "rev",
	turn_lf = "ind", turn_rf = "ind", turnsignal = "ind", turnsignal1 = "ind", turnsignal2 = "ind",
	headlight_l = "head", headlight_r = "head", tail_l = "tail", tail_r = "tail", brake_m = "brake",
}
local function byName(n)
	local l = lower(n)
	-- (not lamps: tailgate, tailpipe, ...)
	if l:find("wheel") or l:find("tire") or l:find("tyre") or l:find("untitled") then return "skip" end
	if l:find("disc") or l:find("caliper") or l:find("rotor") or l:find("pedal") or l:find("fluid") or l:find("drum") or l:find("axle") or l:find("diff") or l:find("shoe") then return "skip" end
	l = l:gsub("tail_?gate", ""):gsub("tail_?pipe", ""):gsub("headrest", ""):gsub("headliner", "")
	if EXACT[l] then return EXACT[l] end
	if l:find("indicat") or l:find("blinker") or l:find("turn") or l:find("signal") then return "ind" end
	if l:find("revers") then return "rev" end
	if l:find("brake") or l:find("stop") then return "brake" end
	if l:find("tail") or l:find("rear light") or l:find("rearlight") or l:find("rearled") or l:find("r_light") then return "tail" end
	if l:find("drl") or l:find("daytime") then return "drl" end
	if l:find("high") and (l:find("beam") or l:find("light")) then return "high" end
	if l:find("head") and not l:find("rest") and not l:find("liner") then return "head" end
	if l:find("lowbeam") or l:find("low beam") or l:find("main lamp") then return "head" end
	if l:find("fog") then return "skip" end
	if l:find("light") or l:find("lamp") or l:find("lens") or l:find("%f[%a]led") or l:find("glow") or l:find("bulb") then return "any" end
	return nil
end
OL.byName = byName
local function hueKind(c)
	local r, g, b = c.R, c.G, c.B
	local mx, mn = math.max(r, g, b), math.min(r, g, b)
	local sat = mx > 0 and (mx - mn) / mx or 0
	if sat < 0.28 and mx > 0.45 then return "white" end
	if r > 0.35 and g > r * 0.3 and g < r * 0.85 and b < g * 0.7 then return "amber" end
	if r > 0.15 and r > g * 1.8 and r > b * 1.6 then return "red" end
	if b > r and b > 0.5 and sat < 0.6 then return "white" end -- blue-ish lamp glass
	return "other"
end
OL.hueKind = hueKind

-- a big mesh both models share gives the source -> built transform (and the scale)
local function anchorPair(src, body)
	local byId = {}
	for _, p in body:GetDescendants() do
		if p:IsA("MeshPart") and p.MeshId ~= "" then
			byId[p.MeshId] = byId[p.MeshId] or {}
			table.insert(byId[p.MeshId], p)
		end
	end
	local srcCount = {}
	for _, q in src:GetDescendants() do if q:IsA("MeshPart") then srcCount[q.MeshId] = (srcCount[q.MeshId] or 0) + 1 end end
	local best, bestVol
	for _, p in src:GetDescendants() do
		if p:IsA("MeshPart") and p.MeshId ~= "" and p.Transparency < 0.98 then
			local list = byId[p.MeshId]
			if list and #list == 1 and srcCount[p.MeshId] == 1 then
				local vol = p.Size.X * p.Size.Y * p.Size.Z
				if not bestVol or vol > bestVol then best, bestVol = p, vol end
			end
		end
	end
	if not best then return nil end
	local built = byId[best.MeshId][1]
	local s = built.Size.Magnitude / best.Size.Magnitude
	return best, built, s
end
OL.anchorPair = anchorPair

local function newHolder(lights, ch, name)
	local h = lights:FindFirstChild(name)
	if h then return h end
	h = Instance.new("Part"); h.Name = name; h.Size = V(0.2, 0.2, 0.2); h.CFrame = ch.CFrame; h.Transparency = 1
	h.CanCollide = false; h.CanQuery = false; h.CanTouch = false; h.Massless = true; h.Anchored = ch.Anchored
	h:SetAttribute("HideAlways", true)
	h.Parent = lights
	local w = Instance.new("WeldConstraint"); w.Part0 = ch; w.Part1 = h; w.Parent = h
	return h
end

-- how much of a lamp can be seen from outside the car (0..1): rays from 6 studs out towards a 4x3 grid over the
-- lamp; a ray that hits the body clearly before reaching the lamp is blocked. Lamps buried behind a lens that is part
-- of a big body mesh score low and are left to the estimated lenses instead.
function OL.visible(body, g, outward, solid)
	-- rays only count where they would hit the lamp itself; blocked = something solid of the body hit first
	if not solid then
		solid = {}
		for _, p in body:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.4 and p.Material ~= Enum.Material.Glass then table.insert(solid, p) end end
	end
	local oldParent, oldQ, oldT = g.Parent, g.CanQuery, g.Transparency
	g.Parent = body; g.CanQuery = true; g.Transparency = 0.5
	-- (the body's own copy of this lamp, or a lens hugging it, is the lamp - not something in front of it)
	local list = {}
	local gm = g.Size.Magnitude
	for _, p in solid do
		if not ((p.Position - g.Position).Magnitude < gm * 0.25 and p.Size.Magnitude < gm * 1.25) then table.insert(list, p) end
	end
	table.insert(list, g)
	local all = RaycastParams.new(); all.FilterType = Enum.RaycastFilterType.Include; all.FilterDescendantsInstances = list
	local only = RaycastParams.new(); only.FilterType = Enum.RaycastFilterType.Include; only.FilterDescendantsInstances = { g }
	local up = math.abs(outward.Y) > 0.9 and Vector3.xAxis or Vector3.yAxis
	local right = outward:Cross(up).Unit
	up = right:Cross(outward).Unit
	local ext = g.Size / 2
	local cf = g.CFrame
	local function span(dir)
		local l = cf:VectorToObjectSpace(dir)
		return math.abs(l.X) * ext.X + math.abs(l.Y) * ext.Y + math.abs(l.Z) * ext.Z
	end
	local wR, wU = span(right), span(up)
	local seen, n = 0, 0
	for i = -3, 3 do for j = -2, 2 do
		for _, tilt in { 0, 1 } do
			local S = cf.Position + right * (wR * i / 3.5) + up * (wU * j / 2.5)
			local O = S + outward * 6 + right * (tilt * i * 0.5) + up * (tilt * 0.8)
			local d = (S - O).Unit * 9
			if workspace:Raycast(O, d, only) then
				n += 1
				local h = workspace:Raycast(O, d, all)
				if h and h.Instance == g then seen += 1 end
			end
		end
	end end
	g.Parent = oldParent; g.CanQuery = oldQ; g.Transparency = oldT
	return n > 0 and seen / n or 0, n
end

function OL.flatten(car, g, base, outLocal, solid)
	local ch = car.Chassis
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = solid
	local lc = base:ToObjectSpace(g.CFrame)
	local sz = g.Size
	local hx = (math.abs(lc.RightVector.X) * sz.X + math.abs(lc.UpVector.X) * sz.Y + math.abs(lc.LookVector.X) * sz.Z) / 2
	local hy = (math.abs(lc.RightVector.Y) * sz.X + math.abs(lc.UpVector.Y) * sz.Y + math.abs(lc.LookVector.Y) * sz.Z) / 2
	local hz = (math.abs(lc.RightVector.Z) * sz.X + math.abs(lc.UpVector.Z) * sz.Y + math.abs(lc.LookVector.Z) * sz.Z) / 2
	local c = lc.Position
	local alongX = math.abs(outLocal.X) > 0.5
	local best
	for _, a in { -0.6, 0, 0.6 } do for _, b in { -0.6, 0, 0.6 } do
		local q = alongX and Vector3.new(c.X, c.Y + hy * b, c.Z + hz * a) or Vector3.new(c.X + hx * a, c.Y + hy * b, c.Z)
		local O = q + outLocal * 4
		local r = workspace:Raycast(base:PointToWorldSpace(O), base:VectorToWorldSpace(-outLocal * 6), rp)
		if r then
			local d = base:PointToObjectSpace(r.Position):Dot(outLocal)
			if not best or d > best then best = d end
		end
	end end
	if not best then return nil end
	local lampOut = c:Dot(outLocal)
	if best - lampOut > 1.2 then return nil end -- (something far in front: not the lamp's own lens)
	local f = Instance.new("Part")
	f.Name = "OwnLamp"; f.Material = Enum.Material.Neon; f.CastShadow = false
	f.CanCollide = false; f.CanTouch = false; f.CanQuery = false; f.Massless = true; f.Anchored = ch.Anchored
	local d = best + 0.03
	local pos
	if alongX then
		f.Size = Vector3.new(0.04, hy * 1.8, hz * 1.8)
		pos = Vector3.new(outLocal.X * d, c.Y, c.Z)
	else
		f.Size = Vector3.new(hx * 1.8, hy * 1.8, 0.04)
		pos = Vector3.new(c.X, c.Y, outLocal.Z * d)
	end
	f.CFrame = base * CFrame.new(pos)
	for k, v in g:GetAttributes() do f:SetAttribute(k, v) end
	f.Color = g.Color; f.Transparency = 1
	f:SetAttribute("OnTrans", 0.3); f:SetAttribute("DimTrans", 0.6); f:SetAttribute("Flat", true)
	return f
end

function OL.apply(car, src, over)
	over = over or {}
	local ch, body, lights = car.Chassis, car.Body, car:FindFirstChild("Lights")
	local rep = { found = {}, skipped = {}, holders = {} }
	if not lights then rep.err = "no Lights folder" return rep end
	local sp, bp, s = anchorPair(src, body)
	if not sp then rep.err = "no shared mesh to map lamps" return rep end
	rep.scale = s
	local base = ch.CFrame
	local zmin, zmax = math.huge, -math.huge
	for _, p in body:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.98 then
			local z = base:PointToObjectSpace(p.Position).Z
			zmin = math.min(zmin, z); zmax = math.max(zmax, z)
		end
	end
	local L = zmax - zmin
	local xmax, ymin = 0, math.huge
	for _, p in body:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.98 and math.max(p.Size.X, p.Size.Y, p.Size.Z) > 2 then
			local q = base:PointToObjectSpace(p.Position)
			xmax = math.max(xmax, math.abs(q.X)); ymin = math.min(ymin, q.Y)
		end
	end
	do
		local ymax = -math.huge
		for _, q in body:GetDescendants() do if q:IsA("BasePart") and q.Transparency < 0.98 then ymax = math.max(ymax, base:PointToObjectSpace(q.Position).Y) end end
		OL.roofY = ymax
	end
	local solid = {}
	for _, p in body:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.4 and p.Material ~= Enum.Material.Glass then table.insert(solid, p) end end
	local made = {}
	for _, p in src:GetDescendants() do
		if p:IsA("BasePart") and not p:IsA("Seat") and not p:IsA("VehicleSeat") then
			local kind = over[p.Name]
			local nameKind = byName(p.Name)
			local lit = p:FindFirstChildWhichIsA("Light") ~= nil
			local glow = p.Material == Enum.Material.Neon
			if kind == nil and (nameKind or lit or glow) then kind = nameKind or "any" end
			local big = math.max(p.Size.X, p.Size.Y, p.Size.Z)
			if kind and kind ~= "skip" and big >= 0.18 and big * s < L * 0.45 then
				local rel = sp.CFrame:ToObjectSpace(p.CFrame)
				local cf = bp.CFrame * CFrame.new(rel.Position * s) * (rel - rel.Position)
				local l = base:PointToObjectSpace(cf.Position)
				local front = l.Z < zmin + L * 0.3
				local rear = l.Z > zmax - L * 0.3
				local hue = hueKind(p.Color)
				-- (lamps that land outside the body: parts of the creator's model that hang loose, e.g. props under the car)
				if l.Z > zmax + 0.4 or l.Z < zmin - 0.4 or math.abs(l.X) > xmax + 1.2 or l.Y < ymin - 1.0 then kind = nil end
				if kind == "any" then
					if hue == "amber" then kind = "ind"
					elseif front and hue == "white" then kind = "head"
					elseif rear and hue == "red" then kind = "tail"
					elseif rear and hue == "white" then kind = "tail" -- (white lens, red from the texture / light)
					else kind = nil end
				end
				if kind == "head" or kind == "drl" or kind == "high" then if not front then kind = (hue == "red" and rear) and "tail" or nil end end
				-- (a 'head' lamp down at the bottom of the bumper is a fog / under light, not a headlamp)
				if (kind == "head" or kind == "high" or kind == "drl") and l.Y < 0.15 then kind = nil end
				if (kind == "tail" or kind == "brake" or kind == "rev") and not rear then kind = nil end
				if kind == "ind" and not (front or rear) and math.abs(l.X) < 1 then kind = nil end
				-- a red lamp in the middle, high up at the back, is the high centre brake light
				if (kind == "tail" or kind == "brake") and math.abs(l.X) < 0.6 and math.max(p.Size.X, p.Size.Y, p.Size.Z) * s < 2.5 then
					local hi = l.Y > (OL.roofY or 99) - 2.2
					local strip = big * s >= 0.6 and math.min(p.Size.X, p.Size.Y, p.Size.Z) * s < 0.35
					if hi and strip then kind = "brake" elseif hi then kind = nil end
				end
				-- (unnamed little glowing bits are lettering, not lamps)
				if kind and nameKind == nil and over[p.Name] == nil and big * s < 0.5 then kind = nil end
				-- (a small glowing piece in the middle of the nose or tail is a maker's logo, not a lamp)
				if kind and kind ~= "brake" and math.abs(l.X) < 0.5 and big * s < 1.2 then kind = nil end
				-- (nothing at the back below the axles is a lamp: axle, drums, a diffuser)
				if (kind == "tail" or kind == "brake" or kind == "rev") and l.Y < 0.05 then kind = nil end
				-- (tiny red dots down at the bottom: reflectors / rear fogs in a diffuser, not tail lamps)
				if (kind == "tail" or kind == "brake") and big * s < 0.35 and l.Y < 0.3 then kind = nil end
				if kind then
					local g = p:Clone()
					for _, c in g:GetChildren() do if not (c:IsA("SpecialMesh") or c:IsA("BlockMesh") or c:IsA("CylinderMesh")) then c:Destroy() end end
					pcall(function() g.TextureID = "" end)
					local grow = p.Transparency >= 0.98 and 1.0 or 1.03
					g.Size = p.Size * s * grow
					for _, m in g:GetChildren() do if m:IsA("SpecialMesh") then m.Scale = m.Scale * s * grow end end
					g.CFrame = cf
					g.Name = "OwnLamp"
					g.Material = Enum.Material.Neon; g.CastShadow = false; g.Reflectance = 0
					g.CanCollide = false; g.CanTouch = false; g.CanQuery = false; g.Massless = true; g.Anchored = ch.Anchored
					local colour = COL[kind]
					if kind == "ind" and hue == "red" then colour = COL.tail end
					g.Color = colour; g.Transparency = 1
					g:SetAttribute("Role", ROLE[kind]); g:SetAttribute("OwnLamp", true); g:SetAttribute("SrcName", p.Name)
					g:SetAttribute("OffColor", colour); g:SetAttribute("DimColor", colour); g:SetAttribute("OnColor", colour)
					g:SetAttribute("OffMat", "Neon"); g:SetAttribute("OffTrans", 1)
					g:SetAttribute("DimTrans", DIM[kind] or 1); g:SetAttribute("OnTrans", (kind == "head" or kind == "drl" or kind == "high") and 0.08 or 0.12)
					local side = l.X < 0 and "Left" or "Right"
					local outLocal = front and Vector3.new(0, 0, -1) or rear and Vector3.new(0, 0, 1) or Vector3.new(l.X < 0 and -1 or 1, 0, 0)
					-- (a hair outwards, so a glow the same shape as the body's lamp piece is never drawn inside it)
					g.CFrame = g.CFrame + base:VectorToWorldSpace(outLocal * 0.025)
					-- (ray tests hit collision shapes, not the drawn mesh, so they are off by default; photos check lamps instead)
					local vis = OL.useVis and OL.visible(body, g, base:VectorToWorldSpace(outLocal), solid) or 1
					g:SetAttribute("Seen", math.floor(vis * 100 + 0.5) / 100)
					local hname
					if kind == "head" or kind == "drl" or kind == "high" then hname = "Headlight_" .. side
					elseif kind == "tail" or kind == "brake" then hname = "TailLight_" .. side
					elseif kind == "rev" then hname = "ReverseLight_" .. side
					else hname = "Indicator_" .. (front and "Front" or rear and "Rear" or "Side") .. side end
					-- (only small lamps away from the middle get a flat glow; a big or centred piece keeps its copy)
					local _, ext3 = nil, g.Size
					local small = math.max(g.Size.X, g.Size.Y, g.Size.Z) <= 1.3 and math.abs(l.X) > 0.8
					-- (a plain block inside the lamp housing is the creator's light source, not the lamp's shape)
					if OL.useVis and p:IsA("Part") and p.Shape == Enum.PartType.Block and vis < 0.5 and not p:FindFirstChildWhichIsA("SpecialMesh") then
						table.insert(rep.skipped, p.Name .. "(block)"); g:Destroy(); g = nil
					elseif vis < (OL.minVis or 0.08) and small then
						-- buried behind the body's lens / bezel: a flat glow on the outer surface right in front of it,
						-- the lamp's own outline (seen from outside)
						local flat = OL.flatten(car, g, base, outLocal, solid)
						if flat then
							g:Destroy(); g = flat
							table.insert(rep.found, string.format("%s->%s/%s(flat, hidden %.2f)", p.Name, "?", ROLE[kind], vis))
						else
							table.insert(rep.skipped, string.format("%s(hidden %.2f)", p.Name, vis))
							g:Destroy(); g = nil
						end
					end
					if g then
						made[hname] = made[hname] or {}
						table.insert(made[hname], g)
						table.insert(rep.found, string.format("%s->%s/%s(%s %.2f)", p.Name, hname, ROLE[kind], hue, vis))
					end
				else
					table.insert(rep.skipped, p.Name .. "(" .. hue .. ")")
				end
			end
		end
	end
	-- red rear indicators and no proper tail lamp: the indicators double as the tail lamps (American style)
	for _, side in { "Left", "Right" } do
		local tailBig = false
		for _, g in made["TailLight_" .. side] or {} do if math.max(g.Size.X, g.Size.Y, g.Size.Z) > 0.4 then tailBig = true end end
		if not tailBig then
			for _, g in made["Indicator_Rear" .. side] or {} do
				if g.Color == COL.tail then
					local c = g:Clone(); c.Size = g.Size * 0.985
					for _, m in c:GetChildren() do if m:IsA("SpecialMesh") then m.Scale = m.Scale * 0.985 end end
					c:SetAttribute("Role", "Tail"); c:SetAttribute("DimTrans", 0.45)
					made["TailLight_" .. side] = made["TailLight_" .. side] or {}
					table.insert(made["TailLight_" .. side], c)
				end
			end
		end
	end
	for hname, list in made do
		local h = newHolder(lights, ch, hname)
		local onlyBrake = true
		for _, g in list do if g:GetAttribute("Role") ~= "Brake" then onlyBrake = false end end
		if not onlyBrake then for _, c in h:GetChildren() do if c:IsA("BasePart") and c:GetAttribute("Role") and not c:GetAttribute("OwnLamp") then c:Destroy() end end end
		for _, g in list do
			g.Parent = h
			local w = Instance.new("WeldConstraint"); w.Part0 = ch; w.Part1 = g; w.Parent = g
		end
		rep.holders[hname] = #list
	end
	-- one lamp piece often spans both sides (a light bar): when a car has its own head / tail / reverse lamps, the
	-- estimated lenses go on BOTH sides, so nothing glows twice
	for _, pre in { "Headlight_", "TailLight_", "ReverseLight_" } do
		local function real(list) if not list then return false end for _, g in list do if g:GetAttribute("Role") ~= "Brake" then return true end end return false end
		if real(made[pre .. "Left"]) or real(made[pre .. "Right"]) then
			for _, side in { "Left", "Right" } do
				local h = lights:FindFirstChild(pre .. side)
				if h then for _, c in h:GetChildren() do if c:IsA("BasePart") and c:GetAttribute("Role") and not c:GetAttribute("OwnLamp") then c:Destroy() end end end
			end
		end
	end
	-- tail / brake lamps the creator coloured white (the red came from a texture or a light): their body
	-- piece gets a red lens colour, so they look like tail lamps by day too
	for hname, list in made do
		if hname:match("^TailLight_") then
			for _, g in list do
				if not g:GetAttribute("Flat") then
					for _, p in body:GetDescendants() do
						if p:IsA("BasePart") and not p.Name:find("Plate") and (p.Position - g.Position).Magnitude < 0.25 and math.abs(p.Size.Magnitude * 1.03 - g.Size.Magnitude) < 0.3 then
							if hueKind(p.Color) ~= "red" and p.Transparency < 0.9 then
								p.Color = Color3.fromRGB(150, 16, 18); p:SetAttribute("LensRed", true)
							end
						end
					end
				end
			end
		end
	end
	car:SetAttribute("OwnLamps", true)
	return rep
end

-- make a lamp out of a part of the built body (lamps the creator didn't name): a glowing copy in the right holder,
-- and the body piece gets a lens colour. kind: "head" | "tail" | "ind" | "rev" | "drl"
function OL.fromBody(car, p, kind, lensColour)
	local ch, lights = car.Chassis, car.Lights
	local base = ch.CFrame
	local l = base:PointToObjectSpace(p.Position)
	local g = p:Clone()
	for _, c in g:GetChildren() do if not (c:IsA("SpecialMesh") or c:IsA("BlockMesh") or c:IsA("CylinderMesh")) then c:Destroy() end end
	pcall(function() g.TextureID = "" end)
	g.Size = p.Size * 1.03
	for _, m in g:GetChildren() do if m:IsA("SpecialMesh") then m.Scale = m.Scale * 1.03 end end
	g.CFrame = p.CFrame; g.Name = "OwnLamp"
	g.Material = Enum.Material.Neon; g.CastShadow = false; g.Reflectance = 0
	g.CanCollide = false; g.CanTouch = false; g.CanQuery = false; g.Massless = true; g.Anchored = ch.Anchored
	local colour = COL[kind]
	g.Color = colour; g.Transparency = 1
	g:SetAttribute("Role", ROLE[kind]); g:SetAttribute("OwnLamp", true); g:SetAttribute("SrcName", "body:" .. p.Name)
	g:SetAttribute("OffColor", colour); g:SetAttribute("DimColor", colour); g:SetAttribute("OnColor", colour)
	g:SetAttribute("OffMat", "Neon"); g:SetAttribute("OffTrans", 1)
	g:SetAttribute("DimTrans", DIM[kind] or 1); g:SetAttribute("OnTrans", (kind == "head" or kind == "drl") and 0.08 or 0.12)
	local side = l.X < 0 and "Left" or "Right"
	local front = l.Z < 0
	local hname = (kind == "head" or kind == "drl") and ("Headlight_" .. side) or kind == "tail" and ("TailLight_" .. side)
		or kind == "rev" and ("ReverseLight_" .. side) or ("Indicator_" .. (front and "Front" or "Rear") .. side)
	local h = newHolder(lights, ch, hname)
	if not h:GetAttribute("FromBody") then
		for _, c in h:GetChildren() do if c:IsA("BasePart") and c:GetAttribute("Role") and not c:GetAttribute("OwnLamp") then c:Destroy() end end
		h:SetAttribute("FromBody", true)
	end
	g.Parent = h
	local w = Instance.new("WeldConstraint"); w.Part0 = ch; w.Part1 = g; w.Parent = g
	-- a piece across the middle lights both sides: the other side's estimated lenses go too
	if math.abs(l.X) < 0.6 then
		local other = lights:FindFirstChild((hname:gsub(side .. "$", side == "Left" and "Right" or "Left")))
		if other and not other:GetAttribute("FromBody") then
			for _, c in other:GetChildren() do if c:IsA("BasePart") and c:GetAttribute("Role") and not c:GetAttribute("OwnLamp") then c:Destroy() end end
			other:SetAttribute("FromBody", true)
		end
	end
	if lensColour then p.Color = lensColour end
	return g
end
-- light everything up for pictures. opts.only = { Role = true, ... }; opts.tailDim = true shows tail lamps dimmed
function OL.preview(car, on, opts)
	opts = opts or {}
	local lights = car:FindFirstChild("Lights")
	if not lights then return end
	for _, h in lights:GetChildren() do
		for _, g in h:GetChildren() do
			local role = g:IsA("BasePart") and g:GetAttribute("Role")
			if role then
				local lvl = on and 2 or 0
				if on and opts.only and not opts.only[role] then lvl = 0 end
				if on and role == "Tail" and opts.tailDim then lvl = 1 end
				if lvl == 0 then
					g.Material = Enum.Material[g:GetAttribute("OffMat") or "SmoothPlastic"]
					g.Color = g:GetAttribute("OffColor") or g.Color
					if g:GetAttribute("OffTrans") ~= nil then g.Transparency = g:GetAttribute("OffTrans") end
				else
					g.Material = Enum.Material.Neon
					g.Color = (lvl == 1 and g:GetAttribute("DimColor")) or g:GetAttribute("OnColor") or g.Color
					if g:GetAttribute("OffTrans") ~= nil then g.Transparency = lvl == 1 and (g:GetAttribute("DimTrans") or 0.5) or (g:GetAttribute("OnTrans") or 0.1) end
				end
			end
		end
	end
end
return OL
