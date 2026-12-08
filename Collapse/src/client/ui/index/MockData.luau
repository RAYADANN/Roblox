--!strict
-- Index catalog: zone tabs + BrainrotDatabase roster.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local IndexLogic = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("util").IndexLogic)
local assets = require(script.Parent.assets)
local types = require(script.Parent.types)

local MockData = {}

function MockData.zoneOrder(): { types.IndexZoneId }
    return IndexLogic.zoneOrder() :: { types.IndexZoneId }
end

function MockData.tabs(): { types.IndexTab }
    local tabs: { types.IndexTab } = {}
    for _, tab in IndexLogic.zoneTabs() do
        table.insert(tabs, {
            id = tab.id :: types.IndexZoneId,
            label = tab.label,
        })
    end
    return tabs
end

function MockData.tabImage(zoneId: types.IndexZoneId): string
    if zoneId == "frost" then
        return assets.tabFrost
    elseif zoneId == "canyon" then
        return assets.tabCanyon
    elseif zoneId == "inferno" then
        return assets.tabInferno
    elseif zoneId == "void" then
        return assets.tabVoid
    end
    return assets.tabForest
end

function MockData.cardImage(rarity: types.IndexRarity?): string
    if rarity == "Uncommon" then
        return assets.cardUncommon
    elseif rarity == "Rare" then
        return assets.cardRare
    elseif rarity == "Epic" then
        return assets.cardEpic
    elseif rarity == "Legendary" then
        return assets.cardLegendary
    elseif rarity == "Mythic" then
        return assets.cardMythic
    elseif rarity == "Celestial" then
        return assets.cardCelestial
    elseif rarity == "Secret" then
        return assets.cardSecret
    elseif rarity == "Prismatic" then
        return assets.cardPrismatic
    end
    return assets.cardCommon
end

export type ItemsOpts = {
    foundKeys: { string }?,
    unlockAll: boolean?,
}

function MockData.items(opts: ItemsOpts?): { types.IndexItem }
    local foundKeys = if opts then opts.foundKeys else nil
    local unlockAll = if opts then opts.unlockAll == true else false
    local entries = IndexLogic.buildEntries(if unlockAll then nil else foundKeys)
    if unlockAll then
        local allKeys: { string } = {}
        for _, e in entries do
            table.insert(allKeys, e.id)
        end
        entries = IndexLogic.buildEntries(allKeys)
    end

    local list: { types.IndexItem } = {}
    for _, e in entries do
        table.insert(list, {
            id = e.id,
            name = e.name,
            valueText = "",
            zoneText = e.zoneText,
            rareText = e.rareText,
            zoneId = e.zoneId :: types.IndexZoneId,
            unlocked = e.unlocked,
            heroId = e.heroId,
            rarity = e.rarity :: types.IndexRarity,
            image = MockData.cardImage(e.rarity :: types.IndexRarity),
        })
    end
    return list
end

return MockData
