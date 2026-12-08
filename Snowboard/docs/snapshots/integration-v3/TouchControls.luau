--!nonstrict
-- TouchControls (Snowboard ui 09.11, GDD §4.3): the phone controls of a run in the Kart look, fed to coder-ride through
-- Ride.SetTouchInput(steer, lean, tuck); the built-in temporary touch UI of Ride.Input is switched off while this exists.
--   left 40 % of the screen  — dynamic steer stick: appears under the thumb, horizontal only (steer −1..1)
--   right edge strip         — vertical lean zone: thumb up from where it landed = lean FWD, down = BACK
--                              (range = RideConfig.LeanTouchRange × Settings.TiltSensitivity⁻¹)
--   above the lean zone      — round TUCK button (hold)
--   top right                — small R (restart) button (GDD: small buttons on top)
-- Nothing in the centre of the screen. The built-in temporary touch UI of Ride.Input is switched off once in UiBoot.
-- Props: dh (design height), scale (design → screen px).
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

local e = React.createElement
local H = Theme.Hud
local RideCfg = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

local STICK_R = 80 -- design px of full steer
local LEAN_RANGE = 90 -- design px of full lean (× sensitivity)

local function dz(x: number, d: number): number
	if math.abs(x) < d then
		return 0
	end
	return math.clamp((x - math.sign(x) * d) / (1 - d), -1, 1)
end

