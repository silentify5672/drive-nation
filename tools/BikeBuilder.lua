-- BikeBuilder (Developer tool, 4 Dec 2026): builds the two XSR155 bikes from the UPRIGHT base (BikeReview.XSR_Probe),
-- so every added part lines up with the wheels (the first versions were built on a base parked on its side
-- stand, 12.5° over, and the wheels and body didn't line up).
--   require(game.ServerStorage.DevTools.BikeBuilder:Clone()).build("Stock" | "Modded", at CFrame) -> model
-- Frame used everywhere here: origin between the axles, X forward, Y up, Z right (exhaust side). Axles at x ±3.21.
local B = {}

local V = Vector3.new
local function rgb(h) return Color3.fromHex(h) end

-- base pieces that go: old exhaust, twin shocks, the old fork and headlight, fog lights, crash bars, number plate
-- and its holder, tank badges, the old tail lamp, two invisible helper parts
-- (4 Dec, creator's XSR155 photos) the base bike's own round LED headlight is kept: black ring, a bar across the
-- middle and segmented reflectors, like the real XSR155's (it never lights up)
local DROP_PATTERNS = { "_Exhaust__", "_RearSupensions__", "_Fork__", "RetopoGroup003", "_EngineGuard__",
	"_LPH__", "placa dobrada", "FuelTank__BlackSemiGloss", "FuelTank__Chrome", "RearLight__", "TailightGladdOUT", "_MainStand__" }
local DROP_EXACT = { Part = true }

local function dropped(name)
	if DROP_EXACT[name] then return true end
	for _, p in DROP_PATTERNS do if name:find(p, 1, true) then return true end end
	return false
end

-- the frame of a bike model from its tyres
function B.frameOf(m)
	local F, R
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Name:find("TireCB350Front") then F = d end
			if d.Name:find("TireCB350Rear") then R = d end
		end
	end
	local x = ((F.Position - R.Position) * V(1, 0, 1)).Unit
	return CFrame.fromMatrix((F.Position + R.Position) / 2, x, Vector3.yAxis)
end

local function paint(p, col, mat, refl)
	p.Color = col
	if mat then p.Material = mat end
	if refl then p.Reflectance = refl end
	local sa = p:FindFirstChildOfClass("SurfaceAppearance")
	if sa then sa:Destroy() end
	if p:IsA("MeshPart") then pcall(function() p.TextureID = "" end) end
end

-- one new part, placed in the bike's frame
local function part(folder, frame, name, shape, size, lcf, col, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = frame * lcf
	p.Color = col
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = folder
	return p
end
-- a cylinder from a to b (frame space)
local function rod(folder, frame, name, a, b, dia, col, mat)
	local mid = (a + b) / 2
	local dir = (b - a)
	local len = dir.Magnitude
	local x = dir.Unit
	local up = math.abs(x:Dot(Vector3.yAxis)) > 0.95 and Vector3.zAxis or Vector3.yAxis
	local z = x:Cross(up).Unit
	local y = z:Cross(x).Unit
	return part(folder, frame, name, Enum.PartType.Cylinder, V(len, dia, dia), CFrame.fromMatrix(mid, x, y, z), col, mat)
end

B.LOOK = {
	Stock = { -- the creator's own bike (photo, 4 Dec): gloss black, gold fork, black wheels
		tank = rgb("111215"), fork = rgb("c9962f"), forkInner = rgb("2a2b2f"), wheels = rgb("1a1a1d"), swingarm = rgb("1d1e21"),
		engine = rgb("3a3c40"), headRefl = rgb("c4c8ce"), exhaust = rgb("1c1d20"), shield = rgb("2b2c30"), tip = rgb("9a9da2"),
		disc = rgb("a9adb3"), trim = rgb("1a1b1e"),
	},
	Modded = { -- fully blacked out apart from the exhaust
		tank = rgb("0e0f11"), fork = rgb("18191c"), forkInner = rgb("232428"), wheels = rgb("141416"), swingarm = rgb("161719"),
		engine = rgb("1c1d20"), headRefl = rgb("55595f"), exhaust = rgb("cfd2d6"), shield = rgb("cfd2d6"), tip = rgb("cfd2d6"),
		disc = rgb("3c3e42"), trim = rgb("111214"),
	},
}

function B.build(kind, at)
	local L = B.LOOK[kind]
	local src = workspace:FindFirstChild("BikeReview") and workspace.BikeReview:FindFirstChild("XSR_Probe")
		or game.ServerStorage.BikeReview.XSR_Probe
	local m = src:Clone()
	m.Name = "XSR155_" .. kind
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and dropped(d.Name) then d:Destroy() end
	end
	-- move it to its spot first, so everything below is built in place
	local f0 = B.frameOf(m)
	local ground = at * CFrame.new(0, 1.48, 0) -- 'at' = point on the ground between the wheels, facing the bike's front
	local pv = m:GetPivot()
	m:PivotTo(ground * f0:Inverse() * pv)
	local F = B.frameOf(m)

	-- colours of the base pieces
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			local n = d.Name
			if n:find("FuelTank_t_paint") then paint(d, L.tank, Enum.Material.SmoothPlastic, 0.12)
			elseif n:find("Rims") and n:find("BlackSemiGloss") then paint(d, L.wheels, Enum.Material.SmoothPlastic, 0.05)
			elseif n:find("_SwingArm__") and not n:find("Rubber") then paint(d, L.swingarm, Enum.Material.SmoothPlastic)
			elseif n:find("Engine__ChromeTint") then paint(d, L.engine, Enum.Material.Metal)
			elseif n:find("350SLogoBG") then paint(d, rgb("161618"), Enum.Material.SmoothPlastic)
			elseif n:find("SaddleStitch") then paint(d, rgb("3a3a3d"))
			elseif n:find("BlinkersFrontGlass") or n:find("BlinkersRearGlass") then paint(d, rgb("e6e8ec"), Enum.Material.Glass); d.Transparency = 0.15
			elseif n:find("HeadlightGlass") then paint(d, rgb("eef3f8"), Enum.Material.Glass); d.Transparency = 0.88
			elseif n:find("Handlebar__Chrome") then paint(d, L.trim, Enum.Material.Metal)
			elseif n:find("BrakeDisk") then paint(d, L.disc, Enum.Material.Metal)
			elseif n:find("FenderFront__AluMatte") or n:find("FenderFront__Steel") then paint(d, L.trim, Enum.Material.SmoothPlastic) -- plain black front mudguard (photo)
			end
			if kind == "Modded" then
				-- everything left that shines goes black (not the glass, tyres, gauge faces or seat leather)
				-- (the headlight's insides stay chrome, or it would look dead)
				local keep = n:find("Glass") or n:find("Tire") or n:find("Gauge") or n:find("Saddle") or n:find("Grips") or n:find("Rubber")
					or n:find("Headlight__Chrome") or n:find("Headlight__Steel") or n:find("Headlight__HexBolt")
				if not keep and (n:find("Chrome") or n:find("Steel") or n:find("Alu") or n:find("Grey") or n:find("White") or n:find("Red") or n:find("Engine")) and not n:find("BrakeDisk") then
					paint(d, L.trim, Enum.Material.SmoothPlastic)
				end
			end
		end
	end
	-- modded: clip-on style bars, 0.38 lower (as the first modded version); the bar cables go
	if kind == "Modded" then
		local BAR = { "Retopo_node_5892", "Cylinder846", "_Handlebar__", "ControllerRS", "Grips", "HandlebarEndCaps", "KnuckleGuards" }
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				if d.Name:find("Handlebar__Rubber") then d:Destroy()
				else
					for _, p in BAR do
						if d.Name:find(p, 1, true) then d.CFrame = F * CFrame.new(0.06, -0.38, 0) * F:ToObjectSpace(d.CFrame) break end
					end
				end
			end
		end
	end
	-- the rear indicators were on the number-plate holder: up against the back of the rear fender instead
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Name:find("BlinkersRear") then
			d.CFrame = F * CFrame.new(0.7, 0.28, 0) * F:ToObjectSpace(d.CFrame)
		end
	end

	-- the XSR's own pieces
	local X = Instance.new("Model")
	X.Name = "XSRParts"
	X.Parent = m
	local GOLD, BLK = L.fork, rgb("161618")
	-- upside-down fork: thick outer tubes at the top, thin inner tubes down to the axle clamps
	local axle = V(3.21, 0, 0)
	local dirUp = V(-0.47, 1, 0).Unit -- the steering head's angle (about 25°)
	local function along(t) return axle + dirUp * t end
	for _, s in { -1, 1 } do
		local zo = V(0, 0, 0.43 * s)
		rod(X, F, "AxleClamp", along(-0.12) + zo, along(0.38) + zo, 0.34, rgb("1d1e21"), Enum.Material.SmoothPlastic)
		rod(X, F, "ForkInner", along(0.36) + zo, along(1.6) + zo, 0.24, L.forkInner, Enum.Material.Metal)
		rod(X, F, "ForkOuter", along(1.45) + zo, along(3.28) + zo, 0.34, GOLD, Enum.Material.Metal)
		rod(X, F, "ForkCap", along(3.28) + zo, along(3.36) + zo, 0.27, GOLD:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.Metal)
		-- axle nut / brake calliper bracket on the right
	end
	-- triple clamps (between the tubes)
	local function clamp(name, t, h)
		local c = along(t)
		part(X, F, name, Enum.PartType.Block, V(0.42, h, 1.12), CFrame.fromMatrix(c, V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)) * CFrame.Angles(0, 0, math.atan2(dirUp.X, dirUp.Y) * -1), rgb("1d1e21"), Enum.Material.Metal)
	end
	clamp("TopClamp", 3.18, 0.12)
	clamp("LowerClamp", 2.62, 0.14)
	-- front calliper (right side, behind the disc)
	part(X, F, "Calliper", Enum.PartType.Block, V(0.42, 0.55, 0.16), CFrame.new(along(0.15) + V(-0.45, 0.25, 0.33)) * CFrame.Angles(0, 0, math.rad(-35)), rgb("2a2b2f"), Enum.Material.Metal)

	-- round headlight: black shell and rim, clear lens, chrome reflector, black bar across the middle (never lights up)
	local hc = V(2.62, 2.59, 0)
	local hx = CFrame.fromMatrix(hc, V(1, 0, 0), V(0, 1, 0), V(0, 0, 1))
	-- (the headlight itself is the base bike's own: see DROP_PATTERNS)
	-- (4 Dec, creator: "i do not want the headlights to light up for the xsr155") no glowing piece and no light
	-- in the headlight: just the clear lens, the chrome reflector and the black bar
	-- headlight brackets to the lower clamp
	for _, s in { -1, 1 } do
		rod(X, F, "HL_Bracket", hc + V(-0.3, -0.1, 0.4 * s), along(2.55) + V(0.05, 0, 0.5 * s), 0.07, BLK, Enum.Material.Metal)
	end

	-- one rear shock (mono): from the swingarm to under the seat
	rod(X, F, "Shock", V(-1.55, 0.35, 0.0), V(-0.75, 1.35, 0.0), 0.2, rgb("1d1e21"), Enum.Material.Metal)
	rod(X, F, "ShockSpring", V(-1.45, 0.48, 0.0), V(-0.85, 1.23, 0.0), 0.3, kind == "Stock" and rgb("2b2c30") or rgb("18191b"), Enum.Material.Metal)

	-- round LED tail light on the rear fender
	local tc = V(-3.74, 2.08, 0)
	local tx = CFrame.fromMatrix(tc, V(-1, 0, 0), V(0, 1, 0), V(0, 0, -1))
	part(X, F, "TailHousing", Enum.PartType.Cylinder, V(0.16, 0.32, 0.32), tx, rgb("141416"))
	local tl = part(X, F, "TailLight", Enum.PartType.Cylinder, V(0.03, 0.25, 0.25), tx * CFrame.new(0.09, 0, 0), rgb("aa0f14"), Enum.Material.Neon)
	tl:SetAttribute("Role", "Tail")

	-- radiator on the left of the engine
	part(X, F, "Radiator", Enum.PartType.Block, V(0.62, 0.86, 0.1), CFrame.new(V(1.18, 0.95, -0.62)) * CFrame.Angles(0, math.rad(-12), 0), rgb("26272a"), Enum.Material.DiamondPlate)
	part(X, F, "RadiatorShroud", Enum.PartType.Block, V(0.62, 0.9, 0.05), CFrame.new(V(1.15, 0.95, -0.7)) * CFrame.Angles(0, math.rad(-12), 0), kind == "Stock" and rgb("1b1c1f") or rgb("121315"), Enum.Material.SmoothPlastic)
	-- the side cover badge (no real logos)
	part(X, F, "BadgeCover", Enum.PartType.Cylinder, V(0.05, 0.42, 0.42), CFrame.fromMatrix(V(-1.25, 1.41, 0.8), V(0, 0, 1), V(0, 1, 0), V(-1, 0, 0)), rgb("404246"), Enum.Material.Metal)
	part(X, F, "BadgeCoverL", Enum.PartType.Cylinder, V(0.05, 0.42, 0.42), CFrame.fromMatrix(V(-1.25, 1.41, -0.8), V(0, 0, -1), V(0, 1, 0), V(1, 0, 0)), rgb("404246"), Enum.Material.Metal)

	-- exhaust: header from the cylinder head, down under the engine, out on the right
	local ex = L.exhaust
	local pts = { V(1.32, 1.05, 0.12), V(1.55, 0.45, 0.22), V(1.2, -0.25, 0.34), V(0.2, -0.42, 0.5), V(-0.55, -0.32, 0.62) }
	for i = 1, #pts - 1 do
		rod(X, F, "Pipe", pts[i], pts[i + 1], 0.24, ex, Enum.Material.Metal)
		if i > 1 then part(X, F, "Bend", Enum.PartType.Ball, V(0.24, 0.24, 0.24), CFrame.new(pts[i]), ex, Enum.Material.Metal) end
	end
	if kind == "Stock" then
		-- short silencer, angled up, with a perforated-look heat shield and a steel end cap
		local a, b = V(-0.55, -0.32, 0.62), V(-2.25, 0.42, 0.74)
		part(X, F, "Bend", Enum.PartType.Ball, V(0.24, 0.24, 0.24), CFrame.new(a), ex, Enum.Material.Metal)
		rod(X, F, "Link", a, a:Lerp(b, 0.18), 0.3, ex, Enum.Material.Metal)
		rod(X, F, "Silencer", a:Lerp(b, 0.15), b, 0.6, ex, Enum.Material.SmoothPlastic)
		rod(X, F, "HeatShield", a:Lerp(b, 0.3), a:Lerp(b, 0.78), 0.66, L.shield, Enum.Material.DiamondPlate)
		rod(X, F, "EndCap", b, b + (b - a).Unit * 0.12, 0.5, L.tip, Enum.Material.Metal)
		rod(X, F, "Outlet", b + (b - a).Unit * 0.12, b + (b - a).Unit * 0.14, 0.3, rgb("0a0a0a"))
	else
		-- straight long peashooter, level, chrome
		local a, b = V(-0.55, -0.32, 0.62), V(-4.3, -0.2, 0.66)
		part(X, F, "Bend", Enum.PartType.Ball, V(0.24, 0.24, 0.24), CFrame.new(a), ex, Enum.Material.Metal)
		rod(X, F, "Taper", a, a:Lerp(b, 0.08), 0.36, ex, Enum.Material.Metal)
		rod(X, F, "Peashooter", a:Lerp(b, 0.07), a:Lerp(b, 0.9), 0.48, ex, Enum.Material.Metal)
		rod(X, F, "Taper", a:Lerp(b, 0.89), a:Lerp(b, 0.97), 0.4, ex, Enum.Material.Metal)
		rod(X, F, "Tip", a:Lerp(b, 0.96), b, 0.33, ex, Enum.Material.Metal)
		rod(X, F, "OpenEnd", b, b + (b - a).Unit * 0.02, 0.24, rgb("080808"))
		for _, p in X:GetChildren() do if p.Name == "Pipe" or p.Name == "Bend" or p.Name == "Taper" or p.Name == "Peashooter" or p.Name == "Tip" then p.Reflectance = 0.25 end end
	end
	-- (4 Dec, creator: "for the modded bike, could you add a wheel dop for both wheels", photo of a black XSR)
	-- wheel covers: a flat matte black disc over the spokes on both sides of each wheel, a raised inner ring,
	-- a ring of small silver bolts near the rim and a dark centre; the brake discs and sprocket stay outside them.
	-- Named Rims* so BikeRig spins them with the wheel.
	if kind == "Modded" then
		local DOP, DOP2, BOLT = rgb("1a1a1c"), rgb("222225"), rgb("c9ccd1")
		local wheels = {
			{ tag = "RimsFront_Dop", x = 3.21, r = 1.06, z = { 0.215, -0.27 } },
			{ tag = "RimsRear_Dop", x = -3.21, r = 0.95, z = { 0.3, -0.36 } },
		}
		for _, w in wheels do
			for _, z in w.z do
				local out = z > 0 and 1 or -1 -- which way is outward
				local c = V(w.x, 0, z)
				local axis = CFrame.fromMatrix(c, V(0, 0, 1), V(0, 1, 0)) -- cylinder axis across the bike
				part(X, F, w.tag, Enum.PartType.Cylinder, V(0.03, w.r * 2, w.r * 2), axis, DOP, Enum.Material.SmoothPlastic)
				part(X, F, w.tag .. "Ring", Enum.PartType.Cylinder, V(0.03, w.r * 1.46, w.r * 1.46), axis * CFrame.new(0.018 * out, 0, 0), DOP2, Enum.Material.SmoothPlastic)
				part(X, F, w.tag .. "Hub", Enum.PartType.Cylinder, V(0.05, 0.36, 0.36), axis * CFrame.new(0.03 * out, 0, 0), rgb("111113"), Enum.Material.Metal)
				for i = 1, 8 do
					local a = (i - 0.5) / 8 * math.pi * 2
					local p = axis * CFrame.new(0.022 * out, math.cos(a) * w.r * 0.88, math.sin(a) * w.r * 0.88)
					part(X, F, w.tag .. "Bolt", Enum.PartType.Cylinder, V(0.035, 0.075, 0.075), p, BOLT, Enum.Material.Metal)
				end
			end
		end
	end
	m:SetAttribute("BikeKind", kind)
	return m, F
end

return B