--!strict
-- Поиск поверхностей для паркура лучами: пол, стена сбоку, препятствие/уступ впереди.
-- Любая подходящая поверхность (Probe.AnySurface) + теги CollectionService как приоритет/исключения.
-- Работает и на клиенте (игрок), и на сервере (боты). Лучей мало: только когда состояние их требует.

local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MovementConfig = require(ReplicatedStorage.shared.config.MovementConfig)
local ParkourMath = require(script.Parent.ParkourMath)
local Types = require(script.Parent.ParkourTypes)

type Body = Types.Body
type WallHit = Types.WallHit
type Ledge = Types.Ledge

local PROBE = MovementConfig.Probe
local TAGS = MovementConfig.Tags
local UP = Vector3.yAxis
local WALL_FACE_MAX_Y = 0.5 -- нормаль грани препятствия: круче этого — «стена», а не пандус
local FACE_INSET = 0.35 -- studs внутрь препятствия при поиске верха

local ParkourProbe = {}
ParkourProbe.__index = ParkourProbe

export type Probe = typeof(setmetatable(
	{} :: {
		params: RaycastParams,
	},
	ParkourProbe
))

function ParkourProbe.new(character: Model): Probe
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true -- триггеры, VFX и визуальные ножи не мешают
	params.IgnoreWater = true
	-- Лучи видят мир как корпус персонажа: трупы-рэгдоллы не пол, не стена и не уступ (CharacterCollision).
	local group = MovementConfig.CharacterCollisionGroup
	local ok, registered = pcall(PhysicsService.IsCollisionGroupRegistered, PhysicsService, group)
	if ok and registered then
		params.CollisionGroup = group
	end
	return setmetatable({ params = params }, ParkourProbe)
end

-- Тег на самой части или на модели-предке (builder может пометить целую модель).
local function hasTag(inst: Instance, tag: string): boolean
	if CollectionService:HasTag(inst, tag) then
		return true
	end
	local model = inst:FindFirstAncestorOfClass("Model")
	return model ~= nil and CollectionService:HasTag(model, tag)
end
ParkourProbe.hasTag = hasTag

local function isCharacterPart(inst: Instance): boolean
	local model = inst:FindFirstAncestorOfClass("Model")
	return model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
end

-- Можно ли использовать поверхность для действия (allowTag — приоритет, denyTag — исключение).
function ParkourProbe.surfaceOk(inst: Instance, allowTag: string, denyTag: string): boolean
	if not inst:IsA("BasePart") then
		return false
	end
	if hasTag(inst, TAGS.NoParkour) or hasTag(inst, denyTag) then
		return false
	end
	if PROBE.IgnoreCharacters and isCharacterPart(inst) then
		return false
	end
	return PROBE.AnySurface or hasTag(inst, allowTag)
end

function ParkourProbe.feetY(body: Body): number
	return body.root.Position.Y - body.rootHalf - body.hip
end

function ParkourProbe.standOffset(body: Body): number
	return body.rootHalf + body.hip
end

function ParkourProbe.cast(self: Probe, origin: Vector3, direction: Vector3): RaycastResult?
	return workspace:Raycast(origin, direction, self.params)
end

-- Пол под ногами: результат луча и расстояние от ног до пола (может быть < 0 на ступеньке).
function ParkourProbe.ground(self: Probe, body: Body): (RaycastResult?, number)
	local length = body.rootHalf + body.hip + PROBE.GroundExtra + 6
	local hit = self:cast(body.root.Position, -UP * length)
	if not hit then
		return nil, math.huge
	end
	return hit, ParkourProbe.feetY(body) - hit.Position.Y
end

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-4 then f.Unit else Vector3.zero
end
ParkourProbe.flat = flat

