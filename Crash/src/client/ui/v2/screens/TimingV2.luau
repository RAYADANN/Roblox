--!strict
-- Launch timing (GDD 4.2, contracts §5 timing / timingResult), V2 style, code-drawn.
--   Bar (phase Riding/Timing while state.timing.visible): a big ink-outlined track in the
--   bottom third (the centre stays free for the launch shot): dark MISS ends, a gold GOOD band,
--   a green PERFECT band with a shine, zone words printed on the bands, a white needle with a
--   glow that follows timing.pos (binding, no re-render at 60 Hz). Title "HIT THE GREEN!" and
--   an input hint chip (TAP ANYWHERE / SPACE OR CLICK / PRESS A). On the first run a pointer
--   bounces over the green band (onboarding).
--   Press (timingResult set while the bar is up): the needle freezes where it was pressed, the
--   track flashes in the result colour and punches 1 -> 1.08 -> 1, a burst fires at the needle.
--   Feedback (phases Riding/Timing/Flying): the result word stamps in above the bar and leaves
--   after 1.1 s: PERFECT! (green, burst), GOOD! (gold), MISSED! (red, smaller).
-- Input is never captured here: the coder's tap / Space / click / A handler presses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Arrow = require(script.Parent.Parent.components.Arrow)
local Burst = require(script.Parent.Parent.components.Burst)
local Clock = require(script.Parent.Parent.Clock)
local InkPanel = require(script.Parent.Parent.components.InkPanel)
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local Stamp = require(script.Parent.Parent.components.Stamp)
local StoreContext = require(script.Parent.Parent.Parent.store.StoreContext)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local useInputKind = require(script.Parent.Parent.Parent.hooks.useInputKind)
local e = React.createElement

local TM = T.Timing

local RESULT = {
    Perfect = {
        word = "PERFECT!",
        grad = { Color3.fromRGB(200, 255, 150), T.Color.green },
        size = 54,
    },
    Good = { word = "GOOD!", grad = T.Grad.gold, size = 54 },
    Miss = { word = "MISSED!", grad = T.Grad.red, size = 34 },
}
local ZONE_COLOR = {
    Perfect = T.Color.green,
    Good = Color3.fromRGB(255, 196, 40),
    Miss = Color3.fromRGB(255, 70, 70),
}

local function band(from: number, to: number, cols: { Color3 }, z: number, kids: any?)
    return e("Frame", {
        BorderSizePixel = 0,
        BackgroundColor3 = T.Color.white,
        Position = UDim2.fromScale(math.clamp(from, 0, 1), 0),
        Size = UDim2.fromScale(math.clamp(to - from, 0, 1), 1),
        ZIndex = z,
    }, {
        G = e("UIGradient", { Color = ColorSequence.new(cols[1], cols[2]), Rotation = 90 }),
        Kids = kids and e(React.Fragment, nil, kids) or nil,
    })
end

local function bandWord(text: string, widthUnits: number, z: number)
    local w = Util.textWidth(text, T.TextRole.tag.size, T.FontEnum.title) + 8
    if w > widthUnits - 4 then
        return nil
    end
    return e(StrokeText, {
        text = text,
        role = "tag",
        optical = true,
        Size = UDim2.fromScale(1, 1),
        ZIndex = z,
    })
end

export type BarProps = { unitsWidth: number, unitsHeight: number, tutorial: boolean? }

