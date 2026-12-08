--!strict
-- Battle Pass (UI v4 этап 7, docs/reports/ui_v4_stage7.md; RA_UI_SPEC B5 / E6). Владелец: coder (bpass).
-- Сезон, тиры, Pass XP, цены за Robux (id — ПЛЕЙСХОЛДЕРЫ в EconomyConfig.DevProducts), награды FREE / PASS.
-- Баланс меняется здесь, без кода. Награда: { kind = "coins"|"gems"|"case"|"skin", amount?, id? }.

export type Reward = { kind: string, amount: number?, id: string? }
export type Tier = { free: Reward?, prem: Reward? }

local PassConfig = {}

-- Сезон. endsAt — UTC (os.time). Новый сезон = новый номер: прогресс и награды старого сбрасываются (PassLogic.sanitize).
PassConfig.Season = {
	number = 1,
	name = "Season 1 · Cold Steel", -- RA: «Season 1 · High Noon»
	endsAt = 1798761600, -- 2027-01-01 00:00 UTC
}

PassConfig.Tiers = 50
PassConfig.XpPerTier = 1000

-- Pass XP за действия (RA: «+80 a win · +120 a task»). match — за любой доигранный матч (не победа),
-- win — за 1-е место (вместо match). quest — за каждую забранную награду задания (событие от системы заданий).
PassConfig.Xp = { match = 30, win = 80, quest = 120 }

-- Покупки (ключи EconomyConfig.DevProducts). Пасс — Developer Product, а не Game Pass: пасс сезонный и дарится.
PassConfig.Products = {
	Premium = "BattlePass", -- R$ 399
	Tier1 = "BattlePassTier1", -- R$ 29
	Tier10 = "BattlePassTier10", -- R$ 199
}
PassConfig.TierPack = { Tier1 = 1, Tier10 = 10 } :: { [string]: number }

-- Финальная награда PASS ONLY (economy_v1, 30.11): Mythic «Kunai@Galaxy» (v5-эффект «галактика») — эксклюзив сезона 1:
-- в LoadoutConfig source = Unobtainable («Battle Pass Season 1 · Tier 50»), в кейсы/Limited/витрины не попадает
-- (как RA: «MYTHIC KARAMBIT · PASS ONLY · Galaxy»).
PassConfig.Finale = { kind = "skin", id = "Kunai@Galaxy" }
PassConfig.FinaleText = {
	tag = "PASS ONLY",
	desc = "A pass reward on every tier, rarer as you climb.\nBuy now and claim the %d you already earned.",
	descNone = "A pass reward on every tier, rarer as you climb.\nBuy now and claim every tier you reach.",
}

-- Вид наград: редкость (цвет карточки и ромба мини-карты). Кейсы — по своей редкости, монеты — серые.
PassConfig.CaseRarity = { Rookie = "Rare", Crown = "Legendary", Nebula = "Mythic", Ronin = "Mythic" } :: { [string]: string }
PassConfig.KindRarity = { coins = "Common", gems = "Epic" } :: { [string]: string }

local function coins(n: number): Reward
	return { kind = "coins", amount = n }
end
local function gems(n: number): Reward
	return { kind = "gems", amount = n }
end
local function case(id: string): Reward
	return { kind = "case", id = id, amount = 1 }
end
local function skin(id: string): Reward
	return { kind = "skin", id = id }
end

-- PASS (economy_v1): скины растут по редкости к концу сезона (Common → Rare → Epic → Legendary → финал Mythic),
-- между ними кейсы, монеты, гемы. Скины трека (кроме финала) есть и в кейсах — дубликат даёт монеты (ShopLogic.grant).
local PREM: { [number]: Reward } = {
	[1] = skin("Kunai@Mecha"), [2] = coins(150), [3] = coins(200), [4] = case("Rookie"), [5] = case("Crown"),
	[6] = coins(200), [7] = skin("TwinFang@Aurora"), [8] = gems(10), [9] = coins(250), [10] = skin("Hunter@Corsair"),
	[11] = coins(250), [12] = case("Rookie"), [13] = gems(15), [14] = coins(300), [15] = skin("Fang@Legion"),
	[16] = case("Crown"), [17] = coins(300), [18] = gems(20), [19] = coins(300), [20] = skin("Kunai@Kitsune"),
	[21] = coins(350), [22] = case("Rookie"), [23] = gems(20), [24] = coins(350), [25] = skin("Fang@Medusa"),
	[26] = case("Crown"), [27] = coins(400), [28] = gems(25), [29] = coins(400), [30] = skin("TwinFang@FireIce"),
	[31] = coins(400), [32] = case("Nebula"), [33] = gems(30), [34] = coins(450), [35] = skin("Hunter@UFO"),
	[36] = case("Crown"), [37] = coins(450), [38] = gems(30), [39] = coins(500), [40] = skin("Kunai@Grave"),
	[41] = coins(500), [42] = case("Nebula"), [43] = gems(40), [44] = coins(500), [45] = skin("RoyalStiletto@Chandelier"),
	[46] = case("Ronin"), [47] = coins(600), [48] = gems(50), [49] = case("Nebula"),
	[50] = { kind = PassConfig.Finale.kind, id = PassConfig.Finale.id },
}

-- FREE: монеты и Daily Case (Rookie) каждые 5 тиров; 50 — Crown.
-- econ-audit 30.11: как RA 10_battlepass — монеты чередуются 75 / 50 по монетным тирам (кейсы не считаются):
-- тир 2 → 50, 3 → 75, 4 → 50, 5 → Daily Case, 6 → 75, 7 → 50 (тир 1 у RA закрыт кнопкой CLAIM — сумма не видна).
-- Рост +25 за каждые 10 тиров — НЕТ ДАННЫХ RA (у RA видны только тиры 1–7).
local function freeReward(t: number): Reward
	if t == PassConfig.Tiers then
		return case("Crown")
	elseif t % 5 == 0 then
		return case("Rookie")
	end
	local k = t - t // 5 -- номер монетного тира (тиры-кейсы пропущены)
	local base = if k % 2 == 1 then 75 else 50
	return coins(base + 25 * (t // 10))
end

PassConfig.Track = {} :: { Tier }
for t = 1, PassConfig.Tiers do
	PassConfig.Track[t] = { free = freeReward(t), prem = PREM[t] }
end

-- Ромбы-вехи мини-карты сезона (тиры заметных наград PASS). Финал — большой красный ромб.
PassConfig.Milestones = { 5, 10, 15, 20, 25, 30, 35, 40, 45, 50 }

-- Лента: тиров на страницу (RA: 7), лимит запросов Claim.
PassConfig.PageSize = 7
PassConfig.ClaimRate = { count = 8, window = 2 }

return PassConfig
