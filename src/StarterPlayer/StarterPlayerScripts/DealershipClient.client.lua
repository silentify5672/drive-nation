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
gui.DisplayOrder = 7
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
local function fitPanel(panel, w, h)
	local sc = Instance.new("UIScale")
	sc.Parent = panel
	local function fit()
		local vs = workspace.CurrentCamera.ViewportSize
		local s = math.clamp(math.min((vs.X - 90) / w, (vs.Y - 70) / h), 0.45, 1)
		sc.Scale = s
		panel.Position = UDim2.fromOffset(72, math.max(10, math.floor((vs.Y - h * s) / 2)))
	end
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

---------------------------------------------------------------- the paint picker
local PW, PH = 420, 380
local pp = Instance.new("Frame")
pp.Name = "PaintPicker"
pp.Size = UDim2.fromOffset(PW, PH)
pp.BackgroundColor3 = DARK
pp.BackgroundTransparency = 0.04
pp.Visible = false
pp.Parent = gui
corner(pp, 14)
local st2 = Instance.new("UIStroke"); st2.Color = GOLD; st2.Transparency = 0.4; st2.Thickness = 2; st2.Parent = pp
fitPanel(pp, PW, PH)
-- (24 Nov) the paint shop became the garage: tabs Paint / Performance (tuning shop part 1)
label(pp, { Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(110, 30), Font = Enum.Font.GothamBlack, TextSize = 20, TextColor3 = GOLD, Text = "GARAGE" })
local ppClose = button(pp, "X", Color3.fromRGB(70, 74, 88), { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(36, 32) })
local costL = label(pp, { Position = UDim2.fromOffset(16, 42), Size = UDim2.new(1, -32, 0, 20), Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = Color3.fromRGB(190, 200, 220) })
local grid = Instance.new("Frame")
grid.BackgroundTransparency = 1
grid.Position = UDim2.fromOffset(16, 70)
grid.Size = UDim2.new(1, -32, 0, 250)
grid.Parent = pp
local gl = Instance.new("UIGridLayout"); gl.CellSize = UDim2.fromOffset(58, 52); gl.CellPadding = UDim2.fromOffset(6, 8); gl.SortOrder = Enum.SortOrder.LayoutOrder; gl.Parent = grid
local ppStatus = label(pp, { Position = UDim2.fromOffset(16, 330), Size = UDim2.new(1, -32, 0, 40), Font = Enum.Font.GothamMedium, TextSize = 14, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
local swatches = {}
for i, c in Paints.List do
	local b = Instance.new("TextButton")
	b.Name = c.key
	b.LayoutOrder = i
	b.BackgroundColor3 = c.color
	b.Text = ""
	b.AutoButtonColor = true
	b.Parent = grid
	corner(b, 10)
	local s = Instance.new("UIStroke"); s.Color = Color3.new(1, 1, 1); s.Transparency = 0.6; s.Thickness = 2; s.Parent = b
	local crown = label(b, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 18, Text = c.vip and "👑" or "" })
	swatches[c.key] = { b = b, c = c, crown = crown }
	b.Activated:Connect(function()
		if c.vip and player:GetAttribute("VIP") ~= true then
			ppStatus.Text = c.key .. " is a VIP colour. Get VIP in the Shop!"
			ppStatus.TextColor3 = GOLD
			return
		end
		ppStatus.Text = "Painting..."
		local ok, text = call("Paint", c.key)
		ppStatus.Text = text or ""
		ppStatus.TextColor3 = ok and Color3.fromRGB(110, 230, 130) or Color3.fromRGB(255, 140, 120)
	end)
end
local showTab, perf, refreshPerf, curTab -- (24 Nov) set up further down, used by openPaint
local function openPaint()
	local vip = player:GetAttribute("VIP") == true
	costL.Text = vip and "VIP: every paint job is free, plus 6 special colours 👑" or ("Each paint job: " .. money(Paints.PRICE) .. "   •   👑 = VIP colours")
	ppStatus.Text = "Park your car in the yellow bay, then pick a colour."
	ppStatus.TextColor3 = Color3.fromRGB(190, 200, 220)
	for _, s in swatches do s.b.BackgroundTransparency = (s.c.vip and not vip) and 0.45 or 0 end
	pp.Visible = true
	if showTab then showTab(curTab or "Paint") end
end
ppClose.Activated:Connect(function() pp.Visible = false end)

---------------------------------------------------------------- (24 Nov) Performance tab: engine, turbo, tyres, brakes
local Tuning = require(CarSystem:WaitForChild("Tuning"))
local tabPaint = button(pp, "🎨 Paint", Color3.fromRGB(70, 74, 88), { Position = UDim2.fromOffset(124, 12), Size = UDim2.fromOffset(78, 30), TextSize = 14 })
local tabPerf = button(pp, "⚙️ Tune", Color3.fromRGB(70, 74, 88), { Position = UDim2.fromOffset(206, 12), Size = UDim2.fromOffset(74, 30), TextSize = 14 })
local tabLooks = button(pp, "✨ Looks", Color3.fromRGB(70, 74, 88), { Position = UDim2.fromOffset(284, 12), Size = UDim2.fromOffset(78, 30), TextSize = 14 })
perf = Instance.new("Frame")
perf.Name = "Performance"
perf.BackgroundTransparency = 1
perf.Position = UDim2.fromOffset(16, 46)
perf.Size = UDim2.new(1, -32, 0, 282)
perf.Visible = false
perf.Parent = pp
local carL = label(perf, { Size = UDim2.new(1, 0, 0, 20), Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = Color3.fromRGB(190, 200, 220) })
local rows = {}
local armed -- the upgrade waiting for its second tap
local function myCar()
	local f = workspace:FindFirstChild("PlayerCars")
	return f and f:FindFirstChild("PlayerCar_" .. player.Name)
end
-- (25 Nov) a quick sparkle round the car when something is fitted (your screen only)
local function celebrate(colour)
	local car = myCar()
	local ch = car and car.PrimaryPart
	if not ch then return end
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(0, 1.5, 0)
	a.Parent = ch
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(colour or Color3.fromRGB(255, 210, 90), Color3.new(1, 1, 1))
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.6, 1.1)
	e.Speed = NumberRange.new(6, 12)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0
	e.Parent = a
	e:Emit(45)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	s.Volume = 0.5
	s.Parent = a
	s:Play()
	game:GetService("Debris"):AddItem(a, 2)
