-- Zap schema — единственный источник правды для сети.
-- Генерация: `zap net.zap` (rokit: `red-blox/zap@0.6.29`)

opt server_output = "src/server/net/NetServer.luau"
opt client_output = "src/client/net/NetClient.luau"

event PlayerDataSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		coins: f64,
		rebirths: u32,
		pickaxe: u32,
		backpack: u32,
	},
}

funct BuyUpgrade = {
	call: Async,
	args: (upgradeId: string.utf8),
	rets: struct {
		success: boolean,
		error: string.utf8?,
		coins: f64?,
	},
}

event Notify = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		kind: string.utf8,
		payload: string.utf8,
	},
}

-- Server → all clients: play a registered VFX preset in the world.
-- pos / from / to are world positions (studs). intensity defaults to 1 on client if 0.
event PlayVfx = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		effectId: string.utf8,
		intensity: f32,
		pos: Vector3?,
		from: Vector3?,
		to: Vector3?,
	},
}

-- combat
-- Владелец событий: coder-combat (через lead). Рука: 0 = Right, 1 = Left.
-- Время — workspace:GetServerTimeNow() (секунды, общие часы клиента и сервера).

-- Client → Server: бросок. seq — счётчик бросков клиента (по нему сервер отвечает на этот нож).
event ThrowKnife = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		seq: u16,
		origin: Vector3,
		direction: Vector3,
		clientTime: f64,
		hand: u8,
	},
}

-- Client → Server: перезарядка по R / X / кнопке. Авто-перезарядку при 0 сервер начинает сам.
event ReloadKnives = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		clientTime: f64,
	},
}

-- Server → бросившему: бросок отклонён, предсказание откатить.
event ThrowRejected = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		seq: u16,
		knives: u8,
		reloading: boolean,
	},
}

-- Server → остальным: кто-то (игрок или бот) бросил нож — нарисовать полёт и анимацию 3-го лица.
event KnifeThrown = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		shooter: Instance?,
		seq: u16,
		origin: Vector3,
		direction: Vector3,
		serverTime: f64,
		hand: u8,
		knifeId: string.utf8,
	},
}

-- Server → всем: нож остановился. victim задан — попадание в бойца, иначе воткнулся в part.
event KnifeImpact = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		shooter: Instance?,
		seq: u16,
		position: Vector3,
		normal: Vector3,
		part: Instance?,
		material: string.utf8,
		victim: Instance?,
	},
}

-- Server → всем: убийство (kill-feed, экран смерти, звук/VFX убийства).
event KnifeKill = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		killer: Instance?,
		victim: Instance?,
		killerName: string.utf8,
		victimName: string.utf8,
		knifeId: string.utf8,
		streak: u16,
		coins: u16, -- монеты убийце за это убийство (0 — убийца бот); сервер уже начислил (UI v4: полёт монет в банк)
		headshot: boolean, -- coder-hs 27.11: нож попал в часть Head серверного хитбокса (HitboxHistory)
	},
}

-- match
-- Владелец: coder-systems. Матч FFA, счёт, итоги, голосование за карту, респаун (GDD §3.4, §5, §14.6).
-- Время — workspace:GetServerTimeNow(). Ключ участника: "p<UserId>" у игрока, "b<BotId>" у бота.

type MatchPhase = enum { Playing, Results, Voting }

type ScoreEntry = struct {
	key: string.utf8,
	name: string.utf8,
	userId: f64,
	isBot: boolean,
	kills: u16,
	deaths: u16,
	streak: u16,
	place: u8,
}

type ResultEntry = struct {
	key: string.utf8,
	name: string.utf8,
	userId: f64,
	isBot: boolean,
	place: u8,
	kills: u16,
	deaths: u16,
	bestStreak: u16,
	headshots: u16, -- coder-hs2 28.11: хедшоты за матч (MatchEnd, колонка HS)
}

type MapOption = struct {
	mapId: string.utf8,
	name: string.utf8,
}

-- Server → клиенты: фаза и таймер (смена фазы, вход в игру, ответ на RequestMatchSync).
event MatchState = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		phase: MatchPhase,
		endsAt: f64,
		matchNumber: u16,
		mapId: string.utf8,
		mapName: string.utf8,
		mode: string.utf8,
	},
}

-- Server → игроку: топ для HUD (до 8 = весь состав матча, MatchConfig.TopCount; место 1 — лидер) и его собственная строка (для плитки «#7»).
event ScoreUpdate = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		top: ScoreEntry[0..8],
		you: ScoreEntry?,
		total: u8,
	},
}

