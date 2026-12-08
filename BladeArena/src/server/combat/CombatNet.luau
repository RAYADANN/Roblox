--!strict
-- Сеть боя (сервер). Только Zap (net.zap, раздел «-- combat»). Не содержит логики.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.shared.util.Logger)
local HitRegLog = require(ReplicatedStorage.shared.combat.HitRegLog)
local Zap = require(script.Parent.Parent.net.NetServer)

export type Handlers = {
	onThrow: (player: Player, seq: number, origin: Vector3, direction: Vector3, clientTime: number, hand: number) -> string,
	onReload: (player: Player) -> (),
}

-- Минимальная форма бойца/снаряда, нужная сети (избегаем циклических require).
type ActorLike = { model: Model, player: Player?, knifeId: string }
type ProjectileLike = { shooter: Model, seq: number }

local CombatNet = {}

function CombatNet.start(handlers: Handlers)
	Zap.ThrowKnife.SetCallback(function(player, data)
		local reason = handlers.onThrow(player, data.seq, data.origin, data.direction, data.clientTime, data.hand)
		if reason ~= "ok" then
			Logger.debug("Combat", `throw rejected {player.Name} seq={data.seq}: {reason}`)
			HitRegLog.log("server", `{player.Name}#{data.seq}: THROW REJECTED — {reason}`)
			local knives = player:GetAttribute("Knives")
			local reloading = player:GetAttribute("Reloading")
			Zap.ThrowRejected.Fire(player, {
				seq = data.seq,
				knives = if typeof(knives) == "number" then knives else 0,
				reloading = reloading == true,
			})
		end
	end)
	Zap.ReloadKnives.SetCallback(function(player, _data)
		handlers.onReload(player)
	end)
end

function CombatNet.broadcastThrown(actor: ActorLike, seq: number, origin: Vector3, direction: Vector3, hand: number, t0: number)
	local payload = {
		shooter = actor.model :: Instance?,
		seq = seq,
		origin = origin,
		direction = direction,
		serverTime = t0,
		hand = hand,
		knifeId = actor.knifeId,
	}
	-- Бросающий игрок уже нарисовал нож сам (предсказание).
	if actor.player then
		Zap.KnifeThrown.FireExcept(actor.player, payload)
	else
		Zap.KnifeThrown.FireAll(payload)
	end
end

function CombatNet.broadcastImpact(p: ProjectileLike, position: Vector3, normal: Vector3, part: BasePart?, material: string, victim: Model?)
	Zap.KnifeImpact.FireAll({
		shooter = p.shooter :: Instance?,
		seq = p.seq,
		position = position,
		normal = normal,
		part = part :: Instance?,
		material = material,
		victim = victim :: Instance?,
	})
end

function CombatNet.broadcastKill(killer: Model?, victim: Model, killerName: string, victimName: string, knifeId: string, streak: number, coins: number, headshot: boolean)
	Zap.KnifeKill.FireAll({
		killer = killer :: Instance?,
		victim = victim :: Instance?,
		killerName = killerName,
		victimName = victimName,
		knifeId = knifeId,
		streak = math.clamp(streak, 0, 65535),
		coins = math.clamp(math.floor(coins), 0, 65535),
		headshot = headshot,
	})
end

return CombatNet