end
local function pct(x) return "+" .. math.floor((x - 1) * 100 + 0.5) .. "%" end
local WORD = { E = "Top speed", T = "Power", G = "Grip", B = "Braking" }
local function value(key, id, lv)
	-- what this level gives, in plain words
	if key == "E" then return tostring(math.floor(Tuning.numbers(id, { E = lv, T = 0, G = 0, B = 0 }).top + 0.5)) end
	if lv <= 0 then return "+0%" end
	if key == "T" then return pct(Tuning.TURBO_POWER[lv]) end
	if key == "G" then return pct(Tuning.GRIP[lv] / Tuning.BASE_GRIP) end
	return pct(Tuning.BRAKE[lv])
end
for i, p in Tuning.PARTS do
	local r = Instance.new("Frame")
	r.BackgroundColor3 = Color3.fromRGB(34, 38, 50)
	r.Position = UDim2.fromOffset(0, 26 + (i - 1) * 62)
	r.Size = UDim2.new(1, 0, 0, 56)
	r.Parent = perf
	corner(r, 10)
	label(r, { Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(150, 22), TextSize = 16, Text = p.icon .. " " .. p.name })
	local what = label(r, { Position = UDim2.fromOffset(10, 28), Size = UDim2.fromOffset(220, 22), Font = Enum.Font.GothamMedium, TextSize = 15, TextColor3 = Color3.fromRGB(170, 180, 200) })
	local pips = {}
	for k = 1, Tuning.MAX do
		local d = Instance.new("Frame")
		d.Size = UDim2.fromOffset(14, 8)
		d.Position = UDim2.fromOffset(150 + (k - 1) * 18, 11)
		d.BorderSizePixel = 0
		d.Parent = r
		corner(d, 3)
		pips[k] = d
	end
	local buy = button(r, "", Color3.fromRGB(40, 150, 80), { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(118, 40), TextSize = 14, TextWrapped = true })
	rows[p.key] = { what = what, pips = pips, buy = buy }
	buy.Activated:Connect(function()
		if armed ~= p.key then
			armed = p.key
			buy.Text = "TAP AGAIN"
			task.delay(3, function() if armed == p.key then armed = nil; refreshPerf() end end)
			return
		end
		armed = nil
		ppStatus.Text = "Fitting..."
		local ok, text = call("BuyTune", p.key)
		if ok then celebrate() end
		ppStatus.Text = text or ""
		ppStatus.TextColor3 = ok and Color3.fromRGB(110, 230, 130) or Color3.fromRGB(255, 140, 120)
		refreshPerf()
	end)
