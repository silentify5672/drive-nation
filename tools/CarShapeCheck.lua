-- CarShapeCheck (25 Nov 2026): checks the car-shaped underglow and spoilers (ServerStorage.CarShape) on every car.
-- Edit mode. Use a fresh copy each time (require caches):
--   local C = require(game.ServerStorage.DevTools.CarShapeCheck:Clone())
--   C.run({ kinds = {1,2,3,4} })    -> report text: every car, every spoiler kind, glow strips. Lines with "!!" = problem
--   C.lineup(ids, { U = 3, X = 4 }) -> cars in a row on a test floor in the sky (workspace._ShapeCheck), lit at night
--   C.view(i, "rear" | "side" | "front" | "top") -> camera position + look-at for screen_capture of car i in the row
--   C.clear()
local C = {}
local FLOOR_Y = 1200
local ORIGIN = Vector3.new(-2600, FLOOR_Y, -2600)
local SPACING = 14
C.SPACING = 14

local function shape()
	local m = game.ServerStorage.CarShape:Clone()
	m.Name = "_CSCheck"
	m.Parent = game.ServerStorage
	local S = require(m)
	m:Destroy()
	return S
end
local function looks()
	local m = game.ReplicatedStorage.CarSystem.CarLooks:Clone()
	m.Name = "_CLCheck"
	m.Parent = game.ReplicatedStorage.CarSystem
	local L = require(m)
	m:Destroy()
	return L
end

local function toLocal(frame, p) local q = frame:PointToObjectSpace(p) return q.X, q.Y, -q.Z end

-- a car copy, wheels on the ground at pos, facing -Z
local function place(id, parent, pos)
	local src = game.ServerStorage.PlayerCars:FindFirstChild(id)
	if not src then return nil end
	local c = src:Clone()
	for _, tag in c:GetTags() do c:RemoveTag(tag) end
	for _, d in c:GetDescendants() do
		for _, tag in d:GetTags() do d:RemoveTag(tag) end
		if d:IsA("BasePart") then d.Anchored = true elseif d:IsA("Script") or d:IsA("LocalScript") then d:Destroy() end
	end
	c:SetAttribute("PlayerCarId", id)
	c.Parent = parent
	local S = C._S
	local frame = S.frame(c)
	if frame then
		-- move so the frame (ground, middle of the wheels) is at pos, facing -Z
		local target = CFrame.new(pos)
		local delta = target * frame:Inverse()
		c:PivotTo(delta * c:GetPivot())
	end
	return c
end

local function bodyParts(car)
	local t = {}
	for _, name in { "Body", "Interior" } do
		local body = car:FindFirstChild(name)
		if body then
			for _, p in body:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 0.95 then p.CanQuery = true table.insert(t, p) end
			end
		end
	end
	return t
end
local function wheelParts(car)
	local t = {}
	for _, p in car:GetDescendants() do
		if p:IsA("BasePart") and (p.Name:find("^Wheel_") or p.Name:find("Tyre") or p.Name:find("Rim")) and not p.Name:find("Strut") and not p.Name:find("Hub") then
			p.CanQuery = true table.insert(t, p)
		end
	end
	return t
end

-- how deep part a goes into any of the list (0 = not touching). Uses the block of the part, sampled.
local function overlaps(world, part, list)
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = list
	local was = part.CanQuery
	local hits = world:GetPartsInPart(part, op)
	return hits
end

