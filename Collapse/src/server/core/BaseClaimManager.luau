--!strict
-- Assign Workspace.Base1..N to players (OwnerUserId / BaseName) and spawn on Base.Respawn.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] Packages missing")
local Trove = require(Packages.Trove)

local BaseClaimLogic = require(ReplicatedStorage.shared.util.BaseClaimLogic)
local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local Logger = require(ReplicatedStorage.shared.util.Logger)

export type BaseClaimManager = {
    start: (self: BaseClaimManager) -> (),
    getBaseForPlayer: (self: BaseClaimManager, player: Player) -> Instance?,
    destroy: (self: BaseClaimManager) -> (),
}

local BaseClaimManager = {}
BaseClaimManager.__index = BaseClaimManager

local function snapshotPlots(): { BaseClaimLogic.PlotRow }
    local rows: { BaseClaimLogic.PlotRow } = {}
    for _, base in BaseLayout.getAll() do
        table.insert(rows, {
            name = base.Name,
            ownerUserId = BaseLayout.getOwnerUserId(base),
        })
    end
    return rows
end

local function findBaseByName(name: string): Instance?
    for _, base in BaseLayout.getAll() do
        if base.Name == name then
            return base
        end
    end
    local hit = Workspace:FindFirstChild(name)
    if hit then
        return hit
    end
    local folder = Workspace:FindFirstChild("Bases")
    if folder then
        return folder:FindFirstChild(name)
    end
    return nil
end

local function assign(base: Instance, player: Player)
    base:SetAttribute(BaseLayout.ATTR_OWNER_USER_ID, player.UserId)
    base:SetAttribute(BaseLayout.ATTR_OWNER_NAME, player.Name)
    local idx = BaseLayout.getLaneIndex(base)
    base:SetAttribute(BaseLayout.ATTR_BASE_INDEX, idx)
    player:SetAttribute(BaseLayout.PLAYER_ATTR_BASE_NAME, base.Name)
end

local function clearBase(base: Instance)
    base:SetAttribute(BaseLayout.ATTR_OWNER_USER_ID, nil)
    base:SetAttribute(BaseLayout.ATTR_OWNER_NAME, nil)
end

--- Place character standing on top of the plot Respawn pad.
local function moveCharacterToRespawn(character: Model, respawn: BasePart)
    local root = character:FindFirstChild("HumanoidRootPart")
    if not (root and root:IsA("BasePart")) then
        return
    end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local hip = if humanoid then humanoid.HipHeight else 2
    local standY = respawn.Position.Y + respawn.Size.Y * 0.5 + hip + root.Size.Y * 0.5
    local look = respawn.CFrame.LookVector
    local flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude < 0.05 then
        flat = Vector3.new(0, 0, -1)
    else
        flat = flat.Unit
    end
    local pos = Vector3.new(respawn.Position.X, standY, respawn.Position.Z)
    root.CFrame = CFrame.lookAt(pos, pos + flat)
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
end

function BaseClaimManager.new(): BaseClaimManager
    local self = setmetatable({
        _trove = Trove.new(),
    }, BaseClaimManager) :: any
    return self :: BaseClaimManager
end

function BaseClaimManager:getBaseForPlayer(player: Player): Instance?
    return BaseLayout.getForUserId(player.UserId)
end

function BaseClaimManager:_teleportToBase(player: Player)
    local base = self:getBaseForPlayer(player)
    if not base then
        return
    end
    local respawn = BaseLayout.getRespawn(base)
    if not respawn then
        Logger.warn("base", `Respawn missing on {base.Name}`)
        return
    end
    local character = player.Character
    if not character then
        return
    end
    -- Wait briefly for HRP on fresh spawns.
    if not character:FindFirstChild("HumanoidRootPart") then
        character:WaitForChild("HumanoidRootPart", 5)
    end
    moveCharacterToRespawn(character, respawn)
end

function BaseClaimManager:_claim(player: Player)
    local existing = BaseLayout.getForUserId(player.UserId)
    if existing then
        player:SetAttribute(BaseLayout.PLAYER_ATTR_BASE_NAME, existing.Name)
        return
    end
    local name = BaseClaimLogic.pickPlot(snapshotPlots(), player.UserId)
    if not name then
        Logger.warn("base", `no free plot for {player.Name}`)
        return
    end
    local base = findBaseByName(name)
    if not base then
        Logger.warn("base", `plot missing {name}`)
        return
    end
    assign(base, player)
    Logger.info("base", `{player.Name} → {base.Name}`)
end

function BaseClaimManager:_release(player: Player)
    local name = BaseClaimLogic.releasePlot(snapshotPlots(), player.UserId)
    player:SetAttribute(BaseLayout.PLAYER_ATTR_BASE_NAME, nil)
    if not name then
        return
    end
    local base = findBaseByName(name)
    if base then
        clearBase(base)
        Logger.info("base", `released {base.Name} from {player.Name}`)
    end
end

function BaseClaimManager:_bindPlayer(player: Player)
    self:_claim(player)
    self:_teleportToBase(player)
    self._trove:Connect(player.CharacterAdded, function(character: Model)
        -- Claim is already done; wait for HRP then move to this player's Respawn.
        task.defer(function()
            if not character.Parent then
                return
            end
            character:WaitForChild("HumanoidRootPart", 5)
            if player.Parent and character.Parent then
                self:_teleportToBase(player)
            end
        end)
    end)
end

function BaseClaimManager:start()
    for _, base in BaseLayout.getAll() do
        base:SetAttribute(BaseLayout.ATTR_BASE_INDEX, BaseLayout.getLaneIndex(base))
        if BaseLayout.getOwnerUserId(base) == nil then
            clearBase(base)
        end
    end

    for _, player in Players:GetPlayers() do
        self:_bindPlayer(player)
    end
    self._trove:Connect(Players.PlayerAdded, function(player: Player)
        self:_bindPlayer(player)
    end)
    self._trove:Connect(Players.PlayerRemoving, function(player: Player)
        self:_release(player)
    end)
end

function BaseClaimManager:destroy()
    self._trove:Destroy()
end

return BaseClaimManager
