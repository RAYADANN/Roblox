--!strict
-- Flight HUD (Flying / Stopped), V2 style. The centre stays free for the fall.
--   top centre : this run's cash (rolls up, punches, "+$X" floats) and bones broken this run
--                (punches on every bone) - the same StatPills as the hub top bar, so the bar
--                "turns into" the run counters;
--   left       : depth meter = DepthBarV2 (live depth number + knob, AppV2 mounts it);
--   right      : COMBO "x7" (punch + wiggle per step, white -> gold x5 -> red x10, cash
--                multiplier chip), shrinks away when the chain breaks;
--   upper mid  : CRIT! stamp for every crit hit (breakEvents[].crit);
--   zone entry : a banner drops in under the counters with the zone number, name in the zone
--                colour and its xN cash, holds ~2 s, leaves upward;
--   Stopped    : "TAP TO SKIP" chip at the bottom (input-kind aware).
-- Data: state.flight {combo, comboMult, zoneIndex}, state.breakEvents (new ids only),
-- state.zones (moneyMult). Run totals reset when a run starts (phase Riding).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Clock = require(script.Parent.Parent.Clock)
local FloatText = require(script.Parent.Parent.components.FloatText)
local InkPanel = require(script.Parent.Parent.components.InkPanel)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Parent.components.Pill)
local React = require(ReplicatedStorage.Packages.React)
local Stamp = require(script.Parent.Parent.components.Stamp)
local StatPill = require(script.Parent.Parent.components.StatPill)
local StoreContext = require(script.Parent.Parent.Parent.store.StoreContext)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local useInputKind = require(script.Parent.Parent.Parent.hooks.useInputKind)
local e = React.createElement

local F = T.Flight

-- Run tally over the breakEvents stream (only the last 20 are kept, so count new ids).
local tally = { cash = 0, bones = 0, lastId = 0, phase = "", critId = 0 }
local function maxId(list: { any }?): number
    local m = 0
    local l: { any } = list or {}
    for _, ev in l do
        m = math.max(m, ev.id)
    end
    return m
end
local function updateTally(s: any)
    if s.phase == "Riding" and tally.phase ~= "Riding" then
        tally.cash, tally.bones, tally.critId = 0, 0, 0
        tally.lastId = maxId(s.breakEvents)
    end
    tally.phase = s.phase
    for _, ev in s.breakEvents or {} do
        if ev.id > tally.lastId then
            tally.cash += ev.amount or 0
            if ev.kind == "bone" then
                tally.bones += 1
            end
            if ev.crit then
                tally.critId = ev.id
            end
            tally.lastId = ev.id
        end
    end
    return tally
end

local function useRoll(target: number, duration: number): number
    local shown, setShown = React.useState(target)
    local cur = React.useRef(target)
    cur.current = shown
    React.useEffect(function()
        local from = cur.current :: number
        if from == target then
            return
        end
        local t0 = os.clock()
        local conn
        conn = RunService.Heartbeat:Connect(function()
            local k = math.clamp((os.clock() - t0) / duration, 0, 1)
            setShown(math.floor(from + (target - from) * (1 - (1 - k) ^ 4) + 0.5))
            if k >= 1 then
                conn:Disconnect()
            end
        end)
        return function()
            conn:Disconnect()
        end
    end, { target })
    return shown
end

local function Counters(p: { cash: number, bones: number })
    local M = T.Motion
    local cash = useRoll(p.cash, 0.35)
    local cashPunch, cashAnim = Motion.useValue(1)
    local bonePunch, boneAnim = Motion.useValue(1)
    local gain, setGain = React.useState({ id = 0, text = "" })
    local prevCash = React.useRef(p.cash)
    local prevBones = React.useRef(p.bones)
    React.useEffect(function()
        local d = p.cash - (prevCash.current :: number)
        if d > 0 then
            cashAnim.play(M.seq.punch)
            setGain(function(g: any)
                return { id = g.id + 1, text = "+$" .. Util.commas(d) }
            end)
        end
        prevCash.current = p.cash
    end, { p.cash })
    React.useEffect(function()
        if p.bones > (prevBones.current :: number) then
            boneAnim.play({
                { 1.22, 0.06, "outQuad" },
                { 0.97, 0.1, "inOutSine" },
                { 1, 0.1, "inOutSine" },
            })
        end
        prevBones.current = p.bones
    end, { p.bones })
    local TB = T.TopBar
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0, F.top + F.pillH / 2),
        Size = UDim2.new(1, 0, 0, TB.iconBox),
        ZIndex = 20,
    }, {
        L = e("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, F.gap),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }),
        Cash = e(StatPill.Component, {
            icon = "icon_cash",
            text = "+$" .. Util.commas(cash),
            gradient = T.Grad.cash,
            minWidth = TB.minW.cash,
            punch = cashPunch,
            float = gain.id > 0 and e(FloatText, {
                key = gain.id,
                text = gain.text,
                Position = UDim2.new(0.5, 0, 1, 14),
                rise = 30,
                ZIndex = 8,
            }) or nil,
            LayoutOrder = 1,
        }),
        Bones = e(StatPill.Component, {
            icon = "icon_bone",
            text = Util.commas(p.bones),
            gradient = T.Grad.bone,
            minWidth = TB.minW.bones,
            punch = bonePunch,
            LayoutOrder = 2,
        }),
    })
