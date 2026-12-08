--!nonstrict
-- Offer (Snowboard ui, offers_onboarding 11.11 — Daniil 19:39 «эпичную доску за Robux недорого, но временно — сутки»):
-- the Limited Offer popup. Opens once after the player's first finished run (UiRoot, profile flag OfferSeen) and from the
-- lobby HUD pill (hud/OfferPill). One main action: BUY R$ 99. Exit: NO THANKS or X.
--   left  — the board big, spinning (BoardView spin), Epic glow, rarity plate under it
--   right — name, «yours forever», live ENDS IN timer (server end time: Store.Data.offerEndsAt), struck 199 + −50 %, BUY
-- Data: EconomyConfig.Robux.LimitedOffer (Board, PriceR), BoardConfig (name, rarity, regular PriceR), RunClient
-- OfferSecondsLeft / BuyOffer. Closes itself when the offer is gone (bought → OWNED, or the timer ran out).
-- Phone (Theme.Tier "phone"): own fit 1000 × 620 → ×0.63 on 844 × 390 (BUY 90 design px ≈ 57 px).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent -- init.luau: script = windows.Offer
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local Window = require(ui.components.Window)
local StrokeText = require(ui.components.StrokeText)
local BoardView = require(ui.components.BoardView)
local RarityPlate = require(ui.components.RarityPlate)
local Badge = require(ui.components.Badge)
local useWindows = require(ui.hooks.useWindows)
local useStore = require(ui.hooks.useStore)
local useClock = require(ui.hooks.useClock)
local useFx = require(ui.hooks.useFx)
local P = require(ui.windows.Shop.Parts)

local e = React.createElement
local rgb = Color3.fromRGB
local A = Theme.Windows.Offer
local PHONE_FIT = Vector2.new(1000, 620)

local function Timer()
	useClock.use()
	local left = Bridge.Run.OfferSecondsLeft()
	return e("Frame", {
		Size = UDim2.fromOffset(440, 104),
		Position = UDim2.fromOffset(520, 248),
		BackgroundColor3 = rgb(20, 8, 40),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 18) }),
		Edge = e("UIStroke", { Color = rgb(255, 110, 110), Thickness = 3, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Label = e(StrokeText, { text = "ENDS IN", textSize = 26, color = rgb(255, 200, 200), thickness = 2, size = UDim2.new(1, 0, 0, 30), position = UDim2.fromOffset(0, 8) }),
		Time = e(StrokeText, { text = P.timeLeft(left), textSize = 56, color = rgb(255, 92, 92), stroke = rgb(60, 6, 20), thickness = 3, size = UDim2.new(1, 0, 0, 60), position = UDim2.fromOffset(0, 38) }),
	})
end

local function Body(props)
	local o = Bridge.Cfg.Economy.Robux.LimitedOffer
	local b = o and Bridge.Cfg.Boards.ById[o.Board]
	local glow = useFx.pulse(0.15, 0.45, 1.6)
	if not b then
		return nil
	end
	local value = b.PriceR or o.PriceR
	local save = math.max(0, math.floor((1 - o.PriceR / value) * 100 + 0.5))
	return e(React.Fragment, nil, {
		Glow = e("ImageLabel", {
			Image = "rbxassetid://243664672",
			BackgroundTransparency = 1,
			ImageColor3 = Theme.Rarity.Epic.Color:Lerp(Color3.new(1, 1, 1), 0.35),
			ImageTransparency = glow,
			Size = UDim2.fromOffset(560, 520),
			Position = UDim2.fromOffset(-20, 90),
			ZIndex = 1,
		}),
		Board = e(BoardView, { id = o.Board, size = UDim2.fromOffset(460, 430), position = UDim2.fromOffset(30, 120), spin = 40, fill = 0.72, zIndex = 2 }),
		Rarity = e(RarityPlate, { rarity = b.Rarity, size = UDim2.fromOffset(170, 40), position = UDim2.fromOffset(260, 580), anchor = Vector2.new(0.5, 0.5), textSize = 26, zIndex = 4 }),
		Ribbon = e(Badge, { text = "24H ONLY!", size = UDim2.fromOffset(170, 40), position = UDim2.fromOffset(700, 44), rotation = 6, textSize = 24, zIndex = 6 }), -- ui-phone-audit: was (870, 70) — under the X
		Name = e(StrokeText, {
			text = string.upper(b.Name),
			textSize = 62,
			color = Color3.new(1, 1, 1),
			gradient = Theme.Seq({ rgb(255, 255, 255), A.Title }),
			stroke = A.Edge,
			thickness = 3.5,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(440, 70),
			position = UDim2.fromOffset(520, 120),
			zIndex = 4,
		}),
		Sub = e(StrokeText, {
			text = string.upper(b.Rarity) .. " BOARD - yours forever",
			textSize = 28,
			color = rgb(255, 236, 120),
			stroke = A.Edge,
			thickness = 2.5,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(440, 34),
			position = UDim2.fromOffset(522, 192),
			zIndex = 4,
		}),
		Timer = e(Timer),
		Buy = e(P.Offer, {
			price = o.PriceR,
			value = value,
			save = save,
			size = Vector2.new(440, 92),
			position = UDim2.fromOffset(960, 556),
			shine = true,
			zIndex = 5,
			onBuy = function()
				Bridge.Run.BuyOffer()
			end,
		}),
		NoThanks = e("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(240, 52),
			Position = UDim2.fromOffset(740, 596),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 5,
			[React.Event.Activated] = props.onNo,
		}, {
			T = e(StrokeText, { text = "NO THANKS", textSize = 26, color = rgb(200, 190, 225), stroke = A.Edge, thickness = 2, zIndex = 6 }),
		}),
	})
end

local function Offer(props)
	local windows = useWindows()
	local data = useStore()
	local now = useClock.use()
	local phone, setPhone = React.useState(nil)
	local left = if Bridge.Run.OfferSecondsLeft then Bridge.Run.OfferSecondsLeft() else 0
	local gone = data ~= nil and left <= 0
	React.useEffect(function()
		if gone and props.visible ~= false then
			windows.close("Offer") -- bought (board owned) or the 24 h ran out
		end
		return nil
	end, { gone, now })
	local close = function()
		windows.close("Offer")
	end
	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		[React.Change.AbsoluteSize] = function(rbx)
			setPhone(Theme.Tier(rbx.AbsoluteSize) == "phone")
		end,
		ref = function(rbx)
			if rbx and rbx.AbsoluteSize.X > 0 then
				task.defer(setPhone, Theme.Tier(rbx.AbsoluteSize) == "phone")
			end
		end,
	}, {
		Window = phone ~= nil and e(Window, {
			id = "Offer",
			title = "LIMITED OFFER",
			icon = Theme.Img.Gift,
			headerSize = 50,
			fit = if phone then PHONE_FIT else nil,
			visible = props.visible,
			onClosed = props.onClosed,
			onClose = close,
		}, {
			Body = e(Body, { onNo = close }),
		}) or nil,
	})
end

return Offer
