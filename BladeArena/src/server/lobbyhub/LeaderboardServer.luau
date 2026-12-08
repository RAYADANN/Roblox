--!strict
-- Глобальные лидерборды лобби (coder-lb 30.11; отчёт docs/reports/lobby_lb_v1.md).
-- Сбор: playtime (тик PlaytimeTick), kills (CombatServer.Kill), wins (MatchServer.Ended, place 1), robux (PurchaseServer
-- пишет в профиль сам, см. LeaderStats). Хранение: профиль stats + OrderedDataStore LB_<stat>_<ver> (UserId → целое).
-- Запись — только изменившееся, раз в WriteEvery и при выходе; чтение топ-10 — раз в ReadEvery. Rating — RankedBoard.
-- Клиентам — кеш (Zap LeaderboardSync), поверх стора — свежие значения игроков сервера. DataStore недоступен
-- (Studio без API) — таблица только из игроков сервера (source "local").

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local LeaderboardConfig = require(ReplicatedStorage.shared.config.LeaderboardConfig)
local LeaderStats = require(ReplicatedStorage.shared.lobbyhub.LeaderStats)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local LeaderModels = require(script.Parent.LeaderModels)
local RateLimiter = require(script.Parent.Parent.util.RateLimiter)
local Zap = require(script.Parent.Parent.net.NetServer)

export type Deps = {
	profileManager: any,
	combat: any, -- CombatServer (Kill)
	matchEnded: any, -- Signal (results)
	rankedBoard: any?, -- RankedBoard (get)
}
type Entry = { u: number, n: string, v: number }

local CFG = LeaderboardConfig
local LeaderboardServer = {}

local pm: any = nil
local rankedBoard: any = nil
local stores: { [string]: OrderedDataStore } = {}
local storeOk = true
local storeTop: { [string]: { Entry } } = {} -- stat → топ из стора
local storeRead = false
local written: { [number]: { [string]: number } } = {} -- что уже лежит в сторе
local known: { [number]: { name: string, stats: { [string]: number } } } = {} -- игроки сервера (и вышедшие до записи)
local names: { [number]: string } = {}
local fake: { [string]: { Entry } } = {} -- Studio: тестовые строки
local lastJson = ""
local joined: { [Player]: number } = {}

local function getStore(stat: string): OrderedDataStore?
	if not storeOk then
		return nil
	end
	local s = stores[stat]
	if s then
		return s
	end
	local ok, res = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, `{CFG.StorePrefix}{stat}_{CFG.StoreVersion}`)
	if not ok then
		Logger.warn("Leaderboard", `OrderedDataStore unavailable: {tostring(res)} → local boards`)
		storeOk = false
		return nil
	end
	stores[stat] = res
	return res
end

local function snapshot(player: Player)
	local data = pm:get(player)
	if not data then
		return
	end
	local s = LeaderStats.ensure(data)
	local copy = {}
	for _, f in LeaderStats.Fields do
		copy[f] = s[f]
	end
	names[player.UserId] = player.DisplayName
	known[player.UserId] = { name = player.DisplayName, stats = copy }
end

local function add(player: Player, field: string, n: number)
	pm:mutate(player, function(d: any)
		LeaderStats.add(d, field, n)
	end)
	snapshot(player)
end

-- Записать изменившиеся метрики одного UserId. Yields.
local function writeUser(userId: number)
	local k = known[userId]
	if not k or userId <= 0 then
		return
	end
	local w = written[userId] or {}
	written[userId] = w
	for _, f in LeaderStats.Fields do
		local v = k.stats[f] or 0
		if v > 0 and w[f] ~= v then
			local st = getStore(f)
			if not st then
				return
			end
			local ok, err = pcall(st.SetAsync, st, tostring(userId), v)
			if ok then
				w[f] = v
			else
				Logger.warn("Leaderboard", `write {f} {userId}: {tostring(err)}`)
				if tostring(err):find("API", 1, true) or tostring(err):find("403", 1, true) then
					storeOk = false -- Studio без доступа к API: дальше только локально
					return
				end
			end
		end
	end
end

local function flushAll()
	for userId in known do
		writeUser(userId)
	end
	-- вышедшие и уже записанные больше не нужны
	for userId in known do
		if not Players:GetPlayerByUserId(userId) then
			known[userId] = nil
		end
	end
