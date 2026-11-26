-- BadgeCover (dev tool, 2026-11-17 logo sweep): cover a real-brand badge on a car template by clicking it in a
-- Studio screenshot. Put a copy of the template in the world, take a screen_capture from camPos looking at lookAt,
-- note the badge's pixel (px, py) on the 1304 x 790 image, then:
--   BC.cover(cloneModel, templateModel, camPos, lookAt, px, py, w, h, colour or nil (= colour of the part hit))
-- It casts a ray through that pixel, finds the clone's surface, and adds a thin plate (named "BadgeCover") flat on
-- that surface to BOTH the clone (to check) and the template (welded to its PrimaryPart with a Weld, C0 set).
local M = {}
M.W, M.H, M.FOV = 1304, 790, 70
function M.ray(camPos, lookAt, px, py)
	local look = (lookAt - camPos).Unit
	local right = look:Cross(Vector3.yAxis).Unit
	local up = right:Cross(look).Unit
	local t = math.tan(math.rad(M.FOV / 2))
	local nx = (px - M.W / 2) / (M.H / 2) * t
	local ny = -(py - M.H / 2) / (M.H / 2) * t
	return (look + right * nx + up * ny).Unit
end
local function plate(cf, w, h, colour, mat)
	local p = Instance.new("Part")
	p.Name = "BadgeCover"
	p.Size = Vector3.new(w, h, 0.05)
	p.CFrame = cf
	p.Color = colour
	p.Material = mat or Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end
function M.cover(clone, template, camPos, lookAt, px, py, w, h, colour, round, faceDir)
	local dir = M.ray(camPos, lookAt, px, py)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	local vis = {}
	for _, d in clone:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 0.95 and d.Name ~= "BadgeCover" then table.insert(vis, d) end end
	rp.FilterDescendantsInstances = vis
	local hit = workspace:Raycast(camPos, dir * 60, rp)
	if not hit then return false, "no hit" end
	local n = hit.Normal
	-- faceDir "front" / "back": face straight out of the car (grilles, where the surface is bumpy)
	if faceDir == "front" then n = clone:GetPivot().LookVector elseif faceDir == "back" then n = -clone:GetPivot().LookVector end
	local push = faceDir and 0.12 or 0.03
	local cfW = CFrame.lookAt(hit.Position + n * push, hit.Position + n * (push + 1))
	local col = colour or hit.Instance.Color
	-- on the clone (preview)
	local a = plate(cfW, w, h, col)
	if round then local m = Instance.new("SpecialMesh"); m.MeshType = Enum.MeshType.Cylinder; m.Parent = a; a.Size = Vector3.new(0.05, h, w); a.CFrame = cfW * CFrame.Angles(0, math.rad(90), 0) end
	a.Anchored = true
	a.Parent = clone
	-- on the template
	local rel = clone:GetPivot():ToObjectSpace(a.CFrame)
	local b = a:Clone()
	b.Anchored = false
	b.CFrame = template:GetPivot() * rel
	local hull = template.PrimaryPart
	local wd = Instance.new("Weld")
	wd.Part0, wd.Part1 = hull, b
	wd.C0 = hull.CFrame:ToObjectSpace(b.CFrame)
	wd.Parent = b
	b:SetAttribute("Sweep", "2026-11-17")
	b.Parent = template
	return true, hit.Instance.Name
end
return M
