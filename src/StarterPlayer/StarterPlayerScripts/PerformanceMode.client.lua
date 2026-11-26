-- PerformanceMode (2026-11-19, plan: claude/performance-mode-plan.md). Smoother play on weak phones, THIS screen only.
-- Decides the LocalPlayer attribute "PerfActive" (ViewDistance and DrivingSounds read it) and, while it's on:
--   * no shadows (Lighting.GlobalShadows, set on this screen only)
--   * particles / smoke / fire / sparkles off
--   * building insides, small decorations and parked cars hide closer (ViewDistance, PerfOnly / PerfView tags)
--   * the first time Auto switches it on, AI traffic goes to Low (the player can change it back)
-- Setting (saved, PlayerDataServer): PerfMode = Auto / On / Off, PerfAutoOn = Auto found this device slow before.
--   Auto: phones and tablets only. After ~8 s settling, average FPS over 20 s; below 30 = on (and remembered).
-- Switch: a button on the big map, next to Report a bug (taps cycle Auto -> On -> Off).
-- Global off switch: workspace attribute PerfModeDisabled = true turns the whole thing off for everyone.
-- Studio testing only: workspace attribute PerfFakeFPS = number pretends the FPS is that.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local TOUCH = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true
local setEv = ReplicatedStorage:WaitForChild("SetPerfMode", 20)

local SLOW_FPS = 30
local GOLD = Color3.fromRGB(255, 205, 60)
local DARK = Color3.fromRGB(22, 24, 30)

-- wait for the save to load (PerfMode comes from it)
do
	local t0 = os.clock()
	while player:GetAttribute("DataStatus") == nil and os.clock() - t0 < 15 do task.wait(0.5) end
end

local function mode() return player:GetAttribute("PerfMode") or "Auto" end
local function disabled() return workspace:GetAttribute("PerfModeDisabled") == true end

---------------------------------------------------------------- effects while on
local shadowsWere
local offFx = {} -- [emitter] = true (only what this script switched off)
local fxConn
local FX = { ParticleEmitter = true, Smoke = true, Fire = true, Sparkles = true, Trail = false }

local function fxOff(d)
	if FX[d.ClassName] and d.Enabled then
		-- never touch the player's own character / car effects
		local char = player.Character
		if char and d:IsDescendantOf(char) then return end
		d.Enabled = false
		offFx[d] = true
	end
end

local applied = false
local function apply(on)
	if on == applied then return end
	applied = on
	if on then
		shadowsWere = Lighting.GlobalShadows
		Lighting.GlobalShadows = false
		for _, d in workspace:GetDescendants() do fxOff(d) end
		fxConn = workspace.DescendantAdded:Connect(fxOff)
	else
		if shadowsWere ~= nil then Lighting.GlobalShadows = shadowsWere end
		if fxConn then fxConn:Disconnect(); fxConn = nil end
		for d in offFx do if d.Parent then d.Enabled = true end end
		table.clear(offFx)
	end
	player:SetAttribute("PerfActive", on)
end

---------------------------------------------------------------- short message
local gui = Instance.new("ScreenGui")
gui.Name = "PerformanceMode"
gui.ResetOnSpawn = false
gui.DisplayOrder = 8
gui.Parent = player:WaitForChild("PlayerGui")
local toast = Instance.new("TextLabel")
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, TOUCH and 60 or 80)
toast.Size = UDim2.fromOffset(TOUCH and 300 or 380, TOUCH and 46 or 50)
toast.BackgroundColor3 = DARK
toast.BackgroundTransparency = 0.15
toast.TextColor3 = Color3.new(1, 1, 1)
toast.Font = Enum.Font.GothamBold
toast.TextScaled = true
toast.TextWrapped = true
toast.Visible = false
toast.Parent = gui
do
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = toast
	local p = Instance.new("UIPadding"); p.PaddingLeft = UDim.new(0, 10); p.PaddingRight = UDim.new(0, 10); p.PaddingTop = UDim.new(0, 4); p.PaddingBottom = UDim.new(0, 4); p.Parent = toast
