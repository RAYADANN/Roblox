--!strict
-- Preview rows matching StarterGui.Main.Inventory + roster heroIds.

local types = require(script.Parent.types)

local MockData = {}

function MockData.items(): { types.InventoryItem }
    return {
        {
            uid = "mock_1",
            name = "Dragon Cannelloni",
            incomePerSec = 59_400_000,
            heroId = "Dragon Cannelloni",
            rarity = "Epic",
        },
        {
            uid = "mock_2",
            name = "Nyannini Cattalini",
            incomePerSec = 27_300_000,
            heroId = "Nyannini Cattalini",
            rarity = "Epic",
        },
        {
            uid = "mock_3",
            name = "Ballerino Lololo",
            incomePerSec = 782_500,
            heroId = "Ballerino Lololo",
            rarity = "Rare",
        },
        {
            uid = "mock_4",
            name = "Gorillo Watermelondrillo",
            incomePerSec = 35_400,
            heroId = "Gorillo Watermelondrillo",
            rarity = "Mythic",
        },
        {
            uid = "mock_5",
            name = "Bambini Crostini",
            incomePerSec = 120,
            heroId = "Bambini Crostini",
            rarity = "Common",
        },
        {
            uid = "mock_6",
            name = "Meowl",
            incomePerSec = 4_200,
            heroId = "Meowl",
            rarity = "Rare",
        },
        {
            uid = "mock_7",
            name = "Chef Crabracadabra",
            incomePerSec = 8_900_000,
            heroId = "Chef Crabracadabra",
            rarity = "Legendary",
        },
        {
            uid = "mock_8",
            name = "Strawberry Elephant",
            incomePerSec = 142_000_000,
            heroId = "Strawberry Elephant",
            rarity = "Celestial",
        },
        {
            uid = "mock_9",
            name = "Cappuccino Assassino",
            incomePerSec = 310_000_000,
            heroId = "Cappuccino Assassino",
            rarity = "Celestial",
        },
        {
            uid = "mock_10",
            name = "Bombardiro Crocodilo",
            incomePerSec = 1_200_000_000,
            heroId = "Bombardiro Crocodilo",
            rarity = "Secret",
        },
        {
            uid = "mock_11",
            name = "Tralalero Tralala",
            incomePerSec = 5_900_000_000,
            heroId = "Tralalero Tralala",
            rarity = "Prismatic",
        },
        {
            uid = "mock_12",
            name = "Bobrito Bandito",
            incomePerSec = 850,
            heroId = "Bobrito Bandito",
            rarity = "Uncommon",
        },
    }
end

return MockData
