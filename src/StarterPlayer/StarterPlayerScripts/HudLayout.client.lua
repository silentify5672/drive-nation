-- HudLayout (round 34b, creator 05:14: "the new shop button sort of overlaps the walking around button ...
-- make sure no buttons overlap and no buttons appear in the middle of the screen"): one place that lines up the
-- round side buttons (emotes, daily gift, challenges, my cars, shop) so they never overlap each other, the
-- phone's walking stick (bottom-left) or the jump button (bottom-right).
--   * computer: one column down the left side, evenly spaced
--   * phone / tablet: 3 on the left (top part of the screen, above the walking stick) and 2 side by side on the right, under
--     the MAP button (well above the jump button). Smaller buttons on small screens.
-- The other scripts still make and run the buttons; this only moves them (checked every second).
--
-- (25 Nov 2026, creator: "do a calmer first 30 seconds") CALM START for brand-new players. New players left after
-- about a minute while the car picker, the daily reward, 7 side buttons, the gift timer, a challenge count, the
-- traffic label and the X Y Z line all showed at once. Now, on a player's first visit:
--   1. until the first delivery is paid: only the tutorial, the car picker, the cash / level card and the driving
--      buttons (and the minimap in a car). The side buttons, MAP button, traffic label and X Y Z line wait.
--   2. after the first delivery: Jobs, My Cars, the daily gift and the MAP button come in (with a small pop).
--   3. when the tutorial ends (finished or skipped), or after 10 minutes: everything.
-- Returning players see everything straight away. Whole ScreenGuis are switched off (their own scripts never
-- change Enabled), so the buttons' own show / hide rules keep working underneath.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

---------------------------------------------------------------- calm start
local STAGE1 = { EmoteMenu = true, DailyReward = true, Challenges = true, FriendsGui = true, ShopGui = true, JobBoard = true,
	MyCarsGui = true, TrafficSetting = true, CoordsHud = true, BigMapButton = true }
local STAGE2 = { EmoteMenu = true, Challenges = true, FriendsGui = true, ShopGui = true, TrafficSetting = true, CoordsHud = true }
local BUTTON_IN = { DailyReward = "Bar", JobBoard = "JobsButton", MyCarsGui = "MyCarsButton", EmoteMenu = "EmoteButton",
	Challenges = "ChallengesButton", FriendsGui = "InviteButton", ShopGui = "ShopButton" }
local started = os.clock()
local loadedAt = nil
local function calmSet()
	if os.clock() - started > 600 then return nil end
	if player:GetAttribute("DataStatus") == nil then return STAGE1 end -- the save is loading: keep it quiet
	loadedAt = loadedAt or os.clock()
	if player:GetAttribute("TutorialDone") ~= true then
		-- the tutorial is about to start (if it hasn't after 20 s, something's off: show everything)
		return os.clock() - loadedAt < 20 and STAGE1 or nil
	end
	if player:GetAttribute("NewPlayer") ~= true or player:GetAttribute("TutorialActive") ~= true then return nil end
	if (player:GetAttribute("Deliveries") or 0) > 0 then return STAGE2 end
	return STAGE1
end

local function pop(o)
	if not (o and o:IsA("GuiObject")) then return end
	local sc = o:FindFirstChild("CalmPop") or Instance.new("UIScale")
	sc.Name = "CalmPop"
	sc.Scale = 0.3
	sc.Parent = o
	TweenService:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local calmOn = false
local function applyCalm()
	local set = calmSet()
	calmOn = set ~= nil
	for name in STAGE1 do
		local g = pg:FindFirstChild(name)
		if g and g:IsA("ScreenGui") then
			local hide = set ~= nil and set[name] == true
			if hide and g.Enabled then
				g.Enabled = false
				g:SetAttribute("CalmHidden", true)
			elseif not hide and g:GetAttribute("CalmHidden") then
				g:SetAttribute("CalmHidden", nil)
				g.Enabled = true
				-- (a small pop so a new player notices the new button; returning players just see them)
				if BUTTON_IN[name] and player:GetAttribute("NewPlayer") == true then pop(g:FindFirstChild(BUTTON_IN[name], true)) end
			end
		end
	end
end
applyCalm()
pg.ChildAdded:Connect(function(c) if STAGE1[c.Name] then task.defer(applyCalm) end end)
for _, a in { "DataStatus", "TutorialDone", "TutorialActive", "NewPlayer", "Deliveries" } do
	player:GetAttributeChangedSignal(a):Connect(function() task.defer(applyCalm) end)
end

local function isTouch()
	return (UIS.TouchEnabled and not UIS.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true
end

-- { ScreenGui name, the thing to move (found anywhere inside it) }
local LEFT = { { "EmoteMenu", "EmoteButton" }, { "DailyReward", "Bar" }, { "Challenges", "ChallengesButton" }, { "FriendsGui", "InviteButton" } } -- (22 Nov: + invite)
local MORE = { { "MyCarsGui", "MyCarsButton" }, { "ShopGui", "ShopButton" }, { "JobBoard", "JobsButton" } } -- (round 49: + job board)

local function find(def)
	local g = pg:FindFirstChild(def[1])
	if not g then return nil end
	if g:IsA("ScreenGui") and not g.Enabled then return nil end -- (calm start: not shown yet)
	local o = g:FindFirstChild(def[2], true)
	-- (a button that has its own spot while you're in a car looks after itself then)
	if o and o:IsA("GuiObject") and o:GetAttribute("InCar") ~= true then return o end
	return nil
end

-- (round 51, creator: "the left most letter ... is sort of touching the icons") the name beside a side button
-- starts LABEL_GAP px after the button's edge. The buttons have padding inside, so the gap is measured on screen.
local LABEL_GAP = 6
local function labelGap(o)
	for _, l in o:GetDescendants() do
		if l:IsA("TextLabel") and l.Text ~= "" and l.TextXAlignment == Enum.TextXAlignment.Left and l.Position.X.Scale == 1
			and l.Size.X.Offset >= 60 and not l:GetAttribute("UnderButton") and l.Visible then
			local want = o.AbsolutePosition.X + o.AbsoluteSize.X + LABEL_GAP
			local off = math.floor(want - l.AbsolutePosition.X + 0.5)
			if off ~= 0 and o.AbsoluteSize.X > 0 then
				l.Position = UDim2.new(1, l.Position.X.Offset + off, l.Position.Y.Scale, l.Position.Y.Offset)
			end
		end
	end
end

local function put(o, pos, size, anchor)
	if o.Position ~= pos then o.Position = pos end
	if o.AnchorPoint ~= anchor then o.AnchorPoint = anchor end
	if o.Size ~= size then o.Size = size end
	-- the daily gift sits inside a bar frame: the gift button fills the bar
	if o.Name == "Bar" then
		local gift = o:FindFirstChild("Gift")
		if gift and gift:IsA("GuiObject") and gift.Size ~= UDim2.fromScale(1, 1) then gift.Size = UDim2.fromScale(1, 1) end
	end
	task.defer(labelGap, o) -- after the move has been laid out
end

local function layout()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	local touch = isTouch()
	local S = (touch and math.min(vp.X, vp.Y) < 500) and 44 or 52
	local GAP = 6
	local size = UDim2.fromOffset(S, S)
	local y0 = 82
	if touch then
		-- (25 Nov) only the buttons that are showing, so there are no gaps while some wait (calm start)
		local i = 0
		for _, def in LEFT do
			local o = find(def)
			if o then
				i += 1
				put(o, UDim2.fromOffset(12, y0 + (i - 1) * (S + GAP)), size, Vector2.zero)
			end
		end
		-- right side, under the MAP button
		local top = 166
		local mg = pg:FindFirstChild("BigMapButton")
		local mapBtn = mg and mg:FindFirstChildWhichIsA("GuiButton", true)
		if mapBtn and mapBtn.Visible and mapBtn.AbsoluteSize.Y > 0 then top = mapBtn.AbsolutePosition.Y + mapBtn.AbsoluteSize.Y + 20 end -- (room for the X Y Z line, CoordsHud)
		local j = 0
		for _, def in MORE do
			local o = find(def)
			-- (side by side, so they stay well above the jump button even on small phones)
			if o then
				j += 1
				put(o, UDim2.new(1, -12 - (j - 1) * (S + GAP), 0, top), size, Vector2.new(1, 0))
				-- its name goes underneath (to the right, as on the left side, it would run off the screen)
				local lbl = o:FindFirstChildWhichIsA("TextLabel")
				if lbl and lbl.Text ~= "" and not lbl:GetAttribute("UnderButton") then
					lbl:SetAttribute("UnderButton", true)
					lbl.AnchorPoint = Vector2.new(0.5, 0)
					lbl.Position = UDim2.new(0.5, 0, 1, 1)
					lbl.Size = UDim2.fromOffset(S + GAP, 12)
					lbl.TextXAlignment = Enum.TextXAlignment.Center
					lbl.TextScaled = false
					lbl.TextSize = 11
				end
			end
		end
	else
		local all = {}
		for _, d in LEFT do table.insert(all, d) end
		for _, d in MORE do table.insert(all, d) end
		local shown = {}
		for _, def in all do local o = find(def); if o and o.Visible then table.insert(shown, o) end end
		-- (22 Nov) the column must end above the level card (bottom-left): smaller buttons on short windows
		local bottom = vp.Y - 150
		local prog = pg:FindFirstChild("Progress")
		local card = prog and prog:FindFirstChild("Card")
		if card and card:IsA("GuiObject") and card.Visible and card.AbsoluteSize.Y > 0 and card.AbsolutePosition.X < vp.X / 2 then
			bottom = card.AbsolutePosition.Y - 8
		end
		local n = math.max(1, #shown)
		local fitS = math.floor((bottom - y0 - GAP * (n - 1)) / n)
		S = math.clamp(fitS, 36, 52)
		size = UDim2.fromOffset(S, S)
		for i, o in shown do
			put(o, UDim2.fromOffset(12, y0 + (i - 1) * (S + GAP)), size, Vector2.zero)
		end
	end
end

task.spawn(function()
	while true do
		pcall(applyCalm)
		pcall(layout)
		task.wait(calmOn and 0.5 or 1)
	end
end)
for _, a in { "TutorialActive", "Deliveries" } do
	player:GetAttributeChangedSignal(a):Connect(function() task.defer(function() pcall(layout) end) end)
end
