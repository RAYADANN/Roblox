--!nonstrict
-- MockBridge (stories): drop-in for ui/Bridge in the Hoarcekat clone of the UI. Same shape as the real Bridge
-- (Systems / Run / Cfg / Player + helpers), no network, no LocalPlayer. Must be self-contained (no script.Parent
-- requires): mount.env() clones it over `Bridge` inside the cloned UI folder. Stories drive it through Bridge.Mock:
--   Mock.setData(d) · Mock.setBase(packet) · Mock.setLuck(untilAt, buyer) · Mock.setState(s) · Mock.spawn(fn) ·
--   Mock.destroy() · Mock.log (actions pressed, printed to Output).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Bridge = {}
Bridge.IsMock = true
Bridge.Player = nil
Bridge.Cfg = {
	Pet = require(Shared:WaitForChild("PetConfig")),
	Rarity = require(Shared:WaitForChild("RarityConfig")),
	Door = require(Shared:WaitForChild("DoorConfig")),
	World = require(Shared:WaitForChild("WorldConfig")),
	Speed = require(Shared:WaitForChild("SpeedConfig")),
	Money = require(Shared:WaitForChild("MonetizationConfig")),
	Rebirth = require(Shared:WaitForChild("RebirthConfig")),
	Base = require(Shared:WaitForChild("BaseConfig")),
	Economy = require(Shared:WaitForChild("EconomyConfig")),
}

local Mock = { threads = {}, luckUntil = 0, luckBuyer = "" }
Bridge.Mock = Mock

local function now(): number
	return os.time() + (os.clock() % 1)
end

-- ── Systems ────────────────────────────────────────────────────────────────────────────────────────────────
local Systems = { Data = nil, Bases = {} }
for _, name in { "DataChanged", "BaseChanged", "Notify", "Announcement", "Unpacked", "StealAlert", "BatHit", "BatSwung", "SpeedTrain", "OfflineEarnings", "RebirthDone", "PurchaseResult", "Ragdolled", "ShopRequested" } do
	Systems[name] = Signal.new()
end
function Systems.Now()
	return now()
end
function Systems.MyBase()
	return Systems.Data and Systems.Data.base or 1
end
function Systems.IsProtected(base)
	local b = Systems.Bases[base]
	return b ~= nil and (b.ownerInWorld or b.protectedUntil > now())
end
function Systems.TimeLeft(readyAt)
	return math.max(0, readyAt - now())
end
function Systems.ServerLuck()
	return if Mock.luckUntil > now() then Mock.luckUntil else 0, Mock.luckBuyer
end
for _, action in { "LockBase", "UpgradeBase", "UpgradePet", "SellPet", "Rebirth", "PickupItem", "PickupDropped", "DropItem", "UpgradeTreadmill", "BuyTrail", "EquipTrail", "ClaimGroupReward", "Buy" } do
	Systems[action] = function(...)
		print("[story] action", action, ...)
	end
end
Bridge.Systems = Systems
Bridge.ShopRequested = Systems.ShopRequested

-- ── Run ────────────────────────────────────────────────────────────────────────────────────────────────────
local Run = { State = "Lobby", Base = 0, World = nil, RecSpeed = 0, Doors = {}, ConveyorDoors = {}, BuiltinSkip = true, BuiltinBanner = true }
for _, name in { "StateChanged", "WorldEntered", "WorldLeft", "CutsceneStarted", "CutsceneEnded", "LootboxGrabbed", "GuardianWoke", "GuardianChanged", "Caught", "Safe", "RunDone", "DoorPlaced", "DoorRemoved", "BuyResult", "ConveyorChanged" } do
	Run[name] = Signal.new()
end
function Run.SkipCutscene()
	print("[story] SkipCutscene")
	Run.CutsceneEnded:Fire(Run.World)
end
function Run.WorldName(world)
	local w = world and Bridge.Cfg.World.ById[world]
	return if w then w.Name else ""
end
for _, action in { "BuyDoor", "EnterDoor", "ExitDoor", "GrabLootbox" } do
	Run[action] = function(...)
		print("[story] action", action, ...)
	end
end
Bridge.Run = Run

-- ── helpers (same as Bridge) ───────────────────────────────────────────────────────────────────────────────
function Bridge.Now()
	return now()
end
function Bridge.Data()
	return Systems.Data
end
function Bridge.MyBase()
	return Systems.MyBase()
end
function Bridge.Base(base)
	return Systems.Bases[base]
end
function Bridge.IsProtected(base)
	return Systems.IsProtected(base)
end
function Bridge.ServerLuck()
	return Systems.ServerLuck()
end
function Bridge.State()
	return Run.State
end
function Bridge.MyItem(slot)
	local b = Systems.Bases[Bridge.MyBase()]
	for _, it in if b then b.items else {} do
		if it.slot == slot then
			return it
		end
	end
	return nil
end
function Bridge.MyItems()
	local b = Systems.Bases[Bridge.MyBase()]
	return b and b.items or {}
end
function Bridge.TakeOverRunUi()
	Run.BuiltinSkip = false
	Run.BuiltinBanner = false
end
function Bridge.ReplaceDoorSign(_make) end

-- ── mock controls ──────────────────────────────────────────────────────────────────────────────────────────
function Mock.now()
	return now()
end
function Mock.setData(d)
	Systems.Data = d
	Systems.DataChanged:Fire(d)
end
function Mock.setBase(b)
	Systems.Bases[b.base] = b
	Systems.BaseChanged:Fire(b.base, b)
end
function Mock.setLuck(untilAt, buyer)
	Mock.luckUntil, Mock.luckBuyer = untilAt, buyer or ""
end
function Mock.setState(s)
	Run.State = s
	Run.StateChanged:Fire({ state = s, base = 1, world = "Forest", recSpeed = 0 })
end
function Mock.spawn(fn)
	local th = task.spawn(fn)
	table.insert(Mock.threads, th)
	return th
end
function Mock.destroy()
	for _, th in Mock.threads do
		pcall(task.cancel, th)
	end
	Mock.threads = {}
end

return Bridge
