-- Writes Timberline Forest terrain from ForestGen. Studio only (Luau).
local W = {}
local G
local T = workspace.Terrain
local MAT = {Enum.Material.Grass, Enum.Material.LeafyGrass, Enum.Material.Ground, Enum.Material.Mud,
	Enum.Material.Rock, Enum.Material.Slate, Enum.Material.Sand, Enum.Material.Pebble, Enum.Material.Snow,
	Enum.Material.Asphalt, Enum.Material.Limestone, Enum.Material.Basalt}
local AIR, WATER = Enum.Material.Air, Enum.Material.Water
local CH, N = 128, 32
W.OFF = 2 -- smooth terrain land surface sits 2 studs above yb + 4 * occupancy (water does not)
W.stats = {chunks = 0, voxels = 0, skipped = 0, t = 0}

function W.setGen(g) G = g end

local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end

-- one 128x128 chunk; union = keep existing terrain where it is fuller
function W.chunk(x0, z0, union, gate)
	local H, WL, M, K = {}, {}, {}, {}
	local any = false
	for i = 0, N + 1 do
		local cx = x0 + (i - 1) * 4 + 2
		local Hi, Wi, Mi, Ki = {}, {}, {}, {}
		for k = 0, N + 1 do
			local cz = z0 + (k - 1) * 4 + 2
			local ok
			if gate then ok = G.inGateway(cx, cz) and not G.inDomain(cx, cz) else ok = G.inDomain(cx, cz) end
			if ok then
				local h, wl, m, b, kind = G.sample(cx, cz)
				if gate and h <= 0.4 and not wl and kind == 0 then
					Hi[k] = false
				else
					Hi[k] = h - W.OFF Wi[k] = wl or false Mi[k] = m Ki[k] = kind
					if i >= 1 and i <= N and k >= 1 and k <= N then any = true end
				end
			else
				Hi[k] = false
			end
		end
		H[i] = Hi WL[i] = Wi M[i] = Mi K[i] = Ki
	end
	if not any then W.stats.skipped += 1 return false end
	local ymin, ymax = 1e9, -1e9
	local colBottom, colMat = {}, {}
	for i = 1, N do
		colBottom[i] = {} colMat[i] = {}
		for k = 1, N do
			local h = H[i][k]
			if h then
				local hl = H[i - 1][k] or h local hr = H[i + 1][k] or h
				local hd = H[i][k - 1] or h local hu = H[i][k + 1] or h
				local sx, sz = (hr - hl) / 8, (hu - hd) / 8
				local slope = math.sqrt(sx * sx + sz * sz)
				local m = M[i][k]
				local kind = K[i][k]
				if kind == 0 and (m == 1 or m == 2 or m == 3 or m == 4 or m == 11 or m == 8) then
					if slope > 1.7 then m = 6 elseif slope > 0.95 then m = 5 end
				end
				if kind == 0 and m ~= 6 and h + W.OFF > 470 and slope < 1.25 then m = 9 end
				colMat[i][k] = m
				local hb = math.min(h, hl, hr, hd, hu) - 12
				if gate then hb = math.max(hb, -6) end
				colBottom[i][k] = hb
				ymin = math.min(ymin, hb)
				ymax = math.max(ymax, h, WL[i][k] or h)
			end
		end
	end
	ymin = math.floor(ymin / 4) * 4
	ymax = math.ceil(ymax / 4) * 4 + 4
	local NY = (ymax - ymin) / 4
	local region = Region3.new(Vector3.new(x0, ymin, z0), Vector3.new(x0 + CH, ymax, z0 + CH))
	local oldM, oldO
	if union then oldM, oldO = T:ReadVoxels(region, 4) end
	local mats, occs = table.create(N), table.create(N)
	for i = 1, N do
		local mi, oi = table.create(NY), table.create(NY)
		for j = 1, NY do mi[j] = table.create(N, AIR) oi[j] = table.create(N, 0) end
		mats[i] = mi occs[i] = oi
		for k = 1, N do
			local h = H[i][k]
			if h then
				local wl = WL[i][k]
				local hb = colBottom[i][k]
				local surf = MAT[colMat[i][k]]
				local deep = (colMat[i][k] == 5 or colMat[i][k] == 6) and Enum.Material.Rock or Enum.Material.Ground
				for j = 1, NY do
					local yb = ymin + (j - 1) * 4
					local m, o = AIR, 0
					if yb + 4 > hb then
						local ol = clamp((h - yb) / 4, 0, 1)
						if ol > 0 then
							if wl and wl > yb and ol < 0.5 and (h + W.OFF) < wl then
								m, o = WATER, clamp((wl - yb) / 4, 0, 1)
							else
								m, o = ((h - yb) > 10) and deep or surf, ol
							end
						elseif wl and wl > yb then
							m, o = WATER, clamp((wl - yb) / 4, 0, 1)
						end
					end
					if union then
						local om, oo = oldM[i][j][k], oldO[i][j][k]
						if om ~= AIR and om ~= WATER and (oo >= o or m == WATER) then m, o = om, oo end
					end
					if o > 0 then mi[j][k] = m oi[j][k] = o end
				end
			elseif union then
				for j = 1, NY do mi[j][k] = oldM[i][j][k] oi[j][k] = oldO[i][j][k] end
			end
		end
	end
	-- empty the region first: writing water over a voxel that holds some ground keeps the ground
	T:FillRegion(region, 4, AIR)
	T:WriteVoxels(region, 4, mats, occs)
	W.stats.chunks += 1
	W.stats.voxels += N * N * NY
	return true
