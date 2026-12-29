-- AdminClient: the admin panel. F2 (or the small "Admin" button, top-left) opens / closes it.
-- It only opens if the server (AdminServer) says you're the owner or an admin; the server also checks
-- every button press, so nobody else can use it.
-- Layout: tabs along the top (Players · Tests · Cars · World · Tools · Admins), a "Quick" strip with the
-- last few buttons you used, and a line at the bottom saying what just happened. Risky buttons ask first.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("AdminRemote")

local WHITE = Color3.new(1, 1, 1)
local C = {
	bg = Color3.fromRGB(18, 20, 26), panel = Color3.fromRGB(30, 34, 44), btn = Color3.fromRGB(55, 60, 75),
	green = Color3.fromRGB(40, 120, 72), red = Color3.fromRGB(160, 52, 52), blue = Color3.fromRGB(50, 84, 150),
	purple = Color3.fromRGB(118, 56, 146), gold = Color3.fromRGB(255, 205, 40), grey = Color3.fromRGB(160, 165, 178),
}
local TOUCH = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(p, r) new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, p) end

local gui, frame, tabBar, quickBar, content, status, confirmBox
local data = nil
local currentTab = "Players"
local target = nil -- chosen player's name (nil = me)
local recent = {} -- quick strip: { label, action, a, b }

local function call(action, a, b)
	local ok, res = pcall(function() return remote:InvokeServer(action, a, b) end)
	if not ok or not res then return nil end
	if res.isAdmin == false then return nil end
	return res
end

local rebuild
local function remember(label, action, a, b)
	for i = #recent, 1, -1 do if recent[i].label == label then table.remove(recent, i) end end
	table.insert(recent, 1, { label = label, action = action, a = a, b = b })
	while #recent > 5 do table.remove(recent) end
end

local function run(label, action, a, b, quick)
	status.Text = "Working..."
	status.TextColor3 = C.grey
	local res = call(action, a, b)
	if not res then status.Text = "No permission" status.TextColor3 = Color3.fromRGB(255, 120, 120) return end
	status.Text = res.message or ""
	status.TextColor3 = res.ok and Color3.fromRGB(130, 230, 140) or Color3.fromRGB(255, 120, 120)
	if res.ok and quick ~= false then remember(label, action, a, b) end
	if res.data then data = res.data end
	rebuild()
	if action == "StartTest" and res.ok then frame.Visible = false end
end

-- risky buttons ask first
local function ask(question, onYes)
	confirmBox.Visible = true
	confirmBox.Question.Text = question
	local yes, no = confirmBox.Yes, confirmBox.No
	local c1, c2
	c1 = yes.Activated:Connect(function() c1:Disconnect(); c2:Disconnect(); confirmBox.Visible = false; onYes() end)
	c2 = no.Activated:Connect(function() c1:Disconnect(); c2:Disconnect(); confirmBox.Visible = false end)
end

---------------------------------------------------------------- building blocks for a tab
local order = 0
local function header(text)
	order += 1
	new("TextLabel", { LayoutOrder = order, Size = UDim2.new(1, -8, 0, 22), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 14, TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Left, Text = text }, content)
end
local function note(text, colour)
	order += 1
	new("TextLabel", { LayoutOrder = order, Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 13, TextWrapped = true, TextColor3 = colour or WHITE, TextXAlignment = Enum.TextXAlignment.Left, Text = text }, content)
end
local function row(cellW)
	order += 1
	local r = new("Frame", { LayoutOrder = order, Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, content)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(cellW or 146, TOUCH and 40 or 34), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, r)
	return r
end
local function btn(parent, text, colour, fn)
	local b = new("TextButton", { Text = text, Font = Enum.Font.GothamBold, TextSize = 13, TextWrapped = true, TextColor3 = WHITE, BackgroundColor3 = colour or C.btn, AutoButtonColor = true }, parent)
	corner(b, 6)
	b.Activated:Connect(fn)
	return b
