--!strict
-- Итоги матча: полоса VICTORY / DEFEAT, счёт, MVP, награды (гемы, XP, уровень) с докруткой,
-- главная кнопка PLAY AGAIN (тот же формат, мягкая пульсация) и LOBBY. Авто-возврат — таймер.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)
local Ui = require(script.Parent.Parent.kit.Ui)
local Icon = require(script.Parent.Parent.kit.Icon)
local GameButton = require(script.Parent.Parent.kit.GameButton)
local usePop = require(script.Parent.Parent.kit.usePop)
local useNow = require(script.Parent.Parent.kit.useNow)
local Types = require(script.Parent.Parent.types)

local e = React.createElement

export type Props = {
	match: Types.MatchView,
	reward: Types.Reward?,
	mvpName: string?,
	level: number,
	onPlayAgain: () -> (),
	onLobby: () -> (),
}

-- число докручивается за ~0.8 с
local function useCountUp(target: number): number
	local v, setV = React.useState(0)
	React.useEffect(function()
		local alive = true
		task.spawn(function()
			local t0 = os.clock()
			while alive do
				local k = math.clamp((os.clock() - t0) / 0.8, 0, 1)
				setV(math.floor(target * (1 - (1 - k) ^ 3) + 0.5))
				if k >= 1 then
					break
				end
				task.wait(1 / 30)
			end
		end)
		return function()
			alive = false
		end
	end, { target })
	return v
end

local function rewardRow(icon: string, text: string, color: Color3, order: number): React.Node
	return e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(300, 34), LayoutOrder = order }, {
		List = Ui.list("x", 8),
		I = e(Icon, { name = icon, size = 30, order = 1 }),
		T = Ui.text({ text = text, size = theme.TextSize.large, color = color, stroke = theme.Stroke.text, autoX = true, order = 2 }),
	})
end

local function ResultsWindow(p: Props): React.Node
	local m = p.match
	local won = m.result == "Win"
	local pop = usePop(m.result, 0.6, 0.35)
	local now = useNow(0.5)
	local gems = useCountUp(if p.reward then p.reward.gems else 0)
	local xp = useCountUp(if p.reward then p.reward.xp else 0)
	local mineA = m.team ~= "B"
	local ally = if mineA then m.scoreA else m.scoreB
	local enemy = if mineA then m.scoreB else m.scoreA
	local style = theme.Button[if won then "green" else "red"]

	local rows: { [string]: React.Node } = { List = Ui.list("y", 6) }
	if p.reward then
		rows.Gems = rewardRow("gem", "+" .. Ui.fmtInt(gems) .. " GEMS", theme.Colors.white, 1)
		rows.Xp = rewardRow("level", "+" .. Ui.fmtInt(xp) .. " XP", theme.Colors.white, 2)
		if p.reward.levelUp > 0 then
			rows.Lv = rewardRow("level", "LEVEL UP!  LV " .. p.level, theme.Colors.yellow, 3)
		end
		if p.reward.vsBot then
			rows.Bot = Ui.text({
				text = "Bot match: 30% rewards",
				size = theme.TextSize.small,
				face = theme.Face.bold,
				color = theme.Colors.textSub,
				boxSize = UDim2.fromOffset(300, 20),
				order = 4,
			})
		end
	else
		rows.Wait = Ui.text({ text = "Counting rewards...", size = theme.TextSize.body, color = theme.Colors.textSub, boxSize = UDim2.fromOffset(300, 30) })
	end

	return e("Frame", { Name = "Results", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 40 }, {
		Dim = e("Frame", {
			BackgroundColor3 = theme.Colors.dim,
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
		}),
		Center = e("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(640, 520),
		}, {
			Pop = e("UIScale", { ref = pop }),
			Strip = e("Frame", {
				BackgroundColor3 = style.fill,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0),
				Size = UDim2.fromOffset(520, 84),
			}, {
				Corner = Ui.corner(theme.Radius.win),
				Sheen = Ui.sheen(0.25),
				Edge = Ui.stroke(style.dark, 4),
				T = Ui.text({ text = if won then "VICTORY" else "DEFEAT", size = theme.TextSize.hero + 8, stroke = 4 }),
			}),
			Score = Ui.text({
				text = string.format(
					'<font color="#%s">%d</font>  –  <font color="#%s">%d</font>',
					theme.Colors.ally:ToHex(),
					ally,
					theme.Colors.enemy:ToHex(),
					enemy
				),
				rich = true,
				size = theme.TextSize.title,
				stroke = theme.Stroke.textBig,
				boxSize = UDim2.new(1, 0, 0, 40),
				position = UDim2.fromOffset(0, 96),
			}),
			Mvp = if p.mvpName
				then e("Frame", {
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(0, 144),
					Size = UDim2.new(1, 0, 0, 34),
				}, {
					List = Ui.list("x", 8),
					I = e(Icon, { name = "mvp", size = 30, order = 1 }),
					L = Ui.text({ text = "MVP", size = theme.TextSize.large, color = theme.Colors.yellow, stroke = theme.Stroke.text, autoX = true, order = 2 }),
					N = Ui.text({ text = p.mvpName, size = theme.TextSize.large, stroke = theme.Stroke.text, autoX = true, order = 3 }),
				})
				else nil,
			Rewards = Ui.hudPanel({
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 190),
				Size = UDim2.fromOffset(360, 170),
			}, {
				Pad = Ui.pad(theme.Space.md),
				Rows = e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, rows),
			}),
			Buttons = e("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 380),
				Size = UDim2.new(1, 0, 0, 72),
			}, {
				List = Ui.list("x", theme.Space.md),
				Lobby = e(GameButton, { text = "LOBBY", color = "grey", width = 180, height = 66, order = 1, onClick = p.onLobby }),
				Again = e(GameButton, { text = "PLAY AGAIN", color = "green", width = 260, height = 66, textSize = theme.TextSize.title, order = 2, onClick = p.onPlayAgain }),
			}),
			Auto = Ui.text({
				text = "Back to lobby in " .. math.max(0, math.ceil(m.endsAt - now)),
				size = theme.TextSize.small,
				face = theme.Face.bold,
				color = theme.Colors.textSub,
				stroke = 1.5,
				boxSize = UDim2.new(1, 0, 0, 20),
				position = UDim2.fromOffset(0, 462),
			}),
		}),
	})
end

return ResultsWindow
