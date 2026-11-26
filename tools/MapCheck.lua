-- MapCheck (round 52, creator 17:22: "thorough checks ... no random gaps between roads ... no grass on roads")
-- Run from the command bar / tools in Edit:  local M = require(game.ServerStorage.DevTools.MapCheck)
--   M.lanes()        walks every AI lane (RoadGraph) and raycasts the road under it every 2 studs:
--                    gaps (nothing under), terrain on the road, things in the way, steps / bumps.
--   M.report(list)   groups problems by place (20-stud cells), worst first.
local CS = game:GetService("CollectionService")
local G = require(game.ReplicatedStorage.Traffic.RoadGraph)
local M = {}

local ROADISH = { [Enum.Material.Asphalt] = true, [Enum.Material.Concrete] = true, [Enum.Material.Pavement] = true,
	[Enum.Material.Slate] = true, [Enum.Material.Cobblestone] = true, [Enum.Material.SmoothPlastic] = true,
	[Enum.Material.Plastic] = true, [Enum.Material.Basalt] = true, [Enum.Material.Brick] = true, [Enum.Material.Metal] = true,
	[Enum.Material.DiamondPlate] = true, [Enum.Material.Granite] = true, [Enum.Material.Limestone] = true }

function M.isRoad(p)
	if not p or p == workspace.Terrain then return false end
	if p:GetAttribute("RoadSurface") then return true end
	local n = p.Name
	if n == "Surface" or n == "Carriageway" or n:match("^Segment") or n:match("^Seg_") or n:match("^Ring") or n == "Driveway"
		or n:match("^Notch") or n:match("^Lane") or n:match("^Aisle") or n:match("^Row") or n:match("^Bay") or n == "Pad"
		or n:match("Deck") or n:match("Ramp") or n:match("Road") or n:match("Line") or n:match("Dash") or n:match("Marking")
		or n:match("Patch") or n:match("Join") or n:match("Fill") or n:match("Apron") or n:match("Junction") or n:match("Crossing")
		or n:match("Zebra") or n:match("Stripe") or n:match("Arrow") or n:match("Box") or n:match("Stop") or n:match("GiveWay") then
		return true
	end
	return ROADISH[p.Material] and p.Size.Y <= 3 and (p.Size.X * p.Size.Z) > 30
end

local function params()
	local ex = {}
	for _, c in CS:GetTagged("Car") do table.insert(ex, c) end
	for _, n in { "TrafficCars", "TrafficPool", "Cars", "_Inspect", "MapCheckMarkers" } do
		local f = workspace:FindFirstChild(n)
		if f then table.insert(ex, f) end
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = ex
	rp.IgnoreWater = true
	return rp
end

-- first solid thing under p (skips see-through and non-colliding decoration like lane paint is fine to hit)
local function down(p, rp)
	local origin = p + Vector3.new(0, 1.6, 0)
	for _ = 1, 4 do
		local r = workspace:Raycast(origin, Vector3.new(0, -9, 0), rp)
		if not r then return nil end
		local i = r.Instance
		if i ~= workspace.Terrain and (i.Transparency >= 0.95 or (not i.CanCollide and not M.isRoad(i))) then
			origin = r.Position - Vector3.new(0, 0.01, 0)
		else
			return r
		end
	end
	return nil
end

function M.lanes(step)
	step = step or 2
	local rp = params()
	local out = {}
	local seen = {}
	local count, rays = 0, 0
	for i, a in G.pos do
		for _, j in (G.nxt[i] or {}) do
			local key = i < j and (i .. "_" .. j) or (j .. "_" .. i)
			if not seen[key] then
				seen[key] = true
				local b = G.pos[j]
				if b then
					local len = (b - a).Magnitude
					if len < 400 then
						local n = math.max(1, math.floor(len / step))
						local lastY
						for k = 0, n do
							local p = a:Lerp(b, k / n)
							rays += 1
							local r = down(p, rp)
							local kind, info
							if not r then kind = "gap"
							elseif r.Instance == workspace.Terrain then kind = "terrain"; info = r.Material.Name
							elseif not M.isRoad(r.Instance) then kind = "blocked"; info = r.Instance:GetFullName()
							end
							if r and lastY and math.abs(r.Position.Y - lastY) > 0.6 * (len / n) + 0.35 then
								table.insert(out, { kind = "step", p = p, info = string.format("%.2f", r.Position.Y - lastY) })
							end
							if r then lastY = r.Position.Y end
							if kind then table.insert(out, { kind = kind, p = p, info = info }) end
							if r and not kind then
								local up = workspace:Raycast(r.Position + Vector3.new(0, 0.6, 0), Vector3.new(0, 4.4, 0), rp)
								if up and (up.Instance == workspace.Terrain or (up.Instance.CanCollide and up.Instance.Transparency < 0.95)) then
									table.insert(out, { kind = "lowroof", p = p, info = up.Instance == workspace.Terrain and up.Material.Name or up.Instance:GetFullName() })
								end
							end
						end
					end
				end
			end
		end
		count += 1
		if count % 400 == 0 then task.wait() end
	end
	M.last = out
	return out, rays
end

function M.report(list, maxLines)
	list = list or M.last
	local cells = {}
	for _, e in list do
		local k = e.kind .. "|" .. math.floor(e.p.X / 20) .. "," .. math.floor(e.p.Z / 20)
		local c = cells[k]
		if not c then c = { kind = e.kind, n = 0, p = e.p, info = e.info }; cells[k] = c end
		c.n += 1
	end
	local arr = {}
	for _, c in cells do table.insert(arr, c) end
	table.sort(arr, function(x, y) return x.n > y.n end)
	local lines = {}
	local totals = {}
	for _, e in list do totals[e.kind] = (totals[e.kind] or 0) + 1 end
	local t = {}
	for k, v in totals do table.insert(t, k .. "=" .. v) end
	table.insert(lines, "totals: " .. table.concat(t, ", ") .. "  cells: " .. #arr)
	for i = 1, math.min(maxLines or 60, #arr) do
		local c = arr[i]
		table.insert(lines, string.format("%s x%d at %.0f,%.0f,%.0f %s", c.kind, c.n, c.p.X, c.p.Y, c.p.Z, tostring(c.info or "")))
	end
	M.cells = arr
	return table.concat(lines, "\n")
end

return M