local function TouchControls(props)
	local scale = props.scale or 1
	local state = React.useRef({ steer = 0, lean = 0, tuck = false, steerIn = nil, leanIn = nil, tuckIn = nil, sx = 0, ly = 0 }).current
	local stickPos, setStickPos = React.useBinding(Vector2.new(-1000, 0))
	local stickKnob, setStickKnob = React.useBinding(0)
	local leanKnob, setLeanKnob = React.useBinding(0)
	local leanOn, setLeanOn = React.useBinding(false)
	local tuckS, animTuck = useTween(1)
	local tuckDown, setTuckDown = React.useState(false)

	local function push()
		if Bridge.Ride then
			Bridge.Ride.SetTouchInput(state.steer, state.lean, state.tuck)
		end
	end

	React.useEffect(function()
		local moved = UserInputService.TouchMoved:Connect(function(i)
			if i == state.steerIn then
				local dx = (i.Position.X - state.sx) / scale
				local s = dz(math.clamp(dx / STICK_R, -1, 1), RideCfg.StickDeadzone or 0.12)
				state.steer = s
				setStickKnob(math.clamp(dx, -STICK_R, STICK_R))
				push()
			elseif i == state.leanIn then
				local range = LEAN_RANGE / math.clamp(SettingsStore.get("TiltSensitivity") or 1, 0.5, 1.5)
				local dy = math.clamp((i.Position.Y - state.ly) / scale, -range, range)
				state.lean = dz(-dy / range, 0.06)
				setLeanKnob(dy / range)
				push()
			end
		end)
		local ended = UserInputService.TouchEnded:Connect(function(i)
			if i == state.tuckIn then -- the finger may slide off the button before lifting
				state.tuckIn = nil
				state.tuck = false
				setTuckDown(false)
				animTuck(1, 0.2, Enum.EasingStyle.Back)
				push()
			end
			if i == state.steerIn then
				state.steerIn = nil
				state.steer = 0
				setStickKnob(0)
				setStickPos(Vector2.new(-1000, 0))
				push()
			elseif i == state.leanIn then
				state.leanIn = nil
				state.lean = 0
				setLeanKnob(0)
				setLeanOn(false)
				push()
			end
		end)
		return function()
			moved:Disconnect()
			ended:Disconnect()
			state.steer, state.lean, state.tuck = 0, 0, false
			push()
		end
	end, { scale })

	local function isTouch(i)
		return i.UserInputType == Enum.UserInputType.Touch
	end

	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		-- ── steer zone (left 40 %) ──
		SteerZone = e("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Size = UDim2.new(0.4, 0, 1, -120),
			Position = UDim2.fromOffset(0, 120),
			ZIndex = 1,
			[React.Event.InputBegan] = function(rbx, i)
				if isTouch(i) and not state.steerIn then
					state.steerIn = i
					state.sx = i.Position.X
					-- touch positions are below the top-bar inset, our ScreenGui ignores it
					local inset = GuiService:GetGuiInset()
					local rel = (Vector2.new(i.Position.X, i.Position.Y) + inset - rbx.AbsolutePosition) / scale
					setStickPos(rel + Vector2.new(0, 120))
					setStickKnob(0)
				end
			end,
		}),
		Hint = e(StrokeText, { -- idle hint where the stick appears
			text = "TURN",
			textSize = 20,
			color = Theme.Text.Muted,
			thickness = 2,
			transparency = 0.25,
			size = UDim2.fromOffset(160, 26),
			position = UDim2.new(0, 150, 1, -40),
			anchor = Vector2.new(0.5, 1),
			visible = stickPos:map(function(p)
				return p.X < -500
			end),
		}),
		StickIdle = e("Frame", {
			Size = UDim2.fromOffset(STICK_R * 2 + 40, 70),
			Position = UDim2.new(0, 150, 1, -70),
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundColor3 = Theme.Color.Panel,
			BackgroundTransparency = 0.55,
			Visible = stickPos:map(function(p)
				return p.X < -500
			end),
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2.5, Transparency = 0.5 }),
			L = e(StrokeText, { text = "<", textSize = 28, thickness = 2, size = UDim2.fromOffset(50, 70), transparency = 0.2 }),
			R = e(StrokeText, { text = ">", textSize = 28, thickness = 2, size = UDim2.fromOffset(50, 70), position = UDim2.new(1, -50, 0, 0), transparency = 0.2 }),
		}),
		Stick = e("Frame", {
			Size = UDim2.fromOffset(STICK_R * 2 + 70, 86),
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
				position = stickKnob:map(function(x)
					return UDim2.new(0.5, x, 0.5, 0)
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
		-- ── lean zone (right strip) ──
		LeanZone = e("TextButton", {
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.new(0, 170, 1, -246),
			Position = UDim2.new(1, -16, 0, 226),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = Theme.Color.Panel,
			BackgroundTransparency = leanOn:map(function(on)
				return if on then 0.45 else 0.62
			end),
			ZIndex = 1,
			[React.Event.InputBegan] = function(_, i)
				if isTouch(i) and not state.leanIn then
					state.leanIn = i
					state.ly = i.Position.Y
					setLeanOn(true)
				end
			end,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 28) }),
			Edge = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2.5, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			Up = e(StrokeText, { text = "FWD", textSize = 22, thickness = 2, size = UDim2.new(1, 0, 0, 34), position = UDim2.fromOffset(0, 10), transparency = 0.15, zIndex = 2 }),
			Down = e(StrokeText, { text = "BACK", textSize = 22, thickness = 2, size = UDim2.new(1, 0, 0, 34), position = UDim2.new(0, 0, 1, -44), transparency = 0.15, zIndex = 2 }),
			Knob = e(Plate, {
				size = UDim2.fromOffset(120, 46),
				position = leanKnob:map(function(v)
					return UDim2.new(0.5, 0, 0.5, v * 90)
				end),
				anchor = Vector2.new(0.5, 0.5),
				fill = H.Ice.fill,
				edge = H.Ice.edge,
				thickness = 3,
				corner = 23,
				dots = false,
				zIndex = 3,
			}, {
				T = e(StrokeText, { text = "LEAN", textSize = 22, thickness = 2, stroke = H.Ice.edge, zIndex = 4 }),
			}),
		}),
		-- ── TUCK (hold) ──
		Tuck = e(Plate, {
			size = UDim2.fromOffset(118, 118),
			position = UDim2.new(1, -101, 0, 148),
			anchor = Vector2.new(0.5, 0.5),
			fill = if tuckDown then H.Gold.fill else H.Ice.fill,
			edge = if tuckDown then H.Gold.edge else H.Ice.edge,
			thickness = 4,
			corner = 59,
			dots = 90,
			scale = tuckS,
		}, {
			T = e(StrokeText, { text = "TUCK", textSize = 30, thickness = 3, stroke = if tuckDown then H.Gold.edge else H.Ice.edge, zIndex = 3 }),
			Hit = e("TextButton", {
				Text = "",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 20, 1, 20),
				Position = UDim2.fromOffset(-10, -10),
				ZIndex = 5,
				[React.Event.InputBegan] = function(_, i)
					if isTouch(i) or i.UserInputType == Enum.UserInputType.MouseButton1 then
						if isTouch(i) then
							state.tuckIn = i
						end
						state.tuck = true
						setTuckDown(true)
						animTuck(0.9, 0.08)
						push()
					end
				end,
				[React.Event.InputEnded] = function(_, i)
					if isTouch(i) or i.UserInputType == Enum.UserInputType.MouseButton1 then
						state.tuck = false
						setTuckDown(false)
						animTuck(1, 0.2, Enum.EasingStyle.Back)
						push()
					end
				end,
			}),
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
