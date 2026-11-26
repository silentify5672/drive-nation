-- HighcrestLux (HL): grand, detailed furniture for the Highcrest houses (2026-11-14, creator 08:38: "make the furniture
-- grand", "more well detailed", "make the toilets more detailed"). Built on HighcrestKit (HK: parts, seats, tags).
-- cf = the floor point under the piece; LookVector = the way it faces; local X = its width. HL.init(HK) first.
local HL = {}
local V = Vector3.new
local M = Enum.Material
local CS = game:GetService("CollectionService")
local HK, P
function HL.init(hk) HK = hk; P = hk.P end

local GOLD = Color3.fromRGB(201, 164, 92)
local CHROME = Color3.fromRGB(205, 208, 212)
local WHITE = Color3.fromRGB(248, 248, 246)
local MARBLE = Color3.fromRGB(238, 236, 232)
local INK = Color3.fromRGB(16, 16, 18)
local STONE = Color3.fromRGB(226, 220, 205)
HL.GOLD, HL.CHROME, HL.WHITE, HL.MARBLE, HL.INK, HL.STONE = GOLD, CHROME, WHITE, MARBLE, INK, STONE

local function opt(o, extra)
	local r = {}
	if o then for k, v in pairs(o) do r[k] = v end end
	if extra then for k, v in pairs(extra) do r[k] = v end end
	return r
end
local NC = { nc = true }
local NCS = { nc = true, noShadow = true }
-- vertical cylinder standing on cf (bottom centre), cylinder along local X centred on cf, ball centred on cf
local function vcyl(parent, name, h, d, cf, color, mat, o)
	return P(parent, name, V(h, d, d), cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), color, mat, opt(o, { shape = Enum.PartType.Cylinder }))
end
local function hcyl(parent, name, len, d, cf, color, mat, o)
	return P(parent, name, V(len, d, d), cf, color, mat, opt(o, { shape = Enum.PartType.Cylinder }))
end
local function ball(parent, name, d, cf, color, mat, o)
	return P(parent, name, V(d, d, d), cf, color, mat, opt(o, { shape = Enum.PartType.Ball }))
end
HL.vcyl, HL.hcyl, HL.ball = vcyl, hcyl, ball
local function shade(c, k) return c:Lerp(Color3.new(0, 0, 0), k) end
local function tint(c, k) return c:Lerp(Color3.new(1, 1, 1), k) end
HL.shade, HL.tint = shade, tint
local function light(part, range, bright, color)
	local L = Instance.new("PointLight"); L.Range = range; L.Brightness = bright; L.Color = color or Color3.fromRGB(255, 214, 160); L.Shadows = false; L.Parent = part
	return L
end
local function lightTag(m, group) if group then m:SetAttribute("Group", group); CS:AddTag(m, "HC_Light") end end
local function water(part, rate, life, speed, size, dir)
	local pe = Instance.new("ParticleEmitter"); pe.Rate = rate; pe.Lifetime = NumberRange.new(life); pe.Speed = NumberRange.new(speed)
	pe.EmissionDirection = dir or Enum.NormalId.Bottom; pe.Size = NumberSequence.new(size); pe.Color = ColorSequence.new(Color3.fromRGB(195, 228, 255))
	pe.Transparency = NumberSequence.new(0.3); pe.Enabled = false; pe.Parent = part
	return pe
end
local function effect(part, group) part:SetAttribute("Group", group); CS:AddTag(part, "HC_Effect") end
local function toggle(part, group, action) part:SetAttribute("Group", group); part:SetAttribute("Action", action); CS:AddTag(part, "HC_Toggle") end
-- a grid of upholstery buttons on a face (local x across, y up, at depth z)
local function buttons(m, cf, cols, rows, w, h, y0, z, color)
	for r = 1, rows do for c = 1, cols do
		ball(m, "Button", 0.15, cf * CFrame.new(-w / 2 + (c - 0.5) * w / cols, y0 + (r - 0.5) * h / rows, z), shade(color, 0.3), M.Fabric, NCS)
	end end
end

-------------------------------------------------------------------------------------------- seating
-- tufted sofa with rolled arms, seat + back cushions, throw pillows, a throw over one arm, gold feet
function HL.sofa(parent, cf, w, color, pillow)
	local m = HK.model(parent, "Sofa")
	pillow = pillow or GOLD
	local dark = shade(color, 0.25)
	for _, x in ipairs({ -w / 2 + 0.5, 0, w / 2 - 0.5 }) do for _, z in ipairs({ -1.45, 1.45 }) do
		vcyl(m, "Leg", 0.35, 0.3, cf * CFrame.new(x, 0, z), GOLD, M.Metal)
	end end
	P(m, "Base", V(w, 0.9, 3.8), cf * CFrame.new(0, 0.8, 0), color, M.Fabric)
	P(m, "Welt", V(w + 0.04, 0.1, 3.84), cf * CFrame.new(0, 1.25, 0), dark, M.Fabric, NC)
	local inner = w - 1.8
	local n = math.max(1, math.floor(inner / 2.8 + 0.5))
	local cw = inner / n
	for i = 1, n do
		local x = -inner / 2 + (i - 0.5) * cw
		P(m, "Cushion", V(cw - 0.08, 0.6, 2.9), cf * CFrame.new(x, 1.55, -0.35), tint(color, 0.08), M.Fabric)
		P(m, "BackCushion", V(cw - 0.12, 1.9, 0.7), cf * CFrame.new(x, 2.75, 0.95) * CFrame.Angles(math.rad(10), 0, 0), tint(color, 0.05), M.Fabric)
		HK.seat(m, cf * CFrame.new(x, 1.75, -0.4))
	end
	P(m, "Back", V(w, 2.9, 0.8), cf * CFrame.new(0, 2.65, 1.5), color, M.Fabric)
	buttons(m, cf, n * 2, 1, inner, 0, 3.9, 1.08, color) -- a row along the top band of the back
	for _, s in ipairs({ -1, 1 }) do
		P(m, "Arm", V(0.9, 1.6, 3.8), cf * CFrame.new(s * (w / 2 - 0.45), 1.95, 0), color, M.Fabric)
		hcyl(m, "ArmRoll", 3.8, 1.05, cf * CFrame.new(s * (w / 2 - 0.45), 2.75, 0) * CFrame.Angles(0, math.rad(90), 0), color, M.Fabric)
		P(m, "Pillow", V(1.7, 1.6, 0.5), cf * CFrame.new(s * (inner / 2 - 0.9), 2.65, 0.45) * CFrame.Angles(math.rad(15), 0, math.rad(s * 8)), pillow, M.Fabric, NC)
		P(m, "Pillow", V(1.3, 1.3, 0.45), cf * CFrame.new(s * (inner / 2 - 2.0), 2.45, 0.2) * CFrame.Angles(math.rad(15), 0, math.rad(-s * 6)), tint(pillow, 0.45), M.Fabric, NC)
	end
	P(m, "Throw", V(1.2, 0.08, 3.0), cf * CFrame.new(w / 2 - 0.45, 3.32, 0.2), tint(pillow, 0.6), M.Fabric, NC)
	P(m, "ThrowHang", V(0.08, 1.4, 3.0), cf * CFrame.new(w / 2 + 0.12, 2.6, 0.2), tint(pillow, 0.6), M.Fabric, NC)
	return m
end
-- wingback armchair: tall buttoned back, wings, rolled arms, gold legs
function HL.armchair(parent, cf, color, pillow)
	local m = HK.model(parent, "Armchair")
	for _, x in ipairs({ -1.4, 1.4 }) do for _, z in ipairs({ -1.3, 1.3 }) do vcyl(m, "Leg", 0.4, 0.28, cf * CFrame.new(x, 0, z), GOLD, M.Metal) end end
	P(m, "Base", V(3.4, 1.0, 3.3), cf * CFrame.new(0, 0.9, 0), color, M.Fabric)
	P(m, "Cushion", V(2.3, 0.5, 2.6), cf * CFrame.new(0, 1.65, -0.25), tint(color, 0.08), M.Fabric)
	P(m, "Back", V(3.0, 3.6, 0.7), cf * CFrame.new(0, 3.1, 1.3) * CFrame.Angles(math.rad(6), 0, 0), color, M.Fabric)
	hcyl(m, "BackTop", 3.0, 0.75, cf * CFrame.new(0, 4.92, 1.5), color, M.Fabric)
	for _, s in ipairs({ -1, 1 }) do
		P(m, "Wing", V(0.4, 2.2, 1.5), cf * CFrame.new(s * 1.45, 3.7, 0.75) * CFrame.Angles(0, math.rad(-s * 18), 0), color, M.Fabric)
		P(m, "Arm", V(0.55, 1.0, 3.2), cf * CFrame.new(s * 1.45, 1.9, 0), color, M.Fabric)
		hcyl(m, "ArmRoll", 3.3, 0.7, cf * CFrame.new(s * 1.45, 2.45, -0.05) * CFrame.Angles(0, math.rad(90), 0), color, M.Fabric)
	end
	buttons(m, cf, 3, 3, 1.8, 2.4, 2.2, 0.92, color)
	if pillow then P(m, "Pillow", V(1.4, 1.2, 0.45), cf * CFrame.new(0, 2.55, 0.7) * CFrame.Angles(math.rad(12), 0, 0), pillow, M.Fabric, NC) end
	HK.seat(m, cf * CFrame.new(0, 1.85, -0.3))
	return m
