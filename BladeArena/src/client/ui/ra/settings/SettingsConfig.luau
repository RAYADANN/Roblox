--!strict
-- Окно Settings (UI v4 этап 4, RA_UI_SPEC B8, скрины ra_full/20–26): вкладки, строки, тексты, иконки.
-- Иконки — наши 3D-рендеры (Tokens.Icon кита + новые этапа 4 в Icon ниже; tools/blender/ui_icons/i_settings.py,
-- PNG assets/ui/icons/set_*.png, Open Cloud). Новые лежат здесь, а не в ките (кит правит ui-lobbyfix) — перенести в
-- Tokens.Icon при следующей правке кита.

local Tokens = require(script.Parent.Parent.kit.Tokens)
local T = Tokens.Icon

local function img(id: number): string
	return "rbxassetid://" .. tostring(id)
end

local Cfg = {}

-- Новые 3D-иконки этапа 4 (Image id)
Cfg.Icon = {
	hud = img(108886956400489),
	arrow = img(113392384462665),
	music = img(109599332431853),
	mouse = img(140662670769570),
	eye = img(85774378421304),
	globe = img(122819491361048),
	check = img(107020616372832),
	sun = img(107585484202037),
	moon = img(78707657621687),
	sparkle = img(97694255242724),
	comet = img(122773681972712),
	invert = img(91214384273901),
	phone = img(140480895595723),
}
local I = Cfg.Icon

Cfg.Text = {
	title = "Settings",
	sub = "Changes save on their own.",
	savesOwn = "Saves on its own.",
	reset = "RESET",
	resetAll = "RESET ALL",
	bindHint = "Click a key, then press the new one. Backspace cancels. Controller buttons are fixed.",
	pressKey = "...",
	friendsTitle = "Friends who can join you",
	friendsCount = "%d of %d can join you · tap a friend to tick or untick them",
	friendsSearch = "Search friends",
	friendsLoading = "Loading friends…",
	friendsNone = "No friends to show",
	friendsError = "Couldn't load friends. Try again later.",
	online = "Online",
	offline = "Offline",
	all = "ALL",
	none = "NONE",
	previewHint = "Click the map to test fire",
	movement = "MOVEMENT",
	interface = "INTERFACE",
	combat = "COMBAT",
}

export type Tab = { id: string, label: string, icon: string }
Cfg.Tabs = {
	{ id = "Friends", label = "Friends", icon = T.friends },
	{ id = "General", label = "General", icon = T.toggles },
	{ id = "Crosshair", label = "Crosshair", icon = T.target },
	{ id = "Keybinds", label = "Keybinds", icon = T.lightning },
	{ id = "HUD", label = "HUD", icon = I.hud },
	{ id = "Sound", label = "Sound", icon = T.speaker },
	{ id = "Graphics", label = "Graphics", icon = T.fire },
	{ id = "Effects", label = "Effects", icon = T.skull },
} :: { Tab }

-- Строка настройки: kind = "onoff" | "seg" | "slider". options — значения seg (labels — подписи).
export type Row = {
	section: string,
	key: string,
	title: string,
	desc: string,
	icon: string,
	kind: string,
	options: { string }?,
	labels: { string }?,
	steps: number?,
	format: ((v: number) -> string)?,
	future: boolean?, -- в игре этого ещё нет: значение сохраняется (отметка в отчёте)
}

local function pct(steps: number): (v: number) -> string
	return function(v: number): string
		return tostring(math.floor(v / steps * 100 + 0.5)) .. "%"
	end
end

