--!strict
-- Настройки на клиенте (UI v4 этап 4, ui-settings 22.11). Источник правды — профиль на сервере (SettingsServer);
-- здесь копия + сохранение с дебаунсом (Zap SettingsSave), применение — SettingsApply, привязки — Keybinds.
-- Окно Settings — страница лобби "Settings" (LobbyClient.openPage): из дока лобби, клавишей Settings (P) и из матча.
-- Отрисовка — ui/ra/settings (свой ScreenGui SettingsUI), чистая: state + actions.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local SettingsSchema = require(ReplicatedStorage.shared.settings.SettingsSchema)
local Keybinds = require(script.Parent.Keybinds)
local SettingsApply = require(script.Parent.SettingsApply)

local client = script.Parent.Parent

local SettingsClient = {}

export type State = {
	settings: SettingsSchema.Settings,
	loaded: boolean, -- пришли ли настройки из профиля
	seq: number,
}

local SAVE_DELAY = 0.6

local state: State = { settings = SettingsSchema.defaults(), loaded = false, seq = 0 }
local listeners: { (State) -> () } = {}
local Zap: any = nil
local Lobby: any = nil
local saveThread: thread? = nil
local started = false

local function softRequire(path: { string }): any
	local node: Instance? = client
	for _, name in path do
		node = node and node:FindFirstChild(name)
	end
	if node and node:IsA("ModuleScript") then
		local ok, result = pcall(require, node)
		if ok then
			return result
		end
		warn(`[Settings] {table.concat(path, ".")}: {result}`)
	end
	return nil
end

local function emit()
	for _, fn in listeners do
		task.spawn(fn, state)
	end
end

local function commit(s: SettingsSchema.Settings, save: boolean)
	local prev = state.settings
	state = { settings = s, loaded = state.loaded, seq = state.seq + 1 }
	Keybinds.set(s.binds)
	SettingsApply.apply(s, prev)
	emit()
	if save and Zap then
		if saveThread then
			pcall(task.cancel, saveThread)
		end
		saveThread = task.delay(SAVE_DELAY, function()
			saveThread = nil
			Zap.SettingsSave.Fire({ json = HttpService:JSONEncode(state.settings) })
		end)
	end
end

function SettingsClient.getState(): State
	return state
end

function SettingsClient.get(): SettingsSchema.Settings
	return state.settings
end

function SettingsClient.subscribe(fn: (State) -> ()): () -> ()
	table.insert(listeners, fn)
	return function()
		local i = table.find(listeners, fn)
		if i then
			table.remove(listeners, i)
		end
	end
end

-- Одно поле раздела (section.key = value); значение проходит sanitize.
function SettingsClient.set(section: string, key: string, value: any)
	local s = SettingsSchema.copy(state.settings) :: any
	if type(s[section]) ~= "table" then
		return
	end
	s[section][key] = value
	commit(SettingsSchema.sanitize(s), true)
end

-- Несколько полей сразу: { [section] = { [key] = value } } (пресет Quality).
function SettingsClient.setMany(changes: { [string]: { [string]: any } })
	local s = SettingsSchema.copy(state.settings) :: any
	for section, kv in changes do
		if type(s[section]) == "table" then
			for k, v in kv do
				s[section][k] = v
			end
		end
	end
	commit(SettingsSchema.sanitize(s), true)
end

-- Раздел целиком (раскладка мобильных кнопок: ControlLayout → controls). Значение проходит sanitize.
function SettingsClient.setSection(section: string, value: any)
	local s = SettingsSchema.copy(state.settings) :: any
	if type(s[section]) ~= "table" then
		return
	end
	s[section] = SettingsSchema.copy(value)
	commit(SettingsSchema.sanitize(s), true)
end

-- RESET раздела (Crosshair RESET, Keybinds RESET ALL).
function SettingsClient.reset(section: string)
	local s = SettingsSchema.copy(state.settings) :: any
	s[section] = SettingsSchema.sectionDefaults(section)
	commit(SettingsSchema.sanitize(s), true)
end

