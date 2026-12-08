--!strict
-- DataService (coder-systems): ЕДИНСТВЕННЫЙ владелец сохранённых данных (ProfileStore 1.0.3, образец Snowboard).
--   PlayerAdded → StartSessionAsync("<UserId>") (сессионная блокировка), AddUserId, migrate → Reconcile;
--   PlayerRemoving / BindToClose → EndSession. Studio без API-доступа → ProfileStore сам уходит в MOCK.
-- Остальной код меняет данные только через Mutate (синк PlayerDataSync — один раз за кадр, пачкой).
-- Предметы баз — Data.Items[tostring(slot)] (ключи-строки: DataStore JSON ломает массивы с дырами).
-- Item.Carried — сессионный флаг кражи (несут/лежит выпавшим); при загрузке сбрасывается (сбой сервера ≠ потеря).
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProfileStore = require(ServerScriptService:WaitForChild("ServerPackages"):WaitForChild("ProfileStore")) :: any
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal")) :: any
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local BaseConfig = require(Shared:WaitForChild("BaseConfig"))
local PetConfig = require(Shared:WaitForChild("PetConfig"))
local RebirthConfig = require(Shared:WaitForChild("RebirthConfig"))
local SpeedConfig = require(Shared:WaitForChild("SpeedConfig"))
local DataMigrate = require(script.Parent:WaitForChild("DataMigrate"))

export type Item = {
	Kind: string, -- "Pet" | "Lootbox"
	Pet: string, -- PetConfig.Id ("" у лутбокса)
	Level: number,
	Mutation: string, -- "None" | "Gold" | "Rainbow" | "Crystal"
	Robux: boolean,
	World: string, -- лутбокс: мир; питомец: ""
	Door: string, -- лутбокс: редкость двери
	ReadyAt: number, -- лутбокс: unix-время готовности (серверное); не сбрасывается при краже [Утверждено]
	Carried: boolean?, -- сессионный
}

export type Data = {
	DataVersion: number,
	Cash: number,
	Speed: number, -- стат Speed (v2, система Steal An Egg; 0 → миллиарды)
	TreadmillLevel: number, -- v2: уровень беговой дорожки
	Trails: { [string]: boolean }, -- v2: купленные трейлы
	Trail: string, -- v2: экипированный трейл ("" = нет)
	GroupReward: boolean, -- v2: награда за группу получена
	Rebirths: number,
	Slots: number,
	Items: { [string]: Item },
	Pending: { Item }, -- выдано, когда база была полна → встанет на первое свободное место
	Cutscenes: { [string]: boolean },
	Vip: boolean,
	SpeedX2: boolean,
	PurchaseHistory: { string },
	LastOnline: number, -- os.time() последнего тика дохода (офлайн-доход)
	Stats: { Steals: number, Stolen: number, Unpacked: number, CashEarned: number },
	Index: { [string]: { [string]: boolean } }, -- v3: «когда-либо получал»: PetId → { [мутация "None"/"Gold"/…] = true }
}

local DataService = {}

DataService.StoreName = "PlayerData_v1"
DataService.DataVersion = GameConfig.DataVersion

DataService.TEMPLATE = {
	DataVersion = GameConfig.DataVersion,
	Cash = EconomyConfig.StartCash,
	Speed = SpeedConfig.StartStat,
	TreadmillLevel = 1,
	Trails = {},
	Trail = "",
	GroupReward = false,
	Rebirths = 0,
	Slots = BaseConfig.StartSlots,
	Items = {},
	Pending = {},
	Cutscenes = {},
	Vip = false,
	SpeedX2 = false,
	PurchaseHistory = {},
	LastOnline = 0,
	Stats = { Steals = 0, Stolen = 0, Unpacked = 0, CashEarned = 0 },
	Index = {},
} :: Data

local store = ProfileStore.New(DataService.StoreName, DataService.TEMPLATE)
local profiles: { [Player]: any } = {}
local dirty: { [Player]: boolean } = {}

-- Signal (а не BindableEvent): таблица данных передаётся по ссылке, без копии на каждый тик.
DataService.OnLoaded = Signal.new() -- (player, data) — профиль готов
DataService.OnChanged = Signal.new() -- (player, data) — после каждого Mutate
DataService.OnReleasing = Signal.new() -- (player, data) — перед EndSession (StealService отменяет кражу)

-- Миграции и чистка битых полей — DataMigrate (до Reconcile).
local function migrate(d: any)
	DataMigrate.Migrate(d, DataService.DataVersion)
end

-- ── чистые расчёты (используют сервисы и синк) ──

function DataService.CashMult(d: Data): number
	return RebirthConfig.Mult(d.Rebirths)
end

-- Доход в секунду: питомцы на местах (не украденные в процессе) × множитель перерождений.
function DataService.Income(d: Data): number
	local sum = 0
	for _, it in d.Items do
		if it.Kind == "Pet" and not it.Carried then
			sum += PetConfig.Income(it.Pet, it.Level, it.Mutation)
		end
	end
	return sum * DataService.CashMult(d)
end

function DataService.ProtectSeconds(d: Data): number
	local p = BaseConfig.Protection
	return p.ButtonSeconds + p.PerRebirth * d.Rebirths + (if d.Vip then p.Vip else 0)
end

-- Index (v3): отметить питомца/мутацию как полученные. Звать внутри Mutate. Лутбоксы не считаются.
function DataService.RecordIndex(d: Data, item: Item)
	if item.Kind ~= "Pet" or not PetConfig.ById[item.Pet] then
		return
	end
	local muts = d.Index[item.Pet]
	if not muts then
		muts = {}
		d.Index[item.Pet] = muts
	end
	muts[item.Mutation] = true
