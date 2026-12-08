--!strict
-- Настройки игрока (UI v4 этап 4, ui-settings 22.11). Единственный источник правды о форме данных:
-- значения по умолчанию, допустимые значения, очистка (sanitize) того, что прислал клиент или лежит в профиле.
-- Хранится в профиле ProfileStore: PlayerData.settings (см. docs/contracts.md, «Настройки»).
-- Ползунки хранят ЧИСЛО ДЕЛЕНИЙ (0..steps), реальное значение считают функции ниже (одна формула для UI и игры).

local SettingsSchema = {}

SettingsSchema.VERSION = 2 -- v2 (fix_v2 27.11): раздел controls — раскладка мобильных кнопок

-- Действия, которые можно переназначить (RA 22_settings_keybinds; у нас нож вместо револьвера: Throw/Aim/Reload/Inspect).
-- Ключи — имена Enum.KeyCode или "MouseButton1/2/3". До 2 клавиш на действие. Геймпад не переназначается.
export type BindAction = "Jump" | "Slide" | "Scoreboard" | "Lobby" | "Settings" | "Loadout" | "Throw" | "Aim" | "Reload" | "Inspect"
SettingsSchema.BindOrder = {
	movement = { "Jump", "Slide" },
	interface = { "Scoreboard", "Lobby", "Settings", "Loadout" },
	combat = { "Throw", "Aim", "Reload", "Inspect" },
}
SettingsSchema.BindLabels = {
	Jump = "Jump",
	Slide = "Slide",
	Scoreboard = "Scoreboard",
	Lobby = "Back to lobby",
	Settings = "Settings",
	Loadout = "Loadout",
	Throw = "Throw",
	Aim = "Aim",
	Reload = "Reload",
	Inspect = "Inspect",
} :: { [string]: string }
SettingsSchema.DefaultBinds = {
	Jump = { "Space" },
	Slide = { "LeftControl", "C" },
	Scoreboard = { "Tab" },
	Lobby = { "L" },
	Settings = { "P" },
	Loadout = { "B" },
	Throw = { "MouseButton1" },
	Aim = { "MouseButton2" },
	Reload = { "R" },
	Inspect = { "F" },
} :: { [string]: { string } }

SettingsSchema.Enums = {
	join = { "All", "Chosen", "Nobody" },
	lang = { "EN", "RU" },
	style = { "Cross", "CrossDot", "Dot", "T" },
	quality = { "Low", "Medium", "High" },
	skin = { "All", "Mine", "Off" },
	kill = { "All", "Mine", "Simple" },
} :: { [string]: { string } }

-- RA 21: 7 цветов прицела
SettingsSchema.CrosshairColors = {
	Color3.fromHex("#FFFFFF"),
	Color3.fromHex("#A6E83A"),
	Color3.fromHex("#3AD0E8"),
	Color3.fromHex("#FFD03A"),
	Color3.fromHex("#FF5AB4"),
	Color3.fromHex("#FF3A4A"),
	Color3.fromHex("#A64AFF"),
}

-- Ползунки: число делений
SettingsSchema.Steps = { crosshair = 14, sound = 20, sens = 20, fov = 15 }

export type ControlEntry = { x: number, y: number, scale: number }

-- Границы раскладки (те же, что ControlLayout.move/resize; scale — с запасом под UiConfig.MobileScaleMin/Max).
SettingsSchema.Controls = { MaxEntries = 16, MaxIdLen = 24, XMin = 0.02, XMax = 0.98, YMin = 0.04, YMax = 0.98, ScaleMin = 0.5, ScaleMax = 2 }

local DEFAULTS = {
	v = 1,
	friends = { join = "All", joinFriends = true, blocked = {} :: { number } },
	general = { mouseSens = 10, touchSens = 10, fov = 5, invertY = false, lang = "EN" },
	crosshair = { style = "Cross", color = 1, size = 5, thickness = 4, gap = 4, opacity = 14, outline = true, dot = false, kick = true },
	binds = SettingsSchema.DefaultBinds,
	hud = { hitMarkers = true, damageNumbers = true, killFeed = true, hitIndicator = true, keyHints = true, fps = false },
	sound = { master = 20, effects = 20, hits = 20, music = 12 },
	graphics = { quality = "High", shadows = true, particles = true, tracers = true, screenFx = true, ragdolls = true },
	effects = { skin = "All", kill = "All", cases = true },
	-- Раскладка мобильных кнопок (ui/arena/mobile/ControlLayout): id кнопки → { x, y — доли экрана; scale — множитель
	-- размера }. Пусто = раскладка по умолчанию (UiConfig.MobileDefaults). Только изменённые игроком кнопки.
	controls = {} :: { [string]: ControlEntry },
}

