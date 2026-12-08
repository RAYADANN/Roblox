--!strict
-- Coins, pen income, treadmill/pen buys, timed rewards, offline. Robux → EconomyReceipts.

local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] Packages missing")
local Trove = require(Packages.Trove)

local BoostOfferLogic = require(ReplicatedStorage.shared.util.BoostOfferLogic)
local BuyUpgradeLogic = require(ReplicatedStorage.shared.util.BuyUpgradeLogic)
local EconomyPen = require(script.Parent.EconomyPen)
local EconomyReceipts = require(script.Parent.EconomyReceipts)
local NetTypes = require(ReplicatedStorage.shared.net.NetTypes)
local OfflineEarningsLogic = require(ReplicatedStorage.shared.util.OfflineEarningsLogic)
local PenIncomeLogic = require(ReplicatedStorage.shared.util.PenIncomeLogic)
local PenUpgradeLogic = require(ReplicatedStorage.shared.util.PenUpgradeLogic)
local PlayerDataMod = require(ReplicatedStorage.shared.types.PlayerData)
local RewardTrackLogic = require(ReplicatedStorage.shared.util.RewardTrackLogic)
local TreadmillBuyLogic = require(ReplicatedStorage.shared.util.TreadmillBuyLogic)
local Zap = require(script.Parent.Parent.net.NetServer)

type PlayerData = PlayerDataMod.PlayerData

export type Deps = {
    getData: (Player) -> PlayerData?,
    onSkipEggGrow: ((Player) -> boolean)?,
    grantSpeedPower: ((Player, number) -> number)?,
    getSpeedPower: ((Player) -> number)?,
    setSpeedPower: ((Player, number) -> ())?,
    grantHero: ((Player, string, string) -> boolean)?,
}

export type EconomyManager = {
    start: (self: EconomyManager) -> (),
    destroy: (self: EconomyManager) -> (),
    sync: (self: EconomyManager, player: Player) -> (),
    onProfileReady: (self: EconomyManager, player: Player, data: PlayerData) -> (),
    buyUpgrade: (
        self: EconomyManager,
        player: Player,
        upgradeId: string
    ) -> NetTypes.BuyUpgradeResult,
}

local EconomyManager = {}
EconomyManager.__index = EconomyManager

local INCOME_TICK_SEC = 1
local SOFT_LAUNCH_PEN = true

local function nowUnix(): number
    return math.floor(workspace:GetServerTimeNow())
end

function EconomyManager.new(deps: Deps): EconomyManager
    local self = setmetatable({
        _getData = deps.getData,
        _onSkipEggGrow = deps.onSkipEggGrow,
        _grantSpeedPower = deps.grantSpeedPower,
        _getSpeedPower = deps.getSpeedPower,
        _setSpeedPower = deps.setSpeedPower,
        _grantHero = deps.grantHero,
        _trove = Trove.new(),
        _processedReceipts = {} :: { [string]: boolean },
        _incomeAcc = 0,
        _lastIncomeAt = {} :: { [Player]: number },
    }, EconomyManager) :: any
    return self :: EconomyManager
end

function EconomyManager:_receiptHost(): EconomyReceipts.Host
    return {
        getData = self._getData,
        sync = function(player: Player)
            self:sync(player)
        end,
        onSkipEggGrow = self._onSkipEggGrow,
        grantSpeedPower = self._grantSpeedPower,
        grantHero = self._grantHero,
        softLaunchPen = SOFT_LAUNCH_PEN,
        nowUnix = nowUnix,
    }
end

function EconomyManager:_publishAttrs(player: Player, data: PlayerData)
    player:SetAttribute("TreadmillLevel", TreadmillBuyLogic.clampLevel(data.treadmillLevel or 1))
    player:SetAttribute("OwnsSpeedDouble", data.ownsSpeedDouble == true)
    player:SetAttribute("PenLevel", math.max(0, math.floor(data.penLevel or 0)))
    if self._getSpeedPower then
        player:SetAttribute("SpeedPower", self._getSpeedPower(player))
    else
        player:SetAttribute("SpeedPower", data.speedPower or 0)
    end
