-- Zap schema — единственный источник правды для сети Snowboard.
-- Генерация: `zap net.zap` (red-blox/zap@0.6.29). Сгенерированные NetServer/NetClient руками не править.
-- Владелец: coder-systems. Направление: from: Server = S→C, from: Client = C→S.
-- Клиентский код (ui и др.) НЕ подписывается на эти события напрямую: всё идёт через src/client/RunClient (сигналы).
-- Единицы: distance в RunEnd — studs (как отдаёт Ride); в RunResult / records / рейтинге — метры (RunConfig.MetersPerStud).

opt server_output = "src/server/net/NetServer.luau"
opt client_output = "src/client/net/NetClient.luau"

type ZoneRecord = struct {
	zone: u8,
	bestDistance: f32, -- метры (лучшая дистанция, растёт и после финиша)
	bestTime: f32, -- секунды, 0 = участок ещё не пройден
	finished: boolean,
	bestCash: u32, -- v4: лучший заезд по Cash (total после множителя)
	bestCombo: u32, -- v4: лучший комбо (очки × множитель)
	bestStyle: u32, -- v3 systems: лучший Style Score заезда на участке
}

-- v3 systems: кастом доски (CosmeticConfig, слоты Bike). "" = как у модели по умолчанию.
type BikeCustom = struct {
	bike: string.utf8(..32),
	graphic: string.utf8(..32),
	edgeColor: string.utf8(..32),
	bindings: string.utf8(..32),
	sticker: string.utf8(..32),
}

-- v3 systems: надетый предмет в слоте (райдер Head/Face/Back/Hands/Neck, эффекты Trail/Landing/UberFx/CrashFinisher).
type Equip = struct {
	slot: string.utf8(..16),
	id: string.utf8(..32),
}

-- v4 systems: защита от невезения кейса (для ui «Epic+ in N»).
type CasePity = struct {
	caseId: string.utf8(..16),
	left: u8, -- открытий до гарантированного Epic+ (1 = следующее открытие — Epic+)
	every: u8, -- CosmeticConfig.Cases[].PityEvery
}

-- v4: настройки игрока (сохраняются в профиль). Ключи = SettingsStore (ui) / атрибуты Setting_<key>.
type Settings = struct {
	stance: enum { Regular, Goofy },
	tiltSensitivity: f32, -- 0.5..1.5
	musicVolume: f32, -- 0..1
	sfxVolume: f32, -- 0..1
	hideGhost: boolean, -- по умолчанию true (призрак выключен, GDD §3-bis)
	camZoom: f32, -- v5: дистанция камеры езды, studs 6..24 (по умолчанию 8.2)
	hideHats: boolean, -- v5: скрывать аватарные шапки/волосы под шлемом (по умолчанию false)
	tutorialDone: boolean, -- tutorial (11.11): обучение первого заезда пройдено (Data.TutorialDone; false = показать подсказки)
	offerSeen: boolean, -- offers_onboarding (11.11): окно Limited Offer уже показано (Data.OfferSeen; один раз)
}

-- race (14.11): статистика гонок игрока (Data.Race)
type RaceStats = struct {
	races: u32,
	wins: u32,
	podiums: u32, -- финиши в топ-3
	bestTime: f32, -- секунды, 0 = ещё не финишировал
}

-- ===================================================================== данные игрока (Data)

-- S→C: снимок сохранённых данных (после загрузки профиля и после каждого изменения).
event PlayerDataSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		cash: u32,
		equippedBike: string.utf8(..32),
		ownedBikes: string.utf8(..32)[..64], -- включая стартовую BikeConfig.Default (v4: 18 досок; v5: 29)
		unlockedZones: u8, -- открыты участки 1..unlockedZones
		vip: boolean,
		cashX2: boolean,
		records: ZoneRecord[..8],
		dailyStreak: u8, -- последний взятый день серии 0..7
		dailyNextAt: f64, -- unix-время (os.time), когда можно взять следующую награду; <= сейчас = готово
		totalRuns: u32,
		-- v3 systems: уровни
		level: u16,
		xp: u32, -- опыт внутри текущего уровня
		xpNext: u32, -- нужно до следующего уровня (0 = максимальный)
		bestStyle: u32, -- лучший Style Score по всем участкам (пьедесталы)
		reviveTokens: u8, -- оплаченные, но не использованные возрождения
		-- v3 systems: инвентарь кастомизации
		items: string.utf8(..32)[..256], -- Id предметов во владении (CosmeticConfig)
		equipped: Equip[..16],
		bikeCustom: BikeCustom[..32],
		casePity: CasePity[..8], -- v4 systems: по каждому кейсу CaseConfig.List (v5: + Secret)
		-- v5 монетизация
		xpX2: boolean, -- game pass x2 XP
		starterPack: boolean, -- Starter Pack уже куплен (разово)
		bundles: string.utf8(..16)[..16], -- купленные наборы BundleConfig
		-- play_unlocks: открыто стартов по картам, starts[N] = карта (участок) N; старты открываются по порядку
		-- EconomyConfig.StartUnlocks[N] (0 = карта закрыта)
		starts: u8[..8],
		-- offers_onboarding (11.11): Limited Offer (EconomyConfig.Robux.LimitedOffer) — unix-время конца (сервер: OfferStart +
		-- Duration); 0 = оффера нет (истёк или доска уже есть). Клиент считает остаток от workspace:GetServerTimeNow().
		offerEndsAt: f64,
		-- group-reward (11.11): награда за группу (доска GroupConfig.BIKE) уже получена — профиль GroupRewardClaimed.
		groupReward: boolean,
		-- race (14.11): статистика гонок (Data.Race) для окна PLAY → RACE
		race: RaceStats,
	},
}

