--!strict
-- Экономика на сервере (UI v4 этап 5): валюты, кейсы (покупка / открытие / Daily), пассы, витрина, EconomySync.
-- Робакс-покупки и подарки — PurchaseServer. Профиль — ProfileStore (cases / shop / passes / purchaseIds).
-- Атрибуты Player (ставит только сервер): DoubleCoins, VIP (bool), CoinMultiplier (число; читает KillResolver).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CasesConfig = require(ReplicatedStorage.shared.config.CasesConfig)
local EconomyConfig = require(ReplicatedStorage.shared.config.EconomyConfig)
local ShopConfig = require(ReplicatedStorage.shared.config.ShopConfig)
local CaseLogic = require(ReplicatedStorage.shared.economy.CaseLogic)
local ShopLogic = require(ReplicatedStorage.shared.economy.ShopLogic)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Catalog = require(script.Parent.Catalog)
local SecureRandom = require(script.Parent.SecureRandom)
local RateLimiter = require(script.Parent.Parent.util.RateLimiter)
local Zap = require(script.Parent.Parent.net.NetServer)

export type Deps = {
	profileManager: any,
	syncHud: (player: Player) -> (), -- монеты в HUD шаблона (PlayerDataSync)
	resyncLoadout: (player: Player) -> (), -- LoadoutSync (монеты/гемы/владение)
}

local EconomyServer = {}

local deps: Deps? = nil
local boughtPass: { [Player]: { [string]: boolean } } = {} -- Game Pass куплен (UserOwnsGamePassAsync / покупка)
local limiter = RateLimiter.new(EconomyConfig.RateLimit.count, EconomyConfig.RateLimit.window)

local function pm(): any
	return (deps :: Deps).profileManager
end

-- Починка профиля (старые сохранения / Reconcile пропустил вложенное).
local function sanitize(d: any)
	d.gems = d.gems or 0
	d.cases = d.cases or {}
	d.cases.owned = d.cases.owned or {}
	d.cases.pity = d.cases.pity or {}
	d.cases.dailyDay = d.cases.dailyDay or 0
	d.cases.opened = d.cases.opened or 0
	d.shop = d.shop or {}
	d.shop.pending = d.shop.pending or {}
	d.shop.bought = d.shop.bought or {}
	d.passes = d.passes or {}
	d.purchaseIds = d.purchaseIds or {}
	for id, n in d.cases.owned do
		if not CasesConfig.get(id) or type(n) ~= "number" or n <= 0 then
			d.cases.owned[id] = nil
		end
	end
	local now = os.time()
	for key, p in d.shop.pending do
		if type(p) ~= "table" or now - (p.at or 0) > EconomyConfig.PendingTtl then
			d.shop.pending[key] = nil
		end
	end
end

function EconomyServer.hasPass(player: Player, name: string): boolean
	local bought = boughtPass[player]
	if bought and bought[name] then
		return true
	end
	local data = pm():get(player)
	return data ~= nil and data.passes ~= nil and data.passes[name] == true
end

local function applyAttributes(player: Player)
	local double = EconomyServer.hasPass(player, "DoubleCoins")
	player:SetAttribute("DoubleCoins", double)
	player:SetAttribute("VIP", EconomyServer.hasPass(player, "VIP"))
	player:SetAttribute("CoinMultiplier", if double then EconomyConfig.DoubleCoinsMultiplier else 1)
end

local function featuredFor(player: Player, data: any): { string }
	return ShopLogic.featured(ShopConfig.Featured.Candidates, function(offer)
		local o = Catalog.resolve(offer, os.time())
		if not o then
			return false
		end
		if o.pass then
			return not EconomyServer.hasPass(player, o.pass)
		end
		return not Catalog.ownsAll(data, o) and not Catalog.soldOut(data, o)
	end, ShopConfig.Featured.Count)
end

