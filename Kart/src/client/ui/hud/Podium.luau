--!nonstrict
-- Podium (ui-hud 07.11, React version of Hud/Podium): end of match (MatchPhase == "Podium"). Screen dim with the big
-- crawling dots (as a shop window), a MATCH RESULTS window in the shop style; pedestals 3 → 2 → 1 rise in turn
-- (Back), head-shots pop on top, crown on #1, name + KO + bucks; my line at the bottom; paper confetti when #1 lands.
-- Props: entries (best first: { name, display, kills, bucks, color }), myPlace, myKills, myBucks, dw, dh, tier.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local ui = script.Parent.Parent
local FxClock = require(ui.util.FxClock)
local useTween = require(ui.hooks.useTween)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local Dots = require(ui.components.Dots)
local Avatar = require(script.Parent.Avatar)
local S = require(script.Parent.HudStyle)

local e = React.createElement

local WIN_W, WIN_H = 660, 470
local HEIGHT = { 150, 112, 86 }
local X = { 0, -175, 175 }
local W = 150
local STAGE_H = 300
local FRAC = { phone = { 0.92, 0.88 }, tablet = { 0.76, 0.84 }, desktop = { 0.6, 0.8 } }

local function Pedestal(props)
	local place, en = props.place, props.entry
	local look = S.Place[place]
	local delay = (3 - place) * 0.35 + 0.2
	local rise, animRise = useTween(0)
	local head, animHead = useTween(0)
	React.useEffect(function()
		animRise(1, 0.45, Enum.EasingStyle.Back, nil, 0, delay, function()
			animHead(1, 0.35, Enum.EasingStyle.Back, nil, 0, 0.05)
			if place == 1 and props.onFirst then
				props.onFirst()
			end
		end)
	end, {})
	local h = HEIGHT[place]
	return e("Frame", {
		Size = UDim2.fromOffset(W, STAGE_H),
		Position = UDim2.new(0.5, X[place], 1, 0),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, {
		Block = e(Plate, {
			size = UDim2.fromOffset(W, h),
			position = rise:map(function(v)
				return UDim2.new(0, 0, 1, h - 2 * h * v) -- from hidden under the stage to standing on it
			end),
			fill = look.fill,
			edge = look.edge,
			thickness = 3,
			corner = 10,
			dots = 100,
			shine = place == 1,
		}, {
			N = e(StrokeText, {
				text = tostring(place), textSize = 56, scaled = true, thickness = 4, stroke = look.edge,
				size = UDim2.new(1, 0, 0, math.min(60, h - 40)), position = UDim2.fromOffset(0, 3), zIndex = 3,
			}),
			Stats = e(Plate, {
				size = UDim2.new(1, -14, 0, 30),
				position = UDim2.new(0, 7, 1, -36),
				fill = S.Dark.fill,
				bgT = 0.1,
				edge = S.Ink,
				thickness = 2,
				corner = 8,
				dots = false,
				zIndex = 3,
			}, {
				List = e("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 4),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
				K = e(StrokeText, { text = tostring(en.kills or 0) .. " KO", textSize = 16, thickness = 1.5, autoX = true, size = UDim2.fromOffset(0, 30), layoutOrder = 1, zIndex = 4 }),
				Cash = e("ImageLabel", { Image = S.Img.Money, BackgroundTransparency = 1, Size = UDim2.fromOffset(24, 24), LayoutOrder = 2, ZIndex = 4 }),
				C = e(StrokeText, { text = tostring(en.bucks or 0), textSize = 16, thickness = 1.5, color = S.Money.text, stroke = S.Money.stroke, autoX = true, size = UDim2.fromOffset(0, 30), layoutOrder = 3, zIndex = 4 }),
			}),
		}),
		Head = e("Frame", {
			Size = UDim2.fromOffset(W, 120),
			Position = UDim2.new(0, 0, 1, -h - 120),
			BackgroundTransparency = 1,
			Visible = head:map(function(v)
				return v > 0.01
			end),
		}, {
			Scale = e("UIScale", { Scale = head:map(function(v)
				return 1.7 - 0.7 * v
			end) }),
			Ring = e(Plate, {
				size = UDim2.fromOffset(84, 84),
				position = UDim2.new(0.5, 0, 0, 2),
				anchor = Vector2.new(0.5, 0),
				fill = look.fill,
				edge = look.edge,
				thickness = 3,
				corner = 14,
				dots = 80,
			}, {
				Av = e(Avatar, { name = en.name, display = en.display, color = en.color, face = en.face, size = 72, zIndex = 3 }),
			}),
			Crown = place == 1 and e("ImageLabel", {
				Image = S.Img.Crown,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(40, 40),
				Position = UDim2.new(0.5, 30, 0, -14),
				AnchorPoint = Vector2.new(0.5, 0),
				Rotation = 16,
				ZIndex = 5,
			}) or nil,
			Name = e(StrokeText, {
				text = tostring(en.display or "?"), textSize = 20, scaled = true, thickness = 2,
				size = UDim2.new(1, 20, 0, 28), position = UDim2.new(0, -10, 0, 90), zIndex = 5,
			}),
		}),
	})
end

-- 40 paper pieces falling over the screen, all on one FxClock job, unmounted after 4 s
local function Confetti()
	local refs = React.useRef({})
	local data = React.useMemo(function()
		local d = {}
		for i = 1, 40 do
			d[i] = {
				x = math.random(), dx = math.random(-10, 10) / 100, r0 = math.random(0, 360), dr = math.random(-540, 540),
				t = 2.2 + math.random() * 1.6, delay = math.random() * 0.8,
				w = math.random(10, 16), h = math.random(16, 24), color = S.Confetti[i % #S.Confetti + 1],
			}
		end
		return d
	end, {})
	React.useEffect(function()
		local t0 = os.clock()
		return FxClock.add(function(now)
			for i, p in data do
				local f = refs.current[i]
				if f then
					local k = math.clamp((now - t0 - p.delay) / p.t, 0, 1)
					local ease = k * k
					f.Position = UDim2.new(p.x + p.dx * ease, 0, -0.05 + 1.15 * ease, 0)
					f.Rotation = p.r0 + p.dr * ease
					f.Visible = k > 0 and k < 1
				end
			end
		end)
	end, {})
	local kids = {}
	for i, p in data do
		kids["C" .. i] = e("Frame", {
			ref = function(rbx)
				refs.current[i] = rbx
			end,
			Size = UDim2.fromOffset(p.w, p.h),
			BackgroundColor3 = p.color,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 30,
		})
	end
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 30, Interactable = false }, kids)
end

local function Podium(props)
	local open, animOpen = useTween(0)
	local fade, animFade = useTween(0)
	local confetti, setConfetti = React.useState(false)
	React.useEffect(function()
		animOpen(1, 0.34, Enum.EasingStyle.Back, nil, 0.6)
		animFade(1, 0.22, nil, nil, 0)
	end, {})
	React.useEffect(function()
		if not confetti then
			return nil
		end
		local alive = true
		task.delay(4.2, function()
			if alive then
				setConfetti(false)
			end
		end)
		return function()
			alive = false
		end
	end, { confetti })
	local f = FRAC[props.tier or "desktop"] or FRAC.desktop
	local fit = math.min(props.dw * f[1] / WIN_W, props.dh * f[2] / WIN_H, 1)
	local pedestals = {}
	for _, place in { 3, 2, 1 } do
		local en = props.entries[place]
		if en then
			pedestals["P" .. place] = e(Pedestal, {
				place = place,
				entry = en,
				onFirst = function()
					setConfetti(true)
				end,
			})
		end
	end
	local mine = nil
	if props.myPlace then
		local look = S.Place[props.myPlace]
		local line = ("YOU #%d   ·   %d KO   ·   +%d bucks banked"):format(props.myPlace, props.myKills or 0, props.myBucks or 0)
		mine = e(Plate, {
			size = UDim2.fromOffset(S.TextWidth(line, 20) + 40, 42),
			position = UDim2.new(0.5, 0, 1, -14),
			anchor = Vector2.new(0.5, 1),
			fill = look and look.fill or S.Dark.fill,
			edge = look and look.edge or S.Ink,
			thickness = 2.5,
			corner = 12,
			dots = 80,
			zIndex = 4,
		}, {
			T = e(StrokeText, {
				text = line,
				textSize = 20, thickness = 2, stroke = look and look.edge or S.Ink, size = UDim2.fromScale(1, 1), zIndex = 3,
			}),
		})
	end
	return e("Frame", { Name = "Podium", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 40 }, {
		Dim = e("CanvasGroup", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = UiTheme.Color.InkDeep,
			BackgroundTransparency = UiTheme.Alpha.Dim,
			GroupTransparency = fade:map(function(v)
				return 1 - v
			end),
			ZIndex = 1,
		}, {
			Dots = e(Dots, { tile = 180, transparency = UiTheme.Alpha.DotsDim, speed = UiTheme.DotsCfg.Speed, animate = true }),
		}),
		Win = e(Plate, {
			size = UDim2.fromOffset(WIN_W, WIN_H),
			position = UDim2.fromScale(0.5, 0.5),
			anchor = Vector2.new(0.5, 0.5),
			fill = UiTheme.Windows.RobuxShop.Panel,
			edge = UiTheme.Windows.RobuxShop.Edge,
			thickness = 4,
			corner = 22,
			dots = 140,
			scale = open:map(function(v)
				return fit * v
			end),
			zIndex = 2,
		}, {
			Title = e(StrokeText, {
				text = "MATCH RESULTS", textSize = 48, thickness = 3.5, stroke = UiTheme.Windows.RobuxShop.Edge,
				size = UDim2.new(1, 0, 0, 60), position = UDim2.fromOffset(0, 10), zIndex = 4,
			}),
			Stage = e("Frame", {
				Size = UDim2.fromOffset(WIN_W - 40, STAGE_H),
				Position = UDim2.new(0.5, 0, 1, -66),
				AnchorPoint = Vector2.new(0.5, 1),
				BackgroundTransparency = 1,
				ZIndex = 3,
			}, pedestals),
			Mine = mine,
		}),
		Confetti = confetti and e(Confetti) or nil,
	})
end

return Podium
