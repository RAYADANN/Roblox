--!strict
-- One authored egg mesh per Nest (GameAssets.Eggs.EggN).
-- Steal empties nest until tunnel refresh; death while carrying restores that nest.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] ReplicatedStorage.Packages missing — wally install + reconnect Rojo")
local Trove = require(Packages.Trove)

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local CollapseConfig = require(ReplicatedStorage.shared.data.CollapseConfig)
local ContentRoots = require(ReplicatedStorage.shared.util.ContentRoots)
local EggConfig = require(ReplicatedStorage.shared.data.EggConfig)
local EggVisualLogic = require(ReplicatedStorage.shared.util.EggVisualLogic)
local NestLogic = require(ReplicatedStorage.shared.util.NestLogic)
local ZoneConfig = require(ReplicatedStorage.shared.data.ZoneConfig)
local ZoneLogic = require(ReplicatedStorage.shared.util.ZoneLogic)

local function zonesFolders(): { Folder }
    return BaseLayout.getAllZonesFolders()
end

local function laneIndexForZones(zones: Folder): number
    local base = BaseLayout.findBaseAncestor(zones)
    return BaseLayout.getLaneIndex(base)
end

export type Deps = {
    collapse: any,
}

export type EggManager = {
    start: (self: EggManager) -> (),
    rebuild: (self: EggManager, zoneIndices: { number }?, onlyZonesFolder: Folder?) -> (),
    markNestDepleted: (self: EggManager, nestId: string) -> (),
    restoreNest: (self: EggManager, nestId: string) -> (),
    --- Clear depleted nests and respawn eggs (shared zone refresh cycle).
    refreshAll: (self: EggManager) -> (),
    destroy: (self: EggManager) -> (),
}

local EggManager = {}
EggManager.__index = EggManager

local function ensurePrimary(model: Model): BasePart?
    if model.PrimaryPart and model.PrimaryPart.Parent then
        local n = string.lower(model.PrimaryPart.Name)
        -- Void shells must not be PrimaryPart — they skew pivot/seating.
        if not string.find(n, "cylinder", 1, true) then
            return model.PrimaryPart
        end
    end
    local best: BasePart? = nil
    local bestV = -1
    for _, d in model:GetDescendants() do
        if d:IsA("BasePart") then
            local n = string.lower(d.Name)
            if string.find(n, "cylinder", 1, true) then
                continue
            end
            local v = d.Size.X * d.Size.Y * d.Size.Z
            if v > bestV then
                bestV = v
                best = d
            end
        end
    end
    if best then
        model.PrimaryPart = best
    end
    return best
end

local function prepareParts(model: Model, anchored: boolean)
    for _, d in model:GetDescendants() do
        if d:IsA("BasePart") then
            d.Anchored = anchored
            d.CanCollide = false
            d.Massless = true
            d.CanTouch = false
            d.CastShadow = true
        end
    end
end

-- MeshPart eggs fall apart into a lone cube unless every part is welded to PrimaryPart.
local function weldModelRigid(model: Model, primary: BasePart)
    for _, d in model:GetDescendants() do
        if d:IsA("WeldConstraint") or d:IsA("Weld") or d:IsA("Motor6D") then
            if d.Name == "EggRigidWeld" or d:GetAttribute("EggRigid") == true then
                d:Destroy()
            end
        end
    end
    for _, d in model:GetDescendants() do
        if d:IsA("BasePart") and d ~= primary then
            local weld = Instance.new("WeldConstraint")
            weld.Name = "EggRigidWeld"
            weld:SetAttribute("EggRigid", true)
            weld.Part0 = primary
            weld.Part1 = d
            weld.Parent = primary
        end
    end
end

local function readRestPose(egg: Instance): EggVisualLogic.RestPose
    local rx = egg:GetAttribute("RestRx")
    local ry = egg:GetAttribute("RestRy")
    local rz = egg:GetAttribute("RestRz")
    if typeof(rx) == "number" and typeof(ry) == "number" and typeof(rz) == "number" then
        return EggVisualLogic.restPose(rx, ry, rz)
    end
    if egg:IsA("Model") then
        local ox, oy, oz = egg:GetPivot():ToOrientation()
        return EggVisualLogic.restPose(ox, oy, oz)
    end
    return EggVisualLogic.restPose(0, 0, 0)
end

local function writeRestPose(egg: Instance, rest: EggVisualLogic.RestPose)
    egg:SetAttribute("RestRx", rest.rx)
    egg:SetAttribute("RestRy", rest.ry)
    egg:SetAttribute("RestRz", rest.rz)
