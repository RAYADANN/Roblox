--!strict
-- Раскладка мобильных кнопок: позиция (доли экрана) и множитель размера. Хранится только в сессии
-- (модульная таблица переживает респаун). TODO: сохранение в профиль игрока — через coder-systems.

local UiConfig = require(script.Parent.Parent.UiConfig)

export type Entry = { x: number, y: number, scale: number }
export type Layout = { [string]: Entry }

local ControlLayout = {}

local function defaults(): Layout
	local out: Layout = {}
	for id, d in UiConfig.MobileDefaults :: { [string]: { x: number, y: number, size: number } } do
		out[id] = { x = d.x, y = d.y, scale = 1 }
	end
	return out
end

local current: Layout = defaults()
local listeners: { (Layout) -> () } = {}

local function emit()
	for _, fn in table.clone(listeners) do
		fn(current)
	end
end

function ControlLayout.get(): Layout
	return current
end

function ControlLayout.baseSize(id: string): number
	local d = (UiConfig.MobileDefaults :: any)[id]
	return if d then d.size else 64
end

function ControlLayout.move(id: string, x: number, y: number)
	local entry = current[id]
	if not entry then
		return
	end
	local nextLayout = table.clone(current)
	nextLayout[id] = { x = math.clamp(x, 0.02, 0.98), y = math.clamp(y, 0.04, 0.98), scale = entry.scale }
	current = nextLayout
	emit()
end

function ControlLayout.resize(id: string, delta: number)
	local entry = current[id]
	if not entry then
		return
	end
	local scale = math.clamp(entry.scale + delta, UiConfig.MobileScaleMin, UiConfig.MobileScaleMax)
	local nextLayout = table.clone(current)
	nextLayout[id] = { x = entry.x, y = entry.y, scale = math.floor(scale * 100 + 0.5) / 100 }
	current = nextLayout
	emit()
end

function ControlLayout.reset()
	current = defaults()
	emit()
end

function ControlLayout.subscribe(fn: (Layout) -> ()): () -> ()
	table.insert(listeners, fn)
	return function()
		local i = table.find(listeners, fn)
		if i then
			table.remove(listeners, i)
		end
	end
end

return ControlLayout
