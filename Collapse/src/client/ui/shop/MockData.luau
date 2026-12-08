--!strict
-- Mock offers — данные + ассеты из StarterGui-основы.
-- Money×2 / Grow×2 shop prices (sale window from ProductIds).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local assets = require(script.Parent.assets)
local tokens = require(script.Parent.tokens)
local types = require(script.Parent.types)

local ProductIds = require(ReplicatedStorage.shared.data.ProductIds)
local TreadmillDatabase = require(ReplicatedStorage.shared.data.TreadmillDatabase)

export type BoostsOpts = {
    saleActive: boolean?,
    ownsMoneyX2: boolean?,
    ownsGrowX2: boolean?,
}

local MockData = {}

function MockData.packs(): { types.PackOffer }
    return {
        {
            id = "royal",
            title = "Royal Pack",
            subtitle = "PREMIUM!",
            badge = "NEW!",
            drops = {
                {
                    id = "r1",
                    name = "A",
                    valueText = "$1.2K/Card",
                    chanceText = "48.5%",
                    rarity = "common",
                },
                {
                    id = "r2",
                    name = "B",
                    valueText = "$4K/Card",
                    chanceText = "30%",
                    rarity = "common",
                },
                {
                    id = "r3",
                    name = "C",
                    valueText = "$12K/Card",
                    chanceText = "15%",
                    rarity = "rare",
                },
                {
                    id = "r4",
                    name = "D",
                    valueText = "$80K/Card",
                    chanceText = "5%",
                    rarity = "legendary",
                },
                {
                    id = "r5",
                    name = "E",
                    valueText = "$1M/Card",
                    chanceText = "1.5%",
                    rarity = "limited",
                },
            },
            buys = {
                { productId = "royal_1", price = 79, label = "1 Pack" },
                { productId = "royal_3", price = 199, label = "3 Pack" },
                {
                    productId = "royal_10",
                    price = 599,
                    originalPrice = 999,
                    label = "10 Pack",
                },
            },
        },
    }
end

function MockData.boosts(opts: BoostsOpts?): { types.BoostOffer }
    local saleActive = if opts and opts.saleActive ~= nil then opts.saleActive == true else true
    local ownsX2 = opts ~= nil and opts.ownsMoneyX2 == true
    local ownsX4 = opts ~= nil and opts.ownsGrowX2 == true

    local salePrice = ProductIds.BoostOfferRobux
    local fullPrice = ProductIds.BoostOfferRobuxWas
    local price = if saleActive then salePrice else fullPrice
    local originalPrice = if saleActive then fullPrice else nil

    return {
        {
            id = "money_x2",
            title = "x2 Money",
            description = "Get x2 Money",
            image = assets.luckYellowBg,
            iconImage = assets.moneyX2Icon,
            buyVariant = "yellow",
            owned = ownsX2,
            offer = {
                productId = "money_x2",
                price = price,
                originalPrice = originalPrice,
            },
        },
        {
            id = "grow_x2",
            title = "x2 Growth",
            description = "Eggs Grow x2 faster!",
            image = assets.luckPinkBg,
            iconImage = assets.growthX2Icon,
            buyVariant = "pink",
            owned = ownsX4,
            offer = {
                productId = "grow_x2",
                price = price,
                originalPrice = originalPrice,
            },
        },
    }
end

function MockData.cash(): { types.CashOffer }
    return {
        {
            id = "cash_small",
            title = "Small Pack",
            valueText = "+$250,000",
            image = assets.moneyBg,
            iconImage = assets.moneyIcon,
            offer = { productId = "cash_small", price = 9 },
        },
        {
            id = "cash_medium",
            title = "Medium Pack",
            valueText = "+$2,000,000",
            image = assets.moneyBg,
            iconImage = assets.moneyIcon,
            offer = { productId = "cash_medium", price = 24 },
        },
        {
            id = "cash_big",
            title = "Big Pack",
            valueText = "+$25,000,000",
            image = assets.moneyBg,
            iconImage = assets.moneyIcon,
            offer = { productId = "cash_big", price = 79 },
        },
    }
end

