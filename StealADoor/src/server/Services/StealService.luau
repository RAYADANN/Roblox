--!strict
-- StealService (coder-systems): кража и бита (GDD §7).
--   Взять: чужой незащищённый предмет (ProximityPrompt «Steal» или PickupItem), у вора есть свободное место, вор в лобби.
--   Нести: модель над головой, вор медленнее (SpeedService по атрибуту HeldStolen). Предмет до доставки остаётся в
--     данных владельца с флагом Carried (место пустое, дохода нет, таймер лутбокса идёт дальше [Утверждено]).
--   Донёс до своей базы → предмет переходит вору. Удар битой → рэгдолл ~1 с, предмет выпадает (workspace.DroppedItems).
--   Выпавший: владелец подбирает и несёт назад (донёс до своей базы → снова на месте); чужой — крадёт заново;
--     никто за DropReturnSeconds → сам возвращается владельцу. Вор вышел/умер/ушёл в мир → предмет вернулся владельцу.
-- Атрибуты игрока: HeldItem (PetId | "Lootbox" | ""), HeldStolen (bool) — ui/анимация «несёт», SpeedService.
-- Выпавшие: workspace.DroppedItems.Drop<id> (Model, атрибуты как у предмета базы + DropId, OwnerUserId; промпт "PickupPrompt").
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BaseConfig = require(Shared:WaitForChild("BaseConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local BaseService = require(script.Parent:WaitForChild("BaseService"))
local BaseVisuals = require(script.Parent:WaitForChild("BaseVisuals"))
local RagdollService = require(script.Parent:WaitForChild("RagdollService"))
local Notifier = require(script.Parent:WaitForChild("Notifier"))
local Bat = require(script.Parent:WaitForChild("Bat"))
local RateLimit = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("RateLimit"))

type Item = DataService.Item
type Carry = { Owner: Player, Slot: number, Item: Item, Model: Model, IsOwner: boolean }
type Drop = { Owner: Player, Slot: number, Item: Item, Model: Model, Expire: number }

local S = BaseConfig.Steal
local StealService = {}

local carries: { [Player]: Carry } = {}
local drops: { [number]: Drop } = {}
local nextDropId = 0
local dropFolder: Folder

local function rootOf(player: Player): BasePart?
	local char = player.Character
	local r = char and char:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local function inLobby(player: Player): boolean
	local st = player:GetAttribute("State")
	return st == nil or st == "Lobby"
end

local function alert(player: Player?, kind: string, other: Player?, item: Item)
	if player and player.Parent == Players then
		Net.StealAlert.Fire(player, {
			kind = kind :: any,
			other = if other then other.DisplayName:sub(1, 32) else "",
			pet = item.Pet,
			lootbox = item.Kind == "Lootbox",
		})
	end
end

-- Флаг Carried у предмета владельца (место пустеет/возвращается).
local function setCarried(owner: Player, slot: number, on: boolean)
	DataService.Mutate(owner, function(d)
		local it = d.Items[tostring(slot)]
		if it then
			it.Carried = if on then true else nil
		end
	end)
	BaseService.RefreshPlayer(owner)
end

function StealService.IsCarrying(player: Player): boolean
	return carries[player] ~= nil
end

local function attachModel(player: Player, item: Item): Model?
	local root = rootOf(player)
	return if root and player.Character then BaseVisuals.AttachAbove(item, root, player.Character, S.CarryHeight) else nil
end

local function setHeld(player: Player, item: Item?, stolen: boolean)
	player:SetAttribute("HeldItem", if item then (if item.Kind == "Pet" then item.Pet else "Lootbox") else "")
	player:SetAttribute("HeldStolen", stolen)
end

local function startCarry(player: Player, owner: Player, slot: number, item: Item): boolean
	local model = attachModel(player, item)
	if not model then
		return false
	end
	carries[player] = { Owner = owner, Slot = slot, Item = item, Model = model, IsOwner = owner == player }
	setHeld(player, item, owner ~= player)
	return true
end

local function endCarry(player: Player): Carry?
	local c = carries[player]
	carries[player] = nil
	if c then
		if c.Model.Parent then
			c.Model:Destroy()
		end
		if player.Parent == Players then
			setHeld(player, nil, false)
		end
	end
	return c
end

-- ── взять с базы ──

local function canTake(thief: Player, owner: Player?): (boolean, string?)
	if not owner or owner == thief then
		return false, nil
	end
	if not inLobby(thief) or carries[thief] or RagdollService.IsRagdolled(thief) then
		return false, nil
	end
	local d = DataService.Get(thief)
	if not d or not DataService.FreeSlot(d) then
		return false, "Your base is full!"
	end
	return true, nil
end

function StealService.TryPickup(thief: Player, base: number, slot: number)
	local owner = BaseService.GetOwner(base)
	local ok, why = canTake(thief, owner)
	if not ok or not owner then
		if why then
			Notifier.Error(thief, why)
		end
		return
	end
	if BaseService.IsProtected(base) then
		Notifier.Error(thief, "These items are protected!")
		return
	end
	local od = DataService.Get(owner)
	local item = od and od.Items[tostring(slot)]
	if not item or item.Carried then
		return
	end
	local part = BaseVisuals.SlotPart(base, slot)
	local root = rootOf(thief)
	if not root or (part and (root.Position - part.Position).Magnitude > S.PromptDistance + 6) then
		return
	end
	if startCarry(thief, owner, slot, table.clone(item)) then
		setCarried(owner, slot, true)
		alert(owner, "Stolen", thief, item)
		alert(thief, "Taking", owner, item)
	end
end

-- ── выпавшие предметы ──

local function removeDrop(id: number): Drop?
	local dr = drops[id]
	drops[id] = nil
	if dr and dr.Model.Parent then
		dr.Model:Destroy()
	end
	return dr
end

local function pickupDrop(player: Player, id: number)
	local dr = drops[id]
	if not dr or carries[player] or not inLobby(player) or RagdollService.IsRagdolled(player) then
		return
	end
	local root = rootOf(player)
	local pp = dr.Model.PrimaryPart
	if not root or not pp or (root.Position - pp.Position).Magnitude > S.PromptDistance + 6 then
		return
	end
	if player ~= dr.Owner then
		local ok, why = canTake(player, dr.Owner)
		if not ok then
			if why then
				Notifier.Error(player, why)
			end
			return
		end
	end
	removeDrop(id)
	if startCarry(player, dr.Owner, dr.Slot, dr.Item) then
		alert(player, if player == dr.Owner then "Recovered" else "Taking", nil, dr.Item)
		if player ~= dr.Owner then
			alert(dr.Owner, "Stolen", player, dr.Item)
		end
	else
		setCarried(dr.Owner, dr.Slot, false)
	end
end

local function makeDrop(c: Carry, pos: Vector3)
	nextDropId = (nextDropId % 65000) + 1
	local id = nextDropId
	local scatter = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 2 * S.DropScatter
	local m = BaseVisuals.MakeDrop(c.Item, id, c.Owner.UserId, pos + scatter, dropFolder, function(player)
		pickupDrop(player, id)
	end)
	drops[id] = { Owner = c.Owner, Slot = c.Slot, Item = c.Item, Model = m, Expire = os.clock() + S.DropReturnSeconds }
end

-- Бросить то, что несёт игрок (удар битой, DropItem). Предмет ложится на землю.
function StealService.Drop(player: Player)
	local root = rootOf(player)
	local c = endCarry(player)
	if not c then
		return
	end
	if c.Owner.Parent ~= Players then
		return
	end
	if root then
		makeDrop(c, root.Position)
		alert(player, "Dropped", nil, c.Item)
	else
		setCarried(c.Owner, c.Slot, false)
		alert(c.Owner, "Returned", nil, c.Item)
	end
end

-- Отменить кражу без выпадения: предмет сразу на место владельца (вор вышел/умер/ушёл в мир).
local function returnToOwner(player: Player)
	local c = endCarry(player)
	if c and c.Owner.Parent == Players then
		setCarried(c.Owner, c.Slot, false)
		if not c.IsOwner then
			alert(c.Owner, "Returned", nil, c.Item)
		end
	end
end

-- ── доставка ──

local function deliver(player: Player, c: Carry)
	endCarry(player)
	if c.IsOwner then
		setCarried(player, c.Slot, false)
		alert(player, "Returned", nil, c.Item)
		return
	end
	local od = DataService.Get(c.Owner)
	local cur = od and od.Items[tostring(c.Slot)]
	if not cur or not cur.Carried then
		return -- предмет уже не у владельца (не должно случаться)
	end
	local item = BaseService.RemoveItem(c.Owner, c.Slot)
	if not item then
		return
	end
	item.Carried = nil
	BaseService.PlaceItem(player, item)
	DataService.Mutate(player, function(d)
		d.Stats.Steals += 1
	end)
	DataService.Mutate(c.Owner, function(d)
		d.Stats.Stolen += 1
	end)
	alert(player, "Delivered", c.Owner, item)
	alert(c.Owner, "Lost", player, item)
end

local function tick()
	for player, c in carries do
		local root = rootOf(player)
		local base = BaseService.GetBase(player)
		if not root or not c.Model.Parent then
			returnToOwner(player)
		elseif not inLobby(player) then
			returnToOwner(player)
		elseif base and BaseService.IsInside(base, root.Position) then
			deliver(player, c)
		end
	end
	local now = os.clock()
	for id, dr in drops do
		if now >= dr.Expire then
			removeDrop(id)
			if dr.Owner.Parent == Players then
				setCarried(dr.Owner, dr.Slot, false)
				alert(dr.Owner, "Returned", nil, dr.Item)
			end
		end
	end
end

-- Владелец уходит: все его предметы в пути/на земле исчезают у воров (в профиле они остаются у владельца).
local function onOwnerLeaving(owner: Player)
	for player, c in carries do
		if c.Owner == owner and player ~= owner then
			endCarry(player)
			Notifier.Tell(player, "Steal", "The owner left - the item vanished!")
		end
	end
	for id, dr in drops do
		if dr.Owner == owner then
			removeDrop(id)
		end
	end
	returnToOwner(owner)
end

-- ── бита ──

local function onBat(attacker: Player)
	local target = Bat.Swing(attacker, inLobby)
	if not target then
		return
	end
	local carried = carries[target] ~= nil
	if carried then
		StealService.Drop(target)
	end
	Bat.Hit(attacker, target, carried, function(dir: Vector3)
		RagdollService.Ragdoll(target, S.RagdollSeconds, dir * S.BatImpulse + Vector3.new(0, S.BatImpulse * 0.4, 0))
	end)
end

function StealService.Start()
	local f = workspace:FindFirstChild("DroppedItems")
	if not f then
		f = Instance.new("Folder")
		f.Name = "DroppedItems"
		f.Parent = workspace
	end
	dropFolder = f :: Folder
	BaseService.SetPromptHandler(StealService.TryPickup)
	Net.PickupItem.On(function(player, v)
		if RateLimit.Allow(player, "Pickup", 0.3) then
			StealService.TryPickup(player, v.base, v.slot)
		end
	end)
	Net.PickupDropped.On(function(player, v)
		if RateLimit.Allow(player, "PickupDrop", 0.3) then
			pickupDrop(player, v.dropId)
		end
	end)
	Net.DropItem.On(function(player)
		StealService.Drop(player)
	end)
	Net.HitWithBat.On(onBat)
	DataService.OnReleasing:Connect(onOwnerLeaving)
	Players.PlayerAdded:Connect(function(p)
		setHeld(p, nil, false)
	end)
	Bat.Start()
	task.spawn(function()
		while true do
			task.wait(S.DeliverTick)
			tick()
		end
	end)
end

return StealService
