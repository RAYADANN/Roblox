--!strict
-- Pure: ult schedule, timing judgement, fight outcome (GDD 5.1, 13.2).
-- Times are seconds from fight start on the server clock.

local BalanceConfig = if script and script.Parent
    then require(script.Parent.Parent.data.BalanceConfig)
    else require("../data/BalanceConfig")

type Grade = BalanceConfig.Grade

export type Rand = () -> number

local FightLogic = {}

function FightLogic.duration(speedMult: number?): number
    return BalanceConfig.FIGHT_DURATION_SEC / (speedMult or 1)
end

--- Ready time per team slot, spread evenly with a little jitter; the last ult auto-fires before the end.
function FightLogic.schedule(teamSize: number, rand: Rand, duration: number?): { number }
    local total = duration or FightLogic.duration()
    local first = BalanceConfig.ULT_FIRST_READY_SEC
    local last = total - BalanceConfig.ULT_LAST_READY_MARGIN_SEC
    local out = {}
    if teamSize <= 0 then
        return out
    end
    local step = if teamSize > 1 then (last - first) / (teamSize - 1) else 0
    local jitter = math.min(BalanceConfig.ULT_JITTER_SEC, step / 4)
    for i = 1, teamSize do
        local t = first + step * (i - 1)
        if i > 1 and i < teamSize then
            t += (rand() * 2 - 1) * jitter
        end
        out[i] = t
    end
    return out
end

function FightLogic.autoAt(readyAt: number): number
    return readyAt + BalanceConfig.ULT_AUTO_SEC
end

--- Grade for a press at `t`. nil = too early or the ult already fired by itself; the press is ignored.
function FightLogic.judge(readyAt: number, t: number, tolerance: number?): Grade?
    local tol = (tolerance or 0) / BalanceConfig.ULT_RING_SEC
    local p = (t - readyAt) / BalanceConfig.ULT_RING_SEC
    if t > FightLogic.autoAt(readyAt) + (tolerance or 0) then
        return nil
    end
    if p < BalanceConfig.GOOD_FROM - tol then
        return nil
    elseif p >= BalanceConfig.PERFECT_FROM - tol and p <= BalanceConfig.PERFECT_TO + tol then
        return "perfect"
    end
    return "good"
end

--- Power bonus of one ult; the whole team tops out at TIMING_BONUS_MAX regardless of size (GDD 5.1).
function FightLogic.bonus(grade: Grade, teamSize: number): number
    if teamSize <= 0 then
        return 0
    end
    local perfect = BalanceConfig.TIMING_BONUS_MAX / teamSize
    if grade == "perfect" then
        return perfect
    elseif grade == "good" then
        return perfect * BalanceConfig.GOOD_BONUS_FRACTION
    end
    return 0
end

function FightLogic.finalPower(teamPower: number, grades: { Grade }, teamSize: number): number
    local sum = 0
    for _, g in grades do
        sum += FightLogic.bonus(g, teamSize)
    end
    return teamPower * (1 + math.min(sum, BalanceConfig.TIMING_BONUS_MAX))
end

--- Share of the requirement reached, for the "Almost! 87%" screen.
function FightLogic.percent(finalPower: number, requirement: number): number
    if requirement <= 0 then
        return 1
    end
    return math.clamp(finalPower / requirement, 0, 1)
end

export type RewardKind = "first_clear" | "farm"

--- Only the player's next floor counts as a first clear (GDD 5.6); anything lower is farm.
function FightLogic.rewardKind(highestFloor: number, floor: number): RewardKind?
    if floor == highestFloor + 1 then
        return "first_clear"
    elseif floor >= 1 and floor <= highestFloor then
        return "farm"
    end
    return nil
end

--- A new player's first floors are always won (GDD 7: the first reward is generous).
function FightLogic.isForcedWin(floor: number, highestFloor: number): boolean
    return floor <= BalanceConfig.ONBOARDING_SAFE_FLOOR and floor == highestFloor + 1
end

return FightLogic
