--!nonstrict
-- CombatBoot: starts the round loop, items and bots (coder-combat). KartService is required first (it hooks the Zap kart events).

-- coder-kart's autopilot test pad: no rounds, no bots (they would spoil its measurements). Checked before any
-- require, because RoundService switches KartConfig.AutoSpawnOnJoin off when it loads.
if workspace:GetAttribute("KartTestSpawn") == true then
	warn("[Round] KartTestSpawn is on: rounds disabled")
	return
end

local KartService = require(script.Parent:WaitForChild("KartService"))
require(script.Parent:WaitForChild("PlayerData")).Start() -- saved data (ProfileStore); idempotent, also in KartBoot
local RoundService = require(script.Parent:WaitForChild("RoundService"))
local ItemService = require(script.Parent:WaitForChild("ItemService"))
local BotService = require(script.Parent:WaitForChild("BotService"))
local _ = KartService

ItemService.Start(RoundService)
BotService.Start(RoundService, ItemService)
RoundService.Start()
require(script.Parent:WaitForChild("Leaderboards")).Start() -- flow 07.11: lobby boards Kills / Wins / Played / BucksSpent
require(script.Parent:WaitForChild("Monetization")).Start(RoundService) -- the one ProcessReceipt (REVENGE)

-- DEV (Studio only): handles for agents/tests from the command bar or MCP
if game:GetService("RunService"):IsStudio() then
	_G.Combat = { Round = RoundService, Items = ItemService, Bots = BotService, Kart = KartService }
	local dev = Instance.new("BindableFunction")
	dev.Name = "CombatDev" -- ServerStorage.CombatDev:Invoke("trace", "Dart", "Forward") → text
	dev.OnInvoke = function(cmd, ...)
		return require(script.Parent:WaitForChild("CombatAutotest")).Dev(RoundService, ItemService, cmd, ...)
	end
	dev.Parent = game:GetService("ServerStorage")
end

-- DEV (Studio only): workspace attribute CombatAutotest = true runs scripted item checks once per round
if game:GetService("RunService"):IsStudio() and workspace:GetAttribute("CombatAutotest") == true then
	require(script.Parent:WaitForChild("CombatAutotest")).Run(RoundService, ItemService)
end