function C.run(opts)
	opts = opts or {}
	local kinds = opts.kinds or { 1, 2, 3, 4 }
	C._S = shape()
	local S = C._S
	local ids = opts.ids
	if not ids then
		ids = {}
		for _, c in game.ServerStorage.PlayerCars:GetChildren() do table.insert(ids, c.Name) end
		table.sort(ids)
	end
	local wm = Instance.new("WorldModel")
	wm.Name = "_ShapeCheckWM"
	wm.Parent = game.ServerStorage
	local lines, problems = {}, 0
	local colour = Color3.fromRGB(255, 60, 200)
	for n, id in ids do
		local car = place(id, wm, Vector3.new(0, 0, 0))
		local prof = S.profile(id)
		local msg = {}
		local bad = false
		if not car or not prof then
			table.insert(lines, "!! " .. id .. ": no shape scan (old flat glow, no spoiler)")
			problems += 1
		else
			local frame = S.frame(car)
			local body = bodyParts(car)
			local wheels = wheelParts(car)
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Include
			rp.FilterDescendantsInstances = body
			local len = prof.maxF - prof.minF
			-- glow
			local ok = S.glow(car, colour, "Steady")
			local g = car:FindFirstChild("Underglow")
			if not ok or not g then
				table.insert(msg, "!!glow failed") bad = true
			else
				local strips, wheelHit, floating, low, outside = 0, 0, 0, 0, 0
				for _, p in g:GetChildren() do
					if p.Name == "GlowStrip" then
						strips += 1
						p.CanQuery = true
						if #overlaps(wm, p, wheels) > 0 then wheelHit += 1 end
						-- something above it within 1.2 studs (else it hangs in the air)
						local ends = { p.Position, p.CFrame * Vector3.new(0, 0, p.Size.Z / 2 - 0.1), p.CFrame * Vector3.new(0, 0, -p.Size.Z / 2 + 0.1) }
						for _, e in ends do
							local h = wm:Raycast(e, frame.UpVector * 1.2, rp)
							if not h then floating += 1 break end
						end
						local _, y = toLocal(frame, p.Position)
						if y < 0.28 then low += 1 end
						-- seen from the side: does it stick out past the body? (ray in from the side at its height)
						for _, e in { ends[2], ends[3] } do
							local x = toLocal(frame, e)
							local side = x >= 0 and 1 or -1
							local from = e + frame.RightVector * side * 6
							local up2 = wm:Raycast(e + frame.RightVector * side * 0.25, frame.UpVector * 4, rp)
							if not up2 then outside += 1 break end
						end
						p.CanQuery = false
					end
				end
				table.insert(msg, string.format("glow %s %d strips", g:GetAttribute("Style"), strips))
				if wheelHit > 0 then table.insert(msg, "!!" .. wheelHit .. " strips touch wheels") bad = true end
				if floating > 0 then table.insert(msg, "!!" .. floating .. " strips hang in the air") bad = true end
				if low > 0 then table.insert(msg, "!!" .. low .. " strips too low") bad = true end
				if outside > 0 then table.insert(msg, "!!" .. outside .. " strips stick out") bad = true end
				if strips < 4 then table.insert(msg, "!!few strips") bad = true end
			end
			-- spoilers
			for _, kind in kinds do
				local okW = S.wing(car, kind, Color3.fromRGB(200, 40, 40))
				local sp = car:FindFirstChild("Spoiler")
				local tag = S.WINGS[kind]
				if not okW or not sp then
					table.insert(msg, "!!" .. tag .. " none") bad = true
				else
					local worstGap, worstBury, hitBody, overhang = 0, 0, 0, 0
					local fs = {}
					for _, p in sp:GetChildren() do
						if p:IsA("BasePart") then
							local x, y, f = toLocal(frame, p.Position)
							table.insert(fs, f)
							-- bottom of the part: ground contact for stands / lips / ducktails
							if p.Name == "SpoilerStand" or p.Name == "SpoilerLip" or p.Name == "SpoilerDuck" then
								local pts = { Vector3.new(0, 0, 0) }
								if p.Name ~= "SpoilerStand" then pts = { Vector3.new(-p.Size.X * 0.45, 0, 0), Vector3.new(0, 0, 0), Vector3.new(p.Size.X * 0.45, 0, 0) } end
								for _, o in pts do
									local top = p.CFrame * (o + Vector3.new(0, p.Size.Y / 2, 0))
									local bottom = p.CFrame * (o - Vector3.new(0, p.Size.Y / 2, 0))
									local h = wm:Raycast(top + frame.UpVector * 0.01, -frame.UpVector * 4, rp)
									if h then
										local gap = (bottom - h.Position):Dot(frame.UpVector)
										if gap > worstGap then worstGap = gap end
										if -gap > worstBury then worstBury = -gap end
									else
										worstGap = math.max(worstGap, 4)
									end
								end
							end
							if p.Name == "SpoilerBlade" or p.Name == "SpoilerEndplate" then
								p.CanQuery = true
								if #overlaps(wm, p, body) > 0 then hitBody += 1 end
								p.CanQuery = false
							end
							-- sideways: past the body's widest point?
							for _, sx in { -1, 1 } do
								local e = p.CFrame * Vector3.new(sx * p.Size.X / 2, 0, 0)
								local ex = toLocal(frame, e)
								overhang = math.max(overhang, math.abs(ex) - prof.maxW / 2)
							end
						end
					end
					local fMid = 0
					for _, f in fs do fMid += f end
					fMid /= math.max(1, #fs)
					local where = (fMid - prof.minF) / len
					local how = sp:GetAttribute("Where") or "?"
					local s = string.format("%s@%.0f%%%s", tag, where * 100, how ~= "deck" and ("(" .. how .. ")") or "")
					if worstGap > 0.2 then s ..= string.format(" !!gap%.2f", worstGap) bad = true end
					if worstBury > 0.25 then s ..= string.format(" !!buried%.2f", worstBury) bad = true end
					if hitBody > 0 then s ..= " !!in body" bad = true end
					if overhang > 0.2 then s ..= string.format(" !!wide%.2f", overhang) bad = true end
					if where > 0.4 and how ~= "cab" then s ..= " !!far forward" bad = true end
					table.insert(msg, s)
				end
			end
			if bad then problems += 1 end
			table.insert(lines, (bad and "!! " or "ok ") .. id .. ": " .. table.concat(msg, ", "))
			car:Destroy()
		end
		if n % 4 == 0 then task.wait() end
	end
	wm:Destroy()
	return #ids .. " cars, " .. problems .. " with problems\n" .. table.concat(lines, "\n")
end

function C.clear()
	local f = workspace:FindFirstChild("_ShapeCheck")
	if f then f:Destroy() end
end

-- a row of cars with looks, on a dark floor in the sky. look = { U = glow index, X = spoiler kind, F = effect }
function C.lineup(ids, look)
	C.SPACING = look.spacing or 14
	C.clear()
	C._S = shape()
	local L = looks()
	local f = Instance.new("Folder")
	f.Name = "_ShapeCheck"
	local floor = Instance.new("Part")
	floor.Name = "Floor"
	floor.Anchored = true
	floor.Size = Vector3.new(#ids * C.SPACING + 40, 1, 80)
	floor.Position = ORIGIN + Vector3.new((#ids - 1) * C.SPACING / 2, -0.5, 0)
	floor.Color = Color3.fromRGB(45, 45, 50)
	floor.Material = Enum.Material.Asphalt
	floor.Parent = f
	f.Parent = workspace
	C._row = {}
	for i, id in ids do
		local pos = ORIGIN + Vector3.new((i - 1) * C.SPACING, 0, 0)
		local car = place(id, f, pos)
		if car then
			car.Name = id
			local paint = Color3.fromHSV((i * 0.13) % 1, 0.55, 0.85)
			pcall(function() require(game.ReplicatedStorage.CarSystem.PaintColours).apply(car, paint) end)
			-- use the fresh copies of CarShape (via CarLooks clone, which requires the live CarShape) : call CarShape directly
			local glow = L.GLOWS[look.U or 0]
			local fx = L.GLOW_FX[look.F or 1]
			C._S.glow(car, glow and glow.c or nil, fx and (fx.name == "Colour cycle" and "Cycle" or fx.name) or "Steady")
			C._S.wing(car, look.X or 0, paint)
			local tag = Instance.new("BillboardGui")
			tag.Size = UDim2.fromOffset(140, 26)
			tag.StudsOffsetWorldSpace = Vector3.new(0, 9.5, 0)
			tag.AlwaysOnTop = true
			tag.Adornee = car.PrimaryPart
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(1, 1)
			t.BackgroundTransparency = 1
			t.TextColor3 = Color3.new(1, 1, 1)
			t.TextStrokeTransparency = 0
			t.Font = Enum.Font.GothamBold
			t.TextScaled = true
			t.Text = i .. " " .. id
			t.Parent = tag
			tag.Parent = car
		end
		C._row[i] = pos
	end
	return #ids
end

-- camera for car i (or between cars i and j)
function C.view(i, kind)
	local p = ORIGIN + Vector3.new((i - 1) * C.SPACING, 0, 0)
	if kind == "side" then return { p.X + 11, p.Y + 2.2, p.Z - 1 }, { p.X, p.Y + 1.6, p.Z } end
	if kind == "front" then return { p.X + 6, p.Y + 4, p.Z - 13 }, { p.X, p.Y + 1.8, p.Z } end
	if kind == "top" then return { p.X + 4, p.Y + 13, p.Z + 10 }, { p.X, p.Y + 3, p.Z } end
	return { p.X + 6, p.Y + 6, p.Z + 12 }, { p.X, p.Y + 2.5, p.Z - 1 }
end
-- several cars at once from behind (cars a..b)
function C.wide(a, b, kind)
	local pa = ORIGIN + Vector3.new((a - 1) * C.SPACING, 0, 0)
	local pb = ORIGIN + Vector3.new((b - 1) * C.SPACING, 0, 0)
	local mid = (pa + pb) / 2
	local span = (pb - pa).Magnitude
	if kind == "side" then return { mid.X, mid.Y + 2.5, mid.Z - span * 0.75 - 10 }, { mid.X, mid.Y + 2, mid.Z } end
	return { mid.X, mid.Y + 7, mid.Z + span * 0.62 + 10 }, { mid.X, mid.Y + 2.5, mid.Z } 
end

return C
