--!strict
-- Камера от первого лица и вьюмодель (GDD §4.2, §4.3). Тюнятся только по ощущениям Daniil.
-- Владелец: coder-feel. Единицы: градусы, studs, секунды. Пружины: Freq — Гц, Damping — 1 = без перелёта.

local CameraConfig = {}

-- Поле зрения
CameraConfig.Fov = 80 -- по умолчанию (настройка игрока 70–100)
CameraConfig.FovMin = 70
CameraConfig.FovMax = 100
CameraConfig.AimFovScale = 0.82 -- fallback, если нет CombatConfig.AimFovScale
CameraConfig.FovSpring = { Freq = 4.5, Damping = 0.9 }

-- Толчок FOV от скорости и слайда
CameraConfig.SpeedFov = {
	StartSpeed = 23.5, -- studs/s (gameplay_tune_v1: было 27): чуть выше бега (MovementConfig.RunSpeed 22,5) — обычный бег не «дышит»
	FullSpeed = 35, -- studs/s (было 40): полная добавка (слайд, бхоп, слайд-прыжок)
	MaxAdd = 9, -- градусов
}
CameraConfig.SlideFovAdd = 6 -- градусов сверху, пока слайд
CameraConfig.WallRunFovAdd = 3
-- Толчки FOV на событиях скорости (импульс пружины FOV, градусов пика): «рывок вперёд» ощущается сразу.
CameraConfig.FovPunch = {
	Slide = 4, -- вход в слайд
	SlideJump = 3, -- прыжок из слайда
	BHop = 2, -- прыжок сразу после приземления (бхоп)
	Wall = 2, -- прыжок от стены
}

-- Положение глаз
CameraConfig.EyeAboveHead = 0.15 -- studs над центром головы (меряется по позе спавна, от корня)
CameraConfig.EyeHeightSpring = { Freq = 9, Damping = 1 } -- ступеньки/подъёмы без рывка по вертикали (только на земле)
-- Сглаживание позиции глаз (movement_v2): физика персонажа шагает своими тиками (240/60 Гц), а кадры идут с другим
-- шагом — корень сдвигается за кадр то на 0,6, то на 1,0 от v·dt («прерывистость» при беге). Камера идёт по
-- предсказанию v·dt (сглаженная скорость) и мягко подтягивается к настоящему корню; отставание ограничено.
CameraConfig.EyeSmoothing = {
	Enabled = true,
	VelocityWindow = 0.1, -- с: скорость для предсказания — по смещению корня за это окно (больше — ровнее, но позже)
	CatchUpRate = 8, -- 1/с: как быстро ошибка предсказания уходит в ноль (больше — точнее, но больше дрожи)
	StopRatio = 0.5, -- настоящая скорость ниже этой доли сглаженной — это остановка, камера идёт по настоящей
	MaxError = 0.4, -- studs: дальше этого от настоящего корня камера не отходит (стены, резкий стоп)
	SnapDistance = 6, -- studs: больше — телепорт/респаун, камера прыгает сразу
}
CameraConfig.SlideDrop = 1.7 -- studs вниз в слайде (низкий профиль)
CameraConfig.SlideDropSpring = { Freq = 6, Damping = 0.85 }
CameraConfig.PitchLimitDeg = 86

-- Крен и наклоны
CameraConfig.WallRunRollDeg = 10 -- от стены
CameraConfig.SlideRollDeg = 5 -- наклон в слайде (как в Knife Duels — заметно, но горизонт читается)
CameraConfig.StrafeRollDeg = 2.2 -- наклон при стрейфе на бегу и в воздухе
CameraConfig.AirStrafeRollScale = 0.6 -- доля StrafeRollDeg в полёте (стрейф в воздухе тоже «кренит»)
CameraConfig.RollSpring = { Freq = 5, Damping = 0.85 }

