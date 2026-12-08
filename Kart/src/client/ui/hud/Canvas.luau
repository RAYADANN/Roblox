--!nonstrict
-- Canvas (ui-hud 07.11): a full-screen design space with ONE UIScale, children laid out in design px.
--   mode "hud"  — the combat HUD: 1280×720 base, AnimeTycoon ViewportLayout scale (Hud/Theme AT.uiScale), tier
--   mode "tall" — lobby / death: 1920×1010 reference (Daniil's Kart Arena measurements), scale = screen height / 1010
-- Props: mode, render(designW, designH, tier) → children.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local HudTheme = require(script.Parent.Parent.Parent:WaitForChild("Hud"):WaitForChild("Theme"))

local e = React.createElement
local AT = HudTheme.AT

local function Canvas(props)
	local size, setSize = React.useState(Vector2.new(1280, 720))
	local scale, tier
	if props.mode == "tall" then
		scale = math.max(0.25, size.Y / 1010)
		tier = AT.tier(size)
	else
		scale, tier = AT.uiScale(size)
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
			Content = e(React.Fragment, nil, props.render(dw, dh, tier)),
		}),
	})
end

return Canvas
