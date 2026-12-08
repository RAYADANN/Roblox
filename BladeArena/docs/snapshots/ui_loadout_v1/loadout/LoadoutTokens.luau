--!strict
-- Токены экрана Loadout — копия Revolver Arena (кадры docs/references/ra/loadout/*.jpg, 1920×1080).
-- Все размеры — design px холста 1280×720 (= px кадра RA / 1.5); холст масштабирует UIScale (LoadoutScreen).

local function font(weight: Enum.FontWeight): Font
	return Font.new("rbxasset://fonts/families/BuilderSans.json", weight)
end

local Font_ = {
	bold = font(Enum.FontWeight.Bold),
	heavy = font(Enum.FontWeight.ExtraBold),
	semi = font(Enum.FontWeight.SemiBold),
}

local Colors = {
	white = Color3.fromRGB(255, 255, 255),
	text = Color3.fromRGB(236, 236, 240),
	textDim = Color3.fromRGB(205, 205, 212), -- подписи под кнопками, подзаголовок
	ink = Color3.fromRGB(24, 24, 30), -- тёмный текст на белом
	stroke = Color3.fromRGB(14, 14, 20), -- обводка текста поверх 3D
	panel = Color3.fromRGB(20, 20, 27), -- правая панель
	column = Color3.fromRGB(11, 11, 15), -- колонка вкладок
	tab = Color3.fromRGB(28, 28, 35), -- невыбранная вкладка / фильтр
	tabOn = Color3.fromRGB(246, 246, 248), -- выбранная вкладка / фильтр
	green = Color3.fromRGB(70, 200, 50), -- галочка, «EQUIPPED», имя надетого
	greenText = Color3.fromRGB(64, 170, 40), -- имя надетого на белой вкладке
	greenLine = Color3.fromRGB(60, 200, 60), -- подчёркивание выбранного фильтра
	dark = Color3.fromRGB(23, 23, 29), -- REPLAY, −, +, UNOBTAINABLE
	darkEdge = Color3.fromRGB(66, 66, 78),
	coinBtn = Color3.fromRGB(228, 52, 64), -- цена в монетах
	coinBtnHi = Color3.fromRGB(240, 92, 100),
	gemBtn = Color3.fromRGB(78, 214, 52), -- цена в гемах
	gemBtnHi = Color3.fromRGB(130, 236, 96),
	cases = Color3.fromRGB(128, 64, 236), -- OPEN CASES
	casesHi = Color3.fromRGB(168, 110, 255),
	coinLine = Color3.fromRGB(246, 190, 30), -- подчёркивание монет
	gemLine = Color3.fromRGB(228, 40, 60), -- подчёркивание гемов
	plus = Color3.fromRGB(86, 206, 60), -- «+» у гемов
	dockActive = Color3.fromRGB(214, 232, 64), -- подпись активной кнопки дока
	dockPill = Color3.fromRGB(18, 18, 24),
	pill = Color3.fromRGB(10, 10, 14), -- PREVIEW
}

-- Редкости как в RA: text — подпись, edge — рамка карточки, top — фон картинки (купленный / закрытый).
export type RarityStyle = { text: Color3, edge: Color3, top: Color3, topLocked: Color3, strip: Color3, rainbow: boolean? }
local Rarity: { [string]: RarityStyle } = {
	Common = {
		text = Color3.fromRGB(214, 216, 222),
		edge = Color3.fromRGB(128, 132, 142),
		top = Color3.fromRGB(196, 200, 206),
		topLocked = Color3.fromRGB(78, 82, 88),
		strip = Color3.fromRGB(36, 38, 42),
	},
	Rare = {
		text = Color3.fromRGB(80, 150, 255),
		edge = Color3.fromRGB(36, 96, 196),
		top = Color3.fromRGB(40, 128, 240),
		topLocked = Color3.fromRGB(18, 56, 118),
		strip = Color3.fromRGB(14, 28, 56),
	},
	Epic = {
		text = Color3.fromRGB(196, 92, 255),
		edge = Color3.fromRGB(112, 40, 176),
		top = Color3.fromRGB(150, 48, 232),
		topLocked = Color3.fromRGB(66, 20, 106),
		strip = Color3.fromRGB(32, 12, 50),
	},
	Legendary = {
		text = Color3.fromRGB(255, 206, 64),
		edge = Color3.fromRGB(178, 138, 40),
		top = Color3.fromRGB(236, 178, 40),
		topLocked = Color3.fromRGB(122, 94, 24),
		strip = Color3.fromRGB(52, 40, 14),
	},
	Mythic = {
		text = Color3.fromRGB(255, 72, 124),
		edge = Color3.fromRGB(200, 30, 60),
		top = Color3.fromRGB(214, 30, 58),
		topLocked = Color3.fromRGB(104, 8, 20),
		strip = Color3.fromRGB(44, 6, 12),
		rainbow = true, -- рамка-радуга (красный → фиолетовый → синий), как у Mythic в RA
	},
}

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(230, 40, 60)),
	ColorSequenceKeypoint.new(0.35, Color3.fromRGB(180, 40, 200)),
	ColorSequenceKeypoint.new(0.7, Color3.fromRGB(60, 90, 230)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 200, 220)),
})

-- Раскладка (design px холста 1280×720).
local L = {
	canvasW = 1280,
	canvasH = 720,
	-- слева сверху
	titleIcon = { x = 78, y = 44, s = 48 },
	titleX = 143,
	titleY = 64, -- центр строки
	titleSize = 34,
	subY = 94,
	subSize = 12,
	-- валюты по центру сверху (смещения от центра экрана)
	currencyY = 45,
	coinIconX = -95,
	coinNumX = -53,
	coinLine = { x0 = -83, x1 = -2 },
	gemIconX = 25,
	gemNumX = 61,
	gemLine = { x0 = 20, x1 = 100 },
	plusX = 89,
	plusS = 23,
	currencyIcon = 37,
	currencySize = 16,
	-- превью слева (центр колонки x = 353)
	pvX = 353,
	pillY = 122,
	pillW = 80,
	pillH = 20,
	nameY = 165,
	nameSize = 42,
	rarityY = 200,
	raritySize = 11,
	view = { y = 208, w = 600, h = 290 }, -- 3D-предмет
	mainBtn = { y = 505, w = 213, h = 48 },
	replayRow = { y = 465, h = 36, replayW = 107, smallW = 35, gap = 6 },
	priceGap = 6,
	captionY = 571,
	captionSize = 9.5,
	btnText = 17,
	-- правая панель (от правого края холста)
	panel = { right = 67, y = 75, w = 560, h = 523 },
	column = { x = 4, y = 5, w = 100, bottom = 5 },
	tabCard = { x = 10, y = 17, w = 83, h = 98, step = 112, thumbH = 53, labelSize = 12, nameSize = 8.5 },
	keyCaps = { y = 358, x = 18, gap = 6, w = 23, h = 15 },
	header = { x = 120, y = 27, size = 19, countSize = 11, right = 15 },
	filters = { x = 119, y = 48, w = 77, h = 23, step = 83, size = 9.5 },
	grid = { x = 117, y = 87, right = 8, bottom = 8, cols = 4, w = 100, h = 124, gapX = 6, gapY = 8 },
	card = { stripH = 41, raritySize = 7, nameSize = 11, lock = 22, edge = 2, radius = 5 },
	-- док снизу
	dock = { y = 640, step = 70, icon = 40, labelY = 669, labelSize = 11.5, pillW = 61, pillH = 30 },
}

-- Иконки: пустой id = пустой ImageLabel-слот (картинки даёт Daniil, список — docs/reports/ui_loadout_v1.md §5).
local Icons: { [string]: string } = {
	TitleLoadout = "", -- нож-иконка у заголовка «Loadout»
	Coin = "",
	Gem = "",
	Lock = "", -- замок на закрытой карточке и на кнопке UNOBTAINABLE
	LockRing = "", -- кольцо вокруг замка при наведении
	Check = "", -- зелёная галочка в круге на вкладке
	TabArrow = "", -- белый треугольник справа от выбранной вкладки
	Case = "", -- чемоданчик на OPEN CASES
	Play = "", -- ▶ на REPLAY
	DockLeave = "",
	DockLoadout = "",
	DockCases = "",
	DockTasks = "",
	DockPass = "",
	DockRanked = "",
	DockShop = "",
	TabKillFx = "", -- миниатюра вкладки KILL FX (у ножей — 3D-миниатюра)
}
-- Миниатюры Kill FX на карточках: [id] = "rbxassetid://…" (рендер манекена с эффектом).
local KillFxThumbs: { [string]: string } = {}

return {
	Font = Font_,
	Colors = Colors,
	Rarity = Rarity,
	Rainbow = RAINBOW,
	L = L,
	Icons = Icons,
	KillFxThumbs = KillFxThumbs,
}