local function Bar(p: BarProps)
    local ctx = StoreContext.useCtx()
    local clock = Clock.use()
    local kind = useInputKind()
    local M = T.Motion
    local t = StoreContext.useSelector(function(s: any)
        local tm = s.timing
        return {
            gf = tm and tm.greenFrom or 0.45,
            gt = tm and tm.greenTo or 0.55,
            yf = tm and tm.yellowFrom or 0.3,
            yt = tm and tm.yellowTo or 0.7,
            result = s.timingResult,
        }
    end)
    local pos, setPos = React.useBinding(0)
    local frozen = React.useRef(nil :: number?)
    React.useEffect(function()
        local function upd(s: any)
            if s.timing and frozen.current == nil then
                local v = math.clamp(s.timing.pos or 0, 0, 1)
                if s.timingResult ~= nil then
                    frozen.current = v -- pressed: the needle stays where it hit
                end
                setPos(v)
            end
        end
        upd(ctx.store.get())
        return ctx.store.subscribe(upd)
    end, { ctx.store })

    -- enter: rise + pop; press: punch + flash in the result colour
    local rise, riseAnim = Motion.useValue(140)
    local pop = Motion.useAppear(0, M.seq.popIn)
    local punch, punchAnim = Motion.useValue(1)
    local flash, flashAnim = Motion.useValue(1)
    React.useEffect(function()
        riseAnim.to(0, M.dur.open, "outBackSoft")
    end, {})
    local result = t.result
    React.useEffect(function()
        if result then
            punchAnim.play({
                { 1.08, 0.07, "outQuad" },
                { 0.98, 0.1, "inOutSine" },
                { 1, 0.1, "inOutSine" },
            })
            flashAnim.set(0)
            flashAnim.to(1, 0.45, "outCubic")
        end
    end, { result or "" })

    local W, H = TM.w, TM.h
    local cx = p.unitsWidth / 2
    local trackY = p.unitsHeight - TM.bottom - H / 2
    local hint = if kind == "touch"
        then "TAP ANYWHERE"
        elseif kind == "pad" then "PRESS  A"
        else "SPACE  OR  CLICK"
    local hintW = Util.textWidth(hint, T.TextRole.subtitle.size, T.FontEnum.title)
        + 2 * T.Space.s
        + 6
    local rc = if result then ZONE_COLOR[result] else T.Color.white
    local gW = (t.gt - t.gf) * W
    local yLW = (t.gf - t.yf) * W
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = rise:map(function(y: number)
            return UDim2.fromOffset(cx, trackY + y)
        end),
        Size = UDim2.fromOffset(W, H),
        ZIndex = 30,
    }, {
        S = e("UIScale", {
            Scale = React.joinBindings({ pop, punch }):map(function(v: { number })
                return v[1] * v[2]
            end),
        }),
        Title = e(StrokeText, {
            text = if p.tutorial then "TAP WHEN THE NEEDLE IS GREEN!" else "HIT THE GREEN!",
            role = "featureName",
            optical = true,
            gradient = T.Grad.white,
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 0, -TM.titleGap),
            Size = UDim2.fromOffset(W + 200, T.TextRole.featureName.size + 8),
            ZIndex = 31,
        }),
        Track = e(InkPanel, {
            Size = UDim2.fromScale(1, 1),
            radius = H / 2,
            colors = { Color3.fromRGB(70, 34, 52), Color3.fromRGB(34, 16, 34) },
            rim = Color3.fromRGB(255, 110, 110),
            rimTransparency = 0.55,
            gloss = false,
            ZIndex = 31,
        }, {
            Clip = e("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(6, 6),
                Size = UDim2.new(1, -12, 1, -12),
                ClipsDescendants = true,
                ZIndex = 32,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
                Good = band(
                    t.yf,
                    t.yt,
                    { Color3.fromRGB(255, 226, 90), Color3.fromRGB(230, 150, 10) },
                    33
                ),
                GoodL = e("Frame", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromScale(t.yf, 0),
                    Size = UDim2.fromScale(math.max(0, t.gf - t.yf), 1),
                    ZIndex = 35,
                }, { W = bandWord("GOOD", yLW, 35) }),
                GoodR = e("Frame", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromScale(t.gt, 0),
                    Size = UDim2.fromScale(math.max(0, t.yt - t.gt), 1),
                    ZIndex = 35,
                }, { W = bandWord("GOOD", (t.yt - t.gt) * W, 35) }),
                Perfect = band(
                    t.gf,
                    t.gt,
                    { Color3.fromRGB(170, 255, 120), Color3.fromRGB(30, 170, 40) },
                    36,
                    {
                        Shine = e("Frame", {
                            BackgroundColor3 = T.Color.white,
                            Size = UDim2.fromScale(1, 1),
                            ZIndex = 37,
                        }, {
                            G = e("UIGradient", {
                                Rotation = 20,
                                Transparency = M.shineSeq,
                                Offset = Motion.shine(clock, 1.6),
                            }),
                        }),
                        W = bandWord("PERFECT", gW, 38),
                    }
                ),
                Flash = e("Frame", {
                    BackgroundColor3 = rc,
                    BackgroundTransparency = flash,
                    Size = UDim2.fromScale(1, 1),
                    ZIndex = 39,
                }),
            }),
        }),
        Needle = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = pos:map(function(v: number)
                return UDim2.new(0, 6 + v * (W - 12), 0.5, 0)
            end),
            Size = UDim2.fromOffset(TM.needleW, H + TM.needleOver * 2),
            ZIndex = 40,
        }, {
            Glow = e("Frame", {
                BackgroundColor3 = T.Color.white,
                BackgroundTransparency = 0.6,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.new(1, 12, 1, 8),
                ZIndex = 40,
            }, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
            Bar = e("Frame", {
                BackgroundColor3 = T.Color.white,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 41,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
                S = e("UIStroke", {
                    Thickness = T.Stroke.ui,
                    Color = T.Ink,
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                }),
                G = e("UIGradient", {
                    Color = ColorSequence.new(T.Color.white, Color3.fromRGB(200, 214, 255)),
                    Rotation = 90,
                }),
            }),
            Cap = e("Frame", {
                BackgroundColor3 = rc,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0),
                Size = UDim2.fromOffset(TM.needleW + 12, TM.needleW + 12),
                Rotation = 45,
                ZIndex = 42,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(0, 4) }),
                S = e("UIStroke", {
                    Thickness = T.Stroke.ui,
                    Color = T.Ink,
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                }),
            }),
        }),
        Pointer = p.tutorial and result == nil and e(Arrow, {
            size = 56,
            colors = { Color3.fromRGB(200, 255, 150), T.Color.green },
            AnchorPoint = Vector2.new(0.5, 1),
            Position = Motion.hop(clock, 0.8):map(function(y: number)
                return UDim2.new((t.gf + t.gt) / 2, 0, 0, -6 + y * 1.6)
            end),
            ZIndex = 43,
        }) or nil,
        Hint = e(InkPanel, {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 1, TM.hintGap),
            Size = UDim2.fromOffset(hintW, TM.hintH),
            radius = TM.hintH / 2,
            stroke = T.Stroke.ui,
            gloss = false,
            ZIndex = 31,
        }, {
            L = e(StrokeText, { text = hint, role = "subtitle", optical = true, ZIndex = 33 }),
        }),
        Burst = result and result ~= "Miss" and e("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 44,
        }, {
            B = e(Burst, {
                size = if result == "Perfect" then 220 else 140,
                color = rc,
                Position = pos:map(function(v: number)
                    return UDim2.new(0, 6 + v * (W - 12), 0.5, 0)
                end),
                ZIndex = 44,
            }),
        }) or nil,
    })
end

-- Result word: one stamp per press (mounted by AppV2 with a fresh key per run).
local function Feedback(p: { result: string, unitsWidth: number, unitsHeight: number })
    local r = RESULT[p.result]
    if not r then
        return nil
    end
    local y = p.unitsHeight - TM.bottom - TM.h / 2 - TM.h / 2 - TM.titleGap - 96
    return e(Stamp, {
        text = r.word,
        size = r.size,
        gradient = r.grad,
        Position = UDim2.fromOffset(p.unitsWidth / 2, y),
        Rotation = -4,
        hold = 1.1,
        ZIndex = 45,
    })
end

return { Bar = Bar, Feedback = Feedback }
