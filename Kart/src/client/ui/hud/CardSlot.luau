--!nonstrict
-- CardSlot (ui-hud 07.11, React version of Hud/CardSlot): the skill slot bottom-right — a rarity card (shop gradient of
-- the rarity, rarity rim — Mythic rainbow, dots, shine) with the turning 3D icon; rarity above, name below; roulette
-- through the deck while the server rolls (kart CardRolling / Hud.Roll); soft pulse + rarity glow while a card is
-- ready (the only idle element of the HUD); squash on every shot (KartInput.Fire); PC: «LMB» hint.
-- Touch: this slot IS the fire button (KartInput.FirePressed) and hides KartInput's own FIRE button (agreement with
-- coder-kart, docs/reports/ui.md).
-- Props: card, rolling, deck, touch, kartInput (nil in stories), dw, dh.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local ui = script.Parent.Parent
local HudTheme = require(ui.Parent:WaitForChild("Hud"):WaitForChild("Theme"))
local Style = require(ui.util.Style)
local FxClock = require(ui.util.FxClock)
local useTween = require(ui.hooks.useTween)
local useHoverPress = require(ui.hooks.useHoverPress)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local RarityFrame = require(ui.components.RarityFrame)
local HudBus = require(script.Parent.HudBus)
local CardIcon = require(script.Parent.CardIcon)
local S = require(script.Parent.HudStyle)

local e = React.createElement

-- idle: pulse + wobble + rarity glow (HudIcon attention), only while a card is ready
local function Idle(props)
	local w, set = React.useBinding(0)
	React.useEffect(function()
		local A = HudTheme.AT.Motion.ATTENTION
		return FxClock.add(function(now)
			set(now * A.speed)
		end)
	end, {})
	return props.render(w)
end

