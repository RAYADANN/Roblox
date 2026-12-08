--!strict
-- Depth bar (GDD-core-v3 §9.3): 8 zones stacked top (Junkyard) to bottom (Core) on the left
-- edge. Zones the current ride can reach are filled with the zone colour; deeper zones are
-- dark with a padlock and an outline in the colour of the rarity their gate needs.
--   prelaunch (Riding / Timing): header "YOUR RIDE REACHES <ZONE>" + every zone's name, and
--     the rarity chip next to each locked zone;
--   run (Flying / Stopped): compact, a knob slides with the live depth, the current zone
--     name follows it, gold tick = best depth; the live depth number ("412m") sits on top
--     (this is the flight HUD's depth meter).
-- Data: zones (state.zones: name, needRarity), reachZone (flight / selected vehicle),
-- depth, bestDepth; depth bands from Data.zoneBand.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Clock = require(script.Parent.Parent.Clock)
local Data = require(script.Parent.Parent.Data)
local Lock = require(script.Parent.Parent.components.Lock)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Parent.components.Pill)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local useSpring = require(script.Parent.Parent.useSpring)
local e = React.createElement

export type Zone = { index: number, name: string, needRarity: string?, gateRank: number? }

export type Props = {
    mode: "prelaunch" | "run",
    zones: { Zone },
    reachZone: number,
    depth: number,
    bestDepth: number,
}

local D = T.DepthBar

local function segTop(i: number): number
    return D.top + (i - 1) * (D.segH + D.segGap)
end

local function depthY(depth: number, count: number): number
    for i = 1, count do
        local top, bottom = Data.zoneBand(i)
        if depth < bottom or i == count then
            local f = math.clamp((depth - top) / math.max(1, bottom - top), 0, 1)
            return segTop(i) + D.segH * f
        end
    end
    return segTop(count) + D.segH
end

-- What a gate needs: the rarity (ranks 1-6) or a mutated Mythic (rank 7 = Gold/Neon Mythic,
-- rank 8 = Rainbow Mythic; Drill from rebirths also counts, GDD-core-v3 Q2).
local function gateNeed(z: Zone): (string?, { Color3 }?, boolean, Color3?)
    if z.needRarity and T.Rarity[z.needRarity] then
        local r = T.Rarity[z.needRarity]
        return r.label, { r.main, r.dark }, false, r.main
    end
    local extra = (z.gateRank or 0) - 6
    if extra == 1 then
        local g = T.Mutation.Gold
        return "GOLD MYTHIC", g.grad, false, g.main
    elseif extra >= 2 then
        return "RAINBOW MYTHIC", nil, true, T.Mutation.Rainbow.main
    end
    return nil, nil, false, nil
end

local function zoneAt(depth: number, count: number): number
    for i = 1, count do
        local _, bottom = Data.zoneBand(i)
        if depth < bottom then
            return i
        end
    end
    return count
end

