--!nonstrict
-- ItemViewport (ui-react 07.11): ViewportFrame with an item model (util/ItemModels: karts, skill cards). Kill effects
-- and anything without a model show `glyph` (initials) + a NEED_ICON_<name> marker. Props: kind, id, fill (camera
-- distance, 1 = fit), spin (deg/s — ONLY the one preview model of a screen spins), glyph, glyphSize, size, position,
-- anchor, zIndex, needIcon (name of the NEED_ICON marker).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ItemModels = require(script.Parent.Parent.util.ItemModels)
local useFx = require(script.Parent.Parent.hooks.useFx)
local StrokeText = require(script.Parent.StrokeText)

local e = React.createElement

local function initials(name: string): string
	local s = ""
	for w in name:gmatch("%a+") do
		s ..= w:sub(1, 1):upper()
	end
	return s:sub(1, 2)
end

local function Spinner(props)
	useFx.spin(props.vfRef, props.speed)
	return nil
end

local function ItemViewport(props)
	local vfRef = React.useRef(nil)
	local hasModel, setHasModel = React.useState(props.kind ~= "KillFx")
	React.useEffect(function()
		local vf = vfRef.current
		if vf then
			setHasModel(ItemModels.fill(vf, props.kind, props.id, props.fill))
		end
	end, { props.kind, props.id, props.fill })
	return e("Frame", {
		Size = props.size or UDim2.fromScale(1, 1),
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundTransparency = 1,
		ZIndex = props.zIndex,
	}, {
		View = e("ViewportFrame", {
			ref = vfRef,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Ambient = Color3.fromRGB(170, 170, 185),
			LightColor = Color3.fromRGB(255, 250, 240),
			LightDirection = Vector3.new(-1, -1.4, -0.6),
			Visible = hasModel,
			ZIndex = 2,
		}),
		Spin = props.spin and hasModel and e(Spinner, { vfRef = vfRef, speed = props.spin }) or nil,
		NeedIcon = not hasModel and e("Frame", {
			Name = "NEED_ICON_" .. (props.needIcon or props.id or "Item"),
			Size = UDim2.fromScale(0.62, 0.62),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 2,
		}) or nil,
		Glyph = not hasModel and e(StrokeText, {
			text = initials(props.glyph or props.id or "?"),
			textSize = props.glyphSize or 64,
			thickness = 3,
			zIndex = 3,
		}) or nil,
	})
end

return ItemViewport
