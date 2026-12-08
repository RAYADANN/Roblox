--!strict
-- Floor fight (GDD 5, 13.2): the server fixes Team Power and the ult schedule, judges presses on its
-- own clock, and decides the outcome. The client only stages it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnalyticsEvents = require(ReplicatedStorage.shared.data.AnalyticsEvents)
local BalanceConfig = require(ReplicatedStorage.shared.data.BalanceConfig)
local DojoManager = require(script.Parent.DojoManager)
local EconomyLogic = require(ReplicatedStorage.shared.util.EconomyLogic)
local FightLogic = require(ReplicatedStorage.shared.util.FightLogic)
local FighterDatabase = require(ReplicatedStorage.shared.data.FighterDatabase)
local FloorDatabase = require(ReplicatedStorage.shared.data.FloorDatabase)
local Formatters = require(ReplicatedStorage.UI.util.Formatters)
local GameAnalytics = require(script.Parent.GameAnalytics)
local MapIndex = require(ReplicatedStorage.shared.world.MapIndex)
local OnboardingManager = require(script.Parent.OnboardingManager)
local PowerLogic = require(ReplicatedStorage.shared.util.PowerLogic)
local ProfileManager = require(script.Parent.ProfileManager)
local ReachValidator = require(script.Parent.Parent.util.ReachValidator)
local RecruitLogic = require(ReplicatedStorage.shared.util.RecruitLogic)
local RosterLogic = require(ReplicatedStorage.shared.util.RosterLogic)

type Grade = BalanceConfig.Grade
type Result = { success: boolean, error: string? }

export type FightStartPayload = {
    fightId: number,
    floor: number,
    guardianId: string,
    requirement: number,
    teamPower: number,
    duration: number,
    ults: { { uid: number, fighterId: string, readyAt: number } },
}

export type RecruitPayload = {
    uid: number,
    fighterId: string,
    mutation: string,
    power: number,
    released: boolean,
}

export type FightResultPayload = {
    fightId: number,
    floor: number,
    win: boolean,
    percent: number,
    coins: number,
    firstClear: boolean,
    newSlot: boolean,
    recruit: RecruitPayload?,
    hint: string?,
}

export type Deps = {
    profileManager: ProfileManager.ProfileManager,
    dojo: DojoManager.DojoManager,
    onboarding: OnboardingManager.OnboardingManager,
    sync: (player: Player) -> (),
    fireStart: (player: Player, payload: FightStartPayload) -> (),
    fireResult: (player: Player, payload: FightResultPayload) -> (),
}

type Fight = {
    id: number,
    floor: number,
    requirement: number,
    teamPower: number,
    teamSize: number,
    schedule: { number },
    grades: { [number]: Grade },
    startedAt: number,
    duration: number,
}

local FightManager = {}
FightManager.__index = FightManager

export type FightManager = typeof(setmetatable(
    {} :: {
        _deps: Deps,
        _fights: { [Player]: Fight },
        _lastChallenge: { [Player]: number },
        _nextId: number,
        _rng: Random,
    },
    FightManager
))

function FightManager.new(deps: Deps): FightManager
    return setmetatable({
        _deps = deps,
        _fights = {},
        _lastChallenge = {},
        _nextId = 1,
        _rng = Random.new(),
    }, FightManager)
end

function FightManager.isFighting(self: FightManager, player: Player): boolean
    return self._fights[player] ~= nil
end

