-- DealershipClient: the car dealership next to the driving centre (Workspace.Town.Dealership)
--   * display cars turn slowly on their turntables (only on this screen, only when you're near)
--   * "Look at this car" opens a card on the left: picture (+ listen to the engine), class, price, stat bars,
--     BUY AT CASHIER and TEST DRIVE (needs the class licence; one free 5-minute test drive a day)
--   * the cashier by the entrance: pick a car and pay (tap twice)
--   * the paint shop kiosk opens the colour picker (your car must be in the yellow bay)
--   * a small timer while a test drive is running
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local CarSystem = ReplicatedStorage:WaitForChild("CarSystem")
local Catalogue = require(CarSystem:WaitForChild("CarCatalogue"))
local Paints = require(CarSystem:WaitForChild("PaintColours"))
local Engines = require(CarSystem:WaitForChild("EngineProfiles"))
local SoundService = game:GetService("SoundService")
local remote = CarSystem:WaitForChild("PlayerCars")
local previews = ReplicatedStorage:WaitForChild("CarPreviews", 30) -- stand-ins with the stats (pictures: PreviewLoader)
local PreviewLoader = require(ReplicatedStorage:WaitForChild("CarPreviewLoader"))
local dealer = workspace:WaitForChild("Town"):WaitForChild("Dealership", 60)
if not dealer then return end

local CLASS_COL = {
	C1 = Color3.fromRGB(70, 190, 110), C2 = Color3.fromRGB(70, 140, 240),
	C3 = Color3.fromRGB(170, 95, 235), C4 = Color3.fromRGB(240, 180, 40),
}
local DARK = Color3.fromRGB(20, 24, 32)
local GOLD = Color3.fromRGB(240, 195, 70)

local function money(n)
	local s = tostring(math.floor(n))
	repeat local k; s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
	return "$" .. s
end

---------------------------------------------------------------- turning display cars
do
	local spinners = {}
	-- (2026-11-17 streaming fix) the dealership is far from spawn, so its parts arrive later: never wait on them,
	-- pick up turntables as they stream in
	local seenTT = {}
	task.spawn(function()
		while true do
			local cars = dealer and dealer:FindFirstChild("DisplayCars")
			if cars then
				for _, tt in cars:GetChildren() do
					local m = tt:IsA("BasePart") and tt:FindFirstChildWhichIsA("Model")
					if m and not seenTT[m] then
						seenTT[m] = true
						table.insert(spinners, { model = m, centre = tt.Position, base = m:GetPivot(), angle = 0, speed = 0.18 + (#spinners % 3) * 0.03 })
					end
				end
				for i = #spinners, 1, -1 do if not spinners[i].model.Parent then seenTT[spinners[i].model] = nil; table.remove(spinners, i) end end
			end
			task.wait(3)
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 1 / 20 then return end -- 20 times a second is smooth enough
		local step = acc
		acc = 0
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root or (root.Position - Vector3.new(700, 0, -1560)).Magnitude > 260 then return end
		for _, s in spinners do
			s.angle += s.speed * step
			local c = CFrame.new(s.centre.X, 0, s.centre.Z)
			s.model:PivotTo(c * CFrame.Angles(0, s.angle, 0) * c:Inverse() * s.base)
		end
	end)
end

---------------------------------------------------------------- screen
local gui = Instance.new("ScreenGui")
gui.Name = "DealershipGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10 -- (2 Dec) above the side buttons (the Jobs button showed on top of the garage tabs)
gui.Parent = player:WaitForChild("PlayerGui")
local function corner(o, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = o end
local function label(parent, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Font = Enum.Font.GothamBold
	t.TextXAlignment = Enum.TextXAlignment.Left
	for k, v in props do t[k] = v end
	t.Parent = parent
	return t
end
local function button(parent, text, col, props)
	local b = Instance.new("TextButton")
	b.Text = text
	b.BackgroundColor3 = col
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBlack
	b.TextSize = 17
	b.AutoButtonColor = true
	for k, v in props do b[k] = v end
	b.Parent = parent
	corner(b, 10)
	return b
end
-- (4 Dec, creator's phone screenshots: "the bottom part sort of can't be seen fully") panels are sized to the
-- part of the screen this ScreenGui really has: below the Roblox top bar and inside the phone's safe area
-- (the camera's ViewportSize counts the top bar too, which pushed the bottom off the screen).
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
local function screenArea()
	local a = gui.AbsoluteSize
	if a.X < 50 or a.Y < 50 then a = workspace.CurrentCamera.ViewportSize - Vector2.new(0, 58) end
	return a
end
local function fitPanel(panel, w, h)
	local sc = Instance.new("UIScale")
	sc.Parent = panel
	local function fit()
		local vs = screenArea()
		local s = math.clamp(math.min((vs.X - 90) / w, (vs.Y - 16) / h), 0.45, 1)
		sc.Scale = s
		panel.Position = UDim2.fromOffset(72, math.max(6, math.floor((vs.Y - h * s) / 2)))
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
end

-- status line under the buttons
local function call(action, arg)
	local ok, a, b = pcall(function() return remote:InvokeServer(action, arg) end)
	if not ok then return false, "Try again in a moment." end
	return a, b
end

---------------------------------------------------------------- shared car helpers
local function previewOf(id) return previews and previews:FindFirstChild(id) end
local function canDrive(id)
	if player:GetAttribute("TestDriveAll") then return true end
	local info = Catalogue.ById[id]
	local pv = previewOf(id)
	return Catalogue.hasLicence(player:GetAttribute("Licences"), info.class, pv and pv:GetAttribute("Gearbox"))
end
local function usedToday()
	if player:GetAttribute("TestDriveAll") then return false end
	return (player:GetAttribute("TestDriveDay") or 0) == os.time() // 86400
end
local showCarNow
local function showCar(vp, id)
	for _, c in vp:GetChildren() do if c:IsA("Model") or c:IsA("Camera") then c:Destroy() end end
	-- (25 Nov) the picture model is fetched when first needed (CarPreviewLoader); the card doesn't wait for it
	vp:SetAttribute("ShowingCar", id)
	task.spawn(showCarNow, vp, id)
end
function showCarNow(vp, id)
	local src = PreviewLoader.model(id)
	if not src or vp:GetAttribute("ShowingCar") ~= id then return end
	for _, c in vp:GetChildren() do if c:IsA("Model") or c:IsA("Camera") then c:Destroy() end end
	local m = src:Clone()
	m.Parent = vp
	-- (22 Nov) the same angle for every car: ViewCFrame is the real car's forward / up (see PlayerCarClient)
	m.WorldPivot = src:GetPivot() * (src:GetAttribute("ViewCFrame") or CFrame.new())
	local cf, size = m:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = vp
	vp.CurrentCamera = cam
	local len = math.max(size.Z, size.X * 1.6)
	local dir = (cf.LookVector * 0.75 + cf.RightVector * 0.85 + cf.UpVector * 0.42).Unit
	cam.CFrame = CFrame.lookAt(cf.Position + dir * (len * 1.32 + 3), cf.Position - cf.UpVector * size.Y * 0.08)
end

-- engine sound: idle, a rev up to the top and back down (about 4 seconds)
local listening
local function listen(id)
	local info = Catalogue.ById[id]
	local pv = previewOf(id)
	local kind = (pv and pv:GetAttribute("Engine")) or Engines.DEFAULT_BY_CLASS[info.class] or "Small"
	local prof = Engines.PROFILES[kind] or Engines.PROFILES.Small
	if listening then listening:Destroy() end
	local f = Instance.new("Folder"); f.Name = "DealerListen"; f.Parent = SoundService
	listening = f
	local idle = Instance.new("Sound"); idle.SoundId = prof.idle[1]; idle.Looped = true; idle.Volume = 0.5 * (prof.gain or 1); idle.PlaybackSpeed = prof.idle[2]; idle.Parent = f
	local rev = Instance.new("Sound"); rev.SoundId = prof.rev[1]; rev.Looped = true; rev.Volume = 0; rev.PlaybackSpeed = prof.rev[2]; rev.Parent = f
	idle:Play()
	task.spawn(function()
		task.wait(1)
		if listening ~= f then return end
		rev:Play()
		local top = 0.55 * (prof.gain or 1) * (prof.revVol or 1)
		local t0 = os.clock()
		while f.Parent and os.clock() - t0 < 3 do
			local t = (os.clock() - t0) / 3
			local r = t < 0.55 and (t / 0.55) or (1 - (t - 0.55) / 0.45)
			r = math.clamp(r, 0, 1)
			rev.PlaybackSpeed = prof.rev[2] + (prof.rev[3] - prof.rev[2]) * r
			rev.Volume = top * math.min(1, r * 3)
			idle.Volume = 0.5 * (prof.gain or 1) * (1 - r)
			task.wait()
		end
		task.wait(0.6)
		if f.Parent then f:Destroy() end
		if listening == f then listening = nil end
	end)
	return prof.name
end

-- the cashier (filled in further down)
local openCashier
local order -- car picked on a stand, waiting to be paid for

---------------------------------------------------------------- the car card
local CW, CH = 380, 560
local card = Instance.new("Frame")
card.Name = "CarCard"
card.Size = UDim2.fromOffset(CW, CH)
card.BackgroundColor3 = DARK
card.BackgroundTransparency = 0.04
card.Visible = false
card.Parent = gui
corner(card, 14)
local st = Instance.new("UIStroke"); st.Color = GOLD; st.Transparency = 0.4; st.Thickness = 2; st.Parent = card
fitPanel(card, CW, CH)
local pic = Instance.new("ViewportFrame")
pic.Position = UDim2.fromOffset(12, 12)
pic.Size = UDim2.new(1, -24, 0, 170)
pic.BackgroundColor3 = Color3.fromRGB(58, 66, 84)
pic.Ambient = Color3.fromRGB(150, 150, 160)
pic.LightDirection = Vector3.new(-0.6, -1, -0.4)
pic.Parent = card
corner(pic, 12)
local grad = Instance.new("UIGradient"); grad.Rotation = 90; grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(140, 140, 155)); grad.Parent = pic
local badge = label(card, { Position = UDim2.fromOffset(20, 20), Size = UDim2.fromOffset(46, 26), BackgroundTransparency = 0, TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBlack, TextSize = 16, ZIndex = 3 })
corner(badge, 8)
local closeBtn = button(card, "X", Color3.fromRGB(70, 74, 88), { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 20), Size = UDim2.fromOffset(36, 32), ZIndex = 3 })
local nameL = label(card, { Position = UDim2.fromOffset(16, 190), Size = UDim2.new(1, -32, 0, 30), Font = Enum.Font.GothamBlack, TextSize = 24 })
local blurbL = label(card, { Position = UDim2.fromOffset(16, 220), Size = UDim2.new(1, -32, 0, 20), Font = Enum.Font.Gotham, TextSize = 15, TextColor3 = Color3.fromRGB(190, 200, 220) })
local priceL = label(card, { Position = UDim2.fromOffset(16, 246), Size = UDim2.new(1, -32, 0, 34), Font = Enum.Font.GothamBlack, TextSize = 30, TextColor3 = GOLD })
local haveL = label(card, { Position = UDim2.fromOffset(16, 280), Size = UDim2.new(1, -32, 0, 20), Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = Color3.fromRGB(190, 200, 220) })
local listenBtn = button(card, "🔊 Listen", Color3.fromRGB(30, 34, 44), { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 0, 176), Size = UDim2.fromOffset(96, 30), TextSize = 14, ZIndex = 3, BackgroundTransparency = 0.15 })
-- stat bars
local bars = {}
for i, s in { { "StatTop", "Top speed" }, { "StatAccel", "Acceleration" }, { "StatHandling", "Handling" }, { "StatBrakes", "Braking" } } do
	local y = 306 + (i - 1) * 24
	label(card, { Position = UDim2.fromOffset(16, y), Size = UDim2.fromOffset(110, 18), Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = Color3.fromRGB(190, 200, 220), Text = s[2] })
	local back = Instance.new("Frame"); back.Position = UDim2.fromOffset(126, y + 4); back.Size = UDim2.new(1, -206, 0, 10); back.BackgroundColor3 = Color3.fromRGB(50, 56, 70); back.Parent = card; corner(back, 5)
	local fill = Instance.new("Frame"); fill.Size = UDim2.fromScale(0.5, 1); fill.BackgroundColor3 = GOLD; fill.Parent = back; corner(fill, 5)
	local val = label(card, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, y), Size = UDim2.fromOffset(70, 18), Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right })
	bars[i] = { key = s[1], fill = fill, val = val }
end
local specL = label(card, { Position = UDim2.fromOffset(16, 404), Size = UDim2.new(1, -32, 0, 20), Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = Color3.fromRGB(190, 200, 220) })
local buyBtn = button(card, "BUY AT CASHIER", Color3.fromRGB(40, 160, 85), { Position = UDim2.fromOffset(16, 434), Size = UDim2.new(0.5, -22, 0, 52), TextSize = 16 })
local testBtn = button(card, "TEST DRIVE", Color3.fromRGB(40, 110, 200), { Position = UDim2.new(0.5, 6, 0, 434), Size = UDim2.new(0.5, -22, 0, 52), TextSize = 16 })
local statusL = label(card, { Position = UDim2.fromOffset(16, 492), Size = UDim2.new(1, -32, 0, 56), Font = Enum.Font.GothamMedium, TextSize = 15, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
local GREY = Color3.fromRGB(70, 76, 92)

local current = nil
local function refreshCard()
	local info = current and Catalogue.ById[current]
	if not info then return end
	local owned = Catalogue.owned(player:GetAttribute("OwnedCars"))[current]
	local cash = player:GetAttribute("Money") or 0
	local licensed = canDrive(current)
	haveL.Text = "You have " .. money(cash)
	if owned then
		buyBtn.Text, buyBtn.BackgroundColor3 = "YOU OWN IT", GREY
	elseif not licensed then
		buyBtn.Text, buyBtn.BackgroundColor3 = "🔒 NEED " .. info.class .. " LICENCE", GREY
	elseif cash < info.price then
		buyBtn.Text, buyBtn.BackgroundColor3 = "NEED " .. money(info.price - cash), GREY
	else
		buyBtn.Text, buyBtn.BackgroundColor3 = "BUY AT CASHIER", Color3.fromRGB(40, 160, 85)
	end
	if owned then
		testBtn.Text, testBtn.BackgroundColor3 = "DRIVE IT", Color3.fromRGB(40, 110, 200)
	elseif not licensed then
		testBtn.Text, testBtn.BackgroundColor3 = "🔒 TEST DRIVE", GREY
	elseif usedToday() then
		testBtn.Text, testBtn.BackgroundColor3 = "USED TODAY", GREY
	else
		testBtn.Text, testBtn.BackgroundColor3 = "TEST DRIVE", Color3.fromRGB(40, 110, 200)
	end
end

local function openCard(id)
	local info = Catalogue.ById[id]
	if not info then return end
	current = id
	showCar(pic, id)
	badge.Text = info.class
	badge.BackgroundColor3 = CLASS_COL[info.class] or Color3.fromRGB(120, 120, 120)
	nameL.Text = info.name
	blurbL.Text = (info.blurb or "") .. "  •  needs a " .. info.class .. " licence"
	priceL.Text = money(info.price or 0)
	local pv = previewOf(id)
	for _, b in bars do
		local v = pv and pv:GetAttribute(b.key) or 0.5
		b.fill.Size = UDim2.fromScale(math.clamp(v, 0.05, 1), 1)
		b.val.Text = b.key == "StatTop" and ((pv and pv:GetAttribute("StatTopSpeed") or "?") .. " km/h") or (math.floor(v * 10 + 0.5) .. " / 10")
	end
	local engine = pv and pv:GetAttribute("Engine")
	local eName = engine and Engines.PROFILES[engine] and Engines.PROFILES[engine].name or "Petrol"
	specL.Text = string.format("%d seats  •  %s", pv and pv:GetAttribute("Seats") or 2, eName) -- (round 49: no gearbox here, manual is a player setting)
	statusL.Text = "One free test drive a day (5 minutes)."
	statusL.TextColor3 = Color3.fromRGB(190, 200, 220)
	refreshCard()
	card.Visible = true
end
closeBtn.Activated:Connect(function() card.Visible = false end)
listenBtn.Activated:Connect(function()
	if current then
		local n = listen(current)
		statusL.Text = "🔊 " .. (n or "Engine")
		statusL.TextColor3 = Color3.fromRGB(190, 200, 220)
	end
end)
buyBtn.Activated:Connect(function()
	local info = current and Catalogue.ById[current]
	if not info then return end
	if Catalogue.owned(player:GetAttribute("OwnedCars"))[current] then return end
	if not canDrive(current) then
		statusL.Text = "Pass your " .. info.class .. " test at the driving centre first."
		statusL.TextColor3 = GOLD
		return
	end
	if (player:GetAttribute("Money") or 0) < info.price then
		statusL.Text = "Earn more with jobs: deliveries, taxi, courier and more!"
		statusL.TextColor3 = GOLD
		return
	end
	order = current
	player:SetAttribute("DealerOrder", current)
	statusL.Text = "Great choice! Now go to the 💳 Cashier by the entrance to pay."
	statusL.TextColor3 = Color3.fromRGB(110, 230, 130)
end)
testBtn.Activated:Connect(function()
	if not current then return end
	local owned = Catalogue.owned(player:GetAttribute("OwnedCars"))[current]
	if not owned and not canDrive(current) then
		statusL.Text = "You need a " .. Catalogue.ById[current].class .. " licence to test drive this car."
		statusL.TextColor3 = GOLD
		return
	end
	local ok, text = call(owned and "Drive" or "TestDrive", current)
	statusL.Text = text or ""
	statusL.TextColor3 = ok and Color3.fromRGB(110, 230, 130) or Color3.fromRGB(255, 140, 120)
	if ok then task.delay(1.2, function() card.Visible = false end) end
end)
for _, a in { "Money", "OwnedCars", "Licences", "TestDriveDay" } do
	player:GetAttributeChangedSignal(a):Connect(function() if card.Visible then refreshCard() end end)
end

-- prompts on the info stands
local function hookStand(stand)
	local pr = stand:FindFirstChild("ViewPrompt")
	local id = stand:GetAttribute("CarId")
	-- (prompts are handled by ProximityPromptService below, so stands that stream in later work too)
end

---------------------------------------------------------------- the cashier
local KW, KH = 420, 580
local cp = Instance.new("Frame")
cp.Name = "CashierPanel"
cp.Size = UDim2.fromOffset(KW, KH)
cp.BackgroundColor3 = DARK
cp.BackgroundTransparency = 0.04
cp.Visible = false
cp.Parent = gui
corner(cp, 14)
local st3 = Instance.new("UIStroke"); st3.Color = GOLD; st3.Transparency = 0.4; st3.Thickness = 2; st3.Parent = cp
fitPanel(cp, KW, KH)
label(cp, { Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -70, 0, 30), Font = Enum.Font.GothamBlack, TextSize = 22, TextColor3 = GOLD, Text = "💳  CASHIER" })
local cpClose = button(cp, "X", Color3.fromRGB(70, 74, 88), { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(36, 32) })
local cpPic = Instance.new("ViewportFrame")
cpPic.Position = UDim2.fromOffset(16, 48)
cpPic.Size = UDim2.fromOffset(150, 96)
cpPic.BackgroundColor3 = Color3.fromRGB(58, 66, 84)
cpPic.Ambient = Color3.fromRGB(150, 150, 160)
cpPic.LightDirection = Vector3.new(-0.6, -1, -0.4)
cpPic.Parent = cp
corner(cpPic, 10)
local cpName = label(cp, { Position = UDim2.fromOffset(178, 50), Size = UDim2.new(1, -194, 0, 26), Font = Enum.Font.GothamBlack, TextSize = 19, TextScaled = true })
local cpPrice = label(cp, { Position = UDim2.fromOffset(178, 78), Size = UDim2.new(1, -194, 0, 30), Font = Enum.Font.GothamBlack, TextSize = 26, TextColor3 = GOLD })
local cpAfter = label(cp, { Position = UDim2.fromOffset(178, 110), Size = UDim2.new(1, -194, 0, 34), Font = Enum.Font.GothamMedium, TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(190, 200, 220) })
local payBtn = button(cp, "PAY", Color3.fromRGB(40, 160, 85), { Position = UDim2.fromOffset(16, 154), Size = UDim2.new(1, -32, 0, 50), TextSize = 20 })
local cpStatus = label(cp, { Position = UDim2.fromOffset(16, 208), Size = UDim2.new(1, -32, 0, 38), Font = Enum.Font.GothamMedium, TextSize = 14, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
label(cp, { Position = UDim2.fromOffset(16, 248), Size = UDim2.fromOffset(90, 20), Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.fromRGB(190, 200, 220), Text = "Pick a car:" })
-- (round 51, creator: "sort the car dealership into their classes and then arrange those cars by price")
-- class chips: All / C1 / C2 / C3 / C4 (the list is grouped by class, cheapest first)
local CLASS_ORDER = { C1 = 1, C2 = 2, C3 = 3, C4 = 4 }
local CLASS_TEXT = { C1 = "Small everyday cars", C2 = "Family and sporty cars", C3 = "Big and fast cars", C4 = "Supercars" }
local classFilter = "All"
local chips = {}
for i, k in { "All", "C1", "C2", "C3", "C4" } do
	local w = (k == "All") and 44 or 38
	local x = 104 + (i == 1 and 0 or 50 + (i - 2) * 44)
	local c = button(cp, k, Color3.fromRGB(60, 66, 82), { Position = UDim2.fromOffset(x, 246), Size = UDim2.fromOffset(w, 24), TextSize = 13 })
	chips[k] = c
end
local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(16, 272)
list.Size = UDim2.new(1, -32, 0, KH - 288)
list.BackgroundTransparency = 1
list.ScrollBarThickness = 6
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = cp
local ll = Instance.new("UIListLayout"); ll.Padding = UDim.new(0, 6); ll.SortOrder = Enum.SortOrder.LayoutOrder; ll.Parent = list
local dealerCars = {}
for id, info in Catalogue.ById do if info.kind == "Dealer" and info.price then table.insert(dealerCars, id) end end
table.sort(dealerCars, function(a, b)
	local ia, ib = Catalogue.ById[a], Catalogue.ById[b]
	local ca, cb = CLASS_ORDER[ia.class] or 9, CLASS_ORDER[ib.class] or 9
	if ca ~= cb then return ca < cb end
	if ia.price ~= ib.price then return ia.price < ib.price end
	return ia.name < ib.name
end)
local rows = {}
local headers = {} -- [class] = header frame
local picked, payConfirm = nil, 0
local function rowState(id)
	local info = Catalogue.ById[id]
	if Catalogue.owned(player:GetAttribute("OwnedCars"))[id] then return "Owned ✔", Color3.fromRGB(110, 230, 130) end
	if not canDrive(id) then return "🔒 " .. info.class .. " licence", GOLD end
	local cash = player:GetAttribute("Money") or 0
	if cash < info.price then return "Need " .. money(info.price - cash), Color3.fromRGB(255, 140, 120) end
	return "Can buy", Color3.fromRGB(110, 230, 130)
end
local function refreshCashier()
	local cash = player:GetAttribute("Money") or 0
	for id, r in rows do
		local t, c = rowState(id)
		r.state.Text, r.state.TextColor3 = t, c
		r.frame.BackgroundColor3 = (id == picked) and Color3.fromRGB(70, 62, 30) or Color3.fromRGB(38, 44, 58)
	end
	local info = picked and Catalogue.ById[picked]
	if not info then
		cpName.Text, cpPrice.Text, cpAfter.Text = "Pick a car below", "", "You have " .. money(cash)
		payBtn.Text, payBtn.BackgroundColor3 = "PAY", GREY
		return
	end
	cpName.Text = info.name
	cpPrice.Text = money(info.price)
	local owned = Catalogue.owned(player:GetAttribute("OwnedCars"))[picked]
	if owned then
		cpAfter.Text = "You own this car. Find it in My Cars."
		payBtn.Text, payBtn.BackgroundColor3 = "YOU OWN IT", GREY
	elseif not canDrive(picked) then
		cpAfter.Text = "Pass your " .. info.class .. " test at the driving centre first."
		payBtn.Text, payBtn.BackgroundColor3 = "🔒 NEED " .. info.class .. " LICENCE", GREY
	elseif cash < info.price then
		cpAfter.Text = "You have " .. money(cash) .. ". Earn more with jobs!"
		payBtn.Text, payBtn.BackgroundColor3 = "NEED " .. money(info.price - cash), GREY
	else
		cpAfter.Text = "You have " .. money(cash) .. "\nAfter paying: " .. money(cash - info.price)
		if os.clock() < payConfirm then
			payBtn.Text, payBtn.BackgroundColor3 = "TAP AGAIN TO PAY " .. money(info.price), Color3.fromRGB(230, 150, 20)
		else
			payBtn.Text, payBtn.BackgroundColor3 = "PAY " .. money(info.price), Color3.fromRGB(40, 160, 85)
		end
	end
end
local function pick(id)
	picked, payConfirm = id, 0
	showCar(cpPic, id)
	cpStatus.Text = ""
	refreshCashier()
end
local lastClass
for i, id in dealerCars do
	local info = Catalogue.ById[id]
	if info.class ~= lastClass then
		lastClass = info.class
		local n = 0
		for _, other in dealerCars do if Catalogue.ById[other].class == info.class then n += 1 end end
		local h = Instance.new("Frame")
		h.Name = "Header_" .. info.class
		h.LayoutOrder = i * 2 - 1
		h.Size = UDim2.new(1, -8, 0, 26)
		h.BackgroundTransparency = 1
		h.Parent = list
		local hb = label(h, { Position = UDim2.fromOffset(0, 3), Size = UDim2.fromOffset(34, 20), BackgroundTransparency = 0, BackgroundColor3 = CLASS_COL[info.class] or GREY, Text = info.class, TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBlack, TextSize = 13 })
		corner(hb, 6)
		label(h, { Position = UDim2.fromOffset(42, 3), Size = UDim2.new(1, -42, 0, 20), Text = (CLASS_TEXT[info.class] or "") .. "  ·  " .. n .. " cars", TextSize = 14, TextColor3 = Color3.fromRGB(190, 200, 220) })
		headers[info.class] = h
	end
	local f = Instance.new("TextButton")
	f.Text = ""
	f.LayoutOrder = i * 2
	f.Size = UDim2.new(1, -8, 0, 56)
	f.BackgroundColor3 = Color3.fromRGB(38, 44, 58)
	f.AutoButtonColor = true
	f.Parent = list
	corner(f, 8)
	-- (round 51, creator: "players should be able to see the pictures of each car") a small picture of the car,
	-- drawn only when its row scrolls into view (54 pictures at once would be slow on phones)
	local thumb = Instance.new("ViewportFrame")
	thumb.Position = UDim2.fromOffset(5, 4)
	thumb.Size = UDim2.fromOffset(80, 48)
	thumb.BackgroundColor3 = Color3.fromRGB(58, 66, 84)
	thumb.Ambient = Color3.fromRGB(150, 150, 160)
	thumb.LightDirection = Vector3.new(-0.6, -1, -0.4)
	thumb.Active = false
	thumb.Parent = f
	corner(thumb, 6)
	label(f, { Position = UDim2.fromOffset(94, 8), Size = UDim2.new(1, -214, 0, 20), Text = info.name, TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd })
	label(f, { Position = UDim2.fromOffset(94, 29), Size = UDim2.new(1, -214, 0, 16), Text = money(info.price), TextSize = 13, TextColor3 = GOLD })
	local s = label(f, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.new(0, 112, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 13, TextWrapped = true })
	rows[id] = { frame = f, state = s, thumb = thumb }
	f.Activated:Connect(function() pick(id) end)
end
local function loadThumbs()
	if not cp.Visible then return end
	local top, bottom = list.AbsolutePosition.Y - 80, list.AbsolutePosition.Y + list.AbsoluteSize.Y + 80
	for id, r in rows do
		if not r.thumbDone and r.frame.Visible then
			local y = r.frame.AbsolutePosition.Y
			if y + r.frame.AbsoluteSize.Y > top and y < bottom then
				r.thumbDone = true
				showCar(r.thumb, id)
			end
		end
	end
end
list:GetPropertyChangedSignal("CanvasPosition"):Connect(loadThumbs)
cp:GetPropertyChangedSignal("Visible"):Connect(function() task.delay(0.1, loadThumbs) end)
local function applyFilter()
	for k, c in chips do c.BackgroundColor3 = (k == classFilter) and Color3.fromRGB(255, 160, 20) or Color3.fromRGB(60, 66, 82) end
	for id, r in rows do r.frame.Visible = classFilter == "All" or Catalogue.ById[id].class == classFilter end
	for k, h in headers do h.Visible = classFilter == "All" or k == classFilter end
	list.CanvasPosition = Vector2.zero
	task.delay(0.1, loadThumbs)
end
for k, c in chips do c.Activated:Connect(function() classFilter = k; applyFilter() end) end
applyFilter()
payBtn.Activated:Connect(function()
	local info = picked and Catalogue.ById[picked]
	if not info then return end
	if Catalogue.owned(player:GetAttribute("OwnedCars"))[picked] or not canDrive(picked) then return end
	if (player:GetAttribute("Money") or 0) < info.price then return end
	if os.clock() > payConfirm then
		payConfirm = os.clock() + 4
		cpStatus.Text = "Pay " .. money(info.price) .. " for the " .. info.name .. "? Tap again."
		cpStatus.TextColor3 = GOLD
		refreshCashier()
		task.delay(4.1, function() if cp.Visible then refreshCashier() end end)
		return
	end
	payConfirm = 0
	local ok, text = call("Buy", picked)
	cpStatus.Text = text or ""
	cpStatus.TextColor3 = ok and Color3.fromRGB(110, 230, 130) or Color3.fromRGB(255, 140, 120)
	if ok and (order or player:GetAttribute("DealerOrder")) == picked then order = nil; player:SetAttribute("DealerOrder", nil) end
	refreshCashier()
end)
cpClose.Activated:Connect(function() cp.Visible = false end)
for _, a in { "Money", "OwnedCars", "Licences" } do
	player:GetAttributeChangedSignal(a):Connect(function() if cp.Visible then refreshCashier() end end)
end
openCashier = function()
	card.Visible = false
	cpStatus.Text = order and "" or "Tap a car to see the price."
	cpStatus.TextColor3 = Color3.fromRGB(190, 200, 220)
	order = order or player:GetAttribute("DealerOrder")
	if order then pick(order) elseif picked then pick(picked) else refreshCashier() end
	cp.Visible = true
end
-- (2026-11-17 streaming fix, creator: "i cant buy new cars") the cashier streams in long after this script starts
-- (spawn is ~700 studs away), so it was never hooked up and "Pay for a car" did nothing. Look it up when needed.
local function getCashierPoint()
	local cm = dealer and dealer:FindFirstChild("Cashier")
	return cm and cm:FindFirstChild("CashierPoint")
end
-- a "Pay here" marker over the cashier while you have a car picked out
do
	local bb = Instance.new("BillboardGui")
	bb.Name = "PayHereMarker"
	bb.Size = UDim2.fromOffset(150, 46)
	bb.StudsOffset = Vector3.new(0, 7, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 300
	bb.Enabled = false
	bb.Parent = gui
	task.spawn(function()
		while true do
			local p = getCashierPoint()
			if bb.Adornee ~= p then bb.Adornee = p end
			task.wait(2)
		end
	end)
	local t = label(bb, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.1, BackgroundColor3 = Color3.fromRGB(40, 160, 85), Text = "💳 Pay here ⬇", TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBlack, TextSize = 18 })
	corner(t, 10)
	player:GetAttributeChangedSignal("DealerOrder"):Connect(function() bb.Enabled = player:GetAttribute("DealerOrder") ~= nil end)
	player:GetAttributeChangedSignal("OwnedCars"):Connect(function()
		local o = order or player:GetAttribute("DealerOrder")
		if o and Catalogue.owned(player:GetAttribute("OwnedCars"))[o] then order = nil; player:SetAttribute("DealerOrder", nil) end
	end)
end

---------------------------------------------------------------- the garage (paint / tune / looks)
-- (2 Dec rebuild, creator: "the player can see their car while editing", "preview the mod ... instead of having to
-- purchase it each time", "once they purchase a mod, they should not need to purchase it again")
--   * the panel sits on the left; the camera turns to show your car on the right (drag to look round it);
--     the other buttons are hidden while the garage is open
--   * tapping anything shows it on your car straight away (server GaragePreview: nothing is paid or saved)
--   * one button at the bottom: BUY $x (first time), FIT (owned or free), FITTED (already on)
--   * closing the garage puts your saved look back (GarageEnd)
local HttpService = game:GetService("HttpService")
local Tuning = require(CarSystem:WaitForChild("Tuning"))
local CarLooks = require(CarSystem:WaitForChild("CarLooks"))
local GREEN = Color3.fromRGB(40, 150, 80)
local GREY = Color3.fromRGB(70, 74, 88)
local SOFT = Color3.fromRGB(190, 200, 220)
local BAD = Color3.fromRGB(255, 140, 120)
local GOOD = Color3.fromRGB(110, 230, 130)
local TOUCH_UI = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

local PW, PH = 380, 372
local pp = Instance.new("Frame")
pp.Name = "PaintPicker"
pp.Size = UDim2.fromOffset(PW, PH)
pp.BackgroundColor3 = DARK
pp.BackgroundTransparency = 0.06
pp.Visible = false
pp.Parent = gui
corner(pp, 14)
local st2 = Instance.new("UIStroke"); st2.Color = GOLD; st2.Transparency = 0.4; st2.Thickness = 2; st2.Parent = pp
do -- left side of the screen, as big as fits
	local sc = Instance.new("UIScale")
	sc.Parent = pp
	local function fit()
		local vs = screenArea()
		local k = math.clamp(math.min((vs.X * 0.5) / PW, (vs.Y - 12) / PH), 0.5, 1.15)
		sc.Scale = k
		pp.Position = UDim2.fromOffset(12, math.max(4, math.floor((vs.Y - PH * k) / 2)))
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
end
label(pp, { Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(100, 30), Font = Enum.Font.GothamBlack, TextSize = 20, TextColor3 = GOLD, Text = "GARAGE" })
local ppClose = button(pp, "X", GREY, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(34, 30) })
local tabPaint = button(pp, "🎨 Paint", GREY, { Position = UDim2.fromOffset(106, 10), Size = UDim2.fromOffset(72, 30), TextSize = 13 })
local tabPerf = button(pp, "⚙️ Tune", GREY, { Position = UDim2.fromOffset(182, 10), Size = UDim2.fromOffset(66, 30), TextSize = 13 })
local tabLooks = button(pp, "✨ Looks", GREY, { Position = UDim2.fromOffset(252, 10), Size = UDim2.fromOffset(72, 30), TextSize = 13 })
local carL = label(pp, { Position = UDim2.fromOffset(14, 44), Size = UDim2.new(1, -28, 0, 18), Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = SOFT, TextTruncate = Enum.TextTruncate.AtEnd })
local body = Instance.new("Frame")
body.BackgroundTransparency = 1
body.Position = UDim2.fromOffset(12, 66)
body.Size = UDim2.new(1, -24, 0, 230)
body.Parent = pp
local ppStatus = label(pp, { Position = UDim2.fromOffset(14, 302), Size = UDim2.new(1, -170, 0, 60), Font = Enum.Font.GothamMedium, TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Center, TextColor3 = SOFT })
local action = button(pp, "", GREEN, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12), Size = UDim2.fromOffset(146, 54), TextSize = 16, TextWrapped = true })

---------------------------------------------------------------- state
local function myCar()
	local f = workspace:FindFirstChild("PlayerCars")
	return f and f:FindFirstChild("PlayerCar_" .. player.Name)
end
local function carId()
	local car = myCar()
	if not car or car:GetAttribute("TestDrive") then return nil end
	return car:GetAttribute("PlayerCarId")
end
local function paints()
	local ok, t = pcall(function() return HttpService:JSONDecode(player:GetAttribute("CarPaints") or "{}") end)
	return (ok and type(t) == "table") and t or {}
end
local function tuneOf(id) return Tuning.clean(Tuning.decode(player:GetAttribute("CarTunes"))[id]) end
local function ownedOf(id) return CarLooks.owned(tuneOf(id), paints()[id]) end
-- what's on the car now (saved), for one kind
local function fitted(id, kind)
	if kind == "C" then return paints()[id] or "Factory" end
	local t = tuneOf(id)
	if CarLooks.TUNE_KEYS[kind] then return t[kind] end
	local v = CarLooks.of(t)[kind]
	if kind == "F" and v == 0 then v = 1 end
	return v
end

local sel = nil -- { kind =, value =, what = } the thing being looked at
local curTab = "Paint"
local busy = false
local refresh -- set further down

-- a quick sparkle round the car when something new is bought (your screen only)
local function celebrate(colour)
	local car = myCar()
	local ch = car and car.PrimaryPart
	if not ch then return end
	local at = Instance.new("Attachment")
	at.Position = Vector3.new(0, 1.5, 0)
	at.Parent = ch
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(colour or Color3.fromRGB(255, 210, 90), Color3.new(1, 1, 1))
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.6, 1.1)
	e.Speed = NumberRange.new(6, 12)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0
	e.Parent = at
	e:Emit(45)
	local snd = Instance.new("Sound")
	snd.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	snd.Volume = 0.5
	snd.Parent = at
	snd:Play()
	game:GetService("Debris"):AddItem(at, 2)
end

local function say(text, col)
	ppStatus.Text = text or ""
	ppStatus.TextColor3 = col or SOFT
end

-- the price / state of the selected thing, for the big button
local function selState()
	local id = carId()
	if not id or not sel then return nil end
	local k, v = sel.kind, sel.value
	local owned = ownedOf(id)
	if CarLooks.TUNE_KEYS[k] then
		local cur = fitted(id, k)
		local have = 0
		for l = 1, Tuning.MAX do if owned[k .. l] then have = l end end
		if v == cur then return { state = "fitted" } end
		if v <= have then return { state = "free", owned = v > 0 } end
		if v > have + 1 then return { state = "locked", why = "Buy level " .. (have + 1) .. " first." } end
		return { state = "buy", price = Tuning.price(id, v) }
	end
	local cur = fitted(id, k)
	if k == "P" then cur = CarLooks.of(tuneOf(id)).P end
	if v == cur then return { state = "fitted" } end
	local price, why = CarLooks.cost(player, k, v)
	if (type(v) == "number" and v > 0) or (type(v) == "string" and CarLooks.CUSTOM[k]) then why = why or CarLooks.cantFit(myCar(), k) end
	if why then return { state = "locked", why = why } end
	if owned[CarLooks.key(k, v)] then return { state = "free", owned = true } end
	if price <= 0 then return { state = "free" } end
	return { state = "buy", price = price }
end

local function refreshAction()
	local st = selState()
	action.Active, action.AutoButtonColor = true, true
	if not carId() then
		action.Text, action.BackgroundColor3 = "NO CAR", GREY
		action.Active, action.AutoButtonColor = false, false
	elseif not st then
		action.Text, action.BackgroundColor3 = "PICK ONE", GREY
		action.Active, action.AutoButtonColor = false, false
	elseif st.state == "fitted" then
		action.Text, action.BackgroundColor3 = "✓ FITTED", GREY
		action.Active, action.AutoButtonColor = false, false
	elseif st.state == "locked" then
		action.Text, action.BackgroundColor3 = "🔒 LOCKED", GREY
		action.Active, action.AutoButtonColor = false, false
	elseif st.state == "free" then
		action.Text = st.owned and "FIT\n(owned)" or "FIT\n(free)"
		action.BackgroundColor3 = GREEN
	else
		local cash = player:GetAttribute("Money") or 0
		if cash >= st.price then
			action.Text, action.BackgroundColor3 = "BUY\n" .. money(st.price), GREEN
		else
			action.Text, action.BackgroundColor3 = "NEED\n" .. money(st.price), Color3.fromRGB(120, 70, 70)
			action.Active, action.AutoButtonColor = false, false
		end
	end
end

-- pick something: show it on the car (looks + paint) and say what it costs
local function choose(kind, value, what)
	local id = carId()
	if not id then say("Drive your own car into the yellow bay first.", GOLD) return end
	sel = { kind = kind, value = value, what = what }
	refresh()
	local st = selState()
	local line = what
	if st then
		if st.state == "fitted" then line = what .. " is on your car."
		elseif st.state == "locked" then line = what .. ": " .. st.why
		elseif st.state == "free" then line = what .. (st.owned and " - you own this, fitting it is free." or " - free for you.")
		else line = what .. " - " .. money(st.price) .. ". Have a look, then press BUY." end
	end
	say(line, st and st.state == "locked" and GOLD or SOFT)
	if not CarLooks.TUNE_KEYS[kind] then
		task.spawn(function()
			local ok, text = call("GaragePreview", kind .. ":" .. tostring(value))
			if not ok and text and text ~= "" and sel and sel.kind == kind and sel.value == value then say(text, BAD) end
		end)
	end
end

action.Activated:Connect(function()
	if busy or not sel or not action.Active then return end
	local st = selState()
	if not st or st.state == "fitted" or st.state == "locked" then return end
	busy = true
	say("Fitting...", SOFT)
	local ok, text = call("GarageFit", sel.kind .. ":" .. tostring(sel.value))
	busy = false
	if ok and st.state == "buy" then celebrate() end
	say(text or "", ok and GOOD or BAD)
	refresh()
end)

---------------------------------------------------------------- Paint tab
local paintF = Instance.new("Frame")
paintF.BackgroundTransparency = 1
paintF.Size = UDim2.fromScale(1, 1)
paintF.Parent = body
local pgl = Instance.new("UIGridLayout"); pgl.CellSize = UDim2.fromOffset(52, 44); pgl.CellPadding = UDim2.fromOffset(7, 7); pgl.SortOrder = Enum.SortOrder.LayoutOrder; pgl.Parent = paintF
local cells = {} -- every option button: { b =, kind =, value =, stroke =, tag = }
local function cell(parent, order, kind, value, colour, text, what)
	local b = Instance.new("TextButton")
	b.Name = tostring(value)
	b.LayoutOrder = order
	b.BackgroundColor3 = colour
	b.Text = text or ""
	b.TextSize = 11
	b.Font = Enum.Font.GothamBold
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextStrokeTransparency = 0.3
	b.TextWrapped = true
	b.AutoButtonColor = true
	b.Parent = parent
	corner(b, 9)
	local stroke = Instance.new("UIStroke"); stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Color = Color3.new(1, 1, 1); stroke.Transparency = 0.6; stroke.Thickness = 2; stroke.Parent = b
	local tag = label(b, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 1), Size = UDim2.fromOffset(18, 14), TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.2 })
	local c = { b = b, kind = kind, value = value, stroke = stroke, tag = tag, what = what }
	table.insert(cells, c)
	b.Activated:Connect(function() choose(kind, value, what) end)
	return c
end
cell(paintF, 0, "C", "Factory", Color3.fromRGB(55, 60, 72), "Factory", "Factory paint")
for i, c in Paints.List do cell(paintF, i, "C", c.key, c.color, nil, c.key .. " paint") end

-- (4 Dec, creator: "players can get any colour for their car at the garage") the ANY COLOUR button opens a
-- colour picker: drag on the square for shade, on the bar for colour. The car shows it as you go.
-- (4 Dec, creator: "add the any colour stuff for basically every mod that has colour changes") the same picker
-- works for paint, rims, underglow, headlights and tyre smoke.
local anyCells = {} -- [kind] = that kind's ANY cell (its value is the colour's "#rrggbb", or "#custom")
local ANY_WHAT = { C = "Your own colour", R = "Own colour rims", U = "Own colour underglow", L = "Own colour headlights", M = "Own colour tyre smoke" }
local pickKind, pickFrom = "C", nil -- what the picker is choosing, and the frame it covers while open
local pickF = Instance.new("Frame")
pickF.Name = "ColourPicker"
pickF.BackgroundTransparency = 1
pickF.Size = UDim2.fromScale(1, 1)
pickF.Visible = false
pickF.Parent = body
local pH, pS, pV = 0, 1, 1
local svBox = Instance.new("ImageButton")
svBox.AutoButtonColor = false
svBox.Size = UDim2.fromOffset(170, 170)
svBox.BackgroundColor3 = Color3.new(1, 1, 1)
svBox.Parent = pickF
corner(svBox, 8)
local svHue = Instance.new("UIGradient") -- white -> the hue, left to right
svHue.Parent = svBox
local svDark = Instance.new("Frame") -- clear -> black, top to bottom
svDark.Size = UDim2.fromScale(1, 1)
svDark.BackgroundColor3 = Color3.new(0, 0, 0)
svDark.Active = false
svDark.Parent = svBox
corner(svDark, 8)
local dg = Instance.new("UIGradient"); dg.Rotation = 90
dg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
dg.Parent = svDark
local svDot = Instance.new("Frame")
svDot.AnchorPoint = Vector2.new(0.5, 0.5)
svDot.Size = UDim2.fromOffset(14, 14)
svDot.BackgroundTransparency = 1
svDot.Parent = svBox
corner(svDot, 7)
local sdS = Instance.new("UIStroke"); sdS.Color = Color3.new(1, 1, 1); sdS.Thickness = 2; sdS.Parent = svDot
local hueBar = Instance.new("ImageButton")
hueBar.AutoButtonColor = false
hueBar.Position = UDim2.fromOffset(180, 0)
hueBar.Size = UDim2.fromOffset(26, 170)
hueBar.BackgroundColor3 = Color3.new(1, 1, 1)
hueBar.Parent = pickF
corner(hueBar, 8)
do
	local ks = {}
	for i = 0, 6 do table.insert(ks, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6) % 1, 1, 1))) end
	local hg = Instance.new("UIGradient"); hg.Rotation = 90; hg.Color = ColorSequence.new(ks); hg.Parent = hueBar
