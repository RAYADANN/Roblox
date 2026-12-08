--!strict
-- Collapse Creator Hub ids. GamePasses ≠ DevProducts. Display prices must match Hub.

local ProductIds = {
    -- GamePasses
    VIP = 0, -- 199 R$ — not created yet
    MoneyX2 = 2019038315, -- Money ×2 — sale 10 / was 49
    GrowX2 = 2018492333, -- Egg Grow ×2 — sale 10 / was 49
    SpeedDouble = 2019890331, -- 2× treadmill +N/step — 3 R$

    -- DevProducts: cash
    CoinPackSmall = 3717216158, -- 9 R$ → +250_000
    CoinPackMedium = 3717216236, -- 24 R$ → +2_000_000
    CoinPackBig = 3717216279, -- 79 R$ → +25_000_000

    -- DevProducts: utility
    SkipEggGrow = 3717216344, -- 25 R$
    OfflineDouble = 3717216419, -- 49 R$
    SkipAllRewards = 3717216484, -- 119 R$

    -- DevProducts: Speed Power packs
    SpeedPack1 = 3717216518, -- 9 R$ → +500
    SpeedPack2 = 3717216556, -- 24 R$ → +2_000
    SpeedPack3 = 3717216589, -- 79 R$ → +10_000
    SpeedPack4 = 3717216611, -- 199 R$ → +40_000
    SpeedPack5 = 3717216630, -- 399 R$ → +120_000

    -- DevProducts: treadmill +1 skip (buy level N from N-1)
    TreadmillSkip2 = 3717216743, -- 9 R$
    TreadmillSkip3 = 3717216771, -- 19 R$
    TreadmillSkip4 = 3717216799, -- 39 R$
    TreadmillSkip5 = 3717216834, -- 79 R$
    TreadmillSkip6 = 3717216879, -- 149 R$
    TreadmillSkip7 = 3717216909, -- 249 R$
    TreadmillSkip8 = 3717216940, -- 399 R$
    TreadmillSkip9 = 3717216973, -- 799 R$
    TreadmillSkip10 = 3717217023, -- 1299 R$
    TreadmillSkip11 = 3717217050, -- 1999 R$
    TreadmillSkip12 = 3717217284, -- 1999 R$
    TreadmillSkip13 = 3717217319, -- 1999 R$
    TreadmillSkip14 = 3717217354, -- 1999 R$
    TreadmillSkip15 = 3717217383, -- 1999 R$
}

--- Display prices (must match Creator Hub).
ProductIds.SkipEggGrowRobuxPrice = 25
ProductIds.BoostOfferRobux = 10
ProductIds.BoostOfferRobuxWas = 49
ProductIds.OfflineDoubleRobuxPrice = 49
ProductIds.SkipAllRewardsRobuxPrice = 119
ProductIds.VipRobuxPrice = 199
ProductIds.SpeedDoubleRobuxPrice = 3

ProductIds.CoinPackSmallCoins = 250_000
ProductIds.CoinPackMediumCoins = 2_000_000
ProductIds.CoinPackBigCoins = 25_000_000

ProductIds.SpeedPack1Power = 500
ProductIds.SpeedPack2Power = 2_000
ProductIds.SpeedPack3Power = 10_000
ProductIds.SpeedPack4Power = 40_000
ProductIds.SpeedPack5Power = 120_000

function ProductIds.treadmillSkipProductId(nextLevel: number): number?
    local key = `TreadmillSkip{math.floor(nextLevel)}`
    local id = (ProductIds :: any)[key]
    if typeof(id) == "number" and id > 0 then
        return id
    end
    return nil
end

function ProductIds.treadmillSkipTargetLevel(productId: number): number?
    for level = 2, 15 do
        local id = (ProductIds :: any)[`TreadmillSkip{level}`]
        if typeof(id) == "number" and id > 0 and id == productId then
            return level
        end
    end
    return nil
end

return ProductIds
