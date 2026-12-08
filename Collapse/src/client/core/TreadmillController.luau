--!strict
-- Local treadmill: stand on pad → run in place; leave on jump or move input.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] ReplicatedStorage.Packages missing — wally install + reconnect Rojo")
local Trove = require(Packages.Trove)

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local BrainrotPoseLogic = require(ReplicatedStorage.shared.util.BrainrotPoseLogic)
local SpeedConfig = require(ReplicatedStorage.shared.data.SpeedConfig)
local SpeedLogic = require(ReplicatedStorage.shared.util.SpeedLogic)
local TreadmillConfig = require(ReplicatedStorage.shared.data.TreadmillConfig)
local TreadmillDatabase = require(ReplicatedStorage.shared.data.TreadmillDatabase)
local TreadmillLogic = require(ReplicatedStorage.shared.util.TreadmillLogic)
local Zap = require(script.Parent.Parent.net.NetClient)

type PadInfo = {
    model: Model,
    -- Deck / facing reference (Conveyor when present; else best deck part).
    belt: BasePart,
    -- Stand XZ = model bounding-box center (not a side rail).
    centerX: number,
    centerZ: number,
    halfX: number,
    halfZ: number,
    surfaceTopY: number,
    yaw: number,
    trainingFactor: number,
}

type ActiveState = {
    pad: PadInfo,
    mountedAt: number,
    savedAutoRotate: boolean,
    feetOffset: number,
    lastTrainAt: number,
    track: AnimationTrack?,
}

--- Popup uses server-granted amount only (SpeedSync.gain), never local factor guess.
local function playVisualGain(amount: number)
    if amount <= 0 then
        return
    end
    local ui = script.Parent.Parent:FindFirstChild("ui")
    local fxFolder = ui and ui:FindFirstChild("fx")
    local mod = fxFolder and fxFolder:FindFirstChild("SpeedPowerGainFx")
    if mod == nil or not mod:IsA("ModuleScript") then
        return
    end
    local ok, fx = pcall(require, mod)
    if not (ok and fx and typeof(fx.play) == "function") then
        return
    end
    local character = Players.LocalPlayer.Character
    local from = if typeof(fx.screenFromFeet) == "function"
        then fx.screenFromFeet(character)
        else nil
    fx.play({
        amount = amount,
        position = from,
    })
end

local TreadmillController = {}

local _trove: any = nil
local _charTrove: any = nil
local _pads: { PadInfo } = {}
local _active: ActiveState? = nil
local _exitCooldownUntil = 0
local _syncedWalkSpeed = SpeedConfig.MinWalkSpeed
local _ownedLevel = 1
local _slotPivot: CFrame? = nil
local _anchorModel: Model? = nil
local _localVisual: Model? = nil

local refreshPads: () -> ()

local function templatesFolder(): Folder?
    local assets = ReplicatedStorage:FindFirstChild("GameAssets")
    if not assets then
        return nil
    end
    local folder = assets:FindFirstChild("Treadmills")
    if folder and folder:IsA("Folder") then
        return folder
    end
    return nil
end

--- Place model so its axis-aligned bounding box matches `targetBB`.
local function pivotModelToBoundingBox(model: Model, targetBB: CFrame)
    model.PrimaryPart = nil
    local bbCF = model:GetBoundingBox()
    local pivot = model:GetPivot()
    model:PivotTo(targetBB * bbCF:Inverse() * pivot)
end

local function slotCFrameFromAnchor(anchor: Model): CFrame
    -- Always use live bounding box position (SlotPos used to be copied across BaseN → float).
    local bbCF = anchor:GetBoundingBox()
    local lookAttr = anchor:GetAttribute("SlotLook")
    local upAttr = anchor:GetAttribute("SlotUp")
    if typeof(lookAttr) == "Vector3" and typeof(upAttr) == "Vector3" then
        local look = lookAttr.Unit
        local up = upAttr.Unit
        local right = look:Cross(up)
        if right.Magnitude > 0.05 then
            right = right.Unit
            up = right:Cross(look).Unit
            return CFrame.fromMatrix(bbCF.Position, right, up, -look)
        end
    end
    return bbCF
end

local function hideAnchor(model: Model)
    for _, d in model:GetDescendants() do
        if d:IsA("BasePart") then
            d.LocalTransparencyModifier = 1
            d.CanQuery = false
            d.CanCollide = false
            d.CanTouch = false
        elseif d:IsA("BillboardGui") or d:IsA("SurfaceGui") then
            d.Enabled = false
        end
    end
