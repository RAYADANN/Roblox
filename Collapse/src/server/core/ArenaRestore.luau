--!strict
-- Puzzle-style rebuild for collapsed zones only.
-- Pieces rise from below and stay fully invisible until near their final pose.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] ReplicatedStorage.Packages missing — wally install + reconnect Rojo")
local Promise = require(Packages.Promise)

local CollapseConfig = require(ReplicatedStorage.shared.data.CollapseConfig)
local CollapseLogic = require(ReplicatedStorage.shared.util.CollapseLogic)
local HighlightBudget = require(script.Parent.HighlightBudget)

local ArenaRestore = {}

local ORIG_TRANSPARENCY_ATTR = "RestoreOrigTransparency"
local ORIG_CAN_COLLIDE_ATTR = "RestoreOrigCanCollide"

export type PieceLandedFn = (position: Vector3, zoneIndex: number) -> ()

local function hidePart(part: BasePart)
    if part:GetAttribute(ORIG_TRANSPARENCY_ATTR) == nil then
        part:SetAttribute(ORIG_TRANSPARENCY_ATTR, part.Transparency)
    end
    if part:GetAttribute(ORIG_CAN_COLLIDE_ATTR) == nil then
        part:SetAttribute(ORIG_CAN_COLLIDE_ATTR, part.CanCollide)
    end
    part.Transparency = 1
    part.LocalTransparencyModifier = 1
    part.CanCollide = false
    part.CanTouch = false
    part.Anchored = true
end

local function showPart(part: BasePart)
    local orig = part:GetAttribute(ORIG_TRANSPARENCY_ATTR)
    if typeof(orig) == "number" then
        part.Transparency = orig
    else
        part.Transparency = 0
    end
    local canCollide = part:GetAttribute(ORIG_CAN_COLLIDE_ATTR)
    if typeof(canCollide) == "boolean" then
        part.CanCollide = canCollide
    end
    part:SetAttribute(ORIG_TRANSPARENCY_ATTR, nil)
    part:SetAttribute(ORIG_CAN_COLLIDE_ATTR, nil)
    part.LocalTransparencyModifier = 0
end

local function setFxEnabled(root: Instance, enabled: boolean)
    for _, d in root:GetDescendants() do
        if
            d:IsA("ParticleEmitter")
            or d:IsA("Trail")
            or d:IsA("Beam")
            or d:IsA("Fire")
            or d:IsA("Smoke")
            or d:IsA("Sparkles")
        then
            d.Enabled = enabled
        end
    end
end

local function zoneIndexOf(zone: Folder): number
    local attr = zone:GetAttribute("ZoneIndex")
    if typeof(attr) == "number" then
        return attr
    end
    return tonumber(string.match(zone.Name, "%d+")) or 1
end

--[[
	Every BasePart in the zone becomes a restore piece (Models stay glued via
	shared delay when we group by Model).
]]
local function collectAllZonePieces(zone: Folder): { CollapseLogic.CollapseTarget }
    local zoneIndex = zoneIndexOf(zone)
    local used: { [BasePart]: boolean } = {}
    local targets: { CollapseLogic.CollapseTarget } = {}

    local models: { Model } = {}
    for _, d in zone:GetDescendants() do
        if d:IsA("Model") then
            table.insert(models, d)
        end
    end
    table.sort(models, function(a, b)
        return #a:GetDescendants() < #b:GetDescendants()
    end)

    for _, model in models do
        local parts: { BasePart } = {}
        for _, p in model:GetDescendants() do
            if p:IsA("BasePart") and not used[p] then
                used[p] = true
                table.insert(parts, p)
            end
        end
        if #parts > 0 then
            table.insert(targets, {
                parts = parts,
                position = model:GetPivot().Position,
                zoneIndex = zoneIndex,
                kind = "Env",
            })
        end
    end

    for _, d in zone:GetDescendants() do
        if d:IsA("BasePart") and not used[d] then
            used[d] = true
            table.insert(targets, {
                parts = { d },
                position = d.Position,
                zoneIndex = zoneIndex,
                kind = "Floor",
            })
        end
    end

    return targets
end