end
local hueMark = Instance.new("Frame")
hueMark.AnchorPoint = Vector2.new(0.5, 0.5)
hueMark.Size = UDim2.new(1, 6, 0, 6)
hueMark.Position = UDim2.fromScale(0.5, 0)
hueMark.BackgroundColor3 = Color3.new(1, 1, 1)
hueMark.Parent = hueBar
corner(hueMark, 3)
local swatch = Instance.new("Frame")
swatch.Position = UDim2.fromOffset(216, 0)
swatch.Size = UDim2.new(1, -216, 0, 62)
swatch.Parent = pickF
corner(swatch, 10)
local swS = Instance.new("UIStroke"); swS.Color = Color3.new(1, 1, 1); swS.Transparency = 0.5; swS.Thickness = 2; swS.Parent = swatch
label(pickF, { Position = UDim2.fromOffset(216, 68), Size = UDim2.new(1, -216, 0, 50), Font = Enum.Font.GothamMedium, TextSize = 12, TextWrapped = true, TextColor3 = SOFT,
	Text = "Drag the square and the bar. Your car shows it." })
local pickBack = button(pickF, "◀ Back", GREY, { Position = UDim2.fromOffset(216, 128), Size = UDim2.new(1, -216, 0, 40), TextSize = 13 })

local function pickColour() return Color3.fromHSV(pH, pS, pV) end
local lastSent, sentAt = nil, 0
local function showPick(send)
	local col = pickColour()
	svHue.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHSV(pH, 1, 1))
	svDot.Position = UDim2.fromScale(pS, 1 - pV)
	hueMark.Position = UDim2.fromScale(0.5, pH)
	swatch.BackgroundColor3 = col
	local hex = Paints.hex(col)
	local ac = anyCells[pickKind]
	if ac then ac.value = hex; ac.b.BackgroundColor3 = col; ac.grad.Enabled = false end
	if send and hex ~= lastSent and (send == "now" or os.clock() - sentAt > 0.35) then
		lastSent, sentAt = hex, os.clock()
		choose(pickKind, hex, ANY_WHAT[pickKind])
	end
