--!nonstrict
-- MusicPlayer HUD (ui v10, 11.11 — Daniil: «справа вверху, в самом верху — аудиоплеер, чтобы игроки сами могли
-- переключать музыку»). Only renders and calls Bridge.Music (= Client.Audio.MusicPlayer, sound v3 API); the music
-- itself and the volume setting live in Audio/Music + SettingsStore.
--   lobby  — full player in the top-right corner, in the Roblox top-bar row but never under its buttons (the right
--            edge is clamped to GuiService.TopbarInset.Max.X): [EQ icon][title marquee + artist][⏮][⏯][⏭][🔊]
--            🔊 → small volume slider under it (drag / tap, auto-closes 3 s after the last touch).
--   ride   — compact [♪ = play/pause][⏭] that does not touch the ride HUD: PC left of the run Cash (top right);
--            phone in the top row between the run Cash and the STYLE stack (the right corner holds quests, R, BOOST,
--            TUCK — no free 44 pt there).
--   track change → the title pops (Back) + a short «NOW PLAYING» chip under / next to the player (2.4 s).
-- Icons are Frames (triangles = a 45° square cut in half by a hard UIGradient), no images.
-- Props: dw, dh (design px of the hud Canvas), scale, touch, tier (Canvas tier: "phone" = small look), phase, topbar (Rect override for stories), now (stories).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local FxClock = require(ui.util.FxClock)
local useSignal = require(ui.hooks.useSignal)
local useTween = require(ui.hooks.useTween)
local Plate = require(ui.components.Plate)
local StrokeText = require(ui.components.StrokeText)

local e = React.createElement
local H = Theme.Hud
local R = Theme.Ride
local MU = Theme.Music

local BTN = 52 -- hit + look of every button (design px): phone scale 0.86 → 44.7 pt, PC ≥ 52 px
local PAD = 4
local GAP = 4
local PLATE_H = BTN + PAD * 2 -- 60
local ICON = 52
local CHIP_H = 40
local PHONE_K = 0.82 -- ui-phone v2: lobby player scale on a phone
local RIDE_PHONE_K = 0.78 -- ui-phone v3 (Daniil 12.11): the compact ride player on a phone is smaller still (♪ + ⏭ ≈ 35 pt)

-- ── state ──────────────────────────────────────────────────────────────────────────────────────────────────
local function useMusic()
	local M = Bridge.Music
	local function read()
		local cur = M and M.GetCurrent() or nil
		return {
			cur = cur,
			paused = if M then M.IsPaused() else true,
			volume = if M then M.GetVolume() else 0,
		}
	end
	local st, setSt = React.useState(read)
	local changed, setChanged = React.useState(0) -- bumps on every track change (title pop + chip)
	useSignal(M and M.TrackChanged, function()
		setSt(read())
		setChanged(function(n)
			return n + 1
		end)
	end)
	useSignal(M and M.PausedChanged, function()
		setSt(read())
	end)
	useSignal(M and M.VolumeChanged, function()
		setSt(read())
	end)
	return st, changed
end

-- the free part of the Roblox top bar in design px (TopbarInset = the part of the bar Roblox does not use): left, right
local function useTopbar(props, originX)
	local rect, setRect = React.useState(function()
		return props.topbar or GuiService.TopbarInset
	end)
	React.useEffect(function()
		if props.topbar then
			setRect(props.topbar)
			return nil
		end
		local c = GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(function()
			setRect(GuiService.TopbarInset)
		end)
		return function()
			c:Disconnect()
		end
	end, { props.topbar })
	if rect and rect.Width > 0 and rect.Max.X > 0 then
		local ox = if props.topbar then 0 else originX -- stories pass the rect in canvas coordinates
		local k = math.max(props.scale or 1, 0.01)
		return (rect.Min.X - ox) / k, (rect.Max.X - ox) / k
	end
	return 0, math.huge
end

