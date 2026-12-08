--!strict
-- ProductConfig (shared, coder 05.11): Developer Products. Daniil creates the product in Creator Dashboard
-- (Monetization → Developer Products) and pastes its id here. Id 0 = not created yet:
--   Studio — REVENGE works as a free test (no purchase); live game — the REVENGE button is hidden.
local ProductConfig = {}

ProductConfig.Revenge = {
	ProductId = 0, -- << Daniil: paste the Developer Product id (9 Robux) here
	PriceRobux = 9, -- for docs/UI only; the real price is set in Creator Dashboard
	PendingDelay = 0.35, -- s after the killer respawns before a pending REVENGE kills him (he sees himself appear)
	Damage = 9999,
	FeedText = "%s took REVENGE on %s", -- (buyer, killer)
}
ProductConfig.RevengeProductId = ProductConfig.Revenge.ProductId -- short alias from the brief

-- DEPRECATED (stack stage 1, 05.11): processed PurchaseIds now live in the player profile
-- (server PlayerData, Data.PurchaseHistory). Kept only so old references do not break; not read by Monetization.
ProductConfig.PurchaseStore = "PurchaseHistory_v1"

-- Shop window (ui 05.11, StarterGui.KartShop): STUBS — Daniil creates the products/pass and pastes ids + prices.
-- Id 0 = not created yet: the price button only prints to Output, no purchase prompt. Server granting: later (coder).
ProductConfig.ShopBundle = { ProductId = 0, PriceRobux = 0 } -- [stub] Limited bundle: kart + kill effect (Section_Bundles)
ProductConfig.ShopCases = { -- Developer Products of the case card (Section_Cases): buttons x10 / x3 / x1
	{ ProductId = 0, PriceRobux = 0, Count = 10 }, -- [stub] x10 (rainbow button)
	{ ProductId = 0, PriceRobux = 0, Count = 3 }, -- [stub] x3
	{ ProductId = 0, PriceRobux = 0, Count = 1 }, -- [stub] x1
}
ProductConfig.ShopCoins = { -- Developer Products, cards Section_Coins.Card_1..3
	{ ProductId = 0, PriceRobux = 0, Coins = 0 }, -- [stub] ??? Coins
	{ ProductId = 0, PriceRobux = 0, Coins = 0 }, -- [stub] ??? Coins (POPULAR)
	{ ProductId = 0, PriceRobux = 0, Coins = 0 }, -- [stub] ??? Coins (BEST VALUE)
}
ProductConfig.VIP = { GamePassId = 0, PriceRobux = 0 } -- [stub] Game Pass, card Section_VIP.Card_1

return ProductConfig
