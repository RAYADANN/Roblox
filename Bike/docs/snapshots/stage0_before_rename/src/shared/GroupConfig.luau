--!strict
-- GroupConfig (coder group-reward, 11.11): награда за вступление в группу Roblox (+ просьба лайкнуть игру).
-- Daniil: «как во всех играх — Rare-доска за вступление в нашу группу и лайк игре».
--   GROUP_ID = 0 → награда не настроена: в Studio сервер выдаёт доску для теста (warn), в живой игре — ответ NotConfigured.
--   Лайк проверить нельзя (API Roblox нет) — UI только просит поставить лайк, условием не является.
-- Сервер: GroupRewardService. Клиент: Client.GroupReward (Bridge.Group). Окно: ui/windows/FreeReward.
-- Мир: Part с тегом KIOSK_TAG (builder) → клиент вешает ProximityPrompt «FREE BOARD» → окно FreeReward.
local GroupConfig = {
	GROUP_ID = 0, -- TODO Daniil: id группы Roblox (число из ссылки roblox.com/communities/<id>/...)
	GROUP_NAME = "", -- TODO Daniil: название группы для окна ("" → «our group»)
	BOARD = "Community", -- BoardConfig Id награды (Snow Crew, Rare, Source = "Group")
	CACHE_TTL = 10, -- с: сервер помнит «состоит в группе» столько (повторный CLAIM — новая проверка)
	MIN_RECHECK = 1.5, -- с: не чаще одной проверки членства на игрока (защита от спама CLAIM)
	KIOSK_TAG = "FreeRewardKiosk", -- CollectionService-тег стойки FREE в лобби
	PROMPT_DIST = 12, -- studs: дистанция ProximityPrompt стойки
}

function GroupConfig.Configured(): boolean
	return GroupConfig.GROUP_ID > 0
end

-- ссылка на группу для текста-инструкции (если PromptJoinAsync недоступен)
function GroupConfig.Link(): string
	return if GroupConfig.Configured() then ("roblox.com/communities/%d"):format(GroupConfig.GROUP_ID) else ""
end

return GroupConfig
