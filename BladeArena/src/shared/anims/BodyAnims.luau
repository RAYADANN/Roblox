--!strict
-- Анимации тела R15 от 3-го лица (как видят тебя другие) как ДАННЫЕ ключевых кадров. Без загрузки в Roblox:
-- их проигрывает client/thirdperson/BodyAnimator (Transform суставов в PreSimulation, поверх Animator) —
-- работает в опубликованной игре без ассетов, одинаково для игроков и ботов. Владелец: animator.
-- Тюнинг — блок Tune (скорости, амплитуды, нож в руке), ключи — по клипам.
--
-- Оси — оси сустава R15 в покое (C0): X вправо, Y вверх, Z назад (вперёд персонажа = -Z).
--   r — поворот, градусы: X+ — конечность поднимается вперёд (плечо/бедро вперёд, локоть сгибается);
--       колено сгибается при X−. Y+ — поворот влево. Z+ — правая рука/нога в сторону (наружу),
--       для левой наружу — Z−; у корпуса Z+ — крен влево (верх уходит влево).
--   p — смещение в studs (только Root: опустить тело в слайде).
-- Режим дорожки: руки (Shoulder/Elbow/Wrist) — "set" (поза заменяет руки стандартной анимации, с весом);
--   ноги — "set" только если у клипа legs = true; остальное (Root, Waist, Neck) — "add" (поверх Animator:
--   стандартная ходьба/бег остаются, клип добавляет наклоны и повороты).
-- Дорожки ножей: KnifeR/KnifeL — поворот ножа в кисти (X = кувырок через остриё). ShowR/ShowL — нож в руке
--   виден (1) / нет (0); без дорожки — по обойме (атрибут Knives).
-- Левая рука броска и стена слева — зеркало (BodyAnimator.mirror), отдельно не пишутся.

export type Ease = "linear" | "step" | "sineInOut" | "quadIn" | "quadOut" | "cubicOut" | "cubicInOut" | "expoOut" | "backOut"
export type Key = { t: number, r: Vector3?, p: Vector3?, e: Ease? }
export type ScalarKey = { t: number, v: number, e: Ease? }
export type Event = { t: number, name: string, hand: string? }

export type Clip = {
	duration: number,
	loop: boolean?,
	legs: boolean?, -- ноги "set" (слайд, стена, перелаз, подъём)
	holdEnd: boolean?, -- не цикл: после конца держать последний кадр, пока не остановят
	speed: number?,
	fadeIn: number?,
	fadeOut: number?,
	tracks: { [string]: { Key } },
	show: { [string]: { ScalarKey } }?, -- "R" / "L"
	events: { Event }?,
}

local BodyAnims = {}

-- ЧИСЛА ДЛЯ DANIIL ----------------------------------------------------------------------------------
BodyAnims.Tune = {
	Speed = { throw = 1.0, vault = 1.0, climb = 1.0, slide = 1.0, wallrun = 1.0 },
	ThrowPower = 1.0, -- размах замаха/хлёста броска (1 = как написано)
	HoldBob = 6, -- градусы: покачивание рук с ножами в такт бегу (поверх стандартного бега)
	HoldBobStride = 7, -- studs на полный цикл покачивания
	SlideDrop = 1.1, -- studs: насколько тело опускается в слайде (хитбокс не меняется — только вид)
	LoopFade = 0.15, -- с: вход/выход циклов слайда/стены
	KnifeScale = 1.0, -- размер ножа в руке относительно модели Assets.Knives.<Id>
	KnifeGripOffset = Vector3.new(0, -0.15, 0), -- studs от центра кисти (если нет RightGripAttachment)
	MaxDistance = 260, -- studs от камеры: дальше анимации не считаются (только ножи в руках)
}
local T = BodyAnims.Tune

local function K(t: number, r: Vector3?, e: Ease?, p: Vector3?): Key
	return { t = t, r = r, e = e, p = p }
end
local function S(t: number, v: number, e: Ease?): ScalarKey
	return { t = t, v = v, e = e }
