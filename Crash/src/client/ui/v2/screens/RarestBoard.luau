--!strict
-- "RAREST PULL" board (contracts §25): the server record (state.rarestPull) as a compact
-- card on the right side of the hub HUD, under the x2 Cash offer. Gold header plate,
-- rarity-coloured body with the vehicle (mutation + name), the player and "1 IN N".
-- Empty state: "BE THE FIRST!" Slides out with the HUD when a window opens.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Clock = require(script.Parent.Parent.Clock)
local Img = require(script.Parent.Parent.components.Img)
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Props = {
    pull: {
        playerName: string,
        displayName: string,
        rarity: string,
        mutation: string,
        chanceOneIn: number,
    }?,
    Position: any,
}

local BD = T.Board

return function(p: Props)
    local clock = Clock.use()
    local pull = p.pull
    local r = if pull then (T.Rarity[pull.rarity] or T.Rarity.Legendary) else T.Rarity.Common
    local mut = pull and T.Mutation[pull.mutation] or nil
    local headH = 30
    local bodyW = BD.w - T.Space.s * 2
    local name = if pull
        then (if mut then mut.label .. " " else "") .. string.upper(pull.displayName)
        else "BE THE FIRST!"
    local nameSize = Util.fitSize(name, { T.Text.body, T.Text.small }, T.FontEnum.title, bodyW)
    return e("Frame", {
        AnchorPoint = Vector2.new(1, 0),
        Position = p.Position,
        Size = UDim2.fromOffset(BD.w, BD.h),
        BackgroundColor3 = T.Color.white,
    }, {
        C = e("UICorner", { CornerRadius = UDim.new(0, 16) }),
        S = e("UIStroke", {
            Thickness = T.Stroke.ui,
            Color = T.Ink,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }),
        G = e("UIGradient", {
            Color = if pull and pull.mutation == "Rainbow"
                then T.RainbowSeq
                else ColorSequence.new(
                    r.main:Lerp(T.Color.plateBottom, 0.35),
                    r.dark:Lerp(T.Color.plateBottom, 0.5)
                ),
            Rotation = if pull and pull.mutation == "Rainbow" then 0 else 90,
        }),
        Rays = pull and e(Img, {
            image = "fx_rays",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.62, 0),
            Size = UDim2.fromOffset(BD.w * 0.9, BD.w * 0.9),
            ImageColor3 = r.light,
            ImageTransparency = 0.82,
            Rotation = Motion.spin(clock, 10),
            ZIndex = 1,
        }) or nil,
        Head = e("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0),
            Size = UDim2.fromOffset(BD.w - T.Space.xl, headH),
            BackgroundColor3 = T.Color.white,
            ZIndex = 3,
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
            L = e(StrokeText, { text = "RAREST PULL", role = "tag", optical = true, ZIndex = 2 }),
        }),
        Name = e(StrokeText, {
            text = name,
            size = nameSize,
            stroke = T.TextRole.cardName.stroke,
            depth = T.TextRole.cardName.depth,
            optical = true,
            gradient = if mut then mut.grad elseif pull then r.grad else T.Grad.white,
            Position = UDim2.fromOffset(T.Space.s, headH / 2 + T.Space.xs),
            Size = UDim2.fromOffset(bodyW, 28),
            ZIndex = 3,
        }),
        Who = e(StrokeText, {
            text = if pull then pull.playerName else "Open a Legendary case",
            role = "blurb",
            font = T.Font.body,
            Position = UDim2.fromOffset(T.Space.s, headH / 2 + T.Space.xs + 30),
            Size = UDim2.fromOffset(bodyW, 20),
            ZIndex = 3,
        }),
        Odds = pull and e(StrokeText, {
            text = "1 IN " .. Util.commas(pull.chanceOneIn),
            role = "price",
            optical = true,
            gradient = T.Grad.gold,
            Position = UDim2.fromOffset(T.Space.s, headH / 2 + T.Space.xs + 52),
            Size = UDim2.fromOffset(bodyW, 28),
            ZIndex = 3,
        }) or nil,
    })
end
