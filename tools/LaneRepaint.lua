-- LaneRepaint (24 Nov 2026): turns grass / dirt / mud on a TERRAIN road back into asphalt along the AI lanes,
-- WITHOUT changing the ground's shape (LanePave re-carves the surface at the lane height, which digs a trench where
-- the lane points sit a little under the road, e.g. the Highcrest junctions).
--   R.paint(centre, radius, half) -> number of spots repainted (half = how far either side of the lane, default 5)
local R = {}
local FROM = { Enum.Material.Grass, Enum.Material.Ground, Enum.Material.LeafyGrass, Enum.Material.Mud }

function R.paint(centre, radius, half)
	half = half or 5
	local G = require(game.ReplicatedStorage.Traffic.RoadGraph)
	local T = workspace.Terrain
	local seen, n = {}, 0
	local c2 = Vector3.new(centre.X, 0, centre.Z)
	for i, a in G.pos do
		if (Vector3.new(a.X, 0, a.Z) - c2).Magnitude < radius + 20 and math.abs(a.Y - centre.Y) < 40 then
			for _, j in (G.nxt[i] or {}) do
				local b = G.pos[j]
				if b and (b - a).Magnitude < 80 then
					local k = math.max(1, math.floor((b - a).Magnitude / 2))
					for s = 0, k do
						local p = a:Lerp(b, s / k)
						if (Vector3.new(p.X, 0, p.Z) - c2).Magnitude < radius then
							local key = math.floor(p.X / 4) .. "," .. math.floor(p.Z / 4) .. "," .. math.floor(p.Y / 8)
							if not seen[key] then
								seen[key] = true
								local r = Region3.new(p - Vector3.new(half, 4, half), p + Vector3.new(half, 6, half)):ExpandToGrid(4)
								for _, m in FROM do T:ReplaceMaterial(r, 4, m, Enum.Material.Asphalt) end
								n += 1
								if n % 60 == 0 then task.wait() end
							end
						end
					end
				end
			end
		end
	end
	return n
end

return R
