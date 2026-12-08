--!strict
-- Кейсы. Шансы ВИДНЫ клиенту (правило Roblox для платных случайных предметов, GDD §6.2).
-- Шанс предмета = вес редкости / сумма весов / число предметов этой редкости (см. CaseLogic.itemChances).
-- [Предложение systems] цена и веса — ждут Daniil.

export type Tier = {
	rarity: string,
	weight: number,
	items: { string },
}
export type CaseDef = {
	name: string,
	priceGems: number,
	robuxProductKey: string?, -- ключ в ProductIds (покупка за Robux)
	tiers: { Tier },
}

local CaseConfig: { [string]: CaseDef } = {
	Starter = {
		name = "Starter Case",
		priceGems = 500,
		robuxProductKey = "CaseStarterRobux",
		tiers = {
			{ rarity = "Rare", weight = 65, items = { "SeriesA_Blade", "SeriesA_Gun" } },
			{ rarity = "Epic", weight = 27, items = { "SeriesB_Blade", "SeriesB_Gun" } },
			{ rarity = "Legendary", weight = 8, items = { "SeriesC_Blade", "SeriesC_Gun" } },
		},
	},
}

return CaseConfig