end

-- cut a pass through the old wall terrain along the parkway
function W.passChunk(x0, z0, xlo, xhi, zlo, zhi)
	local cols = {}
	local any = false
	for i = 1, N do
		cols[i] = {}
		local cx = x0 + (i - 1) * 4 + 2
		for k = 1, N do
			local cz = z0 + (k - 1) * 4 + 2
			if cx >= xlo and cx < xhi and cz >= zlo and cz < zhi then
				local y, d, hw, sh = G.roadInfo(cx, cz)
				if y then
					cols[i][k] = {y = y, d = d, hw = hw, sh = sh}
					any = true
				end
			end
		end
	end
	if not any then return false end
	local region = Region3.new(Vector3.new(x0, -16, z0), Vector3.new(x0 + CH, 496, z0 + CH))
	local mats, occs = T:ReadVoxels(region, 4)
	local NY = mats.Size.Y
	for i = 1, N do
		for k = 1, N do
			local c = cols[i][k]
			if c then
				local top = -16
				for j = NY, 1, -1 do
					if mats[i][j][k] ~= AIR and mats[i][j][k] ~= WATER and occs[i][j][k] > 0 then
						top = -16 + (j - 1) * 4 + occs[i][j][k] * 4
						break
					end
				end
				local flat = c.hw + c.sh
				local target
				local fill = false
				if c.d <= flat then
					target = c.y - 0.15
					fill = true
				else
					local bw = math.min(8 + math.abs(top - c.y) * 1.1, 194)
					local u = clamp((c.d - flat) / bw, 0, 1)
					u = u * u * (3 - 2 * u)
					target = c.y - 0.15 + (top - (c.y - 0.15)) * u
				end
				if target < top or fill then
					local surf
					if c.d <= c.hw then surf = Enum.Material.Asphalt
					elseif c.d <= flat then surf = Enum.Material.Pebble
					else surf = Enum.Material.Rock end
					for j = 1, NY do
						local yb = -16 + (j - 1) * 4
						if yb >= target then
							mats[i][j][k] = AIR occs[i][j][k] = 0
						elseif yb + 4 > target then
							mats[i][j][k] = surf occs[i][j][k] = clamp((target - yb) / 4, 0.05, 1)
						elseif fill and yb + 4 > target - 16 then
							if mats[i][j][k] == AIR or occs[i][j][k] < 1 then
								mats[i][j][k] = Enum.Material.Rock occs[i][j][k] = 1
							end
						elseif target - yb < 12 and mats[i][j][k] ~= AIR then
							mats[i][j][k] = Enum.Material.Rock
						end
					end
				end
			end
		end
	end
	T:WriteVoxels(region, 4, mats, occs)
	return true
end

