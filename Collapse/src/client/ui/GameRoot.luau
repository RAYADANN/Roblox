--!strict
-- Collapse React root: HUD provider + App.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local App = require(script.Parent.App)
local FxKit = require(script.Parent.fx.FxKit)
local HudProvider = require(script.Parent.context.HudProvider)
local IndexFoundStore = require(script.Parent.Parent.core.IndexFoundStore)
local NetTypes = require(ReplicatedStorage.shared.net.NetTypes)
local Notification = require(script.Parent.Parent.core.Notification)
local ShopPrompt = require(script.Parent.Parent.core.ShopPrompt)
local SoundManager = require(script.Parent.Parent.core.SoundManager)
local TreadmillController = require(script.Parent.Parent.core.TreadmillController)
local TutorialGuide = require(script.Parent.Parent.core.TutorialGuide)
local WorldUpgradeBoards = require(script.Parent.Parent.core.WorldUpgradeBoards)
local Zap = require(script.Parent.Parent.net.NetClient)

local function emptyHud(): NetTypes.HudSyncPayload
    return {
        coins = 0,
        rebirths = 0,
        upgrades = {},
        handUid = "",
        offersJson = "[]",
        slotsJson = "[]",
        inventoryJson = "[]",
        sellBoxCoins = 0,
        sellBoxDeposits = 0,
        sellCratesJson = "[]",
        indexFoundJson = IndexFoundStore.getJson(),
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
        speedPower = 0,
        penIncomePerSec = 0,
    }
end

local function GameRoot(): React.Node
    local hud, setHud = React.useState(emptyHud)

    React.useEffect(function()
        local unsubIndex = IndexFoundStore.onChanged(function()
            setHud(function(prev)
                local nextHud = table.clone(prev)
                nextHud.indexFoundJson = IndexFoundStore.getJson()
                return nextHud
            end)
        end)
        local unsubHud = Zap.HudSync.SetCallback(function(payload)
            local nextHud = NetTypes.fromZapSync(payload)
            if nextHud.indexFoundJson == "[]" or nextHud.indexFoundJson == "" then
                nextHud.indexFoundJson = IndexFoundStore.getJson()
            end
            WorldUpgradeBoards.setUpgrades(
                nextHud.upgrades,
                nextHud.treadmillLevel,
                nextHud.penLevel,
                nextHud.coins
            )
            TreadmillController.setLevel(nextHud.treadmillLevel)
            TutorialGuide.onHud(nextHud.tutorialCompleted == true)
            setHud(nextHud)
        end)
        local unsubNotify = Zap.Notify.On(function(payload)
            if payload.kind == "robux_purchase" or payload.kind == "boost_owned" then
                SoundManager.play("purchase")
                SoundManager.play("confetti_pop")
                FxKit.confetti.play({ count = 420 })
                Notification.show({
                    text = if payload.kind == "boost_owned"
                        then "Boost unlocked!"
                        else "Purchase complete!",
                    color = Color3.fromRGB(80, 220, 120),
                })
            end
        end)
        return function()
            unsubIndex()
            unsubHud()
            unsubNotify()
        end
    end, {})

    local buyUpgrade = React.useCallback(function(upgradeId: string)
        task.spawn(function()
            local result: { ok: boolean }?
            if upgradeId == "treadmill" then
                result = Zap.BuyTreadmill.Call(0)
            elseif upgradeId == "pen" then
                result = Zap.BuyPenSlot.Call(0)
            else
                result = Zap.BuyUpgrade.Call(upgradeId)
            end
            if result and result.ok == true then
                SoundManager.play("purchase")
            end
        end)
    end, {})
    local onBoostOffer = React.useCallback(function(offerId: string)
        ShopPrompt.boost(offerId)
    end, {})
    local onBoostOfferSeen = React.useCallback(function() end, {})

    return React.createElement(HudProvider, {
        hud = hud,
        buyUpgrade = buyUpgrade,
        onBoostOffer = onBoostOffer,
        onBoostOfferSeen = onBoostOfferSeen,
    }, {
        App = React.createElement(App),
    })
end

return GameRoot
