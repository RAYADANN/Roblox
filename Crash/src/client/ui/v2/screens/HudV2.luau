--!strict
-- Main HUD (style V2): left 2 x 4 menu grid (equal cells), Settings as a compact corner
-- button top-right, x2 Cash boost offer on the right with its Robux price chip centred
-- under the button. The currency bar is a separate layer (TopBarV2) so it stays visible
-- above open windows. When a window is open (`hidden`), the side clusters slide out so
-- they never sit under or over the window.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Clock = require(script.Parent.Parent.Clock)
local Icon = require(script.Parent.Parent.components.Icon)
local Images = require(script.Parent.Parent.Images)
local Img = require(script.Parent.Parent.components.Img)
local MenuButton = require(script.Parent.Parent.components.MenuButton)
local Motion = require(script.Parent.Parent.Motion)
local RarestBoard = require(script.Parent.RarestBoard)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Badge = { text: string, new: boolean? }

export type Props = {
    hidden: boolean?,
    boost: { endsAt: number, mult: number? }?, -- active x2 Cash boost (server time)
    boostPrice: number?,
    onOpen: (id: string) -> (),
    badges: { [string]: Badge }?,
    rarestPull: any?,
}

local MENU = {
    { id = "Shop", icon = "icon_shop", label = "SHOP" },
    { id = "Cases", icon = "icon_cases", label = "CASES" },
    { id = "Garage", icon = "icon_garage", label = "GARAGE" },
    { id = "Index", icon = "icon_index", label = "INDEX" },
    { id = "Rebirth", icon = "icon_rebirth", label = "REBIRTH" },
    { id = "Daily", icon = "icon_daily", label = "DAILY" },
    { id = "Rewards", icon = "icon_rewards", label = "REWARDS" },
    { id = "Weekly", icon = "icon_weekly", label = "WEEKLY" },
}

local A = T.Art.button
local H = T.Hud
local ROWS = math.ceil(#MENU / H.cols)
local GRID_W = H.cols * H.cellW + (H.cols - 1) * H.gapX
local GRID_H = ROWS * H.cellH + (ROWS - 1) * H.gapY
local GRID_TOP = T.BaseHeight / 2 + H.centerOffsetY - GRID_H / 2 -- shared top line (menu + offer)
-- offer block height (button art + chip overlap) -> the board sits under it; its header
-- plate straddles the board top, so the gap is measured to the plate.
local OFFER_H = T.Offer.width / A.aspect * A.bodyBottom - T.Offer.chipOverlap + T.Offer.chipH
local BOARD_TOP = GRID_TOP + OFFER_H + T.Space.l

-- x2 Cash offer. Icon breaks out on the left, centred on the button face; price chip is
-- centred under the button and overlaps its body by Offer.chipOverlap.
local function fmtTime(sec: number): string
    sec = math.max(0, math.floor(sec))
    local h = sec // 3600
    local m = (sec % 3600) // 60
    if h > 0 then
        return string.format("%d:%02d:%02d", h, m, sec % 60)
    end
    return string.format("%d:%02d", m, sec % 60)
end

local function BoostButton(p: {
    Position: any,
    onClick: () -> (),
    boost: { endsAt: number, mult: number? }?,
    price: number,
})
    local O = T.Offer
    local clock = Clock.use()
    local pressM = Motion.usePress({ onClick = p.onClick })
    local press = pressM.scale
    local active = p.boost ~= nil and p.boost.endsAt > workspace:GetServerTimeNow()
    local w = O.width
    local h = w / A.aspect
    local faceTop, faceBottom = h * A.faceTop, h * A.faceBottom
    local faceCY = (faceTop + faceBottom) / 2
    local iconX = O.iconInset
    local textL = iconX + O.iconBox / 2 - T.Space.xs -- text starts where the icon's painted edge ends
    local chipRole = T.TextRole.price
    local chipText = tostring(p.price)
    local chipTextW = Util.textWidth(chipText, chipRole.size, T.FontEnum.title)
        + chipRole.stroke * 2
    local chipW = O.chipPadX * 2 + O.chipIcon + T.Space.xxs + chipTextW
    local chipTop = h * A.bodyBottom - O.chipOverlap
    local artProps = Images.props("btn_green")
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0),
        Position = p.Position,
        Size = UDim2.fromOffset(w, chipTop + O.chipH),
    }, {
        -- the one main action on the hub: heartbeat synced with the shine sweep (not a
        -- constant sine pulse), squash/jelly on press
        Pulse = e("UIScale", {
            Scale = React.joinBindings({ Motion.heartbeat(clock), press })
                :map(function(v: { number })
                    return v[1] * v[2]
                end),
        }),
        Rays = e(Img, {
            image = "fx_rays",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(iconX, faceCY),
            Size = UDim2.fromOffset(O.iconBox * 1.6, O.iconBox * 1.6),
            ImageColor3 = Color3.fromRGB(200, 255, 120),
            ImageTransparency = 0.35,
            Rotation = Motion.spin(clock, 20),
            ZIndex = 1,
        }),
        Button = e(
            "ImageButton",
            Util.merge(artProps, {
                AutoButtonColor = false,
                BackgroundTransparency = 1,
                ScaleType = Enum.ScaleType.Stretch,
                Size = UDim2.fromOffset(w, h),
                ZIndex = 2,
            }, pressM.events),
            {
                -- shine sweep clipped to the button art (same image, white, moving gradient band)
                Shine = e(
                    "ImageLabel",
                    Util.merge(artProps, {
                        BackgroundTransparency = 1,
                        ScaleType = Enum.ScaleType.Stretch,
                        Size = UDim2.fromScale(1, 1),
                        ImageColor3 = Color3.new(1, 1, 1),
                        ZIndex = 3,
                    }),
                    {
                        G = e("UIGradient", {
                            Rotation = 20,
                            Transparency = T.Motion.shineSeq,
                            Offset = Motion.shine(clock),
                        }),
                    }
                ),
                Text = e(StrokeText, {
                    -- active: live countdown (tap = extend)
                    text = if active and p.boost
                        then clock:map(function()
                            return fmtTime(p.boost.endsAt - workspace:GetServerTimeNow())
                        end)
                        else "x2 CASH",
                    gradient = if active then T.Grad.gold else nil,
                    role = "offer",
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.fromOffset(textL, faceCY),
                    Size = UDim2.fromOffset(w - textL - T.Space.s, faceBottom - faceTop),
                    ZIndex = 4,
                }),
            }
        ),
        Icon = e(Icon, {
            image = "icon_x2cash",
            size = O.iconBox,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(iconX, faceCY),
            Rotation = -10,
            ZIndex = 5,
        }),
        -- Robux price chip, centred under the button
        Price = e("Frame", {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromOffset(w / 2, chipTop),
            Size = UDim2.fromOffset(chipW, O.chipH),
            BackgroundColor3 = T.Color.white,
            ZIndex = 6,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
            S = e("UIStroke", {
                Thickness = T.Stroke.ui,
                Color = T.Ink,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            }),
            G = e(
                "UIGradient",
                { Color = ColorSequence.new(T.Color.chipTop, T.Color.chipBottom), Rotation = 90 }
            ),
            Robux = e(Icon, {
                image = "icon_robux",
                size = O.chipIcon,
                fill = true,
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, O.chipPadX, 0.5, 0),
                ZIndex = 2,
            }),
            L = e(StrokeText, {
                text = chipText,
                role = "price",
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -O.chipPadX, 0.5, 0),
                Size = UDim2.new(0, chipTextW, 1, 0),
                ZIndex = 3,
            }),
        }),
    })
