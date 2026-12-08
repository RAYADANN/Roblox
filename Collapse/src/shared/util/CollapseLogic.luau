--!strict
-- Pure collapse scheduling. No Studio services.

local CollapseLogic = {}

export type CollapseKind = "Floor" | "Walls" | "Env" | "Egg"

export type CollapseTarget = {
    parts: { BasePart },
    position: Vector3,
    zoneIndex: number,
    kind: CollapseKind,
}

export type FallScheduleEntry = {
    target: CollapseTarget,
    delay: number,
    warnAt: number,
    isHazard: boolean?,
}

export type PathHazardConfig = {
    chance: number,
    minAlong: number,
    delayScaleMin: number,
    delayScaleMax: number,
    minGap: number,
    maxCount: number,
}

function CollapseLogic.cascadeZoneIndices(stolenZoneIndex: number): { number }
    local order: { number } = {}
    for i = stolenZoneIndex, 1, -1 do
        table.insert(order, i)
    end
    return order
end

function CollapseLogic.frontSpeed(baseFrontSpeed: number, collapseSpeed: number): number
    return math.max(baseFrontSpeed * math.max(collapseSpeed, 0.05), 0.05)
end

local function zoneIndexFromInstance(inst: Instance): number
    local current: Instance? = inst
    while current do
        if current:IsA("Folder") and string.match(current.Name, "^Zone%d+$") then
            local attr = current:GetAttribute("ZoneIndex")
            if typeof(attr) == "number" then
                return attr
            end
            return tonumber(string.match(current.Name, "%d+")) or 1
        end
        current = current.Parent
    end
    return 1
end

local function collectBaseParts(root: Instance): { BasePart }
    local parts: { BasePart } = {}
    if root:IsA("BasePart") then
        table.insert(parts, root)
        return parts
    end
    for _, d in root:GetDescendants() do
        if d:IsA("BasePart") then
            table.insert(parts, d)
        end
    end
    return parts
end

local function targetFromParts(
    parts: { BasePart },
    position: Vector3,
    zoneIndex: number,
    kind: CollapseKind
): CollapseTarget?
    if #parts == 0 then
        return nil
    end
    return {
        parts = parts,
        position = position,
        zoneIndex = zoneIndex,
        kind = kind,
    }
end

function CollapseLogic.collectZoneTargets(zone: Instance): { CollapseTarget }
    local targets: { CollapseTarget } = {}
    local zoneIndex = zoneIndexFromInstance(zone)

    for _, folderName in { "Floor", "Walls" } do
        local folder = zone:FindFirstChild(folderName)
        if folder then
            local kind = folderName :: CollapseKind
            for _, child in folder:GetChildren() do
                if child:IsA("BasePart") then
                    local t = targetFromParts({ child }, child.Position, zoneIndex, kind)
                    if t then
                        table.insert(targets, t)
                    end
                end
            end
        end
    end

    local env = zone:FindFirstChild("Env")
    if env then
        for _, child in env:GetChildren() do
            if child:IsA("Model") then
                local parts = collectBaseParts(child)
                local t = targetFromParts(parts, child:GetPivot().Position, zoneIndex, "Env")
                if t then
                    table.insert(targets, t)
                end
            elseif child:IsA("BasePart") then
                local t = targetFromParts({ child }, child.Position, zoneIndex, "Env")
                if t then
                    table.insert(targets, t)
                end
            elseif child:IsA("Folder") then
                for _, nested in child:GetChildren() do
                    if nested:IsA("Model") then
                        local parts = collectBaseParts(nested)
                        local t =
                            targetFromParts(parts, nested:GetPivot().Position, zoneIndex, "Env")
                        if t then
                            table.insert(targets, t)
                        end
                    elseif nested:IsA("BasePart") then
                        local t = targetFromParts({ nested }, nested.Position, zoneIndex, "Env")
                        if t then
                            table.insert(targets, t)
                        end
                    end
                end
            end
        end
    end

    local eggSpawn = zone:FindFirstChild("EggSpawn")
    if eggSpawn and eggSpawn:IsA("BasePart") then
        local t = targetFromParts({ eggSpawn }, eggSpawn.Position, zoneIndex, "Egg")
        if t then
            table.insert(targets, t)
        end
    end

    return targets
