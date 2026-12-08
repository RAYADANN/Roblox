--!nonstrict
-- RarityFrame (ui-react 07.11): the rim of a rarity card / panel. A UIStroke in the dark shade of the rarity;
-- Mythic (#FF3B5C) gets a turning red/white glint sweep (Style.MythicSweep, 60°/s on the FxClock). Render it as a child of the framed object.
-- Props: rarity, thickness (default 3), transparency.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Style = require(script.Parent.Parent.util.Style)
local useFx = require(script.Parent.Parent.hooks.useFx)

local e = React.createElement

local function Rainbow()
	local ref = React.useRef(nil)
	useFx.rotate(ref, 60)
	return e("UIGradient", { ref = ref, Color = Style.MythicSweep })
end

local function RarityFrame(props)
	local mythic = props.rarity == "Mythic"
	return e("UIStroke", {
		Color = mythic and Color3.new(1, 1, 1) or Style.RarityEdge(props.rarity or "Common"),
		Thickness = mythic and (props.thickness or 3) + 1 or (props.thickness or 3),
		Transparency = props.transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, {
		Rainbow = mythic and e(Rainbow) or nil,
	})
end

return RarityFrame
