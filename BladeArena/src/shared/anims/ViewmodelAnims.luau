--!strict
-- Анимации рук от первого лица как ДАННЫЕ ключевых кадров (GDD §4.3, §14.2). Без загрузки в Roblox:
-- их проигрывает client/viewmodel/ViewmodelAnimator, работает в опубликованной игре без ассетов.
-- Владелец: animator. Тюнинг — блок Tune ниже (скорости и амплитуды), ключи — по клипам.
--
-- Оси (единые для всех ключей) — оси корня вьюмодели = камеры: X вправо, Y вверх, Z назад (вперёд = -Z).
--   p — смещение (единицы рук; 1 ед. = CameraConfig.Viewmodel.Scale studs), только у плеч/корня/ножа.
--   r — поворот в градусах вокруг сустава, в осях корня (для дочерних суставов — оси в покое, их несёт родитель).
--     X+: всё, что смотрит вперёд, поднимается (кисть «взводится» вверх); X-: опускается («щелчок» вниз-вперёд).
--     Y+: поворот влево; Z+: крен против часовой (как видит игрок).
--   Нулевой ключ = запечённая FP-поза (CameraConfig.Viewmodel.Pose). Клипы складываются (аддитивно).
-- Дорожки: Root, RightShoulder/RightElbow/RightWrist, Left* — суставы; KnifeR/KnifeL — привязка ножа к кисти
--   (r в осях Attachment ножа: X = кувырок через остриё, Z = вращение вокруг клинка); ShowR/ShowL — нож в руке
--   виден (1) / нет (0). Время ключей — секунды при скорости 1. e — сглаживание участка ДО ключа (Ease).
-- События: release (нож сорвался — в тот же кадр, когда бой выпускает снаряд: CombatClient.Thrown),
--   knife_in_hand (новый нож в руке), а также clink / flip / plant / grab — для звука.
-- Левая рука броска и стена слева — зеркало (ViewmodelAnimator.mirror), отдельно не пишутся.

export type Ease =
	"linear"
	| "step"
	| "smooth" -- сплайн Катмулла–Рома через соседние ключи (без остановок на ключах — «живое» движение)
	| "sineIn"
	| "sineOut"
	| "sineInOut"
	| "quadIn"
	| "quadOut"
	| "cubicIn"
	| "cubicOut"
	| "cubicInOut"
	| "quartOut"
	| "expoOut"
	| "backIn"
	| "backOut" -- перелёт и возврат (overshoot)

export type Key = { t: number, p: Vector3?, r: Vector3?, e: Ease? }
export type ScalarKey = { t: number, v: number, e: Ease? }
export type Event = { t: number, name: string, hand: string? } -- hand: "R" | "L"

export type Clip = {
	duration: number, -- с при скорости 1
	loop: boolean?,
	sync: "bob"?, -- цикл ведётся фазой покачивания ViewmodelMotion (шаги), а не временем
	ampByBob: boolean?, -- амплитуда × сила покачивания (скорость бега)
	speed: number?, -- множитель скорости (из Tune)
	fadeIn: number?, -- с (0 — мгновенно: бросок не ждёт)
	fadeOut: number?,
	empties: boolean?, -- release оставляет руку пустой (последний нож)
	tracks: { [string]: { Key } },
	show: { [string]: { ScalarKey } }?, -- "R" / "L"
	events: { Event }?,
}

local ViewmodelAnims = {}

