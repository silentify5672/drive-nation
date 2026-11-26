-- PlayerCarClient: the driving centre car lot (your own prompt + board text) and the My Cars button.
-- Prompts and boards are changed only on this screen, so every player sees their own progress.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local CarSystem = ReplicatedStorage:WaitForChild("CarSystem")
local Catalogue = require(CarSystem:WaitForChild("CarCatalogue"))
local remote = CarSystem:WaitForChild("PlayerCars")
local msgEvent = CarSystem:WaitForChild("PlayerCarsMessage")
local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

---------------------------------------------------------------- screen
local gui = Instance.new("ScreenGui")
gui.Name = "MyCarsGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(o, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = o end
local function stroke(o, t) local s = Instance.new("UIStroke"); s.Color = Color3.new(1, 1, 1); s.Transparency = t or 0.5; s.Thickness = 2; s.Parent = o; return s end

-- the toast (short messages)
local toast = Instance.new("TextLabel")
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 70)
toast.Size = UDim2.fromOffset(420, 44)
toast.BackgroundColor3 = Color3.fromRGB(20, 24, 32)
toast.BackgroundTransparency = 0.15
toast.TextColor3 = Color3.new(1, 1, 1)
toast.Font = Enum.Font.GothamBold
toast.TextSize = touch and 20 or 18
toast.TextWrapped = true
toast.Visible = false
toast.ZIndex = 40 -- (above the open My Cars panel)
toast.Parent = gui
corner(toast, 12)
local toastId = 0
local function showToast(text)
	if touch or workspace:GetAttribute("ForceTouchUI") == true then
		-- phones (19 Nov): the thin line at the top (TownLifeClient)
		local lt = player.PlayerGui:FindFirstChild("LocalToast")
		if lt then lt:Fire({ icon = "🚗", title = "", text = text, time = 3.5 }) return end
	end
	toastId += 1
	local my = toastId
	toast.Text = text
	toast.Visible = true
	task.delay(3.5, function() if toastId == my then toast.Visible = false end end)
end
msgEvent.OnClientEvent:Connect(showToast)

-- the My Cars button (left side, under the View button)
local btn = Instance.new("TextButton")
btn.Name = "MyCarsButton"
btn.Position = UDim2.fromOffset(12, 142)
btn.Size = UDim2.fromOffset(52, 52)
btn.BackgroundColor3 = Color3.fromRGB(20, 24, 32)
btn.BackgroundTransparency = 0.35
btn.Text = "🚗"
btn.TextScaled = true
btn.TextColor3 = Color3.new(1, 1, 1)
btn.Font = Enum.Font.GothamBold
btn.Parent = gui
corner(btn, 12)
stroke(btn)
local pad = Instance.new("UIPadding")
for _, k in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do pad[k] = UDim.new(0, 8) end
pad.Parent = btn
local hint = Instance.new("TextLabel")
hint.BackgroundTransparency = 1
hint.Position = UDim2.new(1, 6, 0.5, -9)
hint.Size = UDim2.fromOffset(80, 18)
hint.TextXAlignment = Enum.TextXAlignment.Left
hint.Font = Enum.Font.GothamBold
hint.TextSize = 14
hint.TextColor3 = Color3.new(1, 1, 1)
hint.TextStrokeTransparency = 0.5
hint.Text = "My Cars"
hint.Parent = btn

-- the garage panel (creator 2026-11-14: "its picture beside it ... choosing the cars should be much easier and clearer")
-- A card for every car with a 3D picture, its class (colour-coded), and one big button. "All cars" also shows
-- the ones you don't have yet and how to get them. Left side of the screen (scaled down on small screens).
local CLASS_COL = {
	C1 = Color3.fromRGB(70, 190, 110), C2 = Color3.fromRGB(70, 140, 240),
	C3 = Color3.fromRGB(170, 95, 235), C4 = Color3.fromRGB(240, 180, 40),
}
local DARK = Color3.fromRGB(20, 24, 32)
local CARD = Color3.fromRGB(34, 40, 54)
local previews = ReplicatedStorage:WaitForChild("CarPreviews", 30) -- stand-ins with the stats (pictures: PreviewLoader)
local PreviewLoader = require(ReplicatedStorage:WaitForChild("CarPreviewLoader"))

