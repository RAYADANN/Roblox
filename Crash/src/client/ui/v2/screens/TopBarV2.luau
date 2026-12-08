--!strict
-- Top-centre currency bar: Cash (with +), Bones, best Depth. One StatPill component, same
-- height and icon overlap for all three, the whole group centred on the screen.
-- Rendered above windows so cash stays visible while shopping.
-- Real data: cash ticks to the new value (0.6 s, outQuart), the pill punches (1.16 ->
-- 0.98 -> 1) and a "+$X" pops and rises under it on every gain. Bones: shown only when the state has a bones total (requested from the coder).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local FloatText = require(script.Parent.Parent.components.FloatText)
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local StatPill = require(script.Parent.Parent.components.StatPill)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Props = { cash: number, bones: number?, depth: number, onPlus: (() -> ())? }

-- Number that rolls to `target` (ease-out cubic). Re-renders only while rolling.
local function useRoll(target: number, duration: number): number
    local shown, setShown = React.useState(target)
    local fromRef = React.useRef(target)
    local shownRef = React.useRef(target)
    shownRef.current = shown
    React.useEffect(function()
        local from = shownRef.current :: number
        if from == target then
            return
        end
        fromRef.current = from
        local t0 = os.clock()
        local conn
        conn = RunService.Heartbeat:Connect(function()
            local k = math.clamp((os.clock() - t0) / duration, 0, 1)
            local eased = 1 - (1 - k) ^ 4 -- outQuart: fast start, long soft landing
            setShown(math.floor(from + (target - from) * eased + 0.5))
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

return function(p: Props)
    local TB = T.TopBar
    local M = T.Motion
    local cash = useRoll(p.cash, M.dur.ticker)
    local punch, punchAnim = Motion.useValue(1)
    local gain, setGain = React.useState({ id = 0, text = "" })
    local prev = React.useRef(p.cash)
    React.useEffect(function()
        local d = p.cash - (prev.current :: number)
        if d > 0 then
            punchAnim.play(M.seq.punch)
            setGain(function(g: any)
                return { id = g.id + 1, text = "+$" .. Util.commas(d) }
            end)
        end
        prev.current = p.cash
    end, { p.cash })
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0, TB.y + TB.pillH / 2),
        Size = UDim2.new(1, 0, 0, TB.iconBox),
    }, {
        L = e("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, TB.gap),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }),
        Cash = e(StatPill.Component, {
            icon = "icon_cash",
            text = "$" .. Util.commas(cash),
            gradient = T.Grad.cash,
            minWidth = TB.minW.cash,
            plus = true,
            punch = punch,
            onPlus = p.onPlus,
            float = gain.id > 0 and e(FloatText, {
                key = gain.id,
                text = gain.text,
                Position = UDim2.new(0.5, 0, 1, 14),
                rise = 30,
                ZIndex = 8,
            }) or nil,
            LayoutOrder = 1,
        }),
        Bones = p.bones and e(StatPill.Component, {
            icon = "icon_bone",
            text = Util.commas(p.bones),
            gradient = T.Grad.bone,
            minWidth = TB.minW.bones,
            LayoutOrder = 2,
        }) or nil,
        Depth = e(StatPill.Component, {
            icon = "icon_depth",
            text = Util.commas(p.depth) .. "m",
            gradient = T.Grad.depth,
            minWidth = TB.minW.depth,
            LayoutOrder = 3,
        }),
    })
end
