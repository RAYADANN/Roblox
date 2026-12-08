--!strict
-- Все числа паркура (GDD §4.1, §14.3: «как в RA»). Тюнятся только по ощущениям Daniil.
-- Владелец: coder-feel. Код движения читает значения отсюда, магических чисел в movement/* нет.
-- Единицы: studs, секунды, studs/s, градусы. Ядро (shared/movement/ParkourMotor) общее для игрока и ботов.

local MovementConfig = {}

-- Бег / наземное управление
-- movement_v2: быстрее и резче (эталон Knife Duels / RA, docs/references/anims/movement_refs_v2.md)
MovementConfig.RunSpeed = 22.5 -- studs/s (gameplay_tune_v1: было 26, −13,5 % — трудно попадать; v1 было 22; Roblox по умолчанию 16)
MovementConfig.GroundAccel = 225 -- (было 260) studs/s²: 0 → RunSpeed за 0,1 с (мгновенный отклик, но не телепорт)
MovementConfig.GroundDecel = 182 -- (было 210) studs/s²: остановка за ~0,12 с
MovementConfig.OverspeedDecel = 15.5 -- (было 18) studs/s²: импульс выше RunSpeed на земле гаснет медленно (слайд/бхоп «несут»)
MovementConfig.OverspeedSlack = 3.5 -- (было 4) studs/s: упёрся в стену — лишняя скорость обрезается до реальной + запас
MovementConfig.TurnRateDeg = 1080 -- град/с: как быстро вектор скорости догоняет направление ввода на земле
-- movement_slowdown_fix: смена направления до этого угла (стрейф W→W+D, A→W, поворот мышью на бегу) — вектор
-- поворачивается без потери скорости; больше (разворот A→D, W→S) — честное торможение через ноль.
MovementConfig.KeepSpeedTurnDeg = 120
MovementConfig.RunTurnRateDeg = 1800 -- град/с: поворот вектора бега за вводом (90° за 0,05 с — почти мгновенно, но без рывка скорости)
MovementConfig.OverspeedClampDelay = 0.1 -- с: импульс выше бега обрезается, только если упор держится столько (кант/шов на кадр не съедает слайд)

-- Земля: защита от ложных «отрывов» (швы, кромки, ступенька вниз — Humanoid теряет пол на кадр-два)
MovementConfig.Ground = {
	LeaveGrace = 0.12, -- с: столько Humanoid может «не видеть» пол, а мы всё ещё бежим (не Air)
	SnapDistance = 1.25, -- studs: пол ближе этого под ногами — это микроперепад, а не обрыв; дальше — сразу Air
}

-- Стены и укрытия на бегу: вектор ходьбы скользит вдоль стены, а не упирается в неё (WallSlide.luau)
MovementConfig.WallSlide = {
	Enabled = true,
	PlayerEnabled = true, -- свой персонаж на клиенте (направление бега — от ядра: MovementInput зовёт Player:Move в RenderStep)
	KeepSpeedBoost = 1.4, -- × cos(угла к стене): до ~45° скорость вдоль стены полная, в лоб плавно → 0
	Radius = 0.45, -- studs: сфера проверки
	HeightOffsets = { 0.3, -0.5 }, -- studs от центра корня: корпус, а не ступенька (низ сферы ≥ ~1,75 над ногами)
	Reach = 0.9, -- studs вперёд сверх шага кадра (край корпуса ~0,5–1,0 от центра)
	MaxNormalY = 0.35, -- |normal.Y| выше — это пол/пандус, не стена
	MinSpeed = 2, -- studs/s: медленнее — не проверяем
}

-- Трение корпуса персонажа (CustomPhysicalProperties на сталкиваемых частях). 0 + большой вес = о стены и
-- углы укрытий не «тормозим» трением. На пол не влияет: Humanoid держит высоту лучом (HipHeight), а не трением.
MovementConfig.BodyFriction = {
	Enabled = true,
	Friction = 0,
	FrictionWeight = 100,
}

-- Группа столкновений живых персонажей: не сталкиваются с трупами-рэгдоллами (server/movement/CharacterCollision)
MovementConfig.CharacterCollisionGroup = "BA_Characters"

-- Воздух
MovementConfig.AirAccel = 74 -- (было 85) studs/s²: управление в воздухе (не даёт разгоняться выше max(текущая, RunSpeed))
MovementConfig.AirSteerDeg = 200 -- град/с: импульс выше бега поворачивает за вводом без потери скорости (air strafe)
MovementConfig.AirDrag = 0 -- studs/s²: потеря горизонтальной скорости в воздухе (0 = импульс сохраняется)

-- Бхоп: прыжок сразу после приземления сохраняет импульс и чуть добавляет (цепочки слайд → прыжок → прыжок)
MovementConfig.BHop = {
	Window = 0.15, -- с после приземления: прыжок в это окно — бхоп (трение на земле в окне не действует)
	MinSpeed = 21, -- studs/s: медленнее — обычный прыжок (было 24)
	Boost = 1.3, -- studs/s за прыжок (было 1.5)
	MaxSpeed = 31, -- studs/s: потолок бхопа (было 36) (выше копить нельзя)
}

-- Прыжок
MovementConfig.JumpHeight = 7.5 -- studs
MovementConfig.CoyoteTime = 0.1 -- с после схода с края, когда прыжок ещё разрешён
MovementConfig.JumpBuffer = 0.12 -- с: нажатие до приземления не теряется
MovementConfig.LandHardSpeed = 55 -- studs/s вертикали: «жёсткое» приземление (сильнее отклик камеры)
MovementConfig.LandMinSpeed = 12 -- studs/s вертикали: ниже — приземление без события

-- Слайд (Ctrl / C / B / кнопка)
MovementConfig.Slide = {
	MinStartSpeed = 12, -- studs/s: медленнее — слайд не начинается (было 14)
	EntryBoost = 10.5, -- studs/s прибавки при входе (22,5 → 33: рывок, который чувствуется; было 12: 26 → 38)
	BoostCooldown = 0.9, -- с: повторный буст не раньше (спам слайда не разгоняет)
	MaxSpeed = 38, -- studs/s потолок (в т.ч. с горки; было 44)
	Friction = 17.5, -- (было 20) studs/s² торможение на ровном (короткий резкий слайд, а не «каток»)
	SlopeAccel = 1.0, -- × g·sin(уклон): вниз по склону разгоняет, вверх — тормозит
	EndSpeed = 15.5, -- studs/s: медленнее — слайд кончается (было 18)
	MaxDuration = 0.85, -- с
	SteerRateDeg = 75, -- град/с: управляемость в слайде
	Cooldown = 0.25, -- с между слайдами
	CancelOnRelease = false, -- true = отпустил кнопку — встал
	JumpBoost = 4.3, -- (было 5) studs/s вперёд при прыжке из слайда (слайд-прыжок — главный способ разогнаться)
	JumpHeightScale = 0.92, -- прыжок из слайда чуть ниже обычного
	LandIntoSlide = true, -- кнопка зажата при приземлении с разгоном → сразу слайд
	BufferTime = 0.2, -- с: нажатие в воздухе перед приземлением
	HipDrop = 0, -- studs: опустить HipHeight во время слайда (0 = только камера; хитбокс — забота анимации 3-го лица)
}

-- Бег по стене
MovementConfig.WallRun = {
	MinSpeed = 12, -- studs/s горизонтали для старта (было 14)
	RequireJump = true, -- цепляемся только в своём прыжке (сход с края вдоль стены не цепляет)
	MinApproachDeg = 3, -- град: скорость должна хоть немного смотреть В стену (ниже — пролетаем мимо)
	MinHeight = 2.2, -- studs от ног до пола под игроком (у самой земли не цепляемся)
	CheckDistance = 2.4, -- studs: луч вбок от центра корня
	MaxApproachDeg = 60, -- град между скоростью и плоскостью стены (больше — это «в лоб», а не вдоль)
	MaxNormalY = 0.3, -- |normal.Y| выше — это не стена
	Duration = 1.25, -- с максимум
	GravityScale = 0.22, -- доля workspace.Gravity во время бега
	EntryLift = 7, -- studs/s вверх при входе (минимум)
	MaxEntryUp = 16, -- studs/s: вертикальная скорость при входе обрезается сверху
	MaxFall = 18, -- studs/s: быстрее падать по стене нельзя
	SpeedKeep = 1.0, -- × горизонтальная скорость входа (не ниже MinSpeed)
	SpeedDecay = 2.6, -- studs/s² вдоль стены (было 3)
	Stick = 5, -- studs/s в стену, чтобы не отлипать на неровностях
	RequireForwardInput = true, -- нужно держать «вперёд» вдоль стены
	PushOffDot = 0.55, -- ввод от стены сильнее этого — отцепиться
	JumpOut = 18, -- studs/s от стены при прыжке (было 21; вертикаль JumpUp не трогаем — высота паркура та же)
	JumpUp = 25, -- studs/s вверх при прыжке
	JumpAlongKeep = 1.0, -- × скорость вдоль стены после прыжка
	JumpLookInfluence = 0.35, -- 0..1: насколько направление взгляда меняет вектор прыжка
	ReattachCooldown = 0.3, -- с после отрыва до следующей стены
	SameWallDot = 0.94, -- нормали ближе этого = «та же стена» (повторно только после земли)
	MaxPerAir = 3, -- стен подряд без касания земли
}

-- Перелаз (vault) — через низкие препятствия при движении вперёд
MovementConfig.Vault = {
	MinHeight = 1.5, -- studs от ног: ниже — не препятствие (ступенька Humanoid / кант / шов)
	MaxHeight = 4.2, -- studs от ног
	TaggedMaxHeight = 5.2, -- для частей с тегом Vaultable
	MaxDepth = 4.5, -- studs: толще — это уступ, на него забираемся (Climb), а не перелезаем
	CheckBase = 2.0, -- studs вперёд от края корня
	CheckPerSpeed = 0.07, -- + studs на 1 studs/s скорости (на бегу замечаем раньше)
	MinForwardDot = 0.5, -- ввод/скорость должны смотреть на препятствие
	Duration = 0.3, -- с при RunSpeed
	MinDuration = 0.2,
	ApexClearance = 1.1, -- studs над верхом препятствия для корня-центра «в низком профиле»
	ExitSpeedMin = 15.5, -- studs/s после перелаза (было 18)
	SpeedBoost = 1.05, -- × скорость входа
	-- Авто-перелаз (без Space). С бега выключен: перелаз по Space предсказуем (укрытия в бою не «перепрыгиваются» сами).
	AutoOnRun = false, -- true = сам на бегу, только если бежишь прямо на препятствие (пороги ниже)
	AutoInSlide = true, -- слайд в препятствие → перелаз (слайд — явное действие)
	AutoMaxHeight = 3.6,
	AutoMinHeight = 2.0, -- studs: ниже авто-перелаз не срабатывает никогда
	AutoMinSpeed = 15.5, -- studs/s (~0,7 бега; было 18)
	AutoMinInputDot = 0.9, -- ввод и скорость смотрят на препятствие почти прямо (≈ ±25°)
	LandSearch = 8, -- studs вниз за препятствием в поиске пола
}

-- Подъём (climb / mantle) на высокие уступы
MovementConfig.Climb = {
	MaxHeight = 9.5, -- studs от ног до верха уступа (с земли, по прыжку)
	MinHeight = 3.0, -- studs: ниже — уступ/цоколь берётся обычным прыжком, а не анимацией подъёма (тег Climbable — от Vault.MinHeight)
	RequireMoveInput = true, -- Space у уступа без ввода «вперёд» — обычный прыжок на месте
	TaggedMaxHeight = 12, -- для частей с тегом Climbable
	AirReach = 6.0, -- studs: в воздухе хватаемся, если верх не выше ног + это
	MinForwardDot = 0.55, -- дальность поиска уступа общая с Vault (CheckBase + CheckPerSpeed)
	MinTopNormalY = 0.7, -- верх должен быть полом
	Duration = 0.48, -- с при максимальной высоте; ниже — быстрее
	MinDuration = 0.22,
	ExitSpeed = 10.5, -- studs/s вперёд после подъёма (было 12)
	ForwardOnTop = 1.4, -- studs вглубь уступа
	AutoInAir = true, -- в воздухе с вводом «вперёд» — хватаемся сами
	AutoInAirNeedsJump = true, -- …только в своём прыжке (сошёл с края — просто падаешь)
	AirMinHeight = 0.6, -- studs: верх уступа ниже ног + это — и так пролетим/приземлимся, не хватаемся
	Cooldown = 0.2,
}

-- Проверки поверхностей (raycast) и теги (CollectionService)
MovementConfig.Probe = {
	SphereRadius = 0.9, -- studs: проверка свободного места для корпуса
	StandHeight = 5, -- studs: свободная высота над верхом, чтобы встать
	GroundExtra = 1.2, -- studs ниже ног для луча пола
	IgnoreCharacters = true, -- модели с Humanoid не являются поверхностью
	AnySurface = true, -- любая подходящая поверхность; false = только по тегам ниже
	MinFaceWidth = 1.6, -- studs: препятствие уже этого (столбик, декор) — не перелаз/подъём; теги Vaultable/Climbable — без проверки
}

MovementConfig.Tags = {
	WallRunnable = "WallRunnable", -- всегда можно (даже при AnySurface = false)
	Vaultable = "Vaultable", -- можно и выше (TaggedMaxHeight)
	Climbable = "Climbable",
	NoWallRun = "NoWallRun", -- исключения
	NoVault = "NoVault",
	NoClimb = "NoClimb",
	NoParkour = "NoParkour",
}

-- Атрибуты персонажа (контракт docs/contracts.md)
MovementConfig.Attributes = {
	MoveState = "MoveState", -- "Run"/"Slide"/"WallRun"/"Vault"/"Climb"/"Air"
	Speed = "Speed", -- горизонтальная скорость, studs/s, шаг 0.5
	WallSide = "WallSide", -- -1 стена слева, 1 справа, 0 нет
}
MovementConfig.SpeedAttributeStep = 0.5 -- атрибут Speed меняется не чаще, чем на этот шаг

-- Телефон: динамический стик движения (mobile_input_v1, как в RA). Появляется под пальцем в левой зоне экрана;
-- правая часть — обзор свайпом (LookInput). Радиус — доля короткой стороны экрана (одинаков на любом телефоне).
MovementConfig.TouchStick = {
	ZoneFrac = 0.5, -- касание левее этой доли ширины экрана — стик, правее — обзор
	RadiusFrac = 0.11, -- ход ручки от центра (доля короткой стороны экрана)
	MinRadiusPx = 44, -- не меньше (маленькие экраны)
	Deadzone = 0.12, -- доля радиуса: дрожь пальца не двигает персонажа
	Exponent = 1.0, -- кривая отклонения (1 = линейно; бег в шутере — полный ход почти сразу)
	FullAt = 0.85, -- доля радиуса, с которой ввод = 1 (не нужно тянуть до самого края)
	FollowFinger = true, -- палец ушёл дальше радиуса — центр стика тянется за ним (разворот без отрыва пальца)
	EdgeMarginFrac = 1.15, -- центр стика не ближе радиус×это к краю экрана (кольцо целиком видно)
}

-- Прочее
MovementConfig.MaxStepDt = 1 / 20 -- с: длинный кадр (лаг) режется, чтобы не «телепортироваться»
MovementConfig.DisableHumanoidClimbing = true -- лестницы/фермы Roblox не мешают нашему Climb

return MovementConfig