-- Server → игроку: матч окончен — итоги всех участников по местам.
event MatchEnded = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		results: ResultEntry[0..16],
		winnerKey: string.utf8?,
		youKey: string.utf8,
	},
}

-- Server → клиенты: голосование за карту началось (варианты 1..3).
event MapVoteStarted = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		options: MapOption[0..3],
		endsAt: f64,
	},
}

-- Server → игроку: текущие голоса (по вариантам), его выбор и кто за что голосует (ui-vote 30.11: аватарки на
-- карточках RA). voters — в порядке подачи; key — ParticipantKey ("p<UserId>" / "b<BotId>"), userId 0 у ботов.
event MapVoteUpdate = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		counts: u8[0..3],
		yourVote: u8?,
		voters: struct {
			key: string.utf8(..24),
			name: string.utf8(..40),
			userId: f64,
			option: u8,
		}[0..32],
	},
}

-- Server → клиенты: итог голосования.
event MapVoteEnded = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		winner: u8,
		mapId: string.utf8,
		mapName: string.utf8,
	},
}

-- Client → Server: голос за вариант (1..3), можно менять до конца голосования.
event CastMapVote = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		option: u8,
	},
}

-- Server → умершему игроку: с readyAt активна кнопка RESPAWN, в autoAt (если задан) возродим сами.
event RespawnTimer = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		readyAt: f64,
		autoAt: f64?,
	},
}

-- Client → Server: кнопка RESPAWN (раньше readyAt сервер игнорирует).
event RequestRespawn = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		clientTime: f64,
	},
}

-- Client → Server: прислать текущие MatchState / ScoreUpdate / голосование (после загрузки UI).
event RequestMatchSync = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		clientTime: f64,
	},
}

-- lobby
-- Владелец: ui-lobby (этап 3 UI v4, docs/reports/ui_v4_stage3.md). Лобби — Workspace.Lobby; игрок в лобби не занимает
-- место в матче (Roster), атрибут Player/персонажа InLobby ставит только сервер (server/match/LobbyService).
-- Client → Server: play = true — PLAY (из лобби в текущий FFA-матч); false — Lobby (L) из матча в лобби.
event LobbyRequest = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		play: boolean,
	},
}

-- movement
-- Владелец: coder-systems (интеграция). Состояние паркура игрока считается на клиенте (shared/movement);
-- сервер получает его только для атрибута персонажа MoveState (3-е лицо у других, VFX/звук) и анти-чита скорости.
type MoveStateName = enum { Run, Slide, WallRun, Vault, Climb, Air }

-- Client → Server: смена MoveState своего персонажа (только по смене; сервер ограничивает частоту).
event MoveStateChanged = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		state: MoveStateName,
	},
}

-- loadout
-- Владелец: ui (экран Loadout, docs/reports/ui_loadout_v1.md). Каталог и цены — shared/config/LoadoutConfig.
-- Сервер — авторитет: проверяет владение/цену, сохраняет в ProfileStore, ставит атрибуты KnifeId / KnifeFx / KillFx.
type LoadoutKind = enum { Knife, Skin, KillFx }

-- Server → игроку: валюта, выбранное и купленное (после загрузки профиля и после каждого изменения).
event LoadoutSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		coins: f64,
		gems: f64,
		knife: string.utf8,
		skin: string.utf8,
		killFx: string.utf8,
		ownedKnives: string.utf8[0..64],
		ownedSkins: string.utf8[0..64],
		ownedKillFx: string.utf8[0..64],
	},
}

-- Client → Server: надеть купленный предмет.
event LoadoutEquip = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		kind: LoadoutKind,
		id: string.utf8,
	},
}

-- Client → Server: купить предмет за монеты или гемы (цена — LoadoutConfig, сервер проверяет).
event LoadoutBuy = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		kind: LoadoutKind,
		id: string.utf8,
		gems: boolean,
	},
}

-- Client → Server: прислать LoadoutSync (UI загрузился раньше профиля).
event LoadoutRequest = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		clientTime: f64,
	},
}

-- settings
-- Владелец: ui (UI v4 этап 4, docs/reports/ui_v4_stage4.md). Настройки игрока целиком одной JSON-строкой: форма и
-- значения по умолчанию — shared/settings/SettingsSchema; сервер прогоняет присланное через sanitize и хранит в профиле.

-- Client → Server: прислать SettingsSync (UI загрузился раньше профиля).
event SettingsRequest = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		v: u8,
	},
}

