--!strict
-- Map shop string ids → Creator Hub product ids / grants.

local ProductIds
if script and script.Parent then
    ProductIds = require(script.Parent.ProductIds)
else
    ProductIds = require("./ProductIds")
end

local ShopProductLogic = {}

function ShopProductLogic.coinPackProductId(shopId: string): number?
    if shopId == "cash_small" then
        return ProductIds.CoinPackSmall
    elseif shopId == "cash_medium" then
        return ProductIds.CoinPackMedium
    elseif shopId == "cash_big" then
        return ProductIds.CoinPackBig
    end
    return nil
end

function ShopProductLogic.coinPackGrant(productId: number): number?
    if productId == ProductIds.CoinPackSmall then
        return ProductIds.CoinPackSmallCoins
    elseif productId == ProductIds.CoinPackMedium then
        return ProductIds.CoinPackMediumCoins
    elseif productId == ProductIds.CoinPackBig then
        return ProductIds.CoinPackBigCoins
    end
    return nil
end

function ShopProductLogic.speedPackProductId(shopId: string): number?
    local map = {
        speed_pack_1 = ProductIds.SpeedPack1,
        speed_pack_2 = ProductIds.SpeedPack2,
        speed_pack_3 = ProductIds.SpeedPack3,
        speed_pack_4 = ProductIds.SpeedPack4,
        speed_pack_5 = ProductIds.SpeedPack5,
    }
    local id = map[shopId]
    if typeof(id) == "number" and id > 0 then
        return id
    end
    return nil
end

function ShopProductLogic.speedPackGrant(productId: number): number?
    if productId == ProductIds.SpeedPack1 then
        return ProductIds.SpeedPack1Power
    elseif productId == ProductIds.SpeedPack2 then
        return ProductIds.SpeedPack2Power
    elseif productId == ProductIds.SpeedPack3 then
        return ProductIds.SpeedPack3Power
    elseif productId == ProductIds.SpeedPack4 then
        return ProductIds.SpeedPack4Power
    elseif productId == ProductIds.SpeedPack5 then
        return ProductIds.SpeedPack5Power
    end
    return nil
end

return ShopProductLogic
