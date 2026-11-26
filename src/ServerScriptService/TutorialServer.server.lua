-- TutorialServer: the first-time tutorial (steps are shown and checked by StarterPlayerScripts.TutorialClient).
-- Saved: TutorialDone (PlayerDataServer), set as soon as it starts, so it only shows on a player's first visit.
-- Finishing it (same visit) pays $100 + 100 XP; skipping just hides it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local P = require(game.ServerStorage:WaitForChild("Progression"))

local remote = ReplicatedStorage:FindFirstChild("Tutorial") or Instance.new("RemoteEvent")
remote.Name = "Tutorial"
remote.Parent = ReplicatedStorage

---------------------------------------------------------------- new-player funnel (20 Nov, first minute)
-- Roblox's onboarding funnel (Creator Dashboard > Analytics > Funnels): where new players stop.
--   1 Joined  2 Got a car  3 First drive  4 First delivery  5 Reached the Driving Centre  6 Passed C1
-- Only for players on their first visit (the tutorial started this visit). Each step once, in order.
local AnalyticsService = game:GetService("AnalyticsService")
local FUNNEL = { "Joined", "Got a car", "First drive", "First delivery", "Reached Driving Centre", "Passed C1" }
local reached = {} -- [player] = highest step logged
local function funnel(player, n)
	if not reached[player] or n <= reached[player] then return end
	for k = reached[player] + 1, n do
		pcall(function() AnalyticsService:LogOnboardingFunnelStepEvent(player, k, FUNNEL[k]) end)
	end
	reached[player] = n
end
local function watch(player)
	local function check()
		if not reached[player] then return end
		if (player:GetAttribute("OwnedCars") or "") ~= "" then funnel(player, 2) end
		if (player:GetAttribute("Deliveries") or 0) > 0 then funnel(player, 4) end
		if (player:GetAttribute("Licences") or ""):find("C1_") then funnel(player, 6) end
	end
	for _, a in { "OwnedCars", "Deliveries", "Licences" } do player:GetAttributeChangedSignal(a):Connect(check) end
	return check
end

local started = {} -- [player] = os.clock() when this visit's tutorial began (the reward is only for that run)
remote.OnServerEvent:Connect(function(player, action, arg)
	if player:GetAttribute("DataStatus") == nil then return end
	if action == "Start" then
		-- it only ever starts once: saved as done straight away, so it won't show again next time
		if player:GetAttribute("TutorialDone") == true then return end
		started[player] = os.clock()
		player:SetAttribute("TutorialDone", true)
		player:SetAttribute("TutorialActive", true) -- (other pop-ups wait until the tutorial is over)
		player:SetAttribute("NewPlayer", true)
		reached[player] = 0
		funnel(player, 1)
		watch(player)()
	elseif action == "Skip" then
		started[player] = nil
		player:SetAttribute("TutorialDone", true)
		player:SetAttribute("TutorialActive", nil)
	elseif action == "Done" then
		player:SetAttribute("TutorialActive", nil)
		-- must have spent a little while on it (the steps take at least half a minute)
		if not started[player] or os.clock() - started[player] < 20 then return end
		started[player] = nil
		P.reward(player, { cash = 500, xp = 100, reason = "Tutorial complete" })
	elseif action == "Funnel" and (arg == 3 or arg == 5) then
		funnel(player, arg)
	end
end)
Players.PlayerRemoving:Connect(function(p) started[p] = nil; reached[p] = nil end)
