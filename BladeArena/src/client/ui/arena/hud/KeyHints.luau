--!strict
-- Подсказки клавиш слева снизу (RA §2): «C Slide · RMB Aim · R Reload · F Inspect».
-- Геймпад (последний ввод) — кнопки геймпада из UiConfig.KeyHints[].pad. Телефон — не показываются (ArenaHud).
-- Активное действие — клавиша золотом (R при перезарядке, RMB при прицеле).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Atoms = require(script.Parent.Parent.components.Atoms)
local UiConfig = require(script.Parent.Parent.UiConfig)
local tokens = require(script.Parent.Parent.tokens)
local useLayout = require(script.Parent.Parent.Parent.hooks.useLayout)

local e = React.createElement

export type Props = {
	reloading: boolean,
	aiming: boolean,
	position: UDim2,
}

local function isGamepad(t: Enum.UserInputType): boolean
	return t.Name:sub(1, 7) == "Gamepad"
end

-- Последний ввод — геймпад? Меняется только при смене устройства (не на каждое нажатие).
local function useGamepad(): boolean
	local pad, setPad = React.useState(isGamepad(UserInputService:GetLastInputType()))
	React.useEffect(function()
		local conn = UserInputService.LastInputTypeChanged:Connect(function(t)
			if t == Enum.UserInputType.Focus or t == Enum.UserInputType.None then
				return
			end
			setPad(isGamepad(t))
		end)
		return function()
			conn:Disconnect()
		end
	end, {})
	return pad
end

local function KeyHints(props: Props): React.Node
	local layout = useLayout()
	local pad = useGamepad()
	local children: { [string]: any } = {
		List = Atoms.row(layout, 16),
	}
	for i, hint in UiConfig.KeyHints do
		local active = (hint.action == "reload" and props.reloading) or (hint.action == "aim" and props.aiming)
		children["h" .. i] = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			LayoutOrder = i,
		}, {
			List = Atoms.row(layout, 6),
			Key = e(Atoms.KeyCap, { cap = if pad then hint.pad else hint.key, active = active, order = 1 }),
			Label = e(Atoms.Text, {
				text = hint.label,
				size = tokens.Text.small,
				font = tokens.Font.body,
				color = if active then tokens.Colors.goldHi else tokens.Colors.white,
				stroke = 1.5,
				order = 2,
			}),
		})
	end
	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Position = props.position,
		AnchorPoint = Vector2.new(0, 1),
	}, children)
end

return KeyHints
