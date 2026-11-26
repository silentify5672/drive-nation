-- PlayerTags: a small "Lv 5 • Road User" tag above every player's name, so everyone can see each other's level.
-- Updates when the level changes (Level / Title attributes from ServerStorage.Progression).

local Players = game:GetService("Players")

local GOLD = Color3.fromRGB(255, 205, 60)

local function levelColour(level)
	if level >= 30 then return Color3.fromRGB(255, 120, 230) end -- legends: pink
	if level >= 15 then return Color3.fromRGB(110, 200, 255) end -- pros: blue
	if level >= 5 then return GOLD end
	return Color3.fromRGB(230, 230, 235)
end

local function makeTag(player, char)
	local head = char:WaitForChild("Head", 10)
	if not head then return end
	local old = head:FindFirstChild("LevelTag"); if old then old:Destroy() end
	local bb = Instance.new("BillboardGui")
	bb.Name = "LevelTag"
	bb.Size = UDim2.fromOffset(150, 20)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 3.1, 0) -- just above the name
	bb.MaxDistance = 70
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.PlayerToHideFrom = player -- you see everyone else's tag, not your own (it would sit in the middle of your view)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(1, 1)
	f.AutomaticSize = Enum.AutomaticSize.X
	f.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
	f.BackgroundTransparency = 0.35
	f.Parent = bb
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0.5, 0); c.Parent = f
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.TextStrokeTransparency = 0.6
	t.Parent = f
	local pad = Instance.new("UIPadding"); pad.PaddingTop = UDim.new(0, 2); pad.PaddingBottom = UDim.new(0, 2); pad.Parent = f
	local function refresh()
		local level = player:GetAttribute("Level") or 1
		-- (24 Nov) a Season Pass title replaces the level title while worn (SeasonPassServer: PassTitle), in Season teal
		local passTitle = player:GetAttribute("PassTitle")
		t.Text = "Lv " .. level .. "  •  " .. (passTitle or player:GetAttribute("Title") or "New Driver")
		t.TextColor3 = passTitle and Color3.fromRGB(60, 230, 210) or levelColour(level)
	end
	refresh()
	local conns = {
		player:GetAttributeChangedSignal("Level"):Connect(refresh),
		player:GetAttributeChangedSignal("Title"):Connect(refresh),
		player:GetAttributeChangedSignal("PassTitle"):Connect(refresh),
	}
	bb.Destroying:Connect(function() for _, x in conns do x:Disconnect() end end)
	bb.Parent = head
end

local function onPlayer(player)
	player.CharacterAdded:Connect(function(char) makeTag(player, char) end)
	if player.Character then task.spawn(makeTag, player, player.Character) end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do task.spawn(onPlayer, p) end
