--!strict

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] ReplicatedStorage.Packages missing — wally install + reconnect Rojo")
local Promise = require(Packages.Promise)
local Signal = require(Packages.Signal)
local Trove = require(Packages.Trove)

local ArenaRestore = require(script.Parent.ArenaRestore)
local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local CollapseConfig = require(ReplicatedStorage.shared.data.CollapseConfig)
local CollapseLogic = require(ReplicatedStorage.shared.util.CollapseLogic)
local HighlightBudget = require(script.Parent.HighlightBudget)
local SpeedConfig = require(ReplicatedStorage.shared.data.SpeedConfig)
local SpeedLogic = require(ReplicatedStorage.shared.util.SpeedLogic)
local Zap = require(script.Parent.Parent.net.NetServer)
local ZoneConfig = require(ReplicatedStorage.shared.data.ZoneConfig)
local ZoneLogic = require(ReplicatedStorage.shared.util.ZoneLogic)

local function walkFromPower(power: number): number
    return SpeedLogic.walkSpeedFromPower(
        power,
        SpeedConfig.MinWalkSpeed,
        SpeedConfig.MaxWalkSpeed,
        SpeedConfig.PowerHalfLife
    )
end

local function resolveZoneBalance(zoneIndex: number): ZoneLogic.ZoneBalance
    return ZoneLogic.getBalance(
        ZoneConfig.Zones,
        zoneIndex,
        ZoneConfig.DefaultRecommendedSpeedPower,
        ZoneConfig.DefaultName,
        CollapseConfig.BaseFrontSpeed,
        ZoneConfig.FrontToRecommendedWalkRatio,
        walkFromPower
    )
end

export type CollapseManager = {
    start: (self: CollapseManager) -> (),
    beginCascade: (
        self: CollapseManager,
        stolenZoneIndex: number,
        player: Player,
        stolenEggX: number?,
        --- Zones folder of the stolen egg's lane (only this lane collapses).
        zonesFolder: Folder?
    ) -> boolean,
    debugForceRestore: (self: CollapseManager, zoneIndices: { number }) -> boolean,
    isBusy: (self: CollapseManager) -> boolean,
    destroy: (self: CollapseManager) -> (),
    CollapseEnded: any,
    -- Steal chase began. Args: stolenZoneIndex, thief, zonesFolder.
    CascadeStarted: any,
    -- Fired when zones are wiped (before puzzle restore). Args: zone indices, zonesFolder?.
    ZonesCleared: any,
    ArenaReset: any,
}

local CollapseManager = {}
CollapseManager.__index = CollapseManager

local function releasePart(part: BasePart)
    if not part.Parent then
        return
    end
    part.CanCollide = false
    part.CanTouch = false
    part.Anchored = false
    Debris:AddItem(part, CollapseConfig.DestroyAfter)
end

local function pickRoot(parts: { BasePart }): BasePart?
    local root: BasePart? = nil
    local best = -1
    for _, part in parts do
        if part.Parent then
            local volume = part.Size.X * part.Size.Y * part.Size.Z
            if volume > best then
                best = volume
                root = part
            end
        end
    end
    return root
end

local function weldPartsToRoot(root: BasePart, parts: { BasePart })
    for _, part in parts do
        if part ~= root and part.Parent then
            local weld = Instance.new("WeldConstraint")
            weld.Part0 = root
            weld.Part1 = part
            weld.Parent = root
        end
    end
end

local function highlightHost(parts: { BasePart }): Instance?
    if #parts == 0 then
        return nil
    end
    local first = parts[1]
    if not first.Parent then
        return nil
    end
    local model = first:FindFirstAncestorOfClass("Model")
    if model then
        local allInModel = true
        for _, part in parts do
            if not part:IsDescendantOf(model) then
                allInModel = false
                break
            end
        end
        if allInModel then
            return model
        end
    end
    return first
end

type LaneArena = {
    name: string,
    zones: Folder,
    template: Folder,
}

