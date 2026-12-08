--!nonstrict
-- Window (ui v1): the frame every window shares (Lucky Block shop). Screen dim (tap outside = close), a design canvas
-- (size, design px) fitted into the safe rect with ONE UIScale (UI_ADAPTIVITY: modal fit), orange header bar with the
-- big title + optional tabs + red X, brown body. Motion (studio-ui §4): open 0.85 → 1 ease-out Back 0.28 s + dim fade,
-- close 0.14 s ease-in → onClosed().
-- Props: title, size (Vector2 design, default 960 × 600), visible, onClose (X / dim), onClosed, header (element in
-- the header after the title, e.g. Tabs), titleColor, children (laid out inside the body, design px; padding 20).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Theme = require(script.Parent.Parent.Theme)
local Layout = require(script.Parent.Parent.util.Layout)
local useLayout = require(script.Parent.Parent.hooks.useLayout)
local useTween = require(script.Parent.Parent.hooks.useTween)
local Panel = require(script.Parent.Panel)
local Text = require(script.Parent.Text)
local CloseButton = require(script.Parent.CloseButton)
local C = require(script.Parent.Corner)

local e = React.createElement
local M = Theme.Motion
local HEADER = 92
local MARGIN = 14

local TITLE_GRAD = ColorSequence.new(Color3.fromRGB(255, 255, 210), Color3.fromRGB(255, 214, 60))

local function Window(props)
	local layout = useLayout()
	local size = props.size or Vector2.new(960, 600)
	local a, animate = useTween(0)

	React.useEffect(function()
		if props.visible ~= false then
			animate(1, M.OpenTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
		else
			animate(0, M.CloseTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In, nil, 0, function()
				if props.onClosed then
					props.onClosed()
				end
			end)
		end
		return nil
	end, { props.visible })

	-- fit: first try the whole screen height — if the canvas then stays horizontally between the Roblox top-bar
	-- button groups (TopbarInset.Min.X … Max.X), it may use the top rows too (matters on phones: +15 % size);
	-- otherwise keep below the top bar
	local inset = GuiService.TopbarInset
	local top = inset.Max.Y
	local full = Vector2.new(layout.size.X - MARGIN * 2, layout.size.Y - MARGIN * 2)
	local fit = Layout.Fit(size, full, 1.25)
	local cy = layout.size.Y / 2
	local w = size.X * fit
	local left = (layout.size.X - w) / 2
	if top > 0 and not (left >= inset.Min.X and left + w <= inset.Max.X) then
		local avail = Vector2.new(layout.size.X - MARGIN * 2, layout.size.Y - top - MARGIN * 2)
		fit = Layout.Fit(size, avail, 1.25)
		cy = top + MARGIN + avail.Y / 2
	end

	local body = {
		Pad = C.pad(20, 18, 20, 20),
	}
	for k, v in props.children or {} do
		body[k] = v
	end

	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, {
		Dim = e("TextButton", {
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Theme.Color.Dim,
			BackgroundTransparency = a:map(function(x)
				return 1 - 0.5 * math.clamp(x, 0, 1)
			end),
			BorderSizePixel = 0,
			ZIndex = 1,
			[React.Event.Activated] = function()
				if props.onClose then
					props.onClose()
				end
			end,
		}),
		Canvas = e("Frame", {
			Size = UDim2.fromOffset(size.X, size.Y),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, cy),
			BackgroundTransparency = 1,
			ZIndex = 2,
			Visible = a:map(function(x)
				return x > 0.02
			end),
		}, {
			Scale = e("UIScale", {
				Scale = a:map(function(x)
					return fit * (M.OpenFrom + (1 - M.OpenFrom) * x)
				end),
			}),
			-- swallow clicks so tapping the window does not hit the dim
			Block = e("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1 }),
			Body = e(Panel, {
				kind = "Body",
				size = UDim2.new(1, 0, 1, -(HEADER - 14)),
				position = UDim2.fromOffset(0, HEADER - 14),
				zIndex = 2,
				stroke = Theme.Stroke.Thick,
			}, {
				Content = e("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 1, -14),
					Position = UDim2.fromOffset(0, 14),
					ZIndex = 3,
				}, body),
			}),
			Header = e(Panel, {
				kind = "Header",
				size = UDim2.new(1, 0, 0, HEADER),
				zIndex = 5,
				stroke = Theme.Stroke.Thick,
			}, {
				Title = e(Text, {
					text = props.title or "",
					textSize = 50,
					autoX = true,
					size = UDim2.new(0, 0, 1, -8),
					position = UDim2.fromOffset(26, 2),
					gradient = TITLE_GRAD,
					gradientRotation = 90,
					thickness = 4.5,
					xAlign = Enum.TextXAlignment.Left,
					zIndex = 6,
				}),
				Extra = props.header and e("Frame", {
					BackgroundTransparency = 1,
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -104, 0.5, 0),
					Size = UDim2.new(1, -360, 1, 0),
					ZIndex = 6,
				}, {
					List = C.list(Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Right),
					Item = props.header,
				}) or nil,
				Close = e(CloseButton, {
					anchor = Vector2.new(1, 0.5),
					position = UDim2.new(1, -14, 0.5, 2),
					zIndex = 7,
					onClick = props.onClose,
				}),
			}),
		}),
	})
end

return Window