end
-- upholstered bench on gold legs
function HL.bench(parent, cf, w, color)
	local m = HK.model(parent, "Bench")
	for _, x in ipairs({ -w / 2 + 0.3, w / 2 - 0.3 }) do for _, z in ipairs({ -0.7, 0.7 }) do vcyl(m, "Leg", 1.0, 0.18, cf * CFrame.new(x, 0, z), GOLD, M.Metal) end end
	P(m, "Rail", V(w, 0.2, 1.8), cf * CFrame.new(0, 1.05, 0), GOLD, M.Metal)
	P(m, "Pad", V(w - 0.1, 0.55, 1.7), cf * CFrame.new(0, 1.42, 0), color, M.Fabric)
	buttons(m, cf, math.max(2, math.floor(w / 1.2)), 1, w - 0.6, 0.1, 1.65, 0, color)
	HK.seat(m, cf * CFrame.new(0, 1.75, 0))
	return m
end
-- bar / counter stool: padded seat with a low back, gold pole and foot ring (seatY = seat top height)
function HL.barStool(parent, cf, color, seatY)
	local m = HK.model(parent, "Stool")
	seatY = seatY or 3.3
	vcyl(m, "Foot", 0.1, 1.4, cf, GOLD, M.Metal)
	vcyl(m, "Pole", seatY - 0.55, 0.18, cf * CFrame.new(0, 0.1, 0), GOLD, M.Metal)
	for i = 1, 8 do
		local a = i * math.pi / 4
		P(m, "FootRing", V(0.08, 0.08, 0.55), cf * CFrame.new(math.cos(a) * 0.62, seatY * 0.38, math.sin(a) * 0.62) * CFrame.Angles(0, -a, 0), GOLD, M.Metal, NC)
	end
	vcyl(m, "Seat", 0.45, 1.6, cf * CFrame.new(0, seatY - 0.45, 0), color, M.Leather)
	P(m, "Back", V(1.4, 1.0, 0.2), cf * CFrame.new(0, seatY + 0.75, 0.72) * CFrame.Angles(math.rad(8), 0, 0), color, M.Leather)
	P(m, "BackPost", V(0.1, 0.7, 0.1), cf * CFrame.new(0, seatY + 0.15, 0.74), GOLD, M.Metal, NC)
	HK.seat(m, cf * CFrame.new(0, seatY + 0.1, 0))
	return m
end
-- cinema recliner (footrest up)
function HL.recliner(parent, cf, color)
	local m = HK.model(parent, "Recliner")
	P(m, "Base", V(2.8, 1.3, 3.4), cf * CFrame.new(0, 0.95, 0), color, M.Leather)
	P(m, "Cushion", V(2.3, 0.5, 2.6), cf * CFrame.new(0, 1.85, -0.2), tint(color, 0.1), M.Leather)
	P(m, "Back", V(2.5, 3.2, 0.9), cf * CFrame.new(0, 3.0, 1.35) * CFrame.Angles(math.rad(12), 0, 0), color, M.Leather)
	P(m, "Headrest", V(2.0, 0.9, 0.5), cf * CFrame.new(0, 4.25, 1.15) * CFrame.Angles(math.rad(12), 0, 0), tint(color, 0.1), M.Leather)
	P(m, "FootRest", V(2.3, 0.4, 1.4), cf * CFrame.new(0, 1.25, -2.35) * CFrame.Angles(math.rad(-12), 0, 0), color, M.Leather)
	HK.seat(m, cf * CFrame.new(0, 2.05, -0.2))
	return m
end
-- arm console between recliners: cup holders + a blue light strip
function HL.seatConsole(parent, cf)
	local m = HK.model(parent, "Console")
	P(m, "Body", V(0.9, 2.3, 3.2), cf * CFrame.new(0, 1.15, 0.1), Color3.fromRGB(28, 26, 30), M.Leather)
	for _, z in ipairs({ -0.9, -0.2 }) do vcyl(m, "CupHolder", 0.05, 0.55, cf * CFrame.new(0, 2.3, z), INK, M.SmoothPlastic, NC) end
	P(m, "Glow", V(0.06, 0.08, 3.0), cf * CFrame.new(0.46, 1.2, 0.1), Color3.fromRGB(80, 140, 255), M.Neon, NCS)
	P(m, "Glow", V(0.06, 0.08, 3.0), cf * CFrame.new(-0.46, 1.2, 0.1), Color3.fromRGB(80, 140, 255), M.Neon, NCS)
	return m
end

-------------------------------------------------------------------------------------------- tables, lamps, lights
function HL.coffeeTable(parent, cf, w, d)
	local m = HK.model(parent, "CoffeeTable")
	P(m, "Top", V(w, 0.35, d), cf * CFrame.new(0, 1.55, 0), MARBLE, M.Marble)
	P(m, "Edge", V(w + 0.08, 0.1, d + 0.08), cf * CFrame.new(0, 1.36, 0), GOLD, M.Metal)
	P(m, "Shelf", V(w - 0.6, 0.15, d - 0.6), cf * CFrame.new(0, 0.35, 0), shade(MARBLE, 0.12), M.Marble)
	for _, x in ipairs({ -w / 2 + 0.2, w / 2 - 0.2 }) do for _, z in ipairs({ -d / 2 + 0.2, d / 2 - 0.2 }) do
		P(m, "Leg", V(0.18, 1.3, 0.18), cf * CFrame.new(x, 0.68, z), GOLD, M.Metal)
	end end
	local bc = { Color3.fromRGB(30, 50, 80), Color3.fromRGB(150, 40, 40), Color3.fromRGB(220, 210, 190) }
	for i = 1, 3 do P(m, "Book", V(1.3 - i * 0.12, 0.18, 0.95 - i * 0.06), cf * CFrame.new(-w / 4, 1.63 + i * 0.18, 0) * CFrame.Angles(0, math.rad(i * 7), 0), bc[i], M.SmoothPlastic, NC) end
	vcyl(m, "Vase", 0.9, 0.5, cf * CFrame.new(w / 4, 1.72, -d / 6), WHITE, M.SmoothPlastic, NC)
	for i = 1, 5 do
		local a = i * 1.26
		P(m, "Stem", V(0.05, 0.9, 0.05), cf * CFrame.new(w / 4 + math.cos(a) * 0.1, 2.5, -d / 6 + math.sin(a) * 0.1), Color3.fromRGB(60, 110, 50), M.SmoothPlastic, NC)
		ball(m, "Flower", 0.34, cf * CFrame.new(w / 4 + math.cos(a) * 0.25, 2.95 + (i % 2) * 0.15, -d / 6 + math.sin(a) * 0.25), Color3.fromHSV(0.95, 0.3, 1), M.SmoothPlastic, NCS)
	end
	P(m, "Tray", V(1.4, 0.06, 0.9), cf * CFrame.new(w / 4, 1.76, d / 5), GOLD, M.Metal, NC)
	for _, s in ipairs({ -1, 1 }) do vcyl(m, "Cup", 0.3, 0.28, cf * CFrame.new(w / 4 + s * 0.35, 1.79, d / 5), WHITE, M.SmoothPlastic, NC) end
	return m
end
function HL.tableLamp(parent, cf, group, h)
	local m = HK.model(parent, "Lamp")
	h = h or 2.4
	vcyl(m, "Base", h * 0.42, 0.8, cf, Color3.fromRGB(232, 226, 214), M.SmoothPlastic, NC)
	vcyl(m, "Stem", h * 0.3, 0.12, cf * CFrame.new(0, h * 0.42, 0), GOLD, M.Metal, NC)
	local sh = vcyl(m, "Shade", h * 0.42, 1.3, cf * CFrame.new(0, h * 0.66, 0), Color3.fromRGB(255, 238, 205), M.Neon, NCS)
	light(sh, 10, 0.6)
	lightTag(m, group)
	return m
end
function HL.sideTable(parent, cf, group)
	local m = HK.model(parent, "SideTable")
	vcyl(m, "Foot", 0.12, 1.4, cf, GOLD, M.Metal)
	vcyl(m, "Stem", 2.0, 0.22, cf * CFrame.new(0, 0.12, 0), GOLD, M.Metal)
	vcyl(m, "Top", 0.18, 2.2, cf * CFrame.new(0, 2.12, 0), MARBLE, M.Marble)
	if group then HL.tableLamp(m, cf * CFrame.new(0, 2.3, 0), group, 2.2) end
	return m
end
function HL.floorLamp(parent, cf, group)
	local m = HK.model(parent, "FloorLamp")
	vcyl(m, "Base", 0.15, 1.4, cf, GOLD, M.Metal)
	vcyl(m, "Pole", 5.6, 0.14, cf * CFrame.new(0, 0.15, 0), GOLD, M.Metal)
	local sh = vcyl(m, "Shade", 1.2, 1.7, cf * CFrame.new(0, 5.6, 0), Color3.fromRGB(255, 238, 205), M.Neon, NCS)
	light(sh, 12, 0.6)
	lightTag(m, group)
	return m
