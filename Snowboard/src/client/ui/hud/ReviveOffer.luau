--!nonstrict
-- ReviveOffer (Snowboard ui v4, 10.11; GDD «Объём недели»: возрождение 9 Robux — продолжить с места краха). Crash screen.
-- RunClient.ReviveOffered({price, seconds, expiresAt (os.clock), token}) → a big green button at the BOTTOM centre (the
-- ragdoll in the middle stays free): «REVIVE [R$] 9» (price 0 = token → «FREE REVIVE»), a draining timer bar
-- (~6 s, accent → warning in the last 2 s) with the seconds, «No thanks» under it (→ DeclineRevive, results at once).
-- Press → RunClient.Revive() (Robux prompt / token / Studio free) → «WAIT...» until ReviveEnded. Hidden on ReviveEnded
-- (Revived / Expired / Declined / Failed / Cancelled) or when the phase leaves Crashed.
-- Motion: pop 0.6 → 1 (Back 0.3 s), idle pulse 1 Hz on the button (the one main action), out 0.15 s.
-- Props: dw, dh (HUD design size), touch.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Bridge = require(ui.Bridge)
local FxClock = require(ui.util.FxClock)
local useSignal = require(ui.hooks.useSignal)
local useTween = require(ui.hooks.useTween)
local useFx = require(ui.hooks.useFx)
local StrokeText = require(ui.components.StrokeText)
local ActionButton = require(ui.components.ActionButton)
local HudConfig = require(script.Parent.HudConfig)

local e = React.createElement
local R = Theme.Ride
local W, BH = 380, 100

local function Label(props)
	local free = props.price <= 0
	local kids = {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		A = e(StrokeText, {
			text = if props.waiting then "WAIT..." elseif free then "FREE REVIVE" else "REVIVE",
			textSize = 46,
			thickness = 3,
			stroke = Theme.Button.Buy.TextStroke,
			autoX = true,
			size = UDim2.new(0, 0, 1, 0),
			layoutOrder = 1,
		}),
	}
	if not free and not props.waiting then
		kids.Icon = e("ImageLabel", { Image = Theme.Img.Robux, BackgroundTransparency = 1, Size = UDim2.fromOffset(38, 38), LayoutOrder = 2 })
		kids.P = e(StrokeText, {
			text = tostring(props.price),
			textSize = 46,
			thickness = 3,
			stroke = Theme.Button.Buy.TextStroke,
			autoX = true,
			size = UDim2.new(0, 0, 1, 0),
			layoutOrder = 3,
		})
	end
	return e("Frame", { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, LayoutOrder = 1 }, kids)
end

local function Offer(props)
	local o = props.offer
	local pop, animPop = useTween(0.6)
	local fade, animFade = useTween(0)
	local left, setLeft = React.useBinding(1)
	local secs, setSecs = React.useState(math.ceil(o.seconds or 6))
	local pulse = useFx.pulse(0.97, 1.03, 1)
	React.useEffect(function()
		animPop(1, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0.6)
		animFade(1, 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0)
		local total = math.max(0.1, o.seconds or 6)
		local last = -1
		return FxClock.add(function(now)
			local rest = math.max(0, (o.expiresAt or (now + total)) - now)
			setLeft(rest / total)
			local s = math.ceil(rest)
			if s ~= last then
				last = s
				setSecs(s)
			end
		end)
	end, { o.expiresAt })
	React.useEffect(function()
		if props.closing then
			animFade(0, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			animPop(0.9, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end, { props.closing })

	local urgent = secs <= 2
	return e("CanvasGroup", {
		Name = "ReviveOffer",
		Size = UDim2.fromOffset(W + 40, 190),
		Position = UDim2.fromOffset(props.dw / 2, props.dh - 26),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
		GroupTransparency = fade:map(function(f)
			return 1 - f
		end),
		ZIndex = 40,
	}, {
		Scale = e("UIScale", { Scale = pop }),
		Title = HudConfig.ReviveTitle and e(StrokeText, {
			text = "KEEP RIDING FROM HERE?",
			textSize = 22,
			thickness = 2,
			stroke = R.Ink,
			size = UDim2.fromOffset(W, 26),
			position = UDim2.fromOffset(20, 0),
		}) or nil,
		Btn = e("Frame", { Size = UDim2.fromOffset(W, BH), Position = UDim2.fromOffset(20 + W / 2, 30 + BH / 2), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 }, {
			Scale = e("UIScale", { Scale = props.waiting and 1 or pulse }),
			B = e(ActionButton, {
				look = "buy",
				text = "",
				size = UDim2.fromOffset(W, BH),
				position = UDim2.fromScale(0.5, 0.5),
				corner = 24,
				shine = not props.waiting,
				disabled = props.waiting,
				icon = e(Label, { price = o.price or 0, waiting = props.waiting }),
				onActivated = props.onRevive,
			}),
		}),
		Track = e("Frame", {
			Size = UDim2.fromOffset(W - 60, 12),
			Position = UDim2.fromOffset(20, 30 + BH + 12),
			BackgroundColor3 = R.Panel,
			BackgroundTransparency = R.PanelT,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = R.Ink, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			Fill = e("Frame", {
				Size = left:map(function(v)
					return UDim2.new(v, 0, 1, 0)
				end),
				BackgroundColor3 = if urgent then R.Warn else R.Accent,
				BorderSizePixel = 0,
			}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
		}),
		Secs = e(StrokeText, {
			text = tostring(secs),
			textSize = 28,
			thickness = 2.5,
			color = if urgent then R.Warn else R.Text,
			stroke = R.Ink,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(50, 30),
			position = UDim2.fromOffset(20 + W - 50, 30 + BH + 3),
		}),
		No = e("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(200, 34),
			Position = UDim2.fromOffset(20 + W / 2, 30 + BH + 46),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Visible = not props.waiting,
			[React.Event.Activated] = props.onDecline,
		}, {
			T = e(StrokeText, { text = "NO THANKS", textSize = 22, color = R.Muted, thickness = 2, stroke = R.Ink }),
		}),
	})
end

local function ReviveOffer(props)
	local offer, setOffer = React.useState(nil)
	local waiting, setWaiting = React.useState(false)
	local closing, setClosing = React.useState(false)
	local function hide()
		setClosing(true)
		task.delay(0.16, function()
			setOffer(nil)
			setClosing(false)
			setWaiting(false)
		end)
	end
	useSignal(Bridge.Run.ReviveOffered, function(info)
		setClosing(false)
		setWaiting(false)
		setOffer(info)
	end)
	useSignal(Bridge.Run.ReviveEnded, function()
		hide()
	end)
	useSignal(Bridge.Run.PhaseChanged, function(p)
		if p ~= "Crashed" then
			setOffer(nil)
		end
	end)
	if not offer then
		return nil
	end
	return e(Offer, {
		key = tostring(offer.expiresAt),
		offer = offer,
		waiting = waiting,
		closing = closing,
		dw = props.dw,
		dh = props.dh,
		onRevive = function()
			if waiting then
				return
			end
			local ok = Bridge.Run.Revive and Bridge.Run.Revive()
			if ok ~= false then
				setWaiting(true)
			end
		end,
		onDecline = function()
			if Bridge.Run.DeclineRevive then
				Bridge.Run.DeclineRevive()
			end
		end,
	})
end

return ReviveOffer
