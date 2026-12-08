--!strict
-- Покупка техник, экипировка, кейсы (GDD §6.2). Все проверки — на сервере; mutate без yield = атомарно.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EconomyConfig = require(ReplicatedStorage.shared.data.EconomyConfig)
local SkinCatalog = require(ReplicatedStorage.shared.data.SkinCatalog)
local CaseConfig = require(ReplicatedStorage.shared.data.CaseConfig)
local CaseLogic = require(ReplicatedStorage.shared.data.CaseLogic)
local TechniqueConfig = require(ReplicatedStorage.shared.combat.TechniqueConfig)
local GameAnalytics = require(script.Parent.GameAnalytics)
local ProfileManager = require(script.Parent.ProfileManager)
local PlayerDataModule = require(ReplicatedStorage.shared.types.PlayerData)

type PlayerData = PlayerDataModule.PlayerData

export type Result = { success: boolean, error: string? }
export type CaseResult = { success: boolean, itemId: string?, error: string? }
export type Deps = {
	profileManager: ProfileManager.ProfileManager,
	economy: any, -- EconomyManager
	canChangeLoadout: (player: Player) -> boolean,
}

local ShopManager = {}
ShopManager.__index = ShopManager

local rng = Random.new()

function ShopManager.new(deps: Deps)
	return setmetatable({ _deps = deps }, ShopManager) :: any
end

function ShopManager:buyTechnique(player: Player, id: string): Result
	local cfg = TechniqueConfig[id]
	if typeof(id) ~= "string" or cfg == nil then
		return { success = false, error = "unknown" }
	end
	local data = self._deps.profileManager:get(player)
	if data == nil then
		return { success = false, error = "no_profile" }
	end
	if data.ownedTechniques[id] then
		return { success = false, error = "owned" }
	end
	local ok = self._deps.economy:spendGems(player, cfg.priceGems, function(d)
		d.ownedTechniques[id] = true
	end)
	if not ok then
		return { success = false, error = "no_gems" }
	end
	GameAnalytics.log(player, `technique_buy_{id}`, cfg.priceGems)
	self._deps.economy:sync(player)
	return { success = true, error = nil }
end

-- slot: "Technique" | "BladeSkin" | "GunSkin". Во время раунда менять нельзя.
function ShopManager:equip(player: Player, slot: string, id: string): Result
	local data = self._deps.profileManager:get(player)
	if data == nil then
		return { success = false, error = "no_profile" }
	end
	if not self._deps.canChangeLoadout(player) then
		return { success = false, error = "in_match" }
	end
	if slot == "Technique" then
		if TechniqueConfig[id] == nil or not data.ownedTechniques[id] then
			return { success = false, error = "not_owned" }
		end
	elseif slot == "BladeSkin" or slot == "GunSkin" then
		local skin = SkinCatalog[id]
		if skin == nil or skin.slot ~= slot or not data.ownedSkins[id] then
			return { success = false, error = "not_owned" }
		end
	else
		return { success = false, error = "bad_slot" }
	end
	self._deps.profileManager:mutate(player, function(d: PlayerData)
		(d.equipped :: any)[slot] = id
	end)
	self._deps.economy:sync(player)
	return { success = true, error = nil }
end

-- Выдать предмет из кейса (оплата уже прошла). Дубль → возврат DuplicateRefund × цена гемами.
function ShopManager:grantCase(player: Player, caseId: string): CaseResult
	local def = CaseConfig[caseId]
	if def == nil then
		return { success = false, itemId = nil, error = "unknown" }
	end
	local itemId, rarity = CaseLogic.roll(def, rng:NextNumber())
	if itemId == nil then
		return { success = false, itemId = nil, error = "empty" }
	end
	local refund = math.floor(def.priceGems * EconomyConfig.DuplicateRefund)
	local ok = self._deps.profileManager:mutate(player, function(d: PlayerData)
		if d.ownedSkins[itemId] then
			d.gems += refund
		else
			d.ownedSkins[itemId] = true
		end
		d.stats.casesOpened += 1
	end)
	if not ok then
		return { success = false, itemId = nil, error = "no_profile" }
	end
	GameAnalytics.log(player, `case_open_{rarity}`, 1)
	self._deps.economy:sync(player)
	return { success = true, itemId = itemId, error = nil }
end

function ShopManager:openCase(player: Player, caseId: string): CaseResult
	local def = CaseConfig[caseId]
	if typeof(caseId) ~= "string" or def == nil then
		return { success = false, itemId = nil, error = "unknown" }
	end
	if not self._deps.economy:spendGems(player, def.priceGems, nil) then
		return { success = false, itemId = nil, error = "no_gems" }
	end
	return self:grantCase(player, caseId)
end

return ShopManager
