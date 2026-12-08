--!strict
-- DataService (coder-systems): ЕДИНСТВЕННЫЙ владелец сохранённых данных (ProfileStore 1.0.3), паттерн Kart PlayerData.
--   PlayerAdded → StartSessionAsync("<UserId>") (сессионная блокировка), AddUserId (GDPR), migrate → Reconcile;
--   PlayerRemoving / BindToClose → EndSession. Studio без API-доступа → ProfileStore сам уходит в MOCK.
-- Остальной код не трогает profile.Data напрямую: Get / Mutate / AddCash / Sync. Каждое Mutate → leaderstats +
-- атрибуты игрока + PlayerDataSync (полный снимок).
-- leaderstats: Cash (зеркало Data.Cash) и Best (лучшая дистанция в метрах по всем участкам).
-- Атрибуты Player: Board (экипированная доска), Vip, CashX2, UnlockedZones.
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

export type ZoneRecord = {
	BestDistance: number, -- метры
	BestTime: number, -- с, 0 = не пройден
	Finished: boolean,
	Ghost: string, -- base64 буфера призрака (формат coder-ride), "" = нет
	GhostKind: string, -- "Distance" | "Time" — за какой рекорд записан призрак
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
}

local DataService = {}

DataService.StoreName = "PlayerData_v1"
DataService.DataVersion = 1
DataService.MaxGhostBase64 = 33000 -- буфер ≤ 24 КБ (net.zap) → base64 ≤ 32.8 КБ; 3 участка ≈ 100 КБ при лимите профиля 4 МБ

DataService.TEMPLATE = {
	DataVersion = 1,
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
} :: Data

local store = ProfileStore.New(DataService.StoreName, DataService.TEMPLATE)
local profiles: { [Player]: any } = {}
local loadedEvent = Instance.new("BindableEvent")
DataService.OnLoaded = loadedEvent.Event -- (player, data)
local changedEvent = Instance.new("BindableEvent")
DataService.OnChanged = changedEvent.Event -- (player, data)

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
	d.DataVersion = DataService.DataVersion
end

function DataService.Record(d: Data, zone: number): ZoneRecord
	local key = tostring(zone)
	local r = d.Records[key]
	if not r then
		r = { BestDistance = 0, BestTime = 0, Finished = false, Ghost = "", GhostKind = "" }
		d.Records[key] = r
	end
	r.BestDistance = tonumber(r.BestDistance) or 0
	r.BestTime = tonumber(r.BestTime) or 0
	r.Finished = r.Finished == true
	r.Ghost = type(r.Ghost) == "string" and r.Ghost or ""
	r.GhostKind = type(r.GhostKind) == "string" and r.GhostKind or ""
	return r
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
	intValue(ls :: Instance, "Cash").Value = math.floor(d.Cash)
	intValue(ls :: Instance, "Best").Value = DataService.BestMeters(d)
	player:SetAttribute("Board", DataService.EquippedBoard(d))
	player:SetAttribute("Vip", d.Vip)
	player:SetAttribute("CashX2", d.CashX2)
	player:SetAttribute("UnlockedZones", d.UnlockedZones)
end

function DataService.DailyNextAt(d: Data): number
	if d.Daily.LastClaim <= 0 then
		return 0
	end
	return d.Daily.LastClaim + EconomyConfig.Daily.CooldownHours * 3600
end

local function sync(player: Player, d: Data)
	local owned = {}
	for _, b in BoardConfig.List do
		if DataService.OwnsBoard(d, b.Id) then
			table.insert(owned, b.Id)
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
	})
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
	local profile = store:StartSessionAsync(tostring(player.UserId), {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if profile == nil then
		if player.Parent == Players then
			player:Kick("Could not load your data - please rejoin")
		end
		return
	end
	profile:AddUserId(player.UserId)
	migrate(profile.Data)
	profile:Reconcile()
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		if player.Parent == Players then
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
		d.PurchaseHistory = history
	end)
end

local started = false
function DataService.Start()
	if started then
		return
	end
	started = true
	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(release)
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
