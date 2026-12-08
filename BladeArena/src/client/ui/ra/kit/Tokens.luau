--!strict
-- RA UI-кит: токены 1:1 по docs/references/ui/ra_full/RA_UI_SPEC.md (раздел A).
-- Все размеры в компонентах — design px при 1920×1080; масштаб даёт UIScale корня (ScaleRoot).

local Tokens = {}

local function hex(h: string): Color3
	return Color3.fromHex(h)
end
Tokens.hex = hex

local BS = "rbxasset://fonts/families/BuilderSans.json"
Tokens.Font = {
	ExtraBold = Font.new(BS, Enum.FontWeight.ExtraBold),
	Bold = Font.new(BS, Enum.FontWeight.Bold),
	Medium = Font.new(BS, Enum.FontWeight.Medium),
	Heavy = Font.new(BS, Enum.FontWeight.Heavy),
}

-- A2. Фоны и панели
Tokens.C = {
	panel = hex("#14161B"),
	panelSoft = hex("#17181F"),
	row = hex("#1C1F26"),
	rowStroke = hex("#2A2D36"),
	cardBottom = hex("#191C25"),
	dock = hex("#191D27"),
	tabIdle = hex("#111318"),
	tabIdleStroke = hex("#262932"),
	tabActive = hex("#FFFFFF"),
	tabActiveText = hex("#14161C"),
	tabBar = hex("#52D41C"),
	segBg = hex("#0F1014"),
	valueBox = hex("#101115"),
	iconSquare = hex("#0F1115"),
	sliderOn = hex("#3AA8FF"),
	sliderOff = hex("#2A2D35"),
	coinLine = hex("#FFC21A"),
	gemLine = hex("#FF3B4E"),
	pillTop = hex("#323539"),
	pillBot = hex("#1E2024"),
	textMain = hex("#FFFFFF"),
	textSecondary = hex("#C8CCD6"),
	textCaps = hex("#9AA0AA"),
	textDark = hex("#14161C"),
	coinText = hex("#FFD84A"),
	positive = hex("#7EE13A"),
	positiveHi = hex("#B4FF5A"),
	negative = hex("#FF5C6C"),
	online = hex("#7FD8FF"),
	hint = hex("#53C8FF"),
	questBar = hex("#3AD5FF"),
	questBarBg = hex("#393B42"),
	badge = hex("#DB2C2C"),
	outline = hex("#14161C"),
	dockActive = hex("#8EC949"),
	equipped = hex("#52D41C"),
	keyLip = hex("#B8BCC4"),
	white = hex("#FFFFFF"),
}

-- A2. Кнопки: верх (блик) / середина / низ / губа; text — цвет текста; stroke=false — без обводки текста
export type ButtonStyle = { top: Color3, mid: Color3, bot: Color3, lip: Color3, text: Color3, stroke: boolean }
Tokens.Button = {
	green = { top = hex("#BFFB80"), mid = hex("#6ADC2E"), bot = hex("#56D51F"), lip = hex("#2B830D"), text = hex("#FFFFFF"), stroke = true },
	blue = { top = hex("#80C2FD"), mid = hex("#4297F3"), bot = hex("#287EE9"), lip = hex("#1A5FC0"), text = hex("#FFFFFF"), stroke = true },
	yellow = { top = hex("#FFE986"), mid = hex("#FFD84A"), bot = hex("#FFC62A"), lip = hex("#C88A00"), text = hex("#2A1A00"), stroke = false },
	red = { top = hex("#FA7F7F"), mid = hex("#EE4A55"), bot = hex("#DF3333"), lip = hex("#9A1A1A"), text = hex("#FFFFFF"), stroke = true },
	orange = { top = hex("#FEC68C"), mid = hex("#F99A4A"), bot = hex("#F57C25"), lip = hex("#B5520F"), text = hex("#FFFFFF"), stroke = true },
	grey = { top = hex("#6A6D77"), mid = hex("#4A4D55"), bot = hex("#3A3D48"), lip = hex("#22242A"), text = hex("#FFFFFF"), stroke = true },
	disabled = { top = hex("#7A7F8A"), mid = hex("#626772"), bot = hex("#5A5F69"), lip = hex("#3C4048"), text = hex("#9A9DA5"), stroke = false },
	white = { top = hex("#FFFFFF"), mid = hex("#FFFFFF"), bot = hex("#F1F2F5"), lip = hex("#B8BCC4"), text = hex("#14161C"), stroke = false },
} :: { [string]: ButtonStyle }

