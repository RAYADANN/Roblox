--!strict

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] ReplicatedStorage.Packages missing — wally install + reconnect Rojo")
local Trove = require(Packages.Trove)

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local BrainrotConfig = require(ReplicatedStorage.shared.data.BrainrotConfig)
local BrainrotLogic = require(ReplicatedStorage.shared.util.BrainrotLogic)
local BrainrotSpawn = require(script.Parent.BrainrotSpawn)
local BrainrotWorld = require(script.Parent.BrainrotWorld)
local CollapseLogic = require(ReplicatedStorage.shared.util.CollapseLogic)

export type Deps = {
    collapse: any,
}

export type BrainrotManager = {
    start: (self: BrainrotManager) -> (),
    rebuild: (
        self: BrainrotManager,
        smooth: boolean?,
        zoneIndices: { number }?,
        onlyZonesFolder: Folder?
    ) -> (),
    destroy: (self: BrainrotManager) -> (),
}

type ZoneInfo = {
    region: BrainrotLogic.ZoneRegion,
    eggPosition: Vector3,
}

type AgentState = "DropIn" | "Idle" | "Wander" | "Alert" | "Flee" | "Falling" | "Done"

type Agent = {
    model: Model,
    box: BasePart,
    zoneIndex: number,
    state: AgentState,
    targetPos: Vector3?,
    idleUntil: number,
    alertUntil: number,
    boundsMin: Vector3,
    boundsMax: Vector3,
    floorY: number,
    exclaim: BillboardGui?,
    thief: Player?,
    baseRot: CFrame,
    baseForward: Vector3,
    yaw: number,
    pivotBottomOffset: number,
    nextGroundCheckAt: number,
    dropStartAt: number,
    dropFromY: number,
    landX: number,
    landZ: number,
}

local BrainrotManager = {}
BrainrotManager.__index = BrainrotManager

local function clearExclaim(agent: Agent)
    if agent.exclaim then
        agent.exclaim:Destroy()
        agent.exclaim = nil
    end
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

function BrainrotManager.new(deps: Deps): BrainrotManager
    local self = setmetatable({
        _collapse = deps.collapse,
        _agents = {} :: { Agent },
        _folder = nil :: Folder?,
        _templates = nil :: Folder?,
        _zones = {} :: { [number]: ZoneInfo },
        _regions = {} :: { BrainrotLogic.ZoneRegion },
        _alertedZones = {} :: { [number]: boolean },
        _trove = Trove.new(),
        _agentsTrove = nil :: any,
    }, BrainrotManager) :: any
    return self :: BrainrotManager
end

function BrainrotManager:_ensureFolder(): Folder
    local existing = workspace:FindFirstChild("Brainrots")
    if existing and existing:IsA("Folder") then
        return existing
    end
    local folder = Instance.new("Folder")
    folder.Name = "Brainrots"
    folder.Parent = workspace
    return folder
end

function BrainrotManager:_clearAgents()
    if self._agentsTrove then
        self._agentsTrove:Destroy()
        self._agentsTrove = nil
    end
    table.clear(self._agents)
    if self._folder then
        for _, child in self._folder:GetChildren() do
            child:Destroy()
        end
    end
end

function BrainrotManager:_laneFolder(laneIndex: number): Folder
    local root = self:_ensureFolder()
    local name = "Lane" .. laneIndex
    local existing = root:FindFirstChild(name)
    if existing and existing:IsA("Folder") then
        return existing
    end
    local folder = Instance.new("Folder")
    folder.Name = name
    folder.Parent = root
    return folder
end

