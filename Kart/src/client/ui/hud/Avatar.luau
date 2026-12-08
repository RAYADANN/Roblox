--!nonstrict
-- Avatar (ui-hud 07.11; ui-hud2 07.11): a kart's face. Every participant gets a real-looking avatar (Daniil 07.11):
--   players — their AvatarHeadShot (rbxthumb, no yield; = Players:GetUserThumbnailAsync HeadShot, without the yield);
--   bots    — face = kart attribute BotFace → their random-HumanoidDescription head (BotService/Persona on the server)
--             in a ViewportFrame (BotFace: prepared once per id, cached); until it arrives — the initial of the name.
-- Props: name (kart name = UserId for players), display, color, face (bot face id), size (px), corner, zIndex.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local BotFace = require(script.Parent.BotFace)

local e = React.createElement

local function userIdOf(name: string?): number?
	local id = tonumber(name)
	if id and id > 0 and Players:GetPlayerByUserId(id) then
		return id
	end
	return nil
end

local function initial(display: string): string
	local last = display:match("([^%s_]+)%s*$") or display
	local ok, cp = pcall(utf8.codepoint, last, 1, 1)
	return ok and cp and string.upper(utf8.char(cp)) or "?"
end

-- bot head in a ViewportFrame; onReady(false) when there is no model (→ letter)
local function BotHead(props)
	local ref = React.useRef(nil)
	local ready, setReady = React.useState(nil)
	React.useEffect(function()
		local alive = true
		local clone, cam
		BotFace.get(props.face, function(entry)
			local vf = ref.current
			if not alive or not vf then
				return
			end
			if not entry then
				setReady(false)
				return
			end
			clone = entry.model:Clone()
			cam = Instance.new("Camera")
			cam.FieldOfView = entry.fov
			cam.CFrame = entry.cam
			cam.Parent = vf
			vf.CurrentCamera = cam
			clone.Parent = vf
			setReady(true)
		end)
		return function()
			alive = false
			if clone then
				clone:Destroy()
			end
			if cam then
				cam:Destroy()
			end
		end
	end, { props.face })
	return e(React.Fragment, nil, {
		View = e("ViewportFrame", {
			ref = ref,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Ambient = Color3.fromRGB(165, 165, 175),
			LightColor = Color3.fromRGB(255, 250, 240),
			LightDirection = Vector3.new(-0.5, -1, -0.8),
			ZIndex = 2,
		}, { Corner = e("UICorner", { CornerRadius = UDim.new(0, props.corner) }) }),
		Letter = ready ~= true and e(StrokeText, {
			text = initial(props.display),
			textSize = math.floor(props.d * 0.55),
			thickness = 2.5,
			zIndex = 3,
		}) or nil,
	})
end

local function Avatar(props)
	local d = props.size or 52
	local uid = userIdOf(props.name)
	local display = tostring(props.display or props.name or "?")
	local face = not uid and type(props.face) == "string" and props.face ~= "" and props.face or nil
	return e("Frame", {
		Size = UDim2.fromOffset(d, d),
		Position = props.position or UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = props.color or Color3.fromRGB(62, 76, 130),
		ClipsDescendants = true,
		ZIndex = props.zIndex or 2,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, props.corner or math.floor(d * 0.22)) }),
		Shade = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(165, 165, 175)) }),
		Img = uid and e("ImageLabel", {
			Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(uid),
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 2,
		}) or nil,
		Bot = face and e(BotHead, { key = face, face = face, display = display, d = d, corner = props.corner or math.floor(d * 0.22) }) or nil,
		Letter = not uid and not face and e(StrokeText, {
			text = initial(display),
			textSize = math.floor(d * 0.55),
			thickness = 2.5,
			zIndex = 3,
		}) or nil,
	})
end

return Avatar
