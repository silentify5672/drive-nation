local L = {}
function L.glow(lens, level)
	if level <= 0 then
		lens.Material = Enum.Material[lens:GetAttribute("OffMat") or "SmoothPlastic"]
		lens.Color = lens:GetAttribute("OffColor") or lens.Color
		lens.Reflectance = lens:GetAttribute("Refl") or 0
	else
		lens.Material = Enum.Material.Neon
		lens.Color = (level == 1 and lens:GetAttribute("DimColor")) or lens:GetAttribute("OnColor") or lens.Color
		lens.Reflectance = 0
	end
	if lens:GetAttribute("OffTrans") ~= nil then
		lens.Transparency = level <= 0 and lens:GetAttribute("OffTrans") or (level == 1 and lens:GetAttribute("DimTrans") or lens:GetAttribute("OnTrans"))
	end
end
-- all lamps on (brake, lights, indicators, reverse) or off
function L.set(car, on)
	for _, p in car.Lights:GetChildren() do
		local any = false
		for _, c in p:GetChildren() do
			if c:IsA("BasePart") and c:GetAttribute("Role") then any = true; L.glow(c, on and 2 or 0) end
		end
		if not any and p:IsA("BasePart") then
			if p:GetAttribute("HideWhenOff") then p.Transparency = on and 0.15 or 1 end
			if on then p.Material = Enum.Material.Neon end
		end
	end
end
return L
