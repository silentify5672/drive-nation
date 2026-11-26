-- HiddenParts (dev tool, 2026-11-18, creator: "just do 1" = remove parts nobody can see)
-- A part is removed only if it is COMPLETELY inside one other solid, opaque block part (all 8 corners, at least 0.05 in from every face), or is an
-- exact copy of another part in the same spot. Skipped: invisible parts (zones), parts with anything inside them
-- (lights, prompts, guis, welds, attachments...), parts with attributes or tags, seats, glass, and anything a script
-- might look for by a special name. Removed parts go to ServerStorage.HiddenPartsBackup with their old path.
--   local HP = require(game.ServerStorage.DevTools.HiddenParts:Clone())
--   HP.scan(root) -> list ; HP.remove(list) ; HP.restore()
local CS = game:GetService("CollectionService")
local M = {}
local SKIP_NAMES = { "Zone", "Spawn", "Seat", "Prompt", "Point", "Spot", "Anchor", "Hull", "Chassis", "Door", "Hit", "Trigger", "Probe", "Marker", "Screen", "Sign", "Glass", "Window", "Light", "Lamp" }
local function skippable(p)
	if not p:IsA("BasePart") or p:IsA("Terrain") or p:IsA("Seat") or p:IsA("VehicleSeat") or p:IsA("SpawnLocation") then return true end
	if p.Transparency > 0.05 or #p:GetChildren() > 0 or next(p:GetAttributes()) ~= nil or #CS:GetTags(p) > 0 then return true end
	if p.Material == Enum.Material.Glass or p.Material == Enum.Material.Neon or p.Material == Enum.Material.ForceField then return true end
	for _, n in SKIP_NAMES do if string.find(p.Name, n) then return true end end
	-- anything welded to it / moving
	if not p.Anchored then return true end
	return false
end
local function isContainer(c)
	return c:IsA("Part") and c.Shape == Enum.PartType.Block and c.Transparency == 0 and c.Material ~= Enum.Material.Glass
		and c.Material ~= Enum.Material.ForceField and not c:FindFirstChildWhichIsA("SpecialMesh")
end
local function inside(p, c)
	local h = p.Size / 2
	local hc = c.Size / 2 - Vector3.new(0.05, 0.05, 0.05) -- strictly inside: a part flush with a face can still show
	for _, x in { -1, 1 } do for _, y in { -1, 1 } do for _, z in { -1, 1 } do
		local w = p.CFrame:PointToWorldSpace(Vector3.new(x * h.X, y * h.Y, z * h.Z))
		local l = c.CFrame:PointToObjectSpace(w)
		if math.abs(l.X) > hc.X or math.abs(l.Y) > hc.Y or math.abs(l.Z) > hc.Z then return false end
	end end end
	return true
end
function M.scan(root)
	local list, n = {}, 0
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { root }
	local gone = {}
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") then
			n += 1
			if n % 400 == 0 then task.wait() end
			if not skippable(p) and not gone[p] then
				for _, c in workspace:GetPartBoundsInBox(p.CFrame, p.Size, op) do
					if c ~= p and not gone[c] then
						local dup = c.ClassName == p.ClassName and c.Size == p.Size and c.CFrame == p.CFrame
						if (dup and not skippable(c)) or (isContainer(c) and c.Size.Magnitude > p.Size.Magnitude * 0.999 and inside(p, c)
							and (c.CanCollide or not p.CanCollide)) then
							table.insert(list, p)
							gone[p] = true
							break
						end
					end
				end
			end
		end
	end
	return list, n
end
function M.remove(list)
	local bk = game.ServerStorage:FindFirstChild("HiddenPartsBackup") or Instance.new("Folder")
	bk.Name = "HiddenPartsBackup"
	bk.Parent = game.ServerStorage
	for i, p in list do
		if p.Parent then
			p:SetAttribute("WasAt", p.Parent:GetFullName())
			p.Parent = bk
		end
		if i % 300 == 0 then task.wait() end
	end
	return #bk:GetChildren()
end
function M.restore()
	local bk = game.ServerStorage:FindFirstChild("HiddenPartsBackup")
	if not bk then return 0 end
	local n = 0
	for _, p in bk:GetChildren() do
		local path = p:GetAttribute("WasAt")
		local parent = game
		for seg in string.gmatch(path or "", "[^%.]+") do parent = parent and parent:FindFirstChild(seg) end
		if parent then p:SetAttribute("WasAt", nil); p.Parent = parent; n += 1 end
	end
	return n
end
return M
