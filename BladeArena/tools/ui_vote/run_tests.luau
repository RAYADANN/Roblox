-- ui-vote: прогон только VoteLogic/CaseLogic (общий tests/init падает на RebirthLogic шаблона — не наша зона)
local fails = 0
local function expect(v)
	local function f(msg) fails += 1; print("  FAIL: " .. msg) end
	return {
		toEqual = function(x) if v ~= x then f(`expected {tostring(x)}, got {tostring(v)}`) end end,
		toBe = function(x) if v ~= x then f(`expected {tostring(x)}, got {tostring(v)}`) end end,
		toBeTruthy = function() if not v then f("expected truthy") end end,
		toBeFalsy = function() if v then f("expected falsy") end end,
		toBeCloseTo = function(x, t) if math.abs(v - x) > (t or 1e-6) then f(`expected ~{x}, got {v}`) end end,
	}
end
for _, name in { "VoteLogic", "CaseLogic" } do
	local tests = require(`../../tests/{name}.test`)
	local n = 0
	for tname, fn in tests do
		n += 1
		local ok, err = pcall(fn, expect)
		if not ok then fails += 1; print(`  ERROR {tname}: {err}`) end
	end
	print(`{name}: {n} tests`)
end
print(if fails == 0 then "ALL OK" else `FAILS: {fails}`)
