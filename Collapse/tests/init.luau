--!strict
-- Lune test runner. `lune run tests`

local process = require("@lune/process")

type Assertions = {
    toEqual: (expected: any) -> (),
    toBe: (expected: any) -> (),
    toBeTruthy: () -> (),
    toBeFalsy: () -> (),
    toBeCloseTo: (expected: number, tolerance: number?) -> (),
}
type Expect = (value: any) -> Assertions
type TestFn = (Expect) -> ()

local function makeExpect(fail: (msg: string) -> ()): Expect
    return function(value: any): Assertions
        return {
            toEqual = function(expected)
                if value ~= expected then
                    fail(`expected {tostring(expected)}, got {tostring(value)}`)
                end
            end,
            toBe = function(expected)
                if value ~= expected then
                    fail(`expected {tostring(expected)}, got {tostring(value)}`)
                end
            end,
            toBeTruthy = function()
                if not value then
                    fail(`expected truthy, got {tostring(value)}`)
                end
            end,
            toBeFalsy = function()
                if value then
                    fail(`expected falsy, got {tostring(value)}`)
                end
            end,
            toBeCloseTo = function(expected, tolerance)
                local tol = tolerance or 1e-6
                if math.abs(value - expected) > tol then
                    fail(`expected ~{expected} (±{tol}), got {tostring(value)}`)
                end
            end,
        }
    end
end

local MODULES: { { name: string, tests: { [string]: TestFn } } } = {
    { name = "CollapseLogic", tests = require("./CollapseLogic.test") },
    { name = "BrainrotLogic", tests = require("./BrainrotLogic.test") },
    { name = "EggPlaceLogic", tests = require("./EggPlaceLogic.test") },
    { name = "NestLogic", tests = require("./NestLogic.test") },
    { name = "BaseClaimLogic", tests = require("./BaseClaimLogic.test") },
    { name = "HeroBagLogic", tests = require("./HeroBagLogic.test") },
    { name = "DisplayTextLogic", tests = require("./DisplayTextLogic.test") },
    { name = "EggVisualLogic", tests = require("./EggVisualLogic.test") },
    { name = "EggIdleLogic", tests = require("./EggIdleLogic.test") },
    { name = "TreadmillLogic", tests = require("./TreadmillLogic.test") },
    { name = "TreadmillDatabase", tests = require("./TreadmillDatabase.test") },
    { name = "TreadmillBuyLogic", tests = require("./TreadmillBuyLogic.test") },
    { name = "PenIncomeLogic", tests = require("./PenIncomeLogic.test") },
    { name = "OfflineEarningsLiveRate", tests = require("./OfflineEarningsLiveRate.test") },
    { name = "SpeedLogic", tests = require("./SpeedLogic.test") },
    { name = "ZoneLogic", tests = require("./ZoneLogic.test") },
    { name = "HatchMutationLogic", tests = require("./HatchMutationLogic.test") },
    { name = "IndexLogic", tests = require("./IndexLogic.test") },
    { name = "BuyUpgradeLogic", tests = require("./BuyUpgradeLogic.test") },
    { name = "PenRosterLogic", tests = require("./PenRosterLogic.test") },
    { name = "PenUpgradeLogic", tests = require("./PenUpgradeLogic.test") },
    { name = "RewardTrackLogic", tests = require("./RewardTrackLogic.test") },
    { name = "ZoneBannerLogic", tests = require("./ZoneBannerLogic.test") },
    { name = "ZoneRefreshLogic", tests = require("./ZoneRefreshLogic.test") },
    { name = "TutorialGuideLogic", tests = require("./TutorialGuideLogic.test") },
    { name = "BoostOfferLogic", tests = require("./BoostOfferLogic.test") },
    { name = "EggGrowLogic", tests = require("./EggGrowLogic.test") },
    { name = "AssetIdLogic", tests = require("./AssetIdLogic.test") },
    { name = "ZoneStreamLogic", tests = require("./ZoneStreamLogic.test") },
}

local passed, failed = 0, 0
for _, mod in MODULES do
    for name, testFn in mod.tests do
        local failMsg: string? = nil
        local expect = makeExpect(function(m)
            failMsg = m
        end)
        local ok, err = pcall(testFn, expect)
        if not ok then
            failed += 1
            print(`✗ {mod.name} > {name}: {tostring(err)}`)
        elseif failMsg then
            failed += 1
            print(`✗ {mod.name} > {name}: {failMsg}`)
        else
            passed += 1
            print(`✓ {mod.name} > {name}`)
        end
    end
end

print(`\n{passed} passed, {failed} failed`)
if failed > 0 then
    process.exit(1)
end
