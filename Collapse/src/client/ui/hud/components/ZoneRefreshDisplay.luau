--!strict
-- Zones refresh countdown: mirror of MoneyDisplay on the opposite bottom side.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local SG = require(script.Parent.Parent.layout)
local ZoneRefreshLogic = require(ReplicatedStorage.shared.util.ZoneRefreshLogic)
local assets = require(script.Parent.Parent.assets)
local tokens = require(script.Parent.Parent.tokens)

-- Mirror money chip to the right (do not edit layout.luau).
local MONEY = SG.money
local POS = UDim2.fromScale(1 - MONEY.pos.X.Scale, MONEY.pos.Y.Scale)

export type Props = {
    endsAt: number,
}

local function ZoneRefreshDisplay(props: Props): React.Node
    local endsAt = props.endsAt or 0
    local remaining, setRemaining = React.useState(0)

    React.useEffect(function()
        local function tick()
            local now = Workspace:GetServerTimeNow()
            setRemaining(ZoneRefreshLogic.remainingSec(endsAt, now))
        end
        tick()
        local conn = RunService.Heartbeat:Connect(tick)
        return function()
            conn:Disconnect()
        end
    end, { endsAt })

    return React.createElement("Frame", {
        Size = MONEY.size,
        Position = POS,
        AnchorPoint = MONEY.anchor,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 100,
    }, {
        Icon = React.createElement("ImageLabel", {
            Size = MONEY.icon.size,
            Position = MONEY.icon.pos,
            AnchorPoint = MONEY.icon.anchor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Image = assets.zoneTimerIcon,
            ScaleType = Enum.ScaleType.Fit,
            ZIndex = 2,
        }),
        Amount = React.createElement("TextLabel", {
            Size = MONEY.amount.size,
            Position = MONEY.amount.pos,
            AnchorPoint = MONEY.amount.anchor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = ZoneRefreshLogic.formatCountdown(remaining),
            TextScaled = true,
            Font = tokens.font,
            TextColor3 = tokens.titleWhite,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center,
            ZIndex = 3,
        }, {
            Stroke = React.createElement("UIStroke", {
                Color = Color3.fromRGB(20, 20, 40),
                Thickness = tokens.strokeMoney,
                StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
                LineJoinMode = Enum.LineJoinMode.Bevel,
            }),
        }),
    })
end

return ZoneRefreshDisplay
