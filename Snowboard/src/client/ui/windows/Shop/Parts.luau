--!nonstrict
-- Shop/Parts (Snowboard ui v7, 11.11): small building blocks of the v7 shop — Robux / Cash price buttons, bullet lists,
-- struck-out «value» price, timer text, item thumbnails (board / cosmetic, static ViewportFrame), rarity mini-card with
-- chance %, Secret shimmer text and rim. Only renders; every purchase goes through the callbacks the sections pass in.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local StrokeText = require(ui.components.StrokeText)
local ActionButton = require(ui.components.ActionButton)
local BoardView = require(ui.components.BoardView)
local ItemView = require(ui.components.ItemView)
local RarityFrame = require(ui.components.RarityFrame)
local RarityPlate = require(ui.components.RarityPlate)
local Badge = require(ui.components.Badge)
local Cosmetics = require(ui.util.Cosmetics)
local useFx = require(ui.hooks.useFx)
local useClock = require(ui.hooks.useClock)

local e = React.createElement
local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local P = {}

P.BTN_H = 64 -- finger size: 64 design px (phone canvas ×0.7 ≈ 45 pt)

-- what an id is: { kind = "Board" | "Item", name, rarity, slot? }
function P.info(id: string, kind: string?)
	local Cos, Boards = Bridge.Cfg.Cosmetics, Bridge.Cfg.Boards
	if kind ~= "Item" and Boards.ById[id] then
		local b = Boards.ById[id]
		return { kind = "Board", id = id, name = b.Name, rarity = b.Rarity }
	end
	local it = Cos.ById[id]
	if it then
		return { kind = "Item", id = id, name = it.Name, rarity = it.Rarity, slot = it.Slot }
	end
	return { kind = kind or "Item", id = id, name = Style.Spaced(id), rarity = "Common" }
end

-- slot → short category word for a card
local CAT = { Trail = "TRAIL", CrashFinisher = "CRASH FINISHER", Landing = "LANDING FX", Uber = "UBER FX", Board = "BOARD" }
function P.category(info)
	if info.kind == "Board" then
		return "BOARD"
	end
	return CAT[info.slot or ""] or string.upper(Style.Spaced(info.slot or "Item"))
end

function P.pct(c: number): string
	if c >= 10 then
		return ("%d%%"):format(math.floor(c + 0.5))
	end
	local s = if c >= 1 then ("%.1f"):format(c) else ("%.2f"):format(c)
	s = s:gsub("0+$", ""):gsub("%.$", "")
	return s .. "%"
end

-- 3d 04:12:55 / 04:12:55
function P.timeLeft(sec: number): string
	sec = math.max(0, math.floor(sec))
	local d = sec // 86400
	local h, m, s = (sec % 86400) // 3600, (sec % 3600) // 60, sec % 60
	if d > 0 then
		return ("%dd %02d:%02d:%02d"):format(d, h, m, s)
	end
	return ("%02d:%02d:%02d"):format(h, m, s)
end

local function robuxIcon(size: number)
	return e("ImageLabel", { Image = Theme.Img.Robux, BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size), LayoutOrder = 1 })
end
local function cashIcon(size: number)
	return e("ImageLabel", { Image = Theme.Img.Cash, BackgroundTransparency = 1, Size = UDim2.fromOffset(size * 1.2, size), ScaleType = Enum.ScaleType.Fit, LayoutOrder = 1 })
end

