--!strict
-- Доступ ui к настройкам игрока (client/settings): SettingsClient и Keybinds. ui живёт и в client.ui, и в
-- ReplicatedStorage.UI (Rojo) — ищем папку client по предкам, иначе в PlayerScripts. Нет модулей (сторибук) — значения
-- по умолчанию. useSettings() — React-хук: текущие настройки, перерисовка при изменении.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local SettingsSchema = require(ReplicatedStorage.shared.settings.SettingsSchema)

local Bridge = {}

local cache: { [string]: any } = {}

local function clientFolder(): Instance?
	local c = script:FindFirstAncestor("client")
	if c then
		return c
	end
	local p = Players.LocalPlayer
	local ps = p and p:FindFirstChild("PlayerScripts")
	return ps and ps:FindFirstChild("client")
end

local function get(name: string): any
	if cache[name] ~= nil then
		return cache[name] or nil
	end
	local c = clientFolder()
	local s = c and c:FindFirstChild("settings")
	local m = s and s:FindFirstChild(name)
	if m and m:IsA("ModuleScript") then
		local ok, res = pcall(require, m)
		cache[name] = if ok then res else false
		return if ok then res else nil
	end
	return nil
end

function Bridge.client(): any
	return get("SettingsClient")
end

function Bridge.keybinds(): any
	return get("Keybinds")
end

-- Текущие настройки (подписка). Без SettingsClient — значения по умолчанию.
function Bridge.useSettings(): SettingsSchema.Settings
	local sc = Bridge.client()
	local st, setSt = React.useState(if sc then sc.get() else SettingsSchema.defaults())
	React.useEffect(function()
		if not sc then
			return nil
		end
		setSt(sc.get())
		return sc.subscribe(function(s: any)
			setSt(s.settings)
		end)
	end, {})
	return st
end

-- Перерисовка при смене привязок (подсказки клавиш HUD).
function Bridge.useBindsRev(): number
	local kb = Bridge.keybinds()
	local rev, setRev = React.useState(0)
	React.useEffect(function()
		if not kb then
			return nil
		end
		return kb.onChanged(function()
			setRev(function(r: number)
				return r + 1
			end)
		end)
	end, {})
	return rev
end

-- Подпись клавиши действия (нет модуля — def).
function Bridge.keyLabel(action: string, def: string): string
	local kb = Bridge.keybinds()
	return if kb then kb.primaryLabel(action) else def
end

return Bridge