end

local COMBO_TIERS = {
    { at = 10, grad = { Color3.fromRGB(255, 190, 170), Color3.fromRGB(255, 40, 60) } },
    { at = 5, grad = T.Grad.gold },
    { at = 0, grad = T.Grad.white },
}

local function Combo(p: { combo: number, mult: number, unitsWidth: number })
    local clock = Clock.use()
    local scale, sAnim = Motion.useValue(0)
    local rot, rAnim = Motion.useValue(0)
    local prev = React.useRef(0)
    local shown = p.combo >= 2
    React.useEffect(function()
        local before = prev.current :: number
        prev.current = p.combo
        if p.combo >= 2 and p.combo > before then
            local k = 1.35 + math.min(p.combo, 12) * 0.03
            sAnim.play({
                { k, 0.06, "outQuad" },
                { 0.96, 0.12, "inOutSine" },
                { 1, 0.1, "inOutSine" },
            })
            local dir = if p.combo % 2 == 0 then 1 else -1
            rAnim.play({
                { 9 * dir, 0.05, "outQuad" },
                { -5 * dir, 0.1, "inOutSine" },
                { 0, 0.12, "inOutSine" },
            })
        elseif p.combo < 2 and before >= 2 then
            sAnim.play({ { 1.08, 0.05, "outQuad" }, { 0, 0.16, "inCubic" } })
        end
    end, { p.combo })
    local tier = COMBO_TIERS[3]
    for _, ti in COMBO_TIERS do
        if p.combo >= ti.at then
            tier = ti
            break
        end
    end
    local n = math.max(p.combo, 2)
    local word = "x" .. tostring(n)
    local w = 240
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromOffset(p.unitsWidth - F.comboRight, F.comboTop),
        Size = UDim2.fromOffset(w, 132),
        Rotation = rot,
        ZIndex = 20,
    }, {
        S = e("UIScale", { Scale = scale }),
        Count = e(StrokeText, {
            text = word,
            size = 72,
            stroke = 6,
            depth = 6,
            optical = true,
            gradient = tier.grad,
            alignX = Enum.TextXAlignment.Right,
            Size = UDim2.fromOffset(w, 76),
            ZIndex = 21,
        }),
        Word = e(StrokeText, {
            text = "COMBO!",
            role = "featureName",
            optical = true,
            gradient = tier.grad,
            alignX = Enum.TextXAlignment.Right,
            Position = UDim2.fromOffset(0, 70),
            Size = UDim2.fromOffset(w, 36),
            Rotation = Motion.wiggle(clock, 2.2),
            ZIndex = 21,
        }),
        Mult = shown and p.mult > 1 and e(Pill.Component, {
            text = "x" .. Util.commas(p.mult) .. " CASH",
            role = "tag",
            colors = { T.Color.green, T.Color.greenDark },
            height = 26,
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.fromOffset(w, 108),
            ZIndex = 21,
        }) or nil,
    })
end

