--!nonstrict
-- DropIn (ui play-race 14.11): the main button of FREERIDE — DROP IN (start open; the one shine of the screen) or the
-- play_unlocks flow of the old GO slot: UNLOCK [cash] price (next in order, level ok, enough Cash) → confirm; grey
-- LVL n / LOCKED / price with a toast why. Props: state (Unlock.State), line (id), onGo(), onAsk(), size (Vector2),
-- position (UDim2, centre), textSize, corner, popKey, capOffset (px above the button for the «UNLOCK» caption).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local StrokeText = require(ui.components.StrokeText)
local ActionButton = require(ui.components.ActionButton)
local Toast = require(ui.components.Toast)

local e = React.createElement

local function DropIn(props)
	local st = props.state
	local size = props.size or Vector2.new(300, 96)
	local ts = props.textSize or 52
	if st.open then
		return e(ActionButton, {
			look = "buy",
			text = "DROP IN",
			size = UDim2.fromOffset(size.X, size.Y),
			position = props.position,
			textSize = ts,
			corner = props.corner or 24,
			shine = true,
			disabled = props.line == nil,
			popKey = props.popKey,
			zIndex = props.zIndex,
			onActivated = function()
				props.onGo()
			end,
		})
	end
	local can = st.isNext and st.levelOk and st.cashOk
	local text, icon = "LOCKED", nil
	if st.isNext and not st.levelOk then
		text = "LVL " .. tostring(st.level)
	elseif st.isNext then
		text = Style.Commas(st.price)
		icon = e("ImageLabel", { Image = Theme.Img.Cash, BackgroundTransparency = 1, Size = UDim2.fromOffset(ts - 6, ts - 6), LayoutOrder = 1, ZIndex = 3 })
	end
	local p = props.position or UDim2.new()
	return e(React.Fragment, nil, {
		Cap = st.isNext and e(StrokeText, {
			text = if st.index == 1 then "UNLOCK MAP" else "UNLOCK",
			textSize = 22,
			thickness = 2,
			color = if can then Theme.Windows.Play.Title else Theme.Text.Muted,
			size = UDim2.fromOffset(size.X, 26),
			position = p - UDim2.fromOffset(0, size.Y / 2 + (props.capOffset or 18)),
			anchor = Vector2.new(0.5, 0.5),
			zIndex = props.zIndex,
		}) or nil,
		Btn = e(ActionButton, {
			look = if can then "buy" else "locked",
			text = text,
			icon = icon,
			size = UDim2.fromOffset(size.X, size.Y),
			position = p,
			textSize = math.floor(ts * 0.85),
			corner = props.corner or 24,
			shine = can,
			popKey = props.popKey,
			zIndex = props.zIndex,
			onActivated = function()
				if can then
					props.onAsk()
				elseif not st.isNext then
					Toast.show(("Unlock %s first"):format(st.nextName or "the previous start"), "bad")
				elseif not st.levelOk then
					Toast.show(("Reach level %d to unlock"):format(st.level or 1), "bad")
				else
					Toast.show(("Need %s more Cash"):format(Style.Commas(st.need)), "bad")
				end
			end,
		}),
	})
end

return DropIn
