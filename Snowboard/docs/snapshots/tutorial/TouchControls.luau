--!nonstrict
-- TouchControls (Snowboard ui 09.11, v3 10.11 — GDD §4-bis «Управление», телефон): the phone controls of a run in the Kart
-- look, fed to coder-ride through Ride.SetTouchInput(edge, weight, tuck, brake, switchPressed); the built-in temporary
-- touch UI of Ride.Input is switched off while this exists.
--   left 45 % of the screen  — dynamic stick under the thumb: X = EDGE (+ = right), Y = WEIGHT (up = toward the nose)
--   bottom right, thumb arc  — BRAKE (hold, biggest, red), SWITCH (tap, purple), TUCK (hold, ice) above BRAKE
--   top right                — small R (restart) button (GDD: small buttons on top)
-- The old right-hand lean zone is gone. Nothing in the centre of the screen.
-- v2 (10.11, GDD §3-bis «Управление v4»): Ride.SetTouchInput(edge, weight, tuck, brake, switchPressed, jump, grab).
--   JUMP — the biggest button, bottom-right corner: hold = crouch / charge (a gold fill rises inside, the rim glows, full
--          charge pulses), release = ollie (punch). jump = true while held.
--   GRAB / TUCK — one button above JUMP (hold): label GRAB in the air, TUCK on the ground (character attribute
--          Airborne); sends tuck = grab = held, coder-ride picks by state.
--   BRAKE (hold) left of JUMP, SWITCH (tap) small between them. Stick and R unchanged.
-- v5 (trick-presentation 10.11, SSX): BOOST button (hold, orange) above-left of GRAB → SetTouchInput 8th arg boost.
--   Its inner fill = Hype (attribute Hype / TrickLook.HypeMax); at a full meter it turns into UBER (violet, gold rim
--   pulsing, «READY!») — the same press fires the Uber in the air (coder-ride picks by state).
-- v6: attribute UberWindow (the Uber can start right now) → the BOOST button becomes UBER with a pulsing accent ring, a
--   «TAP!» tag and a 1 Hz scale breath (the PC cue is hud/UberHint).
-- Props: dh (design height), scale (design → screen px), demoJump (stories: loop the JUMP charge without a finger).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Bridge = require(ui.Bridge)
local SettingsStore = require(ui.SettingsStore)
local useTween = require(ui.hooks.useTween)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local FxClock = require(ui.util.FxClock)

local e = React.createElement
local H = Theme.Hud
local rgb = Color3.fromRGB
local RideCfg = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

local STICK_R = 80 -- design px of full edge / full weight
local STICK_ZONE_TOP = 120 -- design px: the top strip stays free (progress bar, Cash)

-- Button looks — ui v3 (10.11, Daniil «слишком много цветов»): ONE palette (Theme.Ride). JUMP (main action) = accent;
-- BRAKE / SWITCH / TUCK / BOOST = dark glass with white text; held = accent. UBER = accent with a white rim.
local P = Theme.Ride
local ACC = { rgb(200, 240, 255), P.Accent, P.AccentDeep }
local DARK = H.Dark.fill
local LOOK = {
	Jump = { fill = ACC, edge = H.Ice.edge, on = { rgb(235, 250, 255), rgb(170, 225, 255), P.Accent }, onEdge = H.Ice.edge, size = 164, text = "JUMP", ts = 40 },
	Brake = { fill = DARK, edge = P.Ink, on = ACC, onEdge = H.Ice.edge, size = 104, text = "BRAKE", ts = 24 },
	Switch = { fill = DARK, edge = P.Ink, on = ACC, onEdge = H.Ice.edge, size = 84, text = "SWITCH", ts = 18 },
	Tuck = { fill = DARK, edge = P.Ink, on = ACC, onEdge = H.Ice.edge, size = 118, text = "TUCK", ts = 28 },
}
local Tricks = require(script.Parent.TrickLook)
LOOK.Boost = { fill = DARK, edge = P.Ink, on = ACC, onEdge = H.Ice.edge, size = 100, text = "BOOST", ts = 24 }
LOOK.Uber = { fill = ACC, edge = P.Ink, on = { rgb(235, 250, 255), rgb(170, 225, 255), P.Accent }, onEdge = H.Ice.edge, size = 100, text = "UBER", ts = 28 }

local function dz(x: number, d: number): number
	if math.abs(x) < d then
		return 0
	end
	return math.clamp((x - math.sign(x) * d) / (1 - d), -1, 1)
end

local function isTouch(i)
	return i.UserInputType == Enum.UserInputType.Touch
end