return function(p: Props)
    local clock = Clock.use()
    local count = #p.zones
    local run = p.mode == "run"
    local appear, springAppear, setAppear = useSpring(0)
    React.useEffect(function()
        setAppear(0)
        springAppear(1, 3.5, 0.75)
    end, {})
    local knobY, springKnob = useSpring(depthY(p.depth, count))
    React.useEffect(function()
        springKnob(depthY(p.depth, count), 6, 1)
    end, { p.depth })
    local current = zoneAt(p.depth, count)
    local reach = math.clamp(p.reachZone, 1, math.max(1, count))

    local kids: { [string]: any } = {}
    for i, z in p.zones do
        local open = i <= reach
        local zc = T.ZoneColor[i] or T.Color.white
        local needLabel, needColors, needRainbow, needColor = gateNeed(z)
        local y = segTop(i)
        kids["Seg" .. i] = e("Frame", {
            Position = UDim2.fromOffset(D.x, y),
            Size = UDim2.fromOffset(D.w, D.segH),
            BackgroundColor3 = T.Color.white,
            ZIndex = 2,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
            S = e("UIStroke", {
                Thickness = T.Stroke.ui,
                Color = if not open and needColor then needColor else T.Ink,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            }),
            G = e("UIGradient", {
                Color = if open
                    then ColorSequence.new(
                        zc:Lerp(Color3.new(1, 1, 1), 0.35),
                        zc:Lerp(Color3.new(0, 0, 0), 0.25)
                    )
                    else ColorSequence.new(
                        Color3.fromRGB(58, 56, 84),
                        Color3.fromRGB(26, 24, 46)
                    ),
                Rotation = 90,
            }),
            Gloss = open and e("Frame", {
                BackgroundColor3 = T.Color.white,
                BackgroundTransparency = 0.7,
                Position = UDim2.fromOffset(4, 4),
                Size = UDim2.new(0, 6, 1, -8),
                ZIndex = 2,
            }, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }) or nil,
            Lock = (not open) and e(Lock, {
                size = D.lockSize,
                color = needColor or T.Color.white,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                ZIndex = 3,
            }) or nil,
        })
        -- labels: all zones before launch; in the run only the current one (follows the knob)
        if not run then
            local nameText = string.upper(z.name)
            local lx = D.x + D.w + D.labelGap
            local cy = y + D.segH / 2
            local nameW = Util.textWidth(nameText, T.TextRole.menuLabel.size, T.FontEnum.title) + 8
            kids["Name" .. i] = e(StrokeText, {
                text = nameText,
                role = "menuLabel",
                optical = true,
                gradient = if open
                    then { zc:Lerp(Color3.new(1, 1, 1), 0.5), zc }
                    else { Color3.fromRGB(170, 170, 190), Color3.fromRGB(120, 120, 140) },
                alignX = Enum.TextXAlignment.Left,
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.fromOffset(lx, cy),
                Size = UDim2.fromOffset(nameW, 24),
                ZIndex = 3,
            })
            if not open and needLabel then
                kids["Need" .. i] = e(Pill.Component, {
                    text = needLabel,
                    colors = needColors or { T.Color.white, T.Color.white },
                    rainbow = needRainbow,
                    height = 22,
                    padX = T.Space.xs,
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.fromOffset(lx + nameW + T.Space.xs, cy),
                    ZIndex = 3,
                })
            end
        end
    end

    -- best depth tick (gold)
    if p.bestDepth > 0 then
        local by = depthY(p.bestDepth, count)
        kids.Best = e("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromOffset(D.x - 6, by),
            Size = UDim2.fromOffset(D.w + 12, 4),
            BackgroundColor3 = Color3.fromRGB(255, 214, 64),
            BorderSizePixel = 0,
            ZIndex = 4,
        }, {
            S = e("UIStroke", { Thickness = 1.5, Color = T.Ink }),
            L = run and e(StrokeText, {
                text = "BEST",
                role = "tag",
                gradient = T.Grad.gold,
                alignX = Enum.TextXAlignment.Left,
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(1, 4, 0.5, 0),
                Size = UDim2.fromOffset(50, 18),
                ZIndex = 4,
            }) or nil,
        })
    end

    if run then
        local zc = T.ZoneColor[current] or T.Color.white
        local name = p.zones[current] and string.upper(p.zones[current].name) or ""
        kids.Knob = e("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = knobY:map(function(v: number)
                return UDim2.fromOffset(D.x + D.w / 2, v)
            end),
            Size = UDim2.fromOffset(D.markerSize, D.markerSize),
            BackgroundColor3 = T.Color.white,
            ZIndex = 6,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
            S = e("UIStroke", {
                Thickness = T.Stroke.ui,
                Color = T.Ink,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            }),
            G = e("UIGradient", { Color = ColorSequence.new(T.Color.white, zc), Rotation = 90 }),
            P = e("UIScale", {
                Scale = Motion.heartbeat(clock, 1.2),
            }),
        })
        kids.Zone = e(StrokeText, {
            text = name,
            role = "menuLabel",
            optical = true,
            gradient = { zc:Lerp(Color3.new(1, 1, 1), 0.5), zc },
            alignX = Enum.TextXAlignment.Left,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = knobY:map(function(v: number)
                return UDim2.fromOffset(D.x + D.w / 2 + D.markerSize / 2 + T.Space.xs, v)
            end),
            Size = UDim2.fromOffset(D.labelW, 24),
            ZIndex = 6,
        })
        -- live depth meter on top of the bar (the flight HUD's depth readout lives here)
        kids.Head1 = e(StrokeText, {
            text = "DEPTH",
            role = "tag",
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(D.x, D.top - 56),
            Size = UDim2.fromOffset(160, 18),
            ZIndex = 3,
        })
        kids.Head2 = e(StrokeText, {
            text = Util.commas(math.max(0, p.depth)) .. "m",
            role = "stat",
            optical = true,
            gradient = T.Grad.depth,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(D.x, D.top - 38),
            Size = UDim2.fromOffset(220, 30),
            ZIndex = 3,
        })
    else
        -- header: YOUR RIDE REACHES <ZONE>
        local zc = T.ZoneColor[reach] or T.Color.white
        local zoneName = p.zones[reach] and string.upper(p.zones[reach].name) or ""
        kids.Head1 = e(StrokeText, {
            text = "YOUR RIDE REACHES",
            role = "tag",
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(D.x, D.top - 56),
            Size = UDim2.fromOffset(240, 18),
            ZIndex = 3,
        })
        kids.Head2 = e(StrokeText, {
            text = zoneName,
            role = "stat",
            optical = true,
            gradient = { zc:Lerp(Color3.new(1, 1, 1), 0.5), zc },
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(D.x, D.top - 38),
            Size = UDim2.fromOffset(300, 30),
            ZIndex = 3,
        })
    end

    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Position = appear:map(function(v: number)
            return UDim2.fromOffset(-(1 - v) * 120, 0)
        end),
    }, kids)
end
