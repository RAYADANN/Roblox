--!strict
-- Магазин (UI v4 этап 5; RA B7/E8): Featured / Limited / Sets / Cases / Gems / Passes.
-- id предложения (offer) — строка «<вид>:<id>», одна на всё (сеть, намерение покупки, подарок):
--   "gems:<GemPack.id>", "set:<Set.id>", "bundle:<Bundle.id>", "limited:<id предмета-скина>", "pass:<DoubleCoins|VIP>".
-- Кейсы за монеты/гемы покупаются отдельным событием CaseBuy (цены — CasesConfig).
-- Robux-продукты (product) — ключи EconomyConfig.DevProducts. economy_v1 (30.11): цены как в RA (docs/economy_v1.md).

export type ItemRef = { kind: string, id: string } -- kind = LoadoutConfig Kind: Knife | Skin | KillFx
export type Contents = {
	items: { ItemRef }?,
	coins: number?,
	gems: number?,
	cases: { [string]: number }?,
}
export type GemPack = {
	id: string,
	name: string,
	gems: number, -- сколько выдать (без VIP)
	bonusPct: number, -- подпись «+9% BONUS» (0 — нет чипа)
	product: string,
	sticker: string?, -- «MOST BOUGHT» / «BEST VALUE»
}
export type Set = {
	id: string,
	name: string,
	chip: string, -- белый чип «MATCHING PAIR»
	ribbon: string, -- угловая лента (редкость)
	contents: Contents,
	product: string,
	savePct: number?, -- зелёное ушко «SAVE 24%»
}
export type Bundle = {
	id: string,
	name: string,
	chip: string, -- «5 CASES»
	ribbon: string,
	contents: Contents,
	product: string,
	limit: number?, -- сколько раз игрок может купить (nil — без предела)
	sticker: string?,
}

local ShopConfig = {}

ShopConfig.Sections = { "Featured", "Limited", "Sets", "Cases", "Gems", "Passes" }

-- Gems: 7 пакетов (RA 18_shop_gems). VIP прибавляет EconomyConfig.VipGemBonus сверху.
ShopConfig.GemPacks = {
	{ id = "GemPouch", name = "Gem Pouch", gems = 25, bonusPct = 0, product = "GemPouch" },
	{ id = "GemStack", name = "Gem Stack", gems = 130, bonusPct = 9, product = "GemStack" },
	{ id = "GemPile", name = "Gem Pile", gems = 220, bonusPct = 11, product = "GemPile", sticker = "MOST BOUGHT" },
	{ id = "GemSack", name = "Gem Sack", gems = 500, bonusPct = 25, product = "GemSack" },
	{ id = "GemChest", name = "Gem Chest", gems = 800, bonusPct = 34, product = "GemChest" },
	{ id = "GemVault", name = "Gem Vault", gems = 2000, bonusPct = 54, product = "GemVault" },
	{ id = "GemHoard", name = "Gem Hoard", gems = 5000, bonusPct = 67, product = "GemHoard", sticker = "BEST VALUE" },
} :: { GemPack }

local function skin(id: string): ItemRef
	return { kind = "Skin", id = id }
end

-- Sets: пары скинов (+ бонус) за Robux, как RA Sets (Mythic-пары R$299–399, Legendary-пары R$79–99).
-- savePct — честная скидка к цене тех же скинов в Limited (Mythic 199 / Legendary 79 / Epic 49). id = ключ продукта.
ShopConfig.Sets = {
	{
		id = "Starlight", -- Winter Set: 199 + 199 + Nebula
		name = "Winter Set",
		chip = "HOLIDAY PAIR",
		ribbon = "MYTHIC",
		contents = { items = { skin("Tanto@ChristmasTree"), skin("Dragon@JingleBells") }, cases = { Nebula = 1 } },
		product = "SetStarlight",
	},
	{
		id = "Shadow", -- Night Set: 199 + 199 = 398 → 299 (RA Starfall Set: «SAVE 24%»)
		name = "Night Set",
		chip = "MYTHIC PAIR",
		ribbon = "MYTHIC",
		contents = { items = { skin("Hunter@Vampire"), skin("RoyalStiletto@Gargoyle") } },
		product = "SetShadow",
		savePct = 24, -- econ-audit: RA 16_shop_sets «SAVE 24%» на ту же пару 199+199 → 299
	},
	{
		id = "Storm", -- Storm Set: 79 + 79 = 158 → 99 (−37 %)
		name = "Storm Set",
		chip = "STORM PAIR",
		ribbon = "LEGENDARY",
		contents = { items = { skin("Kunai@Whirlwind"), skin("Tactical@Ripper") } },
		product = "SetStorm",
		savePct = 37,
	},
	{
		id = "Opal", -- Frost Set: Frost Demon (L) + Ice Queen (R) + 1,000 монет
		name = "Frost Set",
		chip = "FROZEN PAIR",
		ribbon = "LEGENDARY",
		contents = { items = { skin("Dragon@FrostDemon"), skin("RoyalStiletto@IceQueen") }, coins = 1000 },
		product = "SetOpal",
	},
	{
		id = "Crystal", -- Spooky Set: Boo (L) + Pumpkin King (R)
		name = "Spooky Set",
		chip = "HALLOWEEN PAIR",
		ribbon = "LEGENDARY",
		contents = { items = { skin("Dragon@Boo"), skin("Fang@PumpkinKing") } },
		product = "SetCrystal",
	},
} :: { Set }

-- Бандлы (Featured): кейсы/валюта за Robux.
ShopConfig.Bundles = {
	{
		id = "CaseStack",
		name = "Case Stack",
		chip = "5 CASES",
		ribbon = "MYTHIC",
		contents = { cases = { Nebula = 3, Ronin = 2 } },
		product = "BundleCaseStack",
		sticker = "MOST BOUGHT",
	},
	{
		id = "Starter",
		name = "Starter Pack",
		chip = "ONE TIME",
		ribbon = "RARE",
		contents = { coins = 5000, gems = 50, cases = { Rookie = 3 } },
		product = "BundleStarter",
		limit = 1,
	},
} :: { Bundle }

-- Featured: первые Count доступных предложений из списка (персонально: набор, где всё уже есть, и
-- исчерпанный бандл пропускаются). Первое — большая карточка слева.
ShopConfig.Featured = {
	Count = 3,
	Candidates = {
		"bundle:CaseStack",
		"set:Starlight",
		"set:Shadow",
		"set:Storm",
		"bundle:Starter",
		"set:Opal",
		"set:Crystal",
	},
}

-- Limited: Count скинов, смена каждые Period с по UTC (одинаково для всех серверов: эпоха = floor(time / Period)).
-- economy_v1: пул — EconomyConfig.RobuxSkins (Robux-эксклюзивы, не из кейсов); цена — свой продукт скина
-- (EconomyConfig.skinProduct), Products по редкости — запасной вариант. Rarities больше не задают пул.
ShopConfig.Limited = {
	Period = 600,
	Count = 3,
	Salt = 7331, -- смена соли перемешивает ротацию
	Rarities = { "Epic", "Legendary", "Mythic" },
	Products = { Epic = "LimitedEpic", Legendary = "LimitedLegendary", Mythic = "LimitedMythic" } :: { [string]: string },
	Stickers = { "MOST BOUGHT", "NEW", "NEW" }, -- по слотам
	Grace = 30, -- с: после смены ротации ещё принимаем покупку предмета прошлой эпохи
}

-- Passes: порядок карточек.
ShopConfig.Passes = { "DoubleCoins", "VIP" }

return ShopConfig
