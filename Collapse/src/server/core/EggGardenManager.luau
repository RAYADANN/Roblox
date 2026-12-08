--!strict
-- Plant carried eggs on Workspace.EggPlace, grow, open via prompt, hatch hero.

local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] ReplicatedStorage.Packages missing — wally install + reconnect Rojo")
local Trove = require(Packages.Trove)

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local BrainrotConfig = require(ReplicatedStorage.shared.data.BrainrotConfig)
local BrainrotDatabase = require(ReplicatedStorage.shared.data.BrainrotDatabase)
local BrainrotLogic = require(ReplicatedStorage.shared.util.BrainrotLogic)
local BrainrotWorld = require(script.Parent.BrainrotWorld)
local CollapseConfig = require(ReplicatedStorage.shared.data.CollapseConfig)
local DisplayTextLogic = require(ReplicatedStorage.shared.util.DisplayTextLogic)
local EggConfig = require(ReplicatedStorage.shared.data.EggConfig)
local EggGrowLogic = require(ReplicatedStorage.shared.util.EggGrowLogic)
local EggPlaceLogic = require(ReplicatedStorage.shared.util.EggPlaceLogic)
local EggVisualLogic = require(ReplicatedStorage.shared.util.EggVisualLogic)
local HatchMutationDatabase = require(ReplicatedStorage.shared.data.HatchMutationDatabase)
local HatchMutationLogic = require(ReplicatedStorage.shared.util.HatchMutationLogic)
local HeroBagLogic = require(ReplicatedStorage.shared.util.HeroBagLogic)
local PlayerDataMod = require(ReplicatedStorage.shared.types.PlayerData)
local ProductIds = require(ReplicatedStorage.shared.data.ProductIds)
local Zap = require(script.Parent.Parent.net.NetServer)

export type OverflowHero = HeroBagLogic.BagHero
type PlayerData = PlayerDataMod.PlayerData

export type Deps = {
    --- Fired when a carried egg is planted on EggPlace (safe deliver).
    onEggDelivered: ((nestId: string, zoneIndex: number) -> ())?,
    --- Egg grow speed mult (2 = half duration). Default 1.
    getGrowSpeedMult: ((Player) -> number)?,
    --- Profile for first-egg FTUE grow timer.
    getData: ((Player) -> PlayerData?)?,
    --- Pen has a free active slot.
    penHasSpace: ((Player) -> boolean)?,
    --- Hatch / grant when pen is full → backpack bag.
    addHeroToBag: ((Player, OverflowHero) -> boolean)?,
    --- Zone gate closed — do not bag steals into inventory.
    isZonesLocked: (() -> boolean)?,
}

export type EggGardenManager = {
    start: (self: EggGardenManager) -> (),
    destroy: (self: EggGardenManager) -> (),
    --- Finish grow + hatch after SkipEggGrow DevProduct receipt.
    trySkipGrow: (self: EggGardenManager, player: Player) -> boolean,
    grantHero: (
        self: EggGardenManager,
        player: Player,
        heroName: string,
        rarity: string
    ) -> boolean,
}

local ATTR_BAG_EGG = "CollapseEgg"
local SAFE_ZONE_PAD = 2

type Planted = {
    egg: Instance,
    baseSize: Vector3,
    baseScale: number,
    plantedAt: number,
    growEndsAt: number,
    growDuration: number,
    done: boolean,
    prompt: ProximityPrompt?,
    skipPrompt: ProximityPrompt?,
    hatching: boolean,
}

local EggGardenManager = {}
EggGardenManager.__index = EggGardenManager

local function findCarriedEgg(character: Model): Instance?
    for _, child in character:GetChildren() do
        if
            child:GetAttribute("Carried") == true and (child:IsA("Model") or child:IsA("BasePart"))
        then
            return child
        end
    end
    return nil
end

local function eggFromTool(tool: Tool): Instance?
    if tool:GetAttribute(ATTR_BAG_EGG) ~= true then
        return nil
    end
    for _, child in tool:GetChildren() do
        if child.Name == "Handle" or child.Name == "ToolTip" then
            continue
        end
        if child:IsA("Model") or child:IsA("BasePart") then
            return child
        end
    end
    return nil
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