-- ЧИСЛА ДЛЯ DANIIL (крутить по ощущениям) ---------------------------------------------------------
ViewmodelAnims.Tune = {
	-- Скорость клипов (1 = как написано; 1.2 = на 20 % быстрее).
	Speed = {
		throw = 1.0, -- бросок (цикл одной руки 0,42 с; при удержании руки чередуются каждые 0,22 с)
		throw_last = 1.0,
		equip = 1.0,
		inspect = 1.0,
		vault = 1.0, -- длительность ещё подгоняется под CameraConfig.Viewmodel.VaultDuration
		climb = 1.0, -- … и ClimbDuration
		idle = 1.0,
		slide = 1.0,
		wallrun = 1.0,
	},
	ThrowFlick = 1.0, -- сила щелчка кистью (угол хлёста и вынос руки)
	ThrowDip = 0.8, -- насколько рука уходит вниз за кадр за новым ножом (ед. рук; 0 = не уходит). v3: 0,8 — кисть целиком уходит за нижний край, как в Knife Duels
	ThrowRecoil = 1.0, -- толчок/поворот всего рига от броска
	OffhandReady = 1.0, -- вторая рука «взводится» к своему броску
	ReloadClink = 1.0, -- насколько руки сходятся к центру для «звона» ножами на перезарядке
	InspectSpins = 1, -- оборотов ножа вокруг клинка в конце осмотра
	IdleAmp = 1.0, -- дыхание рук стоя
	WalkAmp = 1.0, -- раскачка рук при ходьбе
	RunAmp = 1.0, -- … при беге
	RunFromSpeed = 0.75, -- доля MovementConfig.RunSpeed, с которой цикл ходьбы сменяется бегом
	LoopFade = 0.18, -- с, переход между циклами (стоя / ходьба / бег / слайд / стена)
}
local T = ViewmodelAnims.Tune

local function K(t: number, p: Vector3?, r: Vector3?, e: Ease?): Key
	return { t = t, p = p, r = r, e = e }
end
local function S(t: number, v: number, e: Ease?): ScalarKey
	return { t = t, v = v, e = e }
end
local V = Vector3.new
local O = Vector3.zero

-- БРОСОК ПРАВОЙ «кунай Jett» (0,42 с) --------------------------------------------------------------
-- 0–0,02  хлыст: предплечье уже идёт вперёд, кисть отстаёт и чуть взводится (антиципация внутри хлёста);
-- 0,02–0,065 щелчок кистью вниз-вперёд, рука выбрасывается к центру (expoOut — «срыв»);
-- 0,065–0,16 перелёт и follow-through; 0,16–0,26 рука уходит вниз за кадр (за новым ножом);
-- 0,23 новый нож в руке (за кадром); 0,26–0,36 рука выныривает с перелётом вверх; 0,42 покой.
local F, D, RC, OR = T.ThrowFlick, T.ThrowDip, T.ThrowRecoil, T.OffhandReady
local THROW_R: Clip = {
	duration = 0.42,
	speed = T.Speed.throw,
	fadeIn = 0,
	tracks = {
		RightShoulder = {
			K(0, O, O),
			K(0.03, V(-0.03, 0.03, -0.1) * F, V(6, 4, 0) * F, "quadOut"),
			K(0.065, V(-0.06, 0.02, -0.2) * F, V(-4, 9, -6) * F, "cubicOut"),
			K(0.12, V(-0.04, -0.02, -0.12) * F, V(-8, 6, -4) * F, "sineInOut"),
			K(0.2, V(0.04, -D, 0.1), V(-30 * D / 0.55, -4, 10), "quadIn"),
			K(0.26, V(0.05, -D * 1.05, 0.12), V(-32 * D / 0.55, -4, 12), "sineOut"),
			K(0.36, V(0, 0.025, -0.02), V(3, 0, -2), "backOut"),
			K(0.42, O, O, "sineInOut"),
		},
		RightElbow = {
			K(0, nil, O),
			K(0.03, nil, V(-14, 0, 0) * F, "quadOut"),
			K(0.07, nil, V(-6, 0, 0) * F, "cubicOut"),
			K(0.12, nil, V(4, 0, 0), "sineInOut"),
			K(0.2, nil, V(-20, 0, 0), "quadIn"),
			K(0.26, nil, V(-22, 0, 0)),
			K(0.36, nil, V(4, 0, 0), "backOut"),
			K(0.42, nil, O, "sineInOut"),
		},
		RightWrist = {
			K(0, nil, O),
			K(0.02, nil, V(18, 0, 6) * F, "quadOut"),
			K(0.06, nil, V(-58, 0, -14) * F, "expoOut"),
			K(0.1, nil, V(-40, 0, -8) * F, "quadOut"),
			K(0.16, nil, V(-12, 0, 0), "sineInOut"),
			K(0.2, nil, V(-25, 0, 10), "quadIn"),
			K(0.26, nil, V(-20, 0, 10)),
			K(0.33, nil, V(12, 0, -4), "cubicOut"),
			K(0.42, nil, O, "sineInOut"),
		},
		-- новый нож «садится» в пальцы с докруткой
		KnifeR = {
			K(0, O, O),
			-- v4: без «докрутки» 55° — кунай с длинной рукоятью описывал дугу у кисти («крутящиеся детали»). Нож просто садится.
			K(0.26, V(0, -0.03, 0.02), V(6, 0, 0), "step"),
			K(0.37, O, V(-2, 0, 0), "backOut"),
			K(0.42, O, O, "sineInOut"),
		},
		Root = {
			K(0, O, O),
			K(0.04, V(0, 0, 0.035) * RC, V(1.2, 1.5, -0.8) * RC, "quadOut"),
			K(0.18, V(0, 0, -0.005) * RC, V(-0.3, -0.3, 0.2) * RC, "sineInOut"),
			K(0.42, O, O, "sineInOut"),
		},
		-- вторая рука: отдача корпуса, затем «взвод» к своему броску (пик ≈ 0,22 с — её очередь)
		LeftShoulder = {
			K(0, O, O),
			K(0.06, V(0.01, -0.015, 0.02) * OR, V(-2, 0, 0) * OR, "sineOut"),
			K(0.2, V(0, 0.02, 0.03) * OR, V(4, 0, 0) * OR, "sineInOut"),
			K(0.42, O, O, "sineInOut"),
		},
		LeftWrist = {
			K(0, nil, O),
			K(0.2, nil, V(10, 0, 0) * OR, "sineInOut"),
			K(0.42, nil, O, "sineInOut"),
		},
	},
	show = { R = { S(0, 0, "step"), S(0.23, 1, "step") } },
	events = { { t = 0, name = "release", hand = "R" }, { t = 0.23, name = "knife_in_hand", hand = "R" } },
}

