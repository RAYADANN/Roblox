--!strict
-- Ranked на сервере (UI v4 этап 8, RA B6/E7). Авторитет: Elo, ранги, статистика, очередь, Ranked Pass, ranked-квесты.
-- Профиль: PlayerData.ranked (форма — RankedLogic.State). Режим матча и очередь — server/match/MatchMode.
-- Elo: MatchServer.Ended ranked-матча → RankedLogic.applyMatch(место, участников на старте, убийства).
-- Защита от выхода: на старте ranked-матча в профиль пишется pend = N; доиграл — снимается; ушёл (Lobby / выход /
-- вылет) — последнее место (сразу или при следующем входе).
-- Награды: монеты — EconomyServer.addCoins(…, "Ranked"), гемы — профиль + EconomyServer.refresh, кейсы —
-- EconomyServer.grantCases. Ranked Pass за Robux — вид предложений "rp:<сезон>" в Catalog (PurchaseServer).
-- Сеть (Zap): RankedRequest (C→S), RankedSync / RankedBoard / RankedEvent (S→C), JSON.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RankedConfig = require(ReplicatedStorage.shared.config.RankedConfig)
local RankedLogic = require(ReplicatedStorage.shared.ranked.RankedLogic)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local RateLimiter = require(script.Parent.Parent.util.RateLimiter)
local Zap = require(script.Parent.Parent.net.NetServer)
local MatchMode = require(script.Parent.Parent.match.MatchMode)
local Catalog = require(script.Parent.Parent.economy.Catalog)
local RankedBoard = require(script.Parent.RankedBoard)

export type Deps = {
	profileManager: any,
	economy: any, -- EconomyServer: addCoins, grantCases, refresh
	matchEnded: any, -- Signal (results: { { userId, isBot, place, kills } })
}

local RankedServer = {}

local deps: Deps? = nil
local limiter = RateLimiter.new(RankedConfig.RequestRate.count, RankedConfig.RequestRate.window)
local boardLimiter = RateLimiter.new(RankedConfig.Board.RequestRate, 10)

local function d(): Deps
	return deps :: Deps
end

-- Изменить ranked-состояние игрока (сезон/день пересчитываются). fn получает State, её результат возвращается.
function RankedServer.with(player: Player, fn: (s: RankedLogic.State) -> any): (boolean, any)
	local result = nil
	local ok = d().profileManager:mutate(player, function(data: any)
		data.ranked = RankedLogic.sanitize(data.ranked, os.time())
		result = fn(data.ranked)
	end)
	return ok, result
end

function RankedServer.state(player: Player): RankedLogic.State?
	local data = d().profileManager:get(player)
	if not data then
		return nil
	end
	return RankedLogic.sanitize(data.ranked, os.time())
end

local function event(player: Player, kind: string, payload: any)
	Zap.RankedEvent.Fire(player, { kind = kind, json = HttpService:JSONEncode(payload or {}) })
end

-- Всё состояние окна одной JSON-строкой (тексты/пороги/награды клиент берёт из RankedConfig).
function RankedServer.sync(player: Player)
	local s = RankedServer.state(player)
	if not s then
		return
	end
	local _, _, ends = RankedLogic.seasonAt(os.time())
	local payload = {
		season = s.season,
		seasonEnds = ends,
		elo = s.elo,
		matches = s.matches,
		wins = s.wins,
		best = s.best,
		passSeason = s.passSeason,
		free = s.free,
		pass = s.pass,
		q = s.q,
		qc = s.qc,
		qday = s.qday,
		pos = RankedBoard.position(player.UserId),
		queued = MatchMode.queued(player),
		queueSize = MatchMode.queueSize(),
		queueMin = MatchMode.minPlayers(),
		ranked = false, -- gameplay_v2: ranked-матча «для своих» больше нет — обычный PLAY никогда не закрыт
		inRanked = MatchMode.inRankedMode(player),
		counted = MatchMode.isParticipant(player), -- текущий матч идёт в Elo
		offer = "rp:" .. tostring(s.season),
	}
	Zap.RankedSync.Fire(player, { json = HttpService:JSONEncode(payload) })
end

local function syncAll()
	for _, p in Players:GetPlayers() do
		if d().profileManager:get(p) then
			RankedServer.sync(p)
		end
	end