local function revealStragglers(zonesFolder: Folder, zoneIndices: { number })
    for _, zoneIndex in zoneIndices do
        local zone = zonesFolder:FindFirstChild("Zone" .. zoneIndex)
        if zone then
            setFxEnabled(zone, true)
            for _, d in zone:GetDescendants() do
                if d:IsA("BasePart") and d:GetAttribute(ORIG_TRANSPARENCY_ATTR) ~= nil then
                    showPart(d)
                end
            end
        end
    end
end

local function clearBrainrotsForZone(zoneIndex: number)
    local brainrots = workspace:FindFirstChild("Brainrots")
    if not brainrots then
        return
    end
    local folder = brainrots:FindFirstChild("Zone" .. zoneIndex)
    if folder then
        folder:Destroy()
    end
end

local function destroyZoneArtifacts(zonesFolder: Folder, zoneIndex: number)
    local old = zonesFolder:FindFirstChild("Zone" .. zoneIndex)
    if old then
        old:Destroy()
    end
    local eggs = zonesFolder:FindFirstChild("Eggs")
    if eggs then
        for _, egg in eggs:GetChildren() do
            if egg:GetAttribute("ZoneIndex") == zoneIndex then
                egg:Destroy()
            end
        end
    end
    clearBrainrotsForZone(zoneIndex)
end

local function buryTarget(target: CollapseLogic.CollapseTarget, depth: number): { CFrame }
    local finals: { CFrame } = {}
    local down = Vector3.new(0, -depth, 0)
    for i, part in target.parts do
        finals[i] = part.CFrame
        hidePart(part)
        part.CFrame = finals[i] + down
    end
    return finals
end

local function highlightHost(parts: { BasePart }): Instance?
    if #parts == 0 then
        return nil
    end
    local first = parts[1]
    if not first.Parent then
        return nil
    end
    local model = first:FindFirstAncestorOfClass("Model")
    if model then
        local allInModel = true
        for _, part in parts do
            if not part:IsDescendantOf(model) then
                allInModel = false
                break
            end
        end
        if allInModel then
            return model
        end
    end
    return first
end

export type PlayOptions = {
    useHighlights: boolean?,
    scrubHighlights: boolean?,
    --- false = snap geometry in place (no tweens / highlights). For spare lanes.
    animated: boolean?,
    --- Extra multiplier on RestoreStagger (multi-lane).
    staggerScale: number?,
    --- Cap simultaneous piece tweens; nil = CollapseConfig default.
    maxConcurrent: number?,
}

local _tweenSlots = 0

local function acquireTweenSlot(maxConcurrent: number): any
    return Promise.new(function(resolve)
        task.spawn(function()
            while _tweenSlots >= maxConcurrent do
                task.wait(0.03)
            end
            _tweenSlots += 1
            resolve()
        end)
    end)
end

local function releaseTweenSlot()
    _tweenSlots = math.max(0, _tweenSlots - 1)
end

local function tweenTargetUp(
    target: CollapseLogic.CollapseTarget,
    finals: { CFrame },
    duration: number,
    revealAt: number,
    onPieceLanded: PieceLandedFn?,
    useHighlights: boolean
): any
    local host = highlightHost(target.parts)
    local highlight: Instance? = nil
    if useHighlights and host then
        highlight = HighlightBudget.acquire(host, HighlightBudget.restoreName(), target.kind)
    end

    local tweens: { Tween } = {}
    local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    for i, part in target.parts do
        if part.Parent then
            local tween = TweenService:Create(part, info, { CFrame = finals[i] })
            table.insert(tweens, tween)
            tween:Play()
        end
    end

    local revealDelay = duration * math.clamp(revealAt, 0, 1)
    task.delay(revealDelay, function()
        for _, part in target.parts do
            if part.Parent then
                showPart(part)
                -- Particles/beams re-enabled once per zone in revealStragglers (not per part).
            end
        end
    end)

    local function finish()
        for _, part in target.parts do
            if part.Parent then
                showPart(part)
            end
        end
        if onPieceLanded then
            local landPos = if #finals > 0 then finals[1].Position else target.position
            onPieceLanded(landPos, target.zoneIndex)
        end
        local hold = CollapseConfig.RestoreHighlightHold
        local held = highlight
        local function clearHighlight()
            HighlightBudget.release(held)
        end
        if held then
            if hold > 0 then
                task.delay(hold, clearHighlight)
            else
                clearHighlight()
            end
        end
    end

    return Promise.new(function(resolve)
        if #tweens == 0 then
            finish()
            resolve()
            return
        end
        local remaining = #tweens
        for _, tween in tweens do
            tween.Completed:Once(function()
                remaining -= 1
                if remaining <= 0 then
                    finish()
                    resolve()
                end
            end)
        end
    end)
