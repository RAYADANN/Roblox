-- Zap schema — единственный источник правды для сети Steal a Door.
-- Генерация: `zap net.zap` (red-blox/zap@0.6.29). Сгенерированные NetServer/NetClient руками не править.
-- Владелец: coder-systems. from: Server = S→C, from: Client = C→S. Все события ManyAsync (несколько подписчиков).
-- Разделы: [core] — события coder-core (двери, конвейер, забег, хранитель); [systems] — coder-systems.
-- Клиентский ui НЕ подписывается на события напрямую: systems-события — через src/client/Systems (сигналы),
-- core-события — через клиентский модуль coder-core (src/client/Run).
-- Время: все *At — серверное unix-время (сервер: workspace:GetServerTimeNow(); клиент сравнивает с тем же вызовом).
-- Деньги — f64 (доход растёт до миллиардов).

opt server_output = "src/server/net/NetServer.luau"
opt client_output = "src/client/net/NetClient.luau"

-- ===================================================================== общие типы

-- Редкость питомца (RarityConfig.List)
type Rarity = enum { Common, Uncommon, Rare, Epic, Legendary, Mythic, Godly, Secret }
-- Редкость двери (GDD §3)
type DoorRarity = enum { Common, Rare, Epic, Legendary, Mythic }
-- Мир = имя шаблона ServerStorage.Worlds.<World> (contracts.md)
type World = enum { Forest, Ice, Desert, Volcano, Ocean, SkyIslands, Space }
type Mutation = enum { None, Gold, Rainbow, Crystal }

-- Предмет на месте базы: питомец или нераспакованный лутбокс.
type Item = struct {
	slot: u8, -- номер места 1..BaseConfig.MaxSlots
	kind: enum { Pet, Lootbox },
	pet: string.utf8(..32), -- Pet: PetConfig.Id; Lootbox: ""
	level: u8, -- Pet: 1..PetConfig.MaxLevel
	mutation: Mutation,
	robux: boolean, -- эксклюзив за Robux (не участвует в перерождении)
	world: World?, -- Lootbox: мир лутбокса (модель Assets.Lootboxes.<World>); Pet: nil
	door: DoorRarity?, -- Lootbox: редкость двери (вариант модели/свечения)
	readyAt: f64, -- Lootbox: когда распакуется; Pet: 0
	carried: boolean, -- предмет сейчас несут/лежит выпавшим (место визуально пустое, доход не идёт)
}

-- v1.2: запись Index — питомец и мутации, которые игрок когда-либо получал ("None" = обычный).
type IndexEntry = struct {
	pet: string.utf8(..32),
	mutations: Mutation[..4],
}

-- ===================================================================== [systems] данные игрока

-- S→C: снимок данных владельца (после загрузки профиля и после изменений; не чаще 1 раза за кадр).
event PlayerDataSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		cash: f64,
		income: f64, -- $/с сейчас (с множителем перерождений)
		speed: f64, -- v1.1: стат Speed (0 → миллиарды, система Steal An Egg; ui — K/M/B)
		walkSpeed: f32, -- v1.1: WalkSpeed в мирах = SpeedConfig.WalkSpeedFromStat(speed)
		treadmillLevel: u8, -- v1.1: уровень беговой дорожки 1..SpeedConfig.TreadMaxLevel
		speedRate: f64, -- v1.1: прирост Speed/с на дорожке сейчас (уровень × трейл × x2 pass)
		trail: string.utf8(..32), -- v1.1: экипированный трейл ("" = нет)
		trails: string.utf8(..32)[..32], -- v1.1: купленные трейлы
		groupReward: boolean, -- v1.1: награда за группу получена
		index: IndexEntry[..64], -- v1.2: Index «когда-либо получал» (порядок PetConfig.List)
		rebirths: u8,
		cashMult: f32, -- множитель денег от перерождений
		slots: u8, -- открыто мест
		floors: u8, -- открыто этажей (1..2)
		base: u8, -- номер базы 1..8 (0 = ещё не назначена)
		protectSeconds: u16, -- длительность защиты кнопкой сейчас (60 + бонусы)
		vip: boolean,
		speedX2: boolean,
		cutscenesSeen: World[..8], -- миры, где кат-сцена первого входа уже показана
		pending: u8, -- лутбоксов/питомцев в очереди (база была полна) — встанут на первое свободное место
	},
}

