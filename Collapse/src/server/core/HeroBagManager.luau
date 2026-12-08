--!strict
-- Pen ↔ backpack bag for hatched heroes (+ default Roblox Tool backpack).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] Packages missing")
local Trove = require(Packages.Trove)

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local BrainrotWorld = require(script.Parent.BrainrotWorld)
local HatchMutationDatabase = require(ReplicatedStorage.shared.data.HatchMutationDatabase)
local HatchMutationLogic = require(ReplicatedStorage.shared.util.HatchMutationLogic)
local HeroBagLogic = require(ReplicatedStorage.shared.util.HeroBagLogic)
local NetTypes = require(ReplicatedStorage.shared.net.NetTypes)
local PlayerDataMod = require(ReplicatedStorage.shared.types.PlayerData)
local Zap = require(script.Parent.Parent.net.NetServer)

type PlayerData = PlayerDataMod.PlayerData
type BagHero = HeroBagLogic.BagHero

export type Deps = {
    getData: (Player) -> PlayerData?,
    sync: (Player) -> (),
}

export type HeroBagManager = {
    start: (self: HeroBagManager) -> (),
    destroy: (self: HeroBagManager) -> (),
    countPen: (self: HeroBagManager, player: Player) -> number,
    penHasSpace: (self: HeroBagManager, player: Player) -> boolean,
    addToBag: (self: HeroBagManager, player: Player, row: BagHero) -> boolean,
    unequip: (self: HeroBagManager, player: Player, uid: string) -> boolean,
    equip: (self: HeroBagManager, player: Player, uid: string) -> boolean,
    syncTools: (self: HeroBagManager, player: Player) -> (),
    inventoryJson: (self: HeroBagManager, player: Player) -> string,
}

local ATTR_UID = "HeroUid"
local TOOL_ATTR = "CollapseHeroUid"

local HeroBagManager = {}
HeroBagManager.__index = HeroBagManager

local function newUid(): string
    return HttpService:GenerateGUID(false)
end

local function ensureUid(model: Model): string
    local existing = model:GetAttribute(ATTR_UID)
    if typeof(existing) == "string" and existing ~= "" then
        return existing
    end
    local uid = newUid()
    model:SetAttribute(ATTR_UID, uid)
    return uid
end

local function eachOwnedHero(ownerUserId: number, fn: (Model) -> ())
    for _, folder in BaseLayout.findAllRuntimeFolders("HatchedHeroes") do
        for _, child in folder:GetChildren() do
            if child:IsA("Model") and child:GetAttribute("OwnerUserId") == ownerUserId then
                fn(child)
            end
        end
    end
end

local function bagFromData(data: PlayerData): { BagHero }
    local out: { BagHero } = {}
    for _, raw in data.inventory do
        if typeof(raw) == "table" then
            local row = HeroBagLogic.fromContainer(raw :: any)
            if row then
                table.insert(out, row)
            end
        end
    end
    return out
end

local function writeBag(data: PlayerData, bag: { BagHero })
    local encoded = {}
    for _, row in bag do
        table.insert(encoded, HeroBagLogic.toContainer(row))
    end
    data.inventory = encoded :: any
end

local function modelToBag(model: Model): BagHero
    local uid = ensureUid(model)
    local nameAttr = model:GetAttribute("BaseHeroName")
    local heroId = if typeof(nameAttr) == "string" and nameAttr ~= "" then nameAttr else model.Name
    local rarityAttr = model:GetAttribute("Rarity")
    local mutAttr = model:GetAttribute("Mutation")
    local incomeAttr = model:GetAttribute("IncomePerSec")
    if typeof(incomeAttr) ~= "number" then
        incomeAttr = model:GetAttribute("IncomePerMini")
    end
    local zoneAttr = model:GetAttribute("ZoneIndex")
    return {
        uid = uid,
        heroId = heroId,
        displayName = heroId,
        rarity = if typeof(rarityAttr) == "string" then rarityAttr else "Common",
        mutation = if typeof(mutAttr) == "string" and mutAttr ~= "" then mutAttr else "Normal",
        incomePerSec = if typeof(incomeAttr) == "number" then incomeAttr else 0,
        zoneIndex = if typeof(zoneAttr) == "number" then zoneAttr else 1,
    }
end

local function clearHeroTools(player: Player)
    local function scrub(parent: Instance?)
        if not parent then
            return
        end
        for _, child in parent:GetChildren() do
            if child:IsA("Tool") and typeof(child:GetAttribute(TOOL_ATTR)) == "string" then
                child:Destroy()
            end
        end
    end
    scrub(player:FindFirstChildOfClass("Backpack"))
    local character = player.Character
    if character then
        scrub(character)
    end