end

local function resolveNames(ids: { number })
	local need = {}
	for _, id in ids do
		if not names[id] and id > 0 then
			table.insert(need, id)
		end
	end
	if #need == 0 then
		return
	end
	local ok, infos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, need)
	if ok and type(infos) == "table" then
		for _, info in infos do
			names[info.Id] = info.DisplayName
		end
	end
end

local function readAll()
	for _, f in LeaderStats.Fields do
		local st = getStore(f)
		if not st then
			return
		end
		local ok, pages = pcall(st.GetSortedAsync, st, false, CFG.Top)
		if not ok or not pages then
			Logger.warn("Leaderboard", `read {f}: {tostring(pages)} → local`)
			storeOk = false
			return
		end
		local list: { Entry } = {}
		local ids = {}
		for _, item in (pages :: DataStorePages):GetCurrentPage() do
			local id = tonumber(item.key)
			if id then
				table.insert(ids, id)
				table.insert(list, { u = id, n = "", v = item.value })
			end
		end
		resolveNames(ids)
		for _, e in list do
			e.n = names[e.u] or ("Player" .. e.u)
		end
		storeTop[f] = list
	end
	storeRead = true
end

-- Топ метрики: стор (если есть) + свежие значения игроков сервера + тестовые строки.
local function merge(stat: string): { Entry }
	local byId: { [number]: Entry } = {}
	for _, e in storeTop[stat] or {} do
		byId[e.u] = { u = e.u, n = e.n, v = e.v }
	end
	for userId, k in known do
		local v = k.stats[stat] or 0
		local e = byId[userId]
		if e then
			e.v = math.max(e.v, v)
			e.n = k.name
		elseif v > 0 then
			byId[userId] = { u = userId, n = k.name, v = v }
		end
	end
	for _, e in fake[stat] or {} do
		byId[e.u] = e
	end
	local out = {}
	for _, e in byId do
		table.insert(out, e)
	end
	table.sort(out, function(a, b)
		if a.v ~= b.v then
			return a.v > b.v
		end
		return a.u < b.u
	end)
	while #out > CFG.Top do
		table.remove(out)
	end
	return out
end

local function ratingTop(): ({ Entry }, string)
	local out: { Entry } = {}
	local src = "local"
	if rankedBoard then
		local b = rankedBoard.get()
		src = if b.source == "store" then "store" else "local"
		for i, e in b.entries do
			if i > CFG.Top then
				break
			end
			table.insert(out, { u = e.userId, n = e.name, v = e.elo })
		end
	end
	-- игроки сервера, которых ещё нет в таблице Ranked (её кеш обновляется раз в 2 мин; Studio — local)
	local seen: { [number]: boolean } = {}
	for _, e in out do
		seen[e.u] = true
	end
	for _, p in Players:GetPlayers() do
		local data = pm:get(p)
		local elo = data and type(data.ranked) == "table" and data.ranked.elo
		if type(elo) == "number" and not seen[p.UserId] then
			table.insert(out, { u = p.UserId, n = p.DisplayName, v = math.floor(elo) })
		end
	end
	for _, e in fake.Rating or {} do
		table.insert(out, e)
	end
	table.sort(out, function(a, b)
		return a.v > b.v
	end)
	while #out > CFG.Top do
		table.remove(out)
	end
	return out, src
end

local function buildPayload(): { [string]: any }
	local boards = {}
	local src = if storeOk and storeRead then "store" else "local"
	for _, m in CFG.Metrics do
		local entries, s
		if m.stat then
			entries, s = merge(m.stat), src
		else
			entries, s = ratingTop()
		end
		boards[m.id] = { source = s, entries = entries }
		local top = entries[1]
		LeaderModels.set(m.id, if top then top.u else 0, if top then top.n else nil)
	end
	return { boards = boards }
end

local function push(force: boolean?)
	local payload = buildPayload()
	local json = HttpService:JSONEncode(payload)
	if json == lastJson and not force then
		return
	end
	lastJson = json
	for _, p in Players:GetPlayers() do
		Zap.LeaderboardSync.Fire(p, { json = json })
	end
end

