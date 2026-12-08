--!strict
-- First-session onboarding (GDD-core-v3 §2 "minute 1-5", §9.7). Show, don't tell: one hint
-- bubble at a time + a pointer at the thing to touch (a world beacon over the target, clamped
-- to the screen edge when it is off-screen, or an arrow at the HUD button). Steps come from
-- the real state, so the flow survives rejoins without its own save:
--   1 WALK TO THE LAUNCH PAD / PRESS E TO START       (first run; beacon on the nearest StartPad)
--   2 timing                                           (TimingV2 shows its own pointer: tutorial)
--   - run 1 ends at the Forest gate -> Need-a-ride full screen (NeedRideV2, GET -> Toolbox)
--   3 RUN AGAIN: EARN $1,200 (progress)  or  BUY A TOOLBOX (beacon on the Case Shop, arrow at
--     CASES; the shop opens focused on the Toolbox)
--   4 OPEN YOUR CASE IN THE GARAGE (timer while unpacking; arrow at GARAGE) -> cutscene
--   5 EQUIP YOUR NEW RIDE (if the Uncommon is not ridden) -> SMASH THE FOREST GATE! (beacon
--     on the pad)
-- Done when zone 2 is unlocked (unlockedZones / bestDepth), when state.tutorialDone is true
-- (coder field, persisted), or after SKIP (session + LocalPlayer attribute TutorialSkipped,
-- plus actions.setTutorialDone() when the coder adds it).
-- Hidden while any window or the cutscene is up.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Arrow = require(script.Parent.Parent.components.Arrow)
local Clock = require(script.Parent.Parent.Clock)
local InkPanel = require(script.Parent.Parent.components.InkPanel)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Parent.components.Pill)
local PlateButton = require(script.Parent.Parent.components.PlateButton)
local React = require(ReplicatedStorage.Packages.React)
local StoreContext = require(script.Parent.Parent.Parent.store.StoreContext)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local useInputKind = require(script.Parent.Parent.Parent.hooks.useInputKind)
local e = React.createElement

local TU = T.Tutorial
local H = T.Hud
local NEAR_PAD = 12
local FIRST_GATE_ZONE = 2

export type Props = {
    unitsWidth: number,
    unitsHeight: number,
    hidden: boolean, -- a window / the cutscene is up
    onSkip: () -> (),
}

-- ---------------------------------------------------------------------------------------
local function startPads(): { BasePart }
    local list: { BasePart } = {}
    local map = workspace:FindFirstChild("Map")
    local lanes = map and map:FindFirstChild("LaunchLanes")
    if lanes then
        for _, lane in lanes:GetChildren() do
            local pad = lane:FindFirstChild("StartPad")
            if pad and pad:IsA("BasePart") then
                table.insert(list, pad)
            end
        end
    end
    return list
end

local function rootPos(): Vector3?
    local char = Players.LocalPlayer and Players.LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    return if root and root:IsA("BasePart") then root.Position else nil
end

-- World target for a beacon: nearest StartPad / the Case Shop stall.
local function targetPos(kind: string): Vector3?
    if kind == "pad" then
        local me = rootPos()
        local best, bd = nil, math.huge
        for _, pad in startPads() do
            local d = if me then (pad.Position - me).Magnitude else 0
            if d < bd then
                best, bd = pad, d
            end
        end
        return best and best.Position + Vector3.new(0, best.Size.Y / 2 + 5, 0)
    elseif kind == "shop" then
        local map = workspace:FindFirstChild("Map")
        local hub = map and map:FindFirstChild("Hub")
        local m = hub and hub:FindFirstChild("CaseShop")
        if m and m:IsA("Model") then
            local cf, size = m:GetBoundingBox()
            return cf.Position + Vector3.new(0, size.Y / 2 + 3, 0)
        elseif m and m:IsA("BasePart") then
            return m.Position + Vector3.new(0, m.Size.Y / 2 + 3, 0)
        end
    end
    return nil
end

local function useNearPad(active: boolean): boolean
    local near, setNear = React.useState(false)
    React.useEffect(function(): (() -> ())?
        if not active then
            setNear(false)
            return nil
        end
        local alive = true
        task.spawn(function()
            while alive do
                local me = rootPos()
                local isNear = false
                if me then
                    for _, pad in startPads() do
                        local d = (me - pad.Position) * Vector3.new(1, 0, 1)
                        if d.Magnitude <= NEAR_PAD + math.max(pad.Size.X, pad.Size.Z) / 2 then
                            isNear = true
                        end
                    end
                end
                setNear(isNear)
                task.wait(0.25)
            end
        end)
        return function()
            alive = false
        end
    end, { active })
    return near
