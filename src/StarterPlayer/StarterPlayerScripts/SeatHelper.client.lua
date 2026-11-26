-- SeatHelper: the server can ask you to get out of a seat (e.g. you slipped into a locked car: PassengerServer).
-- Your character is controlled by your own computer, so the jump has to happen here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
-- While you're sitting in any car, the "Drive" buttons (F) of cars around you are hidden.
local function seated()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.SeatPart ~= nil
end
local prompts = {}
local function fix(p)
	if seated() and p.Enabled then p.Enabled = false end
end
local function track(p)
	if not (p:IsA("ProximityPrompt") and p.Name == "DrivePrompt") or prompts[p] then return end
	prompts[p] = p:GetPropertyChangedSignal("Enabled"):Connect(function() fix(p) end)
	p.Destroying:Connect(function() if prompts[p] then prompts[p]:Disconnect(); prompts[p] = nil end end)
	fix(p)
end
for _, d in workspace:GetDescendants() do track(d) end
workspace.DescendantAdded:Connect(track)
local function refreshAll()
	local s = seated()
	for p in prompts do
		if s then p.Enabled = false
		else
			-- back on foot: show it again if that car's driver seat is free
			local seat = p.Parent
			p.Enabled = not (seat and seat:IsA("Seat") and seat.Occupant)
		end
	end
end
local function hookChar(char)
	local hum = char:WaitForChild("Humanoid")
	hum:GetPropertyChangedSignal("SeatPart"):Connect(refreshAll)
	refreshAll()
end
if player.Character then task.spawn(hookChar, player.Character) end
player.CharacterAdded:Connect(hookChar)

local ev = ReplicatedStorage:WaitForChild("LeaveSeat", 30)
if not ev then return end
ev.OnClientEvent:Connect(function()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local seat = hum.SeatPart
	if seat then
		local w = seat:FindFirstChild("SeatWeld")
		if w then w:Destroy() end
	end
	hum.Sit = false
	hum:ChangeState(Enum.HumanoidStateType.Jumping)
end)
