-- DeliveryClient: the delivery job on your screen (server: DeliveryServer).
--   * Job board when you stop in a depot bay (Parcel Depot / Click & Collect): pick a job.
--   * Job bar at the top while on a job: what you carry, the address, time left, distance, crashes, cancel (X).
--   * A gold beacon at the house (seen from far away) and a marker on the minimap (on the rim when far).
--   * "Delivered!" card with the pay breakdown.
--   * The two depots always show on the minimap.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("DeliveryRemote")
local TOUCH = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or workspace:GetAttribute("ForceTouchUI") == true

local GOLD = Color3.fromRGB(255, 205, 40)
local DARK = Color3.fromRGB(22, 24, 30)
local CARD = Color3.fromRGB(40, 44, 54)
local GREEN = Color3.fromRGB(110, 225, 120)

local gui = Instance.new("ScreenGui")
gui.Name = "Deliveries"
gui.ResetOnSpawn = false
gui.DisplayOrder = 7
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
local function button(parent, props)
	local b = Instance.new("TextButton")
	b.Font = Enum.Font.GothamBlack
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextScaled = true
	b.AutoButtonColor = true
	for k, v in props do b[k] = v end
	b.Parent = parent
	corner(b, 10)
	return b
end
local function fitScale(frame, w, h)
	local sc = Instance.new("UIScale"); sc.Parent = frame
	local function fit()
		local vs = workspace.CurrentCamera.ViewportSize
		sc.Scale = math.min(1, (vs.X - 30) / w, (vs.Y - 30) / h)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
end
local function money(n)
	local s = tostring(math.floor(n))
	repeat local k; s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
	return "$" .. s
