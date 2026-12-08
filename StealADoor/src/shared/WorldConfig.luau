--!strict
-- WorldConfig (coder-core): 7 миров и параметры забега (GDD §2, §4, §5). Общий для сервера и клиента.
-- Шаблон мира: ServerStorage.Worlds.<Id> (builder). Нет шаблона — сервер строит мир-заглушку (Doors/StubWorld).
-- Имена/числа — [Решение coder, тюнит Daniil]; RouteLength — ориентир GDD §2 (150–300 studs).
export type WorldInfo = {
	Id: string, -- = имя шаблона и enum World в net.zap
	Order: number,
	Name: string, -- билборд/баннер мира (англ.)
	Guardian: string, -- имя хранителя (англ.)
	RouteLength: number, -- studs от входа до пьедестала (заглушка; в настоящем мире — как построит builder)
	SpeedSpread: number, -- разброс скорости хранителя: ± доля от WalkSpeedFromStat(рек. скорость двери)
	Color: Color3, -- цвет заглушек (мир, лутбокс, хранитель)
}

local WorldConfig = {}

WorldConfig.List = {
	{ Id = "Forest", Order = 1, Name = "Enchanted Forest", Guardian = "Druid Bear", RouteLength = 150, SpeedSpread = 0.04, Color = Color3.fromRGB(90, 170, 80) },
	{ Id = "Ice", Order = 2, Name = "Frozen Peaks", Guardian = "Snow Yeti", RouteLength = 170, SpeedSpread = 0.05, Color = Color3.fromRGB(150, 210, 255) },
	{ Id = "Desert", Order = 3, Name = "Sunset Dunes", Guardian = "Stone Sphinx", RouteLength = 190, SpeedSpread = 0.05, Color = Color3.fromRGB(230, 180, 100) },
	{ Id = "Volcano", Order = 4, Name = "Molten Core", Guardian = "Lava Golem", RouteLength = 220, SpeedSpread = 0.06, Color = Color3.fromRGB(230, 80, 40) },
	{ Id = "Ocean", Order = 5, Name = "Ocean Depths", Guardian = "Giant Crab", RouteLength = 250, SpeedSpread = 0.06, Color = Color3.fromRGB(40, 120, 220) },
	{ Id = "SkyIslands", Order = 6, Name = "Sky Islands", Guardian = "Storm Griffin", RouteLength = 275, SpeedSpread = 0.07, Color = Color3.fromRGB(180, 200, 255) },
	{ Id = "Space", Order = 7, Name = "Deep Space", Guardian = "Robo Sentinel", RouteLength = 300, SpeedSpread = 0.08, Color = Color3.fromRGB(140, 80, 255) },
} :: { WorldInfo }

WorldConfig.ById = {} :: { [string]: WorldInfo }
for _, w in WorldConfig.List do
	WorldConfig.ById[w.Id] = w
end

-- Вертикальный срез: какие миры могут выпасть при покупке двери (для всех редкостей). nil = все из пула DoorConfig.
-- Сейчас готов только Forest — Ice и прочие заглушки не выпадают. Включить всё: EnabledWorlds = nil.
WorldConfig.EnabledWorlds = { "Forest", "Ice", "Desert" } :: { string }?

function WorldConfig.IsEnabled(id: string): boolean
	local list = WorldConfig.EnabledWorlds
	return list == nil or table.find(list, id) ~= nil
end

-- Забег: дистанции (studs), время (с). Сервер проверяет все дистанции сам.
WorldConfig.Run = {
	Tick = 0.1, -- серверный тик забега (хранитель, сейф-зона, выход, анти-чит)
	GrabRange = 10, -- до Pedestal, чтобы взять лутбокс
	ExitRange = 12, -- до Exit для ExitDoor с лутбоксом (и он должен быть в SafeZone)
	ExitPad = 1.5, -- запас к габаритам Exit для «вошёл в портал»
	ActionCooldown = 0.4, -- Enter/Exit/Grab не чаще
	StreamTimeout = 3, -- с: RequestStreamAroundAsync перед телепортом
	TeleportUp = 3, -- studs над Entry / точкой возврата
	ReturnDistance = 7, -- studs перед дверью (DoorSpot.LookVector) — куда возвращаем в лобби
	CarryHeight = 4.5, -- studs над HumanoidRootPart — лутбокс в руках
	-- живой портал (GDD §21): клиент сам переносит персонажа в тот же кадр, сервер проверяет
	TransitAccept = 14, -- studs от проёма-назначения: персонаж «уже перешёл» (клиент перенёс себя сам)
	TransitWait = 0.35, -- с: ждём репликации позиции после EnterDoor/ExitDoor, потом — запасной серверный телепорт
	ExitAccept = 16, -- studs от проёма Exit (сейчас или на прошлом тике): выход засчитан
	StreamRadius = 60, -- studs от двери: игрокам в лобби стримим копию мира (зрители тоже входят без догрузки)
	StreamEvery = 8, -- с между повторными запросами стрима одному игроку
}