-- ПОСЛЕДНИЙ НОЖ (0,5 с): тот же срыв, но сильнее и с длинным follow-through; рука возвращается ПУСТОЙ
-- (при 0 ножей сразу стартует перезарядка и уводит руки вниз).
local THROW_LAST: Clip = {
	duration = 0.5,
	speed = T.Speed.throw_last,
	fadeIn = 0,
	empties = true,
	tracks = {
		RightShoulder = {
			K(0, O, O),
			K(0.03, V(-0.04, 0.04, -0.12) * F, V(7, 5, 0) * F, "quadOut"),
			K(0.07, V(-0.09, 0.03, -0.26) * F, V(-6, 12, -9) * F, "cubicOut"),
			K(0.18, V(-0.07, -0.05, -0.18) * F, V(-14, 10, -8) * F, "sineOut"),
			K(0.32, V(0.02, -0.22, 0.06), V(-16, 2, 6), "sineInOut"),
			K(0.5, O, O, "cubicInOut"),
		},
		RightElbow = {
			K(0, nil, O),
			K(0.03, nil, V(-16, 0, 0) * F, "quadOut"),
			K(0.08, nil, V(-8, 0, 0) * F, "cubicOut"),
			K(0.32, nil, V(-12, 0, 0), "sineInOut"),
			K(0.5, nil, O, "cubicInOut"),
		},
		RightWrist = {
			K(0, nil, O),
			K(0.02, nil, V(20, 0, 6) * F, "quadOut"),
			K(0.065, nil, V(-70, 0, -18) * F, "expoOut"),
			K(0.14, nil, V(-48, 0, -10) * F, "quadOut"),
			K(0.32, nil, V(-20, 0, 6), "sineInOut"),
			K(0.5, nil, O, "cubicInOut"),
		},
		Root = {
			K(0, O, O),
			K(0.045, V(0, 0, 0.045) * RC, V(1.6, 2, -1.2) * RC, "quadOut"),
			K(0.22, V(0, -0.01, 0) * RC, V(-0.5, -0.4, 0.3) * RC, "sineInOut"),
			K(0.5, O, O, "sineInOut"),
		},
	},
	show = { R = { S(0, 0, "step"), S(0.5, 0, "step") } },
	events = { { t = 0, name = "release", hand = "R" } },
}

