--!strict
-- Каталог экономики на сервере: пулы кейсов, Limited по времени, разбор предложений (offer) и выдача содержимого.
-- Данные — CasesConfig / ShopConfig / EconomyConfig / LoadoutConfig; логика — shared/economy (CaseLogic, ShopLogic).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CasesConfig = require(ReplicatedStorage.shared.config.CasesConfig)
local EconomyConfig = require(ReplicatedStorage.shared.config.EconomyConfig)
local LoadoutConfig = require(ReplicatedStorage.shared.config.LoadoutConfig)
local ShopConfig = require(ReplicatedStorage.shared.config.ShopConfig)
local CaseLogic = require(ReplicatedStorage.shared.economy.CaseLogic)
local ShopLogic = require(ReplicatedStorage.shared.economy.ShopLogic)

export type Offer = {
	offer: string,
	kind: string, -- gems | set | bundle | limited | pass
	id: string,
	contents: ShopLogic.Contents?,
	gemPack: number?, -- gems: базовое число гемов (VIP-бонус при выдаче)
	pass: string?, -- pass: DoubleCoins | VIP
	product: string?, -- ключ EconomyConfig.DevProducts (для pass — продукт-подарок)
	limit: number?,
	ext: string?, -- вид из Catalog.registerKind (Battle Pass "bp" и др.): выдача/владение — обработчик вида
}

-- Внешние виды предложений (UI v4 этап 7: Battle Pass "bp:…"; Ranked Pass может так же). Чек ProcessReceipt,
-- подарок и дедуп остаются в PurchaseServer — вид даёт только разбор, выдачу в профиль и «уже есть».
export type KindExt = {
	resolve: (id: string) -> { product: string, limit: number? }?,
	grant: (data: any, id: string) -> (),
	owns: ((data: any, id: string) -> boolean)?,
	defaults: { [string]: string }?, -- ключ DevProducts → offer по умолчанию (чек без намерения)
}

local Catalog = {}
local exts: { [string]: KindExt } = {}

Catalog.pools = CaseLogic.buildPools(LoadoutConfig.Items :: any, CasesConfig.PoolKinds, function(id)
	return LoadoutConfig.get("Knife", id) :: any
end)
-- economy_v1: Limited продаёт Robux-скины (EconomyConfig.RobuxSkins), не скины из кейсов.
Catalog.limitedPool = {} :: { CaseLogic.Entry }
for _, id in EconomyConfig.RobuxSkins do
	local it = LoadoutConfig.get("Skin", id)
	if it then
		table.insert(Catalog.limitedPool, { kind = "Skin", id = id, rarity = it.rarity } :: any)
	end
end
table.sort(Catalog.limitedPool, function(a: any, b: any): boolean
	return a.id < b.id
end)

local setsById: { [string]: ShopConfig.Set } = {}
for _, s in ShopConfig.Sets do
	setsById[s.id] = s
end
local bundlesById: { [string]: ShopConfig.Bundle } = {}
for _, b in ShopConfig.Bundles do
	bundlesById[b.id] = b
end
local packsById: { [string]: ShopConfig.GemPack } = {}
for _, p in ShopConfig.GemPacks do
	packsById[p.id] = p
end

-- id продукта Roblox → ключ DevProducts; ключ → предложение по умолчанию (продукт однозначно задаёт товар).
local keyById: { [number]: string } = {}
for key, p in EconomyConfig.DevProducts do
	if p.id > 0 then
		keyById[p.id] = key
	end
end
local defaultOfferByKey: { [string]: string } = {}
for _, p in ShopConfig.GemPacks do
	defaultOfferByKey[p.product] = "gems:" .. p.id
end
for _, s in ShopConfig.Sets do
	defaultOfferByKey[s.product] = "set:" .. s.id
end
for _, b in ShopConfig.Bundles do
	defaultOfferByKey[b.product] = "bundle:" .. b.id
end
-- Robux-скин: продукт однозначно задаёт скин (чек без намерения → выдать скин; limited в lenient-режиме без ротации)
for _, id in EconomyConfig.RobuxSkins do
	defaultOfferByKey[EconomyConfig.skinProduct(id)] = "limited:" .. id
end

function Catalog.productKey(productId: number): string?
	return keyById[productId]
end

function Catalog.defaultOffer(productKey: string?): string?
	return if productKey then defaultOfferByKey[productKey] else nil
end

-- Зарегистрировать внешний вид предложений "<kind>:<id>" (до первой покупки; вызывает сервер этого вида в start).
function Catalog.registerKind(kind: string, ext: KindExt)
	exts[kind] = ext
	for key, offer in ext.defaults or {} do
		defaultOfferByKey[key] = offer
	end
end

function Catalog.rarityOf(kind: string, id: string): string?
	local item = LoadoutConfig.get(kind, id)
	return if item then item.rarity else nil
end

function Catalog.knifeIsFree(id: string): boolean
	local item = LoadoutConfig.get("Knife", id)
	return item ~= nil and item.default == true
end