end
-- crystal chandelier hanging from the ceiling at (x, yCeil, z): two tiers of gold arms with candle bulbs and crystal drops
function HL.chandelier(parent, group, x, yCeil, z, size, drop)
	local m = HK.model(parent, "Chandelier")
	size = size or 3; drop = drop or 2.5
	local top = CFrame.new(x, yCeil, z)
	vcyl(m, "Rose", 0.2, 1.4, top * CFrame.new(0, -0.2, 0), GOLD, M.Metal, NCS)
	P(m, "Rod", V(0.12, drop, 0.12), top * CFrame.new(0, -drop / 2, 0), GOLD, M.Metal, NCS)
	local c = top * CFrame.new(0, -drop, 0)
	local body = vcyl(m, "Body", 1.0, 0.55, c * CFrame.new(0, -1.0, 0), GOLD, M.Metal, NCS)
	ball(m, "Finial", 0.45, c * CFrame.new(0, -1.25, 0), GOLD, M.Metal, NCS)
	for tier, t in ipairs({ { size, -0.95, 10 }, { size * 0.55, -0.25, 6 } }) do
		local r, y, n = t[1], t[2], t[3]
		local a0 = (c * CFrame.new(0, y, 0)).Position
		for i = 1, n do
			local a = (i / n) * math.pi * 2 + tier * 0.3
			local p1 = a0 + V(math.cos(a) * r, 0, math.sin(a) * r)
			P(m, "Arm", V(0.1, 0.1, r), CFrame.lookAt(a0, p1) * CFrame.new(0, 0, -r / 2), GOLD, M.Metal, NCS)
			vcyl(m, "Cup", 0.15, 0.35, CFrame.new(p1), GOLD, M.Metal, NCS)
			vcyl(m, "Bulb", 0.45, 0.16, CFrame.new(p1 + V(0, 0.15, 0)), Color3.fromRGB(255, 236, 200), M.Neon, NCS)
			ball(m, "Crystal", 0.2, CFrame.new(p1 - V(0, 0.45, 0)), Color3.fromRGB(235, 245, 255), M.Glass, opt(NCS, { t = 0.15, refl = 0.3 }))
		end
	end
	light(body, 18, 0.55)
	lightTag(m, group)
	return m
end

-------------------------------------------------------------------------------------------- rugs, art, plants, decor
function HL.rug(parent, cf, w, d, field, border)
	local m = HK.model(parent, "Rug")
	P(m, "Rug", V(w, 0.06, d), cf * CFrame.new(0, 0.03, 0), border, M.Fabric, NC)
	-- (layers 0.03+ apart, so they never flicker)
	P(m, "RugField", V(w - 1.4, 0.1, d - 1.4), cf * CFrame.new(0, 0.05, 0), field, M.Fabric, NC)
	for _, s in ipairs({ -1, 1 }) do
		P(m, "RugLine", V(w - 2.2, 0.13, 0.15), cf * CFrame.new(0, 0.065, s * (d / 2 - 1.1)), border, M.Fabric, NC)
		P(m, "RugLine", V(0.15, 0.13, d - 2.2), cf * CFrame.new(s * (w / 2 - 1.1), 0.065, 0), border, M.Fabric, NC)
	end
	local md = math.min(w, d) * 0.4
	vcyl(m, "RugMedallion", 0.04, md, cf * CFrame.new(0, 0.1, 0), border, M.Fabric, NC)
	vcyl(m, "RugMedallion", 0.04, md * 0.6, cf * CFrame.new(0, 0.13, 0), tint(field, 0.15), M.Fabric, NC)
	return m
end
-- framed painting with a mat and a brass picture light; cf = centre, facing out of the wall
function HL.art(parent, cf, w, h, seed)
	local m = HK.model(parent, "Art")
	P(m, "ArtFrame", V(w + 0.7, h + 0.7, 0.2), cf, GOLD, M.Metal)
	P(m, "Mat", V(w + 0.2, h + 0.2, 0.05), cf * CFrame.new(0, 0, -0.11), Color3.fromRGB(245, 242, 235), M.SmoothPlastic, NC)
	local rng = Random.new(seed or 1)
	P(m, "Canvas", V(w - 0.3, h - 0.3, 0.05), cf * CFrame.new(0, 0, -0.13), Color3.fromHSV(rng:NextNumber(), 0.18, 0.92), M.SmoothPlastic, NC)
	for i = 1, 4 do
		local bw, bh = rng:NextNumber(0.2, 0.55) * w, rng:NextNumber(0.2, 0.55) * h
		P(m, "Paint", V(bw, bh, 0.04), cf * CFrame.new(rng:NextNumber(-1, 1) * (w - 0.3 - bw) / 2, rng:NextNumber(-1, 1) * (h - 0.3 - bh) / 2, -0.15 - i * 0.025), Color3.fromHSV(rng:NextNumber(), 0.65, 0.85), M.SmoothPlastic, NC)
	end
	P(m, "PictureLight", V(w * 0.6, 0.15, 0.15), cf * CFrame.new(0, h / 2 + 0.75, -0.35), GOLD, M.Metal, NC)
	P(m, "PictureGlow", V(w * 0.55, 0.05, 0.08), cf * CFrame.new(0, h / 2 + 0.66, -0.38), Color3.fromRGB(255, 235, 200), M.Neon, NCS)
	P(m, "PictureArm", V(0.08, 0.08, 0.35), cf * CFrame.new(0, h / 2 + 0.75, -0.15), GOLD, M.Metal, NC)
	return m
end
-- big planter with a small tree
function HL.plant(parent, cf, h, pot)
	local m = HK.model(parent, "Plant")
	h = h or 6
	pot = pot or Color3.fromRGB(62, 60, 58)
	vcyl(m, "Pot", 1.8, 2.0, cf, pot, M.Slate)
	vcyl(m, "PotRim", 0.15, 2.15, cf * CFrame.new(0, 1.8, 0), tint(pot, 0.12), M.Slate, NC)
	vcyl(m, "Soil", 0.05, 1.8, cf * CFrame.new(0, 1.92, 0), Color3.fromRGB(60, 45, 32), M.Ground, NC)
	P(m, "Trunk", V(0.25, h * 0.55, 0.25), cf * CFrame.new(0, 1.9 + h * 0.27, 0), Color3.fromRGB(110, 90, 70), M.Wood, NC)
	local rng = Random.new(math.floor(cf.X * 3 + cf.Z * 5))
	for i = 1, 6 do
		local a = i * 1.05
		local rr = 0.4 + rng:NextNumber() * 0.6
		ball(m, "Leaves", 1.3 + rng:NextNumber() * 0.8, cf * CFrame.new(math.cos(a) * rr, 1.9 + h * 0.55 + rng:NextNumber() * h * 0.3, math.sin(a) * rr), Color3.fromRGB(65 + rng:NextInteger(0, 25), 112 + rng:NextInteger(0, 25), 58), M.Grass, NC)
	end
	return m
end
-- stone urn on a plinth with a clipped topiary ball
function HL.urn(parent, cf)
	local m = HK.model(parent, "Urn")
	P(m, "UrnPlinth", V(2.4, 1.0, 2.4), cf * CFrame.new(0, 0.5, 0), STONE, M.Limestone)
	vcyl(m, "UrnFoot", 0.5, 1.2, cf * CFrame.new(0, 1, 0), STONE, M.Limestone)
	vcyl(m, "UrnBowl", 1.4, 2.2, cf * CFrame.new(0, 1.5, 0), STONE, M.Limestone)
	vcyl(m, "UrnRim", 0.25, 2.5, cf * CFrame.new(0, 2.9, 0), tint(STONE, 0.1), M.Limestone, NC)
	ball(m, "Topiary", 2.4, cf * CFrame.new(0, 4.2, 0), Color3.fromRGB(60, 105, 50), M.Grass, NC)
	return m
end
-- black lantern on a post (no light source: the game has no night, outdoor lights made bright patches)
function HL.lantern(parent, cf, h)
	local m = HK.model(parent, "Lantern")
	vcyl(m, "LanternBase", 0.4, 1.0, cf, INK, M.Metal)
	vcyl(m, "LanternPost", h, 0.3, cf * CFrame.new(0, 0.4, 0), INK, M.Metal)
	local top = cf * CFrame.new(0, 0.4 + h, 0)
	for _, x in ipairs({ -0.5, 0.5 }) do for _, z in ipairs({ -0.5, 0.5 }) do P(m, "LanternCage", V(0.1, 1.5, 0.1), top * CFrame.new(x, 0.75, z), INK, M.Metal, NC) end end
	P(m, "Bulb", V(0.8, 1.2, 0.8), top * CFrame.new(0, 0.75, 0), Color3.fromRGB(255, 225, 170), M.Neon, NCS)
	P(m, "LanternRoof", V(1.4, 0.25, 1.4), top * CFrame.new(0, 1.62, 0), INK, M.Metal, NC)
	ball(m, "LanternFinial", 0.3, top * CFrame.new(0, 1.9, 0), GOLD, M.Metal, NC)
	return m
end
-- pleated velvet curtain, w wide (local X), h tall
function HL.curtain(parent, cf, w, h, color)
	local m = HK.model(parent, "Curtain")
	local n = math.max(3, math.floor(w / 0.5))
	for i = 1, n do
		P(m, "Pleat", V(w / n + 0.05, h, 0.25), cf * CFrame.new(-w / 2 + (i - 0.5) * w / n, h / 2, (i % 2) * 0.18), (i % 2 == 0) and color or shade(color, 0.15), M.Fabric, NC)
	end
	P(m, "CurtainRod", V(w + 0.6, 0.15, 0.15), cf * CFrame.new(0, h + 0.1, 0.1), GOLD, M.Metal, NC)
	return m
