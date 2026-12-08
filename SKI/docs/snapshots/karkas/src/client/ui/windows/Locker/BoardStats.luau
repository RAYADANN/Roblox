--!nonstrict
-- BoardStats (ui inventory-stats 11.11, Daniil: «в инвентаре под превью — статы досок, чтобы сразу видеть, у кого больше
-- скорость»). Block under the Locker preview stage (BOARD slot only): one row per REAL ride stat (BoardConfig, read by
-- src/client/Ride: MaxSpeed → GroundStep top speed, Stability → Balance green zone + self-return, Grip → Edge hold).
-- Row = label + value (+ delta vs the equipped board) on top, a fat bar below. Bars = BoardConfig.StatBar (the best
-- board of all = full bar, same scale as the Boards window). Compared with the equipped board: white marker = equipped
-- value, green segment = what you gain, red segment = what you lose; delta text +N / -N in green / red.
-- Props: board (BoardConfig entry), compare (BoardConfig entry | nil — the equipped board when it differs),
--        size (Vector2), position (UDim2), zIndex.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local Bridge = require(ui.Bridge)
local StrokeText = require(ui.components.StrokeText)
local useTween = require(ui.hooks.useTween)

local e = React.createElement
local rgb = Color3.fromRGB

local UP = { fill = rgb(150, 255, 110), stroke = rgb(20, 80, 20) }
local DOWN = { fill = rgb(255, 95, 85), stroke = rgb(90, 10, 10) }

local STATS = {
	{
		key = "MaxSpeed",
		label = "SPEED",
		value = function(b)
			return Bridge.Mph(b.MaxSpeed)
		end,
		fmt = function(v)
			return ("%d mph"):format(v)
		end,
		dfmt = function(d)
			return ("%+d"):format(d)
		end,
		fill = { rgb(255, 200, 120), rgb(255, 140, 50), rgb(230, 90, 30) },
	},
	{
		key = "Stability",
		label = "STABILITY",
		value = function(b)
			return b.Stability
		end,
		fmt = function(v)
			return ("x%.2f"):format(v)
		end,
		dfmt = function(d)
			return ("%+.2f"):format(d)
		end,
		fill = { rgb(170, 255, 150), rgb(90, 225, 90), rgb(40, 170, 50) },
	},
	{
		key = "Grip",
		label = "GRIP",
		value = function(b)
			return b.Grip
		end,
		fmt = function(v)
			return ("x%.2f"):format(v)
		end,
		dfmt = function(d)
			return ("%+.2f"):format(d)
		end,
		fill = { rgb(180, 235, 255), rgb(80, 180, 250), rgb(30, 110, 210) },
	},
}

local ROW_H, BAR_H = 44, 18
-- ui-phone v2: compact rows for the phone INVENTORY (preview 340 wide): 38 high, bar 13, text 21
local COMPACT = { row = 38, bar = 13, text = 21, top = 6 }

local function bar(x0, x1, color, t)
	return e("Frame", {
		Position = UDim2.new(x0, 3, 0, 3),
		Size = UDim2.new(math.max(x1 - x0, 0), 0, 1, -6),
		BackgroundColor3 = color,
		BackgroundTransparency = t or 0,
		BorderSizePixel = 0,
	}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) })
end

