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
	-- added 2026-12-05 so every car can have its own sound (all checked to load)
	boxIdle = "rbxassetid://122594068546201", -- flat-four idle
	boxOn = "rbxassetid://85848683029460", -- flat-four on load ~7000 rpm
	i6On = "rbxassetid://123560215835181", -- straight-six on load ~4250 rpm
	t6On = "rbxassetid://70714435994116", -- turbo straight-six on load ~1900 rpm
	t6Accel = "rbxassetid://93053081729071", -- turbo straight-six accel ~6200 rpm
	v6Idle = "rbxassetid://140163575364310",
	v6Rev = "rbxassetid://116794796062104",
	eV8a = "rbxassetid://97906086586772", -- European V8 ~7500 rpm
	eV8b = "rbxassetid://72776970766283", -- European twin-turbo V8 ~6650 rpm
	eV8c = "rbxassetid://112139101534757", -- European V8 ~2000 rpm
	muscleV8 = "rbxassetid://97277259738690", -- supercharged muscle V8 ~5550 rpm
	v10Idle = "rbxassetid://102115123651905",
	v10Rev = "rbxassetid://112788200130980",
	v12Idle = "rbxassetid://99054629730259", -- V12 idle ~800 rpm
	v12Accel = "rbxassetid://115935139995512", -- V12 accel ~5500 rpm
	f6Idle = "rbxassetid://98808168156872", -- flat-six ~1000 rpm
	f6On6 = "rbxassetid://71969370426485", -- flat-six on load ~6000 rpm
	rotary = "rbxassetid://128413877845955", -- rotary loop
	vintIdle = "rbxassetid://9112919271", -- 1930s engine idle
	vintRun = "rbxassetid://9112919458", -- 1930s engine
	dieselCar = "rbxassetid://109335241194595", -- diesel car on load ~4200 rpm
	hyperIdle = "rbxassetid://2896057742", -- twin-turbo supercar idle
	hyperRev = "rbxassetid://127199580904544", -- twin-turbo race V8
	hybrid = "rbxassetid://129788077071168", -- small turbo race V6
	-- extra layers for the garage exhaust sounds
	turbo = "rbxassetid://111129464864453", -- turbo whistle (loop)
	bov = "rbxassetid://80323840254698", -- blow-off valve
	antilag = "rbxassetid://128953829609426", -- anti-lag bang
}

