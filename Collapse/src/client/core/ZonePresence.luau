--!strict
-- LocalPlayer zone from Zones floors (Base.Zones or Workspace.Zones). HUD-only.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local BrainrotLogic = require(ReplicatedStorage.shared.util.BrainrotLogic)
local ZoneBannerLogic = require(ReplicatedStorage.shared.util.ZoneBannerLogic)
local ZoneConfig = require(ReplicatedStorage.shared.data.ZoneConfig)
local ZoneLogic = require(ReplicatedStorage.shared.util.ZoneLogic)

local function rgb(triple: { number }): Color3
    return Color3.fromRGB(triple[1] or 255, triple[2] or 255, triple[3] or 255)
end

local HOLD_SEC = 0.22

local ZonePresence = {}

local _conn: RBXScriptConnection? = nil
local _onEnter: ((
    zoneIndex: number,
    name: string,
    floor: Color3,
    wall: Color3,
    recommendedSpeedPower: number
) -> ())? =
    nil

local function floorBounds(zone: Folder): (Vector3, Vector3)
    local floor = zone:FindFirstChild("Floor")
    local minV: Vector3? = nil
    local maxV: Vector3? = nil
    if floor then
        for _, p in floor:GetDescendants() do
            if p:IsA("BasePart") then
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
    end
    return minV, maxV
end

local function localZonesFolder(): Folder?
    local player = Players.LocalPlayer
    if player == nil then
        return nil
    end
    local owned = BaseLayout.getZonesForPlayer(player)
    if owned then
        return owned
    end
    -- Claim not ready yet — prefer local plot Zones, never all lanes.
    local plot = BaseLayout.getLocal() or BaseLayout.getPrimary()
    if plot then
        local z = plot:FindFirstChild("Zones")
        if z and z:IsA("Folder") then
            return z
        end
    end
    return BaseLayout.getZones()
end

local function collectRegions(): { BrainrotLogic.ZoneRegion }
    local list: { BrainrotLogic.ZoneRegion } = {}
    local zones = localZonesFolder()
    if zones == nil then
        return list
    end
    for _, child in zones:GetChildren() do
        if child:IsA("Folder") then
            local n = tonumber(string.match(child.Name, "^Zone(%d+)$"))
            if typeof(n) == "number" then
                local minV, maxV = floorBounds(child)
                table.insert(list, {
                    zoneIndex = n,
                    minX = minV.X,
                    maxX = maxV.X,
                    minZ = minV.Z,
                    maxZ = maxV.Z,
                })
            end
        end
    end
    return list
end

function ZonePresence.start(onEnter: (
    zoneIndex: number,
    name: string,
    floor: Color3,
    wall: Color3,
    recommendedSpeedPower: number
) -> ())
    ZonePresence.stop()
    _onEnter = onEnter
    local state = ZoneBannerLogic.initial()
    local acc = 0
    _conn = RunService.Heartbeat:Connect(function(dt)
        acc += dt
        if acc < 0.1 then
            return
        end
        acc = 0
        local player = Players.LocalPlayer
        local character = player and player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local zone: number? = nil
        if root and root:IsA("BasePart") then
            zone = BrainrotLogic.zoneContainingPoint(
                collectRegions(),
                root.Position.X,
                root.Position.Z
            )
        end
        local fire: number?
        state, fire = ZoneBannerLogic.step(state, zone, os.clock(), HOLD_SEC)
        if fire ~= nil and _onEnter then
            local name = ZoneLogic.getName(ZoneConfig.Zones, fire, ZoneConfig.DefaultName)
            local row = ZoneConfig.Zones[fire]
            local floor = rgb(if row then row.FloorRgb else ZoneConfig.ApproachRgb)
            local wall = rgb(if row then row.WallRgb else ZoneConfig.ApproachRgb)
            local recommended = ZoneLogic.getRecommendedPower(
                ZoneConfig.Zones,
                fire,
                ZoneConfig.DefaultRecommendedSpeedPower
            )
            _onEnter(fire, name, floor, wall, recommended)
        end
    end)
end

function ZonePresence.stop()
    if _conn then
        _conn:Disconnect()
        _conn = nil
    end
    _onEnter = nil
end

return ZonePresence
