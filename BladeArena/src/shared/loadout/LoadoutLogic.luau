--!strict
-- Чистая логика Loadout: владение, надеть, купить. Без Roblox API — гоняется под Lune (tests/LoadoutLogic.test.luau).
-- Каталожный предмет передаётся снаружи (LoadoutConfig.get), чтобы модуль не зависел от путей.

export type Owned = { [string]: { [string]: boolean } } -- owned[kind][id]
-- Скины (skins_system_v1) — модельные, свои у каждого ножа: skins[knifeId] = id предмета-скина
-- ("Kunai" — базовая модель, "Kunai@Grave" — скин). skin — зеркало скина ТЕКУЩЕГО ножа (для LoadoutSync).
export type Data = {
	knife: string,
	skin: string,
	skins: { [string]: string }?,
	killFx: string,
	owned: Owned,
}
export type Wallet = { coins: number, gems: number }
export type ItemLike = {
	id: string,
	knife: string?, -- для Skin: нож, к которому относится скин
	default: boolean?,
	source: { kind: string, coins: number?, gems: number? },
}

local LoadoutLogic = {}

local SLOT: { [string]: string } = { Knife = "knife", Skin = "skin", KillFx = "killFx" }

function LoadoutLogic.slot(kind: string): string?
	return SLOT[kind]
end

function LoadoutLogic.equipped(data: Data, kind: string): string?
	if kind == "Skin" then
		return LoadoutLogic.skinFor(data, data.knife)
	end
	local slot = SLOT[kind]
	return if slot then (data :: any)[slot] else nil
end

-- Скин ножа knifeId (id предмета): выбранный, иначе базовая модель (id = knifeId).
function LoadoutLogic.skinFor(data: Data, knifeId: string): string
	local skins = data.skins
	local id = skins and skins[knifeId]
	return if type(id) == "string" and id ~= "" then id else knifeId
end

-- Имя модельного скина для атрибута KnifeSkin: "Kunai@Grave" -> "Grave", "Kunai" -> "".
function LoadoutLogic.skinName(skinItemId: string?): string
	if type(skinItemId) ~= "string" then
		return ""
	end
	local at = string.find(skinItemId, "@", 1, true)
	return if at then string.sub(skinItemId, at + 1) else ""
end

function LoadoutLogic.isOwned(data: Data, kind: string, item: ItemLike?, ownsAll: boolean?): boolean
	if not item then
		return false
	end
	if item.default or ownsAll then
		return true
	end
	local set = data.owned[kind]
	return set ~= nil and set[item.id] == true
end

-- Надеть: только существующий и купленный предмет. Возвращает (ok, причина).
function LoadoutLogic.equip(data: Data, kind: string, item: ItemLike?, ownsAll: boolean?): (boolean, string?)
	local slot = SLOT[kind]
	if not slot or not item then
		return false, "unknown"
	end
	if not LoadoutLogic.isOwned(data, kind, item, ownsAll) then
		return false, "locked"
	end
	if kind == "Skin" then
		local knife = item.knife
		if not knife then
			return false, "unknown"
		end
		local skins = data.skins or {}
		data.skins = skins
		skins[knife] = item.id
		if knife == data.knife then
			data.skin = item.id
		end
		return true, nil
	end
	(data :: any)[slot] = item.id
	if kind == "Knife" then
		data.skin = LoadoutLogic.skinFor(data, item.id) -- у каждого ножа свой скин
	end
	return true, nil
end

-- Цена покупки (только Shop). nil — купить нельзя (кейс, ивент, бесплатный).
function LoadoutLogic.price(item: ItemLike?, useGems: boolean): number?
	if not item or item.source.kind ~= "Shop" or item.default then
		return nil
	end
	local p = if useGems then item.source.gems else item.source.coins
	if p == nil or p <= 0 then
		return nil
	end
	return p
end

-- Купить: списывает из wallet, отмечает владение. Возвращает (ok, причина, цена).
function LoadoutLogic.buy(data: Data, wallet: Wallet, kind: string, item: ItemLike?, useGems: boolean): (boolean, string?, number?)
	if not SLOT[kind] or not item then
		return false, "unknown", nil
	end
	if LoadoutLogic.isOwned(data, kind, item, false) then
		return false, "owned", nil
	end
	local p = LoadoutLogic.price(item, useGems)
	if not p then
		return false, "notForSale", nil
	end
	if useGems then
		if wallet.gems < p then
			return false, "funds", p
		end
		wallet.gems -= p
	else
		if wallet.coins < p then
			return false, "funds", p
		end
		wallet.coins -= p
	end
	local set = data.owned[kind]
	if not set then
		set = {}
		data.owned[kind] = set
	end
	set[item.id] = true
	return true, nil, p
end

-- Починка сохранения: неизвестный или не купленный выбор → предмет по умолчанию.
function LoadoutLogic.sanitize(
	data: Data,
	defaults: { [string]: string },
	lookup: (kind: string, id: string) -> ItemLike?,
	ownsAll: boolean?
)
	for kind, slot in SLOT do
		if data.owned[kind] == nil then
			data.owned[kind] = {}
		end
		if kind == "Skin" then
			continue -- ниже, после ножа
		end
		local id = (data :: any)[slot]
		local item = if type(id) == "string" then lookup(kind, id) else nil
		if not item or not LoadoutLogic.isOwned(data, kind, item, ownsAll) then
			(data :: any)[slot] = defaults[kind]
		end
	end
	-- Скины: по ножам; неизвестный/не купленный/чужой нож → базовая модель.
	local skins = data.skins or {}
	data.skins = skins
	for knife, id in skins do
		local item = if type(id) == "string" then lookup("Skin", id) else nil
		if not item or item.knife ~= knife or not LoadoutLogic.isOwned(data, "Skin", item, ownsAll) then
			skins[knife] = nil
		end
	end
	data.skin = LoadoutLogic.skinFor(data, data.knife)
end

-- Сколько из списка куплено (счётчик «3 / 58 owned»).
function LoadoutLogic.ownedCount(data: Data, kind: string, items: { ItemLike }, ownsAll: boolean?): number
	local n = 0
	for _, item in items do
		if LoadoutLogic.isOwned(data, kind, item, ownsAll) then
			n += 1
		end
	end
	return n
end

return LoadoutLogic
