-- PaintColours: the colours you can pick at the dealership's paint shop (PlayerCarServer "Paint").
-- vip = only for players with the VIP pass (ShopServer sets the VIP attribute).
local C = {}
C.PRICE = 2500 -- each repaint (free for VIP)
C.List = {
	{ key = "Red", color = Color3.fromRGB(200, 30, 30) },
	{ key = "Orange", color = Color3.fromRGB(240, 120, 20) },
	{ key = "Yellow", color = Color3.fromRGB(245, 200, 30) },
	{ key = "Lime", color = Color3.fromRGB(140, 210, 50) },
	{ key = "Green", color = Color3.fromRGB(30, 120, 60) },
	{ key = "Teal", color = Color3.fromRGB(20, 150, 150) },
	{ key = "Sky", color = Color3.fromRGB(90, 170, 235) },
	{ key = "Blue", color = Color3.fromRGB(30, 80, 190) },
	{ key = "Navy", color = Color3.fromRGB(20, 35, 90) },
	{ key = "Purple", color = Color3.fromRGB(110, 60, 170) },
	{ key = "Pink", color = Color3.fromRGB(240, 120, 170) },
	{ key = "White", color = Color3.fromRGB(240, 240, 240) },
	{ key = "Silver", color = Color3.fromRGB(165, 165, 172) },
	{ key = "Grey", color = Color3.fromRGB(90, 92, 98) },
	{ key = "Black", color = Color3.fromRGB(22, 22, 26) },
	{ key = "Brown", color = Color3.fromRGB(110, 70, 40) },
	{ key = "Gold", color = Color3.fromRGB(212, 175, 80), vip = true },
	{ key = "Rose gold", color = Color3.fromRGB(220, 150, 135), vip = true },
	{ key = "Racing green", color = Color3.fromRGB(10, 70, 40), vip = true },
	{ key = "Candy red", color = Color3.fromRGB(160, 0, 20), vip = true },
	{ key = "Ice blue", color = Color3.fromRGB(170, 220, 245), vip = true },
	{ key = "Matte black", color = Color3.fromRGB(12, 12, 14), vip = true },
}
C.ByKey = {}
for _, c in C.List do C.ByKey[c.key] = c end
-- (4 Dec, creator: "players can get any colour for their car at the garage") any colour as "#rrggbb"
-- (the garage's colour picker). Same price as a listed colour, free for VIP.
function C.hex(color)
	return "#" .. color:ToHex():lower()
end
setmetatable(C.ByKey, { __index = function(_, key)
	if type(key) == "string" and #key == 7 and key:match("^#%x%x%x%x%x%x$") then
		local ok, col = pcall(Color3.fromHex, key)
		if ok then return { key = key:lower(), color = col, custom = true } end
	end
	return nil
end })
-- what to call a colour in messages
function C.name(key)
	if type(key) == "string" and key:sub(1, 1) == "#" then return "your own colour" end
	return tostring(key):lower()
end

-- which body pieces carry the paint? The marked BodyPaint pieces, plus the coloured outer panels of the
-- ready-made bodies (light or bright pieces of the Body; never glass, lights, black trim or chrome bits).
-- Worked out once per car and remembered with the PaintTarget attribute.
local SKIP = { "glass", "light", "lamp", "mirror", "plate", "grille", "badge", "indicator", "tyre", "wheel" } -- (not "rim": BodyTrim)
local function isTarget(d)
	if d:GetAttribute("Paint") or d.Name == "BodyPaint" then return true end
	local body = d:FindFirstAncestor("Body")
	if not body or d.Transparency > 0.3 then return false end
	if d.Material == Enum.Material.Glass or d.Material == Enum.Material.Neon or d.Material == Enum.Material.ForceField then return false end
	local n = d.Name:lower()
	for _, w in SKIP do if n:find(w, 1, true) then return false end end
	local c = d.Color
	local hi, lo = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
	local lum = 0.3 * c.R + 0.6 * c.G + 0.1 * c.B
	local bright = lum > 0.7 -- white / very light panels
	local colourful = hi - lo > 0.25 and hi > 0.35 -- red, blue, yellow... panels
	local s = d.Size
	return (bright or colourful) and (s.X * s.Y + s.Y * s.Z + s.X * s.Z) > 6
end

C.isTarget = isTarget

-- paint a car model. (2 Dec) The factory colour, texture and SurfaceAppearance of each painted piece are kept
-- (OrigPaint attributes + stash), so C.restore() can put the car's own paint back.
-- (4 Dec) a painted piece keeps its SurfaceAppearance in a folder inside it ("_PaintStash"). It used to be a
-- weak Lua table, and instances in weak tables can be lost to garbage collection, so factory paint sometimes
-- came back without its shine.
function C.apply(car, color)
	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") then
			local t = d:GetAttribute("PaintTarget")
			if t == nil then t = isTarget(d); d:SetAttribute("PaintTarget", t) end
			if t then
				if d:GetAttribute("OrigPaint") == nil then
					d:SetAttribute("OrigPaint", d.Color)
					if d:IsA("MeshPart") then d:SetAttribute("OrigPaintTex", d.TextureID) end
				end
				d.Color = color
				-- panels whose colour is baked into a texture: hide the texture so the new paint shows
				local sa = d:FindFirstChildOfClass("SurfaceAppearance")
				if sa then
					local f = d:FindFirstChild("_PaintStash")
					if not f then f = Instance.new("Folder"); f.Name = "_PaintStash"; f.Parent = d end
					sa.Parent = f
				end
				if d:IsA("MeshPart") and d.TextureID ~= "" then pcall(function() d.TextureID = "" end) end
			end
		end
	end
	car:SetAttribute("PaintColor", color)
end

-- (2 Dec) the car's own factory paint again
function C.restore(car)
	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("OrigPaint") ~= nil then
			d.Color = d:GetAttribute("OrigPaint")
			local f = d:FindFirstChild("_PaintStash")
			if f then
				local sa = f:FindFirstChildOfClass("SurfaceAppearance")
				if sa and not d:FindFirstChildOfClass("SurfaceAppearance") then sa.Parent = d end
				f:Destroy()
			end
			local tex = d:GetAttribute("OrigPaintTex")
			if d:IsA("MeshPart") and tex and tex ~= "" and d.TextureID ~= tex then pcall(function() d.TextureID = tex end) end
		end
	end
	car:SetAttribute("PaintColor", nil)
end

return C
