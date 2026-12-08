--!strict
-- Окно Ranked: общие куски (карта с градиентом и лучами, полоса прогресса Elo, «✦ 0 Elo», статистика).
-- Только компоненты/токены кита; декор — наши 3D-рендеры и текстуры кита (sunburst, spark), без векторных примитивов.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local RankedData = require(script.Parent.RankedData)
local e = React.createElement
local T = Kit.Tokens

local RankUi = {}

-- Цвета карт по тиру (верх → низ). Bronze — как RA (11/12): медный верх, тёмный низ.
local TIER_CARD = {
	Bronze = { "#8A5232", "#2A1D18" },
	Silver = { "#5C6474", "#1C1F26" },
	Gold = { "#8A6A1E", "#2A2210" },
	Platinum = { "#2A6E6C", "#132322" },
	Diamond = { "#2A4E8E", "#121B2E" },
	Masters = { "#3E3490", "#17142E" },
	Legendary = { "#8E1E30", "#2A0F14" },
	Pro = { "#1E7A44", "#0F2418" },
} :: { [string]: { string } }

function RankUi.tierColors(tier: string): (Color3, Color3)
	local c = TIER_CARD[tier] or TIER_CARD.Bronze
	return T.hex(c[1]), T.hex(c[2])
end

export type CardProps = {
	size: UDim2,
	position: UDim2?,
	top: Color3,
	bottom: Color3,
	rays: { color: Color3, transparency: number, size: number?, center: Vector2? }?,
	children: any?,
	clip: boolean?,
}

-- Карта: UICorner 12, вертикальный градиент, по желанию лучи (sunburst кита) за содержимым.
function RankUi.Card(p: CardProps)
	local kids: { [string]: any } = {
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }),
		G = e("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(p.top, p.bottom),
		}),
		S = e("UIStroke", { Color = T.C.rowStroke, Thickness = 1, Transparency = 0.5 }),
	}
	if p.rays then
		local r = p.rays
		kids.Rays = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale((r.center or Vector2.new(0.5, 0.5)).X, (r.center or Vector2.new(0.5, 0.5)).Y),
			Size = UDim2.fromOffset(r.size or 700, r.size or 700),
			BackgroundTransparency = 1,
			Image = T.Tex.sunburst,
			ImageColor3 = r.color,
			ImageTransparency = r.transparency,
			ZIndex = 0,
		})
	end
	return e("Frame", {
		Size = p.size,
		Position = p.position,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ClipsDescendants = p.clip ~= false,
	}, {
		K = e(React.Fragment, nil, kids),
		Content = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, p.children),
	})
end

-- Полоса прогресса Elo (тёмная подложка, заливка цветом ранга, доезжает Quart Out). text — подпись внутри (Pass).
function RankUi.Bar(p: { frac: number, size: Vector2, position: UDim2, color: Color3, text: string?, textSize: number? })
	local fill = Kit.Motion.useAnimated(p.frac, 0.55)
	return e("Frame", {
		Position = p.position,
		Size = UDim2.fromOffset(p.size.X, p.size.Y),
		BackgroundColor3 = T.hex("#0E1014"),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Fill = e("Frame", {
			Size = fill:map(function(v: number)
				local f = math.clamp(v, 0, 1)
				-- минимум — кружок (RA: точка цвета ранга при 0 Elo)
				return UDim2.new(f, if f < 1 then p.size.Y else 0, 1, 0)
			end),
			BackgroundColor3 = p.color,
			BorderSizePixel = 0,
		}, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
		Text = if p.text
			then e(Txt.T, { text = p.text, size = p.textSize or 16, stroke = 1.5, box = UDim2.fromScale(1, 1), z = 3 })
			else nil,
	})
end

-- «✦ 0 Elo» (искра кита + число ExtraBold + «Elo» Bold), докрутка числа.
function RankUi.EloLine(p: { elo: number, size: number, position: UDim2, anchor: Vector2? })
	local txt = Kit.Motion.useCountText(p.elo, function(v)
		return RankedData.fmtElo(v)
	end)
	local s = p.size
	return e("Frame", {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, s + 6),
		Position = p.position,
		AnchorPoint = p.anchor or Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
	}, {
		L = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, math.floor(s * 0.3)),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Spark = e("ImageLabel", {
			Size = UDim2.fromOffset(math.floor(s * 0.85), math.floor(s * 0.85)),
			BackgroundTransparency = 1,
			Image = T.Tex.spark,
			ImageColor3 = T.hex("#FFD84A"),
			LayoutOrder = 1,
		}),
		N = e(Txt.T, { text = txt, size = s, stroke = 2, order = 2 }),
		E = e(Txt.T, { text = RankedData.Text.elo, size = math.floor(s * 0.62), font = T.Font.Bold, stroke = 1.5, order = 3 }),
	})
end

-- Статистика MATCHES / WINS / BEST (3 колонки по центрам xs).
function RankUi.Stats(p: { values: { number }, xs: { number }, y: number, size: number?, labelSize: number? })
	local labels = { RankedData.Text.matches, RankedData.Text.wins, RankedData.Text.best }
	local kids: { [string]: any } = {}
	for i = 1, 3 do
		kids["V" .. i] = e(Txt.T, {
			text = RankedData.fmtElo(p.values[i]),
			size = p.size or 30,
			stroke = 2,
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.fromOffset(p.xs[i], p.y),
		})
		kids["L" .. i] = e(Txt.T, {
			text = labels[i],
			size = p.labelSize or 15,
			font = T.Font.Bold,
			color = T.C.textSecondary,
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.fromOffset(p.xs[i], p.y + 27),
		})
	end
	return e(React.Fragment, nil, kids)
end

return RankUi