end
local function pretty(s) return (s:gsub("(%l)(%u)", "%1 %2")) end
local function input(placeholder, keep)
	order += 1
	local box = new("TextBox", { LayoutOrder = order, Size = UDim2.new(1, -8, 0, 32), PlaceholderText = placeholder, Text = keep or "", ClearTextOnFocus = false, Font = Enum.Font.Gotham, TextSize = 14, TextColor3 = WHITE, PlaceholderColor3 = C.grey, BackgroundColor3 = C.panel }, content)
	corner(box, 6)
	return box
end
local function cash(n)
	local s = tostring(math.floor(n or 0))
	repeat local k; s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
	return "$" .. s
end
local amountText, xzText, announceTextBox = "", "", "" -- (kept between redraws)

---------------------------------------------------------------- the tabs
local TABS = { "Players", "Tests", "Cars", "World", "Tools", "Admins" }
local build = {}

function build.Players()
	header("CHOOSE A PLAYER")
	local r = row(140)
	for _, p in data.players do
		local chosen = (target == nil and p.me) or target == p.name
		local label = (p.me and "Me (" .. p.name .. ")" or p.name) .. (p.owner and " \u{2605}" or p.admin and " \u{2606}" or "")
		btn(r, label, chosen and C.blue or C.btn, function() target = (not p.me) and p.name or nil; rebuild() end)
	end
	local tname = target or player.Name
	local info
	for _, p in data.players do if p.name == tname then info = p end end
	if not info then target = nil; tname = player.Name end
	note("Licences: " .. ((info and info.licences ~= "") and info.licences or "none"), C.grey)
	header("LICENCES FOR " .. string.upper(tname))
	r = row()
	btn(r, "Give ALL car licences", C.green, function() run("All licences > " .. tname, "Grant", tname, "ALL") end)
	btn(r, "Remove all licences", C.red, function() ask("Remove ALL licences from " .. tname .. "?", function() run("", "Clear", tname, nil, false) end) end)
	for _, t in data.tests do btn(r, "Give " .. t.name, nil, function() run("Give " .. t.name .. " > " .. tname, "Grant", tname, t.id) end) end
	-- (20 Nov, creator) money, XP and cars - (29 Nov) the owner and every admin
	if (data.isOwner or data.full) and info then
		header("MONEY FOR " .. string.upper(tname) .. "   (now " .. cash(info.money) .. ")")
		local box = input("Amount, e.g. 50000", amountText)
		box:GetPropertyChangedSignal("Text"):Connect(function() amountText = box.Text end)
		local function amt() return tonumber((box.Text:gsub("[,%$%s]", ""))) end
		r = row(110)
		btn(r, "Give", C.green, function() local n = amt(); if n then run("Give " .. cash(n) .. " > " .. tname, "Money", tname, { mode = "give", amount = n }) end end)
		btn(r, "Take", C.red, function() local n = amt(); if n then ask("Take " .. cash(n) .. " from " .. tname .. "?", function() run("", "Money", tname, { mode = "take", amount = n }, false) end) end end)
		btn(r, "Set to", C.blue, function() local n = amt(); if n then ask("Set " .. tname .. "'s money to " .. cash(n) .. "?", function() run("", "Money", tname, { mode = "set", amount = n }, false) end) end end)
		r = row(110)
		for _, n in { 10000, 100000, 1000000 } do
			btn(r, "+" .. cash(n), C.green, function() run("+" .. cash(n) .. " > " .. tname, "Money", tname, { mode = "give", amount = n }) end)
		end
		header("XP   (now Lv " .. tostring(info.level) .. ", " .. tostring(info.xp) .. " XP)")
		r = row(110)
		for _, n in { 500, 2500, 10000 } do
			btn(r, "+" .. n .. " XP", C.purple, function() run("+" .. n .. " XP > " .. tname, "GiveXP", tname, n) end)
		end
		local owned = {}
		for id in string.gmatch(info.owned or "", "[^,]+") do owned[id] = true end
		local count = 0
		for _ in owned do count += 1 end
		header("CARS   (" .. tname .. " owns " .. count .. " / " .. #(data.catalogue or {}) .. ")")
		note("Green = owned. Tap a car to give it, tap a green one to take it away.", C.grey)
		r = row()
		btn(r, "Give ALL cars", C.green, function() run("All cars > " .. tname, "GiveCar", tname, "ALL") end)
		btn(r, "Take ALL cars", C.red, function() ask("Take EVERY car from " .. tname .. "?", function() run("", "TakeCar", tname, "ALL", false) end) end)
		r = row(156)
		for _, c in data.catalogue or {} do
			local has = owned[c.id]
			btn(r, c.class .. "  " .. c.name .. (has and "  ✓" or ""), has and C.green or C.btn, function()
				if has then
					ask("Take the " .. c.name .. " from " .. tname .. "?", function() run("", "TakeCar", tname, c.id, false) end)
				else
					run("Give " .. c.name .. " > " .. tname, "GiveCar", tname, c.id)
				end
			end)
		end
	end
	-- (4 Dec) bikes: admins can ride every bike; give one to a player here
	if info and data.bikes and #data.bikes > 0 then
		local ob = {}
		for id in string.gmatch(info.ownedBikes or "", "[^,]+") do ob[id] = true end
		header("BIKES FOR " .. string.upper(tname))
		note("Green = given. Tap a bike to give it, tap a green one to take it away. Admins can ride every bike anyway.", C.grey)
		r = row(156)
		for _, bk in data.bikes do
			local has = ob[bk.id]
			btn(r, bk.name .. (has and "  ✓" or ""), has and C.green or C.btn, function()
				if has then
					ask("Take the " .. bk.name .. " from " .. tname .. "?", function() run("", "TakeBike", tname, bk.id, false) end)
				else
					run("Give " .. bk.name .. " > " .. tname, "GiveBike", tname, bk.id)
				end
			end)
		end
	end
	header("PLAYER")
	r = row()
	btn(r, "Send " .. (target or "me") .. " to spawn", C.blue, function() run("To spawn > " .. tname, "ToSpawn", tname) end)
	btn(r, "Respawn " .. (target or "me"), C.blue, function() run("Respawn " .. tname, "Respawn", tname) end)
	btn(r, "Free test drive again", C.blue, function() run("Test drive again > " .. tname, "FreeTestDrive", tname) end)
	if target then
		header("MOVE")
		r = row()
		btn(r, "Go to " .. target, C.blue, function() run("Go to " .. target, "GoTo", target) end)
		btn(r, "Bring " .. target, C.blue, function() run("Bring " .. target, "Bring", target) end)
		header("REMOVE FROM SERVER")
		r = row()
		btn(r, "Kick " .. target, C.red, function() local t = target; ask("Kick " .. t .. " from this server?", function() run("", "Kick", t, nil, false); target = nil end) end)
	end
end

function build.Tests()
	header("START ANY TEST FOR YOURSELF (no requirements)")
	local r = row()
	for _, t in data.tests do btn(r, t.name, C.green, function() run("Start " .. t.name, "StartTest", t.id) end) end
	btn(r, "End my test", C.red, function() run("End my test", "EndTest") end)
	note("Licences for any player are in the Players tab.", C.grey)
end

function build.Cars()
	header("GET A CAR (puts you in the driver's seat)")
	local r = row()
	for _, c in data.cars do
		local label = c.class .. " " .. c.transmission .. " (top " .. tostring(c.top) .. ")"
		btn(r, label, C.blue, function() run(c.class .. " " .. c.transmission, "SpawnCar", c.name) end)
	end
	if data.bikes and #data.bikes > 0 then
		header("GET A BIKE (admins only for now)")
		r = row()
		for _, bk in data.bikes do
			btn(r, bk.name, C.blue, function() run(bk.name, "SpawnBike", bk.id) end)
		end
	end
	header("MY CAR")
	r = row()
	btn(r, "Flip my car upright", C.green, function() run("Flip car", "FlipCar") end)
	btn(r, "Remove my car", C.red, function() run("Remove my car", "RemoveCar") end)
end

function build.World()
	header("TELEPORT  (if you're driving, your car comes too)")
	local r = row()
	for _, s in data.spots do btn(r, pretty(s), nil, function() run("Go: " .. pretty(s), "Teleport", s) end) end
	-- every place on the big map, grouped
	local groups, gorder = {}, {}
	for _, p in data.places or {} do
		if not groups[p.group] then groups[p.group] = {}; table.insert(gorder, p.group) end
		table.insert(groups[p.group], p)
	end
	for _, g in gorder do
		header(string.upper(g))
		r = row()
		for _, p in groups[g] do btn(r, p.label, nil, function() run("Go: " .. p.label, "Teleport", p.key) end) end
	end
	header("AI TRAFFIC FOR THE WHOLE SERVER (now: " .. tostring(data.traffic) .. ")")
	r = row(100)
	for _, lv in { "Off", "Low", "Medium", "High" } do
		btn(r, lv, lv == data.traffic and C.gold or (lv == "Off" and C.red or C.green), function() run("Traffic " .. lv, "Traffic", lv) end)
	end
	r = row()
	btn(r, "Clear all AI cars", C.red, function() ask("Remove every AI car now? (new ones drive in)", function() run("", "ClearTraffic", nil, nil, false) end) end)
end

function build.Tools()
	header("YOUR POSITION (tell Claude this when reporting a spot)")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local pos = root and root.Position or Vector3.zero
	order += 1
	new("TextBox", { LayoutOrder = order, Size = UDim2.new(1, -8, 0, 30), BackgroundColor3 = C.panel, ClearTextOnFocus = false, TextEditable = false, Font = Enum.Font.Code, TextSize = 15, TextColor3 = WHITE, Text = string.format("x %.0f, z %.0f", pos.X, pos.Z) }, content)
	note("Tap the box and copy (Ctrl+C) to share it.", C.grey)
	header("TELEPORT TO A POSITION (x, z)")
	local xz = input("e.g. 1410, 290", xzText)
	xz:GetPropertyChangedSignal("Text"):Connect(function() xzText = xz.Text end)
	local r0 = row()
	btn(r0, "Go there", C.blue, function()
		local x, z = xz.Text:match("(%-?[%d%.]+)%D+(%-?[%d%.]+)")
		if x then run("Go: " .. x .. ", " .. z, "TeleportXZ", tonumber(x), tonumber(z)) else status.Text = "Type x and z, like 1410, 290" end
	end)
	if data.isOwner or data.full then
		header("MESSAGE TO EVERYONE IN THIS SERVER")
		local ab = input("e.g. Race at the highway in 5 minutes!", announceTextBox)
		ab:GetPropertyChangedSignal("Text"):Connect(function() announceTextBox = ab.Text end)
		local r1 = row()
		btn(r1, "Send", C.purple, function() if ab.Text ~= "" then run("", "Announce", ab.Text, nil, false); announceTextBox = "" end end)
	end
	local s = data.stats or {}
	header("SERVER")
	local up = s.uptime or 0
	note(("Players: %d   AI cars: %d   People walking: %d\nPhysics: %d fps   Server up: %d min"):format(s.players or 0, s.aiCars or 0, s.pedestrians or 0, s.heartbeat or 0, math.floor(up / 60)))
	local r = row()
	btn(r, "Refresh", nil, function() run("", "Stats", nil, nil, false) end)
end

function build.Admins()
	if not data.isOwner then note("Only the owner can change admins.", C.grey) return end
	header("GIVE OR REMOVE ADMIN (type a username)")
	order += 1
	local box = new("TextBox", { LayoutOrder = order, Size = UDim2.new(1, -8, 0, 32), PlaceholderText = "Roblox username", Text = "", ClearTextOnFocus = false, Font = Enum.Font.Gotham, TextSize = 14, TextColor3 = WHITE, PlaceholderColor3 = C.grey, BackgroundColor3 = C.panel }, content)
	corner(box, 6)
	local r = row()
	btn(r, "Give admin", C.purple, function() if box.Text ~= "" then run("", "AddAdmin", box.Text, nil, false) end end)
	btn(r, "Remove admin", C.red, function() local n = box.Text; if n ~= "" then ask("Remove admin from " .. n .. "?", function() run("", "RemoveAdmin", n, nil, false) end) end end)
	header("ADMINS")
	if #data.admins == 0 then note("No admins yet (just you, the owner).", C.grey) end
	r = row()
	for _, a in data.admins do
		btn(r, "Remove " .. a.name, C.red, function() ask("Remove admin from " .. a.name .. "?", function() run("", "RemoveAdmin", a.id, nil, false) end) end)
	end
	if not data.saveWorks then
		note("The admin list can't be saved right now. It saves in the published game, or in Studio with Game Settings > Security > Enable Studio Access to API Services.", Color3.fromRGB(255, 170, 90))
	end
end

---------------------------------------------------------------- drawing
function rebuild()
	if not frame then return end
	-- tabs
	for _, c in tabBar:GetChildren() do if c:IsA("TextButton") then c:Destroy() end end
	for i, t in TABS do
		if t ~= "Admins" or data.isOwner then
			local b = new("TextButton", { LayoutOrder = i, Size = UDim2.fromOffset(TOUCH and 86 or 74, TOUCH and 36 or 30), Text = t, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = t == currentTab and Color3.new(0, 0, 0) or WHITE, BackgroundColor3 = t == currentTab and C.gold or C.btn, AutoButtonColor = true }, tabBar)
			corner(b, 6)
			b.Activated:Connect(function() currentTab = t; rebuild() end)
		end
	end
	-- quick strip
	for _, c in quickBar:GetChildren() do if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end end
	new("TextLabel", { LayoutOrder = 0, Size = UDim2.fromOffset(46, 26), BackgroundTransparency = 1, Text = "Quick:", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C.grey }, quickBar)
	if #recent == 0 then
		new("TextLabel", { LayoutOrder = 1, Size = UDim2.fromOffset(260, 26), BackgroundTransparency = 1, Text = "buttons you use will show up here", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = C.grey, TextXAlignment = Enum.TextXAlignment.Left }, quickBar)
	end
	for i, q in recent do
		local b = new("TextButton", { LayoutOrder = i, Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, Text = "  " .. q.label .. "  ", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, BackgroundColor3 = C.panel, AutoButtonColor = true }, quickBar)
		corner(b, 6)
		b.Activated:Connect(function() run(q.label, q.action, q.a, q.b) end)
	end
	-- content
	for _, c in content:GetChildren() do if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end end
	order = 0
	if currentTab == "Admins" and not data.isOwner then currentTab = "Players" end
	build[currentTab]()
end

local function buildGui()
	gui = new("ScreenGui", { Name = "AdminPanel", ResetOnSpawn = false, DisplayOrder = 20 }, player:WaitForChild("PlayerGui"))
	frame = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.new(0, 520, 1, -24), BackgroundColor3 = C.bg, BackgroundTransparency = 0.04 }, gui)
	corner(frame, 12)
	new("UISizeConstraint", { MaxSize = Vector2.new(520, 560) }, frame)
	new("TextLabel", { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -60, 0, 26), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 18, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Text = TOUCH and "ADMIN PANEL" or "ADMIN PANEL  (F2)" }, frame)
	local close = new("TextButton", { Position = UDim2.new(1, -44, 0, 8), Size = UDim2.fromOffset(34, 30), Text = "X", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = WHITE, BackgroundColor3 = Color3.fromRGB(70, 70, 80) }, frame)
	corner(close, 6)
	close.Activated:Connect(function() frame.Visible = false end)
	tabBar = new("ScrollingFrame", { Position = UDim2.fromOffset(12, 42), Size = UDim2.new(1, -24, 0, TOUCH and 44 or 36), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X }, frame)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, tabBar)
	local qy = TOUCH and 90 or 82
	quickBar = new("ScrollingFrame", { Position = UDim2.fromOffset(12, qy), Size = UDim2.new(1, -24, 0, 30), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X }, frame)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }, quickBar)
	local cy = qy + 36
	content = new("ScrollingFrame", { Position = UDim2.fromOffset(12, cy), Size = UDim2.new(1, -18, 1, -(cy + 40)), BackgroundColor3 = C.panel, BackgroundTransparency = 0.6, BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar }, frame)
	corner(content, 8)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, content)
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6) }, content)
	status = new("TextLabel", { Position = UDim2.new(0, 14, 1, -32), Size = UDim2.new(1, -28, 0, 24), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13, TextWrapped = true, TextColor3 = C.grey, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, frame)
	-- "are you sure?" box
	confirmBox = new("Frame", { Name = "Confirm", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(320, 140), BackgroundColor3 = Color3.fromRGB(40, 30, 30), Visible = false, ZIndex = 10 }, frame)
	corner(confirmBox, 10)
	new("UIStroke", { Color = Color3.fromRGB(255, 120, 120), Thickness = 2 }, confirmBox)
	new("TextLabel", { Name = "Question", Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, 64), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 16, TextWrapped = true, TextColor3 = WHITE, Text = "", ZIndex = 11 }, confirmBox)
	local yes = new("TextButton", { Name = "Yes", Position = UDim2.new(0, 14, 1, -52), Size = UDim2.new(0.5, -20, 0, 40), Text = "Yes", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = WHITE, BackgroundColor3 = C.red, ZIndex = 11 }, confirmBox)
	corner(yes, 8)
	local no = new("TextButton", { Name = "No", Position = UDim2.new(0.5, 6, 1, -52), Size = UDim2.new(0.5, -20, 0, 40), Text = "Cancel", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = WHITE, BackgroundColor3 = C.btn, ZIndex = 11 }, confirmBox)
	corner(no, 8)
