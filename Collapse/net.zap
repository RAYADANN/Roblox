-- Zap schema — Collapse network.
-- Generate: `zap net.zap`

opt server_output = "src/server/net/NetServer.luau"
opt client_output = "src/client/net/NetClient.luau"

-- Server → all clients: collapse chase began.
event CollapseStarted = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		zoneIndex: u8,
		amplitude: f32,
		duration: f32,
		roughness: f32,
		fade: f32,
		thiefUserId: f64,
	},
}

-- Server → all clients: a tile/chunk dropped (throttled).
event CollapseDrop = {
	from: Server,
	type: Unreliable,
	call: ManyAsync,
	data: struct {
		position: Vector3,
		zoneIndex: u8,
		shake: boolean,
	},
}

-- Server → all clients: cascade finished (before arena reset).
event CollapseEnded = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		zoneIndex: u8,
	},
}

-- Client → server: Studio debug — force-restore listed zones (R key).
event DebugRestoreZones = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		-- unused pad; server always restores zones 1–2 in Studio
		_pad: u8,
	},
}

-- Client → server: Studio debug — grant coins (Q key → $1B).
event DebugGrantCoins = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		amount: f64,
	},
}

-- Client → server: plant carried egg on EggPlace at hit position.
event PlaceEgg = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		position: Vector3,
	},
}

-- Server → owner: egg opened, play hatch reveal.
event EggHatchReveal = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		heroName: string.utf8,
		displayName: string.utf8,
		zoneIndex: u8,
		groupIndex: u8,
		rarity: string.utf8,
		mutation: string.utf8,
	},
}

-- Client → server: one treadmill training tick (Steal-an-Egg style Speed Power).
event TreadmillTrain = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		factor: u16,
	},
}

-- Server → owner: Speed Power + derived WalkSpeed sync.
event SpeedSync = {
	from: Server,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		speedPower: f64,
		walkSpeed: f32,
		--- Power granted this tick (0 = sync only, no popup).
		gain: f64,
	},
}

-- Server → owner: economy / upgrades HUD projection.
event HudSync = {
	from: Server,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		coins: f64,
		rebirths: u32,
		base: u16,
		pad: u16,
		padTier: u16,
		luck: u16,
		cash: u16,
		time: u16,
		speed: u16,
		handUid: string.utf8,
		offersJson: string.utf8,
		slotsJson: string.utf8,
		inventoryJson: string.utf8,
		sellBoxCoins: f64,
		sellBoxDeposits: u16,
		sellCratesJson: string.utf8,
		indexFoundJson: string.utf8,
		rewardTrackStartedAt: f64,
		rewardClaimedJson: string.utf8,
		tutorialCompleted: boolean,
		boostOfferEndsAt: f64,
		ownsMoneyX2: boolean,
		ownsGrowX2: boolean,
		ownsSpeedDouble: boolean,
		pendingOfflineCoins: f64,
		treadmillLevel: u8,
		penLevel: u8,
		speedPower: f64,
		penIncomePerSec: f64,
	},
}

-- Client → server: buy one upgrade level with coins.
funct BuyUpgrade = {
	call: Async,
	args: string.utf8,
	rets: struct {
		ok: boolean,
		err: string.utf8,
		coins: f64,
	},
}

-- Client → server: buy next treadmill tier with coins.
funct BuyTreadmill = {
	call: Async,
	args: u8,
	rets: struct {
		ok: boolean,
		err: string.utf8,
		coins: f64,
		treadmillLevel: u8,
	},
}

-- Client → server: buy next pen slot with coins.
funct BuyPenSlot = {
	call: Async,
	args: u8,
	rets: struct {
		ok: boolean,
		err: string.utf8,
		coins: f64,
		penLevel: u8,
	},
}

-- Client → server: claim one timed reward slot id.
funct ClaimTimedReward = {
	call: Async,
	args: string.utf8,
	rets: struct {
		ok: boolean,
		err: string.utf8,
		coins: f64,
		coinsGranted: f64,
		speedPower: f64,
	},
}

-- Client → server: claim pending offline coins (base amount, not doubled).
funct ClaimOffline = {
	call: Async,
	args: u8,
	rets: struct {
		ok: boolean,
		err: string.utf8,
		coins: f64,
		claimed: f64,
	},
}

-- Client → server: move pen hero → backpack bag (Roblox Tool).
funct UnequipPenHero = {
	call: Async,
	args: string.utf8,
	rets: struct {
		ok: boolean,
		err: string.utf8,
	},
}

-- Client → server: place backpack hero onto EggPlace if pen has space.
funct EquipPenHero = {
	call: Async,
	args: string.utf8,
	rets: struct {
		ok: boolean,
		err: string.utf8,
	},
}

-- Server → owner: toast / confetti / FX cues (Robux purchase celebrate, etc.).
event Notify = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		kind: string.utf8,
		payload: string.utf8,
	},
}

-- Server → all clients: shared Zones refresh countdown (+ lock flag during gate).
event ZoneRefreshSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		endsAt: f64,
		locked: boolean,
	},
}

-- Client → server: first-time steal tutorial finished (Tap! at EggPlace).
event CompleteTutorial = {
	from: Client,
	type: Reliable,
	call: SingleAsync,
	data: struct {
		_pad: u8,
	},
}

-- Client → server: prefetch StreamingEnabled foci along the player's zones.
funct WarmZones = {
	call: Async,
	args: u8,
	rets: struct {
		ok: boolean,
		warmed: u8,
	},
}
