--!strict
-- DataMigrate (coder-systems, часть DataService): миграции профиля по DataVersion и чистка битых полей.
-- Старое или битое сохранение никогда не ломает игру: неизвестное → значения по умолчанию / удаляется.
-- Новая версия схемы: поднять GameConfig.DataVersion и добавить шаг здесь (if (tonumber(d.DataVersion) or 0) < N then …).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local BaseConfig = require(Shared:WaitForChild("BaseConfig"))
local PetConfig = require(Shared:WaitForChild("PetConfig"))
local RebirthConfig = require(Shared:WaitForChild("RebirthConfig"))
local SpeedConfig = require(Shared:WaitForChild("SpeedConfig"))

local DataMigrate = {}

local function num(v: any, def: number, lo: number, hi: number): number
	local n = tonumber(v)
	if not n or n ~= n then
		return def
	end
	return math.clamp(n, lo, hi)
end

-- Нормализация предмета: битый → nil.
function DataMigrate.CleanItem(it: any): any?
	if type(it) ~= "table" then
		return nil
	end
	if it.Kind == "Pet" then
		if not PetConfig.ById[it.Pet] then
			return nil
		end
		return {
			Kind = "Pet",
			Pet = it.Pet,
			Level = math.floor(num(it.Level, 1, 1, PetConfig.MaxLevel)),
			Mutation = if PetConfig.MutationMult[it.Mutation] then it.Mutation else "None",
			Robux = it.Robux == true or PetConfig.ById[it.Pet].Exclusive,
			World = "",
			Door = "",
			ReadyAt = 0,
		}
	elseif it.Kind == "Lootbox" then
		if not PetConfig.ByWorld[it.World] then
			return nil
		end
		return {
			Kind = "Lootbox",
			Pet = "",
			Level = 1,
			Mutation = "None",
			Robux = false,
			World = it.World,
			Door = if type(it.Door) == "string" then it.Door else "Common",
			ReadyAt = num(it.ReadyAt, 0, 0, math.huge),
		}
	end
	return nil
end

-- Миграции по DataVersion (до Reconcile). Битые поля → значения по умолчанию, игра не падает.
function DataMigrate.Migrate(d: any, version: number)
	d.Cash = num(d.Cash, EconomyConfig.StartCash, 0, EconomyConfig.MaxCash)
	-- v2 (GDD §15): скорость стала статом Steal An Egg — старая «мировая WalkSpeed» v1 обнуляется.
	if (tonumber(d.DataVersion) or 0) < 2 then
		d.Speed = SpeedConfig.StartStat
	end
	d.Speed = num(d.Speed, SpeedConfig.StartStat, 0, SpeedConfig.MaxStat)
	d.TreadmillLevel = math.floor(num(d.TreadmillLevel, 1, 1, SpeedConfig.TreadMaxLevel))
	local trails = {}
	if type(d.Trails) == "table" then
		for id, v in d.Trails do
			if v == true and SpeedConfig.TrailById[id] then
				trails[id] = true
			end
		end
	end
	d.Trails = trails
	if type(d.Trail) ~= "string" or not trails[d.Trail] then
		d.Trail = ""
	end
	if type(d.GroupReward) ~= "boolean" then
		d.GroupReward = false
	end
	d.Rebirths = math.floor(num(d.Rebirths, 0, 0, RebirthConfig.Max))
	d.Slots = math.floor(num(d.Slots, BaseConfig.StartSlots, BaseConfig.StartSlots, BaseConfig.MaxSlots))
	local items = {}
	if type(d.Items) == "table" then
		for k, it in d.Items do
			local slot = tonumber(k)
			local c = DataMigrate.CleanItem(it)
			if slot and c and slot >= 1 and slot <= BaseConfig.MaxSlots then
				items[tostring(math.floor(slot))] = c
			end
		end
	end
	d.Items = items
	local pending = {}
	if type(d.Pending) == "table" then
		for _, it in d.Pending do
			local c = DataMigrate.CleanItem(it)
			if c then
				table.insert(pending, c)
			end
		end
	end
	d.Pending = pending
	if type(d.Cutscenes) ~= "table" then
		d.Cutscenes = nil
	end
	if type(d.PurchaseHistory) ~= "table" then
		d.PurchaseHistory = nil
	end
	if type(d.Stats) ~= "table" then
		d.Stats = nil
	end
	-- v3: Index «когда-либо получал». Чистим битое; старым профилям засчитываем питомцев на базе и в очереди.
	local index = {}
	if type(d.Index) == "table" then
		for id, muts in d.Index do
			if PetConfig.ById[id] and type(muts) == "table" then
				local m = {}
				for mut, v in muts do
					if v == true and PetConfig.MutationMult[mut] then
						m[mut] = true
					end
				end
				index[id] = m
			end
		end
	end
	local function mark(it: any)
		if it.Kind == "Pet" then
			index[it.Pet] = index[it.Pet] or {}
			index[it.Pet][it.Mutation] = true
		end
	end
	for _, it in d.Items do
		mark(it)
	end
	for _, it in d.Pending do
		mark(it)
	end
	d.Index = index
	d.LastOnline = num(d.LastOnline, 0, 0, math.huge)
	d.DataVersion = version
end


return DataMigrate
