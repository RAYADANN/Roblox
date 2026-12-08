--!strict
local EggVisualLogic = require("../src/shared/util/EggVisualLogic")

return {
    ["templateName maps zone to EggN"] = function(expect)
        expect(EggVisualLogic.templateName(1)).toEqual("Egg1")
        expect(EggVisualLogic.templateName(5)).toEqual("Egg5")
        expect(EggVisualLogic.templateName(99)).toEqual("Egg5")
        expect(EggVisualLogic.templateName(0)).toEqual("Egg1")
    end,

    ["zoneFolderName is numeric string"] = function(expect)
        expect(EggVisualLogic.zoneFolderName(3)).toEqual("3")
        expect(EggVisualLogic.zoneFolderName(99)).toEqual("5")
    end,

    ["restPose packs eulers"] = function(expect)
        local rest = EggVisualLogic.restPose(1.5, 0.25, -0.1)
        expect(rest.rx).toEqual(1.5)
        expect(rest.ry).toEqual(0.25)
        expect(rest.rz).toEqual(-0.1)
    end,

    ["pickLooks returns unique shuffled subset"] = function(expect)
        local seq = { 0.9, 0.1, 0.5, 0.2, 0.7 }
        local i = 0
        local looks = EggVisualLogic.pickLooks(3, function()
            i += 1
            return seq[((i - 1) % #seq) + 1]
        end)
        expect(#looks).toEqual(3)
        local seen: { [string]: boolean } = {}
        for _, name in looks do
            expect(seen[name]).toEqual(nil)
            seen[name] = true
            local ok = false
            for _, known in EggVisualLogic.LOOK_ORDER do
                if known == name then
                    ok = true
                    break
                end
            end
            expect(ok).toEqual(true)
        end
    end,

    ["pickLook stays in LOOK_ORDER"] = function(expect)
        local name = EggVisualLogic.pickLook(function()
            return 0.99
        end)
        expect(name).toEqual(EggVisualLogic.LOOK_ORDER[#EggVisualLogic.LOOK_ORDER])
    end,
}
