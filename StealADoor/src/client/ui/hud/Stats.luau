--!nonstrict
-- Stats (ui v1): bottom-left HUD — Cash chip (green $ rolling, +$/s income under it) and Speed chip (boot icon, stat
-- K/M/B, +Speed/s while training). SpeedTrain ({speed, gain}) → floating «+1.2K» that rises and fades over the chip.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Theme = require(ui.Theme)
local Format = require(ui.util.Format)
local Panel = require(ui.components.Panel)
local Text = require(ui.components.Text)
local Icon = require(ui.components.Icon)
local CountUp = require(ui.components.CountUp)
local C = require(ui.components.Corner)
local useData = require(ui.hooks.useData)
local useSignal = require(ui.hooks.useSignal)
local useTween = require(ui.hooks.useTween)

local e = React.createElement

local function Floater(props)
	local a, animate = useTween(0)
	React.useEffect(function()
		animate(1, 1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, 0, props.onDone)
		return nil
	end, {})
	return e(Text, {
		text = props.text,
		textSize = Theme.Size.Big,
		color = Theme.Color.SpeedBlue,
		size = UDim2.fromOffset(200, 36),
		anchor = Vector2.new(0, 1),
		position = a:map(function(x)
			return UDim2.new(0, 90 + props.dx, 0, -4 - 70 * x)
		end),
		transparency = a:map(function(x)
			return math.max(0, (x - 0.6) / 0.4)
		end),
		xAlign = Enum.TextXAlignment.Left,
		zIndex = 10,
	})
end

local function Chip(props)
	return e(Panel, { kind = "Chip", size = UDim2.fromOffset(300, 78), layoutOrder = props.order, radius = 16 }, {
		Icon = e(Icon, { id = props.icon, size = UDim2.fromOffset(60, 60), position = UDim2.new(0, -14, 0.5, 0), anchor = Vector2.new(0, 0.5), zIndex = 3 }),
		Value = e(CountUp, {
			value = props.value,
			format = props.format,
			textSize = 40,
			color = props.color,
			stroke = props.stroke,
			thickness = 3.5,
			size = UDim2.new(1, -66, 0, 46),
			position = UDim2.fromOffset(58, 2),
			xAlign = Enum.TextXAlignment.Left,
		}),
		Sub = e(Text, {
			text = props.sub or "",
			textSize = Theme.Size.Small + 1,
			color = Theme.Color.Muted,
			size = UDim2.new(1, -66, 0, 24),
			position = UDim2.fromOffset(60, 48),
			xAlign = Enum.TextXAlignment.Left,
		}),
		Extra = props.extra,
	})
end

local function Stats()
	local d = useData.player()
	local floats, setFloats = React.useState({})
	local nextId = React.useRef(0)
	useSignal(Bridge.Systems.SpeedTrain, function(p)
		if (p.gain or 0) <= 0 then
			return
		end
		nextId.current += 1
		local id = nextId.current
		setFloats(function(old)
			local n = table.clone(old)
			n[id] = { text = "+" .. Format.Short(p.gain), dx = math.random(-10, 30) }
			return n
		end)
	end)
	local fl = {}
	for id, f in floats do
		fl["F" .. id] = e(Floater, {
			text = f.text,
			dx = f.dx,
			onDone = function()
				setFloats(function(old)
					local n = table.clone(old)
					n[id] = nil
					return n
				end)
			end,
		})
	end
	return e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(300, 172) }, {
		List = C.list(Enum.FillDirection.Vertical, 16, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Bottom),
		Speed = e(Chip, {
			order = 1,
			icon = "Speed",
			value = d and d.speed or 0,
			format = Format.Short,
			color = Theme.Color.SpeedBlue,
			stroke = Color3.fromRGB(10, 40, 80),
			sub = if d and (d.speedRate or 0) > 0 then ("+%s Speed/s on treadmill"):format(Format.Short(d.speedRate)) else "Speed",
			extra = e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 9 }, fl),
		}),
		Cash = e(Chip, {
			order = 2,
			icon = "Cash",
			value = d and d.cash or 0,
			format = Format.Money,
			color = Theme.Color.Cash,
			stroke = Theme.Color.CashStroke,
			sub = "+" .. Format.PerSec(d and d.income or 0),
		}),
	})
end

return Stats
