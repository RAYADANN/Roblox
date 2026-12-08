-- Zap schema — единственный источник правды для сети (AnimeDuels).
-- Генерация: `zap net.zap` (red-blox/zap@0.6.29). Владелец файла: coder-systems (правки — через lead).
-- Принцип: клиент шлёт НАМЕРЕНИЕ, сервер решает (GDD §5).

opt server_output = "src/server/net/NetServer.luau"
opt client_output = "src/client/net/NetClient.luau"

-- ===== Бой: клиент → сервер =====

-- Выстрел / удар / бросок. seq растёт на клиенте (анти-повтор). t = workspace:GetServerTimeNow() на клиенте.
event CombatInput = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		seq: u16,
		action: enum { Shoot, Slash, Throw, Swap },
		origin: Vector3,
		dir: Vector3,
		charge: f32,
		t: f64,
	},
}

-- Техника (Shadow Step / Ink Veil / Wind Leap ...). id — из TechniqueConfig.
event TechniqueInput = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		seq: u16,
		id: string.utf8,
		origin: Vector3,
		dir: Vector3,
		t: f64,
	},
}

-- ===== Бой: сервер → клиенты матча (подтверждённые события для VFX/звука/kill-feed) =====
-- Shot: from=ствол, to=точка попадания. Slash: from=позиция, to=конец взмаха.
-- ThrowStart: from=старт, to=старт+направление (единичный вектор), data=скорость studs/s.
-- ThrowHit: to=точка (стена/цель). ThrowReturn: клинок вернулся actor-у.
-- Deflect: actor=отбивший, target=стрелок, from=отбивший, to=конец рикошета.
-- Clash: actor=отбивший, target=бросивший, to=точка. Kill: actor=убийца (nil = мир), target=убитый, data=причина (Shot/Slash/Throw/Ricochet/Void).
-- Technique: actor=кастер, data="<Id>:Cast" | "<Id>:Hit" | "<Id>:End"; target — задетый (InkVeil:Hit).
-- Rejected: только actor-у, data=причина (откат предсказания «not registered»).
event CombatEvent = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		kind: enum { Shot, Slash, ThrowStart, ThrowHit, ThrowReturn, Deflect, Clash, Kill, Technique, Rejected },
		actor: Instance.Player?,
		target: Instance.Player?,
		-- Модели персонажей (у ботов нет Player — используйте actorModel/targetModel).
		actorModel: Instance.Model?,
		targetModel: Instance.Model?,
		from: Vector3?,
		to: Vector3?,
		skin: string.utf8?,
		data: string.utf8?,
	},
}

-- ===== Матч =====
-- Состояние матча для конкретного игрока.
event MatchState = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		state: enum { Lobby, Queued, Countdown, Round, Dead, RoundEnd, Results },
		mode: string.utf8?,
		team: string.utf8?,
		scoreA: u8,
		scoreB: u8,
		round: u8,
		aliveA: u8,
		aliveB: u8,
		endsAt: f64,
		arena: string.utf8?,
		result: string.utf8?,
	},
}

-- Действия игрока вне боя.
event MatchAction = {
	from: Client,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		action: enum { LeavePad, PlayAgain, ToLobby, AcceptBot },
	},
}

-- ===== Профиль / мета =====
event ProfileSync = {
	from: Server,
	type: Reliable,
	call: ManyAsync,
	data: struct {
		gems: f64,
		level: u16,
		xp: f64,
		vip: boolean,
		json: string.utf8,
	},
}

funct BuyTechnique = {
	call: Async,
	args: (id: string.utf8),
	rets: struct { success: boolean, error: string.utf8? },
}

funct EquipItem = {
	call: Async,
	args: (slot: string.utf8, id: string.utf8),
	rets: struct { success: boolean, error: string.utf8? },
}

funct OpenCase = {
	call: Async,
	args: (caseId: string.utf8),
	rets: struct { success: boolean, itemId: string.utf8?, error: string.utf8? },
}

-- ===== Общее (из starter) =====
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
