-- LeaderboardClient: draws the leaderboard screens at the spawn plaza, just for this player.
-- Tap ALL-TIME / THIS WEEK / THIS SERVER to switch. If nobody taps, a screen switches every 10 s;
-- after a tap (or a scroll) it stays on your choice for 30 s.
-- (25 Nov) each list holds the top 100: scroll the list (mouse wheel, drag the bar, or swipe on a phone). (Each player's taps only change their own screens.)
-- Lists come from ReplicatedStorage.Leaderboards (made by ServerScriptService.LeaderboardServer).
-- The YOUR STATS screen shows this player's own numbers and all-time ranks.
-- Screens are parts tagged "LeaderboardScreen" with attribute LeaderboardKey (SpawnPlazaBuilder).

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local data = ReplicatedStorage:WaitForChild("Leaderboards")

local AUTO_SWITCH = 10
local HOLD_AFTER_TAP = 30
local ROW_H = 35

local BOARDS = {
	Distance = { title = "🚗 DISTANCE DRIVEN", views = { "AllTime", "Weekly", "Server" } },
	PlayTime = { title = "⏰ TIME PLAYED", views = { "AllTime", "Weekly", "Server" } },
	Cash = { title = "💰 RICHEST DRIVERS", views = { "AllTime", "Server" } },
	Jump = { title = "🚀 BIGGEST JUMP", views = { "AllTime", "Server" } }, -- (25 Nov) Rustvale screens
}
local VIEW_NAMES = { AllTime = "ALL-TIME", Weekly = "THIS WEEK", Server = "THIS SERVER" }
local YELLOW = Color3.fromRGB(255, 200, 40)
local RANK_COLOURS = { YELLOW, Color3.fromRGB(205, 210, 220), Color3.fromRGB(220, 145, 85) }
local GREY = Color3.fromRGB(170, 178, 200)

local function corner(parent, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r); c.Parent = parent end
local function text(parent, props, class)
	local l = Instance.new(class or "TextLabel")
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Font = Enum.Font.GothamBold
	for k, v in props do l[k] = v end
	l.Parent = parent
	return l
end

local function readList(key, view)
	local sv = data:FindFirstChild(key .. "_" .. view)
	if not sv or sv.Value == "" then return {} end
	local ok, list = pcall(function() return HttpService:JSONDecode(sv.Value) end)
	return ok and list or {}
end

local function surface(key)
	local g = Instance.new("SurfaceGui")
	g.Name = "Leaderboard_" .. key
	g.ResetOnSpawn = false
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 50 -- screen 16 x 9.5 studs = 800 x 475
	g.LightInfluence = 0
	g.MaxDistance = 250
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = playerGui
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(14, 18, 30)
	bg.BorderSizePixel = 0
	bg.Parent = g
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.fromRGB(34, 44, 78), Color3.fromRGB(12, 15, 26))
	grad.Parent = bg
	return g, bg
end

---------------------------------------------------------------- leaderboard screens
local refs = {} -- [key] = screen info