local function CardSlot(props)
	local d = props.touch and 120 or 112
	local rollCard, setRollCard = React.useState(nil :: string?)
	local roll = React.useRef({ on = false, ends = 0, final = nil, stop = nil })
	local pop, animPop = useTween(1)
	local squash, animSquash = useTween(1)
	local hov, events = useHoverPress({ disabled = not props.touch })

	local startRoll = React.useCallback(function(final: string?, time: number)
		local r = roll.current
		if r.on then
			return
		end
		local deck = props.deck
		if #deck == 0 then
			return
		end
		r.on, r.ends, r.final = true, os.clock() + time, final
		local i, step, nextAt = math.random(1, #deck), 0.05, 0
		r.stop = FxClock.add(function(now)
			if now >= r.ends - 0.06 then
				r.stop()
				r.on, r.stop = false, nil
				setRollCard(nil)
				animPop(1, 0.32, Enum.EasingStyle.Back, nil, 1.3)
				return
			end
			if now >= nextAt then
				i = i % #deck + 1
				setRollCard(deck[i])
				nextAt = now + step
				step = math.min(step * 1.18, 0.16)
			end
		end)
	end, { props.deck })

	React.useEffect(function()
		return function()
			if roll.current.stop then
				roll.current.stop()
			end
		end
	end, {})

	-- Hud.Roll(card): v1 roulette landing on `card`
	React.useEffect(function()
		return HudBus.on(function(kind, card, time)
			if kind == "roll" then
				startRoll(card, time or 0.8)
			end
		end)
	end, { startRoll })

	-- v2: the kart's CardRolling attribute spins until the server sets Card
	React.useEffect(function()
		local r = roll.current
		if props.rolling and not r.on then
			startRoll(nil, 30)
		elseif not props.rolling and r.on and r.ends - os.clock() > 1 then
			r.ends = os.clock()
		end
	end, { props.rolling })

	-- a new card lands: pop
	local firstCard = React.useRef(true)
	React.useEffect(function()
		if firstCard.current then
			firstCard.current = false
			return
		end
		if not roll.current.on then
			animPop(1, 0.32, Enum.EasingStyle.Back, nil, 1.3)
		end
	end, { props.card })

	-- shots squash the slot; touch: hide KartInput's FIRE (our slot replaces it)
	React.useEffect(function()
		local ki = props.kartInput
		if not (ki and ki.Fire) then
			return nil
		end
		local c = ki.Fire.Event:Connect(function()
			animSquash(1, 0.22, Enum.EasingStyle.Back, nil, 0.9)
		end)
		return function()
			c:Disconnect()
		end
	end, { props.kartInput })
	React.useEffect(function()
		local ki = props.kartInput
		if props.touch and ki and ki.TouchGui then
			local f = ki.TouchGui:FindFirstChild("Fire")
			if f and f:IsA("GuiObject") then
				f.Visible = false
			end
		end
	end)

	local rolling = rollCard ~= nil
	local shown = rolling and rollCard or props.card
	local info = shown ~= "" and HudTheme.Card(shown) or nil
	local rarity = info and info.Rarity or "Common"
	local ready = not rolling and props.card ~= "" and info ~= nil

	local function tile(w)
		local A = HudTheme.AT.Motion.ATTENTION
		return e("Frame", {
			Name = "Card",
			Size = UDim2.fromOffset(d, d),
			Position = UDim2.new(1, -22, 1, -34),
			AnchorPoint = Vector2.new(1, 1),
			BackgroundTransparency = 1,
		}, {
			Hover = e("UIScale", { Scale = hov }),
			Glow = ready and e("Frame", {
				Size = UDim2.new(1, 20, 1, 20),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = info.Color,
				BackgroundTransparency = w and w:map(function(v)
					return 0.5 + 0.4 * (1 - (0.5 + 0.5 * math.sin(v * 0.5)))
				end) or 1,
				ZIndex = 0,
			}, { Corner = e("UICorner", { CornerRadius = UDim.new(0, 22) }) }) or nil,
			Ring = e(Plate, {
				size = UDim2.fromScale(1, 1),
				position = UDim2.fromScale(0.5, 0.5),
				anchor = Vector2.new(0.5, 0.5),
				fill = info and Style.RarityFill(rarity) or S.Dark.fill,
				corner = 18,
				dots = 100,
				shine = ready,
				scale = React.joinBindings(w and { p = pop, s = squash, w = w } or { p = pop, s = squash }):map(function(v)
					local idle = 1
					if v.w then
						idle = 1 + A.pulse * 0.4 * (0.5 + 0.5 * math.sin(v.w * 0.5))
					end
					return v.p * v.s * idle
				end),
				rotationDeg = (ready and w) and w:map(function(v)
					return A.wobbleDeg * 0.3 * math.sin(v * 0.42)
				end) or 0,
				zIndex = 1,
			}, {
				Rim = info and e(RarityFrame, { rarity = rarity, thickness = 3.5 }) or e("UIStroke", { Color = S.Ink, Thickness = 3 }),
				Face = e("Frame", {
					Size = UDim2.new(1, -20, 1, -20),
					Position = UDim2.fromScale(0.5, 0.5),
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = Color3.new(1, 1, 1),
					ZIndex = 3,
				}, {
					Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
					Shade = e("UIGradient", { Rotation = 90, Color = UiTheme.Seq({ Color3.fromRGB(70, 84, 140), Color3.fromRGB(16, 22, 50) }) }),
					Edge = e("UIStroke", { Color = S.Ink, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
					Icon = info and e(CardIcon, {
						card = shown,
						size = UDim2.fromScale(0.94, 0.94),
						position = UDim2.fromScale(0.5, 0.5),
						anchor = Vector2.new(0.5, 0.5),
						spin = not rolling and 40 or nil,
						zIndex = 4,
					}) or e(StrokeText, { text = "?", textSize = 56, color = S.Muted, thickness = 3, zIndex = 4 }),
				}),
			}),
			Rarity = (info and not rolling) and e(StrokeText, {
				text = string.upper(Style.RarityName(rarity)),
				textSize = 16,
				scaled = true,
				thickness = 2,
				color = info.Color:Lerp(Color3.new(1, 1, 1), 0.2),
				size = UDim2.new(1, 40, 0, 20),
				position = UDim2.new(0.5, 0, 0, -6),
				anchor = Vector2.new(0.5, 1),
				zIndex = 6,
			}) or nil,
			Name = (info and not rolling) and e(StrokeText, {
				text = string.upper(info.Name),
				textSize = 20,
				scaled = true,
				thickness = 2,
				size = UDim2.new(1, 60, 0, 26),
				position = UDim2.new(0.5, 0, 1, 6),
				anchor = Vector2.new(0.5, 0),
				zIndex = 6,
			}) or nil,
			Hint = (ready and not props.touch) and e(Plate, {
				size = UDim2.fromOffset(48, 24),
				position = UDim2.fromOffset(-12, -8),
				fill = S.Dark.fill,
				edge = S.Ink,
				thickness = 2,
				corner = 8,
				dots = false,
				zIndex = 7,
			}, {
				T = e(StrokeText, { text = "LMB", textSize = 16, thickness = 1.5, zIndex = 3 }),
			}) or nil,
			Tap = props.touch and e("TextButton", (function()
				local p = {
					Text = "",
					BackgroundTransparency = 1,
					AutoButtonColor = false,
					Size = UDim2.new(1, 24, 1, 24),
					Position = UDim2.fromOffset(-12, -12),
					ZIndex = 10,
					[React.Event.InputBegan] = function(rbx, i)
						if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
							local ki = props.kartInput
							if ki and ki.FirePressed then
								ki.FirePressed()
							end
						end
						events[React.Event.InputBegan](rbx, i)
					end,
				}
				for k, v in events do
					if p[k] == nil then
						p[k] = v
					end
				end
				return p
			end)()) or nil,
		})
	end

	if ready then
		return e(Idle, { render = tile })
	end
	return tile(nil)
end

return CardSlot
