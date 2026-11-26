-- (25 Nov) underglow effects from the garage. The server builds each car's glow (ServerStorage.CarShape) and tags it
-- "Underglow" with attributes Mode (Steady / Pulse / Cycle) and Colour. This only animates glows near you, on your
-- screen only, so it costs the server nothing.
local CS = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local RANGE = 260
local glows = {} -- model -> { parts = {}, lights = {} , base = {} }

local function track(m)
	if not m:IsA("Model") then return end
	local g = { parts = {}, lights = {} }
	local function add(d)
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon then
			table.insert(g.parts, d)
		elseif d:IsA("Light") then
			table.insert(g.lights, { l = d, b = d.Brightness })
		end
	end
	for _, d in m:GetDescendants() do add(d) end
	g.conn = m.DescendantAdded:Connect(add)
	glows[m] = g
end
local function untrack(m)
	local g = glows[m]
	if g and g.conn then g.conn:Disconnect() end
	glows[m] = nil
end
for _, m in CS:GetTagged("Underglow") do track(m) end
CS:GetInstanceAddedSignal("Underglow"):Connect(track)
CS:GetInstanceRemovedSignal("Underglow"):Connect(untrack)

local acc = 0
RunService.RenderStepped:Connect(function(dt)
	acc += dt
	if acc < 1 / 30 then return end
	acc = 0
	local cam = workspace.CurrentCamera
	if not cam then return end
	local camPos = cam.CFrame.Position
	local t = os.clock()
	for m, g in glows do
		if not m.Parent then
			untrack(m)
		else
			local mode = m:GetAttribute("Mode")
			if mode == "Pulse" or mode == "Cycle" then
				local first = g.parts[1]
				if first and (first.Position - camPos).Magnitude < RANGE then
					local colour, k = m:GetAttribute("Colour") or Color3.new(1, 1, 1), 1
					if mode == "Pulse" then
						k = 0.25 + 0.75 * (0.5 + 0.5 * math.sin(t * 4))
					else
						colour = Color3.fromHSV((t * 0.18) % 1, 0.85, 1)
					end
					for _, p in g.parts do
						p.Color = colour
						p.Transparency = 1 - (0.35 + 0.65 * k)
					end
					for _, l in g.lights do
						l.l.Color = colour
						l.l.Brightness = l.b * k
					end
				end
			end
		end
	end
end)
