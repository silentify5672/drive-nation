-- CarController: runs on the player's own computer while they sit in a car's DriverSeat.
-- It reads the controls, runs the gearbox (automatic or manual), steers the wheels and shows the dashboard.
--
-- Controls:  Y      start / stop the engine (manual: only starts in N)
--            W / S  accelerate / brake (automatic: hold S when stopped to reverse)
--            A / D  steer
--            E / Q  gear up / down (manual cars only)
--            Left Shift  clutch (only in Hardcore clutch mode, unlocked after passing every car licence)
--            Z / C  left / right indicator    X  hazard lights    H  horn    F  handbrake
--            R      reset menu (stuck or flipped): 1 = back on the road, 2 = back to the car park
-- On phones and tablets these appear as on-screen buttons.
-- The dashboard also shows the speed limit of the road you are on (from SpeedLimits).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local carEvent = ReplicatedStorage:WaitForChild("CarSystem"):WaitForChild("CarEvent")
local SpeedLimits = require(ReplicatedStorage.CarSystem:WaitForChild("SpeedLimits"))
local player = Players.LocalPlayer

local session = nil -- information about the car we are driving right now

---------------------------------------------------------------- helpers
local function parseList(text)
	local t = {}
	for n in string.gmatch(text or "", "[^,]+") do
		table.insert(t, tonumber(n))
	end
	return t
end

local function moveToward(current, target, step)
	if current < target then
		return math.min(current + step, target)
	end
	return math.max(current - step, target)
end

-- How strong the engine is at a given rpm (0..1): weak when lugging, strongest in the mid range
local function torqueCurve(rpm, redline)
	local x = rpm / redline
	if x < 0.15 then return 0.35 end
	if x < 0.46 then return 0.35 + (x - 0.15) / 0.31 * 0.65 end
	if x < 0.85 then return 1 end
	return math.max(0.6, 1 - (x - 0.85) / 0.15 * 0.4)
end

local function attr(car, name, default)
	local v = car:GetAttribute(name)
	if v == nil then return default end
	return v
end

---------------------------------------------------------------- dashboard (HUD)
local function makeLabel(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	for k, v in props do l[k] = v end
	l.Parent = parent
	return l
end

-- phones / tablets: dashboard goes bottom-centre and the car buttons get their own neat grid
local UIS_ = game:GetService("UserInputService")
local TOUCH = (UIS_.TouchEnabled and not UIS_.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

local gearboxToggle -- set further down (needs startDriving): G / the Gears button switches manual gears on or off

local function buildHud(isManual)
	local gui = Instance.new("ScreenGui")
	gui.Name = "CarHUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	-- dashboard sits in the bottom-right corner so it doesn't cover the road or the car
	panel.AnchorPoint = Vector2.new(1, 1)
	panel.Position = UDim2.new(1, -16, 1, -16)
	panel.Size = UDim2.fromOffset(320, 140)
	local scale = Instance.new("UIScale"); scale.Scale = 0.85; scale.Parent = panel
	if TOUCH then
		panel.AnchorPoint = Vector2.new(0.5, 1)
		panel.Position = UDim2.new(0.5, 0, 1, -6)
		scale.Scale = 0.7
	end
	panel.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
	panel.BackgroundTransparency = 0.25
	panel.Parent = gui
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 14); c.Parent = panel

	local hud = { gui = gui }
	hud.speed = makeLabel(panel, { Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(120, 56), Text = "0", TextXAlignment = Enum.TextXAlignment.Left })
	makeLabel(panel, { Position = UDim2.fromOffset(16, 64), Size = UDim2.fromOffset(60, 16), Text = "km/h", TextColor3 = Color3.fromRGB(170, 170, 170), TextXAlignment = Enum.TextXAlignment.Left })
	hud.gear = makeLabel(panel, { Position = UDim2.fromOffset(200, 10), Size = UDim2.fromOffset(104, 56), Text = "D", TextXAlignment = Enum.TextXAlignment.Right })
	makeLabel(panel, { Position = UDim2.fromOffset(184, 64), Size = UDim2.fromOffset(120, 16), Text = isManual and "MANUAL" or "AUTOMATIC", TextColor3 = Color3.fromRGB(170, 170, 170), TextXAlignment = Enum.TextXAlignment.Right })
	hud.left = makeLabel(panel, { Position = UDim2.fromOffset(120, 18), Size = UDim2.fromOffset(36, 36), Text = "◀", TextColor3 = Color3.fromRGB(60, 60, 60) })
	hud.right = makeLabel(panel, { Position = UDim2.fromOffset(160, 18), Size = UDim2.fromOffset(36, 36), Text = "▶", TextColor3 = Color3.fromRGB(60, 60, 60) })

	hud.handbrake = makeLabel(panel, { Position = UDim2.fromOffset(92, 64), Size = UDim2.fromOffset(84, 16), Text = "(P) HANDBRAKE", TextColor3 = Color3.fromRGB(240, 60, 60) })
	-- warning lights along the bottom of the dashboard
	hud.belt = makeLabel(panel, { Position = UDim2.fromOffset(16, 118), Size = UDim2.fromOffset(110, 16), Text = "SEATBELT (G)", TextColor3 = Color3.fromRGB(240, 60, 60), TextXAlignment = Enum.TextXAlignment.Left })
	if TOUCH then hud.belt.Text = "SEATBELT" end
	hud.engineOff = makeLabel(panel, { Position = UDim2.fromOffset(134, 118), Size = UDim2.fromOffset(96, 16), Text = "ENGINE (Y)", TextColor3 = Color3.fromRGB(255, 170, 40), TextXAlignment = Enum.TextXAlignment.Left })
	if TOUCH then hud.engineOff.Text = "ENGINE OFF" end
	-- speed limit sign (left of the dashboard)
	local sign = Instance.new("Frame")
	sign.Name = "SpeedLimit"
	sign.AnchorPoint = Vector2.new(1, 0.5)
	sign.Position = UDim2.new(0, -12, 0.5, 0)
	sign.Size = UDim2.fromOffset(78, 78)
	sign.BackgroundColor3 = Color3.fromRGB(215, 30, 30)
	sign.Visible = false
	sign.Parent = panel
	local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(1, 0); sc.Parent = sign
	local inner = Instance.new("Frame")
	inner.AnchorPoint = Vector2.new(0.5, 0.5); inner.Position = UDim2.fromScale(0.5, 0.5); inner.Size = UDim2.fromScale(0.76, 0.76)
	inner.BackgroundColor3 = Color3.new(1, 1, 1)
	inner.Parent = sign
	local ic = Instance.new("UICorner"); ic.CornerRadius = UDim.new(1, 0); ic.Parent = inner
	hud.limitInner = inner
	hud.limitText = makeLabel(inner, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.6), Text = "", TextColor3 = Color3.new(0, 0, 0) })
	hud.limitSign = sign
	hud.roadName = makeLabel(sign, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(110, 14), Text = "", TextColor3 = Color3.fromRGB(230, 230, 230), TextStrokeTransparency = 0.4, Font = Enum.Font.Gotham })
	local bar = Instance.new("Frame")
	bar.Position = UDim2.fromOffset(16, 88)
	bar.Size = UDim2.new(1, -32, 0, 10)
	bar.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
	bar.BorderSizePixel = 0
	bar.Parent = panel
	local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(1, 0); bc.Parent = bar
	hud.rpm = Instance.new("Frame")
	hud.rpm.Size = UDim2.fromScale(0, 1)
	hud.rpm.BackgroundColor3 = Color3.fromRGB(80, 200, 120)
	hud.rpm.BorderSizePixel = 0
	hud.rpm.Parent = bar
	local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(1, 0); rc.Parent = hud.rpm
	makeLabel(panel, { Position = UDim2.fromOffset(16, 100), Size = UDim2.new(1, -32, 0, 14), Text = "RPM", TextColor3 = Color3.fromRGB(150, 150, 150), TextXAlignment = Enum.TextXAlignment.Left })

	hud.message = makeLabel(gui, {
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -178), Size = UDim2.fromOffset(460, 24), TextXAlignment = Enum.TextXAlignment.Right,
		Text = "", TextColor3 = Color3.fromRGB(255, 220, 90), TextStrokeTransparency = 0.4,
	})
	if TOUCH then
		-- above the dashboard, centred, smaller
		hud.message.AnchorPoint = Vector2.new(0.5, 1)
		hud.message.Position = UDim2.new(0.5, 0, 1, -112)
		hud.message.Size = UDim2.fromOffset(420, 20)
		hud.message.TextXAlignment = Enum.TextXAlignment.Center
	end
	-- reset menu (hidden until R or the Reset button is pressed)
	local menu = Instance.new("Frame")
	menu.Name = "ResetMenu"
	menu.AnchorPoint = Vector2.new(1, 1)
	menu.Position = UDim2.new(1, -16, 1, -210)
	menu.Size = UDim2.fromOffset(340, 170)
	menu.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
	menu.BackgroundTransparency = 0.15
	menu.Visible = false
	if TOUCH then
		menu.AnchorPoint = Vector2.new(0.5, 0.5)
		menu.Position = UDim2.fromScale(0.5, 0.45)
	end
	menu.Parent = gui
	local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0, 14); mc.Parent = menu
	makeLabel(menu, { Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 26), Text = "Car stuck? Reset it:" })
	local function menuButton(y, text, colour)
		local b = Instance.new("TextButton")
		b.Position = UDim2.fromOffset(16, y)
		b.Size = UDim2.new(1, -32, 0, 34)
		b.BackgroundColor3 = colour
		b.Font = Enum.Font.GothamBold
		b.TextScaled = true
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Text = text
		b.AutoButtonColor = true
		b.Parent = menu
		local bc2 = Instance.new("UICorner"); bc2.CornerRadius = UDim.new(0, 8); bc2.Parent = b
		local p = Instance.new("UIPadding"); p.PaddingTop = UDim.new(0, 6); p.PaddingBottom = UDim.new(0, 6); p.Parent = b
		return b
	end
	hud.resetMenu = menu
	hud.resetRoad = menuButton(42, "1   Put me back on the road", Color3.fromRGB(40, 120, 210))
	hud.resetHome = menuButton(82, "2   Take me to the car park", Color3.fromRGB(60, 150, 90))
	hud.resetCancel = menuButton(122, "R   Cancel", Color3.fromRGB(80, 80, 90))
	-- small Reset button above the dashboard (works with mouse and touch)
	local rb = Instance.new("TextButton")
	rb.AnchorPoint = Vector2.new(1, 1)
	rb.Position = UDim2.new(1, 0, 0, -6)
	rb.Size = UDim2.fromOffset(110, 26)
	rb.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
	rb.BackgroundTransparency = 0.25
	rb.Font = Enum.Font.GothamBold
	rb.TextScaled = true
	rb.TextColor3 = Color3.fromRGB(230, 230, 230)
	rb.Text = "Reset car (R)"
	rb.Parent = panel
	rb.Visible = not TOUCH -- phones use the Reset button in the button grid
	local rbc = Instance.new("UICorner"); rbc.CornerRadius = UDim.new(0, 8); rbc.Parent = rb
	local rbp = Instance.new("UIPadding"); rbp.PaddingTop = UDim.new(0, 4); rbp.PaddingBottom = UDim.new(0, 4); rbp.Parent = rb
	hud.resetButton = rb

	local help = "Y engine  •  W/S drive & brake  •  A/D steer  •  Z/C indicators  •  X hazards  •  H horn  •  L lights  •  F handbrake  •  R reset  •  G manual / auto"
	if isManual then help ..= "  •  E/Q gear up/down" end
	if isManual and player:GetAttribute("HardcoreClutch") == true then help ..= "  •  LEFT SHIFT clutch" end
	if not TOUCH then -- keyboard help isn't useful on a phone
		makeLabel(gui, {
			AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -4), Size = UDim2.fromOffset(520, 30), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
			TextTransparency = 0.25, Text = help, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(220, 220, 220), TextStrokeTransparency = 0.5,
		})
	end
	gui.Parent = player:WaitForChild("PlayerGui")
	return hud
