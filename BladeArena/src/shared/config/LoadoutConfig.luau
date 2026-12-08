--!strict
-- Каталог экрана Loadout (как в Revolver Arena: вкладки KNIVES / SKINS / KILL FX). Владелец: ui (через lead).
-- Экономика v1 (economy, 30.11; docs/economy_v1.md): ножи — Common за монеты, скины — только из кейсов (+ Robux:
-- Limited / Sets / витрины лобби; финал Battle Pass — эксклюзив), Kill FX — за монеты/гемы.
-- Модель ножа: ReplicatedStorage.Assets.Knives.<id>; нет модели — заглушка KnifeModel (превью тоже заглушка).
-- Скин ножа (skins_system_v1) — МОДЕЛЬНЫЙ: ReplicatedStorage.Assets.KnifeSkins.<Knife>.<Skin> (своя геометрия + текстура).
-- id предмета-скина = ключ KnifeModel: "<Knife>" — базовая модель (бесплатно), "<Knife>@<Skin>" — скин; атрибут KnifeSkin = <Skin>.
-- Эффекты на оружии (Assets.KnifeFx) из SKINS убраны (Daniil 20.11). Kill FX: ReplicatedStorage.Assets.Vfx.KillFx.<id>.

export type Rarity = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic"
export type Kind = "Knife" | "Skin" | "KillFx"

-- Откуда предмет: Shop — цена в монетах и гемах (кнопки «12,000» / «120»); Case — кнопка OPEN CASES + подпись;
-- Unobtainable — серая кнопка с замком + подпись источника (ивент). price в Case/Unobtainable не нужен.
export type Source = {
	kind: "Shop" | "Case" | "Unobtainable",
	coins: number?,
	gems: number?,
	note: string?, -- подпись под кнопкой: «Drops from the Daily Case», «Halloween 2026 event · …»
}

export type Item = {
	id: string,
	name: string, -- крупное имя в превью и на карточке
	rarity: Rarity,
	source: Source,
	event: boolean?, -- фильтр «Event»
	default: boolean?, -- выдаётся всем бесплатно
	knife: string?, -- Skin: нож, к которому относится скин
	tier: string?, -- Skin: класс скина («Rare+» — своя модель, как Rare+ в RA)
}

local LoadoutConfig = {}

LoadoutConfig.Rarities = { "Common", "Rare", "Epic", "Legendary", "Mythic" } :: { Rarity }
LoadoutConfig.RarityRank = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5 } :: { [string]: number }

-- Порядок вкладок справа (RA: GUNS / KNIVES / KILL FX). Q / E — соседняя вкладка.
LoadoutConfig.Kinds = { "Knife", "Skin", "KillFx" } :: { Kind }

-- Тип предмета в строке редкости под именем: «RARE KNIFE», «MYTHIC KILL EFFECT».
LoadoutConfig.TypeLabel = { Knife = "KNIFE", Skin = "KNIFE SKIN", KillFx = "KILL EFFECT" } :: { [string]: string }

local function shop(coins: number, gems: number): Source
	return { kind = "Shop", coins = coins, gems = gems, note = "Unlock it with coins or gems" }
end

-- Цены по редкости (как KILL FX в RA: Legendary 6,000 / 60, Mythic 12,000 / 120).
LoadoutConfig.Price = {
	Common = { coins = 1000, gems = 10 },
	Rare = { coins = 2500, gems = 25 },
	Epic = { coins = 4000, gems = 40 },
	Legendary = { coins = 6000, gems = 60 },
	Mythic = { coins = 12000, gems = 120 },
}
local P = LoadoutConfig.Price

-- Базовые ножи (economy_v1): небольшая плата монетами, гемы = монеты / 100. Порядок = порядок в сетке.
LoadoutConfig.KnifePrice = {
	Tactical = { coins = 300, gems = 3 },
	Hunter = { coins = 500, gems = 5 },
	Tanto = { coins = 750, gems = 8 },
	Fang = { coins = 1000, gems = 10 },
	TwinFang = { coins = 1250, gems = 13 },
	RoyalStiletto = { coins = 1500, gems = 15 },
	Dragon = { coins = 2000, gems = 20 },
} :: { [string]: { coins: number, gems: number } }
local function knifeShop(id: string): Source
	local p = LoadoutConfig.KnifePrice[id]
	return { kind = "Shop", coins = p.coins, gems = p.gems, note = "Unlock it with coins or gems" }