-- ПЕРЕЗАРЯДКА (1,5 с; длительность подгоняется под CombatConfig.ReloadTime):
-- лёгкий подъём (антиципация) → обе руки ныряют вниз за кадр к поясу → правая выныривает с ножом, который
-- кувыркается в пальцах (2 оборота) → левая выныривает со своим → руки сходятся, «звон» клинками →
-- разлёт с перелётом в боевую стойку.
local CL = T.ReloadClink
local function reloadArm(side: number, lag: number): ({ Key }, { Key }, { Key })
	-- side: 1 правая, -1 левая (ключи в осях корня; для левой X/Y/Z-повороты зеркалятся тут же)
	local function m(p: Vector3): Vector3
		return V(p.X * side, p.Y, p.Z)
	end
	local function mr(r: Vector3): Vector3
		return V(r.X, r.Y * side, r.Z * side)
	end
	local up = if side > 0 then 0.42 else 0.62 -- правая выныривает раньше
	local shoulder = {
		K(0, O, O),
		K(0.07 + lag, m(V(0, 0.04, -0.02)), mr(V(4, 0, 0)), "sineOut"),
		K(0.24 + lag, m(V(0.08, -0.62, 0.18)), mr(V(-34, -6, 14)), "quadIn"),
		K(up - 0.04, m(V(0.06, -0.66, 0.2)), mr(V(-36, -6, 16)), "sineInOut"),
		K(up + 0.2, m(V(-0.12, 0.04, -0.06)), mr(V(2, 6, -4)), "cubicOut"), -- v4: ниже и без задира — кунай не залетает в центр/HUD
		K(0.94, m(V(-0.16, 0.05, -0.08)), mr(V(2, 7, -6)), "smooth"),
		K(1.04, m(V(-0.36 * CL, 0.05, -0.11)), mr(V(1, 10 * CL, -10 * CL)), "quadIn"),
		K(1.12, m(V(-0.26 * CL, 0.04, -0.08)), mr(V(2, 7, -8)), "quadOut"),
		K(1.36, m(V(0, 0.02, 0)), mr(V(2, 0, 0)), "backOut"),
		K(1.5, O, O, "sineInOut"),
	}
	local elbow = {
		K(0, nil, O),
		K(0.24 + lag, nil, V(-18, 0, 0), "quadIn"),
		K(up + 0.2, nil, V(8, 0, 0), "cubicOut"),
		K(1.04, nil, V(4, 0, 0), "smooth"),
		K(1.36, nil, V(-2, 0, 0), "backOut"),
		K(1.5, nil, O, "sineInOut"),
	}
	local wrist = {
		K(0, nil, O),
		K(0.24 + lag, nil, mr(V(-20, 0, 10)), "quadIn"),
		K(up + 0.12, nil, mr(V(6, 0, -6)), "cubicOut"),
		K(up + 0.32, nil, mr(V(-6, 0, 8)), "sineInOut"),
		K(1.04, nil, mr(V(4, 0, -10)), "sineInOut"),
		K(1.1, nil, mr(V(-4, 0, -8)), "quadOut"),
		K(1.3, nil, mr(V(4, 0, 0)), "sineInOut"),
		K(1.5, nil, O, "sineInOut"),
	}
	return shoulder, elbow, wrist
end
local rS, rE, rW = reloadArm(1, 0)
local lS, lE, lW = reloadArm(-1, 0.03)
local RELOAD: Clip = {
	duration = 1.5,
	fadeIn = 0.04,
	tracks = {
		RightShoulder = rS,
		RightElbow = rE,
		RightWrist = rW,
		LeftShoulder = lS,
		LeftElbow = lE,
		LeftWrist = lW,
		KnifeR = {
			K(0, O, O),
			-- v4: кувырки в пальцах убраны (Daniil: «крутящиеся parts на концах»); нож держится ровно.
			K(1.5, O, O),
		},
		KnifeL = {
			K(0, O, O),
			K(0.62, O, V(8, 0, 0), "step"),
			K(0.86, O, V(0, 0, 0), "backOut"), -- лёгкая посадка в хват (v4: без докрутки 90°)
			K(1.5, O, O),
		},
		Root = {
			K(0, O, O),
			K(0.28, V(0, -0.04, 0.03), V(-3, 0, 0), "sineInOut"),
			K(0.7, V(0, 0.01, 0), V(1, 0, 0), "sineInOut"),
			K(1.04, V(0, 0, 0.02), V(0.8, 0, 0), "quadIn"),
			K(1.5, O, O, "sineInOut"),
		},
	},
	show = {
		R = { S(0, 1), S(0.17, 0, "step"), S(0.4, 1, "step") },
		L = { S(0, 1), S(0.2, 0, "step"), S(0.6, 1, "step") },
	},
	events = {
		{ t = 0.4, name = "knife_in_hand", hand = "R" },
		{ t = 0.6, name = "knife_in_hand", hand = "L" },
		{ t = 0.5, name = "flip", hand = "R" },
		{ t = 1.04, name = "clink" },
	},
}