-- S→C v3: новый уровень (по одному событию на уровень; награды уже в профиле).
event LevelUp = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		level: u16,
		cash: u32,
		items: string.utf8(..32)[..8],
	},
}

-- S→C: сохранённые настройки (один раз после загрузки профиля).
event SettingsSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: Settings,
}

-- C→S: игрок изменил настройки (клиент шлёт с задержкой 1.5 с после последнего изменения).
event SaveSettings = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: Settings,
}

-- ===================================================================== заезд (Run)

-- C→S: v4 drop-in — персонаж вошёл в зону DropIn (тег) и идёт к склону. Сервер проверяет, что игрок у DropIn.
event RunStartReq = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		zone: u8,
	},
}

-- S→C: заезд принят (v4: без отсчёта и телепорта; goTime = момент подтверждения, startCFrame = где игрок был на сервере).
event RunStart = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		runId: u16,
		zone: u8,
		startCFrame: CFrame,
		goTime: f64,
		bikeId: string.utf8(..32),
		ghost: buffer(..24576)?, -- призрак лучшего заезда участка (формат coder-ride Ghost.ToBuffer, сервер хранит как есть)
		track: vector(f32, f32, f32)[..512], -- точки TrackNode участка по Index (клиент: дистанция, вылет с трассы при StreamingEnabled)
	},
}

-- C→S: райдер упал (сервер ставит RideState = Crashed и строит рэгдолл для остальных игроков).
event RunCrashed = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		runId: u16,
	},
}

-- C→S: конец заезда (финиш / конец краха / рестарт). Сервер проверяет правдоподобность и платит.
event RunEnd = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		runId: u16,
		zone: u8,
		finished: boolean,
		aborted: boolean, -- рестарт R / выход: платим только дистанцию
		distance: f32, -- studs вдоль TrackNode (Ride)
		time: f32, -- секунды от старта до финиша/краха
		maxSpeed: f32, -- studs/s
		pickups: u16,
		bones: struct {
			bone: string.utf8(..32), -- BoneConfig Id
			speed: f32, -- скорость удара studs/s
		}[..32],
		-- coder-crash v2: трюки падения (клиент считает, сервер обрезает по времени падения и скорости)
		stunts: struct {
			tumble: f32, -- м пути тела в падении
			airtime: f32, -- с в воздухе
			flips: u16, -- полные обороты
		}?,
		ghost: buffer(..24576)?, -- только если заезд бьёт рекорд (клиент знает рекорды из PlayerDataSync)
		-- v4: банки комбо за заезд (Ride.ComboBanked). Сервер режет по EconomyConfig.Combo и пересчитывает cash.
		combos: struct {
			points: u32, -- очки комбо до множителя
			multiplier: u8, -- 1..10
			cash: u32, -- по Ride (EconomyConfig.ComboCash, SLOPPY ×0.5); сервер берёт min(это, свой расчёт)
		}[..64],
	},
}

