--!strict
-- WindowStore (ui-react 07.11): which React window is open. ONE window at a time — opening another replaces it.
-- Plain module (no React) so any client script can use it:
--   local WindowStore = require(Client.ui.WindowStore)
--   WindowStore.open("Inventory", { tab = "Skills" })   -- id = key of ui/windows/Registry
--   WindowStore.close()                                -- closes whatever is open
--   WindowStore.toggle("Inventory")
--   WindowStore.get() → id?, args?      WindowStore.changed:Connect(function(id, args) end)
-- React side: hooks/useWindows (context/WindowContext) — the App renders the open window from here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage:WaitForChild("Packages").Signal)

local WindowStore = {}
WindowStore.changed = Signal.new()

local current: string? = nil
local currentArgs: { [string]: any }? = nil
-- analytics 14.11: откуда открыто окно (HUD | LobbyZone | Prompt | Auto | Window | DropIn) — для Client.Analytics.
-- WindowStore.from("LobbyZone").open(id, args) — подсказка на одно открытие; без неё: HUD (или Window, если окно
-- открыто из другого окна).
local nextSource: string? = nil
local currentSource = "HUD"

function WindowStore.from(src: string): any
	nextSource = src
	return WindowStore
end

function WindowStore.source(): string
	return currentSource
end

function WindowStore.get(): (string?, { [string]: any }?)
	return current, currentArgs
end

function WindowStore.open(id: string, args: { [string]: any }?)
	currentSource = nextSource or (if current then "Window" else "HUD")
	nextSource = nil
	current, currentArgs = id, args or {}
	WindowStore.changed:Fire(current, currentArgs)
end

function WindowStore.close(id: string?)
	if current == nil or (id ~= nil and id ~= current) then
		return
	end
	current, currentArgs = nil, nil
	WindowStore.changed:Fire(nil, nil)
end

function WindowStore.toggle(id: string, args: { [string]: any }?)
	if current == id then
		WindowStore.close(id)
	else
		WindowStore.open(id, args)
	end
end

function WindowStore.isOpen(id: string?): boolean
	return if id then current == id else current ~= nil
end

-- v9 dev hook (Studio only, for agents' Play checks — MCP code runs with its own module cache and cannot reach this
-- instance): LocalPlayer attribute "UiDevWindow" = "close" → close the open window; = "<id>" → open that window.
do
	local RunService = game:GetService("RunService")
	local Players = game:GetService("Players")
	local lp = Players.LocalPlayer
	if RunService:IsStudio() and RunService:IsRunning() and lp then
		lp:GetAttributeChangedSignal("UiDevWindow"):Connect(function()
			local v = lp:GetAttribute("UiDevWindow")
			if v == "close" then
				WindowStore.close()
			elseif type(v) == "string" and v ~= "" then
				-- ui-phone-audit: "<id>|key=value|key=value" → args (e.g. "Locker|tab=Board", "Shop|section=Cash")
				local parts = string.split(v, "|")
				local args = nil
				for i = 2, #parts do
					local k, val = string.match(parts[i], "^([^=]+)=(.*)$")
					if k then
						args = args or {}
						args[k] = tonumber(val) or val
					end
				end
				WindowStore.open(parts[1], args)
			end
		end)
	end
end

return WindowStore
