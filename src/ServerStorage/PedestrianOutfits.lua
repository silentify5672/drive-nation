-- PedestrianOutfits: what the walking people look like (used by PedestrianServer; plan: people-and-emotes-plan.md).
-- 20 outfit presets (office worker, hoodie, jogger, hi-vis worker, tourist, elderly with a stick, shopper ...),
-- then random skin tone, hair style + colour, height and small extras (glasses, bags, headphones, phone).
-- Busy shopping streets get more office workers and shoppers, quiet estates more joggers and casual clothes.
-- Kept light for phones: about 10-16 small parts per person, no Humanoid. Made-up style, no logos.
--
--   O.build(folder, cframe, area, outfitName?) -> model, root, info   (info.speed = walking speed, info.pose = "Phone"/"Stick"/nil)
-- The model has the same parts the rest of the game expects: Root (invisible, moved by the server), Torso, Head,
-- LeftArm / RightArm / LeftLeg / RightLeg on Motor6Ds named <limb>Joint inside Torso.

local O = {}
local V = Vector3.new
local rgb = Color3.fromRGB
local SMOOTH = Enum.Material.SmoothPlastic
local FABRIC = Enum.Material.Fabric

local SKIN = { rgb(255, 224, 189), rgb(241, 194, 150), rgb(224, 172, 125), rgb(198, 145, 98), rgb(160, 110, 70), rgb(121, 82, 52), rgb(88, 60, 40) }
local HAIR = { rgb(25, 20, 18), rgb(45, 32, 24), rgb(85, 58, 35), rgb(120, 82, 45), rgb(190, 150, 90), rgb(225, 200, 140), rgb(150, 60, 35), rgb(160, 160, 165), rgb(230, 230, 230) }
local JEANS = { rgb(42, 60, 98), rgb(60, 82, 125), rgb(32, 36, 48), rgb(90, 108, 140) }
local DARK = { rgb(30, 32, 40), rgb(45, 48, 58), rgb(55, 45, 40), rgb(35, 45, 70) }
local BRIGHT = { rgb(220, 60, 60), rgb(50, 120, 210), rgb(60, 170, 90), rgb(240, 190, 40), rgb(160, 80, 190), rgb(240, 130, 50), rgb(240, 240, 240), rgb(250, 120, 160), rgb(70, 200, 200) }
local SOFT = { rgb(180, 160, 140), rgb(140, 160, 180), rgb(170, 190, 150), rgb(200, 180, 200), rgb(120, 120, 130), rgb(210, 200, 180), rgb(110, 80, 70) }
local SHOES = { rgb(25, 25, 28), rgb(240, 240, 240), rgb(90, 60, 40), rgb(60, 60, 70) }

