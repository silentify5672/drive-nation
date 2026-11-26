-- SeasonPassServer (24 Nov 2026): the Season Pass. Settings and rewards: ReplicatedStorage.SeasonPass.
-- Pass XP = the driver XP players already earn (ServerStorage.Progression fires its PassXP event), only while the
-- season is on. Rewards are claimed in the Pass tab of the Challenges panel (ChallengeClient).
-- Everything is decided here: tier reached, already claimed, paid track owned. Saved in PassData (PlayerDataServer).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")

local S = require(ReplicatedStorage:WaitForChild("SeasonPass"))
local Progression = require(ServerStorage:WaitForChild("Progression"))
local fn = ReplicatedStorage:WaitForChild("SeasonPassFn")
local notify = ReplicatedStorage:WaitForChild("ChallengeNotify")

local premium = {} -- [player] = true once the game pass is owned (checked on join and after buying)
local lastCall = {}

local function decode(player)
	local ok, d = pcall(HttpService.JSONDecode, HttpService, player:GetAttribute("PassData") or "{}")
	if not ok or type(d) ~= "table" then d = {} end
	if type(d.u) ~= "table" then d.u = {} end
	-- a new season starts fresh (unlocked looks are kept for ever)
	if d.s ~= S.ID then d = { s = S.ID, xp = 0, f = {}, p = {}, u = d.u } end
	d.xp = math.max(0, math.floor(tonumber(d.xp) or 0))
	if type(d.f) ~= "table" then d.f = {} end
	if type(d.p) ~= "table" then d.p = {} end
	return d
end

local function save(player, d)
	player:SetAttribute("PassData", HttpService:JSONEncode(d))
	local u = {}
	for _, k in d.u do if type(k) == "string" then table.insert(u, k) end end
	player:SetAttribute("PassUnlocks", "," .. table.concat(u, ",") .. ",")
	player:SetAttribute("PassTier", (S.tierFor(d.xp)))
	-- the Season title you chose (shown over your head by PlayerTags); only if you've unlocked it
	local t = type(d.t) == "string" and d.t or ""
	if t ~= "" and not table.find(d.u, "title:" .. t) then t = "" end
	player:SetAttribute("PassTitle", t ~= "" and t or nil)
end

local function has(list, n)
	for _, v in list do if v == n then return true end end
	return false
end

local function checkPremium(player)
	-- Studio-only test switch: workspace attribute PassTestPremium = true gives the paid track
	if game:GetService("RunService"):IsStudio() and workspace:GetAttribute("PassTestPremium") == true then
		premium[player] = true; player:SetAttribute("PassPremium", true) return
	end
	if S.GAMEPASS_ID <= 0 then return end
	local ok, own = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(player.UserId, S.GAMEPASS_ID) end)
	if ok and own then premium[player] = true; player:SetAttribute("PassPremium", true) end
end

local function bonusCount(xp)
	local over = xp - S.MAX * S.TIER_XP
	return over > 0 and over // S.BONUS_XP or 0
end

-- driver XP -> pass XP
ServerStorage.Progression:WaitForChild("PassXP").Event:Connect(function(player, n, reason)
	if not S.active() or type(n) ~= "number" or n <= 0 then return end
	if not player.Parent or player:GetAttribute("DataStatus") ~= "Loaded" then return end
	local d = decode(player)
	local oldTier = S.tierFor(d.xp)
	local oldBonus = bonusCount(d.xp)
	d.xp += math.floor(n)
	local newTier = S.tierFor(d.xp)
	save(player, d)
	-- past tier 50: a cash bonus every BONUS_XP
	local extra = bonusCount(d.xp) - oldBonus
	if extra > 0 then
		Progression.addMoney(player, extra * S.BONUS_CASH, "Season Pass bonus")
		notify:FireClient(player, "PassBonus", { cash = extra * S.BONUS_CASH })
	end
	if newTier > oldTier then notify:FireClient(player, "PassTier", { tier = newTier }) end
end)

