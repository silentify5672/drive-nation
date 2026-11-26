-- Progression (server module): money, driver XP / levels and the clean-driving streak, shared by every system
-- that rewards players (DeliveryServer, DrivingTestServer, DrivingRules, DailyRewardServer, BadgeServer).
--
--   P.reward(player, { cash = n, xp = n, reason = "text", streak = true })
--       adds money and XP; with streak = true both are multiplied by the clean-driving streak bonus.
--       Shows a pop-up on the player's screen (ProgressClient). Returns the cash and XP actually given.
--   P.addXP(player, n, reason) / P.addMoney(player, n, reason)   (addXP includes any XP boost)
--   P.levelFor(xp) -> level, xpIntoLevel, xpNeededForNext ; P.title(level)
--   P.streakMultiplier(player) -> 1.0 .. 1.5
--
-- Saved by PlayerDataServer: Money, XP (Level and Title are worked out from XP when the player joins).
-- Streak (not saved, it's per visit): StreakKm (clean km so far), attribute on the player.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local P = {}

-- XP needed to go from level L to L+1: 150, 225, 300, ... (gets a bit longer each level)
function P.needFor(level) return 150 + 75 * (level - 1) end
P.MAX_LEVEL = 100

function P.levelFor(xp)
	local level, left = 1, math.max(0, math.floor(xp or 0))
	while level < P.MAX_LEVEL and left >= P.needFor(level) do
		left -= P.needFor(level)
		level += 1
	end
	return level, left, P.needFor(level)
end

local TITLES = {
	{ 1, "New Driver" }, { 3, "Road User" }, { 5, "Driver" }, { 10, "Skilled Driver" },
	{ 15, "Pro Driver" }, { 20, "Road Master" }, { 30, "Driving Legend" }, { 50, "Drive Nation Icon" },
}
function P.title(level)
	local t = TITLES[1][2]
	for _, e in TITLES do if level >= e[1] then t = e[2] end end
	return t
end

-- the streak: +10% pay and XP for every clean km, up to +50% (5 km)
P.STREAK_STEP, P.STREAK_MAX = 0.1, 0.5
function P.streakMultiplier(player)
	local km = player:GetAttribute("StreakKm") or 0
	return 1 + math.min(P.STREAK_MAX, math.floor(km) * P.STREAK_STEP)
end

---------------------------------------------------------------- pop-ups on the player's screen
local notify = ReplicatedStorage:FindFirstChild("ProgressNotify") or Instance.new("RemoteEvent")
notify.Name = "ProgressNotify"
notify.Parent = ReplicatedStorage
P.notify = notify

local function refreshLevel(player, announce)
	local level = P.levelFor(player:GetAttribute("XP") or 0)
	local old = player:GetAttribute("Level")
	player:SetAttribute("Level", level)
	player:SetAttribute("Title", P.title(level))
	if announce and old and level > old then
		notify:FireClient(player, "LevelUp", { level = level, title = P.title(level) })
		-- other scripts (badges) can listen
		local ev = game.ServerStorage:FindFirstChild("PlayerLevelUp")
		if ev then ev:Fire(player, level) end
	end
end
P.refreshLevel = refreshLevel

function P.addXP(player, n, reason)
	-- a short XP boost (coffee from the Corner Cafe ...): attributes XPBoostUntil (os.time) and XPBoostMult
	local boostUntil = player:GetAttribute("XPBoostUntil")
	if boostUntil and boostUntil > os.time() then n *= (player:GetAttribute("XPBoostMult") or 1) end
	if player:GetAttribute("VIP") == true then n *= 1.25 end -- VIP pass (ShopServer)
	n = math.floor(n + 0.5)
	if n <= 0 or not player.Parent then return 0 end
	player:SetAttribute("XP", (player:GetAttribute("XP") or 0) + n)
	refreshLevel(player, true)
	-- (24 Nov) the same XP also fills the Season Pass (SeasonPassServer listens)
	local passEv = script:FindFirstChild("PassXP")
	if passEv then passEv:Fire(player, n, reason) end
	return n
end

function P.addMoney(player, n, reason)
	n = math.floor(n + 0.5)
	if n == 0 or not player.Parent then return 0 end
	player:SetAttribute("Money", math.max(0, (player:GetAttribute("Money") or 0) + n))
	if n > 0 then player:SetAttribute("TotalEarned", (player:GetAttribute("TotalEarned") or 0) + n) end
	return n
end

function P.reward(player, r)
	local mult = r.streak and P.streakMultiplier(player) or 1
	-- 2x Cash pass (ShopServer): doubles money from jobs and rewards
	local passMult = player:GetAttribute("Pass_DoubleCash") == true and 2 or 1
	-- (22 Nov) friends bonus (FriendsServer): +10% per friend in the server, up to +30%, on money and XP
	-- earned by playing (jobs, driving cash, clean driving). Fixed prizes (daily, tests, challenges, codes) don't get it.
	local friendMult = 1
	if r.streak or r.friends or r.reason == "Driving" then friendMult = player:GetAttribute("FriendBonus") or 1 end
	local cash = P.addMoney(player, (r.cash or 0) * mult * passMult * friendMult, r.reason)
	local xp = P.addXP(player, (r.xp or 0) * mult * friendMult, r.reason)
	if (cash > 0 or xp > 0) and not r.quiet then
		notify:FireClient(player, "Reward", { cash = cash, xp = xp, reason = r.reason, mult = mult })
	end
	return cash, xp
end

-- keep Level / Title right when a player joins or their save loads
local function hook(player)
	refreshLevel(player, false)
	player:GetAttributeChangedSignal("XP"):Connect(function() refreshLevel(player, false) end)
end
if not P._hooked then
	P._hooked = true
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do task.spawn(hook, p) end
end

return P