function FightManager.challenge(self: FightManager, player: Player, floor: number): Result
    if typeof(floor) ~= "number" or floor ~= math.floor(floor) then
        return { success = false, error = "invalid_floor" }
    end
    local def = FloorDatabase.get(floor)
    if def == nil then
        return { success = false, error = "invalid_floor" }
    end
    if self._fights[player] then
        return { success = false, error = "in_fight" }
    end
    local now = os.clock()
    local last = self._lastChallenge[player]
    if last and now - last < BalanceConfig.CHALLENGE_COOLDOWN_SEC then
        return { success = false, error = "cooldown" }
    end
    local data = self._deps.profileManager:get(player)
    if data == nil then
        return { success = false, error = "no_profile" }
    end
    if #data.fighters == 0 then
        return { success = false, error = "no_fighters" }
    end
    if floor > data.highestFloor + 1 then
        return { success = false, error = "locked" }
    end
    local spot = MapIndex.floorAnchor(floor, MapIndex.GUARDIAN_SPOT)
    if
        spot == nil
        or not ReachValidator.isWithin(
            player.Character,
            spot.Position,
            BalanceConfig.CHALLENGE_REACH_STUDS
        )
    then
        return { success = false, error = "too_far" }
    end

    local requirement = PowerLogic.floorRequirement(floor)
    local teamPower = RosterLogic.teamPower(data)
    -- Red chance: the button is inactive on the client; the server refuses too (GDD 5.3).
    if
        PowerLogic.chance(teamPower, requirement) == "red"
        and not FightLogic.isForcedWin(floor, data.highestFloor)
    then
        return { success = false, error = "too_weak" }
    end

    local team = RosterLogic.team(data)
    local duration = FightLogic.duration()
    local schedule = FightLogic.schedule(#team, function()
        return self._rng:NextNumber()
    end, duration)
    local fight: Fight = {
        id = self._nextId,
        floor = floor,
        requirement = requirement,
        teamPower = teamPower,
        teamSize = #team,
        schedule = schedule,
        grades = {},
        startedAt = now,
        duration = duration,
    }
    self._nextId += 1
    self._fights[player] = fight
    self._lastChallenge[player] = now

    local ults = {}
    for i, f in team do
        ults[i] = { uid = f.uid, fighterId = f.fighterId, readyAt = schedule[i] }
    end
    self._deps.fireStart(player, {
        fightId = fight.id,
        floor = floor,
        guardianId = def.guardianId,
        requirement = requirement,
        teamPower = teamPower,
        duration = duration,
        ults = ults,
    })

    -- The fight lasts its full duration on the server: no faster farming (GDD 13.2).
    task.delay(duration, function()
        if self._fights[player] == fight then
            self:_resolve(player, fight)
        end
    end)
    return { success = true }
end

function FightManager.ultPress(
    self: FightManager,
    player: Player,
    fightId: number,
    slot: number
): string?
    local fight = self._fights[player]
    if fight == nil or fight.id ~= fightId then
        return nil
    end
    if typeof(slot) ~= "number" or slot < 1 or slot > fight.teamSize or fight.grades[slot] then
        return nil
    end
    local t = os.clock() - fight.startedAt
    local grade = FightLogic.judge(fight.schedule[slot], t, BalanceConfig.PING_TOLERANCE_SEC)
    if grade then
        fight.grades[slot] = grade
        self._deps.onboarding:setFlag(player, "firstUltimate")
    end
    return grade
end

--- Cheapest action that lifts the chance (GDD 5.5). Graybox: training only.
local function hintFor(data: any, fight: Fight, grades: { Grade }): string?
    local nextPower = PowerLogic.teamPower(RosterLogic.team(data), data.trainingLevel + 1)
    local pct = FightLogic.percent(
        FightLogic.finalPower(nextPower, grades, fight.teamSize),
        fight.requirement
    )
    return `Train +1 → {Formatters.percent(pct)}`
end