function EconomyServer.sync(player: Player)
	local data = pm():get(player)
	if not data then
		return
	end
	local cases = {}
	for _, c in CasesConfig.List do
		local n = data.cases.owned[c.id]
		if n and n > 0 then
			table.insert(cases, { id = c.id, n = math.min(n, 65535) })
		end
	end
	local limited, _, ends = Catalog.limitedNow(os.time())
	local limitedIds = {}
	for _, e in limited do
		table.insert(limitedIds, "limited:" .. e.id)
	end
	local bought = {}
	for offer, n in data.shop.bought do
		if #bought < 32 then
			table.insert(bought, { offer = offer, n = math.min(n, 65535) })
		end
	end
	local _, dailyAt = CaseLogic.dailyDay(os.time(), EconomyConfig.DailyCase.resetUtcHour)
	-- ui-vote 30.11: личный счётчик гарантии по каждому кейсу с pity (UI «What's inside»)
	local pity = {}
	for _, c in CasesConfig.List do
		if c.pity then
			table.insert(pity, { id = c.id, n = math.min((data.cases.pity or {})[c.id] or 0, 65535) })
		end
	end
	Zap.EconomySync.Fire(player, {
		coins = data.coins,
		gems = data.gems or 0,
		cases = cases,
		dailyAt = dailyAt,
		doubleCoins = EconomyServer.hasPass(player, "DoubleCoins"),
		vip = EconomyServer.hasPass(player, "VIP"),
		limited = limitedIds,
		limitedEnds = ends,
		featured = featuredFor(player, data),
		bought = bought,
		pity = pity,
	})
end

-- Всё, что показывает валюту/владение: HUD шаблона, Loadout, экономика.
function EconomyServer.refresh(player: Player)
	local d = deps :: Deps
	d.syncHud(player)
	d.resyncLoadout(player)
	EconomyServer.sync(player)
end

function EconomyServer.result(player: Player, action: string, ok: boolean, reason: string?, offer: string?, giftTo: number?)
	Zap.ShopResult.Fire(player, { action = action, ok = ok, reason = reason, offer = offer, giftTo = giftTo })
end

-- Начислить монеты из источника (Kill / Win / Quest / Daily …): 2× Coins удваивает DoubledSources. Возвращает сумму.
-- Монеты за убийство начисляет server/init (множитель уже в KnifeKill.coins) — сюда их не передавать.
function EconomyServer.addCoins(player: Player, amount: number, source: string): number
	local mult = if EconomyConfig.DoubledSources[source] and EconomyServer.hasPass(player, "DoubleCoins")
		then EconomyConfig.DoubleCoinsMultiplier
		else 1
	local total = math.floor(amount * mult)
	if pm():mutate(player, function(d: any)
		d.coins += total
	end) then
		EconomyServer.refresh(player)
		return total
	end
	return 0
end

function EconomyServer.grantCases(player: Player, caseId: string, n: number): boolean
	if not CasesConfig.get(caseId) or n <= 0 then
		return false
	end
	local ok = pm():mutate(player, function(d: any)
		d.cases.owned[caseId] = math.min((d.cases.owned[caseId] or 0) + n, CasesConfig.MaxStack)
	end)
	if ok then
		EconomyServer.sync(player)
	end
	return ok
end

-- Бесплатный Daily Case: раз в UTC-сутки (пропущенные дни не копятся).
local function checkDaily(player: Player)
	local cfg = EconomyConfig.DailyCase
	if (cfg :: any).autoGrant == false then
		return -- за квесты (QuestServer, этап 6)
	end
	local day = CaseLogic.dailyDay(os.time(), cfg.resetUtcHour)
	local granted = false
	pm():mutate(player, function(d: any)
		if (d.cases.dailyDay or 0) < day then
			d.cases.dailyDay = day
			d.cases.owned[cfg.caseId] = math.min((d.cases.owned[cfg.caseId] or 0) + cfg.amount, CasesConfig.MaxStack)
			granted = true
		end
	end)
	if granted then
		Logger.info("Economy", `daily case → {player.Name}`)
		EconomyServer.sync(player)
	end
end

-- Купить count кейсов в инвентарь за монеты или гемы.
function EconomyServer.buyCases(player: Player, caseId: string, count: number, useGems: boolean): (boolean, string?)
	local case = CasesConfig.get(caseId)
	if not case or count < 1 or count > 10 or count ~= math.floor(count) then
		return false, "unknown"
	end
	local why: string? = "noProfile"
	pm():mutate(player, function(d: any)
		local cost = (if useGems then case.gems else case.coins) * count
		local have = if useGems then (d.gems or 0) else d.coins
		if have < cost then
			why = "funds"
			return
		end
		if useGems then
			d.gems -= cost
		else
			d.coins -= cost
		end
		d.cases.owned[caseId] = math.min((d.cases.owned[caseId] or 0) + count, CasesConfig.MaxStack)
		why = nil
	end)
	if why == nil then
		EconomyServer.refresh(player)
		return true, nil
	end
	return false, why
end

-- Открыть count кейсов из инвентаря: бросок на сервере (SecureRandom), запись в профиль, CaseOpened клиенту.
function EconomyServer.openCases(player: Player, caseId: string, count: number): (boolean, string?, { any }?)
	local case = CasesConfig.get(caseId)
	if not case or not table.find(CasesConfig.OpenCounts, count) then
		return false, "unknown", nil
	end
	local results = {}
	local why: string? = "noProfile"
	pm():mutate(player, function(d: any)
		if (d.cases.owned[caseId] or 0) < count then
			why = "noCase"
			return
		end
		why = nil
		for _ = 1, count do
			local entry, pity = CaseLogic.roll(case, Catalog.pools, SecureRandom.float, d.cases.pity[caseId] or 0)
			if not entry then
				why = "failed"
				break
			end
			d.cases.owned[caseId] -= 1
			d.cases.pity[caseId] = pity
			d.cases.opened += 1
			local g = CaseLogic.grantItem(d.loadout, entry, EconomyConfig.DuplicateCoins, EconomyConfig.GrantKnifeWithSkin, Catalog.knifeIsFree)
			d.coins += g.coins
			local tiles = {}
			for i, t in CaseLogic.strip(case, Catalog.pools, entry, SecureRandom.float, CasesConfig.Tiles, CasesConfig.WinIndex) do
				tiles[i] = { kind = t.kind, id = t.id }
			end
			table.insert(results, {
				kind = entry.kind,
				id = entry.id,
				rarity = entry.rarity,
				duplicate = g.duplicate,
				coins = g.coins,
				knifeUnlocked = g.knifeUnlocked,
				win = CasesConfig.WinIndex,
				tiles = tiles,
			})
		end
		if d.cases.owned[caseId] <= 0 then
			d.cases.owned[caseId] = nil
		end
	end)
	if #results > 0 then
		Zap.CaseOpened.Fire(player, { caseId = caseId, results = results :: any })
		local names = {}
		for _, r in results do
			table.insert(names, `{r.kind}:{r.id}({r.rarity}{if r.duplicate then ",dup" else ""})`)
		end
		Logger.info("Economy", `{player.Name} opened {caseId} ×{#results}: {table.concat(names, " ")}`)
		EconomyServer.refresh(player)
	end
	return why == nil, why, results
end

-- Пасс куплен/проверен (PurchaseServer): пометить и обновить атрибуты/синк.
function EconomyServer.setPassBought(player: Player, name: string)
	boughtPass[player] = boughtPass[player] or {}
	boughtPass[player][name] = true
	applyAttributes(player)
	EconomyServer.sync(player)
end

function EconomyServer.applyAttributes(player: Player)
	applyAttributes(player)
end

function EconomyServer.sanitize(d: any)
	sanitize(d)
end

local function allowed(player: Player): boolean
	return limiter:allow(player)
end

function EconomyServer.start(d: Deps)
	deps = d
	local profiles = d.profileManager

	profiles:onLoaded(function(player: Player, _data: any)
		profiles:mutate(player, function(data: any)
			sanitize(data)
			if RunService:IsStudio() then
				for caseId, n in EconomyConfig.StudioGrantCases do
					data.cases.owned[caseId] = math.max(data.cases.owned[caseId] or 0, n)
				end
			end
		end)
		checkDaily(player)
		applyAttributes(player)
		EconomyServer.sync(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		boughtPass[player] = nil
		limiter:clear(player)
	end)

	Zap.EconomyRequest.SetCallback(function(player: Player)
		if allowed(player) then
			EconomyServer.sync(player)
		end
	end)
	Zap.CaseBuy.SetCallback(function(player: Player, msg)
		if not allowed(player) then
			return
		end
		local ok, why = EconomyServer.buyCases(player, msg.caseId, msg.count, msg.gems)
		EconomyServer.result(player, "caseBuy", ok, why, "case:" .. msg.caseId, nil)
	end)
	Zap.CaseOpen.SetCallback(function(player: Player, msg)
		if not allowed(player) then
			return
		end
		local ok, why = EconomyServer.openCases(player, msg.caseId, msg.count)
		if not ok then
			EconomyServer.result(player, "caseOpen", false, why, "case:" .. msg.caseId, nil)
		end
	end)

	-- Daily (смена суток) и Limited (смена ротации): проверка раз в секунду, синк только при смене.
	task.spawn(function()
		local _, lastEpoch = Catalog.limitedNow(os.time())
		local lastDay = CaseLogic.dailyDay(os.time(), EconomyConfig.DailyCase.resetUtcHour)
		while true do
			task.wait(1)
			local now = os.time()
			local _, epoch = Catalog.limitedNow(now)
			local day = CaseLogic.dailyDay(now, EconomyConfig.DailyCase.resetUtcHour)
			if day ~= lastDay then
				lastDay = day
				for _, p in Players:GetPlayers() do
					task.spawn(checkDaily, p)
				end
			end
			if epoch ~= lastEpoch then
				lastEpoch = epoch
				for _, p in Players:GetPlayers() do
					task.spawn(EconomyServer.sync, p)
				end
			end
		end
	end)
end

return EconomyServer