end

function EconomyManager:_buildHud(player: Player, data: PlayerData): NetTypes.HudSyncPayload
    local income = EconomyPen.liveIncomePerSec(data, player.UserId)
    local speedPower = if self._getSpeedPower
        then self._getSpeedPower(player)
        else (data.speedPower or 0)
    return {
        coins = data.coins,
        rebirths = data.rebirths,
        upgrades = data.upgrades,
        handUid = data.handUid or "",
        offersJson = "[]",
        slotsJson = EconomyPen.slotsJson(player.UserId),
        inventoryJson = NetTypes.encodeInventory(data.inventory or {}),
        sellBoxCoins = data.activeSellBox.coins,
        sellBoxDeposits = data.activeSellBox.depositCount,
        sellCratesJson = "[]",
        indexFoundJson = HttpService:JSONEncode(data.indexFound),
        rewardTrackStartedAt = data.rewardTrackStartedAt or 0,
        rewardClaimedJson = HttpService:JSONEncode(data.rewardClaimed or {}),
        tutorialCompleted = data.tutorialCompleted == true,
        boostOfferEndsAt = BoostOfferLogic.endsAt(data.boostOfferSeenAt or 0),
        ownsMoneyX2 = data.ownsMoneyX2 == true,
        ownsGrowX2 = data.ownsGrowX2 == true,
        ownsSpeedDouble = data.ownsSpeedDouble == true,
        pendingOfflineCoins = data.pendingOfflineCoins or 0,
        treadmillLevel = TreadmillBuyLogic.clampLevel(data.treadmillLevel or 1),
        penLevel = math.max(0, math.floor(data.penLevel or 0)),
        speedPower = speedPower,
        penIncomePerSec = income,
    }
end

function EconomyManager:sync(player: Player)
    local data = self._getData(player)
    if not data then
        return
    end
    self:_publishAttrs(player, data)
    Zap.HudSync.Fire(player, NetTypes.toZapSync(self:_buildHud(player, data)))
end

function EconomyManager:onProfileReady(player: Player, data: PlayerData)
    local now = nowUnix()
    if (data.boostOfferSeenAt or 0) <= 0 then
        data.boostOfferSeenAt = now
    end
    if (data.rewardTrackStartedAt or 0) <= 0 then
        data.rewardTrackStartedAt = now
    end
    if (data.treadmillLevel or 0) < 1 then
        data.treadmillLevel = 1
    end
    EconomyReceipts.syncGamePasses(player, data)

    local income = EconomyPen.liveIncomePerSec(data, player.UserId)
    local pending = math.max(0, data.pendingOfflineCoins or 0)
    local last = math.max(0, data.lastSeenAt or 0)
    if pending <= 0 and last > 0 then
        data.pendingOfflineCoins = OfflineEarningsLogic.computeFromLiveRate(income, now - last)
    end
    data.lastSeenAt = now

    if self._setSpeedPower then
        self._setSpeedPower(player, math.max(0, data.speedPower or 0))
    end

    self._lastIncomeAt[player] = os.clock()
    self:sync(player)
end

function EconomyManager:buyUpgrade(player: Player, upgradeId: string): NetTypes.BuyUpgradeResult
    local data = self._getData(player)
    if not data then
        return { success = false, error = "profile", coins = 0 }
    end
    if typeof(upgradeId) ~= "string" then
        return { success = false, error = "invalid", coins = data.coins }
    end

    if upgradeId == "treadmill" then
        local result = TreadmillBuyLogic.tryBuy(data.treadmillLevel or 1, data.coins)
        if not result.ok then
            return { success = false, error = result.error, coins = data.coins }
        end
        data.coins = result.coins
        data.treadmillLevel = result.treadmillLevel
        self:sync(player)
        return { success = true, error = nil, coins = data.coins }
    end

    if upgradeId == "pen" then
        local result = PenUpgradeLogic.tryBuy(data.penLevel or 0, data.coins, SOFT_LAUNCH_PEN)
        if not result.ok then
            return { success = false, error = result.error, coins = data.coins }
        end
        data.coins = result.coins
        data.penLevel = result.penLevel
        self:sync(player)
        return { success = true, error = nil, coins = data.coins }
    end

    local result = BuyUpgradeLogic.tryBuy(data.coins, data.upgrades, upgradeId)
    if not result.ok then
        return { success = false, error = result.error, coins = data.coins }
    end
    data.coins = result.coins
    data.upgrades[upgradeId] = result.level
    self:sync(player)
    return { success = true, error = nil, coins = data.coins }