end
local V = Vector3.new
local O = Vector3.zero

-- ПОЗА «НОЖИ НАГОТОВЕ» (верх тела поверх ходьбы/бега): предплечья вперёд-вверх, клинки смотрят вперёд,
-- кисти чуть к центру. Читается издали: два куная перед грудью, как в RA.
BodyAnims.Hold = {
	RightShoulder = V(38, 12, 6),
	RightElbow = V(78, 0, 0),
	RightWrist = V(-6, 0, 0),
	LeftShoulder = V(38, -12, -6),
	LeftElbow = V(78, 0, 0),
	LeftWrist = V(-6, 0, 0),
}
local H = BodyAnims.Hold

local HOLD: Clip = {
	duration = 1,
	loop = true,
	fadeIn = 0.2,
	tracks = {
		RightShoulder = { K(0, H.RightShoulder) },
		RightElbow = { K(0, H.RightElbow) },
		RightWrist = { K(0, H.RightWrist) },
		LeftShoulder = { K(0, H.LeftShoulder) },
		LeftElbow = { K(0, H.LeftElbow) },
		LeftWrist = { K(0, H.LeftWrist) },
	},
}

-- БРОСОК ПРАВОЙ (0,34 с). Нож уже летит (KnifeThrown пришёл = снаряд выпущен), поэтому рука пустая с 0 с:
-- 0–0,04 короткий взвод над плечом → 0,04–0,10 хлёст вперёд до горизонтали (expoOut — «срыв») →
-- 0,10–0,17 follow-through вниз-поперёк корпуса → 0,22 новый нож в руке (рука внизу) → 0,34 стойка.
-- Корпус: доворот вправо на взводе, хлёст влево + наклон вперёд на срыве; голова компенсирует (смотрит в цель).
local P = T.ThrowPower
local THROW_R: Clip = {
	duration = 0.34,
	speed = T.Speed.throw,
	fadeIn = 0.02,
	fadeOut = 0.06,
	tracks = {
		RightShoulder = {
			K(0, H.RightShoulder),
			K(0.04, H.RightShoulder:Lerp(V(150, -4, 20), P), "quadOut"),
			K(0.1, V(92, 18, 2), "expoOut"),
			K(0.17, V(60, 28, -4), "quadOut"),
			K(0.34, H.RightShoulder, "cubicInOut"),
		},
		RightElbow = {
			K(0, H.RightElbow),
			K(0.04, H.RightElbow:Lerp(V(118, 0, 0), P), "quadOut"),
			K(0.1, V(6, 0, 0), "expoOut"),
			K(0.17, V(28, 0, 0), "quadOut"),
			K(0.34, H.RightElbow, "cubicInOut"),
		},
		RightWrist = {
			K(0, H.RightWrist),
			K(0.04, V(35, 0, 0) * P, "quadOut"),
			K(0.1, V(-38, 0, 0) * P, "expoOut"),
			K(0.17, V(-20, 0, 0), "quadOut"),
			K(0.34, H.RightWrist, "cubicInOut"),
		},
		LeftShoulder = { -- вторая рука отходит для баланса
			K(0, H.LeftShoulder),
			K(0.1, V(24, -4, -16), "quadOut"),
			K(0.34, H.LeftShoulder, "sineInOut"),
		},
		Waist = {
			K(0, O),
			K(0.04, V(4, -14, 0) * P, "quadOut"),
			K(0.1, V(-9, 16, 0) * P, "expoOut"),
			K(0.17, V(-6, 12, 0), "quadOut"),
			K(0.34, O, "sineInOut"),
		},
		Neck = {
			K(0, O),
			K(0.04, V(-2, 10, 0) * P, "quadOut"),
			K(0.1, V(5, -12, 0) * P, "expoOut"),
			K(0.17, V(3, -9, 0)),
			K(0.34, O, "sineInOut"),
		},
	},
	show = { R = { S(0, 0, "step"), S(0.22, 1, "step") } },
	events = { { t = 0, name = "release", hand = "R" }, { t = 0.22, name = "knife_in_hand", hand = "R" } },
}