-- Стена сбоку для бега по стене. forward — горизонтальное направление движения.
function ParkourProbe.wall(self: Probe, body: Body, forward: Vector3): WallHit?
	local cfg = MovementConfig.WallRun
	local right = forward:Cross(UP)
	local origin = body.root.Position
	local best: WallHit? = nil
	local bestDist = math.huge
	for _, side in { 1, -1 } do
		local sideDir = right * side
		-- Прямо вбок и по диагонали вперёд: ловим стену чуть раньше касания.
		for _, dir in { sideDir, (sideDir + forward * 0.6).Unit } do
			local hit = self:cast(origin, dir * cfg.CheckDistance)
			if hit and math.abs(hit.Normal.Y) <= cfg.MaxNormalY and hit.Distance < bestDist then
				if ParkourProbe.surfaceOk(hit.Instance, TAGS.WallRunnable, TAGS.NoWallRun) then
					bestDist = hit.Distance
					best = {
						instance = hit.Instance :: BasePart,
						position = hit.Position,
						normal = flat(hit.Normal),
						side = side,
					}
				end
			end
		end
	end
	return best
end

-- Стена всё ещё рядом (во время бега по ней). Возвращает обновлённую нормаль (изогнутые стены).
function ParkourProbe.wallStill(self: Probe, body: Body, normal: Vector3): RaycastResult?
	local cfg = MovementConfig.WallRun
	local hit = self:cast(body.root.Position, -normal * (cfg.CheckDistance + 0.6))
	if not hit or math.abs(hit.Normal.Y) > cfg.MaxNormalY or flat(hit.Normal):Dot(normal) < 0.7 then
		return nil
	end
	if not ParkourProbe.surfaceOk(hit.Instance, TAGS.WallRunnable, TAGS.NoWallRun) then
		return nil
	end
	return hit
end

-- Передняя грань препятствия: лучи вперёд на трёх высотах, первая подходящая (снизу вверх).
local function findFace(self: Probe, body: Body, forward: Vector3, distance: number): (RaycastResult?, Vector3)
	local feet = ParkourProbe.feetY(body)
	local pos = body.root.Position
	local heights = { feet + MovementConfig.Vault.MinHeight * 0.8, pos.Y, pos.Y + body.rootHalf + 1.5 }
	for _, y in heights do
		local origin = Vector3.new(pos.X, y, pos.Z)
		local hit = self:cast(origin, forward * distance)
		if hit and math.abs(hit.Normal.Y) < WALL_FACE_MAX_Y then
			return hit, origin
		end
	end
	return nil, pos
end

-- Препятствие достаточно широкое (не столбик/декор): лучи слева и справа от центрального тоже упираются в грань.
local function wideEnough(self: Probe, origin: Vector3, forward: Vector3, distance: number): boolean
	local half = PROBE.MinFaceWidth * 0.5
	if half <= 0 then
		return true
	end
	local side = forward:Cross(UP)
	if side.Magnitude < 1e-3 then
		return true
	end
	side = side.Unit
	for _, s in { 1, -1 } do
		local hit = self:cast(origin + side * (half * s), forward * (distance + 0.5))
		if not hit or math.abs(hit.Normal.Y) >= WALL_FACE_MAX_Y then
			return false
		end
	end
	return true
end

-- Свободно ли пространство по пути корня (сфера).
function ParkourProbe.clear(self: Probe, from: Vector3, to: Vector3): boolean
	local delta = to - from
	if delta.Magnitude < 1e-3 then
		return true
	end
	return workspace:Spherecast(from, PROBE.SphereRadius, delta, self.params) == nil
end

-- Толщина препятствия: луч назад от точки за ним, чуть ниже верха.
local function measureDepth(self: Probe, face: Vector3, forward: Vector3, topY: number, maxDepth: number): number
	local probeY = topY - 0.25
	local beyond = Vector3.new(face.X, probeY, face.Z) + forward * (maxDepth + 0.5)
	local back = self:cast(beyond, -forward * (maxDepth + 0.5))
	if not back then
		return math.huge -- точка «за» внутри препятствия: это уступ, а не стенка
	end
	return (maxDepth + 0.5) - back.Distance
end

local function rulesFor(inst: Instance, minHeight: number?, climbMin: number?)
	local vault = MovementConfig.Vault
	local climb = MovementConfig.Climb
	local vaultMin = minHeight or vault.MinHeight
	local cMin = climbMin or climb.MinHeight
	if hasTag(inst, TAGS.Climbable) then
		cMin = math.min(cMin, vaultMin) -- размеченный уступ можно брать и пониже
	end
	local vaultMax = if hasTag(inst, TAGS.Vaultable) then vault.TaggedMaxHeight else vault.MaxHeight
	local climbMax = if hasTag(inst, TAGS.Climbable) then climb.TaggedMaxHeight else climb.MaxHeight
	if hasTag(inst, TAGS.NoVault) then
		vaultMax = -1
	end
	if hasTag(inst, TAGS.NoClimb) then
		climbMax = -1
	end
	return { vaultMin = vaultMin, vaultMax = vaultMax, vaultMaxDepth = vault.MaxDepth, climbMax = climbMax, climbMin = cMin }