end

local function worldPose(position: Vector3, rest: EggVisualLogic.RestPose): CFrame
    return CFrame.new(position) * CFrame.fromOrientation(rest.rx, rest.ry, rest.rz)
end

local function attachToCharacter(egg: Model, character: Model)
    local root = character:FindFirstChild("HumanoidRootPart")
    local primary = ensurePrimary(egg)
    if not (root and root:IsA("BasePart")) or not primary then
        egg:Destroy()
        return
    end

    local rest = readRestPose(egg)
    local offset = EggConfig.CarryRootOffset
    -- Keep mesh rigid + tip-up while held in front of the chest.
    prepareParts(egg, true)
    egg:PivotTo(
        root.CFrame
            * CFrame.new(offset.X, offset.Y, offset.Z)
            * CFrame.fromOrientation(rest.rx, rest.ry, rest.rz)
    )
    weldModelRigid(egg, primary)

    local hold = Instance.new("WeldConstraint")
    hold.Name = "EggCarryWeld"
    hold.Part0 = root
    hold.Part1 = primary
    hold.Parent = primary

    prepareParts(egg, false)
    egg.Parent = character
end

local function recommendedPowerFor(zoneIndex: number): number
    return ZoneLogic.getRecommendedPower(
        ZoneConfig.Zones,
        zoneIndex,
        ZoneConfig.DefaultRecommendedSpeedPower
    )
end

local function zoneNameFor(zoneIndex: number): string
    return ZoneLogic.getName(ZoneConfig.Zones, zoneIndex, ZoneConfig.DefaultName)
end

local function nestTopY(nest: Model): (number, number, number)
    local cf, size = nest:GetBoundingBox()
    return cf.Position.X, cf.Position.Y + size.Y * 0.5, cf.Position.Z
end

--- World AABB of egg visuals. Skips huge Void Cylinder shells that inflate the box.
local function eggVisualAabb(egg: Model): (Vector3, Vector3)
    local minV = Vector3.new(math.huge, math.huge, math.huge)
    local maxV = Vector3.new(-math.huge, -math.huge, -math.huge)
    local any = false
    for _, d in egg:GetDescendants() do
        if d:IsA("BasePart") then
            local n = string.lower(d.Name)
            if string.find(n, "cylinder", 1, true) then
                continue
            end
            any = true
            local cf = d.CFrame
            local sx, sy, sz = d.Size.X * 0.5, d.Size.Y * 0.5, d.Size.Z * 0.5
            for _, ox in { -sx, sx } do
                for _, oy in { -sy, sy } do
                    for _, oz in { -sz, sz } do
                        local w = cf:PointToWorldSpace(Vector3.new(ox, oy, oz))
                        minV = Vector3.new(
                            math.min(minV.X, w.X),
                            math.min(minV.Y, w.Y),
                            math.min(minV.Z, w.Z)
                        )
                        maxV = Vector3.new(
                            math.max(maxV.X, w.X),
                            math.max(maxV.Y, w.Y),
                            math.max(maxV.Z, w.Z)
                        )
                    end
                end
            end
        end
    end
    if not any then
        local cf, size = egg:GetBoundingBox()
        return cf.Position, size
    end
    local size = maxV - minV
    local center = (minV + maxV) * 0.5
    return center, size
end

--- Place egg tip-up; sink ~50% of visual height into the nest bowl.
local function seatEggOnNest(egg: Model, nest: Model, rest: EggVisualLogic.RestPose)
    local nx, nestTop, nz = nestTopY(nest)
    egg:PivotTo(worldPose(Vector3.new(nx, nestTop, nz), rest))
    local center, size = eggVisualAabb(egg)
    local bottomY = center.Y - size.Y * 0.5
    local sink = size.Y * 0.50
    local targetBottom = nestTop - sink
    local dy = targetBottom - bottomY
    if math.abs(dy) > 1e-4 then
        egg:PivotTo(egg:GetPivot() + Vector3.new(0, dy, 0))
    end
end

local function listNests(zone: Folder): { Model }
    local env = zone:FindFirstChild("Env")
    if not env then
        return {}
    end
    local nests: { Model } = {}
    for _, child in env:GetChildren() do
        if child:IsA("Model") and child.Name == "Nest" then
            table.insert(nests, child)
        end
    end
    table.sort(nests, function(a, b)
        local idA = a:GetAttribute("NestId")
        local idB = b:GetAttribute("NestId")
        if typeof(idA) == "string" and typeof(idB) == "string" then
            return idA < idB
        end
        return a:GetPivot().Position.Z < b:GetPivot().Position.Z
    end)
    return nests
