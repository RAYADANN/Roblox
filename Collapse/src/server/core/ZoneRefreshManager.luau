--!strict
-- Shared Zones refresh cycle: HUD timer → teleport (if not safe) → Block gate → rebuild nests.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] Packages missing")
local Trove = require(Packages.Trove)

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local EggConfig = require(ReplicatedStorage.shared.data.EggConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Zap = require(script.Parent.Parent.net.NetServer)
local ZoneRefreshLogic = require(ReplicatedStorage.shared.util.ZoneRefreshLogic)

export type Deps = {
    refreshNests: () -> (),
    isCollapseBusy: (() -> boolean)?,
    --- Undo a mid-steal when zone lock kicks the player (egg not credited).
    restoreNest: ((nestId: string) -> ())?,
}

export type ZoneRefreshManager = {
    start: (self: ZoneRefreshManager) -> (),
    destroy: (self: ZoneRefreshManager) -> (),
    getEndsAt: (self: ZoneRefreshManager) -> number,
    isLocked: (self: ZoneRefreshManager) -> boolean,
}

local ATTR_REST_TRANS = "CollapseBlockRestTransparency"

local ZoneRefreshManager = {}
ZoneRefreshManager.__index = ZoneRefreshManager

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

local function rememberRestTransparency(part: BasePart)
    if typeof(part:GetAttribute(ATTR_REST_TRANS)) ~= "number" then
        part:SetAttribute(ATTR_REST_TRANS, part.Transparency)
    end
end

local function applyBlockLocked(part: BasePart, locked: boolean)
    rememberRestTransparency(part)
    part.Anchored = true
    part.CanCollide = locked
    part.CanQuery = locked
    part.CanTouch = false
    part.CastShadow = locked
    if locked then
        local rest = part:GetAttribute(ATTR_REST_TRANS)
        -- Visible gate; prefer authored look if it was see-through.
        if typeof(rest) == "number" and rest < 1 then
            part.Transparency = rest
        else
            part.Transparency = 0.3
        end
    else
        -- Open: fully invisible, no collision.
        part.Transparency = 1
    end
end

--- Drop carried steal eggs with no inventory credit; restore nest.
local function discardCarriedSteal(character: Model, restoreNest: ((string) -> ())?)
    local toDestroy: { Instance } = {}
    for _, child in character:GetChildren() do
        if child:GetAttribute("Carried") == true then
            table.insert(toDestroy, child)
        end
    end
    for _, egg in toDestroy do
        local nestId = egg:GetAttribute("NestId")
        egg:Destroy()
        if typeof(nestId) == "string" and restoreNest then
            restoreNest(nestId)
        end
    end
end

function ZoneRefreshManager.new(deps: Deps): ZoneRefreshManager
    local self = setmetatable({
        _refreshNests = deps.refreshNests,
        _isCollapseBusy = deps.isCollapseBusy,
        _restoreNest = deps.restoreNest,
        _trove = Trove.new(),
        _endsAt = 0,
        _locked = false,
        _locks = {} :: { BasePart },
        _cycling = false,
    }, ZoneRefreshManager) :: any
    return self :: ZoneRefreshManager
end

function ZoneRefreshManager:getEndsAt(): number
    return self._endsAt
end

function ZoneRefreshManager:isLocked(): boolean
    return self._locked
end

function ZoneRefreshManager:_broadcast()
    Zap.ZoneRefreshSync.FireAll({
        endsAt = self._endsAt,
        locked = self._locked,
    })
end

function ZoneRefreshManager:_syncPlayer(player: Player)
    Zap.ZoneRefreshSync.Fire(player, {
        endsAt = self._endsAt,
        locked = self._locked,
    })
end

function ZoneRefreshManager:_ensureLocks()
    table.clear(self._locks)
    for _, base in BaseLayout.getAll() do
        local part = BaseLayout.getBlock(base)
        if part then
            applyBlockLocked(part, self._locked)
            table.insert(self._locks, part)
        else
            Logger.warn("zone_refresh", `Block missing on {base.Name}`)
        end
    end
end

function ZoneRefreshManager:_setLocked(locked: boolean)
    self._locked = locked
    for _, part in self._locks do
        if part.Parent then
            applyBlockLocked(part, locked)
        end
    end
end

--- Timer hit 0: EVERY player → own Respawn. No exceptions (incl. mid-steal runners).
function ZoneRefreshManager:_teleportAllToSafeZone()
    for _, player in Players:GetPlayers() do
        local base = BaseLayout.getForUserId(player.UserId)
        if not base then
            Logger.warn("zone_refresh", `no base for {player.Name}, skip teleport`)
            continue
        end
        local respawn = BaseLayout.getRespawn(base)
        if not respawn then
            Logger.warn("zone_refresh", `Respawn missing on {base.Name}`)
            continue
        end
        local character = player.Character
        if not character then
            continue
        end
        local root = character:FindFirstChild("HumanoidRootPart")
        if not (root and root:IsA("BasePart")) then
            continue
        end
        -- Void in-progress steals (not credited). Already-bagged Tools stay.
        discardCarriedSteal(character, self._restoreNest)
        moveCharacterToRespawn(character, respawn)
        -- Stick the teleport if physics/ownership fights for a frame.
        task.defer(function()
            if character.Parent and root.Parent then
                moveCharacterToRespawn(character, respawn)
            end
        end)
    end
end

function ZoneRefreshManager:_beginCycle()
    local now = Workspace:GetServerTimeNow()
    self._endsAt = ZoneRefreshLogic.endsAt(now, EggConfig.TunnelRefreshSec)
    self:_setLocked(false)
    self:_broadcast()
end

function ZoneRefreshManager:_runRefresh()
    if self._cycling then
        return
    end
    self._cycling = true
    Logger.info("zone_refresh", "lock: teleport ALL to safe zone + Block")
    -- Timer 0 → always teleport everyone first (even mid-steal / during collapse).
    self:_teleportAllToSafeZone()
    self:_setLocked(true)
    self:_broadcast()

    local lockSec = EggConfig.ZoneLockDurationSec
    task.wait(math.max(0.05, lockSec))

    -- Nest refill can wait for collapse to finish; players are already safe.
    local waits = 0
    while self._isCollapseBusy and self._isCollapseBusy() and waits < 60 do
        task.wait(0.25)
        waits += 1
    end
    if not (self._isCollapseBusy and self._isCollapseBusy()) then
        self._refreshNests()
        Logger.info("zone_refresh", "nests rebuilt")
    else
        Logger.warn("zone_refresh", "nest refill skipped — collapse still busy")
    end

    self:_setLocked(false)
    self._cycling = false
    self:_beginCycle()
end

function ZoneRefreshManager:start()
    self:_ensureLocks()
    self:_beginCycle()

    self._trove:Connect(Players.PlayerAdded, function(player: Player)
        task.defer(function()
            self:_syncPlayer(player)
        end)
    end)
    for _, player in Players:GetPlayers() do
        self:_syncPlayer(player)
    end

    local alive = true
    self._trove:Add(function()
        alive = false
    end)
    task.spawn(function()
        while alive do
            task.wait(0.25)
            if not alive then
                break
            end
            if self._cycling then
                continue
            end
            local now = Workspace:GetServerTimeNow()
            if ZoneRefreshLogic.isExpired(self._endsAt, now) then
                self:_runRefresh()
            end
        end
    end)
end

function ZoneRefreshManager:destroy()
    self:_setLocked(false)
    self._trove:Destroy()
end

return ZoneRefreshManager