end
local dragging = nil -- "sv" | "hue"
local function dragTo(pos)
	if dragging == "sv" then
		local a, s = svBox.AbsolutePosition, svBox.AbsoluteSize
		pS = math.clamp((pos.X - a.X) / s.X, 0, 1)
		pV = 1 - math.clamp((pos.Y - a.Y) / s.Y, 0, 1)
	elseif dragging == "hue" then
		local a, s = hueBar.AbsolutePosition, hueBar.AbsoluteSize
		pH = math.clamp((pos.Y - a.Y) / s.Y, 0, 0.999)
	end
	showPick(true)
end
local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
svBox.InputBegan:Connect(function(i) if isPress(i) then dragging = "sv"; dragTo(i.Position) end end)
hueBar.InputBegan:Connect(function(i) if isPress(i) then dragging = "hue"; dragTo(i.Position) end end)
UserInputService.InputChanged:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then dragTo(i.Position) end
end)
UserInputService.InputEnded:Connect(function(i)
	if dragging and isPress(i) then dragging = nil; showPick("now") end
end)

local function openPicker(open, kind, from)
	if open then
		pickKind = kind or "C"
		pickFrom = from or paintF
	end
	pickF.Visible = open
	if pickFrom then pickFrom.Visible = not open end
	if open then
		local id = carId()
		local cur = id and fitted(id, pickKind)
		local start
		if pickKind == "C" then
			start = cur and Paints.ByKey[cur] and Paints.ByKey[cur].color
		else
			local e = cur and CarLooks.entry(pickKind, cur)
			start = e and e.c
		end
		local ac = anyCells[pickKind]
		start = start or (ac and ac.value ~= "#custom" and ac.b.BackgroundColor3) or Color3.fromRGB(200, 30, 30)
		pH, pS, pV = start:ToHSV()
		lastSent = nil
		showPick(false)
		local price = pickKind == "C" and Paints.PRICE or (CarLooks.PRICE[pickKind] or 0)
		say("Any colour you like: " .. (player:GetAttribute("VIP") and "free for VIP." or money(price) .. " once you've picked it."))
	end