-- Grip: handle sits in right hand; egg mesh is offset in front / tip-up via rest pose.
local EGG_TOOL_GRIP = CFrame.new(0, -0.35, -0.55) * CFrame.Angles(math.rad(-20), math.rad(90), 0)
-- Local offset from Handle → egg pivot (studs), tip-up via RestRx/Ry/Rz.
local EGG_HOLD_LOCAL = CFrame.new(0, 0.15, -0.35)

local function makeEggBagTool(egg: Instance): Tool
    local tool = Instance.new("Tool")
    tool.Name = "Egg"
    tool.RequiresHandle = true
    tool.CanBeDropped = false
    tool.Grip = EGG_TOOL_GRIP
    tool:SetAttribute(ATTR_BAG_EGG, true)
    local tip = Instance.new("StringValue")
    tip.Name = "ToolTip"
    tip.Value = "Egg — plant on your base"
    tip.Parent = tool

    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = Vector3.new(0.2, 0.2, 0.2)
    handle.Transparency = 1
    handle.CanCollide = false
    handle.CanQuery = false
    handle.CanTouch = false
    handle.Massless = true
    handle.Anchored = false
    handle.CastShadow = false
    handle.Parent = tool

    local rest = readRestPose(egg)
    local holdCf = handle.CFrame
        * EGG_HOLD_LOCAL
        * CFrame.fromOrientation(rest.rx, rest.ry, rest.rz)

    if egg:IsA("Model") then
        for _, d in egg:GetDescendants() do
            if d:IsA("BasePart") then
                d.Anchored = false
                d.CanCollide = false
                d.CanTouch = false
                d.Massless = true
            end
        end
        egg.Parent = tool
        egg:PivotTo(holdCf)
        for _, d in egg:GetDescendants() do
            if d:IsA("BasePart") then
                local weld = Instance.new("WeldConstraint")
                weld.Part0 = handle
                weld.Part1 = d
                weld.Parent = handle
            end
        end
    elseif egg:IsA("BasePart") then
        egg.Anchored = false
        egg.CanCollide = false
        egg.Massless = true
        egg.CFrame = holdCf
        egg.Parent = tool
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = handle
        weld.Part1 = egg
        weld.Parent = handle
    else
        egg.Parent = tool
    end

    return tool
end

local function findBagEggTool(player: Player): Tool?
    local character = player.Character
    if character then
        for _, child in character:GetChildren() do
            if child:IsA("Tool") and eggFromTool(child) then
                return child
            end
        end
    end
    local backpack = player:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, child in backpack:GetChildren() do
            if child:IsA("Tool") and eggFromTool(child) then
                return child
            end
        end
    end
    return nil
end

local function resolveEggForPlace(player: Player): (Instance?, Tool?)
    local character = player.Character
    if character then
        local carried = findCarriedEgg(character)
        if carried then
            return carried, nil
        end
        for _, child in character:GetChildren() do
            if child:IsA("Tool") then
                local egg = eggFromTool(child)
                if egg then
                    return egg, child
                end
            end
        end
    end
    local tool = findBagEggTool(player)
    if tool then
        return eggFromTool(tool), tool
    end
    return nil, nil
end

local function inOwnSafeZone(player: Player, character: Model): boolean
    local root = character:FindFirstChild("HumanoidRootPart")
    if not (root and root:IsA("BasePart")) then
        return false
    end
    return BaseLayout.isInSafeZone(player.UserId, root.Position, SAFE_ZONE_PAD)
end

local function eggPrimary(egg: Instance): BasePart?
    if egg:IsA("BasePart") then
        return egg
    end
    if egg:IsA("Model") then
        if egg.PrimaryPart and egg.PrimaryPart.Parent then
            return egg.PrimaryPart
        end
        for _, d in egg:GetDescendants() do
            if d:IsA("BasePart") then
                egg.PrimaryPart = d
                return d
            end
        end
    end
    return nil
end

local function eggPosition(egg: Instance): Vector3
    if egg:IsA("Model") then
        return egg:GetPivot().Position
    end
    if egg:IsA("BasePart") then
        return egg.Position
    end
    return Vector3.zero