end

function RankedServer.sendBoard(player: Player)
	local b = RankedBoard.get()
	Zap.RankedBoard.Fire(player, { json = HttpService:JSONEncode(b) })
end

local function grant(player: Player, reward: RankedConfig.Reward)
	local econ = d().economy
	if reward.kind == "coins" and reward.amount then
		econ.addCoins(player, reward.amount, "Ranked")
	elseif reward.kind == "gems" and reward.amount then
		local n = reward.amount
		if d().profileManager:mutate(player, function(data: any)
			data.gems = (data.gems or 0) + n
		end) then
			econ.refresh(player)
		end
	elseif reward.kind == "case" and reward.id then
		econ.grantCases(player, reward.id, 1)
	end
	-- skin: эксклюзив уже отмечен в State.exclusive (claimReward); модели пока нет — заглушка финала
end

-- Применить итог ranked-матча одному игроку (и тест-хук RankedDev).
function RankedServer.applyResult(player: Player, place: number, count: number, kills: number, leaver: boolean?)
	local ok, r = RankedServer.with(player, function(s)
		s.pend = 0
		return RankedLogic.applyMatch(s, place, count, kills, leaver)
	end)
	if not ok or not r then
		Logger.warn("Ranked", `{player.Name}: result not applied (profile not loaded)`)
		return nil
	end
	local rank = RankedLogic.rankOf(r.after)
	Logger.info("Ranked", `{player.Name}: place {place}/{count} kills {kills}{if leaver then " (left)" else ""} → {r.before} → {r.after} ({rank.name})`)
	RankedBoard.submit(player, r.after)
	event(player, "match", {
		place = place,
		count = count,
		kills = kills,
		leaver = leaver == true,
		delta = r.delta,
		before = r.before,
		after = r.after,
		rankUp = r.rankUp,
		rankDown = r.rankDown,
		rank = rank.name,
	})
	RankedServer.sync(player)
	return r
end

function RankedServer.claim(player: Player, track: string, i: number): boolean
	local _, res = RankedServer.with(player, function(s)
		local reward, why = RankedLogic.claimReward(s, track, i)
		return { reward = reward, why = why }
	end)
	if not res or not res.reward then
		event(player, "claimFail", { track = track, i = i, reason = if res then res.why else "noProfile" })
		return false
	end
	grant(player, res.reward)
	event(player, "claimed", { track = track, i = i, reward = res.reward })
	RankedServer.sync(player)
	return true
end

function RankedServer.claimQuest(player: Player, id: string): boolean
	local _, res = RankedServer.with(player, function(s)
		local coins, why = RankedLogic.claimQuest(s, id)
		return { coins = coins, why = why }
	end)
	if not res or not res.coins then
		event(player, "claimFail", { quest = id, reason = if res then res.why else "noProfile" })
		return false
	end
	d().economy.addCoins(player, res.coins, "Quest")
	event(player, "questClaimed", { id = id, coins = res.coins })
	RankedServer.sync(player)
	return true
end

-- Сила ботов по рангу (gameplay_v2): средний Elo ranked-игроков в матче → тир → RankedConfig.BotStrength[тир]
-- (нет ranked-игроков — 1.0). Пишется в workspace-атрибут RankedConfig.BotStrengthAttribute; боты (BotBrain) читают
-- его, когда Daniil решит менять коэффициенты (сейчас везде 1.0 — поведение ботов не меняется).
function RankedServer.updateBotStrength()
	local sum, n = 0, 0
	for _, p in MatchMode.rankedPlayers() do
		local s = RankedServer.state(p)
		if s then
			sum += s.elo
			n += 1
		end
	end
	local k = 1
	if n > 0 then
		local rank = RankedLogic.rankOf(sum / n)
		local v = RankedConfig.BotStrength[rank.tier]
		k = if type(v) == "number" then v else 1
	end
	workspace:SetAttribute(RankedConfig.BotStrengthAttribute, k)
end

