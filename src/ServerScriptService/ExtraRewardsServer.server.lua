-- ExtraRewardsServer (2026-11-18): playtime gifts + reward codes. The panel is DailyRewardClient (tabs Daily / Playtime / Codes).
--
-- Playtime gifts: play 5, 10, 20 and 30 minutes in a day and get a gift each time (given automatically, works while driving).
--   The day is the UTC day (same as the daily reward). Saved: GiftDay, GiftSecs (seconds played that day), GiftClaimed (gifts given that day).
-- Codes: ServerStorage.CodeList (how to add one is written there). Saved: CodesUsed (comma list).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Progression = require(ServerStorage:WaitForChild("Progression"))

local GIFTS = {
	{ min = 5, cash = 1500, xp = 25, text = "$1,500" },
	{ min = 10, cash = 3000, xp = 50, text = "$3,000" },
	{ min = 20, cash = 5000, xp = 100, text = "$5,000" },
	{ min = 30, cash = 10000, xp = 250, text = "$10,000", big = true },
}

local remote = ReplicatedStorage:FindFirstChild("ExtraRewards") or Instance.new("RemoteFunction")
remote.Name = "ExtraRewards"
remote.Parent = ReplicatedStorage

local function today() return os.time() // 86400 end

local secs = {} -- [player] = seconds played today (kept here, written to the attribute every few seconds)

local function loaded(player) return player:GetAttribute("DataStatus") == "Loaded" end

local function rollDay(player)
	if (player:GetAttribute("GiftDay") or 0) ~= today() then
		player:SetAttribute("GiftDay", today())
		player:SetAttribute("GiftSecs", 0)
		player:SetAttribute("GiftClaimed", 0)
		secs[player] = 0
	end
end

local function giftStatus(player)
	local s = secs[player] or player:GetAttribute("GiftSecs") or 0
	local claimed = player:GetAttribute("GiftClaimed") or 0
	local nextGift = GIFTS[claimed + 1]
	return {
		gifts = GIFTS,
		secs = s,
		claimed = claimed,
		nextIn = nextGift and math.max(0, nextGift.min * 60 - s) or nil,
		resetIn = 86400 - os.time() % 86400,
		loaded = loaded(player),
	}
end

-- one tick a second for everyone
task.spawn(function()
	local n = 0
	while true do
		task.wait(1)
		n += 1
		for _, player in Players:GetPlayers() do
			if loaded(player) then
				rollDay(player)
				local attr = player:GetAttribute("GiftSecs") or 0
				-- (the attribute is written every 10 s; if it's clearly lower, an admin reset it: use that)
				if secs[player] == nil or attr < secs[player] - 15 then secs[player] = attr end
				secs[player] += 1
				local claimed = player:GetAttribute("GiftClaimed") or 0
				local g = GIFTS[claimed + 1]
				if g and secs[player] >= g.min * 60 then
					player:SetAttribute("GiftClaimed", claimed + 1)
					player:SetAttribute("GiftSecs", secs[player])
					Progression.reward(player, { cash = g.cash, xp = g.xp, reason = "Playtime gift (" .. g.min .. " min)" })
				elseif n % 10 == 0 then
					player:SetAttribute("GiftSecs", secs[player])
				end
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	if secs[player] and loaded(player) then player:SetAttribute("GiftSecs", secs[player]) end
	secs[player] = nil
end)

---------------------------------------------------------------- codes
local lastTry = {}

local function usedSet(player)
	local set = {}
	for c in string.gmatch(player:GetAttribute("CodesUsed") or "", "[^,]+") do set[c] = true end
	return set
end

local function redeem(player, code)
	if type(code) ~= "string" then return { ok = false, msg = "Type a code first" } end
	code = string.upper((code:gsub("%s", "")))
	if #code == 0 or #code > 30 then return { ok = false, msg = "Type a code first" } end
	if os.clock() - (lastTry[player] or 0) < 2 then return { ok = false, msg = "Wait a second and try again" } end
	lastTry[player] = os.clock()
	if not loaded(player) then return { ok = false, msg = "Your save isn't ready yet, try again soon" } end
	local list = require(ServerStorage:WaitForChild("CodeList")).Codes
	local found
	for k, v in list do if string.upper(k) == code then found = v end end
	if not found or found.off then return { ok = false, msg = "That code doesn't work" } end
	local used = usedSet(player)
	if used[code] then return { ok = false, msg = "You already used this code" } end
	used[code] = true
	local t = {}
	for c in used do table.insert(t, c) end
	player:SetAttribute("CodesUsed", table.concat(t, ","))
	local cash, xp = Progression.reward(player, { cash = found.cash or 0, xp = found.xp or 0, reason = "Code " .. code })
	local parts = {}
	if cash > 0 then
		local s = tostring(math.floor(cash)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
		s = (s:gsub("^,", ""))
		table.insert(parts, "$" .. s)
	end
	if xp > 0 then table.insert(parts, xp .. " XP") end
	return { ok = true, msg = "You got " .. table.concat(parts, " + ") .. "!" }
end

remote.OnServerInvoke = function(player, action, arg)
	if action == "Gifts" then
		if loaded(player) then rollDay(player) end
		return giftStatus(player)
	end
	if action == "Redeem" then return redeem(player, arg) end
	if action == "CodesInfo" then
		local ok, m = pcall(require, ServerStorage:WaitForChild("CodeList"))
		return { nextGoal = ok and m.NextGoal or nil }
	end
	return nil
end

Players.PlayerRemoving:Connect(function(p) lastTry[p] = nil end)
