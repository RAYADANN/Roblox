--!strict
-- Начальное состояние и чистые переходы Loadout (общие для контроллера и stories).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LoadoutConfig = require(ReplicatedStorage.shared.config.LoadoutConfig)
local LoadoutTypes = require(script.Parent.LoadoutTypes)

local LoadoutState = {}

function LoadoutState.initial(): LoadoutTypes.State
	return {
		open = false,
		kind = "Knife",
		filter = { Knife = "All", Skin = "All", KillFx = "All" },
		preview = {},
		coins = 0,
		gems = 0,
		equipped = table.clone(LoadoutConfig.Defaults),
		owned = { Knife = {}, Skin = {}, KillFx = {} },
		zoom = 1,
		seq = 0,
	}
end

function LoadoutState.cycleKind(kind: string, dir: number): LoadoutTypes.Kind
	local kinds = LoadoutConfig.Kinds
	local i = table.find(kinds, kind :: any) or 1
	i = ((i - 1 + dir) % #kinds) + 1
	return kinds[i]
end

return LoadoutState