-- Приземление: просадка + кивок
CameraConfig.Land = {
	MinSpeed = 14, -- studs/s вертикали
	DropPerSpeed = 0.022, -- studs на 1 studs/s
	DropMax = 0.95,
	PitchPerSpeed = 0.06, -- градусов на 1 studs/s
	PitchMax = 3.5,
	HardTrauma = 0.22, -- тряска на жёстком приземлении (MovementConfig.LandHardSpeed)
}
CameraConfig.LandSpring = { Freq = 5.5, Damping = 0.55 } -- позиция: лёгкий «пружинящий» отскок

-- Отдача броска (кик)
CameraConfig.Kick = {
	PitchDeg = 0.9, -- вверх на силу 1
	YawDeg = 0.25, -- в сторону руки
	RollDeg = 0.5,
	FovPunch = -0.6, -- градусов (лёгкий «укол» вперёд)
}
CameraConfig.KickSpring = { Freq = 9, Damping = 0.55 }

-- Прочие события движения (ощущение «толчка» камеры)
CameraConfig.JumpPitchDeg = -0.8 -- кивок вниз при отрыве
CameraConfig.WallJumpRollKick = 4 -- град: камера «выпрямляется» с рывком при прыжке со стены
CameraConfig.VaultPitchDeg = 3 -- кивок вниз на перелазе
CameraConfig.ClimbPitchDeg = 5

-- Тряска (trauma²): события добавляют травму, она затухает
CameraConfig.Shake = {
	MaxDeg = 2.2,
	MaxOffset = 0.12, -- studs
	Freq = 22, -- частота шума
	Decay = 1.8, -- травмы в секунду
}
CameraConfig.ReduceMotionScale = 0.35 -- SettingsManager.isReduceMotion → эффекты слабее

-- Чувствительность (отдельно ПК / телефон / геймпад). Настройки ui вызывают FirstPersonCamera.setSensitivity.
CameraConfig.Sensitivity = {
	Mouse = 1.0, -- множитель
	Touch = 1.0,
	Gamepad = 1.0,
	AimScale = 0.75, -- при прицеле (Aiming)
}
CameraConfig.MouseDegPerPixel = 0.3 -- UserInputService:GetMouseDelta уже учитывает настройку Roblox
CameraConfig.TouchDegPerScreenHeight = 160 -- свайп на всю высоту экрана = столько градусов
CameraConfig.Gamepad = {
	YawDegPerSec = 280,
	PitchDegPerSec = 190,
	Deadzone = 0.14,
	Exponent = 1.7, -- кривая стика: точность в центре, скорость на краю
	RampTime = 0.18, -- с до полной скорости при резком отклонении (без рывка)
}

-- Вьюмодель (руки + нож), рендер «поверх мира»: модель уменьшена и висит у самых глаз,
-- поэтому не входит в стены; FOV компенсируется — руки выглядят как при собственном FOV.
local V = Vector3.new -- коротко для пресетов позы

-- Поза G (Blade Storm): общая часть G1/G2 — открытые ладони снизу по углам, пальцы веером.
local G_HANDS = {
	Wrist = V(0.8, -0.1, -0.3),
	LowerDir = V(-0.3, 0.55, -1),
	UpperDir = V(-0.3, 0.55, -1),
	HandDir = V(0.15, 1, -0.25), -- кисть отогнута вверх: ладонь «толкает» вперёд
	RollDeg = -10,
	HandRollDeg = 0,
	HandSize = V(0.36, 0.3, 0.13), -- плоская ладонь вместо кулака-кубика
	Fingers = { Size = V(0.07, 0.36, 0.07), Spread = 60, Curl = 6, Thumb = { Pos = V(0.5, 0.1, 0), RotDeg = V(0, 0, 70) } },
	Knife = { Scale = 0.6 }, -- размер парящих ножей (× KnifeVisual — как в руках)
	Left = { Wrist = V(0.8, -0.1, -0.3) },
	Send = { Offset = V(-0.06, 0.14, -0.4), PitchDeg = 22, Duration = 0.3, Peak = 0.3 },
}
local function gPose(float: { [string]: any }): { [string]: any }
	local p = table.clone(G_HANDS)
	local f = table.clone(float)
	f.Send = G_HANDS.Send
	p.Send = nil
	p.Float = f
	return p
