--!strict
-- Arms forward while any character carries an egg (visible to everyone).
-- Applied on RenderStepped after Animate so the pose is not overwritten.
-- Each new steal restarts the lift.
-- Local steal audio: mute BG music until own Base safe zone; stop egg SFX there.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] ReplicatedStorage.Packages missing — wally install + reconnect Rojo")
local Trove = require(Packages.Trove)

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local EggConfig = require(ReplicatedStorage.shared.data.EggConfig)
local SoundManager = require(script.Parent.SoundManager)

local EggCarryPose = {}

local RENDER_NAME = "CollapseEggCarryPose"
-- Short lead so RunSound starts while still carrying (full EggHatch ≈ 1.94s is too long).
local EGG_STEAL_THEN_RUN_SEC = 0.35
local SAFE_ZONE_PAD = 4
local _localStealGen = 0
--- True while BG music is ducked for the current local steal chase.
local _stealAudioActive = false

type ShoulderPair = {
    right: Motor6D?,
    left: Motor6D?,
}

type CarrierState = {
    liftStartedAt: number,
    shoulders: ShoulderPair,
}

local _trove: any = nil
local _carriers: { [Model]: CarrierState } = {}

local function degTriple(t: { number }): CFrame
    return CFrame.Angles(math.rad(t[1] or 0), math.rad(t[2] or 0), math.rad(t[3] or 0))
end

local function findShoulder(character: Model, name: string): Motor6D?
    local upper = character:FindFirstChild("UpperTorso")
    if upper then
        local m = upper:FindFirstChild(name)
        if m and m:IsA("Motor6D") then
            return m
        end
    end
    local torso = character:FindFirstChild("Torso")
    if torso then
        local spaced = string.gsub(name, "Shoulder", " Shoulder")
        local m = torso:FindFirstChild(spaced)
        if m and m:IsA("Motor6D") then
            return m
        end
    end
    local deep = character:FindFirstChild(name, true)
    if deep and deep:IsA("Motor6D") then
        return deep
    end
    return nil
end

local function resolveShoulders(character: Model): ShoulderPair
    return {
        right = findShoulder(character, "RightShoulder"),
        left = findShoulder(character, "LeftShoulder"),
    }
end

local function hasCarriedEgg(character: Model): boolean
    for _, child in character:GetChildren() do
        if
            child:GetAttribute("Carried") == true
            and (child:IsA("Model") or child:IsA("BasePart"))
        then
            return true
        end
    end
    return false
end

local function isLocalCharacter(character: Model): boolean
    local localPlayer = Players.LocalPlayer
    return localPlayer ~= nil and localPlayer.Character == character
end

local function pointInPartXZ(worldPos: Vector3, part: BasePart, pad: number): boolean
    local localPos = part.CFrame:PointToObjectSpace(worldPos)
    local half = part.Size * 0.5
    return math.abs(localPos.X) <= half.X + pad and math.abs(localPos.Z) <= half.Z + pad
end

--- Own plot `Base` pad = safe zone after a steal.
local function inLocalSafeZone(character: Model): boolean
    local plot = BaseLayout.getLocal() or BaseLayout.getPrimary()
    if plot == nil then
        return false
    end
    local base = plot:FindFirstChild("Base")
    if not (base and base:IsA("BasePart")) then
        return false
    end
    local root = character:FindFirstChild("HumanoidRootPart")
    if not (root and root:IsA("BasePart")) then
        return false
    end
    return pointInPartXZ(root.Position, base, SAFE_ZONE_PAD)
end

local function playLocalStealSounds()
    _localStealGen += 1
    local gen = _localStealGen
    SoundManager.play("egg_steal")
    task.delay(EGG_STEAL_THEN_RUN_SEC, function()
        if gen ~= _localStealGen then
            return
        end
        if not _stealAudioActive then
            return
        end
        local character = Players.LocalPlayer and Players.LocalPlayer.Character
        if character == nil or not hasCarriedEgg(character) then
            return
        end
        if inLocalSafeZone(character) then
            return
        end
        SoundManager.play("egg_run")
    end)
end

local function stopLocalStealSounds()
    _localStealGen += 1
    SoundManager.stop("egg_run")
    SoundManager.stop("egg_steal")
end

local function beginStealAudio()
    if _stealAudioActive then
        return
    end
    _stealAudioActive = true
    SoundManager.fadeOutMusic("bg_music")
    playLocalStealSounds()
end

