--!strict
-- A2/A4. Панель (тёмная полупрозрачная, UICorner 12, без мягкой тени) и строка внутри панели
-- (#1C1F26, обводка 1 px #2A2D36, UICorner 10).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Tokens = require(script.Parent.Tokens)
local e = React.createElement

export type PanelProps = {
	size: UDim2,
	position: UDim2?,
	anchorPoint: Vector2?,
	title: string?,
	titleSize: number?,
	soft: boolean?, -- панель квестов/сервер-лист: прозрачнее (0,15)
	padding: number?,
	layoutOrder: number?,
	children: any?,
}

local Panel = {}

function Panel.Panel(props: PanelProps)
	local pad = props.padding or 22
	local top = if props.title then pad + (props.titleSize or 22) + 14 else pad
	return e("Frame", {
		Name = "Panel",
		Size = props.size,
		Position = props.position,
		AnchorPoint = props.anchorPoint,
		BackgroundColor3 = if props.soft then Tokens.C.panelSoft else Tokens.C.panel,
		BackgroundTransparency = if props.soft then 0.15 else 0.1,
		BorderSizePixel = 0,
		LayoutOrder = props.layoutOrder,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, Tokens.R.panel) }),
		Title = if props.title
			then e("TextLabel", {
				Position = UDim2.fromOffset(pad, pad - 2),
				Size = UDim2.new(1, -pad * 2, 0, props.titleSize or 22),
				BackgroundTransparency = 1,
				FontFace = Tokens.Font.ExtraBold,
				Text = props.title,
				TextSize = props.titleSize or 22,
				TextColor3 = Tokens.C.white,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			else nil,
		Content = e("Frame", {
			Position = UDim2.fromOffset(pad - 10, top),
			Size = UDim2.new(1, -(pad - 10) * 2, 1, -top - (pad - 10)),
			BackgroundTransparency = 1,
		}, props.children),
	})
end

export type RowProps = {
	size: UDim2,
	position: UDim2?,
	layoutOrder: number?,
	selected: boolean?,
	children: any?,
}

function Panel.Row(props: RowProps)
	return e("Frame", {
		Name = "Row",
		Size = props.size,
		Position = props.position,
		BackgroundColor3 = Tokens.C.row,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		LayoutOrder = props.layoutOrder,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, Tokens.R.row) }),
		Stroke = e("UIStroke", {
			Color = if props.selected then Tokens.C.white else Tokens.C.rowStroke,
			Thickness = if props.selected then 3 else 1,
		}),
		Inner = e(React.Fragment, nil, props.children),
	})
end

-- B8. Строка настройки: h 91, иконка 56 в тёмном квадрате, заголовок 25, описание 14, контрол справа.
-- RA 23_settings_hud (кадр 1009): строка 1103×91, шаг 103; прописная заголовка 14 px, описания 8 px → /0,56.
export type SettingRowProps = {
	icon: string,
	title: string,
	desc: string,
	width: number,
	layoutOrder: number?,
	control: any,
}

function Panel.SettingRow(props: SettingRowProps)
	return e(Panel.Row, {
		size = UDim2.fromOffset(props.width, 91),
		layoutOrder = props.layoutOrder,
	}, {
		IconBox = e("Frame", {
			Position = UDim2.fromOffset(20, 18),
			Size = UDim2.fromOffset(56, 56),
			BackgroundColor3 = Tokens.C.iconSquare,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			Icon = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(44, 44),
				BackgroundTransparency = 1,
				Image = props.icon,
			}),
		}),
		Title = e("TextLabel", {
			Position = UDim2.fromOffset(93, 14),
			Size = UDim2.fromOffset(470, 30),
			BackgroundTransparency = 1,
			FontFace = Tokens.Font.ExtraBold,
			Text = props.title,
			TextSize = 25,
			TextColor3 = Tokens.C.white,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		Desc = e("TextLabel", {
			Position = UDim2.fromOffset(95, 52),
			Size = UDim2.fromOffset(480, 20),
			BackgroundTransparency = 1,
			FontFace = Tokens.Font.Bold,
			Text = props.desc,
			TextSize = 14,
			TextColor3 = Tokens.C.textSecondary,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		Control = e("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0.52, 0, 0.5, 0),
			Size = UDim2.new(0.44, 0, 1, 0),
			BackgroundTransparency = 1,
		}, {
			List = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
			}),
			C = props.control,
		}),
	})
end

return Panel
