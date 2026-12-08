--!strict
-- Settings (monetization-v1 §5, 13 items) in the V2 window: two columns of rows, each row =
-- dark plate with the label (+ a short hint) and a control on the right.
-- Data (store, coder-monetization §4): settings = { Music, SoundEffects (0-100),
-- CameraShake (Auto/Off/Low/Full), LowGraphics (Auto/On/Off), HideOtherBodies,
-- HideOthersEffects, SkipCaseCutscene, FastOpen (client-side until Monetization.Settings has it,
-- see v2/LocalSettings), SlowMoOnGateSmash, DamageNumbers (bool), UIScale
-- (80-120 step 10), ServerAnnouncements (All/MineOnly/Off), Language (Auto/English/Russian) }.
-- Changes: onSet(key, value) -> actions.setSetting (applied locally at once); UI Scale is
-- applied by AppV2. Restore Purchases -> actions.restorePurchases.
-- Motion: rows stagger in down each column (35 ms); controls per components/Controls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Controls = require(script.Parent.Parent.components.Controls)
local Motion = require(script.Parent.Parent.Motion)
local PlateButton = require(script.Parent.Parent.components.PlateButton)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local WindowFrame = require(script.Parent.Parent.components.WindowFrame)
local e = React.createElement

export type Props = {
    settings: { [string]: any },
    unitsWidth: number,
    unitsHeight: number,
    onSet: (key: string, value: any) -> (),
    onRestore: () -> (),
    onClose: () -> (),
}

local WELL = WindowFrame.WELL

-- { key, label, hint, kind, options? }
local ITEMS = {
    { "Music", "MUSIC", "Music volume", "slider" },
    { "SoundEffects", "SOUND EFFECTS", "Crashes, cash, buttons", "slider" },
    {
        "CameraShake",
        "CAMERA SHAKE",
        "On hits and gate smashes",
        "seg",
        { "AUTO", "OFF", "LOW", "FULL" },
        { "Auto", "Off", "Low", "Full" },
    },
    {
        "LowGraphics",
        "LOW GRAPHICS",
        "Fewer particles, more FPS",
        "seg",
        { "AUTO", "ON", "OFF" },
        { "Auto", "On", "Off" },
    },
    { "HideOtherBodies", "HIDE OTHER BODIES", "Other players in the tunnel", "toggle" },
    { "HideOthersEffects", "HIDE OTHERS' EFFECTS", "Their trails and crash FX", "toggle" },
    { "SkipCaseCutscene", "SKIP CASE CUTSCENE", "Straight to the reveal", "toggle" },
    { "FastOpen", "FAST OPEN", "Quick Common / Uncommon opens", "toggle" },
    { "SlowMoOnGateSmash", "SLOW-MO ON GATES", "When you smash a gate", "toggle" },
    { "DamageNumbers", "DAMAGE NUMBERS", "+$ over broken bones", "toggle" },
    {
        "UIScale",
        "UI SCALE",
        "Buttons and text",
        "seg",
        { "80", "90", "100", "110", "120" },
        { 80, 90, 100, 110, 120 },
    },
    {
        "ServerAnnouncements",
        "ANNOUNCEMENTS",
        "Rare pull banners",
        "seg",
        { "ALL", "MINE", "OFF" },
        { "All", "MineOnly", "Off" },
    },
    {
        "Language",
        "LANGUAGE",
        "Game language",
        "seg",
        { "AUTO", "EN", "RU" },
        { "Auto", "English", "Russian" },
    },
    { "restore", "RESTORE PURCHASES", "Re-check your passes", "button" },
}