end
-- G1: дуга из всех 8 ножей над правой рукой (как у Jett)
local G1_POSE = gPose({
	Groups = { { Side = "R", Count = 8, Center = V(0.78, -0.05, -0.5), Radius = 0.75, ArcFrom = 78, ArcTo = -22, TiltDeg = 25, FaceYawDeg = 0 } },
	BobAmp = 0.03, BobFreq = 0.55, BobRollDeg = 6, Follow = 0.45, GatherTime = 0.28, GatherSpan = 0.85, SlideRate = 14,
})
-- G2: по 4 ножа над каждой рукой, симметрично
local G2_POSE = gPose({
	Groups = {
		{ Side = "R", Count = 4, Center = V(1.05, 0.0, -0.5), Radius = 0.7, ArcFrom = 75, ArcTo = 15, TiltDeg = 25, FaceYawDeg = 0 },
		{ Side = "L", Count = 4, Center = V(1.05, 0.0, -0.5), Radius = 0.7, ArcFrom = 75, ArcTo = 15, TiltDeg = 25, FaceYawDeg = 0 },
	},
	BobAmp = 0.03, BobFreq = 0.55, BobRollDeg = 6, Follow = 0.45, GatherTime = 0.28, GatherSpan = 0.85, SlideRate = 14,
})

-- G3 (основной вариант G по правке Daniil, кадры jett_01/02): блочные кисти Roblox без пальцев, руки внизу ближе
-- к центру, ладони слегка раскрыты; ножи — столбики 4+4 у левого и правого края экрана, лежат горизонтально
-- остриём к центру и чуть вперёд, привязаны к камере (Layout = "Column"; X/Y/Z — ед. рук от камеры, -Z вперёд).
local G3_POSE = {
	-- руки подняты к нижней трети экрана, идут из нижних углов (видно предплечья с рукавом); блоков-кистей нет
	Wrist = V(0.7, 0.0, -0.5),
	LowerDir = V(-0.3, 0.35, -1),
	UpperDir = V(-0.3, 0.35, -1),
	HandDir = V(-0.3, 0.35, -1), -- кисть по оси руки (сам блок кисти скрыт — HideHands)
	HideHands = true, -- просто руки игрока, без отдельных блоков-кистей
	RollDeg = -20,
	HandRollDeg = 0,
	Knife = { Scale = 0.5 },
	Left = { Wrist = V(0.7, 0.0, -0.5) }, -- симметрично правой
	Float = {
		-- X/Y/Z — центр ножа, ед. рук от камеры (-Z вперёд). Стороны симметричны: левый столбик — зеркало правого
		-- (код зеркалит X, Jitter.X и Twist.X), по правке Daniil 21.11 «правая сторона лучше — сделать обе так».
		-- ForwardDeg — поворот острия от «строго к центру» к «вперёд по взгляду» (50° = ~40° к оси камеры).
		Groups = {
			{ Side = "R", Count = 4, Layout = "Column", X = 1.4, Y = -0.3, Step = 0.2, Z = -1.2, ZStagger = 0.22, Inset = 0.05,
				ForwardDeg = 74, DownDeg = -8, FaceUpDeg = 30,
				Jitter = { V(0.04, 0.03, 0.08), V(-0.05, 0, -0.06), V(0.06, -0.02, 0.1), V(-0.02, 0.02, -0.04) },
				Twist = { V(-6, 4, 0), V(5, -3, 0), V(-3, 6, 0), V(7, -2, 0) } },
			{ Side = "L", Count = 4, Layout = "Column", X = 1.4, Y = -0.3, Step = 0.2, Z = -1.2, ZStagger = 0.22, Inset = 0.05,
				ForwardDeg = 74, DownDeg = -8, FaceUpDeg = 30,
				Jitter = { V(0.04, 0.03, 0.08), V(-0.05, 0, -0.06), V(0.06, -0.02, 0.1), V(-0.02, 0.02, -0.04) },
				Twist = { V(-6, 4, 0), V(5, -3, 0), V(-3, 6, 0), V(7, -2, 0) } },
		},
		BobAmp = 0.018, BobFreq = 0.5, BobRollDeg = 4, LagRate = 14, LagMaxDeg = 4,
		GatherTime = 0.28, GatherSpan = 0.85, SlideRate = 12,
		Send = { Offset = V(-0.06, 0.12, -0.35), PitchDeg = 18, Duration = 0.3, Peak = 0.3 },
	},
}

