--!strict
-- Баннер убийства внизу по центру (RA §2, §5): бейдж DOUBLE/TRIPLE/QUAD KILL (оранжево-красная пилюля),
-- «///» по бокам + огромное ELIMINATED (белое, тёмная обводка, жёлтая подсветка), ник жертвы с черепом;
-- ниже копятся строки «Eliminated <ник> +10» с монетой.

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

local function multiName(n: number): string?
	if n < 2 then
		return nil
	end
	local names = UiConfig.MultiKillNames :: { [number]: string }
	local best: string? = nil
	for i = 2, n do
		best = names[i] or best
	end
	return best
end

local function Badge(props: { text: string, alpha: any, order: number }): React.Node
	local layout = useLayout()
	return e("Frame", {
		BackgroundColor3 = tokens.Colors.white,
		BackgroundTransparency = props.alpha,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(0, layout.px(32)),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = props.order,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Gradient = e("UIGradient", {
			Color = ColorSequence.new(tokens.Colors.orange, tokens.Colors.red),
		}),
		Pad = Atoms.padding(layout, 16, 0),
		List = Atoms.row(layout, 0, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
		Label = e(Atoms.Text, {
			text = props.text,
			size = tokens.Text.h3,
			stroke = 1.5,
			transparency = props.alpha,
		}),
	})
end

local function Banner(props: { banner: ArenaTypes.Banner, clock: any }): React.Node
	local layout = useLayout()
	local b = props.banner
	local alpha = props.clock:map(function(t: number)
		return Motion.lifeAlpha(t - b.at, UiConfig.BannerTime, 0.08, 0.3)
	end)
	local scale = props.clock:map(function(t: number)
		return Motion.popScale(t - b.at, 1.35, 0.2)
	end)
	local multi = multiName(b.multi)

	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		LayoutOrder = 1,
	}, {
		Scale = e("UIScale", { Scale = scale }),
		List = Atoms.column(layout, 2),
		Multi = if multi then e(Badge, { text = multi, alpha = alpha, order = 1 }) else nil,
		Title = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			LayoutOrder = 2,
		}, {
			List = Atoms.row(layout, 12),
			SlashL = e(Atoms.Icon, {
				icon = "EliminatedSlashes",
				sizeXY = Vector2.new(56, 40),
				size = 0,
				color = tokens.Colors.gold,
				transparency = alpha,
				order = 1,
			}),
			Word = e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				LayoutOrder = 2,
			}, {
				-- подсветка тянется от размера слова (scale не влияет на AutomaticSize)
				Glow = e("ImageLabel", {
					Name = "Icon_EliminatedGlow",
					Image = (UiConfig.Icons :: any).EliminatedGlow,
					ImageColor3 = tokens.Colors.gold,
					ImageTransparency = alpha,
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1.3, 1.7),
					Position = UDim2.fromScale(0.5, 0.5),
					AnchorPoint = Vector2.new(0.5, 0.5),
				}),
				Text = e(Atoms.Text, {
					text = Strings.t("arena.eliminated"),
					size = tokens.Text.hero,
					stroke = tokens.Size.strokeHero,
					transparency = alpha,
					z = 2,
				}),
			}),
			SlashR = e(Atoms.Icon, {
				icon = "EliminatedSlashes",
				sizeXY = Vector2.new(56, 40),
				size = 0,
				rotation = 180,
				color = tokens.Colors.gold,
				transparency = alpha,
				order = 3,
			}),
		}),
		Victim = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			LayoutOrder = 3,
		}, {
			List = Atoms.row(layout, 6),
			Skull = e(Atoms.Icon, { icon = "Skull", size = 22, color = tokens.Colors.red, transparency = alpha, order = 1 }),
			Name = e(Atoms.Text, {
				text = b.victimName,
				size = tokens.Text.h3,
				transparency = alpha,
				order = 2,
			}),
		}),
	})
end

local function KillLine(props: { line: ArenaTypes.KillLine, clock: any }): React.Node
	local layout = useLayout()
	local l = props.line
	local alpha = props.clock:map(function(t: number)
		return Motion.lifeAlpha(t - l.at, UiConfig.KillLineTime, 0.12, 0.4)
	end)
	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		LayoutOrder = 10 + (100000 - l.id),
	}, {
		List = Atoms.row(layout, 6),
		Word = e(Atoms.Text, {
			text = Strings.t("arena.eliminatedLine"),
			size = tokens.Text.body,
			stroke = 1.5,
			transparency = alpha,
			order = 1,
		}),
		Name = e(Atoms.Text, {
			text = l.victimName,
			size = tokens.Text.body,
			color = tokens.Colors.red,
			stroke = 1.5,
			transparency = alpha,
			order = 2,
		}),
		Value = e(Atoms.Text, {
			text = `+{l.value}`,
			size = tokens.Text.body,
			color = tokens.Colors.goldHi,
			stroke = 1.5,
			transparency = alpha,
			order = 3,
		}),
		Coin = e(Atoms.Icon, { icon = "Coin", size = 18, transparency = alpha, order = 4 }),
	})
end

export type Props = {
	banner: ArenaTypes.Banner?,
	killLines: { ArenaTypes.KillLine },
	clock: any,
	position: UDim2,
}

local function KillBanner(props: Props): React.Node
	local layout = useLayout()
	local children: { [string]: any } = {
		List = Atoms.column(layout, 6),
	}
	local banner = props.banner
	if banner then
		children["b" .. banner.id] = e(Banner, { banner = banner, clock = props.clock })
	end
	for _, l in props.killLines do
		children["l" .. l.id] = e(KillLine, { line = l, clock = props.clock })
	end
	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Position = props.position,
		AnchorPoint = Vector2.new(0.5, 0),
	}, children)
end

return KillBanner