end

function CollapseLogic.collectEggTarget(zoneIndex: number, eggsFolder: Instance?): CollapseTarget?
    local targets = CollapseLogic.collectEggTargets(zoneIndex, eggsFolder)
    return targets[1]
end

function CollapseLogic.collectEggTargets(
    zoneIndex: number,
    eggsFolder: Instance?
): { CollapseTarget }
    local out: { CollapseTarget } = {}
    if not eggsFolder then
        return out
    end
    for _, child in eggsFolder:GetChildren() do
        local attrZi = child:GetAttribute("ZoneIndex")
        if attrZi ~= zoneIndex then
            continue
        end
        if child:IsA("Model") then
            local parts = collectBaseParts(child)
            local t = targetFromParts(parts, child:GetPivot().Position, zoneIndex, "Egg")
            if t then
                table.insert(out, t)
            end
        elseif child:IsA("BasePart") then
            local t = targetFromParts({ child }, child.Position, zoneIndex, "Egg")
            if t then
                table.insert(out, t)
            end
        end
    end
    return out
end

function CollapseLogic.buildFallSchedule(
    targets: { CollapseTarget },
    eggX: number,
    centerZ: number,
    baseFrontSpeed: number,
    collapseSpeed: number,
    fallJitter: number,
    lateralJitterScale: number,
    widthStagger: number,
    warnLead: number,
    rng: () -> number
): ({ FallScheduleEntry }, number)
    local speed = CollapseLogic.frontSpeed(baseFrontSpeed, collapseSpeed)
    local schedule: { FallScheduleEntry } = {}
    local maxDelay = 0

    for _, target in targets do
        local along = eggX - target.position.X
        if along < 0 then
            along = 0
        end
        local lateral = math.abs(target.position.Z - centerZ) * lateralJitterScale
        local jitter = (rng() - 0.5) * 2 * fallJitter
        -- Random stagger across the corridor so tiles drip instead of whole rows.
        local stagger = if widthStagger > 0 then rng() * widthStagger else 0
        local delay = along / speed + lateral + jitter + stagger
        if delay < 0 then
            delay = 0
        end
        local warnAt = delay - warnLead
        if warnAt < 0 then
            warnAt = 0
        end
        table.insert(schedule, {
            target = target,
            delay = delay,
            warnAt = warnAt,
            isHazard = false,
        })
        if delay > maxDelay then
            maxDelay = delay
        end
    end

    table.sort(schedule, function(a, b)
        return a.delay < b.delay
    end)

    return schedule, maxDelay
end

local function refreshWarnAt(entry: FallScheduleEntry, warnLead: number)
    local warnAt = entry.delay - warnLead
    if warnAt < 0 then
        warnAt = 0
    end
    entry.warnAt = warnAt
end

local function recomputeMaxDelay(schedule: { FallScheduleEntry }): number
    local maxDelay = 0
    for _, entry in schedule do
        if entry.delay > maxDelay then
            maxDelay = entry.delay
        end
    end
    table.sort(schedule, function(a, b)
        return a.delay < b.delay
    end)
    return maxDelay
end

--[[
	Delay floor near the egg so the thief can start running, but keep them
	in the chase — the world behind the player still collapses.
]]
function CollapseLogic.applySafeStartDelay(
    schedule: { FallScheduleEntry },
    eggX: number,
    safeAlong: number,
    safeStartDelay: number,
    warnLead: number
): number
    for _, entry in schedule do
        if entry.target.kind == "Floor" then
            local along = eggX - entry.target.position.X
            if along < 0 then
                along = 0
            end
            if along < safeAlong then
                if entry.delay < safeStartDelay then
                    entry.delay = safeStartDelay
                end
                refreshWarnAt(entry, warnLead)
            end
        end
    end
    return recomputeMaxDelay(schedule)
