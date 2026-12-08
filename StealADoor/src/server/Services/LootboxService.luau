--!strict
-- LootboxService (coder-systems): лутбоксы и распаковка (GDD §6).
--   GiveLootbox — API для coder-core (вынес лутбокс из мира): кладёт на свободное место, база полна → очередь Pending.
--   Таймер серверный (ReadyAt, unix), не сбрасывается при краже [Утверждено]. Готовый лутбокс на месте базы
--   (не в руках вора) распаковывается сам: розыгрыш питомца мира (4 базовых + 2 старших; вес старших × удача двери ×
--   x2 Luck сервера) и мутации. Офлайн: готовые распакуются при следующем входе (игрок увидит вау-кадр).
--   Редкие (RarityConfig.Announce) — ServerAnnouncement всем.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetConfig = require(Shared:WaitForChild("PetConfig"))
local RarityConfig = require(Shared:WaitForChild("RarityConfig"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local BaseService = require(script.Parent:WaitForChild("BaseService"))
local Notifier = require(script.Parent:WaitForChild("Notifier"))

local LootboxService = {}

local rng = Random.new()
local CHECK_EVERY = 0.5

local function now(): number
	return workspace:GetServerTimeNow()
end

-- x2 Luck сервера (MonetizationService ставит атрибут workspace.ServerLuckUntil).
function LootboxService.LuckMult(): number
	local untilAt = tonumber(workspace:GetAttribute("ServerLuckUntil")) or 0
	return if untilAt > now() then MonetizationConfig.ServerLuck.Mult else 1
end

-- Розыгрыш питомца мира. → petId, mutation
function LootboxService.Roll(world: string, door: string): (string, string)
	local pets = PetConfig.ByWorld[world]
	local luck = LootboxService.LuckMult()
	local highMult = (RarityConfig.DoorLuck[door] or 1) * luck
	local total = 0
	for _, p in pets do
		total += p.Weight * (if p.High then highMult else 1)
	end
	local pick = rng:NextNumber() * total
	local chosen = pets[1]
	for _, p in pets do
		pick -= p.Weight * (if p.High then highMult else 1)
		if pick <= 0 then
			chosen = p
			break
		end
	end
	local mutation = "None"
	for i = #PetConfig.Mutations, 1, -1 do -- от самой редкой
		local m = PetConfig.Mutations[i]
		if rng:NextNumber() < m.Chance * luck then
			mutation = m.Id
			break
		end
	end
	return chosen.Id, mutation
end

-- API для coder-core. → (placed, slot): placed = false → база полна, лутбокс в очереди (не потерян) или ошибка данных.
function LootboxService.GiveLootbox(player: Player, worldId: string, doorRarity: string): (boolean, number?)
	if not PetConfig.ByWorld[worldId] or not RarityConfig.IsDoor(doorRarity) then
		warn("[Lootbox] bad GiveLootbox args", worldId, doorRarity)
		return false, nil
	end
	if not DataService.Get(player) then
		return false, nil
	end
	local slot = BaseService.PlaceItem(player, {
		Kind = "Lootbox",
		Pet = "",
		Level = 1,
		Mutation = "None",
		Robux = false,
		World = worldId,
		Door = doorRarity,
		ReadyAt = now() + (RarityConfig.UnpackSeconds[doorRarity] or 60),
	})
	return slot ~= nil, slot
end

-- Мгновенная распаковка (product SkipUnpack). slot = 0 → лутбокс с самым долгим таймером. → true, если было что ускорить.
function LootboxService.Skip(player: Player, slot: number): boolean
	local d = DataService.Get(player)
	if not d then
		return false
	end
	local key: string? = nil
	if slot > 0 then
		local it = d.Items[tostring(slot)]
		if it and it.Kind == "Lootbox" and not it.Carried then
			key = tostring(slot)
		end
	end
	if not key then
		local longest = now()
		for k, it in d.Items do
			if it.Kind == "Lootbox" and not it.Carried and it.ReadyAt > longest then
				key, longest = k, it.ReadyAt
			end
		end
	end
	if not key then
		return false
	end
	DataService.Mutate(player, function(data)
		data.Items[key :: string].ReadyAt = 0
	end)
	return true
end

-- Есть ли у игрока лутбокс, который можно ускорить (MonetizationService — до показа окна покупки).
function LootboxService.HasPending(player: Player): boolean
	local d = DataService.Get(player)
	if d then
		for _, it in d.Items do
			if it.Kind == "Lootbox" and not it.Carried and it.ReadyAt > now() then
				return true
			end
		end
	end
	return false
end

local function unpackReady(player: Player)
	local d = DataService.Get(player)
	local base = BaseService.GetBase(player)
	if not d or not base then
		return
	end
	local t = now()
	for key, it in d.Items do
		if it.Kind == "Lootbox" and not it.Carried and it.ReadyAt <= t then
			local world = it.World
			local petId, mutation = LootboxService.Roll(world, it.Door)
			DataService.Mutate(player, function(data)
				local pet: DataService.Item = { Kind = "Pet", Pet = petId, Level = 1, Mutation = mutation, Robux = false, World = "", Door = "", ReadyAt = 0 }
				data.Items[key] = pet
				DataService.RecordIndex(data, pet)
				data.Stats.Unpacked += 1
			end)
			local pet = PetConfig.ById[petId]
			Net.Unpacked.Fire(player, {
				base = base,
				slot = tonumber(key) :: number,
				pet = petId,
				rarity = pet.Rarity :: any,
				mutation = mutation :: any,
				world = world :: any,
			})
			local info = RarityConfig.ById[pet.Rarity]
			if (info and info.Announce) or mutation == "Crystal" then
				Notifier.Announce("Unpack", player, petId, mutation)
			end
			BaseService.RefreshPlayer(player)
		end
	end
end

function LootboxService.Start()
	task.spawn(function()
		while true do
			task.wait(CHECK_EVERY)
			for _, p in Players:GetPlayers() do
				local ok, err = pcall(function()
					unpackReady(p)
					return true
				end)
				if not ok then
					warn("[Lootbox] unpack failed", p.Name, err)
				end
			end
		end
	end)
end

return LootboxService