-- Привязка: slot 1/2, key = имя клавиши или nil (снять). Клавиша уходит из других действий (одна клавиша — одно действие).
function SettingsClient.setBind(action: string, slot: number, key: string?)
	local s = SettingsSchema.copy(state.settings) :: any
	local cur: { string } = table.clone(s.binds[action] or {})
	if key then
		for a, keys in s.binds do
			if a ~= action then
				local i = table.find(keys, key)
				if i then
					table.remove(keys, i)
				end
			end
		end
		local i = table.find(cur, key)
		if i then
			table.remove(cur, i)
		end
		table.insert(cur, math.clamp(slot, 1, #cur + 1), key)
		while #cur > 2 do
			table.remove(cur)
		end
	elseif cur[slot] then
		table.remove(cur, slot)
	end
	s.binds[action] = cur
	commit(SettingsSchema.sanitize(s), true)
end

-- Friends: галочка у друга (blocked — список снятых).
function SettingsClient.setFriendTicked(userId: number, ticked: boolean)
	local blocked = table.clone(state.settings.friends.blocked)
	local i = table.find(blocked, userId)
	if ticked and i then
		table.remove(blocked, i)
	elseif not ticked and not i then
		table.insert(blocked, userId)
	end
	SettingsClient.set("friends", "blocked", blocked)
end

function SettingsClient.setAllFriends(ticked: boolean, ids: { number })
	SettingsClient.set("friends", "blocked", if ticked then {} else table.clone(ids))
end

-- ===== Окно =====
function SettingsClient.isOpen(): boolean
	return Lobby ~= nil and Lobby.getState().page == "Settings"
end

function SettingsClient.open()
	if Lobby then
		Lobby.openPage("Settings")
	end
end

function SettingsClient.close()
	if Lobby and Lobby.getState().page == "Settings" then
		Keybinds.setCapturing(false)
		Lobby.closePage()
	end
end

function SettingsClient.toggle()
	if SettingsClient.isOpen() then
		SettingsClient.close()
	else
		SettingsClient.open()
	end
end

-- В матче, пока окно открыто: бег и бросок выключены (в лобби этим управляет LobbyClient).
local function watchMatchInput()
	local Movement = softRequire({ "movement", "MovementController" })
	local Combat = softRequire({ "combat", "CombatClient" })
	local wasOpen = false
	Lobby.subscribe(function(ls: any)
		local open = ls.page == "Settings"
		if open == wasOpen then
			return
		end
		wasOpen = open
		if not open then
			Keybinds.setCapturing(false)
		end
		if ls.inLobby then
			return
		end
		if Combat then
			pcall(Combat.setTriggerHeld, false)
			pcall(Combat.setAiming, false)
		end
		if Movement and Movement.setInputEnabled then
			Movement.setInputEnabled(not open)
		end
	end)
end

function SettingsClient.start()
	if started then
		return
	end
	started = true
	Zap = softRequire({ "net", "NetClient" })
	Lobby = softRequire({ "lobby", "LobbyClient" })
	SettingsApply.start()
	commit(state.settings, false) -- применить значения по умолчанию до профиля

	if Zap then
		Zap.SettingsSync.On(function(data)
			local ok, decoded = pcall(HttpService.JSONDecode, HttpService, data.json)
			local first = not state.loaded
			state.loaded = true
			commit(SettingsSchema.sanitize(if ok then decoded else nil), false)
			if first then
				SettingsApply.joinFriendOnce(state.settings)
			end
		end)
		Zap.SettingsRequest.Fire({ v = SettingsSchema.VERSION })
	end
	if Lobby then
		watchMatchInput()
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or Keybinds.isCapturing() then
			return
		end
		if Keybinds.matches("Settings", input) then
			SettingsClient.toggle()
		end
	end)

	-- Окно: свой ScreenGui поверх лобби (30) и HUD, под Loadout (92).
	local ui = client:FindFirstChild("ui")
	local rootModule = ui and ui:FindFirstChild("ra") and ui.ra:FindFirstChild("settings") and ui.ra.settings:FindFirstChild("SettingsRoot")
	if rootModule then
		local Packages = ReplicatedStorage:WaitForChild("Packages")
		local React = require(Packages.React)
		local ReactRoblox = require(Packages.ReactRoblox)
		local SettingsRoot = require(rootModule :: any)
		local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
		local gui = Instance.new("ScreenGui")
		gui.Name = "SettingsUI"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.ScreenInsets = Enum.ScreenInsets.None
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.DisplayOrder = 40
		gui.Parent = pg
		local loadout = softRequire({ "loadout", "LoadoutController" })
		ReactRoblox.createRoot(gui):render(React.createElement(SettingsRoot, {
			settings = SettingsClient,
			lobby = Lobby,
			loadout = loadout,
		}))
	else
		warn("[Settings] ui.ra.settings.SettingsRoot не найден — окно не смонтировано")
	end
end

return SettingsClient