end

-- Beacon: arrow over a world point; off-screen / behind -> on the screen edge, pointing at it.
local function Beacon(p: { kind: string, label: string, unitsWidth: number, unitsHeight: number })
    local clock = Clock.use()
    local ref = React.useRef(nil :: Frame?)
    local pos, setPos = React.useBinding(Vector2.new(-999, -999))
    local rot, setRot = React.useBinding(0)
    local onScreen, setOn = React.useBinding(true)
    React.useEffect(function()
        local conn = RunService.RenderStepped:Connect(function()
            local f = ref.current
            local cam = workspace.CurrentCamera
            local target = targetPos(p.kind)
            if not f or not cam or not target then
                setPos(Vector2.new(-999, -999))
                return
            end
            local scale = f.AbsoluteSize.X / math.max(1, p.unitsWidth)
            local vp, inFront = cam:WorldToViewportPoint(target)
            -- viewport pixels -> this frame's units (the ScreenGui starts below the Roblox
            -- top-bar inset, AbsolutePosition is relative to that origin)
            local inset = GuiService:GetGuiInset()
            local x = (vp.X - inset.X - f.AbsolutePosition.X) / scale
            local y = (vp.Y - inset.Y - f.AbsolutePosition.Y) / scale
            local m = TU.edge
            if
                inFront
                and x > m
                and x < p.unitsWidth - m
                and y > m + 40
                and y < p.unitsHeight - m
            then
                setOn(true)
                setPos(Vector2.new(x, y))
                setRot(0)
                return
            end
            setOn(false)
            local cx, cy = p.unitsWidth / 2, p.unitsHeight / 2
            local dx, dy = x - cx, y - cy
            if not inFront then
                dx, dy = -dx, -dy
                if math.abs(dy) < 1 and math.abs(dx) < 1 then
                    dy = 1
                end
            end
            local k = math.min(
                (cx - m) / math.max(math.abs(dx), 0.001),
                (cy - m - 30) / math.max(math.abs(dy), 0.001)
            )
            setPos(Vector2.new(cx + dx * k, cy + dy * k))
            -- the arrow points down at 0 deg: rotate so its tip faces (dx, dy)
            setRot(math.deg(math.atan2(dy, dx)) - 90)
        end)
        return function()
            conn:Disconnect()
        end
    end, { p.kind, p.unitsWidth, p.unitsHeight } :: { any })
    local nudge = Motion.nudge(clock, 0.9, 12)
    local A = TU.arrow
    return e("Frame", {
        ref = ref,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 35,
    }, {
        Holder = e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = pos:map(function(v: Vector2)
                return UDim2.fromOffset(v.X, v.Y)
            end),
            Size = UDim2.fromOffset(1, 1),
            Rotation = rot,
            ZIndex = 35,
        }, {
            -- tip at the holder centre: on screen the arrow sits above the target and pokes down;
            -- on the edge it points outward toward the target
            Arrow = e(Arrow, {
                size = A,
                AnchorPoint = Vector2.new(0.5, 1),
                Position = React.joinBindings({ nudge, onScreen }):map(function(v: { any })
                    local off = if v[2] then 0 else A * 0.2
                    return UDim2.fromOffset(0, -off + v[1] - 4)
                end),
                ZIndex = 36,
            }),
        }),
        Label = e(Pill.Component, {
            text = p.label,
            role = "subtitle",
            colors = T.Grad.gold,
            textGradient = T.Grad.white,
            height = 34,
            AnchorPoint = Vector2.new(0.5, 1),
            Position = React.joinBindings({ pos, onScreen }):map(function(v: { any })
                local pt: Vector2 = v[1]
                if v[2] then
                    return UDim2.fromOffset(pt.X, pt.Y - A - 18)
                end
                -- on the edge: keep the label inside, next to the arrow
                local x = math.clamp(pt.X, 120, p.unitsWidth - 120)
                local y = math.clamp(pt.Y + 60, 90, p.unitsHeight - 20)
                return UDim2.fromOffset(x, y)
            end),
            ZIndex = 37,
        }),
    })
end

