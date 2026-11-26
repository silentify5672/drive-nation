-- JobBayClient (2026-11-19, creator: "add a yellow box where they have to park the car so the job list appears").
-- Every job stop (Workspace.Jobs zones with a Depot) has a yellow outline on the ground (Workspace.Jobs.JobBays,
-- one model per zone with ZoneCF / ZoneSize attributes). When you drive into one it turns green, like the
-- parking bay in the driving test, so you know you're in the right spot.

local Players = game:GetService("Players")

local player = Players.LocalPlayer
local YELLOW = Color3.fromRGB(255, 206, 40)
local GREEN = Color3.fromRGB(90, 230, 120)

local lit -- the bay that is green right now

local function paint(bay, col)
	for _, p in bay:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Words" then p.Color = col end
		if p:IsA("TextLabel") then p.TextColor3 = col end
	end
end

local function inside(bay, pos)
	local cf, size = bay:GetAttribute("ZoneCF"), bay:GetAttribute("ZoneSize")
	if typeof(cf) ~= "CFrame" or typeof(size) ~= "Vector3" then return false end
	local l = cf:PointToObjectSpace(pos)
	return math.abs(l.X) <= size.X / 2 and math.abs(l.Z) <= size.Z / 2 and math.abs(l.Y) <= size.Y / 2 + 2
end

while true do
	task.wait(0.3)
	local now
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	local folder = workspace:FindFirstChild("Jobs") and workspace.Jobs:FindFirstChild("JobBays")
	if seat and seat:IsA("VehicleSeat") and folder then
		for _, bay in folder:GetChildren() do
			if inside(bay, seat.Position) then now = bay break end
		end
	end
	if now ~= lit then
		if lit and lit.Parent then paint(lit, YELLOW) end
		if now then paint(now, GREEN) end
		lit = now
	end
end
