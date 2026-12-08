--!strict
-- Idle / wander for hatched heroes on each claimed Base.EggPlace.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] ReplicatedStorage.Packages missing — wally install + reconnect Rojo")
local Trove = require(Packages.Trove)

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local BrainrotConfig = require(ReplicatedStorage.shared.data.BrainrotConfig)
local BrainrotLogic = require(ReplicatedStorage.shared.util.BrainrotLogic)
local BrainrotWorld = require(script.Parent.BrainrotWorld)

export type PenWanderManager = {
    start: (self: PenWanderManager) -> (),
    destroy: (self: PenWanderManager) -> (),
}

type Agent = {
    model: Model,
    baseRot: CFrame,
    baseForward: Vector3,
    yaw: number,
    pivotBottomOffset: number,
    floorY: number,
    boundsMin: Vector3,
    boundsMax: Vector3,
    state: "Idle" | "Wander",
    targetPos: Vector3?,
    idleUntil: number,
}

local WALK_SPEED = BrainrotConfig.WalkSpeed * 0.85
local TURN_SPEED = BrainrotConfig.TurnSpeed
local IDLE_MIN = BrainrotConfig.IdleMin
local IDLE_MAX = BrainrotConfig.IdleMax
local ARRIVE = BrainrotConfig.ArriveDistance
local PAD = 2.5

local PenWanderManager = {}
PenWanderManager.__index = PenWanderManager

local function eggPlaceBounds(part: BasePart): (Vector3, Vector3, number)
    local cf = part.CFrame
    local size = part.Size
    local topY = part.Position.Y + size.Y * 0.5
    local corners = {
        cf * Vector3.new(size.X * 0.5, size.Y * 0.5, size.Z * 0.5),
        cf * Vector3.new(-size.X * 0.5, size.Y * 0.5, size.Z * 0.5),
        cf * Vector3.new(size.X * 0.5, size.Y * 0.5, -size.Z * 0.5),
        cf * Vector3.new(-size.X * 0.5, size.Y * 0.5, -size.Z * 0.5),
    }
    local minV = corners[1]
    local maxV = corners[1]
    for i = 2, #corners do
        local c = corners[i]
        minV = Vector3.new(math.min(minV.X, c.X), math.min(minV.Y, c.Y), math.min(minV.Z, c.Z))
        maxV = Vector3.new(math.max(maxV.X, c.X), math.max(maxV.Y, c.Y), math.max(maxV.Z, c.Z))
    end
    return minV, maxV, topY
end

local function pose(agent: Agent, x: number, groundY: number, z: number)
    BrainrotWorld.setModelPose(
        agent.model,
        agent.baseRot,
        agent.yaw,
        agent.pivotBottomOffset,
        x,
        groundY,
        z
    )
end

local function eggPlaceForHero(hero: Model): BasePart?
    local ownerId = hero:GetAttribute("OwnerUserId")
    if typeof(ownerId) == "number" then
        local base = BaseLayout.getForUserId(ownerId)
        if base then
            local place = BaseLayout.getEggPlace(base)
            if place then
                return place
            end
        end
    end
    local ancestor = BaseLayout.findBaseAncestor(hero)
    if ancestor then
        return BaseLayout.getEggPlace(ancestor)
    end
    return BaseLayout.getEggPlace()
end

function PenWanderManager.new(): PenWanderManager
    local self = setmetatable({
        _trove = Trove.new(),
        _agents = {} :: { [Model]: Agent },
        _boundFolders = {} :: { [Folder]: boolean },
    }, PenWanderManager) :: any
    return self :: PenWanderManager
end

function PenWanderManager:_applyBounds(agent: Agent)
    local place = eggPlaceForHero(agent.model)
    if not place then
        return
    end
    local minV, maxV, topY = eggPlaceBounds(place)
    agent.boundsMin = minV
    agent.boundsMax = maxV
    agent.floorY = topY
end

