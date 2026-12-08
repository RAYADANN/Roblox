--!strict
-- One record per fighter (GDD 6.7). A new fighter is data + model, no code change.
-- Graybox: 8 Bamboo Village fighters. Frost Peaks and Ember Citadel are added in stage 3.

local BalanceConfig = if script and script.Parent
    then require(script.Parent.BalanceConfig)
    else require("./BalanceConfig")

type RarityId = BalanceConfig.RarityId

export type FighterDef = {
    id: string,
    name: string,
    title: string,
    rarity: RarityId,
    world: string,
    color: { number }, -- RGB 0–255; client builds Color3
    ultName: string,
    big: boolean,
    starter: boolean,
}

local function def(
    id: string,
    name: string,
    title: string,
    rarity: RarityId,
    world: string,
    color: { number }, -- RGB 0–255; client builds Color3
    ultName: string,
    big: boolean?,
    starter: boolean?
): FighterDef
    return {
        id = id,
        name = name,
        title = title,
        rarity = rarity,
        world = world,
        color = color,
        ultName = ultName,
        big = big == true,
        starter = starter == true,
    }
end

local LIST: { FighterDef } = {
    def(
        "kenta",
        "Kenta",
        "Rookie Blade",
        "common",
        "bamboo",
        { 70, 130, 230 },
        "Rookie Rush",
        false,
        true
    ),
    def(
        "momo",
        "Momo",
        "Kite Ninja",
        "common",
        "bamboo",
        { 245, 200, 40 },
        "Kite Dive",
        false,
        true
    ),
    def(
        "ganzo",
        "Ganzo",
        "Stone Monk",
        "common",
        "bamboo",
        { 150, 130, 110 },
        "Stone Palm",
        true,
        true
    ),
    def("ayame", "Ayame", "Lantern Witch", "rare", "bamboo", { 255, 140, 50 }, "Lantern Swarm"),
    def("tetsu", "Tetsu", "Iron Knuckles", "rare", "bamboo", { 200, 60, 60 }, "Iron Hundred"),
    def("shiro", "Shiro", "Foxfire Spirit", "epic", "bamboo", { 90, 170, 255 }, "Foxfire Bloom"),
    def("jin", "Jin", "Thunder Drummer", "legendary", "bamboo", { 255, 215, 70 }, "Thunder Drums"),
    def("gora", "Gora", "Ink Oni General", "mythic", "bamboo", { 200, 30, 40 }, "Ink Tide", true),
}

local BY_ID: { [string]: FighterDef } = {}
for _, f in LIST do
    BY_ID[f.id] = f
end

local FighterDatabase = {}

FighterDatabase.LIST = LIST

function FighterDatabase.get(id: string): FighterDef?
    return BY_ID[id]
end

function FighterDatabase.inWorld(world: string, rarity: RarityId): { FighterDef }
    local out = {}
    for _, f in LIST do
        if f.world == world and f.rarity == rarity then
            table.insert(out, f)
        end
    end
    return out
end

function FighterDatabase.starters(): { FighterDef }
    local out = {}
    for _, f in LIST do
        if f.starter then
            table.insert(out, f)
        end
    end
    return out
end

return FighterDatabase
