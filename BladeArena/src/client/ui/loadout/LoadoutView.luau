--!strict
-- Проекция состояния Loadout для отрисовки: список карточек вкладки (сортировка как в RA), выбранный предмет.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LoadoutConfig = require(ReplicatedStorage.shared.config.LoadoutConfig)
local LoadoutTypes = require(script.Parent.LoadoutTypes)

export type Card = {
	item: LoadoutConfig.Item,
	owned: boolean,
	equipped: boolean,
	selected: boolean,
}

local LoadoutView = {}

function LoadoutView.isOwned(state: LoadoutTypes.State, kind: string, item: LoadoutConfig.Item): boolean
	if item.default then
		return true
	end
	local set = state.owned[kind]
	return set ~= nil and set[item.id] == true
end

-- Нож, скины которого показывает вкладка SKINS (надетый).
function LoadoutView.currentKnife(state: LoadoutTypes.State): string
	return state.equipped.Knife or LoadoutConfig.Defaults.Knife
end

-- Скин относится к текущему ножу (у каждого ножа свои модельные скины).
local function fits(state: LoadoutTypes.State, kind: string, item: LoadoutConfig.Item?): boolean
	if not item then
		return false
	end
	return kind ~= "Skin" or item.knife == LoadoutView.currentKnife(state)
end

-- Надетый скин текущего ножа (id = ключ модели "Kunai@Grave"; базовая модель — id ножа).
function LoadoutView.equippedSkin(state: LoadoutTypes.State): string
	local item = LoadoutConfig.get("Skin", state.equipped.Skin or "")
	if item and fits(state, "Skin", item) then
		return item.id
	end
	return LoadoutView.currentKnife(state)
end

-- Выбранный (превью) предмет вкладки: карточка, по которой кликнули, иначе надетый.
function LoadoutView.previewItem(state: LoadoutTypes.State, kind: string): LoadoutConfig.Item?
	local p = state.preview[kind]
	local item = if p then LoadoutConfig.get(kind, p) else nil
	if fits(state, kind, item) then
		return item
	end
	local eq = if kind == "Skin" then LoadoutView.equippedSkin(state) else (state.equipped[kind] or LoadoutConfig.Defaults[kind])
	item = LoadoutConfig.get(kind, eq)
	if fits(state, kind, item) then
		return item
	end
	return LoadoutConfig.get(kind, LoadoutConfig.Defaults[kind])
end

-- RA: сначала надетый, потом купленные, потом закрытые; внутри — от редких к обычным, затем порядок каталога.
function LoadoutView.cards(state: LoadoutTypes.State, kind: string): { Card }
	local filter = state.filter[kind] or "All"
	local preview = LoadoutView.previewItem(state, kind)
	local equippedId = if kind == "Skin" then LoadoutView.equippedSkin(state) else state.equipped[kind]
	local cards: { Card } = {}
	local order: { [string]: number } = {}
	for i, item in LoadoutConfig.Items[kind] or {} do
		order[item.id] = i
		if fits(state, kind, item) and (filter ~= "Event" or item.event) then
			table.insert(cards, {
				item = item,
				owned = LoadoutView.isOwned(state, kind, item),
				equipped = item.id == equippedId,
				selected = preview ~= nil and preview.id == item.id,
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

function LoadoutView.ownedCount(state: LoadoutTypes.State, kind: string): (number, number)
	local n, total = 0, 0
	for _, item in LoadoutConfig.Items[kind] or {} do
		if not fits(state, kind, item) then
			continue
		end
		total += 1
		if LoadoutView.isOwned(state, kind, item) then
			n += 1
		end
	end
	return n, total
end

return LoadoutView
