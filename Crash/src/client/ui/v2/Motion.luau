--!strict
-- UI motion system (docs/reports/ui-motion-spec.md). Replaces the soft Flipper springs:
-- every animation is a short keyframed tween with a named easing curve and an exact
-- duration from Tokens.Motion, so motion is snappy and identical everywhere.
--
--   local v, anim = Motion.useValue(1)          -- binding + api
--   anim.play(T.Motion.seq.release)              -- keyframes { {to, dur, ease}, ... }
--   anim.to(0, 0.16, "inCubic") ; anim.set(1)
--   local press = Motion.usePress()              -- hover lift + press squash + jelly release
--   e("TextButton", Util.merge(press.events, {...}), { S = e("UIScale", { Scale = press.scale }) })
--
-- Idle helpers take the shared Clock binding and return mapped bindings (no extra Heartbeat).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local React = require(ReplicatedStorage.Packages.React)
local T = require(script.Parent.Tokens)

local Motion = {}

-- Preview only (Preview.mount{freezeAt = s}): every animation is shown frozen at `freezeAt`
-- seconds after it starts, for frame-by-frame captures of the motion. nil in the game.
Motion.freezeAt = nil :: number?

-- Easing -----------------------------------------------------------------------------------
local function outBack(t: number, s: number): number
    t -= 1
    return 1 + (s + 1) * t * t * t + s * t * t
end

Motion.ease = {
    linear = function(t: number)
        return t
    end,
    inQuad = function(t: number)
        return t * t
    end,
    outQuad = function(t: number)
        return 1 - (1 - t) * (1 - t)
    end,
    inCubic = function(t: number)
        return t * t * t
    end,
    outCubic = function(t: number)
        return 1 - (1 - t) ^ 3
    end,
    outQuart = function(t: number)
        return 1 - (1 - t) ^ 4
    end,
    outQuint = function(t: number)
        return 1 - (1 - t) ^ 5
    end,
    outExpo = function(t: number)
        return if t >= 1 then 1 else 1 - 2 ^ (-10 * t)
    end,
    inOutSine = function(t: number)
        return -(math.cos(math.pi * t) - 1) / 2
    end,
    outBack = function(t: number) -- ~8 % overshoot: pops, item reveals
        return outBack(t, T.Motion.backS)
    end,
    outBackSoft = function(t: number) -- ~4 % overshoot: hover, slides
        return outBack(t, T.Motion.backSoftS)
    end,
    inBack = function(t: number) -- small wind-up before leaving
        local s = T.Motion.backSoftS
        return (s + 1) * t * t * t - s * t * t
    end,
}

export type Key = { any } -- { to: number, dur: number, ease: string? }
export type Anim = {
    play: (keys: { Key }, delay: number?, onDone: (() -> ())?) -> (),
    to: (target: number, dur: number, ease: string?, delay: number?) -> (),
    set: (v: number) -> (),
    get: () -> number,
}

-- Binding driven by keyframed tweens. One Heartbeat connection while running, none at rest.
function Motion.useValue(initial: number): (any, Anim)
    local binding, setBinding = React.useBinding(initial)
    local ref = React.useRef(nil :: any)
    if ref.current == nil then
        local s: any = { v = initial, conn = nil }
        local function stop()
            if s.conn then
                s.conn:Disconnect()
                s.conn = nil
            end
        end
        local api: Anim
        api = {
            play = function(keys: { Key }, delay: number?, onDone: (() -> ())?)
                stop()
                if #keys == 0 then
                    return
                end
                if Motion.freezeAt ~= nil then
                    local el = (Motion.freezeAt :: number) - (delay or 0)
                    local v0 = s.v
                    for _, k in keys do
                        if el <= 0 then
                            break
                        end
                        local dur = k[2] or 0
                        local f = if dur > 0 then math.min(1, el / dur) else 1
                        local ease = Motion.ease[k[3] or "outCubic"] or Motion.ease.outCubic
                        s.v = v0 + (k[1] - v0) * ease(f)
                        el -= dur
                        v0 = k[1]
                    end
                    setBinding(s.v)
                    return
                end
                local idx, from = 1, s.v
                local t0 = os.clock() + (delay or 0)
                s.conn = RunService.Heartbeat:Connect(function()
                    local now = os.clock()
                    while true do
                        if now < t0 then
                            return
                        end
                        local k = keys[idx]
                        local dur = k[2] or 0
                        local f = if dur > 0 then math.min(1, (now - t0) / dur) else 1
                        local ease = Motion.ease[k[3] or "outCubic"] or Motion.ease.outCubic
                        s.v = from + (k[1] - from) * ease(f)
                        if f < 1 then
                            setBinding(s.v)
                            return
                        end
                        -- segment done: carry the leftover time into the next one
                        s.v = k[1]
                        from = k[1]
                        t0 += dur
                        idx += 1
                        if idx > #keys then
                            setBinding(s.v)
                            stop()
                            if onDone then
                                onDone()
                            end
                            return
                        end
                    end
                end)
            end,
            to = function(target: number, dur: number, ease: string?, delay: number?)
                api.play({ { target, dur, ease } }, delay)
            end,
            set = function(v: number)
                stop()
                s.v = v
                setBinding(v)
            end,
            get = function()
                return s.v
            end,
        }
        s.api = api
        s.stop = stop
        ref.current = s
    end
    React.useEffect(function()
        return function()
            ref.current.stop()
        end
    end, {})
    return binding, ref.current.api
