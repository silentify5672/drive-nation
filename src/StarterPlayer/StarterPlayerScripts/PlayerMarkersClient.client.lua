-- PlayerMarkersClient: shows the other players in this server on the minimap and the big map.
-- Uses the MapPos / MapDriving attributes that PlayerMapPositions (server) puts on each Player.
-- Markers are Vector3Values in PlayerGui.MapMarkers (the same folder the maps already draw):
--   Icon = 🚗 or 🚶, Color = the player's own colour, PlayerName = shown under it on the big map,
--   NoRim = true so far-away players don't crowd the edge of the minimap.
local Players = game:GetService("Players")
local player = Players.LocalPlayer

local COLOURS = {
	Color3.fromRGB(90, 170, 255), Color3.fromRGB(255, 120, 120), Color3.fromRGB(120, 230, 140),
	Color3.fromRGB(255, 170, 70), Color3.fromRGB(200, 130, 255), Color3.fromRGB(80, 220, 220),
	Color3.fromRGB(255, 120, 200), Color3.fromRGB(230, 230, 110),
}
local function colourFor(p) return COLOURS[(p.UserId % #COLOURS) + 1] end

local function folder()
	local f = player.PlayerGui:FindFirstChild("MapMarkers")
	if not f then
		f = Instance.new("Folder")
		f.Name = "MapMarkers"
		f.Parent = player.PlayerGui
	end
	return f
end

local markers = {} -- [Player] = Vector3Value
Players.PlayerRemoving:Connect(function(p)
	if markers[p] then markers[p]:Destroy(); markers[p] = nil end
end)

while true do
	for _, p in Players:GetPlayers() do
		if p ~= player then
			local pos = p:GetAttribute("MapPos")
			local v = markers[p]
			if typeof(pos) == "Vector3" then
				if not v or not v.Parent then
					v = Instance.new("Vector3Value")
					v.Name = "Player_" .. p.Name
					v:SetAttribute("Color", colourFor(p))
					v:SetAttribute("NoRim", true)
					v:SetAttribute("PlayerName", p.DisplayName)
					v.Parent = folder()
					markers[p] = v
				end
				v.Value = pos
				v:SetAttribute("Icon", p:GetAttribute("MapDriving") and "🚗" or "🚶")
			elseif v then
				v:Destroy(); markers[p] = nil
			end
		end
	end
	task.wait(0.5)
end
