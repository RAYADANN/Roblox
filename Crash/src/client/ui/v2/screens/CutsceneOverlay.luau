--!strict
-- Case-opening cutscene chrome in Style V2 (contracts §33, docs/reports/coder-cutscene.md).
-- Replaces the coder's placeholder CaseCutsceneChrome (hidden at UI start), driven only by
-- state.cutscene { id, active, phase, skippable, upgraded, step, stepRarity, payload }:
--   letterbox   ink bars with a rarity-coloured inner rim that follows the colour ladder,
--               "CRASH TEST #N" in the top bar; bars slide in on Prep, out on Card/Exit;
--   SKIP        V2 plate (52 tall = 44 pt+), bottom-right in the bar, only while skippable;
--   ladder      the honest colour ladder as a word + 6 pips: "RARE..." "EPIC..." "LEGENDARY!"
--               (one punch per step, never above the result: the step comes from the cutscene);
--   UPGRADE!    big stamp on the upgrade beat, re-punched on every further step;
--   CRASH!      short comic stamp on the impact;
--   flashes     exact beat flashes from state.cutscene.flash {kind, n, t, duration, color, alpha,
--               mode} (coder-followups-02-11 §1): react when `n` changes; mode "out" = flash
--               at alpha then fade over duration, "in" = fade TO colour over duration. Kinds:
--               prep_in/out, tarp, upgrade, impact, wall, reveal, fill, mutation, exit_in/out.
--               Phase-timed approximations remain only as a fallback for a cutscene module
--               that does not publish flash events.
-- Frames are never Active, so a tap anywhere still reaches the cutscene's tap-to-skip.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Motion = require(script.Parent.Parent.Motion)
local PlateButton = require(script.Parent.Parent.components.PlateButton)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Props = {
    cutscene: any?, -- state.cutscene (nil when idle)
    unitsWidth: number,
    unitsHeight: number,
    onSkip: () -> (),
}

local K = T.Cutscene
local STEP_RARITY = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }
local RESULT_STEP = {
    Common = 1,
    Uncommon = 2,
    Rare = 3,
    Epic = 4,
    Legendary = 5,
    Mythic = 6,
    Exclusive = 6,
    Secret = 6,
}
local LADDER_PHASES = { Prep = true, Hold = true, Runup = true, Upgrade = true, Impact = true }
local BAR_PHASES = {
    Prep = true,
    Hold = true,
    Runup = true,
    Upgrade = true,
    Impact = true,
    Wall = true,
    Reveal = true,
}

local function rarityOf(name: string?): any
    return T.Rarity[name or "Common"] or T.Rarity.Common
end

-- Stamp that slams in on mount (1.8 -> 1, ease-in) and punches when `punch` changes.
local function Slam(p: {
    text: string,
    grad: { Color3 },
    size: number,
    scale: number,
    Position: UDim2,
    rot: number,
    punch: any?,
    ZIndex: number,
})
    local s, anim = Motion.useValue(0)
    React.useEffect(function()
        anim.play({
            { 1.8, 0, "linear" },
            { 1, 0.14, "inQuad" },
            { 1.06, 0.05, "outQuad" },
            { 1, 0.08, "inOutSine" },
        })
    end, {})
    local first = React.useRef(true)
    React.useEffect(function()
        if first.current then
            first.current = false
            return
        end
        anim.play({ { 1.22, 0.06, "outQuad" }, { 0.97, 0.1, "inOutSine" }, { 1, 0.1, "inOutSine" } })
    end, { p.punch })
    local w = Util.textWidth(p.text, p.size, T.FontEnum.title) + p.size
    return e(StrokeText, {
        scale = s:map(function(v: number)
            return v * p.scale
        end),
        text = p.text,
        size = p.size,
        stroke = math.max(3, math.floor(p.size / 8)),
        depth = math.max(3, math.floor(p.size / 9)),
        optical = true,
        gradient = p.grad,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = p.Position,
        Size = UDim2.fromOffset(w, p.size + 16),
        Rotation = p.rot,
        ZIndex = p.ZIndex,
    })
