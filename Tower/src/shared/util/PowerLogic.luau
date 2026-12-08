--!strict
-- Pure: floor requirement, fighter power, team power, win chance colour (GDD 3, 5.2, 5.3, 6.2).

local BalanceConfig, FighterDatabase
if script and script.Parent then
    BalanceConfig = require(script.Parent.Parent.data.BalanceConfig)
    FighterDatabase = require(script.Parent.Parent.data.FighterDatabase)
else
    BalanceConfig = require("../data/BalanceConfig")
    FighterDatabase = require("../data/FighterDatabase")
end

type MutationId = BalanceConfig.MutationId

export type OwnedFighter = {
    uid: number,
    fighterId: string,
    floor: number,
    mutation: MutationId,
    starter: boolean?,
}

export type Chance = "green" | "yellow" | "red"

local PowerLogic = {}

function PowerLogic.isBossFloor(floor: number): boolean
    return floor > 0 and floor % BalanceConfig.BOSS_EVERY == 0
end

function PowerLogic.floorRequirement(floor: number): number
    local base: number
    local early = BalanceConfig.EARLY_FLOOR_REQ
    if floor <= #early then
        base = early[math.max(floor, 1)]
    else
        base = BalanceConfig.FLOOR_REQ_BASE * BalanceConfig.FLOOR_REQ_GROWTH ^ (floor - #early)
    end
    if PowerLogic.isBossFloor(floor) then
        base *= BalanceConfig.BOSS_REQ_MULT
    end
    return base * BalanceConfig.POWER_SCALE
end

function PowerLogic.fighterPower(
    fighterId: string,
    floor: number,
    mutation: MutationId,
    starter: boolean?
): number
    local def = FighterDatabase.get(fighterId)
    if def == nil then
        return 0
    end
    local mutationMult = BalanceConfig.MUTATIONS[mutation].mult
    if starter then
        return BalanceConfig.STARTER_POWER * mutationMult * BalanceConfig.POWER_SCALE
    end
    local power = BalanceConfig.FIGHTER_BASE_POWER
        * BalanceConfig.FIGHTER_GROWTH ^ (floor - 1)
        * BalanceConfig.RARITY_MULT[def.rarity]
        * mutationMult
    if PowerLogic.isBossFloor(floor) then
        power *= BalanceConfig.BOSS_FIGHTER_MULT
    end
    return power * BalanceConfig.POWER_SCALE
end

function PowerLogic.ownedPower(f: OwnedFighter): number
    return PowerLogic.fighterPower(f.fighterId, f.floor, f.mutation, f.starter)
end

function PowerLogic.trainingMultiplier(level: number): number
    return BalanceConfig.TRAIN_MULT ^ level
end

function PowerLogic.teamSlots(highestFloor: number): number
    local slots = BalanceConfig.TEAM_SLOTS_BASE
    for _, f in BalanceConfig.TEAM_SLOT_FLOORS do
        if highestFloor >= f then
            slots += 1
        end
    end
    return slots
end

--- Best Team: the strongest fighters, up to the slot count. Ties keep the older uid first.
function PowerLogic.bestTeam(fighters: { OwnedFighter }, slots: number): { OwnedFighter }
    local sorted = table.clone(fighters)
    table.sort(sorted, function(a, b)
        local pa, pb = PowerLogic.ownedPower(a), PowerLogic.ownedPower(b)
        if pa == pb then
            return a.uid < b.uid
        end
        return pa > pb
    end)
    local out = {}
    for i = 1, math.min(slots, #sorted) do
        out[i] = sorted[i]
    end
    return out
end

function PowerLogic.teamPower(team: { OwnedFighter }, trainingLevel: number, boost: number?): number
    local sum = 0
    for _, f in team do
        sum += PowerLogic.ownedPower(f)
    end
    return sum * PowerLogic.trainingMultiplier(trainingLevel) * (boost or 1)
end

function PowerLogic.chance(teamPower: number, requirement: number): Chance
    if teamPower >= requirement then
        return "green"
    elseif teamPower * (1 + BalanceConfig.TIMING_BONUS_MAX) >= requirement then
        return "yellow"
    end
    return "red"
end

return PowerLogic