-- Текущая ротация Limited.
function Catalog.limitedNow(now: number): ({ CaseLogic.Entry }, number, number)
	local L = ShopConfig.Limited
	local epoch, ends = ShopLogic.limitedEpoch(now, L.Period)
	return ShopLogic.limitedItems(epoch, Catalog.limitedPool, L.Count, L.Salt), epoch, ends
end

-- Предмет в ротации сейчас (или в прошлой, если смена была не раньше Grace с назад). Возвращает редкость.
function Catalog.limitedActive(itemId: string, now: number): string?
	local L = ShopConfig.Limited
	local epoch = ShopLogic.limitedEpoch(now, L.Period)
	local epochs = { epoch }
	if now - epoch * L.Period <= L.Grace then
		table.insert(epochs, epoch - 1)
	end
	for _, e in epochs do
		for _, entry in ShopLogic.limitedItems(e, Catalog.limitedPool, L.Count, L.Salt) do
			if entry.id == itemId then
				return entry.rarity
			end
		end
	end
	return nil
end

-- Разобрать предложение. lenient = true (чек уже оплачен): Limited не проверяется на ротацию.
function Catalog.resolve(offer: string, now: number, lenient: boolean?): (Offer?, string?)
	local kind, id = ShopLogic.parseOffer(offer)
	if not kind or not id then
		return nil, "unknown"
	end
	local ext = exts[kind]
	if ext then
		local r = ext.resolve(id)
		if not r then
			return nil, "unknown"
		end
		return { offer = offer, kind = kind, id = id, product = r.product, limit = r.limit, ext = kind }, nil
	end
	if kind == "gems" then
		local p = packsById[id]
		if not p then
			return nil, "unknown"
		end
		return { offer = offer, kind = kind, id = id, gemPack = p.gems, product = p.product }, nil
	elseif kind == "set" then
		local s = setsById[id]
		if not s then
			return nil, "unknown"
		end
		return { offer = offer, kind = kind, id = id, contents = s.contents, product = s.product }, nil
	elseif kind == "bundle" then
		local b = bundlesById[id]
		if not b then
			return nil, "unknown"
		end
		return { offer = offer, kind = kind, id = id, contents = b.contents, product = b.product, limit = b.limit }, nil
	elseif kind == "pass" then
		local p = EconomyConfig.GamePasses[id]
		if not p then
			return nil, "unknown"
		end
		return { offer = offer, kind = kind, id = id, pass = id, product = p.giftProduct }, nil
	elseif kind == "limited" then
		local item = LoadoutConfig.get("Skin", id)
		if not item then
			return nil, "unknown"
		end
		local inPool = false
		for _, e in Catalog.limitedPool do
			if e.id == id then
				inPool = true
				break
			end
		end
		if not inPool then
			return nil, "unknown"
		end
		if not lenient and not Catalog.limitedActive(id, now) then
			return nil, "expired"
		end
		local own = EconomyConfig.skinProduct(id)
		local product = if EconomyConfig.DevProducts[own] then own else ShopConfig.Limited.Products[item.rarity]
		return { offer = offer, kind = kind, id = id, contents = { items = { { kind = "Skin", id = id } } }, product = product }, nil
	end
	return nil, "unknown"
end

-- Всё содержимое уже есть у владельца data (покупать/дарить незачем).
function Catalog.ownsAll(data: any, o: Offer): boolean
	local ext = if o.ext then exts[o.ext] else nil
	if ext then
		return ext.owns ~= nil and ext.owns(data, o.id)
	end
	if o.pass then
		return data.passes and data.passes[o.pass] == true
	end
	if not o.contents then
		return false
	end
	return ShopLogic.ownsAll(o.contents, function(kind, id)
		local set = data.loadout.owned[kind]
		return set ~= nil and set[id] == true
	end)
end

function Catalog.soldOut(data: any, o: Offer): boolean
	return o.limit ~= nil and (data.shop.bought[o.offer] or 0) >= o.limit
end

-- Выдать предложение в профиль data (мутирует). vip — для бонуса гемов. Возвращает сводку.
function Catalog.grant(data: any, o: Offer, vip: boolean): ShopLogic.Summary
	local summary: ShopLogic.Summary = { coins = 0, gems = 0, cases = {}, items = {} }
	local ext = if o.ext then exts[o.ext] else nil
	if ext then
		ext.grant(data, o.id)
	elseif o.pass then
		data.passes[o.pass] = true
	else
		local contents = o.contents
		if o.gemPack then
			contents = { gems = ShopLogic.gemPackAmount(o.gemPack, vip, EconomyConfig.VipGemBonus) }
		end
		summary = ShopLogic.grant(data, contents or {}, {
			rarityOf = Catalog.rarityOf,
			dupCoins = EconomyConfig.DuplicateCoins,
			grantKnife = EconomyConfig.GrantKnifeWithSkin,
			knifeIsFree = Catalog.knifeIsFree,
			maxStack = CasesConfig.MaxStack,
			grantItem = CaseLogic.grantItem,
		})
	end
	data.shop.bought[o.offer] = (data.shop.bought[o.offer] or 0) + 1
	return summary
end

return Catalog
