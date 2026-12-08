--!strict
-- Восприятие бота: зрение (дистанция + угол обзора + луч без стен) и слух (рядом — без угла).
-- Никакого знания сквозь стены: цель засчитывается, только если луч дошёл до её тела.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BotConfig = require(ReplicatedStorage.shared.config.BotConfig)
local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local Participants = require(ReplicatedStorage.shared.combat.Participants)

export type Perception = {
	model: Model,
	params: RaycastParams,
}

local BotPerception = {}

function BotPerception.new(model: Model): Perception
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model }
	params.RespectCanCollide = true
	params.IgnoreWater = true
	return { model = model, params = params }
end

-- Часть тела, в которую бот целится (торс; у кастомных ригов — корень).
function BotPerception.aimPart(target: Model): BasePart?
	for _, name in BotConfig.TargetPartNames do
		local part = target:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			return part
		end
	end
	return nil
end

-- Видна ли часть цели из eye: луч упирается именно в цель.
function BotPerception.lineOfSight(p: Perception, eye: Vector3, target: Model, part: BasePart): boolean
	local hit = workspace:Raycast(eye, part.Position - eye, p.params)
	return hit ~= nil and hit.Instance:IsDescendantOf(target)
end

local function inView(look: Vector3, offset: Vector3, fovDeg: number): boolean
	local dist = offset.Magnitude
	if dist < 1e-3 then
		return true
	end
	return look:Dot(offset / dist) >= math.cos(math.rad(fovDeg / 2))
end

--[[ Ближайший видимый враг. Текущая цель получает фору (бот не мечется между целями).
	Защищённых спавном не выбирает (честно к только что появившимся). Аллоцирует — вызывать в think. ]]
function BotPerception.findTarget(
	p: Perception,
	eye: Vector3,
	look: Vector3,
	preset: BotConfig.Preset,
	current: Model?,
	skip: ((model: Model) -> boolean)?
): (Model?, BasePart?)
	local bestModel: Model? = nil
	local bestPart: BasePart? = nil
	local bestScore = math.huge
	for _, model in Participants.listAlive() do
		if
			model ~= p.model
			and model:GetAttribute(CombatConfig.InvulnerableAttribute) ~= true
			and not (skip and model ~= current and skip(model))
		then
			local part = BotPerception.aimPart(model)
			if part then
				local offset = part.Position - eye
				local dist = offset.Magnitude
				local close = dist <= preset.HearRadius * 0.5
				if dist <= preset.ViewDistance and (close or inView(look, offset, preset.FovDeg)) then
					local score = if model == current then dist * 0.6 else dist
					if score < bestScore and BotPerception.lineOfSight(p, eye, model, part) then
						bestScore = score
						bestModel = model
						bestPart = part
					end
				end
			end
		end
	end
	return bestModel, bestPart
end

return BotPerception