end
-- low media console / sideboard with fluted doors and decor on top
function HL.console(parent, cf, w, color)
	local m = HK.model(parent, "Console")
	P(m, "Body", V(w, 2.0, 1.7), cf * CFrame.new(0, 1.35, 0), color, M.Wood)
	for _, x in ipairs({ -w / 2 + 0.3, w / 2 - 0.3 }) do for _, z in ipairs({ -0.6, 0.6 }) do vcyl(m, "Leg", 0.35, 0.15, cf * CFrame.new(x, 0, z), GOLD, M.Metal) end end
	local nf = math.floor(w / 0.6)
	for i = 1, nf do P(m, "Flute", V(0.22, 1.7, 0.06), cf * CFrame.new(-w / 2 + (i - 0.5) * w / nf, 1.35, -0.87), shade(color, 0.12), M.Wood, NC) end
	P(m, "Top", V(w + 0.1, 0.12, 1.8), cf * CFrame.new(0, 2.41, 0), MARBLE, M.Marble)
	for _, s in ipairs({ -1, 1 }) do P(m, "Handle", V(0.08, 0.8, 0.1), cf * CFrame.new(s * 0.25, 1.4, -0.93), GOLD, M.Metal, NC) end
	return m
end

-------------------------------------------------------------------------------------------- dining
function HL.diningChair(parent, cf, frame, fabric)
	local m = HK.model(parent, "Chair")
	for _, x in ipairs({ -0.75, 0.75 }) do for _, z in ipairs({ -0.75, 0.75 }) do P(m, "Leg", V(0.18, 1.55, 0.18), cf * CFrame.new(x, 0.78, z), GOLD, M.Metal) end end
	P(m, "Seat", V(1.9, 0.45, 1.9), cf * CFrame.new(0, 1.75, 0), fabric, M.Fabric)
	P(m, "Back", V(1.9, 3.3, 0.35), cf * CFrame.new(0, 3.6, 0.85) * CFrame.Angles(math.rad(6), 0, 0), fabric, M.Fabric)
	hcyl(m, "BackTop", 1.9, 0.4, cf * CFrame.new(0, 5.25, 1.02), fabric, M.Fabric)
	P(m, "BackShell", V(1.95, 3.35, 0.12), cf * CFrame.new(0, 3.6, 1.07) * CFrame.Angles(math.rad(6), 0, 0), frame, M.Wood)
	buttons(m, cf, 3, 2, 1.2, 1.8, 2.6, 0.64, fabric)
	HK.seat(m, cf * CFrame.new(0, 2.0, 0))
	return m
end
-- long marble table on two pedestals, runner, candelabras, a place setting at every chair
function HL.diningTable(parent, cf, len, wid, perSide, frame, fabric)
	local m = HK.model(parent, "Dining")
	P(m, "Top", V(len, 0.35, wid), cf * CFrame.new(0, 2.92, 0), MARBLE, M.Marble)
	P(m, "TopEdge", V(len + 0.06, 0.1, wid + 0.06), cf * CFrame.new(0, 2.72, 0), GOLD, M.Metal)
	for _, s in ipairs({ -1, 1 }) do
		P(m, "Pedestal", V(1.2, 2.3, 1.6), cf * CFrame.new(s * len / 3.2, 1.45, 0), frame, M.Wood)
		P(m, "PedestalFoot", V(2.4, 0.3, wid - 1.4), cf * CFrame.new(s * len / 3.2, 0.15, 0), frame, M.Wood)
		P(m, "PedestalCap", V(2.0, 0.2, wid - 1.8), cf * CFrame.new(s * len / 3.2, 2.65, 0), frame, M.Wood)
	end
	P(m, "Runner", V(len - 2.5, 0.03, 1.3), cf * CFrame.new(0, 3.11, 0), Color3.fromRGB(240, 232, 214), M.Fabric, NC)
	for _, s in ipairs({ -1, 1 }) do
		local b = cf * CFrame.new(s * len / 4, 3.1, 0)
		vcyl(m, "CandelabraBase", 0.15, 0.8, b, GOLD, M.Metal, NC)
		vcyl(m, "CandelabraStem", 1.2, 0.14, b * CFrame.new(0, 0.15, 0), GOLD, M.Metal, NC)
		P(m, "CandelabraArm", V(1.6, 0.1, 0.1), b * CFrame.new(0, 1.25, 0), GOLD, M.Metal, NC)
		for _, x in ipairs({ -0.75, 0, 0.75 }) do
			vcyl(m, "Candle", 0.7, 0.18, b * CFrame.new(x, 1.3 + (x == 0 and 0.25 or 0), 0), WHITE, M.SmoothPlastic, NC)
			ball(m, "Flame", 0.14, b * CFrame.new(x, 2.1 + (x == 0 and 0.25 or 0), 0), Color3.fromRGB(255, 190, 90), M.Neon, NCS)
		end
	end
	local function setting(pc)
		vcyl(m, "Charger", 0.04, 1.4, pc, GOLD, M.Metal, NC)
		vcyl(m, "Plate", 0.05, 1.05, pc * CFrame.new(0, 0.04, 0), WHITE, M.SmoothPlastic, NC)
		P(m, "Fork", V(0.08, 0.03, 0.9), pc * CFrame.new(-0.95, 0.02, 0), CHROME, M.Metal, NC)
		P(m, "Knife", V(0.08, 0.03, 0.9), pc * CFrame.new(0.95, 0.02, 0), CHROME, M.Metal, NC)
		vcyl(m, "GlassStem", 0.45, 0.06, pc * CFrame.new(0.8, 0, 0.75), Color3.fromRGB(230, 240, 245), M.Glass, opt(NC, { t = 0.3 }))
		ball(m, "GlassBowl", 0.42, pc * CFrame.new(0.8, 0.62, 0.75), Color3.fromRGB(230, 240, 245), M.Glass, opt(NCS, { t = 0.4 }))
	end
	for i = 1, perSide do
		local x = -len / 2 + (i - 0.5) * len / perSide
		HL.diningChair(m, cf * CFrame.new(x, 0, -wid / 2 - 0.9) * CFrame.Angles(0, math.pi, 0), frame, fabric)
		HL.diningChair(m, cf * CFrame.new(x, 0, wid / 2 + 0.9), frame, fabric)
		setting(cf * CFrame.new(x, 3.1, -wid / 2 + 0.9) * CFrame.Angles(0, math.pi, 0))
		setting(cf * CFrame.new(x, 3.1, wid / 2 - 0.9))
	end
	for _, s in ipairs({ -1, 1 }) do
		HL.diningChair(m, cf * CFrame.new(s * (len / 2 + 0.9), 0, 0) * CFrame.Angles(0, math.rad(s * 90), 0), frame, fabric)
		setting(cf * CFrame.new(s * (len / 2 - 0.9), 3.1, 0) * CFrame.Angles(0, math.rad(s * 90), 0))
	end
	return m
end

-------------------------------------------------------------------------------------------- bedroom
-- bed with a tall buttoned headboard, layered bedding, pillows, a throw; optional canopy with drapes
function HL.bed(parent, cf, w, l, frame, linen, throw, canopy)
	local m = HK.model(parent, "Bed")
	P(m, "BedPlinth", V(w + 0.2, 0.35, l + 0.2), cf * CFrame.new(0, 0.18, 0), shade(frame, 0.35), M.Wood)
	P(m, "BedBase", V(w + 0.6, 1.2, l + 0.4), cf * CFrame.new(0, 0.95, 0), frame, M.Fabric)
	P(m, "Mattress", V(w, 1.0, l - 0.2), cf * CFrame.new(0, 2.05, 0.1), Color3.fromRGB(250, 250, 248), M.Fabric)
	P(m, "Duvet", V(w + 0.3, 0.45, l * 0.66), cf * CFrame.new(0, 2.72, -l * 0.17), linen, M.Fabric)
	P(m, "DuvetFold", V(w + 0.32, 0.55, 0.9), cf * CFrame.new(0, 2.78, l * 0.16 + 0.45), tint(linen, 0.35), M.Fabric)
	P(m, "BedThrow", V(w + 0.5, 0.5, 1.8), cf * CFrame.new(0, 2.85, -l / 2 + 1.2), throw, M.Fabric)
	for _, s in ipairs({ -1, 1 }) do P(m, "BedThrowSide", V(0.08, 1.3, 1.8), cf * CFrame.new(s * (w / 2 + 0.27), 2.2, -l / 2 + 1.2), throw, M.Fabric, NC) end
	for _, s in ipairs({ -1, 1 }) do
		P(m, "Pillow", V(w / 2 - 0.4, 0.7, 1.4), cf * CFrame.new(s * w / 4, 2.85, l / 2 - 1.3) * CFrame.Angles(math.rad(-15), 0, 0), WHITE, M.Fabric, NC)
		P(m, "Sham", V(w / 2 - 0.3, 1.9, 0.5), cf * CFrame.new(s * w / 4, 3.4, l / 2 - 0.45) * CFrame.Angles(math.rad(-10), 0, 0), tint(linen, 0.5), M.Fabric, NC)
	end
	P(m, "Cushion", V(1.8, 1.2, 0.4), cf * CFrame.new(0, 3.0, l / 2 - 2.0) * CFrame.Angles(math.rad(-15), 0, 0), throw, M.Fabric, NC)
	P(m, "Headboard", V(w + 0.6, 6.0, 0.6), cf * CFrame.new(0, 3.0, l / 2 + 0.35), frame, M.Fabric)
	hcyl(m, "HeadboardTop", w + 0.6, 0.65, cf * CFrame.new(0, 6.0, l / 2 + 0.35), frame, M.Fabric)
	buttons(m, cf, math.floor(w / 1.2), 3, w - 0.6, 3.0, 3.0, l / 2 + 0.04, frame)
	for _, s in ipairs({ -1, 1 }) do HK.seat(m, cf * CFrame.new(s * w / 4, 2.7, l / 2 - 3), "Sit") end
	if canopy then
		local H = 9
		local px, pzh, pzf = w / 2 + 0.62, l / 2 + 0.35, -(l / 2 + 0.2)
		for _, x in ipairs({ -px, px }) do for _, z in ipairs({ pzh, pzf }) do
			vcyl(m, "CanopyPost", H, 0.3, cf * CFrame.new(x, 0, z), GOLD, M.Metal)
			ball(m, "CanopyFinial", 0.4, cf * CFrame.new(x, H + 0.15, z), GOLD, M.Metal, NC)
			P(m, "Drape", V(0.7, H - 0.6, 1.2), cf * CFrame.new(x + (x > 0 and 0.15 or -0.15), (H - 0.6) / 2 + 0.3, z + (z > 0 and -0.6 or 0.6)), WHITE, M.Fabric, { t = 0.35, nc = true, noShadow = true })
		end end
		for _, z in ipairs({ pzh, pzf }) do
			P(m, "CanopyBar", V(2 * px, 0.2, 0.2), cf * CFrame.new(0, H - 0.1, z), GOLD, M.Metal, NC)
			P(m, "Valance", V(2 * px, 0.9, 0.08), cf * CFrame.new(0, H - 0.65, z), WHITE, M.Fabric, { t = 0.3, nc = true, noShadow = true })
		end
		for _, x in ipairs({ -px, px }) do
			P(m, "CanopyBar", V(0.2, 0.2, pzh - pzf), cf * CFrame.new(x, H - 0.1, (pzh + pzf) / 2), GOLD, M.Metal, NC)
			P(m, "Valance", V(0.08, 0.9, pzh - pzf), cf * CFrame.new(x, H - 0.65, (pzh + pzf) / 2), WHITE, M.Fabric, { t = 0.3, nc = true, noShadow = true })
		end
	end
	return m
