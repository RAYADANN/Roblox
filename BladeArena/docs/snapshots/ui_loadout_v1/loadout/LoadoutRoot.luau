--!strict
-- Подключение экрана Loadout к игре: подписка на LoadoutController (клиент), экран — только когда открыт.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local LoadoutScreen = require(script.Parent.LoadoutScreen)

export type Props = { controller: any }

local function LoadoutRoot(props: Props): React.Node
	local controller = props.controller
	local state, setState = React.useState(controller.getState())
	React.useEffect(function()
		setState(controller.getState())
		return controller.subscribe(setState)
	end, {})
	if not state.open then
		return nil
	end
	return React.createElement(LoadoutScreen, { state = state, actions = controller.actions })
end

return LoadoutRoot
