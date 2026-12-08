--!strict
-- Токены shop UI (стиль StarterGui-основы).

local Tokens = {
    windowW = 920,
    windowH = 580,
    cardH = 200,
    packRowH = 220,

    -- ScaledSize strokes как в основе
    strokePanel = 0.01,
    strokeCard = 0.02,
    strokeBtn = 0.05,
    strokeText = 0.055,
    strokeTitle = 0.05,
    strokeShadow = 0.07,

    font = Enum.Font.FredokaOne,
    sectionFont = Enum.Font.GothamBlack,
    windowBg = Color3.fromRGB(0, 0, 0),
    windowBgTransparency = 0.5,
    titleWhite = Color3.fromRGB(255, 255, 255),
    titleShadow = Color3.fromRGB(0, 0, 0),
    valueGreen = Color3.fromRGB(0, 255, 0),
    valueYellow = Color3.fromRGB(255, 220, 40),
    saleRed = Color3.fromRGB(255, 60, 60),
    badgeRed = Color3.fromRGB(255, 40, 40),

    --- GamePass SpecialPack: warm amber → cream → coral (premium, not purple).
    specialPackSheen = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 140, 40)),
        ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 220, 120)),
        ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 250, 230)),
        ColorSequenceKeypoint.new(0.75, Color3.fromRGB(255, 170, 80)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 90, 55)),
    }),
    specialPackTitle = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 210, 90)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 250, 210)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 150, 60)),
    }),

    --- Speed Double card: lime lead word + gold x2.
    speedDoubleGreen = Color3.fromRGB(90, 255, 70),
    speedX2Gold = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 245, 120)),
        ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 210, 40)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(230, 150, 20)),
    }),
    --- HUD Speed Power label (pink sneaker counter).
    hudSpeedStroke = Color3.fromRGB(70, 12, 38),
    hudSpeedGradient = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 160, 210)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 70, 150)),
    }),
    speedRainbow = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 50, 80)),
        ColorSequenceKeypoint.new(0.16, Color3.fromRGB(255, 200, 40)),
        ColorSequenceKeypoint.new(0.33, Color3.fromRGB(60, 255, 90)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(50, 200, 255)),
        ColorSequenceKeypoint.new(0.66, Color3.fromRGB(150, 80, 255)),
        ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 50, 200)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 50, 80)),
    }),
}

return Tokens
