--!nonstrict
-- BoardRows (lb 19.11, Daniil: «текст табло прижат к левому краю — по центру»): общая вёрстка трёх табло лобби
-- TOP RIDERS (world/LeaderBoard), TOP SPENDERS и MOST PLAYED (world/StatBoards). Холст 585 × 335 (SurfaceGui
-- FixedSize на ScreenPlane модели LeaderBoardFrame). Заголовок (иконка + текст) — одной группой по центру; 10 строк
-- одной колонкой по центру панели, внутри строки колонки: место (медаль 1–3) | ник (влево) | значение (вправо).
-- Только картинки проекта (Theme.Img) и простые плашки строк — без векторной декоративной графики.
--   BoardRows.Frame(host, title, icon) → api { setTitle(text), render(list, me, valueOf, valueColor, empty, iconOf?) }
--   list[i] = { userId, name, ... }; valueOf(entry) → string.
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)

local BoardRows = {}

local rgb = Color3.fromRGB
local FONT = Style.Font
BoardRows.W, BoardRows.H = 585, 335
local H = BoardRows.H
local ROWS = 10
local ROW_W = 480 -- блок строк по центру: поля (585 − 480) / 2 с каждой стороны
local ROW_H, ROW_GAP = 24, 2.6
local TOP = 62
local MEDAL = 24
local PLACE = { Theme.Hud.Gold, { fill = { rgb(240, 248, 255), rgb(196, 206, 226), rgb(130, 145, 175) }, edge = rgb(50, 60, 90) },
	{ fill = { rgb(255, 200, 150), rgb(226, 136, 70), rgb(160, 80, 30) }, edge = rgb(80, 35, 10) } }

local function new(class: string, parent: Instance?, props: { [string]: any }): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end
local function corner(o, r)
	new("UICorner", o, { CornerRadius = UDim.new(0, r) })
end
local function grad(o, colors)
	new("UIGradient", o, { Color = Theme.Seq(colors), Rotation = 90 })
end
local function label(parent, props)
	local l = new("TextLabel", parent, {
		BackgroundTransparency = 1,
		FontFace = FONT,
		TextColor3 = Color3.new(1, 1, 1),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 3,
	})
	for k, v in props do
		if k ~= "Stroke" then
			l[k] = v
		end
	end
	new("UIStroke", l, { Color = props.Stroke or Theme.Color.Ink, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round })
	return l
end

function BoardRows.Frame(host: Instance, title: string, icon: string?)
	local bg = new("Frame", host, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 })
	grad(bg, { rgb(64, 84, 160), Theme.Color.Panel, rgb(14, 22, 56) })
	new("ImageLabel", bg, {
		Image = Theme.Assets.Dots,
		ImageTransparency = 0.86,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(70, 70),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 1,
	})
	-- заголовок: иконка + текст одной группой строго по центру
	local head = new("Frame", bg, { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 46), ZIndex = 2 })
	new("UIListLayout", head, {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	})
	if icon then
		new("ImageLabel", head, { Image = icon, BackgroundTransparency = 1, Size = UDim2.fromOffset(42, 42), ScaleType = Enum.ScaleType.Fit, LayoutOrder = 1, ZIndex = 3 })
	end
	local titleL = label(head, {
		Text = title,
		TextSize = 34,
		TextColor3 = rgb(140, 225, 255),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 46),
		TextTruncate = Enum.TextTruncate.None,
		LayoutOrder = 2,
	})
	if icon then -- пустой хвост той же ширины, что иконка + отступ: оптический центр группы = центр текста
		new("Frame", head, { BackgroundTransparency = 1, Size = UDim2.fromOffset(42, 42), LayoutOrder = 3 })
	end
	local rows = new("Frame", bg, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, TOP),
		Size = UDim2.fromOffset(ROW_W, H - TOP - 6),
		BackgroundTransparency = 1,
		ZIndex = 2,
	})
	local api = {}
	function api.setTitle(text: string)
		titleL.Text = text
	end
	function api.render(list, me: number, valueOf: (any) -> string, valueColor: Color3, empty: string, iconOf: ((any) -> string?)?)
		for _, c in rows:GetChildren() do
			c:Destroy()
		end
		if #list == 0 then
			label(rows, { Text = empty, TextSize = 24, TextColor3 = Theme.Text.Muted, Position = UDim2.fromOffset(0, 100), Size = UDim2.new(1, 0, 0, 30), TextXAlignment = Enum.TextXAlignment.Center })
			return
		end
		for i, en in list do
			if i > ROWS then
				break
			end
			local mine = en.userId == me
			local r = new("Frame", rows, {
				Position = UDim2.fromOffset(0, (i - 1) * (ROW_H + ROW_GAP)),
				Size = UDim2.fromOffset(ROW_W, ROW_H),
				BackgroundColor3 = if mine then rgb(70, 140, 255) else Theme.Color.InkDeep,
				BackgroundTransparency = if mine then 0.15 else (if i % 2 == 1 then 0.4 else 0.6),
				ZIndex = 2,
			})
			corner(r, 8)
			local medal = new("Frame", r, {
				Position = UDim2.fromOffset(8, (ROW_H - MEDAL) / 2),
				Size = UDim2.fromOffset(MEDAL, MEDAL),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = if i <= 3 then 0 else 1,
				ZIndex = 3,
			})
			corner(medal, MEDAL // 2)
			if i <= 3 then
				grad(medal, PLACE[i].fill)
				new("UIStroke", medal, { Color = PLACE[i].edge, Thickness = 1.5 })
			end
			label(medal, { Text = tostring(i), TextSize = 18, Size = UDim2.fromScale(1, 1), Stroke = if i <= 3 then PLACE[i].edge else Theme.Color.Ink })
			label(r, { Text = en.name, TextSize = 21, Position = UDim2.fromOffset(44, 0), Size = UDim2.fromOffset(ROW_W - 44 - 160, ROW_H), TextXAlignment = Enum.TextXAlignment.Left })
			local ic = iconOf and iconOf(en)
			if ic then
				new("ImageLabel", r, { Image = ic, BackgroundTransparency = 1, Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -150, 0.5, 0), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 })
			end
			label(r, { Text = valueOf(en), TextSize = 21, TextColor3 = valueColor, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(136, ROW_H), TextXAlignment = Enum.TextXAlignment.Right })
		end
	end
	return api
end

return BoardRows
