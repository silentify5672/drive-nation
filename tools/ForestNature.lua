-- Places Timberline Forest trees and plants from ForestPlan. Studio only (Luau).
local N = {}
local G, P
local CS = game:GetService("CollectionService")
local T = workspace.Terrain
local BLOCK = 256

-- type -> template name, size at scale 1 (x, y, z), sink (fraction of height), collider {height, diameter} or nil, small (decoration)
N.TYPES = {
	[1] = {name = "Pine", size = Vector3.new(28.8, 39.2, 28.4), sink = 0.025, col = {14, 2.6}},
	[2] = {name = "Spruce", size = Vector3.new(22.8, 44.7, 22.8), sink = 0.02, col = {12, 2.2}},
	[3] = {name = "Oak", size = Vector3.new(30, 33.9, 29.8), sink = 0.03, col = {12, 5.0}},
	[4] = {name = "Birch", size = Vector3.new(20, 31.1, 20), sink = 0.03, col = {14, 1.6}},
	[5] = {name = "DeadTree", size = Vector3.new(22.4, 24.6, 21.1), sink = 0.04, col = {12, 2.6}},
	[6] = {name = "Bush", size = Vector3.new(6.6, 5.75, 6.6), sink = 0.15, small = true},
	[7] = {name = "Fern", size = Vector3.new(4.3, 3.9, 4.4), sink = 0.1, small = true},
	[8] = {name = "Rock", size = Vector3.new(8.9, 5.9, 9.0), sink = 0.25, solid = "Hull"},
	[9] = {name = "Log", size = Vector3.new(2.9, 2.7, 15), sink = 0.3, solid = "Box"},
	[10] = {name = "Stump", size = Vector3.new(3.5, 4.2, 3.5), sink = 0.2, solid = "Box"},
	[11] = {name = "Reeds", size = Vector3.new(4.7, 6.1, 4.8), sink = 0.12, small = true},
	[12] = {name = "Flowers", size = Vector3.new(4.2, 1.6, 3.9), sink = 0.15, small = true},
	[13] = {name = "TallPine", size = Vector3.new(23.8, 43.0, 24.0), sink = 0.02, col = {16, 3.0}},
	[14] = {name = "YoungFir", size = Vector3.new(10, 12.4, 10), sink = 0.04, col = {6, 1.4}},
	[15] = {name = "Maple", size = Vector3.new(22.7, 30, 21.4), sink = 0.03, col = {12, 2.6}},
	[16] = {name = "Willow", size = Vector3.new(23.5, 28, 23.8), sink = 0.03, col = {10, 3.6}},
	[17] = {name = "Poplar", size = Vector3.new(21.6, 36.2, 21.6), sink = 0.03, col = {12, 2.0}},
	[18] = {name = "BigOak", size = Vector3.new(42.8, 40, 42.1), sink = 0.03, col = {14, 7.0}},
	[19] = {name = "Aspen", size = Vector3.new(9.1, 30, 9.7), sink = 0.03, col = {14, 1.4}},
	[20] = {name = "Sapling", size = Vector3.new(10.8, 8.8, 1.1), sink = 0.05, small = true},
	[21] = {name = "BerryBush", size = Vector3.new(6.2, 4.8, 5.9), sink = 0.15, small = true},
	[22] = {name = "FlowerBush", size = Vector3.new(6.1, 6.0, 5.9), sink = 0.15, small = true},
	[23] = {name = "Juniper", size = Vector3.new(7.5, 4.5, 8.0), sink = 0.15, small = true},
	[24] = {name = "GrassTuft", size = Vector3.new(3.8, 3.6, 3.5), sink = 0.1, small = true},
	[25] = {name = "Mushrooms", size = Vector3.new(2.4, 2.2, 2.1), sink = 0.1, small = true},
}

