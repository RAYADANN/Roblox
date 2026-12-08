--!strict
-- Экран смерти (RA §5): красно-фиолетовая виньетка, лента ELIMINATED с черепом, карточка убийцы
-- (аватар, ник, нож, редкость), снизу LOBBY (скрыта до лобби) и RESPAWN с отсчётом и подсказкой «Space».

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaButton = require(script.Parent.Parent.components.ArenaButton)
local ArenaTypes = require(script.Parent.Parent.ArenaTypes)
local Atoms = require(script.Parent.Parent.components.Atoms)
local Motion = require(script.Parent.Parent.Motion)
local Strings = require(script.Parent.Parent.Strings)
local UiConfig = require(script.Parent.Parent.UiConfig)
local tokens = require(script.Parent.Parent.tokens)
local useLayout = require(script.Parent.Parent.Parent.hooks.useLayout)

local e = React.createElement

local function edge(rotation: number, size: UDim2, position: UDim2, anchor: Vector2, alpha: any): React.Node
	return e("Frame", {
		BackgroundColor3 = tokens.Colors.vignette,
		BackgroundTransparency = alpha:map(function(a: number)
			return a
		end),
		BorderSizePixel = 0,
		Size = size,
		Position = position,
		AnchorPoint = anchor,
	}, {
		Gradient = e("UIGradient", {
			Rotation = rotation,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.15),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
end

local function Vignette(props: { alpha: any }): React.Node
	if Atoms.hasIcon("Vignette") then
		return e("ImageLabel", {
			Name = "Icon_Vignette",
			Image = (UiConfig.Icons :: any).Vignette,
			ImageColor3 = tokens.Colors.vignette,
			ImageTransparency = props.alpha,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
		})
	end
	-- Без картинки: затемнение краёв градиентами (свет, не фигуры)
	local a = props.alpha
	return e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, {
		Tint = e("Frame", {
			BackgroundColor3 = tokens.Colors.vignette,
			BackgroundTransparency = a:map(function(v: number)
				return 0.82 + 0.18 * v
			end),
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
		}),
		Top = edge(90, UDim2.fromScale(1, 0.35), UDim2.fromScale(0, 0), Vector2.zero, a),
		Bottom = edge(-90, UDim2.fromScale(1, 0.35), UDim2.fromScale(0, 1), Vector2.new(0, 1), a),
		Left = edge(0, UDim2.fromScale(0.3, 1), UDim2.fromScale(0, 0), Vector2.zero, a),
		Right = edge(180, UDim2.fromScale(0.3, 1), UDim2.fromScale(1, 0), Vector2.new(1, 0), a),
	})
end

local function KillerCard(props: { death: ArenaTypes.Death, order: number }): React.Node
	local layout = useLayout()
	local d = props.death
	local name = d.killerName or ""
	return e("Frame", {
		BackgroundColor3 = tokens.Colors.plate,
		BackgroundTransparency = tokens.Alpha.plate,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(layout.px(440), layout.px(96)),
		LayoutOrder = props.order,
	}, {
		Corner = Atoms.corner(layout, 12),
		Pad = Atoms.padding(layout, 12),
		Avatar = e("ImageLabel", {
			Image = Atoms.avatarImage(d.killerUserId),
			BackgroundColor3 = tokens.Colors.plateDeep,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(layout.px(72), layout.px(72)),
		}, {
			Corner = Atoms.corner(layout),
			Initial = if d.killerUserId <= 0
				then e(Atoms.Text, {
					text = string.upper(string.sub(name, 1, 1)),
					size = tokens.Text.h1,
					position = UDim2.fromScale(0.5, 0.5),
					anchor = Vector2.new(0.5, 0.5),
				})
				else nil,
		}),
		Info = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -layout.px(72 + 12 + 72), 1, 0),
			Position = UDim2.fromOffset(layout.px(72 + 12), 0),
		}, {
			List = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, layout.px(4)),
			}),
			Name = e(Atoms.Text, { text = name, size = tokens.Text.h2, order = 1 }),
			Weapon = e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				LayoutOrder = 2,
			}, {
				List = Atoms.row(layout, 8),
				Knife = e(Atoms.Text, {
					text = UiConfig.KnifeName,
					size = tokens.Text.body,
					font = tokens.Font.body,
					color = tokens.Colors.textDim,
					stroke = 0,
					order = 1,
				}),
				Rarity = e("Frame", {
					BackgroundColor3 = tokens.Colors.rarityCommon,
					BorderSizePixel = 0,
					Size = UDim2.fromOffset(0, layout.px(20)),
					AutomaticSize = Enum.AutomaticSize.X,
					LayoutOrder = 2,
				}, {
					Corner = Atoms.corner(layout, 4),
					Pad = Atoms.padding(layout, 6, 0),
					List = Atoms.row(layout, 0, Enum.VerticalAlignment.Center),
					Label = e(Atoms.Text, {
						text = UiConfig.KnifeRarity,
						size = tokens.Text.small,
						font = tokens.Font.body,
						stroke = 0,
					}),
				}),
			}),
		}),
		Knife = e(Atoms.Icon, {
			icon = "KnifeFeed",
			size = 64,
			position = UDim2.new(1, 0, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
		}),
	})