-- Server → игроку: настройки из профиля (после загрузки профиля и по SettingsRequest).
event SettingsSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		json: string.utf8,
	},
}

-- Client → Server: сохранить настройки (клиент шлёт с дебаунсом 0,6 с; сервер — лимит и sanitize).
event SettingsSave = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		json: string.utf8(..6000),
	},
}

-- economy
-- Владелец: coder (экономика, UI v4 этап 5, docs/reports/eco_stage5_backend.md). Конфиги — shared/config/EconomyConfig,
-- CasesConfig, ShopConfig. Сервер — авторитет: цены, шансы (криптостойкий RNG), владение, Robux (ProcessReceipt).
-- Время — UTC-секунды (os.time() сервера; на клиенте сравнивать с workspace:GetServerTimeNow()).
type Rarity = enum { Common, Rare, Epic, Legendary, Mythic }
type ItemRef = struct {
	kind: LoadoutKind,
	id: string.utf8,
}

-- Server → игроку: валюта, кейсы, пассы, витрина (после загрузки профиля, после каждого изменения, при смене Limited).
event EconomySync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		coins: f64,
		gems: f64,
		cases: struct {
			id: string.utf8,
			n: u16,
		}[0..16],
		dailyAt: f64,
		doubleCoins: boolean,
		vip: boolean,
		limited: string.utf8[0..6],
		limitedEnds: f64,
		featured: string.utf8[0..8],
		bought: struct {
			offer: string.utf8,
			n: u16,
		}[0..32],
		-- ui-vote 30.11: гарантия кейсов — открытий подряд без pity-редкости (профиль cases.pity), по кейсам
		pity: struct {
			id: string.utf8,
			n: u16,
		}[0..16],
	},
}

-- Client → Server: прислать EconomySync (UI загрузился раньше профиля).
event EconomyRequest = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		v: u8,
	},
}

-- Client → Server: купить кейсы в инвентарь за монеты или гемы (цена — CasesConfig).
event CaseBuy = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		caseId: string.utf8(..32),
		count: u8,
		gems: boolean,
	},
}

-- Client → Server: открыть count (1 или 3) кейсов из инвентаря.
event CaseOpen = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		caseId: string.utf8(..32),
		count: u8,
	},
}

-- Server → игроку: результат открытия (уже записан в профиль). На каждый кейс — лента рулетки tiles,
-- выигрыш на позиции win (1-based); duplicate → coins уже начислены; knifeUnlocked — нож, открытый вместе со скином.
event CaseOpened = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		caseId: string.utf8,
		results: struct {
			kind: LoadoutKind,
			id: string.utf8,
			rarity: Rarity,
			duplicate: boolean,
			coins: u32,
			knifeUnlocked: string.utf8?,
			win: u8,
			tiles: ItemRef[1..64],
		}[1..3],
	},
}

-- Client → Server: покупка за Robux (offer — ShopConfig: "gems:…", "set:…", "bundle:…", "limited:<скин>", "pass:…").
-- giftTo — UserId друга (подарок). Сервер проверяет и открывает окно оплаты Roblox.
event ShopPurchase = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		offer: string.utf8(..64),
		giftTo: f64?,
	},
}

-- Server → игроку: итог действия экономики (для тоста/звука). action: "caseBuy" | "caseOpen" | "purchase" | "gift".
-- reason при ok = false: funds | noCase | unknown | owned | soldOut | expired | notFriend | self | notConfigured | busy | failed.
event ShopResult = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		action: string.utf8,
		ok: boolean,
		reason: string.utf8?,
		offer: string.utf8?,
		giftTo: f64?,
	},
}

-- Server → получателю: подарок от друга (уже в профиле).
event GiftReceived = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		offer: string.utf8,
		fromUserId: f64,
		fromName: string.utf8,
	},
}

-- quests
-- Владелец: coder (задания и уровни, UI v4 этап 6, docs/reports/ui_v4_stage6.md). Конфиги — shared/config/QuestConfig,
-- LevelConfig; логика — shared/quests/QuestLogic; сервер — server/quests/QuestServer (авторитет: прогресс, Claim, XP).
-- Состояние одной JSON-строкой (форма — QuestServer.payload; тексты квестов клиент берёт из QuestConfig по id).

-- Client → Server: прислать QuestSync (UI загрузился раньше профиля).
event QuestRequest = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		v: u8,
	},
}