-- S→C: офлайн-доход при входе (ui показывает окно «While you were away…»).
event OfflineEarnings = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		cash: f64,
		seconds: u32,
	},
}

-- ===================================================================== [systems] базы

-- S→C всем: содержимое и состояние базы (на вход игрока — все 8, дальше — изменённая база).
event BaseSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		base: u8,
		ownerId: f64, -- UserId владельца, 0 = база свободна
		ownerName: string.utf8(..32),
		slots: u8,
		floors: u8,
		protectedUntil: f64, -- защита до (кнопка/вход); 0 = нет
		ownerInWorld: boolean, -- владелец в своей двери → предметы защищены автоматически (GDD §4.8)
		items: Item[..24],
	},
}

-- C→S: кнопка защиты (UI). Касание LockButton на базе работает и без этого события.
event LockBase = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- C→S: купить следующее место на базе (табличка UpgradeBoard). 11-е место открывает 2-й этаж.
event UpgradeBase = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- ===================================================================== [systems] питомцы и лутбоксы

-- C→S: улучшить своего питомца на месте slot.
event UpgradePet = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		slot: u8,
	},
}

-- C→S: продать своего питомца (освободить место). [Решение coder, вопрос Daniil]
event SellPet = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		slot: u8,
	},
}

-- S→C владельцу: лутбокс распакован (вау-кадр ui/vfx на месте slot его базы).
event Unpacked = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		base: u8,
		slot: u8,
		pet: string.utf8(..32),
		rarity: Rarity,
		mutation: Mutation,
		world: World,
	},
}

-- ===================================================================== [systems] кража и бита

-- C→S: взять чужой незащищённый предмет (альтернатива ProximityPrompt «Steal» на предмете).
event PickupItem = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		base: u8,
		slot: u8,
	},
}

-- C→S: подобрать выпавший предмет (id из атрибута DropId модели в workspace.DroppedItems).
event PickupDropped = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		dropId: u16,
	},
}

-- C→S: бросить то, что несёшь (предмет выпадает на землю).
event DropItem = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- C→S: взмах битой. Цель выбирает сервер (ближайший игрок перед тобой в BaseConfig.Steal.BatRange).
event HitWithBat = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- S→C всем: взмах/попадание битой (отклик: звук, VFX, анимация у всех).
event BatHit = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		attacker: f64, -- UserId
		victim: f64, -- UserId, 0 = промах
		position: Vector3,
		dropped: boolean, -- у жертвы выпал предмет
	},
}

-- S→C участникам кражи: тревога владельцу, подтверждения вору.
event StealAlert = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		kind: enum { Stolen, Taking, Dropped, Recovered, Delivered, Returned, Lost },
		other: string.utf8(..32), -- имя второго игрока ("" если нет)
		pet: string.utf8(..32), -- PetConfig.Id или "" для лутбокса
		lootbox: boolean,
	},
}

-- ===================================================================== [systems] прогрессия

-- C→S: перерождение. slots — какие питомцы идут в жертву (пусто = сервер выберет самых дешёвых подходящих).
event Rebirth = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		slots: u8[..16],
	},
}

-- S→C владельцу: перерождение выполнено.
event RebirthDone = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		rebirths: u8,
		cashMult: f32,
	},
}

-- S→C владельцу: прирост стата Speed на беговой дорожке (раз в SpeedConfig.SyncEvery, пока стоит).
event SpeedTrain = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		speed: f64, -- стат после прироста
		gain: f64, -- прирост за интервал («+1.2K»)
	},
}

-- C→S v1.1: купить следующий уровень беговой дорожки (Cash, SpeedConfig.TreadmillPrice).
event UpgradeTreadmill = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- C→S v1.1: купить трейл за Cash (SpeedConfig.Trails); купленный сразу экипируется.
event BuyTrail = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		id: string.utf8(..32),
	},
}

