--!strict
-- PetService (coder-systems): улучшение питомцев (уровень → доход, GDD §8) и продажа (освободить место —
-- [Решение coder], в GDD нет: без неё база 10 мест забивается и прогресс встаёт; вопрос Daniil).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetConfig = require(Shared:WaitForChild("PetConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local BaseService = require(script.Parent:WaitForChild("BaseService"))
local Notifier = require(script.Parent:WaitForChild("Notifier"))
local RateLimit = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("RateLimit"))

local PetService = {}

-- Свой питомец на месте slot (не в руках вора). → item или nil
local function ownPet(player: Player, slot: number): DataService.Item?
	local d = DataService.Get(player)
	local it = d and d.Items[tostring(slot)]
	if it and it.Kind == "Pet" and not it.Carried then
		return it
	end
	return nil
end

function PetService.Upgrade(player: Player, slot: number)
	local it = ownPet(player, slot)
	if not it then
		return
	end
	local cost = PetConfig.UpgradeCost(it.Pet, it.Level)
	if not cost then
		Notifier.Tell(player, "Info", "This pet is max level!")
		return
	end
	if not EconomyService.TrySpend(player, cost) then
		return
	end
	local level = it.Level
	DataService.Mutate(player, function(d)
		local cur = d.Items[tostring(slot)]
		if cur and cur.Kind == "Pet" and cur.Level == level then
			cur.Level += 1
		end
	end)
	Notifier.Tell(player, "Success", ("%s is now level %d!"):format(PetConfig.ById[it.Pet].Name, level + 1))
	BaseService.RefreshPlayer(player)
end

function PetService.Sell(player: Player, slot: number)
	local it = ownPet(player, slot)
	if not it then
		return
	end
	local price = PetConfig.SellPrice(it.Pet, it.Level, it.Mutation)
	BaseService.RemoveItem(player, slot)
	EconomyService.AddCash(player, price)
	Notifier.Tell(player, "Cash", ("Sold %s for %s"):format(PetConfig.ById[it.Pet].Name, Notifier.Money(price)))
end

function PetService.Start()
	Net.UpgradePet.On(function(player, v)
		if RateLimit.Allow(player, "UpgradePet", EconomyConfig.RequestInterval) then
			PetService.Upgrade(player, v.slot)
		end
	end)
	Net.SellPet.On(function(player, v)
		if RateLimit.Allow(player, "SellPet", EconomyConfig.RequestInterval) then
			PetService.Sell(player, v.slot)
		end
	end)
end

return PetService