-- darker, greener look (multiplies the mesh's own colours); maple, dead tree and flowering bush keep theirs
local DG = Color3.fromRGB(105, 150, 100)
N.TINT = {
	Pine = DG, TallPine = DG, Oak = DG, BigOak = Color3.fromRGB(95, 140, 90), Willow = Color3.fromRGB(110, 150, 100),
	Spruce = Color3.fromRGB(110, 170, 95), YoungFir = Color3.fromRGB(110, 170, 95), Poplar = Color3.fromRGB(100, 150, 95),
	Birch = Color3.fromRGB(120, 165, 100), Aspen = Color3.fromRGB(125, 165, 105), Sapling = Color3.fromRGB(110, 160, 100),
	Bush = Color3.fromRGB(120, 160, 110), BerryBush = Color3.fromRGB(125, 155, 115), Juniper = Color3.fromRGB(110, 170, 95),
	Fern = Color3.fromRGB(120, 160, 110), GrassTuft = Color3.fromRGB(140, 170, 120),
	Log = Color3.fromRGB(165, 128, 98), Rock = Color3.fromRGB(150, 146, 136), DeadTree = Color3.fromRGB(112, 98, 84), Maple = Color3.fromRGB(120, 92, 78), FlowerBush = Color3.fromRGB(150, 140, 125),
}

function N.setup(g, p)
	G, P = g, p
	local A = game.ServerStorage.ForestAssets
	for t, d in pairs(N.TYPES) do
		local tp = A:FindFirstChild(d.name)
		assert(tp, "missing asset " .. d.name)
		tp.Anchored = true
		tp.CanTouch = false
		if d.solid then
			tp.CanCollide = true
			tp.CanQuery = true
			tp.CollisionFidelity = Enum.CollisionFidelity[d.solid]
		else
			tp.CanCollide = false
			tp.CanQuery = false
		end
		tp.CastShadow = not d.small
		tp.Massless = true
		local old = tp:FindFirstChildOfClass("SurfaceAppearance")
		if old then old:Destroy() end
		if N.TINT[d.name] then
			local sa = Instance.new("SurfaceAppearance")
			sa.ColorMap = tp.TextureID
			sa.Color = N.TINT[d.name]
			sa.Parent = tp
		end
		d.tp = tp
	end
end

local function root()
	local r = workspace:FindFirstChild("Timberline")
	if not r then r = Instance.new("Folder") r.Name = "Timberline" r.Parent = workspace end
	local n = r:FindFirstChild("Nature")
	if not n then n = Instance.new("Folder") n.Name = "Nature" n.Parent = r end
	return n
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = {T}
rp.IgnoreWater = false

function N.block(bx, bz)
	local x0, z0 = bx * BLOCK, bz * BLOCK
	local items = {}
	P.box(G, x0, x0 + BLOCK, z0, z0 + BLOCK, function(t, x, z, s, r, tl)
		items[#items + 1] = {t, x, z, s, r, tl}
	end)
	if #items == 0 then return 0, 0 end
	local nat = root()
	local name = bx .. "_" .. bz
	local old = nat:FindFirstChild(name)
	if old then old:Destroy() end
	local cell = Instance.new("Folder")
	cell.Name = name
	local trees = Instance.new("Model")
	trees.Name = "Trees"
	local small = Instance.new("Model")
	small.Name = "Small"
	local nt, ns = 0, 0
	local cxm, czm = x0 + BLOCK / 2, z0 + BLOCK / 2
	for _, it in ipairs(items) do
		local t, x, z, s, ry, tl = it[1], it[2], it[3], it[4], it[5], it[6]
		local d = N.TYPES[t]
		local hit = workspace:Raycast(Vector3.new(x, 1000, z), Vector3.new(0, -1200, 0), rp)
		if hit and hit.Material ~= Enum.Material.Water and hit.Instance == T then
			local y = hit.Position.Y
			local sz = d.size * s
			local p = d.tp:Clone()
			p.Size = sz
			local up = sz.Y / 2 - sz.Y * d.sink
			local cf
			if t == 9 then
				local n = hit.Normal
				cf = CFrame.new(x, y + sz.Y * 0.5 - sz.Y * d.sink, z) * CFrame.Angles(0, math.rad(ry), 0) * CFrame.Angles(math.asin(math.clamp(-n.Z, -0.3, 0.3)), 0, math.asin(math.clamp(n.X, -0.3, 0.3)))
			elseif t == 8 then
				cf = CFrame.new(x, y + up, z) * CFrame.Angles(math.rad(ry * 0.13 - 23), math.rad(ry), math.rad(ry * 0.07 - 12))
			else
				cf = CFrame.new(x, y + up, z) * CFrame.Angles(math.rad(tl), math.rad(ry), math.rad(tl * 0.6))
			end
			p.CFrame = cf
			local sa = p:FindFirstChildOfClass("SurfaceAppearance")
			if sa then
				local v = 0.86 + 0.24 * (math.noise(x / 37.1, z / 41.3, 0.5) * 0.5 + 0.5)
				local c = sa.Color
				sa.Color = Color3.new(math.min(1, c.R * v), math.min(1, c.G * v), math.min(1, c.B * v))
			end
			if d.col then
				p.Parent = trees
				local c = Instance.new("Part")
				c.Name = "TreeCol"
				c.Shape = Enum.PartType.Cylinder
				c.Size = Vector3.new(d.col[1] * s, d.col[2] * s, d.col[2] * s)
				c.CFrame = CFrame.new(x, y + d.col[1] * s / 2 - 1, z) * CFrame.Angles(0, 0, math.pi / 2)
				c.Anchored = true
				c.Transparency = 1
				c.CanTouch = false
				c.CanQuery = false
				c.CastShadow = false
				c.Parent = trees
				nt += 1
			else
				p.Parent = small
				ns += 1
			end
		end
	end
	local function tag(m, view, perfView)
		m:SetAttribute("CullPos", Vector3.new(cxm, 0, czm))
		m:SetAttribute("CullRadius", BLOCK * 0.71)
		m:SetAttribute("CullView", view)
		if perfView then m:SetAttribute("PerfView", perfView) end
		CS:AddTag(m, "FarCull")
	end
	if nt > 0 then
		tag(trees, 1200, 700)
		trees.LevelOfDetail = Enum.ModelLevelOfDetail.StreamingMesh
		trees.Parent = cell
	end
	if ns > 0 then
		tag(small, 250, 150)
		small.Parent = cell
	end
	cell:SetAttribute("Trees", nt)
	cell:SetAttribute("Small", ns)
	cell.Parent = nat
	return nt, ns
end

function N.blockList()
	local L = {}
	for bx = math.floor(-8704 / BLOCK), math.floor(1792 / BLOCK) do
		for bz = math.floor(-10112 / BLOCK), math.floor(-1024 / BLOCK) do
			L[#L + 1] = {bx, bz}
		end
	end
	return L
end

function N.run(list, startAt)
	_G.FN = {done = startAt or 0, total = #list, state = "running", trees = 0, small = 0}
	task.spawn(function()
		local t0 = os.clock()
		for i = (startAt or 0) + 1, #list do
			if _G.FN.stop then _G.FN.state = "stopped" return end
			local b = list[i]
			local ok, a, c = pcall(N.block, b[1], b[2])
			if not ok then _G.FN.state = "error" _G.FN.err = tostring(a) .. " at " .. b[1] .. "," .. b[2] return end
			_G.FN.trees += a _G.FN.small += c
			_G.FN.done = i
			_G.FN.secs = os.clock() - t0
			task.wait()
		end
		_G.FN.state = "done"
	end)
end

return N
