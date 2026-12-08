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

function WindowStore.get(): (string?, { [string]: any }?)
	return current, currentArgs
end

function WindowStore.open(id: string, args: { [string]: any }?)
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

return WindowStore
