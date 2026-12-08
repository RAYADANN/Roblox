--!strict
-- Мелкие хелперы разметки (design px внутри Scaled-корня). Только обёртки над React.createElement.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)

local e = React.createElement
local Ui = {}

Ui.e = e

function Ui.corner(r: UDim?): React.Node
	return e("UICorner", { CornerRadius = r or theme.Radius.hud })
end

function Ui.stroke(color: Color3?, thickness: number?, transparency: number?): React.Node
	return e("UIStroke", {
		Color = color or theme.Colors.ink,
		Thickness = thickness or theme.Stroke.edge,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Ui.pad(all: number, x: number?): React.Node
	return e("UIPadding", {
		PaddingTop = UDim.new(0, all),
		PaddingBottom = UDim.new(0, all),
		PaddingLeft = UDim.new(0, x or all),
		PaddingRight = UDim.new(0, x or all),
	})
end

function Ui.list(dir: "x" | "y", gap: number, hAlign: Enum.HorizontalAlignment?, vAlign: Enum.VerticalAlignment?): React.Node
	return e("UIListLayout", {
		FillDirection = if dir == "x" then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = hAlign or Enum.HorizontalAlignment.Center,
		VerticalAlignment = vAlign or Enum.VerticalAlignment.Center,
	})
end

-- Вертикальный градиент «светлее сверху» поверх заливки (объём карточек/кнопок).
function Ui.sheen(strength: number?): React.Node
	local s = strength or 0.18
	return e("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1 - s, 1 - s, 1 - s)),
	})
end

export type TextProps = {
	text: string,
	size: number?, -- design px
	color: Color3?,
	face: Font?,
	stroke: number?, -- толщина обводки (0/nil — без; текст поверх 3D/ярких фонов — с обводкой)
	strokeColor: Color3?,
	xAlign: Enum.TextXAlignment?,
	yAlign: Enum.TextYAlignment?,
	boxSize: UDim2?,
	position: UDim2?,
	anchor: Vector2?,
	autoX: boolean?,
	order: number?,
	z: number?,
	transparency: number?,
	wrap: boolean?,
	rich: boolean?,
	name: string?,
}

function Ui.text(p: TextProps): React.Node
	local strokeT = p.stroke or 0
	return e("TextLabel", {
		Name = p.name,
		BackgroundTransparency = 1,
		Text = p.text,
		TextSize = p.size or theme.TextSize.body,
		TextColor3 = p.color or theme.Colors.text,
		FontFace = p.face or theme.Face.heavy,
		TextXAlignment = p.xAlign or Enum.TextXAlignment.Center,
		TextYAlignment = p.yAlign or Enum.TextYAlignment.Center,
		Size = p.boxSize or (if p.autoX then UDim2.fromOffset(0, p.size or theme.TextSize.body) else UDim2.fromScale(1, 1)),
		AutomaticSize = if p.autoX then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
		Position = p.position,
		AnchorPoint = p.anchor,
		LayoutOrder = p.order,
		ZIndex = p.z,
		TextTransparency = p.transparency or 0,
		TextWrapped = p.wrap or false,
		RichText = p.rich or false,
	}, {
		Stroke = if strokeT > 0
			then e("UIStroke", {
				Color = p.strokeColor or theme.Colors.ink,
				Thickness = strokeT,
				Transparency = p.transparency or 0,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
			})
			else nil,
	})
end

-- Тёмная полупрозрачная пилюля HUD (диалект A).
function Ui.hudPanel(props: { [string]: any }, children: { [string]: React.Node }?): React.Node
	local p = table.clone(props)
	p.BackgroundColor3 = p.BackgroundColor3 or theme.Colors.hudBg
	p.BackgroundTransparency = p.BackgroundTransparency or theme.Colors.hudBgT
	p.BorderSizePixel = 0
	local kids: { [string]: any } = if children then table.clone(children) else {}
	kids.Corner = kids.Corner or Ui.corner(theme.Radius.hud)
	return e("Frame", p, kids)
end

function Ui.fmtInt(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return out
end

function Ui.fmtTime(sec: number): string
	local s = math.max(0, math.ceil(sec))
	return string.format("%d:%02d", s // 60, s % 60)
end

return Ui
