--!strict
-- BaseService (coder-systems): 8 баз (GDD §2, §7). Назначение базы при входе, места/этажи, защита предметов,
-- выдача предметов на свободное место (+ очередь Pending, если база полна), BaseSync всем.
-- Защита [Утверждено]: 30 с при входе; кнопка — ProtectSeconds (60 +10/перерождение +10 VIP), нажать можно, когда
-- защита кончилась; пока владелец в своей двери — защищено автоматически (coder-core: SetOwnerInWorld).
-- Мир (builder): workspace.Lobby.Bases.Base<N> (N = 1..8): Slots.Slot<K>, LockButton (Part, тег LockButton),
--   опционально Zone (Part-объём базы: «донёс до базы»; нет — берётся GetBoundingBox модели базы).
-- Атрибуты на модели базы (для ui/vfx, ставит этот сервис): OwnerUserId, OwnerName, Slots, Floors, ProtectedUntil,
--   OwnerInWorld, Protected (bool сейчас). Атрибут игрока Base = номер базы (contracts.md).
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BaseConfig = require(Shared:WaitForChild("BaseConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local Notifier = require(script.Parent:WaitForChild("Notifier"))
local BaseVisuals = require(script.Parent:WaitForChild("BaseVisuals"))
local RateLimit = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("RateLimit"))

type Item = DataService.Item

local BaseService = {}

local owners: { [number]: Player } = {} -- база → владелец
local protectedUntil: { [number]: number } = {}
local ownerInWorld: { [number]: boolean } = {}
local lastProtected: { [number]: boolean } = {}
local onPrompt: (Player, number, number) -> () = function() end
-- Обёртка: модели, созданные до SetPromptHandler, всё равно зовут актуальный обработчик.
local function callPrompt(player: Player, base: number, slot: number)
	onPrompt(player, base, slot)
end

local function now(): number
	return workspace:GetServerTimeNow()
end

function BaseService.GetBase(player: Player): number?
	for i, p in owners do
		if p == player then
			return i
		end
	end
	return nil
end

function BaseService.GetOwner(base: number): Player?
	return owners[base]
end

function BaseService.BaseModel(base: number): Instance?
	return BaseVisuals.BaseModel(base)
end

-- Защищены ли предметы базы прямо сейчас.
function BaseService.IsProtected(base: number): boolean
	return ownerInWorld[base] == true or (protectedUntil[base] or 0) > now()
end

-- Позиция внутри базы? (кража: «донёс до своей базы»). Zone-Part или габариты модели базы.
function BaseService.IsInside(base: number, pos: Vector3): boolean
	local model = BaseVisuals.BaseModel(base)
	if not model then
		return false
	end
	local zone = model:FindFirstChild("Zone")
	local cf: CFrame, size: Vector3
	if zone and zone:IsA("BasePart") then
		cf, size = zone.CFrame, zone.Size
	elseif model:IsA("Model") then
		cf, size = model:GetBoundingBox()
		size += Vector3.new(0, 10, 0) -- над плоской базой
	else
		return false
	end
	local p = cf:PointToObjectSpace(pos)
	return math.abs(p.X) <= size.X / 2 and math.abs(p.Y) <= size.Y / 2 and math.abs(p.Z) <= size.Z / 2
end

-- ── 2-й этаж (builder v1: Base<N>.Floor2 — Model, Base<N>.Floor2Gate — Part-барьер у лестницы) ──
-- Floors < 2 (или база свободна): Floor2 убран в ServerStorage.HiddenFloors, барьер стоит. Floors ≥ 2: этаж на месте,
-- барьер выключен (без коллизий, невидим, его SurfaceGui скрыт).
local hiddenFloors: { [number]: Instance } = {}

local function holder(): Folder
	local f = ServerStorage:FindFirstChild("HiddenFloors")
	if f and f:IsA("Folder") then
		return f
	end
	local n = Instance.new("Folder")
	n.Name = "HiddenFloors"
	n.Parent = ServerStorage
	return n
end

local function setGate(gate: Instance?, locked: boolean)
	if not gate or not gate:IsA("BasePart") then
		return
	end
	if gate:GetAttribute("OrigTransparency") == nil then
		gate:SetAttribute("OrigTransparency", gate.Transparency)
	end
	gate.CanCollide = locked
	gate.CanQuery = locked
	gate.Transparency = if locked then gate:GetAttribute("OrigTransparency") :: number else 1
	for _, g in gate:GetDescendants() do
		if g:IsA("LayerCollector") or g:IsA("Light") then
			(g :: any).Enabled = locked
		end
	end
end

local function applyFloors(base: number, model: Instance, floors: number)
	local open = floors >= 2
	setGate(model:FindFirstChild("Floor2Gate"), not open)
	local floor2 = hiddenFloors[base] or model:FindFirstChild("Floor2")
	if not floor2 then
		return
	end
	if open and hiddenFloors[base] then
		hiddenFloors[base] = nil
		floor2.Parent = model
	elseif not open and not hiddenFloors[base] then
		hiddenFloors[base] = floor2
		floor2.Name = "Floor2"
		floor2.Parent = holder()
	end
end

-- ── синк и отрисовка ──

local function itemsNet(d: DataService.Data?): { any }
	local out = {}
	if not d then
		return out
	end
	for k, it in d.Items do
		local slot = tonumber(k) :: number
		table.insert(out, {
			slot = slot,
			kind = it.Kind,
			pet = it.Pet,
			level = it.Level,
			mutation = it.Mutation,
			robux = it.Robux,
			world = if it.Kind == "Lootbox" then it.World else nil,
			door = if it.Kind == "Lootbox" then it.Door else nil,
			readyAt = it.ReadyAt,
			carried = it.Carried == true,
		})
	end
	return out
end

local function packet(base: number): any
	local owner = owners[base]
	local d = if owner then DataService.Get(owner) else nil
	return {
		base = base,
		ownerId = if owner then owner.UserId else 0,
		ownerName = if owner then owner.DisplayName:sub(1, 32) else "",
		slots = if d then d.Slots else 0,
		floors = if d then DataService.Floors(d) else 0,
		protectedUntil = protectedUntil[base] or 0,
		ownerInWorld = ownerInWorld[base] == true,
		items = itemsNet(d),
	}
end

local function apply(base: number)
	local owner = owners[base]
	local d = if owner then DataService.Get(owner) else nil
	local prot = BaseService.IsProtected(base)
	lastProtected[base] = prot
	local model = BaseVisuals.BaseModel(base)
	if model then
		model:SetAttribute("OwnerUserId", if owner then owner.UserId else 0)
		model:SetAttribute("OwnerName", if owner then owner.DisplayName else "")
		model:SetAttribute("Slots", if d then d.Slots else 0)
		model:SetAttribute("Floors", if d then DataService.Floors(d) else 0)
		model:SetAttribute("ProtectedUntil", protectedUntil[base] or 0)
		model:SetAttribute("OwnerInWorld", ownerInWorld[base] == true)
		model:SetAttribute("Protected", prot)
		model:SetAttribute("CashMult", if d then DataService.CashMult(d) else 1) -- ui: доход над питомцами × множитель
		applyFloors(base, model, if d then DataService.Floors(d) else 0)
		-- Вывеска builder: OwnerSign.Gui (SurfaceGui) → первый TextLabel (обычно "Label"). Billboard ui над базой — отдельно.
		local sign = model:FindFirstChild("OwnerSign")
		local gui = sign and sign:FindFirstChild("Gui")
		local label = gui and (gui:FindFirstChild("Label") or gui:FindFirstChildWhichIsA("TextLabel", true))
		if label and label:IsA("TextLabel") then
			label.Text = if owner then owner.DisplayName .. "'s Base" else "Free Base"
		end
	end
	BaseVisuals.Render(base, if d then d.Items else nil, if owner then owner.UserId else 0, prot, callPrompt)
end

local pending: { [number]: boolean } = {}
-- Отложенно (пачкой за кадр): BaseSync всем + перерисовка.
function BaseService.Refresh(base: number?)
	if not base or pending[base] then
		return
	end
	pending[base] = true
	task.defer(function()
		pending[base] = nil
		apply(base)
		Net.BaseSync.FireAll(packet(base))
	end)
end

function BaseService.RefreshPlayer(player: Player)
	BaseService.Refresh(BaseService.GetBase(player))
end

-- Обработчик ProximityPrompt «Steal» (ставит StealService, чтобы не было цикла require).
function BaseService.SetPromptHandler(fn: (Player, number, number) -> ())
	onPrompt = fn
end

-- ── предметы ──

-- Положить предмет на свободное место; база полна → Pending (встанет при освобождении). → номер места или nil.
function BaseService.PlaceItem(player: Player, item: Item): number?
	local placed: number? = nil
	local ok = DataService.Mutate(player, function(d)
		DataService.RecordIndex(d, item)
		placed = DataService.FreeSlot(d)
		if placed then
			d.Items[tostring(placed)] = item
		else
			table.insert(d.Pending, item)
		end
	end)
	if not ok then
		return nil
	end
	if not placed then
		Notifier.Tell(player, "Info", "Your base is full! New items wait in the queue - free a slot.")
	end
	BaseService.RefreshPlayer(player)
	return placed
end

-- Убрать предмет с места (продажа, жертва, доставленная кража) и подтянуть из очереди Pending.
function BaseService.RemoveItem(player: Player, slot: number): Item?
	local removed: Item? = nil
	DataService.Mutate(player, function(d)
		local key = tostring(slot)
		removed = d.Items[key]
		d.Items[key] = nil
		if #d.Pending > 0 and slot <= d.Slots then
			d.Items[key] = table.remove(d.Pending, 1) :: Item
		end
	end)
	BaseService.RefreshPlayer(player)
	return removed
end

function BaseService.HasFreeSlot(player: Player): boolean
	local d = DataService.Get(player)
	return d ~= nil and DataService.FreeSlot(d) ~= nil
end

local function fillPending(player: Player)
	DataService.Mutate(player, function(d)
		while #d.Pending > 0 do
			local s = DataService.FreeSlot(d)
			if not s then
				break
			end
			d.Items[tostring(s)] = table.remove(d.Pending, 1) :: Item
		end
	end)
end

-- ── защита ──

function BaseService.Protect(base: number, seconds: number)
	protectedUntil[base] = math.max(protectedUntil[base] or 0, now() + seconds)
	BaseService.Refresh(base)
end

-- API для coder-core: владелец вошёл в свою дверь (true) / вышел (false) → авто-защита (GDD §4.8).
function BaseService.SetOwnerInWorld(player: Player, inWorld: boolean)
	local base = BaseService.GetBase(player)
	if base and (ownerInWorld[base] == true) ~= inWorld then
		ownerInWorld[base] = inWorld
		BaseService.Refresh(base)
	end
end

local function lockButton(base: number): BasePart?
	local model = BaseVisuals.BaseModel(base)
	local b = model and model:FindFirstChild("LockButton", true)
	return if b and b:IsA("BasePart") then b else nil
end

function BaseService.Lock(player: Player, viaButton: boolean)
	local base = BaseService.GetBase(player)
	local d = DataService.Get(player)
	if not base or not d then
		return
	end
	if (protectedUntil[base] or 0) > now() then
		if not viaButton then
			Notifier.Tell(player, "Protect", "Your items are already protected!")
		end
		return
	end
	local button = lockButton(base)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not viaButton and button and root and (root.Position - button.Position).Magnitude > BaseConfig.Protection.ButtonRange then
		Notifier.Error(player, "Step on your Lock button!")
		return
	end
	local seconds = DataService.ProtectSeconds(d)
	BaseService.Protect(base, seconds)
	Notifier.Tell(player, "Protect", ("Your items are protected for %d seconds!"):format(seconds))
end

local function watchButtons()
	local function hook(part: Instance)
		if not part:IsA("BasePart") then
			return
		end
		part.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if not player or not RateLimit.Allow(player, "LockTouch", 0.5) then
				return
			end
			local base = BaseService.GetBase(player)
			local model = base and BaseVisuals.BaseModel(base)
			if model and part:IsDescendantOf(model) then
				BaseService.Lock(player, true)
			end
		end)
	end
	CollectionService:GetInstanceAddedSignal("LockButton"):Connect(hook)
	for _, b in CollectionService:GetTagged("LockButton") do
		hook(b)
	end