-- ЭКИПИРОВКА (0,5 с): руки снизу, нож кувырком садится в хват, левая с задержкой, корпус «встаёт».
local function equipArm(side: number, lag: number): { Key }
	return {
		K(0, V(0.05 * side, -0.75, 0.25), V(-40, 0, 15 * side)),
		K(0.06 + lag, V(0.05 * side, -0.75, 0.25), V(-40, 0, 15 * side), "step"),
		K(0.36 + lag, V(-0.01 * side, 0.03, -0.02), V(4, 0, -2 * side), "cubicOut"),
		K(0.5, O, O, "sineInOut"),
	}
end
local EQUIP: Clip = {
	duration = 0.5,
	speed = T.Speed.equip,
	fadeIn = 0,
	tracks = {
		RightShoulder = equipArm(1, 0),
		LeftShoulder = equipArm(-1, 0.06),
		RightWrist = { K(0, nil, V(-30, 0, 0)), K(0.32, nil, V(14, 0, 0), "cubicOut"), K(0.5, nil, O, "sineInOut") },
		LeftWrist = { K(0, nil, V(-30, 0, 0)), K(0.38, nil, V(14, 0, 0), "cubicOut"), K(0.5, nil, O, "sineInOut") },
		-- v4: без кувырка 360° при экипировке — руки выходят из-за края кадра, нож уже в хвате.
		KnifeR = { K(0, O, V(-10, 0, 0)), K(0.4, O, V(-2, 0, 0), "cubicOut"), K(0.5, O, O, "sineInOut") },
		KnifeL = { K(0, O, V(-10, 0, 0)), K(0.46, O, V(-2, 0, 0), "cubicOut"), K(0.5, O, O, "sineInOut") },
		Root = { K(0, V(0, -0.08, 0.06), V(-6, 0, 0)), K(0.42, O, V(0.5, 0, 0), "backOut"), K(0.5, O, O) },
	},
	events = { { t = 0.3, name = "flip", hand = "R" } },
}

-- ОСМОТР F (2,6 с) — витрина скина: нож к центру кадра плашмя → кувырок в пальцах → показ другой
-- стороны → быстрая «вертушка» вокруг клинка → возврат с перелётом. Левая уходит вниз, освобождая кадр.
local INSPECT: Clip = {
	duration = 2.6,
	speed = T.Speed.inspect,
	fadeIn = 0.05,
	fadeOut = 0.12,
	tracks = {
		RightShoulder = {
			K(0, O, O),
			K(0.08, V(0.02, -0.03, 0.02), V(-2, 0, 0), "sineOut"),
			K(0.38, V(-0.26, 0.14, -0.02), V(8, 22, -10), "cubicInOut"),
			K(0.9, V(-0.28, 0.16, -0.04), V(9, 24, -9), "smooth"),
			K(1.25, V(-0.27, 0.12, -0.03), V(6, 22, -10), "smooth"),
			K(1.7, V(-0.24, 0.15, -0.02), V(10, 18, -6), "smooth"),
			K(2.05, V(-0.25, 0.14, -0.03), V(8, 20, -8), "smooth"),
			K(2.45, V(0.01, -0.01, 0.01), V(-1, 0, 0), "cubicInOut"),
			K(2.6, O, O, "sineOut"),
		},
		RightWrist = {
			K(0, nil, O),
			K(0.4, nil, V(10, 0, -70), "cubicInOut"),
			K(0.9, nil, V(12, 0, -64), "smooth"),
			K(0.98, nil, V(-8, 0, -66), "quadIn"),
			K(1.25, nil, V(14, 0, -70), "backOut"),
			K(1.7, nil, V(8, 0, 48), "sineInOut"),
			K(2.05, nil, V(10, 0, 40), "smooth"),
			K(2.45, nil, V(-4, 0, 0), "cubicInOut"),
			K(2.6, nil, O, "sineOut"),
		},
		KnifeR = {
			K(0, O, O),
			-- v4: кувырок через остриё убран — кунай с длинной рукоятью махал дугой у кисти. Осталась одна чистая
			-- вертушка вокруг оси клинка (силуэт на месте).
			K(1.7, O, O),
			K(2.1, O, V(0, 0, 360 * T.InspectSpins), "quartOut"),
			K(2.6, O, V(0, 0, 360 * T.InspectSpins)),
		},
		LeftShoulder = {
			K(0, O, O),
			K(0.4, V(-0.02, -0.14, 0.08), V(-10, 0, 0), "cubicInOut"),
			K(2.2, V(-0.02, -0.13, 0.07), V(-9, 0, 0), "smooth"),
			K(2.6, O, O, "cubicInOut"),
		},
		Root = {
			K(0, O, O),
			K(0.4, O, V(0, 1.5, 0.8), "sineInOut"),
			K(2.2, O, V(0, 1.2, 0.6), "smooth"),
			K(2.6, O, O, "sineInOut"),
		},
	},
	events = { { t = 0.98, name = "flip", hand = "R" }, { t = 1.78, name = "flip", hand = "R" } },
}