end

-- phones have no keyboard: swap key names for the on-screen button names
local function touchText(text)
	if not TOUCH or type(text) ~= "string" then return text end
	local swaps = {
		{ "G seatbelt, Y start engine, F release handbrake, then W%.", "tap Belt, Engine, then P (handbrake off), then hold GAS." },
		{ "G seatbelt, Y start engine, F release handbrake, then E for 1st gear%.", "tap Belt, Engine, P (handbrake off), then G+ for 1st gear." },
		{ "Y start engine, F release handbrake, then W%.", "tap Engine, then P (handbrake off), then hold GAS." },
		{ "Y start engine, F release handbrake, then E for 1st gear%.", "tap Engine, P (handbrake off), then G+ for 1st gear." },
		{ "press F to release it", "tap P to release it" }, { "press Y to start it", "tap Engine to start it" },
		{ "press Y", "tap Engine" }, { "Press Q", "Tap G-" }, { "then Y", "then Engine" },
		{ "%(Y%)", "(Engine)" }, { "%(F%)", "(P)" }, { "%(Q%)", "(G-)" }, { "%(E%)", "(G+)" },
		{ "Left Shift", "clutch" },
	}
	for _, sw in swaps do text = text:gsub(sw[1], sw[2]) end
	return text
end

-- (round 49, creator: seatbelts removed from the game completely)
local function beltMatters(s)
	return false
end

local function showMessage(s, text, seconds)
	text = touchText(text)
	s.hud.message.Text = text
	s.messageUntil = os.clock() + (seconds or 2.5)
end

---------------------------------------------------------------- actions
local function setIndicator(s, mode)
	-- comfort blink: switched off (or over to the other side) almost straight away, it still finishes 3 flashes,
	-- like a real car's lane-change tap
	if (s.indicator == "Left" or s.indicator == "Right") and mode == "Off" and s.indOnAt and os.clock() - s.indOnAt < 1.9 and not s.indCancelling then
		s.indOffAt = s.indOnAt + 2.05 -- (3 flashes of 0.7 s)
		return
	end
	s.indOffAt = nil
	if mode == "Left" or mode == "Right" then
		if s.indicator ~= mode then s.indOnAt = os.clock() end
		s.laneSteer, s.laneBack = 0, false
	else
		s.indOnAt = nil
	end
	s.indicator = mode
	s.yawTurned = 0
	carEvent:FireServer(s.car, "Indicator", mode)
end

local function gearRpm(s, ratio)
	return math.abs(s.forwardSpeed) * ratio * s.k
end

-- Hardcore clutch mode: Left Shift (or L2 on a controller) is the clutch pedal
local function clutchDown(s)
	return s.hardcore and (UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonL2))
end

-- tell the server things it can't see for itself (the driving test reads these)
local function sendState(s)
	local gearText = s.manual and (s.gear == -1 and "R" or s.gear == 0 and "N" or tostring(s.gear)) or (s.autoDir == -1 and "R" or "D")
	local st = { engine = s.engineOn, belt = s.seatbelt, handbrake = s.handbrake, gear = gearText }
	local key = tostring(st.engine) .. tostring(st.belt) .. tostring(st.handbrake) .. st.gear
	if key ~= s.sentStateKey then
		s.sentStateKey = key
		carEvent:FireServer(s.car, "State", st)
	end
end

local function stall(s, text)
	s.engineOn = false
	showMessage(s, text, 5)
	carEvent:FireServer(s.car, "Event", "Stall")
end

-- Y key: start or stop the engine
local function toggleEngine(s)
	if s.starting then return end
	if s.engineOn then
		if math.abs(s.forwardSpeed) > 1 then
			showMessage(s, "Stop the car before switching the engine off")
			return
		end
		s.engineOn = false
		showMessage(s, "Engine off")
		return
	end
	if s.manual then
		if s.gear ~= 0 and not clutchDown(s) then
			-- starting a manual car in gear makes it lurch and stall
			local look = s.chassis.CFrame.LookVector
			local kick = (s.gear == -1 and -1 or 1) * 6
			pcall(function() s.chassis:ApplyImpulse(look * s.chassis.AssemblyMass * kick) end)
			showMessage(s, "The car jolted! Put it in N first (Q), then press Y to start.", 5)
			carEvent:FireServer(s.car, "Event", "Jolt")
			return
		end
	end
	s.starting = true
	showMessage(s, "Starting...", 1)
	local starter = s.chassis:FindFirstChild("Starter")
	if starter then starter:Play() end
	task.delay(0.7, function()
		s.starting = false
		if session ~= s then return end
		s.engineOn = true
		s.rpm = s.idle * 1.4
		s.autoDir = 1
		s.brakeLatch = true -- the brake you held to start the car stays a brake until you let go of it
		if not s.seatbelt and beltMatters(s) then
			showMessage(s, "Engine running. Put your seatbelt on (G)!", 4)
		elseif s.handbrake then
			showMessage(s, s.manual and "Engine running. Release the handbrake (F), then E for 1st gear." or "Engine running. Release the handbrake (F), then W to go.", 4)
		else
			showMessage(s, "Engine running")
		end
	end)
end

local function toggleSeatbelt(s)
	s.seatbelt = not s.seatbelt
	showMessage(s, s.seatbelt and "Seatbelt on" or "Seatbelt off")
end

local function shiftUp(s)
	if not s.manual then return end
	if s.hardcore and not clutchDown(s) and s.engineOn then
		showMessage(s, "*GRIND* Hold the clutch (Left Shift) to change gear!")
		return
	end
	if s.gear == -1 then
		s.gear = 0
	elseif s.gear == 0 then
		if gearRpm(s, s.gears[1]) > s.redline + 300 then
			showMessage(s, "Too fast for 1st gear!")
			return
		end
		s.gear = 1
	elseif s.gear < #s.gears then
		s.gear += 1
		s.shiftTimer = 0.2 -- clutch in, change gear, clutch out
	else
		return
	end
end

local function shiftDown(s)
	if not s.manual then return end
	if s.hardcore and not clutchDown(s) and s.engineOn then
		showMessage(s, "*GRIND* Hold the clutch (Left Shift) to change gear!")
		return
	end
	if s.gear > 1 then
		if gearRpm(s, s.gears[s.gear - 1]) > s.redline + 300 then
			showMessage(s, "Too fast to change down to " .. (s.gear - 1) .. "!")
			return
		end
		s.gear -= 1
		s.shiftTimer = 0.2
	elseif s.gear == 1 then
		s.gear = 0
	elseif s.gear == 0 then
		if math.abs(s.forwardSpeed) > 1.5 then
			showMessage(s, "Stop the car before selecting reverse")
			return
		end
		s.gear = -1
	end
end

local openResetMenu, closeResetMenu, requestReset -- defined below (reset menu)

local touchCluster -- the phone button grid (rebuilt each time you get in a car)

---------------------------------------------------------------- phone controls
-- Steering (bottom-left): arrow Buttons, a steering Wheel you drag round, or Tilt the phone.
-- Pedals (bottom-right): brake and gas. Small see-through buttons for everything else.
-- The "Steer" button switches between the three; the choice is saved.
local touchCluster -- the phone controls (rebuilt each time you get in a car)
local touchState -- { steer, gas, brake, mode, wheelRot, wheelHeld }
local STEER_MODES = { "Buttons" } -- creator's choice (2026-11-11): phones only use the left/right buttons (Wheel and Tilt code kept but unused)

