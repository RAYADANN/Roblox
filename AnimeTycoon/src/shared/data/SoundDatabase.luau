--!strict
-- Sound events. UI ids from Collapse (AllButtonSound / CloseWindow / Shop Open / Purchase).

export type SoundCategory = "sfx" | "ui" | "music"

export type SoundEntry = {
    id: string,
    volume: number,
    loop: boolean?,
    category: SoundCategory?,
}

local SoundDatabase: { [string]: SoundEntry } = {
    -- Collapse / Tycoon Workspace.Background (−40%)
    bg_music = {
        id = "rbxassetid://1840383905",
        volume = 0.384,
        loop = true,
        category = "music",
    },

    -- Collapse Workspace.AllButtonSound — HUD / buttons (+30%)
    ui_click = { id = "rbxassetid://103307955424380", volume = 0.975, category = "ui" },
    ui_confirm = { id = "rbxassetid://103307955424380", volume = 1.0725, category = "ui" },

    -- Collapse Workspace.CloseWindow (+30%)
    ui_close = { id = "rbxassetid://8816939097", volume = 0.65, category = "ui" },

    -- Collapse Workspace.Shop Open (+30%, then +50%)
    shop_open = { id = "rbxassetid://127488139302452", volume = 1.365, category = "ui" },

    -- Collapse Workspace.Purchase — Robux / grant celebrate (+30%)
    purchase = { id = "rbxassetid://113890702074571", volume = 1.4625, category = "ui" },

    -- Coin / sell (+30%)
    sell_success = { id = "rbxassetid://136993031050456", volume = 0.845 },
    coin_collect = { id = "rbxassetid://80977935658780", volume = 0.845 },

    sell_fail = { id = "rbxassetid://0", volume = 0.65 },

    -- Workspace.confetti-pop-sound — Robux purchase celebrate (+30%)
    confetti_pop = { id = "rbxassetid://76586276648178", volume = 0.715, category = "ui" },

    -- World VFX (+30%; pcall-safe if revoked)
    vfx_impact = { id = "rbxassetid://9114224577", volume = 0.715 },
    vfx_crit = { id = "rbxassetid://9113849571", volume = 0.91 },
    vfx_cast = { id = "rbxassetid://9113819053", volume = 0.65 },
    vfx_whoosh = { id = "rbxassetid://9113818650", volume = 0.52 },
    vfx_spark = { id = "rbxassetid://9114221327", volume = 0.455 },
    vfx_heal = { id = "rbxassetid://9113839663", volume = 0.585 },
    vfx_slam = { id = "rbxassetid://9113849381", volume = 0.845 },
    vfx_charge = { id = "rbxassetid://9113818454", volume = 0.52 },
}

return SoundDatabase
