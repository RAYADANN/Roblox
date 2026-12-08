--!strict
-- Схема профиля игрока. Единственный источник правды для персистентных данных.

export type UpgradeLevels = { [string]: number }

-- Loadout (ui_loadout_v1): выбранные нож / скин / Kill FX и купленное owned[kind][id] (kind = Knife | Skin | KillFx).
export type LoadoutData = {
	knife: string,
	skin: string, -- скин текущего ножа (зеркало skins[knife])
	skins: { [string]: string }?, -- skins_system_v1: скин каждого ножа ("Kunai@Grave"; нет — базовая модель)
	killFx: string,
	owned: { [string]: { [string]: boolean } },
}

-- Кейсы: owned[caseId] = N; dailyDay — день последнего бесплатного Daily (CaseLogic.dailyDay); pity[caseId] — открытий подряд
-- без гарантированной редкости; opened — всего открыто.
export type CasesData = {
	owned: { [string]: number },
	dailyDay: number,
	pity: { [string]: number },
	opened: number,
}

-- Магазин: pending[productId] — намерение Robux-покупки (что брал, кому подарок); bought[offer] — сколько раз куплено.
export type ShopData = {
	pending: { [string]: { offer: string, giftTo: number?, at: number } },
	bought: { [string]: number },
}

export type PlayerData = {
	coins: number,
	gems: number,
	rebirths: number,
	upgrades: UpgradeLevels,
	firstSessionComplete: boolean,
	loadout: LoadoutData,
	-- Настройки игрока (UI v4 этап 4): форма и значения по умолчанию — shared/settings/SettingsSchema (sanitize).
	-- nil/старая версия — SettingsServer подставит значения по умолчанию.
	settings: { [string]: any }?,
	-- Экономика (UI v4 этап 5, eco_stage5_backend): кейсы, магазин, подаренные пассы, кэш PurchaseId.
	cases: CasesData,
	shop: ShopData,
	passes: { [string]: boolean }, -- пассы, полученные подарком (DoubleCoins / VIP); купленные — проверка Game Pass
	purchaseIds: { string }, -- последние PurchaseId (идемпотентность ProcessReceipt), EconomyConfig.PurchaseCacheSize
	-- Задания и уровни (UI v4 этап 6): форма quests — shared/quests/QuestLogic.State (nil/старое — sanitize сам).
	quests: { [string]: any }?,
	level: number?,
	xp: number?,
	-- Battle Pass (UI v4 этап 7): форма — shared/pass/PassLogic.State { season, xp, premium, free, prem };
	-- nil / другой сезон — PassServer сбрасывает сам (PassLogic.sanitize).
	bpass: { [string]: any }?,
	-- Ranked (UI v4 этап 8): форма — shared/ranked/RankedLogic.State { season, elo, matches, wins, best, passSeason,
	-- free, pass, q, qc, pend … }; nil / другой сезон — RankedServer сбрасывает сам (RankedLogic.sanitize).
	ranked: { [string]: any }?,
	-- Лидерборды лобби (coder-lb 30.11): { robux, playtime (с), kills, wins } — форма shared/lobbyhub/LeaderStats (ensure).
	stats: { [string]: number }?,
	-- ui-freeskin 01.12: награда окна FREE EPIC SKIN уже получена (EconomyConfig.FreeSkin; nil — нет).
	freeSkin: boolean?,
}

local TEMPLATE: PlayerData = {
	coins = 500,
	gems = 0,
	rebirths = 0,
	upgrades = {},
	firstSessionComplete = false,
	loadout = {
		knife = "Kunai",
		skin = "Kunai",
		skins = {},
		killFx = "Default",
		owned = { Knife = {}, Skin = {}, KillFx = {} },
	},
	cases = { owned = {}, dailyDay = 0, pity = {}, opened = 0 },
	shop = { pending = {}, bought = {} },
	passes = {},
	purchaseIds = {},
}

return {
	TEMPLATE = TEMPLATE,
}
