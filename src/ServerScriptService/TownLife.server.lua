-- TownLife: small things to do around town (server side). Props and marks come from
-- ServerStorage.DevTools.TownLifeBuilder (tag "Interact", attribute Interact = kind).
--
--   FuelBay   FuelUp petrol station: stop at a pump, "Full service" ($5). Sam the attendant walks over,
--             fills the car (nozzle + hose), cleans the windscreen and waves you off. +15 XP, badges.
--   Tyres     air post at FuelUp: check tyre pressure (driving, free, a little XP every 10 minutes)
--   ATM       cash machines (FuelUp, Bank): shows your money, total earned, deliveries, level
--   IceLolly  FuelUp freezer ($3)        Vend   vending machines ($2, a can drops into the tray)
--   Fountain  wishing fountains (park, spawn plaza): toss a coin ($1) - a wish, a lucky star or $10 back
--   Ducks     Central Park pond: feed the ducks, they paddle over (free)
--   Shop      shop doors: food and drinks to buy (coffee gives +25% XP for 5 minutes), free fun at others
--   Doorbell  house front doors: ring it and see who answers
--   IceCreamVan  Central Park ($3)   Hoops  Central Park basketball court (5 in a row = badge)
--   Busker    High Street Square: a guitarist playing; tip them $1
--   Groceries Big Basket checkouts (walk-in supermarket, automatic doors)   DriveThru  Big Bite window (from your car)
--   Corner Cafe: walk in, buy at the counter, sit at the tables
-- XP from town things is capped (80 XP per 10 minutes) so it can't be farmed; deliveries stay the way to level up.
-- Pop-ups, the ATM card, the fill-up progress and the small effects are drawn by StarterPlayerScripts.TownLifeClient.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local P = require(game.ServerStorage:WaitForChild("Progression"))
local Outfits = require(game.ServerStorage:WaitForChild("PedestrianOutfits"))

local remote = ReplicatedStorage:FindFirstChild("TownLife") or Instance.new("RemoteEvent")
remote.Name = "TownLife"
remote.Parent = ReplicatedStorage
local townEv = game.ServerStorage:FindFirstChild("TownEvent") or Instance.new("BindableEvent")
townEv.Name = "TownEvent"
townEv.Parent = game.ServerStorage

local V = Vector3.new
local SOUNDS = {
	Doorbell = 1414945022, Coin = 9113704038, Splash = 9117949159, Quack = 9068554227,
	Vend = 119088326165471, Till = 18264787819, Pump = 9114833946,
	Chime = 5371948450, Bounce = 377958030, Cheer = 128868300852541, Guitar = 15675051846,
}
local function playAt(part, key, vol, speed, looped)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. SOUNDS[key]
	s.Volume = vol or 0.6
	s.PlaybackSpeed = speed or 1
	s.Looped = looped or false
	s.RollOffMinDistance = 5
	s.RollOffMaxDistance = 55
	s.Parent = part
	s:Play()
	if not looped then Debris:AddItem(s, 10) end
	return s
end

local function toast(player, icon, title, text, sub)
	remote:FireClient(player, "Toast", { icon = icon, title = title, text = text, sub = sub })
