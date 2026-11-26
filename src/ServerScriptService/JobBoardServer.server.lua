-- JobBoardServer (round 49, creator 17 Nov: "one job board instead of big job markers").
-- Collects every job type from DeliveryServer and WorkServer (ServerStorage.JobBoardDelivery / JobBoardWork)
-- and gives each player the list for the job board panel (JobBoardClient):
--   jobs you can do first (highest minimum pay first), then locked ones (with the licence they need).
-- Only the MINIMUM pay is shown: what you get even when late with lots of crashes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local remote = ReplicatedStorage:FindFirstChild("JobBoard") or Instance.new("RemoteFunction")
remote.Name = "JobBoard"
remote.Parent = ReplicatedStorage

local function licLevel(player)
	local best = 0
	for n in (player:GetAttribute("Licences") or ""):gmatch("C(%d)_") do best = math.max(best, tonumber(n)) end
	return best
end

local function collect()
	local all = {}
	for _, name in { "JobBoardDelivery", "JobBoardWork" } do
		local fn = ServerStorage:WaitForChild(name, 10)
		if fn then
			local ok, list = pcall(function() return fn:Invoke() end)
			if ok and type(list) == "table" then for _, j in list do table.insert(all, j) end end
		end
	end
	return all
end

local cache, cacheAt = nil, 0
remote.OnServerInvoke = function(player)
	if not cache or os.clock() - cacheAt > 60 then cache, cacheAt = collect(), os.clock() end
	local have = licLevel(player)
	local out = {}
	for _, j in cache do
		table.insert(out, { id = j.id, name = j.name, icon = j.icon, where = j.where, pos = j.pos, lic = j.lic or 0,
			minPay = j.minPay, desc = j.desc, locked = (j.lic or 0) > have })
	end
	table.sort(out, function(a, b)
		if a.locked ~= b.locked then return not a.locked end
		if a.locked then
			if a.lic ~= b.lic then return a.lic < b.lic end
			return a.minPay > b.minPay
		end
		if a.minPay ~= b.minPay then return a.minPay > b.minPay end
		return a.name < b.name
	end)
	return out
end
