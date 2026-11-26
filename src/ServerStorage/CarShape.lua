-- CarShape (25 Nov 2026, creator: "an underglow that suits each and every specific car").
-- Server only. Scans a car model's real body shape ONCE per car id (rays up at the underside and down at the top,
-- in a hidden WorldModel) and builds looks that fit it:
--   S.glow(car, colour, mode)   underglow that follows the car's own outline (side skirts with gaps for the wheels,
--                               front + rear strips, wheel-arch lights, a soft pool of light on the road). The style
--                               depends on the car: sport (C3/C4 low cars), big (SUVs, pickups, vans, trucks), classic.
--   S.wing(car, kind, colour)   a spoiler on the car's own boot / roof edge: 1 lip, 2 ducktail, 3 wing, 4 GT wing.
--   S.profile(id)               the scan (cached).
-- Car frame: origin on the ground under the middle of the 4 wheels, X to the right, Y up, f = forward distance.
local S = {}
local CS = game:GetService("CollectionService")
local cache = {}

-- ("Light" parts count as body unless they glow: one truck's whole body is made of parts called BodyLights)
local SKIP = { "Wheel", "Tyre", "Tire", "Rim", "Hub", "Strut", "Caliper", "Glass", "Lamp", "Plate" }
local function skipName(n, p)
	for _, s in SKIP do if n:find(s) then return true end end
	if n:find("Light") and p and (p.Material == Enum.Material.Neon or p.Material == Enum.Material.Glass or p.Transparency > 0.3) then return true end
	return false
end

-- the car frame from its wheels (works on any copy of the car, wherever it is)
function S.frame(car)
	local f, r, nf, nr, all = Vector3.zero, Vector3.zero, 0, 0, {}
	local ground = math.huge
	for _, w in car:GetChildren() do
		if w:IsA("BasePart") and w:GetAttribute("Front") ~= nil then
			table.insert(all, w)
			if w:GetAttribute("Front") == true then f += w.Position; nf += 1 else r += w.Position; nr += 1 end
			ground = math.min(ground, w.Position.Y - math.max(w.Size.Y, w.Size.Z) / 2)
		end
	end
	if nf == 0 or nr == 0 then return nil end
	local fc, rc = f / nf, r / nr
	local fwd = (fc - rc) * Vector3.new(1, 0, 1)
	if fwd.Magnitude < 0.5 then return nil end
	fwd = fwd.Unit
	local mid = (fc + rc) / 2
	local right = fwd:Cross(Vector3.yAxis).Unit
	return CFrame.fromMatrix(Vector3.new(mid.X, ground, mid.Z), right, Vector3.yAxis), all
end

-- local point helpers: (x right, y up, f forward) <-> world
local function L(frame, x, y, f) return frame * Vector3.new(x, y, -f) end
local function toLocal(frame, p) local q = frame:PointToObjectSpace(p) return q.X, q.Y, -q.Z end

local function scan(model)
	local frame, wheels = S.frame(model)
	if not frame then return nil end
	local body = model:FindFirstChild("Body")
	if not body then return nil end
	local inc = {}
	local minX, maxX, minF, maxF, topY = math.huge, -math.huge, math.huge, -math.huge, 0
	-- (the interior counts too for the rays: some cars have no floor in their body, only in the interior)
	local interior = model:FindFirstChild("Interior")
	if interior then
		for _, p in interior:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 0.6 and not skipName(p.Name, p) then
				table.insert(inc, p)
				p.CanQuery = true
			end
		end
	end
	local nInterior = #inc
	for _, p in body:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.6 and not skipName(p.Name, p) then
			table.insert(inc, p)
			p.CanQuery = true
			local cf, s = p.CFrame, p.Size / 2
			for _, c in { Vector3.new(1, 1, 1), Vector3.new(-1, 1, 1), Vector3.new(1, -1, 1), Vector3.new(1, 1, -1), Vector3.new(-1, -1, 1), Vector3.new(-1, 1, -1), Vector3.new(1, -1, -1), Vector3.new(-1, -1, -1) } do
				local x, y, f = toLocal(frame, cf * (s * c))
				minX, maxX, minF, maxF, topY = math.min(minX, x), math.max(maxX, x), math.min(minF, f), math.max(maxF, f), math.max(topY, y)
			end
		end
	end
	if #inc == nInterior then return nil end
	local world = model.Parent
	-- rays from below see body + interior; rays from above see the body only
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = inc
	-- (v2) from above, glass counts too: a spoiler must never sit under or inside a rear window
	local bodyOnly = {}
	for _, p in body:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.95 and not p.Name:find("Wheel") and not p.Name:find("Tyre") and not p.Name:find("Rim")
			and not p.Name:find("Hub") and not p.Name:find("Strut") and not p.Name:find("Caliper") and not p.Name:find("Plate") then
			p.CanQuery = true
			table.insert(bodyOnly, p)
		end
	end
	local rpTop = RaycastParams.new()
	rpTop.FilterType = Enum.RaycastFilterType.Include
	rpTop.FilterDescendantsInstances = bodyOnly
	local up, down = frame.UpVector, -frame.UpVector
	local rows = {}
	local maxW = 0
	-- (rays up reach 5.5 studs so tall trucks with a high floor are found too)
	local upLen = math.clamp(topY - 0.6, 3.4, 5.5)
	for f = math.floor(minF * 2) / 2, maxF, 0.5 do
		-- us = underside samples, ts = top samples, both { x, h } from left to right
		local row = { f = f, us = {}, ts = {} }
		for x = math.floor(minX * 3.3) / 3.3, maxX, 0.3 do
			local hit = world:Raycast(L(frame, x, 0.05, f), up * upLen, rp)
			if hit then
				local _, h = toLocal(frame, hit.Position)
				table.insert(row.us, { x = x, h = h })
			end
			local t = world:Raycast(L(frame, x, topY + 2, f), down * (topY + 1.6), rpTop)
			if t then
				local _, h = toLocal(frame, t.Position)
				table.insert(row.ts, { x = x, h = h })
			end
		end
		local us = row.us
		if #us >= 3 then
			row.left, row.right = us[1].x, us[#us].x
			row.underL = math.min(us[1].h, us[2].h)
			row.underR = math.min(us[#us].h, us[#us - 1].h)
			local all = {}
			for _, s in us do table.insert(all, s.h) end
			table.sort(all)
			row.underMid = all[math.ceil(#all / 2)]
			maxW = math.max(maxW, row.right - row.left)
		end
		local ts = row.ts
		if #ts >= 3 then
			-- deck height: the middle half of the car's width
			local mids = {}
			local w0, w1 = ts[1].x, ts[#ts].x
			for _, t in ts do
				if math.abs(t.x - (w0 + w1) / 2) < (w1 - w0) * 0.25 then table.insert(mids, t.h) end
			end
			table.sort(mids)
			row.top = mids[math.ceil(#mids / 2)]
			row.topL, row.topR = w0, w1

			-- the height that 40% of the row's width reaches (ignores aerials, roof boxes and rails)
			local all = {}
			for _, t in ts do table.insert(all, t.h) end
			table.sort(all)
			row.wide = all[math.ceil(#all * 0.6)]
		end
		table.insert(rows, row)
	end
	-- roof height: the highest middle-of-the-car top, leaving out roof boxes (a middle much higher than most of the
	-- row) - but never less than 85% of the top (glass roofs)
	local roofY = 0
	for _, r in rows do
		if r.top and r.wide and r.top < r.wide + 0.6 then roofY = math.max(roofY, r.top) end
	end
	roofY = math.max(roofY, topY * 0.85)
	local ws = {}
	for _, w in wheels do
		local x, y, f = toLocal(frame, w.Position)
		table.insert(ws, { x = x, f = f, r = math.max(w.Size.Y, w.Size.Z) / 2, w = w.Size.X })
	end
	return { rows = rows, wheels = ws, maxW = maxW, topY = topY, roofY = roofY, minF = minF, maxF = maxF }
end

function S.profile(id)
	if cache[id] ~= nil then return cache[id] or nil end
	local src = game.ServerStorage:FindFirstChild("PlayerCars") and game.ServerStorage.PlayerCars:FindFirstChild(id)
	if not src then cache[id] = false return nil end
	local wm = Instance.new("WorldModel")
	wm.Name = "_CarShapeScan"
	wm.Parent = game.ServerStorage
	local c = src:Clone()
	-- the scan copy must not look like a real car to other scripts (CarServer sets up anything tagged)
	for _, tag in c:GetTags() do c:RemoveTag(tag) end
	for _, p in c:GetDescendants() do
		for _, tag in p:GetTags() do p:RemoveTag(tag) end
		if p:IsA("BasePart") then p.Anchored = true elseif p:IsA("Script") or p:IsA("LocalScript") then p:Destroy() end
	end
	c.Parent = wm
	local ok, prof = pcall(scan, c)
	wm:Destroy()
	if not ok then warn("CarShape: scan failed for " .. id .. ": " .. tostring(prof)) prof = nil end
	-- (a scan that found almost nothing: treat as no profile, the caller falls back to a plain glow)
	if prof then
		local n = 0
		for _, r in prof.rows do if r.left then n += 1 end end
		if n < 6 then prof = nil end
	end
	cache[id] = prof or false
	return prof
end

-- what kind of car (for the glow style)
function S.style(id, prof)
	local cls = "C2"
	local ok, Cat = pcall(require, game.ReplicatedStorage.CarSystem.CarCatalogue)
	if ok and Cat.ById[id] then cls = Cat.ById[id].class end
	if prof.topY > 6.4 or prof.maxW > 8.6 then return "big" end
	if (cls == "C4" or cls == "C3") and prof.topY < 5.4 then return "sport" end
	if cls == "C2" and prof.topY < 4.9 then return "sport" end
	return "classic"
end

local function newPart(parent, name, size, cf, colour, neon)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = colour
	p.Material = neon and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.Anchored, p.CastShadow = false, false, false, true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function weldAll(model, to)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = p, to
			w.Parent = p
		end
	end
end

-- the height of the nearest sample to x in a row's list (us = underside, ts = top), or nil
local function near(list, x, tol)
	if not list then return nil end
	local best, bd = nil, tol or 0.35
	for _, s in list do
		local d = math.abs(s.x - x)
		if d <= bd then best, bd = s, d end
	end
	return best and best.h or nil
end
local function rowAt(prof, f)
	local rows = prof.rows
	local i = math.floor((f - rows[1].f) / 0.5 + 0.5) + 1
	return rows[math.clamp(i, 1, #rows)]
end
S.near, S.rowAt = near, rowAt

local STYLE = {
	sport = { thick = 0.16, tall = 0.1, inset = 0.3, ends = true, diffuser = true, arches = true, pool = 7 },
	big = { thick = 0.26, tall = 0.16, inset = 0.4, ends = true, diffuser = false, arches = true, pool = 10 },
	classic = { thick = 0.14, tall = 0.09, inset = 0.35, ends = false, diffuser = false, arches = false, pool = 7 },
}

-- underglow made for this car. mode: "Steady" | "Pulse" | "Cycle" (animated by StarterPlayerScripts.UnderglowClient)
function S.glow(car, colour, mode)
	local old = car:FindFirstChild("Underglow")
	if old then old:Destroy() end
	if not colour then return end
	local id = car:GetAttribute("PlayerCarId") or car.Name
	local prof = S.profile(id)
	local frame = S.frame(car)
	local ch = car.PrimaryPart
	if not prof or not frame or not ch then return false end
	local style = S.style(id, prof)
	local st = STYLE[style]
	local m = Instance.new("Model")
	m.Name = "Underglow"
	m:SetAttribute("Style", style)
	m:SetAttribute("Mode", mode or "Steady")
	m:SetAttribute("Colour", colour)
	-- (v2) a strip is only kept where the car's underside is right above it (within 0.9 studs) along its whole
	-- length and 0.2 studs either side of it. Bits that would hang in the air or poke out are cut off.
	local function supported(p, loose)
		local x, y, f = toLocal(frame, p)
		local u = near(rowAt(prof, f).us, x, 0.2)
		if loose then return u ~= nil and u >= y - 0.5 and u - y <= 1.3 end
		return u ~= nil and u >= y - 0.1 and u - y <= 0.9
	end
	local function piece(a, b, thick, tall)
		local len = (b - a).Magnitude
		if len < 0.45 then return end
		newPart(m, "GlowStrip", Vector3.new(thick, tall, len + thick), CFrame.lookAt((a + b) / 2, b), colour, true)
	end
	local function strip(a, b, thick, tall)
		thick, tall = thick or st.thick, tall or st.tall
		local len = (b - a).Magnitude
		if len < 0.25 then return end
		local dir = (b - a).Unit
		local side = dir:Cross(frame.UpVector)
		side = side.Magnitude > 0.1 and side.Unit * 0.2 or Vector3.zero
		local n = math.max(1, math.ceil(len / 0.25))
		local runStart, last
		for i = 0, n do
			local p = a + dir * (len * i / n)
			local ok = supported(p) and supported(p + side, true) and supported(p - side, true)
			if ok then
				runStart = runStart or p
				last = p
			elseif runStart then
				piece(runStart, last, thick, tall)
				runStart = nil
			end
		end
		if runStart then piece(runStart, last, thick, tall) end
	end
	local function inWheel(side, f)
		for _, w in prof.wheels do
			if (w.x > 0) == (side > 0) and math.abs(f - w.f) < w.r + 0.45 then return true end
		end
		return false
	end
	local rows = {}
	for _, r in prof.rows do if r.left then table.insert(rows, r) end end
	local maxUnder = math.max(3, math.min(4.6, prof.topY * 0.55))
	-- side skirts: follow the outline 1 stud at a time, just under the sill, with gaps at the wheels
	for _, side in { -1, 1 } do
		local run = {}
		local function flush()
			if #run >= 2 then
				local pts = {}
				for i = 1, #run, 2 do table.insert(pts, run[i]) end
				if pts[#pts] ~= run[#run] then table.insert(pts, run[#run]) end
				for i = 1, #pts - 1 do strip(pts[i], pts[i + 1]) end
			end
			run = {}
		end
		for _, r in prof.rows do
			local added = false
			if r.left and not inWheel(side, r.f) then
				local edge = side < 0 and r.left or r.right
				local x = edge - side * st.inset
				local u = near(r.us, x, 0.35)
				if u and u < maxUnder then
					-- a sudden jump in height (sill to bumper): start a new piece so no strip slants through the air
					local prev = run[#run]
					if prev and math.abs(prev.Y - (frame * Vector3.new(0, u, 0)).Y) > 0.6 then flush() end
					table.insert(run, L(frame, x, math.max(0.3, u - st.tall / 2 - 0.03), r.f))
					added = true
				end
			end
			if not added then flush() end
		end
		flush()
	end
	-- the widest rows near each end (for the front / rear strips and the diffuser)
	local front, rear
	for _, r in rows do
		if r.right - r.left > prof.maxW * 0.6 then
			if not front or r.f > front.f then front = r end
			if not rear or r.f < rear.f then rear = r end
		end
	end
	local wheelF, wheelR = -math.huge, math.huge
	for _, w in prof.wheels do wheelF = math.max(wheelF, w.f + w.r) wheelR = math.min(wheelR, w.f - w.r) end
	-- a strip across the car at f: only where the underside is about level (the lowest part in the middle and
	-- anything up to 0.4 higher next to it), so it never hangs below a raised edge
	local function across(f)
		local r = rowAt(prof, f)
		local us = r.us
		if not r.left or #us < 4 then return end
		local mid, half = (r.left + r.right) / 2, (r.right - r.left) / 2
		local ci, lowest = nil, math.huge
		for i, s in us do
			if math.abs(s.x - mid) < half * 0.5 and s.h < lowest then ci, lowest = i, s.h end
		end
		if not ci or lowest > maxUnder then return end
		local a, b = ci, ci
		while a > 1 and us[a - 1].h <= lowest + 0.4 and us[a].x - us[a - 1].x < 0.45 do a -= 1 end
		while b < #us and us[b + 1].h <= lowest + 0.4 and us[b + 1].x - us[b].x < 0.45 do b += 1 end
		local x0, x1 = us[a].x + st.inset, us[b].x - st.inset
		if x1 - x0 < 1.5 then return end
		local y = math.max(0.3, lowest - st.tall / 2 - 0.03)
		strip(L(frame, x0, y, f), L(frame, x1, y, f))
	end
	if st.ends then
		for _, r in { front, rear } do
			if r then
				local fIn = r == front and math.min(r.f - 0.5, math.max(wheelF + 0.3, r.f - 1.2)) or math.max(r.f + 0.5, math.min(wheelR - 0.3, r.f + 1.2))
				if (r == front and fIn > wheelF + 0.1) or (r == rear and fIn < wheelR - 0.1) then across(fIn) end
			end
		end
	end
	if st.diffuser and rear then
		-- 3 short strips under the back, only where there is a level underside right above them
		local w = (rear.right - rear.left) * 0.18
		local f1, f2 = rear.f + 0.6, math.min(rear.f + 2.2, wheelR - 0.3)
		if f2 - f1 > 0.8 then
			for _, x in { -w, 0, w } do
				local u1, u2 = near(rowAt(prof, f1).us, x), near(rowAt(prof, f2).us, x)
				if u1 and u2 and math.abs(u1 - u2) < 0.45 and math.max(u1, u2) < maxUnder then
					local y = math.max(0.3, math.min(u1, u2) - 0.07)
					strip(L(frame, x, y, f1), L(frame, x, y, f2), 0.12, 0.08)
				end
			end
		end
	end
	-- light: a pool on the road from 1 or 2 point lights under the car. They cast shadows, so the car's own body
	-- blocks the light going up: the road and the sills glow, the paint and the cabin don't. (v2: tested - lights
	-- without shadows, surface lights and the old wheel-arch lights all tinted the whole car instead.)
	local span = (front and rear) and (front.f - rear.f) or 10
	local pools = span > 13 and { (front.f + rear.f) / 2 + span * 0.22, (front.f + rear.f) / 2 - span * 0.22 } or { front and rear and (front.f + rear.f) / 2 or 0 }
	for _, f in pools do
		local h = 0.6
		for _, r in rows do if math.abs(r.f - f) < 0.3 then h = math.clamp(r.underMid - 0.15, 0.35, 1.2) end end
		local p = newPart(m, "GlowLight", Vector3.new(0.2, 0.2, 0.2), CFrame.new(L(frame, 0, h, f)) * frame.Rotation, colour, false)
		p.Transparency = 1
		local pl = Instance.new("PointLight")
		pl.Color = colour pl.Range = st.pool + 1 pl.Brightness = 3 pl.Shadows = true
		pl.Parent = p
	end
	weldAll(m, ch)
	m.Parent = car
	CS:AddTag(m, "Underglow")
	return true
end

-- (25 Nov v2) where a spoiler goes: the back edge of the car's top. Candidates in this order, and the first one
-- that is wide enough (45% of the car) wins:
-- 1) level surfaces (level with 0.5 stud ahead) at 60%+ of the car's height in the rear 45%, rearmost first: boot lid / roof
-- 2) the highest surface in the rear 30% at 45%+ of the height (sloped or glass decks, tailgates)
-- 3) level surfaces up to 62% of the way forward (pickups: the bed is low, so the cab roof)
-- Returns { edge = row, how, deckLen = how far the level deck goes forward, xa, xb = the level width }. Cached.
local mountCache = {}
function S.mount(id, prof)
	if mountCache[id] ~= nil then return mountCache[id] or nil end
	local rows = prof.rows
	local len = prof.maxF - prof.minF
	local minTop = math.max(2, prof.topY * 0.6)
	local function level(r)
		if not r.top or r.top <= minTop then return false end
		local b = rowAt(prof, r.f + 0.5)
		return b.top ~= nil and b.top > minTop and math.abs(r.top - b.top) < 0.25
	end
	local cands = {}
	for _, r in rows do
		if r.f > prof.minF + len * 0.45 then break end
		if level(r) then table.insert(cands, { r, "deck" }) end
	end
	local hi
	for _, r in rows do
		if r.f > prof.minF + len * 0.3 then break end
		if r.top and r.top > prof.topY * 0.45 and (not hi or r.top > hi.top + 0.05) then hi = r end
	end
	if hi then table.insert(cands, { hi, "highest" }) end
	for _, r in rows do
		if r.f > prof.minF + len * 0.62 then break end
		if r.f > prof.minF + len * 0.45 and level(r) then table.insert(cands, { r, "cab" }) end
	end
	-- the level part across the car: from the middle out while the surface stays within 0.4 of the middle height
	-- (stops at roof rails and rounded corners)
	-- (a gap of up to 2 samples, like an exhaust notch, is bridged)
	local function region(r, ref)
		local ts = r.ts
		ref = ref or r.top
		if not ref or #ts < 3 then return nil end
		local function ok(i) return math.abs(ts[i].h - ref) < 0.4 end
		local mid = (r.topL + r.topR) / 2
		local ci, cd = nil, math.huge
		for i, s in ts do
			local d = math.abs(s.x - mid)
			if ok(i) and d < cd and d < 1 then ci, cd = i, d end
		end
		if not ci then return nil end
		local function grow(i, step)
			local last = i
			local j = i + step
			while j >= 1 and j <= #ts and math.abs(ts[j].x - ts[last].x) < 1.0 do
				if ok(j) then last = j end
				j += step
			end
			return last
		end
		return ts[grow(ci, -1)].x, ts[grow(ci, 1)].x
	end
	local result = false
	for _, c in cands do
		local edge, how = c[1], c[2]
		local deckLen = 0
		for d = 0.5, 1.51, 0.5 do
			local r = rowAt(prof, edge.f + d)
			if r.top and math.abs(r.top - edge.top) < 0.4 then deckLen = d else break end
		end
		local xa, xb = region(edge)
		if xa and deckLen >= 0.5 then
			-- the row ahead too (rounded corners), unless something stands on it (a roof box): then use the edge only
			local a2, b2 = region(rowAt(prof, edge.f + 0.5), edge.top)
			if a2 and b2 - a2 >= (xb - xa) * 0.7 then
				xa, xb = math.max(xa, a2), math.min(xb, b2)
			else
				deckLen = 0
			end
		end
		if xa and xb - xa >= math.max(2.4, prof.maxW * 0.4) then
			result = { edge = edge, how = how, deckLen = deckLen, xa = xa, xb = xb }
			break
		end
	end
	mountCache[id] = result
	return result or nil
end

-- spoilers on the car's boot / roof edge. kind 1 lip, 2 ducktail, 3 wing, 4 GT wing. colour = the car's paint
S.WINGS = { "Lip", "Ducktail", "Wing", "GT wing" }
function S.wing(car, kind, colour)
	local old = car:FindFirstChild("Spoiler")
	if old then old:Destroy() end
	if not kind or kind < 1 then return end
	local id = car:GetAttribute("PlayerCarId") or car.Name
	local prof = S.profile(id)
	local frame = S.frame(car)
	local ch = car.PrimaryPart
	if not prof or not frame or not ch then return false end
	-- (25 Nov v2) where it goes: the back edge of the car's top, looked for in the back part of the car only.
	-- 1) the rearmost level surface (level with 1 stud ahead) at 60%+ of the car's height in the rear 45%: boot lid / roof
	-- 2) else (sloped or glass decks) the highest surface in the rear 30% at 45%+ of the height
	-- 3) else (pickups: the bed is low) the rearmost level surface up to 62% of the way forward: the cab roof
	local mt = S.mount(id, prof)
	if not mt then return false end
	local edge, how, deckLen, xa, xb = mt.edge, mt.how, mt.deckLen, mt.xa, mt.xb
	local width = xb - xa
	local cx = (xa + xb) / 2
	local function maxSurf(x0, x1, f0, f1)
		local best = -math.huge
		for f = f0, f1, 0.25 do
			for _, s in rowAt(prof, f).ts do if s.x >= x0 and s.x <= x1 then best = math.max(best, s.h) end end
		end
		return best
	end
	local paint = colour or Color3.fromRGB(30, 30, 34)
	local dark = Color3.fromRGB(28, 28, 32)
	local m = Instance.new("Model")
	m.Name = "Spoiler"
	m:SetAttribute("Where", how)
	local function painted(p) p:SetAttribute("Paint", true) return p end
	-- n pieces across the car at distance f that follow the surface (so nothing floats over a curved boot).
	-- make(cf, length): cf has X across the car, Y up from the surface, Z towards the back
	local function follow(f, x0, x1, n, lift, make)
		local r = rowAt(prof, f)
		local pts = {}
		for i = 0, n do
			local x = x0 + (x1 - x0) * i / n
			local h = near(r.ts, x, 0.35) or r.top or edge.top
			-- (something much higher or lower here - a roof box, a vent - is ignored: stay on the deck)
			if math.abs(h - edge.top) > 0.4 then h = edge.top end
			pts[i + 1] = L(frame, x, h + lift, f)
		end
		for i = 1, n do
			local p, q = pts[i], pts[i + 1]
			local dir = (q - p).Unit
			local upv = (frame.UpVector - dir * frame.UpVector:Dot(dir)).Unit
			make(CFrame.fromMatrix((p + q) / 2, dir, upv), (q - p).Magnitude + 0.03)
		end
	end
	-- a short raised surface with a drop right in front of it is the car's own wing or ducktail: a ducktail on top of
	-- that looks wrong, so it gets the lip instead
	if kind == 2 then
		local ahead = rowAt(prof, edge.f + deckLen + 0.5)
		if ahead.top and ahead.top < edge.top - 0.6 then kind = 1 end
	end
	if kind == 1 then
		-- lip: a thin strip along the back edge, tipped up at the back
		follow(edge.f + math.min(0.3, deckLen), xa + width * 0.06, xb - width * 0.06, 5, 0.07, function(cf, l)
			painted(newPart(m, "SpoilerLip", Vector3.new(l, 0.16, 0.7), cf * CFrame.new(0, 0, 0.05) * CFrame.Angles(math.rad(-12), 0, 0), paint, false))
		end)
	elseif kind == 2 then
		-- ducktail: a ramp rising to the back edge
		-- as long as the level deck allows (a short deck gets a short, low ramp)
		local dl = math.clamp(deckLen + 0.25, 0.6, 1.25)
		local dh = dl < 1 and 0.32 or 0.42
		-- tipped to follow the slope of the deck front-to-back, so neither end floats or sinks in
		local fc = edge.f + dl / 2 + 0.02
		-- (the middle-of-the-row height, so a vent or badge in the middle doesn't tip it over)
		local hBack = rowAt(prof, fc - dl / 2 + 0.1).top or edge.top
		local hFront = rowAt(prof, fc + dl / 2 - 0.1).top or edge.top
		if math.abs(hBack - hFront) > 0.6 then hBack, hFront = edge.top, edge.top end
		local tilt = math.clamp(math.atan2(hBack - hFront, dl), -0.25, 0.25)
		follow(fc, xa + width * 0.04, xb - width * 0.04, 4, dh / 2 - 0.01, function(cf, l)
			local w = Instance.new("WedgePart") -- (a wedge is tallest at +Z = the back)
			w.Name = "SpoilerDuck"
			w.Size = Vector3.new(l, dh, dl)
			w.CFrame = cf * CFrame.Angles(-tilt, 0, 0)
			w.Color = paint
			w.Material = Enum.Material.SmoothPlastic
			w.CanCollide, w.CanQuery, w.CanTouch, w.Massless, w.Anchored, w.CastShadow = false, false, false, true, false, true
			w.Parent = m
			painted(w)
		end)
	else
		local gt = kind == 4
		-- (sports cars always get the proper wing, even when their rear deck is nearly as high as the roof)
		local roof = S.style(id, prof) ~= "sport" and edge.top > (prof.roofY or prof.topY) * 0.86
		local h = gt and 1.45 or 0.9
		-- on a roof (hatchbacks, estates, SUVs, vans, pickup cabs) a tall wing looks silly: a low roof spoiler instead
		if roof then h = gt and 0.42 or 0.3 end
		local bw = math.min(width * (gt and 0.94 or 0.86), prof.maxW - 0.8)
		local depth = (gt and not roof) and 1.5 or 1.1
		local fs = edge.f + math.min(gt and 0.8 or 0.6, deckLen) -- the legs stand on the deck, ahead of the edge
		local fb = fs - (gt and 0.45 or 0.2) -- the blade hangs back over the edge
		if roof then
			-- a roof spoiler sits right on the back edge of the roof and hangs over the rear window
			fs = edge.f + math.min(0.3, deckLen)
			fb = edge.f - 0.15
		end
		local sx = bw * 0.32
		local bases = {}
		for i, s in { -1, 1 } do bases[i] = near(rowAt(prof, fs).ts, cx + s * sx, 0.35) or edge.top end
		local top = math.max(bases[1], bases[2]) + h
		-- never into the body: at least 0.3 above everything under the blade
		local under = maxSurf(cx - bw / 2, cx + bw / 2, fb - depth / 2, fb + depth / 2)
		if under > -math.huge then top = math.max(top, under + 0.3) end
		for i, s in { -1, 1 } do
			local b0 = bases[i] - 0.06
			local sh = top - b0
			newPart(m, "SpoilerStand", Vector3.new(0.18, sh, gt and 0.7 or 0.5), CFrame.new(L(frame, cx + s * sx, b0 + sh / 2, fs)) * frame.Rotation, dark, false)
		end
		local blade = newPart(m, "SpoilerBlade", Vector3.new(bw, 0.16, depth), CFrame.new(L(frame, cx, top + 0.06, fb)) * frame.Rotation * CFrame.Angles(math.rad(gt and -9 or -6), 0, 0), gt and dark or paint, false)
		if not gt then painted(blade) end
		if gt then
			-- (small end plates on a roof spoiler, big ones on a proper GT wing)
			local eh, ed = roof and 0.42 or 0.9, roof and 1.4 or 1.7
			for _, s in { -1, 1 } do
				painted(newPart(m, "SpoilerEndplate", Vector3.new(0.12, eh, ed), CFrame.new(L(frame, cx + s * (bw / 2 + 0.06), top + (roof and 0.08 or 0.1), fb)) * frame.Rotation, paint, false))
			end
		end
	end
	weldAll(m, ch)
	m.Parent = car
	return true
end

return S
