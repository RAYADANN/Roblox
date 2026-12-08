--!strict
-- Server-wide announcement banner (contracts §25: Legendary and above, Exclusive, any
-- Rainbow). New entries of state.rarePulls queue up and drop in one at a time under the
-- top bar: rarity-coloured ribbon (rainbow for Rainbow), sunburst behind, two lines
-- "<PLAYER> PULLED A <RARITY>!" / "<MUTATION> <VEHICLE>", "1 IN N" chip. Holds
-- Tokens.Banner.hold seconds, then slides back up. Entries present at mount are not shown.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Clock = require(script.Parent.Parent.Clock)
local Img = require(script.Parent.Parent.components.Img)
local Pill = require(script.Parent.Parent.components.Pill)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local useSpring = require(script.Parent.Parent.useSpring)
local e = React.createElement

export type Pull = {
    playerName: string,
    displayName: string,
    rarity: string,
    mutation: string,
    chanceOneIn: number,
}

-- paused: a case-opening cutscene is playing (own pull would spoil the reveal) — new entries
-- queue and drop in after it; a banner already showing is hidden meanwhile.
export type Props = { pulls: { Pull }, paused: boolean? }

local B = T.Banner

local function Ribbon(p: { pull: Pull, slide: any })
    local clock = Clock.use()
    local pull = p.pull
    local r = T.Rarity[pull.rarity] or T.Rarity.Legendary
    local rainbow = pull.mutation == "Rainbow"
    local mut = T.Mutation[pull.mutation]
    local line1 = string.upper(pull.playerName)
        .. " PULLED "
        .. (if string.find(r.label, "^[AEIOU]") then "AN " else "A ")
        .. r.label
        .. "!"
    local line2 = (if mut then mut.label .. " " else "") .. string.upper(pull.displayName)
    local chip = "1 IN " .. Util.commas(pull.chanceOneIn)
    local chipW = Pill.width(chip, "tag", T.Space.xs)
    local textW = B.w - chipW - T.Space.l * 2 - T.Space.s
    local l2Size =
        Util.fitSize(line2, { T.Text.h2, T.Text.body, T.Text.small }, T.FontEnum.title, textW)
    return e("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = p.slide:map(function(v: number)
            return UDim2.new(0.5, 0, 0, B.y - (1 - v) * (B.y + B.h + 20))
        end),
        Size = UDim2.fromOffset(B.w, B.h),
        BackgroundColor3 = T.Color.white,
        ZIndex = 60,
    }, {
        C = e("UICorner", { CornerRadius = UDim.new(0, 18) }),
        S = e("UIStroke", {
            Thickness = T.Stroke.card,
            Color = T.Ink,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }),
        G = e("UIGradient", {
            Color = if rainbow then T.RainbowSeq else ColorSequence.new(r.main, r.dark),
            Rotation = if rainbow then 0 else 90,
            Offset = if rainbow
                then clock:map(function(t: number)
                    return Vector2.new(math.sin(t * 1.5) * 0.25, 0)
                end)
                else nil,
        }),
        Rays = e(Img, {
            image = "fx_rays",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(B.w * 0.9, B.w * 0.9),
            ImageColor3 = T.Color.white,
            ImageTransparency = 0.8,
            Rotation = clock:map(function(t: number)
                return (t * 20) % 360
            end),
            ZIndex = 1,
        }, { Clip = e("UICorner", { CornerRadius = UDim.new(0, 18) }) }),
        Rim = e("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(5, 5),
            Size = UDim2.new(1, -10, 1, -10),
            ZIndex = 2,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(0, 13) }),
            S = e("UIStroke", { Thickness = 2.5, Color = r.light, Transparency = 0.2 }),
        }),
        L1 = e(StrokeText, {
            text = line1,
            role = "tag",
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(T.Space.l, 6),
            Size = UDim2.fromOffset(textW, 20),
            ZIndex = 3,
        }),
        L2 = e(StrokeText, {
            text = line2,
            size = l2Size,
            stroke = T.TextRole.cardName.stroke,
            depth = T.TextRole.cardName.depth,
            optical = true,
            -- on a rainbow ribbon the rainbow text gradient would vanish: white there
            gradient = if rainbow then T.Grad.white elseif mut then mut.grad else r.grad,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(T.Space.l, 26),
            Size = UDim2.fromOffset(textW, 28),
            ZIndex = 3,
        }),
        Chip = e(Pill.Component, {
            text = chip,
            colors = { T.Color.pill, T.Color.pill },
            textGradient = T.Grad.gold,
            height = 28,
            padX = T.Space.xs,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -T.Space.l, 0.5, 0),
            ZIndex = 3,
        }),
    })
end

return function(p: Props)
    local seen = React.useRef(nil :: { [any]: boolean }?)
    local queue = React.useRef({} :: { Pull })
    local current, setCurrent = React.useState(nil :: Pull?)
    local slide, springSlide, setSlide = useSpring(0)

    if seen.current == nil then
        local s = {}
        for _, x in p.pulls do
            s[x] = true -- already there when the UI mounted: not news
        end
        seen.current = s
    end

    local function nextUp()
        local q = queue.current
        if #q == 0 then
            setCurrent(nil)
            return
        end
        local item = table.remove(q, 1)
        setSlide(0)
        setCurrent(item)
        springSlide(1, 3, 0.6)
    end

    React.useEffect(function()
        local s = seen.current :: { [any]: boolean }
        local added = false
        for _, x in p.pulls do
            if not s[x] then
                s[x] = true
                table.insert(queue.current, x)
                added = true
            end
        end
        if added and current == nil and not p.paused then
            nextUp()
        end
    end, { p.pulls })

    React.useEffect(function()
        if not p.paused and current == nil and #queue.current > 0 then
            nextUp()
        end
    end, { p.paused })

    React.useEffect(function()
        if current == nil then
            return
        end
        local th = task.delay(B.hold, function()
            springSlide(0, 3.5, 1)
            task.wait(0.45)
            nextUp()
        end)
        return function()
            task.cancel(th)
        end
    end, { current })

    if current == nil or p.paused then
        return nil
    end
    return e(Ribbon, { pull = current, slide = slide })
end
