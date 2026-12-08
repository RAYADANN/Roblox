--!strict
-- Server notices (state.notice = {id, kind, key, value}, contracts §10/§14/§29; text from the
-- notice.* localisation keys, every key the server sends incl. product_not_configured).
-- V2 toast: an ink-outlined capsule under the top bar, above every window (the answer to a
-- button press is always visible). Kind colours the rim and the round badge:
-- success = green "+", error = red "!", info = blue "i". Up to 3 stack (newest on top, older
-- slide down); each drops in (outBackSoft + pop), holds Tokens.Notice.hold and leaves with an
-- ease-in rise + fade. Errors give the badge a shake. Never captures input.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Locale = require(script.Parent.Parent.Parent.i18n.Locale)
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local StoreContext = require(script.Parent.Parent.Parent.store.StoreContext)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

local N = T.Notice

local KIND = {
    success = {
        rim = T.Color.green,
        top = Color3.fromRGB(120, 236, 84),
        bottom = Color3.fromRGB(26, 128, 30),
        glyph = "+",
    },
    error = {
        rim = Color3.fromRGB(255, 90, 90),
        top = Color3.fromRGB(255, 104, 96),
        bottom = Color3.fromRGB(176, 24, 40),
        glyph = "!",
    },
    info = {
        rim = Color3.fromRGB(110, 190, 255),
        top = Color3.fromRGB(90, 180, 255),
        bottom = Color3.fromRGB(24, 80, 190),
        glyph = "i",
    },
}

local function textOf(key: string, value: number?): string
    local ok, s = pcall(Locale.notice, key, value)
    if ok and type(s) == "string" and s ~= key then
        return string.upper(s)
    end
    return "SOMETHING WENT WRONG"
end

local function Toast(p: { item: any, slot: number, leaving: boolean })
    local M = T.Motion
    local k = KIND[p.item.kind] or KIND.info
    local y, yAnim = Motion.useValue(-30)
    local alpha, aAnim = Motion.useValue(1)
    local pop = Motion.useAppear(0, M.seq.popIn)
    local shake, shakeAnim = Motion.useValue(0)
    React.useEffect(function()
        yAnim.to(p.slot * (N.h + N.gap), M.dur.toastIn, "outBackSoft")
        aAnim.to(0, M.dur.toastIn * 0.6, "outQuad")
        if p.item.kind == "error" then
            shakeAnim.play({
                { 12, 0.05, "outQuad" },
                { -10, 0.06, "inOutSine" },
                { 6, 0.06, "inOutSine" },
                { 0, 0.06, "inOutSine" },
            }, 0.12)
        end
    end, {})
    React.useEffect(function()
        if p.leaving then
            yAnim.to(p.slot * (N.h + N.gap) - 24, M.dur.toastOut, "inCubic")
            aAnim.to(1, M.dur.toastOut, "inQuad")
        else
            yAnim.to(p.slot * (N.h + N.gap), M.dur.toastIn * 0.8, "outCubic")
        end
    end, { p.slot, p.leaving } :: { any })
    local text = p.item.text
    local tw = Util.textWidth(text, T.TextRole.subtitle.size, T.FontEnum.title)
        + T.TextRole.subtitle.stroke * 2
    local w = N.iconD + T.Space.xs * 2 + tw + N.padX + 8
    local h = N.h
    return e("CanvasGroup", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0),
        Position = y:map(function(v: number)
            return UDim2.new(0.5, 0, 0, N.y + v)
        end),
        Size = UDim2.fromOffset(w + 8, h + 8),
        GroupTransparency = alpha,
        ZIndex = 70 - p.slot,
    }, {
        S = e("UIScale", { Scale = pop }),
        Body = e("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(w, h),
            BackgroundColor3 = T.Color.white,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
            Ink = e("UIStroke", {
                Thickness = T.Stroke.ui,
                Color = T.Ink,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            }),
            G = e(
                "UIGradient",
                { Color = ColorSequence.new(T.Color.plateTop, T.Color.plateBottom), Rotation = 90 }
            ),
            Rim = e("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(3, 3),
                Size = UDim2.new(1, -6, 1, -6),
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
                S = e("UIStroke", { Thickness = 2.5, Color = k.rim }),
            }),
            Badge = e("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = shake:map(function(v: number)
                    return UDim2.new(0, T.Space.xs + v * 0.3, 0.5, 0)
                end),
                Rotation = shake,
                Size = UDim2.fromOffset(N.iconD, N.iconD),
                BackgroundColor3 = T.Color.white,
                ZIndex = 3,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
                S = e("UIStroke", {
                    Thickness = T.Stroke.ui,
                    Color = T.Ink,
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                }),
                G = e("UIGradient", { Color = ColorSequence.new(k.top, k.bottom), Rotation = 90 }),
                L = e(
                    StrokeText,
                    { text = k.glyph, role = "subtitle", optical = true, ZIndex = 4 }
                ),
            }),
            Text = e(StrokeText, {
                text = text,
                role = "subtitle",
                optical = true,
                alignX = Enum.TextXAlignment.Left,
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, T.Space.xs * 2 + N.iconD, 0.5, 0),
                Size = UDim2.fromOffset(tw + 4, h - 8),
                ZIndex = 3,
            }),
        }),
    })
end

return function(_p: {})
    local notice = StoreContext.useSelector(function(s: any)
        return s.notice
    end)
    local items, setItems = React.useState({} :: { any })
    local seen = React.useRef(if notice then notice.id else 0)
    React.useEffect(function()
        if not notice or notice.id == seen.current then
            return
        end
        seen.current = notice.id
        local item = {
            id = notice.id,
            kind = notice.kind,
            text = textOf(notice.key, notice.value),
            leaving = false,
        }
        setItems(function(list: { any })
            local nextList = { item }
            for _, it in list do
                -- the same message again: replace (no stack of identical toasts)
                if it.text ~= item.text and #nextList < N.max then
                    table.insert(nextList, it)
                end
            end
            return nextList
        end)
        task.delay(N.hold, function()
            setItems(function(list: { any })
                local out = {}
                for _, it in list do
                    if it.id == item.id then
                        local c = table.clone(it)
                        c.leaving = true
                        table.insert(out, c)
                    else
                        table.insert(out, it)
                    end
                end
                return out
            end)
            task.delay(T.Motion.dur.toastOut + 0.05, function()
                setItems(function(list: { any })
                    local out = {}
                    for _, it in list do
                        if it.id ~= item.id then
                            table.insert(out, it)
                        end
                    end
                    return out
                end)
            end)
        end)
    end, { if notice then notice.id else 0 })
    local kids: { [string]: any } = {}
    for i, it in items do
        kids["N" .. it.id] = e(Toast, { item = it, slot = i - 1, leaving = it.leaving })
    end
    return e(
        "Frame",
        { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 70 },
        kids
    )
end
