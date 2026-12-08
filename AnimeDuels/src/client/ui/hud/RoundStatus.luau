--!strict
-- Состояния раунда под счётом: отсчёт 3-2-1 → «FIGHT!» (крупно, выше прицела, коротко),
-- «ELIMINATED» — маленькая тёмная плашка, пока ждём следующий раунд.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)
local Ui = require(script.Parent.Parent.kit.Ui)
local usePop = require(script.Parent.Parent.kit.usePop)
local useNow = require(script.Parent.Parent.kit.useNow)
local Types = require(script.Parent.Parent.types)

local e = React.createElement

local function BigWord(p: { text: string, color: Color3? }): React.Node
	local pop = usePop(p.text, 1.5, 0.2)
	return e("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromOffset(400, 70),
	}, {
		Pop = e("UIScale", { ref = pop }),
		T = Ui.text({ text = p.text, size = theme.TextSize.hero, color = p.color, stroke = theme.Stroke.textBig }),
	})
end

local function RoundStatus(p: { match: Types.MatchView }): React.Node
	local m = p.match
	local now = useNow(0.1, m.state == "Countdown")
	local fightUntil, setFightUntil = React.useState(0)
	local prev = React.useRef(m.state)

	React.useEffect(function()
		if prev.current == "Countdown" and m.state == "Round" then
			setFightUntil(os.clock() + 0.8)
			task.delay(0.85, function()
				setFightUntil(0)
			end)
		end
		prev.current = m.state
	end, { m.state })

	if m.state == "Countdown" then
		local n = math.max(1, math.ceil(m.endsAt - now))
		return e(BigWord, { text = tostring(n) })
	elseif m.state == "Round" and fightUntil > os.clock() then
		return e(BigWord, { text = "FIGHT!", color = theme.Colors.yellow })
	elseif m.state == "Dead" then
		return Ui.hudPanel({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 96),
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 34),
		}, {
			Pad = Ui.pad(0, theme.Space.md),
			List = Ui.list("x", 8),
			T = Ui.text({ text = "ELIMINATED", size = theme.TextSize.small, color = theme.Colors.red, autoX = true, order = 1 }),
			S = Ui.text({
				text = "Wait for the next round",
				size = theme.TextSize.small,
				face = theme.Face.bold,
				color = theme.Colors.textSub,
				autoX = true,
				order = 2,
			}),
		})
	end
	return nil
end

return RoundStatus
