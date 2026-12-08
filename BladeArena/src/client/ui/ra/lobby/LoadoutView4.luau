--!strict
-- Проекция Loadout для страницы v4 (RA 02_loadout): фильтры, карточки, превью. Отличие от ui/loadout/LoadoutView:
-- вкладка SKINS показывает скины ВСЕХ ножей с фильтрами по типу ножа (RA: All / Revolver / Event → All / Kunai / … / Event).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LoadoutConfig = require(ReplicatedStorage.shared.config.LoadoutConfig)
local LoadoutView = require(script.Parent.Parent.Parent.loadout.LoadoutView)

export type Card = { item: LoadoutConfig.Item, owned: boolean, equipped: boolean, selected: boolean }
export type Filter = { id: string, label: string }

local V = {}

V.isOwned = LoadoutView.isOwned

function V.equippedId(state: any, kind: string): string
	if kind == "Skin" then
		return LoadoutView.equippedSkin(state)
	end
	return state.equipped[kind] or LoadoutConfig.Defaults[kind]
end

function V.filters(kind: string): { Filter }
	local out: { Filter } = { { id = "All", label = "All" } }
	if kind == "Skin" then
		for _, knife in LoadoutConfig.Items.Knife do
			if LoadoutConfig.SkinModels[knife.id] and #LoadoutConfig.SkinModels[knife.id] > 0 then
				table.insert(out, { id = knife.id, label = knife.name })
			end
		end
	end
	local hasEvent = false
	for _, item in LoadoutConfig.Items[kind] or {} do
		if item.event or (kind == "Skin" and item.knife and (LoadoutConfig.get("Knife", item.knife) or {} :: any).event) then
			hasEvent = true
		end
	end
	if hasEvent then
		table.insert(out, { id = "Event", label = "Event" })
	end
	return out
end

local function isEvent(kind: string, item: LoadoutConfig.Item): boolean
	if item.event then
		return true
	end
	if kind == "Skin" and item.knife then
		local k = LoadoutConfig.get("Knife", item.knife)
		return k ~= nil and k.event == true
	end
	return false
end

function V.cards(state: any, kind: string, filter: string, selectedId: string?): { Card }
	local eq = V.equippedId(state, kind)
	local cards: { Card } = {}
	local order: { [string]: number } = {}
	for i, item in LoadoutConfig.Items[kind] or {} do
		order[item.id] = i
		local pass = filter == "All" or (filter == "Event" and isEvent(kind, item)) or (kind == "Skin" and item.knife == filter)
		if pass then
			table.insert(cards, {
				item = item,
				owned = LoadoutView.isOwned(state, kind, item),
				equipped = item.id == eq,
				selected = item.id == selectedId,
			})
		end
	end
	local rank = LoadoutConfig.RarityRank
	table.sort(cards, function(a, b)
		if a.equipped ~= b.equipped then
			return a.equipped
		end
		if a.owned ~= b.owned then
			return a.owned
		end
		local ra, rb = rank[a.item.rarity] or 0, rank[b.item.rarity] or 0
		if ra ~= rb then
			return ra > rb
		end
		return order[a.item.id] < order[b.item.id]
	end)
	return cards
end

function V.ownedCount(state: any, kind: string): (number, number)
	local n, total = 0, 0
	for _, item in LoadoutConfig.Items[kind] or {} do
		total += 1
		if LoadoutView.isOwned(state, kind, item) then
			n += 1
		end
	end
	return n, total
end

-- Ключ 3D-модели для KnifeViewport: нож — id ножа (с надетым на него скином, если это текущий нож), скин — id скина.
function V.modelKey(state: any, kind: string, item: LoadoutConfig.Item?): string?
	if not item then
		return nil
	end
	if kind == "Skin" then
		return item.id
	elseif kind == "Knife" then
		if item.id == state.equipped.Knife then
			return LoadoutView.equippedSkin(state)
		end
		return item.id
	end
	return nil
end

return V
