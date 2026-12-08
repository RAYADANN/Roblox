--!strict
-- What the client sees of the profile. Built by shared/util/buildHudPayload.

export type FighterView = {
    uid: number,
    fighterId: string,
    floor: number,
    mutation: string,
    power: number,
    pedestal: number, -- 0 = not placed
    inTeam: boolean,
}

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
    pedestalCost: number, -- 0 = maxed
    onboardingStep: number, -- TutorialLogic step, 0 = done
    fighters: { FighterView },
}

return {}
