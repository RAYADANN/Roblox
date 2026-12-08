--!strict
-- Задания (UI v4 этап 6, RA B4/E5): Daily / Playtime / Weekly / Monthly. ВСЕ числа и тексты — здесь.
-- Новый квест = строка в таблице (stat из списка ниже), код не меняется. Сбросы — по UTC (ResetUtcHour).
-- Награда: coins (через EconomyServer.addCoins, источник "Quest" — 2× Coins удваивает) или case (id из CasesConfig).
-- icon — ключ Tokens.Icon (наши 3D-рендеры).
--
-- Статистики (stat), которые считает сервер (server/quests/QuestServer):
--   kills       — убийства (любые, в матче);                 throws  — брошенные ножи;
--   hits        — попадания ножом (сервер подтвердил);       multi   — мультикиллы (2+ убийства за MultiKillWindow с);
--   matchKills  — убийств в ОДНОМ матче (прогресс = лучший результат);
--   streak      — серия без смерти (прогресс = лучшая серия);
--   matches     — доигранные матчи;  top3 — матчи в топ-3;  wins — победы (1-е место);
--   days        — дни, в которые доигран хотя бы один матч;  playtime — секунды в игре (лобби тоже считается).
--   headshots  — убийства попаданием в голову (CombatServer.Kill headshot; coder-hs2 28.11, RA «Land N Headshots»).
--                Хедшот делать тяжело — цели маленькие (Daily 3 / Weekly 25 / Monthly 100).

export type Reward = { coins: number?, case: string? }
export type Quest = {
	id: string,
	stat: string,
	goal: number,
	reward: Reward,
	title: string, -- КАПС в UI делает сам UI
	desc: string,
	icon: string,
}
export type Milestone = { min: number, reward: Reward }

local QuestConfig = {}

QuestConfig.ResetUtcHour = 0 -- сутки начинаются в 00:00 UTC; неделя — в понедельник 00:00 UTC; месяц — 1-го числа
QuestConfig.MultiKillWindow = 3.0 -- с между убийствами (как UiConfig.MultiKillWindow — баннер DOUBLE/TRIPLE)
QuestConfig.PlaytimeFlush = 10 -- с: накопленное время в профиль (и в прогресс playtime-квестов) раз в N с
QuestConfig.SyncDebounce = 0.4 -- с: QuestSync клиенту не чаще (броски/попадания идут пачками)
QuestConfig.ClaimRate = { count = 6, window = 1 } -- лимит Claim/Request на игрока

-- DAILY: 3 активных из пула, после Claim на место встаёт новый (из ещё не бывших сегодня). Claim CaseEvery штук
-- за сутки → кнопка CLAIM в баннере выдаёт бесплатный Daily Case (раз в сутки).
QuestConfig.Daily = {
	active = 3,
	caseEvery = 5,
	caseId = "Rookie",
	pool = {
		{ id = "d_matchkills", stat = "matchKills", goal = 15, reward = { coins = 100 }, title = "Eliminate 15 in one match", desc = "All of them in a single match.", icon = "target" },
		{ id = "d_top3", stat = "top3", goal = 4, reward = { coins = 100 }, title = "Top 3 in 4 matches", desc = "End a match in the top 3 of the scoreboard.", icon = "crown" },
		{ id = "d_kills", stat = "kills", goal = 40, reward = { coins = 100 }, title = "Get 40 eliminations", desc = "Eliminate players in any match.", icon = "skull" },
		{ id = "d_streak", stat = "streak", goal = 5, reward = { coins = 80 }, title = "Get a 5 kill streak", desc = "Five eliminations without dying.", icon = "fire" },
		{ id = "d_multi", stat = "multi", goal = 3, reward = { coins = 80 }, title = "Get 3 multi-kills", desc = "Two or more eliminations in a row, fast.", icon = "lightning" },
		{ id = "d_headshots", stat = "headshots", goal = 3, reward = { coins = 100 }, title = "Land 3 Headshots", desc = "Eliminate players with a knife to the head.", icon = "target" },
		{ id = "d_hits", stat = "hits", goal = 60, reward = { coins = 60 }, title = "Land 60 knife hits", desc = "Hit players with thrown knives.", icon = "knife" },
		{ id = "d_throws", stat = "throws", goal = 250, reward = { coins = 60 }, title = "Throw 250 knives", desc = "Every throw counts, hit or miss.", icon = "knife" },
		{ id = "d_win", stat = "wins", goal = 1, reward = { coins = 120 }, title = "Win a match", desc = "Finish first on the scoreboard.", icon = "trophy" },
		{ id = "d_matches", stat = "matches", goal = 3, reward = { coins = 60 }, title = "Play 3 matches", desc = "Stay until the match ends.", icon = "gamepad" },
		{ id = "d_time", stat = "playtime", goal = 20 * 60, reward = { coins = 60 }, title = "Play for 20 minutes", desc = "Time in the game counts, lobby too.", icon = "clock" },
	} :: { Quest },
}