-- preset: shirt / trousers colours (lists), sleeves ("long"/"short"), legs ("long"/"shorts"/"skirt"), extras, speed
local PRESETS = {
	Office = { w = { street = 4, estate = 1 }, top = DARK, under = { rgb(240, 240, 245), rgb(200, 220, 240) }, tie = BRIGHT, bottom = DARK, shoes = { rgb(25, 25, 28), rgb(60, 40, 30) }, extras = { "Briefcase" }, speed = { 4.5, 6 } },
	SmartCasual = { w = { street = 3, estate = 2 }, top = SOFT, bottom = { rgb(170, 150, 120), rgb(60, 70, 90), rgb(120, 110, 100) }, shoes = SHOES, speed = { 4, 5.5 } },
	Hoodie = { w = { street = 2, estate = 4 }, top = BRIGHT, hood = true, bottom = JEANS, shoes = SHOES, speed = { 4, 5.5 } },
	Tee = { w = { street = 2, estate = 4 }, top = BRIGHT, sleeves = "short", bottom = JEANS, shoes = SHOES, speed = { 4, 5.5 } },
	Jogger = { w = { street = 1, estate = 4 }, top = BRIGHT, sleeves = "short", legs = "shorts", bottom = { rgb(30, 30, 35), rgb(40, 50, 90) }, shoes = { rgb(240, 240, 240), rgb(240, 90, 60) }, extras = { "Headband" }, speed = { 9, 11 }, run = true },
	HiVis = { w = { street = 2, estate = 1 }, top = { rgb(60, 70, 90) }, vest = { rgb(255, 140, 20), rgb(220, 255, 40) }, bottom = { rgb(40, 45, 55) }, shoes = { rgb(60, 45, 30) }, extras = { "HardHat" }, speed = { 4, 5 } },
	School = { w = { street = 1, estate = 2 }, top = { rgb(30, 40, 90), rgb(90, 25, 35), rgb(25, 70, 45) }, under = { rgb(240, 240, 245) }, tie = { rgb(200, 160, 40) }, bottom = { rgb(80, 82, 88) }, shoes = { rgb(25, 25, 28) }, extras = { "Backpack" }, speed = { 4.5, 6 } },
	Tourist = { w = { street = 3, estate = 1 }, top = BRIGHT, sleeves = "short", legs = "shorts", bottom = { rgb(200, 180, 140), rgb(90, 110, 80) }, shoes = SHOES, extras = { "Backpack", "SunHat" }, speed = { 3, 4.2 } },
	Elderly = { w = { street = 2, estate = 3 }, top = { rgb(150, 110, 90), rgb(120, 130, 110), rgb(160, 150, 170), rgb(110, 90, 80) }, bottom = { rgb(110, 100, 90), rgb(70, 70, 80) }, shoes = { rgb(60, 40, 30) }, hairColours = { rgb(200, 200, 205), rgb(230, 230, 230), rgb(160, 160, 165) }, extras = { "Stick", "FlatCap" }, speed = { 2.2, 3 }, pose = "Stick" },
	Shopper = { w = { street = 4, estate = 1 }, top = SOFT, coat = true, bottom = JEANS, shoes = SHOES, extras = { "ShoppingBag" }, speed = { 3.5, 4.8 } },
	Winter = { w = { street = 2, estate = 2 }, top = { rgb(40, 50, 70), rgb(120, 40, 40), rgb(60, 60, 60), rgb(150, 120, 80) }, coat = true, bottom = JEANS, shoes = SHOES, extras = { "Scarf", "Beanie" }, speed = { 4, 5.2 } },
	Dress = { w = { street = 3, estate = 2 }, top = BRIGHT, sleeves = "short", legs = "skirt", bottom = BRIGHT, shoes = SHOES, extras = { "Handbag" }, speed = { 4, 5.2 } },
	Student = { w = { street = 2, estate = 2 }, top = BRIGHT, sleeves = "short", bottom = JEANS, shoes = SHOES, extras = { "Backpack", "Headphones" }, speed = { 4.5, 6 } },
	Chef = { w = { street = 1, estate = 0 }, top = { rgb(245, 245, 245) }, bottom = { rgb(40, 40, 45) }, shoes = { rgb(25, 25, 28) }, extras = { "ChefHat" }, speed = { 4.5, 5.5 } },
	Nurse = { w = { street = 1, estate = 1 }, top = { rgb(70, 160, 170), rgb(60, 90, 160) }, sleeves = "short", bottom = { rgb(70, 160, 170), rgb(60, 90, 160) }, matchBottom = true, shoes = { rgb(240, 240, 240) }, speed = { 4.5, 5.5 } },
	Delivery = { w = { street = 2, estate = 1 }, top = { rgb(230, 80, 40), rgb(40, 150, 90) }, bottom = { rgb(30, 32, 40) }, shoes = SHOES, extras = { "Cap", "Satchel" }, speed = { 5, 6.5 } },
	Phone = { w = { street = 3, estate = 2 }, top = SOFT, bottom = JEANS, shoes = SHOES, speed = { 3, 4 }, pose = "Phone" },
	Cardigan = { w = { street = 1, estate = 2 }, top = SOFT, coat = true, bottom = { rgb(120, 110, 100), rgb(70, 70, 80) }, shoes = SHOES, speed = { 3.5, 4.5 } },
	Sporty = { w = { street = 1, estate = 3 }, top = { rgb(30, 30, 35), rgb(200, 40, 40), rgb(40, 80, 160) }, stripe = true, bottom = { rgb(30, 30, 35), rgb(40, 50, 90) }, shoes = { rgb(240, 240, 240) }, extras = { "Cap" }, speed = { 4.5, 6 } },
	Dungarees = { w = { street = 1, estate = 2 }, top = BRIGHT, sleeves = "short", bib = true, bottom = { rgb(60, 82, 125), rgb(170, 150, 110) }, shoes = SHOES, speed = { 4, 5 } },
	-- staff (never picked at random: weight 0; TownLife asks for them by name)
	Busker = { w = { street = 0, estate = 0 }, top = { rgb(120, 60, 40), rgb(60, 90, 70) }, coat = true, bottom = JEANS, shoes = { rgb(60, 40, 30) }, extras = { "Beanie", "Scarf" }, speed = { 4, 5 } },
	Cashier = { w = { street = 0, estate = 0 }, top = { rgb(50, 140, 80) }, sleeves = "short", bottom = { rgb(40, 42, 50) }, shoes = { rgb(25, 25, 28) }, speed = { 4, 5 } },
	Barista = { w = { street = 0, estate = 0 }, top = { rgb(240, 236, 228) }, bib = true, bottom = { rgb(60, 45, 35) }, shoes = { rgb(25, 25, 28) }, speed = { 4, 5 } },
	BurgerCrew = { w = { street = 0, estate = 0 }, top = { rgb(200, 40, 35) }, sleeves = "short", bottom = { rgb(40, 42, 50) }, shoes = { rgb(25, 25, 28) }, extras = { "Cap" }, speed = { 4, 5 } },
	Attendant = { w = { street = 0, estate = 0 }, top = { rgb(30, 135, 80) }, sleeves = "short", stripe = true, bottom = { rgb(40, 42, 50) }, shoes = { rgb(25, 25, 28) }, extras = { "Cap" }, speed = { 6, 7 } },
}
O.PRESETS = PRESETS