function BrainrotManager:_clearZoneAgents(zoneIndices: { number }, zonesFolder: Folder?)
    local laneIndex: number? = nil
    if zonesFolder then
        laneIndex = BaseLayout.getLaneIndex(BaseLayout.findBaseAncestor(zonesFolder))
    end
    local laneName = if laneIndex then "Lane" .. laneIndex else nil
    local doomed: { [number]: boolean } = {}
    for _, zoneIndex in zoneIndices do
        doomed[zoneIndex] = true
        self._alertedZones[zoneIndex] = nil
        if self._folder then
            if laneName == nil then
                local direct = self._folder:FindFirstChild("Zone" .. zoneIndex)
                if direct then
                    direct:Destroy()
                end
            end
            for _, laneFolder in self._folder:GetChildren() do
                if laneFolder:IsA("Folder") then
                    if laneName and laneFolder.Name ~= laneName then
                        continue
                    end
                    local folder = laneFolder:FindFirstChild("Zone" .. zoneIndex)
                    if folder then
                        folder:Destroy()
                    end
                end
            end
        end
    end
    local kept: { Agent } = {}
    for _, agent in self._agents do
        if doomed[agent.zoneIndex] then
            local onLane = if laneName == nil
                then true
                else (agent.model.Parent ~= nil and agent.model:FindFirstAncestor(laneName) ~= nil)
            if onLane then
                if agent.model.Parent then
                    agent.model:Destroy()
                end
            else
                table.insert(kept, agent)
            end
        else
            table.insert(kept, agent)
        end
    end
    self._agents = kept
end

function BrainrotManager:_registerZoneInfo(zone: Folder, zoneIndex: number)
    local minV, maxV, _floorY = BrainrotWorld.zoneFloorBounds(zone)
    local eggSpawn = zone:FindFirstChild("EggSpawn")
    local eggPosition = if eggSpawn and eggSpawn:IsA("BasePart")
        then eggSpawn.Position
        else Vector3.new((minV.X + maxV.X) * 0.5, minV.Y, (minV.Z + maxV.Z) * 0.5)
    local region: BrainrotLogic.ZoneRegion = {
        zoneIndex = zoneIndex,
        minX = minV.X,
        maxX = maxV.X,
        minZ = minV.Z,
        maxZ = maxV.Z,
    }
    -- Append every lane's zone AABB (do not overwrite — multi-base).
    table.insert(self._regions, region)
    self._zones[zoneIndex] = {
        region = region,
        eggPosition = eggPosition,
    }
end

function BrainrotManager:_rebuildAllRegions()
    table.clear(self._regions)
    table.clear(self._zones)
    for _, zones in BaseLayout.getAllZonesFolders() do
        for _, child in zones:GetChildren() do
            if child:IsA("Folder") and string.match(child.Name, "^Zone%d+$") then
                local zoneIndex = tonumber(string.match(child.Name, "%d+")) or 1
                BrainrotWorld.tagZoneEnv(child)
                self:_registerZoneInfo(child, zoneIndex)
            end
        end
    end
end

local function agentOnLane(agent: Agent, laneName: string): boolean
    return agent.model.Parent ~= nil and agent.model:FindFirstAncestor(laneName) ~= nil
end

local function pointInAgentBounds(agent: Agent, x: number, z: number, pad: number): boolean
    return x >= agent.boundsMin.X - pad
        and x <= agent.boundsMax.X + pad
        and z >= agent.boundsMin.Z - pad
        and z <= agent.boundsMax.Z + pad
end

function BrainrotManager:_spawnZone(
    zone: Folder,
    zoneIndex: number,
    smooth: boolean,
    staggerIndex: number
): number
    return BrainrotSpawn.spawnZone(
        self._agents,
        pose,
        zone,
        zoneIndex,
        self._templates :: Folder,
        self._folder :: Folder,
        self._agentsTrove,
        smooth,
        staggerIndex
    )
end

