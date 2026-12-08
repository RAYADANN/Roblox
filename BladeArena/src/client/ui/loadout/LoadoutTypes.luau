--!strict
-- Типы экрана Loadout (ui_loadout_v1). Состояние держит LoadoutController (клиент) или MockLoadout (stories).

export type Kind = "Knife" | "Skin" | "KillFx"

export type State = {
	open: boolean,
	kind: Kind, -- вкладка справа
	filter: { [string]: string }, -- [kind] = "All" | "Knife" | "Skin" | "Event"
	preview: { [string]: string? }, -- [kind] = id выбранной карточки (nil — надетый)
	coins: number,
	gems: number,
	equipped: { [string]: string }, -- [kind] = id
	owned: { [string]: { [string]: boolean } }, -- [kind][id]
	zoom: number, -- Kill FX: масштаб манекена (−/+)
	seq: number,
}

export type Actions = {
	close: () -> (),
	setKind: (kind: Kind) -> (),
	cycleKind: (dir: number) -> (),
	setFilter: (filter: string) -> (),
	select: (id: string) -> (), -- карточка: превью; купленная — сразу надеть (как в RA)
	buy: (useGems: boolean) -> (),
	openCases: () -> (), -- заглушка (кейсов нет)
	addCurrency: () -> (), -- заглушка «+» у гемов
	dock: (name: string) -> (), -- нижняя панель: Loadout — закрыть, остальные — заглушки
	replay: () -> (),
	zoom: (dir: number) -> (),
	setPreviewRect: (pos: Vector2, size: Vector2) -> (), -- экранный прямоугольник превью (манекен Kill FX)
	-- UI v4 (ui-lobby 22.11, ui/ra/lobby/LoadoutPage); у MockLoadout могут отсутствовать
	equipItem: ((kind: Kind, id: string) -> ())?,
	buyItem: ((kind: Kind, id: string, useGems: boolean) -> ())?,
	preview: ((kind: Kind, id: string) -> ())?,
}

return {}
