-- TuneLook (24 Nov 2026): checking tool for the tuning shop looks (Part B). Works in Edit or Play.
-- Puts cars in a row on a photo floor far off the map with the looks you choose, so you can screenshot them
-- from the side, back, front and underneath, and checks the parts:
--   rims found next to all 4 wheels, underglow strip inside the car's footprint and below the body, plate text on.
-- Use:  local T = require(game.ServerStorage.DevTools.TuneLook)
--       T.row({"Miko3","Jaeger"}, { R = 4, U = 1, W = 3 }, "TEST 12")  -> report string; T.clear()
--       camera spots for screen_capture: T.views() ; everything is in workspace._TuneLook

local T = {}
local L = require(game.ReplicatedStorage.CarSystem.CarLooks)
-- in Edit, Studio keeps the first copy of a module; call T.reload() after changing CarLooks
function T.reload() L = require(game.ReplicatedStorage.CarSystem.CarLooks:Clone()) end
T.ORIGIN = Vector3.new(-30000, 1000, 0)
T.GAP = 16

function T.clear()
	local f = workspace:FindFirstChild("_TuneLook")
	if f then f:Destroy() end
end

function T.row(ids, look, plate)
	T.clear()
	local f = Instance.new("Folder")
	f.Name = "_TuneLook"
	f.Parent = workspace
	local floor = Instance.new("Part")
	floor.Anchored = true
	floor.Size = Vector3.new(#ids * T.GAP + 40, 1, 80)
	floor.CFrame = CFrame.new(T.ORIGIN + Vector3.new((#ids - 1) * T.GAP / 2, -0.5, 0))
	floor.Color = Color3.fromRGB(70, 72, 78)
	floor.Material = Enum.Material.Asphalt
	floor.Parent = f
	local report = {}
	for i, id in ids do
		local src = game.ServerStorage.PlayerCars:FindFirstChild(id)
		if not src then table.insert(report, id .. ": no model") continue end
		local car = src:Clone()
		for _, s in car:GetDescendants() do if s:IsA("Script") or s:IsA("LocalScript") then s:Destroy() end end
		for _, p in car:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true end end
		L.apply(car, look, plate or "")
		-- stand it on the floor, facing -Z
		local cf, size = car:GetBoundingBox()
		local bottom = cf.Position.Y - size.Y / 2
		local pivot = car:GetPivot()
		car:PivotTo(CFrame.new(T.ORIGIN + Vector3.new((i - 1) * T.GAP, pivot.Position.Y - bottom, 0)) * pivot.Rotation)
		car.Parent = f
		-- checks
		local msg = {}
		local rims = L.rims(car)
		local near = {}
		for _, r in rims do
			for _, w in car:GetChildren() do
				if w:IsA("BasePart") and w:GetAttribute("Front") ~= nil and (r.Position - w.Position).Magnitude < 2.5 then near[w] = true end
			end
		 end
		local n = 0 for _ in near do n += 1 end
		table.insert(msg, "rims " .. #rims .. " parts on " .. n .. "/4 wheels")
		local g = car:FindFirstChild("Underglow")
		if g then
			local cf2, s2 = car:GetBoundingBox()
			local l = cf2:PointToObjectSpace(g.Position)
			local inside = math.abs(l.X) + g.Size.X / 2 <= s2.X / 2 and math.abs(l.Z) + g.Size.Z / 2 <= s2.Z / 2
			local h = g.Position.Y - (cf2.Position.Y - s2.Y / 2)
			table.insert(msg, string.format("glow %.1fx%.1f %s, %.2f above ground", g.Size.X, g.Size.Z, inside and "inside" or "STICKS OUT", h))
		elseif look and (look.U or 0) > 0 then
			table.insert(msg, "NO GLOW")
		end
		local plateP = car:FindFirstChild("PlateRear", true)
		table.insert(msg, plateP and (plateP:FindFirstChild("PlateText") and "plate text on (" .. plateP:FindFirstChild("PlateText").Face.Name .. ")" or "plate standard") or "NO PLATE PART")
		table.insert(report, id .. ": " .. table.concat(msg, ", "))
	end
	return table.concat(report, "\n")
end

-- camera spots (position, look-at) for screenshots of car i
function T.views(i)
	local c = T.ORIGIN + Vector3.new(((i or 1) - 1) * T.GAP, 2, 0)
	return {
		side = { c + Vector3.new(14, 3, -6), c },
		back = { c + Vector3.new(4, 3, 14), c },
		low = { c + Vector3.new(10, 0.6, -8), c + Vector3.new(0, 0.5, 0) },
	}
end

return T
