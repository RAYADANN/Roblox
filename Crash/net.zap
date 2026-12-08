-- Zap schema — единственный источник правды для сети «Падение к ядру».
-- Генерация: `zap net.zap`. Клиенту не доверяем: всё, что приходит с клиента, сервер проверяет.

opt server_output = "src/server/net/NetServer.luau"
opt client_output = "src/client/net/NetClient.luau"

type Rarity = enum { Common, Uncommon, Rare, Epic, Legendary, Mythic, Exclusive, Secret }
type Mutation = enum { None, Gold, Neon, Rainbow }
type TimingResult = enum { Perfect, Good, Miss }
type StopReason = enum { Slow, Stuck, Timeout, Catch, Gate }
-- v3: 7 кейсов (contracts §21, §26). Имя типа CaseTier оставлено, значения — CaseId.
type CaseTier = enum { JunkCrate, Toolbox, GarageVault, NitroEngine, CrystalCore, DragonEgg, GoldenTrophy }

type OwnedVehicle = struct {
	uid: string.utf8,
	vehicleId: string.utf8,
	displayName: string.utf8,
	displayNameEn: string.utf8,
	rarity: Rarity,
	mutation: Mutation,
	level: u8,
	maxLevel: u8,
	speed: f32,
	sellPrice: f64,
	upgradeCost: f64?,
	-- v3 (GDD-core-v3 §5): кейс, профиль, статы, доход, ранг ворот, способность (этап 2)
	caseId: CaseTier,
	profile: string.utf8,
	weight: u8,
	bounce: u8,
	parts: u8,
	partCount: u8,
	incomePerSec: f64,
	gateRank: u8,
	reachZone: u8,
	sellable: boolean,
	abilityId: string.utf8?,
}

type SlotContent = struct {
	kind: enum { Empty, Vehicle, Case },
	uid: string.utf8?,
	caseId: string.utf8?,
	tier: CaseTier?,
	readyAt: f64?,
	speedUpCost: f64?,
	-- 01.11: место ещё не куплено (между купленными и VIP-местами 13–14)
	locked: boolean?,
}

-- Сервер → клиент: снимок экономики/коллекции (сейчас заглушки, наполнит задача экономики).
event StateSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		coins: f64,
		slots: SlotContent[],
		slotPrice: f64,
		caseQueue: u8,
		vehicles: OwnedVehicle[],
		selectedUid: string.utf8?,
		bestDepth: f32,
		maxSlots: u8,
		luckUntil: f64,
		unlockedZones: u8[],
		runsCompleted: u32,
		caseInventory: struct { tier: CaseTier }[],
		-- v3: касса и доход гаража (касса(t) = cashRegister + incomePerSec × (t − registerAt), t — os.time сервера)
		cashRegister: f64,
		registerAt: f64,
		incomePerSec: f64,
		-- v3: перерождение, Index, LUCKY
		rebirths: u8,
		rebirthCost: f64?,
		rebirthZoneReached: boolean,
		drill: u8,
		rebirthMult: f64,
		indexMult: f64,
		moneyMult: f64,
		indexCount: u8,
		indexSets: u8,
		discovered: string.utf8[],
		luckyCounters: struct { caseId: CaseTier, count: u16 }[],
		casesBought: u32,
		-- 01.11: кости за всю жизнь; ранги ворот, в которые игрок уже упирался
		bonesTotal: u32,
		seenGateBlock: u8[],
		-- 01.11: места VIP-пристройки (пасс +2 Garage Slots): 0 или 2
		bonusSlots: u8,
	},
}


-- Сервер → клиент: машина заспавнена, игрок сидит — начинать разгон.
event RunStart = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		runId: u32,
		laneIndex: u8,
		vehicleName: string.utf8,
		rarity: Rarity,
		carSpeed: f32,
		driveTime: f32,
		firstRun: boolean,
		-- v3: ворота (GDD-core-v3 §4.1). Зоны с номером > reachZone заперты для этого захода.
		gateRank: u8,
		reachZone: u8,
		moneyMult: f64, -- перерождение × Index (для показа сумм у тела; деньги считает сервер)
		vehicleId: string.utf8,
	},
}

-- Клиент → сервер: машина реально тронулась (опорная точка часов сервера для тайминга).
event DriveBegin = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: u32,
}

