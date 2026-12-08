--!strict
-- Сервер боя: авторитет бросков, перезарядки, попаданий и убийств.
-- Публичный API для ботов и матча — функции CombatServer.* и сигналы ниже (docs/contracts.md).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local KnifeBallistics = require(ReplicatedStorage.shared.combat.KnifeBallistics)
local KnifeMagazine = require(ReplicatedStorage.shared.combat.KnifeMagazine)
local CombatTypes = require(ReplicatedStorage.shared.combat.CombatTypes)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local HitRegLog = require(ReplicatedStorage.shared.combat.HitRegLog)
local Signal = require(ReplicatedStorage.Packages.Signal)
local ActorRegistry = require(script.Parent.ActorRegistry)
local ProjectileSim = require(script.Parent.ProjectileSim)
local CombatStats = require(script.Parent.CombatStats)
local KillResolver = require(script.Parent.KillResolver)
local CombatNet = require(script.Parent.CombatNet)

type Actor = ActorRegistry.Actor

local CombatServer = {}

local MAG_PARAMS: KnifeMagazine.Params = {
	capacity = CombatConfig.MagazineSize,
	throwInterval = CombatConfig.ThrowInterval,
	reloadTime = CombatConfig.ReloadTime,
}

-- Сигналы (сервер). actor — модель бойца (персонаж игрока или бот).
CombatServer.Thrown = Signal.new()
CombatServer.Hit = Signal.new() -- attacker, victim, part, position
CombatServer.Kill = Signal.new() -- killer, victim, coins (награда убийце-игроку, MatchConfig.KillCoins; 0 — бот), headshot (coder-hs)
CombatServer.Stuck = Signal.new() -- part, material, pos, normal
CombatServer.ReloadStart = Signal.new()
CombatServer.ReloadEnd = Signal.new()

-- Можно ли сейчас убить victim (спавн-защита и т.п.). Матч может подменить через setDamageFilter.
local damageFilter: (victim: Model, attacker: Model) -> boolean = function(victim)
	if victim:GetAttribute(CombatConfig.InvulnerableAttribute) == true then
		return false
	end
	return victim:FindFirstChildOfClass("ForceField") == nil
end

local function now(): number
	return workspace:GetServerTimeNow()
end

local function publishAmmo(actor: Actor)
	local holder: Instance = actor.player or actor.model
	holder:SetAttribute("Knives", actor.magazine.knives)
	holder:SetAttribute("Reloading", actor.magazine.reloading)
end

local function startReload(actor: Actor, t: number): boolean
	if not KnifeMagazine.startReload(actor.magazine, t, MAG_PARAMS) then
		return false
	end
	publishAmmo(actor)
	CombatServer.ReloadStart:Fire(actor.model)
	return true
end

local function finishReload(actor: Actor)
	publishAmmo(actor)
	CombatServer.ReloadEnd:Fire(actor.model)
end

-- Общая часть броска игрока и бота. t0 — момент броска по общим часам (уже зажат).
local function launch(actor: Actor, seq: number, origin: Vector3, direction: Vector3, hand: number, t0: number, rewind: number)
	local t = now()
	KnifeMagazine.consume(actor.magazine, t)
	actor.magazine.nextHand = 1 - hand -- рука — с клиента (анимации), темп/счёт — сервер
	if actor.model:GetAttribute(CombatConfig.InvulnerableAttribute) == true then
		actor.model:SetAttribute(CombatConfig.InvulnerableAttribute, false) -- §3.4: бросок снимает защиту
	end
	publishAmmo(actor)
	CombatServer.Thrown:Fire(actor.model, CombatTypes.handName(hand))
	CombatNet.broadcastThrown(actor, seq, origin, direction, hand, t0)

	local projectile: ProjectileSim.Projectile = {
		shooter = actor.model,
		seq = seq,
		origin = origin,
		direction = direction,
		t0 = t0,
		rewind = rewind,
		tau = 0,
		knifeId = actor.knifeId,
	}
	if not ProjectileSim.advance(projectile, t) then
		ProjectileSim.spawn(projectile)
	end

	if actor.magazine.knives <= 0 and CombatConfig.AutoReloadOnEmpty then
		startReload(actor, t)
	end