end

function EconomyManager:buyTreadmill(player: Player): {
    ok: boolean,
    err: string,
    coins: number,
    treadmillLevel: number,
}
    local result = self:buyUpgrade(player, "treadmill")
    local data = self._getData(player)
    local level = if data then TreadmillBuyLogic.clampLevel(data.treadmillLevel or 1) else 1
    return {
        ok = result.success == true,
        err = result.error or "",
        coins = result.coins or 0,
        treadmillLevel = level,
    }
end

function EconomyManager:buyPenSlot(player: Player): {
    ok: boolean,
    err: string,
    coins: number,
    penLevel: number,
}
    local result = self:buyUpgrade(player, "pen")
    local data = self._getData(player)
    local level = if data then math.max(0, math.floor(data.penLevel or 0)) else 0
    return {
        ok = result.success == true,
        err = result.error or "",
        coins = result.coins or 0,
        penLevel = level,
    }
end

function EconomyManager:claimTimedReward(
    player: Player,
    rewardId: string
): {
    ok: boolean,
    err: string,
    coins: number,
    coinsGranted: number,
    speedPower: number,
}
    local data = self._getData(player)
    if not data then
        return { ok = false, err = "profile", coins = 0, coinsGranted = 0, speedPower = 0 }
    end
    local claimed = data.rewardClaimed or {}
    data.rewardClaimed = claimed
    local can, err =
        RewardTrackLogic.canClaim(rewardId, data.rewardTrackStartedAt or 0, claimed, nowUnix())
    if not can then
        return {
            ok = false,
            err = err or "locked",
            coins = data.coins,
            coinsGranted = 0,
            speedPower = if self._getSpeedPower
                then self._getSpeedPower(player)
                else data.speedPower,
        }
    end
    local slot = RewardTrackLogic.getSlot(rewardId)
    if not slot then
        return { ok = false, err = "invalid", coins = data.coins, coinsGranted = 0, speedPower = 0 }
    end

    local coinsGranted = 0
    local speedPower = if self._getSpeedPower
        then self._getSpeedPower(player)
        else (data.speedPower or 0)
    if slot.rewardType == "money" then
        coinsGranted = math.max(0, slot.coins or 0)
        data.coins += coinsGranted
    elseif slot.rewardType == "speedPower" then
        local grant = math.max(0, slot.speedPower or 0)
        if self._grantSpeedPower then
            speedPower = self._grantSpeedPower(player, grant)
        else
            data.speedPower = (data.speedPower or 0) + grant
            speedPower = data.speedPower
        end
    elseif slot.rewardType == "hero" then
        local heroId = slot.heroId or ""
        local rarity = slot.heroRarity or "Mythic"
        if self._grantHero and heroId ~= "" then
            self._grantHero(player, heroId, rarity)
        end
    end

    table.insert(claimed, rewardId)
    self:sync(player)
    return {
        ok = true,
        err = "",
        coins = data.coins,
        coinsGranted = coinsGranted,
        speedPower = speedPower,
    }
end

function EconomyManager:claimOffline(player: Player): {
    ok: boolean,
    err: string,
    coins: number,
    claimed: number,
}
    local data = self._getData(player)
    if not data then
        return { ok = false, err = "profile", coins = 0, claimed = 0 }
    end
    local pending = math.max(0, data.pendingOfflineCoins or 0)
    if pending <= 0 then
        return { ok = false, err = "none", coins = data.coins, claimed = 0 }
    end
    data.coins += pending
    data.pendingOfflineCoins = 0
    data.lastSeenAt = nowUnix()
    self:sync(player)
    return { ok = true, err = "", coins = data.coins, claimed = pending }