-- green Robux price button. state: nil | "owned" | "equip" | "equipped"
-- Props: price, size (Vector2), position, anchor, onBuy, onEquip, state, shine, textSize, look, cash (Cash icon),
-- count («x3» chip inside the button, left), text (instead of the price, e.g. «LVL 12»)
-- v8: price text ≈ 0.5 × height, currency icon ≈ 0.62 × height (Daniil 13:56: «иконку Robux и цену крупнее»)
function P.Price(props)
	local size = props.size or Vector2.new(220, P.BTN_H)
	local st = props.state
	local ts = props.textSize or math.floor(size.Y * 0.5)
	if st == "owned" or st == "equipped" then
		return e(ActionButton, {
			look = "equipped",
			text = if st == "owned" then "OWNED" else "EQUIPPED",
			size = UDim2.fromOffset(size.X, size.Y),
			position = props.position,
			anchor = props.anchor,
			textSize = math.min(ts, 30),
			corner = 14,
			disabled = true,
		})
	elseif st == "equip" then
		return e(ActionButton, {
			look = "equip",
			text = "EQUIP",
			size = UDim2.fromOffset(size.X, size.Y),
			position = props.position,
			anchor = props.anchor,
			textSize = math.min(ts, 32),
			corner = 14,
			onActivated = props.onEquip,
		})
	end
	local chipW = if props.count then math.floor(size.Y * 0.86) else 0
	local iconS = math.floor(size.Y * 0.62)
	return e(ActionButton, {
		look = props.look or "buy",
		text = props.text or Style.Commas(props.price or 0),
		size = UDim2.fromOffset(size.X, size.Y),
		position = props.position,
		anchor = props.anchor,
		textSize = if props.text then math.min(ts, 30) else ts,
		corner = 14,
		shine = props.shine,
		icon = if props.text then nil elseif props.cash then cashIcon(iconS) else robuxIcon(iconS),
		padLeft = if props.count then chipW + 4 else nil,
		extra = props.count and e("Frame", {
			Size = UDim2.new(0, chipW, 1, -14),
			Position = UDim2.new(0, 7, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = BLACK,
			BackgroundTransparency = 0.72,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
			N = e(StrokeText, { text = props.count, textSize = math.floor(size.Y * 0.4), thickness = 2, zIndex = 4 }),
		}) or nil,
		onActivated = props.onBuy,
	})
end

-- struck-out «value» price: R$ icon + number + red line + optional «−43%» chip
function P.Strike(props)
	local ts = props.textSize or 26
	local text = Style.Commas(props.value or 0)
	local w = Style.TextWidth(text, ts) + ts + 8
	return e("Frame", {
		Size = UDim2.fromOffset(w, ts + 6),
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundTransparency = 1,
		ZIndex = props.zIndex,
		LayoutOrder = props.layoutOrder,
	}, {
		Icon = e("ImageLabel", { Image = Theme.Img.Robux, BackgroundTransparency = 1, ImageTransparency = 0.25, Size = UDim2.fromOffset(ts, ts), Position = UDim2.fromOffset(0, 3) }),
		Num = e(StrokeText, {
			text = text,
			textSize = ts,
			color = rgb(225, 225, 235),
			thickness = 2,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.new(1, -ts - 6, 1, 0),
			position = UDim2.fromOffset(ts + 6, 0),
		}),
		Line = e("Frame", {
			Size = UDim2.new(1, 6, 0, 3),
			Position = UDim2.fromScale(0.5, 0.55),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = -5, -- v8: thinner and flatter — the number stays readable under the line
			BackgroundColor3 = rgb(240, 50, 60),
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			ZIndex = 4,
		}, { Edge = e("UIStroke", { Color = rgb(90, 10, 20), Thickness = 1.5 }) }),
	})
end

-- «−43%» savings chip (red ribbon look, flat — v8: no tilt, it sits in the price row above the button)
function P.Save(props)
	return e("Frame", {
		Size = props.size or UDim2.fromOffset(118, 46),
		Position = props.position,
		AnchorPoint = props.anchor,
		Rotation = props.rotation or 0,
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = props.zIndex or 8,
		LayoutOrder = props.layoutOrder,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
		Fill = e("UIGradient", { Color = Theme.Seq({ rgb(255, 96, 96), Theme.Color.RibbonRed, rgb(150, 18, 32) }), Rotation = 90 }),
		Edge = e("UIStroke", { Color = WHITE, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Label = e(StrokeText, {
			text = props.text,
			textSize = props.textSize or 30,
			color = Theme.Color.RibbonText,
			stroke = Theme.Color.RibbonEdge,
			thickness = 2.5,
			size = UDim2.fromScale(1, 1),
			zIndex = 2,
		}),
	})
end

-- bullet list: «+VIP Board Aurora» lines; first `accentN` lines in accent colour
function P.Bullets(props)
	local kids = {
		List = e("UIListLayout", { Padding = UDim.new(0, props.gap or 2), SortOrder = Enum.SortOrder.LayoutOrder }),
	}
	for i, line in props.lines do
		kids["L" .. i] = e(StrokeText, {
			text = line,
			textSize = props.textSize or 26,
			color = if i <= (props.accentN or 0) then (props.accent or Theme.Color.Gold) else WHITE,
			stroke = props.stroke,
			thickness = 2,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.new(1, 0, 0, (props.textSize or 26) + 6),
			layoutOrder = i,
		})
	end
	return e("Frame", {
		Size = props.size,
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundTransparency = 1,
		ZIndex = props.zIndex,
	}, kids)
end

-- live «Ends in» timer (only this re-renders every second)
function P.Timer(props)
	useClock.use()
	local left = props.secondsLeft()
	return e(StrokeText, {
		text = (props.prefix or "") .. P.timeLeft(left),
		textSize = props.textSize or 28,
		color = props.color or rgb(255, 92, 92),
		stroke = props.stroke,
		thickness = 2.5,
		xAlign = props.xAlign,
		size = props.size,
		position = props.position,
		anchor = props.anchor,
		zIndex = props.zIndex,
	})
end

-- static 3D thumbnail of a board or cosmetic item (no spin); spin = deg/s only for the BOARDS cards
function P.Model(props)
	local info = props.info
	if info.kind == "Board" then
		return e(BoardView, { id = info.id, size = props.size, position = props.position, anchor = props.anchor, fill = props.fill or (if props.diag then nil else 0.78), spin = props.spin, diag = props.diag, zIndex = props.zIndex })
	end
	return e(ItemView, {
		key = info.id,
		image = Cosmetics.icon(info.id), -- fx-icons: flat icon if the item has one
		build = function()
			local it = Bridge.Cfg.Cosmetics.ById[info.id]
			return it and Cosmetics.model(it, nil)
		end,
		size = props.size,
		position = props.position,
		anchor = props.anchor,
		fill = props.fill or 0.85,
		zIndex = props.zIndex,
		empty = info.name,
	})
end

-- rarity mini-card: gradient by rarity + rim (Mythic / Secret shimmer), 3D, optional name, chance %, rarity plate
-- Props: info, size (Vector2), position, chance (number %), showName, plate (bool), zIndex
function P.Thumb(props)
	local info, size = props.info, props.size or Vector2.new(110, 130)
	local r = info.rarity
	local plateH = if props.plate then math.floor(size.Y * 0.17) else 0
	return e("Frame", {
		Size = UDim2.fromOffset(size.X, size.Y),
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = props.zIndex,
		LayoutOrder = props.layoutOrder,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
		Fill = e("UIGradient", { Color = Theme.Seq(Style.RarityFill(r)), Rotation = 90 }),
		Rim = e(RarityFrame, { rarity = r, thickness = 3 }),
		Model = e(P.Model, {
			info = info,
			size = UDim2.new(1, -8, 1, -(plateH + (props.showName and 26 or 0) + 8)),
			position = UDim2.fromOffset(4, 4),
			diag = props.diag,
			zIndex = 2,
		}),
		Name = props.showName and e(StrokeText, {
			text = info.name,
			textSize = props.nameSize or 18,
			scaled = true,
			wrapped = false, -- ui-phone-audit: «Lightning Trail» wrapped and lost its 2nd word in the 1-line box
			minSize = 11,
			thickness = 1.5,
			stroke = Style.RarityEdge(r),
			size = UDim2.new(1, -10, 0, 24),
			position = UDim2.new(0, 5, 1, -(plateH + 26)),
			zIndex = 3,
		}) or nil,
		Plate = props.plate and e(RarityPlate, {
			rarity = r,
			size = UDim2.new(1, -10, 0, plateH - 4),
			position = UDim2.new(0.5, 0, 1, -4),
			anchor = Vector2.new(0.5, 1),
			textSize = math.floor(plateH * 0.7),
			corner = 7,
			zIndex = 3,
		}) or nil,
		Chance = props.chance and e(StrokeText, {
			text = P.pct(props.chance),
			textSize = props.chanceSize or 22,
			color = if r == "Secret" then rgb(255, 225, 120) else WHITE,
			thickness = 2.5,
			stroke = BLACK,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.new(1, -8, 0, (props.chanceSize or 22) + 4),
			position = if props.showName then UDim2.fromOffset(0, 4) else UDim2.new(0, 0, 1, -(plateH + (props.chanceSize or 22) + 8)), -- with a name: top-right corner
			zIndex = 4,
		}) or nil,
	})
end

-- Secret shimmer title: rainbow letters sliding (Theme.SecretText), black outline
function P.SecretText(props)
	local ref = React.useRef(nil)
	useFx.slide(ref, props.speed or 0.4)
	return e("TextLabel", {
		Text = props.text,
		FontFace = Style.Font,
		TextSize = props.textSize or 40,
		TextColor3 = WHITE,
		TextXAlignment = props.xAlign or Enum.TextXAlignment.Center,
		BackgroundTransparency = 1,
		Size = props.size,
		Position = props.position,
		AnchorPoint = props.anchor,
		ZIndex = props.zIndex,
	}, {
		Grad = e("UIGradient", { ref = ref, Color = Theme.SecretText }),
		Stroke = e("UIStroke", { Color = rgb(6, 4, 12), Thickness = props.thickness or 3 }),
	})
end

-- rim overlay with the rarity shimmer (Secret Case panel)
function P.ShimmerRim(props)
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = props.zIndex or 6, Interactable = false }, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, props.corner or 20) }),
		Rim = e(RarityFrame, { rarity = props.rarity or "Secret", thickness = props.thickness or 3 }),
	})