end

local function eggHeight(egg: Instance): number
    if egg:IsA("Model") then
        local _, size = egg:GetBoundingBox()
        return size.Y
    end
    if egg:IsA("BasePart") then
        return egg.Size.Y
    end
    return CollapseConfig.EggSize.Y
end

local function stripCharacterWelds(egg: Instance)
    local roots: { Instance } = { egg }
    if egg:IsA("Model") then
        for _, d in egg:GetDescendants() do
            table.insert(roots, d)
        end
    end
    for _, root in roots do
        for _, child in root:GetChildren() do
            if child:IsA("WeldConstraint") or child:IsA("Weld") or child:IsA("Motor6D") then
                child:Destroy()
            end
        end
    end
end

local function worldPose(position: Vector3, rest: EggVisualLogic.RestPose): CFrame
    return CFrame.new(position) * CFrame.fromOrientation(rest.rx, rest.ry, rest.rz)
end

local function setPlantedPose(egg: Instance, position: Vector3)
    local at = worldPose(position, readRestPose(egg))
    if egg:IsA("Model") then
        for _, d in egg:GetDescendants() do
            if d:IsA("BasePart") then
                d.Anchored = true
                d.CanCollide = false
                d.Massless = false
            end
        end
        egg:PivotTo(at)
        return
    end
    if egg:IsA("BasePart") then
        egg.Anchored = true
        egg.CanCollide = false
        egg.Massless = false
        egg.CFrame = at
    end
end

local function applyGrowScale(entry: Planted, scale: number, topY: number?)
    local egg = entry.egg
    local rest = readRestPose(egg)
    if egg:IsA("Model") then
        egg:ScaleTo(entry.baseScale * scale)
        if topY then
            local pos = egg:GetPivot().Position
            local _, size = egg:GetBoundingBox()
            egg:PivotTo(worldPose(Vector3.new(pos.X, topY + size.Y * 0.5, pos.Z), rest))
        end
        return
    end
    if egg:IsA("BasePart") then
        egg.Size = entry.baseSize * scale
        if topY then
            local pos = egg.Position
            egg.CFrame = worldPose(Vector3.new(pos.X, topY + egg.Size.Y * 0.5, pos.Z), rest)
        end
    end
end

local function boxFromPart(part: BasePart): EggPlaceLogic.BoxPose
    local cf = part.CFrame
    local right = cf.RightVector
    local up = cf.UpVector
    local back = -cf.LookVector
    local size = part.Size
    local pos = cf.Position
    return {
        cx = pos.X,
        cy = pos.Y,
        cz = pos.Z,
        rightX = right.X,
        rightY = right.Y,
        rightZ = right.Z,
        upX = up.X,
        upY = up.Y,
        upZ = up.Z,
        backX = back.X,
        backY = back.Y,
        backZ = back.Z,
        sizeX = size.X,
        sizeY = size.Y,
        sizeZ = size.Z,
    }
end

function EggGardenManager.new(deps: Deps?): EggGardenManager
    local self = setmetatable({
        _trove = Trove.new(),
        _planted = {} :: { Planted },
        _eggPlace = nil :: BasePart?,
        _folder = nil :: Folder?,
        _heroesFolder = nil :: Folder?,
        _templates = nil :: Folder?,
        _onEggDelivered = if deps then deps.onEggDelivered else nil,
        _getGrowSpeedMult = if deps then deps.getGrowSpeedMult else nil,
        _getData = if deps then deps.getData else nil,
        _penHasSpace = if deps then deps.penHasSpace else nil,
        _addHeroToBag = if deps then deps.addHeroToBag else nil,
        _isZonesLocked = if deps then deps.isZonesLocked else nil,
    }, EggGardenManager) :: any
    return self :: EggGardenManager
end

function EggGardenManager:_growDurationFor(
    player: Player,
    isFirstEgg: boolean,
    zoneIndex: number,
    rarity: string
): number
    local mult = 1
    if self._getGrowSpeedMult then
        local m = self._getGrowSpeedMult(player)
        if typeof(m) == "number" and m > 0 then
            mult = m
        end
    end
    return EggGrowLogic.durationFor(
        isFirstEgg,
        zoneIndex,
        rarity,
        EggConfig.FirstEggGrowDuration,
        mult
    )
