--!strict
-- Окно (магазин / кейс / инвентарь): компактное по центру, цветная шапка с заголовком слева,
-- красный квадратный X справа, тёмное тело. Мир за окном виден (лёгкое затемнение).
-- Размер — design px; если не влезает (телефон) — общий fit-UIScale, внутри сырые design px.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)
local useLayout = require(script.Parent.Parent.hooks.useLayout)
local Ui = require(script.Parent.Ui)
local CloseButton = require(script.Parent.CloseButton)
local usePop = require(script.Parent.usePop)

local e = React.createElement

export type Props = {
	title: string,
	accent: string?, -- ключ theme.Button
	width: number,
	height: number,
	onClose: (() -> ())?,
	dim: boolean?,
	children: any?,
}

local HEADER = 60

local function Window(p: Props): React.Node
	local layout = useLayout()
	local pop = usePop(p.title)
	local style = theme.Button[p.accent or "blue"]
	-- экран в design px (корень Scaled), fit-масштаб окна
	local vw = layout.viewport.X / layout.uiScale
	local vh = layout.viewport.Y / layout.uiScale
	local fit = math.min(1, vw * 0.94 / p.width, vh * 0.9 / p.height)

	return e("Frame", {
		Name = "Window_" .. p.title,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 50,
	}, {
		Dim = if p.dim ~= false
			then e("TextButton", {
				Text = "",
				AutoButtonColor = false,
				BackgroundColor3 = theme.Colors.dim,
				BackgroundTransparency = 0.6,
				BorderSizePixel = 0,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 50,
			})
			else nil,
		Holder = e("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(p.width, p.height),
			ZIndex = 51,
		}, {
			Fit = e("UIScale", { Scale = fit }),
			Panel = e("Frame", {
				BackgroundColor3 = theme.Colors.winBody,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(1, 1),
				ZIndex = 51,
			}, {
				Pop = e("UIScale", { ref = pop }),
				Corner = Ui.corner(theme.Radius.win),
				Edge = Ui.stroke(theme.Colors.winEdge, theme.Stroke.win),
				Header = e("Frame", {
					BackgroundColor3 = style.fill,
					BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 0, HEADER),
				}, {
					Corner = Ui.corner(theme.Radius.win),
					Sheen = Ui.sheen(0.22),
					-- нижние углы шапки прямые: полоса того же цвета
					Square = e("Frame", {
						BackgroundColor3 = style.fill,
						BorderSizePixel = 0,
						Position = UDim2.new(0, 0, 1, -14),
						Size = UDim2.new(1, 0, 0, 14),
					}, { Shade = e("UIGradient", { Color = ColorSequence.new(Color3.new(0.8, 0.8, 0.8)) }) }),
					Title = Ui.text({
						text = string.upper(p.title),
						size = theme.TextSize.title,
						stroke = theme.Stroke.textBig,
						xAlign = Enum.TextXAlignment.Left,
						position = UDim2.fromOffset(theme.Space.lg, 0),
						boxSize = UDim2.new(1, -120, 1, 0),
						z = 3,
					}),
					Close = if p.onClose
						then e(CloseButton, {
							onClick = p.onClose,
							anchor = Vector2.new(1, 0.5),
							position = UDim2.new(1, -theme.Space.md, 0.5, 0),
						})
						else nil,
				}),
				Body = e("Frame", {
					Name = "Body",
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(0, HEADER),
					Size = UDim2.new(1, 0, 1, -HEADER),
				}, {
					Pad = Ui.pad(theme.Space.md),
					Content = e(React.Fragment, nil, p.children),
				}),
			}),
		}),
	})
end

return Window
