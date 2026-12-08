--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] ReplicatedStorage.Packages missing — wally install + reconnect Rojo")
local Trove = require(Packages.Trove)

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local CameraShake = require(script.Parent.CameraShake)
local CollapseAudio = require(script.Parent.CollapseAudio)
local CollapseConfig = require(ReplicatedStorage.shared.data.CollapseConfig)
local Zap = require(script.Parent.Parent.net.NetClient)

local CollapseFx = {}
local _trove: any = nil

local _dustBudget = 0
local _dustBudgetAt = 0

local POOL_NAME = "_CollapseHighlightPool"
local DUST_POOL_NAME = "_CollapseDustPool"
local WARN_HL = "CollapseWarnHighlight"
local RESTORE_HL = "CollapseRestoreHighlight"
local WARN_BOX = "CollapseWarnBox"
local RESTORE_BOX = "CollapseRestoreBox"

local DUST_POOL_SIZE = 6
local _dustPool: { BasePart } = {}
local _dustPoolFolder: Folder? = nil

local function isCollapseTelegraph(inst: Instance): boolean
    local n = inst.Name
    return n == WARN_HL or n == RESTORE_HL or n == WARN_BOX or n == RESTORE_BOX
end

--- Keep telegraph only on LocalPlayer's claimed Base (frees Highlight slots).
local function adorneeIsLocalPlot(adornee: Instance?): boolean
    if not adornee then
        return false
    end
    local localBase = BaseLayout.getLocal()
    if not localBase then
        localBase = BaseLayout.getPrimary()
    end
    if not localBase then
        return true
    end
    local base = BaseLayout.findBaseAncestor(adornee)
    if base == nil then
        return true
    end
    return base == localBase
end

local function muteForeignTelegraph(visual: Instance)
    if not isCollapseTelegraph(visual) then
        return
    end
    if visual:IsA("Highlight") then
        if adorneeIsLocalPlot(visual.Adornee) then
            visual.Enabled = true
        else
            visual.Enabled = false
        end
        return
    end
    if visual:IsA("SelectionBox") then
        if not adorneeIsLocalPlot(visual.Adornee) then
            visual.Transparency = 1
            visual.SurfaceTransparency = 1
            visual.LineThickness = 0
        end
    end
end

local function scrubForeignTelegraphs()
    local pool = Workspace:FindFirstChild(POOL_NAME)
    if pool then
        for _, child in pool:GetChildren() do
            muteForeignTelegraph(child)
        end
    end
end

local function playerPosition(): Vector3?
    local character = Players.LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if root and root:IsA("BasePart") then
        return root.Position
    end
    return nil
end

--- True if world position belongs to LocalPlayer's plot (not other BaseN lanes).
local function isLocalPlotPosition(position: Vector3): boolean
    local localPlot = BaseLayout.getLocal() or BaseLayout.getPrimary()
    if localPlot == nil then
        return true
    end
    local bestPlot: Instance? = nil
    local bestDist = math.huge
    local flat = Vector3.new(position.X, 0, position.Z)
    for _, plot in BaseLayout.getAll() do
        local base = plot:FindFirstChild("Base")
        if base and base:IsA("BasePart") then
            local d = (Vector3.new(base.Position.X, 0, base.Position.Z) - flat).Magnitude
            if d < bestDist then
                bestDist = d
                bestPlot = plot
            end
        end
    end
    return bestPlot == localPlot
end

local function ensureDustPool(): Folder
    local existing = Workspace:FindFirstChild(DUST_POOL_NAME)
    if existing and existing:IsA("Folder") then
        _dustPoolFolder = existing
        return existing
    end
    local folder = Instance.new("Folder")
    folder.Name = DUST_POOL_NAME
    folder.Parent = Workspace
    _dustPoolFolder = folder
    return folder
end

local function makeDustAnchor(): BasePart
    local anchor = Instance.new("Part")
    anchor.Name = "CollapseDust"
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanTouch = false
    anchor.CanQuery = false
    anchor.CastShadow = false
    anchor.Transparency = 1
    anchor.Size = Vector3.new(0.2, 0.2, 0.2)
    anchor.Parent = ensureDustPool()

    local attachment = Instance.new("Attachment")
    attachment.Name = "Att"
    attachment.Parent = anchor

    local dust = Instance.new("ParticleEmitter")
    dust.Name = "Dust"
    dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
    dust.Color = ColorSequence.new(Color3.fromRGB(90, 80, 70), Color3.fromRGB(50, 45, 40))
    dust.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1.0),
        NumberSequenceKeypoint.new(1, 2.8),
    })
    dust.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.4),
        NumberSequenceKeypoint.new(1, 1),
    })
    dust.Lifetime = NumberRange.new(0.4, 0.7)
    dust.Speed = NumberRange.new(2, 6)
    dust.SpreadAngle = Vector2.new(50, 50)
    dust.Acceleration = Vector3.new(0, -15, 0)
    dust.Drag = 2
    dust.Rate = 0
    dust.LockedToPart = false
    dust.Parent = attachment

    local chunks = Instance.new("ParticleEmitter")
    chunks.Name = "Chunks"
    chunks.Texture = "rbxasset://textures/particles/smoke_main.dds"
    chunks.Color = ColorSequence.new(Color3.fromRGB(140, 120, 100))
    chunks.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.22),
        NumberSequenceKeypoint.new(1, 0.05),
    })
    chunks.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.15),
        NumberSequenceKeypoint.new(1, 1),
    })
    chunks.Lifetime = NumberRange.new(0.3, 0.5)
    chunks.Speed = NumberRange.new(5, 11)
    chunks.SpreadAngle = Vector2.new(80, 80)
    chunks.Acceleration = Vector3.new(0, -55, 0)
    chunks.Rate = 0
    chunks.Parent = attachment

    return anchor