end

-- Раз в 0.25 с: защита кончилась → открыть промпты кражи и разослать состояние.
local function watchExpiry()
	while true do
		task.wait(0.25)
		for base = 1, BaseConfig.Count do
			if lastProtected[base] ~= nil and BaseService.IsProtected(base) ~= lastProtected[base] then
				BaseService.Refresh(base)
			end
		end
	end
end

-- ── места ──

local function onUpgradeBase(player: Player)
	if not RateLimit.Allow(player, "UpgradeBase", EconomyConfig.RequestInterval) then
		return
	end
	local d = DataService.Get(player)
	if not d then
		return
	end
	local nextSlot = d.Slots + 1
	local price = BaseConfig.SlotPrice(nextSlot)
	if not price then
		Notifier.Tell(player, "Info", "Your base is fully upgraded!")
		return
	end
	if not EconomyService.TrySpend(player, price) then
		return
	end
	DataService.Mutate(player, function(data)
		data.Slots = nextSlot
	end)
	fillPending(player)
	local floorMsg = if BaseConfig.FloorOf(nextSlot) > BaseConfig.FloorOf(nextSlot - 1) then " 2nd floor unlocked!" else ""
	Notifier.Tell(player, "Success", ("New slot unlocked!%s"):format(floorMsg))
	BaseService.RefreshPlayer(player)
