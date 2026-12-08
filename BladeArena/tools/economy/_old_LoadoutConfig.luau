--!strict
-- Каталог экрана Loadout (как в Revolver Arena: вкладки KNIVES / SKINS / KILL FX). Владелец: ui (через lead).
-- Редкости и цены — ПРЕДЛОЖЕНИЕ ui, ждут решения Daniil (docs/reports/ui_loadout_v1.md §6).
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
local DAILY_CASE: Source = { kind = "Case", note = "Drops from the Daily Case" }

-- Цены по редкости (как KILL FX в RA: Legendary 6,000 / 60, Mythic 12,000 / 120).
LoadoutConfig.Price = {
	Common = { coins = 1000, gems = 10 },
	Rare = { coins = 2500, gems = 25 },
	Epic = { coins = 4000, gems = 40 },
	Legendary = { coins = 6000, gems = 60 },
	Mythic = { coins = 12000, gems = 120 },
}
local P = LoadoutConfig.Price

-- Порядок в сетке задаёт сортировка экрана (надетый → купленные → по редкости), здесь — порядок внутри редкости.
LoadoutConfig.Items = {
	Knife = {
		{ id = "Kunai", name = "Kunai", rarity = "Common", source = shop(0, 0), default = true },
		{ id = "Tactical", name = "Tactical", rarity = "Common", source = shop(P.Common.coins, P.Common.gems) },
		{ id = "Hunter", name = "Hunter", rarity = "Rare", source = shop(P.Rare.coins, P.Rare.gems) },
		{ id = "Tanto", name = "Tanto", rarity = "Rare", source = DAILY_CASE },
		{ id = "Fang", name = "Fang", rarity = "Epic", source = shop(P.Epic.coins, P.Epic.gems) },
		{ id = "TwinFang", name = "Twin Fang", rarity = "Epic", source = DAILY_CASE },
		{ id = "RoyalStiletto", name = "Royal Stiletto", rarity = "Legendary", source = shop(P.Legendary.coins, P.Legendary.gems) },
		{
			id = "Dragon",
			name = "Dragon",
			rarity = "Mythic",
			event = true,
			source = { kind = "Unobtainable", note = "Launch 2026 event · Top 3 of the event board" },
		},
	} :: { Item },
	-- Модельные скины: заполняется ниже из SkinModels (+ базовая модель каждого ножа, бесплатно).
	Skin = {} :: { Item },
	-- Kill FX: имена шаблонов ReplicatedStorage.Assets.Vfx.KillFx (vfx, переделка «как в RA», 20.11). Default = смерть combat v1.
	KillFx = {
		{ id = "Default", name = "Default", rarity = "Common", source = shop(0, 0), default = true },
		{ id = "Midas", name = "Midas", rarity = "Legendary", source = shop(P.Legendary.coins, P.Legendary.gems) },
		{ id = "Derez", name = "Derez", rarity = "Legendary", source = shop(P.Legendary.coins, P.Legendary.gems) },
		{ id = "Petals", name = "Petals", rarity = "Legendary", source = DAILY_CASE },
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
-- ВРЕМЕННО: редкости/цены (Daniil определит позже); все 5 скинов куная — класс «Rare+» (своя модель).
LoadoutConfig.SkinModels = {
	Kunai = {
		{ skin = "Grave", name = "Grave", rarity = "Legendary" }, -- ВРЕМЕННО (lead 21.11)
		{ skin = "Mecha", name = "Mecha", rarity = "Rare" },
		{ skin = "Oni", name = "Oni", rarity = "Mythic" }, -- Mythic — решение Daniil 24.11, цена временно P.Mythic (было Epic)
		{ skin = "Abyss", name = "Abyss", rarity = "Legendary" },
		{ skin = "Celestial", name = "Celestial", rarity = "Legendary" },
		{ skin = "Galaxy", name = "Galaxy", rarity = "Legendary" }, -- v2, ВРЕМЕННО
		{ skin = "Whirlwind", name = "Whirlwind", rarity = "Legendary" }, -- masterpiece, ВРЕМЕННО
		-- v4 final A (одобрены Daniil), Epic — ВРЕМЕННО
		{ skin = "Gingerbread", name = "Gingerbread", rarity = "Epic" },
		{ skin = "Kitsune", name = "Kitsune", rarity = "Epic" },
		{ skin = "Void", name = "Void", rarity = "Mythic" }, -- Mythic — решение Daniil 24.11, цена временно P.Mythic (было Epic)
		{ skin = "CottonCandy", name = "Cotton Candy", rarity = "Epic" },
		{ skin = "HolidayLights", name = "Holiday Lights", rarity = "Epic" },
	},
	Fang = {
		{ skin = "Rift", name = "Rift", rarity = "Epic" }, -- v2, ВРЕМЕННО
		{ skin = "Legion", name = "Legion", rarity = "Epic" }, -- v2, ВРЕМЕННО
		-- v4 final B (одобрены Daniil), Epic — ВРЕМЕННО
		{ skin = "CandyCane", name = "Candy Cane", rarity = "Epic" },
		{ skin = "Medusa", name = "Medusa", rarity = "Epic" },
		{ skin = "Sunset", name = "Sunset", rarity = "Epic" },
		{ skin = "SpiderQueen", name = "Spider Queen", rarity = "Mythic" }, -- Mythic — решение Daniil 24.11, цена временно P.Mythic (было Epic)
		{ skin = "SweetTeddy", name = "Sweet Teddy", rarity = "Mythic" }, -- Mythic — решение Daniil 24.11, цена временно P.Mythic (было Epic)
		{ skin = "PumpkinKing", name = "Pumpkin King", rarity = "Epic" },
	},
	Tactical = {
		{ skin = "Ripper", name = "Ripper", rarity = "Legendary" }, -- masterpiece, ВРЕМЕННО
		-- Tactical v2 (assemble 23.11), Epic — ВРЕМЕННО
		{ skin = "Mummy", name = "Mummy", rarity = "Mythic" }, -- Mythic — решение Daniil 24.11, цена временно P.Mythic (было Epic)
		{ skin = "RoboClaw", name = "Robo Claw", rarity = "Epic" },
		{ skin = "Kraken", name = "Kraken", rarity = "Epic" },
	},
	RoyalStiletto = {
		{ skin = "Chandelier", name = "Chandelier", rarity = "Legendary" }, -- masterpiece, ВРЕМЕННО
		{ skin = "Unicorn", name = "Unicorn", rarity = "Legendary" }, -- masterpiece, ВРЕМЕННО
		-- v3 final (одобрены Daniil 23.11), Epic — ВРЕМЕННО
		{ skin = "Phoenix", name = "Phoenix Feather", rarity = "Epic" },
		{ skin = "Gargoyle", name = "Gargoyle", rarity = "Mythic" }, -- Mythic — решение Daniil 24.11, цена временно P.Mythic (было Epic)
		-- v4 final C (одобрены Daniil), Epic — ВРЕМЕННО
		{ skin = "IceQueen", name = "Ice Queen", rarity = "Epic" },
		{ skin = "Cupid", name = "Cupid", rarity = "Epic" },
		{ skin = "WishingStar", name = "Wishing Star", rarity = "Epic" },
		{ skin = "PoisonApple", name = "Poison Apple", rarity = "Epic" },
	},
	TwinFang = { -- Rainbow Crystal A..D (одобрены 21.11 19:03), Epic — ВРЕМЕННО
		{ skin = "AmethystFrost", name = "Amethyst Frost", rarity = "Epic" },
		{ skin = "RoseOpal", name = "Rose Opal", rarity = "Epic" },
		{ skin = "Aurora", name = "Aurora", rarity = "Epic" },
		{ skin = "BlackOpal", name = "Black Opal", rarity = "Epic" },
		-- v3 final (одобрен Daniil 23.11), Epic — ВРЕМЕННО
		{ skin = "FireIce", name = "Fire & Ice", rarity = "Epic" },
		-- v4 final C (одобрены Daniil), Epic — ВРЕМЕННО
		{ skin = "SunMoon", name = "Sun & Moon", rarity = "Epic" },
		{ skin = "BatWings", name = "Bat Wings", rarity = "Epic" },
		{ skin = "OceanWave", name = "Ocean Wave", rarity = "Epic" },
		{ skin = "PlasmaStaff", name = "Plasma Staff", rarity = "Epic" },
	},
	Dragon = { -- Dragon v2 (одобрены 21.11), Epic 4000/40 — ВРЕМЕННО
		{ skin = "SugarRush", name = "Sugar Rush", rarity = "Epic" },
		{ skin = "Surprise", name = "Surprise", rarity = "Epic" },
		{ skin = "Toxic", name = "Toxic", rarity = "Mythic" }, -- Mythic — решение Daniil 24.11, цена временно P.Mythic (было Epic)
		{ skin = "FrostDemon", name = "Frost Demon", rarity = "Epic" },
		{ skin = "Boo", name = "Boo", rarity = "Epic" },
		-- v4 final A (одобрены Daniil), Epic — ВРЕМЕННО
		{ skin = "Sakura", name = "Sakura", rarity = "Mythic" }, -- Mythic — решение Daniil 24.11, цена временно P.Mythic (было Epic)
		{ skin = "Firework", name = "Firework", rarity = "Epic" },
		{ skin = "ZombieHand", name = "Zombie Hand", rarity = "Epic" },
		-- v4 final B (одобрены Daniil), Epic — ВРЕМЕННО
		{ skin = "NeonJellyfish", name = "Neon Jellyfish", rarity = "Epic" },
		{ skin = "JingleBells", name = "Jingle Bells", rarity = "Mythic" }, -- Mythic — решение Daniil 24.11, цена временно P.Mythic (было Epic)
	},
	Tanto = { -- masterpiece «Ёлка» (одобрен Daniil), Legendary — ВРЕМЕННО
		{ skin = "ChristmasTree", name = "Christmas Tree", rarity = "Mythic" }, -- Mythic — решение Daniil 24.11, цена временно P.Mythic (было Legendary)
	},
	Hunter = { -- Hunter skins v1 (одобрены Daniil), Epic — ВРЕМЕННО
		{ skin = "Outlaw", name = "Outlaw", rarity = "Epic" },
		{ skin = "Corsair", name = "Corsair", rarity = "Epic" },
		{ skin = "Mammoth", name = "Mammoth", rarity = "Epic" },
		{ skin = "Antler", name = "Antler", rarity = "Mythic" }, -- Mythic — решение Daniil 24.11, цена временно P.Mythic (было Epic)
		{ skin = "Honeyhunter", name = "Honeyhunter", rarity = "Mythic" }, -- Mythic — решение Daniil 24.11, цена временно P.Mythic (было Epic)
		-- Hunter v2 (assemble 23.11), Epic — ВРЕМЕННО
		{ skin = "Vampire", name = "Vampire", rarity = "Mythic" }, -- Mythic — решение Daniil 24.11, цена временно P.Mythic (было Epic)
		{ skin = "SnowGlobe", name = "Snow Globe", rarity = "Epic" },
		{ skin = "Champion", name = "Champion", rarity = "Epic" },
		{ skin = "EyeMonster", name = "Eye Monster", rarity = "Epic" },
		{ skin = "UFO", name = "UFO", rarity = "Epic" },
	},
} :: { [string]: { { skin: string, name: string, rarity: Rarity, source: Source? } } }

-- ПРЕДЛОЖЕНИЕ vfx-b2 (23.11, docs/reports/vfx_knife_v6.md): новые редкости для скинов с эффектами v6. НЕ ПРИМЕНЕНО.
-- Применить: SkinRarityV6Apply = true (после «да» Daniil; вместе с KnifeFxV5.V6_ENABLED = true). Цена берётся из P[rarity].
LoadoutConfig.SkinRarityV6Apply = false
LoadoutConfig.SkinRarityV6 = {
	-- Ripper (Tactical), Chandelier (RoyalStiletto), Rift и Legion (Fang) убраны из предложения: без эффектов, решение Daniil 24.11.
	-- Их редкость остаётся как в SkinModels. Было: Ripper/Chandelier → Mythic, Rift/Legion → Legendary.
	TwinFang = { AmethystFrost = "Legendary", RoseOpal = "Legendary", Aurora = "Legendary", BlackOpal = "Legendary" }, -- было Epic
	Dragon = { FrostDemon = "Legendary", SugarRush = "Legendary", Boo = "Legendary" }, -- было Epic
} :: { [string]: { [string]: Rarity } }
if LoadoutConfig.SkinRarityV6Apply then
	for knifeId, map in LoadoutConfig.SkinRarityV6 do
		for _, m in LoadoutConfig.SkinModels[knifeId] or {} do
			if map[m.skin] then
				m.rarity = map[m.skin]
			end
		end
	end
end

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
		local price = P[m.rarity] or P.Rare
		table.insert(LoadoutConfig.Items.Skin, {
			id = LoadoutConfig.skinItemId(knife.id, m.skin),
			name = m.name,
			rarity = m.rarity,
			source = m.source or shop(price.coins, price.gems),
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