-- Client → Server: забрать награду. kind: daily | dailyBonus | weekly | weeklyBonus | monthly | monthlyBonus | playtime;
-- id — id квеста (QuestConfig), "case" для бонуса, номер вехи ("1".."6") для playtime. Сервер проверяет всё сам.
event QuestClaim = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		kind: string.utf8(..16),
		id: string.utf8(..24),
	},
}

-- Server → игроку: задания, таймеры сбросов, время в игре, уровень (после загрузки, изменений, сбросов).
event QuestSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		json: string.utf8,
	},
}

-- Server → игроку: событие для анимаций. kind: claimed (награда выдана) | levelUp (рулетка уровня, награда уже выдана)
-- | progress (квесты сдвинулись — трекер). json — данные события (см. docs/contracts.md, «Задания и уровни»).
event QuestEvent = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		kind: string.utf8(..16),
		json: string.utf8,
	},
}

-- battlepass
-- Владелец: coder (Battle Pass, UI v4 этап 7, docs/reports/ui_v4_stage7.md). Конфиг — shared/config/PassConfig,
-- логика — shared/pass/PassLogic, сервер — server/pass/PassServer (авторитет: Pass XP, тиры, Claim, выдача).
-- Покупки (пасс, тиры, подарок) — ShopPurchase с offer "bp:Premium" | "bp:Tier1" | "bp:Tier10".

-- Client → Server: прислать PassSync (UI загрузился раньше профиля / после покупки).
event PassRequest = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		v: u8,
	},
}

-- Client → Server: забрать награду тира. track: "free" | "prem". Сервер проверяет всё сам.
event PassClaim = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		tier: u8,
		track: string.utf8(..8),
	},
}

-- Server → игроку: состояние пасса JSON { season, xp, premium, free, prem, endsAt } (маски "0101…" по тирам).
event PassSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		json: string.utf8,
	},
}

-- Server → игроку: событие для анимаций. kind: claimed { tier, track, kind, id, amount, coins, duplicate }
-- | claimFailed { tier, track, reason } | xp { amount, reason, tiersUp, xp }.
event PassEvent = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		kind: string.utf8(..16),
		json: string.utf8,
	},
}

-- ===================== Ranked (UI v4 этап 8) =====================
-- Владелец: coder «ranked» (docs/reports/ui_v4_stage8.md). Конфиг — shared/config/RankedConfig, логика —
-- shared/ranked/RankedLogic, сервер — server/ranked/RankedServer (+ server/match/MatchMode: очередь и режим матча).

-- Client → Server: action = sync | board | queue | cancel | claim (arg "free:3" / "pass:3") | quest (arg — id квеста).
-- Сервер проверяет всё сам. Покупка Ranked Pass — обычный ShopPurchase с offer "rp:<сезон>".
event RankedRequest = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		action: string.utf8(..16),
		arg: string.utf8(..32),
	},
}

-- Server → Client: всё состояние окна (форма — RankedServer.sync).
event RankedSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		json: string.utf8,
	},
}

-- Server → Client: топ-100 (кеш RankedBoard: entries { userId, name, elo }, updatedAt, source).
event RankedBoard = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		json: string.utf8,
	},
}

-- Server → Client: match (итог: delta, before, after, rankUp…) | claimed | questClaimed | claimFail | denied | started | moved.
event RankedEvent = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		kind: string.utf8(..16),
		json: string.utf8,
	},
}

-- ===================== Лидерборды лобби (coder-lb 30.11) =====================
-- Владелец: coder-lb (docs/reports/lobby_lb_v1.md). Конфиг — shared/config/LeaderboardConfig,
-- сервер — server/lobbyhub/LeaderboardServer, клиент — client/lobby/LeaderboardBoards.

-- Client → Server: прислать таблицы (вход в лобби). Лимит LeaderboardConfig.RequestRate.
event LeaderboardRequest = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		v: u8,
	},
}

-- Server → Client: все таблицы { updatedAt, boards = { [id] = { source, entries = { {u, n, v} } } } } (топ-10).
event LeaderboardSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		json: string.utf8,
	},
}

-- free skin
-- Владелец: ui-freeskin 01.12 (окно FREE EPIC SKIN, docs/reports/ui_freeskin.md). Сервер: server/freeskin/FreeSkinServer.
-- Итог — ShopResult action "freeSkin" (reason: group | claimed | busy | failed); получено — атрибут Player BA_FreeSkin.

-- Client → Server: забрать бесплатный скин (шаги пройдены на клиенте; сервер перепроверяет группу и флаг профиля).
event FreeSkinClaim = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		v: u8,
	},
}
