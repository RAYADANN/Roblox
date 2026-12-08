--!strict
-- Раскладка мобильных кнопок: позиция (доли экрана) и множитель размера. Модульная таблица переживает респаун;
-- между сессиями — профиль игрока: настройки, раздел controls (SettingsSchema v2 → SettingsClient → Zap SettingsSave →
-- SettingsServer → ProfileStore PlayerData.settings). В профиль пишутся только кнопки, отличные от умолчания.
-- Нет SettingsClient (сторибук) — работает как раньше, только в сессии.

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

local SAVE_DELAY = 1.0 -- с после последнего перемещения/изменения размера: перетаскивание шлёт move каждый кадр
local EPS = 0.001

local Settings: any = nil -- client/settings/SettingsClient (необязателен)
local saveThread: thread? = nil

local function emit()
	for _, fn in table.clone(listeners) do
		fn(current)
	end
end

local function same(a: Entry, b: Entry): boolean
	return math.abs(a.x - b.x) < EPS and math.abs(a.y - b.y) < EPS and math.abs(a.scale - b.scale) < EPS
end

-- Только отличия от умолчания: новые значения UiConfig.MobileDefaults доходят до игроков, не двигавших кнопку.
local function diff(layout: Layout): { [string]: Entry }
	local base = defaults()
	local out: { [string]: Entry } = {}
	for id, entry in layout do
		local d = base[id]
		if d and not same(entry, d) then
			out[id] = { x = entry.x, y = entry.y, scale = entry.scale }
		end
	end
	return out
end

-- Сохранённое (настройки) поверх умолчания. Неизвестные id (кнопку убрали из игры) игнорируются.
local function fromSaved(saved: any): Layout
	local out = defaults()
	if type(saved) == "table" then
		for id, entry in saved do
			if out[id] and type(entry) == "table" then
				out[id] = {
					x = math.clamp(entry.x, 0.02, 0.98),
					y = math.clamp(entry.y, 0.04, 0.98),
					scale = math.clamp(entry.scale, UiConfig.MobileScaleMin, UiConfig.MobileScaleMax),
				}
			end
		end
	end
	return out
end

local function sameLayout(a: Layout, b: Layout): boolean
	for id, entry in a do
		local other = b[id]
		if not other or not same(entry, other) then
			return false
		end
	end
	return true
end

local function scheduleSave()
	if not Settings then
		return
	end
	if saveThread then
		pcall(task.cancel, saveThread)
	end
	saveThread = task.delay(SAVE_DELAY, function()
		saveThread = nil
		Settings.setSection("controls", diff(current))
	end)
end

local function applySaved(saved: any)
	if saveThread then
		return -- игрок как раз двигает кнопки: его правка новее
	end
	local nextLayout = fromSaved(saved)
	if not sameLayout(nextLayout, current) then
		current = nextLayout
		emit()
	end
end

do
	local client = script:FindFirstAncestor("client")
	local node: Instance? = client and client:FindFirstChild("settings")
	node = node and node:FindFirstChild("SettingsClient")
	if node and node:IsA("ModuleScript") then
		local ok, mod = pcall(require, node :: any)
		if ok and type(mod) == "table" and mod.setSection then
			Settings = mod
			applySaved(mod.get().controls)
			mod.subscribe(function(st: any)
				applySaved(st.settings.controls)
			end)
		end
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
	scheduleSave()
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
	scheduleSave()
end

function ControlLayout.reset()
	current = defaults()
	emit()
	scheduleSave()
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
