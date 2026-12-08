--!strict
-- How the Robux catalogue and rewards LOOK. What is sold, names, descriptions, prices,
-- badges, enabled / configured flags all come from the store (`state.shopCatalog`, coder:
-- shared/config/Monetization). This table only adds the painted icon, the big outlined
-- overlay text and the card colour per item key, plus the reward -> tile converter used by
-- Daily, Rewards and the "YOU GOT" popup.
local Data = require(script.Parent.Data)
local Util = require(script.Parent.Util)

local Catalog = {}

export type Look = { icon: string, big: string?, color: string, short: string? }

Catalog.Tabs = {
    { id = "Featured", label = "FEATURED", icon = "icon_shop" },
    { id = "Passes", label = "PASSES", icon = "icon_rewards" },
    { id = "Cash", label = "CASH", icon = "icon_cash" },
    { id = "Boosts", label = "BOOSTS", icon = "icon_x2cash" },
    { id = "Cosmetics", label = "STYLE", icon = "icon_weekly" },
}

Catalog.CosmeticCats = {
    { id = "Trail", label = "TRAILS" },
    { id = "CrashFx", label = "CRASH FX" },
    { id = "Skin", label = "SKINS" },
    { id = "GateFx", label = "GATE FX" },
}

local LOOK: { [string]: Look } = {
    Pass2xCash = { icon = "icon_x2cash", color = "green", short = "Double cash forever" },
    PassVIP = {
        icon = "icon_rewards",
        big = "VIP",
        color = "gold",
        short = "+15% cash, gold tag, free Open Now",
    },
    PassFastUnpack = {
        icon = "icon_cases",
        big = "x3",
        color = "blue",
        short = "Case timers 3x shorter",
    },
    PassGarageWing = {
        icon = "icon_garage",
        big = "+2",
        color = "purple",
        short = "Garage slots 13 and 14",
    },
    PassAutoCollect = {
        icon = "icon_cash",
        big = "AUTO",
        color = "green",
        short = "Cash register collects itself",
    },
    PassDoubleOffline = {
        icon = "icon_daily",
        big = "x2",
        color = "blue",
        short = "Offline cash 50%, up to 12 h",
    },
    GoldenTrophy1 = { icon = "icon_cases", big = "x1", color = "gold" },
    GoldenTrophy3 = { icon = "icon_cases", big = "x3", color = "gold" },
    GoldenTrophy10 = { icon = "icon_cases", big = "x10", color = "gold" },
    CashPackS = { icon = "icon_cash", color = "green" },
    CashPackM = { icon = "icon_cash", color = "green" },
    CashPackL = { icon = "icon_cash", color = "gold" },
    CashPackXL = { icon = "icon_cash", color = "gold" },
    StarterPack = { icon = "icon_cases", color = "green" },
    ProPack = { icon = "icon_cases", color = "purple" },
    Boost2xCash15 = {
        icon = "icon_x2cash",
        big = "15m",
        color = "green",
        short = "15 minutes, time stacks",
    },
    Boost2xCash60 = {
        icon = "icon_x2cash",
        big = "60m",
        color = "green",
        short = "60 minutes, time stacks",
    },
    ServerCash15 = {
        icon = "icon_x2cash",
        big = "ALL",
        color = "gold",
        short = "Everyone on the server, 15 min",
    },
    BundleStarterStyle = { icon = "icon_weekly", color = "blue" },
    BundleLegendStyle = { icon = "icon_weekly", color = "gold" },
}
local CAT_LOOK: { [string]: Look } = {
    Trail = { icon = "icon_depth", color = "blue" },
    CrashFx = { icon = "icon_bone", color = "purple" },
    Skin = { icon = "icon_rebirth", color = "gold" },
    GateFx = { icon = "icon_index", color = "red" },
}

function Catalog.look(item: any): Look
    return LOOK[item.key]
        or (item.category and CAT_LOOK[item.category])
        or { icon = "icon_shop", color = "blue" }
end

-- key -> catalogue item (store), and the enabled items of a tab in config order.
function Catalog.index(catalog: { any }?): { [string]: any }
    local out = {}
    for _, it in catalog or {} do
        out[it.key] = it
    end
    return out
end

function Catalog.tab(catalog: { any }?, tab: string, category: string?): { any }
    local out = {}
    for _, it in catalog or {} do
        if it.enabled and it.tab == tab and (category == nil or it.category == category) then
            table.insert(out, it)
        end
    end
    return out
end

-- Reward tile look for a list of RewardView (Daily day, gift, group, grant popup).
export type Tile = { icon: string, text: string, amount: string?, big: boolean? }
local function cosmeticName(id: string?, byKey: { [string]: any }?): string
    local it = id and byKey and byKey[id]
    return string.upper(if it then it.name else (id or "STYLE"))
end
function Catalog.rewardText(r: any, byKey: { [string]: any }?): string
    local k = r.kind
    if k == "Cash" then
        return "$" .. Data.short(r.amount or 0)
    elseif k == "X2Cash" then
        return "x2 CASH " .. tostring(r.minutes or 0) .. "m"
    elseif k == "ServerX2Cash" then
        return "SERVER x2 " .. tostring(r.minutes or 0) .. "m"
    elseif k == "OwnCase" then
        return "FREE CASE"
    elseif k == "OpenNow" then
        return "OPEN NOW " .. tostring(r.minutes or 0) .. "m"
    elseif k == "GoldenTrophy" then
        return if (r.amount or 1) > 1
            then "GOLDEN TROPHY x" .. tostring(r.amount)
            else "GOLDEN TROPHY"
    elseif k == "Cosmetic" then
        return cosmeticName(r.id, byKey)
    end
    return string.upper(tostring(k))
end
local ICON = {
    Cash = "icon_cash",
    X2Cash = "icon_x2cash",
    ServerX2Cash = "icon_x2cash",
    OwnCase = "icon_cases",
    OpenNow = "icon_daily",
    GoldenTrophy = "icon_cases",
    Cosmetic = "icon_depth",
}
function Catalog.tile(rewards: { any }?, byKey: { [string]: any }?): Tile
    local list = rewards or {}
    local amount: string? = nil
    local others = {}
    local icon: string? = nil
    local big = false
    for _, r in list do
        if r.kind == "Cash" and amount == nil then
            amount = "$" .. Data.short(r.amount or 0)
        else
            table.insert(others, Catalog.rewardText(r, byKey))
            icon = icon or ICON[r.kind]
            big = big or r.kind == "GoldenTrophy" or r.kind == "OwnCase"
        end
    end
    return {
        icon = icon or "icon_cash",
        text = if #others > 0 then table.concat(others, " + ") else "CASH",
        amount = amount,
        big = big,
    }
end

function Catalog.money(n: number): string
    return "$" .. Util.commas(n)
end

return Catalog
