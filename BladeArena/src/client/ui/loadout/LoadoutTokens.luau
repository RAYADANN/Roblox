--!strict
-- Токены экрана Loadout — стиль Snowboard (ui-snowstyle 20.11; было: копия RA, см. docs/snapshots/ui_loadout_v1).
-- Цвета/шрифт/анимации берутся из snowstyle/Theme (копия темы Snowboard); здесь только раскладка окна в design px
-- холста 1295×826 (= окно LOCKER Snowboard, масштабируется целиком компонентом snowstyle/components/Window)
-- и иконки предметов, которых нет в наборе Snowboard.

local Theme = require(script.Parent.Parent.snowstyle.Theme)

local L = {
	canvas = Vector2.new(1295, 826),
	-- шапка: вкладки KNIVES / SKINS / KILL FX справа от заголовка (как вкладки LOCKER), счётчик N/M
	tabsPos = UDim2.fromOffset(446, 32),
	tabSize = Vector2.new(196, 58),
	tabGap = 14,
	countPos = UDim2.fromOffset(1076, 40),
	-- второй ряд: фильтры-пилюли (как слоты LOCKER) + валюты справа
	filtersPos = UDim2.fromOffset(452, 112),
	filterSize = Vector2.new(146, 46),
	filterGap = 8,
	coins = { x = 928, y = 108, w = 176, h = 52 },
	gems = { x = 1116, y = 108, w = 156, h = 52 },
	-- превью слева (карточка редкости)
	px = 30, py = 118, pw = 392, ph = 590, inX = 18,
	pill = Vector2.new(170, 34), pillY = 16,
	tag = Vector2.new(150, 34),
	stageY = 62, stageH = 300,
	nameY = 370, nameH = 50, nameSize = 44,
	srcY = 422, srcH = 26,
	rowY = 478, rowH = 50, replayW = 170, smallW = 60, rowGap = 10, -- Kill FX: REPLAY − +
	btnY = 548, btnW = 330, btnH = 66, btnText = 32, priceGap = 12,
	lockSize = 58,
	-- сетка справа (как страница LOCKER: 4 колонки карточек 182×240)
	pageX = 440, pageY = 170, pageW = 830, pageH = 540,
	card = Vector2.new(182, 240), margin = 12, cols = 4,
	-- нижний ряд-док: плитки лобби Snowboard
	dock = { y = 766, w = 104, h = 86, step = 118, icon = 54 },
}

-- Иконки Snowboard (ассеты Daniil) там, где есть по смыслу; "" = пустой слот (картинку даёт Daniil).
local Icons: { [string]: string } = {
	Title = Theme.Img.Boards, -- рюкзак (инвентарь) у заголовка LOADOUT
	Coin = Theme.Img.Cash, -- монеты = мягкая валюта Snowboard (купюра Cash); если нужна именно монета — слот
	Gem = Theme.Img.Gem, -- ""
	Lock = Theme.Img.Lock,
	Check = Theme.Img.Check, -- ""
	Case = Theme.Img.Case, -- ""
	Play = Theme.Img.Play, -- ""
	DockLeave = Theme.Img.Leave, -- ""
	DockLoadout = Theme.Img.Boards,
	DockCases = Theme.Img.Gift,
	DockTasks = Theme.Img.Daily,
	DockPass = Theme.Img.Star,
	DockRanked = Theme.Img.Crown,
	DockShop = Theme.Img.Shop,
}
-- Миниатюры Kill FX на карточках (Loadout, Cases «What's inside», открытие кейса, Shop) — ЕДИНСТВЕННЫЙ источник.
-- Кадр эффекта на R15-манекене (Studio, KillFxBody, пик эффекта), PNG 512 с альфой: assets/ui/killfx/killfx_<id>.png.
-- Image id (Decal → game:GetObjects), отчёт docs/reports/killfx_previews.md (vfx, 23.11). Нет id → череп Tokens.Icon.skull.
local KillFxThumbs: { [string]: string } = {
	Default = "rbxassetid://97023945205579", -- decal 138660219620504
	Midas = "rbxassetid://108498175963455", -- decal 132070592486507
	Prism = "rbxassetid://112315933432204", -- decal 79094410486043
	Void = "rbxassetid://139056172347180", -- decal 90833671792417
	Derez = "rbxassetid://132152586727816", -- decal 91325375938188
	Petals = "rbxassetid://121708559703876", -- decal 115378625271541
}

-- Плитки дока: цвета плиток лобби Snowboard (Theme.Hud.Tile) / HUD.
local DockLook: { [string]: { fill: { Color3 }, edge: Color3 } } = {
	Leave = Theme.Hud.Red,
	Loadout = Theme.Hud.Tile.Locker,
	Cases = Theme.Hud.Tile.Daily,
	Tasks = Theme.Hud.Tile.Boards,
	Pass = Theme.Hud.Tile.Rewards,
	Ranked = Theme.Hud.Tile.Zones,
	Shop = Theme.Hud.Tile.Shop,
}

return {
	L = L,
	Icons = Icons,
	KillFxThumbs = KillFxThumbs,
	DockLook = DockLook,
}
