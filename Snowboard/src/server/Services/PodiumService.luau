--!strict
-- PodiumService (coder-systems v3, GDD «Пьедесталы в лобби»): топ-3 по лучшему Style Score — статуи игроков в их
-- экипировке, с их доской и кастомом.
--   lb 19.11 (Daniil): ОДИН источник для пьедестала и табло TOP RIDERS — список AllTime длиной RunConfig.Podium.Top (10):
--   OrderedDataStore StyleBest_v1 (лучший Style Score одного заезда за всё время, Data.BestStyle) + живые значения
--   игроков этого сервера (ODS отстаёт на FlushSeconds). Пьедестал = ранги 1–3, табло = все 10, Zap PodiumSync AllTime.
--   Studio-тест без записи в DataStore: атрибут workspace.LeaderboardDevMock = true (только в Play, только Studio).
--   Точки ставит builder: Parts тег `Podium`, атрибут Rank (1..3), атрибут Board = "AllTime" (по умолчанию) | "Server".
--   Статуя стоит на верхней грани точки, лицом по LookVector точки. Тегов нет — тихо ждём (GetInstanceAddedSignal).
--   Server  — игроки на сервере (Data.BestStyle).
--   AllTime — OrderedDataStore RunConfig.Podium.OrderedStore (UserId → BestStyle, запись пачкой раз в FlushSeconds) +
--             DataStore CardStore (UserId → экипировка/доска/имя для статуи оффлайн-игрока); кэш топа RefreshSeconds.
--             DataStore недоступен (Studio без API) → AllTime-точки показывают топ сервера.
--   Статуя: R15 из HumanoidDescription игрока + Util/Gear + BoardService.Attach(кастом), всё Anchored, без коллизий,
--   папка workspace.PodiumStatues, атрибуты UserId / PlayerName / Rank / Style, тег PodiumStatue (для табличек ui/builder).
--   Клиентам — Zap PodiumSync (kind, entries) → RunClient.Podium(kind) / RunClient.PodiumChanged.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local RunConfig = require(Shared:WaitForChild("RunConfig"))
local BoardConfig = require(Shared:WaitForChild("BoardConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local BoardService = require(script.Parent:WaitForChild("BoardService"))
local Gear = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("Gear"))
local Poses = require(script.Parent.Parent:WaitForChild("Podium"):WaitForChild("Poses"))
local Avatar = require(script.Parent.Parent:WaitForChild("Podium"):WaitForChild("Avatar"))
local RunService = game:GetService("RunService")

local PodiumService = {}
local P = RunConfig.Podium

type Custom = { Graphic: string, EdgeColor: string, Bindings: string, Sticker: string }
export type Entry = { rank: number, userId: number, name: string, style: number, gear: { [string]: string }, board: string, custom: Custom }

local EMPTY: Custom = { Graphic = "", EdgeColor = "", Bindings = "", Sticker = "" }
local serverTop: { Entry } = {}
local allTop: { Entry } = {} -- итог AllTime: storeTop + живые игроки сервера, длина ≤ P.Top
local storeTop: { Entry } = {} -- последнее чтение OrderedDataStore (сырое, без живых значений)
local dsOk = true
local ordered: OrderedDataStore? = nil
local cards: DataStore? = nil
local pending: { [number]: number } = {} -- UserId → лучший Style (ждёт записи)
local pendingCard: { [number]: any } = {}
local lastBest: { [Player]: number } = {}
local cardCache: { [number]: { t: number, card: any } } = {}
local names: { [number]: string } = {}
local statues: { [BasePart]: { model: Model?, sig: string, token: number } } = {}
local folder: Folder? = nil

-- ── данные ──────────────────────────────────────────────────────────────────────────────────────────
local function cardOf(player: Player, d: DataService.Data): any
	local board = DataService.EquippedBoard(d)
	return { Name = string.sub(player.DisplayName, 1, 32), Gear = DataService.Equipped(d), Board = board, Custom = DataService.BoardCustom(d, board) }
end

local function entryFrom(userId: number, style: number, card: any): Entry
	local custom = EMPTY
	if type(card) == "table" and type(card.Custom) == "table" then
		custom = {
			Graphic = tostring(card.Custom.Graphic or ""),
			EdgeColor = tostring(card.Custom.EdgeColor or ""),
			Bindings = tostring(card.Custom.Bindings or ""),
			Sticker = tostring(card.Custom.Sticker or ""),
		}
	end
	local gear = {}
	if type(card) == "table" and type(card.Gear) == "table" then
		for k, v in card.Gear do
			if type(k) == "string" and type(v) == "string" then
				gear[k] = v
			end
		end
	end
	local board = if type(card) == "table" and BoardConfig.ById[card.Board] then card.Board else BoardConfig.Default
	return {
		rank = 0,
		userId = userId,
		name = if type(card) == "table" and type(card.Name) == "string" then card.Name else ("Player " .. userId),
		style = style,
		gear = gear,
		board = board,
		custom = custom,
	}
end

local function sig(e: Entry?): string
	if not e then
		return ""
	end
	local g = {}
	for k, v in e.gear do
		table.insert(g, k .. "=" .. v)
	end
	table.sort(g)
	local c = e.custom
	return table.concat({ tostring(e.userId), e.board, c.Graphic, c.EdgeColor, c.Bindings, c.Sticker, table.concat(g, ",") }, "|")
end

local function toNet(kind: string, list: { Entry }): any
	local entries = {}
	for i, e in list do
		entries[i] = {
			rank = e.rank,
			userId = e.userId,
			name = e.name,
			style = math.clamp(math.floor(e.style), 0, 4294967295),
			gear = DataService.EquipList(e.gear),
			board = e.board,
			custom = DataService.CustomNet(e.board, e.custom :: any),
		}
	end
	return { kind = kind, entries = entries }
end

local function buildServerTop()
	local list: { Entry } = {}
	for _, p in Players:GetPlayers() do
		local d = DataService.Get(p)
		if d and d.BestStyle > 0 then
			table.insert(list, entryFrom(p.UserId, d.BestStyle, cardOf(p, d)))
		end
	end
	table.sort(list, function(a, b)
		return a.style > b.style
	end)
	while #list > P.Top do
		table.remove(list)
	end
	for i, e in list do
		e.rank = i
	end
	serverTop = list
end

-- Studio-тест (lb 19.11): фейковый топ без DataStore. Включается атрибутом workspace.LeaderboardDevMock только в Studio.
local function devMock(): boolean
	return RunService:IsStudio() and workspace:GetAttribute("LeaderboardDevMock") == true
end
local MOCK_IDS = { 156, 1, 261, 2, 3, 4, 5, 6, 7, 8 }
local function mockTop(): { Entry }
	local list = {}
	for i, uid in MOCK_IDS do
		local e = entryFrom(uid, 52000 - i * 4100, { Name = "MockRider" .. i })
		e.rank = i
		list[i] = e
	end
	return list
end

-- AllTime = OrderedDataStore + живые лучшие заезды игроков этого сервера (одна сортировка, один список)
local function mergeAllTime()
	if devMock() then
		allTop = mockTop()
		return
	end
	local list: { Entry } = {}
	local at: { [number]: number } = {}
	for _, e in storeTop do
		local c = table.clone(e)
		table.insert(list, c)
		at[c.userId] = #list
	end
	for _, p in Players:GetPlayers() do
		local d = DataService.Get(p)
		if d and d.BestStyle > 0 then
			local e = entryFrom(p.UserId, d.BestStyle, cardOf(p, d))
			local i = at[p.UserId]
			if i then
				e.style = math.max(e.style, list[i].style)
				list[i] = e
			else
				table.insert(list, e)
			end
		end
	end
	table.sort(list, function(a, b)
		if a.style ~= b.style then
			return a.style > b.style
		end
		return a.userId < b.userId -- стабильный порядок при равенстве (табло и пьедестал не «прыгают»)
	end)
	while #list > P.Top do
		table.remove(list)
	end
	for i, e in list do
		e.rank = i
	end
	allTop = list
end

-- ── статуи ──────────────────────────────────────────────────────────────────────────────────────────
local function getFolder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = workspace:FindFirstChild("PodiumStatues")
	if not (f and f:IsA("Folder")) then
		f = Instance.new("Folder")
		f.Name = "PodiumStatues"
		f.Parent = workspace
	end
	folder = f :: Folder
	return f :: Folder
end

local function buildStatue(e: Entry, spot: BasePart): Model?
	local m, hum, root = Avatar.Rig(e.userId, e.name) -- lb 19.11: общий код с чемпионами табло (Podium/Avatar)
	if not m or not hum or not root then
		return nil
	end
	-- v4: статуя в позе (Podium/Poses по месту): анкерится только HRP, остальное держат Motor6D (C0 = поза, видно всем)
	local pose = Poses.ForRank(e.rank)
	local floorY = Avatar.StandOn(m, hum, root, spot) -- ноги на верхе точки (доска в руках, не под ногами)
	pcall(Poses.Apply, m, pose)
	m.Parent = getFolder()
	pcall(Gear.Apply, m, e.gear)
	local okB, errB = pcall(BoardService.Attach, m, e.board, e.custom, CFrame.new(0, -floorY, 0) * pose.Board)
	if not okB then
		warn("[Podium] statue board failed:", errB)
	end
	Avatar.Seal(m, root)
	m:SetAttribute("Pose", pose.Name)
	m:SetAttribute("UserId", e.userId)
	m:SetAttribute("PlayerName", e.name)
	m:SetAttribute("Rank", e.rank)
	m:SetAttribute("Style", e.style)
	CollectionService:AddTag(m, "PodiumStatue")
	return m
end

local function listFor(spot: BasePart): { Entry }
	if spot:GetAttribute("Board") == "Server" then
		return serverTop
	end
	return allTop -- = табло TOP RIDERS (без DataStore — это игроки сервера)
end

local function refreshSpot(spot: BasePart)
	if not spot:IsDescendantOf(workspace) then
		return
	end
	local rank = tonumber(spot:GetAttribute("Rank")) or 0
	local e = listFor(spot)[rank]
	local s = sig(e)
	local st = statues[spot] or { model = nil, sig = "", token = 0 }
	statues[spot] = st
	if st.sig == s and (s == "" or (st.model and st.model.Parent)) then
		return
	end
	st.sig = s
	st.token += 1
	local my = st.token
	if st.model then
		st.model:Destroy()
		st.model = nil
	end
	if not e then
		return
	end
	task.spawn(function()
		local m = buildStatue(e :: Entry, spot)
		if st.token ~= my then
			if m then
				m:Destroy() -- пока строили, топ сменился
			end
			return
		end
		st.model = m
	end)
end

local function refreshAll()
	for _, spot in CollectionService:GetTagged("Podium") do
		if spot:IsA("BasePart") then
			refreshSpot(spot)
		end
	end
end

-- ── DataStore ───────────────────────────────────────────────────────────────────────────────────────
local function readCard(userId: number): any
	local c = cardCache[userId]
	if c and os.clock() - c.t < P.RefreshSeconds then
		return c.card
	end
	local card = nil
	if cards then
		local ok, res = pcall((cards :: any).GetAsync, cards, tostring(userId))
		card = if ok then res else nil
	end
	cardCache[userId] = { t = os.clock(), card = card }
	return card
end

-- имя для строки табло, если у игрока нет карточки (вошёл в топ до карточек)
local function nameOf(userId: number): string
	local n = names[userId]
	if not n then
		local ok, res = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		n = if ok and type(res) == "string" then res else ("Player " .. userId)
		names[userId] = n
	end
	return n :: string
end

local function refreshAllTime()
	if devMock() or not dsOk or not ordered then
		mergeAllTime()
		return
	end
	local ok, pages = pcall((ordered :: any).GetSortedAsync, ordered, false, P.Top)
	if not ok then
		dsOk = false
		warn("[Podium] OrderedDataStore unavailable → AllTime = top of this server:", pages)
		mergeAllTime()
		return
	end
	local list: { Entry } = {}
	for i, item in (pages :: any):GetCurrentPage() do
		local userId = tonumber(item.key) or 0
		local online = Players:GetPlayerByUserId(userId)
		local d = online and DataService.Get(online)
		local card = if online and d then cardOf(online, d) else readCard(userId)
		if type(card) ~= "table" then
			card = { Name = nameOf(userId) }
		end
		local e = entryFrom(userId, tonumber(item.value) or 0, card)
		e.rank = i
		list[i] = e
	end
	storeTop = list
	mergeAllTime()
end

local function flush()
	if devMock() or not dsOk or not ordered then
		table.clear(pending)
		table.clear(pendingCard)
		return
	end
	for userId, style in pending do
		pending[userId] = nil
		local ok, err = pcall(function()
			(ordered :: any):UpdateAsync(tostring(userId), function(old)
				return math.max(tonumber(old) or 0, style)
			end)
		end)
		if not ok then
			warn("[Podium] ordered write failed:", err)
		end
	end
	for userId, card in pendingCard do
		pendingCard[userId] = nil
		if cards then
			pcall((cards :: any).SetAsync, cards, tostring(userId), card)
			cardCache[userId] = { t = os.clock(), card = card }
		end
	end
end

local function broadcast(player: Player?)
	local a, b = toNet("Server", serverTop), toNet("AllTime", allTop)
	if player then
		Net.PodiumSync.Fire(player, a)
		Net.PodiumSync.Fire(player, b)
	else
		Net.PodiumSync.FireAll(a)
		Net.PodiumSync.FireAll(b)
	end
end

local scheduled = false
local function schedule()
	if scheduled then
		return
	end
	scheduled = true
	task.delay(P.ServerRebuildDelay, function()
		scheduled = false
		buildServerTop()
		mergeAllTime()
		refreshAll()
		broadcast()
	end)
end

local function onChanged(player: Player, d: DataService.Data)
	local prev = lastBest[player]
	local best = d.BestStyle
	lastBest[player] = best
	if best > 0 then
		local card = cardOf(player, d)
		local improved = prev ~= nil and best > prev
		local third = allTop[3]
		if improved then
			pending[player.UserId] = best
		end
		-- карточка нужна тем, кто может стоять на пьедестале всех времён
		if improved or not third or best >= third.style then
			pendingCard[player.UserId] = card
		end
	end
	schedule()
end

function PodiumService.Start()
	local okDs = pcall(function()
		ordered = DataStoreService:GetOrderedDataStore(P.OrderedStore)
		cards = DataStoreService:GetDataStore(P.CardStore)
	end)
	dsOk = okDs and game.PlaceId ~= 0
	if not dsOk then
		print("[Podium] no DataStore (unpublished place / Studio without API) → AllTime = top of this server")
	end
	DataService.OnLoaded:Connect(function(player: Player, d: DataService.Data)
		lastBest[player] = d.BestStyle
		if d.BestStyle > 0 then
			pending[player.UserId] = d.BestStyle -- старые рекорды (до v3) тоже попадают в топ всех времён
			pendingCard[player.UserId] = cardOf(player, d)
		end
		schedule()
		broadcast(player)
	end)
	DataService.OnChanged:Connect(onChanged)
	Players.PlayerRemoving:Connect(function(p)
		lastBest[p] = nil
		schedule()
	end)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("LeaderboardDevMock"):Connect(schedule)
	end
	CollectionService:GetInstanceAddedSignal("Podium"):Connect(function(inst)
		if inst:IsA("BasePart") then
			refreshSpot(inst)
		end
	end)
	CollectionService:GetInstanceRemovedSignal("Podium"):Connect(function(inst)
		local st = statues[inst :: any]
		if st then
			st.token += 1
			if st.model then
				st.model:Destroy()
			end
			statues[inst :: any] = nil
		end
	end)
	task.spawn(function()
		while true do
			flush()
			refreshAllTime()
			refreshAll()
			broadcast()
			task.wait(P.RefreshSeconds)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(P.FlushSeconds)
			flush()
		end
	end)
	game:BindToClose(flush)
end

return PodiumService
