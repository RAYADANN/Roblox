--!strict
-- Лидерборд Ranked: топ-100 по Elo сезона. OrderedDataStore «RankedElo_S<сезон>» (ключ — UserId, значение — целый Elo).
-- Запись Elo игрока — с дебаунсом (RankedConfig.Board.WriteDebounce), чтение топа — раз в RefreshMinutes, клиенты
-- получают кеш. Имена — UserService (кеш). DataStore недоступен (Studio без API access) — таблица строится из
-- игроков этого сервера (source = "local"), чтобы окно работало.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserService = game:GetService("UserService")

local RankedConfig = require(ReplicatedStorage.shared.config.RankedConfig)
local RankedLogic = require(ReplicatedStorage.shared.ranked.RankedLogic)
local Logger = require(ReplicatedStorage.shared.util.Logger)

export type Entry = { userId: number, name: string, elo: number }
export type Board = { entries: { Entry }, updatedAt: number, source: string, season: number }

local RankedBoard = {}

local cfg = RankedConfig.Board
local board: Board = { entries = {}, updatedAt = 0, source = "none", season = 0 }
local pending: { [number]: number } = {} -- userId → Elo к записи
local local_: { [number]: Entry } = {} -- Elo игроков этого сервера (запасной источник)
local names: { [number]: string } = {}
local store: OrderedDataStore? = nil
local storeSeason = 0
local storeOk = true

local function season(): number
	return (RankedLogic.seasonAt(os.time()))
end

local function getStore(): OrderedDataStore?
	local s = season()
	if store and storeSeason == s then
		return store
	end
	local ok, res = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, cfg.StorePrefix .. tostring(s))
	if not ok then
		if storeOk then
			Logger.warn("Ranked", `OrderedDataStore unavailable: {tostring(res)} → local board`)
		end
		storeOk = false
		return nil
	end
	store, storeSeason = res, s
	return store
end

local function resolveNames(ids: { number })
	local need: { number } = {}
	for _, id in ids do
		if not names[id] then
			local p = Players:GetPlayerByUserId(id)
			if p then
				names[id] = p.DisplayName
			elseif id > 0 then
				table.insert(need, id)
			end
		end
	end
	for i = 1, #need, 100 do
		local chunk = table.move(need, i, math.min(i + 99, #need), 1, {})
		local ok, infos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, chunk)
		if ok and type(infos) == "table" then
			for _, info in infos do
				names[info.Id] = info.DisplayName
			end
		end
	end
end

local function localBoard(): { Entry }
	local out: { Entry } = {}
	for _, e in local_ do
		table.insert(out, e)
	end
	table.sort(out, function(a, b)
		return a.elo > b.elo
	end)
	while #out > cfg.Top do
		table.remove(out)
	end
	return out
end

-- Записать накопленное (раз в WriteDebounce).
local function flushWrites()
	local st = getStore()
	if not st then
		pending = {}
		return
	end
	for userId, elo in pending do
		pending[userId] = nil
		local ok, err = pcall(st.SetAsync, st, tostring(userId), math.floor(elo))
		if not ok then
			Logger.warn("Ranked", `board write {userId}: {tostring(err)}`)
		end
	end
end

local function refresh()
	local st = getStore()
	local entries: { Entry } = {}
	local source = "local"
	if st then
		local ok, pages = pcall(st.GetSortedAsync, st, false, cfg.Top)
		if ok and pages then
			local page = (pages :: DataStorePages):GetCurrentPage()
			local ids: { number } = {}
			for _, item in page do
				local id = tonumber(item.key)
				if id then
					table.insert(ids, id)
				end
			end
			resolveNames(ids)
			for _, item in page do
				local id = tonumber(item.key)
				if id then
					table.insert(entries, { userId = id, name = names[id] or ("Player" .. id), elo = item.value })
				end
			end
			source = "store"
		else
			Logger.warn("Ranked", `board read failed: {tostring(pages)} → local board`)
		end
	end
	if source == "local" then
		entries = localBoard()
	end
	board = { entries = entries, updatedAt = os.time(), source = source, season = season() }
end

-- Elo игрока изменился (после матча / при входе).
function RankedBoard.submit(player: Player, elo: number)
	local id = player.UserId
	names[id] = player.DisplayName
	local_[id] = { userId = id, name = player.DisplayName, elo = math.floor(elo) }
	if id > 0 then
		pending[id] = elo
	end
	if board.source ~= "store" then
		board.entries = localBoard() -- локальная таблица — сразу
	end
end

function RankedBoard.get(): Board
	return board
end

-- Место игрока в топе (nil — не в топ-100).
function RankedBoard.position(userId: number): number?
	for i, e in board.entries do
		if e.userId == userId then
			return i
		end
	end
	return nil
end

-- Тест-хук: обновить таблицу сейчас.
function RankedBoard.refreshNow()
	flushWrites()
	refresh()
end

function RankedBoard.start()
	task.spawn(function()
		refresh()
		local lastRead = os.clock()
		while true do
			task.wait(cfg.WriteDebounce)
			flushWrites()
			if os.clock() - lastRead >= cfg.RefreshMinutes * 60 then
				lastRead = os.clock()
				refresh()
			end
		end
	end)
	game:BindToClose(function()
		flushWrites()
	end)
end

return RankedBoard