local function onEnded(results: { any })
	if not MatchMode.isRanked() then
		MatchMode.markFinished() -- вход в ranked во время итогов/голосования — в зачёт со следующего матча
		return
	end
	local count = #results -- все участники матча (боты тоже): место среди них
	for _, r in results do
		if not r.isBot and r.userId and r.userId > 0 then
			local player = Players:GetPlayerByUserId(r.userId)
			if player and MatchMode.isParticipant(player) then
				RankedServer.applyResult(player, r.place, count, r.kills or 0, false)
			end
		end
	end
	MatchMode.markFinished()
end

local function onRequest(player: Player, msg: { action: string, arg: string })
	if not limiter:allow(player) then
		return
	end
	local a = msg.action
	if a == "sync" then
		RankedServer.sync(player)
	elseif a == "board" then
		if boardLimiter:allow(player) then
			RankedServer.sendBoard(player)
		end
	elseif a == "queue" then
		local ok, why = MatchMode.join(player)
		if not ok then
			event(player, "denied", { reason = why })
		end
		RankedServer.sync(player)
	elseif a == "cancel" then
		MatchMode.cancel(player)
		RankedServer.sync(player)
	elseif a == "claim" then
		local track, idx = string.match(msg.arg, "^(%a+):(%d+)$")
		local i = tonumber(idx)
		if track and i then
			RankedServer.claim(player, track, i)
		end
	elseif a == "quest" then
		RankedServer.claimQuest(player, msg.arg)
	end
end

-- Ranked Pass за Robux: предложение "rp:<сезон>" (продукт EconomyConfig.DevProducts[RankedConfig.Pass.Product]).
local function registerOffer()
	local season = RankedLogic.seasonAt(os.time())
	Catalog.registerKind("rp", {
		resolve = function(id: string)
			if tonumber(id) == RankedLogic.seasonAt(os.time()) then
				return { product = RankedConfig.Pass.Product, limit = nil }
			end
			return nil
		end,
		grant = function(data: any, id: string)
			data.ranked = RankedLogic.sanitize(data.ranked, os.time())
			data.ranked.passSeason = tonumber(id) or 0
		end,
		owns = function(data: any, id: string): boolean
			local s = RankedLogic.sanitize(data.ranked, os.time())
			return s.passSeason == tonumber(id)
		end,
		defaults = { [RankedConfig.Pass.Product] = "rp:" .. tostring(season) },
	})
end

function RankedServer.start(dp: Deps)
	deps = dp
	registerOffer()
	RankedBoard.start()
	MatchMode.start()

	dp.profileManager:onLoaded(function(player: Player, _data: any)
		local _, left = RankedServer.with(player, function(s)
			return s.pend
		end)
		if type(left) == "number" and left > 0 and not MatchMode.isParticipant(player) then
			RankedServer.applyResult(player, left, left, 0, true) -- не доиграл прошлый ranked-матч
		end
		local s = RankedServer.state(player)
		if s and s.matches > 0 then
			RankedBoard.submit(player, s.elo)
		end
		RankedServer.sync(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
		boardLimiter:clear(player)
	end)

	Zap.RankedRequest.SetCallback(onRequest)
	dp.matchEnded:Connect(onEnded)

	MatchMode.Started:Connect(function(isRanked: boolean, list: { Player }, moved: { Player })
		if isRanked then
			local n = MatchMode.count() -- pend: уход = последнее место из полного состава
			for _, p in list do
				RankedServer.with(p, function(s)
					s.pend = n
				end)
				event(p, "started", { count = n })
			end
			for _, p in moved do
				event(p, "moved", {})
			end
		end
		syncAll()
		RankedServer.updateBotStrength()
	end)
	MatchMode.Left:Connect(function(player: Player, count: number)
		RankedServer.applyResult(player, count, count, 0, true)
		RankedServer.updateBotStrength()
	end)
	MatchMode.Denied:Connect(function(player: Player, reason: string)
		event(player, "denied", { reason = reason })
		RankedServer.sync(player)
	end)
	MatchMode.QueueChanged:Connect(syncAll)
	-- Purchase Ranked Pass: Catalog-вид "rp" меняет профиль внутри PurchaseServer — пересинхронизируемся по ShopResult
	-- клиента (RankedClient шлёт "sync" после ShopResult с offer "rp:*").
	Logger.info("Ranked", `started: season {RankedLogic.seasonAt(os.time())}, min players {MatchMode.minPlayers()}`)
end

return RankedServer
