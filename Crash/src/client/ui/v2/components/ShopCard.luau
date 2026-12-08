--!strict
-- Robux shop card (Passes / Cash / Boosts / Cosmetics, and the small Featured cards).
-- Same card language as the Case Shop (ink frame, rarity card art by colour key, bevel,
-- rays + glow behind a painted icon that breaks out of the top edge), outlined name,
-- 2-line description (or the cash amount), ribbon on the top-right corner, yellow Robux
-- stud button overlapping the bottom edge, or a green OWNED plate for owned passes.
-- Geometry (Tokens.Shop), bottom-up: button face at h - 6, description above the button
-- studs, name above the description, icon centred in what is left (breaks out by ~12).
-- Motion: staggered pop-in with a counter-rotation landing; hover = 1.04 + brighter rays.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BuyButton = require(script.Parent.BuyButton)
local Catalog = require(script.Parent.Parent.Catalog)
local Clock = require(script.Parent.Parent.Clock)
local Icon = require(script.Parent.Icon)
local Img = require(script.Parent.Img)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Pill)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Props = {
    item: any, -- state.shopCatalog item (key, name, description, robux, badge, configured)
    width: number,
    height: number,
    price: number,
    owned: boolean?,
    amount: string?, -- cash packs: "$12,500"
    note: string?, -- small line under the name instead of desc (e.g. "ACTIVE 12:41")
    equipped: boolean?,
    appearDelay: number,
    index: number,
    Position: UDim2?,
    ZIndex: number?,
    onBuy: () -> (),
    onEquip: (() -> ())?, -- owned cosmetics: tap OWNED to equip
}

local function Ribbon(p: { text: string, x: number, z: number })
    local role = T.TextRole.tag
    local w = Util.textWidth(p.text, role.size, T.FontEnum.title) + T.Space.m
    return e(Pill.Component, {
        text = p.text,
        colors = { Color3.fromRGB(255, 92, 92), Color3.fromRGB(196, 20, 44) },
        width = w,
        height = T.Shop.ribbonH,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromOffset(p.x, -T.Space.xs),
        Rotation = 6,
        ZIndex = p.z,
    })
end

