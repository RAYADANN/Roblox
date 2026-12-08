--!strict
-- Client-only hop/wobble on nest eggs (Zones.Eggs). Staggered random intervals.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] Packages missing")
local Trove = require(Packages.Trove)

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local EggConfig = require(ReplicatedStorage.shared.data.EggConfig)
local EggIdleLogic = require(ReplicatedStorage.shared.util.EggIdleLogic)
local EggVisualLogic = require(ReplicatedStorage.shared.util.EggVisualLogic)

local EggNestIdle = {}

type Track = {
    egg: Model,
    restPos: Vector3,
    rest: EggVisualLogic.RestPose,
    nextAt: number,
    animStart: number?,
    tiltAxis: number,
}

local _trove: any = nil
local _tracks: { [Model]: Track } = {}
local _boundFolders: { [Folder]: boolean } = {}

local function eggsFolders(): { Folder }
    local out: { Folder } = {}
    for _, zones in BaseLayout.getAllZonesFolders() do
        local f = zones:FindFirstChild("Eggs")
        if f and f:IsA("Folder") then
            table.insert(out, f)
        end
    end
    return out
end

local function readRest(egg: Model): EggVisualLogic.RestPose
    local rx = egg:GetAttribute("RestRx")
    local ry = egg:GetAttribute("RestRy")
    local rz = egg:GetAttribute("RestRz")
    if typeof(rx) == "number" and typeof(ry) == "number" and typeof(rz) == "number" then
        return EggVisualLogic.restPose(rx, ry, rz)
    end
    local ox, oy, oz = egg:GetPivot():ToOrientation()
    return EggVisualLogic.restPose(ox, oy, oz)
end

local function applyPose(
    egg: Model,
    pos: Vector3,
    rest: EggVisualLogic.RestPose,
    hop: EggIdleLogic.HopSample?
)
    local y = if hop then hop.y else 0
    local tx = if hop then hop.tiltX else 0
    local tz = if hop then hop.tiltZ else 0
    egg:PivotTo(
        CFrame.new(pos + Vector3.new(0, y, 0))
            * CFrame.fromOrientation(rest.rx + tx, rest.ry, rest.rz + tz)
    )
end

local function snapRest(track: Track)
    applyPose(track.egg, track.restPos, track.rest, nil)
    track.animStart = nil
end

local function scheduleNext(track: Track, now: number)
    track.nextAt = now
        + EggIdleLogic.nextDelay(
            EggConfig.IdleHopMinInterval,
            EggConfig.IdleHopMaxInterval,
            math.random
        )
end

local function isNestEgg(egg: Instance): boolean
    if not egg:IsA("Model") then
        return false
    end
    if egg:GetAttribute("Carried") == true then
        return false
    end
    local nestId = egg:GetAttribute("NestId")
    return typeof(nestId) == "string"
end

local function untrack(egg: Model)
    local track = _tracks[egg]
    if track then
        if egg.Parent then
            snapRest(track)
        end
        _tracks[egg] = nil
    end
end

local function trackEgg(egg: Model)
    if _tracks[egg] then
        return
    end
    if not isNestEgg(egg) then
        return
    end
    local now = os.clock()
    local track: Track = {
        egg = egg,
        restPos = egg:GetPivot().Position,
        rest = readRest(egg),
        nextAt = now + EggIdleLogic.nextDelay(0.2, EggConfig.IdleHopMaxInterval, math.random),
        animStart = nil,
        tiltAxis = 0,
    }
    _tracks[egg] = track
end

local function playerPos(): Vector3?
    local character = Players.LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if root and root:IsA("BasePart") then
        return root.Position
    end
    return nil
end

local function bindFolder(folder: Folder)
    if _boundFolders[folder] then
        return
    end
    _boundFolders[folder] = true
    for _, child in folder:GetChildren() do
        if child:IsA("Model") then
            trackEgg(child)
        end
    end
    if not _trove then
        return
    end
    _trove:Connect(folder.ChildAdded, function(child)
        if child:IsA("Model") then
            trackEgg(child)
        end
    end)
    _trove:Connect(folder.ChildRemoved, function(child)
        if child:IsA("Model") then
            untrack(child)
        end
    end)
end

local function bindAllEggFolders()
    for _, folder in eggsFolders() do
        bindFolder(folder)
    end
end

function EggNestIdle.start()
    EggNestIdle.stop()
    _trove = Trove.new()
    _tracks = {}
    _boundFolders = {}

    bindAllEggFolders()
    -- Streaming / late BaseN.Zones.Eggs
    task.spawn(function()
        for _ = 1, 60 do
            if not _trove then
                return
            end
            bindAllEggFolders()
            task.wait(0.5)
        end
    end)

    local tiltRad = math.rad(EggConfig.IdleHopTiltDeg)
    local duration = math.max(EggConfig.IdleHopDuration, 0.05)
    local maxDist = EggConfig.IdleHopMaxDistance
    local maxDistSq = maxDist * maxDist

    _trove:Connect(RunService.Heartbeat, function()
        local now = os.clock()
        local origin = playerPos()
        for egg, track in _tracks do
            if not egg.Parent then
                _tracks[egg] = nil
                continue
            end
            if egg:GetAttribute("Carried") == true then
                untrack(egg)
                continue
            end

            if track.animStart ~= nil then
                local alpha = (now - track.animStart) / duration
                if alpha >= 1 then
                    snapRest(track)
                    scheduleNext(track, now)
                else
                    local hop = EggIdleLogic.sampleHop(
                        alpha,
                        EggConfig.IdleHopHeight,
                        tiltRad,
                        track.tiltAxis
                    )
                    applyPose(egg, track.restPos, track.rest, hop)
                end
                continue
            end

            if now < track.nextAt then
                continue
            end
            if origin then
                local delta = track.restPos - origin
                if delta:Dot(delta) > maxDistSq then
                    scheduleNext(track, now)
                    continue
                end
            end
            track.tiltAxis = EggIdleLogic.tiltAxis(math.random)
            track.animStart = now
        end
    end)
end

function EggNestIdle.stop()
    for egg, track in _tracks do
        if egg.Parent then
            snapRest(track)
        end
    end
    table.clear(_tracks)
    table.clear(_boundFolders)
    if _trove then
        _trove:Destroy()
        _trove = nil
    end
end

return EggNestIdle
