-- LoadingScreen (20 Nov 2026, first minute plan): a short Drive Nation loading screen that stays up until the
-- area around you has loaded, so a new player's first sight is the spawn plaza and dealership, not blurry
-- stand-ins on empty grass. It never waits more than 10 seconds after the game itself has loaded.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "LoadingScreen"
gui.IgnoreGuiInset = true
gui.DisplayOrder = 100
gui.ResetOnSpawn = false

local bg = Instance.new("Frame")
bg.Size = UDim2.fromScale(1, 1)
bg.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
bg.Parent = gui
local grad = Instance.new("UIGradient")
grad.Rotation = 90
grad.Color = ColorSequence.new(Color3.fromRGB(30, 34, 46), Color3.fromRGB(12, 13, 18))
grad.Parent = bg

local function label(text, size, y, colour, font)
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.new(0.5, 0, 0.5, y)
	t.Size = UDim2.new(1, -40, 0, size + 10)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextSize = size
	t.Font = font or Enum.Font.GothamBlack
	t.TextColor3 = colour
	t.Parent = bg
	return t
end
label("DRIVE", 54, -58, Color3.new(1, 1, 1))
label("NATION", 54, -6, Color3.fromRGB(255, 205, 40))
local status = label("Loading the town", 18, 54, Color3.fromRGB(190, 196, 210), Enum.Font.GothamMedium)

gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local done = false
task.spawn(function()
	local n = 0
	while not done do
		n = (n % 3) + 1
		status.Text = "Loading the town" .. string.rep(".", n)
		task.wait(0.4)
	end
end)

if not game:IsLoaded() then game.Loaded:Wait() end
local t0 = os.clock()
local char = player.Character or player.CharacterAdded:Wait()
local root = char:WaitForChild("HumanoidRootPart", 10)
if root then pcall(function() player:RequestStreamAroundAsync(root.Position, 8) end) end
-- wait until the buildings round the spawn are really here (or give up after 10 s)
while os.clock() - t0 < 10 do
	local town = workspace:FindFirstChild("Town")
	local d = town and town:FindFirstChild("Dealership")
	local parts = 0
	if d then
		for _, x in d:GetDescendants() do
			if x:IsA("BasePart") then parts += 1; if parts >= 400 then break end end
		end
	end
	local far = root and (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(733, 0, -1268)).Magnitude > 300
	if parts >= 400 or far then break end
	task.wait(0.3)
end
task.wait(0.3)
done = true
local ti = TweenInfo.new(0.5)
TweenService:Create(bg, ti, { BackgroundTransparency = 1 }):Play()
for _, d in bg:GetDescendants() do
	if d:IsA("TextLabel") then TweenService:Create(d, ti, { TextTransparency = 1 }):Play() end
end
task.wait(0.6)
gui:Destroy()