end

local function captureSlotPivot(force: boolean?)
    if _slotPivot and force ~= true then
        return
    end
    local function consider(child: Instance): boolean
        if child:IsA("Model") and TreadmillLogic.isTreadmillName(child.Name) then
            if child:GetAttribute("LocalTreadmill") == true then
                return false
            end
            _anchorModel = child
            _slotPivot = slotCFrameFromAnchor(child)
            child:SetAttribute("WorldTreadmill", true)
            -- Keep SlotPos in sync with live pad for Studio / future boots.
            child:SetAttribute("SlotPos", _slotPivot.Position)
            return true
        end
        return false
    end
    -- Prefer claimed local plot so we never steal Base1's slot on Base2+.
    local plot = BaseLayout.getLocal() or BaseLayout.getPrimary()
    if plot then
        for _, child in plot:GetChildren() do
            if consider(child) then
                return
            end
        end
    end
end

local function applyOwnedVisual()
    -- Re-read from local plot each time (bases can move / claim can change).
    captureSlotPivot(true)
    local slotBB = _slotPivot
    if not slotBB then
        warn("[Treadmill] no slot pivot — cannot place visual")
        return
    end
    local tier = TreadmillDatabase.getByLevel(_ownedLevel)
    if not tier then
        warn(`[Treadmill] missing tier {_ownedLevel}`)
        return
    end
    local folder = templatesFolder()
    if not folder then
        warn("[Treadmill] GameAssets.Treadmills missing")
        return
    end
    local template = folder:FindFirstChild(tier.modelName)
    if not (template and template:IsA("Model")) then
        warn(`[Treadmill] template missing: {tier.modelName}`)
        return
    end

    if _anchorModel and _anchorModel.Parent then
        hideAnchor(_anchorModel)
    end

    if _localVisual then
        _localVisual:Destroy()
        _localVisual = nil
    end

    local clone = template:Clone()
    clone.Name = tier.modelName
    clone:SetAttribute("LocalTreadmill", true)
    clone:SetAttribute("Tier", tier.level)
    clone:SetAttribute("SpeedMult", tier.factor)
    pivotModelToBoundingBox(clone, slotBB)
    clone.Parent = Workspace
    _localVisual = clone
    refreshPads()
end

function TreadmillController.setLevel(level: number)
    local nextLevel = math.clamp(math.floor(level), 1, TreadmillDatabase.tierCount())
    local tier = TreadmillDatabase.getByLevel(nextLevel)
    local wantName = if tier then tier.modelName else nil
    local haveRightVisual = _localVisual ~= nil
        and _localVisual.Parent ~= nil
        and wantName ~= nil
        and _localVisual.Name == wantName
    if nextLevel == _ownedLevel and haveRightVisual then
        return
    end
    _ownedLevel = nextLevel
    applyOwnedVisual()
end

--- Force rebuild visual (after purchase).
function TreadmillController.refreshVisual()
    applyOwnedVisual()
end

local function findBeltPart(model: Model): BasePart?
    for _, name in { "Conveyor", "fire", "Texture", "SolTapis" } do
        local p = model:FindFirstChild(name, true)
        if p and p:IsA("BasePart") then
            return p
        end
    end
    -- Example models have no Conveyor — pick a thick deck near BB center.
    -- (Avoid paper-thin side rails that score high on "flatness".)
    local cf = model:GetBoundingBox()
    local best: BasePart? = nil
    local bestScore = -1
    for _, p in model:GetDescendants() do
        if
            p:IsA("BasePart")
            and p.Name ~= "ThemeRim"
            and p.Name ~= "BillboardAnchor"
            and math.min(p.Size.X, p.Size.Y, p.Size.Z) >= 0.25
        then
            local flat = math.max(p.Size.X, p.Size.Z) / math.max(p.Size.Y, 0.05)
            if flat >= 2 then
                local dist = (Vector3.new(p.Position.X, 0, p.Position.Z) - Vector3.new(
                    cf.Position.X,
                    0,
                    cf.Position.Z
                )).Magnitude
                local area = p.Size.X * p.Size.Z
                local score = area * math.min(flat, 12) - dist * 4
                if score > bestScore then
                    bestScore = score
                    best = p
                end
            end
        end
    end
    return best
