-- EngineProfiles: what each engine type sounds like (used by StarterPlayerScripts.EngineSounds).
-- A car's type comes from its EngineType attribute; if it has none, from its licence class (DEFAULT_BY_CLASS).
-- No electric cars in the game (creator's decision).
--
-- Each profile has two looping layers that cross-fade as the revs rise:
--   idle = { id, pitch at idle }          rev = { id, pitch at idle, pitch at redline }
--   eq = { low, mid, high } dB tone, dist = distortion amount (rasp), gain = overall loudness,
--   dip = how much the pitch drops on a gear change, pops = crackles when you lift off at high revs,
--   idleRPM / redline = used for AI cars (player cars send their real rpm).
-- Sounds: free Creator Store audio, checked to load (2026-11-11).

local SOUND = {
	carLoop = "rbxassetid://80317022777602", -- Roblox Resources "Car-Engine-Loop"
	smoothLoop = "rbxassetid://136646841190295", -- "Car_Engine_Sound"
	smoothIdle = "rbxassetid://83837581406857", -- "Car_Engine_Idle2"
	v8Load = "rbxassetid://96696023596925", -- "V8 Engine loop load1"
	v8Idle = "rbxassetid://109728542509172", -- "V8 454 Big Block ENG IDLE"
	raceIdle = "rbxassetid://76040561271027", -- "Race car engine idle"
	dieselIdle = "rbxassetid://100577176541951", -- "Looped Diesel Engine Rev at 800 RPM"
	dieselRev = "rbxassetid://108016481446629", -- "Looped Diesel Engine Rev at 2300 RPM"
}

local P = {}
P.SOUND = SOUND
P.PROFILES = {
	-- small 3/4-cylinder hatchbacks: buzzy, light
	Small = {
		name = "Small 4-cylinder",
		idle = { SOUND.carLoop, 0.62 }, rev = { SOUND.carLoop, 0.62, 1.95 },
		eq = { -4, 1, 3 }, dist = 0, gain = 0.9, dip = 0.14, pops = false, idleRPM = 850, redline = 6500,
	},
	-- smooth 4/6-cylinder sedans: quieter, deeper, no rasp
	Smooth = {
		name = "Smooth 6-cylinder",
		idle = { SOUND.smoothIdle, 0.9 }, rev = { SOUND.smoothLoop, 0.7, 1.7 },
		eq = { 2, 0, -5 }, dist = 0, gain = 0.75, dip = 0.1, pops = false, idleRPM = 750, redline = 6300,
	},
	-- V8 muscle: deep rumble, loud, crackles. (The rev sample turns into a harsh whine above ~1.3x speed,
	-- so it stops there; less rasp and fewer highs so long full-throttle runs stay smooth.)
	V8 = {
		name = "V8 muscle",
		idle = { SOUND.v8Idle, 0.95 }, rev = { SOUND.v8Load, 0.6, 1.28 },
		-- revVol: the V8 rev recording is ~7x louder than the others (measured), so it is turned well down
		-- or it clips into a harsh noise at full throttle
		eq = { 5, 0, -7 }, dist = 0, gain = 1.0, dip = 0.18, pops = false, idleRPM = 700, redline = 6000, topFade = 0.25, revVol = 0.3,
	},
	-- high-revving sports: sharp, screams at the top, crackles
	Sports = {
		name = "High-revving sports",
		idle = { SOUND.raceIdle, 0.85 }, rev = { SOUND.carLoop, 0.75, 2.45 },
		eq = { 0, 2, 5 }, dist = 0.22, gain = 1.05, dip = 0.2, pops = true, idleRPM = 950, redline = 8000,
	},
	-- diesel vans, buses, later trucks: low clatter, low redline
	Diesel = {
		name = "Diesel",
		idle = { SOUND.dieselIdle, 1.0 }, rev = { SOUND.dieselRev, 0.6, 1.45 },
		eq = { 4, 1, -3 }, dist = 0.05, gain = 1.0, dip = 0.12, pops = false, idleRPM = 750, redline = 4200,
	},
}
P.DEFAULT_BY_CLASS = { C1 = "Small", C2 = "Smooth", C3 = "Sports", C4 = "V8" }
P.AI_MIX = { "Small", "Small", "Smooth", "Smooth", "Diesel", "V8", "Sports" }

function P.typeOf(car)
	local t = car:GetAttribute("EngineType")
	if t and P.PROFILES[t] then return t end
	local n = car.Name:lower()
	if n:find("bus") or n:find("van") or n:find("truck") or n:find("lorry") then return "Diesel" end
	if n:find("taxi") then return "Smooth" end
	if car:GetAttribute("AITraffic") then
		-- the same AI car always sounds the same
		local n = 0
		for i = 1, #car.Name do n += string.byte(car.Name, i) end
		local ok, p = pcall(function() return car:GetPivot().Position end)
		if ok then n += math.floor(p.X + p.Z) end
		return P.AI_MIX[n % #P.AI_MIX + 1]
	end
	return P.DEFAULT_BY_CLASS[car:GetAttribute("LicenceClass") or "C1"] or "Small"
end

return P