function FightManager._resolve(self: FightManager, player: Player, fight: Fight)
    self._fights[player] = nil
    local pm = self._deps.profileManager
    local data = pm:get(player)
    if data == nil then
        return
    end

    local forced = FightLogic.isForcedWin(fight.floor, data.highestFloor)
    local grades: { Grade } = {}
    for i = 1, fight.teamSize do
        local g = fight.grades[i]
        -- New players' first ult is Perfect even unpressed (GDD 7).
        if g == nil and i == 1 and forced then
            g = "perfect"
        end
        grades[i] = g or "auto"
    end
    local final = FightLogic.finalPower(fight.teamPower, grades, fight.teamSize)
    local win = forced or final >= fight.requirement
    -- The first ult counts for onboarding even unpressed, or the "Tap the ring" step would never end.
    self._deps.onboarding:setFlag(player, "firstUltimate")
    local percent = if win then 1 else FightLogic.percent(final, fight.requirement)
    local kind = FightLogic.rewardKind(data.highestFloor, fight.floor)

    local result: FightResultPayload = {
        fightId = fight.id,
        floor = fight.floor,
        win = win,
        percent = percent,
        coins = 0,
        firstClear = false,
        newSlot = false,
        recruit = nil,
        hint = nil,
    }

    if win and kind then
        local firstClear = kind == "first_clear"
        local coins = if firstClear
            then EconomyLogic.firstClearCoins(fight.floor)
            else EconomyLogic.farmCoins(fight.floor)
        local rand = function()
            return self._rng:NextNumber()
        end
        local recruitRoll = if firstClear
                or self._rng:NextNumber() < BalanceConfig.FARM_RECRUIT_CHANCE
            then RecruitLogic.roll(fight.floor, rand)
            else nil
        local slotsBefore = PowerLogic.teamSlots(data.highestFloor)

        local recruitUid: number? = nil
        pm:mutate(player, function(d)
            if firstClear then
                d.highestFloor = fight.floor
            end
            if recruitRoll then
                recruitUid = RosterLogic.addFighter(
                    d,
                    recruitRoll.fighterId,
                    recruitRoll.floor,
                    recruitRoll.mutation
                )
            end
        end)
        local sourceName = if firstClear
            then AnalyticsEvents.COIN_SOURCES.firstClear
            else AnalyticsEvents.COIN_SOURCES.farm
        self._deps.dojo:addCoins(player, coins, sourceName)

        result.coins = coins
        result.firstClear = firstClear
        result.newSlot = firstClear and PowerLogic.teamSlots(fight.floor) > slotsBefore

        if recruitRoll then
            local power = PowerLogic.fighterPower(
                recruitRoll.fighterId,
                recruitRoll.floor,
                recruitRoll.mutation
            )
            local released = recruitUid == nil
            if released then
                -- Full inventory: the recruit is released for coins at once (GDD 6.4).
                local value = EconomyLogic.releaseCoins({
                    uid = 0,
                    fighterId = recruitRoll.fighterId,
                    floor = recruitRoll.floor,
                    mutation = recruitRoll.mutation,
                })
                self._deps.dojo:addCoins(player, value, AnalyticsEvents.COIN_SOURCES.release)
            end
            result.recruit = {
                uid = recruitUid or 0,
                fighterId = recruitRoll.fighterId,
                mutation = recruitRoll.mutation,
                power = power,
                released = released,
            }
            local def = FighterDatabase.get(recruitRoll.fighterId)
            GameAnalytics.recruit(
                player,
                recruitRoll.fighterId,
                if def then def.rarity else "?",
                recruitRoll.mutation,
                fight.floor,
                kind
            )
            self._deps.onboarding:setFlag(player, "firstRecruit")
        end
        if firstClear then
            GameAnalytics.setFloor(player, fight.floor)
            GameAnalytics.floorFirstClear(player, fight.floor)
        end
    elseif not win then
        result.hint = hintFor(data, fight, grades)
    end

    GameAnalytics.fightEnded(player, fight.floor, win, percent, table.concat(grades, ","))
    self._deps.sync(player)
    self._deps.fireResult(player, result)
end

--- Leaving the floor (elevator) abandons the fight; nothing is lost (GDD 5.5).
function FightManager.cancel(self: FightManager, player: Player)
    self._fights[player] = nil
end

function FightManager.start(self: FightManager)
    Players.PlayerRemoving:Connect(function(player)
        self._fights[player] = nil
        self._lastChallenge[player] = nil
    end)
end

return FightManager
