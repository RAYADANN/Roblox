--!nonstrict
-- CardIcon (ui-hud 07.11): ViewportFrame with a skill card's 3D icon (Hud/Icons.SetCard: Assets.Cards / vfx template /
-- placeholder in the rarity colour — the same models everywhere). Props: card, size, position, anchor, zIndex,
-- spin (deg/s — only the card slot spins), transparency.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Icons = require(ui.Parent:WaitForChild("Hud"):WaitForChild("Icons"))
local useFx = require(ui.hooks.useFx)

local e = React.createElement

local function Spinner(props)
	useFx.spin(props.vf, props.speed)
	return nil
end

local function CardIcon(props)
	local vf = React.useRef(nil)
	React.useEffect(function()
		if vf.current then
			Icons.SetCard(vf.current, props.card ~= "" and props.card or nil)
		end
	end, { props.card })
	return e("ViewportFrame", {
		ref = vf,
		Size = props.size or UDim2.fromScale(1, 1),
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundTransparency = 1,
		ImageTransparency = props.transparency or 0,
		Ambient = Color3.fromRGB(170, 170, 190),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-1, -1.4, -0.6),
		ZIndex = props.zIndex or 3,
	}, {
		Spin = props.spin and e(Spinner, { vf = vf, speed = props.spin }) or nil,
	})
end

return CardIcon