end

local function ensureNestIds(zone: Folder, zoneIndex: number, laneIndex: number)
    local nests = listNests(zone)
    for i, nest in nests do
        -- Always rewrite so multi-lane ids stay unique (lane_zone_slot).
        nest:SetAttribute("NestId", NestLogic.makeId(zoneIndex, i, laneIndex))
        nest:SetAttribute("ZoneIndex", zoneIndex)
        nest:SetAttribute("LaneIndex", laneIndex)
    end
end

local function resolveTemplate(zoneIndex: number, lookName: string?): Model?
    local folder = ContentRoots.eggs()
    local zoneKey = EggVisualLogic.zoneFolderName(zoneIndex)
    local look = lookName or "Base"
    if folder then
        local zoneFolder = folder:FindFirstChild(zoneKey)
        if zoneFolder then
            local hit = zoneFolder:FindFirstChild(look)
            if hit and hit:IsA("Model") then
                return hit
            end
            -- Any available look as fallback.
            for _, child in zoneFolder:GetChildren() do
                if child:IsA("Model") then
                    return child
                end
            end
        end
        -- Legacy flat EggN template.
        local legacy = folder:FindFirstChild(EggVisualLogic.templateName(zoneIndex))
        if legacy and legacy:IsA("Model") then
            return legacy
        end
    end
    local ws = workspace:FindFirstChild(EggVisualLogic.templateName(zoneIndex))
    if ws and ws:IsA("Model") then
        return ws
    end
    return nil
end

local function findCarriedEgg(character: Model): Instance?
    for _, child in character:GetChildren() do
        if
            child:GetAttribute("Carried") == true
            and (child:IsA("Model") or child:IsA("BasePart"))
        then
            return child
        end
    end
    return nil
end

local function findNest(nestId: string): (Folder?, Model?)
    if NestLogic.parseId(nestId) == nil then
        return nil, nil
    end
    for _, zones in zonesFolders() do
        for _, child in zones:GetChildren() do
            if child:IsA("Folder") and string.match(child.Name, "^Zone%d+$") then
                for _, nest in listNests(child) do
                    if nest:GetAttribute("NestId") == nestId then
                        return child, nest
                    end
                end
            end
        end
    end
    return nil, nil
end

function EggManager.new(deps: Deps): EggManager
    local self = setmetatable({
        _collapse = deps.collapse,
        _eggsFolder = nil :: Folder?,
        _trove = Trove.new(),
        _eggsTrove = nil :: any,
        _depleted = {} :: { [string]: boolean },
        _killDebounce = {} :: { [number]: number },
    }, EggManager) :: any
    return self :: EggManager
end

function EggManager:_ensureFolderFor(zones: Folder): Folder
    local folder = zones:FindFirstChild("Eggs")
    if folder and folder:IsA("Folder") then
        return folder
    end
    folder = Instance.new("Folder")
    folder.Name = "Eggs"
    folder.Parent = zones
    return folder
end

