--!strict
-- Settings controls in the V2 style: Toggle (ON/OFF stud switch), Slider (0-100) and
-- Segmented (2-5 options). Dark glossy track with an ink outline; the active part is green
-- (or gold for the selected segment).
-- Motion: toggle knob slides with a small overshoot (outBackSoft 0.18 s) and squashes on
-- press; slider knob grows 1.15 while dragged and the value bubble pops; the segment
-- highlight slides to the picked option (outBackSoft 0.22 s).
-- Touch: every control's tap area is Tokens.Hit (52) tall (transparent buttons around the
-- painted 40-unit track); segments are >= Tokens.Settings.segMinW wide.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

local Controls = {}

local GREEN = { Color3.fromRGB(150, 255, 90), Color3.fromRGB(26, 150, 30) }
local OFF = { Color3.fromRGB(90, 92, 130), Color3.fromRGB(46, 46, 80) }

local function track(kids: { [string]: any }, radius: number?): { [string]: any }
    kids.C = e("UICorner", { CornerRadius = UDim.new(0, radius or 999) })
    kids.S = e("UIStroke", {
        Thickness = T.Stroke.ui,
        Color = T.Ink,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
    return kids
end

function Controls.Toggle(p: {
    value: boolean,
    onChange: (v: boolean) -> (),
    Position: UDim2?,
    AnchorPoint: Vector2?,
    ZIndex: number?,
})
    local G = T.Settings
    local w, h = G.toggleW, G.toggleH
    local knob = h - 8
    local x, xAnim = Motion.useValue(if p.value then 1 else 0)
    local press = Motion.usePress({
        hoverScale = 1.04,
        onClick = function()
            p.onChange(not p.value)
        end,
    })
    React.useEffect(function()
        xAnim.to(if p.value then 1 else 0, 0.18, "outBackSoft")
    end, { p.value })
    local col = if p.value then GREEN else OFF
    local hitW, hitH = math.max(w, T.Hit), math.max(h, T.Hit)
    -- AnchorPoint/Position place the PAINTED track; the transparent hit box is centred on it
    local ap = p.AnchorPoint or Vector2.zero
    local hitPos = (p.Position or UDim2.new())
        + UDim2.fromOffset((0.5 - ap.X) * w, (0.5 - ap.Y) * h)
    return e(
        "TextButton",
        Util.merge(press.events, {
            Text = "",
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = hitPos,
            Size = UDim2.fromOffset(hitW, hitH),
            ZIndex = p.ZIndex,
        }),
        {
            Sc = e("UIScale", { Scale = press.scale }),
            Track = e(
                "Frame",
                {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.fromOffset(w, h),
                    BackgroundColor3 = T.Color.white,
                },
                track({
                    G = e(
                        "UIGradient",
                        { Color = ColorSequence.new(col[1], col[2]), Rotation = 90 }
                    ),
                    Label = e(StrokeText, {
                        text = if p.value then "ON" else "OFF",
                        role = "tag",
                        optical = true,
                        Position = UDim2.fromOffset(if p.value then 0 else knob + 4, 0),
                        Size = UDim2.new(1, -(knob + 4), 1, 0),
                        ZIndex = 2,
                    }),
                    Knob = e("Frame", {
                        AnchorPoint = Vector2.new(0, 0.5),
                        Position = x:map(function(v: number)
                            return UDim2.new(0, 4 + (w - knob - 8) * v, 0.5, 0)
                        end),
                        Size = UDim2.fromOffset(knob, knob),
                        BackgroundColor3 = T.Color.white,
                        ZIndex = 3,
                    }, {
                        C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
                        S = e("UIStroke", {
                            Thickness = 2.5,
                            Color = T.Ink,
                            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                        }),
                        G = e("UIGradient", {
                            Color = ColorSequence.new(
                                Color3.new(1, 1, 1),
                                Color3.fromRGB(200, 206, 230)
                            ),
                            Rotation = 90,
                        }),
                    }),
                })
            ),
        }
    )
end

function Controls.Slider(
    p: {
        value: number, -- 0..100
        width: number,
        onChange: (v: number) -> (),
        Position: UDim2?,
        AnchorPoint: Vector2?,
        ZIndex: number?,
    }
)
    local G = T.Settings
    local h = G.toggleH
    local trackH = 16
    local knob = h - 2
    local ref = React.useRef(nil :: Frame?)
    local drag, setDrag = React.useState(false)
    local grow, growAnim = Motion.useValue(1)
    local v = math.clamp(p.value, 0, 100) / 100
    local onChange = React.useRef(p.onChange)
    onChange.current = p.onChange

    local function setFrom(xPos: number)
        local f = ref.current
        if not f then
            return
        end
        local k = math.clamp((xPos - f.AbsolutePosition.X) / math.max(1, f.AbsoluteSize.X), 0, 1)
        onChange.current(math.floor(k * 100 + 0.5))
    end
    React.useEffect(function()
        if not drag then
            return
        end
        local c1 = UserInputService.InputChanged:Connect(function(io: InputObject)
            if
                io.UserInputType == Enum.UserInputType.MouseMovement
                or io.UserInputType == Enum.UserInputType.Touch
            then
                setFrom(io.Position.X)
            end
        end)
        local c2 = UserInputService.InputEnded:Connect(function(io: InputObject)
            if
                io.UserInputType == Enum.UserInputType.MouseButton1
                or io.UserInputType == Enum.UserInputType.Touch
            then
                setDrag(false)
                growAnim.play(Motion.release(1))
            end
        end)
        return function()
            c1:Disconnect()
            c2:Disconnect()
        end
    end, { drag })

    local ap = p.AnchorPoint or Vector2.zero
    return e("TextButton", {
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(ap.X, 0.5),
        Position = (p.Position or UDim2.new()) + UDim2.fromOffset(0, (0.5 - ap.Y) * h),
        Size = UDim2.fromOffset(p.width, math.max(h, T.Hit)), -- tap area T.Hit tall
        ZIndex = p.ZIndex,
        [React.Event.InputBegan] = function(_: any, io: InputObject)
            if
                io.UserInputType == Enum.UserInputType.MouseButton1
                or io.UserInputType == Enum.UserInputType.Touch
            then
                setDrag(true)
                growAnim.to(1.18, 0.12, "outBack")
                setFrom(io.Position.X)
            end
        end,
    }, {
        Track = e(
            "Frame",
            {
                ref = ref,
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, knob / 2, 0.5, 0),
                Size = UDim2.new(1, -knob, 0, trackH),
                BackgroundColor3 = T.Color.pill,
                ZIndex = 1,
            },
            track({
                Fill = e("Frame", {
                    Size = UDim2.new(v, 0, 1, 0),
                    BackgroundColor3 = T.Color.white,
                    ZIndex = 2,
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
                    G = e(
                        "UIGradient",
                        { Color = ColorSequence.new(GREEN[1], GREEN[2]), Rotation = 90 }
                    ),
                }),
            })
        ),
        Knob = e("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0, knob / 2 + (p.width - knob) * v, 0.5, 0),
            Size = UDim2.fromOffset(knob, knob),
            BackgroundColor3 = T.Color.white,
            ZIndex = 3,
        }, {
            Sc = e("UIScale", { Scale = grow }),
            C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
            S = e(
                "UIStroke",
                { Thickness = 2.5, Color = T.Ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
            ),
            G = e("UIGradient", {
                Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 206, 230)),
                Rotation = 90,
            }),
            V = e(StrokeText, {
                text = tostring(math.floor(p.value)),
                role = "tag",
                optical = true,
                gradient = { Color3.fromRGB(60, 60, 90), Color3.fromRGB(30, 30, 60) },
                stroke = 0.01,
                depth = 0,
                ZIndex = 4,
            }),
        }),
    })
