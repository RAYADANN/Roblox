--!strict
-- Worlds and floors (GDD 4.2). One record per floor: its world and the guardian shown on the arena.
-- Graybox opens floors 1–10; GRAYBOX_MAX_FLOOR rises to BalanceConfig.MVP_MAX_FLOOR in stage 3.

export type WorldDef = {
    id: string,
    name: string,
    firstFloor: number,
    lastFloor: number,
    color: { number }, -- RGB 0–255; client builds Color3
}

export type FloorDef = {
    floor: number,
    world: string,
    guardianId: string,
    isBoss: boolean,
}

local WORLDS: { WorldDef } = {
    {
        id = "bamboo",
        name = "Bamboo Village",
        firstFloor = 1,
        lastFloor = 10,
        color = { 255, 170, 110 },
    },
    {
        id = "frost",
        name = "Frost Peaks",
        firstFloor = 11,
        lastFloor = 20,
        color = { 150, 210, 255 },
    },
    {
        id = "ember",
        name = "Ember Citadel",
        firstFloor = 21,
        lastFloor = 30,
        color = { 230, 70, 50 },
    },
}

local GUARDIANS: { [number]: string } = {
    [1] = "kenta",
    [2] = "momo",
    [3] = "ganzo",
    [4] = "tetsu",
    [5] = "ayame",
    [6] = "kenta",
    [7] = "shiro",
    [8] = "tetsu",
    [9] = "jin",
    [10] = "gora",
}

local FloorDatabase = {}

FloorDatabase.WORLDS = WORLDS
FloorDatabase.GRAYBOX_MAX_FLOOR = 10

function FloorDatabase.maxFloor(): number
    return FloorDatabase.GRAYBOX_MAX_FLOOR
end

function FloorDatabase.worldOf(floor: number): WorldDef?
    for _, w in WORLDS do
        if floor >= w.firstFloor and floor <= w.lastFloor then
            return w
        end
    end
    return nil
end

function FloorDatabase.get(floor: number): FloorDef?
    local world = FloorDatabase.worldOf(floor)
    local guardianId = GUARDIANS[floor]
    if world == nil or guardianId == nil or floor > FloorDatabase.maxFloor() then
        return nil
    end
    return {
        floor = floor,
        world = world.id,
        guardianId = guardianId,
        isBoss = floor == world.lastFloor,
    }
end

return FloorDatabase
