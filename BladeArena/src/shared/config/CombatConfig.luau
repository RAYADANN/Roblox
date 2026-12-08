--!strict
-- Все числа боя метательными ножами. Тюнятся только по ощущениям Daniil (GDD §3.1, §14).
-- Владелец: coder-combat. Код читает значения отсюда, магических чисел в combat/* нет.

local CombatConfig = {}

-- Нож по умолчанию (§14.1: 1 нож + 1 текстура). Модель: ReplicatedStorage.Assets.Knives.<Id>.
CombatConfig.DefaultKnifeId = "Kunai" -- v3: "Kunai" (A) | "Tactical" (B)
-- vfx v2: эффект-скин ножа по умолчанию (ReplicatedStorage.Assets.KnifeFx.<имя>, через KnifeFx.Apply).
-- "QuartzWhite" | "CyanSurge" | "GoldenGlint" | "EmberBlaze" | "VoidStorm" | "" (без эффекта). Только визуал, клиент.
CombatConfig.DefaultKnifeFx = "" -- эффекты на оружии отключены (Daniil 20.11 12:50, сделает сам)

-- Обойма и темп (§3.1)
CombatConfig.MagazineSize = 8
CombatConfig.ThrowInterval = 0.22 -- с между бросками (руки чередуются)
CombatConfig.ReloadTime = 1.5 -- с, не прерывается (§14.4, как в RA)
CombatConfig.AutoReloadOnEmpty = true
CombatConfig.HoldToThrow = true -- удержание ЛКМ/R2 = броски в темпе
CombatConfig.InputBufferTime = 0.12 -- нажатие чуть раньше готовности не теряется

-- Полёт (§3.2)
CombatConfig.KnifeSpeed = 900 -- studs/s. ЕДИНСТВЕННЫЙ параметр скорости полёта (gameplay_v2): клиент, сервер, боты
-- читают его через KnifeBallistics.speed(). «Быстрее, как пули» — поднять это число (напр. 1800–2700).
-- Быстрый тест в Studio без правки кода: на СЕРВЕРЕ workspace:SetAttribute("BA_KnifeSpeedMul", 2.5) (1..MaxMul).
CombatConfig.KnifeSpeedTest = {
	Attribute = "BA_KnifeSpeedMul", -- только Studio; в игре игнорируется
	MaxMul = 3,
}
CombatConfig.KnifeGravity = 12 -- studs/s² вниз («почти без гравитации»; workspace.Gravity = 196)
CombatConfig.MaxRange = 650 -- studs; дальше нож исчезает
CombatConfig.SimStep = 1 / 60 -- шаг симуляции снаряда на сервере, с

-- Визуал полёта
CombatConfig.SpinMode = "Roll" :: "Roll" | "Tumble" | "None" -- Roll = вокруг оси полёта (кунай Jett)
CombatConfig.SpinRate = 1800 -- град/с
CombatConfig.VisualConvergeDistance = 18 -- studs: визуальный нож сходится от руки к лучу прицела
CombatConfig.HandOffsetRight = Vector3.new(0.9, -0.7, -1.2) -- от камеры, если вьюмодель не дала точку
CombatConfig.HandOffsetLeft = Vector3.new(-0.9, -0.7, -1.2)
CombatConfig.FirstPersonOriginMax = 2.5 -- studs камера↔голова: дальше считаем 3-е лицо и бросаем от головы
CombatConfig.PoolPrewarm = 16 -- моделей ножа заранее (без клонирования в бою)
CombatConfig.AmmoResyncDelay = 0.6 -- с после броска, когда клиент сверяет счёт ножей с сервером
CombatConfig.RemoteFastForwardMax = 0.05 -- с: насколько «догоняем» чужой нож при запоздалой репликации

-- Втыкание (§3.2)
CombatConfig.StuckLifetime = 8 -- с
CombatConfig.MaxStuckKnives = 48 -- лимит воткнутых ножей (пул на клиенте; старые переиспользуются)
CombatConfig.StickDepth = 0.35 -- studs: на сколько лезвие уходит в поверхность
CombatConfig.StickNormalAlign = 0.55 -- 0 = по направлению полёта, 1 = строго по нормали
CombatConfig.WobbleAngleDeg = 9
CombatConfig.WobbleFrequency = 22 -- Гц
CombatConfig.WobbleDecay = 0.09 -- с, постоянная затухания
CombatConfig.StuckFadeTime = 0.35 -- с перед исчезновением
CombatConfig.MaxBodyKnives = 6 -- ножей, торчащих в одном теле

-- Разброс (§3.1: 0 стоя, небольшой в беге/прыжке — сверить с RA)
CombatConfig.SpreadStandingDeg = 0
CombatConfig.SpreadMovingDeg = 0.6
CombatConfig.SpreadAirDeg = 1.6
CombatConfig.SpreadSlideDeg = 1.0
CombatConfig.SpreadWallRunDeg = 1.0
CombatConfig.SpreadMovingSpeed = 4 -- studs/s: быстрее — считается «в движении»
CombatConfig.AimSpreadMultiplier = 0.35

-- Прицел M2 (§3.1). FOV меняет камера coder-feel по атрибуту Aiming × AimFovScale.
CombatConfig.AimFovScale = 0.82

-- Попадание (§3.3, §14.5): любое попадание = убийство
-- Стандартный хитбокс по имени части (читает server/combat/HitboxHistory). gameplay_tune_v1: размеры стандартного R15 (scale 1, BodyType/Proportion 0), замер CreateHumanoidModelFromDescription.
-- Хитбокс одинаков для всех аватаров; части не из списка — по своему Size.
CombatConfig.StandardHitbox = {
	HumanoidRootPart = Vector3.new(2, 2, 1),
	Head = Vector3.new(1.2, 1.2, 1.2),
	UpperTorso = Vector3.new(2, 1.6, 1),
	LowerTorso = Vector3.new(2, 0.4, 1),
	LeftUpperArm = Vector3.new(1, 1.169, 1),
	RightUpperArm = Vector3.new(1, 1.169, 1),
	LeftLowerArm = Vector3.new(1, 1.052, 1),
	RightLowerArm = Vector3.new(1, 1.052, 1),
	LeftHand = Vector3.new(1, 0.3, 1),
	RightHand = Vector3.new(1, 0.3, 1),
	LeftUpperLeg = Vector3.new(1, 1.217, 1),
	RightUpperLeg = Vector3.new(1, 1.217, 1),
	LeftLowerLeg = Vector3.new(1, 1.193, 1),
	RightLowerLeg = Vector3.new(1, 1.193, 1),
	LeftFoot = Vector3.new(1, 0.3, 1),
	RightFoot = Vector3.new(1, 0.3, 1),
} :: { [string]: Vector3 }
CombatConfig.HeadshotPart = "Head" -- coder-hs 27.11: попадание в эту часть хитбокса = хедшот (KnifeKill.headshot)
-- coder-hs2 28.11 (RA C6, одобрено Daniil): бонус убийце-игроку за хедшот поверх MatchConfig.KillCoins (10 + 5 = 15;
-- пасс 2× Coins умножает сумму целиком). XP за хедшот — LevelConfig.Xp.headshot.
CombatConfig.HeadshotCoins = 5
CombatConfig.HitboxPadding = 0.25 -- studs, «играем на стороне игрока»
CombatConfig.KillImpulse = 70 -- studs/s, импульс рэгдоллу по направлению ножа
CombatConfig.KillImpulseUp = 12 -- studs/s вверх, чтобы тело красиво срывалось
CombatConfig.RagdollMaxAngleDeg = 70

-- Сервер: лаг-компенсация и анти-чит (§9)
CombatConfig.HistorySeconds = 1.0
CombatConfig.HistoryHz = 60
CombatConfig.MaxRewind = 0.4 -- с, ограничение перемотки
CombatConfig.InterpDelay = 0.1 -- с, задержка интерполяции чужих персонажей у клиента Roblox
CombatConfig.CadenceTolerance = 0.7 -- доля ThrowInterval: джиттер сети не режет честные броски
CombatConfig.ReloadTolerance = 0.12 -- с: бросок за миг до конца перезарядки на сервере принимается
CombatConfig.OriginTolerance = 5 -- studs от головы на сервере
CombatConfig.OriginSpeedAllowance = 1.2 -- × скорость × задержка (быстрое движение)
CombatConfig.OriginReplicationLag = 0.3 -- с (coder-hitreg 30.11): отставание своего персонажа на сервере сверх пинга (буфер физики)
CombatConfig.CoarseHitRadius = 9 -- studs: грубая отсечка до точной проверки частей
-- coder-hitreg 30.11: окно лаг-компенсации. Задержка интерполяции чужих бойцов у клиента плавает (≈0,05–0,25 с),
-- а InterpDelay — одна оценка. Если в момент histTime промах, сервер пробует ещё Samples моментов назад до Back с
-- и вперёд до Forward с (только броски игроков). Back 0 и Forward 0 — строгая проверка, как раньше.
CombatConfig.LagCompSlack = {
	Back = 0.1, -- с
	Forward = 0.05, -- с
	Samples = 2,
}

-- Телефон / геймпад (§4.4)
CombatConfig.AimAssist = {
	Touch = false, -- Daniil 01.12: на телефоне камера к врагу НЕ тянется
	TouchMagnetism = true, -- Daniil 01.12: но бросок на телефоне чуть докручивается к цели (вдали без предикта не попасть)
	Gamepad = true,
	MaxDistance = 220,
	ConeDeg = 7, -- цель ищется в этом конусе от центра прицела
	PullStrength = 3.2, -- доля угловой ошибки за секунду
	MaxPullDegPerSec = 18,
	AimingMultiplier = 1.3,
	MagnetismConeDeg = 2.5, -- бросок «докручивается» к цели в этом конусе
	MagnetismMaxDeg = 1.5,
	TargetPartNames = { "UpperTorso", "Torso", "HumanoidRootPart" },
	SearchHz = 20,
}

-- Авто-бросок (gameplay_v2): на телефоне кнопки броска нет — нож летит сам, когда центр экрана наведён на врага.
-- Проверка: луч из центра экрана против хитбокса врага (части тела) с допуском AimRadius + прямая видимость.
-- Темп и обойма — обычные (ThrowInterval, MagazineSize, перезарядка). ПК не меняется (Mouse = автобросок выключен).
CombatConfig.AutoThrow = {
	Touch = true,
	Gamepad = false,
	Delay = 0.12, -- с: прицел должен держаться на враге столько, прежде чем полетит первый нож (не от случайного касания)
	AimRadius = 0.6, -- studs: допуск вокруг хитбокса (aim-assist радиус)
	AimRadiusDeg = 0.5, -- град: допуск не меньше этого угла (на дальних дистанциях радиус растёт)
	MaxDistance = 220, -- studs
	ReleaseGrace = 0.08, -- с: прицел соскочил на миг (тряска, стрейф) — серия не сбрасывается
	SkipInvulnerable = true, -- не тратить ножи на врага с защитой спавна
	HideTouchButtons = { "throw", "aim" }, -- кнопки, которых нет на телефоне при авто-броске (id из MobileControls)
}

-- Обводка бойцов (gameplay_v2): Highlight, видна только в прямой видимости (Occluded).
-- Убийца после твоего возрождения виден сквозь стены (AlwaysOnTop) KillerRevealTime с или пока не умрёт.
CombatConfig.Outline = {
	Enabled = true,
	TeamAttribute = "Team", -- командные режимы: одинаковое непустое значение на Player/модели бота = союзник
	MaxOutlines = 12, -- лимит своих Highlight (движок рисует ≤ 31 одновременно на всё; остальное — VFX)
	MaxDistance = 400, -- studs: дальше обводка не рисуется (телефон)
	UpdateHz = 6, -- пересчёт списка (не каждый кадр)
	KillerRevealTime = 10, -- с
	Enemy = { Fill = Color3.fromRGB(255, 40, 40), FillTransparency = 0.82, Outline = Color3.fromRGB(255, 45, 45), OutlineTransparency = 0 },
	Ally = { Fill = Color3.fromRGB(60, 150, 255), FillTransparency = 0.85, Outline = Color3.fromRGB(70, 160, 255), OutlineTransparency = 0 },
	Killer = { Fill = Color3.fromRGB(255, 40, 40), FillTransparency = 0.6, Outline = Color3.fromRGB(255, 80, 60), OutlineTransparency = 0 },
}

-- Имена в мире (контракт для builder / coder-systems / ботов)
CombatConfig.ParticipantsFolder = "Participants" -- workspace.Participants: модели ботов
CombatConfig.ClientFxFolder = "KnifeFX" -- локальная папка клиента для визуальных ножей
CombatConfig.StickMaterialAttribute = "KnifeStick" -- атрибут части: материал втыкания для VFX/звука
CombatConfig.InvulnerableAttribute = "Invulnerable" -- ставит спавн; снимается при броске (§3.4)
CombatConfig.RagdollCollisionGroup = "KnifeRagdoll"

return CombatConfig
