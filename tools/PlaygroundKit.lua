-- PlaygroundKit (24 Nov 2026, creator: "make the playgrounds more interactive and actually more playable").
-- Builds a set of working play equipment on a playground's SoftFloor (30 x 24), replacing the old static pieces
-- (moved to ServerStorage.PlaygroundBackup_24Nov). The equipment is made to work by
-- ServerScriptService.PlaygroundServer and StarterPlayerScripts.PlaygroundClient (tags PG_*).
--   K.build(playground)  -> report      K.all() -> builds all 5 (the 4 estates + Ashfell)
-- Layout on the floor (x across 30, z across 24, from the floor's centre):
--   swings (-7, -6)   slide tower (6, -6) -> slide to +x   roundabout (-9, 5)   trampoline (0, 6)
--   see-saw (10, 0)   2 spring riders (6, 8) and (11, 8)
local K = {}
local CS = game:GetService("CollectionService")

local BLUE = Color3.fromRGB(40, 90, 200)
local RED = Color3.fromRGB(220, 60, 50)
local YELLOW = Color3.fromRGB(250, 200, 40)
local GREEN = Color3.fromRGB(60, 170, 80)
local WOOD = Color3.fromRGB(140, 95, 60)
local STEEL = Color3.fromRGB(170, 175, 185)
local DARK = Color3.fromRGB(35, 35, 40)

local OLD = { Merged = true, SwingSeat = true, Spinner = true, Platform = true, Roof = true }

function K.build(pg)
	local floor = pg:FindFirstChild("SoftFloor")
	if not floor then return pg:GetFullName() .. ": no SoftFloor" end
	-- move the old static pieces to a backup (benches, the floor and its edge stay)
	local bk = game.ServerStorage:FindFirstChild("PlaygroundBackup_24Nov") or Instance.new("Folder")
	bk.Name = "PlaygroundBackup_24Nov"
	bk.Parent = game.ServerStorage
	local holder = Instance.new("Folder")
	holder.Name = pg:GetFullName():gsub("%.", "_")
	holder.Parent = bk
	for _, c in pg:GetChildren() do if OLD[c.Name] then c.Parent = holder end end
	local old = pg:FindFirstChild("Kit")
	if old then old:Destroy() end

	local kit = Instance.new("Model")
	kit.Name = "Kit"
	local F = floor.CFrame * CFrame.new(0, floor.Size.Y / 2, 0) -- floor top, floor axes
	local count = 0
	local function P(name, size, lcf, color, props, parent, class)
		local p = Instance.new(class or "Part")
		p.Name = name
		p.Size = size
		p.CFrame = F * lcf
		p.Color = color or STEEL
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		for k, v in props or {} do p[k] = v end
		p.Parent = parent or kit
		count += 1
		return p
	end
	-- a cylinder whose length runs along the local Y of lcf
	local function cylinder(name, dia, len, lcf, color, props, parent)
		local p = P(name, Vector3.new(len, dia, dia), lcf * CFrame.Angles(0, 0, math.rad(90)), color, props, parent)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local function weld(a, b)
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = a, b
		w.Parent = a
	end

	---------------------------------------------------------------- swings
	do
		local m = Instance.new("Model") m.Name = "Swings" m.Parent = kit
		local ox, oz, H = -7, -6, 8
		for _, sx in { -5, 5 } do
			for _, sz in { -1, 1 } do
				local len = math.sqrt(H * H + 2.4 * 2.4)
				local ang = math.atan2(2.4, H)
				P("Leg", Vector3.new(0.5, len, 0.5), CFrame.new(ox + sx, H / 2, oz + sz * 1.2) * CFrame.Angles(-sz * ang, 0, 0), BLUE, { Material = Enum.Material.Metal }, m)
			end
		end
		local bar = P("TopBar", Vector3.new(10.6, 0.5, 0.5), CFrame.new(ox, H, oz), BLUE, { Material = Enum.Material.Metal }, m)
		for i, sx in { -2.5, 2.5 } do
			local sw = Instance.new("Model") sw.Name = "Swing" .. i sw.Parent = m
			local seat = P("SwingSeat", Vector3.new(2, 0.3, 1.2), CFrame.new(ox + sx, 2.2, oz), DARK, { Anchored = false, Material = Enum.Material.Rubber, CustomPhysicalProperties = PhysicalProperties.new(2, 0.6, 0) }, sw, "Seat")
			for _, cx in { -0.85, 0.85 } do
				local ch = P("Chain", Vector3.new(0.12, H - 2.35, 0.12), CFrame.new(ox + sx + cx, (H + 2.35) / 2, oz), STEEL, { Anchored = false, CanCollide = false, Massless = true, Material = Enum.Material.Metal }, sw)
				weld(ch, seat)
			end
			local a0 = Instance.new("Attachment") a0.Name = "HingeTop" a0.Position = Vector3.new(sx, 0, 0) a0.Parent = bar
			local a1 = Instance.new("Attachment") a1.Name = "HingeSeat" a1.Position = Vector3.new(0, H - 2.2, 0) a1.Parent = seat
			local h = Instance.new("HingeConstraint")
			h.Attachment0, h.Attachment1 = a0, a1
			h.LimitsEnabled = true h.UpperAngle = 80 h.LowerAngle = -80
			h.ActuatorType = Enum.ActuatorType.Motor h.MotorMaxTorque = 3000 h.AngularVelocity = 0 -- the server's brake when nobody's on it
			h.Parent = seat
			CS:AddTag(seat, "PG_SwingSeat")
		end
	end

	---------------------------------------------------------------- slide tower
	do
		local m = Instance.new("Model") m.Name = "SlideTower" m.Parent = kit
		local tx, tz, PH = 6, -6, 5
		for _, cx in { -1.8, 1.8 } do for _, cz in { -1.8, 1.8 } do
			P("Post", Vector3.new(0.6, 9, 0.6), CFrame.new(tx + cx, 4.5, tz + cz), WOOD, { Material = Enum.Material.Wood }, m)
		end end
		P("Platform", Vector3.new(4.2, 0.4, 4.2), CFrame.new(tx, PH, tz), WOOD, { Material = Enum.Material.WoodPlanks }, m)
		P("Roof", Vector3.new(4.8, 0.4, 4.8), CFrame.new(tx, 9.1, tz), RED, nil, m)
		-- side rails (the ladder side -x and the slide side +x stay open)
		for _, cz in { -1.9, 1.9 } do P("Rail", Vector3.new(4, 0.25, 0.25), CFrame.new(tx, PH + 2, tz + cz), YELLOW, nil, m) end
		-- ladder up the -x side, with an invisible truss so everyone can climb it (phones too)
		for _, cz in { -0.8, 0.8 } do P("LadderRail", Vector3.new(0.25, PH + 1, 0.25), CFrame.new(tx - 2.3, (PH + 1) / 2, tz + cz), YELLOW, nil, m) end
		for r = 1, 5 do P("Rung", Vector3.new(0.2, 0.2, 1.6), CFrame.new(tx - 2.3, r * 0.95, tz), YELLOW, nil, m) end
		P("ClimbTruss", Vector3.new(2, 6, 2), CFrame.new(tx - 3.0, 3, tz), YELLOW, { Transparency = 1 }, m, "TrussPart")
		-- the slide: from the platform edge (+x) down to the floor
		local x0, y0, x1, y1 = tx + 2.1, PH + 0.1, 14.2, 0.7
		local dx, dy = x1 - x0, y1 - y0
		local L = math.sqrt(dx * dx + dy * dy)
		local ang = math.atan2(dy, dx)
		local mid = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, tz) * CFrame.Angles(0, 0, ang)
		local chute = P("SlideChute", Vector3.new(L, 0.3, 2.6), mid, RED, { CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0, 100, 1) }, m)
		for _, cz in { -1.4, 1.4 } do P("SlideSide", Vector3.new(L, 0.9, 0.2), mid * CFrame.new(0, 0.45, cz), RED, nil, m) end
		P("SlideRunout", Vector3.new(1, 0.3, 2.6), CFrame.new(x1 + 0.4, y1 - 0.05, tz), RED, nil, m)
		chute:SetAttribute("Top", F * Vector3.new(x0 - 0.3, y0 + 2.2, tz))
		chute:SetAttribute("Bottom", F * Vector3.new(x1 + 1.5, y1 + 2.3, tz))
		CS:AddTag(chute, "PG_Slide")
		local pr = Instance.new("ProximityPrompt")
		pr.Name = "SlidePrompt" pr.ActionText = "Slide down" pr.ObjectText = "Slide"
		pr.MaxActivationDistance = 7 pr.RequiresLineOfSight = false pr.HoldDuration = 0
		local pa = Instance.new("Attachment") pa.Name = "PromptSpot" pa.Position = Vector3.new(-L / 2 + 0.5, 1.5, 0) pa.Parent = chute
		pr.Parent = pa
	end

	---------------------------------------------------------------- roundabout
	do
		local m = Instance.new("Model") m.Name = "Roundabout" m.Parent = kit
		local rx, rz = -9, 5
		local hub = cylinder("Hub", 1.4, 0.6, CFrame.new(rx, 0.3, rz), DARK, nil, m)
		local disc = cylinder("Disc", 7, 0.4, CFrame.new(rx, 0.8, rz), YELLOW, { Anchored = false, CustomPhysicalProperties = PhysicalProperties.new(4, 0.9, 0) }, m)
		for k = 0, 3 do
			local a = k * math.pi / 2
			local c = CFrame.new(rx, 0, rz) * CFrame.Angles(0, a, 0)
			local post = P("HandlePost", Vector3.new(0.25, 2.2, 0.25), c * CFrame.new(0, 2.1, -2.6), GREEN, { Anchored = false, Massless = true, Material = Enum.Material.Metal }, m)
			local rail = P("HandleBar", Vector3.new(0.25, 0.25, 2.6), c * CFrame.new(0, 3.2, -1.4), GREEN, { Anchored = false, Massless = true, Material = Enum.Material.Metal }, m)
			weld(post, disc) weld(rail, disc)
		end
		local cap = cylinder("Cap", 0.8, 2.6, CFrame.new(rx, 2.1, rz), GREEN, { Anchored = false, Massless = true, Material = Enum.Material.Metal }, m)
		weld(cap, disc)
		-- spin axis straight up
		local a0 = Instance.new("Attachment") a0.Name = "Spin" a0.CFrame = CFrame.new(0, 0, 0) a0.Parent = hub
		local a1 = Instance.new("Attachment") a1.Name = "Spin" a1.CFrame = CFrame.new(-0.5, 0, 0) a1.Parent = disc
		local h = Instance.new("HingeConstraint")
		h.Attachment0, h.Attachment1 = a0, a1
		h.ActuatorType = Enum.ActuatorType.Motor h.MotorMaxTorque = 200000 h.AngularVelocity = 0
		h.Parent = disc
		CS:AddTag(disc, "PG_Roundabout")
		local pr = Instance.new("ProximityPrompt")
		pr.Name = "SpinPrompt" pr.ActionText = "Spin it!" pr.ObjectText = "Roundabout"
		pr.MaxActivationDistance = 9 pr.RequiresLineOfSight = false
		pr.Parent = hub
	end

	---------------------------------------------------------------- trampoline
	do
		local m = Instance.new("Model") m.Name = "Trampoline" m.Parent = kit
		local x, z = 0, 6
		cylinder("Frame", 7, 0.9, CFrame.new(x, 0.45, z), DARK, { Material = Enum.Material.Metal }, m)
		local mat = cylinder("Mat", 6.2, 0.2, CFrame.new(x, 1.0, z), BLUE, { Material = Enum.Material.Fabric }, m)
		CS:AddTag(mat, "PG_Trampoline")
		for k = 0, 7 do
			local a = k * math.pi / 4
			P("Pad", Vector3.new(0.9, 0.25, 0.5), CFrame.new(x, 0.95, z) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -3.25), RED, nil, m)
		end
	end

	---------------------------------------------------------------- see-saw
	do
		local m = Instance.new("Model") m.Name = "SeeSaw" m.Parent = kit
		local x, z = 10, 0
		P("Pivot", Vector3.new(0.8, 1.2, 1.6), CFrame.new(x, 0.6, z), DARK, { Material = Enum.Material.Metal }, m)
		local arm = Instance.new("Model") arm.Name = "Arm" arm.Parent = m
		local beam = P("Beam", Vector3.new(9, 0.3, 0.9), CFrame.new(x, 1.35, z), GREEN, nil, arm)
		for _, sx in { -4, 4 } do
			P("SeeSawSeat", Vector3.new(1.4, 0.3, 1.2), CFrame.new(x + sx, 1.65, z), RED, nil, arm, "Seat")
			P("Grip", Vector3.new(0.2, 1.2, 0.9), CFrame.new(x + sx - math.sign(sx) * 1.0, 2.1, z), YELLOW, nil, arm)
		end
		arm.PrimaryPart = beam
		beam:SetAttribute("PivotAt", F * Vector3.new(x, 1.2, z))
		CS:AddTag(arm, "PG_SeeSaw")
	end

	---------------------------------------------------------------- spring riders
	for i, pos in { { 6, 8, RED }, { 11, 8, YELLOW } } do
		local m = Instance.new("Model") m.Name = "SpringRider" .. i m.Parent = kit
		local x, z, col = pos[1], pos[2], pos[3]
		P("Base", Vector3.new(1.4, 0.2, 1.4), CFrame.new(x, 0.1, z), DARK, nil, m)
		local body = Instance.new("Model") body.Name = "Body" body.Parent = m
		local spring = cylinder("Spring", 0.6, 1.4, CFrame.new(x, 0.9, z), STEEL, { Material = Enum.Material.Metal }, body)
		local torso = P("Torso", Vector3.new(1.0, 0.9, 2.4), CFrame.new(x, 2.0, z), col, nil, body)
		P("Head", Vector3.new(0.9, 1.0, 0.9), CFrame.new(x, 2.8, z - 1.2), col, nil, body)
		P("Ear", Vector3.new(0.2, 0.4, 0.2), CFrame.new(x - 0.25, 3.45, z - 1.2), col, nil, body)
		P("Ear", Vector3.new(0.2, 0.4, 0.2), CFrame.new(x + 0.25, 3.45, z - 1.2), col, nil, body)
		P("Handle", Vector3.new(1.4, 0.2, 0.2), CFrame.new(x, 2.9, z - 0.7), DARK, nil, body)
		P("RiderSeat", Vector3.new(1.0, 0.2, 1.0), CFrame.new(x, 2.55, z + 0.2), DARK, nil, body, "Seat")
		body.PrimaryPart = spring
		spring:SetAttribute("PivotAt", F * Vector3.new(x, 0.2, z))
		CS:AddTag(body, "PG_SpringRider")
	end

	kit.Parent = pg
	return string.format("%s: %d parts", pg.Parent.Parent.Name, count)
end

function K.all()
	local out = {}
	for _, pg in { workspace.Town.NorthWestEstate.Extras.Playground, workspace.Town.MeadowEstate.Extras.Playground, workspace.Town.WillowbrookEstate.Extras.Playground, workspace.Town.SwallowEstate.Extras.Playground, workspace.Town.Ashfell.Street.Playground } do
		table.insert(out, K.build(pg))
	end
	return table.concat(out, "\n")
end

return K
