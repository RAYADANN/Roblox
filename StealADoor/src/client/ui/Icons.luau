--!strict
-- Icons (ui v1): every UI icon of the game. Icons come ONLY from Daniil (GDD §10): until he sends an image, the UI
-- draws a stub (coloured rounded square + short glyph). When an icon arrives: put "rbxassetid://…" into Image —
-- components/Icon switches to the picture by itself. Full list with sizes and descriptions: docs/reports/ui_v1.md.
export type Icon = { Glyph: string, Color: Color3, Image: string?, Desc: string }

local rgb = Color3.fromRGB

local Icons: { [string]: Icon } = {
	Cash = { Glyph = "$", Color = rgb(90, 200, 60), Desc = "деньги: пачка купюр / монета $ (HUD, цены)" },
	Speed = { Glyph = ">>", Color = rgb(60, 170, 255), Desc = "скорость: кроссовок/ботинок с крылышком (HUD, Speed Shop)" },
	Robux = { Glyph = "R$", Color = rgb(60, 200, 90), Desc = "значок Robux на зелёных кнопках цены" },
	Shop = { Glyph = "S", Color = rgb(240, 60, 90), Desc = "кнопка меню Shop: тележка/корзина" },
	SpeedShop = { Glyph = ">>", Color = rgb(40, 150, 240), Desc = "кнопка меню Speed: ботинок с молнией" },
	Rebirth = { Glyph = "R", Color = rgb(150, 80, 240), Desc = "кнопка меню Rebirth: круговые стрелки" },
	Index = { Glyph = "i", Color = rgb(250, 150, 30), Desc = "кнопка меню Index: книга/альбом с лапкой" },
	Lock = { Glyph = "L", Color = rgb(60, 160, 255), Desc = "замок (защита: HUD-кнопка, над предметом, табличка Lock)" },
	Shield = { Glyph = "P", Color = rgb(60, 160, 255), Desc = "щит (кнопка защиты базы в HUD)" },
	Luck = { Glyph = "x2", Color = rgb(80, 220, 110), Desc = "клевер x2 Luck (магазин, плашка сервера)" },
	Vip = { Glyph = "VIP", Color = rgb(255, 190, 40), Desc = "корона VIP (магазин)" },
	SpeedX2 = { Glyph = "x2", Color = rgb(60, 170, 255), Desc = "x2 Speed: ботинок + x2 (магазин)" },
	SkipUnpack = { Glyph = ">|", Color = rgb(255, 150, 40), Desc = "песочные часы/перемотка (ускорение распаковки)" },
	Lootbox = { Glyph = "?", Color = rgb(255, 160, 40), Desc = "лутбокс со знаками вопроса (иконка, Pending, Skip)" },
	Treadmill = { Glyph = "T", Color = rgb(255, 120, 40), Desc = "беговая дорожка (Speed Shop, вкладка Treadmill)" },
	Trail = { Glyph = "~", Color = rgb(160, 110, 255), Desc = "след/комета (Speed Shop, вкладка Trails) — по 1 на трейл желательно" },
	Group = { Glyph = "G", Color = rgb(255, 90, 90), Desc = "группа J-inx Games (бесплатная скорость)" },
	Upgrade = { Glyph = "^", Color = rgb(90, 220, 60), Desc = "зелёные стрелки вверх (улучшение питомца/базы, как Lucky Block)" },
	Sell = { Glyph = "$", Color = rgb(255, 190, 40), Desc = "продажа (монета/мешок)" },
	Arrow = { Glyph = ">", Color = rgb(255, 255, 255), Desc = "белая стрелка «до → после» (перерождение)" },
	Pet = { Glyph = "P", Color = rgb(255, 170, 70), Desc = "лапка (питомец без картинки; позже — рендер модели ViewportFrame)" },
	Steal = { Glyph = "!", Color = rgb(255, 70, 70), Desc = "тревога кражи (красный восклицательный)" },
	Close = { Glyph = "X", Color = rgb(230, 50, 50), Desc = "крестик закрытия окна (сейчас текст X — может остаться)" },
	Gift = { Glyph = "G", Color = rgb(80, 200, 255), Desc = "подарок (кнопка GIFT в магазине — на будущее)" },
	Offline = { Glyph = "Z", Color = rgb(120, 140, 255), Desc = "луна/сон (окно While you were away)" },
	Base = { Glyph = "H", Color = rgb(255, 170, 60), Desc = "домик (табличка улучшения базы)" },
}

return Icons
