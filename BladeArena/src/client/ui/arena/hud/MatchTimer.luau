--!strict
-- Таймер по центру сверху (RA §2): песочные часы + «04:57» белым жирным без плашки, под ним режим мелко.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Atoms = require(script.Parent.Parent.components.Atoms)
local Motion = require(script.Parent.Parent.Motion)
local Strings = require(script.Parent.Parent.Strings)
local tokens = require(script.Parent.Parent.tokens)
local useLayout = require(script.Parent.Parent.Parent.hooks.useLayout)

local e = React.createElement

export type Props = {
	clock: any, -- binding os.clock()
	endsAt: number, -- серверное время
	mode: string,
	position: UDim2,
	anchor: Vector2?,
}

local function MatchTimer(props: Props): React.Node
	local layout = useLayout()
	local offset = Motion.serverNow() - os.clock()
	local timeText = props.clock:map(function(t: number)
		return Strings.clock(props.endsAt - (t + offset))
	end)
	local lowColor = props.clock:map(function(t: number)
		local left = props.endsAt - (t + offset)
		return if left <= 10 and left > 0 then tokens.Colors.red else tokens.Colors.white
	end)

	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Position = props.position,
		AnchorPoint = props.anchor or Vector2.new(0.5, 0),
	}, {
		List = Atoms.column(layout, 0),
		Top = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			LayoutOrder = 1,
		}, {
			List = Atoms.row(layout, 6),
			Hourglass = e(Atoms.Icon, { icon = "Hourglass", size = 22, order = 1 }),
			Time = e(Atoms.Text, {
				text = timeText,
				size = tokens.Text.h2,
				color = lowColor,
				order = 2,
			}),
		}),
		Mode = e(Atoms.Text, {
			text = props.mode,
			size = tokens.Text.small,
			font = tokens.Font.body,
			order = 2,
		}),
	})
end

return MatchTimer
