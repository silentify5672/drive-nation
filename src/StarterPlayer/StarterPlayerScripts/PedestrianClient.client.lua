-- PedestrianClient: swings the arms and legs of the walking people (only on this player's screen,
-- so it costs the server nothing). The server just moves each person's invisible root part.
local RunService = game:GetService("RunService")
local folder = workspace:WaitForChild("Pedestrians")

local people = {} -- model -> { joints, phase }
local function track(m)
	local torso = m:WaitForChild("Torso", 5)
	if not torso then return end
	local j = {}
	for _, n in { "LeftArm", "RightArm", "LeftLeg", "RightLeg" } do j[n] = torso:WaitForChild(n .. "Joint", 5) end
	people[m] = { j = j, phase = math.random() * 6 }
end
for _, m in folder:GetChildren() do task.spawn(track, m) end
folder.ChildAdded:Connect(function(m) task.spawn(track, m) end)
folder.ChildRemoved:Connect(function(m) people[m] = nil end)
-- staff (petrol station attendant ...) are built the same way
task.spawn(function()
	local staff = workspace:WaitForChild("TownStaff", 60)
	if not staff then return end
	for _, m in staff:GetChildren() do task.spawn(track, m) end
	staff.ChildAdded:Connect(function(m) task.spawn(track, m) end)
	staff.ChildRemoved:Connect(function(m) people[m] = nil end)
end)

RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera.CFrame.Position
	for m, p in people do
		local root = m.PrimaryPart
		if root and not m:GetAttribute("Fallen") and (root.Position - cam).Magnitude < 180 then
			local walk = m:GetAttribute("Walk") or 0
			local run = m:GetAttribute("Run") == true
			local pose = m:GetAttribute("Pose")
			local amp = math.clamp(walk / 5, 0, 1) * (run and 0.95 or 0.7)
			p.phase += dt * (2 + walk * (run and 0.9 or 1.3))
			local s = math.sin(p.phase) * amp
			local j = p.j
			if j.LeftLeg then j.LeftLeg.Transform = CFrame.Angles(s, 0, 0) end
			if j.RightLeg then j.RightLeg.Transform = CFrame.Angles(-s, 0, 0) end
			if j.LeftArm then j.LeftArm.Transform = CFrame.Angles(-s * (run and 1.1 or 0.8), 0, 0) end
			if j.RightArm then
				if pose == "Phone" then
					j.RightArm.Transform = CFrame.Angles(math.rad(70), 0, math.rad(-12)) -- looking at a phone
				elseif pose == "Stick" then
					j.RightArm.Transform = CFrame.Angles(math.rad(15) + s * 0.3, 0, 0) -- leaning on a stick
				elseif pose == "Fill" then
					j.RightArm.Transform = CFrame.Angles(math.rad(65), 0, math.rad(-8)) -- holding the fuel nozzle
					if j.LeftArm then j.LeftArm.Transform = CFrame.Angles(math.rad(10), 0, math.rad(6)) end
				elseif pose == "Wipe" then
					local t = os.clock() * 7
					j.RightArm.Transform = CFrame.Angles(math.rad(110) + math.sin(t) * 0.25, 0, math.rad(-20) + math.cos(t) * 0.45) -- cleaning the windscreen
				elseif pose == "Wave" then
					j.RightArm.Transform = CFrame.Angles(0, 0, math.rad(150) + math.sin(os.clock() * 9) * 0.35)
				elseif pose == "Strum" then
					local t = os.clock() * 8
					j.RightArm.Transform = CFrame.Angles(math.rad(40) + math.sin(t) * 0.18, 0, math.rad(25))
					if j.LeftArm then j.LeftArm.Transform = CFrame.Angles(math.rad(70), 0, math.rad(-30)) end
				elseif pose == "Serve" then
					j.RightArm.Transform = CFrame.Angles(math.rad(55), 0, 0)
					if j.LeftArm then j.LeftArm.Transform = CFrame.Angles(math.rad(55), 0, 0) end
				else
					j.RightArm.Transform = CFrame.Angles(s * (run and 1.1 or 0.8), 0, 0)
				end
			end
		end
	end
end)
