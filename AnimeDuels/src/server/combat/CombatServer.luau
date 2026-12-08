--!strict
-- Сервер боя (contracts §3): приём CombatInput/TechniqueInput, лаг-компенсация, решения, CombatEvent.
-- Публичный API для матчей и ботов — внизу файла.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EventData = require(ReplicatedStorage.shared.combat.EventData)
local Ragdoll = require(ReplicatedStorage.shared.combat.Ragdoll)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Zap = require(script.Parent.Parent.net.NetServer)
local AntiCheatConfig = require(script.Parent.AntiCheatConfig)
local Combatants = require(script.Parent.Combatants)
local LagHistory = require(script.Parent.LagHistory)
local Ctx = require(script.Parent.Ctx)
local InputGate = require(script.Parent.InputGate)
local Weapons = require(script.Parent.Weapons)
local Techniques = require(script.Parent.Techniques)
local Projectiles = require(script.Parent.Projectiles)
local MovementGuard = require(script.Parent.MovementGuard)
local Dummies = require(script.Parent.Dummies)

type Rec = Combatants.Rec
export type KillListener = (victim: Rec, killer: Rec?, cause: string) -> ()

local CombatServer = {}

local killListeners: { KillListener } = {}
local violations: { [Player]: { [string]: { number } } } = {}

local function emit(ev: Ctx.Event)
	local anchor = ev.actor or ev.target
	if anchor == nil then
		return
	end
	local list = Combatants.audience(anchor.matchId)
	if #list == 0 then
		return
	end
	Zap.CombatEvent.FireList(list, {
		kind = ev.kind :: any,
		actor = ev.actor and ev.actor.player,
		target = ev.target and ev.target.player,
		actorModel = ev.actor and ev.actor.model,
		targetModel = ev.target and ev.target.model,
		from = ev.from,
		to = ev.to,
		skin = ev.skin,
		data = ev.data,
	})
end

local function reject(rec: Rec, seq: number, reason: string)
	local player = rec.player
	if player == nil then
		return
	end
	Zap.CombatEvent.Fire(player, {
		kind = "Rejected",
		actor = player,
		data = EventData.encode({ seq = seq, reason = reason }),
	})
end

local function kill(victim: Rec, killer: Rec?, cause: string)
	if not victim.alive then
		return
	end
	victim.alive = false
	if killer and killer ~= victim then
		killer.kills += 1
	end
	emit({ kind = "Kill", actor = killer, target = victim, data = EventData.encode({ cause = cause }) })
	local hum = Combatants.humanoid(victim)
	local model = victim.model
	-- импульс рэгдолла — от убийцы к жертве
	local impulse: Vector3? = nil
	local vRoot, kRoot = Combatants.root(victim), killer and Combatants.root(killer)
	if vRoot and kRoot then
		local d = vRoot.Position - kRoot.Position
		if d.Magnitude > 1e-3 then
			impulse = d.Unit * 35 + Vector3.new(0, 12, 0)
		end
	end
	if hum then
		hum.Health = 0
	end
	if model and victim.kind ~= "Dummy" then
		pcall(Ragdoll.apply, model, impulse)
	end
	Projectiles.clearOwner(victim)
	if victim.kind == "Dummy" and victim.model then
		Dummies.onKilled(victim.model)
	end
	for _, fn in killListeners do
		task.spawn(fn, victim, killer, cause)
	end
end

local function violation(rec: Rec, kind: string, reason: string)
	local player = rec.player
	if player == nil then
		return
	end
	local now = os.clock()
	local perKind = violations[player] or {}
	violations[player] = perKind
	local list = perKind[kind] or {}
	perKind[kind] = list
	table.insert(list, now)
	while #list > 0 and now - list[1] > AntiCheatConfig.ViolationWindow do
		table.remove(list, 1)
	end
	Logger.warn("AntiCheat", `{player.Name} {kind}:{reason} ({#list})`)
	local limit = if kind == "move" then AntiCheatConfig.MoveViolationsToKick else AntiCheatConfig.InputViolationsToKick
	if #list >= limit then
		Logger.warn("AntiCheat", `kick {player.Name} ({kind})`)
		player:Kick("You were removed for unusual activity. Please rejoin.")
	end
end

local function canAct(rec: Rec?): boolean
	return rec ~= nil and rec.alive and rec.canFight and rec.model ~= nil
end

-- ===== Игроки =====
local function onCharacter(player: Player, rec: Rec, character: Model)
	Combatants.setModel(rec, character)
	Combatants.resetCombat(rec)
	MovementGuard.grace(rec, 1)
	local hum = character:WaitForChild("Humanoid", 10)
	if hum and hum:IsA("Humanoid") then
		Ragdoll.prepare(hum)
		hum.Died:Connect(function()
			-- смерть не от оружия (падение, сброс) — тоже смерть в раунде
			if rec.model == character and rec.alive then
				kill(rec, nil, "Void")
			end
		end)
	end
end

local function onPlayer(player: Player)
	local rec = Combatants.add(player, "Player")
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, rec, character)
	end)
	player.CharacterRemoving:Connect(function(character)
		if rec.model == character then
			Combatants.setModel(rec, nil)
		end
	end)
	if player.Character then
		onCharacter(player, rec, player.Character)
	end
end

