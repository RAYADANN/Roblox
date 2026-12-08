--!strict
-- Лобби сверху по центру: уровень (LV + полоса XP) и гемы (иконка + число + зелёный «+»).
-- Верхний левый угол не трогаем — там кнопки Roblox.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)
local Ui = require(script.Parent.Parent.kit.Ui)
local Icon = require(script.Parent.Parent.kit.Icon)
local useHoverPress = require(script.Parent.Parent.hooks.useHoverPress)
local Types = require(script.Parent.Parent.types)

local e = React.createElement

local H = 44

local function PlusButton(p: { onClick: () -> () }): React.Node
	local scale, hp = useHoverPress({ hoverScale = 1.1, pressScale = 0.9 })
	return e("TextButton", {
		Name = "AddGems",
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = theme.Colors.green,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(H - 8, H - 8),
		LayoutOrder = 3,
		[React.Event.MouseEnter] = hp.onMouseEnter,
		[React.Event.MouseLeave] = hp.onMouseLeave,
		[React.Event.MouseButton1Down] = hp.onMouseDown,
		[React.Event.MouseButton1Up] = hp.onMouseUp,
		[React.Event.Activated] = p.onClick,
	}, {
		Scale = e("UIScale", { Scale = scale }),
		Corner = Ui.corner(UDim.new(0, 7)),
		Sheen = Ui.sheen(0.2),
		Edge = Ui.stroke(theme.Colors.greenDark, 2),
		T = Ui.text({ text = "+", size = theme.TextSize.large, stroke = theme.Stroke.text }),
	})
end

export type Props = { profile: Types.Profile, onAddGems: () -> (), top: number? }

local function TopBar(p: Props): React.Node
	local pr = p.profile
	local xpFrac = if pr.xpToNext > 0 then math.clamp(pr.xp / pr.xpToNext, 0, 1) else 0
	return e("Frame", {
		Name = "TopBar",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, p.top or 10),
		Size = UDim2.fromOffset(420, H),
	}, {
		List = Ui.list("x", 8),
		Level = Ui.hudPanel({ Size = UDim2.fromOffset(150, H), LayoutOrder = 1 }, {
			Icon = e(Icon, { name = "level", size = 28, anchor = Vector2.new(0, 0.5), position = UDim2.new(0, 8, 0.5, -3) }),
			Lv = Ui.text({
				text = "LV " .. pr.level,
				size = theme.TextSize.body,
				xAlign = Enum.TextXAlignment.Left,
				boxSize = UDim2.new(1, -46, 0, 22),
				position = UDim2.fromOffset(42, 4),
			}),
			Xp = Ui.text({
				text = Ui.fmtInt(pr.xp) .. "/" .. Ui.fmtInt(pr.xpToNext) .. " XP",
				size = theme.TextSize.tiny,
				face = theme.Face.bold,
				color = theme.Colors.textSub,
				xAlign = Enum.TextXAlignment.Right,
				boxSize = UDim2.new(1, -54, 0, 16),
				position = UDim2.fromOffset(42, 6),
			}),
			Bar = e("Frame", {
				BackgroundColor3 = theme.Colors.white,
				BackgroundTransparency = 0.8,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(42, 30),
				Size = UDim2.new(1, -52, 0, 6),
			}, {
				Corner = Ui.corner(theme.Radius.pill),
				Fill = e("Frame", {
					BackgroundColor3 = theme.Colors.green,
					BorderSizePixel = 0,
					Size = UDim2.fromScale(xpFrac, 1),
				}, { Corner = Ui.corner(theme.Radius.pill) }),
			}),
		}),
		Gems = Ui.hudPanel({
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, H),
			LayoutOrder = 2,
		}, {
			Pad = Ui.pad(0, 4),
			Inner = e("Frame", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, H) }, {
				List = Ui.list("x", 6),
				Icon = e(Icon, { name = "gem", size = 28, order = 1 }),
				Amount = Ui.text({ text = Ui.fmtInt(pr.gems), size = theme.TextSize.large, autoX = true, order = 2 }),
				Plus = e(PlusButton, { onClick = p.onAddGems }),
			}),
		}),
	})
end

return TopBar
