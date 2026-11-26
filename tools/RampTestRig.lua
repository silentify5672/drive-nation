-- RampTestRig (Studio, Play mode, Server): drives a real car over a jump with the same air physics players get
-- (ReplicatedStorage.StuntPhysics). The wheels roll freely (no motor braking); a push stands in for the engine.
-- R.drive(carName, start, dir, accel, vmax, pushUntil, seconds) -> result table + text
local RS = game:GetService("RunService")
local Physics = require(game.ReplicatedStorage.StuntPhysics)
local R = {}

function R.drive(carName, start, dir, accel, vmax, pushUntil, maxT)
	local src = game.ServerStorage.PlayerCars:FindFirstChild(carName)
	local car = src:Clone()
	for _, s in ipairs(car:GetDescendants()) do
		if s:IsA("BaseScript") then s:Destroy() elseif s:IsA("HingeConstraint") then s.ActuatorType = Enum.ActuatorType.None end
	end
	dir = Vector3.new(dir.X, 0, dir.Z).Unit
	car:PivotTo(CFrame.lookAt(start + Vector3.new(0, 3, 0), start + Vector3.new(0, 3, 0) + dir))
	car.Parent = workspace
	for _, p in ipairs(car:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = false end end
	local ch = car.PrimaryPart
	local st = Physics.new(car, ch)
	task.wait(0.3)
	local t0, last = os.clock(), os.clock()
	local res = { air = 0, dist = 0, takeoff = 0, crash = false, upright = 1, maxAlong = 0, flips = 0, hardest = 0 }
	local airStart, take, lastSpeed, wasAir = nil, nil, 0, false
	local minUp = 1
	while os.clock() - t0 < maxT do
		local now = os.clock()
		local dt = now - last
		last = now
		local p = ch.Position
		local along = (p - start):Dot(dir)
		res.maxAlong = math.max(res.maxAlong, along)
		local mode = Physics.step(st, nil)
		local v = ch.AssemblyLinearVelocity
		local sp = v.Magnitude
		if mode == "ground" then
			if along < pushUntil then
				local fwd = ch.CFrame.LookVector
				local s = v:Dot(fwd)
				local ns = math.min(s + accel * dt, vmax)
				if ns > s then ch.AssemblyLinearVelocity = v + fwd * (ns - s) end
			end
			if wasAir and airStart then
				local a = now - airStart
				if a > res.air then
					res.air = a
					res.dist = Vector3.new(p.X - take.X, 0, p.Z - take.Z).Magnitude
					res.takeoff = res.takeoffNow or 0
					res.landAt = p
					res.landLoss = lastSpeed - sp
				end
			end
			wasAir = false
		else
			if not wasAir then airStart, take, res.takeoffNow = now, p, sp end
			wasAir = true
		end
		-- a hard stop on the ground = a crash
		if mode == "ground" and lastSpeed > 40 and (lastSpeed - sp) > math.max(30, lastSpeed * 0.55) then res.crash = true end
		minUp = math.min(minUp, ch.CFrame.UpVector.Y)
		lastSpeed = sp
		RS.Heartbeat:Wait()
	end
	res.upright = ch.CFrame.UpVector.Y
	res.minUp = minUp
	res.endPos = ch.Position
	Physics.destroy(st)
	car:Destroy()
	res.text = string.format("air %.2fs  %.0f studs (%.0f m)  takeoff %.0f  landLoss %.0f  minUp %.2f  end up %.2f  %s  got %.0f",
		res.air, res.dist, res.dist * 0.278, res.takeoff, res.landLoss or 0, minUp, res.upright, res.crash and "CRASH" or "ok", res.maxAlong)
	return res
end

return R
