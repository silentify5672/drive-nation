-- Sprint (3 Dec, creator: "add sprinting to the game"). On foot only.
--   * Computer: hold Shift (shift lock is turned off in StarterPlayer so Shift is free)
--   * Phone: the small RUN button next to the jump button (tap to switch running on / off)
--   * Controller: click the left stick
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local WALK, RUN = 16, 26
local TOUCH = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

local held = false   -- Shift / stick held
local toggled = false -- phone button on

local function humanoid()
	local c = player.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end

local button
local function paint()
	if not button then return end
	button.BackgroundColor3 = toggled and Color3.fromRGB(70, 190, 110) or Color3.fromRGB(20, 24, 32)
end

ContextActionService:BindAction("Sprint", function(_, state)
	if state == Enum.UserInputState.Begin then
		held = true
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		held = false
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)

-- phone button (small, bottom right, just left of the jump button)
if TOUCH then
	local gui = Instance.new("ScreenGui")
	gui.Name = "SprintButton"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 3
	gui.Parent = player:WaitForChild("PlayerGui")
	button = Instance.new("TextButton")
	button.AnchorPoint = Vector2.new(1, 1)
	button.Size = UDim2.fromOffset(52, 52)
	button.Position = UDim2.new(1, -112, 1, -26)
	button.BackgroundTransparency = 0.25
	button.Text = "RUN"
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 13
	button.AutoButtonColor = false
	button.Parent = gui
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0.5, 0); c.Parent = button
	local s = Instance.new("UIStroke"); s.Color = Color3.new(1, 1, 1); s.Transparency = 0.6; s.Thickness = 1.5; s.Parent = button
	button.Activated:Connect(function()
		toggled = not toggled
		paint()
	end)
	paint()
end

RunService.Heartbeat:Connect(function()
	local hum = humanoid()
	if not hum then return end
	local onFoot = hum.SeatPart == nil and hum.Health > 0
	if button then button.Visible = onFoot end
	-- only take over the speed if nobody else changed it (a cutscene, a job, a test...)
	if hum.WalkSpeed ~= WALK and hum.WalkSpeed ~= RUN then return end
	local want = (onFoot and (held or toggled)) and RUN or WALK
	if hum.WalkSpeed ~= want then hum.WalkSpeed = want end
end)