end
pickBack.Activated:Connect(function() openPicker(false) end)

-- the ANY COLOUR cell (rainbow), last in a grid of colours
local function anyCell(parent, kind, order, from)
	local b = Instance.new("TextButton")
	b.Name = "AnyColour"
	b.LayoutOrder = order
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.Text = "ANY"
	b.TextSize = 11
	b.Font = Enum.Font.GothamBlack
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextStrokeTransparency = 0.2
	b.Parent = parent
	corner(b, 9)
	local ks = {}
	for i = 0, 6 do table.insert(ks, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6) % 1, 0.85, 1))) end
	local g = Instance.new("UIGradient"); g.Color = ColorSequence.new(ks); g.Parent = b
	local stroke = Instance.new("UIStroke"); stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Color = Color3.new(1, 1, 1); stroke.Transparency = 0.6; stroke.Thickness = 2; stroke.Parent = b
	local tag = label(b, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 1), Size = UDim2.fromOffset(18, 14), TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.2 })
	local c = { b = b, kind = kind, value = "#custom", stroke = stroke, tag = tag, what = ANY_WHAT[kind], grad = g, any = true }
	table.insert(cells, c)
	anyCells[kind] = c
	b.Activated:Connect(function() openPicker(true, kind, from) end)
	return c
end
anyCell(paintF, "C", #Paints.List + 1, paintF)

---------------------------------------------------------------- Tune tab
local perf = Instance.new("Frame")
perf.Name = "Performance"
perf.BackgroundTransparency = 1
perf.Size = UDim2.fromScale(1, 1)
perf.Parent = body
local WORD = { E = "Top speed", T = "Power", G = "Grip", B = "Braking" }
local function pct(x) return "+" .. math.floor((x - 1) * 100 + 0.5) .. "%" end
local function value(key, id, lv)
	if key == "E" then return tostring(math.floor(Tuning.numbers(id, { E = lv, T = 0, G = 0, B = 0 }).top + 0.5)) .. " km/h" end
	if lv <= 0 then return "+0%" end
	if key == "T" then return pct(Tuning.TURBO_POWER[lv]) end
	if key == "G" then return pct(Tuning.GRIP[lv] / Tuning.BASE_GRIP) end
	return pct(Tuning.BRAKE[lv])
end
local tuneRows = {}
for i, p in Tuning.PARTS do
	local r = Instance.new("Frame")
	r.BackgroundColor3 = Color3.fromRGB(34, 38, 50)
	r.Position = UDim2.fromOffset(0, (i - 1) * 57)
	r.Size = UDim2.new(1, 0, 0, 52)
	r.Parent = perf
	corner(r, 10)
	label(r, { Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(150, 20), TextSize = 14, Text = p.icon .. " " .. p.name })
	local what = label(r, { Position = UDim2.fromOffset(8, 26), Size = UDim2.fromOffset(150, 20), Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = SOFT, TextTruncate = Enum.TextTruncate.AtEnd })
	local btns = {}
	for lv = 0, Tuning.MAX do
		local c = cell(r, lv, p.key, lv, Color3.fromRGB(50, 54, 68), lv == 0 and "Stock" or tostring(lv), p.name .. (lv == 0 and " stock" or (" level " .. lv)))
		c.b.AnchorPoint = Vector2.new(1, 0.5)
		c.b.Size = UDim2.fromOffset(lv == 0 and 44 or 34, 36)
		c.b.TextSize = lv == 0 and 11 or 15
		local x = -6 - (Tuning.MAX - lv) * 38
		c.b.Position = UDim2.new(1, x, 0.5, 0)
		btns[lv] = c
	end
	tuneRows[p.key] = { what = what, btns = btns }
end

---------------------------------------------------------------- Looks tab
local looks = Instance.new("Frame")
looks.Name = "Looks"
looks.BackgroundTransparency = 1
looks.Size = UDim2.fromScale(1, 1)
looks.Parent = body
local KINDS = { { k = "R", t = "Rims" }, { k = "U", t = "Glow" }, { k = "X", t = "Spoiler" }, { k = "W", t = "Tint" }, { k = "P", t = "Plate" } }
-- (4 Dec) second row: paint finish, ride height, headlight colour, tyre smoke, exhaust, horn
-- (5 Dec) + exhaust sound (A); the pops/flames button is now called Pops
local KINDS2 = { { k = "N", t = "Finish" }, { k = "H", t = "Height" }, { k = "L", t = "Lights" }, { k = "M", t = "Smoke" }, { k = "A", t = "Sound" }, { k = "K", t = "Pops" }, { k = "Q", t = "Horn" } }
local kindBtns, curKind = {}, "R"
for i, kd in KINDS do
	local b = button(looks, kd.t, Color3.fromRGB(50, 54, 68), { Position = UDim2.fromOffset((i - 1) * 72, 0), Size = UDim2.fromOffset(66, 28), TextSize = 13 })
	kindBtns[kd.k] = b
end
for i, kd in KINDS2 do
	local b = button(looks, kd.t, Color3.fromRGB(50, 54, 68), { Position = UDim2.fromOffset((i - 1) * 51, 32), Size = UDim2.fromOffset(48, 28), TextSize = 11 })
	kindBtns[kd.k] = b
end
local OY = 66 -- options start below the two rows of buttons
local opts = {} -- [kind] = Frame of options
local function optFrame(k, y, h)
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Position = UDim2.fromOffset(0, y)
	f.Size = UDim2.new(1, 0, 0, h)
	f.Visible = false
	f.Parent = looks
	local g = Instance.new("UIGridLayout"); g.CellSize = UDim2.fromOffset(52, 40); g.CellPadding = UDim2.fromOffset(7, 7); g.SortOrder = Enum.SortOrder.LayoutOrder; g.Parent = f
	opts[k] = f
	return f
end
do
	local f = optFrame("R", OY, 160)
	cell(f, 0, "R", 0, GREY, "Stock", "Standard rims")
	for i, v in CarLooks.RIMS do cell(f, i, "R", i, v.c, v.vip and "👑" or nil, v.name .. " rims") end
	anyCell(f, "R", #CarLooks.RIMS + 1, looks)
	f = optFrame("U", OY, 96)
	-- (slimmer cells, so the colours + ANY stay in 2 rows above the glow effects)
	f:FindFirstChildOfClass("UIGridLayout").CellSize = UDim2.fromOffset(43, 40)
	f:FindFirstChildOfClass("UIGridLayout").CellPadding = UDim2.fromOffset(6, 7)
	local cn = cell(f, 0, "U", 0, GREY, "None", "No underglow")
	cn.b.TextSize = 10
	for i, v in CarLooks.GLOWS do cell(f, i, "U", i, v.c, nil, v.name .. " underglow") end
	anyCell(f, "U", #CarLooks.GLOWS + 1, looks)
	f = optFrame("F", OY + 100, 44)
	for i, fx in CarLooks.GLOW_FX do
		local c = cell(f, i, "F", i, Color3.fromRGB(50, 54, 68), fx.name, fx.name .. " glow")
		c.b.TextSize = 11
	end
	f:FindFirstChildOfClass("UIGridLayout").CellSize = UDim2.fromOffset(92, 36)
	f = optFrame("X", OY, 100)
	cell(f, 0, "X", 0, GREY, "None", "No spoiler")
	for i, v in CarLooks.WINGS do cell(f, i, "X", i, Color3.fromRGB(40, 44, 56), v.name, v.name .. " spoiler") end
	f:FindFirstChildOfClass("UIGridLayout").CellSize = UDim2.fromOffset(64, 44)
	f = optFrame("W", OY, 60)
	cell(f, 0, "W", 0, GREY, "Clear", "Clear windows")
	for i, v in CarLooks.TINTS do cell(f, i, "W", i, v.c, v.name, v.name .. " tint") end
	-- (4 Dec) the new mods
	local function named(k, list, std, word, colourOf, withAny)
		local fr = optFrame(k, OY, 100)
		fr:FindFirstChildOfClass("UIGridLayout").CellSize = UDim2.fromOffset(64, 40)
		local c0 = cell(fr, 0, k, 0, GREY, std, std .. " " .. word)
		c0.b.TextSize = 11
		for i, v in list do
			local c = cell(fr, i, k, i, colourOf and colourOf(v) or Color3.fromRGB(50, 54, 68), v.name .. (v.vip and " 👑" or ""), v.name .. " " .. word .. (v.about and (" (" .. v.about:lower() .. ")") or ""))
			c.b.TextSize = 11
		end
		if withAny then anyCell(fr, k, #list + 1, looks) end
		return fr
	end
	named("N", CarLooks.FINISHES, "Factory", "finish", function(v) return v.c end)
	named("H", CarLooks.HEIGHTS, "Stock", "ride height")
	named("L", CarLooks.HEADLIGHTS, "White", "headlights", function(v) return v.c end, true)
	named("M", CarLooks.SMOKES, "White", "tyre smoke", function(v) return v.c end, true)
	named("A", CarLooks.EXHAUST_SOUNDS, "Stock", "exhaust")
	named("K", CarLooks.EXHAUSTS, "Stock", "exhaust")
	named("Q", CarLooks.HORNS, "Stock", "horn")
end
-- (4 Dec) try-out buttons for the things you can't see standing still (your screen only)
local demoBtn = button(looks, "▶ Try it", Color3.fromRGB(60, 110, 180), { Position = UDim2.fromOffset(0, OY + 104), Size = UDim2.fromOffset(110, 34), TextSize = 13 })
demoBtn.Visible = false
local DEMO = { L = true, M = true, K = true, Q = true, A = true }
local demoBusy = false
demoBtn.Activated:Connect(function()
	if demoBusy then return end
	local car = myCar()
	local ch = car and car:FindFirstChild("Chassis")
	if not ch then return end
	demoBusy = true
	local k = curKind
	if k == "Q" then
		local horn = ch:FindFirstChild("Horn")
		if horn then horn:Play(); task.wait(0.9); horn:Stop() end
	elseif k == "A" then
		-- (5 Dec) a rev on your own screen: EngineSounds plays the RevDemo with this car's engine + exhaust
		car:SetAttribute("RevDemo", os.clock())
		task.wait(3.6)
		car:SetAttribute("RevDemo", nil)
	elseif k == "K" then
		local snd = CarSystem:FindFirstChild("BackfireSound")
		local ex = tonumber(car:GetAttribute("Exhaust")) or 0
		if ex == 0 then say("Pick Pops or Flames first, then Try it.", GOLD)
		else
			local pipes = {}
			for _, a in ch:GetChildren() do if a.Name == "_ExhaustAt" then table.insert(pipes, a) end end
			for n = 1, 3 do
				if snd then local s2 = snd:Clone(); s2.PlaybackSpeed = 0.9 + math.random() * 0.3; s2.Parent = pipes[1] or ch; s2:Play(); game:GetService("Debris"):AddItem(s2, 3) end
				if ex >= 2 then
					for _, a in pipes do
						local fl = a:FindFirstChild("ExhaustFlame"); if fl then fl:Emit(6) end
						local l = a:FindFirstChild("FlameLight"); if l then l.Brightness = 3; task.delay(0.07, function() l.Brightness = 0 end) end
					end
				end
				task.wait(0.18 + math.random() * 0.12)
			end
		end
	elseif k == "M" then
		local col = car:GetAttribute("SmokeColor")
		if typeof(col) ~= "Color3" then col = Color3.fromRGB(225, 225, 228) end
		for _, a in ch:GetChildren() do
			local e = a.Name == "_SmokeAt" and a:FindFirstChild("TyreSmoke")
			if e then e.Color = ColorSequence.new(col); for _ = 1, 6 do e:Emit(5) end end
		end
	elseif k == "L" then
		local lights = car:FindFirstChild("Lights")
		local back = {}
		if lights then
			for _, p in lights:GetChildren() do
				if p.Name:match("^Headlight_") then
					for _, c in p:GetChildren() do
						if c:IsA("BasePart") and c:GetAttribute("Role") and c:GetAttribute("Role") ~= "DRL" then
							local was = { c, c.Color, c.Material, c.Transparency }
							c.Material = Enum.Material.Neon
							c.Color = c:GetAttribute("OnColor") or c.Color
							if c:GetAttribute("OnTrans") ~= nil then c.Transparency = c:GetAttribute("OnTrans") end
							was[5] = c.Color -- what the demo put on (left alone if the real lights changed it since)
							table.insert(back, was)
						end
					end
				end
			end
		end
		task.wait(2.5)
		for _, b in back do
			if b[1].Parent and b[1].Color == b[5] and b[1].Material == Enum.Material.Neon then b[1].Color, b[1].Material, b[1].Transparency = b[2], b[3], b[4] end
		end
	end
	demoBusy = false
end)
-- plate: type it, Try shows it on the car; styles from the Season Pass underneath
local plateF = Instance.new("Frame")
plateF.BackgroundTransparency = 1
plateF.Position = UDim2.fromOffset(0, OY)
plateF.Size = UDim2.new(1, 0, 0, 160)
plateF.Visible = false
plateF.Parent = looks
opts.P = plateF
local plateBox = Instance.new("TextBox")
plateBox.Size = UDim2.fromOffset(150, 42)
plateBox.BackgroundColor3 = Color3.fromRGB(245, 245, 240)
plateBox.TextColor3 = Color3.fromRGB(20, 20, 25)
plateBox.Font = Enum.Font.GothamBlack
plateBox.TextSize = 20
plateBox.PlaceholderText = "ABC 123"
plateBox.ClearTextOnFocus = false
plateBox.Text = ""
plateBox.Parent = plateF
corner(plateBox, 8)
plateBox:GetPropertyChangedSignal("Text"):Connect(function()
	local c = plateBox.Text:upper():gsub("[^A-Z0-9 ]", ""):sub(1, CarLooks.PLATE_MAX)
	if c ~= plateBox.Text then plateBox.Text = c end
end)
local plateTry = button(plateF, "Try it", Color3.fromRGB(60, 110, 180), { Position = UDim2.fromOffset(158, 0), Size = UDim2.fromOffset(84, 42), TextSize = 14 })
local plateStd = button(plateF, "Standard", GREY, { Position = UDim2.fromOffset(248, 0), Size = UDim2.fromOffset(84, 42), TextSize = 13 })
plateTry.Activated:Connect(function()
	local t = CarLooks.cleanPlate(plateBox.Text)
	if t == "" then say("Type your plate first (up to 7 letters or numbers).", GOLD) return end
	choose("P", t, "Plate \"" .. t .. "\"")
end)
plateStd.Activated:Connect(function() choose("P", "", "Standard plate") end)
label(plateF, { Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 16), Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = SOFT, Text = "Plate styles (from the Season Pass):" })
local styleF = Instance.new("Frame")
styleF.BackgroundTransparency = 1
styleF.Position = UDim2.fromOffset(0, 70)
styleF.Size = UDim2.new(1, 0, 0, 100)
styleF.Parent = plateF
local sgl = Instance.new("UIGridLayout"); sgl.CellSize = UDim2.fromOffset(78, 38); sgl.CellPadding = UDim2.fromOffset(6, 6); sgl.SortOrder = Enum.SortOrder.LayoutOrder; sgl.Parent = styleF
do
	local c = cell(styleF, 0, "S", 0, Color3.fromRGB(245, 245, 240), "Standard", "Standard plate style")
	c.b.TextColor3 = Color3.fromRGB(20, 20, 25); c.b.TextStrokeTransparency = 1
	for i, st in CarLooks.PLATES do
		local c2 = cell(styleF, i, "S", i, st.bg, st.name, st.name .. " plate style")
		c2.b.TextColor3 = st.fg; c2.b.TextStrokeTransparency = 1
	end
end
local function setKind(k)
	curKind = k
	for kk, b in kindBtns do b.BackgroundColor3 = kk == k and Color3.fromRGB(200, 150, 40) or Color3.fromRGB(50, 54, 68) end
	for kk, f in opts do f.Visible = (kk == k) or (k == "U" and kk == "F") end
	demoBtn.Visible = DEMO[k] == true
	if k == "P" then
		local id = carId()
		plateBox.Text = id and CarLooks.of(tuneOf(id)).P or ""
	end
	refresh()
end
for k, b in kindBtns do
	b.Activated:Connect(function()
		if sel then sel = nil; task.spawn(call, "GarageEnd", "") end
		setKind(k)
		local tip = { R = "Rims: tap a colour to see it on your car.", U = "Underglow: pick a colour, then an effect.", X = "Spoilers are made to fit your car, in its paint colour.",
			W = "Window tint: tap one to see it.", P = "Type a plate and press Try it. Up to 7 letters or numbers.",
			N = "Paint finish: gloss, matte, metallic, pearl or chrome. Works with any colour.",
			H = "Ride height: lower or lift your car. It drives the same.",
			L = "Headlight colour: pick one, then Try it to see the lights.",
			M = "Tyre smoke colour for drifts and burnouts. Pick one, then Try it.",
			K = "Exhaust pops when you lift off the gas at high revs. Pick one, then Try it.",
			A = "Exhaust sound: pick one, then Try it to hear a rev.",
			Q = "Horn sound: pick one, then Try it." }
		say(tip[k])
	end)
end

---------------------------------------------------------------- show what's on, owned and picked
function refresh()
	local id = carId()
	local car = myCar()
	if not id then
		carL.Text = "Drive your own car into the yellow bay to change it."
	else
		local info = Catalogue.ById[id]
		carL.Text = (info and info.name or id) .. "  •  ✓ = you own it"
	end
	local owned = id and ownedOf(id) or {}
	local vip = player:GetAttribute("VIP") == true
	-- each ANY COLOUR button shows your own colour when it's the one on the car (or being tried)
	for kind, ac in anyCells do
		local cur = id and fitted(id, kind)
		local showing = (sel and sel.kind == kind and type(sel.value) == "string" and sel.value:sub(1, 1) == "#" and sel.value)
			or (type(cur) == "string" and cur:sub(1, 1) == "#" and cur) or nil
		local col
		if showing then
			if kind == "C" then col = Paints.ByKey[showing] and Paints.ByKey[showing].color
			else local e = CarLooks.entry(kind, showing); col = e and e.c end
		end
		if col then
			ac.value = showing
			ac.b.BackgroundColor3 = col
			ac.grad.Enabled = false
		else
			ac.value = "#custom"
			ac.b.BackgroundColor3 = Color3.new(1, 1, 1)
			ac.grad.Enabled = true
		end
	end
	for _, c in cells do
		local on = id and fitted(id, c.kind) == c.value
		local picked = sel and sel.kind == c.kind and sel.value == c.value
		local k = c.kind
		local isOwned = id and ((CarLooks.TUNE_KEYS[k] and c.value > 0 and owned[k .. c.value]) or (not CarLooks.TUNE_KEYS[k] and owned[CarLooks.key(k, c.value)]))
		local _, why = CarLooks.cost(player, k, c.value)
		if CarLooks.TUNE_KEYS[k] then why = nil end
		if c.any and c.value == "#custom" then why = nil end
		local real = (type(c.value) == "number" and c.value > 0) or c.any
		if real and car and k ~= "C" and not CarLooks.TUNE_KEYS[k] and CarLooks.cantFit(car, k) then why = "can't fit" end
		c.stroke.Color = picked and Color3.new(1, 1, 1) or (on and GOLD or Color3.new(1, 1, 1))
		c.stroke.Thickness = (picked or on) and 3 or 1.5
		c.stroke.Transparency = (picked or on) and 0 or 0.7
		local entry = not c.any and k ~= "C" and CarLooks.entry(k, c.value) or nil
		local paintEntry = k == "C" and not c.any and Paints.ByKey[c.value]
		-- (4 Dec, creator: "since you added the any colour option, get rid of those premium versions") VIP and
		-- Season Pass colours only show for players who already have them; ANY covers every colour now
		local special = k ~= "S" and ((entry and (entry.vip or entry.pass)) or (paintEntry and paintEntry.vip))
		if special then
			local have = on or isOwned or (entry and entry.pass and CarLooks.unlocked(player, k, entry))
			c.b.Visible = have and true or false
		end
		local tag = ""
		if on then tag = "★" elseif isOwned then tag = "✓" elseif why then tag = "🔒"
		elseif (entry and entry.vip) or (paintEntry and paintEntry.vip) then tag = vip and "👑" or "🔒" end
		c.tag.Text = tag
		c.tag.TextColor3 = on and GOLD or Color3.fromRGB(140, 255, 160)
		c.b.BackgroundTransparency = why and 0.45 or 0
	end
	-- tuning numbers
	if id then
		for key, r in tuneRows do
			local cur = fitted(id, key)
			local show = (sel and sel.kind == key) and sel.value or cur
			if show ~= cur then
				r.what.Text = WORD[key] .. " " .. value(key, id, cur) .. " → " .. value(key, id, show)
				if key == "E" and value(key, id, cur) == value(key, id, show) then r.what.Text = "Power " .. (cur > 0 and pct(Tuning.ENGINE_POWER[cur]) or "+0%") .. " → " .. (show > 0 and pct(Tuning.ENGINE_POWER[show]) or "+0%") end
			else
				r.what.Text = WORD[key] .. " " .. value(key, id, cur)
			end
			for lv, c in r.btns do
				local mine = lv == 0 or owned[key .. lv]
				c.b.BackgroundColor3 = lv == cur and Color3.fromRGB(200, 150, 40) or (mine and Color3.fromRGB(60, 90, 70) or Color3.fromRGB(50, 54, 68))
			end
		end
	end
	refreshAction()
end

local showTab
function showTab(name)
	if sel then sel = nil; task.spawn(call, "GarageEnd", "") end
	curTab = name
	paintF.Visible = name == "Paint"
	pickF.Visible = false
	perf.Visible = name == "Performance"
	looks.Visible = name == "Looks"
	local on = Color3.fromRGB(200, 150, 40)
	tabPaint.BackgroundColor3 = name == "Paint" and on or GREY
	tabPerf.BackgroundColor3 = name == "Performance" and on or GREY
	tabLooks.BackgroundColor3 = name == "Looks" and on or GREY
	if name == "Paint" then
		local vip = player:GetAttribute("VIP") == true
		say(vip and "VIP: every colour is free. Tap one to see it on your car." or ("Tap a colour to see it on your car. New colour " .. money(Paints.PRICE) .. ", colours you own are free."))
	elseif name == "Performance" then
		say("Buy levels one at a time. Levels you own can be switched any time for free.")
	else
		setKind(curKind)
		say("Tap anything to see it on your car first.")
	end
	refresh()
end
tabPaint.Activated:Connect(function() showTab("Paint") end)
tabPerf.Activated:Connect(function() showTab("Performance") end)
tabLooks.Activated:Connect(function() showTab("Looks") end)
for _, n in { "CarTunes", "CarPaints", "Money", "VIP", "PassUnlocks" } do
	player:GetAttributeChangedSignal(n):Connect(function() if pp.Visible then refresh() end end)
end

---------------------------------------------------------------- camera on the car + other buttons hidden
local camOn, savedCam, hidden = false, nil, {}
local faded = {} -- [part] = its LocalTransparencyModifier before it was faded
local yaw, pitch = math.rad(145), math.rad(16) -- front three-quarter view
local dragging, lastPos = false, nil
local function startCam()
	local car = myCar()
	local ps = workspace.Town:FindFirstChild("Dealership") and workspace.Town.Dealership:FindFirstChild("PaintShop")
	local zone = ps and ps:FindFirstChild("PaintZone")
	if not car or not car.PrimaryPart or (zone and (car.PrimaryPart.Position - zone.Position).Magnitude > 40) then return end
	local cam = workspace.CurrentCamera
	savedCam = { type = cam.CameraType, subject = cam.CameraSubject, fov = cam.FieldOfView }
	camOn = true
	yaw, pitch = math.rad(145), math.rad(16)
	RunService:BindToRenderStep("GarageCam", Enum.RenderPriority.Camera.Value + 5, function()
		local c = myCar()
		if not c or not c.PrimaryPart then return end
		local cf, size = c:GetBoundingBox()
		local centre = cf.Position
		local fwd = (c.PrimaryPart.CFrame.LookVector * Vector3.new(1, 0, 1))
		fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
		local vs = cam.ViewportSize
		local panelRight = (pp.AbsolutePosition.X + pp.AbsoluteSize.X) / math.max(vs.X, 1)
		local free = math.clamp(1 - panelRight, 0.3, 1)
		local vfov = math.rad(cam.FieldOfView)
		local tanH = math.tan(vfov / 2) * (vs.X / math.max(vs.Y, 1))
		-- the car seen from the side at an angle: use its diagonal, and leave a margin round it
		local r = math.sqrt(size.X ^ 2 + size.Z ^ 2) * 0.5 + 1.5
		local dist = math.max(r / (tanH * free * 0.62), (r * 0.8 + 2) / math.tan(vfov / 2), 14)
		local dir = (CFrame.Angles(0, yaw, 0) * CFrame.Angles(-pitch, 0, 0)):VectorToWorldSpace(Vector3.new(0, 0, 1))
		local base = CFrame.lookAt(centre, centre + fwd)
		local eye = centre + base:VectorToWorldSpace(dir) * dist
		local look = CFrame.lookAt(eye, centre)
		-- move the car into the space right of the panel
		local ndc = (panelRight + 1) / 2 * 2 - 1
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = look * CFrame.new(-ndc * dist * tanH, 0, 0)
		-- walls / posts between the camera and the car fade out (your screen only)
		local seen = {}
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		local skip = { c, player.Character }
		for _ = 1, 6 do
			rp.FilterDescendantsInstances = skip
			local hit = workspace:Raycast(cam.CFrame.Position, centre - cam.CFrame.Position, rp)
			if not hit or not hit.Instance:IsA("BasePart") then break end
			seen[hit.Instance] = true
			if not faded[hit.Instance] then faded[hit.Instance] = hit.Instance.LocalTransparencyModifier end
			hit.Instance.LocalTransparencyModifier = 0.85
			table.insert(skip, hit.Instance)
		end
		for p, was in faded do
			if not seen[p] then p.LocalTransparencyModifier = was; faded[p] = nil end
		end
	end)
	for _, g in player.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g ~= gui and g.Enabled and g.Name ~= "Chat" and g.Name ~= "BubbleChat" then
			g.Enabled = false
			table.insert(hidden, g)
		end
	end
	-- dealership screens other than the garage
	for _, o in gui:GetChildren() do
		if o ~= pp and o:IsA("GuiObject") and o.Visible then o.Visible = false; table.insert(hidden, o) end
	end
end
local function stopCam()
	if camOn then
		camOn = false
		RunService:UnbindFromRenderStep("GarageCam")
		for p, was in faded do if p.Parent then p.LocalTransparencyModifier = was end end
		table.clear(faded)
		local cam = workspace.CurrentCamera
		if savedCam then
			cam.CameraType = savedCam.type == Enum.CameraType.Scriptable and Enum.CameraType.Custom or savedCam.type
			if savedCam.subject and savedCam.subject.Parent then cam.CameraSubject = savedCam.subject end
			cam.FieldOfView = savedCam.fov
		end
	end
	for _, g in hidden do
		if g.Parent then
			if g:IsA("ScreenGui") then g.Enabled = true else g.Visible = true end
		end
	end
	table.clear(hidden)
	dragging = false
end
UserInputService.InputBegan:Connect(function(input, processed)
	if not camOn or processed then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		lastPos = input.Position
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if not camOn or not dragging then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		local d = input.Position - (lastPos or input.Position)
		lastPos = input.Position
		yaw -= d.X * 0.01
		pitch = math.clamp(pitch + d.Y * 0.006, math.rad(2), math.rad(55))
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
end)
local hint = label(gui, { Name = "GarageHint", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -12), Size = UDim2.fromOffset(240, 22), TextXAlignment = Enum.TextXAlignment.Right,
	Font = Enum.Font.GothamBold, TextSize = 14, TextStrokeTransparency = 0.4, Text = TOUCH_UI and "Drag to look round your car" or "Drag to look round your car", Visible = false })

local function openPaint()
	pp.Visible = true
	showTab(curTab or "Paint")
end
local wasOpen = false
pp:GetPropertyChangedSignal("Visible"):Connect(function()
	if pp.Visible and not wasOpen then
		wasOpen = true
		startCam()
		hint.Visible = camOn
	elseif not pp.Visible and wasOpen then
		wasOpen = false
		hint.Visible = false
		sel = nil
		task.spawn(call, "GarageEnd", "")
		stopCam()
	end
end)
ppClose.Activated:Connect(function() pp.Visible = false end)
-- every dealership prompt (cashier, paint kiosk, car stands), however late it streams in
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(pr)
	if not (dealer and pr:IsDescendantOf(dealer)) then return end
	if pr.Name == "CashierPrompt" then
		openCashier()
	elseif pr.Name == "PaintPrompt" then
		openPaint()
	elseif pr.Name == "ViewPrompt" then
		local a = pr.Parent
		while a and a ~= dealer and a:GetAttribute("CarId") == nil do a = a.Parent end
		local id = a and a:GetAttribute("CarId")
		if id then openCard(id) end
	end
end)

-- close the panels when you walk/drive away
task.spawn(function()
	while true do
		task.wait(1)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and (card.Visible or cp.Visible) and (root.Position - Vector3.new(730, 0, -1530)).Magnitude > 220 then
			card.Visible, cp.Visible = false, false
		end
		-- (24 Nov) the garage is far from the showroom, so it has its own check (it used to close after 1 second)
		local ps = workspace.Town:FindFirstChild("Dealership") and workspace.Town.Dealership:FindFirstChild("PaintShop")
		local zone = ps and ps:FindFirstChild("PaintZone")
		if root and pp.Visible and zone and (root.Position - zone.Position).Magnitude > 80 then pp.Visible = false end
		-- the cashier panel closes when you walk away from the counter
		local cpt = getCashierPoint()
		if root and cp.Visible and cpt and (root.Position - cpt.Position).Magnitude > 30 then cp.Visible = false end
	end
end)

-- (Studio tests: prompts can't be pressed from test tools, so setting this attribute opens a panel)
player:GetAttributeChangedSignal("OpenDealerCard"):Connect(function()
	local id = player:GetAttribute("OpenDealerCard")
	if id == "Paint" then openPaint() elseif id == "Tune" then openPaint(); showTab("Performance") elseif id == "Looks" then openPaint(); showTab("Looks") elseif id == "Cashier" then openCashier() elseif id then openCard(id) end
end)

---------------------------------------------------------------- test-drive timer
local timer = label(gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(220, 30), BackgroundTransparency = 0.2, BackgroundColor3 = Color3.fromRGB(40, 110, 200), TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBlack, TextSize = 16, Visible = false })
corner(timer, 10)
task.spawn(function()
	while true do
		task.wait(0.5)
		local ends = player:GetAttribute("TestDriveEnds")
		if ends and ends > os.time() then
			local left = ends - os.time()
			timer.Text = string.format("🚗 Test drive  %d:%02d", left // 60, left % 60)
			timer.Visible = true
		else
			timer.Visible = false
		end
	end
end)