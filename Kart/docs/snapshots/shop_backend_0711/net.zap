-- Zap schema — единственный источник правды для сети Kart.
-- Генерация: `zap net.zap` (rokit: `red-blox/zap@0.6.29`). Сгенерированные NetServer/NetClient руками не править.
-- Направление: from: Server = S→C, from: Client = C→S. Unreliable — только косметика, потеря пакета не ломает игру.
-- Имена игроков/картов — kart.Name (UserId строкой или имя бота), как раньше в Remotes.

opt server_output = "src/server/net/NetServer.luau"
opt client_output = "src/client/net/NetClient.luau"

-- ===================================================================== профиль игрока

-- Server → client: снимок сохранённых данных (PlayerData). Шлётся после загрузки профиля и после каждого изменения.
event PlayerDataSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		coins: u32,
		vip: boolean,
		equippedKart: string.utf8(..64), -- "" = KartConfig.DefaultCar
		ownedKarts: string.utf8(..64)[..64],
		ownedKillFx: string.utf8(..64)[..64], -- includes KillFxConfig.Default (always owned)
		ownedCards: string.utf8(..32)[..64], -- skill cards owned; includes CardConfig.DefaultDeck (starter, always owned)
		deck: string.utf8(..32)[..8], -- match deck (CardConfig.ParseDeck of Data.Deck, never empty), slot order
		equippedKillFx: string.utf8(..64), -- KillFxConfig id ("" never sent: falls back to KillFxConfig.Default)
		kills: u32,
		matches: u32,
	},
}

-- Client → server: inventory EQUIP (KartInventory). The server checks ownership, writes PlayerData, sets Player
-- attributes (SelectedCar / Deck / KillFx) and answers with PlayerDataSync. Not owned / unknown id = ignored.
-- Skill: slot 1..DeckSize = put the card into that slot (swap if it is already in the deck); no slot = append,
-- a full deck drops the oldest slot (1). Already in the deck without slot = no-op.
event Equip = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		kind: enum { Kart, Skill, KillFx },
		id: string.utf8(..64),
		slot: u8(1..8)?,
	},
}

-- ===================================================================== карт (KartService ↔ KartClient)

-- Client → server: состояние дрифта своего карта (смена уровня, не каждый кадр). Ставит атрибуты карта.
event KartState = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		drifting: boolean,
		level: u8(..3),
		boosting: boolean,
	},
}

-- Client → server: косметические события своего карта (удар о стену, толчок, приземление).
event KartFx = {
	from: Client,
	type: Unreliable,
	call: ManyAsync,
	data: struct {
		kind: enum { Land, WallHit, Bump },
		pos: Vector3?,
		normal: Vector3?,
		impact: f32?,
	},
}

-- Client → server: свой карт упал из мира (RoundService засчитывает KO), поэтому Reliable.
event KartFell = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- Server → clients: события чужих картов (игроки и боты) — эффекты и звук. Владельцу не шлётся.
event KartFxOut = {
	from: Server,
	type: Unreliable,
	call: ManyAsync,
	data: struct {
		kart: Instance.Model?,
		kind: enum { Land, WallHit, Bump, Fell },
		pos: Vector3?,
		normal: Vector3?,
		impact: f32?,
	},
}

-- Server → driver: команда своему карту (симулирует клиент).
event KartCommand = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		cmd: enum { SpinOut, ResetTo },
		seconds: f32?,
		cframe: CFrame?,
	},
}

-- ===================================================================== бой (ItemService / RoundService)

-- Client → server: выстрел картой. target — машина из рамки прицела (сервер перепроверяет, не доверяет).
event UseItem = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		action: enum { Forward, StartBoost },
		target: Instance.Model?,
	},
}

-- Server → owner: рулетка остановится на этой карте.
event ItemRoll = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: string.utf8(..32),
}

-- Server → owner: толчок карточкой (CombatMotion.Apply на клиенте). Сейчас все виды выключены (Motion.Enabled).
event Knock = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		kind: enum { Launch, Pull, Slow },
		height: f32?,
		side: Vector3?,
		target: Instance?,
		targetPos: Vector3?,
		time: f32?,
		speed: f32?,
		mul: f32?,
	},
}

