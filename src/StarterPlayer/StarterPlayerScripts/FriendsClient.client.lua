-- FriendsClient (22 Nov 2026): the "Invite" side button (HudLayout puts it in the left column, hidden while driving),
-- a small "👥 +20%" tag beside the pay / cash pills while friends are in the server, and short pop-ups when a friend
-- joins or leaves or an invite reward arrives. Server: FriendsServer. Kept small and off the middle of the screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("FriendsEvent")

local DARK = Color3.fromRGB(22, 24, 30)
local function corner(p, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = p end

local gui = Instance.new("ScreenGui")
gui.Name = "FriendsGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = pg

---------------------------------------------------------------- invite button (same look as the other side buttons)
local btn = Instance.new("TextButton")
btn.Name = "InviteButton"
btn.Position = UDim2.fromOffset(12, 262)
btn.Size = UDim2.fromOffset(52, 52)
btn.BackgroundColor3 = DARK
btn.BackgroundTransparency = 0.3
btn.Text = "👥"
btn.TextScaled = true
btn.Font = Enum.Font.GothamBold
btn.Parent = gui
corner(btn, 12)
local pad = Instance.new("UIPadding"); for _, k in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do pad[k] = UDim.new(0, 8) end; pad.Parent = btn
local hint = Instance.new("TextLabel")
hint.Name = "Hint"
hint.BackgroundTransparency = 1
hint.Position = UDim2.new(1, 6, 0.5, -9)
hint.Size = UDim2.fromOffset(100, 18)
hint.Font = Enum.Font.GothamBold
hint.TextSize = 14
hint.TextColor3 = Color3.new(1, 1, 1)
hint.TextStrokeTransparency = 0.5
hint.TextXAlignment = Enum.TextXAlignment.Left
hint.Text = "Invite"
hint.Parent = btn

local canInvite = true
task.spawn(function()
	local ok, r = pcall(function() return SocialService:CanSendGameInviteAsync(player) end)
	-- (Studio can't send invites; the button still shows there so the layout can be checked)
	canInvite = (ok and r == true) or RunService:IsStudio()
end)

local function card(d)
	local lt = pg:FindFirstChild("LocalToast")
	if lt then lt:Fire(d) end
end

btn.Activated:Connect(function()
	local opts = Instance.new("ExperienceInviteOptions")
	opts.PromptMessage = "Drive with me in Drive Nation!"
	opts.LaunchData = tostring(player.UserId)
	local ok = pcall(function() SocialService:PromptGameInvite(player, opts) end)
	if not ok then card({ icon = "👥", title = "Invite", text = "Invites aren't available right now." }) end
end)

local function hookChar(char)
	local hum = char:WaitForChild("Humanoid")
	local function upd() btn.Visible = canInvite and hum.SeatPart == nil end
	hum:GetPropertyChangedSignal("SeatPart"):Connect(upd)
	upd()
	task.delay(3, upd)
end
if player.Character then task.spawn(hookChar, player.Character) end
player.CharacterAdded:Connect(hookChar)

---------------------------------------------------------------- the small friends tag
local tag = Instance.new("TextLabel")
tag.Name = "FriendsTag"
tag.AnchorPoint = Vector2.new(1, 0)
tag.Size = UDim2.fromOffset(66, 24)
tag.BackgroundColor3 = Color3.fromRGB(30, 70, 120)
tag.BackgroundTransparency = 0.15
tag.TextColor3 = Color3.new(1, 1, 1)
tag.Font = Enum.Font.GothamBold
tag.TextSize = 13
tag.Visible = false
tag.Parent = gui
corner(tag, 8)

local function visible(o) return o and o:IsA("GuiObject") and o.Visible and o.AbsoluteSize.X > 0 end
local function placeTag()
	local n = player:GetAttribute("FriendsHere") or 0
	local bonus = math.floor(((player:GetAttribute("FriendBonus") or 1) - 1) * 100 + 0.5)
	if n <= 0 or bonus <= 0 then tag.Visible = false return end
	tag.Text = "👥 +" .. bonus .. "%"
	local prog = pg:FindFirstChild("Progress")
	local pay = prog and prog:FindFirstChild("DrivePay")
	local cardF = prog and prog:FindFirstChild("Card")
	local anchor = visible(pay) and pay or (visible(cardF) and cardF or nil)
	if not anchor then tag.Visible = false return end
	local inset = gui.AbsolutePosition -- (the gui's own top-left, so positions line up with the anchor's)
	local ap, as = anchor.AbsolutePosition - inset, anchor.AbsoluteSize
	local vp = workspace.CurrentCamera.ViewportSize
	local h = math.min(24, math.max(18, as.Y))
	tag.Size = UDim2.fromOffset(66, h)
	if ap.X + as.X / 2 > vp.X / 2 then
		-- the pill is on the right: the tag goes just left of it
		tag.AnchorPoint = Vector2.new(1, 0)
		tag.Position = UDim2.fromOffset(ap.X - 4, ap.Y + (as.Y - h) / 2)
	else
		-- on the left (computer, on foot): just right of it
		tag.AnchorPoint = Vector2.new(0, 0)
		tag.Position = UDim2.fromOffset(ap.X + as.X + 4, ap.Y + (as.Y - h) / 2)
	end
	tag.Visible = true
end
task.spawn(function()
	while true do
		pcall(placeTag)
		task.wait(0.5)
	end
end)

---------------------------------------------------------------- pop-ups
remote.OnClientEvent:Connect(function(kind, d)
	if kind == "Joined" then
		card({ icon = "👥", title = d.name .. " joined", text = "Friends bonus +" .. d.bonus .. "%" })
	elseif kind == "Left" then
		card({ icon = "👥", title = d.name .. " left", text = d.bonus > 0 and ("Friends bonus +" .. d.bonus .. "%") or "Friends bonus off" })
	elseif kind == "Welcome" then
		card({ icon = "🎁", title = "Welcome!", text = "Your friend invited you.", sub = "+$" .. d.cash })
	elseif kind == "InvitePaid" then
		card({ icon = "🎁", title = "Invite reward", text = d.name and (d.name .. " joined from your invite!") or "A friend joined from your invite!", sub = "+$" .. d.cash })
	end
end)
