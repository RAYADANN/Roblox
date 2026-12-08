--!strict
-- Design tokens AnimeDuels (ui-v2, 18.11). Стиль «смесь» как RIVALS / Blade Ball
-- (docs/references/ui_roblox/README.md):
--   HUD   — чёрные полупрозрачные пилюли, белый жирный Builder Sans, один акцент;
--   окна  — яркие «роблоксовские»: цвет редкости, текст с обводкой, красный X, зелёная покупка.
-- Единственный источник цветов/шрифтов/радиусов/размеров текста. Литералы цветов в экранах запрещены.

local rgb = Color3.fromRGB

local BUILDER = "rbxasset://fonts/families/BuilderSans.json"

-- Шрифт: Builder Sans (родной шрифт Roblox). Bold — текст, ExtraBold — числа/заголовки/кнопки.
local Face = {
	regular = Font.new(BUILDER, Enum.FontWeight.Medium),
	bold = Font.new(BUILDER, Enum.FontWeight.Bold),
	heavy = Font.new(BUILDER, Enum.FontWeight.ExtraBold),
}

local Colors = {
	-- HUD (диалект A)
	hudBg = rgb(0, 0, 0),
	hudBgT = 0.45, -- прозрачность чёрных пилюль
	hudBgStrongT = 0.25,
	hudEdge = rgb(255, 255, 255),
	hudEdgeT = 0.75,

	white = rgb(255, 255, 255),
	text = rgb(255, 255, 255),
	textSub = rgb(200, 204, 214),
	textMuted = rgb(140, 146, 160),
	ink = rgb(17, 17, 24), -- обводка текста / тёмные края

	-- акценты
	green = rgb(59, 209, 111), -- PLAY / WON / покупка
	greenDark = rgb(31, 140, 70),
	yellow = rgb(255, 205, 50), -- цены, премиум
	yellowDark = rgb(196, 140, 10),
	red = rgb(232, 62, 62), -- X, LOST, ошибки
	redDark = rgb(150, 26, 34),
	blue = rgb(52, 152, 255),
	blueDark = rgb(22, 92, 186),
	grey = rgb(92, 98, 112),
	greyDark = rgb(52, 56, 66),
	purple = rgb(150, 82, 245),
	purpleDark = rgb(92, 42, 168),
	orange = rgb(255, 140, 40),
	orangeDark = rgb(184, 86, 12),

	-- команды
	ally = rgb(52, 152, 255),
	enemy = rgb(232, 62, 62),

	-- окна (диалект B)
	winBody = rgb(26, 28, 40),
	winBody2 = rgb(36, 39, 54),
	winEdge = rgb(10, 10, 16),
	cardBg = rgb(46, 50, 68),
	dim = rgb(0, 0, 0),
	dimT = 0.55,

	-- legacy (старые компоненты starter)
	panelBg = rgb(26, 28, 40),
	primary = rgb(52, 152, 255),
	gold = rgb(255, 205, 50),
	sell = rgb(59, 209, 111),
	textMain = rgb(255, 255, 255),
	error = rgb(232, 62, 62),
	success = rgb(59, 209, 111),
	bgChip = rgb(0, 0, 0),
	outlineDark = rgb(0, 0, 0),
}

-- Редкость = цвет (единый для всей игры): fill — карточка, dark — нижняя «толщина»/обводка.
local Rarity: { [string]: { fill: Color3, dark: Color3, label: string } } = {
	Common = { fill = rgb(150, 156, 170), dark = rgb(82, 88, 102), label = "COMMON" },
	Rare = { fill = rgb(52, 152, 255), dark = rgb(22, 82, 170), label = "RARE" },
	Epic = { fill = rgb(160, 82, 245), dark = rgb(88, 38, 160), label = "EPIC" },
	Legendary = { fill = rgb(255, 168, 30), dark = rgb(176, 96, 8), label = "LEGENDARY" },
	Mythic = { fill = rgb(255, 64, 112), dark = rgb(160, 20, 60), label = "MYTHIC" },
	Limited = { fill = rgb(255, 222, 60), dark = rgb(170, 130, 10), label = "LIMITED" },
}

-- Кнопки: fill / dark (нижняя толщина) / text stroke.
local Button: { [string]: { fill: Color3, dark: Color3 } } = {
	green = { fill = Colors.green, dark = Colors.greenDark },
	yellow = { fill = Colors.yellow, dark = Colors.yellowDark },
	red = { fill = Colors.red, dark = Colors.redDark },
	blue = { fill = Colors.blue, dark = Colors.blueDark },
	grey = { fill = Colors.grey, dark = Colors.greyDark },
	purple = { fill = Colors.purple, dark = Colors.purpleDark },
	orange = { fill = Colors.orange, dark = Colors.orangeDark },
}

-- Шкала текста (design px, база 1280×720). Других размеров нет.
local TextSize = {
	hero = 56, -- VICTORY, счёт между раундами
	title = 34, -- заголовки окон, большие числа
	large = 26, -- счёт HUD, кнопки
	body = 20, -- обычный текст
	small = 16, -- подписи, kill-feed
	tiny = 14, -- бейджи клавиш (минимум)
}

-- Отступы — сетка 4/8.
local Space = { xs = 4, sm = 8, md = 16, lg = 24, xl = 32 }

local Radius = {
	hud = UDim.new(0, 10),
	card = UDim.new(0, 10),
	win = UDim.new(0, 14),
	btn = UDim.new(0, 10),
	pill = UDim.new(1, 0),
	-- legacy
	panel = UDim.new(0, 14),
	chip = UDim.new(0, 10),
}

local Stroke = { text = 2, textBig = 3, edge = 2, win = 3, thin = 1, medium = 1.5, thick = 2 }

-- Моушен (секунды). Появление — Back Out, исчезновение — Quad In, быстрее.
local Motion = {
	press = 0.08,
	release = 0.16,
	popIn = 0.24,
	popOut = 0.12,
	popFrom = 0.85,
	stagger = 0.04,
	pressScale = 0.93,
	hoverScale = 1.04,
}

-- legacy Enum.Font (StrokeText и старые компоненты starter меряют текст через TextService)
local LegacyFont = {
	title = Enum.Font.GothamBold,
	body = Enum.Font.GothamMedium,
	heavy = Enum.Font.GothamBlack,
}

return {
	Face = Face,
	Colors = Colors,
	Rarity = Rarity,
	Button = Button,
	TextSize = TextSize,
	Space = Space,
	Radius = Radius,
	Stroke = Stroke,
	Motion = Motion,
	Font = LegacyFont,
	Design = { REF_W = 1280, REF_H = 720 },
}