end

-- Index для PlayerDataSync: порядок PetConfig.List, мутации в порядке None, Gold, Rainbow, Crystal.
local function indexNet(d: Data): { any }
	local out = {}
	for _, p in PetConfig.List do
		local muts = d.Index[p.Id]
		if muts then
			local list = {}
			for _, m in { "None", "Gold", "Rainbow", "Crystal" } do
				if muts[m] then
					table.insert(list, m)
				end
			end
			table.insert(out, { pet = p.Id, mutations = list })
		end
	end
	return out
end

-- Прирост стата Speed в секунду на дорожке: уровень × трейл × x2 pass.
function DataService.SpeedRate(d: Data): number
	return SpeedConfig.TreadmillRate(d.TreadmillLevel)
		* SpeedConfig.TrailMult(d.Trail)
		* (if d.SpeedX2 then SpeedConfig.SpeedX2Mult else 1)
end

function DataService.Floors(d: Data): number
	return BaseConfig.FloorOf(d.Slots)
end

function DataService.FreeSlot(d: Data): number?
	for s = 1, d.Slots do
		if d.Items[tostring(s)] == nil then
			return s
		end
	end
	return nil
end

-- ── синк ──

local function mirror(player: Player, d: Data)
	local ls: Instance? = player:FindFirstChild("leaderstats")
	if not ls then
		local f = Instance.new("Folder")
		f.Name = "leaderstats"
		f.Parent = player
		ls = f
	end
	local folder = ls :: Instance
	local function stat(name: string, v: number)
		local o = folder:FindFirstChild(name)
		if o and o:IsA("NumberValue") then
			o.Value = v
		else
			local n = Instance.new("NumberValue")
			n.Name = name
			n.Value = v
			n.Parent = folder
		end
	end
	stat("Cash", math.floor(d.Cash))
	stat("Rebirths", d.Rebirths)
	player:SetAttribute("Speed", d.Speed) -- contracts.md: стат Speed (v2)
	player:SetAttribute("Trail", d.Trail) -- vfx: эффект трейла по Id
	player:SetAttribute("Rebirths", d.Rebirths)
	player:SetAttribute("Vip", d.Vip)
	player:SetAttribute("SpeedX2", d.SpeedX2)
end

local function sync(player: Player, d: Data)
	local trails = {}
	for _, t in SpeedConfig.Trails do
		if d.Trails[t.Id] then
			table.insert(trails, t.Id)
		end
	end
	local seen = {}
	for _, w in PetConfig.Worlds do
		if d.Cutscenes[w.Id] then
			table.insert(seen, w.Id)
		end
	end
	Net.PlayerDataSync.Fire(player, {
		cash = math.floor(d.Cash),
		income = DataService.Income(d),
		speed = d.Speed,
		walkSpeed = SpeedConfig.WalkSpeedFromStat(d.Speed),
		treadmillLevel = d.TreadmillLevel,
		speedRate = DataService.SpeedRate(d),
		trail = d.Trail,
		trails = trails,
		groupReward = d.GroupReward,
		index = indexNet(d) :: any,
		rebirths = d.Rebirths,
		cashMult = DataService.CashMult(d),
		slots = d.Slots,
		floors = DataService.Floors(d),
		base = math.clamp(tonumber(player:GetAttribute("Base")) or 0, 0, 255),
		protectSeconds = math.clamp(DataService.ProtectSeconds(d), 0, 65535),
		vip = d.Vip,
		speedX2 = d.SpeedX2,
		cutscenesSeen = seen :: any,
		pending = math.clamp(#d.Pending, 0, 255),
	})
end

local function flush(player: Player)
	dirty[player] = nil
	local d = DataService.Get(player)
	if d then
		mirror(player, d)
		sync(player, d)
	end
end

-- Отложенный синк: много Mutate за кадр → один PlayerDataSync.
function DataService.Sync(player: Player)
	if dirty[player] then
		return
	end
	dirty[player] = true
	task.defer(flush, player)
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
	DataService.Sync(player)
	DataService.OnChanged:Fire(player, p.Data)
	return true
end

-- Тихое изменение (частые тики: скорость на дорожке) — без синка; клиент узнаёт из своего события.
function DataService.MutateQuiet(player: Player, fn: (Data) -> ()): boolean
	local p = DataService.Profile(player)
	if not p then
		return false
	end
	fn(p.Data)
	return true
end

-- ── API для coder-core: кат-сцены первого входа (GDD §4.2) ──
function DataService.CutsceneSeen(player: Player, world: string): boolean
	local d = DataService.Get(player)
	return d ~= nil and d.Cutscenes[world] == true
end

function DataService.MarkCutsceneSeen(player: Player, world: string)
	if PetConfig.ByWorld[world] then
		DataService.Mutate(player, function(d)
			d.Cutscenes[world] = true
		end)
	end
end

-- ── жизненный цикл ──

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
	local count = 0
	for _ in d.Items do
		count += 1
	end
	print(("[Data] loaded %s (%s): Cash=%d Items=%d"):format(
		player.Name,
		if ProfileStore.DataStoreState == "Access" then "DataStore" else "MOCK " .. tostring(ProfileStore.DataStoreState),
		d.Cash,
		count
	))
	DataService.OnLoaded:Fire(player, d)
end

local function release(player: Player)
	local p = profiles[player]
	if p and p:IsActive() then
		pcall(function()
			DataService.OnReleasing:Fire(player, p.Data)
		end)
		p.Data.LastOnline = os.time()
	end
	profiles[player] = nil
	dirty[player] = nil
	if p and p:IsActive() then
		p:EndSession()
	end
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