end

function EconomyManager:_tickIncome(dt: number)
    self._incomeAcc += dt
    if self._incomeAcc < INCOME_TICK_SEC then
        return
    end
    self._incomeAcc = 0
    local nowClock = os.clock()
    local now = nowUnix()
    for _, player in Players:GetPlayers() do
        local data = self._getData(player)
        if data then
            local last = self._lastIncomeAt[player] or nowClock
            local elapsed = math.clamp(nowClock - last, 0, 5)
            self._lastIncomeAt[player] = nowClock
            local rate = EconomyPen.liveIncomePerSec(data, player.UserId)
            local gain = PenIncomeLogic.coinsForElapsed(rate, elapsed, 1)
            if gain > 0 then
                data.coins += gain
            end
            data.lastSeenAt = now
            if gain > 0 then
                self:sync(player)
            end
        end
    end
end

function EconomyManager:start()
    Zap.BuyUpgrade.SetCallback(function(player: Player, upgradeId: string)
        local result = self:buyUpgrade(player, upgradeId)
        return {
            ok = result.success == true,
            err = result.error or "",
            coins = result.coins or 0,
        }
    end)

    Zap.BuyTreadmill.SetCallback(function(player: Player, _pad: number)
        return self:buyTreadmill(player)
    end)

    Zap.BuyPenSlot.SetCallback(function(player: Player, _pad: number)
        return self:buyPenSlot(player)
    end)

    Zap.ClaimTimedReward.SetCallback(function(player: Player, rewardId: string)
        return self:claimTimedReward(player, rewardId)
    end)

    Zap.ClaimOffline.SetCallback(function(player: Player, _pad: number)
        return self:claimOffline(player)
    end)

    Zap.DebugGrantCoins.SetCallback(function(player: Player, payload: { amount: number })
        if not RunService:IsStudio() then
            return
        end
        local data = self._getData(player)
        if not data then
            return
        end
        local amount = payload.amount
        if typeof(amount) ~= "number" or amount <= 0 or amount ~= amount then
            return
        end
        data.coins += amount
        self:sync(player)
    end)

    Zap.CompleteTutorial.SetCallback(function(player: Player, _payload)
        local data = self._getData(player)
        if not data then
            return
        end
        if data.tutorialCompleted == true then
            return
        end
        data.tutorialCompleted = true
        self:sync(player)
    end)

    MarketplaceService.ProcessReceipt = function(receipt)
        local purchaseId = tostring(receipt.PurchaseId)
        if self._processedReceipts[purchaseId] then
            return Enum.ProductPurchaseDecision.PurchaseGranted
        end
        local player = Players:GetPlayerByUserId(receipt.PlayerId)
        if not player then
            return Enum.ProductPurchaseDecision.NotProcessedYet
        end
        if EconomyReceipts.processProduct(self:_receiptHost(), player, receipt.ProductId) then
            self._processedReceipts[purchaseId] = true
            Zap.Notify.Fire(player, {
                kind = "robux_purchase",
                payload = tostring(receipt.ProductId),
            })
            return Enum.ProductPurchaseDecision.PurchaseGranted
        end
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    self._trove:Connect(
        MarketplaceService.PromptGamePassPurchaseFinished,
        function(player: Player, passId: number, purchased: boolean)
            if EconomyReceipts.onGamePass(self:_receiptHost(), player, passId, purchased) then
                Zap.Notify.Fire(player, {
                    kind = "robux_purchase",
                    payload = tostring(passId),
                })
            end
        end
    )

    self._trove:Connect(RunService.Heartbeat, function(dt)
        self:_tickIncome(dt)
    end)

    self._trove:Connect(Players.PlayerRemoving, function(player)
        local data = self._getData(player)
        if data then
            data.lastSeenAt = nowUnix()
        end
        self._lastIncomeAt[player] = nil
    end)
end

function EconomyManager:destroy()
    self._trove:Destroy()
end

return EconomyManager