end

function EggGardenManager:_ensureFolder(player: Player?): Folder
    local base = if player then BaseLayout.getForUserId(player.UserId) else nil
    return BaseLayout.ensureRuntimeFolder("PlantedEggs", base)
end

function EggGardenManager:_ensureHeroesFolder(player: Player?): Folder
    local base = if player then BaseLayout.getForUserId(player.UserId) else nil
    return BaseLayout.ensureRuntimeFolder("HatchedHeroes", base)
end

function EggGardenManager:_resolveEggPlace(player: Player?): BasePart?
    if player then
        local base = BaseLayout.getForUserId(player.UserId)
        if base then
            local place = BaseLayout.getEggPlace(base)
            if place then
                return place
            end
        end
    end
    return BaseLayout.getEggPlace()
end

function EggGardenManager:_clearSkipPrompt(entry: Planted)
    local skip = entry.skipPrompt
    if skip then
        skip:Destroy()
        entry.skipPrompt = nil
    end
end

function EggGardenManager:_attachSkipGrowPrompt(entry: Planted)
    if entry.skipPrompt and entry.skipPrompt.Parent then
        return
    end
    local host = eggPrimary(entry.egg) or entry.egg
    local productId = ProductIds.SkipEggGrow
    if typeof(productId) ~= "number" or productId <= 0 then
        return
    end
    local robux = ProductIds.SkipEggGrowRobuxPrice or 25
    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "SkipGrowPrompt"
    prompt.ActionText = EggConfig.SkipGrowPromptAction
    prompt.ObjectText = string.format("%d R$", robux)
    prompt.HoldDuration = EggConfig.SkipGrowPromptHold
    prompt.MaxActivationDistance = EggConfig.SkipGrowPromptMaxDistance
    prompt.RequiresLineOfSight = false
    prompt.Parent = host
    entry.skipPrompt = prompt

    self._trove:Connect(prompt.Triggered, function(player: Player)
        if entry.done or entry.hatching then
            return
        end
        local ownerId = entry.egg:GetAttribute("OwnerUserId")
        if typeof(ownerId) == "number" and player.UserId ~= ownerId then
            return
        end
        MarketplaceService:PromptProductPurchase(player, productId)
    end)
end

function EggGardenManager:_attachOpenPrompt(entry: Planted)
    if entry.prompt and entry.prompt.Parent then
        return
    end
    self:_clearSkipPrompt(entry)
    local host = eggPrimary(entry.egg) or entry.egg
    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "OpenEggPrompt"
    prompt.ActionText = EggConfig.OpenPromptAction
    prompt.ObjectText = EggConfig.OpenPromptObject
    prompt.HoldDuration = EggConfig.OpenPromptHold
    prompt.MaxActivationDistance = EggConfig.OpenPromptMaxDistance
    prompt.RequiresLineOfSight = false
    prompt.Parent = host
    entry.prompt = prompt

    self._trove:Connect(prompt.Triggered, function(player: Player)
        self:_hatch(entry, player)
    end)
end

function EggGardenManager:_eggPlaceForEntry(entry: Planted): BasePart?
    local ownerId = entry.egg:GetAttribute("OwnerUserId")
    if typeof(ownerId) == "number" then
        local owner = Players:GetPlayerByUserId(ownerId)
        if owner then
            return self:_resolveEggPlace(owner)
        end
        local base = BaseLayout.getForUserId(ownerId)
        if base then
            return BaseLayout.getEggPlace(base)
        end
    end
    return self._eggPlace or self:_resolveEggPlace(nil)
end

function EggGardenManager:_forceGrown(entry: Planted)
    if entry.done then
        return
    end
    entry.done = true
    local eggPlace = self:_eggPlaceForEntry(entry)
    local topY = if eggPlace then eggPlace.Position.Y + eggPlace.Size.Y * 0.5 else nil
    applyGrowScale(entry, EggConfig.GrowEndScale, topY)
    local now = Workspace:GetServerTimeNow()
    entry.egg:SetAttribute("Growing", false)
    entry.egg:SetAttribute("Grown", true)
    entry.egg:SetAttribute("GrowEndsAt", now)
    self:_clearSkipPrompt(entry)
