-- SpeedLimits: what kind of road a car is on and its speed limit there.
-- Used by the dashboard (CarController) and by the driving test (DrivingTestServer).
--
-- Road kinds and limits (same units as the speedometer):
--   Highway (and its slip roads)  depends on the car's licence class (see HIGHWAY)
--   Country road  70     Main road  50     Small road  40
--   Driving centre: its two-lane roads (loop, cross roads, entrance) 50, courses 30     Car parks  15
-- Junctions, roundabouts and crossings keep the limit of the road you came from.

local SpeedLimits = {}

SpeedLimits.HIGHWAY = { C1 = 80, C2 = 90, C3 = 110, C4 = 120 }
SpeedLimits.LIMITS = { Country = 70, Main = 50, Small = 40, Circuit = 30, CircuitLoop = 50, CarPark = 15, Mountain = 40, Village = 30, Residential = 30 }
SpeedLimits.NAMES = {
	Highway = "Highway", Country = "Country road", Main = "Main road", Small = "Small road",
	Circuit = "Driving circuit", CircuitLoop = "Circuit road", CarPark = "Car park", Mountain = "Mountain road", Village = "Village", Residential = "Residential",
}

-- mountain villages: 30 between the "30" signs at their ways in (the area inside the signs, plus a margin)
SpeedLimits.VILLAGES = {
	{ name = "Ashfell", pts = { { 631, 2038 }, { 148, 2075 }, { 155, 1545 } }, pad = 70 },
	{ name = "Gorsedale", pts = { { -594, 7182 }, { -969, 7280 }, { -551, 7607 } }, pad = 40 },
	-- the rich district east of town (2026-11-14): its hill roads are 30 ("Residential")
	{ name = "RichDistrict", kind = "Residential", pts = { { 1000, -550 }, { 1480, -550 }, { 1740, 60 }, { 1800, 520 }, { 1640, 730 }, { 1450, 720 }, { 1060, -180 } }, pad = 30 },
}
local function segDist(px, pz, ax, az, bx, bz)
	local dx, dz = bx - ax, bz - az
	local t = math.clamp(((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz), 0, 1)
	local qx, qz = ax + dx * t, az + dz * t
	return math.sqrt((px - qx) ^ 2 + (pz - qz) ^ 2)
end
function SpeedLimits.villageAt(x, z)
	for _, v in SpeedLimits.VILLAGES do
		local pts, inside, n = v.pts, true, #v.pts
		local sign = 0
		for i = 1, n do
			local a, b = pts[i], pts[i % n + 1]
			local c = (b[1] - a[1]) * (z - a[2]) - (b[2] - a[2]) * (x - a[1])
			local s = c > 0 and 1 or -1
			if sign == 0 then sign = s elseif s ~= sign then inside = false end
		end
		if inside then return v.name, v end
		for i = 1, n do
			local a, b = pts[i], pts[i % n + 1]
			if segDist(x, z, a[1], a[2], b[1], b[2]) < v.pad then return v.name, v end
		end
	end
	return nil
end

local roads = workspace:WaitForChild("Roads")

local function under(inst, ...)
	local f = roads
	for _, n in { ... } do
		f = f and f:FindFirstChild(n)
	end
	return f ~= nil and inst:IsDescendantOf(f)
end

-- What kind of road is this road part? Returns a kind ("Highway", "Main", ...) or nil if it doesn't decide (junctions etc.)
function SpeedLimits.kindOfPart(p)
	if not p or not p:IsDescendantOf(roads) then return nil end
	if under(p, "DrivingCentre") then
		if under(p, "DrivingCentre", "Site") and not p.Name:match("^Zebra") then return "CarPark" end
		-- all the circuit's two-lane roads (outer loop, the inner cross roads, the entrance road) are 50
		-- (creator, 2026-11-11: "30 feels very slow"); the courses (parking, kerbside, crank...) stay 30
		local cr = roads.DrivingCentre:FindFirstChild("CircuitRoads")
		if cr and p:IsDescendantOf(cr) then
			local top = p
			while top.Parent and top.Parent ~= cr do top = top.Parent end
			local n = top.Name
			if n:match("^Loop_") or n:match("^Inner_") or n == "EntranceRoad" then return "CircuitLoop" end
			if n:match("^Junction") then return nil end -- junction box: keep the road's limit
		end
		return "Circuit"
	end
	if under(p, "Highway") then return "Highway" end
	if under(p, "Mountains") then return "Mountain" end
	if under(p, "CarParks") then return "CarPark" end
	if under(p, "SideStreets") or under(p, "SouthDistrict", "SideStreets") then return "Small" end
	if under(p, "SouthDistrict", "Roads") then return "Main" end
	if under(p, "Streets") then
		local top = p
		while top.Parent and top.Parent ~= roads.Streets do top = top.Parent end
		local n = top.Name
		if n:match("^SlipLink") then return "Highway" end
		if n:match("CountryRoad") then return "Country" end
		return "Main"
	end
	return nil -- junctions, roundabouts, crossings: keep the last kind
end

function SpeedLimits.limitFor(kind, licenceClass)
	if kind == "Highway" then return SpeedLimits.HIGHWAY[licenceClass or "C1"] or 90 end
	return SpeedLimits.LIMITS[kind]
end

-- Look straight down from a position. Returns kind, limit, the road part (kind can be nil = no decision)
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { roads }
local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
terrainParams.FilterDescendantsInstances = { workspace.Terrain }
function SpeedLimits.probe(position, licenceClass)
	local hit = workspace:Raycast(position + Vector3.new(0, 3, 0), Vector3.new(0, -10, 0), rayParams)
	if not hit then
		-- mountain roads are terrain asphalt (Roads.Mountains only holds invisible guides)
		local t = workspace:Raycast(position + Vector3.new(0, 3, 0), Vector3.new(0, -10, 0), terrainParams)
		if t and t.Material == Enum.Material.Asphalt then
			local vn, ve = SpeedLimits.villageAt(position.X, position.Z)
			if vn then
				local k = (ve and ve.kind) or "Village"
				return k, SpeedLimits.LIMITS[k], t.Instance
			end
			return "Mountain", SpeedLimits.LIMITS.Mountain, t.Instance
		end
		return nil, nil, nil
	end
	local kind = SpeedLimits.kindOfPart(hit.Instance)
	return kind, kind and SpeedLimits.limitFor(kind, licenceClass), hit.Instance
end

return SpeedLimits