end

-- Скины (economy_v1): только из кейсов. Подпись — где шанс выше (CasesConfig).
LoadoutConfig.SkinCaseNote = {
	Common = "Drops from the Rookie Case",
	Rare = "Drops from Rookie and Crown Cases",
	Epic = "Drops from every case",
	Legendary = "Drops from every case · best odds in Ronin",
	Mythic = "Very rare drop · best odds in Ronin",
} :: { [string]: string }

-- Порядок в сетке задаёт сортировка экрана (надетый → купленные → по редкости), здесь — порядок внутри редкости.
LoadoutConfig.Items = {
	Knife = {
		-- Решение Daniil 30.11: все базовые ножи Common, отличаются только формой; открываются за монеты (Kunai — бесплатно).
		-- Ножи НЕ выпадают из кейсов (CasesConfig.PoolKinds = Skin). Цены — LoadoutConfig.KnifePrice.
		{ id = "Kunai", name = "Kunai", rarity = "Common", source = shop(0, 0), default = true },
		{ id = "Tactical", name = "Tactical", rarity = "Common", source = knifeShop("Tactical") },
		{ id = "Hunter", name = "Hunter", rarity = "Common", source = knifeShop("Hunter") },
		{ id = "Tanto", name = "Tanto", rarity = "Common", source = knifeShop("Tanto") },
		{ id = "Fang", name = "Fang", rarity = "Common", source = knifeShop("Fang") },
		{ id = "TwinFang", name = "Twin Fang", rarity = "Common", source = knifeShop("TwinFang") },
		{ id = "RoyalStiletto", name = "Royal Stiletto", rarity = "Common", source = knifeShop("RoyalStiletto") },
		{ id = "Dragon", name = "Dragon", rarity = "Common", source = knifeShop("Dragon") }, -- было Mythic event (30.11 → Common)
	} :: { Item },
	-- Модельные скины: заполняется ниже из SkinModels (+ базовая модель каждого ножа, бесплатно).
	Skin = {} :: { Item },
	-- Kill FX: имена шаблонов ReplicatedStorage.Assets.Vfx.KillFx (vfx, переделка «как в RA», 20.11). Default = смерть combat v1.
	KillFx = {
		{ id = "Default", name = "Default", rarity = "Common", source = shop(0, 0), default = true },
		{ id = "Midas", name = "Midas", rarity = "Legendary", source = shop(P.Legendary.coins, P.Legendary.gems) },
		{ id = "Derez", name = "Derez", rarity = "Legendary", source = shop(P.Legendary.coins, P.Legendary.gems) },
		{ id = "Petals", name = "Petals", rarity = "Legendary", source = shop(P.Legendary.coins, P.Legendary.gems) }, -- Kill FX не в кейсах (economy_v1)
		{ id = "Prism", name = "Prism", rarity = "Mythic", source = shop(P.Mythic.coins, P.Mythic.gems) },
		{
			id = "Void",
			name = "Void",
			rarity = "Mythic",
			event = true,
			source = { kind = "Unobtainable", note = "Launch 2026 event · Bought with event tokens" },
		},
	} :: { Item },
} :: { [string]: { Item } }

