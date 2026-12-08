--!strict
-- Кейсы (UI v4 этап 5; RA B3/E4: Daily / Royal / Holo / Shogun → у нас Rookie / Crown / Nebula / Ronin).
-- Состав — предметы LoadoutConfig по редкостям (пул собирает CaseLogic.buildPools); шансы — по редкости,
-- внутри редкости предмет равновероятен. Редкость без предметов выпадает из таблицы (шансы нормируются).
-- economy_v1 (30.11, docs/economy_v1.md): цены и шансы как в RA (Daily/Royal/Holo/Shogun: 1,200/4,000/9,000/20,000 монет,
-- 12/40/90/200 гемов; Mythic 0.5 / 2 / 5 / 10 %). В кейсах только скины ножей (решение Daniil 30.11).
-- econ-audit 30.11 (docs/reports/economy_audit.md): RA точно — цены, Mythic Daily 0.5 / Holo 5 / Shogun 10 %, редкость кейса.
-- НЕТ ДАННЫХ RA (у RA видна только строка MYTHIC): Mythic Royal 2 %, все Common/Rare/Epic/Legendary %, pity.

export type Rarity = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic"
export type Case = {
	id: string,
	name: string,
	rarity: Rarity, -- редкость самого кейса (цвет карточки / подпись RARE·LEGENDARY·MYTHIC)
	coins: number, -- цена в монетах
	gems: number, -- цена в гемах
	odds: { [string]: number }, -- % по редкости (сумма 100)
	pity: { rarity: Rarity, after: number }?, -- гарантия: не выпало rarity+ за after-1 открытий → следующее rarity+
	-- (счётчик по кейсу — профиль cases.pity[caseId], сбрасывается при rarity+; Daniil одобрил 22.11: Legendary+)
	order: number,
}

local CasesConfig = {}

CasesConfig.List = {
	{
		id = "Rookie", -- RA Daily: бесплатный раз в сутки (EconomyConfig.DailyCase)
		name = "Rookie Case",
		rarity = "Rare",
		coins = 1200,
		gems = 12,
		odds = { Common = 40, Rare = 40, Epic = 15, Legendary = 4.5, Mythic = 0.5 },
		pity = { rarity = "Legendary", after = 30 }, -- Legendary+ 5 %: без гарантии 29 промахов подряд ≈ 23 %
		order = 1,
	},
	{
		id = "Crown", -- RA Royal
		name = "Crown Case",
		rarity = "Legendary",
		coins = 4000,
		gems = 40,
		odds = { Rare = 45, Epic = 35, Legendary = 18, Mythic = 2 },
		pity = { rarity = "Legendary", after = 10 }, -- Legendary+ 20 %: 9 промахов подряд ≈ 13 %
		order = 2,
	},
	{
		id = "Nebula", -- RA Holo
		name = "Nebula Case",
		rarity = "Mythic",
		coins = 9000,
		gems = 90,
		odds = { Epic = 45, Legendary = 50, Mythic = 5 },
		pity = { rarity = "Legendary", after = 4 }, -- Legendary+ 55 %: 3 промаха подряд ≈ 9 %
		order = 3,
	},
	{
		id = "Ronin", -- RA Shogun
		name = "Ronin Case",
		rarity = "Mythic",
		coins = 20000,
		gems = 200,
		odds = { Epic = 30, Legendary = 60, Mythic = 10 },
		pity = { rarity = "Legendary", after = 3 }, -- Legendary+ 70 %: 2 промаха подряд ≈ 9 %
		order = 4,
	},
} :: { Case }

-- Какие предметы LoadoutConfig идут в кейсы: только скины ножей (решение Daniil 30.11: ножи — за монеты в Loadout,
-- Kill FX — за монеты/гемы, как в RA). Предметы по умолчанию и эксклюзивы (event / Unobtainable: финал пасса) — никогда.
CasesConfig.PoolKinds = { "Skin" }

-- Открытие за раз: ×1 или ×3 (RA).
CasesConfig.OpenCounts = { 1, 3 }
CasesConfig.MaxStack = 999 -- предел кейсов одного вида в инвентаре

-- Лента рулетки для клиента: Tiles плиток, выигрыш — на позиции WinIndex (1-based), остальное — случайно по тем же шансам.
CasesConfig.Tiles = 48
CasesConfig.WinIndex = 40

local byId: { [string]: Case } = {}
for _, c in CasesConfig.List do
	byId[c.id] = c
end

function CasesConfig.get(id: string): Case?
	return byId[id]
end

return CasesConfig
