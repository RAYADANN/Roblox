--!strict
-- Gamepass / Developer Product IDs. 0 = заглушка (товар ещё не создан на сайте Roblox) — покупка не предлагается.
-- Заменить на реальные id до релиза (создаёт Daniil на create.roblox.com).

local ProductIds = {
	-- gamepasses
	VIP = 0, -- 399 R$ (GDD §6.2)
	-- dev products
	GemPackSmall = 0,
	GemPackMedium = 0,
	GemPackLarge = 0,
	CaseStarterRobux = 0, -- кейс Starter за Robux (цена — открытый вопрос GDD §19.3)
	-- legacy starter
	CoinPackSmall = 0,
}

return ProductIds
