--!strict
-- Boot AnimeDuels (сервер): DI, менеджеры, сеть. Без бизнес-логики.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Logger = require(ReplicatedStorage.shared.util.Logger)
Logger.setMinLevel(if RunService:IsStudio() then "debug" else "warn")

local Zap = require(script.net.NetServer)
local ProfileManager = require(script.core.ProfileManager)
local EconomyManager = require(script.core.EconomyManager)
local ShopManager = require(script.core.ShopManager)
local MonetizationManager = require(script.core.MonetizationManager)
local DevCommands = require(script.core.DevCommands)
local GameAnalytics = require(script.core.GameAnalytics)
local CombatServer = require(script.combat.CombatServer)
local MatchManager = require(script.match.MatchManager)

local function notify(player: Player, kind: string, payload: string)
	Zap.Notify.Fire(player, { kind = kind, payload = payload })
end

local profileManager = ProfileManager.new({})

local economy = EconomyManager.new({
	profileManager = profileManager,
	notify = notify,
	onEquipped = function(player: Player, data: any)
		CombatServer.setTechnique(player, data.equipped.Technique)
	end,
})

local LOADOUT_STATES = { Lobby = true, Queued = true, Results = true }
local shop = ShopManager.new({
	profileManager = profileManager,
	economy = economy,
	canChangeLoadout = function(player)
		local state = player:GetAttribute("MatchState")
		return state == nil or LOADOUT_STATES[state] == true
	end,
})

local monetization = MonetizationManager.new({
	profileManager = profileManager,
	economy = economy,
	shop = shop,
	notify = notify,
})

Zap.BuyTechnique.SetCallback(function(player, id)
	return shop:buyTechnique(player, id) :: any
end)
Zap.EquipItem.SetCallback(function(player, slot, id)
	return shop:equip(player, slot, id) :: any
end)
Zap.OpenCase.SetCallback(function(player, caseId)
	return shop:openCase(player, caseId) :: any
end)

profileManager:onLoaded(function(player, data)
	economy:sync(player)
	monetization:checkVip(player)
	GameAnalytics.log(player, "session_start", 1)
	if not data.firstSessionComplete then
		profileManager:mutate(player, function(d)
			d.firstSessionComplete = true
		end)
		GameAnalytics.log(player, "first_session", 1)
	end
end)

CombatServer.start()
MatchManager.start({
	onPlayerResult = function(player, result)
		economy:grantMatch(player, result)
	end,
	getLevel = function(player)
		return economy:getLevel(player)
	end,
	notify = notify,
})
economy:start()
monetization:start()
DevCommands.start({
	addGems = function(player, delta)
		return economy:addGems(player, delta, "dev")
	end,
})
profileManager:start()

Logger.info("server", "boot complete")