export type Settings = typeof(DEFAULTS)

local function deepCopy<T>(t: T): T
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in t :: any do
		out[k] = deepCopy(v)
	end
	return out :: any
end
SettingsSchema.copy = deepCopy

function SettingsSchema.defaults(): Settings
	return deepCopy(DEFAULTS)
end

-- Поле, которое можно сбросить кнопкой RESET (раздел целиком).
function SettingsSchema.sectionDefaults(section: string): any
	return deepCopy((DEFAULTS :: any)[section])
end

-- ===== Значения для игры (одна формула и для UI-подписей, и для применения) =====
-- Прицел: размер (длина штриха) = деления × 2; толщина = деления / 2 + 1; зазор = деления × 2 − 1; прозрачность = деления / 14.
function SettingsSchema.crossSize(cells: number): number
	return math.max(1, cells * 2)
end
function SettingsSchema.crossThickness(cells: number): number
	return math.max(1, cells / 2 + 1)
end
function SettingsSchema.crossGap(cells: number): number
	return math.max(0, cells * 2 - 1)
end
function SettingsSchema.crossOpacity(cells: number): number
	return math.clamp(cells / SettingsSchema.Steps.crosshair, 0, 1)
end
-- Звук: деление = 5 %
function SettingsSchema.volume(cells: number): number
	return math.clamp(cells / SettingsSchema.Steps.sound, 0, 1)
end
-- Чувствительность: деление = 0,1 (10 → ×1,0)
function SettingsSchema.sens(cells: number): number
	return math.max(0.1, cells / 10)
end
-- FOV: 70 + деления × 2 (5 → 80°, CameraConfig.Fov)
function SettingsSchema.fov(cells: number): number
	return 70 + cells * 2
end

-- ===== Очистка =====
local KEY_OK: { [string]: boolean } = { MouseButton1 = true, MouseButton2 = true, MouseButton3 = true }
for _, k in Enum.KeyCode:GetEnumItems() do
	KEY_OK[k.Name] = true
end
-- Клавиши, которые нельзя назначить: Backspace отменяет выбор, Escape — меню Roblox.
local KEY_BAN = { Backspace = true, Escape = true, Unknown = true }
function SettingsSchema.isBindableKey(name: string): boolean
	return KEY_OK[name] == true and not KEY_BAN[name] and string.sub(name, 1, 6) ~= "Button" and string.sub(name, 1, 4) ~= "DPad"
		and string.sub(name, 1, 10) ~= "Thumbstick"
end

local function oneOf(v: any, list: { string }, def: string): string
	if type(v) == "string" and table.find(list, v) then
		return v
	end
	return def
end

local function int(v: any, lo: number, hi: number, def: number): number
	if type(v) ~= "number" or v ~= v then
		return def
	end
	return math.clamp(math.floor(v + 0.5), lo, hi)
end

local function num(v: any): number?
	if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then
		return nil
	end
	return v
end

local function bool(v: any, def: boolean): boolean
	if type(v) == "boolean" then
		return v
	end
	return def
end

local function section(src: any, name: string): any
	return if type(src) == "table" and type(src[name]) == "table" then src[name] else {}
end

