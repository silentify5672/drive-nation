-- ReadyCarSpecs: the Drive Nation models made from Roblox's own free vehicle bodies (see ReadyBodyKit).
-- Made-up model names only (no real brands). Source models live in ServerStorage.Store_Roblox*.
local SS = game:GetService("ServerStorage")
local rgb = Color3.fromRGB
local grey = rgb(70, 72, 78)
local function cc(name) return function() return SS.CreatorCarSources[name] end end

-- generic = true: free models from other creators (made-up brands), converted by RB.prepare; length = car length
-- in studs; they keep their own colour. Names are our own.
local SPECS = {
	{ id = "Cascade", src = function() return SS.Store_RobloxSedan["Sedan (white)"] end, scale = 0.85, colour = rgb(170, 174, 182), rimColour = grey,
	  licenceClass = "C1", modelName = "Cascade Saloon",
	  attrs = { EngineType = "Small", SeatMinY = -0.45 } },
	{ id = "Meridian", src = function() return SS.Store_RobloxPoliceCar["Police Car"] end, scale = 0.85, colour = rgb(28, 82, 168),
	  removeNames = { "light_red" }, noWiper = true, licenceClass = "C2", modelName = "Meridian GT Saloon",
	  attrs = { EngineType = "Smooth", Power = 125000, MaxSpeed = 150, Torque = 5200, SeatMinY = -0.45 } },
	{ id = "Summit", src = function() return SS.Store_RobloxSUV["SUV (white)"] end, scale = 0.82, colour = rgb(22, 92, 58),
	  licenceClass = "C2", modelName = "Summit SUV",
	  attrs = { EngineType = "Smooth", Power = 135000, MaxSpeed = 140, Torque = 6000, DriveWheels = "All", SpringStiffness = 28000 } },
	{ id = "Blaze", src = function() return SS.Store_RobloxSports["Sports Car (red)"] end, scale = 0.92, colour = rgb(236, 120, 34), noWiper = true,
	  licenceClass = "C4", modelName = "Blaze GT",
	  attrs = { EngineType = "Sports", Power = 190000, MaxSpeed = 185, Torque = 6500, DriveWheels = "Rear", Redline = 8000, DragCoef = 0.018,
		  Gears = "3.1,2.1,1.6,1.25,1.0", SeatMinY = -0.8 } },
	{ id = "Ridgeback", src = function() return SS.Store_RobloxPickup["Pickup Truck (white)"] end, scale = 0.78, colour = rgb(236, 238, 240),
	  licenceClass = "C3", modelName = "Ridgeback Pickup", after = function(car, RB) RB.pillar(car, { z = -0.6, xBot = 3.08, yBot = 3.5, xTop = 2.62, yTop = 5.28, w = 0.42, colour = Color3.fromRGB(10, 10, 12) }) end,
	  attrs = { EngineType = "V8", Power = 160000, MaxSpeed = 150, Torque = 7500, DriveWheels = "Rear", Redline = 6000, SpringStiffness = 30000, MaxSteerAngle = 45 } },

	-- other creators' cars
	{ id = "Nomad", src = cc("Nomad"), generic = true, length = 15.5, licenceClass = "C1", modelName = "Nomad Estate",
	  attrs = { EngineType = "Small" } },
	{ id = "Arlo", src = cc("Arlo"), generic = true, length = 17, licenceClass = "C1", modelName = "Arlo Saloon",
	  attrs = { WindscreenZ = -3.0, EngineType = "Small" } },
	{ id = "NimbusCompact", src = cc("NimbusCompact"), generic = true, length = 16.5, licenceClass = "C1", modelName = "Nimbus Compact",
	  attrs = { EngineType = "Small" } },
	-- (the Premium source model has a door stuck open, so it uses the Arlo body in its dark blue)
	{ id = "ArloPremium", src = cc("Arlo"), generic = true, length = 17, licenceClass = "C2", modelName = "Arlo Premium", colour = rgb(16, 34, 78),
	  attrs = { WindscreenZ = -3.0, EngineType = "Smooth", Power = 120000, MaxSpeed = 148, DriveWheels = "All" } },
	{ id = "NimbusFastback", src = cc("NimbusFastback"), generic = true, length = 17.5, licenceClass = "C2", modelName = "Nimbus Fastback",
	  attrs = { EngineType = "Smooth", Power = 125000, MaxSpeed = 150 } },
	{ id = "NimbusTourer", src = cc("NimbusTourer"), generic = true, length = 17.5, licenceClass = "C2", modelName = "Nimbus Tourer",
	  attrs = { EngineType = "Diesel", Power = 115000, MaxSpeed = 140, Torque = 6000 } },
	{ id = "Okami", src = cc("Okami"), generic = true, after = function(car, RB) RB.sillCovers(car, { y = -0.12, h = 0.85, x0 = 2.5, x1 = 2.95, z0 = -3.6, z1 = 3.6 }); RB.sillCovers(car, { y = -0.54, h = 0.1, x0 = 1.6, x1 = 2.5, z0 = -3.6, z1 = 3.6 }) end, length = 16.5, licenceClass = "C2", modelName = "Okami Crossover",
	  attrs = { EngineType = "Smooth", Power = 120000, MaxSpeed = 145, DriveWheels = "All" } },
	{ id = "RapidSport", src = cc("RapidSport"), generic = true, length = 17.5, licenceClass = "C2", modelName = "Rapid Sport",
	  attrs = { EngineType = "Smooth", Power = 130000, MaxSpeed = 152, DriveWheels = "All" } },
	{ id = "Vantor", src = cc("Vantor"), generic = true, length = 17.5, licenceClass = "C3", modelName = "Vantor GT",
	  attrs = { EngineType = "Sports", Power = 170000, MaxSpeed = 175, Torque = 6200, DriveWheels = "Rear", Redline = 7800, SeatMinY = -0.6 } },
	{ id = "NimbusExecutive", src = cc("NimbusExecutive"), generic = true, length = 18, licenceClass = "C3", modelName = "Nimbus Executive",
	  attrs = { EngineType = "Smooth", Power = 150000, MaxSpeed = 165, DriveWheels = "Rear" } },
	{ id = "Highland", src = cc("Highland"), generic = true, length = 19, licenceClass = "C4", modelName = "Highland Tourer",
	  attrs = { EngineType = "V8", Power = 160000, MaxSpeed = 150, Torque = 7500, DriveWheels = "All", SpringStiffness = 30000 } },
	-- round 16: free Creator Store cars, renamed (no real brands); logos, plates and text dropped by RB.prepare
	{ id = "Solace", src = cc("Solace"), generic = true, lamps = { tail = { 5153951777 } }, noWiper = true, length = 17.8, licenceClass = "C2", modelName = "Solace Coupe",
	  attrs = { EngineType = "Smooth", Power = 130000, MaxSpeed = 155 } },
	{ id = "PaceHatch", src = cc("PaceHatch"), generic = true, length = 15.6, licenceClass = "C1", modelName = "Pace Hatch",
	  attrs = { EngineType = "Small" } },
	{ id = "Harbor", src = cc("Harbor"), generic = true, lamps = { head = { 3173750708 }, tail = { 3170607285 } }, noWiper = true, length = 18, licenceClass = "C1", modelName = "Harbor Saloon", after = function(car) -- the maker's oval on the nose covered; rear door inner skins white (they showed through); old dashboard out
		local ch = car.Chassis
		local p = Instance.new("Part"); p.Name = "BadgeCover"; p.Size = Vector3.new(0.62, 0.26, 0.1); p.CFrame = ch.CFrame * CFrame.new(0, 1.42, -8.5)
		p.Color = Color3.fromRGB(248, 248, 248); p.Material = Enum.Material.SmoothPlastic; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true
		p.Parent = car.Body; local w = Instance.new("WeldConstraint"); w.Part0 = ch; w.Part1 = p; w.Parent = p
		for _, d in car.Body:GetDescendants() do
			if d:IsA("MeshPart") then
				if d.MeshId:match("3173502794$") or d.MeshId:match("3173560023$") then d.Color = Color3.fromRGB(248, 248, 248) end
				for _, id in { "3170600531", "3173858708", "3173474658" } do if d.MeshId:match(id .. "$") then d:Destroy() end end
			end
		end
	end,
	  attrs = { EngineType = "Small" } },
	{ id = "KazeS5", src = cc("KazeS5"), generic = true, length = 17, licenceClass = "C2", modelName = "Kaze S5",
	  attrs = { EngineType = "Sports", Power = 135000, MaxSpeed = 158, DriveWheels = "Rear" } },
	{ id = "Sora", src = cc("Sora"), generic = true, lamps = { head = { 1832707831 }, tail = { 1832610546 } }, noWiper = true, length = 17.2, licenceClass = "C3", modelName = "Sora Sport",
	  attrs = { EngineType = "Sports", Power = 165000, MaxSpeed = 172, DriveWheels = "Rear", Redline = 7200, SeatMinY = -0.6 } },
	{ id = "Stallion", src = cc("Stallion"), generic = true, noWiper = true, length = 18.6, licenceClass = "C3", modelName = "Stallion GT", after = function(car) -- sponsor-decal panels out; dark-red panels in the body's red; a dark plate over the horse moulded into the grille
		local ch = car.Chassis
		local cov = Instance.new("Part"); cov.Name = "BadgeCover"; cov.Size = Vector3.new(1.25, 0.5, 0.05); cov.CFrame = ch.CFrame * CFrame.new(0.02, 0.8, -8.56)
		cov.Color = Color3.fromRGB(20, 20, 22); cov.Material = Enum.Material.SmoothPlastic; cov.CanCollide = false; cov.CanQuery = false; cov.CanTouch = false; cov.Massless = true
		cov.Parent = car.Body; local w = Instance.new("WeldConstraint"); w.Part0 = ch; w.Part1 = cov; w.Parent = cov
		for _, d in car.Body:GetDescendants() do
			if d:IsA("MeshPart") then
				if d.TextureID:match("105979340782316$") then d:Destroy()

				else
					for _, id in { "111528841170620", "114797466165644", "101853787769421", "98803217257293", "111244194537088" } do
						if d.MeshId:match(id .. "$") then d.Color = Color3.fromRGB(150, 18, 24) end
					end
				end
			end
		end
	end,
	  attrs = { EngineType = "V8", Power = 175000, MaxSpeed = 175, Torque = 7000, DriveWheels = "Rear", Redline = 6800 } },
	{ id = "Volta", src = cc("Volta"), generic = true, lamps = { head = { 6088927004 }, tail = { 6088927155 } }, noWiper = true, length = 17.6, licenceClass = "C3", modelName = "Volta Hybrid", after = function(car) -- its creator painted the body with the Glass material: that silver is the paint, the dark lower body is trim
		for _, p in car.Body:GetDescendants() do
			if p:IsA("MeshPart") then
				if p.Name == "BodyTrim" and p.Material == Enum.Material.Glass then p.Name = "BodyPaint"; p.Material = Enum.Material.SmoothPlastic
				elseif p.Name == "BodyPaint" then p.Name = "BodyTrim" end
			end
		end
	end,
	  attrs = { EngineType = "Smooth", Power = 160000, MaxSpeed = 170, DriveWheels = "All", SeatMinY = -0.7 } },
	{ id = "AtlasHD", src = cc("AtlasHD"), generic = true, lamps = { head = { 5703086470, 5703086678 }, tail = { 5703234394, 5703234854 }, rev = { 2.85, 1.35 }, indR = { 2.85, 1.95 } }, noWiper = true, length = 21.5, licenceClass = "C3", modelName = "Atlas HD Pickup", after = function(car, RB) RB.clearBox(car, Vector3.new(-2.65, 0.3, -4.3), Vector3.new(2.65, 4.6, 2.4)); for _, p in car.Body:GetDescendants() do if p:IsA("MeshPart") and p.MeshId:match("5703280187$") then p:Destroy() end; for _, id in { "5703159037", "5703176744", "5703180802" } do if p:IsA("MeshPart") and p.MeshId:match(id .. "$") then p:Destroy() end end end
		-- the bumper's light-coloured layer flickered through the black bumper; the name moulded into the bonnet front covered
		local ch = car.Chassis
		local bonnet
		for _, p in car.Body:GetDescendants() do
			if p:IsA("MeshPart") and p.MeshId:match("5703100164$") then p.Color = Color3.fromRGB(20, 20, 22); p.Material = Enum.Material.SmoothPlastic end
			if p:IsA("MeshPart") and p.MeshId:match("5774937784$") then bonnet = p end
		end
		if bonnet then
			local cf = ch.CFrame * CFrame.new(0.1997, 2.6550, -10.0002, 0.9998, 0.0143, 0.0102, 0.0000, 0.5798, -0.8147, -0.0176, 0.8146, 0.5798)
			local p = Instance.new("Part"); p.Name = "BadgeCover"; p.Size = Vector3.new(3.5, 0.42, 0.04); p.CFrame = cf
			p.Color = bonnet.Color; p.Material = bonnet.Material; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true
			p.Parent = car.Body; local w = Instance.new("WeldConstraint"); w.Part0 = ch; w.Part1 = p; w.Parent = p
		end
		-- rear-left wheels came out in the wrong place: rebuilt as a mirror of the rear-right pair
		local ch2 = car.Chassis
		local wl, wr = car:FindFirstChild("Wheel_RearLeft"), car:FindFirstChild("Wheel_RearRight")
		if wl and wr then
			for _, p in car:GetChildren() do
				if (p.Name == "WheelRim" or p.Name == "WheelTyre") and p:IsA("BasePart") then
					local w = p:FindFirstChildWhichIsA("WeldConstraint")
					if w and (w.Part0 == wl or w.Part1 == wl) then
						if p:IsA("MeshPart") and p.MeshId:match("5774969993$") then
							-- (the left rear wing was taken for a tyre) back onto the body
							w:Destroy(); p.Name = "BodyPaint"; p.Parent = car.Body
							local bw = Instance.new("WeldConstraint"); bw.Part0 = ch2; bw.Part1 = p; bw.Parent = p
						else p:Destroy() end
					end
				end
			end
			for _, p in car:GetChildren() do
				if (p.Name == "WheelRim" or p.Name == "WheelTyre") and p:IsA("BasePart") then
					local w = p:FindFirstChildWhichIsA("WeldConstraint")
					if w and (w.Part0 == wr or w.Part1 == wr) then
						local rel = ch2.CFrame:ToObjectSpace(p.CFrame)
						local q = p:Clone()
						for _, x in q:GetChildren() do if x:IsA("WeldConstraint") then x:Destroy() end end
						q.CFrame = ch2.CFrame * CFrame.new(-rel.X, rel.Y, rel.Z) * CFrame.Angles(0, math.pi, 0) * rel.Rotation
						q.Parent = car
						local nw = Instance.new("WeldConstraint"); nw.Part0 = wl; nw.Part1 = q; nw.Parent = q
					end
				end
			end
		end
		-- the chrome tailgate panel with the maker's lettering: plain black, with a plate over the lower lettering
		for _, p in car.Body:GetDescendants() do
			if p:IsA("MeshPart") and (p.MeshId:match("5703225732$") or p.MeshId:match("5703314912$")) then p.Material = Enum.Material.SmoothPlastic; p.Color = Color3.fromRGB(20, 20, 22) end
		end
		local plate = Instance.new("Part"); plate.Name = "BadgeCover"; plate.Size = Vector3.new(4.9, 0.55, 0.04)
		plate.CFrame = ch2.CFrame * CFrame.new(0.17, 1.28, 10.48); plate.Color = Color3.fromRGB(20, 20, 22); plate.Material = Enum.Material.SmoothPlastic
		plate.CanCollide = false; plate.CanQuery = false; plate.CanTouch = false; plate.Massless = true
		plate.Parent = car.Body; local pw = Instance.new("WeldConstraint"); pw.Part0 = ch2; pw.Part1 = plate; pw.Parent = plate
		local plate2 = Instance.new("Part"); plate2.Name = "BadgeCover"; plate2.Size = Vector3.new(4.9, 0.62, 0.04)
		plate2.CFrame = ch2.CFrame * CFrame.new(0.17, 1.82, 10.55); plate2.Color = Color3.fromRGB(20, 20, 22); plate2.Material = Enum.Material.SmoothPlastic
		plate2.CanCollide = false; plate2.CanQuery = false; plate2.CanTouch = false; plate2.Massless = true
		plate2.Parent = car.Body; local pw2 = Instance.new("WeldConstraint"); pw2.Part0 = ch2; pw2.Part1 = plate2; pw2.Parent = plate2
	end, -- AtlasHD cabin clear + grille badge + bonnet lettering + rear wheels + tailgate
	  attrs = { SeatZ = -2.6, EngineType = "Diesel", Power = 170000, MaxSpeed = 148, Torque = 8200, DriveWheels = "All", Redline = 5800, SpringStiffness = 32000, MaxSteerAngle = 45 } },
	{ id = "TaurexGale", src = cc("TaurexGale"), generic = true, covers = { { Vector3.new(0, 1.6, 7.95), Vector3.new(0, 0, 1), 1.6, 0.3, "paint" } }, lamps = { head = { 749945606, 749946121 }, tail = { 695451012 } }, noWiper = true, length = 17.6, licenceClass = "C4", modelName = "Taurex Gale", after = function(car) -- the nose piece's picture carried the maker's badge: plain body colour instead
		for _, d in car.Body:GetDescendants() do
			if d:IsA("MeshPart") and d.MeshId:match("701536986$") then d.TextureID = ""; d.Color = Color3.fromRGB(245, 205, 48) end
		end
	end,
	  attrs = { EngineType = "Sports", Power = 205000, MaxSpeed = 192, Torque = 6800, DriveWheels = "All", Redline = 8500, DragCoef = 0.018, Gears = "3.1,2.1,1.6,1.25,1.0", SeatMinY = -0.8 } },
	{ id = "TaurexRoadster", src = cc("TaurexRoadster"), generic = true, covers = { { Vector3.new(0.01, 0.07, -9.2), Vector3.new(0.01, 0.83, -0.56), 0.55, 0.6, "paint" } }, plateAt = { 0.7, 8.46 }, noBrake3 = true, lamps = { head = { 1265825518, 1265824551 }, tailQuads = { { 2.25, 1.12, 1.3, 0.13 } } }, noWiper = true, length = 18.4, licenceClass = "C4", modelName = "Taurex Roadster", after = function(car) -- the original seat shells keep their shape but lose the maker's badge (plain dark)
		for _, d in car.Body:GetDescendants() do
			if d:IsA("MeshPart") then
				for _, id in { "1265606520", "1265638662", "1265643321", "1265645074", "1265646052", "1265609703" } do
					if d.MeshId:match(id .. "$") then d.TextureID = ""; d.Color = Color3.fromRGB(32, 32, 36) end
				end
			end
		end
		-- the maker's name written across the tail: a plain panel over it
		local ch = car.Chassis
		local p = Instance.new("Part"); p.Name = "BadgeCover"; p.Size = Vector3.new(0.95, 0.24, 0.04); p.CFrame = ch.CFrame * CFrame.new(0, 1.13, 8.66)
		p.Color = Color3.fromRGB(163, 162, 165); p.Material = Enum.Material.SmoothPlastic; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true
		p.Parent = car.Body; local w = Instance.new("WeldConstraint"); w.Part0 = ch; w.Part1 = p; w.Parent = p
	end,
	  attrs = { RoofY = 2.5, EngineType = "Sports", Power = 215000, MaxSpeed = 196, Torque = 7000, DriveWheels = "All", Redline = 8500, DragCoef = 0.018, Gears = "3.1,2.1,1.6,1.25,1.0", SeatMinY = -0.8 } },
	{ id = "TaurexSpectre", src = cc("TaurexSpectre"), generic = true, covers = { { Vector3.new(0.01, 0.08, -9.35), Vector3.new(0.04, 0.79, -0.61), 0.6, 0.6, "paint" } }, noBrake3 = true, lamps = { head = { 3461679900 }, tailQuads = { { 2.3, 1.25, 1.1, 0.14 } } }, noWiper = true, length = 18.8, licenceClass = "C4", modelName = "Taurex Spectre", after = function(car) -- the lower body's picture had the maker's badge and name on it: plain dark grey instead
		for _, d in car.Body:GetDescendants() do
			if d:IsA("MeshPart") and d.MeshId:match("450772374$") then d.TextureID = ""; d.Color = Color3.fromRGB(45, 45, 50) end
		end
	end,
	  attrs = { EngineType = "Sports", Power = 220000, MaxSpeed = 198, Torque = 7100, DriveWheels = "All", Redline = 8500, DragCoef = 0.018, Gears = "3.1,2.1,1.6,1.25,1.0", SeatMinY = -0.8 } },
	{ id = "Rosso", src = cc("Rosso"), generic = true, length = 18.2, licenceClass = "C4", modelName = "Rosso XR",
	  attrs = { EngineType = "Sports", Power = 215000, MaxSpeed = 196, Torque = 6900, DriveWheels = "Rear", Redline = 9000, DragCoef = 0.018, Gears = "3.1,2.1,1.6,1.25,1.0", SeatMinY = -0.8 } },
	{ id = "Mercury", src = cc("Mercury"), generic = true, length = 17.8, licenceClass = "C4", modelName = "Mercury S",
	  attrs = { EngineType = "Sports", Power = 215000, MaxSpeed = 196, Torque = 6800, DriveWheels = "Rear", Redline = 8500, DragCoef = 0.018, Gears = "3.1,2.1,1.6,1.25,1.0", SeatMinY = -0.8 } },
	{ id = "Jaeger", src = cc("Jaeger"), generic = true, lamps = { head = { 3639270915 }, tail = { 3639306276, 3639308062 } }, noWiper = true, length = 17.6, licenceClass = "C4", modelName = "Jaeger Hyper", after = function(car) -- the model name on the tail and pillars, and the maker's emblem in the engine bay, out of sight
		for _, d in car.Body:GetDescendants() do if d:IsA("MeshPart") and d.MeshId:match("3639257965$") then d:Destroy() end end
		local ch = car.Chassis
		for _, c in {
			{ CFrame.new(0.0402, 1.2786, 6.7442, -0.9998, 0.0217, 0.0044, 0, 0.1984, -0.9801, -0.0222, -0.9799, -0.1983), Vector3.new(0.6, 0.5, 0.04), Color3.fromRGB(25, 25, 28) },
			{ CFrame.new(2.2812, 2.0222, 2.0825, -0.2704, -0.6463, -0.7136, 0, 0.7412, -0.6713, 0.9627, -0.1815, -0.2004), Vector3.new(0.7, 0.3, 0.04), Color3.fromRGB(239, 184, 56) },
			{ CFrame.new(-2.2897, 2.0251, 2.0868, -0.2743, 0.6318, 0.725, 0, 0.7539, -0.657, -0.9616, -0.1802, -0.2068), Vector3.new(0.7, 0.3, 0.04), Color3.fromRGB(239, 184, 56) },
		} do
			local p = Instance.new("Part"); p.Name = "BadgeCover"; p.CFrame = ch.CFrame * c[1]; p.Size = c[2]; p.Color = c[3]; p.Material = Enum.Material.SmoothPlastic
			p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true
			p.Parent = car.Body; local w = Instance.new("WeldConstraint"); w.Part0 = ch; w.Part1 = p; w.Parent = p
		end
	end,
	  attrs = { EngineType = "Sports", Power = 230000, MaxSpeed = 200, Torque = 7400, DriveWheels = "Rear", Redline = 8500, DragCoef = 0.017, Gears = "3.1,2.1,1.6,1.25,1.0", SeatMinY = -0.8 } },
	{ id = "Vireo", src = cc("Vireo"), generic = true, lamps = { tailQuads = { { 1.6, 0.68, 2.4, 0.1 } }, indF = { 2.9, 1.3 } }, noBrake3 = true, noWiper = true, length = 18.4, licenceClass = "C4", modelName = "Vireo Vision GT", after = function(car) -- the maker's letters on the tail and wing ends, a roof post and yellow bits out
		for _, d in car.Body:GetDescendants() do
			if d:IsA("MeshPart") and (d.MeshId:match("722066680$") or d.MeshId:match("722029899$") or d.MeshId:match("722018854$")) then d:Destroy() end
		end
		local ch, wing = car.Chassis, nil
		for _, d in car.Body:GetDescendants() do if d:IsA("MeshPart") and d.MeshId:match("722001674$") then wing = d end end
		for _, cf in { CFrame.new(4.1154, 1.64, 7.18, -0.0005, 0.0019, -1, 0, 1, 0.0019, 1, 0, -0.0005), CFrame.new(-4.0992, 1.64, 7.18, 0.0002, 0.0001, 1, 0, 1, -0.0001, -1, 0, 0.0002) } do
			local p = Instance.new("Part"); p.Name = "BadgeCover"; p.Size = Vector3.new(0.75, 0.75, 0.04); p.CFrame = ch.CFrame * cf
			p.Color = wing and wing.Color or Color3.fromRGB(17, 17, 17); p.Material = wing and wing.Material or Enum.Material.SmoothPlastic
			p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Massless = true
			p.Parent = car.Body; local w = Instance.new("WeldConstraint"); w.Part0 = ch; w.Part1 = p; w.Parent = p
		end
	end,
	  attrs = { EngineType = "Sports", Power = 230000, MaxSpeed = 200, Torque = 7500, DriveWheels = "All", Redline = 8000, DragCoef = 0.017, Gears = "3.1,2.1,1.6,1.25,1.0", SeatMinY = -0.8 } },
	{ id = "Dune", src = cc("Dune"), generic = true, plateAt = { -0.4, 7.63 }, lamps = { head = { 1898453835 }, tail = { 1898469719 } }, noWiper = true, length = 18.6, licenceClass = "C4", modelName = "Dune Hyper",
	  attrs = { SeatZ = -3.0, RoofY = 2.8, EngineType = "Sports", Power = 230000, MaxSpeed = 200, Torque = 7600, DriveWheels = "All", Redline = 8000, DragCoef = 0.017, Gears = "3.1,2.1,1.6,1.25,1.0", SeatMinY = -0.8 } },
	{ id = "Aurora", src = cc("Aurora"), generic = true, length = 18.2, licenceClass = "C4", modelName = "Aurora Concept",
	  attrs = { EngineType = "Smooth", Power = 210000, MaxSpeed = 195, Torque = 7000, DriveWheels = "All", DragCoef = 0.017, SeatMinY = -0.8 } },

}
-- (round 47) licence class and engine numbers come from ReplicatedStorage.CarSystem.CarTuning, so a rebuild keeps them
do
	local T = require(game:GetService("ReplicatedStorage").CarSystem.CarTuning)
	for _, spec in SPECS do
		local t = T[spec.id]
		if t then
			spec.licenceClass = t.cls
			spec.attrs = spec.attrs or {}
			spec.attrs.Power, spec.attrs.Torque, spec.attrs.DragCoef, spec.attrs.MaxSpeed = t.P, t.T, t.D, t.V
			spec.attrs.Horsepower, spec.attrs.ZeroTo100, spec.attrs.LicenceClass = t.hp, t.acc, t.cls
			local after = spec.after
			spec.after = function(car, RB)
				if after then after(car, RB) end
				pcall(function() require(SS.DevTools.CabinEra).forCar(car) end)
				pcall(function() require(SS.DevTools.ExistingCarFixes).apply(car, require(SS.DevTools.NewCarsR47)) end)
			end
		end
	end
end

return SPECS
