--!strict
-- Предложение бота через 20 с ожидания на 1v1 (GDD §3.3): честно помечено BOT, награда 30%.
-- Главное действие — зелёная FIGHT BOT; вторичное — KEEP WAITING (закрыть и ждать дальше).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)
local Ui = require(script.Parent.Parent.kit.Ui)
local Window = require(script.Parent.Parent.kit.Window)
local GameButton = require(script.Parent.Parent.kit.GameButton)

local e = React.createElement

export type Props = { onAccept: () -> (), onDecline: () -> () }

local function BotOffer(p: Props): React.Node
	return e(Window, {
		title = "No opponent yet",
		accent = "orange",
		width = 500,
		height = 270,
		onClose = p.onDecline,
		dim = false,
	}, {
		Text = Ui.text({
			text = "Fight a BOT while you wait?",
			size = theme.TextSize.body,
			stroke = 0,
			boxSize = UDim2.new(1, 0, 0, 28),
			position = UDim2.fromOffset(0, 8),
		}),
		Sub = Ui.text({
			text = "Bot matches give 30% gems and don't count for rank.",
			size = theme.TextSize.small,
			face = theme.Face.bold,
			color = theme.Colors.textSub,
			boxSize = UDim2.new(1, 0, 0, 22),
			position = UDim2.fromOffset(0, 40),
		}),
		Buttons = e("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -4),
			Size = UDim2.new(1, 0, 0, 64),
		}, {
			List = Ui.list("x", theme.Space.md),
			Wait = e(GameButton, { text = "KEEP WAITING", color = "grey", width = 196, height = 60, textSize = theme.TextSize.body, order = 1, onClick = p.onDecline }),
			Fight = e(GameButton, { text = "FIGHT BOT", color = "green", width = 196, height = 60, order = 2, onClick = p.onAccept }),
		}),
	})
end

return BotOffer
