-- Area_OldSpawn: replaces the old start car park at the end of Main Road with a connected estate ("Meadow").
-- Main Road now carries on as Meadow Lane down to Station Road; Orchard Road links Main Road to Oak Avenue;
-- Birch Street and Cedar Grove lose their turning circles and become links (Plum Lane, Cherry Lane).
-- Run: require(game.ServerStorage.DevTools.Area_OldSpawn).build()

local A = {}

function A.build()
	local EB = require(game.ServerStorage.DevTools.EstateBuilder:Clone())
	local P, V = EB.P, Vector3.new
	local a = EB.new("MeadowEstate", { x0 = -290, x1 = 160, z0 = 105, z1 = 470 }, 3131)
	local E, F = a.E, a.F

	-- 1) out with the old car park, the two turning circles and the few things in the way
	a:remove({
		"Workspace.Roads.CarParks.StartCarPark",
		"Workspace.Roads.SouthDistrict.SideStreets.BirchStreet_End",
		"Workspace.Roads.SouthDistrict.SideStreets.CedarGrove_End",
		"Workspace.Town.SouthDistrict.Homes.BirchStreet_CircleHouse_2",
		"Workspace.Town.SouthDistrict.Homes.House_S9",
		"Workspace.Town.SouthDistrict.Homes.GardenTree_39",
		"Workspace.Town.SouthDistrict.Homes.GardenTree_84",
	})

	-- 2) streets (order matters: a street must exist before another one joins it)
	a:street({ name = "OrchardRoad", label = "Orchard Road", tag = "Orchard", W = 24, startMouth = true, startBig = true, endMouth = true, endBig = true, homes = "estate",
		ctrl = { P(-14, 150), P(-30, 150), P(-46, 150), P(-85, 133), P(-130, 128), P(-175, 135), P(-212, 152), P(-240, 172), P(-254, 180), P(-270, 180), P(-286, 180) } })
	a:street({ name = "MeadowLane", label = "Meadow Lane", tag = "Meadow", W = 28, sw = 8, endMouth = true, endBig = true, homes = "town",
		ctrl = { P(0, 230), P(0, 246), P(0, 262), P(-4, 290), P(-16, 322), P(-32, 352), P(-41, 382), P(-42, 434), P(-42, 450), P(-42, 466) } })
	a:street({ name = "PlumLane", label = "Plum Lane", tag = "Plum", W = 24, low = true, endMouth = true, homes = "village",
		ctrl = { P(-106, 282), P(-90, 280), P(-76, 274), P(-67, 256), P(-70, 232), P(-84, 208), P(-100, 186), P(-100, 170), P(-100, 154) } })
	a:street({ name = "CherryLane", label = "Cherry Lane", tag = "Cherry", W = 24, low = true, endMouth = true, homes = "modern",
		ctrl = { P(149.6, 367.2), P(140, 380), P(124, 390), P(100, 392), P(70, 388), P(37, 384), P(5, 384), P(-11, 384), P(-27, 384) } })

	-- anything of the old districts that the new roads now cover
	a:clearOnRoads({ workspace.Town.SouthDistrict.Homes, workspace.Town.Houses, workspace.Town.ParkedVehicles, workspace.Town.StreetLights, workspace.Town.SouthDistrict.Extras })

	-- 3) roadside parking: beside Meadow Green and outside the village hall / shops
	local meadow, orchard, plum, cherry = a.byName.MeadowLane, a.byName.OrchardRoad, a.byName.PlumLane, a.byName.CherryLane
	a:layBy(meadow, 6, 72, 1, 0.35)
	a:layBy(orchard, 150, 205, 1, 0.45)

	-- ice cream van in a free bay by the green
	for _, d in { 44.5, 31.5, 57.5, 18.5 } do
		local pos, tan = F.at(meadow.samples, d)
		local n = Vector3.yAxis:Cross(tan)
		local p = pos + n * (meadow.W / 2 + 3.3)
		local cf = CFrame.lookAt(p, p + tan)
		if F.free(cf * CFrame.new(0, 4, 0), V(6.8, 7, 15)) then E.iceCreamVan(a.extras, cf); a:say("ice cream van at d=" .. d); break end
	end

	-- 4) extras
	-- Meadow Green on the old car park: bandstand, flower beds, benches, picnic tables
	local okB = a:place(function(h) E.bandstand(h, CFrame.new(46, 0, 288), a.rng) end)
	a:say("bandstand " .. tostring(okB))
	for _, fb in { { 46, 262, 0 }, { 46, 314, 0 }, { 70, 288, 90 } } do
		a:place(function(h) E.flowerBed(h, CFrame.new(fb[1], 0, fb[2]) * CFrame.Angles(0, math.rad(fb[3]), 0), 10, 3, a.rng) end)
	end
	for _, bp in { { 30, 268 }, { 30, 308 }, { 62, 268 }, { 62, 308 } } do
		local cf = CFrame.lookAt(V(bp[1], 0, bp[2]), V(46, 0, 288))
		if F.free(cf * CFrame.new(0, 2, 0), V(5.4, 3.5, 2.2)) then E.bench(a.extras, cf) end
	end
	for _, pp in { { 72, 250 }, { 74, 326 } } do
		local cf = CFrame.new(pp[1], 0, pp[2])
		if F.free(cf * CFrame.new(0, 2, 0), V(7, 4, 7)) then E.picnic(a.extras, cf) end
	end
	-- Meadow Courts on the corner of Main Road: basketball court and skate park, with a path from Main Road
	local okC = a:place(function(h) E.basketball(h, CFrame.new(57, 0, 140) * CFrame.Angles(0, math.rad(90), 0), a.rng) end)
	local okS = a:place(function(h) E.skatepark(h, CFrame.new(60, 0, 195) * CFrame.Angles(0, math.rad(90), 0), a.rng) end)
	a:say("basketball " .. tostring(okC) .. ", skate park " .. tostring(okS))
	E.P("CourtsPath", V(24, 0.3, 4), CFrame.new(34, 0.15, 168), Color3.fromRGB(190, 182, 168), Enum.Material.Pavement, a.extras)
	E.bench(a.extras, CFrame.lookAt(V(36, 0, 140), V(57, 0, 140)))
	E.bench(a.extras, CFrame.lookAt(V(36, 0, 196), V(60, 0, 196)))
	-- village hall by Orchard Road (behind the lay-by), with a small playground beside it
	local hallOk = false
	for _, d in { 178, 165, 190, 150, 205 } do
		if not hallOk then
			local front, facing = a:spot(orchard, d, 1, 4)
			hallOk = a:place(function(h) E.K.civic(h, "VillageHall", front, facing, 30, 20, 14, a.rng, "VILLAGE HALL", false, 0) end)
			if hallOk then
				a:say("village hall at d=" .. d)
				local side = Vector3.yAxis:Cross(facing)
				for _, off in { 34, -34 } do
					local c = front + side * off - facing * 14
					if a:place(function(h) E.playground(h, CFrame.lookAt(c, c + facing), a.rng) end) then a:say("hall playground"); break end
				end
			end
		end
	end
	-- shops: bakery on Meadow Lane near Station Road, fish & chips on Orchard Road near Main Road
	local shops = {
		{ info = meadow, ds = { 205, 195, 215, 185 }, side = 1, text = "SUNNY BAKERY" },
		{ info = orchard, ds = { 52, 60, 70, 45 }, side = 1, text = "FISH & CHIPS" },
	}
	for _, sh in shops do
		local ok = false
		for _, d in sh.ds do
			if not ok then
				local front, facing = a:spot(sh.info, d, sh.side, 1.5)
				ok = a:place(function(h) E.K.shop(h, "Shop_" .. sh.text:gsub("[^%w]", ""), front, facing, 24, 16, 14, a.rng, sh.text, 0) end)
				if ok then
					local side = Vector3.yAxis:Cross(facing)
					local p = front + side * 15 + facing * 0.5
					local cf = CFrame.lookAt(p, p + facing)
					if F.free(cf * CFrame.new(0, 4, 0), V(3.6, 8, 3.6)) then
						if sh.text == "SUNNY BAKERY" then E.phoneBox(a.extras, cf) else E.postBox(a.extras, cf) end
					end
				end
			end
		end
		a:say(sh.text .. (ok and " placed" or " NO ROOM"))
	end
	-- bus shelter on Orchard Road
	for _, d in { 105, 115, 95, 125 } do
		local front, facing = a:spot(orchard, d, -1, 2)
		if a:place(function(h) E.busShelter(h, CFrame.lookAt(front, front + facing)) end) then a:say("bus shelter at d=" .. d); break end
	end

	-- 5) homes everywhere else
	a:allHomes()
	-- old circle homes that now face nothing
	local o1 = a:removeOrphans(workspace.Town.SouthDistrict.Homes, "^BirchStreet_Circle")
	local o2 = a:removeOrphans(workspace.Town.SouthDistrict.Homes, "^CedarGrove_Circle")
	a:say("old circle homes removed (facing nothing): " .. (o1 + o2))
	-- fill the space they left on the links
	for _, n in { "PlumLane", "CherryLane" } do
		local more = a:homesAlong(a.byName[n])
		if more > 0 then a:say(n .. ": +" .. more .. " homes") end
	end

	-- 6) trees, lights, parked cars, name plates
	a:finish({ trees = { V(28, 0, 250), V(72, 0, 300), V(26, 0, 330), V(80, 0, 230), V(32, 0, 120), V(85, 0, 170) } })
	return table.concat(a.log, "\n")
end

return A