-- ПЕРЕЛАЗ (0,32 с): левая упирается в препятствие (вниз-вперёд), кисть ладонью вниз, «едет» назад, пока
-- тело проходит над ним, и отпускает; правая с ножом поджимается для баланса. Корпус кивает.
local VAULT: Clip = {
	duration = 0.32,
	speed = T.Speed.vault,
	fadeIn = 0.02,
	tracks = {
		LeftShoulder = {
			K(0, O, O),
			K(0.08, V(0.16, -0.3, -0.2), V(-36, -8, 10), "cubicOut"),
			K(0.18, V(0.15, -0.4, 0.12), V(-42, -6, 10), "sineInOut"),
			K(0.24, V(0.1, -0.3, 0.16), V(-30, -4, 8), "quadOut"),
			K(0.32, O, O, "backOut"),
		},
		LeftWrist = {
			K(0, nil, O),
			K(0.08, nil, V(48, 0, 0), "cubicOut"),
			K(0.2, nil, V(56, 0, 0)),
			K(0.32, nil, O, "cubicOut"),
		},
		RightShoulder = {
			K(0, O, O),
			K(0.1, V(0.02, 0.1, 0.05), V(10, -6, 8), "cubicOut"),
			K(0.32, O, O, "sineInOut"),
		},
		Root = { K(0, O, O), K(0.12, V(0, -0.03, 0), V(-4, -1, 1.5), "quadOut"), K(0.32, O, O, "sineInOut") },
	},
	events = { { t = 0.08, name = "plant", hand = "L" } },
}

-- ПОДЪЁМ (0,48 с): руки вверх за край (левая чуть раньше), хват, подтягивание вниз, выход в стойку.
local function climbArm(side: number, lag: number): ({ Key }, { Key })
	return {
		K(0, O, O),
		K(0.13 + lag, V(-0.05 * side, 0.52, -0.14), V(58, 0, 0), "cubicOut"),
		K(0.18 + lag, V(-0.05 * side, 0.48, -0.12), V(54, 0, 0), "sineOut"),
		K(0.36 + lag, V(0, -0.3, 0.12), V(-22, 0, 0), "cubicInOut"),
		K(0.48, O, O, "backOut"),
	}, {
		K(0, nil, O),
		K(0.13 + lag, nil, V(40, 0, 0), "cubicOut"),
		K(0.36 + lag, nil, V(30, 0, 0), "sineInOut"),
		K(0.48, nil, O, "cubicOut"),
	}