end
function refreshPerf()
	local car = myCar()
	local id = car and car:GetAttribute("PlayerCarId")
	if not id or car:GetAttribute("TestDrive") then
		carL.Text = "Drive your own car into the yellow bay to upgrade it."
		for _, r in rows do r.what.Text = ""; r.buy.Visible = false; for _, d in r.pips do d.BackgroundColor3 = Color3.fromRGB(70, 74, 88) end end
		return
	end
	local info = Catalogue.ById[id]
	carL.Text = (info and info.name or id) .. "  •  tap a button twice to buy"
	local t = Tuning.of(player, id)
	local cash = player:GetAttribute("Money") or 0
	for key, r in rows do
		local lv = t[key]
		for k, d in r.pips do d.BackgroundColor3 = k <= lv and GOLD or Color3.fromRGB(70, 74, 88) end
		r.buy.Visible = true
		if lv >= Tuning.MAX then
			r.what.Text = WORD[key] .. " " .. value(key, id, lv) .. (key == "E" and " km/h" or "")
			r.buy.Text = "MAXED"
			r.buy.BackgroundColor3 = Color3.fromRGB(70, 74, 88)
		else
			local price = Tuning.price(id, lv + 1)
			r.what.Text = WORD[key] .. " " .. value(key, id, lv) .. " → " .. value(key, id, lv + 1) .. (key == "E" and " km/h" or "")
			-- at the class speed limit the Engine only adds power, so say that
			if key == "E" and value(key, id, lv) == value(key, id, lv + 1) then
				r.what.Text = "Power " .. (lv > 0 and pct(Tuning.ENGINE_POWER[lv]) or "+0%") .. " → " .. pct(Tuning.ENGINE_POWER[lv + 1])
			end
			if armed == key then r.buy.Text = "TAP AGAIN"
			else r.buy.Text = (cash >= price and "BUY " or "NEED ") .. money(price) end
			r.buy.BackgroundColor3 = cash >= price and Color3.fromRGB(40, 150, 80) or Color3.fromRGB(110, 70, 70)
		end
	end
