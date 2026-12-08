--!nonstrict
-- Death (ui-hud 07.11, React version of StarterGui.KartDeath + KartDeath.client/KartDeathView): the two buttons at the
-- bottom centre (layout 1:1 with Kart Arena, docs/reports/ui_death.md), now in the shop style (gradient, dots, shine):
--   REVENGE (red, skull) — only when my killer (kart KilledBy) is still there and the Revenge product is on; hides
--     HideBeforeEnd (3) s before the match ends (Daniil 05.11);
--   RESPAWN (green) — dimmed with the "%.3f" countdown until RespawnAt, then bright with a shine; press → respawn.
-- Without REVENGE the RESPAWN button stands alone in the centre. Appears with a pop from below.
-- Props: respawnAt (server time), killer (kart name | nil), revengeOn, onRespawn(), onRevenge(), clock (story:
-- function → «server now»; default workspace:GetServerTimeNow).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local World = require(ui.Parent:WaitForChild("Hud"):WaitForChild("World"))
local FxClock = require(ui.util.FxClock)
local useTween = require(ui.hooks.useTween)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local S = require(script.Parent.HudStyle)

local e = React.createElement

local BTN = Vector2.new(288, 86)
local GAP = 38
local ROW_Y = 901 -- centre of the row, 0.8925 × 1010
local HIDE_BEFORE_END = 3
local HOVER = 1.03

local function Death(props)
	local now = props.clock or function()
		return workspace:GetServerTimeNow()
	end
	local left, setLeft = React.useBinding(math.max(0, (props.respawnAt or 0) - now()))
	local st, setSt = React.useState(function()
		return { ready = (props.respawnAt or 0) - now() <= 0, late = false }
	end)
	local appear, animAppear = useTween(0)
	React.useEffect(function()
		animAppear(1, 0.3, Enum.EasingStyle.Back, nil, 0)
	end, {})
	React.useEffect(function()
		local last = st
		return FxClock.add(function()
			local l = (props.respawnAt or 0) - now()
			setLeft(math.max(0, l))
			local endsAt = World.Attr("MatchEndsAt")
			local late = World.Attr("MatchPhase") == "Play" and endsAt ~= nil and endsAt - now() < HIDE_BEFORE_END
			local ready = l <= 0
			if ready ~= last.ready or late ~= last.late then
				last = { ready = ready, late = late }
				setSt(last)
			end
		end)
	end, { props.respawnAt, props.clock })

	local revenge = props.revengeOn and props.killer ~= nil and not st.late
	local total = revenge and (BTN.X * 2 + GAP) or BTN.X
	local ready = st.ready

	return e("Frame", {
		Name = "Buttons",
		Size = UDim2.fromOffset(total, BTN.Y),
		Position = appear:map(function(a)
			return UDim2.new(0.5, 0, 0, ROW_Y + (1 - a) * 60)
		end),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
	}, {
		Scale = e("UIScale", { Scale = appear:map(function(a)
			return 0.85 + 0.15 * a
		end) }),
		Revenge = revenge and e(Plate, {
			name = "Revenge",
			size = UDim2.fromOffset(BTN.X, BTN.Y),
			position = UDim2.fromOffset(BTN.X / 2, BTN.Y / 2),
			anchor = Vector2.new(0.5, 0.5),
			fill = S.Revenge.fill,
			edge = S.Revenge.edge,
			thickness = 4,
			corner = 16,
			dots = 140,
			hover = HOVER,
			onActivated = props.onRevenge,
		}, {
			Outline = e("ImageLabel", {
				Image = S.Img.Skull,
				ImageColor3 = Color3.new(0, 0, 0),
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(99, 98),
				Position = UDim2.fromOffset(48, BTN.Y / 2),
				AnchorPoint = Vector2.new(0.5, 0.5),
				ZIndex = 3,
			}),
			Skull = e("ImageLabel", {
				Image = S.Img.Skull,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(94, 94),
				Position = UDim2.fromOffset(48, BTN.Y / 2),
				AnchorPoint = Vector2.new(0.5, 0.5),
				ZIndex = 4,
			}),
			Label = e(StrokeText, {
				text = "REVENGE",
				textSize = 40,
				thickness = 3,
				stroke = S.Revenge.text,
				size = UDim2.fromOffset(190, 50),
				position = UDim2.new(0.6476, 0, 0.5, 0),
				anchor = Vector2.new(0.5, 0.5),
				zIndex = 5,
			}),
		}) or nil,
		Respawn = e(Plate, {
			name = "Respawn",
			size = UDim2.fromOffset(BTN.X, BTN.Y),
			position = UDim2.new(1, -BTN.X / 2, 0.5, 0),
			anchor = Vector2.new(0.5, 0.5),
			fill = S.Respawn.fill,
			edge = S.Respawn.edge,
			thickness = 4,
			corner = 16,
			dots = 140,
			shine = ready,
			hover = HOVER,
			disabled = not ready,
			onActivated = function()
				if ready and props.onRespawn then
					props.onRespawn()
				end
			end,
		}, {
			Label = e(StrokeText, {
				text = "RESPAWN",
				textSize = 52,
				thickness = 3.5,
				color = ready and Color3.new(1, 1, 1) or Color3.fromRGB(152, 152, 152),
				stroke = S.Respawn.text,
				size = UDim2.fromOffset(270, 56),
				position = UDim2.fromScale(0.5, 0.5),
				anchor = Vector2.new(0.5, 0.5),
				zIndex = 4,
			}),
			Dim = not ready and e("Frame", {
				Size = UDim2.new(1, 0, 1, 0),
				BackgroundColor3 = Color3.new(0, 0, 0),
				BackgroundTransparency = 0.6,
				ZIndex = 6,
			}, { Corner = e("UICorner", { CornerRadius = UDim.new(0, 16) }) }) or nil,
			Countdown = not ready and e("TextLabel", {
				Text = left:map(function(l)
					return ("%.3f"):format(l)
				end),
				FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json"),
				TextSize = 46,
				TextColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 7,
			}, {
				Stroke = e("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 3, LineJoinMode = Enum.LineJoinMode.Round }),
			}) or nil,
		}),
	})
end

return Death