end
local cRS, cRW = climbArm(1, 0.04)
local cLS, cLW = climbArm(-1, 0)
local CLIMB: Clip = {
	duration = 0.48,
	speed = T.Speed.climb,
	fadeIn = 0.02,
	tracks = {
		RightShoulder = cRS,
		RightWrist = cRW,
		LeftShoulder = cLS,
		LeftWrist = cLW,
		Root = {
			K(0, O, O),
			K(0.16, V(0, 0.04, 0), V(5, 0, 0), "cubicOut"),
			K(0.38, V(0, -0.04, 0.02), V(-4, 0, 0), "sineInOut"),
			K(0.48, O, O, "sineInOut"),
		},
	},
	events = { { t = 0.15, name = "grab" } },
}

-- ЦИКЛЫ ---------------------------------------------------------------------------------------------
-- Стоя (3,2 с): руки «дышат» вразнобой (левая в противофазе), микродвижения кистей — не застывший кадр.
local IA = T.IdleAmp
local IDLE: Clip = {
	duration = 3.2,
	loop = true,
	speed = T.Speed.idle,
	fadeIn = T.LoopFade,
	fadeOut = T.LoopFade,
	tracks = {
		RightShoulder = {
			K(0, O, O),
			K(0.9, V(-0.004, 0.012, -0.004) * IA, V(0.8, 0.3, 0) * IA, "smooth"),
			K(1.7, V(0, 0.004, 0) * IA, V(0.2, 0, 0) * IA, "smooth"),
			K(2.5, V(0.003, -0.006, 0.003) * IA, V(-0.5, -0.2, 0.3) * IA, "smooth"),
			K(3.2, O, O, "smooth"),
		},
		RightWrist = {
			K(0, nil, O),
			K(1.1, nil, V(1.4, 0, -0.8) * IA, "smooth"),
			K(2.2, nil, V(-0.6, 0, 0.6) * IA, "smooth"),
			K(3.2, nil, O, "smooth"),
		},
		LeftShoulder = {
			K(0, V(0, 0.006, 0) * IA, V(0.3, 0, 0) * IA),
			K(1.0, V(0.003, -0.008, 0.002) * IA, V(-0.6, 0.2, -0.2) * IA, "smooth"),
			K(2.1, V(-0.003, 0.012, -0.003) * IA, V(0.8, -0.3, 0) * IA, "smooth"),
			K(3.2, V(0, 0.006, 0) * IA, V(0.3, 0, 0) * IA, "smooth"),
		},
		LeftWrist = {
			K(0, nil, O),
			K(1.4, nil, V(-1, 0, 0.6) * IA, "smooth"),
			K(2.5, nil, V(1.2, 0, -0.4) * IA, "smooth"),
			K(3.2, nil, O, "smooth"),
		},
	},
}

-- Ходьба/бег: цикл = 2 шага, фаза берётся из покачивания ViewmodelMotion (синхрон с bob), амплитуда ×
-- скорость. Руки качаются в противофазе (правая вперёд на левом шаге), кисть догоняет с запаздыванием.
local function stride(a: number, tension: Vector3, tensionRot: Vector3): { [string]: { Key } }
	local function arm(side: number): ({ Key }, { Key })
		local s = side
		return {
			K(0, tension, tensionRot),
			K(0.25, tension + V(0.006 * s, 0.014, -0.035 * s) * a, tensionRot + V(2 * s, 0, 0) * a, "smooth"),
			K(0.5, tension, tensionRot, "smooth"),
			K(0.75, tension + V(-0.006 * s, -0.01, 0.035 * s) * a, tensionRot + V(-2 * s, 0, 0) * a, "smooth"),
			K(1, tension, tensionRot, "smooth"),
		}, {
			K(0, nil, V(-1.5, 0, 0) * a),
			K(0.3, nil, V(2.5 * s, 0, 0) * a, "smooth"),
			K(0.55, nil, V(1.5, 0, 0) * a, "smooth"),
			K(0.8, nil, V(-2.5 * s, 0, 0) * a, "smooth"),
			K(1, nil, V(-1.5, 0, 0) * a, "smooth"),
		}
	end
	local rs, rw = arm(1)
	local ls, lw = arm(-1) -- противофаза: s меняет знак качания вперёд/назад
	return { RightShoulder = rs, RightWrist = rw, LeftShoulder = ls, LeftWrist = lw }
