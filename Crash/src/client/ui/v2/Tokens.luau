--!strict
-- UI Style V2 theme tokens ("Roblox studs" + Steal A Pet master style).
-- Components never invent colours, sizes, fonts or distances: everything comes from here.
-- All lengths are layout units (screen height = 720 units, see AppV2).

local T = {}

-- Layout units: screen height = 720 units (UIScale = height/720, clamped).
T.BaseHeight = 720
T.DesignWidth = 960 -- narrowest layout width (4:3) the HUD is designed for
T.MinScale = 0.75 -- 64-unit buttons stay >= 48 pt on the smallest phone
T.MaxScale = 2.2

T.Font = {
    title = Font.fromEnum(Enum.Font.LuckiestGuy), -- titles, numbers, buttons
    body = Font.fromEnum(Enum.Font.FredokaOne), -- labels, hints
}
-- Same fonts as Enum.Font, for TextService:GetTextSize measuring.
T.FontEnum = { title = Enum.Font.LuckiestGuy, body = Enum.Font.FredokaOne }

-- Optical glyph centring (measured in Studio on zoomed captures at sizes 24/34/54, 01.11):
-- LuckiestGuy caps and digits sit high in their line box; the glyph centre is
-- `capCenter * TextSize` above the label's centre (0.154-0.156 at every size).
-- StrokeText `optical = true` puts the fill glyphs exactly on the box centre (depth hangs below).
T.FontMetrics = { title = { capCenter = 0.155 } }

-- Text scale: 5 sizes only.
T.Text = { hero = 54, h1 = 34, h2 = 24, body = 20, small = 16 }

-- Text roles: every label of a kind uses the same size, stroke and depth.
T.TextRole = {
    windowTitle = { size = 54, stroke = 5, depth = 5 },
    stat = { size = 34, stroke = 4, depth = 3 }, -- top-bar numbers
    menuLabel = { size = 20, stroke = 2.5, depth = 2 },
    cardName = { size = 24, stroke = 3, depth = 2 },
    featureName = { size = 34, stroke = 4, depth = 3 },
    price = { size = 24, stroke = 3, depth = 2 },
    tag = { size = 16, stroke = 2, depth = 1 },
    subtitle = { size = 20, stroke = 2.5, depth = 2 },
    blurb = { size = 16, stroke = 2, depth = 1 },
    offer = { size = 34, stroke = 3.5, depth = 3 },
}

-- Spacing scale (8-based, 4 for hairline nudges). No other distances are used for gaps.
T.Space = { xxs = 4, xs = 8, s = 16, m = 24, l = 32, xl = 48 }

T.Stroke = { hairline = 2, ui = 3, card = 4 } -- ink outline thickness by element weight

-- Minimum touch target (units) for EVERY button, visible or not (studio bible 2.2: 44 pt).
-- 52 units = 54 pt on a 1334x750 phone and 46 pt on 1136x640; where the painted button is
-- smaller (price buttons, toggles, the cash "+"), an invisible hit area of this size is centred
-- on it.
T.Hit = 52

T.Ink = Color3.fromRGB(24, 18, 48) -- all outlines and text depth

-- Optical icon sizing (components/Icon): rendered size = box * k / sqrt(coverage),
-- capped so the painted content never exceeds the box.
T.Icon = { opticalK = 0.78 }

-- HUD layout ------------------------------------------------------------------------------
T.Hud = {
    margin = 24, -- gutter from the safe-area edges for every HUD cluster
    -- left menu: 2 x 4 grid of equal cells
    cellW = 88,
    cellH = 96,
    cols = 2,
    gapX = 8,
    gapY = 8,
    plate = 64, -- stud plate inside the cell, centred horizontally
    plateTop = 8, -- room above for the badge and the bob
    iconBox = 76, -- optical icon box, centred on the plate
    labelH = 24, -- label box centred on the plate's bottom edge
    badgeInset = 2, -- badge centre = plate top-right corner, pulled in by this
    centerOffsetY = 24, -- grid centre sits this far below screen centre (clears the top bar)
    -- settings: compact plate in the top-right corner, on the top bar's centre line
    cornerPlate = 56,
    cornerIcon = 64,
    -- slide-out distance when a window is open
    hideOffset = 260,
}

