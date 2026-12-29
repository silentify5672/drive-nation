-- BigBasketRooms (29 Nov 2026): the rooms inside the Big Basket Centre. Uses the helpers from BigBasketBuilder (H).
--   R.ground(H, root)   supermarket (model "Inside": tills = "Checkout" models for TownLife) + east rooms ("Ground")
--   R.toilets(H, root)  ground-floor toilets ("Toilets")
--   R.floor2(H, root)   shops, café, candy shop ("Floor2")
--   R.floor3(H, root)   food court, arcade, play area ("Floor3")
-- Moving bits (taps, dryers, cubicle doors, lift, escalators, staff) are run by ServerScriptService.BigBasketLife.
local R = {}

local PRODUCT = {
	{ Color3.fromRGB(220, 60, 50), Color3.fromRGB(250, 200, 50), Color3.fromRGB(60, 140, 220) },
	{ Color3.fromRGB(240, 240, 235), Color3.fromRGB(90, 170, 80), Color3.fromRGB(230, 120, 40) },
	{ Color3.fromRGB(150, 80, 170), Color3.fromRGB(240, 150, 180), Color3.fromRGB(250, 250, 250) },
	{ Color3.fromRGB(60, 110, 60), Color3.fromRGB(200, 40, 40), Color3.fromRGB(240, 210, 120) },
	{ Color3.fromRGB(100, 70, 50), Color3.fromRGB(230, 230, 220), Color3.fromRGB(70, 140, 200) },
}
local AISLES = { "Snacks", "Drinks", "Bread", "Breakfast", "Tins", "Pasta & Rice", "Sweets", "Baby", "Pets", "Household" }