--- Primary lane Eggs (legacy callers).
function EggManager:_ensureFolder(): Folder
    local folders = zonesFolders()
    assert(#folders > 0, "Zones missing (Workspace.Zones or BaseN.Zones)")
    return self:_ensureFolderFor(folders[1])
end

function EggManager:markNestDepleted(nestId: string)
    if NestLogic.parseId(nestId) == nil then
        return
    end
    NestLogic.markDepleted(self._depleted, nestId)
end

function EggManager:restoreNest(nestId: string)
    if NestLogic.parseId(nestId) == nil then
        return
    end
    NestLogic.clearDepleted(self._depleted, nestId)
    local zone, nest = findNest(nestId)
    if not (zone and nest) then
        return
    end
    local zonesRoot = zone.Parent
    local eggsFolder = if zonesRoot and zonesRoot:IsA("Folder")
        then self:_ensureFolderFor(zonesRoot)
        else self:_ensureFolder()
    if eggsFolder:FindFirstChild(NestLogic.eggName(nestId)) then
        return
    end
    self._eggsFolder = eggsFolder
    local look = EggVisualLogic.pickLook(math.random)
    self:_makeEgg(zone, nest, nestId, look)
end

function EggManager:_onCarrierDied(character: Model)
    local carried = findCarriedEgg(character)
    if not carried then
        return
    end
    local nestIdAttr = carried:GetAttribute("NestId")
    carried:Destroy()
    if typeof(nestIdAttr) == "string" then
        self:restoreNest(nestIdAttr)
    end
end

function EggManager:_killFromBaseplate(player: Player)
    local now = os.clock()
    local last = self._killDebounce[player.UserId]
    if typeof(last) == "number" and now - last < 0.4 then
        return
    end
    self._killDebounce[player.UserId] = now
    local character = player.Character
    if not character then
        return
    end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health > 0 then
        humanoid.Health = 0
    end
end

function EggManager:_bindCharacter(_player: Player, character: Model)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        humanoid = character:WaitForChild("Humanoid", 5) :: Humanoid?
    end
    if not humanoid then
        return
    end
    self._trove:Connect(humanoid.Died, function()
        self:_onCarrierDied(character)
    end)
end

function EggManager:_bindBaseplateKill()
    local baseplate = workspace:FindFirstChild("Baseplate")
    if not (baseplate and baseplate:IsA("BasePart")) then
        warn("[EggManager] Workspace.Baseplate missing — fall death disabled")
        return
    end
    self._trove:Connect(baseplate.Touched, function(hit: BasePart)
        local character = hit:FindFirstAncestorOfClass("Model")
        if not character then
            return
        end
        local player = Players:GetPlayerFromCharacter(character)
        if player then
            self:_killFromBaseplate(player)
        end
    end)
end

function EggManager:_makeEgg(zone: Folder, nest: Model, nestId: string, lookName: string?)
    local zoneIndexAttr = zone:GetAttribute("ZoneIndex")
    local zoneIndex = if typeof(zoneIndexAttr) == "number"
        then zoneIndexAttr
        else (tonumber(string.match(zone.Name, "%d+")) or 1)

    local look = lookName or EggVisualLogic.pickLook(math.random)
    local template = resolveTemplate(zoneIndex, look)
    if not template then
        warn(
            `[EggManager] missing template zone={zoneIndex} look={look} ({EggVisualLogic.templateName(
                zoneIndex
            )})`
        )
        return
    end

    local recommended = recommendedPowerFor(zoneIndex)
    local zoneName = zoneNameFor(zoneIndex)
    zone:SetAttribute("ZoneName", zoneName)
    zone:SetAttribute("RecommendedSpeedPower", recommended)
    zone:SetAttribute("RequiredSpeedPower", nil)
    zone:SetAttribute("RequiredWalkSpeed", nil)

    local egg = template:Clone()
    egg.Name = NestLogic.eggName(nestId)
    local primary = ensurePrimary(egg)
    if not primary then
        egg:Destroy()
        return
    end
    local ox, oy, oz = template:GetPivot():ToOrientation()
    local rest = EggVisualLogic.restPose(ox, oy, oz)
    writeRestPose(egg, rest)
    prepareParts(egg, true)
    weldModelRigid(egg, primary)
    seatEggOnNest(egg, nest, rest)
    egg:SetAttribute("ZoneIndex", zoneIndex)
    egg:SetAttribute("NestId", nestId)
    egg:SetAttribute("EggLook", look)
    egg:SetAttribute("ZoneName", zoneName)
    egg:SetAttribute("RecommendedSpeedPower", recommended)
    local zonesRoot = zone.Parent
    local eggsFolder = if zonesRoot and zonesRoot:IsA("Folder")
        then self:_ensureFolderFor(zonesRoot)
        else (self._eggsFolder or self:_ensureFolder())
    self._eggsFolder = eggsFolder
    egg.Parent = eggsFolder
    self._eggsTrove:Add(egg)

    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = CollapseConfig.PromptAction
    prompt.ObjectText = if recommended > 0
        then string.format("%s · rec. %d power", zoneName, math.floor(recommended + 0.5))
        else zoneName
    prompt.HoldDuration = CollapseConfig.PromptHold
    prompt.MaxActivationDistance = CollapseConfig.PromptMaxDistance
    prompt.RequiresLineOfSight = false
    prompt.Parent = primary

    self._eggsTrove:Connect(prompt.Triggered, function(player: Player)
        if self._collapse:isBusy() then
            return
        end
        local character = player.Character
        if not character then
            return
        end

        prompt.Enabled = false
        local eggX = egg:GetPivot().Position.X
        local zonesFolder = if zonesRoot and zonesRoot:IsA("Folder") then zonesRoot else nil
        local ok = self._collapse:beginCascade(zoneIndex, player, eggX, zonesFolder)
        if not ok then
            prompt.Enabled = true
            return
        end

        local carried = egg:Clone()
        for _, d in carried:GetDescendants() do
            if d:IsA("ProximityPrompt") then
                d:Destroy()
            end
        end
        carried:SetAttribute("Carried", true)
        carried:SetAttribute("NestId", nestId)
        carried:SetAttribute("ZoneIndex", zoneIndex)
        attachToCharacter(carried, character)
        egg:Destroy()
        -- Survived steal → nest stays empty until tunnel refresh (death restores it).
        self:markNestDepleted(nestId)
    end)
end

function EggManager:rebuild(zoneIndices: { number }?, onlyZonesFolder: Folder?)
    local folders: { Folder } = if onlyZonesFolder then { onlyZonesFolder } else zonesFolders()
    if #folders == 0 then
        return
    end
    self._eggsFolder = self:_ensureFolderFor(folders[1])

    local only: { [number]: boolean }? = nil
    if zoneIndices then
        only = {}
        for _, zoneIndex in zoneIndices do
            only[zoneIndex] = true
        end
        for _, zones in folders do
            local eggs = self:_ensureFolderFor(zones)
            for _, child in eggs:GetChildren() do
                local zi = child:GetAttribute("ZoneIndex")
                if typeof(zi) == "number" and only[zi] then
                    child:Destroy()
                end
            end
        end
    else
        if self._eggsTrove then
            self._eggsTrove:Destroy()
        end
        self._eggsTrove = Trove.new()
    end

    if not self._eggsTrove then
        self._eggsTrove = Trove.new()
    end

    for _, zones in folders do
        local lane = laneIndexForZones(zones)
        local eggsFolder = self:_ensureFolderFor(zones)
        for _, child in zones:GetChildren() do
            if child:IsA("Folder") and string.match(child.Name, "^Zone%d+$") then
                local zoneIndex = tonumber(string.match(child.Name, "%d+")) or 1
                if only and not only[zoneIndex] then
                    continue
                end
                ensureNestIds(child, zoneIndex, lane)
                local spawn = child:FindFirstChild("EggSpawn")
                if spawn and spawn:IsA("BasePart") then
                    spawn.Transparency = 1
                    spawn.CanCollide = false
                end
                local nests = listNests(child)
                local looks = EggVisualLogic.pickLooks(#nests, math.random)
                for i, nest in nests do
                    local nestIdAttr = nest:GetAttribute("NestId")
                    local nestId = if typeof(nestIdAttr) == "string" then nestIdAttr else nil
                    if not nestId then
                        continue
                    end
                    if NestLogic.isDepleted(self._depleted, nestId) then
                        continue
                    end
                    if eggsFolder:FindFirstChild(NestLogic.eggName(nestId)) then
                        continue
                    end
                    local look = looks[i] or EggVisualLogic.pickLook(math.random)
                    self._eggsFolder = eggsFolder
                    self:_makeEgg(child, nest, nestId, look)
                end
            end
        end
    end
end

function EggManager:refreshAll()
    if self._collapse and self._collapse:isBusy() then
        return
    end
    NestLogic.clearAll(self._depleted)
    self:rebuild()
end

function EggManager:start()
    self:rebuild()
    local collapse = self._collapse
    if collapse and collapse.ArenaReset then
        self._trove:Add(
            collapse.ArenaReset:Connect(function(zoneIndices: { number }?, zonesFolder: Folder?)
                task.defer(function()
                    task.wait(0.05)
                    self:rebuild(zoneIndices, zonesFolder)
                end)
            end)
        )
    end
    self:_bindBaseplateKill()
    for _, player in Players:GetPlayers() do
        if player.Character then
            self:_bindCharacter(player, player.Character)
        end
        self._trove:Connect(player.CharacterAdded, function(character: Model)
            self:_bindCharacter(player, character)
        end)
    end
    self._trove:Connect(Players.PlayerAdded, function(player: Player)
        self._trove:Connect(player.CharacterAdded, function(character: Model)
            self:_bindCharacter(player, character)
        end)
        if player.Character then
            self:_bindCharacter(player, player.Character)
        end
    end)
    self._trove:Connect(Players.PlayerRemoving, function(player: Player)
        self._killDebounce[player.UserId] = nil
    end)
end

function EggManager:destroy()
    if self._eggsTrove then
        self._eggsTrove:Destroy()
        self._eggsTrove = nil
    end
    self._trove:Destroy()
end

return EggManager
