-- StuntZones (25 Nov): where jumps count and cars float a little in the air (Rustvale, both sides of the highway).
-- The two shapes are the creator's red lines (same as DevTools.RustvaleBuilder RV.POLY). Used by StuntServer and StuntClient.
local Z = {}
Z.POLYS = {
	{{2490,-3692},{2531,-4025},{2399,-4401},{2045,-4563},{1546,-4374},{1188,-4101},{938,-3762},{800,-3415},{784,-2987},{861,-2666},{934,-2356},{939,-2035},{914,-1793},{940,-1570},{1012,-1317},{1145,-1038},{1348,-1014},{1573,-1026},{1784,-901},{1959,-670},{2121,-354},{2259,-32},{2380,153},{2580,163},{2743,37},{2837,-156},{2755,-545},{2643,-942},{2553,-1365},{2485,-1823},{2361,-2272},{2206,-2715},{2177,-2989},{2325,-3322}},
	{{3139,-3997},{3408,-3540},{3616,-3248},{3653,-2854},{3614,-2318},{3676,-1641},{3793,-1159},{3755,-644},{3712,-166},{3739,270},{3715,645},{3754,916},{3746,1108},{3532,1121},{3098,983},{2882,849},{2714,656},{2599,431},{2724,349},{2865,223},{3036,5},{3081,-208},{2971,-610},{2855,-1026},{2769,-1472},{2647,-1923},{2521,-2391},{2468,-2882},{2614,-3268}},
}
local function inside(poly, x, z)
	local c = false
	local j = #poly
	for i = 1, #poly do
		local a, b = poly[i], poly[j]
		if ((a[2] > z) ~= (b[2] > z)) and (x < (b[1] - a[1]) * (z - a[2]) / (b[2] - a[2]) + a[1]) then c = not c end
		j = i
	end
	return c
end
function Z.inStunt(pos)
	if pos.X < 600 or pos.X > 4000 or pos.Z < -4800 or pos.Z > 1300 then return false end
	for _, poly in Z.POLYS do if inside(poly, pos.X, pos.Z) then return true end end
	return false
end
-- the highway runs between the two shapes; it is never a stunt zone
return Z
