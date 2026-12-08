--!strict
-- Прицел бота: упреждение по скорости цели и намеренная ошибка, которая сходится при удержании цели
-- (ощущается как живой игрок средней руки, GDD §14.6). Числа — BotConfig.preset() (Normal × Strength).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BotConfig = require(ReplicatedStorage.shared.config.BotConfig)
local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local KnifeBallistics = require(ReplicatedStorage.shared.combat.KnifeBallistics) -- gameplay_v2: скорость ножа (с тест-множителем)
local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)

local BotAim = {}

local MOVING_SPEED_REF = 16 -- studs/s: на этой скорости цели добавка MovingTargetErrorDeg полная

-- Угол ошибки (град) при фокусе focus ∈ [0, 1] и скорости цели.
function BotAim.errorDeg(preset: BotConfig.Preset, focus: number, targetSpeed: number): number
	local base = preset.AimErrorDeg + (preset.AimErrorMinDeg - preset.AimErrorDeg) * math.clamp(focus, 0, 1)
	return base + preset.MovingTargetErrorDeg * math.clamp(targetSpeed / MOVING_SPEED_REF, 0, 1)
end

-- Случайное отклонение направления в конусе errorDeg (равномерно по диску).
function BotAim.perturb(direction: Vector3, errorDeg: number, rng: Random): Vector3
	if errorDeg <= 0 then
		return direction.Unit
	end
	local radius = math.rad(errorDeg) * math.sqrt(rng:NextNumber())
	local theta = rng:NextNumber() * math.pi * 2
	local basis = CFrame.lookAt(Vector3.zero, direction)
	return (basis * CFrame.Angles(radius * math.sin(theta), radius * math.cos(theta), 0)).LookVector
end

-- Направление броска из origin в цель (часть тела + её скорость).
-- Упреждение неточное: время упреждения = полёт × LeadFactor ± LeadJitter (бегущая цель — промахи).
function BotAim.direction(origin: Vector3, part: BasePart, preset: BotConfig.Preset, focus: number, rng: Random): Vector3
	local velocity = part.AssemblyLinearVelocity
	local distance = (part.Position - origin).Magnitude
	local flight = distance / KnifeBallistics.speed()
	local leadTime = flight * preset.LeadFactor + rng:NextNumber(-1, 1) * preset.LeadJitter
	local predicted = part.Position + velocity * leadTime
	local offset = predicted - origin
	if offset.Magnitude < 1e-3 then
		offset = part.Position - origin
	end
	if offset.Magnitude < 1e-3 then
		return Vector3.zAxis
	end
	return BotAim.perturb(offset.Unit, BotAim.errorDeg(preset, focus, velocity.Magnitude), rng)
end


-- Задержка до первого броска по новой цели: реакция ± разброс, + обернуться (цель вне обзора),
-- + фора только что появившейся цели (атрибут SpawnedAt). Числа — BotConfig.
function BotAim.reactionDelay(
	preset: BotConfig.Preset,
	rng: Random,
	look: Vector3,
	eye: Vector3,
	target: Model,
	part: BasePart,
	now: number
): number
	local delay = preset.ReactionTime + rng:NextNumber(-1, 1) * preset.ReactionJitter
	local offset = part.Position - eye
	if offset.Magnitude > 1e-3 and look:Dot(offset.Unit) < math.cos(math.rad(preset.FovDeg / 2)) then
		delay += preset.BehindDelay
	end
	local spawnedAt = target:GetAttribute(MatchConfig.SpawnedAtAttribute)
	if typeof(spawnedAt) == "number" and now - spawnedAt < BotConfig.FreshSpawnWindow then
		delay += preset.FreshSpawnDelay
	end
	return delay
end

return BotAim