-- Любой вход (JSON клиента, старый профиль, nil) → корректные настройки. Неизвестные поля отбрасываются.
function SettingsSchema.sanitize(src: any): Settings
	local d = DEFAULTS
	local out = SettingsSchema.defaults()
	local E = SettingsSchema.Enums
	local S = SettingsSchema.Steps

	local f = section(src, "friends")
	out.friends.join = oneOf(f.join, E.join, d.friends.join)
	out.friends.joinFriends = bool(f.joinFriends, d.friends.joinFriends)
	local blocked: { number } = {}
	if type(f.blocked) == "table" then
		for _, id in f.blocked do
			if type(id) == "number" and id > 0 and #blocked < 500 then
				table.insert(blocked, math.floor(id))
			end
		end
	end
	out.friends.blocked = blocked

	local g = section(src, "general")
	out.general.mouseSens = int(g.mouseSens, 1, S.sens, d.general.mouseSens)
	out.general.touchSens = int(g.touchSens, 1, S.sens, d.general.touchSens)
	out.general.fov = int(g.fov, 0, S.fov, d.general.fov)
	out.general.invertY = bool(g.invertY, d.general.invertY)
	out.general.lang = oneOf(g.lang, E.lang, d.general.lang)

	local c = section(src, "crosshair")
	out.crosshair.style = oneOf(c.style, E.style, d.crosshair.style)
	out.crosshair.color = int(c.color, 1, #SettingsSchema.CrosshairColors, d.crosshair.color)
	out.crosshair.size = int(c.size, 1, S.crosshair, d.crosshair.size)
	out.crosshair.thickness = int(c.thickness, 1, S.crosshair, d.crosshair.thickness)
	out.crosshair.gap = int(c.gap, 0, S.crosshair, d.crosshair.gap)
	out.crosshair.opacity = int(c.opacity, 1, S.crosshair, d.crosshair.opacity)
	out.crosshair.outline = bool(c.outline, d.crosshair.outline)
	out.crosshair.dot = bool(c.dot, d.crosshair.dot)
	out.crosshair.kick = bool(c.kick, d.crosshair.kick)

	local b = section(src, "binds")
	for action, def in SettingsSchema.DefaultBinds do
		local keys = b[action]
		if type(keys) == "table" then
			local clean: { string } = {}
			for _, k in keys do
				if type(k) == "string" and SettingsSchema.isBindableKey(k) and not table.find(clean, k) and #clean < 2 then
					table.insert(clean, k)
				end
			end
			out.binds[action] = clean -- пусто = действие без клавиши (игрок снял привязку)
		else
			out.binds[action] = table.clone(def)
		end
	end

	local h = section(src, "hud")
	for k, v in d.hud :: any do
		(out.hud :: any)[k] = bool(h[k], v)
	end

	local s = section(src, "sound")
	for k, v in d.sound :: any do
		(out.sound :: any)[k] = int(s[k], 0, S.sound, v)
	end

	local gr = section(src, "graphics")
	out.graphics.quality = oneOf(gr.quality, E.quality, d.graphics.quality)
	for _, k in { "shadows", "particles", "tracers", "screenFx", "ragdolls" } do
		(out.graphics :: any)[k] = bool(gr[k], (d.graphics :: any)[k])
	end

	local ef = section(src, "effects")
	out.effects.skin = oneOf(ef.skin, E.skin, d.effects.skin)
	out.effects.kill = oneOf(ef.kill, E.kill, d.effects.kill)
	out.effects.cases = bool(ef.cases, d.effects.cases)

	local ctl = section(src, "controls")
	local C = SettingsSchema.Controls
	local count = 0
	for id, entry in ctl do
		if count >= C.MaxEntries then
			break
		end
		if type(id) == "string" and #id > 0 and #id <= C.MaxIdLen and type(entry) == "table" then
			local x, y, sc = num(entry.x), num(entry.y), num(entry.scale)
			if x and y and sc then
				out.controls[id] = {
					x = math.clamp(x, C.XMin, C.XMax),
					y = math.clamp(y, C.YMin, C.YMax),
					scale = math.floor(math.clamp(sc, C.ScaleMin, C.ScaleMax) * 100 + 0.5) / 100,
				}
				count += 1
			end
		end
	end

	out.v = SettingsSchema.VERSION
	return out
end

-- Может ли игрок с userId зайти к владельцу настроек (Friends → Who can join me).
function SettingsSchema.canJoin(owner: Settings, userId: number): boolean
	local f = owner.friends
	if f.join == "Nobody" then
		return false
	end
	if f.join == "Chosen" then
		return table.find(f.blocked, userId) == nil
	end
	return true
end

return SettingsSchema