-- S→C: итоги заезда для экрана результатов.
event RunResult = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		runId: u16,
		zone: u8,
		accepted: boolean, -- false = заезд отменён сервером (смерть, таймаут), денег нет
		finished: boolean,
		aborted: boolean,
		distance: f32, -- метры
		time: f32,
		maxSpeed: f32, -- studs/s
		bones: struct {
			bone: string.utf8(..32),
			cash: u32,
		}[..32],
		cashDistance: u32,
		cashBones: u32,
		cashPickups: u32,
		cashFinish: u32,
		-- coder-crash v2: трюки падения (после серверных потолков) и деньги за них (входят в total)
		tumble: f32, -- м
		airtime: f32, -- с
		flips: u16,
		cashStunts: u32,
		-- v4: комбо (после серверных потолков; cashCombos входит в total)
		combos: struct {
			points: u32,
			multiplier: u8,
			cash: u32,
		}[..64],
		cashCombos: u32,
		bestCombo: u32, -- лучший комбо заезда: очки × множитель
		multiplier: f32, -- x2 Cash gamepass = 2
		total: u32,
		newRecord: boolean,
		recordKind: enum { None, Distance, Time, Cash, Style }, -- v4: Cash = лучший заезд по деньгам; v3 systems: Style = лучший Style Score
		recordCombo: boolean, -- v4: лучший комбо участка
		-- v3 systems: очки крутости (счёт заезда; не валюта) и опыт
		styleScore: u32, -- = styleCombos + styleCrash
		styleCombos: u32, -- Σ очки × множитель банков
		styleCrash: u32, -- трюки падения и кости (EconomyConfig.CrashStyle)
		recordStyle: boolean, -- лучший Style участка
		xp: u32, -- опыт за заезд
		revives: u8, -- сколько раз возрождался в этом заезде
	},
}

-- C→S v3: игрок нажал REVIVE на экране краха. Сервер проверяет окно и цену, открывает покупку (или жетон / Studio).
event ReviveReq = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		runId: u16,
	},
}

-- S→C v3: возрождение выдано — новый персонаж стоит в cframe; клиент продолжает заезд со скоростью velocity.
event ReviveGo = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		runId: u16,
		cframe: CFrame,
		velocity: vector(f32, f32, f32),
		revives: u8,
	},
}

-- C→S: игрок закрыл экран итогов / рестарт R → сервер возвращает наверх к LobbyReturn (RideState → Lobby).
event LeaveResults = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- C→S (zone2-wire): пад LobbyStart в лобби → сервер переносит к Mountain.ZoneN.Arrival (тег ZoneArrival).
-- play-menu (11.11): C→S кнопка PLAY / QUICK PLAY / AGAIN — сразу на точку старта карты (PlayConfig) и в заезд.
-- Ответ: RunStart (как drop-in, startCFrame = точка старта) или ShopReply{action = Play, ok = false, error}.
event PlayStart = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		zone: u8,
		line: string.utf8(..24),
	},
}

event ZoneTravel = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		zone: u8,
	},
}

-- ===================================================================== магазин (Economy)

event BuyBike = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		id: string.utf8(..32),
	},
}

event EquipBike = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		id: string.utf8(..32),
	},
}

-- C→S: купить подъёмник на участок (строго следующий: unlockedZones + 1).
event UnlockZone = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		zone: u8,
	},
}

-- C→S play_unlocks: открыть старт карты за Cash (строго следующий по EconomyConfig.StartUnlocks[zone]; первый
-- старт карты = покупка карты). Ответ — ShopReply{action = UnlockStart, id = "zone:line", amount = цена / не хватает}.
event UnlockStart = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		zone: u8,
		line: string.utf8(..24),
	},
}

event ClaimDaily = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- C→S group-reward (11.11): забрать награду за группу. Сервер проверяет членство (GroupConfig.GROUP_ID).
-- Ответ — ShopReply{action = Group, ok, error = NotInGroup | NotConfigured | Owned | Busy | NotLoaded, id = доска}.
event ClaimGroupReward = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- S→C: ответ на действие магазина / отказ в заезде (для тостов UI).
event ShopReply = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		action: enum { BuyBike, EquipBike, UnlockZone, ClaimDaily, Robux, Run, BuyItem, EquipItem, Customize, Revive, Play, Weekly, UnlockStart, Group },
		ok: boolean,
		error: enum { NotLoaded, NoCash, Owned, NotOwned, Locked, BadId, NotReady, RobuxOnly, Busy, NoTrack, LevelLow, NotForSale, Expired, Limit, NotInGroup, NotConfigured }?,
		id: string.utf8(..32)?, -- доска / товар
		amount: u32?, -- потрачено / получено Cash, номер участка
	},
}

-- ===================================================================== кастомизация (v3 systems)

-- C→S: купить предмет за Cash (Source = "Shop", уровень ≥ Level).
event BuyItem = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		id: string.utf8(..32),
	},
}

-- C→S: надеть предмет (слот берётся из CosmeticConfig) / снять слот (id = "", slot обязателен).
-- Слоты доски (Graphic/EdgeColor/Bindings/Sticker) — через SetBikeCustom.
event EquipItem = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		slot: string.utf8(..16),
		id: string.utf8(..32),
	},
}

