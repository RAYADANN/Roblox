--!strict
-- QuestConfig (progression, 11.11 — GDD «Решения Daniil 11.11 12:06» п.1): задания. Всё тюнится здесь, код — QuestLogic
-- (чистые функции) и сервер QuestService. Новое задание = одна строка в Templates.
--   Daily  — 3 штуки в день (слоты: лёгкое / среднее / тяжёлое), новые в 00:00 UTC.
--   Weekly — 1 «долгое» на неделю (понедельник 00:00 UTC), цель Week, награда WeeklyReward (+ кейс).
--   Chain  — 1 «долгое» цепочкой: шаги Chain по очереди, без сброса; каждый N-й шаг — кейс (редкий предмет).
-- Шаблон: Stat — метрика заезда (QuestLogic.Metrics), Mode "Sum" (копится по заездам) | "Max" (лучший заезд),
--   Goals = {лёгкая, средняя, тяжёлая}, Week = цель недели (nil — не бывает недельным), Text: {n} = цель, {p} = параметр, {s} = «s» при цели ≠ 1.
--   Param: "Grab" — случайный грэб из Grabs; число — фиксированный параметр (Zone).
-- Метрики сервер берёт из ПРОВЕРЕННОГО RunEnd (Style, комбо, кости, скорость, финиш, зона, метры, кувырки) и из заявки
-- клиента QuestRunStats (Uber, флипы, грэбы, перила, XL-прыжки, полёт, спин, чистые приземления) — обрезанной по времени.
local QuestConfig = {}

export type Mode = "Sum" | "Max"
export type Template = {
	Id: string,
	Text: string,
	Stat: string,
	Mode: Mode,
	Goals: { number },
	Week: number?,
	Icon: string, -- ключ QuestConfig.Icons (ui)
	Param: any?,
	Daily: boolean?, -- false = не выпадает в дневных (только неделя / цепочка)
}

-- Bike v1 (coder-systems 13.11): велосипедные трюки TRICK + направление — ключи TrickConfig.Grabs (coder-ride v2, GDD §4.4).
-- «Superman Seat Grab» (18 символов) не берём: клиент режет имя до 16 (QuestRunStats) и сервер его не засчитает.
QuestConfig.Grabs = { "Superman", "Barspin", "Tailwhip", "No-Hander", "Can-Can", "Tabletop", "Turndown" }

QuestConfig.Templates = {
	{ Id = "StyleRun", Text = "Score {n} Style in one run", Stat = "Style", Mode = "Max", Goals = { 3000, 6000, 12000 }, Icon = "Star" },
	{ Id = "StyleSum", Text = "Earn {n} Style", Stat = "Style", Mode = "Sum", Goals = { 10000, 20000, 40000 }, Week = 250000, Icon = "Star" },
	{ Id = "ComboMult", Text = "Reach a x{n} combo", Stat = "MaxMult", Mode = "Max", Goals = { 3, 5, 8 }, Icon = "Flame" },
	{ Id = "ComboBank", Text = "Bank a {n} point combo", Stat = "BestCombo", Mode = "Max", Goals = { 1500, 4000, 9000 }, Icon = "Flame" },
	{ Id = "Ubers", Text = "Land {n} Uber trick{s}", Stat = "Ubers", Mode = "Sum", Goals = { 1, 3, 5 }, Week = 30, Icon = "Crown" },
	{ Id = "Flips", Text = "Land {n} flip{s}", Stat = "Flips", Mode = "Sum", Goals = { 3, 6, 12 }, Week = 80, Icon = "Star" },
	{ Id = "GrabOne", Text = "Land {n} {p}{s}", Stat = "Grab", Mode = "Sum", Goals = { 2, 4, 6 }, Param = "Grab", Icon = "Gift" },
	{ Id = "Grabs", Text = "Land {n} bike trick{s}", Stat = "Grabs", Mode = "Sum", Goals = { 6, 12, 20 }, Week = 150, Icon = "Gift" },
	{ Id = "Rails", Text = "Grind {n} rail{s}", Stat = "Rails", Mode = "Sum", Goals = { 2, 5, 10 }, Week = 60, Icon = "Flame" },
	{ Id = "Speed", Text = "Reach {n} MPH", Stat = "Mph", Mode = "Max", Goals = { 50, 65, 80 }, Icon = "Flame" },
	{ Id = "Bones", Text = "Break {n} bone{s}", Stat = "Bones", Mode = "Sum", Goals = { 5, 12, 25 }, Week = 200, Icon = "Skull" },
	{ Id = "XL", Text = "Clear {n} XL jump{s}", Stat = "XL", Mode = "Sum", Goals = { 1, 2, 4 }, Week = 25, Icon = "Crown" },
	{ Id = "Air", Text = "Fly {n} s in one jump", Stat = "Air", Mode = "Max", Goals = { 2, 3, 4.5 }, Icon = "Star" },
	{ Id = "Spin", Text = "Land a {n} spin", Stat = "Spin", Mode = "Max", Goals = { 360, 540, 900 }, Icon = "Star" },
	{ Id = "Finish", Text = "Finish {n} run{s}", Stat = "Finish", Mode = "Sum", Goals = { 1, 2, 3 }, Week = 20, Icon = "Crown" },
	{ Id = "Sunset", Text = "Ride {n} run{s} on SUNSET PINES", Stat = "Zone", Mode = "Sum", Goals = { 2, 3, 5 }, Param = 2, Week = 25, Icon = "Star" },
	{ Id = "Peak", Text = "Ride {n} run{s} on PEAK", Stat = "Zone", Mode = "Sum", Goals = { 2, 3, 5 }, Param = 1, Icon = "Star" },
	{ Id = "Runs", Text = "Ride {n} run{s}", Stat = "Runs", Mode = "Sum", Goals = { 3, 5, 8 }, Week = 50, Icon = "Flame" },
	{ Id = "Meters", Text = "Ride {n} m", Stat = "Meters", Mode = "Sum", Goals = { 1500, 3000, 6000 }, Week = 40000, Icon = "Flame" },
	{ Id = "Clean", Text = "Land {n} clean landing{s}", Stat = "Clean", Mode = "Sum", Goals = { 8, 15, 30 }, Week = 300, Icon = "Star" },
	{ Id = "Tumble", Text = "Tumble {n} m in one crash", Stat = "Tumble", Mode = "Max", Goals = { 20, 40, 70 }, Icon = "Skull" },
	{ Id = "CrashFlips", Text = "Flip {n} time{s} while crashing", Stat = "CrashFlips", Mode = "Sum", Goals = { 2, 5, 10 }, Week = 60, Icon = "Skull" },
	-- race (14.11, GDD «Режимы игры v1»): метрики шлёт RaceService (QuestService.ApplyMetrics) после закрытия гонки
	{ Id = "RaceWin", Text = "Win {n} race{s}", Stat = "RaceWin", Mode = "Sum", Goals = { 1, 2, 3 }, Week = 10, Icon = "Crown" },
	{ Id = "RaceTop3", Text = "Finish top 3 in {n} race{s}", Stat = "RaceTop3", Mode = "Sum", Goals = { 1, 2, 4 }, Week = 15, Icon = "Star" },
	{ Id = "Races", Text = "Ride {n} race{s}", Stat = "Races", Mode = "Sum", Goals = { 1, 3, 5 }, Week = 25, Icon = "Flame" },
} :: { Template }