local function setDefaultControls(on)
	-- hide Roblox's own thumbstick + jump button while driving (we have our own Exit button)
	-- never wait here: if Roblox's PlayerModule isn't there, waiting would freeze the car controls
	-- (that was why the car wouldn't drive on phones). The buttons are hidden directly as well.
	task.spawn(function()
		local ps = player:FindFirstChild("PlayerScripts")
		local pm = ps and ps:FindFirstChild("PlayerModule")
		if not pm then return end
		pcall(function()
			local controls = require(pm):GetControls()
			if on then controls:Enable() else controls:Disable() end
		end)
	end)
end

local function buildTouchDrive(s, fns)
	if touchCluster then touchCluster:Destroy() end
	local vp = workspace.CurrentCamera.ViewportSize
	local k = math.clamp(math.min(vp.X, vp.Y) / 400, 0.85, 1.3) -- scale for bigger screens
	local function px(n) return math.floor(n * k + 0.5) end
	local root = Instance.new("Frame")
	root.Name = "TouchDrive"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = (s.hud and s.hud.gui) or player.PlayerGui:FindFirstChild("CarHUD")
	touchCluster = root
	local st = { steer = 0, gas = false, brake = false, mode = player:GetAttribute("SteerMode") or "Buttons", wheelRot = 0, wheelHeld = false, left = false, right = false }
	if not table.find(STEER_MODES, st.mode) then st.mode = "Buttons" end
	touchState = st
	s.touch = st

	local function round(gui, r)
		local c = Instance.new("UICorner"); c.CornerRadius = r or UDim.new(0.5, 0); c.Parent = gui
	end
	local function stroke(gui, t, tr)
		local x = Instance.new("UIStroke"); x.Color = Color3.new(1, 1, 1); x.Thickness = t or 2; x.Transparency = tr or 0.55
		x.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; x.Parent = gui
		return x
	end
	local function isPress(input)
		return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
	end
	-- a button that runs on press and release
	local function button(parent, text, size, pos, anchor, colour, onDown, onUp)
		local b = Instance.new("TextButton")
		b.Name = "Btn_" .. (text:gsub("[^%w]", "") ~= "" and text:gsub("[^%w]", "") or tostring(#parent:GetChildren()))
		b.Size = size
		b.Position = pos
		b.AnchorPoint = anchor or Vector2.zero
		b.BackgroundColor3 = colour or Color3.fromRGB(20, 22, 28)
		b.BackgroundTransparency = 0.45
		b.Text = text
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Font = Enum.Font.GothamBold
		b.TextScaled = true
		b.AutoButtonColor = false
		b.Parent = parent
		round(b)
		stroke(b)
		local p = Instance.new("UIPadding"); p.PaddingTop = UDim.new(0.24, 0); p.PaddingBottom = UDim.new(0.24, 0); p.PaddingLeft = UDim.new(0.14, 0); p.PaddingRight = UDim.new(0.14, 0); p.Parent = b
		local tc = Instance.new("UITextSizeConstraint"); tc.MaxTextSize = px(15); tc.Parent = b
		local base = b.BackgroundTransparency
		b.InputBegan:Connect(function(input)
			if isPress(input) then b.BackgroundTransparency = base - 0.3; if onDown then onDown() end end
		end)
		b.InputEnded:Connect(function(input)
			if isPress(input) then b.BackgroundTransparency = base; if onUp then onUp() end end
		end)
		return b
	end
	local function action(name) -- run one of the car's actions (same as its keyboard key)
		return function() if fns[name] then fns[name](Enum.UserInputState.Begin) end end, function() if fns[name] then fns[name](Enum.UserInputState.End) end end
	end

	---------------- pedals (bottom-right)
	local gas = button(root, "GAS", UDim2.fromOffset(px(62), px(112)), UDim2.new(1, -px(14), 1, -px(12)), Vector2.new(1, 1), Color3.fromRGB(40, 150, 70),
		function() st.gas = true end, function() st.gas = false end)
	gas:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, px(12)) -- pedal shape
	local brake = button(root, "BRAKE", UDim2.fromOffset(px(78), px(78)), UDim2.new(1, -px(86), 1, -px(12)), Vector2.new(1, 1), Color3.fromRGB(180, 50, 50),
		function() st.brake = true end, function() st.brake = false end)
	brake:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, px(12))

	---------------- small buttons (round 34b, creator: no "More" button - every button on screen, at the sides,
	-- not cramped and not over the road). Left: two rows above the steering arrows. Right: one row above the
	-- pedals (reset, my cars, then the indicators). Manual cars: G+ / G- in a little column beside the brake.
	local SMALL = px(38)
	local GAP = px(7)
	local function small(text, colour, pos, anchor, down, up)
		local b = button(root, text, UDim2.fromOffset(SMALL, SMALL), pos, anchor, colour, down, up)
		b:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = px(13)
		return b
	end
	local function tapFn(fn) return function() fn() end, nil end
	local function tapAction(name)
		return function()
			if fns[name] then
				fns[name](Enum.UserInputState.Begin)
				task.defer(function() if fns[name] then fns[name](Enum.UserInputState.End) end end)
			end
		end
	end
	-- right side, above the pedals (right to left): ▶ ⚠ ◀, then Reset
	-- (round 43c, creator: "the lock button and cars buttons do not have to be there while driving ... its still
	-- blocking the view" - both gone while driving: My Cars is in the ☰ menu, and K still locks on a keyboard)
	local rx = -px(14)
	local ry = -px(12) - px(112) - GAP * 2
	local function right(col, text, colour, down, up)
		return small(text, colour, UDim2.new(1, rx - col * (SMALL + GAP), 1, ry), Vector2.new(1, 1), down, up)
	end
	right(0, "▶", Color3.fromRGB(150, 100, 20), action("CarIndicatorRight"))
	right(1, "⚠", Color3.fromRGB(170, 60, 30), action("CarHazard"))
	right(2, "◀", Color3.fromRGB(150, 100, 20), action("CarIndicatorLeft"))
	-- (round 49, creator 13:06) View, Exit and Lights in a row just above the signal buttons
	local function right2(col, text, colour, down, up)
		return small(text, colour, UDim2.new(1, rx - col * (SMALL + GAP), 1, ry - (SMALL + GAP)), Vector2.new(1, 1), down, up)
	end
	right2(0, "Lights", Color3.fromRGB(150, 130, 40), tapAction("CarHeadlights"))
	right2(1, "Exit", Color3.fromRGB(150, 50, 50), function()
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.Sit = false; hum.Jump = true end
	end)
	right2(2, "View", Color3.fromRGB(30, 110, 160), function()
		player:SetAttribute("FirstPersonToggle", (player:GetAttribute("FirstPersonToggle") or 0) + 1)
	end)
	-- manual cars: gear buttons in a small column just left of the brake pedal
	if fns.CarGearUp then
		local gx = -px(14) - px(62) - px(10) - px(78) - GAP
		small("G+", Color3.fromRGB(90, 70, 150), UDim2.new(1, gx, 1, -px(12) - SMALL - GAP), Vector2.new(1, 1), action("CarGearUp"))
		small("G-", Color3.fromRGB(90, 70, 150), UDim2.new(1, gx, 1, -px(12)), Vector2.new(1, 1), action("CarGearDown"))
	end
	-- left side: two rows above the steering arrows
	local lx = px(14)
	local ly = -px(12) - px(140) - GAP * 2
	local function left(col, row, text, colour, down, up)
		return small(text, colour, UDim2.new(0, lx + col * (SMALL + GAP), 1, ly - row * (SMALL + GAP)), Vector2.new(0, 1), down, up)
	end
	st.btnP = left(0, 0, "P", Color3.fromRGB(170, 45, 45), action("CarHandbrake"))
	left(1, 0, "Horn", Color3.fromRGB(80, 80, 95), action("CarHorn"))
	st.btnEngine = left(0, 1, "Engine", Color3.fromRGB(40, 140, 70), action("CarEngine"))
	left(1, 1, "Gears", Color3.fromRGB(90, 70, 150), function() if gearboxToggle then gearboxToggle() end end)
	-- (29 Nov, creator: move Reset on phones) Reset sits right below the job board button (which JobBoardClient
	-- puts just right of Gears), so it is next to Horn instead of beside the signal buttons
	left(2, 0, "Reset", Color3.fromRGB(150, 90, 30), function() if fns.CarReset then fns.CarReset(Enum.UserInputState.Begin) end end)

	---------------- steering (bottom-left)
	local steerArea = Instance.new("Frame")
	steerArea.BackgroundTransparency = 1
	steerArea.AnchorPoint = Vector2.new(0, 1)
	steerArea.Position = UDim2.new(0, px(14), 1, -px(12))
	steerArea.Size = UDim2.fromOffset(px(150), px(140))
	steerArea.Parent = root
	-- 1) arrow buttons
	local arrows = Instance.new("Frame")
	arrows.BackgroundTransparency = 1
	arrows.Size = UDim2.fromScale(1, 1)
	arrows.Parent = steerArea
	local bl = button(arrows, "◀", UDim2.fromOffset(px(68), px(68)), UDim2.new(0, 0, 1, 0), Vector2.new(0, 1), nil, function() st.left = true end, function() st.left = false end)
	local br = button(arrows, "▶", UDim2.fromOffset(px(68), px(68)), UDim2.new(0, px(78), 1, 0), Vector2.new(0, 1), nil, function() st.right = true end, function() st.right = false end)
	for _, b in { bl, br } do b:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = px(28) end
	-- 2) steering wheel you drag round
	local wheel = Instance.new("Frame")
	wheel.AnchorPoint = Vector2.new(0, 1)
	wheel.Position = UDim2.new(0, 0, 1, 0)
	wheel.Size = UDim2.fromOffset(px(118), px(118))
	wheel.BackgroundTransparency = 1
	wheel.Parent = steerArea
	local rim = Instance.new("Frame")
	rim.Size = UDim2.fromScale(1, 1)
	rim.BackgroundTransparency = 1
	rim.Parent = wheel
	round(rim)
	local rs = stroke(rim, px(12), 0.15); rs.Color = Color3.fromRGB(25, 25, 30)
	local function spoke(rot)
		local sp = Instance.new("Frame")
		sp.AnchorPoint = Vector2.new(0.5, 0)
		sp.Position = UDim2.fromScale(0.5, 0.5)
		sp.Size = UDim2.new(0, px(10), 0.5, 0)
		sp.Rotation = rot
		sp.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
		sp.BackgroundTransparency = 0.15
		sp.BorderSizePixel = 0
		sp.Parent = rim
		-- rotate around the top end (the wheel's centre)
		local holder = Instance.new("Frame"); holder.BackgroundTransparency = 1; holder.Size = UDim2.fromScale(1, 1); holder.Rotation = rot; holder.Parent = rim
		sp.Rotation = 0; sp.Parent = holder
	end
	spoke(90); spoke(-90); spoke(0)
	local hub = Instance.new("Frame")
	hub.AnchorPoint = Vector2.new(0.5, 0.5); hub.Position = UDim2.fromScale(0.5, 0.5); hub.Size = UDim2.fromOffset(px(34), px(34))
	hub.BackgroundColor3 = Color3.fromRGB(45, 45, 52); hub.Parent = rim; round(hub)
	local mark = Instance.new("Frame") -- red mark at the top so you can see how far it's turned
	mark.AnchorPoint = Vector2.new(0.5, 0); mark.Position = UDim2.new(0.5, 0, 0, -px(4)); mark.Size = UDim2.fromOffset(px(8), px(14))
	mark.BackgroundColor3 = Color3.fromRGB(220, 50, 50); mark.BorderSizePixel = 0; mark.Parent = rim
	local wheelInput, lastAngle
	local function angleOf(pos)
		local c = rim.AbsolutePosition + rim.AbsoluteSize / 2
		return math.deg(math.atan2(pos.Y - c.Y, pos.X - c.X))
	end
	wheel.InputBegan:Connect(function(input)
		if isPress(input) and not wheelInput then
			wheelInput = input
			lastAngle = angleOf(input.Position)
			st.wheelHeld = true
		end
	end)
	table.insert(st, UIS_.InputChanged:Connect(function(input)
		if input == wheelInput or (wheelInput and wheelInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
			local a = angleOf(input.Position)
			local d = (a - lastAngle + 540) % 360 - 180
			lastAngle = a
			st.wheelRot = math.clamp(st.wheelRot + d, -150, 150)
		end
	end))
	table.insert(st, UIS_.InputEnded:Connect(function(input)
		if input == wheelInput then wheelInput = nil; st.wheelHeld = false end
	end))
	-- 3) tilt: a small level showing how far the phone is tilted
	local tilt = Instance.new("Frame")
	tilt.AnchorPoint = Vector2.new(0, 1)
	tilt.Position = UDim2.new(0, 0, 1, -px(10))
	tilt.Size = UDim2.fromOffset(px(140), px(26))
	tilt.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
	tilt.BackgroundTransparency = 0.45
	tilt.Parent = steerArea
	round(tilt)
	stroke(tilt)
	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5); dot.Position = UDim2.fromScale(0.5, 0.5); dot.Size = UDim2.fromOffset(px(20), px(20))
	dot.BackgroundColor3 = Color3.fromRGB(255, 200, 60); dot.Parent = tilt; round(dot)
	local tiltLabel = Instance.new("TextLabel")
	tiltLabel.BackgroundTransparency = 1; tiltLabel.AnchorPoint = Vector2.new(0, 1); tiltLabel.Position = UDim2.new(0, 0, 0, -px(4)); tiltLabel.Size = UDim2.new(1, 0, 0, px(16))
	tiltLabel.Font = Enum.Font.GothamBold; tiltLabel.TextScaled = true; tiltLabel.TextColor3 = Color3.new(1, 1, 1); tiltLabel.TextStrokeTransparency = 0.4
	tiltLabel.Text = "Tilt to steer. Tap to centre."; tiltLabel.Parent = tilt
	st.tiltDot = dot
	-- tap the tilt bar to make the way you're holding the phone "straight ahead" again
	tilt.InputBegan:Connect(function(input)
		if isPress(input) then st.tilt0 = nil end
	end)
	st.wheelGui = rim

	local function showMode()
		arrows.Visible = st.mode == "Buttons"
		wheel.Visible = st.mode == "Wheel"
		tilt.Visible = st.mode == "Tilt"
		if st.mode == "Tilt" and not UIS_.AccelerometerEnabled and not UIS_.GyroscopeEnabled then
			tiltLabel.Text = "No tilt sensor on this device"
		end
		st.left, st.right, st.wheelRot = false, false, 0
		st.tilt0 = nil -- tilt steering re-centres on how you're holding the phone now
		-- in Tilt mode, stop the phone flipping the screen round when you turn it
		local pg = player.PlayerGui
		if st.mode == "Tilt" then
			local cur = pg.CurrentScreenOrientation
			if cur == Enum.ScreenOrientation.LandscapeLeft or cur == Enum.ScreenOrientation.LandscapeRight then
				if pg:GetAttribute("TiltPrevOrient") == nil then pg:SetAttribute("TiltPrevOrient", pg.ScreenOrientation.Name) end
				pg.ScreenOrientation = cur
			end
		else
			local prev = pg:GetAttribute("TiltPrevOrient")
			if prev then pg.ScreenOrientation = Enum.ScreenOrientation[prev]; pg:SetAttribute("TiltPrevOrient", nil) end
		end
	end
	showMode()
	-- Roblox sometimes switches its own touch controls back on just after you sit down: switch them off again
	task.delay(0.5, function() if touchState == st then setDefaultControls(false) end end)
	task.delay(1.5, function() if touchState == st then setDefaultControls(false) end end)
	-- (the steering-mode switch button was removed: phones use the arrow buttons; its spot is the Lock button now)
	setDefaultControls(false)
