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
}

-- ===================================================================== данные игрока (Data)

-- S→C: снимок сохранённых данных (после загрузки профиля и после каждого изменения).
event PlayerDataSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		cash: u32,
		equippedBoard: string.utf8(..32),
		ownedBoards: string.utf8(..32)[..16], -- включая стартовую BoardConfig.Default
		unlockedZones: u8, -- открыты участки 1..unlockedZones
		vip: boolean,
		cashX2: boolean,
		records: ZoneRecord[..8],
		dailyStreak: u8, -- последний взятый день серии 0..7
		dailyNextAt: f64, -- unix-время (os.time), когда можно взять следующую награду; <= сейчас = готово
		totalRuns: u32,
	},
}

-- ===================================================================== заезд (Run)

-- C→S: начать заезд на участке (кнопка PLAY, ворота LobbyStart, AGAIN, рестарт R).
event RequestRun = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		zone: u8,
	},
}

-- S→C: заезд принят, игрок поставлен на старт. Отсчёт до goTime (workspace:GetServerTimeNow()).
event RunStart = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		runId: u16,
		zone: u8,
		startCFrame: CFrame,
		goTime: f64,
		boardId: string.utf8(..32),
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
		multiplier: f32, -- x2 Cash gamepass = 2
		total: u32,
		newRecord: boolean,
		recordKind: enum { None, Distance, Time },
	},
}

-- C→S: игрок закрыл экран итогов (RideState Results → Lobby).
event LeaveResults = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- ===================================================================== магазин (Economy)

event BuyBoard = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		id: string.utf8(..32),
	},
}

event EquipBoard = {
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

event ClaimDaily = {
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
		action: enum { BuyBoard, EquipBoard, UnlockZone, ClaimDaily, Robux, Run },
		ok: boolean,
		error: enum { NotLoaded, NoCash, Owned, NotOwned, Locked, BadId, NotReady, RobuxOnly, Busy, NoTrack }?,
		id: string.utf8(..32)?, -- доска / товар
		amount: u32?, -- потрачено / получено Cash, номер участка
	},
}

-- ===================================================================== рейтинг сервера (Leaderboard)

-- S→C: топ сервера по участку (при входе — по всем участкам, потом при каждом изменении).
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
		}[..16],
	},
}

-- ===================================================================== Studio-only

-- C→S: отладка в Studio (сервер игнорирует вне Studio). Ключи: Cash.Add, Daily.Reset, Data.Reset,
-- Robux.X2, Robux.VIP, Robux.Pack1..3, Robux.Comet, Zones.All, Boards.All.
event DevAction = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		key: string.utf8(..32),
	},
}