local P = {}
P.SOUND = SOUND
-- (5 Dec) the recordings are very different in loudness (measured with PlaybackLoudness in Studio), so each new
-- one gets a volume factor: idle layers brought to about 70, rev layers to about 130 (like the older sounds)
P.LOUD = {
	[SOUND.raceIdle] = 3,
	[SOUND.boxIdle] = 8, [SOUND.boxOn] = 0.31,
	[SOUND.i6On] = 1.25,
	[SOUND.t6On] = 8, [SOUND.t6Accel] = 1.0,
	[SOUND.v6Idle] = 0.97, [SOUND.v6Rev] = 0.48,
	[SOUND.eV8a] = 1.14, [SOUND.eV8b] = 1.59, [SOUND.eV8c] = 1.3,
	[SOUND.muscleV8] = 0.83,
	[SOUND.v10Idle] = 1.11, [SOUND.v10Rev] = 0.9,
	[SOUND.v12Idle] = 0.26, [SOUND.v12Accel] = 0.41,
	[SOUND.f6Idle] = 4.7, [SOUND.f6On6] = 0.96,
	[SOUND.rotary] = 0.4,
	[SOUND.vintIdle] = 1.27, [SOUND.vintRun] = 1.6,
	[SOUND.dieselCar] = 1.26,
	[SOUND.hyperIdle] = 0.85, [SOUND.hyperRev] = 1.4,
	[SOUND.hybrid] = 1.25,
}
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
	-- ===== added 2026-12-05: one sound per kind of engine =====
	-- flat-four (rally cars): off-beat burble
	Boxer = {
		name = "Flat-four",
		idle = { SOUND.boxIdle, 1.0 }, rev = { SOUND.boxOn, 0.5, 1.08 },
		eq = { 2, 1, 1 }, dist = 0.05, gain = 1.0, dip = 0.16, pops = true, idleRPM = 850, redline = 7500,
	},
	-- straight-six: smooth, silky howl
	Inline6 = {
		name = "Straight-six",
		idle = { SOUND.smoothIdle, 0.95 }, rev = { SOUND.i6On, 0.55, 1.6 },
		eq = { 1, 1, 1 }, dist = 0, gain = 0.95, dip = 0.14, pops = false, idleRPM = 800, redline = 7000,
	},
	-- turbo straight-six: deep, with a rush at the top
	Turbo6 = {
		name = "Turbo straight-six",
		idle = { SOUND.t6On, 0.6 }, rev = { SOUND.t6Accel, 0.45, 1.15 },
		eq = { 2, 1, 0 }, dist = 0, gain = 1.0, dip = 0.15, pops = true, idleRPM = 850, redline = 7200, turbo = 0.25,
	},
	-- V6: hard, busy note
	V6 = {
		name = "V6",
		idle = { SOUND.v6Idle, 1.0 }, rev = { SOUND.v6Rev, 0.62, 1.5 },
		eq = { 1, 2, 1 }, dist = 0.05, gain = 1.0, dip = 0.15, pops = true, idleRPM = 850, redline = 7000, turbo = 0.15,
	},
	-- American muscle V8: loud and lumpy
	Muscle = {
		name = "Muscle V8",
		idle = { SOUND.v8Idle, 0.95 }, rev = { SOUND.muscleV8, 0.5, 1.15 },
		eq = { 5, 1, -3 }, dist = 0.05, gain = 1.05, dip = 0.18, pops = true, idleRPM = 700, redline = 6500,
	},
	-- European V8: deep at the bottom, crisp at the top
	EuroV8 = {
		name = "European V8",
		idle = { SOUND.eV8c, 0.5 }, rev = { SOUND.eV8a, 0.42, 0.95 },
		eq = { 3, 1, 1 }, dist = 0, gain = 1.0, dip = 0.16, pops = true, idleRPM = 750, redline = 7000,
	},
	-- big quiet luxury engine: almost silent at idle, soft wave of power
	Luxury = {
		name = "Luxury V12",
		idle = { SOUND.smoothIdle, 0.85 }, rev = { SOUND.eV8b, 0.45, 0.95 },
		eq = { 3, -2, -8 }, dist = 0, gain = 0.6, dip = 0.06, pops = false, idleRPM = 650, redline = 6200,
	},
	-- V10: high, sharp wail
	V10 = {
		name = "V10",
		idle = { SOUND.v10Idle, 1.0 }, rev = { SOUND.v10Rev, 0.6, 1.45 },
		eq = { 0, 2, 3 }, dist = 0.08, gain = 1.05, dip = 0.18, pops = true, idleRPM = 900, redline = 8500,
	},
	-- V12: smooth scream
	V12 = {
		name = "V12",
		idle = { SOUND.v12Idle, 1.05 }, rev = { SOUND.v12Accel, 0.5, 1.5 },
		eq = { 1, 1, 3 }, dist = 0.04, gain = 1.05, dip = 0.18, pops = true, idleRPM = 900, redline = 8500,
	},
	-- flat-six: raspy, rises to a howl
	Flat6 = {
		name = "Flat-six",
		idle = { SOUND.f6Idle, 0.9 }, rev = { SOUND.f6On6, 0.5, 1.45 },
		eq = { 0, 2, 3 }, dist = 0.08, gain = 1.0, dip = 0.17, pops = true, idleRPM = 900, redline = 8500,
	},
	-- rotary: buzzy "brap"
	Rotary = {
		name = "Rotary",
		idle = { SOUND.rotary, 0.5 }, rev = { SOUND.rotary, 0.55, 1.7 },
		eq = { 0, 2, 2 }, dist = 0.1, gain = 1.0, dip = 0.15, pops = true, idleRPM = 900, redline = 8500,
	},
	-- 1910s-1930s engines: slow, chuggy, low revs
	Vintage = {
		name = "Vintage",
		idle = { SOUND.vintIdle, 1.0 }, rev = { SOUND.vintRun, 0.95, 1.6 },
		eq = { 3, 0, -4 }, dist = 0, gain = 0.85, dip = 0.1, pops = false, idleRPM = 500, redline = 3200,
	},
	-- diesel cars and pickups: grumbly, low redline
	DieselCar = {
		name = "Diesel car",
		idle = { SOUND.dieselIdle, 1.05 }, rev = { SOUND.dieselCar, 0.5, 1.1 },
		eq = { 3, 1, -3 }, dist = 0.03, gain = 0.95, dip = 0.12, pops = false, idleRPM = 780, redline = 4800, turbo = 0.12,
	},
	-- hypercars: twin-turbo race engine
	Hyper = {
		name = "Hypercar",
		idle = { SOUND.hyperIdle, 1.0 }, rev = { SOUND.hyperRev, 0.55, 1.5 },
		eq = { 2, 2, 3 }, dist = 0.1, gain = 1.1, dip = 0.2, pops = true, idleRPM = 950, redline = 8500, turbo = 0.2,
	},
	-- hybrids and concept cars: small turbo race engine, very high revs
	Hybrid = {
		name = "Hybrid race",
		idle = { SOUND.raceIdle, 0.9 }, rev = { SOUND.hybrid, 0.5, 1.3 },
		eq = { -1, 2, 4 }, dist = 0.05, gain = 1.0, dip = 0.15, pops = false, idleRPM = 1000, redline = 9000, turbo = 0.2,
	},
}

