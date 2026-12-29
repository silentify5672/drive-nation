-- RampAssist (also slopes everywhere, 2026-11-12): steep car-park ramps (parts with the attribute RampAssist) would be too steep for small engines.
-- While the car you're driving sits on one, a force cancels the pull of gravity down the slope, so the ramp
-- drives like a flat road (and the car doesn't roll back when you stop on it).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer

local REAL_G = 35.3 -- real gravity in studs/s2 (1 stud = 0.278 m)
local SLOPE_CANCEL = math.clamp(1 - REAL_G / workspace.Gravity, 0, 1)
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
local force, att, forCar

local function clear()
	if force then force:Destroy() end
	if att then att:Destroy() end
	force, att, forCar = nil, nil, nil
end

RunService.Heartbeat:Connect(function()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if not (seat and seat:IsA("VehicleSeat")) then if force then clear() end return end
	local car = seat.Parent
	local ch = car and car:FindFirstChild("Chassis")
	if not ch then return end
	-- bikes hold their own speed on slopes (BikeClient)
	if car:GetAttribute("BikeId") then if force then clear() end return end
	if forCar ~= car then
		clear()
		att = Instance.new("Attachment"); att.Name = "RampAssistAtt"; att.Parent = ch
		force = Instance.new("VectorForce"); force.Name = "RampAssist"; force.Attachment0 = att
		force.RelativeTo = Enum.ActuatorRelativeTo.World; force.ApplyAtCenterOfMass = true; force.Force = Vector3.zero
		force.Parent = ch
		forCar = car
	end
	rp.FilterDescendantsInstances = { car, player.Character }
	local hit = workspace:Raycast(ch.Position, Vector3.new(0, -8, 0), rp)
	if hit then
		local n = hit.Normal
		local g = Vector3.new(0, -workspace.Gravity, 0)
		local along = g - n * g:Dot(n) -- the part of gravity that pulls the car down the slope
		-- The game's gravity is about 5.6x real gravity (1 stud/s = 1 km/h, so 9.81 m/s2 = ~35 studs/s2).
		-- On any slope we cancel the extra part, so cars climb and roll down hills like real cars:
		-- a C3 car keeps good speed uphill and doesn't rocket away downhill. Grip still uses full gravity.
		-- Car-park ramps (attribute RampAssist) stay fully cancelled (drive like a flat road).
		-- (25 Nov) the Rustvale mega ramp's in-run (attribute NoRampAssist) keeps full gravity, so cars really pick up speed
		local k = hit.Instance:GetAttribute("RampAssist") and 1 or (hit.Instance:GetAttribute("NoRampAssist") and 0 or SLOPE_CANCEL)
		force.Force = -along * ch.AssemblyMass * k
	else
		force.Force = Vector3.zero
	end
end)
