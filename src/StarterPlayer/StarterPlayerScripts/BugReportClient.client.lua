-- BugReportClient (creator 2026-11-18): a "🐞 Report a bug" button on the big map (M / MAP) opens a small
-- form. The report is saved with where you are (BugReportServer). The game's owner also gets a "Reports" tab
-- with the newest reports, so problems can be found and fixed after launch.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("BugReport", 30)
if not remote then return end
local TOUCH = (UIS.TouchEnabled and not UIS.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true
local DARK = Color3.fromRGB(22, 24, 30)
local GOLD = Color3.fromRGB(255, 205, 60)

local pg = player:WaitForChild("PlayerGui")
local mapGui = pg:WaitForChild("BigMap", 30)
local mapFrame = mapGui and mapGui:WaitForChild("Map", 10)

local gui = Instance.new("ScreenGui")
gui.Name = "BugReport"
gui.ResetOnSpawn = false
gui.DisplayOrder = 30
gui.IgnoreGuiInset = true
gui.Parent = pg

local function corner(o, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = o end
local function text(parent, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1; t.Font = Enum.Font.GothamBold; t.TextColor3 = Color3.new(1, 1, 1); t.TextSize = 14
	t.TextXAlignment = Enum.TextXAlignment.Left
	for k, v in props do t[k] = v end
	t.Parent = parent
	return t
end
local function btn(parent, label, colour, props)
	local b = Instance.new("TextButton")
	b.Text = label; b.Font = Enum.Font.GothamBold; b.TextSize = 15; b.TextColor3 = Color3.new(1, 1, 1)
	b.BackgroundColor3 = colour; b.AutoButtonColor = true
	for k, v in props do b[k] = v end
	b.Parent = parent
	corner(b, 8)
	return b
end

-- the panel
local W, H = 420, 330
local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5); panel.Position = UDim2.fromScale(0.5, 0.5); panel.Size = UDim2.fromOffset(W, H)
panel.BackgroundColor3 = DARK; panel.BackgroundTransparency = 0.04; panel.Visible = false; panel.Parent = gui
corner(panel, 14)
local st = Instance.new("UIStroke", panel); st.Color = GOLD; st.Thickness = 2; st.Transparency = 0.35
local sc = Instance.new("UIScale", panel)
local function fit()
	local vp = workspace.CurrentCamera.ViewportSize
	sc.Scale = math.min(1, (vp.X - 20) / W, (vp.Y - 20) / H)
end
text(panel, { Text = "🐞 REPORT A BUG", Font = Enum.Font.GothamBlack, TextSize = 20, TextColor3 = GOLD, Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -70, 0, 26) })
local close = btn(panel, "X", Color3.fromRGB(70, 74, 88), { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(34, 30) })
close.Activated:Connect(function() panel.Visible = false end)

-- send page
local sendPage = Instance.new("Frame"); sendPage.BackgroundTransparency = 1; sendPage.Position = UDim2.fromOffset(0, 44); sendPage.Size = UDim2.new(1, 0, 1, -44); sendPage.Parent = panel
text(sendPage, { Text = "What went wrong? Where were you? We'll send your position too.", TextWrapped = true, TextSize = 13, TextColor3 = Color3.fromRGB(200, 205, 220), Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 0, 34) })
local box = Instance.new("TextBox")
box.Position = UDim2.fromOffset(16, 40); box.Size = UDim2.new(1, -32, 0, 150)
box.BackgroundColor3 = Color3.fromRGB(40, 44, 54); box.TextColor3 = Color3.new(1, 1, 1); box.PlaceholderText = "e.g. My car fell through the road by the big tower..."
box.PlaceholderColor3 = Color3.fromRGB(140, 145, 160); box.Font = Enum.Font.Gotham; box.TextSize = 15; box.Text = ""
box.TextWrapped = true; box.MultiLine = true; box.ClearTextOnFocus = false; box.TextXAlignment = Enum.TextXAlignment.Left; box.TextYAlignment = Enum.TextYAlignment.Top
box.Parent = sendPage
corner(box, 8)
local pad = Instance.new("UIPadding", box); pad.PaddingLeft = UDim.new(0, 8); pad.PaddingTop = UDim.new(0, 6); pad.PaddingRight = UDim.new(0, 8)
local status = text(sendPage, { Text = "", TextSize = 13, TextWrapped = true, Position = UDim2.fromOffset(16, 196), Size = UDim2.new(1, -170, 0, 40) })
local send = btn(sendPage, "Send", Color3.fromRGB(40, 150, 70), { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 200), Size = UDim2.fromOffset(130, 40) })
local sending = false
send.Activated:Connect(function()
	if sending then return end
	sending = true
	send.Text = "Sending..."
	local ok, a, b = pcall(function() return remote:InvokeServer("Send", box.Text) end)
	sending = false
	send.Text = "Send"
	if ok and a then
		box.Text = ""
		status.TextColor3 = Color3.fromRGB(110, 220, 130)
		status.Text = b
		task.delay(2.5, function() panel.Visible = false; status.Text = "" end)
	else
		status.TextColor3 = Color3.fromRGB(255, 140, 130)
		status.Text = ok and tostring(b) or "Couldn't send right now."
	end
end)

