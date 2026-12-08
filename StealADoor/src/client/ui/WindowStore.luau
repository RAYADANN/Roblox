--!nonstrict
-- WindowStore (ui v1): which window is open (ONE at a time — no windows over windows). open(id, args) replaces the
-- current one; close() closes it. changed(id | nil, args).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))

local WindowStore = {}
WindowStore.changed = Signal.new()

local cur: string? = nil
local curArgs: any = nil

function WindowStore.get(): (string?, any)
	return cur, curArgs
end

function WindowStore.open(id: string, args: any?)
	cur, curArgs = id, args or {}
	WindowStore.changed:Fire(cur, curArgs)
end

function WindowStore.close()
	if cur then
		cur, curArgs = nil, nil
		WindowStore.changed:Fire(nil, nil)
	end
end

function WindowStore.toggle(id: string, args: any?)
	if cur == id then
		WindowStore.close()
	else
		WindowStore.open(id, args)
	end
end

return WindowStore
