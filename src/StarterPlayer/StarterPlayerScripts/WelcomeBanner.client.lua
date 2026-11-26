-- Services
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

-- Get the local player and their PlayerGui folder
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- (25 Nov 2026, calm start) it used to play straight away, under the loading screen and on top of the free car
-- picker. Now it waits for the loading screen to go, and brand-new players skip it (the tutorial card already
-- says "Welcome to Drive Nation!").
do
	local t0 = os.clock()
	while playerGui:FindFirstChild("LoadingScreen") and os.clock() - t0 < 30 do task.wait(0.25) end
	while player:GetAttribute("DataStatus") == nil and os.clock() - t0 < 30 do task.wait(0.25) end
	task.wait(1)
	if player:GetAttribute("TutorialDone") ~= true or player:GetAttribute("NewPlayer") == true then return end
end

-- 1. Create the ScreenGui container
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "DriveNationBanner"
screenGui.ResetOnSpawn = false -- Keeps banner from reappearing every time the player dies
screenGui.DisplayOrder = 20    -- Ensures it renders above default HUD elements
screenGui.Parent = playerGui

-- 2. Create the Background Frame
local bannerFrame = Instance.new("Frame")
bannerFrame.Name = "BannerFrame"
bannerFrame.AnchorPoint = Vector2.new(0.5, 0) -- Center top alignment
bannerFrame.Position = UDim2.new(0.5, 0, 0.05, 0) -- 5% down from top-center
bannerFrame.Size = UDim2.new(0.4, 0, 0.12, 0)     -- 40% screen width, 12% screen height
bannerFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
bannerFrame.BackgroundTransparency = 1 -- Start fully transparent for fade-in
bannerFrame.BorderSizePixel = 0
bannerFrame.Parent = screenGui

-- Size constraint to keep it readable on very large or small screens
local uiAspectRatio = Instance.new("UIAspectRatioConstraint")
uiAspectRatio.AspectRatio = 4.5
uiAspectRatio.Parent = bannerFrame

-- Add rounded corners
local uiCorner = Instance.new("UICorner")
uiCorner.CornerRadius = UDim.new(0.15, 0)
uiCorner.Parent = bannerFrame

-- 3. Create Title Text ("Welcome to Drive Nation!")
local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "TitleLabel"
titleLabel.Size = UDim2.new(1, -20, 0.5, 0)
titleLabel.Position = UDim2.new(0, 10, 0.1, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Drive Nation"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.TextTransparency = 1 -- Start fully transparent
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextScaled = true -- Automatically resizes text for PC and Mobile
titleLabel.Parent = bannerFrame

-- 4. Create Subtitle Text ("Pass your driving tests, then own the city.")
local subtitleLabel = Instance.new("TextLabel")
subtitleLabel.Name = "SubtitleLabel"
subtitleLabel.Size = UDim2.new(1, -20, 0.3, 0)
subtitleLabel.Position = UDim2.new(0, 10, 0.6, 0)
subtitleLabel.BackgroundTransparency = 1
subtitleLabel.Text = "Welcome back. Pass your tests, then own the city."
subtitleLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
subtitleLabel.TextTransparency = 1 -- Start fully transparent
subtitleLabel.Font = Enum.Font.Gotham
subtitleLabel.TextScaled = true
subtitleLabel.Parent = bannerFrame

-- 5. Define Animation Details
local fadeInInfo = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local fadeOutInfo = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

-- Target transparency values
local frameFadeIn = TweenService:Create(bannerFrame, fadeInInfo, {BackgroundTransparency = 0.25})
local titleFadeIn = TweenService:Create(titleLabel, fadeInInfo, {TextTransparency = 0})
local subtitleFadeIn = TweenService:Create(subtitleLabel, fadeInInfo, {TextTransparency = 0})

local frameFadeOut = TweenService:Create(bannerFrame, fadeOutInfo, {BackgroundTransparency = 1})
local titleFadeOut = TweenService:Create(titleLabel, fadeOutInfo, {TextTransparency = 1})
local subtitleFadeOut = TweenService:Create(subtitleLabel, fadeOutInfo, {TextTransparency = 1})

-- 6. Play the Animation Sequence
-- Fade In
frameFadeIn:Play()
titleFadeIn:Play()
subtitleFadeIn:Play()

-- Wait 4 seconds while visible
task.wait(4.6) -- 0.6s fade-in + 4s hold

-- Fade Out
frameFadeOut:Play()
titleFadeOut:Play()
subtitleFadeOut:Play()

-- Wait for fade-out to finish, then clean up
task.wait(0.8)
screenGui:Destroy()
