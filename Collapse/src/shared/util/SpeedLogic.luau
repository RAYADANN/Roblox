--!strict
-- Steal-an-Egg style Speed Power training + WalkSpeed curve. Pure.

local SpeedLogic = {}

--[[
	Parse billboard labels: "x25 SPEED", "x100M SPEED", "3x SPEED", "+25/step".
	Inflated suffixes (M/B) are remapped into the Steal-an-Egg factor band
	(max 2000), so "x100M" ≈ top-tier training rather than 1e8×.
]]
function SpeedLogic.parseTrainingFactor(text: string, minFactor: number, maxFactor: number): number
    local lower = string.lower(text)
    local num, suffix = string.match(lower, "%+?%s*([%d%.]+)%s*([kmb]?)%s*/%s*step")
    if not num then
        num, suffix = string.match(lower, "x%s*([%d%.]+)%s*([kmb]?)")
    end
    if not num then
        num, suffix = string.match(lower, "([%d%.]+)%s*([kmb]?)%s*x")
    end
    local value = tonumber(num)
    if not value then
        return minFactor
    end
    if suffix == "k" or suffix == "m" then
        -- x100K / x100M → mid/high tier factors (not literal 1e3/1e6×)
        value = math.min(maxFactor, value * 10)
    elseif suffix == "b" then
        value = maxFactor
    end
    return math.clamp(value, minFactor, maxFactor)
end

function SpeedLogic.powerGainForTick(trainingFactor: number, basePowerPerTick: number): number
    return math.max(basePowerPerTick, 0) * math.max(trainingFactor, 1)
end

--[[
	Client popup amount for a visual step so N steps ≈ one server tick grant.
	e.g. tick 1s / visual 0.1s → 10% of the per-tick gain per popup.
]]
function SpeedLogic.visualGainPerStep(
    trainingFactor: number,
    basePowerPerTick: number,
    tickIntervalSec: number,
    visualIntervalSec: number
): number
    local perTick = SpeedLogic.powerGainForTick(trainingFactor, basePowerPerTick)
    local tick = math.max(tickIntervalSec, 1e-3)
    local visual = math.max(visualIntervalSec, 1e-3)
    return perTick * (visual / tick)
end

--- Popup label without "+". Keeps one decimal for sub-10 fractional gains.
function SpeedLogic.formatGainAmount(amount: number): string
    local a = math.max(amount, 0)
    if a >= 1000 then
        local v = math.floor(a + 0.5)
        if v >= 1e15 then
            return string.format("%.1fQd", v / 1e15)
        elseif v >= 1e12 then
            return string.format("%.1fT", v / 1e12)
        elseif v >= 1e9 then
            return string.format("%.1fB", v / 1e9)
        elseif v >= 1e6 then
            return string.format("%.1fM", v / 1e6)
        elseif v >= 1e3 then
            return string.format("%.1fK", v / 1e3)
        end
        return tostring(v)
    end
    if a >= 10 then
        return tostring(math.floor(a + 0.5))
    end
    local tenths = math.floor(a * 10 + 0.5) / 10
    if tenths == math.floor(tenths) then
        return tostring(math.floor(tenths))
    end
    return string.format("%.1f", tenths)
end

--- Billboard label: "+25/step" (Steal an Egg style).
function SpeedLogic.formatStepLabel(amount: number): string
    return `+{SpeedLogic.formatGainAmount(amount)}/step`
end

--[[
	Curved conversion: large Speed Power ≠ linear studs/s.
	walkSpeed = min + (max - min) * (1 - exp(-power / halfLife))
]]
function SpeedLogic.walkSpeedFromPower(
    speedPower: number,
    minWalk: number,
    maxWalk: number,
    halfLife: number
): number
    local power = math.max(speedPower, 0)
    local life = math.max(halfLife, 1)
    local t = 1 - math.exp(-power / life)
    return minWalk + (maxWalk - minWalk) * t
end

function SpeedLogic.addPower(current: number, gain: number): number
    return math.max(0, current) + math.max(0, gain)
end

--[[
	Run-anim playback rate so treadmill looks like off-pad movement.
	baseWalkSpeed (usually MinWalkSpeed 16) → 1.0; doubles at 2× WalkSpeed.
]]
function SpeedLogic.runAnimSpeed(walkSpeed: number, baseWalkSpeed: number): number
    local base = math.max(baseWalkSpeed, 1)
    return math.clamp(math.max(walkSpeed, 0) / base, 0.5, 8)
end

return SpeedLogic
