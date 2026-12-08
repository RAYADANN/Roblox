--!strict
-- StatBoardService (progression, 11.11 — GDD «Решения Daniil 11.11 12:06» п.4): табло лобби TOP SPENDERS (Robux,
-- всё время) и MOST PLAYED (минуты в игре, всё время). OrderedDataStore, запись и чтение раз в RefreshSeconds, кэш,
-- Zap StatBoardSync всем (+ при входе). Без доступа к API (Studio) — топ игроков этого сервера.
--   Учёт Robux: AddSpent(player, robux) — MonetizationService.processReceipt (developer products, внутри той же записи
--   профиля, что и PurchaseHistory) + PromptGamePassPurchaseFinished здесь (цена пропуска — GetProductInfo).
--   Профиль: Data.RobuxSpent (число). Время — PlaytimeService.TotalSeconds (Data.PlaySecondsTotal).
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")

local server = script.Parent.Parent
local Net = require(server:WaitForChild("net"):WaitForChild("NetServer")) :: any
local DataService = require(server:WaitForChild("Services"):WaitForChild("DataService"))
local PlaytimeService = require(script.Parent:WaitForChild("PlaytimeService"))

local StatBoardService = {}
StatBoardService.RefreshSeconds = 60
StatBoardService.Top = 10
StatBoardService.Stores = { Spenders = "TopSpenders_v1", Played = "MostPlayed_v1" }

type Entry = { userId: number, name: string, value: number }
local KINDS = { "Spenders", "Played" }
local stores: { [string]: OrderedDataStore? } = {}
local cache: { [string]: { Entry } } = { Spenders = {}, Played = {} }
local written: { [string]: { [number]: number } } = { Spenders = {}, Played = {} } -- последнее записанное значение
local names: { [number]: string } = {}
local apiOk = true
local listeners: { (kind: string, list: { Entry }) -> () } = {}

-- lb 19.11: подписка на обновление топа (StatChampionService — аватар №1 у табло). Зовётся после каждого Refresh.
function StatBoardService.OnRefreshed(fn: (kind: string, list: { Entry }) -> ())
	table.insert(listeners, fn)
end

-- Studio-тест без записи в DataStore: атрибут workspace.LeaderboardDevMock = true (только Studio, только в Play)
local function devMock(): boolean
	return RunService:IsStudio() and workspace:GetAttribute("LeaderboardDevMock") == true
end
local function mockTop(kind: string): { Entry }
	local ids = if kind == "Spenders" then { 261, 156, 1, 2, 3, 4, 5, 6, 7, 8 } else { 1, 261, 156, 2, 3, 4, 5, 6, 7, 8 }
	local list = {}
	for i, uid in ids do
		list[i] = { userId = uid, name = "Mock" .. kind .. i, value = (if kind == "Spenders" then 25000 else 6200) - i * 37 * i }
	end
	return list
end

local function value(kind: string, player: Player): number
	if kind == "Spenders" then
		local d: any = DataService.Get(player)
		return if d then math.floor(tonumber(d.RobuxSpent) or 0) else 0
	end
	return math.floor(PlaytimeService.TotalSeconds(player) / 60)
end

-- Robux за покупку. data — profile.Data, если вызов внутри ProcessReceipt (запись вместе с PurchaseHistory).
function StatBoardService.AddSpent(player: Player, robux: number, data: any?)
	robux = math.max(0, math.floor(tonumber(robux) or 0))
	if robux <= 0 then
		return
	end
	local d: any = data or DataService.Get(player)
	if not d then
		return
	end
	d.RobuxSpent = math.floor((tonumber(d.RobuxSpent) or 0) + robux)
	print(("[StatBoard] %s spent %d R$ (total %d)"):format(player.Name, robux, d.RobuxSpent))
end

local function nameOf(userId: number): string
	local n = names[userId]
	if n then
		return n
	end
	local p = Players:GetPlayerByUserId(userId)
	if p then
		n = p.DisplayName
	else
		local ok, res = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		n = if ok and type(res) == "string" then res else "Player"
	end
	names[userId] = n
	return n :: string
end

local function localTop(kind: string): { Entry }
	local list: { Entry } = {}
	for _, p in Players:GetPlayers() do
		local v = value(kind, p)
		if v > 0 then
			table.insert(list, { userId = p.UserId, name = p.DisplayName, value = v })
		end
	end
	table.sort(list, function(a, b)
		return a.value > b.value
	end)
	while #list > StatBoardService.Top do
		table.remove(list)
	end
	return list