-- reshape a chunk of the removed old wall into forest land (read, then set each column)
function W.wallChunk(x0, z0)
	local cols = {}
	local any = false
	for i = 1, N do
		cols[i] = {}
		local cx = x0 + (i - 1) * 4 + 2
		for k = 1, N do
			local cz = z0 + (k - 1) * 4 + 2
			if G.inWallFootprint(cx, cz) then
				local h, wl, m, b, kind = G.sample(cx, cz)
				local t = 0
				if cx < G.GATE_X and cz > -1600 then t = math.max(t, G.smooth((cz + 1600) / 600)) end
				if cz < G.GATE_Z and cx > 400 then t = math.max(t, G.smooth((cx - 400) / 600)) end
				cols[i][k] = {h = h, wl = wl, m = m, t = t}
				any = true
			end
		end
	end
	if not any then return false end
	local region = Region3.new(Vector3.new(x0, -32, z0), Vector3.new(x0 + CH, 544, z0 + CH))
	local mats, occs = T:ReadVoxels(region, 4)
	local NY = mats.Size.Y
	for i = 1, N do
		for k = 1, N do
			local c = cols[i][k]
			if c then
				local top, topMat = nil, nil
				for j = NY, 1, -1 do
					local mm = mats[i][j][k]
					if mm ~= AIR and mm ~= WATER and occs[i][j][k] > 0 then
						top = -32 + (j - 1) * 4 + occs[i][j][k] * 4 + W.OFF
						topMat = mm
						break
					end
				end
				local h, wl, surf = c.h, c.wl, MAT[c.m]
				if top and c.t > 0 then
					h = c.h + (top - c.h) * c.t
					if c.t > 0.5 then wl = nil surf = topMat end
				end
				h = h - W.OFF -- (water has no offset)
				for j = 1, NY do
					local yb = -32 + (j - 1) * 4
					if yb >= h then
						if wl and wl > yb then mats[i][j][k] = WATER occs[i][j][k] = clamp((wl - yb) / 4, 0, 1)
						else mats[i][j][k] = AIR occs[i][j][k] = 0 end
					elseif yb + 4 > h then
						local o = clamp((h - yb) / 4, 0, 1)
						if wl and wl > yb and o < 0.5 and (h + W.OFF) < wl then mats[i][j][k] = WATER occs[i][j][k] = clamp((wl - yb) / 4, 0, 1)
						else mats[i][j][k] = surf occs[i][j][k] = math.max(o, 0.05) end
					elseif yb + 4 > h - 16 then
						mats[i][j][k] = (h - yb > 10) and Enum.Material.Ground or surf
						occs[i][j][k] = 1
					end
				end
			end
		end
	end
	T:WriteVoxels(region, 4, mats, occs)
	return true
end

function W.chunkList(which)
	local L = {}
	local function add(xa, xb, za, zb, union, gate)
		for x = xa, xb - 1, CH do
			for z = za, zb - 1, CH do L[#L + 1] = {x, z, union, gate} end
		end
	end
	if which == "west" or which == "all" then add(-8704, -3456, -10112, -128, false, false) end
	if which == "north" or which == "all" then add(-3456, 1920, -10112, -6528, false, false) end
	if which == "gate" or which == "all" then add(-2560, -640, -5632, -896, true, true) end
	if which == "wall" then
		add(-3456, -2432, -6528, -896, false, false)
		add(-2432, 1024, -6528, -5376, false, false)
	end
	return L
end

function W.run(list, startAt)
	_G.FW = {done = startAt or 0, total = #list, state = "running", err = nil}
	task.spawn(function()
		local t0 = os.clock()
		for n = (startAt or 0) + 1, #list do
			if _G.FW.stop then _G.FW.state = "stopped" return end
			local c = list[n]
			local ok, err
			if W.mode == "wall" then ok, err = pcall(W.wallChunk, c[1], c[2]) else ok, err = pcall(W.chunk, c[1], c[2], c[3], c[4]) end
			if not ok then _G.FW.state = "error" _G.FW.err = tostring(err) .. " at " .. c[1] .. "," .. c[2] return end
			_G.FW.done = n
			_G.FW.secs = os.clock() - t0
			task.wait()
		end
		_G.FW.state = "done"
	end)
end

return W