-- rows are made when a list first needs them (up to 100)
local function makeRow(ref, i)
	local row = Instance.new("Frame")
	row.Position = UDim2.fromOffset(0, (i - 1) * ROW_H)
	row.Size = UDim2.new(1, -16, 0, 32)
	row.BackgroundColor3 = Color3.fromRGB(30, 38, 60)
	row.BackgroundTransparency = i % 2 == 0 and 0.5 or 0.15
	row.BorderSizePixel = 0
	row.Visible = false
	row.Parent = ref.list
	corner(row, 8)
	local stroke = Instance.new("UIStroke"); stroke.Enabled = false; stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Parent = row
	local rank = text(row, { Position = UDim2.fromOffset(2, 0), Size = UDim2.fromOffset(48, 32), TextSize = i >= 100 and 20 or 24, Font = Enum.Font.GothamBlack })
	local pic = Instance.new("ImageLabel")
	pic.Position = UDim2.fromOffset(52, 2); pic.Size = UDim2.fromOffset(28, 28)
	pic.BackgroundColor3 = Color3.fromRGB(50, 60, 86); pic.BorderSizePixel = 0; pic.Parent = row
	corner(pic, 14)
	local name = text(row, { Position = UDim2.fromOffset(90, 0), Size = UDim2.new(1, -300, 0, 32), TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
	local value = text(row, { Position = UDim2.new(1, -206, 0, 0), Size = UDim2.fromOffset(196, 32), TextSize = 22, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(255, 225, 120) })
	ref.rows[i] = { frame = row, stroke = stroke, rank = rank, pic = pic, name = name, value = value }
	return ref.rows[i]
end

local function draw(ref)
	local b = BOARDS[ref.key]
	local view = b.views[ref.view]
	for i, tab in ref.tabs do
		local on = i == ref.view
		tab.BackgroundColor3 = on and YELLOW or Color3.fromRGB(40, 48, 70)
		tab.TextColor3 = on and Color3.fromRGB(20, 22, 30) or GREY
	end
	local list = readList(ref.key, view)
	ref.empty.Visible = #list == 0
	for i = #ref.rows + 1, #list do makeRow(ref, i) end
	ref.list.CanvasSize = UDim2.fromOffset(0, #list * ROW_H)
	for i, r in ref.rows do
		local e = list[i]
		r.frame.Visible = e ~= nil
		if e then
			local me = e.u == player.UserId
			r.rank.Text = tostring(i)
			r.rank.TextColor3 = RANK_COLOURS[i] or GREY
			r.pic.Image = (e.u or 0) > 0 and ("rbxthumb://type=AvatarHeadShot&id=" .. e.u .. "&w=48&h=48") or ""
			r.name.Text = me and (e.n .. "  (you)") or e.n or "Driver"
			r.value.Text = e.v or ""
			-- you: yellow outline; other people in this server: white outline
			local here = Players:GetPlayerByUserId(e.u or 0) ~= nil
			r.stroke.Enabled = here
			r.stroke.Color = me and YELLOW or Color3.fromRGB(230, 230, 240)
			r.stroke.Thickness = me and 3 or 1.5
		end
	end
end

local function makeBoard(key)
	local b = BOARDS[key]
	local g, bg = surface(key)
	text(bg, { Position = UDim2.fromOffset(24, 8), Size = UDim2.new(1, -170, 0, 54), Text = b.title, TextSize = 38, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left })
	text(bg, { Position = UDim2.new(1, -150, 0, 8), Size = UDim2.fromOffset(126, 54), Text = "TOP 100", TextSize = 24, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Right, Font = Enum.Font.GothamBlack })
	local ref = { key = key, gui = g, tabs = {}, rows = {}, view = 1, nextSwitch = 0 }
	for i, v in b.views do
		local tab = text(bg, { Position = UDim2.fromOffset(20 + (i - 1) * 232, 64), Size = UDim2.fromOffset(222, 44), Text = VIEW_NAMES[v], TextSize = 22,
			Font = Enum.Font.GothamBlack, BackgroundTransparency = 0, AutoButtonColor = false }, "TextButton")
		corner(tab, 22)
		tab.Activated:Connect(function()
			if ref.view ~= i then ref.setY = 0; ref.list.CanvasPosition = Vector2.zero end
			ref.view = i
			ref.nextSwitch = os.clock() + HOLD_AFTER_TAP
			draw(ref)
		end)
		ref.tabs[i] = tab
	end
	-- the list scrolls: about 10 rows show at a time
	local sf = Instance.new("ScrollingFrame")
	sf.Name = "List"
	sf.Position = UDim2.fromOffset(16, 118)
	sf.Size = UDim2.new(1, -20, 1, -124)
	sf.BackgroundTransparency = 1
	sf.BorderSizePixel = 0
	sf.ScrollingDirection = Enum.ScrollingDirection.Y
	sf.ScrollBarThickness = 12
	sf.ScrollBarImageColor3 = YELLOW
	sf.ScrollBarImageTransparency = 0.2
	sf.VerticalScrollBarInset = Enum.ScrollBarInset.None
	sf.ElasticBehavior = Enum.ElasticBehavior.Never
	sf.CanvasSize = UDim2.fromOffset(0, 0)
	sf.Parent = bg
	ref.list = sf
	-- scrolling the list counts as a tap: the screen stays on this view for a while
	sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if ref.setY and math.abs(sf.CanvasPosition.Y - ref.setY) < 1 then return end
		ref.setY = nil
		ref.nextSwitch = math.max(ref.nextSwitch, os.clock() + HOLD_AFTER_TAP)
	end)
	ref.empty = text(bg, { Position = UDim2.fromOffset(0, 160), Size = UDim2.new(1, 0, 0, 200), Text = "No drivers yet.\nBe the first!", TextSize = 34, TextColor3 = Color3.fromRGB(200, 205, 220), Visible = false })
	refs[key] = ref
	draw(ref)
	return ref
end

---------------------------------------------------------------- your stats screen
local function km(v) return string.format("%.1f km", v) end
local function playTime(s) if s < 3600 then return math.floor(s / 60) .. " min" end return string.format("%.1f h", s / 3600) end
local function cash(n)
	local s = tostring(math.floor(n))
	local r
	repeat s, r = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2") until r == 0
	return "$" .. s
end
local function licences()
	local set, list = {}, {}
	for code in string.gmatch(player:GetAttribute("Licences") or "", "[^,]+") do
		local cls = code:match("^(%w+)_") or code
		if not set[cls] then set[cls] = true; table.insert(list, cls) end
	end
	table.sort(list)
	return #list > 0 and table.concat(list, "  ") or "None yet"
end
local function rankIn(key)
	for i, e in readList(key, "AllTime") do
		if e.u == player.UserId then return "#" .. i end
	end
	return ""
end

local stats
local function makeStats()
	local g, bg = surface("YourStats")
	text(bg, { Position = UDim2.fromOffset(24, 8), Size = UDim2.new(1, -48, 0, 54), Text = "⭐ YOUR STATS", TextSize = 38, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left })
	local pic = Instance.new("ImageLabel")
	pic.Position = UDim2.fromOffset(28, 84); pic.Size = UDim2.fromOffset(150, 150)
	pic.BackgroundColor3 = Color3.fromRGB(50, 60, 86); pic.BorderSizePixel = 0
	pic.Image = player.UserId > 0 and ("rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150") or ""
	pic.Parent = bg
	corner(pic, 75)
	local ring = Instance.new("UIStroke"); ring.Color = YELLOW; ring.Thickness = 4; ring.Parent = pic
	text(bg, { Position = UDim2.fromOffset(16, 242), Size = UDim2.fromOffset(176, 34), Text = player.DisplayName, TextSize = 24, TextTruncate = Enum.TextTruncate.AtEnd })
	local lines = {}
	for i, l in { { "🚗", "Distance" }, { "⏰", "Time played" }, { "💰", "Cash" }, { "🏁", "Licences" } } do
		local y = 78 + (i - 1) * 66
		local card = Instance.new("Frame")
		card.Position = UDim2.fromOffset(212, y); card.Size = UDim2.fromOffset(564, 58)
		card.BackgroundColor3 = Color3.fromRGB(30, 38, 60); card.BackgroundTransparency = 0.15; card.BorderSizePixel = 0; card.Parent = bg
		corner(card, 10)
		text(card, { Position = UDim2.fromOffset(14, 0), Size = UDim2.fromOffset(250, 58), Text = l[1] .. "  " .. l[2], TextSize = 24, TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Left })
		local value = text(card, { Position = UDim2.fromOffset(250, 0), Size = UDim2.fromOffset(210, 58), TextSize = 28, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(255, 225, 120) })
		local rank = text(card, { Position = UDim2.fromOffset(470, 0), Size = UDim2.fromOffset(84, 58), TextSize = 26, Font = Enum.Font.GothamBlack, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Right })
		lines[i] = { value = value, rank = rank }
	end
	text(bg, { Position = UDim2.fromOffset(24, 420), Size = UDim2.new(1, -48, 0, 40), Text = "Drive more to climb the boards!", TextSize = 24, TextColor3 = YELLOW })
	stats = { gui = g, lines = lines }
end

local function drawStats()
	if not stats then return end
	local L = stats.lines
	L[1].value.Text = km(player:GetAttribute("DistanceKm") or 0); L[1].rank.Text = rankIn("Distance")
	L[2].value.Text = playTime(player:GetAttribute("PlaySeconds") or 0); L[2].rank.Text = rankIn("PlayTime")
	L[3].value.Text = cash(player:GetAttribute("Money") or 0); L[3].rank.Text = rankIn("Cash")
	L[4].value.Text = licences(); L[4].rank.Text = ""
end

---------------------------------------------------------------- putting the screens on the parts
for key in BOARDS do makeBoard(key) end
makeStats()

local function guiFor(key)
	if key == "YourStats" then return stats and stats.gui end
	return refs[key] and refs[key].gui
end
local function attach(part)
	local g = guiFor(part:GetAttribute("LeaderboardKey"))
	if g then g.Adornee = part end
end
for _, p in CollectionService:GetTagged("LeaderboardScreen") do attach(p) end
CollectionService:GetInstanceAddedSignal("LeaderboardScreen"):Connect(attach)
CollectionService:GetInstanceRemovedSignal("LeaderboardScreen"):Connect(function(part)
	for _, g in playerGui:GetChildren() do
		if g:IsA("SurfaceGui") and g.Adornee == part then g.Adornee = nil end
	end
end)

-- redraw when the server shares new numbers
local function watch(sv)
	if not sv:IsA("StringValue") then return end
	sv.Changed:Connect(function()
		for key, ref in refs do
			if sv.Name == key .. "_" .. BOARDS[key].views[ref.view] then draw(ref) end
		end
	end)
end
for _, sv in data:GetChildren() do watch(sv) end
data.ChildAdded:Connect(function(sv) watch(sv); for _, ref in refs do draw(ref) end end)

-- switch views every 10 s (each screen a little after the one before), and refresh your stats
local order = { "Distance", "PlayTime", "Cash", "Jump" }
for i, key in order do refs[key].nextSwitch = os.clock() + AUTO_SWITCH + (i - 1) * 3 end
while true do
	task.wait(1)
	local now = os.clock()
	for _, ref in refs do
		if now >= ref.nextSwitch then
			ref.setY = 0
			ref.list.CanvasPosition = Vector2.zero
			ref.view = ref.view % #BOARDS[ref.key].views + 1
			ref.nextSwitch = now + AUTO_SWITCH
			draw(ref)
		end
	end
	drawStats()
end
