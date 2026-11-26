-- TuneDyno (24 Nov 2026): test track for the tuning shop. Studio Play only (server side).
-- Builds a long flat track far off the map (workspace._Dyno), puts a player car on it with you in the driver's seat,
-- and drives it through CarController's Studio-only hook (car attributes Dyno, DynoThrottle, DynoSteer, DynoHandbrake).
-- Speeds are in studs/s, which is what the speedometer shows as km/h.
--
-- Use (Server, in Play):
--   local D = require(clone of this module)
--   D.track()                               -- build the track once
--   local car = D.setup(player, "Miko3", tune) -- tune = { E=0-3, T=0-3, G=0-3, B=0-3 } or nil (stock)
--   D.accel(car)  -> { t60, t100, v10, v20, vmax, dist }
--   D.brake(car)  -> { from, dist, time, spin (degrees the car turned), locked }
--   D.turns(car)  -> { {v=, rolled=, slid=, lean=}, ... } full-lock turns at rising speeds on the pad
--   D.full(player, id, tune) -> all three, as one line of text
--   D.clear()

local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local CS = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local V = Vector3.new

local D = {}
D.X, D.Y = 30000, 1000 -- far away and high up, so nothing else is near
D.LEN = 8 -- straight track pieces of 2048 studs (16 km)
D.PAD = V(33200, 1000, -1100) -- middle of the big square turning pad

local function flat(v) return V(v.X, 0, v.Z) end

-- steering that keeps the car on a straight line through `origin` going `dir` (DynoSteer +1 = right)
local function holdLine(car, origin, dir)
	local ch = car.Chassis
	local right = V(-dir.Z, 0, dir.X)
	local off = flat(ch.Position - origin):Dot(right)
	local look = flat(ch.CFrame.LookVector)
	look = look.Magnitude > 0.1 and look.Unit or dir
	-- (gentler the faster it goes: at 300+ km/h the first version over-corrected and wobbled off the strip)
	local sp = flat(ch.AssemblyLinearVelocity).Magnitude
	local k = math.clamp(70 / math.max(sp, 1), 0.06, 1)
	-- damped: also counter how fast the car is already turning (yaw rate), or it swings wider and wider
	local yawRate = ch.AssemblyAngularVelocity.Y -- + = turning left
	local h = look:Dot(right) -- + = pointing right of the line
	local s = -(off * 0.02 + h * 2.0 - yawRate * 1.5) * k
	car:SetAttribute("DynoSteer", math.clamp(s, -0.4 * k, 0.4 * k))
end

function D.track()
	local f = workspace:FindFirstChild("_Dyno")
	if f then return f end
	f = Instance.new("Folder")
	f.Name = "_Dyno"
	for i = 0, D.LEN - 1 do
		local p = Instance.new("Part")
		p.Name = "Strip"
		p.Anchored = true
		p.Size = V(600, 4, 2048)
		p.CFrame = CFrame.new(D.X, D.Y - 2, -1024 - i * 2048 + 60)
		p.Material = Enum.Material.Asphalt
		p.Color = Color3.fromRGB(60, 60, 64)
		p.TopSurface = Enum.SurfaceType.Smooth
		p.Parent = f
	end
	local pad = Instance.new("Part")
	pad.Name = "Pad"
	pad.Anchored = true
	pad.Size = V(2048, 4, 2048)
	pad.CFrame = CFrame.new(D.PAD - V(0, 2, 0))
	pad.Material = Enum.Material.Asphalt
	pad.Color = Color3.fromRGB(70, 70, 74)
	pad.TopSurface = Enum.SurfaceType.Smooth
	pad.Parent = f
	f.Parent = workspace
	return f
end

function D.clear()
	if D.car then D.car:Destroy(); D.car = nil end
	local f = workspace:FindFirstChild("_Dyno")
	if f then f:Destroy() end
end

local function zero(car)
	for _, b in car:GetDescendants() do
		if b:IsA("BasePart") then b.AssemblyLinearVelocity = Vector3.zero; b.AssemblyAngularVelocity = Vector3.zero end
	end
end

