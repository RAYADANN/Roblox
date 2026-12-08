--!strict
-- Общий модуль привязок клавиш (UI v4 этап 4, ui-settings 22.11). Привязки — из настроек игрока (SettingsSchema.binds),
-- до загрузки профиля — по умолчанию. Читают: MovementInput (Jump/Slide), CombatInput (Throw/Aim/Reload),
-- Viewmodel (Inspect), ArenaBridge (Scoreboard/Lobby), LoadoutController (Loadout), SettingsClient (Settings),
-- подсказки HUD (KeyHints). Геймпад и тач не переназначаются (у них свои кнопки в тех же модулях).
-- Пока игрок выбирает новую клавишу в Settings (capture), matches/isDown возвращают false — ничего не срабатывает.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local SettingsSchema = require(ReplicatedStorage.shared.settings.SettingsSchema)

local Keybinds = {}

local binds: { [string]: { string } } = SettingsSchema.copy(SettingsSchema.DefaultBinds)
local listeners: { () -> () } = {}
local capturing = false

local MOUSE: { [string]: Enum.UserInputType } = {
	MouseButton1 = Enum.UserInputType.MouseButton1,
	MouseButton2 = Enum.UserInputType.MouseButton2,
	MouseButton3 = Enum.UserInputType.MouseButton3,
}

local LABELS: { [string]: string } = {
	MouseButton1 = "Mouse 1",
	MouseButton2 = "Mouse 2",
	MouseButton3 = "Mouse 3",
	LeftControl = "L Ctrl",
	RightControl = "R Ctrl",
	LeftShift = "L Shift",
	RightShift = "R Shift",
	LeftAlt = "L Alt",
	RightAlt = "R Alt",
	Return = "Enter",
	Zero = "0",
	One = "1",
	Two = "2",
	Three = "3",
	Four = "4",
	Five = "5",
	Six = "6",
	Seven = "7",
	Eight = "8",
	Nine = "9",
	Backquote = "`",
	Minus = "-",
	Equals = "=",
	LeftBracket = "[",
	RightBracket = "]",
	Semicolon = ";",
	Quote = "'",
	Comma = ",",
	Period = ".",
	Slash = "/",
	BackSlash = "\\",
	CapsLock = "Caps",
	PageUp = "PgUp",
	PageDown = "PgDn",
	Delete = "Del",
	Insert = "Ins",
}

local function fire()
	for _, fn in listeners do
		task.spawn(fn)
	end
end

function Keybinds.set(newBinds: { [string]: { string } })
	binds = SettingsSchema.copy(newBinds)
	fire()
end

function Keybinds.keys(action: string): { string }
	return binds[action] or {}
end

-- Имя ввода: "MouseButton1" для мыши, иначе KeyCode.Name.
function Keybinds.inputName(input: InputObject): string?
	local t = input.UserInputType
	if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.MouseButton2 or t == Enum.UserInputType.MouseButton3 then
		return t.Name
	end
	if t == Enum.UserInputType.Keyboard then
		return input.KeyCode.Name
	end
	return nil
end

-- raw = true: и во время выбора клавиши (для InputEnded — отпускание не должно «залипать»).
function Keybinds.matches(action: string, input: InputObject, raw: boolean?): boolean
	if capturing and not raw then
		return false
	end
	local name = Keybinds.inputName(input)
	return name ~= nil and table.find(Keybinds.keys(action), name) ~= nil
end

function Keybinds.isDown(action: string): boolean
	if capturing or UserInputService:GetFocusedTextBox() then
		return false
	end
	for _, k in Keybinds.keys(action) do
		local m = MOUSE[k]
		if m then
			if UserInputService:IsMouseButtonPressed(m) then
				return true
			end
		else
			local ok, code = pcall(function()
				return (Enum.KeyCode :: any)[k]
			end)
			if ok and code and UserInputService:IsKeyDown(code) then
				return true
			end
		end
	end
	return false
end

-- Клавиатурные KeyCode действия (для ContextActionService).
function Keybinds.keyCodes(action: string): { Enum.KeyCode }
	local out: { Enum.KeyCode } = {}
	for _, k in Keybinds.keys(action) do
		if not MOUSE[k] then
			local ok, code = pcall(function()
				return (Enum.KeyCode :: any)[k]
			end)
			if ok and code then
				table.insert(out, code)
			end
		end
	end
	return out
end

-- Вводы действия для ContextActionService (клавиши + кнопки мыши) и доп. вводы (геймпад) в конце.
function Keybinds.casInputs(action: string, extra: { any }?): { any }
	local out: { any } = {}
	for _, k in Keybinds.keys(action) do
		local m = MOUSE[k]
		if m then
			table.insert(out, m)
		else
			local ok, code = pcall(function()
				return (Enum.KeyCode :: any)[k]
			end)
			if ok and code then
				table.insert(out, code)
			end
		end
	end
	for _, x in extra or {} do
		table.insert(out, x)
	end
	return out
end

function Keybinds.label(name: string): string
	return LABELS[name] or name
end

-- Подпись первой клавиши действия (подсказки HUD); нет привязки — "–".
function Keybinds.primaryLabel(action: string): string
	local k = Keybinds.keys(action)[1]
	return if k then Keybinds.label(k) else "–"
end

function Keybinds.onChanged(fn: () -> ()): () -> ()
	table.insert(listeners, fn)
	return function()
		local i = table.find(listeners, fn)
		if i then
			table.remove(listeners, i)
		end
	end
end

-- Режим выбора клавиши в Settings: всё остальное не реагирует на ввод (в т.ч. Bksp у LobbyClient — атрибут игрока).
function Keybinds.setCapturing(on: boolean)
	capturing = on
	local p = Players.LocalPlayer
	if p then
		p:SetAttribute("BA_KeyCapture", if on then true else nil)
	end
end

function Keybinds.isCapturing(): boolean
	return capturing
end

return Keybinds