end

-- glow the buttons you still need to press (engine off, no seatbelt, handbrake on), and keep
-- Roblox's jump button / thumbstick hidden so they don't sit on top of the pedals
local function touchHelpers(s, st)
	local pulse = 0.5 + 0.5 * math.sin(os.clock() * 6)
	local function glow(b, on)
		if not b then return end
		local stroke = b:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = on and Color3.fromRGB(255, 230, 80) or Color3.new(1, 1, 1)
			stroke.Thickness = on and 3 + pulse * 2 or 2
			stroke.Transparency = on and 0 or 0.55
		end
	end
	local needEngine = not s.engineOn
	local needBelt = s.engineOn and not s.seatbelt and beltMatters(s)
	glow(st.btnEngine, needEngine)
	glow(st.btnBelt, needBelt)
	glow(st.btnP, s.engineOn and s.handbrake and (st.gas or s.seatbelt or not beltMatters(s)))
	st.hideT = (st.hideT or 0) - 1
	if st.hideT <= 0 then
		st.hideT = 15
		local tg = player.PlayerGui:FindFirstChild("TouchGui")
		local frame = tg and tg:FindFirstChild("TouchControlFrame")
		if frame then
			for _, c in frame:GetChildren() do
				if c:IsA("GuiObject") and c.Visible then c.Visible = false end
			end
		end
	end
end

-- this frame's steering / pedals from the phone controls
local function touchInputs(st, dt)
	local steer = 0
	if st.mode == "Buttons" then
		-- (round 34b, creator: phone steering felt jerky) the arrow buttons no longer snap straight to full lock:
		-- a quick tap gives a small correction, holding builds up to full lock over about half a second, and
		-- letting go eases back. The car's own steering rate then smooths it again, like a real wheel.
		local dirIn = (st.right and 1 or 0) - (st.left and 1 or 0)
		if dirIn ~= 0 and dirIn == st.holdDir then st.holdT = (st.holdT or 0) + dt else st.holdT = 0 end
		st.holdDir = dirIn
		local target = dirIn * math.min(1, 0.35 + (st.holdT or 0) * 1.3)
		st.smooth = (st.smooth or 0) + (target - (st.smooth or 0)) * (1 - math.exp(-9 * dt))
		if math.abs(st.smooth) < 0.01 and dirIn == 0 then st.smooth = 0 end
		steer = st.smooth
	elseif st.mode == "Wheel" then
		if not st.wheelHeld then st.wheelRot = st.wheelRot * math.exp(-8 * dt) end -- springs back when you let go
		steer = math.clamp(st.wheelRot / 130, -1, 1)
		st.wheelGui.Rotation = st.wheelRot
	else
		-- phone held sideways: rolling it like a steering wheel changes gravity along its long side
		local g = UIS_:GetDeviceGravity().Position
		-- Turning the phone like a steering wheel spins the direction of gravity around the screen. The ANGLE of
		-- gravity across the screen (X, Y) is the same whichever way the phone reports its axes, so we measure how
		-- far that angle has turned from where you were holding the phone when you started (your "straight ahead").
		local TILT_SIGN = 1 -- change to -1 if the car steers the wrong way
		local FULL_LOCK = math.rad(13) -- turn the phone this far for full steering
		local o = player.PlayerGui.CurrentScreenOrientation
		if st.tiltOrient ~= o then st.tiltOrient = o; st.tilt0 = nil end -- screen flipped: re-centre
		local deg = 0
		if math.abs(g.X) + math.abs(g.Y) > 0.25 then -- (if the phone is lying flat there is no clear angle)
			local ang = math.atan2(g.Y, g.X)
			if not st.tilt0 then st.tilt0 = ang end
			local d = ang - st.tilt0
			d = math.atan2(math.sin(d), math.cos(d)) -- wrap to -180..180
			deg = math.deg(d) * TILT_SIGN
			if math.abs(d) < math.rad(2) then d = 0 end -- small dead zone
			steer = math.clamp(d * TILT_SIGN / FULL_LOCK, -1, 1)
		end
		st.tiltDot.Position = UDim2.fromScale(0.5 + steer * 0.42, 0.5)
	end
	local throttle = st.brake and -1 or (st.gas and 1 or 0)
	return throttle, steer
end