-- put the car standing still at a ground point, facing dir
function D.place(car, ground, dir)
	local src = SS.PlayerCars:FindFirstChild(car:GetAttribute("PlayerCarId"))
	local cf = CFrame.lookAt(ground, ground + flat(dir).Unit)
	car:SetAttribute("DynoThrottle", 0)
	car:SetAttribute("DynoSteer", 0)
	car:SetAttribute("DynoHandbrake", true)
	pcall(function() car.Chassis:SetNetworkOwner(nil) end)
	zero(car)
	car:PivotTo(cf * src:GetPivot() + V(0, 0.6, 0))
	zero(car)
	task.wait(0.4)
	zero(car)
	local seat = car:FindFirstChild("DriverSeat")
	local hum = seat and seat.Occupant
	local pl = hum and game.Players:GetPlayerFromCharacter(hum.Parent)
	if pl then pcall(function() car.Chassis:SetNetworkOwner(pl) end) end
	task.wait(1.2)
end

-- a fresh copy of the car (with the upgrades in tune), you in the driver's seat, on the start line
function D.setup(player, id, tune)
	D.track()
	if D.car then D.car:Destroy(); D.car = nil end
	-- (a test car left over from a failed setup would sit on the start line and throw the new one off)
	for _, m in workspace:GetDescendants() do if m:IsA("Model") and m:GetAttribute("Dyno") then m:Destroy() end end
	task.wait(0.3)
	local src = SS.PlayerCars:FindFirstChild(id)
	assert(src, "no car " .. tostring(id))
	local car = src:Clone()
	car.Name = "PlayerCar_" .. player.Name
	car:SetAttribute("OwnerUserId", player.UserId)
	car:SetAttribute("PlayerCarId", id)
	car:SetAttribute("Dyno", true)
	car:SetAttribute("DynoThrottle", 0)
	car:SetAttribute("DynoSteer", 0)
	car:SetAttribute("DynoHandbrake", true)
	if tune then
		local T = RS.CarSystem:FindFirstChild("Tuning")
		if T then require(T).apply(car, id, tune) end
	end
	car:PivotTo(CFrame.lookAt(V(D.X, D.Y, 0), V(D.X, D.Y, -1)) * src:GetPivot() + V(0, 0.6, 0))
	car.Parent = workspace:FindFirstChild("PlayerCars") or workspace
	CS:AddTag(car, "Car")
	D.car = car
	task.wait(0.5)
	local char = player.Character
	local seat = car:FindFirstChild("DriverSeat")
	for _ = 1, 4 do
		char:PivotTo(seat.CFrame * CFrame.new(0, 3, 0))
		task.wait(0.2)
		seat:Sit(char.Humanoid)
		task.wait(0.6)
		if char.Humanoid.SeatPart == seat then break end
	end
	assert(char.Humanoid.SeatPart == seat, "couldn't sit in the car")
	task.wait(1.5) -- CarController starts driving
	return car
end

local function speedOf(car)
	return flat(car.Chassis.AssemblyLinearVelocity).Magnitude
end

-- full throttle in a straight line on the track (light steering keeps it in the middle)
function D.accel(car, maxT)
	maxT = maxT or 30
	D.place(car, V(D.X, D.Y, 0), V(0, 0, -1))
	car:SetAttribute("DynoHandbrake", false)
	local t0 = os.clock()
	local r = { vmax = 0 }
	local start = car.Chassis.Position
	car:SetAttribute("DynoThrottle", 1)
	while true do
		RunService.Heartbeat:Wait()
		local t = os.clock() - t0
		local ch = car.Chassis
		local v = speedOf(car)
		r.vmax = math.max(r.vmax, v)
		if not r.t60 and v >= 60 then r.t60 = t end
		if not r.t100 and v >= 100 then r.t100 = t end
		if not r.v10 and t >= 10 then r.v10 = v end
		if not r.v20 and t >= 20 then r.v20 = v end
		-- keep it on the middle line (x = D.X) and pointing straight down the track
		holdLine(car, V(D.X, D.Y, 0), V(0, 0, -1))
		if ch.CFrame.UpVector.Y < 0.5 then r.rolled = true break end
		if t >= maxT or ch.Position.Z < 60 - D.LEN * 2048 + 300 then break end
	end
	r.dist = (car.Chassis.Position - start).Magnitude
	r.tEnd = os.clock() - t0
	car:SetAttribute("DynoThrottle", 0)
	car:SetAttribute("DynoSteer", 0)
	return r
end

