--!strict
--# selene: allow(incorrect_standard_library_use) -- Lune: require по строке
local Balance = require("../src/shared/config/Balance")
local LaunchMath = require("../src/shared/logic/LaunchMath")

return {
    ["speed at level 1 without mutation = base"] = function(expect)
        expect(LaunchMath.vehicleSpeed(100, 1, 0.08, 1)).toBeCloseTo(100)
    end,
    ["speed +8% per level, x mutation"] = function(expect)
        expect(LaunchMath.vehicleSpeed(100, 10, 0.08, 1.2)).toBeCloseTo(100 * 1.72 * 1.2)
    end,
    ["scale 1 at lvl1, 1.5 at max, clamped"] = function(expect)
        local U = Balance.Upgrade
        expect(LaunchMath.levelScale(1, U.MaxLevel, U.MaxScale)).toBeCloseTo(1)
        expect(LaunchMath.levelScale(U.MaxLevel, U.MaxLevel, U.MaxScale)).toBeCloseTo(1.5)
        expect(LaunchMath.levelScale(99, U.MaxLevel, U.MaxScale)).toBeCloseTo(1.5)
    end,
    ["upgrade cost grows x1.6"] = function(expect)
        local a = LaunchMath.upgradeCost(1, 100, 1.6, 1)
        local b = LaunchMath.upgradeCost(2, 100, 1.6, 1)
        expect(a).toEqual(100)
        expect(b).toEqual(160)
    end,
    ["launch speed perfect +15%"] = function(expect)
        expect(LaunchMath.launchSpeed(100, Balance.Timing.PerfectBonus)).toBeCloseTo(115)
    end,
    ["every vehicle has a rarity speed"] = function(expect)
        for _, def in Balance.Vehicles do
            expect(Balance.RarityBaseSpeed[def.rarity] ~= nil).toBeTruthy()
        end
    end,
}
