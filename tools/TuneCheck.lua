-- TuneCheck (24 Nov 2026): data checks for the tuning shop. Works in Edit (no Play needed).
--   local C = require(clone) ; print(C.run())
-- Checks, for every car in ServerStorage.PlayerCars:
--   * it has base numbers in CarTuning and the car model's attributes match them (Power, Torque, MaxSpeed)
--   * every level has a price: a whole number, >= MIN_PRICE, rounded to $50, rising with the level
--   * all 12 levels together cost about 40% of the car's price (35-45%)
--   * apply() on a copy gives the expected numbers, and applying again (or applying stock after maxed) never stacks
--   * maxed numbers stay sane: top speed <= 1.13 x stock, power <= 1.30 x stock, grip <= 1.7, no NaN
--   * clean() turns rubbish into zeros (bad JSON, negative, 7, "x", 2.6)

local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local C = {}

local function req(m) local c = m:Clone(); c.Parent = SS; local r = require(c); c:Destroy(); return r end

function C.run()
	local T = req(RS.CarSystem.Tuning)
	local Base = req(RS.CarSystem.CarTuning)
	local problems, cars = {}, 0
	local function bad(id, text) table.insert(problems, id .. ": " .. text) end
	local function nan(x) return x ~= x or x == math.huge or x == -math.huge end
	for _, src in SS.PlayerCars:GetChildren() do
		local id = src.Name
		cars += 1
		local b = Base[id]
		if not b then bad(id, "no CarTuning entry") continue end
		for attr, key in { Power = "P", Torque = "T", MaxSpeed = "V" } do
			local v = src:GetAttribute(attr)
			if not v or math.abs(v - b[key]) > 1 then bad(id, attr .. " on the model (" .. tostring(v) .. ") is not CarTuning's " .. tostring(b[key])) end
		end
		-- prices
		local total, last = 0, 0
		for lv = 1, T.MAX do
			local p = T.price(id, lv)
			if type(p) ~= "number" or nan(p) then bad(id, "price L" .. lv .. " is " .. tostring(p)) continue end
			if p < T.MIN_PRICE then bad(id, "price L" .. lv .. " below minimum") end
			if p % 50 ~= 0 then bad(id, "price L" .. lv .. " not rounded") end
			if p < last then bad(id, "price L" .. lv .. " cheaper than the level before") end
			last = p
			total += p * #T.PARTS
		end
		local share = total / T.carPrice(id)
		if share < 0.35 or share > 0.45 then
			-- (cheap cars hit the $250 minimum, so they can be a bit over)
			if not (share > 0.45 and T.carPrice(id) < 30000) then bad(id, string.format("all upgrades = %.0f%% of the car's price", share * 100)) end
		end
		-- apply on a copy
		local car = src:Clone()
		local max = { E = 3, T = 3, G = 3, B = 3 }
		T.apply(car, id, max)
		local p1, v1, t1, b1 = car:GetAttribute("Power"), car:GetAttribute("MaxSpeed"), car:GetAttribute("Torque"), car:GetAttribute("BrakeTorque")
		T.apply(car, id, max) -- again: must not stack
		if car:GetAttribute("Power") ~= p1 or car:GetAttribute("MaxSpeed") ~= v1 or car:GetAttribute("Torque") ~= t1 or car:GetAttribute("BrakeTorque") ~= b1 then bad(id, "applying twice stacks") end
		local n = T.numbers(id, max)
		if math.abs(n.power - p1) > 1 or math.abs(n.top - v1) > 0.01 then bad(id, "numbers() doesn't match apply()") end
		if v1 > b.V * 1.13 then bad(id, "maxed top speed too high") end
		if p1 > b.P * 1.30 then bad(id, "maxed power too high") end
		for _, x in { p1, v1, t1, b1 } do if nan(x) then bad(id, "NaN after apply") end end
		local wheels, gripOk = 0, true
		for _, w in car:GetChildren() do
			if w:IsA("BasePart") and w:GetAttribute("Front") ~= nil then
				wheels += 1
				local f = w.CustomPhysicalProperties and w.CustomPhysicalProperties.Friction or 0
				if math.abs(f - T.GRIP[3]) > 0.001 then gripOk = false end
			end
		end
		if wheels < 4 then bad(id, "only " .. wheels .. " wheels found for the tyres upgrade") end
		if not gripOk then bad(id, "tyre grip not set on every wheel") end
		-- back to stock
		T.apply(car, id, {})
		if math.abs(car:GetAttribute("Power") - b.P) > 1 or math.abs(car:GetAttribute("MaxSpeed") - b.V) > 0.01 then bad(id, "stock after maxed doesn't go back") end
		for _, w in car:GetChildren() do
			if w:IsA("BasePart") and w:GetAttribute("Front") ~= nil and math.abs(w.CustomPhysicalProperties.Friction - (w:GetAttribute("BaseFriction") or 1.3)) > 0.001 then bad(id, "grip doesn't go back to stock") break end
		end
		car:Destroy()
	end
	-- clean() with rubbish
	local c = T.clean({ E = -1, T = 7, G = "x", B = 2.6 })
	if c.E ~= 0 or c.T ~= 3 or c.G ~= 0 or c.B ~= 2 then bad("clean", "rubbish not cleaned: " .. c.E .. c.T .. c.G .. c.B) end
	if next(T.decode("{bad json")) ~= nil then bad("decode", "bad JSON not turned into {}") end
	return string.format("TuneCheck: %d cars, %d problems%s", cars, #problems, #problems > 0 and ("\n" .. table.concat(problems, "\n")) or "")
end

return C
