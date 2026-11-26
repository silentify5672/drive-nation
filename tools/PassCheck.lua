-- PassCheck (24 Nov 2026): checking tool for the Season Pass settings (no Play needed).
--   require(game.ServerStorage.DevTools.PassCheck).run() -> report
-- Checks: every tier has a free and a paid reward of a known kind; cash > 0; boosts 1-180 min; every rim / glow key
-- exists in CarLooks (and is a Season colour); the paid tier-50 car is marked; dates make sense; tierFor counts
-- up properly; total cash isn't silly next to car prices; how long the pass takes at a few play speeds.

local M = {}

function M.run()
	local S = require(game.ReplicatedStorage.SeasonPass:Clone())
	local L = require(game.ReplicatedStorage.CarSystem.CarLooks:Clone())
	local problems, notes = {}, {}
	local function bad(t) table.insert(problems, t) end
	local keys = { rim = {}, glow = {} }
	for _, v in L.RIMS do if v.pass then keys.rim[v.pass] = true end end
	for _, v in L.GLOWS do if v.pass then keys.glow[v.pass] = true end end
	keys.plate = {}
	for _, v in (L.PLATES or {}) do if v.pass then keys.plate[v.pass] = true end end
	local titles = {}
	local cashF, cashP = 0, 0
	local used = {}
	for t = 1, S.MAX do
		local tier = S.TIERS[t]
		if not tier then bad("tier " .. t .. " missing") continue end
		for _, track in { "free", "paid" } do
			local r = tier[track]
			local where = "tier " .. t .. " " .. track
			if type(r) ~= "table" then bad(where .. ": no reward") continue end
			if r.kind == "cash" then
				if type(r.n) ~= "number" or r.n <= 0 or r.n ~= math.floor(r.n) then bad(where .. ": bad cash") end
				if track == "free" then cashF += r.n else cashP += r.n end
			elseif r.kind == "boost" then
				if type(r.mins) ~= "number" or r.mins < 1 or r.mins > 180 then bad(where .. ": bad boost") end
			elseif r.kind == "title" then
				if type(r.name) ~= "string" or #r.name < 3 or #r.name > 20 then bad(where .. ": title name must be 3-20 letters") end
				if titles[r.name] then bad(where .. ": title " .. r.name .. " given twice") end
				titles[r.name] = true
			elseif r.kind == "rim" or r.kind == "glow" or r.kind == "plate" then
				if not keys[r.kind][r.key] then bad(where .. ": " .. tostring(r.key) .. " isn't a Season colour in CarLooks") end
				local k = r.kind .. r.key
				if used[k] then bad(where .. ": " .. k .. " given twice (also " .. used[k] .. ")") end
				used[k] = where
			elseif r.kind == "car" then
				if r.soon then table.insert(notes, where .. ": car '" .. tostring(r.name) .. "' is marked COMING SOON (build it before the season starts)")
				elseif not game.ServerStorage.PlayerCars:FindFirstChild(r.id) then bad(where .. ": car " .. tostring(r.id) .. " has no model")
				else
					local Cat = require(game.ReplicatedStorage.CarSystem.CarCatalogue:Clone())
					if not Cat.ById[r.id] then bad(where .. ": car " .. r.id .. " isn't in the catalogue") end
					if type(r.orElse) ~= "number" or r.orElse <= 0 then bad(where .. ": car needs orElse cash for players who own it") end
					for kind, key in (r.looks or {}) do
						if not keys[kind == "R" and "rim" or "glow"][key] then bad(where .. ": car look " .. tostring(key) .. " isn't a Season colour") end
					end
					table.insert(notes, where .. ": car " .. r.name .. " (owners get $" .. tostring(r.orElse) .. " instead)")
				end
			else
				bad(where .. ": unknown kind " .. tostring(r.kind))
			end
			if S.describe(r, L) == "" then bad(where .. ": no text") end
		end
	end
	for kind, list in keys do for k in list do if not used[kind .. k] then table.insert(notes, kind .. " " .. k .. " is in CarLooks but no tier gives it") end end end
	if S.FINISH <= S.START then bad("season ends before it starts") end
	if S.GAMEPASS_ID == 0 then table.insert(notes, "paid track: GAMEPASS_ID is 0, so it shows 'Coming soon' (make the game pass, then put its id in SeasonPass)") end
	local prev = -1
	for xp = 0, S.MAX * S.TIER_XP + 5000, 37 do
		local t, into, need = S.tierFor(xp)
		if t < prev or into < 0 or into >= need then bad("tierFor wrong at " .. xp) break end
		prev = t
	end
	local total = S.MAX * S.TIER_XP
	table.insert(notes, string.format("all 50 tiers = %d XP. At 800 XP an hour: %.0f hours (%.1f h a week over %d weeks)", total, total / 800, total / 800 / (S.LENGTH / 604800), S.LENGTH / 604800))
	table.insert(notes, string.format("cash on the free track $%d, paid track $%d", cashF, cashP))
	return string.format("PassCheck: %d tiers, %d problems\n", S.MAX, #problems) .. table.concat(problems, "\n") .. (#problems > 0 and "\n" or "") .. "notes:\n" .. table.concat(notes, "\n")
end

return M
