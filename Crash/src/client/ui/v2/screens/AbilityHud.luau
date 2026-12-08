--!strict
-- In-flight ability UI (docs/reports/coder-abilities.md §7, contracts §32). Reads
-- state.flight.ability { id, name, trigger, ready, active, usedAt, usesLeft } on its own
-- (primitives only, so 60 Hz depth updates do not re-render it).
--   Tap trigger, phase Flying: one big round button in the right thumb zone (bigger on touch),
--     key hint chip under it on PC ("SPACE / E") and gamepad ("Y"). States:
--       not ready  dim grey disc, dark ring;
--       ready      pops in, rarity ring, heartbeat + shine (the one live element of the HUD);
--       active     disc fills with the rarity colour, "GO!" punch;
--       used       turns grey with "USED", then shrinks away.
--     Press -> actions.useAbility() (the runner ignores it when not ready).
--   Auto trigger: a small name badge at the bottom centre while `active` (Couch Rocket ride,
--     Second Chance fling), flashing, popping in and out.
-- Everything is code-drawn (renders without uploaded art).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Clock = require(script.Parent.Parent.Clock)
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local StoreContext = require(script.Parent.Parent.Parent.store.StoreContext)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local useInputKind = require(script.Parent.Parent.Parent.hooks.useInputKind)
local e = React.createElement

export type Props = { unitsWidth: number, unitsHeight: number }

local A = T.Ability
local GREY = { Color3.fromRGB(150, 156, 176), Color3.fromRGB(86, 90, 110) }

local function selectAbility(st: any)
    local fl = st.flight
    local ab = fl and fl.ability
    local rarity = "Epic"
    for _, v in st.vehicles or {} do
        if v.uid == st.selectedUid then
            rarity = v.rarity
        end
    end
    return {
        phase = st.phase,
        has = ab ~= nil,
        id = ab and ab.id or "",
        name = ab and ab.name or "",
        trigger = ab and ab.trigger or "",
        ready = ab ~= nil and ab.ready == true,
        active = ab ~= nil and ab.active == true,
        used = ab ~= nil and (ab.usesLeft or 0) <= 0 and ab.active ~= true,
        rarity = rarity,
    }
end

local function TapButton(p: {
    name: string,
    ready: boolean,
    active: boolean,
    used: boolean,
    rarity: string,
    size: number,
    hint: string?,
    Position: UDim2,
    onUse: () -> (),
})
    local clock = Clock.use()
    local r = T.Rarity[p.rarity] or T.Rarity.Epic
    local press = Motion.usePress({ onClick = p.onUse })
    local life, lifeAnim = Motion.useValue(0)
    local punch, punchAnim = Motion.useValue(1)
    React.useEffect(function()
        lifeAnim.play(T.Motion.seq.popIn)
    end, {})
    React.useEffect(function()
        if p.ready and not p.active and not p.used then
            punchAnim.play(T.Motion.seq.reveal) -- became usable: pop
        end
    end, { p.ready })
    React.useEffect(function()
        if p.active then
            punchAnim.play(T.Motion.seq.punch)
        end
    end, { p.active })
    React.useEffect(function()
        if p.used then
            lifeAnim.play({ { 1.04, 0.05, "outQuad" }, { 0, 0.16, "inCubic" } }, 0.55)
        end
    end, { p.used })
    local live = p.ready and not p.active and not p.used
    local beat = Motion.heartbeat(clock)
    local scale = React.joinBindings({ press.scale, life, punch, beat }):map(function(v: { number })
        return v[1] * v[2] * v[3] * (if live then v[4] else 1)
    end)
    local s = p.size
    local ring = if p.used or not p.ready and not p.active then GREY else { r.light, r.main }
    local disc = if p.active
        then { r.light, r.main }
        elseif live then { T.Color.plateTop, T.Color.plateBottom }
        else { Color3.fromRGB(70, 74, 96), Color3.fromRGB(40, 42, 58) }
    local label = if p.used then "USED" elseif p.active then "GO!" else string.upper(p.name)
    local labelSize = Util.fitSize(label, { T.Text.body, T.Text.small }, T.FontEnum.title, s - 30)
    local wraps = Util.textWidth(label, labelSize, T.FontEnum.title) > s - 30
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = p.Position,
        Size = UDim2.fromOffset(s, s),
        ZIndex = 40,
    }, {
        S = e("UIScale", { Scale = scale }),
        Halo = live and e("Frame", {
            BackgroundColor3 = r.main,
            BackgroundTransparency = 0.55,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.new(1, 18, 1, 18),
            ZIndex = 40,
        }, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }) or nil,
        Btn = e(
            "TextButton",
            Util.merge(press.events, {
                Text = "",
                AutoButtonColor = false,
                BackgroundColor3 = T.Color.white,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 41,
            }),
            {
                C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
                Ink = e("UIStroke", {
                    Thickness = T.Stroke.card,
                    Color = T.Ink,
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                }),
                G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(ring[1], ring[2]) }),
                Disc = e("Frame", {
                    BackgroundColor3 = T.Color.white,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.new(1, -20, 1, -20),
                    ZIndex = 42,
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
                    Ink = e("UIStroke", {
                        Thickness = T.Stroke.ui,
                        Color = T.Ink,
                        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                    }),
                    G = e(
                        "UIGradient",
                        { Rotation = 90, Color = ColorSequence.new(disc[1], disc[2]) }
                    ),
                    Gloss = e("Frame", {
                        BackgroundColor3 = T.Color.white,
                        BackgroundTransparency = 0.85,
                        AnchorPoint = Vector2.new(0.5, 0),
                        Position = UDim2.new(0.5, 0, 0, 5),
                        Size = UDim2.new(0.74, 0, 0.4, 0),
                        ZIndex = 43,
                    }, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
                    Shine = live
                            and e("Frame", {
                                BackgroundColor3 = T.Color.white,
                                Size = UDim2.fromScale(1, 1),
                                ZIndex = 43,
                            }, {
                                C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
                                G = e("UIGradient", {
                                    Rotation = 20,
                                    Transparency = T.Motion.shineSeq,
                                    Offset = Motion.shine(clock),
                                }),
                            })
                        or nil,
                    Label = e(StrokeText, {
                        text = label,
                        size = if p.active then T.Text.h1 else labelSize,
                        stroke = 2.5,
                        depth = 2,
                        wrapped = wraps,
                        lineHeight = 0.9,
                        optical = not wraps,
                        gradient = if p.used or not (p.ready or p.active)
                            then GREY
                            else T.Grad.white,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Position = UDim2.fromScale(0.5, 0.5),
                        Size = UDim2.new(1, -24, 1, -24),
                        ZIndex = 44,
                    }),
                }),
            }
        ),
        Hint = (p.hint and not p.used)
                and e("Frame", {
                    BackgroundColor3 = T.Color.pill,
                    AnchorPoint = Vector2.new(0.5, 0),
                    Position = UDim2.new(0.5, 0, 1, 6),
                    Size = UDim2.fromOffset(
                        Util.textWidth(p.hint, T.TextRole.tag.size, T.FontEnum.title) + 28,
                        A.hintH
                    ),
                    ZIndex = 41,
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
                    Ink = e("UIStroke", {
                        Thickness = T.Stroke.hairline,
                        Color = T.Ink,
                        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                    }),
                    L = e(StrokeText, {
                        text = p.hint,
                        role = "tag",
                        optical = true,
                        gradient = if live then T.Grad.gold else GREY,
                        ZIndex = 42,
                    }),
                })
            or nil,
    })
