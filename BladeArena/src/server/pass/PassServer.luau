--!strict
-- Battle Pass на сервере (UI v4 этап 7; RA B5/E6). Авторитет: Pass XP, тиры, премиум, Claim и выдача наград.
-- Профиль: PlayerData.bpass (форма — shared/pass/PassLogic.State; другой сезон — сброс). Конфиг — PassConfig.
-- Источники XP: MatchServer.Ended (матч / победа), задания — QuestServer.Claimed (если есть) или XP-событие
-- "quest" системы уровней (см. tapQuests). Robux: offer "bp:Premium|Tier1|Tier10" через PurchaseServer (Catalog.registerKind).
-- Клиенту: PassSync (JSON-состояние), PassEvent (claimed / xp — для анимаций).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PassConfig = require(ReplicatedStorage.shared.config.PassConfig)
local CasesConfig = require(ReplicatedStorage.shared.config.CasesConfig)
local EconomyConfig = require(ReplicatedStorage.shared.config.EconomyConfig)
local CaseLogic = require(ReplicatedStorage.shared.economy.CaseLogic)
local ShopLogic = require(ReplicatedStorage.shared.economy.ShopLogic)
local PassLogic = require(ReplicatedStorage.shared.pass.PassLogic)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Catalog = require(script.Parent.Parent.economy.Catalog)
local RateLimiter = require(script.Parent.Parent.util.RateLimiter)
local Zap = require(script.Parent.Parent.net.NetServer)

export type Deps = {
	profileManager: any,
	economy: any, -- EconomyServer: refresh
	matchEnded: any, -- Signal (results: { { userId, isBot, place } })
	quests: any?, -- QuestServer: Claimed (Signal player, kind, id) — если есть
	levels: any?, -- LevelServer: addXp(player, amount, reason) — запасной путь для XP за задания
}

local PassServer = {}

local deps: Deps? = nil
local limiter = RateLimiter.new(PassConfig.ClaimRate.count, PassConfig.ClaimRate.window)
local CFG = PassConfig :: any
local SEASON = PassConfig.Season.number

local function d(): Deps
	return deps :: Deps
end

local function state(data: any): PassLogic.State
	data.bpass = PassLogic.sanitize(data.bpass, CFG, SEASON)
	return data.bpass
end

-- Изменить состояние пасса игрока. fn получает State; возвращает её результат.
function PassServer.with(player: Player, fn: (s: PassLogic.State) -> any): (boolean, any)
	local result = nil
	local ok = d().profileManager:mutate(player, function(data: any)
		result = fn(state(data))
	end)
	return ok, result
end

function PassServer.payload(player: Player): string?
	local data = d().profileManager:get(player)
	if not data then
		return nil
	end
	local s = PassLogic.sanitize(data.bpass, CFG, SEASON)
	return HttpService:JSONEncode({
		season = s.season,
		xp = s.xp,
		premium = s.premium,
		free = s.free,
		prem = s.prem,
		endsAt = PassConfig.Season.endsAt,
	})
end

function PassServer.sync(player: Player)
	local json = PassServer.payload(player)
	if json then
		Zap.PassSync.Fire(player, { json = json })
	end
end

local function event(player: Player, kind: string, t: any)
	Zap.PassEvent.Fire(player, { kind = kind, json = HttpService:JSONEncode(t) })
end

-- Начислить Pass XP (reason — для лога и анимации: match | win | quest | dev).
function PassServer.addXp(player: Player, amount: number, reason: string): number
	local _, r = PassServer.with(player, function(s)
		local added, up = PassLogic.addXp(s, amount, CFG)
		return { added = added, up = up, xp = s.xp }
	end)
	if not r or r.added <= 0 then
		return 0
	end
	PassServer.sync(player)
	event(player, "xp", { amount = r.added, reason = reason, tiersUp = r.up, xp = r.xp })
	Logger.info("Pass", `{player.Name} +{r.added} XP ({reason}) → {r.xp}{if r.up > 0 then " tier +" .. r.up else ""}`)
	return r.added
end

-- Награда → содержимое ShopLogic (монеты/гемы/кейсы/скины; дубликат скина → монеты, как в кейсах).
local function contents(reward: PassConfig.Reward): ShopLogic.Contents
	if reward.kind == "coins" then
		return { coins = reward.amount or 0 }
	elseif reward.kind == "gems" then
		return { gems = reward.amount or 0 }
	elseif reward.kind == "case" and reward.id and CasesConfig.get(reward.id) then
		return { cases = { [reward.id] = reward.amount or 1 } }
	elseif reward.kind == "skin" and reward.id then
		return { items = { { kind = "Skin", id = reward.id } } }
	end
	return {}
end

