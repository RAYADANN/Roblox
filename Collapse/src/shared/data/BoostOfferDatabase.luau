--!strict
-- Right-rail Robux boost offers (HUD carousel).
-- Soft launch: X2 Speed (GamePass, 3 R$) with sneaker icon.

local ProductIds
if script and script.Parent then
    ProductIds = require(script.Parent.ProductIds)
else
    ProductIds = require("./ProductIds")
end

export type BoostOfferId = "speed_double"

export type BoostOffer = {
    id: BoostOfferId,
    --- Workspace.Base child with authored BillboardGui (optional).
    worldModelName: string,
    title: string,
    --- HUD / billboard icon.
    image: string,
    --- Shown Robux (sale price when saleEligible).
    robux: number,
    --- Strikethrough “was” price (same as robux = no sale UI).
    robuxWas: number,
    productKey: string,
    productId: number,
    --- Profile ownership field.
    ownedField: string,
    --- When false, never show 24h sale timer / strikethrough.
    saleEligible: boolean?,
}

--[[
  Soft-launch carousel: treadmill X2 Speed GamePass.
  Sneaker = same asset as HUD Speed Power / treadmill billboard.
]]
local OFFERS: { BoostOffer } = {
    {
        id = "speed_double",
        worldModelName = "SpeedDouble",
        title = "X2 Speed",
        image = "rbxthumb://type=Asset&id=103341027899076&w=420&h=420",
        robux = 3,
        robuxWas = 3,
        productKey = "SpeedDouble",
        productId = 0,
        ownedField = "ownsSpeedDouble",
        saleEligible = false,
    },
}

local byId: { [string]: BoostOffer } = {}
local byProduct: { [number]: BoostOffer } = {}

local function refreshIndexes()
    table.clear(byId)
    table.clear(byProduct)
    for _, offer in OFFERS do
        byId[offer.id] = offer
        local id = offer.productId
        if typeof(id) == "number" and id > 0 then
            byProduct[id] = offer
        end
    end
end

refreshIndexes()

local BoostOfferDatabase = {}

function BoostOfferDatabase.all(): { BoostOffer }
    return OFFERS
end

function BoostOfferDatabase.get(offerId: string): BoostOffer?
    return byId[offerId]
end

function BoostOfferDatabase.getByProductId(productId: number): BoostOffer?
    return byProduct[productId]
end

function BoostOfferDatabase.applyProductIds()
    for _, offer in OFFERS do
        if offer.id == "speed_double" then
            local id = ProductIds.SpeedDouble
            if typeof(id) == "number" then
                offer.productId = id
            end
        end
    end
    refreshIndexes()
end

BoostOfferDatabase.applyProductIds()

return BoostOfferDatabase