--- Safe zone reached or egg lost — stop chase SFX and fade music back in.
local function endStealAudio()
    if not _stealAudioActive then
        return
    end
    _stealAudioActive = false
    stopLocalStealSounds()
    SoundManager.fadeInMusic("bg_music")
end

local function beginCarry(character: Model)
    local wasCarrying = _carriers[character] ~= nil
    _carriers[character] = {
        liftStartedAt = os.clock(),
        shoulders = resolveShoulders(character),
    }
    if isLocalCharacter(character) and not wasCarrying then
        beginStealAudio()
    end
end

local function endCarry(character: Model)
    local state = _carriers[character]
    if not state then
        return
    end
    local right = state.shoulders.right
    local left = state.shoulders.left
    if right and right.Parent then
        right.Transform = CFrame.identity
    end
    if left and left.Parent then
        left.Transform = CFrame.identity
    end
    local wasLocal = isLocalCharacter(character)
    _carriers[character] = nil
    if wasLocal then
        endStealAudio()
    end
end

local function applyPose(state: CarrierState)
    local liftSec = math.max(EggConfig.CarryArmLiftSec, 0.05)
    local alpha = math.clamp((os.clock() - state.liftStartedAt) / liftSec, 0, 1)
    local t = 1 - (1 - alpha) ^ 2
    local rightTarget = degTriple(EggConfig.CarryRightShoulderDeg)
    local leftTarget = degTriple(EggConfig.CarryLeftShoulderDeg)
    local right = state.shoulders.right
    local left = state.shoulders.left
    if right and right.Parent then
        right.Transform = CFrame.identity:Lerp(rightTarget, t)
    elseif right == nil then
        -- Shoulders may stream in late (R15).
        return
    end
    if left and left.Parent then
        left.Transform = CFrame.identity:Lerp(leftTarget, t)
    end
end

local function syncCharacter(character: Model)
    if hasCarriedEgg(character) then
        if not _carriers[character] then
            beginCarry(character)
        end
    elseif _carriers[character] then
        endCarry(character)
    end
end

local function bindCharacter(character: Model)
    syncCharacter(character)
    if not _trove then
        return
    end
    _trove:Connect(character.ChildAdded, function(child: Instance)
        local function maybeStart()
            if child:GetAttribute("Carried") == true then
                beginCarry(character)
            end
        end
        maybeStart()
        task.defer(maybeStart)
        if child:IsA("Model") or child:IsA("BasePart") then
            _trove:Connect(child:GetAttributeChangedSignal("Carried"), function()
                if child:GetAttribute("Carried") == true then
                    beginCarry(character)
                elseif not hasCarriedEgg(character) then
                    endCarry(character)
                end
            end)
        end
    end)
    _trove:Connect(character.ChildRemoved, function()
        if not hasCarriedEgg(character) then
            endCarry(character)
        end
    end)
    _trove:Connect(character.AncestryChanged, function(_, parent)
        if parent == nil then
            endCarry(character)
        end
    end)
end

local function bindPlayer(player: Player)
    if player.Character then
        bindCharacter(player.Character)
    end
    if not _trove then
        return
    end
    _trove:Connect(player.CharacterAdded, function(character: Model)
        bindCharacter(character)
    end)
end

function EggCarryPose.start()
    if _trove then
        _trove:Destroy()
    end
    pcall(function()
        RunService:UnbindFromRenderStep(RENDER_NAME)
    end)
    _trove = Trove.new()
    table.clear(_carriers)
    _stealAudioActive = false

    for _, player in Players:GetPlayers() do
        bindPlayer(player)
    end
    _trove:Connect(Players.PlayerAdded, bindPlayer)

    -- After default Animate (Last) so Transform sticks.
    RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Last.Value + 25, function()
        for character, state in _carriers do
            if not character.Parent then
                _carriers[character] = nil
                continue
            end
            if not hasCarriedEgg(character) then
                endCarry(character)
                continue
            end
            -- Refresh motor refs if character finished loading.
            if not state.shoulders.right or not state.shoulders.left then
                state.shoulders = resolveShoulders(character)
            end
            applyPose(state)

            if isLocalCharacter(character) and _stealAudioActive and inLocalSafeZone(character) then
                endStealAudio()
            end
        end
    end)
    _trove:Add(function()
        pcall(function()
            RunService:UnbindFromRenderStep(RENDER_NAME)
        end)
    end)
end

function EggCarryPose.stop()
    for character in _carriers do
        endCarry(character)
    end
    endStealAudio()
    if _trove then
        _trove:Destroy()
        _trove = nil
    end
end

return EggCarryPose