-- Arrow pointing left at a HUD menu plate (HudV2 grid: 2 columns, Shop/Cases/Garage/...).
local MENU_INDEX = { Cases = 2, Garage = 3 }
local function HudPointer(p: { id: string, unitsHeight: number })
    local clock = Clock.use()
    local i = MENU_INDEX[p.id] or 3
    local rows = 4
    local gridH = rows * H.cellH + (rows - 1) * H.gapY
    local col = (i - 1) % H.cols
    local row = (i - 1) // H.cols
    local gx = H.margin + col * (H.cellW + H.gapX) + H.cellW / 2
    local gy = p.unitsHeight / 2
        + H.centerOffsetY
        - gridH / 2
        + row * (H.cellH + H.gapY)
        + H.plateTop
        + H.plate / 2
    local right = H.margin + H.cols * H.cellW + (H.cols - 1) * H.gapX
    local tipX = math.max(gx + H.plate / 2 + 6, right + 6)
    local nudge = Motion.nudge(clock, 0.9, 12)
    return e(Arrow, {
        size = TU.arrow,
        AnchorPoint = Vector2.new(0.5, 0.5),
        -- rotated 90: the tip (bottom of the box) points left
        Position = nudge:map(function(v: number)
            return UDim2.fromOffset(tipX + TU.arrow * 0.5 + v, gy)
        end),
        Rotation = 90,
        ZIndex = 36,
    })
end

local function Bubble(p: {
    text: string,
    step: number,
    steps: number,
    progress: number?,
    unitsWidth: number,
    onSkip: () -> (),
})
    local pop = Motion.useAppear(0, T.Motion.seq.reveal)
    local tw = Util.textWidth(p.text, T.TextRole.cardName.size, T.FontEnum.title) + 8
    local skipW = 96
    local w = math.min(p.unitsWidth - 2 * T.Space.m, tw + 2 * T.Space.m + skipW + T.Space.s + 70)
    local h = TU.bubbleH + (if p.progress then 14 else 0)
    return e(InkPanel, {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.fromOffset(p.unitsWidth / 2, TU.bubbleY),
        Size = UDim2.fromOffset(w, h),
        radius = 22,
        rim = Color3.fromRGB(255, 214, 64),
        scale = pop,
        ZIndex = 38,
    }, {
        Step = e(Pill.Component, {
            text = tostring(p.step) .. "/" .. tostring(p.steps),
            colors = T.Grad.gold,
            height = 26,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0, 34, 0, h / 2),
            ZIndex = 40,
        }),
        Text = e(StrokeText, {
            text = p.text,
            role = "cardName",
            optical = true,
            alignX = Enum.TextXAlignment.Left,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 68, 0, if p.progress then h / 2 - 6 else h / 2),
            Size = UDim2.new(1, -68 - skipW - T.Space.s, 0, 30),
            ZIndex = 40,
        }),
        Bar = p.progress and e("Frame", {
            BackgroundColor3 = T.Ink,
            Position = UDim2.new(0, 68, 1, -18),
            Size = UDim2.new(1, -68 - skipW - T.Space.s - 8, 0, 10),
            ZIndex = 40,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
            F = e("Frame", {
                BackgroundColor3 = T.Color.green,
                Size = UDim2.fromScale(math.clamp(p.progress or 0, 0.03, 1), 1),
                ZIndex = 41,
            }, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
        }) or nil,
        Skip = e(PlateButton, {
            text = "SKIP",
            role = "subtitle",
            width = skipW,
            height = T.Hit,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -6, 0, h / 2),
            ZIndex = 41,
            onClick = p.onSkip,
        }),
    })
end

