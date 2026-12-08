--!strict
-- Чистая логика кейсов (без game API — тестируется Lune). Клиент использует itemChances для показа шансов.

export type Tier = { rarity: string, weight: number, items: { string } }
export type CaseDef = { tiers: { Tier } }

local CaseLogic = {}

local function totalWeight(def: CaseDef): number
	local sum = 0
	for _, tier in def.tiers do
		if tier.weight > 0 and #tier.items > 0 then
			sum += tier.weight
		end
	end
	return sum
end

-- Шанс каждого предмета (0..1). Сумма = 1.
function CaseLogic.itemChances(def: CaseDef): { [string]: number }
	local out: { [string]: number } = {}
	local sum = totalWeight(def)
	if sum <= 0 then
		return out
	end
	for _, tier in def.tiers do
		if tier.weight > 0 and #tier.items > 0 then
			local each = tier.weight / sum / #tier.items
			for _, item in tier.items do
				out[item] = (out[item] or 0) + each
			end
		end
	end
	return out
end

-- roll01 — число в [0, 1) (на сервере Random.new():NextNumber()). Возвращает id предмета и редкость.
function CaseLogic.roll(def: CaseDef, roll01: number): (string?, string?)
	local sum = totalWeight(def)
	if sum <= 0 then
		return nil, nil
	end
	local x = math.clamp(roll01, 0, 0.999999) * sum
	local acc = 0
	for _, tier in def.tiers do
		if tier.weight > 0 and #tier.items > 0 then
			acc += tier.weight
			if x < acc then
				local local01 = (x - (acc - tier.weight)) / tier.weight
				local idx = math.floor(local01 * #tier.items) + 1
				return tier.items[math.clamp(idx, 1, #tier.items)], tier.rarity
			end
		end
	end
	local last = def.tiers[#def.tiers]
	return last.items[#last.items], last.rarity
end

return CaseLogic