-- Модельные скины по ножам: { skin = имя модели в Assets.KnifeSkins.<Knife>, name, rarity, source? }.
-- economy_v1 (30.11, docs/economy_v1.md): редкость по «вау-эффекту» — Mythic решены Daniil 24.11; Legendary — скины
-- с эффектами в игре и masterpiece-модели; Epic/Rare/Common — по детализации, Neon и анимациям (KnifeSkinAnim).
-- source по умолчанию — кейс (SkinCaseNote); Robux-скины (EconomyConfig.RobuxSkins) — только за Robux; Galaxy — финал пасса.
local EconomyConfig = require(script.Parent.EconomyConfig)
local ROBUX_ONLY: Source = { kind = "Unobtainable", note = EconomyConfig.RobuxSkinNote } -- EconomyConfig.RobuxSkins
local PASS_FINALE: Source = { kind = "Unobtainable", note = "Battle Pass Season 1 · Tier 50 reward" }
LoadoutConfig.SkinModels = {
	Kunai = {
		{ skin = "Grave", name = "Grave", rarity = "Legendary" }, -- v5-эффект в игре
		{ skin = "Mecha", name = "Mecha", rarity = "Common" }, -- 4 детали, без анимаций — только текстура
		{ skin = "Oni", name = "Oni", rarity = "Mythic" }, -- решение Daniil 24.11
		{ skin = "Abyss", name = "Abyss", rarity = "Common" }, -- 4 детали, без анимаций
		{ skin = "Celestial", name = "Celestial", rarity = "Common" }, -- 4 детали, без анимаций
		{ skin = "Galaxy", name = "Galaxy", rarity = "Mythic", source = PASS_FINALE }, -- PASS ONLY — финал Battle Pass, не в кейсах
		{ skin = "Whirlwind", name = "Whirlwind", rarity = "Legendary" }, -- v5-эффект + 12 деталей, 9 анимаций
		{ skin = "Gingerbread", name = "Gingerbread", rarity = "Rare" }, -- 7 деталей, бегущие огни
		{ skin = "Kitsune", name = "Kitsune", rarity = "Epic" }, -- 9 деталей, 6 анимаций (Orbit/Pulse/Sway)
		{ skin = "Void", name = "Void", rarity = "Mythic" }, -- решение Daniil 24.11
		{ skin = "CottonCandy", name = "Cotton Candy", rarity = "Epic" }, -- 10 деталей, 6 Neon, 7 анимаций
		{ skin = "HolidayLights", name = "Holiday Lights", rarity = "Epic" }, -- 11 деталей, 7 Neon, гирлянда Chase
	},
	Fang = {
		{ skin = "Rift", name = "Rift", rarity = "Epic" }, -- masterpiece-модель, 6 анимаций, эффект снят (Daniil 24.11)
		{ skin = "Legion", name = "Legion", rarity = "Rare" }, -- 6 деталей, 2 анимации, эффект снят
		{ skin = "CandyCane", name = "Candy Cane", rarity = "Rare" }, -- 7 деталей, 3 анимации
		{ skin = "Medusa", name = "Medusa", rarity = "Epic" }, -- 11 деталей, 5 Neon, 7 анимаций
		{ skin = "Sunset", name = "Sunset", rarity = "Rare" }, -- 7 деталей, 3 анимации
		{ skin = "SpiderQueen", name = "Spider Queen", rarity = "Mythic" }, -- решение Daniil 24.11
		{ skin = "SweetTeddy", name = "Sweet Teddy", rarity = "Mythic" }, -- решение Daniil 24.11
		{ skin = "PumpkinKing", name = "Pumpkin King", rarity = "Rare" }, -- 7 деталей, 4 анимации
	},
	Tactical = {
		{ skin = "Ripper", name = "Ripper", rarity = "Legendary" }, -- masterpiece «бензопила»: 13 деталей, 7 Neon, бегущая цепь
		{ skin = "Mummy", name = "Mummy", rarity = "Mythic" }, -- решение Daniil 24.11
		{ skin = "RoboClaw", name = "Robo Claw", rarity = "Epic" }, -- 12 деталей, 5 Neon, 8 анимаций
		{ skin = "Kraken", name = "Kraken", rarity = "Epic" }, -- 10 деталей, 7 анимаций (щупальца)
	},
	RoyalStiletto = {
		{ skin = "Chandelier", name = "Chandelier", rarity = "Legendary" }, -- masterpiece «люстра»: свечи, хрусталь, 5 анимаций
		{ skin = "Unicorn", name = "Unicorn", rarity = "Legendary" }, -- v5-эффект в игре
		{ skin = "Phoenix", name = "Phoenix Feather", rarity = "Epic" }, -- 10 деталей, 6 анимаций
		{ skin = "Gargoyle", name = "Gargoyle", rarity = "Mythic" }, -- решение Daniil 24.11
		{ skin = "IceQueen", name = "Ice Queen", rarity = "Rare" }, -- 8 деталей, 4 анимации
		{ skin = "Cupid", name = "Cupid", rarity = "Rare" }, -- 8 деталей, 5 анимаций, 2 Neon
		{ skin = "WishingStar", name = "Wishing Star", rarity = "Rare" }, -- 9 деталей, 5 анимаций
		{ skin = "PoisonApple", name = "Poison Apple", rarity = "Rare" }, -- 7 деталей, 3 анимации
	},
	TwinFang = {
		{ skin = "AmethystFrost", name = "Amethyst Frost", rarity = "Common" }, -- перекраска Rainbow Crystal, 6 деталей, эффект v6 выключен
		{ skin = "RoseOpal", name = "Rose Opal", rarity = "Common" }, -- перекраска Rainbow Crystal
		{ skin = "Aurora", name = "Aurora", rarity = "Common" }, -- перекраска Rainbow Crystal
		{ skin = "BlackOpal", name = "Black Opal", rarity = "Common" }, -- перекраска Rainbow Crystal
		{ skin = "FireIce", name = "Fire & Ice", rarity = "Epic" }, -- 13 деталей, 9 анимаций
		{ skin = "SunMoon", name = "Sun & Moon", rarity = "Rare" }, -- 7 деталей, 3 анимации
		{ skin = "BatWings", name = "Bat Wings", rarity = "Epic" }, -- 11 деталей, 8 анимаций (крылья)
		{ skin = "OceanWave", name = "Ocean Wave", rarity = "Rare" }, -- 8 деталей, 5 анимаций
		{ skin = "PlasmaStaff", name = "Plasma Staff", rarity = "Common" }, -- 6 деталей, 2 анимации
	},
	Dragon = {
		{ skin = "SugarRush", name = "Sugar Rush", rarity = "Legendary" }, -- одобренный зонный эффект 4n
		{ skin = "Surprise", name = "Surprise", rarity = "Common" }, -- 6 деталей, 2 анимации
		{ skin = "Toxic", name = "Toxic", rarity = "Mythic" }, -- решение Daniil 24.11
		{ skin = "FrostDemon", name = "Frost Demon", rarity = "Legendary" }, -- одобренный зонный эффект F1
		{ skin = "Boo", name = "Boo", rarity = "Legendary" }, -- одобренный зонный эффект B2
		{ skin = "Sakura", name = "Sakura", rarity = "Mythic" }, -- решение Daniil 24.11
		{ skin = "Firework", name = "Firework", rarity = "Epic" }, -- 15 деталей, 13 Neon, 11 анимаций — самая богатая модель без эффекта
		{ skin = "ZombieHand", name = "Zombie Hand", rarity = "Rare" }, -- 7 деталей, 4 анимации
		{ skin = "NeonJellyfish", name = "Neon Jellyfish", rarity = "Rare" }, -- 9 деталей, 5 Neon, 5 анимаций
		{ skin = "JingleBells", name = "Jingle Bells", rarity = "Mythic" }, -- решение Daniil 24.11
	},
	Tanto = {
		{ skin = "ChristmasTree", name = "Christmas Tree", rarity = "Mythic" }, -- решение Daniil 24.11
	},
	Hunter = {
		{ skin = "Outlaw", name = "Outlaw", rarity = "Common" }, -- 7 деталей, 3 анимации, простая форма
		{ skin = "Corsair", name = "Corsair", rarity = "Rare" }, -- 8 деталей, 4 анимации
		{ skin = "Mammoth", name = "Mammoth", rarity = "Common" }, -- 6 деталей, 2 анимации
		{ skin = "Antler", name = "Antler", rarity = "Mythic" }, -- решение Daniil 24.11
		{ skin = "Honeyhunter", name = "Honeyhunter", rarity = "Mythic" }, -- решение Daniil 24.11
		{ skin = "Vampire", name = "Vampire", rarity = "Mythic" }, -- решение Daniil 24.11
		{ skin = "SnowGlobe", name = "Snow Globe", rarity = "Rare" }, -- 8 деталей, 4 анимации
		{ skin = "Champion", name = "Champion", rarity = "Common" }, -- 6 деталей, 1 Neon
		{ skin = "EyeMonster", name = "Eye Monster", rarity = "Epic" }, -- 12 деталей, 5 Neon, 8 анимаций
		{ skin = "UFO", name = "UFO", rarity = "Epic" }, -- 10 деталей, 6 анимаций
	},
} :: { [string]: { { skin: string, name: string, rarity: Rarity, source: Source? } } }