end

local function raySurfaceY(model: Model, x: number, z: number): number?
    local cf, size = model:GetBoundingBox()
    -- Start near model mid-height so tall consoles/boards above the deck
    -- (Example treadmills) are not hit first.
    local origin = Vector3.new(x, cf.Position.Y + 1.5, z)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = { model }
    local hit = Workspace:Raycast(origin, Vector3.new(0, -(size.Y + 8), 0), params)
    if hit then
        return hit.Position.Y
    end
    return nil
end

local function ownedTrainFactor(): number?
    local plr = Players.LocalPlayer
    local levelAttr = plr:GetAttribute("TreadmillLevel")
    local level = if typeof(levelAttr) == "number" then levelAttr else nil
    if level == nil then
        return nil
    end
    local def = TreadmillDatabase.getByLevel(
        math.clamp(math.floor(level), 1, TreadmillDatabase.tierCount())
    )
    if not def then
        return nil
    end
    local factor = def.factor
    if plr:GetAttribute("OwnsSpeedDouble") == true then
        factor *= 2
    end
    return math.clamp(factor, SpeedConfig.MinTrainingFactor, SpeedConfig.MaxTrainingFactor)
end

local function readTrainingFactor(model: Model): number
    local owned = ownedTrainFactor()
    if owned ~= nil then
        return owned
    end
    local tierAttr = model:GetAttribute("Tier")
    if typeof(tierAttr) == "number" then
        local def = TreadmillDatabase.getByLevel(tierAttr)
        if def then
            return def.factor
        end
    end
    local fromDb = TreadmillDatabase.resolveForModelName(model.Name)
    if fromDb then
        return fromDb.factor
    end
    local attr = model:GetAttribute("SpeedMult")
    if typeof(attr) == "number" and attr > 0 then
        return math.clamp(attr, SpeedConfig.MinTrainingFactor, SpeedConfig.MaxTrainingFactor)
    end
    local bb = model:FindFirstChild("TreadmillBillboard")
    if bb then
        local label = bb:FindFirstChildWhichIsA("TextLabel", true)
        if label and label.Text ~= "" then
            return SpeedLogic.parseTrainingFactor(
                label.Text,
                SpeedConfig.MinTrainingFactor,
                SpeedConfig.MaxTrainingFactor
            )
        end
    end
    return SpeedConfig.MinTrainingFactor
end

local function getTreadmillBillboard(model: Model): BillboardGui?
    local bb = model:FindFirstChild("TreadmillBillboard")
    if bb and bb:IsA("BillboardGui") then
        return bb
    end
    return nil
end

local function getSpeedLabel(model: Model): TextLabel?
    local bb = getTreadmillBillboard(model)
    if bb == nil then
        return nil
    end
    local label = bb:FindFirstChildWhichIsA("TextLabel", true)
    if label and label:IsA("TextLabel") then
        return label
    end
    return nil
end

--- Hide whole billboard (sneaker + label) while the local player trains on this pad.
local function setBillboardVisible(model: Model, visible: boolean)
    local bb = getTreadmillBillboard(model)
    if bb then
        bb.Enabled = visible
    end
end

--- Apply ladder factor / Tier attrs and "+N/step" billboard text.
local function syncStepBillboard(model: Model, factor: number)
    local label = getSpeedLabel(model)
    local stepGain = SpeedLogic.visualGainPerStep(
        factor,
        SpeedConfig.BasePowerPerTick,
        SpeedConfig.TickIntervalSec,
        SpeedConfig.VisualTickIntervalSec
    )
    if label then
        label.Text = SpeedLogic.formatStepLabel(stepGain)
    end
    local def = TreadmillDatabase.resolveForModelName(model.Name)
    if def then
        model:SetAttribute("Tier", def.level)
        model:SetAttribute("SpeedMult", def.factor)
    else
        model:SetAttribute("SpeedMult", factor)
    end
end

