--!nonstrict
-- Toasts (ui v1): short messages top-centre under the status chips (one style for all: pill + kind colour). Sources
-- (wired in overlays/Feed): Systems.Notify {kind, text}, StealAlert (alarm kinds bigger + red), purchases, rebirth.
-- Max 3 on screen, newest on top, 3.2 s each, slide-in + fade-out. Toasts.show(text, kind) from anywhere in ui/.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage:WaitForChild("Packages")
local React = require(Packages.React)
local Signal = require(Packages:WaitForChild("Signal"))
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Text = require(ui.components.Text)
local C = require(ui.components.Corner)
local useSignal = require(ui.hooks.useSignal)
local useTween = require(ui.hooks.useTween)
local useLayout = require(ui.hooks.useLayout)

local e = React.createElement

local STYLE = {
	Error = "Red",
	Steal = "Red",
	Alarm = "Red",
	Info = "Orange",
	Success = "Green",
	Cash = "Green",
	Protect = "Blue",
	Luck = "Green",
}
local MAX = 3

local bus = Signal.new()

local function Toast(props)
	local a, animate = useTween(0)
	React.useEffect(function()
		animate(1, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
		local th = task.delay(props.time, function()
			animate(0, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In, nil, 0, props.onDone)
		end)
		return function()
			pcall(task.cancel, th)
		end
	end, {})
	local st = Theme.Button[STYLE[props.kind] or "Orange"]
	local big = props.kind == "Alarm"
	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(760, if big then 72 else 58),
		LayoutOrder = -props.id,
	}, {
		Pill = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = a:map(function(x)
				return UDim2.new(0.5, 0, 0.5, (1 - x) * -24)
			end),
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, if big then 66 else 52),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = a:map(function(x)
				return 1 - x
			end),
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			Stroke = C.stroke(Theme.Darken(st.Edge, 0.3), 3.5, a:map(function(x)
				return 1 - x
			end)),
			Fill = C.gradient(st.Top, st.Bot),
			Pad = C.pad(26, 0, 26, 0),
			Label = e(Text, {
				text = props.text,
				textSize = if big then Theme.Size.Big + 2 else Theme.Size.Body + 2,
				autoX = true,
				size = UDim2.fromScale(0, 1),
				stroke = Theme.Darken(st.Edge, 0.3),
				transparency = a:map(function(x)
					return 1 - x
				end),
			}),
		}),
	})
end

local function Toasts()
	local layout = useLayout()
	local list, setList = React.useState({})
	local n = React.useRef(0)
	useSignal(bus, function(text, kind, time)
		n.current += 1
		local id = n.current
		setList(function(old)
			local out = { { id = id, text = text, kind = kind, time = time } }
			for i = 1, math.min(#old, MAX - 1) do
				table.insert(out, old[i])
			end
			return out
		end)
	end)
	local children = { List = C.list(Enum.FillDirection.Vertical, 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top) }
	for _, t in list do
		children["T" .. t.id] = e(Toast, {
			id = t.id,
			text = t.text,
			kind = t.kind,
			time = t.time,
			onDone = function()
				setList(function(old)
					local out = {}
					for _, o in old do
						if o.id ~= t.id then
							table.insert(out, o)
						end
					end
					return out
				end)
			end,
		})
	end
	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(760, 260),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 150 * layout.scale),
	}, {
		Scale = e("UIScale", { Scale = layout.scale }),
		Items = e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, children),
	})
end

return {
	Component = Toasts,
	show = function(text: string, kind: string?, time: number?)
		bus:Fire(text, kind or "Info", time or Theme.Motion.ToastTime)
	end,
}
