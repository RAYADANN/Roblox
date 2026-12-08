--!nonstrict
-- Offline (ui v1): «While you were away» (Systems.OfflineEarnings {cash, seconds}) — the server already added the Cash;
-- the window only celebrates it. One green «Collect!» (closes). Args: { cash, seconds }.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Theme = require(ui.Theme)
local Format = require(ui.util.Format)
local Window = require(ui.components.Window)
local Button = require(ui.components.Button)
local Text = require(ui.components.Text)
local Icon = require(ui.components.Icon)
local C = require(ui.components.Corner)

local e = React.createElement

local function Offline(props)
	local a = props.args or {}
	local rate = math.floor(Bridge.Cfg.Economy.OfflineRate * 100)
	return e(Window, {
		title = "Welcome back!",
		size = Vector2.new(720, 440),
		visible = props.visible,
		onClose = props.onClose,
		onClosed = props.onClosed,
	}, {
		Col = e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, {
			List = C.list(Enum.FillDirection.Vertical, 10),
			Icon = e(Icon, { id = "Offline", size = UDim2.fromOffset(72, 72), layoutOrder = 1 }),
			Away = e(Text, {
				text = ("Your pets worked for %s while you were away"):format(Format.Span(a.seconds or 0)),
				textSize = Theme.Size.Body + 2,
				size = UDim2.new(1, 0, 0, 30),
				layoutOrder = 2,
			}),
			Cash = e(Text, {
				text = "+" .. Format.Money(a.cash or 0),
				textSize = Theme.Size.Hero,
				color = Theme.Color.Cash,
				stroke = Theme.Color.CashStroke,
				thickness = 5,
				size = UDim2.new(1, 0, 0, 80),
				layoutOrder = 3,
			}),
			Note = e(Text, {
				text = ("Offline income: %d%% of normal"):format(rate),
				textSize = Theme.Size.Small,
				color = Theme.Color.Muted,
				size = UDim2.new(1, 0, 0, 24),
				layoutOrder = 4,
			}),
			Ok = e(Button, {
				text = "Collect!",
				style = "Green",
				shine = true,
				size = UDim2.fromOffset(320, 80),
				layoutOrder = 5,
				onClick = props.onClose,
			}),
		}),
	})
end

return Offline
