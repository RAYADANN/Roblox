--!strict
-- Projection PlayerData → HudPayload. Pure, tested.

local PowerLogic, EconomyLogic, RosterLogic, TutorialLogic, FloorDatabase
if script and script.Parent then
    PowerLogic = require(script.Parent.PowerLogic)
    EconomyLogic = require(script.Parent.EconomyLogic)
    RosterLogic = require(script.Parent.RosterLogic)
    TutorialLogic = require(script.Parent.TutorialLogic)
    FloorDatabase = require(script.Parent.Parent.data.FloorDatabase)
else
    PowerLogic = require("./PowerLogic")
    EconomyLogic = require("./EconomyLogic")
    RosterLogic = require("./RosterLogic")
    TutorialLogic = require("./TutorialLogic")
    FloorDatabase = require("../data/FloorDatabase")
end

export type HudPayload = {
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
    fighters: { any },
}

local buildHudPayload = {}

function buildHudPayload.fromPlayerData(data: any): HudPayload
    local team = RosterLogic.team(data)
    local inTeam: { [number]: boolean } = {}
    for _, f in team do
        inTeam[f.uid] = true
    end
    local fighters = {}
    for _, f in data.fighters do
        table.insert(fighters, {
            uid = f.uid,
            fighterId = f.fighterId,
            floor = f.floor,
            mutation = f.mutation,
            power = PowerLogic.ownedPower(f),
            pedestal = RosterLogic.slotOf(data, f.uid) or 0,
            inTeam = inTeam[f.uid] == true,
        })
    end
    return {
        coins = data.coins,
        incomePerSec = RosterLogic.incomePerSec(data),
        trainingLevel = data.trainingLevel,
        trainCost = EconomyLogic.trainCost(data.trainingLevel),
        highestFloor = data.highestFloor,
        maxFloor = FloorDatabase.maxFloor(),
        teamPower = PowerLogic.teamPower(team, data.trainingLevel),
        teamSlots = PowerLogic.teamSlots(data.highestFloor),
        pedestalCount = data.pedestalCount,
        pedestalCost = EconomyLogic.pedestalCost(data.pedestalCount) or 0,
        onboardingStep = TutorialLogic.resolveStep(data.onboarding),
        fighters = fighters,
    }
end

return buildHudPayload
