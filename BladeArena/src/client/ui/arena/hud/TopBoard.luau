--!strict
-- Топ-5 под таймером (RA §2): плитки-аватары в ряд, под каждой убийства (белым) и место «#1…#5».
-- №1 — золотая рамка и корона, остальные — красная рамка; свой игрок — белая рамка.
-- Если меня нет в топ-5 — 6-я плитка справа с моим местом.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaTypes = require(script.Parent.Parent.ArenaTypes)
local Atoms = require(script.Parent.Parent.components.Atoms)
local Motion = require(script.Parent.Parent.Motion)
local tokens = require(script.Parent.Parent.tokens)
local useLayout = require(script.Parent.Parent.Parent.hooks.useLayout)

local e = React.createElement

type ScoreEntry = ArenaTypes.ScoreEntry

local function Tile(props: { entry: ScoreEntry, isYou: boolean, order: number }): React.Node
	local layout = useLayout()
	local entry = props.entry
	local leader = entry.place == 1
	local pulseRef = Motion.usePulse(entry.kills, 1.15)
	local border = if props.isYou
		then tokens.Colors.white
		elseif leader then tokens.Colors.gold
		else tokens.Colors.red
	local tile = tokens.Size.tile
	local initial = string.upper(string.sub(entry.name, 1, 1))

	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(layout.px(tile + 4), layout.px(tile + 44)),
		LayoutOrder = props.order,
	}, {
		Avatar = e("ImageLabel", {
			Image = Atoms.avatarImage(entry.userId),
			BackgroundColor3 = tokens.Colors.plate,
			BackgroundTransparency = tokens.Alpha.plate,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(layout.px(tile), layout.px(tile)),
			Position = UDim2.new(0.5, 0, 0, layout.px(2)),
			AnchorPoint = Vector2.new(0.5, 0),
		}, {
			Scale = e("UIScale", { ref = pulseRef }),
			Corner = Atoms.corner(layout),
			Stroke = e("UIStroke", {
				Color = border,
				Thickness = layout.px(if leader or props.isYou then 3 else 2),
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Initial = if entry.userId <= 0
				then e(Atoms.Text, {
					text = initial,
					size = tokens.Text.h2,
					position = UDim2.fromScale(0.5, 0.5),
					anchor = Vector2.new(0.5, 0.5),
				})
				else nil,
			Crown = if leader and Atoms.hasIcon("Crown")
				then e(Atoms.Icon, {
					icon = "Crown",
					size = 26,
					position = UDim2.new(0.5, 0, 0, -layout.px(6)),
					anchor = Vector2.new(0.5, 1),
				})
				else nil,
		}),
		Kills = e(Atoms.Text, {
			text = tostring(entry.kills),
			size = tokens.Text.h3,
			position = UDim2.new(0.5, 0, 0, layout.px(tile + 4)),
			anchor = Vector2.new(0.5, 0),
		}),
		Place = e(Atoms.Text, {
			text = `#{entry.place}`,
			size = tokens.Text.small,
			font = tokens.Font.body,
			color = if leader then tokens.Colors.goldHi else tokens.Colors.textDim,
			position = UDim2.new(0.5, 0, 0, layout.px(tile + 26)),
			anchor = Vector2.new(0.5, 0),
		}),
	})
end

export type Props = {
	top: { ScoreEntry },
	you: ScoreEntry?,
	position: UDim2,
}

local function TopBoard(props: Props): React.Node
	local layout = useLayout()
	local youKey = if props.you then props.you.key else nil
	local children: { [string]: any } = {
		List = Atoms.row(layout, 8, Enum.VerticalAlignment.Top),
	}
	local inTop = false
	for i, entry in props.top do
		if i > 5 then
			break
		end
		local isYou = entry.key == youKey
		inTop = inTop or isYou
		children["t_" .. entry.key] = e(Tile, { entry = entry, isYou = isYou, order = i })
	end
	local you = props.you
	if you and not inTop then
		children.Gap = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(layout.px(6), 1),
			LayoutOrder = 10,
		})
		children["t_" .. you.key] = e(Tile, { entry = you, isYou = true, order = 11 })
	end

	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Position = props.position,
		AnchorPoint = Vector2.new(0.5, 0),
	}, children)
end

return TopBoard
