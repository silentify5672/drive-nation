-- PlaygroundClient (24-25 Nov 2026): the parts of the playgrounds that move YOUR character (smooth on your screen).
--   Slides (PG_Slide): "Slide down" prompt at the top, or step onto the top of the slide. Follows the slide's path
--     (attachments P1..Pn on the first chute), so wavy slides work too.
--   Fire pole (PG_Pole), zip line (PG_Zip), monkey bars (PG_MonkeyBars): prompts; Jump lets go early.
--   Trampolines (PG_Trampoline): land on them to bounce (hold Jump for a bigger bounce).
--   Swings (PG_SwingSeat): while you sit on one it swings itself higher, up to a nice height.
-- Server side: ServerScriptService.PlaygroundServer. Equipment: ServerStorage.DevTools.PlaygroundKit2.
local CS = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local PPS = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local function charBits()
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return c, hum, root end
end

---------------------------------------------------------------- (25 Nov) hanging pose for the zip line, monkey bars and fire pole
-- Uses the character's own climbing animation (from its Animate script, so it suits R15 and R6 and every
-- avatar). Played on your own character, so every player sees it:
--   monkey bars: the climb loop = hand over hand;  zip line: held on the frame with both arms up;
--   fire pole: the climb played slowly backwards (sliding down).
-- how far above the root part the hands are (measured 25 Nov, R15 climb animation):
--   monkey bars: the reaching hand ~2.0; zip line (frame 0.26, both arms up): ~1.45
local HAND_UP = 2.0
local HAND_ZIP = 1.5
local function climbAnim(c)
	local anim = c:FindFirstChild("Animate")
	local folder = anim and anim:FindFirstChild("climb")
	local a = folder and folder:FindFirstChildOfClass("Animation")
	if a then return a end
	local fallback = Instance.new("Animation")
	fallback.AnimationId = c:FindFirstChild("UpperTorso") and "rbxassetid://507765644" or "http://www.roblox.com/asset/?id=180436334"
	return fallback
end
local function startHang(c, hum, kind)
	local anim = c:FindFirstChild("Animate")
	if anim then anim.Disabled = true end
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	for _, t in animator:GetPlayingAnimationTracks() do t:Stop(0.1) end
	local ok, track = pcall(function() return animator:LoadAnimation(climbAnim(c)) end)
	if not ok or not track then return function() end, nil end
	track.Priority = Enum.AnimationPriority.Action4
	track.Looped = true
	if kind == "bars" then
		track:Play(0.15, 1, 1.3)
	elseif kind == "pole" then
		track:Play(0.1, 1, -0.7)
	else
		track:Play(0.1, 1, 0)
		track.TimePosition = 0.25
	end
	return function() end, track
end
local function endHang(c, hum, track)
	if track then track:Stop(0.15) end
	local anim = c:FindFirstChild("Animate")
	if anim then anim.Disabled = false end
end

