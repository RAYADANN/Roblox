--!strict
-- First-time FTUE: beam (Workspace.Attachment template) → nearest egg → EggPlace + Tap!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] Packages missing")
local Trove = require(Packages.Trove)

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local TutorialGuideLogic = require(ReplicatedStorage.shared.util.TutorialGuideLogic)
local Zap = require(script.Parent.Parent.net.NetClient)

local TutorialGuide = {}

local TEMPLATE_NAME = "Attachment"
local HIGHLIGHT_NAME = "CollapseTutorialHighlight"
local TAP_BILLBOARD_NAME = "CollapseTutorialTap"
local ATT0_NAME = "CollapseTutorialAtt0"
local ATT1_NAME = "CollapseTutorialAtt1"
local BEAM_NAME = "CollapseTutorialBeam"

local FILL = Color3.fromRGB(255, 210, 60)
local OUTLINE = Color3.fromRGB(255, 255, 200)

local _trove: any = nil
local _active = false
local _completed = false
local _phase: "egg" | "place" = "egg"
local _beam: Beam? = nil
local _att0: Attachment? = nil
local _att1: Attachment? = nil
local _highlight: Highlight? = nil
local _tapBillboard: BillboardGui? = nil
local _targetInst: Instance? = nil
local _tapShown = false

local function beamTemplate(): Beam?
    local root = Workspace:FindFirstChild(TEMPLATE_NAME)
    if not root then
        return nil
    end
    local beam = root:FindFirstChild("Beam")
    if beam and beam:IsA("Beam") then
        return beam
    end
    return nil
end

local function clearHighlight()
    if _highlight then
        _highlight:Destroy()
        _highlight = nil
    end
    if _targetInst then
        local old = _targetInst:FindFirstChild(HIGHLIGHT_NAME)
        if old then
            old:Destroy()
        end
    end
end

local function applyHighlight(target: Instance)
    clearHighlight()
    _targetInst = target
    local hl = Instance.new("Highlight")
    hl.Name = HIGHLIGHT_NAME
    hl.Adornee = if target:IsA("Model") or target:IsA("BasePart") then target else nil
    hl.FillColor = FILL
    hl.OutlineColor = OUTLINE
    hl.FillTransparency = 0.55
    hl.OutlineTransparency = 0
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Parent = target
    _highlight = hl
end

local function destroyTap()
    if _tapBillboard then
        _tapBillboard:Destroy()
        _tapBillboard = nil
    end
end

local function showTap(adornee: BasePart)
    if _tapBillboard and _tapBillboard.Parent then
        _tapBillboard.Adornee = adornee
        _tapBillboard.Enabled = true
        return
    end
    destroyTap()
    local bill = Instance.new("BillboardGui")
    bill.Name = TAP_BILLBOARD_NAME
    bill.Size = UDim2.fromOffset(120, 48)
    bill.StudsOffset = Vector3.new(0, 4, 0)
    bill.AlwaysOnTop = true
    bill.MaxDistance = 80
    bill.Adornee = adornee
    bill.Parent = adornee

    local label = Instance.new("TextLabel")
    label.Name = "Tap"
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = "Tap!"
    label.Font = Enum.Font.FredokaOne
    label.TextScaled = true
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.Parent = bill
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 2
    stroke.Color = Color3.fromRGB(0, 0, 0)
    stroke.Parent = label

    _tapBillboard = bill
end

local function ensureAttachments(hrp: BasePart): (Attachment, Attachment)
    local a0 = hrp:FindFirstChild(ATT0_NAME)
    if not (a0 and a0:IsA("Attachment")) then
        if a0 then
            a0:Destroy()
        end
        a0 = Instance.new("Attachment")
        a0.Name = ATT0_NAME
        a0.Parent = hrp
    end
    local a1 = _att1
    if not (a1 and a1.Parent) then
        a1 = Instance.new("Attachment")
        a1.Name = ATT1_NAME
        a1.Parent = hrp
    end
    _att0 = a0 :: Attachment
    _att1 = a1 :: Attachment
    return _att0, _att1
end

local function ensureBeam(hrp: BasePart): Beam?
    if _beam and _beam.Parent then
        return _beam
    end
    local template = beamTemplate()
    if not template then
        warn("[Tutorial] Workspace.Attachment.Beam missing")
        return nil
    end
    local a0, a1 = ensureAttachments(hrp)
    local beam = template:Clone()
    beam.Name = BEAM_NAME
    -- Swap vs template: texture/arrows flow toward the guide target.
    beam.Attachment0 = a1
    beam.Attachment1 = a0
    beam.Width0 = math.max(template.Width0, 1) * 2.75
    beam.Width1 = math.max(template.Width1, 1) * 2.75
    beam.TextureLength = math.max(template.TextureLength, 1) * 1.75
    beam.Parent = hrp
    _beam = beam
    return beam
end

local function attachTarget(att1: Attachment, target: Instance)
    local part: BasePart? = nil
    if target:IsA("BasePart") then
        part = target
    elseif target:IsA("Model") then
        if target.PrimaryPart then
            part = target.PrimaryPart
        else
            for _, d in target:GetDescendants() do
                if d:IsA("BasePart") then
                    part = d
                    break
                end
            end
        end
    end
    if not part then
        return
    end
    att1.Parent = part
    att1.Position = Vector3.zero
