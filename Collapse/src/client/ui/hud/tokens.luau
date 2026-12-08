--!strict

-- Speed label follows the pink sneaker (treadmill billboard), not a tint on the icon.
local SPEED_PINK = Color3.fromRGB(255, 70, 150)
local SPEED_PINK_HI = Color3.fromRGB(255, 160, 210)
local SPEED_STROKE = Color3.fromRGB(70, 12, 38)

local Tokens = {
    strokeIcon = 0.1,
    strokeMoney = 0.1,
    font = Enum.Font.FredokaOne,
    titleWhite = Color3.fromRGB(255, 255, 255),
    titleShadow = Color3.fromRGB(0, 0, 0),
    moneyStroke = Color3.fromRGB(0, 43, 0),
    moneyGradient = ColorSequence.new(Color3.fromRGB(0, 255, 0)),
    speedStroke = SPEED_STROKE,
    speedGradient = ColorSequence.new({
        ColorSequenceKeypoint.new(0, SPEED_PINK_HI),
        ColorSequenceKeypoint.new(1, SPEED_PINK),
    }),
    --- Claimable Rewards attention on HUD gift icon.
    attentionGlow = Color3.fromRGB(255, 230, 90),
}

return Tokens
