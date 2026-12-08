--!strict
-- RA C (раскладка): кнопка «Lobby» слева сверху в полосе кнопок Roblox — тёмная таблетка #1A1C22,
-- 3D-иконка выхода, белый кружок-keycap «L» на правом верхнем углу. Наведение 1,04 / нажатие 0,95.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)

local e = React.createElement
local Tokens = Kit.Tokens
local C = HudKit.C

export type Props = { x: number, y: number, touch: boolean, onClick: (() -> ())? }

local function LobbyButton(props: Props)
	local sc, scM = Kit.Motion.useMotor(1)
	return e("TextButton", {
		Name = "Lobby",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(props.x, props.y),
		Size = UDim2.fromOffset(0, 46),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.chip,
		BackgroundTransparency = 0.1,
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
		[React.Event.MouseEnter] = function()
			Kit.Motion.to(scM, 1.04, 0.1)
		end,
		[React.Event.MouseLeave] = function()
			Kit.Motion.to(scM, 1, 0.1)
		end,
		[React.Event.MouseButton1Down] = function()
			Kit.Motion.to(scM, 0.95, 0.06)
		end,
		[React.Event.MouseButton1Up] = function()
			Kit.Motion.to(scM, 1, 0.12, Enum.EasingStyle.Back)
		end,
		[React.Event.Activated] = function()
			if props.onClick then
				props.onClick()
			end
		end,
	}, {
		Scale = e("UIScale", { Scale = sc }),
		Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 18) }),
		L = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Icon = e("ImageLabel", {
			Size = UDim2.fromOffset(26, 26),
			BackgroundTransparency = 1,
			Image = Tokens.Icon.exit,
			LayoutOrder = 1,
		}),
		T = e(HudKit.Text, { text = "Lobby", size = 18, order = 2 }),
		Key = if not props.touch
			then e("Frame", {
				Size = UDim2.fromOffset(0, 0),
				BackgroundTransparency = 1,
				LayoutOrder = 3,
			}, {
				Badge = e("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(14, -20),
					Size = UDim2.fromOffset(22, 22),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BorderSizePixel = 0,
				}, {
					C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
					S = e("UIStroke", { Color = C.outline, Thickness = 1.5 }),
					T = e(HudKit.Text, { text = "L", size = 13, color = Tokens.C.textDark, box = UDim2.fromScale(1, 1) }),
				}),
			})
			else nil,
	})
end

return LobbyButton
