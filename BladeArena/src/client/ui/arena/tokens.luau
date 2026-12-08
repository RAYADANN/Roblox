--!strict
-- Токены экранов матча BladeArena: копия UI Revolver Arena (docs/references/ra/README.md §2, §5, §6).
-- Цвета — «на глаз» из видео RA; размеры — design px (1280×720), в экран переводит только layout.px / layout.text.
-- Шкала текста — 5 размеров (+ подпись), других нет.

local Colors = {
	plate = Color3.fromRGB(27, 34, 54), -- тёмные плашки HUD (#1B2236)
	plateDeep = Color3.fromRGB(16, 20, 34),
	gold = Color3.fromRGB(245, 184, 0), -- коины, топ-1, свои строки фида (#F5B800)
	goldHi = Color3.fromRGB(255, 201, 51), -- #FFC933
	red = Color3.fromRGB(224, 68, 60), -- рамки топа, хитмаркер, лента смерти (#E0443C)
	redDark = Color3.fromRGB(140, 34, 38),
	green = Color3.fromRGB(63, 209, 59), -- кнопка RESPAWN / PLAY (#3FD13B)
	greenHi = Color3.fromRGB(105, 224, 75), -- #69E04B
	greenDim = Color3.fromRGB(46, 110, 52),
	grey = Color3.fromRGB(96, 104, 122), -- кнопка LOBBY
	greyHi = Color3.fromRGB(128, 136, 154),
	orange = Color3.fromRGB(255, 138, 42), -- пилюля DOUBLE KILL (градиент → red)
	white = Color3.fromRGB(255, 255, 255),
	textDim = Color3.fromRGB(196, 204, 222),
	ink = Color3.fromRGB(22, 26, 40), -- тёмный текст на золоте
	stroke = Color3.fromRGB(12, 14, 24), -- обводка текста поверх 3D
	crosshair = Color3.fromRGB(222, 240, 255), -- голубовато-белый «+»
	vignette = Color3.fromRGB(128, 18, 70), -- красно-фиолетовая виньетка смерти
	dim = Color3.fromRGB(6, 8, 14), -- затемнение под итогами / голосованием
	rarityCommon = Color3.fromRGB(63, 209, 59), -- Common в RA — зелёный
}

local Alpha = {
	plate = 0.15, -- ~85% непрозрачности
	button = 0.3, -- мобильные кнопки
	dim = 0.35,
}

local Font = {
	display = Enum.Font.FredokaOne, -- жирный округлый (RA: Gotham Rounded / Fredoka-подобный)
	body = Enum.Font.GothamBold,
}

-- Шкала текста (design px).
local Text = {
	hero = 56, -- ELIMINATED, VICTORY
	h1 = 36, -- числа ножей, стрик, заголовки экранов
	h2 = 26, -- таймер, имена на карточках
	h3 = 20, -- бейджи, кнопки, строки наград
	body = 16, -- кил-фид, подписи
	small = 14, -- режим под таймером, клавиши
}

local Size = {
	radius = 8, -- скругление плашек
	stroke = 2, -- обводка текста
	strokeHero = 3,
	pad = 8,
	edge = 24, -- отступ HUD от краёв безопасной зоны
	tile = 52, -- плитка топа (аватар)
	feedRow = 28,
	feedW = 360,
	keyCap = 24,
	ammoIconW = 12,
	ammoIconH = 30,
	button = 56, -- высота больших кнопок
	buttonW = 220,
}

return {
	Colors = Colors,
	Alpha = Alpha,
	Font = Font,
	Text = Text,
	Size = Size,
}
