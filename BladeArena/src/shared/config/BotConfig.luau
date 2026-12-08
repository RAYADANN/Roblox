--!strict
-- Боты FFA (GDD §14.6: сложность средняя, тюнится). Владелец: coder-systems.
-- Сложность одна (Normal) + коэффициент Strength; числа — BotConfig.Normal.

export type Preset = {
	ReactionTime: number, -- с от «увидел» до первого броска
	ReactionJitter: number, -- ± с
	AimErrorDeg: number, -- конус ошибки первого броска
	AimErrorMinDeg: number, -- предел, к которому ошибка сходится при удержании цели
	FocusTime: number, -- с удержания цели до минимальной ошибки
	MovingTargetErrorDeg: number, -- добавка за быструю цель
	LeadFactor: number, -- доля упреждения по скорости цели (0..1)
	LeadJitter: number, -- ± с ошибки упреждения: бот «читает» скорость цели неточно (промах по бегущему)
	BurstMin: number, -- бросков подряд
	BurstMax: number,
	ShotGap: number, -- с между бросками внутри серии (не меньше CombatConfig.ThrowInterval)
	BurstPause: number, -- с между сериями
	ViewDistance: number, -- studs
	FovDeg: number, -- угол зрения
	HearRadius: number, -- studs: слышит броски и шаги рядом
	BehindDelay: number, -- с добавки к реакции, если цель замечена вне угла обзора (нужно обернуться)
	FreshSpawnDelay: number, -- с добавки к реакции на только что появившуюся цель (сориентироваться)
	FireConeDeg: number, -- бросает, только когда корпус развёрнут к цели в пределах угла
	ForgetChance: number, -- 0..1: после серии бот «теряет» цель и заново реагирует
	HuntChance: number, -- 0..1: патруль — доля маршрутов «туда, где враги», остальное — случайные точки
	ChaseNoise: number, -- studs: потеряв цель, идёт к последней точке с такой ошибкой («не туда»)
}

local BotConfig = {}

-- Одна сложность (Daniil: игроки не выбирают и не знают про ботов). Тюнинг — числа Normal.
-- gameplay_tune_v1: было «Medium» (реакция 0,55, ошибка 6→2,2°, серии 1–3 по 0,22 с, пауза 0,85) — почти без промахов.
-- Ориентир: средний живой игрок выигрывает дуэль ~60 % (оценка — docs/reports/gameplay_tune_v1.md).
BotConfig.Normal = {
	-- coder-hitreg 30.11 (Daniil: «тяжеловато, ещё меньше попаданий»): ошибка прицела ×1,25–1,4, упреждение хуже,
	-- реакция медленнее. Оценка Монте-Карло (docs/reports/hitreg_bots_v1.md): попаданий ≈ −38 % (вблизи −26…−30 %, 35+ studs −40 %).
	ReactionTime = 0.68, -- было 0.58 (0,53–0,83 с с разбросом)
	ReactionJitter = 0.15, -- было 0.12
	AimErrorDeg = 10, -- было 8
	AimErrorMinDeg = 5, -- было 3.5
	FocusTime = 3.2, -- было 2.8
	MovingTargetErrorDeg = 3.5, -- было 2.8
	LeadFactor = 0.3, -- было 0.35
	LeadJitter = 0.1, -- было 0.08
	BurstMin = 1,
	BurstMax = 2, -- было 3
	ShotGap = 0.35, -- новое (было = ThrowInterval 0,22)
	BurstPause = 1.25, -- было 1.1 (coder-hitreg 30.11)
	ViewDistance = 170,
	FovDeg = 110,
	HearRadius = 40,
	BehindDelay = 0.5, -- было 0.45
	FreshSpawnDelay = 0.9, -- было 0.8
	FireConeDeg = 15,
	ForgetChance = 0.3, -- было 0.25
	HuntChance = 0.45, -- было общее 0.55
	ChaseNoise = 10, -- новое
} :: Preset

-- Сила ботов (задел: на высоких рангах боты сильнее). 1 = Normal. Только переменная, без UI и выбора.
-- >1: меньше ошибка прицела и упреждения, быстрее реакция и серии, реже теряет цель; <1 — наоборот.
BotConfig.Strength = 1
BotConfig.StrengthRange = { 0.5, 2 } -- допустимые значения (clamp)

-- Тики (тяжёлые решения — несколько раз в секунду, не каждый кадр)
BotConfig.ThinkHz = 8
BotConfig.MemoryTime = 2.5 -- с: после потери цели идёт к последней видимой точке
BotConfig.FreshSpawnWindow = 4 -- с после появления цели (атрибут SpawnedAt), когда действует FreshSpawnDelay
BotConfig.MaxAttackersPerTarget = 2 -- больше стольких ботов одну цель не атакуют (не «зажимают» толпой)