T.TopBar = {
    y = 16, -- top of the pills
    pillH = 48,
    iconBox = 64, -- optical icon box, vertically centred on the pill
    iconInset = 8, -- icon centre is this far inside the pill's left edge
    textPadL = 8, -- gap between icon box edge and number
    textPadR = 20,
    plusSize = 40, -- painted "+" (its hit area is T.Hit)
    plusInset = 4,
    gap = 24, -- between pills (clears the next pill's icon overhang)
    minW = { cash = 220, bones = 150, depth = 170 },
}

T.Offer = { -- x2 Cash boost (right side)
    width = 228,
    iconBox = 104,
    iconInset = 10, -- icon centre is this far inside the button's left edge
    chipH = 36,
    chipIcon = 30,
    chipOverlap = 10, -- chip top overlaps the button's body bottom by this
    chipPadX = 12,
}

-- Painted art insets, measured on the full-size PNGs (pixels). --------------------------
T.Art = {
    -- assets/ui/panel_window.png (drawn as native-res 9-slice pieces, see PanelPieces.luau)
    panel = {
        w = 1672,
        h = 941,
        well = { l = 117, t = 206, r = 1557, b = 835 }, -- dark content well (right side is the deeper top)
        header = { cy = 112, l = 125, boltL = 185, boltR = 940 }, -- header plate centre line + bolt x
        close = { x = 1620, y = 100 }, -- close X centre: on the top-right bevel (plate top y=85, right edge x=1653)
    },
    -- assets/ui/btn_*.png (2172x724): stud tops, body outline top, coloured face, body bottom (fractions of h)
    button = {
        aspect = 3,
        studTop = 0.06,
        bodyTop = 0.15,
        faceTop = 0.28,
        faceBottom = 0.81,
        bodyBottom = 0.945,
    },
}

-- Case Shop window -----------------------------------------------------------------------
T.Window = {
    artScale = 0.655, -- units per art pixel at fit = 1 (window 1095 x 616)
    top = 88, -- window top below the top bar
    bottomMargin = 12,
    sideMargin = 16,
    titleIconBox = 112,
    closeSize = 80,
    decorSize = 120,
    decorTilt = 14, -- degrees; the fit rule uses the rotated box so decor never leaves the screen
    decorInsetX = 8, -- decor centre x outside the frame's side edge by this
    decorInsetY = 72, -- decor centre y up from the frame's bottom edge (rotated box ends at the edge)
    bleed = 600, -- the dim backdrop reaches this far past the safe area (covers the Roblox top bar strip)
    titleGap = 8, -- icon box edge -> title text, title -> subtitle
    grid = { cols = 4, gap = 16, padX = 16, padTop = 8, padBottom = 8 },
}

T.Card = {
    modelBreakOut = 18, -- every model box starts this far above the card top
    buttonWidth = 168,
    buttonDrop = 6, -- button face centre sits this far above the card's bottom edge
    nameH = 28,
    nameGap = 2, -- name box bottom -> button top
    tagH = 24,
    tagInsetX = -2, -- tag / LUCKY poke out of their corners by 2: >= 12 between neighbours
    -- (16 gap - 2 - 2), still >= 6 while a card is hovered (scale 1.05) (B9)
    tagInsetY = -8,
    pad = 12, -- inner padding of text columns
    radius = 20,
}

T.Color = {
    white = Color3.new(1, 1, 1),
    plateTop = Color3.fromRGB(64, 72, 140),
    plateBottom = Color3.fromRGB(30, 32, 74),
    plateRim = Color3.fromRGB(120, 132, 220),
    plateRimHover = Color3.fromRGB(255, 214, 64),
    pill = Color3.fromRGB(22, 20, 46),
    badge = Color3.fromRGB(255, 56, 64),
    badgeNew = Color3.fromRGB(255, 176, 20),
    green = Color3.fromRGB(70, 214, 52),
    greenDark = Color3.fromRGB(26, 128, 30),
    chipTop = Color3.fromRGB(255, 240, 120),
    chipBottom = Color3.fromRGB(255, 170, 20),
    dim = Color3.fromRGB(8, 6, 24),
}

-- Vertical text gradients {top, bottom}.
T.Grad = {
    white = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(214, 224, 255) },
    cash = { Color3.fromRGB(176, 255, 112), Color3.fromRGB(52, 205, 40) },
    bone = { Color3.fromRGB(255, 250, 232), Color3.fromRGB(240, 206, 140) },
    depth = { Color3.fromRGB(150, 230, 255), Color3.fromRGB(46, 146, 255) },
    gold = { Color3.fromRGB(255, 246, 140), Color3.fromRGB(255, 160, 24) },
    red = { Color3.fromRGB(255, 160, 150), Color3.fromRGB(255, 52, 60) },
}

