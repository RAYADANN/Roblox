--!nonstrict
-- Settings (ui-react 07.11): compact dark-blue panel in the centre (UiTheme.Windows.Settings, 760 × 560 — not full
-- screen, Daniil 07.11). Five rows appear one by one: Music / Sound volume (sliders), Camera shake (switch), Effects
-- quality (LOW / HIGH), Language (EN / RU). Values: ui/SettingsStore (session-only for now + LocalPlayer attributes
-- Setting_<key>; profile save = coder). Props (from App): args (unused), visible, onClosed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Window = require(ui.components.Window)
local Panel = require(ui.components.Panel)
local FadeIn = require(ui.components.FadeIn)
local StrokeText = require(ui.components.StrokeText)
local useTheme = require(ui.hooks.useTheme)
local useWindows = require(ui.hooks.useWindows)
local SettingsStore = require(ui.SettingsStore)
local Controls = require(script.Controls)

local e = React.createElement

local ROWS = {
	{ key = "MusicVolume", label = "Music", control = "Slider" },
	{ key = "SfxVolume", label = "Sounds", control = "Slider" },
	{ key = "CameraShake", label = "Camera Shake", control = "Toggle" },
	{ key = "EffectsQuality", label = "Effects", control = "Segment", options = { "Low", "High" } },
	{ key = "Language", label = "Language", control = "Segment", options = { "EN", "RU" } },
}
local ROW_W, ROW_H, GAP, TOP = 700, 70, 10, 120

local function Row(props)
	local accent = useTheme().accent
	local r = props.row
	local value = props.value
	local control
	local at = UDim2.new(1, -18, 0.5, 0)
	if r.control == "Slider" then
		control = e(Controls.Slider, { value = value, onChange = props.onChange, position = at })
	elseif r.control == "Toggle" then
		control = e(Controls.Toggle, { value = value, onChange = props.onChange, position = at })
	else
		local shown = {}
		for _, o in r.options do
			table.insert(shown, string.upper(o))
		end
		control = e(Controls.Segment, {
			options = shown,
			value = string.upper(tostring(value)),
			shineIndex = props.index,
			onChange = function(o)
				for _, src in r.options do
					if string.upper(src) == o then
						props.onChange(src)
					end
				end
			end,
			position = at,
		})
	end
	return e(Panel, { size = UDim2.fromOffset(ROW_W, ROW_H), corner = 18, dotsTile = 110 }, {
		Icon = e("Frame", { -- NEED_ICON_Setting<key>
			Name = "NEED_ICON_Setting" .. r.key,
			Size = UDim2.fromOffset(44, 44),
			Position = UDim2.new(0, 16, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = accent.Title,
			BackgroundTransparency = 0.6,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
			Edge = e("UIStroke", { Color = accent.Edge, Thickness = 2 }),
		}),
		Label = e(StrokeText, {
			text = r.label,
			textSize = 30,
			thickness = 2.5,
			stroke = accent.Edge,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(230, 40),
			position = UDim2.new(0, 74, 0.5, 0),
			anchor = Vector2.new(0, 0.5),
		}),
		Control = control,
	})
end

local function Body()
	local values, setValues = React.useState(SettingsStore.all)
	React.useEffect(function()
		local c = SettingsStore.changed:Connect(function()
			setValues(SettingsStore.all())
		end)
		return function()
			c:Disconnect()
		end
	end, {})
	local children = {}
	for i, r in ROWS do
		children[r.key] = e(FadeIn, {
			size = UDim2.fromOffset(ROW_W, ROW_H),
			position = UDim2.fromOffset(30, TOP + (i - 1) * (ROW_H + GAP)),
			index = i,
			dx = 28,
			dy = 0,
			stagger = 0.05,
		}, {
			Row = e(Row, {
				row = r,
				index = i,
				value = values[r.key],
				onChange = function(v)
					SettingsStore.set(r.key, v)
				end,
			}),
		})
	end
	return e(React.Fragment, nil, children)
end

local function Settings(props)
	local windows = useWindows()
	return e(Window, {
		id = "Settings",
		title = "SETTINGS",
		visible = props.visible,
		onClosed = props.onClosed,
		onClose = function()
			windows.close("Settings")
		end,
	}, {
		Body = e(Body),
	})
end

return Settings