end

local function flush(kind: string)
	local store = stores[kind]
	if not store then
		return
	end
	for _, p in Players:GetPlayers() do
		local v = value(kind, p)
		if v > 0 and v ~= written[kind][p.UserId] then
			local ok, err = pcall((store :: any).SetAsync, store, tostring(p.UserId), v)
			if ok then
				written[kind][p.UserId] = v
			else
				apiOk = false
				warn("[StatBoard] write failed:", kind, err)
				return
			end
		end
	end
end

local function read(kind: string): { Entry }?
	local store = stores[kind]
	if not store or not apiOk then
		return nil
	end
	local ok, pages = pcall((store :: any).GetSortedAsync, store, false, StatBoardService.Top)
	if not ok then
		apiOk = false
		warn("[StatBoard] OrderedDataStore unavailable → top of this server:", pages)
		return nil
	end
	local list: { Entry } = {}
	for _, row in (pages :: any):GetCurrentPage() do
		local uid = tonumber(row.key)
		if uid then
			table.insert(list, { userId = uid, name = "", value = math.floor(tonumber(row.value) or 0) })
		end
	end
	for _, en in list do
		en.name = nameOf(en.userId)
	end
	return list
end

local function payload(kind: string): any
	local entries = {}
	for i, en in cache[kind] do
		if i > StatBoardService.Top then
			break
		end
		table.insert(entries, { userId = en.userId, name = string.sub(en.name, 1, 32), value = math.clamp(en.value, 0, 4294967295) })
	end
	return { kind = kind, entries = entries }
end

function StatBoardService.Refresh()
	local mock = devMock()
	for _, kind in KINDS do
		if mock then
			cache[kind] = mockTop(kind)
		elseif apiOk then
			flush(kind)
		end
		local list = if mock then nil else read(kind)
		if mock then
			-- cache уже заполнен моком
		elseif list then
			-- игроки этого сервера — с живыми значениями (OrderedDataStore отстаёт до минуты)
			for _, p in Players:GetPlayers() do
				local v = value(kind, p)
				local found = false
				for _, en in list do
					if en.userId == p.UserId then
						en.value, found = math.max(en.value, v), true
					end
				end
				if not found and v > 0 then
					table.insert(list, { userId = p.UserId, name = p.DisplayName, value = v })
				end
			end
			table.sort(list, function(a, b)
				return a.value > b.value
			end)
			cache[kind] = list
		else
			cache[kind] = localTop(kind)
		end
		Net.StatBoardSync.FireAll(payload(kind))
		for _, fn in listeners do
			task.spawn(fn, kind, cache[kind])
		end
	end
end

function StatBoardService.Get(kind: string): { Entry }
	return cache[kind] or {}
end

local started = false
function StatBoardService.Start()
	if started then
		return
	end
	started = true
	for _, kind in KINDS do
		local ok, store = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, StatBoardService.Stores[kind])
		stores[kind] = if ok then store else nil
		if not ok then
			apiOk = false
		end
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		if not purchased then
			return
		end
		local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, passId, Enum.InfoType.GamePass)
		if ok and type(info) == "table" then
			DataService.WaitForProfile(player)
			StatBoardService.AddSpent(player, tonumber((info :: any).PriceInRobux) or 0)
		end
	end)
	local function onLoaded(player: Player)
		for _, kind in KINDS do
			Net.StatBoardSync.Fire(player, payload(kind))
		end
	end
	DataService.OnLoaded:Connect(onLoaded)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("LeaderboardDevMock"):Connect(function()
			task.spawn(StatBoardService.Refresh)
		end)
	end
	task.spawn(function()
		task.wait(5)
		while true do
			StatBoardService.Refresh()
			task.wait(StatBoardService.RefreshSeconds)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		for _, kind in KINDS do
			local store = stores[kind]
			local v = value(kind, p)
			if store and apiOk and v > 0 and v ~= written[kind][p.UserId] then
				task.spawn(pcall, (store :: any).SetAsync, store, tostring(p.UserId), v)
			end
			written[kind][p.UserId] = nil
		end
	end)
end

return StatBoardService
