-- Economy (round 50): money settings in one place.
-- PAY_SCALE: every way to earn money was made 5x bigger when cars got real prices (creator 2026-11-17).
-- Driving cash: $40 per km x class factor, long-drive bonus +10% every 2 km, up to x2 after 20 km.
local E = {}

E.PAY_SCALE = 5

E.DRIVE_PER_KM = 40
E.CLASS_FACTOR = { C1 = 1, C2 = 1.5, C3 = 2.5, C4 = 4 }
E.BONUS_STEP_KM = 2      -- every 2 km of non-stop driving...
E.BONUS_PER_STEP = 0.10  -- ...adds +10%
E.BONUS_MAX = 2          -- up to x2 (after 20 km)
E.MIN_SPEED = 15         -- studs/s; slower than this does not count (walking pace is ~16)
E.STOP_RESET = 20        -- seconds stopped (or off road) before the bonus resets
E.CRASH_SPEED = 25       -- a sudden speed loss bigger than this resets the bonus

function E.bonusFor(streakKm)
	local steps = math.floor((streakKm or 0) / E.BONUS_STEP_KM)
	return math.min(E.BONUS_MAX, 1 + steps * E.BONUS_PER_STEP)
end

-- scale the money fields of a list of job definitions (in place, once)
function E.scaleJobs(list, fields)
	for _, j in list do
		if type(j) == "table" and not j.__scaled then
			for _, f in fields do
				local v = j[f]
				if type(v) == "number" then
					j[f] = v * E.PAY_SCALE
				elseif type(v) == "table" and #v == 2 then
					j[f] = { v[1] * E.PAY_SCALE, v[2] * E.PAY_SCALE }
				end
			end
			j.__scaled = true
		end
	end
end

return E
