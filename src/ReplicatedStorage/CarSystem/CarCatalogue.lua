-- CarCatalogue: the cars players can own (shared by PlayerCarServer and the car lot / My Cars screens).
--   kind = "Starter"   : free; a new driver picks ONE at the driving centre lot.
--   kind = "Exclusive" : earned with a hard challenge + the right licence class. Shown at the lot.
-- Car models: ServerStorage.PlayerCars.<id>. Owned cars are saved in the player's "OwnedCars" attribute.
-- stat = a saved player attribute (Deliveries, BestStreakKm, TotalEarned, DistanceKm, Level).

local C = {}

C.Cars = {
	{ id = "Miko3", name = "Miko 3", class = "C1", kind = "Starter", pad = 1, blurb = "Small, nippy city car" },
	{ id = "Nomad", name = "Nomad Estate", class = "C1", kind = "Starter", pad = 2, blurb = "Roomy family estate" },
	{ id = "Mimo72", name = "Mimo 72", class = "C1", kind = "Starter", pad = 3, blurb = "Cheerful little classic" },
	{ id = "PellCompact", name = "Pell Compact", class = "C1", kind = "Starter", pad = 4, blurb = "Small, simple and easy to park" },

	{ id = "Blaze", name = "Blaze GT", class = "C4", kind = "Exclusive", pad = 1, stat = "Level", need = 15, task = "Reach driver level 15" },
	{ id = "Highland", name = "Highland Tourer", class = "C2", kind = "Exclusive", pad = 2, stat = "DistanceKm", need = 250, task = "Drive 250 km in total" },
	{ id = "NimbusExecutive", name = "Nimbus Executive", class = "C3", kind = "Exclusive", pad = 3, stat = "TotalEarned", need = 75000, task = "Earn $75,000 in total" },
	{ id = "Vantor", name = "Vantor GT", class = "C2", kind = "Exclusive", pad = 4, stat = "BestStreakKm", need = 15, task = "Drive 15 km with no mistakes" },
	{ id = "RapidSport", name = "Rapid Sport", class = "C2", kind = "Exclusive", pad = 5, stat = "Deliveries", need = 40, task = "Finish 40 deliveries" },
	-- round 16: new cars (not handed out yet; the creator can try them from My Cars while testing).
	-- kind = "Dealer": will be sold at the dealership later. price = planned price.
	{ id = "Harbor", name = "Harbor Saloon", class = "C2", kind = "Dealer", price = 62000, blurb = "Quiet, comfy family saloon" },
	{ id = "Cascade", name = "Cascade Saloon", class = "C2", kind = "Dealer", price = 64000, blurb = "Comfy family saloon" },
	{ id = "Arlo", name = "Arlo Saloon", class = "C1", kind = "Dealer", price = 25000, blurb = "Smooth and stylish" },
	{ id = "NimbusCompact", name = "Nimbus Compact", class = "C2", kind = "Dealer", price = 38000, blurb = "Small, quick and easy to park" },
	{ id = "Solace", name = "Solace Coupe", class = "C2", kind = "Dealer", price = 95000, blurb = "Sleek four-door coupe" },
	{ id = "Sora", name = "Sora Sport", class = "C3", kind = "Dealer", price = 650000, blurb = "Classic Japanese sports car" },
	{ id = "Stallion", name = "Stallion GT", class = "C3", kind = "Dealer", price = 550000, blurb = "Big V8 muscle car" },
	{ id = "Volta", name = "Volta Hybrid", class = "C3", kind = "Dealer", price = 600000, blurb = "Futuristic hybrid sports car" },
	{ id = "AtlasHD", name = "Atlas HD Pickup", class = "C3", kind = "Dealer", price = 300000, blurb = "Heavy duty, twin rear wheels" },
	{ id = "TaurexGale", name = "Taurex Gale", class = "C4", kind = "Dealer", price = 1500000, blurb = "Sharp mid-engine supercar" },
	{ id = "TaurexRoadster", name = "Taurex Roadster", class = "C4", kind = "Dealer", price = 2400000, blurb = "Open-top V12 supercar" },
	{ id = "TaurexSpectre", name = "Taurex Spectre", class = "C4", kind = "Dealer", price = 3000000, blurb = "Wild limited-run supercar" },
	{ id = "Jaeger", name = "Jaeger Hyper", class = "C4", kind = "Dealer", price = 6000000, blurb = "Record-chasing hypercar" },
	{ id = "Vireo", name = "Vireo Vision GT", class = "C4", kind = "Dealer", price = 5200000, blurb = "Concept hypercar" },
	{ id = "Dune", name = "Dune Hyper", class = "C4", kind = "Dealer", price = 1800000, blurb = "Bold, wild hypercar" },
	-- round 47: player cars that were built earlier but never listed
	{ id = "Okami", name = "Okami Crossover", class = "C2", kind = "Dealer", price = 56000, blurb = "Comfy crossover for families" },
	{ id = "ArloPremium", name = "Arlo Premium", class = "C2", kind = "Dealer", price = 85000, blurb = "Smart saloon with tan leather" },
	{ id = "NimbusFastback", name = "Nimbus Fastback", class = "C2", kind = "Dealer", price = 80000, blurb = "Sleek fastback with a white cabin" },
	{ id = "NimbusTourer", name = "Nimbus Tourer", class = "C2", kind = "Dealer", price = 46000, blurb = "Relaxed car for long trips" },
	{ id = "Meridian", name = "Meridian GT Saloon", class = "C2", kind = "Dealer", price = 90000, blurb = "Sporty saloon with a big engine" },
	{ id = "Summit", name = "Summit SUV", class = "C2", kind = "Dealer", price = 60000, blurb = "Stylish SUV for town and country" },
	{ id = "Ridgeback", name = "Ridgeback Pickup", class = "C3", kind = "Dealer", price = 350000, blurb = "Off-road pickup with big tyres" },
	-- round 47: the new cars (prices set by the creator in round 50)
	{ id = "VarroSS", name = "Varro SS", class = "C3", kind = "Dealer", price = 750000, blurb = "Classic muscle car with a big V8" },
	{ id = "Brackett", name = "Brackett Ranger", class = "C2", kind = "Dealer", price = 52000, blurb = "Tough old 4x4 for any road" },
	{ id = "Grandvale", name = "Grandvale Wagon", class = "C2", kind = "Dealer", price = 44000, blurb = "Big classic family wagon" },
	{ id = "FennickGT", name = "Fennick GT", class = "C2", kind = "Dealer", price = 200000, blurb = "Retro sports car with a V8" },
	{ id = "RaidenR4", name = "Raiden R4", class = "C3", kind = "Dealer", price = 900000, blurb = "Legendary turbo sports car" },
	{ id = "VosslerV5", name = "Vossler V5", class = "C3", kind = "Dealer", price = 420000, blurb = "Fast saloon with a V10" },
	{ id = "Nordberg200", name = "Nordberg 200", class = "C1", kind = "Dealer", price = 20000, blurb = "Tough old saloon that runs forever" },
	{ id = "Vossler5Classic", name = "Vossler 5 Classic", class = "C2", kind = "Dealer", price = 70000, blurb = "Sharp, quick 90s sports saloon" },
	{ id = "NordbergRoyale", name = "Nordberg S Royale", class = "C2", kind = "Dealer", price = 140000, blurb = "Big, quiet luxury saloon" },
	{ id = "LancasterContinental", name = "Lancaster Continental", class = "C2", kind = "Dealer", price = 220000, blurb = "Long, classic luxury coupe" },
	{ id = "ArkenRSAvant", name = "Arken RS Avant", class = "C3", kind = "Dealer", price = 420000, blurb = "Very fast family estate" },
	{ id = "SakumaSTR", name = "Sakuma STR", class = "C2", kind = "Dealer", price = 180000, blurb = "Rally-bred turbo hatchback" },
	{ id = "HanuHatch", name = "Hanu Hatch", class = "C1", kind = "Dealer", price = 18000, blurb = "Easy everyday family hatch" },
	{ id = "AldrenEstate", name = "Aldren Estate", class = "C3", kind = "Dealer", price = 210000, blurb = "Comfy estate with lots of space" },
	{ id = "VosslerTouring", name = "Vossler Touring", class = "C3", kind = "Dealer", price = 230000, blurb = "Smooth, fast family estate" },
	{ id = "VosslerClassic", name = "Vossler Classic", class = "C2", kind = "Dealer", price = 280000, blurb = "Classic fast saloon" },
	{ id = "HayatoHatch", name = "Hayato Hatch", class = "C2", kind = "Dealer", price = 50000, blurb = "Sporty modern hatchback" },
	{ id = "VenerraGTR", name = "Venerra GTR", class = "C4", kind = "Dealer", price = 2800000, blurb = "Wild hypercar built for speed" },
	{ id = "RaidenR5", name = "Raiden R5", class = "C4", kind = "Dealer", price = 1600000, blurb = "Turbo supercar with four-wheel drive" },
	{ id = "MarlowePGTR", name = "Marlowe P-GTR", class = "C4", kind = "Dealer", price = 3600000, blurb = "Track hypercar with a huge wing" },
	{ id = "HachiCoupe", name = "Hachi Coupe", class = "C2", kind = "Dealer", price = 160000, blurb = "Light, nimble classic coupe" },
	{ id = "NordalEstate", name = "Nordal Estate", class = "C2", kind = "Dealer", price = 48000, blurb = "Safe, comfy family estate" },
	{ id = "SakumaRally", name = "Sakuma Rally", class = "C2", kind = "Dealer", price = 320000, blurb = "Classic rally car" },
	{ id = "Tinley14", name = "Tinley 14", class = "C1", kind = "Dealer", price = 8000, blurb = "A real antique from 1914" },
	{ id = "Balthazar", name = "Balthazar Farm Truck", class = "C1", kind = "Dealer", price = 12000, blurb = "Old farm truck from 1936" },
	{ id = "HaruPickup", name = "Haru Pickup", class = "C2", kind = "Dealer", price = 62000, blurb = "Simple, tough old pickup" },
	{ id = "Cargomax", name = "Cargomax Van", class = "C1", kind = "Dealer", price = 16000, blurb = "Big van for big loads" },
	{ id = "AldrenGX", name = "Aldren GX", class = "C3", kind = "Dealer", price = 270000, blurb = "Fast and fancy big SUV" },
	{ id = "ValtierV16", name = "Valtier V16", class = "C4", kind = "Dealer", price = 8000000, blurb = "The fastest car in town" },
	{ id = "Valtier57", name = "Valtier 57 Atlantique", class = "C3", kind = "Dealer", price = 2500000, blurb = "Beautiful classic from 1936" },
	{ id = "CargomaxClassic", name = "Cargomax Classic", class = "C1", kind = "Dealer", price = 14000, blurb = "Old-school work van" },
	{ id = "ArdenteXK", name = "Ardente XK", class = "C4", kind = "Dealer", price = 3800000, blurb = "Track hypercar with wild fins" },
	{ id = "Titanor650", name = "Titanor 650", class = "C3", kind = "Dealer", price = 290000, blurb = "A huge truck for big jobs" },
	{ id = "Ridgerunner", name = "Ridgerunner", class = "C3", kind = "Dealer", price = 320000, blurb = "Off-road pickup for rough tracks" },
	{ id = "Morbius", name = "Morbius", class = "C4", kind = "Dealer", price = 4800000, blurb = "Super-fast hypercar with a big wing" },
	{ id = "MesaSUV", name = "Mesa SUV", class = "C2", kind = "Dealer", price = 58000, blurb = "Roomy family SUV" },
	{ id = "Trekker70", name = "Trekker 70", class = "C2", kind = "Dealer", price = 54000, blurb = "Tough pickup for rough roads" },

}

