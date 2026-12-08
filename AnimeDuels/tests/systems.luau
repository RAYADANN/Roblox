--!strict
-- Тесты coder-systems (Lune 0.10): `lune run tests/systems`.
-- Отдельный раннер, т.к. старые тесты starter в init.luau требуют Studio-окружения (script.Parent).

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
	{ name = "CaseLogic", tests = require("./CaseLogic.test") },
	{ name = "ProgressionLogic", tests = require("./ProgressionLogic.test") },
	{ name = "LagHistory", tests = require("./LagHistory.test") },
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
			print(`FAIL {mod.name} > {name}: {tostring(err)}`)
		elseif failMsg then
			failed += 1
			print(`FAIL {mod.name} > {name}: {failMsg}`)
		else
			passed += 1
			print(`ok   {mod.name} > {name}`)
		end
	end
end

print(`\n{passed} passed, {failed} failed`)
if failed > 0 then
	process.exit(1)
end
