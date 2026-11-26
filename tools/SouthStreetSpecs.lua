-- Centre-line control points of the South District side streets (north = -Z). Used by StreetWorks.
-- The first/last three points at a main road are in a straight line so every street meets the main road square-on.
local function P(x, z) return Vector3.new(x, 0, z) end
return {
	{ name = "MapleStreet", tag = "Maple", W = 24, startMouth = true, endMouth = true, houses = "terrace",
		ctrl = { P(-686, 640), P(-670, 640), P(-654, 640), P(-590, 662), P(-510, 688), P(-430, 672), P(-365, 645), P(-346, 640), P(-330, 640), P(-314, 640) } },
	{ name = "WillowStreet", tag = "Willow", W = 24, startMouth = true, endMouth = true, houses = "bungalow",
		ctrl = { P(-286, 640), P(-270, 640), P(-254, 640), P(-205, 660), P(-140, 670), P(-92, 652), P(-56, 640), P(-40, 640), P(-24, 640) } },
	{ name = "AspenStreet", tag = "Aspen", W = 24, startMouth = true, endMouth = true, houses = "mixed",
		ctrl = { P(24, 640), P(40, 640), P(56, 640), P(110, 626), P(170, 612), P(222, 622), P(254, 640), P(270, 640), P(286, 640) } },
	{ name = "BirchStreet", tag = "Birch", W = 24, startMouth = true, circle = true, houses = "terrace",
		ctrl = { P(-286, 280), P(-270, 280), P(-254, 280), P(-212, 295), P(-165, 302), P(-128, 290), P(-106, 282), P(-90, 280) } },
	{ name = "AshLane", tag = "Ash", W = 22, startMouth = true, circle = true, houses = "house",
		ctrl = { P(-500, 466), P(-500, 450), P(-500, 434), P(-512, 395), P(-526, 340), P(-520, 285), P(-506, 245), P(-500, 227), P(-500, 211), P(-500, 195) } },
	{ name = "ElderLane", tag = "Elder", W = 22, startMouth = true, circle = true, houses = "mixed",
		ctrl = { P(500, 466), P(500, 450), P(500, 434), P(503, 400), P(520, 352), P(556, 302), P(586, 252), P(590, 205), P(579.2, 165.6), P(569.6, 152.8), P(560, 140) } },
	-- Y junction: Cedar Street runs from Pine Avenue to a close in the north-west; Cedar Grove forks off south-west
	{ name = "CedarStreet", tag = "Cedar", W = 24, startMouth = true, circle = true, houses = "terrace",
		ctrl = { P(286, 280), P(270, 280), P(254, 280), P(226, 277), P(196, 264), P(168, 238), P(150, 207), P(150, 191), P(150, 175) },
		branches = { { name = "CedarGrove", tag = "CedarGrove", fork = 36, circle = true, houses = "house",
			ctrl = { P(208, 298), P(180, 326), P(159.2, 354.4), P(149.6, 367.2), P(140, 380) } } } },
	-- Y junction: Rowan Street winds from Pine Avenue down to Riverside Road; Holly Road forks off north to Station Road
	{ name = "RowanStreet", tag = "Rowan", W = 24, startMouth = true, endMouth = true, houses = "terrace",
		ctrl = { P(314, 640), P(330, 640), P(346, 640), P(400, 648), P(458, 664), P(518, 688), P(562, 712), P(588, 738), P(600, 754), P(600, 770), P(600, 786) },
		branches = { { name = "HollyRoad", tag = "Holly", fork = 120, endMouth = true, houses = "house",
			ctrl = { P(478, 650), P(494, 622), P(500, 585), P(500, 526), P(500, 510), P(500, 494) } } } },
	-- Y junction estate east of the outer road (replaces the old mirrored crescent)
	{ name = "FoxgloveWay", tag = "Foxglove", W = 24, startMouth = true, circle = true, houses = "mixed",
		ctrl = { P(714, 140), P(730, 140), P(746, 140), P(790, 146), P(830, 138), P(870, 110), P(908, 88), P(924, 81.5), P(940, 75) },
		branches = { { name = "PrimroseClose", tag = "Primrose", fork = 52, circle = true, houses = "bungalow",
			ctrl = { P(815, 172), P(845, 215), P(868, 262), P(880, 303), P(880, 319), P(880, 335) } } } },
}