end
local function pick(t) return t[math.random(1, #t)] end

---------------------------------------------------------------- money, XP, cooldowns
local xpWindow = {}
local function townXP(player, n, reason)
	local w = xpWindow[player]
	local now = os.clock()
	if not w or now - w.t0 > 600 then w = { t0 = now, got = 0 }; xpWindow[player] = w end
	local give = math.min(n, 80 - w.got)
	if give <= 0 then return 0 end
	w.got += give
	local _, xp = P.reward(player, { xp = give, reason = reason, quiet = true })
	return xp
end
local function pay(player, cost)
	if cost <= 0 then return true end
	if (player:GetAttribute("Money") or 0) < cost then
		toast(player, "💸", "Not enough money", "You need $" .. cost .. ". Deliveries are a good way to earn some!")
		return false
	end
	P.addMoney(player, -cost, "Town")
	return true
end
local function subText(cost, xp)
	local t = {}
	if cost and cost > 0 then table.insert(t, "-$" .. cost) end
	if xp and xp > 0 then table.insert(t, "+" .. xp .. " XP") end
	return #t > 0 and table.concat(t, "   ") or nil
end
local cool = {}
local function ready(player, key, secs)
	cool[player] = cool[player] or {}
	local t = cool[player][key]
	if t and os.clock() - t < secs then return false end
	cool[player][key] = os.clock()
	return true
end
Players.PlayerRemoving:Connect(function(p) cool[p] = nil; xpWindow[p] = nil end)

local function seatOf(player)
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return h and h.SeatPart
end

---------------------------------------------------------------- shops
-- food and drink: pay, small XP. Others: free fun (XP only now and then).
local SHOPS = {
	["Corner Cafe"] = { action = "Buy a coffee", cost = 4, xp = 5, icon = "☕", boost = { mult = 1.25, mins = 5 },
		lines = { "Coffee buzz! +25% XP for 5 minutes.", "A flat white to go. +25% XP for 5 minutes!" } },
	["Sunny Bakery"] = { action = "Buy a sausage roll", cost = 3, xp = 8, icon = "🥐", lines = { "Warm, flaky and still hot from the oven!", "A fresh doughnut, too. They insisted." } },
	["Bubble Tea"] = { action = "Buy a bubble tea", cost = 4, xp = 8, icon = "🧋", lines = { "Brown sugar milk tea with extra pearls!", "Mango green tea. So refreshing." } },
	["Juice Bar"] = { action = "Buy a smoothie", cost = 4, xp = 8, icon = "🥤", lines = { "Berry blast smoothie, full of vitamins!", "Fresh orange juice, squeezed while you wait." } },
	["Ice Cream"] = { action = "Buy an ice cream", cost = 3, xp = 8, icon = "🍦", lines = { "Two scoops of chocolate. Brain freeze!", "Strawberry with sprinkles on top." } },
	["Pizza Place"] = { action = "Buy a pizza slice", cost = 4, xp = 10, icon = "🍕", lines = { "A huge slice of pepperoni. Delicious!", "Margherita, straight out of the oven." } },
	["Noodle House"] = { action = "Buy some noodles", cost = 5, xp = 12, icon = "🍜", lines = { "Steaming chicken noodle soup. Lovely.", "Spicy stir-fried noodles to go!" } },
	["Sushi Bar"] = { action = "Buy some sushi", cost = 6, xp = 12, icon = "🍣", lines = { "A salmon sushi box. Fresh!", "Six pieces of maki and some edamame." } },
	["Fish & Chips"] = { action = "Buy fish & chips", cost = 5, xp = 12, icon = "🐟", lines = { "Crispy fish, chunky chips, salt and vinegar.", "Wrapped up nice and warm." } },
	["Kebab House"] = { action = "Buy a wrap", cost = 5, xp = 12, icon = "🌯", lines = { "A chicken wrap with extra garlic sauce.", "Falafel wrap, nice and spicy." } },
	["Corner Shop"] = { action = "Buy a snack", cost = 2, xp = 5, icon = "🍫", lines = { "A chocolate bar for the road.", "A bag of crisps and a fizzy drink." } },
	["Post Office"] = { action = "Post a letter", cost = 1, xp = 5, icon = "✉️", lines = { "Your letter is on its way!", "First class stamp, it'll arrive tomorrow." } },
	["Flower Shop"] = { action = "Buy some flowers", cost = 5, xp = 8, icon = "💐", lines = { "A bunch of sunflowers. Someone will be happy!", "Red roses, beautifully wrapped." } },
	["Town Pharmacy"] = { action = "Buy plasters", cost = 2, xp = 4, icon = "🩹", lines = { "Always good to keep some in the car.", "And some travel sweets for long drives." } },
	["Hair Salon"] = { action = "Get a new style", cost = 8, xp = 10, icon = "💇", lines = { "A whole new look. Fabulous!", "Wash, cut and blow-dry. Lovely." } },
	["Games Shop"] = { action = "Play the arcade", cost = 2, xp = 6, icon = "🕹️", arcade = true },
	["Pet Shop"] = { action = "Say hi to the puppies", cost = 0, xp = 3, cooldown = 300, icon = "🐶", lines = { "A puppy wags its tail at you!", "A kitten purrs and rubs against the glass.", "A parrot says \"Drive safe!\"" } },
	["Fitness Gym"] = { action = "Quick workout", cost = 0, xp = 5, cooldown = 300, icon = "💪", lines = { "20 push-ups done. Feel the burn!", "A quick run on the treadmill. Phew!" } },
	["Book Nook"] = { action = "Browse the books", cost = 0, xp = 3, cooldown = 300, icon = "📚", lines = { "You flick through \"The Highway Code\". Gripping.", "A book about classic cars catches your eye." } },
	-- Big Basket Centre (29 Nov 2026)
	["Mall Pharmacy"] = { action = "Buy plasters", cost = 2, xp = 4, icon = "🩹", lines = { "Always good to keep some in the car.", "And a bottle of water for the drive." } },
	["Phone Shop"] = { action = "Look at the phones", cost = 0, xp = 3, cooldown = 300, icon = "📱", lines = { "So many phones. Yours still works fine!", "The new one has a really good camera." } },
	["Clothes Shop"] = { action = "Try something on", cost = 0, xp = 3, cooldown = 300, icon = "👕", lines = { "Looking sharp! Maybe next time.", "A comfy hoodie. Very tempting." } },
	["Sports Shop"] = { action = "Try the treadmill", cost = 0, xp = 5, cooldown = 300, icon = "👟", lines = { "A quick jog on the treadmill. Phew!", "These running shoes feel like clouds." } },
	["Toy Shop"] = { action = "Play with the toys", cost = 0, xp = 3, cooldown = 300, icon = "🧸", lines = { "The toy train goes round and round. Choo choo!", "You build a tiny race car out of blocks." } },
	["Books & Gifts"] = { action = "Browse the books", cost = 0, xp = 3, cooldown = 300, icon = "📚", lines = { "A book about road trips catches your eye.", "You read a few pages on the comfy sofa." } },
	["Beauty & Hair"] = { action = "Get a new style", cost = 8, xp = 10, icon = "💇", lines = { "A whole new look. Fabulous!", "Wash, cut and blow-dry. Lovely." } },
	["Tech Store"] = { action = "Try the new laptop", cost = 0, xp = 3, cooldown = 300, icon = "💻", lines = { "Super fast! You play a racing game for a bit.", "The big TV wall shows a car advert. Nice." } },
	["Mall Café"] = { action = "Buy a coffee", cost = 4, xp = 5, icon = "☕", boost = { mult = 1.25, mins = 5 },
		lines = { "Coffee buzz! +25% XP for 5 minutes.", "An iced latte to go. +25% XP for 5 minutes!" } },
	["Candy Shop"] = { action = "Buy some sweets", cost = 2, xp = 5, icon = "🍬", lines = { "A bag of pick and mix. Sugar rush!", "Sour sweets. Your face goes all funny." } },
	["Noodle Bar"] = { action = "Buy some noodles", cost = 5, xp = 12, icon = "🍜", lines = { "Steaming noodle soup. Lovely.", "Fried noodles with extra chilli!" } },
	["Burger Stop"] = { action = "Buy a burger", cost = 6, xp = 12, icon = "🍔", lines = { "A big juicy burger and fries.", "Cheeseburger with extra pickles!" } },
	["Pizza Corner"] = { action = "Buy a pizza slice", cost = 4, xp = 10, icon = "🍕", lines = { "A huge cheesy slice. Delicious!", "Garlic bread on the side, too." } },
	["Chicken Rice"] = { action = "Buy chicken rice", cost = 5, xp = 12, icon = "🍗", lines = { "Tender chicken and fragrant rice. Shiok!", "Roast chicken rice with chilli sauce." } },
	["Ice Cream Bar"] = { action = "Buy an ice cream", cost = 3, xp = 8, icon = "🍨", lines = { "Two scoops of chocolate. Brain freeze!", "A sundae with sprinkles on top." } },
	["Drinks Bar"] = { action = "Buy a drink", cost = 2, xp = 5, icon = "🥤", lines = { "An ice cold lemonade.", "A strawberry milkshake. Yum!" } },
	["Arcade"] = { action = "Play the arcade", cost = 2, xp = 6, icon = "🕹️", arcade = true },
	["Play Area"] = { action = "Go down the slide", cost = 0, xp = 3, cooldown = 300, icon = "🛝", lines = { "Wheee! That was fast.", "You jump into the ball pit. So many balls!" } },
}
local BROWSE = {
	"You have a look around. Nothing you need today.", "The staff say hello. Nice place!", "Window shopping is free!",
	"You spot something you like... maybe next time.",
}
local function shopConf(name)
	return SHOPS[name] or { action = "Have a look", cost = 0, xp = 2, cooldown = 600, icon = "🛍️", lines = BROWSE, browse = true }
end
local arcadeBest = {}
local function useShop(player, part)
	local name = part:GetAttribute("ShopName") or "Shop"
	local s = shopConf(name)
	if s.cost > 0 then
		if not ready(player, "shop:" .. name, 12) then
			toast(player, s.icon, name, "You were just in here! Give it a moment.")
			return
		end
		if not pay(player, s.cost) then cool[player]["shop:" .. name] = nil return end
		playAt(part, "Till", 0.45)
		local xp = townXP(player, s.xp, name)
		local line
		if s.arcade then
			local score = math.random(12, 999) * 100
			local best = arcadeBest[player] or 0
			line = "You scored " .. score .. (score > best and best > 0 and ". NEW HIGH SCORE!" or (best > 0 and (". Best today: " .. best) or "!"))
			arcadeBest[player] = math.max(best, score)
		else
			line = pick(s.lines)
		end
		if s.boost then
			player:SetAttribute("XPBoostMult", s.boost.mult)
			player:SetAttribute("XPBoostUntil", os.time() + s.boost.mins * 60)
		end
		toast(player, s.icon, name, line, subText(s.cost, xp))
	else
		local fresh = ready(player, "shop:" .. name, s.cooldown or 300)
		local xp = fresh and townXP(player, s.xp, name) or 0
		toast(player, s.icon, name, pick(s.lines), subText(0, xp))
	end
	townEv:Fire(player, "Spot", name)
end

---------------------------------------------------------------- doorbells
local REPLIES = {
	"Nobody's home.", "A dog starts barking inside! 🐶", "\"Not today, thank you!\"", "\"Is that my pizza?\"",
	"\"Just a minute!\" ...nobody comes.", "You hear someone tiptoeing away from the door.", "A cat stares at you through the window. 🐱",
	"\"Hello? Who's there?\"", "\"Lovely day for a drive, isn't it?\"", "\"If it's a parcel, leave it on the step please!\"",
	"A baby starts crying. Oops.", "\"We already have a car, thanks!\"",
}
local doorCool = {}
local function ringDoor(player, door)
	if doorCool[door] and os.clock() - doorCool[door] < 5 then return end
	if not ready(player, "doorbell", 2) then return end
	doorCool[door] = os.clock()
	playAt(door, "Doorbell", 0.7)
	townEv:Fire(player, "Doorbell", "Doorbell")
	task.delay(1.8, function()
		if player.Parent then toast(player, "🔔", "Ding dong!", pick(REPLIES)) end
	end)
end

---------------------------------------------------------------- fountains, ducks, vending, freezer, ATM, tyres
local function tossCoin(player, basin)
	if not ready(player, "coin", 6) then return end
	if not pay(player, 1) then cool[player].coin = nil return end
	local head = player.Character and player.Character:FindFirstChild("Head")
	local r = basin.Size.Y / 2 * 0.6 -- upright cylinder: diameter is Size.Y
	local a = math.random() * math.pi * 2
	local to = basin.Position + V(math.cos(a) * r, basin.Size.X / 2 + 0.2, math.sin(a) * r)
	remote:FireAllClients("Coin", { from = head and head.Position or basin.Position, to = to })
	playAt(basin, "Coin", 0.5)
	task.delay(0.7, function() playAt(basin, "Splash", 0.4, 1.3) end)
	task.delay(0.9, function()
		if not player.Parent then return end
		local roll = math.random()
		if roll < 0.08 then
			P.addMoney(player, 50, "Fountain")
			toast(player, "🍀", "Jackpot!", "Your wish came true: you find $50 by the fountain!", "+$50")
		elseif roll < 0.3 then
			local xp = townXP(player, 8, "Fountain")
			toast(player, "🌠", "Lucky!", "A shooting star flashes overhead... lucky you!", subText(1, xp))
		else
			local xp = ready(player, "coinxp", 60) and townXP(player, 3, "Fountain") or 0
			toast(player, "🤞", "Wishing fountain", pick({ "You make a wish...", "Plop! Wish made.", "The coin sparkles as it sinks." }), subText(1, xp))
		end
		townEv:Fire(player, "Coin", "Fountain")
	end)
end

local function feedDucks(player, spot)
	if not ready(player, "ducks", 15) then
		toast(player, "🦆", "Duck pond", "The ducks are still munching!")
		return
	end
	local ducks = spot.Parent
	local centre = ducks:GetAttribute("Centre")
	local r = ducks:GetAttribute("Radius") or 20
	local target = centre and (centre + (V(spot.Position.X, centre.Y, spot.Position.Z) - centre).Unit * (r - 4)) or spot.Position
	remote:FireAllClients("Ducks", { model = ducks, target = target })
	task.delay(1.2, function() playAt(spot, "Quack", 0.6) end)
	task.delay(2.4, function() playAt(spot, "Quack", 0.5, 1.15) end)
	local xp = ready(player, "ducksxp", 300) and townXP(player, 4, "Ducks") or 0
	toast(player, "🦆", "Duck pond", "You scatter some duck food. They come paddling over. Quack!", subText(0, xp))
	townEv:Fire(player, "Ducks", "DuckPond")
end

local function vend(player, body)
	if not ready(player, "vend", 4) then return end
	if not pay(player, 2) then cool[player].vend = nil return end
	playAt(body, "Vend", 0.6)
	local tray
	for _, p in body.Parent:GetChildren() do if p:GetAttribute("Drop") then tray = p end end
	remote:FireAllClients("Vend", { tray = tray, brand = body:GetAttribute("Brand") })
	local xp = townXP(player, 4, "Vending")
	local brand = body:GetAttribute("Brand") == "AQUA" and "AquaPure" or "FIZZ!"
	toast(player, "🥤", brand, pick({ "Ice-cold and fizzy. Ahh!", "Just what you needed.", "Clunk! Your drink drops into the tray." }), subText(2, xp))
	townEv:Fire(player, "Spot", "Vending")
end

local function iceLolly(player, part)
	if not ready(player, "lolly", 10) then return end
	if not pay(player, 3) then cool[player].lolly = nil return end
	playAt(part, "Till", 0.45)
	local xp = townXP(player, 6, "Ice lolly")
	toast(player, "🍦", "FuelUp shop", pick({ "A strawberry ice lolly. Brain freeze!", "An orange lolly, perfect on a sunny day." }), subText(3, xp))
	townEv:Fire(player, "Spot", "FuelUpShop")
end

local function atm(player)
	remote:FireClient(player, "ATM", {
		money = player:GetAttribute("Money") or 0, earned = player:GetAttribute("TotalEarned") or 0,
		deliveries = player:GetAttribute("Deliveries") or 0, level = player:GetAttribute("Level") or 1,
		title = player:GetAttribute("Title") or "", boost = math.max(0, (player:GetAttribute("XPBoostUntil") or 0) - os.time()),
	})
	townEv:Fire(player, "Spot", "ATM")
end

local function tyres(player)
	local seat = seatOf(player)
	if not (seat and seat:IsA("VehicleSeat")) then
		toast(player, "🛞", "Air & water", "Drive up to the air post to check your tyres.")
		return
	end
	local xp = ready(player, "tyres", 600) and townXP(player, 5, "Tyres") or 0
	toast(player, "🛞", "Tyres checked", "All four tyres at 35 psi. Safe driving!", subText(0, xp))
	townEv:Fire(player, "Spot", "AirPost")
end

---------------------------------------------------------------- park and square: ice cream van, hoops, busker
local function iceCream(player, hatch)
	if not ready(player, "icecream", 10) then return end
	if not pay(player, 3) then cool[player].icecream = nil return end
	playAt(hatch, "Chime", 0.4)
	local xp = townXP(player, 6, "Ice cream van")
	toast(player, "🍦", "Mr Whippy's", pick({ "A 99 with a chocolate flake. Perfect!", "Mint choc chip with sprinkles!", "A rainbow slushie. Brain freeze!", "Strawberry swirl in a waffle cone." }), subText(3, xp))
	townEv:Fire(player, "Spot", "IceCreamVan")
end

local hoopStreak = {}
local function hoops(player, spot)
	if not ready(player, "hoops", 2.5) then return end
	local court = spot.Parent
	local rim = court:GetAttribute("RimPos")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (rim and root) then return end
	local dist = (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(rim.X, 0, rim.Z)).Magnitude
	local chance = math.clamp(0.75 - (dist - 6) * 0.03, 0.25, 0.75)
	local made = math.random() < chance
	remote:FireAllClients("Hoop", { from = root.Position + Vector3.new(0, 2.5, 0) + root.CFrame.LookVector, rim = rim, made = made })
	playAt(spot, "Bounce", 0.5)
	task.delay(1.1, function()
		if not player.Parent then return end
		if made then
			hoopStreak[player] = (hoopStreak[player] or 0) + 1
			townEv:Fire(player, "HoopMade")
			local n = hoopStreak[player]
			local xp = (n % 3 == 0) and townXP(player, 5, "Hoops") or 0
			if n >= 3 then playAt(spot, "Cheer", 0.35) end
			toast(player, "🏀", n >= 3 and ("On fire! " .. n .. " in a row!") or "Swish!", dist > 10 and "What a long shot!" or "Nothing but net.", subText(0, xp))
			if n == 5 then townEv:Fire(player, "Hoops5", "Court") end
		else
			hoopStreak[player] = 0
			toast(player, "🏀", "Clang!", pick({ "Off the rim. Try again!", "So close!", "Airball... nobody saw that." }))
		end
		townEv:Fire(player, "Spot", "Court")
	end)
end

local busker, buskerMusic
local function makeBusker()
	local square = workspace.Town:FindFirstChild("PocketSquare")
	local spot = square and square:FindFirstChild("BuskerSpot")
	if not spot then return end
	local m, root = Outfits.build(workspace:WaitForChild("TownStaff"), spot.CFrame, "street", "Busker")
	m.Name = "Busker"
	m:SetAttribute("Pose", "Strum")
	-- guitar across the body
	local torso = m:FindFirstChild("Torso")
	if torso then
		local function bit(name, size, off, colour, shape)
			local p = Instance.new("Part")
			p.Name = name; p.Size = size; p.Color = colour
			p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
			if shape then p.Shape = shape end
			p.CFrame = torso.CFrame * off
			local w = Instance.new("WeldConstraint"); w.Part0 = torso; w.Part1 = p; w.Parent = p
			p.Parent = m
			return p
		end
		local tilt = CFrame.Angles(0, 0, math.rad(-35))
		bit("GuitarBody", Vector3.new(1.5, 1.8, 0.45), CFrame.new(0.15, -0.55, -0.75) * tilt, Color3.fromRGB(170, 100, 45))
		bit("GuitarHole", Vector3.new(0.05, 0.5, 0.5), CFrame.new(0.15, -0.45, -1.0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(30, 20, 15), Enum.PartType.Cylinder)
		bit("GuitarNeck", Vector3.new(0.28, 2.2, 0.18), CFrame.new(-0.85, 0.75, -0.8) * tilt, Color3.fromRGB(80, 50, 30))
	end
	local head = m:FindFirstChild("Head")
	if head then
		buskerMusic = Instance.new("Sound")
		buskerMusic.SoundId = "rbxassetid://" .. SOUNDS.Guitar
		buskerMusic.Looped = true; buskerMusic.Volume = 0.35
		buskerMusic.RollOffMinDistance = 6; buskerMusic.RollOffMaxDistance = 45
		buskerMusic.Parent = head
		buskerMusic:Play()
	end
	busker = m
end
local function tipBusker(player, case)
	if not ready(player, "busker", 8) then return end
	if not pay(player, 1) then cool[player].busker = nil return end
	playAt(case, "Coin", 0.4)
	local xp = ready(player, "buskerxp", 300) and townXP(player, 4, "Busker") or 0
	if busker then
		busker:SetAttribute("Pose", "Wave")
		task.delay(2, function() if busker then busker:SetAttribute("Pose", "Strum") end end)
	end
	toast(player, "🎸", "Busker", pick({ "\"Cheers! This one's for you!\"", "\"Thank you! Any requests?\"", "The busker gives you a big thumbs up." }), subText(1, xp))
	townEv:Fire(player, "Spot", "Busker")
end

---------------------------------------------------------------- supermarket checkout, drive-through
local function groceries(player, belt)
	if not ready(player, "groceries", 15) then
		toast(player, "🛒", "Big Basket", "You've just done your shopping!")
		return
	end
	if not pay(player, 8) then cool[player].groceries = nil return end
	playAt(belt, "Till", 0.45)
	local xp = townXP(player, 10, "Groceries")
	toast(player, "🛒", "Big Basket", pick({ "Bread, milk, eggs and a big bag of crisps. Beep, beep, beep!", "A week's shopping, packed into bags for life.",
		"Fresh fruit, pasta and something nice for pudding.", "\"Do you have a loyalty card?\" ...not yet!" }), subText(8, xp))
	townEv:Fire(player, "Spot", "Supermarket")
end

local MEALS = {
	{ "🍔", "Big Bite burger meal", 6 }, { "🌯", "Chicken wrap and fries", 5 }, { "🍟", "Large fries and a milkshake", 5 }, { "🍔", "Double cheeseburger", 6 },
}
local dtBusy = false
local function driveThru(player, bay)
	local seat = seatOf(player)
	if not (seat and seat:IsA("VehicleSeat")) then
		toast(player, "🍔", "Big Bite", "The drive-through is for cars! Drive up to the window.")
		return
	end
	local car = seat.Parent
	local chassis = car and car.PrimaryPart
	if chassis and chassis.AssemblyLinearVelocity.Magnitude > 2 then
		toast(player, "🍔", "Big Bite", "Stop at the window first!")
		return
	end
	if dtBusy or not ready(player, "drivethru", 10) then return end
	local meal = pick(MEALS)
	if not pay(player, meal[3]) then cool[player].drivethru = nil return end
	dtBusy = true
	playAt(bay, "Till", 0.45)
	toast(player, "🍔", "Big Bite", "\"One " .. meal[2] .. "? Coming right up!\"", "-$" .. meal[3])
	local crew = workspace:FindFirstChild("TownStaff") and workspace.TownStaff:FindFirstChild("BigBiteCrew")
	if crew then crew:SetAttribute("Pose", "Serve") end
	task.delay(2.5, function()
		dtBusy = false
		if crew then crew:SetAttribute("Pose", "Wave"); task.delay(2, function() if crew.Parent then crew:SetAttribute("Pose", nil) end end) end
		if not player.Parent then return end
		local xp = townXP(player, 10, "Drive-through")
		toast(player, meal[1], "Order up!", "Here's your " .. meal[2] .. ". Enjoy, and drive safe!", subText(0, xp))
		townEv:Fire(player, "Spot", "DriveThru")
	end)
end

---------------------------------------------------------------- automatic sliding doors (supermarket)
task.spawn(function()
	local open = {}
	while true do
		task.wait(0.2)
		local chars = {}
		for _, pl in Players:GetPlayers() do
			local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			if r then table.insert(chars, r.Position) end
		end
		for _, d in CollectionService:GetTagged("AutoDoor") do
			local closed = d:GetAttribute("ClosedCF")
			if closed then
				local near = false
				for _, p in chars do if (p - closed.Position).Magnitude < 13 then near = true break end end
				if near ~= (open[d] == true) then
					open[d] = near
					local goal = near and (closed + d:GetAttribute("OpenOffset")) or closed
					game:GetService("TweenService"):Create(d, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { CFrame = goal }):Play()
					d.CanCollide = not near
				end
			end
		end
	end
end)

---------------------------------------------------------------- FuelUp full service
local station = workspace:WaitForChild("Town"):WaitForChild("OtherBuildings"):FindFirstChild("PetrolStation")
local staffFolder = workspace:FindFirstChild("TownStaff") or Instance.new("Folder")
staffFolder.Name = "TownStaff"
staffFolder.Parent = workspace
local attendant, attRoot, homeCF
local attBusy = false
local GREEN = Color3.fromRGB(30, 135, 80)

local function makeAttendant()
	local spot = station and station:FindFirstChild("AttendantSpot")
	if not spot then return end
	homeCF = spot.CFrame
	attendant, attRoot = Outfits.build(staffFolder, homeCF, "street", "Attendant")
	attendant.Name = "FuelUpAttendant"
	for _, p in attendant:GetDescendants() do
		if p:IsA("BasePart") and (p.Name == "Cap" or p.Name == "Peak") then p.Color = GREEN end
	end
	local torso = attendant:FindFirstChild("Torso")
	if torso then
		local badge = Instance.new("Part")
		badge.Name = "NameBadge"; badge.Size = V(0.5, 0.25, 0.05); badge.Color = Color3.new(1, 1, 1)
		badge.CanCollide, badge.CanQuery, badge.CanTouch, badge.Massless = false, false, false, true
		badge.CFrame = torso.CFrame * CFrame.new(-0.45, 0.45, -0.53)
		local w = Instance.new("WeldConstraint"); w.Part0 = torso; w.Part1 = badge; w.Parent = badge
		badge.Parent = attendant
	end
	local head = attendant:FindFirstChild("Head")
	if head then
		local bb = Instance.new("BillboardGui")
		bb.Name = "NameTag"; bb.Size = UDim2.fromOffset(120, 26); bb.StudsOffset = V(0, 2, 0); bb.MaxDistance = 45; bb.AlwaysOnTop = false
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1); t.BackgroundColor3 = GREEN; t.BackgroundTransparency = 0.15; t.TextColor3 = Color3.new(1, 1, 1)
		t.Font = Enum.Font.GothamBold; t.TextScaled = true; t.Text = "⛽ Sam · FuelUp"; t.Parent = bb
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0.4, 0); c.Parent = t
		bb.Parent = head
	end
end

local function walk(points, speed)
	for _, target in points do
		while attRoot and attRoot.Parent do
			local here = attRoot.Position
			local d = V(target.X - here.X, 0, target.Z - here.Z)
			if d.Magnitude < 0.25 then break end
			local dt = RunService.Heartbeat:Wait()
			local np = here + d.Unit * math.min(d.Magnitude, speed * dt)
			attRoot.CFrame = CFrame.lookAt(np, np + d.Unit)
			attendant:SetAttribute("Walk", speed)
		end
	end
	if attendant then attendant:SetAttribute("Walk", 0) end
end
local function face(pos)
	local here = attRoot.Position
	local d = V(pos.X - here.X, 0, pos.Z - here.Z)
	if d.Magnitude > 0.1 then attRoot.CFrame = CFrame.lookAt(here, here + d.Unit) end
end
local function inHand(name, size, colour, offset)
	local arm = attendant:FindFirstChild("RightArm")
	if not arm then return end
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.Color = colour
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.CFrame = arm.CFrame * offset
	local w = Instance.new("WeldConstraint"); w.Part0 = arm; w.Part1 = p; w.Parent = p
	p.Parent = attendant
	return p
end

local function carOf(seat)
	local m = seat.Parent
	while m and m ~= workspace and not CollectionService:HasTag(m, "Car") do m = m.Parent end
	return (m and m ~= workspace) and m or seat.Parent
end

local function fullService(player, bay)
	local seat = seatOf(player)
	if not (seat and seat:IsA("VehicleSeat")) then
		toast(player, "⛽", "FuelUp", "Drive your car up to a pump first.")
		return
	end
	local car = carOf(seat)
	local chassis = car and car.PrimaryPart
	if not chassis then return end
	local rel = bay.CFrame:PointToObjectSpace(chassis.Position)
	if math.abs(rel.X) > 3.6 or math.abs(rel.Z) > 7.5 then
		toast(player, "⛽", "FuelUp", "Park right next to the pump, then ask again.")
		return
	end
	if chassis.AssemblyLinearVelocity.Magnitude > 1.5 then
		toast(player, "⛽", "FuelUp", "Stop the car first!")
		return
	end
	if not attendant or not attRoot.Parent then makeAttendant() end
	if not attendant then return end
	if attBusy then
		toast(player, "⛽", "FuelUp", "Sam is busy with another car. Try again in a moment!")
		return
	end
	if not ready(player, "fuel", 5) then return end
	if not pay(player, 5) then return end
	attBusy = true
	-- hold the car still while it's being filled
	for _, p in car:GetDescendants() do
		if p:IsA("BasePart") then p.AssemblyLinearVelocity = Vector3.zero; p.AssemblyAngularVelocity = Vector3.zero end
	end
	chassis.Anchored = true
	car:SetAttribute("Servicing", true)
	playAt(bay, "Till", 0.4)
	remote:FireClient(player, "Service", { stage = "Coming" })
	toast(player, "⛽", "FuelUp", "Sam is on the way. Engine off and relax!", "-$5")

	local ok, err = pcall(function()
		local islandX, side, pumpZ = bay:GetAttribute("IslandX"), bay:GetAttribute("Side"), bay:GetAttribute("PumpZ")
		local y = homeCF.Position.Y
		local standX = islandX + side * 3.05
		local standZ = pumpZ + 2.6
		walk({ V(standX, y, homeCF.Position.Z), V(standX, y, standZ) }, 8)
		face(chassis.Position)
		-- take the nozzle from the pump on this side
		local nozzle, hose, best = nil, nil, math.huge
		for _, c in station:GetChildren() do
			if c:IsA("BasePart") and (c.Name == "Nozzle" or c.Name == "Hose") and math.abs(c.Position.X - (islandX + side * 1)) < 0.7 then
				local d = math.abs(c.Position.Z - pumpZ)
				if c.Name == "Nozzle" and d < best then nozzle, best = c, d end
			end
		end
		if nozzle then
			for _, c in station:GetChildren() do
				if c.Name == "Hose" and (c.Position - nozzle.Position).Magnitude < 2.5 then hose = c end
			end
		end
		local held = inHand("Nozzle", V(0.45, 1.2, 0.45), Color3.fromRGB(25, 25, 28), CFrame.new(0, -1.25, -0.25))
		local beam
		if nozzle and held then
			nozzle.Transparency = 1
			local a0 = Instance.new("Attachment"); a0.Name = "HoseStart"; a0.Parent = hose or nozzle
			a0.Position = V(0, (hose or nozzle).Size.Y / 2, 0)
			local a1 = Instance.new("Attachment"); a1.Name = "HoseEnd"; a1.Position = V(0, 0.5, 0); a1.Parent = held
			beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = a0, a1
			beam.Width0, beam.Width1 = 0.22, 0.22
			beam.Color = ColorSequence.new(Color3.fromRGB(20, 20, 22))
			beam.LightInfluence = 1
			beam.FaceCamera = true
			beam.Segments = 12
			beam.CurveSize0, beam.CurveSize1 = -1.5, 1
			beam.Texture = ""
			beam.Parent = held
		end
		attendant:SetAttribute("Pose", "Fill")
		local pump = playAt(chassis, "Pump", 0.22, 1.5, true)
		remote:FireClient(player, "Service", { stage = "Filling", time = 5 })
		task.wait(5)
		pump:Destroy()
		if beam then beam.Attachment0:Destroy() end
		if held then held:Destroy() end
		if nozzle then nozzle.Transparency = 0 end
		attendant:SetAttribute("Pose", nil)
		-- windscreen
		local size = car:GetExtentsSize()
		local length = math.max(size.X, size.Z)
		local ws = chassis.Position + chassis.CFrame.LookVector * (length * 0.12)
		walk({ V(standX, y, ws.Z) }, 6)
		face(ws)
		local squeegee = inHand("Squeegee", V(0.25, 0.25, 1.6), Color3.fromRGB(60, 160, 230), CFrame.new(0, -1.1, -0.2))
		attendant:SetAttribute("Pose", "Wipe")
		remote:FireClient(player, "Service", { stage = "Cleaning", time = 2.5 })
		task.wait(2.5)
		if squeegee then squeegee:Destroy() end
		attendant:SetAttribute("Pose", "Wave")
		remote:FireClient(player, "Service", { stage = "Done" })
	end)
	if not ok then warn("TownLife: full service went wrong: " .. tostring(err)) end

	-- let the car go
	if chassis.Parent then
		chassis.Anchored = false
		local s = car:FindFirstChild("DriverSeat", true)
		local d = s and s.Occupant and Players:GetPlayerFromCharacter(s.Occupant.Parent)
		if d then pcall(function() chassis:SetNetworkOwner(d) end) end
	end
	car:SetAttribute("Servicing", nil)
	if player.Parent then
		local _, xp = P.reward(player, { xp = 15, reason = "Full service", quiet = true })
		toast(player, "⛽", "All done!", "Tank full and windscreen sparkling. Have a safe drive!", subText(0, xp))
		townEv:Fire(player, "FillUp", "FuelUp")
	end
	task.wait(1.2)
	if attendant then
		attendant:SetAttribute("Pose", nil)
		local here = attRoot.Position
		walk({ V(here.X, here.Y, homeCF.Position.Z), homeCF.Position }, 7)
		attRoot.CFrame = homeCF
	end
	attBusy = false
end

---------------------------------------------------------------- prompts
local KINDS = {
	FuelBay = { action = "Full service", object = "FuelUp pump · $5", dist = 8, hold = 0.3, mode = "Driver", use = fullService },
	Tyres = { action = "Check tyre pressure", object = "Air & water · free", dist = 14, hold = 1, mode = "Driver", use = tyres },
	ATM = { action = "Check balance", object = "Cash machine", dist = 7, mode = "Foot", use = atm },
	IceLolly = { action = "Buy an ice lolly", object = "Freezer · $3", dist = 7, mode = "Foot", use = iceLolly },
	Vend = { action = "Buy a drink", object = "Vending machine · $2", dist = 7, mode = "Foot", use = vend },
	Fountain = { action = "Toss a coin", object = "Wishing fountain · $1", dist = 13, mode = "Foot", use = tossCoin },
	Ducks = { action = "Feed the ducks", object = "Duck pond", dist = 10, mode = "Foot", use = feedDucks },
	Doorbell = { action = "Ring the doorbell", object = "", dist = 6, mode = "Foot", use = ringDoor },
	Shop = { dist = 8, mode = "Foot", use = useShop },
	IceCreamVan = { action = "Buy an ice cream", object = "Ice cream van · $3", dist = 9, mode = "Foot", use = iceCream },
	Hoops = { action = "Shoot a hoop", object = "Basketball court", dist = 4, mode = "Foot", use = hoops },
	Busker = { action = "Tip the busker", object = "$1", dist = 8, mode = "Foot", use = tipBusker },
	Groceries = { action = "Do the weekly shop", object = "Big Basket checkout · $8", dist = 7, mode = "Foot", use = groceries },
	DriveThru = { action = "Order food", object = "Big Bite drive-through · $5-6", dist = 9, hold = 0.3, mode = "Driver", use = driveThru },
}

local function addPrompt(part)
	if not part:IsA("BasePart") or part:FindFirstChild("TownPrompt") then return end
	local kind = part:GetAttribute("Interact")
	local k = KINDS[kind]
	if not k then return end
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "TownPrompt"
	if kind == "Shop" then
		local s = shopConf(part:GetAttribute("ShopName"))
		pr.ActionText = s.action .. (s.cost > 0 and (" · $" .. s.cost) or "")
		pr.ObjectText = part:GetAttribute("ShopName") or ""
	else
		pr.ActionText = k.action
		pr.ObjectText = k.object
	end
	pr.MaxActivationDistance = k.dist
	pr.HoldDuration = k.hold or 0
	pr.RequiresLineOfSight = false
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr.GamepadKeyCode = Enum.KeyCode.ButtonX
	pr:SetAttribute("Mode", k.mode)
	pr.Parent = part
	CollectionService:AddTag(pr, "TownPrompt")
	pr.Triggered:Connect(function(player)
		local ok, err = pcall(k.use, player, part)
		if not ok then warn("TownLife " .. kind .. ": " .. tostring(err)) end
	end)
end

for _, p in CollectionService:GetTagged("Interact") do addPrompt(p) end
CollectionService:GetInstanceAddedSignal("Interact"):Connect(addPrompt)
task.spawn(makeAttendant)
task.spawn(makeBusker)
-- shop staff: supermarket cashiers, the café barista, the drive-through crew
task.spawn(function()
	local staffF = workspace:WaitForChild("TownStaff")
	local function staff(spot, outfit, name, pose)
		if not spot then return end
		local m = Outfits.build(staffF, spot.CFrame, "street", outfit)
		m.Name = name
		if pose then m:SetAttribute("Pose", pose) end
	end
	local sm = workspace.Town.OtherBuildings:FindFirstChild("Supermarket")
	local inside = sm and sm:FindFirstChild("Inside")
	if inside then
		local n = 0
		for _, c in inside:GetChildren() do
			if c.Name == "Checkout" then
				n += 1
				if n % 2 == 1 or c:GetAttribute("Staffed") then staff(c:FindFirstChild("CashierSpot"), "Cashier", "Cashier" .. n) end
			end
		end
	end
	for _, s in workspace.Town.Shops:GetChildren() do
		local cafe = s:FindFirstChild("Inside")
		if cafe and cafe:FindFirstChild("BaristaSpot") then staff(cafe.BaristaSpot, "Barista", "Barista") end
	end
	local rp = workspace.Town:FindFirstChild("RetailPark")
	local dt = rp and rp:FindFirstChild("BigBiteDriveThru")
	if dt then staff(dt:FindFirstChild("StaffSpot"), "BurgerCrew", "BigBiteCrew") end
end)
-- the ice cream seller in the van's hatch
task.spawn(function()
	local van = workspace.Town:FindFirstChild("Nature") and workspace.Town.Nature:FindFirstChild("CentralPark") and workspace.Town.Nature.CentralPark:FindFirstChild("IceCreamVan")
	local spot = van and van:FindFirstChild("VendorSpot")
	if not spot then return end
	local m = Outfits.build(staffFolder, spot.CFrame, "street", "Chef")
	m.Name = "IceCreamSeller"
	m:SetAttribute("Pose", "Serve")
end)
print(string.format("TownLife: %d things to use around town", #CollectionService:GetTagged("Interact")))