-- ── icons (Frames only) ────────────────────────────────────────────────────────────────────────────────────
local CUT = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.499, 1),
	NumberSequenceKeypoint.new(0.501, 0),
	NumberSequenceKeypoint.new(1, 0),
})

-- triangle pointing right (dir 0) or left (dir 180); h = height, centre at (x, y) of its box
local function Tri(props)
	local h = props.h
	local s = h / math.sqrt(2) -- the square whose diagonal is the triangle's height
	local w = h / 2
	local cx = props.x + (if props.dir == 180 then w / 2 else -w / 2) -- the cut edge sits at the centre of the square
	return e("Frame", {
		Size = UDim2.fromOffset(s, s),
		Position = UDim2.new(0.5, cx, 0.5, props.y or 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = 45,
		BackgroundColor3 = props.color or Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = props.zIndex or 4,
	}, {
		Cut = e("UIGradient", { Transparency = CUT, Rotation = (props.dir or 0) - 45 }),
	})
end

local function Bar(props)
	return e("Frame", {
		Size = UDim2.fromOffset(props.w, props.h),
		Position = UDim2.new(0.5, props.x, 0.5, props.y or 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = props.color or Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = props.zIndex or 4,
	}, { C = e("UICorner", { CornerRadius = UDim.new(0, math.min(props.w, props.h) // 2) }) })
end

-- dark outline under a glyph: the same glyph drawn 2 px bigger in ink
local function Glyph(props)
	local kind = props.kind
	local c = props.color or Color3.new(1, 1, 1)
	local parts = {}
	local function add(name, el)
		parts[name] = el
	end
	local function both(name, fn)
		add(name .. "Ink", fn(MU.Ink, 3, 2.6))
		add(name, fn(c, 4, 0))
	end
	if kind == "play" then
		both("T", function(col, z, o)
			return e(Tri, { h = 22 + o, x = 2, dir = 0, color = col, zIndex = z })
		end)
	elseif kind == "pause" then
		both("L", function(col, z, o)
			return e(Bar, { w = 6 + o, h = 20 + o, x = -5, color = col, zIndex = z })
		end)
		both("R", function(col, z, o)
			return e(Bar, { w = 6 + o, h = 20 + o, x = 5, color = col, zIndex = z })
		end)
	elseif kind == "next" or kind == "prev" then
		local d = if kind == "next" then 1 else -1
		both("T", function(col, z, o)
			return e(Tri, { h = 20 + o, x = -3 * d, dir = if d > 0 then 0 else 180, color = col, zIndex = z })
		end)
		both("B", function(col, z, o)
			return e(Bar, { w = 4 + o, h = 20 + o, x = 7 * d, color = col, zIndex = z })
		end)
	elseif kind == "speaker" then
		both("Body", function(col, z, o)
			return e(Bar, { w = 6 + o, h = 9 + o, x = -9, color = col, zIndex = z })
		end)
		both("Cone", function(col, z, o)
			return e(Tri, { h = 18 + o, x = -3, dir = 180, color = col, zIndex = z })
		end)
		if props.muted then
			add("X", e(StrokeText, { text = "x", textSize = 20, color = R.Warn, thickness = 2, stroke = MU.Ink, size = UDim2.fromOffset(16, 22), position = UDim2.new(0.5, 10, 0.5, -1), anchor = Vector2.new(0.5, 0.5), zIndex = 5 }))
		else
			add("W1", e(StrokeText, { text = ")", textSize = 18, thickness = 2, stroke = MU.Ink, size = UDim2.fromOffset(10, 22), position = UDim2.new(0.5, 7, 0.5, -1), anchor = Vector2.new(0.5, 0.5), zIndex = 5 }))
			add("W2", props.loud and e(StrokeText, { text = ")", textSize = 24, thickness = 2, stroke = MU.Ink, size = UDim2.fromOffset(10, 26), position = UDim2.new(0.5, 13, 0.5, -1), anchor = Vector2.new(0.5, 0.5), zIndex = 5 }) or nil)
		end
	elseif kind == "note" then
		-- ♪: head (round) + stem + flag
		both("Head", function(col, z, o)
			return e("Frame", {
				Size = UDim2.fromOffset(13 + o, 10 + o),
				Position = UDim2.new(0.5, -4, 0.5, 8),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Rotation = -20,
				BackgroundColor3 = col,
				BorderSizePixel = 0,
				ZIndex = z,
			}, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end)
		both("Stem", function(col, z, o)
			return e(Bar, { w = 4 + o, h = 24 + o, x = 2, y = -3, color = col, zIndex = z })
		end)
		both("Flag", function(col, z, o)
			return e("Frame", {
				Size = UDim2.fromOffset(10 + o, 4 + o),
				Position = UDim2.new(0.5, 7, 0.5, -11),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Rotation = 35,
				BackgroundColor3 = col,
				BorderSizePixel = 0,
				ZIndex = z,
			}, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end)
	end
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4 }, parts)
end

-- animated equalizer (4 bars); flat while paused
local function Eq(props)
	local t, setT = React.useBinding(0)
	local playing = not props.paused
	React.useEffect(function()
		if not playing then
			setT(-1)
			return nil
		end
		return FxClock.add(function(now)
			setT(now)
		end)
	end, { playing })
	local bars = {}
	local n, bw, gap, maxH = 4, 6, 4, props.h or 26
	local x0 = -((n - 1) * (bw + gap)) / 2
	for i = 1, n do
		local f, ph = 5.2 + i * 1.7, i * 1.3
		bars["B" .. i] = e("Frame", {
			Size = t:map(function(now)
				local k = if now < 0 then 0.2 else 0.28 + 0.72 * math.abs(math.sin(now * f + ph) * math.sin(now * f * 0.37 + ph * 2))
				return UDim2.fromOffset(bw, math.max(4, maxH * k))
			end),
			Position = UDim2.new(0.5, x0 + (i - 1) * (bw + gap), 0.5, maxH / 2),
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 4,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 2) }),
			S = e("UIStroke", { Color = MU.Ink, Thickness = 1.5 }),
		})
	end
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4 }, bars)
end

-- dev hook for agent checks (Studio + Play only, like WindowStore «UiDevWindow»): LocalPlayer attribute
-- UiDevMusic = "Next" | "Toggle" | "Prev" | "Volume" runs that button's own onActivated (the agent has no mouse).
local devButtons = {}
local DEV = RunService:IsStudio() and RunService:IsRunning()

-- one round-cornered button of the player (Plate = hover / press / release like every game button)
local function Btn(props)
	if DEV and props.name then
		devButtons[props.name] = props.onActivated
	end
	return e(Plate, {
		name = props.name,
		size = UDim2.fromOffset(props.w or BTN, BTN),
		position = props.position,
		anchor = props.anchor,
		fill = if props.lit then MU.BtnOn.fill else MU.Btn.fill,
		edge = if props.lit then MU.BtnOn.edge else MU.Btn.edge,
		edgeT = if props.lit then 0 else MU.Btn.edgeT,
		thickness = 2,
		corner = 14,
		dots = false,
		zIndex = 3,
		onActivated = props.onActivated,
	}, props.children)
end

-- ── title marquee ──────────────────────────────────────────────────────────────────────────────────────────
local MARQ_GAP = 48
local MARQ_SPEED = 36 -- px/s
local MARQ_HOLD = 1.6

local function Marquee(props)
	local text = props.text
	local size = props.textSize
	local w = props.width
	local tw = Style.TextWidth(text, size)
	local long = tw > w
	local x, setX = React.useBinding(0)
	React.useEffect(function()
		setX(0)
		if not long then
			return nil
		end
		local cycle = (tw + MARQ_GAP) / MARQ_SPEED
		local t0 = os.clock()
		return FxClock.add(function(now)
			local t = (now - t0) % (cycle + MARQ_HOLD)
			setX(if t < MARQ_HOLD then 0 else -(t - MARQ_HOLD) * MARQ_SPEED)
		end)
	end, { text, w, long })
	return e("Frame", {
		Size = UDim2.fromOffset(w, size + 8),
		Position = props.position,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 4,
	}, {
		Row = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			Position = x:map(function(v)
				return UDim2.fromOffset(v, 0)
			end),
			BackgroundTransparency = 1,
			ZIndex = 4,
		}, {
			A = e(StrokeText, { text = text, textSize = size, thickness = props.thickness or 2, color = props.color, xAlign = Enum.TextXAlignment.Left, size = UDim2.new(0, tw + 4, 1, 0), position = UDim2.fromOffset(2, 0), zIndex = 4 }),
			B = long and e(StrokeText, { text = text, textSize = size, thickness = props.thickness or 2, color = props.color, xAlign = Enum.TextXAlignment.Left, size = UDim2.new(0, tw + 4, 1, 0), position = UDim2.fromOffset(2 + tw + MARQ_GAP, 0), zIndex = 4 }) or nil,
		}),
	})