Cfg.Rows = {
	General = {
		{ section = "general", key = "mouseSens", title = "Mouse sensitivity", desc = "How fast the camera turns with the mouse.", icon = I.mouse, kind = "slider", steps = 20, format = function(v: number)
			return string.format("%.1f", v / 10)
		end },
		{ section = "general", key = "touchSens", title = "Touch sensitivity", desc = "How fast the camera turns when you swipe.", icon = I.phone, kind = "slider", steps = 20, format = function(v: number)
			return string.format("%.1f", v / 10)
		end },
		{ section = "general", key = "fov", title = "Field of view", desc = "How much of the arena you see.", icon = I.eye, kind = "slider", steps = 15, format = function(v: number)
			return tostring(70 + v * 2) .. "°"
		end },
		{ section = "general", key = "invertY", title = "Invert look", desc = "Moving up looks down.", icon = I.invert, kind = "onoff" },
		{ section = "general", key = "lang", title = "Language", desc = "Russian is on the way.", icon = I.globe, kind = "seg", options = { "EN", "RU" }, labels = { "English", "Русский" }, future = true },
	},
	HUD = {
		{ section = "hud", key = "hitMarkers", title = "Hit markers", desc = "The marker on the crosshair when you hit someone.", icon = T.close_x, kind = "onoff" },
		{ section = "hud", key = "damageNumbers", title = "Damage numbers", desc = "Numbers that pop off what you hit.", icon = T.skull, kind = "onoff" }, -- coder-hs2: отрисовка есть (hud/DamageNumbers)
		{ section = "hud", key = "killFeed", title = "Kill feed", desc = "Who eliminated who, top right.", icon = T.friends, kind = "onoff" },
		{ section = "hud", key = "hitIndicator", title = "Hit indicator", desc = "The red arc pointing at whoever hit you.", icon = I.arrow, kind = "onoff", future = true },
		{ section = "hud", key = "keyHints", title = "Key hints", desc = "The keys for slide, aim, reload and inspect, bottom left.", icon = T.lightning, kind = "onoff" },
		{ section = "hud", key = "fps", title = "FPS + ping", desc = "Frames per second and your connection, top left.", icon = T.clock, kind = "onoff" },
	},
	Sound = {
		{ section = "sound", key = "master", title = "Master volume", desc = "Everything at once.", icon = T.speaker, kind = "slider", steps = 20, format = pct(20) },
		{ section = "sound", key = "effects", title = "Effects", desc = "Throws, steps, menus.", icon = T.speaker, kind = "slider", steps = 20, format = pct(20) },
		{ section = "sound", key = "hits", title = "Hit sounds", desc = "The ding when your knife lands.", icon = T.target, kind = "slider", steps = 20, format = pct(20) },
		{ section = "sound", key = "music", title = "Music", desc = "Lobby and match music.", icon = I.music, kind = "slider", steps = 20, format = pct(20), future = true },
	},
	Graphics = {
		{ section = "graphics", key = "quality", title = "Quality", desc = "Lower it if the game feels slow. Also sets shadows and the Effects tab.", icon = T.gear, kind = "seg", options = { "Low", "Medium", "High" } },
		{ section = "graphics", key = "shadows", title = "Shadows", desc = "Turning them off helps most on slower computers.", icon = I.moon, kind = "onoff" },
		{ section = "graphics", key = "particles", title = "Particles", desc = "Sparks, dust and smoke.", icon = I.sparkle, kind = "onoff" },
		{ section = "graphics", key = "tracers", title = "Tracers", desc = "Knife trails.", icon = I.comet, kind = "onoff" },
		{ section = "graphics", key = "screenFx", title = "Screen effects", desc = "Bloom and colour grading.", icon = I.sun, kind = "onoff" },
		{ section = "graphics", key = "ragdolls", title = "Ragdolls", desc = "Bodies fall over when eliminated. Off: they vanish.", icon = T.skull, kind = "onoff" },
	},
	Effects = {
		{ section = "effects", key = "skin", title = "Skin effects", desc = "Effects on knife skins in a match. Mine: only yours.", icon = T.knife, kind = "seg", options = { "All", "Mine", "Off" } },
		{ section = "effects", key = "kill", title = "Kill effects", desc = "Kill effects. Mine: your kills and your own death.", icon = T.skull, kind = "seg", options = { "All", "Mine", "Simple" } },
		{ section = "effects", key = "cases", title = "Case openings", desc = "Other players opening cases in the lobby.", icon = T.case_daily, kind = "onoff", future = true },
	},
} :: { [string]: { Row } }

-- Friends: две строки над списком
Cfg.FriendRows = {
	{ section = "friends", key = "join", title = "Who can join me", desc = "Which friends can come into your server when they join you.", icon = T.friends, kind = "seg", options = { "All", "Chosen", "Nobody" }, labels = { "All friends", "Chosen", "Nobody" } },
	{ section = "friends", key = "joinFriends", title = "Join my friends", desc = "Go straight to a friend who's playing when you start the game.", icon = T.gamepad, kind = "onoff" },
} :: { Row }

-- Quality задаёт и другие тумблеры (RA 25: «Also sets shadows and the Effects tab»)
Cfg.QualityPreset = {
	Low = { graphics = { shadows = false, particles = false, screenFx = false }, effects = { skin = "Mine", kill = "Simple" } },
	Medium = { graphics = { shadows = true, particles = true, screenFx = false }, effects = { skin = "Mine", kill = "Mine" } },
	High = { graphics = { shadows = true, particles = true, screenFx = true }, effects = { skin = "All", kill = "All" } },
}

-- Crosshair
Cfg.Styles = {
	{ id = "Cross", label = "Cross" },
	{ id = "CrossDot", label = "Cross + dot" },
	{ id = "Dot", label = "Dot" },
	{ id = "T", label = "T-shape" },
}

return Cfg
