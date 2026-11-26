-- LaneKerbPush (24 Nov 2026): AI lane points where a car's body (5.6 wide) would ride over a pavement / kerb
-- (mostly turn paths that cut the corner at small estate junctions). Each such point is moved sideways, away from
-- the pavement, by the smallest step (0.5 .. 3.5 studs) that clears it. The moves are written into
-- ReplicatedStorage.Traffic.RoadGraph_Fix (matched by the saved position, so a lane map rebuild keeps them).
--   K.run(dry) -> report text   (dry = true: only report)
local K = {}
local HALF = 2.8

local function isKerb(p)
	if not p:IsA("BasePart") or not p.CanCollide or p.Transparency > 0.5 then return false end
	local n = p.Name
	return n:find("Pavement") ~= nil or n:find("Kerb") ~= nil or n:find("Curb") ~= nil
end

function K.run(dry)
	local folder = game.ReplicatedStorage.Traffic
	-- raw saved positions (what RoadGraph_Fix matches) and links
	local raw = {}
	local c = 0
	while folder:FindFirstChild("RoadGraph_P" .. (c + 1)) do
		c += 1
		for _, v in require(folder["RoadGraph_P" .. c]:Clone()) do table.insert(raw, v) end
	end
	local rawPos = {}
	for i = 1, #raw / 3 do rawPos[i] = Vector3.new(raw[i * 3 - 2], raw[i * 3 - 1], raw[i * 3]) end
	local nxt = {}
	local n = 0
	while folder:FindFirstChild("RoadGraph_N" .. (n + 1)) do
		n += 1
		for _, v in require(folder["RoadGraph_N" .. n]:Clone()) do table.insert(nxt, v) end
	end
	local fixes = require(folder.RoadGraph_Fix:Clone())
	local byFrom = {}
	for _, f in fixes do byFrom[string.format("%.1f,%.1f", f.from.X, f.from.Z)] = f end
	local cur = {}
	for i, p in rawPos do
		local f = byFrom[string.format("%.1f,%.1f", p.X, p.Z)]
		cur[i] = (f and (p - f.from).Magnitude < 0.1) and f.to or p
	end
	local prv = {}
	for i in cur do for _, j in (nxt[i] or {}) do prv[j] = prv[j] or {}; table.insert(prv[j], i) end end
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { workspace.Terrain }
	for _, nm in { "TrafficCars", "TrafficPool", "Cars", "PlayerCars" } do local f = workspace:FindFirstChild(nm) if f then table.insert(ex, f) end end
	op.FilterDescendantsInstances = ex
	local function blocked(p, dir)
		local cf = CFrame.lookAt(p + Vector3.new(0, 0.9, 0), p + Vector3.new(0, 0.9, 0) + dir)
		for _, part in workspace:GetPartBoundsInBox(cf, Vector3.new(HALF * 2, 1, 2.5), op) do
			if isKerb(part) and part.Position.Y + part.Size.Y / 2 > p.Y + 0.25 then return part end
		end
		return nil
	end
	local moves, stuck, count = {}, {}, 0
	for i, p in cur do
		count += 1
		if count % 800 == 0 then task.wait() end
		if p.Y < 30 then -- town and estates (mountain roads are terrain, no kerbs in the lane)
			local a = prv[i] and prv[i][1]
			local b = nxt[i] and nxt[i][1]
			local dir = ((b and cur[b] or p) - (a and cur[a] or p)) * Vector3.new(1, 0, 1)
			if dir.Magnitude > 0.5 then
				dir = dir.Unit
				local kerb = blocked(p, dir)
				if kerb then
					local right = Vector3.new(-dir.Z, 0, dir.X)
					local side = ((kerb.Position - p) * Vector3.new(1, 0, 1)):Dot(right) > 0 and -1 or 1
					local done = false
					for s = 0.5, 3.5, 0.5 do
						local q = p + right * side * s
						if not blocked(q, dir) then
							table.insert(moves, { i = i, from = rawPos[i], to = q, s = s, kerb = kerb:GetFullName() })
							done = true
							break
						end
					end
					if not done then table.insert(stuck, { p = p, kerb = kerb:GetFullName() }) end
				end
			end
		end
	end
	local lines = { string.format("%d lane points over a kerb: %d can be moved clear, %d can't (kerb on both sides?)", #moves + #stuck, #moves, #stuck) }
	for k = 1, math.min(12, #stuck) do table.insert(lines, string.format("  stuck at %.0f,%.0f,%.0f by %s", stuck[k].p.X, stuck[k].p.Y, stuck[k].p.Z, stuck[k].kerb:gsub("Workspace%.", ""))) end
	K.moves, K.stuck = moves, stuck
	if dry or #moves == 0 then return table.concat(lines, "\n") end
	-- write: keep the old fixes that don't touch these points, add the new ones
	local moved = {}
	for _, m in moves do moved[string.format("%.1f,%.1f", m.from.X, m.from.Z)] = m end
	local buf = {}
	for _, f in fixes do
		if not moved[string.format("%.1f,%.1f", f.from.X, f.from.Z)] then
			table.insert(buf, string.format("\t{ from = Vector3.new(%.3f, %.3f, %.3f), to = Vector3.new(%.2f, %.3f, %.2f) },", f.from.X, f.from.Y, f.from.Z, f.to.X, f.to.Y, f.to.Z))
		end
	end
	for _, m in moves do
		table.insert(buf, string.format("\t{ from = Vector3.new(%.3f, %.3f, %.3f), to = Vector3.new(%.2f, %.3f, %.2f) }, -- kerb push %.1f", m.from.X, m.from.Y, m.from.Z, m.to.X, m.to.Y, m.to.Z, m.s))
	end
	local bk = game.ServerStorage:FindFirstChild("RoadGraph_Fix_Backup_24Nov")
	if not bk then bk = folder.RoadGraph_Fix:Clone() bk.Name = "RoadGraph_Fix_Backup_24Nov" bk.Parent = game.ServerStorage end
	folder.RoadGraph_Fix.Source = "-- Hand fixes for lane nodes that ran over pavement or grass (map check 2026-11-17; kerb pushes from\n-- DevTools.LaneKerbPush 2026-11-24). Each entry moves the node found at 'from' (within 0.1 studs) to 'to'.\n-- Applied by RoadGraph after loading.\nreturn {\n" .. table.concat(buf, "\n") .. "\n}\n"
	return table.concat(lines, "\n") .. "\nwritten " .. #buf .. " fixes"
end

return K
