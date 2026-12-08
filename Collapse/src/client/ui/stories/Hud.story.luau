--!strict
-- Hoarcekat: Hud + окна + blur/zoom. Path: ReplicatedStorage.UI.stories.Hud
-- Boost rail: in Studio edit (Hoarcekat) unlock delay is 0; in Play waits 3 min.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local HudProvider = require(script.Parent.Parent.context.HudProvider)
local HudShell = require(script.Parent.Parent.HudShell)
local InventoryMockData = require(script.Parent.Parent.inventory.MockData)
local mount = require(script.Parent.mount)

local function storyHud()
    return {
        coins = 100_000_000,
        rebirths = 0,
        upgrades = {},
        handUid = "",
        offersJson = "[]",
        slotsJson = "[]",
        inventoryJson = "[]",
        sellBoxCoins = 0,
        sellBoxDeposits = 0,
        sellCratesJson = "[]",
        indexFoundJson = "[]",
        rewardTrackStartedAt = 0,
        rewardClaimedJson = "[]",
        tutorialCompleted = true,
        boostOfferEndsAt = 0,
        ownsMoneyX2 = false,
        ownsGrowX2 = false,
        ownsSpeedDouble = false,
        pendingOfflineCoins = 0,
        treadmillLevel = 1,
        penLevel = 0,
        speedPower = 1_250,
        penIncomePerSec = 0,
    }
end

local function Story(): React.Node
    return React.createElement(HudProvider, {
        hud = storyHud(),
        buyUpgrade = function() end,
        onBoostOffer = function(offerId: string)
            print("[Hud] boost offer", offerId)
        end,
        onBoostOfferSeen = function() end,
    }, {
        Shell = React.createElement(HudShell, {
            coins = 100_000_000,
            speedPower = 1_250,
            inventoryItems = InventoryMockData.items(),
            inventoryMaxSlots = 12,
            onRebirth = function()
                print("[Hud] rebirth (no window yet)")
            end,
        }),
    })
end

return mount.screen(React.createElement(Story))