end

function Controls.Segmented(
    p: {
        options: { string },
        value: number, -- index
        width: number,
        onChange: (i: number) -> (),
        Position: UDim2?,
        AnchorPoint: Vector2?,
        ZIndex: number?,
    }
)
    local G = T.Settings
    local h = G.toggleH
    local n = #p.options
    local segW = (p.width - 6) / n
    local x, xAnim = Motion.useValue(p.value)
    React.useEffect(function()
        xAnim.to(p.value, T.Motion.dur.tab, "outBackSoft")
    end, { p.value })
    local kids: { [string]: any } = {
        G = e("UIGradient", { Color = ColorSequence.new(OFF[1], OFF[2]), Rotation = 90 }),
        Sel = e("Frame", {
            Position = x:map(function(v: number)
                return UDim2.fromOffset(3 + (v - 1) * segW, 3)
            end),
            Size = UDim2.fromOffset(segW, h - 6),
            BackgroundColor3 = T.Color.white,
            ZIndex = 2,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
            S = e(
                "UIStroke",
                { Thickness = 2, Color = T.Ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
            ),
            G = e(
                "UIGradient",
                { Color = ColorSequence.new(T.Grad.gold[1], T.Grad.gold[2]), Rotation = 90 }
            ),
        }),
    }
    for i, o in p.options do
        kids["O" .. i] = e("TextButton", {
            Text = "",
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(3 + (i - 1) * segW, (h - math.max(h, T.Hit)) / 2),
            Size = UDim2.fromOffset(segW, math.max(h, T.Hit)), -- tap area T.Hit tall
            ZIndex = 3,
            [React.Event.Activated] = function()
                p.onChange(i)
            end,
        }, {
            L = e(StrokeText, {
                text = o,
                role = "tag",
                optical = true,
                size = if #o > 4 then T.Text.small else nil,
                ZIndex = 4,
            }),
        })
    end
    return e("Frame", {
        AnchorPoint = p.AnchorPoint,
        Position = p.Position,
        Size = UDim2.fromOffset(p.width, h),
        BackgroundColor3 = T.Color.white,
        ZIndex = p.ZIndex,
    }, track(kids))
end

return Controls
