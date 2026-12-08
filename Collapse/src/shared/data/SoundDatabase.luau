--!strict
-- Sound events. Workspace templates: CloseWindow, AllButtonSound, Purchase,
-- HeroAnimation, CrackEgg, EggHatch, RunSound, Shop Open.

export type SoundCategory = "sfx" | "ui" | "music"

export type SoundEntry = {
    id: string,
    volume: number,
    loop: boolean?,
    category: SoundCategory?,
}

local SoundDatabase: { [string]: SoundEntry } = {
    -- Tycoon Workspace.Background
    bg_music = {
        id = "rbxassetid://1840383905",
        volume = 0.64, -- −20% from 0.8
        loop = true,
        category = "music",
    },

    -- Workspace.AllButtonSound — HUD / buttons (+50%)
    ui_click = { id = "rbxassetid://103307955424380", volume = 0.75, category = "ui" },
    ui_confirm = { id = "rbxassetid://103307955424380", volume = 0.825, category = "ui" },

    -- Workspace.CloseWindow
    ui_close = { id = "rbxassetid://8816939097", volume = 0.5, category = "ui" },

    -- Workspace.Shop Open
    shop_open = { id = "rbxassetid://127488139302452", volume = 0.7, category = "ui" },

    -- Workspace.Purchase — coin / Robux grant celebrate (+50%)
    purchase = { id = "rbxassetid://113890702074571", volume = 1.125, category = "ui" },

    -- Steal an egg: EggHatch, then RunSound while still carrying
    egg_steal = { id = "rbxassetid://139345986070502", volume = 0.55 },
    egg_run = { id = "rbxassetid://70455368637643", volume = 0.65 },

    -- Planted egg fully grown
    egg_ready = { id = "rbxassetid://9113959343", volume = 0.55 },

    -- Hatch reveal (HeroAnimation)
    egg_open = { id = "rbxassetid://99608180022223", volume = 0.55 },

    -- Legacy coin / sell
    sell_success = { id = "rbxassetid://136993031050456", volume = 0.65 },
    coin_collect = { id = "rbxassetid://80977935658780", volume = 0.65 },

    sell_fail = { id = "rbxassetid://0", volume = 0.5 },

    -- Workspace.confetti-pop-sound — Robux purchase celebrate
    confetti_pop = { id = "rbxassetid://76586276648178", volume = 0.55, category = "ui" },

    -- World VFX (catalog Audio; avoid revoked / non-Audio ids)
    vfx_impact = { id = "rbxassetid://9118587698", volume = 0.55 },
    vfx_crit = { id = "rbxassetid://9118583406", volume = 0.7 },
    vfx_cast = { id = "rbxassetid://12222095", volume = 0.5 },
    vfx_whoosh = { id = "rbxassetid://12222095", volume = 0.4 },
    vfx_spark = { id = "rbxassetid://9118583406", volume = 0.35 },
    vfx_heal = { id = "rbxassetid://12222005", volume = 0.45 },
    vfx_slam = { id = "rbxassetid://9118583406", volume = 0.65 },
    vfx_charge = { id = "rbxassetid://12222095", volume = 0.4 },
}

return SoundDatabase