end
---------------------------------------------------------------- (24 Nov) Looks tab: rims, underglow, tint, plate (part 2)
local CarLooks = require(CarSystem:WaitForChild("CarLooks"))
local looks = Instance.new("Frame")
looks.Name = "Looks"
looks.BackgroundTransparency = 1
looks.Position = UDim2.fromOffset(16, 46)
looks.Size = UDim2.new(1, -32, 0, 282)
looks.Visible = false
looks.Parent = pp
local lookCarL = label(looks, { Size = UDim2.new(1, 0, 0, 20), Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = Color3.fromRGB(190, 200, 220) })
local KINDS = { { k = "R", t = "Rims" }, { k = "U", t = "Glow" }, { k = "X", t = "Spoiler" }, { k = "W", t = "Tint" }, { k = "P", t = "Plate" } }
local kindBtns, curKind, lookArmed = {}, "R", nil
local opts = Instance.new("Frame")
opts.BackgroundTransparency = 1
opts.Position = UDim2.fromOffset(0, 66)
opts.Size = UDim2.new(1, 0, 0, 210)
opts.Parent = looks
local ogl = Instance.new("UIGridLayout"); ogl.CellSize = UDim2.fromOffset(58, 48); ogl.CellPadding = UDim2.fromOffset(8, 8); ogl.SortOrder = Enum.SortOrder.LayoutOrder; ogl.Parent = opts
-- (25 Nov) glow effects: a small row under the glow colours (Steady is free, the others cost once per car)
local fxRow = Instance.new("Frame")
fxRow.BackgroundTransparency = 1
fxRow.Position = UDim2.fromOffset(0, 186)
fxRow.Size = UDim2.new(1, 0, 0, 40)
fxRow.Visible = false
fxRow.Parent = looks
local fxBtns = {}
local plateRow = Instance.new("Frame")
plateRow.BackgroundTransparency = 1
plateRow.Position = UDim2.fromOffset(0, 66)
plateRow.Size = UDim2.new(1, 0, 0, 100)
plateRow.Visible = false
plateRow.Parent = looks
local plateBox = Instance.new("TextBox")
plateBox.Size = UDim2.fromOffset(170, 44)
plateBox.BackgroundColor3 = Color3.fromRGB(245, 245, 240)
plateBox.TextColor3 = Color3.fromRGB(20, 20, 25)
plateBox.Font = Enum.Font.GothamBlack
plateBox.TextSize = 22
plateBox.PlaceholderText = "ABC 123"
plateBox.ClearTextOnFocus = false
plateBox.Text = ""
plateBox.Parent = plateRow
corner(plateBox, 8)
plateBox:GetPropertyChangedSignal("Text"):Connect(function()
	local c = plateBox.Text:upper():gsub("[^A-Z0-9 ]", ""):sub(1, CarLooks.PLATE_MAX)
	if c ~= plateBox.Text then plateBox.Text = c end
end)
local plateSet = button(plateRow, "SET " .. money(CarLooks.PRICE.P), Color3.fromRGB(40, 150, 80), { Position = UDim2.fromOffset(180, 0), Size = UDim2.fromOffset(110, 44), TextSize = 14 })
local plateStd = button(plateRow, "Standard", Color3.fromRGB(70, 74, 88), { Position = UDim2.fromOffset(296, 0), Size = UDim2.fromOffset(92, 44), TextSize = 14 })
local refreshLooks
local function lookBuy(kind, value, what)
	local key = kind .. ":" .. tostring(value)
	local cur = myCar() and CarLooks.of(Tuning.of(player, myCar():GetAttribute("PlayerCarId") or ""))[kind]
	local entry = (kind == "R" and CarLooks.RIMS[value]) or (kind == "U" and CarLooks.GLOWS[value]) or (kind == "S" and CarLooks.PLATES[value]) or nil
	if kind == "F" and (not cur or (CarLooks.of(Tuning.of(player, myCar():GetAttribute("PlayerCarId") or "")).U == 0)) then
		ppStatus.Text = "Pick a glow colour first."
		ppStatus.TextColor3 = GOLD
		return
	end
	if entry and entry.pass and not CarLooks.unlocked(player, kind, entry) then
		ppStatus.Text = what .. ": unlock it in the Season Pass (Challenges button)."
		ppStatus.TextColor3 = GOLD
		return
	end
	local free = value == 0 or value == "" or (entry ~= nil and entry.pass ~= nil) or (kind == "F" and value == 1)
	if lookArmed ~= key and not free then
		lookArmed = key
		ppStatus.Text = what .. " - " .. money(CarLooks.price(kind, value)) .. ". Tap again to buy."
		ppStatus.TextColor3 = GOLD
		task.delay(3, function() if lookArmed == key then lookArmed = nil end end)
		return
	end
	lookArmed = nil
	ppStatus.Text = "Fitting..."
	local ok, text = call("BuyLook", key)
	if ok then celebrate(entry and entry.c or nil) end
	ppStatus.Text = text or ""
	ppStatus.TextColor3 = ok and Color3.fromRGB(110, 230, 130) or Color3.fromRGB(255, 140, 120)
	refreshLooks()