-- C→S: кастом доски: на доску bike в слот part поставить предмет id ("" = по умолчанию).
event SetBikeCustom = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		bike: string.utf8(..32),
		part: enum { Graphic, EdgeColor, Bindings, Sticker },
		id: string.utf8(..32),
	},
}

-- C→S: открыть кейс за Cash (count 1 | 3 | 10). За Robux — покупка developer product (CosmeticConfig.Cases[].Robux).
event OpenCase = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		caseId: string.utf8(..16),
		count: u8,
	},
}

-- S→C: результат кейса (предметы уже в профиле). isNew = false → дубль, refund Cash за него.
event CaseResult = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		caseId: string.utf8(..16),
		source: enum { Cash, Robux },
		ok: boolean,
		error: enum { NotLoaded, BadCase, NoCash, Busy }?,
		spent: u32,
		refund: u32,
		items: struct {
			id: string.utf8(..32),
			rarity: string.utf8(..16),
			isNew: boolean,
			refund: u32,
		}[..10],
	},
}

-- ===================================================================== пьедесталы (v3 systems)

-- S→C: топ-3 по лучшему Style Score (kind = Server — игроки на сервере, AllTime — все времена, OrderedDataStore).
-- Сервер сам ставит статуи на точки тега Podium; это — для табличек/UI.
event PodiumSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		kind: enum { Server, AllTime },
		entries: struct {
			rank: u8,
			userId: f64,
			name: string.utf8(..32),
			style: u32,
			gear: Equip[..16],
			bike: string.utf8(..32),
			custom: BikeCustom,
		}[..3],
	},
}

-- ===================================================================== рейтинг сервера (Leaderboard)

-- S→C: топ сервера по участку (при входе — по всем участкам, потом при каждом изменении). v4: порядок — по bestCash.
event LeaderboardSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		zone: u8,
		entries: struct {
			userId: f64,
			name: string.utf8(..32),
			distance: f32, -- метры
			time: f32, -- 0 = не финишировал
			finished: boolean,
			bestCash: u32, -- v4
			bestCombo: u32, -- v4
			bestStyle: u32, -- v3 systems: порядок — по нему
		}[..16],
	},
}

-- ===================================================================== v4 systems: эффекты чужих райдеров

-- C→S: я начал Uber-трюк (name = имя Uber из TrickConfig.Ubers). Сервер проверяет: едет, лимит частоты.
event UberFx = {
	from: Client,
	type: Unreliable,
	call: ManyAsync,
	data: struct {
		name: string.utf8(..32),
	},
}

-- S→C (всем, кроме автора): райдер userId начал Uber → клиент зовёт Fx.Uber(его персонаж, name) (RunClient/UberRelay).
event UberFxShow = {
	from: Server,
	type: Unreliable,
	call: ManyAsync,
	data: struct {
		userId: f64,
		name: string.utf8(..32),
	},
}

-- C→S v5: купить предмет витрины недели за Cash (WeeklyConfig, только пока он на витрине). Robux-предметы витрины —
-- developer product "Weekly.<Id>" (ProductConfig). Ответ — ShopReply{action = Weekly, id, amount = потрачено}.
event BuyWeekly = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		id: string.utf8(..32),
	},
}

-- ===================================================================== Studio-only

-- C→S: отладка в Studio (сервер игнорирует вне Studio). Ключи: Cash.Add, Daily.Reset, Data.Reset,
-- Robux.X2, Robux.VIP, Robux.Pack1..3, Robux.Comet, Zones.All, Bikes.All,
-- v3: Xp.Add (+1000 XP), Items.All, Case.<Id>.<1|3|10> (Robux-кейс бесплатно), Revive.Token.
event DevAction = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		key: string.utf8(..32),
	},
}

-- ===================================================================== progression (11.11): задания, награды за время, табло
-- Квест для ui. text — готовый текст (QuestLogic.Text), icon — ключ QuestConfig.Icons, kind — Daily/Weekly/Chain.
type Quest = struct {
	id: string.utf8(..24),
	kind: enum { Daily, Weekly, Chain },
	text: string.utf8(..96),
	icon: string.utf8(..16),
	progress: f32,
	goal: f32,
	done: boolean,
	cash: u32,
	xp: u32,
	caseId: string.utf8(..16), -- "" = без кейса
}

-- S→C: все задания игрока (после загрузки, после заезда, при смене дня/недели). *EndsAt — os.time() сброса.
event QuestSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		quests: Quest[..8],
		dayEndsAt: f64,
		weekEndsAt: f64,
	},
}

