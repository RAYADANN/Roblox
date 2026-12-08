--!nonstrict
-- Settings (Snowboard ui 09.11, = Kart Settings window: compact dark-blue panel, rows appear one by one). GDD §8 rows:
-- Tilt sensitivity (slider 50–150 %), Stance (Regular / Goofy segment, v3 → Setting_Stance), Hide ghost (switch), Music / Sounds,
-- Tutorial «SHOW AGAIN» (tutorial 11.11)
-- volume (sliders). Values: ui/SettingsStore
-- (session-only + LocalPlayer attributes Setting_<key>; profile save = coder-systems). Ghost toggle is applied right away
-- (Ride.SetGhostHidden); volumes → SoundService groups «Music» / «Sfx» when the sound role adds them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Window = require(ui.components.Window)
local Panel = require(ui.components.Panel)
local FadeIn = require(ui.components.FadeIn)
local StrokeText = require(ui.components.StrokeText)
local useTheme = require(ui.hooks.useTheme)
local useWindows = require(ui.hooks.useWindows)
local SettingsStore = require(ui.SettingsStore)
local Controls = require(script.Controls)
local ActionButton = require(ui.components.ActionButton)
local Toast = require(ui.components.Toast)
local Bridge = require(ui.Bridge)

local e = React.createElement

local ROWS = {
	{ key = "TiltSensitivity", label = "Tilt Sensitivity", control = "Slider", lo = 0.5, hi = 1.5, icon = Theme.Img.Settings },
	{ key = "Stance", label = "Stance", control = "Segment", options = { "Regular", "Goofy" }, icon = Theme.Img.Settings },
	{ key = "HideGhost", label = "Hide Ghost", control = "Toggle", icon = Theme.Img.Star },
	{ key = "HideHats", label = "Hide Hats", control = "Toggle", icon = Theme.Img.Star },
	{ key = "MusicVolume", label = "Music", control = "Slider" },
	{ key = "SfxVolume", label = "Sounds", control = "Slider" },
	-- tutorial 11.11: «Show tutorial again» → TutorialDone = false (saved), the scripted tutorial (v2) runs again on the next run
	{ key = "TutorialDone", label = "Tutorial", control = "Again" },
}
local ROW_W, ROW_H, GAP, TOP = 700, 56, 6, 110 -- tutorial 11.11: 7 rows must fit the 760x560 window (was 64 / 8 for 6)

local function Row(props)
	local accent = useTheme().accent
	local r = props.row
	local value = props.value
	local control
	local at = UDim2.new(1, -18, 0.5, 0)
	if r.control == "Slider" then
		local lo, hi = r.lo or 0, r.hi or 1
		control = e(Controls.Slider, {
			value = (value - lo) / (hi - lo),
			format = function(v)
				return math.floor((lo + v * (hi - lo)) * 100 + 0.5) .. "%"
			end,
			onChange = function(v)
				props.onChange(lo + v * (hi - lo))
			end,
			position = at,
		})
	elseif r.control == "Segment" then
		control = e(Controls.Segment, { options = r.options, value = value, onChange = props.onChange, position = at })
	elseif r.control == "Again" then
		-- value = TutorialDone: true → the button; false → already queued for the next run (disabled look)
		control = e(ActionButton, {
			look = if value then "equip" else "equipped",
			text = if value then "SHOW AGAIN" else "NEXT RUN",
			size = UDim2.fromOffset(220, 44),
			position = UDim2.new(1, -128, 0.5, 0),
			textSize = 24,
			corner = 14,
			disabled = not value,
			onActivated = function()
				if not value then
					return
				end
				if Bridge.Tutorial then
					Bridge.Tutorial.Reset()
				else
					SettingsStore.set("TutorialDone", false)
				end
				Toast.show("Tutorial will show on your next run", "info")
			end,
		})
	else
		control = e(Controls.Toggle, { value = value, onChange = props.onChange, position = at })
	end
	return e(Panel, { size = UDim2.fromOffset(ROW_W, ROW_H), corner = 18, dotsTile = 110 }, {
		Label = e(StrokeText, {
			text = r.label,
			textSize = 30,
			thickness = 2.5,
			stroke = accent.Edge,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(260, 40),
			position = UDim2.new(0, 24, 0.5, 0),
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
		phoneFit = Vector2.new(800, 600), -- ui-phone-audit: ×0.64 on a 749 × 381 phone (was ×0.46)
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