end
local WALK: Clip = {
	duration = 1,
	loop = true,
	sync = "bob",
	ampByBob = true,
	fadeIn = T.LoopFade,
	fadeOut = T.LoopFade,
	tracks = stride(T.WalkAmp, O, O),
}
local RUN: Clip = {
	duration = 1,
	loop = true,
	sync = "bob",
	ampByBob = true,
	fadeIn = T.LoopFade,
	fadeOut = T.LoopFade,
	-- бег: руки собраннее и выше (напряжение), раскачка вдвое шире
	tracks = stride(2 * T.RunAmp, V(0, 0.025, -0.02), V(4, 0, 0)),
}

-- Слайд (1,2 с): правая с ножом вперёд «наготове», левая отведена вниз-назад для баланса и дрожит от
-- скольжения. Общий наклон рук делает ViewmodelMotion (SlidePose).
local SLIDE: Clip = {
	duration = 1.2,
	loop = true,
	speed = T.Speed.slide,
	fadeIn = 0.12,
	fadeOut = 0.2,
	tracks = {
		RightShoulder = {
			K(0, V(-0.06, 0.06, -0.08), V(6, 6, -6)),
			K(0.6, V(-0.065, 0.068, -0.085), V(7, 6, -7), "smooth"),
			K(1.2, V(-0.06, 0.06, -0.08), V(6, 6, -6), "smooth"),
		},
		RightWrist = { K(0, nil, V(8, 0, 0)), K(0.6, nil, V(10, 0, -2), "smooth"), K(1.2, nil, V(8, 0, 0), "smooth") },
		LeftShoulder = {
			K(0, V(-0.1, -0.18, 0.1), V(-26, 8, 16)),
			K(0.3, V(-0.105, -0.19, 0.11), V(-27, 9, 17), "smooth"),
			K(0.7, V(-0.095, -0.175, 0.095), V(-25, 7, 15), "smooth"),
			K(1.2, V(-0.1, -0.18, 0.1), V(-26, 8, 16), "smooth"),
		},
		LeftWrist = { K(0, nil, V(-20, 0, 10)), K(0.6, nil, V(-24, 0, 12), "smooth"), K(1.2, nil, V(-20, 0, 10), "smooth") },
	},
}

-- Бег по стене (0,56 с, стена СПРАВА; слева — зеркало): рука со стороны стены отведена к ней и вверх
-- для баланса (костяшками к стене, нож не входит в неё), вторая — вперёд наготове; ритм шагов по стене.
local WALLRUN: Clip = {
	duration = 0.56,
	loop = true,
	speed = T.Speed.wallrun,
	fadeIn = 0.14,
	fadeOut = 0.2,
	tracks = {
		RightShoulder = {
			K(0, V(0.2, 0.16, 0.02), V(10, -16, -34)),
			K(0.14, V(0.21, 0.175, 0.01), V(11, -16, -36), "smooth"),
			K(0.28, V(0.2, 0.16, 0.02), V(10, -16, -34), "smooth"),
			K(0.42, V(0.205, 0.17, 0.015), V(11, -17, -35), "smooth"),
			K(0.56, V(0.2, 0.16, 0.02), V(10, -16, -34), "smooth"),
		},
		RightWrist = { K(0, nil, V(24, 0, -16)), K(0.28, nil, V(28, 0, -18), "smooth"), K(0.56, nil, V(24, 0, -16), "smooth") },
		LeftShoulder = {
			K(0, V(0.08, 0.04, -0.06), V(4, -6, 4)),
			K(0.28, V(0.085, 0.05, -0.07), V(5, -6, 4), "smooth"),
			K(0.56, V(0.08, 0.04, -0.06), V(4, -6, 4), "smooth"),
		},
	},
}

ViewmodelAnims.Clips = {
	idle = IDLE,
	walk = WALK,
	run = RUN,
	slide = SLIDE,
	wallrun = WALLRUN,
	throw_R = THROW_R,
	throw_last = THROW_LAST,
	reload = RELOAD,
	equip = EQUIP,
	inspect = INSPECT,
	vault = VAULT,
	climb = CLIMB,
} :: { [string]: Clip }

-- Левые клипы — зеркало правых (строит ViewmodelAnimator при загрузке).
ViewmodelAnims.Mirrors = { throw_L = "throw_R" } :: { [string]: string }

return ViewmodelAnims
