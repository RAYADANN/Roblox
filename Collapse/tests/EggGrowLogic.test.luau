--!strict
local EggGrowLogic = require("../src/shared/util/EggGrowLogic")

return {
    ["first plant uses firstSec"] = function(expect)
        expect(EggGrowLogic.durationSec(true, 45, 5, 2)).toEqual(5)
        expect(EggGrowLogic.durationFor(true, 1, "Common", 5, 2)).toEqual(5)
    end,

    ["later plants use base / mult"] = function(expect)
        expect(EggGrowLogic.durationSec(false, 45, 5, 1)).toEqual(45)
        expect(EggGrowLogic.durationSec(false, 45, 5, 2)).toEqual(22.5)
    end,

    ["SAE zone×rarity table"] = function(expect)
        expect(EggGrowLogic.baseDurationSec(1, "Common")).toEqual(12)
        expect(EggGrowLogic.baseDurationSec(1, "Legendary")).toEqual(300)
        expect(EggGrowLogic.baseDurationSec(2, "Rare")).toEqual(50)
        expect(EggGrowLogic.baseDurationSec(3, "Mythic")).toEqual(270)
        expect(EggGrowLogic.baseDurationSec(4, "Secret")).toEqual(6_300)
        expect(EggGrowLogic.baseDurationSec(5, "Prismatic")).toEqual(19_800)
    end,

    ["durationFor applies grow mult"] = function(expect)
        -- Meadow Common 12s / ×2 grow = 6s
        expect(EggGrowLogic.durationFor(false, 1, "Common", 5, 2)).toEqual(6)
    end,
}