function BrainrotManager:rebuild(
    smooth: boolean?,
    zoneIndices: { number }?,
    onlyZonesFolder: Folder?
)
    local doSmooth = smooth == true
    self._folder = self:_ensureFolder()
    self._templates = BrainrotWorld.getTemplatesRoot()
    if not self._templates then
        warn("[Brainrot] No BrainrotGroups templates")
        return
    end

    local arenas: { Folder } = if onlyZonesFolder
        then { onlyZonesFolder }
        else BaseLayout.getAllZonesFolders()
    if #arenas == 0 then
        return
    end

    local only: { [number]: boolean }? = nil
    if zoneIndices and #zoneIndices > 0 then
        only = {}
        for _, zoneIndex in zoneIndices do
            only[zoneIndex] = true
        end
        self:_clearZoneAgents(zoneIndices, onlyZonesFolder)
        if not self._agentsTrove then
            self._agentsTrove = Trove.new()
        end
    else
        self:_clearAgents()
        table.clear(self._zones)
        table.clear(self._regions)
        table.clear(self._alertedZones)
        self._agentsTrove = Trove.new()
    end

    local staggerIndex = 0
    for _, zones in arenas do
        local lane = BaseLayout.getLaneIndex(BaseLayout.findBaseAncestor(zones))
        local laneFolder = self:_laneFolder(lane)
        local zoneFolders: { Folder } = {}
        for _, child in zones:GetChildren() do
            if child:IsA("Folder") and string.match(child.Name, "^Zone%d+$") then
                local zoneIndex = tonumber(string.match(child.Name, "%d+")) or 1
                if only and not only[zoneIndex] then
                    continue
                end
                table.insert(zoneFolders, child)
            end
        end
        table.sort(zoneFolders, function(a, b)
            return a.Name < b.Name
        end)
        for _, child in zoneFolders do
            local zoneIndex = tonumber(string.match(child.Name, "%d+")) or 1
            BrainrotWorld.tagZoneEnv(child)
            staggerIndex = BrainrotSpawn.spawnZone(
                self._agents,
                pose,
                child,
                zoneIndex,
                self._templates :: Folder,
                laneFolder,
                self._agentsTrove,
                doSmooth,
                staggerIndex
            )
        end
    end
    -- Regions for all lanes (poll / bounds); tag Env collide groups.
    self:_rebuildAllRegions()
end

function BrainrotManager:_alertAgent(agent: Agent, thief: Player?, lookAt: Vector3)
    if agent.state ~= "Idle" and agent.state ~= "Wander" then
        return
    end
    local now = os.clock()
    agent.state = "Alert"
    agent.alertUntil = now + BrainrotConfig.AlertPause
    agent.targetPos = lookAt
    agent.thief = thief
    clearExclaim(agent)
    if agent.model.PrimaryPart then
        agent.exclaim = BrainrotWorld.createExclaim(agent.model)
    end
end

--- Alert agents on the stolen lane for cascade zone indices.
function BrainrotManager:_alertStolenLane(
    stolenZoneIndex: number,
    thief: Player?,
    zonesFolder: Folder?
)
    local collapsed = CollapseLogic.cascadeZoneIndices(stolenZoneIndex)
    local doomed: { [number]: boolean } = {}
    for _, zi in collapsed do
        doomed[zi] = true
    end
    local laneName: string? = nil
    if zonesFolder then
        local lane = BaseLayout.getLaneIndex(BaseLayout.findBaseAncestor(zonesFolder))
        laneName = "Lane" .. lane
    end
    local lookAt = Vector3.zero
    if thief then
        local character = thief.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if root and root:IsA("BasePart") then
            lookAt = root.Position
        end
    end
    if lookAt.Magnitude < 0.01 then
        local info = self._zones[stolenZoneIndex]
        lookAt = if info then info.eggPosition else Vector3.zero
    end
    for _, agent in self._agents do
        if doomed[agent.zoneIndex] then
            if laneName == nil or agentOnLane(agent, laneName) then
                self:_alertAgent(agent, thief, lookAt)
            end
        end
    end
end

