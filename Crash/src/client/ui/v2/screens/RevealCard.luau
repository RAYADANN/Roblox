--!strict
-- Case reveal card (docs/case-opening-variants.md §2.3 p.4-5, contracts §25/§33).
-- Shown over the cutscene's Cam_Hero shot (the vehicle is already revealed in 3D: silhouette ->
-- colour), so the card is a LOWER THIRD and never covers the hero vehicle:
--   rarity banner on the panel's top edge, vehicle name, chips (SPEED, $/S, ability, "1 IN N"),
--   stamps UPGRADE! / LUCKY! (left corner), NEW! or "x2 OWNED" (right corner),
--   mutation = a separate SECOND BEAT (`mutationShown`): big "<MUTATION>!" stamp above the
--   banner + burst, the name turns to the mutation gradient, a "xN INCOME" chip pops in and the
--   income chip punches to the mutated value. Buttons: EQUIP (main, green plate) / CLOSE.
-- Fast Open and the no-cutscene fallback pass `showModel`: a spinning 3D view sits above the
-- panel over a dimmed backdrop (the camera is not on the vehicle there).
-- Everything is code-drawn (plates, pills, outlined text): renders without uploaded art.
-- Motion (ui-motion-spec): panel rises + window-open keys; banner pops at 0.1 s, name stamps
-- at 0.16 s, chips stagger 35 ms, buttons pop last; exit via Motion.useClosing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Burst = require(script.Parent.Parent.components.Burst)
local Clock = require(script.Parent.Parent.Clock)
local Data = require(script.Parent.Parent.Data)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Parent.components.Pill)
local PlateButton = require(script.Parent.Parent.components.PlateButton)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local VehicleView = require(script.Parent.Parent.components.VehicleView)
local e = React.createElement

export type Opened = {
    uid: string,
    vehicleId: string,
    rarity: string,
    caseTier: string?,
    mutation: string?,
    isNew: boolean?,
    ownedCount: number?,
    chanceOneIn: number?,
    upgraded: boolean?,
    luckyTriggered: boolean?,
}

export type Props = {
    opened: Opened,
    owned: any?, -- ClientStore OwnedVehicle with this uid (speed / incomePerSec with multipliers)
    mutationShown: boolean, -- second beat reached (cutscene phase Mutation)
    mutationDelay: number?, -- no 3D beat (Fast Open / fallback): the card plays it after this
    showModel: boolean?,
    unitsWidth: number,
    unitsHeight: number,
    onEquip: (() -> ())?,
    onClose: () -> (),
    onMount: (() -> ())?,
}

local C = T.RevealCard

local function Stamp(
    p: {
        text: string,
        grad: { Color3 },
        size: number,
        Position: UDim2,
        rot: number,
        delay: number,
        hold: number?, -- leave after this many seconds (wind-up + ease-in shrink)
        ZIndex: number,
    }
)
    local s, anim = Motion.useValue(0)
    React.useEffect(function()
        local keys = {
            { 1.8, 0, "linear" },
            { 1, 0.14, "inQuad" },
            { 1.06, 0.05, "outQuad" },
            { 1, 0.08, "inOutSine" },
        }
        if p.hold then
            table.insert(keys, { 1, p.hold, "linear" })
            table.insert(keys, { 1.08, 0.06, "outQuad" })
            table.insert(keys, { 0, 0.16, "inCubic" })
        end
        anim.play(keys, p.delay)
    end, {})
    local w = Util.textWidth(p.text, p.size, T.FontEnum.title) + p.size
    return e(StrokeText, {
        scale = s,
        text = p.text,
        size = p.size,
        stroke = math.max(3, math.floor(p.size / 8)),
        depth = math.max(2, math.floor(p.size / 10)),
        optical = true,
        gradient = p.grad,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = p.Position,
        Size = UDim2.fromOffset(w, p.size + 12),
        Rotation = p.rot,
        ZIndex = p.ZIndex,
    })
end

-- Pops its children in around the box centre (UIScale scales about the AnchorPoint).
local function Appear(p: {
    delay: number,
    keys: { any }?,
    Position: UDim2,
    Size: UDim2,
    Rotation: number?,
    ZIndex: number?,
    children: any,
})
    local v = Motion.useAppear(p.delay, p.keys)
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = p.Position,
        Size = p.Size,
        Rotation = p.Rotation,
        ZIndex = p.ZIndex or 1,
    }, {
        S = e("UIScale", { Scale = v }),
        Kids = e(React.Fragment, nil, p.children),
    })
end