local function give(player, d, r)
	if r.kind == "cash" then
		Progression.addMoney(player, r.n, "Season Pass")
	elseif r.kind == "boost" then
		local from = math.max(os.time(), player:GetAttribute("XPBoostUntil") or 0)
		player:SetAttribute("XPBoostUntil", from + r.mins * 60)
		player:SetAttribute("XPBoostMult", math.max(2, player:GetAttribute("XPBoostMult") or 1))
	elseif r.kind == "rim" or r.kind == "glow" or r.kind == "plate" then
		local k = r.kind .. ":" .. r.key
		if not has(d.u, k) then table.insert(d.u, k) end
	elseif r.kind == "title" then
		local k = "title:" .. r.name
		if not has(d.u, k) then table.insert(d.u, k) end
		d.t = r.name -- wear the new title straight away (can be changed in the Pass tab)
	elseif r.kind == "car" then
		local Catalogue = require(ReplicatedStorage.CarSystem.CarCatalogue)
		if not Catalogue.ById[r.id] or not ServerStorage.PlayerCars:FindFirstChild(r.id) then return false end
		local ownedStr = player:GetAttribute("OwnedCars") or ""
		if Catalogue.owned(ownedStr)[r.id] then
			-- already have it: cash instead
			Progression.addMoney(player, r.orElse or 0, "Season Pass")
			return true, "You already own the " .. r.name .. ", so here's " .. S.describe({ kind = "cash", n = r.orElse or 0 }) .. "!"
		end
		player:SetAttribute("OwnedCars", ownedStr == "" and r.id or (ownedStr .. "," .. r.id))
		-- it comes in Season colours (and those colours are unlocked for your other cars too)
		if r.looks then
			local Looks = require(ReplicatedStorage.CarSystem.CarLooks)
			local ok, all = pcall(HttpService.JSONDecode, HttpService, player:GetAttribute("CarTunes") or "{}")
			if not ok or type(all) ~= "table" then all = {} end
			local tune = type(all[r.id]) == "table" and all[r.id] or {}
			for kind, key in r.looks do
				local list = kind == "R" and Looks.RIMS or Looks.GLOWS
				for i, v in list do
					if v.pass == key then
						tune[kind] = i
						local k = (kind == "R" and "rim:" or "glow:") .. key
						if not has(d.u, k) then table.insert(d.u, k) end
					end
				end
			end
			all[r.id] = tune
			player:SetAttribute("CarTunes", HttpService:JSONEncode(all))
		end
		-- and in Season teal paint (repaint it in the garage any time)
		if r.paint then
			local ok, paints = pcall(HttpService.JSONDecode, HttpService, player:GetAttribute("CarPaints") or "{}")
			if not ok or type(paints) ~= "table" then paints = {} end
			if paints[r.id] == nil then paints[r.id] = r.paint end
			player:SetAttribute("CarPaints", HttpService:JSONEncode(paints))
		end
		return true, r.name .. " is yours! Find it in My Cars."
	else
		return false
	end
	return true
end

local function status(player)
	local d = decode(player)
	local tier, into, need = S.tierFor(d.xp)
	local now = os.time()
	return {
		active = S.active(), startsIn = math.max(0, S.START - now), left = math.max(0, S.FINISH - now),
		xp = d.xp, tier = tier, into = into, need = need,
		f = d.f, p = d.p, premium = premium[player] == true, canBuy = S.GAMEPASS_ID > 0,
		titles = (function() local t = {} for _, k in d.u do local n = type(k) == "string" and k:match("^title:(.+)$") if n then table.insert(t, n) end end return t end)(),
		title = type(d.t) == "string" and d.t or "",
	}
end

fn.OnServerInvoke = function(player, action, track, tier)
	if action == "Status" then return status(player) end
	if lastCall[player] and os.clock() - lastCall[player] < 0.25 then return false, "One moment..." end
	lastCall[player] = os.clock()
	if player:GetAttribute("DataStatus") ~= "Loaded" then return false, "Your progress isn't loaded yet." end
	if action == "Buy" then
		if S.GAMEPASS_ID <= 0 then return false, "The paid pass is coming soon!" end
		if premium[player] then return false, "You already have it!" end
		MarketplaceService:PromptGamePassPurchase(player, S.GAMEPASS_ID)
		return true, ""
	end
	if action == "Claim" then
		if track ~= "f" and track ~= "p" then return false, "Pick a reward." end
		tier = tonumber(tier)
		if not tier or tier ~= math.floor(tier) or tier < 1 or tier > S.MAX then return false, "Pick a reward." end
		local d = decode(player)
		if S.tierFor(d.xp) < tier then return false, "Reach tier " .. tier .. " first." end
		local list = track == "f" and d.f or d.p
		if has(list, tier) then return false, "Already claimed." end
		if track == "p" and not premium[player] then
			return false, S.GAMEPASS_ID > 0 and ("Get the paid pass (" .. S.PRICE_TEXT .. ") to claim this.") or "The paid pass is coming soon! Your rewards are kept."
		end
		local r = S.TIERS[tier][track == "f" and "free" or "paid"]
		if not r then return false, "Nothing here." end
		if r.kind == "car" and r.soon then return false, "This car is coming soon!" end
		local ok, msg = give(player, d, r)
		if not ok then return false, "This reward is coming soon!" end
		table.insert(list, tier)
		save(player, d)
		return true, msg or (S.describe(r, require(ReplicatedStorage.CarSystem.CarLooks)) .. " claimed!")
	end
	-- wear a Season title you've unlocked ("" = your normal level title)
	if action == "Title" then
		local d = decode(player)
		local name = type(track) == "string" and track or ""
		if name ~= "" and not has(d.u, "title:" .. name) then return false, "Unlock that title first." end
		d.t = name
		save(player, d)
		return true, name ~= "" and ("Title: " .. name) or "Showing your level title."
	end
	return false, ""
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
	if bought and id == S.GAMEPASS_ID and S.GAMEPASS_ID > 0 then
		premium[player] = true
		player:SetAttribute("PassPremium", true)
		notify:FireClient(player, "PassPremium", {})
	end
end)

local function setup(player)
	-- wait for the save, then show the unlocks / tier (also starts a new season for this player)
	local t0 = os.clock()
	while player.Parent and player:GetAttribute("DataStatus") ~= "Loaded" and os.clock() - t0 < 60 do task.wait(0.5) end
	if not player.Parent or player:GetAttribute("DataStatus") ~= "Loaded" then return end
	save(player, decode(player))
	checkPremium(player)
end
Players.PlayerAdded:Connect(setup)
for _, p in Players:GetPlayers() do task.spawn(setup, p) end
Players.PlayerRemoving:Connect(function(p) premium[p] = nil; lastCall[p] = nil end)