-- C→S v1.1: экипировать купленный трейл ("" = снять).
event EquipTrail = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		id: string.utf8(..32),
	},
}

-- C→S v1.1: «Join group → claim» (группа SpeedConfig.GroupId, +SpeedConfig.GroupReward Speed; при входе — автоматически).
event ClaimGroupReward = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- ===================================================================== [systems] монетизация и оповещения

-- C→S: купить товар MonetizationConfig.ByKey[key] (пропуска, x2 Luck, эксклюзивы, Speed Shop "Speed.150K"…). slot — для SkipUnpack (какой лутбокс; 0 = самый долгий).
event RobuxPurchase = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		key: string.utf8(..32),
		slot: u8,
	},
}

-- S→C покупателю: товар выдан (ok) или покупка отменена/не настроена.
event PurchaseResult = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		key: string.utf8(..32),
		ok: boolean,
	},
}

-- S→C всем: оповещение сервера (редкая распаковка, x2 Luck, перерождение).
event ServerAnnouncement = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		kind: enum { Unpack, Luck, Rebirth },
		player: string.utf8(..32),
		pet: string.utf8(..32),
		rarity: Rarity?,
		mutation: Mutation,
		untilAt: f64, -- Luck: до какого времени действует x2 (0 для остальных)
	},
}

-- S→C игроку: короткое уведомление (kind: Info | Error | Success | Protect | Steal …; text — англ.).
event Notify = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		kind: string.utf8(..32),
		text: string.utf8(..200),
	},
}

-- ===================================================================== [core] конвейер и двери (coder-core)

-- Дверь на конвейере. Позиция: progress (0..1 вдоль ConveyorNode) в момент at, едет travelTime секунд на весь путь.
type ConveyorDoor = struct {
	id: u16,
	rarity: DoorRarity,
	price: f64,
	recSpeed: f64, -- рекомендуемая скорость — СТАТ Speed (GDD §15; красная, если стат игрока меньше)
	progress: f32,
	at: f64,
	travelTime: f32,
	vip: boolean, -- VIP-дверь
}

-- S→C всем: полный список дверей на конвейере (при входе и при любом изменении).
event ConveyorSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		doors: ConveyorDoor[..32],
	},
}

-- C→S: купить дверь с конвейера.
event BuyDoor = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		id: u16,
	},
}

-- S→C покупателю: результат покупки двери.
event BuyDoorResult = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		id: u16,
		ok: boolean,
		reason: string.utf8(..64), -- "" | "NoCash" | "HasDoor" | "BaseFull" | "Gone" …
	},
}

-- S→C всем: дверь встала у базы (DoorSpot), сразу открыта.
event DoorPlaced = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		base: u8,
		ownerId: f64,
		world: World,
		rarity: DoorRarity,
	},
}

-- S→C всем: дверь у базы исчезла (забег завершён / владелец вышел).
event DoorRemoved = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		base: u8,
	},
}

-- ===================================================================== [core] забег

-- C→S: войти в дверь базы base (своя — забег, чужая — зритель).
event EnterDoor = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		base: u8,
	},
}

-- C→S: выйти из мира через обратный портал (Exit).
event ExitDoor = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- C→S: взять лутбокс с пьедестала (только владелец двери).
event GrabLootbox = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- S→C игроку: состояние забега.
event RunState = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		state: enum { Lobby, InWorld, Carrying, Caught, Safe, Done, Spectating },
		base: u8, -- чья дверь
		world: World?,
		firstVisit: boolean, -- true → кат-сцена первого входа (DataService.CutsceneSeen)
		recSpeed: f64, -- стат Speed (GDD §15)
	},
}

-- S→C игрокам в этой копии мира: состояние хранителя (анимации, VFX, музыка погони).
event GuardianState = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		base: u8,
		state: enum { Idle, Wake, Chase, Hit, Return, Stop },
		at: f64,
	},
}
