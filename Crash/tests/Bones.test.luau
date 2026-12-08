--!strict
--# selene: allow(incorrect_standard_library_use) -- Lune: require по строке
local Balance = require("../src/shared/config/Balance")
local BoneLogic = require("../src/shared/logic/BoneLogic")

local B = Balance.Bones

return {
    ["part -> bone, strong torso hit -> spine"] = function(expect)
        expect(BoneLogic.boneOf("Head", 60, 120)).toEqual("Skull")
        expect(BoneLogic.boneOf("LeftLowerLeg", 60, 120)).toEqual("Leg")
        expect(BoneLogic.boneOf("Right Arm", 60, 120)).toEqual("Arm")
        expect(BoneLogic.boneOf("UpperTorso", 60, 120)).toEqual("Ribs")
        expect(BoneLogic.boneOf("UpperTorso", 130, 120)).toEqual("Spine")
        expect(BoneLogic.boneOf("HumanoidRootPart", 200, 120)).toEqual(nil)
    end,
    ["price with per-run limit (no farming)"] = function(expect)
        expect(BoneLogic.price("Skull", 0, B.Types)).toEqual(B.Types.Skull.coins)
        expect(BoneLogic.price("Skull", 1, B.Types)).toEqual(0)
        local total = 0
        for i = 0, 50 do
            total += BoneLogic.price("Ribs", i, B.Types)
        end
        expect(total).toEqual(math.floor(B.Types.Ribs.coins + 0.5) * B.Types.Ribs.limit)
        expect(BoneLogic.price("Unknown", 0, B.Types)).toEqual(0)
    end,
    ["car part price scales with rarity"] = function(expect)
        local C = Balance.CarParts
        expect(BoneLogic.carPartPrice("Common", C.CoinsPerPart, C.RarityMult)).toEqual(
            C.CoinsPerPart
        )
        expect(BoneLogic.carPartPrice("Secret", C.CoinsPerPart, C.RarityMult)).toEqual(
            C.CoinsPerPart * 6
        )
        expect(
            BoneLogic.carPartPrice("Epic", C.CoinsPerPart, C.RarityMult)
                > BoneLogic.carPartPrice("Rare", C.CoinsPerPart, C.RarityMult)
        ).toBeTruthy()
    end,
    ["deeper zone pays more per bone"] = function(expect)
        local z1 = BoneLogic.price("Arm", 0, B.Types, BoneLogic.zoneMult(1, B.ZoneMult))
        local z2 = BoneLogic.price("Arm", 0, B.Types, BoneLogic.zoneMult(2, B.ZoneMult))
        expect(z2 > z1).toBeTruthy()
        expect(BoneLogic.zoneMult(99, B.ZoneMult)).toEqual(B.ZoneMult[#B.ZoneMult])
        expect(BoneLogic.price("Arm", 4, B.Types, 10)).toEqual(0)
    end,
    ["bone price grows with impact speed, clamped"] = function(expect)
        local I = Balance.Bones.Impact
        local slow = BoneLogic.impactMult(I.RefSpeed, I)
        local fast = BoneLogic.impactMult(200, I)
        expect(slow).toBeCloseTo(1)
        expect(fast > slow).toBeTruthy()
        local L = Balance.Bones.Launch
        -- v3: (speed/55)^0.5 — Mythic 204 ≈ ×1.93, тележка 55 = ×1
        expect(BoneLogic.impactMult(55, L)).toBeCloseTo(1)
        expect(BoneLogic.impactMult(204, L)).toBeCloseTo(math.sqrt(204 / 55), 1e-6)
        expect(BoneLogic.impactMult(5, I)).toEqual(I.Min)
        expect(BoneLogic.impactMult(99999, I)).toEqual(I.Max)
        local T = Balance.Bones.Types
        expect(BoneLogic.price("Ribs", 0, T, 1, fast)).toEqual(
            math.floor(T.Ribs.coins * fast + 0.5)
        )
    end,
    ["combo chain within window, steps x1.5 x2 x3 (v3), crit"] = function(expect)
        local C = Balance.BoneCombo
        expect(BoneLogic.chainNext(4, 10, 10.9, C.Window)).toEqual(5)
        expect(BoneLogic.chainNext(4, 10, 11.5, C.Window)).toEqual(1)
        expect(BoneLogic.comboMult(1, C.Steps)).toEqual(1)
        expect(BoneLogic.comboMult(3, C.Steps)).toEqual(1.5)
        expect(BoneLogic.comboMult(5, C.Steps)).toEqual(2)
        expect(BoneLogic.comboMult(20, C.Steps)).toEqual(3)
        expect(BoneLogic.isCrit(C.CritImpact, C.CritImpact)).toBeTruthy()
        expect(BoneLogic.isCrit(C.CritImpact - 1, C.CritImpact)).toBeFalsy()
    end,
}