local PW, PH = 556, 452
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Position = UDim2.fromOffset(72, 80)
panel.Size = UDim2.fromOffset(PW, PH)
panel.BackgroundColor3 = DARK
panel.BackgroundTransparency = 0.04
panel.Visible = false
panel.Parent = gui
corner(panel, 14)
stroke(panel, 0.7)
local scale = Instance.new("UIScale")
scale.Parent = panel
local function fit()
	local vs = workspace.CurrentCamera.ViewportSize
	local s = math.clamp(math.min((vs.X - 90) / PW, (vs.Y - 70) / PH), 0.45, 1)
	scale.Scale = s
	panel.Position = UDim2.fromOffset(72, math.max(10, math.floor((vs.Y - PH * s) / 2)))
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()
-- (22 Nov) while open, the panel sits above the level card and cash pill (same layer before, so they could cover it)
panel:GetPropertyChangedSignal("Visible"):Connect(function() gui.DisplayOrder = panel.Visible and 9 or 6 end)

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(16, 10)
title.Size = UDim2.new(1, -70, 0, 30)
title.Font = Enum.Font.GothamBlack
title.TextSize = 24
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(255, 205, 40)
title.Text = "🚗  MY CARS"
title.Parent = panel
local closeBtn = Instance.new("TextButton")
closeBtn.Name = "Close"
closeBtn.AnchorPoint = Vector2.new(1, 0)
closeBtn.Position = UDim2.new(1, -10, 0, 10)
closeBtn.Size = UDim2.fromOffset(40, 34)
closeBtn.BackgroundColor3 = Color3.fromRGB(70, 74, 88)
closeBtn.Text = "X"
closeBtn.Font = Enum.Font.GothamBlack
closeBtn.TextSize = 20
closeBtn.TextColor3 = Color3.new(1, 1, 1)
closeBtn.Parent = panel
corner(closeBtn, 8)

-- tabs: the cars you have / every car in the game
local tab = "Mine"
local tabs = {}
local function tabButton(name, text, x)
	local b = Instance.new("TextButton")
	b.Name = "Tab" .. name
	b.Position = UDim2.fromOffset(x, 48)
	b.Size = UDim2.fromOffset(130, 30)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 15
	b.Text = text
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Parent = panel
	corner(b, 15)
	tabs[name] = b
	return b
end
tabButton("Mine", "My cars", 16)
tabButton("All", "All cars", 154)
local hintLbl = Instance.new("TextLabel")
hintLbl.BackgroundTransparency = 1
hintLbl.Position = UDim2.fromOffset(296, 48)
hintLbl.Size = UDim2.new(1, -310, 0, 30)
hintLbl.Font = Enum.Font.Gotham
hintLbl.TextSize = 13
hintLbl.TextWrapped = true
hintLbl.TextXAlignment = Enum.TextXAlignment.Right
hintLbl.TextColor3 = Color3.fromRGB(190, 200, 220)
hintLbl.Text = "Tap DRIVE and your car comes to you."
hintLbl.Parent = panel

-- (22 Nov) the car shop: class chips and a sort switch on the "All cars" tab
local classFilter, sortBy = "All", "Price"
local filterBar = Instance.new("Frame")
filterBar.BackgroundTransparency = 1
filterBar.AnchorPoint = Vector2.new(1, 0)
filterBar.Position = UDim2.new(1, -14, 0, 48)
filterBar.Size = UDim2.fromOffset(250, 30)
filterBar.Visible = false
filterBar.Parent = panel
local fl = Instance.new("UIListLayout")
fl.FillDirection = Enum.FillDirection.Horizontal
fl.HorizontalAlignment = Enum.HorizontalAlignment.Right
fl.Padding = UDim.new(0, 4)
fl.SortOrder = Enum.SortOrder.LayoutOrder
fl.Parent = filterBar
local chips = {}
local refreshList -- (set below)
for i, c in { "All", "C1", "C2", "C3", "C4" } do
	local b = Instance.new("TextButton")
	b.Name = "Chip" .. c
	b.LayoutOrder = i
	b.Size = UDim2.fromOffset(c == "All" and 38 or 34, 30)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.Text = c
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Parent = filterBar
	corner(b, 15)
	chips[c] = b
	b.Activated:Connect(function() classFilter = c; if refreshList then refreshList(true) end end)
end
local sortBtn = Instance.new("TextButton")
sortBtn.Name = "Sort"
sortBtn.LayoutOrder = 9
sortBtn.Size = UDim2.fromOffset(62, 30)
sortBtn.Font = Enum.Font.GothamBold
sortBtn.TextSize = 12
sortBtn.TextColor3 = Color3.new(1, 1, 1)
sortBtn.BackgroundColor3 = Color3.fromRGB(60, 66, 82)
sortBtn.Parent = filterBar
corner(sortBtn, 15)
sortBtn.Activated:Connect(function() sortBy = sortBy == "Price" and "Speed" or "Price"; if refreshList then refreshList(true) end end)

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.BackgroundTransparency = 1
list.Position = UDim2.fromOffset(12, 88)
list.Size = UDim2.new(1, -20, 1, -146)
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollBarThickness = 7
list.ScrollBarImageColor3 = Color3.fromRGB(255, 205, 40)
list.BorderSizePixel = 0
list.Parent = panel
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.fromOffset(258, 190)
grid.CellPadding = UDim2.fromOffset(10, 10)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = list