end

-- ── вход/выход ──

local function assign(player: Player, d: DataService.Data)
	if BaseService.GetBase(player) then
		return
	end
	for base = 1, BaseConfig.Count do
		if not owners[base] then
			owners[base] = player
			player:SetAttribute("Base", base)
			protectedUntil[base] = 0
			ownerInWorld[base] = nil
			fillPending(player)
			BaseService.Protect(base, BaseConfig.Protection.JoinSeconds)
			DataService.Sync(player)
			return
		end
	end
	warn("[Base] no free base for", player.Name, "(сервер больше 8 игроков?)", #d.Pending)
end

local function unassign(player: Player)
	local base = BaseService.GetBase(player)
	if base then
		owners[base] = nil
		protectedUntil[base] = nil
		ownerInWorld[base] = nil
		BaseService.Refresh(base)
	end
end

function BaseService.Start()
	BaseVisuals.Start()
	DataService.OnLoaded:Connect(assign)
	Players.PlayerRemoving:Connect(unassign)
	Players.PlayerAdded:Connect(function(player)
		-- новому игроку — состояние всех баз
		for base = 1, BaseConfig.Count do
			Net.BaseSync.Fire(player, packet(base))
		end
	end)
	Net.LockBase.On(function(player)
		if RateLimit.Allow(player, "LockBase", EconomyConfig.RequestInterval) then
			BaseService.Lock(player, false)
		end
	end)
	Net.UpgradeBase.On(onUpgradeBase)
	watchButtons()
	for base = 1, BaseConfig.Count do
		lastProtected[base] = false
		BaseService.Refresh(base)
	end
	task.spawn(watchExpiry)
end

return BaseService
