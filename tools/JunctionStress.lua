-- JunctionStress (dev tool): run from the Server command bar in Play:
--   require(game.ServerStorage.DevTools.JunctionStress:Clone()).run(Vector3.new(-405,0,78), 40)
-- Feeds AI cars into every approach of one junction (only when the start spot is free) and reports
-- AI-AI body overlaps that start inside the junction, give-way decisions, longest wait and deadlocks.
local M = {}
function M.run(C, secs)
	local G = require(game.ReplicatedStorage.Traffic.RoadGraph)
	local starts = {}
	for i, p in G.pos do
		local d = (Vector3.new(p.X, 0, p.Z) - C).Magnitude
		if d > 50 and d < 62 and math.abs(p.Y - C.Y) < 6 then
			local nx = G.nxt[i] and G.nxt[i][1]
			if nx and (Vector3.new(G.pos[nx].X, 0, G.pos[nx].Z) - C).Magnitude < d - 1 then table.insert(starts, i) end
		end
	end
	local dbg = game.ServerStorage.TrafficDebug
	local tc = workspace.TrafficCars
	local function boxHit(a, b)
		for _, o in { Vector3.zero, Vector3.new(0, 0, b.Size.Z / 2 - 0.6), Vector3.new(0, 0, -b.Size.Z / 2 + 0.6), Vector3.new(b.Size.X / 2 - 0.4, 0, 0), Vector3.new(-b.Size.X / 2 + 0.4, 0, 0) } do
			local q = a.CFrame:PointToObjectSpace(b.CFrame:PointToWorldSpace(o))
			if math.abs(q.X) < a.Size.X / 2 - 0.2 and math.abs(q.Z) < a.Size.Z / 2 - 0.2 then return true end
		end
		return false
	end
	local seenClear, counted = {}, {}
	local nO, gw, maxStill, spawned = 0, 0, 0, 0
	local still = {}
	local t0, nextSpawn = os.clock(), 0
	while os.clock() - t0 < secs do
		task.wait(0.15)
		if os.clock() > nextSpawn and os.clock() - t0 < secs - 12 then
			nextSpawn = os.clock() + 2.5
			for _, s in starts do
				local free = true
				for _, m in tc:GetChildren() do
					local h = m.PrimaryPart
					if h and (h.Position - G.pos[s]).Magnitude < 16 then free = false break end
				end
				if free then
					local ok, m = pcall(function() return dbg:Invoke("spawnAt", s) end)
					if ok and m then spawned += 1 end
				end
			end
		end
		local list = {}
		for _, m in tc:GetChildren() do
			local h = m.PrimaryPart
			if h and (Vector3.new(h.Position.X, 0, h.Position.Z) - C).Magnitude < 75 then
				table.insert(list, m)
				if (m:GetAttribute("Why") or ""):find("give way") then gw += 1 end
				if h.AssemblyLinearVelocity.Magnitude < 0.5 and not (m:GetAttribute("Why") or ""):find("park") then still[m] = (still[m] or 0) + 0.15; maxStill = math.max(maxStill, still[m]) else still[m] = 0 end
			end
		end
		for i = 1, #list do
			for j = i + 1, #list do
				local a, b = list[i].PrimaryPart, list[j].PrimaryPart
				local k = list[i]:GetDebugId() .. list[j]:GetDebugId()
				if (b.Position - a.Position).Magnitude < 20 and (boxHit(a, b) or boxHit(b, a)) then
					if seenClear[k] and not counted[k] and (Vector3.new(a.Position.X, 0, a.Position.Z) - C).Magnitude < 40 then counted[k] = true; nO += 1 end
				else
					seenClear[k] = true
				end
			end
		end
	end
	return string.format("approaches %d spawned %d | new AI-AI overlaps in junction %d | give-way samples %d | longest wait %.1fs | deadlocks freed %s",
		#starts, spawned, nO, gw, maxStill, tostring(tc:GetAttribute("DeadlocksFreed")))
end
return M
