--!strict
-- Корень в design space 1280×720: ОДИН UIScale на весь слой (docs/UI_ADAPTIVITY.md).
-- Frame размером 1/scale экрана × UIScale = ровно экран; внутри все размеры — design px,
-- якоря по краям — через Scale-позиции. Отступ от вырезов — safe insets.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local useLayout = require(script.Parent.Parent.hooks.useLayout)

export type Props = {
	name: string?,
	z: number?,
	children: any?,
}

local function Scaled(props: Props): React.Node
	local layout = useLayout()
	local s = layout.uiScale
	return React.createElement("Frame", {
		Name = props.name or "Scaled",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1 / s, 1 / s),
		ZIndex = props.z,
	}, {
		Scale = React.createElement("UIScale", { Scale = s }),
		Content = React.createElement(React.Fragment, nil, props.children),
	})
end

return Scaled