local function buildPad(model: Model): PadInfo?
    local belt = findBeltPart(model)
    if not belt then
        return nil
    end
    local cf, size = model:GetBoundingBox()
    local centerX = cf.Position.X
    local centerZ = cf.Position.Z
    local look = belt.CFrame.LookVector
    local yaw = TreadmillLogic.runYaw(look.X, look.Z, TreadmillConfig.FaceYawOffset)
    local surfaceTopY = raySurfaceY(model, centerX, centerZ)
    if not surfaceTopY then
        local _minV, maxV = BrainrotPoseLogic.meshBoxWorldAabb(belt)
        surfaceTopY = maxV.Y
    end
    return {
        model = model,
        belt = belt,
        centerX = centerX,
        centerZ = centerZ,
        halfX = size.X * 0.5,
        halfZ = size.Z * 0.5,
        surfaceTopY = surfaceTopY,
        yaw = yaw,
        trainingFactor = readTrainingFactor(model),
    }
end

refreshPads = function()
    table.clear(_pads)
    local function addPad(model: Model)
        local pad = buildPad(model)
        if pad then
            syncStepBillboard(pad.model, pad.trainingFactor)
            local mountedHere = _active ~= nil and _active.pad.model == pad.model
            setBillboardVisible(pad.model, not mountedHere)
            table.insert(_pads, pad)
        end
    end

    -- Local owned visual is the only trainable pad when present.
    if _localVisual and _localVisual.Parent then
        addPad(_localVisual)
        return
    end

    local primary = BaseLayout.getPrimary()
    if primary then
        for _, child in primary:GetChildren() do
            if child:IsA("Model") and TreadmillLogic.isTreadmillName(child.Name) then
                addPad(child)
            end
        end
    end
    for _, child in Workspace:GetChildren() do
        if child:IsA("Model") and TreadmillLogic.isTreadmillName(child.Name) then
            addPad(child)
        end
    end
end

--[[
	Character feet offset — same idea as BrainrotPoseLogic.measurePivotBottomOffset:
	distance from HumanoidRootPart down to the lowest mesh-box corner.
]]
local function characterFeetBottomOffset(character: Model, root: BasePart): number
    local lowest = math.huge
    for _, d in character:GetDescendants() do
        if d:IsA("BasePart") then
            local bottom = BrainrotPoseLogic.meshBoxBottomY(d)
            if bottom < lowest then
                lowest = bottom
            end
        end
    end
    if lowest == math.huge then
        return 2
    end
    return root.Position.Y - lowest
end

local function resolveStandCFrame(pad: PadInfo, feetOffset: number): CFrame
    local surfaceY = raySurfaceY(pad.model, pad.centerX, pad.centerZ)
    if not surfaceY then
        surfaceY = pad.surfaceTopY
    else
        pad.surfaceTopY = surfaceY
    end
    local standY = TreadmillLogic.standYFromFeet(
        surfaceY,
        feetOffset * TreadmillConfig.StandHeightScale,
        TreadmillConfig.StandYBias
    )
    return CFrame.new(pad.centerX, standY, pad.centerZ) * CFrame.Angles(0, pad.yaw, 0)
end

--[[
	Enter when over the model BB and near the deck height.
]]
local function padAt(rootPos: Vector3, _hipHeight: number): PadInfo?
    local padExpand = TreadmillConfig.EnterPad
    for _, pad in _pads do
        if pad.model.Parent then
            if
                TreadmillLogic.pointInAabbXZ(
                    rootPos.X,
                    rootPos.Z,
                    pad.centerX,
                    pad.centerZ,
                    pad.halfX,
                    pad.halfZ,
                    padExpand
                )
            then
                local surfaceY = raySurfaceY(pad.model, rootPos.X, rootPos.Z) or pad.surfaceTopY
                if rootPos.Y >= surfaceY - 2 and rootPos.Y <= surfaceY + 8 then
                    return pad
                end
            end
        end
    end
    return nil
end

local function resolveRunAnimation(character: Model): Animation?
    local animate = character:FindFirstChild("Animate")
    if animate then
        for _, folderName in { "run", "walk" } do
            local folder = animate:FindFirstChild(folderName)
            if folder then
                local template = folder:FindFirstChildWhichIsA("Animation")
                if template then
                    return template:Clone()
                end
            end
        end
    end
    local anim = Instance.new("Animation")
    anim.AnimationId = "rbxassetid://913376220"
    return anim
end

local function applySyncedWalkSpeed(humanoid: Humanoid)
    humanoid.WalkSpeed = _syncedWalkSpeed
end

local function applyRunAnimSpeed(track: AnimationTrack?)
    if not track then
        return
    end
    track:AdjustSpeed(SpeedLogic.runAnimSpeed(_syncedWalkSpeed, SpeedConfig.MinWalkSpeed))
