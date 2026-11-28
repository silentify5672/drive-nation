-- Timberline Forest: where every tree and plant goes. Plain Lua (Lua 5.3 preview + Luau).
local P = {}
local floor, sqrt, abs, min, max = math.floor, math.sqrt, math.abs, math.min, math.max
P.TYPE_NAMES = {"Pine","Spruce","Oak","Birch","DeadTree","Bush","Fern","Rock","Log","Stump","Reeds","Flowers",
	"TallPine","YoungFir","Maple","Willow","Poplar","BigOak","Aspen","Sapling","BerryBush","FlowerBush","Juniper","GrassTuft","Mushrooms"}
P.CELL = 12
-- no trees on the Forest Link road and the gateway connector (27 Nov): {x1,z1,x2,z2,radius}
P.KEEPOUT = {{-1902,-3616,-1895,-3309,20},{-1868,-3308,-1072,-3269,24},{-14,-1405,-54,-1405,24},{-54,-1405,-94,-1405,24},{-94,-1405,-134,-1405,24},{-134,-1405,-173,-1405,24},{-173,-1405,-213,-1405,24},{-213,-1405,-253,-1405,24},{-253,-1405,-293,-1405,24},{-293,-1405,-333,-1405,24},{-333,-1405,-373,-1405,24},{-373,-1405,-413,-1405,24},{-413,-1405,-453,-1405,24},{-453,-1405,-492,-1405,24},{-492,-1405,-532,-1405,24},{-532,-1405,-572,-1405,24},{-572,-1405,-608,-1405,24},{-608,-1405,-647,-1413,24},{-647,-1413,-683,-1430,24},{-683,-1430,-713,-1456,24},{-713,-1456,-735,-1489,24},{-735,-1489,-747,-1527,24},{-747,-1527,-750,-1563,24},{-750,-1563,-750,-1603,24},{-750,-1603,-750,-1643,24},{-750,-1643,-750,-1683,24},{-750,-1683,-750,-1723,24},{-750,-1723,-750,-1763,24},{-750,-1763,-750,-1803,24},{-750,-1803,-750,-1842,24},{-750,-1842,-750,-1882,24},{-750,-1882,-750,-1922,24},{-750,-1922,-750,-1962,24},{-750,-1962,-750,-2002,24},{-750,-2002,-750,-2042,24},{-750,-2042,-750,-2082,24},{-750,-2082,-750,-2122,24},{-750,-2122,-750,-2162,24},{-750,-2162,-750,-2202,24},{-750,-2202,-750,-2242,24},{-750,-2242,-750,-2282,24},{-750,-2282,-750,-2322,24},{-750,-2322,-750,-2362,24},{-750,-2362,-750,-2401,24},{-750,-2401,-750,-2441,24},{-750,-2441,-750,-2481,24},{-750,-2481,-750,-2521,24},{-750,-2521,-750,-2561,24},{-750,-2561,-750,-2601,24},{-750,-2601,-750,-2641,24},{-750,-2641,-750,-2681,24},{-750,-2681,-750,-2721,24},{-750,-2721,-750,-2761,24},{-750,-2761,-750,-2801,24},{-750,-2801,-750,-2841,24},{-750,-2841,-750,-2881,24},{-750,-2881,-750,-2920,24},{-750,-2920,-750,-2960,24},{-750,-2960,-750,-3000,24},{-750,-3000,-750,-3040,24},{-750,-3040,-752,-3076,24},{-752,-3076,-762,-3115,24},{-762,-3115,-778,-3151,24},{-778,-3151,-800,-3184,24},{-800,-3184,-828,-3212,24},{-828,-3212,-861,-3235,24},{-861,-3235,-897,-3252,24},{-897,-3252,-936,-3262,24},{-936,-3262,-971,-3265,24},{-971,-3265,-1010,-3266,24},{-1010,-3266,-1048,-3268,24},{-1048,-3268,-1072,-3269,24}}
function P.blocked(x, z)
	for i = 1, #P.KEEPOUT do
		local k = P.KEEPOUT[i]
		local ax, az, bx, bz = k[1], k[2], k[3], k[4]
		local dx, dz = bx - ax, bz - az
		local t = ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)
		if t < 0 then t = 0 elseif t > 1 then t = 1 end
		local ex, ez = x - (ax + dx * t), z - (az + dz * t)
		if ex * ex + ez * ez < k[5] * k[5] then return true end
	end
	return false