end
local function clock(sec)
	sec = math.max(0, math.floor(sec))
	return string.format("%d:%02d", sec // 60, sec % 60)
end
local function metres(studs)
	-- 1 stud ~ 0.28 m feels right for road distances in this town (3600 studs = 1 km on the speedometer)
	local km = studs / 3600
	if km >= 1 then return string.format("%.1f km", km) end
	return string.format("%d m", math.floor(km * 1000 / 10 + 0.5) * 10)
end

---------------------------------------------------------------- job board (at a depot)
local board = Instance.new("Frame")
board.Name = "Board"
board.AnchorPoint = Vector2.new(0.5, 0.5)
board.Position = UDim2.fromScale(0.5, 0.45)
board.Size = UDim2.fromOffset(460, 330)
board.BackgroundColor3 = DARK
board.Visible = false
board.Parent = gui
corner(board, 16)
fitScale(board, 460, 400)
local boardTitle = text(board, { Position = UDim2.fromOffset(18, 12), Size = UDim2.new(1, -80, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, TextColor3 = GOLD })
local boardSub = text(board, { Position = UDim2.fromOffset(18, 44), Size = UDim2.new(1, -36, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(200, 200, 210) })
local boardClose = button(board, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(40, 36), Text = "X", BackgroundColor3 = Color3.fromRGB(70, 72, 84) })
-- the jobs scroll when there are more than 4 (the post offices have 8)
local list = Instance.new("ScrollingFrame")
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(16, 72)
list.Size = UDim2.new(1, -24, 1, -84)
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.ScrollBarThickness = TOUCH and 8 or 6
list.ScrollBarImageColor3 = GOLD
list.Parent = board
local layout = Instance.new("UIListLayout"); layout.Padding = UDim.new(0, 8); layout.SortOrder = Enum.SortOrder.LayoutOrder; layout.Parent = list
local listPad = Instance.new("UIPadding"); listPad.PaddingRight = UDim.new(0, 10); listPad.Parent = list

local function showBoard(offer)
	for _, c in list:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	boardTitle.Text = (offer.icon or (offer.depot == "Parcels" and "📦" or "🛒")) .. "  " .. string.upper(offer.name) .. " - JOBS"
	local bonus = offer.streak and offer.streak > 1 and string.format("   Clean-driving bonus: x%.1f pay", offer.streak) or ""
	boardSub.Text = (offer.sub or "Pick a delivery. On time = more pay.") .. bonus
	for n, j in offer.jobs do
		local need = j.need or (j.locked and 1 or 0)
		local row = Instance.new("Frame")
		row.LayoutOrder = n
		row.Size = UDim2.new(1, 0, 0, 70)
		row.BackgroundColor3 = CARD
		row.Parent = list
		corner(row, 10)
		text(row, { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -150, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, Text = j.icon .. "  " .. j.name .. "   " .. j.stops .. (j.stops == 1 and " drop" or " drops") .. (need > 0 and ("  · C" .. need) or "") })
		text(row, { Position = UDim2.fromOffset(12, 32), Size = UDim2.new(1, -150, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, Text = j.desc, TextColor3 = Color3.fromRGB(190, 190, 200) })
		text(row, { Position = UDim2.fromOffset(12, 50), Size = UDim2.new(1, -150, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, Text = j.pay, TextColor3 = GREEN })
		local go = button(row, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(124, 48),
			Text = j.locked and ("🔒 C" .. need .. " licence") or "START", BackgroundColor3 = j.locked and Color3.fromRGB(70, 72, 84) or Color3.fromRGB(40, 150, 80) })
		local pad = Instance.new("UIPadding"); pad.PaddingTop = UDim.new(0, 10); pad.PaddingBottom = UDim.new(0, 10); pad.PaddingLeft = UDim.new(0, 8); pad.PaddingRight = UDim.new(0, 8); pad.Parent = go
		go.Activated:Connect(function()
			if j.locked then
				boardSub.Text = "Pass the C" .. need .. " test at the driving centre to unlock this job."
				return
			end
			remote:FireServer("Start", j.id)
		end)
	end
	board.Size = UDim2.fromOffset(460, 84 + math.min(#offer.jobs, 4) * 78)
	list.CanvasPosition = Vector2.zero
	board.Visible = true
end
boardClose.Activated:Connect(function() board.Visible = false; remote:FireServer("Dismiss") end)

---------------------------------------------------------------- job bar (top of the screen)
local bar = Instance.new("Frame")
bar.Name = "JobBar"
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, TOUCH and 6 or 8)
bar.Size = UDim2.fromOffset(TOUCH and 300 or 340, 58)
bar.BackgroundColor3 = DARK
bar.BackgroundTransparency = 0.25
bar.Visible = false
bar.Parent = gui
corner(bar, 12)
local barStroke = Instance.new("UIStroke"); barStroke.Color = GOLD; barStroke.Thickness = 2; barStroke.Parent = bar
local barTop = text(bar, { Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -56, 0, 22), TextXAlignment = Enum.TextXAlignment.Left })
local barBottom = text(bar, { Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -56, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(215, 215, 225) })
local cancel = button(bar, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(36, 36), Text = "X", BackgroundColor3 = Color3.fromRGB(120, 50, 50) })
local cancelPad = Instance.new("UIPadding"); for _, k in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do cancelPad[k] = UDim.new(0, 8) end; cancelPad.Parent = cancel
-- phones (19 Nov, creator: the bar covered the road): one thin line "🚚 3 Knoll Lane (1/3) · ⏱ 4:57 · 📍 2.2 km"
if TOUCH then
	bar.Size = UDim2.fromOffset(360, 32)
	bar.BackgroundTransparency = 0.3
	bar:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 16)
	barStroke.Thickness = 1.5
	barTop.Position = UDim2.fromOffset(12, 6)
	barTop.Size = UDim2.new(1, -50, 0, 20)
	barTop.TextScaled = false
	barTop.TextSize = 14
	barTop.RichText = true
	barTop.TextTruncate = Enum.TextTruncate.AtEnd
	barBottom.Visible = false
	cancel.Size = UDim2.fromOffset(26, 26)
	cancel.Position = UDim2.new(1, -3, 0.5, 0)
	cancel:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 13)
	for _, k in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do cancelPad[k] = UDim.new(0, 6) end
end
local confirmUntil = 0
cancel.Activated:Connect(function()
	if os.clock() < confirmUntil then
		remote:FireServer("Cancel")
		confirmUntil = 0
	else
		confirmUntil = os.clock() + 3
		barBottom.Text = "Tap X again to cancel the delivery"
		if TOUCH then barTop.Text = '<font color="#FF8C78">Tap X again to cancel</font>' end
	end
end)

---------------------------------------------------------------- toast (delivered / messages), left side under the job bar
local toast = Instance.new("Frame")
toast.Name = "Toast"
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, TOUCH and 70 or 74)
toast.Size = UDim2.fromOffset(320, 96)
toast.BackgroundColor3 = DARK
toast.BackgroundTransparency = 0.1
toast.Visible = false
toast.Parent = gui
corner(toast, 12)
local toastStroke = Instance.new("UIStroke"); toastStroke.Color = GREEN; toastStroke.Thickness = 2; toastStroke.Parent = toast
local toastTitle = text(toast, { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 26), Font = Enum.Font.GothamBlack, TextColor3 = GREEN })
local toastBody = text(toast, { Position = UDim2.fromOffset(12, 36), Size = UDim2.new(1, -24, 1, -42), Font = Enum.Font.GothamMedium, TextWrapped = true, TextScaled = false, TextSize = 15, TextYAlignment = Enum.TextYAlignment.Top })
local toastId = 0
local function showToast(title, body, colour, seconds)
	if TOUCH then
		-- phones: the thin line at the top (TownLifeClient), not a big card
		local lt = player.PlayerGui:FindFirstChild("LocalToast")
		if lt then
			lt:Fire({ title = title, text = body, colour = colour, time = math.min(seconds or 3, 3.5) })
			return
		end
	end
	toastId += 1
	local my = toastId
	toastTitle.Text = title
	toastBody.Text = body
	toastTitle.TextColor3 = colour or GREEN
	toastStroke.Color = colour or GREEN
	toast.Size = UDim2.fromOffset(320, body == "" and 40 or 96)
	toast.Visible = true
	task.delay(seconds or 4, function() if toastId == my then toast.Visible = false end end)
