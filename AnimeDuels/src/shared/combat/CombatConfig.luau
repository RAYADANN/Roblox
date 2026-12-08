--!strict
-- Все числа боя (GDD §4.1, §4.3, §4.3-bis, §4.4). Единый источник для клиента и сервера.
-- Числа стартовые [Решение lead]; тюнит только Daniil по ощущениям.

local CombatConfig = {}

CombatConfig.Blade = table.freeze({
	slashRange = 7, -- studs
	slashConeDeg = 70, -- полный конус удара
	slashCooldown = 0.6, -- с, откат удара (в т.ч. промаха отбиванием)
	chargeTime = 0.35, -- с, зажать до броска
	tapMaxHold = 0.2, -- с, отпустил раньше — это тап (удар), позже — заряд
	throwSpeed = 140, -- studs/s
	throwGravity = 12, -- studs/s², «лёгкое падение» (workspace.Gravity = 196)
	throwRadius = 0.8, -- радиус снаряда
	throwMaxTime = 2.0, -- с, жизнь снаряда
	returnTime = 1.6, -- с, клинок возвращается в руку
	spinRate = 30, -- рад/с, вращение визуала
})

CombatConfig.Gun = table.freeze({
	range = 300, -- studs, hitscan
	cooldown = 2.0, -- с между выстрелами (перезарядка)
	forgiveRadius = 0.6, -- stud, прощающий хитбокс луча
})

CombatConfig.Body = table.freeze({
	-- Капсула тела для серверных и клиентских хитбоксов (R15): от HRP вниз/вверх.
	capsuleDown = 2.6,
	capsuleUp = 2.0,
	radius = 1.0,
})

CombatConfig.Deflect = table.freeze({
	window = 0.22, -- с от начала взмаха
	angleDeg = 75, -- ± от взгляда
	ricochetSpreadDeg = 2,
	maxLagComp = 0.12, -- с, компенсация пинга на сервере
	hitStop = 0.1,
	slowMo = 0.25,
})

CombatConfig.SwapTime = 0.15
CombatConfig.TechniqueOrder = table.freeze({ "ShadowStep", "InkVeil", "WindLeap" })
CombatConfig.DefaultTechnique = "ShadowStep"

CombatConfig.Feel = table.freeze({
	killHitStop = 0.06,
	killCamTime = 1.5,
	shootTrauma = 0.25,
	slashTrauma = 0.15,
	deathTrauma = 0.8,
	deflectTrauma = 0.5,
	recoilPitchDeg = 2.2,
	hitMarkerTime = 0.18,
	inkVeilBlind = 2.5,
})

CombatConfig.Camera = table.freeze({
	useFirstPerson = false, -- флаг FPV (настройка появится в UI позже)
	shoulderX = 1.75, -- смещение камеры вправо (studs)
	shoulderY = 0.6,
	fov = 70,
	maxShakeDeg = 2.5,
	shakeFreq = 18,
	traumaDecay = 1.6, -- в секунду
})

CombatConfig.AimAssist = table.freeze({
	enabledTouch = true,
	enabledGamepad = true,
	coneDeg = 6, -- угол «прилипания»
	slowdown = 0.45, -- множитель чувствительности у цели (1 = без замедления)
	maxDistance = 200,
})

-- Стандартные анимации Roblox R15 (временно, до своих анимаций): держать оружие, ходьба/стойка ботов.
CombatConfig.Anim = table.freeze({
	hold = "rbxassetid://507768375", -- R15 toolnone
	idle = "rbxassetid://507766388",
	walk = "rbxassetid://507777826",
})

CombatConfig.Net = table.freeze({
	maxInputsPerSecond = 12,
})

return table.freeze(CombatConfig)
