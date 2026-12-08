--!strict
-- HUD + окна: Shop / Index / Rewards. Blur + zoom через useModalFocus.
-- Слои (Sibling): icons < inventory(12) < windows(50) < FX(60) < money/speed(100).
-- SoundManager опционален: в Hoarcekat UI живёт в ReplicatedStorage без client.core.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local BoostOfferLogic = require(ReplicatedStorage.shared.util.BoostOfferLogic)
local BoostOffers = require(script.Parent.hud.components.BoostOffers)
local ExclusiveShopPanel = require(script.Parent.shop.ExclusiveShopPanel)
local Formatters = require(script.Parent.util.Formatters)
local FxOverlay = require(script.Parent.fx.FxOverlay)
local HudContext = require(script.Parent.context.HudContext)
local HudGate = require(script.Parent.util.HudGate)
local HudPanel = require(script.Parent.hud.HudPanel)
local IndexMockData = require(script.Parent.index.MockData)
local IndexPanel = require(script.Parent.index.IndexPanel)
local InventoryPanel = require(script.Parent.inventory.InventoryPanel)
local MoneyDisplay = require(script.Parent.hud.components.MoneyDisplay)
local MoneyGainFx = require(script.Parent.fx.MoneyGainFx)
local NetTypes = require(ReplicatedStorage.shared.net.NetTypes)
local OfflineEarningsPanel = require(script.Parent.offlineEarnings.OfflineEarningsPanel)
local PenRosterLogic = require(ReplicatedStorage.shared.util.PenRosterLogic)
local PenUpgradeDatabase = require(ReplicatedStorage.shared.data.PenUpgradeDatabase)
local PenUpgradeLogic = require(ReplicatedStorage.shared.util.PenUpgradeLogic)
local ProductIds = require(ReplicatedStorage.shared.data.ProductIds)
local RewardTimerLogic = require(ReplicatedStorage.shared.util.RewardTimerLogic)
local RewardsMockData = require(script.Parent.rewards.MockData)
local RewardsPanel = require(script.Parent.rewards.RewardsPanel)
local ShopMockData = require(script.Parent.shop.MockData)
local SpeedPowerDisplay = require(script.Parent.hud.components.SpeedPowerDisplay)
local UpgradeLogic = require(ReplicatedStorage.shared.util.UpgradeLogic)
local UpgradesPanel = require(script.Parent.upgrades.UpgradesPanel)
local ZoneRefreshDisplay = require(script.Parent.hud.components.ZoneRefreshDisplay)
local inventoryFromSlots = require(script.Parent.inventory.fromSlots)
local inventoryTypes = require(script.Parent.inventory.types)
local useModalFocus = require(script.Parent.hooks.useModalFocus)

-- Zap / ShopPrompt only exist under StarterPlayer (not in Hoarcekat ReplicatedStorage.UI).
local function getZap(): any?
    local parent = script.Parent.Parent
    local net = parent:FindFirstChild("net")
    if net == nil then
        return nil
    end
    local mod = net:FindFirstChild("NetClient")
    if mod == nil then
        return nil
    end
    local ok, zap = pcall(require, mod)
    if ok then
        return zap
    end
    return nil
end

local function getShopPrompt(): any?
    local parent = script.Parent.Parent
    local core = parent:FindFirstChild("core")
    if core == nil then
        return nil
    end
    local mod = core:FindFirstChild("ShopPrompt")
    if mod == nil then
        return nil
    end
    local ok, shop = pcall(require, mod)
    if ok then
        return shop
    end
    return nil
end

export type WindowId = "shop" | "index" | "rewards" | "upgrades"

export type Props = {
    coins: number?,
    speedPower: number?,
    indexFoundJson: string?,
    rewardTrackStartedAt: number?,
    rewardClaimedJson: string?,
    pendingOfflineCoins: number?,
    --- Server claim; returns coinsGranted (0 for speed/hero / fail).
    onClaimReward: ((rewardId: string) -> number)?,
    onClaimOffline: (() -> ())?,
    onDoubleOffline: (() -> ())?,
    onRebirth: (() -> ())?,
    onUpgrades: (() -> ())?,
    --- Hoarcekat / tests: skip slotsJson.
    inventoryItems: { inventoryTypes.InventoryItem }?,
    inventoryMaxSlots: number?,
}

local function readSpeedPowerAttr(): number
    local player = Players.LocalPlayer
    if player == nil then
        return 0
    end
    local v = player:GetAttribute("SpeedPower")
    if typeof(v) == "number" then
        return math.max(0, v)
    end
    return 0
