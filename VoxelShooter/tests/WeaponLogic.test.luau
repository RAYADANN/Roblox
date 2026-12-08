return {
    ["headshot is lethal from full health"] = function(expect)
        local WeaponLogic = require("@shared/util/WeaponLogic")
        local damage = WeaponLogic.damageForZone("head")
        expect(WeaponLogic.isLethal(WeaponLogic.applyDamage(100, damage))).toBe(true)
    end,
    ["body shot leaves health"] = function(expect)
        local WeaponLogic = require("@shared/util/WeaponLogic")
        local damage = WeaponLogic.damageForZone("body")
        expect(WeaponLogic.applyDamage(100, damage)).toBe(66)
    end,
    ["head part name is a head zone"] = function(expect)
        local WeaponLogic = require("@shared/util/WeaponLogic")
        expect(WeaponLogic.zoneFromPart("Head")).toBe("head")
        expect(WeaponLogic.zoneFromPart("UpperTorso")).toBe("body")
    end,
    ["origin past the slack is rejected"] = function(expect)
        local WeaponLogic = require("@shared/util/WeaponLogic")
        expect(WeaponLogic.isOriginSane(8)).toBe(true)
        expect(WeaponLogic.isOriginSane(8.1)).toBe(false)
    end,
}
