-- ParkingSpots (22 Nov 2026): the parking challenges (server: ParkingServer, screen: ParkingClient,
-- built in the world by ServerStorage.DevTools.ParkingBuilder). Plan: claude/parking-challenges-plan.md
--
-- Each spot:
--   pos     = a point on the ground that pins the target bay (see anchor / side)
--   face    = the way the car must face when parked (flat unit vector); both = either way round is fine
--   anchor  = "back" (pos is the middle of the bay's back edge), "front" (front edge) or "centre"
--   side    = optional: unit vector towards the kerb; pos then lies on the kerb line and the bay hugs it
--   maxW / maxL = the most room there is. The target bay is your car's size + SLACK, so every car
--                 gets the same difficulty; a car that needs more room than this is "too big"
--   pad / padFace = the start pad (stop on it to start)
--   times   = { 3 stars under, 2 stars under, time limit } in seconds
--   gates   = optional boxes the middle of the car must pass through, in order (the cone weave)
--   cones   = cone positions (touching one costs stars)

local V = Vector3.new
local M = {}

M.SLACK = { Easy = { w = 2.0, l = 3.0 }, Medium = { w = 1.6, l = 2.4 }, Hard = { w = 1.2, l = 1.8 } }
M.PAY = { Easy = { 1000, 700, 400 }, Medium = { 2000, 1400, 800 }, Hard = { 3500, 2500, 1400 } } -- 3, 2, 1 stars
M.XP = { Easy = 20, Medium = 30, Hard = 45 }
M.COOLDOWN = 300 -- seconds before the same spot pays cash again (XP every time)
M.STRAIGHT = 6 -- degrees: 3 stars needs the car this straight

M.Spots = {
	{
		id = "Visitor", name = "Visitor car park", diff = "Easy", kind = "Reverse into the bay",
		where = "Driving Centre",
		pos = V(99.0, 0.21, -1593.5), face = V(1, 0, 0), anchor = "back", maxW = 12, maxL = 23,
		pad = V(123, 0.21, -1624), padFace = V(0, 0, -1),
		times = { 25, 45, 90 },
		cones = {},
	},
	{
		id = "MeadowLayBy", name = "Meadow Lane lay-by", diff = "Easy", kind = "Parallel park",
		where = "Meadow Estate",
		pos = V(24.1, 0.2, 258.5), side = V(1, 0, 0), face = V(0, 0, 1), both = true, anchor = "centre", maxW = 10.6, maxL = 23,
		pad = V(7, 0.2, 276), padFace = V(0, 0, 1),
		times = { 25, 45, 90 },
		cones = {},
	},
	{
		id = "FuelUp", name = "FuelUp shop bay", diff = "Easy", kind = "Drive into the bay",
		where = "FuelUp petrol station",
		pos = V(110.6, 0.21, -583), face = V(1, 0, 0), anchor = "front", maxW = 11.5, maxL = 24,
		pad = V(84, 0.21, -566), padFace = V(1, 0, 0),
		times = { 20, 40, 90 },
		cones = {},
	},
	{
		id = "HighStreet", name = "High Street gap", diff = "Medium", kind = "Parallel park between two cars",
		where = "High Street",
		-- (south kerb, eastbound: between ParkedCar_9, whose front is at x 117.5, and the GapCar the builder parks
		-- with its back at x 143.5; well away from the Florist and Pharmacy loading bays)
		pos = V(130.5, 0.21, -223.3), side = V(0, 0, -1), face = V(1, 0, 0), both = true, anchor = "centre", maxW = 10.3, maxL = 25,
		pad = V(157, 0.21, -207), padFace = V(1, 0, 0),
		times = { 35, 60, 120 },
		cones = {},
	},
	{
		id = "TopDeck", name = "Top deck bay", diff = "Medium", kind = "Reverse into the bay",
		where = "Retail Park multi-storey",
		pos = V(-120, 23.2, -634.2), face = V(0, 0, 1), anchor = "back", maxW = 11, maxL = 23,
		pad = V(-140, 23.2, -598), padFace = V(0, 0, -1),
		times = { 35, 60, 120 },
		cones = { V(-126.4, 23.2, -628), V(-113.6, 23.2, -628), V(-126.4, 23.2, -616), V(-113.6, 23.2, -616) },
	},
	{
		id = "ConeWeave", name = "Cone weave", diff = "Hard", kind = "Weave the cones, then park nose in",
		where = "Retail Park multi-storey",
		pos = V(-100, 23.2, -634.2), face = V(0, 0, -1), anchor = "front", maxW = 11, maxL = 22,
		pad = V(-100, 23.2, -563), padFace = V(0, 0, -1),
		times = { 50, 80, 150 },
		-- two cones 22 studs apart (a car needs that much room to swing round each one): pass the first on its
		-- right (east), the second on its left (west), then straighten up into the box
		gates = {
			{ pos = V(-94, 23.2, -576), size = Vector2.new(9, 10) },
			{ pos = V(-108, 23.2, -598), size = Vector2.new(9, 10) },
		},
		cones = {
			V(-101, 23.2, -576), V(-101, 23.2, -598),
			V(-106.3, 23.2, -630), V(-93.7, 23.2, -630), V(-106.3, 23.2, -617), V(-93.7, 23.2, -617),
		},
	},
	{
		id = "CountryClub", name = "Country Club valet", diff = "Hard", kind = "Reverse between two supercars",
		where = "Highcrest",
		pos = V(1617.5, 3.22, -278.2), face = V(0, 0, 1), anchor = "back", maxW = 12, maxL = 24,
		pad = V(1600, 3.22, -252), padFace = V(1, 0, 0),
		times = { 45, 75, 150 },
		cones = {},
	},
	{
		id = "AshfellLookout", name = "Ashfell Pass Lookout", diff = "Medium", kind = "Park nose to the wall",
		where = "Ashfell Pass",
		pos = V(464.0, 188.6, 3381.4), face = V(0.25, 0, 0.968), anchor = "front", maxW = 10.4, maxL = 23,
		pad = V(470, 188.3, 3361), padFace = V(1, 0, 0),
		times = { 35, 60, 120 },
		cones = {},
	},
}

M.ById = {}
for _, s in M.Spots do
	s.face = Vector3.new(s.face.X, 0, s.face.Z).Unit
	M.ById[s.id] = s
end

-- the target bay for a car of this size: CFrame (middle of the bay, looking the way the car must face), width, length.
-- nil + "too big" if the car needs more room than the spot has.
function M.target(spot, carW, carL)
	local s = M.SLACK[spot.diff]
	local w, l = carW + s.w, carL + s.l
	if w > spot.maxW + 0.01 or l > spot.maxL + 0.01 then return nil, w, l end
	local f = spot.face
	local c = spot.pos
	if spot.anchor == "back" then c += f * (l / 2) elseif spot.anchor == "front" then c -= f * (l / 2) end
	if spot.side then c -= spot.side * (w / 2) end
	return CFrame.lookAt(c, c + f), w, l
end

function M.stars(spot, secs, touches, angleDeg)
	if secs <= spot.times[1] and touches == 0 and angleDeg <= M.STRAIGHT then return 3 end
	if secs <= spot.times[2] and touches <= 1 then return 2 end
	return 1
end

return M
