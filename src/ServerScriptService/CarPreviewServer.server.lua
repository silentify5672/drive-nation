-- CarPreviewServer (25 Nov 2026, phones: faster joining)
-- The 3D car pictures (ServerStorage.CarPreviewModels, ~5,800 parts) used to sit in ReplicatedStorage, so every
-- player downloaded all of them before the game could start. Now ReplicatedStorage.CarPreviews only holds empty
-- stand-ins with the same names and attributes (stats, gearbox, ViewCFrame), and a player's screen asks for the
-- picture models it needs (ReplicatedStorage.CarPreviewLoader). They're copied into that player's own
-- PlayerGui.CarPreviewModels, so only that player downloads them, once.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MODELS = game.ServerStorage:WaitForChild("CarPreviewModels")

local remote = ReplicatedStorage:FindFirstChild("GetCarPreviews") or Instance.new("RemoteFunction")
remote.Name = "GetCarPreviews"
remote.Parent = ReplicatedStorage

local function holderOf(player)
	local pg = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 10)
	if not pg then return nil end
	local h = pg:FindFirstChild("CarPreviewModels")
	if not h then
		h = Instance.new("ScreenGui")
		h.Name = "CarPreviewModels"
		h.Enabled = false
		h.ResetOnSpawn = false -- kept when the character respawns
		h.Parent = pg
	end
	return h
end

remote.OnServerInvoke = function(player, ids)
	if type(ids) ~= "table" then return false end
	local h = holderOf(player)
	if not h then return false end
	local n = 0
	for _, id in ids do
		n += 1
		if n > 100 then break end
		if type(id) == "string" and not h:FindFirstChild(id) then
			local m = MODELS:FindFirstChild(id)
			if m then m:Clone().Parent = h end
		end
	end
	return true
end