function LeaderboardServer.sync(player: Player)
	if lastJson == "" then
		lastJson = HttpService:JSONEncode(buildPayload())
	end
	Zap.LeaderboardSync.Fire(player, { json = lastJson })
end

-- Пересобрать сейчас (dev / после покупки).
function LeaderboardServer.refresh(player: Player?)
	if player then
		snapshot(player)
	end
	push(false)
end

-- Studio: тестовые строки (n штук на каждую таблицу, настоящие UserId Roblox — для аватарок/моделей).
function LeaderboardServer.devFake(n: number)
	local ids = { 1, 156, 261, 2, 3, 4, 5, 6, 7, 8, 9, 10 }
	table.clear(fake)
	if n > 0 then
		resolveNames(ids)
	end
	for mi, m in CFG.Metrics do
		local list = {}
		for i = 1, math.min(n, #ids) do
			local id = ids[(i + mi - 2) % #ids + 1]
			local base = if m.format == "time" then 36000 elseif m.format == "elo" then 2400 elseif m.format == "robux" then 25000 else 5000
			table.insert(list, { u = id, n = names[id] or ("Player" .. id), v = math.floor(base / i) })
		end
		fake[m.stat or m.id] = list
	end
	push(true)
end

function LeaderboardServer.add(player: Player, field: string, n: number)
	add(player, field, n)
	push(false)
end

function LeaderboardServer.start(deps: Deps)
	pm = deps.profileManager
	rankedBoard = deps.rankedBoard

	pm:onLoaded(function(player: Player)
		joined[player] = os.clock()
		snapshot(player)
		LeaderboardServer.sync(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		local t0 = joined[player]
		joined[player] = nil
		if t0 then
			add(player, "playtime", os.clock() - t0) -- профиль ещё активен, если ProfileManager не успел закрыть
		end
		local id = player.UserId
		task.spawn(writeUser, id)
	end)

	deps.combat.Kill:Connect(function(killer: Model?)
		local p = killer and Players:GetPlayerFromCharacter(killer)
		if p then
			add(p, "kills", 1)
		end
	end)
	deps.matchEnded:Connect(function(results: { any })
		for _, r in results do
			if r.place == 1 and not r.isBot and r.userId and r.userId ~= 0 then
				local p = Players:GetPlayerByUserId(r.userId)
				if p then
					add(p, "wins", 1)
				end
			end
		end
		push(false)
	end)

	local limiter = RateLimiter.new(CFG.RequestRate, 10)
	Zap.LeaderboardRequest.SetCallback(function(player: Player)
		if limiter:allow(player) then
			LeaderboardServer.sync(player)
		end
	end)

	task.spawn(function()
		readAll()
		push(true)
		local tPlay, tWrite, tRead, tPush = os.clock(), os.clock(), os.clock(), os.clock()
		while true do
			task.wait(1)
			local now = os.clock()
			if now - tPlay >= CFG.PlaytimeTick then
				tPlay = now
				for p, t0 in joined do
					if p.Parent then
						add(p, "playtime", now - t0)
						joined[p] = now
					end
				end
			end
			if now - tWrite >= CFG.WriteEvery then
				tWrite = now
				flushAll()
			end
			if now - tRead >= CFG.ReadEvery then
				tRead = now
				readAll()
				push(false)
			elseif now - tPush >= CFG.LocalPushEvery then
				tPush = now
				push(false)
			end
		end
	end)
	game:BindToClose(function()
		for p, t0 in joined do
			add(p, "playtime", os.clock() - t0)
		end
		table.clear(joined)
		flushAll()
	end)

	-- Studio-хук: ServerScriptService.LeaderboardDev:Invoke("fake", n) | ("add", field, n) | ("push")
	if RunService:IsStudio() then
		local bf = Instance.new("BindableFunction")
		bf.Name = "LeaderboardDev"
		bf.OnInvoke = function(cmd: string, a: any, b: any)
			if cmd == "fake" then
				LeaderboardServer.devFake(tonumber(a) or 10)
			elseif cmd == "add" then
				local p = Players:GetPlayers()[1]
				if p then
					LeaderboardServer.add(p, tostring(a), tonumber(b) or 1)
				end
			elseif cmd == "push" then
				push(true)
			end
			return lastJson
		end
		bf.Parent = game:GetService("ServerScriptService")
	end
end

return LeaderboardServer
