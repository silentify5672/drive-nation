-- DrivingTestClient: the driving centre on the player's screen.
--   * Reception desk window: licences, the test guide ("I've read this" tick) and the Book button.
--   * During a test: the examiner's instructions (text for a few seconds), a yellow arrow above the car
--     that points where to go until that instruction is done, examiner comments, demerit points and timers.
--   * The result sheet at the end.
-- The server side is ServerScriptService.DrivingTestServer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local CarSystem = ReplicatedStorage:WaitForChild("CarSystem")
local Tests = require(CarSystem:WaitForChild("DrivingTests"))
local testEvent = CarSystem:WaitForChild("TestEvent")
local testFunction = CarSystem:WaitForChild("TestFunction")

local GREEN = Color3.fromRGB(40, 150, 90)
local DARK = Color3.fromRGB(18, 20, 26)
local PANEL = Color3.fromRGB(30, 33, 42)
local WHITE = Color3.new(1, 1, 1)
local GREY = Color3.fromRGB(170, 175, 185)
local RED = Color3.fromRGB(230, 70, 70)
local YELLOW = Color3.fromRGB(255, 205, 40)

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(p, r) new("UICorner", { CornerRadius = UDim.new(0, r or 10) }, p) end
local function pad(p, n) new("UIPadding", { PaddingTop = UDim.new(0, n), PaddingBottom = UDim.new(0, n), PaddingLeft = UDim.new(0, n), PaddingRight = UDim.new(0, n) }, p) end
local function label(parent, props)
	local base = { BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextColor3 = WHITE, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true }
	for k, v in props do base[k] = v end
	return new("TextLabel", base, parent)
end
local function button(parent, props)
	local base = { BackgroundColor3 = GREEN, Font = Enum.Font.GothamBold, TextColor3 = WHITE, TextSize = 18, AutoButtonColor = true }
	for k, v in props do base[k] = v end
	local b = new("TextButton", base, parent)
	corner(b, 8)
	return b
end

local gui = new("ScreenGui", { Name = "DrivingCentreGui", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5 }, player:WaitForChild("PlayerGui"))

---------------------------------------------------------------- reception desk window
local desk = new("Frame", { Name = "Desk", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 820, 0, 500), BackgroundColor3 = DARK, Visible = false }, gui)
corner(desk, 14)
new("UISizeConstraint", { MaxSize = Vector2.new(820, 500) }, desk)
new("UIScale", { Name = "Scale" }, desk)
label(desk, { Text = "DRIVING CENTRE - RECEPTION", Font = Enum.Font.GothamBlack, TextSize = 22, Position = UDim2.fromOffset(20, 12), Size = UDim2.new(1, -80, 0, 30) })
local closeBtn = button(desk, { Text = "X", BackgroundColor3 = Color3.fromRGB(70, 70, 80), Position = UDim2.new(1, -50, 0, 10), Size = UDim2.fromOffset(38, 34) })
local listFrame = new("ScrollingFrame", { VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar, Position = UDim2.fromOffset(16, 52), Size = UDim2.new(0, 290, 1, -122), BackgroundColor3 = PANEL, BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, desk)
corner(listFrame, 10)
pad(listFrame, 8)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, listFrame)
local guideFrame = new("ScrollingFrame", { VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar, Position = UDim2.fromOffset(318, 52), Size = UDim2.new(1, -334, 1, -170), BackgroundColor3 = PANEL, BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, desk)
corner(guideFrame, 10)
pad(guideFrame, 12)
local guideText = label(guideFrame, { RichText = true, TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 15, Text = "Choose a licence on the left to see its test guide." })
local readBox = button(desk, { Text = "[  ]  I've read this guide", BackgroundColor3 = Color3.fromRGB(60, 64, 78), TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 318, 1, -110), Size = UDim2.new(1, -334, 0, 40), TextSize = 17 })
pad(readBox, 8)
local bookBtn = button(desk, { Text = "Book test", Position = UDim2.new(0, 318, 1, -62), Size = UDim2.new(1, -334 - 152, 0, 46), TextSize = 18 })
-- (2026-11-17) practice run: the same route, no points, the examiner gives tips; doesn't count as a try
local practiceBtn = button(desk, { Text = "🧪 Practice\n(no points)", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 1, -62), Size = UDim2.fromOffset(144, 46), TextSize = 14, Visible = false })
practiceBtn.BackgroundColor3 = Color3.fromRGB(60, 110, 170)
local infoText = label(desk, { Text = "", TextColor3 = GREY, TextSize = 12, Position = UDim2.new(0, 18, 1, -64), Size = UDim2.new(0, 290, 0, 58), TextYAlignment = Enum.TextYAlignment.Top })
local hardcoreBtn = button(desk, { Text = "", Visible = false, BackgroundColor3 = Color3.fromRGB(120, 50, 140), TextSize = 14, Position = UDim2.new(0, 16, 1, -58), Size = UDim2.new(0, 290, 0, 0) })

local deskData, selected = nil, nil

local function guideFor(t)
	local g = Tests.TESTS[t.class]
	local lines = {}
	table.insert(lines, "<font size='20'><b>" .. t.name .. "</b></font>")
	table.insert(lines, "<font color='#AAB0BB'>" .. g.title .. "  -  " .. g.where .. "</font>")
	table.insert(lines, "")
	for i, s in g.steps do table.insert(lines, i .. ". " .. s) end
	table.insert(lines, "")
	table.insert(lines, "<b>Pass:</b> " .. Tests.FAIL_LIMIT[t.class] .. " points or fewer.  " .. (Tests.STRICTNESS[t.class] or ""))
	local tl = Tests.TIME_LIMIT[t.class]
	if tl then
		local parts = {}
		for k, v in tl do table.insert(parts, k .. " " .. v .. "s") end
		table.sort(parts)
		table.insert(lines, "<b>Time limits:</b> " .. table.concat(parts, ", "))
	end
	table.insert(lines, "<font color='#FF8080'>Instant fail: hitting a person, a real crash, wrong way, way over the limit, Reset.</font>")
	table.insert(lines, "")
	for _, r in g.tips do table.insert(lines, "<b>Tip:</b> " .. r) end
	if t.transmission == "Manual" then table.insert(lines, "<b>Manual:</b> start in N, pull away in 1st.") end
	return table.concat(lines, "\n")
