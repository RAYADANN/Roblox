--!strict
--# selene: allow(incorrect_standard_library_use) -- Lune: require по строке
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

local MODULES: { { name: string, tests: { [string]: TestFn } } } = {
    { name = "LaunchMath", tests = require("./LaunchMath.test") },
    { name = "DriveProfile", tests = require("./DriveProfile.test") },
    { name = "TimingLogic", tests = require("./TimingLogic.test") },
    { name = "StopDetector", tests = require("./StopDetector.test") },
    { name = "ComboImpact", tests = require("./ComboImpact.test") },
    { name = "DepthValidation", tests = require("./DepthValidation.test") },
    { name = "CaseLogic", tests = require("./CaseLogic.test") },
    { name = "Economy", tests = require("./Economy.test") },
    { name = "Bones", tests = require("./Bones.test") },
    { name = "Shop", tests = require("./Shop.test") },
    { name = "Progress", tests = require("./Progress.test") },
    { name = "Monet", tests = require("./Monet.test") },
    { name = "Rewards", tests = require("./Rewards.test") },
    { name = "Ambient", tests = require("./Ambient.test") },
    { name = "Ability", tests = require("./Ability.test") },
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
