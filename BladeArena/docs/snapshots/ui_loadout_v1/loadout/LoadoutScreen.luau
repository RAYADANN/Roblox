--!strict
-- Экран Loadout — копия Revolver Arena 1:1 (docs/references/ra/loadout). Чистая отрисовка: state + actions.
-- Холст 1280×720 design px под UIScale = min(экран/1280, экран/720): на 16:9 раскладка точно как в RA,
-- на широком телефоне холст шире (левая часть прижата влево, панель вправо, валюты и док по центру),
-- на 4:3 — выше (верх прижат вверх, док вниз).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local LoadoutTypes = require(script.Parent.LoadoutTypes)
local T = require(script.Parent.LoadoutTokens)
local Dock = require(script.Parent.parts.Dock)
local PreviewPanel = require(script.Parent.parts.PreviewPanel)
local RightPanel = require(script.Parent.parts.RightPanel)
local TopBar = require(script.Parent.parts.TopBar)
local useLayout = require(script.Parent.Parent.hooks.useLayout)

local e = React.createElement
local L = T.L

export type Props = {
	state: LoadoutTypes.State,
	actions: LoadoutTypes.Actions,
	viewport: Vector2?, -- stories/проверка соотношений: размер «экрана» (иначе — камера)
}

local function LoadoutScreen(props: Props): React.Node
	local layout = useLayout()
	local state, actions = props.state, props.actions
	local vp = props.viewport or layout.viewport
	local s = math.max(0.1, math.min(vp.X / L.canvasW, vp.Y / L.canvasH))
	local cw, ch = vp.X / s, vp.Y / s
	local popRef = React.useRef(nil :: UIScale?)

	-- появление: 0.96 → 1 (ease-out back), 0.22 с
	React.useEffect(function()
		local pop = popRef.current
		if pop then
			pop.Scale = 0.96
			TweenService:Create(pop, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		return nil
	end, {})

	-- нижние элементы (док) прижаты к низу холста: на 4:3 холст выше 720
	local extraH = ch - L.canvasH

	return e("Frame", {
		Name = "Loadout",
		BackgroundTransparency = 1,
		Size = if props.viewport then UDim2.fromOffset(vp.X, vp.Y) else UDim2.fromScale(1, 1),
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
		Canvas = e("Frame", {
			Name = "Canvas",
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(cw, ch),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
		}, {
			Scale = e("UIScale", { Scale = s }),
			Inner = e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
			}, {
				Pop = e("UIScale", { ref = popRef }),
				Title = e(TopBar.Title),
				Currency = e(TopBar.Currency, { coins = state.coins, gems = state.gems, onPlus = actions.addCurrency }),
				Preview = e(PreviewPanel, { state = state, actions = actions }),
				Right = e(RightPanel, { state = state, actions = actions }),
				DockWrap = e("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, L.canvasH),
					Position = UDim2.fromOffset(0, extraH),
				}, {
					Dock = e(Dock, { onDock = actions.dock }),
				}),
			}),
		}),
	})
end

return LoadoutScreen
