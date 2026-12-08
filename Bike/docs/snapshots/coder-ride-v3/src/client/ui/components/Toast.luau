--!nonstrict
-- Toast (Snowboard ui 09.11): short message over everything (shop replies: «Not enough Cash», «Equipped!», daily claimed).
-- Toast.show(text, kind) from anywhere ("ok" green | "bad" red | "info" blue); Toast.Host renders the queue (one at a
-- time, pops in from above with Back, 1.8 s).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Signal = require(ReplicatedStorage:WaitForChild("Packages").Signal)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local useTween = require(ui.hooks.useTween)
local useSignal = require(ui.hooks.useSignal)
local StrokeText = require(script.Parent.StrokeText)
local Plate = require(script.Parent.Plate)
local Style = require(ui.util.Style)

local e = React.createElement
local H = Theme.Hud

local Toast = {}
Toast.shown = Signal.new()

function Toast.show(text: string, kind: string?)
	Toast.shown:Fire(text, kind or "info")
end

local LOOK = { ok = H.Green, bad = H.Red, info = H.Ice }

local function Item(props)
	local y, animY = useTween(-80)
	React.useEffect(function()
		animY(0, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, -80)
		local t = task.delay(1.6, function()
			animY(-90, 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		return function()
			pcall(task.cancel, t)
		end
	end, {})
	local look = LOOK[props.kind] or H.Ice
	local w = Style.TextWidth(props.text, 30) + 60
	return e(Plate, {
		size = UDim2.fromOffset(w, 58),
		position = y:map(function(v)
			return UDim2.new(0.5, 0, 0, 96 + v)
		end),
		anchor = Vector2.new(0.5, 0),
		fill = look.fill,
		edge = look.edge,
		thickness = 3,
		corner = 18,
		dots = 100,
		zIndex = 50,
	}, {
		T = e(StrokeText, { text = props.text, textSize = 30, thickness = 2.5, stroke = look.edge, zIndex = 3 }),
	})
end

function Toast.Host()
	local cur, setCur = React.useState(nil)
	local n = React.useRef(0)
	useSignal(Toast.shown, function(text, kind)
		n.current += 1
		local id = n.current
		setCur({ id = id, text = text, kind = kind })
		task.delay(1.9, function()
			setCur(function(c)
				return if c and c.id == id then nil else c
			end)
		end)
	end)
	if not cur then
		return nil
	end
	return e(Item, { key = cur.id, text = cur.text, kind = cur.kind })
end

return Toast
