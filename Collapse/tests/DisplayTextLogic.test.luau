--!strict
local DisplayTextLogic = require("../src/shared/util/DisplayTextLogic")

return {
    ["titleCase capitalizes"] = function(expect)
        expect(DisplayTextLogic.titleCase("epic")).toEqual("Epic")
        expect(DisplayTextLogic.titleCase("LEGENDARY")).toEqual("Legendary")
        expect(DisplayTextLogic.titleCase("Gold")).toEqual("Gold")
    end,

    ["rarityLabel defaults Common"] = function(expect)
        expect(DisplayTextLogic.rarityLabel(nil)).toEqual("Common")
        expect(DisplayTextLogic.rarityLabel("")).toEqual("Common")
        expect(DisplayTextLogic.rarityLabel("uncommon")).toEqual("Uncommon")
    end,

    ["mutationLabel defaults Normal"] = function(expect)
        expect(DisplayTextLogic.mutationLabel(nil)).toEqual("Normal")
        expect(DisplayTextLogic.mutationLabel("lava")).toEqual("Lava")
    end,
}