function BrainrotManager:_pollPlayerZones()
    local collapse = self._collapse
    if not (collapse and collapse.isBusy and collapse:isBusy()) then
        return
    end
    if #self._regions == 0 then
        return
    end
    for _, player in Players:GetPlayers() do
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if root and root:IsA("BasePart") then
            local px, pz = root.Position.X, root.Position.Z
            local zoneIndex = BrainrotLogic.zoneContainingPoint(self._regions, px, pz)
            if zoneIndex then
                -- Only agents whose floor AABB contains the thief (same lane).
                for _, agent in self._agents do
                    if
                        agent.zoneIndex == zoneIndex
                        and pointInAgentBounds(agent, px, pz, BrainrotConfig.WanderRadiusPad)
                    then
                        self:_alertAgent(agent, player, root.Position)
                    end
                end
            end
        end
    end
end

function BrainrotManager:_beginFlee(agent: Agent)
    clearExclaim(agent)
    agent.state = "Flee"
    agent.targetPos = BrainrotWorld.getRespawnPosition()
end

function BrainrotManager:_beginFall(agent: Agent)
    clearExclaim(agent)
    agent.state = "Falling"
    agent.targetPos = nil
    for _, d in agent.model:GetDescendants() do
        if d:IsA("BasePart") then
            d.Anchored = false
            d.CanCollide = true
            d.CanQuery = true
            d.Massless = false
            -- Keep Brainrot group so Env still does not collide.
            d.CollisionGroup = "Brainrot"
        end
    end
    Debris:AddItem(agent.model, BrainrotConfig.FallDestroyAfter)
end

function BrainrotManager:_stepAgent(agent: Agent, dt: number)
    local model = agent.model
    if not model.Parent then
        agent.state = "Done"
        return
    end
    if agent.state == "Done" or agent.state == "Falling" then
        return
    end

    local pos = model:GetPivot().Position
    local groundY = agent.floorY
    local now = os.clock()

    local function maybeGroundCheck(at: Vector3): boolean
        local checkWander = BrainrotConfig.GroundCheckWhileWandering
            and (agent.state == "Wander" or agent.state == "Idle" or agent.state == "Alert")
        local checkFlee = agent.state == "Flee" and BrainrotConfig.GroundCheckWhileFleeing
        if not (checkWander or checkFlee) then
            return true
        end
        if now < agent.nextGroundCheckAt then
            return true
        end
        agent.nextGroundCheckAt = now + BrainrotConfig.GroundCheckInterval
        local grounded, y = BrainrotWorld.rayGround(at, model, agent.floorY)
        if not grounded then
            self:_beginFall(agent)
            return false
        end
        -- Large drop under feet (destroyed tile) → fall instead of snapping down.
        if y < agent.floorY - BrainrotConfig.MaxStepUp then
            self:_beginFall(agent)
            return false
        end
        groundY = y
        agent.floorY = y
        return true
    end

    local function faceToward(toPos: Vector3, turnSpeed: number)
        local desired = BrainrotLogic.yawToFace(
            agent.baseForward.X,
            agent.baseForward.Z,
            pos.X,
            pos.Z,
            toPos.X,
            toPos.Z
        )
        agent.yaw = BrainrotLogic.blendYaw(agent.yaw, desired, turnSpeed * dt)
    end

    if agent.state == "DropIn" then
        local duration = math.max(BrainrotConfig.DropInDuration, 0.05)
        local alpha = math.clamp((now - agent.dropStartAt) / duration, 0, 1)
        local eased = 1 - (1 - alpha) * (1 - alpha)
        local y = agent.dropFromY + (agent.floorY - agent.dropFromY) * eased
        pose(agent, agent.landX, y, agent.landZ)
        if alpha >= 1 then
            agent.state = "Idle"
            agent.idleUntil = now
                + BrainrotConfig.IdleMin
                + math.random() * (BrainrotConfig.IdleMax - BrainrotConfig.IdleMin)
        end
        return
    end

    if agent.state == "Alert" then
        if not maybeGroundCheck(pos) then
            return
        end
        local lookAt = agent.targetPos
        local thief = agent.thief
        if thief then
            local character = thief.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            if root and root:IsA("BasePart") then
                lookAt = root.Position
            end
        end
        if lookAt then
            faceToward(lookAt, BrainrotConfig.AlertFaceSpeed)
            pose(agent, pos.X, agent.floorY, pos.Z)
        end
        if now >= agent.alertUntil then
            self:_beginFlee(agent)
        end
        return
    end

    if agent.state == "Idle" then
        if not maybeGroundCheck(pos) then
            return
        end
        pose(agent, pos.X, agent.floorY, pos.Z)
        if now >= agent.idleUntil then
            agent.state = "Wander"
            local p = BrainrotWorld.randomPointInBounds(
                agent.boundsMin,
                agent.boundsMax,
                BrainrotConfig.WanderRadiusPad
            )
            agent.targetPos = Vector3.new(p.X, agent.floorY, p.Z)
        end
        return
    end

    if agent.state == "Wander" or agent.state == "Flee" then
        local target = agent.targetPos
        if not target then
            agent.state = "Idle"
            agent.idleUntil = now + BrainrotConfig.IdleMin
            return
        end

        local flat = Vector3.new(target.X - pos.X, 0, target.Z - pos.Z)
        local dist = flat.Magnitude
        local arrive = BrainrotLogic.arriveDistance(
            agent.state == "Flee",
            BrainrotConfig.ArriveDistance,
            BrainrotConfig.FleeArriveDistance
        )

        if dist <= arrive then
            if agent.state == "Flee" then
                agent.state = "Done"
                clearExclaim(agent)
                task.delay(0.4, function()
                    if model.Parent then
                        model:Destroy()
                    end
                end)
                return
            end
            agent.state = "Idle"
            agent.targetPos = nil
            agent.idleUntil = now
                + BrainrotConfig.IdleMin
                + math.random() * (BrainrotConfig.IdleMax - BrainrotConfig.IdleMin)
            return
        end

        faceToward(target, BrainrotConfig.TurnSpeed)
        local speed = if agent.state == "Flee"
            then BrainrotConfig.RunSpeed
            else BrainrotConfig.WalkSpeed
        local step = math.min(speed * dt, dist)
        local dir = flat.Unit
        local nextX = pos.X + dir.X * step
        local nextZ = pos.Z + dir.Z * step

        if not maybeGroundCheck(Vector3.new(nextX, groundY, nextZ)) then
            return
        end
        pose(agent, nextX, agent.floorY, nextZ)
    end
