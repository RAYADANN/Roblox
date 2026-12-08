--!nonstrict
-- Words (ui-hud 07.11, React version of the old Hud centre words): big centre words — Flash («KART ARENA», winner),
-- Count (3-2-1-GO!), Hit (−N / HIT! / SHIELD! for the shooter; no centre banner on a KO — Daniil 05.11) — plus the
-- red screen-edge flash when I am hit (Hurt) and «Spectating: X». Each word pops in (Back) and fades out; a new
-- word of the same kind replaces the old one. Events: HudBus flash / count / hit / hurt / spectate.
-- Props: hideFlash (podium on screen).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local useTween = require(ui.hooks.useTween)
local StrokeText = require(ui.components.StrokeText)
local HudBus = require(script.Parent.HudBus)
local S = require(script.Parent.HudStyle)

local e = React.createElement

-- one word slot: show(text, color, popFrom, popTime, hold, fadeTime)
local function useWord()
	local st, setSt = React.useState({ text = "", color = S.White, n = 0 })
	local pop, animPop = useTween(1)
	local alpha, animAlpha = useTween(1)
	local show = React.useCallback(function(text, color, from, popT, hold, fadeT)
		setSt(function(o)
			return { text = text, color = color or S.White, n = o.n + 1 }
		end)
		animPop(1, popT, Enum.EasingStyle.Back, nil, from)
		animAlpha(1, fadeT, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, hold)
	end, {})
	return st, pop, alpha, show
end

local function Words(props)
	local flash, flashPop, flashA, showFlash = useWord()
	local count, countPop, countA, showCount = useWord()
	local hit, hitPop, hitA, showHit = useWord()
	local hurtT, animHurt = useTween(1)
	local hurtShield, setHurtShield = React.useState(false)
	local spec, setSpec = React.useState(HudBus.spectate)

	React.useEffect(function()
		return HudBus.on(function(kind, a, b, c)
			if kind == "flash" then
				showFlash(a, b or S.Yellow, 1.6, 0.26, c or 0.7, 0.3)
			elseif kind == "count" then
				local n = tonumber(a) or 0
				showCount(n > 0 and tostring(n) or "GO!", n > 0 and S.White or Color3.fromRGB(70, 238, 120), 2.2, 0.3, 0.75, n > 0 and 0.2 or 0.3)
			elseif kind == "hit" then
				showHit(a, b, 1.5, 0.15, 0.35, 0.15)
			elseif kind == "hurt" then
				setHurtShield(a == true)
				animHurt(1, 0.45, nil, nil, 0.2)
			elseif kind == "spectate" then
				setSpec(a)
			end
		end)
	end, {})

	local function scaled(st, pop, alpha, size, y, w, hidden)
		return e("Frame", {
			Size = UDim2.fromOffset(w or 700, size + 20),
			Position = UDim2.fromScale(0.5, y),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 20,
			Visible = st.text ~= "" and not hidden,
		}, {
			Scale = e("UIScale", { Scale = pop }),
			T = e(StrokeText, {
				text = st.text,
				textSize = size,
				thickness = size >= 60 and 5 or 3.5,
				color = st.color,
				transparency = alpha,
				zIndex = 20,
			}),
		})
	end

	return e(React.Fragment, nil, {
		Hurt = e("Frame", { -- the stroke is drawn OUTSIDE the frame: inset by its width so it covers the screen edge
			Size = UDim2.new(1, -56, 1, -56),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 1,
			Interactable = false,
		}, {
			Edge = e("UIStroke", {
				Color = hurtShield and Color3.fromRGB(112, 154, 255) or S.HotRed,
				Thickness = 28,
				Transparency = hurtT,
			}),
		}),
		Center = scaled(flash, flashPop, flashA, 56, 0.27, 900, props.hideFlash),
		Count = scaled(count, countPop, countA, 100, 0.34, 300, props.hideFlash),
		Hit = scaled(hit, hitPop, hitA, 26, 0.42, 300, props.hideFlash),
		Spectate = spec and e(StrokeText, {
			text = "Spectating: " .. spec,
			textSize = 20,
			color = S.Muted,
			thickness = 2,
			size = UDim2.fromOffset(400, 28),
			position = UDim2.new(0.5, 0, 1, -70),
			anchor = Vector2.new(0.5, 1),
			zIndex = 20,
		}) or nil,
	})
end

return Words
