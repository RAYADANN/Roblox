--!strict
-- Палитры + анимации Mutation-текста (hatch + stand).
-- RGB 0–255 — без Color3 (Lune CI).

export type Rgb = { r: number, g: number, b: number }
export type Key = { t: number, c: Rgb }

export type MutationShineDef = {
    id: string,
    displayName: string,
    keys: { Key },
    baseRotation: number,
    stroke: Rgb,
    --- ColorSheen S1–S16; 0 = static. Ignored when legacyMutationV set.
    variant: number,
    --- Old MutationShineLogic V1–V5 (Prismatic / Rainbow keep prior look).
    legacyMutationV: number?,
}

local function rgb(r: number, g: number, b: number): Rgb
    return { r = r, g = g, b = b }
end

local DEFS: { MutationShineDef } = {
    {
        id = "normal",
        displayName = "Normal",
        baseRotation = 0,
        stroke = rgb(0, 0, 0),
        variant = 0,
        keys = {
            { t = 0, c = rgb(255, 255, 255) },
            { t = 1, c = rgb(255, 255, 255) },
        },
    },
    -- Gold / Golden — molten metal
    {
        id = "golden",
        displayName = "Gold",
        baseRotation = 90,
        stroke = rgb(0, 0, 0),
        variant = 16, -- GoldBlink
        keys = {
            { t = 0, c = rgb(255, 220, 40) },
            { t = 0.45, c = rgb(255, 255, 180) },
            { t = 1, c = rgb(255, 120, 0) },
        },
    },
    -- Diamond — icy cyan crystal
    {
        id = "diamond",
        displayName = "Diamond",
        baseRotation = 24,
        stroke = rgb(0, 0, 0),
        variant = 13, -- Chrome
        keys = {
            { t = 0, c = rgb(40, 120, 255) },
            { t = 0.4, c = rgb(200, 245, 255) },
            { t = 0.7, c = rgb(120, 220, 255) },
            { t = 1, c = rgb(60, 160, 255) },
        },
    },
    -- Galaxy — deep purple / star white
    {
        id = "galaxy",
        displayName = "Galaxy",
        baseRotation = -73,
        stroke = rgb(0, 0, 0),
        variant = 5, -- SpinSlow
        keys = {
            { t = 0, c = rgb(40, 10, 90) },
            { t = 0.35, c = rgb(170, 85, 255) },
            { t = 0.55, c = rgb(250, 255, 254) },
            { t = 1, c = rgb(80, 30, 160) },
        },
    },
    -- Rainbow — full spectrum
    {
        id = "rainbow",
        displayName = "Rainbow",
        baseRotation = 0,
        stroke = rgb(0, 0, 0),
        variant = 15, -- CandyRainbow
        keys = {
            { t = 0, c = rgb(255, 60, 80) },
            { t = 0.2, c = rgb(255, 180, 40) },
            { t = 0.4, c = rgb(80, 255, 100) },
            { t = 0.6, c = rgb(60, 180, 255) },
            { t = 0.8, c = rgb(160, 80, 255) },
            { t = 1, c = rgb(255, 60, 200) },
        },
    },
    -- Lava — red / orange / black
    {
        id = "lava",
        displayName = "Lava",
        baseRotation = 90,
        stroke = rgb(0, 0, 0),
        variant = 14, -- HotPulse
        keys = {
            { t = 0, c = rgb(20, 0, 0) },
            { t = 0.25, c = rgb(180, 20, 0) },
            { t = 0.5, c = rgb(255, 90, 0) },
            { t = 0.75, c = rgb(255, 200, 40) },
            { t = 1, c = rgb(40, 8, 0) },
        },
    },
    -- Hacker — matrix green / black
    {
        id = "hacker",
        displayName = "Hacker",
        baseRotation = 0,
        stroke = rgb(0, 0, 0),
        variant = 12, -- DualFlash
        keys = {
            { t = 0, c = rgb(0, 20, 0) },
            { t = 0.35, c = rgb(0, 220, 70) },
            { t = 0.55, c = rgb(180, 255, 180) },
            { t = 1, c = rgb(0, 40, 0) },
        },
    },
    -- Stand / limited leftovers
    {
        id = "secret",
        displayName = "Secret",
        baseRotation = -73,
        stroke = rgb(0, 0, 0),
        variant = 5,
        keys = {
            { t = 0, c = rgb(0, 0, 0) },
            { t = 0.509, c = rgb(250, 255, 254) },
            { t = 1, c = rgb(0, 0, 0) },
        },
    },
    {
        id = "prismatic",
        displayName = "Prismatic",
        baseRotation = 24,
        stroke = rgb(0, 0, 0),
        variant = 0,
        legacyMutationV = 3,
        keys = {
            { t = 0, c = rgb(170, 85, 255) },
            { t = 0.275, c = rgb(170, 85, 255) },
            { t = 0.396, c = rgb(245, 10, 44) },
            { t = 0.517, c = rgb(255, 0, 17) },
            { t = 0.723, c = rgb(255, 232, 10) },
            { t = 1, c = rgb(255, 239, 10) },
        },
    },
}

local byId: { [string]: MutationShineDef } = {}
local byDisplay: { [string]: MutationShineDef } = {}
for _, def in DEFS do
    byId[def.id] = def
    byDisplay[string.lower(def.displayName)] = def
end
-- Extra display aliases (stand "Golden" label vs hatch "Gold").
byDisplay["golden"] = byId.golden

-- Hatch folder ids / aliases → shine def id.
local ALIASES: { [string]: string } = {
    gold = "golden",
    golden = "golden",
    oro = "golden",
    rainbow = "rainbow",
    prism = "prismatic",
    prysmatic = "prismatic",
    arcoiris = "prismatic",
    diamante = "diamond",
    galaxia = "galaxy",
    lava = "lava",
    hacker = "hacker",
}

local MutationShineDatabase = {}

function MutationShineDatabase.all(): { MutationShineDef }
    return DEFS
end

function MutationShineDatabase.get(id: string): MutationShineDef?
    local key = string.lower(id)
    local aliased = ALIASES[key]
    return byId[aliased or key]
end

function MutationShineDatabase.getByDisplayName(name: string): MutationShineDef?
    return byDisplay[string.lower(name)]
end

function MutationShineDatabase.resolveFromLabel(label: string): MutationShineDef?
    if label == "" then
        return nil
    end
    local first = string.match(label, "^([^-]+)") or label
    first = string.gsub(first, "%s+$", "")
    local byName = MutationShineDatabase.getByDisplayName(first)
    if byName then
        return byName
    end
    return MutationShineDatabase.get(first)
end

return MutationShineDatabase