-- ПЕРЕЗАРЯДКА (1,5 с = CombatConfig.ReloadTime; скорость подгоняется кодом). Руки к поясу за ножами →
-- правая выныривает, нож делает кувырок в пальцах → левая со своим → клинки сходятся перед грудью
-- («звон», 1,05 с) → разлёт в стойку.
local RELOAD: Clip = {
	duration = 1.5,
	fadeIn = 0.06,
	fadeOut = 0.12,
	tracks = {
		RightShoulder = {
			K(0, H.RightShoulder),
			K(0.18, V(-12, 0, 16), "quadOut"),
			K(0.32, V(-14, 0, 18)),
			K(0.55, V(72, 10, 4), "backOut"),
			K(0.95, V(56, 34, 0), "sineInOut"),
			K(1.05, V(60, 38, 0), "quadOut"),
			K(1.25, V(46, 14, 8), "cubicOut"),
			K(1.5, H.RightShoulder, "sineInOut"),
		},
		RightElbow = {
			K(0, H.RightElbow),
			K(0.18, V(28, 0, 0), "quadOut"),
			K(0.32, V(30, 0, 0)),
			K(0.55, V(88, 0, 0), "backOut"),
			K(0.95, V(72, 0, 0), "sineInOut"),
			K(1.05, V(74, 0, 0)),
			K(1.5, H.RightElbow, "sineInOut"),
		},
		LeftShoulder = {
			K(0, H.LeftShoulder),
			K(0.2, V(-12, 0, -16), "quadOut"),
			K(0.48, V(-14, 0, -18)),
			K(0.72, V(72, -10, -4), "backOut"),
			K(0.95, V(56, -34, 0), "sineInOut"),
			K(1.05, V(60, -38, 0), "quadOut"),
			K(1.25, V(46, -14, -8), "cubicOut"),
			K(1.5, H.LeftShoulder, "sineInOut"),
		},
		LeftElbow = {
			K(0, H.LeftElbow),
			K(0.2, V(28, 0, 0), "quadOut"),
			K(0.48, V(30, 0, 0)),
			K(0.72, V(88, 0, 0), "backOut"),
			K(0.95, V(72, 0, 0), "sineInOut"),
			K(1.05, V(74, 0, 0)),
			K(1.5, H.LeftElbow, "sineInOut"),
		},
		Waist = {
			K(0, O),
			K(0.2, V(-12, 6, 0), "quadOut"),
			K(0.45, V(-8, -6, 0), "sineInOut"),
			K(0.95, V(0, 0, 0), "sineInOut"),
			K(1.05, V(3, 0, 0)),
			K(1.5, O, "sineInOut"),
		},
		KnifeR = { K(0, O), K(0.42, O, "step"), K(0.62, V(-360, 0, 0), "cubicOut") },
		KnifeL = { K(0, O), K(0.62, O, "step"), K(0.82, V(-360, 0, 0), "cubicOut") },
	},
	show = {
		R = { S(0, 1, "step"), S(0.16, 0, "step"), S(0.42, 1, "step") },
		L = { S(0, 1, "step"), S(0.18, 0, "step"), S(0.62, 1, "step") },
	},
	events = { { t = 0.42, name = "knife_in_hand", hand = "R" }, { t = 0.62, name = "knife_in_hand", hand = "L" }, { t = 1.05, name = "clink" } },
}