function PenWanderManager:_register(hero: Model)
    if self._agents[hero] then
        return
    end
    if hero:GetAttribute("Hatched") ~= true then
        return
    end
    local box = BrainrotWorld.getMeshBox(hero)
    if not box then
        return
    end
    hero.PrimaryPart = box
    local baseRot = hero:GetPivot().Rotation
    local bottom = BrainrotWorld.measurePivotBottomOffset(hero, box)
    local forward = BrainrotWorld.baseForwardFlat(baseRot)
    local now = os.clock()
    local agent: Agent = {
        model = hero,
        baseRot = baseRot,
        baseForward = forward,
        yaw = 0,
        pivotBottomOffset = bottom,
        floorY = 40,
        boundsMin = Vector3.zero,
        boundsMax = Vector3.zero,
        state = "Idle",
        targetPos = nil,
        idleUntil = now + IDLE_MIN + math.random() * (IDLE_MAX - IDLE_MIN),
    }
    self:_applyBounds(agent)
    self._agents[hero] = agent
    local pos = hero:GetPivot().Position
    pose(agent, pos.X, agent.floorY, pos.Z)
end

function PenWanderManager:_unregister(hero: Model)
    self._agents[hero] = nil
end

function PenWanderManager:_bindFolder(folder: Folder)
    if self._boundFolders[folder] then
        return
    end
    self._boundFolders[folder] = true
    for _, child in folder:GetChildren() do
        if child:IsA("Model") then
            self:_register(child)
        end
    end
    self._trove:Connect(folder.ChildAdded, function(child)
        if child:IsA("Model") then
            task.defer(function()
                self:_register(child)
            end)
        end
    end)
    self._trove:Connect(folder.ChildRemoved, function(child)
        if child:IsA("Model") then
            self:_unregister(child)
        end
    end)
end

function PenWanderManager:_bindAllFolders()
    for _, base in BaseLayout.getAll() do
        local folder = BaseLayout.ensureRuntimeFolder("HatchedHeroes", base)
        self:_bindFolder(folder)
    end
    for _, folder in BaseLayout.findAllRuntimeFolders("HatchedHeroes") do
        self:_bindFolder(folder)
    end
end

function PenWanderManager:_stepAgent(agent: Agent, dt: number)
    local model = agent.model
    if not model.Parent then
        self._agents[model] = nil
        return
    end
    self:_applyBounds(agent)

    local pos = model:GetPivot().Position
    local now = os.clock()

    local function faceToward(toPos: Vector3)
        local desired = BrainrotLogic.yawToFace(
            agent.baseForward.X,
            agent.baseForward.Z,
            pos.X,
            pos.Z,
            toPos.X,
            toPos.Z
        )
        agent.yaw = BrainrotLogic.blendYaw(agent.yaw, desired, TURN_SPEED * dt)
    end

    if agent.state == "Idle" then
        pose(agent, pos.X, agent.floorY, pos.Z)
        if now >= agent.idleUntil then
            agent.state = "Wander"
            local p = BrainrotWorld.randomPointInBounds(agent.boundsMin, agent.boundsMax, PAD)
            agent.targetPos = Vector3.new(p.X, agent.floorY, p.Z)
        end
        return
    end

    local target = agent.targetPos
    if not target then
        agent.state = "Idle"
        agent.idleUntil = now + IDLE_MIN
        return
    end

    local flat = Vector3.new(target.X - pos.X, 0, target.Z - pos.Z)
    local dist = flat.Magnitude
    if dist <= ARRIVE then
        agent.state = "Idle"
        agent.targetPos = nil
        agent.idleUntil = now + IDLE_MIN + math.random() * (IDLE_MAX - IDLE_MIN)
        return
    end

    faceToward(target)
    local step = math.min(WALK_SPEED * dt, dist)
    local dir = flat.Unit
    pose(agent, pos.X + dir.X * step, agent.floorY, pos.Z + dir.Z * step)
end

function PenWanderManager:start()
    self:_bindAllFolders()
    self._trove:Connect(Workspace.ChildAdded, function()
        task.defer(function()
            self:_bindAllFolders()
        end)
    end)

    self._trove:Connect(RunService.Heartbeat, function(dt)
        for _, agent in self._agents do
            self:_stepAgent(agent, dt)
        end
    end)
end

function PenWanderManager:destroy()
    self._trove:Destroy()
    table.clear(self._agents)
    table.clear(self._boundFolders)
end

return PenWanderManager