end

-- Проверка origin: рядом с головой и не сквозь стену.
-- coder-hitreg 30.11: позиция своего персонажа приходит на сервер с задержкой репликации физики (буфер Roblox
-- ≈0,1–0,3 с сверх пинга), поэтому на бегу/в слайде голова на сервере отстаёт — честные броски отклонялись «origin»,
-- а клиент уже рисовал попадание. Допуск растёт со скоростью на (пинг + OriginReplicationLag).
local function validOrigin(actor: Actor, origin: Vector3, latency: number): boolean
	local head = actor.model:FindFirstChild("Head")
	local headPos = if head and head:IsA("BasePart") then head.Position else actor.root.Position
	local speed = actor.root.AssemblyLinearVelocity.Magnitude
	local tolerance = CombatConfig.OriginTolerance
		+ speed * (latency + CombatConfig.OriginReplicationLag) * CombatConfig.OriginSpeedAllowance
	local offset = origin - headPos
	if offset.Magnitude > tolerance then
		HitRegLog.log("server", `{actor.model.Name}: origin далеко {math.floor(offset.Magnitude * 10) / 10} > {math.floor(tolerance * 10) / 10} studs (v={math.floor(speed)}, ping {math.floor(latency * 1000)} мс)`)
		return false
	end
	if offset.Magnitude < 1e-3 then
		return true
	end
	local blocked = workspace:Raycast(headPos, offset, ActorRegistry.raycastParams())
	if blocked then
		HitRegLog.log("server", `{actor.model.Name}: origin за стеной {blocked.Instance:GetFullName()} (offset {math.floor(offset.Magnitude * 10) / 10})`)
		return false
	end
	return true
end

-- Проверка магазина и темпа. Возвращает причину отказа.
local function checkMagazine(actor: Actor, t: number, tolerance: number): CombatTypes.RejectReason
	if KnifeMagazine.update(actor.magazine, t, MAG_PARAMS) then
		finishReload(actor)
	end
	if actor.magazine.reloading and KnifeMagazine.finishReloadIfWithin(actor.magazine, t, MAG_PARAMS, CombatConfig.ReloadTolerance) then
		finishReload(actor)
	end
	local ok, reason = KnifeMagazine.canThrow(actor.magazine, t, MAG_PARAMS, tolerance)
	if ok then
		return "ok"
	end
	return reason
end

-- Бросок игрока (из сети). Возвращает причину; не "ok" — клиенту уходит ThrowRejected.
function CombatServer.handlePlayerThrow(player: Player, seq: number, origin: Vector3, direction: Vector3, clientTime: number, hand: number): CombatTypes.RejectReason
	local character = player.Character
	local actor = if character then ActorRegistry.get(character) else nil
	if not actor then
		return "unknownActor"
	end
	if not actor.alive then
		return "dead"
	end
	if not KnifeBallistics.isFiniteVector(origin) or not KnifeBallistics.isFiniteVector(direction) or direction.Magnitude < 0.5 then
		return "badInput"
	end
	if hand ~= CombatTypes.HandRight and hand ~= CombatTypes.HandLeft then
		hand = actor.magazine.nextHand
	end
	local t = now()
	local t0 = math.clamp(if clientTime == clientTime then clientTime else t, t - CombatConfig.MaxRewind, t)
	local latency = t - t0
	local reason = checkMagazine(actor, t, CombatConfig.CadenceTolerance)
	if reason ~= "ok" then
		return reason
	end
	if not validOrigin(actor, origin, latency) then
		return "origin"
	end
	local rewind = math.min(latency + CombatConfig.InterpDelay, CombatConfig.MaxRewind)
	launch(actor, seq, origin, direction.Unit, hand, t0, rewind)
	return "ok"
