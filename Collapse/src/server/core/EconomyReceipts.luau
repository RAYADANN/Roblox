--!strict
-- Robux / GamePass grants for EconomyManager (keeps manager under size limit).

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local OfflineEarningsLogic = require(ReplicatedStorage.shared.util.OfflineEarningsLogic)
local PenUpgradeLogic = require(ReplicatedStorage.shared.util.PenUpgradeLogic)
local PlayerDataMod = require(ReplicatedStorage.shared.types.PlayerData)
local ProductIds = require(ReplicatedStorage.shared.data.ProductIds)
local RewardTrackDatabase = require(ReplicatedStorage.shared.data.RewardTrackDatabase)
local ShopProductLogic = require(ReplicatedStorage.shared.data.ShopProductLogic)
local TreadmillBuyLogic = require(ReplicatedStorage.shared.util.TreadmillBuyLogic)
local TreadmillDatabase = require(ReplicatedStorage.shared.data.TreadmillDatabase)
local UpgradeLogic = require(ReplicatedStorage.shared.util.UpgradeLogic)

type PlayerData = PlayerDataMod.PlayerData

export type Host = {
    getData: (Player) -> PlayerData?,
    sync: (Player) -> (),
    onSkipEggGrow: ((Player) -> boolean)?,
    grantSpeedPower: ((Player, number) -> number)?,
    grantHero: ((Player, string, string) -> boolean)?,
    softLaunchPen: boolean,
    nowUnix: () -> number,
}

local EconomyReceipts = {}

function EconomyReceipts.syncGamePasses(player: Player, data: PlayerData)
    local checks = {
        { id = ProductIds.MoneyX2, field = "ownsMoneyX2" },
        { id = ProductIds.GrowX2, field = "ownsGrowX2" },
        { id = ProductIds.SpeedDouble, field = "ownsSpeedDouble" },
    }
    for _, row in checks do
        local passId = row.id
        if typeof(passId) == "number" and passId > 0 then
            local ok, owns = pcall(function()
                return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
            end)
            if ok and owns == true then
                (data :: any)[row.field] = true
            end
        end
    end
end

function EconomyReceipts.grantRobuxUpgrade(host: Host, player: Player, upgradeId: string): boolean
    local data = host.getData(player)
    if not data then
        return false
    end
    if upgradeId == "treadmill" then
        local owned = TreadmillBuyLogic.clampLevel(data.treadmillLevel or 1)
        if owned >= TreadmillDatabase.tierCount() then
            return false
        end
        data.treadmillLevel = owned + 1
        host.sync(player)
        return true
    end
    if upgradeId == "pen" then
        local result = PenUpgradeLogic.tryBuy(data.penLevel or 0, math.huge, host.softLaunchPen)
        if not result.ok then
            return false
        end
        data.penLevel = result.penLevel
        host.sync(player)
        return true
    end
    local level = math.max(0, math.floor(tonumber(data.upgrades[upgradeId]) or 0))
    if UpgradeLogic.isMaxLevel(upgradeId, level) then
        return false
    end
    data.upgrades[upgradeId] = level + 1
    host.sync(player)
    return true
end

function EconomyReceipts.grantAllRewards(host: Host, player: Player): boolean
    local data = host.getData(player)
    if not data then
        return false
    end
    local claimedSet: { [string]: boolean } = {}
    local claimed = data.rewardClaimed or {}
    data.rewardClaimed = claimed
    for _, id in claimed do
        claimedSet[id] = true
    end
    local maxMin = RewardTrackDatabase.maxOffsetMin()
    data.rewardTrackStartedAt = host.nowUnix() - maxMin * 60
    for _, slot in RewardTrackDatabase.slots() do
        if not claimedSet[slot.id] then
            if slot.rewardType == "money" then
                data.coins += math.max(0, slot.coins or 0)
            elseif slot.rewardType == "speedPower" then
                local grant = math.max(0, slot.speedPower or 0)
                if host.grantSpeedPower then
                    host.grantSpeedPower(player, grant)
                else
                    data.speedPower = (data.speedPower or 0) + grant
                end
            elseif slot.rewardType == "hero" then
                local heroId = slot.heroId or ""
                local rarity = slot.heroRarity or "Mythic"
                if host.grantHero and heroId ~= "" then
                    host.grantHero(player, heroId, rarity)
                end
            end
            table.insert(claimed, slot.id)
            claimedSet[slot.id] = true
        end
    end
    host.sync(player)
    return true
end

function EconomyReceipts.processProduct(host: Host, player: Player, productId: number): boolean
    local data = host.getData(player)
    if not data then
        return false
    end

    if productId == ProductIds.SkipEggGrow then
        return host.onSkipEggGrow ~= nil and host.onSkipEggGrow(player) == true
    end

    if productId == ProductIds.OfflineDouble then
        local pending = math.max(0, data.pendingOfflineCoins or 0)
        if pending <= 0 then
            return false
        end
        local doubled = OfflineEarningsLogic.doubleAmount(pending)
        data.coins += doubled
        data.pendingOfflineCoins = 0
        data.lastSeenAt = host.nowUnix()
        host.sync(player)
        return true
    end

    if productId == ProductIds.SkipAllRewards then
        return EconomyReceipts.grantAllRewards(host, player)
    end

    if productId == ProductIds.SpeedDouble then
        data.ownsSpeedDouble = true
        host.sync(player)
        return true
    end

    local skipTo = ProductIds.treadmillSkipTargetLevel(productId)
    if skipTo ~= nil then
        local owned = math.max(1, math.floor(data.treadmillLevel or 1))
        if owned + 1 ~= skipTo then
            return false
        end
        return EconomyReceipts.grantRobuxUpgrade(host, player, "treadmill")
    end

    local coins = ShopProductLogic.coinPackGrant(productId)
    if coins ~= nil then
        data.coins += coins
        host.sync(player)
        return true
    end

    local speed = ShopProductLogic.speedPackGrant(productId)
    if speed ~= nil then
        if host.grantSpeedPower then
            host.grantSpeedPower(player, speed)
        else
            data.speedPower = (data.speedPower or 0) + speed
        end
        host.sync(player)
        return true
    end

    local upgradeId = UpgradeLogic.idFromProductId(productId)
    if upgradeId then
        return EconomyReceipts.grantRobuxUpgrade(host, player, upgradeId)
    end

    return false
end

function EconomyReceipts.onGamePass(
    host: Host,
    player: Player,
    passId: number,
    purchased: boolean
): boolean
    if not purchased then
        return false
    end
    local data = host.getData(player)
    if not data then
        return false
    end
    if passId == ProductIds.MoneyX2 then
        data.ownsMoneyX2 = true
    elseif passId == ProductIds.GrowX2 then
        data.ownsGrowX2 = true
    elseif passId == ProductIds.SpeedDouble then
        data.ownsSpeedDouble = true
    else
        return false
    end
    host.sync(player)
    return true
end

return EconomyReceipts
