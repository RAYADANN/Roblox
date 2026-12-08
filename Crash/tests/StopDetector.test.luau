--!strict
--# selene: allow(incorrect_standard_library_use) -- Lune: require по строке
local Balance = require("../src/shared/config/Balance")
local StopDetector = require("../src/shared/logic/StopDetector")

local S = Balance.Stop

local function run(
    det,
    seconds: number,
    step: (t: number) -> (number, number, number, number)
): string?
    local t = 0
    while t < seconds do
        t += 1 / 60
        local x, y, z, v = step(t)
        local r = det:update(1 / 60, x, y, z, v)
        if r then
            return r
        end
    end
    return nil
end

return {
    ["fast flight never stops"] = function(expect)
        local det = StopDetector.new(S)
        expect(run(det, 5, function(t)
            return 0, -t * 50, 0, 50
        end)).toEqual(nil)
    end,
    ["slow for 1.5 s -> Slow"] = function(expect)
        local det = StopDetector.new(S)
        expect(run(det, 1.4, function()
            return 0, 0, 0, 1
        end)).toEqual(nil)
        expect(run(det, 0.2, function()
            return 0, 0, 0, 1
        end)).toEqual("Slow")
    end,
    ["speed spike resets slow timer"] = function(expect)
        local det = StopDetector.new(S)
        run(det, 1.2, function()
            return 0, 0, 0, 1
        end)
        det:update(1 / 60, 0, 0, 0, 30)
        expect(run(det, 1.2, function()
            return 0, 0, 0, 1
        end)).toEqual(nil)
    end,
    ["spinning in place fast -> Stuck after 3 s"] = function(expect)
        local det = StopDetector.new(S)
        local r = run(det, 3.2, function(t)
            return math.cos(t * 20), math.sin(t * 20), 0, 20
        end)
        expect(r).toEqual("Stuck")
    end,
    ["timeout"] = function(expect)
        local det = StopDetector.new({
            SpeedThreshold = 4,
            SlowTime = 1.5,
            StuckTime = 3,
            StuckRadius = 4,
            MaxFlightTime = 1,
        })
        expect(run(det, 2, function(t)
            return 0, -t * 100, 0, 100
        end)).toEqual("Timeout")
    end,
}
