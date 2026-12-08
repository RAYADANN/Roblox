--!strict
local RecruitLogic = require("../src/shared/util/RecruitLogic")

local function seq(values: { number }): () -> number
    local i = 0
    return function()
        i += 1
        return values[((i - 1) % #values) + 1]
    end
end

local function lcg(seed: number): () -> number
    local state = seed
    return function()
        state = (state * 1103515245 + 12345) % 2147483648
        return state / 2147483648
    end
end

return {
    ["table key by floor position"] = function(expect)
        expect(RecruitLogic.tableKey(1)).toEqual("early")
        expect(RecruitLogic.tableKey(3)).toEqual("early")
        expect(RecruitLogic.tableKey(4)).toEqual("mid")
        expect(RecruitLogic.tableKey(7)).toEqual("late")
        expect(RecruitLogic.tableKey(10)).toEqual("boss")
        expect(RecruitLogic.tableKey(13)).toEqual("early")
        expect(RecruitLogic.tableKey(99)).toBe(nil)
    end,
    ["rarity table sums to 1"] = function(expect)
        for _, floor in { 1, 5, 8, 10 } do
            local tbl = RecruitLogic.rarityTable(floor) :: any
            local sum = 0
            for _, v in tbl do
                sum += v
            end
            expect(sum).toBeCloseTo(1, 1e-9)
        end
    end,
    ["luck scales rare chances"] = function(expect)
        local tbl = RecruitLogic.rarityTable(5, 1.5) :: any
        expect(tbl.epic).toBeCloseTo(0.135, 1e-9)
        expect(tbl.common).toBeCloseTo(1 - 0.45 - 0.135 - 0.015, 1e-9)
    end,
    ["low roll gives rarest available"] = function(expect)
        -- floor 10 boss table: mythic 2% → roll 0.01 lands on mythic = Gora
        local r = RecruitLogic.roll(10, seq({ 0.01, 0.5, 0.99 })) :: any
        expect(r.rarity).toEqual("mythic")
        expect(r.fighterId).toEqual("gora")
        expect(r.mutation).toEqual("normal")
    end,
    ["high roll gives common"] = function(expect)
        local r = RecruitLogic.roll(1, seq({ 0.99, 0.0, 0.99 })) :: any
        expect(r.rarity).toEqual("common")
        expect(r.fighterId).toEqual("kenta")
    end,
    ["mutation roll thresholds"] = function(expect)
        expect(RecruitLogic.rollMutation(seq({ 0.001 }))).toEqual("celestial")
        expect(RecruitLogic.rollMutation(seq({ 0.01 }))).toEqual("shadow")
        expect(RecruitLogic.rollMutation(seq({ 0.05 }))).toEqual("gold")
        expect(RecruitLogic.rollMutation(seq({ 0.5 }))).toEqual("normal")
    end,
    ["floor 1 distribution is close to 80/18/2"] = function(expect)
        local rand = lcg(42)
        local counts = { common = 0, rare = 0, epic = 0 } :: { [string]: number }
        local n = 20000
        for _ = 1, n do
            local r = RecruitLogic.rollRarity(1, rand) :: string
            counts[r] = (counts[r] or 0) + 1
        end
        expect(math.abs(counts.common / n - 0.80) < 0.02).toBe(true)
        expect(math.abs(counts.rare / n - 0.18) < 0.02).toBe(true)
        expect(math.abs(counts.epic / n - 0.02) < 0.01).toBe(true)
    end,
}