end

--[[
	Replace only the given zones inside the live Zones folder.
	Clears zone + eggs + brainrots immediately, then rises every piece back in.
]]
function ArenaRestore.play(
    template: Folder,
    zonesFolder: Folder,
    zoneIndices: { number },
    onPieceLanded: PieceLandedFn?,
    options: PlayOptions?
): any
    local useHighlights = if options and options.useHighlights == false then false else true
    local scrub = if options and options.scrubHighlights == false then false else true
    local animated = if options and options.animated == false then false else true
    local staggerScale = if options and typeof(options.staggerScale) == "number"
        then math.max(0.25, options.staggerScale :: number)
        else 1
    local maxConcurrent = if options and typeof(options.maxConcurrent) == "number"
        then math.max(8, math.floor(options.maxConcurrent :: number))
        else CollapseConfig.RestoreMaxConcurrentTweens
    if scrub then
        HighlightBudget.scrubAll()
    end

    local ordered = table.clone(zoneIndices)
    table.sort(ordered, function(a, b)
        return a < b
    end)

    local targets: { CollapseLogic.CollapseTarget } = {}
    for _, zoneIndex in ordered do
        destroyZoneArtifacts(zonesFolder, zoneIndex)
        local tmpl = template:FindFirstChild("Zone" .. zoneIndex)
        if tmpl and tmpl:IsA("Folder") then
            local clone = tmpl:Clone()
            setFxEnabled(clone, false)
            clone.Parent = zonesFolder
            local zoneTargets = collectAllZonePieces(clone)
            table.move(zoneTargets, 1, #zoneTargets, #targets + 1, targets)
        end
    end

    if #targets == 0 then
        revealStragglers(zonesFolder, ordered)
        return Promise.resolve(zonesFolder)
    end

    -- Spare / debug lanes: clone is already at rest — skip bury/tween storm.
    if not animated then
        for _, zoneIndex in ordered do
            local zone = zonesFolder:FindFirstChild("Zone" .. zoneIndex)
            if zone then
                setFxEnabled(zone, true)
            end
        end
        revealStragglers(zonesFolder, ordered)
        return Promise.resolve(zonesFolder)
    end

    local sortPieces: { CollapseLogic.RestoreSortPiece } = {}
    for _, target in targets do
        local p = target.position
        table.insert(sortPieces, {
            zoneIndex = target.zoneIndex,
            x = p.X,
            y = p.Y,
            z = p.Z,
        })
    end

    local stagger = CollapseConfig.RestoreStagger * staggerScale
    local delays = CollapseLogic.buildRestoreSchedule(sortPieces, stagger, math.random)

    local depth = CollapseConfig.RestoreRiseDepth
    local duration = CollapseConfig.RestorePieceDuration
    local revealAt = CollapseConfig.RestoreRevealAt
    local finalsByIndex: { { CFrame } } = {}
    for i, target in targets do
        finalsByIndex[i] = buryTarget(target, depth)
    end

    local pending: { any } = {}
    for i, target in targets do
        local delay = delays[i] or 0
        local finals = finalsByIndex[i]
        table.insert(
            pending,
            Promise.delay(delay)
                :andThen(function()
                    return acquireTweenSlot(maxConcurrent)
                end)
                :andThen(function()
                    return tweenTargetUp(
                        target,
                        finals,
                        duration,
                        revealAt,
                        onPieceLanded,
                        useHighlights
                    ):andThen(function()
                        releaseTweenSlot()
                    end, function(err)
                        releaseTweenSlot()
                        return Promise.reject(err)
                    end)
                end)
        )
    end

    return Promise.all(pending):andThen(function()
        revealStragglers(zonesFolder, ordered)
        return zonesFolder
    end)
end

return ArenaRestore
