--!strict
-- Мобильные кнопки (GDD §4.4): бросок, прицел, слайд, прыжок, перезарядка, таблица.
-- Двигаются и меняют размер в режиме правки (вход — кнопка EDIT CONTROLS в таблице счёта).
-- Раскладка живёт в сессии (ControlLayout). Центр экрана не занят: все кнопки по краям/низу.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local CombatConfig = require(ReplicatedStorage:WaitForChild("shared").config.CombatConfig)

local ArenaButton = require(script.Parent.Parent.components.ArenaButton)
local ArenaTypes = require(script.Parent.Parent.ArenaTypes)
local Atoms = require(script.Parent.Parent.components.Atoms)
local ControlLayout = require(script.Parent.ControlLayout)
local MobileButton = require(script.Parent.MobileButton)
local MobileStick = require(script.Parent.MobileStick)
local Strings = require(script.Parent.Parent.Strings)
local UiConfig = require(script.Parent.Parent.UiConfig)
local tokens = require(script.Parent.Parent.tokens)
local useLayout = require(script.Parent.Parent.Parent.hooks.useLayout)

local e = React.createElement

type Spec = {
	id: string,
	label: string,
	icon: string,
	hold: boolean, -- удержание (onDown/onUp) или нажатие (onDown)
}

local SPECS: { Spec } = {
	{ id = "throw", label = "arena.btn.throw", icon = "MobileThrow", hold = true },
	{ id = "aim", label = "arena.btn.aim", icon = "MobileAim", hold = false },
	{ id = "jump", label = "arena.btn.jump", icon = "MobileJump", hold = true },
	{ id = "slide", label = "arena.btn.slide", icon = "MobileSlide", hold = true },
	{ id = "reload", label = "arena.btn.reload", icon = "MobileReload", hold = false },
	{ id = "scoreboard", label = "arena.btn.scoreboard", icon = "MobileScoreboard", hold = false },
}

-- gameplay_v2: на телефоне бросок автоматический (CombatConfig.AutoThrow.Touch) — кнопок из HideTouchButtons нет.
local HIDDEN: { [string]: boolean } = {}
if CombatConfig.AutoThrow.Touch then
	for _, id in CombatConfig.AutoThrow.HideTouchButtons do
		HIDDEN[id] = true
	end
end

export type Props = {
	actions: ArenaTypes.Actions,
	aiming: boolean,
	scoreboardOpen: boolean,
	editing: boolean,
}

local function EditBar(props: { selected: string?, onDone: () -> (), onSelectSize: (number) -> () }): React.Node
	local layout = useLayout()
	return e("Frame", {
		BackgroundColor3 = tokens.Colors.plate,
		BackgroundTransparency = tokens.Alpha.plate,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Position = UDim2.new(0.5, 0, 0, layout.safeTop + layout.px(12)),
		AnchorPoint = Vector2.new(0.5, 0),
		ZIndex = 6,
	}, {
		Corner = Atoms.corner(layout, 12),
		Pad = Atoms.padding(layout, 12),
		List = Atoms.column(layout, 8),
		Hint = e(Atoms.Text, {
			text = Strings.t("arena.editHint"),
			size = tokens.Text.body,
			font = tokens.Font.body,
			stroke = 0,
			order = 1,
		}),
		Row = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			LayoutOrder = 2,
		}, {
			List = Atoms.row(layout, 12),
			Minus = e(ArenaButton, {
				label = "-",
				variant = "grey",
				width = 56,
				dimmed = props.selected == nil,
				order = 1,
				onPress = function()
					props.onSelectSize(-UiConfig.MobileScaleStep)
				end,
			}),
			Plus = e(ArenaButton, {
				label = "+",
				variant = "grey",
				width = 56,
				dimmed = props.selected == nil,
				order = 2,
				onPress = function()
					props.onSelectSize(UiConfig.MobileScaleStep)
				end,
			}),
			Reset = e(ArenaButton, {
				label = Strings.t("arena.reset"),
				variant = "grey",
				width = 120,
				order = 3,
				onPress = function()
					ControlLayout.reset()
				end,
			}),
			Done = e(ArenaButton, {
				label = Strings.t("arena.done"),
				variant = "green",
				width = 120,
				order = 4,
				onPress = props.onDone,
			}),
		}),
	})
end

local function MobileControls(props: Props): React.Node
	local controlLayout, setControlLayout = React.useState(ControlLayout.get())
	local selected, setSelected = React.useState(nil :: string?)

	React.useEffect(function()
		return ControlLayout.subscribe(setControlLayout)
	end, {})
	React.useEffect(function()
		if not props.editing then
			setSelected(nil)
		end
	end, { props.editing })

	local actions = props.actions
	local handlers: { [string]: { down: (() -> ())?, up: (() -> ())? } } = {
		throw = {
			down = function()
				actions.setTrigger(true)
			end,
			up = function()
				actions.setTrigger(false)
			end,
		},
		aim = { down = actions.toggleAim },
		jump = {
			down = function()
				actions.setJump(true)
			end,
			up = function()
				actions.setJump(false)
			end,
		},
		slide = {
			down = function()
				actions.setSlide(true)
			end,
			up = function()
				actions.setSlide(false)
			end,
		},
		reload = { down = actions.reload },
		scoreboard = {
			down = function()
				actions.setScoreboard(not props.scoreboardOpen)
			end,
		},
	}

	local children: { [string]: any } = {}
	for _, spec in SPECS do
		local entry = controlLayout[spec.id]
		if entry and not HIDDEN[spec.id] then
			local h = handlers[spec.id]
			children[spec.id] = e(MobileButton, {
				id = spec.id,
				label = Strings.t(spec.label),
				icon = spec.icon,
				x = entry.x,
				y = entry.y,
				size = math.floor(ControlLayout.baseSize(spec.id) * entry.scale + 0.5),
				toggled = (spec.id == "aim" and props.aiming) or (spec.id == "scoreboard" and props.scoreboardOpen),
				editing = props.editing,
				selected = selected == spec.id,
				onDown = h.down,
				onUp = if spec.hold then h.up else nil,
				onSelect = setSelected,
				onMove = ControlLayout.move,
			})
		end
	end

	if not props.editing then
		children.Stick = e(MobileStick) -- стик движения (визуал; касания ловит client.movement.TouchStick)
	end

	if props.editing then
		children.Shade = e("Frame", {
			BackgroundColor3 = tokens.Colors.dim,
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 1,
		})
		children.Bar = e(EditBar, {
			selected = selected,
			onDone = function()
				actions.setEditControls(false)
			end,
			onSelectSize = function(delta: number)
				if selected then
					ControlLayout.resize(selected, delta)
				end
			end,
		})
	end

	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = if props.editing then 40 else 4,
	}, children)
end

return MobileControls