local putAway = Instance.new("TextButton")
putAway.AnchorPoint = Vector2.new(0, 1)
putAway.Position = UDim2.new(0, 14, 1, -12)
putAway.Size = UDim2.new(1, -28, 0, 40)
putAway.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
putAway.TextColor3 = Color3.new(1, 1, 1)
putAway.Font = Enum.Font.GothamBold
putAway.TextSize = 17
putAway.Text = "Put my car away"
putAway.Parent = panel
corner(putAway, 10)

local function call(action, id)
	local ok, a, b = pcall(function() return remote:InvokeServer(action, id) end)
	if not ok then return false, "Try again in a moment." end
	return a, b
end

local function money(n)
	local s = tostring(math.floor(n))
	repeat local k; s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
	return "$" .. s
end

-- a 3D picture of the car (front three-quarter view)
-- (22 Nov, creator: "some of them are tilted upwards or facing the opposite way. please standardise them all")
-- every picture model carries ViewCFrame: the real car's forward / up, measured from the car itself, so every car
-- is seen from exactly the same angle, upright, nose to the right.
local function framePicture(vpf, m, src)
	m.WorldPivot = src:GetPivot() * (src:GetAttribute("ViewCFrame") or CFrame.new())
	local cf, size = m:GetBoundingBox()
	local cam = vpf.CurrentCamera or Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = vpf
	vpf.CurrentCamera = cam
	local len = math.max(size.Z, size.X * 1.6)
	local dist = len * 1.32 + 3
	local dir = (cf.LookVector * 0.75 + cf.RightVector * 0.85 + cf.UpVector * 0.42).Unit
	cam.CFrame = CFrame.lookAt(cf.Position + dir * dist, cf.Position - cf.UpVector * size.Y * 0.08)
end
local function picture(parent, id, height)
	local vpf = Instance.new("ViewportFrame")
	vpf.Size = UDim2.new(1, 0, 0, height or 108)
	vpf.BackgroundColor3 = Color3.fromRGB(58, 66, 84)
	vpf.Ambient = Color3.fromRGB(150, 150, 160)
	vpf.LightColor = Color3.fromRGB(255, 250, 240)
	vpf.LightDirection = Vector3.new(-0.6, -1, -0.4)
	vpf.Parent = parent
	corner(vpf, 10)
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 150, 165))
	grad.Parent = vpf
	-- (25 Nov) the picture model is fetched when it's first needed (CarPreviewLoader), so the card shows straight away
	-- and the car appears in it a moment later
	task.spawn(function()
		local src = PreviewLoader.model(id)
		if not src or not vpf.Parent then return end
		local m = src:Clone()
		m.Parent = vpf
		framePicture(vpf, m, src)
	end)
	return vpf
end

local function makeCard(info)
	local card = Instance.new("Frame")
	card.Name = info.id
	card.BackgroundColor3 = CARD
	corner(card, 12)
	stroke(card, 0.85)
	picture(card, info.id)
	local badge = Instance.new("TextLabel")
	badge.Position = UDim2.fromOffset(8, 8)
	badge.Size = UDim2.fromOffset(40, 24)
	badge.BackgroundColor3 = CLASS_COL[info.class] or Color3.fromRGB(120, 120, 120)
	badge.Font = Enum.Font.GothamBlack
	badge.TextSize = 15
	badge.TextColor3 = Color3.new(1, 1, 1)
	badge.Text = info.class
	badge.ZIndex = 3
	badge.Parent = card
	corner(badge, 8)
	local tag = Instance.new("TextLabel")
	tag.Name = "Tag"
	tag.AnchorPoint = Vector2.new(1, 0)
	tag.Position = UDim2.new(1, -8, 0, 8)
	tag.Size = UDim2.fromOffset(110, 24)
	tag.BackgroundColor3 = DARK
	tag.BackgroundTransparency = 0.25
	tag.Font = Enum.Font.GothamBold
	tag.TextSize = 12
	tag.TextColor3 = Color3.new(1, 1, 1)
	tag.ZIndex = 3
	tag.Parent = card
	corner(tag, 8)
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Position = UDim2.fromOffset(10, 110)
	name.Size = UDim2.new(1, -20, 0, 22)
	name.Font = Enum.Font.GothamBlack
	name.TextSize = 17
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Text = info.name
	name.Parent = card
	local sub = Instance.new("TextLabel")
	sub.Name = "Sub"
	sub.BackgroundTransparency = 1
	sub.Position = UDim2.fromOffset(10, 131)
	sub.Size = UDim2.new(1, -20, 0, 16)
	sub.Font = Enum.Font.Gotham
	sub.TextSize = 12
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.TextColor3 = Color3.fromRGB(190, 200, 220)
	sub.TextTruncate = Enum.TextTruncate.AtEnd
	sub.Parent = card
	local go = Instance.new("TextButton")
	go.Name = "Go"
	go.AnchorPoint = Vector2.new(0, 1)
	go.Position = UDim2.new(0, 8, 1, -8)
	go.Size = UDim2.new(1, -16, 0, 32)
	go.Font = Enum.Font.GothamBlack
	go.TextSize = 15
	go.TextColor3 = Color3.new(1, 1, 1)
	go.TextWrapped = true
	go.Parent = card
	corner(go, 8)
	-- (22 Nov) shop cards: a small TEST button beside the main one
	local test = Instance.new("TextButton")
	test.Name = "Test"
	test.AnchorPoint = Vector2.new(1, 1)
	test.Position = UDim2.new(1, -8, 1, -8)
	test.Size = UDim2.fromOffset(64, 32)
	test.Font = Enum.Font.GothamBold
	test.TextSize = 13
	test.TextColor3 = Color3.new(1, 1, 1)
	test.BackgroundColor3 = Color3.fromRGB(60, 90, 140)
	test.Text = "TEST"
	test.Visible = false
	test.Parent = card
	corner(test, 8)
	return card
