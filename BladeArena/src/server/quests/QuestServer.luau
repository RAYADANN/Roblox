--!strict
-- Задания на сервере (UI v4 этап 6, RA B4/E5). Авторитет: прогресс, сбросы (UTC), Claim, награды, XP.
-- Профиль: PlayerData.quests (форма — shared/quests/QuestLogic.State). Источники прогресса:
--   CombatServer.Kill / Hit / Thrown (бой), MatchServer.Ended (места), таймер времени в игре (лобби тоже).
-- Награды: монеты — EconomyServer.addCoins(…, "Quest") (2× Coins удваивает), кейсы — EconomyServer.grantCases.
-- XP — LevelServer.addXp (LevelConfig.Xp). Клиенту: QuestSync (JSON, с дебаунсом), QuestEvent "claimed".

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local QuestConfig = require(ReplicatedStorage.shared.config.QuestConfig)
local LevelConfig = require(ReplicatedStorage.shared.config.LevelConfig)
local QuestLogic = require(ReplicatedStorage.shared.quests.QuestLogic)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local RateLimiter = require(script.Parent.Parent.util.RateLimiter)
local Zap = require(script.Parent.Parent.net.NetServer)

export type Deps = {
	profileManager: any,
	economy: any, -- EconomyServer: addCoins, grantCases
	levels: any, -- LevelServer: addXp
	combat: any, -- CombatServer: Kill, Hit, Thrown
	matchEnded: any, -- Signal (results: { { key, isBot, userId, place } })
}

local QuestServer = {}

local deps: Deps? = nil
local dirty: { [Player]: boolean } = {}
local timeAcc: { [Player]: number } = {}
local chain: { [Player]: { at: number, n: number } } = {}
local limiter = RateLimiter.new(QuestConfig.ClaimRate.count, QuestConfig.ClaimRate.window)

local function d(): Deps
	return deps :: Deps
end

-- Изменить состояние заданий игрока (со сбросом периодов). fn получает State; возвращает её результат.
function QuestServer.with(player: Player, fn: (q: QuestLogic.State) -> any): (boolean, any)
	local result = nil
	local ok = d().profileManager:mutate(player, function(data: any)
		local now = os.time()
		data.quests = QuestLogic.sanitize(data.quests, now, player.UserId)
		if QuestLogic.rollover(data.quests, now, player.UserId) then
			dirty[player] = true
		end
		result = fn(data.quests)
	end)
	return ok, result
end

function QuestServer.payload(player: Player): string?
	local data = d().profileManager:get(player)
	if not data or not data.quests then
		return nil
	end
	local q = data.quests :: QuestLogic.State
	local now = os.time()
	local acc = timeAcc[player] or 0
	return HttpService:JSONEncode({
		now = now,
		resets = QuestLogic.resets(now),
		daily = q.daily,
		weekly = q.weekly,
		monthly = q.monthly,
		pt = {
			today = q.pt.today + acc,
			week = q.pt.week + acc,
			month = q.pt.month + acc,
			total = q.pt.total + acc,
			claimed = q.pt.claimed,
		},
	})
end

function QuestServer.sync(player: Player)
	dirty[player] = nil
	local json = QuestServer.payload(player)
	if json then
		Zap.QuestSync.Fire(player, { json = json })
	end
end

-- Прогресс статистики (stat — см. QuestConfig). Синк уйдёт с дебаунсом.
function QuestServer.record(player: Player, stat: string, amount: number)
	local _, moved = QuestServer.with(player, function(q)
		return QuestLogic.apply(q, stat, amount)
	end)
	if moved and #moved > 0 then
		dirty[player] = true
	end
end

local function flushTime(player: Player)
	local acc = timeAcc[player] or 0
	if acc <= 0 then
		return
	end
	timeAcc[player] = 0
	QuestServer.with(player, function(q)
		QuestLogic.addPlaytime(q, acc)
	end)
	dirty[player] = true
end
QuestServer.flushTime = flushTime

-- Забрать награду: проверка и замена квеста — QuestLogic.claim, выдача — экономика, XP — уровни.
function QuestServer.claim(player: Player, kind: string, id: string): boolean
	flushTime(player) -- вехи Playtime: учесть накопленное
	local _, c = QuestServer.with(player, function(q)
		return QuestLogic.claim(q, kind, id, player.UserId)
	end)
	local claim = c :: QuestLogic.Claim?
	if not claim then
		QuestServer.sync(player) -- клиент мог видеть старое состояние
		return false
	end
	local coins = 0
	if claim.reward.coins then
		coins = d().economy.addCoins(player, claim.reward.coins, "Quest")
	end
	if claim.reward.case then
		d().economy.grantCases(player, claim.reward.case, 1)
	end
	QuestServer.sync(player)
	Zap.QuestEvent.Fire(player, {
		kind = "claimed",
		json = HttpService:JSONEncode({ kind = kind, id = id, coins = coins, case = claim.reward.case }),
	})
	Logger.info("Quest", `{player.Name} claimed {kind}:{id} coins={coins} case={claim.reward.case or "-"}`)
	d().levels.addXp(player, LevelConfig.Xp.quest[claim.xpKey] or 0, "quest")
	return true