-- Движение
BotConfig.WalkSpeed = 21 -- studs/s (gameplay_tune_v1: было 24; игрок RunSpeed 22,5 — то же соотношение ~0,93)
BotConfig.JumpPower = 50
BotConfig.WaypointReach = 3.5 -- studs: точка пути достигнута
BotConfig.RepathInterval = 1.2 -- с: путь к движущейся цели пересчитывается не чаще
BotConfig.StuckTime = 1.2 -- с без продвижения → прыжок/новый путь
BotConfig.StuckMinProgress = 1.5 -- studs за StuckTime
BotConfig.Agent = { AgentRadius = 2, AgentHeight = 5.5, AgentCanJump = true, WaypointSpacing = 6 }

-- Бой
BotConfig.PreferredRangeMin = 22 -- studs: ближе — отходит
BotConfig.PreferredRangeMax = 70 -- studs: дальше — сближается
BotConfig.StrafeStep = 8 -- studs вбок за манёвр
BotConfig.StrafeInterval = { 0.6, 1.4 } -- с между сменами направления
BotConfig.JumpChancePerSec = 0.12 -- в бою, для живости
BotConfig.TurnResponsiveness = 28 -- AlignOrientation: как быстро разворачивается к цели
BotConfig.ReloadBelow = 3 -- ножей: без цели — перезарядка заранее
BotConfig.TargetPartNames = { "UpperTorso", "Torso", "HumanoidRootPart" }
BotConfig.HuntNoise = 30 -- studs

-- Внешность: наряды RA (shared/config/BotOutfits, coder-ra 27.11). false — старая палитра ниже.
BotConfig.UseRaOutfits = true
-- Внешность (R15 из HumanoidDescription): цвет торса/ног из палитры, кожа — из своей.
BotConfig.ShirtColors = {
	Color3.fromRGB(46, 64, 110),
	Color3.fromRGB(120, 38, 46),
	Color3.fromRGB(36, 96, 70),
	Color3.fromRGB(70, 70, 78),
	Color3.fromRGB(150, 110, 40),
	Color3.fromRGB(90, 52, 120),
}
BotConfig.SkinColors = {
	Color3.fromRGB(234, 192, 158),
	Color3.fromRGB(198, 140, 100),
	Color3.fromRGB(140, 92, 60),
	Color3.fromRGB(96, 62, 40),
}

-- Анимации тела 3-го лица (боты + игроки, как их видят другие) — пак Roblox (анимации Roblox, бесплатны).
-- ПЕРЕКЛЮЧАТЕЛЬ: одно значение AnimPack = "Ninja" | "Standard" | "Rthro" | "Stylish" (anim_pack_v1).
-- Слой ножей/слайд/бросок (ThirdPersonAnims → BodyAnimator) накладывается поверх любой позы пака.
-- Пустая строка — анимация не играет. Idle2 — вторая idle у игроков (Animate-скрипт), у ботов не нужна.
BotConfig.AnimPack = "Rthro"

export type AnimSet = { Idle: string, Idle2: string, Walk: string, Run: string, Jump: string, Fall: string, Climb: string }
local function pack(idle: number, idle2: number, walk: number, run: number, jump: number, fall: number, climb: number): AnimSet
	local function id(n: number): string
		return "rbxassetid://" .. tostring(n)
	end
	return { Idle = id(idle), Idle2 = id(idle2), Walk = id(walk), Run = id(run), Jump = id(jump), Fall = id(fall), Climb = id(climb) }
end
BotConfig.AnimPacks = {
	--                 Idle         Idle2        Walk         Run          Jump         Fall         Climb
	Standard = pack(507766666, 507766951, 507777826, 507767714, 507765000, 507767968, 507765644),
	Ninja = pack(10921155160, 10921155867, 10921162768, 10921157929, 10921160088, 10921159222, 10921154678),
	Stylish = pack(10921272275, 10921273958, 10921283326, 10921276116, 10921279832, 10921278648, 10921271391),
	Rthro = pack(10921259953, 10921258489, 10921269718, 10921261968, 10921263860, 10921262864, 10921257536),
} :: { [string]: AnimSet }

-- Текущий набор (неизвестное имя пака → Standard).
BotConfig.Animations = BotConfig.AnimPacks[BotConfig.AnimPack] or BotConfig.AnimPacks.Standard
BotConfig.RunAnimSpeedBase = 16 -- studs/s, при которой Run играет со скоростью 1

-- Хук паркура для coder-feel: BotNavigator.setTraversalHook (см. docs/contracts.md).

-- Параметры бота с учётом Strength (копия Normal; вызывается при создании мозга бота).
function BotConfig.preset(): Preset
	local range = BotConfig.StrengthRange
	local k = math.clamp(BotConfig.Strength, range[1], range[2])
	local p = table.clone(BotConfig.Normal)
	p.ReactionTime /= k
	p.ReactionJitter /= k
	p.AimErrorDeg /= k
	p.AimErrorMinDeg /= k
	p.MovingTargetErrorDeg /= k
	p.LeadJitter /= k
	p.LeadFactor = math.clamp(p.LeadFactor * k, 0, 1)
	p.ShotGap /= k
	p.BurstPause /= k
	p.BehindDelay /= k
	p.FreshSpawnDelay /= k
	p.ForgetChance = math.clamp(p.ForgetChance / k, 0, 1)
	p.ChaseNoise /= k
	p.HuntChance = math.clamp(p.HuntChance * k, 0, 1)
	return p
end

return BotConfig
