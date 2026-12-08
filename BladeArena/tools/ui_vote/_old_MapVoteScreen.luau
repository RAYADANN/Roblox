--!strict
-- Голосование за карту (GDD §5.2; в видео RA не показано — сделано в стиле RA: тёмные плашки, зелёный выбор,
-- золото победителя). До 3 карточек: превью карты (слот), имя, число голосов; клик или клавиши 1–3.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaTypes = require(script.Parent.Parent.ArenaTypes)
local Atoms = require(script.Parent.Parent.components.Atoms)
local Motion = require(script.Parent.Parent.Motion)
local Strings = require(script.Parent.Parent.Strings)
local UiConfig = require(script.Parent.Parent.UiConfig)
local tokens = require(script.Parent.Parent.tokens)
local useLayout = require(script.Parent.Parent.Parent.hooks.useLayout)

local e = React.createElement

local CARD_W = 300
local CARD_H = 210
local NAME_H = 44

local function MapCard(props: {
	option: ArenaTypes.MapOption,
	index: number,
	votes: number,
	mine: boolean,
	winner: number?,
	isTouch: boolean,
	clock: any,
	startAt: number,
	onVote: (number) -> (),
}): React.Node
	local layout = useLayout()
	local isWinner = props.winner == props.index
	local lost = props.winner ~= nil and not isWinner
	local startAt = props.startAt
	local appear = props.clock:map(function(t: number)
		return 1 - Motion.outCubic((t - startAt) / 0.22)
	end)
	local pop = props.clock:map(function(t: number)
		local age = t - startAt
		return if age < 0 then 0.85 else Motion.popScale(age, 0.85, 0.3)
	end)
	local border = if isWinner then tokens.Colors.gold elseif props.mine then tokens.Colors.green else tokens.Colors.plate
	local thumbs = UiConfig.MapThumbs :: { [string]: string }

	return e("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Modal = props.index == 1, -- курсор свободен, пока экран открыт
		BackgroundColor3 = tokens.Colors.plateDeep,
		BackgroundTransparency = appear:map(function(a: number)
			return if lost then 0.5 + 0.5 * a else 0.05 + 0.95 * a
		end),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(layout.px(CARD_W), layout.px(CARD_H)),
		LayoutOrder = props.index,
		[React.Event.Activated] = function()
			if props.winner == nil then
				props.onVote(props.index)
			end
		end,
	}, {
		Pop = e("UIScale", { Scale = pop }),
		Corner = Atoms.corner(layout, 12),
		Stroke = e("UIStroke", {
			Color = border,
			Thickness = layout.px(if isWinner or props.mine then 4 else 2),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		Thumb = e("ImageLabel", {
			Name = "MapThumb",
			Image = thumbs[props.option.mapId] or "",
			ImageTransparency = if lost then 0.6 else 0,
			ScaleType = Enum.ScaleType.Crop,
			BackgroundColor3 = tokens.Colors.plate,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 1, -layout.px(NAME_H)),
		}, {
			Corner = Atoms.corner(layout, 12),
		}),
		Name = e(Atoms.Text, {
			text = props.option.name,
			size = tokens.Text.h3,
			box = UDim2.new(1, 0, 0, layout.px(NAME_H)),
			position = UDim2.new(0, 0, 1, -layout.px(NAME_H)),
		}),
		Votes = e("Frame", {
			BackgroundColor3 = if props.mine then tokens.Colors.green else tokens.Colors.plate,
			BackgroundTransparency = 0.1,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(layout.px(40), layout.px(32)),
			AutomaticSize = Enum.AutomaticSize.X,
			Position = UDim2.new(1, -layout.px(8), 0, layout.px(8)),
			AnchorPoint = Vector2.new(1, 0),
		}, {
			Corner = Atoms.corner(layout),
			Pad = Atoms.padding(layout, 8, 0),
			List = Atoms.row(layout, 0, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
			Count = e(Atoms.Text, { text = tostring(props.votes), size = tokens.Text.h3 }),
		}),
		Key = if not props.isTouch
			then e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				Position = UDim2.fromOffset(layout.px(8), layout.px(8)),
			}, {
				Cap = e(Atoms.KeyCap, { cap = tostring(props.index) }),
			})
			else nil,
		Tag = if props.mine or isWinner
			then e("Frame", {
				BackgroundColor3 = if isWinner then tokens.Colors.gold else tokens.Colors.green,
				BorderSizePixel = 0,
				Size = UDim2.fromOffset(0, layout.px(28)),
				AutomaticSize = Enum.AutomaticSize.X,
				Position = UDim2.new(0.5, 0, 1, -layout.px(NAME_H + 8)),
				AnchorPoint = Vector2.new(0.5, 1),
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Pad = Atoms.padding(layout, 12, 0),
				List = Atoms.row(layout, 0, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
				Label = e(Atoms.Text, {
					text = if isWinner then Strings.t("arena.nextMap") else Strings.t("arena.voted"),
					size = tokens.Text.body,
					color = if isWinner then tokens.Colors.ink else tokens.Colors.white,
					stroke = if isWinner then 0 else 1.5,
				}),
			})
			else nil,
	})
end

export type Props = {
	vote: ArenaTypes.Vote,
	clock: any,
	isTouch: boolean,
	onVote: (number) -> (),
}

local function MapVoteScreen(props: Props): React.Node
	local layout = useLayout()
	local v = props.vote
	local offset = Motion.serverNow() - os.clock()
	local timer = props.clock:map(function(t: number)
		return tostring(math.max(0, math.ceil(v.endsAt - (t + offset))))
	end)
	local cards: { [string]: any } = { List = Atoms.row(layout, 24) }
	for i, option in v.options do
		cards["m" .. i] = e(MapCard, {
			option = option,
			index = i,
			votes = v.counts[i] or 0,
			mine = v.yourVote == i,
			winner = v.winner,
			isTouch = props.isTouch,
			clock = props.clock,
			startAt = v.at + 0.1 + (i - 1) * 0.06,
			onVote = props.onVote,
		})
	end

	return e("Frame", {
		BackgroundColor3 = tokens.Colors.dim,
		BackgroundTransparency = tokens.Alpha.dim,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 30,
	}, {
		Content = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
		}, {
			List = Atoms.column(layout, 24),
			Header = e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				LayoutOrder = 1,
			}, {
				List = Atoms.column(layout, 4),
				Title = e(Atoms.Text, { text = Strings.t("arena.voteTitle"), size = tokens.Text.h1, order = 1 }),
				Timer = e(Atoms.Text, { text = timer, size = tokens.Text.h2, color = tokens.Colors.goldHi, order = 2 }),
			}),
			Cards = e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				LayoutOrder = 2,
			}, cards),
		}),
	})
end

return MapVoteScreen