-- One chip of the info row, popping in after `delay`.
local function Chip(p: {
    text: string,
    colors: { Color3 },
    textGrad: { Color3 }?,
    rainbow: boolean?,
    x: number,
    w: number,
    delay: number,
    punchKey: any?,
})
    local v, anim = Motion.useValue(0)
    React.useEffect(function()
        anim.play(T.Motion.seq.popIn, p.delay)
    end, {})
    React.useEffect(function()
        if p.punchKey ~= nil and anim.get() > 0.5 then
            anim.play(T.Motion.seq.punch)
        end
    end, { p.punchKey })
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(p.x + p.w / 2, 0),
        Size = UDim2.fromOffset(p.w, C.chipH),
        ZIndex = 6,
    }, {
        S = e("UIScale", { Scale = v }),
        P = e(Pill.Component, {
            text = p.text,
            role = "tag",
            colors = p.colors,
            rainbow = p.rainbow,
            textGradient = p.textGrad,
            height = C.chipH,
            width = p.w,
            ZIndex = 6,
        }),
    })
end

local function short(n: number): string
    if n >= 1e6 then
        return (string.gsub(string.format("%.1fM", n / 1e6), "%.0M", "M"))
    elseif n >= 1e4 then
        return (string.gsub(string.format("%.1fK", n / 1e3), "%.0K", "K"))
    end
    return Util.commas(math.floor(n + 0.5))
end

