--!strict
-- Collapse telegraph visuals.
-- Env models → Highlight (reads well on dense meshes).
-- Floor / Walls / Egg → SelectionBox (no ~31 Highlight cap).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CollapseConfig = require(ReplicatedStorage.shared.data.CollapseConfig)
local CollapseLogic = require(ReplicatedStorage.shared.util.CollapseLogic)

local HighlightBudget = {}

local POOL_NAME = "_CollapseHighlightPool"
local WARN_NAME = "CollapseWarnBox"
local RESTORE_NAME = "CollapseRestoreBox"
local WARN_HL_NAME = "CollapseWarnHighlight"
local RESTORE_HL_NAME = "CollapseRestoreHighlight"

local _poolFolder: Folder? = nil

local function ensurePool(): Folder
    local existing = workspace:FindFirstChild(POOL_NAME)
    if existing and existing:IsA("Folder") then
        _poolFolder = existing
        return existing
    end
    local folder = Instance.new("Folder")
    folder.Name = POOL_NAME
    folder.Parent = workspace
    _poolFolder = folder
    return folder
end

function HighlightBudget.release(visual: Instance?)
    if visual and visual.Parent then
        visual:Destroy()
    end
end

function HighlightBudget.scrubAll()
    -- Pool only — never walk Workspace:GetDescendants (huge hitch on 4-lane maps).
    local pool = workspace:FindFirstChild(POOL_NAME)
    if pool then
        pool:ClearAllChildren()
    end
    _poolFolder = if pool and pool:IsA("Folder") then pool else nil
end

local function acquireHighlight(adornee: Instance, name: string): Highlight?
    if not adornee:IsA("PVInstance") then
        return nil
    end
    local hl = Instance.new("Highlight")
    hl.Name = name
    hl.Adornee = adornee
    hl.FillColor = CollapseConfig.WarnColor
    hl.OutlineColor = CollapseConfig.WarnOutlineColor
    hl.FillTransparency = CollapseConfig.WarnFillTransparency
    hl.OutlineTransparency = CollapseConfig.WarnOutlineTransparency
    hl.DepthMode = Enum.HighlightDepthMode.Occluded
    hl.Parent = ensurePool()
    return hl
end

local function acquireSelectionBox(adornee: Instance, name: string): SelectionBox?
    if not adornee:IsA("PVInstance") then
        return nil
    end
    local fill = CollapseConfig.WarnColor
    local box = Instance.new("SelectionBox")
    box.Name = name
    box.Adornee = adornee
    box.Color3 = fill
    box.LineThickness = 0.06
    box.SurfaceColor3 = fill
    box.SurfaceTransparency = CollapseConfig.WarnFillTransparency
    box.Parent = ensurePool()
    return box
end

function HighlightBudget.acquire(
    adornee: Instance,
    name: string,
    kind: CollapseLogic.CollapseKind?
): Instance?
    if kind == "Env" then
        local hlName = if name == RESTORE_NAME then RESTORE_HL_NAME else WARN_HL_NAME
        return acquireHighlight(adornee, hlName)
    end
    return acquireSelectionBox(adornee, name)
end

function HighlightBudget.warnName(): string
    return WARN_NAME
end

function HighlightBudget.restoreName(): string
    return RESTORE_NAME
end

return HighlightBudget
