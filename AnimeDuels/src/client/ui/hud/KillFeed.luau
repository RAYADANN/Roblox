--!strict
-- Kill-feed справа сверху: «Убийца [ПРИЧИНА] Жертва». Союзники — синим, враги — красным,
-- строки с моим участием — с белой рамкой. Иконка причины — kill_<cause> (пока текст-тег).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)
local Icons = require(script.Parent.Parent.icons)
local Content = require(script.Parent.Parent.content)
local Ui = require(script.Parent.Parent.kit.Ui)
local Icon = require(script.Parent.Parent.kit.Icon)
local usePop = require(script.Parent.Parent.kit.usePop)
local Types = require(script.Parent.Parent.types)

local e = React.createElement

local function nameColor(ally: boolean): Color3
	return if ally then theme.Colors.ally else theme.Colors.enemy
end

local function Row(p: { entry: Types.FeedEntry, order: number }): React.Node
	local en = p.entry
	local pop = usePop(en.id, 0.7, 0.18)
	local iconId = Icons["kill_" .. en.cause]
	local cause: React.Node = if iconId and iconId ~= ""
		then e(Icon, { name = "kill_" .. en.cause, size = 22, order = 2 })
		else e("Frame", {
			BackgroundColor3 = theme.Colors.white,
			BackgroundTransparency = 0.85,
			BorderSizePixel = 0,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 20),
			LayoutOrder = 2,
		}, {
			Corner = Ui.corner(UDim.new(0, 4)),
			Pad = Ui.pad(0, 6),
			List = Ui.list("x", 0),
			T = Ui.text({
				text = Content.KillCause[en.cause] or en.cause,
				size = theme.TextSize.tiny,
				face = theme.Face.bold,
				color = theme.Colors.textSub,
				autoX = true,
			}),
		})

	return Ui.hudPanel({
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 30),
		LayoutOrder = p.order,
		BackgroundTransparency = if en.mine then theme.Colors.hudBgStrongT else theme.Colors.hudBgT,
	}, {
		Pop = e("UIScale", { ref = pop }),
		Edge = if en.mine then Ui.stroke(theme.Colors.white, 1.5, 0.2) else nil,
		Pad = Ui.pad(0, 10),
		List = Ui.list("x", 8),
		Killer = if en.killer
			then Ui.text({ text = en.killer, size = theme.TextSize.small, color = nameColor(en.killerAlly), autoX = true, order = 1 })
			else nil,
		Cause = cause,
		Victim = Ui.text({ text = en.victim, size = theme.TextSize.small, color = nameColor(en.victimAlly), autoX = true, order = 3 }),
	})
end

local function KillFeed(p: { entries: { Types.FeedEntry }, top: number? }): React.Node
	local kids: { [string]: React.Node } = {
		List = Ui.list("y", 4, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Top),
	}
	for i, en in p.entries do
		kids["E" .. en.id] = e(Row, { entry = en, order = i })
	end
	return e("Frame", {
		Name = "KillFeed",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, p.top or 72),
		Size = UDim2.fromOffset(420, 180),
	}, kids)
end

return KillFeed
