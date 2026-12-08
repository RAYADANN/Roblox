--!strict
-- World helpers for brainrot spawn / pose / ground (Instance-heavy).

local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local BrainrotConfig = require(ReplicatedStorage.shared.data.BrainrotConfig)
local BrainrotLogic = require(ReplicatedStorage.shared.util.BrainrotLogic)
local BrainrotPoseLogic = require(ReplicatedStorage.shared.util.BrainrotPoseLogic)

local BrainrotWorld = {}

local GROUP_BRAINROT = "Brainrot"
local GROUP_ZONE_ENV = "ZoneEnv"
local _groupsReady = false

local STRIP_CLASSES = {
    ParticleEmitter = true,
    Fire = true,
    Smoke = true,
    Sparkles = true,
    Trail = true,
    Beam = true,
    PointLight = true,
    SpotLight = true,
    SurfaceLight = true,
    Highlight = true,
    Script = true,
    LocalScript = true,
    AnimationController = true,
    Animator = true,
    Animation = true,
}

local sharedRayParams = RaycastParams.new()
sharedRayParams.FilterType = Enum.RaycastFilterType.Exclude

function BrainrotWorld.ensureCollisionGroups()
    if _groupsReady then
        return
    end
    _groupsReady = true
    pcall(function()
        PhysicsService:RegisterCollisionGroup(GROUP_BRAINROT)
        PhysicsService:RegisterCollisionGroup(GROUP_ZONE_ENV)
        PhysicsService:CollisionGroupSetCollidable(GROUP_BRAINROT, GROUP_ZONE_ENV, false)
    end)
end

--- Zone Env/Environment props: no collision with brainrot agents.
function BrainrotWorld.tagZoneEnv(zone: Folder)
    BrainrotWorld.ensureCollisionGroups()
    local env = zone:FindFirstChild("Env") or zone:FindFirstChild("Environment")
    if not env then
        return
    end
    for _, d in env:GetDescendants() do
        if d:IsA("BasePart") then
            d.CollisionGroup = GROUP_ZONE_ENV
        end
    end
end

local function collectEnvFolders(): { Instance }
    local list: { Instance } = {}
    for _, zones in BaseLayout.getAllZonesFolders() do
        for _, zone in zones:GetChildren() do
            if zone:IsA("Folder") then
                local env = zone:FindFirstChild("Env") or zone:FindFirstChild("Environment")
                if env then
                    table.insert(list, env)
                end
            end
        end
    end
    return list
end

function BrainrotWorld.getTemplatesRoot(): Folder?
    local stored = ServerStorage:FindFirstChild("BrainrotGroups")
    if stored and stored:IsA("Folder") then
        return stored
    end
    local preview = ServerStorage:FindFirstChild("BrainrotGroupsPreview")
        or workspace:FindFirstChild("BrainrotGroupsPreview")
    if preview and preview:IsA("Folder") then
        local copy = preview:Clone()
        copy.Name = "BrainrotGroups"
        for _, d in copy:GetDescendants() do
            if d:IsA("BasePart") and string.sub(d.Name, 1, 1) == "_" then
                d:Destroy()
            end
        end
        for _, child in copy:GetChildren() do
            if not child:IsA("Folder") then
                child:Destroy()
            end
        end
        copy.Parent = ServerStorage
        return copy
    end
    return nil
end

function BrainrotWorld.zoneFloorBounds(zone: Folder): (Vector3, Vector3, number)
    local floor = zone:FindFirstChild("Floor")
    local minV: Vector3? = nil
    local maxV: Vector3? = nil
    local floorY = 40
    if floor then
        for _, p in floor:GetDescendants() do
            if p:IsA("BasePart") then
                floorY = p.Position.Y + p.Size.Y * 0.5
                local cf = p.CFrame
                local size = p.Size
                local corners = {
                    cf * Vector3.new(size.X * 0.5, 0, size.Z * 0.5),
                    cf * Vector3.new(-size.X * 0.5, 0, size.Z * 0.5),
                    cf * Vector3.new(size.X * 0.5, 0, -size.Z * 0.5),
                    cf * Vector3.new(-size.X * 0.5, 0, -size.Z * 0.5),
                }
                for _, c in corners do
                    if not minV or not maxV then
                        minV = c
                        maxV = c
                    else
                        minV = Vector3.new(
                            math.min(minV.X, c.X),
                            math.min(minV.Y, c.Y),
                            math.min(minV.Z, c.Z)
                        )
                        maxV = Vector3.new(
                            math.max(maxV.X, c.X),
                            math.max(maxV.Y, c.Y),
                            math.max(maxV.Z, c.Z)
                        )
                    end
                end
            end
        end
    end
    if not minV or not maxV then
        local egg = zone:FindFirstChild("EggSpawn")
        local center = if egg and egg:IsA("BasePart") then egg.Position else Vector3.zero
        minV = center - Vector3.new(20, 0, 20)
        maxV = center + Vector3.new(20, 0, 20)
        floorY = center.Y
    end
    return minV, maxV, floorY
