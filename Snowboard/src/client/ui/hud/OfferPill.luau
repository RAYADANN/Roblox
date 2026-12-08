--!nonstrict
-- OfferPill (Snowboard ui, offers_onboarding 11.11): small Limited Offer plate in the lobby HUD, left column under the
-- tiles, while the offer runs (RunClient.OfferSecondsLeft > 0: not expired, board not owned). Board thumbnail + «LIMITED
-- OFFER» + live timer + «R$ 99». Tap → the Offer popup (WindowStore "Offer"). Epic-purple plate, edge breathing ~0.6 Hz
-- (the HUD's only idle-animated element besides PLAY, kept soft). Hidden when nothing to offer — no empty state.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Bridge = require(ui.Bridge)
local WindowStore = require(ui.WindowStore)
local Plate = require(ui.components.Plate)
local StrokeText = require(ui.components.StrokeText)
local BoardView = require(ui.components.BoardView)
local useClock = require(ui.hooks.useClock)
local useFx = require(ui.hooks.useFx)
local useAppear = require(ui.hooks.useAppear)

local e = React.createElement
local rgb = Color3.fromRGB
local A = Theme.Windows.Offer
local SIZE = Vector2.new(278, 92)

local function timeLeft(sec: number): string
	sec = math.max(0, math.floor(sec))
	return ("%02d:%02d:%02d"):format(sec // 3600, (sec % 3600) // 60, sec % 60)
end

local function OfferPill(props)
	useClock.use()
	local edgeT = useFx.pulse(0, 0.55, 1.7)
	local pop = useAppear(props.index or 8, { stagger = 0.05, base = 0.05 })
	local o = Bridge.Cfg.Economy.Robux.LimitedOffer
	local left = if o and Bridge.Run.OfferSecondsLeft then Bridge.Run.OfferSecondsLeft() else 0
	if left <= 0 then
		return nil
	end
	return e(Plate, {
		name = "OfferPill",
		size = UDim2.fromOffset(SIZE.X, SIZE.Y),
		position = props.position,
		anchor = Vector2.new(0, 0),
		fill = A.Pill,
		edge = A.Edge,
		thickness = 3,
		corner = 16,
		dots = 100,
		hover = 1.04,
		scale = pop:map(function(v)
			return math.max(0.01, v)
		end),
		onActivated = function()
			WindowStore.open("Offer")
		end,
	}, {
		Ring = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5, Interactable = false }, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 16) }),
			Stroke = e("UIStroke", { Color = rgb(255, 236, 120), Thickness = 3, Transparency = edgeT, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }),
		}),
		Board = e(BoardView, { id = o.Board, size = UDim2.fromOffset(96, 88), position = UDim2.fromOffset(2, 2), fill = 0.8, zIndex = 4 }),
		Title = e(StrokeText, {
			text = "LIMITED OFFER",
			textSize = 22,
			color = rgb(255, 236, 120),
			stroke = A.Edge,
			thickness = 2,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(176, 26),
			position = UDim2.fromOffset(98, 8),
			zIndex = 5,
		}),
		Time = e(StrokeText, {
			text = timeLeft(left),
			textSize = 32,
			color = rgb(255, 120, 120),
			stroke = rgb(60, 6, 20),
			thickness = 2.5,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(176, 34),
			position = UDim2.fromOffset(98, 32),
			zIndex = 5,
		}),
		-- v11: Robux icon (Theme.Img.Robux, as on the shop buttons) instead of a typed «R$»
		PriceIcon = e("ImageLabel", {
			Image = Theme.Img.Robux,
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromOffset(20, 20),
			Position = UDim2.fromOffset(98, 66),
			ZIndex = 5,
		}),
		Price = e(StrokeText, {
			text = ("%d  -%d%%"):format(o.PriceR, math.floor((1 - o.PriceR / ((Bridge.Cfg.Boards.ById[o.Board] or {}).PriceR or o.PriceR)) * 100 + 0.5)),
			textSize = 20,
			color = Color3.new(1, 1, 1),
			stroke = A.Edge,
			thickness = 2,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(152, 24),
			position = UDim2.fromOffset(122, 64),
			zIndex = 5,
		}),
	})
end

return OfferPill