end

local function acquireDust(): BasePart?
    local anchor = table.remove(_dustPool)
    if anchor and anchor.Parent then
        return anchor
    end
    if #_dustPool + 1 <= DUST_POOL_SIZE then
        return makeDustAnchor()
    end
    -- Soft cap: reuse oldest by creating only if under hard parent count.
    local folder = ensureDustPool()
    if #folder:GetChildren() < DUST_POOL_SIZE then
        return makeDustAnchor()
    end
    return nil
end

local function releaseDust(anchor: BasePart)
    if not anchor.Parent then
        return
    end
    anchor.CFrame = CFrame.new(0, -10_000, 0)
    table.insert(_dustPool, anchor)
end

local function spawnDust(position: Vector3)
    local origin = playerPosition()
    if origin then
        local maxDist = CollapseConfig.DustMaxDistance
        if (origin - position).Magnitude > maxDist then
            return
        end
    end

    local now = os.clock()
    if now - _dustBudgetAt >= 1 then
        _dustBudgetAt = now
        _dustBudget = 0
    end
    if _dustBudget >= CollapseConfig.DustMaxPerSecond then
        return
    end
    _dustBudget += 1

    local anchor = acquireDust()
    if not anchor then
        return
    end
    anchor.CFrame = CFrame.new(position)

    local att = anchor:FindFirstChild("Att")
    local dust = if att then att:FindFirstChild("Dust") else nil
    local chunks = if att then att:FindFirstChild("Chunks") else nil
    if dust and dust:IsA("ParticleEmitter") then
        dust:Emit(5)
    end
    if chunks and chunks:IsA("ParticleEmitter") then
        chunks:Emit(3)
    end

    task.delay(0.9, function()
        releaseDust(anchor)
    end)
end

local function rumbleAt(position: Vector3)
    local origin = playerPosition()
    if not origin then
        return
    end
    local dist = (origin - position).Magnitude
    local maxDist = CollapseConfig.RumbleMaxDistance
    if dist > maxDist then
        return
    end
    local near = 1 - dist / maxDist
    local amp = CollapseConfig.RumbleAmplitude * (0.35 + near * CollapseConfig.RumbleNearBoost)
    CameraShake.pulse(amp, CollapseConfig.RumbleDuration, CollapseConfig.RumbleRoughness)
end

function CollapseFx.start()
    if _trove then
        _trove:Destroy()
    end
    _trove = Trove.new()
    table.clear(_dustPool)
    ensureDustPool()

    local function watchPool(pool: Instance)
        for _, child in pool:GetChildren() do
            muteForeignTelegraph(child)
        end
        _trove:Connect(pool.ChildAdded, function(child)
            muteForeignTelegraph(child)
            task.defer(muteForeignTelegraph, child)
        end)
    end

    local existingPool = Workspace:FindFirstChild(POOL_NAME)
    if existingPool then
        watchPool(existingPool)
    end
    _trove:Connect(Workspace.ChildAdded, function(child)
        if child.Name == POOL_NAME then
            watchPool(child)
        end
    end)

    local localPlayer = Players.LocalPlayer
    _trove:Connect(
        localPlayer:GetAttributeChangedSignal(BaseLayout.PLAYER_ATTR_BASE_NAME),
        scrubForeignTelegraphs
    )

    _trove:Add(Zap.CollapseStarted.On(function(payload)
        scrubForeignTelegraphs()
        local isThief = payload.thiefUserId == Players.LocalPlayer.UserId
        if not isThief then
            return
        end
        CameraShake.play(payload)
        CollapseAudio.playCrack()
    end))

    _trove:Add(Zap.CollapseDrop.On(function(payload)
        if not isLocalPlotPosition(payload.position) then
            return
        end
        spawnDust(payload.position)
        if payload.shake then
            rumbleAt(payload.position)
        end
        CollapseAudio.playDebris()
    end))
end

return CollapseFx
