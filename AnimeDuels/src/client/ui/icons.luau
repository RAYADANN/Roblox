--!strict
-- Реестр иконок. Иконки — ТОЛЬКО от Daniil. Пока id пустой — кит рисует аккуратный
-- текстовый плейсхолдер с именем иконки. Daniil даёт картинку → вписать "rbxassetid://…" сюда.
-- Полный список с назначением — docs/reports/ui_v2.md, раздел «Иконки для Daniil».

local Icons: { [string]: string } = {
	-- валюта / мета
	gem = "",
	level = "",
	plus = "",
	-- меню лобби
	menu_shop = "",
	menu_cases = "",
	menu_inventory = "",
	-- оружие
	weapon_blade = "",
	weapon_gun = "",
	-- техники
	tech_ShadowStep = "",
	tech_InkVeil = "",
	tech_WindLeap = "",
	-- kill-feed (причина)
	kill_Shot = "",
	kill_Slash = "",
	kill_Throw = "",
	kill_Ricochet = "",
	kill_Void = "",
	-- мобильные кнопки
	btn_shoot = "",
	btn_blade = "",
	btn_jump = "",
	btn_swap = "",
	-- окна
	case_Starter = "",
	close_x = "",
	mvp = "",
}

return Icons