end

function EggGardenManager:trySkipGrow(player: Player): boolean
    for _, entry in self._planted do
        if entry.hatching or entry.done then
            continue
        end
        if not entry.egg.Parent then
            continue
        end
        local ownerId = entry.egg:GetAttribute("OwnerUserId")
        if typeof(ownerId) ~= "number" or ownerId ~= player.UserId then
            continue
        end
        self:_forceGrown(entry)
        self:_hatch(entry, player)
        return true
    end
    return false
end

function EggGardenManager:_pickBaseHero(zoneIndex: number): (string?, number, string, number)
    local groupIndex = BrainrotLogic.groupForZone(BrainrotConfig.ZoneGroup, zoneIndex)
    if groupIndex == nil then
        return nil, 0, "Common", 0
    end
    local roster = BrainrotLogic.rosterForZone(BrainrotDatabase.ZoneRoster, zoneIndex)
    local entry = BrainrotLogic.pickWeightedFromRoster(roster, math.random)
    if not entry then
        return nil, groupIndex, "Common", 0
    end
    return entry.name, groupIndex, entry.rarity, BrainrotLogic.baseIncomeOf(entry)
end

function EggGardenManager:_resolveMutatedTemplate(
    baseHeroName: string,
    mutationId: string
): (Model?, string)
    local def = HatchMutationDatabase.Mutations[mutationId]
        or HatchMutationDatabase.Mutations.Normal
    local modelName = HatchMutationLogic.modelName(baseHeroName, def)
    local template = BrainrotWorld.findPackHero(baseHeroName, def.folder, modelName)
    if template then
        return template, def.id
    end
    -- Missing variant → Normal.
    local normal = HatchMutationDatabase.Mutations.Normal
    local fallback = BrainrotWorld.findPackHero(
        baseHeroName,
        normal.folder,
        HatchMutationLogic.modelName(baseHeroName, normal)
    )
    return fallback, "Normal"
end

function EggGardenManager:_makeHeroUid(): string
    return HttpService:GenerateGUID(false)
end

function EggGardenManager:_spawnWorldHero(
    template: Model,
    displayName: string,
    at: Vector3,
    zoneIndex: number,
    ownerUserId: number,
    rarity: string,
    mutation: string,
    baseIncomePerSec: number,
    heroesFolder: Folder,
    eggPlace: BasePart?,
    heroUid: string?
)
    local clone = template:Clone()
    -- Mutation FX only when mutated; Normal packs may still carry baked particles.
    local keepFx = mutation ~= "Normal" and mutation ~= ""
    BrainrotWorld.prepareClone(clone, { keepFx = keepFx })
    clone.Name = displayName
    clone:SetAttribute("HeroUid", heroUid or self:_makeHeroUid())
    clone:SetAttribute("ZoneIndex", zoneIndex)
    clone:SetAttribute("OwnerUserId", ownerUserId)
    clone:SetAttribute("Hatched", true)
    clone:SetAttribute("Rarity", DisplayTextLogic.rarityLabel(rarity))
    clone:SetAttribute("Mutation", DisplayTextLogic.mutationLabel(mutation))
    clone:SetAttribute("BaseHeroName", displayName)
    local incomePerSec = HatchMutationLogic.incomePerSec(baseIncomePerSec, mutation)
    clone:SetAttribute("IncomePerSec", incomePerSec)
    -- Legacy attribute name (billboards / older clients).
    clone:SetAttribute("IncomePerMini", incomePerSec)
    clone.Parent = heroesFolder

    local box = BrainrotWorld.getMeshBox(clone)
    if box then
        local bottom = BrainrotWorld.measurePivotBottomOffset(clone, box)
        local yaw = math.random() * math.pi * 2
        local baseRot = template:GetPivot().Rotation
        clone:PivotTo(CFrame.new(at.X, at.Y, at.Z) * CFrame.Angles(0, yaw, 0) * baseRot)
        local groundY = if eggPlace then eggPlace.Position.Y + eggPlace.Size.Y * 0.5 else at.Y
        BrainrotWorld.setModelPose(clone, baseRot, yaw, bottom, at.X, groundY, at.Z)
    end
