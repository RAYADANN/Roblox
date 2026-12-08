--!strict
-- BundleConfig (coder-systems, Монетизация v5, Daniil 11.11): наборы «доска + след/финишер/экипировка» за Robux.
-- Разовые (Data.Bundles[Id] = true), выдаётся всё содержимое (ProductService). Добавить набор = одна запись.
--   Id       — ключ (товар "Bundle.<Id>" в ProductConfig), ≤ 16 символов.
--   RobuxId  — developer product, 0 = не создан (заполнит Daniil). В Studio при 0 — бесплатно для теста.
--   PriceR   — цена набора; ValueR — «по отдельности» (ui рисует зачёркнутую цену и −N %: BundleConfig.Savings).
--     ValueR = Σ PriceR Robux-досок + Cash-вещи / CashPerRobux (800, Экономика v2) + оценка кейсовых вещей (Legendary 150, Epic 80 R$).
--   Boards / Items — Id из BoardConfig / CosmeticConfig; Cash — бонус Cash.
-- Уже купленный набор ui не показывает к покупке (Store: bundles). Если оплачен ещё раз — дубли компенсируются Cash.
export type Bundle = {
	Id: string,
	Name: string,
	RobuxId: number,
	PriceR: number,
	ValueR: number,
	Boards: { string },
	Items: { string },
	Cash: number,
	Order: number,
}

local BundleConfig = {}

-- stylua: ignore
BundleConfig.List = {
	{ Id = "IceRider", Name = "Ice Rider Pack", RobuxId = 3731392885, PriceR = 159, ValueR = 329, Order = 1, -- заполнит Daniil
		Boards = { "IceBlade" }, Items = { "TrailIce", "Helmet_Glacier", "Backpack_Glacier" }, Cash = 100000 },
	{ Id = "Viper", Name = "Neon Viper Pack", RobuxId = 3731392899, PriceR = 199, ValueR = 319, Order = 2, -- заполнит Daniil
		Boards = { "NeonViper" }, Items = { "TrailRainbow", "Goggles_Phoenix" }, Cash = 0 },
	{ Id = "Comet", Name = "Comet Set", RobuxId = 3731392909, PriceR = 479, ValueR = 799, Order = 3, -- заполнит Daniil
		Boards = { "Comet" }, Items = { "TrailLightning", "Helmet_Comet", "Goggles_Comet", "Mitts_Comet" }, Cash = 0 },
	{ Id = "Phantom", Name = "Phantom Pack", RobuxId = 3731392926, PriceR = 799, ValueR = 1129, Order = 4, -- заполнит Daniil
		Boards = { "Phantom" }, Items = { "Wings_Ice", "FinExplosion", "Helmet_Horns" }, Cash = 0 }, -- FinExplosion ждёт «да» Daniil (в LOCKER появится после одобрения)
	{ Id = "Celestial", Name = "Celestial Pack", RobuxId = 3731393005, PriceR = 1399, ValueR = 1839, Order = 5, -- заполнит Daniil
		Boards = { "Celestial" }, Items = { "Halo_Gold", "Jetpack", "TrailLightning" }, Cash = 250000 },
} :: { Bundle }

table.sort(BundleConfig.List, function(a, b)
	return a.Order < b.Order
end)

BundleConfig.ById = {} :: { [string]: Bundle }
for _, b in BundleConfig.List do
	assert(BundleConfig.ById[b.Id] == nil, "BundleConfig: duplicate id " .. b.Id)
	BundleConfig.ById[b.Id] = b
end

-- Выгода в процентах (целое): 1 − PriceR / ValueR. Для бейджа ui «−40 %».
function BundleConfig.Savings(id: string): number
	local b = BundleConfig.ById[id]
	if not b or b.ValueR <= 0 then
		return 0
	end
	return math.max(0, math.floor((1 - b.PriceR / b.ValueR) * 100 + 0.5))
end

return table.freeze(BundleConfig)
