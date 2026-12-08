--!strict
-- Схема профиля игрока (ProfileStore). Единственный источник правды для персистентных данных.
-- Новые поля — только с дефолтом в TEMPLATE (Reconcile добавит их старым профилям).

export type Equipped = {
	Technique: string,
	BladeSkin: string,
	GunSkin: string,
}

export type Stats = {
	matches: number,
	wins: number,
	kills: number,
	deaths: number,
	casesOpened: number,
}

export type PlayerData = {
	version: number,
	gems: number,
	xp: number, -- XP внутри текущего уровня
	level: number,
	vip: boolean,
	ownedTechniques: { [string]: boolean },
	ownedSkins: { [string]: boolean },
	equipped: Equipped,
	stats: Stats,
	receipts: { string }, -- последние PurchaseId dev products (идемпотентность)
	firstSessionComplete: boolean,
	-- Legacy starter (UI-шаблон ещё читает coins) — не используется игрой.
	coins: number,
	rebirths: number,
	upgrades: { [string]: number },
}

local TEMPLATE: PlayerData = {
	version = 1,
	gems = 0,
	xp = 0,
	level = 1,
	vip = false,
	ownedTechniques = { ShadowStep = true },
	ownedSkins = { BladeBase = true, GunBase = true },
	equipped = { Technique = "ShadowStep", BladeSkin = "BladeBase", GunSkin = "GunBase" },
	stats = { matches = 0, wins = 0, kills = 0, deaths = 0, casesOpened = 0 },
	receipts = {},
	firstSessionComplete = false,
	coins = 0,
	rebirths = 0,
	upgrades = {},
}

return {
	TEMPLATE = TEMPLATE,
}
