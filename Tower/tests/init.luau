--!strict
-- Лёгкий тест-раннер под Lune. Запуск: `lune run tests`.
-- Добавляя новый *.test.luau — допиши его в реестр MODULES ниже.
-- Deep-сравнение таблиц НЕ делается: сравнивай примитивы (числа/строки/bool).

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

-- Template tests for RebirthLogic, UpgradeLogic, buildHudPayload, HapticLogic and QualityLogic
-- are left out: those modules use script.Parent and do not load under Lune (template issue).
local MODULES: { { name: string, tests: { [string]: TestFn } } } = {
    { name = "PowerLogic", tests = require("./PowerLogic.test") },
    { name = "RecruitLogic", tests = require("./RecruitLogic.test") },
    { name = "FightLogic", tests = require("./FightLogic.test") },
    { name = "EconomyLogic", tests = require("./EconomyLogic.test") },
    { name = "RosterLogic", tests = require("./RosterLogic.test") },
    { name = "PlayerAttributeSync", tests = require("./PlayerAttributeSync.test") },
    { name = "TutorialLogic", tests = require("./TutorialLogic.test") },
    { name = "TutorialFocusLogic", tests = require("./TutorialFocusLogic.test") },
    { name = "PlotOwnership", tests = require("./PlotOwnership.test") },
    { name = "ContentRoots", tests = require("./ContentRoots.test") },
    { name = "ColorSheenLogic", tests = require("./ColorSheenLogic.test") },
    { name = "RarityShineLogic", tests = require("./RarityShineLogic.test") },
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