-- ===== Входы =====
function CombatServer.handle(player: Player, input: Weapons.Input)
	local rec = Combatants.get(player)
	if rec == nil then
		return
	end
	local ok, reason, isViolation = InputGate.check(rec, "Combat", input.seq, input.t, input.origin, input.dir)
	if not ok then
		if isViolation then
			violation(rec, "input", reason or "?")
		end
		return reject(rec, input.seq, reason or "invalid")
	end
	if not canAct(rec) then
		return reject(rec, input.seq, "state")
	end
	Weapons.handle(rec, input, os.clock())
end

function CombatServer.handleTechnique(player: Player, input: Techniques.Input)
	local rec = Combatants.get(player)
	if rec == nil then
		return
	end
	local ok, reason, isViolation = InputGate.check(rec, "Technique", input.seq, input.t, input.origin, input.dir)
	if not ok then
		if isViolation then
			violation(rec, "input", reason or "?")
		end
		return reject(rec, input.seq, reason or "invalid")
	end
	if not canAct(rec) then
		return reject(rec, input.seq, "state")
	end
	Techniques.handle(rec, input, os.clock())
end

-- Боты (src/server/bots): та же серверная боёвка, без rate-limit/seq.
-- input: { action = "Shoot"|"Slash"|"Throw"|"Swap", origin, dir, charge? } или { id = "<Technique>", origin, dir }.
function CombatServer.handleBot(botModel: Model, input: { [string]: any })
	local rec = Combatants.fromModel(botModel)
	if rec == nil or rec.kind ~= "Bot" or not canAct(rec) then
		return
	end
	local origin = if typeof(input.origin) == "Vector3" then input.origin else botModel:GetPivot().Position
	local dir = if typeof(input.dir) == "Vector3" and input.dir.Magnitude > 1e-3 then input.dir.Unit else botModel:GetPivot().LookVector
	if typeof(input.id) == "string" then
		Techniques.handle(rec, { seq = 0, id = input.id, origin = origin, dir = dir, t = 0 }, os.clock())
	elseif typeof(input.action) == "string" then
		Weapons.handle(rec, { seq = 0, action = input.action, origin = origin, dir = dir, charge = tonumber(input.charge) or 1, t = 0 }, os.clock())
	end
end

-- ===== API для матчей =====
function CombatServer.onKill(fn: KillListener)
	table.insert(killListeners, fn)
end

function CombatServer.get(key: Player | Model): Rec?
	return Combatants.get(key)
end

function CombatServer.registerBot(model: Model, matchId: string, team: string): Rec
	local rec = Combatants.add(model, "Bot")
	rec.matchId, rec.team, rec.canFight = matchId, team, false
	model:SetAttribute("Team", team)
	Combatants.setModel(rec, model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Died:Connect(function()
			if rec.model == model and rec.alive then
				kill(rec, nil, "Void")
			end
		end)
	end
	return rec
end

function CombatServer.unregister(key: Player | Model)
	local rec = Combatants.get(key)
	if rec then
		Projectiles.clearOwner(rec)
		MovementGuard.forget(rec)
	end
	Combatants.remove(key)
end

-- Матч назначает игроку/боту матч и команду (nil = лобби).
function CombatServer.setMatch(key: Player | Model, matchId: string?, team: string?)
	local rec = Combatants.get(key)
	if rec then
		Projectiles.clearOwner(rec)
		rec.matchId, rec.team = matchId, team
		rec.canFight = matchId == nil -- в лобби можно бить манекены; в матче — только в фазе Round
	end
end

function CombatServer.setCanFight(key: Player | Model, value: boolean)
	local rec = Combatants.get(key)
	if rec then
		rec.canFight = value
		if value then
			Combatants.resetCombat(rec)
		end
	end
end

function CombatServer.setTechnique(player: Player, id: string)
	local rec = Combatants.get(player)
	if rec then
		rec.technique = id
	end
end

-- Сервер сам переместил персонажа — MovementGuard не должен откатывать.
function CombatServer.teleported(key: Player | Model, seconds: number?)
	local rec = Combatants.get(key)
	if rec then
		MovementGuard.grace(rec, seconds or 1)
	end
end

function CombatServer.start()
	Ctx.emit = emit
	Ctx.reject = reject
	Ctx.kill = kill
	Ctx.violation = violation
	Ctx.allowMove = MovementGuard.allow
	Ctx.ping = function(rec: Rec): number
		local p = rec.player
		if p == nil then
			return 0
		end
		local ok, ping = pcall(function()
			return p:GetNetworkPing()
		end)
		return if ok and typeof(ping) == "number" then ping else 0
	end

	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayer, p)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		CombatServer.unregister(player :: any)
		InputGate.forget(player)
		violations[player] = nil
	end)

	Zap.CombatInput.On(function(player, value)
		CombatServer.handle(player, value :: any)
	end)
	Zap.TechniqueInput.On(function(player, value)
		CombatServer.handleTechnique(player, value :: any)
	end)

	-- История позиций всех бойцов: 20 Гц, 1 с (лаг-компенсация).
	local acc, period = 0, 1 / AntiCheatConfig.HistoryHz
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < period then
			return
		end
		acc = 0
		local now = os.clock()
		for _, rec in Combatants.all() do
			if rec.alive then
				local root = Combatants.root(rec)
				if root then
					LagHistory.push(rec.history, now, root.Position, root.CFrame.LookVector)
				end
			end
		end
	end)

	Projectiles.start()
	MovementGuard.start()
	Dummies.start()
	Logger.info("CombatServer", "started")
end

return CombatServer
