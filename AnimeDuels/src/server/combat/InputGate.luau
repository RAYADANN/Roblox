--!strict
-- Фильтр входов игрока до логики боя: rate-limit, анти-повтор seq (u16 по кругу), время клиента, валидность векторов.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local AntiCheatConfig = require(script.Parent.AntiCheatConfig)
local Combatants = require(script.Parent.Combatants)
local World = require(script.Parent.World)
local RateLimiter = require(script.Parent.Parent.util.RateLimiter)

type Rec = Combatants.Rec

local InputGate = {}

local combatRate = (CombatConfig.Net and CombatConfig.Net.maxInputsPerSecond) or AntiCheatConfig.CombatInputsPerSecond
local limiters = {
	Combat = RateLimiter.new(combatRate, 1),
	Technique = RateLimiter.new(AntiCheatConfig.TechniqueInputsPerSecond, 1),
}

-- seq принимается только «вперёд» в окне SeqWindow (повтор/старый пакет → отказ).
function InputGate.seqFresh(last: number?, seq: number, window: number): boolean
	if last == nil then
		return true
	end
	local diff = (seq - last) % 65536
	return diff > 0 and diff <= window
end

-- Возвращает (ok, reason, isViolation).
function InputGate.check(rec: Rec, stream: "Combat" | "Technique", seq: number, t: number, origin: Vector3, dir: Vector3): (boolean, string?, boolean)
	local player = rec.player
	if player == nil then
		return true, nil, false
	end
	if not limiters[stream]:allow(player) then
		return false, "rate", true
	end
	if not (World.validVector(origin) and World.validVector(dir)) or dir.Magnitude < 0.5 or dir.Magnitude > 1.5 then
		return false, "vector", true
	end
	if not InputGate.seqFresh(rec.seq[stream], seq, AntiCheatConfig.SeqWindow) then
		return false, "replay", true
	end
	rec.seq[stream] = seq
	local now = workspace:GetServerTimeNow()
	if t ~= t or t > now + AntiCheatConfig.ClockAheadMax or t < now - AntiCheatConfig.ClockBehindMax then
		return false, "clock", false
	end
	return true, nil, false
end

function InputGate.forget(player: Player)
	limiters.Combat:clear(player)
	limiters.Technique:clear(player)
end

return InputGate