end

-- small round «x3» count chip
function P.Count(props)
	return e(StrokeText, {
		text = props.text,
		textSize = props.textSize or 30,
		color = props.color or WHITE,
		thickness = 2.5,
		stroke = props.stroke,
		rotation = props.rotation or 0,
		xAlign = props.xAlign,
		size = props.size or UDim2.fromOffset(70, 36),
		position = props.position,
		anchor = props.anchor,
		zIndex = props.zIndex or 5,
	})
end

-- v8 (Daniil 13:56 «зачёркнутые цены и −N % лежат в воздухе и обрезаны»): ONE block = the buy button + everything that
-- belongs to its price. Struck value and «−N %» sit in a row right above the button, right-aligned to its edge; a ribbon
-- (POPULAR / MYTHIC+ GUARANTEED / BEST) straddles the button's top edge; «x3» sits inside the button (count).
-- The block is anchored by its bottom-right corner (anchor (1,1) by default) so cards place it with one offset.
-- Props: P.Price props (price, size, state, cash, look, shine, onBuy, onEquip, count, text) + value (struck R$),
-- save (%), ribbon (text), ribbonFill / ribbonEdge, position, anchor, zIndex.
P.DEAL_H = 40
P.DEAL_GAP = 6
function P.Offer(props)
	local bs = props.size or Vector2.new(220, P.BTN_H)
	local deal = props.state == nil and (props.value ~= nil or props.save ~= nil)
	local h = bs.Y + (if deal then P.DEAL_H + P.DEAL_GAP else 0)
	local ribbon = props.ribbon
	local rw = if ribbon then Style.TextWidth(ribbon, 17) + 30 else 0
	local saveText = if props.save then ("-%d%%"):format(props.save) else ""
	return e("Frame", {
		Size = UDim2.fromOffset(bs.X, h),
		Position = props.position,
		AnchorPoint = props.anchor or Vector2.new(1, 1),
		BackgroundTransparency = 1,
		ZIndex = props.zIndex,
	}, {
		Deal = deal and e("Frame", { Size = UDim2.new(1, 0, 0, P.DEAL_H), BackgroundTransparency = 1, ZIndex = 2 }, {
			List = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 10),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			Value = props.value and e(P.Strike, { value = props.value, textSize = 30, layoutOrder = 1 }) or nil,
			Save = props.save and e(P.Save, { text = saveText, size = UDim2.fromOffset(Style.TextWidth(saveText, 26) + 26, 38), textSize = 26, layoutOrder = 2 }) or nil,
		}) or nil,
		Button = e(P.Price, {
			price = props.price,
			size = bs,
			position = UDim2.new(1, -bs.X / 2, 1, -bs.Y / 2),
			state = props.state,
			cash = props.cash,
			look = props.look,
			shine = props.shine,
			count = props.count,
			text = props.text,
			onBuy = props.onBuy,
			onEquip = props.onEquip,
		}),
		Ribbon = ribbon and e(Badge, {
			kind = "tag",
			text = ribbon,
			fill = props.ribbonFill or { Theme.Color.RibbonRed, Theme.Color.RibbonRed:Lerp(BLACK, 0.2) },
			edge = props.ribbonEdge or Theme.Color.RibbonEdge,
			size = UDim2.fromOffset(rw, 30),
			position = UDim2.new(1, -bs.X / 2, 1, -bs.Y),
			anchor = Vector2.new(0.5, 0.5),
			textSize = 17,
			zIndex = 12,
		}) or nil,
	})
end

-- v8 Cash shop header: the player's Cash (bill icon + gold number)
function P.Balance(props)
	return e("Frame", {
		Size = props.size or UDim2.fromOffset(250, 52),
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = props.zIndex or 6,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
		Fill = e("UIGradient", { Color = Theme.Seq(Theme.Hud.Dark.fill), Rotation = 90 }),
		Edge = e("UIStroke", { Color = Theme.Color.Ink, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Icon = e("ImageLabel", { Image = Theme.Img.Cash, BackgroundTransparency = 1, Size = UDim2.fromOffset(64, 60), Position = UDim2.new(0, -10, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 }),
		Amount = e(StrokeText, {
			text = Style.Commas(props.cash or 0),
			textSize = 34,
			scaled = true,
			minSize = 18,
			thickness = 3,
			gradient = Theme.Seq({ rgb(255, 246, 170), rgb(255, 200, 50) }),
			stroke = rgb(90, 45, 5),
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.new(1, -66, 1, -8),
			position = UDim2.fromOffset(58, 4),
			zIndex = 4,
		}),
	})
end

return P