C.ById = {}
for _, c in C.Cars do C.ById[c.id] = c end

-- "Cascade,Blaze" -> { Cascade = true, Blaze = true }
function C.owned(str)
	local t = {}
	for id in string.gmatch(str or "", "[^,]+") do t[id] = true end
	return t
end

function C.hasStarter(str)
	for id in C.owned(str) do if C.ById[id] and C.ById[id].kind == "Starter" then return true end end
	return false
end

-- does a "C1_A,C1_M,..." licence list let you drive this class? (round 49: one licence per class,
-- automatic or manual doesn't matter any more)
function C.hasLicence(licences, class, transmission)
	local held = {}
	for id in string.gmatch(licences or "", "[^,]+") do held[id] = true end
	return held[class .. "_A"] == true or held[class .. "_M"] == true or held[class] == true
end

-- challenge progress for a player (works on the server and the client)
function C.progress(player, car)
	if not car.stat then return 1, 1 end
	local v = tonumber(player:GetAttribute(car.stat)) or 0
	return math.min(v, car.need), car.need
end

function C.challengeDone(player, car)
	local v, need = C.progress(player, car)
	return v >= need
end

-- "12 / 40" style text
function C.progressText(player, car)
	local v, need = C.progress(player, car)
	local function fmt(n)
		if car.stat == "TotalEarned" then
			local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
			return "$" .. s
		elseif car.stat == "DistanceKm" or car.stat == "BestStreakKm" then
			return string.format("%.1f km", n)
		end
		return tostring(math.floor(n))
	end
	return fmt(v) .. " / " .. fmt(need)
end

return C
