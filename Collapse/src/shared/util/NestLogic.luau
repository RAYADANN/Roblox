--!strict
-- Nest ids and depletion keys for tunnel eggs.
-- Format: `{lane}_{zone}_{slot}` (legacy `{zone}_{slot}` = lane 1).

local NestLogic = {}

export type NestRef = {
    nestId: string,
    zoneIndex: number,
    laneIndex: number,
    slot: number,
}

function NestLogic.makeId(zoneIndex: number, slot: number, laneIndex: number?): string
    local lane = if typeof(laneIndex) == "number" and laneIndex > 0
        then math.floor(laneIndex)
        else 1
    return string.format("%d_%d_%d", lane, math.floor(zoneIndex), math.floor(slot))
end

function NestLogic.parseId(nestId: string): NestRef?
    local laneStr, zoneStr, slotStr = string.match(nestId, "^(%d+)_(%d+)_(%d+)$")
    if laneStr and zoneStr and slotStr then
        local laneIndex = tonumber(laneStr)
        local zoneIndex = tonumber(zoneStr)
        local slot = tonumber(slotStr)
        if laneIndex and zoneIndex and slot then
            return {
                nestId = nestId,
                laneIndex = laneIndex,
                zoneIndex = zoneIndex,
                slot = slot,
            }
        end
        return nil
    end
    -- Legacy zone_slot → lane 1
    local zStr, sStr = string.match(nestId, "^(%d+)_(%d+)$")
    if not zStr or not sStr then
        return nil
    end
    local zoneIndex = tonumber(zStr)
    local slot = tonumber(sStr)
    if not zoneIndex or not slot then
        return nil
    end
    return {
        nestId = nestId,
        laneIndex = 1,
        zoneIndex = zoneIndex,
        slot = slot,
    }
end

function NestLogic.eggName(nestId: string): string
    return "Egg_" .. nestId
end

function NestLogic.isDepleted(depleted: { [string]: boolean }, nestId: string): boolean
    return depleted[nestId] == true
end

function NestLogic.markDepleted(depleted: { [string]: boolean }, nestId: string)
    depleted[nestId] = true
end

function NestLogic.clearDepleted(depleted: { [string]: boolean }, nestId: string)
    depleted[nestId] = nil
end

function NestLogic.clearAll(depleted: { [string]: boolean })
    table.clear(depleted)
end

return NestLogic