end

function EggGardenManager:_deliverHero(
    player: Player,
    template: Model,
    heroName: string,
    zoneIndex: number,
    rarity: string,
    mutation: string,
    baseIncome: number,
    at: Vector3
)
    local incomePerSec = HatchMutationLogic.incomePerSec(baseIncome, mutation)
    local hasSpace = if self._penHasSpace then self._penHasSpace(player) else true
    if hasSpace then
        local heroesFolder = self:_ensureHeroesFolder(player)
        local eggPlace = self:_resolveEggPlace(player)
        self:_spawnWorldHero(
            template,
            heroName,
            at,
            zoneIndex,
            player.UserId,
            rarity,
            mutation,
            baseIncome,
            heroesFolder,
            eggPlace
        )
        return
    end
    if self._addHeroToBag then
        self._addHeroToBag(player, {
            uid = self:_makeHeroUid(),
            heroId = heroName,
            displayName = heroName,
            rarity = rarity,
            mutation = mutation,
            incomePerSec = incomePerSec,
            zoneIndex = zoneIndex,
        })
    end
end

function EggGardenManager:_hatch(entry: Planted, player: Player)
    if entry.hatching or not entry.done then
        return
    end
    local egg = entry.egg
    if not egg.Parent then
        return
    end
    local ownerId = egg:GetAttribute("OwnerUserId")
    if typeof(ownerId) == "number" and player.UserId ~= ownerId then
        return
    end

    entry.hatching = true
    self:_clearSkipPrompt(entry)
    if entry.prompt then
        entry.prompt.Enabled = false
    end

    local zoneIndexAttr = egg:GetAttribute("ZoneIndex")
    local zoneIndex = if typeof(zoneIndexAttr) == "number" then zoneIndexAttr else 1
    local pendingName = egg:GetAttribute("PendingHeroName")
    local pendingRarity = egg:GetAttribute("PendingRarity")
    local pendingGroup = egg:GetAttribute("PendingGroupIndex")
    local pendingIncome = egg:GetAttribute("PendingBaseIncome")
    local baseHeroName: string?
    local groupIndex: number
    local rarity: string
    local baseIncome: number
    if typeof(pendingName) == "string" and pendingName ~= "" then
        baseHeroName = pendingName
        groupIndex = if typeof(pendingGroup) == "number" then pendingGroup else 0
        rarity = if typeof(pendingRarity) == "string" then pendingRarity else "Common"
        baseIncome = if typeof(pendingIncome) == "number" then pendingIncome else 0
    else
        baseHeroName, groupIndex, rarity, baseIncome = self:_pickBaseHero(zoneIndex)
    end
    local heroName = baseHeroName or "Hero"
    local mutationId = HatchMutationLogic.roll(
        HatchMutationDatabase.Mutations,
        HatchMutationDatabase.Order,
        math.random
    )
    local template: Model? = nil
    local resolvedMutation = "Normal"
    if baseHeroName then
        template, resolvedMutation = self:_resolveMutatedTemplate(baseHeroName, mutationId)
    end
    local pos = eggPosition(egg)

    if template then
        self:_deliverHero(
            player,
            template,
            heroName,
            zoneIndex,
            rarity,
            resolvedMutation,
            baseIncome,
            pos
        )
    end

    Zap.EggHatchReveal.Fire(player, {
        heroName = heroName,
        displayName = heroName,
        zoneIndex = zoneIndex,
        groupIndex = groupIndex,
        rarity = rarity,
        mutation = resolvedMutation,
    })

    egg:Destroy()
    for i = #self._planted, 1, -1 do
        if self._planted[i] == entry then
            table.remove(self._planted, i)
            break
        end
    end
end

function EggGardenManager:_notifyDelivered(egg: Instance)
    local nestIdAttr = egg:GetAttribute("NestId")
    local zoneAttr = egg:GetAttribute("ZoneIndex")
    if typeof(nestIdAttr) == "string" and typeof(zoneAttr) == "number" and self._onEggDelivered then
        self._onEggDelivered(nestIdAttr, zoneAttr)
    end
