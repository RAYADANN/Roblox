--!strict
-- Уровни игрока (UI v4 этап 6, RA C8/E2). Сервер — авторитет (server/quests/LevelServer); HUD показывает.
-- Формула нужного XP, XP за действия, кейс-«витрина» уровня (цвет полосы XP и «GOLD CASE» в RA) и рулетка награды.

export type Tile = { kind: string, amount: number, rarity: string, case: string? } -- kind: "coin" | "case"

local LevelConfig = {}

-- XP до следующего уровня: round5(base + lin·L + quad·L²).
-- econ-audit 30.11: кривая RA 5·L² − 5·L + 20 — точно проходит через 3 точки RA: L9 → 380 (27_match_hud «370 / 380 XP»),
-- L10 → 470 (video anim_xp_levelup «5 / 470»), L12 → 680 (ra/README V1 0:31). L1 → 20, L5 → 120, L20 → 1920.
-- Было (придумано): base 60, lin 10, quad 3.5 (L9 → 435, L10 → 510).
LevelConfig.Need = { base = 20, lin = -5, quad = 5 }
LevelConfig.MaxLevel = 999

-- XP за действия (RA: +10 за убийство). Место в матче — по итогам (Results).
LevelConfig.Xp = {
	kill = 10,
	headshot = 5, -- coder-hs2: бонус за хедшот поверх kill (RA «+5 Headshot»)
	place = { 100, 60, 40 }, -- 1-е, 2-е, 3-е место
	finish = 20, -- доиграл матч (4-е место и ниже)
	quest = { daily = 50, weekly = 150, monthly = 300, playtime = 15, bonus = 0 },
}

-- «Витрина» уровня: какой кейс показывает полоса XP на уровне L (= может выпасть за переход на L+1).
-- Цикл по уровням: обычно Rookie, каждый 3-й — Crown, каждый 10-й — Nebula.
LevelConfig.CaseCycle = { "Rookie", "Rookie", "Crown", "Rookie", "Rookie", "Crown", "Rookie", "Rookie", "Crown", "Nebula" }

-- Рулетка награды (RA C8): лента Tiles плиток, выигрыш на позиции Win. Пул по весам; "featured" — кейс витрины.
LevelConfig.Roulette = {
	tiles = 34,
	win = 31,
	pool = {
		{ kind = "coin", amount = 150, rarity = "Rare", weight = 32 },
		{ kind = "coin", amount = 300, rarity = "Epic", weight = 26 },
		{ kind = "coin", amount = 500, rarity = "Epic", weight = 14 },
		{ kind = "coin", amount = 1000, rarity = "Legendary", weight = 4 },
		{ kind = "featured", amount = 1, rarity = "", weight = 24 }, -- кейс витрины уровня (редкость — у кейса)
	},
}

function LevelConfig.need(level: number): number
	local n = LevelConfig.Need
	local v = n.base + n.lin * level + n.quad * level * level
	return math.max(5, math.floor(v / 5 + 0.5) * 5)
end

function LevelConfig.caseFor(level: number): string
	local c = LevelConfig.CaseCycle
	return c[(math.max(1, level) - 1) % #c + 1]
end

return LevelConfig
