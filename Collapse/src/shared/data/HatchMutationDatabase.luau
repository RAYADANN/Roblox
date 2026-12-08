--!strict
-- Hatch mutations. Folder names in ReplicatedStorage.BrainrotPack (English).
-- Model names: Normal = "{Hero}", others = "{Prefix} {Hero}".

export type MutationId = "Normal" | "Gold" | "Diamond" | "Galaxy" | "Rainbow" | "Lava" | "Hacker"

export type MutationDef = {
    id: MutationId,
    folder: string,
    -- Prefix before hero name inside the folder ("" for Normal).
    namePrefix: string,
    -- Relative weight for hatch rolls (Normal dominates).
    weight: number,
    --- Multiplier on hero baseIncomePerSec.
    incomeMult: number,
}

local MutationDatabase = {
    PackFolderName = "BrainrotPack",

    Order = {
        "Normal",
        "Gold",
        "Diamond",
        "Lava",
        "Galaxy",
        "Rainbow",
        "Hacker",
    } :: { MutationId },

    Mutations = {
        Normal = {
            id = "Normal",
            folder = "Normal",
            namePrefix = "",
            weight = 70,
            incomeMult = 1,
        },
        Gold = {
            id = "Gold",
            folder = "Gold",
            namePrefix = "Gold ",
            weight = 10,
            incomeMult = 1.5,
        },
        Diamond = {
            id = "Diamond",
            folder = "Diamond",
            namePrefix = "Diamond ",
            weight = 6,
            incomeMult = 2,
        },
        Lava = {
            id = "Lava",
            folder = "Lava",
            namePrefix = "Lava ",
            weight = 5,
            incomeMult = 2.25,
        },
        Galaxy = {
            id = "Galaxy",
            folder = "Galaxy",
            namePrefix = "Galaxy ",
            weight = 4,
            incomeMult = 3,
        },
        Rainbow = {
            id = "Rainbow",
            folder = "Rainbow",
            namePrefix = "Rainbow ",
            weight = 3,
            incomeMult = 4.5,
        },
        Hacker = {
            id = "Hacker",
            folder = "Hacker",
            namePrefix = "Hacker ",
            weight = 2,
            incomeMult = 7,
        },
    } :: { [string]: MutationDef },
}

return MutationDatabase
