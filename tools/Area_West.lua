-- Area_West: the fields either side of Ash Lane (between the outer west road and Oak Avenue).
-- Ash Lane loses its turning circle and carries on as Ash Rise up to South Street; Hawthorn Way links the outer
-- west road to Ash Lane with two closes off it; Linden Lane winds from Oak Avenue up to Ash Rise.
-- Run: require(game.ServerStorage.DevTools.Area_West).build()

local A = {}

function A.build()
	local EB = require(game.ServerStorage.DevTools.EstateBuilder:Clone())
	local P, V = EB.P, Vector3.new
	local a = EB.new("HawthornEstate", { x0 = -690, x1 = -330, z0 = 70, z1 = 470 }, 5151)
	local E, F = a.E, a.F

	a:remove({ "Workspace.Roads.SouthDistrict.SideStreets.AshLane_End" })

	a:street({ name = "AshRise", label = "Ash Rise", tag = "AshRise", W = 22, low = true, endMouth = true, endBig = true, homes = "estate",
		ctrl = { P(-500, 211), P(-500, 195), P(-500, 179), P(-494, 160), P(-478, 140), P(-455, 126), P(-428, 116), P(-405, 106), P(-405, 90), P(-405, 74) } })
	a:street({ name = "HawthornWay", label = "Hawthorn Way", tag = "Hawthorn", W = 24, startMouth = true, startBig = true, endMouth = true, homes = "estate",
		ctrl = { P(-686, 250), P(-670, 250), P(-654, 250), P(-622, 258), P(-590, 250), P(-549, 240), P(-533, 240), P(-517, 240) },
		branches = {
			{ name = "RosebayClose", label = "Rosebay Close", tag = "Rosebay", fork = 40, circle = true, homes = "village",
				ctrl = { P(-622, 292), P(-634, 326), P(-624, 354), P(-612, 374) } },
			{ name = "HazelClose", label = "Hazel Close", tag = "Hazel", fork = 78, circle = true, homes = "modern",
				ctrl = { P(-598, 214), P(-610, 180), P(-606, 148), P(-600, 120) } },
		} })
	a:street({ name = "LindenLane", label = "Linden Lane", tag = "Linden", W = 24, startMouth = true, startBig = true, endMouth = true, homes = "town",
		ctrl = { P(-314, 380), P(-330, 380), P(-346, 380), P(-378, 368), P(-402, 338), P(-410, 298), P(-404, 258), P(-410, 218), P(-428, 190), P(-443.2, 170.4), P(-451.5, 156.8), P(-459.8, 143.2) } })

	a:clearOnRoads({ workspace.Town.SouthDistrict.Homes, workspace.Town.Houses, workspace.Town.ParkedVehicles, workspace.Town.StreetLights, workspace.Town.SouthDistrict.Extras, workspace.Town.SouthDistrict.Buildings })

	local linden, hawthorn = a.byName.LindenLane, a.byName.HawthornWay
	a:layBy(linden, 60, 112, 1, 0.4)

	-- extras
	a:placeAlong({ "HawthornWay", "RosebayClose", "HazelClose", "LindenLane" }, 3, function(h, front, facing) E.K.fireStation(h, "FireStation", front, facing, a.rng, 0) end, "fire station")
	a:placeAlong({ "LindenLane", "AshRise", "HawthornWay" }, 2, function(h, front, facing) E.gardenCentre(h, CFrame.lookAt(front, front + facing) * CFrame.new(0, 0, 15), a.rng) end, "garden centre")
	a:placeAt({ { -664, 150, 90 }, { -664, 180, 90 }, { -660, 330, 90 }, { -560, 330, 90 }, { -575, 150, 0 }, { -380, 200, 90 }, { -378, 270, 90 } }, function(h, cf) E.tennis(h, cf) end, "tennis court")
	a:placeAlong({ "LindenLane", "HawthornWay", "AshRise" }, 1.5, function(h, front, facing) E.K.shop(h, "Shop_PizzaPlace", front, facing, 24, 16, 14, a.rng, "PIZZA PALACE", 0) end, "pizza shop")
	a:placeAlong({ "AshRise", "LindenLane", "HawthornWay" }, 1.5, function(h, front, facing) E.K.shop(h, "Shop_PostOffice", front, facing, 24, 16, 14, a.rng, "POST OFFICE", 0) end, "post office")
	-- a small green with the town clock where Linden Lane meets Ash Rise
	a:placeAt({ { -432, 150 }, { -440, 205 }, { -385, 230 }, { -540, 290 } }, function(h, cf)
		local m = Instance.new("Model"); m.Name = "ClockGreen"; m.Parent = h
		E.P("Green", V(22, 0.3, 22), cf * CFrame.new(0, 0.15, 0), Color3.fromRGB(90, 160, 80), Enum.Material.Grass, m)
		E.K.clockTower(m, "ClockTower", cf.Position, a.rng)
	end, "clock green")
	for _, n in { "HawthornWay", "LindenLane" } do
		local info = a.byName[n]
		for _, d in { 60, 120 } do
			local front, facing = a:spot(info, d, -1, 2)
			if a:place(function(h) E.busShelter(h, CFrame.lookAt(front, front + facing)) end) then a:say("bus shelter on " .. n); break end
		end
	end

	a:allHomes()
	local o = a:removeOrphans(workspace.Town.SouthDistrict.Homes, "^AshLane_Circle")
	a:say("old Ash Lane circle homes removed: " .. o)
	if o > 0 then a:say("Ash Rise: +" .. a:homesAlong(a.byName.AshRise) .. " homes") end

	a:finish()
	return table.concat(a.log, "\n")
end

return A
