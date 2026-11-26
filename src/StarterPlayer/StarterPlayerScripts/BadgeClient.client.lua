-- BadgeClient: "Badge earned!" pop-ups and the badge book (server: BadgeServer).
--   * Pop-up: small card on the right, under your player card / streak meter, so it never covers buttons.
--     Several at once (e.g. the first visit after an update) are shown one after another; more than 3 at
--     once become one "You earned N badges!" card.
--   * Badge book: tap your player card (cash + level, top-right) to see every badge, earned or not.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local notify = ReplicatedStorage:WaitForChild("BadgeNotify")
local listFn = ReplicatedStorage:WaitForChild("BadgeList")
local TOUCH = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

local GOLD = Color3.fromRGB(255, 205, 60)
local DARK = Color3.fromRGB(22, 24, 30)
local CARD = Color3.fromRGB(40, 44, 54)

local gui = Instance.new("ScreenGui")
gui.Name = "Badges"
gui.ResetOnSpawn = false
gui.DisplayOrder = 8
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(p, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = p end
local function text(parent, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextScaled = true
	for k, v in props do t[k] = v end
	t.Parent = parent
	return t
end

---------------------------------------------------------------- pop-up
local pop = Instance.new("Frame")
pop.Name = "Earned"
pop.AnchorPoint = Vector2.new(1, 0)
pop.Position = UDim2.new(1, -12, 0, TOUCH and 130 or 190)
pop.Size = UDim2.fromOffset(250, 62)
pop.BackgroundColor3 = DARK
pop.BackgroundTransparency = 0.08
pop.Visible = false
pop.Parent = gui
corner(pop, 12)
local popStroke = Instance.new("UIStroke"); popStroke.Color = GOLD; popStroke.Thickness = 2; popStroke.Parent = pop
local popIcon = text(pop, { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(46, 46), Text = "🏅" })
local popTitle = text(pop, { Position = UDim2.fromOffset(60, 6), Size = UDim2.new(1, -68, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD, Text = "BADGE EARNED!" })
local popName = text(pop, { Position = UDim2.fromOffset(60, 23), Size = UDim2.new(1, -68, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack })
local popDesc = text(pop, { Position = UDim2.fromOffset(60, 42), Size = UDim2.new(1, -68, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(200, 200, 210) })
local ding = Instance.new("Sound")
ding.SoundId = "rbxassetid://9120103827"
ding.Volume = 0.5
ding.PlaybackSpeed = 1.6
ding.Parent = gui

local queue = {}
local showing = false
-- (25 Nov, calm start) badges earned while the loading screen or the free car picker is up wait until it's gone
local function busyScreen()
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then return false end
	if pg:FindFirstChild("LoadingScreen") then return true end
	local sp = pg:FindFirstChild("StarterPick")
	if sp then
		for _, f in sp:GetChildren() do if f:IsA("GuiObject") and f.Visible then return true end end
	end
	return false
end
local waitingForScreen = false
local function showNext()
	if showing or #queue == 0 then return end
	if busyScreen() then
		if not waitingForScreen then
			waitingForScreen = true
			task.delay(1, function() waitingForScreen = false; showNext() end)
		end
		return
	end
	showing = true
	local b
	if #queue > 3 then
		b = { icon = "🏅", name = "You earned " .. #queue .. " badges!", desc = "Tap your cash card to see them" }
		table.clear(queue)
	else
		b = table.remove(queue, 1)
	end
	if TOUCH then
		-- phones (19 Nov): the thin line at the top instead of a card
		local lt = player.PlayerGui:FindFirstChild("LocalToast")
		if lt then
			ding:Play()
			lt:Fire({ icon = b.icon or "🏅", title = "Badge!", text = b.name, time = 3 })
			showing = false
			showNext()
			return
		end
	end
	popIcon.Text = b.icon or "🏅"
	popName.Text = b.name
	popDesc.Text = b.desc
	pop.Position = UDim2.new(1, 270, 0, pop.Position.Y.Offset)
	pop.Visible = true
	ding:Play()
	TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Position = UDim2.new(1, -12, 0, pop.Position.Y.Offset) }):Play()
	task.delay(3.6, function()
		TweenService:Create(pop, TweenInfo.new(0.3), { Position = UDim2.new(1, 270, 0, pop.Position.Y.Offset) }):Play()
		task.wait(0.35)
		pop.Visible = false
		showing = false
		showNext()
	end)
end
local batchT = 0
notify.OnClientEvent:Connect(function(kind, b)
	if kind ~= "Earned" then return end
	table.insert(queue, b)
	-- wait a moment so a burst of badges can be grouped
	batchT += 1
	local my = batchT
	task.delay(0.6, function() if my == batchT then showNext() end end)
end)

---------------------------------------------------------------- badge book
local book = Instance.new("Frame")
book.Name = "Book"
book.AnchorPoint = Vector2.new(0.5, 0.5)
book.Position = UDim2.fromScale(0.5, 0.5)
book.Size = UDim2.fromOffset(560, 380)
book.BackgroundColor3 = DARK
book.Visible = false
book.Parent = gui
corner(book, 16)
local sc = Instance.new("UIScale"); sc.Parent = book
local function fit()
	local vs = workspace.CurrentCamera.ViewportSize
	sc.Scale = math.min(1, (vs.X - 30) / 560, (vs.Y - 30) / 380)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()
local bookTitle = text(book, { Position = UDim2.fromOffset(18, 12), Size = UDim2.new(1, -80, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, Text = "🏅 BADGES" })
local close = Instance.new("TextButton")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -12, 0, 12)
close.Size = UDim2.fromOffset(40, 36)
close.BackgroundColor3 = Color3.fromRGB(70, 72, 84)
close.Text = "X"
close.TextColor3 = Color3.new(1, 1, 1)
close.Font = Enum.Font.GothamBold
close.TextSize = 20
close.Parent = book
corner(close, 8)
close.Activated:Connect(function() book.Visible = false end)
local scroll = Instance.new("ScrollingFrame")
scroll.Position = UDim2.fromOffset(14, 54)
scroll.Size = UDim2.new(1, -28, 1, -68)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 6
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new()
scroll.Parent = book
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.fromOffset(170, 64)
grid.CellPadding = UDim2.fromOffset(8, 8)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = scroll

local function openBook()
	local ok, list = pcall(function() return listFn:InvokeServer() end)
	if not ok or type(list) ~= "table" then return end
	for _, c in scroll:GetChildren() do if c:IsA("Frame") then c:Destroy() end end
	local got = 0
	for i, b in list do
		if b.got then got += 1 end
		local f = Instance.new("Frame")
		f.LayoutOrder = (b.got and 0 or 1000) + i
		f.BackgroundColor3 = b.got and Color3.fromRGB(64, 56, 28) or CARD
		f.Parent = scroll
		corner(f, 10)
		text(f, { Position = UDim2.fromOffset(6, 10), Size = UDim2.fromOffset(40, 40), Text = b.icon, TextTransparency = b.got and 0 or 0.6 })
		text(f, { Position = UDim2.fromOffset(50, 8), Size = UDim2.new(1, -56, 0, 18), Text = b.name, TextScaled = false, TextSize = 14, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = b.got and GOLD or Color3.fromRGB(200, 200, 205) })
		text(f, { Position = UDim2.fromOffset(50, 28), Size = UDim2.new(1, -56, 0, 30), Text = b.desc, TextScaled = false, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Font = Enum.Font.Gotham, TextWrapped = true, TextColor3 = Color3.fromRGB(180, 180, 190) })
	end
	bookTitle.Text = "🏅 BADGES   " .. got .. " / " .. #list
	book.Visible = true
end

-- tap the player card (cash + level) to open the book
task.spawn(function()
	local prog = player.PlayerGui:WaitForChild("Progress", 20)
	local card = prog and prog:WaitForChild("Card", 10)
	if not card then return end
	local hit = Instance.new("TextButton")
	hit.Name = "OpenBadges"
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 5
	hit.Parent = card
	hit.Activated:Connect(function() if book.Visible then book.Visible = false else openBook() end end)
	-- small medal count on the card
	local medal = text(card, { Name = "Medals", Position = UDim2.fromOffset(10, 7), Size = UDim2.fromOffset(60, 20), TextXAlignment = Enum.TextXAlignment.Left, Text = "🏅 0", TextColor3 = GOLD })
	local function count()
		local n = 0
		for _ in string.gmatch(player:GetAttribute("Badges") or "", "[^,]+") do n += 1 end
		medal.Text = "🏅 " .. n
	end
	player:GetAttributeChangedSignal("Badges"):Connect(count)
	count()
end)
