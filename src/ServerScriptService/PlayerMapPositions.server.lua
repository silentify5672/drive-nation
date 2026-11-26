-- PlayerMapPositions (creator, 17 Nov: "players can see where other players in the same server are").
-- Far-away characters may not be loaded on other players' screens, so the server shares each
-- player's position as attributes on the Player: MapPos (Vector3) and MapDriving (true in a car).
-- PlayerMarkersClient turns them into map markers.
local Players = game:GetService("Players")
while true do
	for _, p in Players:GetPlayers() do
		local char = p.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root then
			local seat = hum and hum.SeatPart
			local pos = (seat and seat:IsA("VehicleSeat")) and seat.Position or root.Position
			p:SetAttribute("MapPos", Vector3.new(math.floor(pos.X), math.floor(pos.Y), math.floor(pos.Z)))
			p:SetAttribute("MapDriving", seat ~= nil and seat:IsA("VehicleSeat"))
		else
			p:SetAttribute("MapPos", nil)
		end
	end
	task.wait(0.5)
end