end
plateSet.Activated:Connect(function()
	if plateBox.Text:gsub("%s", "") == "" then ppStatus.Text = "Type your plate first (up to 7 letters or numbers)."; ppStatus.TextColor3 = GOLD return end
	lookBuy("P", plateBox.Text, "Plate \"" .. plateBox.Text .. "\"")
end)
plateStd.Activated:Connect(function() lookBuy("P", "", "Standard plate") end)
-- (24 Nov) plate styles from the Season Pass: a row of small plates under the text box
local styleBtns = {}
for i = 0, #CarLooks.PLATES do
	local st = CarLooks.PLATES[i]
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromOffset(i * 78, 54)
	b.Size = UDim2.fromOffset(72, 40)
	b.BackgroundColor3 = st and st.bg or Color3.fromRGB(245, 245, 240)
	b.TextColor3 = st and st.fg or Color3.fromRGB(20, 20, 25)
	b.Font = Enum.Font.GothamBlack
	b.TextSize = 12
	b.TextWrapped = true
	b.Text = st and st.name or "Standard"
	b.Parent = plateRow
	corner(b, 8)
	local s = Instance.new("UIStroke"); s.Name = "Pick"; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Color = Color3.new(1, 1, 1); s.Transparency = 0.6; s.Thickness = 2; s.Parent = b
	styleBtns[i] = b
	b.Activated:Connect(function() lookBuy("S", i, (st and st.name or "Standard") .. " plate style") end)
end
local function setKind(k)
	curKind = k
	lookArmed = nil
	for kk, b in kindBtns do b.BackgroundColor3 = kk == k and Color3.fromRGB(200, 150, 40) or Color3.fromRGB(50, 54, 68) end
	for _, c in opts:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	opts.Visible = k ~= "P"
	plateRow.Visible = k == "P"
	fxRow.Visible = k == "U"
	local vip = player:GetAttribute("VIP") == true
	local list
	if k == "R" then list = CarLooks.RIMS elseif k == "U" then list = CarLooks.GLOWS elseif k == "W" then list = CarLooks.TINTS elseif k == "X" then list = CarLooks.WINGS end
	if list then
		local function opt(i, text, col, what)
			local b = Instance.new("TextButton")
			b.Name = tostring(i)
			b.LayoutOrder = i
			b.BackgroundColor3 = col
			b.Text = text
			b.TextSize = 12
			b.Font = Enum.Font.GothamBold
			b.TextColor3 = Color3.new(1, 1, 1)
			b.TextStrokeTransparency = 0.4
			b.TextWrapped = true
			b.Parent = opts
			corner(b, 10)
			local s = Instance.new("UIStroke"); s.Name = "Pick"; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Color = Color3.new(1, 1, 1); s.Transparency = 0.6; s.Thickness = 2; s.Parent = b
			b.Activated:Connect(function() lookBuy(k, i, what) end)
		end
		opt(0, (k == "U" or k == "X") and "None" or "Standard", Color3.fromRGB(70, 74, 88), k == "X" and "No spoiler" or "Standard")
		for i, v in list do
			if k == "X" then
				opt(i, v.name .. "\n$" .. (v.price >= 1000 and (string.format("%g", v.price / 1000) .. "k") or v.price), Color3.fromRGB(40, 44, 56), v.name .. " spoiler")
			elseif k == "W" then
				opt(i, v.name, v.c, v.name .. " tint")
			else
				local locked = v.pass and not CarLooks.unlocked(player, k, v)
				opt(i, (v.vip and "👑" or v.pass and (locked and "🔒" or "🎟️") or ""), v.c, v.name .. (k == "R" and " rims" or " underglow") .. (v.vip and (vip and " (VIP: free)" or " (VIP only)") or v.pass and " (Season Pass)" or ""))
			end
		end
	end
	local tip = { R = "Rims " .. money(CarLooks.PRICE.R) .. ". Tap a colour twice to buy.", U = "Underglow " .. money(CarLooks.PRICE.U) .. ". Made to fit your car.",
		X = "Spoilers are made to fit your car and use its paint colour.", W = "Window tint " .. money(CarLooks.PRICE.W) .. ".", P = "Up to 7 letters or numbers. Styles come from the Season Pass." }
	ppStatus.Text = tip[k]
	ppStatus.TextColor3 = Color3.fromRGB(190, 200, 220)
	refreshLooks()
end
for i, fx in CarLooks.GLOW_FX do
	local b = button(fxRow, fx.name, Color3.fromRGB(50, 54, 68), { Position = UDim2.fromOffset((i - 1) * 104, 0), Size = UDim2.fromOffset(98, 34), TextSize = 13 })
	local s = Instance.new("UIStroke"); s.Name = "Pick"; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Color = Color3.new(1, 1, 1); s.Transparency = 0.6; s.Thickness = 2; s.Parent = b
	fxBtns[i] = b
	b.Activated:Connect(function() lookBuy("F", i, fx.name .. " glow") end)
