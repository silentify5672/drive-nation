-- NatureKit: nicer trees and bushes (developer tool used by Claude).
-- Every tree is a Model with a "Trunk" part (other tools look for that), leaves don't collide (cheap physics).
-- Kinds: oak (broadleaf), pine, birch, cypress, blossom, autumn. Bushes: plain, round, flowering.
local N = {}
local V = Vector3.new
local rgb = Color3.fromRGB

local function part(name, size, cf, color, mat, parent, collide)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.CanCollide = collide == true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
-- ellipsoid (block + sphere mesh)
local function blob(name, size, cf, color, parent, mat)
	local p = part(name, size, cf, color, mat or Enum.Material.Grass, parent, false)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	p.CanTouch = false
	return p
end
local function trunk(m, pos, h, d, color)
	local t = part("Trunk", V(h, d, d), CFrame.new(pos.X, h / 2, pos.Z) * CFrame.Angles(0, 0, math.pi / 2), color, Enum.Material.Wood, m, true)
	t.Shape = Enum.PartType.Cylinder
	m.PrimaryPart = t
	return t
end
local function pick(rng, list) return list[rng:NextInteger(1, #list)] end
local function shade(c, rng, amt)
	local k = 1 + rng:NextNumber(-amt, amt)
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end
local BARK = rgb(98, 70, 46)
local GREENS = { rgb(62, 128, 58), rgb(76, 142, 62), rgb(52, 112, 54), rgb(90, 152, 70), rgb(68, 134, 76) }

local function newModel(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

---------------------------------------------------------------- trees
local KINDS = {}

-- broad oak: thick trunk, two branches, lumpy crown of several shades
function KINDS.oak(m, pos, s, rng, palette)
	local h = rng:NextNumber(5.2, 6.4) * s
	trunk(m, pos, h, 1.35 * s, shade(BARK, rng, 0.08))
	for i = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		local dir = V(math.cos(a), 0, math.sin(a))
		local base = V(pos.X, h * 0.75, pos.Z)
		local tip = base + dir * 2.6 * s + V(0, 2.2 * s, 0)
		part("Branch", V(0.5 * s, 0.5 * s, (tip - base).Magnitude), CFrame.lookAt((base + tip) / 2, tip), shade(BARK, rng, 0.08), Enum.Material.Wood, m, false)
	end
	palette = palette or GREENS
	local top = V(pos.X, h + 2 * s, pos.Z)
	blob("Leaves", V(8.4, 6.6, 8.4) * s, CFrame.new(top), pick(rng, palette), m)
	local n = rng:NextInteger(4, 5)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng:NextNumber(-0.4, 0.4)
		local r = rng:NextNumber(2.6, 3.5) * s
		local sz = rng:NextNumber(4.4, 5.8) * s
		blob("LeafBall", V(sz, sz * 0.85, sz), CFrame.new(top + V(math.cos(a) * r, rng:NextNumber(-1.2, 1.2) * s, math.sin(a) * r)), shade(pick(rng, palette), rng, 0.06), m)
	end
	blob("LeafBall", V(5, 4.2, 5) * s, CFrame.new(top + V(0, 2.6 * s, 0)), shade(pick(rng, palette), rng, 0.06), m)
end

-- pine: tall trunk, stacked tiers getting smaller, dark green
function KINDS.pine(m, pos, s, rng)
	local h = rng:NextNumber(10, 13) * s
	trunk(m, pos, h * 0.55, 0.95 * s, shade(rgb(86, 62, 42), rng, 0.08))
	local dark = { rgb(38, 88, 56), rgb(44, 96, 60), rgb(34, 80, 52) }
	local tiers = 4
	for i = 0, tiers - 1 do
		local f = i / tiers
		local d = (7.2 - 5 * f) * s
		local y = (2.6 + i * 2.15) * s
		blob("Leaves", V(d, 3.1 * s, d), CFrame.new(pos.X, y + 1.5 * s, pos.Z), shade(pick(rng, dark), rng, 0.05), m)
	end
	blob("LeafBall", V(1.8, 3, 1.8) * s, CFrame.new(pos.X, (2.6 + tiers * 2.15 + 0.8) * s, pos.Z), pick(rng, dark), m)
end

-- birch: slim pale trunk with dark marks, light airy crown
function KINDS.birch(m, pos, s, rng)
	local h = rng:NextNumber(8, 9.5) * s
	local t = trunk(m, pos, h, 0.75 * s, rgb(228, 224, 212))
	for i = 1, 3 do
		local y = rng:NextNumber(1, h - 2)
		part("Mark", V(0.25 * s, 0.4 * s, 0.4 * s), CFrame.new(pos.X, y, pos.Z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * CFrame.new(0, 0, -0.36 * s), rgb(45, 42, 40), Enum.Material.SmoothPlastic, m, false)
	end
	local light = { rgb(118, 168, 74), rgb(132, 178, 82), rgb(104, 158, 70) }
	local top = V(pos.X, h, pos.Z)
	blob("Leaves", V(5.2, 7, 5.2) * s, CFrame.new(top + V(0, 0.6 * s, 0)), pick(rng, light), m)
	for i = 1, 3 do
		local a = (i / 3) * math.pi * 2 + rng:NextNumber(-0.5, 0.5)
		blob("LeafBall", V(3.6, 4.6, 3.6) * s, CFrame.new(top + V(math.cos(a) * 1.9 * s, rng:NextNumber(-1.6, 0.6) * s, math.sin(a) * 1.9 * s)), shade(pick(rng, light), rng, 0.05), m)
	end
end

-- cypress / poplar: tall and narrow
function KINDS.cypress(m, pos, s, rng)
	trunk(m, pos, 2.4 * s, 0.8 * s, shade(BARK, rng, 0.08))
	local c = { rgb(46, 100, 56), rgb(54, 110, 60) }
	local tall = rng:NextNumber(10, 13) * s
	blob("Leaves", V(4.2 * s, tall, 4.2 * s), CFrame.new(pos.X, 1.6 * s + tall / 2, pos.Z), pick(rng, c), m)
	blob("LeafBall", V(3.2 * s, tall * 0.6, 3.2 * s), CFrame.new(pos.X + 0.6 * s, 1.6 * s + tall * 0.42, pos.Z - 0.4 * s), shade(pick(rng, c), rng, 0.08), m)
end

-- blossom: a smaller oak in pink / white
function KINDS.blossom(m, pos, s, rng)
	local pinks = { rgb(244, 174, 204), rgb(250, 196, 218), rgb(236, 150, 188), rgb(252, 230, 238) }
	KINDS.oak(m, pos, s * 0.85, rng, pinks)
end

-- autumn: oak in warm colours
function KINDS.autumn(m, pos, s, rng)
	local warm = { rgb(214, 128, 44), rgb(226, 168, 52), rgb(190, 84, 40), rgb(200, 150, 60) }
	KINDS.oak(m, pos, s, rng, warm)
end

N.KINDS = KINDS
N.WEIGHTS = {
	garden = { oak = 34, birch = 20, cypress = 14, blossom = 14, pine = 8, autumn = 10 },
	park = { oak = 40, blossom = 18, birch = 18, pine = 12, autumn = 12 },
	country = { oak = 42, pine = 36, birch = 12, autumn = 10 },
	river = { oak = 38, birch = 30, cypress = 12, pine = 12, autumn = 8 },
	site = { oak = 45, birch = 25, cypress = 15, pine = 15 },
}
function N.pickKind(rng, place)
	local w = N.WEIGHTS[place] or N.WEIGHTS.park
	local total = 0
	for _, v in w do total += v end
	local r = rng:NextNumber(0, total)
	for k, v in w do r -= v; if r <= 0 then return k end end
	return "oak"
end

function N.tree(parent, name, pos, kind, scale, rng)
	local m = newModel(parent, name)
	KINDS[kind](m, V(pos.X, 0, pos.Z), scale or 1, rng)
	m:SetAttribute("TreeKind", kind)
	return m
end

---------------------------------------------------------------- bushes
local BUSH = { rgb(56, 118, 54), rgb(66, 130, 58), rgb(48, 104, 50), rgb(78, 140, 64), rgb(60, 122, 70) }
local FLOWERS = { rgb(236, 92, 120), rgb(250, 214, 80), rgb(245, 245, 245), rgb(186, 120, 220), rgb(250, 150, 70) }
function N.bush(parent, name, pos, rng, size)
	size = size or rng:NextNumber(0.8, 1.3)
	local m = newModel(parent, name)
	local base = pick(rng, BUSH)
	local main = blob("Bush", V(3.4, 2.4, 3) * size, CFrame.new(pos.X, 1.0 * size, pos.Z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), shade(base, rng, 0.05), m)
	main.CastShadow = false
	m.PrimaryPart = main
	local n = rng:NextInteger(1, 2)
	for i = 1, n do
		local a = rng:NextNumber(0, 6.28)
		local r = rng:NextNumber(1.1, 1.7) * size
		local sz = rng:NextNumber(1.8, 2.6) * size
		local b = blob("Bush", V(sz, sz * 0.8, sz), CFrame.new(pos.X + math.cos(a) * r, 0.75 * size, pos.Z + math.sin(a) * r), shade(base, rng, 0.08), m)
		b.CastShadow = false
	end
	if rng:NextNumber() < 0.3 then
		-- flowering: a few dots of colour on top
		local fc = pick(rng, FLOWERS)
		for i = 1, 3 do
			local a = rng:NextNumber(0, 6.28)
			local r = rng:NextNumber(0.3, 1.2) * size
			local f = part("Flower", V(0.55, 0.55, 0.55) * size, CFrame.new(pos.X + math.cos(a) * r, 1.95 * size + rng:NextNumber(-0.2, 0.15), pos.Z + math.sin(a) * r), fc, Enum.Material.SmoothPlastic, m, false)
			f.Shape = Enum.PartType.Ball
			f.CastShadow = false
			f.CanTouch = false
		end
	end
	return m
end

return N