-- A2. Редкости
export type Rarity = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic"
export type RarityStyle = { label: Color3, labelHi: Color3, artTop: Color3, artBot: Color3, frame: Color3, dark: Color3, rays: boolean }
Tokens.Rarity = {
	Common = { label = hex("#C8C8C8"), labelHi = hex("#E0E0E0"), artTop = hex("#B4B8C0"), artBot = hex("#666A71"), frame = hex("#979EAB"), dark = hex("#1C1E24"), rays = false },
	Rare = { label = hex("#3395FF"), labelHi = hex("#79BAFF"), artTop = hex("#2A86FF"), artBot = hex("#0A4FA8"), frame = hex("#137CFF"), dark = hex("#0E1928"), rays = false },
	Epic = { label = hex("#A748FF"), labelHi = hex("#C485FF"), artTop = hex("#B05CFF"), artBot = hex("#6B389C"), frame = hex("#8A4CE0"), dark = hex("#191228"), rays = true },
	Legendary = { label = hex("#FFB31E"), labelHi = hex("#FFCE6D"), artTop = hex("#E8A420"), artBot = hex("#6A4A08"), frame = hex("#FFD86A"), dark = hex("#2A1E05"), rays = true },
	Mythic = { label = hex("#FF1E3E"), labelHi = hex("#FF5F75"), artTop = hex("#E0283A"), artBot = hex("#5A0008"), frame = hex("#FF1E3E"), dark = hex("#2A0508"), rays = true },
} :: { [string]: RarityStyle }

-- Радужная рамка Mythic (7 ключей)
Tokens.Rainbow = ColorSequence.new({
	ColorSequenceKeypoint.new(0, hex("#FF2A3A")),
	ColorSequenceKeypoint.new(1 / 6, hex("#FF8A1A")),
	ColorSequenceKeypoint.new(2 / 6, hex("#FFE02A")),
	ColorSequenceKeypoint.new(3 / 6, hex("#4AE03A")),
	ColorSequenceKeypoint.new(4 / 6, hex("#2AD8FF")),
	ColorSequenceKeypoint.new(5 / 6, hex("#3A6AFF")),
	ColorSequenceKeypoint.new(1, hex("#B04AFF")),
})

-- A4. Скругления (px)
Tokens.R = { panel = 12, row = 10, button = 10, tab = 8, key = 6, card = 10 }

-- Иконки: наши Blender-рендеры (tools/blender/ui_icons), загружены Open Cloud на аккаунт Daniil.
-- Значения — Image id (TextureID), полученные из Decal через game:GetObjects.
local function img(id: number): string
	return "rbxassetid://" .. tostring(id)
end
Tokens.Icon = {
	coin = img(128406738069958),
	gem = img(93214018297608),
	case_daily = img(94987792898757),
	case_royal = img(97683121687974),
	case_holo = img(76656618133976),
	case_shogun = img(109544608385266),
	calendar = img(75024236811946),
	clock = img(101620208031764),
	lightning = img(110394018693624),
	trophy = img(134727210222382),
	skull = img(133536101858980),
	target = img(85968714676573),
	gamepad = img(104784969166418),
	ticket = img(107950623334181),
	shield = img(102601455918777),
	shop = img(115677283668954),
	toggles = img(109460056591960),
	gear = img(101585342328043),
	friends = img(97358251375024),
	speaker = img(137593659918092),
	fire = img(73116317562278),
	close_x = img(104697084382670),
	lock = img(102647438334235),
	crown = img(91292326807565),
	knife = img(114578236494714),
	-- HUD матча (этап 2, tools/blender/ui_icons/i_hud.py)
	hourglass = img(72547146495118),
	ammo = img(122212699019049), -- нож-патрон (золото), 144×453
	ammo_empty = img(102236785337614), -- пустой: только обводка, 144×453
	knife_glyph = img(105251331103426), -- белый силуэт ножа (киллфид), 484×100
	hit_blade = img(105081430546089), -- лезвие хитмаркера (белое, красится ImageColor3), остриё вверх, 144×502
	slashes = img(77236661250127), -- «///» (белые, красятся), 484×402
	exit = img(75746736255469), -- выход в лобби (скоба + красная стрелка)
	vfx = img(131421698690536), -- ui-fix4: бейдж «+VFX» — гранёная искра (tools/blender/ui_icons/i_vfx.py, Decal 88967874552945)
	-- ui-freeskin 01.12 (tools/blender/ui_icons/i_freeskin.py): лайк и звезда избранного (Decal 86906654119877 / 99008261058394)
	thumbs_up = img(116311012050328),
	star = img(83784615206396),
}
Tokens.Tex = {
	-- ui-fix3 23.11: мягкие версии (fx_tex.py, облачный bpy): альфа = 0 на краях квадрата. Старые 125197060330300 /
	-- 133737491171747 резались по краю — вращающиеся лучи открытия кейса выглядели квадратом.
	sunburst = img(114328096691122),
	glow = img(140482026363804),
	btnShine = img(80455519809215),
	spark = img(116547284796062),
}

-- Капс с разрядкой (LetterSpacing ≈ +1): тонкий пробел между буквами.
function Tokens.spaced(s: string): string
	local out = {}
	for _, cp in utf8.codes(s) do
		table.insert(out, utf8.char(cp))
	end
	return table.concat(out, "\u{2009}")
end

function Tokens.comma(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local neg = string.sub(s, 1, 1) == "-"
	if neg then
		s = string.sub(s, 2)
	end
	local r = string.reverse(s)
	r = string.gsub(r, "(%d%d%d)", "%1,")
	s = string.reverse(r)
	if string.sub(s, 1, 1) == "," then
		s = string.sub(s, 2)
	end
	return (if neg then "-" else "") .. s
end

return Tokens
