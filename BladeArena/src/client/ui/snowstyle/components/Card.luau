--!nonstrict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/components/Card.luau, unchanged.
-- Card (ui-react 07.11): a rarity card — gradient by rarity (light → colour → dark), dark rim (Mythic: turning
-- rainbow), crawling dots, shine, hover 1.03 / press / release. The card sits in a SHELL with `margin` px of room on
-- every side, so the hover scale and the equipped glow never get clipped by a ScrollingFrame / CanvasGroup.
-- Appears with useAppear(index): fade + rise 24 px + scale 0.88 → 1 (Back), staggered.
-- still = true: no entrance (no fade, no rise, no scale-in). Shop item cards use this — they must not move.
-- dotsTile: crawling-dot step in design px (default 120). Shop items pass a step larger than the window dim (140).
-- Props: size (Vector2 body px), margin (default 12), rarity, owned (false → dark veil + lock), equipped (glow ring
-- pulsing in Style.Equipped + EQUIPPED tag), selected (white ring), index (appear order), appearKey (re-run appear),
-- fade (binding 0..1 from the Window: closing fades cards), onActivated, layoutOrder, position, corner (16),
-- children = card content (drawn above the fill, below the veil).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(script.Parent.Parent.Theme)
local Style = require(script.Parent.Parent.util.Style)
local useHoverPress = require(script.Parent.Parent.hooks.useHoverPress)
local useAppear = require(script.Parent.Parent.hooks.useAppear)
local useFx = require(script.Parent.Parent.hooks.useFx)
local RarityFrame = require(script.Parent.RarityFrame)
local Dots = require(script.Parent.Dots)
local Shine = require(script.Parent.Shine)
local Badge = require(script.Parent.Badge)

local e = React.createElement

local function Glow(props)
	local pulse = useFx.pulse(0, 0.55, 1.6)
	return e("Frame", {
		Size = UDim2.new(1, 4, 1, 4),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 0,
		Interactable = false,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, props.corner + 2) }),
		Ring = e("UIStroke", { Color = props.color, Thickness = 5, Transparency = pulse, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
end

local function Card(props)
	local size = props.size or Vector2.new(190, 250)
	local margin = props.margin or 12
	local corner = props.corner or 16
	local rarity = props.rarity or "Common"
	local hover, events = useHoverPress({ hover = UiTheme.Motion.CardHoverScale })
	local appear = useAppear(props.index or 1, { key = props.appearKey })
	local fade = props.fade

	local still = props.still == true
	local groupT = if still
		then (if fade then fade:map(function(f) return 1 - f end) else 0)
		elseif fade
		then React.joinBindings({ a = appear, f = fade }):map(function(v)
			return 1 - math.clamp(v.a, 0, 1) * v.f
		end)
		else appear:map(function(a)
			return 1 - math.clamp(a, 0, 1)
		end)
	local scale = if still
		then hover
		else React.joinBindings({ h = hover, a = appear }):map(function(v)
			return v.h * (0.88 + 0.12 * v.a)
		end)

	local hit = {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(size.X, size.Y),
		Position = if still
			then UDim2.fromScale(0.5, 0.5)
			else appear:map(function(a)
				return UDim2.new(0.5, 0, 0.5, (1 - a) * 24)
			end),
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = 2,
		[React.Event.Activated] = function()
			if props.onActivated then
				props.onActivated()
			end
		end,
	}
	for k, v in events do
		hit[k] = v
	end

	return e("CanvasGroup", {
		Size = UDim2.fromOffset(size.X + margin * 2, size.Y + margin * 2),
		Position = props.position,
		BackgroundTransparency = 1,
		GroupTransparency = groupT,
		LayoutOrder = props.layoutOrder,
	}, {
		Body = e("TextButton", hit, {
			Scale = e("UIScale", { Scale = scale }),
			Corner = e("UICorner", { CornerRadius = UDim.new(0, corner) }),
			Fill = e("UIGradient", { Color = UiTheme.Seq(Style.RarityFill(rarity)), Rotation = 90 }),
			Rim = e(RarityFrame, { rarity = rarity, thickness = 3 }),
			Dots = e(Dots, { tile = props.dotsTile or 120, corner = corner, zIndex = 0 }),
			Content = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, props.children),
			Shine = e(Shine, { corner = corner, half = UiTheme.ShineCfg.HalfCard, index = props.index, pause = 2, zIndex = 3 }),
			Veil = props.owned == false and e("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.fromRGB(10, 12, 30),
				BackgroundTransparency = 0.45,
				ZIndex = 4,
				Interactable = false,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, corner) }),
				Lock = e("ImageLabel", {
					Image = Style.Lock,
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(54, 54),
					Position = UDim2.new(0.5, 0, 0, props.lockY or 82),
					AnchorPoint = Vector2.new(0.5, 0.5),
				}),
			}) or nil,
			Glow = props.equipped and e(Glow, { corner = corner, color = Style.Equipped.glow }) or nil,
			EquippedRing = props.equipped and e("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				ZIndex = 5,
				Interactable = false,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, corner) }),
				Ring = e("UIStroke", { Color = Style.Equipped.glow, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			}) or nil,
			Tag = props.equipped and e(Badge, {
				kind = "tag",
				text = "EQUIPPED",
				size = UDim2.fromOffset(math.min(104, size.X - 20), 24),
				position = UDim2.fromOffset(8, -8),
				anchor = Vector2.new(0, 0),
				rotation = -4,
				textSize = 15,
				zIndex = 8,
			}) or nil,
			Selected = props.selected and e("Frame", {
				Size = UDim2.new(1, 6, 1, 6),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				ZIndex = 7,
				Interactable = false,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, corner + 3) }),
				Ring = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			}) or nil,
		}),
	})
end

return Card
