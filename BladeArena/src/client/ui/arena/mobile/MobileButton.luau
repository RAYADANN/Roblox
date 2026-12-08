--!strict
-- Круглая мобильная кнопка. Игра: удержание (onDown/onUp) или нажатие. Правка: перетаскивание и выбор.
-- Иконка — слот из UiConfig.Icons; пока картинки нет — короткая подпись.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Atoms = require(script.Parent.Parent.components.Atoms)
local Motion = require(script.Parent.Parent.Motion)
local tokens = require(script.Parent.Parent.tokens)
local useLayout = require(script.Parent.Parent.Parent.hooks.useLayout)

local e = React.createElement

export type Props = {
	id: string,
	label: string,
	icon: string,
	x: number, -- центр, доля экрана
	y: number,
	size: number, -- design px (база × множитель раскладки)
	toggled: boolean?, -- подсветка (прицел включён)
	editing: boolean,
	selected: boolean,
	onDown: (() -> ())?,
	onUp: (() -> ())?,
	onSelect: (id: string) -> (),
	onMove: (id: string, x: number, y: number) -> (),
}

local function isPointer(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

local function MobileButton(props: Props): React.Node
	local layout = useLayout()
	local scaleRef = React.useRef(nil :: UIScale?)
	local propsRef = React.useRef(props)
	propsRef.current = props
	local activeConns = React.useRef({} :: { RBXScriptConnection })
	local held = React.useRef(false)

	local function release()
		if held.current then
			held.current = false
			local onUp = propsRef.current.onUp
			if onUp then
				onUp()
			end
		end
	end

	local function disconnect()
		for _, c in activeConns.current do
			c:Disconnect()
		end
		activeConns.current = {}
	end

	React.useEffect(function()
		return function()
			disconnect()
			release() -- кнопка исчезла (смерть, меню) — ничего не «залипает»
		end
	end, {})

	local function onInputBegan(rbx: GuiObject, input: InputObject)
		if not isPointer(input) then
			return
		end
		local p = propsRef.current
		disconnect()
		release()
		Motion.press(scaleRef.current, true)

		if p.editing then
			p.onSelect(p.id)
			local parent = rbx.Parent :: GuiObject?
			if not parent then
				return
			end
			local startPos = input.Position
			local startCenter = rbx.AbsolutePosition + rbx.AbsoluteSize / 2
			local function moveTo(pos: Vector3)
				local center = startCenter + Vector2.new(pos.X - startPos.X, pos.Y - startPos.Y)
				local rel = (center - parent.AbsolutePosition) / parent.AbsoluteSize
				propsRef.current.onMove(p.id, rel.X, rel.Y)
			end
			table.insert(
				activeConns.current,
				UserInputService.InputChanged:Connect(function(changed: InputObject)
					if changed == input or (input.UserInputType == Enum.UserInputType.MouseButton1 and changed.UserInputType == Enum.UserInputType.MouseMovement) then
						moveTo(changed.Position)
					end
				end)
			)
		elseif p.onDown then
			held.current = true
			p.onDown()
		end

		table.insert(
			activeConns.current,
			input:GetPropertyChangedSignal("UserInputState"):Connect(function()
				if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
					disconnect()
					Motion.press(scaleRef.current, false)
					release()
				end
			end)
		)
	end

	local px = layout.touch(props.size)
	local toggled = props.toggled == true
	local ring = if props.editing and props.selected
		then tokens.Colors.green
		elseif toggled then tokens.Colors.gold
		else tokens.Colors.white
	local hasIcon = Atoms.hasIcon(props.icon)

	return e("TextButton", {
		Name = "Mobile_" .. props.id,
		Text = "",
		AutoButtonColor = false,
		Active = true,
		BackgroundColor3 = if toggled then tokens.Colors.gold else tokens.Colors.plate,
		BackgroundTransparency = if toggled then 0.35 else tokens.Alpha.button,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(px, px),
		Position = UDim2.fromScale(props.x, props.y),
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = 5,
		[React.Event.InputBegan] = onInputBegan,
	}, {
		Scale = e("UIScale", { ref = scaleRef }),
		Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Stroke = e("UIStroke", {
			Color = ring,
			Thickness = layout.px(if props.editing and props.selected then 3 else 2),
			Transparency = if props.editing or toggled then 0 else 0.45,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		Icon = e(Atoms.Icon, {
			icon = props.icon,
			size = math.floor(props.size * 0.55),
			position = UDim2.fromScale(0.5, 0.5),
			anchor = Vector2.new(0.5, 0.5),
			color = if toggled then tokens.Colors.ink else tokens.Colors.white,
		}),
		Label = if not hasIcon
			then e(Atoms.Text, {
				text = props.label,
				size = if props.size >= 80 then tokens.Text.h3 else tokens.Text.small,
				color = if toggled then tokens.Colors.ink else tokens.Colors.white,
				stroke = if toggled then 0 else 1.5,
				position = UDim2.fromScale(0.5, 0.5),
				anchor = Vector2.new(0.5, 0.5),
			})
			else nil,
	})
end

return MobileButton