-- СЛАЙД (цикл): тело опущено и отклонено назад, правая нога вытянута вперёд, левая подогнута; корпус и голова
-- подтянуты вперёд (смотрит в цель), правая рука с ножом вперёд, левая отведена назад-в сторону для баланса.
local SD = T.SlideDrop
local SLIDE: Clip = {
	duration = 1.0,
	loop = true,
	legs = true,
	speed = T.Speed.slide,
	fadeIn = 0.08,
	fadeOut = T.LoopFade,
	tracks = {
		Root = { K(0, V(24, 8, 0), nil, V(0, -SD, 0)), K(0.5, V(22, 8, 1), "sineInOut", V(0, -SD, 0)), K(1, V(24, 8, 0), "sineInOut", V(0, -SD, 0)) },
		Waist = { K(0, V(-16, -6, 0)) },
		Neck = { K(0, V(-10, -2, 0)) },
		RightHip = { K(0, V(78, 0, 4)) },
		RightKnee = { K(0, V(-8, 0, 0)) },
		RightAnkle = { K(0, V(12, 0, 0)) },
		LeftHip = { K(0, V(50, 0, -12)) },
		LeftKnee = { K(0, V(-112, 0, 0)) },
		LeftAnkle = { K(0, V(25, 0, 0)) },
		RightShoulder = { K(0, V(66, 14, 6)) },
		RightElbow = { K(0, V(55, 0, 0)) },
		LeftShoulder = { K(0, V(-22, 0, -48)), K(0.5, V(-18, 0, -44), "sineInOut"), K(1, V(-22, 0, -48), "sineInOut") },
		LeftElbow = { K(0, V(22, 0, 0)) },
	},
}

-- БЕГ ПО СТЕНЕ (цикл 0,5 с = 2 шага), стена СПРАВА (слева — зеркало): тело накренено от стены (ноги на стене),
-- ноги бегут, рука со стороны стены отведена к ней (баланс), вторая с ножом наготове.
local WALLRUN: Clip = {
	duration = 0.5,
	loop = true,
	legs = true,
	speed = T.Speed.wallrun,
	fadeIn = 0.1,
	fadeOut = T.LoopFade,
	tracks = {
		Root = { K(0, V(-8, 0, 20)) },
		Waist = { K(0, V(-4, -8, -6)), K(0.25, V(-4, -4, -6), "sineInOut"), K(0.5, V(-4, -8, -6), "sineInOut") },
		Neck = { K(0, V(0, 6, 8)) },
		RightHip = { K(0, V(55, 0, 0)), K(0.25, V(-25, 0, 0), "sineInOut"), K(0.5, V(55, 0, 0), "sineInOut") },
		RightKnee = { K(0, V(-25, 0, 0)), K(0.12, V(-85, 0, 0), "sineInOut"), K(0.25, V(-15, 0, 0), "sineInOut"), K(0.5, V(-25, 0, 0), "sineInOut") },
		LeftHip = { K(0, V(-25, 0, 0)), K(0.25, V(55, 0, 0), "sineInOut"), K(0.5, V(-25, 0, 0), "sineInOut") },
		LeftKnee = { K(0, V(-15, 0, 0)), K(0.25, V(-25, 0, 0), "sineInOut"), K(0.37, V(-85, 0, 0), "sineInOut"), K(0.5, V(-15, 0, 0), "sineInOut") },
		RightShoulder = { K(0, V(78, 0, 58)), K(0.25, V(82, 0, 62), "sineInOut"), K(0.5, V(78, 0, 58), "sineInOut") },
		RightElbow = { K(0, V(28, 0, 0)) },
		LeftShoulder = { K(0, V(58, -16, -6)) },
		LeftElbow = { K(0, V(72, 0, 0)) },
	},
}