end

---------------------------------------------------------------- (22 Nov) the car details / buy screen
-- Opens over the list when you tap a car in the shop: big picture, price, the car's numbers and stat bars,
-- and the BUY button. Inside the panel, so it never covers the middle of the screen more than the panel does.
local Tuning = require(CarSystem:WaitForChild("CarTuning"))
local details = Instance.new("Frame")
details.Name = "Details"
details.Size = UDim2.fromScale(1, 1)
details.BackgroundColor3 = DARK
details.ZIndex = 20
details.Visible = false
details.Parent = panel
corner(details, 14)
local function dlabel(props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.ZIndex = 21
	for k, v in props do t[k] = v end
	t.Parent = details
	return t
end
local dBack = Instance.new("TextButton")
dBack.Name = "Back"
dBack.Position = UDim2.fromOffset(12, 10)
dBack.Size = UDim2.fromOffset(86, 32)
dBack.BackgroundColor3 = Color3.fromRGB(70, 74, 88)
dBack.Font = Enum.Font.GothamBold
dBack.TextSize = 15
dBack.TextColor3 = Color3.new(1, 1, 1)
dBack.Text = "← Back"
dBack.ZIndex = 21
dBack.Parent = details
corner(dBack, 8)
local dName = dlabel({ Position = UDim2.fromOffset(108, 10), Size = UDim2.new(1, -120, 0, 32), Font = Enum.Font.GothamBlack, TextSize = 22, TextTruncate = Enum.TextTruncate.AtEnd })
local dPicHolder = Instance.new("Frame")
dPicHolder.BackgroundTransparency = 1
dPicHolder.Position = UDim2.fromOffset(12, 50)
dPicHolder.Size = UDim2.new(0.5, -18, 0, 170)
dPicHolder.ZIndex = 21
dPicHolder.Parent = details
local dClass = dlabel({ Position = UDim2.fromOffset(12, 226), Size = UDim2.fromOffset(44, 26), TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBlack, TextSize = 15, BackgroundTransparency = 0 })
corner(dClass, 8)
local dPrice = dlabel({ Position = UDim2.fromOffset(64, 226), Size = UDim2.new(0.5, -70, 0, 26), Font = Enum.Font.GothamBlack, TextSize = 20, TextColor3 = Color3.fromRGB(110, 230, 130) })
local dBlurb = dlabel({ Position = UDim2.fromOffset(12, 258), Size = UDim2.new(0.5, -18, 0, 36), Font = Enum.Font.Gotham, TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(190, 200, 220) })
-- right half: the numbers
local STAT_ROWS = { { "StatTop", "Top speed" }, { "StatAccel", "Acceleration" }, { "StatHandling", "Handling" }, { "StatBrakes", "Braking" } }
local bars = {}
for i, r in STAT_ROWS do
	local y = 54 + (i - 1) * 40
	local l = dlabel({ Position = UDim2.new(0.5, 4, 0, y), Size = UDim2.new(0.5, -16, 0, 16), TextSize = 13, Text = r[2] })
	local v = dlabel({ Position = UDim2.new(0.5, 4, 0, y), Size = UDim2.new(0.5, -16, 0, 16), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(255, 205, 40) })
	local back = Instance.new("Frame")
	back.Position = UDim2.new(0.5, 4, 0, y + 19)
	back.Size = UDim2.new(0.5, -16, 0, 9)
	back.BackgroundColor3 = Color3.fromRGB(55, 60, 75)
	back.ZIndex = 21
	back.Parent = details
	corner(back, 5)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0.5, 1)
	fill.BackgroundColor3 = Color3.fromRGB(255, 205, 40)
	fill.ZIndex = 22
	fill.Parent = back
	corner(fill, 5)
	bars[r[1]] = { value = v, fill = fill }
	l.Name = r[1]
