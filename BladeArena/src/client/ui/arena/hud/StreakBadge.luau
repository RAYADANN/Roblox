--!strict
-- Стрик слева по центру (RA §2): крупная иконка огня и белое «x3» поверх; пульс при росте.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Atoms = require(script.Parent.Parent.components.Atoms)
local Motion = require(script.Parent.Parent.Motion)
local tokens = require(script.Parent.Parent.tokens)
local useLayout = require(script.Parent.Parent.Parent.hooks.useLayout)

local e = React.createElement

export type Props = {
	streak: number,
	position: UDim2,
}

local function StreakBadge(props: Props): React.Node
	local layout = useLayout()
	local pulseRef = Motion.usePulse(props.streak, 1.3)
	local size = 84
	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(layout.px(size), layout.px(size)),
		Position = props.position,
		AnchorPoint = Vector2.new(0, 0.5),
	}, {
		Scale = e("UIScale", { ref = pulseRef }),
		Fire = e(Atoms.Icon, {
			icon = "Fire",
			size = size,
			position = UDim2.fromScale(0.5, 0.5),
			anchor = Vector2.new(0.5, 0.5),
		}),
		Count = e(Atoms.Text, {
			text = `x{props.streak}`,
			size = tokens.Text.h1,
			stroke = tokens.Size.strokeHero,
			position = UDim2.fromScale(0.5, 0.62),
			anchor = Vector2.new(0.5, 0.5),
			z = 2,
		}),
	})
end

return StreakBadge
