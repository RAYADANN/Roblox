--!strict
-- RebirthService (coder-systems): перерождение (GDD §8). Цена: деньги + жертва питомцев нужной редкости из обычных
-- дропов (Robux-питомцы и лутбоксы не участвуют никогда [Утверждено]). Остальное остаётся.
-- Награда: множитель денег (RebirthConfig.Mult), +10 с защиты кнопкой (DataService.ProtectSeconds).
-- Rebirth.slots пусто → сервер сам берёт самых дешёвых подходящих (по доходу).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetConfig = require(Shared:WaitForChild("PetConfig"))
local RebirthConfig = require(Shared:WaitForChild("RebirthConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local BaseService = require(script.Parent:WaitForChild("BaseService"))
local Notifier = require(script.Parent:WaitForChild("Notifier"))
local RateLimit = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("RateLimit"))

local RebirthService = {}

local function eligible(it: DataService.Item, rarity: string): boolean
	if it.Kind ~= "Pet" or it.Robux or it.Carried then
		return false
	end
	local p = PetConfig.ById[it.Pet]
	return p ~= nil and not p.Exclusive and p.Rarity == rarity
end

-- Выбрать места под жертву. chosen — выбор игрока (может быть пустым). → список мест или nil + причина.
function RebirthService.Pick(d: DataService.Data, need: RebirthConfig.Level, chosen: { number }): ({ number }?, string?)
	local used: { [number]: boolean } = {}
	local out = {}
	for _, req in need.Pets do
		local cands = {}
		for _, s in chosen do
			local it = d.Items[tostring(s)]
			if it and not used[s] and eligible(it, req.Rarity) then
				table.insert(cands, { slot = s, value = -1 })
			end
		end
		for k, it in d.Items do
			local s = tonumber(k) :: number
			if not used[s] and not table.find(chosen, s) and eligible(it, req.Rarity) then
				table.insert(cands, { slot = s, value = PetConfig.Income(it.Pet, it.Level, it.Mutation) })
			end
		end
		table.sort(cands, function(a, b)
			return a.value < b.value
		end)
		if #cands < req.Count then
			return nil, ("Need %d %s pets"):format(req.Count, req.Rarity)
		end
		for i = 1, req.Count do
			used[cands[i].slot] = true
			table.insert(out, cands[i].slot)
		end
	end
	return out, nil
end

function RebirthService.Rebirth(player: Player, chosen: { number })
	local d = DataService.Get(player)
	if not d then
		return
	end
	local need = RebirthConfig.Next(d.Rebirths)
	if not need then
		Notifier.Tell(player, "Info", "Max rebirth reached!")
		return
	end
	local slots, why = RebirthService.Pick(d, need, chosen)
	if not slots then
		Notifier.Error(player, why or "Requirements not met")
		return
	end
	if not EconomyService.TrySpend(player, need.Cash) then
		return
	end
	for _, s in slots do
		BaseService.RemoveItem(player, s)
	end
	DataService.Mutate(player, function(data)
		data.Rebirths += 1
	end)
	local n = d.Rebirths
	Net.RebirthDone.Fire(player, { rebirths = n, cashMult = RebirthConfig.Mult(n) })
	Notifier.Announce("Rebirth", player)
	BaseService.RefreshPlayer(player)
end

function RebirthService.Start()
	Net.Rebirth.On(function(player, v)
		if RateLimit.Allow(player, "Rebirth", 1) then
			RebirthService.Rebirth(player, v.slots)
		end
	end)
end

return RebirthService
