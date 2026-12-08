--!nonstrict
-- Card (ui v1): the Lucky Block product card — orange panel, dark title bar with the name, big icon on the left,
-- description lines, action on the right (Button), optional ribbon (red «Limited Time Only!» style) and badge.
-- Props: title, icon (Icons id), lines = { { text, color? } }, action (element), size (UDim2, default full × 170),
-- layoutOrder, ribbon (string), tag (element under the title, e.g. RarityTag), dim (owned / locked look).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Theme = require(script.Parent.Parent.Theme)
local C = require(script.Parent.Corner)
local Panel = require(script.Parent.Panel)
local Text = require(script.Parent.Text)
local Icon = require(script.Parent.Icon)

local e = React.createElement

local function Card(props)
	local h = props.height or 176
	local lines = {
		List = C.list(Enum.FillDirection.Vertical, 2, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center),
	}
	if props.tag then
		lines.Tag = e("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 0 }, {
			List = C.list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Left),
			Item = props.tag,
		})
	end
	if props.ribbon then
		lines.Ribbon = e(Text, {
			text = props.ribbon,
			textSize = Theme.Size.Body + 2,
			color = Theme.Color.Limited,
			stroke = Color3.new(1, 1, 1),
			thickness = 2.5,
			size = UDim2.new(1, 0, 0, 30),
			xAlign = Enum.TextXAlignment.Left,
			layoutOrder = 1,
		})
	end
	for i, l in props.lines or {} do
		lines["L" .. i] = e(Text, {
			text = l.text,
			textSize = l.size or Theme.Size.Body,
			color = l.color or Theme.Color.White,
			size = UDim2.new(1, 0, 0, (l.size or Theme.Size.Body) + 6),
			xAlign = Enum.TextXAlignment.Left,
			layoutOrder = 1 + i,
			rich = l.rich,
		})
	end
	return e(Panel, {
		kind = "Card",
		size = props.size or UDim2.new(1, -8, 0, h),
		layoutOrder = props.layoutOrder,
		top = if props.dim then Theme.Darken(Theme.Color.CardTop, 0.3) else nil,
		bot = if props.dim then Theme.Darken(Theme.Color.CardBot, 0.3) else nil,
	}, {
		TitleBar = e("Frame", {
			Size = UDim2.new(1, -16, 0, 50),
			Position = UDim2.fromOffset(8, 8),
			BackgroundColor3 = Theme.Color.CardTitleBar,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
		}, {
			Corner = C.corner(Theme.Radius.M),
			Title = e(Text, {
				text = props.title or "",
				textSize = Theme.Size.Big + 2,
				size = UDim2.new(1, -24, 1, 0),
				position = UDim2.fromOffset(16, 0),
				xAlign = Enum.TextXAlignment.Left,
				thickness = 3.5,
			}),
			Badge = props.badge and e(Text, {
				text = props.badge,
				textSize = Theme.Size.Body,
				color = Theme.Color.Gold,
				size = UDim2.new(0.5, -16, 1, 0),
				position = UDim2.new(0.5, 0, 0, 0),
				xAlign = Enum.TextXAlignment.Right,
			}) or nil,
		}),
		Icon = e(Icon, {
			id = props.icon,
			size = UDim2.fromOffset(h - 80, h - 80),
			position = UDim2.fromOffset(18, 66),
		}),
		Lines = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -(h - 80) - 300, 1, -74),
			Position = UDim2.fromOffset(h - 80 + 36, 64),
		}, lines),
		Action = props.action and e("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Size = UDim2.new(0, 250, 1, -74),
			Position = UDim2.new(1, -16, 0, 64),
		}, {
			List = C.list(Enum.FillDirection.Vertical, 8, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center),
			Item = props.action,
		}) or nil,
	})
end

return Card