end
local dInfo = dlabel({ Position = UDim2.new(0.5, 4, 0, 214), Size = UDim2.new(0.5, -16, 0, 80), Font = Enum.Font.Gotham, TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(210, 215, 230) })
local dBuy = Instance.new("TextButton")
dBuy.Name = "Buy"
dBuy.AnchorPoint = Vector2.new(0, 1)
dBuy.Position = UDim2.new(0, 12, 1, -40)
dBuy.Size = UDim2.new(1, -100, 0, 46)
dBuy.Font = Enum.Font.GothamBlack
dBuy.TextSize = 18
dBuy.TextColor3 = Color3.new(1, 1, 1)
dBuy.ZIndex = 21
dBuy.Parent = details
corner(dBuy, 10)
local dTest = Instance.new("TextButton")
dTest.Name = "Test"
dTest.AnchorPoint = Vector2.new(1, 1)
dTest.Position = UDim2.new(1, -12, 1, -40)
dTest.Size = UDim2.fromOffset(78, 46)
dTest.Font = Enum.Font.GothamBold
dTest.TextSize = 14
dTest.TextColor3 = Color3.new(1, 1, 1)
dTest.BackgroundColor3 = Color3.fromRGB(60, 90, 140)
dTest.Text = "TEST\nDRIVE"
dTest.ZIndex = 21
dTest.Parent = details
corner(dTest, 10)
local dNote = dlabel({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -10), Size = UDim2.new(1, -24, 0, 24), Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Color3.fromRGB(190, 200, 220) })
local detailsId, confirmUntil = nil, 0
local function showDetails(info)
	detailsId = info.id
	confirmUntil = 0
	for _, c in dPicHolder:GetChildren() do c:Destroy() end
	local vpf = picture(dPicHolder, info.id, 170)
	vpf.ZIndex = 21
	dName.Text = info.name
	dClass.Text = info.class
	dClass.BackgroundColor3 = CLASS_COL[info.class] or Color3.fromRGB(120, 120, 120)
	dPrice.Text = info.price and money(info.price) or ""
	dBlurb.Text = info.blurb or ""
	local pv = previews and previews:FindFirstChild(info.id)
	local t = Tuning[info.id] or {}
	local function a(k) return pv and pv:GetAttribute(k) end
	for k, b in bars do
		local f = tonumber(a(k)) or 0.5
		b.fill.Size = UDim2.fromScale(math.clamp(f, 0.05, 1), 1)
		b.value.Text = math.floor(f * 10 + 0.5) .. "/10"
	end
	local top = t.V or a("StatTopSpeed")
	if top then bars.StatTop.value.Text = top .. " km/h" end
	if t.acc then bars.StatAccel.value.Text = "0-100 in " .. t.acc .. " s" end
	local parts = {}
	if t.hp then table.insert(parts, t.hp .. " hp") end
	if a("Engine") then table.insert(parts, a("Engine") .. " engine") end
	if a("Gearbox") then table.insert(parts, a("Gearbox") .. " gearbox") end
	dInfo.Text = table.concat(parts, " • ") .. "\nNeeds a " .. info.class .. " licence."
	-- the buy button
	local owned = Catalogue.owned(player:GetAttribute("OwnedCars"))
	local licOk = Catalogue.hasLicence(player:GetAttribute("Licences"), info.class, "Automatic")
	local cash = player:GetAttribute("Money") or 0
	dTest.Visible = licOk and not owned[info.id]
	dBuy.Size = dTest.Visible and UDim2.new(1, -110, 0, 46) or UDim2.new(1, -24, 0, 46)
	if owned[info.id] then
		dBuy.Text, dBuy.BackgroundColor3 = "DRIVE", Color3.fromRGB(40, 160, 85)
		dNote.Text = "You own this car."
	elseif not licOk then
		dBuy.Text, dBuy.BackgroundColor3 = "🔒 NEED " .. info.class .. " LICENCE", Color3.fromRGB(70, 76, 92)
		dNote.Text = "Pass your " .. info.class .. " test at the driving centre to buy it."
	elseif cash < (info.price or 0) then
		dBuy.Text, dBuy.BackgroundColor3 = "NEED " .. money(info.price - cash) .. " MORE", Color3.fromRGB(70, 76, 92)
		dNote.Text = "You have " .. money(cash) .. "."
	else
		dBuy.Text, dBuy.BackgroundColor3 = "BUY FOR " .. money(info.price), Color3.fromRGB(40, 160, 85)
		dNote.Text = "You have " .. money(cash) .. "."
	end
	details.Visible = true