-- WEEKLY: 5 штук, новые в понедельник; все 5 → bonus (Crown = RA Royal Case).
QuestConfig.Weekly = {
	bonusCase = "Crown",
	list = {
		{ id = "w_wins", stat = "wins", goal = 20, reward = { coins = 500 }, title = "Win 20 matches", desc = "Finish first on the scoreboard.", icon = "trophy" },
		{ id = "w_kills", stat = "kills", goal = 1200, reward = { coins = 500 }, title = "Get 1,200 eliminations", desc = "Eliminate players in any match.", icon = "skull" },
		{ id = "w_headshots", stat = "headshots", goal = 25, reward = { coins = 500 }, title = "Land 25 Headshots", desc = "Eliminate players with a knife to the head.", icon = "target" }, -- coder-hs2: вместо w_multi (RA)
		{ id = "w_throws", stat = "throws", goal = 3000, reward = { coins = 600 }, title = "Throw 3,000 knives", desc = "Every throw counts, hit or miss.", icon = "knife" },
		{ id = "w_days", stat = "days", goal = 4, reward = { coins = 400 }, title = "Play on 4 days", desc = "Finish a match on 4 different days.", icon = "calendar" },
	} :: { Quest },
}

-- MONTHLY: 5 штук, новые 1-го числа; все 5 → bonus (Nebula = RA Holo Case).
QuestConfig.Monthly = {
	bonusCase = "Nebula",
	list = {
		{ id = "m_time", stat = "playtime", goal = 8 * 3600, reward = { coins = 1500 }, title = "Play for 8 hours", desc = "Time in the game counts, lobby too.", icon = "clock" },
		{ id = "m_wins", stat = "wins", goal = 80, reward = { coins = 2000 }, title = "Win 80 matches", desc = "Finish first on the scoreboard.", icon = "trophy" },
		{ id = "m_kills", stat = "kills", goal = 5000, reward = { coins = 2000 }, title = "Get 5,000 eliminations", desc = "Eliminate players in any match.", icon = "skull" },
		{ id = "m_headshots", stat = "headshots", goal = 100, reward = { coins = 2000 }, title = "Land 100 Headshots", desc = "Eliminate players with a knife to the head.", icon = "target" }, -- coder-hs2: вместо m_hits (RA)
		{ id = "m_days", stat = "days", goal = 12, reward = { case = "Crown" }, title = "Play on 12 days", desc = "Finish a match on 12 different days.", icon = "calendar" },
	} :: { Quest },
}

-- PLAYTIME: время в игре за сутки (лобби тоже), вехи в минутах; награда забирается кнопкой на карточке.
QuestConfig.Playtime = {
	{ min = 5, reward = { coins = 25 } },
	{ min = 10, reward = { coins = 50 } },
	{ min = 15, reward = { case = "Rookie" } },
	{ min = 30, reward = { coins = 100 } },
	{ min = 45, reward = { coins = 150 } },
	{ min = 50, reward = { case = "Rookie" } },
} :: { Milestone }

-- Статистики, где прогресс = максимум (лучший матч / лучшая серия), а не сумма.
QuestConfig.MaxStats = { matchKills = true, streak = true } :: { [string]: boolean }

-- Studio: ускоренный тест-хук (ServerScriptService.server.quests.QuestDev) — только в Studio.
QuestConfig.StudioDev = true

local byId: { [string]: Quest } = {}
for _, list in { QuestConfig.Daily.pool, QuestConfig.Weekly.list, QuestConfig.Monthly.list } do
	for _, q in list do
		assert(byId[q.id] == nil, "QuestConfig: duplicate id " .. q.id)
		byId[q.id] = q
	end
end

function QuestConfig.get(id: string): Quest?
	return byId[id]
end

return QuestConfig