-- Garage "Sound" mod (CarLooks kind "A"). Same order as CarLooks.EXHAUST_SOUNDS; 0 = stock.
--   vol = louder/quieter, eq = tone added to the engine's own tone, dist = extra rasp, pitch = a touch higher/lower,
--   valve = quiet at low revs, loud at high revs, pops = crackles on lift-off ("burble" = lots, from lower revs),
--   antilag = bangs while off the gas at high revs, turbo = whistle + blow-off
P.EXHAUST = {
	{ name = "Touring", vol = 0.7, eq = { 0, -2, -6 }, dist = 0 },
	{ name = "Sport", vol = 1.15, eq = { 1, 1, 2 }, dist = 0.05 },
	{ name = "Valved", vol = 1.0, eq = { 2, 1, 2 }, dist = 0.05, valve = true },
	{ name = "Muffler delete", vol = 1.3, eq = { 3, 2, 1 }, dist = 0.12, pops = true },
	{ name = "Straight pipe", vol = 1.45, eq = { 2, 3, 4 }, dist = 0.25, pops = true },
	{ name = "Titanium race", vol = 1.3, eq = { -2, 2, 7 }, dist = 0.15, pitch = 1.04, pops = true },
	{ name = "Burble tune", vol = 1.2, eq = { 3, 1, 0 }, dist = 0.08, pops = "burble" },
	{ name = "Rally anti-lag", vol = 1.25, eq = { 2, 2, 2 }, dist = 0.1, antilag = true, turbo = 0.35 },
	{ name = "Turbo kit", vol = 1.05, eq = { 0, 1, 2 }, dist = 0.03, turbo = 0.6 },
}
P.DEFAULT_BY_CLASS = { C1 = "Small", C2 = "Smooth", C3 = "Sports", C4 = "V8" }
P.AI_MIX = { "Small", "Small", "Small", "Smooth", "Smooth", "Smooth", "DieselCar", "Diesel", "Inline6", "V6", "Muscle", "Boxer", "Luxury" }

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
