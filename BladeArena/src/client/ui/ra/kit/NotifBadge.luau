--!strict
-- B0. Бейдж уведомления: красный круг #DB2C2C 26 px + белая обводка 2 px (RA 02: снаружи 30), белая цифра 16
-- (RA: прописная 8–9 px). Цифра СТРОГО по центру: TextX/YAlignment Center + поправка базовой линии Builder Sans
-- (DIGIT_NUDGE, замер в Studio ui-polish 22.11: без неё цифра сидит ниже центра). Новое значение → pop-пружина.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Tokens = require(script.Parent.Tokens)
local Motion = require(script.Parent.Motion)
local e = React.createElement

export type Props = {
	count: number,
	size: number?,
	position: UDim2?,
	anchorPoint: Vector2?,
	zIndex: number?,
}

-- Builder Sans: строка выше цифры (место под выносные элементы), поэтому по центру строки цифра смещена.
-- Поправка в долях кегля (отрицательная — вверх); подобрана замером центра глифа в Studio.
local DIGIT_NUDGE = -0.07

local function NotifBadge(props: Props)
	local size = props.size or 26
	local scale, scaleM = Motion.useMotor(if props.count > 0 then 1 else 0)
	local prev = React.useRef(props.count)

	React.useEffect(function()
		if props.count <= 0 then
			Motion.to(scaleM, 0, 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		elseif props.count ~= prev.current then
			Motion.springFrom(scaleM, 0.4, 1, "pop") -- перелёт ≈1,2 и мягкий возврат
		end
		prev.current = props.count
	end, { props.count })

	return e("Frame", {
		Name = "Badge",
		Size = UDim2.fromOffset(size, size),
		Position = props.position or UDim2.new(1, -4, 0, 4),
		AnchorPoint = props.anchorPoint or Vector2.new(0.5, 0.5),
		BackgroundColor3 = Tokens.C.badge,
		BorderSizePixel = 0,
		ZIndex = props.zIndex or 10,
	}, {
		Scale = e("UIScale", { Scale = scale }),
		Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Stroke = e("UIStroke", { Color = Tokens.C.white, Thickness = 2 }),
		Label = e("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, math.floor(size * 0.62) * DIGIT_NUDGE),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			FontFace = Tokens.Font.ExtraBold,
			Text = if props.count > 99 then "99+" else tostring(props.count),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextSize = math.floor(size * 0.62),
			TextColor3 = Tokens.C.white,
			ZIndex = (props.zIndex or 10) + 1,
		}),
	})
end

return NotifBadge
