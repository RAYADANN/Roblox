--!strict
-- Нижний док RA: Leave, Loadout, Cases, Tasks, Pass, Ranked, Shop — иконка (слот) + подпись.
-- Активная (Loadout) — тёмная плашка и жёлто-зелёная подпись; повторное нажатие закрывает экран.
-- Остальные пока заглушки (actions.dock).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Strings = require(script.Parent.Parent.LoadoutStrings)
local T = require(script.Parent.Parent.LoadoutTokens)
local Prims = require(script.Parent.Prims)

local e = React.createElement
local D = T.L.dock

local ITEMS = { "Leave", "Loadout", "Cases", "Tasks", "Pass", "Ranked", "Shop" }
local ACTIVE = "Loadout"

local function DockItem(props: { name: string, index: number, onPress: () -> () }): React.Node
	local active = props.name == ACTIVE
	local x = (props.index - (#ITEMS + 1) / 2) * D.step
	return e(Prims.Button, {
		name = "Dock_" .. props.name,
		size = Vector2.new(D.pillW, 62),
		pos = UDim2.new(0.5, x, 0, D.labelY + D.pillH / 2 - 62),
		anchor = Vector2.new(0.5, 0),
		color = T.Colors.dockPill,
		edge = T.Colors.dockPill,
		radius = 6,
		clear = true,
		hover = 1.06,
		onPress = props.onPress,
		children = {
			-- кнопка прозрачная; тёмная плашка только у активной (под подписью и низом иконки, как в RA)
			Pill = if active
				then e("Frame", {
					BackgroundColor3 = T.Colors.dockPill,
					BackgroundTransparency = 0.25,
					BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 0, D.pillH),
					Position = UDim2.new(0, 0, 1, -D.pillH),
				}, { Corner = Prims.corner(5) })
				else nil,
			Icon = Prims.Icon({
				key = "Dock" .. props.name,
				size = Vector2.new(D.icon, D.icon),
				pos = UDim2.new(0.5, 0, 0, 0),
				anchor = Vector2.new(0.5, 0),
				z = 2,
			}),
			Label = Prims.Text({
				text = Strings.t("loadout.dock." .. props.name),
				size = D.labelSize,
				font = T.Font.heavy,
				color = if active then T.Colors.dockActive else T.Colors.white,
				stroke = 1,
				pos = UDim2.new(0.5, 0, 1, -D.pillH / 2),
				anchor = Vector2.new(0.5, 0.5),
				z = 3,
			}),
		},
	})
end

local function Dock(props: { onDock: (name: string) -> () }): React.Node
	local kids: { [string]: any } = {}
	for i, name in ITEMS do
		kids[name] = e(DockItem, {
			name = name,
			index = i,
			onPress = function()
				props.onDock(name)
			end,
		})
	end
	return e("Frame", { Name = "Dock", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, kids)
end

return Dock