end

function BrainrotWorld.randomPointInBounds(minV: Vector3, maxV: Vector3, pad: number): Vector3
    local x = BrainrotLogic.randomInRange(minV.X, maxV.X, pad, math.random)
    local z = BrainrotLogic.randomInRange(minV.Z, maxV.Z, pad, math.random)
    return Vector3.new(x, 0, z)
end

local function stripHeavy(root: Instance)
    local toDestroy: { Instance } = {}
    for _, d in root:GetDescendants() do
        if STRIP_CLASSES[d.ClassName] then
            table.insert(toDestroy, d)
        end
    end
    for _, d in toDestroy do
        d:Destroy()
    end
end

function BrainrotWorld.getMeshBox(model: Model): BasePart?
    return BrainrotPoseLogic.getMeshBox(model)
end

export type PrepareOpts = {
    -- Keep particles / trails / lights (hatched mutants). Default strips for wander perf.
    keepFx: boolean?,
    -- Zone wanderers: stay loaded for all clients (no StreamingMesh delay).
    alwaysLoaded: boolean?,
}

function BrainrotWorld.prepareClone(model: Model, opts: PrepareOpts?)
    local keepFx = opts ~= nil and opts.keepFx == true
    local alwaysLoaded = opts ~= nil and opts.alwaysLoaded == true
    if not keepFx then
        stripHeavy(model)
    end
    local box = BrainrotWorld.getMeshBox(model)
    if box then
        model.PrimaryPart = box
    end
    BrainrotWorld.ensureCollisionGroups()
    for _, d in model:GetDescendants() do
        if d:IsA("BasePart") then
            d.Anchored = true
            d.CanCollide = false
            d.CanTouch = false
            d.CanQuery = false
            d.CastShadow = false
            d.Massless = true
            d.CollisionGroup = GROUP_BRAINROT
        end
    end
    pcall(function()
        if alwaysLoaded then
            (model :: any).LevelOfDetail = Enum.ModelLevelOfDetail.Disabled;
            (model :: any).ModelStreamingMode = Enum.ModelStreamingMode.Persistent
        else
            (model :: any).LevelOfDetail = Enum.ModelLevelOfDetail.StreamingMesh
        end
    end)
end

--[[
	Resolve a hero model from ReplicatedStorage.BrainrotPack/{Mutation}.
	Falls back to Normal if the mutated variant is missing.
]]
function BrainrotWorld.findPackHero(
    baseHeroName: string,
    mutationFolder: string,
    modelName: string
): Model?
    local pack = ReplicatedStorage:FindFirstChild("BrainrotPack")
    if not (pack and pack:IsA("Folder")) then
        return nil
    end
    local folder = pack:FindFirstChild(mutationFolder)
    if folder and folder:IsA("Folder") then
        local named = folder:FindFirstChild(modelName)
        if named and named:IsA("Model") then
            return named
        end
    end
    if mutationFolder ~= "Normal" then
        local normal = pack:FindFirstChild("Normal")
        if normal and normal:IsA("Folder") then
            local fallback = normal:FindFirstChild(baseHeroName)
            if fallback and fallback:IsA("Model") then
                return fallback
            end
        end
    end
    return nil
end

function BrainrotWorld.meshBoxBottomY(box: BasePart): number
    return BrainrotPoseLogic.meshBoxBottomY(box)
end

function BrainrotWorld.measurePivotBottomOffset(model: Model, box: BasePart): number
    return BrainrotPoseLogic.measurePivotBottomOffset(model, box)
end

