--!nonstrict
-- Нижний док Loadout в стиле Snowboard (ui-snowstyle 20.11) = плитки лобби Snowboard (hud/Lobby Tile): Plate
-- с градиентом своего цвета (Theme.Hud.Tile), толстой обводкой, точками, иконкой сверху и подписью с обводкой;
-- появление по очереди (pop). Активная (Loadout) — белое кольцо выбранного + блик; её нажатие закрывает экран.
-- Остальные — заглушки actions.dock (Leave, Cases, Tasks, Pass, Ranked, Shop).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local snow = script.Parent.Parent.Parent.snowstyle
local Plate = require(snow.components.Plate)
local StrokeText = require(snow.components.StrokeText)
local useAppear = require(snow.hooks.useAppear)

local Strings = require(script.Parent.Parent.LoadoutStrings)
local T = require(script.Parent.Parent.LoadoutTokens)

local e = React.createElement
local D = T.L.dock

local ITEMS = { "Leave", "Loadout", "Cases", "Tasks", "Pass", "Ranked", "Shop" }
local ACTIVE = "Loadout"

local function DockTile(props)
	local name = props.name
	local look = T.DockLook[name]
	local active = name == ACTIVE
	local a = useAppear(props.index, { stagger = 0.04, base = 0.12 })
	local x = T.L.canvas.X / 2 + (props.index - (#ITEMS + 1) / 2) * D.step
	return e(Plate, {
		name = "Dock_" .. name,
		size = UDim2.fromOffset(D.w, D.h),
		position = UDim2.fromOffset(x, D.y),
		anchor = Vector2.new(0.5, 0.5),
		fill = look.fill,
		edge = look.edge,
		thickness = 4,
		corner = 16,
		dots = 120,
		shine = active,
		scale = a:map(function(v)
			return math.max(0.01, v)
		end),
		onActivated = props.onPress,
	}, {
		Icon = e("ImageLabel", {
			Name = "Icon",
			Image = T.Icons["Dock" .. name] or "",
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromOffset(D.icon, D.icon),
			Position = UDim2.new(0.5, 0, 0, -10),
			AnchorPoint = Vector2.new(0.5, 0),
			ZIndex = 4,
		}),
		Label = e(StrokeText, {
			text = Strings.t("loadout.dock." .. name),
			textSize = 24,
			scaled = true,
			thickness = 2.5,
			stroke = look.edge:Lerp(Color3.new(), 0.4),
			size = UDim2.fromOffset(D.w - 6, 28),
			position = UDim2.new(0, 3, 1, -32),
			zIndex = 5,
		}),
		Ring = active and e("Frame", {
			Size = UDim2.new(1, 8, 1, 8),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 6,
			Interactable = false,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 20) }),
			S = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 4 }),
		}) or nil,
	})
end

local function Dock(props: { onDock: (name: string) -> () })
	local kids: { [string]: any } = {}
	for i, name in ITEMS do
		kids[name] = e(DockTile, {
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