local function Row(p: {
    item: { any },
    value: any,
    x: number,
    y: number,
    w: number,
    h: number,
    delay: number,
    onSet: (key: string, value: any) -> (),
    onRestore: () -> (),
})
    local G = T.Settings
    local appear = Motion.useAppear(p.delay)
    local it = p.item
    local key, kind = it[1], it[4]
    -- segmented controls: every option >= segMinW wide (tap area >= T.Hit)
    local cw = if kind == "seg" then math.max(G.controlW, #it[5] * G.segMinW + 6) else G.controlW
    local cx = p.w - T.Space.s
    local control: any
    if kind == "slider" then
        control = e(Controls.Slider, {
            value = p.value or 0,
            width = cw,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.fromOffset(cx, p.h / 2),
            ZIndex = 4,
            onChange = function(v: number)
                p.onSet(key, v)
            end,
        })
    elseif kind == "toggle" then
        control = e(Controls.Toggle, {
            value = p.value == true,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.fromOffset(cx, p.h / 2),
            ZIndex = 4,
            onChange = function(v: boolean)
                p.onSet(key, v)
            end,
        })
    elseif kind == "seg" then
        local values = it[6]
        control = e(Controls.Segmented, {
            options = it[5],
            value = table.find(values, p.value) or 1,
            width = cw,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.fromOffset(cx, p.h / 2),
            ZIndex = 4,
            onChange = function(i: number)
                p.onSet(key, values[i])
            end,
        })
    else
        control = e(PlateButton, {
            text = "RESTORE",
            role = "cardName",
            width = cw,
            height = p.h - 2, -- 52: tap target >= 44 pt
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.fromOffset(cx, p.h / 2),
            ZIndex = 4,
            onClick = p.onRestore,
        })
    end
    return e("Frame", {
        BackgroundColor3 = T.Color.pill,
        BackgroundTransparency = 0.2,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(p.x + p.w / 2, p.y + p.h / 2),
        Size = UDim2.fromOffset(p.w, p.h),
        ZIndex = 3,
    }, {
        Sc = e("UIScale", { Scale = appear }),
        C = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
        S = e("UIStroke", {
            Thickness = T.Stroke.ui,
            Color = T.Ink,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }),
        Label = e(StrokeText, {
            text = it[2],
            role = "menuLabel",
            size = Util.fitSize(
                it[2],
                { T.Text.body, T.Text.small },
                T.FontEnum.title,
                p.w - cw - T.Space.l - T.Space.s
            ),
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(T.Space.s, 4),
            Size = UDim2.fromOffset(p.w - cw - T.Space.l, T.Text.body + 6),
            ZIndex = 4,
        }),
        Hint = e(StrokeText, {
            text = it[3],
            role = "blurb",
            font = T.Font.body,
            stroke = 1.5,
            depth = 1,
            gradient = { Color3.fromRGB(190, 200, 245), Color3.fromRGB(160, 170, 220) },
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(T.Space.s, 6 + T.Text.body + 2),
            Size = UDim2.fromOffset(p.w - cw - T.Space.l, T.Text.small + 4),
            ZIndex = 4,
        }),
        Control = control,
    })
end

return function(p: Props)
    local G = T.Settings
    local M = T.Motion
    local pad = T.Space.s
    local colW = (WELL.w - pad * 2 - G.colGap) / 2
    local rowH, gap = G.rowH, G.gap
    local perCol = math.ceil(#ITEMS / 2)
    local used = perCol * rowH + (perCol - 1) * gap
    local y0 = WELL.t + (WELL.h - used) / 2
    local kids: { [string]: any } = {}
    for i, it in ITEMS do
        local col = if i <= perCol then 0 else 1
        local row = if col == 0 then i - 1 else i - perCol - 1
        kids[it[1]] = e(Row, {
            item = it,
            value = p.settings[it[1]],
            x = WELL.l + pad + col * (colW + G.colGap),
            y = y0 + row * (rowH + gap),
            w = colW,
            h = rowH,
            delay = M.childDelay + (row + col * 0.5) * M.stagger,
            onSet = p.onSet,
            onRestore = p.onRestore,
        })
    end
    return e(WindowFrame.Component, {
        icon = "icon_settings",
        title = "SETTINGS",
        subtitle = "MAKE IT YOURS",
        decor = { "icon_settings", "icon_bone" },
        unitsWidth = p.unitsWidth,
        unitsHeight = p.unitsHeight,
        onClose = p.onClose,
    }, kids)
end