end

-- ── «NOW PLAYING» chip ─────────────────────────────────────────────────────────────────────────────────────
local CHIP_LIFE = 2.4

local function Chip(props)
	local a, anim = useTween(0)
	React.useEffect(function()
		anim(1, 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
		local th = task.delay(CHIP_LIFE - 0.2, function()
			anim(0, 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		return function()
			pcall(task.cancel, th)
		end
	end, {})
	local name = props.name
	local label = if (props.maxW or 360) >= 260 then "NOW PLAYING" else "" -- narrow spot (phone ride): the name only
	local lw = if label ~= "" then Style.TextWidth(label, 14) + 12 else 0
	local w = math.min(props.maxW or 360, 42 + lw + Style.TextWidth(name, 20) + 18)
	local dx = props.from or Vector2.new(0, -12)
	return e("CanvasGroup", {
		Size = UDim2.fromOffset(w, CHIP_H),
		Position = a:map(function(v)
			return props.position + UDim2.fromOffset(dx.X * (1 - v), dx.Y * (1 - v))
		end),
		AnchorPoint = props.anchor,
		GroupTransparency = a:map(function(v)
			return 1 - math.clamp(v, 0, 1)
		end),
		BackgroundTransparency = 1,
		Active = false,
		ZIndex = 10,
	}, {
		P = e(Plate, {
			size = UDim2.fromScale(1, 1),
			fill = MU.Chip.fill,
			edge = MU.Chip.edge,
			edgeT = MU.Chip.edgeT,
			thickness = 2,
			corner = 12,
			dots = false,
		}, {
			Eq = e("Frame", { Size = UDim2.fromOffset(30, CHIP_H), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1, ZIndex = 4 }, {
				E = e(Eq, { h = 18 }),
			}),
			L = label ~= "" and e(StrokeText, { text = label, textSize = 14, color = R.Accent, thickness = 1.5, xAlign = Enum.TextXAlignment.Left, size = UDim2.new(0, lw, 1, 0), position = UDim2.fromOffset(42, 0), zIndex = 4 }) or nil,
			N = e(StrokeText, { text = name, textSize = 20, thickness = 2, xAlign = Enum.TextXAlignment.Left, size = UDim2.new(1, -(42 + lw + 10), 1, 0), position = UDim2.fromOffset(42 + lw, 0), zIndex = 4, scaled = true, minSize = 14 }),
		}),
	})
end

local function useChip(changed)
	local chip, setChip = React.useState(nil)
	local first = React.useRef(true)
	React.useEffect(function()
		if first.current then -- not on mount: the chip greets a CHANGE, not the first track
			first.current = false
			return nil
		end
		setChip(changed)
		local th = task.delay(CHIP_LIFE, function()
			setChip(function(c)
				return if c == changed then nil else c
			end)
		end)
		return function()
			pcall(task.cancel, th)
		end
	end, { changed })
	return chip
end

-- ── volume slider (under the speaker) ──────────────────────────────────────────────────────────────────────
local VOL_W, VOL_H, TRACK_W = 232, 60, 150

local function Volume(props)
	local M = Bridge.Music
	local vol = props.volume
	local trackRef = React.useRef(nil)
	local dragging = React.useRef(nil)
	local a, anim = useTween(0)
	React.useEffect(function()
		anim(1, 0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
	end, {})
	local function setFrom(px)
		local tr = trackRef.current
		if not (tr and M) then
			return
		end
		local k = math.clamp((px - tr.AbsolutePosition.X) / math.max(1, tr.AbsoluteSize.X), 0, 1)
		k = math.floor(k * 20 + 0.5) / 20 -- 5 % steps
		M.SetVolume(k)
		props.onTouch()
	end
	React.useEffect(function()
		local c1 = UserInputService.InputChanged:Connect(function(i)
			if dragging.current and (i.UserInputType == Enum.UserInputType.MouseMovement or i == dragging.current) then
				setFrom(i.Position.X)
			end
		end)
		local c2 = UserInputService.InputEnded:Connect(function(i)
			if dragging.current and (i == dragging.current or i.UserInputType == Enum.UserInputType.MouseButton1) then
				dragging.current = nil
			end
		end)
		return function()
			c1:Disconnect()
			c2:Disconnect()
		end
	end, {})
	local pct = math.floor(vol * 100 + 0.5)
	return e("Frame", {
		Size = UDim2.fromOffset(VOL_W, VOL_H),
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundTransparency = 1,
		ZIndex = 12,
	}, {
		Scale = e("UIScale", { Scale = a:map(function(v)
			return 0.85 + 0.15 * v
		end) }),
		P = e(Plate, {
			size = UDim2.fromScale(1, 1),
			fill = MU.Plate.fill,
			edge = MU.Plate.edge,
			edgeT = MU.Plate.edgeT,
			thickness = 2,
			corner = 16,
			dots = false,
		}, {
			Hit = e("TextButton", {
				Text = "",
				AutoButtonColor = false,
				BackgroundTransparency = 1,
				Size = UDim2.new(0, TRACK_W + 28, 1, 0),
				Position = UDim2.fromOffset(14 - 14, 0),
				ZIndex = 6,
				[React.Event.InputBegan] = function(_, i)
					if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
						dragging.current = i
						setFrom(i.Position.X)
					end
				end,
			}),
			Track = e("Frame", {
				Size = UDim2.fromOffset(TRACK_W, 10),
				Position = UDim2.new(0, 14, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundColor3 = R.Panel,
				BackgroundTransparency = 0.1,
				BorderSizePixel = 0,
				ZIndex = 4,
				ref = trackRef,
			}, {
				C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				S = e("UIStroke", { Color = MU.Ink, Thickness = 1.5 }),
				Fill = e("Frame", {
					Size = UDim2.fromScale(vol, 1),
					BackgroundColor3 = R.Accent,
					BorderSizePixel = 0,
					ZIndex = 4,
				}, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
				Knob = e("Frame", {
					Size = UDim2.fromOffset(26, 26),
					Position = UDim2.fromScale(vol, 0.5),
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BorderSizePixel = 0,
					ZIndex = 5,
				}, {
					C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
					S = e("UIStroke", { Color = MU.Ink, Thickness = 2.5 }),
				}),
			}),
			Pct = e(StrokeText, { text = pct .. "%", textSize = 20, thickness = 2, size = UDim2.fromOffset(52, VOL_H), position = UDim2.new(1, -8, 0, 0), anchor = Vector2.new(1, 0), xAlign = Enum.TextXAlignment.Right, zIndex = 4 }),
		}),
	})
end

-- ── full player (lobby) ────────────────────────────────────────────────────────────────────────────────────
local function Full(props)
	local M = Bridge.Music
	local st, changed = props.st, props.changed
	local cur = st.cur
	-- ui-phone v2 (Daniil 12.11: «плеер на телефоне меньше»): touch = no ⏮, title 120, whole plate × PHONE_K
	-- (anchored top-right, so it shrinks into the corner): 572 → 400 design px wide, buttons ≈ 37 pt
	-- ui-phone v3: phone look by SCREEN tier (props.phone), not by the last input — the emulator flipped it on WASD
	local touch = props.phone == true or props.touch == true
	local k = if touch then PHONE_K else 1
	local titleW = if touch then 120 else 200
	local nb = if touch then 3 else 4
	local w = PAD + ICON + 10 + titleW + 10 + nb * BTN + (nb - 1) * GAP + PAD
	local pop, animPop = useTween(1)
	React.useEffect(function()
		if changed > 0 then
			animPop(1, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1.18)
		end
	end, { changed })
	local chip = useChip(changed)
	-- volume popover: open on 🔊, closes 3 s after the last touch
	local volOpen, setVolOpen = React.useState(props.demoVolume == true)
	local touchedAt = React.useRef(0)
	local function touchVol()
		touchedAt.current = os.clock()
	end
	React.useEffect(function()
		if not volOpen or props.demoVolume then
			return nil
		end
		touchVol()
		local alive = true
		task.spawn(function()
			while alive do
				task.wait(0.25)
				if alive and os.clock() - touchedAt.current > 3 then
					setVolOpen(false)
					return
				end
			end
		end)
		return function()
			alive = false
		end
	end, { volOpen })

	local name = if cur then cur.Name else "No music"
	local artist = if cur then (cur.Artist or "") else ""
	local count = if cur and cur.Count and cur.Count > 1 then ("%d/%d"):format(cur.Index or 1, cur.Count) else ""
	local bx = PAD + ICON + 10 + titleW + 10
	local function bpos(i)
		if touch then
			i -= 1 -- no ⏮ on a phone
		end
		return UDim2.fromOffset(bx + (i - 1) * (BTN + GAP), PAD)
	end
	local below = props.top + PLATE_H * k + 8
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		Player = e(Plate, {
			name = "MusicPlayer",
			size = UDim2.fromOffset(w, PLATE_H),
			position = UDim2.fromOffset(props.right, props.top),
			anchor = Vector2.new(1, 0),
			fill = MU.Plate.fill,
			edge = MU.Plate.edge,
			edgeT = MU.Plate.edgeT,
			thickness = 2,
			corner = 18,
			dots = 110,
			dotsT = 0.9,
			scale = if touch then k else nil,
		}, {
			Icon = e(Plate, {
				size = UDim2.fromOffset(ICON, ICON),
				position = UDim2.fromOffset(PAD, PAD),
				fill = H.Ice.fill,
				edge = H.Ice.edge,
				thickness = 2,
				corner = 14,
				dots = false,
				zIndex = 3,
			}, {
				Eq = e(Eq, { paused = st.paused or not cur, h = 28 }),
			}),
			Title = e("Frame", {
				Size = UDim2.fromOffset(titleW, BTN),
				Position = UDim2.fromOffset(PAD + ICON + 10, PAD),
				BackgroundTransparency = 1,
				ZIndex = 3,
			}, {
				Scale = e("UIScale", { Scale = pop }),
				Name = e(Marquee, { text = name, textSize = 22, width = titleW, position = UDim2.fromOffset(0, 1), color = if cur then nil else R.Muted }),
				Artist = e(StrokeText, {
					text = artist,
					textSize = 16,
					color = R.Muted,
					thickness = 1.5,
					xAlign = Enum.TextXAlignment.Left,
					size = UDim2.fromOffset(titleW - 40, 20),
					position = UDim2.fromOffset(2, 31),
					zIndex = 4,
					scaled = true,
					minSize = 12,
				}),
				Count = e(StrokeText, { text = count, textSize = 16, color = R.Accent, thickness = 1.5, xAlign = Enum.TextXAlignment.Right, size = UDim2.fromOffset(40, 20), position = UDim2.fromOffset(titleW, 31), anchor = Vector2.new(1, 0), zIndex = 4 }),
			}),
			Prev = not touch and e(Btn, { name = "Prev", position = bpos(1), onActivated = function()
				if M then M.Prev() end
			end }, { G = e(Glyph, { kind = "prev" }) }) or nil,
			Toggle = e(Btn, { name = "Toggle", position = bpos(2), lit = not st.paused and cur ~= nil, onActivated = function()
				if M then M.Toggle() end
			end }, { G = e(Glyph, { kind = if st.paused then "play" else "pause" }) }),
			Next = e(Btn, { name = "Next", position = bpos(3), onActivated = function()
				if M then M.Next() end
			end }, { G = e(Glyph, { kind = "next" }) }),
			Vol = e(Btn, { name = "Volume", position = bpos(4), lit = volOpen, onActivated = function()
				setVolOpen(not volOpen)
			end }, { G = e(Glyph, { kind = "speaker", muted = st.volume < 0.01, loud = st.volume >= 0.5 }) }),
		}),
		Volume = volOpen and e(Volume, {
			volume = st.volume,
			position = UDim2.fromOffset(props.right, below),
			anchor = Vector2.new(1, 0),
			onTouch = touchVol,
		}) or nil,
		Chip = chip and cur and e(Chip, {
			key = chip,
			name = cur.Name,
			maxW = w * k,
			position = UDim2.fromOffset(props.right, below + (if volOpen then VOL_H + 8 else 0)),
			anchor = Vector2.new(1, 0),
		}) or nil,
	})
end

-- ── compact player (ride) ──────────────────────────────────────────────────────────────────────────────────
local function Compact(props)
	local M = Bridge.Music
	local st, changed = props.st, props.changed
	local cur = st.cur
	local chip = useChip(changed)
	local w = PAD + BTN + GAP + BTN + PAD
	local k = props.k or 1
	local bob, setBob = React.useBinding(0)
	local playing = cur ~= nil and not st.paused
	React.useEffect(function()
		if not playing then
			setBob(0)
			return nil
		end
		return FxClock.add(function(now)
			setBob(math.sin(now * math.pi * 2 * 0.9)) -- ≤ 1 Hz (ride HUD rule)
		end)
	end, { playing })
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		Player = e(Plate, {
			name = "MusicPlayer",
			size = UDim2.fromOffset(w, PLATE_H),
			position = UDim2.fromOffset(props.x, props.top),
			anchor = Vector2.new(props.anchorX or 1, 0),
			fill = MU.Plate.fill,
			edge = MU.Plate.edge,
			edgeT = MU.Plate.edgeT,
			bgT = MU.RideBgT,
			thickness = 2,
			corner = 18,
			dots = false,
			scale = if k ~= 1 then k else nil,
		}, {
			Note = e(Btn, { name = "Toggle", position = UDim2.fromOffset(PAD, PAD), lit = playing, onActivated = function()
				if M then M.Toggle() end
			end }, {
				Bob = e("Frame", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Rotation = bob:map(function(v)
						return v * 7
					end),
					ZIndex = 4,
				}, { G = e(Glyph, { kind = "note", color = if playing then nil else R.Muted }) }),
				Paused = not playing and e("Frame", { Size = UDim2.fromOffset(20, 20), Position = UDim2.new(1, -3, 1, -3), AnchorPoint = Vector2.new(1, 1), BackgroundColor3 = MU.Ink, BorderSizePixel = 0, ZIndex = 5 }, {
					C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
					L = e(Bar, { w = 3, h = 9, x = -2.5, zIndex = 6 }),
					R = e(Bar, { w = 3, h = 9, x = 2.5, zIndex = 6 }),
				}) or nil,
			}),
			Next = e(Btn, { name = "Next", position = UDim2.fromOffset(PAD + BTN + GAP, PAD), onActivated = function()
				if M then M.Next() end
			end }, { G = e(Glyph, { kind = "next" }) }),
		}),
		Chip = chip and cur and e(Chip, {
			key = chip,
			name = cur.Name,
			maxW = props.chipMaxW or 320,
			position = props.chipPos,
			anchor = props.chipAnchor,
			from = props.chipFrom,
		}) or nil,
	})
end

-- ── host ───────────────────────────────────────────────────────────────────────────────────────────────────
local function MusicPlayer(props)
	local st, changed = useMusic()
	-- screen → design: the canvas may start right of x = 0 (DeviceSafeInsets on notched phones)
	local originX, setOriginX = React.useState(0)
	local rootRef = React.useRef(nil)
	React.useEffect(function()
		local rbx = rootRef.current
		if not rbx then
			return nil
		end
		local function upd()
			setOriginX(math.floor(rbx.AbsolutePosition.X + 0.5))
		end
		upd()
		local c = rbx:GetPropertyChangedSignal("AbsolutePosition"):Connect(upd)
		return function()
			c:Disconnect()
		end
	end, {})
	local tbLeft, tbRight = useTopbar(props, originX)
	React.useEffect(function()
		local lp = Players.LocalPlayer
		if not (DEV and lp) then
			return nil
		end
		local c = lp:GetAttributeChangedSignal("UiDevMusic"):Connect(function()
			local v = lp:GetAttribute("UiDevMusic")
			if type(v) == "string" and devButtons[v] then
				print("[MusicPlayer] dev press", v)
				devButtons[v]()
			end
			if v ~= nil then
				lp:SetAttribute("UiDevMusic", nil)
			end
		end)
		return function()
			c:Disconnect()
		end
	end, {})
	if not Bridge.Music then
		return nil
	end
	local phase = props.phase
	local dw = props.dw
	local lobby = phase == "Lobby" or phase == "Starting"
	local riding = phase == "Countdown" or phase == "Riding" or phase == "Crashed"
	local content = nil
	if lobby then
		content = e(Full, {
			st = st,
			changed = changed,
			touch = props.touch,
			phone = props.tier == "phone",
			demoVolume = props.demoVolume,
			right = math.min(dw - 12, tbRight - 8),
			top = 8,
		})
	elseif riding then
		-- PC: top right, left of the run Cash. Phone: the top-right corner is full (quest row, R, BOOST / TUCK right
		-- under them), so the compact player sits in the top row between the run Cash (top left) and the STYLE stack,
		-- never under the Roblox top-bar buttons (TopbarInset.Min.X).
		local L = if props.touch then MU.RidePhone else MU.RidePc
		if props.touch then -- (touch is now stable on a phone-sized screen: UiRoot.useTouch, ui-phone v3)
			-- ui-phone-audit (12.11): in a run the Roblox topbar grows to 208 pt (more core buttons) → the player at
			-- max(196, topbar + 8) sat on the STYLE label. Phone = second row, right of the run Cash (which moved under
			-- the topbar too): L.left = 16 + 168 + 10, L.top = 70 (Theme.Music.RidePhone)
			local x = L.left
			content = e(Compact, {
				st = st,
				changed = changed,
				k = RIDE_PHONE_K,
				x = x,
				anchorX = 0,
				top = L.top,
				chipPos = UDim2.fromOffset(x, L.top + PLATE_H * RIDE_PHONE_K + 6),
				chipAnchor = Vector2.new(0, 0),
				chipMaxW = math.max(150, dw / 2 - 158 - x), -- up to the STYLE / combo stack
			})
		else
			content = e(Compact, {
				st = st,
				changed = changed,
				x = math.min(dw - L.right, tbRight - 8),
				anchorX = 1,
				top = L.top,
				chipPos = UDim2.fromOffset(dw - 20, L.top + PLATE_H + 8),
				chipAnchor = Vector2.new(1, 0),
				chipMaxW = 340,
			})
		end
	end
	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ref = rootRef,
	}, { Content = content })
end

return MusicPlayer
