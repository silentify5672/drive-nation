-- CarSurfaceMap (developer tool used by Claude): reads a detailed car's real mesh shape and texture, so lamps,
-- grilles and panels can be fitted exactly onto the body (raycasts only hit the rough collision hull).
-- M.map(car, view, step) -> grid of the body as seen straight from the front (view = "front") or the back ("rear"):
--   cell = { z, n (normal), c (texture colour), part } in CHASSIS space (-Z = front, +X = right).
-- M.zAt(grid, x, y) -> surface z, normal at that point (nil if no body there).
local M = {}
local AS = game:GetService("AssetService")
local V = Vector3.new

local cache = {}
local function loadMesh(p)
	if cache[p.MeshId] then return cache[p.MeshId] end
	local em = AS:CreateEditableMeshAsync(Content.fromUri(p.MeshId))
	local tris = {}
	local mn, mx = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, v in em:GetVertices() do local q = em:GetPosition(v); mn = mn:Min(q); mx = mx:Max(q) end
	for _, f in em:GetFaces() do
		local vs = em:GetFaceVertices(f)
		local ok, uvs = pcall(function() return em:GetFaceUVs(f) end)
		local t = { em:GetPosition(vs[1]), em:GetPosition(vs[2]), em:GetPosition(vs[3]) }
		if ok and uvs and #uvs >= 3 then t.uv = { em:GetUV(uvs[1]), em:GetUV(uvs[2]), em:GetUV(uvs[3]) } end
		table.insert(tris, t)
	end
	em:Destroy()
	local res = { tris = tris, centre = (mn + mx) / 2, meshSize = mx - mn }
	cache[p.MeshId] = res
	return res
end

local imgCache = {}
local function loadImage(id)
	if not id or id == "" then return nil end
	if imgCache[id] ~= nil then return imgCache[id] or nil end
	local ok, img = pcall(function() return AS:CreateEditableImageAsync(Content.fromUri(id)) end)
	if not ok then imgCache[id] = false return nil end
	local size = img.Size
	local buf = img:ReadPixelsBuffer(Vector2.zero, size)
	img:Destroy()
	local res = { w = size.X, h = size.Y, buf = buf }
	imgCache[id] = res
	return res
end
local function sample(img, uv)
	if not img or not uv then return nil end
	local x = math.clamp(math.floor((uv.X % 1) * img.w), 0, img.w - 1)
	local y = math.clamp(math.floor((uv.Y % 1) * img.h), 0, img.h - 1)
	local i = (y * img.w + x) * 4
	return Color3.fromRGB(buffer.readu8(img.buf, i), buffer.readu8(img.buf, i + 1), buffer.readu8(img.buf, i + 2))
end
M.sample = sample

-- triangles of a body part in chassis space
function M.partTris(p, base)
	local m = loadMesh(p)
	local sc = p.Size / m.meshSize
	local cf = base:ToObjectSpace(p.CFrame)
	local out = {}
	for _, t in m.tris do
		local a = cf:PointToWorldSpace((t[1] - m.centre) * sc)
		local b = cf:PointToWorldSpace((t[2] - m.centre) * sc)
		local c = cf:PointToWorldSpace((t[3] - m.centre) * sc)
		table.insert(out, { a, b, c, uv = t.uv })
	end
	return out
end

-- view: "front" (looking at the car's nose, nearest = smallest z) or "rear"
function M.map(car, view, step, names)
	step = step or 0.05
	local ch = car.Chassis
	local base = ch.CFrame
	local front = view == "front"
	local x0, x1, y0, y1 = -4, 4, -2, 3.8
	local nx, ny = math.floor((x1 - x0) / step), math.floor((y1 - y0) / step)
	local grid = { step = step, x0 = x0, y0 = y0, nx = nx, ny = ny, front = front, cells = {} }
	local cells = grid.cells
	local count = 0
	for _, p in car.Body:GetChildren() do
		if p:IsA("MeshPart") and (not names or names[p.Name]) then
			local sa = p:FindFirstChildOfClass("SurfaceAppearance")
			local img = loadImage(sa and sa.ColorMap or p.TextureID)
			for _, t in M.partTris(p, base) do
				count += 1
				if count % 1500 == 0 then task.wait() end
				local a, b, c = t[1], t[2], t[3]
				local n = (b - a):Cross(c - a)
				if n.Magnitude > 1e-9 then
					n = n.Unit
					local facing = front and -n.Z or n.Z
					if facing < 0 then n = -n; facing = -facing end -- double sided
					if facing > 0.08 then
						local minX, maxX = math.min(a.X, b.X, c.X), math.max(a.X, b.X, c.X)
						local minY, maxY = math.min(a.Y, b.Y, c.Y), math.max(a.Y, b.Y, c.Y)
						local i0, i1 = math.max(0, math.ceil((minX - x0) / step - 0.5)), math.min(nx - 1, math.floor((maxX - x0) / step - 0.5))
						local j0, j1 = math.max(0, math.ceil((minY - y0) / step - 0.5)), math.min(ny - 1, math.floor((maxY - y0) / step - 0.5))
						local d = (b.Y - c.Y) * (a.X - c.X) + (c.X - b.X) * (a.Y - c.Y)
						if math.abs(d) > 1e-12 then
							for i = i0, i1 do
								local px = x0 + (i + 0.5) * step
								for j = j0, j1 do
									local py = y0 + (j + 0.5) * step
									local w1 = ((b.Y - c.Y) * (px - c.X) + (c.X - b.X) * (py - c.Y)) / d
									local w2 = ((c.Y - a.Y) * (px - c.X) + (a.X - c.X) * (py - c.Y)) / d
									local w3 = 1 - w1 - w2
									if w1 >= -1e-4 and w2 >= -1e-4 and w3 >= -1e-4 then
										local z = a.Z * w1 + b.Z * w2 + c.Z * w3
										local k = j * nx + i
										local cur = cells[k]
										if not cur or (front and z < cur.z) or (not front and z > cur.z) then
											local col
											if t.uv and img then col = sample(img, t.uv[1] * w1 + t.uv[2] * w2 + t.uv[3] * w3) end
											cells[k] = { z = z, n = n, c = col, part = p.Name }
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end
	return grid
end

function M.cell(grid, x, y)
	local i = math.floor((x - grid.x0) / grid.step)
	local j = math.floor((y - grid.y0) / grid.step)
	if i < 0 or j < 0 or i >= grid.nx or j >= grid.ny then return nil end
	return grid.cells[j * grid.nx + i]
end

-- ASCII picture of a grid (for checking by eye); classify(cell) -> one character
function M.ascii(grid, classify, every)
	every = every or 2
	local lines = {}
	for j = grid.ny - 1, 0, -every do
		local row = {}
		for i = 0, grid.nx - 1, every do
			local c = grid.cells[j * grid.nx + i]
			table.insert(row, c and classify(c) or " ")
		end
		table.insert(lines, string.format("%5.2f ", grid.y0 + (j + 0.5) * grid.step) .. table.concat(row))
	end
	return table.concat(lines, "\n")
end

return M