end

local refreshDesk
local function selectTest(t)
	selected = t
	guideText.Text = guideFor(t)
	guideFrame.CanvasPosition = Vector2.zero
	refreshDesk()
end

function refreshDesk()
	for _, c in listFrame:GetChildren() do if c:IsA("TextButton") then c:Destroy() end end
	if not deskData then return end
	for i, t in deskData.tests do
		if selected and selected.id == t.id then selected = t end
		local status = t.passed and "PASSED" or (t.reason or "Available")
		local b = button(listFrame, {
			LayoutOrder = i, Size = UDim2.new(1, -4, 0, 46), Text = "", AutoButtonColor = true,
			BackgroundColor3 = (selected and selected.id == t.id) and Color3.fromRGB(70, 90, 130) or Color3.fromRGB(45, 49, 62),
		})
		label(b, { Text = t.name, Font = Enum.Font.GothamBold, TextSize = 16, Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 20) })
		label(b, { Text = status, TextSize = 13, Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 18),
			TextColor3 = t.passed and Color3.fromRGB(110, 220, 130) or (t.canTake and YELLOW or GREY) })
		b.Activated:Connect(function() selectTest(t) end)
	end
	local pr = deskData.practiceSeconds or 0
	infoText.Text = "Your licences are saved to your account.\nCircuit practice since your last test: " .. pr .. " s (" .. Tests.PRACTICE_NEEDED .. " s = cheaper retake)."
	if deskData.hardcoreUnlocked then
		hardcoreBtn.Visible = true
		hardcoreBtn.Size = UDim2.new(0, 290, 0, 30)
		hardcoreBtn.Position = UDim2.new(0, 16, 1, -104)
		hardcoreBtn.Text = "Hardcore clutch mode (Left Shift): " .. (deskData.hardcore and "ON" or "OFF")
	else
		hardcoreBtn.Visible = false
	end
	if not selected then
		readBox.Visible, bookBtn.Visible, practiceBtn.Visible = false, false, false
		return
	end
	readBox.Visible, bookBtn.Visible = true, true
	practiceBtn.Visible = selected.canTake or selected.passed
	readBox.Text = (selected.guideRead and "[X]" or "[  ]") .. "  I've read this guide"
	local fee = deskData.feesActive and ("$" .. selected.fee) or ("$" .. selected.fee .. " - free for now")
	if selected.attempts > 0 then fee ..= selected.practised and " (retake discount)" or " (practise " .. Tests.PRACTICE_NEEDED .. " s in the circuit for a discount)" end
	if selected.passed then
		bookBtn.Text = "You already have this licence"
		bookBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 80)
	elseif not selected.canTake then
		bookBtn.Text = selected.reason
		bookBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 80)
	elseif not selected.guideRead then
		bookBtn.Text = "Read the guide first (tick the box)"
		bookBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 80)
	else
		bookBtn.Text = "Book test  -  " .. fee
		bookBtn.BackgroundColor3 = GREEN
	end
end

local function openDesk()
	local ok, data = pcall(function() return testFunction:InvokeServer("Desk") end)
	if not ok or not data then return end
	if data.inTest then return end
	deskData = data
	if not selected then
		for _, t in data.tests do if t.canTake then selected = t; break end end
	end
	if selected then guideText.Text = guideFor(selected) end
	desk.Visible = true
	refreshDesk()
end
local function closeDesk() desk.Visible = false end
closeBtn.Activated:Connect(closeDesk)
readBox.Activated:Connect(function()
	if not selected or selected.guideRead then return end
	local ok, data = pcall(function() return testFunction:InvokeServer("ReadGuide", selected.id) end)
	if ok and data then deskData = data; refreshDesk() end
end)
hardcoreBtn.Activated:Connect(function()
	local ok, data = pcall(function() return testFunction:InvokeServer("Hardcore", not deskData.hardcore) end)
	if ok and data then deskData = data; refreshDesk() end
end)
local booking = false
practiceBtn.Activated:Connect(function()
	if booking or not selected then return end
	booking = true
	practiceBtn.Text = "Starting..."
	local ok, res = pcall(function() return testFunction:InvokeServer("Practice", selected.id) end)
	booking = false
	practiceBtn.Text = "🧪 Practice\n(no points)"
	if ok and res and res.ok then closeDesk() else bookBtn.Text = (ok and res and res.message) or "Couldn't start - try again"; bookBtn.BackgroundColor3 = RED end
end)
bookBtn.Activated:Connect(function()
	if booking or not selected or not selected.canTake or not selected.guideRead or selected.passed then return end
	booking = true
	bookBtn.Text = "Booking..."
	local ok, res = pcall(function() return testFunction:InvokeServer("Book", selected.id) end)
	booking = false
	if ok and res and res.ok then
		closeDesk()
	else
		bookBtn.Text = (ok and res and res.message) or "Couldn't book - try again"
		bookBtn.BackgroundColor3 = RED
	end
end)
-- close the desk window when walking away
RunService.Heartbeat:Connect(function()
	if not desk.Visible then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local office = workspace:FindFirstChild("Town") and workspace.Town:FindFirstChild("DrivingCentre")
	local d = office and office:FindFirstChild("Office", true) and office:FindFirstChild("Office", true):FindFirstChild("ReceptionDesk")
	if root and d and (root.Position - d.Position).Magnitude > 30 then closeDesk() end
end)
-- small screens: shrink the window
local function fit()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vs = cam.ViewportSize
	desk.Scale.Scale = math.min(1, (vs.X - 20) / 820, (vs.Y - 60) / 500)
end
fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

---------------------------------------------------------------- test HUD
-- (top-centre, so the minimap in the top-right corner never covers it)
local hud = new("Frame", { Name = "TestHud", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(250, 50), BackgroundColor3 = DARK, BackgroundTransparency = 0.5, Visible = false }, gui)
corner(hud, 10)
local hudTitle = label(hud, { Text = "", Font = Enum.Font.GothamBold, TextSize = 13, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 18), TextColor3 = YELLOW })
local hudPoints = label(hud, { Text = "", Font = Enum.Font.GothamBold, TextSize = 16, Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -24, 0, 20) })
local hudTimer = label(hud, { Text = "", Font = Enum.Font.GothamBold, TextSize = 16, Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -24, 0, 20), TextXAlignment = Enum.TextXAlignment.Right })
local hudStep = label(hud, { Text = "", Visible = false, Size = UDim2.fromOffset(0, 0) }) -- (the instruction already shows at the top)

