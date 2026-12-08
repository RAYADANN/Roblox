--!nonstrict
-- Экран Loadout в стиле Snowboard (ui-snowstyle 20.11; прошлая версия-копия RA — docs/snapshots/ui_loadout_v1).
-- Окно = snowstyle Window (затемнение + виньетка + ползущие точки, холст 1295×826 целиком в безопасную зону экрана,
-- заголовок «иконка + LOADOUT» цвета акцента, красный X, открытие 0.92 → 1 Back / закрытие 0.14 с) с акцентом
-- Theme.Windows.Loadout (= LOCKER Snowboard). Внутри: вкладки + счётчик, фильтры + валюты, превью слева, сетка
-- карточек справа, ряд-док снизу. Чистая отрисовка: state + actions (логика — LoadoutController / MockLoadout).
-- Kill FX: затемнение окна с дыркой под сценой превью (манекен в мире не притемняется).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Window = require(script.Parent.Parent.snowstyle.components.Window)

local LoadoutTypes = require(script.Parent.LoadoutTypes)
local Strings = require(script.Parent.LoadoutStrings)
local T = require(script.Parent.LoadoutTokens)
local Dock = require(script.Parent.parts.Dock)
local PreviewPanel = require(script.Parent.parts.PreviewPanel)
local RightPanel = require(script.Parent.parts.RightPanel)
local TopBar = require(script.Parent.parts.TopBar)

local e = React.createElement

export type Props = {
	state: LoadoutTypes.State,
	actions: LoadoutTypes.Actions,
	viewport: Vector2?, -- stories/проверка соотношений: размер «экрана»
	visible: boolean?, -- false — играет закрытие окна, потом onClosed
	onClosed: (() -> ())?,
}

local function LoadoutScreen(props: Props)
	local state, actions = props.state, props.actions
	local hole, setHole = React.useState(nil)
	local alive = React.useRef(true)
	React.useEffect(function()
		alive.current = true
		return function()
			alive.current = false
		end
	end, {})
	local onHole = React.useCallback(function(pos: Vector2?, size: Vector2?)
		if not alive.current then
			return
		end
		setHole(function(old)
			if pos == nil then
				return nil
			end
			if old and old.pos == pos and old.size == size then
				return old
			end
			return { pos = pos, size = size }
		end)
	end, {})

	return e("Frame", {
		Name = "Loadout",
		BackgroundTransparency = 1,
		Size = if props.viewport then UDim2.fromOffset(props.viewport.X, props.viewport.Y) else UDim2.fromScale(1, 1),
		ClipsDescendants = props.viewport ~= nil,
	}, {
		-- ловит клики мимо кнопок (иначе клик по пустому месту = бросок ножа)
		Backdrop = e("TextButton", {
			Text = "",
			AutoButtonColor = false,
			Modal = true,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 0,
		}),
		Window = e(Window, {
			id = "Loadout",
			title = string.upper(Strings.t("loadout.title")),
			icon = if T.Icons.Title ~= "" then T.Icons.Title else nil,
			size = T.L.canvas,
			visible = props.visible,
			onClosed = props.onClosed,
			onClose = actions.close,
			hole = if state.kind == "KillFx" then hole else nil,
		}, {
			Currency = e(TopBar.Currency, { coins = state.coins, gems = state.gems, onPlus = actions.addCurrency }),
			Right = e(RightPanel, { state = state, actions = actions }),
			Preview = e(PreviewPanel, { key = state.kind, state = state, actions = actions, onHole = onHole }),
			Dock = e(Dock, { onDock = actions.dock }),
		}),
	})
end

return LoadoutScreen
