-- ShopServer: game passes and developer products (ReplicatedStorage.ShopConfig).
--   Passes set player attributes: Pass_DoubleCash (Progression doubles job pay) and VIP (+25% XP, free paint,
--   VIP colours, a gold tag). Products give cash or a 2x XP boost (XPBoostUntil / XPBoostMult, see Progression).
-- The Robux prompts are opened by ShopClient; this script checks ownership and hands out what was bought.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shop = require(ReplicatedStorage:WaitForChild("ShopConfig"))
local Progression = require(ServerStorage:WaitForChild("Progression"))
local msg = ReplicatedStorage:FindFirstChild("ShopMessage") or Instance.new("RemoteEvent")
msg.Name = "ShopMessage"
msg.Parent = ReplicatedStorage

local function attrFor(pass) return pass.key == "VIP" and "VIP" or ("Pass_" .. pass.key) end

local function vipTag(player)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head or head:FindFirstChild("VIPTag") or player:GetAttribute("VIP") ~= true then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "VIPTag"
	bb.Size = UDim2.fromOffset(60, 18)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 4.3, 0) -- above the level tag
	bb.MaxDistance = 70
	bb.LightInfluence = 0
	bb.PlayerToHideFrom = player
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = Color3.fromRGB(40, 32, 10)
	t.BackgroundTransparency = 0.2
	t.Text = "👑 VIP"
	t.TextColor3 = Color3.fromRGB(255, 210, 70)
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Parent = bb
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0.5, 0); c.Parent = t
	bb.Parent = head
end

local function checkPasses(player)
	for _, pass in Shop.Passes do
		if pass.id > 0 then
			local ok, has = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id) end)
			if ok and has then player:SetAttribute(attrFor(pass), true) end
		end
	end
	vipTag(player)
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function() task.wait(1); vipTag(player) end)
	checkPasses(player)
end)
for _, p in Players:GetPlayers() do task.spawn(checkPasses, p) end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
	local pass = Shop.PassById[passId]
	if bought and pass then
		player:SetAttribute(attrFor(pass), true)
		vipTag(player)
		msg:FireClient(player, "Thanks! " .. pass.name .. " is now on.")
	end
end)

-- developer products: hand out what was bought (each receipt only once while the server runs)
local done = {}
MarketplaceService.ProcessReceipt = function(receipt)
	if done[receipt.PurchaseId] then return Enum.ProductPurchaseDecision.PurchaseGranted end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local product = Shop.ProductById[receipt.ProductId]
	if not player or not product then return Enum.ProductPurchaseDecision.NotProcessedYet end
	if player:GetAttribute("DataStatus") ~= "Loaded" and not game:GetService("RunService"):IsStudio() then return Enum.ProductPurchaseDecision.NotProcessedYet end -- (round 51) save not loaded, or not saving this visit: Roblox retries later, so the Robux are never wasted
	if product.cash then
		Progression.addMoney(player, product.cash, "Shop")
		msg:FireClient(player, "+" .. product.name .. " added. Thanks!")
	end
	if product.xpMinutes then
		local from = math.max(os.time(), player:GetAttribute("XPBoostUntil") or 0)
		player:SetAttribute("XPBoostUntil", from + product.xpMinutes * 60)
		player:SetAttribute("XPBoostMult", 2)
		msg:FireClient(player, "2x XP is on for " .. product.xpMinutes .. " minutes!")
	end
	done[receipt.PurchaseId] = true
	return Enum.ProductPurchaseDecision.PurchaseGranted
end