local function pick(rng, t) return t[rng:NextInteger(1, #t)] end

local function weighted(rng, area)
	local total = 0
	for _, p in PRESETS do total += p.w[area] or 1 end
	local r = rng:NextNumber() * total
	for name, p in PRESETS do
		r -= p.w[area] or 1
		if r <= 0 then return name, p end
	end
	return "Tee", PRESETS.Tee
end

local function newPart(model, name, size, colour, mat, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = colour
	p.Material = mat or SMOOTH
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.CastShadow = false
	p.Parent = model
	return p
end
-- a part fixed to `to`, placed at to.CFrame * offset
local function stick(model, to, name, size, offset, colour, mat, shape)
	local p = newPart(model, name, size, colour, mat, shape)
	p.CFrame = to.CFrame * offset
	local w = Instance.new("WeldConstraint"); w.Part0 = to; w.Part1 = p; w.Parent = p
	return p
end

function O.build(folder, cf, area, forceKind)
	local rng = Random.new()
	area = area or "estate"
	local kind, pre
	if forceKind and PRESETS[forceKind] then kind, pre = forceKind, PRESETS[forceKind] else kind, pre = weighted(rng, area) end
	local k = rng:NextNumber(0.88, 1.06) -- height
	local wide = rng:NextNumber(0.95, 1.1) -- build
	local skin = pick(rng, SKIN)
	local top = pick(rng, pre.top)
	local bottom = pre.matchBottom and top or pick(rng, pre.bottom)
	local shoes = pick(rng, pre.shoes)

	local m = Instance.new("Model")
	m.Name = "Person"
	m:SetAttribute("Outfit", kind)
	local root = newPart(m, "Root", V(2, 2, 1), Color3.new())
	root.Transparency = 1
	root.Anchored = true
	root.CFrame = cf
	m.PrimaryPart = root
	-- feet stay on the pavement whatever the height: torso centre 3k above the ground, root is 3 above
	local torso = newPart(m, "Torso", V(2 * wide, 2, 1) * k, top, (pre.coat or pre.hood) and FABRIC or SMOOTH)
	torso.CFrame = cf * CFrame.new(0, 3 * k - 3, 0)
	local tw = Instance.new("WeldConstraint"); tw.Part0 = root; tw.Part1 = torso; tw.Parent = torso
	local head = stick(m, torso, "Head", V(1.2, 1.2, 1.2) * k, CFrame.new(0, 1.62 * k, 0), skin)
	local face = Instance.new("Decal"); face.Name = "face"; face.Texture = "rbxasset://textures/face.png"; face.Face = Enum.NormalId.Front; face.Parent = head
	stick(m, torso, "Neck", V(0.55, 0.15, 0.55) * k, CFrame.new(0, 1.05 * k, 0), skin)

	-- top details
	if pre.under then
		stick(m, torso, "ShirtFront", V(0.6, 1.2, 0.05) * k, CFrame.new(0, 0.4 * k, -0.51 * k), pick(rng, pre.under))
		if pre.tie then stick(m, torso, "Tie", V(0.22, 1.0, 0.05) * k, CFrame.new(0, 0.35 * k, -0.54 * k), pick(rng, pre.tie)) end
	end
	if pre.vest then
		local vc = pick(rng, pre.vest)
		stick(m, torso, "Vest", V(2.06 * wide, 1.7, 1.06) * k, CFrame.new(0, 0.1 * k, 0), vc, Enum.Material.Neon).Transparency = 0.15
		stick(m, torso, "VestStripe", V(2.1 * wide, 0.15, 1.1) * k, CFrame.new(0, -0.3 * k, 0), rgb(220, 220, 220))
	end
	if pre.hood then stick(m, torso, "Hood", V(1.3, 0.5, 0.45) * k, CFrame.new(0, 0.95 * k, 0.45 * k), top, FABRIC) end
	if pre.coat then stick(m, torso, "CoatHem", V(2.06 * wide, 0.5, 1.06) * k, CFrame.new(0, -1.1 * k, 0), top, FABRIC) end
	if pre.stripe then
		for _, sx in { -1, 1 } do stick(m, torso, "Stripe", V(0.08, 2.02, 1.02) * k, CFrame.new(sx * (wide - 0.04) * k, 0, 0), rgb(240, 240, 240)) end
	end
	if pre.bib then
		stick(m, torso, "Bib", V(1.2, 1.0, 0.06) * k, CFrame.new(0, -0.45 * k, -0.52 * k), bottom)
		for _, sx in { -1, 1 } do stick(m, torso, "Strap", V(0.2, 1.0, 0.06) * k, CFrame.new(sx * 0.45 * k, 0.5 * k, -0.52 * k), bottom) end
	end

	-- hair
	local hairC = pre.hairColours and pick(rng, pre.hairColours) or pick(rng, HAIR)
	local style = rng:NextInteger(1, 6)
	local hatOn = false
	for _, e in pre.extras or {} do if e == "HardHat" or e == "SunHat" or e == "FlatCap" or e == "Beanie" or e == "Cap" or e == "ChefHat" then hatOn = true end end
	if style ~= 6 or hatOn then -- 6 = bald / shaved
		stick(m, head, "Hair", V(1.26, 0.38, 1.26) * k, CFrame.new(0, 0.48 * k, 0.03 * k), hairC)
		if style == 2 then stick(m, head, "HairLong", V(1.26, 1.1, 0.35) * k, CFrame.new(0, -0.05 * k, 0.48 * k), hairC) end
		if style == 3 then stick(m, head, "Bun", V(0.5, 0.5, 0.5) * k, CFrame.new(0, 0.55 * k, 0.55 * k), hairC, SMOOTH, Enum.PartType.Ball) end
		if style == 4 then stick(m, head, "Ponytail", V(0.3, 0.9, 0.3) * k, CFrame.new(0, 0.05 * k, 0.72 * k), hairC) end
		if style == 5 then stick(m, head, "Fringe", V(1.26, 0.25, 0.12) * k, CFrame.new(0, 0.3 * k, -0.6 * k), hairC) end
	end

	-- limbs (Motor6D so each player's computer can swing them)
	local function limb(name, colour, jointOffset, mat)
		local l = newPart(m, name, V(1, 2, 1) * k, colour, mat)
		l.CFrame = torso.CFrame * CFrame.new(jointOffset) * CFrame.new(0, -1 * k, 0)
		local mo = Instance.new("Motor6D")
		mo.Name = name .. "Joint"
		mo.Part0 = torso
		mo.Part1 = l
		mo.C0 = CFrame.new(jointOffset)
		mo.C1 = CFrame.new(0, 1 * k, 0)
		mo.Parent = torso
		return l
	end
	local shortSleeve = pre.sleeves == "short"
	local armColour = shortSleeve and skin or top
	local ax = (wide + 0.5) * k
	local la = limb("LeftArm", armColour, V(-ax, 1 * k, 0), pre.coat and FABRIC or SMOOTH)
	local ra = limb("RightArm", armColour, V(ax, 1 * k, 0), pre.coat and FABRIC or SMOOTH)
	for _, a in { la, ra } do
		if shortSleeve then stick(m, a, "Sleeve", V(1.04, 0.7, 1.04) * k, CFrame.new(0, 0.66 * k, 0), top)
		else stick(m, a, "Hand", V(0.9, 0.45, 0.9) * k, CFrame.new(0, -0.8 * k, 0), skin) end
	end
	local shorts = pre.legs == "shorts"
	local ll = limb("LeftLeg", shorts and skin or bottom, V(-0.5 * wide * k, -1 * k, 0))
	local rl = limb("RightLeg", shorts and skin or bottom, V(0.5 * wide * k, -1 * k, 0))
	for _, l in { ll, rl } do
		if shorts then stick(m, l, "Shorts", V(1.04, 0.85, 1.04) * k, CFrame.new(0, 0.58 * k, 0), bottom) end
		stick(m, l, "Shoe", V(1.02, 0.32, 1.25) * k, CFrame.new(0, -0.86 * k, -0.12 * k), shoes)
	end
	if pre.legs == "skirt" then
		stick(m, torso, "Skirt", V(2.15 * wide, 1.0, 1.25) * k, CFrame.new(0, -1.4 * k, 0), bottom, FABRIC)
		ll.Color, rl.Color = skin, skin
	end

	-- extras
	local function extra(e)
		if e == "Briefcase" then stick(m, la, "Briefcase", V(0.3, 1.0, 1.4) * k, CFrame.new(-0.15 * k, -1.35 * k, 0), rgb(55, 35, 25))
		elseif e == "Backpack" then stick(m, torso, "Backpack", V(1.5, 1.6, 0.6) * k, CFrame.new(0, 0.1 * k, 0.8 * k), pick(rng, BRIGHT), FABRIC)
		elseif e == "ShoppingBag" then stick(m, ra, "ShoppingBag", V(0.5, 1.0, 1.1) * k, CFrame.new(0.2 * k, -1.4 * k, 0), pick(rng, { rgb(240, 240, 235), rgb(60, 140, 70), rgb(230, 120, 40) }))
		elseif e == "Handbag" then stick(m, la, "Handbag", V(0.35, 0.7, 0.9) * k, CFrame.new(-0.1 * k, -0.6 * k, 0), pick(rng, { rgb(120, 50, 40), rgb(30, 30, 30), rgb(200, 170, 120) }))
		elseif e == "Satchel" then stick(m, torso, "Satchel", V(0.4, 1.0, 1.0) * k, CFrame.new(-(wide + 0.15) * k, -0.6 * k, 0), rgb(60, 60, 70))
		elseif e == "HardHat" then stick(m, head, "HardHat", V(1.4, 0.45, 1.5) * k, CFrame.new(0, 0.75 * k, 0), rgb(250, 200, 20))
		elseif e == "SunHat" then stick(m, head, "SunHat", V(0.15, 2.0, 2.0) * k, CFrame.new(0, 0.62 * k, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(230, 210, 160), SMOOTH, Enum.PartType.Cylinder)
		elseif e == "FlatCap" then stick(m, head, "FlatCap", V(1.3, 0.25, 1.5) * k, CFrame.new(0, 0.66 * k, -0.08 * k), rgb(110, 95, 75), FABRIC)
		elseif e == "Beanie" then stick(m, head, "Beanie", V(1.3, 0.55, 1.3) * k, CFrame.new(0, 0.6 * k, 0), pick(rng, BRIGHT), FABRIC)
		elseif e == "Cap" then
			local cc = pick(rng, BRIGHT)
			stick(m, head, "Cap", V(1.3, 0.35, 1.3) * k, CFrame.new(0, 0.65 * k, 0), cc)
			stick(m, head, "Peak", V(1.1, 0.08, 0.6) * k, CFrame.new(0, 0.5 * k, -0.85 * k), cc)
		elseif e == "ChefHat" then stick(m, head, "ChefHat", V(1.1, 0.9, 1.1) * k, CFrame.new(0, 0.95 * k, 0), rgb(250, 250, 250))
		elseif e == "Headband" then stick(m, head, "Headband", V(1.28, 0.18, 1.28) * k, CFrame.new(0, 0.3 * k, 0), pick(rng, BRIGHT))
		elseif e == "Scarf" then stick(m, torso, "Scarf", V(1.3, 0.35, 1.2) * k, CFrame.new(0, 1.05 * k, 0), pick(rng, BRIGHT), FABRIC)
		elseif e == "Headphones" then
			stick(m, head, "Headphones", V(1.36, 0.12, 0.25) * k, CFrame.new(0, 0.65 * k, 0), rgb(30, 30, 35))
			for _, sx in { -1, 1 } do stick(m, head, "EarCup", V(0.15, 0.45, 0.45) * k, CFrame.new(sx * 0.66 * k, 0.1 * k, 0), rgb(30, 30, 35)) end
		elseif e == "Stick" then stick(m, ra, "WalkingStick", V(0.15, 2.6, 0.15) * k, CFrame.new(0, -1.9 * k, -0.25 * k), rgb(80, 55, 35))
		end
	end
	for _, e in pre.extras or {} do extra(e) end
	if rng:NextNumber() < 0.18 then -- glasses
		stick(m, head, "Glasses", V(1.0, 0.2, 0.05) * k, CFrame.new(0, 0.12 * k, -0.62 * k), pick(rng, { rgb(20, 20, 20), rgb(120, 80, 40) }))
	end
	local pose = pre.pose
	if pose == "Phone" then stick(m, ra, "Phone", V(0.45, 0.08, 0.75) * k, CFrame.new(0, -1.05 * k, -0.2 * k), rgb(25, 25, 30)) end
	if pose then m:SetAttribute("Pose", pose) end
	if pre.run then m:SetAttribute("Run", true) end
	m:SetAttribute("Walk", 0)
	m.Parent = folder
	return m, root, { speed = rng:NextNumber(pre.speed[1], pre.speed[2]), pose = pose, kind = kind }
end

-- busy streets (shops, offices, supermarket) vs quiet estates
local busy = {}
function O.areaAt(pos)
	if #busy == 0 then
		local town = workspace:FindFirstChild("Town")
		for _, n in { "Shops", "OtherBuildings" } do
			local f = town and town:FindFirstChild(n)
			if f then for _, m in f:GetChildren() do
				if m:IsA("Model") and not m.Name:match("^Warehouse") then
					local ok, p = pcall(function() return m:GetPivot().Position end)
					if ok then table.insert(busy, p) end
				end
			end end
		end
		if #busy == 0 then busy = { V(1e9, 0, 1e9) } end
	end
	for _, p in busy do
		if (V(p.X, 0, p.Z) - V(pos.X, 0, pos.Z)).Magnitude < 70 then return "street" end
	end
	return "estate"
end

return O
