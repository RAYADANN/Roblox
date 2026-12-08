--!strict
-- Pure operations on a player profile: team, pedestals, adding fighters (GDD 3, 6.4).
-- The server calls these inside ProfileManager:mutate; tests call them on plain tables.

local BalanceConfig, PowerLogic, EconomyLogic
if script and script.Parent then
    BalanceConfig = require(script.Parent.Parent.data.BalanceConfig)
    PowerLogic = require(script.Parent.PowerLogic)
    EconomyLogic = require(script.Parent.EconomyLogic)
else
    BalanceConfig = require("../data/BalanceConfig")
    PowerLogic = require("./PowerLogic")
    EconomyLogic = require("./EconomyLogic")
end

type PlayerData = any -- shared/types/PlayerData; kept loose so tests can pass partial tables
type FighterRecord = PowerLogic.OwnedFighter
type MutationId = BalanceConfig.MutationId

local RosterLogic = {}

function RosterLogic.find(data: PlayerData, uid: number): FighterRecord?
    for _, f in data.fighters do
        if f.uid == uid then
            return f
        end
    end
    return nil
end

function RosterLogic.team(data: PlayerData): { FighterRecord }
    return PowerLogic.bestTeam(data.fighters, PowerLogic.teamSlots(data.highestFloor))
end

function RosterLogic.teamPower(data: PlayerData, boost: number?): number
    return PowerLogic.teamPower(RosterLogic.team(data), data.trainingLevel, boost)
end

function RosterLogic.slotOf(data: PlayerData, uid: number): number?
    for slot = 1, data.pedestalCount do
        if data.pedestals[slot] == uid then
            return slot
        end
    end
    return nil
end

function RosterLogic.onPedestals(data: PlayerData): { FighterRecord }
    local out = {}
    for slot = 1, data.pedestalCount do
        local uid = data.pedestals[slot]
        local f = if uid and uid ~= 0 then RosterLogic.find(data, uid) else nil
        if f then
            table.insert(out, f)
        end
    end
    return out
end

function RosterLogic.incomePerSec(data: PlayerData): number
    return EconomyLogic.incomePerSec(RosterLogic.onPedestals(data))
end

--- Adds a fighter; returns its uid, or nil when the inventory is full.
function RosterLogic.addFighter(
    data: PlayerData,
    fighterId: string,
    floor: number,
    mutation: MutationId,
    starter: boolean?
): number?
    if #data.fighters >= BalanceConfig.INVENTORY_MAX then
        return nil
    end
    local uid = data.nextUid
    data.nextUid += 1
    table.insert(data.fighters, {
        uid = uid,
        fighterId = fighterId,
        floor = floor,
        mutation = mutation,
        starter = if starter then true else nil,
    })
    return uid
end

--- Puts the strongest fighter not yet on a pedestal into `slot`. Returns the uid placed.
function RosterLogic.placeBest(data: PlayerData, slot: number): number?
    if slot < 1 or slot > data.pedestalCount then
        return nil
    end
    local current = data.pedestals[slot]
    if current and current ~= 0 then
        return nil
    end
    local best: FighterRecord? = nil
    local bestPower = -1
    for _, f in data.fighters do
        if RosterLogic.slotOf(data, f.uid) == nil then
            local p = PowerLogic.ownedPower(f)
            if p > bestPower then
                best, bestPower = f, p
            end
        end
    end
    if best == nil then
        return nil
    end
    for i = 1, slot - 1 do
        if data.pedestals[i] == nil then
            data.pedestals[i] = 0
        end
    end
    data.pedestals[slot] = best.uid
    return best.uid
end

function RosterLogic.clearSlot(data: PlayerData, slot: number): boolean
    local current = data.pedestals[slot]
    if current == nil or current == 0 then
        return false
    end
    data.pedestals[slot] = 0
    return true
end

return RosterLogic
