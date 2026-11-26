-- TrafficSignals: runs every set of traffic lights (models tagged "TrafficSignal")
-- and flashes the orange beacons at zebra crossings.
-- UK-style sequence: Red -> Red+Amber -> Green -> Amber -> Red.
-- Each signal has a "Group" attribute ("NS" or "EW"); signals in the same model are one junction.
-- Each signal's current state is stored in its "State" attribute (handy for the driving test later).

local CollectionService = game:GetService("CollectionService")

local ON = { Red = Color3.fromRGB(255, 40, 40), Amber = Color3.fromRGB(255, 170, 0), Green = Color3.fromRGB(40, 230, 80) }
local OFF = { Red = Color3.fromRGB(70, 10, 10), Amber = Color3.fromRGB(70, 45, 5), Green = Color3.fromRGB(10, 60, 20) }

-- { NS state, EW state, seconds }
local PHASES = {
	{ "Green", "Red", 12 },
	{ "Amber", "Red", 3 },
	{ "Red", "Red", 1.5 },
	{ "Red", "RedAmber", 1.5 },
	{ "Red", "Green", 12 },
	{ "Red", "Amber", 3 },
	{ "Red", "Red", 1.5 },
	{ "RedAmber", "Red", 1.5 },
}

local function setSignal(signal, state)
	for _, name in { "Red", "Amber", "Green" } do
		local lamp = signal:FindFirstChild(name)
		if lamp then
			local on = state == name or (state == "RedAmber" and (name == "Red" or name == "Amber"))
			lamp.Color = on and ON[name] or OFF[name]
			lamp.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
		end
	end
	signal:SetAttribute("State", state)
end

local running = {}
local function runJunction(junction)
	if running[junction] then return end
	running[junction] = true
	task.spawn(function()
		while junction.Parent do
			for _, phase in PHASES do
				for _, signal in junction:GetChildren() do
					if CollectionService:HasTag(signal, "TrafficSignal") then
						setSignal(signal, signal:GetAttribute("Group") == "NS" and phase[1] or phase[2])
					end
				end
				task.wait(phase[3])
			end
		end
		running[junction] = nil
	end)
end

for _, signal in CollectionService:GetTagged("TrafficSignal") do
	if signal.Parent then runJunction(signal.Parent) end
end
CollectionService:GetInstanceAddedSignal("TrafficSignal"):Connect(function(signal)
	if signal.Parent then runJunction(signal.Parent) end
end)

-- Zebra crossing beacons (flash about once a second)
task.spawn(function()
	local on = true
	while true do
		for _, globe in CollectionService:GetTagged("BeaconGlobe") do
			globe.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
			globe.Color = on and Color3.fromRGB(255, 170, 30) or Color3.fromRGB(150, 90, 20)
		end
		on = not on
		task.wait(0.6)
	end
end)
