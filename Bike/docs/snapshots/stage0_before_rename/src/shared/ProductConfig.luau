--!strict
-- ProductConfig (coder-systems, Монетизация v5): единый список Robux-товаров по ключу — для ui (цена, Id) и сервера
-- (ProductService: ключ → выдача). Данные берутся из конфигов, здесь только сборка (новых цен тут нет).
-- Ключи (≤ 28 символов; DevAction в Studio = "Buy.<ключ>"):
--   Pass.VIP · Pass.CashX2 · Pass.XpX2                      — game passes (EconomyConfig.Robux.Passes)
--   Board.<Id>   — доска за Robux (BoardConfig, Source = "Robux")
--   Bundle.<Id>  — набор (BundleConfig)
--   Starter      — Starter Pack (EconomyConfig.Robux.StarterPack)
--   Cash.<1..4>  — набор Cash (EconomyConfig.Robux.CashPacks)
--   Weekly.<Id>  — витрина недели, Robux-предмет (WeeklyConfig)
--   Case.<Id>.<1|3|10> — кейс за Robux (CaseConfig)
--   Item.<Id>    — предмет косметики за Robux (CosmeticConfig, Source = "Robux")
--   Offer.<Board> — Limited Offer (EconomyConfig.Robux.LimitedOffer: доска со скидкой 24 ч от первого входа)
--   Revive       — возрождение (EconomyConfig.Revive.Products[1])
-- Id = 0 → товар не создан (заполнит Daniil): вне Studio покупка недоступна, в Studio выдаётся бесплатно.
local Shared = script.Parent
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local BoardConfig = require(Shared:WaitForChild("BoardConfig"))
local CosmeticConfig = require(Shared:WaitForChild("CosmeticConfig"))
local BundleConfig = require(Shared:WaitForChild("BundleConfig"))
local WeeklyConfig = require(Shared:WaitForChild("WeeklyConfig"))
local CaseConfig = require(Shared:WaitForChild("CaseConfig"))

export type Product = {
	Key: string,
	Kind: "Pass" | "Product",
	Id: number, -- GamePassId или ProductId; 0 = не создан
	PriceR: number,
	OneTime: boolean, -- разовый (ui прячет после покупки): пропуски, доски, наборы, Starter, Robux-предметы
}

local ProductConfig = {}
local list: { Product } = {}

local function add(key: string, kind: "Pass" | "Product", id: number?, price: number?, oneTime: boolean)
	assert(#key <= 28, "ProductConfig: key too long " .. key)
	table.insert(list, { Key = key, Kind = kind, Id = id or 0, PriceR = price or 0, OneTime = oneTime })
end

local R = EconomyConfig.Robux
for _, k in { "VIP", "CashX2", "XpX2" } do
	local p = (R.Passes :: any)[k]
	add("Pass." .. k, "Pass", p.Id, p.PriceR, true)
end
for _, b in BoardConfig.List do
	if b.Source == "Robux" then
		add("Board." .. b.Id, "Product", b.RobuxId, b.PriceR, true)
	end
end
for _, b in BundleConfig.List do
	add("Bundle." .. b.Id, "Product", b.RobuxId, b.PriceR, true)
end
add("Starter", "Product", R.StarterPack.Id, R.StarterPack.PriceR, true)
add("Offer." .. R.LimitedOffer.Board, "Product", R.LimitedOffer.Id, R.LimitedOffer.PriceR, true)
for i, p in R.CashPacks do
	add("Cash." .. i, "Product", p.Id, p.PriceR, false)
end
for _, e in WeeklyConfig.Pool do
	if e.PriceR then
		add("Weekly." .. e.Id, "Product", e.RobuxId, e.PriceR, true)
	end
end
for _, c in CaseConfig.List do
	for _, n in { 1, 3, 10 } do
		local p = (c.Robux :: any)["x" .. n]
		add(("Case.%s.%d"):format(c.Id, n), "Product", p.Id, p.PriceR, false)
	end
end
for _, it in CosmeticConfig.List do
	if it.Source == "Robux" then
		add("Item." .. it.Id, "Product", it.RobuxId, it.PriceR, true)
	end
end
add("Revive", "Product", EconomyConfig.Revive.Products[1].Id, EconomyConfig.Revive.Products[1].PriceR, false)

ProductConfig.List = list
ProductConfig.ByKey = {} :: { [string]: Product }
for _, p in list do
	assert(ProductConfig.ByKey[p.Key] == nil, "ProductConfig: duplicate key " .. p.Key)
	ProductConfig.ByKey[p.Key] = p
end

function ProductConfig.Get(key: string): Product?
	return ProductConfig.ByKey[key]
end

return table.freeze(ProductConfig)
