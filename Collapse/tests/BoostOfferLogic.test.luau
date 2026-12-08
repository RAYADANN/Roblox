--!strict
local BoostOfferLogic = require("../src/shared/util/BoostOfferLogic")

return {
    ["railUnlockSec is 3 minutes"] = function(expect)
        expect(BoostOfferLogic.railUnlockSec()).toEqual(180)
    end,

    ["railUnlocked after elapsed"] = function(expect)
        expect(BoostOfferLogic.railUnlocked(0)).toEqual(false)
        expect(BoostOfferLogic.railUnlocked(179)).toEqual(false)
        expect(BoostOfferLogic.railUnlocked(180)).toEqual(true)
        expect(BoostOfferLogic.railUnlocked(999)).toEqual(true)
    end,
}