end

export type Props = {
	death: ArenaTypes.Death,
	clock: any,
	isTouch: boolean,
	onRespawn: () -> (),
	onLobby: (() -> ())?, -- выход из матча в лобби (ArenaBridge actions.toLobby → LobbyClient → Zap LobbyRequest)
}

local function DeathScreen(props: Props): React.Node
	local layout = useLayout()
	local d = props.death
	local offset = Motion.serverNow() - os.clock()
	local appear = props.clock:map(function(t: number)
		return 1 - Motion.outCubic((t - d.at) / 0.35)
	end)
	local ribbonScale = props.clock:map(function(t: number)
		return Motion.popScale(t - d.at, 1.25, 0.25)
	end)
	local readyAt = d.readyAt
	local remaining = props.clock:map(function(t: number)
		if not readyAt then
			return math.huge
		end
		return readyAt - (t + offset)
	end)
	local subText = remaining:map(function(r: number)
		if r == math.huge then
			return ""
		end
		return if r > 0 then string.format("%.1f", r) else ""
	end)
	local dimmed = remaining:map(function(r: number)
		return r > 0
	end)

	local function respawn()
		if readyAt and Motion.serverNow() >= readyAt then
			props.onRespawn()
		end
	end

	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 20,
	}, {
		Vignette = e(Vignette, { alpha = appear }),
		Ribbon = e("Frame", {
			BackgroundColor3 = tokens.Colors.red,
			BackgroundTransparency = appear:map(function(a: number)
				return 0.12 + 0.88 * a
			end),
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, layout.px(76)),
			Position = UDim2.fromScale(0.5, 0.36),
			AnchorPoint = Vector2.new(0.5, 0.5),
		}, {
			Gradient = e("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.25, 0),
					NumberSequenceKeypoint.new(0.75, 0),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
			Content = e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
			}, {
				Scale = e("UIScale", { Scale = ribbonScale }),
				List = Atoms.row(layout, 12),
				Skull = e(Atoms.Icon, { icon = "Skull", size = 44, transparency = appear, order = 1 }),
				Word = e(Atoms.Text, {
					text = Strings.t("arena.eliminated"),
					size = tokens.Text.hero,
					stroke = tokens.Size.strokeHero,
					transparency = appear,
					order = 2,
				}),
			}),
		}),
		Bottom = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			Position = UDim2.new(0.5, 0, 1, -layout.px(32)),
			AnchorPoint = Vector2.new(0.5, 1),
		}, {
			List = Atoms.column(layout, 16),
			Card = if d.killerName then e(KillerCard, { death = d, order = 1 }) else nil,
			Buttons = e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				LayoutOrder = 2,
			}, {
				List = Atoms.row(layout, 16),
				Lobby = if UiConfig.ShowLobbyButton
					then e(ArenaButton, {
						label = Strings.t("arena.lobby"),
						variant = "grey",
						order = 1,
						onPress = function()
							if props.onLobby then
								props.onLobby()
							end
						end,
					})
					else nil,
				Respawn = e(ArenaButton, {
					label = Strings.t("arena.respawn"),
					sub = subText,
					variant = "green",
					dimmed = dimmed,
					modal = true,
					order = 2,
					onPress = respawn,
				}),
				Space = if not props.isTouch
					then e(Atoms.KeyCap, { cap = Strings.t("arena.space"), order = 3 })
					else nil,
			}),
		}),
	})
end

return DeathScreen