end

--[[
	Pull some floor tiles forward as spaced single hazards (no clusters).
	Never schedule a hazard later than its normal chase time — otherwise
	far "first lines" of zones get stuck at the end of a huge minGap queue.
]]
function CollapseLogic.applyPathHazards(
    schedule: { FallScheduleEntry },
    eggX: number,
    hazard: PathHazardConfig,
    warnLead: number,
    rng: () -> number
): number
    local floorEntries: { FallScheduleEntry } = {}
    for _, entry in schedule do
        if entry.target.kind == "Floor" then
            local along = eggX - entry.target.position.X
            if along >= hazard.minAlong then
                table.insert(floorEntries, entry)
            end
        end
    end

    local candidates: { FallScheduleEntry } = {}
    for _, entry in floorEntries do
        if rng() <= hazard.chance then
            table.insert(candidates, entry)
        end
    end

    -- Shuffle + cap so density stays high without a 30s drip queue.
    for i = #candidates, 2, -1 do
        local j = math.floor(rng() * i) + 1
        candidates[i], candidates[j] = candidates[j], candidates[i]
    end
    local maxCount = hazard.maxCount
    if maxCount > 0 and #candidates > maxCount then
        local trimmed: { FallScheduleEntry } = {}
        for i = 1, maxCount do
            table.insert(trimmed, candidates[i])
        end
        candidates = trimmed
    end

    type Seed = { entry: FallScheduleEntry, chaseDelay: number, early: number }
    local seeds: { Seed } = {}
    for _, entry in candidates do
        local chaseDelay = entry.delay
        local scale = hazard.delayScaleMin + rng() * (hazard.delayScaleMax - hazard.delayScaleMin)
        local early = chaseDelay * scale
        if early < 0.05 then
            early = 0.05
        end
        -- Never later than the chase front would destroy this tile anyway.
        if early > chaseDelay then
            early = chaseDelay
        end
        table.insert(seeds, {
            entry = entry,
            chaseDelay = chaseDelay,
            early = early,
        })
    end

    table.sort(seeds, function(a, b)
        return a.early < b.early
    end)

    local lastDelay = -math.huge
    local minGap = math.max(hazard.minGap, 0)
    for _, seed in seeds do
        local delay = seed.early
        if delay < lastDelay + minGap then
            delay = lastDelay + minGap
        end
        if delay > seed.chaseDelay then
            delay = seed.chaseDelay
        end
        seed.entry.delay = delay
        seed.entry.isHazard = true
        refreshWarnAt(seed.entry, warnLead)
        lastDelay = delay
    end

    return recomputeMaxDelay(schedule)
end

export type RestoreSortPiece = {
    zoneIndex: number,
    x: number,
    y: number,
    z: number,
}

--[[
	Puzzle rebuild: random piece order with fixed stagger between drops.
	Pass rng for deterministic tests.
]]
function CollapseLogic.buildRestoreSchedule(
    pieces: { RestoreSortPiece },
    stagger: number,
    rng: () -> number
): ({ number }, number)
    local n = #pieces
    local delays: { number } = table.create(n, 0)
    if n == 0 then
        return delays, 0
    end

    local order: { number } = table.create(n)
    for i = 1, n do
        order[i] = i
    end
    for i = n, 2, -1 do
        local j = math.floor(rng() * i) + 1
        order[i], order[j] = order[j], order[i]
    end

    local t = 0
    local step = math.max(stagger, 0)
    for _, idx in order do
        delays[idx] = t
        t += step
    end

    local maxDelay = 0
    for _, d in delays do
        if d > maxDelay then
            maxDelay = d
        end
    end
    return delays, maxDelay
end

return CollapseLogic