---------------------------------------------------------------- ground floor
function R.ground(H, root)
	local V, rgb, M, bx, mk = H.V, H.rgb, H.M, H.bx, H.mk
	local F, C = H.FL[1], H.CEIL[1]
	local NL = Enum.NormalId
	local inside = H.section(root, "Inside")
	---- the store front to the atrium (x -300): glass, an entrance and the way out past the tills
	-- (30 Nov) glass front with sliding doors: the entrance (north) and two ways out past the tills
	H.facade(inside, "z", -300.3, -299.7, -123, 21, F, C, {
		{ -123, -116, F, 10 }, { -104, -52, F, 10 }, { -46, -16, F, 10 }, { -10, 21, F, 10 },
		{ -116, -104, F, 9, open = true }, { -52, -46, F, 9, open = true }, { -16, -10, F, 9, open = true },
	}, H.WALL_IN)
	H.slidePair(inside, "z", -300, -116, -104, F, 9)
	H.slidePair(inside, "z", -300, -52, -46, F, 9)
	H.slidePair(inside, "z", -300, -16, -10, F, 9)
	for _, z in { -49, -13 } do
		local ws = bx(inside, "WayOutSign", -299.7, -299.4, F + 9.4, F + 10.6, z - 3, z + 3, rgb(60, 180, 90), M.Neon, true)
		H.sign(ws, NL.Right, "WAY OUT", H.WHITE, Enum.Font.GothamBold)
		local ws2 = bx(inside, "WayOutSign", -300.6, -300.3, F + 9.4, F + 10.6, z - 3, z + 3, rgb(60, 180, 90), M.Neon, true)
		H.sign(ws2, NL.Left, "WAY OUT", H.WHITE, Enum.Font.GothamBold)
	end
	local hs = bx(inside, "StoreSign", -299.7, -299.4, 11, 14.5, -100, -20, H.GREEN, M.SmoothPlastic, true)
	H.sign(hs, NL.Right, "BIG BASKET SUPERMARKET", H.WHITE)
	local es = bx(inside, "EntrySign", -299.7, -299.4, 8, 9.8, -115, -105, rgb(60, 180, 90), M.Neon, true)
	H.sign(es, NL.Right, "ENTRANCE", H.WHITE, Enum.Font.GothamBold)
	---- fridges along the west wall
	local chill = { rgb(250, 250, 245), rgb(240, 200, 60), rgb(220, 60, 60), rgb(80, 160, 220), rgb(120, 190, 90) }
	for i = 0, 5 do
		local z0, z1 = -118 + i * 22, -98 + i * 22
		bx(inside, "Fridge", -424, -421, F, F + 8, z0, z1, rgb(222, 224, 228), M.Metal)
		for lvl = 0, 3 do bx(inside, "Chilled", -423.4, -421.4, F + 0.9 + lvl * 1.75, F + 2.1 + lvl * 1.75, z0 + 0.5, z1 - 0.5, chill[(i + lvl) % 5 + 1], M.SmoothPlastic, true) end
		bx(inside, "FridgeGlass", -421, -420.8, F + 0.6, F + 7.6, z0 + 0.3, z1 - 0.3, rgb(190, 225, 245), M.Glass).Transparency = 0.55
	end
	local fs = bx(inside, "FridgeSign", -421.4, -421.2, F + 7.9, F + 9.2, -80, -30, rgb(40, 110, 190), M.SmoothPlastic, true)
	H.sign(fs, NL.Right, "MILK · CHEESE · MEAT · READY MEALS", H.WHITE, Enum.Font.GothamBold)
	---- drinks fridges on the north wall + freezer chests
	for i = 0, 3 do
		local x0 = -416 + i * 16
		bx(inside, "DrinksFridge", x0, x0 + 15.6, F, F + 8, -123, -120, rgb(222, 224, 228), M.Metal)
		for lvl = 0, 3 do bx(inside, "Bottles", x0 + 0.5, x0 + 15.1, F + 0.9 + lvl * 1.75, F + 2.1 + lvl * 1.75, -122.6, -120.6, PRODUCT[4][(i + lvl) % 3 + 1], M.SmoothPlastic, true) end
		bx(inside, "FridgeGlass", x0 + 0.3, x0 + 15.3, F + 0.6, F + 7.6, -119.98, -119.8, rgb(190, 225, 245), M.Glass).Transparency = 0.55
	end
	local ds = bx(inside, "DrinksSign", -400, -368, F + 7.9, F + 9.2, -120.2, -120, rgb(40, 110, 190), M.SmoothPlastic, true)
	H.sign(ds, NL.Back, "DRINKS · JUICE · WATER", H.WHITE, Enum.Font.GothamBold)
	for i = 0, 2 do
		local x0 = -410 + i * 17
		bx(inside, "Freezer", x0, x0 + 14, F, F + 3, -111, -106, H.WHITE, M.SmoothPlastic)
		bx(inside, "Frozen", x0 + 0.5, x0 + 13.5, F + 2.4, F + 2.9, -110.5, -106.5, PRODUCT[1][i + 1], M.SmoothPlastic, true)
		bx(inside, "FreezerLid", x0, x0 + 14, F + 3, F + 3.2, -111, -106, rgb(190, 225, 245), M.Glass).Transparency = 0.5
	end
	---- fresh corner (by the entrance)
	local fruit = { rgb(220, 40, 40), rgb(250, 160, 30), rgb(250, 220, 60), rgb(90, 170, 60), rgb(130, 60, 140), rgb(200, 120, 70) }
	for i, p in { { -340, -113 }, { -326, -113 }, { -340, -101 }, { -326, -101 } } do
		bx(inside, "Stand", p[1] - 5, p[1] + 5, F, F + 2.6, p[2] - 2.5, p[2] + 2.5, H.WOOD, M.Wood)
		for k = 0, 1 do
			local cx = p[1] - 2.5 + k * 5
			bx(inside, "Crate", cx - 2.3, cx + 2.3, F + 2.6, F + 3.4, p[2] - 2.2, p[2] + 2.2, rgb(175, 130, 80), M.Wood, true)
			local heap = H.mk(inside, "Fruit", V(4.2, 1.2, 4), V(cx, F + 3.6, p[2]), fruit[(i * 2 + k) % #fruit + 1], M.SmoothPlastic, true)
			heap.Shape = Enum.PartType.Ball
		end
	end
	for k = 0, 2 do
		H.cyl(inside, "FlowerBucket", -312 + k * 3, F, -114, 2, 1.8, rgb(70, 72, 80), M.Metal)
		H.ball(inside, "Flowers", V(-312 + k * 3, F + 2.6, -114), 2.4, ({ rgb(240, 80, 120), rgb(250, 220, 60), rgb(250, 250, 250) })[k + 1])
	end
	local fv = bx(inside, "FreshSign", -342, -324, 11, 12.8, -94.1, -93.9, rgb(60, 150, 80), M.SmoothPlastic, true)
	H.sign(fv, NL.Back, "FRESH FRUIT & VEG", H.WHITE)
	H.sign(fv, NL.Front, "FRESH FRUIT & VEG", H.WHITE)
	---- 10 aisles
	for i = 1, 10 do
		local cx = -398.7 + (i - 1) * 7.2
		local sm = H.model(inside, "Shelf")
		local z0, z1 = -86, -22
		local grey = rgb(205, 208, 212)
		bx(sm, "Base", cx - 1.3, cx + 1.3, F, F + 0.6, z0, z1, rgb(90, 92, 98))
		bx(sm, "Back", cx - 0.15, cx + 0.15, F + 0.6, F + 7, z0, z1, grey, M.Metal)
		bx(sm, "Top", cx - 1.3, cx + 1.3, F + 7, F + 7.3, z0, z1, grey, M.Metal)
		for _, e in { z0, z1 } do bx(sm, "End", cx - 1.3, cx + 1.3, F, F + 7.3, e - 0.2, e + 0.2, H.GREEN) end
		local cols = PRODUCT[(i - 1) % #PRODUCT + 1]
		for lvl = 0, 2 do
			for _, s in { -1, 1 } do
				local y = F + 1 + lvl * 2
				for k = 0, 1 do
					local c = cols[(lvl + k + (s > 0 and 1 or 0)) % 3 + 1]
					local za, zb = z0 + 0.4 + k * 31.6, z0 + 31.8 + k * 31.6
					bx(sm, "Goods", cx + s * 0.2, cx + s * 1.2, y, y + 1.5 - k * 0.3, za, zb, c, M.SmoothPlastic, true)
				end
			end
		end
		local sg = bx(inside, "AisleSign", cx - 3, cx + 3, 11, 12.6, -88.1, -87.9, H.GREEN, M.SmoothPlastic, true)
		H.sign(sg, NL.Back, i .. "  " .. AISLES[i], H.WHITE, Enum.Font.GothamBold)
		H.sign(sg, NL.Front, i .. "  " .. AISLES[i], H.WHITE, Enum.Font.GothamBold)
		bx(inside, "SignRod", cx - 0.05, cx + 0.05, 12.6, C, -88.05, -87.95, rgb(60, 60, 64), M.Metal, true)
	end
	---- bakery, deli, hot food along the south wall
	local function counter(x0, x1, name, col, items)
		bx(inside, "Counter", x0, x1, F, F + 3.6, 12.5, 15, col, M.Wood)
		bx(inside, "CounterGlass", x0, x1, F + 3.6, F + 5.2, 12.5, 12.8, rgb(200, 225, 240), M.Glass).Transparency = 0.5
		bx(inside, "BackCounter", x0, x1, F, F + 3.6, 19, 21, H.METAL, M.Metal)
		for k, c in items do
			local x = x0 + (x1 - x0) * k / (#items + 1)
			bx(inside, "Food", x - 1.5, x + 1.5, F + 3.6, F + 4.6, 13.2, 14.6, c, M.SmoothPlastic, true)
		end
		local s = bx(inside, "CounterSign", x0 + 2, x1 - 2, F + 7.4, F + 9.6, 20.6, 20.8, col, M.SmoothPlastic, true)
		H.sign(s, NL.Front, name, H.WHITE)
	end
	counter(-418, -390, "BAKERY", rgb(160, 105, 55), { rgb(200, 150, 80), rgb(220, 170, 100), rgb(190, 130, 70) })
	counter(-386, -360, "DELI", rgb(170, 70, 60), { rgb(240, 210, 120), rgb(230, 150, 150), rgb(200, 90, 80) })
	counter(-356, -334, "HOT FOOD", rgb(200, 130, 40), { rgb(200, 120, 50), rgb(230, 190, 90), rgb(170, 90, 40) })
	bx(inside, "Oven", -416, -406, F + 3.6, F + 7, 19.2, 21, rgb(60, 62, 68), M.Metal)
	bx(inside, "HeatLamp", -354, -336, F + 6.6, F + 7, 13, 14.6, rgb(255, 150, 60), M.Neon, true)
	H.staff(inside, V(-404, F + 3.2, 17), V(-404, F + 3.2, 8), "Chef", "Baker")
	H.staff(inside, V(-373, F + 3.2, 17), V(-373, F + 3.2, 8), "Chef", "DeliCook")
	---- the tills: 6 staffed checkouts (TownLife: Interact "Groceries", cashiers stand on CashierSpot)
	for i, z in { -82, -73, -64, -55, -46, -37 } do
		local c = H.model(inside, "Checkout")
		c:SetAttribute("Staffed", true)
		bx(c, "Desk", -324, -309, F, F + 3, z, z + 2.6, rgb(70, 72, 80))
		local belt = bx(c, "Belt", -323.5, -312, F + 3, F + 3.1, z + 0.4, z + 2.2, rgb(30, 30, 32), M.Fabric)
		bx(c, "Till", -311.5, -309.3, F + 3, F + 4.4, z + 0.4, z + 2.2, rgb(40, 40, 46), M.Metal)
		bx(c, "Bagging", -309.3, -306, F, F + 2.6, z, z + 2.6, rgb(95, 97, 105))
		bx(c, "LanePole", -309.6, -309.4, F + 3, F + 8, z + 1.2, z + 1.4, rgb(60, 60, 64), M.Metal)
		local num = mk(c, "LaneNumber", V(0.3, 1.4, 1.4), V(-309.5, F + 8.7, z + 1.3), H.GREEN, M.Neon, true)
		H.sign(num, NL.Left, tostring(i), H.WHITE, Enum.Font.GothamBold)
		H.sign(num, NL.Right, tostring(i), H.WHITE, Enum.Font.GothamBold)
		local spot = mk(c, "CashierSpot", V(1, 1, 1), CFrame.lookAt(V(-313, F + 3.2, z + 4), V(-313, F + 3.2, z)), H.WHITE, nil, true)
		spot.Transparency = 1
		H.interact(belt, "Groceries")
	end
	-- 4 self-checkouts
	for _, z in { -28, -21, -14, -7 } do
		local k = H.model(inside, "SelfCheckout")
		bx(k, "Kiosk", -318, -314, F, F + 3.4, z, z + 3, rgb(225, 228, 232))
		local sc = bx(k, "Scanner", -317.6, -314.4, F + 3.4, F + 3.6, z + 0.4, z + 2.6, rgb(40, 40, 46), M.SmoothPlastic)
		bx(k, "Screen", -318.2, -318, F + 3.6, F + 6, z + 0.5, z + 2.5, rgb(70, 150, 230), M.Neon, true)
		bx(k, "BagShelf", -314, -311.5, F, F + 2.8, z, z + 3, rgb(95, 97, 105))
		H.interact(sc, "Groceries")
	end
	local tl = bx(inside, "TillsSign", -318, -314, 11, 12.6, -62, -50, rgb(250, 200, 60), M.SmoothPlastic, true)
	H.sign(tl, NL.Left, "TILLS", rgb(40, 40, 44))
	H.sign(tl, NL.Right, "TILLS", rgb(40, 40, 44))
	tl.Size = V(0.2, 1.6, 12)
	local sct = bx(inside, "SelfSign", -316.1, -315.9, 11, 12.6, -24, -6, rgb(70, 150, 230), M.SmoothPlastic, true)
	H.sign(sct, NL.Left, "SELF CHECKOUT", H.WHITE, Enum.Font.GothamBold)
	H.sign(sct, NL.Right, "SELF CHECKOUT", H.WHITE, Enum.Font.GothamBold)
	H.lights(inside, -414, -306, -114, 14, C, 18, 16, 3)

	---------------- east rooms: stockroom, pharmacy, phone shop, lobby
	local g = H.section(root, "Ground")
	for _, z in { -96, -78, -62, -17 } do bx(g, "Partition", -261.5, -206, F, C, z, z + 1, H.WALL_IN) end
	H.wall(g, "FrontWall", "z", -262, -261, -123, -96, F, C, { { -104, -100, F, F + 8 } }, H.WALL_IN)
	H.hingeDoor(g, "z", -261.5, -104, -100, F, 8, rgb(120, 122, 128), 1)
	local sds = bx(g, "StaffSign", -262.35, -262.25, F + 8.5, F + 9.7, -105, -99, rgb(40, 40, 44), M.SmoothPlastic, true)
	H.sign(sds, NL.Left, "STAFF ONLY", H.WHITE, Enum.Font.GothamBold)
	H.shopfront(g, "z", -261.5, -95, -78, F, -90, -84, "PHARMACY", NL.Left, rgb(40, 150, 90))
	H.shopfront(g, "z", -261.5, -77, -62, F, -72, -67, "PHONE SHOP", NL.Left, rgb(60, 90, 180))
	H.slidePair(g, "z", -261.5, -90, -84, F, 9)
	H.slidePair(g, "z", -261.5, -72, -67, F, 9)
	-- stockroom
	for i, p in { { -252, -118 }, { -244, -118 }, { -236, -118 }, { -252, -106 }, { -244, -106 }, { -224, -112 } } do
		bx(g, "Pallet", p[1] - 3, p[1] + 3, F, F + 0.6, p[2] - 3, p[2] + 3, rgb(170, 130, 80), M.WoodPlanks)
		bx(g, "Boxes", p[1] - 2.7, p[1] + 2.7, F + 0.6, F + 3 + (i % 3) * 1.5, p[2] - 2.7, p[2] + 2.7, rgb(190, 150, 100), M.Cardboard)
	end
	bx(g, "Racking", -216, -207, F, F + 9, -122.5, -120.5, rgb(40, 90, 170), M.Metal)
	bx(g, "RackBoxes", -215.6, -207.4, F + 3, F + 8, -122.3, -120.7, rgb(190, 150, 100), M.Cardboard, true)
	-- pharmacy
	bx(g, "Counter", -216, -213.5, F, F + 3.6, -93, -81, H.WHITE)
	local pc = bx(g, "CounterTop", -216.2, -213.3, F + 3.6, F + 3.9, -93.2, -80.8, rgb(40, 150, 90))
	H.interact(pc, "Shop", "Mall Pharmacy")
	bx(g, "Shelves", -207.5, -206, F, F + 8, -94, -80, H.WHITE)
	for lvl = 0, 2 do bx(g, "Medicine", -207.7, -207.4, F + 1.5 + lvl * 2.2, F + 2.8 + lvl * 2.2, -93.5, -80.5, PRODUCT[2 + lvl][1], M.SmoothPlastic, true) end
	for _, z in { -91, -84 } do
		bx(g, "Display", -246, -236, F, F + 5, z - 1, z + 1, H.WHITE)
		bx(g, "DisplayGoods", -245.6, -236.4, F + 2, F + 4.6, z - 1.2, z + 1.2, rgb(150, 210, 230), M.SmoothPlastic, true)
	end
	local cross = bx(g, "GreenCross", -206.4, -206.1, F + 9, F + 12, -88, -85, rgb(40, 200, 90), M.Neon, true)
	H.sign(cross, NL.Left, "+", H.WHITE, Enum.Font.GothamBlack)
	H.staff(g, V(-210.5, F + 3.2, -87), V(-220, F + 3.2, -87), "Cashier", "Pharmacist")
	-- phone shop
	-- display tables along the side walls, leaving the way from the door clear
	for _, p in { { -246, -76.5, -74 }, { -234, -76.5, -74 }, { -240, -65, -62.5 } } do
		local x = p[1]
		bx(g, "Table", x - 4, x + 4, F, F + 3.2, p[2], p[3], rgb(235, 235, 235))
		for k = 0, 2 do bx(g, "Phone", x - 3 + k * 2.4, x - 2 + k * 2.4, F + 3.2, F + 3.35, p[2] + 0.5, p[3] - 0.5, rgb(25, 25, 30), M.Glass, true).Transparency = 0 end
	end
	local ph = bx(g, "Counter", -216, -213.5, F, F + 3.6, -75, -64, rgb(60, 90, 180))
	H.interact(ph, "Shop", "Phone Shop")
	local pp = bx(g, "Poster", -206.3, -206.1, F + 3, F + 10, -75, -64, rgb(60, 90, 180), M.Neon, true)
	H.sign(pp, NL.Left, "NEW PHONES\nIN STORE NOW", H.WHITE)
	-- lobby
	bx(g, "DoorMat", -216, -206, F, F + 0.06, -45, -33, rgb(55, 55, 60), M.Fabric, true)
	bx(g, "HelpDesk", -238, -230, F, F + 3.6, -54, -50, rgb(40, 110, 190))
	bx(g, "HelpDeskTop", -238.2, -229.8, F + 3.6, F + 3.9, -54.2, -49.8, H.WHITE)
	local hd = bx(g, "HelpSign", -238, -230, F + 8, F + 9.8, -54.1, -53.9, rgb(40, 110, 190), M.SmoothPlastic, true)
	H.sign(hd, NL.Back, "HELP DESK", H.WHITE, Enum.Font.GothamBold)
	H.staff(g, V(-234, F + 3.2, -56.5), V(-234, F + 3.2, -45), "Cashier", "HelpDesk")
	for k = 0, 5 do bx(g, "Trolley", -252, -248.5, F + 0.4, F + 3.6, -32 + k * 1.6, -31.2 + k * 1.6, rgb(185, 190, 196), M.DiamondPlate).Transparency = 0.15 end
	bx(g, "Baskets", -246, -244, F, F + 2.6, -24, -22, rgb(220, 50, 50))
	for _, p in { { -220, -58 }, { -220, -20 } } do
		H.cyl(g, "Planter", p[1], F, p[2], 3, 2.2, rgb(90, 92, 98), M.Concrete)
		H.ball(g, "Plant", V(p[1], F + 3.6, p[2]), 3.4, rgb(70, 140, 70), M.Grass)
	end
	local wel = bx(g, "Welcome", -206.5, -206.3, 11, 13.5, -48, -30, H.GREEN, M.SmoothPlastic, true)
	H.sign(wel, NL.Left, "WELCOME TO BIG BASKET", H.WHITE)
	H.lights(g, -246, -220, -116, -66, C, 26, 16, 2)
	H.lights(g, -246, -220, -54, -24, H.CEIL[2], 26, 15, 1)
	return inside, g
end

---------------------------------------------------------------- toilets, first version (29 Nov, replaced by R.toilets below; kept for reference)
function R.toiletsOld(H, root)
	local V, rgb, M, bx, mk = H.V, H.rgb, H.M, H.bx, H.mk
	local F, C = H.FL[1], H.CEIL[1]
	local NL = Enum.NormalId
	local t = H.section(root, "Toilets")
	local TILE = rgb(240, 242, 244)
	local PANEL = rgb(95, 120, 150)
	local PANEL_W = rgb(170, 110, 140)
	-- walls
	H.wall(t, "FrontWall", "z", -262, -261, -16, 21, F, C, { { -15, -11, F, F + 8.5 } }, H.WALL_IN)
	bx(t, "TileFloor", -261, -206, F, F + 0.05, -16, 21, rgb(150, 154, 160), M.Slate, true)
	H.wall(t, "Wall", "x", -10.2, -9.8, -261, -206, F, C, { { -252, -248, F, F + 8 }, { -232, -228, F, F + 8 }, { -217, -212, F, F + 8 } }, TILE)
	H.wall(t, "Wall", "z", -211.2, -210.8, -16, -10.2, F, C, { { -15, -12.5, F, F + 7.5 } }, TILE)
	-- (30 Nov) real doors: corridor door from the atrium, women's and men's doors, cleaner's cupboard
	H.slidePair(t, "z", -261.5, -15, -11, F, 8.5, rgb(225, 232, 238), true)
	H.slidePair(t, "x", -10, -252, -248, F, 8, rgb(240, 200, 220), true)
	H.slidePair(t, "x", -10, -232, -228, F, 8, rgb(200, 220, 245), true)
	H.hingeDoor(t, "z", -211, -15, -12.5, F, 7.5, rgb(120, 140, 170), 1)
	local cs = bx(t, "CupboardSign", -211.3, -211.2, F + 7.7, F + 8.7, -14.6, -12.9, H.WHITE, M.SmoothPlastic, true)
	H.sign(cs, NL.Left, "CLEANER", rgb(40, 40, 44), Enum.Font.GothamBold)
	bx(t, "Wall", -240.2, -239.8, F, C, -9.8, 21, TILE)
	bx(t, "Wall", -220.2, -219.8, F, C, -9.8, 21, TILE)
	bx(t, "PrivacyWall", -254, -246, F, F + 8, -7.2, -6.8, TILE)
	bx(t, "PrivacyWall", -234, -226, F, F + 8, -7.2, -6.8, TILE)
	-- coloured stripes
	bx(t, "Stripe", -261, -260.9, F + 5, F + 5.6, -9.8, 21, rgb(60, 120, 200), M.SmoothPlastic, true)
	bx(t, "Stripe", -220.3, -220.2, F + 5, F + 5.6, -9.8, 21, rgb(220, 110, 160), M.SmoothPlastic, true)
	bx(t, "Stripe", -206.1, -206, F + 5, F + 5.6, -9.8, 21, rgb(70, 170, 100), M.SmoothPlastic, true)
	-- door plaques (corridor side)
	for _, p in { { -256, "MEN", rgb(60, 120, 200) }, { -236, "WOMEN", rgb(220, 110, 160) }, { -210.5, "ACCESSIBLE", rgb(70, 170, 100) } } do
		local pl = bx(t, "Plaque", p[1] - 1.6, p[1] + 1.6, F + 6, F + 7.4, -10.3, -10.2, p[3], M.SmoothPlastic, true)
		H.sign(pl, NL.Front, p[2], H.WHITE, Enum.Font.GothamBold)
	end
	local hang = bx(t, "CorridorSign", -258, -244, F + 10, F + 11.4, -13.1, -12.9, rgb(40, 110, 190), M.SmoothPlastic, true)
	H.sign(hang, NL.Front, "MEN · WOMEN · ACCESSIBLE", H.WHITE, Enum.Font.GothamBold)
	H.sign(hang, NL.Back, "MEN · WOMEN · ACCESSIBLE", H.WHITE, Enum.Font.GothamBold)
	-- corridor: water fountain, wet floor sign, mop bucket
	bx(t, "WaterFountain", -224, -222, F + 2.6, F + 3.4, -15.9, -14.6, H.METAL, M.Metal)
	bx(t, "FountainBowl", -223.6, -222.4, F + 3.4, F + 3.5, -15.6, -14.9, rgb(180, 210, 230), M.Metal, true)
	local wet = mk(t, "WetFloorSign", V(1.6, 2.4, 0.15), CFrame.new(-215, F + 1.2, -13.5) * CFrame.Angles(math.rad(12), math.rad(30), 0), rgb(250, 210, 40), M.SmoothPlastic, true)
	H.sign(wet, NL.Front, "CAUTION\nWET FLOOR", rgb(30, 30, 30), Enum.Font.GothamBold)
	H.cyl(t, "MopBucket", -208.5, F, -14, 1.6, 1.4, rgb(250, 210, 40), M.SmoothPlastic, true)
	bx(t, "Mop", -208.6, -208.4, F + 1, F + 6, -14.1, -13.9, rgb(150, 110, 70), M.Wood, true)

	-- helpers
	local function sinkRow(xWall, side, z0, z1, n)
		-- side = -1: sinks on the west face of the wall at xWall; +1: east face
		local xa, xb = xWall + side * 0.2, xWall + side * 2.6
		bx(t, "SinkCounter", xa, xb, F + 3, F + 3.4, z0, z1, rgb(60, 62, 70), M.Marble)
		local mir = bx(t, "Mirror", xWall + side * 0.2, xWall + side * 0.32, F + 5, F + 8.5, z0, z1, rgb(215, 225, 232), M.SmoothPlastic, true)
		mir.Reflectance = 0.45
		for k = 1, n do
			local z = z0 + (z1 - z0) * (k - 0.5) / n
			bx(t, "Basin", xWall + side * 0.8, xWall + side * 2.2, F + 3.4, F + 3.7, z - 0.7, z + 0.7, H.WHITE, M.SmoothPlastic, true)
			local tap = bx(t, "Tap", xWall + side * 0.3, xWall + side * 0.9, F + 3.7, F + 4.5, z - 0.15, z + 0.15, H.METAL, M.Metal, true)
			H.tag(tap, "BBTap")
			bx(t, "Soap", xWall + side * 0.2, xWall + side * 0.5, F + 4.8, F + 5.6, z + 0.6, z + 1, H.WHITE, M.SmoothPlastic, true)
		end
	end
	local function dryers(xWall, side, zs)
		for _, z in zs do
			local d = bx(t, "HandDryer", xWall + side * 0.2, xWall + side * 0.9, F + 4.4, F + 5.8, z - 0.6, z + 0.6, rgb(225, 228, 232), M.Metal)
			H.tag(d, "BBDryer")
		end
	end
	local function toilet(m, cx, cz, axis, backSign)
		-- axis "z": toilet against a wall at z (back toward +z if backSign 1); "x": against a wall at x
		if axis == "z" then
			local bz = cz
			bx(m, "Toilet", cx - 0.7, cx + 0.7, F, F + 1.5, bz - backSign * 3, bz - backSign * 1, H.WHITE)
			bx(m, "Seat", cx - 0.75, cx + 0.75, F + 1.5, F + 1.62, bz - backSign * 3.05, bz - backSign * 1, H.WHITE, M.SmoothPlastic, true)
			bx(m, "Cistern", cx - 1, cx + 1, F + 1.5, F + 3.5, bz - backSign * 0.9, bz - backSign * 0.1, H.WHITE)
			local fl = bx(m, "Flush", cx - 0.3, cx + 0.3, F + 3.5, F + 3.65, bz - backSign * 0.6, bz - backSign * 0.4, H.METAL, M.Metal, true)
			H.tag(fl, "BBFlush")
		else
			local bxw = cx
			bx(m, "Toilet", bxw - backSign * 3, bxw - backSign * 1, F, F + 1.5, cz - 0.7, cz + 0.7, H.WHITE)
			bx(m, "Seat", bxw - backSign * 3.05, bxw - backSign * 1, F + 1.5, F + 1.62, cz - 0.75, cz + 0.75, H.WHITE, M.SmoothPlastic, true)
			bx(m, "Cistern", bxw - backSign * 0.9, bxw - backSign * 0.1, F + 1.5, F + 3.5, cz - 1, cz + 1, H.WHITE)
			local fl = bx(m, "Flush", bxw - backSign * 0.6, bxw - backSign * 0.4, F + 3.5, F + 3.65, cz - 0.3, cz + 0.3, H.METAL, M.Metal, true)
			H.tag(fl, "BBFlush")
		end
	end
	-- a row of cubicles with doors on the plane z = fz (outside toward -z), toilets against z = backZ
	local function cubiclesS(x0, x1, n, fz, backZ, col)
		local w = (x1 - x0) / n
		for i = 0, n - 1 do
			local a, b = x0 + i * w, x0 + (i + 1) * w
			local cx = (a + b) / 2
			local m = H.model(t, "Cubicle")
			if i > 0 then bx(m, "CubicleWall", a - 0.1, a + 0.1, F + 0.6, F + 7.5, fz, backZ, col) end
			local d0, d1 = cx - math.min(1.7, w / 2 - 0.4), cx + math.min(1.7, w / 2 - 0.4)
			bx(m, "Panel", a, d0, F + 0.6, F + 7.5, fz - 0.1, fz + 0.1, col)
			bx(m, "Panel", d1, b, F + 0.6, F + 7.5, fz - 0.1, fz + 0.1, col)
			local door = bx(m, "Door", d0 + 0.05, d1 - 0.05, F + 0.6, F + 7.5, fz - 0.08, fz + 0.08, col:Lerp(Color3.new(1, 1, 1), 0.15))
			H.tag(door, "BBCubicle", { Hinge = V(d0, F + 4, fz), OpenAngle = -90 })
			bx(m, "LockLight", d1 + 0.1, d1 + 0.5, F + 6.6, F + 7, fz - 0.2, fz - 0.08, rgb(80, 200, 90), M.Neon, true)
			local lock = bx(m, "Lock", d1 + 0.05, math.min(b - 0.1, d1 + 0.45), F + 4, F + 4.5, fz + 0.1, fz + 0.3, H.METAL, M.Metal, true)
			lock.CanQuery = true
			toilet(m, cx, backZ, "z", 1)
			m:SetAttribute("Centre", V(cx, F + 3, (fz + backZ) / 2))
		end
	end
	-- a column of cubicles with doors on the plane x = fx (outside toward -x), toilets against x = backX
	local function cubiclesE(z0, z1, n, fx, backX, col)
		local w = (z1 - z0) / n
		for i = 0, n - 1 do
			local a, b = z0 + i * w, z0 + (i + 1) * w
			local cz = (a + b) / 2
			local m = H.model(t, "Cubicle")
			bx(m, "CubicleWall", fx, backX, F + 0.6, F + 7.5, a - 0.1, a + 0.1, col)
			local d0, d1 = cz - 1.7, cz + 1.7
			bx(m, "Panel", fx - 0.1, fx + 0.1, F + 0.6, F + 7.5, a, d0, col)
			bx(m, "Panel", fx - 0.1, fx + 0.1, F + 0.6, F + 7.5, d1, b, col)
			local door = bx(m, "Door", fx - 0.08, fx + 0.08, F + 0.6, F + 7.5, d0 + 0.05, d1 - 0.05, col:Lerp(Color3.new(1, 1, 1), 0.15))
			H.tag(door, "BBCubicle", { Hinge = V(fx, F + 4, d0), OpenAngle = 90 })
			bx(m, "LockLight", fx - 0.2, fx - 0.08, F + 6.6, F + 7, d1 + 0.1, d1 + 0.5, rgb(80, 200, 90), M.Neon, true)
			local lock = bx(m, "Lock", fx + 0.1, fx + 0.3, F + 4, F + 4.5, d1 + 0.05, math.min(b - 0.1, d1 + 0.45), H.METAL, M.Metal, true)
			lock.CanQuery = true
			toilet(m, backX, cz, "x", 1)
			m:SetAttribute("Centre", V((fx + backX) / 2, F + 3, cz))
		end
	end

	---- MEN (x -261..-240)
	for i, z in { -2, 1.5, 5 } do
		bx(t, "Urinal", -261, -259.8, F + 1.6, F + 4.2, z - 0.8, z + 0.8, H.WHITE)
	end
	for _, z in { -3.75, -0.25, 3.25, 6.75 } do bx(t, "UrinalDivider", -261, -259, F + 1.5, F + 6, z - 0.08, z + 0.08, rgb(190, 195, 205), M.SmoothPlastic, true) end
	sinkRow(-240, -1, -6.8, 3.8, 3)
	dryers(-240, -1, { 6.5, 8.7 })
	H.cyl(t, "Bin", -242.4, F, 11, 1.4, 2.2, rgb(150, 150, 155), M.Metal)
	cubiclesS(-261, -240.2, 4, 15, 21, PANEL)
	---- WOMEN (x -240..-220)
	sinkRow(-240, 1, -6.8, 3.8, 3)
	dryers(-240, 1, { 6.5, 8.7 })
	H.cyl(t, "Bin", -237.6, F, 11, 1.4, 2.2, rgb(150, 150, 155), M.Metal)
	cubiclesS(-239.8, -226, 3, 15, 21, PANEL_W)
	cubiclesE(3, 21, 3, -226, -220.2, PANEL_W)
	bx(t, "BabyChange", -224.6, -221, F + 3, F + 3.3, -9.8, -7.4, rgb(240, 200, 120))
	bx(t, "BabyChangeBack", -224.6, -221, F + 3.3, F + 4.8, -9.8, -9.6, rgb(240, 200, 120), M.SmoothPlastic, true)
	---- ACCESSIBLE (x -220..-206): sliding door, grab rails, low sink, baby table, help cord
	local acc = H.model(t, "Cubicle")
	acc.Name = "AccessibleToilet"
	local ad = bx(acc, "Door", -217, -212, F, F + 8, -10.45, -10.25, rgb(120, 190, 140))
	H.tag(ad, "BBCubicle", { Slide = V(-5, 0, 0) })
	bx(acc, "LockLight", -212, -211.6, F + 8.3, F + 8.7, -10.5, -10.35, rgb(80, 200, 90), M.Neon, true)
	local al = bx(acc, "Lock", -211.8, -211.4, F + 4, F + 4.5, -9.8, -9.6, H.METAL, M.Metal, true)
	al.CanQuery = true
	toilet(acc, -213, 21, "z", 1)
	acc:SetAttribute("Centre", V(-213, F + 3, 6))
	for _, x in { -215.5, -210.5 } do bx(acc, "GrabRail", x - 0.15, x + 0.15, F + 2.8, F + 3.1, 16, 20.6, H.METAL, M.Metal, true) end
	bx(acc, "SinkCounter", -208.4, -206.1, F + 2.6, F + 2.9, 6.5, 9.5, rgb(60, 62, 70), M.Marble)
	bx(acc, "Basin", -207.8, -206.6, F + 2.9, F + 3.2, 7.3, 8.7, H.WHITE, M.SmoothPlastic, true)
	local atap = bx(acc, "Tap", -206.6, -206.2, F + 3.2, F + 4, 7.85, 8.15, H.METAL, M.Metal, true)
	H.tag(atap, "BBTap")
	local am = bx(acc, "Mirror", -206.15, -206.05, F + 3.6, F + 7.2, 6.5, 9.5, rgb(215, 225, 232), M.SmoothPlastic, true)
	am.Reflectance = 0.45
	bx(acc, "ChangeTable", -219.8, -217.2, F + 3, F + 3.3, 0, 6, rgb(240, 200, 120))
	bx(acc, "ChangeTableBack", -219.8, -219.6, F + 3.3, F + 5, 0, 6, rgb(240, 200, 120), M.SmoothPlastic, true)
	bx(acc, "HelpCord", -206.6, -206.5, F + 1.2, F + 8, 14, 14.1, rgb(220, 40, 40), M.SmoothPlastic, true)
	bx(acc, "HelpCordHandle", -206.7, -206.4, F + 1, F + 1.5, 13.8, 14.3, rgb(220, 40, 40), M.SmoothPlastic, true)
	local hc = bx(acc, "HelpSign", -206.15, -206.05, F + 8.5, F + 9.5, 12.8, 15.3, rgb(220, 40, 40), M.SmoothPlastic, true)
	H.sign(hc, NL.Left, "PULL FOR HELP", H.WHITE, Enum.Font.GothamBold)
	-- lights
	H.lights(t, -255, -215, -13, 17, C, 20, 10, 2)
	return t
end

---------------------------------------------------------------- floor 2: shops
function R.floor2(H, root)
	local V, rgb, M, bx, mk = H.V, H.rgb, H.M, H.bx, H.mk
	local F, C = H.FL[2], H.CEIL[2]
	local NL = Enum.NormalId
	local f = H.section(root, "Floor2")
	-- shop fronts on the mall street (z -58..-40)
	local north = { { -424, -384, "CLOTHES", rgb(120, 90, 170) }, { -384, -344, "SHOES & SPORTS", rgb(40, 120, 200) }, { -344, -300, "PET SHOP", rgb(60, 160, 110) } }
	local south = { { -424, -384, "TOYS & GAMES", rgb(230, 120, 40) }, { -384, -344, "BOOKS & GIFTS", rgb(150, 100, 60) }, { -344, -300, "BEAUTY & HAIR", rgb(210, 90, 150) } }
	for _, s in north do local c = (s[1] + s[2]) / 2; H.shopfront(f, "x", -58, s[1], s[2], F, c - 3, c + 3, s[3], NL.Back, s[4]); H.slidePair(f, "x", -58, c - 3, c + 3, F, 9) end
	for _, s in south do local c = (s[1] + s[2]) / 2; H.shopfront(f, "x", -40, s[1], s[2], F, c - 3, c + 3, s[3], NL.Front, s[4]); H.slidePair(f, "x", -40, c - 3, c + 3, F, 9) end
	for _, x in { -384, -344 } do
		bx(f, "ShopWall", x - 0.3, x + 0.3, F, C, -123, -58.3, H.WALL_IN)
		bx(f, "ShopWall", x - 0.3, x + 0.3, F, C, -39.7, 21, H.WALL_IN)
	end
	-- shops' walls to the atrium walkway, with windows
	H.facade(f, "z", -300.3, -299.7, -123, -58.3, F, C, { { -116, -64, F + 2, F + 9 } }, H.WALL_IN)
	H.facade(f, "z", -300.3, -299.7, -39.7, 21, F, C, { { -34, 15, F + 2, F + 9 } }, H.WALL_IN)
	-- mall street
	bx(f, "StreetFloor", -424, -300, F, F + 0.04, -57.7, -40.3, rgb(214, 206, 190), M.Marble, true)
	for _, x in { -405, -365, -325 } do
		bx(f, "Bench", x - 4, x + 4, F, F + 1.8, -50, -48, H.WOOD, M.Wood)
	end
	for _, x in { -415, -385, -345, -310 } do
		H.cyl(f, "Planter", x, F, -49, 3, 2.2, rgb(90, 92, 98), M.Concrete)
		H.ball(f, "Plant", V(x, F + 3.6, -49), 3.4, rgb(70, 140, 70), M.Grass)
	end
	-- CLOTHES (x -424..-384, north)
	local cl = { rgb(200, 60, 60), rgb(60, 100, 180), rgb(240, 240, 235), rgb(40, 40, 45), rgb(230, 180, 60), rgb(90, 160, 90) }
	for i, z in { -104, -91, -78 } do
		bx(f, "Rail", -418, -392, F + 6, F + 6.3, z - 0.15, z + 0.15, H.METAL, M.Metal)
		for _, x in { -418, -392 } do bx(f, "RailPost", x - 0.15, x + 0.15, F, F + 6, z - 0.15, z + 0.15, H.METAL, M.Metal) end
		for k = 0, 2 do bx(f, "Clothes", -417 + k * 8.2, -409.4 + k * 8.2, F + 2.6, F + 6, z - 0.6, z + 0.6, cl[(i + k) % #cl + 1], M.Fabric, true) end
	end
	for _, x in { -410, -398 } do
		H.cyl(f, "MannequinBase", x, F, -64, 1.6, 0.3, H.DARK)
		bx(f, "Mannequin", x - 0.8, x + 0.8, F + 0.3, F + 5, -64.5, -63.5, rgb(240, 240, 240))
		H.ball(f, "MannequinHead", V(x, F + 5.6, -64), 1.1, rgb(240, 240, 240))
	end
	bx(f, "FittingWall", -415.1, -414.9, F, F + 8, -123, -115, H.WALL_IN)
	bx(f, "FittingWall", -408.2, -408, F, F + 8, -123, -115, H.WALL_IN)
	bx(f, "Curtain", -422.5, -415.5, F + 0.6, F + 8, -115.1, -114.9, rgb(160, 50, 60), M.Fabric).CanCollide = false
	bx(f, "Curtain", -414.5, -408.5, F + 0.6, F + 8, -115.1, -114.9, rgb(160, 50, 60), M.Fabric).CanCollide = false
	local fit = bx(f, "FittingSign", -422, -409, F + 8.4, F + 9.6, -115, -114.8, rgb(120, 90, 170), M.SmoothPlastic, true)
	H.sign(fit, NL.Back, "FITTING ROOMS", H.WHITE, Enum.Font.GothamBold)
	local c1 = bx(f, "Counter", -396, -386, F, F + 3.6, -118, -114, H.WOOD, M.Wood)
	H.interact(c1, "Shop", "Clothes Shop")
	-- SHOES & SPORTS (x -384..-344, north)
	bx(f, "ShoeWall", -381, -347, F, F + 9, -123, -122.4, H.WHITE)
	for lvl = 0, 2 do bx(f, "Shoes", -380.5, -347.5, F + 1.5 + lvl * 2.6, F + 2.5 + lvl * 2.6, -122.4, -121.4, PRODUCT[lvl + 1][2], M.SmoothPlastic, true) end
	for _, x in { -376, -368 } do
		bx(f, "BikeFrame", x - 0.15, x + 0.15, F + 1.4, F + 2.4, -76.6, -73.4, rgb(200, 40, 40), M.Metal)
		for _, z in { -76.8, -73.2 } do
			local w = mk(f, "Wheel", V(0.3, 2.6, 2.6), V(x, F + 1.3, z), rgb(30, 30, 30), M.Rubber)
			w.Shape = Enum.PartType.Cylinder
		end
	end
	bx(f, "BallTable", -362, -354, F, F + 2, -95, -89, H.WOOD, M.Wood)
	for k, c in { rgb(240, 120, 30), rgb(250, 250, 250), rgb(60, 120, 220) } do H.ball(f, "Ball", V(-360 + (k - 1) * 2.2, F + 2.8, -92), 1.6, c) end
	bx(f, "Treadmill", -372, -368, F, F + 0.8, -110, -104, H.DARK)
	bx(f, "TreadBelt", -371.6, -368.4, F + 0.8, F + 0.9, -109.6, -104.4, rgb(30, 30, 32), M.Rubber, true)
	bx(f, "TreadConsole", -372, -368, F + 0.8, F + 4.4, -110.3, -110, H.DARK)
	local c2 = bx(f, "Counter", -354, -346, F, F + 3.6, -118, -114, rgb(40, 120, 200))
	H.interact(c2, "Shop", "Sports Shop")
	-- PET SHOP (x -344..-300, north)
	for i = 0, 2 do
		local x0 = -340 + i * 12.5
		bx(f, "TankStand", x0, x0 + 10, F, F + 3, -122.6, -118.6, H.DARK)
		local water = bx(f, "FishTank", x0 + 0.3, x0 + 9.7, F + 3, F + 7, -122.3, -118.9, rgb(80, 160, 220), M.Glass)
		water.Transparency = 0.4
		bx(f, "Fish", x0 + 3, x0 + 3.8, F + 5, F + 5.5, -120.8, -120.5, rgb(250, 140, 30), M.Neon, true)
		bx(f, "Fish", x0 + 6, x0 + 6.8, F + 4.2, F + 4.7, -120.4, -120.1, rgb(250, 220, 60), M.Neon, true)
	end
	H.cyl(f, "PetBed", -330, F, -80, 3.6, 0.7, rgb(170, 60, 60), M.Fabric)
	H.cyl(f, "PetBed", -322, F, -80, 3.6, 0.7, rgb(60, 110, 170), M.Fabric)
	bx(f, "PetFood", -343.7, -342, F, F + 7, -110, -90, H.WOOD, M.Wood)
	bx(f, "PetFoodBags", -342.1, -341.8, F + 1, F + 6, -109.5, -90.5, rgb(200, 150, 70), M.SmoothPlastic, true)
	local c3 = bx(f, "Counter", -312, -304, F, F + 3.6, -118, -114, rgb(60, 160, 110))
	H.interact(c3, "Shop", "Pet Shop")
	-- TOYS & GAMES (x -424..-384, south)
	for _, x in { -423.5, -387.2 } do
		bx(f, "ToyShelf", x, x + 2.7, F, F + 7, -30, 10, H.WOOD, M.Wood)
		for lvl = 0, 2 do bx(f, "Toys", x + 0.2, x + 2.5, F + 1 + lvl * 2.2, F + 2.5 + lvl * 2.2, -29.5, 9.5, PRODUCT[(lvl + 2) % 5 + 1][1], M.SmoothPlastic, true) end
	end
	bx(f, "TrainTable", -412, -396, F, F + 2.6, -20, -6, rgb(90, 150, 90))
	bx(f, "Track", -410, -398, F + 2.6, F + 2.7, -18, -8, H.DARK, M.SmoothPlastic, true)
	bx(f, "TrackInside", -408.8, -399.2, F + 2.6, F + 2.75, -16.8, -9.2, rgb(110, 170, 100), M.Grass, true)
	for k, c in { rgb(200, 40, 40), rgb(40, 90, 200), rgb(250, 200, 50) } do bx(f, "Train", -409.8, -408.4, F + 2.7, F + 3.6, -16 + k * 1.8, -14.6 + k * 1.8, c, M.SmoothPlastic, true) end
	for k = 0, 2 do H.ball(f, "Teddy", V(-395 + k * 1.6, F + 1 + (k == 1 and 1 or 0), 10), 2, rgb(160, 110, 70), M.Fabric) end
	local c4 = bx(f, "Counter", -396, -386, F, F + 3.6, 13, 17, rgb(230, 120, 40))
	H.interact(c4, "Shop", "Toy Shop")
	-- BOOKS & GIFTS (x -384..-344, south)
	for _, p in { { -383.5, -30, -10 }, { -383.5, -6, 14 }, { -347, -30, -10 }, { -347, -6, 14 } } do
		bx(f, "Bookshelf", p[1], p[1] + 2.5, F, F + 8, p[2], p[3], rgb(120, 80, 50), M.Wood)
		for lvl = 0, 2 do bx(f, "Books", p[1] + 0.2, p[1] + 2.3, F + 1 + lvl * 2.4, F + 2.9 + lvl * 2.4, p[2] + 0.4, p[3] - 0.4, PRODUCT[(lvl + 3) % 5 + 1][lvl + 1], M.SmoothPlastic, true) end
	end
	bx(f, "Sofa", -370, -358, F, F + 1.6, -5, -1, rgb(170, 60, 60), M.Fabric)
	bx(f, "SofaBack", -370, -358, F + 1.6, F + 3.6, -1, 0, rgb(170, 60, 60), M.Fabric)
	for _, x in { -370, -358.6 } do bx(f, "SofaArm", x, x + 0.6, F + 1.6, F + 2.6, -5, -1, rgb(170, 60, 60), M.Fabric) end
	H.cyl(f, "CardStand", -364, F, -24, 1.6, 6, rgb(240, 240, 240))
	local c5 = bx(f, "Counter", -366, -356, F, F + 3.6, 13, 17, rgb(150, 100, 60), M.Wood)
	H.interact(c5, "Shop", "Books & Gifts")
	-- BEAUTY & HAIR (x -344..-300, south)
	for _, z in { -24, -10 } do
		local mir = bx(f, "Mirror", -343.7, -343.5, F + 2.5, F + 8, z - 3, z + 3, rgb(215, 225, 232), M.SmoothPlastic, true)
		mir.Reflectance = 0.45
		H.cyl(f, "ChairBase", -339, F, z, 1.4, 1.6, H.DARK, M.Metal)
		bx(f, "ChairSeat", -340.2, -337.8, F + 1.6, F + 2.4, z - 1.2, z + 1.2, rgb(40, 40, 44), M.Fabric)
		bx(f, "ChairBack", -337.8, -337.4, F + 2.4, F + 5, z - 1.2, z + 1.2, rgb(40, 40, 44), M.Fabric)
	end
	bx(f, "PerfumeShelf", -336, -306, F, F + 3.2, 18.5, 21, H.WHITE)
	for k = 0, 5 do bx(f, "Perfume", -333 + k * 4.6, -332 + k * 4.6, F + 3.2, F + 4.4, 19.4, 20.2, PRODUCT[3][k % 3 + 1], M.Glass, true).Transparency = 0.2 end
	local c6 = bx(f, "Counter", -316, -306, F, F + 3.6, -30, -26, rgb(210, 90, 150))
	H.interact(c6, "Shop", "Beauty & Hair")
	---- east side: tech store, café, candy shop
	H.shopfront(f, "z", -261.5, -123, -61, F, -95, -89, "TECH STORE", NL.Left, rgb(40, 40, 50))
	H.slidePair(f, "z", -261.5, -95, -89, F, 9)
	bx(f, "Wall", -261.2, -206, F, C, -61, -60, H.WALL_IN)
	bx(f, "Wall", -261.2, -206, F, C, -18, -17, H.WALL_IN)
	bx(f, "Wall", -261.2, -206, F, C, 3, 4, H.WALL_IN)
	H.shopfront(f, "z", -261.5, -17, 3, F, -12, -4, "CAFÉ", NL.Left, rgb(120, 80, 50))
	H.shopfront(f, "z", -261.5, 4, 21, F, 9, 15, "CANDY SHOP", NL.Left, rgb(230, 90, 160))
	H.slidePair(f, "z", -261.5, -12, -4, F, 9)
	H.slidePair(f, "z", -261.5, 9, 15, F, 9)
	-- tech
	bx(f, "TVWall", -206.8, -206, F + 2, F + 10, -112, -84, H.DARK)
	for r = 0, 1 do
		for k = 0, 2 do
			bx(f, "Screen", -207, -206.8, F + 2.6 + r * 3.8, F + 5.8 + r * 3.8, -111 + k * 9, -103.5 + k * 9, ({ rgb(60, 140, 230), rgb(90, 200, 120), rgb(230, 120, 60) })[(r + k) % 3 + 1], M.Neon, true)
		end
	end
	for _, z in { -112, -100, -88 } do
		bx(f, "Table", -246, -236, F, F + 3.2, z - 2, z + 2, rgb(235, 235, 235))
		for k = 0, 1 do
			bx(f, "Laptop", -244 + k * 5, -241 + k * 5, F + 3.2, F + 3.35, z - 1, z + 1, rgb(60, 62, 70), M.Metal, true)
			bx(f, "LaptopScreen", -244 + k * 5, -241 + k * 5, F + 3.35, F + 5.3, z + 1, z + 1.12, rgb(70, 150, 230), M.Neon, true)
		end
	end
	bx(f, "ConsoleShelf", -250, -230, F, F + 6, -123, -121.5, H.WOOD, M.Wood)
	for k = 0, 2 do bx(f, "Console", -248 + k * 6, -244 + k * 6, F + 3, F + 4, -122.8, -121.6, rgb(30, 30, 34), M.SmoothPlastic, true) end
	local c7 = bx(f, "Counter", -216, -212, F, F + 3.6, -75, -65, rgb(40, 40, 50))
	H.interact(c7, "Shop", "Tech Store")
	-- café
	bx(f, "CafeCounter", -214, -211, F, F + 3.6, -14, 0, H.WOOD, M.Wood)
	local cc = bx(f, "CafeCounterTop", -214.2, -210.8, F + 3.6, F + 3.9, -14.2, 0.2, rgb(235, 235, 230), M.Marble)
	H.interact(cc, "Shop", "Mall Café")
	bx(f, "BackCounter", -208, -206, F, F + 3.6, -14, 0, H.METAL, M.Metal)
	bx(f, "CoffeeMachine", -207.8, -206.2, F + 3.6, F + 6, -9, -6, rgb(60, 60, 64), M.Metal)
	bx(f, "CakeGlass", -213.8, -211.2, F + 3.9, F + 5.6, -3, 0, rgb(200, 225, 240), M.Glass).Transparency = 0.5
	local menu = bx(f, "Menu", -206.2, -206, F + 6.5, F + 10, -13, -1, rgb(30, 30, 34), M.SmoothPlastic, true)
	H.sign(menu, NL.Left, "COFFEE · TEA · CAKE", H.WHITE, Enum.Font.GothamBold)
	H.staff(f, V(-209.5, F + 3.2, -8), V(-220, F + 3.2, -8), "Barista", "MallBarista")
	for _, p in { { -248, -12 }, { -248, -2 }, { -234, -7 } } do
		H.cyl(f, "TableTop", p[1], F + 2.6, p[2], 3.2, 0.25, rgb(235, 235, 230), M.Marble)
		H.cyl(f, "TableLeg", p[1], F, p[2], 0.5, 2.6, H.DARK, M.Metal)
		for _, s in { -1, 1 } do bx(f, "Chair", p[1] + s * 2.6 - 0.8, p[1] + s * 2.6 + 0.8, F, F + 1.8, p[2] - 0.8, p[2] + 0.8, rgb(120, 80, 50), M.Wood) end
	end
	-- candy shop
	bx(f, "JarShelf", -207.5, -206, F, F + 8, 6, 19, H.WOOD, M.Wood)
	for lvl = 0, 2 do bx(f, "Jars", -207.7, -207.4, F + 1.2 + lvl * 2.4, F + 2.8 + lvl * 2.4, 6.5, 18.5, PRODUCT[3][lvl + 1], M.Glass, true).Transparency = 0.2 end
	bx(f, "PickMix", -236, -226, F, F + 3, 8, 16, H.WHITE)
	for r = 0, 1 do
		for k = 0, 2 do
			bx(f, "Sweets", -235.6 + k * 3.2, -233 + k * 3.2, F + 3, F + 3.4, 8.4 + r * 3.8, 11.6 + r * 3.8, ({ rgb(240, 80, 120), rgb(250, 200, 50), rgb(90, 200, 120), rgb(120, 90, 220), rgb(250, 140, 40), rgb(80, 180, 240) })[r * 3 + k + 1], M.SmoothPlastic, true)
		end
	end
	local c8 = bx(f, "Counter", -216, -212, F, F + 3.6, 6, 12, rgb(230, 90, 160))
	H.interact(c8, "Shop", "Candy Shop")
	-- lights
	H.lights(f, -414, -310, -116, 14, C, 26, 21, 4)
	H.lights(f, -246, -220, -114, 14, C, 26, 21, 3)
	return f
end

---------------------------------------------------------------- floor 3: food court, arcade, play area
function R.floor3(H, root)
	local V, rgb, M, bx, mk = H.V, H.rgb, H.M, H.bx, H.mk
	local F, C = H.FL[3], H.CEIL[3]
	local NL = Enum.NormalId
	local f = H.section(root, "Floor3")
	local counters = {
		{ "NOODLE BAR", "Noodle Bar", rgb(220, 90, 40), "Noodle soup  $5\nFried noodles  $5" },
		{ "BURGER STOP", "Burger Stop", rgb(200, 50, 50), "Burger meal  $6\nCheeseburger  $6" },
		{ "PIZZA CORNER", "Pizza Corner", rgb(230, 140, 40), "Pizza slice  $4\nGarlic bread  $4" },
		{ "CHICKEN RICE", "Chicken Rice", rgb(220, 170, 40), "Chicken rice  $5\nRoast chicken  $5" },
		{ "ICE CREAM", "Ice Cream Bar", rgb(120, 170, 230), "Two scoops  $3\nSundae  $3" },
		{ "DRINKS", "Drinks Bar", rgb(60, 170, 140), "Juice  $2\nMilkshake  $2" },
	}
	for i, c in counters do
		local a = -423 + (i - 1) * 19.5
		local x0, x1 = a + 1, a + 18.5
		local cm = H.model(f, "FoodCounter")
		local front = bx(cm, "Counter", x0, x1, F, F + 3.6, -114, -112, c[3])
		bx(cm, "CounterTop", x0 - 0.2, x1 + 0.2, F + 3.6, F + 3.9, -114.3, -111.7, rgb(235, 235, 230), M.Marble)
		bx(cm, "Kitchen", x0, x1, F, F + 3.6, -123, -120, H.METAL, M.Metal)
		if i < 6 then bx(cm, "Divider", x1 + 0.3, x1 + 0.7, F, F + 9, -123, -112, H.WALL_IN) end
		local menu = bx(cm, "Menu", x0 + 2, x1 - 2, F + 5, F + 8.5, -123, -122.8, rgb(30, 30, 34), M.SmoothPlastic, true)
		H.sign(menu, NL.Back, c[4], H.WHITE, Enum.Font.GothamBold)
		local nm = bx(cm, "NameSign", x0 + 1, x1 - 1, F + 9.4, F + 11.4, -112.3, -112.1, c[3], M.SmoothPlastic, true)
		H.sign(nm, NL.Back, c[1], H.WHITE)
		for _, x in { x0 + 2, x1 - 2 } do bx(cm, "SignRod", x - 0.05, x + 0.05, F + 11.4, C, -112.25, -112.15, rgb(60, 60, 64), M.Metal, true) end
		H.interact(front, "Shop", c[2])
		H.staff(cm, V((x0 + x1) / 2, F + 3.2, -116.5), V((x0 + x1) / 2, F + 3.2, -105), i == 2 and "BurgerCrew" or "Chef", c[2] .. " cook")
	end
	-- seating: 20 tables with benches, a window bar along the south wall
	for _, cx in { -410, -388, -366, -344, -322 } do
		for _, cz in { -96, -76, -56, -36, -16 } do
			H.cyl(f, "TableTop", cx, F + 2.5, cz, 4.2, 0.3, rgb(240, 238, 232), M.SmoothPlastic)
			H.cyl(f, "TableLeg", cx, F, cz, 0.6, 2.5, H.DARK, M.Metal)
			for _, s in { -1, 1 } do bx(f, "Bench", cx - 2, cx + 2, F, F + 1.6, cz + s * 3.6 - 0.6, cz + s * 3.6 + 0.6, rgb(200, 120, 50), M.Wood) end
		end
	end
	bx(f, "WindowBar", -420, -304, F + 3.2, F + 3.5, 18, 20.6, H.WOOD, M.Wood)
	for k = 0, 9 do H.cyl(f, "Stool", -414 + k * 12, F, 16.6, 1.4, 2.4, rgb(60, 62, 70), M.Metal) end
	for _, p in { { -420, -20 }, { -305, -20 }, { -420, -104 }, { -305, -104 } } do
		H.cyl(f, "Planter", p[1], F, p[2], 3, 2.2, rgb(90, 92, 98), M.Concrete)
		H.ball(f, "Plant", V(p[1], F + 3.6, p[2]), 3.4, rgb(70, 140, 70), M.Grass)
	end
	local fc = bx(f, "FoodCourtSign", -390, -334, F + 12, F + 14, -60.1, -59.9, rgb(220, 90, 40), M.SmoothPlastic, true)
	H.sign(fc, NL.Back, "FOOD COURT", H.WHITE)
	H.sign(fc, NL.Front, "FOOD COURT", H.WHITE)
	---- arcade (x -261..-206, z -123..-61)
	H.facade(f, "z", -261.8, -261.2, -123, -61, F, C, { { -112, -96, F + 1, F + 10 }, { -88, -72, F + 1, F + 10 }, { -96, -88, F, F + 9, open = true } }, H.WALL_IN)
	H.slidePair(f, "z", -261.5, -96, -88, F, 9)
	local as = bx(f, "ArcadeSign", -262.3, -261.8, F + 10.6, F + 13.4, -110, -74, rgb(140, 70, 220), M.Neon, true)
	H.sign(as, NL.Left, "ARCADE", H.WHITE)
	bx(f, "Wall", -261.2, -206, F, C, -61, -60, H.WALL_IN)
	bx(f, "ArcadeCarpet", -261.2, -206, F, F + 0.04, -123, -61, rgb(40, 30, 70), M.Fabric, true)
	local scr = { rgb(60, 140, 230), rgb(230, 80, 120), rgb(90, 220, 120), rgb(250, 200, 60), rgb(160, 90, 240) }
	for i = 0, 4 do
		local x = -255 + i * 8
		local cab = bx(f, "Cabinet", x - 1.6, x + 1.6, F, F + 6.4, -123, -120.4, rgb(50, 35, 110))
		bx(f, "CabinetScreen", x - 1.2, x + 1.2, F + 3.4, F + 5.4, -120.5, -120.3, scr[i + 1], M.Neon, true)
		if i % 2 == 0 then H.interact(cab, "Shop", "Arcade") end
	end
	for _, z in { -112, -100 } do
		bx(f, "RaceSeat", -214, -210, F, F + 2.4, z - 1.6, z + 1.6, rgb(200, 40, 40))
		local rs = bx(f, "RaceScreen", -207.6, -206.4, F + 2, F + 6.4, z - 2.4, z + 2.4, rgb(30, 30, 34))
		bx(f, "RaceDisplay", -207.7, -207.6, F + 2.6, F + 5.8, z - 2, z + 2, rgb(60, 200, 230), M.Neon, true)
		H.interact(rs, "Shop", "Arcade")
	end
	for _, z in { -88, -80 } do
		bx(f, "ClawBase", -212, -207, F, F + 3, z - 2.4, z + 2.4, rgb(230, 80, 140))
		bx(f, "ClawGlass", -212, -207, F + 3, F + 7, z - 2.4, z + 2.4, rgb(200, 225, 240), M.Glass).Transparency = 0.6
		bx(f, "ClawTop", -212, -207, F + 7, F + 8, z - 2.4, z + 2.4, rgb(230, 80, 140))
		for k = 0, 2 do H.ball(f, "Prize", V(-210.5 + k * 1.2, F + 3.6, z), 1.1, scr[k + 2]) end
	end
	bx(f, "AirHockey", -240, -228, F, F + 3, -94, -86, rgb(40, 40, 44))
	bx(f, "AirHockeyTop", -239.6, -228.4, F + 3, F + 3.1, -93.6, -86.4, rgb(70, 160, 240), M.Neon, true)
	bx(f, "PrizeCounter", -232, -220, F, F + 3.6, -68, -65, rgb(140, 70, 220))
	bx(f, "PrizeShelf", -232, -220, F, F + 8, -61.6, -61, H.WOOD, M.Wood)
	for k = 0, 3 do H.ball(f, "Plush", V(-230 + k * 3, F + 5, -61.9), 1.8, scr[k + 1], M.Fabric) end
	---- play area (x -261..-206, z -60..21)
	H.facade(f, "z", -261.8, -261.2, -60, 21, F, C, { { -56, -30, F + 3.5, F + 11 }, { -24, 17, F + 3.5, F + 11 }, { -30, -24, F, F + 9, open = true } }, H.WALL_IN)
	H.slidePair(f, "z", -261.5, -30, -24, F, 9)
	local ps = bx(f, "PlaySign", -262.3, -261.8, F + 11.6, F + 14, -42, -12, rgb(250, 170, 40), M.SmoothPlastic, true)
	H.sign(ps, NL.Left, "PLAY AREA", H.WHITE)
	bx(f, "SoftFloor", -261.2, -206, F, F + 0.15, -60, 21, rgb(120, 200, 120), M.Fabric)
	-- ball pit
	local pit = { -246, -230, -46, -30 }
	bx(f, "PitWall", pit[1], pit[2], F, F + 2.4, pit[3], pit[3] + 1, rgb(60, 120, 220), M.Fabric)
	bx(f, "PitWall", pit[1], pit[2], F, F + 2.4, pit[4] - 1, pit[4], rgb(60, 120, 220), M.Fabric)
	bx(f, "PitWall", pit[1], pit[1] + 1, F, F + 2.4, pit[3], pit[4], rgb(60, 120, 220), M.Fabric)
	bx(f, "PitWall", pit[2] - 1, pit[2], F, F + 2.4, pit[3], pit[4], rgb(60, 120, 220), M.Fabric)
	bx(f, "PitBalls", pit[1] + 1, pit[2] - 1, F, F + 1.4, pit[3] + 1, pit[4] - 1, rgb(240, 90, 90), M.SmoothPlastic)
	local bc = { rgb(250, 200, 50), rgb(60, 140, 230), rgb(90, 200, 120), rgb(240, 90, 90), rgb(250, 250, 250) }
	for k = 0, 13 do
		H.ball(f, "PitBall", V(pit[1] + 2 + (k * 3.7) % 12, F + 1.5, pit[3] + 2 + math.floor(k / 4) * 3.6), 1.3, bc[k % 5 + 1])
	end
	-- climbing frame + slide
	for _, p in { { -228, -10 }, { -214, -10 }, { -228, 4 }, { -214, 4 } } do H.cyl(f, "FramePost", p[1], F, p[2], 0.8, 9, rgb(250, 170, 40), M.SmoothPlastic) end
	bx(f, "Platform", -228.4, -213.6, F + 5, F + 5.6, -10.4, 4.4, rgb(60, 140, 230), M.SmoothPlastic)
	bx(f, "FrameRoof", -229, -213, F + 9, F + 9.6, -11, 5, rgb(230, 70, 70), M.SmoothPlastic)
	bx(f, "Net", -228.2, -213.8, F + 5.6, F + 9, -10.3, -10.1, rgb(240, 240, 240), M.Fabric).Transparency = 0.5
	for k = 0, 4 do bx(f, "Ladder", -230.2, -228.4, F + 0.5 + k * 1.1, F + 0.8 + k * 1.1, -4 - 0.5, -4 + 0.5 + 2, rgb(250, 170, 40), M.SmoothPlastic) end
	local top, bot = V(-221, F + 5.4, 4.4), V(-221, F + 0.4, 15)
	local L = (bot - top).Magnitude
	local slide = mk(f, "Slide", V(3, 0.4, L), CFrame.lookAt((top + bot) / 2, bot), rgb(250, 200, 50), M.SmoothPlastic)
	for _, s in { -1, 1 } do mk(f, "SlideSide", V(0.3, 1, L), CFrame.lookAt((top + bot) / 2, bot) * CFrame.new(s * 1.6, 0.5, 0), rgb(230, 70, 70), M.SmoothPlastic) end
	H.interact(slide, "Shop", "Play Area")
	for _, z in { -50, 12 } do bx(f, "ParentBench", -209, -207, F, F + 1.8, z - 4, z + 4, H.WOOD, M.Wood) end
	-- lights
	H.lights(f, -414, -308, -104, 14, C, 26, 24, 3)
	H.lights(f, -246, -220, -114, 14, C, 26, 26, 2)
	return f
end

---------------------------------------------------------------- toilets (ground floor only), v2 30 Nov:
-- women's first (by the corridor door), then men's, then accessible. Real toilet + urinal models from
-- ServerStorage.DevTools.BigBasketAssets (scripts removed). Cubicle doors rest open so you can walk in;
-- inside, Press E on the lock to lock (light goes red). Colour-coded walls and big signs over each door.
function R.toilets(H, root)
	local V, rgb, M, bx, mk = H.V, H.rgb, H.M, H.bx, H.mk
	local F, C = H.FL[1], H.CEIL[1]
	local NL = Enum.NormalId
	local ASSETS = game.ServerStorage.DevTools.BigBasketAssets
	local t = H.section(root, "Toilets")
	local TILE = rgb(244, 245, 247)
	local PINK, PINK_L, PINK_D = rgb(220, 100, 150), rgb(250, 225, 236), rgb(185, 95, 140)
	local BLUE, BLUE_L, BLUE_D = rgb(60, 120, 200), rgb(220, 234, 250), rgb(80, 115, 165)
	local GREEN, GREEN_L = rgb(60, 165, 95), rgb(222, 244, 228)
	-- place a model from BigBasketAssets with its back against a wall: back = point on the wall, out = direction it faces
	local function place(parent, name, back, out, lift)
		local m = ASSETS[name]:Clone()
		local _, size = m:GetBoundingBox()
		local pos = back + out * (size.Z / 2 + 0.05) + V(0, lift or 0.07, 0)
		m:PivotTo(CFrame.lookAt(pos, pos + out))
		m.Parent = parent
		return m
	end

	---- walls, floor, corridor
	H.wall(t, "FrontWall", "z", -262, -261, -16, 21, F, C, { { -15, -11, F, F + 8.5 } }, H.WALL_IN)
	bx(t, "TileFloor", -261, -206, F, F + 0.05, -16, 21, rgb(160, 164, 170), M.Slate, true)
	H.wall(t, "Wall", "x", -10.2, -9.8, -261, -206, F, C, { { -252, -248, F, F + 8 }, { -232, -228, F, F + 8 }, { -217, -212, F, F + 8 } }, TILE)
	H.wall(t, "Wall", "z", -211.2, -210.8, -16, -10.2, F, C, { { -15, -12.5, F, F + 7.5 } }, TILE)
	-- (30 Nov) real doors: corridor door from the atrium, women's and men's doors, cleaner's cupboard
	H.slidePair(t, "z", -261.5, -15, -11, F, 8.5, rgb(225, 232, 238), true)
	H.slidePair(t, "x", -10, -252, -248, F, 8, rgb(240, 200, 220), true)
	H.slidePair(t, "x", -10, -232, -228, F, 8, rgb(200, 220, 245), true)
	H.hingeDoor(t, "z", -211, -15, -12.5, F, 7.5, rgb(120, 140, 170), 1)
	local cs = bx(t, "CupboardSign", -211.3, -211.2, F + 7.7, F + 8.7, -14.6, -12.9, H.WHITE, M.SmoothPlastic, true)
	H.sign(cs, NL.Left, "CLEANER", rgb(40, 40, 44), Enum.Font.GothamBold)
	bx(t, "Wall", -240.2, -239.8, F, C, -9.8, 21, TILE)
	bx(t, "Wall", -220.2, -219.8, F, C, -9.8, 21, TILE)
	bx(t, "PrivacyWall", -252.6, -247.4, F, F + 8, -6.6, -6.2, PINK_L)
	bx(t, "PrivacyWall", -232.6, -227.4, F, F + 8, -6.6, -6.2, BLUE_L)
	-- coloured tiles on the lower walls of each room (pink = women, blue = men, green = accessible)
	local function tiles(x0, x1, z0, z1, col, band)
		bx(t, "WallTiles", x0, x0 + 0.08, F, F + 5, z0, z1, col, M.SmoothPlastic, true)
		bx(t, "WallTiles", x1 - 0.08, x1, F, F + 5, z0, z1, col, M.SmoothPlastic, true)
		bx(t, "WallTiles", x0, x1, F, F + 5, z1 - 0.08, z1, col, M.SmoothPlastic, true)
		bx(t, "WallTiles", x0, x1, F, F + 5, z0, z0 + 0.08, col, M.SmoothPlastic, true)
		bx(t, "Band", x0, x0 + 0.1, F + 5, F + 5.5, z0, z1, band, M.SmoothPlastic, true)
		bx(t, "Band", x1 - 0.1, x1, F + 5, F + 5.5, z0, z1, band, M.SmoothPlastic, true)
		bx(t, "Band", x0, x1, F + 5, F + 5.5, z1 - 0.1, z1, band, M.SmoothPlastic, true)
	end
	tiles(-261, -240.2, -9.8, 21, PINK_L, PINK)
	tiles(-239.8, -220.2, -9.8, 21, BLUE_L, BLUE)
	tiles(-219.8, -206, -9.8, 21, GREEN_L, GREEN)
	-- big signs over each doorway + door plaques
	for _, p in { { -250, "🚺  WOMEN", PINK }, { -230, "🚹  MEN", BLUE }, { -214.5, "♿  ACCESSIBLE", GREEN } } do
		local s = bx(t, "DoorSign", p[1] - 4.5, p[1] + 4.5, F + 8.6, F + 10.6, -10.45, -10.25, p[3], M.SmoothPlastic, true)
		H.sign(s, NL.Front, p[2], H.WHITE, Enum.Font.GothamBold)
	end
	local hang = bx(t, "CorridorSign", -260, -246, F + 10.6, F + 12.2, -13.1, -12.9, rgb(40, 110, 190), M.SmoothPlastic, true)
	H.sign(hang, NL.Back, "TOILETS  →", H.WHITE, Enum.Font.GothamBold)
	H.sign(hang, NL.Front, "←  WAY OUT", H.WHITE, Enum.Font.GothamBold)
	bx(t, "WaterFountain", -224, -222, F + 2.6, F + 3.4, -15.9, -14.6, H.METAL, M.Metal)
	bx(t, "FountainBowl", -223.6, -222.4, F + 3.4, F + 3.5, -15.6, -14.9, rgb(180, 210, 230), M.Metal, true)
	local wet = mk(t, "WetFloorSign", V(1.6, 2.4, 0.15), CFrame.new(-215, F + 1.2, -13.5) * CFrame.Angles(math.rad(12), math.rad(30), 0), rgb(250, 210, 40), M.SmoothPlastic, true)
	H.sign(wet, NL.Front, "CAUTION\nWET FLOOR", rgb(30, 30, 30), Enum.Font.GothamBold)
	H.cyl(t, "MopBucket", -208.5, F, -14, 1.6, 1.4, rgb(250, 210, 40), M.SmoothPlastic, true)
	bx(t, "Mop", -208.6, -208.4, F + 1, F + 6, -14.1, -13.9, rgb(150, 110, 70), M.Wood, true)

	---- sinks: counter, round basins, chrome taps, long mirror, soap
	local function sinkRow(xWall, side, z0, z1, n)
		bx(t, "SinkCounter", xWall + side * 0.2, xWall + side * 2.6, F + 3, F + 3.35, z0, z1, rgb(235, 235, 232), M.Marble)
		bx(t, "CounterFront", xWall + side * 2.4, xWall + side * 2.6, F + 2.3, F + 3.35, z0, z1, rgb(235, 235, 232), M.Marble)
		local mir = bx(t, "Mirror", xWall + side * 0.2, xWall + side * 0.36, F + 4.6, F + 8.6, z0, z1, rgb(210, 222, 230), M.SmoothPlastic, true)
		mir.Reflectance = 0.5
		bx(t, "MirrorLight", xWall + side * 0.2, xWall + side * 0.5, F + 8.8, F + 9.1, z0, z1, rgb(255, 250, 235), M.Neon, true)
		for k = 1, n do
			local z = z0 + (z1 - z0) * (k - 0.5) / n
			local xb = xWall + side * 1.5
			H.cyl(t, "Basin", xb, F + 3.33, z, 1.6, 0.06, H.WHITE, M.SmoothPlastic, true)
			H.cyl(t, "Drain", xb, F + 3.36, z, 0.3, 0.04, rgb(120, 122, 128), M.Metal, true)
			bx(t, "TapPost", xWall + side * 0.35, xWall + side * 0.55, F + 3.35, F + 4.4, z - 0.1, z + 0.1, H.METAL, M.Metal, true)
			local tap = bx(t, "Tap", xWall + side * 0.35, xWall + side * 1.25, F + 4.25, F + 4.45, z - 0.1, z + 0.1, H.METAL, M.Metal, true)
			H.tag(tap, "BBTap")
			bx(t, "Soap", xWall + side * 0.2, xWall + side * 0.55, F + 4.6, F + 5.4, z + 0.8, z + 1.2, H.WHITE, M.SmoothPlastic, true)
		end
	end
	local function dryers(xWall, side, zs)
		for _, z in zs do
			local d = bx(t, "HandDryer", xWall + side * 0.2, xWall + side * 0.9, F + 4.4, F + 5.8, z - 0.6, z + 0.6, rgb(225, 228, 232), M.Metal)
			H.tag(d, "BBDryer")
		end
	end
	---- cubicles
	-- one cubicle: door plane at `front` along `axis` ("x" = door wall runs along x at z = front; "z" = runs along z at x = front),
	-- a0..a1 = its span, `back` = the wall the toilet sits against, out = +1/-1 which way is outside
	local function cubicle(axis, front, back, a0, a1, wallAt, col)
		local m = H.model(t, "Cubicle")
		local ca = (a0 + a1) / 2
		local half = math.min(1.7, (a1 - a0) / 2 - 0.35)
		local d0, d1 = ca - half, ca + half
		local outS = back > front and -1 or 1 -- outside direction along the depth axis
		local function P(name, ax0, ax1, y0, y1, dz0, dz1, c, mat, deco)
			if axis == "x" then return bx(m, name, ax0, ax1, y0, y1, dz0, dz1, c, mat, deco)
			else return bx(m, name, dz0, dz1, y0, y1, ax0, ax1, c, mat, deco) end
		end
		local function PT(a, d) if axis == "x" then return V(a, F, d) else return V(d, F, a) end end
		local outVec = axis == "x" and V(0, 0, outS) or V(outS, 0, 0)
		if wallAt then P("CubicleWall", wallAt - 0.1, wallAt + 0.1, F + 0.6, F + 7.5, math.min(front, back), math.max(front, back), col) end
		P("Panel", a0, d0, F + 0.6, F + 7.5, front - 0.1, front + 0.1, col)
		P("Panel", d1, a1, F + 0.6, F + 7.5, front - 0.1, front + 0.1, col)
		P("Header", a0, a1, F + 7.5, F + 7.8, front - 0.15, front + 0.15, rgb(200, 202, 206), M.Metal)
		local door = P("Door", d0 + 0.05, d1 - 0.05, F + 0.6, F + 7.4, front - 0.08, front + 0.08, col:Lerp(Color3.new(1, 1, 1), 0.2))
		-- hinge on the d0 edge; the door swings inward (away from outside)
		local hinge = PT(d0, front) + V(0, 4, 0)
		local ang
		if axis == "x" then ang = outS < 0 and -90 or 90 else ang = outS > 0 and -90 or 90 end
		H.tag(door, "BBCubicle", { Hinge = hinge, OpenAngle = ang, StartOpen = true })
		P("LockLight", d1 + 0.08, d1 + 0.4, F + 6.6, F + 7, front + outS * 0.1, front + outS * 0.2, rgb(80, 200, 90), M.Neon, true)
		local lock = P("Lock", d1 + 0.05, d1 + 0.35, F + 4, F + 4.5, front - outS * 0.1, front - outS * 0.3, H.METAL, M.Metal, true)
		lock.CanQuery = true
		-- toilet against the back wall, facing the door; flush button + paper roll on the walls
		local backPt = PT(ca, back)
		place(m, "ToiletT", backPt, outVec)
		local fb = backPt + outVec * 0.08 + V(0, 4.9, 0)
		local fl = mk(m, "Flush", V(0.5, 0.5, 0.12), CFrame.lookAt(fb, fb + outVec), H.METAL, M.Metal, true)
		fl.CanQuery = true
		H.tag(fl, "BBFlush")
		local side = axis == "x" and V(1, 0, 0) or V(0, 0, 1)
		local roll = PT(a1 - 0.35, (front + back) / 2 + (back - front) * 0.2) + V(0, 2.6, 0)
		local r = mk(m, "PaperRoll", V(0.55, 0.7, 0.7), CFrame.new(roll) * (axis == "x" and CFrame.new() or CFrame.Angles(0, math.rad(90), 0)), H.WHITE, M.SmoothPlastic, true)
		r.Shape = Enum.PartType.Cylinder
		m:SetAttribute("Centre", PT(ca, (front + back) / 2) + V(0, 3, 0))
		return m
	end

	---- WOMEN (x -261..-240): 3 cubicles along the west wall + 3 along the back, 3 sinks, 2 dryers, baby change
	sinkRow(-240, -1, -6.8, 3.8, 3)
	dryers(-240, -1, { 6.5, 8.7 })
	H.cyl(t, "Bin", -242.4, F, 11, 1.4, 2.2, rgb(150, 150, 155), M.Metal)
	for i = 0, 2 do cubicle("z", -255, -261, -3 + i * 6, 3 + i * 6, nil, PINK_D) end
	for _, z in { -3, 3, 9, 15 } do bx(t, "CubicleWall", -261, -255, F + 0.6, F + 7.5, z - 0.1, z + 0.1, PINK_D) end
	bx(t, "CornerCloset", -261, -255.1, F, F + 7.5, 15.1, 21, PINK_D)
	local w = (-240.2 - -255) / 3
	for i = 0, 2 do cubicle("x", 15, 21, -255 + i * w, -255 + (i + 1) * w, i > 0 and (-255 + i * w) or -255, PINK_D) end
	-- fold-up baby changing unit (folded flat against the wall so it doesn't block the way)
	bx(t, "BabyChange", -259, -255.6, F + 2.4, F + 6, -9.8, -9.35, rgb(240, 200, 120))
	local bcs = bx(t, "BabyChangeSign", -258.6, -256, F + 6.3, F + 7.1, -9.8, -9.7, rgb(240, 200, 120), M.SmoothPlastic, true)
	H.sign(bcs, NL.Back, "BABY CHANGE", rgb(60, 50, 30), Enum.Font.GothamBold)
	---- MEN (x -240..-220): 3 urinals on the east wall with dividers, 4 cubicles along the back, 3 sinks, 2 dryers
	for _, z in { -2.5, 1, 4.5 } do place(t, "UrinalT", V(-220.2, F + 1.1, z), V(-1, 0, 0)) end
	for _, z in { -4.25, -0.75, 2.75, 6.25 } do bx(t, "UrinalDivider", -222.4, -220.2, F + 1.2, F + 6, z - 0.08, z + 0.08, rgb(190, 198, 210), M.SmoothPlastic, true) end
	sinkRow(-240, 1, -6.8, 3.8, 3)
	dryers(-240, 1, { 6.5, 8.7 })
	H.cyl(t, "Bin", -237.6, F, 11, 1.4, 2.2, rgb(150, 150, 155), M.Metal)
	local w2 = (-220.2 - -239.8) / 4
	for i = 0, 3 do cubicle("x", 15, 21, -239.8 + i * w2, -239.8 + (i + 1) * w2, i > 0 and (-239.8 + i * w2) or nil, BLUE_D) end
	---- ACCESSIBLE (x -220..-206): sliding door, grab rails, low sink, baby change table, help cord
	local acc = H.model(t, "Cubicle")
	acc.Name = "AccessibleToilet"
	local ad = bx(acc, "Door", -217, -212, F, F + 8, -10.45, -10.25, rgb(120, 190, 140))
	H.tag(ad, "BBCubicle", { Slide = V(-5, 0, 0), StartOpen = true })
	bx(acc, "LockLight", -211.8, -211.4, F + 8.3, F + 8.7, -10.5, -10.35, rgb(80, 200, 90), M.Neon, true)
	local al = bx(acc, "Lock", -211.8, -211.4, F + 4, F + 4.5, -9.8, -9.6, H.METAL, M.Metal, true)
	al.CanQuery = true
	place(acc, "ToiletT", V(-213, F, 21), V(0, 0, -1))
	local afl = mk(acc, "Flush", V(0.5, 0.5, 0.12), CFrame.lookAt(V(-213, F + 4.9, 20.9), V(-213, F + 4.9, 19)), H.METAL, M.Metal, true)
	afl.CanQuery = true
	H.tag(afl, "BBFlush")
	acc:SetAttribute("Centre", V(-213, F + 3, 6))
	for _, x in { -215.6, -210.4 } do bx(acc, "GrabRail", x - 0.15, x + 0.15, F + 2.8, F + 3.1, 15.5, 20.8, H.METAL, M.Metal, true) end
	bx(acc, "SinkCounter", -208.6, -206.1, F + 2.6, F + 2.9, 6.5, 9.5, rgb(235, 235, 232), M.Marble)
	H.cyl(acc, "Basin", -207.4, F + 2.88, 8, 1.6, 0.06, H.WHITE, M.SmoothPlastic, true)
	bx(acc, "TapPost", -206.45, -206.25, F + 2.9, F + 3.9, 7.9, 8.1, H.METAL, M.Metal, true)
	local atap = bx(acc, "Tap", -207.2, -206.25, F + 3.75, F + 3.95, 7.9, 8.1, H.METAL, M.Metal, true)
	H.tag(atap, "BBTap")
	local am = bx(acc, "Mirror", -206.15, -206.05, F + 3.6, F + 7.2, 6.5, 9.5, rgb(210, 222, 230), M.SmoothPlastic, true)
	am.Reflectance = 0.5
	bx(acc, "ChangeTable", -219.8, -217.2, F + 3, F + 3.3, 0, 6, rgb(240, 200, 120))
	local cts = bx(acc, "ChangeTableBack", -219.8, -219.6, F + 3.3, F + 5, 0, 6, rgb(240, 200, 120), M.SmoothPlastic, true)
	H.sign(cts, NL.Right, "BABY CHANGE", rgb(60, 50, 30), Enum.Font.GothamBold)
	bx(acc, "HelpCord", -206.6, -206.5, F + 1.2, F + 8, 14, 14.1, rgb(220, 40, 40), M.SmoothPlastic, true)
	bx(acc, "HelpCordHandle", -206.7, -206.4, F + 1, F + 1.5, 13.8, 14.3, rgb(220, 40, 40), M.SmoothPlastic, true)
	local hc = bx(acc, "HelpSign", -206.15, -206.05, F + 8.5, F + 9.5, 12.8, 15.3, rgb(220, 40, 40), M.SmoothPlastic, true)
	H.sign(hc, NL.Left, "PULL FOR HELP", H.WHITE, Enum.Font.GothamBold)
	-- lights
	H.lights(t, -255, -215, -13, 17, C, 20, 10, 2)
	return t
end

return R
