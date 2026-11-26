-- BugReportServer (creator 2026-11-18): players report bugs from the big map ("🐞 Report a bug").
-- Each report is filtered by Roblox's text filter and saved with the player, the place they were standing,
-- what they were doing (in a car / on a test) and the server version, in DataStore "BugReports_v1".
-- The game's owner (and admins) see the newest 100 in the same panel ("Reports" tab).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")

local store = DataStoreService:GetDataStore("BugReports_v1")
local remote = ReplicatedStorage:FindFirstChild("BugReport") or Instance.new("RemoteFunction")
remote.Name = "BugReport"
remote.Parent = ReplicatedStorage

local MAX_KEEP = 100
local last = {}

local function isOwner(player)
	if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then return true end
	if game:GetService("RunService"):IsStudio() then return true end
	local admins = player:GetAttribute("IsAdmin")
	return admins == true
end

local function filter(player, text)
	local ok, res = pcall(function()
		local r = TextService:FilterStringAsync(text, player.UserId)
		return r:GetNonChatStringForBroadcastAsync()
	end)
	return ok and res or nil
end

remote.OnServerInvoke = function(player, action, text)
	if action == "Send" then
		if type(text) ~= "string" then return false, "Type what went wrong first." end
		text = text:sub(1, 400)
		if #text:gsub("%s", "") < 5 then return false, "Tell us a little more (a few words)." end
		if last[player] and os.clock() - last[player] < 60 then return false, "Thanks! Please wait a minute before sending another." end
		last[player] = os.clock()
		local clean = filter(player, text)
		if not clean then return false, "Couldn't send right now - try again soon." end
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		local p = root and root.Position or Vector3.zero
		local report = {
			t = os.time(), user = player.Name, id = player.UserId, text = clean,
			pos = string.format("%d, %d, %d", p.X, p.Y, p.Z),
			car = seat and seat.Parent and seat.Parent.Name or "on foot",
			test = workspace:FindFirstChild("TestCars") and workspace.TestCars:FindFirstChild("TestCar_" .. player.Name) ~= nil,
			ver = game.PlaceVersion,
		}
		local ok = pcall(function()
			store:UpdateAsync("list", function(old)
				local list = old or {}
				table.insert(list, 1, report)
				while #list > MAX_KEEP do table.remove(list) end
				return list
			end)
		end)
		if not ok then last[player] = nil return false, "Couldn't send right now - try again soon." end
		return true, "Thanks! Your report was sent. 🙏"
	elseif action == "List" then
		if not isOwner(player) then return false, {} end
		local ok, list = pcall(function() return store:GetAsync("list") end)
		return ok, ok and (list or {}) or {}
	elseif action == "IsOwner" then
		return isOwner(player)
	end
	return false, ""
end
Players.PlayerRemoving:Connect(function(p) last[p] = nil end)