end

local busy = false
local function toggle()
	if busy then return end
	if frame and frame.Visible then frame.Visible = false return end
	busy = true
	local res = call("Check")
	busy = false
	if not res then return end -- not an admin: nothing happens
	-- (24 Nov) the server had a problem building the panel: say so instead of silently doing nothing
	if res.ok == false and not res.players then
		pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", { Title = "Admin", Text = res.message or "The admin panel had a problem.", Duration = 6 }) end)
		return
	end
	data = res
	if not gui then buildGui() end
	rebuild()
	status.Text = ""
	frame.Visible = true
end

UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode ~= Enum.KeyCode.F2 then return end
	if UserInputService:GetFocusedTextBox() then return end
	toggle()
end)

-- (24 Nov) on many laptops F2 changes the screen brightness unless you hold Fn, so typing /admin in the chat
-- opens the panel too (only for the owner and admins: the server still decides)
task.spawn(function()
	local ok = pcall(function()
		local tcs = game:GetService("TextChatService")
		local folder = tcs:FindFirstChild("TextChatCommands") or tcs:WaitForChild("TextChatCommands", 10)
		if not folder then return end
		local cmd = Instance.new("TextChatCommand")
		cmd.Name = "AdminPanelCommand"
		cmd.PrimaryAlias = "/admin"
		cmd.Triggered:Connect(function(source)
			if source and source.UserId == player.UserId then toggle() end
		end)
		cmd.Parent = folder
	end)
	if not ok then warn("AdminClient: couldn't add the /admin chat command") end
end)

-- small "Admin" button (top-left, under the Traffic button) - only for the owner and admins.
-- Needed on phones, which have no F2 key.
task.spawn(function()
	local btnGui, b
	while true do
		local ok = call("Check") ~= nil
		if ok and not btnGui then
			btnGui = new("ScreenGui", { Name = "AdminButton", ResetOnSpawn = false, DisplayOrder = 19 }, player:WaitForChild("PlayerGui"))
			b = new("TextButton", {
				Position = UDim2.fromOffset(12, 44), Size = UDim2.fromOffset(70, 26), Text = "Admin", Font = Enum.Font.GothamBold, TextSize = 14,
				TextColor3 = WHITE, BackgroundColor3 = Color3.fromRGB(120, 40, 40), BackgroundTransparency = 0.25, AutoButtonColor = true,
			}, btnGui)
			corner(b, 6)
			b.Activated:Connect(toggle)
		elseif not ok and btnGui then
			btnGui:Destroy(); btnGui = nil -- admin was taken away
		end
		task.wait(60)
	end
end)