end

-- 6 ladder pips (the 3D rarity lamps, mirrored in the UI).
local function Pips(p: { step: number, Position: UDim2 })
    local kids: { [string]: any } = {}
    local total = 6 * K.pipW + 5 * K.pipGap
    for i = 1, 6 do
        local lit = i <= p.step
        local r = rarityOf(STEP_RARITY[i])
        kids["P" .. i] = e("Frame", {
            BackgroundColor3 = if lit then r.main else T.Color.pill,
            BackgroundTransparency = if lit then 0 else 0.25,
            Position = UDim2.fromOffset((i - 1) * (K.pipW + K.pipGap), 0),
            Size = UDim2.fromOffset(K.pipW, K.pipH),
            ZIndex = 31,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
            S = e("UIStroke", {
                Thickness = 2,
                Color = T.Ink,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            }),
            G = lit and e("UIGradient", {
                Rotation = 90,
                Color = ColorSequence.new(r.light, r.main),
            }) or nil,
        })
    end
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = p.Position,
        Size = UDim2.fromOffset(total, K.pipH),
        ZIndex = 31,
    }, kids)
end

-- SKIP: pops in when the cutscene becomes skippable (from 0.6 s, never on a forced full play).
local function SkipButton(p: { onSkip: () -> () })
    local v = Motion.useAppear(0, T.Motion.seq.reveal)
    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 24,
    }, {
        S = e("UIScale", { Scale = v }),
        B = e(PlateButton, {
            text = "SKIP >>",
            width = K.skipW,
            height = K.skipH,
            ZIndex = 24,
            onClick = function()
                if RunService:IsStudio() then -- test hook: count UI SKIP presses
                    local lp = Players.LocalPlayer
                    lp:SetAttribute("UiSkipClicks", (lp:GetAttribute("UiSkipClicks") or 0) + 1)
                end
                p.onSkip()
            end,
        }),
    })
end

