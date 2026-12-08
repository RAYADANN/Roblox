--!strict
-- Каталог скинов оружия (v0.1: базовые + 6 скинов = 3 серии × клинок+пистолет, GDD §17-bis).
-- id совпадает с моделью: ReplicatedStorage.Assets.Weapons.Blades.<id> / Guns.<id>.
-- [Заглушка] Имена и серии — рабочие, финальные даёт Daniil/3d. Добавить скин = строка здесь + модель.

export type Rarity = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Limited"
export type Slot = "BladeSkin" | "GunSkin"
export type Skin = {
	slot: Slot,
	rarity: Rarity,
	series: string,
	name: string,
}

local SkinCatalog: { [string]: Skin } = {
	BladeBase = { slot = "BladeSkin", rarity = "Common", series = "Base", name = "Blade" },
	GunBase = { slot = "GunSkin", rarity = "Common", series = "Base", name = "Pistol" },

	SeriesA_Blade = { slot = "BladeSkin", rarity = "Rare", series = "SeriesA", name = "Series A Blade" },
	SeriesA_Gun = { slot = "GunSkin", rarity = "Rare", series = "SeriesA", name = "Series A Pistol" },
	SeriesB_Blade = { slot = "BladeSkin", rarity = "Epic", series = "SeriesB", name = "Series B Blade" },
	SeriesB_Gun = { slot = "GunSkin", rarity = "Epic", series = "SeriesB", name = "Series B Pistol" },
	SeriesC_Blade = { slot = "BladeSkin", rarity = "Legendary", series = "SeriesC", name = "Series C Blade" },
	SeriesC_Gun = { slot = "GunSkin", rarity = "Legendary", series = "SeriesC", name = "Series C Pistol" },
}

return SkinCatalog