end
function HL.nightstand(parent, cf, color, group, w)
	local m = HK.model(parent, "Nightstand")
	w = w or 1.8
	P(m, "Body", V(w, 2.0, 1.6), cf * CFrame.new(0, 1.15, 0), color, M.Wood)
	for _, x in ipairs({ -w / 2 + 0.12, w / 2 - 0.12 }) do for _, z in ipairs({ -0.65, 0.65 }) do vcyl(m, "Leg", 0.15, 0.15, cf * CFrame.new(x, 0, z), GOLD, M.Metal) end end
	P(m, "Top", V(w + 0.1, 0.12, 1.7), cf * CFrame.new(0, 2.21, 0), MARBLE, M.Marble)
	P(m, "DrawerGap", V(w - 0.2, 0.05, 0.05), cf * CFrame.new(0, 1.15, -0.81), shade(color, 0.5), M.SmoothPlastic, NC)
	for _, y in ipairs({ 0.65, 1.65 }) do P(m, "Handle", V(0.6, 0.08, 0.1), cf * CFrame.new(0, y, -0.85), GOLD, M.Metal, NC) end
	HL.tableLamp(m, cf * CFrame.new(0.15, 2.27, 0.1), group, 2.0)
	P(m, "Book", V(0.7, 0.15, 0.55), cf * CFrame.new(-w / 4, 2.35, -0.35), Color3.fromRGB(40, 60, 90), M.SmoothPlastic, NC)
	return m
end
-- wardrobe wall: glass doors, hanging clothes and folded shelves inside, a light strip
function HL.wardrobe(parent, cf, w, h, color)
	local m = HK.model(parent, "Wardrobe")
	P(m, "Back", V(w, h, 0.2), cf * CFrame.new(0, h / 2, 1.0), color, M.Wood)
	P(m, "Top", V(w, 0.3, 2.2), cf * CFrame.new(0, h - 0.15, 0), color, M.Wood)
	P(m, "Plinth", V(w, 0.4, 2.2), cf * CFrame.new(0, 0.2, 0), shade(color, 0.2), M.Wood)
	local nb = math.max(2, math.floor(w / 3.5))
	local bw = w / nb
	local rng = Random.new(math.floor(cf.X + cf.Z))
	for i = 0, nb do P(m, "Divider", V(0.2, h, 2.2), cf * CFrame.new(-w / 2 + i * bw, h / 2, 0), color, M.Wood) end
	for i = 1, nb do
		local x = -w / 2 + (i - 0.5) * bw
		if i % 2 == 1 then
			P(m, "Rail", V(bw - 0.3, 0.1, 0.1), cf * CFrame.new(x, h - 1.3, 0.1), GOLD, M.Metal, NC)
			for k = 0, 5 do
				P(m, "Clothes", V(0.18, 3.2, 1.4), cf * CFrame.new(x - bw / 2 + 0.5 + k * (bw - 1) / 5, h - 3.0, 0.1), Color3.fromHSV(rng:NextNumber(), rng:NextNumber(0.1, 0.5), rng:NextNumber(0.3, 0.9)), M.Fabric, NC)
			end
		else
			for r = 0, 3 do
				local y = 0.4 + r * (h - 0.8) / 4
				P(m, "Shelf", V(bw - 0.2, 0.12, 2.0), cf * CFrame.new(x, y, 0), tint(color, 0.1), M.Wood, NC)
				if r == 0 then
					for k = -1, 1 do P(m, "Shoe", V(0.45, 0.35, 0.9), cf * CFrame.new(x + k * 0.8, y + 0.25, 0), Color3.fromHSV(rng:NextNumber(), 0.4, 0.4), M.Leather, NC) end
				else
					for k = -1, 1, 2 do P(m, "Folded", V(1.0, 0.7, 1.2), cf * CFrame.new(x + k * 0.65, y + 0.42, 0), Color3.fromHSV(rng:NextNumber(), 0.3, 0.8), M.Fabric, NC) end
				end
			end
		end
		P(m, "GlassDoor", V(bw - 0.12, h - 0.8, 0.12), cf * CFrame.new(x, h / 2, -1.04), HK.C.Glass, M.Glass, { t = 0.75 }) -- (round 43: front flush with the dividers)
		P(m, "DoorPull", V(0.1, 2.2, 0.12), cf * CFrame.new(x + bw / 2 - 0.35, h / 2, -1.04), GOLD, M.Metal, NC)
	end
	P(m, "LED", V(w - 0.4, 0.06, 0.06), cf * CFrame.new(0, h - 0.4, -0.85), Color3.fromRGB(255, 240, 215), M.Neon, NCS)
	return m
end
-- dressing-room island: drawers, glass top, watches on dark velvet inside
function HL.dressingIsland(parent, cf, w, d, color)
	local m = HK.model(parent, "DressingIsland")
	P(m, "Body", V(w, 3.0, d), cf * CFrame.new(0, 1.5, 0), color, M.Wood)
	P(m, "Velvet", V(w - 0.4, 0.05, d - 0.4), cf * CFrame.new(0, 3.02, 0), Color3.fromRGB(40, 20, 40), M.Fabric, NC)
	P(m, "GlassTop", V(w + 0.1, 0.1, d + 0.1), cf * CFrame.new(0, 3.35, 0), HK.C.Glass, M.Glass, { t = 0.6 })
	for _, s in ipairs({ -1, 1 }) do P(m, "GlassSide", V(w + 0.1, 0.3, 0.06), cf * CFrame.new(0, 3.15, s * d / 2), HK.C.Glass, M.Glass, { t = 0.6, nc = true }) end
	for i = 0, 5 do
		local x = -w / 2 + 0.6 + (i % 3) * (w - 1.2) / 2
		local z = (i < 3) and -d / 4 or d / 4
		vcyl(m, "Watch", 0.08, 0.5, cf * CFrame.new(x, 3.05, z), i % 2 == 0 and GOLD or CHROME, M.Metal, NC)
		P(m, "Strap", V(0.22, 0.04, 0.9), cf * CFrame.new(x, 3.06, z), INK, M.Leather, NC)
	end
	for _, s in ipairs({ -1, 1 }) do for _, y in ipairs({ 0.8, 1.7, 2.5 }) do P(m, "Handle", V(0.08, 0.06, 1.0), cf * CFrame.new(s * (w / 2 + 0.05), y, 0), GOLD, M.Metal, NC) end end
	return m
end

