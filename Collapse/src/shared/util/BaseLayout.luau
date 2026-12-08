--!strict
-- Player plot roots: Workspace.Base / Base1..N / Bases/*.
-- Collapse plot marker = EggPlace (tycoon legacy = Stands+Ramp).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BaseLayout = {}

BaseLayout.ATTR_OWNER_USER_ID = "OwnerUserId"
BaseLayout.ATTR_OWNER_NAME = "OwnerName"
BaseLayout.ATTR_BASE_INDEX = "BaseIndex"
BaseLayout.PLAYER_ATTR_BASE_NAME = "BaseName"

local function looksLikeBase(inst: Instance): boolean
    -- Collapse lane markers (any one is enough; streaming may delay siblings).
    if
        inst:FindFirstChild("EggPlace") ~= nil
        or inst:FindFirstChild("Upgrade") ~= nil
        or inst:FindFirstChild("UpgradePen") ~= nil
    then
        return true
    end
    -- Legacy tycoon plot.
    return inst:FindFirstChild("Stands") ~= nil and inst:FindFirstChild("Ramp") ~= nil
end

local function isBaseName(name: string): boolean
    if name == "Base" then
        return true
    end
    return string.match(name, "^Base%d+$") ~= nil
end

--- All plot folders currently in Workspace (ordered by name).
function BaseLayout.getAll(): { Instance }
    local out: { Instance } = {}
    local basesFolder = Workspace:FindFirstChild("Bases")
    if basesFolder then
        for _, child in basesFolder:GetChildren() do
            if looksLikeBase(child) then
                table.insert(out, child)
            end
        end
    end
    for _, child in Workspace:GetChildren() do
        if isBaseName(child.Name) and looksLikeBase(child) then
            table.insert(out, child)
        end
    end
    table.sort(out, function(a, b)
        return a.Name < b.Name
    end)
    return out
end

function BaseLayout.getOwnerUserId(base: Instance?): number?
    if not base then
        return nil
    end
    local raw = base:GetAttribute(BaseLayout.ATTR_OWNER_USER_ID)
    if typeof(raw) == "number" and raw > 0 then
        return raw
    end
    return nil
end

function BaseLayout.getForUserId(userId: number): Instance?
    if userId <= 0 then
        return nil
    end
    for _, base in BaseLayout.getAll() do
        if BaseLayout.getOwnerUserId(base) == userId then
            return base
        end
    end
    for _, player in Players:GetPlayers() do
        if player.UserId == userId then
            local byAttr = player:GetAttribute(BaseLayout.PLAYER_ATTR_BASE_NAME)
            if typeof(byAttr) == "string" and byAttr ~= "" then
                local named = Workspace:FindFirstChild(byAttr)
                if named and looksLikeBase(named) then
                    return named
                end
                local folder = Workspace:FindFirstChild("Bases")
                if folder then
                    local nested = folder:FindFirstChild(byAttr)
                    if nested and looksLikeBase(nested) then
                        return nested
                    end
                end
            end
            break
        end
    end
    return nil
end

--- Climb ancestors until a plot folder is found.
function BaseLayout.findBaseAncestor(inst: Instance?): Instance?
    local cur: Instance? = inst
    while cur and cur ~= Workspace do
        if looksLikeBase(cur) and isBaseName(cur.Name) then
            return cur
        end
        if looksLikeBase(cur) and cur.Parent ~= nil and cur.Parent.Name == "Bases" then
            return cur
        end
        cur = cur.Parent
    end
    return nil
end

function BaseLayout.isOwnedBy(base: Instance?, userId: number): boolean
    local owner = BaseLayout.getOwnerUserId(base)
    return owner ~= nil and owner == userId
end

--- LocalPlayer's claimed base (client). Nil until claim attribute lands.
function BaseLayout.getLocal(): Instance?
    local player = Players.LocalPlayer
    if player == nil then
        return nil
    end
    local byAttr = player:GetAttribute(BaseLayout.PLAYER_ATTR_BASE_NAME)
    if typeof(byAttr) == "string" and byAttr ~= "" then
        local named = Workspace:FindFirstChild(byAttr)
        if named and looksLikeBase(named) then
            return named
        end
        local folder = Workspace:FindFirstChild("Bases")
        if folder then
            local nested = folder:FindFirstChild(byAttr)
            if nested and looksLikeBase(nested) then
                return nested
            end
        end
    end
    return BaseLayout.getForUserId(player.UserId)
end

--- Preferred plot: local claim (client) → Base → Base1 → first discovered.
function BaseLayout.getPrimary(): Instance?
    if RunService:IsClient() then
        local localBase = BaseLayout.getLocal()
        if localBase then
            return localBase
        end
    end
    local named = Workspace:FindFirstChild("Base")
    if named and (looksLikeBase(named) or isBaseName(named.Name)) then
        return named
    end
    local base1 = Workspace:FindFirstChild("Base1")
    if base1 and looksLikeBase(base1) then
        return base1
    end
    local all = BaseLayout.getAll()
    if #all > 0 then
        return all[1]
    end
    -- Streaming: named Base folder may exist before EggPlace/Upgrade arrive.
    if named then
        return named
    end
    return nil
end

local function findDirectOrNested(root: Instance?, name: string): Instance?
    if not root then
        return nil
    end
    local hit = root:FindFirstChild(name)
    if hit then
        return hit
    end
    return root:FindFirstChild(name, true)
end

--- Child under preferred plot / any BaseN / Workspace root (legacy).
function BaseLayout.findChild(name: string, base: Instance?): Instance?
    local hit = findDirectOrNested(base or BaseLayout.getPrimary(), name)
    if hit then
        return hit
    end
    for _, plot in BaseLayout.getAll() do
        hit = findDirectOrNested(plot, name)
        if hit then
            return hit
        end
    end
    for _, child in Workspace:GetChildren() do
        if isBaseName(child.Name) then
            hit = findDirectOrNested(child, name)
            if hit then
                return hit
            end
        end
    end
    return Workspace:FindFirstChild(name) or Workspace:FindFirstChild(name, true)
end

function BaseLayout.getEggPlace(base: Instance?): BasePart?
    local hit = BaseLayout.findChild("EggPlace", base)
    if hit and hit:IsA("BasePart") then
        return hit
    end
    return nil
end

function BaseLayout.getUpgrade(base: Instance?): Model?
    local hit = BaseLayout.findChild("Upgrade", base)
    if hit and hit:IsA("Model") then
        return hit
    end
    return nil
end

function BaseLayout.getUpgradePen(base: Instance?): Model?
    local hit = BaseLayout.findChild("UpgradePen", base)
    if hit and hit:IsA("Model") then
        return hit
    end
    return nil
end

function BaseLayout.getRespawn(base: Instance?): BasePart?
    local hit = BaseLayout.findChild("Respawn", base)
    if hit and hit:IsA("BasePart") then
        return hit
    end
    return nil
end

--- Authored zone-entrance gate (`BaseN.Block`).
function BaseLayout.getBlock(base: Instance?): BasePart?
    local hit = BaseLayout.findChild("Block", base)
    if hit and hit:IsA("BasePart") then
        return hit
    end
    return nil
end

--- Own plot `Base` pad XZ (safe zone after steal).
function BaseLayout.isInSafeZone(userId: number, worldPos: Vector3, padStuds: number?): boolean
    local plot = BaseLayout.getForUserId(userId)
    if not plot then
        return false
    end
    local pad = plot:FindFirstChild("Base")
    if not (pad and pad:IsA("BasePart")) then
        return false
    end
    local slack = if typeof(padStuds) == "number" then padStuds else 2
    local localPos = pad.CFrame:PointToObjectSpace(worldPos)
    local half = pad.Size * 0.5
    return math.abs(localPos.X) <= half.X + slack and math.abs(localPos.Z) <= half.Z + slack
end

function BaseLayout.getLaneIndex(base: Instance?): number
    if not base then
        return 1
    end
    local attr = base:GetAttribute(BaseLayout.ATTR_BASE_INDEX)
    if typeof(attr) == "number" and attr > 0 then
        return math.floor(attr)
    end
    local n = tonumber(string.match(base.Name, "^Base(%d+)$"))
    if n and n > 0 then
        return n
    end
    if base.Name == "Base" then
        return 1
    end
    return 1
end

--- All Zones folders (one per lane + optional Workspace.Zones).
function BaseLayout.getAllZonesFolders(): { Folder }
    local out: { Folder } = {}
    local seen: { [Folder]: boolean } = {}
    local root = Workspace:FindFirstChild("Zones")
    if root and root:IsA("Folder") then
        table.insert(out, root)
        seen[root] = true
    end
    for _, base in BaseLayout.getAll() do
        local z = base:FindFirstChild("Zones")
        if z and z:IsA("Folder") and not seen[z] then
            table.insert(out, z)
            seen[z] = true
        end
    end
    return out
end

--- Steal arena: prefer shared Workspace.Zones, else first plot-local Base.Zones.
function BaseLayout.getZones(): Folder?
    local all = BaseLayout.getAllZonesFolders()
    if #all > 0 then
        return all[1]
    end
    return nil
end

function BaseLayout.getZonesForPlayer(player: Player): Folder?
    local base = BaseLayout.getForUserId(player.UserId)
    if base then
        local z = base:FindFirstChild("Zones")
        if z and z:IsA("Folder") then
            return z
        end
    end
    return BaseLayout.getZones()
end

--- Find runtime folder under any plot, then Workspace root.
function BaseLayout.findRuntimeFolder(name: string): Folder?
    local all = BaseLayout.findAllRuntimeFolders(name)
    if #all > 0 then
        return all[1]
    end
    return nil
end

--- All runtime folders with this name (per-plot + Workspace legacy).
function BaseLayout.findAllRuntimeFolders(name: string): { Folder }
    local out: { Folder } = {}
    local seen: { [Folder]: boolean } = {}
    for _, base in BaseLayout.getAll() do
        local hit = base:FindFirstChild(name)
        if hit and hit:IsA("Folder") and not seen[hit] then
            table.insert(out, hit)
            seen[hit] = true
        end
    end
    local legacy = Workspace:FindFirstChild(name)
    if legacy and legacy:IsA("Folder") and not seen[legacy] then
        table.insert(out, legacy)
    end
    return out
end

--- Runtime folder under plot (PlantedEggs / HatchedHeroes), else Workspace.
function BaseLayout.ensureRuntimeFolder(name: string, base: Instance?): Folder
    local root = base or BaseLayout.getPrimary()
    local parent: Instance = if root then root else Workspace
    local existing = parent:FindFirstChild(name)
    if existing and existing:IsA("Folder") then
        return existing
    end
    local legacy = Workspace:FindFirstChild(name)
    if legacy and legacy:IsA("Folder") then
        if root and legacy.Parent ~= root then
            legacy.Parent = root
        end
        return legacy
    end
    local folder = Instance.new("Folder")
    folder.Name = name
    folder.Parent = parent
    return folder
end

function BaseLayout.getStands(base: Instance?): Instance?
    local root = base or BaseLayout.getPrimary()
    if root then
        local stands = root:FindFirstChild("Stands")
        if stands then
            return stands
        end
    end
    return Workspace:FindFirstChild("Stands")
end

function BaseLayout.getRamp(base: Instance?): Instance?
    local root = base or BaseLayout.getPrimary()
    if root then
        local ramp = root:FindFirstChild("Ramp")
        if ramp then
            return ramp
        end
    end
    return Workspace:FindFirstChild("Ramp")
end

function BaseLayout.getSellBox(base: Instance?): Instance?
    local root = base or BaseLayout.getPrimary()
    if root then
        local sell = root:FindFirstChild("SellBox")
        if sell then
            return sell
        end
    end
    return Workspace:FindFirstChild("SellBox")
end

function BaseLayout.getSellGuy(base: Instance?): Instance?
    local root = base or BaseLayout.getPrimary()
    if root then
        local guy = root:FindFirstChild("SellGuy")
        if guy then
            return guy
        end
    end
    return Workspace:FindFirstChild("SellGuy")
end

function BaseLayout.getSellTable(base: Instance?): Instance?
    local root = base or BaseLayout.getPrimary()
    if root then
        local t = root:FindFirstChild("SellTable")
        if t then
            return t
        end
    end
    return Workspace:FindFirstChild("SellTable")
end

function BaseLayout.getLimited(base: Instance?): Instance?
    local root = base or BaseLayout.getPrimary()
    if root then
        local limited = root:FindFirstChild("Limited")
        if limited then
            return limited
        end
    end
    return Workspace:FindFirstChild("Limited")
end

return BaseLayout
