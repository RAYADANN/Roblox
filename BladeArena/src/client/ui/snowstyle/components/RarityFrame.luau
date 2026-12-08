--!nonstrict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/components/RarityFrame.luau, unchanged.
-- RarityFrame (ui-react 07.11): the rim of a rarity card / panel. A UIStroke in the dark shade of the rarity;
-- Mythic (#FF3B5C) gets a turning red/white glint sweep (Style.MythicSweep, 60°/s on the FxClock). Render it as a child of the framed object.
-- v7: Secret — black-rainbow sweep (Style.SecretSweep, 90°/s), +2 px.
-- Props: rarity, thickness (default 3), transparency.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Style = require(script.Parent.Parent.util.Style)
local useFx = require(script.Parent.Parent.hooks.useFx)

local e = React.createElement

local function Rainbow(props)
	local ref = React.useRef(nil)
	useFx.rotate(ref, props.speed or 60)
	return e("UIGradient", { ref = ref, Color = props.color or Style.MythicSweep })
end

-- v7: Secret = black-rainbow sweep (Style.SecretSweep), thicker, faster
local function RarityFrame(props)
	local r = props.rarity or "Common"
	local shimmer = Style.IsShimmer(r)
	local secret = r == "Secret"
	return e("UIStroke", {
		Color = shimmer and Color3.new(1, 1, 1) or Style.RarityEdge(r),
		Thickness = (props.thickness or 3) + (if secret then 2 elseif shimmer then 1 else 0),
		Transparency = props.transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, {
		Rainbow = shimmer and e(Rainbow, { color = if secret then Style.SecretSweep else nil, speed = if secret then 90 else 60 }) or nil,
	})
end

return RarityFrame