-- Rarity colours: one set for the whole game (cards, tags, reveal, world).
-- `light3d` = ViewportFrame lighting per card so every model reads on its background.
export type Rarity = {
    label: string,
    card: string,
    main: Color3,
    light: Color3,
    dark: Color3,
    grad: { Color3 },
}
T.Rarity = {
    Common = {
        label = "COMMON",
        card = "card_common",
        main = Color3.fromRGB(176, 186, 200),
        light = Color3.fromRGB(240, 244, 250),
        dark = Color3.fromRGB(78, 88, 104),
    },
    Uncommon = {
        label = "UNCOMMON",
        card = "card_uncommon",
        main = Color3.fromRGB(130, 222, 52),
        light = Color3.fromRGB(220, 255, 170),
        dark = Color3.fromRGB(38, 116, 22),
    },
    Rare = {
        label = "RARE",
        card = "card_rare",
        main = Color3.fromRGB(46, 170, 255),
        light = Color3.fromRGB(170, 230, 255),
        dark = Color3.fromRGB(18, 76, 178),
    },
    Epic = {
        label = "EPIC",
        card = "card_epic",
        main = Color3.fromRGB(178, 84, 255),
        light = Color3.fromRGB(232, 190, 255),
        dark = Color3.fromRGB(86, 26, 164),
    },
    Legendary = {
        label = "LEGENDARY",
        card = "card_legendary",
        main = Color3.fromRGB(255, 176, 24),
        light = Color3.fromRGB(255, 240, 150),
        dark = Color3.fromRGB(176, 84, 0),
    },
    Mythic = {
        label = "MYTHIC",
        card = "card_mythic",
        main = Color3.fromRGB(255, 52, 64),
        light = Color3.fromRGB(255, 190, 170),
        dark = Color3.fromRGB(140, 10, 34),
    },
    Exclusive = {
        label = "EXCLUSIVE",
        card = "card_exclusive",
        main = Color3.fromRGB(40, 220, 100),
        light = Color3.fromRGB(255, 240, 130),
        dark = Color3.fromRGB(10, 104, 52),
    },
} :: { [string]: any }
for _, r in T.Rarity do
    r.grad = { r.light, r.main }
end

-- Secret (no vehicles yet) so every rarity id has a colour.
T.Rarity.Secret = {
    label = "SECRET",
    card = "card_mythic",
    main = Color3.fromRGB(60, 60, 80),
    light = Color3.fromRGB(200, 200, 220),
    dark = Color3.fromRGB(16, 16, 28),
    grad = { Color3.fromRGB(200, 200, 220), Color3.fromRGB(60, 60, 80) },
}
-- Exclusive = emerald + gold: emerald body, gold text/highlights.
T.Rarity.Exclusive.grad = { Color3.fromRGB(255, 240, 130), Color3.fromRGB(40, 220, 100) }
T.Rarity.Exclusive.accent = Color3.fromRGB(255, 206, 60)

-- Rarity ladder (rank order) for odds rows and "+1/+2" lookups.
T.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }

-- Mutation colours (name chips, reveal, announcements). Rainbow uses a gradient.
T.Mutation = {
    Gold = {
        label = "GOLD",
        main = Color3.fromRGB(255, 200, 40),
        grad = { Color3.fromRGB(255, 246, 160), Color3.fromRGB(255, 170, 20) },
    },
    Neon = {
        label = "NEON",
        main = Color3.fromRGB(40, 255, 220),
        grad = { Color3.fromRGB(190, 255, 250), Color3.fromRGB(20, 210, 255) },
    },
    Rainbow = {
        label = "RAINBOW",
        main = Color3.fromRGB(255, 120, 220),
        grad = { Color3.fromRGB(255, 120, 120), Color3.fromRGB(120, 140, 255) },
    },
}
T.RainbowSeq = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 70)),
    ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 190, 40)),
    ColorSequenceKeypoint.new(0.4, Color3.fromRGB(110, 240, 70)),
    ColorSequenceKeypoint.new(0.6, Color3.fromRGB(40, 200, 255)),
    ColorSequenceKeypoint.new(0.8, Color3.fromRGB(150, 90, 255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 80, 200)),
})

