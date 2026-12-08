--!strict
-- Gui (ui v1): plain-Instance builders for world UI (billboards / surface guis update every 0.25 s — no React here,
-- hundreds of labels must stay cheap). Same look as the screen UI: FredokaOne, thick dark outline, rarity colours.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(script.Parent.Parent.Theme)

local Gui = {}
local _ = ReplicatedStorage

export type LabelOpts = {
	text: string?,
	color: Color3?,
	stroke: Color3?,
	thickness: number?,
	height: number?, -- scale of the parent height (list rows)
	order: number?,
	rainbow: boolean?,
	body: boolean?,
}

-- one row of text in a vertical list (TextScaled, outline). Height = share of the billboard height.
function Gui.Label(parent: Instance, name: string, o: LabelOpts): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.LayoutOrder = o.order or 0
	l.Size = UDim2.fromScale(1, o.height or 0.25)
	l.BackgroundTransparency = 1
	l.FontFace = if o.body then Theme.FontBody else Theme.Font
	l.TextScaled = true
	l.Text = o.text or ""
	l.TextColor3 = o.color or Theme.Color.White
	local s = Instance.new("UIStroke")
	s.Color = o.stroke or Theme.Color.Ink
	s.Thickness = o.thickness or 3
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = l
	if o.rainbow then
		Gui.Rainbow(l)
	end
	l.Parent = parent
	return l
end

-- rainbow gradient on a label (Godly / Secret / Rainbow mutation); Gui.Sway() moves all of them
local rainbows: { [UIGradient]: boolean } = setmetatable({}, { __mode = "k" }) :: any
function Gui.Rainbow(o: GuiObject)
	local g = o:FindFirstChild("Rainbow") :: UIGradient?
	if not g then
		local ng = Instance.new("UIGradient")
		ng.Name = "Rainbow"
		ng.Color = Theme.Rainbow
		ng.Parent = o
		g = ng
	end
	rainbows[g :: UIGradient] = true
	if o:IsA("TextLabel") then
		o.TextColor3 = Color3.new(1, 1, 1)
	end
end

function Gui.NoRainbow(o: GuiObject)
	local g = o:FindFirstChild("Rainbow")
	if g then
		g:Destroy()
	end
end

function Gui.Sway(t: number)
	local off = Vector2.new(math.sin(t * 1.6) * 0.35, 0)
	for g in rainbows do
		if g.Parent then
			g.Offset = off
		else
			rainbows[g] = nil
		end
	end
end

-- list layout + optional padding
function Gui.List(parent: Instance, gap: number?, dir: Enum.FillDirection?)
	local l = Instance.new("UIListLayout")
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.FillDirection = dir or Enum.FillDirection.Vertical
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	l.VerticalAlignment = Enum.VerticalAlignment.Bottom
	l.Padding = UDim.new(gap or 0, 0)
	l.Parent = parent
end

-- billboard in studs (shrinks with distance like Lucky Block labels), no light influence
function Gui.Billboard(name: string, adornee: Instance, size: Vector2, offset: Vector3, maxDist: number): BillboardGui
	local b = Instance.new("BillboardGui")
	b.Name = name
	b.Size = UDim2.fromScale(size.X, size.Y)
	b.StudsOffsetWorldSpace = offset
	b.MaxDistance = maxDist
	b.LightInfluence = 0
	b.AlwaysOnTop = false
	b.ResetOnSpawn = false
	b.Adornee = adornee
	return b
end

-- chip: rounded pill frame with a fill + edge (lock / timer chips over items)
function Gui.Chip(parent: Instance, name: string, fill: Color3, height: number, order: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.LayoutOrder = order
	f.Size = UDim2.fromScale(0.62, height)
	f.BackgroundColor3 = fill
	f.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = Theme.Color.Ink
	s.Thickness = 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = f
	f.Parent = parent
	return f
end

return Gui
