--!strict
-- Pure: pen occupancy vs bag for hatched heroes.

local DisplayTextLogic
local PenUpgradeLogic
if script and script.Parent then
    DisplayTextLogic = require(script.Parent.DisplayTextLogic)
    PenUpgradeLogic = require(script.Parent.PenUpgradeLogic)
else
    DisplayTextLogic = require("./DisplayTextLogic")
    PenUpgradeLogic = require("./PenUpgradeLogic")
end

local HeroBagLogic = {}

export type BagHero = {
    uid: string,
    heroId: string,
    displayName: string,
    rarity: string,
    mutation: string,
    incomePerSec: number,
    zoneIndex: number,
}

function HeroBagLogic.penHasSpace(penCount: number, penLevel: number): boolean
    local cap = PenUpgradeLogic.activeSlots(penLevel)
    return math.max(0, math.floor(penCount)) < cap
end

function HeroBagLogic.findIndex(bag: { BagHero }, uid: string): number?
    for i, row in bag do
        if row.uid == uid then
            return i
        end
    end
    return nil
end

function HeroBagLogic.removeUid(bag: { BagHero }, uid: string): BagHero?
    local idx = HeroBagLogic.findIndex(bag, uid)
    if not idx then
        return nil
    end
    local row = bag[idx]
    table.remove(bag, idx)
    return row
end

function HeroBagLogic.toContainer(row: BagHero): { [string]: any }
    local mutation = DisplayTextLogic.mutationLabel(row.mutation)
    local muts = if mutation ~= "" and mutation ~= "Normal" then { mutation } else {}
    return {
        uid = row.uid,
        templateId = row.heroId,
        boxModelName = "",
        rarity = DisplayTextLogic.rarityLabel(row.rarity),
        heroId = row.heroId,
        displayName = row.displayName,
        baseIncome = row.incomePerSec,
        mutations = muts,
        unpacked = true,
        incomeRate = row.incomePerSec,
        level = 1,
        zoneIndex = row.zoneIndex,
        mutation = mutation,
    }
end

function HeroBagLogic.fromContainer(raw: { [string]: any }): BagHero?
    local uid = raw.uid
    if typeof(uid) ~= "string" or uid == "" then
        return nil
    end
    local heroId = if typeof(raw.heroId) == "string" then raw.heroId else "Hero"
    local display = if typeof(raw.displayName) == "string" then raw.displayName else heroId
    local rarity =
        DisplayTextLogic.rarityLabel(if typeof(raw.rarity) == "string" then raw.rarity else nil)
    local mutation = "Normal"
    if typeof(raw.mutation) == "string" and raw.mutation ~= "" then
        mutation = DisplayTextLogic.mutationLabel(raw.mutation)
    elseif typeof(raw.mutations) == "table" and typeof(raw.mutations[1]) == "string" then
        mutation = DisplayTextLogic.mutationLabel(raw.mutations[1])
    end
    local income = if typeof(raw.incomeRate) == "number"
        then raw.incomeRate
        elseif typeof(raw.baseIncome) == "number" then raw.baseIncome
        else 0
    local zoneIndex = if typeof(raw.zoneIndex) == "number" then raw.zoneIndex else 1
    return {
        uid = uid,
        heroId = heroId,
        displayName = display,
        rarity = rarity,
        mutation = mutation,
        incomePerSec = income,
        zoneIndex = zoneIndex,
    }
end

return HeroBagLogic
