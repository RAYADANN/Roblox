--!strict
-- Prompt Roblox Marketplace purchases from shop string ids.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BoostOfferDatabase = require(ReplicatedStorage.shared.data.BoostOfferDatabase)
local ProductIds = require(ReplicatedStorage.shared.data.ProductIds)
local ShopProductLogic = require(ReplicatedStorage.shared.data.ShopProductLogic)
local TreadmillDatabase = require(ReplicatedStorage.shared.data.TreadmillDatabase)

local ShopPrompt = {}

local function player(): Player
    return Players.LocalPlayer
end

function ShopPrompt.gamePass(passId: number)
    if passId <= 0 then
        warn("[ShopPrompt] GamePass id missing")
        return
    end
    MarketplaceService:PromptGamePassPurchase(player(), passId)
end

function ShopPrompt.product(productId: number)
    if productId <= 0 then
        warn("[ShopPrompt] DevProduct id missing — create in Creator Hub")
        return
    end
    MarketplaceService:PromptProductPurchase(player(), productId)
end

function ShopPrompt.boost(offerId: string)
    local offer = BoostOfferDatabase.get(offerId)
    if not offer then
        return
    end
    local id = offer.productId
    if typeof(id) == "number" and id > 0 then
        -- GamePasses: Speed×2, Money×2, Grow×2.
        if offerId == "speed_double" or offerId == "money_x2" or offerId == "grow_x2" then
            ShopPrompt.gamePass(id)
            return
        end
        ShopPrompt.product(id)
        return
    end
    if offerId == "speed_double" then
        ShopPrompt.speedDouble()
    elseif offerId == "money_x2" then
        ShopPrompt.gamePass(ProductIds.MoneyX2)
    elseif offerId == "grow_x2" then
        ShopPrompt.gamePass(ProductIds.GrowX2)
    end
end

function ShopPrompt.cash(shopId: string)
    local id = ShopProductLogic.coinPackProductId(shopId)
    if id then
        ShopPrompt.product(id)
    end
end

function ShopPrompt.speedPack(shopId: string)
    local id = ShopProductLogic.speedPackProductId(shopId)
    if id then
        ShopPrompt.product(id)
    else
        warn(`[ShopPrompt] Speed pack {shopId} product id is 0 — set ProductIds`)
    end
end

function ShopPrompt.speedDouble()
    local id = ProductIds.SpeedDouble
    if typeof(id) == "number" and id > 0 then
        ShopPrompt.gamePass(id)
    else
        warn("[ShopPrompt] SpeedDouble GamePass id is 0 — set ProductIds.SpeedDouble")
    end
end

function ShopPrompt.treadmillSkip(treadmillLevel: number)
    local nextLevel = math.min(treadmillLevel + 1, TreadmillDatabase.tierCount())
    local id = ProductIds.treadmillSkipProductId(nextLevel)
    if id then
        ShopPrompt.product(id)
        return
    end
    warn(`[ShopPrompt] TreadmillSkip{nextLevel} id is 0 — create in Creator Hub`)
end

function ShopPrompt.skipAllRewards()
    ShopPrompt.product(ProductIds.SkipAllRewards)
end

function ShopPrompt.offlineDouble()
    ShopPrompt.product(ProductIds.OfflineDouble)
end

return ShopPrompt
