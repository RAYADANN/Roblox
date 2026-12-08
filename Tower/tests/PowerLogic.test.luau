--!strict
local BalanceConfig = require("../src/shared/data/BalanceConfig")
local PowerLogic = require("../src/shared/util/PowerLogic")

local function within(value: number, target: number, frac: number): boolean
    return math.abs(value - target) <= target * frac
end

return {
    ["requirement matches GDD 5.2 table"] = function(expect)
        local expected = {
            [1] = 30,
            [5] = 216,
            [9] = 1250,
            [10] = 3870,
            [15] = 17300,
            [19] = 99900,
            [20] = 310000,
            [25] = 1390000,
            [29] = 8000000,
            [30] = 24800000,
        }
        for floor, target in expected do
            local req = PowerLogic.floorRequirement(floor)
            if not within(req, target, 0.01) then
                expect(`floor {floor}: {req}`).toEqual(`floor {floor}: ~{target}`)
            end
        end
    end,
    ["fighters grow slower than floors (GDD 3.1)"] = function(expect)
        expect(BalanceConfig.FIGHTER_GROWTH < BalanceConfig.FLOOR_REQ_GROWTH).toBe(true)
        for floor = 4, BalanceConfig.MVP_MAX_FLOOR - 1 do
            local fighterGrowth = PowerLogic.fighterPower("kenta", floor + 1, "normal")
                / PowerLogic.fighterPower("kenta", floor, "normal")
            local reqGrowth = PowerLogic.floorRequirement(floor + 1)
                / PowerLogic.floorRequirement(floor)
            if not PowerLogic.isBossFloor(floor) and not PowerLogic.isBossFloor(floor + 1) then
                expect(fighterGrowth < reqGrowth).toBe(true)
            end
        end
    end,
    ["fighter power formula"] = function(expect)
        -- 60 × 1.3^0 × 0.30 = 18
        expect(PowerLogic.fighterPower("kenta", 1, "normal")).toBeCloseTo(18)
        -- boss floor ×1.5, gold ×2: 60 × 1.3^9 × 2.0 × 2 × 1.5
        expect(PowerLogic.fighterPower("gora", 10, "gold")).toBeCloseTo(
            60 * 1.3 ^ 9 * 2 * 2 * 1.5,
            1e-6
        )
        expect(PowerLogic.fighterPower("unknown", 1, "normal")).toEqual(0)
    end,
    ["starter fighter has fixed power 35"] = function(expect)
        expect(PowerLogic.fighterPower("kenta", 1, "normal", true)).toEqual(35)
    end,
    ["starter beats floor 1 on green"] = function(expect)
        local power = PowerLogic.teamPower(
            { { uid = 1, fighterId = "momo", floor = 1, mutation = "normal", starter = true } },
            0
        )
        expect(PowerLogic.chance(power, PowerLogic.floorRequirement(1))).toEqual("green")
    end,
    ["chance colours"] = function(expect)
        expect(PowerLogic.chance(100, 100)).toEqual("green")
        expect(PowerLogic.chance(80, 100)).toEqual("yellow")
        expect(PowerLogic.chance(76.9, 100)).toEqual("red")
    end,
    ["team slots grow at floors 10 and 20"] = function(expect)
        expect(PowerLogic.teamSlots(0)).toEqual(3)
        expect(PowerLogic.teamSlots(9)).toEqual(3)
        expect(PowerLogic.teamSlots(10)).toEqual(4)
        expect(PowerLogic.teamSlots(20)).toEqual(5)
    end,
    ["best team picks strongest"] = function(expect)
        local team = PowerLogic.bestTeam({
            { uid = 1, fighterId = "kenta", floor = 1, mutation = "normal" },
            { uid = 2, fighterId = "kenta", floor = 5, mutation = "normal" },
            { uid = 3, fighterId = "shiro", floor = 3, mutation = "normal" },
            { uid = 4, fighterId = "momo", floor = 2, mutation = "gold" },
        }, 2)
        expect(#team).toEqual(2)
        expect(team[1].uid).toEqual(3)
        expect(team[2].uid).toEqual(2)
    end,
    ["training multiplies team power"] = function(expect)
        local team = { { uid = 1, fighterId = "kenta", floor = 1, mutation = "normal" } }
        expect(PowerLogic.teamPower(team, 2)).toBeCloseTo(18 * 1.15 ^ 2)
    end,
}
