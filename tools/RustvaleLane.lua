-- RustvaleLane (28 Nov, creator): shops and bits along the new lane between the raceway and Rustvale (Circuit Road's
-- east end + Quarry Lane), in the Rustvale style (uses RustvaleHouses / RustvaleYards / RustvaleRight).
-- The food places are open (race fans eat there), the rest is run-down like the rest of Rustvale.
-- K.lane() = centre line samples { p = Vector2, dir, w, d (distance along), y (road height) }.
local K = {}
local V, V2, CF = Vector3.new, Vector2.new, CFrame.new
local M = Enum.Material
local rgb = Color3.fromRGB
local CS = game:GetService("CollectionService")
local H, Y, R, RW

function K.init(h, y, r, rw)
	H, Y, R, RW = h, y, r, rw
	Y.init(H)
	R.init(H, Y)
end

local rpT = RaycastParams.new()
rpT.FilterType = Enum.RaycastFilterType.Include
rpT.FilterDescendantsInstances = { workspace.Terrain }
local function ground(x, z)
	local h = workspace:Raycast(V(x, 300, z), V(0, -600, 0), rpT)
	return h and h.Position.Y or 0, h and h.Material
end
K.ground = ground

function K.lane()
	local S = {}
	local total = select(6, RW.roadPoint(0))
	for s = 1690, total, 2 do
		local p, dir = RW.roadPoint(s / total)
		table.insert(S, { p = p, dir = dir, w = RW.width2(p.X) })
	end
	-- Quarry Lane: the minimap line (the terrain road follows it)
	local M2 = game.ReplicatedStorage.MiniMapRoads.Mountains
	local q = {}
	for _, p in ipairs(M2.Rust_QuarryLane:GetDescendants()) do if p:IsA("BasePart") and p.Size.X > 2 then table.insert(q, V2(p.Position.X, p.Position.Z)) end end
	if (q[1] - RW.ROAD.laneEnd).Magnitude > (q[#q] - RW.ROAD.laneEnd).Magnitude then local r = {} for i = #q, 1, -1 do table.insert(r, q[i]) end q = r end
	for i = 1, #q - 1 do
		local a, b = q[i], q[i + 1]
		local n = math.max(1, math.floor((b - a).Magnitude / 2))
		for k = 0, n - 1 do table.insert(S, { p = a + (b - a) * (k / n), dir = (b - a).Unit, w = 14 }) end
	end
	local d = 0
	for i, e in ipairs(S) do
		if i > 1 then d += (e.p - S[i - 1].p).Magnitude end
		e.d = d
		e.y = ground(e.p.X, e.p.Y)
	end
	return S
end

-- distance from (x, z) to the lane centre line
function K.laneDist(S, x, z)
	local best = math.huge
	local q = V2(x, z)
	for i = 2, #S do
		local a, b = S[i - 1].p, S[i].p
		if (a - q).Magnitude < 120 then
			local ab = b - a
			local t = math.clamp((q - a):Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
			best = math.min(best, (q - (a + ab * t)).Magnitude - S[i].w / 2)
		end
	end
	return best
end

-- a lot frame at distance d along the lane, on side (+1 = left of the driving direction, -1 = right), set back so
-- its front edge (local z = front, negative) is gap studs from the road edge; the front faces the road
function K.lotCF(S, d, side, front, gap, footW, footBack)
	local e
	for _, s in ipairs(S) do if s.d >= d then e = s break end end
	e = e or S[#S]
	local n = V2(-e.dir.Y, e.dir.X) * side
	local off = e.w / 2 + gap - front
	local c = e.p + n * off
	-- ground under the footprint
	local yaw = math.atan2(n.X, n.Y)
	local cf0 = CF(c.X, 0, c.Y) * CFrame.Angles(0, yaw, 0)
	local lo, hi = 1e9, -1e9
	for _, fx in ipairs({ -0.5, 0, 0.5 }) do
		for _, fz in ipairs({ 0, 0.5, 1 }) do
			local p = cf0 * V(fx * footW, 0, front + fz * (footBack - front))
			local y = ground(p.X, p.Z)
			lo, hi = math.min(lo, y), math.max(hi, y)
		end
	end
	return CF(c.X, (lo + hi) / 2 + 0.3, c.Y) * CFrame.Angles(0, yaw, 0), hi - lo, e
end

local function finish(m, parent, kind)
	if m:FindFirstChild("_B") then m._B:Destroy() end
	m:SetAttribute("_base", nil)
	local cf, size = m:GetBoundingBox()
	m:SetAttribute("Rustvale", true)
	m:SetAttribute("Kind", kind)
	m:SetAttribute("Road", "Rust_QuarryLane")
	m:SetAttribute("CullPos", cf.Position)
	m:SetAttribute("CullRadius", math.ceil(math.sqrt(size.X ^ 2 + size.Z ^ 2) / 2))
	CS:AddTag(m, "FarCull")
	m.Parent = parent
	return m
end

local P
-- picnic bench (local frame)
local function bench(m, x, z, yaw)
	local f = CF(x, 0, z) * CFrame.Angles(0, yaw or 0, 0)
	P(m, "BenchTop", V(3, 0.4, 6), f * CF(0, 2.6, 0), H.OLDWOOD, M.WoodPlanks, { solid = true })
	P(m, "BenchSeat", V(1.2, 0.3, 6), f * CF(-2.4, 1.5, 0), H.OLDWOOD, M.WoodPlanks, { solid = true })
	P(m, "BenchSeat", V(1.2, 0.3, 6), f * CF(2.4, 1.5, 0), H.OLDWOOD, M.WoodPlanks, { solid = true })
	P(m, "BenchLeg", V(5.6, 2.4, 0.4), f * CF(0, 1.2, -2.2), shade and H.OLDWOOD or H.OLDWOOD, M.Wood)
	P(m, "BenchLeg", V(5.6, 2.4, 0.4), f * CF(0, 1.2, 2.2), H.OLDWOOD, M.Wood)
end

-- an open food shop: the Rustvale shop with clean glass, lights on, a menu board, and a couple of benches outside
function K.foodShop(parent, rng, cf, name, fascia, textColor)
	P = H.P
	local m = H.newModel(name:gsub("%s", ""), cf)
	m.Parent = parent
	local info = Y.shop(m, rng, 26, 18, name, { fascia = fascia, textColor = textColor, doorX = 0 })
	-- warm light in the windows (a glowing back panel behind the glass)
	for _, s in ipairs({ -1, 1 }) do
		P(m, "ShopLight", V(7, 4.6, 0.2), CF(s * 7.6, 4.4, -18 / 2 + 0.6), rgb(255, 214, 150), M.Neon).Transparency = 0.35
	end
	-- OPEN sign and a menu board by the door
	local op = P(m, "OpenSign", V(3, 1.1, 0.12), CF(-3.2, 8.3, -18 / 2 - 0.3), rgb(40, 40, 44), M.SmoothPlastic)
	Y.signText(op, "OPEN", rgb(255, 120, 90))
	local mb = P(m, "MenuBoard", V(2.6, 3.4, 0.25), CF(3.4, 1.9, -18 / 2 - 5.2) * CFrame.Angles(math.rad(-12), 0, 0), rgb(30, 34, 32), M.Wood, { solid = true })
	Y.signText(mb, "MENU", rgb(236, 230, 210))
	bench(m, -17.5, -11, 0)
	bench(m, -17.5, -3, 0)
	return finish(m, parent, "food")
end

-- the food van: an old caravan with a serving hatch, a sign on the roof and picnic benches
function K.foodVan(parent, rng, cf)
	P = H.P
	local m = H.newModel("FoodVan", cf)
	m.Parent = parent
	-- the caravan lengthwise along the road (its own front faces -Z, so turn it so the long side faces the road)
	local sub = H.newModel("Van", cf * CF(0, 0, 4) * CFrame.Angles(0, math.pi / 2, 0))
	sub.Parent = m
	R.caravan(sub, rng, 0.25)
	if sub:FindFirstChild("_B") then sub._B:Destroy() end
	sub:SetAttribute("_base", nil)
	-- hatch on the road side: dark opening, a counter, a propped-up flap
	P(m, "Hatch", V(7, 3.2, 0.2), CF(0, 5.4, 4 - 7.75), rgb(30, 26, 22), M.SmoothPlastic)
	P(m, "HatchLight", V(6.4, 2.6, 0.1), CF(0, 5.4, 4 - 7.6), rgb(255, 214, 150), M.Neon).Transparency = 0.4
	P(m, "Counter", V(7.4, 0.3, 1.6), CF(0, 3.9, 4 - 8.4), rgb(160, 150, 130), M.Metal, { solid = true })
	P(m, "Flap", V(7.4, 0.2, 3.2), CF(0, 7.4, 4 - 9.1) * CFrame.Angles(math.rad(-25), 0, 0), rgb(176, 64, 52), M.SmoothPlastic)
	local sg = P(m, "VanSign", V(10, 2.4, 0.3), CF(0, 11.4, 4 - 1), rgb(200, 60, 44), M.SmoothPlastic)
	Y.signText(sg, "HOT DOGS", rgb(255, 236, 160))
	P(m, "SignLeg", V(0.3, 2.2, 0.3), CF(-3.5, 10, 4 - 1), rgb(70, 70, 70), M.Metal)
	P(m, "SignLeg", V(0.3, 2.2, 0.3), CF(3.5, 10, 4 - 1), rgb(70, 70, 70), M.Metal)
	-- benches beside it
	bench(m, 14, -2, 0)
	bench(m, 21, -2, 0)
	bench(m, 14, 9, 0)
	H.JUNK.drums(m, rng, -10, 8)
	return finish(m, parent, "foodvan")
end

-- tyre and parts garage: a workshop shed with a big door, tyre stacks, a sign
function K.tyreShop(parent, rng, cf)
	P = H.P
	local m = H.newModel("TyresAndParts", cf)
	m.Parent = parent
	Y.warehouse(m, rng, CF(0, 0, 6), 30, 22, 13)
	local b = P(m, "SignBoard", V(18, 3, 0.4), CF(0, 14.5, 6 - 11 - 0.4), rgb(40, 40, 44), M.Wood)
	Y.signText(b, "TYRES & PARTS", rgb(240, 200, 60))
	-- tyre stacks out front
	for i, x in ipairs({ -13, -9.5, 10, 13.5 }) do
		local n = rng:NextInteger(3, 6)
		for k = 0, n - 1 do
			P(m, "Tyre", V(1.4, 3, 3), CF(x, 0.7 + k * 1.4, -9 - (i % 2) * 2) * CFrame.Angles(0, 0, math.pi / 2), rgb(28, 28, 30), M.Rubber, { shape = "cyl", solid = k == 0 })
		end
	end
	H.JUNK.tyres(m, rng, 20, 2)
	H.JUNK.drums(m, rng, -20, 4)
	P(m, "Apron", V(32, 1, 7), CF(0, -0.42, -8.5), rgb(140, 136, 128), M.Concrete, { solid = true })
	return finish(m, parent, "tyres")
end

-- an old petrol station: rusty canopy on 4 posts, 2 pump islands, a little kiosk behind
function K.petrol(parent, rng, cf)
	P = H.P
	local m = H.newModel("OldPetrolStation", cf)
	m.Parent = parent
	local rust = rgb(118, 72, 46)
	for _, x in ipairs({ -11, 11 }) do
		for _, z in ipairs({ -6, 6 }) do
			P(m, "CanopyPost", V(0.9, 13, 0.9), CF(x, 6.5, z - 4), rgb(150, 146, 136), M.Metal, { solid = true })
		end
	end
	P(m, "Canopy", V(30, 1.2, 20), CF(0, 13.6, -4), rgb(206, 200, 186), M.SmoothPlastic, { solid = true, shadow = true })
	local fa = P(m, "CanopyFascia", V(30.4, 2, 0.4), CF(0, 13.6, -14.2), rgb(176, 52, 40), M.SmoothPlastic)
	Y.signText(fa, "FUEL", rgb(240, 236, 220))
	P(m, "CanopyRust", V(8, 2.05, 0.45), CF(-9, 13.4, -14.2), rust, M.CorrodedMetal)
	for _, x in ipairs({ -6, 6 }) do
		P(m, "Island", V(3, 0.6, 9), CF(x, 0.3, -4), rgb(170, 166, 156), M.Concrete, { solid = true })
		P(m, "Pump", V(2.2, 5, 1.6), CF(x, 3.1, -4), rgb(200, 60, 44), M.SmoothPlastic, { solid = true })
		P(m, "PumpFace", V(1.6, 1.4, 0.1), CF(x, 4.2, -4.85), rgb(40, 40, 44), M.Glass)
		P(m, "PumpFace", V(1.6, 1.4, 0.1), CF(x, 4.2, -3.15), rgb(40, 40, 44), M.Glass)
		P(m, "Hose", V(0.25, 3, 0.25), CF(x + 1.25, 2.6, -4) * CFrame.Angles(0, 0, math.rad(8)), rgb(24, 24, 24), M.Rubber)
	end
	P(m, "Forecourt", V(34, 1, 26), CF(0, -0.45, -4), rgb(132, 128, 120), M.Concrete, { solid = true })
	-- kiosk behind the canopy
	local k = H.newModel("Kiosk", m._B.Value * CF(0, 0, 18))
	k.Parent = m
	Y.shop(k, rng, 16, 12, "FUEL & SNACKS", { h = 10, noAwning = true, fascia = rgb(176, 52, 40), doorX = 0 })
	if k:FindFirstChild("_B") then k._B:Destroy() end
	k:SetAttribute("_base", nil)
	H.JUNK.drums(m, rng, 16, 12)
	return finish(m, parent, "petrol")
end

-- dirt car park for race fans: flat Ground (dirt), log edging, a sign
-- y0 = the car park's ground height (the road's, so you drive straight in); S = the lane (its road is never touched)
function K.carPark(parent, rng, cf, W, D, y0, S)
	P = H.P
	local L = _G.FL
	local m = H.newModel("FanParking", cf)
	m.Parent = parent
	y0 = y0 or (cf.Y - 0.3)
	-- flatten + paint the ground (terrain), front edge at local z = 0, back at D
	local inv = cf:Inverse()
	local box = {}
	for _, fx in ipairs({ -1, 1 }) do for _, fz in ipairs({ 0, 1 }) do local p = cf * V(fx * (W / 2 + 10), 0, fz * (D + 10) - 5) table.insert(box, p) end end
	local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
	for _, p in ipairs(box) do x0 = math.min(x0, p.X) x1 = math.max(x1, p.X) z0 = math.min(z0, p.Z) z1 = math.max(z1, p.Z) end
	local oy0, oy1 = L.Y0, L.Y1
	L.Y0, L.Y1 = -8, 40
	L.editBox(x0, x1, z0, z1, function(x, z, h)
		if S and K.laneDist(S, x, z) < 1.5 then return nil end
		local l = inv * V(x, cf.Y, z)
		local dx = math.max(0, math.abs(l.X) - W / 2)
		local dz = math.max(0, -l.Z, l.Z - D)
		local d = math.sqrt(dx * dx + dz * dz)
		if d <= 0 then return y0, M.Ground -- (Pebble shows as grass in this place)
		elseif d < 8 then
			local t = d / 8
			local want = y0 + (h - y0) * t * t * (3 - 2 * t)
			if math.abs(want - h) > 0.15 then return want end
		end
	end)
	L.Y0, L.Y1 = oy0, oy1
	-- log edging along the back and sides
	for _, seg in ipairs({ { V(0, 0.4, D), W, 0 }, { V(-W / 2, 0.4, D / 2), D, math.pi / 2 }, { V(W / 2, 0.4, D / 2), D, math.pi / 2 } }) do
		P(m, "Log", V(1, 1, seg[2]), CF(seg[1].X, seg[1].Y - 0.3, seg[1].Z) * CFrame.Angles(0, seg[3] + math.pi / 2, 0) * CFrame.Angles(0, 0, 0), H.OLDWOOD, M.Wood, { solid = true })
	end
	local post = P(m, "SignPost", V(0.4, 7, 0.4), CF(-W / 2 + 2, 3.2, 1), rgb(110, 110, 106), M.Metal, { solid = true })
	local sg = P(m, "ParkSign", V(4.4, 2.6, 0.2), CF(-W / 2 + 2, 6.6, 0.85), rgb(40, 70, 140), M.SmoothPlastic)
	Y.signText(sg, "P  RACE FANS", rgb(240, 240, 240))
	return finish(m, parent, "parking")
end

function K.busStop(parent, rng, cf)
	P = H.P
	local m = H.newModel("BusStop_Lane", cf)
	m.Parent = parent
	Y.busStop(m, rng)
	return finish(m, parent, "bus")
end

return K
