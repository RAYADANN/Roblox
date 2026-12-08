--!strict
-- Итоги матча (RA §6): золотые лучи за заголовком, VICTORY (или место «#3»), подпись «#1 · Free for all»,
-- статистика Eliminations / Best Streak / Deaths (числа докручиваются), внизу «Map vote in N».
-- Карточки наград (монеты, XP, квесты) и PLAY AGAIN / LOBBY — мета, не в v1 (GDD §14.9).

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

local function StatCard(props: {
	icon: string,
	label: string,
	value: number,
	clock: any,
	startAt: number,
	order: number,
}): React.Node
	local layout = useLayout()
	local startAt = props.startAt
	local alpha = props.clock:map(function(t: number)
		return 1 - Motion.outCubic((t - startAt) / 0.2)
	end)
	local scale = props.clock:map(function(t: number)
		local age = t - startAt
		return if age < 0 then 0.85 else Motion.popScale(age, 0.85, 0.28)
	end)
	local count = props.clock:map(function(t: number)
		local k = Motion.outCubic((t - startAt - 0.1) / 0.6)
		return tostring(math.floor(props.value * k + 0.5))
	end)
	return e("Frame", {
		BackgroundColor3 = tokens.Colors.plate,
		BackgroundTransparency = alpha:map(function(a: number)
			return tokens.Alpha.plate + (1 - tokens.Alpha.plate) * a
		end),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(layout.px(184), layout.px(132)),
		LayoutOrder = props.order,
	}, {
		Scale = e("UIScale", { Scale = scale }),
		Corner = Atoms.corner(layout, 12),
		Pad = Atoms.padding(layout, 12),
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, layout.px(4)),
		}),
		Icon = e(Atoms.Icon, { icon = props.icon, size = 32, transparency = alpha, order = 1 }),
		Value = e(Atoms.Text, { text = count, size = tokens.Text.h1, transparency = alpha, order = 2 }),
		Label = e(Atoms.Text, {
			text = props.label,
			size = tokens.Text.body,
			font = tokens.Font.body,
			color = tokens.Colors.textDim,
			stroke = 0,
			transparency = alpha,
			order = 3,
		}),
	})
end

export type Props = {
	results: ArenaTypes.Results,
	mode: string,
	endsAt: number, -- конец фазы итогов (серверное время)
	clock: any,
}

local function ResultsScreen(props: Props): React.Node
	local layout = useLayout()
	local r = props.results
	local me: ArenaTypes.ResultEntry? = nil
	for _, entry in r.entries do
		if entry.key == r.youKey then
			me = entry
		end
	end
	local place = if me then me.place else 0
	local victory = place == 1 or (r.winnerKey ~= nil and r.winnerKey == r.youKey)
	local t0 = r.at
	local offset = Motion.serverNow() - os.clock()

	local titleScale = props.clock:map(function(t: number)
		return Motion.popScale(t - t0, 1.6, 0.35)
	end)
	local titleAlpha = props.clock:map(function(t: number)
		return 1 - Motion.outCubic((t - t0) / 0.2)
	end)
	local rays = props.clock:map(function(t: number)
		return (t - t0) * 12 % 360
	end)
	local footer = props.clock:map(function(t: number)
		local left = math.max(0, math.ceil(props.endsAt - (t + offset)))
		return `{Strings.t("arena.mapVoteIn")} {left}`
	end)

	local title = if victory then Strings.t("arena.victory") else `#{place}`
	local subtitle = `#{place} · {props.mode}`

	return e("Frame", {
		BackgroundColor3 = tokens.Colors.dim,
		BackgroundTransparency = tokens.Alpha.dim,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 30,
	}, {
		Rays = e("ImageLabel", {
			Name = "Icon_ResultsRays",
			Image = (UiConfig.Icons :: any).ResultsRays,
			ImageColor3 = tokens.Colors.gold,
			ImageTransparency = 0.3,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(layout.px(640), layout.px(640)),
			Position = UDim2.fromScale(0.5, 0.3),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = rays,
		}),
		Content = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			Position = UDim2.fromScale(0.5, 0.48),
			AnchorPoint = Vector2.new(0.5, 0.5),
		}, {
			List = Atoms.column(layout, 16),
			Title = e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				LayoutOrder = 1,
			}, {
				Scale = e("UIScale", { Scale = titleScale }),
				List = Atoms.column(layout, 0),
				Word = e(Atoms.Text, {
					text = title,
					size = tokens.Text.hero,
					stroke = tokens.Size.strokeHero,
					color = tokens.Colors.white,
					gradient = if victory
						then ColorSequence.new(tokens.Colors.goldHi, tokens.Colors.gold)
						else nil,
					transparency = titleAlpha,
					order = 1,
				}),
				Sub = e(Atoms.Text, {
					text = subtitle,
					size = tokens.Text.h3,
					transparency = titleAlpha,
					order = 2,
				}),
			}),
			Stats = e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				LayoutOrder = 2,
			}, {
				List = Atoms.row(layout, 16),
				Elims = e(StatCard, {
					icon = "StatEliminations",
					label = Strings.t("arena.eliminations"),
					value = if me then me.kills else 0,
					clock = props.clock,
					startAt = t0 + 0.3,
					order = 1,
				}),
				Streak = e(StatCard, {
					icon = "StatStreak",
					label = Strings.t("arena.bestStreak"),
					value = if me then me.bestStreak else 0,
					clock = props.clock,
					startAt = t0 + 0.36,
					order = 2,
				}),
				Deaths = e(StatCard, {
					icon = "StatDeaths",
					label = Strings.t("arena.deaths"),
					value = if me then me.deaths else 0,
					clock = props.clock,
					startAt = t0 + 0.42,
					order = 3,
				}),
			}),
		}),
		Footer = e(Atoms.Text, {
			text = footer,
			size = tokens.Text.h3,
			color = tokens.Colors.textDim,
			position = UDim2.new(0.5, 0, 1, -layout.px(32)),
			anchor = Vector2.new(0.5, 1),
		}),
	})
end

return ResultsScreen