-- (устарело с economy_v1) предложение vfx-b2 23.11 — редкости уже выставлены выше; флаг оставлен выключенным.
LoadoutConfig.SkinRarityV6Apply = false
LoadoutConfig.SkinRarityV6 = {} :: { [string]: { [string]: Rarity } }

LoadoutConfig.SkinSep = "@" -- = KnifeModel.key

function LoadoutConfig.skinItemId(knifeId: string, skin: string?): string
	return if skin and skin ~= "" then knifeId .. LoadoutConfig.SkinSep .. skin else knifeId
end

for _, knife in LoadoutConfig.Items.Knife do
	-- базовая модель ножа: всегда есть и бесплатна («снять скин»)
	table.insert(LoadoutConfig.Items.Skin, {
		id = knife.id,
		name = "Default",
		rarity = "Common",
		source = shop(0, 0),
		default = true,
		knife = knife.id,
	})
	for _, m in LoadoutConfig.SkinModels[knife.id] or {} do
		table.insert(LoadoutConfig.Items.Skin, {
			id = LoadoutConfig.skinItemId(knife.id, m.skin),
			name = m.name,
			rarity = m.rarity,
			source = m.source
				or (if EconomyConfig.isRobuxSkin(LoadoutConfig.skinItemId(knife.id, m.skin)) then ROBUX_ONLY else nil)
				or { kind = "Case", note = LoadoutConfig.SkinCaseNote[m.rarity] },
			knife = knife.id,
			tier = "Rare+",
		})
	end