function BrainrotWorld.rayGround(
    position: Vector3,
    model: Model,
    fallbackY: number
): (boolean, number)
    local list: { Instance } = { model }
    local brainrots = workspace:FindFirstChild("Brainrots")
    if brainrots then
        table.insert(list, brainrots)
    end
    local hatched = BaseLayout.findRuntimeFolder("HatchedHeroes")
    if hatched then
        table.insert(list, hatched)
    end
    local planted = BaseLayout.findRuntimeFolder("PlantedEggs")
    if planted then
        table.insert(list, planted)
    end
    -- Env props are not walkable ground (agents used to stand on them, then fall).
    for _, env in collectEnvFolders() do
        table.insert(list, env)
    end
    sharedRayParams.FilterDescendantsInstances = list
    local originY = math.max(position.Y + BrainrotConfig.GroundRayHeight, fallbackY + 20)
    local origin = Vector3.new(position.X, originY, position.Z)
    local depth = originY - fallbackY + BrainrotConfig.GroundRayDepth
    local result = workspace:Raycast(origin, Vector3.new(0, -depth, 0), sharedRayParams)
    if result then
        return true, result.Position.Y
    end
    return false, fallbackY
end

function BrainrotWorld.baseForwardFlat(baseRot: CFrame): Vector3
    return BrainrotPoseLogic.baseForwardFlat(baseRot)
end

function BrainrotWorld.setModelPose(
    model: Model,
    baseRot: CFrame,
    yaw: number,
    pivotBottomOffset: number,
    x: number,
    groundY: number,
    z: number
)
    local pivotY = BrainrotPoseLogic.pivotYForGround(groundY, pivotBottomOffset)
    model:PivotTo(CFrame.new(x, pivotY, z) * CFrame.Angles(0, yaw, 0) * baseRot)
end

function BrainrotWorld.createExclaim(model: Model): BillboardGui
    local bb = Instance.new("BillboardGui")
    bb.Name = "BrainrotExclaim"
    bb.Size = UDim2.fromOffset(60, 60)
    bb.StudsOffset = Vector3.new(0, BrainrotConfig.ExclaimHeight, 0)
    bb.AlwaysOnTop = true
    bb.MaxDistance = 120
    bb.Adornee = model.PrimaryPart
    bb.Parent = model

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.Text = BrainrotConfig.ExclaimText
    label.TextScaled = true
    label.Font = Enum.Font.GothamBlack
    label.TextColor3 = Color3.fromRGB(255, 220, 50)
    label.TextStrokeTransparency = 0.2
    label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    label.Parent = bb
    return bb
end

function BrainrotWorld.getRespawnPosition(): Vector3
    local respawn = BaseLayout.getRespawn()
    if respawn then
        return respawn.Position
    end
    local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
    if spawn then
        return spawn.Position
    end
    return Vector3.new(0, 40, 0)
end

function BrainrotWorld.parkPreviewFolders()
    for _, name in { "BrainrotGroupsPreview", "BrainrotAnimalsPreview", "BrainrotPack" } do
        local inst = workspace:FindFirstChild(name)
        if inst then
            local old = ServerStorage:FindFirstChild(name)
            if old then
                old:Destroy()
            end
            inst.Parent = ServerStorage
        end
    end
end

--- Clone templates into ReplicatedStorage for client hatch reveal.
function BrainrotWorld.publishClientTemplates()
    local templates = BrainrotWorld.getTemplatesRoot()
    if not templates then
        return
    end
    local assets = ReplicatedStorage:FindFirstChild("GameAssets")
    if not (assets and assets:IsA("Folder")) then
        assets = Instance.new("Folder")
        assets.Name = "GameAssets"
        assets.Parent = ReplicatedStorage
    end
    local existing = assets:FindFirstChild("BrainrotGroups")
    if existing then
        existing:Destroy()
    end
    local copy = templates:Clone()
    copy.Name = "BrainrotGroups"
    copy.Parent = assets
end

function BrainrotWorld.pickTemplates(
    templates: Folder,
    groupIndex: number,
    count: number,
    allowedNames: { string }?
): { Model }
    local group = templates:FindFirstChild("Group" .. groupIndex)
    if not (group and group:IsA("Folder")) then
        return {}
    end
    local allow: { [string]: boolean }? = nil
    if allowedNames then
        allow = {}
        for _, name in allowedNames do
            allow[name] = true
        end
    end
    local pool: { Model } = {}
    for _, child in group:GetChildren() do
        if child:IsA("Model") and (allow == nil or allow[child.Name]) then
            table.insert(pool, child)
        end
    end
    if #pool == 0 then
        return {}
    end
    for i = #pool, 2, -1 do
        local j = math.random(i)
        pool[i], pool[j] = pool[j], pool[i]
    end
    local picked: { Model } = {}
    for i = 1, math.min(count, #pool) do
        table.insert(picked, pool[i])
    end
    while #picked < count do
        table.insert(picked, pool[math.random(#pool)])
    end
    return picked
end

return BrainrotWorld