CameraConfig.Viewmodel = {
	Scale = 0.3, -- модель в «единицах рук» × Scale = studs у камеры
	-- Руки v4 (docs/reports/arms_v4.md): «как в Revolver Arena» — короткие блочные руки цвета аватара низко
	-- в нижних углах, видны кисть и чуть запястья; кунай крупный и главный, центр и прицел свободны.
	-- Все размеры — в единицах рук (1 ед. = Scale studs у камеры).
	Arm = {
		Thickness = 0.35, -- сечение руки (квадрат, Roblox-блок)
		LowerLength = 0.42, -- предплечье: локоть → запястье
		ShoulderFromElbow = 0.45, -- ось «плеча» (точка поворота клипов) — столько от локтя
		UpperLength = 2.2, -- продолжение руки назад за край кадра
		HandSize = Vector3.new(0.37, 0.26, 0.37), -- кисть-блок (X/Z — поперёк, Y — вдоль руки)
		ShirtSleeves = true, -- рубашка аватара на предплечье (вырезка шаблона)
		SleeveFrom = 0.55, -- доля руки на шаблоне рубашки, с которой начинается видимый рукав (0 — плечо, 1 — кисть)
	},
	-- Базовая поза (единицы рук от корня; корень = камера + (0, -0.6, -1.05)); левая — зеркально по X,
	-- со своими значениями из Pose.Left. Рука почти «в экран» (вперёд-вверх-внутрь), поэтому от кисти назад
	-- она сразу уходит за нижний край. Замер (OwnFov 74, 16:9) — в arms_v4.md.
	Pose = {
		Wrist = Vector3.new(1.0, -0.32, 0.05), -- сустав запястья правой руки (кулак в правом нижнем углу)
		LowerDir = Vector3.new(-0.32, 0.75, -1), -- локоть → запястье
		UpperDir = Vector3.new(-0.32, 0.75, -1), -- плечо → локоть (прямая рука, как в RA)
		HandDir = Vector3.new(-0.32, 0.75, -1), -- запястье → кисть (продолжение руки)
		RollDeg = -18, -- поворот предплечья вокруг своей оси
		HandRollDeg = 0,
		-- Нож в кулаке (Attachment KnifeR в RightHand, единицы рук; -Z = лезвие).
		-- Клинок почти продолжает руку (−75° = 15° вверх от оси кулака): рукоять уходит в кулак и руку, кольцо не торчит.
		-- Offset — сдвиг вдоль клинка, чтобы кулак держал рукоять. Scale — размер ножа ТОЛЬКО в руках (в полёте — настоящий).
		-- 20.11 (glue): RotDeg.Z = -45 — крен вокруг продольной оси ножа (левая зеркалится кодом): плоскость клинка с узором
		-- скина смотрит на камеру; Offset на (0, +0.08, +0.02) от прежнего (0, -0.3, -0.1) — рукоять глубже в кулаке.
		-- 21.11 (vm-size, docs/reports/vm_knife_size.md): Scale 1.05 -> 1.35 (нож «игрушечный»); узкие ножи
		-- подтягиваются VisualScale ниже (выравнивание по «визуальной массе», а не только по длине Grip→Tip).
		Knife = { Offset = Vector3.new(0, -0.22, -0.08), RotDeg = Vector3.new(-75, 0, -45), Scale = 1.35,
			-- 21.11 (vm-pose, docs/reports/vm_pose_variants.md): пресеты позы на выбор Daniil. Пресет — частичная поза
			-- (Wrist/LowerDir/UpperDir/HandDir/RollDeg/Knife/Left/Fan) поверх базовой. Включить для теста: атрибут VMPose
			-- на LocalPlayer ("A".."F", "" — база). Выбор Daniil — Preset = "X" (пока nil = текущая базовая поза).
			-- Knife.RotDeg посчитан из «клинок в камере: направление + плоскость к камере» (решатель в отчёте).
			-- Fan.R/L — доп. ножи веером: Pos (ед. рук) и RotDeg от Attachment руки (вращение вокруг X = в плоскости клинка).
			Preset = nil :: string?,
			Presets = {
				-- A: вертикальный клинок у краёв экрана, кулак снизу, рука заходит сбоку (обратный хват; реф 02 Valorant)
				A = { Wrist = V(1.1, -0.17, -0.15), LowerDir = V(-0.8, 0.45, -0.55), UpperDir = V(-0.8, 0.45, -0.55), HandDir = V(-0.8, 0.45, -0.55), RollDeg = 0,
					Knife = { Offset = V(0, -0.08, 0), RotDeg = V(-31.9, -17.6, 129.3), Scale = 1.35 },
					Left = { Wrist = V(1.1, -0.17, -0.15) } },
				-- B: прямой хват, руки вытянуты, клинки вперёд-вверх к центру (CS2 / Knife Duels; реф 03-04)
				B = { Wrist = V(1, -0.05, -0.2), LowerDir = V(-0.3, 0.45, -1), UpperDir = V(-0.3, 0.45, -1), HandDir = V(-0.3, 0.45, -1), RollDeg = -18,
					Knife = { Offset = V(0, -0.04, 0.02), RotDeg = V(-72.7, 4.7, 74.4), Scale = 1.35 },
					Left = { Wrist = V(1, -0.05, -0.2) } },
				-- C: веер из 3 кунаев в каждой руке (как A, нож чуть меньше)
				C = { Wrist = V(1, -0.2, -0.15), LowerDir = V(-0.8, 0.45, -0.55), UpperDir = V(-0.8, 0.45, -0.55), HandDir = V(-0.8, 0.45, -0.55), RollDeg = 0,
					Knife = { Offset = V(0, -0.08, 0), RotDeg = V(-30.2, -22.1, 130.2), Scale = 1.15 },
					Left = { Wrist = V(1, -0.2, -0.15) },
					Fan = {
						R = { { Pos = V(0, 0, 0.02), RotDeg = V(24, 0, 0) }, { Pos = V(0, 0, 0.02), RotDeg = V(-24, 0, 0) } },
						L = { { Pos = V(0, 0, 0.02), RotDeg = V(24, 0, 0) }, { Pos = V(0, 0, 0.02), RotDeg = V(-24, 0, 0) } },
					} },
				-- D: руки ниже и шире, клинки почти горизонтально к центру, плашмя к камере
				D = { Wrist = V(1.3, -0.18, -0.1), LowerDir = V(-0.6, 0.45, -0.65), UpperDir = V(-0.6, 0.45, -0.65), HandDir = V(-0.6, 0.45, -0.65), RollDeg = -10,
					Knife = { Offset = V(0, -0.12, 0), RotDeg = V(-80.6, 29.5, 110.2), Scale = 1.35 },
					Left = { Wrist = V(1.3, -0.18, -0.1) } },
				-- E: правая вытянута вперёд (нож у прицела), левая ближе и ниже у края (асимметрия)
				E = { Wrist = V(0.78, 0.04, -0.4), LowerDir = V(-0.3, 0.5, -1), UpperDir = V(-0.3, 0.5, -1), HandDir = V(-0.3, 0.5, -1), RollDeg = -18,
					Knife = { Offset = V(0, -0.16, 0), RotDeg = V(-56.1, -4.1, 81), Scale = 1.35 },
					Left = { Wrist = V(1.25, -0.3, 0.05), LowerDir = V(-0.6, 0.6, -0.55), UpperDir = V(-0.6, 0.6, -0.55), HandDir = V(-0.6, 0.6, -0.55), RollDeg = -10,
						Knife = { Offset = V(0, -0.1, 0), RotDeg = V(-46.1, -13.3, 107.3) } } },
				-- F: кулаки близко внизу по центру, клинки расходятся «V» вверх-наружу (прицел максимально свободен)
				F = { Wrist = V(0.4, -0.24, -0.1), LowerDir = V(0.05, 0.65, -0.75), UpperDir = V(0.05, 0.65, -0.75), HandDir = V(0.05, 0.65, -0.75), RollDeg = 10,
					Knife = { Offset = V(0.05, -0.24, 0), RotDeg = V(-46.2, -37.4, 102.3), Scale = 1.35 },
					Left = { Wrist = V(0.4, -0.24, -0.1) } },
				-- G «Blade Storm» (vm-pose-jett, docs/reports/vm_pose_jett.md; рефы docs/references/vm_pose/jett_*.jpg):
				-- ножи не в руках, а парят дугой перед игроком (ViewmodelFloat); руки — раскрытые ладони с пальцами.
				-- Float.Groups: дуги ножей (ед. рук от корня; L зеркалится), Send — жест «отправить» на броске.
				G1 = G1_POSE,
				G2 = G2_POSE,
				G3 = G3_POSE,
				G = G3_POSE, -- VMPose = "G" → основной вариант (G3)
			} :: { [string]: any },
		},
		-- Левая «скромнее»: дальше, ниже и ближе к краю (в координатах правой руки, зеркалится).
		Left = {
			Wrist = Vector3.new(1.3, -0.4, -0.45),
		},
	},
	-- Выравнивание размера ножей ТОЛЬКО в руках (3-е лицо и полёт не трогает). Скины приводятся к длине Grip→Tip базы,
	-- но узкий клинок (Galaxy, Tactical/Ripper, RoyalStiletto) при той же длине выглядит мельче широкого куная.
	-- Множитель = clamp((RefArea / Area) ^ Exp, Min, Max), Area — площадь силуэта ножа «плашмя» (studs², в масштабе
	-- шаблона; замер tools/viewmodel/knife_visual_mass.luau). Ручная поправка — Override[ключ] (ключ "Kunai@Galaxy"
	-- или "Kunai"), она важнее формулы. Нет замера — 1. Exp 0 = выключить выравнивание.
	KnifeVisual = {
		RefArea = 0.2, -- «эталонный» силуэт (≈ базовый кунай)
		Exp = 0.5, -- 0.5 = равная площадь силуэта; меньше — мягче
		Min = 0.85,
		Max = 1.25,
		Override = {} :: { [string]: number },
		-- Рукоять в кулак: кулак держит точку Grip + GripSink × (Grip→Tip). default — для всех, ключи — поправки.
		GripSink = { default = 0.2, ["Tactical@Ripper"] = 0.1 } :: { [string]: number },
		-- Замер 21.11 (сетка 0.015, вид поперёк плоскости клинка), studs².
		Area = {
			Kunai = 0.218, Tactical = 0.125, TwinFang = 0.143, Tanto = 0.142, Fang = 0.135, Hunter = 0.146,
			Dragon = 0.182, RoyalStiletto = 0.128,
			["Kunai@Grave"] = 0.248, ["Kunai@Mecha"] = 0.247, ["Kunai@Abyss"] = 0.281, ["Kunai@Oni"] = 0.235,
			["Kunai@Celestial"] = 0.300, ["Kunai@Galaxy"] = 0.155, ["Kunai@Whirlwind"] = 0.194,
			["Fang@Rift"] = 0.162, ["Fang@Legion"] = 0.204,
			["RoyalStiletto@Chandelier"] = 0.177, ["RoyalStiletto@Unicorn"] = 0.156,
			["Tactical@Ripper"] = 0.174,
			["TwinFang@AmethystFrost"] = 0.179, ["TwinFang@RoseOpal"] = 0.179, ["TwinFang@Aurora"] = 0.179,
			["TwinFang@BlackOpal"] = 0.179,
			["Dragon@SugarRush"] = 0.195, ["Dragon@Surprise"] = 0.186, ["Dragon@Toxic"] = 0.208,
			["Dragon@FrostDemon"] = 0.177, ["Dragon@Boo"] = 0.156,
			["Tanto@ChristmasTree"] = 0.228,
			["Hunter@Outlaw"] = 0.153, ["Hunter@Corsair"] = 0.174, ["Hunter@Mammoth"] = 0.167,
			["Hunter@Antler"] = 0.180, ["Hunter@Honeyhunter"] = 0.158,
			["Hunter@Vampire"] = 0.178, ["Hunter@SnowGlobe"] = 0.167, ["Hunter@Champion"] = 0.210,
			["Hunter@EyeMonster"] = 0.148, ["Hunter@UFO"] = 0.128,
			["Tactical@Mummy"] = 0.140, ["Tactical@RoboClaw"] = 0.141, ["Tactical@Kraken"] = 0.133,
			["TwinFang@FireIce"] = 0.243, ["RoyalStiletto@Phoenix"] = 0.169, ["RoyalStiletto@Gargoyle"] = 0.178,
			["TwinFang@SunMoon"] = 0.173, ["TwinFang@BatWings"] = 0.198, ["TwinFang@OceanWave"] = 0.181,
			["TwinFang@PlasmaStaff"] = 0.165, ["RoyalStiletto@IceQueen"] = 0.150, ["RoyalStiletto@Cupid"] = 0.182,
			["RoyalStiletto@WishingStar"] = 0.128, ["RoyalStiletto@PoisonApple"] = 0.133,
			["Kunai@Gingerbread"] = 0.206, ["Kunai@Kitsune"] = 0.237, ["Kunai@Void"] = 0.196,
			["Kunai@CottonCandy"] = 0.200, ["Kunai@HolidayLights"] = 0.198,
			["Dragon@Sakura"] = 0.171, ["Dragon@Firework"] = 0.148, ["Dragon@ZombieHand"] = 0.151,
			["Fang@CandyCane"] = 0.179, ["Fang@Medusa"] = 0.176, ["Fang@Sunset"] = 0.137, ["Fang@SpiderQueen"] = 0.175,
			["Fang@SweetTeddy"] = 0.158, ["Fang@PumpkinKing"] = 0.155, ["Dragon@NeonJellyfish"] = 0.149, ["Dragon@JingleBells"] = 0.151,
		} :: { [string]: number },
	},
	RebuildDebounce = 0.25, -- с: смена аватара/одежды → пересборка рук
	OwnFov = 74, -- руки всегда выглядят так, как при этом FOV
	Offset = Vector3.new(0, 0, 0), -- сдвиг корня рук в единицах рук (тюнинг раскладки)
	WallPullback = 0.55, -- единиц: упёрся в стену — руки уходят назад/вниз
	WallProbe = 2.2, -- единиц: дальность проверки стены перед камерой

	-- Покачивание (bob) от скорости
	BobFreq = 1.55, -- шагов-циклов в секунду на RunSpeed
	BobX = 0.045, -- единиц
	BobY = 0.035,
	BobRollDeg = 0.9,
	IdleBreath = 0.012, -- единиц, дыхание стоя
	IdleBreathFreq = 0.35,

	-- Инерция при повороте (sway)
	SwayPerDeg = 0.0035, -- единиц смещения на градус поворота за кадр
	SwayRotPerDeg = 0.09, -- градусов поворота рук на градус поворота камеры
	SwayMaxDeg = 5,
	SwaySpring = { Freq = 7, Damping = 0.75 },

	-- Инерция от скорости и реакция на движение
	MoveLag = 0.004, -- единиц на studs/s (руки чуть отстают при разгоне)
	VerticalLag = 0.006, -- единиц на studs/s вертикали (прыжок/падение)
	VerticalLagMax = 0.16,
	MoveSpring = { Freq = 6, Damping = 0.8 },
	LandKick = 0.004, -- единиц вниз на studs/s приземления
	LandKickMax = 0.14,
	JumpKick = 0.06,

	-- Позы состояний (смещение единиц, поворот в градусах X/Y/Z)
	SlidePose = { Offset = Vector3.new(0.04, -0.1, 0.05), RotDeg = Vector3.new(4, 0, -12) },
	WallRunPose = { Offset = Vector3.new(0, 0.03, 0), RotDeg = Vector3.new(0, 0, 8) }, -- Z × сторона стены
	AimPose = { Offset = Vector3.new(-0.12, 0.04, 0.06), RotDeg = Vector3.new(0, 0, 0) },
	PoseSpring = { Freq = 6, Damping = 0.85 },

	-- Анимации: настоящие лежат в ReplicatedStorage.Assets.Anims.Viewmodel.<name>
	AnimFade = 0.08,
	ThrowDuration = 0.2, -- процедурный бросок-щелчок (кунаи Jett)
	EquipDuration = 0.38,
	InspectDuration = 2.3,
	VaultDuration = 0.32,
	ClimbDuration = 0.48,
}

