--!strict
-- Тайминг вылета (GDD 4.2): полоса с бегунком, зелёная и жёлтая зоны из state.timing.
-- Нажатие обрабатывает кодер (тап в любом месте / пробел / ЛКМ / A) — полоса ввод не перехватывает.
-- timing.pos меняется каждый кадр: бегунок двигается через binding, без перерисовки компонента.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Locale = require(script.Parent.Parent.i18n.Locale)
local React = require(ReplicatedStorage.Packages.React)
local StoreContext = require(script.Parent.Parent.store.StoreContext)
local Text = require(script.Parent.Parent.components.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)
local useInputKind = require(script.Parent.Parent.hooks.useInputKind)
local useMotor = require(script.Parent.Parent.hooks.useMotor)

local e = React.createElement

local BAR_W = 640
local BAR_H = 40

local function zone(from: number, to: number, color: Color3, z: number)
    return e("Frame", {
        BorderSizePixel = 0,
        BackgroundColor3 = color,
        Position = UDim2.fromScale(math.clamp(from, 0, 1), 0),
        Size = UDim2.fromScale(math.clamp(to - from, 0, 1), 1),
        ZIndex = z,
    })
end

local function TimingBar(_props: {})
    local ctx = StoreContext.useCtx()
    local t = StoreContext.useSelector(function(s: Types.State)
        local tm = s.timing
        if not tm then
            return { visible = false, gf = 0, gt = 0, yf = 0, yt = 0 }
        end
        return {
            visible = tm.visible,
            gf = tm.greenFrom,
            gt = tm.greenTo,
            yf = tm.yellowFrom,
            yt = tm.yellowTo,
        }
    end)
    local pos, setPos = React.useBinding(0)
    local appear, motor = useMotor(0)
    local kind = useInputKind()

    React.useEffect(function()
        local function upd(s: Types.State)
            if s.timing then
                setPos(math.clamp(s.timing.pos, 0, 1))
            end
        end
        upd(ctx.store.get())
        return ctx.store.subscribe(upd)
    end, { ctx.store })

    React.useEffect(function()
        motor:spring(if t.visible then 1 else 0, 6, 0.7)
    end, { t.visible })

    if not t.visible then
        return nil
    end

    local hintKey = if kind == "touch"
        then "timing_hint_touch"
        elseif kind == "pad" then "timing_hint_pad"
        else "timing_hint_kbm"

    -- Нижняя треть экрана: центр остаётся свободным для кадра удара.
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -Theme.Space.xl),
        Size = UDim2.fromOffset(BAR_W, BAR_H + 2 * (Theme.Text.h2 + 8) + Theme.Space.s),
    }, {
        Max = e("UISizeConstraint", { MaxSize = Vector2.new(BAR_W, math.huge) }),
        Scale = e("UIScale", {
            Scale = appear:map(function(v: number)
                return 0.85 + 0.15 * v
            end),
        }),
        Title = e(Text, {
            size = "h2",
            text = Locale.t("timing_title"),
            boxSize = UDim2.new(1, 0, 0, Theme.Text.h2 + 8),
        }),
        Track = e("Frame", {
            Position = UDim2.fromOffset(0, Theme.Text.h2 + 8 + Theme.Space.xs),
            Size = UDim2.new(1, 0, 0, BAR_H),
            BackgroundColor3 = Theme.Color.panel,
            BackgroundTransparency = 0.1,
            ClipsDescendants = false,
        }, {
            Stroke = e("UIStroke", {
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                Thickness = 3,
                Color = Theme.Color.textStroke,
            }),
            Yellow = zone(t.yf, t.yt, Theme.Color.ok, 2),
            Green = zone(t.gf, t.gt, Theme.Color.good, 3),
            Marker = e("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = pos:map(function(p: number)
                    return UDim2.fromScale(p, 0.5)
                end),
                Size = UDim2.new(0, 10, 1, 20),
                BackgroundColor3 = Theme.Color.text,
                BorderSizePixel = 0,
                ZIndex = 5,
            }, {
                Stroke = e("UIStroke", {
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                    Thickness = 2,
                    Color = Theme.Color.textStroke,
                }),
            }),
        }),
        Hint = e(Text, {
            size = "h2",
            color = Theme.Color.text,
            text = Locale.t(hintKey),
            position = UDim2.fromOffset(0, Theme.Text.h2 + 8 + BAR_H + Theme.Space.s),
            boxSize = UDim2.new(1, 0, 0, Theme.Text.h2 + 8),
        }),
    })
end

return TimingBar