return function(p: Props)
    local cs = p.cutscene
    local uw, uh = p.unitsWidth, p.unitsHeight
    local bleed = T.Window.bleed
    local barH = math.floor(uh * K.barFrac + 0.5)

    -- letterbox ---------------------------------------------------------------------------
    local bars, barsAnim = Motion.useValue(0)
    local barsOn = cs ~= nil
        and cs.active == true
        and cs.fast ~= true
        and BAR_PHASES[cs.phase] == true
    React.useEffect(function()
        if barsOn then
            barsAnim.to(1, 0.3, "outQuint")
        else
            barsAnim.to(0, 0.22, "inCubic")
        end
    end, { barsOn })

    -- flashes (the coder's chrome is hidden, so the beat flashes live here) -------------------
    local flash, flashAnim = Motion.useValue(0)
    local flashColor, setFlashColor = React.useBinding(Color3.new(1, 1, 1))
    -- exact flash events (preferred) ------------------------------------------------------
    local flashEv = cs and cs.flash
    local hasEvents = React.useRef(false)
    local lastKind = React.useRef(nil :: string?)
    React.useEffect(function()
        local f = flashEv
        if f == nil or f.n == nil then
            return
        end
        hasEvents.current = true
        lastKind.current = f.kind
        local col: Color3 = if typeof(f.color) == "Color3" then f.color else Color3.new(1, 1, 1)
        local alpha = if type(f.alpha) == "number" then f.alpha else 1
        local dur = if type(f.duration) == "number" then math.max(0.01, f.duration) else 0.2
        setFlashColor(col)
        if f.mode == "in" then
            flashAnim.to(alpha, dur, "inQuad")
        else
            flashAnim.play({ { alpha, 0, "linear" }, { 0, dur, "inQuad" } })
        end
    end, { if flashEv then tostring(cs and cs.id) .. ":" .. tostring(flashEv.n) else "" })

    local last = React.useRef({ id = nil :: any, phase = nil :: any, step = nil :: any })
    React.useEffect(function()
        local prev = last.current
        local threads: { thread } = {}
        local function fl(alpha: number, time: number, color: Color3?, delay: number?)
            local function go()
                setFlashColor(color or Color3.new(1, 1, 1))
                flashAnim.play({ { alpha, 0, "linear" }, { 0, time, "inQuad" } })
            end
            if delay and delay > 0 then
                table.insert(threads, task.delay(delay, go))
            else
                go()
            end
        end
        if cs == nil then
            -- exit_out normally arrives right before the state goes nil; if it did not, still
            -- cut back to the garage under white
            if
                prev.phase == "Exit" and (not hasEvents.current or lastKind.current ~= "exit_out")
            then
                fl(1, 0.27)
            end
            last.current = { id = nil, phase = nil, step = nil }
            return
        end
        if hasEvents.current then
            -- the cutscene publishes exact flashes: no phase-timed approximations
            last.current = { id = cs.id, phase = cs.phase, step = cs.step }
            return
        end
        local phase, step = cs.phase, cs.step
        local result = rarityOf(cs.payload and cs.payload.rarity)
        if cs.id ~= prev.id or phase ~= prev.phase then
            if phase == "Prep" then
                -- white-out over the cut into the box, then fade
                setFlashColor(Color3.new(1, 1, 1))
                flashAnim.play({
                    { 1, 0.18, "inQuad" },
                    { 1, 0.04, "linear" },
                    { 0, 0.27, "inQuad" },
                })
            elseif phase == "Hold" then
                fl(
                    0.35,
                    0.25,
                    result.main,
                    if cs.payload and cs.payload.rarity == "Exclusive" then 1.08 else 0.96
                )
            elseif phase == "Upgrade" then
                fl(0.45, 0.2, rarityOf(cs.stepRarity).main)
            elseif phase == "Impact" then
                fl(0.85, 0.12)
            elseif phase == "Wall" then
                fl(0.5, 0.2, result.main, 0.25)
            elseif phase == "Reveal" then
                fl(0.9, 0.2)
                fl(0.4, 0.18, result.main, 0.68) -- silhouette fills with colour
            elseif phase == "Mutation" then
                fl(0.5, 0.25)
            elseif phase == "Exit" then
                setFlashColor(Color3.new(1, 1, 1))
                flashAnim.to(1, 0.18, "inQuad")
            end
        elseif phase == "Upgrade" and step ~= prev.step then
            fl(0.45, 0.2, rarityOf(cs.stepRarity).main)
        end
        last.current = { id = cs.id, phase = phase, step = step }
        return function()
            for _, th in threads do
                pcall(task.cancel, th)
            end
        end
    end, { cs and cs.id, cs and cs.phase, cs and cs.step, cs == nil } :: { any })

    local kids: { [string]: any } = {}
    local stepRarity = rarityOf(cs and cs.stepRarity)
    local rim = if cs
            and cs.long
            and cs.payload
            and cs.payload.rarity == "Exclusive"
        then T.Rarity.Exclusive.accent
        else stepRarity.main

    -- bars (always mounted so they can slide out)
    local function bar(top: boolean)
        return e("Frame", {
            BackgroundColor3 = K.barColor,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, if top then 1 else 0),
            Position = bars:map(function(v: number)
                return if top
                    then UDim2.new(0.5, 0, 0, barH * v)
                    else UDim2.new(0.5, 0, 1, -barH * v)
            end),
            Size = UDim2.new(1, bleed * 2, 0, barH + bleed),
            -- fully retracted bars sit in the bleed above / below the safe area: hide them, or
            -- the top one would darken the Roblox top-bar strip and its glow would peek in
            Visible = bars:map(function(v: number)
                return v > 0.01
            end),
            ZIndex = 20,
        }, {
            Rim = e("Frame", {
                BackgroundColor3 = rim,
                BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0, if top then 1 else 0),
                Position = UDim2.fromScale(0, if top then 1 else 0),
                Size = UDim2.new(1, 0, 0, K.rimH),
                ZIndex = 22,
            }, {
                G = e("UIGradient", {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(0.3, 0.1),
                        NumberSequenceKeypoint.new(0.7, 0.1),
                        NumberSequenceKeypoint.new(1, 1),
                    }),
                }),
            }),
            -- soft rarity light spilling from the bar edge into the picture
            Glow = e("Frame", {
                BackgroundColor3 = rim,
                BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0, if top then 0 else 1),
                Position = UDim2.fromScale(0, if top then 1 else 0),
                Size = UDim2.new(1, 0, 0, 22),
                ZIndex = 21,
            }, {
                G = e("UIGradient", {
                    Rotation = 90,
                    Transparency = if top
                        then NumberSequence.new(0.6, 1)
                        else NumberSequence.new(1, 0.6),
                }),
            }),
        })
    end
    kids.BarTop = bar(true)
    kids.BarBottom = bar(false)

    if cs and cs.active and not cs.fast and BAR_PHASES[cs.phase] then
        local n = cs.payload and cs.payload.casesOpened
        kids.Title = e(StrokeText, {
            text = if n and n > 0 then "CRASH TEST  #" .. Util.commas(n) else "CRASH TEST",
            role = "tag",
            gradient = T.Grad.gold,
            optical = true,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = bars:map(function(v: number)
                return UDim2.fromOffset(uw / 2, barH * v - barH / 2)
            end),
            Size = UDim2.fromOffset(320, 24),
            ZIndex = 23,
        })
    end

    if cs and cs.skippable then
        kids.Skip = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.fromOffset(uw - T.Hud.margin, uh - barH / 2),
            Size = UDim2.fromOffset(K.skipW, K.skipH),
            ZIndex = 24,
        }, {
            In = e(SkipButton, { onSkip = p.onSkip }),
        })
    end

    -- colour ladder ---------------------------------------------------------------------------
    if cs and cs.active and not cs.fast and LADDER_PHASES[cs.phase] then
        local step = math.clamp(cs.step or 1, 1, 6)
        local final = RESULT_STEP[cs.payload and cs.payload.rarity or "Common"] or 1
        local r = rarityOf(STEP_RARITY[step])
        local word = r.label .. (if step < final then "..." else "!")
        local y = uh * K.ladderY
        kids.Ladder = e(Slam, {
            key = "L" .. cs.id .. "_" .. step,
            text = word,
            grad = { r.light, r.main },
            size = T.Text.hero,
            scale = if step >= final then 1.2 else 1,
            Position = UDim2.fromOffset(uw / 2, y),
            rot = 0,
            ZIndex = 30,
        })
        kids.Pips = e(Pips, { step = step, Position = UDim2.fromOffset(uw / 2, y + 48) })
    end

    -- UPGRADE! beat
    if cs and cs.active and cs.upgraded and (cs.phase == "Upgrade") then
        local r = rarityOf(cs.stepRarity)
        kids.Upgrade = e(Slam, {
            key = "U" .. cs.id,
            text = "UPGRADE!",
            grad = { r.light, r.main },
            size = T.Text.hero,
            scale = 1.45,
            punch = cs.step,
            Position = UDim2.fromOffset(uw / 2, uh * K.upgradeY),
            rot = -6,
            ZIndex = 32,
        })
    end

    -- CRASH! on the impact
    if cs and cs.active and cs.phase == "Impact" then
        kids.Crash = e(Slam, {
            key = "C" .. cs.id,
            text = "CRASH!",
            grad = T.Grad.red,
            size = T.Text.hero,
            scale = 1.3,
            Position = UDim2.fromOffset(uw * 0.66, uh * K.crashY),
            rot = -10,
            ZIndex = 32,
        })
    end

    kids.Flash = e("Frame", {
        BackgroundColor3 = flashColor,
        BackgroundTransparency = flash:map(function(v: number)
            return 1 - v
        end),
        Visible = flash:map(function(v: number)
            return v > 0.002 -- not in the hit path between flashes (SKIP stays clickable)
        end),
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, bleed * 2, 1, bleed * 2),
        ZIndex = 90,
    })

    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 70,
    }, kids)
end
