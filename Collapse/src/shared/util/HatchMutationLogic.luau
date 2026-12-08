--!strict
-- Pure mutation helpers (roll + model name + income). No Studio services.

local HatchMutationDatabase
if script and script.Parent then
    HatchMutationDatabase = require(script.Parent.Parent.data.HatchMutationDatabase)
else
    HatchMutationDatabase = require("../data/HatchMutationDatabase")
end

local MutationLogic = {}

export type MutationDef = {
    id: string,
    folder: string,
    namePrefix: string,
    weight: number,
    incomeMult: number?,
}

function MutationLogic.modelName(baseHeroName: string, def: MutationDef): string
    if def.namePrefix == "" then
        return baseHeroName
    end
    return def.namePrefix .. baseHeroName
end

function MutationLogic.totalWeight(mutations: { [string]: MutationDef }): number
    local sum = 0
    for _, def in mutations do
        sum += math.max(def.weight, 0)
    end
    return sum
end

--[[
	Weighted pick. `rng` → [0, 1). Falls back to Normal if weights are empty.
]]
function MutationLogic.roll(
    mutations: { [string]: MutationDef },
    order: { string },
    rng: () -> number
): string
    local total = MutationLogic.totalWeight(mutations)
    if total <= 0 then
        return "Normal"
    end
    local ticket = rng() * total
    local acc = 0
    for _, id in order do
        local def = mutations[id]
        if def then
            acc += math.max(def.weight, 0)
            if ticket < acc then
                return def.id
            end
        end
    end
    for i = #order, 1, -1 do
        if mutations[order[i]] then
            return order[i]
        end
    end
    return "Normal"
end

function MutationLogic.incomeMult(hatchMutationId: string): number
    local def = HatchMutationDatabase.Mutations[hatchMutationId]
    if def and typeof(def.incomeMult) == "number" and def.incomeMult > 0 then
        return def.incomeMult
    end
    return 1
end

--- Coins/sec for a hatched hero (pen).
function MutationLogic.incomePerSec(baseIncomePerSec: number, hatchMutationId: string): number
    local base = math.max(baseIncomePerSec, 0)
    if base <= 0 then
        return 0
    end
    return math.max(0, math.floor(base * MutationLogic.incomeMult(hatchMutationId) + 0.5))
end

-- Legacy map for AnimeTycoon ContainerLogic paths (stand shine ids).
local INCOME_IDS: { [string]: string } = {
    Gold = "golden",
    Golden = "golden",
    Diamond = "diamond",
    Galaxy = "galaxy",
    Rainbow = "prismatic",
    Prismatic = "prismatic",
    Secret = "secret",
    Lava = "lava",
    Hacker = "hacker",
}

--- Ids for ContainerLogic.income* (nil = no mutation mult). Prefer incomePerSec for Collapse.
function MutationLogic.incomeMutationIds(hatchMutationId: string): { string }?
    if hatchMutationId == "" or hatchMutationId == "Normal" then
        return nil
    end
    local mapped = INCOME_IDS[hatchMutationId] or string.lower(hatchMutationId)
    return { mapped }
end

return MutationLogic
