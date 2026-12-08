--!strict
-- Авто-бросок для телефона (gameplay_v2, GDD §4.4). Кнопки броска на таче нет: нож летит сам, когда центр экрана
-- наведён на врага. Проверка каждый кадр (дёшево): луч прицела против хитбокса врага (части тела, размер как на
-- сервере) с допуском CombatConfig.AutoThrow.AimRadius, затем один луч прямой видимости до ближайшей точки
-- хитбокса. Прицел держится на враге AutoThrow.Delay с — разрешение броска; темп и обойму соблюдает CombatClient
-- (KnifeMagazine). ПК (мышь) — выключено. Цели — только враги (shared/combat/Relation).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local Participants = require(ReplicatedStorage.shared.combat.Participants)
local Relation = require(ReplicatedStorage.shared.combat.Relation)

export type Device = "Mouse" | "Touch" | "Gamepad"

local AutoThrow = {}

local player = Players.LocalPlayer
local candidates: { Model } = {}
local lastList = -math.huge
local LIST_PERIOD = 0.1 -- с: список живых бойцов (аллоцирует) — не каждый кадр
local onSince: number? = nil
local lastOn = -math.huge
local target: Model? = nil

local losParams = RaycastParams.new()
losParams.FilterType = Enum.RaycastFilterType.Exclude
losParams.RespectCanCollide = true
losParams.IgnoreWater = true

local function enabledFor(device: Device): boolean
	local cfg = CombatConfig.AutoThrow
	return (device == "Touch" and cfg.Touch) or (device == "Gamepad" and cfg.Gamepad)
end

-- Меню/лобби: авто-бросок молчит (кнопочный бросок в них гасят сами окна).
local function blocked(): boolean
	return player:GetAttribute(MatchConfig.InLobbyAttribute) == true or player:GetAttribute("LoadoutOpen") == true
end

local function hitboxSize(part: BasePart): Vector3
	local std = (CombatConfig :: any).StandardHitbox
	local s = if type(std) == "table" then std[part.Name] else nil
	return if typeof(s) == "Vector3" then s else part.Size
end

-- Расстояние от луча (origin, unit dir) до бокса + ближайшая точка бокса и параметр t на луче.
-- Чередующиеся проекции луч ↔ бокс (выпуклые множества) — 3 итерации хватает с запасом.
local function rayBox(origin: Vector3, dir: Vector3, cf: CFrame, size: Vector3): (number, Vector3, number)
	local o = cf:PointToObjectSpace(origin)
	local d = cf:VectorToObjectSpace(dir)
	local h = size * 0.5
	local t = math.max(0, -o:Dot(d))
	local q = Vector3.zero
	for _ = 1, 3 do
		local p = o + d * t
		q = Vector3.new(math.clamp(p.X, -h.X, h.X), math.clamp(p.Y, -h.Y, h.Y), math.clamp(p.Z, -h.Z, h.Z))
		t = math.max(0, (q - o):Dot(d))
	end
	return (o + d * t - q).Magnitude, cf:PointToWorldSpace(q), t
end

-- Ближайшая к лучу точка хитбокса модели в пределах допуска, или nil.
local function aimPointOn(model: Model, origin: Vector3, dir: Vector3): Vector3?
	local cfg = CombatConfig.AutoThrow
	local tanDeg = math.tan(math.rad(cfg.AimRadiusDeg))
	local best: Vector3? = nil
	local bestDist = math.huge
	for _, child in model:GetChildren() do
		-- части тела = прямые BasePart-дети модели, как у сервера (HitboxHistory): аксессуары не ловят нож
		if child:IsA("BasePart") then
			local part = child
			local dist, point, t = rayBox(origin, dir, part.CFrame, hitboxSize(part))
			if t > 0 and t <= cfg.MaxDistance then
				local tol = math.max(cfg.AimRadius, t * tanDeg)
				if dist <= tol and dist < bestDist then
					best, bestDist = point, dist
				end
			end
		end
	end
	return best
end

local function visible(from: Vector3, to: Vector3, model: Model): boolean
	local ignore: { Instance } = { model }
	if player.Character then
		table.insert(ignore, player.Character)
	end
	local fx = workspace:FindFirstChild(CombatConfig.ClientFxFolder)
	if fx then
		table.insert(ignore, fx)
	end
	if workspace.CurrentCamera then
		table.insert(ignore, workspace.CurrentCamera)
	end
	losParams.FilterDescendantsInstances = ignore
	return workspace:Raycast(from, to - from, losParams) == nil
end

local function findTarget(camera: CFrame): Model?
	local origin, dir = camera.Position, camera.LookVector
	local maxD = CombatConfig.AutoThrow.MaxDistance
	local skipInv = CombatConfig.AutoThrow.SkipInvulnerable
	local localChar = player.Character
	for _, model in candidates do
		if model ~= localChar and model.Parent and Participants.isAlive(model) and Relation.isEnemy(model) then
			local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
			local rel = if root then root.Position - origin else nil
			-- грубая отсечка: позади камеры или дальше MaxDistance (+ запас на размер тела)
			if rel and rel:Dot(dir) > 0 and rel.Magnitude <= maxD + 4 then
				if not (skipInv and model:GetAttribute(CombatConfig.InvulnerableAttribute) == true) then
					local point = aimPointOn(model, origin, dir)
					if point and visible(origin, point, model) then
						return model
					end
				end
			end
		end
	end
	return nil
end

-- Каждый кадр из CombatClient.
function AutoThrow.update(camera: CFrame, now: number, device: Device)
	if not enabledFor(device) or blocked() then
		onSince, target = nil, nil
		return
	end
	if now - lastList >= LIST_PERIOD then
		lastList = now
		candidates = Participants.listAlive()
	end
	target = findTarget(camera)
	if target then
		lastOn = now
		onSince = onSince or now
	elseif onSince and now - lastOn > CombatConfig.AutoThrow.ReleaseGrace then
		onSince = nil
	end
end

-- Можно бросать: прицел на враге дольше Delay (задержка реакции против случайных касаний).
function AutoThrow.wants(now: number): boolean
	local since = onSince
	return since ~= nil and now - since >= CombatConfig.AutoThrow.Delay
end

function AutoThrow.target(): Model?
	return target
end

-- Включён ли авто-бросок для устройства (UI прячет кнопку броска).
function AutoThrow.enabledFor(device: Device): boolean
	return enabledFor(device)
end

function AutoThrow.reset()
	onSince, target = nil, nil
end

return AutoThrow
