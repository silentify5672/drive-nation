-- ExistingCarFixes (round 47, the review list of 2026-11-17): fixes for the older player cars, run on every copy
-- and by ReadyCarSpecs after a rebuild. F[id](car, NC): NC = NewCarsR47 (for flatLamp); works without it too
-- (previews have no chassis or lights: only the body changes are made there).
local F = {}
local function base(car) local ch = car:FindFirstChild("Chassis"); return ch and ch.CFrame or car:GetPivot(), ch end
local function each(car, test, fn)
	local b = base(car)
	local n = 0
	for _, p in car:GetDescendants() do
		if p:IsA("BasePart") then
			local l = b:PointToObjectSpace(p.Position)
			if test(p, l) then fn(p, l); n += 1 end
		end
	end
	return n
end
-- old glow pieces of one lamp kind go (they floated outside the body or sat hidden inside it)
local function clearLamps(car, holders)
	local lights = car:FindFirstChild("Lights")
	if not lights then return end
	for _, hn in holders do
		local h = lights:FindFirstChild(hn)
		if h then for _, g in h:GetChildren() do if g:IsA("BasePart") and not g:GetAttribute("Flat") then g:Destroy() end end end
	end
end

-- Harbor: a grey primer layer showed through on the left rear door / quarter: every dark paint panel is white
F.Harbor = function(car)
	local W = Color3.fromRGB(248, 248, 248)
	each(car, function(p) return p.Name == "BodyPaint" and math.abs(p.Color.R * 255 - 50) < 2 and math.abs(p.Color.G * 255 - 50) < 2 end, function(p) p.Color = W end)
	if car:GetAttribute("PaintColor") then car:SetAttribute("PaintColor", W) end
end

-- Vantor: the two fog lamp covers in the front bumper were plain white squares: dark housings
F.Vantor = function(car)
	each(car, function(p, l)
		return (p.Name == "BodyHeadlights" or p.Name == "BodyLights") and p.Material == Enum.Material.Glass and l.Y < 0.7 and math.abs(l.X) > 1.7 and l.Z < -7.5 and p.Size.X < 1.3 and p.Size.Y < 1.2
	end, function(p) p.Color = Color3.fromRGB(28, 28, 32); p.Material = Enum.Material.SmoothPlastic end)
end

-- Arlo / Arlo Premium: the lamp lenses were Glass, which hides the glows behind them: plastic lenses (red at the back)
local function arlo(car)
	each(car, function(p, l) return p.Name == "BodyGlass" and math.abs(l.Z) > 6.5 and l.Y < 2 end, function(p, l)
		p.Material = Enum.Material.SmoothPlastic
		if l.Z > 0 then p.Color = Color3.fromRGB(120, 20, 22); p.Transparency = 0.3 else p.Color = Color3.fromRGB(220, 226, 232); p.Transparency = 0.7 end
	end)
end
-- ... and the tail, indicator and reversing glows sat deep inside the lens: new ones on its surface
local function arloLamps(car, NC)
	arlo(car)
	if not (NC and car:FindFirstChild("Lights") and car:FindFirstChild("Chassis")) then return end
	clearLamps(car, { "TailLight_Left", "TailLight_Right", "Indicator_RearLeft", "Indicator_RearRight", "ReverseLight_Left", "ReverseLight_Right" })
	for _, s in { -1, 1 } do
		NC.roundLamp(car, { s * 2.40, 1.74, 7.78 }, { s * 0.35, 0, 0.94 }, 0.42, "tail")
		NC.flatLamp(car, { s * 1.98, 1.62, 7.90 }, { s * 0.2, 0, 0.98 }, 0.3, 0.11, "ind")
		NC.flatLamp(car, { s * 1.98, 1.84, 7.90 }, { s * 0.2, 0, 0.98 }, 0.3, 0.1, "rev")
	end
end
F.Arlo = arloLamps
F.ArloPremium = arloLamps

