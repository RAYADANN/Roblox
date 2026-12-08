--!nonstrict
-- Panel (ui v1): Lucky Block panels. kind = "Body" (brown, the window body) | "Card" (orange product card) | "Inset"
-- (dark brown well) | "Header" (orange-yellow bar) | "Chip" (HUD chip: dark brown, semi-opaque). Thick dark edge.
-- Props: kind, size, position, anchor, zIndex, layoutOrder, radius, stroke (thickness), color (single fill override),
-- top / bot (gradient override), clip, automaticSize, children.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Theme = require(script.Parent.Parent.Theme)
local C = require(script.Parent.Corner)

local e = React.createElement
local col = Theme.Color

local KINDS = {
	Body = { col.BodyTop, col.BodyBot, col.BodyEdge, 0 },
	Card = { col.CardTop, col.CardBot, col.CardEdge, 0 },
	Inset = { col.Inset, col.BodyBot, col.BodyEdge, 0 },
	Header = { col.HeaderTop, col.HeaderBot, col.BodyEdge, 0 },
	Chip = { Color3.fromRGB(92, 50, 22), Color3.fromRGB(62, 32, 12), col.Ink, 0.08 },
}

local function Panel(props)
	local k = KINDS[props.kind or "Body"] or KINDS.Body
	local children = {
		Corner = C.corner(props.radius or Theme.Radius.L),
		Stroke = if props.stroke ~= 0 then C.stroke(props.edge or k[3], props.stroke or Theme.Stroke.Panel) else nil,
		Gradient = C.gradient(props.top or k[1], props.bot or k[2]),
	}
	for key, child in props.children or {} do
		children[key] = child
	end
	return e("Frame", {
		Size = props.size,
		Position = props.position,
		AnchorPoint = props.anchor,
		ZIndex = props.zIndex,
		LayoutOrder = props.layoutOrder,
		BackgroundColor3 = props.color or Color3.new(1, 1, 1),
		BackgroundTransparency = props.transparency or k[4],
		BorderSizePixel = 0,
		ClipsDescendants = props.clip == true,
		AutomaticSize = props.automaticSize,
		Visible = props.visible,
	}, children)
end

return Panel
