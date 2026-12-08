--!strict
-- Prefetch StreamingEnabled zones around each player's lane (RequestStreamAroundAsync).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] Packages missing")
local Trove = require(Packages.Trove)

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local ZoneStreamLogic = require(ReplicatedStorage.shared.util.ZoneStreamLogic)
local Zap = require(script.Parent.Parent.net.NetServer)

export type ZoneStreamWarmup = {
    start: (self: ZoneStreamWarmup) -> (),
    warmPlayer: (self: ZoneStreamWarmup, player: Player) -> number,
    destroy: (self: ZoneStreamWarmup) -> (),
}

local STREAM_TIMEOUT = 6
local COOLDOWN_SEC = 20

local ZoneStreamWarmup = {}
ZoneStreamWarmup.__index = ZoneStreamWarmup

local function zoneFloorAabb(zone: Folder): (number?, number?, number?, number?, number?, number?)
    local floor = zone:FindFirstChild("Floor")
    local minX: number? = nil
    local minY: number? = nil
    local minZ: number? = nil
    local maxX: number? = nil
    local maxY: number? = nil
    local maxZ: number? = nil
    local root: Instance? = if floor then floor else zone
    for _, d in (root :: Instance):GetDescendants() do
        if d:IsA("BasePart") then
            local p = d.Position
            local h = d.Size * 0.5
            minX, minY, minZ, maxX, maxY, maxZ = ZoneStreamLogic.expandAabb(
                minX,
                minY,
                minZ,
                maxX,
                maxY,
                maxZ,
                p.X,
                p.Y,
                p.Z,
                h.X,
                h.Y,
                h.Z
            )
        end
    end
    if minX == nil then
        local nest = zone:FindFirstChild("EggSpawn")
            or zone:FindFirstChild("NestNew")
            or zone:FindFirstChildWhichIsA("BasePart", true)
        if nest and nest:IsA("BasePart") then
            local p = nest.Position
            return p.X - 24, p.Y - 4, p.Z - 24, p.X + 24, p.Y + 4, p.Z + 24
        end
    end
    return minX, minY, minZ, maxX, maxY, maxZ
end

local function collectPoints(player: Player): { Vector3 }
    local points: { Vector3 } = {}
    local zonesFolder = BaseLayout.getZonesForPlayer(player) or BaseLayout.getZones()
    if zonesFolder then
        for _, child in zonesFolder:GetChildren() do
            if child:IsA("Folder") and string.match(child.Name, "^Zone%d+") then
                local minX, minY, minZ, maxX, _maxY, maxZ = zoneFloorAabb(child)
                if minX and minY and minZ and maxX and maxZ then
                    local y = minY + 4
                    for _, pt in
                        ZoneStreamLogic.samplePoints(minX, maxX, minZ, maxZ, y, ZoneStreamLogic.DEFAULT_SPACING)
                    do
                        table.insert(points, Vector3.new(pt.x, pt.y, pt.z))
                    end
                end
            end
        end
    end

    local base = BaseLayout.getForUserId(player.UserId) or BaseLayout.getPrimary()
    if base then
        local respawn = base:FindFirstChild("Respawn")
        if respawn and respawn:IsA("BasePart") then
            table.insert(points, respawn.Position)
        end
        local eggPlace = base:FindFirstChild("EggPlace")
        if eggPlace and eggPlace:IsA("BasePart") then
            table.insert(points, eggPlace.Position)
        end
    end

    return points
end

function ZoneStreamWarmup.new(): ZoneStreamWarmup
    local self = setmetatable({
        _trove = Trove.new(),
        _lastWarmAt = {} :: { [Player]: number },
    }, ZoneStreamWarmup) :: any
    return self :: ZoneStreamWarmup
end

function ZoneStreamWarmup:warmPlayer(player: Player): number
    if not player.Parent then
        return 0
    end
    local now = os.clock()
    local last = self._lastWarmAt[player]
    if typeof(last) == "number" and now - last < COOLDOWN_SEC then
        return 0
    end
    self._lastWarmAt[player] = now

    local points = collectPoints(player)
    local warmed = 0
    for _, pos in points do
        if not player.Parent then
            break
        end
        local ok = pcall(function()
            player:RequestStreamAroundAsync(pos, STREAM_TIMEOUT)
        end)
        if ok then
            warmed += 1
        end
        task.wait()
    end
    Logger.debug("ZoneStreamWarmup", `warmed {warmed}/{#points} foci for {player.Name}`)
    return warmed
end

function ZoneStreamWarmup:start()
    Zap.WarmZones.SetCallback(function(player: Player, _pad: number)
        local warmed = self:warmPlayer(player)
        return {
            ok = true,
            warmed = math.clamp(warmed, 0, 255),
        }
    end)

    local function schedule(player: Player)
        task.spawn(function()
            -- Claim + Zones folder may arrive a moment after join.
            for _ = 1, 40 do
                if not player.Parent then
                    return
                end
                if BaseLayout.getZonesForPlayer(player) or BaseLayout.getZones() then
                    break
                end
                task.wait(0.15)
            end
            if player.Parent then
                self:warmPlayer(player)
            end
        end)
    end

    self._trove:Connect(Players.PlayerAdded, schedule)
    for _, player in Players:GetPlayers() do
        schedule(player)
    end
    self._trove:Connect(Players.PlayerRemoving, function(player: Player)
        self._lastWarmAt[player] = nil
    end)
end

function ZoneStreamWarmup:destroy()
    self._trove:Destroy()
end

return ZoneStreamWarmup