end

-- Фильтры над сеткой (RA: «All / Revolver / Event», у Kill FX — «All / Event»).
LoadoutConfig.Filters = {
	Knife = { "All", "Knife", "Event" },
	Skin = { "All", "Skin", "Event" },
	KillFx = { "All", "Event" },
} :: { [string]: { string } }

LoadoutConfig.Defaults = { Knife = "Kunai", Skin = "Kunai", KillFx = "Default" } :: { [string]: string }

-- Studio: всё куплено (проверка выбора без экономики). false — видно настоящие цены/замки.
LoadoutConfig.StudioOwnsAll = false
-- Studio: стартовые монеты/гемы для проверки покупок (профиль в Studio не сохраняется). В игре не действует.
LoadoutConfig.StudioGrant = { coins = 20000, gems = 200 }

-- Открытие экрана: клавиша (ПК) и геймпад. В RA Loadout — экран лобби; лобби у нас нет → в любое время.
LoadoutConfig.OpenKey = Enum.KeyCode.B
LoadoutConfig.OpenPad = Enum.KeyCode.ButtonY

-- Kill FX превью (манекен перед камерой): повтор каждые N с, −/+ — шаг приближения.
LoadoutConfig.PreviewReplayEvery = 3.2
LoadoutConfig.PreviewZoomStep = 0.15
LoadoutConfig.PreviewZoomMin = 0.7
LoadoutConfig.PreviewZoomMax = 1.45

local byId: { [string]: { [string]: Item } } = {}
for kind, list in LoadoutConfig.Items do
	local map = {}
	for _, item in list do
		map[item.id] = item
	end
	byId[kind] = map
end

function LoadoutConfig.get(kind: string, id: string): Item?
	local map = byId[kind]
	return map and map[id]
end

return LoadoutConfig
