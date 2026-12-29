-- ShopConfig: what the in-game Shop sells (ShopServer / ShopClient).
-- The creator makes each pass / product on the Creator Hub (create.roblox.com > the game > Monetization)
-- and pastes its ID into `id` below. Anything still at id = 0 shows "Coming soon" in the Shop.
local S = {}

-- Game passes: bought once, kept forever
S.Passes = {
	{ key = "DoubleCash", id = 2094290585, robux = 199, icon = "💰", name = "2x Cash", desc = "Double money from jobs, driving and rewards. Forever." },
	{ key = "VIP", id = 2093306638, robux = 299, icon = "👑", name = "VIP", desc = "+25% XP, free paint jobs, free own colours in the garage and a gold VIP tag." },
}

-- Developer products: can be bought again and again
S.Products = {
	{ key = "Cash5k", id = 3732718078, robux = 49, icon = "💵", name = "$25,000", desc = "Enough for a C1 car.", cash = 25000 },
	{ key = "Cash25k", id = 3732718340, robux = 149, icon = "💵", name = "$125,000", desc = "Enough for a C2 sports car.", cash = 125000, tag = "POPULAR" },
	{ key = "Cash100k", id = 3732718529, robux = 399, icon = "💰", name = "$500,000", desc = "Enough for a fast C3 car.", cash = 500000, tag = "BEST VALUE" },
	{ key = "XPBoost", id = 3732718709, robux = 39, icon = "⚡", name = "2x XP for 30 min", desc = "Level up and unlock cars faster.", xpMinutes = 30 },
}

S.PassByKey, S.PassById, S.ProductById = {}, {}, {}
for _, p in S.Passes do S.PassByKey[p.key] = p; if p.id > 0 then S.PassById[p.id] = p end end
for _, p in S.Products do if p.id > 0 then S.ProductById[p.id] = p end end

return S
