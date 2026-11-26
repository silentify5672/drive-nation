-- Area_East: the fields around Elder Lane (between Pine Avenue and the outer east road).
-- Elder Lane loses its turning circle and carries on as Elder Rise up to South Street; Larch Lane winds from
-- Pine Avenue up to Elder Rise with Poplar Link across to Elder Lane; Bramble Way links the outer east road to
-- Elder Lane with Teasel Close off it.
-- Run: require(game.ServerStorage.DevTools.Area_East).build()

local A = {}

function A.build()
	local EB = require(game.ServerStorage.DevTools.EstateBuilder:Clone())
	local P, V = EB.P, Vector3.new
	local a = EB.new("WillowbrookEstate", { x0 = 315, x1 = 690, z0 = 70, z1 = 470 }, 7171)
	local E, F = a.E, a.F

	a:remove({ "Workspace.Roads.SouthDistrict.SideStreets.ElderLane_End" })

	a:street({ name = "ElderRise", label = "Elder Rise", tag = "ElderRise", W = 22, low = true, endMouth = true, endBig = true, homes = "estate",
		ctrl = { P(569.6, 152.8), P(560, 140), P(550.4, 127.2), P(530, 112), P(500, 108), P(468, 114), P(440, 122), P(418, 118), P(405, 106), P(405, 90), P(405, 74) } })
	a:street({ name = "LarchLane", label = "Larch Lane", tag = "Larch", W = 24, startMouth = true, startBig = true, endMouth = true, homes = "town",
		ctrl = { P(314, 380), P(330, 380), P(346, 380), P(380, 368), P(402, 336), P(410, 296), P(406, 256), P(414, 216), P(436, 186), P(455, 161), P(455, 145), P(455, 129) },
		branches = { { name = "PoplarLink", label = "Poplar Link", tag = "Poplar", fork = 175, endMouth = true, homes = "modern",
			ctrl = { P(452, 270), P(500, 266), P(538, 260), P(554, 260), P(570, 260) } } } })
	a:street({ name = "BrambleWay", label = "Bramble Way", tag = "Bramble", W = 24, startMouth = true, startBig = true, endMouth = true, homes = "estate",
		ctrl = { P(686, 330), P(670, 330), P(654, 330), P(625, 342), P(596, 355), P(571, 354.6), P(558, 345.3), P(545, 336) },
		branches = { { name = "TeaselClose", label = "Teasel Close", tag = "Teasel", fork = 38, circle = true, homes = "village",
			ctrl = { P(628, 300), P(642, 272), P(646, 250), P(645, 236) } } } })

	a:clearOnRoads({ workspace.Town.SouthDistrict.Homes, workspace.Town.Houses, workspace.Town.ParkedVehicles, workspace.Town.StreetLights, workspace.Town.SouthDistrict.Extras, workspace.Town.SouthDistrict.Buildings })

	local larch = a.byName.LarchLane
	a:layBy(larch, 56, 108, 1, 0.4)

	-- extras
	a:placeAt({ { 470, 200, 90 }, { 470, 330, 90 }, { 480, 190, 0 }, { 470, 360, 0 } }, function(h, cf) E.K.school(h, "PrimarySchool", (cf * CFrame.new(0, 0, -47)).Position, cf.LookVector, a.rng, 0) end, "primary school")
	a:placeAlong({ "LarchLane", "BrambleWay", "PoplarLink", "ElderRise" }, 3, function(h, front, facing) E.K.policeStation(h, "PoliceStation", front, facing, a.rng, 0) end, "police station")
	a:placeAlong({ "PoplarLink", "LarchLane", "ElderRise", "BrambleWay" }, 4, function(h, front, facing) E.K.civic(h, "Library", front, facing, 30, 20, 14, a.rng, "LIBRARY", false, 0) end, "library")
	a:placeAlong({ "LarchLane", "BrambleWay" }, 1.5, function(h, front, facing) E.K.shop(h, "Shop_Florist", front, facing, 24, 16, 14, a.rng, "DAISY'S FLOWERS", 0) end, "florist")
	a:placeAlong({ "ElderRise", "LarchLane", "PoplarLink" }, 1.5, function(h, front, facing) E.K.shop(h, "Shop_Sweets", front, facing, 24, 16, 14, a.rng, "SWEET TREATS", 0) end, "sweet shop")
	local pondOk = a:placeAt({ { 620, 120 }, { 640, 180 }, { 380, 140 }, { 370, 300 }, { 650, 420 } }, function(h, cf) E.pond(h, cf, a.rng) end, "duck pond")
	a:placeAt({ { 370, 200, 90 }, { 640, 150, 0 }, { 380, 250, 90 }, { 620, 410, 0 } }, function(h, cf) E.playground(h, cf, a.rng) end, "playground")
	a:placeAt({ { 660, 400 }, { 380, 320 }, { 600, 110 } }, function(h, cf) E.picnic(h, cf) end, "picnic table")
	for _, n in { "LarchLane", "BrambleWay" } do
		local info = a.byName[n]
		for _, d in { 130, 90, 60 } do
			local front, facing = a:spot(info, d, -1, 2)
			if a:place(function(h) E.busShelter(h, CFrame.lookAt(front, front + facing)) end) then a:say("bus shelter on " .. n); break end
		end
	end

	a:allHomes()
	local o = a:removeOrphans(workspace.Town.SouthDistrict.Homes, "^ElderLane_Circle")
	a:say("old Elder Lane circle homes removed: " .. o)
	if o > 0 then a:say("Elder Rise: +" .. a:homesAlong(a.byName.ElderRise) .. " homes") end

	a:finish()
	return table.concat(a.log, "\n")
end

return A
