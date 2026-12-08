--!strict
-- Обёртка stories Loadout: живое состояние (клики по вкладкам/карточкам/фильтрам работают), действия — в Output.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local LoadoutScreen = require(script.Parent.Parent.loadout.LoadoutScreen)
local LoadoutTypes = require(script.Parent.Parent.loadout.LoadoutTypes)
local MockLoadout = require(script.Parent.Parent.loadout.MockLoadout)
local mount = require(script.Parent.mount)

local e = React.createElement

local function Live(props: { kind: LoadoutTypes.Kind?, preview: string? }): React.Node
	local state, setState = React.useState(MockLoadout.state(props.kind, props.preview))
	local actions = React.useMemo(function()
		return MockLoadout.actions(setState :: any)
	end, {})
	return e(LoadoutScreen, { state = state, actions = actions })
end
return function(kind: LoadoutTypes.Kind?, preview: string?)
	return mount.screen(React.createElement(Live, { kind = kind, preview = preview }))
end
