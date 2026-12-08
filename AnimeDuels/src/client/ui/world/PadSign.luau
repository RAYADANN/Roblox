--!strict
-- Табличка над площадкой дуэли: режим крупно («1v1») + «1/2 WAITING».
-- Пустая — тёмная; кто-то ждёт — зелёная (зовёт присоединиться). Чистое отображение.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)
local Ui = require(script.Parent.Parent.kit.Ui)

local e = React.createElement

export type Props = { mode: string, waiting: number, capacity: number }

local function PadSign(p: Props): React.Node
	local active = p.waiting > 0
	local style = theme.Button.green
	return e("Frame", {
		Name = "PadSign",
		BackgroundColor3 = if active then style.fill else theme.Colors.hudBg,
		BackgroundTransparency = if active then 0 else 0.35,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, {
		Corner = Ui.corner(UDim.new(0, 12)),
		Sheen = if active then Ui.sheen(0.2) else nil,
		Edge = Ui.stroke(if active then style.dark else theme.Colors.white, if active then 3 else 2, if active then 0 else 0.7),
		Mode = Ui.text({
			text = p.mode,
			size = 40,
			stroke = theme.Stroke.textBig,
			boxSize = UDim2.new(1, 0, 0, 44),
			position = UDim2.fromOffset(0, 6),
		}),
		Waiting = Ui.text({
			text = string.format("%d/%d WAITING", p.waiting, p.capacity),
			size = theme.TextSize.small,
			face = theme.Face.heavy,
			color = if active then theme.Colors.white else theme.Colors.textSub,
			stroke = if active then 1.5 else 0,
			boxSize = UDim2.new(1, 0, 0, 20),
			position = UDim2.fromOffset(0, 50),
		}),
	})
end

return PadSign
