-- ForestFindsServer (27 Nov): the hidden spots of Timberline Forest (list: ReplicatedStorage.ForestFinds).
--   * Reach a spot (in a car or on foot) and it's found: $300 and 25 XP the first time, with a pop-up.
--   * Finding every spot pays a $3,000 bonus (and 100 XP) once.
--   * Saved on the player as ForestFound (",HiddenCave,Lookout_East,") by PlayerDataServer.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local SPOTS = require(ReplicatedStorage:WaitForChild("ForestFinds"))
local Progression = require(ServerStorage:WaitForChild("Progression"))

local CASH, XP = 300, 25
local ALL_CASH, ALL_XP = 3000, 100

local function countFound(str)
	local n = 0
	for _, s in SPOTS do if string.find(str, "," .. s.id .. ",", 1, true) then n += 1 end end
	return n
end

local function check(player)
	if player:GetAttribute("DataStatus") ~= "Loaded" then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local pos = root.Position
	-- quick skip: the forest is west / north of the old map
	if pos.X > -1000 and pos.Z > -5300 then return end
	local found = player:GetAttribute("ForestFound") or ""
	for _, s in SPOTS do
		if not string.find(found, "," .. s.id .. ",", 1, true) then
			local d = pos - s.pos
			local near
			if s.full then near = d.Magnitude < s.r
			else near = Vector3.new(d.X, 0, d.Z).Magnitude < s.r and math.abs(d.Y) < 25 end
			if near then
				found = (found == "" and "," or found) .. s.id .. ","
				player:SetAttribute("ForestFound", found)
				local n = countFound(found)
				Progression.reward(player, { cash = CASH, xp = XP, reason = "Found " .. s.name .. " (" .. n .. "/" .. #SPOTS .. ")" })
				if n >= #SPOTS and player:GetAttribute("ForestAllPaid") ~= true then
					player:SetAttribute("ForestAllPaid", true)
					task.delay(2.5, function()
						if player.Parent then Progression.reward(player, { cash = ALL_CASH, xp = ALL_XP, reason = "Every forest spot found!" }) end
					end)
				end
				break
			end
		end
	end
end

task.spawn(function()
	while true do
		task.wait(0.5)
		for _, p in Players:GetPlayers() do task.spawn(check, p) end
	end
end)