-- Round action button. Hold buttons (BRAKE / TUCK) report down/up; the tap button (SWITCH) reports down only.
-- The finger may slide off the button before lifting, so the release is also caught globally by the input object.
local function ActionBtn(props)
	local look = LOOK[props.kind]
	local sz = look.size
	local s, animS = useTween(1)
	local down, setDown = React.useState(false)
	local held = React.useRef(nil)

	local function release()
		if held.current == nil then
			return
		end
		held.current = nil
		setDown(false)
		animS(1, if props.charge then 0.3 else 0.2, Enum.EasingStyle.Back, nil, if props.charge then 1.18 else nil) -- JUMP: release punch
		if props.onUp then
			props.onUp()
		end
	end

	React.useEffect(function()
		local c = UserInputService.InputEnded:Connect(function(i)
			if i == held.current then
				release()
			end
		end)
		return function()
			c:Disconnect()
			if held.current ~= nil then
				release()
			end
		end
	end, {})

	local lit = down
	local urgent = props.urgent
	local charge = props.charge -- binding 0..1 (JUMP only)
	return e(Plate, {
		size = UDim2.fromOffset(sz, sz),
		position = props.position,
		anchor = Vector2.new(0.5, 0.5),
		fill = if lit then look.on else look.fill,
		edge = if lit then look.onEdge else look.edge,
		thickness = 4,
		corner = sz // 2,
		dots = 90,
		scale = if urgent then React.joinBindings({ s = s, u = urgent }):map(function(v)
			return v.s * (1 + 0.06 * v.u)
		end) else s,
	}, {
		Urgent = urgent and e("Frame", { -- v6: UberWindow ring
			Size = UDim2.new(1, 22, 1, 22),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 1,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Stroke = e("UIStroke", {
				Color = P.Accent,
				Thickness = urgent:map(function(u)
					return 4 + 3 * u
				end),
				Transparency = urgent:map(function(u)
					return 0.35 * (1 - u)
				end),
			}),
		}) or nil,
		T = e(StrokeText, { text = props.label or look.text, textSize = look.ts, thickness = 3, stroke = if lit then look.onEdge else look.edge, zIndex = 4 }),
		Charge = charge and e("Frame", { -- gold fill rising from the bottom while JUMP is held
			Size = UDim2.new(1, -8, 1, -8),
			Position = UDim2.fromOffset(4, 4),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			ZIndex = 2,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Fill = e("Frame", {
				Size = charge:map(function(c)
					return UDim2.fromScale(1, math.clamp(c, 0, 1))
				end),
				Position = UDim2.fromScale(0, 1),
				AnchorPoint = Vector2.new(0, 1),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.05,
				BorderSizePixel = 0,
				ZIndex = 2,
			}, {
				Grad = e("UIGradient", { Color = Theme.Seq({ rgb(235, 250, 255), P.Accent }), Rotation = 90 }), -- v3: accent charge
			}),
		}) or nil,
		Ring = charge and e("Frame", { -- outer ring that grows with the charge, glows at full
			Size = UDim2.new(1, 18, 1, 18),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 1,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Stroke = e("UIStroke", {
				Color = P.Accent,
				Thickness = charge:map(function(c)
					return if c >= 1 then 5 + 1.5 * math.sin(os.clock() * 2 * math.pi) else 2 + 4 * c
				end),
				Transparency = charge:map(function(c)
					return if c <= 0 then 1 else 0.1
				end),
			}),
		}) or nil,
		Pct = charge and e(StrokeText, {
			text = charge:map(function(c)
				return if c >= 1 then (props.fullText or "MAX!") else ""
			end),
			textSize = 22,
			thickness = 2.5,
			stroke = P.Ink,
			size = UDim2.new(1, 0, 0, 24),
			position = UDim2.new(0, 0, 0.5, 22),
			zIndex = 5,
		}) or nil,
		Hit = e("TextButton", {
			Active = true, -- sinks the touch: pinch never zooms the camera from a button
			Text = "",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 24, 1, 24),
			Position = UDim2.fromOffset(-12, -12),
			ZIndex = 5,
			[React.Event.InputBegan] = function(_, i)
				if (isTouch(i) or i.UserInputType == Enum.UserInputType.MouseButton1) and held.current == nil then
					held.current = i
					setDown(true)
					animS(0.9, 0.08)
					props.onDown()
					if not props.hold then -- tap: the press is the whole action
						task.delay(0.12, release)
					end
				end
			end,
		}),
	})
end