end

local function stopActive()
    local active = _active
    if not active then
        return
    end
    _active = nil
    _exitCooldownUntil = os.clock() + TreadmillConfig.ExitCooldownSec
    setBillboardVisible(active.pad.model, true)

    local character = Players.LocalPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        applySyncedWalkSpeed(humanoid)
        humanoid.AutoRotate = active.savedAutoRotate
    end
    if active.track then
        active.track:Stop(0.15)
        active.track:Destroy()
    end
end

local function requestTrainTick(pad: PadInfo)
    Zap.TreadmillTrain.Fire({
        factor = math.clamp(
            math.floor(pad.trainingFactor + 0.5),
            SpeedConfig.MinTrainingFactor,
            SpeedConfig.MaxTrainingFactor
        ),
    })
end

local function mount(pad: PadInfo, humanoid: Humanoid, root: BasePart, character: Model)
    if _active or os.clock() < _exitCooldownUntil or humanoid.Health <= 0 then
        return
    end

    local savedAuto = humanoid.AutoRotate
    humanoid.WalkSpeed = 0
    humanoid.AutoRotate = false
    humanoid.Sit = false

    -- Animal-style mesh bottom offset, never below HipHeight (stable with run anim).
    local feetOffset = math.max(characterFeetBottomOffset(character, root), humanoid.HipHeight)

    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    root.CFrame = resolveStandCFrame(pad, feetOffset)
    pcall(function()
        humanoid:ChangeState(Enum.HumanoidStateType.Running)
    end)

    local track: AnimationTrack? = nil
    local animator = humanoid:FindFirstChildOfClass("Animator")
    if not animator then
        local created = Instance.new("Animator")
        created.Parent = humanoid
        animator = created
    end
    local anim = resolveRunAnimation(character)
    if anim then
        local ok, loaded = pcall(function()
            return (animator :: Animator):LoadAnimation(anim)
        end)
        if ok and loaded then
            track = loaded
            track.Looped = true
            track.Priority = Enum.AnimationPriority.Movement
            track:Play(0.12)
            -- Same cadence as off-pad: scales with derived WalkSpeed (progress).
            applyRunAnimSpeed(track)
        end
        if anim.Parent == nil then
            anim:Destroy()
        end
    end

    local now = os.clock()
    _active = {
        pad = pad,
        mountedAt = now,
        savedAutoRotate = savedAuto,
        feetOffset = feetOffset,
        lastTrainAt = 0,
        track = track,
    }
    setBillboardVisible(pad.model, false)
    -- First grant; popup waits for SpeedSync.gain from server.
    requestTrainTick(pad)
    _active.lastTrainAt = now
end

local function wantsExit(humanoid: Humanoid): boolean
    local active = _active
    if not active then
        return false
    end
    if os.clock() - active.mountedAt < TreadmillConfig.MountGraceSec then
        return false
    end
    -- Move input only. Do NOT treat Freefall as exit — physics jitter after
    -- snap-to-belt was immediately kicking the player off.
    if humanoid.MoveDirection.Magnitude >= TreadmillConfig.ExitMoveThreshold then
        return true
    end
    return humanoid:GetState() == Enum.HumanoidStateType.Jumping
end

local _lastPadRefresh = 0

local function bindCharacter(character: Model)
    if _charTrove then
        _charTrove:Destroy()
    end
    _charTrove = Trove.new()
    stopActive()
    refreshPads()

    local humanoid = character:WaitForChild("Humanoid", 5)
    local root = character:WaitForChild("HumanoidRootPart", 5)
    if not (humanoid and humanoid:IsA("Humanoid") and root and root:IsA("BasePart")) then
        return
    end

    _charTrove:Connect(humanoid.Jumping, function()
        if _active then
            stopActive()
        end
    end)
    _charTrove:Connect(humanoid.StateChanged, function(_old, newState)
        if not _active then
            return
        end
        -- Only intentional jump — not Freefall/Landed.
        if newState == Enum.HumanoidStateType.Jumping then
            stopActive()
        end
    end)
    _charTrove:Connect(humanoid.Died, stopActive)

    _charTrove:Connect(RunService.Heartbeat, function()
        if not character.Parent or humanoid.Health <= 0 then
            stopActive()
            return
        end

        -- Streaming: pads appear late; refresh periodically.
        if os.clock() - _lastPadRefresh > 1 then
            _lastPadRefresh = os.clock()
            refreshPads()
        end

        if _active then
            if wantsExit(humanoid) then
                stopActive()
                return
            end
            local pad = _active.pad
            if not pad.model.Parent then
                stopActive()
                return
            end
            local now = os.clock()
            -- Ask server to grant; popup only when SpeedSync.gain arrives.
            if now - _active.lastTrainAt >= SpeedConfig.TickIntervalSec then
                _active.lastTrainAt = now
                requestTrainTick(pad)
            end
            root.AssemblyLinearVelocity =
                Vector3.new(0, math.min(root.AssemblyLinearVelocity.Y, 0), 0)
            root.AssemblyAngularVelocity = Vector3.zero
            root.CFrame = resolveStandCFrame(pad, _active.feetOffset)
            humanoid.WalkSpeed = 0
            return
        end

        if os.clock() < _exitCooldownUntil then
            return
        end
        local pad = padAt(root.Position, humanoid.HipHeight)
        if pad then
            mount(pad, humanoid, root, character)
        end
    end)