end
dBack.Activated:Connect(function() details.Visible = false end)
dTest.Activated:Connect(function()
	if not detailsId then return end
	local _, text = call("TestDrive", detailsId)
	if text and text ~= "" then showToast(text) end
	details.Visible = false
	panel.Visible = false
end)
dBuy.Activated:Connect(function()
	local info = detailsId and Catalogue.ById[detailsId]
	if not info then return end
	local owned = Catalogue.owned(player:GetAttribute("OwnedCars"))
	if owned[info.id] then
		local _, text = call("Drive", info.id)
		if text and text ~= "" then showToast(text) end
		details.Visible = false
		panel.Visible = false
		return
	end
	if not Catalogue.hasLicence(player:GetAttribute("Licences"), info.class, "Automatic") or (player:GetAttribute("Money") or 0) < (info.price or 0) then return end
	-- tap twice to buy
	if os.clock() > confirmUntil then
		confirmUntil = os.clock() + 4
		dBuy.Text = "TAP AGAIN TO BUY"
		dBuy.BackgroundColor3 = Color3.fromRGB(220, 140, 20)
		task.delay(4, function() if detailsId == info.id and details.Visible and os.clock() > confirmUntil then showDetails(info) end end)
		return
	end
	confirmUntil = 0
	local ok, text = call("BuyMenu", info.id)
	if ok then
		showToast("The " .. info.name .. " is yours! Tap DRIVE to bring it over.")
	elseif text and text ~= "" then
		showToast(text)
	end
	task.wait(0.3)
	if details.Visible and detailsId == info.id then showDetails(info) end
end)

-- (20 Nov, creator: "show them in order of their classes") C1 first, then C2, C3, C4; cheapest first inside a class
local SORT = {}
do
	local CR = { C1 = 1, C2 = 2, C3 = 3, C4 = 4 }
	local list = table.clone(Catalogue.Cars)
	table.sort(list, function(a, b)
		local ca, cb = CR[a.class] or 9, CR[b.class] or 9
		if ca ~= cb then return ca < cb end
		local pa, pb = a.price or 0, b.price or 0
		if pa ~= pb then return pa < pb end
		return a.name < b.name
	end)
	for n, info in list do SORT[info.id] = n end
end
local SPEED_SORT = {}
do
	local list = table.clone(Catalogue.Cars)
	table.sort(list, function(a, b)
		local sa, sb = (Tuning[a.id] or {}).V or 0, (Tuning[b.id] or {}).V or 0
		if sa ~= sb then return sa > sb end
		return a.name < b.name
	end)
	for n, info in list do SPEED_SORT[info.id] = n end
end
local function statLine(info)
	local t = Tuning[info.id] or {}
	local parts = {}
	if t.V then table.insert(parts, t.V .. " km/h") end
	if t.acc then table.insert(parts, "0-100 " .. t.acc .. "s") end
	if t.hp then table.insert(parts, t.hp .. " hp") end
	return table.concat(parts, " • ")
