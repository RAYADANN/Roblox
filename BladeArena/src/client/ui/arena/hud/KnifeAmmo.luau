--!strict
-- Ножи справа снизу (как патроны в RA §2): «RELOADING» мелко сверху при перезарядке,
-- ряд иконок ножей (брошенные тускнеют), крупное «8 /8».

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Atoms = require(script.Parent.Parent.components.Atoms)
local Motion = require(script.Parent.Parent.Motion)
local Strings = require(script.Parent.Parent.Strings)
local tokens = require(script.Parent.Parent.tokens)
local useLayout = require(script.Parent.Parent.Parent.hooks.useLayout)

local e = React.createElement

export type Props = {
	knives: number,
	capacity: number,
	reloading: boolean,
	position: UDim2,
	anchor: Vector2,
}

local function KnifeAmmo(props: Props): React.Node
	local layout = useLayout()
	local pulseRef = Motion.usePulse(props.knives, 1.12)
	local hasEmptyIcon = Atoms.hasIcon("KnifeAmmoEmpty")

	local icons: { [string]: any } = {
		List = Atoms.row(layout, 4, Enum.VerticalAlignment.Bottom, Enum.HorizontalAlignment.Right),
	}
	for i = 1, props.capacity do
		local full = i <= props.knives
		icons["k" .. i] = e(Atoms.Icon, {
			icon = if full or not hasEmptyIcon then "KnifeAmmo" else "KnifeAmmoEmpty",
			sizeXY = Vector2.new(tokens.Size.ammoIconW, tokens.Size.ammoIconH),
			size = 0,
			color = if full then tokens.Colors.goldHi else tokens.Colors.white,
			transparency = if full then 0 else 0.7,
			order = i,
		})
	end

	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Position = props.position,
		AnchorPoint = props.anchor,
	}, {
		List = Atoms.column(layout, 2, Enum.HorizontalAlignment.Right),
		Reloading = if props.reloading
			then e(Atoms.Text, {
				text = Strings.t("arena.reloading"),
				size = tokens.Text.small,
				font = tokens.Font.body,
				color = tokens.Colors.goldHi,
				order = 1,
			})
			else nil,
		Icons = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			LayoutOrder = 2,
		}, icons),
		Count = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			LayoutOrder = 3,
		}, {
			Scale = e("UIScale", { ref = pulseRef }),
			List = Atoms.row(layout, 4, Enum.VerticalAlignment.Bottom),
			Now = e(Atoms.Text, {
				text = tostring(props.knives),
				size = tokens.Text.h1,
				color = if props.knives == 0 then tokens.Colors.red else tokens.Colors.white,
				order = 1,
			}),
			Max = e(Atoms.Text, {
				text = `/{props.capacity}`,
				size = tokens.Text.h3,
				order = 2,
			}),
		}),
	})
end

return KnifeAmmo
