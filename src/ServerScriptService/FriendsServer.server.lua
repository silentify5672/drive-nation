-- FriendsServer (22 Nov 2026, creator's plan "friends-shop-fixes-plan"): play-with-friends bonus and invite rewards.
--   * FriendsHere / FriendBonus attributes on every player: +10% per Roblox friend in the server, up to +30%.
--     Progression.reward applies FriendBonus to money and XP earned by playing (jobs, driving cash, clean driving).
--   * Invite reward: a brand-new player who joins from an invite (LaunchData = the inviter's user id) gets $2,500,
--     the inviter gets $5,000 (kept in InviteRewards_v1 and paid on their next visit if they're offline).
--     Each new player counts once; at most 10 invite rewards per inviter.
--   * Studio tests: workspace attribute FriendsTest = true makes everyone friends; InviteTestFrom = <user id> fakes
--     the invite (both only work in Studio).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Progression = require(game:GetService("ServerStorage"):WaitForChild("Progression"))

local STEP, MAX_BONUS = 0.10, 0.30
local INVITER_CASH, NEW_CASH, MAX_INVITES = 5000, 2500, 10

local remote = ReplicatedStorage:FindFirstChild("FriendsEvent") or Instance.new("RemoteEvent")
remote.Name = "FriendsEvent"
remote.Parent = ReplicatedStorage

local store
pcall(function() store = DataStoreService:GetDataStore("InviteRewards_v1") end)

local STUDIO = RunService:IsStudio()
local cache = {} -- "a:b" -> true / false
local function isFriend(a, b)
	if STUDIO and workspace:GetAttribute("FriendsTest") == true then return true end
	local x, y = math.min(a.UserId, b.UserId), math.max(a.UserId, b.UserId)
	local k = x .. ":" .. y
	if cache[k] == nil then
		local ok, r = pcall(function() return a:IsFriendsWith(b.UserId) end)
		cache[k] = ok and r == true
	end
	return cache[k]
end

local function refresh(leaving)
	for _, p in Players:GetPlayers() do
		if p ~= leaving then
			local n = 0
			for _, q in Players:GetPlayers() do
				if q ~= p and q ~= leaving and not q:GetAttribute("FreshTest") and isFriend(p, q) then n += 1 end
			end
			p:SetAttribute("FriendsHere", n)
			p:SetAttribute("FriendBonus", 1 + math.min(MAX_BONUS, n * STEP))
		end
	end
end

local function pct(p) return math.floor(((p:GetAttribute("FriendBonus") or 1) - 1) * 100 + 0.5) end

-- tell a player's friends that they joined / left
local function tellFriends(p, kind, leaving)
	for _, q in Players:GetPlayers() do
		if q ~= p and q ~= leaving and isFriend(p, q) then
			remote:FireClient(q, kind, { name = p.DisplayName, bonus = pct(q) })
		end
	end
end

local function waitLoaded(p)
	local t = os.clock()
	while p.Parent and p:GetAttribute("DataStatus") == nil and os.clock() - t < 60 do task.wait(0.5) end
	return p.Parent ~= nil and p:GetAttribute("DataStatus") ~= nil
end

-- a brand-new save: has hardly earned anything yet
local function isNewSave(p)
	return (p:GetAttribute("TotalEarned") or 0) < 1000 and (p:GetAttribute("XP") or 0) < 300
end

local function payPending(p)
	if not store then return end
	local got = 0
	local ok = pcall(function()
		store:UpdateAsync("u_" .. p.UserId, function(d)
			if type(d) ~= "table" or (d.pending or 0) <= 0 then got = 0 return nil end
			got = d.pending
			d.pending = 0
			return d
		end)
	end)
	if ok and got > 0 and p.Parent then
		Progression.addMoney(p, got, "Invite reward")
		remote:FireClient(p, "InvitePaid", { cash = got })
	end
end

local function inviterOf(p)
	if STUDIO and tonumber(workspace:GetAttribute("InviteTestFrom")) then return tonumber(workspace:GetAttribute("InviteTestFrom")) end
	local ok, jd = pcall(function() return p:GetJoinData() end)
	local ld = ok and jd and jd.LaunchData
	return tonumber(ld)
end

local function inviteReward(p)
	local inviterId = inviterOf(p)
	if not inviterId or inviterId == p.UserId or not store or not isNewSave(p) then return end
	local credited, offline = false, false
	local ok = pcall(function()
		store:UpdateAsync("u_" .. inviterId, function(d)
			credited, offline = false, false
			if type(d) ~= "table" then d = {} end
			d.seen = d.seen or {}
			d.count = d.count or 0
			if d.count >= MAX_INVITES or table.find(d.seen, p.UserId) then return nil end
			table.insert(d.seen, p.UserId)
			d.count += 1
			credited = true
			if not Players:GetPlayerByUserId(inviterId) then
				offline = true
				d.pending = (d.pending or 0) + INVITER_CASH
			end
			return d
		end)
	end)
	if not (ok and credited) or not p.Parent then return end
	Progression.addMoney(p, NEW_CASH, "Invite welcome")
	remote:FireClient(p, "Welcome", { cash = NEW_CASH })
	local inv = Players:GetPlayerByUserId(inviterId)
	if inv and not offline then
		Progression.addMoney(inv, INVITER_CASH, "Invite reward")
		remote:FireClient(inv, "InvitePaid", { cash = INVITER_CASH, name = p.DisplayName })
	end
end

Players.PlayerAdded:Connect(function(p)
	refresh()
	task.spawn(function()
		if not waitLoaded(p) then return end
		-- (a Studio fresh-player test may try the invite welcome with InviteTestFrom; otherwise fresh testers are skipped)
		if p:GetAttribute("FreshTest") then
			if STUDIO and tonumber(workspace:GetAttribute("InviteTestFrom")) then inviteReward(p) end
			return
		end
		refresh()
		tellFriends(p, "Joined")
		payPending(p)
		inviteReward(p)
	end)
end)
for _, p in Players:GetPlayers() do task.spawn(refresh) end

Players.PlayerRemoving:Connect(function(p)
	refresh(p)
	tellFriends(p, "Left", p)
	for k in cache do
		local a, b = k:match("(%d+):(%d+)")
		if tonumber(a) == p.UserId or tonumber(b) == p.UserId then cache[k] = nil end
	end
end)

-- Studio: turning FriendsTest on or off recounts straight away
workspace:GetAttributeChangedSignal("FriendsTest"):Connect(function() refresh() end)
