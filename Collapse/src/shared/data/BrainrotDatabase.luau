--!strict
-- Active hatch/wander roster: 8 heroes per zone with rarities + SAE-scale income.
-- Extras live in ServerStorage.BrainrotGroups.Later until we expand.

export type Rarity =
    "Common"
    | "Uncommon"
    | "Rare"
    | "Epic"
    | "Legendary"
    | "Mythic"
    | "Celestial"
    | "Secret"
    | "Prismatic"

export type HeroEntry = {
    name: string,
    rarity: Rarity,
    --- Relative hatch weight inside the zone (not 1/8).
    hatchWeight: number,
    --- Coins per second while active in the pen (Normal mutation).
    baseIncomePerSec: number,
}

local BrainrotDatabase = {
    RarityOrder = {
        "Common",
        "Uncommon",
        "Rare",
        "Epic",
        "Legendary",
        "Mythic",
        "Celestial",
        "Secret",
        "Prismatic",
    } :: { Rarity },

    RarityRgb = {
        Common = { 180, 180, 180 },
        Uncommon = { 80, 200, 120 },
        Rare = { 70, 140, 255 },
        Epic = { 170, 90, 255 },
        Legendary = { 255, 190, 60 },
        Mythic = { 255, 80, 120 },
        Celestial = { 120, 80, 255 },
        Secret = { 40, 40, 40 },
        Prismatic = { 255, 100, 200 },
    } :: { [string]: { number } },

    HeroesPerZone = 8,

    -- SAE-scale $/s (Forest→Snow→late). Weights split rarity buckets inside the zone.
    ZoneRoster = {
        [1] = {
            {
                name = "Bambini Crostini",
                rarity = "Common",
                hatchWeight = 210,
                baseIncomePerSec = 1,
            },
            { name = "Banana Dancana", rarity = "Common", hatchWeight = 210, baseIncomePerSec = 2 },
            {
                name = "Bobrito Bandito",
                rarity = "Uncommon",
                hatchWeight = 240,
                baseIncomePerSec = 8,
            },
            {
                name = "Cachorrito Melonito",
                rarity = "Rare",
                hatchWeight = 70,
                baseIncomePerSec = 35,
            },
            {
                name = "Chicleteira Bicicleteira",
                rarity = "Rare",
                hatchWeight = 70,
                baseIncomePerSec = 45,
            },
            {
                name = "Dragon Cannelloni",
                rarity = "Epic",
                hatchWeight = 40,
                baseIncomePerSec = 180,
            },
            {
                name = "Ganganzelli Trulala",
                rarity = "Epic",
                hatchWeight = 40,
                baseIncomePerSec = 240,
            },
            {
                name = "La Grande Combinasion",
                rarity = "Legendary",
                hatchWeight = 50,
                baseIncomePerSec = 1_800,
            },
        },
        [2] = {
            {
                name = "Avocadini Guffo",
                rarity = "Common",
                hatchWeight = 210,
                baseIncomePerSec = 3,
            },
            {
                name = "Bananini Kittini",
                rarity = "Common",
                hatchWeight = 210,
                baseIncomePerSec = 4,
            },
            {
                name = "Bananita Dolphinita",
                rarity = "Uncommon",
                hatchWeight = 240,
                baseIncomePerSec = 12,
            },
            { name = "Meowl", rarity = "Rare", hatchWeight = 140, baseIncomePerSec = 60 },
            {
                name = "Nyannini Cattalini",
                rarity = "Epic",
                hatchWeight = 40,
                baseIncomePerSec = 260,
            },
            { name = "Orcalero Orcala", rarity = "Epic", hatchWeight = 40, baseIncomePerSec = 320 },
            {
                name = "Rhino Toasterino",
                rarity = "Legendary",
                hatchWeight = 50,
                baseIncomePerSec = 2_800,
            },
            {
                name = "Strawberry Elephant",
                rarity = "Celestial",
                hatchWeight = 18,
                baseIncomePerSec = 220_000,
            },
        },
        [3] = {
            {
                name = "Blueberrinni Octopusini",
                rarity = "Common",
                hatchWeight = 420,
                baseIncomePerSec = 6,
            },
            {
                name = "Brri Brri Bicus Dicus",
                rarity = "Uncommon",
                hatchWeight = 240,
                baseIncomePerSec = 18,
            },
            {
                name = "Cacto Hipopotamo",
                rarity = "Rare",
                hatchWeight = 140,
                baseIncomePerSec = 75,
            },
            {
                name = "Cavallo Virtuoso",
                rarity = "Epic",
                hatchWeight = 80,
                baseIncomePerSec = 325,
            },
            {
                name = "Chef Crabracadabra",
                rarity = "Legendary",
                hatchWeight = 50,
                baseIncomePerSec = 3_600,
            },
            {
                name = "Gorillo Watermelondrillo",
                rarity = "Mythic",
                hatchWeight = 15,
                baseIncomePerSec = 16_000,
            },
            {
                name = "Odin Din Din Dun",
                rarity = "Mythic",
                hatchWeight = 15,
                baseIncomePerSec = 18_500,
            },
            {
                name = "Trippi Troppi Troppa Trippa",
                rarity = "Celestial",
                hatchWeight = 18,
                baseIncomePerSec = 280_000,
            },
        },
        [4] = {
            {
                name = "Ballerino Lololo",
                rarity = "Rare",
                hatchWeight = 70,
                baseIncomePerSec = 140,
            },
            {
                name = "Burbaloni Luliloli",
                rarity = "Rare",
                hatchWeight = 70,
                baseIncomePerSec = 180,
            },
            {
                name = "Cocofanto Elefanto",
                rarity = "Epic",
                hatchWeight = 80,
                baseIncomePerSec = 600,
            },
            {
                name = "Espresso Signora",
                rarity = "Legendary",
                hatchWeight = 25,
                baseIncomePerSec = 7_000,
            },
            {
                name = "Frigo Camelo",
                rarity = "Legendary",
                hatchWeight = 25,
                baseIncomePerSec = 7_000,
            },
            {
                name = "Girafa Celeste",
                rarity = "Mythic",
                hatchWeight = 15,
                baseIncomePerSec = 35_000,
            },
            {
                name = "Los Tralaleritos",
                rarity = "Mythic",
                hatchWeight = 15,
                baseIncomePerSec = 42_000,
            },
            {
                name = "Tralalita Tralala",
                rarity = "Secret",
                hatchWeight = 9,
                baseIncomePerSec = 5_000_000,
            },
        },
        [5] = {
            {
                name = "Glorbo Fruttodrillo",
                rarity = "Rare",
                hatchWeight = 140,
                baseIncomePerSec = 250,
            },
            {
                name = "Boneca Ambalabu",
                rarity = "Epic",
                hatchWeight = 80,
                baseIncomePerSec = 1_200,
            },
            {
                name = "Chimpanzini Bananini",
                rarity = "Legendary",
                hatchWeight = 50,
                baseIncomePerSec = 25_000,
            },
            {
                name = "Brr Brr Patapim",
                rarity = "Mythic",
                hatchWeight = 15,
                baseIncomePerSec = 120_000,
            },
            {
                name = "Lirili Larila",
                rarity = "Mythic",
                hatchWeight = 15,
                baseIncomePerSec = 150_000,
            },
            {
                name = "Cappuccino Assassino",
                rarity = "Celestial",
                hatchWeight = 18,
                baseIncomePerSec = 2_500_000,
            },
            {
                name = "Bombardiro Crocodilo",
                rarity = "Secret",
                hatchWeight = 9,
                baseIncomePerSec = 45_000_000,
            },
            {
                name = "Tralalero Tralala",
                rarity = "Prismatic",
                hatchWeight = 3,
                baseIncomePerSec = 250_000_000,
            },
        },
    } :: { [number]: { HeroEntry } },
}

return BrainrotDatabase
