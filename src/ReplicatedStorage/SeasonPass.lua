-- SeasonPass (24 Nov 2026): the Season Pass (battle pass) settings. Plan: claude/tuning-battlepass-plan.md, Part C.
-- Shared by SeasonPassServer (gives XP and rewards) and ChallengeClient (the Pass tab in the Challenges panel).
-- A new season = change ID, NAME, START and the TIERS table. Saved per player: PassData (JSON
--   { s = season id, xp = pass XP, f = { claimed free tiers }, p = { claimed paid tiers }, u = { unlocked looks } }).
-- Pass XP = the driver XP you already earn (jobs, clean driving, challenges, tests...), while the season is on.

local S = {}

S.ID = "S1"
S.NAME = "Season 1: Street Start"
-- starts 4 Dec 2026 00:00 Singapore time (3 Dec 16:00 UTC), 8 weeks long
S.START = DateTime.fromUniversalTime(2026, 12, 3, 16, 0, 0).UnixTimestamp
S.LENGTH = 56 * 86400
S.FINISH = S.START + S.LENGTH
S.TIER_XP = 500 -- pass XP for each tier (about 30-40 minutes of jobs and driving)
S.MAX = 50
S.BONUS_XP = 2000 -- after tier 50: every 2,000 more XP pays BONUS_CASH
S.BONUS_CASH = 5000
-- the paid track is a game pass. 0 = not made yet: the paid track shows "Coming soon" (rewards are still kept).
S.GAMEPASS_ID = 2102044670 -- "Season Pass: Street Start", R$399 (creator made it 25 Nov 2026)
S.PRICE_TEXT = "R$399"

-- reward kinds: cash (n), boost (2x XP for mins), rim / glow (a Season colour for the garage, key = CarLooks pass key),
-- title (name shown over your head instead of the level title), plate (a number plate style, key = CarLooks.PLATES pass key),
-- car (id; if you already own it you get orElse cash; soon = true means it can't be claimed yet)
local function cash(n) return { kind = "cash", n = n } end
local function boost(m) return { kind = "boost", mins = m } end
local function rim(k) return { kind = "rim", key = k } end
local function glow(k) return { kind = "glow", key = k } end
local function title(n) return { kind = "title", name = n } end
local function plate(k) return { kind = "plate", key = k } end

S.TIERS = {}
for t = 1, S.MAX do
	-- normal tiers: cash that grows through the season
	local base = 500 + math.floor((t - 1) / 10) * 250
	S.TIERS[t] = { free = cash(base), paid = cash(base * 2) }
end
-- every 5th tier something bigger
local SPECIAL = {
	[1] = { paid = rim("S1Lime") },
	[3] = { free = title("Street Starter") },
	[8] = { free = plate("S1Plate") },
	[18] = { paid = title("Sunset Racer") },
	[22] = { paid = plate("Gold") },
	[28] = { free = title("Night Cruiser") },
	[33] = { paid = plate("Neon") },
	[42] = { free = plate("Sunset") },
	[48] = { paid = title("Street Legend") },
	[5] = { free = boost(30), paid = boost(60) },
	[10] = { free = rim("S1Teal"), paid = cash(6000) },
	[15] = { free = cash(5000), paid = rim("S1Sunset") },
	[20] = { free = glow("S1Teal"), paid = boost(120) },
	[25] = { free = boost(60), paid = glow("S1Sunset") },
	[30] = { free = cash(10000), paid = cash(20000) },
	[35] = { free = rim("S1Sunset2"), paid = glow("S1Lime") },
	[40] = { free = cash(15000), paid = rim("S1Pearl") },
	[45] = { free = boost(60), paid = cash(30000) },
	-- (24 Nov, creator: "the worst C4 car or the best C3 car") the slowest C4, in Season colours
	[50] = { free = cash(25000), paid = { kind = "car", id = "RaidenR5", name = "Raiden R5", orElse = 250000, paint = "Teal", looks = { R = "S1Sunset", U = "S1Teal" } } },
}
for t, r in SPECIAL do
	if r.free then S.TIERS[t].free = r.free end
	if r.paid then S.TIERS[t].paid = r.paid end
end

function S.active(now)
	now = now or os.time()
	if game:GetService("RunService"):IsStudio() and workspace:GetAttribute("PassTestNow") == true then return true end
	return now >= S.START and now < S.FINISH
end

-- tier reached for some pass XP (0-50) and progress into the next one
function S.tierFor(xp)
	xp = math.max(0, math.floor(xp or 0))
	local tier = math.min(S.MAX, xp // S.TIER_XP)
	local into = tier >= S.MAX and (xp - S.MAX * S.TIER_XP) % S.BONUS_XP or xp % S.TIER_XP
	local need = tier >= S.MAX and S.BONUS_XP or S.TIER_XP
	return tier, into, need
end

-- short text for a reward (screen)
function S.describe(r, looks)
	if not r then return "" end
	if r.kind == "cash" then
		local s = tostring(r.n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
		return "$" .. s
	end
	if r.kind == "boost" then return "2x XP " .. r.mins .. " min" end
	if r.kind == "car" then return r.name end
	if r.kind == "title" then return "Title: " .. r.name end
	if r.kind == "plate" then
		local name = r.key
		if looks and looks.PLATES then for _, v in looks.PLATES do if v.pass == r.key then name = v.name end end end
		return name .. " plate"
	end
	local name = r.key
	if looks then
		for _, v in (r.kind == "rim" and looks.RIMS or looks.GLOWS) do if v.pass == r.key then name = v.name end end
	end
	return name .. (r.kind == "rim" and " rims" or " glow")
end

function S.icon(r)
	if not r then return "" end
	return ({ cash = "💵", boost = "⚡", rim = "⭕", glow = "✨", car = "🚗", title = "🏷️", plate = "🔢" })[r.kind] or "🎁"
end

return S