end
local cardCache = {}
local emptyLbl
function refreshList(toTop)
	if toTop then list.CanvasPosition = Vector2.zero end
	local ownedStr = player:GetAttribute("OwnedCars")
	local owned = Catalogue.owned(ownedStr)
	local testAll = player:GetAttribute("TestDriveAll") == true
	local hasStarter = Catalogue.hasStarter(ownedStr)
	local lic = player:GetAttribute("Licences")
	tabs.Mine.BackgroundColor3 = tab == "Mine" and Color3.fromRGB(255, 160, 20) or Color3.fromRGB(60, 66, 82)
	tabs.All.BackgroundColor3 = tab == "All" and Color3.fromRGB(255, 160, 20) or Color3.fromRGB(60, 66, 82)
	filterBar.Visible = tab == "All"
	hintLbl.Visible = tab ~= "All"
	for c, b in chips do b.BackgroundColor3 = classFilter == c and (CLASS_COL[c] or Color3.fromRGB(255, 160, 20)) or Color3.fromRGB(60, 66, 82) end
	sortBtn.Text = sortBy == "Price" and "$ Price" or "⚡ Speed"
	local cash = player:GetAttribute("Money") or 0
	for _, c in list:GetChildren() do if c:IsA("GuiObject") then c.Parent = nil end end
	local shown = 0
	for i, info in Catalogue.Cars do
		local mine = owned[info.id] or testAll
		local passFilter = tab ~= "All" or classFilter == "All" or info.class == classFilter
		if (tab == "All" or mine) and passFilter then
			shown += 1
			local card = cardCache[info.id]
			if not card then
				card = makeCard(info)
				cardCache[info.id] = card
				card.Test.Activated:Connect(function()
					local _, text = call("TestDrive", info.id)
					if text and text ~= "" then showToast(text) end
					panel.Visible = false
				end)
				card.Go.Activated:Connect(function()
					local o = Catalogue.owned(player:GetAttribute("OwnedCars"))
					if card:GetAttribute("Shop") then
						showDetails(info)
					elseif o[info.id] or player:GetAttribute("TestDriveAll") == true then
						local _, text = call("Drive", info.id)
						if text and text ~= "" then showToast(text) end
						panel.Visible = false
					else
						local how = card:GetAttribute("How")
						if how and how ~= "" then showToast(how) end
					end
				end)
			end
			local canDrive = Catalogue.hasLicence(lic, info.class, "Automatic")
			local tagTxt, subTxt, goTxt, goCol, how
			if mine then
				tagTxt = owned[info.id] and (info.kind == "Starter" and "STARTER" or info.kind == "Exclusive" and "EXCLUSIVE" or "YOURS") or "TEST DRIVE"
				subTxt = info.blurb or info.task or ""
				if canDrive or testAll then
					goTxt, goCol = "DRIVE", Color3.fromRGB(40, 160, 85)
				else
					goTxt, goCol = "🔒 Need " .. info.class .. " licence", Color3.fromRGB(70, 76, 92)
					subTxt = "Pass your " .. info.class .. " test to drive it"
				end
			elseif info.kind == "Starter" then
				tagTxt = "FREE STARTER"
				subTxt = info.blurb or ""
				goTxt, goCol = hasStarter and "You have a starter" or "Pick at the driving centre", Color3.fromRGB(70, 76, 92)
				how = hasStarter and "You already picked a starter car." or "Walk to the car lot at the driving centre and pick it for free!"
			elseif info.kind == "Exclusive" then
				tagTxt = "EXCLUSIVE"
				subTxt = info.task or ""
				local prog = Catalogue.progressText(player, info) or ""
				if Catalogue.challengeDone(player, info) then
					goTxt, goCol = "Claim it at the driving centre!", Color3.fromRGB(190, 140, 20)
					how = "You did it! Claim the " .. info.name .. " at the driving centre car lot."
				else
					goTxt, goCol = "🔒 " .. prog, Color3.fromRGB(110, 86, 30)
					how = info.task .. " (" .. prog .. "). Then claim it at the driving centre."
				end
			else
				-- (22 Nov) the shop: every class can be bought here; tap for the car's numbers and the BUY button
				tagTxt = info.price and money(info.price) or "DEALER"
				subTxt = statLine(info)
				if not canDrive then
					goTxt, goCol = "🔒 " .. info.class .. " licence", Color3.fromRGB(70, 76, 92)
				elseif cash < (info.price or 0) then
					goTxt, goCol = "Need " .. money(info.price - cash), Color3.fromRGB(90, 80, 60)
				else
					goTxt, goCol = "BUY " .. money(info.price), Color3.fromRGB(40, 160, 85)
				end
			end
			local shop = not mine and info.kind == "Dealer"
			card:SetAttribute("Shop", shop or nil)
			card.Test.Visible = shop and canDrive
			card.Go.Size = card.Test.Visible and UDim2.new(1, -88, 0, 32) or UDim2.new(1, -16, 0, 32)
			card.Go.TextSize = card.Test.Visible and 13 or 15
			card.Tag.Text = tagTxt
			card.Sub.Text = subTxt
			card.Go.Text = goTxt
			card.Go.BackgroundColor3 = goCol
			card:SetAttribute("How", how)
			local order = (sortBy == "Speed" and tab == "All") and SPEED_SORT[info.id] or SORT[info.id]
			card.LayoutOrder = (mine and 0 or 1000) + (order or i)
			card.Parent = list
		end
	end
	if shown == 0 then
		if not emptyLbl then
			emptyLbl = Instance.new("TextLabel")
			emptyLbl.BackgroundTransparency = 1
			emptyLbl.Font = Enum.Font.GothamMedium
			emptyLbl.TextSize = 16
			emptyLbl.TextWrapped = true
			emptyLbl.TextColor3 = Color3.new(1, 1, 1)
			emptyLbl.Text = "No cars yet.\nPick a free starter car at the driving centre!\n\nSee every car in \"All cars\"."
		end
		emptyLbl.Parent = list
	end
	title.Text = tab == "Mine" and "🚗  MY CARS" or "🚗  ALL CARS"