-- owner page (newest reports)
local listPage = Instance.new("ScrollingFrame")
listPage.BackgroundTransparency = 1; listPage.Position = UDim2.fromOffset(12, 84); listPage.Size = UDim2.new(1, -24, 1, -96)
listPage.CanvasSize = UDim2.new(); listPage.AutomaticCanvasSize = Enum.AutomaticSize.Y; listPage.ScrollBarThickness = 6; listPage.Visible = false; listPage.Parent = panel
local ll = Instance.new("UIListLayout", listPage); ll.Padding = UDim.new(0, 6)
local tabs
local function showList()
	for _, c in listPage:GetChildren() do if c:IsA("TextLabel") then c:Destroy() end end
	local ok, okList, list = pcall(function() return remote:InvokeServer("List") end)
	if not ok or not okList then text(listPage, { Text = "Couldn't load reports.", Size = UDim2.new(1, 0, 0, 20) }) return end
	if #list == 0 then text(listPage, { Text = "No reports yet. 🎉", Size = UDim2.new(1, 0, 0, 20) }) return end
	for i, r in list do
		local when = os.date("%d %b %H:%M", r.t)
		text(listPage, { LayoutOrder = i, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, -8, 0, 0), TextWrapped = true, TextSize = 13, RichText = false,
			Text = string.format("%s · %s · at %s · %s%s · v%s\n%s", when, r.user, r.pos, r.car, r.test and " (test)" or "", tostring(r.ver), r.text) })
	end
end
task.spawn(function()
	local ok, owner = pcall(function() return remote:InvokeServer("IsOwner") end)
	if not (ok and owner) then return end
	panel.Size = UDim2.fromOffset(W, H + 40)
	sendPage.Position = UDim2.fromOffset(0, 84); sendPage.Size = UDim2.new(1, 0, 1, -84)
	local t1 = btn(panel, "Send a report", Color3.fromRGB(60, 110, 170), { Position = UDim2.fromOffset(16, 44), Size = UDim2.fromOffset(140, 30), TextSize = 13 })
	local t2 = btn(panel, "Reports (owner)", Color3.fromRGB(70, 74, 88), { Position = UDim2.fromOffset(164, 44), Size = UDim2.fromOffset(150, 30), TextSize = 13 })
	t1.Activated:Connect(function() sendPage.Visible, listPage.Visible = true, false end)
	t2.Activated:Connect(function() sendPage.Visible, listPage.Visible = false, true; showList() end)
end)

local function open()
	fit()
	sendPage.Visible, listPage.Visible = true, false
	status.Text = ""
	panel.Visible = true
end

-- the button on the big map (bottom-left, above the help line)
if mapFrame then
	local b = btn(mapFrame, "🐞 Report a bug", Color3.fromRGB(150, 60, 50), { Name = "BugButton", AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, TOUCH and -34 or -38), Size = UDim2.fromOffset(TOUCH and 130 or 150, TOUCH and 30 or 34), TextSize = TOUCH and 13 or 15, ZIndex = 6 })
	b.Activated:Connect(open)
	-- closing the map closes the report panel too (so it never sits over the driving buttons)
	local function mapClosed() if not (mapGui.Enabled and mapFrame.Visible) then panel.Visible = false end end
	mapGui:GetPropertyChangedSignal("Enabled"):Connect(mapClosed)
	mapFrame:GetPropertyChangedSignal("Visible"):Connect(mapClosed)
end