end

local HAND_TARGET_HEIGHT = 2.2
-- Right-hand hold: upright-ish, slightly forward so the model clears the arm.
local TOOL_GRIP = CFrame.new(0, -0.25, -0.5) * CFrame.Angles(math.rad(-15), 0, 0)

local function resolveTemplate(heroId: string, mutation: string): Model?
    local def = HatchMutationDatabase.Mutations[mutation] or HatchMutationDatabase.Mutations.Normal
    local modelName = HatchMutationLogic.modelName(heroId, def)
    local template = BrainrotWorld.findPackHero(heroId, def.folder, modelName)
    if template then
        return template
    end
    local normal = HatchMutationDatabase.Mutations.Normal
    return BrainrotWorld.findPackHero(
        heroId,
        normal.folder,
        HatchMutationLogic.modelName(heroId, normal)
    )
end

local function makeHandle(tool: Tool): BasePart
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
    return handle
end

local function weldModelToHandle(model: Model, handle: BasePart)
    for _, d in model:GetDescendants() do
        if d:IsA("BasePart") then
            d.Anchored = false
            d.CanCollide = false
            d.CanTouch = false
            d.CanQuery = false
            d.Massless = true
            local weld = Instance.new("WeldConstraint")
            weld.Part0 = handle
            weld.Part1 = d
            weld.Parent = handle
        end
    end
end

local function attachHeroVisual(tool: Tool, row: BagHero)
    local handle = makeHandle(tool)
    local template = resolveTemplate(row.heroId, row.mutation)
    if not template then
        return
    end
    local clone = template:Clone()
    local keepFx = row.mutation ~= "Normal" and row.mutation ~= ""
    BrainrotWorld.prepareClone(clone, { keepFx = keepFx })
    clone.Name = "HoldVisual"
    local okScale, size = pcall(function()
        local _, box = clone:GetBoundingBox()
        return box
    end)
    if okScale and typeof(size) == "Vector3" then
        local factor = HAND_TARGET_HEIGHT / math.max(size.Y, 0.01)
        pcall(function()
            clone:ScaleTo(clone:GetScale() * math.clamp(factor, 0.12, 0.55))
        end)
    end
    clone.Parent = tool
    clone:PivotTo(handle.CFrame)
    weldModelToHandle(clone, handle)
end

local function makeTool(row: BagHero): Tool
    local tool = Instance.new("Tool")
    tool.Name = row.displayName
    tool.RequiresHandle = true
    tool.CanBeDropped = false
    tool.Grip = TOOL_GRIP
    tool:SetAttribute(TOOL_ATTR, row.uid)
    tool:SetAttribute("IncomePerSec", row.incomePerSec)
    tool:SetAttribute("Rarity", row.rarity)
    tool:SetAttribute("Mutation", row.mutation)
    local tip = Instance.new("StringValue")
    tip.Name = "ToolTip"
    tip.Value = string.format("%s  $%d/s", row.displayName, math.floor(row.incomePerSec + 0.5))
    tip.Parent = tool
    attachHeroVisual(tool, row)
    return tool
end

function HeroBagManager.new(deps: Deps): HeroBagManager
    local self = setmetatable({
        _getData = deps.getData,
        _sync = deps.sync,
        _trove = Trove.new(),
    }, HeroBagManager) :: any
    return self :: HeroBagManager
end

function HeroBagManager:countPen(player: Player): number
    local n = 0
    eachOwnedHero(player.UserId, function()
        n += 1
    end)
    return n
end

function HeroBagManager:penHasSpace(player: Player): boolean
    local data = self._getData(player)
    if not data then
        return false
    end
    return HeroBagLogic.penHasSpace(self:countPen(player), data.penLevel or 0)
end

function HeroBagManager:inventoryJson(player: Player): string
    local data = self._getData(player)
    if not data then
        return "[]"
    end
    return NetTypes.encodeInventory(data.inventory)
end

function HeroBagManager:syncTools(player: Player)
    local data = self._getData(player)
    if not data then
        return
    end
    clearHeroTools(player)
    local backpack = player:FindFirstChildOfClass("Backpack")
    if not backpack then
        return
    end
    for _, row in bagFromData(data) do
        makeTool(row).Parent = backpack
    end
end

function HeroBagManager:addToBag(player: Player, row: BagHero): boolean
    local data = self._getData(player)
    if not data then
        return false
    end
    local bag = bagFromData(data)
    if HeroBagLogic.findIndex(bag, row.uid) then
        return false
    end
    table.insert(bag, row)
    writeBag(data, bag)
    self:syncTools(player)
    self._sync(player)
    return true