end

local function playerOf(model: any): Player?
	if typeof(model) == "Instance" and model:IsA("Model") then
		return Players:GetPlayerFromCharacter(model)
	end
	return nil
end

local function onKill(killerModel: Model?, _victim: Model?, _coins: number?, headshot: boolean?)
	local player = playerOf(killerModel)
	if not player then
		return
	end
	local now = os.clock()
	local c = chain[player]
	if c and now - c.at <= QuestConfig.MultiKillWindow then
		c.n += 1
		c.at = now
	else
		c = { at = now, n = 1 }
		chain[player] = c
	end
	QuestServer.record(player, "kills", 1)
	if headshot == true then
		QuestServer.record(player, "headshots", 1) -- coder-hs2
	end
	if (c :: any).n == 2 then
		QuestServer.record(player, "multi", 1) -- одна серия 2+ = один мультикилл
	end
	-- атрибуты счёта бой ставит до сигнала; defer — на всякий случай после всех слушателей
	task.defer(function()
		local k, s = player:GetAttribute("Kills"), player:GetAttribute("Streak")
		if type(k) == "number" then
			QuestServer.record(player, "matchKills", k)
		end
		if type(s) == "number" then
			QuestServer.record(player, "streak", s)
		end
	end)
	d().levels.addXp(player, LevelConfig.Xp.kill + (if headshot == true then LevelConfig.Xp.headshot else 0), "kill")
end

local function onMatchEnded(results: { any })
	local now = os.time()
	for _, r in results do
		if not r.isBot and r.userId and r.userId > 0 then
			local player = Players:GetPlayerByUserId(r.userId)
			if player then
				local _, moved = QuestServer.with(player, function(q)
					return QuestLogic.matchFinished(q, r.place, now)
				end)
				if moved then
					dirty[player] = true
				end
				d().levels.addXp(player, LevelConfig.Xp.place[r.place] or LevelConfig.Xp.finish, "place")
			end
		end
	end
end

function QuestServer.start(dp: Deps)
	deps = dp
	dp.profileManager:onLoaded(function(player: Player, _data: any)
		QuestServer.with(player, function() end)
		QuestServer.sync(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		flushTime(player)
		dirty[player], timeAcc[player], chain[player] = nil, nil, nil
		limiter:clear(player)
	end)

	Zap.QuestRequest.SetCallback(function(player: Player)
		if limiter:allow(player) then
			QuestServer.sync(player)
		end
	end)
	Zap.QuestClaim.SetCallback(function(player: Player, msg)
		if limiter:allow(player) and type(msg.kind) == "string" and type(msg.id) == "string" then
			QuestServer.claim(player, msg.kind, msg.id)
		end
	end)

	dp.combat.Kill:Connect(onKill)
	dp.combat.Hit:Connect(function(attacker: any)
		local player = playerOf(attacker)
		if player then
			QuestServer.record(player, "hits", 1)
		end
	end)
	dp.combat.Thrown:Connect(function(actor: any)
		local player = playerOf(actor)
		if player then
			QuestServer.record(player, "throws", 1)
		end
	end)
	dp.matchEnded:Connect(onMatchEnded)

	-- Время в игре (лобби тоже): +1 с каждую секунду, в профиль — раз в PlaytimeFlush с. Смена суток — сброс + синк.
	task.spawn(function()
		local lastDay = QuestLogic.dayIndex(os.time())
		while true do
			task.wait(1)
			local day = QuestLogic.dayIndex(os.time())
			for _, player in Players:GetPlayers() do
				if dp.profileManager:get(player) then
					timeAcc[player] = (timeAcc[player] or 0) + 1
					if timeAcc[player] >= QuestConfig.PlaytimeFlush then
						flushTime(player)
					end
					if day ~= lastDay then
						flushTime(player)
						QuestServer.sync(player)
					end
				end
			end
			lastDay = day
		end
	end)
	-- Дебаунс синка (броски/попадания идут пачками).
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < QuestConfig.SyncDebounce then
			return
		end
		acc = 0
		for player in dirty do
			if player.Parent then
				QuestServer.sync(player)
			else
				dirty[player] = nil
			end
		end
	end)
end

return QuestServer
