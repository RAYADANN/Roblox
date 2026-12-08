--!strict
-- Кил-фид справа сверху (RA §2): [убийца] [нож] [жертва] на тёмной скруглённой плашке;
-- свои строки — золотая заливка; у убийцы со стриком — огонь. До 6 строк, бледнеют к концу жизни.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaTypes = require(script.Parent.Parent.ArenaTypes)
local Atoms = require(script.Parent.Parent.components.Atoms)
local Motion = require(script.Parent.Parent.Motion)
local UiConfig = require(script.Parent.Parent.UiConfig)
local tokens = require(script.Parent.Parent.tokens)
local useLayout = require(script.Parent.Parent.Parent.hooks.useLayout)

local e = React.createElement

type FeedEntry = ArenaTypes.FeedEntry

local function Row(props: { entry: FeedEntry, clock: any }): React.Node
	local layout = useLayout()
	local entry = props.entry
	local alpha = props.clock:map(function(t: number)
		return Motion.lifeAlpha(t - entry.at, UiConfig.FeedTime, 0.15, UiConfig.FeedFade)
	end)
	local slide = props.clock:map(function(t: number)
		local k = Motion.outCubic((t - entry.at) / 0.2)
		return UDim2.fromOffset(math.floor((1 - k) * layout.px(40)), 0)
	end)
	local textColor = if entry.mine then tokens.Colors.ink else tokens.Colors.white
	local stroke = if entry.mine then 0 else 1.5
	-- Пустые иконки (id ещё не дал Daniil) не рисуем: пустой слот даёт дыру в строке.
	local fire = entry.killerStreak >= UiConfig.FeedStreakIcon and Atoms.hasIcon("Fire")
	local knife = Atoms.hasIcon("KnifeFeed")

	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, layout.px(tokens.Size.feedRow)),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = -entry.id,
	}, {
		Plate = e("Frame", {
			BackgroundColor3 = if entry.mine then tokens.Colors.gold else tokens.Colors.plate,
			BackgroundTransparency = alpha:map(function(a: number)
				local base = if entry.mine then 0.05 else tokens.Alpha.plate
				return base + (1 - base) * a
			end),
			BorderSizePixel = 0,
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			Position = slide,
		}, {
			Corner = Atoms.corner(layout),
			Pad = Atoms.padding(layout, 10, 0),
			List = Atoms.row(layout, if knife then 6 else 10),
			Fire = if fire
				then e(Atoms.Icon, { icon = "Fire", size = 18, order = 1, transparency = alpha })
				else nil,
			Killer = e(Atoms.Text, {
				text = entry.killerName,
				size = tokens.Text.body,
				font = tokens.Font.body,
				color = textColor,
				stroke = stroke,
				transparency = alpha,
				order = 2,
			}),
			Knife = if knife
				then e(Atoms.Icon, {
					icon = "KnifeFeed",
					sizeXY = Vector2.new(28, 16),
					size = 0,
					color = textColor,
					transparency = alpha,
					order = 3,
				})
				else nil,
			Victim = e(Atoms.Text, {
				text = entry.victimName,
				size = tokens.Text.body,
				font = tokens.Font.body,
				color = textColor,
				stroke = stroke,
				transparency = alpha,
				order = 4,
			}),
		}),
	})
end

export type Props = {
	feed: { FeedEntry },
	clock: any,
	maxRows: number?,
	position: UDim2,
}

local function KillFeed(props: Props): React.Node
	local layout = useLayout()
	local children: { [string]: any } = {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, layout.px(4)),
		}),
	}
	for i, entry in props.feed do
		if props.maxRows and i > props.maxRows then
			break
		end
		children["f" .. entry.id] = e(Row, { entry = entry, clock = props.clock })
	end
	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(layout.px(tokens.Size.feedW), layout.px(260)),
		Position = props.position,
		AnchorPoint = Vector2.new(1, 0),
	}, children)
end

return KillFeed
