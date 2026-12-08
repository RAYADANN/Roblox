--!strict
-- RebirthConfig (coder-systems): перерождения (GDD §8). Цена = деньги + жертва питомцев из обычных дропов
-- (Robux-питомцы и лутбоксы не участвуют [Утверждено]). Остальное остаётся. Награда: множитель денег, +10 с защиты.
-- Требования и награды — [Открыто] у Daniil; ниже стартовые — [Решение coder, тюнит Daniil].
export type Level = {
	Cash: number,
	Pets: { { Rarity: string, Count: number } }, -- ровно эта редкость, любой мир
	Mult: number, -- итоговый множитель денег после этого перерождения
}

local RebirthConfig = {}

RebirthConfig.Levels = {
	{ Cash = 50_000, Pets = { { Rarity = "Rare", Count = 3 } }, Mult = 1.5 },
	{ Cash = 250_000, Pets = { { Rarity = "Epic", Count = 3 } }, Mult = 2 },
	{ Cash = 1_000_000, Pets = { { Rarity = "Legendary", Count = 3 } }, Mult = 2.5 },
	{ Cash = 5_000_000, Pets = { { Rarity = "Mythic", Count = 2 } }, Mult = 3 },
	{ Cash = 25_000_000, Pets = { { Rarity = "Godly", Count = 2 } }, Mult = 4 },
	{ Cash = 150_000_000, Pets = { { Rarity = "Secret", Count = 1 } }, Mult = 5 },
} :: { Level }

RebirthConfig.Max = #RebirthConfig.Levels

-- Множитель денег при n перерождениях.
function RebirthConfig.Mult(n: number): number
	local lv = RebirthConfig.Levels[math.min(n, RebirthConfig.Max)]
	return if n > 0 and lv then lv.Mult else 1
end

-- Требование следующего перерождения (n — сколько уже есть); nil = максимум.
function RebirthConfig.Next(n: number): Level?
	return RebirthConfig.Levels[n + 1]
end

return RebirthConfig