function CollapseManager.new(): CollapseManager
    local trove = Trove.new()
    local self = setmetatable({
        _busy = false,
        _lanes = {} :: { LaneArena },
        -- Legacy aliases → first lane (EggManager / tools).
        _zonesFolder = nil :: Folder?,
        _template = nil :: Folder?,
        _collapsedZones = {} :: { number },
        --- Lanes that participated in the current cascade (restore only these).
        _cascadeLanes = {} :: { LaneArena },
        _trove = trove,
        _runTrove = nil :: any,
        _lastDropRemoteAt = 0,
        _warnHosts = {} :: { [Instance]: boolean },
        _warnHighlights = {} :: { [Instance]: Instance },
        CollapseEnded = trove:Construct(Signal),
        CascadeStarted = trove:Construct(Signal),
        ZonesCleared = trove:Construct(Signal),
        ArenaReset = trove:Construct(Signal),
    }, CollapseManager) :: any
    return self :: CollapseManager
end

local function applyZoneBalanceAttrs(zonesFolder: Folder)
    for zoneIndex, _ in ZoneConfig.Zones do
        local zone = zonesFolder:FindFirstChild("Zone" .. zoneIndex)
        if zone and zone:IsA("Folder") then
            local balance = resolveZoneBalance(zoneIndex)
            zone:SetAttribute("ZoneIndex", zoneIndex)
            zone:SetAttribute("ZoneName", balance.Name)
            zone:SetAttribute("CollapseSpeed", balance.CollapseSpeed)
            zone:SetAttribute("RecommendedSpeedPower", balance.RecommendedSpeedPower)
            zone:SetAttribute("RequiredSpeedPower", nil)
            zone:SetAttribute("RequiredWalkSpeed", nil)
        end
    end
end

