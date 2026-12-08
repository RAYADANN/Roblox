--!strict
-- FxHook (coder-core): мост к модулю vfx ReplicatedStorage.Shared.Fx (владелец vfx). Пока модуля или функции нет —
-- no-op (игра не падает). Вызовы: FxHook.Call("PortalEnter", player) и т.п. — список в docs/reports/coder-core_v1.md.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FxHook = {}

local fx: any = nil
local tried = false

local function load(): any
	if fx or tried then
		return fx
	end
	local mod = ReplicatedStorage:WaitForChild("Shared"):FindFirstChild("Fx")
	if not mod then
		return nil -- vfx ещё не сделал — попробуем при следующем вызове
	end
	tried = true
	local ok, res = pcall(require, mod :: any)
	if ok and type(res) == "table" then
		fx = res
	else
		warn("[FxHook] Shared.Fx failed to load:", res)
	end
	return fx
end

function FxHook.Call(name: string, ...: any)
	local f = load()
	local fn = f and f[name]
	if type(fn) == "function" then
		local ok, err = pcall(fn, ...)
		if not ok then
			warn(("[FxHook] Fx.%s error: %s"):format(name, tostring(err)))
		end
	end
end

return FxHook
