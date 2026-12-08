--!nonstrict
-- TopChips (ui v1): top-centre status chips (only while they matter):
--   x2 Server Luck active → green pill «x2 LUCK 12:30 · by Name» (rainbow edge sway);
--   lootboxes waiting (base full, Data.pending > 0) → orange «Base full! 2 waiting — free a slot».
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Theme = require(ui.Theme)
local Format = require(ui.util.Format)
local Text = require(ui.components.Text)
local Icon = require(ui.components.Icon)
local C = require(ui.components.Corner)
local useData = require(ui.hooks.useData)
local useNow = require(ui.hooks.useNow)
local useWave = require(ui.hooks.useWave)

local e = React.createElement

local function Pill(props)
	local st = Theme.Button[props.style]
	return e("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 56),
		LayoutOrder = props.order,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Stroke = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, {
			Rainbow = props.rainbow and e("UIGradient", {
				Color = Theme.Rainbow,
				Rotation = props.rainbow:map(function(x)
					return (x * 90) % 360
				end),
			}) or nil,
		}),
		Fill = C.gradient(st.Top, st.Bot),
		Pad = C.pad(10, 0, 22, 0),
		List = C.list(Enum.FillDirection.Horizontal, 10),
		Icon = e(Icon, { id = props.icon, size = UDim2.fromOffset(44, 44), layoutOrder = 1 }),
		Label = e(Text, { text = props.text, textSize = Theme.Size.Body + 4, autoX = true, size = UDim2.fromScale(0, 1), layoutOrder = 2, stroke = Theme.Darken(st.Edge, 0.3) }),
	})
end

local function TopChips()
	local d = useData.player()
	local now = useNow(1)
	local t = useWave(true)
	local untilAt, buyer = Bridge.ServerLuck()
	local children = { List = C.list(Enum.FillDirection.Vertical, 10, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top) }
	if untilAt > now then
		children.Luck = e(Pill, {
			order = 1,
			style = "Green",
			icon = "Luck",
			rainbow = t,
			text = ("x2 LUCK  %s%s"):format(Format.Clock(untilAt - now), if buyer ~= "" then "  - by " .. buyer else ""),
		})
	end
	if d and (d.pending or 0) > 0 then
		children.Pending = e(Pill, {
			order = 2,
			style = "Orange",
			icon = "Lootbox",
			text = ("Base full! %d waiting - free a slot"):format(d.pending),
		})
	end
	return e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(700, 130) }, children)
end

return TopChips