function CollapseManager:start()
    -- Clear prior templates from hot-reload / previous boots.
    for _, child in ServerStorage:GetChildren() do
        if child.Name == "ZoneTemplate" or string.match(child.Name, "^ZoneTemplate_") then
            child:Destroy()
        end
    end

    local folders = BaseLayout.getAllZonesFolders()
    assert(#folders > 0, "Zones missing (Workspace.Zones or BaseN.Zones)")
    table.clear(self._lanes)

    for _, zones in folders do
        applyZoneBalanceAttrs(zones)
        local parent = zones.Parent
        local laneName = if parent then parent.Name else zones.Name
        local template = zones:Clone()
        template.Name = "ZoneTemplate_" .. laneName
        template.Parent = ServerStorage
        table.insert(self._lanes, {
            name = laneName,
            zones = zones,
            template = template,
        })
    end

    self._zonesFolder = self._lanes[1].zones
    self._template = self._lanes[1].template

    if RunService:IsStudio() then
        Zap.DebugRestoreZones.SetCallback(function(_player: Player, _payload)
            self:debugForceRestore({ 1, 2 })
        end)
    end
end

local function eggXForLaneZone(zonesFolder: Folder, zoneIndex: number, fallback: number): number
    local zone = zonesFolder:FindFirstChild("Zone" .. zoneIndex)
    if zone and zone:IsA("Folder") then
        local eggSpawn = zone:FindFirstChild("EggSpawn")
        if eggSpawn and eggSpawn:IsA("BasePart") then
            return eggSpawn.Position.X
        end
    end
    return fallback
end

--- Telegraph only claimed plots (unclaimed debug lanes collapse without Highlight cost).
local function laneShouldTelegraph(zonesFolder: Folder): boolean
    local base = BaseLayout.findBaseAncestor(zonesFolder)
    if not base then
        return true
    end
    return BaseLayout.getOwnerUserId(base) ~= nil
end

function CollapseManager:_restoreAllLanes(collapsed: { number }): any
    HighlightBudget.scrubAll()
    local lanes: { LaneArena } = self._cascadeLanes
    if #lanes == 0 then
        lanes = self._lanes
    end
    if #lanes == 0 then
        return Promise.resolve()
    end

    local laneCount = #lanes
    local chain = Promise.resolve()
    for _, lane in lanes do
        local telegraph = laneShouldTelegraph(lane.zones)
        local zones = lane.zones
        local template = lane.template
        chain = chain:andThen(function()
            return ArenaRestore.play(
                template,
                zones,
                collapsed,
                if telegraph and CollapseConfig.RestoreDropFx
                    then function(position, zoneIndex)
                        self:_fireDropThrottled(position, zoneIndex, false)
                    end
                    else nil,
                {
                    useHighlights = telegraph,
                    scrubHighlights = false,
                    animated = telegraph,
                    staggerScale = 1 + (laneCount - 1) * CollapseConfig.RestoreStaggerPerLane,
                    maxConcurrent = CollapseConfig.RestoreMaxConcurrentTweens,
                }
            )
        end)
    end
    return chain
end

local function resolveCascadeLanes(
    lanes: { LaneArena },
    zonesFolder: Folder?,
    player: Player
): { LaneArena }
    if zonesFolder then
        for _, lane in lanes do
            if lane.zones == zonesFolder then
                return { lane }
            end
        end
    end
    local thiefZones = BaseLayout.getZonesForPlayer(player)
    if thiefZones then
        for _, lane in lanes do
            if lane.zones == thiefZones then
                return { lane }
            end
        end
    end
    if #lanes > 0 then
        return { lanes[1] }
    end
    return {}
end

function CollapseManager:debugForceRestore(zoneIndices: { number }): boolean
    if not RunService:IsStudio() then
        return false
    end
    if self._busy then
        return false
    end
    if #self._lanes == 0 or #zoneIndices == 0 then
        return false
    end

    self._busy = true
    self._collapsedZones = table.clone(zoneIndices)
    table.clear(self._warnHosts)
    table.clear(self._warnHighlights)
    HighlightBudget.scrubAll()

    if self._runTrove then
        self._runTrove:Destroy()
    end
    self._runTrove = self._trove:Extend()

    self._cascadeLanes = table.clone(self._lanes)
    local collapsed = self._collapsedZones
    local zonesFolder = if #self._cascadeLanes > 0 then self._cascadeLanes[1].zones else nil
    self.ZonesCleared:Fire(collapsed, zonesFolder)
    local restorePromise = self:_restoreAllLanes(collapsed):andThen(function()
        self._busy = false
        self.ArenaReset:Fire(collapsed, zonesFolder)
    end)
    self._runTrove:AddPromise(restorePromise)
    return true
end

function CollapseManager:isBusy(): boolean
    return self._busy
end

function CollapseManager:_fireDropThrottled(position: Vector3, zoneIndex: number, shake: boolean?)
    local now = os.clock()
    if now - self._lastDropRemoteAt < CollapseConfig.DropRemoteMinInterval then
        return
    end
    self._lastDropRemoteAt = now
    Zap.CollapseDrop.FireAll({
        position = position,
        zoneIndex = zoneIndex,
        shake = if shake == nil then true else shake,
    })
end

function CollapseManager:_clearWarnForHost(host: Instance)
    self._warnHosts[host] = nil
    local existing = self._warnHighlights[host]
    self._warnHighlights[host] = nil
    HighlightBudget.release(existing)
end

function CollapseManager:_startWarnTarget(target: CollapseLogic.CollapseTarget)
    local host = highlightHost(target.parts)
    if not host then
        return
    end

    self:_clearWarnForHost(host)

    local highlight = HighlightBudget.acquire(host, HighlightBudget.warnName(), target.kind)
    if not highlight then
        return
    end
    self._warnHosts[host] = true
    self._warnHighlights[host] = highlight

    task.spawn(function()
        while host.Parent and self._warnHosts[host] and highlight.Parent do
            local stillAnchored = false
            for _, part in target.parts do
                if part.Parent and part.Anchored then
                    stillAnchored = true
                    break
                end
            end
            if not stillAnchored then
                break
            end
            task.wait(CollapseConfig.WarnBlinkPeriod)
        end
        if self._warnHighlights[host] == highlight then
            self:_clearWarnForHost(host)
        else
            HighlightBudget.release(highlight)
        end
    end)
end

function CollapseManager:_popAndReleaseTarget(target: CollapseLogic.CollapseTarget)
    local host = highlightHost(target.parts)
    if host then
        self:_clearWarnForHost(host)
    end

    local alive: { BasePart } = {}
    for _, part in target.parts do
        if part.Parent then
            table.insert(alive, part)
            if target.kind == "Egg" then
                for _, child in part:GetChildren() do
                    if child:IsA("ProximityPrompt") then
                        child:Destroy()
                    end
                end
            end
        end
    end
    if #alive == 0 then
        return
    end

    self:_fireDropThrottled(target.position, target.zoneIndex)

    local root = pickRoot(alive)
    if not root then
        return
    end

    if #alive > 1 then
        weldPartsToRoot(root, alive)
    end

    if root.Anchored then
        local origin = root.CFrame
        local popInfo = TweenInfo.new(
            CollapseConfig.PopDuration,
            Enum.EasingStyle.Back,
            Enum.EasingDirection.Out
        )
        local tween = TweenService:Create(root, popInfo, {
            CFrame = origin + Vector3.new(0, CollapseConfig.PopHeight, 0),
        })
        tween:Play()
        local ok = pcall(function()
            tween.Completed:Wait()
        end)
        if not ok and root.Parent then
            root.CFrame = origin + Vector3.new(0, CollapseConfig.PopHeight, 0)
        end
    end

    for _, part in alive do
        releasePart(part)
    end
end

function CollapseManager:_scheduleCascade(
    zonesFolder: Folder,
    stolenZoneIndex: number,
    stolenEggX: number,
    useHighlights: boolean
): number
    local stolenZone = zonesFolder:FindFirstChild("Zone" .. stolenZoneIndex)
    local balance = resolveZoneBalance(stolenZoneIndex)
    local collapseSpeed = balance.CollapseSpeed
    if stolenZone and stolenZone:IsA("Folder") then
        stolenZone:SetAttribute("ZoneName", balance.Name)
        stolenZone:SetAttribute("CollapseSpeed", collapseSpeed)
        stolenZone:SetAttribute("RecommendedSpeedPower", balance.RecommendedSpeedPower)
        stolenZone:SetAttribute("RequiredSpeedPower", nil)
        stolenZone:SetAttribute("RequiredWalkSpeed", nil)
    end

    local order = CollapseLogic.cascadeZoneIndices(stolenZoneIndex)
    local eggsFolder = zonesFolder:FindFirstChild("Eggs")
    local targets: { CollapseLogic.CollapseTarget } = {}
    for _, zoneIndex in order do
        local zone = zonesFolder:FindFirstChild("Zone" .. zoneIndex)
        if zone and zone:IsA("Folder") then
            local zoneTargets = CollapseLogic.collectZoneTargets(zone)
            table.move(zoneTargets, 1, #zoneTargets, #targets + 1, targets)
        end
        -- Remaining nest eggs fall with the tunnel (stolen egg is already on the thief).
        local eggTargets = CollapseLogic.collectEggTargets(zoneIndex, eggsFolder)
        for _, eggTarget in eggTargets do
            table.insert(targets, eggTarget)
        end
    end

    local schedule, _ = CollapseLogic.buildFallSchedule(
        targets,
        stolenEggX,
        0,
        CollapseConfig.BaseFrontSpeed,
        collapseSpeed,
        CollapseConfig.FallJitter,
        CollapseConfig.LateralJitterScale,
        CollapseConfig.WidthStagger,
        CollapseConfig.WarnLead,
        math.random
    )

    local maxDelay = CollapseLogic.applySafeStartDelay(
        schedule,
        stolenEggX,
        CollapseConfig.SafeStartAlong,
        CollapseConfig.SafeStartDelay,
        CollapseConfig.WarnLead
    )

    local hazardMinAlong =
        math.max(CollapseConfig.PathHazardMinAlong, CollapseConfig.SafeStartAlong)
    maxDelay = CollapseLogic.applyPathHazards(schedule, stolenEggX, {
        chance = CollapseConfig.PathHazardChance,
        minAlong = hazardMinAlong,
        delayScaleMin = CollapseConfig.PathHazardDelayScaleMin,
        delayScaleMax = CollapseConfig.PathHazardDelayScaleMax,
        minGap = CollapseConfig.PathHazardMinGap,
        maxCount = CollapseConfig.PathHazardMaxCount,
    }, CollapseConfig.WarnLead, math.random)

    for _, entry in schedule do
        local target = entry.target
        local delay = entry.delay
        local warnAt = entry.warnAt

        if useHighlights then
            if warnAt <= 0 then
                self:_startWarnTarget(target)
            else
                task.delay(warnAt, function()
                    local stillAnchored = false
                    for _, part in target.parts do
                        if part.Parent and part.Anchored then
                            stillAnchored = true
                            break
                        end
                    end
                    if stillAnchored then
                        self:_startWarnTarget(target)
                    end
                end)
            end
        end

        if delay <= 0 then
            task.spawn(function()
                self:_popAndReleaseTarget(target)
            end)
        else
            task.delay(delay, function()
                self:_popAndReleaseTarget(target)
            end)
        end
    end

    return maxDelay + CollapseConfig.PopDuration + 0.05
end

function CollapseManager:_resetArena()
    table.clear(self._warnHosts)
    table.clear(self._warnHighlights)
    HighlightBudget.scrubAll()
    local collapsed = self._collapsedZones
    if #self._lanes == 0 or #collapsed == 0 then
        self._busy = false
        return
    end
    local runTrove = self._runTrove
    local zonesFolder = if #self._cascadeLanes > 0 then self._cascadeLanes[1].zones else nil
    self.ZonesCleared:Fire(collapsed, zonesFolder)
    local restorePromise = self:_restoreAllLanes(collapsed):andThen(function()
        self._busy = false
        self.ArenaReset:Fire(collapsed, zonesFolder)
    end)
    if runTrove then
        runTrove:AddPromise(restorePromise)
    end
end

function CollapseManager:beginCascade(
    stolenZoneIndex: number,
    player: Player,
    stolenEggX: number?,
    zonesFolder: Folder?
): boolean
    if self._busy then
        return false
    end
    if #self._lanes == 0 then
        return false
    end

    local cascadeLanes = resolveCascadeLanes(self._lanes, zonesFolder, player)
    if #cascadeLanes == 0 then
        return false
    end

    local primary = cascadeLanes[1]
    local stolenZone = primary.zones:FindFirstChild("Zone" .. stolenZoneIndex)
    if not (stolenZone and stolenZone:IsA("Folder")) then
        return false
    end

    local fallbackEggX = stolenEggX
    if typeof(fallbackEggX) ~= "number" then
        local eggSpawn = stolenZone:FindFirstChild("EggSpawn")
        fallbackEggX = if eggSpawn and eggSpawn:IsA("BasePart") then eggSpawn.Position.X else 0
    end

    self._busy = true
    self._collapsedZones = CollapseLogic.cascadeZoneIndices(stolenZoneIndex)
    self._cascadeLanes = cascadeLanes
    self._lastDropRemoteAt = 0
    table.clear(self._warnHosts)
    table.clear(self._warnHighlights)
    HighlightBudget.scrubAll()

    if self._runTrove then
        self._runTrove:Destroy()
    end
    self._runTrove = self._trove:Extend()

    Zap.CollapseStarted.FireAll({
        zoneIndex = stolenZoneIndex,
        amplitude = CollapseConfig.ShakeAmplitude,
        duration = CollapseConfig.ShakeDuration,
        roughness = CollapseConfig.ShakeRoughness,
        fade = CollapseConfig.ShakeFade,
        thiefUserId = player.UserId,
    })
    self.CascadeStarted:Fire(stolenZoneIndex, player, primary.zones)

    -- Only the stolen egg's lane collapses (other BaseN stay quiet).
    local waitTime = 0
    for _, lane in cascadeLanes do
        local laneEggX = eggXForLaneZone(lane.zones, stolenZoneIndex, fallbackEggX :: number)
        local laneWait = self:_scheduleCascade(
            lane.zones,
            stolenZoneIndex,
            laneEggX,
            laneShouldTelegraph(lane.zones)
        )
        if laneWait > waitTime then
            waitTime = laneWait
        end
    end

    self._runTrove:AddPromise(Promise.delay(waitTime)
        :andThen(function()
            Zap.CollapseEnded.FireAll({
                zoneIndex = stolenZoneIndex,
            })
            self.CollapseEnded:Fire(stolenZoneIndex)
            return Promise.delay(CollapseConfig.ResetDelay)
        end)
        :andThen(function()
            self:_resetArena()
        end))

    return true
end

function CollapseManager:destroy()
    if self._runTrove then
        self._runTrove:Destroy()
        self._runTrove = nil
    end
    self._trove:Destroy()
end

return CollapseManager
