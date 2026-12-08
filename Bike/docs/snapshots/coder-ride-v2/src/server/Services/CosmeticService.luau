--!strict
-- CosmeticService (coder-systems v3): инвентарь кастомизации (CosmeticConfig) — покупка за Cash, надеть/снять,
-- кастом доски, и показ на персонаже (сервер → видно всем):
--   * экипировка райдера → Util/Gear (Accessory из ReplicatedStorage.Assets.Gear) при спавне и при каждой смене;
--   * эффекты → атрибуты Player.Fx_<Slot> (ставит DataService.mirror; vfx читает у любого игрока);
--   * экипировка: Gloves (Folder) → обе Accessory; кастом: графика = замена деки на Deck_*, крепления = BikeParts (Util/BikeCustom);
--   * кастом доски → BikeService.Attach(char, bike, DataService.BikeCustom(d, bike)) при старте/возрождении.
-- Клиенту не верим: предмет существует, во владении, слот совпадает, доска своя, уровень достаточен.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local CosmeticConfig = require(Shared:WaitForChild("CosmeticConfig"))
local BikeConfig = require(Shared:WaitForChild("BikeConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local CharacterService = require(script.Parent:WaitForChild("CharacterService"))
local Gear = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("Gear"))

local CosmeticService = {}

-- Выдать предметы (уровень, VIP, Robux-предмет, кейс). Возвращает false, если профиль не загружен.
function CosmeticService.Grant(player: Player, ids: { string }): boolean
	return DataService.Mutate(player, function(d)
		for _, id in ids do
			if CosmeticConfig.ById[id] then
				d.Cosmetics.Owned[id] = true
			end
		end
	end)
end

function CosmeticService.ApplyTo(player: Player)
	local d = DataService.Get(player)
	local char = CharacterService.Alive(player)
	if d and char then
		local ok, err = pcall(Gear.Apply, char, DataService.Equipped(d))
		if not ok then
			warn("[Cosmetic] gear apply failed:", err)
		end
	end
end

local function buyItem(player: Player, v: { id: string })
	if not EconomyService.Gate(player) then
		return
	end
	local d = DataService.Get(player)
	local it = CosmeticConfig.ById[v.id]
	if not d then
		return EconomyService.Reply(player, "BuyItem", false, "NotLoaded", v.id)
	elseif not it then
		return EconomyService.Reply(player, "BuyItem", false, "BadId", v.id)
	elseif d.Cosmetics.Owned[it.Id] then
		return EconomyService.Reply(player, "BuyItem", false, "Owned", it.Id)
	elseif it.Source ~= "Shop" or not it.Cash or it.Cash <= 0 or it.Approved == false then -- Approved=false: ждёт «да» Daniil
		return EconomyService.Reply(player, "BuyItem", false, if it.Source == "Robux" then "RobuxOnly" else "NotForSale", it.Id)
	elseif d.Level < (it.Level or 1) then
		return EconomyService.Reply(player, "BuyItem", false, "LevelLow", it.Id, it.Level)
	elseif d.Cash < it.Cash then
		return EconomyService.Reply(player, "BuyItem", false, "NoCash", it.Id, it.Cash - d.Cash)
	end
	local price = it.Cash :: number
	DataService.Mutate(player, function(data)
		data.Cash -= price
		data.Cosmetics.Owned[it.Id] = true
		if CosmeticConfig.SlotKind(it.Slot) ~= "Bike" then
			data.Cosmetics.Equipped[it.Slot] = it.Id -- купил — сразу надел
		end
	end)
	print(("[Cosmetic] %s bought %s for %d"):format(player.Name, it.Id, price))
	EconomyService.Reply(player, "BuyItem", true, nil, it.Id, price)
end

local function equipItem(player: Player, v: { slot: string, id: string })
	if not EconomyService.Gate(player) then
		return
	end
	local d = DataService.Get(player)
	local kind = CosmeticConfig.SlotKind(v.slot)
	if not d then
		return EconomyService.Reply(player, "EquipItem", false, "NotLoaded", v.id)
	elseif kind ~= "Rider" and kind ~= "Fx" then
		return EconomyService.Reply(player, "EquipItem", false, "BadId", v.slot)
	end
	if v.id == "" then
		DataService.Mutate(player, function(data)
			data.Cosmetics.Equipped[v.slot] = nil
		end)
		return EconomyService.Reply(player, "EquipItem", true, nil, "")
	end
	local it = CosmeticConfig.ById[v.id]
	if not it or it.Slot ~= v.slot then
		return EconomyService.Reply(player, "EquipItem", false, "BadId", v.id)
	elseif not d.Cosmetics.Owned[it.Id] then
		return EconomyService.Reply(player, "EquipItem", false, "NotOwned", it.Id)
	end
	DataService.Mutate(player, function(data)
		data.Cosmetics.Equipped[it.Slot] = it.Id
	end)
	EconomyService.Reply(player, "EquipItem", true, nil, it.Id)
end

local function setBikeCustom(player: Player, v: { bike: string, part: string, id: string })
	if not EconomyService.Gate(player) then
		return
	end
	local d = DataService.Get(player)
	if not d then
		return EconomyService.Reply(player, "Customize", false, "NotLoaded", v.id)
	elseif not BikeConfig.ById[v.bike] or CosmeticConfig.SlotKind(v.part) ~= "Bike" then
		return EconomyService.Reply(player, "Customize", false, "BadId", v.bike)
	elseif not DataService.OwnsBike(d, v.bike) then
		return EconomyService.Reply(player, "Customize", false, "NotOwned", v.bike)
	end
	if v.id ~= "" then
		local it = CosmeticConfig.ById[v.id]
		if not it or it.Slot ~= v.part or (it.Bike ~= nil and it.Bike ~= v.bike) then -- графика Deck_* — только своей доски
			return EconomyService.Reply(player, "Customize", false, "BadId", v.id)
		elseif not d.Cosmetics.Owned[it.Id] then
			return EconomyService.Reply(player, "Customize", false, "NotOwned", it.Id)
		end
	end
	DataService.Mutate(player, function(data)
		local c = data.BikeCustom[v.bike] or { Graphic = "", EdgeColor = "", Bindings = "", Sticker = "" }
		;(c :: any)[v.part] = v.id
		data.BikeCustom[v.bike] = c
	end)
	EconomyService.Reply(player, "Customize", true, nil, v.id)
	-- доска сейчас на персонаже (заезд) — кастом увидят со следующего заезда; в лобби доски нет
end

function CosmeticService.Start()
	Net.BuyItem.On(buyItem)
	Net.EquipItem.On(equipItem)
	Net.SetBikeCustom.On(setBikeCustom)
	CharacterService.OnCharacter:Connect(function(player: Player)
		CosmeticService.ApplyTo(player)
	end)
	DataService.OnChanged:Connect(function(player: Player)
		CosmeticService.ApplyTo(player) -- Gear.Apply ничего не делает, если набор не изменился
	end)
	DataService.OnLoaded:Connect(function(player: Player)
		CosmeticService.ApplyTo(player)
	end)
end

return CosmeticService
