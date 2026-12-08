--!strict
-- Read-only static game data for V2 screens (vehicle catalogue, zone depth bands, rebirth
-- table). It comes from the shared config (ReplicatedStorage.shared.config.Balance), which
-- the coder owns; UI only reads it. Everything per-player still comes from ClientStore.
-- If the config is missing (stripped place) the helpers return empty data and screens show
-- their empty states.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Util = require(script.Parent.Util)

local Data = {}

local Balance: any = nil
do
    local shared = ReplicatedStorage:FindFirstChild("shared")
    local cfg = shared and shared:FindFirstChild("config")
    local mod = cfg and cfg:FindFirstChild("Balance")
    if mod then
        local ok, res = pcall(require, mod)
        if ok then
            Balance = res
        end
    end
end
Data.Balance = Balance

export type VehicleInfo = { id: string, name: string, rarity: string, case: string, profile: string }

-- vehicleId -> { name, rarity, case, profile }
function Data.vehicle(id: string): VehicleInfo?
    local v = Balance and Balance.Vehicles and Balance.Vehicles[id]
    if not v then
        return nil
    end
    return { id = id, name = v.displayName, rarity = v.rarity, case = v.case, profile = v.profile }
end

-- 6 vehicle ids of a case, in profile order.
function Data.caseVehicles(caseId: string): { string }
    local list = Balance and Balance.CaseVehicles and Balance.CaseVehicles[caseId]
    return if list then list else {}
end

function Data.caseOrder(): { string }
    return if Balance then Balance.CASE_ORDER else {}
end

function Data.caseName(caseId: string): string
    local c = Balance and Balance.Cases and Balance.Cases[caseId]
    return if c then c.displayName else caseId
end

function Data.caseRarity(caseId: string): string
    local c = Balance and Balance.Cases and Balance.Cases[caseId]
    return if c then c.rarity else "Common"
end

-- Case that sells a rarity (Need-a-ride -> shop focus).
function Data.caseOfRarity(rarity: string): string?
    return Balance and Balance.CaseOfRarity and Balance.CaseOfRarity[rarity] or nil
end

-- Zone depth band in metres (1 stud = 1 m in v3).
function Data.zoneBand(index: number): (number, number)
    local z = Balance and Balance.Zones and Balance.Zones[index]
    if not z then
        return (index - 1) * 300, index * 300
    end
    return z.topDepth, z.bottomDepth
end

function Data.zoneCount(): number
    return if Balance and Balance.Zones then #Balance.Zones else 8
end

-- Rebirth r (1-based): its cost, the money multiplier after it, Drill rank, case it unlocks.
function Data.rebirthInfo(
    r: number
): { cost: number?, mult: number, drill: number, unlocksCase: string? }
    local R = Balance and Balance.Rebirth
    if not R then
        return { cost = nil, mult = 1, drill = 0 }
    end
    local drill = 0
    for at, d in R.Drill do
        if r >= at then
            drill = math.max(drill, d)
        end
    end
    local unlocks: string? = nil
    for _, id in Balance.CASE_ORDER do
        if Balance.Cases[id].rebirthRequired == r and r > 0 then
            unlocks = id
        end
    end
    return {
        cost = R.Costs[r],
        mult = 1 + R.MoneyPerRebirth * r,
        drill = drill,
        unlocksCase = unlocks,
    }
end

-- First rebirth >= r that grants Drill, and the rank it gives.
function Data.nextDrill(r: number): (number?, number?)
    local R = Balance and Balance.Rebirth
    if not R then
        return nil, nil
    end
    local best: number? = nil
    for at in R.Drill do
        if at >= r and (best == nil or at < best) then
            best = at
        end
    end
    return best, if best then R.Drill[best] else nil
end

-- Next case locked behind a rebirth > r.
function Data.nextCaseUnlock(r: number): (string?, number?)
    if not Balance then
        return nil, nil
    end
    local best, at = nil, nil
    for _, id in Balance.CASE_ORDER do
        local need = Balance.Cases[id].rebirthRequired
        if need > r and (at == nil or need < at) then
            best, at = id, need
        end
    end
    return best, at
end

function Data.rebirthRequireZone(): number
    return Balance and Balance.Rebirth and Balance.Rebirth.RequireZone or 4
end

function Data.indexBonus(): (number, number)
    local I = Balance and Balance.Index
    return if I then I.PerVehicle else 0.02, if I then I.PerSet else 0.1
end

-- Short money for small chips: 1,250 / 350K / 1.5M / 2.5B.
function Data.short(n: number): string
    local a = math.abs(n)
    local function fmt(v: number, suf: string): string
        local s = if v >= 100 or v == math.floor(v)
            then tostring(math.floor(v))
            else string.format("%.1f", v)
        s = string.gsub(s, "%.0$", "")
        return s .. suf
    end
    if a >= 1e12 then
        return fmt(n / 1e12, "T")
    elseif a >= 1e9 then
        return fmt(n / 1e9, "B")
    elseif a >= 1e6 then
        return fmt(n / 1e6, "M")
    elseif a >= 1e5 then
        return fmt(n / 1e3, "K")
    end
    return Util.commas(n)
end

-- Odds percent: 78% / 5% / 0.5%.
function Data.pct(f: number): string
    local p = f * 100
    if p >= 1 or p == 0 then
        return tostring(math.floor(p + 0.5)) .. "%"
    end
    return string.format("%.1f%%", p)
end

-- "A" / "AN" for "NEED A/AN <RARITY> RIDE".
function Data.article(word: string): string
    return if string.find(string.lower(string.sub(word, 1, 1)), "[aeiou]") then "AN" else "A"
end

-- Live garage cash register amount (contracts §27 / coder report §4).
function Data.registerNow(cashRegister: number?, incomePerSec: number?, registerAt: number?): number
    local base = cashRegister or 0
    local inc = incomePerSec or 0
    local at = registerAt or 0
    if inc <= 0 or at <= 0 then
        return base
    end
    return base + inc * math.max(0, workspace:GetServerTimeNow() - at)
end

return Data
