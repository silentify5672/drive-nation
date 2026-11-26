-- StreetFill: places houses and parked cars along curved streets (developer tool used by Claude).
-- Every spot is checked first so nothing is built on a road, pavement or another building.

local F = {}

local function ignoreList()
	local list = { workspace:FindFirstChild("Baseplate") }
	local nature = workspace.Town:FindFirstChild("Nature")
	if nature then table.insert(list, nature) end
	local sd = workspace.Town:FindFirstChild("SouthDistrict")
	local ex = sd and sd:FindFirstChild("Extras")
	if ex then table.insert(list, ex) end
	local greens = sd and sd:FindFirstChild("Greens")
	if greens then table.insert(list, greens) end
	return list
end
F.ignoreList = ignoreList

-- exact check using a temporary invisible probe part (GetPartBoundsInBox is too rough on rotated parts)
function F.free(cf, size, ignore)
	local probe = Instance.new("Part")
	probe.Anchored = true; probe.CanCollide = false; probe.Transparency = 1
	probe.Size = size - Vector3.new(0.4, 0, 0.4); probe.CFrame = cf
	probe.Parent = workspace
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list = table.clone(ignore or ignoreList())
	table.insert(list, probe)
	params.FilterDescendantsInstances = list
	local hits = workspace:GetPartsInPart(probe, params)
	probe:Destroy()
	return #hits == 0
end

-- position and direction on the centre line at distance d
function F.at(samples, d)
	for i = 2, #samples do
		if samples[i].dist >= d then
			local a, b = samples[i - 1], samples[i]
			local t = (d - a.dist) / math.max(b.dist - a.dist, 0.001)
			return a.pos:Lerp(b.pos, t), (a.tan:Lerp(b.tan, t)).Unit
		end
	end
	local last = samples[#samples]
	return last.pos, last.tan
end

-- Build houses on both sides of a curved street.
-- o: W (road width), sw (pavement width), setback, garden (front garden depth to keep clear), spacing, from, to (distances),
--    w, d (house size), build(parent, name, front, facing, rng) -> model, prefix
function F.housesAlong(parent, samples, total, o, rng)
	local made = 0
	local ignore = ignoreList()
	for _, s in { 1, -1 } do
		local d = o.from or 20
		while d <= (o.to or total - 20) do
			local pos, tan = F.at(samples, d)
			local normal = Vector3.yAxis:Cross(tan) * s -- s=1: left of travel, s=-1: right
			local front = pos + normal * (o.W / 2 + o.sw + o.setback)
			local facing = -normal
			local base = CFrame.lookAt(front, front + facing)
			local garden = o.garden or 0
			local objectsBox = base * CFrame.new(0, 7.5, (o.d - garden) / 2)
			local groundBox = base * CFrame.new(0, 0.15, o.d / 2)
			if F.free(objectsBox, Vector3.new(o.w, 13, o.d + garden), ignore) and F.free(groundBox, Vector3.new(o.w, 0.7, o.d), ignore) then
				made += 1
				o.build(parent, (o.prefix or "Home_") .. made .. (s > 0 and "L" or "R"), Vector3.new(front.X, 0, front.Z), facing, rng)
				d += o.spacing
			else
				d += 4 -- slide along and try again
			end
		end
	end
	return made
end

-- Parked cars along both kerbs of a curved street. Left-side cars face the direction of travel, right-side the other way.
function F.parkAlong(B, parent, samples, total, W, fill, rng, colours, prefix, from, to)
	local n = 0
	for _, s in { 1, -1 } do
		for d = from or 26, (to or total - 26), 15 do
			if rng:NextNumber() < fill then
				local pos, tan = F.at(samples, d)
				local normal = Vector3.yAxis:Cross(tan) * s
				local p = pos + normal * (W / 2 - 3.7)
				local dir = tan * s
				n += 1
				B.parkedCar(parent, (prefix or "CurveParked_") .. n, CFrame.lookAt(p, p + dir), colours[rng:NextInteger(1, #colours)])
			end
		end
	end
	return n
end

-- Remove trees that stand on roads, pavements or buildings
function F.clearTrees(folders)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local inc = { workspace.Roads }
	for _, f in { workspace.Town:FindFirstChild("Houses"), workspace.Town:FindFirstChild("Shops"), workspace.Town:FindFirstChild("OtherBuildings") } do
		if f then table.insert(inc, f) end
	end
	local sd = workspace.Town:FindFirstChild("SouthDistrict")
	if sd then
		for _, n in { "Homes", "Buildings", "Industry" } do
			if sd:FindFirstChild(n) then table.insert(inc, sd[n]) end
		end
	end
	params.FilterDescendantsInstances = inc
	local removed = 0
	for _, folder in folders do
		for _, m in folder:GetDescendants() do
			if m:IsA("Model") and m:FindFirstChild("Trunk") then
				local cf, size = m:GetBoundingBox()
				if #workspace:GetPartBoundsInBox(cf, size * 0.9, params) > 0 then m:Destroy(); removed += 1 end
			end
		end
	end
	return removed
end

return F