-- Server → all: попадание (урон / щит / KO). Reliable: out = KO, по нему экран смерти и подсчёт.
event Hit = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		victim: string.utf8(..64),
		attacker: string.utf8(..64)?,
		card: string.utf8(..32),
		amount: u16,
		pos: Vector3,
		out: boolean,
		shield: boolean,
	},
}

-- Server → all: строка килфида. KO: killer?/victim/card; новый король: boss; системный текст: только text.
event Feed = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		text: string.utf8(..200),
		killer: string.utf8(..64)?,
		victim: string.utf8(..64)?,
		card: string.utf8(..32)?,
		boss: string.utf8(..64)?,
	},
}

-- Server → all: фаза раунда. Count — секунда обратного отсчёта (count). Lobby (flow 07.11): ожидание/голосование,
-- endsAt = серверное время старта следующего матча.
event RoundState = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		phase: enum { Intro, Countdown, Count, Play, Podium, Lobby },
		time: f32?, -- Intro / Podium: длительность, с
		from: u8?, -- Countdown: с какого числа
		count: u8?, -- Count: текущее число
		goTime: f64?, -- Play: серверное время старта
		endsAt: f64?, -- Play: серверное время конца; Lobby: серверное время старта матча
		top: struct {
			kart: string.utf8(..64),
			name: string.utf8(..64),
			kills: u16,
			coins: u32,
			car: string.utf8(..64)?,
		}[..3]?, -- Podium: топ-3
		kart: string.utf8(..64)?, -- Podium: победитель (kart.Name)
		name: string.utf8(..64)?, -- Podium: имя победителя
	},
}

-- ===================================================================== лобби / очередь / голосование (flow 07.11)

-- Client → server: кнопка PLAY в лобби — встать в очередь на следующий матч (Player-атрибут Queued = true).
-- Сервер игнорирует, если игрок уже в матче.
event JoinMatch = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- Client → server: выйти из очереди (повторное нажатие PLAY). Queued = false.
event LeaveQueue = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- Client → server: голос за карту в фазе Lobby, option = 1..3 (ReplicatedStorage.MapVote.Option<N>).
-- Повторный голос переносит его. Вне Lobby — игнор.
event VoteMap = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: u8(1..3),
}

-- Client → server: экран смерти, кнопка RESPAWN (сервер проверяет RespawnAt).
event RespawnRequest = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- Client → server: Studio-тест REVENGE без покупки (сервер слушает только в Studio и пока ProductId = 0).
event RevengeTest = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
}

-- ===================================================================== DevMenu (Studio)

-- Client → server: колода из DevMenu (4 id карт). Сервер слушает только в Studio.
event SetDeck = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: string.utf8(..32)[..8],
}

-- Client → server: машина из DevMenu (ключ KartConfig.Cars) → атрибут SelectedCar. Только Studio.
event SetCar = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: string.utf8(..64),
}

-- ===================================================================== VFX (Shared.Fx)

-- Server → all: вызов Fx.<name>(a1..an) на клиентах. meta — снимок носителей FxStream; name "__gone" = носитель
-- удалён (a1 = FxId). Аргументы любые (Instance, Vector3, числа, таблицы), поэтому unknown; n — число аргументов.
event FxRelay = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		name: string.utf8(..48),
		meta: unknown,
		n: u8(..6),
		a1: unknown,
		a2: unknown,
		a3: unknown,
		a4: unknown,
		a5: unknown,
		a6: unknown,
	},
}

-- То же для частых косметических вызовов без носителей (Fx.FAST_RELAY: попадания, очереди пулемёта, цифры урона).
event FxRelayFast = {
	from: Server,
	type: Unreliable,
	call: ManyAsync,
	data: struct {
		name: string.utf8(..48),
		n: u8(..6),
		a1: unknown,
		a2: unknown,
		a3: unknown,
		a4: unknown,
		a5: unknown,
		a6: unknown,
	},
}