-- instruction text: plain white words along the top of the screen (no box, so it doesn't hide the road)
local banner = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 62), Size = UDim2.fromOffset(620, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false }, gui)
local bannerText = label(banner, { Text = "", Font = Enum.Font.GothamBold, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.35, TextStrokeColor3 = Color3.new(0, 0, 0), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
local bannerToken = 0
local function showBanner(text, seconds)
	bannerToken += 1
	local my = bannerToken
	bannerText.Text = "Examiner: " .. text
	banner.Visible = true
	task.delay(seconds or 6, function() if bannerToken == my then banner.Visible = false end end)
end

-- examiner comments (faults etc.) under the banner
-- examiner comments (faults, warnings) as coloured words just under the instruction
local commentBox = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 120), Size = UDim2.fromOffset(560, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, gui)
new("UIListLayout", { Padding = UDim.new(0, 2), HorizontalAlignment = Enum.HorizontalAlignment.Center }, commentBox)
-- keep the words in the free middle strip: left of the minimap, right of the Traffic / Admin buttons
local function fitText()
	local cam = workspace.CurrentCamera
	local w = cam and math.clamp(cam.ViewportSize.X - 490, 300, 620) or 620
	banner.Size = UDim2.fromOffset(w, 0)
	commentBox.Size = UDim2.fromOffset(w, 0)
	local below = 62 + (banner.Visible and banner.AbsoluteSize.Y or 0) + 6
	commentBox.Position = UDim2.new(0.5, 0, 0, below)
end
fitText()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitText)
banner:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitText)
banner:GetPropertyChangedSignal("Visible"):Connect(fitText)
local function comment(text, kind)
	local colours = { fault = Color3.fromRGB(255, 110, 110), fail = Color3.fromRGB(255, 70, 70), pass = Color3.fromRGB(110, 230, 130), stop = Color3.fromRGB(255, 60, 60), warn = Color3.fromRGB(255, 210, 90), comment = Color3.fromRGB(235, 235, 235) }
	local f = label(commentBox, { Text = text, Font = Enum.Font.GothamBold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = colours[kind] or colours.comment, TextStrokeTransparency = 0.35, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	task.delay(kind == "comment" and 5 or 6, function() f:Destroy() end)
end

local stopFlash = label(gui, { Text = "STOP!", Font = Enum.Font.GothamBlack, TextSize = 120, TextColor3 = Color3.fromRGB(255, 40, 40), TextStrokeTransparency = 0, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(500, 160), Visible = false })
local stopSound = new("Sound", { SoundId = "rbxassetid://9120103827", Volume = 1, PlaybackSpeed = 2.2 }, gui)

---------------------------------------------------------------- the arrow (points to where the examiner wants you to go)
local arrow = new("Model", { Name = "TestArrow" }, nil)
local shaft = new("Part", { Name = "Shaft", Size = Vector3.new(0.9, 0.5, 4), Color = YELLOW, Material = Enum.Material.Neon, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, arrow)
local headL = new("Part", { Name = "HeadL", Size = Vector3.new(0.9, 0.5, 2.6), Color = YELLOW, Material = Enum.Material.Neon, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, arrow)
local headR = headL:Clone(); headR.Name = "HeadR"; headR.Parent = arrow
local beacon = new("Part", { Name = "TargetBeacon", Shape = Enum.PartType.Cylinder, Size = Vector3.new(40, 3, 3), Color = YELLOW, Material = Enum.Material.Neon, Transparency = 0.55, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, nil)
local target = nil

local function myCar()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	return seat and seat.Parent
end

RunService.RenderStepped:Connect(function()
	local car = target and myCar()
	if not car or not car:FindFirstChild("Chassis") then
		arrow.Parent = nil
		beacon.Parent = nil
		return
	end
	local base = car.Chassis.Position + Vector3.new(0, 7.5, 0)
	local dir = Vector3.new(target.X - base.X, 0, target.Z - base.Z)
	if dir.Magnitude < 0.5 then dir = car.Chassis.CFrame.LookVector * Vector3.new(1, 0, 1) end
	local cf = CFrame.lookAt(base, base + dir.Unit)
	shaft.CFrame = cf * CFrame.new(0, 0, 0.6)
	headL.CFrame = cf * CFrame.new(0, 0, -1.4) * CFrame.Angles(0, math.rad(35), 0) * CFrame.new(0, 0, 1.1)
	headR.CFrame = cf * CFrame.new(0, 0, -1.4) * CFrame.Angles(0, math.rad(-35), 0) * CFrame.new(0, 0, 1.1)
	arrow.Parent = workspace.CurrentCamera
	beacon.CFrame = CFrame.new(target.X, target.Y + 20, target.Z) * CFrame.Angles(0, 0, math.rad(90))
	beacon.Parent = workspace.CurrentCamera
end)

---------------------------------------------------------------- glowing path + parking bay outline (creator 2026-11-17: easy to pass)
-- A bright line on the road along the lanes from your car to where the examiner wants you to go (same route
-- finder as the GPS), and a glowing outline round the bay you must park in: yellow, green once the whole car is in.
local RouteFinder = require(game:GetService("ReplicatedStorage"):WaitForChild("Traffic"):WaitForChild("RouteFinder"))
-- (25 Nov) the road grid is built the first time a route is needed (RouteFinder.find starts it), not at join
local PATH_COL = Color3.fromRGB(80, 220, 255)
local PATH_W = 2.6 -- (20 Nov, creator: wider and easier to follow)
local pathFolder = Instance.new("Folder"); pathFolder.Name = "TestPath"
local pathParts, pathAt, pathFrom, pathTarget = {}, 0, nil, nil
local pathVia, pathHidden = {}, false
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local surfParams = RaycastParams.new()
surfParams.FilterType = Enum.RaycastFilterType.Include
surfParams.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("Roads") or workspace.Terrain, workspace:FindFirstChild("Highcrest") or workspace.Terrain, workspace:FindFirstChild("Baseplate") or workspace.Terrain }
local function surfaceAt(p)
	local r = workspace:Raycast(Vector3.new(p.X, p.Y + 8, p.Z), Vector3.new(0, -20, 0), surfParams)
	-- (the examiner's places are at ground level: on a hill or bridge look from higher up)
	if not r then r = workspace:Raycast(Vector3.new(p.X, p.Y + 90, p.Z), Vector3.new(0, -180, 0), surfParams) end
	return r and Vector3.new(p.X, r.Position.Y, p.Z) or p
end
-- a route is no good if it turns back on itself (U-turn loop) or wanders far off: then a straight line is used
local function routeOk(pts, from, to)
	if not pts or #pts < 2 then return false end
	if (flat(pts[1]) - flat(from)).Magnitude > 30 or (flat(pts[#pts]) - flat(to)).Magnitude > 35 then return false end
	local s, along = {}, 0
	for i, p in pts do
		if i > 1 then along += (flat(p) - flat(pts[i - 1])).Magnitude end
		table.insert(s, { p = flat(p), d = along })
	end
	if along > (flat(to) - flat(from)).Magnitude * 2.2 + 60 then return false end
	for i = 1, #s do
		for j = i + 1, #s do
			if s[j].d - s[i].d > 50 and (s[j].p - s[i].p).Magnitude < 16 then return false end
		end
	end
	return true
end
---------------- keep the line in the MIDDLE OF YOUR LANE (20 Nov, creator: "no cutting it short")
-- Every road piece (same rule as the AI lane map, plus the driving centre's roads) is indexed in 64-stud cells.
-- Each point of the line is moved sideways onto the centre of the left-hand lane of the road it's on (the same
-- lane centres the AI cars use). Where there's no straight road under it (a junction box), the turn is drawn
-- as a smooth curve from the lane you leave to the lane you join, never a diagonal across the corner.
local CELL = 64
local pieceCells, ringParts = {}, {}
local function underNamed(p, pat, stop)
	local a = p.Parent
	while a and a ~= stop do
		if a.Name:match(pat) then return true end
		a = a.Parent
	end
	return false
end
local function cellKey(x, z) return math.floor(x / CELL) .. "," .. math.floor(z / CELL) end
local function forCells(p, fn)
	local r = math.max(p.Size.X, p.Size.Z) / 2 + 1
	for cx = math.floor((p.Position.X - r) / CELL), math.floor((p.Position.X + r) / CELL) do
		for cz = math.floor((p.Position.Z - r) / CELL), math.floor((p.Position.Z + r) / CELL) do fn(cx .. "," .. cz) end
	end
end
local indexed = {}
local function addPiece(p)
	if indexed[p] or not p:IsA("Part") or p.Shape ~= Enum.PartType.Block then return end
	local roads = workspace:FindFirstChild("Roads")
	if underNamed(p, "^Roundabout", roads) then
		if p.Size.X > 12 then indexed[p] = true; table.insert(ringParts, p) end
		return
	end
	if not (p.Name == "Surface" or p.Name:match("^Segment_") or p.Name:match("^Seg_")) then return end
	if p.CFrame.UpVector.Y < 0.9 or p.Size.X < 18 or p.Size.X > 60 then return end
	if roads.Highway and p:IsDescendantOf(roads.Highway) then return end -- highway lanes come from the lane map
	if underNamed(p, "^Junction", roads) or underNamed(p, "^SlipLink", roads) then return end
	indexed[p] = true
	forCells(p, function(k) pieceCells[k] = pieceCells[k] or {}; table.insert(pieceCells[k], p) end)
end
task.spawn(function()
	local roads = workspace:WaitForChild("Roads", 30)
	if not roads then return end
	for i, d in roads:GetDescendants() do addPiece(d); if i % 2000 == 0 then task.wait() end end
	roads.DescendantAdded:Connect(addPiece) -- (streaming: pieces arrive as you drive)
end)
local function laneOffset(w)
	if w >= 27 then return 7 end
	return math.clamp(w / 2 - 3.8, 3, 6)
end
-- the lane centre for a point p travelling in direction d (flat unit), or nil if not on a straight road
local function snapToLane(p, d)
	local best, bestAl
	for _, piece in pieceCells[cellKey(p.X, p.Z)] or {} do
		if piece.Parent then
			local l = piece.CFrame:PointToObjectSpace(Vector3.new(p.X, piece.Position.Y, p.Z))
			if math.abs(l.X) <= piece.Size.X / 2 + 1 and math.abs(l.Z) <= piece.Size.Z / 2 + 0.5 then
				local ax = flat(piece.CFrame.LookVector)
				local al = ax.Magnitude > 0.01 and math.abs(ax.Unit:Dot(d)) or 0
				if al > 0.9 and (not best or al > bestAl) then best, bestAl = piece, al end
			end
		end
	end
	if not best then return nil end
	local cf = best.CFrame
	local l = cf:PointToObjectSpace(Vector3.new(p.X, best.Position.Y, p.Z))
	local right = flat(cf.RightVector).Unit
	local left = Vector3.yAxis:Cross(d).Unit
	local side = left:Dot(right) > 0 and 1 or -1
	local c = cf:PointToWorldSpace(Vector3.new(0, 0, l.Z))
	return Vector3.new(c.X, p.Y, c.Z) + right * side * laneOffset(best.Size.X)
end
local function onRing(p)
	for _, r in ringParts do
		if r.Parent then
			local l = r.CFrame:PointToObjectSpace(Vector3.new(p.X, r.Position.Y, p.Z))
			if math.abs(l.X) <= r.Size.X / 2 + 4 and math.abs(l.Z) <= r.Size.Z / 2 + 4 then return true end
		end
	end
	return false
end
local function bezier(a, c1, c2, b, t)
	local u = 1 - t
	return a * (u * u * u) + c1 * (3 * u * u * t) + c2 * (3 * u * t * t) + b * (t * t * t)
end
-- the lane under p for travel direction d: lane point, lane direction, piece (no alignment limit)
local function laneLine(p, d)
	local best, bestAl
	for _, piece in pieceCells[cellKey(p.X, p.Z)] or {} do
		if piece.Parent then
			local l = piece.CFrame:PointToObjectSpace(Vector3.new(p.X, piece.Position.Y, p.Z))
			if math.abs(l.X) <= piece.Size.X / 2 + 2 and math.abs(l.Z) <= piece.Size.Z / 2 + 2 then
				local ax = flat(piece.CFrame.LookVector)
				local al = ax.Magnitude > 0.01 and math.abs(ax.Unit:Dot(d)) or 0
				if not best or al > bestAl then best, bestAl = piece, al end
			end
		end
	end
	if not best then return nil end
	local ax = flat(best.CFrame.LookVector).Unit
	local u = ax:Dot(d) >= 0 and ax or -ax
	local cf = best.CFrame
	local l = cf:PointToObjectSpace(Vector3.new(p.X, best.Position.Y, p.Z))
	local c = cf:PointToWorldSpace(Vector3.new(0, 0, l.Z))
	local left = Vector3.yAxis:Cross(u).Unit
	return Vector3.new(c.X, p.Y, c.Z) + left * laneOffset(best.Size.X), u, best
end
local function inDrivingCentre(p)
	return p.X > -500 and p.X < 200 and p.Z > -2000 and p.Z < -1430
end
-- one leg built from the lanes themselves (used where there's no AI lane map, e.g. the driving centre):
-- along your lane, a proper curve at the turn, then along the new lane. Never a diagonal.
local function geomLeg(A, dA, B)
	local la, ua = laneLine(A, dA)
	local offStart = la == nil
	la, ua = la or A, ua or dA
	local toB = flat(B - la)
	local _, _, pieceB = laneLine(B, toB.Magnitude > 0.1 and toB.Unit or ua)
	if not pieceB then return { A, B } end
	local ax = flat(pieceB.CFrame.LookVector).Unit
	local straight = math.abs(ax:Dot(ua)) > 0.7
	local uB
	if straight then
		uB = ax:Dot(ua) >= 0 and ax or -ax -- same way as you're going (straight on)
	else
		uB = ax:Dot(toB) >= 0 and ax or -ax -- the way you turn into
	end
	local lb = laneLine(B, uB) or B
	local pts = { A }
	if offStart then
		-- out of a car park / bay: a smooth curve onto the lane
		local L = (flat(lb) - flat(A)).Magnitude * 0.45
		for k = 1, 12 do table.insert(pts, bezier(A, A + dA * L, lb - uB * L, lb, k / 12)) end
		return pts
	end
	table.insert(pts, la)
	if straight then
		table.insert(pts, lb)
		return pts
	end
	-- the corner: where the two lane lines cross
	local den = ua.X * uB.Z - ua.Z * uB.X
	if math.abs(den) < 0.05 then table.insert(pts, lb) return pts end
	local w = flat(lb - la)
	local t = (w.X * uB.Z - w.Z * uB.X) / den
	local X = la + ua * t
	local r = math.min(14, math.max(2, t * 0.5), math.max(2, (flat(lb) - flat(X)).Magnitude * 0.5))
	local P1, P2 = X - ua * r, X + uB * r
	if t > r then table.insert(pts, P1) end
	for k = 1, 10 do
		local s = k / 10
		table.insert(pts, P1 * ((1 - s) ^ 2) + X * (2 * (1 - s) * s) + P2 * (s * s))
	end
	table.insert(pts, lb)
	return pts
end
-- raw route -> lane-centred line on the road surface
local function shapePath(pts)
	-- 1. points every 2 studs, each with its direction of travel
	local raw = { pts[1] }
	for i = 2, #pts do
		local a, b = pts[i - 1], pts[i]
		local n = math.max(1, math.floor((flat(b) - flat(a)).Magnitude / 2))
		for k = 1, n do table.insert(raw, a:Lerp(b, k / n)) end
	end
	local n = #raw
	if n < 2 then return raw end
	local dir = {}
	for i = 1, n do
		local a, b = raw[math.max(1, i - 2)], raw[math.min(n, i + 2)]
		local d = flat(b - a)
		dir[i] = d.Magnitude > 0.01 and d.Unit or (dir[i - 1] or Vector3.new(0, 0, -1))
	end
	-- 2. onto the lane centre where there's a straight road under the point
	local out, snapped = {}, {}
	for i = 1, n do
		local s = snapToLane(raw[i], dir[i])
		out[i] = s or raw[i]
		snapped[i] = s ~= nil
	end
	-- 3. turns: between two lane-centred bits, a smooth curve (unless it's a roundabout: keep its ring lane)
	local i = 1
	while i <= n do
		if not snapped[i] then
			local j = i
			while j <= n and not snapped[j] do j += 1 end
			if i > 1 and j <= n then
				local ring = false
				for k = i, j - 1 do if onRing(raw[k]) then ring = true break end end
				if not ring and (j - i) * 2 < 90 then
					local A, B = out[i - 1], out[j]
					local dA = i > 2 and flat(out[i - 1] - out[i - 2]) or dir[i - 1]
					local dB = j < n and flat(out[j + 1] - out[j]) or dir[j]
					dA = dA.Magnitude > 0.01 and dA.Unit or dir[i - 1]
					dB = dB.Magnitude > 0.01 and dB.Unit or dir[j]
					local L = (flat(B) - flat(A)).Magnitude * 0.55
					local c1, c2 = A + dA * L, B - dB * L
					local m = j - i + 1
					for k = i, j - 1 do out[k] = bezier(A, c1, c2, B, (k - i + 1) / m) end
				end
			end
			i = j
		else
			i += 1
		end
	end
	-- 4. on the road surface, and fewer pieces on straight bits
	local final = { surfaceAt(out[1]) }
	for k = 2, n do
		local p = surfaceAt(out[k])
		if #final >= 2 and k < n then
			local a, b = final[#final - 1], final[#final]
			local d1, d2 = flat(b - a), flat(p - b)
			if d1.Magnitude > 0.01 and d2.Magnitude > 0.01 and d1.Unit:Dot(d2.Unit) > 0.9995 and math.abs((p.Y - b.Y) - (b.Y - a.Y)) < 0.05 and (flat(p) - flat(a)).Magnitude < 24 then
				final[#final] = p
				continue
			end
		end
		table.insert(final, p)
	end
	return final
end
local function seg(i)
	local p = pathParts[i]
	if not p then
		p = new("Part", { Name = "PathSeg", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = PATH_COL, Transparency = 0.25 }, pathFolder)
		pathParts[i] = p
	end
	return p
end
local function drawPath(pts)
	local n = 0
	if pts then
		local done = 0
		for i = 2, #pts do
			local a, b = pts[i - 1], pts[i]
			local len = (Vector3.new(b.X, 0, b.Z) - Vector3.new(a.X, 0, a.Z)).Magnitude
			if len > 0.05 then
				n += 1
				local p = seg(n)
				a = a + Vector3.new(0, 0.3, 0); b = b + Vector3.new(0, 0.3, 0)
				p.Size = Vector3.new(PATH_W, 0.12, (b - a).Magnitude + 0.6)
				p.CFrame = CFrame.lookAt((a + b) / 2, b)
				p.Transparency = 0.25
				done += len
				if done > 260 then break end -- only the next part of the way
			end
		end
	end
	for i = n + 1, #pathParts do pathParts[i].Transparency = 1 end
end
local bay = { parts = {}, cf = nil, size = nil }
for i = 1, 4 do bay.parts[i] = new("Part", { Name = "BayEdge", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = YELLOW }, nil) end
local function carFootprintInside(car, cf, size)
	local ch = car:FindFirstChild("Chassis") or car.PrimaryPart
	if not ch then return false end
	local half = Vector3.new(3.1 - 1.6, 0, 6.7 - 1.6) -- same as the examiner (FOOT_HALF minus the parking margin)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local p = ch.CFrame:PointToWorldSpace(Vector3.new(sx * half.X, 0, sz * half.Z))
			local l = cf:PointToObjectSpace(p)
			if math.abs(l.X) > size.X / 2 or math.abs(l.Z) > size.Z / 2 then return false end
		end
	end
	return true
end
RunService.Heartbeat:Connect(function()
	local car = target and myCar()
	local ch = car and (car:FindFirstChild("Chassis") or car.PrimaryPart)
	if not ch then
		pathFolder.Parent = nil
		for _, p in bay.parts do p.Parent = nil end
		return
	end
	-- path: re-plan about once a second, or at once when the target changes
	local now = os.clock()
	local pos = ch.Position
	if target ~= pathTarget or now - pathAt > 1 then
		pathAt, pathTarget = now, target
		local look = ch.CFrame.LookVector * Vector3.new(1, 0, 1)
		look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
		if pathHidden then
			drawPath(nil)
		else
			-- leg by leg: you -> the place the examiner wants -> the next one or two after it
			local stops = { target }
			for _, v in pathVia do if (flat(v) - flat(stops[#stops])).Magnitude > 8 then table.insert(stops, v) end end
			local all = { pos }
			local from, dir, total = pos, look, 0
			for _, to in stops do
				local legD = (flat(to) - flat(from)).Magnitude
				if legD > 3 then
					local ok, pts = false, nil
					if legD > 25 and not inDrivingCentre(from) and not inDrivingCentre(to) then ok, pts = pcall(RouteFinder.find, from, dir, to) end
					if not (ok and routeOk(pts, from, to)) then pts = geomLeg(from, dir, to) end
					for k = 2, #pts do table.insert(all, pts[k]) end
					if (flat(pts[#pts]) - flat(to)).Magnitude > 3 then table.insert(all, to) end
					local d2 = flat(to) - flat(all[math.max(1, #all - 1)])
					if d2.Magnitude > 0.5 then dir = d2.Unit end
					total += legD
					from = to
					if total > 260 then break end
				end
			end
			if #all > 1 then drawPath(shapePath(all)) else drawPath(nil) end
		end
	end
	pathFolder.Parent = workspace.CurrentCamera
	-- parking bay outline
	if bay.cf then
		local inside = carFootprintInside(car, bay.cf, bay.size)
		local col = inside and Color3.fromRGB(70, 230, 100) or YELLOW
		local y = bay.cf.Position.Y - bay.size.Y / 2 + 0.35
		local c = CFrame.new(bay.cf.Position.X, y, bay.cf.Position.Z) * bay.cf.Rotation
		local hx, hz = bay.size.X / 2, bay.size.Z / 2
		local edges = { { CFrame.new(0, 0, -hz), Vector3.new(bay.size.X, 0.15, 0.35) }, { CFrame.new(0, 0, hz), Vector3.new(bay.size.X, 0.15, 0.35) },
			{ CFrame.new(-hx, 0, 0), Vector3.new(0.35, 0.15, bay.size.Z) }, { CFrame.new(hx, 0, 0), Vector3.new(0.35, 0.15, bay.size.Z) } }
		for i, e in edges do
			local p = bay.parts[i]
			p.CFrame = c * e[1]
			p.Size = e[2]
			p.Color = col
			p.Parent = workspace.CurrentCamera
		end
	else
		for _, p in bay.parts do p.Parent = nil end
	end
end)

---------------------------------------------------------------- result sheet
local sheet = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, 440), BackgroundColor3 = Color3.fromRGB(245, 243, 235), Visible = false }, gui)
corner(sheet, 14)
new("UIScale", { Name = "Scale" }, sheet)
label(sheet, { Text = "DRIVING TEST RESULT", Font = Enum.Font.GothamBlack, TextSize = 20, TextColor3 = Color3.fromRGB(30, 30, 30), Position = UDim2.fromOffset(22, 14), Size = UDim2.new(1, -44, 0, 26) })
local sheetTitle = label(sheet, { Text = "", TextSize = 15, TextColor3 = Color3.fromRGB(80, 80, 80), Position = UDim2.fromOffset(22, 40), Size = UDim2.new(1, -44, 0, 20) })
local sheetResult = label(sheet, { Text = "", Font = Enum.Font.GothamBlack, TextSize = 40, Position = UDim2.fromOffset(22, 62), Size = UDim2.new(1, -44, 0, 48) })
local sheetSummary = label(sheet, { Text = "", TextSize = 15, TextColor3 = Color3.fromRGB(40, 40, 40), Position = UDim2.fromOffset(22, 110), Size = UDim2.new(1, -44, 0, 58), TextYAlignment = Enum.TextYAlignment.Top })
local sheetList = new("ScrollingFrame", { VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar, Position = UDim2.fromOffset(22, 172), Size = UDim2.new(1, -44, 1, -242), BackgroundColor3 = Color3.fromRGB(230, 228, 218), BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, sheet)
corner(sheetList, 8)
pad(sheetList, 8)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, sheetList)
local sheetOk = button(sheet, { Text = "OK", Position = UDim2.new(0.5, -90, 1, -58), Size = UDim2.fromOffset(180, 44) })
sheetOk.Activated:Connect(function()
	sheet.Visible = false
	pcall(function() testFunction:InvokeServer("CloseResult") end)
end)
-- (2026-11-17) after a fail: a big "Try again" button that books the same test straight away
local lastTestId = nil
local lastPractice = false
local retryBtn = button(sheet, { Text = "🔁 Try again", Position = UDim2.new(0.5, 6, 1, -58), Size = UDim2.fromOffset(180, 44), Visible = false })
retryBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 70)
local retrying = false
retryBtn.Activated:Connect(function()
	if retrying or not lastTestId then return end
	retrying = true
	retryBtn.Text = "Starting..."
	pcall(function() testFunction:InvokeServer("CloseResult") end)
	task.wait(1.2)
	local res
	for _ = 1, 3 do
		local ok, r = pcall(function() return testFunction:InvokeServer(lastPractice and "Practice" or "Book", lastTestId) end)
		res = ok and r or nil
		if res and res.ok then break end
		task.wait(0.8)
	end
	sheet.Visible = false
	retryBtn.Text = "🔁 Try again"
	retrying = false
	if not (res and res.ok) then comment((res and res.message) or "Book the test again at reception.", "comment") end
end)
-- confetti for a pass
local function confetti()
	local holder = new("Frame", { Name = "Confetti", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 50 }, sheet.Parent)
	local cols = { Color3.fromRGB(255, 205, 60), Color3.fromRGB(80, 200, 120), Color3.fromRGB(80, 160, 255), Color3.fromRGB(255, 110, 140), Color3.fromRGB(200, 120, 255) }
	local TS = game:GetService("TweenService")
	for i = 1, 70 do
		local f = new("Frame", { BorderSizePixel = 0, BackgroundColor3 = cols[i % #cols + 1], Size = UDim2.fromOffset(math.random(6, 11), math.random(10, 16)),
			Position = UDim2.new(math.random(), 0, 0, -20 - math.random(0, 200)), Rotation = math.random(0, 360), ZIndex = 50 }, holder)
		TS:Create(f, TweenInfo.new(2.2 + math.random() * 1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.new(f.Position.X.Scale + (math.random() - 0.5) * 0.2, 0, 1, 40), Rotation = f.Rotation + math.random(-360, 360) }):Play()
	end
	task.delay(4.5, function() holder:Destroy() end)
end

-- clearer marking (creator 2026-11-14): same mistakes grouped ("x3"), biggest first, a points bar,
-- and up to 3 short tips for the biggest mistakes
local TIPS = {
	{ "signal", "Signal before every turn." }, { "indicat", "Signal before every turn." },
	{ "speed", "Watch the speed sign." }, { "fast", "Watch the speed sign." },
	{ "kerb", "Take corners a bit wider." }, { "cone", "Go slower through the cones." },
	{ "stop line", "Stop right at the white line." }, { "zebra", "Stop for people at crossings." },
	{ "crossing", "Stop for people at crossings." }, { "red light", "Stop when the light is red." },
	{ "seatbelt", "Belt on before you drive." }, { "belt", "Belt on before you drive." },
	{ "stall", "Release the clutch slowly." }, { "centre line", "Keep left of the middle line." },
	{ "jolt", "Brake gently and early." }, { "emergency", "Brake hard as soon as you hear it." },
	{ "handbrake", "Release the handbrake first." }, { "hesitat", "Go when the road is clear." },
	{ "wrong turn", "Follow the yellow arrow." }, { "pavement", "Keep all wheels on the road." },
	{ "bump", "Leave more space around cars." }, { "yellow box", "Wait until the box is clear." },
	{ "parked", "Park facing the right way." }, { "person", "Always look out for people." },
}
local function tipFor(text)
	local t = text:lower()
	for _, e in TIPS do if t:find(e[1], 1, true) then return e[2] end end
	return nil
end

local function showResult(r)
	local vs = workspace.CurrentCamera.ViewportSize
	sheet.Scale.Scale = math.min(1, (vs.X - 20) / 520, (vs.Y - 40) / 440)
	sheetTitle.Text = r.title .. "   -   time " .. string.format("%d:%02d", r.time // 60, r.time % 60)
	sheetResult.Text = r.practice and (r.passed and "PRACTICE DONE" or "PRACTICE ENDED") or (r.passed and "PASS" or "FAIL")
	sheetResult.TextColor3 = r.passed and Color3.fromRGB(30, 140, 60) or Color3.fromRGB(190, 30, 30)
	local s = r.practice and "Practice run - no points. Here's what to work on:" or ("Demerit points: " .. r.points .. " (fail above " .. r.limit .. ")")
	if r.failReason then s ..= "\nReason: " .. r.failReason end
	if r.passed then s ..= "\nThe licence has been added. Well done!" end
	if r.unlockedCar then s ..= "\n🎁 FREE CAR: " .. r.unlockedCar .. " - find it in My Cars!" end
	if r.passed and r.hardcoreUnlocked then s ..= "  Hardcore clutch mode unlocked (at reception)!" end
	if r.reward then
		local cash = r.reward.cash and r.reward.cash > 0 and ("+$" .. r.reward.cash .. "  ") or ""
		s ..= "\nReward: " .. cash .. "+" .. (r.reward.xp or 0) .. " XP" .. (r.reward.first and "  (first-try bonus!)" or "")
	end
	sheetSummary.Text = s
	for _, c in sheetList:GetChildren() do if c:IsA("TextLabel") or c.Name == "PointsBar" then c:Destroy() end end
	if #r.faults == 0 then
		label(sheetList, { Text = "No faults - perfect drive!", TextColor3 = Color3.fromRGB(30, 120, 50), Size = UDim2.new(1, 0, 0, 22), Font = Enum.Font.GothamBold })
	end
	-- group the same mistake together; order: instant fails, then most points, then warnings
	local groups, order = {}, {}
	for _, f in r.faults do
		local key = tostring(f.pts) .. "|" .. f.text
		local g = groups[key]
		if not g then g = { pts = f.pts, text = f.text, n = 0 }; groups[key] = g; table.insert(order, g) end
		g.n += 1
	end
	local function weight(g)
		if g.pts == "FAIL" then return 1e6 end
		if g.pts == "WARN" then return -1 end
		return (tonumber(g.pts) or 0) * g.n
	end
	table.sort(order, function(a, b) return weight(a) > weight(b) end)
	-- points bar: how close to the fail mark
	if #r.faults > 0 then
		local bar = new("Frame", { LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 14), BackgroundColor3 = Color3.fromRGB(205, 202, 190), BorderSizePixel = 0 }, sheetList)
		corner(bar, 7)
		local frac = math.clamp(r.points / math.max(1, r.limit), 0, 1)
		local fill = new("Frame", { Size = UDim2.fromScale(frac, 1), BackgroundColor3 = frac < 0.6 and Color3.fromRGB(60, 170, 80) or frac <= 1 and r.passed and Color3.fromRGB(230, 160, 30) or Color3.fromRGB(200, 50, 40), BorderSizePixel = 0 }, bar)
		corner(fill, 7)
		bar.Name = "PointsBar"
	end
	local tips, seen = {}, {}
	for i, g in order do
		local head = g.pts == "FAIL" and "FAIL" or g.pts == "WARN" and "tip" or ("+" .. ((tonumber(g.pts) or 0) * g.n))
		local times = g.n > 1 and ("  (x" .. g.n .. ")") or ""
		label(sheetList, { LayoutOrder = i, Text = head .. "    " .. g.text .. times, TextColor3 = g.pts == "FAIL" and Color3.fromRGB(180, 20, 20) or g.pts == "WARN" and Color3.fromRGB(150, 110, 20) or Color3.fromRGB(40, 40, 40), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 15, TextWrapped = true })
		local tip = g.pts ~= "WARN" and tipFor(g.text)
		if tip and not seen[tip] and #tips < 3 then seen[tip] = true; table.insert(tips, tip) end
	end
	if #tips > 0 then
		label(sheetList, { LayoutOrder = 1000, Text = (r.passed and "Next time:" or "To pass next time:"), Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(30, 80, 160), Size = UDim2.new(1, 0, 0, 22), TextSize = 15 })
		for i, t in tips do
			label(sheetList, { LayoutOrder = 1000 + i, Text = "•  " .. t, TextColor3 = Color3.fromRGB(30, 80, 160), Size = UDim2.new(1, 0, 0, 20), TextSize = 15 })
		end
	end
	lastTestId = r.id
	lastPractice = r.practice == true
	retryBtn.Visible = (r.practice or not r.passed) and r.id ~= nil
	sheetOk.Position = retryBtn.Visible and UDim2.new(0.5, -186, 1, -58) or UDim2.new(0.5, -90, 1, -58)
	sheetOk.BackgroundColor3 = retryBtn.Visible and Color3.fromRGB(110, 114, 126) or Color3.fromRGB(40, 150, 70)
	sheet.Visible = true
	if r.passed and not r.practice then confetti() end
end

---------------------------------------------------------------- events from the server
local status = {}
-- phones have no keyboard: use the on-screen button names in the examiner's words
local UIS = game:GetService("UserInputService")
local TOUCH = (UIS.TouchEnabled and not UIS.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true
local function touchText(text)
	if not TOUCH or type(text) ~= "string" then return text end
	for _, sw in { { "%(B%)", "(Belt)" }, { "%(Y%)", "(Engine)" }, { "%(F%)", "(P)" }, { "%(Q%)", "(G-)" }, { "%(E%)", "(G+)" }, { "%(Z%)", "(◀)" }, { "%(C%)", "(▶)" } } do
		text = text:gsub(sw[1], sw[2])
	end
	return text
end

testEvent.OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "Instruction" or kind == "Examiner" then a = touchText(a) end
	if kind == "OpenDesk" then
		openDesk()
	elseif kind == "Started" then
		desk.Visible = false
		hud.Visible = true
		hudTitle.Text = "TEST: " .. a.title
		hudPoints.Text = "Points 0 / " .. a.limit
		sheet.Visible = false
	elseif kind == "Instruction" then
		showBanner(a, 7)
		hudStep.Text = a
		target = b
		pathVia = (typeof(c) == "table" and c.nxt) or {}
		pathHidden = typeof(c) == "table" and c.noPath == true
		pathTarget = nil -- re-plan straight away
	elseif kind == "Examiner" then
		if b == "stop" then return end
		comment(a, b)
	elseif kind == "ParkZone" then
		bay.cf, bay.size = a, b
	elseif kind == "Stop" then
		stopFlash.Visible = true
		stopSound:Play()
		task.delay(1.6, function() stopFlash.Visible = false end)
	elseif kind == "Status" then
		status = a
		hudTitle.Text = "TEST: " .. a.title .. "   (step " .. a.step .. "/" .. a.steps .. ")"
		hudPoints.Text = "Points " .. a.points .. " / " .. a.limit
		hudPoints.TextColor3 = a.points > a.limit * 0.6 and Color3.fromRGB(255, 120, 120) or WHITE
	elseif kind == "Result" then
		target = nil
		bay.cf = nil
		status = {}
		showResult(a)
	elseif kind == "Ended" then
		target = nil
		bay.cf = nil
		status = {}
		hud.Visible = false
		banner.Visible = false
	end
end)

-- course / parking timer
RunService.Heartbeat:Connect(function()
	if status.deadline then
		local left = status.deadline - workspace:GetServerTimeNow()
		hudTimer.Text = string.format("%.0f s", math.max(0, left))
		hudTimer.TextColor3 = left < 10 and RED or YELLOW
	else
		hudTimer.Text = ""
	end
end)