-- Клиент → сервер: нажатие тайминга, pos — позиция бегунка 0..1 по часам клиента.
event TimingPress = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct { runId: u32, pos: f32 },
}

-- Клиент → сервер: удар о барьер, тело вылетело.
event Launch = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: u32,
}

-- Клиент → сервер: тело остановилось.
event RunFinish = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		runId: u32,
		depth: f32,
		flightTime: f32,
		reason: StopReason,
		bones: u16,
		bestCombo: u16,
		hits: u16,
	},
}

-- Сервер → клиент: проверенный итог захода.
event RunResult = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		runId: u32,
		depth: f32,
		isRecord: boolean,
		bestCombo: u16,
		bones: u16,
		coins: f64,
		timing: TimingResult,
		launchSpeed: f32,
		luckPotion: boolean,
		boneCoins: f64,
		carCoins: f64,
		boneList: struct { bone: string.utf8, count: u8 }[],
		carParts: u8,
		crits: u16,
		-- v3: зона остановки (по серверу), ворота, от которых отскочило тело, и какая редкость нужна
		zoneIndex: u8,
		reachZone: u8,
		blockedGate: u8?,
		needRarity: Rarity?,
		-- 01.11: первый упор в эти ворота (экран во весь рост), дальше — компактная полоса
		firstBlockAtGate: boolean,
		moneyMult: f64,
	},
}

-- Сервер → клиент: заход отменён (таймаут, смерть, выход машины из строя).
event RunAborted = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct { runId: u32, reason: string.utf8 },
}

-- Клиент → сервер: закрыть итоги, вернуться в гараж.
event CloseResults = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: u32,
}

event SelectVehicle = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: string.utf8,
}

-- Действия экономики. action: "upgrade" | "openCase" | "speedUp" | "skipRobux" | "buySlot"
-- | v3: "collectCash" | "rebirth"
-- | "storeVehicle" (slot) | "placeVehicle" (uid) | "placeCase" (slot = номер в инвентаре кейсов)
-- | только Studio: "devGrantAll" | "devCoins"
event EconomyAction = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct { action: string.utf8, uid: string.utf8?, slot: u8? },
}

-- v3 (contracts §25): всё для катсцены «Crash-test» и LUCKY bar.
event CaseOpened = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		uid: string.utf8,
		slot: u8,
		vehicleId: string.utf8,
		rarity: Rarity,
		caseTier: CaseTier,
		mutation: Mutation,
		isNew: boolean,
		ownedCount: u16,
		chanceOneIn: f64,
		upgraded: boolean,
		luckyTriggered: boolean,
		luckyProgress: u16,
		luckyN: u16,
	},
}

-- v3 (contracts §25): объявление на весь сервер — Legendary и выше или Rainbow.
event RarePull = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		userId: f64,
		playerName: string.utf8,
		vehicleId: string.utf8,
		displayName: string.utf8,
		rarity: Rarity,
		mutation: Mutation,
		caseTier: CaseTier,
		chanceOneIn: f64,
	},
}

-- v3 (contracts §25): «самый редкий выпад на сервере» — рекорд (по chanceOneIn), всем при смене и новому игроку.
event RarestPull = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		userId: f64,
		playerName: string.utf8,
		vehicleId: string.utf8,
		displayName: string.utf8,
		rarity: Rarity,
		mutation: Mutation,
		caseTier: CaseTier,
		chanceOneIn: f64,
		at: f64,
	},
}

event ZoneUnlocked = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct { zoneIndex: u8, zoneName: string.utf8, zoneNameEn: string.utf8, reward: f64 },
}

-- Сервер → клиент: короткое сообщение игроку (ошибка действия, «недоступно» и т. п.).
event Notice = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct { kind: string.utf8, key: string.utf8, value: f64? },
}

-- Ядро 2а (contracts §12): машина и игрок разделились (SeparationZone) — сервер включает рэгдолл для всех.
event Separate = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: u32,
}

-- Клиент → сервер: сломана кость (по месту удара). Деньги считает и проверяет сервер.
event BoneBroken = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct { runId: u32, bone: string.utf8, impact: f32 },
}

