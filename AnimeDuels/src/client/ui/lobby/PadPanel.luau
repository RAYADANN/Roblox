--!strict
-- Подсказка/статус площадки снизу по центру (над слотами оружия):
-- Lobby — «STEP ON A DUEL PAD»; Queued — «WAITING FOR OPPONENT» + время до бота + LEAVE;
-- Countdown — «MATCH STARTS IN 3».

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)
local Ui = require(script.Parent.Parent.kit.Ui)
local GameButton = require(script.Parent.Parent.kit.GameButton)
local useNow = require(script.Parent.Parent.kit.useNow)
local Types = require(script.Parent.Parent.types)

local e = React.createElement

export type Props = { match: Types.MatchView, onLeave: () -> () }

local function PadPanel(p: Props): React.Node
	local m = p.match
	local now = useNow(0.25, m.state == "Queued" or m.state == "Countdown")
	local pos = UDim2.new(0.5, 0, 1, -128)

	if m.state == "Lobby" then
		return Ui.text({
			text = "STEP ON A DUEL PAD TO FIGHT",
			size = theme.TextSize.body,
			stroke = theme.Stroke.text,
			boxSize = UDim2.fromOffset(520, 28),
			anchor = Vector2.new(0.5, 1),
			position = pos,
		})
	elseif m.state == "Queued" then
		local sub = if m.endsAt > 0 and m.result ~= "BotOffer"
			then "Bot available in " .. Ui.fmtTime(m.endsAt - now)
			else "Mode " .. (m.mode or "1v1")
		return Ui.hudPanel({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = pos,
			Size = UDim2.fromOffset(440, 64),
		}, {
			Title = Ui.text({
				text = "WAITING FOR OPPONENT...",
				size = theme.TextSize.body,
				xAlign = Enum.TextXAlignment.Left,
				boxSize = UDim2.new(1, -140, 0, 26),
				position = UDim2.fromOffset(16, 8),
			}),
			Sub = Ui.text({
				text = sub,
				size = theme.TextSize.small,
				face = theme.Face.bold,
				color = theme.Colors.textSub,
				xAlign = Enum.TextXAlignment.Left,
				boxSize = UDim2.new(1, -140, 0, 20),
				position = UDim2.fromOffset(16, 34),
			}),
			Leave = e(GameButton, {
				text = "LEAVE",
				color = "red",
				width = 108,
				height = 44,
				textSize = theme.TextSize.body,
				anchor = Vector2.new(1, 0.5),
				position = UDim2.new(1, -10, 0.5, 0),
				onClick = p.onLeave,
			}),
		})
	elseif m.state == "Countdown" then
		local n = math.max(1, math.ceil(m.endsAt - now))
		return Ui.hudPanel({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = pos,
			Size = UDim2.fromOffset(360, 56),
		}, {
			T = Ui.text({
				text = string.format('MATCH STARTS IN <font color="#%s">%d</font>', theme.Colors.yellow:ToHex(), n),
				rich = true,
				size = theme.TextSize.large,
			}),
		})
	end
	return nil
end

return PadPanel