end

function HeroBagManager:unequip(player: Player, uid: string): boolean
    local data = self._getData(player)
    if not data then
        return false
    end
    local found: Model? = nil
    eachOwnedHero(player.UserId, function(model)
        if ensureUid(model) == uid then
            found = model
        end
    end)
    if not found then
        return false
    end
    local row = modelToBag(found)
    found:Destroy()
    local bag = bagFromData(data)
    table.insert(bag, row)
    writeBag(data, bag)
    self:syncTools(player)
    self._sync(player)
    return true
end

function HeroBagManager:equip(player: Player, uid: string): boolean
    local data = self._getData(player)
    if not data then
        return false
    end
    if not HeroBagLogic.penHasSpace(self:countPen(player), data.penLevel or 0) then
        return false
    end
    local bag = bagFromData(data)
    local row = HeroBagLogic.removeUid(bag, uid)
    if not row then
        return false
    end
    local template = resolveTemplate(row.heroId, row.mutation)
    if not template then
        table.insert(bag, row)
        writeBag(data, bag)
        return false
    end

    local base = BaseLayout.getForUserId(player.UserId)
    local folder = BaseLayout.ensureRuntimeFolder("HatchedHeroes", base)
    local eggPlace = BaseLayout.getEggPlace(base)
    local clone = template:Clone()
    local keepFx = row.mutation ~= "Normal" and row.mutation ~= ""
    BrainrotWorld.prepareClone(clone, { keepFx = keepFx })
    clone.Name = row.displayName
    clone:SetAttribute(ATTR_UID, row.uid)
    clone:SetAttribute("ZoneIndex", row.zoneIndex)
    clone:SetAttribute("OwnerUserId", player.UserId)
    clone:SetAttribute("Hatched", true)
    clone:SetAttribute("Rarity", row.rarity)
    clone:SetAttribute("Mutation", row.mutation)
    clone:SetAttribute("BaseHeroName", row.heroId)
    clone:SetAttribute("IncomePerSec", row.incomePerSec)
    clone:SetAttribute("IncomePerMini", row.incomePerSec)
    clone.Parent = folder

    local box = BrainrotWorld.getMeshBox(clone)
    if box and eggPlace then
        local bottom = BrainrotWorld.measurePivotBottomOffset(clone, box)
        local yaw = math.random() * math.pi * 2
        local baseRot = template:GetPivot().Rotation
        local at = eggPlace.Position
        local groundY = eggPlace.Position.Y + eggPlace.Size.Y * 0.5
        BrainrotWorld.setModelPose(clone, baseRot, yaw, bottom, at.X, groundY, at.Z)
    end

    writeBag(data, bag)
    self:syncTools(player)
    self._sync(player)
    return true
end

function HeroBagManager:start()
    Zap.UnequipPenHero.SetCallback(function(player: Player, uid: string)
        local ok = self:unequip(player, uid)
        return { ok = ok, err = if ok then "" else "fail" }
    end)
    Zap.EquipPenHero.SetCallback(function(player: Player, uid: string)
        local ok = self:equip(player, uid)
        return { ok = ok, err = if ok then "" else "fail" }
    end)

    local function bindPlayer(player: Player)
        task.defer(function()
            self:syncTools(player)
        end)
        self._trove:Connect(player.CharacterAdded, function(character)
            task.defer(function()
                self:syncTools(player)
            end)
            self._trove:Connect(character.ChildAdded, function(child)
                if child:IsA("Tool") then
                    local uid = child:GetAttribute(TOOL_ATTR)
                    if typeof(uid) == "string" then
                        self._trove:Connect(child.Activated, function()
                            self:equip(player, uid)
                        end)
                    end
                end
            end)
        end)
        local backpack = player:WaitForChild("Backpack", 10)
        if backpack then
            self._trove:Connect(backpack.ChildAdded, function(child)
                if child:IsA("Tool") then
                    local uid = child:GetAttribute(TOOL_ATTR)
                    if typeof(uid) == "string" then
                        self._trove:Connect(child.Activated, function()
                            self:equip(player, uid)
                        end)
                    end
                end
            end)
        end
    end

    for _, player in Players:GetPlayers() do
        bindPlayer(player)
    end
    self._trove:Connect(Players.PlayerAdded, bindPlayer)
end

function HeroBagManager:destroy()
    self._trove:Destroy()
end

-- Re-export helpers used by EggGarden / EconomyPen.
HeroBagManager.ATTR_UID = ATTR_UID
HeroBagManager.ensureUid = ensureUid
HeroBagManager.newUid = newUid
HeroBagManager.modelToBag = modelToBag

return HeroBagManager