end

local function findCarriedEgg(character: Model): Instance?
    for _, child in character:GetChildren() do
        if
            child:GetAttribute("Carried") == true and (child:IsA("Model") or child:IsA("BasePart"))
        then
            return child
        end
    end
    return nil
end

local function hasBagEggTool(player: Player): boolean
    local function scan(parent: Instance?): boolean
        if not parent then
            return false
        end
        for _, child in parent:GetChildren() do
            if child:IsA("Tool") and child:GetAttribute("CollapseEgg") == true then
                return true
            end
        end
        return false
    end
    return scan(player.Character) or scan(player:FindFirstChildOfClass("Backpack"))
end

local function listLaneEggs(base: Instance): { Instance }
    local out: { Instance } = {}
    local zones = base:FindFirstChild("Zones")
    if not zones then
        return out
    end
    local eggsFolder = zones:FindFirstChild("Eggs")
    if not eggsFolder then
        return out
    end
    for _, child in eggsFolder:GetChildren() do
        if child:GetAttribute("Carried") == true then
            continue
        end
        if child:GetAttribute("Growing") == true or child:GetAttribute("Grown") == true then
            continue
        end
        if child:IsA("Model") or child:IsA("BasePart") then
            table.insert(out, child)
        end
    end
    return out
end

local function eggWorldPos(egg: Instance): Vector3
    if egg:IsA("Model") then
        return egg:GetPivot().Position
    end
    if egg:IsA("BasePart") then
        return egg.Position
    end
    return Vector3.zero
end

local function pickNearestEgg(origin: Vector3, eggs: { Instance }): Instance?
    local candidates = {}
    for i, egg in eggs do
        local p = eggWorldPos(egg)
        table.insert(candidates, { id = tostring(i), x = p.X, y = p.Y, z = p.Z })
    end
    local idx = TutorialGuideLogic.nearestIndex(origin.X, origin.Y, origin.Z, candidates)
    if not idx then
        return nil
    end
    return eggs[idx]
end

local function finish()
    if _completed then
        return
    end
    _completed = true
    _active = false
    Zap.CompleteTutorial.Fire({ _pad = 0 })
    clearHighlight()
    destroyTap()
    if _beam then
        _beam:Destroy()
        _beam = nil
    end
    if _att0 then
        _att0:Destroy()
        _att0 = nil
    end
    if _att1 then
        _att1:Destroy()
        _att1 = nil
    end
end

local function step()
    if not _active or _completed then
        return
    end
    local player = Players.LocalPlayer
    local character = player.Character
    if not character then
        return
    end
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not (hrp and hrp:IsA("BasePart")) then
        return
    end
    local beam = ensureBeam(hrp)
    if not beam or not _att0 or not _att1 then
        return
    end

    local carried = findCarriedEgg(character)
    local hasEgg = carried ~= nil or hasBagEggTool(player)
    local eggPlace = BaseLayout.getEggPlace(BaseLayout.getLocal())
    local wasPlacePhase = _phase == "place"

    -- Placed the egg (no longer holding) after Tap! → tutorial done.
    if wasPlacePhase and _tapShown and not hasEgg then
        finish()
        return
    end

    if hasEgg and eggPlace then
        _phase = "place"
        attachTarget(_att1, eggPlace)
        if _targetInst ~= eggPlace then
            applyHighlight(eggPlace)
        end
        -- Tap! for the whole safe zone (Base pad), until the egg is planted.
        if BaseLayout.isInSafeZone(player.UserId, hrp.Position) then
            showTap(eggPlace)
            _tapShown = true
        else
            destroyTap()
        end
        return
    end

    _phase = "egg"
    destroyTap()
    _tapShown = false
    local base = BaseLayout.getLocal()
    if not base then
        return
    end
    local eggs = listLaneEggs(base)
    local nearest = pickNearestEgg(hrp.Position, eggs)
    if not nearest then
        clearHighlight()
        return
    end
    attachTarget(_att1, nearest)
    if _targetInst ~= nearest then
        applyHighlight(nearest)
    end
end

--- Called from GameRoot on each HudSync (HudSync allows only one SetCallback).
function TutorialGuide.onHud(tutorialCompleted: boolean)
    if tutorialCompleted then
        if _active or not _completed then
            _completed = true
            _active = false
            clearHighlight()
            destroyTap()
            if _beam then
                _beam:Destroy()
                _beam = nil
            end
            if _att0 then
                _att0:Destroy()
                _att0 = nil
            end
            if _att1 then
                _att1:Destroy()
                _att1 = nil
            end
        end
        return
    end
    if not _completed then
        _active = true
    end
end

function TutorialGuide.start()
    if _trove then
        _trove:Destroy()
    end
    _trove = Trove.new()
    _active = false
    _completed = false
    _phase = "egg"
    _tapShown = false

    _trove:Connect(RunService.Heartbeat, function()
        step()
    end)
end

function TutorialGuide.stop()
    _active = false
    clearHighlight()
    destroyTap()
    if _beam then
        _beam:Destroy()
        _beam = nil
    end
    if _att0 then
        _att0:Destroy()
        _att0 = nil
    end
    if _att1 then
        _att1:Destroy()
        _att1 = nil
    end
    if _trove then
        _trove:Destroy()
        _trove = nil
    end
end

return TutorialGuide
