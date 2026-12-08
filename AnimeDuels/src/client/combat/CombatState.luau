--!strict
-- Локальное состояние боя (один источник правды на клиенте). Сервер — финальный судья;
-- здесь только предсказание, чтобы отклик был в тот же кадр.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local CombatLogic = require(ReplicatedStorage.shared.combat.CombatLogic)

export type Weapon = "Blade" | "Gun"

export type Pending = {
	action: string,
	t: number,
	-- откат при Rejected
	undo: () -> (),
}

export type State = {
	weapon: Weapon,
	swapUntil: number,
	lastShot: number?,
	lastSlash: number?,
	bladeAwayUntil: number, -- клинок брошен: без него до этого времени (или до ThrowReturn)
	bladeHeldSince: number?, -- зажата кнопка клинка
	techniqueLast: number?,
	noAttackUntil: number,
	seq: number,
	pending: { [number]: Pending },
	alive: boolean,
}

local CombatState = {}

function CombatState.new(): State
	return {
		weapon = "Gun",
		swapUntil = 0,
		lastShot = nil,
		lastSlash = nil,
		bladeAwayUntil = 0,
		bladeHeldSince = nil,
		techniqueLast = nil,
		noAttackUntil = 0,
		seq = 0,
		pending = {},
		alive = true,
	}
end

function CombatState.reset(s: State)
	s.weapon = "Gun"
	s.swapUntil = 0
	s.lastShot = nil
	s.lastSlash = nil
	s.bladeAwayUntil = 0
	s.bladeHeldSince = nil
	s.noAttackUntil = 0
	table.clear(s.pending)
	s.alive = true
end

function CombatState.nextSeq(s: State): number
	s.seq = (s.seq + 1) % 65536
	return s.seq
end

function CombatState.hasBlade(s: State, now: number): boolean
	return now >= s.bladeAwayUntil
end

function CombatState.canAttack(s: State, now: number): boolean
	return s.alive and now >= s.swapUntil and now >= s.noAttackUntil
end

function CombatState.canShoot(s: State, now: number): boolean
	return CombatState.canAttack(s, now) and CombatLogic.ready(now, s.lastShot, CombatConfig.Gun.cooldown)
end

function CombatState.canSlash(s: State, now: number): boolean
	return CombatState.canAttack(s, now)
		and CombatState.hasBlade(s, now)
		and CombatLogic.ready(now, s.lastSlash, CombatConfig.Blade.slashCooldown)
end

-- Запомнить предсказанное действие, чтобы откатить его при Rejected. Старые записи чистятся.
function CombatState.remember(s: State, seq: number, action: string, now: number, undo: () -> ())
	s.pending[seq] = { action = action, t = now, undo = undo }
	for k, p in s.pending do
		if now - p.t > 3 then
			s.pending[k] = nil
		end
	end
end

return CombatState
