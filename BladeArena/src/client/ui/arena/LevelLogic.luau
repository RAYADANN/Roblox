--!strict
-- Уровни/XP для HUD v4 — только ПОКАЗ. Система уровней — сервер (этап 6: server/quests/LevelServer): атрибуты Player
-- Level/XP/XPNeed + событие QuestEvent "levelUp" (рулетка с уже выданной наградой). Формула и «витрина» кейса —
-- общие с сервером (shared/config/LevelConfig). roll/POOL ниже — только запасная заглушка, пока атрибутов нет.
local LevelConfig = require(game:GetService("ReplicatedStorage").shared.config.LevelConfig)

export type RewardTile = { kind: string, amount: number, rarity: string, knife: string?, case: string? }

local LevelLogic = {}

-- Кейс-награда следующего уровня (цвет заливки полосы XP = цвет кейса, RA C8).
-- icon — ключ Tokens.Icon; fill — градиент заливки (верх, низ).
LevelLogic.Cases = {
	daily = { name = "ROOKIE CASE", icon = "case_daily", fillA = Color3.fromHex("#C9D3E2"), fillB = Color3.fromHex("#7D8AA0") },
	royal = { name = "CROWN CASE", icon = "case_royal", fillA = Color3.fromHex("#FFD24A"), fillB = Color3.fromHex("#F2A813") },
	holo = { name = "NEBULA CASE", icon = "case_holo", fillA = Color3.fromHex("#8AE8FF"), fillB = Color3.fromHex("#9A6BFF") },
	shogun = { name = "RONIN CASE", icon = "case_shogun", fillA = Color3.fromHex("#FF9AC8"), fillB = Color3.fromHex("#E8467E") },
}
-- id кейса (CasesConfig) → ключ Cases выше (RA Daily/Royal/Holo/Shogun = наши Rookie/Crown/Nebula/Ronin).
LevelLogic.KeyOf = { Rookie = "daily", Crown = "royal", Nebula = "holo", Ronin = "shogun" } :: { [string]: string }

function LevelLogic.need(level: number): number
	return LevelConfig.need(level)
end

-- Кейс-«витрина» уровня level (ключ Cases): тот, что может выпасть за переход на level + 1.
function LevelLogic.caseFor(level: number): string
	return LevelLogic.KeyOf[LevelConfig.caseFor(level)] or "daily"
end

-- Добавить XP: (level, xp, повышений)
function LevelLogic.add(level: number, xp: number, amount: number): (number, number, number)
	local ups = 0
	xp += amount
	while xp >= LevelLogic.need(level) do
		xp -= LevelLogic.need(level)
		level += 1
		ups += 1
	end
	return level, xp, ups
end

local POOL: { RewardTile } = {
	{ kind = "coin", amount = 250, rarity = "Rare" },
	{ kind = "coin", amount = 500, rarity = "Epic" },
	{ kind = "gem", amount = 10, rarity = "Rare" },
	{ kind = "gem", amount = 25, rarity = "Epic" },
	{ kind = "case", amount = 1, rarity = "Rare" },
	{ kind = "coin", amount = 1000, rarity = "Legendary" },
	{ kind = "knife", amount = 1, rarity = "Epic", knife = "Fang@Rift" },
	{ kind = "knife", amount = 1, rarity = "Legendary", knife = "Kunai@Grave" },
}

-- Лента рулетки: n плиток, выигрыш на позиции win (детерминированно от seed).
function LevelLogic.roll(seed: number, n: number): ({ RewardTile }, number)
	local rng = Random.new(seed)
	local tiles = {}
	for i = 1, n do
		tiles[i] = POOL[rng:NextInteger(1, #POOL)]
	end
	local win = n - 3
	-- выигрыш чаще простой: монеты/гемы
	tiles[win] = POOL[rng:NextInteger(1, 4)]
	return tiles, win
end

return LevelLogic