end

local function AutoBadge(p: { name: string, rarity: string, Position: UDim2 })
    local clock = Clock.use()
    local r = T.Rarity[p.rarity] or T.Rarity.Epic
    local v = Motion.useAppear(0, T.Motion.seq.reveal)
    local text = string.upper(p.name) .. "!"
    local w = Util.textWidth(text, T.TextRole.price.size, T.FontEnum.title) + 40
    local flash = clock:map(function(t: number)
        return 0.15 + 0.35 * (0.5 + 0.5 * math.sin(t * math.pi * 4))
    end)
    return e("Frame", {
        BackgroundColor3 = T.Color.white,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = p.Position,
        Size = UDim2.fromOffset(w, A.badgeH),
        ZIndex = 40,
    }, {
        S = e("UIScale", { Scale = v }),
        C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
        Ink = e("UIStroke", {
            Thickness = T.Stroke.ui,
            Color = T.Ink,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }),
        G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(r.light, r.main) }),
        Flash = e("Frame", {
            BackgroundColor3 = T.Color.white,
            BackgroundTransparency = flash,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 41,
        }, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
        L = e(StrokeText, { text = text, role = "price", optical = true, ZIndex = 42 }),
    })
end

return function(p: Props)
    local actions = StoreContext.useActions() :: any
    local a = StoreContext.useSelector(selectAbility)
    local kind = useInputKind()
    if not a.has then
        return nil
    end
    local uw, uh = p.unitsWidth, p.unitsHeight
    if a.trigger == "Tap" and a.phase == "Flying" then
        local size = if kind == "touch" then A.sizeTouch else A.size
        return e(TapButton, {
            key = a.id,
            name = a.name,
            ready = a.ready,
            active = a.active,
            used = a.used,
            rarity = a.rarity,
            size = size,
            hint = if kind == "kbm" then "SPACE / E" elseif kind == "pad" then "Y" else nil,
            Position = UDim2.fromOffset(uw - A.right - size / 2, uh * A.y),
            onUse = function()
                if actions.useAbility then
                    actions.useAbility()
                end
            end,
        })
    elseif a.trigger == "Auto" and a.active then
        return e(AutoBadge, {
            key = a.id,
            name = a.name,
            rarity = a.rarity,
            Position = UDim2.fromOffset(uw / 2, uh - A.badgeBottom),
        })
    end
    return nil
end