end

---------------------------------------------------------------- beacon + map markers
local markers = player.PlayerGui:WaitForChild("MapMarkers", 10) or Instance.new("Folder")
if not markers.Parent then markers.Name = "MapMarkers"; markers.Parent = player.PlayerGui end
local function marker(name, pos, icon, colour, big)
	local v = markers:FindFirstChild(name) or Instance.new("Vector3Value")
	v.Name = name
	v.Value = pos
	v:SetAttribute("Icon", icon)
	v:SetAttribute("Color", colour)
	v:SetAttribute("Big", big or false)
	v.Parent = markers
	return v
end
-- (22 Nov) the job boards are now in ReplicatedStorage.MapPlaces (Job = true), so both maps always show them.
-- The old depot dots read workspace.Jobs once at join, and with streaming most zones weren't loaded yet.

local beacon -- Model made by this script (only this player sees it)
local function clearBeacon()
	if beacon then beacon:Destroy(); beacon = nil end
	local m = markers:FindFirstChild("JobTarget"); if m then m:Destroy() end
end
local beaconLabel
local function setBeacon(target, home, address, stopIcon)
	clearBeacon()
	beacon = Instance.new("Model")
	beacon.Name = "DeliveryBeacon"
	local function p(name, size, cf, transparency, shape)
		local x = Instance.new("Part")
		x.Name = name; x.Anchored = true; x.CanCollide = false; x.CanQuery = false; x.CanTouch = false; x.CastShadow = false
		x.Material = Enum.Material.Neon; x.Color = GOLD; x.Size = size; x.CFrame = cf; x.Transparency = transparency
		if shape then x.Shape = shape end
		x.Parent = beacon
		return x
	end
	local ground = target - Vector3.new(0, 0, 0)
	-- tall light column (with a gap where the label sits) + a ring where to stop
	p("Column", Vector3.new(19, 3, 3), CFrame.new(ground + Vector3.new(0, 9.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), 0.55, Enum.PartType.Cylinder)
	p("ColumnTop", Vector3.new(60, 3, 3), CFrame.new(ground + Vector3.new(0, 57, 0)) * CFrame.Angles(0, 0, math.rad(90)), 0.55, Enum.PartType.Cylinder)
	p("Ring", Vector3.new(0.2, 20, 20), CFrame.new(ground + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)), 0.65, Enum.PartType.Cylinder)
	local top = p("Top", Vector3.new(1, 1, 1), CFrame.new(ground + Vector3.new(0, 23, 0)), 1)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 54)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.MaxDistance = 100000
	bb.Name = "DeliveryBeaconLabel"
	bb.Parent = top
	local f = Instance.new("Frame"); f.Size = UDim2.fromScale(1, 1); f.BackgroundColor3 = DARK; f.BackgroundTransparency = 0.2; f.Parent = bb
	corner(f, 10)
	local st = Instance.new("UIStroke"); st.Color = GOLD; st.Thickness = 2; st.Parent = f
	text(f, { Position = UDim2.fromOffset(6, 3), Size = UDim2.new(1, -12, 0, 26), Text = (stopIcon or "📦") .. " " .. address, TextColor3 = GOLD })
	beaconLabel = text(f, { Position = UDim2.fromOffset(6, 29), Size = UDim2.new(1, -12, 0, 20), Text = "", Font = Enum.Font.GothamMedium })
	beacon.Parent = workspace -- made on this computer only, so only you see it (labels can't stick to parts in the camera)
	marker("JobTarget", target, "🎯", GOLD, true):SetAttribute("Route", true) -- MiniMap draws the quickest route here
end

---------------------------------------------------------------- state from the server
local job -- latest job state
local deadlineAt = 0

local function drawBar()
	if not job then bar.Visible = false return end
	bar.Visible = true
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local dist = (root and job.target) and (Vector3.new(job.target.X, 0, job.target.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude or 0
	local left = deadlineAt - os.clock()
	if os.clock() < confirmUntil then
		if not TOUCH then barTop.Text = job.icon .. "  " .. job.address .. (job.total > 1 and ("   (" .. job.idx .. "/" .. job.total .. ")") or "") end
		return
	end
	barTop.Text = job.icon .. "  " .. job.address .. (job.total > 1 and ("   (" .. job.idx .. "/" .. job.total .. ")") or "")
	local timeTxt = left >= 0 and ("⏱ " .. clock(left)) or ("⏱ LATE " .. clock(-left))
	-- (20 Nov) "stop and hold" jobs (rescue): show the countdown while you hold still
	local holdLeft = player:GetAttribute("JobHoldLeft")
	if holdLeft then timeTxt = "🔧 Hold still... " .. holdLeft .. " s" end
	if TOUCH then
		local col = left >= 0 and (left < 20 and "#FFC850" or "#D7D7E1") or "#FF6E64"
		barTop.Text = job.icon .. " " .. job.address .. (job.total > 1 and (" (" .. job.idx .. "/" .. job.total .. ")") or "")
			.. '  <font color="' .. col .. '">' .. timeTxt .. "</font>  📍 " .. metres(dist)
			.. (job.crashes > 0 and ("  💥" .. job.crashes) or "") .. (job.paused and '  <font color="#FFC850">back to your car!</font>' or "")
		barStroke.Color = left >= 0 and GOLD or Color3.fromRGB(255, 110, 100)
		if beaconLabel then beaconLabel.Text = metres(dist) .. "  •  " .. (job.stopHint or "stop here") end
		return
	end
	barBottom.Text = timeTxt .. "   📍 " .. metres(dist) .. (job.crashes > 0 and ("   💥 " .. job.crashes) or "") .. (job.paused and "   (back to your car!)" or "")
	barBottom.TextColor3 = left >= 0 and (left < 20 and Color3.fromRGB(255, 200, 80) or Color3.fromRGB(215, 215, 225)) or Color3.fromRGB(255, 110, 100)
	barStroke.Color = left >= 0 and GOLD or Color3.fromRGB(255, 110, 100)
	if beaconLabel then beaconLabel.Text = metres(dist) .. "  •  " .. (job.stopHint or "stop here") end
end

remote.OnClientEvent:Connect(function(kind, data)
	if kind == "Offer" then
		if not job then showBoard(data) end
	elseif kind == "OfferGone" then
		board.Visible = false
	elseif kind == "Job" then
		board.Visible = false
		local newStop = not job or job.idx ~= data.idx or job.id ~= data.id
		job = data
		deadlineAt = os.clock() + (data.deadline or 0)
		if newStop and data.target then
			setBeacon(data.target, data.home, data.address, data.stopIcon)
			if data.idx == 1 then
				showToast(data.icon .. " " .. data.name .. " started!", data.startText or ("Take it to " .. data.address .. ". Follow the gold light and the 🎯 on your map, then stop by the house."), GOLD, 6)
			elseif data.stopText then
				showToast(data.icon .. " " .. data.name, data.stopText, GOLD, 5)
			end
		end
		drawBar()
	elseif kind == "Delivered" then
		local lines = {}
		table.insert(lines, data.onTime and ("On time! (" .. clock(data.took) .. ")") or ("Late (" .. clock(data.took) .. " / " .. clock(data.est) .. ")"))
		if data.tip and data.tip > 0 then table.insert(lines, "Tip " .. money(data.tip)) end
		if data.crashes > 0 then table.insert(lines, data.crashes .. (data.crashes == 1 and " crash" or " crashes") .. " (less pay)") end
		if data.mult and data.mult > 1 then table.insert(lines, string.format("Clean streak x%.1f", data.mult)) end
		if data.bonus then table.insert(lines, "Round bonus " .. money(data.bonus)) end
		if data.lines then for _, l in data.lines do table.insert(lines, 1, l) end end
		showToast((data.title or "✔ Delivered!") .. "  +" .. money(data.cash) .. "  +" .. data.xp .. " XP", table.concat(lines, "  •  "), GREEN, 5)
	elseif kind == "Ended" then
		job = nil
		clearBeacon()
		bar.Visible = false
		if data.reason == "Done" then
			task.delay(5.2, function()
				if not job then showToast("🎉 Job done!", "You earned " .. money(data.earned) .. ". " .. (data.nextText or "Go back to a depot for another job."), GOLD, 6) end
			end)
		else
			showToast("Job ended", tostring(data.reason) .. (data.earned > 0 and (". You earned " .. money(data.earned) .. ".") or "."), Color3.fromRGB(255, 140, 100), 5)
		end
	elseif kind == "Message" then
		showToast(data, "", Color3.fromRGB(255, 200, 80), 4)
	end
end)

local acc = 0
RunService.RenderStepped:Connect(function(dt)
	acc += dt
	if acc < 0.25 then return end
	acc = 0
	if job then drawBar() end
	if beacon then
		-- the column pulses gently
		local t = 0.5 + 0.12 * math.sin(os.clock() * 3)
		for _, n in { "Column", "ColumnTop" } do local col = beacon:FindFirstChild(n); if col then col.Transparency = t end end
	end
end)
