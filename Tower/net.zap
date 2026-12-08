-- Zap schema — the single source of truth for networking (GDD 13.3).
-- Generate: `zap net.zap` (rokit: `red-blox/zap@0.6.29`)

opt server_output = "src/server/net/NetServer.luau"
opt client_output = "src/client/net/NetClient.luau"

type Result = struct {
	success: boolean,
	error: string.utf8(0..64)?,
}

type FighterView = struct {
	uid: u32,
	fighterId: string.utf8(0..32),
	floor: u8,
	mutation: string.utf8(0..16),
	power: f64,
	pedestal: u8,
	inTeam: boolean,
}

-- Full profile projection. Sent on load and after any change except income ticks.
event PlayerDataSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		coins: f64,
		incomePerSec: f64,
		trainingLevel: u16,
		trainCost: f64,
		highestFloor: u8,
		maxFloor: u8,
		teamPower: f64,
		teamSlots: u8,
		pedestalCount: u8,
		pedestalCost: f64,
		onboardingStep: u8,
		fighters: FighterView[0..60],
	},
}

-- Dojo income tick: coins only, so the 1 s tick stays small.
event CoinsSync = {
	from: Server,
	type: Unreliable,
	call: ManyAsync,
	data: struct {
		coins: f64,
		gained: f64,
	},
}

funct PickStarter = {
	call: Async,
	args: (fighterId: string.utf8(0..32)),
	rets: Result,
}

-- floor 0 = the player's dojo.
funct UseElevator = {
	call: Async,
	args: (floor: u8),
	rets: Result,
}

funct ChallengeFloor = {
	call: Async,
	args: (floor: u8),
	rets: Result,
}

-- Server → fighter: the fight is fixed; the client stages it. readyAt is seconds from start.
event FightStart = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		fightId: u32,
		floor: u8,
		guardianId: string.utf8(0..32),
		requirement: f64,
		teamPower: f64,
		duration: f32,
		ults: struct {
			uid: u32,
			fighterId: string.utf8(0..32),
			readyAt: f32,
		}[0..5],
	},
}

-- The server judges the press on its own clock (GDD 13.2). grade: perfect / good, nil = ignored.
funct UltPress = {
	call: Async,
	args: (fightId: u32, slot: u8),
	rets: struct {
		grade: string.utf8(0..16)?,
	},
}

event FightResult = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		fightId: u32,
		floor: u8,
		win: boolean,
		percent: f32,
		coins: f64,
		firstClear: boolean,
		newSlot: boolean,
		recruit: struct {
			uid: u32,
			fighterId: string.utf8(0..32),
			mutation: string.utf8(0..16),
			power: f64,
			released: boolean,
		}?,
		hint: string.utf8(0..64)?,
	},
}

funct Train = {
	call: Async,
	args: (source: u8),
	rets: Result,
}

-- Empty slot: place the strongest unplaced fighter. Occupied slot: take the fighter off.
funct PlaceFighter = {
	call: Async,
	args: (slot: u8),
	rets: Result,
}

funct BuyPedestal = {
	call: Async,
	args: (slot: u8),
	rets: Result,
}

event Notify = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		kind: string.utf8(0..32),
		payload: string.utf8(0..128),
	},
}

-- Server → all clients: play a registered VFX preset in the world.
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