local function Row(props)
	local s, b, c = props.stat, props.board, props.compare
	local a, anim = useTween(0)
	React.useEffect(function()
		anim(1, 0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, 0.06 * props.index)
	end, {})
	local cur = Bridge.Cfg.Boards.StatBar(b.Id, s.key)
	local base = c and Bridge.Cfg.Boards.StatBar(c.Id, s.key) or nil
	local v = s.value(b)
	local dv = c and (v - s.value(c)) or 0
	if math.abs(dv) < 0.005 then
		dv = 0
	end
	local w = props.width
	local C = props.compact
	local rowH = if C then COMPACT.row else ROW_H
	local barH = if C then COMPACT.bar else BAR_H
	local ts = if C then COMPACT.text else 24
	local edge = Theme.Windows.Locker.Edge
	local inner = w - 6 -- the bars below are scale of the track minus its 3 px rim
	local function sx(x)
		return x * (inner / w)
	end

	local main = if base then math.min(cur, base) else cur
	local fills = {
		Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Edge = e("UIStroke", { Color = edge, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Main = e("Frame", {
			Position = UDim2.fromOffset(3, 3),
			Size = a:map(function(t)
				return UDim2.new(sx(math.max(main, 0.04)) * t, 0, 1, -6)
			end),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 2,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Grad = e("UIGradient", { Color = Theme.Seq(s.fill), Rotation = 90 }),
		}),
	}
	if base and dv ~= 0 then
		local lo, hi = math.min(cur, base), math.max(cur, base)
		local up = dv > 0
		fills.Delta = e("Frame", {
			Position = UDim2.new(sx(lo), 3, 0, 3),
			Size = a:map(function(t)
				return UDim2.new(sx(hi - lo) * t, 0, 1, -6)
			end),
			BackgroundColor3 = if up then UP.fill else DOWN.fill,
			BackgroundTransparency = if up then 0 else 0.25,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Stroke = e("UIStroke", { Color = if up then UP.stroke else DOWN.stroke, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		})
		-- the equipped board's value: white notch
		fills.Mark = e("Frame", {
			Position = UDim2.new(sx(base), 3, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.new(0, 4, 1, 6),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 5,
		}, { Stroke = e("UIStroke", { Color = Theme.Color.InkDeep, Thickness = 1.5 }) })
	end

	local delta = nil
	if base and dv ~= 0 then
		local look = if dv > 0 then UP else DOWN
		delta = e(StrokeText, {
			text = s.dfmt(dv),
			textSize = if C then 20 else 22,
			color = look.fill,
			stroke = look.stroke,
			thickness = 2,
			autoX = true,
			size = UDim2.fromOffset(0, ts),
			layoutOrder = 2,
		})
	end
	return e("Frame", {
		Size = UDim2.fromOffset(w, rowH),
		Position = UDim2.fromOffset(12, (if C then COMPACT.top else 8) + (props.index - 1) * rowH),
		BackgroundTransparency = 1,
		ZIndex = props.zIndex,
	}, {
		Label = e(StrokeText, {
			text = s.label,
			textSize = ts,
			thickness = 2,
			stroke = edge,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(160, ts),
			zIndex = props.zIndex,
		}),
		Right = e("Frame", {
			Size = UDim2.fromOffset(w - (if C then 130 else 150), ts),
			Position = UDim2.fromOffset(if C then 130 else 150, 0),
			BackgroundTransparency = 1,
			ZIndex = props.zIndex,
		}, {
			List = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			Value = e(StrokeText, {
				text = s.fmt(v),
				textSize = ts,
				thickness = 2,
				stroke = edge,
				autoX = true,
				size = UDim2.fromOffset(0, ts),
				layoutOrder = 1,
				zIndex = props.zIndex,
			}),
			Delta = delta,
		}),
		Track = e("Frame", {
			Size = UDim2.fromOffset(w, barH),
			Position = UDim2.fromOffset(0, if C then ts + 1 else 24),
			BackgroundColor3 = Theme.Color.InkDeep,
			BackgroundTransparency = 0.2,
			ZIndex = props.zIndex,
		}, fills),
	})
end

local function BoardStats(props)
	local b = props.board
	if not b then
		return nil
	end
	local size = props.size or Vector2.new(356, 142)
	local z = props.zIndex or 5
	local rows = {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 16) }),
	}
	for i, s in STATS do
		rows[s.key] = e(Row, { stat = s, board = b, compare = props.compare, index = i, width = size.X - 24, zIndex = z, compact = props.compact })
	end
	return e("Frame", {
		Size = UDim2.fromOffset(size.X, size.Y),
		Position = props.position,
		BackgroundColor3 = Theme.Color.InkDeep,
		BackgroundTransparency = 0.6,
		ZIndex = z,
	}, rows)
end

return BoardStats
