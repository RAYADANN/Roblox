--!strict
-- CrashConfig (coder-crash v2): все ручки зрелищного падения (GDD §4-bis «Падение v2»). Только клиент.
-- Углы — рад/с (1 рад/с ≈ 57°/с), скорости — studs/s. Деньги за трюки — EconomyConfig.Stunt.
local CrashConfig = {}

-- ── конец падения ──────────────────────────────────────────────────────────────────────────────────────
CrashConfig.MaxSeconds = 8 -- GDD v2: максимум 8 с
CrashConfig.MinSeconds = 1.5 -- раньше не заканчиваем
CrashConfig.RestSpeed = 8 -- studs/s: «почти остановилось» (торс); crash-fix: 4 → 8
CrashConfig.RestHold = 0.6 -- с подряд ниже RestSpeed

-- ── тело ───────────────────────────────────────────────────────────────────────────────────────────────
-- Коллайдеры рэгдолла на время падения: скользкий «пуховик» о снег. Weight большой → наше трение/упругость
-- главнее материала склона (Roblox берёт среднее, взвешенное по Weight).
CrashConfig.BodyFriction = 0.12 -- Play 10.11: 0.08 на склоне 9° разгоняло тело +12 studs/s каждую секунду без конца
CrashConfig.BodyFrictionWeight = 40
CrashConfig.BodyElasticity = 0.28 -- отскок от кочек
CrashConfig.BodyElasticityWeight = 8
CrashConfig.GravityScale = 0.8 -- доля workspace.Gravity: чуть «воздушнее» (езда идёт на AirGravity 120)
CrashConfig.MaxSpeed = 230 -- studs/s: потолок скорости частей тела (езда v3 до ~200)

-- ── вылет по типу ──────────────────────────────────────────────────────────────────────────────────────
-- Keep — доля скорости езды, Hop — подброс вверх, Spin — главный кувырок (рад/с), Extra — второе вращение
-- (колесо/винт), Throw — бросок вбок (studs/s). SpinBySpeed: при скорости ≥ SpinFullSpeed Spin полный,
-- на малой — не меньше SpinMinShare (на месте сальто в 700°/с выглядит глупо).
CrashConfig.SpinFullSpeed = 70
CrashConfig.SpinMinShare = 0.55
CrashConfig.SpinJitter = 0.12 -- ±12 % случайно
-- Подброс растёт со скоростью (кант «выстреливает» тело — в жизни на скорости зацеп превращается в полёт):
-- Hop + HopPerSpeed × скорость, не больше HopMax. 50 studs/s → ~+15, 120 → ~+36, 200 → ~+50 (≈0.6–0.9 с полёта).
CrashConfig.HopPerSpeed = 0.3
CrashConfig.HopMax = 60
CrashConfig.Launch = {
	-- зацеп заднего канта: доска встала, тело с подбросом — сальто назад (≈ 690°/с), удар спиной/головой
	EdgeCatchHeel = { Keep = 1.0, Hop = 11, Spin = 12, Extra = 2.5, Throw = 4 },
	-- зацеп переднего: через голову вперёд + колесо
	EdgeCatchToe = { Keep = 1.0, Hop = 9, Spin = 11, Extra = 5, Throw = 4 },
	-- доску вынесло: вбок с переворотом (винт вдоль хода + немного через голову)
	Washout = { Keep = 0.95, Hop = 6, Spin = 9, Extra = 3, Throw = 12 },
	-- Bike v1 (GDD §5): вылет через руль — велосипед встал на переднее колесо, тело летит ВПЕРЁД и вверх сальто
	-- (≈ 1 оборот за полёт); Throw — добавка вперёд по ходу (studs/s), чтобы тело перелетело руль
	OverNose = { Keep = 1.0, Hop = 13, Spin = 8.5, Extra = 1.2, Throw = 14 },
	-- Bike v1: слишком круто на заднее колесо — тело уходит назад с велосипеда и валится на спину (пол-оборота назад)
	OnBack = { Keep = 0.75, Hop = 7, Spin = 5, Extra = 1, Throw = 6 },
	-- дерево/камень: отскок назад (Keep < 0 = отражение) со спином
	Impact = { Keep = -0.35, Hop = 12, Spin = 9, Extra = 7, Throw = 0 },
	Fall = { Keep = 1.0, Hop = 0, Spin = 5, Extra = 3, Throw = 0 },
	Generic = { Keep = 1.0, Hop = 6, Spin = 8, Extra = 3, Throw = 0 },
}