local function fmtTimer(sec: number): string
    sec = math.max(0, math.ceil(sec))
    return string.format("%d:%02d", sec // 60, sec % 60)
end

-- Pure step logic (exported for previews / tests).
local function compute(st: any, near: boolean, now: number, kind: string): any?
    local zones = st.zones or {}
    local z2 = zones[FIRST_GATE_ZONE]
    for _, zi in st.unlockedZones or {} do
        if zi >= FIRST_GATE_ZONE then
            return nil
        end
    end
    if z2 and (st.bestDepth or 0) >= (z2.topDepth or math.huge) then
        return nil
    end
    local runs = st.runsCompleted or 0
    if st.phase ~= "Hub" then
        return nil
    end
    if runs == 0 then
        if near then
            local txt = if kind == "touch"
                then "TAP START TO LAUNCH!"
                elseif kind == "pad" then "PRESS A TO LAUNCH!"
                else "PRESS E TO LAUNCH!"
            return { step = 1, text = txt }
        end
        return { step = 1, text = "WALK TO THE LAUNCH PAD", beacon = "pad", label = "LAUNCH" }
    end
    local sel = nil
    local ownsGateRide = nil
    for _, v in st.vehicles or {} do
        if v.uid == st.selectedUid then
            sel = v
        end
        if (v.reachZone or 1) >= FIRST_GATE_ZONE then
            ownsGateRide = v
        end
    end
    local name = if z2 then string.upper(z2.name) else "FOREST"
    if sel and (sel.reachZone or 1) >= FIRST_GATE_ZONE then
        return {
            step = 5,
            text = "NOW SMASH THE " .. name .. " GATE!",
            beacon = "pad",
            label = "LAUNCH",
        }
    end
    if ownsGateRide then
        return { step = 5, text = "EQUIP YOUR NEW RIDE IN THE GARAGE", hud = "Garage" }
    end
    for _, s in st.slots or {} do
        if s.kind == "Case" then
            local left = (s.readyAt or 0) - now
            if left <= 0 then
                return {
                    step = 4,
                    text = "YOUR CASE IS READY! OPEN IT IN THE GARAGE",
                    hud = "Garage",
                }
            end
            return {
                step = 4,
                text = "UNPACKING... " .. fmtTimer(left) .. "  OPEN IT IN THE GARAGE",
                hud = "Garage",
            }
        end
    end
    local price = 1200
    for _, it in st.caseShop or {} do
        if (it.caseId or it.tier) == "Toolbox" then
            price = it.price or price
        end
    end
    local coins = st.coins or 0
    if coins >= price then
        return {
            step = 3,
            text = "BUY A TOOLBOX AT THE CASE SHOP",
            beacon = "shop",
            label = "CASES",
            hud = "Cases",
        }
    end
    return {
        step = 3,
        text = "RUN AGAIN: EARN $" .. Util.commas(price) .. " FOR A TOOLBOX",
        progress = coins / price,
        beacon = "pad",
        label = "LAUNCH",
    }
end

local skippedThisSession = false

local function Tutorial(p: Props)
    local kind = useInputKind()
    local st = StoreContext.useSelector(function(s: any)
        return {
            phase = s.phase,
            runsCompleted = s.runsCompleted,
            unlockedZones = s.unlockedZones,
            bestDepth = s.bestDepth,
            zones = s.zones,
            vehicles = s.vehicles,
            selectedUid = s.selectedUid,
            slots = s.slots,
            caseShop = s.caseShop,
            coins = s.coins,
            done = (s :: any).tutorialDone == true,
        }
    end)
    local skipped, setSkipped = React.useState(function()
        local lp = Players.LocalPlayer
        return skippedThisSession or (lp ~= nil and lp:GetAttribute("TutorialSkipped") == true)
    end)
    local now, setNow = React.useState(workspace:GetServerTimeNow())
    React.useEffect(function()
        local alive = true
        task.spawn(function()
            while alive do
                task.wait(0.5)
                if alive then
                    setNow(workspace:GetServerTimeNow())
                end
            end
        end)
        return function()
            alive = false
        end
    end, {})
    local active = not st.done and not skipped
    local near = useNearPad(active and st.phase == "Hub" and (st.runsCompleted or 0) == 0)
    if not active or p.hidden then
        return nil
    end
    local s = compute(st, near, now, kind)
    if not s then
        return nil
    end
    local function skip()
        skippedThisSession = true
        local lp = Players.LocalPlayer
        if lp then
            lp:SetAttribute("TutorialSkipped", true)
        end
        setSkipped(true)
        p.onSkip()
    end
    return e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 34 }, {
        Bubble = e(Bubble, {
            key = tostring(s.step) .. (s.beacon or s.hud or ""),
            text = s.text,
            step = s.step,
            steps = 5,
            progress = s.progress,
            unitsWidth = p.unitsWidth,
            onSkip = skip,
        }),
        Beacon = s.beacon and e(Beacon, {
            key = s.beacon,
            kind = s.beacon,
            label = s.label or "",
            unitsWidth = p.unitsWidth,
            unitsHeight = p.unitsHeight,
        }) or nil,
        Hud = s.hud and e(HudPointer, { id = s.hud, unitsHeight = p.unitsHeight }) or nil,
    })
end

return { Component = Tutorial, compute = compute }
