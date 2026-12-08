--!strict
-- Подключение экрана Loadout к игре: подписка на LoadoutController (клиент). Экран смонтирован, пока открыт и пока
-- играет анимация закрытия окна (ui-snowstyle 20.11: закрытие 0.14 с как у окон Snowboard).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local LoadoutScreen = require(script.Parent.LoadoutScreen)
-- UI v4 этап 3 (ui-lobby 22.11): RA-страница Loadout; прежний snowstyle-экран оставлен (LobbyConfig.LoadoutVersion = "snow")
local LobbyConfig = require(script.Parent.Parent.ra.lobby.LobbyConfig)
local LoadoutPage = require(script.Parent.Parent.ra.lobby.LoadoutPage)

export type Props = { controller: any }

local function LoadoutRoot(props: Props): React.Node
	local controller = props.controller
	local state, setState = React.useState(controller.getState())
	local mounted, setMounted = React.useState(state.open)
	React.useEffect(function()
		setState(controller.getState())
		return controller.subscribe(setState)
	end, {})
	React.useEffect(function()
		if state.open then
			setMounted(true)
		elseif LobbyConfig.LoadoutVersion == "v4" then
			-- v4: закрытие страницы 0,15 с (Appear/Backdrop), потом размонтировать
			local th = task.delay(0.18, function()
				setMounted(false)
			end)
			return function()
				pcall(task.cancel, th)
			end
		end
		return nil
	end, { state.open })
	if not (state.open or mounted) then
		return nil
	end
	if LobbyConfig.LoadoutVersion == "v4" then
		return React.createElement(LoadoutPage, {
			state = state,
			actions = controller.actions,
			visible = state.open,
		})
	end
	return React.createElement(LoadoutScreen, {
		state = state,
		actions = controller.actions,
		visible = state.open,
		onClosed = function()
			setMounted(false)
		end,
	})
end

return LoadoutRoot
