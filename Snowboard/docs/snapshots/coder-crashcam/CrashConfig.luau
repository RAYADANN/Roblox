--!strict
-- CrashConfig (coder-crash v2): все ручки зрелищного падения (GDD §4-bis «Падение v2»). Только клиент.
-- Углы — рад/с (1 рад/с ≈ 57°/с), скорости — studs/s. Деньги за трюки — EconomyConfig.Stunt.
local CrashConfig = {}

-- ── конец падения ──────────────────────────────────────────────────────────────────────────────────────
CrashConfig.MaxSeconds = 8 -- GDD v2: максимум 8 с
CrashConfig.MinSeconds = 1.5 -- раньше не заканчиваем
CrashConfig.RestSpeed = 4 -- studs/s: «почти остановилось» (торс)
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
	OverNose = { Keep = 1.0, Hop = 8, Spin = 11, Extra = 2, Throw = 0 },
	OnBack = { Keep = 0.9, Hop = 12, Spin = 10, Extra = 2, Throw = 0 },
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

-- ── доска ──────────────────────────────────────────────────────────────────────────────────────────────
CrashConfig.BoardKeepEdge = 0.25 -- зацеп канта: доска «встаёт» — остаётся четверть скорости
CrashConfig.BoardKeep = 0.85
CrashConfig.BoardKick = 22 -- studs/s вверх/вбок
CrashConfig.BoardSpin = 16 -- рад/с вокруг длинной оси + случайно
CrashConfig.BoardFriction = 0.1
CrashConfig.BoardElasticity = 0.35

-- ── камера падения (CrashCamera) — v6 «кино сбоку» (Daniil 14:45). Таблица Cam живая: F8 (Ride/DevTune) ─────────
CrashConfig.Cam = {
	SwingTime = 0.55, -- с: уход из-за спины вбок (ease in-out)
	SwingArc = 3, -- studs: дуга вверх в середине ухода
	SideDistance = 24, -- studs вбок от траектории («оператор сбоку»)
	SideHeight = 9, -- studs вверх («вертолёт»)
	LeadTime = 0.12, -- с: точка съёмки впереди по ходу = скорость × это …
	LeadMax = 14, -- … не дальше
	Fov = 56, -- длинный объектив = киношный кадр (езда 70–102)
	FovRate = 3, -- 1/с к нужному FOV
	PosRate = 2.2, -- 1/с вертолёт догоняет точку (меньше = тело дольше проплывает по кадру)
	LookRate = 7, -- 1/с взгляд ведёт тело
	MaxBehind = 16, -- studs: дальше этого позади тела по ходу камера не отстаёт (кадр остаётся «сбоку») …
	CatchUpRate = 6, -- … 1/с подтягивание
	DirRate = 1.2, -- 1/с поворот «хода» (точка съёмки не мечется на кувырках)
	BreatheAmp = 0.45, -- studs «дыхания» камеры
	BreatheHz = 0.22,
	BreatheRollDeg = 0.6,
	ZoomHitMin = 35, -- studs/s: с этого удара — лёгкий наезд …
	ZoomBase = 3, -- … ° FOV + …
	ZoomPerSpeed = 0.08, -- … ° на каждый studs/s сверх порога
	ZoomMax = 10, -- ° максимум
	ZoomIn = 10, -- 1/с наезд
	ZoomDecay = 5, -- °/с отпускает
	MinAboveGround = 2.5, -- studs над снегом
	WallPad = 1.5,
	ShakePos = 0.5, -- studs при trauma 1 (сила = trauma²; v2 0.9 — для съёмки сбоку меньше)
	ShakeRotDeg = 1.4,
	ShakeFreq = 16,
	TraumaDecay = 1.6, -- в секунду
	HitTrauma = 1 / 110, -- trauma за 1 studs/s удара (v2 1/70)
	CatchTrauma = 0.3, -- в момент зацепа (v2 0.55)
	BlendOut = 0.6, -- с: плавный возврат к камере игры
}

-- table.freeze только верхнего уровня: Cam остаётся живой для F8.
return table.freeze(CrashConfig)