end

-- Pop in once after `delay` (staggered children): 0 -> overshoot -> 1.
function Motion.useAppear(delay: number?, keys: { Key }?): any
    local v, anim = Motion.useValue(0)
    React.useEffect(function()
        anim.play(keys or T.Motion.seq.popIn, delay or 0)
    end, {})
    return v
end

-- Buttons: hover lift (PC), press squash, jelly release. `scale` and `lift` are bindings,
-- `hover` a state, `events` the React.Event handlers to merge into the button props.
export type Press = { scale: any, lift: any, hover: boolean, events: { [any]: any } }
function Motion.usePress(
    opts: { hoverScale: number?, onClick: (() -> ())?, disabled: boolean? }?
): Press
    local o = opts or {}
    local scale, sAnim = Motion.useValue(1)
    local lift, lAnim = Motion.useValue(0)
    local hover, setHover = React.useState(false)
    local hoverRef = React.useRef(false)
    local M = T.Motion
    local hs = o.hoverScale or M.hoverScale
    local onClick = React.useRef(o.onClick)
    onClick.current = o.onClick
    local events = React.useMemo(function()
        return {
            [React.Event.MouseEnter] = function()
                hoverRef.current = true
                setHover(true)
                sAnim.to(hs, M.dur.hover, "outBackSoft")
                lAnim.to(-M.hoverLift, M.dur.hover, "outCubic")
            end,
            [React.Event.MouseLeave] = function()
                hoverRef.current = false
                setHover(false)
                sAnim.to(1, M.dur.hoverOut, "outCubic")
                lAnim.to(0, M.dur.hoverOut, "outCubic")
            end,
            [React.Event.MouseButton1Down] = function()
                sAnim.play(M.seq.press)
                lAnim.to(M.pressDrop, M.dur.press, "outQuad")
            end,
            [React.Event.MouseButton1Up] = function()
                local rest = if hoverRef.current then hs else 1
                sAnim.play(Motion.release(rest))
                lAnim.to(if hoverRef.current then -M.hoverLift else 0, M.dur.release, "outBackSoft")
            end,
            [React.Event.Activated] = function()
                -- touch taps never fire Up after Down on some devices: always finish the jelly
                if not hoverRef.current then
                    sAnim.play(Motion.release(1))
                    lAnim.to(0, M.dur.release, "outBackSoft")
                end
                if onClick.current then
                    onClick.current()
                end
            end,
        }
    end, {})
    return { scale = scale, lift = lift, hover = hover, events = events }
end

-- Jelly release keys ending at `rest` (1 or the hover scale).
function Motion.release(rest: number): { Key }
    local M = T.Motion
    return {
        { rest * M.releaseOver, M.dur.release * 0.38, "outQuad" },
        { rest * M.releaseUnder, M.dur.release * 0.3, "inOutSine" },
        { rest, M.dur.release * 0.32, "inOutSine" },
    }
end