-- ПЕРЕЛАЗ (0,32 с): левая ладонь упирается в препятствие и «едет» назад, ноги поджаты и проходят сбоку,
-- корпус кренится; правая с ножом наготове.
local VAULT: Clip = {
	duration = 0.32,
	legs = true,
	holdEnd = true,
	speed = T.Speed.vault,
	fadeIn = 0.05,
	fadeOut = 0.1,
	tracks = {
		Root = { K(0, O), K(0.1, V(-12, 0, -26), "quadOut"), K(0.22, V(-6, 0, -18), "sineInOut"), K(0.32, O, "sineInOut") },
		LeftShoulder = { K(0, H.LeftShoulder), K(0.06, V(78, -4, -12), "quadOut"), K(0.2, V(18, 0, -32), "sineInOut"), K(0.32, H.LeftShoulder, "sineInOut") },
		LeftElbow = { K(0, H.LeftElbow), K(0.06, V(6, 0, 0), "quadOut"), K(0.2, V(12, 0, 0)), K(0.32, H.LeftElbow, "sineInOut") },
		RightHip = { K(0, V(20, 0, 0)), K(0.08, V(85, 0, 10), "quadOut"), K(0.22, V(90, 0, 14)), K(0.32, V(15, 0, 0), "sineInOut") },
		RightKnee = { K(0, V(-20, 0, 0)), K(0.08, V(-105, 0, 0), "quadOut"), K(0.22, V(-110, 0, 0)), K(0.32, V(-15, 0, 0), "sineInOut") },
		LeftHip = { K(0, V(10, 0, 0)), K(0.1, V(80, 0, 10), "quadOut"), K(0.24, V(85, 0, 12)), K(0.32, V(10, 0, 0), "sineInOut") },
		LeftKnee = { K(0, V(-15, 0, 0)), K(0.1, V(-100, 0, 0), "quadOut"), K(0.24, V(-105, 0, 0)), K(0.32, V(-10, 0, 0), "sineInOut") },
	},
}

-- ПОДЪЁМ НА УСТУП (0,48 с): руки вверх за край (левая чуть раньше) → подтягивание, колени к груди →
-- выход в стойку. Ножи остаются в руках.
local CLIMB: Clip = {
	duration = 0.48,
	legs = true,
	holdEnd = true,
	speed = T.Speed.climb,
	fadeIn = 0.05,
	fadeOut = 0.1,
	tracks = {
		LeftShoulder = { K(0, H.LeftShoulder), K(0.08, V(165, -8, -10), "quadOut"), K(0.28, V(150, -8, -12)), K(0.4, V(35, 0, -28), "quadOut"), K(0.48, H.LeftShoulder, "sineInOut") },
		LeftElbow = { K(0, H.LeftElbow), K(0.08, V(12, 0, 0), "quadOut"), K(0.28, V(65, 0, 0)), K(0.4, V(40, 0, 0)), K(0.48, H.LeftElbow, "sineInOut") },
		RightShoulder = { K(0, H.RightShoulder), K(0.11, V(165, 8, 10), "quadOut"), K(0.3, V(150, 8, 12)), K(0.42, V(35, 0, 28), "quadOut"), K(0.48, H.RightShoulder, "sineInOut") },
		RightElbow = { K(0, H.RightElbow), K(0.11, V(12, 0, 0), "quadOut"), K(0.3, V(65, 0, 0)), K(0.42, V(40, 0, 0)), K(0.48, H.RightElbow, "sineInOut") },
		Waist = { K(0, O), K(0.12, V(6, 0, 0), "quadOut"), K(0.3, V(-22, 0, 0), "sineInOut"), K(0.48, O, "sineInOut") },
		RightHip = { K(0, V(10, 0, 0)), K(0.12, V(15, 0, 0)), K(0.3, V(95, 0, 0), "quadOut"), K(0.48, V(20, 0, 0), "sineInOut") },
		RightKnee = { K(0, V(-15, 0, 0)), K(0.12, V(-25, 0, 0)), K(0.3, V(-115, 0, 0), "quadOut"), K(0.48, V(-25, 0, 0), "sineInOut") },
		LeftHip = { K(0, V(5, 0, 0)), K(0.16, V(10, 0, 0)), K(0.34, V(85, 0, 0), "quadOut"), K(0.48, V(10, 0, 0), "sineInOut") },
		LeftKnee = { K(0, V(-10, 0, 0)), K(0.16, V(-20, 0, 0)), K(0.34, V(-110, 0, 0), "quadOut"), K(0.48, V(-15, 0, 0), "sineInOut") },
	},
}

BodyAnims.Clips = {
	hold = HOLD,
	throw_R = THROW_R, -- throw_L — зеркало
	reload = RELOAD,
	slide = SLIDE,
	wallrun = WALLRUN, -- стена слева — зеркало
	vault = VAULT,
	climb = CLIMB,
} :: { [string]: Clip }

return BodyAnims