end

-- Препятствие/уступ впереди. maxHeight — предел для этого вызова (земля, воздух, авто-перелаз).
-- minHeight / climbMin — нижние пороги (nil — Vault.MinHeight / Climb.MinHeight).
function ParkourProbe.ledge(
	self: Probe,
	body: Body,
	forward: Vector3,
	distance: number,
	maxHeight: number,
	minHeight: number?,
	climbMin: number?
): Ledge?
	local face, faceOrigin = findFace(self, body, forward, distance)
	if not face then
		return nil
	end
	local inst = face.Instance
	if not inst:IsA("BasePart") or hasTag(inst, TAGS.NoParkour) or (PROBE.IgnoreCharacters and isCharacterPart(inst)) then
		return nil
	end
	local feet = ParkourProbe.feetY(body)
	local inward = -flat(face.Normal)
	if inward.Magnitude < 0.5 then
		return nil
	end
	local tagged = hasTag(inst, TAGS.Vaultable) or hasTag(inst, TAGS.Climbable)
	if not tagged and not wideEnough(self, faceOrigin, forward, distance) then
		return nil
	end
	local topOrigin = Vector3.new(face.Position.X, feet + maxHeight + 0.5, face.Position.Z) + inward * FACE_INSET
	local top = self:cast(topOrigin, -UP * (maxHeight + 0.5))
	if not top or top.Normal.Y < MovementConfig.Climb.MinTopNormalY or top.Position.Y < face.Position.Y then
		return nil
	end
	local height = top.Position.Y - feet
	local rules = rulesFor(top.Instance, minHeight, climbMin)
	local depth = measureDepth(self, face.Position, inward, top.Position.Y, MovementConfig.Vault.MaxDepth)
	local kind = ParkourMath.classifyObstacle(height, depth, rules)
	if kind == "None" or height > maxHeight then
		return nil
	end
	if not PROBE.AnySurface then
		local tag = if kind == "Vault" then TAGS.Vaultable else TAGS.Climbable
		if not hasTag(top.Instance, tag) then
			return nil
		end
	end
	local ledge: Ledge = {
		kind = kind,
		instance = top.Instance :: BasePart,
		forward = inward,
		facePoint = face.Position,
		topY = top.Position.Y,
		height = height,
		depth = depth,
		landY = nil,
	}
	return if ParkourProbe.validatePath(self, body, ledge) then ledge else nil
end

-- Проверка места: над верхом можно встать (Climb) / пролезть (Vault), путь корня свободен.
function ParkourProbe.validatePath(self: Probe, body: Body, ledge: Ledge): boolean
	local stand = ParkourProbe.standOffset(body)
	local start = body.root.Position
	local over = Vector3.new(ledge.facePoint.X, 0, ledge.facePoint.Z) + ledge.forward * FACE_INSET
	if ledge.kind == "Climb" then
		local topPoint = Vector3.new(over.X, ledge.topY + 0.05, over.Z)
		if self:cast(topPoint, UP * PROBE.StandHeight) then
			return false
		end
		local liftY = ledge.topY + stand
		return self:clear(start, Vector3.new(start.X, liftY, start.Z))
	end
	local apexY = ledge.topY + body.rootHalf + MovementConfig.Vault.ApexClearance
	local apex = Vector3.new(over.X, apexY, over.Z)
	if not self:clear(Vector3.new(start.X, math.max(start.Y, apexY), start.Z), apex) then
		return false
	end
	-- Пол за препятствием (если нет — приземлимся в воздухе, это нормально).
	local farX = over + ledge.forward * (ledge.depth + 1.6)
	local landHit = self:cast(Vector3.new(farX.X, ledge.topY + 0.5, farX.Z), -UP * (ledge.height + MovementConfig.Vault.LandSearch))
	ledge.landY = if landHit then landHit.Position.Y else nil
	return true
end

return ParkourProbe