end

function BrainrotManager:start()
    BrainrotWorld.ensureCollisionGroups()
    BrainrotWorld.parkPreviewFolders()
    self._templates = BrainrotWorld.getTemplatesRoot()
    self:rebuild()

    self._trove:Connect(RunService.Heartbeat, function(dt)
        local stepDt = math.min(dt, 1 / 20)
        self:_pollPlayerZones()
        for _, agent in self._agents do
            self:_stepAgent(agent, stepDt)
        end
    end)

    local collapse = self._collapse
    if collapse and collapse.CascadeStarted then
        self._trove:Add(
            collapse.CascadeStarted:Connect(
                function(stolenZoneIndex: number, thief: Player, zonesFolder: Folder?)
                    self:_alertStolenLane(stolenZoneIndex, thief, zonesFolder)
                end
            )
        )
    end
    if collapse and collapse.ZonesCleared then
        self._trove:Add(
            collapse.ZonesCleared:Connect(function(zoneIndices: { number }, zonesFolder: Folder?)
                self:_clearZoneAgents(zoneIndices, zonesFolder)
            end)
        )
    end
    if collapse and collapse.ArenaReset then
        self._trove:Add(
            collapse.ArenaReset:Connect(function(zoneIndices: { number }?, zonesFolder: Folder?)
                -- Defer so restore tweens finish before respawn on the collapsed lane.
                task.defer(function()
                    task.wait(0.15)
                    self:rebuild(true, zoneIndices, zonesFolder)
                end)
            end)
        )
    end
end

function BrainrotManager:destroy()
    self:_clearAgents()
    self._trove:Destroy()
    if self._folder then
        self._folder:Destroy()
        self._folder = nil
    end
end

return BrainrotManager
