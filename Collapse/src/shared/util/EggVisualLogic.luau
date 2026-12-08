--!strict
-- Zone → authored egg mesh templates under GameAssets.Eggs/<zone>/<Look>.
-- Pure numbers only — CFrame assembly stays on server (Lune CI).

local EggVisualLogic = {}

export type RestPose = {
    rx: number,
    ry: number,
    rz: number,
}

-- Folder names under GameAssets.Eggs/<zoneIndex>/
EggVisualLogic.LOOK_ORDER = { "Base", "Soft", "Deep", "Warm", "Cool" }

function EggVisualLogic.templateName(zoneIndex: number): string
    return "Egg" .. math.clamp(math.floor(zoneIndex), 1, 5)
end

function EggVisualLogic.zoneFolderName(zoneIndex: number): string
    return tostring(math.clamp(math.floor(zoneIndex), 1, 5))
end

function EggVisualLogic.restPose(rx: number, ry: number, rz: number): RestPose
    return { rx = rx, ry = ry, rz = rz }
end

--- Shuffle-pick up to `count` look names from LOOK_ORDER (unique when pool allows).
function EggVisualLogic.pickLooks(count: number, rng: () -> number): { string }
    local pool = table.clone(EggVisualLogic.LOOK_ORDER)
    local n = #pool
    for i = n, 2, -1 do
        local j = math.clamp(math.floor(rng() * i) + 1, 1, i)
        pool[i], pool[j] = pool[j], pool[i]
    end
    local take = math.clamp(math.floor(count), 0, n)
    local out: { string } = {}
    for i = 1, take do
        out[i] = pool[i]
    end
    return out
end

--- Single random look (with replacement).
function EggVisualLogic.pickLook(rng: () -> number): string
    local order = EggVisualLogic.LOOK_ORDER
    local i = math.clamp(math.floor(rng() * #order) + 1, 1, #order)
    return order[i]
end

return EggVisualLogic
