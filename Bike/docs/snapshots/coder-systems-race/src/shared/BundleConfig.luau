--!strict
-- BundleConfig (coder-systems, Монетизация v5, Daniil 11.11): наборы «доска + след/финишер/экипировка» за Robux.
-- Разовые (Data.Bundles[Id] = true), выдаётся всё содержимое (ProductService). Добавить набор = одна запись.
--   Id       — ключ (товар "Bundle.<Id>" в ProductConfig), ≤ 16 символов.
--   RobuxId  — developer product, 0 = не создан (заполнит Daniil). В Studio при 0 — бесплатно для теста.
--   PriceR   — цена набора; ValueR — «по отдельности» (ui рисует зачёркнутую цену и −N %: BundleConfig.Savings).
--     ValueR = Σ PriceR Robux-досок + Cash-вещи / CashPerRobux (800, Экономика v2) + оценка кейсовых вещей (Legendary 150, Epic 80 R$).
--   Bikes / Items — Id из BikeConfig / CosmeticConfig; Cash — бонус Cash.
-- Уже купленный набор ui не показывает к покупке (Store: bundles). Если оплачен ещё раз — дубли компенсируются Cash.
export type Bundle = {
	Id: string,
	Name: string,
	RobuxId: number,
	PriceR: number,
	ValueR: number,
	Bikes: { string },
	Items: { string },
	Cash: number,
	Order: number,
}

local BundleConfig = {}

-- stylua: ignore
BundleConfig.List = {
	{ Id = "MudRider", Name = "Mud Rider Pack", RobuxId = 0, PriceR = 199, ValueR = 419, Order = 1, -- заполнит Daniil; Bike v1: Epic 200 000 Cash (как IceBlade)
		Bikes = { "Mudzilla" }, Items = { "TrailSmoke", "Helmet_Enduro", "Hydro_Pro" }, Cash = 100000 },
	{ Id = "Viper", Name = "Neon Viper Pack", RobuxId = 0, PriceR = 249, ValueR = 399, Order = 2, -- заполнит Daniil
		Bikes = { "NeonViper" }, Items = { "TrailRainbow", "Mask_Skull" }, Cash = 0 },
	{ Id = "Rocket", Name = "Rocket Rider Set", RobuxId = 0, PriceR = 599, ValueR = 999, Order = 3, -- заполнит Daniil
		Bikes = { "RocketRider" }, Items = { "TrailLightning", "Helmet_DHGalaxy", "Goggles_Plasma", "Gloves_Claw" }, Cash = 0 },
	{ Id = "Phantom", Name = "Phantom Pack", RobuxId = 0, PriceR = 999, ValueR = 1399, Order = 4, -- заполнит Daniil
		Bikes = { "Phantom" }, Items = { "Wings_Dragon", "FinExplosion", "Helmet_Dragon" }, Cash = 0 }, -- FinExplosion ждёт «да» Daniil (в LOCKER появится после одобрения)
	{ Id = "Celestial", Name = "Celestial Pack", RobuxId = 0, PriceR = 1799, ValueR = 2299, Order = 5, -- заполнит Daniil
		Bikes = { "Celestial" }, Items = { "Helmet_Crown", "Jetpack_Twin", "TrailLightning" }, Cash = 250000 },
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