return function(p: Props)
    local clock = Clock.use()
    local closing = Motion.useClosing()
    local o = p.opened
    local r = T.Rarity[o.rarity] or T.Rarity.Common
    local mutKey = if o.mutation and o.mutation ~= "None" then o.mutation else nil
    local mut = mutKey and T.Mutation[mutKey] or nil
    local mutTimed, setMutTimed = React.useState(false)
    React.useEffect(function()
        if p.mutationDelay == nil or mut == nil then
            return
        end
        local th = task.delay(p.mutationDelay, function()
            setMutTimed(true)
        end)
        return function()
            task.cancel(th)
        end
    end, {})
    local mutOn = mut ~= nil and (p.mutationShown or mutTimed)
    local B = Data.Balance
    local def = B and B.Vehicles and B.Vehicles[o.vehicleId] or nil
    local name = string.upper(if def then def.displayName else o.vehicleId)
    local incomeMult = (mutKey and B and B.Mutations and B.Mutations.IncomeMult[mutKey]) or 1
    local speedMult = (mutKey and B and B.Mutations and B.Mutations.SpeedMult[mutKey]) or 1
    -- full (mutated) values: owned vehicle from the store, else catalogue x mutation
    local income = if p.owned and p.owned.incomePerSec
        then p.owned.incomePerSec
        else (if def then def.income * incomeMult else 0)
    local speed = if p.owned and p.owned.speed
        then p.owned.speed
        else (if def then def.speed * speedMult else 0)
    if not mutOn and mutKey then
        income /= incomeMult -- before the second beat: base value, it punches up on the beat
        speed /= speedMult
    end
    local ability = nil
    if def and def.ability then
        local a = B.Abilities and B.Abilities[def.ability]
        -- not implemented yet (no Balance.Abilities entry): "DragonBreath" -> "DRAGON BREATH"
        local label = if a and a.displayName
            then a.displayName
            else (string.gsub(def.ability, "(%l)(%u)", "%1 %2"))
        ability = string.upper(label)
    end

    -- entry / exit
    local rise, riseAnim = Motion.useValue(1)
    local pop, popAnim = Motion.useValue(T.Motion.openFrom)
    React.useEffect(function()
        riseAnim.to(0, T.Motion.dur.open, "outQuint")
        popAnim.play(T.Motion.seq.open)
        if p.onMount then
            p.onMount()
        end
    end, {})
    React.useEffect(function()
        if closing then
            popAnim.play(T.Motion.seq.close)
        end
    end, { closing })

    local uw, uh = p.unitsWidth, p.unitsHeight
    local w = math.min(C.w, uw - T.Space.l * 2)
    local panelBottom = uh - C.bottom - C.btnH / 2
    local panelTop = panelBottom - C.panelH
    local cx = uw / 2

    -- chips: measured, centred as one row
    type ChipDef = { text: string, colors: { Color3 }, grad: { Color3 }, key: string? }
    local dark = { T.Color.pill, T.Color.pill }
    local chips: { ChipDef } = {}
    local function add(text: string, colors: { Color3 }, grad: { Color3 }, key: string?)
        table.insert(chips, { text = text, colors = colors, grad = grad, key = key })
    end
    add("SPEED " .. tostring(math.floor(speed + 0.5)), dark, T.Grad.white)
    add("$" .. short(income) .. "/S", dark, T.Grad.cash, "income")
    if ability then
        add(ability, { r.main, r.dark }, T.Grad.white)
    end
    if mutOn and mut then
        add("x" .. tostring(incomeMult) .. " INCOME", mut.grad, T.Grad.white, "mut")
    end
    if o.chanceOneIn and o.chanceOneIn > 0 then
        add("1 IN " .. Util.commas(o.chanceOneIn), dark, T.Grad.gold)
    end
    local widths, total = {}, 0
    for i, c in chips do
        widths[i] = Pill.width(c.text, "tag", 12)
        total += widths[i]
    end
    total += (#chips - 1) * C.chipGap
    local chipKids: { [string]: any } = {}
    local x = (w - total) / 2
    for i, c in chips do
        local key = c.key or ("c" .. i)
        chipKids[key] = e(Chip, {
            key = key,
            text = c.text,
            colors = c.colors,
            textGrad = c.grad,
            rainbow = key == "mut" and mutKey == "Rainbow",
            x = x,
            w = widths[i],
            delay = if key == "mut" then 0.05 else 0.22 + (i - 1) * T.Motion.stagger,
            punchKey = if key == "income" then mutOn else nil,
        })
        x += widths[i] + C.chipGap
    end

    local groupW = C.equipW + C.btnGap + C.closeW
    local nameSize =
        Util.fitSize(name, { T.Text.hero, T.Text.h1, T.Text.h2 }, T.FontEnum.title, w - 48)
    local bannerW = math.max(220, Pill.width(r.label, "offer", 28))

    -- corner stamps
    local stamps: { [string]: any } = {}
    if o.upgraded then
        stamps.Up = e(Stamp, {
            text = "UPGRADE!",
            grad = T.Grad.cash,
            size = T.Text.h2,
            Position = UDim2.fromOffset(78, -6),
            rot = -8,
            delay = 0.42,
            ZIndex = 9,
        })
    elseif o.luckyTriggered then
        stamps.Lucky = e(Stamp, {
            text = "LUCKY!",
            grad = T.Grad.gold,
            size = T.Text.h2,
            Position = UDim2.fromOffset(70, -6),
            rot = -8,
            delay = 0.42,
            ZIndex = 9,
        })
    end
    if o.isNew then
        stamps.New = e(Stamp, {
            text = "NEW!",
            grad = T.Grad.gold,
            size = T.Text.h2,
            Position = UDim2.fromOffset(w - 62, -6),
            rot = 8,
            delay = 0.5,
            ZIndex = 9,
        })
    elseif (o.ownedCount or 0) > 1 then
        local txt = "x" .. tostring(o.ownedCount) .. " OWNED"
        stamps.Owned = e(Appear, {
            delay = 0.5,
            Position = UDim2.fromOffset(w - 70, 0),
            Size = UDim2.fromOffset(Pill.width(txt, "tag"), 28),
            Rotation = 4,
            ZIndex = 9,
        }, {
            P = e(Pill.Component, {
                text = txt,
                role = "tag",
                colors = { T.Color.plateTop, T.Color.plateBottom },
                height = 28,
                ZIndex = 9,
            }),
        })
    end

    local dimmed = p.showModel == true
    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 40,
    }, {
        -- readability: dim (model mode) or a soft bottom shade over the 3D hero shot
        Back = e("Frame", {
            BackgroundColor3 = T.Color.dim,
            BackgroundTransparency = if dimmed then 0.4 else 0,
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 1, T.Window.bleed),
            Size = if dimmed
                then UDim2.new(1, T.Window.bleed * 2, 1, T.Window.bleed * 2)
                else UDim2.new(1, T.Window.bleed * 2, 0, uh - panelTop + 120 + T.Window.bleed),
            ZIndex = 1,
        }, {
            G = (not dimmed) and e("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.35, 0.55),
                    NumberSequenceKeypoint.new(1, 0.3),
                }),
            }) or nil,
        }),
        Model = p.showModel and e(VehicleView, {
            vehicleId = o.vehicleId,
            caseId = (def and def.case) or o.caseTier or "",
            spin = true,
            aspect = C.modelW / C.modelH,
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.fromOffset(cx, panelTop - C.bannerH / 2 - 8),
            Size = UDim2.fromOffset(C.modelW, C.modelH),
            ZIndex = 3,
        }) or nil,
        Card = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = rise:map(function(v: number)
                return UDim2.fromOffset(cx, panelTop + C.panelH / 2 + v * 40)
            end),
            Size = UDim2.fromOffset(w, C.panelH),
            ZIndex = 5,
        }, {
            S = e("UIScale", { Scale = pop }),
            Glow = e("Frame", {
                BackgroundColor3 = if mutOn and mut then mut.main else r.main,
                BackgroundTransparency = 0.55,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.new(1, 16, 1, 16),
                ZIndex = 1,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius + 8) }),
            }),
            Panel = e("Frame", {
                BackgroundColor3 = T.Color.white,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 2,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius) }),
                Ink = e("UIStroke", {
                    Thickness = T.Stroke.card,
                    Color = T.Ink,
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                }),
                G = e("UIGradient", {
                    Rotation = 90,
                    Color = ColorSequence.new(r.dark:Lerp(T.Color.plateBottom, 0.35), T.Color.dim),
                }),
                Rim = e("Frame", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(4, 4),
                    Size = UDim2.new(1, -8, 1, -8),
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius - 3) }),
                    S = e("UIStroke", {
                        Thickness = 2,
                        Color = if mutOn and mut then mut.main else r.light,
                        Transparency = 0.25,
                    }, {
                        G = (mutOn and mutKey == "Rainbow") and e("UIGradient", {
                            Color = T.RainbowSeq,
                            Rotation = Motion.spin(clock, 90),
                        }) or nil,
                    }),
                }),
                Gloss = e("Frame", {
                    BackgroundColor3 = T.Color.white,
                    BackgroundTransparency = 0.92,
                    Position = UDim2.fromOffset(8, 6),
                    Size = UDim2.new(1, -16, 0.38, 0),
                    ZIndex = 2,
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius - 6) }),
                }),
            }),
            Banner = e(Appear, {
                delay = 0.1,
                keys = T.Motion.seq.reveal,
                Position = UDim2.fromOffset(w / 2, 0),
                Size = UDim2.fromOffset(bannerW, C.bannerH),
                ZIndex = 8,
            }, {
                P = e(Pill.Component, {
                    text = r.label,
                    role = "offer",
                    colors = { r.light, r.main },
                    height = C.bannerH,
                    width = bannerW,
                    ZIndex = 8,
                }),
            }),
            Name = e(Stamp, {
                key = if mutOn then "nameMut" else "name", -- re-stamps in the mutation colours
                text = name,
                grad = if mutOn and mut then mut.grad else T.Grad.white,
                size = nameSize,
                Position = UDim2.fromOffset(w / 2, C.nameTop + C.nameH / 2),
                rot = 0,
                delay = if mutOn then 0.02 else 0.16,
                ZIndex = 7,
            }),
            Chips = e("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, C.chipsTop + C.chipH / 2),
                Size = UDim2.new(1, 0, 0, 0),
                ZIndex = 6,
            }, chipKids),
            Stamps = e(React.Fragment, nil, stamps),
            MutBurst = mutOn and e(Burst, {
                key = "mb",
                size = 260,
                color = mut and mut.main or nil,
                Position = UDim2.fromOffset(w / 2, -56),
                ZIndex = 10,
            }) or nil,
            MutStamp = (mutOn and mut)
                    and e(Stamp, {
                        key = "ms",
                        text = mut.label .. "!",
                        grad = mut.grad,
                        size = T.Text.hero,
                        Position = UDim2.fromOffset(w / 2, -60),
                        rot = -4,
                        delay = 0,
                        -- the beat, then it clears the hero vehicle: the gold name and the
                        -- "xN INCOME" chip keep the mutation on the card
                        hold = 1.3,
                        ZIndex = 11,
                    })
                or nil,
            Buttons = e(Appear, {
                delay = 0.34,
                Position = UDim2.fromOffset(w / 2, C.panelH),
                Size = UDim2.fromOffset(if p.onEquip then groupW else C.closeW, C.btnH),
                ZIndex = 12,
            }, {
                Equip = p.onEquip and e(PlateButton, {
                    text = "EQUIP",
                    tone = "green",
                    width = C.equipW,
                    height = C.btnH,
                    pulse = Motion.heartbeat(clock),
                    shine = true,
                    ZIndex = 12,
                    onClick = p.onEquip,
                }) or nil,
                Close = e(PlateButton, {
                    text = "CLOSE",
                    width = C.closeW,
                    height = C.btnH,
                    Position = UDim2.fromOffset(if p.onEquip then C.equipW + C.btnGap else 0, 0),
                    ZIndex = 12,
                    onClick = p.onClose,
                }),
            }),
        }),
    })
end