-- Window closing context (AppV2 presence keeps a closing window for Tokens.Motion.dur.close).
Motion.ClosingContext = React.createContext(false)
function Motion.useClosing(): boolean
    return React.useContext(Motion.ClosingContext)
end

-- Idle helpers (shared clock) ------------------------------------------------------------
local function cycle(t: number, period: number, phase: number?): number
    return ((t + (phase or 0)) % period) / period
end

-- Shine band offset for a UIGradient (Rotation 20): rests off-screen, then one fast eased
-- sweep (`Tokens.Motion.shine.sweep` s) every `period` s.
function Motion.shine(clock: any, period: number?, phase: number?): any
    local S = T.Motion.shine
    local per = period or S.period
    return clock:map(function(t: number)
        local local_t = ((t + (phase or 0)) % per)
        local f = math.clamp(local_t / S.sweep, 0, 1)
        return Vector2.new(-1.2 + 2.4 * Motion.ease.inOutSine(f), 0)
    end)
end

-- Main-action "heartbeat": two quick beats (1.06, 1.03) then rest; synced with the shine.
function Motion.heartbeat(clock: any, period: number?, phase: number?): any
    local per = period or T.Motion.shine.period
    local amp = T.Motion.beatAmp
    return clock:map(function(t: number)
        local x = ((t + (phase or 0)) % per)
        local function beat(c: number, a: number)
            local d = (x - c) / 0.11
            return if math.abs(d) < 1 then a * (1 - d * d) else 0
        end
        return 1 + beat(0.12, amp) + beat(0.38, amp * 0.5)
    end)
end

-- Attention wiggle (badged buttons): rotation -8, 8, -5, 3, 0 over 0.5 s, every period.
function Motion.wiggle(clock: any, period: number, phase: number?): any
    return clock:map(function(t: number)
        local x = ((t + (phase or 0)) % period)
        if x > 0.5 then
            return 0
        end
        local decay = 1 - x / 0.5
        return math.sin(x * 38) * 9 * decay
    end)
end

-- Badge hop: y offset, a quick hop with a squash landing, every period.
function Motion.hop(clock: any, period: number, phase: number?): any
    return clock:map(function(t: number)
        local x = ((t + (phase or 0)) % period)
        if x > 0.36 then
            return 0
        end
        local f = x / 0.36
        return -T.Motion.hopHeight * math.sin(f * math.pi) * (1 - f * 0.3)
    end)
end

-- Pointer nudge (onboarding arrows): a quick eased poke toward the target and back, then a
-- short rest, every period. Returns an offset 0..amp (units).
function Motion.nudge(clock: any, period: number, amp: number, phase: number?): any
    return clock:map(function(t: number)
        local x = ((t + (phase or 0)) % period) / period
        if x > 0.7 then
            return 0
        end
        return amp * math.sin((x / 0.7) * math.pi) ^ 2
    end)
end

-- Slow rotation for ray bursts (deg).
function Motion.spin(clock: any, degPerSec: number, phase: number?): any
    return clock:map(function(t: number)
        return (t * degPerSec + (phase or 0)) % 360
    end)
end

-- Sparkle twinkle 0..1: quick flash then rest (not a constant sine).
function Motion.twinkle(clock: any, period: number, phase: number?): any
    return clock:map(function(t: number)
        local f = cycle(t, period, phase)
        if f > 0.3 then
            return 0
        end
        return math.sin(f / 0.3 * math.pi)
    end)
end

-- Blur behind open windows (BlurEffect on the camera; UI is never blurred).
local TweenService = game:GetService("TweenService")
function Motion.useBlur(active: boolean)
    local blurRef = React.useRef(nil :: BlurEffect?)
    React.useEffect(function()
        local cam = workspace.CurrentCamera
        if not cam then
            return
        end
        local b = Instance.new("BlurEffect")
        b.Name = "_UIWindowBlur"
        b.Size = 0
        b.Parent = cam
        blurRef.current = b
        return function()
            b:Destroy()
        end
    end, {})
    React.useEffect(function()
        local b = blurRef.current
        if not b then
            return
        end
        local M = T.Motion
        local info = if active
            then TweenInfo.new(M.dur.dim, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            else TweenInfo.new(M.dur.close, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        TweenService:Create(b, info, { Size = if active then M.blur else 0 }):Play()
    end, { active })
end

return Motion
