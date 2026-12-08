--!strict
-- СЕРЫЙ ПРОТОТИП. Нейтральные значения без стиля — финальный стиль будет через референсы
-- и варианты на выбор Даниила (GDD 14.1). Здесь только функциональные роли.

local Theme = {}

-- Базовое разрешение макета: высота 720. UIScale = высота экрана / 720, но не меньше MIN_SCALE,
-- чтобы на телефоне кнопка 64 оставалась размером с палец (64 × 0.75 = 48 pt).
Theme.BaseHeight = 720
Theme.MinScale = 0.75
Theme.MaxScale = 1.6

Theme.Color = {
    panel = Color3.fromRGB(38, 38, 42),
    panelAlt = Color3.fromRGB(58, 58, 64),
    stroke = Color3.fromRGB(120, 120, 128),
    primary = Color3.fromRGB(200, 200, 206),
    primaryText = Color3.fromRGB(20, 20, 22),
    secondary = Color3.fromRGB(86, 86, 94),
    disabled = Color3.fromRGB(64, 64, 68),
    disabledText = Color3.fromRGB(140, 140, 146),
    text = Color3.fromRGB(245, 245, 245),
    textDim = Color3.fromRGB(185, 185, 190),
    textStroke = Color3.fromRGB(0, 0, 0),
    dim = Color3.fromRGB(0, 0, 0),
    -- Функциональные цвета (не стиль): зоны тайминга по контракту — зелёная и жёлтая.
    good = Color3.fromRGB(70, 190, 90),
    ok = Color3.fromRGB(225, 195, 60),
    bad = Color3.fromRGB(200, 80, 80),
}

-- Цвета редкостей — [Предложение] из GDD 6.1, утверждаются вместе со стилем. В прототипе — только полоска-метка.
Theme.Rarity = {
    Common = Color3.fromRGB(160, 160, 160),
    Uncommon = Color3.fromRGB(130, 222, 52), -- v3: lime (= v2 Tokens)
    Rare = Color3.fromRGB(70, 130, 230),
    Epic = Color3.fromRGB(160, 80, 220),
    Legendary = Color3.fromRGB(230, 180, 40),
    Mythic = Color3.fromRGB(220, 60, 60),
    Secret = Color3.fromRGB(20, 20, 20),
    Exclusive = Color3.fromRGB(40, 220, 100), -- v3: emerald (+ gold in v2 Tokens)
}

Theme.PanelTransparency = 0.12
Theme.DimTransparency = 0.45

-- Шкала текста (5 размеров, других нет).
Theme.Text = {
    hero = 56,
    h1 = 36,
    h2 = 28,
    body = 22,
    small = 18,
}

-- Отступы — кратно 8.
Theme.Space = {
    xs = 8,
    s = 16,
    m = 24,
    l = 32,
    xl = 48,
}

Theme.Radius = 8
Theme.StrokeThickness = 2
Theme.TextStroke = 2
Theme.TouchMin = 64 -- минимальная сторона кнопки (в единицах макета)

Theme.Font = Font.fromEnum(Enum.Font.BuilderSans)
Theme.FontBold = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)

-- Анимации (GDD 14.3, studio-ui §4).
Theme.Motion = {
    pressScale = 0.93,
    panelIn = 0.25,
    panelOut = 0.15,
    stagger = 0.05,
    countUp = 0.7,
}

return Theme
