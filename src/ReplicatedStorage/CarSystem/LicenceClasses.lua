-- LicenceClasses: the ONE list of every licence in the game.
-- To add a licence, add one entry to the list below. No other code needs changing.
--
-- Rules:
--   * (round 49, creator 17 Nov) Cars have ONE licence per class: C1, C2, C3, C4. Never show the words
--     "automatic licence" or "manual licence". Manual gears are a setting (ManualMode), not a licence.
--     Inside the game a class is still stored as both ids ("C1_A,C1_M"); the _M entries are aliases
--     (alias = true) that are never listed or booked.
--   * To take a test you need the tier below it.
--   * Motorbikes: only B1 (up to 200cc) has an automatic option. B2 and B3 are manual only.
--   * Trucks: manual only.

local Licences = {}

Licences.List = {
	-- Cars
	{ id = "C1_A", class = "C1", vehicle = "Car", tier = 1, transmission = "Automatic", name = "C1 licence", engine = "Small everyday cars", fee = 500 },
	{ id = "C1_M", class = "C1", vehicle = "Car", tier = 1, transmission = "Manual", name = "C1 licence", engine = "Small everyday cars", fee = 500, alias = true },
	{ id = "C2_A", class = "C2", vehicle = "Car", tier = 2, transmission = "Automatic", name = "C2 licence", engine = "Family and sporty cars", fee = 2500 },
	{ id = "C2_M", class = "C2", vehicle = "Car", tier = 2, transmission = "Manual", name = "C2 licence", engine = "Family and sporty cars", fee = 2500, alias = true },
	{ id = "C3_A", class = "C3", vehicle = "Car", tier = 3, transmission = "Automatic", name = "C3 licence", engine = "Big and fast cars", fee = 10000 },
	{ id = "C3_M", class = "C3", vehicle = "Car", tier = 3, transmission = "Manual", name = "C3 licence", engine = "Big and fast cars", fee = 10000, alias = true },
	{ id = "C4_A", class = "C4", vehicle = "Car", tier = 4, transmission = "Automatic", name = "C4 licence", engine = "Supercars and the fastest cars", fee = 40000 },
	{ id = "C4_M", class = "C4", vehicle = "Car", tier = 4, transmission = "Manual", name = "C4 licence", engine = "Supercars and the fastest cars", fee = 40000, alias = true },

	-- Motorbikes
	{ id = "B1_A", class = "B1", vehicle = "Bike", tier = 1, transmission = "Automatic", name = "B1 Automatic (scooter)", engine = "up to 200cc", fee = 500 },
	{ id = "B1_M", class = "B1", vehicle = "Bike", tier = 1, transmission = "Manual", name = "B1 Manual", engine = "up to 200cc", fee = 500 },
	{ id = "B2_M", class = "B2", vehicle = "Bike", tier = 2, transmission = "Manual", name = "B2 Manual", engine = "201-400cc", fee = 3000 },
	{ id = "B3_M", class = "B3", vehicle = "Bike", tier = 3, transmission = "Manual", name = "B3 Manual", engine = "400cc+", fee = 12500 },

	-- Trucks (manual only)
	{ id = "T1_M", class = "T1", vehicle = "Truck", tier = 1, transmission = "Manual", name = "T1 Light truck", engine = "vans, small trucks", fee = 2000 },
	{ id = "T2_M", class = "T2", vehicle = "Truck", tier = 2, transmission = "Manual", name = "T2 Medium rigid", engine = "box trucks", fee = 7500 },
	{ id = "T3_M", class = "T3", vehicle = "Truck", tier = 3, transmission = "Manual", name = "T3 Heavy rigid", engine = "big lorries, tippers", fee = 20000 },
	{ id = "T4_M", class = "T4", vehicle = "Truck", tier = 4, transmission = "Manual", name = "T4 Truck + trailer", engine = "prime mover with trailer", fee = 50000 },
}

-- Look-up table by id, e.g. Licences.ById.C1_M
Licences.ById = {}
for _, l in Licences.List do
	Licences.ById[l.id] = l
end

-- held = a table like { C1_A = true, B1_M = true }
-- Can this player drive a vehicle of `class` (e.g. "C1") with this `transmission`?
function Licences.CanDrive(held, class, transmission)
	-- one licence per class: any car of that class, automatic or manual
	return held[class .. "_A"] == true or held[class .. "_M"] == true or held[class] == true
end

-- Is this player allowed to book the test for licence `id`?
function Licences.CanTakeTest(held, id)
	local l = Licences.ById[id]
	if not l or l.alias or held[id] then
		return false
	end
	if l.tier == 1 then
		return true
	end
	for _, other in Licences.List do
		if other.vehicle == l.vehicle and other.tier == l.tier - 1 and held[other.id] then
			return true
		end
	end
	return false
end

return Licences