end

return function(p: Props)
    -- clusters slide out fast (ease-in) when a window opens, and back with a small
    -- overshoot, staggered menu -> offer -> settings
    local M = T.Motion
    local slide, slideAnim = Motion.useValue(if p.hidden then 1 else 0)
    local slide2, slideAnim2 = Motion.useValue(if p.hidden then 1 else 0)
    local first = React.useRef(true)
    React.useEffect(function()
        if first.current then
            first.current = false
            return
        end
        if p.hidden then
            slideAnim.to(1, M.dur.hudOut, "inCubic")
            slideAnim2.to(1, M.dur.hudOut, "inCubic", 0.03)
        else
            slideAnim.to(0, M.dur.hudIn, "outBackSoft", 0.06)
            slideAnim2.to(0, M.dur.hudIn, "outBackSoft", 0.06 + M.stagger * 2)
        end
    end, { p.hidden })

    local buttons = {}
    local badges = p.badges or {}
    for i, m in MENU do
        local b = badges[m.id]
        buttons[m.id] = e(MenuButton, {
            icon = m.icon,
            label = m.label,
            badge = if b then b.text else nil,
            badgeColor = if b and b.new then T.Color.badgeNew else nil,
            phase = i * 0.7,
            LayoutOrder = i,
            onClick = function()
                p.onOpen(m.id)
            end,
        })
    end
    buttons.Grid = e("UIGridLayout", {
        CellSize = UDim2.fromOffset(H.cellW, H.cellH),
        CellPadding = UDim2.fromOffset(H.gapX, H.gapY),
        FillDirectionMaxCells = H.cols,
        SortOrder = Enum.SortOrder.LayoutOrder,
    })
    local TB = T.TopBar
    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
    }, {
        Menu = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = slide:map(function(v: number)
                return UDim2.new(0, H.margin - H.hideOffset * v, 0.5, H.centerOffsetY)
            end),
            Size = UDim2.fromOffset(GRID_W, GRID_H),
        }, buttons),
        Settings = e(MenuButton, {
            icon = "icon_settings",
            compact = true,
            phase = 0,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = slide2:map(function(v: number)
                return UDim2.new(1, -H.margin + H.hideOffset * v, 0, TB.y + TB.pillH / 2)
            end),
            onClick = function()
                p.onOpen("Settings")
            end,
        }),
        Boost = e(BoostButton, {
            boost = p.boost,
            price = p.boostPrice or 3,
            Position = slide2:map(function(v: number)
                return UDim2.new(
                    1,
                    -H.margin + H.hideOffset * 1.2 * v,
                    0.5,
                    GRID_TOP - T.BaseHeight / 2
                )
            end),
            onClick = function()
                p.onOpen("Boost")
            end,
        }),
        -- server record under the offer (offer block = button + chip; board top = its bottom + gap)
        Rarest = e(RarestBoard, {
            pull = p.rarestPull,
            Position = slide2:map(function(v: number)
                return UDim2.new(
                    1,
                    -H.margin + H.hideOffset * 1.2 * v,
                    0.5,
                    BOARD_TOP - T.BaseHeight / 2
                )
            end),
        }),
    })
end
