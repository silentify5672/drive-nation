-- DailyRewardServer: the 7-day daily reward calendar (plan: claude/daily-rewards-and-buildings.md).
-- Claim once every 20 hours. Claiming within 48 hours of the last claim keeps the streak (day 1 -> 7, then again);
-- missing it sends you back to day 1 unless you have a Streak Saver (one is earned free on every day 7, never sold).
-- Saved by PlayerDataServer: DailyDay (next day to claim), DailyLast (os.time of last claim), StreakSavers, DailyClaims.
-- The server decides everything; the client (DailyRewardClient) only shows the panel and asks to claim.
-- Rewards are cash for now; XP boost / paint / extra test drive come when those systems exist (week 3).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CLAIM_EVERY = 20 * 3600
local STREAK_WINDOW = 48 * 3600
local MAX_SAVERS = 3
local REWARDS = {
	{ cash = 1250, text = "$1,250" },
	{ cash = 2000, text = "$2,000" },
	{ cash = 3000, text = "$3,000" },
	{ cash = 4000, text = "$4,000" },
	{ cash = 5000, text = "$5,000" },
	{ cash = 7500, text = "$7,500" },
	{ cash = 15000, saver = true, text = "$15,000 + Streak Saver" },
}

local remote = ReplicatedStorage:FindFirstChild("DailyReward") or Instance.new("RemoteFunction")
remote.Name = "DailyReward"
remote.Parent = ReplicatedStorage

local busy = {}

local function status(player)
	local now = os.time()
	local last = player:GetAttribute("DailyLast") or 0
	local day = player:GetAttribute("DailyDay") or 1
	local savers = player:GetAttribute("StreakSavers") or 0
	local since = now - last
	local broken = last > 0 and since > STREAK_WINDOW
	local shownDay = day
	if broken and savers <= 0 then shownDay = 1 end
	return {
		day = math.clamp(shownDay, 1, 7),
		canClaim = last == 0 or since >= CLAIM_EVERY,
		wait = math.max(0, CLAIM_EVERY - since),
		savers = savers,
		willUseSaver = broken and savers > 0,
		rewards = REWARDS,
		loaded = player:GetAttribute("DataStatus") == "Loaded",
		seenToday = (player:GetAttribute("DailySeenDay") or 0) == now // 86400,
	}
end

local function claim(player)
	if busy[player] then return { ok = false, msg = "One moment..." } end
	busy[player] = true
	local s = status(player)
	local result
	if player:GetAttribute("DataStatus") == "NotSaving" then
		result = { ok = false, msg = "Your progress can't be saved right now, try again later" }
	elseif not s.canClaim then
		result = { ok = false, msg = "Come back later for your next reward" }
	else
		local savers = s.savers
		if s.willUseSaver then savers -= 1 end -- the Streak Saver kept your streak going
		local day = s.day
		local r = REWARDS[day]
		require(game.ServerStorage:WaitForChild("Progression")).reward(player, { cash = r.cash, xp = day == 7 and 100 or 20, reason = "Daily reward", quiet = true })
		if r.saver then savers = math.min(MAX_SAVERS, savers + 1) end
		player:SetAttribute("StreakSavers", savers)
		player:SetAttribute("DailyLast", os.time())
		player:SetAttribute("DailyClaims", (player:GetAttribute("DailyClaims") or 0) + 1)
		player:SetAttribute("DailyDay", day % 7 + 1)
		result = { ok = true, day = day, text = r.text, usedSaver = s.willUseSaver }
	end
	busy[player] = nil
	return result
end

remote.OnServerInvoke = function(player, action)
	if action == "Status" then return status(player) end
	if action == "Claim" then return claim(player) end
	-- the panel opened by itself: not again until tomorrow (the button still opens it any time)
	if action == "Seen" then player:SetAttribute("DailySeenDay", os.time() // 86400); return true end
	return nil
end

Players.PlayerRemoving:Connect(function(p) busy[p] = nil end)
