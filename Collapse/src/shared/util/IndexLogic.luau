--!strict
-- Collapse Index: 8 heroes per zone. Tabs = zones; card chrome = rarity.

local BrainrotDatabase
local ZoneConfig
if script and script.Parent then
    BrainrotDatabase = require(script.Parent.Parent.data.BrainrotDatabase)
    ZoneConfig = require(script.Parent.Parent.data.ZoneConfig)
else
    BrainrotDatabase = require("../data/BrainrotDatabase")
    ZoneConfig = require("../data/ZoneConfig")
end

export type IndexZoneId = "forest" | "frost" | "canyon" | "inferno" | "void"

export type IndexRarity =
    "Common"
    | "Uncommon"
    | "Rare"
    | "Epic"
    | "Legendary"
    | "Mythic"
    | "Celestial"
    | "Secret"
    | "Prismatic"

export type IndexEntry = {
    id: string,
    heroId: string,
    name: string,
    rarity: IndexRarity,
    rareText: string,
    zoneId: IndexZoneId,
    zoneIndex: number,
    zoneText: string,
    unlocked: boolean,
}

export type IndexZoneTab = {
    id: IndexZoneId,
    label: string,
    zoneIndex: number,
}

-- UI order matches ZoneConfig 1..5 (Meadow shown as Forest tab art).
local ZONE_TABS: { IndexZoneTab } = {
    { id = "forest", label = "Forest", zoneIndex = 1 },
    { id = "frost", label = "Frost", zoneIndex = 2 },
    { id = "canyon", label = "Canyon", zoneIndex = 3 },
    { id = "inferno", label = "Inferno", zoneIndex = 4 },
    { id = "void", label = "Void", zoneIndex = 5 },
}

local IndexLogic = {}

function IndexLogic.zoneTabs(): { IndexZoneTab }
    return ZONE_TABS
end

function IndexLogic.zoneOrder(): { IndexZoneId }
    local ids: { IndexZoneId } = {}
    for _, tab in ZONE_TABS do
        table.insert(ids, tab.id)
    end
    return ids
end

function IndexLogic.zoneIndexForId(zoneId: IndexZoneId): number?
    for _, tab in ZONE_TABS do
        if tab.id == zoneId then
            return tab.zoneIndex
        end
    end
    return nil
end

function IndexLogic.findKey(heroId: string): string
    if typeof(heroId) ~= "string" or heroId == "" then
        return ""
    end
    return heroId
end

function IndexLogic.toFoundSet(keys: { string }?): { [string]: boolean }
    local set: { [string]: boolean } = {}
    if keys == nil then
        return set
    end
    for _, key in keys do
        if typeof(key) == "string" and key ~= "" then
            -- Accept legacy "hero:mutation" keys as unlocked hero.
            local hero = string.match(key, "^([^:]+)")
            if hero and hero ~= "" then
                set[hero] = true
            else
                set[key] = true
            end
        end
    end
    return set
end

function IndexLogic.addFound(found: { string }, heroId: string): boolean
    local key = IndexLogic.findKey(heroId)
    if key == "" then
        return false
    end
    if table.find(found, key) ~= nil then
        return false
    end
    table.insert(found, key)
    return true
end

local function rareText(rarity: string): string
    if rarity == "" then
        return ""
    end
    local first = string.sub(rarity, 1, 1)
    local rest = string.sub(rarity, 2)
    return string.upper(first) .. string.lower(rest)
end

local function zoneLabel(zoneIndex: number, fallback: string): string
    local bal = ZoneConfig.Zones[zoneIndex]
    if bal and typeof(bal.Name) == "string" and bal.Name ~= "" then
        -- Tab art is "Forest"; world biome stays Meadow in ZoneConfig.
        if zoneIndex == 1 then
            return "Forest"
        end
        return bal.Name
    end
    return fallback
end

local function rarityRank(rarity: string): number
    local order = BrainrotDatabase.RarityOrder
    for i, name in order do
        if name == rarity then
            return i
        end
    end
    return #order + 1
end

function IndexLogic.buildEntries(foundKeys: { string }?): { IndexEntry }
    local found = IndexLogic.toFoundSet(foundKeys)
    local list: { IndexEntry } = {}

    for _, tab in ZONE_TABS do
        local roster = BrainrotDatabase.ZoneRoster[tab.zoneIndex]
        if roster then
            local zText = zoneLabel(tab.zoneIndex, tab.label)
            local zoneEntries: { IndexEntry } = {}
            for _, hero in roster do
                local key = IndexLogic.findKey(hero.name)
                table.insert(zoneEntries, {
                    id = key,
                    heroId = hero.name,
                    name = hero.name,
                    rarity = hero.rarity :: IndexRarity,
                    rareText = rareText(hero.rarity),
                    zoneId = tab.id,
                    zoneIndex = tab.zoneIndex,
                    zoneText = zText,
                    unlocked = found[key] == true,
                })
            end
            table.sort(zoneEntries, function(a: IndexEntry, b: IndexEntry): boolean
                local ra = rarityRank(a.rarity)
                local rb = rarityRank(b.rarity)
                if ra ~= rb then
                    return ra < rb
                end
                return a.name < b.name
            end)
            for _, entry in zoneEntries do
                table.insert(list, entry)
            end
        end
    end

    return list
end

return IndexLogic
