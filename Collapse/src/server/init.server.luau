--!strict
-- Boot: DI, managers. No business logic.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BaseClaimManager = require(script.core.BaseClaimManager)
local BoostOfferLogic = require(ReplicatedStorage.shared.util.BoostOfferLogic)
local BrainrotManager = require(script.core.BrainrotManager)
local CollapseManager = require(script.core.CollapseManager)
local EconomyManager = require(script.core.EconomyManager)
local EggGardenManager = require(script.core.EggGardenManager)
local EggManager = require(script.core.EggManager)
local HeroBagManager = require(script.core.HeroBagManager)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local PenWanderManager = require(script.core.PenWanderManager)
local ProfileManager = require(script.core.ProfileManager)
local SpeedManager = require(script.core.SpeedManager)
local ZoneRefreshManager = require(script.core.ZoneRefreshManager)
local ZoneStreamWarmup = require(script.core.ZoneStreamWarmup)

Logger.setMinLevel(if RunService:IsStudio() then "debug" else "warn")

local profileManager = ProfileManager.new()

local speedManager = SpeedManager.new({
    getData = function(player)
        return profileManager:getData(player)
    end,
})

local heroBagManager: HeroBagManager.HeroBagManager

local eggManager: EggManager.EggManager
local zoneRefreshManager: ZoneRefreshManager.ZoneRefreshManager

local eggGardenManager = EggGardenManager.new({
    getGrowSpeedMult = function(player)
        local data = profileManager:getData(player)
        if not data then
            return 1
        end
        return BoostOfferLogic.growSpeedMultiplier({
            ownsMoneyX2 = data.ownsMoneyX2,
            ownsGrowX2 = data.ownsGrowX2,
        })
    end,
    getData = function(player)
        return profileManager:getData(player)
    end,
    penHasSpace = function(player)
        return heroBagManager:penHasSpace(player)
    end,
    addHeroToBag = function(player, row)
        return heroBagManager:addToBag(player, row)
    end,
    onEggDelivered = function(nestId, _zoneIndex)
        eggManager:markNestDepleted(nestId)
    end,
    isZonesLocked = function()
        return zoneRefreshManager ~= nil and zoneRefreshManager:isLocked()
    end,
})

local economyManager = EconomyManager.new({
    getData = function(player)
        return profileManager:getData(player)
    end,
    onSkipEggGrow = function(player)
        return eggGardenManager:trySkipGrow(player)
    end,
    grantSpeedPower = function(player, amount)
        return speedManager:addPower(player, amount)
    end,
    getSpeedPower = function(player)
        return speedManager:getPower(player)
    end,
    setSpeedPower = function(player, power)
        speedManager:setPower(player, power)
    end,
    grantHero = function(player, heroName, rarity)
        return eggGardenManager:grantHero(player, heroName, rarity)
    end,
})

heroBagManager = HeroBagManager.new({
    getData = function(player)
        return profileManager:getData(player)
    end,
    sync = function(player)
        economyManager:sync(player)
    end,
})

profileManager:onReady(function(player, data)
    economyManager:onProfileReady(player, data)
    heroBagManager:syncTools(player)
end)

profileManager:start()
economyManager:start()
speedManager:start()
heroBagManager:start()

-- Plots before world systems so EggPlace / Zones resolve per player.
local baseClaimManager = BaseClaimManager.new()
baseClaimManager:start()

local zoneStreamWarmup = ZoneStreamWarmup.new()
zoneStreamWarmup:start()

local collapseManager = CollapseManager.new()
collapseManager:start()

eggManager = EggManager.new({
    collapse = collapseManager,
})
eggManager:start()

eggGardenManager:start()

zoneRefreshManager = ZoneRefreshManager.new({
    refreshNests = function()
        eggManager:refreshAll()
    end,
    isCollapseBusy = function()
        return collapseManager:isBusy()
    end,
    restoreNest = function(nestId)
        eggManager:restoreNest(nestId)
    end,
})
zoneRefreshManager:start()

local penWanderManager = PenWanderManager.new()
penWanderManager:start()

local brainrotManager = BrainrotManager.new({
    collapse = collapseManager,
})
brainrotManager:start()

Logger.info("server", "boot complete")