-- ── «кувырки вниз»: тело на снегу на скорости периодически «подскакивает» с перекатом по ходу ─────────────
-- (Play 10.11: без трения тело не катится, а едет плашмя — вращение гасит опора; в жизни кувырки на скорости —
-- это отскоки от снега). Подскок = clamp(скорость × TumblePopPerSpeed, Min, Max) × затухание; перекат
-- ω = (нормаль × ход) · min(v / TumbleRadius, TumbleMaxSpin). Затухает к TumbleTime.
CrashConfig.TumbleRadius = 2.2 -- studs: «радиус» тела для перекатов (ω = v / R)
CrashConfig.TumbleMaxSpin = 11 -- рад/с максимум
CrashConfig.TumbleTime = 5 -- с: помощь затухает к этому времени
CrashConfig.TumbleMinSpeed = 22 -- studs/s: медленнее — не подкидываем (тело ложится и скользит)
CrashConfig.TumbleInterval = 0.7 -- с между подскоками (только когда торс у снега)
CrashConfig.TumblePopPerSpeed = 0.5
CrashConfig.TumblePopMin = 16
CrashConfig.TumblePopMax = 40
CrashConfig.GroundProbe = 3.2 -- studs: торс ближе к земле — «на земле»

-- ── удары ──────────────────────────────────────────────────────────────────────────────────────────────
CrashConfig.HitSpeed = 22 -- studs/s: скачок скорости торса/головы = удар (тряска, пуф снега)
CrashConfig.BigHitSpeed = 50 -- ≥ — Fx.Crash вместо Fx.Land
CrashConfig.HitCooldown = 0.14

-- ── счётчики ───────────────────────────────────────────────────────────────────────────────────────────
CrashConfig.AirMinSegment = 0.35 -- с: короче — не считаем полётом (мелкий подскок)
CrashConfig.FlipMinSpin = 3 -- рад/с: медленнее вращение торса в обороты не идёт (шевеление на месте)
CrashConfig.TumblePopupEvery = 10 -- м: всплывашка TUMBLE каждые N метров

-- ── велосипед (Bike v1): отдельная физическая копия (Unanchored, масса, коллизия), исчезает через BikeLifetime ──
CrashConfig.BikeKeepEdge = 0.25 -- (сноуборд) зацеп канта
CrashConfig.BikeKeep = 0.85 -- доля скорости у велосипеда (Washout / Impact / прочие)
CrashConfig.BikeKick = 22 -- studs/s вверх/вбок (прочие типы)
CrashConfig.BikeSpin = 16 -- рад/с случайный кувырок (прочие типы)
CrashConfig.BikeLifetime = 6 -- с: копия велосипеда исчезает
CrashConfig.BikeDensity = 0.7
-- по типу краха: Keep — доля скорости, Up — подброс (studs/s), Flip — вращение вокруг поперечной оси (рад/с; + = через
-- переднее колесо вперёд, − = назад), Roll — вокруг продольной оси (на бок), Yaw — случайно вокруг вертикали
CrashConfig.BikeBy = {
	OverNose = { Keep = 0.45, Up = 14, Flip = 9, Roll = 1.5, Yaw = 2 }, -- «эндо»: зад велосипеда через переднее колесо
	OnBack = { Keep = 0.8, Up = 6, Flip = -6, Roll = 1, Yaw = 1.5 }, -- велосипед уезжает из-под райдера, задирая перёд
	Washout = { Keep = 0.9, Up = 5, Flip = 0, Roll = 7, Yaw = 4 }, -- колёса уехали вбок: на бок и юзом
}
CrashConfig.BikeFriction = 0.1
CrashConfig.BikeElasticity = 0.35

