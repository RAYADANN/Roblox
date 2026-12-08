--!strict
-- Экран между раундами (3 с): плашка ROUND WON / ROUND LOST / DRAW, крупный счёт «3 – 2»
-- (наш — синим, их — красным) и кто кого убил в этом раунде. Мир виден, без затемнения.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)
local Content = require(script.Parent.Parent.content)
local Ui = require(script.Parent.Parent.kit.Ui)
local usePop = require(script.Parent.Parent.kit.usePop)
local Types = require(script.Parent.Parent.types)

local e = React.createElement

export type Props = { match: Types.MatchView, kills: { Types.FeedEntry } }

local function RoundEnd(p: Props): React.Node
	local m = p.match
	local pop = usePop(m.round, 0.7, 0.28)
	local mine = m.team or "A"
	local won = m.result == mine
	local draw = m.result == "Draw" or m.result == nil
	local word = if draw then "DRAW" elseif won then "ROUND WON" else "ROUND LOST"
	local color = if draw then "grey" elseif won then "green" else "red"
	local style = theme.Button[color]
	local mineA = mine ~= "B"
	local ally = if mineA then m.scoreA else m.scoreB
	local enemy = if mineA then m.scoreB else m.scoreA

	local rows: { [string]: React.Node } = {
		List = Ui.list("y", 4, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top),
	}
	for i, k in p.kills do
		if i > 6 then
			break
		end
		rows["K" .. i] = Ui.text({
			text = string.format(
				'<font color="#%s">%s</font>  <font color="#C8CCD6">%s</font>  <font color="#%s">%s</font>',
				(if k.killerAlly then theme.Colors.ally else theme.Colors.enemy):ToHex(),
				k.killer or "World",
				Content.KillCause[k.cause] or k.cause,
				(if k.victimAlly then theme.Colors.ally else theme.Colors.enemy):ToHex(),
				k.victim
			),
			rich = true,
			size = theme.TextSize.small,
			stroke = 1.5,
			boxSize = UDim2.new(1, 0, 0, 22),
			order = i,
		})
	end

	return e("Frame", {
		Name = "RoundEnd",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.2),
		Size = UDim2.fromOffset(460, 320),
	}, {
		Pop = e("UIScale", { ref = pop }),
		Plate = e("Frame", {
			BackgroundColor3 = style.fill,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(240, 46),
		}, {
			Corner = Ui.corner(theme.Radius.btn),
			Sheen = Ui.sheen(0.2),
			Edge = Ui.stroke(style.dark, 3),
			T = Ui.text({ text = word, size = theme.TextSize.large, stroke = theme.Stroke.text }),
		}),
		Score = Ui.hudPanel({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 58),
			Size = UDim2.fromOffset(240, 84),
		}, {
			T = Ui.text({
				text = string.format(
					'<font color="#%s">%d</font>  –  <font color="#%s">%d</font>',
					theme.Colors.ally:ToHex(),
					ally,
					theme.Colors.enemy:ToHex(),
					enemy
				),
				rich = true,
				size = theme.TextSize.hero,
			}),
		}),
		FirstTo = Ui.text({
			text = "FIRST TO 5",
			size = theme.TextSize.tiny,
			face = theme.Face.bold,
			color = theme.Colors.textSub,
			stroke = 1.5,
			boxSize = UDim2.new(1, 0, 0, 18),
			position = UDim2.fromOffset(0, 148),
		}),
		Kills = e("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 176),
			Size = UDim2.new(1, 0, 0, 140),
		}, rows),
	})
end

return RoundEnd