end
tabs.Mine.Activated:Connect(function() tab = "Mine"; details.Visible = false; refreshList(true) end)
tabs.All.Activated:Connect(function() tab = "All"; details.Visible = false; refreshList(true) end)
closeBtn.Activated:Connect(function() panel.Visible = false; details.Visible = false end)

btn.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then refreshList() end
end)

local function placeButton()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seated = hum and hum.SeatPart ~= nil
	btn.Position = UDim2.fromOffset(12, seated and 142 or 254)
	-- phones: in a car the button hides (it sat on top of the driving buttons); it's in the ☰ menu instead
	-- (round 43c, creator: the cars button doesn't need to be there while driving - hidden in a car on every device)
	btn.Visible = not seated
end
player:GetAttributeChangedSignal("OpenMyCars"):Connect(function()
	panel.Visible = true
	refreshList()
end)
local function hookChar(char)
	local hum = char:WaitForChild("Humanoid")
	hum:GetPropertyChangedSignal("SeatPart"):Connect(placeButton)
	placeButton()
end
if player.Character then task.spawn(hookChar, player.Character) end
player.CharacterAdded:Connect(hookChar)
putAway.Activated:Connect(function()
	local _, text = call("PutAway")
	if text and text ~= "" then showToast(text) end
	panel.Visible = false
end)
for _, a in { "OwnedCars", "Licences", "TestDriveAll" } do
	player:GetAttributeChangedSignal(a):Connect(function() if panel.Visible then refreshList() end end)
end

---------------------------------------------------------------- the lot: your own prompt text and board text
local lot = workspace:WaitForChild("Town"):WaitForChild("DrivingCentre"):WaitForChild("Site"):WaitForChild("CarLot", 60)

local function setBoard(pad, a, b, c, colB)
	local board = pad:FindFirstChild("InfoBoard")
	local sg = board and board:FindFirstChild("Info")
	local f = sg and sg:FindFirstChildOfClass("Frame")
	if not f then return end
	if f:FindFirstChild("Line1") then f.Line1.Text = a end
	if f:FindFirstChild("Line2") then f.Line2.Text = b; if colB then f.Line2.TextColor3 = colB end end
	if f:FindFirstChild("Line3") then f.Line3.Text = c end
end

local GREEN = Color3.fromRGB(110, 230, 130)
local GOLD = Color3.fromRGB(240, 200, 90)
local GREY = Color3.fromRGB(200, 205, 215)

local function refreshLot()
	if not lot or not lot:FindFirstChild("Pads") then return end
	local ownedStr = player:GetAttribute("OwnedCars")
	local owned = Catalogue.owned(ownedStr)
	local hasStarter = Catalogue.hasStarter(ownedStr)
	local lic = player:GetAttribute("Licences")
	for _, pad in lot.Pads:GetChildren() do
		local id = pad:GetAttribute("CarId")
		local info = id and Catalogue.ById[id]
		local prompt = pad:FindFirstChild("CarPrompt", true)
		if info and prompt then
			local canDrive = Catalogue.hasLicence(lic, info.class, "Automatic")
			prompt.ObjectText = info.name
			if owned[id] then
				prompt.ActionText = canDrive and "Drive" or ("Need " .. info.class .. " licence")
				setBoard(pad, info.name, "YOURS", canDrive and "Tap to drive" or ("Pass your " .. info.class .. " test"), GREEN)
			elseif info.kind == "Starter" then
				if hasStarter then
					prompt.ActionText = "You have a starter"
					setBoard(pad, info.name, info.class .. " • STARTER", info.blurb or "", GREY)
				else
					prompt.ActionText = "Pick this car (free)"
					setBoard(pad, info.name, info.class .. " • FREE", info.blurb or "", Color3.fromRGB(255, 205, 40))
				end
			else
				local done = Catalogue.challengeDone(player, info)
				local prog = Catalogue.progressText(player, info)
				if done and canDrive then
					prompt.ActionText = "Claim it!"
					setBoard(pad, info.name, info.class .. " • UNLOCKED", "Claim it now!", GREEN)
				elseif done then
					prompt.ActionText = "Need " .. info.class .. " licence"
					setBoard(pad, info.name, info.class .. " • EXCLUSIVE", "Pass your " .. info.class .. " test", GOLD)
				else
					prompt.ActionText = "Locked: " .. prog
					setBoard(pad, info.name, info.class .. " • EXCLUSIVE", info.task .. "\n" .. prog, GOLD)
				end
			end
		end
	end
end

for _, a in { "OwnedCars", "Licences", "Deliveries", "BestStreakKm", "TotalEarned", "DistanceKm", "Level" } do
	player:GetAttributeChangedSignal(a):Connect(refreshLot)
end
task.spawn(function()
	while true do
		refreshLot()
		task.wait(5)
	end
end)
