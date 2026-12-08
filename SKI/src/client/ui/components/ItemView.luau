--!nonstrict
-- ItemView (Snowboard ui v4, 10.11): a 3D preview in a ViewportFrame for the LOCKER / shop cards — the model comes from
-- `build()` (util/Cosmetics: gear, board with the constructor, rider, effect look), rebuilt when `key` changes. The
-- camera fits the model's bounding box from `dir` (default 3/4 from the front-right, above). spin (deg/s) — ONLY the big
-- preview of a screen spins (studio rule). Props: key (string, rebuild), build() → Model?, dir (Vector3), fill (1 = fit),
-- fov (30), size, position, anchor, zIndex, spin, empty (text when build returns nil).
-- fx-icons 12.11: image (rbxassetid) — a flat icon from Daniil (CosmeticConfig Icon) is shown INSTEAD of the 3D build
-- (ImageLabel, ScaleType Fit, scaled by `fill`, on top of the card's rarity frame); no image → the 3D preview as before.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local useFx = require(ui.hooks.useFx)
local StrokeText = require(script.Parent.StrokeText)

local e = React.createElement
local DIR = Vector3.new(0.55, 0.35, -1)

local function Spinner(props)
	useFx.spin(props.vf, props.speed)
	return nil
end

local function IconView(props)
	local f = math.clamp((props.fill or 0.9) * 1.08, 0.6, 1)
	return e("Frame", {
		Size = props.size or UDim2.fromScale(1, 1),
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundTransparency = 1,
		ZIndex = props.zIndex,
	}, {
		Icon = e("ImageLabel", {
			Image = props.image,
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(f, f),
			ZIndex = props.zIndex,
		}),
	})
end

local function ViewItem(props)
	local vf = React.useRef(nil)
	local empty, setEmpty = React.useState(false)
	React.useEffect(function()
		local v = vf.current
		if not v then
			return nil
		end
		local ok, m = pcall(props.build)
		if not (ok and m) then
			if not ok then
				warn("[ItemView] " .. tostring(m))
			end
			setEmpty(true)
			return nil
		end
		setEmpty(false)
		m.Name = "Icon"
		m.Parent = v
		local cf, size = m:GetBoundingBox()
		local cam = Instance.new("Camera")
		cam.FieldOfView = props.fov or 30
		local r = size.Magnitude * 0.5
		local dist = r / math.tan(math.rad(cam.FieldOfView / 2)) * (props.fill or 0.9)
		local c = cf.Position
		local dir = (props.dir or DIR).Unit
		cam.CFrame = CFrame.lookAt(c + dir * dist, c)
		cam.Parent = v
		v.CurrentCamera = cam
		v:SetAttribute("Center", c)
		return function()
			m:Destroy()
			cam:Destroy()
		end
	end, { props.key })
	return e("ViewportFrame", {
		ref = vf,
		Size = props.size or UDim2.fromScale(1, 1),
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(175, 180, 195),
		LightColor = Color3.fromRGB(255, 250, 240),
		LightDirection = Vector3.new(-0.6, -1.4, -0.8),
		ZIndex = props.zIndex,
	}, {
		Spin = props.spin and e(Spinner, { vf = vf, speed = props.spin }) or nil,
		Empty = empty and e(StrokeText, { text = props.empty or "", textSize = 22, scaled = true, size = UDim2.fromScale(0.9, 0.3), position = UDim2.fromScale(0.05, 0.35) }) or nil,
	})
end

local function ItemView(props)
	if props.image and props.image ~= "" then
		return e(IconView, props)
	end
	return e(ViewItem, props)
end

return ItemView