-- Zone theme colours for the depth bar (index 1..8, contracts §26 order).
T.ZoneColor = {
    Color3.fromRGB(214, 140, 60), -- 1 Junkyard: rust
    Color3.fromRGB(96, 196, 70), -- 2 Forest
    Color3.fromRGB(226, 170, 70), -- 3 Old Mine: lantern amber
    Color3.fromRGB(80, 230, 255), -- 4 Crystal Caves
    Color3.fromRGB(240, 200, 90), -- 5 Lost City: sandstone gold
    Color3.fromRGB(170, 220, 255), -- 6 Ice Caves
    Color3.fromRGB(255, 90, 40), -- 7 Magma
    Color3.fromRGB(255, 244, 200), -- 8 Core: white-hot
}

-- Case id -> showcase model / ViewportFrame light preset.
T.CaseLight = { CrystalCore = "bright", DragonEgg = "bright" }

-- Case Shop card info rows (non-wide card), measured from the card's bottom edge upwards.
T.CardInfo = {
    oddsH = 20, -- odds chip row
    unlockH = 18, -- "UNLOCKS FOREST" line
    rowGap = 2,
    chipGap = 8, -- >= 5 between chips even in a window shrunk to fit 4:3
    luckyW = 104, -- LUCKY pill on the top-right corner (mirror of the rarity tag)
    -- normal card: odds as a chip column on the right edge, under the LUCKY pill
    colW = 48,
    colInset = 10, -- column right edge inside the card's right edge
    colGap = 2, -- LUCKY bottom -> first chip
    colChipH = 17,
    colChipGap = 3,
}

-- Depth bar (left edge, runs and pre-launch).
T.DepthBar = {
    x = 24, -- left gutter (same as Hud.margin)
    top = 150,
    segH = 50,
    segGap = 4,
    w = 30,
    lockSize = 26,
    labelGap = 12,
    labelW = 190,
    markerSize = 34,
}