local function ZoneBanner(p: { index: number, name: string, mult: number?, unitsWidth: number })
    local M = T.Motion
    local y, yAnim = Motion.useValue(-60)
    local sc, sAnim = Motion.useValue(0.6)
    React.useEffect(function()
        yAnim.play({
            { 0, 0.3, "outBack" },
            { 0, F.zoneToastHold, "linear" },
            { -90, M.dur.close + 0.06, "inCubic" },
        })
        sAnim.play({ { 1.04, 0.22, "outCubic" }, { 1, 0.1, "inOutSine" } })
    end, {})
    local zc = T.ZoneColor[p.index] or T.Color.white
    local name = string.upper(p.name)
    local nameSize = Util.fitSize(name, { 34, 24 }, T.FontEnum.title, 300)
    local multText = if p.mult and p.mult > 1
        then "x" .. (if p.mult == math.floor(p.mult)
            then tostring(p.mult)
            else string.format("%.1f", p.mult)) .. " CASH"
        else nil
    local w, h = 440, 76
    return e(InkPanel, {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = y:map(function(v: number)
            return UDim2.fromOffset(p.unitsWidth / 2, F.zoneToastY + v)
        end),
        Size = UDim2.fromOffset(w, h),
        radius = 22,
        rim = zc,
        scale = sc,
        ZIndex = 22,
    }, {
        Tag = e(Pill.Component, {
            text = "ZONE " .. tostring(p.index),
            colors = { zc:Lerp(Color3.new(1, 1, 1), 0.3), zc:Lerp(Color3.new(0, 0, 0), 0.3) },
            height = 26,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0),
            ZIndex = 25,
        }),
        Name = e(StrokeText, {
            text = name,
            size = nameSize,
            stroke = 4,
            depth = 3,
            optical = true,
            gradient = { zc:Lerp(Color3.new(1, 1, 1), 0.55), zc },
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, T.Space.m, 0.5, 4),
            Size = UDim2.fromOffset(if multText then w - 170 else w - 48, 40),
            alignX = if multText then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
            ZIndex = 24,
        }),
        Mult = multText and e(Pill.Component, {
            text = multText,
            role = "price",
            colors = { T.Color.green, T.Color.greenDark },
            height = 36,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -T.Space.s, 0.5, 4),
            ZIndex = 24,
        }) or nil,
    })
end

local function SkipHint(p: { unitsWidth: number, unitsHeight: number })
    local kind = useInputKind()
    local text = if kind == "touch"
        then "TAP TO SKIP"
        elseif kind == "pad" then "PRESS A TO SKIP"
        else "CLICK TO SKIP"
    local w = Util.textWidth(text, T.TextRole.subtitle.size, T.FontEnum.title) + 2 * T.Space.m
    local pop = Motion.useAppear(0.4, T.Motion.seq.popIn)
    return e(InkPanel, {
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.fromOffset(p.unitsWidth / 2, p.unitsHeight - T.Space.l),
        Size = UDim2.fromOffset(w, 44),
        radius = 22,
        stroke = T.Stroke.ui,
        gloss = false,
        scale = pop,
        ZIndex = 22,
    }, {
        L = e(StrokeText, { text = text, role = "subtitle", optical = true, ZIndex = 24 }),
    })
end

export type Props = { unitsWidth: number, unitsHeight: number }

return function(p: Props)
    local s = StoreContext.useSelector(function(st: any)
        local fl = st.flight
        local tl = updateTally(st)
        return {
            phase = st.phase,
            combo = fl and fl.combo or 0,
            mult = fl and fl.comboMult or 1,
            zone = fl and fl.zoneIndex or 0,
            zones = st.zones,
            cash = tl.cash,
            bones = tl.bones,
            critId = tl.critId,
        }
    end)
    local z = s.zones and s.zones[s.zone]
    local uw, uh = p.unitsWidth, p.unitsHeight
    return e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 15 }, {
        Counters = e(Counters, { cash = s.cash, bones = s.bones }),
        Combo = e(Combo, { combo = s.combo, mult = s.mult, unitsWidth = uw }),
        Crit = s.critId > 0 and e(Stamp, {
            key = "Crit" .. s.critId,
            text = "CRIT!",
            size = 72,
            gradient = { Color3.fromRGB(255, 236, 120), Color3.fromRGB(255, 70, 40) },
            Position = UDim2.fromOffset(uw / 2, uh * F.critY),
            Rotation = if s.critId % 2 == 0 then -7 else 6,
            hold = 0.55,
            ZIndex = 26,
        }) or nil,
        Zone = s.zone > 0 and z and e(ZoneBanner, {
            key = "Zone" .. s.zone,
            index = s.zone,
            name = z.name,
            mult = z.moneyMult,
            unitsWidth = uw,
        }) or nil,
        Skip = s.phase == "Stopped" and e(SkipHint, { unitsWidth = uw, unitsHeight = uh }) or nil,
    })
end