end

--- Steal success: carried egg → backpack Tool (inventory) once on own Base pad.
function EggGardenManager:_tryBagOnSafeZone(player: Player): boolean
    if self._isZonesLocked and self._isZonesLocked() then
        return false
    end
    local character = player.Character
    if not character then
        return false
    end
    if not inOwnSafeZone(player, character) then
        return false
    end
    local carried = findCarriedEgg(character)
    if not carried then
        return false
    end
    local backpack = player:FindFirstChildOfClass("Backpack")
    if not backpack then
        return false
    end

    stripCharacterWelds(carried)
    carried:SetAttribute("Carried", nil)
    carried:SetAttribute("OwnerUserId", player.UserId)

    local tool = makeEggBagTool(carried)
    -- Immediately equip so the egg stays visible in the right hand (selected hotbar).
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        tool.Parent = backpack
        humanoid:EquipTool(tool)
    else
        tool.Parent = backpack
    end

    self:_notifyDelivered(carried)
    return true
end

function EggGardenManager:_tryPlace(player: Player, hit: Vector3): boolean
    local character = player.Character
    if not character then
        return false
    end
    local root = character:FindFirstChild("HumanoidRootPart")
    if not (root and root:IsA("BasePart")) then
        return false
    end
    local carried, bagTool = resolveEggForPlace(player)
    if not carried then
        return false
    end

    local eggPlace = self:_resolveEggPlace(player)
    if not eggPlace then
        return false
    end
    local plantedFolder = self:_ensureFolder(player)
    self._folder = plantedFolder
    self._eggPlace = eggPlace

    if
        not EggPlaceLogic.withinDistance(
            root.Position.X,
            root.Position.Y,
            root.Position.Z,
            hit.X,
            hit.Y,
            hit.Z,
            EggConfig.PlaceMaxDistance
        )
    then
        return false
    end

    local box = boxFromPart(eggPlace)
    local sx, sy, sz =
        EggPlaceLogic.clampToTopFace(box, hit.X, hit.Y, hit.Z, EggConfig.PlaceBoundsSlack)
    if sx == nil or sy == nil or sz == nil then
        return false
    end

    local up = eggPlace.CFrame.UpVector
    local height = eggHeight(carried)
    local px, py, pz = EggPlaceLogic.eggSeatPosition(sx, sy, sz, up.X, up.Y, up.Z, height)

    stripCharacterWelds(carried)
    if bagTool then
        carried.Parent = nil
        bagTool:Destroy()
    end

    local now = Workspace:GetServerTimeNow()
    local data = if self._getData then self._getData(player) else nil
    local isFirstEgg = data == nil or data.firstEggPlanted ~= true
    local zoneAttr = carried:GetAttribute("ZoneIndex")
    local zoneIndex = if typeof(zoneAttr) == "number" then zoneAttr else 1
    -- SAE: grow time matches the pet you'll hatch — roll at plant.
    local heroName, groupIndex, rarity, baseIncome = self:_pickBaseHero(zoneIndex)
    local growDuration = self:_growDurationFor(player, isFirstEgg, zoneIndex, rarity)
    local growEndsAt = now + growDuration

    carried:SetAttribute("Carried", nil)
    carried:SetAttribute(ATTR_BAG_EGG, nil)
    carried:SetAttribute("Growing", true)
    carried:SetAttribute("Grown", false)
    carried:SetAttribute("OwnerUserId", player.UserId)
    carried:SetAttribute("GrowEndsAt", growEndsAt)
    if heroName then
        carried:SetAttribute("PendingHeroName", heroName)
        carried:SetAttribute("PendingGroupIndex", groupIndex)
        carried:SetAttribute("PendingRarity", rarity)
        carried:SetAttribute("PendingBaseIncome", baseIncome)
    end
    carried.Name = "PlantedEgg"
    setPlantedPose(carried, Vector3.new(px, py, pz))
    carried.Parent = plantedFolder

    if data and data.firstEggPlanted ~= true then
        data.firstEggPlanted = true
    end

    local baseScale = 1
    if carried:IsA("Model") then
        local ok, scale = pcall(function()
            return carried:GetScale()
        end)
        if ok and typeof(scale) == "number" then
            baseScale = scale
        end
    end

    local entry: Planted = {
        egg = carried,
        baseSize = if carried:IsA("BasePart") then carried.Size else CollapseConfig.EggSize,
        baseScale = baseScale,
        plantedAt = now,
        growEndsAt = growEndsAt,
        growDuration = growDuration,
        done = false,
        prompt = nil,
        skipPrompt = nil,
        hatching = false,
    }
    table.insert(self._planted, entry)
    self:_attachSkipGrowPrompt(entry)

    -- Nest already marked when bagged on safe zone; safe to re-notify if planted from carry.
    if not bagTool then
        self:_notifyDelivered(carried)
    end

    return true