-- ── камера падения (CrashCamera + CrashCamShots) — coder-crashcam: 3 стиля (Daniil 18:15 «сбоку — ужасно»). ──────────
-- Стиль: workspace-атрибут CrashCamStyle = 1/2/3 перекрывает Style. Таблица Cam живая: F8 (Ride/DevTune).
CrashConfig.Cam = {
	Style = 2, -- 1 Chase (сзади-сверху) · 2 Impact (наезд-облёт, потом сопровождение) · 3 Drone (сверху ~60°)

	-- 1 Chase: продолжение камеры езды (езда v7: 8.2 сзади, ~5.5 вверх, FOV 70–92)
	ChaseBlendIn = 0.3, -- с: переход из камеры езды
	ChaseDistance = 11, -- studs сзади по ходу
	ChaseHeight = 5.5, -- studs вверх
	ChaseSideOffset = 2, -- studs вбок (через плечо, не строго в спину)
	ChaseLookUp = 0.5, -- точка взгляда над торсом
	ChaseFov = 72,
	ChaseFollow = 9, -- 1/с доводка до точки (поверх упреждения по скорости)
	ChaseMinAbove = 4, -- studs над снегом (сзади на склоне — выше склона, не в снег)
	ChasePunchIn = 0.12, -- с: «удар» камерой в момент зацепа — наезд …
	ChasePunchOut = 0.55, -- … и мягкий отпуск
	ChasePunchDist = 0.45, -- доля дистанции, на которую наезжает
	ChasePunchFov = 16, -- ° FOV уже на пике
	ChaseShake = 1, -- × тряски
	ChaseCatchTrauma = 0.45, -- тряска в момент зацепа

	-- 2 Impact: «замирание» (наезд + облёт) → отлёт назад-вверх → сопровождение
	ImpactPushTime = 0.14, -- с: резкий наезд к телу
	ImpactHold = 0.45, -- с: облёт вокруг тела (тело «застыло» в кадре)
	ImpactCloseDist = 8, -- studs от тела на облёте
	ImpactCloseHeight = 2, -- studs вверх на облёте
	ImpactOrbitFrom = 30, -- °: от «за спиной» (0) к боку (90) — начало облёта …
	ImpactOrbitTo = 70, -- … конец
	ImpactCloseFov = 46, -- узкий объектив — крупно
	ImpactCloseFollow = 18, -- 1/с: жёстко держит точку облёта
	ImpactPullTime = 0.7, -- с: отлёт назад-вверх
	ImpactFarDistance = 15, -- studs сзади при сопровождении
	ImpactFarHeight = 8, -- studs вверх
	ImpactFarSide = 4, -- studs вбок (сторона облёта)
	ImpactFarFov = 66,
	ImpactFollow = 7,
	ImpactShake = 0.8,
	ImpactCatchTrauma = 0.35,

	-- 3 Drone: сверху под углом
	DroneBlendIn = 0.75, -- с: подъём из камеры езды
	DronePitch = 60, -- ° вниз
	DroneDistance = 26, -- studs от тела (≈ 22.5 вверх, 13 назад)
	DroneFov = 62,
	DroneFollow = 3, -- 1/с: мягко
	DroneLeadTime = 0.08, -- с: смотрит чуть вперёд по ходу …
	DroneLeadMax = 5, -- … не дальше
	DroneBikeMax = 45, -- studs: доска ближе — держим её в кадре …
	DroneBikeShare = 0.35, -- … центр кадра сдвигается к доске на эту долю …
	DroneBikeZoom = 0.4, -- … и камера отъезжает на долю расстояния до доски
	DroneShake = 0.45,
	DroneCatchTrauma = 0.2,

	-- общее
	SwitchBlend = 0.6, -- с: переход при смене стиля посреди падения (F8 / атрибут)
	BlendArc = 2, -- studs: дуга вверх в середине перехода
	VelRate = 8, -- 1/с сглаживание скорости тела (удары не дёргают камеру)
	DirRate = 1.5, -- 1/с поворот «хода» (точка съёмки не мечется на кувырках)
	LookRate = 9, -- 1/с взгляд ведёт тело …
	LookMaxLag = 2.5, -- … и не отстаёт дальше (тело всегда в кадре)
	FovRate = 4,
	ZoomHitMin = 35, -- studs/s: с этого удара — лёгкий наезд …
	ZoomBase = 3, -- … ° FOV + …
	ZoomPerSpeed = 0.08, -- … ° на каждый studs/s сверх порога
	ZoomMax = 10,
	ZoomIn = 10,
	ZoomDecay = 5,
	MinAboveGround = 2.5, -- studs над снегом (облёт)
	WallPad = 1.5,
	ShakePos = 0.6, -- studs при trauma 1 (сила = trauma² × стиль)
	ShakeRotDeg = 1.6,
	ShakeFreq = 16,
	TraumaDecay = 1.6,
	HitTrauma = 1 / 90,
	BlendOut = 0.6, -- с: возврат к камере игры
}

-- table.freeze только верхнего уровня: Cam остаётся живой для F8.
return table.freeze(CrashConfig)
