--!nonstrict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/components/Tabs.luau, unchanged.
-- Tabs (ui-react 07.11): row of tab pills. The active tab sits on a pill in the window accent (UiTheme.Windows[id].Pill,
-- left → right + white→grey overlay, dots, shine) that slides to the new tab (Back). Inactive labels are muted.
-- Props: tabs = { { id, label } }, active (id), onSelect(id), tabSize (Vector2, default 196×58), gap (14), position,
-- vertical (bool: a column, like the Robux shop), zIndex.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(script.Parent.Parent.Theme)
local useTheme = require(script.Parent.Parent.hooks.useTheme)
local useTween = require(script.Parent.Parent.hooks.useTween)
local useHoverPress = require(script.Parent.Parent.hooks.useHoverPress)
local StrokeText = require(script.Parent.StrokeText)
local Dots = require(script.Parent.Dots)
local Shine = require(script.Parent.Shine)

local e = React.createElement

local function Tab(props)
	local scale, events = useHoverPress()
	local p = {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(props.w, props.h),
		Position = props.position,
		ZIndex = 3,
		[React.Event.Activated] = props.onActivated,
	}
	for k, v in events do
		p[k] = v
	end
	-- ui-phone-audit (12.11): invisible touch area that also covers the gap between tabs and (horizontal row) 40 % more
	-- height — on a phone the LOCKER tabs were 26 pt / slot tabs 21 pt high
	local hit = {
		Text = "",
		BackgroundTransparency = 1,
		Size = if props.vertical then UDim2.new(1, 0, 1, props.gap or 0) else UDim2.new(1, props.gap or 0, 1.4, 0),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = 5,
		[React.Event.Activated] = props.onActivated,
	}
	for k, v in events do
		hit[k] = v
	end
	return e("TextButton", p, {
		Hit = e("TextButton", hit),
		Scale = e("UIScale", { Scale = scale }),
		Label = e(StrokeText, {
			text = props.label,
			textSize = props.active and 28 or 24,
			color = props.active and Color3.new(1, 1, 1) or UiTheme.Text.Muted,
			thickness = 2.5,
		}),
	})
end

local function Tabs(props)
	local theme = useTheme()
	local size = props.tabSize or Vector2.new(196, 58)
	local gap = props.gap or 14
	local vertical = props.vertical == true
	local step = (vertical and size.Y or size.X) + gap
	local activeIndex = 1
	for i, t in props.tabs do
		if t.id == props.active then
			activeIndex = i
		end
	end
	local pos, animate = useTween((activeIndex - 1) * step)
	React.useEffect(function()
		animate((activeIndex - 1) * step, UiTheme.Motion.TabTime + 0.08, Enum.EasingStyle.Back)
	end, { activeIndex, step })

	local children = {
		Pill = e("Frame", {
			Size = UDim2.fromOffset(size.X, size.Y),
			Position = pos:map(function(v)
				return if vertical then UDim2.fromOffset(0, v) else UDim2.fromOffset(v, 0)
			end),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 1,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 18) }),
			Fill = e("UIGradient", { Color = UiTheme.Seq(theme.accent.Pill), Rotation = vertical and 90 or 0 }),
			Edge = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2.5, Transparency = UiTheme.Alpha.Edge, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			Dots = e(Dots, { tile = 120, corner = 18, zIndex = 1 }),
			Shine = e(Shine, { corner = 18, half = UiTheme.ShineCfg.HalfButton, zIndex = 2 }),
		}),
	}
	for i, t in props.tabs do
		children["Tab_" .. t.id] = e(Tab, {
			label = t.label,
			active = t.id == props.active,
			w = size.X,
			h = size.Y,
			gap = gap,
			vertical = vertical,
			position = if vertical then UDim2.fromOffset(0, (i - 1) * step) else UDim2.fromOffset((i - 1) * step, 0),
			onActivated = function()
				if props.onSelect then
					props.onSelect(t.id)
				end
			end,
		})
	end
	local n = #props.tabs
	return e("Frame", {
		Size = if vertical then UDim2.fromOffset(size.X, n * step - gap) else UDim2.fromOffset(n * step - gap, size.Y),
		Position = props.position,
		BackgroundTransparency = 1,
		ZIndex = props.zIndex,
	}, children)
end

return Tabs
