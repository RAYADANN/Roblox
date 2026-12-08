--!strict
-- Спавн бойцов (GDD §3.4): самая безопасная точка карты (дальше всех от врагов, вне их видимости)
-- и неуязвимость InvulnerableTime с (атрибут Invulnerable; бой снимает его при броске).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local Participants = require(ReplicatedStorage.shared.combat.Participants)
local SpawnLogic = require(ReplicatedStorage.shared.match.SpawnLogic)
local MapService = require(script.Parent.MapService)
local SpeedGuard = require(script.Parent.Parent.movement.SpeedGuard)

local SpawnService = {}

local PARAMS: SpawnLogic.Params = {
	distanceCap = MatchConfig.Spawn.DistanceCap,
	visiblePenalty = MatchConfig.Spawn.VisiblePenalty,
	recentPenalty = MatchConfig.Spawn.RecentPenalty,
	tieMargin = MatchConfig.Spawn.TieMargin,
	nearDistance = MatchConfig.Spawn.NearDistance,
	nearPenalty = MatchConfig.Spawn.NearPenalty,
}

local rng = Random.new()
local usedAt: { [number]: number } = {} -- индекс точки → когда занята
local usedMap = ""
local protectToken: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

local function random(): number
	return rng:NextNumber()
end

local function now(): number
	return workspace:GetServerTimeNow()
end

-- Тела бойцов не загораживают обзор (видимость — только по геометрии карты).
local function losParams(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	params.IgnoreWater = true
	local filter: { Instance } = {}
	local folder = Participants.folder()
	if folder then
		table.insert(filter, folder)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(filter, player.Character)
		end
	end
	params.FilterDescendantsInstances = filter
	return params
end

local function enemyEyes(self: Model?): { Vector3 }
	local out: { Vector3 } = {}
	for _, model in Participants.listAlive() do
		if model ~= self then
			local head = model:FindFirstChild("Head")
			local root = model:FindFirstChild("HumanoidRootPart")
			local part = if head and head:IsA("BasePart") then head else root
			if part and part:IsA("BasePart") then
				table.insert(out, part.Position)
			end
		end
	end
	return out
end

local function evaluate(points: { CFrame }, eyes: { Vector3 }, t: number): { SpawnLogic.Candidate }
	local params = losParams()
	local eyeOffset = Vector3.yAxis * MatchConfig.Spawn.EyeHeight
	local candidates: { SpawnLogic.Candidate } = table.create(#points)
	for i, cf in points do
		local spot = cf.Position + eyeOffset
		local nearest = math.huge
		local visible = 0
		for _, eye in eyes do
			local offset = spot - eye
			local d = offset.Magnitude
			nearest = math.min(nearest, d)
			if d < PARAMS.distanceCap and workspace:Raycast(eye, offset, params) == nil then
				visible += 1
			end
		end
		local last = usedAt[i]
		candidates[i] = {
			nearestEnemy = nearest,
			visibleEnemies = visible,
			recentlyUsed = last ~= nil and t - last < MatchConfig.Spawn.RecentWindow,
		}
	end
	return candidates
end

-- CFrame появления для model (nil — ещё нет модели: считаем врагами всех живых).
function SpawnService.pick(model: Model?): CFrame
	local points = MapService.spawnPoints()
	if usedMap ~= MapService.currentId() then
		usedMap = MapService.currentId()
		table.clear(usedAt)
	end
	local t = now()
	local index = SpawnLogic.pick(evaluate(points, enemyEyes(model), t), PARAMS, random) or 1
	usedAt[index] = t
	local cf = points[index] or CFrame.new(0, 5, 0)
	local look = cf.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local pos = cf.Position + Vector3.yAxis * MatchConfig.SpawnHeight
	if flat.Magnitude < 1e-3 then
		return CFrame.new(pos)
	end
	return CFrame.lookAt(pos, pos + flat)
end

-- Неуязвимость на duration (по умолчанию InvulnerableTime) с. Повторный вызов продлевает
-- (старый таймер не снимет новую защиту). SpawnedAt — момент появления: боты дают новичку фору.
function SpawnService.protect(model: Model, duration: number?)
	local token = (protectToken[model] or 0) + 1
	protectToken[model] = token
	model:SetAttribute(CombatConfig.InvulnerableAttribute, true)
	model:SetAttribute(MatchConfig.SpawnedAtAttribute, now())
	task.delay(duration or MatchConfig.InvulnerableTime, function()
		if protectToken[model] == token and model.Parent then
			model:SetAttribute(CombatConfig.InvulnerableAttribute, false)
		end
	end)
end

-- Ставит модель в точку: PivotTo + гасит скорость (после рэгдолла/падения).
function SpawnService.place(model: Model, cf: CFrame)
	model:PivotTo(cf)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
		end
	end
	SpeedGuard.reset(model) -- телепорт сервера — не «рывок» для анти-чита
end

return SpawnService