local function TouchControls(props)
	local scale = props.scale or 1
	local hype, setHype = React.useBinding(0)
	local uberReady, setUberReady = React.useState(false)
	local uberWindow, setUberWindow = React.useState(false)
	local urgent, setUrgent = React.useBinding(0)
	local state = React.useRef({ boost = false, edge = 0, weight = 0, tuck = false, brake = false, jump = false, jumpAt = 0, stickIn = nil, sx = 0, sy = 0 }).current
	local charge, setCharge = React.useBinding(0)
	local airborne, setAirborne = React.useState(false)
	local stickPos, setStickPos = React.useBinding(Vector2.new(-1000, 0))
	local stickKnob, setStickKnob = React.useBinding(Vector2.zero)

	local function push(switchPressed: boolean?)
		if Bridge.Ride then
			-- v4: tuck and grab are one button (coder-ride: ground = tuck, air = grab); pcall — an older Ride takes 5 args
			pcall(Bridge.Ride.SetTouchInput, state.edge, state.weight, state.tuck, state.brake, switchPressed, state.jump, state.tuck, state.boost)
		end
	end

	React.useEffect(function()
		local moved = UserInputService.TouchMoved:Connect(function(i)
			if i == state.stickIn then
				local dx = (i.Position.X - state.sx) / scale
				local dy = (i.Position.Y - state.sy) / scale
				local v = Vector2.new(dx, dy)
				if v.Magnitude > STICK_R then -- the knob stays on the ring, the axes saturate
					v = v.Unit * STICK_R
				end
				local range = STICK_R / math.clamp(SettingsStore.get("TiltSensitivity") or 1, 0.5, 1.5)
				state.edge = dz(math.clamp(dx / STICK_R, -1, 1), RideCfg.StickDeadzone or 0.12)
				state.weight = dz(math.clamp(-dy / range, -1, 1), RideCfg.StickDeadzone or 0.12) -- up = toward the nose
				setStickKnob(v)
				push()
			end
		end)
		local ended = UserInputService.TouchEnded:Connect(function(i)
			if i == state.stickIn then
				state.stickIn = nil
				state.edge, state.weight = 0, 0
				setStickKnob(Vector2.zero)
				setStickPos(Vector2.new(-1000, 0))
				push()
			end
		end)
		return function()
			moved:Disconnect()
			ended:Disconnect()
			state.edge, state.weight, state.tuck, state.brake, state.jump, state.boost = 0, 0, false, false, false, false
			push()
		end
	end, { scale })

	-- JUMP charge + GRAB/TUCK label (Airborne attribute)
	React.useEffect(function()
		return FxClock.add(function(now)
			if props.demoJump then -- stories: 0 → full → hold → release, every 2.2 s
				local k = (now % 2.2)
				setCharge(if k < 1.5 then math.min(1, k / Tricks.Charge) else 0)
			elseif state.jump then
				setCharge(math.min(1, (now - state.jumpAt) / Tricks.Charge))
			end
			local ch = Bridge.Player and Bridge.Player.Character
			local a = ch ~= nil and ch:GetAttribute("Airborne") == true
			local hv = ch and ch:GetAttribute("Hype")
			local hk = math.clamp((if type(hv) == "number" then hv else 0) / Tricks.HypeMax, 0, 1)
			setHype(hk)
			local w = ch ~= nil and ch:GetAttribute("UberWindow") == true
			setUberWindow(function(old)
				return if old == w then old else w
			end)
			setUrgent(if w then 0.5 + 0.5 * math.sin(now * 2 * math.pi) else 0) -- 1 Hz
			setUberReady(function(old)
				local r = hk >= 0.999
				return if old == r then old else r
			end)
			setAirborne(function(old)
				return if old == a then old else a
			end)
		end)
	end, { props.demoJump })

	local idle = function(p)
		return p.X < -500
	end

	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		-- ── stick zone (left 45 %) ──
		StickZone = e("TextButton", {
			Active = true, -- sinks the touch: steering with two thumbs never pinch-zooms
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Size = UDim2.new(0.45, 0, 1, -STICK_ZONE_TOP),
			Position = UDim2.fromOffset(0, STICK_ZONE_TOP),
			ZIndex = 1,
			[React.Event.InputBegan] = function(rbx, i)
				if isTouch(i) and not state.stickIn then
					state.stickIn = i
					state.sx, state.sy = i.Position.X, i.Position.Y
					-- touch positions are below the top-bar inset, our ScreenGui ignores it
					local inset = GuiService:GetGuiInset()
					local rel = (Vector2.new(i.Position.X, i.Position.Y) + inset - rbx.AbsolutePosition) / scale
					setStickPos(rel + Vector2.new(0, STICK_ZONE_TOP))
					setStickKnob(Vector2.zero)
				end
			end,
		}),
		Hint = e(StrokeText, { -- idle hint where the stick appears
			text = "EDGE / WEIGHT",
			textSize = 20,
			color = Theme.Text.Muted,
			thickness = 2,
			transparency = 0.25,
			size = UDim2.fromOffset(240, 26),
			position = UDim2.new(0, 150, 1, -20),
			anchor = Vector2.new(0.5, 1),
			visible = stickPos:map(idle),
		}),
		StickIdle = e("Frame", { -- resting ring: shows where the thumb goes
			Size = UDim2.fromOffset(STICK_R * 2 + 30, STICK_R * 2 + 30),
			Position = UDim2.new(0, 150, 1, -60),
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundColor3 = Theme.Color.Panel,
			BackgroundTransparency = 0.6,
			Visible = stickPos:map(idle),
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2.5, Transparency = 0.5 }),
			Up = e(StrokeText, { text = "NOSE", textSize = 18, thickness = 2, size = UDim2.new(1, 0, 0, 24), position = UDim2.fromOffset(0, 10), transparency = 0.2 }),
			Down = e(StrokeText, { text = "TAIL", textSize = 18, thickness = 2, size = UDim2.new(1, 0, 0, 24), position = UDim2.new(0, 0, 1, -34), transparency = 0.2 }),
			L = e(StrokeText, { text = "<", textSize = 30, thickness = 2, size = UDim2.fromOffset(40, 60), position = UDim2.new(0, 6, 0.5, -30), transparency = 0.2 }),
			R = e(StrokeText, { text = ">", textSize = 30, thickness = 2, size = UDim2.fromOffset(40, 60), position = UDim2.new(1, -46, 0.5, -30), transparency = 0.2 }),
		}),
		Stick = e("Frame", {
			Size = UDim2.fromOffset(STICK_R * 2 + 30, STICK_R * 2 + 30),
			Position = stickPos:map(function(p)
				return UDim2.fromOffset(p.X, p.Y)
			end),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Theme.Color.Panel,
			BackgroundTransparency = 0.4,
			ZIndex = 2,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3, Transparency = 0.35 }),
			Knob = e(Plate, {
				size = UDim2.fromOffset(74, 74),
				position = stickKnob:map(function(v)
					return UDim2.new(0.5, v.X, 0.5, v.Y)
				end),
				anchor = Vector2.new(0.5, 0.5),
				fill = H.Ice.fill,
				edge = H.Ice.edge,
				thickness = 3,
				corner = 37,
				dots = false,
				zIndex = 3,
			}),
		}),
		-- ── buttons, thumb arc bottom right: JUMP in the corner, GRAB/TUCK above, BRAKE left, SWITCH between ──
		Jump = e(ActionBtn, {
			kind = "Jump",
			hold = true,
			charge = charge,
			position = UDim2.new(1, -116, 1, -110),
			onDown = function()
				state.jump = true
				state.jumpAt = os.clock()
				setCharge(0)
				push()
			end,
			onUp = function()
				state.jump = false
				setCharge(0)
				push()
			end,
		}),
		Brake = e(ActionBtn, {
			kind = "Brake",
			hold = true,
			position = UDim2.new(1, -290, 1, -80),
			onDown = function()
				state.brake = true
				push()
			end,
			onUp = function()
				state.brake = false
				push()
			end,
		}),
		Switch = e(ActionBtn, {
			kind = "Switch",
			hold = false,
			position = UDim2.new(1, -270, 1, -200),
			onDown = function()
				push(true)
			end,
		}),
		Tuck = e(ActionBtn, {
			kind = "Tuck",
			hold = true,
			label = if airborne then "GRAB" else "TUCK",
			position = UDim2.new(1, -116, 1, -282),
			onDown = function()
				state.tuck = true
				push()
			end,
			onUp = function()
				state.tuck = false
				push()
			end,
		}),
		Boost = e(ActionBtn, {
			kind = if uberReady or uberWindow then "Uber" else "Boost",
			hold = true,
			charge = hype,
			urgent = if uberWindow then urgent else nil,
			fullText = if uberWindow then "TAP!" else "READY!",
			position = UDim2.new(1, -262, 1, -322),
			onDown = function()
				state.boost = true
				push()
			end,
			onUp = function()
				state.boost = false
				push()
			end,
		}),
		-- ── restart ──
		Restart = e(Plate, {
			size = UDim2.fromOffset(64, 56),
			position = UDim2.new(1, -16, 0, 14),
			anchor = Vector2.new(1, 0),
			fill = H.Dark.fill,
			edge = H.Dark.edge,
			edgeT = H.Dark.edgeT,
			thickness = 2.5,
			corner = 14,
			dots = false,
			onActivated = function()
				Bridge.Run.Restart()
			end,
		}, {
			T = e(StrokeText, { text = "R", textSize = 34, thickness = 2.5, zIndex = 3 }),
		}),
	})
end

return TouchControls