local GRANT_OPTS: ShopLogic.GrantOpts = {
	rarityOf = Catalog.rarityOf,
	dupCoins = EconomyConfig.DuplicateCoins,
	grantKnife = EconomyConfig.GrantKnifeWithSkin,
	knifeIsFree = Catalog.knifeIsFree,
	maxStack = CasesConfig.MaxStack,
	grantItem = CaseLogic.grantItem,
}

-- CLAIM: проверка (PassLogic.claim) и выдача в одном mutate — отметка и награда сохраняются вместе.
function PassServer.claim(player: Player, tier: number, track: string): boolean
	local why: string? = nil
	local summary: any = nil
	local reward: any = nil
	d().profileManager:mutate(player, function(data: any)
		local s = state(data)
		local r, w = PassLogic.claim(s, tier, track, CFG)
		why = w
		if r then
			reward = r
			summary = ShopLogic.grant(data, contents(r), GRANT_OPTS)
		end
	end)
	if not reward then
		PassServer.sync(player) -- клиент мог видеть старое состояние
		event(player, "claimFailed", { tier = tier, track = track, reason = why or "failed" })
		return false
	end
	d().economy.refresh(player)
	PassServer.sync(player)
	local item = summary and summary.items[1]
	event(player, "claimed", {
		tier = tier,
		track = track,
		kind = reward.kind,
		id = reward.id,
		amount = reward.amount,
		coins = if summary then summary.coins else 0,
		duplicate = item and item.duplicate or false,
		knifeUnlocked = item and item.knifeUnlocked or nil,
	})
	Logger.info("Pass", `{player.Name} claimed {track}:{tier} {reward.kind} {reward.id or reward.amount}`)
	return true
end

-- ===== Robux: вид "bp" в каталоге экономики (покупка, подарок, идемпотентность — PurchaseServer) =====
local function registerPurchases()
	local P = PassConfig.Products
	Catalog.registerKind("bp", {
		resolve = function(id: string)
			local key = (P :: any)[id]
			if key and EconomyConfig.DevProducts[key] then
				return { product = key }
			end
			return nil
		end,
		grant = function(data: any, id: string)
			local s = state(data)
			if id == "Premium" then
				s.premium = true
			elseif PassConfig.TierPack[id] then
				PassLogic.addTiers(s, PassConfig.TierPack[id], CFG)
			end
		end,
		owns = function(data: any, id: string): boolean
			local s = PassLogic.sanitize(data.bpass, CFG, SEASON)
			if id == "Premium" then
				return s.premium
			end
			return s.xp >= PassLogic.maxXp(CFG) -- последний тир: тиры покупать некуда
		end,
		defaults = { [P.Premium] = "bp:Premium", [P.Tier1] = "bp:Tier1", [P.Tier10] = "bp:Tier10" },
	})
end

-- ===== XP за задания: событие системы заданий (не считаем задания сами) =====
local function tapQuests(dp: Deps)
	local q = dp.quests
	if q and q.Claimed and q.Claimed.Connect then
		q.Claimed:Connect(function(player: Player, _kind: string?, _id: string?)
			PassServer.addXp(player, PassConfig.Xp.quest, "quest")
		end)
		return
	end
	-- Запасной путь (пока у QuestServer нет сигнала Claimed): каждая забранная награда задания даёт XP уровня
	-- с причиной "quest" (QuestServer.claim → levels.addXp(..., "quest")). Слушаем это событие, сами задания не трогаем.
	local lv = dp.levels
	if lv and type(lv.addXp) == "function" then
		local orig = lv.addXp
		lv.addXp = function(player: Player, amount: number, reason: string, ...)
			local r = orig(player, amount, reason, ...)
			if reason == "quest" then
				task.defer(PassServer.addXp, player, PassConfig.Xp.quest, "quest")
			end
			return r
		end
		Logger.info("Pass", "quest XP: listening LevelServer.addXp(reason = quest) — QuestServer.Claimed not found")
	end
end

local function onMatchEnded(results: { any })
	for _, r in results do
		if not r.isBot and r.userId and r.userId > 0 then
			local player = Players:GetPlayerByUserId(r.userId)
			if player then
				local win = r.place == 1
				PassServer.addXp(player, if win then PassConfig.Xp.win else PassConfig.Xp.match, if win then "win" else "match")
			end
		end
	end
end

function PassServer.start(dp: Deps)
	deps = dp
	registerPurchases()
	dp.profileManager:onLoaded(function(player: Player, _data: any)
		PassServer.with(player, function() end)
		PassServer.sync(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
	end)
	Zap.PassRequest.SetCallback(function(player: Player)
		if limiter:allow(player) then
			PassServer.sync(player)
		end
	end)
	Zap.PassClaim.SetCallback(function(player: Player, msg)
		if limiter:allow(player) and type(msg.tier) == "number" and (msg.track == "free" or msg.track == "prem") then
			PassServer.claim(player, msg.tier, msg.track)
		end
	end)
	dp.matchEnded:Connect(onMatchEnded)
	tapQuests(dp)
end

return PassServer
