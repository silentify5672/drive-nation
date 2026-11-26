-- PartHeatmap (dev tool, 2026-11-17): where are the most parts? Phones struggle where parts pile up.
--   require(game.ServerStorage.DevTools.PartHeatmap:Clone()).run(256, 15)  -> top cells and their biggest folders
local M = {}
function M.run(cell, top)
	cell = cell or 256; top = top or 15
	local cells, total = {}, 0
	for _, p in workspace:GetDescendants() do
		if p:IsA("BasePart") and not p:IsA("Terrain") then
			total += 1
			local k = math.floor(p.Position.X / cell) .. "," .. math.floor(p.Position.Z / cell)
			local c = cells[k]
			if not c then c = { n = 0, by = {}, k = k }; cells[k] = c end
			c.n += 1
			local a = p
			local depth = 0
			while a.Parent and a.Parent ~= workspace and depth < 30 do a = a.Parent; depth += 1 end
			local b = p
			for _ = 1, depth - 2 do b = b.Parent end
			local key = b:GetFullName():gsub("^Workspace%.", "")
			c.by[key] = (c.by[key] or 0) + 1
		end
	end
	local list = {}
	for _, c in cells do table.insert(list, c) end
	table.sort(list, function(a, b) return a.n > b.n end)
	local out = { "parts in workspace: " .. total }
	for i = 1, math.min(top, #list) do
		local c = list[i]
		local subs = {}
		for k, v in c.by do table.insert(subs, { k = k, v = v }) end
		table.sort(subs, function(a, b) return a.v > b.v end)
		local s = {}
		for j = 1, math.min(3, #subs) do table.insert(s, subs[j].k .. " " .. subs[j].v) end
		local x, z = c.k:match("(-?%d+),(-?%d+)")
		table.insert(out, string.format("(%d,%d) %d parts: %s", tonumber(x) * cell + cell / 2, tonumber(z) * cell + cell / 2, c.n, table.concat(s, " | ")))
	end
	return table.concat(out, "\n")
end
return M