-- награды дневных по слоту (лёгкое / среднее / тяжёлое)
QuestConfig.DailyRewards = {
	{ Cash = 1000, Xp = 60 },
	{ Cash = 2000, Xp = 120 },
	{ Cash = 4000, Xp = 220 },
}
QuestConfig.WeeklyReward = { Cash = 25000, Xp = 1200, Case = "Gear" }

-- цепочка: шаги по порядку; после последнего — сначала, цели × (1 + Round × ChainGrow)
QuestConfig.ChainGrow = 0.5
QuestConfig.Chain = {
	{ Id = "Runs", Goal = 2, Cash = 1200, Xp = 80 },
	{ Id = "Finish", Goal = 1, Cash = 1800, Xp = 120 },
	{ Id = "Flips", Goal = 5, Cash = 2100, Xp = 150 },
	{ Id = "Ubers", Goal = 2, Cash = 2400, Xp = 200, Case = "Style" },
	{ Id = "Rails", Goal = 6, Cash = 2700, Xp = 200 },
	{ Id = "Sunset", Goal = 3, Cash = 3000, Xp = 220 },
	{ Id = "XL", Goal = 3, Cash = 3600, Xp = 260 },
	{ Id = "ComboMult", Goal = 8, Cash = 4500, Xp = 300, Case = "Gear" },
	{ Id = "Bones", Goal = 30, Cash = 4500, Xp = 300 },
	{ Id = "StyleRun", Goal = 15000, Cash = 6000, Xp = 400 },
	{ Id = "Spin", Goal = 1080, Cash = 6600, Xp = 450 },
	{ Id = "Grabs", Goal = 40, Cash = 7500, Xp = 500, Case = "Style" },
}

-- иконки ui: ключ шаблона → ключ ui/Theme.Img (UI-иконки — только из набора Daniil)
QuestConfig.Icons = { Star = "Star", Flame = "Flame", Crown = "Crown", Gift = "Gift", Skull = "Skull" }

QuestConfig.MaxPerList = 3 -- в заезде видно столько строк
QuestConfig.StatsWait = 4 -- с: сервер ждёт заявку клиента после RunEnd, потом считает без неё

local byId: { [string]: Template } = {}
for _, t in QuestConfig.Templates do
	assert(byId[t.Id] == nil, "[QuestConfig] duplicate " .. t.Id)
	byId[t.Id] = t
end
QuestConfig.ById = byId

for i, s in QuestConfig.Chain do
	assert(byId[s.Id], "[QuestConfig] Chain step " .. i .. ": unknown template " .. s.Id)
end

return QuestConfig
