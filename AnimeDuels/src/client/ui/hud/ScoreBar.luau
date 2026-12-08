--!strict
-- Счёт сверху по центру (как MVSD/RIVALS): [наш счёт] [таймер + раунд] [их счёт],
-- под плашками — «N ALIVE». Своя команда всегда слева синим, соперник справа красным.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)
local Ui = require(script.Parent.Parent.kit.Ui)
local useNow = require(script.Parent.Parent.kit.useNow)
local Types = require(script.Parent.Parent.types)

local e = React.createElement

local PLATE_W, PLATE_H = 64, 48

local function plate(score: number, alive: number, color: Color3, order: number): React.Node
	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(PLATE_W, PLATE_H + 22),
		LayoutOrder = order,
	}, {
		Box = e("Frame", {
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(PLATE_W, PLATE_H),
		}, {
			Corner = Ui.corner(theme.Radius.hud),
			Sheen = Ui.sheen(0.25),
			Score = Ui.text({ text = tostring(score), size = theme.TextSize.title, stroke = theme.Stroke.text }),
		}),
		Alive = Ui.text({
			text = alive .. " ALIVE",
			size = theme.TextSize.tiny,
			color = theme.Colors.textSub,
			stroke = 1.5,
			boxSize = UDim2.new(1, 0, 0, 18),
			position = UDim2.fromOffset(0, PLATE_H + 3),
		}),
	})
end

export type Props = { match: Types.MatchView, top: number? }

local function ScoreBar(p: Props): React.Node
	local m = p.match
	local now = useNow(0.25, m.state == "Round" or m.state == "Countdown")
	local mineA = m.team ~= "B"
	local timeLeft = if m.state == "Round" then m.endsAt - now else 60
	local urgent = m.state == "Round" and timeLeft <= 10

	return e("Frame", {
		Name = "ScoreBar",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, p.top or 10),
		Size = UDim2.fromOffset(PLATE_W * 2 + 120 + 12, PLATE_H + 22),
	}, {
		List = Ui.list("x", 6, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top),
		Ally = plate(if mineA then m.scoreA else m.scoreB, if mineA then m.aliveA else m.aliveB, theme.Colors.ally, 1),
		Mid = Ui.hudPanel({ Size = UDim2.fromOffset(120, PLATE_H), LayoutOrder = 2 }, {
			Time = Ui.text({
				text = Ui.fmtTime(timeLeft),
				size = theme.TextSize.large,
				color = if urgent then theme.Colors.red else theme.Colors.text,
				boxSize = UDim2.new(1, 0, 0, 28),
				position = UDim2.fromOffset(0, 3),
			}),
			Round = Ui.text({
				text = "ROUND " .. math.max(1, m.round),
				size = theme.TextSize.tiny,
				color = theme.Colors.textSub,
				face = theme.Face.bold,
				boxSize = UDim2.new(1, 0, 0, 16),
				position = UDim2.fromOffset(0, 29),
			}),
		}),
		Enemy = plate(if mineA then m.scoreB else m.scoreA, if mineA then m.aliveB else m.aliveA, theme.Colors.enemy, 3),
	})
end

return ScoreBar