-- Камера лобби (client/lobby/LobbyClient, lobby_v2 23.11). От точки LobbySpawn: вперёд Distance, вверх Height,
-- взгляд в точку LookHeight над корнем. Как у RA: персонаж в центре кадра, хиро-объект за ним (мишень A / тории B)
-- целиком помещается в верхнюю треть. Сцена может перекрыть любое поле атрибутом на Workspace.Lobby:
-- CamDistance, CamHeight, CamLookHeight, CamSide, CamFov (число).
CameraConfig.Lobby = {
	Distance = 21, -- studs перед игроком (было 16)
	Height = 3.4, -- studs над корнем (было 2.6)
	LookHeight = 1.8, -- точка взгляда над корнем (было -0.4): выше — в кадр входит верх хиро-объекта
	Side = 0, -- studs вбок
	Fov = 50,
	SwayDeg = 1.2, -- лёгкое «дыхание» камеры
	SwayPeriod = 7,
	-- lobby_v3 (принцип RA): "Follow" — игрок ходит по хабу, камера 3-го лица за спиной; "Front" — старая камера
	-- на подиум лицом к игроку (поля выше). Сцена может перекрыть атрибутом CamMode на Workspace.Lobby.
	Mode = "Follow",
	FollowDistance = 15, -- studs за спиной (колесо мыши: FollowZoomMin..Max)
	FollowZoomMin = 8,
	FollowZoomMax = 26,
	FollowLookHeight = 2.4, -- точка орбиты над корнем (плечи/голова)
	FollowSide = 0,
	FollowPitchDeg = -12, -- стартовый наклон (вниз)
	FollowPitchMinDeg = -60,
	FollowPitchMaxDeg = 25,
	FollowFov = 70,
	FollowLag = 16, -- сглаживание следования (больше — жёстче)
	FollowMouseDegPerPixel = 0.32, -- ПКМ-драг
}