end

function TreadmillController.start()
    if _trove then
        _trove:Destroy()
    end
    if _charTrove then
        _charTrove:Destroy()
        _charTrove = nil
    end
    _trove = Trove.new()
    _active = nil
    _exitCooldownUntil = 0
    _lastPadRefresh = 0

    local attrWalk = Players.LocalPlayer:GetAttribute("WalkSpeed")
    if typeof(attrWalk) == "number" and attrWalk > 0 then
        _syncedWalkSpeed = attrWalk
    end

    _trove:Add(Zap.SpeedSync.SetCallback(function(payload)
        _syncedWalkSpeed = payload.walkSpeed
        if _active then
            local gain = payload.gain
            if typeof(gain) == "number" and gain > 0 then
                playVisualGain(gain)
            end
            -- Stay rooted (WalkSpeed=0) but speed up the run anim as power grows.
            applyRunAnimSpeed(_active.track)
        else
            local character = Players.LocalPlayer.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if humanoid then
                applySyncedWalkSpeed(humanoid)
            end
        end
    end))

    refreshPads()
    applyOwnedVisual()
    _trove:Connect(Workspace.ChildAdded, function(child)
        if child:IsA("Model") and TreadmillLogic.isTreadmillName(child.Name) then
            if child:GetAttribute("LocalTreadmill") ~= true then
                task.defer(function()
                    captureSlotPivot(true)
                    applyOwnedVisual()
                end)
            else
                task.defer(refreshPads)
            end
        end
    end)
    _trove:Connect(
        Players.LocalPlayer:GetAttributeChangedSignal(BaseLayout.PLAYER_ATTR_BASE_NAME),
        function()
            _slotPivot = nil
            _anchorModel = nil
            task.defer(applyOwnedVisual)
        end
    )
    _trove:Connect(Workspace.DescendantAdded, function(desc)
        -- Streaming may insert models under folders later.
        if desc:IsA("Model") and TreadmillLogic.isTreadmillName(desc.Name) then
            task.defer(refreshPads)
        end
    end)
    _trove:Connect(Workspace.ChildRemoved, function(child)
        if child:IsA("Model") and TreadmillLogic.isTreadmillName(child.Name) then
            if _active and _active.pad.model == child then
                stopActive()
            end
            task.defer(refreshPads)
        end
    end)

    local player = Players.LocalPlayer
    local attrLevel = player:GetAttribute("TreadmillLevel")
    if typeof(attrLevel) == "number" then
        TreadmillController.setLevel(attrLevel)
    end
    _trove:Connect(player:GetAttributeChangedSignal("TreadmillLevel"), function()
        local level = player:GetAttribute("TreadmillLevel")
        if typeof(level) == "number" then
            TreadmillController.setLevel(level)
        end
    end)

    if player.Character then
        task.spawn(bindCharacter, player.Character)
    end
    _trove:Connect(player.CharacterAdded, function(character)
        task.spawn(bindCharacter, character)
    end)
end

function TreadmillController.stop()
    stopActive()
    if _localVisual then
        _localVisual:Destroy()
        _localVisual = nil
    end
    if _charTrove then
        _charTrove:Destroy()
        _charTrove = nil
    end
    if _trove then
        _trove:Destroy()
        _trove = nil
    end
    table.clear(_pads)
end

return TreadmillController
