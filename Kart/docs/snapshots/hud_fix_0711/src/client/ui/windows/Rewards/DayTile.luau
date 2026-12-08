--!nonstrict
-- DayTile (ui-react 07.11, Rewards): one day of the 7-day calendar.
--   state "claimed" — darker plate + green check badge (pops in when just claimed)
--   state "today"   — bright plate, pulsing glow ring + breathing scale, TODAY tag; tap = claim
--   state "done"    — today, already claimed (check, no pulse)
--   state "future"  — dark veil + lock
-- Reward art: coins → NEED_ICON_Coins (stack of discs), case → CoinShop/CaseIcon. Day 7 (big) gets the BIG PRIZE ribbon.
-- Props: day (index), reward (DailyRewardsConfig entry), state, size (Vector2), justClaimed, onClaim, index (appear).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local CoinShopConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CoinShopConfig"))
local ui = script.Parent.Parent.Parent
local Style = require(ui.util.Style)
local useTheme = require(ui.hooks.useTheme)
local useFx = require(ui.hooks.useFx)
local useTween = require(ui.hooks.useTween)
local useHoverPress = require(ui.hooks.useHoverPress)
local StrokeText = require(ui.components.StrokeText)
local Dots = require(ui.components.Dots)
local Shine = require(ui.components.Shine)
local Badge = require(ui.components.Badge)
local CaseIcon = require(ui.windows.CoinShop.CaseIcon)

local e = React.createElement
local BLACK = Color3.new(0, 0, 0)

local function Coins(props)
	local s = props.size
	local kids = {}
	for i = 1, 3 do
		kids["C" .. i] = e("Frame", {
			Size = UDim2.fromOffset(s, s),
			Position = UDim2.new(0.5, (i - 2) * s * 0.42, 0.5, (i == 2 and -s * 0.18 or s * 0.08)),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.fromRGB(255, 205, 60),
			ZIndex = i == 2 and 3 or 2,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = Color3.fromRGB(110, 70, 10), Thickness = 3 }),
			Grad = e("UIGradient", { Color = UiTheme.Seq(UiTheme.Overlay), Rotation = 90 }),
		})
	end
	return e("Frame", { -- NEED_ICON_Coins: coin pile art
		Name = "NEED_ICON_Coins",
		Size = props.box,
		Position = props.position,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, kids)
end

local function Check(props)
	local pop, animPop = useTween(props.animate and 0 or 1)
	React.useEffect(function()
		if props.animate then
			animPop(1, 0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
		end
	end, {})
	local g = Style.Equipped
	return e("Frame", {
		Size = UDim2.fromOffset(62, 62),
		Position = props.position,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 8,
	}, {
		Scale = e("UIScale", { Scale = pop }),
		Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Fill = e("UIGradient", { Color = UiTheme.Seq(g.fill), Rotation = 90 }),
		Edge = e("UIStroke", { Color = g.edge, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Short = e("Frame", { -- the check mark: two white bars
			Size = UDim2.fromOffset(10, 22),
			Position = UDim2.fromOffset(21, 34),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = -45,
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 2,
		}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }), Edge = e("UIStroke", { Color = g.edge, Thickness = 1.5 }) }),
		Long = e("Frame", {
			Size = UDim2.fromOffset(10, 38),
			Position = UDim2.fromOffset(36, 29),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = 40,
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 2,
		}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }), Edge = e("UIStroke", { Color = g.edge, Thickness = 1.5 }) }),
	})
end