return function(p: Props)
    local S = T.Shop
    local C = T.Card
    local M = T.Motion
    local clock = Clock.use()
    local w, h = p.width, p.height
    local look = Catalog.look(p.item)
    local r = T.Rarity[T.ShopColor[look.color] or "Uncommon"]
    local soon = p.item.configured == false -- product id not set yet: disabled "SOON" button
    local appear = Motion.useAppear(p.appearDelay)
    local tilt, tiltAnim = Motion.useValue(-6)
    local hov, hovAnim = Motion.useValue(0)
    React.useEffect(function()
        tiltAnim.to(0, M.dur.pop + 0.06, "outBack", p.appearDelay)
    end, {})

    local above, _ = BuyButton.extents(S.buttonW)
    local faceY = h - C.buttonDrop
    local studTop = faceY - above
    local descH = T.Text.small * 2 + T.Space.xxs
    local descTop = studTop - T.Space.xxs - descH
    local nameTop = descTop - C.nameH
    local iconCY = nameTop / 2 - T.Space.xxs
    local name = string.upper(p.item.name)
    local nameSize = Util.fitSize(
        name,
        { T.Text.h2, T.Text.body, T.Text.small },
        T.FontEnum.title,
        w - C.pad * 2
    )

    return e("Frame", {
        BackgroundTransparency = 1,
        Position = p.Position,
        Size = UDim2.fromOffset(w, h),
        ZIndex = p.ZIndex,
        [React.Event.MouseEnter] = function()
            hovAnim.to(1, M.dur.hover, "outBackSoft")
        end,
        [React.Event.MouseLeave] = function()
            hovAnim.to(0, M.dur.hoverOut, "outCubic")
        end,
    }, {
        Pop = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(1, 1),
            Rotation = tilt,
        }, {
            S = e("UIScale", {
                Scale = React.joinBindings({ appear, hov }):map(function(v: { number })
                    return math.max(0, v[1]) * (1 + 0.04 * v[2])
                end),
            }),
            Card = e("Frame", {
                BackgroundColor3 = r.dark,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 1,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(0, C.radius) }),
                S = e("UIStroke", {
                    Thickness = T.Stroke.card,
                    Color = T.Ink,
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                }),
                Art = e(Img, {
                    image = r.card,
                    ScaleType = Enum.ScaleType.Crop,
                    Position = UDim2.fromOffset(4, 4),
                    Size = UDim2.new(1, -8, 1, -8),
                    ZIndex = 1,
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(0, C.radius - 4) }),
                    Shade = e("Frame", {
                        BackgroundColor3 = r.dark,
                        BorderSizePixel = 0,
                        AnchorPoint = Vector2.new(0, 1),
                        Position = UDim2.fromScale(0, 1),
                        Size = UDim2.new(1, 0, 1, -(nameTop - T.Space.xs)),
                        ZIndex = 2,
                    }, {
                        C = e("UICorner", { CornerRadius = UDim.new(0, C.radius - 4) }),
                        G = e("UIGradient", {
                            Rotation = 90,
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 1),
                                NumberSequenceKeypoint.new(0.3, 0.2),
                                NumberSequenceKeypoint.new(1, 0.05),
                            }),
                        }),
                    }),
                }),
                Bevel = e("Frame", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(5, 5),
                    Size = UDim2.new(1, -10, 1, -10),
                    ZIndex = 3,
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(0, C.radius - 5) }),
                    S = e("UIStroke", { Thickness = 2.5, Color = r.light, Transparency = 0.25 }),
                }),
            }),
            Rays = e(Img, {
                image = "fx_rays",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(w / 2, iconCY),
                Size = UDim2.fromOffset(S.iconBox * 1.7, S.iconBox * 1.7),
                ImageColor3 = T.Color.white,
                ImageTransparency = hov:map(function(v: number)
                    return 0.4 - 0.3 * v
                end),
                Rotation = Motion.spin(clock, 14, p.index * 25),
                ZIndex = 4,
            }),
            Glow = e(Img, {
                image = "fx_glow",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(w / 2, iconCY),
                Size = UDim2.fromOffset(S.iconBox * 1.2, S.iconBox * 1.2),
                ImageColor3 = r.light,
                ImageTransparency = 0.15,
                ZIndex = 5,
            }),
            Icon = e(Icon, {
                image = look.icon,
                size = S.iconBox,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(w / 2, iconCY),
                Rotation = hov:map(function(v: number)
                    return -6 * v
                end),
                ZIndex = 6,
            }),
            Big = look.big
                    and e(StrokeText, {
                        text = look.big,
                        role = "featureName",
                        gradient = T.Grad.gold,
                        -- badge sits on the icon's lower right, its box (incl. depth) always
                        -- ends above the name line (B11)
                        AnchorPoint = Vector2.new(0.5, 1),
                        Position = UDim2.fromOffset(
                            w / 2 + S.iconBox * 0.42,
                            math.min(
                                iconCY + S.iconBox * 0.3 + (T.Text.h1 + T.Space.xs) / 2,
                                nameTop - T.TextRole.featureName.depth - T.Space.xxs
                            )
                        ),
                        Size = UDim2.fromOffset(S.iconBox, T.Text.h1 + T.Space.xs),
                        Rotation = -10,
                        ZIndex = 7,
                    })
                or nil,
            Ribbon = (p.item.badge and not p.owned)
                    and e(Ribbon, { text = string.upper(p.item.badge), x = w + T.Space.xs, z = 9 })
                or nil,
            Name = e(StrokeText, {
                text = name,
                size = nameSize,
                stroke = T.TextRole.cardName.stroke,
                depth = T.TextRole.cardName.depth,
                Position = UDim2.fromOffset(C.pad, nameTop),
                Size = UDim2.fromOffset(w - C.pad * 2, C.nameH),
                ZIndex = 8,
            }),
            Desc = if p.amount
                then e(StrokeText, {
                    text = p.amount,
                    role = "cardName",
                    gradient = T.Grad.cash,
                    optical = true,
                    Position = UDim2.fromOffset(C.pad, descTop),
                    Size = UDim2.fromOffset(w - C.pad * 2, descH),
                    ZIndex = 8,
                })
                else e(StrokeText, {
                    text = p.note or look.short or p.item.description,
                    role = "blurb",
                    font = T.Font.body,
                    wrapped = true,
                    gradient = if p.note then T.Grad.gold else { r.light, r.light },
                    Position = UDim2.fromOffset(C.pad, descTop),
                    Size = UDim2.fromOffset(w - C.pad * 2, descH),
                    ZIndex = 8,
                }),
            Buy = if p.owned
                then e(if p.onEquip and not p.equipped then "TextButton" else "Frame", {
                    Text = if p.onEquip and not p.equipped then "" else nil,
                    BackgroundTransparency = 1,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromOffset(w / 2, faceY),
                    Size = UDim2.fromOffset(S.buttonW - T.Space.m, S.ownedH),
                    ZIndex = 10,
                    [React.Event.Activated] = if p.onEquip and not p.equipped
                        then p.onEquip
                        else nil,
                }, {
                    P = e(Pill.Component, {
                        text = if p.equipped
                            then "EQUIPPED"
                            elseif p.onEquip then "EQUIP"
                            else "OWNED",
                        role = "price",
                        colors = { Color3.fromRGB(150, 255, 90), T.Color.greenDark },
                        width = S.buttonW - T.Space.m,
                        height = S.ownedH,
                        ZIndex = 10,
                    }),
                })
                else e(BuyButton.Component, {
                    art = "btn_yellow",
                    icon = if soon then nil else "icon_robux",
                    text = if soon then "SOON" else Util.commas(p.price),
                    disabled = soon,
                    width = S.buttonW,
                    faceCenter = Vector2.new(w / 2, faceY),
                    ZIndex = 10,
                    onClick = p.onBuy,
                }),
        }),
    })
end
