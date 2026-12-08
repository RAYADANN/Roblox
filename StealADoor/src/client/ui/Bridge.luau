--!nonstrict
-- Bridge (ui v1): the ONE place where the UI touches game code. Everything else in ui/ only renders.
--   Bridge.Systems = Client.Systems (coder-systems: Data, Bases, signals DataChanged / BaseChanged / Notify /
--                    Announcement / Unpacked / StealAlert / SpeedTrain / OfflineEarnings / RebirthDone / PurchaseResult,
--                    actions LockBase / UpgradeBase / UpgradePet / SellPet / Rebirth / UpgradeTreadmill / BuyTrail /
--                    EquipTrail / ClaimGroupReward / Buy)
--   Bridge.Run     = Client.Run (coder-core: State, signals WorldEntered / CutsceneStarted / CutsceneEnded /
--                    LootboxGrabbed / GuardianWoke / Caught / Safe / RunDone / WorldLeft / BuyResult / StateChanged,
--                    actions SkipCutscene / WorldName; flags BuiltinSkip / BuiltinBanner)
--   Bridge.Cfg     = shared configs
-- Stories replace this module with ui/stories/MockBridge (same shape, no network) — see src/ui/stories/mount.luau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local client = script.Parent.Parent -- StarterPlayerScripts.Client
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Bridge = {}
Bridge.IsMock = false
Bridge.Systems = require(client:WaitForChild("Systems"))
Bridge.Run = require(client:WaitForChild("Run"))
Bridge.Player = Players.LocalPlayer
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

-- v1.1: «Open» prompts at the lobby booths (coder-systems v1.3 WorldPrompts): ("SpeedShop" | "TrailsShop" | "RobuxShop")
Bridge.ShopRequested = Bridge.Systems.ShopRequested

function Bridge.Now(): number
	return Bridge.Systems.Now()
end

function Bridge.Data()
	return Bridge.Systems.Data
end

function Bridge.MyBase(): number
	local d = Bridge.Systems.Data
	local b = d and d.base or 0
	if b == 0 then
		b = Bridge.Systems.MyBase()
	end
	return b
end

function Bridge.Base(base: number)
	return Bridge.Systems.Bases[base]
end

function Bridge.IsProtected(base: number): boolean
	return Bridge.Systems.IsProtected(base)
end

-- x2 Luck of the server: (untilAt or 0, buyer name)
function Bridge.ServerLuck(): (number, string)
	return Bridge.Systems.ServerLuck()
end

-- "Lobby" | "InWorld" | "Carrying" | "Spectating"
function Bridge.State(): string
	return Bridge.Run.State
end

-- item of MY base by slot (BaseSync packet), or nil
function Bridge.MyItem(slot: number)
	local b = Bridge.Systems.Bases[Bridge.MyBase()]
	if not b then
		return nil
	end
	for _, it in b.items do
		if it.slot == slot then
			return it
		end
	end
	return nil
end

function Bridge.MyItems(): { any }
	local b = Bridge.Systems.Bases[Bridge.MyBase()]
	return b and b.items or {}
end

-- the core client draws its own Skip button / world banner unless ui takes over (Run.BuiltinSkip / BuiltinBanner)
function Bridge.TakeOverRunUi()
	Bridge.Run.BuiltinSkip = false
	Bridge.Run.BuiltinBanner = false
end

-- door sign: coder-core lets ui replace Run/Signs.Make (same signature, BillboardGui named "DoorSign")
function Bridge.ReplaceDoorSign(make)
	local signs = client:FindFirstChild("Run") and client.Run:FindFirstChild("Signs")
	if signs then
		local S = require(signs)
		local original = S.Make
		-- a ui error must never break the core conveyor / doors: fall back to the core sign
		S.Make = function(...)
			local ok, gui = pcall(make, ...)
			if ok then
				return gui
			end
			warn("[UI] DoorSign failed, core sign used:", gui)
			return original(...)
		end
	end
end

return Bridge
