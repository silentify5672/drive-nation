-- Area_NorthEast: the corner between the highway, Country Road East, Factory Lane and the town road.
-- Swallow Road (with Martin Close) comes in from Country Road East; Otter Lane winds down to the town road;
-- Swallow Lane links the two. Windmill, farm field with animals, roadside diner, playground.
-- Run: require(game.ServerStorage.DevTools.Area_NorthEast).build()

local A = {}

function A.build()
	local EB = require(game.ServerStorage.DevTools.EstateBuilder:Clone())
	local P, V = EB.P, Vector3.new
	local a = EB.new("SwallowEstate", { x0 = 500, x1 = 850, z0 = -665, z1 = -212 }, 9191)
	local E, F = a.E, a.F

	a:street({ name = "SwallowRoad", label = "Swallow Road", tag = "Swallow", W = 24, startMouth = true, startBig = true, circle = true, homes = "estate",
		ctrl = { P(846, -545), P(830, -545), P(814, -545), P(775, -560), P(728, -585), P(676, -598), P(624, -600), P(582, -592), P(552, -580) },
		branches = { { name = "MartinClose", label = "Martin Close", tag = "Martin", fork = 110, circle = true, homes = "village",
			ctrl = { P(700, -570), P(672, -540), P(648, -502), P(628, -472), P(612, -458) } } } })
	a:street({ name = "OtterLane", label = "Otter Lane", tag = "Otter", W = 24, startMouth = true, startBig = true, endMouth = true, endBig = true, homes = "town",
		ctrl = { P(846, -420), P(830, -420), P(814, -420), P(788, -410), P(764, -390), P(748, -358), P(742, -322), P(752, -288), P(770, -262), P(775, -246), P(775, -230), P(775, -214) } })
	a:street({ name = "SwallowLane", label = "Swallow Lane", tag = "SwallowLane", W = 24, startMouth = true, endMouth = true, homes = "modern",
		ctrl = { P(795.7, -427.2), P(789.9, -442.1), P(784.2, -457), P(772, -488), P(752, -515), P(744.4, -526.2), P(751.9, -540.3), P(759.4, -554.4) } })

	a:clearOnRoads({ workspace.Town.SouthDistrict.Homes, workspace.Town.Houses, workspace.Town.ParkedVehicles, workspace.Town.StreetLights, workspace.Town.SouthDistrict.Extras })

	local otter, swallow = a.byName.OtterLane, a.byName.SwallowRoad
	a:layBy(otter, 150, 202, 1, 0.4)

	-- countryside extras by the highway
	a:placeAt({ { 815, -616, 160 }, { 805, -620, 160 }, { 790, -618, 160 } }, function(h, cf) E.windmill(h, cf, a.rng) end, "windmill")
	a:placeAt({ { 692, -450, 0 }, { 700, -446, 0 }, { 688, -430, 0 }, { 690, -500, 0 } }, function(h, cf) E.farmField(h, cf, 48, 34, a.rng) end, "farm field")
	a:placeAlong({ "OtterLane", "SwallowRoad" }, 1.5, function(h, front, facing) E.K.shop(h, "Shop_Diner", front, facing, 24, 16, 14, a.rng, "ROADSIDE DINER", 0) end, "roadside diner")
	a:placeAlong({ "SwallowRoad", "SwallowLane", "OtterLane" }, 1.5, function(h, front, facing) E.K.shop(h, "Shop_FarmShop", front, facing, 24, 16, 14, a.rng, "FARM SHOP", 0) end, "farm shop")
	-- Factory Green: playground and flower beds behind the south factory
	a:placeAt({ { 650, -239, 0 }, { 620, -239, 0 }, { 560, -239, 0 } }, function(h, cf) E.playground(h, cf, a.rng) end, "playground")
	for _, fb in { { 585, -230 }, { 585, -248 }, { 545, -239 } } do
		a:place(function(h) E.flowerBed(h, CFrame.new(fb[1], 0, fb[2]), 9, 3, a.rng) end)
	end
	for _, bp in { { 600, -239 }, { 565, -239 } } do
		local cf = CFrame.lookAt(V(bp[1], 0, bp[2]), V(bp[1], 0, bp[2] + 10))
		if F.free(cf * CFrame.new(0, 2, 0), V(5.4, 3.5, 2.2)) then E.bench(a.extras, cf) end
	end
	for _, n in { "SwallowRoad", "OtterLane" } do
		local info = a.byName[n]
		for _, d in { 60, 100, 130 } do
			local front, facing = a:spot(info, d, -1, 2)
			if a:place(function(h) E.busShelter(h, CFrame.lookAt(front, front + facing)) end) then a:say("bus shelter on " .. n); break end
		end
	end

	a:allHomes()
	a:finish({ trees = { V(530, 0, -232), V(675, 0, -228), V(840, 0, -585), V(780, 0, -640) } })
	return table.concat(a.log, "\n")
end

return A