end

function EggGardenManager:_stepGrow()
    local now = Workspace:GetServerTimeNow()
    for i = #self._planted, 1, -1 do
        local entry = self._planted[i]
        if not entry.egg.Parent then
            table.remove(self._planted, i)
            continue
        end
        if entry.hatching then
            if not entry.egg.Parent then
                table.remove(self._planted, i)
            end
            continue
        end
        if entry.done then
            continue
        end

        local duration = entry.growDuration
        if typeof(duration) ~= "number" or duration <= 0 then
            duration = EggConfig.GrowDuration
        end
        local elapsed = now - entry.plantedAt
        local scale = EggPlaceLogic.growScale(
            elapsed,
            duration,
            EggConfig.GrowStartScale,
            EggConfig.GrowEndScale
        )
        local eggPlace = self:_eggPlaceForEntry(entry)
        local topY = if eggPlace then eggPlace.Position.Y + eggPlace.Size.Y * 0.5 else nil
        applyGrowScale(entry, scale, topY)

        if EggPlaceLogic.isFullyGrown(elapsed, duration) or now >= entry.growEndsAt then
            entry.done = true
            entry.egg:SetAttribute("Growing", false)
            entry.egg:SetAttribute("Grown", true)
            entry.egg:SetAttribute("GrowEndsAt", now)
            self:_attachOpenPrompt(entry)
        end
    end
end

--- Reward-track / admin: spawn a Normal hero at EggPlace (or bag if pen full).
function EggGardenManager:grantHero(player: Player, heroName: string, rarity: string): boolean
    local eggPlace = self:_resolveEggPlace(player)
    local template, resolvedMutation = self:_resolveMutatedTemplate(heroName, "Normal")
    if not template then
        return false
    end
    local at = if eggPlace
        then eggPlace.Position + Vector3.new(0, eggPlace.Size.Y * 0.5, 0)
        else Vector3.new(0, 5, 0)
    local entry = BrainrotLogic.findHero(BrainrotDatabase.ZoneRoster, heroName)
    local baseIncome = if entry then BrainrotLogic.baseIncomeOf(entry) else 0
    local zoneIndex = 1
    if entry then
        for z, roster in BrainrotDatabase.ZoneRoster do
            for _, h in roster do
                if h.name == heroName then
                    zoneIndex = z
                    break
                end
            end
        end
    end
    self:_deliverHero(
        player,
        template,
        heroName,
        zoneIndex,
        rarity,
        resolvedMutation,
        baseIncome,
        at
    )
    return true
end

function EggGardenManager:start()
    BrainrotWorld.publishClientTemplates()
    self._templates = BrainrotWorld.getTemplatesRoot()
    self._folder = self:_ensureFolder(nil)
    self._heroesFolder = self:_ensureHeroesFolder(nil)
    self._eggPlace = self:_resolveEggPlace(nil)
    if not self._eggPlace then
        warn("[EggGarden] EggPlace missing under Base / Workspace")
    end

    Zap.PlaceEgg.SetCallback(function(player: Player, payload)
        self:_tryPlace(player, payload.position)
    end)

    self._trove:Connect(RunService.Heartbeat, function()
        self:_stepGrow()
        for _, player in Players:GetPlayers() do
            self:_tryBagOnSafeZone(player)
        end
    end)
end

function EggGardenManager:destroy()
    self._trove:Destroy()
    table.clear(self._planted)
end

return EggGardenManager
