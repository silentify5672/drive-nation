-- CoordsHud (round 34b, creator 06:04: "add a x,y,z coordinate thing on the top right, really small but just
-- readable, so when I send screenshots you can tell where I am, especially on mobile"). A small line under the
-- MAP button (top-right) with where you are, rounded to whole studs: "X 123  Y 45  Z -678".
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "CoordsHud"
gui.ResetOnSpawn = false
gui.DisplayOrder = 4
gui.Parent = pg

local label = Instance.new("TextLabel")
label.Name = "Coords"
label.AnchorPoint = Vector2.new(1, 0)
label.Position = UDim2.new(1, -12, 0, 162)
label.Size = UDim2.fromOffset(170, 13)
label.BackgroundTransparency = 1
label.Font = Enum.Font.GothamMedium
label.TextSize = 12
label.TextColor3 = Color3.fromRGB(235, 235, 235)
label.TextStrokeTransparency = 0.35
label.TextXAlignment = Enum.TextXAlignment.Right
label.Text = ""
label.Parent = gui

while true do
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		local p = root.Position
		label.Text = string.format("X %d   Y %d   Z %d", math.round(p.X), math.round(p.Y), math.round(p.Z))
	end
	-- sit just under the MAP button (it moves with the minimap)
	local mg = pg:FindFirstChild("BigMapButton")
	local b = mg and mg:FindFirstChildWhichIsA("GuiButton", true)
	if b and b.Visible and b.AbsoluteSize.Y > 0 then
		local inset = gui.AbsolutePosition.Y
		local rightGap = gui.AbsoluteSize.X - (b.AbsolutePosition.X + b.AbsoluteSize.X - gui.AbsolutePosition.X)
		label.Position = UDim2.new(1, -math.max(12, math.floor(rightGap + 0.5)), 0, b.AbsolutePosition.Y + b.AbsoluteSize.Y + 4 - inset)
	end
	task.wait(0.2)
end