-- Живой портал (GDD §21): переход шагом сквозь проём, вид мира в проёме (клиент Run/Portals, Run/PortalView).
WorldConfig.Portal = {
	TriggerAhead = 0.3, -- studs перед плоскостью проёма: центр персонажа пересёк — переход
	MaxPass = 4, -- studs за плоскостью: дальше — не переход (телепорт/рывок, а не шаг)
	SidePad = 0.6, -- studs запас по ширине проёма для срабатывания
	FloorPad = 2, -- studs запас по высоте
	SideMargin = 1.2, -- studs: после перехода центр персонажа не ближе к краю проёма-назначения
	ArriveAhead = 3, -- studs перед проёмом: запасной серверный телепорт
	FloorProbe = 6, -- studs: луч вниз от низа Exit до пола мира
	StubAperture = Vector3.new(5.5, 9, 0), -- проём заглушки двери (нет части Portal)
	Cooldown = 0.6, -- с между переходами одного игрока (нет «пинг-понга»)
	-- вид сквозь проём (клиент)
	ViewRadius = 60, -- studs от проёма: живой вид (дальше — вихрь/свечение vfx)
	CloneRadius = 170, -- studs: клон окрестностей проёма-назначения в ViewportFrame
	CloneMax = 1400, -- частей в одном виде (ближние первыми)
	ClonePerFrame = 120, -- частей за кадр при сборке (без фризов)
	PixelsPerStud = 40, -- SurfaceGui вида
	MaxFov = 120, -- предел Camera.FieldOfView
	MinEyeDistance = 0.08, -- studs: глаз ближе к плоскости — вид скрыт
	KeepSeconds = 20, -- с: вид вне радиуса живёт столько, потом удаляется
	FadeRange = 30, -- studs: камера ЗА проёмом ближе этого — рамка проёма локально скрыта (камера не упирается)
	Ambient = Color3.fromRGB(150, 150, 155),
	LightColor = Color3.fromRGB(255, 248, 235),
	LightDirection = Vector3.new(-0.4, -1, -0.3),
	LobbySky = Color3.fromRGB(150, 200, 255),
}

-- Кат-сцена первого входа ОТМЕНЕНА (GDD §21). Код оставлен: true — снова включить.
WorldConfig.FirstEntryCutscene = false

-- Хранитель: серверный NPC, прямой MoveTo к цели (GDD §11).
WorldConfig.Guardian = {
	WakeDelay = 1.0, -- с «пробуждения» (анимация <World>Wake, рык) до старта погони (Run) — честный телеграф
	SpawnLift = 0.5, -- studs: низ модели хранителя над центром GuardianSpawn
	CatchRange = 5, -- studs по горизонтали — поймал
	HitRagdoll = 2, -- с рэгдолла после удара
	HitImpulse = 70, -- studs/с отброс по горизонтали
	HitUp = 45, -- studs/с вверх
	ReturnDelay = 1.2, -- с после удара/сейф-зоны до возврата
	RunAnimSpeed = 40, -- studs/с: при этой WalkSpeed клип <World>Run идёт с AdjustSpeed(1) (animator_v1)
	HitImpactMax = 0.45, -- с: страховка, если маркер Impact клипа Hit не пришёл (ForestHit: Impact на 0.30)
	ArriveRange = 3, -- studs: дошёл до GuardianSpawn
	FallReset = 60, -- studs ниже спавна → телепорт на спавн
	StubSize = Vector3.new(5, 7, 4),
	CollisionGroup = "Guardian", -- не сталкивается с игроками (группа Ragdoll) — не толкает зрителей
	PassGroup = "GuardianPass", -- пьедестал: хранитель проходит сквозь (иначе прямой MoveTo упирается в него), игроки — нет
	StuckCheck = 0.5, -- с: окно проверки «застрял» в погоне/возврате
	StuckMove = 1.5, -- studs за окно: меньше — прыжок через препятствие
}

-- Анти-чит (сервер): горизонтальная скорость за окно Window не выше WalkSpeed × Tolerance + Slack.
WorldConfig.AntiCheat = {
	Window = 0.5,
	Tolerance = 1.35,
	Slack = 6,
	TeleportGrace = 1.5, -- с после нашего телепорта / рэгдолла — не проверяем
}

-- Кат-сцена первого входа (клиент).
WorldConfig.Cutscene = {
	Seconds = 5, -- общий облёт (GDD: 4–6 с)
	SkipAfter = 0.5, -- кнопка Skip активна через
	BannerSeconds = 1.6, -- запасной баннер (короткий, GDD §21) с именем мира (если ui не подключил свой)
}

-- Мир-заглушка (пока builder не сделал ServerStorage.Worlds.<Id>).
WorldConfig.Stub = {
	Width = 26,
	WallHeight = 14,
	SafeLength = 20, -- GDD §4.5: ~20 studs у выхода
	EntryOffset = 8, -- Entry впереди Exit
}

-- Слот копии мира, если workspace.WorldSlots.Slot<N> ещё нет: далеко от лобби, на своей высоте.
function WorldConfig.FallbackSlot(base: number): CFrame
	return CFrame.new(4000 + base * 1200, 400, 4000)
end

return WorldConfig
