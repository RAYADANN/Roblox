--!strict
-- Pure: recruit roll by floor table, fighter pick within the world, mutation roll (GDD 6.2, 6.3).
-- `rand` returns a number in [0, 1); the server passes Random:NextNumber, tests pass a fixed sequence.

local BalanceConfig, FighterDatabase, FloorDatabase
if script and script.Parent then
    BalanceConfig = require(script.Parent.Parent.data.BalanceConfig)
    FighterDatabase = require(script.Parent.Parent.data.FighterDatabase)
    FloorDatabase = require(script.Parent.Parent.data.FloorDatabase)
else
    BalanceConfig = require("../data/BalanceConfig")
    FighterDatabase = require("../data/FighterDatabase")
    FloorDatabase = require("../data/FloorDatabase")
end

type RarityId = BalanceConfig.RarityId
type MutationId = BalanceConfig.MutationId

export type Rand = () -> number

export type Recruit = {
    fighterId: string,
    rarity: RarityId,
    mutation: MutationId,
    floor: number,
}

local RecruitLogic = {}

function RecruitLogic.tableKey(floor: number): string?
    local world = FloorDatabase.worldOf(floor)
    if world == nil then
        return nil
    end
    local pos = floor - world.firstFloor + 1
    if floor == world.lastFloor then
        return "boss"
    elseif pos <= 3 then
        return "early"
    elseif pos <= 6 then
        return "mid"
    end
    return "late"
end

--- Rarity table for a floor; `luck` multiplies every non-Common chance, Common absorbs the rest.
function RecruitLogic.rarityTable(floor: number, luck: number?): { [RarityId]: number }?
    local key = RecruitLogic.tableKey(floor)
    if key == nil then
        return nil
    end
    local base = BalanceConfig.RECRUIT_TABLES[key]
    local mult = luck or 1
    local out: { [RarityId]: number } = {}
    local rest = 1
    for _, rarity in BalanceConfig.RARITY_ORDER do
        if rarity ~= "common" then
            out[rarity] = math.min(base[rarity] * mult, rest)
            rest -= out[rarity]
        end
    end
    out.common = math.max(rest, 0)
    return out
end

function RecruitLogic.rollRarity(floor: number, rand: Rand, luck: number?): RarityId?
    local tbl = RecruitLogic.rarityTable(floor, luck)
    if tbl == nil then
        return nil
    end
    local roll = rand()
    local acc = 0
    -- Rarest first so a luck boost cannot be swallowed by Common rounding.
    for i = #BalanceConfig.RARITY_ORDER, 1, -1 do
        local rarity = BalanceConfig.RARITY_ORDER[i]
        acc += tbl[rarity]
        if roll < acc then
            return rarity
        end
    end
    return "common"
end

function RecruitLogic.rollMutation(rand: Rand): MutationId
    local roll = rand()
    local acc = 0
    for i = #BalanceConfig.MUTATION_ORDER, 2, -1 do
        local id = BalanceConfig.MUTATION_ORDER[i]
        acc += BalanceConfig.MUTATIONS[id].chance
        if roll < acc then
            return id
        end
    end
    return "normal"
end

--- Picks a fighter of `rarity` from the floor's world; falls back to the nearest lower rarity with fighters.
function RecruitLogic.pickFighter(floor: number, rarity: RarityId, rand: Rand): (string?, RarityId?)
    local world = FloorDatabase.worldOf(floor)
    if world == nil then
        return nil, nil
    end
    local startIndex = table.find(BalanceConfig.RARITY_ORDER, rarity) or 1
    for i = startIndex, 1, -1 do
        local r = BalanceConfig.RARITY_ORDER[i]
        local pool = FighterDatabase.inWorld(world.id, r)
        if #pool > 0 then
            local index = math.clamp(math.floor(rand() * #pool) + 1, 1, #pool)
            return pool[index].id, r
        end
    end
    return nil, nil
end

function RecruitLogic.roll(floor: number, rand: Rand, luck: number?): Recruit?
    local rarity = RecruitLogic.rollRarity(floor, rand, luck)
    if rarity == nil then
        return nil
    end
    local fighterId, actual = RecruitLogic.pickFighter(floor, rarity, rand)
    if fighterId == nil or actual == nil then
        return nil
    end
    return {
        fighterId = fighterId,
        rarity = actual,
        mutation = RecruitLogic.rollMutation(rand),
        floor = floor,
    }
end

return RecruitLogic
