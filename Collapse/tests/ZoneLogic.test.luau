--!strict
local SpeedConfig = require("../src/shared/data/SpeedConfig")
local SpeedLogic = require("../src/shared/util/SpeedLogic")
local ZoneConfig = require("../src/shared/data/ZoneConfig")
local ZoneLogic = require("../src/shared/util/ZoneLogic")

-- Mirror CollapseConfig.BaseFrontSpeed (avoid requiring CollapseConfig — uses Color3).
local BASE_FRONT = 9

local function walkFromPower(power: number): number
    return SpeedLogic.walkSpeedFromPower(
        power,
        SpeedConfig.MinWalkSpeed,
        SpeedConfig.MaxWalkSpeed,
        SpeedConfig.PowerHalfLife
    )
end

local function balance(zoneIndex: number)
    return ZoneLogic.getBalance(
        ZoneConfig.Zones,
        zoneIndex,
        ZoneConfig.DefaultRecommendedSpeedPower,
        ZoneConfig.DefaultName,
        BASE_FRONT,
        ZoneConfig.FrontToRecommendedWalkRatio,
        walkFromPower
    )
end

return {
    ["meetsRecommended at/above hint"] = function(expect)
        expect(ZoneLogic.meetsRecommended(0, 0)).toEqual(true)
        expect(ZoneLogic.meetsRecommended(900, 900)).toEqual(true)
        expect(ZoneLogic.meetsRecommended(899, 900)).toEqual(false)
    end,

    ["getBalance falls back"] = function(expect)
        local bal = balance(99)
        expect(bal.RecommendedSpeedPower).toEqual(0)
        expect(bal.Name).toEqual(ZoneConfig.DefaultName)
        expect(balance(1).Name).toEqual("Meadow")
        expect(balance(5).Name).toEqual("Void")
        expect(balance(5).RecommendedSpeedPower).toEqual(ZoneConfig.Zones[5].RecommendedSpeedPower)
    end,

    ["CollapseSpeed derived from RecommendedSpeedPower"] = function(expect)
        local bal = balance(1)
        local power1 = ZoneConfig.Zones[1].RecommendedSpeedPower
        local expected = (walkFromPower(power1) * ZoneConfig.FrontToRecommendedWalkRatio) / BASE_FRONT
        expect(bal.CollapseSpeed).toBeCloseTo(expected, 1e-6)

        local bal5 = balance(5)
        local power5 = ZoneConfig.Zones[5].RecommendedSpeedPower
        local expected5 = (walkFromPower(power5) * ZoneConfig.FrontToRecommendedWalkRatio)
            / BASE_FRONT
        expect(bal5.CollapseSpeed).toBeCloseTo(expected5, 1e-6)
        expect(bal5.CollapseSpeed > bal.CollapseSpeed).toEqual(true)
    end,

    ["front tracks recommended walk by ratio"] = function(expect)
        for zoneIndex, _ in ZoneConfig.Zones do
            local bal = balance(zoneIndex)
            local front = ZoneLogic.frontSpeed(BASE_FRONT, bal.CollapseSpeed)
            local walk = walkFromPower(bal.RecommendedSpeedPower)
            expect(front).toBeCloseTo(walk * ZoneConfig.FrontToRecommendedWalkRatio, 1e-4)
        end
    end,
}
