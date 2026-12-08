--!strict
-- Sound events (Bible 4.2). rbxassetid://0 = placeholder, silently skipped by SoundManager.
-- Graybox keeps placeholders for UI and rewards; real ids are picked in stage 4 (GDD 12.3).

export type SoundEntry = {
    id: string,
    volume: number,
}

local SoundDatabase: { [string]: SoundEntry } = {
    ui_click = { id = "rbxassetid://0", volume = 0.5 },
    ui_open = { id = "rbxassetid://0", volume = 0.5 },
    ui_close = { id = "rbxassetid://0", volume = 0.45 },
    ui_confirm = { id = "rbxassetid://0", volume = 0.6 },
    ui_error = { id = "rbxassetid://0", volume = 0.5 },
    currency_gain = { id = "rbxassetid://0", volume = 0.4 },
    levelup = { id = "rbxassetid://0", volume = 0.6 },

    reward_common = { id = "rbxassetid://0", volume = 0.5 },
    reward_rare = { id = "rbxassetid://0", volume = 0.55 },
    reward_epic = { id = "rbxassetid://0", volume = 0.6 },
    reward_legendary = { id = "rbxassetid://0", volume = 0.65 },
    reward_mythic = { id = "rbxassetid://0", volume = 0.7 },

    fight_perfect = { id = "rbxassetid://0", volume = 0.7 },
    fight_good = { id = "rbxassetid://0", volume = 0.6 },
    fight_victory = { id = "rbxassetid://0", volume = 0.7 },
    fight_defeat = { id = "rbxassetid://0", volume = 0.6 },

    music_main = { id = "rbxassetid://0", volume = 0.3 },

    -- World VFX. The template ids fail in Studio ("Asset type does not match"): placeholders until stage 4.
    vfx_impact = { id = "rbxassetid://0", volume = 0.55 },
    vfx_crit = { id = "rbxassetid://0", volume = 0.7 },
    vfx_cast = { id = "rbxassetid://0", volume = 0.5 },
    vfx_whoosh = { id = "rbxassetid://0", volume = 0.4 },
    vfx_spark = { id = "rbxassetid://0", volume = 0.35 },
    vfx_heal = { id = "rbxassetid://0", volume = 0.45 },
    vfx_slam = { id = "rbxassetid://0", volume = 0.65 },
    vfx_charge = { id = "rbxassetid://0", volume = 0.4 },
}

return SoundDatabase
