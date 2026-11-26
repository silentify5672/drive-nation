-- NextGoal (20 Nov 2026, first minute plan): one thin line at the top of the screen that always says the ONE
-- thing to do next (free car -> C1 -> C2 -> C3 -> C4 -> a supercar). Tap it and the purple GPS line on the
-- map leads there; tap again to turn the route off.
-- Hidden while you're on a job (the job bar sits there), in a driving test, or while the tutorial is running.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local TOUCH = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

local DESK = Vector3.new(36, 2.5, -1625) -- driving centre reception
local SPAWN_KIOSK = Vector3.new(733, 3, -1268) -- the FREE CAR kiosk on the spawn plaza
local DEALER = Vector3.new(700, 0, -1560)

local gui = Instance.new("ScreenGui")
gui.Name = "NextGoal"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = player:WaitForChild("PlayerGui")

local btn = Instance.new("TextButton")
btn.Name = "Goal"
btn.AnchorPoint = Vector2.new(0.5, 0)
btn.Position = UDim2.new(0.5, 0, 0, TOUCH and 6 or 8)
btn.Size = UDim2.fromOffset(0, TOUCH and 28 or 30)
btn.AutomaticSize = Enum.AutomaticSize.X
btn.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
btn.BackgroundTransparency = 0.3
btn.AutoButtonColor = true
btn.RichText = true
btn.Font = Enum.Font.GothamBold
btn.TextSize = TOUCH and 13 or 14
btn.TextColor3 = Color3.new(1, 1, 1)
btn.Text = ""
btn.Visible = false
btn.Parent = gui
local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 15); corner.Parent = btn
local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 14); pad.PaddingRight = UDim.new(0, 14); pad.Parent = btn
local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(255, 205, 40); stroke.Thickness = 1.5; stroke.Transparency = 0.35; stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Parent = btn

local function money(n)
	local s = tostring(math.floor(n))
	repeat local k; s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
	return "$" .. s
end

-- the one next goal: text, where it is
local function goal()
	local lic = player:GetAttribute("Licences") or ""
	local has = function(c) return lic:find(c .. "_") ~= nil end
	if (player:GetAttribute("OwnedCars") or "") == "" and not has("C1") then
		return "🎁 Next: get your FREE car at the spawn", SPAWN_KIOSK
	elseif not has("C1") then
		return "🎓 Next: pass your C1 test at the Driving Centre", DESK
	elseif not has("C2") then
		return "🎓 Next: pass C2 and win a free Sakuma STR", DESK
	elseif not has("C3") then
		return "🎓 Next: pass C3 to drive sports cars", DESK
	elseif not has("C4") then
		return "🏆 Next: pass C4 to drive supercars", DESK
	end
	-- already own a supercar? nothing left on the list
	local ok, Cat = pcall(require, game:GetService("ReplicatedStorage"):WaitForChild("CarSystem"):WaitForChild("CarCatalogue"))
	if ok then
		for id in string.gmatch(player:GetAttribute("OwnedCars") or "", "[^,]+") do
			if Cat.ById[id] and Cat.ById[id].class == "C4" then return nil end
		end
	end
	return "💰 Next: save up for a supercar (from " .. money(1500000) .. ")", DEALER
end

local markers = player.PlayerGui:WaitForChild("MapMarkers", 20)
local routeOn = false
local function setRoute(on, where)
	routeOn = on
	local m = markers and markers:FindFirstChild("NextGoal")
	if on and markers and where then
		m = m or Instance.new("Vector3Value")
		m.Name = "NextGoal"
		m.Value = where
		m:SetAttribute("Icon", "⭐"); m:SetAttribute("Big", true); m:SetAttribute("Route", true)
		m:SetAttribute("Color", Color3.fromRGB(255, 205, 40))
		m.Parent = markers
	elseif m then
		m:Destroy()
	end
end

local function inTest()
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = h and h.SeatPart
	local car = seat and seat.Parent
	return car ~= nil and (car:GetAttribute("InTest") == true or car:GetAttribute("TestDrive") == true)
end

-- something else already sits at the top centre (time-trial bar, test-drive timer, job bar...)? then step aside
local function topTaken()
	local mid = workspace.CurrentCamera.ViewportSize.X / 2
	for _, g in player.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g ~= gui and g.Enabled and g.Name ~= "LoadingScreen" then
			for _, f in g:GetChildren() do
				if f:IsA("GuiObject") and f.Visible and f.AbsolutePosition.Y < 36 and f.AbsoluteSize.X > 100 and f.AbsoluteSize.Y > 18
					and f.AbsolutePosition.X < mid + 60 and f.AbsolutePosition.X + f.AbsoluteSize.X > mid - 60 then
					return true
				end
			end
		end
	end
	return false
end

local lastText
btn.Activated:Connect(function()
	local _, where = goal()
	setRoute(not routeOn, where)
	lastText = nil -- redraw
end)

while true do
	local show = player:GetAttribute("DataStatus") ~= nil
		and player:GetAttribute("OnJob") == nil
		and player:GetAttribute("ParkingSpot") == nil -- (22 Nov) parking challenge bar at the top
		and player:GetAttribute("TutorialActive") ~= true
		and not inTest()
		and not topTaken()
	local text, where = goal()
	if not text then show = false; text = "" end
	-- close to the place already: no need for the line (and the route switches off)
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local near = r and where and (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(where.X, 0, where.Z)).Magnitude < 40
	if near and routeOn then setRoute(false) end
	btn.Visible = show and not near
	if routeOn and where then setRoute(true, where) end -- (the goal may have moved on)
	local full = text .. (routeOn and "   <font color=\"#FFCD28\">📍 on map</font>" or "   <font color=\"#AAB0BE\">(tap for route)</font>")
	if full ~= lastText then btn.Text = full; lastText = full end
	task.wait(0.5)
end