end
-- trees per 100x100 by biome (1..11)
P.TREE_DENS = {9.5, 4.8, 7.2, 3.2, 12.0, 4.0, 4.8, 2.9, 5.6, 4.0, 4.8}
-- tree types and the mix by biome
P.TREES = {1, 2, 3, 4, 5, 13, 14, 15, 16, 17, 18, 19, 20}
--            pine spr  oak  bir  dead tallp yfir maple wil  pop  bigoak aspen sapl
P.MIX = {
	{0.30, 0.18, 0.00, 0.03, 0.05, 0.22, 0.15, 0.00, 0.00, 0.00, 0.00, 0.04, 0.03},
	{0.30, 0.10, 0.00, 0.00, 0.15, 0.25, 0.15, 0.00, 0.00, 0.00, 0.00, 0.05, 0.00},
	{0.20, 0.08, 0.12, 0.10, 0.00, 0.15, 0.08, 0.10, 0.00, 0.00, 0.00, 0.07, 0.10},
	{0.30, 0.00, 0.00, 0.10, 0.25, 0.15, 0.10, 0.00, 0.00, 0.00, 0.00, 0.00, 0.10},
	{0.08, 0.05, 0.35, 0.07, 0.00, 0.00, 0.03, 0.20, 0.00, 0.00, 0.10, 0.05, 0.07},
	{0.20, 0.00, 0.20, 0.15, 0.00, 0.00, 0.00, 0.08, 0.15, 0.07, 0.00, 0.10, 0.05},
	{0.12, 0.00, 0.20, 0.25, 0.00, 0.00, 0.05, 0.07, 0.00, 0.06, 0.00, 0.15, 0.10},
	{0.00, 0.10, 0.00, 0.20, 0.30, 0.00, 0.00, 0.00, 0.25, 0.00, 0.00, 0.05, 0.10},
	{0.12, 0.00, 0.20, 0.07, 0.20, 0.00, 0.00, 0.15, 0.00, 0.08, 0.08, 0.00, 0.10},
	{0.20, 0.00, 0.25, 0.12, 0.00, 0.00, 0.10, 0.10, 0.00, 0.06, 0.00, 0.10, 0.07},
	{0.35, 0.20, 0.00, 0.00, 0.00, 0.25, 0.20, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00},
}
-- small things per 100x100 by biome; 1 = more in woods, 2 = more in clearings, 3 = bushes, 0 = even
P.SMALLT = {6, 21, 22, 23, 7, 12, 24, 25, 8, 9, 10}
P.SMALLK = {3, 3, 3, 3, 1, 2, 2, 1, 0, 0, 0}
P.SMALL = {
	{0.4, 0.2, 0.0, 0.8, 1.2, 0.2, 0.3, 0.3, 0.6, 0.2, 0.1},
	{0.3, 0.0, 0.0, 0.8, 0.0, 0.0, 0.3, 0.0, 0.9, 0.1, 0.05},
	{0.5, 0.4, 0.1, 0.2, 0.9, 0.3, 0.6, 0.3, 0.2, 0.35, 0.9},
	{0.3, 0.1, 0.0, 0.4, 0.0, 0.0, 0.5, 0.0, 0.8, 0.1, 0.1},
	{0.7, 0.5, 0.2, 0.1, 3.0, 0.1, 0.2, 1.0, 0.2, 0.3, 0.15},
	{0.5, 0.3, 0.4, 0.1, 0.5, 0.6, 1.2, 0.1, 0.15, 0.1, 0.05},
	{0.4, 0.3, 0.6, 0.1, 0.2, 1.6, 2.0, 0.1, 0.12, 0.08, 0.05},
	{0.6, 0.3, 0.1, 0.1, 0.3, 0.2, 1.0, 0.2, 0.1, 0.15, 0.05},
	{0.6, 0.4, 0.3, 0.1, 0.5, 0.3, 0.8, 0.3, 0.15, 0.2, 0.15},
	{0.6, 0.3, 0.4, 0.1, 0.5, 0.6, 1.0, 0.1, 0.12, 0.1, 0.05},
	{0.1, 0.0, 0.0, 0.5, 0.0, 0.0, 0.2, 0.0, 0.6, 0.05, 0.0},
}
-- size range by type (min, max); trees also get a rare giant
P.SCALE = {
	[1] = {0.6, 1.3}, [2] = {0.6, 1.3}, [3] = {0.6, 1.25}, [4] = {0.6, 1.3}, [5] = {0.6, 1.3},
	[13] = {0.7, 1.35}, [14] = {0.5, 1.2}, [15] = {0.6, 1.25}, [16] = {0.7, 1.25}, [17] = {0.7, 1.3},
	[18] = {0.8, 1.2}, [19] = {0.6, 1.3}, [20] = {0.5, 1.2},
}

local function cellRng(G, ix, iz, salt)
	local s = (ix * 73856 + iz * 19349 + salt * 83492) % 2147483647
	if s < 0 then s = s + 2147483647 end
	return G.newRng(s + 7)
end

