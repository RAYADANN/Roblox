--!nonstrict
-- Avatar (ui-hud 07.11): a kart's face — players: their head-shot (rbxthumb, no yield), bots: the initial of the last
-- word of the display name on the kart colour (same rule as the old Hud/Icons.SetAvatar). Props: name (kart name =
-- UserId for players), display, color, size (px), corner, zIndex.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local StrokeText = require(script.Parent.Parent.components.StrokeText)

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

local function Avatar(props)
	local d = props.size or 52
	local uid = userIdOf(props.name)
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
		Letter = not uid and e(StrokeText, {
			text = initial(tostring(props.display or props.name or "?")),
			textSize = math.floor(d * 0.55),
			thickness = 2.5,
			zIndex = 3,
		}) or nil,
	})
end

return Avatar