---------------------------------------------------------------- a ride along a line of points
local busy = false
-- pts: world points for the character's root; opts: { speed, accel, maxSpeed, pose = "sit"|"hang", face, exitVel, letGo }
local function ride(pts, opts)
	if busy or #pts < 2 then return end
	local c, hum, root = charBits()
	if not c or hum.SeatPart then return end
	busy = true
	local segs, total = {}, 0
	for i = 1, #pts - 1 do
		local len = (pts[i + 1] - pts[i]).Magnitude
		table.insert(segs, { a = pts[i], b = pts[i + 1], len = len, start = total })
		total += len
	end
	if opts.pose == "sit" then hum.Sit = true else hum.PlatformStand = true end
	local hangStep, hangTrack
	if opts.pose == "hang" then hangStep, hangTrack = startHang(c, hum, opts.hang or "zip") end
	local t0 = os.clock()
	-- a handle that travels along the zip line with you (only on your screen; others see your arms up)
	local trolley, tparts
	if opts.trolley then
		tparts = {}
		trolley = Instance.new("Model")
		trolley.Name = "ZipTrolley"
		local function tp(size, col)
			local p = Instance.new("Part")
			p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false
			p.Size = size p.Color = col p.Material = Enum.Material.Metal
			p.Parent = trolley
			return p
		end
		tparts.Wheel = tp(Vector3.new(0.6, 0.7, 1.2), Color3.fromRGB(60, 60, 66))
		tparts.Bar = tp(Vector3.new(3.2, 0.3, 0.3), Color3.fromRGB(230, 70, 50))
		tparts.Rod = tp(Vector3.new(0.2, 1.6, 0.2), Color3.fromRGB(60, 60, 66))
		trolley.Parent = workspace
	end
	local d, speed = 0, opts.speed or 6
	local let = false
	local jumpConn = hum:GetPropertyChangedSignal("Jump"):Connect(function() if hum.Jump and opts.letGo and d > 1 then let = true end end)
	local conn
	local function finish()
		conn:Disconnect() jumpConn:Disconnect()
		if hangStep then endHang(c, hum, hangTrack) end
		if trolley then trolley:Destroy() end
		hum.Sit = false
		hum.PlatformStand = false
		hum:ChangeState(Enum.HumanoidStateType.Freefall)
		local s = segs[#segs]
		local dir = (s.b - s.a).Unit
		root.AssemblyLinearVelocity = Vector3.new(dir.X, 0, dir.Z) * (opts.exitVel or 14) + Vector3.new(0, opts.exitUp or 3, 0)
		task.delay(0.5, function() busy = false end)
	end
	conn = RunService.Heartbeat:Connect(function(dt)
		if not root.Parent or hum.Health <= 0 then
			conn:Disconnect() jumpConn:Disconnect() busy = false
			if trolley then trolley:Destroy() end
			if hangTrack then hangTrack:Stop() end
			return
		end
		speed = math.min(speed + (opts.accel or 25) * dt, opts.maxSpeed or 26)
		d = math.min(total, d + speed * dt)
		local s = segs[#segs]
		for _, sg in segs do if d <= sg.start + sg.len then s = sg break end end
		local p = s.a:Lerp(s.b, math.clamp((d - s.start) / math.max(s.len, 0.01), 0, 1))
		if opts.bob then p += Vector3.new(0, math.abs(math.sin(d * 1.7)) * opts.bob, 0) end
		local flat = Vector3.new(s.b.X - s.a.X, 0, s.b.Z - s.a.Z)
		local look = opts.face or (flat.Magnitude > 0.1 and flat.Unit or root.CFrame.LookVector)
		root.CFrame = CFrame.lookAt(p, p + look)
		root.AssemblyLinearVelocity = (s.b - s.a).Unit * speed
		root.AssemblyAngularVelocity = Vector3.zero
		if hangStep then hangStep(os.clock() - t0) end
		if trolley then
			-- hands are about HAND above the root; the bar sits in the hands, the wheel on the cable
			local hand = p + Vector3.new(0, opts.hand or 2.9, 0)
			local fwd = (s.b - s.a).Unit
			local side = look:Cross(Vector3.yAxis).Unit
			tparts.Bar.CFrame = CFrame.fromMatrix(hand, side, Vector3.yAxis)
			tparts.Rod.CFrame = CFrame.new(hand + Vector3.new(0, 0.8, 0))
			tparts.Wheel.CFrame = CFrame.lookAt(hand + Vector3.new(0, 1.7, 0), hand + Vector3.new(0, 1.7, 0) + fwd)
		end
		if d >= total or let then finish() end
	end)
end

---------------------------------------------------------------- slides
local function slidePoints(chute)
	local pts = {}
	for i = 1, chute:GetAttribute("Points") or 0 do
		local a = chute:FindFirstChild("P" .. i)
		if a then table.insert(pts, a.WorldPosition) end
	end
	return pts
end
local function slide(chute)
	local pts = slidePoints(chute)
	if #pts >= 2 then ride(pts, { pose = "sit", speed = 8, accel = 30, maxSpeed = 30, exitVel = 18 }) end
end
local function hookSlide(chute)
	chute.Touched:Connect(function(hit)
		local c, hum, root = charBits()
		if not c or not hit:IsDescendantOf(c) or busy then return end
		local p1 = chute:FindFirstChild("P1")
		-- only from the top (walking up from the bottom doesn't start a ride)
		if p1 and (root.Position - p1.WorldPosition).Magnitude < 4.5 then slide(chute) end
	end)
end

---------------------------------------------------------------- prompts
PPS.PromptTriggered:Connect(function(prompt)
	local holder = prompt.Parent
	local part = holder and (holder:IsA("Attachment") and holder.Parent or holder)
	if not part then return end
	local c, hum, root = charBits()
	if not c then return end
	if prompt.Name == "SlidePrompt" and CS:HasTag(part, "PG_Slide") then
		slide(part)
	elseif prompt.Name == "PolePrompt" and CS:HasTag(part, "PG_Pole") then
		local top, bottom = part:GetAttribute("Top"), part:GetAttribute("Bottom")
		if top and bottom then ride({ root.Position, top, bottom }, { pose = "hang", hang = "pole", speed = 6, accel = 40, maxSpeed = 22, exitVel = 2, exitUp = 0 }) end
	elseif prompt.Name == "ZipPrompt" and CS:HasTag(part, "PG_Zip") then
		local s, e = part:FindFirstChild("Start"), part:FindFirstChild("End")
		if s and e then
			-- the wheel rides on the cable: the hands are 1.7 under it, the root HAND_UP under the hands
			local hang = Vector3.new(0, -(1.7 + HAND_ZIP), 0)
			local a, b = s.WorldPosition + hang, e.WorldPosition + hang
			local back = (a - b) * Vector3.new(1, 0, 1)
			back = back.Magnitude > 0 and back.Unit * 1.5 or Vector3.zero
			ride({ root.Position, a, b - back }, { pose = "hang", hang = "zip", trolley = true, hand = HAND_ZIP, speed = 4, accel = 14, maxSpeed = 34, exitVel = 10, letGo = true })
		end
	elseif prompt.Name == "BarsPrompt" and CS:HasTag(part, "PG_MonkeyBars") then
		local A, B = part:FindFirstChild("A"), part:FindFirstChild("B")
		if A and B then
			-- hands on the bars (the bars are 0.15 thick)
			local hang = Vector3.new(0, -(HAND_UP - 0.1), 0)
			local a, b = A.WorldPosition + hang, B.WorldPosition + hang
			-- start from whichever end you're at
			if (root.Position - b).Magnitude < (root.Position - a).Magnitude then a, b = b, a end
			local dir = (b - a).Unit
			ride({ a + Vector3.new(0, 1.5, 0), a + dir * 2, b - dir * 2, b + Vector3.new(0, 1.5, 0) }, { pose = "hang", hang = "bars", speed = 7, accel = 0, maxSpeed = 7, bob = 0.35, exitVel = 3, letGo = true })
		end
	end
end)

---------------------------------------------------------------- trampolines
local lastBounce = 0
local function hookTrampoline(mat)
	mat.Touched:Connect(function(hit)
		local c, hum, root = charBits()
		if not c or not hit:IsDescendantOf(c) or hum.SeatPart or busy then return end
		if os.clock() - lastBounce < 0.3 then return end
		if root.AssemblyLinearVelocity.Y > 8 then return end
		lastBounce = os.clock()
		local big = UIS:IsKeyDown(Enum.KeyCode.Space) or hum.Jump
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X * 0.6, big and 92 or 72, v.Z * 0.6)
		hum:ChangeState(Enum.HumanoidStateType.Freefall)
	end)
end

---------------------------------------------------------------- swings: pump while you sit on one
local G = workspace.Gravity
RunService.Heartbeat:Connect(function(dt)
	local c, hum, root = charBits()
	if not c then return end
	local seat = hum.SeatPart
	if not seat or not CS:HasTag(seat, "PG_SwingSeat") then return end
	local hinge = seat:FindFirstChildOfClass("HingeConstraint")
	local a0 = hinge and hinge.Attachment0
	if not a0 then return end
	local pivot = a0.WorldPosition
	local axis = a0.WorldAxis
	local r = seat.Position - pivot
	local R = r.Magnitude
	if R < 1 then return end
	local t = axis:Cross(r.Unit)
	if t.Magnitude < 0.1 then return end
	t = t.Unit
	local v = seat.AssemblyLinearVelocity:Dot(t)
	local cosA = math.clamp(-r.Unit.Y, -1, 1)
	local e = G * R * (1 - cosA) + v * v / 2
	local maxA = math.deg(math.acos(math.clamp(1 - e / (G * R), -1, 1)))
	local near = math.deg(math.acos(cosA)) < 28
	if maxA < 58 and near then
		local add = math.abs(v) < 0.6 and 3 or (6 * dt)
		local sign = v >= 0 and 1 or -1
		seat.AssemblyLinearVelocity += t * add * sign
	end
end)

local function watch(tag, fn)
	for _, x in CS:GetTagged(tag) do task.spawn(fn, x) end
	CS:GetInstanceAddedSignal(tag):Connect(fn)
end
watch("PG_Slide", hookSlide)
watch("PG_Trampoline", hookTrampoline)
