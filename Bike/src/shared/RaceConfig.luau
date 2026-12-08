--!strict
-- RaceConfig (coder-systems race, 14.11): все числа режима RACE (GDD «Режимы игры v1: FREERIDE + RACE»).
-- Тюнит Daniil здесь; код — server/Services/RaceService + server/Race/*, клиент — RunClient/Race. Трасса — RaceTrack.
-- MaxPlayers сервера = 20 (Решение lead) ставится НЕ здесь: Creator Hub → игра → Places → Bike → Configure
-- (или Studio: Game Settings → Places → Max Players = 20). Код его не меняет.
local RaceConfig = {}

-- ── пады-очереди в лобби ─────────────────────────────────────────────────────────────────────────────
export type Pad = { Id: string, Label: string, Size: number, RewardMul: number, Color: Color3 }
RaceConfig.Pads = {
	{ Id = "Quick", Label = "QUICK RACE", Size = 6, RewardMul = 1.0, Color = Color3.fromRGB(255, 170, 40) },
	{ Id = "Big", Label = "BIG RACE", Size = 10, RewardMul = 1.25, Color = Color3.fromRGB(255, 70, 90) },
} :: { Pad }
RaceConfig.PadRadius = 9 -- studs: круг пада, созданного кодом (у пада builder — по его Size X/Z)
RaceConfig.PadHeight = 12 -- studs: высота зоны над падом
RaceConfig.PadExitMargin = 1.5 -- studs: выйти из круга нужно на столько дальше края (без дребезга на границе)
RaceConfig.PadPoll = 0.2 -- с: опрос, кто в паде

RaceConfig.QueueTimer = 3 -- с: таймер после входа (новый игрок сбрасывает до 3 с) …
RaceConfig.QueueCap = 12 -- … но от первого входа гонка стартует не позже чем через столько с
RaceConfig.MinRacers = 4 -- участников минимум; не хватает — добор ботами (игрок один → он + 3 бота)
RaceConfig.MaxRaces = 3 -- одновременных гонок на сервере (больше — пад ждёт, табло «WAIT»)

-- ── старт ────────────────────────────────────────────────────────────────────────────────────────────
RaceConfig.TeleportLead = 1.5 -- с: перенос на решётку и стриминг до начала отсчёта
RaceConfig.Countdown = 3 -- с: 3-2-1-GO (до GO ввод заблокирован, тело стоит)

-- ── ворота, финиш, крах ──────────────────────────────────────────────────────────────────────────────
RaceConfig.GateHeight = 160 -- studs над землёй ворот: выше — пролёт не засчитан (прыжки огромные)
RaceConfig.GateSlack = 12 -- studs к радиусу ворот (тело/велосипед шире точки корня)
RaceConfig.MissMargin = 70 -- studs вдоль пути за воротами: не прошёл — «MISSED CHECKPOINT»
RaceConfig.MissedAutoRespawn = 8 -- с в состоянии MISSED → сам респаун на последних воротах (0 = выкл.; телефон без R)
RaceConfig.CrashTime = 2.5 -- с рэгдолла в гонке, затем респаун на последних пройденных воротах (скорость 0)
RaceConfig.RespawnUp = 4 -- studs над землёй точки респауна (корень)
RaceConfig.FinishGlide = 1.2 -- с: после финиша ещё катится, потом стоит (таблица мест)
RaceConfig.DnfAfterFirst = 45 -- с после первого финиша (человека или бота) → гонка закрывается, кто не доехал — DNF
RaceConfig.CloseDelay = 2.5 -- с после финиша последнего человека: дождаться его RunEnd (бонус за трюки)
RaceConfig.MaxRaceTime = 300 -- с: предохранитель — гонка закрывается в любом случае
RaceConfig.OffCourse = 1900 -- studs от линии гонки по горизонтали: дальше — принудительный крах (края карты)
RaceConfig.StateRate = 4 -- Гц: RaceState (места, ворота, отставания)

-- ── античит RaceCheckpoint (как RunValidate: клиенту не верим) ────────────────────────────────────────
RaceConfig.Check = {
	MaxAvgSpeed = 290, -- studs/s: ворота не ближе по времени, чем прямая между ними / это (RideConfig потолок 265)
	PosSlack = 40, -- studs к радиусу ворот: серверная позиция корня отстаёт от клиента на пинг …
	PosSlackPerSpeed = 0.45, -- … + скорость × это
	AlongSlack = 60, -- studs вдоль направления ворот (+ скорость × PosSlackPerSpeed)
	ServerDetect = true, -- сервер сам ловит пересечения по серверной позиции (если пакет клиента потерялся)
}

-- ── награды (Решение coder; тюнит Daniil) ────────────────────────────────────────────────────────────
-- По месту: Cash до множителей x2 Cash / VIP, XP до x2 XP. Пад BIG × RewardMul. DNF — утешительная.
RaceConfig.PlaceRewards = {
	{ Cash = 2500, Xp = 400 },
	{ Cash = 1800, Xp = 300 },
	{ Cash = 1300, Xp = 240 },
	{ Cash = 900, Xp = 190 },
	{ Cash = 700, Xp = 160 },
	{ Cash = 600, Xp = 140 },
	{ Cash = 500, Xp = 130 },
	{ Cash = 450, Xp = 120 },
	{ Cash = 400, Xp = 110 },
	{ Cash = 350, Xp = 100 },
}
RaceConfig.DnfReward = { Cash = 150, Xp = 40 }
-- Бонус за трюки: проверенные банки комбо гонки (RunValidate → styleCombos = Σ очки × множитель)
RaceConfig.TrickCashPerStyle = 0.05 -- = EconomyConfig.Combo.CashPerPoint (как банк комбо во FREERIDE)
RaceConfig.TrickXpPerStyle = 1 / 40 -- = LevelConfig.Xp.StylePerXp
RaceConfig.TrickCashMax = 4000
RaceConfig.TrickXpMax = 400
-- Квесты (QuestConfig: RaceWin / RaceTop3 / Races) — метрики RaceWin, RaceTop3, Races только у людей.

-- ── боты ─────────────────────────────────────────────────────────────────────────────────────────────
export type Skill = {
	Name: string,
	Cruise: number, -- studs/s на типичном уклоне (≈ игрок без буста: Rookie ~146)
	Flat: number, -- studs/s на ровном (педали)
	CrashChance: number, -- на приземление после полёта ≥ BigAir
	TrickChance: number, -- трюк в полёте ≥ TrickAir
	SpinChance: number, -- спин 360 в полёте ≥ SpinAir
	Lane: number, -- studs: размах «гуляния» поперёк линии
}
RaceConfig.Skills = {
	Easy = { Name = "Easy", Cruise = 112, Flat = 40, CrashChance = 0.10, TrickChance = 0.35, SpinChance = 0.15, Lane = 14 },
	Medium = { Name = "Medium", Cruise = 128, Flat = 48, CrashChance = 0.06, TrickChance = 0.55, SpinChance = 0.3, Lane = 11 },
	Hard = { Name = "Hard", Cruise = 142, Flat = 55, CrashChance = 0.03, TrickChance = 0.75, SpinChance = 0.45, Lane = 8 },
} :: { [string]: Skill }
RaceConfig.SkillMix = { "Easy", "Medium", "Medium", "Hard", "Easy", "Medium", "Hard", "Medium", "Easy" } -- по порядку добора
RaceConfig.Bot = {
	SlopeRef = 0.36, -- sin уклона, при котором бот держит Cruise (склон V2 ≈ 21°)
	MaxSpeed = 175, -- studs/s потолок (крутые участки)
	Accel = 26, -- studs/s² разгон к целевой
	Decel = 45, -- studs/s² торможение к целевой
	Gravity = 60, -- studs/s² в воздухе (= RideConfig.AirGravity)
	Hang = 0.8, -- × гравитация у вершины (|vy| < 8) — как SSX-зависание Ride
	TakeoffGap = 1.2, -- studs: земля ушла вниз от траектории больше этого → полёт
	AirMin = 0.25, -- с: короче — не «Airborne» (кочки)
	BigAir = 0.7, -- с полёта: на приземлении возможен крах
	TrickAir = 0.9, -- с (прогноз): делает трюк
	SpinAir = 1.3, -- с (прогноз): делает спин 360
	SpinTime = 0.85, -- с на оборот
	LaneSpeed = 0.35, -- рад/с — частота «гуляния» поперёк
	RubberBand = 0.08, -- ± доля скорости: отстаёт от лучшего человека больше чем на RubberGap — быстрее, впереди — медленнее
	RubberGap = 400, -- studs
	RayUp = 40, -- studs над текущей высотой — откуда луч вниз
	RayDown = 260, -- studs
	Tick = 0, -- 0 = каждый Heartbeat (движение гладкое); атрибуты — AttrRate
	AttrRate = 20, -- Гц: Speed/Steer/Pedal/… на модели
	Hip = 3.2, -- studs: корень над землёй (= PlayConfig.RootHeight)
	CrashSlide = 0.6, -- с скольжения при падении до остановки
}
-- Вымышленные ники (метка [BOT] добавляется в DisplayName и в списках ui по флагу bot).
RaceConfig.BotNames = {
	"DirtDiver", "PineShredder", "MudHopper", "RedRockRay", "CanyonKid", "TrailGhost", "SandSurfer", "RootRider",
	"BermBuster", "FlowFox", "GapJumper", "DustDevil", "NoHandsNick", "WhipWizard", "RampRat", "CliffCrusher",
	"LoamLord", "SpokeSlinger", "KickerKate", "ManualMax", "TableTopTom", "BarspinBea", "SendItSam", "RidgeRunner",
}
RaceConfig.BotTag = "BOT"
-- Велосипеды ботов (Assets.Bikes.<Id>; нет модели — заглушка BikeRig): обычные, чтобы не светить Robux-байки.
RaceConfig.BotBikes = { "Rookie", "Dusty", "Parkline", "Mossback", "Sandstorm", "Mudzilla", "Gravity", "SharkBite", "RallyRed" }
RaceConfig.BotTricks = { "Superman", "Barspin", "Tailwhip", "No-Hander", "Can-Can", "Tabletop", "Turndown" }

function RaceConfig.Pad(id: string): Pad?
	for _, p in RaceConfig.Pads do
		if p.Id == id then
			return p
		end
	end
	return nil
end

function RaceConfig.Reward(place: number?): { Cash: number, Xp: number }
	if not place then
		return RaceConfig.DnfReward
	end
	local t = RaceConfig.PlaceRewards
	return t[math.clamp(place, 1, #t)]
end

return RaceConfig
