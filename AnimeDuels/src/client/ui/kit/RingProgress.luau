--!strict
-- Кольцо прогресса (перезарядка техники): две половины-клипа с обводкой круга и
-- градиентом прозрачности, повёрнутым по прогрессу. Функциональный индикатор, не украшение.
-- progress 0..1 — заполненная доля по часовой стрелке от 12 часов.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local e = React.createElement

export type Props = {
	size: number, -- диаметр, design px
	thickness: number,
	progress: number,
	color: Color3,
	z: number?,
}

local HALF = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.499, 1),
	NumberSequenceKeypoint.new(0.5, 0),
	NumberSequenceKeypoint.new(1, 0),
})

-- Поворот градиента для правой/левой половины (вынесено — то же использует MobileButtons).
local function rotations(p: number): (number, number)
	local deg = math.clamp(p, 0, 1) * 360
	return math.clamp(deg, 0, 180) - 180, math.clamp(deg - 180, 0, 180)
end

local function half(side: "R" | "L", rot: number, p: Props): React.Node
	local isR = side == "R"
	return e("Frame", {
		Name = "Half" .. side,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.fromScale(if isR then 0.5 else 0, 0),
		Size = UDim2.fromScale(0.5, 1),
		ZIndex = p.z,
	}, {
		Circle = e("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(if isR then -1 else 0, 0),
			Size = UDim2.fromScale(2, 1),
			ZIndex = p.z,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Stroke = e("UIStroke", {
				Color = p.color,
				Thickness = p.thickness,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}, {
				Grad = e("UIGradient", { Transparency = HALF, Rotation = rot }),
			}),
		}),
	})
end

local function RingProgress(p: Props): React.Node
	local r, l = rotations(p.progress)
	return e("Frame", {
		Name = "Ring",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(p.size, p.size),
		ZIndex = p.z,
	}, {
		R = half("R", r, p),
		L = half("L", l, p),
	})
end

return {
	Component = RingProgress,
	rotations = rotations,
	HALF = HALF,
}
