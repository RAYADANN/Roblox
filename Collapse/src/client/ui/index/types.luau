--!strict
-- Tabs = zones. Card chrome = Brainrot rarity.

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

export type IndexItem = {
    id: string,
    name: string,
    valueText: string,
    zoneText: string,
    rareText: string,
    zoneId: IndexZoneId,
    unlocked: boolean,
    image: string?,
    heroId: string?,
    rarity: IndexRarity?,
}

export type IndexTab = {
    id: IndexZoneId,
    label: string,
}

return {}