function MockData.gamepasses(): { types.GamepassOffer }
    return {
        {
            id = "vip",
            title = "V.I.P",
            accent = Color3.fromRGB(255, 170, 40),
            badge = "BEST SELLER!",
            perks = {
                { text = "X1.25 Cash Boost" },
                { text = "X1.5 Offline" },
                { text = "VIP Name Tag" },
            },
            offer = { productId = "gp_vip", price = 199 },
        },
    }
end

--- Wide Speed passes (Double + Upgrade Treadmill).
export type SpeedDoublesOpts = {
    treadmillLevel: number?,
}

function MockData.speedDoubles(opts: SpeedDoublesOpts?): { types.SpeedDoubleOffer }
    local maxLevel = TreadmillDatabase.tierCount()
    local level =
        math.clamp(if opts and opts.treadmillLevel then opts.treadmillLevel else 1, 1, maxLevel)
    local nextLevel = math.min(level + 1, maxLevel)
    local nextTier = TreadmillDatabase.getByLevel(nextLevel)
    local skipPrice = if nextTier and nextTier.robuxSkip > 0 then nextTier.robuxSkip else 9

    return {
        {
            id = "speed_double",
            titleLead = "DOUBLE",
            titleRest = " Your SPEED",
            fromText = "x1",
            toText = "x2",
            image = assets.speedDoubleBg,
            iconImage = assets.speedDoubleIcon,
            buyVariant = "special",
            offer = {
                productId = "speed_double",
                price = ProductIds.SpeedDoubleRobuxPrice,
            },
        },
        {
            id = "speed_upgrade_treadmill",
            titleLead = "UPGRADE",
            titleRest = " TREADMILL!",
            titleLeadGradient = tokens.speedRainbow,
            fromText = tostring(level),
            toText = tostring(nextLevel),
            toTextGradient = tokens.speedRainbow,
            image = assets.speedUpgradeBg,
            iconImage = assets.speedUpgradeIcon,
            buyVariant = "special",
            offer = { productId = "speed_upgrade_treadmill", price = skipPrice },
        },
    }
end

--- Cash-like Speed packs (5): pyramid 3+2, yellow buy, sneaker icon.
function MockData.speedPacks(): { types.CashOffer }
    local bg = assets.speedPackBg
    local icon = assets.speedPackIcon
    local speedLabel = {
        valueGradient = tokens.hudSpeedGradient,
        valueStrokeColor = tokens.hudSpeedStroke,
    }
    return {
        {
            id = "speed_pack_1",
            title = "Speed Pack",
            valueText = "+500",
            image = bg,
            iconImage = icon,
            buyVariant = "yellow",
            valueGradient = speedLabel.valueGradient,
            valueStrokeColor = speedLabel.valueStrokeColor,
            offer = { productId = "speed_pack_1", price = 9 },
        },
        {
            id = "speed_pack_2",
            title = "Speed Pack",
            valueText = "+2K",
            image = bg,
            iconImage = icon,
            buyVariant = "yellow",
            valueGradient = speedLabel.valueGradient,
            valueStrokeColor = speedLabel.valueStrokeColor,
            offer = { productId = "speed_pack_2", price = 24 },
        },
        {
            id = "speed_pack_3",
            title = "Speed Pack",
            valueText = "+10K",
            image = bg,
            iconImage = icon,
            buyVariant = "yellow",
            valueGradient = speedLabel.valueGradient,
            valueStrokeColor = speedLabel.valueStrokeColor,
            offer = { productId = "speed_pack_3", price = 79 },
        },
        {
            id = "speed_pack_4",
            title = "Speed Pack",
            valueText = "+40K",
            image = bg,
            iconImage = icon,
            buyVariant = "yellow",
            valueGradient = speedLabel.valueGradient,
            valueStrokeColor = speedLabel.valueStrokeColor,
            offer = { productId = "speed_pack_4", price = 199 },
        },
        {
            id = "speed_pack_5",
            title = "Speed Pack",
            valueText = "+120K",
            image = bg,
            iconImage = icon,
            buyVariant = "yellow",
            valueGradient = speedLabel.valueGradient,
            valueStrokeColor = speedLabel.valueStrokeColor,
            offer = { productId = "speed_pack_5", price = 399 },
        },
    }
end

return MockData
