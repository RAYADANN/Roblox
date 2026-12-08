--!strict
-- B0. Заголовок страницы: 3D-иконка + «Title» 57 (обводка #14161C) + подзаголовок 20 #C8CCD6.
-- Кегли по RA (ui-polish 22.11): прописная заголовка 32 px, подзаголовка 11 px из кадра 1009 → /0,56.
-- CloseButton: [Bksp] + красный квадрат с 3D-крестиком (B8). TimerLabel: «Season ends in» + будильник + «10d 12h» 22.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Tokens = require(script.Parent.Tokens)
local Button = require(script.Parent.Button)
local KeyHint = require(script.Parent.KeyHint)
local e = React.createElement

local ScreenHeader = {}

export type HeaderProps = {
	icon: string,
	title: string,
	subtitle: string?,
	position: UDim2?,
}

function ScreenHeader.Header(props: HeaderProps)
	return e("Frame", {
		Name = "ScreenHeader",
		Position = props.position or UDim2.fromOffset(110, 62),
		Size = UDim2.fromOffset(700, 100),
		BackgroundTransparency = 1,
	}, {
		Icon = e("ImageLabel", {
			Position = UDim2.fromOffset(0, -4),
			Size = UDim2.fromOffset(84, 84),
			BackgroundTransparency = 1,
			Image = props.icon,
		}),
		Title = e("TextLabel", {
			Position = UDim2.fromOffset(104, 0),
			Size = UDim2.fromOffset(580, 60),
			BackgroundTransparency = 1,
			FontFace = Tokens.Font.ExtraBold,
			Text = props.title,
			TextSize = 57,
			TextColor3 = Tokens.C.white,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, { Stroke = e("UIStroke", { Color = Tokens.C.outline, Thickness = 3, LineJoinMode = Enum.LineJoinMode.Round }) }),
		Sub = if props.subtitle
			then e("TextLabel", {
				Position = UDim2.fromOffset(106, 61),
				Size = UDim2.fromOffset(580, 24),
				BackgroundTransparency = 1,
				FontFace = Tokens.Font.Bold,
				Text = props.subtitle,
				TextSize = 20,
				TextColor3 = Tokens.C.textSecondary,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, { Stroke = e("UIStroke", { Color = Tokens.C.outline, Thickness = 1.5, Transparency = 0.4 }) })
			else nil,
	})
end

export type CloseProps = {
	onClose: () -> (),
	bindKey: boolean?,
	position: UDim2?,
	anchorPoint: Vector2?,
}

function ScreenHeader.CloseButton(props: CloseProps)
	local latest = React.useRef(props.onClose)
	latest.current = props.onClose
	React.useEffect(function()
		if not props.bindKey then
			return nil
		end
		local conn = UserInputService.InputBegan:Connect(function(input, gp)
			if not gp and input.KeyCode == Enum.KeyCode.Backspace then
				latest.current()
			end
		end)
		return function()
			conn:Disconnect()
		end
	end, { props.bindKey })
	return e("Frame", {
		Name = "Close",
		Size = UDim2.fromOffset(130, 60),
		Position = props.position,
		AnchorPoint = props.anchorPoint,
		BackgroundTransparency = 1,
	}, {
		Key = e(KeyHint, { label = "Bksp", textSize = 14, anchorPoint = Vector2.new(0, 0.5), position = UDim2.new(0, 0, 0.5, -6) }),
		Btn = e(Button, {
			variant = "red",
			size = Vector2.new(58, 52), -- RA: 58×52 (кадр 1009)
			icon = Tokens.Icon.close_x,
			iconSize = 32,
			anchorPoint = Vector2.new(1, 0.5),
			position = UDim2.new(1, 0, 0.5, 0),
			onClick = props.onClose,
		}),
	})
end

export type TimerProps = { label: string, value: string, position: UDim2?, anchorPoint: Vector2? }

function ScreenHeader.Timer(props: TimerProps)
	return e("Frame", {
		Name = "Timer",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 40),
		Position = props.position,
		AnchorPoint = props.anchorPoint,
		BackgroundTransparency = 1,
	}, {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		L = e("TextLabel", {
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 24),
			BackgroundTransparency = 1,
			FontFace = Tokens.Font.Bold,
			Text = props.label,
			TextSize = 17,
			TextColor3 = Tokens.C.textSecondary,
			LayoutOrder = 1,
		}),
		I = e("ImageLabel", {
			Size = UDim2.fromOffset(34, 34),
			BackgroundTransparency = 1,
			Image = Tokens.Icon.clock,
			LayoutOrder = 2,
		}),
		V = e("TextLabel", {
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 28),
			BackgroundTransparency = 1,
			FontFace = Tokens.Font.ExtraBold,
			Text = props.value,
			TextSize = 23,
			TextColor3 = Tokens.C.white,
			LayoutOrder = 3,
		}, { Stroke = e("UIStroke", { Color = Tokens.C.outline, Thickness = 2 }) }),
	})
end

return ScreenHeader
