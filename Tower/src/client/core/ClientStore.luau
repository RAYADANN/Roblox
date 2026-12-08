--!strict
-- Client state shared by React UI and world controllers (prompts, fight staging, tutorial).
-- Written only from server events and local UI intent; the server stays the source of truth.

export type FighterView = {
    uid: number,
    fighterId: string,
    floor: number,
    mutation: string,
    power: number,
    pedestal: number,
    inTeam: boolean,
}

export type Hud = {
    coins: number,
    incomePerSec: number,
    trainingLevel: number,
    trainCost: number,
    highestFloor: number,
    maxFloor: number,
    teamPower: number,
    teamSlots: number,
    pedestalCount: number,
    pedestalCost: number,
    onboardingStep: number,
    fighters: { FighterView },
}

export type UltState = {
    slot: number,
    uid: number,
    fighterId: string,
    readyAt: number,
    -- nil while pending; "perfect" / "good" after a press; "auto" when it fired by itself
    grade: string?,
    firedAt: number?,
}

export type Fight = {
    fightId: number,
    floor: number,
    guardianId: string,
    requirement: number,
    teamPower: number,
    duration: number,
    startedAt: number, -- os.clock() when FightStart arrived
    ults: { UltState },
}

export type Result = {
    fightId: number,
    floor: number,
    win: boolean,
    percent: number,
    coins: number,
    firstClear: boolean,
    newSlot: boolean,
    recruit: {
        uid: number,
        fighterId: string,
        mutation: string,
        power: number,
        released: boolean,
    }?,
    hint: string?,
}

export type Modal = "none" | "elevator"

export type State = {
    loaded: boolean,
    hud: Hud,
    fight: Fight?,
    result: Result?,
    modal: Modal,
    currentFloor: number,
    revision: number,
}

local EMPTY_HUD: Hud = {
    coins = 0,
    incomePerSec = 0,
    trainingLevel = 0,
    trainCost = 0,
    highestFloor = 0,
    maxFloor = 0,
    teamPower = 0,
    teamSlots = 0,
    pedestalCount = 0,
    pedestalCost = 0,
    onboardingStep = 1,
    fighters = {},
}

local ClientStore = {}

local _state: State = {
    loaded = false,
    hud = EMPTY_HUD,
    fight = nil,
    result = nil,
    modal = "none",
    currentFloor = 0,
    revision = 0,
}
local _listeners: { (State) -> () } = {}

function ClientStore.get(): State
    return _state
end

--- Shallow-merges `patch` into a new state table and notifies listeners.
function ClientStore.update(patch: { [string]: any })
    local nextState = table.clone(_state) :: any
    for k, v in patch do
        nextState[k] = v
    end
    nextState.revision = _state.revision + 1
    _state = nextState
    for _, listener in table.clone(_listeners) do
        task.spawn(listener, _state)
    end
end

--- nil fields cannot go through update(); use this to clear fight / result.
function ClientStore.clear(key: "fight" | "result")
    local nextState = table.clone(_state) :: any
    nextState[key] = nil
    nextState.revision = _state.revision + 1
    _state = nextState
    for _, listener in table.clone(_listeners) do
        task.spawn(listener, _state)
    end
end

function ClientStore.subscribe(listener: (State) -> ()): () -> ()
    table.insert(_listeners, listener)
    return function()
        local i = table.find(_listeners, listener)
        if i then
            table.remove(_listeners, i)
        end
    end
end

return ClientStore
