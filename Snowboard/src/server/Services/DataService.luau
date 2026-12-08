--!strict
-- DataService (coder-systems): ЕДИНСТВЕННЫЙ владелец сохранённых данных (ProfileStore 1.0.3), паттерн Kart PlayerData.
--   PlayerAdded → StartSessionAsync("<UserId>") (сессионная блокировка), AddUserId (GDPR), migrate → Reconcile;
--   PlayerRemoving / BindToClose → EndSession. Studio без API-доступа → ProfileStore сам уходит в MOCK.
-- Остальной код не трогает profile.Data напрямую: Get / Mutate / AddCash / Sync. Каждое Mutate → leaderstats +
-- атрибуты игрока + PlayerDataSync (полный снимок).
-- leaderstats (v3): Level, Style (лучший Style Score), Cash.
-- Атрибуты Player: Board (экипированная доска), Vip, CashX2, UnlockedZones, Level (v3),
--   Fx_Trail / Fx_Landing / Fx_UberFx / Fx_CrashFinisher (v3: Id эффекта или "" — читает vfx у любого игрока).
-- v3 (DataVersion 3): Level/Xp, BestStyle, ReviveTokens, Cosmetics {Owned, Equipped}, BoardCustom, CasePity,
--   Records[].BestStyle. Миграция v2 → v3 добавляет поля (Reconcile) и чинит битые таблицы.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProfileStore = require(ServerScriptService:WaitForChild("ServerPackages"):WaitForChild("ProfileStore")) :: any
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoardConfig = require(Shared:WaitForChild("BoardConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local RunConfig = require(Shared:WaitForChild("RunConfig"))
local LevelConfig = require(Shared:WaitForChild("LevelConfig"))
local CosmeticConfig = require(Shared:WaitForChild("CosmeticConfig"))
local CaseConfig = require(Shared:WaitForChild("CaseConfig")) -- v5

export type ZoneRecord = {
	BestDistance: number, -- метры
	BestTime: number, -- с, 0 = не пройден
	Finished: boolean,
	Ghost: string, -- base64 буфера призрака (формат coder-ride), "" = нет
	GhostKind: string, -- "Distance" | "Time" | "Cash" — за какой рекорд записан призрак
	BestCash: number, -- v4: лучший заезд по Cash (total после множителя)
	BestCombo: number, -- v4: лучший комбо (очки × множитель)
	BestStyle: number, -- v3: лучший Style Score заезда
}

-- v3: кастом одной доски — Id предметов CosmeticConfig по слотам доски, "" = по умолчанию
export type BoardCustom = { Graphic: string, EdgeColor: string, Bindings: string, Sticker: string }

-- v4: настройки игрока (раньше сессионные в ui SettingsStore). Ключи = SettingsStore / атрибуты Setting_<key>.
export type Settings = {
	Stance: string, -- "Regular" | "Goofy"
	TiltSensitivity: number, -- 0.5..1.5
	MusicVolume: number, -- 0..1
	SfxVolume: number, -- 0..1
	HideGhost: boolean, -- false по умолчанию: призрак рекорда ВКЛЮЧЁН (v5, решение Daniil 12.11, GDD §3-bis)
	CamZoom: number, -- 6..24 studs, 8.2 по умолчанию (v5; нет поля = 8.2)
	HideHats: boolean, -- false по умолчанию; нет поля в старом профиле = false
}

export type Data = {
	DataVersion: number,
	Cash: number,
	OwnedBoards: { [string]: boolean },
	EquippedBoard: string,
	UnlockedZones: number,
	Records: { [string]: ZoneRecord }, -- ключ = tostring(zone) (DataStore JSON: ключи-числа ломают массивы)
	Daily: { Streak: number, LastClaim: number }, -- LastClaim = os.time() последнего получения, 0 = никогда
	Vip: boolean,
	CashX2: boolean,
	Stats: { Runs: number, Crashes: number, Finishes: number, BonesBroken: number, CashEarned: number },
	PurchaseHistory: { string },
	Settings: Settings,
	-- v3
	Level: number,
	Xp: number, -- внутри текущего уровня
	BestStyle: number, -- лучший Style по всем участкам
	ReviveTokens: number,
	Cosmetics: { Owned: { [string]: boolean }, Equipped: { [string]: string } }, -- Equipped: слот → Id (райдер и эффекты)
	BoardCustom: { [string]: BoardCustom }, -- ключ = Id доски
	CasePity: { [string]: number }, -- открытий подряд без Epic+ по кейсу
	-- v5 монетизация (нет поля в старом профиле → Reconcile подставит шаблон)
	XpX2: boolean, -- game pass x2 XP
	StarterPack: boolean, -- Starter Pack куплен (разово на аккаунт)
	Bundles: { [string]: boolean }, -- купленные наборы BundleConfig
	-- v4 play_unlocks: открыто стартов по картам, ключ = tostring(zone) (JSON), значение = сколько первых стартов из
	-- EconomyConfig.StartUnlocks[zone] открыто (0/нет = карта закрыта; PEAK всегда ≥ 1)
	Starts: { [string]: number },
	-- tutorial (11.11): обучение первого заезда пройдено (4 подсказки на трассе). Едет в Net Settings.tutorialDone.
	-- Миграция: нет поля → true, если заезды уже были (Stats.Runs > 0), иначе false.
	TutorialDone: boolean,
	-- offers_onboarding (11.11): Limited Offer — os.time() первого входа (0 = ещё не ставили; ставится при загрузке),
	-- OfferSeen — окно оффера уже показано (один раз; едет в Net Settings.offerSeen).
	OfferStart: number,
	OfferSeen: boolean,
	-- group-reward (11.11): награда за вступление в группу (доска GroupConfig.BOARD) получена. Миграция: нет поля → false.
	GroupRewardClaimed: boolean,
	-- analytics (14.11): маска уже отправленных шагов онбординга (бит n-1 = шаг n, Analytics/Config.Onboarding).
	-- Миграция: нет поля → у кто уже катался (Stats.Runs > 0) все биты (онбординг старых игроков не портит воронку).
	AnalyticsOnb: number,
	-- analytics v2 (19.11): Mask — маска отправленных шагов онбординга v2 (бит n-1 = шаг n, Analytics/Config.Onboarding);
	-- Sessions — число входов (1 = первая сессия → Leave New); RunBase — Stats.Runs в момент TutorialDone (RunNEnd).
	-- AnalyticsOnb (v1) больше не используется. Миграция: нет поля → у кого были заезды / TutorialDone — всё пройдено.
	AnalyticsV2: { Mask: number, Sessions: number, RunBase: number },
}

local DataService = {}

DataService.StoreName = "PlayerData_v1"
DataService.DataVersion = 5 -- v5 (12.11): HideGhost → false у всех один раз (призрак по умолчанию включён); v4 (11.11 play_unlocks): Starts; v2 (10.11): Settings, Records.BestCash/BestCombo; v3: уровни, кастомизация, Style
DataService.MaxGhostBase64 = 33000 -- буфер ≤ 24 КБ (net.zap) → base64 ≤ 32.8 КБ; 3 участка ≈ 100 КБ при лимите профиля 4 МБ

DataService.TEMPLATE = {
	DataVersion = 5,
	Cash = 0,
	OwnedBoards = {}, -- BoardConfig.Default всегда во владении и не хранится
	EquippedBoard = "", -- "" = BoardConfig.Default
	UnlockedZones = 1,
	Records = {},
	Daily = { Streak = 0, LastClaim = 0 },
	Vip = false,
	CashX2 = false,
	Stats = { Runs = 0, Crashes = 0, Finishes = 0, BonesBroken = 0, CashEarned = 0 },
	PurchaseHistory = {},
	Settings = { Stance = "Regular", TiltSensitivity = 1, MusicVolume = 0.6, SfxVolume = 0.8, HideGhost = false, CamZoom = 8.2, HideHats = false },
	Level = 1,
	Xp = 0,
	BestStyle = 0,
	ReviveTokens = 0,
	Cosmetics = { Owned = {}, Equipped = {} },
	BoardCustom = {},
	CasePity = {},
	XpX2 = false,
	StarterPack = false,
	Bundles = {},
	Starts = { ["1"] = 1 },
	TutorialDone = false,
	OfferStart = 0,
	OfferSeen = false,
	GroupRewardClaimed = false,
	AnalyticsOnb = 0,
	AnalyticsV2 = { Mask = 0, Sessions = 0, RunBase = 0 },
} :: Data

local store = ProfileStore.New(DataService.StoreName, DataService.TEMPLATE)
local profiles: { [Player]: any } = {}
local loadedEvent = Instance.new("BindableEvent")
DataService.OnLoaded = loadedEvent.Event -- (player, data)
local changedEvent = Instance.new("BindableEvent")
DataService.OnChanged = changedEvent.Event -- (player, data)

-- sync gear (10.11): черновые Id кастомизации → реальные Id 3d-gear (CosmeticConfig.LegacyIds). Идемпотентно, DataVersion не меняется.
-- Owned: старый Id → новый (Gfx* → графика Rookie и Pine); Equipped/BoardCustom: перенос или очистка; неизвестные Id удаляются.
local function migrateCosmeticIds(d: any)
	local c = d.Cosmetics
	if type(c) ~= "table" then
		return
	end
	local function newIds(old: string): { string }
		local g = CosmeticConfig.LegacyGraphics[old]
		if g then
			return { "Deck_Rookie_" .. g, "Deck_Pine_" .. g }
		end
		local n = CosmeticConfig.LegacyIds[old]
		return if n then { n } else {}
	end
	local add: { string } = {}
	for id in c.Owned do
		if CosmeticConfig.ById[id] == nil then
			for _, n in newIds(id) do
				table.insert(add, n)
			end
			c.Owned[id] = nil
		end
	end
	for _, n in add do
		c.Owned[n] = true
	end
	for slot, id in c.Equipped do
		if type(id) ~= "string" or CosmeticConfig.ById[id] == nil then
			local n = if type(id) == "string" then newIds(id)[1] else nil
			c.Equipped[slot] = if n and CosmeticConfig.ById[n] and CosmeticConfig.ById[n].Slot == slot then n else nil
		end
	end
	if type(d.BoardCustom) == "table" then
		for board, bc in d.BoardCustom do
			if type(bc) == "table" then
				for slot, id in bc do
					if type(id) == "string" and id ~= "" and CosmeticConfig.ById[id] == nil then
						local g = CosmeticConfig.LegacyGraphics[id]
						local n = if g then "Deck_" .. tostring(board) .. "_" .. g else CosmeticConfig.LegacyIds[id]
						bc[slot] = if n and CosmeticConfig.ById[n] then n else ""
					end
				end
			end
		end
	end
end

-- Миграции по DataVersion (до Reconcile). Битые поля → значения по умолчанию, игра не падает.
local function migrate(d: any)
	if type(d.Cash) ~= "number" or d.Cash ~= d.Cash then
		d.Cash = 0
	end
	if type(d.Records) ~= "table" then
		d.Records = {}
	end
	for k, r in d.Records do
		if type(r) ~= "table" then
			d.Records[k] = nil
		end
	end
	if type(d.Settings) ~= "table" then
		d.Settings = nil -- Reconcile подставит значения по умолчанию
	end
	-- v3: битые/старые поля → nil (Reconcile подставит шаблон), числа → в допустимые рамки
	for _, k in { "Cosmetics", "BoardCustom", "CasePity" } do
		if d[k] ~= nil and type(d[k]) ~= "table" then
			d[k] = nil
		end
	end
	if type(d.Cosmetics) == "table" then
		if type(d.Cosmetics.Owned) ~= "table" then
			d.Cosmetics.Owned = {}
		end
		if type(d.Cosmetics.Equipped) ~= "table" then
			d.Cosmetics.Equipped = {}
		end
	end
	if type(d.BoardCustom) == "table" then
		for k, c in d.BoardCustom do
			if type(c) ~= "table" then
				d.BoardCustom[k] = nil
			end
		end
	end
	-- v10: счётчики pity — неотрицательные целые; новый ключ SecretSeraph (гарантия Prism Seraph) по умолчанию 0.
	-- Старый CasePity.Secret (стрик «без Mythic+») больше не читается — удаляем.
	if type(d.CasePity) == "table" then
		for k, v in d.CasePity do
			local n = tonumber(v)
			d.CasePity[k] = if n and n == n then math.max(0, math.floor(n)) else nil
		end
		d.CasePity.Secret = nil
	end
	migrateCosmeticIds(d)
	d.Level = math.clamp(math.floor(tonumber(d.Level) or 1), 1, LevelConfig.MaxLevel)
	d.Xp = math.max(0, math.floor(tonumber(d.Xp) or 0))
	d.BestStyle = math.max(0, math.floor(tonumber(d.BestStyle) or 0))
	d.ReviveTokens = math.clamp(math.floor(tonumber(d.ReviveTokens) or 0), 0, 255)
	-- v4 play_unlocks (Daniil 18:19): карты/старты теперь за Cash. Старые профили (v3 и раньше, когда все зоны были
	-- открыты бесплатно) → открыт только первый старт PEAK, участок 1. Битые значения → целые 0..число стартов карты.
	if (tonumber(d.DataVersion) or 0) < 4 or type(d.Starts) ~= "table" then
		d.Starts = { ["1"] = 1 }
		d.UnlockedZones = 1
	end
	for k, v in d.Starts do
		local z = tonumber(k)
		local list = z and EconomyConfig.StartUnlocks[z]
		local n = tonumber(v)
		d.Starts[k] = if list and n and n == n then math.clamp(math.floor(n), 0, #list) else nil
	end
	d.Starts["1"] = math.max(d.Starts["1"] or 0, 1)
	-- tutorial (11.11): старый профиль без флага — кто уже катался, обучение не видит. До Reconcile (иначе шаблон false).
	if type(d.TutorialDone) ~= "boolean" then
		local runs = if type(d.Stats) == "table" then tonumber(d.Stats.Runs) or 0 else 0
		d.TutorialDone = runs > 0
	end
	-- v5 (Daniil 12.11): призрак рекорда по умолчанию ВКЛЮЧЁН. Признака «менял сам» в профиле нет → один раз всем
	-- старым профилям (DataVersion < 5) HideGhost = false; дальше выбор игрока в Settings сохраняется как обычно.
	if (tonumber(d.DataVersion) or 0) < 5 and type(d.Settings) == "table" then
		d.Settings.HideGhost = false
	end
	-- group-reward (11.11): флаг награды за группу — только boolean (битое → false)
	if type(d.GroupRewardClaimed) ~= "boolean" then
		d.GroupRewardClaimed = false
	end
	-- analytics (14.11): до Reconcile (иначе шаблон 0 и старый игрок попал бы в онбординг как новый)
	if type(d.AnalyticsOnb) ~= "number" then
		local runs = if type(d.Stats) == "table" then tonumber(d.Stats.Runs) or 0 else 0
		d.AnalyticsOnb = if runs > 0 then 0xFFFF else 0
	end
	-- analytics v2 (19.11): до Reconcile и до OfferStart (OfferStart > 0 = уже был вход после 11.11)
	if type(d.AnalyticsV2) ~= "table" then
		local runs = if type(d.Stats) == "table" then tonumber(d.Stats.Runs) or 0 else 0
		local veteran = runs > 0 or d.TutorialDone == true
		local seen = veteran or (tonumber(d.OfferStart) or 0) > 0
		d.AnalyticsV2 = { Mask = if veteran then 0xFFFFFFFF else 0, Sessions = if seen then 1 else 0, RunBase = 0 }
	end
	d.DataVersion = DataService.DataVersion
end

-- play_unlocks: сколько первых стартов карты открыто (PEAK ≥ 1; профиль без поля — значения по умолчанию).
function DataService.StartsOpen(d: Data, zone: number): number
	local n = if type(d.Starts) == "table" then d.Starts[tostring(zone)] else nil
	return math.max(tonumber(n) or 0, EconomyConfig.DefaultStarts(zone))
end

-- Открыт ли старт line карты zone (сервер — источник правды: PlayService, RunManager drop-in).
function DataService.StartOpen(d: Data, zone: number, line: string): boolean
	return EconomyConfig.StartOpen(zone, line, DataService.StartsOpen(d, zone))
end

-- Для Zap PlayerDataSync.starts: индекс = карта.
function DataService.StartsNet(d: Data): { number }
	local t = {}
	for z = 1, RunConfig.ZoneCount do
		t[z] = math.clamp(DataService.StartsOpen(d, z), 0, 255)
	end
	return t
end

function DataService.Record(d: Data, zone: number): ZoneRecord
	local key = tostring(zone)
	local r = d.Records[key]
	if not r then
		r = { BestDistance = 0, BestTime = 0, Finished = false, Ghost = "", GhostKind = "", BestCash = 0, BestCombo = 0, BestStyle = 0 }
		d.Records[key] = r
	end
	r.BestDistance = tonumber(r.BestDistance) or 0
	r.BestTime = tonumber(r.BestTime) or 0
	r.Finished = r.Finished == true
	r.Ghost = type(r.Ghost) == "string" and r.Ghost or ""
	r.GhostKind = type(r.GhostKind) == "string" and r.GhostKind or ""
	r.BestCash = math.max(0, tonumber(r.BestCash) or 0)
	r.BestCombo = math.max(0, tonumber(r.BestCombo) or 0)
	r.BestStyle = math.max(0, tonumber(r.BestStyle) or 0)
	return r
end

-- ── v3: кастомизация ──
function DataService.OwnsItem(d: Data, id: string): boolean
	return CosmeticConfig.ById[id] ~= nil and d.Cosmetics.Owned[id] == true
end

-- Надетое (райдер + эффекты): только существующие и купленные предметы своего слота.
function DataService.Equipped(d: Data): { [string]: string }
	local out = {}
	for slot, id in d.Cosmetics.Equipped do
		local it = CosmeticConfig.ById[id]
		if type(slot) == "string" and it and it.Slot == slot and d.Cosmetics.Owned[id] == true then
			out[slot] = id
		end
	end
	return out
end

function DataService.BoardCustom(d: Data, boardId: string): BoardCustom
	local c = d.BoardCustom[boardId]
	local out = { Graphic = "", EdgeColor = "", Bindings = "", Sticker = "" }
	if type(c) == "table" then
		for _, slot in CosmeticConfig.BoardSlots do
			local id = (c :: any)[slot]
			local it = if type(id) == "string" then CosmeticConfig.ById[id] else nil
			if it and it.Slot == slot and (it.Board == nil or it.Board == boardId) and d.Cosmetics.Owned[id] == true then
				(out :: any)[slot] = id
			end
		end
	end
	return out
end

function DataService.XpNext(d: Data): number
	return if d.Level >= LevelConfig.MaxLevel then 0 else LevelConfig.XpToNext(d.Level)
end

function DataService.OwnsBoard(d: Data, id: string): boolean
	return BoardConfig.ById[id] ~= nil and (id == BoardConfig.Default or d.OwnedBoards[id] == true)
end

function DataService.EquippedBoard(d: Data): string
	local id = d.EquippedBoard
	return if id ~= "" and DataService.OwnsBoard(d, id) then id else BoardConfig.Default
end

function DataService.BestMeters(d: Data): number
	local best = 0
	for _, r in d.Records do
		best = math.max(best, tonumber(r.BestDistance) or 0)
	end
	return math.floor(best)
end

local function intValue(parent: Instance, name: string): IntValue
	local v = parent:FindFirstChild(name)
	if v and v:IsA("IntValue") then
		return v
	end
	local n = Instance.new("IntValue")
	n.Name = name
	n.Parent = parent
	return n
end

local function mirror(player: Player, d: Data)
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		ls.Parent = player
	end
	-- порядок колонок = порядок создания: Level, Style, Cash
	intValue(ls :: Instance, "Level").Value = d.Level
	intValue(ls :: Instance, "Style").Value = math.floor(d.BestStyle)
	intValue(ls :: Instance, "Cash").Value = math.floor(d.Cash)
	player:SetAttribute("Level", d.Level)
	local eq = DataService.Equipped(d)
	for _, slot in CosmeticConfig.FxSlots do
		player:SetAttribute("Fx_" .. slot, eq[slot] or "")
	end
	player:SetAttribute("Board", DataService.EquippedBoard(d))
	player:SetAttribute("Vip", d.Vip)
	player:SetAttribute("CashX2", d.CashX2)
	player:SetAttribute("XpX2", d.XpX2 == true) -- v5
	player:SetAttribute("UnlockedZones", d.UnlockedZones)
end

function DataService.DailyNextAt(d: Data): number
	if d.Daily.LastClaim <= 0 then
		return 0
	end
	return d.Daily.LastClaim + EconomyConfig.Daily.CooldownHours * 3600
end

function DataService.ItemList(d: Data): { string }
	local items = {}
	for _, it in CosmeticConfig.List do -- порядок каталога, максимум 256
		if d.Cosmetics.Owned[it.Id] == true and #items < 256 then
			table.insert(items, it.Id)
		end
	end
	return items
end

-- { [slot] = id } → массив Zap Equip
function DataService.EquipList(eq: { [string]: string }): { { slot: string, id: string } }
	local list = {}
	for slot, id in eq do
		table.insert(list, { slot = slot, id = id })
	end
	return list
end

function DataService.CustomNet(boardId: string, c: BoardCustom): any
	return { board = boardId, graphic = c.Graphic, edgeColor = c.EdgeColor, bindings = c.Bindings, sticker = c.Sticker }
end

-- v4: сколько открытий до гарантированного Epic+ по каждому кейсу (CaseService: streak + 1 >= PityEvery → Epic+).
function DataService.CasePityNet(d: Data): { { caseId: string, left: number, every: number } }
	local out = {}
	for _, c in CaseConfig.List do -- v5: все кейсы, вкл. Secret Case
		local streak = math.max(0, math.floor(tonumber(d.CasePity[c.PityKey]) or 0)) -- v10: ключ счётчика (Secret → SecretSeraph)
		table.insert(out, { caseId = c.Id, left = math.clamp(c.PityEvery - streak, 1, 255), every = math.clamp(c.PityEvery, 1, 255) })
	end
	return out
end

local function sync(player: Player, d: Data)
	local customs = {}
	for _, b in BoardConfig.List do
		if DataService.OwnsBoard(d, b.Id) and #customs < 32 then
			table.insert(customs, DataService.CustomNet(b.Id, DataService.BoardCustom(d, b.Id)))
		end
	end
	local owned = {}
	for _, b in BoardConfig.List do
		if DataService.OwnsBoard(d, b.Id) then
			table.insert(owned, b.Id)
		end
	end
	local bundles = {}
	for id in (if type(d.Bundles) == "table" then d.Bundles else {}) :: any do
		if #bundles < 16 and #tostring(id) <= 16 then
			table.insert(bundles, tostring(id))
		end
	end
	local records = {}
	for z = 1, RunConfig.ZoneCount do
		local r = d.Records[tostring(z)]
		if r then
			table.insert(records, {
				zone = z,
				bestDistance = tonumber(r.BestDistance) or 0,
				bestTime = tonumber(r.BestTime) or 0,
				finished = r.Finished == true,
				bestCash = math.clamp(math.floor(tonumber(r.BestCash) or 0), 0, 4294967295),
				bestCombo = math.clamp(math.floor(tonumber(r.BestCombo) or 0), 0, 4294967295),
				bestStyle = math.clamp(math.floor(tonumber(r.BestStyle) or 0), 0, 4294967295),
			})
		end
	end
	Net.PlayerDataSync.Fire(player, {
		cash = math.clamp(math.floor(d.Cash), 0, 4294967295),
		equippedBoard = DataService.EquippedBoard(d),
		ownedBoards = owned,
		unlockedZones = math.clamp(d.UnlockedZones, 1, 255),
		vip = d.Vip,
		cashX2 = d.CashX2,
		records = records,
		dailyStreak = math.clamp(d.Daily.Streak, 0, 255),
		dailyNextAt = DataService.DailyNextAt(d),
		totalRuns = math.clamp(d.Stats.Runs, 0, 4294967295),
		level = math.clamp(d.Level, 1, 65535),
		xp = math.clamp(d.Xp, 0, 4294967295),
		xpNext = DataService.XpNext(d),
		bestStyle = math.clamp(math.floor(d.BestStyle), 0, 4294967295),
		reviveTokens = math.clamp(d.ReviveTokens, 0, 255),
		items = DataService.ItemList(d),
		equipped = DataService.EquipList(DataService.Equipped(d)),
		boardCustom = customs,
		casePity = DataService.CasePityNet(d),
		xpX2 = d.XpX2 == true,
		starterPack = d.StarterPack == true,
		bundles = bundles,
		starts = DataService.StartsNet(d),
		offerEndsAt = DataService.OfferEndsAt(d),
		groupReward = d.GroupRewardClaimed == true,
	})
end

-- v4: настройки — нормализованная копия (битые значения → по умолчанию).
function DataService.GetSettings(d: Data): Settings
	local t = DataService.TEMPLATE.Settings
	local st = if type(d.Settings) == "table" then d.Settings else t
	local function n(v: any, lo: number, hi: number, def: number): number
		return if type(v) == "number" and v == v then math.clamp(v, lo, hi) else def
	end
	return {
		Stance = if st.Stance == "Goofy" then "Goofy" else "Regular",
		TiltSensitivity = n(st.TiltSensitivity, 0.5, 1.5, t.TiltSensitivity),
		MusicVolume = n(st.MusicVolume, 0, 1, t.MusicVolume),
		SfxVolume = n(st.SfxVolume, 0, 1, t.SfxVolume),
		HideGhost = if type(st.HideGhost) == "boolean" then st.HideGhost else t.HideGhost,
		CamZoom = n(st.CamZoom, 6, 24, t.CamZoom),
		HideHats = if type(st.HideHats) == "boolean" then st.HideHats else t.HideHats,
	}
end

local function sendSettings(player: Player, d: Data)
	local st = DataService.GetSettings(d)
	Net.SettingsSync.Fire(player, {
		stance = st.Stance :: any,
		tiltSensitivity = st.TiltSensitivity,
		musicVolume = st.MusicVolume,
		sfxVolume = st.SfxVolume,
		hideGhost = st.HideGhost,
		camZoom = st.CamZoom,
		hideHats = st.HideHats,
		tutorialDone = d.TutorialDone == true,
		offerSeen = d.OfferSeen == true,
	})
end

-- C→S SaveSettings: без PlayerDataSync (настройки клиент уже знает), не чаще SettingsMinInterval.
DataService.SettingsMinInterval = 0.5
local lastSettings: { [Player]: number } = {}
local function onSaveSettings(player: Player, v: any)
	local now = os.clock()
	if lastSettings[player] and now - lastSettings[player] < DataService.SettingsMinInterval then
		return
	end
	lastSettings[player] = now
	local p = DataService.Profile(player)
	if not p then
		return
	end
	p.Data.Settings = DataService.GetSettings({ Settings = {
		Stance = v.stance,
		TiltSensitivity = v.tiltSensitivity,
		MusicVolume = v.musicVolume,
		SfxVolume = v.sfxVolume,
		HideGhost = v.hideGhost,
		CamZoom = v.camZoom,
		HideHats = v.hideHats,
	} } :: any)
	-- tutorial (11.11): клиент ставит true по прохождении, false — «Show tutorial again» в настройках (только флаг подсказок)
	if type(v.tutorialDone) == "boolean" then
		p.Data.TutorialDone = v.tutorialDone
	end
	-- offers_onboarding: окно оффера показано — флаг только взводится (сбросить клиентом нельзя)
	if v.offerSeen == true then
		p.Data.OfferSeen = true
	end
end

function DataService.Profile(player: Player): any
	local p = profiles[player]
	if p and p:IsActive() then
		return p
	end
	return nil
end

function DataService.Get(player: Player): Data?
	local p = DataService.Profile(player)
	return if p then p.Data :: Data else nil
end

function DataService.WaitForProfile(player: Player, timeout: number?): any
	local t0 = os.clock()
	local limit = timeout or 30
	while player.Parent == Players and os.clock() - t0 < limit do
		local p = DataService.Profile(player)
		if p then
			return p
		end
		task.wait(0.1)
	end
	return DataService.Profile(player)
end

-- fn(data) меняет данные (без yield). false = профиль не загружен.
function DataService.Mutate(player: Player, fn: (Data) -> ()): boolean
	local p = DataService.Profile(player)
	if not p then
		return false
	end
	fn(p.Data)
	mirror(player, p.Data)
	sync(player, p.Data)
	changedEvent:Fire(player, p.Data)
	return true
end

function DataService.AddCash(player: Player, n: number): boolean
	n = math.floor(n)
	return DataService.Mutate(player, function(d)
		d.Cash = math.max(0, d.Cash + n)
	end)
end

-- offers_onboarding (11.11): конец Limited Offer (unix), 0 = оффера нет (истёк / доска уже есть / не настроен).
function DataService.OfferEndsAt(d: Data): number
	local o = EconomyConfig.Robux.LimitedOffer
	if not o or DataService.OwnsBoard(d, o.Board) then
		return 0
	end
	local start = tonumber(d.OfferStart) or 0
	if start <= 0 then
		return 0
	end
	local ends = start + o.Duration
	return if ends > os.time() then ends else 0
end

-- Оффер активен сейчас (сервер — источник правды).
function DataService.OfferActive(d: Data): boolean
	return DataService.OfferEndsAt(d) > 0
end

function DataService.Sync(player: Player)
	local d = DataService.Get(player)
	if d then
		mirror(player, d)
		sync(player, d)
	end
end

local function load(player: Player)
	if profiles[player] then
		return
	end
	-- loading-dataready (19.11): атрибуты игрока для клиента — экран загрузки не отпускает, пока профиль не готов.
	--   DataState: "Loading" → "Ready" | "Failed" | "Ended"; DataReady = true, когда данные уже ушли клиенту.
	player:SetAttribute("DataState", "Loading")
	if RunService:IsStudio() then -- Studio-проверка медленного профиля: workspace.DevDataDelay = N с (после теста → nil)
		local delay = workspace:GetAttribute("DevDataDelay")
		if type(delay) == "number" and delay > 0 then
			print(("[Data] DevDataDelay: profile of %s held %.1f s"):format(player.Name, delay))
			task.wait(math.min(delay, 120))
			if player.Parent ~= Players then
				return
			end
		end
	end
	local profile = store:StartSessionAsync(tostring(player.UserId), {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if profile == nil then
		if player.Parent == Players then
			player:SetAttribute("DataState", "Failed") -- клиент: экран загрузки пишет «не загрузился профиль»
			player:Kick("Could not load your data - please rejoin")
		end
		return
	end
	profile:AddUserId(player.UserId)
	migrate(profile.Data)
	profile:Reconcile()
	local pd = profile.Data :: any
	if type(pd.OfferStart) ~= "number" or pd.OfferStart <= 0 then -- offers_onboarding: таймер оффера — от первого входа
		pd.OfferStart = os.time()
	else
		-- Daniil 23.11: перезапуск Limited Offer для всех — у кого таймер стартовал до OfferResetAt, при входе новые 24 ч
		local resetAt = tonumber(EconomyConfig.Robux.LimitedOffer.OfferResetAt) or 0
		if pd.OfferStart < resetAt then
			pd.OfferStart = os.time()
		end
	end
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		if player.Parent == Players then
			player:SetAttribute("DataReady", nil)
			player:SetAttribute("DataState", "Ended")
			player:Kick("Your data session ended (joined another server?) - please rejoin")
		end
	end)
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end
	profiles[player] = profile
	local d = profile.Data :: Data
	mirror(player, d)
	sync(player, d)
	sendSettings(player, d)
	print(
		("[Data] loaded %s (%s): Cash=%d Zones=%d Board=%s"):format(
			player.Name,
			ProfileStore.DataStoreState == "Access" and "DataStore" or "MOCK " .. tostring(ProfileStore.DataStoreState),
			d.Cash,
			d.UnlockedZones,
			DataService.EquippedBoard(d)
		)
	)
	loadedEvent:Fire(player, d)
	-- DataReady — после того как снимок данных (Zap шлёт пачкой на Heartbeat) ушёл клиенту: клиент, увидев атрибут,
	-- уже имеет Store.Data / настройки, и PLAY / покупки сервер примет
	task.spawn(function()
		RunService.Heartbeat:Wait()
		if profiles[player] == profile and player.Parent == Players then
			player:SetAttribute("DataState", "Ready")
			player:SetAttribute("DataReady", true)
		end
	end)
end

local function release(player: Player)
	local p = profiles[player]
	profiles[player] = nil
	if p and p:IsActive() then
		p:EndSession()
	end
end

-- Studio: сброс профиля к шаблону (DevAction Data.Reset)
function DataService.DevReset(player: Player)
	if not RunService:IsStudio() then
		return
	end
	DataService.Mutate(player, function(d)
		local history = d.PurchaseHistory
		for k in d :: any do
			(d :: any)[k] = nil
		end
		for k, v in DataService.TEMPLATE :: any do
			(d :: any)[k] = if type(v) == "table" then table.clone(v) else v
		end
		d.Daily = { Streak = 0, LastClaim = 0 }
		d.Stats = { Runs = 0, Crashes = 0, Finishes = 0, BonesBroken = 0, CashEarned = 0 }
		d.Cosmetics = { Owned = {}, Equipped = {} }
		d.BoardCustom = {}
		d.CasePity = {}
		d.AnalyticsV2 = { Mask = 0, Sessions = 1, RunBase = 0 }
		d.PurchaseHistory = history
		d.OfferStart = os.time() -- новый профиль → Limited Offer заново на 24 ч
	end)
	local d = DataService.Get(player)
	if d then
		sendSettings(player, d)
	end
end

local started = false
function DataService.Start()
	if started then
		return
	end
	started = true
	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(function(p)
		lastSettings[p] = nil
		release(p)
	end)
	Net.SaveSettings.On(onSaveSettings)
	for _, p in Players:GetPlayers() do
		task.spawn(load, p)
	end
	game:BindToClose(function()
		for p in profiles do
			release(p)
		end
	end)
end

return DataService