local function bindControls(s)
	local fns = {}
	local function bind(name, fn, keys, title, pos)
		-- high priority so Roblox's own key bindings can't take the car's keys
		-- (on phones we draw our own bigger buttons instead of Roblox's small ones)
		ContextActionService:BindActionAtPriority(name, function(_, inputState)
			fn(inputState)
			return Enum.ContextActionResult.Sink
		end, not TOUCH, Enum.ContextActionPriority.High.Value + 100, table.unpack(keys))
		if not TOUCH then
			ContextActionService:SetTitle(name, title)
			if pos then ContextActionService:SetPosition(name, pos) end
		end
		fns[name] = fn
	end
	bind("CarIndicatorLeft", function(st)
		if st == Enum.UserInputState.Begin then setIndicator(s, s.indicator == "Left" and "Off" or "Left") end
	end, { Enum.KeyCode.Z, Enum.KeyCode.DPadLeft }, "◀", UDim2.new(1, -200, 0, 10))
	bind("CarIndicatorRight", function(st)
		if st == Enum.UserInputState.Begin then setIndicator(s, s.indicator == "Right" and "Off" or "Right") end
	end, { Enum.KeyCode.C, Enum.KeyCode.DPadRight }, "▶", UDim2.new(1, -80, 0, 10))
	bind("CarHazard", function(st)
		if st == Enum.UserInputState.Begin then setIndicator(s, s.indicator == "Hazard" and "Off" or "Hazard") end
	end, { Enum.KeyCode.X, Enum.KeyCode.DPadUp }, "⚠", UDim2.new(1, -140, 0, 10))
	bind("CarHorn", function(st)
		if st == Enum.UserInputState.Begin then
			carEvent:FireServer(s.car, "Horn", true)
		elseif st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel then
			carEvent:FireServer(s.car, "Horn", false)
		end
	end, { Enum.KeyCode.H, Enum.KeyCode.ButtonL3 }, "Horn", UDim2.new(1, -140, 0, 70))
	bind("CarHandbrake", function(st)
		if st == Enum.UserInputState.Begin then
			s.handbrake = not s.handbrake
			showMessage(s, s.handbrake and "Handbrake ON" or "Handbrake released")
		end
	end, { Enum.KeyCode.F, Enum.KeyCode.ButtonY }, "Handbrake", UDim2.new(1, -200, 0, 130))
	bind("CarReset", function(st)
		if st == Enum.UserInputState.Begin then openResetMenu(s) end
	end, { Enum.KeyCode.R, Enum.KeyCode.ButtonSelect }, "Reset", UDim2.new(1, -80, 0, 130))
	bind("CarEngine", function(st)
		if st == Enum.UserInputState.Begin then toggleEngine(s) end
	end, { Enum.KeyCode.Y, Enum.KeyCode.ButtonX }, "Start", UDim2.new(1, -260, 0, 70))
	-- headlights: off -> dipped -> main beam -> off (detailed cars glow from their own lamp shapes)
	-- (round 49) manual gears are a switch, not a licence: G (or the Gears button) when the car is stopped
	bind("CarGearbox", function(st)
		if st == Enum.UserInputState.Begin and gearboxToggle then gearboxToggle() end
	end, { Enum.KeyCode.G }, "Gears", UDim2.new(1, -260, 0, 130))
	bind("CarHeadlights", function(st)
		if st == Enum.UserInputState.Begin then
			local nextMode = { Off = "On", On = "Main", Main = "Off" }
			s.headlights = nextMode[s.headlights or "Off"] or "Off"
			carEvent:FireServer(s.car, "Headlights", s.headlights)
			showMessage(s, s.headlights == "On" and "Headlights on" or s.headlights == "Main" and "Main beam on" or "Headlights off")
		end
	end, { Enum.KeyCode.L, Enum.KeyCode.DPadUp }, "Lights", UDim2.new(1, -320, 0, 130))
	if s.manual then
		bind("CarGearUp", function(st) if st == Enum.UserInputState.Begin then shiftUp(s) end end,
			{ Enum.KeyCode.E, Enum.KeyCode.ButtonR1 }, "Gear +", UDim2.new(1, -80, 0, 70))
		bind("CarGearDown", function(st) if st == Enum.UserInputState.Begin then shiftDown(s) end end,
			{ Enum.KeyCode.Q, Enum.KeyCode.ButtonL1 }, "Gear -", UDim2.new(1, -200, 0, 70))
	end
	if TOUCH then buildTouchDrive(s, fns) end
end

---------------------------------------------------------------- reset menu
function closeResetMenu(s)
	if s.hud and s.hud.resetMenu then s.hud.resetMenu.Visible = false end
	ContextActionService:UnbindAction("CarResetRoad")
	ContextActionService:UnbindAction("CarResetHome")
end

function requestReset(s, kind)
	closeResetMenu(s)
	if s.lastResetAsk and os.clock() - s.lastResetAsk < 1 then return end
	s.lastResetAsk = os.clock()
	s.steer = 0
	showMessage(s, kind == "Road" and "Putting the car back on the road..." or "Taking the car back to the car park...")
	carEvent:FireServer(s.car, "Reset", kind)
end

function openResetMenu(s)
	local menu = s.hud.resetMenu
	if menu.Visible then closeResetMenu(s) return end
	menu.Visible = true
	-- closes by itself if nothing is picked
	s.resetMenuId = (s.resetMenuId or 0) + 1
	local myId = s.resetMenuId
	task.delay(8, function()
		if s.resetMenuId == myId and menu.Visible then closeResetMenu(s) end
	end)
	ContextActionService:BindAction("CarResetRoad", function(_, st)
		if st == Enum.UserInputState.Begin then requestReset(s, "Road") end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.One, Enum.KeyCode.KeypadOne, Enum.KeyCode.ButtonA)
	ContextActionService:BindAction("CarResetHome", function(_, st)
		if st == Enum.UserInputState.Begin then requestReset(s, "CarPark") end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.Two, Enum.KeyCode.KeypadTwo, Enum.KeyCode.ButtonB)
end

local function unbindControls()
	if touchCluster then
		touchCluster:Destroy(); touchCluster = nil
		if touchState then for _, c in ipairs(touchState) do c:Disconnect() end end
		touchState = nil
		-- bring back Roblox's thumbstick + jump button for walking
		local tg = player.PlayerGui:FindFirstChild("TouchGui")
		local frame = tg and tg:FindFirstChild("TouchControlFrame")
		if frame then for _, c in frame:GetChildren() do if c:IsA("GuiObject") then c.Visible = true end end end
		setDefaultControls(true)
		-- let the screen rotate freely again (Tilt mode locked it)
		local prev = player.PlayerGui:GetAttribute("TiltPrevOrient")
		if prev then player.PlayerGui.ScreenOrientation = Enum.ScreenOrientation[prev]; player.PlayerGui:SetAttribute("TiltPrevOrient", nil) end
	end
	for _, n in { "CarIndicatorLeft", "CarIndicatorRight", "CarHazard", "CarHorn", "CarGearUp", "CarGearDown", "CarHandbrake", "CarReset", "CarResetRoad", "CarResetHome", "CarEngine", "CarSeatbelt", "CarHeadlights", "CarLock", "CarGearbox" } do
		ContextActionService:UnbindAction(n)
	end
end

---------------------------------------------------------------- the driving loop
local function step(s, dt)
	local car, seat, chassis = s.car, s.seat, s.chassis
	local redline, idle = s.redline, s.idle
	local gears = s.gears
	local R = attr(car, "WheelRadius", 1.6)
	local torque = attr(car, "Torque", 3200)
	local brakeTorque = attr(car, "BrakeTorque", 3500)

	local throttleIn = seat.ThrottleFloat
	local steerIn = seat.SteerFloat
	-- (round 49) W + D together gives the seat a diagonal of 0.71 each, so the car only steered 71% while
	-- accelerating (and only got 71% gas while steering). Stretch the diagonal back out to full.
	do
		local m = math.max(math.abs(steerIn), math.abs(throttleIn))
		if m > 0.05 and math.abs(steerIn) > 0.05 and math.abs(throttleIn) > 0.05 then
			steerIn, throttleIn = math.clamp(steerIn / m, -1, 1), math.clamp(throttleIn / m, -1, 1)
		end
	end
	if s.touch and touchState == s.touch then
		throttleIn, steerIn = touchInputs(s.touch, dt)
		touchHelpers(s, s.touch)
	end
	-- (24 Nov, Studio only) the TuneDyno test tool drives the car through attributes. Never on in a real game.
	if s.dyno then
		throttleIn = math.clamp(car:GetAttribute("DynoThrottle") or 0, -1, 1)
		steerIn = math.clamp(car:GetAttribute("DynoSteer") or 0, -1, 1)
		s.engineOn = true
		s.handbrake = car:GetAttribute("DynoHandbrake") == true
		car:SetAttribute("DynoGear", s.gear)
	end
	local look = chassis.CFrame.LookVector
	local fwd = chassis.AssemblyLinearVelocity:Dot(look)
	s.forwardSpeed = fwd
	local speed = math.abs(fwd)
	if s.shiftTimer > 0 then s.shiftTimer -= dt end

	-- stuck (pressing the pedal for ages without moving) or upside down: back onto the road by itself.
	-- Not in a driving test (Reset counts as a fail there).
	if not car:GetAttribute("InTest") then
		local flipped = chassis.CFrame.UpVector.Y < 0.3
		local trying = s.engineOn and not s.handbrake and math.abs(throttleIn) > 0.5 and speed < 1 and (not s.manual or s.gear ~= 0)
		s.flipT = flipped and (s.flipT or 0) + dt or 0
		if trying then s.stuckT = (s.stuckT or 0) + dt elseif speed > 2 or not s.engineOn then s.stuckT = 0 end
		if (s.stuckT or 0) >= 10 and not flipped then
			local left = math.ceil(13 - s.stuckT)
			if left ~= s.stuckShown then s.stuckShown = left; showMessage(s, "Stuck? Resetting in " .. math.max(left, 1) .. "...", 1.2) end
		end
		if s.flipT >= 4 or (s.stuckT or 0) >= 13 then
			s.flipT, s.stuckT, s.stuckShown = 0, 0, nil
			requestReset(s, "Road")
		end
	end

	local drive, brake, dir, ratio = 0, 0, 0, 0
	if s.manual then
		------------------------------------------------ manual gearbox
		drive = math.max(throttleIn, 0)
		brake = math.max(-throttleIn, 0)
		if s.gear == -1 then dir, ratio = -1, s.reverseRatio
		elseif s.gear >= 1 then dir, ratio = 1, gears[s.gear] end
		s.clutch = clutchDown(s)
		if s.clutch then dir = 0 end -- clutch pressed: the engine isn't connected to the wheels
		-- Stalling: trying to pull away in 3rd gear or higher
		if s.engineOn and s.gear >= 3 and speed < 2 and drive > 0.1 and not s.clutch then
			s.lugTime += dt
			if s.lugTime > 0.6 then
				stall(s, "STALLED! Use 1st gear to pull away. Press Q to get back to N, then Y to restart.")
			end
		elseif s.hardcore and s.engineOn and s.gear ~= 0 and speed < 1.2 and drive < 0.15 and not s.clutch then
			-- hardcore: stopping in gear without the clutch stalls the engine
			s.lugTime += dt
			if s.lugTime > 0.4 then
				stall(s, "STALLED! Hold the clutch (Left Shift) when you stop. Go to N (Q), then Y to restart.")
			end
		else
			s.lugTime = 0
		end
	else
		------------------------------------------------ automatic gearbox
		if throttleIn >= 0 then s.brakeLatch = false end
		if not s.engineOn or s.brakeLatch then
			-- engine off, or still holding the brake from starting: S is only the brake (no reverse)
			if throttleIn < 0 then brake = -throttleIn end
			if throttleIn > 0 then drive = throttleIn end
		elseif throttleIn > 0 then
			if fwd < -1.5 then brake = throttleIn else s.autoDir = 1; drive = throttleIn end
		elseif throttleIn < 0 then
			if fwd > 1.5 then brake = -throttleIn else s.autoDir = -1; drive = -throttleIn end
		end
		dir = s.autoDir
		if dir == 1 then
			s.sinceUp = (s.sinceUp or 9) + dt
			if s.shiftTimer <= 0 then
				local rpmNow = speed * gears[s.gear] * s.k
				-- change points scale with the engine (a 9,000 rpm supercar revs higher than a 6,500 rpm saloon):
				-- gentle driving changes up early, full power revs near the redline
				local upAt = redline * (0.4 + 0.5 * drive)
				local downRpm = speed * (s.gear > 1 and gears[s.gear - 1] or 0) * s.k
				if s.gear < #gears and rpmNow > upAt then
					s.gear += 1
					s.shiftTimer = 0.3
					s.sinceUp = 0
				elseif s.gear > 1 and rpmNow < redline * (0.2 + 0.23 * drive) and downRpm < redline * 0.85 then
					s.gear -= 1
					s.shiftTimer = 0.25
				elseif s.gear > 1 and drive > 0.9 and s.sinceUp > 2 and downRpm < upAt * 0.8 then
					-- kickdown: pedal floored (overtaking, hills) -> drop a gear for more power
					s.gear -= 1
					s.shiftTimer = 0.25
				end
			end
			ratio = gears[s.gear]
		else
			s.gear = 1
			ratio = s.reverseRatio
		end
	end

	------------------------------------------------ engine rpm
	local rpm
	if not s.engineOn then
		rpm = 0
	elseif dir == 0 then
		rpm = idle + drive * (redline - idle) * 0.9 -- revving in neutral
	else
		rpm = math.max(idle, speed * ratio * s.k)
		local slipping = (not s.manual) or s.gear <= 2 or s.gear == -1
		if slipping and drive > 0 then
			rpm = math.max(rpm, idle + drive * 1600) -- clutch / torque converter lets the engine rev when pulling away
		end
	end
	rpm = math.min(rpm, redline)
	s.rpm += (rpm - s.rpm) * math.min(1, dt * 10)

	------------------------------------------------ engine sound (pitch follows the rpm)
	-- (the engine sound itself is played by StarterPlayerScripts.EngineSounds for every car, from LiveRPM / RPM)
	if s.engine and s.engine.IsPlaying then s.engine:Stop() end

	------------------------------------------------ wheels
	local engineTorque, targetSpeed = 0, 0
	if s.engineOn and dir ~= 0 and drive > 0 and s.shiftTimer <= 0 then
		targetSpeed = dir * redline / (ratio * s.k) -- top speed in this gear
		local clutch = 1
		if s.manual and s.gear == 2 and speed < 3 then clutch = 0.45 end -- 2nd gear pull-away is sluggish
		engineTorque = torque * (ratio / gears[1]) * torqueCurve(rpm, redline) * drive * clutch
		-- engine power limit: a small engine runs out of push at high speed (force = power / speed)
		local power = attr(car, "Power", 0)
		if power > 0 then
			local maxPerWheel = power / math.max(speed, 8) * R / math.max(s.nDriven, 1)
			engineTorque = math.min(engineTorque, maxPerWheel * drive)
		end
	end
	-- air resistance (grows with speed squared) - this is what makes the last bit of top speed take ages
	if s.drag then
		local v = chassis.AssemblyLinearVelocity
		local flat = Vector3.new(v.X, 0, v.Z)
		local sp = flat.Magnitude
		s.drag.Force = sp > 0.5 and (-flat.Unit * attr(car, "DragCoef", 0) * sp * sp) or Vector3.zero
	end
	if s.handbrake and drive > 0 and speed < 1 and not s.messageUntil then
		showMessage(s, "The handbrake is on - press F to release it")
	end
	if not s.engineOn and drive > 0 and not s.messageUntil then
		showMessage(s, s.manual and "The engine is off - go to N (Q) and press Y to start it" or "The engine is off - press Y to start it")
	end
	for _, w in s.wheels do
		local h = w.motor
		if s.handbrake and not w.front then
			h.AngularVelocity = 0
			h.MotorMaxTorque = brakeTorque * 1.2 -- handbrake locks the rear wheels
		elseif brake > 0 then
			h.AngularVelocity = 0
			h.MotorMaxTorque = brakeTorque * brake
		elseif w.driven and engineTorque > 0 then
			h.AngularVelocity = -targetSpeed / R -- negative spin = forwards
			h.MotorMaxTorque = engineTorque
		else
			local drag = 40 -- rolling resistance
			if w.driven and s.engineOn and dir ~= 0 and s.shiftTimer <= 0 then
				drag += (s.manual and 220 or 120) * (ratio / gears[1]) -- engine braking
			end
			h.AngularVelocity = 0
			h.MotorMaxTorque = drag
		end
	end

	------------------------------------------------ kerbs: a wheel pushing against a kerb gets help over it
	-- (real tyres squash and climb a kerb; our round wheels at low revs just stall against the edge)
	if not s.kerb then
		s.kerb = { axles = {} }
		local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude
		s.kerb.rp = rp
		for _, w in s.wheels do
			local part = w.motor.Parent
			local z = chassis.CFrame:PointToObjectSpace(part.Position).Z
			local key = w.front and "F" or "R"
			local ax = s.kerb.axles[key]
			if not ax then
				local att = Instance.new("Attachment"); att.Name = "KerbAssistAtt" .. key; att.Parent = chassis
				local f = Instance.new("VectorForce"); f.Name = "KerbAssist" .. key; f.Attachment0 = att
				f.RelativeTo = Enum.ActuatorRelativeTo.World; f.ApplyAtCenterOfMass = false; f.Force = Vector3.zero; f.Parent = chassis
				ax = { att = att, force = f, wheels = {}, z = 0, until_ = 0 }
				s.kerb.axles[key] = ax
			end
			table.insert(ax.wheels, w)
			ax.z += z / 2
		end
		for _, ax in s.kerb.axles do ax.att.Position = Vector3.new(0, 0, ax.z) end
	end
	do
		local k = s.kerb
		k.rp.FilterDescendantsInstances = { car, player.Character }
		local now = os.clock()
		local pushing = s.engineOn and drive > 0.2 and dir ~= 0 and speed < 12 and not s.handbrake
		local moveDir = look * dir
		local axleLoad = chassis.AssemblyMass * workspace.Gravity / 2
		for _, ax in k.axles do
			local hit = false
			if pushing then
				for _, w in ax.wheels do
					local part = w.motor.Parent
					local bottom = part.Position - chassis.CFrame.UpVector * R
					local origin = bottom + chassis.CFrame.UpVector * 0.25
					local r = workspace:Raycast(origin, moveDir * (R + 0.45), k.rp)
					if r and math.abs(r.Normal.Y) < 0.6 then
						-- how high is the step? look down onto it just past the face
						local probe = r.Position + moveDir * 0.3 + chassis.CFrame.UpVector * 1.4
						local d = workspace:Raycast(probe, -chassis.CFrame.UpVector * 2, k.rp)
						if d then
							local h = (d.Position - bottom):Dot(chassis.CFrame.UpVector)
							if h > 0.12 and h < 1.0 then hit = true end
						end
					end
				end
			end
			if hit then ax.until_ = now + 0.35 end
			if now < ax.until_ and pushing then
				ax.force.Force = chassis.CFrame.UpVector * axleLoad * 0.85 + moveDir * axleLoad * 0.12
				for _, w in ax.wheels do
					if w.motor.AngularVelocity ~= 0 then w.motor.MotorMaxTorque = math.max(w.motor.MotorMaxTorque * 2.5, 3000) end
				end
			elseif ax.force.Force ~= Vector3.zero then
				ax.force.Force = Vector3.zero
			end
		end
	end

	------------------------------------------------ steering
	local turningIn = steerIn ~= 0 and (s.steer == 0 or math.sign(steerIn) == math.sign(s.steer))
	local rate = turningIn and attr(car, "SteerRate", 3) or attr(car, "SteerReturnRate", 4)
	-- at speed the wheel turns in a little more gradually (smooth lane changes, no twitching)
	if turningIn then rate = rate / (1 + speed / 150) end
	s.steer = moveToward(s.steer, steerIn, rate * dt)
	-- Full lock in town; still enough angle to take bends at higher speed
	-- (round 49, creator: "at higher speeds it doesn't really turn at all": gentler fall-off, power 1.5 instead of 2.
	--  With 44 deg lock: 20 km/h about 32 deg, 40: 21, 60: 14, 90: 9.5, 120: 6.7, 180: 3.9, 300: 1.9)
	local maxAngle = attr(car, "MaxSteerAngle", 40) / (1 + (speed / attr(car, "SteerSpeedFalloff", 38)) ^ 1.5)
	local angle = s.steer * maxAngle
	local leftA, rightA = angle, angle
	if math.abs(angle) > 0.05 then
		-- Ackermann steering: the inside wheel turns a bit more than the outside wheel
		local L, halfTrack = attr(car, "Wheelbase", 8), attr(car, "TrackWidth", 5.2) / 2
		local turnRadius = L / math.tan(math.rad(math.abs(angle)))
		local inner = math.deg(math.atan(L / (turnRadius - halfTrack)))
		local outer = math.deg(math.atan(L / (turnRadius + halfTrack)))
		if angle > 0 then leftA, rightA = outer, inner else leftA, rightA = -inner, -outer end
	end
	-- turn the front axles (the wheels follow them exactly)
	if s.steerLeft then s.steerLeft.Orientation = Vector3.new(0, -leftA, 90) end
	if s.steerRight then s.steerRight.Orientation = Vector3.new(0, -rightA, 90) end

	------------------------------------------------ stability assist (3 Dec, creator: "past a certain speed they lose
	-- control and start turning uncontrollably even when I don't press A or D")
	-- The fast-spinning physics wheels wobble a little at high speed, and every wobble turned the car a bit more until
	-- it spun or rolled (tested: a supercar at full throttle, no steering, drifted 60 degrees and rolled at 220).
	-- Like a real car's stability control: while the wheels are on the ground the car turns at the rate its steering
	-- asks for, and sideways sliding is calmed. It works from 40 km/h up and gets firmer with speed.
	-- Off with the handbrake (handbrake turns still work) and in the air (StuntPhysics handles jumps).
	do
		s.escRp = s.escRp or RaycastParams.new()
		s.escRp.FilterType = Enum.RaycastFilterType.Exclude
		s.escRp.FilterDescendantsInstances = { car, player.Character }
		local up = chassis.CFrame.UpVector
		local grounded = up.Y > 0.5 and workspace:Raycast(chassis.Position, -up * 6, s.escRp) ~= nil
		if not (grounded and not s.handbrake and speed > 40) then s.holdHead = nil end
		if grounded and not s.handbrake and speed > 40 then
			local k = math.clamp((speed - 40) / 80, 0, 1)
			local L = attr(car, "Wheelbase", 8)
			-- the turn rate the steering asks for (Y+ = turning left; steering + = right)
			local want = -fwd * math.tan(math.rad(angle)) / L
			-- but never sharper than the tyres could really hold at this speed (a flick of the wheel at 200 km/h
			-- used to throw the car round and roll it)
			local maxYaw = 70 / math.max(speed, 1)
			if speed > 90 then want = math.clamp(want, -maxYaw, maxYaw) end
			-- hands off the wheel: hold the heading the car had when the wheel was let go, so small wobbles can't
			-- add up into a slow drift off the road (it follows gently, and lets go after a crash or a big bump)
			local lk = chassis.CFrame.LookVector
			local heading = math.atan2(-lk.X, -lk.Z)
			if math.abs(s.steer) < 0.03 and fwd > 0 then
				s.holdHead = s.holdHead or heading
				local err = heading - s.holdHead
				if err > math.pi then err -= 2 * math.pi elseif err < -math.pi then err += 2 * math.pi end
				if math.abs(err) > math.rad(30) then s.holdHead = heading; err = 0 end
				s.holdHead += err * math.min(1, dt * 0.15)
				want -= err * 2
			else
				s.holdHead = nil
			end
			local av = chassis.AssemblyAngularVelocity
			local yaw = av:Dot(up)
			-- (firmer when the wheel is straight: that's when a car must simply go straight)
			local straight = 1 - math.min(math.abs(s.steer) * 2, 1)
			local newYaw = yaw + (want - yaw) * math.min(1, dt * (10 + 25 * straight) * k)
			if speed > 90 then newYaw = math.clamp(newYaw, -maxYaw * 1.25, maxYaw * 1.25) end
			av = av + up * (newYaw - yaw)
			-- calm rolling from side to side (what tipped cars over after a swerve)
			local rollAxis = chassis.CFrame.LookVector
			local roll = av:Dot(rollAxis)
			av = av - rollAxis * roll * math.min(1, dt * 14 * k)
			-- leaning a lot already: help it back down onto all four wheels
			local lean = chassis.CFrame.RightVector:Dot(Vector3.yAxis) -- + = right side up
			if math.abs(lean) > 0.08 then av = av + rollAxis * lean * math.min(1, dt * 20 * k) * 4 end
			chassis.AssemblyAngularVelocity = av
			-- sideways slide (not while steering hard into a corner, so cornering grip feels the same)
			local v = chassis.AssemblyLinearVelocity
			local right = chassis.CFrame.RightVector
			local side = v:Dot(right)
			local calm = math.min(1, dt * (3 + 9 * straight) * k * (1 - math.min(math.abs(s.steer), 0.8)))
			if math.abs(side) > 0.5 then chassis.AssemblyLinearVelocity = v - right * side * calm end
		end
	end

	------------------------------------------------ indicators cancel themselves after a turn
	local yaw = math.atan2(-look.X, -look.Z)
	if s.lastYaw then
		local d = yaw - s.lastYaw
		if d > math.pi then d -= 2 * math.pi elseif d < -math.pi then d += 2 * math.pi end
		s.yawTurned += d
	end
	s.lastYaw = yaw
	if (s.indicator == "Left" or s.indicator == "Right") and math.abs(s.yawTurned) > math.rad(50) and math.abs(s.steer) < 0.1 then
		s.indCancelling = true; setIndicator(s, "Off"); s.indCancelling = false
	end
	-- a finished lane change (steered the indicated way, then back straight, heading hardly changed): off too
	if (s.indicator == "Left" or s.indicator == "Right") and speed > 12 then
		local want = s.indicator == "Left" and -1 or 1
		if s.steer * want > 0.12 then s.laneSteer = (s.laneSteer or 0) + dt end
		if (s.laneSteer or 0) > 0.35 and s.steer * want < -0.05 then s.laneBack = true end
		if s.laneBack and math.abs(s.steer) < 0.05 and math.abs(s.yawTurned) < math.rad(12) and s.indOnAt and os.clock() - s.indOnAt > 2.05 then
			s.indCancelling = true; setIndicator(s, "Off"); s.indCancelling = false
		end
	end
	-- comfort blink finishing
	if s.indOffAt and os.clock() >= s.indOffAt then
		s.indOffAt = nil
		s.indCancelling = true; setIndicator(s, "Off"); s.indCancelling = false
	end

	------------------------------------------------ brake / reverse lights (only send when they change)
	local braking = brake > 0
	local reversing = dir == -1 and s.engineOn and (drive > 0 or fwd < -0.5)
	-- emergency stop: braking hard from speed flashes the brake lights; stopped after one, the hazards come on
	-- (and go off again by themselves when the car drives away)
	local decel = ((s.prevFwd or fwd) - fwd) / math.max(dt, 1e-3) * (fwd >= 0 and 1 or -1)
	s.prevFwd = fwd
	s.decelAvg = (s.decelAvg or 0) * 0.8 + decel * 0.2
	if braking and brake > 0.8 and speed > 35 and s.decelAvg > 28 then s.hardBrake = true end
	if not braking or speed < 1 then
		if s.hardBrake and speed < 1 and s.indicator == "Off" then s.autoHazard = true; setIndicator(s, "Hazard") end
		s.hardBrake = false
	end
	if s.autoHazard and speed > 15 then
		s.autoHazard = false
		if s.indicator == "Hazard" then s.indCancelling = true; setIndicator(s, "Off"); s.indCancelling = false end
	end
	local hard = s.hardBrake == true
	if braking ~= s.sentBrake or reversing ~= s.sentReverse or hard ~= s.sentHard then
		s.sentBrake, s.sentReverse, s.sentHard = braking, reversing, hard
		carEvent:FireServer(car, "Lights", { brake = braking, reverse = reversing, hard = hard })
	end

	------------------------------------------------ cabin: steering wheel, pedals and the driver's arms and legs
	-- (only on this screen straight away; CarCabin draws them. Other players get them a few times a second.)
	local gearShown = s.manual and (s.gear == -1 and "R" or s.gear == 0 and "N" or tostring(s.gear)) or (not s.engineOn and "P" or dir == -1 and "R" or "D")
	car:SetAttribute("LiveSteer", s.steer)
	car:SetAttribute("LiveGas", drive)
	car:SetAttribute("LiveBrake", brake)
	car:SetAttribute("LiveClutch", s.clutch and 1 or 0)
	car:SetAttribute("LiveRPM", s.engineOn and s.rpm or 0)
	car:SetAttribute("LiveGear", gearShown)
	car:SetAttribute("LiveHandbrake", s.handbrake)
	car:SetAttribute("LiveIndicator", s.indicator)
	s.poseTimer = (s.poseTimer or 0) - dt
	if s.poseTimer <= 0 then
		s.poseTimer = 0.12
		local key = string.format("%.2f|%.1f|%.1f|%d", s.steer, drive, brake, s.clutch and 1 or 0)
		if key ~= s.sentPoseKey then
			s.sentPoseKey = key
			carEvent:FireServer(car, "Pose", { steer = s.steer, gas = drive, brake = brake, clutch = s.clutch and 1 or 0, rpm = s.engineOn and s.rpm or 0 })
		end
	end

	------------------------------------------------ dashboard
	local hud = s.hud
	hud.speed.Text = tostring(math.floor(speed + 0.5))
	if s.manual then
		hud.gear.Text = s.gear == -1 and "R" or s.gear == 0 and "N" or tostring(s.gear)
	else
		hud.gear.Text = dir == -1 and "R" or ("D" .. s.gear)
	end
	if not s.engineOn then hud.gear.Text = s.manual and (hud.gear.Text .. " OFF") or "OFF" end
	hud.belt.Visible = not s.seatbelt and beltMatters(s)
	hud.engineOff.Visible = not s.engineOn
	if not s.seatbelt and beltMatters(s) and s.engineOn and speed > 8 and not s.messageUntil then
		showMessage(s, "Put your seatbelt on! (G)")
	end
	-- speed limit of the road we're on (looked up a few times a second)
	s.limitTimer = (s.limitTimer or 0) - dt
	if s.limitTimer <= 0 then
		s.limitTimer = 0.25
		local kind, limit = SpeedLimits.probe(chassis.Position, attr(car, "LicenceClass", "C1"))
		if kind then s.roadKind, s.limit = kind, limit end
		hud.limitSign.Visible = s.limit ~= nil
		if s.limit then
			hud.limitText.Text = tostring(s.limit)
			hud.roadName.Text = SpeedLimits.NAMES[s.roadKind] or ""
		end
		sendState(s)
	end
	local over = s.limit and speed > s.limit + 0.5
	hud.speed.TextColor3 = over and Color3.fromRGB(255, 70, 70) or Color3.new(1, 1, 1)
	hud.limitInner.BackgroundColor3 = (over and (os.clock() % 0.6) < 0.3) and Color3.fromRGB(255, 200, 200) or Color3.new(1, 1, 1)
	hud.rpm.Size = UDim2.fromScale(math.clamp(s.rpm / redline, 0, 1), 1)
	hud.handbrake.Visible = s.handbrake
	hud.rpm.BackgroundColor3 = s.rpm > redline * 0.9 and Color3.fromRGB(230, 60, 60) or Color3.fromRGB(80, 200, 120)
	local lights = car:FindFirstChild("Lights")
	if lights then
		-- the dashboard arrows flash with the lamps (CarServer's IndFlash, so it works for every kind of lamp)
		local lit = car:GetAttribute("IndFlash") == true
		local ind = car:GetAttribute("Indicator") or "Off"
		local on, off = Color3.fromRGB(80, 230, 90), Color3.fromRGB(60, 60, 60)
		hud.left.TextColor3 = (lit and (ind == "Left" or ind == "Hazard")) and on or off
		hud.right.TextColor3 = (lit and (ind == "Right" or ind == "Hazard")) and on or off
	end
	if s.messageUntil and os.clock() > s.messageUntil then
		hud.message.Text = ""
		s.messageUntil = nil
	end
end

---------------------------------------------------------------- getting in and out
local function stopDriving()
	local s = session
	if not s then return end
	session = nil
	for _, c in s.connections do c:Disconnect() end
	unbindControls()
	if s.hud then s.hud.gui:Destroy() end
	-- leave the car parked (matches what the server does)
	for _, w in s.wheels do
		w.motor.AngularVelocity = 0
		w.motor.MotorMaxTorque = 2500
	end
	if s.steerLeft then s.steerLeft.Orientation = Vector3.new(0, 0, 90) end
	if s.steerRight then s.steerRight.Orientation = Vector3.new(0, 0, 90) end
	if s.engine then s.engine:Stop() end
	if s.drag then s.drag:Destroy() end
	if s.dragAtt then s.dragAtt:Destroy() end
	if s.kerb then for _, ax in s.kerb.axles do ax.force:Destroy(); ax.att:Destroy() end end
end

local function startDriving(car, seat)
	stopDriving()
	local s = {
		car = car, seat = seat, chassis = car:WaitForChild("Chassis"),
		manual = player:GetAttribute("ManualMode") == true, -- (round 49: the player's own setting, any car)
		gears = parseList(attr(car, "Gears", "3.4,2.1,1.5,1.15,0.92")),
		reverseRatio = attr(car, "ReverseRatio", 3.2),
		redline = attr(car, "Redline", 6500), idle = attr(car, "IdleRPM", 850),
		wheels = {}, connections = {},
		steer = 0, rpm = 0, shiftTimer = 0, lugTime = 0, restartTime = 0,
		engineOn = false, seatbelt = true, autoDir = 1, forwardSpeed = 0, -- (no seatbelts any more: always counts as on)
		indicator = "Off", yawTurned = 0, sentBrake = false, sentReverse = false,
	}
	-- (24 Nov) TuneDyno test tool (Studio only): automatic gearbox, inputs from the car's Dyno attributes
	s.dyno = RunService:IsStudio() and car:GetAttribute("Dyno") == true
	if s.dyno then s.manual = false end
	-- rpm per (stud/s x gear ratio): top gear at the redline = MaxSpeed
	s.k = s.redline / (attr(car, "MaxSpeed", 70) * s.gears[#s.gears])
	-- (24 Nov) an engine upgrade bought while sitting in the car changes MaxSpeed: use it straight away
	table.insert(s.connections, car:GetAttributeChangedSignal("MaxSpeed"):Connect(function()
		s.k = s.redline / (attr(car, "MaxSpeed", 70) * s.gears[#s.gears])
	end))
	s.gear = s.manual and 0 or 1
	s.hardcore = s.manual and player:GetAttribute("HardcoreClutch") == true

	local driveWheels = attr(car, "DriveWheels", "Front")
	s.nDriven = 0
	for _, p in car:GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("Front") ~= nil and p:FindFirstChild("Motor") then
			local front = p:GetAttribute("Front")
			local driven = driveWheels == "All" or (driveWheels == "Front" and front) or (driveWheels == "Rear" and not front)
			if driven then s.nDriven += 1 end
			table.insert(s.wheels, { motor = p.Motor, driven = driven, front = front })
		end
	end
	-- air resistance force (only exists on the driver's computer while driving)
	local dragAtt = Instance.new("Attachment")
	dragAtt.Name = "DragAttachment"
	dragAtt.Parent = s.chassis
	local drag = Instance.new("VectorForce")
	drag.Name = "AirDrag"
	drag.Attachment0 = dragAtt
	drag.RelativeTo = Enum.ActuatorRelativeTo.World
	drag.ApplyAtCenterOfMass = true
	drag.Force = Vector3.zero
	drag.Parent = s.chassis
	s.drag, s.dragAtt = drag, dragAtt
	s.steerLeft = s.chassis:FindFirstChild("Wheel_FrontLeft_StrutAttachment")
	s.steerRight = s.chassis:FindFirstChild("Wheel_FrontRight_StrutAttachment")
	s.engine = s.chassis:FindFirstChild("Engine")
	s.handbrake = true -- parked cars have the handbrake on

	s.hud = buildHud(s.manual)
	session = s
	bindControls(s)
	table.insert(s.connections, s.hud.resetButton.Activated:Connect(function() openResetMenu(s) end))
	table.insert(s.connections, s.hud.resetRoad.Activated:Connect(function() requestReset(s, "Road") end))
	table.insert(s.connections, s.hud.resetHome.Activated:Connect(function() requestReset(s, "CarPark") end))
	table.insert(s.connections, s.hud.resetCancel.Activated:Connect(function() closeResetMenu(s) end))
	local belt = beltMatters(s)
	if s.engineOn then
		showMessage(s, belt and "Seatbelt on (G), release the handbrake (F) and off you go." or "Release the handbrake (F) and off you go.", 6)
	elseif s.manual then
		showMessage(s, "Manual gears (in N): Y start engine, F release handbrake, then E for 1st gear.", 7)
	else
		showMessage(s, "Y start engine, F release handbrake, then W.", 7)
	end
	table.insert(s.connections, player:GetAttributeChangedSignal("HardcoreClutch"):Connect(function()
		s.hardcore = s.manual and player:GetAttribute("HardcoreClutch") == true
	end))

	-- indicator "tick-tock" sound, only for the driver
	local tick = s.chassis:FindFirstChild("IndicatorTick")
	if tick then
		-- tick on, tock off (the relay), for every kind of lamp
		table.insert(s.connections, car:GetAttributeChangedSignal("IndFlash"):Connect(function()
			if session == s then
				tick.PlaybackSpeed = car:GetAttribute("IndFlash") and 1 or 0.86
				tick:Play()
			end
		end))
	end
	table.insert(s.connections, RunService.Heartbeat:Connect(function(dt)
		if session == s then step(s, dt) end
	end))
end

-- switch manual gears on / off (saved by the server). Only when stopped; the drive restarts in the new mode.
local setGearbox = game:GetService("ReplicatedStorage"):WaitForChild("CarSystem"):WaitForChild("SetGearbox", 10)
gearboxToggle = function()
	local s = session
	local manual = not (player:GetAttribute("ManualMode") == true)
	if s then
		if math.abs(s.forwardSpeed or 0) > 1.5 then
			showMessage(s, "Stop the car to change gears mode.", 3)
			return
		end
		if s.car:GetAttribute("InTest") then
			showMessage(s, "Not during a test.", 3)
			return
		end
	end
	player:SetAttribute("ManualMode", manual)
	if setGearbox then setGearbox:FireServer(manual) end
	if s then
		local car, seat, engineOn, handbrake = s.car, s.seat, s.engineOn, s.handbrake
		startDriving(car, seat)
		if session then
			session.engineOn = engineOn
			session.handbrake = handbrake
			showMessage(session, manual and "Manual gears on. E / Q change gear." or "Automatic gears on.", 4)
		end
	end
end

local function onCharacter(character)
	local humanoid = character:WaitForChild("Humanoid")
	humanoid.Seated:Connect(function(active, seatPart)
		if active and seatPart and seatPart:IsA("VehicleSeat") and seatPart.Parent and CollectionService:HasTag(seatPart.Parent, "Car") then
			startDriving(seatPart.Parent, seatPart)
		else
			stopDriving()
		end
	end)
	humanoid.Died:Connect(stopDriving)
end

-- short messages from the server (e.g. after a reset)
carEvent.OnClientEvent:Connect(function(kind, text)
	if kind == "Message" and session and typeof(text) == "string" then
		showMessage(session, text, 3)
	end
end)

if player.Character then task.spawn(onCharacter, player.Character) end
player.CharacterAdded:Connect(onCharacter)
