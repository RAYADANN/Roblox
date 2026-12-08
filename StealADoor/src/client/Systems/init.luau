--!strict
-- Systems (coder-systems): клиентская обвязка систем coder-systems — ЕДИНСТВЕННАЯ точка для ui (без UI-разметки).
-- ui: local Systems = require(Players.LocalPlayer.PlayerScripts:WaitForChild("Client"):WaitForChild("Systems"))
-- Состояние: Systems.Data (PlayerDataSync, nil до загрузки), Systems.Bases[1..8] (BaseSync), Systems.MyBase().
-- Сигналы (Signal: :Connect(fn)) — см. ниже; действия — функции (сервер всё проверяет сам).
-- Время: Systems.Now() = workspace:GetServerTimeNow() (те же часы, что *At в данных).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal")) :: any
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetClient"))

local player = Players.LocalPlayer

local Systems = {}

Systems.Data = nil :: any -- последний PlayerDataSync
Systems.Bases = {} :: { [number]: any } -- base → последний BaseSync

-- ── сигналы для ui / vfx / звука ──
Systems.DataChanged = Signal.new() -- (data) — PlayerDataSync
Systems.BaseChanged = Signal.new() -- (base, packet) — BaseSync
Systems.Notify = Signal.new() -- ({kind, text})
Systems.Announcement = Signal.new() -- ({kind "Unpack"|"Luck"|"Rebirth", player, pet, rarity, mutation, untilAt})
Systems.Unpacked = Signal.new() -- ({base, slot, pet, rarity, mutation, world}) — вау-кадр распаковки
Systems.StealAlert = Signal.new() -- ({kind, other, pet, lootbox}) — тревога / подтверждения кражи
Systems.BatHit = Signal.new() -- ({attacker, victim, position, dropped}) — удар битой (у всех)
Systems.BatSwung = Signal.new() -- () — локальный взмах (анимация/звук сразу, до ответа сервера)
Systems.SpeedTrain = Signal.new() -- ({speed, gain}) — «+1.2K Speed» (дорожка, Speed Shop, группа); стат f64
Systems.OfflineEarnings = Signal.new() -- ({cash, seconds}) — окно «While you were away»
Systems.RebirthDone = Signal.new() -- ({rebirths, cashMult})
Systems.PurchaseResult = Signal.new() -- ({key, ok})
Systems.Ragdolled = Signal.new() -- (bool) — локальный игрок упал/встал (камера, звук)
Systems.ShopRequested = Signal.new() -- v1.3: (shopName "SpeedShop"|"TrailsShop"|"RobuxShop") — промпт «Open» у будки

function Systems.Now(): number
	return workspace:GetServerTimeNow()
end

function Systems.MyBase(): number
	return tonumber(player:GetAttribute("Base")) or 0
end

function Systems.IsProtected(base: number): boolean
	local b = Systems.Bases[base]
	return b ~= nil and (b.ownerInWorld or b.protectedUntil > Systems.Now())
end

-- Секунд до распаковки лутбокса (0 = готов).
function Systems.TimeLeft(readyAt: number): number
	return math.max(0, readyAt - Systems.Now())
end

-- v1.2 Index «когда-либо получал»: получал ли питомца (mutation nil = любую). Данные — Systems.Data.index.
function Systems.HasIndexed(petId: string, mutation: string?): boolean
	local d = Systems.Data
	if not d then
		return false
	end
	for _, e in d.index do
		if e.pet == petId then
			return mutation == nil or table.find(e.mutations, mutation) ~= nil
		end
	end
	return false
end

-- x2 Luck сервера: до какого времени (0 = нет) и кто купил.
function Systems.ServerLuck(): (number, string)
	local t = tonumber(workspace:GetAttribute("ServerLuckUntil")) or 0
	return if t > Systems.Now() then t else 0, tostring(workspace:GetAttribute("ServerLuckBuyer") or "")
end

-- ── действия (C→S) ──
function Systems.LockBase()
	Net.LockBase.Fire()
end
function Systems.UpgradeBase()
	Net.UpgradeBase.Fire()
end
function Systems.UpgradePet(slot: number)
	Net.UpgradePet.Fire({ slot = slot })
end
function Systems.SellPet(slot: number)
	Net.SellPet.Fire({ slot = slot })
end
function Systems.Rebirth(slots: { number }?)
	Net.Rebirth.Fire({ slots = slots or {} })
end
function Systems.PickupItem(base: number, slot: number)
	Net.PickupItem.Fire({ base = base, slot = slot })
end
function Systems.PickupDropped(dropId: number)
	Net.PickupDropped.Fire({ dropId = dropId })
end
function Systems.DropItem()
	Net.DropItem.Fire()
end
-- v1.1 скорость (GDD §15): уровень дорожки, трейлы за Cash, награда за группу.
function Systems.UpgradeTreadmill()
	Net.UpgradeTreadmill.Fire()
end
function Systems.BuyTrail(id: string)
	Net.BuyTrail.Fire({ id = id })
end
function Systems.EquipTrail(id: string)
	Net.EquipTrail.Fire({ id = id })
end
function Systems.ClaimGroupReward()
	Net.ClaimGroupReward.Fire()
end
-- Покупка за Robux (вкл. Speed Shop "Speed.150K"…): key из MonetizationConfig.List; slot — для SkipUnpack (0 = самый долгий лутбокс).
function Systems.Buy(key: string, slot: number?)
	Net.RobuxPurchase.Fire({ key = key, slot = slot or 0 })
end

local started = false
function Systems.Start()
	if started then
		return
	end
	started = true
	Net.PlayerDataSync.On(function(d)
		Systems.Data = d
		Systems.DataChanged:Fire(d)
	end)
	Net.BaseSync.On(function(b)
		Systems.Bases[b.base] = b
		Systems.BaseChanged:Fire(b.base, b)
	end)
	Net.Notify.On(function(v)
		Systems.Notify:Fire(v)
	end)
	Net.ServerAnnouncement.On(function(v)
		Systems.Announcement:Fire(v)
	end)
	Net.Unpacked.On(function(v)
		Systems.Unpacked:Fire(v)
	end)
	Net.StealAlert.On(function(v)
		Systems.StealAlert:Fire(v)
	end)
	Net.BatHit.On(function(v)
		Systems.BatHit:Fire(v)
	end)
	Net.SpeedTrain.On(function(v)
		Systems.SpeedTrain:Fire(v)
	end)
	Net.OfflineEarnings.On(function(v)
		Systems.OfflineEarnings:Fire(v)
	end)
	Net.RebirthDone.On(function(v)
		Systems.RebirthDone:Fire(v)
	end)
	Net.PurchaseResult.On(function(v)
		Systems.PurchaseResult:Fire(v)
	end)
	require(script:WaitForChild("Bat")).Start(Systems)
	require(script:WaitForChild("Prompts")).Start()
	require(script:WaitForChild("Ragdoll")).Start(Systems)
	require(script:WaitForChild("WorldPrompts")).Start(Systems)
end

return Systems