-------------------------------------------------------------------------------------------- bathroom
-- detailed toilet: bowl, seat ring, lid up, cistern with a marble top and a chrome flush plate (press: flushes),
-- roll stand + brush beside it (side = +1: on the local +X side). Needs 1.75 studs from cf to the wall behind.
function HL.toilet(parent, cf, group, side)
	local m = HK.model(parent, "Toilet")
	side = side or 1
	P(m, "Cistern", V(2.0, 3.6, 0.9), cf * CFrame.new(0, 1.8, 1.25), WHITE, M.SmoothPlastic)
	P(m, "CisternTop", V(2.1, 0.12, 1.0), cf * CFrame.new(0, 3.66, 1.25), MARBLE, M.Marble)
	P(m, "FlushPlate", V(1.0, 0.6, 0.06), cf * CFrame.new(0, 2.9, 0.78), CHROME, M.Metal, NC)
	local btn
	for _, s in ipairs({ -1, 1 }) do btn = P(m, "FlushButton", V(0.42, 0.42, 0.05), cf * CFrame.new(s * 0.23, 2.9, 0.75), Color3.fromRGB(235, 237, 240), M.Metal, NC) end
	P(m, "Pedestal", V(0.9, 0.9, 1.2), cf * CFrame.new(0, 0.45, 0.35), WHITE, M.SmoothPlastic)
	vcyl(m, "Bowl", 0.8, 1.7, cf * CFrame.new(0, 0.8, -0.15), WHITE, M.SmoothPlastic)
	P(m, "BowlBack", V(1.7, 0.8, 1.0), cf * CFrame.new(0, 1.2, 0.35), WHITE, M.SmoothPlastic)
	vcyl(m, "Seat", 0.12, 1.85, cf * CFrame.new(0, 1.6, -0.15), Color3.fromRGB(253, 253, 253), M.SmoothPlastic, NC)
	vcyl(m, "SeatHole", 0.13, 1.15, cf * CFrame.new(0, 1.6, -0.15), Color3.fromRGB(200, 222, 234), M.SmoothPlastic, NC)
	P(m, "Lid", V(1.8, 1.9, 0.12), cf * CFrame.new(0, 2.6, 0.72) * CFrame.Angles(math.rad(-8), 0, 0), Color3.fromRGB(252, 252, 252), M.SmoothPlastic, NC)
	P(m, "SeatHinge", V(1.0, 0.15, 0.2), cf * CFrame.new(0, 1.72, 0.62), CHROME, M.Metal, NC)
	local swirl = P(m, "Swirl", V(0.2, 0.2, 0.2), cf * CFrame.new(0, 1.55, -0.15), WHITE, M.SmoothPlastic, { t = 1, nc = true, nq = true })
	local pe = water(swirl, 70, 0.6, 1.5, 0.16, Enum.NormalId.Top); pe.SpreadAngle = Vector2.new(70, 70)
	effect(swirl, group)
	toggle(btn, group, "Flush")
	local sx = side * 1.8
	vcyl(m, "RollBase", 0.08, 0.7, cf * CFrame.new(sx, 0, 0.6), CHROME, M.Metal)
	vcyl(m, "RollPole", 2.6, 0.12, cf * CFrame.new(sx, 0.08, 0.6), CHROME, M.Metal)
	P(m, "RollArm", V(0.06, 0.06, 0.45), cf * CFrame.new(sx, 2.2, 0.4), CHROME, M.Metal, NC)
	hcyl(m, "Roll", 0.5, 0.55, cf * CFrame.new(sx, 2.2, 0.15), WHITE, M.Fabric, NC)
	vcyl(m, "Brush", 1.0, 0.45, cf * CFrame.new(sx, 0, -0.35), CHROME, M.Metal, NC)
	vcyl(m, "BrushHandle", 0.8, 0.08, cf * CFrame.new(sx, 1.0, -0.35), Color3.fromRGB(40, 40, 44), M.SmoothPlastic, NC)
	HK.seat(m, cf * CFrame.new(0, 1.9, -0.1), "Sit")
	return m
end
-- wall-hung vanity: drawers with gold pulls, marble top, vessel basin(s), tall taps (turn on), big gold-framed mirror
-- with a light strip, soap + towels. Needs 1.15 studs from cf to the wall behind.
function HL.vanity(parent, cf, w, group, double, wood)
	local m = HK.model(parent, "Vanity")
	wood = wood or Color3.fromRGB(70, 50, 36)
	P(m, "Unit", V(w, 1.8, 2.0), cf * CFrame.new(0, 2.1, 0.1), wood, M.Wood)
	P(m, "Top", V(w + 0.2, 0.2, 2.2), cf * CFrame.new(0, 3.1, 0), MARBLE, M.Marble)
	local n = double and 2 or 1
	for i = 1, n do
		local x = n == 1 and 0 or (i == 1 and -w / 4 or w / 4)
		P(m, "DrawerGap", V(w / n - 0.3, 0.05, 0.05), cf * CFrame.new(x, 2.1, -0.92), shade(wood, 0.5), M.SmoothPlastic, NC)
		for _, y in ipairs({ 2.6, 1.6 }) do P(m, "Handle", V(0.9, 0.08, 0.1), cf * CFrame.new(x, y, -0.95), GOLD, M.Metal, NC) end
		vcyl(m, "Basin", 0.55, 1.6, cf * CFrame.new(x, 3.2, -0.15), WHITE, M.SmoothPlastic)
		vcyl(m, "BasinIn", 0.05, 1.3, cf * CFrame.new(x, 3.72, -0.15), Color3.fromRGB(225, 232, 236), M.SmoothPlastic, NC)
		local tap = P(m, "Tap", V(0.18, 1.3, 0.18), cf * CFrame.new(x, 3.85, 0.75), CHROME, M.Metal)
		local spout = P(m, "Spout", V(0.15, 0.15, 0.75), cf * CFrame.new(x, 4.45, 0.4), CHROME, M.Metal, NC)
		water(spout, 50, 0.2, 4, 0.15); effect(spout, group); toggle(tap, group, "Tap")
	end
	P(m, "MirrorFrame", V(w - 0.2, 4.2, 0.12), cf * CFrame.new(0, 6.3, 1.0), GOLD, M.Metal)
	P(m, "Mirror", V(w - 0.6, 3.8, 0.08), cf * CFrame.new(0, 6.3, 0.92), Color3.fromRGB(210, 225, 232), M.Glass, { refl = 0.6, nc = true })
	P(m, "MirrorLight", V(w - 0.6, 0.12, 0.1), cf * CFrame.new(0, 8.55, 0.92), Color3.fromRGB(255, 240, 215), M.Neon, NCS)
	vcyl(m, "Soap", 0.6, 0.3, cf * CFrame.new(w / 2 - 0.35, 3.2, 0.6), Color3.fromRGB(230, 220, 200), M.SmoothPlastic, NC)
	P(m, "Towel", V(0.9, 0.3, 0.9), cf * CFrame.new(-w / 2 + 0.6, 3.35, 0.45), WHITE, M.Fabric, NC)
	P(m, "Towel", V(0.85, 0.3, 0.85), cf * CFrame.new(-w / 2 + 0.6, 3.65, 0.45), Color3.fromRGB(236, 230, 218), M.Fabric, NC)
	return m
end
-- freestanding oval bath (length l along local Z) with a floor tap (turns on) and a bath tray
function HL.bathtub(parent, cf, l, w, group)
	local m = HK.model(parent, "Bathtub")
	P(m, "Tub", V(w, 2.2, l - w), cf * CFrame.new(0, 1.1, 0), WHITE, M.SmoothPlastic)
	for _, s in ipairs({ -1, 1 }) do vcyl(m, "TubEnd", 2.2, w, cf * CFrame.new(0, 0, s * (l - w) / 2), WHITE, M.SmoothPlastic) end
	local wc = Color3.fromRGB(170, 215, 240)
	P(m, "Water", V(w - 0.6, 0.05, l - w), cf * CFrame.new(0, 2.05, 0), wc, M.Glass, { t = 0.25, nc = true })
	for _, s in ipairs({ -1, 1 }) do vcyl(m, "WaterEnd", 0.05, w - 0.6, cf * CFrame.new(0, 2.03, s * (l - w) / 2), wc, M.Glass, { t = 0.25, nc = true }) end
	local tz = -(l / 2 + 0.7)
	vcyl(m, "TapBase", 0.1, 0.6, cf * CFrame.new(0, 0, tz), CHROME, M.Metal)
	local tap = vcyl(m, "Tap", 3.1, 0.22, cf * CFrame.new(0, 0.1, tz), CHROME, M.Metal)
	local spout = P(m, "Spout", V(0.18, 0.18, 1.0), cf * CFrame.new(0, 3.15, tz + 0.5), CHROME, M.Metal, NC)
	water(spout, 60, 0.3, 4, 0.18); effect(spout, group); toggle(tap, group, "Tap")
	P(m, "Tray", V(w + 0.6, 0.12, 0.9), cf * CFrame.new(0, 2.27, 0.6), Color3.fromRGB(150, 110, 70), M.Wood, NC)
	vcyl(m, "Candle", 0.4, 0.3, cf * CFrame.new(-0.6, 2.33, 0.6), WHITE, M.SmoothPlastic, NC)
	ball(m, "Flame", 0.12, cf * CFrame.new(-0.6, 2.82, 0.6), Color3.fromRGB(255, 190, 80), M.Neon, NCS)
	P(m, "Book", V(0.7, 0.12, 0.5), cf * CFrame.new(0.5, 2.39, 0.6), Color3.fromRGB(120, 40, 40), M.SmoothPlastic, NC)
	return m