end
local toastN = 0
local function say(text, secs)
	toastN += 1
	local my = toastN
	toast.Text = text
	toast.Visible = true
	task.delay(secs or 5, function() if toastN == my then toast.Visible = false end end)
end

---------------------------------------------------------------- deciding
local autoResult = player:GetAttribute("PerfAutoOn") == true
local function wantOn()
	if disabled() then return false end
	local m = mode()
	if m == "On" then return true end
	if m == "Off" then return false end
	return TOUCH and autoResult
end
local function refresh() apply(wantOn()) end

local function measure()
	-- let the world load first, then count frames
	task.wait(8)
	local frames, t0 = 0, os.clock()
	local conn = RunService.RenderStepped:Connect(function() frames += 1 end)
	task.wait(20)
	conn:Disconnect()
	local fps = frames / (os.clock() - t0)
	if RunService:IsStudio() and type(workspace:GetAttribute("PerfFakeFPS")) == "number" then fps = workspace:GetAttribute("PerfFakeFPS") end
	player:SetAttribute("PerfMeasuredFPS", math.floor(fps))
	return fps
end

local mapBtn -- set below
local function label()
	if not mapBtn then return end
	local m = mode()
	mapBtn.Text = "⚡ Performance: " .. (m == "Auto" and (applied and "Auto (on)" or "Auto") or m)
	mapBtn.BackgroundColor3 = applied and Color3.fromRGB(40, 140, 80) or Color3.fromRGB(70, 74, 88)
end
player:GetAttributeChangedSignal("PerfActive"):Connect(label)

task.spawn(function()
	refresh()
	if TOUCH and mode() == "Auto" and not autoResult and not disabled() then
		local fps = measure()
		if fps < SLOW_FPS and mode() == "Auto" and not disabled() then
			autoResult = true
			if setEv then setEv:FireServer(nil, true) end
			refresh()
			-- lighter traffic too (once; the player can change it back)
			local tf = ReplicatedStorage:FindFirstChild("Traffic")
			local prefEv = tf and tf:FindFirstChild("SetTrafficPref")
			local cur = player:GetAttribute("TrafficPref") or "Medium"
			if prefEv and (cur == "Medium" or cur == "High") then prefEv:FireServer("Low") end
			say("⚡ Performance mode on for smoother play. Change it on the map (M).", 6)
		end
	end
end)

player:GetAttributeChangedSignal("PerfMode"):Connect(function() refresh(); label() end)
workspace:GetAttributeChangedSignal("PerfModeDisabled"):Connect(refresh)

---------------------------------------------------------------- the switch (on the big map, next to Report a bug)
task.spawn(function()
	local pg = player:WaitForChild("PlayerGui")
	local mapGui = pg:WaitForChild("BigMap", 30)
	local mapFrame = mapGui and mapGui:WaitForChild("Map", 10)
	if not mapFrame then return end
	local b = Instance.new("TextButton")
	b.Name = "PerfButton"
	b.AnchorPoint = Vector2.new(0, 1)
	-- right of the Report a bug button (130 / 150 wide at x 12)
	b.Position = UDim2.new(0, 12 + (TOUCH and 130 or 150) + 8, 1, TOUCH and -34 or -38)
	b.Size = UDim2.fromOffset(TOUCH and 170 or 200, TOUCH and 30 or 34)
	b.Font = Enum.Font.GothamBold
	b.TextSize = TOUCH and 13 or 15
	b.TextColor3 = Color3.new(1, 1, 1)
	b.AutoButtonColor = true
	b.ZIndex = 6
	b.Parent = mapFrame
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 8); c.Parent = b
	mapBtn = b
	label()
	b.Activated:Connect(function()
		local nxt = ({ Auto = "On", On = "Off", Off = "Auto" })[mode()] or "Auto"
		player:SetAttribute("PerfMode", nxt) -- show it straight away; the server saves it
		if setEv then setEv:FireServer(nxt) end
		if nxt == "On" then say("⚡ Performance mode on: smoother, simpler graphics.", 3)
		elseif nxt == "Off" then say("Performance mode off: full graphics.", 3)
		else say(TOUCH and "Performance mode: Auto (on if your phone is slow)." or "Performance mode: Auto (off on computers).", 3) end
	end)
end)