-- Витрины и подарок лобби (client/lobby/LobbyScene): только клиент, только пока игрок в лобби.
CameraConfig.LobbyScene = {
	ShowcaseBobAmp = 0.25, -- studs, покачивание клинка витрины (вращение — атрибут SpinRPM витрины)
	ShowcaseBobPeriod = 3.2, -- секунды
	-- stands_fix 30.11: единая поза ножей витрин (остриём вверх; центр ножа по габариту Grip→Tip над верхом Pad)
	ShowcaseMidHeight = 4.7, -- studs над Pad; самый длинный нож (Tanto 7.8) — острие ~1.6 ниже низа таблички Logo
	ShowcaseLeanDeg = 0, -- наклон верхом к центру зала (0 — строго вертикально)
	ShowcaseRPM = 12, -- оборотов в минуту, у всех ножей одинаково (атрибут SpinRPM — только для старых витрин)
	GiftRPM = 5, -- оборотов в минуту, подарок FREE SKIN
	GiftBobAmp = 0.35,
	GiftBobPeriod = 2.6,
	GiftTiltDeg = 3, -- мягкое «покачивание» крышкой
	FxFadeIn = 0.6, -- PostFX лобби: секунды на включение
	FxFadeOut = 0.45, -- и на выключение при PLAY
}

return CameraConfig