end

function CombatServer.handlePlayerReload(player: Player)
	local character = player.Character
	local actor = if character then ActorRegistry.get(character) else nil
	if actor and actor.alive then
		startReload(actor, now())
	end
end

--[[ API для ботов (coder-systems). actor — модель бота с Humanoid (обычно в workspace.Participants;
	можно и вне её — регистрируется при первом броске). Боты подчиняются тем же темпу и обойме.
	Возвращает true, если нож брошен; иначе false и причину. ]]
function CombatServer.Throw(actor: Model, origin: Vector3, direction: Vector3): (boolean, CombatTypes.RejectReason)
	local state = ActorRegistry.get(actor) or ActorRegistry.register(actor)
	if not state then
		return false, "unknownActor"
	end
	if not state.alive then
		return false, "dead"
	end
	if not KnifeBallistics.isFiniteVector(origin) or not KnifeBallistics.isFiniteVector(direction) or direction.Magnitude < 1e-3 then
		return false, "badInput"
	end
	local t = now()
	local reason = checkMagazine(state, t, 1)
	if reason ~= "ok" then
		return false, reason
	end
	state.seq = (state.seq + 1) % 65536
	launch(state, state.seq, origin, direction.Unit, state.magazine.nextHand, t, 0)
	return true, "ok"
end

function CombatServer.Reload(actor: Model): boolean
	local state = ActorRegistry.get(actor)
	return state ~= nil and state.alive and startReload(state, now())
end

function CombatServer.getKnives(actor: Model): (number, boolean)
	local state = ActorRegistry.get(actor)
	if not state then
		return 0, false
	end
	return state.magazine.knives, state.magazine.reloading
end

-- Готов ли бот бросить прямо сейчас (для ИИ, чтобы не спамить отказами).
function CombatServer.canThrow(actor: Model): boolean
	local state = ActorRegistry.get(actor)
	if not state or not state.alive then
		return false
	end
	return (KnifeMagazine.canThrow(state.magazine, now(), MAG_PARAMS, 1))
end

function CombatServer.registerActor(model: Model): boolean
	return ActorRegistry.register(model) ~= nil
end

function CombatServer.setDamageFilter(filter: (victim: Model, attacker: Model) -> boolean)
	damageFilter = filter
end

function CombatServer.setKnifeId(actor: Model, knifeId: string)
	local state = ActorRegistry.get(actor)
	if state then
		state.knifeId = knifeId
		actor:SetAttribute("KnifeId", knifeId) -- 3-е лицо: нож в руках
	end
end

CombatServer.resetStats = CombatStats.reset -- матч: обнулить Kills/Deaths/Streak (holder = Player или модель бота)

local started = false

function CombatServer.start()
	if started then
		return
	end
	started = true

	ActorRegistry.start({
		added = function(actor)
			publishAmmo(actor)
			CombatStats.ensure(actor.player or actor.model)
		end,
		removed = function() end,
	})

	KillResolver.start({
		canDamage = function(victim, attacker)
			return damageFilter(victim, attacker)
		end,
		onHit = function(attacker, victim, part, position)
			CombatServer.Hit:Fire(attacker, victim, part, position)
		end,
		onKill = function(killer, victim, coins, headshot)
			CombatServer.Kill:Fire(killer, victim, coins, headshot)
		end,
		onStuck = function(part, material, position, normal)
			CombatServer.Stuck:Fire(part, material, position, normal)
		end,
	})

	CombatNet.start({
		onThrow = CombatServer.handlePlayerThrow,
		onReload = CombatServer.handlePlayerReload,
	})

	RunService.Heartbeat:Connect(function()
		local t = now()
		ActorRegistry.record(t)
		for _, actor in ActorRegistry.all() do
			if KnifeMagazine.update(actor.magazine, t, MAG_PARAMS) then
				finishReload(actor)
			end
		end
		ProjectileSim.update(t)
	end)

	Logger.info("Combat", "server started")
end

return CombatServer