end
local fxNote = label(fxRow, { Position = UDim2.fromOffset(316, 0), Size = UDim2.fromOffset(72, 34), Font = Enum.Font.GothamMedium, TextSize = 11, TextWrapped = true, Text = "Effects " .. money(CarLooks.PRICE.F), TextColor3 = Color3.fromRGB(190, 200, 220) })
for i, kd in KINDS do
	local b = button(looks, kd.t, Color3.fromRGB(50, 54, 68), { Position = UDim2.fromOffset((i - 1) * 79, 24), Size = UDim2.fromOffset(73, 34), TextSize = 14 })
	kindBtns[kd.k] = b
	b.Activated:Connect(function() setKind(kd.k) end)
end
function refreshLooks()
	local car = myCar()
	local id = car and car:GetAttribute("PlayerCarId")
	if not id or car:GetAttribute("TestDrive") then
		lookCarL.Text = "Drive your own car into the yellow bay to change it."
		return
	end
	local info = Catalogue.ById[id]
	local now = CarLooks.of(Tuning.of(player, id))
	lookCarL.Text = (info and info.name or id) .. ((curKind == "R" and #CarLooks.rims(car) == 0) and "  •  rims can't be changed on this car" or "")
	for _, b in opts:GetChildren() do
		local s = b:IsA("TextButton") and b:FindFirstChild("Pick")
		if s then
			local on = tonumber(b.Name) == now[curKind]
			s.Color = on and GOLD or Color3.new(1, 1, 1)
			s.Transparency = on and 0 or 0.6
			s.Thickness = on and 3 or 2
		end
	end
	if curKind == "P" and plateBox.Text == "" then plateBox.Text = now.P end
	for i, b in fxBtns do
		local s = b:FindFirstChild("Pick")
		local on = now.U > 0 and (now.F == i or (i == 1 and now.F == 0))
		b.BackgroundTransparency = now.U == 0 and 0.5 or 0
		if s then
			s.Color = on and GOLD or Color3.new(1, 1, 1)
			s.Transparency = on and 0 or 0.6
			s.Thickness = on and 3 or 2
		end
	end
	for i, b in styleBtns do
		local st = CarLooks.PLATES[i]
		local locked = st and not CarLooks.unlocked(player, "S", st)
		b.Text = (st and st.name or "Standard") .. (locked and " 🔒" or "")
		b.BackgroundTransparency = locked and 0.5 or 0
		local s = b:FindFirstChild("Pick")
		local on = now.S == i
		s.Color = on and GOLD or Color3.new(1, 1, 1)
		s.Transparency = on and 0 or 0.6
		s.Thickness = on and 3 or 2
	end
end
function showTab(name)
	curTab = name
	local paintOn, perfOn, looksOn = name == "Paint", name == "Performance", name == "Looks"
	grid.Visible, costL.Visible = paintOn, paintOn
	perf.Visible = perfOn
	looks.Visible = looksOn
	local on, off = Color3.fromRGB(200, 150, 40), Color3.fromRGB(70, 74, 88)
	tabPaint.BackgroundColor3 = paintOn and on or off
	tabPerf.BackgroundColor3 = perfOn and on or off
	tabLooks.BackgroundColor3 = looksOn and on or off
	ppStatus.TextColor3 = Color3.fromRGB(190, 200, 220)
	if paintOn then
		ppStatus.Text = "Park your car in the yellow bay, then pick a colour."
	elseif perfOn then
		ppStatus.Text = "Upgrades are saved for this car and work every time you drive it."
		refreshPerf()
	else
		setKind(curKind)
	end
end
tabPaint.Activated:Connect(function() showTab("Paint") end)
tabPerf.Activated:Connect(function() showTab("Performance") end)
tabLooks.Activated:Connect(function() showTab("Looks") end)
player:GetAttributeChangedSignal("CarTunes"):Connect(function() if perf.Visible then refreshPerf() end if looks.Visible then refreshLooks() end end)
player:GetAttributeChangedSignal("Money"):Connect(function() if perf.Visible then refreshPerf() end end)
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