-- Okami: the tail glows sat inside the car: new ones on the thin light bar and the low red lamps; the rear wiper crossed the plate
F.Okami = function(car, NC)
	for _, p in car:GetDescendants() do if p:IsA("BasePart") and p.Name == "RearWiper" then p.Transparency = 1 end end
	if not (NC and car:FindFirstChild("Lights") and car:FindFirstChild("Chassis")) then return end
	clearLamps(car, { "TailLight_Left", "TailLight_Right" })
	for _, s in { -1, 1 } do
		NC.flatLamp(car, { s * 1.45, 2.27, 7.93 }, { 0, 0, 1 }, 0.95, 0.09, "tail")
		NC.flatLamp(car, { s * 2.40, 0.15, 7.84 }, { 0, 0, 1 }, 0.16, 0.55, "tail")
	end
end

-- Nimbus Fastback: the tail and reversing glows floated beside the bumper and it had no rear indicators: new ones on the
-- light bar across the tailgate
F.NimbusFastback = function(car, NC)
	if not (NC and car:FindFirstChild("Lights") and car:FindFirstChild("Chassis")) then return end
	clearLamps(car, { "TailLight_Left", "TailLight_Right", "ReverseLight_Left", "ReverseLight_Right", "Indicator_RearLeft", "Indicator_RearRight" })
	for _, s in { -1, 1 } do
		NC.flatLamp(car, { s * 1.75, 2.07, 8.58 }, { 0, 0, 1 }, 1.1, 0.1, "tail")
		NC.flatLamp(car, { s * 2.62, 2.06, 8.50 }, { s * 0.25, 0, 0.97 }, 0.4, 0.1, "ind")
		NC.flatLamp(car, { s * 0.95, 2.08, 8.62 }, { 0, 0, 1 }, 0.3, 0.09, "rev")
	end
end

-- round 48: raise the body of the lowest cars (wheels and struts move down, GroundY follows)
-- so bumpers don't dip into slopes, speed bumps and kerbs. Safe to run twice (attribute RideLift).
F.LIFT = { VenerraGTR = 0.38, HanuHatch = 0.38, TaurexRoadster = 0.15, TaurexGale = 0.12, RaidenR4 = 0.12, ArdenteXK = 0.12 }
function F.lift(car, L)
	local d = L - (car:GetAttribute("RideLift") or 0)
	if math.abs(d) < 1e-3 then return false end
	local ch = car:FindFirstChild("Chassis")
	if not ch then return false end
	local down = car:GetPivot():VectorToWorldSpace(Vector3.new(0, -d, 0))
	for _, w in ipairs({ "FrontLeft", "FrontRight", "RearLeft", "RearRight" }) do
		for _, an in ipairs({ "_StrutAttachment", "_SpringTop" }) do
			local a = ch:FindFirstChild("Wheel_" .. w .. an)
			if a then a.Position = a.Position + Vector3.new(0, -d, 0) end
		end
		for _, pn in ipairs({ "", "_Hub", "_Strut" }) do
			local p = car:FindFirstChild("Wheel_" .. w .. pn)
			if p then p.CFrame = p.CFrame + down end
		end
	end
	for _, p in ipairs(car:GetChildren()) do
		if p:IsA("BasePart") and (p.Name == "WheelRim" or p.Name == "WheelTyre" or p.Name == "WheelCaliper") then p.CFrame = p.CFrame + down end
	end
	car:SetAttribute("GroundY", (car:GetAttribute("GroundY") or -1.4) - d)
	car:SetAttribute("RideLift", L)
	return true
end

function F.apply(car, NC)
	local id = car:GetAttribute("ModelId") or car.Name
	if F.LIFT[id] then F.lift(car, F.LIFT[id]) end
	local f = F[id]
	if not f then return false end
	if car:GetAttribute("FixedR47") then return "already" end
	f(car, NC)
	car:SetAttribute("FixedR47", true)
	return true
end

return F