-- Shop / Daily / Rewards / Settings windows (inside WindowFrame's content well). ---------
-- Card colour key -> rarity palette (cards reuse the rarity card art, one look game-wide).
T.ShopColor = {
    green = "Uncommon",
    gold = "Legendary",
    blue = "Rare",
    purple = "Epic",
    red = "Mythic",
    grey = "Common",
    emerald = "Exclusive",
}
T.Shop = {
    -- one vertical page: Featured / Passes / Cash / Boosts / Style sections, the tab row is a
    -- row of jump links (smooth scroll + highlights the section in view)
    tabH = 44, -- tab row height
    tabGap = 8,
    tabIcon = 52, -- icon breaks out of the tab's left end
    contentTop = 56, -- content area top below the well top (tab row + gap)
    pad = 16, -- content padding inside the well
    cols = 4,
    gap = 16, -- between cards (x)
    cardH = 160,
    rowGap = 36, -- buy button overhang + air
    buttonW = 150,
    iconBox = 92,
    ribbonH = 24,
    ownedH = 36,
    heroH = 120, -- Golden Trophy banner: hero + one card row fill the view at rest, whole
    heroBuyW = 120, -- x1 / x3 / x10 buttons (visible 40 tall, hit T.Hit)
    featuredGap = 16, -- hero -> card row (hero buttons sit inside the hero; icons break out ~12)
    padTop = 16, -- canvas top: room for the trophy / icons breaking out of the first row
    sectionH = 40, -- section header (icon + title + rule)
    sectionGap = 18, -- header -> first row (ribbons and icons break out by up to 12)
    sectionSpace = 22, -- last row's button overhang (14) + air before the next header
    scrollBar = 14, -- styled scrollbar (track + thumb), right of the cards
    fadeH = 28, -- bottom / top fade over the scroll fold (starts below the last whole button)
    soonH = 112, -- Style "coming soon" card (all cosmetics disabled)
    scrollTime = 0.45, -- jump-link smooth scroll (outQuart)
}
T.Daily = { cardW = 112, card7W = 198, cardH = 236, gap = 10, claimGap = 52, claimW = 260 }
T.Gifts = { cols = 4, cardH = 132, gap = 16, rowGap = 20, groupH = 64 }
T.Settings = {
    cols = 2,
    rowH = 54, -- row plate; every control's hit area is T.Hit (52) tall
    gap = 4,
    colGap = 24,
    controlW = 216,
    segMinW = 54, -- min width per segment option (hit >= 52)
    toggleW = 92,
    toggleH = 40, -- painted control height (hit area T.Hit)
}
T.Popup = { w = 392, headerH = 52, rowH = 84, pad = 16, radius = 20 }

-- Small windows / overlays.
T.Banner = { y = 92, h = 60, w = 620, hold = 4.5 }
T.Board = { w = 228, h = 118 }
-- Case-opening cutscene chrome (ui-cutscene.md): letterbox matches cutscene Config.LetterboxFrac.
T.Cutscene = {
    barFrac = 0.11, -- letterbox bar height, share of the screen height
    barColor = Color3.fromRGB(8, 6, 20),
    rimH = 3, -- rarity-coloured line on the inner edge of each bar
    skipW = 148,
    skipH = 52, -- = T.Hit (44 pt+ on phones)
    ladderY = 0.27, -- ladder word centre, share of the screen height (upper third)
    pipW = 34,
    pipH = 10,
    pipGap = 6,
    upgradeY = 0.45, -- above the sled (the action stays readable)
    crashY = 0.42,
}
-- Reveal card (lower third over the Cam_Hero shot; case-opening-variants.md §2.3 p.4-5).
T.RevealCard = {
    w = 600,
    panelH = 156,
    bottom = 16, -- gutter below the buttons
    bannerH = 44,
    nameTop = 30,
    nameH = 56,
    chipsTop = 100,
    chipH = 30,
    chipGap = 8,
    btnH = 52,
    equipW = 200,
    closeW = 150,
    btnGap = 16,
    modelW = 380, -- Fast Open / no cutscene: 3D model above the panel
    modelH = 210,
}
-- In-flight ability button (coder-abilities.md §7): right thumb zone.
T.Ability = {
    size = 116, -- PC / pad
    sizeTouch = 132, -- mobile: one big button on the right
    right = 40, -- gutter from the right safe edge to the button edge
    y = 0.62, -- button centre, share of the screen height
    hintH = 28,
    badgeH = 44,
    badgeBottom = 120, -- Auto badge centre above the screen bottom
}
T.Toast = { y = 150, h = 48 }
-- Server notices (toasts): stack under the top bar, above every window.
T.Notice = { y = 72, h = 48, gap = 8, max = 3, hold = 2.6, padX = 20, iconD = 30 }
-- Launch timing bar (bottom third; the centre stays free for the launch shot).
T.Timing = {
    w = 640,
    h = 56,
    bottom = 120, -- track bottom above the screen bottom
    titleGap = 14,
    needleW = 14,
    needleOver = 14, -- needle sticks out of the track by this, top and bottom
    hintGap = 22,
    hintH = 40,
}
-- Flight HUD (Flying / Stopped): run cash + bones at the top centre, combo on the right.
T.Flight = {
    top = 16, -- = TopBar.y: the run counters sit where the hub top bar was
    pillH = 48,
    gap = 24,
    comboRight = 40,
    comboTop = 120,
    zoneToastY = 96, -- zone entry banner centre-top
    zoneToastHold = 1.9,
    critY = 0.3, -- CRIT! stamp centre, share of the screen height
}
-- Results window (inside WindowFrame's content well).
T.Results = { colW = 0.36, rowH = 34, boneChipH = 30, totalH = 64 }
-- Garage window: slot grid (left) + detail panel (right).
T.Garage = { cols = 4, cellW = 112, cellH = 92, gap = 10, detailGap = 16, pad = 16 }
-- Zone unlocked celebration (full screen, code-drawn + fx).
T.ZoneCelebration = { rays = 620, nameY = 0.42, btnW = 240, btnH = 60 }
-- Onboarding pointer + hint bubble.
T.Tutorial = { bubbleY = 96, bubbleH = 56, arrow = 64, edge = 72 }

-- ViewportFrame lighting. The model turns, the camera and light stay fixed (key light from
-- the front-top-left), so every case is always front-lit. Dark models get a brighter ambient.
T.Light3D = {
    default = {
        ambient = Color3.fromRGB(178, 178, 192),
        color = Color3.fromRGB(255, 250, 240),
        dir = Vector3.new(0.55, -0.6, -1),
    },
    bright = {
        ambient = Color3.fromRGB(228, 220, 232),
        color = Color3.fromRGB(255, 255, 255),
        dir = Vector3.new(0.45, -0.5, -1),
    },
}

-- Motion (docs/reports/ui-motion-spec.md). Durations in seconds; easing names = Motion.ease.
-- Rules: no linear tweens, no free springs; enter = fast-out with a small overshoot,
-- exit = ease-in and ~2x faster than enter; input is never blocked by an animation.
T.Motion = {
    backS = 2.2, -- outBack overshoot ~8 %
    backSoftS = 1.2, -- outBackSoft overshoot ~4 %
    hoverScale = 1.06,
    hoverLift = 3, -- units up on hover (PC)
    pressDrop = 2, -- units down while pressed
    press = 0.9, -- squash scale
    releaseOver = 1.06, -- jelly release: 1.06 -> 0.985 -> 1
    releaseUnder = 0.985,
    beatAmp = 0.06, -- main-action heartbeat
    hopHeight = 6, -- badge hop
    blur = 14, -- camera blur behind windows
    dimTransparency = 0.45, -- backdrop dim at full
    stagger = 0.035, -- s between staggered children
    childDelay = 0.1, -- first child starts after the window has mostly landed
    windowRise = 28, -- units the window rises while opening
    dur = {
        press = 0.07,
        release = 0.3,
        hover = 0.16,
        hoverOut = 0.14,
        open = 0.34,
        close = 0.16,
        dim = 0.22,
        pop = 0.3,
        tab = 0.22,
        hudOut = 0.18,
        hudIn = 0.34,
        ticker = 0.6,
        punch = 0.3,
        toastIn = 0.3,
        toastOut = 0.18,
        burst = 0.7,
    },
    shine = { period = 2.8, sweep = 0.55 }, -- one fast eased sweep, then rest
    shineSeq = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.4, 1),
        NumberSequenceKeypoint.new(0.47, 0.55),
        NumberSequenceKeypoint.new(0.5, 0.25),
        NumberSequenceKeypoint.new(0.53, 0.55),
        NumberSequenceKeypoint.new(0.6, 1),
        NumberSequenceKeypoint.new(1, 1),
    }),
    wigglePeriod = 4.2,
    hopPeriod = 3.4,
    seq = {
        -- window: 0.62 -> 1.035 -> 0.995 -> 1 (crisp landing, no float)
        open = {
            { 1.035, 0.2, "outCubic" },
            { 0.995, 0.08, "inOutSine" },
            { 1, 0.06, "inOutSine" },
        },
        close = { { 1.03, 0.05, "outQuad" }, { 0.78, 0.11, "inCubic" } },
        -- staggered child: 0 -> 1.08 -> 1
        popIn = { { 1.08, 0.18, "outCubic" }, { 1, 0.12, "inOutSine" } },
        press = { { 0.9, 0.07, "outQuad" } },
        -- gain punch on numbers: 1 -> 1.16 -> 0.98 -> 1
        punch = { { 1.16, 0.07, "outQuad" }, { 0.98, 0.12, "inOutSine" }, { 1, 0.11, "inOutSine" } },
        -- reward reveal: 0 -> 1.3 -> 0.94 -> 1
        reveal = {
            { 1.3, 0.18, "outCubic" },
            { 0.94, 0.12, "inOutSine" },
            { 1, 0.1, "inOutSine" },
        },
    },
    openFrom = 0.62,
    -- legacy spring constants (DepthBar knob only)
    hudFreq = 4,
    hudDamp = 0.8,
    hover = 1.06,
}

-- Live 3D vehicle views (Index, reveal).
T.Light3D.vehicle = {
    ambient = Color3.fromRGB(190, 190, 205),
    color = Color3.fromRGB(255, 250, 240),
    dir = Vector3.new(0.5, -0.7, -1),
}

return T