end
-- walk-in shower (s x s): slate tray, glass panel on the front (-Z) with a chrome edge (open on one side), big
-- square rain head (turns on), tiled back, niche shelf with bottles
function HL.shower(parent, cf, s, group)
	local m = HK.model(parent, "Shower")
	P(m, "Tray", V(s, 0.15, s), cf * CFrame.new(0, 0.08, 0), Color3.fromRGB(70, 70, 74), M.Slate)
	P(m, "Drain", V(s - 0.8, 0.02, 0.2), cf * CFrame.new(0, 0.17, s / 2 - 0.5), CHROME, M.Metal, NC)
	-- (round 43) a walk-in shower: open at the front, a glass screen on one side, tiles on the other
	P(m, "Glass", V(0.12, 7.5, s - 0.24), cf * CFrame.new(-s / 2 + 0.06, 3.9, 0.01), HK.C.Glass, M.Glass, { t = 0.7 })
	P(m, "GlassEdge", V(0.12, 7.5, 0.12), cf * CFrame.new(-s / 2 + 0.06, 3.9, -s / 2 + 0.17), CHROME, M.Metal)
	P(m, "GlassBar", V(0.08, 0.08, s - 0.3), cf * CFrame.new(-s / 2 + 0.06, 7.7, 0.01), CHROME, M.Metal, NC)
	P(m, "BackTiles", V(s, 8, 0.1), cf * CFrame.new(0, 4.15, s / 2 - 0.06), Color3.fromRGB(200, 196, 188), M.CeramicTiles, NC)
	-- (round 43) tiled side walls: a closed corner box, the way in through the front beside the glass
	P(m, "ShowerSide", V(0.2, 8, s - 0.24), cf * CFrame.new(s / 2 - 0.1, 4.15, 0.01), Color3.fromRGB(200, 196, 188), M.CeramicTiles)
	local head = P(m, "Head", V(2.0, 0.12, 2.0), cf * CFrame.new(0, 8.0, s / 2 - 1.6), CHROME, M.Metal, NC)
	P(m, "HeadArm", V(0.12, 0.12, 1.5), cf * CFrame.new(0, 8.05, s / 2 - 0.8), CHROME, M.Metal, NC)
	local pe = water(head, 140, 0.5, 12, 0.12); pe.SpreadAngle = Vector2.new(14, 14)
	effect(head, group)
	local valve = P(m, "Valve", V(0.7, 0.7, 0.15), cf * CFrame.new(s / 2 - 1.0, 5.7, s / 2 - 0.2), CHROME, M.Metal)
	toggle(valve, group, "Shower")
	P(m, "Niche", V(1.6, 0.1, 0.5), cf * CFrame.new(-s / 2 + 1.2, 5.7, s / 2 - 0.35), MARBLE, M.Marble, NC)
	for i = 0, 2 do vcyl(m, "Bottle", 0.6 - i * 0.08, 0.25, cf * CFrame.new(-s / 2 + 0.7 + i * 0.45, 5.75, s / 2 - 0.35), Color3.fromHSV(0.1 + i * 0.25, 0.3, 0.9), M.SmoothPlastic, NC) end
	return m
end
-- chrome towel rail on a wall (cf on the wall face, facing out) with a towel over it
function HL.towelRail(parent, cf)
	local m = HK.model(parent, "TowelRail")
	for _, s in ipairs({ -1, 1 }) do P(m, "RailPost", V(0.1, 0.1, 0.5), cf * CFrame.new(s * 1.1, 4.5, -0.25), CHROME, M.Metal, NC) end
	hcyl(m, "Rail", 2.4, 0.12, cf * CFrame.new(0, 4.5, -0.5), CHROME, M.Metal, NC)
	P(m, "Towel", V(1.7, 2.6, 0.15), cf * CFrame.new(0, 3.25, -0.5), Color3.fromRGB(240, 236, 228), M.Fabric, NC)
	return m
end

-------------------------------------------------------------------------------------------- kitchen
-- kitchen run along local X (w long) against the wall behind (+Z): handles, oven, hob, sink + tap (turns on),
-- range hood between the upper cupboards, under-cupboard lights, coffee machine, fruit bowl
function HL.kitchen(parent, cf, w, color, top, group)
	local m = HK.model(parent, "Kitchen")
	P(m, "KitchenPlinth", V(w, 0.4, 2.2), cf * CFrame.new(0, 0.2, 0.1), shade(color, 0.4), M.SmoothPlastic)
	P(m, "Cabinets", V(w, 2.7, 2.4), cf * CFrame.new(0, 1.75, 0), color, M.SmoothPlastic)
	P(m, "Worktop", V(w + 0.2, 0.3, 2.6), cf * CFrame.new(0, 3.25, -0.05), top, M.Marble)
	P(m, "Splash", V(w, 2.6, 0.12), cf * CFrame.new(0, 4.7, 1.14), top, M.Marble)
	local hobX, sinkX = w / 4, -w / 4
	local nd = math.floor(w / 2.2)
	for i = 1, nd do
		local x = -w / 2 + (i - 0.5) * w / nd
		if math.abs(x - hobX) > 1.6 then P(m, "Handle", V(1.0, 0.09, 0.12), cf * CFrame.new(x, 2.8, -1.27), GOLD, M.Metal, NC) end
		if i < nd then P(m, "DoorGap", V(0.05, 2.5, 0.05), cf * CFrame.new(-w / 2 + i * w / nd, 1.75, -1.22), shade(color, 0.5), M.SmoothPlastic, NC) end
	end
	P(m, "Oven", V(2.6, 2.2, 0.08), cf * CFrame.new(hobX, 1.6, -1.23), INK, M.Glass, { refl = 0.2, nc = true })
	P(m, "OvenHandle", V(2.2, 0.1, 0.15), cf * CFrame.new(hobX, 2.6, -1.33), CHROME, M.Metal, NC)
	P(m, "Hob", V(2.6, 0.06, 2.0), cf * CFrame.new(hobX, 3.43, -0.1), INK, M.Glass, NC)
	for _, dx in ipairs({ -0.6, 0.6 }) do for _, dz in ipairs({ -0.5, 0.4 }) do vcyl(m, "HobRing", 0.02, 0.7, cf * CFrame.new(hobX + dx, 3.46, -0.1 + dz), Color3.fromRGB(70, 70, 74), M.SmoothPlastic, NC) end end
	P(m, "Sink", V(2.6, 0.1, 1.6), cf * CFrame.new(sinkX, 3.42, -0.1), CHROME, M.Metal, NC)
	local tap = P(m, "Tap", V(0.22, 1.6, 0.22), cf * CFrame.new(sinkX, 4.2, 0.7), CHROME, M.Metal)
	local spout = P(m, "Spout", V(0.2, 0.2, 0.9), cf * CFrame.new(sinkX, 5.0, 0.3), CHROME, M.Metal, NC)
	water(spout, 60, 0.3, 4, 0.18); effect(spout, group .. "_Tap"); toggle(tap, group .. "_Tap", "Tap")
	local function uppers(a, b)
		if b - a < 0.5 then return end
		P(m, "Uppers", V(b - a, 2.6, 1.4), cf * CFrame.new((a + b) / 2, 7.4, 0.5), color, M.SmoothPlastic)
		local n = math.max(1, math.floor((b - a) / 2.2))
		for i = 1, n do P(m, "Handle", V(0.1, 0.9, 0.12), cf * CFrame.new(a + (i - 0.5) * (b - a) / n + 0.6, 6.6, -0.25), GOLD, M.Metal, NC) end
		P(m, "UnderLight", V(b - a - 0.2, 0.06, 0.2), cf * CFrame.new((a + b) / 2, 6.07, 0.0), Color3.fromRGB(255, 240, 215), M.Neon, NCS)
	end
	uppers(-w / 2, hobX - 1.7); uppers(hobX + 1.7, w / 2)
	P(m, "Hood", V(3.0, 0.6, 1.8), cf * CFrame.new(hobX, 6.6, 0.3), CHROME, M.Metal)
	P(m, "HoodChimney", V(1.2, 2.4, 1.0), cf * CFrame.new(hobX, 8.1, 0.7), CHROME, M.Metal)
	P(m, "CoffeeMachine", V(1.0, 1.4, 1.1), cf * CFrame.new(-w / 2 + 1.5, 4.1, 0.3), INK, M.SmoothPlastic)
	vcyl(m, "FruitBowl", 0.35, 1.3, cf * CFrame.new(w / 2 - 2.5, 3.4, 0), WHITE, M.SmoothPlastic, NC)
	for i, c in ipairs({ Color3.fromRGB(230, 70, 50), Color3.fromRGB(240, 200, 50), Color3.fromRGB(110, 180, 60) }) do
		ball(m, "Fruit", 0.4, cf * CFrame.new(w / 2 - 2.5 + (i - 2) * 0.35, 3.85, 0.05 * i), c, M.SmoothPlastic, NC)
	end
	return m
end
-- island with marble "waterfall" ends; counter stools on the front (-Z) side facing it
function HL.island(parent, cf, w, d, color, top, stool)
	local m = HK.model(parent, "Island")
	P(m, "Body", V(w, 3.0, d), cf * CFrame.new(0, 1.5, 0), color, M.SmoothPlastic)
	P(m, "Top", V(w + 0.6, 0.3, d + 1.6), cf * CFrame.new(0, 3.15, -0.5), top, M.Marble)
	for _, s in ipairs({ -1, 1 }) do P(m, "Waterfall", V(0.3, 3.0, d + 1.6), cf * CFrame.new(s * (w / 2 + 0.15), 1.5, -0.5), top, M.Marble) end
	local n = math.floor(w / 3)
	for i = 1, n do HL.barStool(m, cf * CFrame.new(-w / 2 + (i - 0.5) * w / n, 0, -d / 2 - 1.9) * CFrame.Angles(0, math.pi, 0), stool or INK, 2.6) end
	return m
end

