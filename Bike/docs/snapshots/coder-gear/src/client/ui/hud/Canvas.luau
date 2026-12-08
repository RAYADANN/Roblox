--!nonstrict
-- Canvas (Snowboard ui 09.11, = Kart ui/hud/Canvas): a full-screen design space with ONE UIScale (UI_ADAPTIVITY).
--   mode "hud"  — 1280×720 base, Theme.UiScale (phone / tablet / desktop tier = structure only)
--   mode "tall" — lobby: 1920×1010 reference (Kart Arena lobby measurements), scale = screen height / 1010
-- Props: mode, render(designW, designH, tier, scale) → children.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Theme = require(script.Parent.Parent.Theme)

local e = React.createElement
local TALL_PHONE = 1.18

local function Canvas(props)
	local size, setSize = React.useState(Vector2.new(1280, 720))
	local scale, tier
	if props.mode == "tall" then
		tier = Theme.Tier(size)
		-- ui-phone-audit (12.11): on a phone the 1920×1010 lobby was ×0.377 (tiles 45 pt, XP text 7 pt) → ×1.18
		-- (the lobby has its own phone column layout to stay out of the topbar and the thumbstick)
		scale = math.max(0.25, size.Y / 1010) * (if tier == "phone" then TALL_PHONE else 1)
	else
		scale, tier = Theme.UiScale(size)
	end
	local dw, dh = size.X / scale, size.Y / scale
	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		[React.Change.AbsoluteSize] = function(rbx)
			if rbx.AbsoluteSize.X > 0 then
				setSize(rbx.AbsoluteSize)
			end
		end,
		ref = function(rbx)
			if rbx and rbx.AbsoluteSize.X > 0 then
				task.defer(setSize, rbx.AbsoluteSize)
			end
		end,
	}, {
		Root = e("Frame", {
			Size = UDim2.fromOffset(dw, dh),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
		}, {
			Scale = e("UIScale", { Scale = scale }),
			Content = e(React.Fragment, nil, props.render(dw, dh, tier, scale)),
		}),
	})
end

return Canvas
