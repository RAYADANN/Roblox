--!strict
-- The only list of analytics events and fields (Bible 8.2, GDD 14.1). Agents do not invent names.

local AnalyticsEvents = {}

-- Onboarding funnel (LogOnboardingFunnelStepEvent): step number = TutorialLogic step.
AnalyticsEvents.ONBOARDING_STEPS = {
    starterPicked = { step = 1, name = "StarterPicked" },
    firstFloorEntered = { step = 2, name = "FirstFloorEntered" },
    firstUltimate = { step = 3, name = "FirstUltimate" },
    firstRecruit = { step = 4, name = "FirstRecruit" },
    firstPlaced = { step = 5, name = "FirstPlaced" },
    firstTraining = { step = 6, name = "FirstTraining" },
}

-- Progression (LogProgressionEvent)
AnalyticsEvents.FIGHT_ENDED = "FightEnded"
AnalyticsEvents.FLOOR_FIRST_CLEAR = "FloorFirstClear"

-- Economy (LogEconomyEvent): flow = source / sink
AnalyticsEvents.CURRENCY = "Coins"
AnalyticsEvents.COIN_SOURCES = {
    dojo = "DojoIncome",
    firstClear = "FirstClear",
    farm = "Farm",
    release = "Release",
}
AnalyticsEvents.COIN_SINKS = {
    training = "Training",
    pedestal = "Pedestal",
}
-- Dojo income is batched (Bible 8.2: frequent events go in a pack).
AnalyticsEvents.INCOME_BATCH_SEC = 300

-- Custom
AnalyticsEvents.RECRUIT = "Recruit"

-- Standard fields on every custom event (Bible 8.2)
AnalyticsEvents.FIELD_SESSION_MINUTE = "SessionMinute"
AnalyticsEvents.FIELD_FLOOR = "Floor"
AnalyticsEvents.FIELD_NEW_PLAYER = "NewPlayer"

return AnalyticsEvents