end

local function playSound(eventId: string)
    local core = script.Parent.Parent:FindFirstChild("core")
    if core == nil then
        return
    end
    local module = core:FindFirstChild("SoundManager")
    if module == nil then
        return
    end
    local ok, sound = pcall(require, module)
    if ok and sound ~= nil then
        sound.play(eventId)
    end
end

local function playClick()
    playSound("ui_click")
end

local function playClose()
    playSound("ui_close")
end

local function playShopOpen()
    playSound("shop_open")
end

local function nowSec(): number
    return math.floor(workspace:GetServerTimeNow())
end

local function parseClaimedIds(raw: string?): { string }
    local decoded = NetTypes.decodeJsonArray(raw or "[]")
    local ids: { string } = {}
    for _, id in decoded do
        if typeof(id) == "string" then
            table.insert(ids, id)
        end
    end
    return ids
end

local function buildRewardItems(startedAt: number?, claimedJson: string?)
    local opts: RewardsMockData.ItemsOpts = {
        claimedIds = parseClaimedIds(claimedJson),
    }
    if startedAt ~= nil and startedAt > 0 then
        opts.trackStartedAt = startedAt
    end
    return RewardsMockData.items(opts)
end

local function HudShell(props: Props): React.Node
    local ctx = React.useContext(HudContext)
    local open, setOpen = React.useState(nil :: WindowId?)
    local penOpen, setPenOpen = React.useState(false)
    local coins, setCoins = React.useState(props.coins or 100_000_000)
    local speedPower, setSpeedPower = React.useState(function()
        if props.speedPower ~= nil then
            return props.speedPower
        end
        return readSpeedPowerAttr()
    end)
    local hudVisible, setHudVisible = React.useState(HudGate.isVisible())
    local zoneRefreshEndsAt, setZoneRefreshEndsAt = React.useState(0)
    local offlineDismissed, setOfflineDismissed = React.useState(false)
    local rewardItems, setRewardItems = React.useState(function()
        return buildRewardItems(props.rewardTrackStartedAt, props.rewardClaimedJson)
    end)
    local now, setNow = React.useState(nowSec)
    local pendingOffline = math.max(0, props.pendingOfflineCoins or 0)
    local showOffline = pendingOffline > 0 and not offlineDismissed and hudVisible
    useModalFocus((open ~= nil or showOffline) and hudVisible)

    React.useEffect(function()
        return HudGate.onChanged(function(visible)
            setHudVisible(visible)
            if not visible then
                setOpen(nil)
                setPenOpen(false)
            end
        end)
    end, {})

    React.useEffect(function()
        local zap = getZap()
        if not zap or not zap.ZoneRefreshSync then
            return nil
        end
        return zap.ZoneRefreshSync.On(function(payload: { endsAt: number })
            setZoneRefreshEndsAt(payload.endsAt or 0)
        end)
    end, {})

    React.useEffect(function()
        if props.coins ~= nil then
            setCoins(props.coins)
        end
    end, { props.coins })

    -- Live Speed Power: attribute is updated every treadmill tick.
    -- Do NOT gate on props.speedPower — HudSync is rare and was freezing the counter at 0.
    React.useEffect(function()
        local player = Players.LocalPlayer
        if player == nil then
            return nil
        end
        local function pull()
            local live = readSpeedPowerAttr()
            if live > 0 then
                setSpeedPower(live)
            elseif props.speedPower ~= nil then
                setSpeedPower(props.speedPower)
            else
                setSpeedPower(0)
            end
        end
        pull()
        local conn = player:GetAttributeChangedSignal("SpeedPower"):Connect(pull)
        return function()
            conn:Disconnect()
        end
    end, { props.speedPower })

    React.useEffect(function()
        if (props.pendingOfflineCoins or 0) > 0 then
            setOfflineDismissed(false)
        end
    end, { props.pendingOfflineCoins })

    React.useEffect(function()
        setRewardItems(buildRewardItems(props.rewardTrackStartedAt, props.rewardClaimedJson))
    end, { props.rewardTrackStartedAt, props.rewardClaimedJson } :: { unknown })

    React.useEffect(function()
        return function()
            FxOverlay.setHost(nil)
        end
    end, {})

    React.useEffect(function()
        local acc = 0
        local conn = RunService.Heartbeat:Connect(function(dt)
            acc += dt
            if acc < 0.5 then
                return
            end
            acc = 0
            setNow(nowSec())
        end)
        return function()
            conn:Disconnect()
        end
    end, {})

    local claimRows = {}
    for _, item in rewardItems do
        table.insert(claimRows, {
            claimed = item.claimed == true,
            unlockAt = item.unlockAt,
        })
    end
    local claimableIndex = RewardTimerLogic.firstClaimableIndex(claimRows, now)
    local giftAttention = claimableIndex ~= nil and open ~= "rewards"

    local function close()
        playClose()
        setOpen(nil)
    end

    local function openWindow(id: WindowId)
        if id == "shop" then
            playShopOpen()
        else
            playClick()
        end
        setPenOpen(false)
        setOpen(id)
    end

    local function handleRewardClaim(id: string, from: Vector2)
        local slotCoins = 0
        for _, item in rewardItems do
            if item.id == id then
                slotCoins = item.coins or 0
                break
            end
        end

        local gain = slotCoins
        local serverDriven = props.onClaimReward ~= nil
        if serverDriven then
            gain = props.onClaimReward(id)
            if gain < 0 then
                return
            end
        end

        setRewardItems(function(prev)
            local nextItems = table.clone(prev)
            for i, item in nextItems do
                if item.id == id then
                    local copy = table.clone(item)
                    copy.claimed = true
                    nextItems[i] = copy
                    break
                end
            end
            return nextItems
        end)

        if gain <= 0 then
            return
        end

        MoneyGainFx.play({
            from = from,
            amount = gain,
            onLanded = if serverDriven
                then nil
                else function()
                    setCoins(function(c)
                        return c + gain
                    end)
                end,
        })
    end

    local overlay: React.Node? = nil
    if open == "shop" then
        local hud = ctx.hud
        local endsAt = hud.boostOfferEndsAt or 0
        local seenAt = if endsAt > 0 then endsAt - BoostOfferLogic.durationSec() else 0
        local saleActive = BoostOfferLogic.isSaleActive(seenAt, nowSec())
        overlay = React.createElement(ExclusiveShopPanel, {
            boosts = ShopMockData.boosts({
                saleActive = saleActive,
                ownsMoneyX2 = hud.ownsMoneyX2 == true,
                ownsGrowX2 = hud.ownsGrowX2 == true,
            }),
            cash = ShopMockData.cash(),
            speedDoubles = ShopMockData.speedDoubles({
                treadmillLevel = hud.treadmillLevel or 1,
            }),
            speedPacks = ShopMockData.speedPacks(),
            onBuy = function(productId: string)
                playClick()
                local shop = getShopPrompt()
                if productId == "money_x2" or productId == "grow_x2" then
                    if ctx.onBoostOffer then
                        ctx.onBoostOffer(productId)
                    elseif shop then
                        shop.boost(productId)
                    end
                    return
                end
                if productId == "gp_vip" then
                    if shop then
                        shop.gamePass(ProductIds.VIP)
                    end
                    return
                end
                if productId == "speed_double" then
                    if shop then
                        shop.speedDouble()
                    end
                    return
                end
                if productId == "speed_upgrade_treadmill" then
                    if shop then
                        shop.treadmillSkip(hud.treadmillLevel or 1)
                    end
                    return
                end
                if string.sub(productId, 1, 11) == "speed_pack_" then
                    if shop then
                        shop.speedPack(productId)
                    end
                    return
                end
                if
                    productId == "cash_small"
                    or productId == "cash_medium"
                    or productId == "cash_big"
                then
                    if shop then
                        shop.cash(productId)
                    end
                    return
                end
                print(`[Shop] unhandled buy {productId}`)
            end,
            onGift = function(_productId: string) end,
            onClose = close,
        })
    elseif open == "index" then
        local foundRaw = NetTypes.decodeJsonArray(props.indexFoundJson or "[]")
        local foundKeys: { string } = {}
        for _, key in foundRaw do
            if typeof(key) == "string" then
                table.insert(foundKeys, key)
            end
        end
        overlay = React.createElement(IndexPanel, {
            items = IndexMockData.items({ foundKeys = foundKeys }),
            onClose = close,
        })
    elseif open == "rewards" then
        overlay = React.createElement(RewardsPanel, {
            items = rewardItems,
            onClose = close,
            onClaim = handleRewardClaim,
            onSkipAll = function()
                playClick()
                local shop = getShopPrompt()
                if shop then
                    shop.skipAllRewards()
                end
            end,
        })
    elseif open == "upgrades" then
        overlay = React.createElement(UpgradesPanel, {
            onClose = close,
            onBuyRobux = function(upgradeId: string)
                playClick()
                local shop = getShopPrompt()
                if upgradeId == "treadmill" then
                    if shop then
                        shop.treadmillSkip(ctx.hud.treadmillLevel or 1)
                    end
                    return
                end
                local productId = UpgradeLogic.productId(upgradeId)
                if typeof(productId) == "number" and productId > 0 then
                    MarketplaceService:PromptProductPurchase(Players.LocalPlayer, productId)
                end
            end,
        })
    end

    local offlineOverlay = if showOffline
        then React.createElement(OfflineEarningsPanel, {
            data = {
                headline = "While OFFLINE  you earned..",
                currentText = Formatters.money(pendingOffline),
                doubleText = Formatters.money(pendingOffline * 2),
                doublePrice = ProductIds.OfflineDoubleRobuxPrice,
            },
            onCancel = function()
                playClick()
                setOfflineDismissed(true)
                if props.onClaimOffline then
                    props.onClaimOffline()
                end
            end,
            onDouble = function()
                playClick()
                if props.onDoubleOffline then
                    props.onDoubleOffline()
                end
            end,
        })
        else nil

    local penItems = inventoryFromSlots.resolvePen(ctx.hud.slotsJson, props.inventoryItems, nil)
    local penLevel = math.max(0, math.floor(ctx.hud.penLevel or 0))
    local penCap = props.inventoryMaxSlots or PenUpgradeLogic.activeSlots(penLevel)
    local nextPenCost = PenUpgradeLogic.costToNext(penLevel)
    local penMaxed = penLevel >= PenUpgradeDatabase.SoftLaunchMaxLevel or nextPenCost == nil
    local extraSlotText = if penMaxed
        then "+ 1 EQUIP [MAX]"
        else `+ 1 EQUIP [{Formatters.money(nextPenCost :: number)}]`

    return React.createElement("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = hudVisible,
    }, {
        Hud = React.createElement(HudPanel, {
            data = { coins = coins },
            giftAttention = giftAttention,
            rightVisible = not penOpen,
            onShop = function()
                openWindow("shop")
            end,
            onIndex = function()
                openWindow("index")
            end,
            onGift = function()
                openWindow("rewards")
            end,
            onInventory = function()
                playClick()
                setOpen(nil)
                setPenOpen(true)
            end,
            onRebirth = props.onRebirth,
        }),
        BoostRail = React.createElement(BoostOffers),
        Inventory = if hudVisible
            then React.createElement(InventoryPanel, {
                open = penOpen,
                items = penItems,
                maxSlots = penCap,
                extraSlotText = extraSlotText,
                onClose = function()
                    playClose()
                    setPenOpen(false)
                end,
                onUnequip = function(uid: string)
                    playClick()
                    task.spawn(function()
                        local zap = getZap()
                        if zap and zap.UnequipPenHero then
                            zap.UnequipPenHero.Call(uid)
                        end
                    end)
                end,
                onEquipBest = function()
                    playClick()
                    local bag = inventoryFromSlots.fromBagJson(ctx.hud.inventoryJson)
                    local plan = PenRosterLogic.planEquipBest(penItems, bag, penCap)
                    task.spawn(function()
                        local zap = getZap()
                        if not zap then
                            return
                        end
                        for _, uid in plan.toUnequip do
                            if zap.UnequipPenHero then
                                zap.UnequipPenHero.Call(uid)
                            end
                        end
                        for _, uid in plan.toEquip do
                            if zap.EquipPenHero then
                                zap.EquipPenHero.Call(uid)
                            end
                        end
                    end)
                end,
                onBuyExtraSlot = function()
                    playClick()
                    task.spawn(function()
                        local zap = getZap()
                        if zap and zap.BuyPenSlot then
                            local result = zap.BuyPenSlot.Call(0)
                            if result and result.ok == true then
                                playSound("purchase")
                            end
                        end
                    end)
                end,
            })
            else nil,
        Window = if overlay
            then React.createElement("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ZIndex = 50,
            }, {
                Panel = overlay,
            })
            else nil,
        Offline = if offlineOverlay
            then React.createElement("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ZIndex = 55,
            }, {
                Panel = offlineOverlay,
            })
            else nil,
        FxHost = React.createElement("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 60,
            ref = function(rbx: Frame?)
                FxOverlay.setHost(rbx)
            end,
        }),
        Speed = React.createElement(SpeedPowerDisplay, {
            amount = speedPower,
        }),
        Money = React.createElement(MoneyDisplay, {
            amount = coins,
        }),
        ZoneTimer = React.createElement(ZoneRefreshDisplay, {
            endsAt = zoneRefreshEndsAt,
        }),
    })
end

return HudShell