-------------------------------------------------------------------------------------------- living
-- grand piano: the bench is at the front (-Z of the piano = LookVector side), the tail runs back (+Z)
function HL.piano(parent, cf)
	local m = HK.model(parent, "Piano")
	local gloss = { refl = 0.12 }
	P(m, "Case", V(5, 1.1, 3.6), cf * CFrame.new(0, 3.0, 1.8), INK, M.SmoothPlastic, gloss)
	P(m, "CaseTail", V(3.2, 1.1, 3.4), cf * CFrame.new(0.9, 3.0, 5.2), INK, M.SmoothPlastic, gloss)
	P(m, "CaseCurve", V(2.4, 1.1, 2.4), cf * CFrame.new(-0.8, 3.0, 4.2) * CFrame.Angles(0, math.rad(35), 0), INK, M.SmoothPlastic, gloss)
	P(m, "Strings", V(4.4, 0.05, 6.0), cf * CFrame.new(0.3, 3.58, 3.3), GOLD, M.Metal, NC)
	P(m, "Lid", V(4.8, 0.1, 6.4), cf * CFrame.new(-0.6, 4.6, 3.7) * CFrame.Angles(0, 0, math.rad(25)), INK, M.SmoothPlastic, opt(gloss, NC))
	P(m, "LidProp", V(0.08, 1.9, 0.08), cf * CFrame.new(-1.9, 4.4, 3.6), INK, M.Metal, NC)
	P(m, "KeyBed", V(4.6, 0.3, 1.0), cf * CFrame.new(0, 2.85, -0.5), INK, M.SmoothPlastic, gloss)
	P(m, "Keys", V(4.3, 0.12, 0.8), cf * CFrame.new(0, 3.06, -0.55), WHITE, M.SmoothPlastic, NC)
	for k = 1, 22 do if k % 7 ~= 3 and k % 7 ~= 0 then P(m, "BlackKey", V(0.11, 0.1, 0.45), cf * CFrame.new(-2.15 + k * 0.19, 3.15, -0.4), INK, M.SmoothPlastic, NC) end end
	P(m, "MusicStand", V(2.2, 1.0, 0.08), cf * CFrame.new(0, 3.95, 0.15) * CFrame.Angles(math.rad(-15), 0, 0), INK, M.SmoothPlastic, NC)
	P(m, "Sheet", V(1.5, 0.8, 0.02), cf * CFrame.new(0, 3.97, 0.09) * CFrame.Angles(math.rad(-15), 0, 0), WHITE, M.SmoothPlastic, NC)
	for _, p in ipairs({ { -2.1, 0.4 }, { 2.1, 0.4 }, { 0.9, 6.3 } }) do vcyl(m, "Leg", 2.45, 0.45, cf * CFrame.new(p[1], 0, p[2]), INK, M.SmoothPlastic) end
	P(m, "PedalLyre", V(0.6, 2.2, 0.2), cf * CFrame.new(0, 1.1, 0.6), INK, M.SmoothPlastic)
	for i = -1, 1 do P(m, "Pedal", V(0.15, 0.06, 0.5), cf * CFrame.new(i * 0.25, 0.3, 0.3), GOLD, M.Metal, NC) end
	local b = cf * CFrame.new(0, 0, -2.4)
	P(m, "Bench", V(3, 0.5, 1.2), b * CFrame.new(0, 1.9, 0), INK, M.SmoothPlastic, gloss)
	P(m, "BenchPad", V(2.9, 0.2, 1.1), b * CFrame.new(0, 2.25, 0), Color3.fromRGB(30, 30, 34), M.Leather)
	for _, x in ipairs({ -1.3, 1.3 }) do for _, z in ipairs({ -0.45, 0.45 }) do P(m, "BenchLeg", V(0.2, 1.65, 0.2), b * CFrame.new(x, 0.83, z), INK, M.SmoothPlastic) end end
	HK.seat(m, b * CFrame.new(0, 2.5, 0) * CFrame.Angles(0, math.pi, 0), "Sit")
	return m
end

-------------------------------------------------------------------------------------------- outdoor
-- teak sun lounger with a cushion and a rolled towel (backrest at +Z)
function HL.lounger(parent, cf, cushion)
	local m = HK.model(parent, "Lounger")
	local teak = Color3.fromRGB(150, 105, 65)
	for _, x in ipairs({ -1.1, 1.1 }) do for _, z in ipairs({ -2.9, 2.9 }) do P(m, "Leg", V(0.25, 0.7, 0.25), cf * CFrame.new(x, 0.35, z), teak, M.Wood) end end
	P(m, "Frame", V(2.6, 0.3, 6.4), cf * CFrame.new(0, 0.85, 0), teak, M.Wood)
	P(m, "Pad", V(2.4, 0.35, 4.2), cf * CFrame.new(0, 1.17, -1.0), cushion, M.Fabric)
	P(m, "Back", V(2.4, 0.35, 2.4), cf * CFrame.new(0, 1.75, 2.05) * CFrame.Angles(math.rad(-35), 0, 0), cushion, M.Fabric)
	hcyl(m, "TowelRoll", 1.8, 0.5, cf * CFrame.new(0, 2.6, 2.8), WHITE, M.Fabric, NC)
	HK.seat(m, cf * CFrame.new(0, 1.55, 0.4), "Lie down")
	return m
end
function HL.parasol(parent, cf, color)
	local m = HK.model(parent, "Parasol")
	vcyl(m, "ParasolBase", 0.4, 1.6, cf, Color3.fromRGB(60, 60, 62), M.Slate)
	vcyl(m, "ParasolPole", 7.3, 0.18, cf * CFrame.new(0, 0.4, 0), Color3.fromRGB(150, 105, 65), M.Wood, NC)
	for i = 1, 8 do
		local a = i * math.pi / 4
		P(m, "Canopy", V(3.0, 0.08, 2.3), cf * CFrame.new(math.cos(a) * 1.45, 7.35, math.sin(a) * 1.45) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(-15)), color, M.Fabric, NC)
	end
	ball(m, "ParasolTop", 0.35, cf * CFrame.new(0, 7.85, 0), Color3.fromRGB(150, 105, 65), M.Wood, NC)
	return m
end
-- round stone fountain (radius r) with two tiered bowls and water jets (press the bronze plate: on / off)
function HL.fountain(parent, cf, r, group)
	local m = HK.model(parent, "Fountain")
	vcyl(m, "BasinFloor", 1.0, r * 2, cf, shade(STONE, 0.1), M.Limestone)
	local n = 20
	for i = 1, n do
		local a = i * 2 * math.pi / n
		local seg = 2 * math.pi * r / n + 0.15
		P(m, "BasinWall", V(0.8, 1.9, seg), cf * CFrame.new(math.cos(a) * (r - 0.4), 0.95, math.sin(a) * (r - 0.4)) * CFrame.Angles(0, -a, 0), STONE, M.Limestone)
		P(m, "Coping", V(1.2, 0.25, seg + 0.1), cf * CFrame.new(math.cos(a) * (r - 0.3), 2.0, math.sin(a) * (r - 0.3)) * CFrame.Angles(0, -a, 0), tint(STONE, 0.15), M.Limestone)
	end
	vcyl(m, "Pool", 0.1, r * 2 - 1.4, cf * CFrame.new(0, 1.4, 0), Color3.fromRGB(70, 160, 215), M.Glass, { t = 0.2, nc = true })
	vcyl(m, "Pedestal", 3.2, 1.2, cf * CFrame.new(0, 1.0, 0), STONE, M.Limestone)
	vcyl(m, "Bowl", 0.5, 4.2, cf * CFrame.new(0, 4.0, 0), STONE, M.Limestone)
	vcyl(m, "BowlWater", 0.06, 3.6, cf * CFrame.new(0, 4.47, 0), Color3.fromRGB(70, 160, 215), M.Glass, { t = 0.2, nc = true })
	vcyl(m, "Pedestal2", 1.6, 0.7, cf * CFrame.new(0, 4.5, 0), STONE, M.Limestone)
	vcyl(m, "Bowl2", 0.4, 2.3, cf * CFrame.new(0, 6.0, 0), STONE, M.Limestone)
	local top = ball(m, "FountainTop", 0.7, cf * CFrame.new(0, 6.7, 0), STONE, M.Limestone)
	local jet = water(top, 90, 1.0, 10, 0.25, Enum.NormalId.Top); jet.Acceleration = V(0, -30, 0); jet.SpreadAngle = Vector2.new(12, 12); jet.Enabled = true
	effect(top, group)
	for _, t in ipairs({ { 6.2, 1.15, 12 }, { 4.3, 2.1, 18 } }) do
		for i = 1, t[3] do
			local a = i * 2 * math.pi / t[3]
			local drip = P(m, "Drip", V(0.2, 0.2, 0.2), cf * CFrame.new(math.cos(a) * t[2], t[1], math.sin(a) * t[2]), WHITE, M.SmoothPlastic, { t = 1, nc = true, nq = true })
			local pe = water(drip, 12, 0.5, 2, 0.18); pe.Acceleration = V(0, -20, 0); pe.Enabled = true
			effect(drip, group)
		end
	end
	local plate = P(m, "FountainControl", V(0.9, 0.5, 0.12), cf * CFrame.new(0, 2.05, -r - 0.05) * CFrame.Angles(math.rad(-60), 0, 0), Color3.fromRGB(150, 110, 60), M.Metal, NC)
	toggle(plate, group, "Fountain")
	return m
end

return HL