-- Клиент → сервер: способность машины использована (GDD-core-v3 §6). Сервер проверяет правила (машина, число
-- использований, время, условие) по AbilityLogic; ложная заявка обрезает итог глубиной тела на момент заявки.
event AbilityUse = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct { runId: u32, ability: string.utf8 },
}

-- Клиент → сервер: от машины оторвалась деталь Debris_* (сервер рвёт сварку для всех и платит).
event CarPartBroken = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct { runId: u32, part: string.utf8 },
}

-- Клиент → сервер: купить кейс (v3: CaseId) за монеты; Golden Trophy — Robux (заглушка: «недоступно»).
event BuyCase = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: CaseTier,
}

-- Клиент → сервер: продать машину за монеты (не последнюю и не выбранную).
event SellVehicle = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: string.utf8,
}

-- Клиент → сервер: купить машину еженедельного магазина (заглушка: ответ «недоступно»).
event BuyWeekly = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: u8,
}

-- ─── Монетизация (01.11, docs/monetization-v1.md, contracts §29) ─────────────────────────────────
-- Награда для показа (Daily, подарки, группа). kind: Cash | X2Cash | OwnCase | OpenNow | GoldenTrophy | Cosmetic
type RewardView = struct {
	kind: string.utf8,
	amount: f64, -- Cash: деньги (уже × N); GoldenTrophy: штук; иначе 0
	minutes: u16, -- X2Cash / OpenNow
	id: string.utf8?, -- Cosmetic: id; OwnCase: CaseId
}

-- Сервер → клиент: всё про покупки и награды игрока (отдельно от StateSync, шлётся при изменениях).
event ShopSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		passes: string.utf8[], -- ключи купленных геймпассов (Pass2xCash…)
		cosmetics: string.utf8[], -- косметика во владении
		equipped: struct { category: string.utf8, id: string.utf8 }[], -- id "" — ничего
		x2EndsAt: f64, -- личный x2 Cash: время сервера конца (0 — нет)
		serverX2EndsAt: f64, -- серверный x2 Cash (0 — нет)
		serverX2By: string.utf8,
		permanentMult: f64, -- пасс 2x × VIP
		boostMult: f64, -- всё сейчас: пасс × VIP × личный × серверный
		nextGateCase: CaseTier,
		nextGateCash: f64, -- N
		cashPacks: struct { key: string.utf8, amount: f64 }[],
		packs: struct { key: string.utf8, endsAt: f64 }[], -- паки «раз в жизни»: endsAt 0 — недоступен
		openNowCredits: struct { minutes: u8, count: u16 }[],
		vipFreeOpenNow: boolean,
		daily: struct {
			day: u8,
			streak: u8,
			claimable: boolean,
			firstCycle: boolean,
			nextResetAt: f64,
			days: struct { rewards: RewardView[] }[], -- 7 дней с наградами этого цикла
		},
		gifts: struct {
			seconds: f64, -- минуты игры за сегодня на момент at (живое = seconds + (сейчас − at))
			at: f64,
			resetAt: f64,
			claimed: boolean[],
			list: struct { minutes: u16, reward: RewardView }[],
		},
		group: struct { groupId: f64, claimed: boolean, rewards: RewardView[] },
		settings: struct { key: string.utf8, num: f64?, text: string.utf8?, flag: boolean? }[],
	},
}

-- Клиент → сервер: действия магазина и наград.
-- action: "buy" (id = ключ товара/пасса/косметики) | "openNow" (num = место) | "claimDaily" | "claimGift" (num = 1..8)
-- | "claimGroup" | "equip" (id = косметика) | "unequip" (text = категория) | "setting" (id = ключ, num/text/flag)
-- | "restorePurchases" | только Studio: "devGrant" (id; text = PurchaseId для повтора), "devResetShop"
event ShopAction = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct { action: string.utf8, id: string.utf8?, num: f64?, text: string.utf8?, flag: boolean? },
}

-- Сервер → клиент: покупка/награда выдана (для праздничного окна). source: Purchase | Daily | Gift | Group
event PurchaseGranted = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct { key: string.utf8, source: string.utf8, rewards: RewardView[] },
}

-- Сервер → все: кто-то купил серверный x2 Cash (объявление + золотое небо).
event ServerBoost = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct { userId: f64, playerName: string.utf8, minutes: u16, endsAt: f64 },
}