local function inPad(G, x, z)
	for i = 1, #G.PADS do
		local q = G.PADS[i]
		local dx, dz = x - q[1], z - q[2]
		if dx * dx + dz * dz < (q[3] * 0.85) ^ 2 then return true end
	end
	return false
end

function P.cell(G, ix, iz, out)
	local C = P.CELL
	local x0, z0 = ix * C, iz * C
	local cx, cz = x0 + C / 2, z0 + C / 2
	local inD = G.inDomain(cx, cz)
	local inG = (not inD) and G.inGateway(cx, cz) and cx < -800
	if not inD and not inG then return end
	if inG and G.hwyDist(cx, cz) < 190 then return end
	local h, wl, m, biome, kind = G.sample(cx, cz)
	if kind ~= 0 then return end
	if P.blocked(cx, cz) then return end
	if biome == 11 and h > 360 then return end
	local dr, dt = G.pathClear(cx, cz)
	local r = cellRng(G, ix, iz, 1)
	local hx = G.sample(cx + 6, cz) local hz = G.sample(cx, cz + 6)
	local slope = sqrt(((hx - h) / 6) ^ 2 + ((hz - h) / 6) ^ 2)
	local _, wE = G.sample(cx + 10, cz) local _, wW = G.sample(cx - 10, cz)
	local _, wN = G.sample(cx, cz + 10) local _, wS = G.sample(cx, cz - 10)
	local nearWater = (wl ~= nil) or wE or wW or wN or wS
	local pad = inPad(G, cx, cz)
	local cl = 0.5 + G.fbm(cx / 330 + 17.7, cz / 330 + 4.1, 3) * 1.6
	if cl < 0.05 then cl = 0.05 end
	if cl > 1.7 then cl = 1.7 end
	local alt = 1
	if biome == 11 then alt = max(0, 1 - (h - 180) / 180) end
	local function jit() return x0 + C * (0.15 + 0.7 * r.float()), z0 + C * (0.15 + 0.7 * r.float()) end
	if nearWater and not wl and m ~= 7 then
		local pr = (biome == 8) and 0.9 or 0.55
		if r.float() < pr then
			local x, z = jit()
			out(11, x, z, r.range(0.8, 1.3), r.range(0, 360), 0)
		end
		return
	end
	if wl then return end
	local okTree = (not pad) and m ~= 7 and slope < 0.85 and dr > 6 and dt > 4
	local grove = G.smooth((cl - 0.55) / 0.25)
	local pt = P.TREE_DENS[biome] * 0.85 / 10000 * C * C * (0.12 + 2.6 * grove) * alt
	if okTree and r.float() < pt then
		local mix = P.MIX[biome]
		local u = r.float()
		local typ = P.TREES[1]
		local acc = 0
		for k = 1, #P.TREES do acc = acc + mix[k] if u < acc then typ = P.TREES[k] break end end
		if typ == 15 and r.float() < 0.75 then typ = 3 end -- maples are a rare red accent
		local x, z = jit()
		local sr = P.SCALE[typ]
		local sc = sr[1] + (sr[2] - sr[1]) * r.float()
		if typ ~= 20 and typ ~= 14 and r.float() < 0.07 then sc = sc * r.range(1.3, 1.6) end
		out(typ, x, z, sc, r.range(0, 360), r.range(-4, 4))
	end
	local S = P.SMALL[biome]
	local A = C * C / 10000
	local okSmall = dr > 3 and dt > 2 and m ~= 7
	if not okSmall then return end
	local rocky = slope > 0.6
	for i = 1, #P.SMALLT do
		local t = P.SMALLT[i]
		local k = P.SMALLK[i]
		local d = S[i]
		if k == 1 then d = d * cl
		elseif k == 2 then d = d * (1.6 - cl * 0.6)
		elseif k == 3 then d = d * (0.5 + cl * 0.5) * (pad and 0.3 or 1) end
		if t == 8 and rocky then d = d * 2 end
		if t == 24 then d = d * 0.6 elseif t == 10 then d = d * 0.7 end
		if (t == 9 or t == 10) and pad then d = 0 end
		if d > 0 and r.float() < d * A then
			local x, z = jit()
			local lo, hi = 0.7, 1.4
			if t == 8 then lo, hi = 0.5, 1.9 elseif t == 24 or t == 25 then lo, hi = 0.7, 1.5 end
			out(t, x, z, r.range(lo, hi), r.range(0, 360), 0)
		end
	end
end

function P.box(G, xa, xb, za, zb, out)
	local C = P.CELL
	for ix = floor(xa / C) - 1, floor(xb / C) + 1 do
		local cx = ix * C + C / 2
		if cx >= xa and cx < xb then
			for iz = floor(za / C) - 1, floor(zb / C) + 1 do
				local cz = iz * C + C / 2
				if cz >= za and cz < zb then P.cell(G, ix, iz, out) end
			end
		end
	end
end

return P