local function Glow(props)
	local pulse = useFx.pulse(0, 0.6, 1.2)
	return e("Frame", {
		Size = UDim2.new(1, 8, 1, 8),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 0,
		Interactable = false,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 26) }),
		Ring = e("UIStroke", { Color = props.color, Thickness = 7, Transparency = pulse, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
end

local function DayTile(props)
	local accent = useTheme().accent
	local size = props.size
	local st = props.state
	local today = st == "today"
	local r = props.reward
	local big = r.big == true
	local hover, events = useHoverPress({ hover = UiTheme.Motion.CardHoverScale, disabled = not today })
	local breathe = useFx.pulse(today and 1 or 1, today and 1.035 or 1, 1.2)
	local burst, animBurst = useTween(1)
	React.useEffect(function()
		if props.justClaimed then
			animBurst(1, 0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1.12)
		end
	end, { props.justClaimed })

	local fill = accent.Panel
	if st == "claimed" or st == "done" then
		fill = { accent.Panel[1]:Lerp(BLACK, 0.35), accent.Panel[3]:Lerp(BLACK, 0.5) }
	elseif st == "future" then
		fill = { accent.Panel[1]:Lerp(BLACK, 0.2), accent.Panel[3]:Lerp(BLACK, 0.3) }
	end

	local artY = big and 0.47 or 0.5
	local art
	local label
	if r.kind == "Coins" then
		local s = big and 92 or 58
		art = e(Coins, { size = s, box = UDim2.fromOffset(s * 2, s * 1.4), position = UDim2.fromScale(0.5, artY) })
		label = tostring(r.amount)
	else
		local c = CoinShopConfig.ById[r.caseId]
		local s = big and 200 or 104
		art = c and e(CaseIcon, {
			case = c,
			size = Vector2.new(s, s),
			position = UDim2.fromScale(0.5, artY),
			anchor = Vector2.new(0.5, 0.5),
			glyphSize = big and 76 or 42,
			zIndex = 2,
		}) or nil
		label = c and string.upper(c.name) or "CASE"
	end

	local hit = {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(size.X, size.Y),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		[React.Event.Activated] = function()
			if today and props.onClaim then
				props.onClaim()
			end
		end,
	}
	for k, v in events do
		hit[k] = v
	end
	return e("Frame", {
		Size = UDim2.fromOffset(size.X, size.Y),
		Position = props.position,
		BackgroundTransparency = 1,
		ZIndex = today and 3 or 2,
	}, {
		Body = e("TextButton", hit, {
			Scale = e("UIScale", {
				Scale = React.joinBindings({ h = hover, b = breathe, u = burst }):map(function(v)
					return v.h * v.b * v.u
				end),
			}),
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 22) }),
			Fill = e("UIGradient", { Color = UiTheme.Seq(fill), Rotation = 90 }),
			Edge = e("UIStroke", {
				Color = today and Color3.new(1, 1, 1) or accent.Edge,
				Thickness = today and 4 or 3,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Glow = today and e(Glow, { color = accent.Glow }) or nil,
			Dots = e(Dots, { tile = 120, corner = 22, zIndex = 0 }),
			Day = e(StrokeText, {
				text = "DAY " .. props.day,
				textSize = big and 40 or 28,
				color = today and Color3.new(1, 1, 1) or accent.Title,
				stroke = accent.Edge,
				thickness = 2.5,
				size = UDim2.new(1, 0, 0, 40),
				position = UDim2.fromOffset(0, big and 34 or 8),
				zIndex = 3,
			}),
			Art = art,
			Label = e(StrokeText, {
				text = label,
				textSize = big and 34 or 26,
				thickness = 2.5,
				stroke = accent.Edge,
				scaled = true,
				size = UDim2.new(1, -20, 0, big and 44 or 32),
				position = UDim2.new(0, 10, 1, big and -64 or -42),
				zIndex = 3,
			}),
			Shine = (today or big) and e(Shine, { corner = 22, half = UiTheme.ShineCfg.HalfCard, index = props.day, zIndex = 4 }) or nil,
			Veil = st == "future" and e("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = UiTheme.Color.InkDeep,
				BackgroundTransparency = 0.5,
				ZIndex = 6,
				Interactable = false,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, 22) }),
				Lock = e("ImageLabel", {
					Image = Style.Lock,
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(big and 72 or 50, big and 72 or 50),
					Position = UDim2.fromScale(0.5, artY),
					AnchorPoint = Vector2.new(0.5, 0.5),
				}),
			}) or nil,
			Check = (st == "claimed" or st == "done") and e(Check, {
				position = UDim2.new(1, -30, 0, 30),
				animate = props.justClaimed,
			}) or nil,
			Today = today and e(Badge, {
				kind = "tag",
				text = "TODAY",
				fill = accent.Pill,
				edge = accent.Edge,
				size = UDim2.fromOffset(100, 30),
				position = UDim2.new(1, 8, 0, -10),
				anchor = Vector2.new(1, 0),
				rotation = 6,
				textSize = 18,
				zIndex = 9,
			}) or nil,
			Big = big and e(Badge, {
				text = "BIG PRIZE",
				size = UDim2.fromOffset(170, 38),
				position = UDim2.new(0.5, 0, 0, 2),
				rotation = -4,
				textSize = 22,
				zIndex = 9,
			}) or nil,
		}),
	})
end

return DayTile
