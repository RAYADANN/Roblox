--!strict
-- Pen (EggPlace paddock) roster: income sort + Equip Best vs backpack.

local PenRosterLogic = {}

export type Earner = {
    uid: string,
    incomePerSec: number,
}

export type EquipBestPlan = {
    --- Backpack uids that belong in the pen.
    toEquip: { string },
    --- Pen uids that should return to backpack.
    toUnequip: { string },
}

function PenRosterLogic.incomeFirst(a: Earner, b: Earner): boolean
    if a.incomePerSec ~= b.incomePerSec then
        return a.incomePerSec > b.incomePerSec
    end
    return a.uid < b.uid
end

function PenRosterLogic.sortByIncomeDesc(items: { Earner }): { Earner }
    local copy = table.clone(items)
    table.sort(copy, PenRosterLogic.incomeFirst)
    return copy
end

--- Top `maxSlots` earners across pen ∪ bag: equip bag winners, unequip pen losers.
function PenRosterLogic.planEquipBest(
    pen: { Earner },
    bag: { Earner },
    maxSlots: number
): EquipBestPlan
    local cap = math.max(0, math.floor(maxSlots))
    local merged: { Earner } = {}
    for _, row in pen do
        table.insert(merged, row)
    end
    for _, row in bag do
        table.insert(merged, row)
    end

    local ranked = PenRosterLogic.sortByIncomeDesc(merged)
    local top: { [string]: boolean } = {}
    local n = 0
    for _, row in ranked do
        if n >= cap then
            break
        end
        if top[row.uid] ~= true then
            top[row.uid] = true
            n += 1
        end
    end

    local toUnequip: { string } = {}
    for _, row in pen do
        if top[row.uid] ~= true then
            table.insert(toUnequip, row.uid)
        end
    end

    local toEquip: { string } = {}
    for _, row in bag do
        if top[row.uid] == true then
            table.insert(toEquip, row.uid)
        end
    end

    return {
        toEquip = toEquip,
        toUnequip = toUnequip,
    }
end

return PenRosterLogic