-- S→C: задание выполнено — награда уже в профиле (автозачисление). Всплывашка QUEST COMPLETE.
event QuestDone = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: Quest,
}

-- C→S: счётчики заезда, которых нет в RunEnd (шлёт клиент после RunResult). Сервер режет по времени заезда.
event QuestRunStats = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		runId: u16,
		ubers: u16,
		flips: u16,
		grabs: struct { name: string.utf8(..16), n: u16 }[..8],
		rails: u16,
		xl: u16,
		airMax: f32,
		spinMax: u16,
		clean: u16,
	},
}

-- S→C: награды за время в игре (PlaytimeConfig). seconds — на момент at (workspace:GetServerTimeNow()).
event PlaytimeState = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		seconds: u32,
		at: f64,
		claimed: string.utf8(..8)[..16],
		dayEndsAt: f64,
	},
}

-- C→S: забрать готовую награду за время (id слота). Ответ — PlaytimeState (+ CaseResult, если кейс).
event ClaimPlaytime = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: string.utf8(..8),
}

-- S→C: табло лобби TOP SPENDERS (Robux) / MOST PLAYED (минуты). Раз в 60 с всем + при входе.
event StatBoardSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		kind: enum { Spenders, Played },
		entries: struct { userId: f64, name: string.utf8(..32), value: u32 }[..10],
	},
}

-- ===================================================================== race (coder-systems race, 14.11; GDD «Режимы игры v1»)
-- Клиентский код ходит только через RunClient.Race. Числа — RaceConfig, трасса — RaceTrack. Время — workspace:GetServerTimeNow().

-- S→C (всем, при изменении): состояние пада-очереди в лобби (билборд пада ставит сервер сам).
event RaceQueueState = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		pad: string.utf8(..16), -- RaceConfig.Pads[].Id ("Quick" / "Big")
		label: string.utf8(..24),
		count: u8, -- людей в очереди
		max: u8,
		endsAt: f64, -- server time старта гонки; 0 = таймера нет (пусто или ждём свободную гонку)
		userIds: f64[..10],
	},
}

type RaceRacer = struct {
	slot: u8, -- 1..10 = место на решётке
	userId: f64, -- 0 = бот
	name: string.utf8(..32),
	bot: boolean,
	bikeId: string.utf8(..32),
}

type RaceGate = struct {
	pos: vector(f32, f32, f32), -- центр на земле
	dir: vector(f32, f32, f32), -- направление гонки (XZ)
	radius: f32, -- полуширина
	finish: boolean,
}

-- S→C (участникам): гонка сформирована. Сразу за ним — обычный RunStart (goTime в будущем → отсчёт, тело стоит до GO).
event RaceStart = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		raceId: u16,
		pad: string.utf8(..16),
		goTime: f64,
		slot: u8, -- мой слот
		racers: RaceRacer[..10],
		gates: RaceGate[..16],
		length: f32, -- studs по линии гонки
	},
}

-- C→S: прошёл ворота index (1..N, последние = финиш). Сервер проверяет порядок, дистанцию до ворот, минимальное время.
event RaceCheckpoint = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		raceId: u16,
		index: u8,
	},
}

-- S→C (участникам, RaceConfig.StateRate Гц): места, ворота, отставания. Отставание = время до лидера на последних общих воротах.
event RaceState = {
	from: Server,
	type: Unreliable,
	call: ManyAsync,
	data: struct {
		raceId: u16,
		closesAt: f64, -- 0 = нет; иначе server time, когда недоехавшие получат DNF
		entries: struct {
			slot: u8,
			place: u8,
			gates: u8, -- пройдено ворот
			finished: boolean,
			dnf: boolean,
			time: f32, -- финиш: время гонки, с; иначе 0
			gap: f32, -- с до лидера (0 у лидера)
			progress: f32, -- 0..1 по длине трассы
		}[..10],
	},
}

-- S→C (участникам): гонка закрыта — итоги (награды уже в профиле).
event RaceFinish = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		raceId: u16,
		results: struct {
			slot: u8,
			place: u8, -- 0 = DNF
			userId: f64,
			name: string.utf8(..32),
			bot: boolean,
			finished: boolean,
			time: f32,
			cash: u32, -- 0 у ботов
			xp: u32,
			trickBonus: u32, -- Cash за трюки (входит в cash)
		}[..10],
		myCash: u32, -- после x2 Cash / VIP
		myXp: u32, -- после x2 XP
		bestTime: f32, -- лучший финиш игрока (0 = нет)
		newBest: boolean,
	},
}