-- from a steady 100 (or the car's top speed if lower), full brake in a straight line
function D.brake(car, from)
	from = from or 100
	D.place(car, V(D.X, D.Y, 0), V(0, 0, -1))
	car:SetAttribute("DynoHandbrake", false)
	car:SetAttribute("DynoThrottle", 1)
	local t0 = os.clock()
	while speedOf(car) < from and os.clock() - t0 < 25 do
		RunService.Heartbeat:Wait()
		holdLine(car, V(D.X, D.Y, 0), V(0, 0, -1))
	end
	local r = { from = speedOf(car) }
	local startPos = car.Chassis.Position
	local look0 = flat(car.Chassis.CFrame.LookVector).Unit
	car:SetAttribute("DynoSteer", 0)
	car:SetAttribute("DynoThrottle", -1)
	local tb = os.clock()
	local spin = 0
	while speedOf(car) > 1 and os.clock() - tb < 15 do
		RunService.Heartbeat:Wait()
		local l = flat(car.Chassis.CFrame.LookVector)
		if l.Magnitude > 0.1 then spin = math.max(spin, math.deg(math.acos(math.clamp(l.Unit:Dot(look0), -1, 1)))) end
	end
	r.time = os.clock() - tb
	r.dist = flat(car.Chassis.Position - startPos).Magnitude
	r.spin = spin
	car:SetAttribute("DynoThrottle", 0)
	return r
end

-- on the pad: get up to speed v in a straight line, then full lock for 4 s. Did it roll? Did it slide wide?
function D.turn(car, v)
	local startG = D.PAD + V(-700, 0, 700)
	D.place(car, startG, V(1, 0, -1))
	car:SetAttribute("DynoHandbrake", false)
	car:SetAttribute("DynoThrottle", 1)
	local dir = V(1, 0, -1).Unit
	local t0 = os.clock()
	while speedOf(car) < v and os.clock() - t0 < 25 do
		RunService.Heartbeat:Wait()
		holdLine(car, startG, dir)
	end
	local r = { v = math.floor(speedOf(car)), rolled = false, lean = 0 }
	-- hold the speed (gently) and turn full left for 4 s
	car:SetAttribute("DynoSteer", -1)
	local tt = os.clock()
	local yaw0 = flat(car.Chassis.CFrame.LookVector).Unit
	local turned = 0
	local lastLook = yaw0
	while os.clock() - tt < 4 do
		RunService.Heartbeat:Wait()
		local ch = car.Chassis
		local sp = speedOf(car)
		car:SetAttribute("DynoThrottle", sp < v and 0.6 or 0)
		local up = ch.CFrame.UpVector
		r.lean = math.max(r.lean, math.deg(math.acos(math.clamp(up.Y, -1, 1))))
		if up.Y < 0.5 then r.rolled = true break end
		local l = flat(ch.CFrame.LookVector)
		if l.Magnitude > 0.1 then
			l = l.Unit
			turned += math.deg(math.acos(math.clamp(l:Dot(lastLook), -1, 1)))
			lastLook = l
		end
	end
	r.turned = math.floor(turned) -- degrees turned in 4 s (more = tighter, a car sliding wide turns less)
	r.vEnd = math.floor(speedOf(car))
	r.lean = math.floor(r.lean)
	car:SetAttribute("DynoThrottle", 0)
	car:SetAttribute("DynoSteer", 0)
	car:SetAttribute("DynoThrottle", -1)
	task.wait(2)
	car:SetAttribute("DynoThrottle", 0)
	return r
end

function D.turns(car, speeds)
	local out = {}
	for _, v in speeds or { 40, 70, 100 } do
		local r = D.turn(car, v)
		table.insert(out, r)
		if r.rolled then break end
	end
	return out
end

local function f1(x) return x and string.format("%.1f", x) or "-" end
function D.full(player, id, tune, speeds)
	local car = D.setup(player, id, tune)
	local a = D.accel(car, 25)
	local b = D.brake(car, 100)
	local ts = D.turns(car, speeds)
	local tt = {}
	for _, r in ts do table.insert(tt, string.format("%d:%s%d°/lean%d", r.v, r.rolled and "ROLLED " or "", r.turned or 0, r.lean)) end
	local tag = tune and string.format("E%dT%dG%dB%d", tune.E or 0, tune.T or 0, tune.G or 0, tune.B or 0) or "stock"
	return string.format("%s %s | 0-60 %ss 0-100 %ss v10 %s v20 %s max %s%s | brake %s->0 %s studs %ss spin %d° | turns %s",
		id, tag, f1(a.t60), f1(a.t100), f1(a.v10), f1(a.v20), f1(a.vmax), a.rolled and " ROLLED" or "",
		f1(b.from), f1(b.dist), f1(b.time), math.floor(b.spin), table.concat(tt, " "))
end

return D
