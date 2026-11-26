-- Tuning (24 Nov 2026): performance upgrades for players' own cars (tuning shop part 1).
-- Plan: claude/tuning-battlepass-plan.md. Shared by the server (PlayerCarServer applies and sells) and the
-- garage screen (prices, before/after numbers).
--   E = Engine (Power + top speed), T = Turbo (Torque: pulling away), G = Tyres (grip), B = Brakes.
--   3 levels each, bought one at a time. Saved per car: player attribute CarTunes (JSON { carId = { E=, T=, G=, B= } }).
-- Upgrades are always worked out from the car's own original numbers (kept on the car as Base* attributes the first
-- time), so applying twice never stacks.

local T = {}

T.PARTS = {
	{ key = "E", name = "Engine", icon = "🔧", what = "Higher top speed" },
	{ key = "T", name = "Turbo", icon = "🌀", what = "Faster off the line" },
	{ key = "G", name = "Tyres", icon = "⭕", what = "More grip in corners" },
	{ key = "B", name = "Brakes", icon = "🛑", what = "Stop in a shorter distance" },
}
T.MAX = 3
-- multipliers for levels 1, 2, 3 (measured on the TuneDyno test track, 24 Nov):
--   Engine = top speed (+ a little power so the car can reach it): Miko 3 140 -> 157 after 32 s at level 3
--   Turbo = acceleration. Torque alone only matters below ~15 km/h (the power limit takes over above that)
--   and just spins the wheels, so the turbo mainly adds power: Miko 3 0-100 10.8 -> 9.1 s at level 3
T.TOP = { 1.04, 1.08, 1.12 }
T.ENGINE_POWER = { 1.03, 1.06, 1.09 }
T.TURBO_POWER = { 1.06, 1.12, 1.18 }
T.TORQUE = { 1.05, 1.10, 1.15 }
T.GRIP = { 1.42, 1.54, 1.66 } -- tyre friction (stock 1.3)
T.BRAKE = { 1.15, 1.30, 1.45 }
T.BASE_GRIP = 1.3
T.BASE_BRAKE = 3500
-- (24 Nov, creator ok) the Engine can't lift a car's top speed past its class limit, so an upgraded car never beats
-- the stock cars of the next class (C2 limit 245 < best stock C3 250; C3 limit 295 < slowest stock C4 300).
-- A car that's already near the limit still gets the Engine's extra power.
T.CLASS_TOP = { C1 = 175, C2 = 245, C3 = 295 }

-- price of each level = this share of the car's price (all 12 levels = 40%)
T.PRICE_SHARE = { 0.02, 0.03, 0.05 }
T.CLASS_PRICE = { C1 = 15000, C2 = 60000, C3 = 300000, C4 = 2000000 } -- cars with no dealer price
T.MIN_PRICE = 250

local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Catalogue = require(RS.CarSystem.CarCatalogue)
local Base = require(RS.CarSystem.CarTuning)

function T.classOf(id)
	local info = Catalogue.ById[id]
	return (info and info.class) or (Base[id] and Base[id].cls) or "C2"
end

-- top speed after the Engine level e (from the car's own top speed v)
function T.top(id, v, e)
	if not e or e <= 0 then return v end
	local up = v * T.TOP[e]
	local cap = T.CLASS_TOP[T.classOf(id)]
	if cap then up = math.min(up, math.max(v, cap)) end
	return up
end

function T.carPrice(id)
	local info = Catalogue.ById[id]
	if info and info.price and info.price > 0 then return info.price end
	local cls = (info and info.class) or (Base[id] and Base[id].cls) or "C2"
	return T.CLASS_PRICE[cls] or 60000
end

function T.price(id, level)
	local share = T.PRICE_SHARE[level]
	if not share then return nil end
	local p = T.carPrice(id) * share
	p = math.floor(p / 50 + 0.5) * 50
	return math.max(T.MIN_PRICE, p)
end

-- clean a tune table: only E/T/G/B, whole numbers 0-3
function T.clean(t)
	local out = {}
	if type(t) ~= "table" then t = {} end
	for _, p in T.PARTS do
		local v = tonumber(t[p.key]) or 0
		out[p.key] = math.clamp(math.floor(v), 0, T.MAX)
	end
	-- keep any looks (part B) as they are
	for k, v in t do if out[k] == nil and type(k) == "string" and #k <= 12 then out[k] = v end end
	return out
end

-- all of a player's tunes { carId = tune }
function T.decode(str)
	local ok, t = pcall(HttpService.JSONDecode, HttpService, str or "{}")
	if not ok or type(t) ~= "table" then return {} end
	return t
end
function T.of(player, id)
	return T.clean(T.decode(player:GetAttribute("CarTunes"))[id])
end

-- the numbers after upgrades (from the car's base numbers)
function T.numbers(id, tune)
	tune = T.clean(tune)
	local b = Base[id] or { P = 150000, T = 6000, V = 150, acc = 12 }
	local e, t, g, br = tune.E, tune.T, tune.G, tune.B
	return {
		power = b.P * (e > 0 and T.ENGINE_POWER[e] or 1) * (t > 0 and T.TURBO_POWER[t] or 1),
		top = T.top(id, b.V, e),
		torque = b.T * (t > 0 and T.TORQUE[t] or 1),
		grip = g > 0 and T.GRIP[g] or T.BASE_GRIP,
		brake = T.BASE_BRAKE * (br > 0 and T.BRAKE[br] or 1),
	}
end

-- put the upgrades on a car model (server). Remembers the car's own numbers the first time.
function T.apply(car, id, tune)
	tune = T.clean(tune)
	local function base(name, default)
		local k = "Base" .. name
		local v = car:GetAttribute(k)
		if v == nil then
			v = car:GetAttribute(name) or default
			car:SetAttribute(k, v)
		end
		return v
	end
	local e, t, g, br = tune.E, tune.T, tune.G, tune.B
	car:SetAttribute("Power", base("Power", 150000) * (e > 0 and T.ENGINE_POWER[e] or 1) * (t > 0 and T.TURBO_POWER[t] or 1))
	car:SetAttribute("MaxSpeed", T.top(id, base("MaxSpeed", 150), e))
	car:SetAttribute("Torque", base("Torque", 6000) * (t > 0 and T.TORQUE[t] or 1))
	car:SetAttribute("BrakeTorque", base("BrakeTorque", T.BASE_BRAKE) * (br > 0 and T.BRAKE[br] or 1))
	local grip = g > 0 and T.GRIP[g] or nil
	for _, w in car:GetChildren() do
		if w:IsA("BasePart") and w:GetAttribute("Front") ~= nil then
			local pp = w.CustomPhysicalProperties or PhysicalProperties.new(w.Material)
			local f0 = w:GetAttribute("BaseFriction")
			if f0 == nil then f0 = pp.Friction; w:SetAttribute("BaseFriction", f0) end
			local f = grip or f0
			if math.abs(pp.Friction - f) > 0.001 then
				w.CustomPhysicalProperties = PhysicalProperties.new(pp.Density, f, pp.Elasticity, pp.FrictionWeight, pp.ElasticityWeight)
			end
		end
	end
	car:SetAttribute("Tune", string.format("E%dT%dG%dB%d", e, t, g, br))
end

return T
