--!nonstrict
-- Button (ui v1): the juicy Lucky Block button — rounded face with a top→bottom gradient, light top band, thick dark
-- edge and a bottom «thickness» that disappears when pressed (the face sinks), press squeeze 0.93 + spring back.
-- Props: text, sub (2nd line, e.g. "Level 5"), icon (ui/Icons id, left of the text), style (Theme.Button key, "Green"),
-- size (UDim2, default 200 × 64), position, anchor, zIndex, layoutOrder, textSize, onClick, disabled (gray, no click),
-- shine (idle light sweep every ~3 s — only the ONE main action of a screen), iconOnly (big icon, label under it).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Theme = require(script.Parent.Parent.Theme)
local C = require(script.Parent.Corner)
local Text = require(script.Parent.Text)
local Icon = require(script.Parent.Icon)
local usePress = require(script.Parent.Parent.hooks.usePress)
local join = require(script.Parent.Parent.util.join)

local e = React.createElement
local THICK = 6

local function useShine(on: boolean)
	local off, setOff = React.useBinding(-1)
	React.useEffect(function()
		if not on then
			return nil
		end
		local t0 = os.clock() + math.random() * 1.5
		local c = RunService.Heartbeat:Connect(function()
			local x = ((os.clock() - t0) % 3.2) / 0.7 -- 0.7 s sweep, then a pause
			setOff(if x <= 1 then -1 + 2 * x else 2)
		end)
		return function()
			c:Disconnect()
		end
	end, { on })
	return off
end

local function Button(props)
	local style = Theme.Button[if props.disabled then "Gray" else props.style or "Green"] or Theme.Button.Green
	local scale, events, down = usePress({ disabled = props.disabled })
	local shine = useShine(props.shine == true and not props.disabled)
	local size = props.size or UDim2.fromOffset(200, 64)
	local ts = props.textSize or Theme.Size.Big
	local face = down:map(function(d)
		return if d and not props.disabled then UDim2.fromOffset(0, THICK - 1) else UDim2.fromOffset(0, 0)
	end)

	local label
	if props.iconOnly then
		label = {
			Icon = e(Icon, {
				id = props.icon,
				size = UDim2.fromScale(0.62, 0.62),
				position = UDim2.fromScale(0.5, 0.44),
				anchor = Vector2.new(0.5, 0.5),
				zIndex = 4,
			}),
			Label = props.text and e(Text, {
				text = props.text,
				textSize = ts,
				scaled = true,
				size = UDim2.new(1.1, 0, 0.34, 0),
				position = UDim2.fromScale(0.5, 1.02),
				anchor = Vector2.new(0.5, 1),
				zIndex = 5,
			}) or nil,
		}
	else
		label = {
			Row = e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4 }, {
				List = C.list(Enum.FillDirection.Horizontal, 8),
				Pad = C.pad(10, 2, 10, 4),
				Icon = props.icon and e(Icon, {
					id = props.icon,
					size = UDim2.new(0, ts * 1.25, 0, ts * 1.25),
					layoutOrder = 1,
					zIndex = 4,
				}) or nil,
				Col = e("Frame", {
					BackgroundTransparency = 1,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromScale(0, 1),
					LayoutOrder = 2,
					ZIndex = 4,
				}, {
					List = C.list(Enum.FillDirection.Vertical, -2),
					Main = e(Text, {
						text = props.text or "",
						textSize = ts,
						autoX = true,
						size = UDim2.new(0, 0, 0, ts * 1.1),
						stroke = Theme.Darken(style.Edge, 0.2),
						layoutOrder = 1,
						zIndex = 5,
					}),
					Sub = props.sub and e(Text, {
						text = props.sub,
						textSize = math.floor(ts * 0.62),
						autoX = true,
						size = UDim2.new(0, 0, 0, ts * 0.7),
						stroke = Theme.Darken(style.Edge, 0.2),
						layoutOrder = 2,
						zIndex = 5,
					}) or nil,
				}),
			}),
		}
	end

	return e(
		"TextButton",
		join(events, {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Size = size,
			Position = props.position,
			AnchorPoint = props.anchor,
			ZIndex = props.zIndex,
			LayoutOrder = props.layoutOrder,
			Visible = props.visible,
			Active = not props.disabled,
			[React.Event.Activated] = function()
				if not props.disabled and props.onClick then
					props.onClick()
				end
			end,
		}),
		{
			Scale = e("UIScale", { Scale = scale }),
			-- bottom thickness (the dark edge under the face)
			Base = e("Frame", {
				Size = UDim2.new(1, 0, 1, -THICK),
				Position = UDim2.fromOffset(0, THICK),
				BackgroundColor3 = style.Edge,
				BorderSizePixel = 0,
				ZIndex = 1,
			}, {
				Corner = C.corner(Theme.Radius.M),
				Stroke = C.stroke(Theme.Darken(style.Edge, 0.35), 3),
			}),
			Face = e("Frame", {
				Size = UDim2.new(1, 0, 1, -THICK),
				Position = face,
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				ZIndex = 2,
				ClipsDescendants = false,
			}, join({
				Corner = C.corner(Theme.Radius.M),
				Stroke = C.stroke(Theme.Darken(style.Edge, 0.35), 3),
				Gradient = C.gradient(style.Top, style.Bot),
				Light = e("Frame", {
					Size = UDim2.new(1, -12, 0.36, 0),
					Position = UDim2.fromOffset(6, 4),
					BackgroundColor3 = style.Light,
					BackgroundTransparency = 0.45,
					BorderSizePixel = 0,
					ZIndex = 3,
				}, { Corner = C.corner(Theme.Radius.S) }),
				Shine = props.shine and e("Frame", {
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BorderSizePixel = 0,
					ZIndex = 3,
				}, {
					Corner = C.corner(Theme.Radius.M),
					Gradient = e("UIGradient", {
						Rotation = 20,
						Offset = shine:map(function(x)
							return Vector2.new(x, 0)
						end),
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 1),
							NumberSequenceKeypoint.new(0.42, 1),
							NumberSequenceKeypoint.new(0.5, 0.45),
							NumberSequenceKeypoint.new(0.58, 1),
							NumberSequenceKeypoint.new(1, 1),
						}),
					}),
				}) or nil,
			}, label)),
		}
	)
end

return Button
